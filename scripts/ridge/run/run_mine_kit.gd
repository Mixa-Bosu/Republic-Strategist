class_name RunMineKit
extends RefCounted
## The things that were left in the old mine: the ore cart, the lift and its
## winding wheel, long crates with the straw pulled out, broken boards, loose
## stones, roots, marks in chalk and in paint. Every one is made here once and
## put where RunMineDress wants it. The tools are models (tools/mine_props.py).

const TOOLS := "res://assets/env/mine/%s.glb"
const PALE := Color("b9b3a2")            ## the engineers' paint
const CHALK := Color("a9a89e")

static var _shapes := {}
static var _paints := {}


static func iron() -> Material:
	return RunTimber.skin("iron")


# ================================================================ pieces put together

## Many small meshes as one. parts: [[mesh, Transform3D], ...]
static func join(up: Node3D, parts: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in parts:
		st.append_from(_indexed(e[0]), 0, e[1])
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	up.add_child(n)
	return n


## (SurfaceTool drops what has no index next to what has one)
static func _indexed(m: Mesh) -> Mesh:
	if m is PrimitiveMesh or m is ArrayMesh and (m as ArrayMesh).surface_get_array_index_len(0) > 0:
		return m
	if not _shapes.has(m):
		var st := SurfaceTool.new()
		st.create_from(m, 0)
		st.index()
		_shapes[m] = st.commit()
	return _shapes[m]


## Flat against something that looks `out`; roll: degrees its long side is turned from level.
static func flat(p: Vector3, out: Vector3, roll := 0.0) -> Transform3D:
	var x := Vector3.UP.cross(out).normalized().rotated(out.normalized(), deg_to_rad(roll))
	return Transform3D(Basis(x, out.normalized(), x.cross(out.normalized())), p)


static func at(p: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0), p)


## A flat iron or a beam as a part for join().
static func bar(size: Vector3, p: Vector3, turn := Vector3.ZERO) -> Array:
	return [ShipKit.box(size), at(p, turn)]


## The same between two points.
static func strut(a: Vector3, b: Vector3, wide: float, thick: float, side := Vector3.UP) -> Array:
	var x := (b - a).normalized()
	var z := x.cross(side).normalized() if absf(x.dot(side)) < 0.98 else x.cross(Vector3.RIGHT).normalized()
	return [ShipKit.box(Vector3(a.distance_to(b), thick, wide)), Transform3D(Basis(x, z.cross(x), z), (a + b) * 0.5)]


static func round_bar(a: Vector3, b: Vector3, r: float, corners := 10) -> Array:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = corners
	c.rings = 0
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	return [c, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)]


## A rivet's head on whatever looks `out`.
static func rivet(p: Vector3, out: Vector3, r := 0.010) -> Array:
	if not _shapes.has("rivet"):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 1.1
		s.is_hemisphere = false
		s.radial_segments = 8
		s.rings = 4
		_shapes.rivet = s
	return [_shapes.rivet, Transform3D(Basis(Quaternion(Vector3.UP, out)) * Basis.from_scale(Vector3(r, r, r)), p)]


## Something turned on a lathe, as a part. line: [[radius, height], ...], outside going up.
static func turned(line: Array, x: Transform3D, seg := 28) -> Array:
	var n := VetKit.lathe(Node3D.new(), line, null, Vector3.ZERO, seg, true)
	var up := n.get_parent()
	var m := n.mesh
	up.free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in m.get_surface_count():
		st.append_from(m, i, Transform3D.IDENTITY)
	return [st.commit(), x]


## How dull each tool has gone down here.
const WORN := {"spade": Color(0.72, 0.68, 0.64), "pick": Color(0.52, 0.46, 0.40), "hammer": Color(0.40, 0.40, 0.44), "crowbar": Color(0.62, 0.58, 0.56),
	"can": Color(0.38, 0.37, 0.37), "bucket": Color(0.34, 0.40, 0.46)}

## A tool out of its file: spade, pick, can, hammer, crowbar, bucket.
static func tool_(up: Node3D, called: String, x := Transform3D.IDENTITY) -> Node3D:
	var n: Node3D = (load(TOOLS % called) as PackedScene).instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not _paints.has(called):
			var was := (m.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
			was.albedo_color = WORN[called]
			was.emission_enabled = true
			was.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			was.emission_texture = was.albedo_texture
			was.emission = Color(0.30, 0.38, 0.50)
			was.emission_energy_multiplier = 0.03
			_paints[called] = was
		m.material_override = _paints[called]
	n.transform = x
	up.add_child(n)
	return n


# ================================================================ wood

## A plank along +x that was broken off at its far end: long splinters, no two alike.
static func splintered(size: Vector3, seed_v: int) -> ArrayMesh:
	var key := "split%s_%d" % [size, seed_v]
	if _shapes.has(key):
		return _shapes[key]
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, inside: bool) -> void:
		var m := (b - a).cross(c - a).normalized()
		for v: Vector3 in [a, b, c]:
			st.set_normal(-m)
			st.set_color(Color(0.95, 0.02 if inside else 0.28, 0.0))
			st.set_uv(Vector2((v.z + v.y) * 0.9 + seed_v * 0.37, v.x * 0.55))
			st.add_vertex(v)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside := false) -> void:
		tri.call(a, b, c, inside)
		tri.call(a, c, d, inside)
	var h := size.y * 0.5
	for i in n:
		var z0 := lerpf(-0.5, 0.5, float(i) / n) * size.z
		var z1 := lerpf(-0.5, 0.5, float(i + 1) / n) * size.z
		var full := size.x * r.randf_range(0.62, 0.86)
		var tip := full + size.x * r.randf_range(0.05, 0.20)
		var y := r.randf_range(-0.7, 0.7) * h
		var z := lerpf(z0, z1, r.randf_range(0.15, 0.85))
		var a := [Vector3(0, -h, z0), Vector3(0, h, z0), Vector3(0, h, z1), Vector3(0, -h, z1)]
		var cut := [r.randf_range(-0.06, 0.03), r.randf_range(-0.06, 0.03), r.randf_range(-0.06, 0.03), r.randf_range(-0.06, 0.03)]
		var b := []
		for k in 4:
			b.append(Vector3(full + float(cut[k]) * size.x, (a[k] as Vector3).y, (a[k] as Vector3).z))
		for k in 4:
			var k1 := (k + 1) % 4
			quad.call(a[k1], a[k], b[k], b[k1])
			tri.call(b[k1], b[k], Vector3(tip, y, z), true)
		quad.call(a[0], a[1], a[2], a[3])
	st.generate_tangents()
	var out := st.commit()
	out.surface_set_material(0, RunTimber.skin("plank"))
	_shapes[key] = out
	return out


