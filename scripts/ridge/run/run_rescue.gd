class_name RunRescue
extends RefCounted
## Private Epsilon under his beam. He taps on a pipe, three and three, and stops
## while droids are about. Three beams lie across the way in; when the second is
## off, two droids come. Then his arm wants binding, and he comes along
## (RunPart.mate) or he doesn't.

const DOOR := Vector2i(30, 40)
const STOOPS := [Vector2(0.17, 0.74), Vector2(0.34, 0.95), Vector2(0.26, 1.30)]     ## for each beam: how far before the door he stands, and how high his eyes are
const HOLLOW := Vector2i(29, 40)
const EAR := 17.0                ## metres: from here on he can be heard
const CLOSE := 10.0              ## and that's when it is worth a word
const LIFTS := 1.9               ## seconds a beam takes
const BINDS := 4.6

var part: RunTrench
var beams: Array[Node3D] = []
var lifted := 0
var cloth := false               ## the bandage is in Rook's hand
var bound := false
var up := false                  ## he's on his feet, and with you
var gun: Node3D                  ## his rifle, in the earth
var _lies: Array[Transform3D] = []
var _tap := 0.0
var _taps := 0
var _pair := false
var _word := 0.0
var _roll: Node3D


func _init(p: RunTrench) -> void:
	part = p
	_builds()


func _builds() -> void:
	var land := part.ruin
	var d := land.mid(DOOR)
	# (each of them lies across the door from one side of it to the other)
	for e: Array in [[Vector3(-0.42, 0.16, 0.0), 0.10, 0.34, 0.085], [Vector3(-0.30, 0.62, 0.02), -0.12, -0.42, 0.075], [Vector3(-0.38, 1.02, 0.0), 0.08, 0.24, 0.080]]:
		var n := Node3D.new()
		land.add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = RunTimber.log_(1.75, e[3], 91 + beams.size())
		m.material_override = RunTimber.skin("log")
		n.add_child(m)
		m.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.875))
		n.transform = Transform3D(Basis(Vector3.UP, e[1]) * Basis(Vector3.RIGHT, e[2]), d + (e[0] as Vector3))
		beams.append(n)
		_lies.append(n.transform)
	gun = land.rifle_at(land.on_floor(HOLLOW, Vector2(-0.80, 0.47)) * Transform3D(Basis(Vector3.UP, 2.5) * Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.36, 0)), "dc15s")
	_lamp()
	_roll = land.roll((land.spots.aid as Transform3D) * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.06, 0.0, 0.10)), true)


## His helmet lamp, on the ground beside him and still going.
func _lamp() -> void:
	var land := part.ruin
	var n := Node3D.new()
	land.add_child(n)
	n.transform = land.on_floor(HOLLOW, Vector2(0.36, 0.42)) * Transform3D(Basis(Vector3.UP, 1.12) * Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.03, 0))
	RunLamp.case_(n).albedo_color = RunLamp.COL * 1.2
	var l := SpotLight3D.new()
	l.light_color = RunLamp.COL
	l.light_energy = 2.2
	l.spot_range = 3.4
	l.spot_angle = 48.0
	l.spot_attenuation = 0.8
	l.light_specular = 0.2
	l.position = Vector3(0, 0.02, -0.06)
	n.add_child(l)
	var o := OmniLight3D.new()
	o.light_color = RunLamp.COL
	o.light_energy = 0.7
	o.omni_range = 3.0
	o.light_specular = 0.0
	o.position = Vector3(0, 0.5, -0.8)
	n.add_child(o)
	var star := MeshInstance3D.new()
	star.mesh = CineKit.quad()
	star.material_override = BattleFx.paint("dot", Color(RunLamp.COL, 0.5), true)
	star.position = Vector3(0, 0, -0.06)
	star.scale = Vector3.ONE * 0.22
	n.add_child(star)


func where() -> Vector3:
	return part.place.mid(HOLLOW) + Vector3(0.1, 0.35, 0)


