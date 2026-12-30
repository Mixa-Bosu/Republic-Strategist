class_name RunCrash
extends Node3D
## One of ours, shot down between the trenches: she came in from the east, tore
## a furrow, lost half a wing in it and stopped with her nose in the mud. What
## she broke into is assets/env/field/crash_laat.glb (tools/crash_laat.py), her
## paint is the wreck's on the ridge.
##
## Everything here is in the ship's own space unless it says so: -z ahead, +x
## the side one gets in by.

const YAW := 64.0
const DOWN := -5.5               ## degrees, her nose
const ROLL := 2.0
const TURNS_AT := 0.6            ## z: the middle of that
const SINKS := -0.36
const TAIL := 26.0               ## metres of furrow behind her
const SEAT := Vector3(2.135, 1.206, -3.86)      ## the floor under the pilot, in the second seat
const HATCH := Vector3(3.3, 0.9, -4.3)         ## where one stands to look in at him
const PAINT := Color("6d6862")

var land: RunLand
var hull: Node3D                 ## the body, for what stands in it
var pilot: TrooperRig
var trooper: TrooperRig
var burn: Array = []             ## as LiveSet.fire() gives them
var place_ := Vector2.ZERO       ## in the world
var _red: OmniLight3D
var _mats := {}
var _t := 0.0


## Which way she came from, on the ground.
static func back() -> Vector2:
	var b := Basis(Vector3.UP, deg_to_rad(YAW)) * Vector3.BACK
	return Vector2(b.x, b.z).normalized()


