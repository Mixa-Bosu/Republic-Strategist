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
const CrewRun := preload("res://scripts/crew/crew_run.gd")
const GunSalute := preload("res://scripts/live/gun_salute.gd")
const ClipLegs := preload("res://scripts/live/clip_legs.gd")
const WALK_GUN := "shuttle/walk_rifle"      # in both hands, ready
## m/s at the clip's own speed, how long one round lasts, and where in it his
## left foot lands, and his left and his right are just off the deck. (His runs
## are in CrewLife.RUNS.)
const ARMED := [1.0, 1.2, 0.45, 0.96, 0.46]
const RUN_PACE := 3.5         # m/s, give or take what's his own (CrewLife.RUNNERS)
const FROM_RUN := 2.3         # below this he walks
const LAST_SHOT := 1.6        # metres before he's there he stops firing
const ROOM := 0.55            # from his line of fire to the next man, at least (metres)
const WIDE := 0.45            # and how far past somebody his bolts go until the story has him hit
const OFF := 6.4              # m/s2 he gets going with at a run, less and less of it ...
const LEVELS := 2.2           # ... until he's at his pace
const LONGEST := 1.16         # times his clip's own stride: more than that and his legs don't reach ...
const FARTHEST := 2.35        # ... unless it's a clip of short steps (metres, two of them)
const IN_STEP := 0.15         # rounds: nearer than that to another man's steps, and he drifts off them
const IN_STEP_WALK := 0.22    # the same for two who walk after somebody
const DRIFTS := 0.07          # and how much quicker or slower he steps for it
const DRIFTS_WALK := 0.11
const SHOULDERS := 0.68       # metres between two men who run past each other, from the middle of one to the middle of the other
const TOGETHER := 4.5         # metres: men sent this near to each other run together
const KEEP := 1.05            # metres behind the man he follows
const CALM := ["unarmed_idle", "gest/idle_neutral", "gest/weight_shift", "walk/hips", "walk/belt", "walk/folded"]
const AT_ARMS := ["rifle_idle", "gest/idle_rifle", "title/guard"]      # ... with a rifle in both hands
## ... or hanging from the right one ([ease on]): the ways that keep it off his legs (most put it through a shin).
const HANGS := ["gest/idle_neutral", "walk/one_hip", "walk/hips", "gest/idle_happy2", "melee/idle"]
const ARMED_WAYS := AT_ARMS + HANGS
const KNEES := Vector3(0, 0.652, 0.36)                 # where a tray lies on them
const LOOSE := ["unarmed_idle", "gest/idle_neutral"]    # ... with nothing in his hands and nothing to do for them
## Clips of his arms: over the way he stands (or goes), his boots staying put.
const PLANTED := ["board/wave_on", "board/wave_more"]
const ALERT := ["melee/look", "melee/look2", "unarmed_idle", "gest/weight_shift"]    # ... while the alarm goes: arms free, looking about him (act/idle whips his head round, 20 degrees a frame)
const ALIKE := [["walk/hips", "walk/belt", "walk/akimbo", "walk/one_hip"], ["melee/look", "melee/look2"]]   # ... that look the same from across a room
const READS := ["walk/pad", "walk/reading", "life/datapad"]    # what he does with a datapad in his left hand
const UNDER_ARM := ["gest/idle_neutral", "gest/weight_shift", "unarmed_idle"]     # ... with his helmet under his left one (the last: not with a rifle in the other hand)
const EYES := 1.62
const CLIMBS := 16.0          # how quickly he's as high as the floor under him (a spring's pull)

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
var gives := 0.0              # metres further to his right he is, to be out of somebody's way
var run := {}                 # how he runs (CrewLife.RUNNERS)
var running: SkeletonModifier3D   # and that on his body (crew_run.gd)
var steps := 0.0
var beat := 0.0               # how far through his run he was a frame ago
var beats := 0.0              # rounds of it a second
var drift := 0.0              # quicker or slower steps, to be out of another man's
var was := 0.0                # his speed a frame ago
var clip := ""
var pose := ""                # what he holds until told otherwise ([pose])
var _high := 0.0              # how high he was a frame ago, and how fast that was changing
var _climb := 0.0
var seated := false           # his place has him on a seat, a bed or a crate (it says so every frame)
var at_work := false          # and has him close up to something he works at: he stands there square, with his arms free and no knee ahead of him
var placed := false           # the scene put him where he is, and he hasn't gone since
var stood := 6.0
var left_alone := false       # his place has him on a clip of its own (on his knees, under a load): no other way of standing till it lets go
var low := false              # ... and has his head lower than a man's who stands there
var look: Variant = null      # a point, a man, or nothing: his own business
var looks := Vector3.INF      # what he's looking at now
var work := Vector3.INF       # ... and with nobody to look at, what he's working on (his place says so)
var look_in := 0.0            # seconds till he notices who is talking
var next_look := Vector3.INF
var boss: LiveMan             # the man he follows
var lane := 0.0               # and on which side of him
var keep := KEEP              # and how far behind (men who follow the same one: each his own place)
var trail_at := Vector2.INF
var led := 0.0                # m/s somebody leads him at, key by key (LiveStage._lead_you); 0: he goes by himself
var feels: LipTouch           # his fingers are on his lip
var free := false             # his own code drives him (LiveStage.let_go)
var backs := -1.0             # m/s he goes backwards at with you by the shoulder (LiveTalk moves him; below 0: he doesn't)
var hidden := false
var vel := Vector2.ZERO
var foot: AudioStreamPlayer3D
var wait := 0.0               # seconds before he gets going: nobody starts as one man
var on_run := false           # he's in the run clip
var fires: RunFire            # he fires as he runs ...
var charging := false         # ... on this run of his
var opens := 0.0              # ... once he's so many metres into it
var arrived := true
var talk := 0.0               # seconds left of his line
var thing: Node3D             # what he has in his right hand (LiveThings)
var held := ""
var full := false             # his place has put something else in his hands (ShipActs)
var _pad: Node3D              # his datapad, while he reads from one
var _laps := 0.0               # a tray in his hands (0) or on his knees (1)
var _hugs := 0.0               # how close he holds a box, from hanging on his arms (0) to up against him
var _arms := CrewHands.new()  # both hands, for what takes two
var comms: LiveComms          # two fingers to his helmet, or a button on his wrist
var salute: GunSalute         # with a rifle in his hands: the rifle stays in the left one
var moves: ParadeMoves        # he braces up, or has his helmet under his arm
var for_whom: LiveMan         # ... and who that's for (nobody: you)
var _minds_him := false       # his eyes are on them for it
var _minded := Vector3.INF    # ... and where they were before
var hat := true               # has he his helmet on
var up := false               # he holds it up for somebody to see
var _up := 0.0
var _sway := Vector3.ZERO     # how it swings under his hand, and how fast
var _sway_v := Vector3.ZERO
var _hand := Vector3.INF
var _head := Vector3.INF     # his head as he was drawn last, in his rig's space


