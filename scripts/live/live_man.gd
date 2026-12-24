class_name LiveMan
extends RefCounted
## One man in a scene that plays in real time (LiveStage): he walks or runs to
## a mark, turns to face what he came for, stands about, looks at whoever is
## talking and follows somebody through a door. The ship's own crew move this
## way too (CrewWalk): the same walks, the same turn on his own two feet
## (CrewBody), the same body that carries on from the way it was going
## (CrewFlow). Here a story tells him where to go.

enum {STAND, TURN, GO}

const PUSH := 1.9             # m/s2 he gets going with, walking
const BRAKE := 1.15           # and slows with
const PUSH_RUN := 4.6         # and the same at a run
const BRAKE_RUN := 3.4
const VEER := 3.0             # rad/s he can turn as he walks
const VEER_RUN := 5.5
const RUN := "act/run"
const RUN_GUN := "loco/run_forward"
## m/s at the clip's own speed, how long one round lasts, and where in it his
## left foot lands, and his left and his right are just off the deck.
const RUNS := {"act/run": [4.0, 0.7, 0.3, 0.64, 0.13], "loco/run_forward": [4.6, 0.5, 0.34, 0.76, 0.26], "act/walk": [1.61, 1.02, 0.22, 0.73, 0.33]}
const LEANS := 7.0            # degrees he leans into a run
const WALK_GUN := "act/walk"
const RUN_PACE := 3.5         # m/s
const FROM_RUN := 2.3         # below this he walks
const KEEP := 1.05            # metres behind the man he follows
const CALM := ["unarmed_idle", "gest/idle_neutral", "gest/weight_shift", "walk/hips", "walk/belt", "walk/folded"]
const EYES := 1.62

var id := ""
var rig: Node3D               # TrooperRig, or something else that stands there
var man: TrooperRig           # the same if he is a clone
var body: CrewBody
var stage: LiveStage
var life := {}                # how he walks and stands (CrewLife.MEN)
var doing := STAND
var way := PackedVector2Array()
var total := 0.0
var gone := 0.0
var speed := 0.0
var yaw := 0.0
var spin := 0.0
var turn := {}
var to := {}                  # where he's off to: {at: Vector3, yaw: float or null}
var runs := false
var pace := 0.0               # m/s he goes at (0 = his own)
var side := 0.0               # metres to the right of his way (so a squad isn't a single file)
var side_now := 0.0
var steps := 0.0
var was := 0.0                # his speed a frame ago
var clip := ""
var pose := ""                # what he holds until told otherwise ([pose])
var stood := 6.0
var look: Variant = null      # a point, a man, or nothing: his own business
var looks := Vector3.INF      # what he's looking at now
var look_in := 0.0            # seconds till he notices who is talking
var next_look := Vector3.INF
var boss: LiveMan             # the man he follows
var lane := 0.0               # and on which side of him
var trail_at := Vector2.INF
var free := false             # his own code drives him (LiveStage.let_go)
var hidden := false
var vel := Vector2.ZERO
var foot: AudioStreamPlayer3D
var wait := 0.0               # seconds before he gets going: nobody starts as one man
var on_run := false           # he's in the run clip
var arrived := true
var talk := 0.0               # seconds left of his line
var thing: Node3D             # what he has in his right hand (LiveThings)
var held := ""
var up := false               # he holds it up for somebody to see
var _up := 0.0
var _sway := Vector3.ZERO     # how it swings under his hand, and how fast
var _sway_v := Vector3.ZERO
var _hand := Vector3.INF


static func make(s: LiveStage, who: String, r: Node3D) -> LiveMan:
	var m := LiveMan.new()
	m.stage = s
	m.id = who
	m.wear(r)
	return m


