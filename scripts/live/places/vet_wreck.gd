extends VetPlace
## Inside the shuttle, right after she came down: your man stumbles through her
## and gets the hatch open, before the scene outside. Her bay in the dark, over on
## her port side with her nose in the ground, two red lamps, smoke under the
## ceiling, and what was lashed down lies about. The pilot sits belted into the
## last seat with a blanket over him, as VetFieldsPilot has him in vet_fields.
##
##   [do wake]      you lie on her floor and get up (done, 6 s). From then on you walk yourself (with [double 5 0.8]
##                  over it: you've had a knock)
##   [do stumble]   your man comes down from the cockpit through the door beside the benches; she settles, he loses his
##                  footing, runs into the wall, shakes his head and turns round to you (done)
##   [do hatch]     he goes to the button: nothing. Again: nothing. Then with his fist: she opens, sticks, and falls
##                  open; dust and cold light come in (done as it lies on the ground), and he goes out ahead of you
##
## Marks: floor, out (where the scene may end), button. Her own space is as in
## AttackShuttle; the place is level, she isn't.

const PITCH := -6.0                      # her nose down
const ROLL := 5.0                        # and over to port, the wing that touched first
const HINGE := Vector3(0, 0.94, -9.29)
const RAMP_DOWN := AttackShuttle.RAMP + 16.0 + 6.0
const WAKES := Vector3(-0.24, 1.24, -5.32)
const BUTTON := Vector3(0.765, 2.33, -8.93)
const DOOR := Vector3(0, 1.4, -9.7)      # where you hear it
const RED := Color("ff2f16")
const COLD := Color("a8c2ee")

signal ticked(delta: float)

var ship: Node3D
var way: VetShuttleWay
var mate: VetFieldsMan
var _dead: VetFieldsPilot
var _t := 0.0
var _open := 0.0
var _haze: Array[VetHaze] = []
var _lamps: Array = []                   # the two red ones, and what glows on them
var _cold: SpotLight3D
var _cold_in: OmniLight3D
var _bulb: OmniLight3D                   # the one that still tries
var _wakes := {}
var _sounds: Array = []


func build(_args: Array) -> void:
	env.background_color = Color("0b1218")
	env.ambient_light_color = Color("3a4a68")
	env.ambient_light_energy = 0.30
	env.fog_enabled = true
	env.fog_light_color = Color("5b6c70")
	env.fog_light_energy = 0.9
	env.fog_density = 0.055
	env.fog_sky_affect = 1.0
	env.tonemap_exposure = 1.45
	_put_ship()
	_outside()
	_dress()
	_light()
	_marks()
	_people()
	floor_at = floor_y
	camera("bay", _in(Vector3(0.45, 2.75, -3.4)), _in(Vector3(0, 1.6, -9.0)), 62.0)
	for e in [["alarm_low", -20.0], ["fire_loop", -27.0], ["wind_light", -22.0]]:
		_sounds.append(Sfx.loop(e[0], self, e[1]))


func _exit_tree() -> void:
	for p in _sounds:
		if is_instance_valid(p):
			(p as Node).queue_free()


func _in(p: Vector3) -> Vector3:
	return ship.transform * p


