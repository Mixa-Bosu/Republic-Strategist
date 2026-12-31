class_name RidgeMedicKit
extends RefCounted
## The things in the trench while Fives-Two lies there (RidgeMedic): the line to
## command on its post, a crate, the sheet of paper the sergeant writes on, and
## the box with the last two detonators. `p` is the place they stand in.

const SHEET := Vector2(0.150, 0.205)      ## the paper, open
const FOLDED := Vector2(0.075, 0.1025)    ## ... and in four
const PAPER := Color("cfc8b4")
const LINES := 11                         ## how many he writes


## The handset on the post by the set, with the wire that goes back to command.
## Nobody has been on the other end of it since last night.
class Line extends RidgeTrenchDress.Phone:
	const HIGH := 1.30           ## metres over the floor

	func on_post(p: LivePlace, at: Vector3, way: Vector3) -> void:
		node = RidgeKit.handset(p, self).node
		var steel := LiveSet.worn(Color("7c7f80"), 0.5, 0.7, 0.45, 0.6, 0.0, true)
		var wood := LiveSet.worn(Color("5d4c3a"), 0.6, 1.0, 0.95, 0.0, 0.0)
		var black := LiveSet.worn(Color("191a1c"), 0.45, 0.7, 0.42, 0.1, 0.0, true)
		var x := Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at)
		var b := Node3D.new()
		b.transform = x
		add_child(b)
		# A board nailed to the post, two hooks, and the little box its cord goes into.
		p.box(Vector3(0.135, 0.40, 0.022), Vector3(0, -0.02, 0.060), wood, b, Vector3(0, 0, 1.5))
		for s: float in [-1.0, 1.0]:
			p.rod(Vector3(s * 0.052, 0.165, 0.070), Vector3(s * 0.052, 0.165, 0.0735), 0.007, steel, b)
			p.rod(Vector3(s * 0.052, -0.200, 0.070), Vector3(s * 0.052, -0.200, 0.0735), 0.007, steel, b)
			p.cable([Vector3(s * 0.020, 0.052, 0.070), Vector3(s * 0.020, 0.046, 0.098), Vector3(s * 0.020, 0.056, 0.121), Vector3(s * 0.020, 0.074, 0.124)], 0.0042, steel, b)
		p.box(Vector3(0.082, 0.060, 0.040), Vector3(0.0, -0.165, 0.086), LiveSet.worn(RidgeKit.GREEN, 0.9, 0.75, 0.62, 0.15, 0.0, true), b)
		for s: float in [-1.0, 1.0]:
			p.rod(Vector3(s * 0.020, -0.165, 0.104), Vector3(s * 0.020, -0.165, 0.116), 0.006, steel, b)
		# (its wire: up the post and over the back of the trench)
		var up := at + Vector3(0.0, 1.98 - HIGH, 0.0)
		p.cable([x * Vector3(0.030, -0.137, 0.080), x * Vector3(0.062, -0.05, 0.074), x * Vector3(0.060, 0.20, 0.062), x * Vector3(0.050, 0.55, 0.060), up + way * 0.055], 0.0052, black, self)
		cradle = x * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.112))
		beside = cradle
		_plug = x * Vector3(-0.025, -0.197, 0.090)
		rest = cradle
		node.transform = rest
		_mat = black
		_cord = MeshInstance3D.new()
		_cord.mesh = _im
		_cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cord)
		_shape(1.0)


## A peg in a wall: a bit of a branch, whittled. +z out of the wall.
static func peg(p: LivePlace, at: Transform3D) -> void:
	var wood := LiveSet.worn(Color("6a5643"), 0.6, 1.0, 0.9, 0.0, 0.0)
	var n := Node3D.new()
	p.add_child(n)
	n.transform = at
	p.rod(Vector3(0, -0.030, -0.04), Vector3(0, -0.012, 0.118), 0.011, wood, n)


## A crate one can sit on: `at` the middle of its foot, its long side along z.
static func seat(p: LivePlace, at: Vector3) -> Node3D:
	return VetProps.put(p, "crate_wood", at, 90.0, 1.28)


## How high that is.
static func seat_high() -> float:
	return VetProps.tops_of("crate_wood")[0] * 1.28


static func paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _pulp()
	m.roughness = 0.95
	m.metallic_specular = 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.22, 0.19, 0.13)
	return m


static var _sheet_tex: ImageTexture