static func make(s: LiveStage, who: String, r: Node3D) -> LiveMan:
	var m := LiveMan.new()
	m.stage = s
	m.id = who
	m.wear(r)
	return m


## The figure he is.
func wear(r: Node3D) -> void:
	ClipLegs.set_right()
	salute = null
	var bare := has_hat()
	moves = null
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
	fires = null
	# (one who lies there dead has none: it breathed, looked round, and sat up out of his blanket)
	if man != null and man.skeleton() != null and man._player != null and not man.has_meta("still"):
		body = CrewBody.on_rig(man)
		running = CrewRun.on_rig(man, body)
		if not run.is_empty():
			running.way = run
		body.after = _posed
		if man.outfit.begins_with("clone_unassigned:"):
			hat = bool(Bodygroups.decode(man.outfit.trim_prefix("clone_unassigned:")).helmet)
	_head = Vector3.INF
	if man != null and man.skeleton() != null and not man.skeleton().skeleton_updated.is_connected(_as_drawn):
		man.skeleton().skeleton_updated.connect(_as_drawn)
	if bare:
		under_arm()


func _as_drawn() -> void:
	if man.is_inside_tree():
		_head = man.global_transform.affine_inverse() * man.bone_at("head")


## The middle of his head. (bone_at alone leaves out what bends him after his
## clip: in the lift he'd still stand while he kneels.)
func head() -> Vector3:
	return (man.global_transform * _head if _head != Vector3.INF else man.bone_at("head")) + Vector3(0, 0.1, 0)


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
		if body != null and not is_instance_valid(body):
			_find_body()
			if body != null:
				body.after = _posed
	if body != null:
		body.reset()
		running.off()


func pos() -> Vector2:
	return Vector2(rig.position.x, rig.position.z)


## Where his face is: that of a man who sits or lies is lower than that of one
## who stands, and a caller over the holotable is half as tall.
func eyes() -> Vector3:
	if (pose != "" or low) and man != null and man.skeleton() != null and rig.is_inside_tree():
		var h := man.bone_at("head")
		return Vector3(h.x, snappedf(h.y + 0.08, 0.05), h.z)
	return rig.position + Vector3(0, EYES * (man._height / LiveStage.CLONE if man != null else 1.0), 0)


## Stand him somewhere at once.
func put(at: Transform3D) -> void:
	rig.position = at.origin
	yaw = CrewBody._yaw(at.basis)
	rig.rotation = Vector3(0, yaw, 0)
	doing = STAND
	arrived = true
	charging = false
	boss = null
	speed = 0.0
	spin = 0.0
	turn = {}
	vel = Vector2.ZERO
	side_now = 0.0
	gives = 0.0
	on_run = false
	placed = true
	to = {}
	total = 0.0          # (or the walk he hadn't finished goes on from here)
	gone = 0.0
	wait = 0.0
	if moves != null:
		moves.reset()
	if fires != null:
		fires.reset()
	if body != null:
		body.reset()
		running.off()
	_stand(0.0)


## Backwards, with you by the shoulder: his own walk the other way round, as
## fast as he's moved.
func _backing() -> void:
	_find_body()
	if running != null and is_instance_valid(running):
		running.on = false
	on_run = false
	yaw = rig.rotation.y
	var c := _gait()
	if clip != c or man.anim != c:
		_play(c, 0.25, 0.1)
	var k := maxf(backs, 0.1) / float(_gait_of()[0])
	var stride := clampf(sqrt(k), 0.35, 1.12)
	man.clip_speed(-clampf(k / stride, 0.3, 2.1))
	if body == null:
		return
	body.walking = backs > 0.15
	body.in_step = true
	body.stride = stride
	body.runs_on = []
	body.lands = float(ARMED[2]) - 0.03 if c == WALK_GUN else 0.0
	body.still = false
	body.afloor = false


## And there he stops, on his feet as they are.
func backs_done() -> void:
	backs = -1.0
	yaw = rig.rotation.y
	doing = STAND
	arrived = true
	speed = 0.0
	spin = 0.0
	turn = {}
	to = {}
	total = 0.0
	gone = 0.0
	_find_body()
	if body != null:
		body.walking = false
		body.stride = 1.0
		body.upright = true
	_stand(0.4)


## (a man his place drives has another CrewBody than the one he came with)
func _find_body() -> void:
	if body != null and is_instance_valid(body):
		return
	body = null
	for c in man.skeleton().get_children():
		if c is CrewBody:
			body = c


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
	led = 0.0
	placed = false
	side_now = 0.0                 # (his way starts where he is, beside yours or not)
	to = {"at": points[-1], "yaw": face}
	runs = fast
	_sets_off()
	if fast:
		_his_run()
		if man != null:
			man.end_gesture()      # (his arms are for running now)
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
		if fast and doing == TURN and man != null and pose == "" and not armed() and not clip in LOOSE and not clip in ALERT:
			_play(LOOSE[0], 0.3)       # (nobody turns to run off with his arms folded)
	return true


## His rifle or his hand comes down first.
func _sets_off() -> void:
	charging = false
	if moves != null and moves.busy():
		moves.ease()
		wait = maxf(wait, moves.left())