## A plank or a broken one, by itself.
static func board(up: Node3D, size: Vector3, x: Transform3D, seed_v: int, dirt := 0.35) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = RunTimber.plank(size, seed_v, dirt)
	n.transform = x
	up.add_child(n)
	return n


static func broken(up: Node3D, size: Vector3, x: Transform3D, seed_v: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = splintered(size, seed_v)
	n.transform = x
	up.add_child(n)
	return n


## A root that hangs out of the roof: it bends, thins out and has side roots.
static func root(seed_v: int, long := 0.9) -> ArrayMesh:
	var key := "root%d_%.2f" % [seed_v, long]
	if _shapes.has(key):
		return _shapes[key]
	var r := RandomNumberGenerator.new()
	r.seed = 400 + seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	_root_grows(st, r, Vector3(0, 0.12, 0), Vector3(r.randf_range(-0.3, 0.3), -1, r.randf_range(-0.3, 0.3)).normalized(), long + 0.12, r.randf_range(0.013, 0.022), 2)
	st.generate_normals()
	st.generate_tangents()
	var out := st.commit()
	out.surface_set_material(0, RunTimber.skin("log"))
	_shapes[key] = out
	return out


static func _root_grows(st: SurfaceTool, r: RandomNumberGenerator, from: Vector3, way: Vector3, long: float, thick: float, forks: int) -> void:
	var steps := maxi(4, int(long / 0.07))
	var p := from
	var last := []
	for i in steps + 1:
		var k := float(i) / steps
		var rr := maxf(0.0012, thick * (1.0 - k) * (1.0 + 0.2 * sin(i * 1.7)))
		var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(way)
		var ring := []
		for c in 6:
			var a := TAU * c / 5.0
			ring.append([p + (x * cos(a) + z * sin(a)) * rr, Vector2(c / 5.0 * 0.25, k * long * 1.2)])
		if not last.is_empty():
			for c in 5:
				for v: Array in [last[c], ring[c], last[c + 1], last[c + 1], ring[c], ring[c + 1]]:
					st.set_color(Color(0.9, 0.55, 0.0))
					st.set_uv(v[1])
					st.add_vertex(v[0])
		last = ring
		if forks > 0 and i > 1 and i < steps - 1 and r.randf() < 0.34:
			_root_grows(st, r, p, (way + Vector3(r.randf_range(-1, 1), r.randf_range(-0.7, 0.3), r.randf_range(-1, 1)) * 0.9).normalized(), long * (1.0 - k) * r.randf_range(0.45, 0.85), rr * 0.6, forks - 1)
		way = (way + Vector3(r.randf_range(-0.22, 0.22), r.randf_range(-0.16, 0.05), r.randf_range(-0.22, 0.22))).normalized()
		p += way * long / steps


# ================================================================ stone

## A broken stone about a metre across. rock: the mine's own (RunMine.rock).
## (from 20 on they are plain ones, for where there are hundreds)
static func stone(seed_v: int, rock: Material) -> ArrayMesh:
	var key := "stone%d" % seed_v
	if not _shapes.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 900 + seed_v
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 22 if seed_v < 20 else 9
		s.rings = 12 if seed_v < 20 else 5
		var a := s.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		# It broke along flat faces: whatever sticks out past one is cut off.
		var faces := []
		for i in 13:
			var d := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
			faces.append([d, r.randf_range(0.27, 0.42)])
		var n := FastNoiseLite.new()
		n.seed = seed_v
		n.frequency = 2.4
		var col := PackedColorArray()
		for i in v.size():
			var p := v[i]
			for f: Array in faces:
				var past := p.dot(f[0]) - float(f[1])
				if past > 0.0:
					p -= (f[0] as Vector3) * past
			p *= 1.0 + 0.12 * n.get_noise_3dv(p)
			v[i] = p * Vector3(1.0, 0.82, 1.0)
			col.append(Color(lerpf(0.45, 1.0, smoothstep(-0.4, 0.1, p.y)), 0.2, 0.0))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i: int in ix:
			st.set_color(col[i])
			st.add_vertex(v[i])
		st.generate_normals()
		_shapes[key] = st.commit()
	var m: ArrayMesh = _shapes[key]
	m.surface_set_material(0, rock)
	return m


## A heap of earth and small stones: wide.x by wide.y metres, so high.
static func heap(wide: Vector2, high: float, seed_v: int, rock: Material) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 1.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var many := 34
	var p := func(i: int, j: int) -> Vector3:
		var u := Vector2(float(i) / many * 2.0 - 1.0, float(j) / many * 2.0 - 1.0)
		var q := Vector2(u.x * wide.x * 0.5, u.y * wide.y * 0.5)
		var d := u.length() * (1.0 + 0.30 * n.get_noise_2d(u.x * 1.1 + 5.0, u.y * 1.1))
		var y := high * (1.0 - smoothstep(0.0, 1.0, d)) * (1.0 + 0.25 * n.get_noise_2d(q.x * 1.4, q.y * 1.4))
		y += (0.05 * n.get_noise_2d(q.x * 5.0, q.y * 5.0) + 0.025 * n.get_noise_2d(q.x * 14.0, q.y * 14.0)) * smoothstep(1.05, 0.75, d)
		return Vector3(q.x, y - 0.06 * smoothstep(0.85, 1.05, d), q.y)
	for j in many:
		for i in many:
			for e: Array in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				st.set_color(Color(0.95, 0.1, 0.0))
				st.add_vertex(p.call(e[0], e[1]))
	st.index()
	st.generate_normals()
	var out := st.commit()
	out.surface_set_material(0, rock)
	return out


## A flat patch on uneven ground: r metres round, its points where on(p) says.
static func disc(r: float, seed_v: int, on_: Callable) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var seg := 26
	var rows := 9
	var at_ := func(i: int, k: int) -> Array:
		var a := TAU * k / seg
		var out := float(i) / rows
		var d := Vector2.from_angle(a) * out * r * (1.0 + 0.35 * n.get_noise_2dv(Vector2.from_angle(a) * 1.4))
		return [on_.call(d), out, d]
	for i in rows:
		for k in seg:
			for e: Array in [[i, k], [i, k + 1], [i + 1, k], [i + 1, k], [i, k + 1], [i + 1, k + 1]]:
				var p: Array = at_.call(e[0], e[1])
				st.set_color(Color(1.0 - float(p[1]), 0, 0))
				st.set_uv(p[2])
				st.add_vertex(p[0])
	st.generate_normals()
	return st.commit()


const SOOT := "
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void fragment() {
	float g = texture(grain, UV * 0.55).r * 0.6 + texture(grain, UV * 1.9).g * 0.4;
	ALBEDO = vec3(0.012, 0.011, 0.010);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	ALPHA = clamp(smoothstep(0.0, 0.75, COLOR.r + (g - 0.45) * 0.7) * 0.92, 0.0, 1.0);
}"

static func soot() -> ShaderMaterial:
	if not _paints.has("soot"):
		_paints.soot = CineKit.shader_mat(SOOT, {"grain": load("res://assets/ground/dirty_concrete_albedo.jpg")})
	return _paints.soot


## Over a thing's own paint: it was in the fire.
static func soot_over() -> StandardMaterial3D:
	if not _paints.has("burnt"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.015, 0.013, 0.012, 0.62)
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_paints.burnt = m
	return _paints.burnt


# ================================================================ straw

const STRAW := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform float dark = 0.30;
varying vec3 vn;
void vertex() { vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	NORMAL = normalize(vn);
	EMISSION = vec3(0.30, 0.38, 0.50) * (0.15 + COLOR.rgb) * dark * 0.7;
}"


static func _straw_mat() -> ShaderMaterial:
	if not _paints.has("straw"):
		_paints.straw = CineKit.shader_mat(STRAW)
	return _paints.straw


## Loose straw over an oval: wide.x by wide.y metres, up to `high`, so many stalks.
static func straw(up: Node3D, wide: Vector2, high: float, many: int, seed_v: int) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		var a := r.randf() * TAU
		var d := sqrt(r.randf())
		var y := high * (1.0 - d * d) * r.randf()
		var p := Vector3(cos(a) * d * wide.x * 0.5, y + 0.004, sin(a) * d * wide.y * 0.5)
		var way := Vector3.RIGHT.rotated(Vector3.UP, r.randf() * TAU) + Vector3.UP * r.randf_range(-0.25, 0.35) * minf(1.0, high * 8.0)
		way = way.normalized()
		var long := r.randf_range(0.10, 0.30)
		var side := way.cross(Vector3.UP).normalized() * r.randf_range(0.0012, 0.0024)
		var bow := Vector3.UP * r.randf_range(-0.02, 0.03) + side * r.randf_range(-9.0, 9.0)
		var col := Color("8f7a48").lerp(Color("c2ad74"), r.randf()).darkened(r.randf() * 0.35)
		var q := [p - way * long * 0.5, p + bow, p + way * long * 0.5]
		for v: Vector3 in q:
			v.y = maxf(v.y, 0.003)
		for k in 2:
			var u := (q[k] as Vector3) * 1.0
			var w := (q[k + 1] as Vector3) * 1.0
			u.y = maxf(u.y, 0.003)
			w.y = maxf(w.y, 0.003)
			for v: Vector3 in [u - side, u + side, w - side, w - side, u + side, w + side]:
				st.set_color(col)
				st.set_normal((Vector3.UP + way.cross(side).normalized() * 0.3).normalized())
				st.add_vertex(v)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = _straw_mat()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)
	return n


