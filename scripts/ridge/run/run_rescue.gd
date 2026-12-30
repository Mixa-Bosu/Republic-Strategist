class_name RunRescue
extends RefCounted
## Private Epsilon under his beam. He taps on a pipe, three and three, and stops
## while droids are about. Three beams lie across the way in; when the second is
## off, two droids come. Then his arm wants binding, and he comes along
## (RunPart.mate) or he doesn't.

const DOOR := Vector2i(30, 40)
const HOLLOW := Vector2i(29, 40)
const EAR := 17.0                ## metres: from here on he can be heard
const CLOSE := 10.0              ## and that's when it is worth a word
const LIFTS := 1.9               ## seconds a beam takes
const BINDS := 2.4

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
	gun = land.rifle_at(land.on_floor(HOLLOW, Vector2(-0.62, 0.44)) * Transform3D(Basis(Vector3.UP, 2.5) * Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.34, 0)), "dc15s")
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
		var at := _roll.global_position
		part.work.at_it({"at": at, "secs": 0.25, "tall": 1.35,
			"hands": func(side: String, _k: float) -> Array:
				return [] if side == "l" else [at + Vector3(0, 0.05, 0), (at - part.walk.eye().origin).normalized(), Vector3.DOWN, 0.75],
			"each": func(k: float) -> void: _roll.visible = k < 0.6}),
		func() -> bool: return lifted == 3 and not cloth and not up, 1.7)


# ================================================================ the beams

## They come for the noise, and he has stopped tapping.
func _company() -> bool:
	return _pair and part.squads.has("pair") and (part.squads.pair as RunSquad).left() > 0


func _lift(i: int) -> void:
	var n := beams[i]
	var from := _lies[i]
	var over := Transform3D(Basis(Vector3.UP, 0.05) * from.basis, from.origin + Vector3(0.25, 0.42, 0))
	var stand: Vector3 = part.place.mid(DOOR) + Vector3(0.62, 0, 0.0)
	Voice.grunt("rook", "heave", {"db": -8.0})
	part.work.at_it({"at": from.origin, "stand": stand, "tall": 1.05 if i < 2 else 1.35, "secs": LIFTS, "hold": true,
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
	var arm := m.bone("l_fore")
	# (on his left, by that arm)
	var by := (m.bone("l_upper") - m.bone("r_upper")) * Vector3(1, 0, 1)
	var on := part.ruin.keep_out(Vector2(arm.x, arm.z) + Vector2(by.x, by.z).normalized() * 0.55, 0.24, part.walk.pos.y)
	var stand := Vector3(on.x, arm.y, on.y)
	part.work.at_it({"at": arm, "stand": stand, "tall": 0.72, "secs": BINDS, "hold": true,
		"hands": func(side: String, k: float) -> Array:
			var s := 1.0 if side == "r" else -1.0
			var a := k * TAU * 3.0
			var e := part.walk.eye().basis
			var p: Vector3 = arm + e.x * 0.07 * s + (Vector3(0, sin(a), 0) * 0.05 + e.z * 0.05 * cos(a) if side == "r" else Vector3.ZERO) + Vector3.UP * 0.05
			return [p, (-e.z + Vector3.DOWN * 0.3).normalized(), -e.x * s + Vector3.DOWN * 0.4, 0.6],
		"each": func(k: float) -> void:
			if k > 0.4:
				m.is_bound(false),
		"else": func() -> void: m.body.wrapped(false, false),
		"then": func() -> void:
			bound = true
			m.is_bound()
			m.gets_up(_stands)})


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
	part.work.at_it({"at": at, "secs": 1.6, "tall": 1.0,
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
			_tap = 0.42 if _taps % 3 else 2.1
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