## On the way he's just been sent (`go`, at a run) he fires at this: a point or
## a figure (Node3D), or straight ahead. `past`: not before he has come by this
## place on his way. He stops firing as he gets there. False: he hasn't both
## hands on a DC-15S, and just runs.
func charge(at: Variant = null, past := Vector3.INF) -> bool:
	opens = 0.0
	if not runs or not _at_arms() or not RunFire.can(man):
		return false
	charging = true
	if past != Vector3.INF:
		var near := INF
		var so_far := 0.0
		for i in way.size() - 1:
			var p := Geometry2D.get_closest_point_to_segment(Vector2(past.x, past.z), way[i], way[i + 1])
			var off := p.distance_to(Vector2(past.x, past.z))
			if off < near:
				near = off
				opens = so_far + way[i].distance_to(p)
			so_far += way[i].distance_to(way[i + 1])
	fires = RunFire.on_rig(man)
	fires.clear = _free
	fires.target = at
	fires.wide = WIDE if at is Node3D else 0.0
	fires.ends = "armour" if at is DroidRig else "body" if at is TrooperRig else "air"
	return true


## Is none of the others in his line of fire?
func _free(from: Vector3, to: Vector3) -> bool:
	for m: LiveMan in stage.men.values():
		if m == self or m.rig == null or not m.rig.visible or is_same(m.rig, fires.target):
			continue
		var at := Vector2(m.rig.global_position.x, m.rig.global_position.z)
		if Geometry2D.get_closest_point_to_segment(at, Vector2(from.x, from.z), Vector2(to.x, to.z)).distance_to(at) < ROOM:
			return false
	return true


## Half a step behind him, wherever he goes.
func follow(who: LiveMan, on_side: float, back := KEEP) -> void:
	_sets_off()
	boss = who
	keep = back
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


## Off that way, for as long as this goes on being said each frame.
func leads(dir: Vector2, at_pace: float, fast: bool) -> void:
	var from := pos()
	var far := 3.0 if fast else 1.7
	boss = null
	led = at_pace
	to = {"led": true}
	runs = fast
	if fast:
		_his_run()
	way = PackedVector2Array([from, from + dir * far])
	total = far
	gone = 0.0
	wait = 0.0
	_sets_off()
	arrived = false
	if doing == STAND:
		doing = TURN if absf(angle_difference(yaw, atan2(dir.x, dir.y))) > 0.9 else GO
		turn = {}


func stay(most := INF) -> void:
	var was_led := led > 0.0
	led = 0.0
	boss = null
	if was_led:
		var on := 0.10 + speed * speed * 0.5 / (BRAKE_RUN if on_run else BRAKE * 1.6) if doing == GO else 0.0
		total = minf(total, gone + minf(on, most))
		var end := _on(total)
		to = {"at": Vector3(end.x, rig.position.y, end.y), "yaw": null, "halt": true}
		return
	if doing == GO:
		# (he stops within a step, not dead)
		total = minf(total, gone + 0.15 + speed * speed * 0.5 / (BRAKE_RUN if on_run else BRAKE))
		to = {"at": rig.position, "yaw": null}


func face(at: Vector3) -> void:
	if doing == GO or not arrived and to.has("at"):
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
	if moves != null and (free or backs >= 0.0) and is_instance_valid(rig):
		moves.stands = false      # (somebody else moves him: down it comes meanwhile)
		moves.tick(delta)
	if backs >= 0.0 and man != null and is_instance_valid(rig):
		_backing()
		return
	if talk > 0.0:
		talk -= delta
		if talk <= 0.0 and is_instance_valid(man) and man.flow != null:
			man.flow.talking = false
	if free or rig == null or not is_instance_valid(rig):
		if free and running != null and is_instance_valid(running):
			running.on = false
		return
	if boss != null:
		_trail()
	_mind(delta)
	if body != null:
		body.walking = doing == GO and speed > 0.1
		_steps_as()
		body.lands = float(ARMED[2]) - 0.03 if clip == WALK_GUN else 0.0
		body.afloor = false
		body.still = false
		body.leans = clip == RunFire.CLIP
		# (a man on a seat has his boots where his clip has them)
		var stands := not seated and (doing != STAND or pose == "" or pose in LOOSE)
		body.floor_at = stage.tread_y if stands and stage.place != null and stage.place.floor_at.is_valid() else Callable()
		seated = false
		body.upright = doing == TURN or (doing == STAND and pose == "")
		body.loose = clip in CrewWalk.HANGING
		running.on = on_run and doing == GO and clip != RunFire.CLIP
		running.push = clampf((speed - was) / maxf(delta, 0.001), -6.0, 6.0) if running.on else 0.0
		running.bend = spin * speed if running.on else 0.0
		running.speed = speed
		body.gaze = Vector3.INF if clip == RunFire.CLIP else looks if looks != Vector3.INF else work
		if man.flow != null:
			man.flow.minds = doing == STAND and looks != Vector3.INF and not man.is_gesturing()
		if moves != null:
			moves.body = body
			moves.stands = doing != GO
			moves.on_feet = stands
			moves.whom = _officer()
			moves.tick(delta)
	if fires != null:
		if charging and on_run and doing == GO and gone >= opens and total - gone > LAST_SHOT:
			fires.start(fires.target)
			# (ten of them together are no louder than one alone)
			fires.loud = -linear_to_db(sqrt(maxf(1.0, stage.firing())))
		else:
			fires.stop()
	match doing:
		STAND:
			_standing(delta)
		TURN:
			_turning(delta)
		GO:
			_going(delta)


## What his body goes by for his boots: the steps of the clip he's in.
func _steps_as() -> void:
	body.in_step = clip.begins_with("walk/") or clip == WALK_GUN
	body.runs_on = (CrewLife.RUNS[_run_of(clip)] as Array).slice(2) if clip.begins_with("run/") else []


