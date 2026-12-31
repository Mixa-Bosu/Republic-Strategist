extends "res://scripts/live/places/vet_flat.gd"
## Out of the flat, a breach under fire: the flat as the floor part left it, and
## the real landing outside its door (VetBreachLanding).
##
##   [place vet_breach]
##   [view seat you_eyes only]     your eyes; the place walks you
##   [do go]                       all of it, nine seconds. On the way it says
##                                 done("first_out") and done("second_out")
##
## One of them is at the wall already, listening, and goes down on a knee. The
## other comes up late and goes straight for the switch. The door slides and they
## are shot at through it. The first one waits for a gap and runs for the sofa,
## and shoots over it while the other one runs for the armchair. You are in the
## doorway by then. As he gets down something hits the frame by your head. The
## fight on the landing begins with both of them where they are
## (VetLanding.START): the view goes up out of your eyes into it, in one shot
## (VetRise). No two of them move in step.

const Landing := preload("res://scripts/veteran/vet_breach_landing.gd")
const EYES := 1.57
const LOUD := -12.0        # the shooting, in dB: in here you stand in the middle of it
const MOST := -5.0         # ...and no louder than this, however near
## Where they come from, and where they stand at the wall.
const FROM_FIRST := Vector3(0.42, 0, 2.28)
const FROM_SECOND := Vector3(2.36, 0, 0.30)
const WALL_SECOND := Vector3(2.46, 0, 2.52)
const YOU_AT := Vector3(1.22, 0, 0.92)
## Where the fight has them (VetLandingView puts a man half a metre nearer to
## what he's behind than the middle of his tile), and which way they are turned.
const COVER_FIRST := [Vector3(3.80, 0, 5.90), 34.0]
const COVER_SECOND := [Vector3(3.62, 0, 9.27), 146.0]

# seconds
const COMES := 0.15           # the second one is on his way
const HEARS := 0.95           # the first one looks round at him, ...
const KNEEL := 1.35           # ... and goes down on a knee
const HAND := 1.55
const PRESS := 2.6
const FIRST_GOES := 3.85
const FIRST_FIRES := 5.45
const FIRST_DOWN := 7.86
const SECOND_GOES := 5.65
const AT_YOU := 8.24          # what hits the frame by your head, a fifth of a second later
const OVER := 8.48
const CLIMBS := 1.5           # metres a second of the one on the stairs, ...
const CLIP_GOES := 2.0        # ... and of the clip he walks in

## (no two of them move in step)
const NOT_ALIKE := {"commando": 0.0, "b2a": 0.35, "b2b": 0.7}
const BOLT_THEM := Color("ff4a2a")
const BOLT_US := Color("4aa8ff")
const WALL := 3.32            # z: the landing's side of the wall his door is in
const JAMB := Vector3(0.77, 1.5, 3.16)
## Who shoots when, and at what: a place, or "first"/"second" (just behind him as
## he runs). No two gaps are the same.
const SHOTS := [
	[2.93, "commando", JAMB], [3.12, "commando", Vector3(1.05, 1.2, 3.62)], [3.30, "b2a", Vector3(1.55, 0.0, 4.5)],
	[3.62, "commando", JAMB + Vector3(0, 0.26, 0.05)],
	[4.24, "commando", "first"], [4.46, "b2b", "first"], [4.68, "commando", "first"], [4.97, "b2a", "first"],
	[5.16, "commando", Vector3(5.12, 0.52, 5.66)], [5.42, "b2a", Vector3(5.12, 0.70, 6.2)], [5.74, "commando", Vector3(3.9, 1.75, 5.7)],
	[6.05, "b2b", JAMB + Vector3(0.05, 0.1, 0.1)], [6.26, "commando", Vector3(5.12, 0.40, 5.95)], [6.52, "commando", "second"],
	[6.78, "b1", "second"], [6.90, "commando", "second"], [7.06, "b2a", Vector3(5.12, 0.74, 5.5)], [7.25, "commando", "second"],
	[7.42, "b1", "second"], [7.62, "commando", Vector3(5.10, 0.50, 9.1)], [7.80, "b2b", Vector3(5.12, 0.66, 5.8)],
	[8.02, "b2a", Vector3(5.10, 0.66, 9.45)], [AT_YOU, "commando", Vector3(0.77, 1.62, 3.12)], [8.36, "b1", Vector3(2.9, 0.0, 6.9)],
	# (and on as the view leaves you: from there the fight has its own)
	[8.60, "b2b", Vector3(5.12, 0.62, 6.1)], [8.77, "commando", Vector3(4.2, 1.9, 7.6)], [8.93, "b2a", Vector3(5.10, 0.44, 9.2)], [9.10, "b1", Vector3(3.4, 0.0, 7.4)],
]
## The first one's, over the sofa.
const OURS := [6.04, 6.22, 6.40, 6.92, 7.11, 7.53, 7.70]