# ================================================================ marks

const BRUSH := "
shader_type spatial;
render_mode blend_mix, diffuse_burley, depth_draw_never, shadows_disabled, cull_disabled, ambient_light_disabled;
// Paint off a dry brush, or chalk: it runs out along a stroke and leaves the grain bare.
uniform vec3 col : source_color = vec3(0.7);
uniform float thin = 0.35;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 vn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float g = texture(grain, (wp.xy + wp.zz) * vec2(1.3, 1.3)).r;
	float f = texture(grain, vec2(UV.x * 0.9, UV.y * 0.22) + wp.xz * 0.21).g;
	float side = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	ALBEDO = col * (0.42 + 0.45 * g);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	NORMAL = normalize(vn);
	ALPHA = side * smoothstep(thin, thin + 0.22, f * 0.6 + g * 0.55 + 0.12);
	EMISSION = vec3(0.30, 0.38, 0.50) * col * 0.012;
}"


static func brush(col: Color, thin := 0.30) -> ShaderMaterial:
	var key := "brush%s%.2f" % [col, thin]
	if not _paints.has(key):
		_paints[key] = CineKit.shader_mat(BRUSH, {"col": col, "thin": thin, "grain": load("res://assets/ground/dirty_concrete_albedo.jpg")})
	return _paints[key]


## Strokes on something. lines: points in metres, y down. on: where such a point
## is there: (Vector2) -> [point, the way out].
static func marks(up: Node3D, lines: Array, wide: float, mat: Material, on: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: PackedVector2Array in lines:
		var far := 0.0
		var last := []
		for i in line.size():
			var a := line[maxi(i - 1, 0)]
			var b := line[mini(i + 1, line.size() - 1)]
			if a == b:
				continue
			var side := (b - a).orthogonal().normalized() * wide * 0.5
			if i > 0:
				far += line[i].distance_to(line[i - 1])
			var u: Array = on.call(line[i] - side)
			var v: Array = on.call(line[i] + side)
			var now := [[u[0], u[1], Vector2(far, 0.0)], [v[0], v[1], Vector2(far, 1.0)]]
			if not last.is_empty():
				for e: Array in [last[0], now[0], last[1], last[1], now[0], now[1]]:
					st.set_normal(e[1])
					st.set_uv(e[2])
					st.add_vertex(e[0])
			last = now
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)
	return n