func _standing(delta: float) -> void:
	speed = 0.0
	if boss != null:
		var gap := total - gone
		if gap > keep + (0.55 if lane < 0.0 else 0.8):      # (one of two a moment after the other)
			doing = GO
			_sets_off()
			return
		if gap < keep + 0.4 and boss.doing == STAND and turn.is_empty() and boss.arrived and looks == Vector3.INF:
			pass
	if pose != "" or moves != null and moves.busy():
		return
	stood -= delta
	if man != null and stood > 0.0 and not man.is_gesturing() and (man.clip_left() < 0.6 or _ran_out()):
		stood = 0.0      # (one that doesn't go round: on to the next before it stands still)
	if stood <= 0.0 and man != null and not man.is_gesturing():
		_stand(0.8)


## His clip came to its end while he was turning round: he'd stand like a post
## till his next one was due.
func _ran_out() -> bool:
	return clip != "" and man.anim == clip and man._player != null and man._player.current_animation == ""


## He's been told to go, and waits for his turn: that can be six seconds, and
## his way of standing may not last that long.
func _waits() -> void:
	if man == null or pose != "" or man.is_gesturing() or not (clip in CALM or clip in ALERT or clip in ARMED_WAYS):
		return
	if man.clip_left() < 0.6 or _ran_out():
		_stand(0.8)


func _turning(delta: float) -> void:
	var there := gone >= total - 0.12 or total < 0.12
	if not there:
		if wait > 0.0:
			wait -= delta
			_waits()
			return
		var off := _face(_heading(), delta, 0.5 if led > 0.0 else (0.75 if runs else 0.85))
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
		_waits()
		return
	var fast := runs
	var want := led if led > 0.0 else pace if pace > 0.0 else ((RunFire.PACE if charging else RUN_PACE) * float(run.get("pace", 1.0)) * _together() if runs else float(life.pace))
	var push := PUSH_RUN if runs or led > 0.0 else PUSH
	var brake := BRAKE_RUN if on_run else BRAKE
	var end := total
	if boss != null:
		# As fast as he goes, and a little faster while he's behind.
		var gap := total - gone - keep
		want = clampf(boss.speed + gap * 1.3, 0.0, 4.6)
		fast = want > FROM_RUN + (0.0 if on_run else 0.3)
		push = PUSH_RUN
		end = total - keep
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
	var way_out := _gives_way(dir, right) if on_run or boss != null else Vector2.ZERO
	want *= 1.0 + way_out.y
	was = speed
	if on_run and want > speed:
		push = lerpf(OFF, LEVELS, speed / want)
	speed = move_toward(speed, want, (push if want > speed else maxf(brake, push)) * delta)
	var aside := side if boss == null else lane
	# (in a doorway everybody is in the middle, and at the end he's on his mark)
	var room := stage.beside(here, right * aside)
	var on := _on(minf(gone + 0.7, total))
	room = minf(room, stage.beside(on, right * aside))
	var fades := clampf((end - gone) / 1.2, 0.0, 1.0) if boss == null else 1.0
	fades *= clampf(gone / 0.8, 0.0, 1.0)
	side_now = move_toward(side_now, aside * room * fades, (0.9 if on_run else 0.45) * delta)
	if boss == null or on_run:
		way_out.x *= clampf((end - gone) / 0.5, 0.0, 1.0)
	way_out.x *= minf(stage.beside(here, right * (side_now + way_out.x)), stage.beside(on, right * (side_now + way_out.x)))
	gives = move_toward(gives, way_out.x, 1.2 * delta)
	var off := _turn_to(atan2(dir.x, dir.y), delta, VEER_RUN if on_run or led > 0.0 else VEER)
	var on_it := speed * clampf(1.25 - off / 1.1, 0.08, 1.0)
	gone = minf(gone + on_it * delta, total)
	var p := _on(gone) + right * (side_now + gives)
	var stood_at := pos()
	rig.position = Vector3(p.x, rig.position.y, p.y)
	_floor(delta)
	# Which of the two he's in: he falls into a run, and out of it again.
	var run_now := fast and speed > (1.0 if on_run else 1.1) or (on_run and speed > FROM_RUN)
	if runs and boss == null:
		# (sent at a run he's in it from the first step, and until he's all but there)
		run_now = total - gone > 1.4 or on_run and speed > 0.85
	var c := _run_clip() if run_now else _gait()
	if c != clip:
		var from := _phase(c)
		on_run = run_now
		_play(c, 0.3 if run_now else 0.36, from)
		if body != null:
			_steps_as()
		beat = from
	on_run = run_now
	var g := _gait_of()
	var k := maxf(on_it, 0.3 if on_run else 0.12) / float(g[0])
	var stride := clampf(sqrt(k), 0.35, 1.12)
	var rate := clampf(k / stride, 0.5, 1.6)
	if boss != null and not on_run:
		beats = rate / float(g[1])
		_drift_off(delta)
		rate *= 1.0 + drift
		stride = clampf(k / rate, 0.35, 1.2)
	if on_run:
		# Faster is longer steps more than it is quicker ones, and getting
		# going or stopping is short ones. Together they always come to his
		# speed: his boots don't slide.
		_drift_off(delta)
		rate = clampf(float(run.get("step", 1.0)) * pow(k, 0.4), 0.8, 1.5)
		beats = rate / float(g[1])
		rate *= 1.0 + drift
		stride = k / rate
		var most := maxf(LONGEST, FARTHEST / (float(g[0]) * float(g[1])))
		if stride > most:
			stride = most
			rate = k / most
	if body != null:
		body.stride = stride
	if man != null:
		man.clip_speed(rate)
	if on_run and man != null:
		var u := man.clip_phase()
		if _lands(u, float(g[2])) or _lands(u, float(g[4])):
			_footfall()
		beat = u
		steps = 0.0
	else:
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


## Has a boot come down since the last frame: the one that lands so far
## through his run?
func _lands(u: float, mark: float) -> bool:
	return fposmod(u - mark, 1.0) < fposmod(beat - mark, 1.0) and fposmod(u - beat, 1.0) < 0.5