var go := {}                   ## role -> VetBreachMan
var outside := {}
var droids := {}               ## name -> [rig, from, to, when he's there]
var fx: BattleFx
var _t := -1.0
var _at := {}
var _shot := 0
var _ours := 0
var _walked := 0.0
var _here := YOU_AT
var _here_v := Vector3.ZERO
var _yaw := 0.0
var _yaw_v := 0.0
var _pitch := 0.0
var _pitch_v := 0.0
var _jolt := Vector3.ZERO      # what a near one does to your eyes: down, to a side, tipped
var _jolt_v := Vector3.ZERO
var _hands: VetHands
var _taken := false
var _steps_next := 0.3
var _my_step := 0.0
var _leaves_you := false       # the view goes up without you
var _left := 0.0
var _out := false


func _init() -> void:
	super()
	_landing = true


func build(_args: Array) -> void:
	super(["shot"])
	outside = Landing.build(self)
	mark("you_eyes", YOU_AT + Vector3(0, EYES, 0), 0)
	mark("you", YOU_AT, 0)
	start = "you"
	docket.visible = false                    # (it's in your pocket)
	K.case_set(parts.case, 1.0, 1.0)
	for g: Node3D in parts.case.guns:
		g.visible = false                     # (and they have these)
	if Veteran.state().get("eyes", false):
		Odom.face(men.odom).stare = false
	(parts.hall_lamp as Light3D).position = K.DOOR + Vector3(0.1, 2.25, 2.0)
	_droids()
	fx = BattleFx.new()
	fx.heard = LOUD
	fx.heard_most = MOST
	add_child(fx)
	fx.dust = Color("8d8172")


func _people(_shot_: bool) -> void:
	mark("from_first", FROM_FIRST, 78)
	mark("from_second", FROM_SECOND, 4)
	for role in ["first", "second"]:
		var r := person(role, "from_" + role, {"gun": true})
		r.play_anim(VetBreachMan.STANDS, 0.0, 0.3 if role == "first" else 0.75)
		var m := VetBreachMan.new(r)
		go[role] = m
		legs[role] = m
	# (the late one has his up out of everybody's way)
	var late: VetBreachMan = go.second
	late.ready = 1.0
	late._ready_is = 1.0
	var o := Odom.make(self)
	o.transform = marks["odom"]
	men["odom"] = o
	_own("odom", o, "easy", STAND)
	legs.odom.pace = 0.95
	parts["case"] = K.case_that_opens(self)


## Those who are out there when the fight begins (VetLanding.POSTS): the one on
## the stairs is still coming up.
func _droids() -> void:
	var up := Landing.cell(VetLanding.POSTS.b1[0])
	_droid("b1", "b1", up - Vector3(5.2, 0, 0), up, 6.35)
	var at := Landing.cell(VetLanding.POSTS.commando[0])
	_droid("commando", "commando", at, at, 0.0)
	for i in 2:
		at = Landing.cell(VetLanding.POSTS.b2[i])
		_droid(["b2a", "b2b"][i], "b2", at, at, 0.0)


