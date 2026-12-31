class_name VetOut
extends VetPart
## Out again: the same lobby and the same street, this time as the General, in
## first person, behind the pilot. He knows where to stop and when to go. He
## holds up a hand and counts for you; the last of the two is beside you with a
## respirator on his back.
##
##   begin({})        over({"how": "won", "grazed": n})
##
## The one with the rifle never aims at you. If you are out in the open when he
## fires, he fires at the ground by the man beside you, and after that at him.

const FAST := 1.9                # times HubWalk's own walk
const LOW_EYE := 1.02            # your eyes, down behind something low

## Where they stop, one after another: what they are behind, where each of the
## three has his place, how many shots the pilot waits for, and the corners to
## go round on the way there.
const Y := VetLobbyKit.STREET_Y
const STOPS := [
	{"cover": "trolley", "pilot": Vector3(-1.95, 0, -17.5), "mate": Vector3(-4.08, 0, -15.9), "you": Vector3(-4.2, 0, -17.0), "low": true, "wait": 1, "way": []},
	{"cover": "pillar2", "pilot": Vector3(-3.05, 0, -9.05), "mate": Vector3(-3.3, 0, -11.2), "you": Vector3(-3.18, 0, -10.2), "wait": 1, "way": []},
	{"cover": "pillar1", "pilot": Vector3(3.0, 0, -4.25), "mate": Vector3(3.1, 0, -6.3), "you": Vector3(3.05, 0, -5.3), "wait": 2, "way": []},
	{"cover": "", "pilot": Vector3(-4.85, 0, -1.12), "mate": Vector3(-5.65, 0, -2.35), "you": Vector3(-4.95, 0, -1.98), "wait": 1, "way": [Vector3(-1.5, 0, -2.0)]},
	{"cover": "skip", "pilot": Vector3(-8.5, Y, 4.3), "mate": Vector3(-10.3, Y, 4.1), "you": Vector3(-9.4, Y, 4.0), "low": true, "wait": 1, "way": [Vector3(-0.75, 0, -0.6), Vector3(-0.8, 0, 1.0), Vector3(-5.3, Y, 5.7), Vector3(-7.6, Y, 4.35)]},
	{"cover": "wall2", "pilot": Vector3(-12.1, Y, 10.2), "mate": Vector3(-12.4, Y, 7.5), "you": Vector3(-12.4, Y, 9.0), "low": true, "wait": 2, "way": [Vector3(-11.3, Y, 5.6), Vector3(-12.6, Y, 6.6)]},
	{"cover": "speeder0", "pilot": Vector3(-23.2, Y, 6.6), "mate": Vector3(-20.95, Y, 6.4), "you": Vector3(-22.1, Y, 6.5), "low": true, "wait": 1, "way": []},
	{"cover": "corner", "pilot": Vector3(-29.8, Y, 3.6), "mate": Vector3(-30.0, Y, 4.9), "you": Vector3(-30.6, Y, 4.3), "wait": 0, "way": [Vector3(-27.9, Y, 6.5), Vector3(-29.2, Y, 6.2)]},
]

var walk := HubWalk.new()
var pilot: VetDashMan
var mate: VetDashMan
var gun: VetShooter
var fx: VetDashFx
var pad := Callable()            ## a test plays: () -> {"move": Vector2, "turn": Vector2 (pixels)}
var stop := 0
var grazed := 0
var missed_by := 0               # shots at the ground beside him
var clock := 0.0
var log_: Array = []
var going := false               # the pilot is on his way to `stop`
var _path := {}                  # who -> the points still before him
var _mate_wait := 0.0
var _aside := Vector3.ZERO       # how far he makes room for you
var _you_went := false           # you have left the last stop
var _shots_here := 0
var _hand := 0.0                 # how far his hand is up
var _wave := 0.0
var _arm := ""                   # which hand he holds up
var _hold := 0.0                 # how much of the arm is his own doing
var _from := []                  # how the arm was before
var _arms := {}
var _at_you := 0.0               # which way his hand is held, from his chest (radians)
var _at_on := INF                # the same, to where they go now
var _chest := 0.0                # which way that faces
var _said := 0
var _low := 0.0
var _leaving := false
var _rushed := false


