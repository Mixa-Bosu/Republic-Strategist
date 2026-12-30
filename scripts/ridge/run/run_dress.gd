class_name RunDress
extends RefCounted
## What stands about in the trenches on Rook's way and in their dugouts:
## ladders, tables, bunks, a stove, shelves, chalk on boards. The wood is
## RunTimber's, so it's cut into pieces like the rest of it.

const RUNG := 0.30
const IN := RunDugout.LIT

static var _made := {}


# ================================================================ wood

## An assault ladder, its foot at the origin, the rungs towards +z.
static func ladder(high: float, seed_v := 3) -> ArrayMesh:
	var key := "ladder%.2f_%d" % [high, seed_v]
	if _made.has(key):
		return _made[key]
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var long := high + r.randf_range(-0.03, 0.03)
		st.append_from(RunTimber.plank(Vector3(snappedf(long, 0.02), 0.046, 0.068), 91 + int(s), 0.5), 0,
			Transform3D(Basis(Vector3.UP, r.randf_range(-0.01, 0.01)) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(s * 0.235, long * 0.5, 0.0)))
	for i in int(high / RUNG):
		st.append_from(RunTimber.plank(Vector3(0.57, 0.030, 0.056), 95 + r.randi() % 4, 0.75), 0,
			Transform3D(Basis(Vector3.BACK, r.randf_range(-0.03, 0.03)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(r.randf_range(-0.012, 0.012), (i + 0.75) * RUNG, 0.034)))
	var m := st.commit()
	m.surface_set_material(0, RunTimber.skin("plank"))
	_made[key] = m
	return m


static func _p(w: RunTimber, at: Transform3D, size: Vector3, where: Vector3, turn := Vector3.ZERO, seed_v := 1, dirt := 0.3, lit := IN) -> void:
	var p := RunTimber.plank(size, seed_v, dirt)
	w.put(p if lit > 0.99 else RunTimber.inside(p, lit), at * Transform3D(Basis.from_euler(turn), where))


## Planks on two trestles; at: the middle of it on the floor, long along x.
static func table(w: RunTimber, at: Transform3D, size: Vector3, seed_v := 1, lit := IN) -> void:
	var n := maxi(2, roundi(size.z / 0.19))
	for i in n:
		_p(w, at, Vector3(size.x, 0.034, size.z / n - 0.006), Vector3(0.012 * ((i * 7 + seed_v) % 3 - 1), size.y - 0.017, (i + 0.5) * size.z / n - size.z * 0.5), Vector3.ZERO, 101 + (i + seed_v) % 5, 0.3, lit)
	for s: float in [-1.0, 1.0]:
		var x := s * (size.x * 0.5 - 0.22)
		_p(w, at, Vector3(size.z - 0.06, 0.07, 0.06), Vector3(x, size.y - 0.07, 0), Vector3(0, PI * 0.5, 0), 107, 0.3, lit)
		for z: float in [-1.0, 1.0]:
			_p(w, at, Vector3(size.y - 0.06, 0.055, 0.07), Vector3(x, (size.y - 0.06) * 0.5, z * (size.z * 0.5 - 0.10)), Vector3(z * -0.10, 0, PI * 0.5), 108 + int(z), 0.5, lit)
		_p(w, at, Vector3(size.z - 0.16, 0.04, 0.07), Vector3(x, size.y * 0.33, 0), Vector3(0, PI * 0.5, 0), 111, 0.5, lit)


static func bench(w: RunTimber, at: Transform3D, long: float, lit := IN) -> void:
	_p(w, at, Vector3(long, 0.045, 0.24), Vector3(0, 0.43, 0), Vector3.ZERO, 113, 0.4, lit)
	for s: float in [-1.0, 1.0]:
		_p(w, at, Vector3(0.41, 0.05, 0.22), Vector3(s * (long * 0.5 - 0.18), 0.205, 0), Vector3(0, 0, PI * 0.5 + s * 0.06), 114, 0.5, lit)


## Beds one over the other in a frame of poles, the pillows towards -x.
## Returns where each of them is: the middle of its boards.
static func bunk(w: RunTimber, at: Transform3D, levels: Array, seed_v := 1, lit := IN) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var tall: float = float(levels[-1]) + 0.42
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			w.put(RunTimber.inside(RunTimber.log_(tall, 0.042, 121 + (seed_v + int(x + z)) % 3), lit), at * Transform3D(Basis(Vector3.UP, x * 2.0 + z), Vector3(x * 0.98, 0, z * 0.37)))
	for i in levels.size():
		var y: float = levels[i]
		for z: float in [-1.0, 1.0]:
			_p(w, at, Vector3(2.02, 0.03, 0.11), Vector3(0, y - 0.03, z * 0.405), Vector3(PI * 0.5, 0, 0.004 * ((seed_v + i) % 3 - 1)), 125 + (seed_v + i) % 3, 0.3, lit)
		for k in 9:
			_p(w, at, Vector3(0.78, 0.022, 0.13), Vector3((k - 4) * 0.225, y - 0.055, 0), Vector3(0, PI * 0.5, 0), 129 + k % 3, 0.3, lit)
		out.append(at * Transform3D(Basis.IDENTITY, Vector3(0, y - 0.044, 0)))
	return out


static func shelf(w: RunTimber, at: Transform3D, wide: float, ys: Array, lit := IN) -> void:
	for s: float in [-1.0, 1.0]:
		_p(w, at, Vector3(float(ys[-1]) + 0.30, 0.03, 0.22), Vector3(s * wide * 0.5, (float(ys[-1]) + 0.30) * 0.5, 0), Vector3(0, 0, PI * 0.5), 133, 0.4, lit)
	for i in ys.size():
		_p(w, at, Vector3(wide - 0.03, 0.026, 0.23), Vector3(0, ys[i], 0), Vector3(0, 0, 0.003 * (i % 3 - 1)), 134 + i % 3, 0.3, lit)


# ================================================================ a bed

const CLOTH := "
shader_type spatial;
render_mode cull_disabled;
// A sack of straw, a grey blanket or a bandage: a photograph of coarse weave,
// two stripes near its hem, dirt.
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 wool = vec3(0.245, 0.215, 0.175);
uniform vec3 band = vec3(0.17, 0.10, 0.085);
uniform float stripes = 1.0;
uniform float fine = 9.0;
uniform float lit = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float pile = dot(texture(weave, UV * fine).rgb, vec3(0.333));
	float d = dot(texture(grime, wp.xz * 0.6 + wp.yy * 0.4).rgb, vec3(0.333));
	float s = smoothstep(0.02, 0.03, UV.x) * (1.0 - smoothstep(0.075, 0.085, UV.x)) + smoothstep(0.10, 0.105, UV.x) * (1.0 - smoothstep(0.12, 0.125, UV.x));
	vec3 c = mix(wool, band, s * stripes) * (0.62 + 0.75 * pile) * (0.72 + 0.55 * d) * COLOR.r;
	ALBEDO = c;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + (pile - 0.5) * 2.0 * vec3(dFdx(pile), dFdy(pile), 0.0));
	ROUGHNESS = 0.97;
	SPECULAR = 0.12;
	RIM = 0.25;
	RIM_TINT = 0.7;
	AO = lit;
}
"
const STRAW := Vector3(0.33, 0.29, 0.21)
const WOOLS := [Vector3(0.245, 0.215, 0.175), Vector3(0.20, 0.21, 0.20), Vector3(0.27, 0.225, 0.165), Vector3(0.19, 0.20, 0.23)]