## The figure he is.
func wear(r: Node3D) -> void:
	rig = r
	man = r as TrooperRig
	yaw = CrewBody._yaw(rig.global_basis if rig.is_inside_tree() else rig.basis)
	life = CrewLife.MEN.get(id, {})
	if life.is_empty():
		# (somebody the hub doesn't know: one of the ordinary walks, always the same one)
		var some := ["easy", "plain", "march", "stroll", "heavy", "jaunty"]
		var g: String = some[absi(hash(id)) % some.size()]
		life = {"gait": g, "pace": float(CrewLife.GAITS[g][0]) * 0.98, "stands": CALM}
	body = null
	if man != null and man.skeleton() != null and man._player != null:
		body = CrewBody.on_rig(man)
		if thing != null:
			body.after = _hands


## His own code has had him: go on from where that left him.
func take_over() -> void:
	free = false
	yaw = CrewBody._yaw(rig.global_basis)
	doing = STAND
	turn = {}
	spin = 0.0
	speed = 0.0
	if man != null and man._player != null:
		clip = man.playing()
	if body != null:
		body.reset()


func pos() -> Vector2:
	return Vector2(rig.position.x, rig.position.z)


func eyes() -> Vector3:
	return rig.position + Vector3(0, EYES, 0)


## Stand him somewhere at once.
func put(at: Transform3D) -> void:
	rig.position = at.origin
	yaw = CrewBody._yaw(at.basis)
	rig.rotation = Vector3(0, yaw, 0)
	doing = STAND
	arrived = true
	boss = null
	speed = 0.0
	spin = 0.0
	turn = {}
	vel = Vector2.ZERO
	side_now = 0.0
	on_run = false
	to = {}
	if body != null:
		body.reset()
	_stand(0.0)


## Walk or run there, past the marks in between. `face`: which way he looks
## when he's there (null: the way he came).
func go(points: Array, face: Variant, fast := false) -> bool:
	var pts := PackedVector2Array()
	var from := pos()
	for p: Vector3 in points:
		var leg := stage.way(from, Vector2(p.x, p.z), self)
		if leg.is_empty():
			leg = PackedVector2Array([from, Vector2(p.x, p.z)])
		for i in leg.size():
			if pts.is_empty() or pts[-1].distance_to(leg[i]) > 0.03:
				pts.append(leg[i])
		from = pts[-1]
	if pts.size() < 2:
		pts = PackedVector2Array([pos(), pos()])
	boss = null
	to = {"at": points[-1], "yaw": face}
	runs = fast
	way = pts
	total = CrewPaths.length(way)
	gone = 0.0
	arrived = false
	if total < 0.12:
		gone = total
		doing = TURN
		return true
	if doing == STAND or doing == TURN:
		doing = TURN if absf(angle_difference(yaw, _heading())) > 0.9 and speed < 0.2 else GO
		turn = {}
	return true


## Half a step behind him, wherever he goes.
func follow(who: LiveMan, on_side: float) -> void:
	boss = who
	lane = on_side
	arrived = true
	to = {}
	var a := pos()
	way = stage.way(a, who.pos(), self)
	if way.size() < 2:
		way = PackedVector2Array([a, who.pos()])
	trail_at = who.pos()
	total = CrewPaths.length(way)
	gone = 0.0


func stay() -> void:
	boss = null
	if doing == GO:
		# (he stops within a step, not dead)
		total = minf(total, gone + 0.15 + speed * speed * 0.5 / (BRAKE_RUN if on_run else BRAKE))
		to = {"at": rig.position, "yaw": null}


func face(at: Vector3) -> void:
	if doing == GO:
		to["yaw"] = null
		to["see"] = at
		return
	to = {"at": rig.position, "see": at}
	if absf(angle_difference(yaw, _yaw_to(at))) > 0.1:
		doing = TURN
		turn = {}


func _yaw_to(at: Vector3) -> float:
	return atan2(at.x - rig.position.x, at.z - rig.position.z)


func _heading() -> float:
	var a := CrewPaths.at(way, gone)
	var b := CrewPaths.at(way, gone + 0.5)
	return atan2(b.x - a.x, b.y - a.y) if a.distance_to(b) > 0.02 else yaw


# ---------------------------------------------------------------- a frame