func begin(what := {}) -> void:
	super(what)
	set_up("vet_lobby", ["night"])
	var p := place
	for e in [["pillar0", 0], ["pillar1", 1], ["pillar2", 2]]:
		var c := VetDashCover.new().setup(e[0], "pillar", VetLobbyKit.PILLARS[e[1]], Vector3(VetLobbyKit.PILLAR + 0.02, VetLobbyKit.H, VetLobbyKit.PILLAR + 0.02), 0.0, 99, false)
		c.margin = 0.3
		p.covers.append(c)
	var t: Node3D = p.trolley.node
	p.covers.append(VetDashCover.new().setup("trolley", "trolley", t.position + Vector3(0, 0, -0.11), Vector3(0.78, 1.12, 1.28), 0.0, 99, true))
	for c: VetDashCover in p.covers:
		if c.id in ["wall0", "wall2", "speeder0"]:
			c.hits = 99
	# The doors he forced.
	p._lift_to = 0.42
	p._lift_u = 0.41
	p.solids.drop("lift")
	p.solids.plan(p.boxes)
	pilot = _man("pilot", {"set": "loco", "flour": 0.3}, 0, "pilot")
	mate = _man("mate", {"set": "loco", "pack": true, "flour": 0.3}, 0, "mate")
	pilot.low_idle = true
	mate.low_idle = true
	pilot.rig._sk.skeleton_updated.connect(_read_arms)
	fx = VetDashFx.new().setup(p, cam)
	fx.men = [pilot, mate]
	p.add_child(fx)
	gun = VetShooter.new().setup(p.solids)
	p.add_child(gun)
	gun.aim_at = _aim
	gun.shot.connect(_shot)
	gun.glint.connect(_glint)
	walk.walls = p.walls
	walk.boxes = p.boxes
	walk.circles = p.circles
	walk.floor_at = p.floor_at
	walk.pos = STOPS[0].you
	walk.yaw = _yaw_to(walk.pos, Vector3(-1.6, 0, -15.3))
	cam.fov = 70.0
	hud.goal("Stay with the pilot")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pilot.take(_slot_of(STOPS[0]))
	hud.fade_in(0.6)
	gun.wake(2.2)


func _man(role: String, opts: Dictionary, i: int, key: String) -> VetDashMan:
	var r := VetMen.make(place, role, opts)
	place.men[role] = r
	var at: Vector3 = STOPS[i][key]
	var m := VetDashMan.new().setup(r, place, place.solids, Transform3D(Basis(Vector3.UP, 0.2), at))
	m.on_step = func(p: Vector3, v: float): Sfx.play_from("step_ground", place, p, -13.0 + minf(v, 5.0) * 1.2, 0.1)
	return m


static func _yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


func skip() -> void:
	_end()


func _end() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish({"how": "won", "grazed": grazed})