## As it is where Rook starts again.
func enters() -> void:
	_pair = false
	cloth = false
	bound = false
	_tap = 1.0
	_taps = 0
	var how := RunStory.epsilon()
	up = how in ["with", "dead"]
	lifted = 3 if up else 0
	_roll.visible = not up
	gun.visible = not up
	for i in beams.size():
		beams[i].transform = _aside(i) if up else _lies[i]
	_bar(not up)
	if how == "with":
		var w := part.walk
		part.mate = RunMate.on(part, w.pos + Vector3(sin(w.yaw), 0, cos(w.yaw)) * 1.1, rad_to_deg(w.yaw) + 180.0)
		part.mate.follow()
		part.after(4.0, _finds_pistol)
	elif how != "dead":
		part.mate = RunMate.on(part, part.place.mid(HOLLOW))
		part.mate.lies_there(part.place.mid(HOLLOW) + Vector3(-0.1, 0, 0), -90.0)
		_asks()


func _bar(shut: bool) -> void:
	var s := part.ruin.solids
	s.drop("beams")
	if shut:
		s.add(part.place.mid(DOOR) + Vector3(-0.3, 0.8, 0), Vector3(0.35, 1.6, 1.7), 0.0, "beams", true, false)
	part.ruin.ways.again(part.place.mid(DOOR))


## Where a beam lies once it's out of the way: along the wall outside.
func _aside(i: int) -> Transform3D:
	var land := part.ruin
	var at := land.on_wall(Vector2i(31, 40), 1, 0.10 + 0.17 * (i % 2), 0.10 * i - 0.1, 0.12 + 0.10 * i)
	return at * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.03 * (i - 1)), Vector3.ZERO)


func _asks() -> void:
	for i in 3:
		part.use(part.place.mid(DOOR) + Vector3(-0.2, 0.75, 0), "Lift the beam", _lift.bind(i), func() -> bool: return lifted == i and not (i == 2 and _company()), 1.9)
	part.use(_roll.global_position, "Take a bandage", func() -> void:
		cloth = true
		if lifted == 3:
			part.goal(part._task_now(), "Optional: Bandage his arm")
		var at := _roll.global_position
		part.work.at_it({"at": at, "secs": 0.25, "tall": 1.35,
			"hands": func(side: String, _k: float) -> Array:
				return [] if side == "l" else [at + Vector3(0, 0.05, 0), (at - part.walk.eye().origin).normalized(), Vector3.DOWN, 0.75],
			"each": func(k: float) -> void: _roll.visible = k < 0.6}),
		func() -> bool: return part._said.has("found him") and not cloth and not up, 1.7)


# ================================================================ the beams

## They come for the noise, and he has stopped tapping.
func _company() -> bool:
	return _pair and part.squads.has("pair") and (part.squads.pair as RunSquad).left() > 0


func _lift(i: int) -> void:
	var n := beams[i]
	var from := _lies[i]
	var over := Transform3D(Basis(Vector3.UP, 0.05) * from.basis, from.origin + Vector3(0.25, 0.42, 0))
	var how: Vector2 = STOOPS[i]
	var stand: Vector3 = part.place.mid(DOOR) + Vector3(how.x, 0, 0)
	Voice.grunt("rook", "heave", {"db": -8.0})
	part.work.at_it({"at": from.origin, "stand": stand, "tall": how.y, "reach": 0.72, "secs": LIFTS, "hold": true,
		"hands": func(side: String, _k: float) -> Array:
			var s := 1.0 if side == "r" else -1.0
			# (he looks west: his right hand is to the north)
			return [n.transform * Vector3(0.03, -0.07, -0.24 * s), Vector3(-0.6, 0.75, 0.0), Vector3(0.2, 1.0, 0.0), 0.7],
		"each": func(k: float) -> void:
			var e := smoothstep(0.0, 1.0, k)
			n.transform = from.interpolate_with(over, e * 0.9 + 0.02 * sin(k * 40.0) * (1.0 - k))
			if fmod(k, 0.34) < 0.02:
				Sfx.play_from("wood_creak", part.place, from.origin, -5.0, 0.15),
		"else": func() -> void:
			n.transform = from
			Sfx.play_from("boots_land", part.place, from.origin, -2.0, 0.1, 0.6),
		"then": func() -> void: _off(i, n.transform)})