## Something in letters, `tall` metres high, its middle at the origin.
static func letters(text: String, tall: float, wild := 0.04) -> Array:
	var h := BookPages.hand(text, wild)
	var out := []
	for s: PackedVector2Array in h.strokes:
		var p := PackedVector2Array()
		for q in s:
			p.append(Vector2(q.x - float(h.wide) * 0.5, q.y + 0.5) * tall)
		out.append(p)
	return out


## Four strokes and one across, so often: how many days, or carts, or men.
static func tallies(many: int, tall: float, seed_v: int, in_row := 25) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var out := []
	var x := 0.0
	var y := 0.0
	for i in many:
		if i > 0 and i % in_row == 0:
			x = 0.0
			y += tall * 1.45
		if i % 5 == 4:
			out.append(PackedVector2Array([Vector2(x - tall * 1.05, y + tall * r.randf_range(0.65, 0.85)), Vector2(x - tall * 0.5, y + tall * 0.5), Vector2(x + tall * 0.02, y + tall * r.randf_range(0.10, 0.3))]))
			x += tall * 0.42
		else:
			var lean := r.randf_range(-0.05, 0.08) * tall
			out.append(PackedVector2Array([Vector2(x + lean, y + r.randf_range(0.0, 0.1) * tall), Vector2(x + lean * 0.5, y + tall * 0.5), Vector2(x, y + tall * r.randf_range(0.9, 1.0))]))
			x += tall * r.randf_range(0.21, 0.27)
	return out


## Two boards nailed to a batten with a word painted on them. It looks to +z.
static func word_board(up: Node3D, text: String, tall := 0.15) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	var wide := float(BookPages.hand(text).wide) * tall + 0.24
	for i in 2:
		board(n, Vector3(wide + i * 0.05, 0.024, 0.16), flat(Vector3(0.012 - i * 0.03, (0.5 - i) * 0.168, 0.0), Vector3.BACK, -1.1 + i * 1.9), 61 + i, 0.1)
	for s: float in [-1.0, 1.0]:
		board(n, Vector3(0.36, 0.022, 0.06), flat(Vector3(s * wide * 0.36, 0, -0.024), Vector3.BACK, 90 + s), 64, 0.3)
	var nails := []
	for s: float in [-1.0, 1.0]:
		for y: float in [-0.125, -0.045, 0.045, 0.125]:
			nails.append(rivet(Vector3(s * wide * 0.36 + 0.006 * sin(y * 90.0), y, 0.0125), Vector3.BACK, 0.0065))
	join(n, nails, iron())
	marks(n, letters(text, tall), 0.021, brush(PALE, 0.26), func(p: Vector2) -> Array:
		return [Vector3(p.x, -p.y + 0.01, 0.0185), Vector3.BACK])
	return n


# ================================================================ the ore cart