func _put_ship() -> void:
	ship = AttackShuttle.create()
	ship.name = "Shuttle"
	add_child(ship)
	var b := Basis(Vector3.RIGHT, deg_to_rad(PITCH)) * Basis(Vector3.BACK, deg_to_rad(ROLL))
	ship.transform = Transform3D(b, Vector3(0, 0.09 - (b * HINGE).y, 0))
	AttackShuttle.legs(ship, 0.0)
	way = VetShuttleWay.make(ship)
	way.hatch_shut = true
	for called: String in VetShuttleWay.OUTER:
		AttackShuttle.part(ship, called).visible = called == "Nose"
	way.visible = true
	# The door to the stair has jumped off its rail and hangs half open.
	way.door(0.80)
	way._leaf.rotation_degrees = Vector3(-3.0, 0, 0)
	# No current: her ceiling lamps and her screens are out.
	for m: MeshInstance3D in [AttackShuttle.part(ship, "Bay"), way.get_child(0), way._leaf]:
		var dead := (m.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		dead.emission_energy_multiplier = 0.015
		dead.albedo_color = Color(0.80, 0.80, 0.82)
		m.set_surface_override_material(0, dead)
	_hatch(0.0)
	AttackShuttle.hatch_button(ship, 0.0, 0.7)


func _hatch(k: float) -> void:
	_open = k
	AttackShuttle.part(ship, "Ramp").rotation.x = deg_to_rad(RAMP_DOWN) * k
	AttackShuttle.part(ship, "RampTip").rotation.x = deg_to_rad(AttackShuttle.RAMP_TIP) * smoothstep(0.45, 0.85, k)


# ================================================================ the floor

func floor_y(p: Vector2) -> float:
	return _height(p, false)


## The same for his boots: on the stair it goes step by step.
func _boots_y(p: Vector2) -> float:
	return _height(p, true)


func _height(p: Vector2, boots: bool) -> float:
	var q := ship.transform.affine_inverse() * Vector3(p.x, 0.6, p.y)
	if absf(q.x) > 2.0 or q.z < -12.9 or q.z > -2.6:
		return 0.0
	var y := 0.0
	for i in 2:
		var up := _deck(q.z)
		if q.x < -0.80 and q.z > -6.9:
			up = way.steps_at(Vector2(q.x, q.z), false) if boots else way.floor_at(Vector2(q.x, q.z), false)
		y = (ship.transform * Vector3(q.x, up, q.z)).y
		q = ship.transform.affine_inverse() * Vector3(p.x, y, p.y)
	return lerpf(0.0, maxf(0.0, y), smoothstep(-12.78, -12.55, q.z))


## Her floor, and over the sill onto the ramp: it lies on the ground with its foot, a hand's breadth higher than it began.
func _deck(z: float) -> float:
	var ramp := HINGE.y - 0.009 + maxf(0.0, HINGE.z - z) * 0.098
	return lerpf(ramp, AttackShuttle.FLOOR, smoothstep(-9.34, -9.10, z))


# ================================================================ what is outside

func _outside() -> void:
	var g := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 50)
	g.mesh = plane
	g.position = Vector3(0, -0.005, -34.6)
	g.material_override = CineKit.shader_mat("shader_type spatial; varying vec3 p; float h(vec2 q) { return fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5); } float n(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1,0)), f.x), mix(h(i + vec2(0,1)), h(i + vec2(1,1)), f.x), f.y); } void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { float a = n(p.xz * 0.9) * 0.5 + n(p.xz * 3.1) * 0.3 + n(p.xz * 11.0) * 0.2; float c = abs(n(p.xz * 1.7 + 4.0) - 0.5); ALBEDO = mix(vec3(0.045, 0.055, 0.07), vec3(0.15, 0.17, 0.20), a) * mix(0.35, 1.0, smoothstep(0.0, 0.035, c)); ROUGHNESS = 0.9 - 0.25 * a; }")
	add_child(g)
	var s := VetPortPile.new()
	var crystal := VetPortKit.paint("5f86b4", 0.25, 0.1, 0.05, 1.0)
	var earth := VetPortKit.paint("2c3138", 0.95, 0.0)
	for e in [[Vector3(-4.2, 0, -16.5), 1.7, 6], [Vector3(4.6, 0, -18.0), 2.4, 7], [Vector3(-7.5, 0, -22.0), 3.4, 7], [Vector3(1.8, 0, -24.5), 1.9, 5]]:
		s.shards(e[0], e[1], e[2], crystal, rng, Vector3.ZERO, 0.13)
	# The stones she has pushed up in front of her, either side of the ramp and clear of it.
	var kinds: Array = MapLand._pieces("stones")
	var heaps := kinds.map(func(_k): return [])
	var turn := RandomNumberGenerator.new()
	turn.seed = 83
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(1.35, 3.0), rng.randf_range(-0.05, 0.12), rng.randf_range(-12.4, -9.8))
		var r := rng.randf_range(0.12, 0.42)
		if kinds.is_empty():
			s.ball(at, Vector3(r * 1.3, r * 0.75, r), earth, 7)
			continue
		var kind: Mesh = kinds[i % kinds.size()]
		var big := r * 2.6 / kind.get_aabb().size.x
		at.x = side * maxf(absf(at.x), 1.30 + r * 1.3)
		at.y = -0.14 * kind.get_aabb().size.y * big
		heaps[i % kinds.size()].append(MapLand._stand(at, big, turn, 0.22))
	for k in kinds.size():
		MapLand._many(self, kinds[k], MapLand._clutter_mat("stones", kinds[k], "565e6c", 1.0), heaps[k], false)
	s.commit(self, VetPortKit.town(), false, "Field")


# ================================================================ what lies about in her