func _off(i: int, from: Transform3D) -> void:
	lifted = i + 1
	var to := _aside(i)
	var tw := part.create_tween()
	tw.tween_method(func(k: float) -> void:
		var x := from.interpolate_with(to, TrooperRig.ease(k))
		x.origin.y += 0.25 * sin(k * PI)
		beams[i].transform = x, 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void: Sfx.play_from("body_fall", part.place, to.origin, -3.0, 0.1, 0.7))
	match lifted:
		1:
			part.say("rook", "Can you push?")
			part.say("trooper", "I've been pushing all night.")
		2:
			part.after(1.6, _two_of_them)
		3:
			_bar(false)
			part.use(part.mate.bone("l_fore"), "Bandage his arm", _binds, func() -> bool: return cloth and not bound, 1.9)
			part.use(part.mate.bone("l_fore"), "Check his arm", _wants_one, func() -> bool: return not cloth and not bound and part.clock > _word, 1.9)
			_word = part.clock + 6.0
			if cloth:
				part.say("trooper", "Mind the arm. It's bleeding.")
				part.goal(part._task_now(), "Optional: Bandage his arm")
			else:
				part.say("trooper", "I can't get up. My arm won't stop bleeding.")
				part.say("trooper", "Get us a bandage. The aid post's right across the trench.")
				part.goal(part._task_now(), "Optional: Find a bandage")


func _wants_one() -> void:
	_word = part.clock + 5.0
	part.say("trooper", "It needs a bandage. Aid post, right across the trench.")
	part.goal(part._task_now(), "Optional: Find a bandage")


func _two_of_them() -> void:
	if _pair:
		return
	_pair = true
	var s := part.squad("pair", [part.place.zone(Vector2i(30, 34), Vector2i(32, 41))], 2)
	for i in 2:
		part.put(s, "b1", part.place.mid(Vector2i(31, 35 - i)), 0.0)
	s.presses = 2.5
	s.wake()
	s.saw(part.you.head())


# ================================================================ himself

func _binds() -> void:
	var m := part.mate
	var arm := m.body.sore().origin
	# (on his left, by that arm)
	var by := (m.bone("l_upper") - m.bone("r_upper")) * Vector3(1, 0, 1)
	var on := part.ruin.keep_out(Vector2(arm.x, arm.z) + Vector2(by.x, by.z).normalized() * 0.42, 0.24, part.walk.pos.y)
	var how := {"end": arm}
	part.work.at_it({"at": arm, "stand": Vector3(on.x, arm.y, on.y), "tall": 0.74, "in": 1.0, "out": 0.9, "secs": BINDS, "hold": true,
		"hands": _winds.bind(how),
		"each": func(k: float) -> void: how.k = k,
		"else": func() -> void: m.body.wrapped(false, false),
		"then": func() -> void:
			bound = true
			m.is_bound()
			m.gets_up(_stands)})


## His left hand has that arm by the wrist, his right one takes the roll over it
## and comes back for it, and in the end lies flat on it.
func _winds(side: String, k: float, how: Dictionary) -> Array:
	var body := part.mate.body
	var sore := body.sore()
	var along := sore.basis.y
	var e := part.walk.eye()
	var up := e.origin - sore.origin
	up = (up - along * up.dot(along)).normalized()
	var right := along.cross(up)
	if right.dot(e.basis.x) < 0.0:
		right = -right
	var root := e * (RunFists.SHOULDER * Vector3(1.0 if side == "r" else -1.0, 1, 1))
	if side == "l":
		var way := (-right * 0.86 + up * 0.5).normalized()
		var at := sore.origin + along * 0.105 + way * 0.062
		return [at, (at - root).normalized() + right * 0.25, -way, 0.9]
	var done := smoothstep(0.90, 0.97, k)
	var wound := clampf(k / 0.92, 0.0, 1.0)
	var end := body.winding(wound)
	var out := (end - sore.origin) - along * (end - sore.origin).dot(along)
	var a := atan2(out.dot(up), out.dot(right))                  # 0 on his right, up over the top
	var over := a > -0.5 and a < 2.5 and done <= 0.0
	# (while the strip goes round underneath his hand comes back over the top)
	var turn := a + 0.55 if over else lerpf(3.05, 0.05, smoothstep(0.0, 1.0, fposmod(a - 2.5, TAU) / (TAU - 3.0)))
	turn = lerpf(turn, 1.35, done)
	var from := right * cos(turn) + up * sin(turn)
	var far := lerpf(0.098 if over else 0.125, 0.070, done)
	how.far = lerpf(float(how.get("far", far)), far, 0.25)
	var mid := sore.origin + along * ((end - sore.origin).dot(along) * (1.0 - done))
	var p := mid + from * float(how.far)
	if over and wound > 0.0:
		body.winding(wound, p - from * 0.022)
	return [p, (p - root).normalized() - right * 0.35 * sin(maxf(turn, 0.0)), -from, lerpf(0.85, 0.35, done)]