func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		walk.look((e as InputEventMouseMotion).relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func later() -> Array:
	return super() + [VetDashFx.looks()]


func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	var h := Vector2.ZERO
	if pad.is_valid():
		var d: Dictionary = pad.call()
		walk.look(d.get("turn", Vector2.ZERO))
		h = d.get("move", Vector2.ZERO)
	else:
		h = VetDash.keys()
	if walk.step(h, dt * FAST):
		Sfx.play_from("step_ground", place, walk.pos, -9.0, 0.08)
	_room(dt)
	_you(dt)
	_pilot(dt)
	_mate(dt)
	gun.tick(dt)
	place.tick(dt)
	fx.tick(dt)
	cam.transform = walk.eye() * fx.jolt(clock)
	if not _leaving and stop == STOPS.size() - 1 and walk.pos.x < -28.9 and walk.pos.z < 6.6:
		_leaving = true
		_note("done")
		gun.sleep()
		_go_dark()


## You don't go through the two of them: past, at arm's length.
func _room(dt: float) -> void:
	for m: VetDashMan in [mate, pilot]:
		var by := Vector2(walk.pos.x - m.pos.x, walk.pos.z - m.pos.z)
		var near := 0.58 - by.length()
		if near <= 0.0:
			continue
		var out := by.normalized() if by.length() > 0.02 else Vector2(1, 0)
		var by_him := out * minf(near, 8.0 * dt)
		# (straight at him: you slip round him, on the side away from the rifle)
		var at_him := -Vector2(walk.vel.x, walk.vel.z).dot(out)
		if m == pilot and at_him > 0.2:
			var round := out.orthogonal()
			by_him += round * signf(round.dot(Vector2(walk.pos.x - gun.eye.x, walk.pos.z - gun.eye.z))) * at_him * 0.8 * dt
		var to := walk.resolve(Vector2(walk.pos.x, walk.pos.z) + by_him)
		walk.pos.x = to.x
		walk.pos.z = to.y


func _go_dark() -> void:
	hud.goal("")
	if DisplayServer.get_name() != "headless":
		await get_tree().create_timer(0.7, false).timeout
		await hud.fade_out(0.5)
	_end()


# ================================================================ you

## You get down by yourself behind something low.
func _you(dt: float) -> void:
	var down := false
	for c: VetDashCover in place.covers:
		if not c.low or not c.stands or c.kind == "bench":
			continue
		var s := c.slot(walk.pos, gun.eye, 0.55, true, place.solids)
		if not s.is_empty() and float(s.far) < 1.25:
			down = true
			break
	var fast := Vector2(walk.vel.x, walk.vel.z).length() > 1.9
	_low = lerpf(_low, 1.0 if down and not fast else 0.0, 1.0 - exp(-(7.0 if down else 5.0) * dt))
	walk.tall = lerpf(HubWalk.EYE, LOW_EYE, _low)


## Could he hit you where you are?
func open_() -> bool:
	return place.solids.ray(gun.eye, walk.pos + Vector3.UP * (walk.tall - 0.5), 0.12).is_empty()


# ================================================================ the pilot

func _slot_of(s: Dictionary) -> Dictionary:
	for c: VetDashCover in place.covers:
		if c.id == s.cover:
			return c.slot(s.pilot, gun.eye, pilot.room_for(c.low), true, place.solids)
	return {}


func _pilot(dt: float) -> void:
	var s: Dictionary = STOPS[stop]
	pilot.threat = gun.state == VetShooter.AIM
	mate.threat = pilot.threat
	if going:
		var left: Array = _path.pilot
		var to: Vector3 = (left[0] if not left.is_empty() else s.pilot) - pilot.pos
		to.y = 0.0
		if not left.is_empty():
			if to.length() < 0.7:
				left.pop_front()
			pilot.want = _round(pilot, left[0] if not left.is_empty() else pilot.pos + to)
		elif to.length() < 2.4 and pilot.mode == VetDashMan.FREE and _you_run():
			_now(true)                     # (you run on, so does he)
		else:
			var slot := _slot_of(s)
			if slot.is_empty():
				pilot.want = _round(pilot, pilot.pos + to) * clampf(to.length() / 0.6, 0.0, 1.0)
				if to.length() < 0.15:
					_there()
			elif pilot.mode == VetDashMan.FREE:
				pilot.want = _round(pilot, pilot.pos + to)
				if to.length() < 1.7:
					pilot.take(slot)
			elif pilot.mode == VetDashMan.COVER:
				_there()
	else:
		pilot.want = Vector3.ZERO
		if _you_run():
			_now(true)
	# He looks back for you, and at the window when it glints.
	pilot.look = walk.pos + Vector3.UP * 1.4 if not going else pilot.pos + pilot.want * 6.0 + Vector3.UP * 1.4
	pilot.tick(dt)
	_signs(dt)


## You don't wait for his hand: then he runs too, beside you, and no more signs.
func _you_run() -> bool:
	if stop >= STOPS.size() - 1 or Vector2(walk.vel.x, walk.vel.z).length() < 1.6:
		return false
	var next: Vector3 = STOPS[stop + 1].you
	return (walk.pos.distance_to(STOPS[stop].you) > 1.5 or going) and walk.pos.distance_to(next) < pilot.pos.distance_to(next) + 0.4


func _there() -> void:
	going = false
	pilot.want = Vector3.ZERO
	pilot.low_idle = true
	_shots_here = 0
	_said = 0
	_note("stop %d" % stop)


## Where his shoulders and hands really are, read when the pose of the frame is
## done: his shoulder from where he stands, and the rest from his shoulder, as
## his chest faces. (Not as the rig does: with his back to a wall that one
## faces the wall.)
func _read_arms() -> void:
	var r := pilot.rig
	var o := r.global_position
	_chest = r.global_rotation.y + (r.body.chest_yaw() if r.body != null else 0.0)
	var c := Basis(Vector3.UP, _chest).inverse()
	for s: String in ["l", "r"]:
		var sh := r.bone_pos(s + "_upper")
		var ha := r.bone_pos(s + "_hand")
		var palm := r.palm_point(s)
		_arms[s] = [sh - o, c * (palm - sh), c * (r.bone_pos(s + "_fore") - (sh + ha) / 2.0), c * (palm - ha)]


## His hand: up, flat, "wait", and then the way to go.
func _signs(dt: float) -> void:
	_wave = maxf(0.0, _wave - dt * 1.5)
	var b := pilot.rig.body
	if b == null or _arms.is_empty():
		return
	var up := not going and stop < STOPS.size() - 1
	if _arm == "" and not up:
		return
	var you := walk.pos - pilot.pos
	var round := angle_difference(_chest, atan2(you.x, you.z))
	if _arm == "":
		# The hand that is on your side of him, from where it is now.
		_arm = "l" if round > -0.1 else "r"
		_hand = 0.0
		_hold = 0.0
		_from = _arms[_arm].duplicate()
		_at_you = INF
	var side := 1.0 if _arm == "l" else -1.0
	# As far round as that arm goes. (You may run past close by him: his hand
	# doesn't whip round after you.)
	var far := round * side
	far = clampf(far if far > -1.9 else 9.0, -0.3, 1.35) * side
	_at_you = far if _at_you == INF else move_toward(_at_you, far, 2.4 * dt)
	var c := Basis(Vector3.UP, _chest)
	var to := c * Vector3(sin(_at_you), 0, cos(_at_you))
	var left := Vector3.UP.cross(to) * side      # (out from him, when he faces you)
	var sh: Vector3 = pilot.rig.position + (_arms[_arm][0] as Vector3)
	if up:
		_hand = minf(1.0, _hand + dt * 2.0)
		_hold = minf(1.0, _hold + dt * 5.0)
	var high := sh + to * 0.25 + left * 0.29 + Vector3.UP * (0.23 + 0.012 * sin(clock * 3.1))
	var e := TrooperRig.ease(_hand)
	# In front of him on the way up, not through him.
	var out := sh + to * 0.4 + left * 0.1 + Vector3.DOWN * 0.18
	var from: Vector3 = sh + c * (_from[1] as Vector3)
	var at := from.lerp(out, e).lerp(out.lerp(high, e), e)
	var f0 := (c * (_from[3] as Vector3)).normalized()
	var fing := f0.lerp(to, e).lerp(to.lerp(Vector3.UP + left * 0.08 + to * 0.12, e), e).normalized()
	var palm := (left * -1.0).lerp(to, e).normalized()
	if not going:
		_at_on = INF
	else:
		# Down and round, to where they go now, and then he runs.
		var u := TrooperRig.ease(1.0 - _wave)
		var next: Array = _path.pilot        # (the way round, not through what stands between)
		var on: Vector3 = (STOPS[stop].pilot if next.is_empty() else next[0]) - pilot.pos
		var there := angle_difference(_chest, atan2(on.x, on.z)) * side
		there = clampf(there if there > -1.9 else 9.0, -0.3, 1.35) * side
		_at_on = _at_you if _at_on == INF else move_toward(_at_on, there, 4.0 * dt)
		on = c * Vector3(sin(_at_on), 0, cos(_at_on))
		at = at.lerp(sh + on * 0.4 + left * 0.1 + Vector3.DOWN * 0.12, u)
		fing = fing.lerp(on, u).normalized()
		if _wave < 0.55:
			_hold = maxf(0.0, _hold - dt * 3.4)
			if _hold <= 0.0:
				b.hands.erase(_arm)
				_arm = ""
				return
	# (his elbow hangs down and out from under it)
	var bent := (c * (_from[2] as Vector3)).normalized().lerp(c * Vector3(0.7 * side, -0.75, -0.1), e).normalized()
	b.hands[_arm] = [at, _hold, 0.0, {"fingers": fing, "palm": palm, "elbow": Basis(Vector3.UP, pilot.yaw).inverse() * bent, "grip": 0.04}]


func _say(text: String) -> void:
	hud.radio("pilot", "Pilot", text, true)


func _glint() -> void:
	if going or stop == STOPS.size() - 1:
		return
	_say("Wait. Wait." if stop == 0 or _said > 0 else "Wait.")
	_said += 1


## Is everybody where he should be?
func _with_him() -> bool:
	var here: Vector3 = STOPS[stop].you
	var ahead := stop + 1 < STOPS.size() and walk.pos.distance_to(STOPS[stop + 1].you) < walk.pos.distance_to(here)
	return ahead or walk.pos.distance_to(here) < 4.0


func _now(with_you := false) -> void:
	if not with_you:
		_say("...NOW.")
	elif not _rushed:
		_rushed = true
		_say("Or now. Now is good!")
	# (one who isn't here yet still comes round the way he was on, not straight
	# on through what stands between)
	var late: Array = _path.get("mate", []) if stop > 0 else []
	if stop > 0 and not with_you and mate.pos.distance_to(STOPS[stop].mate) > 1.2:
		late = late + [STOPS[stop].mate]
	stop += 1
	going = true
	_wave = 1.0 if not with_you else 0.5
	_note(("with you %d" if with_you else "now %d") % stop)
	_path.pilot = (STOPS[stop].way as Array).duplicate()
	_path.mate = late + (STOPS[stop].way as Array)
	_mate_wait = 0.25
	_you_went = false
	pilot.low_idle = false
	var to: Vector3 = (_path.pilot[0] if not _path.pilot.is_empty() else STOPS[stop].pilot) - pilot.pos
	to.y = 0.0
	if pilot.mode == VetDashMan.COVER or pilot.mode == VetDashMan.TAKE:
		pilot.leave(to.normalized())
		_signs(0.0)      # (that turned the rig under him: his elbow, in its new frame)


# ================================================================ the other one

func _mate(dt: float) -> void:
	var s: Dictionary = STOPS[stop]
	_mate_wait = maxf(0.0, _mate_wait - dt)
	var left: Array = _path.get("mate", [])
	while not left.is_empty() and Vector2(left[0].x - mate.pos.x, left[0].z - mate.pos.z).length() < 0.8:
		left.pop_front()
	var to: Vector3 = (left[0] if not left.is_empty() else _his_place(s)) - mate.pos
	to.y = 0.0
	mate.want = Vector3.ZERO
	# He goes when you go, and stays beside you: in the open too.
	if stop > 0 and not _you_went and walk.pos.distance_to(STOPS[stop - 1].you) > 1.1:
		_you_went = true
	if mate.mode == VetDashMan.FREE and to.length() > 0.14 and _mate_wait <= 0.0 and (_you_went or stop == 0):
		var ahead := _along(mate.pos) - _along(walk.pos)
		var k := 1.0 if ahead < 1.2 else clampf(1.0 - (ahead - 1.2) * 0.9, 0.0, 1.0)
		if k < 0.12:
			k = 0.0
		if not left.is_empty():
			mate.want = _round(mate, mate.pos + to) * k
		else:
			mate.want = _round(mate, mate.pos + to) * minf(k, clampf(to.length() / 0.7, 0.12, 1.0))
	# He runs beside you, not through you or in front of your eyes; nor through him.
	# (the last steps to his place he just takes)
	var room := 1.0 if not left.is_empty() else clampf((to.length() - 0.4) / 1.2, 0.0, 1.0)
	if mate.want.length() > 0.1 and room > 0.0:
		for e in [[walk.pos, 1.25], [pilot.pos, 0.95]]:
			var by: Vector3 = mate.pos - (e[0] as Vector3)
			by.y = 0.0
			var near := 1.0 - by.length() / float(e[1])
			if near > 0.0:
				# (to the side he is on, and back a little, but never against the way he goes)
				var on := mate.want.normalized()
				var aside := by - on * by.dot(on)
				aside = aside.normalized() if aside.length() > 0.05 else Vector3(on.z, 0, -on.x)
				_aside = _aside.lerp(aside * near * 1.5 * room, 1.0 - exp(-9.0 * dt))
		mate.want = (mate.want + _aside * room).limit_length(maxf(mate.want.length(), 0.6))
	_aside = _aside.lerp(Vector3.ZERO, 1.0 - exp(-3.0 * dt))
	mate.low_idle = not (open_() and _in_open(mate))
	mate.look = pilot.pos + Vector3.UP * 1.3 if gun.state != VetShooter.AIM else null
	mate.tick(dt)


## Which way to run for a place: round what stands before it.
func _round(m: VetDashMan, to: Vector3) -> Vector3:
	var by: Vector3 = place.solids.around(m.pos, to) - m.pos
	by.y = 0.0
	return by.normalized()


## Where he waits: beside the way to your own place, as long as you aren't past.
func _his_place(s: Dictionary) -> Vector3:
	var at: Vector3 = s.mate
	var way: Vector3 = (s.you as Vector3) - walk.pos
	way.y = 0.0
	var far := way.length()
	if far < 0.5 or far > 4.5:
		return at
	way /= far
	var on := (at - walk.pos).dot(way)
	if on < 0.15 or on > far + 0.3:
		return at
	var mid := walk.pos + way * on
	mid.y = at.y
	if at.distance_to(mid) > 0.7:
		return at
	# The side where the rifle doesn't see him, or else the one he is on.
	var best := at
	var most := -INF
	for k: float in [-0.8, 0.8]:
		var p := mid + Vector3(way.z, 0, -way.x) * k
		var good := (0.0 if place.solids.ray(gun.eye, p + Vector3.UP * 0.6).is_empty() else 4.0) - p.distance_to(mate.pos)
		if good > most:
			most = good
			best = p
	return best


## How far along the way to the next stop somebody is (metres, near enough).
func _along(p: Vector3) -> float:
	return -p.distance_to(STOPS[stop].you)


# ================================================================ the shot

func _aim() -> Vector3:
	if open_():
		return mate.pos + (Vector3(0.42, 0.02, 0.3) if missed_by == 0 or not _in_open(mate) else Vector3(0.0, 1.15, 0.0))
	return pilot.chest()


func _in_open(m: VetDashMan) -> bool:
	return place.solids.ray(gun.eye, m.pos + Vector3.UP * (0.6 if m.speed < 0.5 else 1.1)).is_empty()


func _shot(hit: Dictionary) -> void:
	var tag := String(hit.tag)
	var at: Vector3 = hit.at
	Sfx.play_from("bolt_past", place, walk.pos + Vector3.UP * 1.5, 0.0, 0.1)
	_shots_here += 1
	if open_():
		hud.hit(0.3)
		if tag == "" and missed_by > 0:
			# Across his shoulder plate.
			grazed += 1
			_note("grazed")
			fx.strike(at, hit.out, "none", 0.7)
			Sfx.play_from("hit_armour", place, at, 3.0, 0.06)
			hud.radio(String(Veteran.man("mate").get("cast", "mate")), Veteran.name_of("mate"), "Ah!", true)
			mate.rig.body.rock((mate.pos - gun.eye).normalized() * Vector3(1, 0, 1), 1.0)
			mate.vel *= 0.35
		else:
			missed_by += 1
			_note("by him")
			fx.strike(mate.pos + Vector3(0.42, 0.01, 0.3) if tag == "" else at, Vector3.UP if tag == "" else hit.out, "stone", 1.0)
			mate.rig.body.rock(Vector3(-0.6, 0, -0.6), 0.5)
	else:
		if tag == "" and pilot.hidden():
			var c := pilot.cover
			var way := gun.eye - c.at
			way.y = 0.0
			at = c.at + way.normalized() * minf(c.size.x, c.size.z) * 0.5 + Vector3.UP * minf(c.size.y * 0.7, 1.3)
			hit.out = way.normalized()
			tag = c.id
		_note("strike " + tag)
		fx.strike(at, hit.out, "metal" if tag in ["speeder0", "skip", "trolley", "cart"] else "stone", 1.0, tag)
	if not going and stop < STOPS.size() - 1 and _shots_here >= int(STOPS[stop].wait) and _with_him():
		_now()


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])