func _dress() -> void:
	var s := VetPortPile.new()
	var crate := VetPortKit.paint("5a5f55", 0.7, 0.15)
	var lid := VetPortKit.paint("70614a", 0.75, 0.1)
	var dark := VetPortKit.paint("2c3034", 0.6, 0.3)
	var white := VetPortKit.paint("c9c6bd", 0.6, 0.05)
	var paper := VetPortKit.paint("b9b19c", 0.95, 0.0)
	var strap := VetPortKit.paint("a8781f", 0.9, 0.0)
	var F := AttackShuttle.FLOOR
	# (everything has slid forward and to port, as she lies; each thing lies on her floor on one of its own sides)
	for e in [[Vector3(0.44, 0.24, 0.32), Vector3(-0.49, 0.12, -8.00), 24.0, crate], [Vector3(0.36, 0.20, 0.26), Vector3(-0.49, 0.10, -8.50), -13.0, lid], [Vector3(0.26, 0.26, 0.40), Vector3(0.50, 0.13, -4.02), 8.0, crate],
		[Vector3(0.30, 0.09, 0.20), Vector3(-0.44, 0.045, -4.02), 41.0, white], [Vector3(0.17, 0.05, 0.11), Vector3(0.38, 0.025, -6.15), -30.0, dark], [Vector3(0.12, 0.04, 0.07), Vector3(-0.38, 0.02, -5.62), 70.0, white]]:
		var size: Vector3 = e[0]
		var at: Vector3 = (e[1] as Vector3) + Vector3(0, F + 0.004, 0)
		s.box(size, at, e[3], Vector3(0, e[2], 0), 0.012)
		if size.x > 0.25 and size.y > 0.15:
			s.box(Vector3(0.035, size.y + 0.006, size.z + 0.008), at, strap, Vector3(0, e[2], 0), 0.0)
	for e in [[Vector3(0.24, 0, -5.95), 12.0], [Vector3(-0.20, 0, -6.95), 65.0], [Vector3(-0.42, 0, -7.10), -20.0], [Vector3(0.33, 0, -7.55), 100.0], [Vector3(0.10, 0, -4.10), -48.0], [Vector3(-0.33, 0, -4.35), 30.0]]:
		s.box(Vector3(0.15, 0.0025, 0.21), (e[0] as Vector3) + Vector3(0, F + 0.0065 + 0.0006 * absf(e[1]) * 0.05, 0), paper, Vector3(0, e[1], 0), 0.0)
	# Two canisters that have rolled against the wall, and a strap that came down with its loop.
	for e in [[Vector3(-0.665, F + 0.062, -6.98), 0.055, 0.30], [Vector3(-0.655, F + 0.062, -7.58), 0.055, 0.26]]:
		var a: Vector3 = e[0]
		s.rod(a - Vector3(0, 0, e[2] * 0.5), a + Vector3(0, 0, e[2] * 0.5), e[1], white, 14)
		s.rod(a + Vector3(0, 0, e[2] * 0.5), a + Vector3(0, 0, e[2] * 0.5 + 0.03), 0.022, dark, 10)
	s.commit(ship, VetShuttleWay.metal(), false, "Loose")
	# A cover of her ceiling hangs down by its cables, on the port side of the aisle, over the crates.
	var hang := Node3D.new()
	hang.name = "Hanging"
	ship.add_child(hang)
	hang.position = Vector3(-0.40, 3.10, -8.20)
	var h := VetPortPile.new()
	h.box(Vector3(0.40, 0.012, 0.66), Vector3(0.0, -0.36, 0.05), VetPortKit.paint("8a847c", 0.62, 0.25), Vector3(28, 0, -38), 0.004)
	h.cable([Vector3(-0.10, 0.06, 0.20), Vector3(-0.12, -0.12, 0.23), Vector3(-0.13, -0.24, 0.24)], 0.008, dark)
	h.cable([Vector3(0.02, 0.06, -0.10), Vector3(0.08, -0.25, -0.12), Vector3(0.02, -0.52, -0.02), Vector3(0.05, -0.66, -0.05)], 0.007, VetPortKit.paint("8a2a1c", 0.6, 0.0))
	h.cable([Vector3(-0.04, 0.06, 0.0), Vector3(-0.02, -0.20, 0.02), Vector3(0.0, -0.34, 0.03)], 0.007, VetPortKit.paint("2c4f78", 0.6, 0.0))
	h.commit(hang, VetShuttleWay.metal(), true, "Cover")
	# The blanket over the pilot.
	VetFieldsPilot.blanket(ship, 6)