## Two men side by side in step look like one man twice: they drift apart, or
## past each other if one's steps are quicker anyway.
func _drift_off(delta: float) -> void:
	var by := 0.0
	var mine := man.clip_phase() if man != null else 0.0
	var apart := IN_STEP if on_run else IN_STEP_WALK
	for o: LiveMan in stage.men.values():
		if o == self or o.on_run != on_run or not on_run and o.boss == null or o.doing != GO or o.man == null or not o.rig.visible or o.pos().distance_to(pos()) > 6.0:
			continue
		var d := wrapf(mine - o.man.clip_phase(), -0.5, 0.5)
		if absf(d) > apart:
			continue
		var goes := beats - o.beats
		if absf(goes) < 0.04:
			goes = d if absf(d) > 0.004 else float(get_instance_id() - o.get_instance_id())
		by += signf(goes) * (1.0 - 0.5 * absf(d) / apart)
	drift = lerpf(drift, clampf(by, -1.0, 1.0) * (DRIFTS if on_run else DRIFTS_WALK), 1.0 - exp(-6.0 * delta))


## How far off in their steps (0 to 0.5 of a round) the men who run beside him
## would be, were he there in his.
func _in_step(at: float) -> float:
	var least := 0.5
	for o: LiveMan in stage.men.values():
		if o != self and o.on_run and o.doing == GO and o.man != null and o.rig.visible and o.pos().distance_to(pos()) < 6.0:
			least = minf(least, absf(wrapf(at - o.man.clip_phase(), -0.5, 0.5)))
	return least


## Who runs doesn't run into anybody: he looks where the two of them will be
## nearest, and goes a little to the side of that (x: metres to his right, in
## all) and a little slower or quicker (y). Two who run both give way, a man who
## stands or walks doesn't. (Uro and Marker ran straight through each other.)
## Who walks after somebody goes round those who stand about, and the people of
## the place, who are only circles here.
func _gives_way(dir: Vector2, right: Vector2) -> Vector2:
	var by := Vector2.ZERO
	var most := Vector2(-0.6, 0.6)
	for o: LiveMan in stage.men.values():
		if o == self or o == boss or o.boss == self or o.rig == null or not is_instance_valid(o.rig) or not o.rig.visible or absf(o.rig.position.y - rig.position.y) > 1.0:
			continue
		if not on_run and o.doing == GO:
			continue
		var too := o.on_run and o.doing == GO
		var his := Vector2(sin(o.yaw), cos(o.yaw))
		var nears := (his * o.speed if o.doing == GO else Vector2.ZERO) - dir * speed
		# (from where they'd be if neither had made room yet)
		var from := o.pos() - pos() + right * gives
		if too:
			from -= Vector2(-his.y, his.x) * o.gives
		var when := -from.dot(nears) / maxf(nears.length_squared(), 0.01)
		if from.dot(dir) < -0.8 or when < 0.0 and from.length() > SHOULDERS:
			continue
		var at := from + nears * clampf(when, 0.0, 0.9)
		if not too:
			# (he comes no nearer to this one, whoever else is in his way)
			var off := at.dot(right)
			if absf(at.dot(dir)) < 0.7 and off > 0.02:
				most.y = minf(most.y, off - SHOULDERS)
			elif absf(at.dot(dir)) < 0.7:
				most.x = maxf(most.x, off + SHOULDERS)
			continue
		var short := SHOULDERS - at.length()
		if short <= 0.0:
			continue
		if at.length() < 0.03:
			at = -right if his.dot(dir) < 0.0 or get_instance_id() > o.get_instance_id() else right
		at = -at.normalized() * short * 0.5
		by += Vector2(at.dot(right), at.dot(dir))
		if his.dot(dir) > 0.6:
			# (through a door together, whoever is behind lets the other go first)
			by.y += short * (-0.8 if from.dot(dir) > 0.0 else 0.2)
	for c: Array in (stage.place.movers if stage.place != null else []):
		var from := (c[0] as Vector2) - pos() + right * gives
		var ahead := from.dot(dir)
		var off := from.dot(right)
		if ahead < -0.4 or ahead > 0.7 + speed * 0.7 or absf(off) > SHOULDERS:
			continue
		# (once he has begun to go round one side, that's the side)
		var left := off > 0.0 if absf(gives) < 0.1 or absf(off) > 0.4 else gives < 0.0
		if left:
			most.y = minf(most.y, off - SHOULDERS)
		else:
			most.x = maxf(most.x, off + SHOULDERS)
	by.x = clampf(by.x, most.x, most.y) if most.x < most.y else (most.x + most.y) * 0.5
	return Vector2(clampf(by.x, -0.6, 0.6), clampf(by.y, -0.45, 0.15))


## Each runs at his own pace, but they get there as a squad: whoever is behind
## catches up, and a man far out in front takes it a little easier.
func _together() -> float:
	if boss != null or not to.has("at"):
		return 1.0
	var mine := total - gone
	var next := INF
	var last := 0.0
	for o: LiveMan in stage.men.values():
		if o == self or not o.runs or o.doing != GO or o.boss != null or not o.to.has("at") or not o.rig.visible or (o.to.at as Vector3).distance_to(to.at) > TOGETHER:
			continue
		var his := o.total - o.gone
		if his < mine:
			next = minf(next, mine - his)
		else:
			last = maxf(last, his - mine)
	if next < INF:
		return 1.0 + clampf((next - 1.7) * 0.07, 0.0, 0.14)
	return 1.0 - clampf((last - 4.0) * 0.03, 0.0, 0.08)


## The way he runs: his own if he's one of the crew, else one that nobody else
## here has.
func _his_run() -> void:
	if not run.is_empty():
		return
	var who := stage.cast_of(id) if stage.trooper_of(id).is_empty() else id
	var taken := []
	for o: LiveMan in stage.men.values():
		if o != self:
			taken.append(String((o.run if not o.run.is_empty() else CrewLife.RUNNERS.get(stage.cast_of(o.id), {})).get("run", "")))
	run = CrewLife.runner(who if CrewLife.RUNNERS.has(who) else id, taken)
	if running != null and is_instance_valid(running):
		running.way = run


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