func tick(delta: float) -> void:
	if free or rig == null or not is_instance_valid(rig):
		return
	if talk > 0.0:
		talk -= delta
		if talk <= 0.0 and man != null and man.flow != null:
			man.flow.talking = false
	if boss != null:
		_trail()
	_mind(delta)
	if body != null:
		body.walking = doing == GO and speed > 0.1
		body.in_step = clip.begins_with("walk/")
		body.afloor = false
		body.still = false
		body.upright = doing == TURN or (doing == STAND and pose == "")
		body.loose = clip in CrewWalk.HANGING
		body.bow = LEANS + clampf((speed - was) / maxf(delta, 0.001), -4.0, 4.0) if on_run and doing == GO else 0.0
		body.gaze = looks
		if man.flow != null:
			man.flow.minds = doing == STAND and looks != Vector3.INF
	match doing:
		STAND:
			_standing(delta)
		TURN:
			_turning(delta)
		GO:
			_going(delta)


func _standing(delta: float) -> void:
	speed = 0.0
	if boss != null:
		var gap := total - gone
		if gap > KEEP + 0.55:
			doing = GO
			return
		if gap < KEEP + 0.4 and boss.doing == STAND and turn.is_empty() and boss.arrived and looks == Vector3.INF:
			pass
	if pose != "":
		return
	stood -= delta
	if stood <= 0.0 and man != null and not man.is_gesturing():
		_stand(0.8)


func _turning(delta: float) -> void:
	var there := gone >= total - 0.12 or total < 0.12
	if not there:
		if wait > 0.0:
			wait -= delta
			return
		var off := _face(_heading(), delta, 0.75 if runs else 0.85)
		if off < (1.1 if runs else 0.95):
			doing = GO
			turn = {}
			speed = maxf(speed, 0.4)
		return
	var want: Variant = to.get("yaw")
	if to.has("see"):
		want = _yaw_to(to.see)
	var goal := Vector2(to.at.x, to.at.z) if to.has("at") else pos()
	# (the last of his walk goes into it)
	var left := goal - pos()
	if left.length() < 0.5:
		vel += (left * 20.0 - vel * 9.0) * minf(delta, 0.05)
	else:
		vel *= exp(-8.0 * delta)
	rig.position += Vector3(vel.x, 0, vel.y) * delta
	_floor(delta)
	var off := _face(want, delta) if want != null else 0.0
	if off < 0.06 and (left.length() < 0.08 or vel.length() < 0.03):
		doing = STAND
		vel = Vector2.ZERO
		arrived = true
		if pose != "" and clip != pose:
			_play(pose, 0.6)


