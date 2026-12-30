class_name RunGate
extends RefCounted
## The barricade across command's trench and the men behind it. A trooper has
## waved at them before, and he was a droid. So Rook shouts, gets a bolt beside
## his head for it, stands up with his hands out, has a light go over him and
## takes his helmet off to show them his face, before they pull a piece of it
## aside. If Epsilon is with him it stays shut, and they put a short ladder
## over it.

enum {FIGHT, QUIET, SHOUTED, STANDS, LIT, OPENS, OPEN, LADDER}

enum {ON, ASKED, COMES_OFF, BARE, GOES_ON}      ## his helmet

const PEEK := 0.10
const LIGHT := 2.3               ## seconds from his boots to his helmet
const RISES := 0.75              ## seconds his hands take out to his sides,
const TO_HAT := 0.42             ## and from there to his helmet
const ASKS := 1.75               ## seconds into the light they ask for it,
const HEARS := 0.95              ## and he takes to hear that
const LETS_IN := 1.18            ## so much more light there is without it

var part: RunPart
var far: RunFar
var mode: int = FIGHT
var sentry: RidgeTrenchMan
var second: RidgeTrenchMan
var hands: Array[VetFieldsMan] = []
var _t := 0.0
var _light := -1.0
var _bright := 0.0
var _open := -1.0
var _out := false                # his hands are out
var helmet: RunHelmet
var _hands_up := 0.0             # how far they are out, 0 to 1,
var _at_hat := 0.0               # and how far on their way to his helmet
var _hat := ON
var _quiet := 0.0                # seconds nobody has said anything
var _lit := 1.0                  # how bright it is through his helmet
var ladder: Node3D
var _over := -1.0                # seconds since they took hold of that ladder


func _init(p: RunPart) -> void:
	part = p
	far = p.place as RunFar
	sentry = _rifle("sentry", far.spots.over, false)
	second = _rifle("second", far.spots.by, true)
	for i in 2:
		var at := far.on_floor(RunFar.GATE, Vector2(-2.5 - 0.7 * i, 0.35 - 0.75 * i))
		var r := RidgeMen.make(far, "hand" if i == 0 else "new4", {"set": "hub", "mud": 1.0, "at": at.origin, "yaw": 90.0})
		TrooperMud.level_to(r, Vector4(1.0, 1.0, 0.9, 0.7))
		var m := VetFieldsMan.new(r, func(q: Vector2) -> float: return far.lie(q.x, q.y))
		m.careful = true
		m.play("gest/idle_neutral", 0.0, 0.7 * i)
		hands.append(m)
	helmet = RunHelmet.for_man("rook", true)
	part.add_child(helmet)
	_lit = far.env.tonemap_exposure
	ladder = Node3D.new()
	far.add_child(ladder)
	var up := Node3D.new()
	ladder.add_child(up)
	up.rotation.y = PI * 0.5
	RidgeKit.ladder(far, up, Vector3.ZERO, Vector3.BACK, LONG)
	ladder.visible = false


func _rifle(who: String, at: Transform3D, low: bool) -> RidgeTrenchMan:
	var r := RidgeMen.make(far, who, {"gun": "dc15s", "set": "loco", "mud": 1.0})
	TrooperMud.level_to(r, Vector4(1.0, 1.0, 0.9, 0.8))
	var m := RidgeTrenchMan.new()
	m.setup(r, far, far.solids, at)
	m.level = at.origin.y
	m.walk.circles = []
	m.walk.boxes = []
	m.crouched = low
	m.aiming = true
	m.aim_to = at.origin + at.basis.z * 8.0 + Vector3.UP * 0.6
	return m


## As it stands where Rook starts again.
func enters(after_fight: bool) -> void:
	mode = FIGHT
	_t = 0.0
	_light = -1.0
	_bright = 0.0
	_open = -1.0
	_out = false
	_over = -1.0
	_hands_up = 0.0
	_at_hat = 0.0
	_hat = ON
	_quiet = 0.0
	helmet.stops()
	far.env.tonemap_exposure = _lit
	ladder.visible = false
	if part.mate != null:
		part.mate.listens = true
	far.gate_at(0.0)
	far.wire_down(0.0)
	far.gate_stands(true)
	far.flooded_with(0.0, part.walk.pos)
	for i in 2:
		var m := hands[i]
		m.let_go("l", 0.01)
		m.let_go("r", 0.01)
		var at := far.on_floor(RunFar.GATE, Vector2(-2.5 - 0.7 * i, 0.35 - 0.75 * i))
		m.rig.position = at.origin
		m.rig.rotation.y = PI * 0.5
		m.own()
	if after_fight:
		waits()