## The furrow, for the ground: hole.call(at, wide, deep, dry).
static func furrow(at: Vector2, hole: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var b := back()
	var d := 7.5
	while d < TAIL:
		var k := (d - 7.5) / (TAIL - 7.5)
		hole.call(at + b * d + b.orthogonal() * (0.5 * sin(d * 0.35) + r.randf_range(-0.2, 0.2)), lerpf(2.5, 1.5, k) * r.randf_range(0.92, 1.08), lerpf(0.85, 0.30, k * k) * r.randf_range(0.9, 1.1), 0.9)
		d += 1.5


func _init(on: RunLand, at: Vector2) -> void:
	land = on
	place_ = at
	land.add_child(self)
	var turn := Basis(Vector3.UP, deg_to_rad(YAW)) * Basis(Vector3.BACK, deg_to_rad(ROLL)) * Basis(Vector3.RIGHT, deg_to_rad(DOWN))
	transform = Transform3D(turn, land.lies(at, SINKS) - turn * Vector3(0, 0, TURNS_AT) + Vector3(back().x, 0, back().y) * TURNS_AT)
	_paint()
	hull = _piece("Hull", Transform3D.IDENTITY)
	_inside()
	_round_her()
	_lost()
	_men()
	_burning()
	_solid()


func _paint() -> void:
	var was := FieldProps.model("wreck_laat", "LaatHull", PAINT)
	for mi: MeshInstance3D in was.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var from := mi.get_active_material(s) as BaseMaterial3D
			var called := mi.mesh.surface_get_material(s).resource_name
			if from == null or called == "":
				continue
			var m := from.duplicate() as BaseMaterial3D
			m.vertex_color_use_as_albedo = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.metallic *= 0.4
			m.roughness = maxf(m.roughness, 0.72)
			_mats[called] = m
	was.free()
	_mats["Rib"] = LiveSet.worn(Color("2c2a28"), 0.3, 1.0, 0.8, 0.1, 0.0)


## A piece of her. at: its middle, in the ship's space (the hull: where the file has it).
func _piece(called: String, at: Transform3D, up: Node3D = null) -> Node3D:
	var n := EnvProps.scene_part("field/crash_laat.glb", called)
	(self if up == null else up).add_child(n)
	n.transform = at
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m: Material = _mats.get(mi.mesh.surface_get_material(s).resource_name)
			if m != null:
				mi.set_surface_override_material(s, m)
	return n


## On the ground, wherever the ship is: x and z in the world.
func _on_ground(called: String, at: Vector2, up: float, turn: Basis) -> Node3D:
	return _piece(called, Transform3D(turn, land.lies(at, up)), land)


func world2(p: Vector3) -> Vector2:
	var q := transform * p
	return Vector2(q.x, q.z)


# ================================================================ in her

func _inside() -> void:
	var rubber := LiveSet.worn(Color("151412"), 0.2, 0.7, 0.9, 0.0, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	# cables out of the stub of her wing, and down from the roof of the cabin
	for i in 6:
		var a := Vector3(-1.55 - r.randf() * 0.3, 3.22 + r.randf_range(-0.06, 0.06), -0.7 + i * 0.45)
		var l := r.randf_range(0.5, 1.5)
		var pts := []
		for k in 9:
			var t := k / 8.0
			pts.append(a + Vector3(-0.55 * sin(t * 1.9) * l * 0.6, -l * t * t, 0.10 * sin(t * 5.0 + i)))
		land.cable(pts, r.randf_range(0.009, 0.019), rubber, self)
	for i in 7:
		var a := Vector3(r.randf_range(0.7, 3.0), 2.62, r.randf_range(-2.4, 1.6))
		var l := r.randf_range(0.35, 1.1)
		var pts := []
		for k in 9:
			var t := k / 8.0
			pts.append(a + Vector3(0.16 * sin(t * 3.0 + i), -l * t, 0.12 * sin(t * 4.0 + i * 2.0)))
		land.cable(pts, r.randf_range(0.007, 0.014), rubber, self)
	# what was in her when she came down
	var floor_ := -SINKS / cos(deg_to_rad(DOWN))
	for e: Array in [["field/half_supply_cases.glb", Vector3(1.1, floor_ - 0.10, 1.75), Vector3(8, 30, -10), 0.62], ["field/half_ammo_crates.glb", Vector3(2.7, floor_ - 0.12, 1.2), Vector3(-6, 74, 14), 0.55]]:
		var n := EnvProps.piece(e[0], 0)
		if n != null:
			add_child(n)
			n.transform = Transform3D(Basis.from_euler((e[2] as Vector3) * PI / 180.0).scaled(Vector3.ONE * float(e[3])), e[1])
			EnvProps.tint(n, Color("4c4a42"))
			RunDress.dim(n, 0.5)


# ================================================================ round her

## The earth she pushed up before her and along her sides.
func _round_her() -> void:
	var nose := world2(Vector3(2.15, 0, -5.9))
	var ahead := -back()
	var side := ahead.orthogonal()
	var lump := FastNoiseLite.new()
	lump.seed = 4
	lump.frequency = 0.55
	var fine := FastNoiseLite.new()
	fine.seed = 8
	fine.frequency = 1.9
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	for i in 66:
		xs.append(nose.x - 6.6 + i * 0.2)
		zs.append(nose.y - 6.6 + i * 0.2)
	var high := func(x: float, z: float) -> float:
		var p := Vector2(x, z) - nose
		var u := p.dot(ahead)
		var v := p.dot(side)
		# a heap before her, and two arms of it back along her cheeks
		var front := 1.30 * exp(-pow((u - 0.55) / 1.05, 2.0)) * exp(-pow(v / 1.75, 2.0))
		var arm := 0.0
		if u < 0.9:
			arm = 0.85 * exp(-pow((absf(v) - 1.45) / 0.62, 2.0)) * smoothstep(-2.9, -0.4, u)
		var h := maxf(front, arm)
		h *= 1.0 + 0.45 * lump.get_noise_2d(x, z)
		h += 0.10 * fine.get_noise_2d(x, z) * smoothstep(0.03, 0.4, h)
		return land.top(x, z) + h - 0.05 if h > 0.035 else NAN
	var heap := RunDugout.earth(land, xs, zs, high, 0.12)
	heap.material_override = land.ground_mat
	heap.set_meta("ground", true)
	land.add_child(heap)
	# clods of it, thrown further
	var r := RandomNumberGenerator.new()
	r.seed = 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 130:
		var far := r.randf_range(0.6, 4.6)
		var p := nose + ahead * (0.6 + far * r.randf_range(-0.2, 1.0)) + side * r.randf_range(-1.0, 1.0) * (1.2 + far * 0.7)
		var s := lerpf(0.26, 0.05, sqrt(r.randf())) * lerpf(1.2, 0.6, far / 4.6)
		_clod(st, Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, 0)).scaled(Vector3(s, s * 0.7, s * 1.2)), land.lies(p, s * 0.10)), r)
	st.generate_normals()
	var clods := MeshInstance3D.new()
	clods.mesh = st.commit()
	clods.material_override = LiveSet.worn(Color("0f0b08"), 0.25, 1.0, 1.0, 0.0, 0.0)
	land.add_child(clods)