func _droid(called: String, kind: String, from: Vector3, to: Vector3, when: float) -> void:
	var d := DroidRig.create(false, false, false, kind)
	add_child(d)
	d.position = from
	d.rotation.y = PI / 2 if to.x < 0.0 else -PI / 2
	droids[called] = [d, from, to, when]
	VetLandingBoots.on(d, _step)


# ================================================================ every frame

func tick(delta: float) -> void:
	if _out:
		return
	_mine_now()
	super(delta)
	if delta <= 0.0:
		return
	if _t >= 0.0:
		_t += delta
		_plan()
	for role in go:
		(go[role] as VetBreachMan).tick(delta)
	_you_walk(delta)
	_them(delta)


## The two are ours, not the scene player's.
func _mine_now() -> void:
	if _taken or stage == null or not stage.men.has("first"):
		return
	_taken = true
	for role in go:
		_mine(role, true)
		var l: LiveMan = stage.men[role]
		l.free = true
		l.running = null                      # (he'd turn it off again every frame)
	_dead("odom")                             # (the scene player has him only now: he'd have got up for it)
	_hands = VetHands.on(stage.cam)
	_hands.have()


func _exit_tree() -> void:
	super()
	if _hands != null and is_instance_valid(_hands):
		_hands.queue_free()


func _do_go() -> void:
	_t = 0.0
	await _until(func(): return _t >= OVER, OVER + 5.0)
	# (and the view leaves your eyes, up into the fight: VetRise)
	if stage != null and VetRise.waits != null:
		_leaves_you = true
		await VetRise.waits.go(stage, -Landing.AT)


## Nobody sees or hears it any more.
func over_and_out() -> void:
	_out = true
	visible = false


func _once(k: String, when: float) -> bool:
	if _at.has(k) or _t < when:
		return false
	_at[k] = true
	return true