## It stands on its rails along x, its origin on top of them.
static func cart(p: LiveSet, up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Cart"
	up.add_child(n)
	var metal := []
	var half := RunTimber.RAIL * 0.5
	# wheels: a tread that runs on the rail, a flange inside it, six spokes
	for x: float in [-0.36, 0.36]:
		for s: float in [-1.0, 1.0]:
			var on := Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s) * Basis(Vector3.UP, x * 2.3 + s * 0.4), Vector3(x, 0.150, s * half))
			metal.append(turned([[0.124, -0.026], [0.150, -0.026], [0.150, 0.020], [0.150, 0.020], [0.150, 0.024], [0.124, 0.022], [0.124, -0.026]], on))
			metal.append(turned([[0.124, -0.036], [0.178, -0.040], [0.180, -0.034], [0.172, -0.026], [0.124, -0.024]], on))
			metal.append(turned([[0.0, -0.046], [0.040, -0.046], [0.044, -0.030], [0.044, 0.030], [0.034, 0.042], [0.026, 0.050], [0.0, 0.050]], on, 18))
			for k in 6:
				metal.append([ShipKit.box(Vector3(0.092, 0.018, 0.034)), on * Transform3D(Basis(Vector3.UP, k * TAU / 6.0), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.082, 0, 0))])
			metal.append(bar(Vector3(0.13, 0.10, 0.07), Vector3(x, 0.182, s * 0.185)))
			metal.append(bar(Vector3(0.19, 0.012, 0.085), Vector3(x, 0.234, s * 0.185)))
		metal.append(round_bar(Vector3(x, 0.150, -0.36), Vector3(x, 0.150, 0.36), 0.021))
	# the frame under it: two sills, iron at both ends, a hook and three links
	for s: float in [-1.0, 1.0]:
		board(n, Vector3(1.42, 0.10, 0.095), at(Vector3(0, 0.288, s * 0.185)), 71 + int(s), 0.8)
		metal.append(bar(Vector3(0.016, 0.13, 0.52), Vector3(s * 0.716, 0.285, 0)))
		metal.append(turned([[0.0, 0.0], [0.030, 0.0], [0.030, 0.05], [0.062, 0.056], [0.066, 0.072], [0.050, 0.078], [0.0, 0.082]], Transform3D(Basis(Vector3.BACK, -PI * 0.5 * s), Vector3(s * 0.722, 0.285, 0)), 20))
	for x: float in [-0.5, 0.0, 0.5]:
		board(n, Vector3(0.46, 0.09, 0.09), at(Vector3(x, 0.284, 0), Vector3(0, 90, 0)), 74, 0.8)
	var link := func(c: Vector3, turn: Vector3) -> void:
		var pts := []
		for i in 13:
			var a := TAU * i / 12.0
			pts.append(c + Basis.from_euler(turn * PI / 180.0) * Vector3(cos(a) * 0.022, sin(a) * 0.038 + signf(sin(a)) * 0.012, 0))
		for i in 12:
			metal.append(round_bar(pts[i], pts[i + 1], 0.0065, 6))
	for i in 3:
		link.call(Vector3(0.806 + 0.006 * i, 0.205 - i * 0.072, 0.0), Vector3(0, 90.0 * (i % 2), 4))
	# the tub: four boards high, one of them stove in
	var top := 0.955
	for i in 4:
		var y := 0.405 + i * 0.146
		for s: float in [-1.0, 1.0]:
			if s > 0.0 and i == 2:
				broken(n, Vector3(0.62, 0.034, 0.140), at(Vector3(-0.60, y, s * 0.395), Vector3(90, 0, 0)), 5)
				broken(n, Vector3(0.50, 0.034, 0.140), at(Vector3(0.60, y, s * 0.395), Vector3(90, 180, 2)), 6)
			else:
				board(n, Vector3(1.21, 0.034, 0.140), at(Vector3(0, y, s * 0.395), Vector3(90, 0, 0)), 81 + i + (4 if s > 0.0 else 0), 0.45)
			board(n, Vector3(0.755, 0.034, 0.140), at(Vector3(s * 0.588, y, 0), Vector3(90, 90, 0)), 89 + i, 0.45)
	for i in 4:
		board(n, Vector3(1.18, 0.034, 0.18), at(Vector3(0, 0.352, -0.285 + i * 0.19)), 93 + i, 0.9)
	# its irons: corners, straps, a band round the rim, and their rivets
	for x: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			metal.append(bar(Vector3(0.075, 0.625, 0.007), Vector3(x * 0.574, 0.648, s * 0.4165)))
			metal.append(bar(Vector3(0.007, 0.625, 0.075), Vector3(x * 0.6085, 0.648, s * 0.382)))
			for i in 4:
				metal.append(rivet(Vector3(x * 0.566, 0.42 + i * 0.146, s * 0.4205), Vector3(0, 0, s)))
				metal.append(rivet(Vector3(x * 0.6125, 0.42 + i * 0.146, s * 0.374), Vector3(x, 0, 0)))
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.23, 0.23]:
			metal.append(bar(Vector3(0.052, 0.70, 0.007), Vector3(x, 0.612, s * 0.4165)))
			metal.append(bar(Vector3(0.052, 0.012, 0.16), Vector3(x, 0.262, s * 0.345)))
			for i in 4:
				if not (s > 0.0 and i == 2):
					metal.append(rivet(Vector3(x, 0.42 + i * 0.146, s * 0.4205), Vector3(0, 0, s)))
		metal.append(bar(Vector3(1.232, 0.042, 0.009), Vector3(0, top, s * 0.4185)))
		metal.append(bar(Vector3(0.009, 0.042, 0.83), Vector3(s * 0.6120, top, 0)))
		metal.append(bar(Vector3(1.232, 0.009, 0.050), Vector3(0, top + 0.021, s * 0.398)))
		metal.append(bar(Vector3(0.050, 0.009, 0.83), Vector3(s * 0.5915, top + 0.0205, 0)))
	# the brake: a lever down one side
	metal.append(strut(Vector3(-0.10, 0.225, 0.452), Vector3(0.52, 0.80, 0.462), 0.012, 0.036, Vector3.BACK))
	metal.append(round_bar(Vector3(0.505, 0.787, 0.462), Vector3(0.60, 0.875, 0.463), 0.013))
	metal.append(rivet(Vector3(-0.09, 0.235, 0.460), Vector3.BACK, 0.022))
	join(n, metal, iron())
	return n


# ================================================================ the lift

const CAGE := Vector3(1.90, 2.25, 1.55)