## Paper that has been in a pocket: a little uneven, darker along its edges,
## with a smudge of mud where a thumb was.
static func _pulp() -> ImageTexture:
	if _sheet_tex != null:
		return _sheet_tex
	const W := 96
	const H := 128
	var n := FastNoiseLite.new()
	n.seed = 6
	n.frequency = 0.045
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		for x in W:
			var u := float(x) / (W - 1)
			var v := float(y) / (H - 1)
			var rim := minf(minf(u, 1.0 - u) * W, minf(v, 1.0 - v) * H)
			var k := 0.95 + 0.07 * n.get_noise_2d(x, y) + 0.05 * n.get_noise_2d(x * 5.0, y * 5.0) - 0.16 * exp(-rim / 3.0)
			var thumb := smoothstep(0.17, 0.05, Vector2(u - 0.88, (v - 0.80) * 1.35).length() + 0.05 * n.get_noise_2d(x * 3.0, y * 3.0))
			img.set_pixel(x, y, (PAPER * k).lerp(Color("4a3a28"), 0.55 * thumb))
	img.generate_mipmaps()
	_sheet_tex = ImageTexture.create_from_image(img)
	return _sheet_tex


## The sheet on the bit of board he writes on. It lies in x and z, its top at
## -z; what is written on it is in "ink" (meta), a MeshInstance3D.
static func sheet(p: LiveSet, up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Sheet"
	up.add_child(n)
	p.box(Vector3(0.185, 0.007, 0.245), Vector3(0, -0.0042, 0), LiveSet.worn(Color("5d4c3a"), 0.5, 0.9, 0.9, 0.0, 0.0, true), n)
	var page := MeshInstance3D.new()
	page.mesh = _leaf(SHEET, func(u: float, v: float) -> float: return 0.0008 + 0.0035 * pow(absf(u - 0.5) * 2.0, 6.0) * (1.0 - v) + 0.0016 * pow(v, 8.0))
	page.material_override = paint()
	n.add_child(page)
	var ink := MeshInstance3D.new()
	ink.material_override = ShipSat._lead(Color("2a2c33"))
	n.add_child(ink)
	n.set_meta("page", page)
	n.set_meta("ink", ink)
	return n


## A leaf of paper in x and z round its middle, its height a function of (u, v).
static func _leaf(size: Vector2, high: Callable, nu := 8, nv := 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * size.x, high.call(u, v), (v - 0.5) * size.y))
	for j in nv:
		for i in nu:
			var q := j * (nu + 1) + i
			for k in [q, q + 1, q + nu + 1, q + 1, q + nu + 2, q + nu + 1]:
				st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## The same sheet folded twice, not quite shut: x across, z along, y through it.