static func cloth(col: Vector3, stripes := 0.0, lit := IN, fine := 9.0) -> ShaderMaterial:
	var key := "cloth%s%.1f%.2f%.1f" % [col, stripes, lit, fine]
	if not _made.has(key):
		_made[key] = CineKit.shader_mat(CLOTH, {"weave": load("res://assets/models/poncho_weave.png"), "grime": load(LiveSet.GRIME), "wool": col, "band": col * Vector3(0.62, 0.45, 0.45), "stripes": stripes, "lit": lit, "fine": fine})
	return _made[key]


## A sheet nu x nv, at.call(u, v) -> Vector3, both 0 to 1. Its colour is
## darker where shade.call(u, v) is lower.
static func sheet(nu: int, nv: int, at: Callable, mat: Material, uv := Vector2.ONE, shade := Callable()) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var c := float(shade.call(u, v)) if shade.is_valid() else 1.0
			st.set_color(Color(c, c, c))
			st.set_uv(Vector2(u, v) * uv)
			st.add_vertex(at.call(u, v))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			for k: int in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	return m


## A sack of straw with somebody's hollow in it, a pillow, and a blanket: folded
## back to the foot of it as by a man who has just got up, or laid out flat.
static func bedding(up: Node3D, at: Transform3D, seed_v: int, folded := true, lit := IN) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.transform = at
	var f := FastNoiseLite.new()
	f.seed = seed_v
	f.frequency = 1.0
	var half := Vector2(0.93, 0.335)
	# how high the straw is
	var straw := func(x: float, z: float) -> float:
		var e := minf(half.x - absf(x), half.y - absf(z))
		var side := sqrt(clampf(1.0 - pow(1.0 - clampf(e / 0.075, 0.0, 1.0), 2.0), 0.0, 1.0))
		var lump := 0.016 * f.get_noise_2d(x * 3.1, z * 3.1) + 0.007 * f.get_noise_2d(x * 9.0, z * 9.0)
		return side * (0.105 + lump - 0.030 * exp(-pow(z / 0.20, 2.0) - pow((x - 0.05) / 0.55, 2.0)))
	var edged := func(u: float, a: float) -> float:
		# (closer together near the rim, or it is cut off square)
		var k := u * 2.0 - 1.0
		return signf(k) * (1.0 - pow(1.0 - absf(k), 1.6)) * a
	n.add_child(sheet(46, 22, func(u: float, v: float) -> Vector3:
		var x: float = edged.call(u, half.x)
		var z: float = edged.call(v, half.y)
		return Vector3(x, straw.call(x, z), z), cloth(STRAW, 0.0, lit, 7.0), Vector2(1.0, 0.4)))
	# the pillow, with a dent
	var mid := Vector3(-0.70, 0.0, 0.02)
	n.add_child(sheet(20, 24, func(u: float, v: float) -> Vector3:
		var a := u * 2.0 - 1.0
		var b := v * 2.0 - 1.0
		var x := signf(a) * (1.0 - pow(1.0 - absf(a), 1.5)) * 0.155
		var z := signf(b) * (1.0 - pow(1.0 - absf(b), 1.5)) * 0.245
		var e := (1.0 - pow(absf(a), 5.0)) * (1.0 - pow(absf(b), 6.0))
		var y := 0.10 * sqrt(clampf(e, 0.0, 1.0)) - 0.042 * exp(-(x * x) / 0.008 - (z * z) / 0.014) + 0.008 * f.get_noise_2d(x * 14.0, z * 14.0)
		return mid + Vector3(x, float(straw.call(mid.x + x, mid.z + z)) - 0.012 + y, z), cloth(STRAW * 1.18, 0.0, lit, 5.0), Vector2(0.4, 0.5)))
	# the blanket: over the foot half, its edge turned back in two folds
	var from := 0.10 if folded else -0.50
	var wool: Vector3 = WOOLS[seed_v % WOOLS.size()]
	for layer in (3 if folded else 1):
		var x0 := from + layer * 0.035
		var x1 := half.x + 0.05 if layer == 0 else from + 0.40 + layer * 0.03
		var lift := 0.012 + layer * 0.024
		n.add_child(sheet(40, 44, func(u: float, v: float) -> Vector3:
			var x := lerpf(x0, x1, u) + 0.018 * f.get_noise_2d(v * 3.0, layer * 5.0)
			var w := (v * 2.0 - 1.0) * (0.50 - 0.02 * layer)
			var z := clampf(w, -half.y - 0.018, half.y + 0.018)
			var over := absf(w) - absf(z)
			var y := float(straw.call(clampf(x, -half.x + 0.03, half.x - 0.03), clampf(z, -half.y + 0.02, half.y - 0.02))) + lift
			# (rounded where it's turned over, wrinkled across)
			var turn := smoothstep(0.0, 0.07, u) if folded else 1.0
			y -= (1.0 - sqrt(turn)) * 0.030
			y += (0.010 + 0.004 * layer) * f.get_noise_2d(x * 7.0 + layer * 9.0, z * 4.0) + 0.006 * sin(x * 46.0 + 4.0 * f.get_noise_2d(z * 5.0, x * 2.0)) * smoothstep(0.0, 0.2, u)
			if x > half.x - 0.02:
				y -= (x - half.x + 0.02) * 1.4
			z += signf(w) * 0.015 * f.get_noise_2d(x * 6.0, 3.0) * smoothstep(0.0, 0.05, over)
			return Vector3(minf(x, half.x + 0.03), y - over * 1.15, z), cloth(wool, 1.0, lit), Vector2(1.0, 1.2),
			func(u: float, _v: float) -> float: return 0.55 + 0.45 * smoothstep(0.0, 0.05, u)))
	return n