func _going(delta: float) -> void:
	if wait > 0.0:
		wait -= delta
		return
	var fast := runs
	var want := pace if pace > 0.0 else (RUN_PACE if runs else float(life.pace))
	var push := PUSH_RUN if runs else PUSH
	var brake := BRAKE_RUN if on_run else BRAKE
	var end := total
	if boss != null:
		# As fast as he goes, and a little faster while he's behind.
		var gap := total - gone - KEEP
		want = clampf(boss.speed + gap * 1.3, 0.0, 4.6)
		fast = want > FROM_RUN + (0.0 if on_run else 0.3)
		push = PUSH_RUN
		end = total - KEEP
		if gap < 0.12 and boss.speed < 0.15:
			want = 0.0
		if want < 0.12 and speed < 0.16:
			doing = STAND
			speed = 0.0
			_stand(0.45)
			return
	else:
		want = minf(want, sqrt(2.0 * brake * maxf(0.0, total - gone - 0.02)) + 0.05)
	var here := _on(gone)
	var next := _on(minf(gone + maxf(0.22, speed * 0.14), total))
	var dir := (next - here).normalized() if next.distance_to(here) > 0.01 else Vector2(sin(yaw), cos(yaw))
	var right := Vector2(-dir.y, dir.x)
	# He slows a little for a corner.
	var soon := maxf(0.6, speed * 0.4)
	var bend := _on(minf(gone + soon + 0.3, total)) - _on(minf(gone + soon, total))
	if bend.length() > 0.05:
		want *= 1.0 - (0.28 if on_run else 0.35) * clampf(absf(dir.angle_to(bend)) / 1.4, 0.0, 1.0)
	want = stage.room_ahead(self, dir, want)
	was = speed
	speed = move_toward(speed, want, (push if want > speed else maxf(brake, push)) * delta)
	var aside := side if boss == null else lane
	# (in a doorway everybody is in the middle, and at the end he's on his mark)
	var room := stage.beside(here, right * aside)
	var on := _on(minf(gone + 0.7, total))
	room = minf(room, stage.beside(on, right * aside))
	var fades := clampf((end - gone) / 1.2, 0.0, 1.0) if boss == null else 1.0
	fades *= clampf(gone / 0.8, 0.0, 1.0)
	side_now = move_toward(side_now, aside * room * fades, (0.9 if on_run else 0.45) * delta)
	var off := _turn_to(atan2(dir.x, dir.y), delta, VEER_RUN if on_run else VEER)
	var on_it := speed * clampf(1.25 - off / 1.1, 0.08, 1.0)
	gone = minf(gone + on_it * delta, total)
	var p := _on(gone) + right * side_now
	var stood_at := pos()
	rig.position = Vector3(p.x, rig.position.y, p.y)
	_floor(delta)
	# Which of the two he's in: he falls into a run, and out of it again.
	var run_now := fast and speed > (FROM_RUN * 0.72 if on_run else 1.1) or (on_run and speed > FROM_RUN)
	var c := _run_clip() if run_now else _gait()
	if c != clip:
		var from := _phase(c)
		on_run = run_now
		_play(c, 0.3 if run_now else 0.36, from)
	on_run = run_now
	var g := _gait_of()
	var k := maxf(on_it, 1.2 if on_run else 0.12) / float(g[0])
	var stride := clampf(sqrt(k), 0.35, 1.12)
	if body != null:
		body.stride = stride
	if man != null:
		man.clip_speed(clampf(k / stride, 0.5, 1.6))
	steps += pos().distance_to(stood_at)
	if steps >= float(g[0]) * float(g[1]) * 0.5 * stride:
		steps = 0.0
		_footfall()
	if boss != null:
		return
	var early := 0.03
	var want_yaw: Variant = to.get("yaw")
	if to.has("see"):
		want_yaw = _yaw_to(to.see)
	if want_yaw != null and total > 1.0 and absf(angle_difference(yaw, want_yaw)) > 0.7:
		early = 0.26
	if gone >= total - early:
		vel = dir * speed
		gone = total
		doing = TURN
		on_run = false
		turn = {}
		if man != null:
			man.clip_speed(1.0)
		speed = 0.0
		_stand(0.55)


## His way with the corners cut round, wider at a run.
func _on(s: float) -> Vector2:
	if not (on_run or runs):
		return CrewPaths.smooth(way, s, total)
	var half := minf(0.8, minf(s, total - s))
	if half <= 0.02:
		return CrewPaths.at(way, s)
	var sum := Vector2.ZERO
	for k in 11:
		sum += CrewPaths.at(way, s + (k - 5) / 5.0 * half)
	return sum / 11.0


## The floor under him.
func _floor(delta: float) -> void:
	var y := stage.floor_y(pos())
	rig.position.y = lerpf(rig.position.y, y, 1.0 - exp(-14.0 * delta))


## The man he follows has moved on: so does the way.
func _trail() -> void:
	var at := boss.pos()
	if at.distance_to(trail_at) > 0.2:
		way.append(at)
		trail_at = at
		total = CrewPaths.length(way)
		# (what's behind him isn't needed any more)
		if way.size() > 60 and gone > 6.0:
			var cut := 0.0
			while way.size() > 3 and cut + way[0].distance_to(way[1]) < gone - 2.0:
				cut += way[0].distance_to(way[1])
				way.remove_at(0)
			gone -= cut
			total -= cut


