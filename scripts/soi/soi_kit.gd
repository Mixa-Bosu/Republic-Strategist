class_name SoiKit
extends RefCounted
## Bits that several places of Soi's story have in common.

const RUNG := 0.38               ## metres from one rung to the next: one step of rescue/climb_ladder
const RAIL := 0.27               ## half the ladder's width


const WAY := 0.40                ## half the way through between the rails at the top of one (`floor_`)
const GRAB := 1.02               ## and how high those are over the floor up there
const DEEP := 0.52               ## ... and how far they go in over it


## A ladder up along y from `at`: rails, rungs, what holds it, hoops of a cage
## from three metres up. `at` is the middle of its foot; he stands south of it.
static func ladder(set_: Node3D, at: Vector3, high: float, cage := true, up: Node3D = null, off := 0.5, floor_ := 0.0) -> void:
	## off: how far behind it stands what it is fixed to, above the first three metres
	## floor_: how high the floor is he gets off at. No rungs above that: its rails
	## go apart, on up and in over the floor, and he walks between them (Casper,
	## Dec 28: "When they get off the ladder they clip through it")
	var steel := LiveSet.worn(Color("7c848e"), 1.2, 0.9, 0.5, 0.5, 0.0)
	if floor_ > 0.0:
		high = floor_ + 0.02
		_way_off(set_ if up == null else up, at + Vector3(0, floor_, 0), steel)
	var part := 6.0
	var n := ceili(high / part)
	for q in n:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y0 := q * part
		var y1 := minf(high, y0 + part)
		for s in [-1.0, 1.0]:
			st.append_from(ShipKit.box(Vector3(0.05, y1 - y0, 0.09)), 0, Transform3D(Basis.IDENTITY, Vector3(s * RAIL, (y0 + y1) * 0.5, 0)))
		var i := ceili(y0 / RUNG)
		while i * RUNG < y1:
			st.append_from(rung_mesh(), 0, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, i * RUNG, 0)))
			i += 1
		var y := y0 + 1.2
		while y < y1:
			for s in [-1.0, 1.0]:
				var deep := off if y > 3.0 else 0.4
				st.append_from(ShipKit.box(Vector3(0.05, 0.05, deep)), 0, Transform3D(Basis.IDENTITY, Vector3(s * RAIL, y, -deep * 0.5 - 0.02)))
			y += 2.4
		if cage:
			y = maxf(y0, 3.2)
			while y < y1:
				for k in 9:
					var a := lerpf(-0.5, PI + 0.5, k / 9.0)
					var b := lerpf(-0.5, PI + 0.5, (k + 1) / 9.0)
					var p := Vector3(cos(a) * 0.46, y, 0.42 + sin(a) * 0.46)
					var r := Vector3(cos(b) * 0.46, y, 0.42 + sin(b) * 0.46)
					st.append_from(ShipKit.box(Vector3(0.012, 0.05, p.distance_to(r) + 0.01)), 0, Transform3D(Basis.looking_at(r - p), (p + r) * 0.5))
				y += 1.2
			var c0 := maxf(y0, 3.2)
			if c0 < y1:
				for k in [0.3, 1.0, PI - 1.0, PI - 0.3]:
					st.append_from(ShipKit.box(Vector3(0.04, y1 - c0, 0.012)), 0, Transform3D(Basis(Vector3.UP, PI / 2.0 - k), Vector3(cos(k) * 0.46, (c0 + y1) * 0.5, 0.42 + sin(k) * 0.46)))
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = steel
		m.position = at
		(up if up != null else set_).add_child(m)