# ================================================================ tin

## A stove made out of a drum, a pipe up through the roof, a fire that has
## burned down. at: on the floor, its door towards +z.
static func stove(p: LiveSet, up: Node3D, at: Transform3D, roof: float) -> Dictionary:
	var n := Node3D.new()
	n.name = "Stove"
	up.add_child(n)
	n.transform = at
	var iron := LiveSet.worn(Color("2d2a27"), 0.7, 1.0, 0.7, 0.35, 0.2)
	var parts := [
		p.lathe([[0.0, 0.17], [0.225, 0.17], [0.235, 0.185], [0.235, 0.21], [0.222, 0.225], [0.222, 0.42], [0.232, 0.43], [0.232, 0.45], [0.222, 0.46], [0.222, 0.66], [0.236, 0.672], [0.236, 0.69], [0.20, 0.70], [0.0, 0.70]], iron, Vector3.ZERO, 0.0, 360.0, 36, n),
		p.lathe([[0.062, 0.70], [0.062, 0.72], [0.052, 0.72], [0.052, 1.22], [0.057, 1.22], [0.057, 1.26], [0.052, 1.26], [0.052, roof + 0.7]], iron, Vector3(0, 0, -0.08), 0.0, 360.0, 20, n)]
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		p.rod(Vector3(sin(a) * 0.17, 0.19, cos(a) * 0.17), Vector3(sin(a) * 0.22, 0.0, cos(a) * 0.22), 0.014, iron, n)
	# its door, ajar, and what glows behind it
	var hot := CineKit.shader_mat(LiveSet.PANE, {"glow": Vector3(1.0, 0.36, 0.10), "power": 0.75})
	var mouth := p.box(Vector3(0.15, 0.10, 0.012), Vector3(0, 0.33, 0.219), hot, n)
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 5:
		p.rod(Vector3(-0.07 + i * 0.035, 0.275, 0.232), Vector3(-0.07 + i * 0.035, 0.385, 0.232), 0.0055, iron, n)
	for y: float in [0.272, 0.388]:
		p.rod(Vector3(-0.09, y, 0.230), Vector3(0.09, y, 0.230), 0.010, iron, n)
	for x: float in [-0.085, 0.085]:
		p.rod(Vector3(x, 0.268, 0.230), Vector3(x, 0.392, 0.230), 0.010, iron, n)
	var l := ShipKit.lamp(n, Vector3(0, 0.33, 0.36), Color("ff6a2a"), 0.55, 2.6, false)
	return {"node": n, "light": l, "hot": hot, "parts": parts}