func _light() -> void:
	for l in way.lamps:
		l.light_energy = 0.0
		l.visible = false
	for e in [[Vector3(0.0, 3.02, -7.15), 1.5, 3.6, 0.0], [Vector3(0.0, 3.20, -3.60), 0.95, 3.0, 2.1]]:
		var at: Vector3 = e[0]
		var l := VetPortKit.light(ship, at + Vector3(0, -0.10, 0), RED, e[1], e[2], false, 40)
		l.light_specular = 0.3
		var glow := VetKit.lit(RED, 2.4)
		VetKit.box(ship, Vector3(0.10, 0.045, 0.16), at, glow)
		_lamps.append([l, e[1], e[3], glow])
	# (a lamp over the hatch that comes on and goes out)
	_bulb = VetPortKit.light(ship, Vector3(0.28, 2.95, -8.30), Color("cfe0ff"), 0.0, 3.0, false, 40)
	_cold = VetPortKit.beam(self, Vector3(-1.6, 3.9, -17.6), Vector3(0.0, 1.0, -8.2), COLD, 0.0, 24.0, 18.0, true, 60)
	_cold_in = VetPortKit.light(self, Vector3(0, 3.0, -10.8), COLD, 0.0, 5.0, false, 60)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("9db8e8")
	moon.light_energy = 0.35
	moon.rotation_degrees = Vector3(-34, 150, 0)
	moon.light_cull_mask = 0xFFFFD
	add_child(moon)
	light = self
	for n in ship.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = 2 if not String(n.name).begins_with("Nose") else 1
	# Smoke under her ceiling, and what stands in front of her.
	var smoke := VetHaze.make(ship, AABB(Vector3(-0.7, 2.35, -9.0), Vector3(1.4, 0.85, 6.0)), 60, 1.1, Color("6d6460"), 0.16)
	smoke.flow = Vector3(0.0, 0, 0.12)
	var low := VetHaze.make(ship, AABB(Vector3(-0.7, 1.0, -9.0), Vector3(1.4, 1.5, 6.0)), 36, 1.2, Color("56555c"), 0.07)
	low.flow = Vector3(0.0, 0, 0.08)
	var out := VetHaze.make(self, AABB(Vector3(-9, 0, -26), Vector3(18, 3.6, 15.5)), 90, 4.2, Color("8fa0a6"), 0.22)
	out.flow = Vector3(0.25, 0, 0.25)
	_haze = [smoke, low, out]


func _marks() -> void:
	var f := _in(Vector3(WAKES.x, AttackShuttle.FLOOR, WAKES.z))
	mark("floor", Vector3(f.x, floor_y(Vector2(f.x, f.z)), f.z), 180.0)
	start = "floor"
	mark("out", Vector3(0.1, 0, -13.0), 180.0)
	mark("button", _in(Vector3(0.215, AttackShuttle.FLOOR, -8.80)), 90.0)
	mark("mate", _in(Vector3(VetShuttleWay.LANE, way.floor_at(Vector2(VetShuttleWay.LANE, -5.62), false), -5.62)), 180.0)
	# (her walls as they are at the height of your shoulders)
	var put := func(x0: float, x1: float, z0: float, z1: float) -> void:
		solid(Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5), Vector3(x1 - x0, 1, z1 - z0))
	put.call(0.62, 2.6, -12.4, -5.75)
	put.call(-2.7, -0.80, -12.4, -6.62)
	put.call(-2.7, -0.86, -6.62, -5.92)       # (the door has wedged itself: there's no getting up there again)
	put.call(-2.7, -0.62, -5.92, -2.4)
	put.call(0.52, 2.6, -5.75, -2.4)
	put.call(-2.0, 2.0, -3.05, -2.2)
	put.call(-0.80, -0.26, -8.66, -7.76)      # the crates against her wall
	_shut_box = boxes.size()
	put.call(-1.2, 1.2, -9.9, -9.55)          # and the hatch, while it's shut
	walls.append([Vector2(0, -1), 18.5])
	walls.append([Vector2(1, 0), 5.5])
	walls.append([Vector2(-1, 0), 5.5])

var _shut_box := -1


