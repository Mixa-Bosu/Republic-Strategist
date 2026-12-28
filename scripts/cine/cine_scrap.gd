class_name CineScrap
extends Node3D
## What comes off a ship that is shot to pieces, for the cutscenes in space:
## torn plates, broken frames and bent spars, turning as they drift. Three
## shapes, each drawn at once however many there are: add them, then frame(t).

static var _shapes: Array = []
static var _mat: StandardMaterial3D

var _mm: Array = []          # a MultiMesh a shape
var _bits: Array = []        # and its pieces: [from, drift, axis, turns, scale]
var _rng := RandomNumberGenerator.new()


func _init(seed_ := 3) -> void:
	_rng.seed = seed_
	if _shapes.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 19
		_shapes = [_plate(r, 9, 0.62, 0), _plate(r, 7, 0.8, 3), _spar(r)]
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(ShipSkin.PANELS)
		_mat.albedo_color = Color(0.36, 0.37, 0.40)
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.72
		_mat.metallic = 0.25
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for shape in _shapes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = shape
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = _mat
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_mm.append(mm)
		_bits.append([])


## One piece, `size` across, that drifts from `at` with `drift` units a second.
func piece(at: Vector3, drift: Vector3, size: float, turns := 1.0) -> void:
	var k := _rng.randf()
	var i := 0 if k < 0.52 else (1 if k < 0.76 else 2)
	(_bits[i] as Array).append([at, drift, Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized(), turns * _rng.randf_range(0.5, 1.5),
		Vector3(1.0, _rng.randf_range(0.6, 1.4), _rng.randf_range(0.45, 1.0)) * size, _rng.randf() * TAU])


## `size` for the next of many: nearly all of them small, a few that aren't.
func some_size(least: float, most: float) -> float:
	return lerpf(least, most, pow(_rng.randf(), 3.0))


func way() -> Vector3:
	return Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()


func frame(t: float) -> void:
	for i in _mm.size():
		var mm: MultiMesh = _mm[i]
		var list: Array = _bits[i]
		if mm.instance_count != list.size():
			mm.instance_count = list.size()
			# (they fly far apart: none of them may go when the middle is out of the picture)
			(get_child(i) as MultiMeshInstance3D).extra_cull_margin = 16384.0
		for j in list.size():
			var b: Array = list[j]
			mm.set_instance_transform(j, Transform3D(Basis(b[2] as Vector3, float(b[5]) + t * float(b[3])).scaled_local(b[4] as Vector3) if t >= 0.0 else Basis.from_scale(Vector3.ZERO), (b[0] as Vector3) + (b[1] as Vector3) * maxf(t, 0.0)))


## A plate torn out of her side: an uneven rim, bent across, `ribs` of her
## frame still on the back of it. One unit across.
static func _plate(r: RandomNumberGenerator, points: int, deep: float, ribs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var bend := func(p: Vector2) -> float: return 0.34 * p.x * p.x - 0.16 * p.y + 0.3 * p.x * p.y
	var rim: Array = []
	for i in points:
		var a := TAU * (i + r.randf_range(-0.3, 0.3)) / points
		# (every other point is torn further in, some of them deep)
		var far := r.randf_range(0.42, 0.56) if i % 2 == 0 else r.randf_range(0.2, 0.42)
		rim.append(Vector2(cos(a), sin(a) * deep) * far)
	var skin := func(p: Vector2, y: float) -> Vector3: return Vector3(p.x, bend.call(p) + y, p.y)
	var add := func(p: Vector2, y: float, c: float) -> void:
		st.set_color(Color(c, c, c))
		st.set_uv(p * 0.55 + Vector2(0.5, 0.5))
		st.add_vertex(skin.call(p, y))
	for i in points:
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % points]
		for side in [0.012, -0.012]:
			var tone := 1.0 if side > 0.0 else 0.42          # (bare and dark on the inside)
			for tri in ([[Vector2.ZERO, a * 0.62, b * 0.62], [a * 0.62, a, b], [a * 0.62, b, b * 0.62]]):
				var order: Array = tri if side < 0.0 else [tri[0], tri[2], tri[1]]
				for p: Vector2 in order:
					add.call(p, side, tone * (0.22 if p == a or p == b else 1.0))     # burnt along the tear
		for p in [[a, 0.012], [b, 0.012], [b, -0.012], [a, 0.012], [b, -0.012], [a, -0.012]]:
			add.call(p[0], p[1], 0.2)
	st.generate_normals()
	var m := st.commit()
	if ribs == 0:
		return m
	var all := SurfaceTool.new()
	all.begin(Mesh.PRIMITIVE_TRIANGLES)
	all.append_from(m, 0, Transform3D.IDENTITY)
	for i in ribs:
		var x := lerpf(-0.24, 0.24, float(i) / maxf(ribs - 1, 1))
		all.append_from(_bar(Vector3(0.02, 0.10, 0.62), 0.34), 0, Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, 0.34 * x * x - 0.05, r.randf_range(-0.1, 0.1))))
	all.append_from(_bar(Vector3(0.62, 0.05, 0.03), 0.3), 0, Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.02, -0.07, 0.05)))
	return all.commit()


## A length of her frame, bent, with stumps of what was joined to it.
static func _spar(r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := Vector3(-0.5, 0, 0)
	var turn := Basis.IDENTITY
	for i in 5:
		var long := r.randf_range(0.17, 0.25)
		st.append_from(_bar(Vector3(long, 0.05, 0.035), 0.5), 0, Transform3D(turn, at + turn.x * long * 0.5))
		if i in [1, 2, 3]:
			var stump := r.randf_range(0.08, 0.24)
			st.append_from(_bar(Vector3(0.025, stump, 0.025), 0.36), 0, Transform3D(turn * Basis(Vector3.RIGHT, r.randf() * TAU), at) * Transform3D(Basis.IDENTITY, Vector3(0, stump * 0.5, 0)))
		at += turn.x * long * 0.94
		turn = turn * Basis(Vector3(0, r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.1, 0.4))
	return st.commit()


static func _bar(size: Vector3, tone: float) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = size
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := box.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_color(Color(tone, tone, tone))
		st.set_normal(a[Mesh.ARRAY_NORMAL][i])
		st.set_uv(Vector2(0.52, 0.52) + (a[Mesh.ARRAY_TEX_UV][i] as Vector2) * 0.05)
		st.add_vertex(a[Mesh.ARRAY_VERTEX][i])
	return st.commit()