func _plan() -> void:
	var first: VetBreachMan = go.first
	var second: VetBreachMan = go.second
	# One is there already, his ear to the door, his rifle low ...
	if _once("listens", 0.02):
		first.looks(10, 13)
		first.bow(7, 0.05)
	# ... and one isn't.
	if _once("comes", COMES):
		second.speed = 0.7
		second.go([Vector3(2.40, 0, 1.4), WALL_SECOND], deg_to_rad(-46), 1.36)
		second.looks(-6, 4)
	if _once("hears", HEARS):
		first.looks(-2, 2)
		first.look(second.at() + Vector3(0, 1.5, 0))
		first.bow(2, 0.5)
	if _once("kneels", KNEEL):
		first.stand = VetBreachMan.COVER
		first.play(VetBreachMan.COVER, 0.55)
	if _once("hand", HAND):
		second.free_hand(true)
		second.looks(16, 10)
		second.hand("l", _on_switch, 0.72, Vector3(0, 0.02, -0.05))
	# (one nod, and he doesn't wait for it)
	if _once("nod", PRESS - 0.38):
		first.looks(6, 0)
		first.nod()
	if _once("ahead", PRESS - 0.05):
		first.look(Vector3.INF)
	if _once("press", PRESS):
		Sfx.play_from("ui_tab", self, K.PANEL, -4.0, 0.03, 0.8)
		Sfx.play_from("field_door", self, K.DOOR + Vector3(0, 1.2, 0), -3.0, 0.03, 1.35)
	(parts.door as Node3D).position.x = K.DOOR.x + 1.10 * TrooperRig.ease((_t - PRESS - 0.06) / 0.38)
	# They were waiting for that.
	if _once("flinch", 2.97):
		first.flinch(1.35, 24, 0.42)
		first.looks(12, 6)
	if _once("flinch_b", 3.10):
		second.flinch(0.8, 14, 0.24)
		second.let_go("l", 0.46)
	if _once("again", 3.65):
		first.flinch(0.7, 10, 0.16)
	if _once("both", 3.75):
		second.takes_it(0.7)
		second.looks(-24, 0)
	# A gap: he goes.
	if _once("first", FIRST_GOES):
		first.looks(12, 0)
		first.bow(9, 0.3)
		first.dashes([Vector3(0.94, 0, 2.40), Vector3(1.24, 0, 2.84), Vector3(1.35, 0, 3.46), Vector3(2.04, 0, 4.72), COVER_FIRST[0]], deg_to_rad(COVER_FIRST[1]), {"run": "drive", "pace": 4.9, "lean": 3.0, "fold": 4.0})
	if _once("first_r", FIRST_GOES + 0.75):
		done.emit("first_out")
	if _once("first_in", FIRST_GOES + 1.35):
		first.bow(4, 0.4)
		first.looks(34, 4)
	if _once("edges", 4.6):
		second.go([Vector3(2.14, 0, 2.40)], deg_to_rad(-58), 0.8)
		second.looks(8, 0)
	if _once("fires", FIRST_FIRES):
		first.looks(0, 0)
		first.bow(0, 0.3)
		first.rises((droids.commando[0] as Node3D).position + Vector3(0, 1.15, 0))
	# The other one the other way round, as soon as he hears that.
	if _once("second", SECOND_GOES):
		second.let_go("l", 0.14)
		second.ready = 0.0
		second.looks(16, 0)
		second.bow(12, 0.3)
		second.dashes([Vector3(1.64, 0, 2.45), Vector3(1.36, 0, 2.90), Vector3(1.32, 0, 3.48), Vector3(1.80, 0, 4.9), Vector3(2.36, 0, 7.2), COVER_SECOND[0]], deg_to_rad(COVER_SECOND[1]), {"run": "steady", "pace": 5.2, "step": 1.05, "lean": 5.0})
	if _once("second_r", SECOND_GOES + 0.85):
		done.emit("second_out")
	if _once("down", FIRST_DOWN):
		first.down()
		first.flinch(0.6, -8, 0.2)
	if _once("watches", FIRST_DOWN + 0.45):
		first.looks(20, 2)
	if _once("second_in", 7.8):
		second.bow(2, 0.4)
		second.looks(-24, 3)
	_fire()


## His left hand on the switch: flat, its fingers up.
func _on_switch() -> Array:
	var m: VetBreachMan = go.second
	var in_ := 0.012 * TrooperRig.ease((_t - PRESS + 0.12) / 0.1) * (1.0 - TrooperRig.ease((_t - PRESS - 0.1) / 0.2))
	return [K.PANEL + Vector3(0.0, -0.05, -0.062 + in_), Vector3(-0.35, 0.9, 0.12), Vector3(0, 0, 1), m.rig.global_basis.inverse() * Vector3(0.75, -0.6, -0.4), 0.12]


# ================================================================ what flies about

func _fire() -> void:
	while _shot < SHOTS.size() and _t >= float(SHOTS[_shot][0]):
		var s: Array = SHOTS[_shot]
		_shot += 1
		_bolt(String(s[1]), s[2])
	while _ours < OURS.size() and _t >= float(OURS[_ours]):
		_ours += 1
		var m: VetBreachMan = go.first
		if not m.on_it():
			continue
		var a: Vector3 = m.rig.muzzle()
		var to: Vector3 = m.at_what + Vector3(0, rng.randf_range(-0.2, 0.45), rng.randf_range(0.5, 0.95) * (1.0 if _ours % 2 == 0 else -1.0))
		var end := _lands(a, to)
		m.kicks()
		fx.muzzle(a, (to - a).normalized(), BOLT_US, 0.95)
		Sfx.play_from("blaster_clone", self, a, LOUD, 0.05, 1.0, MOST)
		var takes := fx.bolt(a, end[0], BOLT_US, "trunk" if end[1] == "cover" else end[1], 0.9)
		if end[1] == "cover":
			_burns(takes, end, BOLT_US, 0.38)