func shooters() -> Array:
	return [sentry, second]


func muzzles() -> Array[Vector3]:
	return [sentry.rig.muzzle(), second.rig.muzzle()]


# ================================================================ what Rook does

## The last of the droids is down, and nobody fires.
func waits() -> void:
	mode = QUIET
	_t = 0.0
	part.goal("Reach command")


## Can they see him from the barricade?
func _in_the_open() -> bool:
	var c := far.mid(Vector2i(9, 19))
	return part.walk.pos.x < c.x + 0.9 and part.walk.pos.z < c.z + 1.2


func may_shout() -> bool:
	if part.mate != null and part.mate.mode == RunMate.DOWN:
		return false
	return mode == QUIET and _t > 1.4 and part.walk.pos.distance_to((far.spots.asks as Transform3D).origin) < 13.0


func hint() -> bool:
	if may_shout():
		part.hud.prompt("E", "Shout")
		return true
	if mode == STANDS and not _out and part.walk.low:
		part.hud.prompt("Space", "Stand up")
		return true
	return false


func shouts() -> void:
	mode = SHOUTED
	_t = 0.0
	part.hud.prompt()
	part.say("rook", "Friendly!", true)
	var m := _friend()
	if m != null:
		var at := (far.spots.asks as Transform3D) * Vector3(-0.5, 0.0, -0.45)
		m.fires = RunMate.HOLDS
		m.listens = false
		m.go_to(at, func() -> void: m.gives_in(true))
	part.after(0.95, _bolt_beside)
	part.after(2.0, func() -> void:
		part.say("sentry", "The last lot waved at us!")
		part.say("rook", "I'm not waving!")
		part.say("sentry", "Stand up. Hands out."))
	part.after(7.2, func() -> void:
		mode = STANDS
		_t = 0.0
		if not _in_the_open():
			part.goal("Step out"))


## Epsilon, if he has come this far.
func _friend() -> RunMate:
	return part.mate if part.mate != null and part.mate.here() else null


## Into the bags beside his head.
func _bolt_beside() -> void:
	var e := part.walk.eye()
	var from := sentry.rig.muzzle()
	var side := (e.origin - from).cross(Vector3.UP).normalized()
	var best := {}
	for s: float in [1.0, -1.0]:
		var to := e.origin + side * s * 0.62 + Vector3.UP * 0.10
		var way := (to - from).normalized()
		var m: Dictionary = part.place.meets(from, way, 40.0)
		if m.what != "" and (best.is_empty() or (m.at as Vector3).distance_to(e.origin) < (best.at as Vector3).distance_to(e.origin)):
			best = {"at": m.at, "way": way, "what": m.what}
	if best.is_empty():
		best = {"at": e.origin + side * 0.8, "way": (e.origin - from).normalized(), "what": ""}
	sentry.shot()
	part._muzzle(from, best.way, RunPart.BLUE)
	part._glows(from, RunPart.BLUE, 0.6)
	Sfx.play_from("blaster_clone", part.place, from, 1.0, 0.04)
	var secs := part._bolt(from, best.at, RunPart.BLUE, RunPart._ends(best.what))
	part.after(secs, func() -> void:
		part.mud(best.at, 34, 1.1)
		Sfx.play_from("cover_smash", part.place, best.at, -6.0, 0.08, 1.3)
		part.bits.shake = maxf(part.bits.shake, 0.6)
		part._punch_v += Vector2(0.6, -1.0)
		part.walk.low = true)


## Up, both hands empty and away from him.
func _hands_out() -> void:
	_out = true
	part.laden = true
	part.hands.away = true
	part.after(0.35, func() -> void: part.work.lends(_empty_hand))


## Out beside his head, or on its way from there to the side of his helmet.
func _empty_hand(side: String, _k: float) -> Array:
	var s := 1.0 if side == "r" else -1.0
	var e := part.walk.eye()
	var up := smoothstep(0.0, 1.0, _hands_up)
	var shy := 0.006 * sin(part.clock * 2.3 + s)
	var out := Vector3(0.315 * s, lerpf(-0.52, -0.165, up) + shy, -0.40)
	if _at_hat <= 0.0:
		return [e * out, _turned(e, Vector3(0.22 * s, 1.0, 0.0)), _turned(e, Vector3(0.12 * s, 0.0, -1.0)), 0.12]
	# (in towards him, his palms turning to each other, until they are beside his eyes)
	var k := _at_hat * _at_hat * (3.0 - 2.0 * _at_hat)
	var at := out.lerp(Vector3(0.215 * s, -0.150, -0.02), k) + Vector3(0.05 * s, -0.03, 0.0) * sin(PI * k)
	return [e * at, _turned(e, Vector3(0.22 * s, 1.0, 0.0).lerp(Vector3(0.0, 0.92, -0.35), k)), _turned(e, Vector3(0.12 * s, 0.0, -1.0).slerp(Vector3(-s, 0.0, 0.0), k)), lerpf(0.12, 0.30, k)]