## An empty tin, its lid bent up.
static func tin(p: LiveSet, up: Node3D, at: Transform3D, r := 0.037, high := 0.105) -> Node3D:
	var n := Node3D.new()
	up.add_child(n)
	n.transform = at
	var mat := LiveSet.worn(Color("8d8674"), 0.4, 1.0, 0.45, 0.5, 0.0)
	p.lathe([[0.0, 0.004], [r * 0.96, 0.0], [r, 0.004], [r, high * 0.3], [r * 0.97, high * 0.33], [r, high * 0.36], [r, high * 0.62], [r * 0.97, high * 0.65], [r, high * 0.68], [r, high], [r * 0.93, high], [r * 0.92, 0.008], [0.0, 0.008]], mat, Vector3.ZERO, 0.0, 360.0, 22, n)
	return n


# ================================================================ chalk

const STROKES := {
	"0": [[0.5, 0.0, 0.12, 0.2, 0.05, 0.5, 0.15, 0.82, 0.5, 1.0, 0.86, 0.8, 0.95, 0.5, 0.86, 0.18, 0.5, 0.0]],
	"1": [[0.25, 0.22, 0.55, 0.0, 0.52, 1.0]],
	"2": [[0.10, 0.22, 0.28, 0.03, 0.62, 0.0, 0.88, 0.20, 0.80, 0.45, 0.42, 0.74, 0.08, 1.0, 0.95, 0.96]],
	"3": [[0.12, 0.08, 0.60, 0.0, 0.88, 0.20, 0.72, 0.42, 0.40, 0.48, 0.78, 0.54, 0.95, 0.78, 0.66, 1.0, 0.10, 0.94]],
	"4": [[0.62, 0.0, 0.08, 0.64, 0.98, 0.62], [0.66, 0.34, 0.64, 1.0]],
	"5": [[0.88, 0.02, 0.22, 0.0, 0.16, 0.42, 0.56, 0.38, 0.90, 0.60, 0.80, 0.92, 0.42, 1.0, 0.08, 0.90]],
	"6": [[0.78, 0.0, 0.34, 0.28, 0.10, 0.66, 0.26, 0.96, 0.62, 1.0, 0.90, 0.78, 0.70, 0.54, 0.38, 0.54, 0.13, 0.74]],
	"7": [[0.06, 0.04, 0.94, 0.0, 0.42, 1.0], [0.30, 0.52, 0.80, 0.49]],
	"8": [[0.80, 0.14, 0.50, 0.0, 0.18, 0.16, 0.30, 0.40, 0.70, 0.56, 0.90, 0.80, 0.52, 1.0, 0.12, 0.82, 0.30, 0.56, 0.68, 0.40, 0.80, 0.14]],
	"9": [[0.88, 0.24, 0.55, 0.0, 0.14, 0.16, 0.22, 0.46, 0.60, 0.50, 0.88, 0.24, 0.80, 0.62, 0.56, 1.0]],
	"/": [[0.90, 0.0, 0.10, 1.0]],
	"-": [[0.10, 0.5, 0.90, 0.48]],
	"x": [[0.05, 0.10, 0.95, 0.95], [0.92, 0.05, 0.08, 1.0]],
	"|": [[0.5, 0.0, 0.48, 1.0]],
}
const CHALK := "
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 col = vec3(0.78, 0.76, 0.70);
uniform float lit = 1.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float g = dot(texture(grime, at.xy * 3.1).rgb, vec3(0.333)) * 0.55 + dot(texture(grime, at.xy * 11.0 + 0.3).rgb, vec3(0.333)) * 0.75;
	float edge = 1.0 - pow(abs(UV.y * 2.0 - 1.0), 3.0);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = clamp(edge * smoothstep(0.24, 0.42, g) * 0.92, 0.0, 1.0);
	EMISSION = col * 0.12 * lit;
	AO = lit;
}
"