func _bolt(who: String, at: Variant) -> void:
	var d: DroidRig = droids[who][0]
	var a := d.muzzle()
	var big := who.begins_with("b2")
	var end := []
	if at is Vector3:
		# (the furniture is too round to hold a burn)
		end = [at, "ground" if (at as Vector3).y < 0.05 else "trunk", Vector3.UP]
		if at == SHOTS[1][2] or (at as Vector3).x < 4.5 and (at as Vector3).y > 1.7 and (at as Vector3).z > 4.0:
			end = _lands(a, at)            # (that one only goes by there)
	else:
		# (where he was a moment ago)
		var m: VetBreachMan = go[at]
		var ahead := Vector3(sin(m.yaw), 0, cos(m.yaw))
		end = _lands(a, m.at() - ahead * rng.randf_range(0.45, 0.7) + Vector3(0, rng.randf_range(0.55, 1.35), 0))
	var way: Vector3 = ((end[0] as Vector3) - a).normalized()
	d.recoil()
	fx.muzzle(a, way, BOLT_THEM, 1.15 if big else 0.95)
	Sfx.play_from("blaster_b2" if big else "blaster_light", self, a, LOUD + 1.0, 0.06, 1.0, MOST)
	var takes := fx.bolt(a, end[0], BOLT_THEM, "trunk" if end[1] == "cover" else end[1], 1.1 if big else 0.95)
	if end[1] == "cover":
		_burns(takes, end, BOLT_THEM, 0.42)
	elif at is Vector3 and (at as Vector3).x < 0.9 and end[1] == "trunk":
		_burns(takes, [Vector3(0.80, (at as Vector3).y, 3.23), "cover", Vector3.RIGHT], BOLT_THEM, 0.19)      # (on the frame's inner side)
	if at is Vector3 and end[1] == "trunk" and (at as Vector3).x > 4.5:
		var where: Vector3 = end[0]
		_in(takes, func(): fx.puff(where, 5, Color(0.72, 0.68, 0.6, 0.55), 0.3, 0.5, 0.9))      # (what's in the furniture)
	# How near to you did it go by, or end?
	var eyes := _here + Vector3(0, EYES, 0)
	var near := eyes.distance_to(Geometry3D.get_closest_point_to_segment(eyes, a, end[0]))
	if near < 2.2:
		_in(takes * 0.9, func():
			Sfx.play_from("bolt_past", self, eyes + way * 0.5, -2.0, 0.1)
			var k := clampf(1.5 - near * 0.6, 0.15, 1.0)
			_jolt_v += Vector3(-0.9, rng.randf_range(-0.35, 0.35), rng.randf_range(-0.5, 0.5)) * k)


func _in(secs: float, what: Callable) -> void:
	create_tween().tween_callback(what).set_delay(secs)