static func _turned(e: Transform3D, v: Vector3) -> Vector3:
	return (e.basis * v).normalized()


# ================================================================ a frame

func tick(dt: float) -> void:
	_t += dt
	if _out and part.laden:
		part.hands.away = true
	var near := part.walk.pos.distance_to(far.spots.over.origin) < 30.0
	for m: RidgeTrenchMan in [sentry, second]:
		m.rig.visible = near
		if near:
			_watches(m, dt)
			m.tick(dt)
	for m in hands:
		m.rig.visible = near
		if near:
			m.tick(dt)
	if not near:
		return
	match mode:
		STANDS:
			_hands_up = minf(1.0, _hands_up + dt / RISES) if part.work.full() else 0.0
			if not _out and not part.walk.low and part.walk.tall > 1.4 and _in_the_open() and part.papers.on == "" and part._throw < 0.0:
				_t = 0.0
				part.goal("Reach command")
				_hands_out()
				part.after(1.3, _asks)
		LIT:
			_hands_up = minf(1.0, _hands_up + dt / RISES)
			_light += dt / LIGHT
			_shows_face(dt)
		OPENS:
			_opening(dt)
		LADDER:
			_hands_over(dt)
		OPEN:
			var c: Vector2i = part.place.dug.tile(part.walk.pos.x, part.walk.pos.z)
			if c.x <= 1 and part.once("in"):
				(part as RunDawn).goes_in()
	_shines(dt)


## What they have their rifles on: the droids while there are any, and then him.
func _watches(m: RidgeTrenchMan, dt: float) -> void:
	var to: Vector3 = far.mid(Vector2i(8, 19)) + Vector3.UP * 1.2
	var best := INF
	if mode == FIGHT:
		for d in part.droids:
			if d.alive() and d.pos.distance_to(m.pos) < best and part.place.sees(m.pos + Vector3.UP * 1.6, d.pos + Vector3.UP * 1.5):
				best = d.pos.distance_to(m.pos)
				to = d.middle()
	else:
		to = part.you.chest()
	m.aim_to = m.aim_to.lerp(to, 1.0 - exp(-7.0 * dt))


func _shines(dt: float) -> void:
	var on := mode in [LIT, OPENS, OPEN, LADDER]
	_bright = move_toward(_bright, (1.0 if mode == LIT else 0.35) if on else 0.0, dt * (9.0 if mode == LIT else 0.5))
	if _bright <= 0.0:
		return
	var up := clampf(_light, 0.0, 1.0)
	far.flooded_with(_bright, part.walk.pos + Vector3.UP * lerpf(0.1, part.walk.tall + 0.05, up * up * (3.0 - 2.0 * up)))


# ================================================================ who he is

## The light goes on at his boots, and up him.
func _asks() -> void:
	mode = LIT
	_t = 0.0
	_light = -0.15
	Sfx.play_from("switches", part.place, far.flood.position, 6.0, 0.03, 0.7)
	part.after(ASKS, func() -> void:
		part.say("sentry", "Helmet off.")
		_hat = ASKED)


## He takes it off, they have a good look at him, and he puts it on again. None
## of it before the last word is said, and nobody talks while he sees nothing.
func _shows_face(dt: float) -> void:
	_quiet = 0.0 if part.hud.talking() else _quiet + dt
	match _hat:
		ASKED:
			if _t < ASKS + HEARS:
				return
			_at_hat = minf(1.0, _at_hat + dt / TO_HAT)
			if _at_hat >= 1.0 and _quiet > 0.0:
				_hat = COMES_OFF
				part.walk.held = true
				helmet.plays(false, _is_bare)
				part.after(RunHelmet.SHUTS + 0.05, func() -> void:
					part.work.lends(Callable())
					far.env.tonemap_exposure = _lit * LETS_IN)
		BARE:
			if _quiet > 0.35 and _t > 1.0:
				_hat = GOES_ON
				part.walk.held = true
				helmet.plays(true, _is_himself)
				part.after(CineHelmet.DARK.y + 0.03, func() -> void: far.env.tonemap_exposure = _lit)
				_let_in()