## Figures somebody drew on a board with a lump of chalk: `tall` metres high,
## their middle at the origin, to be read from +z.
static func chalk(text: String, tall: float, seed_v := 1, lit := 1.0, col := Vector3(0.78, 0.76, 0.70)) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := tall * 0.58
	var x0 := -(text.length() * wide + (text.length() - 1) * tall * 0.16) * 0.5
	for ch in text:
		for s: Array in STROKES.get(ch, []):
			var c := Curve2D.new()
			var pts := PackedVector2Array()
			for i in range(0, s.size(), 2):
				pts.append(Vector2(x0 + float(s[i]) * wide, (0.5 - float(s[i + 1])) * tall) + Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * tall * 0.022)
			for i in pts.size():
				var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.17
				c.add_point(pts[i], -d, d)
			c.bake_interval = tall * 0.05
			var run := c.get_baked_points()
			var thick := tall * 0.052 * r.randf_range(0.9, 1.25)
			for i in run.size() - 1:
				var a := run[i]
				var b := run[i + 1]
				var n0 := (run[mini(i + 1, run.size() - 1)] - run[maxi(i - 1, 0)]).normalized().orthogonal() * thick
				var n1 := (run[mini(i + 2, run.size() - 1)] - run[i]).normalized().orthogonal() * thick
				for v: Array in [[a - n0, 0.0], [b - n1, 0.0], [a + n0, 1.0], [a + n0, 1.0], [b - n1, 0.0], [b + n1, 1.0]]:
					var q: Vector2 = v[0]
					st.set_normal(Vector3(0, 0, 1))
					st.set_uv(Vector2(float(i) / run.size(), v[1]))
					st.add_vertex(Vector3(q.x, q.y, 0.0))
		x0 += wide + tall * 0.16
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = CineKit.shader_mat(CHALK, {"grime": load(LiveSet.GRIME), "lit": lit, "col": col})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# ================================================================ what is under a roof

static var _dims := {}
static var _grey := {}

## So much of the light off the sky gets to that thing, and no more.
static func dim(n: Node, lit := IN) -> void:
	for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if not m is MeshInstance3D or (m as MeshInstance3D).mesh == null:
			continue
		var mi := m as MeshInstance3D
		if mi.material_override != null:
			mi.material_override = dimmed(mi.material_override, lit)
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat != null:
				mi.set_surface_override_material(i, dimmed(mat, lit))