## Where a bolt from `a` that goes by `by` ends: [there, what it hits, which way that faces].
func _lands(a: Vector3, by: Vector3) -> Array:
	const V := Landing.V
	var way := (by - a).normalized()
	var best := 40.0
	var what := "air"
	var out := Vector3.ZERO
	var mid := Landing.AT
	# (the floor, the wall his door is in, the end by the stairs, the lift's end, the window side, the ceiling)
	for p: Array in [[Vector3.UP, 0.0, "ground"], [Vector3.BACK, WALL, "cover"], [Vector3.RIGHT, mid.x + V.ex(2), "cover"], [Vector3.LEFT, -mid.x - V.RIGHT, "cover"], [Vector3.FORWARD, -mid.z - V.FRONT, "cover"], [Vector3.DOWN, -Landing.TOP, "cover"]]:
		var n: Vector3 = p[0]
		var k := way.dot(n)
		if k > -0.0001:
			continue
		var far := (float(p[1]) - a.dot(n)) / k
		if far > 0.3 and far < best:
			best = far
			what = p[2]
			out = n
	var at := a + way * best
	var l := at - mid
	match out:
		Vector3.BACK:
			if absf(l.x + 9.35) < 0.5 and at.y < 2.16:
				# (in at his door, and into what stands along the wall in there)
				return [a + way * minf((-3.3 - a.x) / way.x if way.x < -0.05 else 40.0, -a.y / way.y if way.y < -0.01 else 40.0), "trunk", out]
			for x: float in [-16.15, -9.35, 0.85, 14.45]:
				if absf(l.x - x) < 0.8 and at.y < 2.45:
					what = "trunk"             # (a door and its frame: no flat place for a burn)
			if absf(at.y - 1.03) < 0.25:
				at.y = 1.28 if at.y > 1.03 else 0.78      # (nor is the rail)
		Vector3.RIGHT:
			if l.z > V.ez(7) and (l.z < V.ez(10) or at.y > 0.95):
				return [a + way * 40.0, "air", out]        # (down the stairs, or by them)
		Vector3.LEFT:
			if l.z > V.ez(7) and l.z < V.ez(9) and at.y < 2.4:
				return [at + way * 2.6, "trunk", out]      # (into the lift)
		Vector3.FORWARD:
			for r: Rect2i in VetLanding.WINDOWS:
				if l.x > V.ex(r.position.x) and l.x < V.ex(r.end.x) and at.y > 0.95:
					return [a + way * 40.0, "air", out]
	return [at, what, out]


## Its burn lies flat on what it hit.
func _burns(takes: float, end: Array, col: Color, size: float) -> void:
	var n: Vector3 = end[2]
	var low: bool = (end[0] as Vector3).y < 1.0 and n in [Vector3.BACK, Vector3.RIGHT]      # (the wall is thicker down there)
	var at: Vector3 = end[0] - n * (-0.02 if low else 0.015)
	_in(takes, func(): fx.mark(at, n, size, col))


# ================================================================ you

## You wait two steps back till the first one is gone, come up behind the other
## one, and are in the doorway as he runs.
func _you_walk(delta: float) -> void:
	if stage == null or stage.view != "seat":
		return
	var dt := minf(delta, 0.05)
	var to := YOU_AT
	var top := 1.5
	if _t > SECOND_GOES + 0.55:
		to = Vector3(1.02, 0, 2.98)
		top = 2.0
	elif _t > FIRST_GOES + 0.35:
		to = Vector3(0.70, 0, 2.20)
	_here_v = _here_v.move_toward(((to - _here) * 5.0).limit_length(top), 4.5 * dt)
	_here += _here_v * dt
	var speed := _here_v.length()
	_walked += speed * dt
	_my_step += speed * dt
	if _my_step > 0.68:
		_my_step = 0.0
		Sfx.play_from("step_ground", self, _here + Vector3(0, 0.1, 0), -9.0, 0.08)
	# where you look
	var eyes := _here + Vector3(0, EYES, 0)
	var look := Vector3(1.32, 1.38, 3.0)
	if _t > HEARS + 0.35 and _t < PRESS - 0.2:
		look = Vector3(1.75, 1.35, 3.0)
	if _t > FIRST_GOES + 0.3:
		look = Vector3(2.0, 1.25, 5.0)
	if _t > FIRST_FIRES - 0.4:
		look = Vector3(3.0, 1.1, 5.9)
	if _t > SECOND_GOES + 0.75:
		look = Vector3(3.6, 1.0, 8.2)
	var d := look - eyes
	var yaw := atan2(d.x, d.z)
	var pitch := -atan2(d.y, Vector2(d.x, d.z).length())
	var pull := 16.0 if _t > FIRST_GOES else 9.0
	_yaw_v += (angle_difference(_yaw, yaw) * pull - _yaw_v * 2.0 * sqrt(pull)) * dt
	_yaw += _yaw_v * dt
	_pitch_v += ((pitch - _pitch) * pull - _pitch_v * 2.0 * sqrt(pull)) * dt
	_pitch += _pitch_v * dt
	var k := clampf(speed / 1.2, 0.0, 1.0) if stage.motion else 0.0
	var phase := _walked / 0.68 * PI
	eyes += _you_right() * 0.012 * sin(phase) * k + Vector3(0, 0.016 * absf(sin(phase)) - 0.008, 0) * k
	_jolt_v += (-_jolt * 150.0 - _jolt_v * 17.0) * dt
	_jolt += _jolt_v * dt
	var j := _jolt if stage.motion else Vector3.ZERO
	# (you make yourself small from the first one on)
	eyes.y += j.x - 0.14 * smoothstep(PRESS + 0.35, PRESS + 0.75, _t)
	stage._seat = Transform3D(Basis.from_euler(Vector3(_pitch - j.x * 0.5, _yaw + j.y * 0.5, j.z * 0.4)), eyes)
	if _hands != null:
		var bob := Vector3(0.006 * sin(phase) * k, -0.007 * absf(cos(phase)) * k - j.x * 0.25, 0)
		if _leaves_you:
			_left += dt               # (they stay with you)
			_hands.visible = _left < 0.5
		_hands.follow(dt, bob + Vector3(0, -2.6 * _left * _left, 0.3 * _left))