## A lump of earth, no two alike: eight corners, each pushed in or out.
static func _clod(st: SurfaceTool, at: Transform3D, r: RandomNumberGenerator) -> void:
	var c := []
	for i in 14:
		var v: Vector3 = Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * 0.34 if i < 8 else [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD][i - 8] * 0.52
		c.append(at * (v * r.randf_range(0.72, 1.22)))
	for f: Array in [[8, 1, 3, 7, 5], [9, 0, 4, 6, 2], [10, 2, 6, 7, 3], [11, 0, 1, 5, 4], [12, 4, 5, 7, 6], [13, 0, 2, 3, 1]]:
		for k in 4:
			for v: Vector3 in [c[f[0]], c[f[1 + (k + 1) % 4]], c[f[1 + k]]]:
				st.add_vertex(v)


## What came off her on the way.
func _lost() -> void:
	var b := back()
	var o := place_
	# half a wing, on its edge in the mud
	var wing := o + Vector2(14.6, -0.6)
	_on_ground("Wing", wing, 1.05, Basis(Vector3.UP, deg_to_rad(28.0)) * Basis(Vector3.BACK, deg_to_rad(68.0)) * Basis(Vector3.RIGHT, deg_to_rad(-9.0)))
	land.solids.add(land.lies(wing, 1.0), Vector3(0.7, 2.4, 3.6), 28.0, "hull")
	# an engine
	var engine := o + Vector2(10.2, -1.6)
	_on_ground("Barrel", engine, 0.12, Basis(Vector3.UP, deg_to_rad(112.0)) * Basis(Vector3.RIGHT, deg_to_rad(-6.0)) * Basis(Vector3.BACK, deg_to_rad(35.0)))
	land.solids.add(land.lies(engine, 0.3), Vector3(0.9, 0.9, 4.6), 112.0, "hull")
	# the gun ball, rolled on ahead
	var ball := o + Vector2(-10.6, -1.4)
	_on_ground("Ball", ball, 0.42, Basis(Vector3.UP, deg_to_rad(150.0)) * Basis(Vector3.BACK, deg_to_rad(-48.0)))
	land.solids.add(land.lies(ball, 0.6), Vector3(1.4, 1.4, 1.4), 20.0, "hull")
	# plates off her skin
	var r := RandomNumberGenerator.new()
	r.seed = 22
	var i := 0
	for p: Vector2 in [Vector2(5.2, -6.6), Vector2(-1.4, -7.0), Vector2(10.6, 1.2), Vector2(17.8, 4.2), Vector2(3.4, -4.9), Vector2(21.5, 8.0), Vector2(-6.8, -5.8), Vector2(12.2, -5.4), Vector2(7.4, 6.4), Vector2(1.6, -9.4)]:
		var tip := r.randf_range(-0.35, 0.35) if i % 4 != 2 else 1.0
		_on_ground("Scrap%d" % (i % 6), o + p, 0.10 if i % 4 != 2 else 0.35, Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3.ONE * r.randf_range(0.7, 1.15)))
		i += 1
	# and what was in her
	for e: Array in [[Vector2(8.0, -4.6), 24.0, "field/half_supply_cases.glb", 0.55, -14.0], [Vector2(12.4, 1.8), 130.0, "field/half_ammo_crates.glb", 0.5, 22.0]]:
		var n := EnvProps.piece(e[2], 0)
		if n != null:
			land.add_child(n)
			n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(e[1])) * Basis(Vector3.BACK, deg_to_rad(e[4])) * Basis.from_scale(Vector3.ONE * float(e[3])), land.lies(o + (e[0] as Vector2), -0.08))
			EnvProps.tint(n, Color("4c4a42"))
			RunDress.dim(n, 0.5)