## The top of one: `at` is on the floor, in the plane of its rungs.
static func _way_off(on: Node3D, at: Vector3, steel: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var by := [Vector3(s * RAIL, 0.0, 0), Vector3(s * (RAIL + 0.02), 0.10, 0), Vector3(s * (WAY - 0.01), 0.42, 0), Vector3(s * WAY, 0.52, 0), Vector3(s * WAY, GRAB - 0.10, 0),
			Vector3(s * WAY, GRAB - 0.03, -0.03), Vector3(s * WAY, GRAB, -0.10), Vector3(s * WAY, GRAB, 0.10 - DEEP), Vector3(s * WAY, GRAB - 0.03, 0.03 - DEEP), Vector3(s * WAY, GRAB - 0.10, -DEEP), Vector3(s * WAY, 0.0, -DEEP)]
		for i in by.size() - 1:
			var c := CylinderMesh.new()
			c.top_radius = 0.023
			c.bottom_radius = 0.023
			c.height = (by[i] as Vector3).distance_to(by[i + 1]) + 0.02
			c.radial_segments = 10
			c.rings = 1
			st.append_from(c, 0, Transform3D(Basis(Quaternion(Vector3.UP, ((by[i + 1] as Vector3) - by[i]).normalized())), ((by[i] as Vector3) + by[i + 1]) * 0.5))
		st.append_from(ShipKit.box(Vector3(0.10, 0.02, 0.10)), 0, Transform3D(Basis.IDENTITY, Vector3(s * WAY, 0.01, -DEEP)))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = steel
	m.position = at
	on.add_child(m)


## The same against another side of something: yaw turns it about `at`.
static func ladder_side(set_: Node3D, at: Vector3, high: float, yaw: float, off := 0.5, floor_ := 0.0) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	set_.add_child(n)
	ladder(set_, Vector3.ZERO, high, false, n, off, floor_)


static var _rung: Mesh

static func rung_mesh() -> Mesh:
	if _rung == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.019
		c.bottom_radius = 0.019
		c.height = RAIL * 2.0
		c.radial_segments = 8
		c.rings = 1
		_rung = ArrayMesh.new()
		(_rung as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c.get_mesh_arrays())
	return _rung


## One of the charges they were given: a flat brick with two clasps, a wire and
## a light. It sticks with its back (-z of its own) to whatever it is put on:
## its face looks along +z. `lamp` is a child called "Lamp" (blink).
static func charge(size := 1.0) -> Node3D:
	var n := Node3D.new()
	var body := Models.mat(Color("33373c"), 0.55, 0.45)
	var pale := Models.mat(Color("b9b3a4"), 0.7, 0.1)
	var dark := Models.mat(Color("17191c"), 0.6, 0.4)
	for e in [[Vector3(0.22, 0.14, 0.05), Vector3(0, 0, 0.025), body], [Vector3(0.2, 0.045, 0.012), Vector3(0, 0.036, 0.054), pale], [Vector3(0.2, 0.045, 0.012), Vector3(0, -0.036, 0.054), pale],
			[Vector3(0.022, 0.15, 0.062), Vector3(-0.07, 0, 0.032), dark], [Vector3(0.022, 0.15, 0.062), Vector3(0.07, 0, 0.032), dark], [Vector3(0.07, 0.05, 0.024), Vector3(0, 0, 0.066), dark]]:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(e[0] * size)
		m.position = (e[1] as Vector3) * size
		m.material_override = e[2]
		n.add_child(m)
	var lamp := MeshInstance3D.new()
	lamp.name = "Lamp"
	var b := SphereMesh.new()
	b.radius = 0.009 * size
	b.height = 0.018 * size
	b.radial_segments = 10
	b.rings = 5
	lamp.mesh = b
	lamp.position = Vector3(0.02, 0.012, 0.08) * size
	lamp.material_override = Models.glow(Color("ff3a24"), 3.0)
	n.add_child(lamp)
	return n


static var _bolt: Mesh

## A bolt from a to b (metres a second), and it is gone.
static func bolt(where: Node3D, a: Vector3, b: Vector3, col: Color, fast := 62.0) -> void:
	if _bolt == null:
		var c := CapsuleMesh.new()
		c.radius = 0.028
		c.height = 0.85
		c.radial_segments = 8
		c.rings = 2
		_bolt = c
	var m := MeshInstance3D.new()
	m.mesh = _bolt
	m.material_override = Models.glow(col, 5.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	where.add_child(m)
	var way := (b - a).normalized()
	m.position = a
	m.basis = Basis(Quaternion(Vector3.UP, way))
	var tw := m.create_tween()
	tw.tween_property(m, "position", b, a.distance_to(b) / fast)
	tw.tween_callback(m.queue_free)


## The foot of their tower with the ladder on it, as it stands in the fortress
## (soi_fort.gd _tower): for the fight in front of it. yaw: which way the
## ladder looks (0 = towards +z).
static func tower_foot(where: Node3D, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	where.add_child(n)
	var trim := CompoundKit.mat(SoiLand.WORLD, "trim")
	var wall := CompoundKit.mat(SoiLand.WORLD, "wall")
	var k := CompoundKit.Kit.new()
	k.level(0.0, 3.0)
	k.post(Vector3.ZERO, [[2.6, 2.3, -0.3, trim, 0.6, 0.0], [2.6, 2.3, 0.5, wall, 0.2, 0.0], [2.2, 2.0, 1.3, wall, 0.0, 0.0], [2.1, 1.9, 2.8, trim, 0.6, 0.0], [2.3, 2.1, 2.95, trim, 1.0, 0.0], [2.3, 2.1, 3.3, trim, 0.0, 0.0]], 0.45)
	k.commit(n)
	var t := EnvProps.prop("pylon", "Tower")
	if t != null:
		t.position = Vector3(0, 3.0, 0)
		EnvProps.fit_width(t, 3.8)
		t.scale.y *= 1.5
		n.add_child(t)
	ladder(null, Vector3(0, 0.1, 2.36), 15.0, true, n, 1.1)
	var red := Models.glow(Color("ff3a24"), 2.0)
	for y in [6.0, 12.0]:
		var l := MeshInstance3D.new()
		l.mesh = ShipKit.box(Vector3.ONE * 0.2)
		l.material_override = red
		l.position = Vector3(1.8, y, 1.6)
		n.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb480")
	lamp.light_energy = 2.4
	lamp.omni_range = 8.5
	lamp.position = Vector3(0.0, 4.4, 4.0)
	n.add_child(lamp)
	return n


static var _hat: Node3D

## One of Piton's men who aren't there: a helmet on a pole behind the
## barricade, a tarpaulin round its shoulders and a length of pipe for a rifle.
## Its face looks along +z.
static func dummy(where: Node3D, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	where.add_child(n)
	var high := rng.randf_range(1.42, 1.62)
	var wood := Models.mat(Color("57493a"), 0.0, 0.85)
	var pipe := Models.mat(Color("3b4046"), 0.7, 0.5)
	var cloth := Models.mat([Color("6d7480"), Color("7d776a"), Color("5c636b")][rng.randi() % 3], 0.0, 0.95)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stick(n, Vector3(0, -0.1, 0), Vector3(0, high, 0), 0.028, wood)
	_stick(n, Vector3(-0.24, high - 0.2, 0.0), Vector3(0.24, high - 0.17, 0.01), 0.022, wood)
	# The tarpaulin: hung over the crosspiece, wider at the hem, in folds.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 22
	var down := 6
	var phase := rng.randf() * TAU
	for j in down + 1:
		var f := j / float(down)
		for i in around + 1:
			var a := TAU * i / float(around)
			var fold := 1.0 + 0.11 * f * sin(a * 5.0 + phase) + 0.05 * f * sin(a * 9.0 + phase * 2.0)
			var wide := lerpf(0.1, 0.27, smoothstep(0.0, 0.28, f)) * lerpf(1.0, 1.18, f) * fold
			var deep := lerpf(0.09, 0.15, smoothstep(0.0, 0.3, f)) * lerpf(1.0, 1.35, f) * fold
			var y := high - 0.06 - f * 0.78 - 0.1 * absf(cos(a)) * smoothstep(0.0, 0.3, f) - 0.05 * f * sin(a * 3.0 + phase)
			st.set_uv(Vector2(i / float(around), f))
			st.add_vertex(Vector3(cos(a) * wide, y, sin(a) * deep))
	for j in down:
		for i in around:
			var q := j * (around + 1) + i
			for v in [q, q + 1, q + around + 1, q + 1, q + around + 2, q + around + 1]:
				st.add_index(v)
	st.generate_normals()
	var tarp := MeshInstance3D.new()
	tarp.mesh = st.commit()
	tarp.material_override = cloth
	n.add_child(tarp)
	# The pipe rests across the barricade.
	var up := high - 0.32
	_stick(n, Vector3(0.12, up - 0.06, -0.12), Vector3(0.06, up + 0.02, 0.78), 0.022, pipe)
	if _hat == null or not is_instance_valid(_hat):
		var rig := TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for({"name": "CT-4967", "rank": "private", "role": "", "uid": 4967, "body": {"armour": "496", "back": "none"}}), false)
		where.add_child(rig)
		_hat = rig.take_off("helmet")
		rig.hide()
		rig.queue_free()
	if _hat != null:
		var hat := _hat.duplicate() as Node3D
		hat.position = Vector3(0, high - 0.1, 0.0)
		hat.rotation = Vector3(rng.randf_range(-0.05, 0.22), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.12, 0.12))
		n.add_child(hat)
	return n


## Eight of 2 Platoon, on Umbara (SoiDiscs): a low bank of black earth with their
## rifles stood in it, muzzle down, the way Piton left them, a helmet on each.
## Some have come down since.
static func fallen(where: Node3D, rng: RandomNumberGenerator) -> void:
	var earth := LiveSet.worn(Color("211e27"), 2.2, 0.9, 0.95, 0.0, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 28
	var rings := 7
	var phase := rng.randf() * TAU
	var high := func(f: float, a: float) -> float:
		return 0.44 * pow(maxf(0.0, 1.0 - f * f), 1.7) * (1.0 + f * (0.2 * sin(a * 3.0 + phase) + 0.1 * sin(a * 7.0 - phase))) - 0.04
	for j in rings + 1:
		var f := j / float(rings)
		for i in around + 1:
			var a := TAU * i / float(around)
			var wide := 1.0 + 0.09 * sin(a * 2.0 + phase) + 0.05 * sin(a * 5.0)
			st.set_uv(Vector2(cos(a), sin(a)) * f)
			st.add_vertex(Vector3(cos(a) * 1.75 * f * wide, high.call(f, a), sin(a) * 1.35 * f * wide))
	for j in rings:
		for i in around:
			var q := j * (around + 1) + i
			for v in [q, q + around + 1, q + 1, q + 1, q + around + 1, q + around + 2]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var bank := MeshInstance3D.new()
	bank.mesh = st.commit()
	bank.material_override = earth
	where.add_child(bank)
	if _plain == null or not is_instance_valid(_plain):
		var rig := TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for({"name": "CT-2120", "rank": "private", "role": "", "uid": 2120, "reg": "unassigned", "unassigned": true}), false)
		where.add_child(rig)
		_plain = rig.take_off("helmet")
		rig.hide()
		rig.queue_free()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0 + rng.randf_range(-0.16, 0.16)
		var f := 0.62 if i % 2 == 0 else 0.42
		var at := Vector3(cos(a) * 1.75 * f, 0.0, sin(a) * 1.35 * f)
		at.y = high.call(f, a)
		var gun := RoomDressing.weapon("dc15a")
		if gun == null:
			continue
		var box := Models.bounds(gun, Transform3D.IDENTITY)
		var long := box.size.z
		var one := Node3D.new()
		where.add_child(one)
		one.add_child(gun)
		var down := i == 2 or i == 5
		if down:
			# (On its side, its helmet beside it.)
			one.position = at + Vector3(0, 0.06, 0)
			one.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, PI * 0.5)
			gun.position = -box.get_center()
		else:
			# Barrel down: +z is the muzzle.
			gun.basis = Basis(Vector3.RIGHT, PI * 0.5)
			gun.position = Vector3(-box.get_center().x, box.end.z - 0.26, 0.0)
			one.position = at
			one.rotation = Vector3(rng.randf_range(-0.13, 0.13), rng.randf() * TAU, rng.randf_range(-0.13, 0.13))
		if _plain != null:
			var hat := _plain.duplicate() as Node3D
			if down:
				where.add_child(hat)
				var side := Vector3(cos(a + 0.35), 0, sin(a + 0.35)) * 0.42
				hat.position = at + side + Vector3(0, -0.02, 0)
				hat.rotation = Vector3(rng.randf_range(-0.5, -0.2), rng.randf() * TAU, rng.randf_range(0.9, 1.3))
			else:
				one.add_child(hat)
				hat.position = Vector3(0, long - 0.36, 0)
				hat.rotation = Vector3(rng.randf_range(0.05, 0.3), rng.randf() * TAU, rng.randf_range(-0.1, 0.1))


static var _plain: Node3D


## Thirty-two identity discs in a flat steel case with its lid off, four rows of
## eight, as it stands on a table in the mess (home.txt). Its zero is the floor.
static func discs(top := 0.755) -> Node3D:
	var n := Node3D.new()
	n.name = "Discs"
	const W := 0.43
	const D := 0.235
	const H := 0.034
	var steel := LiveSet.worn(Color("5d646c"), 0.5, 0.75, 0.5, 0.7, 0.0)
	var felt := Models.mat(Color("23262c"), 0.0, 1.0)
	var add := func(size: Vector3, at: Vector3, mat: Material) -> void:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(size)
		m.material_override = mat
		m.position = at + Vector3(0, top, 0)
		n.add_child(m)
	add.call(Vector3(W, 0.008, D), Vector3(0, 0.004, 0), steel)
	add.call(Vector3(W - 0.02, 0.006, D - 0.02), Vector3(0, 0.010, 0), felt)
	for k in [-1.0, 1.0]:
		add.call(Vector3(W, H, 0.008), Vector3(0, H / 2.0, k * (D / 2.0 - 0.004)), steel)
		add.call(Vector3(0.008, H, D), Vector3(k * (W / 2.0 - 0.004), H / 2.0, 0), steel)
	var one := CylinderMesh.new()
	one.top_radius = 0.0195
	one.bottom_radius = 0.0205
	one.height = 0.005
	one.radial_segments = 20
	one.rings = 1
	var mid := CylinderMesh.new()
	mid.top_radius = 0.0085
	mid.bottom_radius = 0.0085
	mid.height = 0.0012
	mid.radial_segments = 14
	mid.rings = 1
	for e in [[one, Models.mat(Color("c9ced4"), 0.85, 0.34), 0.0155], [mid, Models.mat(Color("3d4249"), 0.6, 0.5), 0.0186]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e[0]
		mm.instance_count = 32
		for i in 32:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i % 8 - 3.5) * 0.0495, top + float(e[2]), (int(i / 8.0) - 1.5) * 0.0515)))
		var it := MultiMeshInstance3D.new()
		it.multimesh = mm
		it.material_override = e[1]
		n.add_child(it)
	return n