## On his feet: who he is, and what he went back for.
func _stands() -> void:
	up = true
	RunStory.epsilon_is("with")
	part.goal(part._task_now())
	var m := part.mate
	part.say("trooper", "Where's everybody else?")
	part.after(7.0, func() -> void:
		for l: Array in [["trooper", "...Right."], ["rook", "Rook."], ["epsilon", "Epsilon. 6612."], ["rook", "I'm no good with numbers."], ["epsilon", "It's only the one."], ["rook", "Can you walk?"], ["epsilon", "I think so."]]:
			part.say(l[0], l[1]))
	part.use(gun.global_position, "Pull out the rifle", _holds_it_out, func() -> bool: return up and gun.visible and m.here(), 1.9)
	part.after(30.0, _finds_pistol)          # (whether you give him that rifle or not)
	part.mark(part.at_mark)


## The pistol of the man beside him.
func _finds_pistol() -> void:
	var m := part.mate
	if m == null or m.armed or not m.alive():
		return
	if not m.here():
		part.after(5.0, _finds_pistol)
		return
	m.takes_pistol()
	m.says("This'll do.")


func _holds_it_out() -> void:
	var m := part.mate
	var from := gun.global_transform
	var at := from.origin
	part.work.at_it({"at": at, "secs": 1.6, "tall": 1.0, "sure": true,
		"hands": func(side: String, _k: float) -> Array:
			return [] if side == "l" else [gun.global_transform * Vector3(0, 0.02, -0.12), (at - part.walk.eye().origin).normalized(), Vector3.DOWN, 0.95],
		"each": func(k: float) -> void:
			var e := part.walk.eye()
			var hold := Transform3D(e.basis * Basis(Vector3.UP, 1.3), e.origin - e.basis.z * 0.52 + e.basis.x * 0.12 - e.basis.y * 0.26)
			gun.global_transform = from.interpolate_with(hold, smoothstep(0.0, 0.7, k)),
		"then": func() -> void:
			gun.visible = false
			m.says("That's what I went back for.")
			part.after(4.0, _finds_pistol)
			part.after(18.0, func() -> void:
				if part.mate != null and part.mate.here():
					part.mate.says("Two hundred and eleven, over my head. Then the tanks."))})


# ================================================================ a frame

func tick(dt: float) -> void:
	if up:
		return
	var far := part.walk.pos.distance_to(where())
	if far > EAR or not part.past("pile"):
		return
	var loud := part.droids.any(func(d: RunDroid) -> bool: return d.alive() and d.pos.distance_to(where()) < 13.0)
	if lifted < 3 and not loud and not (lifted == 2 and not _pair):
		_tap -= dt
		if _tap <= 0.0:
			_taps += 1
			# (he hasn't the strength to go on like that for long)
			_tap = 0.42 if _taps % 3 else 2.1 if _taps < 15 else 7.0
			Sfx.play_from("pipe_tap", part.place, where(), -1.0, 0.03)
	if far < CLOSE and not loud:
		if RunStory.epsilon() == "":
			RunStory.epsilon_is("heard")
		if far > 3.4 and lifted == 0:
			part.goal(part._task_now(), "Optional: Follow the tapping")
	if far < 3.4 and part.once("found him"):
		part.goal(part._task_now(), "Optional: Save the trooper")
		part.say("trooper", "Was that you shouting?")
		part.say("rook", "I'm from the ridge.")
		part.say("trooper", "You're meant to be in bed.")