## The floor under him. His boots find their own (CrewBody): he's on his way
## up a step before he's on it, and down it, without a jolt.
func _floor(delta: float) -> void:
	var y := stage.floor_y(pos())
	if doing == GO and speed > 0.1:
		var dir := Vector2(sin(yaw), cos(yaw))
		var on := pos() + dir * speed * 2.0 / CLIMBS
		var under := y
		y = (stage.floor_y(on - dir * 0.2) + stage.floor_y(on) + stage.floor_y(on + dir * 0.2)) / 3.0
		# (off a gunship's deck he drops once he's over its edge, not before)
		if y < under and stage.place is SoiLand and (stage.place as SoiLand).aboard(pos()):
			y = under
	if absf(rig.position.y - _high) > 0.0005:
		_climb = 0.0   # (somebody put him there)
	var off := rig.position.y - y
	var goes := (_climb + CLIMBS * off) * delta
	var left := exp(-CLIMBS * delta)
	_high = y + (off + goes) * left
	_climb = (_climb - CLIMBS * goes) * left
	rig.position.y = _high


## What he stands on moved, and took him along.
func carried(by: Vector3) -> void:
	rig.position += by
	_high += by.y
	if body != null:
		body.carried(by)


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
	var set_: Variant = comms.look_at() if comms != null else null
	if set_ is Vector3:
		looks = set_
	elif look is LiveMan:
		looks = (look as LiveMan).eyes()
	elif look is Vector3:
		looks = look
	elif doing == GO or (doing == TURN and gone < total - 0.1):
		var on := CrewPaths.at(way, minf(gone + (3.0 if on_run else 1.9), total))
		looks = Vector3(on.x, rig.position.y + 1.45, on.y) if boss == null or total - gone > 1.6 else Vector3.INF
	elif moves != null and moves.raised() and _officer() != Vector3.INF:
		if not _minds_him:
			_minds_him = true
			_minded = looks
		looks = _officer()      # (his head follows them as they walk by)
		return
	else:
		if _minds_him:
			looks = _minded
		if look_in > 0.0:
			look_in -= delta
			if look_in <= 0.0:
				looks = next_look
	_minds_him = false


# ---------------------------------------------------------------- his clips

## With a rifle in his hands. (On his back or under a cloak it leaves them to him.)
func armed() -> bool:
	return _has_gun() and man.slung < 0.5


func _has_gun() -> bool:
	return man != null and man.armed and man.gun_node() != null and man.gun_node().visible


## Both his hands on it: with his helmet under one arm it hangs from the other hand.
func _at_arms() -> bool:
	return armed() and not has_hat()


func has_hat() -> bool:
	return moves != null and moves.has_hat()


func _run_clip() -> String:
	if run.is_empty():
		_his_run()       # (he follows somebody who runs)
	if charging and _at_arms():
		return RunFire.CLIP
	return "run/" + String(run.run) + ("_gun" if _at_arms() else "")


func _gait() -> String:
	if _at_arms():
		return WALK_GUN
	return "walk/" + _own_gait()


## His way of walking. (A step or two he takes plainly: nobody gets his datapad out for that.)
func _own_gait() -> String:
	return "plain" if String(life.gait) == "pad" and (boss == null and total < 1.5 or has_hat()) else String(life.gait)


func _gait_of() -> Array:
	if on_run:
		return CrewLife.RUNS["fire" if clip == RunFire.CLIP else String(run.run)]
	return ARMED if _at_arms() else CrewLife.GAITS[_own_gait()]


## The clip of a run: which one.
static func _run_of(c: String) -> String:
	return c.trim_prefix("run/").trim_suffix("_gun") if c.begins_with("run/") else ""


func _marks(c: String) -> Array:
	if c == WALK_GUN:
		return ARMED
	if c.begins_with("run/"):
		var r: Array = CrewLife.RUNS[_run_of(c)]
		return [r[0], r[1], r[2], r[3], r[5]]
	return CrewLife.GAITS.get(c.trim_prefix("walk/"), [1.2, 1.1]) + [0.0, 0.6, 0.1]


## Where in his next clip he goes on: on the boot he's on now, or off on
## whichever is free.
func _phase(c: String) -> float:
	if man == null:
		return -1.0
	if clip == WALK_GUN or clip.begins_with("run/") or clip.begins_with("walk/") and CrewLife.GAITS.has(clip.trim_prefix("walk/")):
		return fposmod(man.clip_phase() - float(_marks(clip)[2]) + float(_marks(c)[2]), 1.0)
	var left := body != null and body.left_first()
	var off := float(_marks(c)[3 if left else 4])
	if not c.begins_with("run/"):
		return off
	# (men who set off together don't all set off on the same leg)
	var other := float(_marks(c)[4 if left else 3])
	if _in_step(off) < IN_STEP and _in_step(other) > _in_step(off) + 0.1:
		off = other
	return fposmod(off + randf_range(-0.05, 0.05), 1.0)


## One of his ways of standing, not the one his neighbour has.
func _stand(blend: float) -> void:
	if left_alone:
		return
	stood = randf_range(8.0, 20.0)
	if man == null:
		return
	if pose != "":
		if clip != pose:
			_play(pose, maxf(blend, 0.0))
		return
	var near := stage.clips_near(self)
	if has_hat():
		_play(_rarest(UNDER_ARM.slice(0, 2) if armed() else UNDER_ARM, near), blend)
		return
	if armed():
		# (a longer one than the carbine would have its muzzle in the deck)
		var ways := ARMED_WAYS if stage.at_ease and not stage.alert and man.gun == "" else AT_ARMS
		if not man.has_clip(AT_ARMS[2]):
			# (a place that makes its own men may not have given them that library)
			ways = ways.filter(func(c: String) -> bool: return c != AT_ARMS[2])
		if comms != null and comms.t < LiveComms.TAP_ALL:
			# (both his hands are at the set on his wrist: his rifle hangs right under them)
			ways = [AT_ARMS[0]]
		_play(_rarest(ways, near), blend)
		return
	if comms != null and comms.talks:
		_play(LOOSE.pick_random(), blend)
		return
	if stage.alert:
		_play(_rarest(ALERT, near), blend)
		return
	if at_work:
		_play("unarmed_idle", blend)
		return
	# (a kit bag hangs from his hand: no folded arms, and no hand in his belt)
	if held != "" and not held in LiveThings.BOTH and thing != null:
		_play(_rarest(LOOSE, near), blend)
		return
	var ways: Array = (life.get("stands", CALM) as Array).filter(func(c): return c in CALM and not _taken(c, near) and c != clip)
	_play(ways.pick_random() if not ways.is_empty() else _rarest(CALM, near), blend)