static func dimmed(m: Material, lit: float) -> Material:
	var key := "%d %.2f" % [m.get_instance_id(), lit]
	if _dims.has(key):
		return _dims[key]
	var out := m.duplicate() as Material
	if out is BaseMaterial3D:
		var b := out as BaseMaterial3D
		if b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			if not _grey.has(lit):
				var im := Image.create(4, 4, false, Image.FORMAT_L8)
				im.fill(Color(lit, lit, lit))
				_grey[lit] = ImageTexture.create_from_image(im)
			b.ao_enabled = true
			b.ao_light_affect = 0.0
			b.ao_texture = _grey[lit]
	elif out is ShaderMaterial and (out as ShaderMaterial).shader != null:
		var s := out as ShaderMaterial
		var code := s.shader.code
		if code.contains("uniform float lit "):
			s.set_shader_parameter("lit", lit)
		elif code.contains("void fragment() {") and not code.contains("AO =") and not code.contains("unshaded"):
			var also := "in " + str(s.shader.get_instance_id())
			if not _dims.has(also):
				var sh := Shader.new()
				sh.code = code.replace("void fragment() {", "uniform float lit = 1.0;\nvoid fragment() {\n\tAO = lit;")
				_dims[also] = sh
			s.shader = _dims[also]
			s.set_shader_parameter("lit", lit)
	_dims[key] = out
	return out


# ================================================================ fewer things to draw

## Everything under there that never moves becomes one mesh for every few metres
## and every paint. leave: nodes that stay as they are.
static func melt(up: Node3D, cell := 9.0, leave := {}) -> void:
	var piles := {}
	var gone := {}
	var next: Array[Node] = [up]
	var home := up.global_transform.affine_inverse() if up.is_inside_tree() else Transform3D.IDENTITY
	while not next.is_empty():
		var n: Node = next.pop_back()
		if leave.has(n) or n is TrooperRig or n is DroidRig or n is BoneAttachment3D or n is Node3D and not (n as Node3D).visible or n.has_meta("ground"):
			continue
		next.append_array(n.get_children())
		var m := n as MeshInstance3D
		if m == null or not m.mesh is ArrayMesh and not m.mesh is PrimitiveMesh or m.skin != null or m.transparency > 0.0 or m.material_overlay != null or m.get_script() != null:
			continue
		var x := home * m.global_transform if m.is_inside_tree() else _place_of(m, up)
		if x.basis.determinant() <= 0.0:
			continue
		var paints := []
		for i in m.mesh.get_surface_count():
			paints.append(m.material_override if m.material_override != null else m.get_active_material(i))
		if paints.any(func(p: Material) -> bool: return not _solid(p)):
			continue
		var mid := (x * m.get_aabb()).get_center()
		for i in paints.size():
			# (append_from() loses the ones without an index once one with an index is in)
			var plain := m.mesh is ArrayMesh and (m.mesh as ArrayMesh).surface_get_array_index_len(i) == 0
			var key := [paints[i], m.cast_shadow, floori(mid.x / cell), floori(mid.z / cell), plain]
			if not piles.has(key):
				piles[key] = []
			piles[key].append([m.mesh, i, x])
		gone[m] = true
	for key: Array in piles:
		var all: Array = piles[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e: Array in all:
			st.append_from(e[0], e[1], e[2])
		var n := MeshInstance3D.new()
		n.mesh = st.commit()
		n.material_override = key[0]
		n.cast_shadow = key[1]
		up.add_child(n)
	for m: MeshInstance3D in gone:
		if m.get_child_count() == 0:
			m.get_parent().remove_child(m)
			m.free()
		else:
			m.mesh = null


static func _place_of(m: Node3D, up: Node3D) -> Transform3D:
	var x := m.transform
	var n := m.get_parent()
	while n != up and n is Node3D:
		x = (n as Node3D).transform * x
		n = n.get_parent()
	return x


static func _solid(p: Material) -> bool:
	if p is BaseMaterial3D:
		var b := p as BaseMaterial3D
		return b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and b.next_pass == null and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
	if p is ShaderMaterial and p.next_pass == null and (p as ShaderMaterial).shader != null:
		var code := (p as ShaderMaterial).shader.code
		return not code.contains("ALPHA") and not code.contains("instance uniform") and not code.contains("unshaded")
	return false


## Nothing is drawn that the fog has swallowed. far: metres.
static func out_of_sight(up: Node3D, far: float) -> void:
	for g: GeometryInstance3D in up.find_children("*", "GeometryInstance3D", true, false):
		if g is MireFog or g.has_meta("far") or g is CPUParticles3D or g.top_level:
			continue
		var size := g.get_aabb().size
		g.visibility_range_end = far + size.length() * 0.5