func _you_right() -> Vector3:
	return Vector3(-cos(_yaw), 0, sin(_yaw))


## Metal feet out there: louder once the door is open. Then they've seen you.
func _them(delta: float) -> void:
	var t := maxf(_t, 0.0)
	_steps_next -= delta
	if _steps_next <= 0.0:
		_steps_next = rng.randf_range(0.14, 0.28)
		Sfx.play_from("step_b1", self, Vector3(lerpf(-9.0, -6.5, rng.randf()), 0.2, rng.randf_range(6.0, 10.0)), -8.0 if t < PRESS else -2.0, 0.12)
	for called: String in droids:
		var d: DroidRig = droids[called][0]
		var from: Vector3 = droids[called][1]
		var to: Vector3 = droids[called][2]
		var there: float = droids[called][3]
		var at := Vector3(1.4, 0, 3.4)
		if t > SECOND_GOES + 0.7 and called != "b2a":
			at = (go.second as VetBreachMan).at()
		elif t > FIRST_GOES + 0.3:
			at = (go.first as VetBreachMan).at()
		var way := atan2(at.x - d.position.x, at.z - d.position.z)
		if from.is_equal_approx(to):
			d.drive("idle_aiming" if t > PRESS - 1.2 + float(NOT_ALIKE[called]) else "idle", 1.0 - float(NOT_ALIKE[called]) * 0.4, 0.3)
		else:
			var far := from.distance_to(to)
			# (he slows down over his last half second)
			var left := maxf(there - t, 0.0)
			var gone := clampf(far - CLIMBS * (left - 0.25 if left > 0.5 else left * left), 0.0, far)
			var was := d.position.x
			d.position = from + (to - from).normalized() * gone
			# (up the last of the stairs: his boots find the steps, VetLandingBoots)
			d.position.y = minf(0.0, (d.position.x - Landing.AT.x - Landing.V.LEFT) * Landing.V.FALL)
			if t < there:
				d.drive("walk_forward", clampf(absf(d.position.x - was) / delta / CLIP_GOES, 0.35, 1.0), 0.3)
				way = PI / 2
			else:
				d.drive("idle_aiming", 1.0, 0.25)
		d.rotation.y = rotate_toward(d.rotation.y, way, 2.6 * delta)


## The floor out there under a boot: on the stairs that is one step or the next.
func _step(at: Vector3) -> float:
	var x := at.x - Landing.AT.x - Landing.V.LEFT
	return 0.0 if x >= 0.0 else -(floorf(-x / 0.34) + 0.5) * 0.18