func _turn_to(want: float, delta: float, most: float) -> float:
	var off := angle_difference(yaw, want)
	# (at a run he has less time for it)
	var quick := 14.0 if on_run else 8.0
	var hard := 60.0 if on_run else 16.0
	spin += clampf(quick * quick * off - 2.0 * quick * spin, -hard, hard) * minf(delta, 0.05)
	spin = clampf(spin, -most, most)
	yaw = wrapf(yaw + spin * delta, -PI, PI)
	rig.rotation = Vector3(0, yaw, 0)
	return absf(off)


## Round on his own two feet, in his own time (CrewWalk._face).
func _face(want: float, delta: float, takes := 1.0) -> float:
	if not turn.is_empty() and absf(angle_difference(turn.to, want)) > 0.35:
		turn = {}
	if turn.is_empty():
		var by := angle_difference(yaw, want)
		if absf(by) < 0.05:
			spin = 0.0
			return absf(by)
		if absf(by) > 2.7 and signf(by) != signf(spin) and absf(spin) > 0.3:
			by -= TAU * signf(by)
		var secs := (0.5 + 0.62 * absf(by) / (PI / 2.0)) * takes
		turn = {"from": yaw, "by": by, "to": want, "v": spin, "secs": secs, "t": 0.0}
		if body != null:
			body.turn(by, secs)
	turn.t = minf(1.0, float(turn.t) + delta / float(turn.secs))
	var u := float(turn.t)
	var v := float(turn.v) * float(turn.secs)
	var by_now := (u * u * u - 2.0 * u * u + u) * v + u * u * (3.0 - 2.0 * u) * float(turn.by)
	spin = ((3.0 * u * u - 4.0 * u + 1.0) * v + 6.0 * u * (1.0 - u) * float(turn.by)) / float(turn.secs)
	yaw = wrapf(float(turn.from) + by_now, -PI, PI)
	rig.rotation = Vector3(0, yaw, 0)
	if u >= 1.0:
		turn = {}
		spin = 0.0
	return absf(angle_difference(yaw, want))


# ---------------------------------------------------------------- what he looks at

## Whoever is speaking, a moment after he starts, each in his own time.
func hears(at: Vector3, late: float) -> void:
	if look == null:
		next_look = at
		look_in = late


func _mind(delta: float) -> void:
	if look is LiveMan:
		looks = (look as LiveMan).eyes()
	elif look is Vector3:
		looks = look
	elif doing == GO or (doing == TURN and gone < total - 0.1):
		var on := CrewPaths.at(way, minf(gone + (3.0 if on_run else 1.9), total))
		looks = Vector3(on.x, rig.position.y + 1.45, on.y) if boss == null or total - gone > 1.6 else Vector3.INF
	else:
		if look_in > 0.0:
			look_in -= delta
			if look_in <= 0.0:
				looks = next_look


# ---------------------------------------------------------------- his clips

func armed() -> bool:
	return man != null and man.armed and man.gun_node() != null and man.gun_node().visible


func _run_clip() -> String:
	return RUN_GUN if armed() else RUN


func _gait() -> String:
	if armed():
		return WALK_GUN
	return "walk/" + String(life.gait)


func _gait_of() -> Array:
	if on_run:
		return RUNS[_run_clip()]
	return RUNS[WALK_GUN] if armed() else CrewLife.GAITS[String(life.gait)]


func _marks(c: String) -> Array:
	if RUNS.has(c):
		return RUNS[c]
	return CrewLife.GAITS.get(c.trim_prefix("walk/"), [1.2, 1.1]) + [0.0, 0.6, 0.1]


## Where in his next clip he goes on: on the boot he's on now, or off on
## whichever is free.
func _phase(c: String) -> float:
	if man == null:
		return -1.0
	if RUNS.has(clip) or clip.begins_with("walk/") and CrewLife.GAITS.has(clip.trim_prefix("walk/")):
		return fposmod(man.clip_phase() - float(_marks(clip)[2]) + float(_marks(c)[2]), 1.0)
	return float(_marks(c)[3 if body != null and body.left_first() else 4])