func _people() -> void:
	var m := person("mate", "mate", {"flour": 0.5, "pack": true, "hoses": true})
	m.play_anim("gest/idle_neutral", 0.0)
	mate = VetFieldsMan.new(m, floor_y)
	mate.careful = true
	mate.gait = "sore"
	mate.pace = 1.0
	mate.body.floor_at = _boots_y
	mate.step_db = -4.0
	m.visible = false
	var p := VetMen.make(self, "pilot", {"flour": 0.0})
	men["pilot"] = p
	_dead = VetFieldsPilot.sit(self, ship, p, 6)
	for r: Node in [m, p]:
		for n in r.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).layers = 3
			if r == p:
				(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	if delta <= 0.0:
		for h in _haze:
			h.tick(0.0)
		return
	_t += delta
	for h in _haze:
		h.tick(delta)
	for l in _lamps:
		# (they go round once a second and a half, as an alarm does with the sound off)
		var k := pow(0.5 + 0.5 * sin(_t * 3.6 + float(l[2])), 1.6)
		(l[0] as OmniLight3D).light_energy = float(l[1]) * lerpf(0.30, 1.0, k)
		(l[3] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.7, 3.0, k)
	var tries := fposmod(_t, 4.7)
	_bulb.light_energy = 0.75 if tries < 0.09 or tries > 0.22 and tries < 0.27 or tries > 0.55 and tries < 1.25 else 0.0
	_sparks_t -= delta
	if _sparks_t < 0.0:
		_sparks_t = rng.randf_range(1.6, 4.2)
		VetCockpitKit.sparks(ship, Vector3(-0.36, 2.44, -8.25), Vector3(0.25, -1, 0.1).normalized(), 18, 1.2, 0.7)
		Sfx.play_at("sparks_%d" % (1 + randi() % 3), way, -12.0)
	if stage != null and stage.men.has("mate"):
		(stage.men.mate as LiveMan).free = true
	if _dead.is_processing():
		_dead.settle()
	mate.tick(delta)
	_getting_up(delta)
	ticked.emit(delta)

var _sparks_t := 2.2


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(clampf(t / secs, 0.0, 1.0))


func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"wake":
			_wake()
		"stumble":
			_stumble()
		"hatch":
			_gets_out()
		_:
			return false
	return true


# ================================================================ you

const UP_SECS := 6.4

func _wake() -> void:
	_wakes = {"t": 0.0}
	Sfx.play("hull_quake_1", -10.0)
	while not _wakes.is_empty():
		await ticked
	done.emit("wake")


## On your side on her floor with the dead man over you, then on an elbow, on a
## knee, and up along the wall with your face to the front.
func _getting_up(delta: float) -> void:
	if _wakes.is_empty():
		return
	_wakes.t += delta
	var t: float = _wakes.t
	if stage == null or stage.view == "room" or t >= UP_SECS:
		_wakes = {}
		if stage != null:
			stage.flown = {}
			if stage.own != null:
				stage.own.rig.visible = stage.own.on
		return
	if stage.own != null:                    # (your own legs would be standing there already)
		stage.own.rig.visible = false
	var A := VetPortAfter
	var eye := stage.you.eye()
	# [when, where from her floor under you: x, height, z; pitch, yaw, roll in degrees]
	var keys := [[0.0, Vector3(-0.20, 0.17, 0.92), 20.0, -44.0, 62.0], [1.9, Vector3(-0.20, 0.175, 0.92), 23.0, -40.0, 56.0], [2.9, Vector3(-0.16, 0.44, 0.80), 6.0, -36.0, 28.0], [3.5, Vector3(-0.14, 0.46, 0.76), -6.0, -30.0, 22.0],
		[4.5, Vector3(-0.04, 0.92, 0.46), -24.0, -4.0, 9.0], [4.9, Vector3(-0.03, 0.95, 0.40), -18.0, 6.0, 7.0], [6.0, Vector3(0.0, 1.60, 0.0), -4.0, 0.0, -3.0], [UP_SECS, Vector3(0, 1.57, 0), 0.0, 0.0, 0.0]]
	var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1][0]):
		i += 1
	var u := A.ease_(t, keys[i][0], keys[i + 1][0])
	var off := (keys[i][1] as Vector3).lerp(keys[i + 1][1], u)
	var ang := Vector3(lerpf(keys[i][2], keys[i + 1][2], u), lerpf(keys[i][3], keys[i + 1][3], u), lerpf(keys[i][4], keys[i + 1][4], u))
	ang.z += 1.2 * sin(t * 2.1) * (1.0 - A.ease_(t, 5.0, UP_SECS))
	var e := eye.basis.get_euler()
	var to_you := A.ease_(t, 5.0, UP_SECS)
	var b := Basis.from_euler(Vector3(deg_to_rad(ang.x) + e.x * to_you, lerp_angle(0.0, e.y, to_you) + deg_to_rad(ang.y), deg_to_rad(ang.z)))
	stage.flown = {"at": Transform3D(b, (stage.you.pos + off).lerp(eye.origin, A.ease_(t, 5.8, UP_SECS))), "fov": stage.FOV_EYES}
	if t > 2.0 and t - delta <= 2.0 or t > 3.6 and t - delta <= 3.6 or t > 5.0 and t - delta <= 5.0:
		Sfx.play("armour_move_%d" % (1 + randi() % 2), -8.0)


# ================================================================ him