## How many near him stand like that, or as good as.
func _taken(c: String, near: Dictionary) -> int:
	var n: int = near.get(c, 0) * 2
	for group: Array in ALIKE:
		if c in group:
			for o in group:
				if o != c:
					n += near.get(o, 0)
	return n


## The way of standing the fewest of them have, and not the one he has now.
func _rarest(ways: Array, near: Dictionary) -> String:
	var best := []
	var least := 1 << 20
	for c in ways:
		var n := _taken(c, near) * 2 + (1 if c == clip else 0)
		if n < least:
			least = n
			best = []
		if n == least:
			best.append(c)
	return best.pick_random()


func _play(c: String, blend: float, at := -1.0) -> void:
	clip = c
	if man == null:
		return
	if not man.has_clip(c):
		push_warning("Live scene: no such clip: " + c)
		return
	_reads(c in READS)
	if not (c.begins_with("walk/") and CrewLife.GAITS.has(c.trim_prefix("walk/")) or c == WALK_GUN or c.begins_with("run/")):
		man.clip_speed(randf_range(0.94, 1.05))
	man.play_anim(c, blend, at)


## The datapad he looks at while he walks or stands reading.
func _reads(yes: bool) -> void:
	yes = yes and held == "" and not full and not armed()
	if not is_instance_valid(_pad) and yes:
		_pad = man.hand_prop(CrewWalk._datapad())
	if is_instance_valid(_pad):
		_pad.visible = yes


## [clip id lib/clip]: once, laid over the way he stands if it's his arms, or
## all of him if it's more than that.
func once(c: String, pace_ := 1.0) -> void:
	if c == GunSalute.SALUTE and moves != null and moves.salute(ParadeMoves.SALUTES, pace_):
		return
	if c == GunSalute.SALUTE and _at_arms():
		if salute == null:
			salute = GunSalute.new(self)
		if salute.go(pace_):
			return
	if c == GunSalute.SALUTE and has_hat() and armed():
		c = "gest/nod"       # (there's no hand left for it)
	if man != null and not (c in PLANTED and man.flow != null and man.flow.gesture(c, true)):
		man.gesture(c, 0.3, pace_)
	if body != null:
		body.shake(c)


## [brace id]: the rifle in his hands up before him for whoever walks by.
## False: he hasn't both of them on a DC-15S.
func braces(secs := ParadeMoves.BRACES, late := 0.0) -> bool:
	return _parade() and moves.brace(secs, 1.0, late)


## [salute id] with his helmet under his arm. False: it isn't there, or his
## rifle's in the other hand.
func salutes(secs := ParadeMoves.SALUTES, late := 0.0) -> bool:
	return _parade() and moves.salute(secs, 1.0, late)


## The eyes of whoever he does it for.
func _officer() -> Vector3:
	if for_whom != null and is_instance_valid(for_whom.rig):
		return for_whom.eyes()
	return stage.your_eyes() if stage.me != null and self != stage.me else Vector3.INF


func at_ease(late := 0.0) -> void:
	if moves != null:
		moves.ease(late)


## [helmet id arm]: off his head and under his left arm, from now on.
func under_arm() -> void:
	if has_hat() or not _parade():
		return
	if Cast.info(stage.cast_of(id)).get("helmet_locked", false):
		push_warning("Live scene: %s never takes his helmet off" % id)
		return
	man.wear(true)       # (it's his own, whether he had it on or not)
	if not moves.helmet(true):
		man.wear(hat)
		return
	hat = false
	LiveStage.show_up(moves.hat.hat)
	if doing == STAND and pose == "":
		_stand(0.5)


## [helmet id on|off]
func wears(helmet: bool) -> void:
	var had := has_hat()
	if had:
		moves.helmet(false)
	man.wear(helmet)
	hat = helmet
	if had and doing == STAND and pose == "":
		_stand(0.5)


func _parade() -> bool:
	if man == null:
		return false
	if not is_instance_valid(body):
		# (somewhere he's had another one since)
		_find_body()
		if body == null:
			return false
		body.after = _posed
	if moves == null:
		moves = ParadeMoves.new(man, body)
		moves.stands = doing != GO
	moves.body = body
	return true


## He laughs to himself, and you hear it.
func chuckle(voice := "") -> void:
	if body != null and body.active:
		body.chuckle()
	Voice.grunt(voice, "chuckle", {"at": rig, "unit": 4.0, "db": -3.0})


## [carry id bag]: it hangs from his right hand; `lift`: he holds it up in
## front of him. "off": it's gone.
func carry(what: String, lift := false) -> void:
	up = lift
	if what == held:
		if thing != null and not lift:
			thing.visible = true       # (he had only just reached for it)
		return
	if thing != null:
		thing.queue_free()
		thing = null
	var both := held in LiveThings.BOTH and what in LiveThings.BOTH    # (his hands stay where they are)
	held = what
	if not both:
		_hand = Vector3.INF
	if man == null or body == null:
		return
	_reads(clip in READS)
	if not both:
		_arms.free_up()
	thing = LiveThings.make(what)
	if thing == null:
		held = ""
		return
	thing.top_level = true
	rig.add_child(thing)
	thing.visible = not lift       # (he takes it from up there)
	LiveStage.show_up(thing)
	thing.global_position = man.palm_point("r")
	if doing == STAND and pose == "" and not armed() and not clip in LOOSE and not clip in ALERT:
		_stand(0.6)