## One of his ways of standing, not the one his neighbour has.
func _stand(blend: float) -> void:
	stood = randf_range(8.0, 20.0)
	if man == null:
		return
	if pose != "":
		if clip != pose:
			_play(pose, maxf(blend, 0.0))
		return
	var near := stage.clips_near(self)
	var ways: Array = (life.get("stands", CALM) as Array).filter(func(c): return c in CALM and not near.has(c) and c != clip)
	if ways.is_empty():
		ways = CALM.filter(func(c): return not near.has(c))
	_play(ways.pick_random() if not ways.is_empty() else "gest/idle_neutral", blend)


func _play(c: String, blend: float, at := -1.0) -> void:
	clip = c
	if man == null:
		return
	if not man.has_clip(c):
		push_warning("Live scene: no such clip: " + c)
		return
	if not (c.begins_with("walk/") and CrewLife.GAITS.has(c.trim_prefix("walk/")) or RUNS.has(c)):
		man.clip_speed(randf_range(0.94, 1.05))
	man.play_anim(c, blend, at)


## [clip id lib/clip]: once, laid over the way he stands if it's his arms, or
## all of him if it's more than that.
func once(c: String, pace_ := 1.0) -> void:
	if man != null:
		man.gesture(c, 0.3, pace_)


## [carry id bag]: it hangs from his right hand; `lift`: he holds it up in
## front of him. "off": it's gone.
func carry(what: String, lift := false) -> void:
	up = lift
	if what == held:
		return
	if thing != null:
		thing.queue_free()
		thing = null
	held = what
	_hand = Vector3.INF
	if man == null or body == null:
		return
	body.after = Callable()
	thing = LiveThings.make(what)
	if thing == null:
		held = ""
		return
	thing.top_level = true
	rig.add_child(thing)
	LiveStage.show_up(thing)
	thing.global_position = man.palm_point("r")
	body.after = _hands


func _hands(delta: float) -> void:
	if thing == null or not is_instance_valid(thing):
		return
	_up = move_toward(_up, 1.0 if up else 0.0, delta / 0.75)
	var w := smoothstep(0.0, 1.0, _up)
	if w > 0.0:
		# (up beside his face, at the height of a slot of glass)
		var b := rig.global_basis.orthonormalized()
		var to: Vector3 = rig.global_position + b * Vector3(-0.1, 1.83, 0.36)
		man.reach_hand("r", to, Vector3.UP, b * Vector3(-1.0, -0.6, 0.0), 1.0, w)
	man.close_hand("r", 1.0)
	var at := man.palm_point("r")
	if _hand == Vector3.INF or at.distance_to(_hand) > 0.6:
		_hand = at
		_sway = Vector3.ZERO
		_sway_v = Vector3.ZERO
	# It has a weight of its own: it trails behind the hand and swings back.
	var dt := clampf(delta, 0.001, 0.05)
	var v := (at - _hand) / dt
	_hand = at
	_sway_v += (-_sway * 46.0 - _sway_v * 5.0 - Vector3(v.x, 0, v.z) * 1.2) * dt
	_sway = (_sway + _sway_v * dt).limit_length(0.55)
	var hang := (Vector3.DOWN + _sway).normalized()
	var x := Vector3(cos(yaw), 0, -sin(yaw)) if w > 0.5 else Vector3(sin(yaw), 0, cos(yaw))
	x = (x - hang * x.dot(hang)).normalized()
	thing.global_transform = Transform3D(Basis(x, -hang, x.cross(-hang)), at)


func holds(c: String) -> void:
	pose = c
	if c == "":
		_stand(0.7)
	elif doing == STAND:
		_play(c, 0.6)


func _footfall() -> void:
	if Sfx.muted or stage.ear().distance_to(rig.position) > (18.0 if on_run else 11.0):
		return
	if foot == null:
		foot = AudioStreamPlayer3D.new()
		foot.stream = Sfx.stream("step_crew")
		foot.unit_size = 3.0
		foot.max_distance = 20.0
		foot.max_polyphony = 2
		rig.add_child(foot)
	if foot.stream == null:
		return
	foot.volume_db = 3.0 if on_run else 0.0
	foot.pitch_scale = randf_range(0.93, 1.05) * (1.06 if on_run else 1.0)
	foot.play()