func _p2(x: float, z: float) -> Vector2:
	var w := _in(Vector3(x, AttackShuttle.FLOOR, z))
	return Vector2(w.x, w.z)


func _hand_at(p: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, grip: float) -> Callable:
	return func() -> Array:
		var b := ship.transform.basis.orthonormalized()
		return [_in(p), b * fingers.normalized(), b * palm.normalized(), elbow, grip]


## Down from the cockpit, and across her floor.
func _stumble() -> void:
	var m := mate
	var r := m.rig
	r.visible = true
	r.transform = marks.mate
	m.own()
	m.yaw = PI
	m._last = r.transform
	m.body.floor_at = _boots_y
	Sfx.play_at("step_deck_2", r, 0.0)
	# A hand on the frame of the door, his head down under its top.
	m.stand = "hurt/idle"
	m.bow(16.0, 0.3)
	# The other over his belly: there's no room for an elbow in there.
	m.hand("r", func() -> Array:
		var g := r.global_basis.orthonormalized()
		return [r.bone_pos("pelvis") + g * Vector3(-0.03, 0.17, 0.20), (g * Vector3(0.9, 0.2, 0.35)).normalized(), (g * Vector3(0.2, -0.1, -1.0)).normalized(), Vector3(-0.12, -1.0, -0.1), 0.35], 0.01)
	m.go([_p2(-1.52, -6.09), _p2(-1.28, -6.37), _p2(-0.82, -6.43), _p2(-0.40, -6.46)])
	await _secs(0.55)
	var frame := _hand_at(Vector3(-0.67, 2.28, -6.66), Vector3(0.1, 0.9, 0.35), Vector3(-0.5, 0, -0.85), Vector3(0.7, -0.6, -0.2), 0.45)
	m.hand("l", func() -> Array:
		# (his elbow goes behind him as he gets past it)
		var a: Array = frame.call()
		a[3] = (a[3] as Vector3).lerp(Vector3(0.25, -0.15, -0.95), smoothstep(0.50, 0.12, (r.global_transform.affine_inverse() * (a[0] as Vector3)).z))
		return a, 0.6)
	var holds := true
	while m.busy():
		if holds and (r.global_transform.affine_inverse() * (frame.call()[0] as Vector3)).z < 0.38:
			holds = false
			m.let_go("l", 0.45)
		await ticked
	m.let_go("r", 0.5)
	m.bow(5.0, 0.5)
	m.look(_in(Vector3(0.0, 1.4, -9.0)))
	await _secs(0.35)
	# She settles: the floor goes from under him, and he runs after his own feet, downhill, into the wall.
	Sfx.play("hull_quake_2", -3.0)
	Sfx.play("hull_settles", -3.0)
	if stage != null:
		stage.shake(13.0, 1.0)
	for h in 3:
		VetCockpitKit.sparks(ship, Vector3(-0.36, 2.5, -8.25), Vector3(0.5 - 0.4 * h, -1, 0.4).normalized(), 26, 2.4, 0.8)
	m.let_go("l", 0.18)
	m.look(Vector3.INF)
	var from := r.position
	var to := _p2(-0.13, -7.28)
	var yaw0 := m.yaw
	var yaw1 := deg_to_rad(196.0)
	m.play("hurt/run", 0.14, 0.0, 1.15)
	m.bow(30.0, 0.22)
	m.turn_bone("spine", Vector3(0, 0, -14), 0.2)
	m.hand("l", _hand_at(Vector3(-0.670, 2.12, -7.62), Vector3(0, 0.75, -0.65), Vector3(-1, 0, 0), Vector3(0.15, -1.0, -0.3), 0.10), 0.52, Vector3(0.10, 0.10, 0))
	m.hand("r", func() -> Array:
		var g := r.global_basis.orthonormalized()
		return [r.position + g * Vector3(-0.52, 1.32, 0.30), (g * Vector3(-0.75, 0.25, 0.6)).normalized(), Vector3.DOWN, Vector3(-0.3, -0.8, -0.5), 0.15], 0.28)
	var steps := [0.12, 0.34, 0.52]
	m.body.walking = true
	await _during(0.62, func(u: float) -> void:
		var k := u * u * (1.7 - 0.7 * u)
		var p := Vector2(from.x, from.z).lerp(to, k) + Vector2(0.13 * sin(PI * u), 0)
		m.yaw = lerp_angle(yaw0, yaw1, smoothstep(0.0, 0.8, u))
		r.position = Vector3(p.x, lerpf(r.position.y, floor_y(p), 0.5), p.y)
		r.rotation = Vector3(0, m.yaw, 0)
		m.body.walking = true
		m._last = r.transform
		if not steps.is_empty() and u > float(steps[0]) * 1.5:
			steps.pop_front()
			Sfx.play_at("boots_land_%d" % (1 + randi() % 3), r, -5.0))
	m.body.walking = false
	Sfx.play_at("cover_smash_1", r, -7.0)
	Sfx.play_at("hit_metal_4", r, -8.0)
	m.speed = 0.0
	# It holds. His other hand goes to his knee; he hangs there and breathes.
	m.play("hurt/idle", 0.25)
	m.bow(36.0, 0.16)
	m.turn_bone("spine", Vector3(0, 0, -9), 0.3)
	m.hand("r", func() -> Array:
		var g := r.global_basis.orthonormalized()
		return [r.bone_pos("r_calf") + g * Vector3(-0.01, 0.13, 0.085), (g * Vector3(0.45, -0.75, 0.45)).normalized(), (g * Vector3(0.0, -0.35, -0.9)).normalized(), Vector3(-0.9, 0.1, -0.3), 0.25], 0.45)
	await _secs(0.95)
	# He shakes it out of his head ...
	var shakes := [[13.0, 0.20], [-15.0, 0.22], [11.0, 0.20], [-6.0, 0.18], [0.0, 0.24]]
	m.bow(24.0, 0.7)
	for e in shakes:
		m.turn_bone("head", Vector3(10, e[0], 0), e[1])
		await _secs(e[1])
	# ... pushes himself up, and there you are.
	m.let_go("r", 0.5)
	m.turn_bone("head", Vector3.ZERO, 0.5)
	m.turn_bone("spine", Vector3.ZERO, 0.7)
	m.bow(7.0, 0.8)
	Sfx.play_at("armour_move_2", r, -5.0)
	if stage != null:
		m.look(stage.you.pos + Vector3(0, 1.5, 0))
	await _secs(0.45)
	m.let_go("l", 0.5)
	m.stand = "gest/idle_neutral"
	var you := stage.you.pos if stage != null else _in(WAKES)
	m.face_at(you)
	while m.busy():
		await ticked
	# (facing you he has the wall on his right: that hand goes back to it)
	m.hand("r", _hand_at(Vector3(-0.675, 2.22, -7.16), Vector3(0, 0.80, 0.6), Vector3(-1, 0, 0), Vector3(-0.3, -0.95, -0.25), 0.12), 0.6, Vector3(0, 0.05, 0))
	m.play("gest/idle_neutral", 0.5)
	m.bow(5.0, 0.6)
	await _secs(0.35)
	done.emit("stumble")
	_watching = true
	while _watching:
		if stage != null:
			m.look(stage.you.pos + Vector3(0, 1.5, 0))
		await ticked