## What his hands do, once everything else has posed him.
func _posed(delta: float) -> void:
	if _has_gun():
		man.gun_follow()     # (his back, his hips and his run have moved his arms since: the rifle goes where they are now)
	if salute != null and salute.busy():
		salute.apply(delta)
	if moves != null:
		moves.apply(delta)
	if held in LiveThings.BOTH:
		_in_arms(delta)
	else:
		if thing != null:
			_hands(delta)
		_arms.apply(man, delta)      # (they sink back from what they had hold of)
	if comms != null and comms.busy():
		comms.apply(delta)
	if feels != null:
		feels.apply(delta)
		if feels.over():
			feels = null


## [comms id on|off|hold|tap] (hold: he listens, whoever is talking), and whoever talks over the radio.
func on_comms(what: String) -> void:
	if man == null or body == null:
		return
	if comms == null:
		comms = LiveComms.new(self)
	match what:
		"tap", "cut":
			if not has_hat():      # (that arm is taken)
				comms.tap()
				if doing == STAND and pose == "" and armed() and clip != AT_ARMS[0]:
					_stand(0.4)
		_:
			comms.listens = what == "hold"
			comms.talk(what != "off")
			# (nobody stands with folded arms and one hand at his ear, nor looks
			# all round him from a crouch while he talks into his wrist)
			if what != "off" and doing == STAND and pose == "" and not armed() and not clip in LOOSE:
				_stand(0.6)


## Where he carries a box, as he sees it: under his chest, and as far out as his
## belly plate, his thighs and his chest, bent forward, need. On the run up
## against him, over his thighs.
static func box_at(rig_: TrooperRig, me: Transform3D, chest: Vector3, hugs := 0.0) -> Vector3:
	var belly := (me.affine_inverse() * rig_.bone_pos("pelvis")).z
	var bent := maxf(-rig_.chest_faces().normalized().y, 0.0)
	return Vector3(chest.x * 0.7, clampf(chest.y - lerpf(0.25, 0.17, hugs), 0.55, 1.2), maxf(chest.z + 0.33 + 0.25 * bent, belly + lerpf(0.33, 0.20, hugs)))


## Something that takes both arms: against his chest, going up and down with
## it, a hand under each side.
func _in_arms(delta: float) -> void:
	if thing == null or not is_instance_valid(thing):
		return
	var me := rig.global_transform
	var b := me.basis.orthonormalized()
	var chest := me.affine_inverse() * man.bone_pos("chest")
	# (on the run he holds it up against him: on arms that hang nearly straight
	# his elbows jerk with every step)
	_hugs = lerpf(_hugs, smoothstep(1.6, 3.0, speed), 1.0 - exp(-4.0 * clampf(delta, 0.0, 0.05)))
	var flat := held in ["tray", "trays"]       # (level, on two flat hands)
	var to := Vector3(chest.x * 0.7, clampf(chest.y - lerpf(0.20 if flat else 0.30, 0.17, _hugs), 0.55, 1.2), chest.z + lerpf(0.31, 0.28, _hugs))
	if held == "box":
		to = box_at(man, me, chest, _hugs)
	# (on his knees, while he sits: held out before his belt it would be in them)
	var sat := flat and pose in ["sitting_idle", "life/sit_down"]
	_laps = move_toward(_laps, 1.0 if sat else 0.0, delta / 0.5) if _hand != Vector3.INF else (1.0 if sat else 0.0)
	var knees := smoothstep(0.0, 1.0, _laps)
	to = to.lerp(KNEES, knees)
	if _hand == Vector3.INF:
		_hand = to
		_sway = Vector3.ZERO
	var dt := clampf(delta, 0.001, 0.05)
	_hand = _hand.lerp(to, 1.0 - exp(-14.0 * dt))
	# (it tips a little with every step, and he hugs it closer when he runs)
	var tip := (to.y - _hand.y) * 2.2 * (1.0 - knees)
	var at := Transform3D(Basis(Vector3.RIGHT, (-0.04 * (1.0 - knees) if flat else -0.1) + tip * (0.5 if flat else 1.0)) * Basis(Vector3.BACK, clampf((chest.x - _hand.x) * 1.5, -0.12, 0.12) * (1.0 - knees)), _hand)
	thing.global_transform = me * at
	var grip: Vector2 = LiveThings.GRIP[held]
	for s in [1.0, -1.0]:
		if flat:
			_arms.on("l" if s > 0.0 else "r", "tray", CrewHands.on_tray(at, s, knees), 0.4)
			continue
		# (the box by its near half: that's as far as his arms go)
		var hold := at * Vector3(s * grip.x, grip.y, -0.05 if held == "box" else 0.03)
		_arms.on("l" if s > 0.0 else "r", "both", [hold, at.basis * Vector3(-0.12 * s, -0.12, 0.95), at.basis * Vector3(-s, 0.12, 0), 0.35], 0.4)
	_arms.apply(man, delta, {"both": Vector3(0.8, -0.75, -0.35), "tray": CrewHands.TRAY_ELBOW})


func _hands(delta: float) -> void:
	if thing == null or not is_instance_valid(thing):
		return
	_up = move_toward(_up, 1.0 if up else 0.0, delta / 0.75)
	if _up >= 1.0:
		thing.visible = true
	var w := smoothstep(0.0, 1.0, _up)
	if w > 0.0:
		# (out before his shoulder, his fist beside his chin, the way you hold a lantern up: through a slot
		# of glass you see his face, his hand and the bag under it. His elbow: low, and out from his side)
		var b := rig.global_basis.orthonormalized()
		var to: Vector3 = rig.global_position + b * (Vector3(-0.27, 1.63, 0.31) if held != "boots" else Vector3(-0.16, 2.0, 0.26))
		man.reach_hand("r", to, Vector3.UP, Vector3(-0.8, -1.0, -0.1) if held != "boots" else b * Vector3(-1.0, -0.6, 0.0), 1.0, w)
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
	var heavy := float(run.get("heavy", 0.0)) if on_run else 0.0
	foot.volume_db = (3.0 if on_run else 0.0) + 2.5 * heavy
	foot.pitch_scale = randf_range(0.93, 1.05) * (1.06 - 0.12 * heavy if on_run else 1.0)
	foot.play()