static func folded(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Folded"
	up.add_child(n)
	var looks := paint()
	for i in 4:
		var a := (i - 1.5) * 0.0012
		var gape := [-0.0060, -0.0015, 0.0012, 0.0050][i] as float
		var m := MeshInstance3D.new()
		m.mesh = _leaf(FOLDED, func(u: float, v: float) -> float: return a + gape * u * u + (0.0012 if i % 2 == 0 else -0.0009) * v * v, 5, 6)
		m.material_override = looks
		n.add_child(m)
	return n


## What he writes, as strokes on the sheet (x and z, metres): a sergeant's hand,
## that nobody could ever read.
static func scrawl() -> Array[PackedVector2Array]:
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var out: Array[PackedVector2Array] = []
	for i in LINES:
		var z := -SHEET.y * 0.5 + 0.022 + i * 0.0145
		var x := -SHEET.x * 0.5 + 0.014
		var stop := SHEET.x * 0.5 - (0.014 if i % 4 != 3 else 0.060)
		while x < stop:
			var wide := minf(r.randf_range(0.007, 0.022), stop - x)
			var pts := PackedVector2Array()
			var tall := r.randf_range(0.0022, 0.0032)
			var n := maxi(5, int(wide / 0.0007))
			var turns := wide / 0.0030
			for k in n + 1:
				var u := float(k) / n
				var loop := sin(u * TAU * turns)
				pts.append(Vector2(x + u * wide + 0.0009 * cos(u * TAU * turns), z - tall * (0.5 + 0.5 * loop) * (1.0 + (1.1 if k < 4 else 0.0)) + 0.0004 * sin(u * 9.0)))
			out.append(pts)
			x += wide + r.randf_range(0.0030, 0.0052)
	return out


const CASE := Vector3(0.300, 0.105, 0.430)   ## the box they come in: three rows of five
const PITCH := 0.0535
const ROW := 0.1365
const LEFT := {"l": Vector2(1, 2), "r": Vector2(2, 2)}      ## the two that are left: which of the five, which row

## An open box of detonators on three crates, `at` the middle of their foot, its
## long side along z. There are two left in it: "l" and "r" in what comes back,
## by the hand of his that gets it.
static func case_of_two(p: LivePlace, at: Vector3) -> Dictionary:
	VetProps.put(p, "crate_long", at + Vector3(0.0, 0, 0.0), 91.0, 0.80)
	var y: float = VetProps.tops_of("crate_long")[0] * 0.80
	VetProps.put(p, "crate_wood", at + Vector3(0.01, y, 0), 86.0, 1.0)
	y += VetProps.tops_of("crate_wood")[0]
	VetProps.put(p, "crate_wood", at + Vector3(0.0, y, 0.01), 92.0, 0.86)
	y += VetProps.tops_of("crate_wood")[0] * 0.86
	var n := Node3D.new()
	n.name = "Case"
	p.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, 0.05), at + Vector3(0.0, y, 0.0))
	var wood := LiveSet.worn(Color("55583f"), 0.7, 0.9, 0.8, 0.0, 0.0, true)
	var bare := LiveSet.worn(Color("6d5a45"), 0.6, 1.0, 0.95, 0.0, 0.0, true)
	var steel := LiveSet.worn(Color("4a4c4c"), 0.5, 0.6, 0.45, 0.7, 0.0, true)
	var half := CASE * 0.5
	p.box(Vector3(CASE.x, 0.010, CASE.z), Vector3(0, 0.005, 0), bare, n)
	# (strips they lie between, and a board across at the end of every row)
	for i in 6:
		p.box(Vector3(0.007, 0.022, CASE.z - 0.024), Vector3((i - 2.5) * PITCH, 0.020, 0), bare, n)
	for t: float in [-0.5, 0.5]:
		p.box(Vector3(CASE.x - 0.024, 0.036, 0.005), Vector3(0, 0.028, t * ROW), bare, n)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(0.012, CASE.y, CASE.z), Vector3(s * (half.x - 0.006), half.y, 0), wood, n)
		p.box(Vector3(CASE.x - 0.024, CASE.y, 0.012), Vector3(0, half.y, s * (half.z - 0.006)), wood, n)
		# (corners, and a rope at each end to carry it by)
		for t: float in [-1.0, 1.0]:
			p.box(Vector3(0.030, 0.026, 0.030), Vector3(s * (half.x - 0.0135), CASE.y - 0.012, t * (half.z - 0.0135)), steel, n)
		var ends := s * (half.z + 0.004)
		p.cable([Vector3(-0.055, 0.074, ends), Vector3(-0.040, 0.046, ends + s * 0.012), Vector3(0.040, 0.046, ends + s * 0.012), Vector3(0.055, 0.074, ends)], 0.0065, bare, n)
	# its lid, back against the wall
	var lid := Node3D.new()
	n.add_child(lid)
	lid.transform = Transform3D(Basis(Vector3.BACK, -1.92), Vector3(half.x, CASE.y, 0))
	p.box(Vector3(CASE.x, 0.012, CASE.z), Vector3(-half.x, 0.0, 0), wood, lid)
	for s: float in [-1.0, 1.0]:
		p.box(Vector3(CASE.x - 0.03, 0.014, 0.035), Vector3(-half.x, -0.012, s * (half.z - 0.05)), bare, lid)
		p.box(Vector3(0.034, 0.004, 0.026), Vector3(0.002, 0.004, s * 0.13), steel, lid)
	var out := {"node": n}
	for s: String in LEFT:
		var where: Vector2 = LEFT[s]
		var d := RunTube.make(n)
		# (head to tail: each lies the way it goes on his belt)
		var k := 1.0 if s == "l" else -1.0
		d.transform = Transform3D(Basis(Vector3(0, 0, k), Vector3(k, 0, 0), Vector3(0, 1, 0)) * Basis(Vector3.RIGHT, 0.5 * k), Vector3((where.x - 2.0) * PITCH, 0.0125 + RunTube.R, (where.y - 1.0) * ROW))
		out[s] = d
	return out


## A rifle by itself, that somebody has left leaning: butt at `foot`, its barrel
## up along `way`, its top turned to `top`.
static func leans(up: Node3D, kind: String, foot: Vector3, way: Vector3, top: Vector3) -> Node3D:
	var g := TrooperRig.blaster_model(RidgeMen.TALL) if kind == "dc15s" else Guns.model(kind)
	up.add_child(g)
	lean(g, foot, way, top)
	return g


## One that is there already goes and leans somewhere else.
static func lean(g: Node3D, foot: Vector3, way: Vector3, top: Vector3) -> void:
	g.transform = Transform3D.IDENTITY
	var x := Transform3D(Basis.looking_at(way.normalized(), top), foot)
	# (its butt is the end of it at +z)
	var end := 0.0
	var low := 0.0
	var inv := g.global_transform.affine_inverse()
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = inv * m.global_transform * m.get_aabb()
		end = maxf(end, b.end.z)
		low = minf(low, b.position.y)
	g.transform = Transform3D(x.basis, foot - x.basis * Vector3(0, low * 0.5, end))