var _watching := false


## The button, twice for nothing, and then his fist.
func _gets_out() -> void:
	var m := mate
	var r := m.rig
	_watching = false
	m.look(Vector3.INF)
	m.let_go("r", 0.5)
	m.bow(4.0, 0.5)
	await _secs(0.25)
	m.go([_p2(0.02, -7.7), _p2(0.18, -8.3), Vector2((marks.button as Transform3D).origin.x, (marks.button as Transform3D).origin.z)], PI / 2.0)
	while m.busy() and r.position.z > _in(Vector3(0, 1, -8.0)).z:
		await ticked
	m.look(_in(BUTTON))
	while m.busy():
		await ticked
	m.play("gest/idle_neutral", 0.4)
	var over := _hand_at(BUTTON + Vector3(-0.10, 0.02, 0.0), Vector3(0.35, 0.9, 0.05), Vector3(1, 0, 0), Vector3(0.6, -0.7, -0.3), 0.12)
	var on := _hand_at(BUTTON + Vector3(-0.030, 0, 0), Vector3(0.25, 0.95, 0.05), Vector3(1, 0, 0), Vector3(0.6, -0.7, -0.3), 0.10)
	m.hand("l", over, 0.55, Vector3(-0.04, 0, 0))
	await _secs(0.5)
	for i in 3:
		m.hand("l", on, 0.12 if i > 0 else 0.2)
		await _secs(0.12 if i > 0 else 0.2)
		AttackShuttle.hatch_button(ship, 1.0, 0.15)
		Sfx.play_at("switches_%d" % (1 + i % 3), way, -2.0)
		if i == 0:
			Sfx.play_at("power_down", way, -16.0)
		await _secs(0.10)
		AttackShuttle.hatch_button(ship, 0.0, 0.7)
		m.hand("l", over, 0.16)
		await _secs(0.62 if i == 0 else 0.15)
		if i == 0:
			m.look(_in(Vector3(0, 2.2, -9.6)))
			await _secs(0.45)
			m.look(_in(BUTTON))
	# He looks at it. Then he takes his arm back.
	m.look(_in(BUTTON))
	m.turn_bone("chest", Vector3(-4, -24, 0), 0.42)
	m.hand("l", _hand_at(Vector3(0.30, 2.42, -9.02), Vector3(0.75, 0.65, 0.0), Vector3(0.15, -0.2, 0.95), Vector3(0.9, -0.2, -0.6), 1.0), 0.42)
	await _secs(0.62)
	m.turn_bone("chest", Vector3(10, 22, 0), 0.10)
	m.hand("l", _hand_at(BUTTON + Vector3(-0.045, 0.01, 0), Vector3(0.95, 0.30, 0.0), Vector3(0.25, -0.75, 0.6), Vector3(0.7, -0.6, -0.4), 1.0), 0.10)
	await _secs(0.10)
	Sfx.play_at("hit_metal_1", way, 3.0, 0.0, 0.8)
	Sfx.play_at("hammer_metal_2", way, 0.0, 0.0, 0.8)
	AttackShuttle.hatch_button(ship, 1.0, 1.0)
	VetCockpitKit.sparks(ship, BUTTON + Vector3(-0.02, 0.04, 0), Vector3(-1, 0.2, 0.3).normalized(), 14, 1.6, 0.5)
	if stage != null:
		stage.shake(3.0, 0.25)
	await _secs(0.12)
	m.turn_bone("chest", Vector3.ZERO, 0.6)
	m.let_go("l", 0.6)
	await _secs(0.25)
	# She thinks about it, gives a hand's breadth, sticks, and then falls open. Each of the three has a sound of its
	# own, as long as the move (strategist/sounds/overhaul/wreck_door/door.py): change one, change the other.
	Sfx.play_from("wreck_door_sticks", ship, DOOR, 0.0, 0.0, 1.0, 0.0)
	m.look(_in(Vector3(0, 2.4, -9.8)))
	boxes.remove_at(_shut_box)
	await _during(0.55, func(u: float) -> void: _opens(0.13 * smoothstep(0.0, 1.0, u)))
	await _secs(0.5)
	Sfx.play_from("wreck_door_falls", ship, DOOR, 0.0, 0.0, 1.0, 0.0)
	await _during(1.9, func(u: float) -> void:
		_opens(lerpf(0.13, 1.0, pow(u, 2.1)))
		if u > 0.35 and u < 0.40:
			_dust(1.0))
	Sfx.play_from("wreck_door_lands", ship, DOOR + Vector3(0, -0.6, -1.6), 0.0, 0.0, 1.0, 0.0)
	if stage != null:
		stage.shake(7.0, 0.4)
	_dust(2.0)
	await _during(0.35, func(u: float) -> void: _opens(1.0 - 0.018 * sin(PI * u) * (1.0 - u)))
	m.look(Vector3.INF)
	await _secs(0.5)
	done.emit("hatch")
	m.gait = "sore"
	m.pace = 1.05
	m.look(_in(Vector3(0.1, 2.0, -6.0)))
	await _secs(0.5)
	m.look(Vector3.INF)
	m.go([_p2(0.10, -9.5), _p2(-0.05, -10.8), Vector2(-0.35, -13.6), Vector2(-1.3, -15.4)], deg_to_rad(120.0))