# ================================================================ her men

func _men() -> void:
	pilot = RunDead.put(self, 28, "pilot", Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, deg_to_rad(15.0)), SEAT), 0.10)
	TrooperMud.level_to(pilot, Vector4(0.2, 0.3, 0.9, 0.6))
	RunDress.dim(pilot, 0.22)
	for m: MeshInstance3D in pilot.find_children("*", "MeshInstance3D", true, false):
		for i in m.get_surface_override_material_count():
			var skin := m.get_surface_override_material(i) as BaseMaterial3D
			if skin != null:
				skin.albedo_color = Color(0.56, 0.55, 0.54)
	var o := place_
	trooper = RunDead.put(land, 26, "hand", Transform3D(Basis(Vector3.UP, 2.4), land.lies(o + Vector2(4.4, -5.6), -0.02)), 1.7)
	# (he was thrown the length of her: it is all over him)
	TrooperMud.level_to(trooper, Vector4(2.05, 1.0, 1.0, 0.9))
	# one lamp of the pilot's board still blinks
	_red = OmniLight3D.new()
	add_child(_red)
	_red.position = Vector3(2.44, 2.36, -4.74)
	_red.light_color = Color("ff3a26")
	_red.omni_range = 1.3
	_red.omni_attenuation = 0.7
	_red.light_specular = 0.2


# ================================================================ fire

func _burning() -> void:
	# her back, and what ran out of her
	burn.append(land.fire(transform * Vector3(2.35, 4.15, 1.9), 1.7, 11.0, 3.6))
	burn.append(land.fire(land.lies(world2(Vector3(-1.9, 0, 0.6)), 0.10), 1.2, 6.0, 2.4))
	burn.append(land.fire(land.lies(world2(Vector3(4.6, 0, 6.6)), 0.10), 1.0, 5.0, 2.0))
	land.plume(transform * Vector3(2.2, 4.6, 1.9), 24.0, 1.8, Color(0.05, 0.045, 0.045), 40, 0.8)
	var in_her := OmniLight3D.new()
	add_child(in_her)
	in_her.position = Vector3(1.8, 1.9, 0.9)
	in_her.light_color = Color("ff8c3e")
	in_her.light_energy = 1.5
	in_her.omni_range = 5.0
	in_her.light_specular = 0.0
	burn.append({"light": in_her, "power": 1.5})
	# two of her cables still have power in them
	land.sparks(transform * Vector3(1.4, 1.85, -1.5), Vector3.DOWN, 5.5)
	land.sparks(transform * Vector3(-2.3, 2.3, 0.7), Vector3.DOWN, 7.5)


func tick(dt: float) -> void:
	_t += dt
	_red.light_energy = 2.0 * (1.0 if fmod(_t, 1.6) < 1.0 else 0.25) * (0.0 if fmod(_t * 0.37, 1.0) < 0.05 else 1.0)


## What one runs into: her nose, and the back half of her with the doors before it.
func _solid() -> void:
	for b: Array in [[Vector3(1.85, 1.3, -4.6), Vector3(2.1, 3.0, 3.4), 0.0], [Vector3(0.27, 1.5, 0.95), Vector3(0.24, 3.0, 2.1), 9.0], [Vector3(3.32, 1.5, 1.5), Vector3(0.24, 3.0, 3.6), -7.0], [Vector3(1.8, 1.5, 2.65), Vector3(3.6, 3.0, 0.26), -20.0],
			[Vector3(1.8, 2.85, 0.0), Vector3(3.2, 0.25, 7.0), 0.0]]:
		land.solids.add(transform * (b[0] as Vector3), b[1], YAW + float(b[2]), "hull")
	var tip := world2(Vector3(2.15, 0, -6.5))
	land.solids.add(land.lies(tip, 0.4), Vector3(3.2, 1.2, 1.5), YAW, "earth")