## The cage, its floor's middle at the origin; one goes in at +z.
static func cage(p: LiveSet, up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Cage"
	up.add_child(n)
	var h := CAGE * 0.5
	var m := []
	for i in 9:
		board(n, Vector3(CAGE.z - 0.06, 0.045, 0.20), at(Vector3(-0.84 + i * 0.21, 0.075, 0), Vector3(0, 90, 0)), 101 + i % 5, 0.85)
	for x: float in [-1.0, 1.0]:
		m.append(bar(Vector3(0.06, 0.10, CAGE.z), Vector3(x * h.x, 0.02, 0)))
		m.append(bar(Vector3(0.05, 0.06, CAGE.z), Vector3(x * h.x, CAGE.y, 0)))
		for z: float in [-1.0, 1.0]:
			# angle irons up the corners
			m.append(bar(Vector3(0.070, CAGE.y, 0.009), Vector3(x * (h.x - 0.012), CAGE.y * 0.5, z * h.z)))
			m.append(bar(Vector3(0.009, CAGE.y, 0.070), Vector3(x * (h.x + 0.020), CAGE.y * 0.5, z * (h.z - 0.032))))
			for i in 6:
				m.append(rivet(Vector3(x * (h.x - 0.022), 0.12 + i * 0.40, z * (h.z + 0.006)), Vector3(0, 0, z), 0.011))
		# side bars, two of them bent out
		for i in 8:
			var z := lerpf(-h.z + 0.14, h.z - 0.14, i / 7.0)
			if x > 0.0 and i in [4, 5]:
				m.append(strut(Vector3(x * h.x, 0.05, z), Vector3(x * (h.x + 0.16), 0.70, z + 0.03), 0.034, 0.008, Vector3.RIGHT))
				m.append(strut(Vector3(x * (h.x + 0.16), 0.69, z + 0.03), Vector3(x * h.x, 1.32, z), 0.034, 0.008, Vector3.RIGHT))
			else:
				m.append(bar(Vector3(0.008, 1.28, 0.034), Vector3(x * h.x, 0.68, z)))
		for y: float in [0.70, 1.32]:
			m.append(bar(Vector3(0.010, 0.045, CAGE.z - 0.08), Vector3(x * (h.x + 0.010), y, 0)))
		# braces above that
		m.append(strut(Vector3(x * h.x, 1.33, -h.z + 0.03), Vector3(x * h.x, CAGE.y - 0.03, h.z - 0.03), 0.036, 0.008, Vector3.RIGHT))
		m.append(strut(Vector3(x * (h.x + 0.010), 1.33, h.z - 0.03), Vector3(x * (h.x + 0.010), CAGE.y - 0.03, -h.z + 0.03), 0.036, 0.008, Vector3.RIGHT))
		# shoes that ran on the guide rails
		for y: float in [0.12, CAGE.y - 0.06]:
			for z: float in [-0.085, 0.085]:
				m.append(bar(Vector3(0.12, 0.16, 0.014), Vector3(x * (h.x + 0.075), y, z)))
			m.append(bar(Vector3(0.014, 0.16, 0.18), Vector3(x * (h.x + 0.030), y, 0)))
	for z: float in [-1.0, 1.0]:
		m.append(bar(Vector3(CAGE.x, 0.10, 0.06), Vector3(0, 0.02, z * h.z)))
		m.append(bar(Vector3(CAGE.x, 0.06, 0.05), Vector3(0, CAGE.y, z * h.z)))
	# the roof: two plates like a tent, and a beam across with the ring in it
	for z: float in [-1.0, 1.0]:
		m.append(bar(Vector3(CAGE.x + 0.12, 0.010, h.z + 0.16), Vector3(0, CAGE.y + 0.145, z * (h.z * 0.5 + 0.04)), Vector3(z * 17.0, 0, 0)))
		for i in 5:
			m.append(rivet(Vector3(-0.85 + i * 0.425, CAGE.y + 0.055, z * (h.z - 0.005)), Vector3(0, 0.95, z * 0.3).normalized(), 0.012))
	m.append(bar(Vector3(CAGE.x + 0.10, 0.12, 0.09), Vector3(0, CAGE.y + 0.27, 0)))
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		m.append(round_bar(Vector3(cos(a) * 0.075, CAGE.y + 0.405 + sin(a) * 0.075, 0), Vector3(cos(b) * 0.075, CAGE.y + 0.405 + sin(b) * 0.075, 0), 0.014, 8))
	# its gate, half off: a frame with bars that hangs from one hinge
	var g := Node3D.new()
	n.add_child(g)
	g.transform = Transform3D(Basis.from_euler(Vector3(0.02, -1.05, -0.10)), Vector3(-h.x + 0.03, 0.10, h.z + 0.04))
	var gate := []
	for y: float in [0.05, 0.62, 1.20]:
		gate.append(bar(Vector3(0.92, 0.036, 0.012), Vector3(0.46, y, 0)))
	for i in 7:
		gate.append(bar(Vector3(0.028, 1.20, 0.009), Vector3(0.03 + i * 0.143, 0.625, 0.009)))
	gate.append(strut(Vector3(0.05, 0.07, -0.010), Vector3(0.88, 1.18, -0.010), 0.030, 0.008, Vector3.BACK))
	join(g, gate, iron())
	join(n, m, iron())
	return n


## The frame that stands over the shaft, posts at (±half.x, ±half.y), so high.
static func headframe(p: LiveSet, up: Node3D, half: Vector2, high: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Headframe"
	up.add_child(n)
	var m := []
	var i := 0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			i += 1
			board(n, Vector3(high + 0.10, 0.19, 0.19), at(Vector3(x * half.x, high * 0.5 - 0.04, z * half.y), Vector3(0, 90.0 * i, 90)), 111 + i, 0.4)
			m.append(bar(Vector3(0.26, 0.05, 0.26), Vector3(x * half.x, 0.02, z * half.y)))
			for y: float in [2.62, high - 0.12]:
				for a: Array in [[Vector3(x * (half.x - 0.03), y, z * (half.y + 0.099)), Vector3(0, 0, z)], [Vector3(x * (half.x + 0.099), y, z * (half.y - 0.03)), Vector3(x, 0, 0)]]:
					m.append(rivet(a[0], a[1], 0.018))
	for y: float in [2.62, high - 0.12]:
		for s: float in [-1.0, 1.0]:
			board(n, Vector3(half.x * 2.0 + 0.5, 0.17, 0.15), at(Vector3(0, y, s * (half.y + 0.005) + s * 0.0)), 117, 0.35)
			board(n, Vector3(half.y * 2.0 + 0.4, 0.17, 0.15), at(Vector3(s * half.x, y + 0.02, 0), Vector3(0, 90, 0)), 118, 0.35)
	# braces, up two sides
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * half.x, 2.75, half.y)
		var b := Vector3(s * half.x, high - 0.25, -half.y)
		var way := b - a
		board(n, Vector3(way.length(), 0.05, 0.13), Transform3D(Basis(way.normalized(), Vector3(s, 0, 0), way.normalized().cross(Vector3(s, 0, 0))), (a + b) * 0.5 + Vector3(s * 0.115, 0, 0)), 119, 0.3)
	join(n, m, iron())
	return n


## A wheel that ropes run over: a groove round its rim, eight spokes. Its axle is z.
static func wheel(r: float, spokes := 8) -> Array:
	var on := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var k := r / 0.95
	var out := [
		turned([[r - 0.075, -0.052 * k], [r + 0.035, -0.060 * k], [r + 0.035, -0.042 * k], [r - 0.020, -0.016 * k], [r - 0.020, 0.016 * k], [r + 0.035, 0.042 * k], [r + 0.035, 0.060 * k], [r - 0.075, 0.052 * k], [r - 0.075, -0.052 * k]], on, 56),
		turned([[0.0, -0.11 * k], [0.095 * k, -0.11 * k], [0.10 * k, -0.10 * k], [0.13 * k, -0.045 * k], [0.13 * k, 0.045 * k], [0.10 * k, 0.10 * k], [0.095 * k, 0.11 * k], [0.0, 0.11 * k]], on, 24)]
	for i in spokes:
		var a := TAU * i / spokes
		var d := Vector3(cos(a), sin(a), 0)
		for s: float in [-1.0, 1.0]:
			out.append(strut(d * 0.10 * k + Vector3(0, 0, 0.055 * k * s), d * (r - 0.05) + Vector3(0, 0, 0.028 * k * s), 0.055 * k, 0.014, Vector3(0, 0, 1)))
	return out


## The winding engine: the great wheel and a drum of rope on one axle (z),
## between two trestles. Its origin is on the floor under the axle.
static func winch(p: LiveSet, up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Winch"
	up.add_child(n)
	var high := 1.12
	var m := []
	for e: Array in wheel(0.95):
		m.append([e[0], Transform3D(Basis(Vector3.BACK, 0.2), Vector3(0, high, -0.62)) * (e[1] as Transform3D)])
	m.append(round_bar(Vector3(0, high, -0.95), Vector3(0, high, 0.98), 0.042, 16))
	for z: float in [-0.36, 0.56]:
		m.append(turned([[0.05, -0.012], [0.42, -0.012], [0.425, 0.0], [0.42, 0.012], [0.05, 0.012]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, high, z)), 40))
		for i in 6:
			var a := TAU * i / 6.0
			m.append(rivet(Vector3(cos(a) * 0.37, high + sin(a) * 0.37, z + (0.012 if z > 0.0 else -0.012)), Vector3(0, 0, signf(z)), 0.016))
	# the ratchet, and the crank a man could turn it with
	m.append(turned([[0.0, -0.02], [0.16, -0.02], [0.17, 0.0], [0.16, 0.02], [0.0, 0.02]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, high, 0.68)), 24))
	for i in 14:
		var a := TAU * i / 14.0
		m.append(bar(Vector3(0.035, 0.022, 0.036), Vector3(cos(a) * 0.178, high + sin(a) * 0.178, 0.68), Vector3(0, 0, rad_to_deg(a) + 28.0)))
	m.append(strut(Vector3(0, high, 0.955), Vector3(0.29, high - 0.31, 0.955), 0.05, 0.016, Vector3.BACK))
	m.append(round_bar(Vector3(0.28, high - 0.30, 0.95), Vector3(0.28, high - 0.30, 1.20), 0.018))
	# two trestles with iron over the axle
	for z: float in [-0.80, 0.82]:
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * 0.52, -0.02, z)
			var b := Vector3(s * 0.07, high + 0.02, z)
			var way := (b - a).normalized()
			board(n, Vector3(a.distance_to(b), 0.13, 0.13), Transform3D(Basis(way, way.cross(Vector3.BACK), Vector3.BACK), (a + b) * 0.5), 121 + int(s), 0.5)
		board(n, Vector3(1.30, 0.13, 0.15), at(Vector3(0, 0.045, z)), 123, 0.8)
		board(n, Vector3(0.62, 0.05, 0.10), at(Vector3(0, 0.55, z + signf(z) * 0.09)), 124, 0.4)
		m.append(bar(Vector3(0.21, 0.018, 0.12), Vector3(0, high + 0.062, z)))
		for s: float in [-1.0, 1.0]:
			m.append(bar(Vector3(0.018, 0.20, 0.12), Vector3(s * 0.10, high - 0.03, z)))
	join(n, m, iron())
	# the rope on the drum, wound round and round
	var line := [[0.20, -0.345]]
	for i in 26:
		var z := lerpf(-0.340, 0.535, i / 25.0)
		line.append([0.262, z])
		line.append([0.279, z + 0.0085])
		line.append([0.279, z + 0.0175])
		line.append([0.262, z + 0.0260])
	line.append([0.20, 0.545])
	var drum := VetKit.lathe(n, line, rope(), Vector3(0, high, 0), 30)
	drum.rotation.x = PI * 0.5
	drum.position.z = 0.0
	return n