## Without it, the light in his face: who is he?
func _is_bare() -> void:
	_hat = BARE
	_t = 0.0
	part.walk.held = false
	var how := RunStory.epsilon()
	var l := [["sentry", "What's your number?"]]
	match how:
		"with":
			l += [["epsilon", "Mine's 6612. He's with me."], ["second", "Look at the state of them."], ["sentry", "...Let them in."]]
		"dead":
			l += [["rook", "6612."], ["rook", "That's not mine."], ["second", "Look at the state of him."], ["sentry", "...Let him in."]]
		_:
			l += [["rook", "...Hang on."], ["sentry", "Hang on?"], ["second", "Look at the state of him."], ["sentry", "...Let him in."]]
	part.after(0.45, func() -> void:
		for e: Array in l:
			part.say(e[0], e[1]))


## It is on again, and his hands are his own.
func _is_himself() -> void:
	_hat = ON
	part.walk.held = false
	part.laden = false
	part.hands.away = false


func _let_in() -> void:
	if _friend() != null:
		_ladder_over()
		return
	mode = OPENS
	_t = 0.0
	_open = -2.3
	# one at its free edge, the other lifts it by the middle
	hands[0].go([_by_gate(0.0, 0)], PI * 0.5)
	hands[1].go([_by_gate(0.0, 1)], PI * 0.5)


## Where they stand by it, that far open.
func _by_gate(_k: float, i: int) -> Vector2:
	var p := far.gate.global_transform * (Vector3(-0.62, 0, -0.42) if i == 0 else Vector3(-0.66, 0, 0.30))
	return Vector2(p.x, p.z)


func _opening(dt: float) -> void:
	_open += dt
	if _open < 0.0:
		if _open > -0.7 and part.once("they take hold"):
			for i in 2:
				for s: String in ["l", "r"]:
					hands[i].hand(s, _on_gate.bind(i, s), 0.55)
		return
	var k := clampf(_open / 2.3, 0.0, 1.0)
	if part.once("it drags"):
		Sfx.play_from("ramp_move", part.place, far.gate.global_position, -3.0, 0.05, 1.2)
		Sfx.play_from("wood_creak", part.place, far.gate.global_position, 0.0, 0.05)
	far.gate_at(TrooperRig.ease(k))
	for i in 2:
		var p := _by_gate(k, i)
		var r := hands[i].rig
		var was := r.position
		r.position = Vector3(p.x, far.lie(p.x, p.y), p.y)
		var to := far.gate.global_transform * Vector3(0, 0, -0.42 if i == 0 else 0.30) - r.position
		r.rotation.y = lerp_angle(r.rotation.y, atan2(to.x, to.z), 1.0 - exp(-9.0 * dt))
		hands[i].yaw = r.rotation.y
		hands[i]._last = r.transform
		if was.distance_to(r.position) > 0.002 and fmod(_open + i * 0.2, 0.42) < dt:
			Sfx.play_from("step_ground", part.place, r.position, -14.0, 0.1)
	if k >= 1.0:
		mode = OPEN
		far.gate_stands(false)
		Sfx.play_from("hammer_metal", part.place, far.gate.global_position, -9.0, 0.05, 0.7)
		for m in hands:
			m.let_go("l", 0.6)
			m.let_go("r", 0.6)
		hands[0].go([Vector2(hands[0].rig.position.x - 0.9, far.mid(RunFar.GATE).z + 0.55)], 0.6)


## A hand on the sheet: [palm, fingers, the palm's way, elbow, grip].
func _on_gate(i: int, s: String) -> Array:
	var g := far.gate.global_transform
	var z := -0.45 if i == 0 else (0.42 if s == "l" else 0.08)
	var y := (1.18 if s == "l" else 0.82) if i == 0 else 1.05
	return [g * Vector3(-0.03, y, z), (g.basis.y * 0.6 + g.basis.x * 0.3 + g.basis.z * (-0.5 if i == 0 else 0.0)).normalized(), g.basis.x, Vector3(0.7 if s == "l" else -0.7, -0.6, -0.3), 0.55]


# ================================================================ over it, with Epsilon