## A small field lamp, left burning: what the three leave where they've been.
static func lantern(where: Node3D, at: Vector3, col: Color) -> Node3D:
	var n := Node3D.new()
	where.add_child(n)
	n.position = at
	var steel := Models.mat(Color("4a4e55"), 0.6, 0.5)
	for e in [[0.075, 0.085, 0.05, 0.025], [0.05, 0.075, 0.05, 0.215]]:
		var c := CylinderMesh.new()
		c.top_radius = e[0]
		c.bottom_radius = e[1]
		c.height = e[2]
		c.radial_segments = 14
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = e[3]
		m.material_override = steel
		n.add_child(m)
	var glass := MeshInstance3D.new()
	var g := CylinderMesh.new()
	g.top_radius = 0.052
	g.bottom_radius = 0.052
	g.height = 0.14
	g.radial_segments = 14
	glass.mesh = g
	glass.position.y = 0.12
	glass.material_override = Models.glow(col, 5.0)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(glass)
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 5.5
	l.light_energy = 0.0
	l.position.y = 0.5
	n.add_child(l)
	if n.is_inside_tree():
		n.create_tween().tween_property(l, "light_energy", 2.4, 1.2)
	else:
		l.light_energy = 2.4
	return n


static func _stick(up: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.1
	c.height = a.distance_to(b)
	c.radial_segments = 7
	c.rings = 1
	var i := MeshInstance3D.new()
	i.mesh = c
	i.material_override = m
	i.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	up.add_child(i)


# ---------------------------------------------------------------- droids that are only there to look at

static var _asleep: Mesh

## A B1 that is switched off, as one mesh with less in it the further off it
## is: on its feet, arms down, its head on its chest. Many can hang about.
static func sleeper(where: Node, paint := "snow") -> Mesh:
	if _asleep != null:
		return _asleep
	var rig := DroidRig.create(false, false, false, "b1", paint)
	where.add_child(rig)
	if rig._sk == null:
		rig.queue_free()
		return null
	rig.set_process(false)
	var sk := rig._sk
	rig._player.stop()
	sk.reset_bone_poses()
	var to := (rig.global_transform.affine_inverse() * sk.global_transform)
	var back := to.affine_inverse()
	for s in ["R", "L"]:
		var k := -1.0 if s == "R" else 1.0
		BodyLayer.arm_to(sk, sk.find_bone("ValveBiped.Bip01_%s_UpperArm" % s), sk.find_bone("ValveBiped.Bip01_%s_Forearm" % s), sk.find_bone("ValveBiped.Bip01_%s_Hand" % s), back * Vector3(0.27 * k, 0.78, 0.05), false)
	# Its head sinks: about the axis across it.
	var x := (back.basis * Vector3.RIGHT).normalized()
	for e in [["Neck1", 0.5], ["Head1", 0.55]]:
		var i := sk.find_bone("ValveBiped.Bip01_" + String(e[0]))
		if i != -1:
			BodyLayer._turn(sk, i, Quaternion(x, e[1]))
	_asleep = frozen(rig, false)
	rig.queue_free()
	return _asleep


## A rig as it stands now, as a plain mesh (in the rig's own space).
static func frozen(rig: DroidRig, gun := true) -> Mesh:
	var sk := rig._sk
	var out := ImporterMesh.new()
	var up := rig.global_transform.affine_inverse()
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null or mi.skin == null and not gun:
			continue
		var binds: Array[Transform3D] = []
		if mi.skin != null:
			for b in mi.skin.get_bind_count():
				var called := String(mi.skin.get_bind_name(b))
				var bone := sk.find_bone(called) if called != "" else mi.skin.get_bind_bone(b)
				binds.append(up * sk.global_transform * (sk.get_bone_global_pose(bone) if bone != -1 else Transform3D.IDENTITY) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			if mi.skin == null:
				var x := up * mi.global_transform
				for v in vs.size():
					vs[v] = x * vs[v]
					ns[v] = (x.basis * ns[v]).normalized()
			else:
				var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var per := bs.size() / vs.size()
				for v in vs.size():
					# (stiff: a droid's plates each hang on one bone)
					var top := 0.0
					var x := binds[0]
					for k in per:
						if ws[v * per + k] > top:
							top = ws[v * per + k]
							x = binds[bs[v * per + k]]
					vs[v] = x * vs[v]
					ns[v] = (x.basis * ns[v]).normalized()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_NORMAL] = ns
			arr[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
			arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
			out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mi.get_active_material(s))
	out.generate_lods(25.0, 60.0, [])
	return out.get_mesh()