# ================================================================ pipes

## A round pipe through those points.
static func tube(pts: Array, r: float, round_ := 24) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		var go := ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var x := go.cross(Vector3.UP).normalized()
		var y := x.cross(go)
		for k in round_ + 1:
			var a := TAU * k / round_
			var out := x * cos(a) + y * sin(a)
			st.set_normal(out)
			st.set_uv(Vector2(float(k) / round_, i))
			st.add_vertex((pts[i] as Vector3) + out * r)
	for i in pts.size() - 1:
		for k in round_:
			var a := i * (round_ + 1) + k
			for j: int in [a, a + 1, a + round_ + 1, a + 1, a + round_ + 2, a + round_ + 1]:
				st.add_index(j)
	return st.commit()


## Where two lengths of it meet: two collars with bolts round them.
static func flange(p: Vector3, go: Vector3, r: float) -> Array:
	var y := go.normalized()
	var x := y.cross(Vector3.UP).normalized()
	var b := Basis(x, y, x.cross(y))
	var out := [turned([[r - 0.01, -0.030], [r + 0.030, -0.030], [r + 0.034, -0.026], [r + 0.034, -0.004], [r + 0.030, -0.001], [r + 0.030, 0.001], [r + 0.034, 0.004], [r + 0.034, 0.026], [r + 0.030, 0.030], [r - 0.01, 0.030]], Transform3D(b, p), 32)]
	var many := 10 if r > 0.2 else 7
	for i in many:
		var a := TAU * i / many + 0.2
		var o := b * Vector3(cos(a), 0, sin(a))
		for s: float in [-1.0, 1.0]:
			out.append(rivet(p + o * (r + 0.016) + y * s * 0.031, y * s, 0.009))
	return out


## An end that was closed: a plate on the last collar.
static func lid(p: Vector3, out: Vector3, r: float) -> Array:
	var y := out.normalized()
	var x := y.cross(Vector3.UP).normalized()
	return [turned([[0.0, 0.052], [r * 0.5, 0.050], [r + 0.028, 0.046], [r + 0.032, 0.042], [r + 0.032, 0.030], [0.0, 0.028]], Transform3D(Basis(x, y, x.cross(y)), p), 32)]