# ================================================================ in somebody's hand, or on him

## What goes with a hand of his: the middle of his palm, z along his fingers and
## y out of his palm. (It comes after whatever has the last word on his arms.)
static func palm(rig: TrooperRig, s: String) -> Node3D:
	var key := "holds_" + s
	if not rig.has_meta(key):
		rig.set_meta(key, rig.hand_prop(Node3D.new(), s, 0.0))
	return rig.get_meta(key)


## What goes with a bone of his: in there things are where they'd be on him as
## he stands at rest (metres, x to his left, z ahead).
static func on_bone(rig: TrooperRig, bone: String) -> Node3D:
	var key := "wears_" + bone
	if not rig.has_meta(key):
		var sk := rig.skeleton()
		var hold := BoneAttachment3D.new()
		hold.bone_idx = rig._bone[bone]
		sk.add_child(hold)
		var n := Node3D.new()
		hold.add_child(n)
		n.transform = sk.get_bone_global_rest(rig._bone[bone]).affine_inverse() * rig._to_model.affine_inverse()
		rig.set_meta(key, n)
	return rig.get_meta(key)


## Between his thumb and his fingers.
const HELD := Transform3D(Basis.IDENTITY, Vector3(0.004, 0.017, 0.092))


## A canister across the inside of his hand. k: 1 its cap is to his left hand's
## thumb, or his right one's little finger; -1 the other way round.
static func in_palm(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3(k, 0, 0), Vector3(0, 0, k), Vector3(0, -1, 0)), Vector3(0.0, RunTube.R + 0.005, 0.028))


## Where one sits at the back of his belt: 1 on his left, -1 on his right. Its
## cap is to the outside.
static func on_belt(side: float) -> Transform3D:
	var out := Vector3(BENT.x * side, 0.0, BENT.y)
	var cap := Vector3(-BENT.y, 0.0, BENT.x * side) * side
	return Transform3D(Basis(cap, out.cross(cap), out), _behind(side))


const BENT := Vector2(0.26, -0.9656)        ## which way his belt faces there
const TUBE := Vector2(1.1415, -0.0075)      ## the canister that is part of the armour: how high it is, and how far ahead


static func _behind(side: float) -> Vector3:
	return Vector3(0.0720 * side, 1.137, 0.0110) + Vector3(BENT.x * side, 0.0, BENT.y) * RunTube.FOOT


## His belt without the canister that is part of his armour, and clamps on it for two.
static func two_places(rig: TrooperRig) -> void:
	for m: MeshInstance3D in rig.find_children("clone_armor*", "MeshInstance3D", true, false):
		m.mesh = _without_tube(rig, m)
	for side: float in [1.0, -1.0]:
		var at := on_belt(side)
		RunTube.clamps(on_bone(rig, "pelvis")).transform = Transform3D(Basis(Vector3.UP.cross(at.basis.z), Vector3.UP, at.basis.z), at.origin)


static var _bare := {}

static func _without_tube(rig: TrooperRig, m: MeshInstance3D) -> Mesh:
	if _bare.has(m.mesh):
		return _bare[m.mesh]
	var sk := rig.skeleton()
	var binds := []
	for k in m.skin.get_bind_count():
		var bone := sk.find_bone(m.skin.get_bind_name(k)) if m.skin.get_bind_name(k) != &"" else m.skin.get_bind_bone(k)
		binds.append(rig._to_model * sk.get_bone_global_rest(bone) * m.skin.get_bind_pose(k))
	var out := ArrayMesh.new()
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / at.size()
		var of_it := PackedByteArray()
		of_it.resize(at.size())
		for i in at.size():
			var p := Vector3.ZERO
			for j in per:
				if ws[i * per + j] > 0.0:
					p += (binds[bones[i * per + j]] as Transform3D) * at[i] * ws[i * per + j]
			of_it[i] = 1 if absf(p.x) < 0.070 and Vector2(p.y, p.z).distance_to(TUBE) < 0.0240 else 0
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if not (of_it[idx[i]] and of_it[idx[i + 1]] and of_it[idx[i + 2]]):
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, m.mesh.surface_get_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | 0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(s, m.mesh.surface_get_material(s))
	_bare[m.mesh] = out
	return out


## Where the paper is stuck in it: half of it in there.
const TUCKED := Transform3D(Basis(Vector3(0.96, 0.10, -0.26), Vector3(-0.25, -0.10, -0.96), Vector3(-0.12, 0.99, -0.07)), Vector3(0.062, 1.045, 0.199))