## How far the hatch is open, and what comes in through it.
func _opens(k: float) -> void:
	_hatch(k)
	var l := smoothstep(0.02, 0.9, k)
	_cold.light_energy = 9.0 * l
	_cold_in.light_energy = 1.1 * l
	env.ambient_light_energy = lerpf(0.30, 0.52, l)


## A cloud of it from under the edge, thrown up and drifting in.
func _dust(much: float) -> void:
	for i in int(7 * much):
		var x := rng.randf_range(-0.7, 0.7)
		var p := VetKit.puff(self, _in(Vector3(x, 1.1 + rng.randf() * 0.7, -9.9 - rng.randf() * 1.8)), rng.randf_range(0.7, 1.5), Color(0.62, 0.68, 0.74, 0.20), rng.randf() * 360.0)
		var tp := create_tween()
		var to := p.position + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.2, 0.7), rng.randf_range(0.8, 2.4))
		tp.tween_property(p, "position", to, 4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tp.parallel().tween_property(p, "scale", p.scale * 1.9, 4.0)
		tp.parallel().tween_method(func(a: float): (p.material_override as ShaderMaterial).set_shader_parameter("c", Color(0.62, 0.68, 0.74, a)), 0.20, 0.0, 4.0)
		tp.tween_callback(p.queue_free)