## A valve in a pipe: a fat body, and a wheel on a spindle that looks `out`.
static func valve(up: Node3D, p: Vector3, go: Vector3, out: Vector3, r: float) -> void:
	var y := go.normalized()
	var x := y.cross(Vector3.UP).normalized()
	var parts := [turned([[r, -0.26], [r + 0.03, -0.24], [r + 0.06, -0.12], [r + 0.075, 0.0], [r + 0.06, 0.12], [r + 0.03, 0.24], [r, 0.26]], Transform3D(Basis(x, y, x.cross(y)), p), 32)]
	parts.append_array(flange(p + y * 0.27, y, r))
	parts.append_array(flange(p - y * 0.27, y, r))
	var o := (out + Vector3.UP * 1.3).normalized()
	var tip := p + o * (r + 0.30)
	parts.append(round_bar(p, tip, 0.020, 12))
	parts.append(round_bar(p, p + o * (r + 0.14), 0.045, 16))
	var a := o.cross(y).normalized()
	for i in 20:
		var u := TAU * i / 20.0
		var v := TAU * (i + 1) / 20.0
		parts.append(round_bar(tip + (y * cos(u) + a * sin(u)) * 0.13, tip + (y * cos(v) + a * sin(v)) * 0.13, 0.012, 8))
	for i in 4:
		var u := TAU * i / 4.0 + 0.3
		parts.append(strut(tip, tip + (y * cos(u) + a * sin(u)) * 0.13, 0.022, 0.009, o))
	join(up, parts, iron())



static func rope() -> Material:
	return LiveSet.worn(Color("2c2a27"), 0.18, 1.0, 0.72, 0.35, 0.0)


# ================================================================ the crates

const CRATE := Vector3(1.95, 0.50, 0.62)

## A long crate that was packed for a man's whole kit. Its long side is x.
## lid: 0 none, 1 half over it.
static func crate(p: LiveSet, up: Node3D, seed_v: int, lid := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Crate"
	up.add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var c := CRATE
	for i in 3:
		board(n, Vector3(c.x - 0.04, 0.022, 0.196), at(Vector3(0, 0.055, (i - 1) * 0.20)), 131 + i, 0.15)
	for x: float in [-0.70, 0.0, 0.70]:
		board(n, Vector3(c.z, 0.045, 0.075), at(Vector3(x, 0.022, 0), Vector3(0, 90, 0)), 134, 0.5)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			board(n, Vector3(c.x, 0.022, 0.212), flat(Vector3(0, 0.172 + i * 0.219, s * (c.z * 0.5 - 0.011)), Vector3(0, 0, s), r.randf_range(-0.4, 0.4)), 135 + i + (2 if s > 0.0 else 0), 0.12)
			board(n, Vector3(c.z - 0.05, 0.022, 0.212), at(Vector3(s * (c.x * 0.5 - 0.030), 0.172 + i * 0.219, 0), Vector3(90, 90, 0)), 139 + i, 0.12)
		for x: float in [-0.70, 0.70]:
			board(n, Vector3(0.46, 0.020, 0.075), flat(Vector3(x, 0.270, s * (c.z * 0.5 + 0.0105)), Vector3(0, 0, s), 90.0), 141, 0.12)
		for z: float in [-1.0, 1.0]:
			board(n, Vector3(0.42, 0.038, 0.038), at(Vector3(s * (c.x * 0.5 - 0.062), 0.278, z * (c.z * 0.5 - 0.042)), Vector3(0, 0, 90)), 142, 0.1)
		# a rope handle at each end
		var pts := []
		for i in 7:
			var k := i / 6.0
			pts.append(Vector3(s * (c.x * 0.5 - 0.018 + 0.055 * sin(k * PI)), 0.335 - 0.075 * sin(k * PI), lerpf(-0.085, 0.085, k)))
		p.cable(pts, 0.0085, rope(), n, 0.02)
	var nails := []
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.70, 0.70]:
			for y: float in [0.11, 0.23, 0.33, 0.45]:
				nails.append(rivet(Vector3(x + 0.012 * sin(y * 50.0), y, s * (c.z * 0.5 + 0.021)), Vector3(0, 0, s), 0.0048))
	join(n, nails, iron())
	_cog(n, Vector3(0.0, 0.282, c.z * 0.5 + 0.0016), 0.105)
	marks(n, letters("38-%02d" % seed_v, 0.066, 0.0), 0.011, brush(Color("20262c"), 0.20), func(q: Vector2) -> Array:
		return [Vector3(0.355 + q.x, 0.300 - q.y, c.z * 0.5 + 0.0016), Vector3.BACK])
	straw(n, Vector2(c.x - 0.22, c.z - 0.14), 0.16, 640, seed_v * 7).position = Vector3(0, 0.066, 0)
	# some of it hangs over the edge
	straw(n, Vector2(0.5, 0.16), 0.05, 90, seed_v * 7 + 1).position = Vector3(r.randf_range(-0.6, 0.6), c.y - 0.008, c.z * 0.5 - 0.01)
	if lid > 0:
		lid_(n).transform = at(Vector3(r.randf_range(-0.1, 0.1), c.y + 0.014, -0.20), Vector3(-6.0, r.randf_range(-9.0, 9.0), 0))
	return n


## What was nailed over it: three boards on two battens.
static func lid_(up: Node3D) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	for i in 3:
		board(n, Vector3(CRATE.x, 0.022, 0.198), at(Vector3(0.01 * (i - 1), 0, (i - 1) * 0.205)), 131 + i, 0.12)
	for x: float in [-0.62, 0.62]:
		board(n, Vector3(CRATE.z - 0.04, 0.022, 0.075), at(Vector3(x, 0.022, 0), Vector3(0, 90, 0)), 141, 0.12)
	return n


## The Republic's wheel, sprayed through a tin plate.
static func _cog(up: Node3D, mid: Vector3, r: float) -> void:
	var lines := []
	var ring := PackedVector2Array()
	for i in 37:
		ring.append(Vector2.from_angle(TAU * i / 36.0) * r * 0.80)
	lines.append(ring)
	for i in 8:
		var d := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
		lines.append(PackedVector2Array([d * r * 0.36, d * r * 0.55, d * r * 0.74]))
	marks(up, lines, r * 0.17, brush(Color("20262c"), 0.20), func(p: Vector2) -> Array:
		return [mid + Vector3(p.x, -p.y, 0), Vector3.BACK])
	var hub := PackedVector2Array()
	for i in 19:
		hub.append(Vector2.from_angle(TAU * i / 18.0) * r * 0.24)
	marks(up, [hub], r * 0.20, brush(Color("20262c"), 0.20), func(p: Vector2) -> Array:
		return [mid + Vector3(p.x, -p.y, 0), Vector3.BACK])