const LONG := 1.52               ## metres, four rungs
const SIDE := 0.24               ## that far across the barricade it stands
## Its way from their side to his: seconds, then its foot (out, up) and how far
## its top leans back to them (radians).
const WAY := [[0.0, -0.46, -0.05, 0.0], [0.9, -0.48, 0.62, 0.05], [1.8, 0.02, 1.46, 0.72], [2.6, 0.74, 1.30, 1.02], [3.4, 0.96, 0.45, 0.62], [3.9, 0.84, 0.0, 0.31]]

func _ladder_over() -> void:
	mode = LADDER
	_t = 0.0
	_over = -2.0
	ladder.visible = true
	ladder.transform = _ladder_at(0.0)
	_friend().gives_in(false)
	for i in 2:
		hands[i].go([_by_gate(0.0, i)], PI * 0.5)


func _ladder_at(t: float) -> Transform3D:
	var a: Array = WAY[0]
	var b: Array = WAY[-1]
	for i in WAY.size() - 1:
		if t >= WAY[i][0]:
			a = WAY[i]
			b = WAY[i + 1]
	var k := smoothstep(0.0, 1.0, clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
	return far.on_floor(RunFar.GATE) * Transform3D(Basis(Vector3.BACK, lerpf(a[3], b[3], k)), Vector3(lerpf(a[1], b[1], k), lerpf(a[2], b[2], k), SIDE))


func _hands_over(dt: float) -> void:
	var was := _over
	_over += dt
	if _over < 0.0:
		if _over > -0.6 and was <= -0.6:
			for i in 2:
				hands[i].hand("r" if i == 0 else "l", _on_rail.bind(i, 0.0), 0.5)
				hands[i].hand("l" if i == 0 else "r", _on_rail.bind(i, 0.32), 0.55)
		return
	ladder.transform = _ladder_at(_over)
	far.wire_down(smoothstep(1.9, 3.0, _over))
	if was < 0.1 and _over >= 0.1:
		Sfx.play_from("wood_creak", part.place, ladder.global_position, -2.0, 0.05, 1.1)
	if was < 3.1 and _over >= 3.1:
		for m in hands:
			m.let_go("l", 0.6)
			m.let_go("r", 0.6)
	if was < 3.85 and _over >= 3.85:
		Sfx.play_from("hammer_metal", part.place, ladder.global_position, -12.0, 0.05, 0.7)
		Sfx.play_from("boots_land", part.place, ladder.global_position, -6.0, 0.05, 1.1)
		hands[0].go([Vector2(far.mid(RunFar.GATE).x - 1.7, far.mid(RunFar.GATE).z - 0.5)], PI * 0.5)
		hands[1].go([Vector2(far.mid(RunFar.GATE).x - 2.0, far.mid(RunFar.GATE).z + 0.55)], PI * 0.5)
		if _friend() != null:
			part.say("epsilon", "I'm going first.")
			part.say("rook", "It's four rungs.")
	if was < 7.6 and _over >= 7.6:
		var at := far.on_floor(RunFar.GATE)
		var l := {"foot": at * Vector3(1.30, 0, SIDE), "out": Vector2(-1, 0), "top": at * Vector3(-0.05, 1.46, SIDE), "rail": (at * Vector3(0, LONG + 0.24, 0)).y}
		if _friend() != null:
			_friend().climbs_over(l, at * Vector3(-0.62, 0, SIDE), func() -> void:
				if _friend() != null:
					_friend().go_to(far.mid(Vector2i(1, 19)) + Vector3(0.2, 0, -0.45)))
		part.after(5.6, func() -> void:
			part.use(ladder.global_transform * Vector3(0, 1.0, 0), "Climb over", func() -> void:
				part.walk.climb(l)
				part.after(1.0, (part as RunDawn).goes_in), func() -> bool: return mode == LADDER and not part.walk.held, 2.0))


## A hand on his rail of it, as high as he gets: [palm, fingers, the palm's way, elbow, grip].
func _on_rail(i: int, lower: float) -> Array:
	var x := ladder.global_transform
	var r := hands[i].rig
	var side := -0.235 if i == 0 else 0.235
	var from: Vector3 = r.bone_pos("r_upper" if (i == 0) == (lower == 0.0) else "l_upper")
	var y := clampf((x.affine_inverse() * from).y + 0.15 - lower, 0.15, LONG)
	var at := x * Vector3(-0.02, y, side)
	at = from + (at - from).limit_length(0.52)
	return [at, (x.basis.x * 0.8 + x.basis.y * 0.3).normalized(), -x.basis.z * signf(side), Vector3(-0.7 if (i == 0) == (lower == 0.0) else 0.7, -0.6, -0.3), 0.7]
