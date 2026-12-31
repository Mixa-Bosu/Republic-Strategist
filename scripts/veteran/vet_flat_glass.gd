class_name VetFlatGlass
extends Node3D
## The great window in Odom's flat, and what becomes of it: whole, then with a
## small round hole in it that cracks run away from, then all of it comes in.
##
##   var g := VetFlatGlass.make(room, rng)          whole
##   g.hole()                                       the hole, and the first cracks
##   g.burst()                                      every pane at once, starting at the hole
##   VetFlatGlass.make(room, rng, true)             it's all on the floor already
##   g.tick(delta)
##
## The pieces are one mesh. Each knows where it hung, how fast it was thrown
## and when, and where it comes to lie; the shader does the flying, so a
## thousand of them cost nothing. A few stay in the frame.

const CLEAR := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, shadows_disabled; void fragment() { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0); ALBEDO = vec3(0.35, 0.5, 0.7) * (0.014 + 0.25 * f); }"

const CRACK := "shader_type spatial; render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled; uniform float grow = 0.0; uniform float shine = 1.0; const float SIZE = 1.9; float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 p = (UV - 0.5) * SIZE; p.y = -p.y; float r = length(p); float a = atan(p.y, p.x) / TAU + 0.5; float l = 0.0;
	for (int i = 0; i < 19; i++) {
		float f = float(i); float at0 = (f + 0.8 * h(f)) / 19.0;
		float bend = 0.0035 * sin(r * 12.0 + f * 3.0) + 0.0022 * sin(r * 41.0 + f);
		float d = abs(fract(a - at0 - bend + 0.5) - 0.5) * TAU * r;
		float len = min(0.92, (0.10 + 0.52 * h(f + 4.0)) * grow);
		l += smoothstep(0.0030, 0.0007, d) * smoothstep(len, len * 0.45, r) * smoothstep(0.012, 0.022, r);
	}
	float rings = 0.0;
	for (int k = 1; k < 5; k++) {
		float R = 0.055 * float(k) * float(k) * 0.55 + 0.03; float w = floor(a * 19.0);
		rings += smoothstep(0.003, 0.0008, abs(r - R * (0.85 + 0.35 * h(w + float(k) * 7.0)))) * step(0.35, h(w * 3.0 + float(k))) * smoothstep(float(k) * 0.3 - 0.1, float(k) * 0.3 + 0.1, grow);
	}
	float frost = smoothstep(0.075, 0.018, r) * 0.55; float rim = smoothstep(0.005, 0.0, abs(r - 0.014)); float in_hole = step(r, 0.013);
	ALBEDO = vec3(0.75, 0.88, 1.0) * (l * 0.9 + rings * 0.7 + frost + rim * 1.6) * (1.0 - in_hole) * min(1.0, grow * 4.0) * shine;
}"

## CUSTOM0: its middle, and a number of its own. CUSTOM1: how it's thrown, and
## when. CUSTOM2: how high what it lands on is, how fast it turns over, whether
## it goes at all, how far it slides. UV.x: how far from its edge (metres); UV2:
## how much its face and that edge catch of the light (most of them hardly any).
const FLY := "shader_type spatial; render_mode cull_disabled, depth_draw_never, shadows_disabled; uniform float t = 0.0; const float G = 9.8;
vec4 about(vec3 a, float r) { return vec4(a * sin(r * 0.5), cos(r * 0.5)); }
vec3 spun(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void vertex() {
	vec3 c = CUSTOM0.xyz; float s = CUSTOM0.w; vec3 v = CUSTOM1.xyz; float land = CUSTOM2.x;
	float a = max(0.0, t - CUSTOM1.w) * CUSTOM2.z;
	float th = (v.y + sqrt(max(0.0, v.y * v.y + 2.0 * G * max(c.y - land, 0.0)))) / G;
	float f = min(a, th); float on = max(0.0, a - th);
	vec3 at = c + vec3(v.x * f, v.y * f - 0.5 * G * f * f, v.z * f);
	float k = CUSTOM2.w * (1.0 - exp(-5.0 * on)) / 5.0;
	at.xz += v.xz * k;
	at.y += abs(sin(on * 11.0)) * exp(-on * 9.0) * 0.10 * fract(s * 7.0);
	vec3 axis = normalize(vec3(sin(s * 40.0), cos(s * 23.0), sin(s * 71.0 + 1.0)) + 1e-3);
	vec4 q0 = about(axis, CUSTOM2.y * f);
	float y = s * 90.0 + 2.5 * k; vec4 lay = vec4(0.7071, 0.0, 0.0, 0.7071); vec4 yaw = about(vec3(0.0, 1.0, 0.0), y);
	vec4 q1 = vec4(yaw.w * lay.xyz + lay.w * yaw.xyz + cross(yaw.xyz, lay.xyz), yaw.w * lay.w - dot(yaw.xyz, lay.xyz));
	if (dot(q0, q1) < 0.0) q1 = -q1;
	vec4 q = normalize(mix(q0, q1, smoothstep(0.0, 0.16, on)));
	vec3 off = VERTEX - c;
	VERTEX = at + spun(q, off); NORMAL = normalize(spun(q, vec3(0.0, 0.0, 1.0)));
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float w = max(0.004, fwidth(UV.x) * 1.1);
	float e = (1.0 - smoothstep(0.0, w, UV.x)) * clamp(0.004 / w + 0.45, 0.0, 1.0) * (0.25 + 0.75 * UV2.y);
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = vec3(0.55, 0.72, 0.86); ROUGHNESS = 0.06; SPECULAR = 0.9; METALLIC = 0.0;
	EMISSION = vec3(0.28, 0.46, 0.68) * (e * 0.8 + f * 0.25 + UV2.x * 0.14);
	ALPHA = clamp(0.09 + 0.65 * e + 0.33 * f + 0.28 * UV2.x, 0.0, 0.9);
}"

var broken := false
var age := -1.0                ## seconds since it came in
var _clear: Array[MeshInstance3D] = []
var _crack: MeshInstance3D
var _pieces: MeshInstance3D
var _grow := 0.0
var _hole := -1.0


static func make(up: Node3D, rng: RandomNumberGenerator, down := false) -> VetFlatGlass:
	var g := VetFlatGlass.new()
	g.name = "Glass"
	up.add_child(g)
	g._build(rng, down)
	return g


func _build(rng: RandomNumberGenerator, down: bool) -> void:
	broken = down
	var K := VetFlatKit
	var lo := K.SILL + 0.045
	var hi := K.TOP - 0.02
	if not down:
		for i in 3:
			var a: float = K.POSTS[i] + 0.03
			var b: float = K.POSTS[i + 1] - 0.03
			var n := VetKit.box(self, Vector3(b - a, hi - lo, 0.008), Vector3((a + b) / 2, (lo + hi) / 2, K.GLASS), CineKit.shader_mat(CLEAR))
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_clear.append(n)
		_crack = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.9, 1.9)
		_crack.mesh = q
		_crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crack.material_override = CineKit.shader_mat(CRACK)
		add_child(_crack)
		_crack.position = K.HOLE + Vector3(0, 0, 0.007)
		_crack.visible = false
	_pieces = MeshInstance3D.new()
	_pieces.mesh = _shatter(rng, down)
	_pieces.custom_aabb = AABB(Vector3(-3.6, -0.1, -3.3), Vector3(7.2, 2.9, 6.4))
	_pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pieces.material_override = CineKit.shader_mat(FLY)
	add_child(_pieces)
	_pieces.visible = down
	if down:
		age = 60.0
		_say("t", 60.0)


## Cut each pane into pieces that get bigger away from where it was hit.
func _shatter(rng: RandomNumberGenerator, down: bool) -> ArrayMesh:
	var K := VetFlatKit
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		st.set_custom_format(i, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var lo := K.SILL + 0.045
	var hi := K.TOP - 0.02
	for i in 3:
		var a: float = K.POSTS[i] + 0.03
		var b: float = K.POSTS[i + 1] - 0.03
		var rect := PackedVector2Array([Vector2(a, lo), Vector2(b, lo), Vector2(b, hi), Vector2(a, hi)])
		var c := Vector2(K.HOLE.x, K.HOLE.y) if i == 2 else Vector2(b - rng.randf_range(0.15, 0.5), rng.randf_range(1.1, 2.0))
		var rings := [0.015, 0.05, 0.11, 0.19, 0.30, 0.44, 0.62, 0.85, 1.15, 1.55, 2.1, 2.9]
		var many := 36
		var jig := []
		for r in rings.size():
			var row := []
			for k in many:
				row.append([rng.randf_range(-0.35, 0.35) * TAU / many, rng.randf_range(0.86, 1.14)])
			jig.append(row)
		for r in rings.size() - 1:
			var each := 3 if r < 2 else (2 if r < 6 else 1)
			for k in range(0, many, each):
				var poly := PackedVector2Array()
				for e in [[r, k], [r + 1, k], [r + 1, k + each], [r, k + each]]:
					var j: Array = jig[e[0]][e[1] % many]
					var ang: float = TAU * float(e[1]) / many + j[0]
					poly.append(c + Vector2(cos(ang), sin(ang)) * rings[e[0]] * float(j[1]))
				if each == 1 and rng.randf() < 0.4:      # (a corner off here and there)
					poly.remove_at(rng.randi() % 4)
				for got in Geometry2D.intersect_polygons(poly, rect):
					_piece(st, rng, got, rect, down)
	for i in 900:
		var r := pow(rng.randf(), 0.8) * 3.4
		var ang := rng.randf() * TAU
		var p := Vector2(clampf(K.HOLE.x + cos(ang) * r * 1.4, -3.35, 3.35), clampf(K.HOLE.y + sin(ang) * r * 0.5, lo, hi))
		var s := rng.randf_range(0.006, 0.022)
		var bit := PackedVector2Array()
		var a0 := rng.randf() * TAU
		for k in 3:
			bit.append(p + Vector2.from_angle(a0 + k * 2.09 + rng.randf_range(-0.5, 0.5)) * s)
		_piece(st, rng, bit, PackedVector2Array(), down)
	return st.commit()


func _piece(st: SurfaceTool, rng: RandomNumberGenerator, poly: PackedVector2Array, rect: PackedVector2Array, down: bool) -> void:
	if poly.size() < 3:
		return
	var K := VetFlatKit
	var mid := Vector2.ZERO
	for p in poly:
		mid += p
	mid /= poly.size()
	var c := Vector3(mid.x, mid.y, K.GLASS)
	var r := mid.distance_to(Vector2(K.HOLE.x, K.HOLE.y))
	var near := clampf(1.0 - r / 4.2, 0.0, 1.0)
	var v := Vector3(rng.randf_range(-0.7, 0.7) + (mid.x - K.HOLE.x) / (r + 0.3) * rng.randf_range(0.0, 1.5), rng.randf_range(-0.7, 1.7), lerpf(2.0, 5.2, near) * rng.randf_range(0.35, 1.3))
	var goes := 1.0
	if not rect.is_empty():
		var edge := minf(minf(mid.x - rect[0].x, rect[2].x - mid.x), minf(mid.y - rect[0].y, rect[2].y - mid.y))
		if edge < 0.13 and rng.randf() < 0.42:
			goes = 0.0
		elif rng.randf() < 0.16:
			v.z *= 0.22           # (some just drop on the sill)
	var slide := rng.randf_range(0.5, 1.7)
	# Where it comes down, so that it stays in the room and lies on what's there.
	var land := 0.007 + rng.randf() * 0.005
	for go in 2:
		var th := (v.y + sqrt(maxf(0.0, v.y * v.y + 19.6 * maxf(c.y - land, 0.0)))) / 9.8
		var to := Vector2(c.x + v.x * (th + slide / 5.0), c.z + v.z * (th + slide / 5.0))
		var over := maxf(absf(to.x) - 3.3, 0.0)
		if over > 0.0:
			v.x -= signf(to.x) * over / (th + slide / 5.0)
		if to.y > 2.75:
			v.z -= (to.y - 2.75) / (th + slide / 5.0)
		if go == 1:
			break
		var h := Vector2(c.x + v.x * th, c.z + v.z * th)
		if h.y < -2.72:
			land = K.SILL + 0.03
			slide = 0.0
		elif not down and h.distance_to(Vector2(K.TABLE.x, K.TABLE.z)) < 0.38:
			land = K.TABLE_TOP + 0.012
			slide = 0.0
		elif h.distance_to(Vector2(K.GOOD.x, K.GOOD.z)) < 0.3:
			land = 0.43
			slide = 0.0
		elif h.distance_to(Vector2(K.HIS.x, K.HIS.z)) < 0.2:
			land = 0.47
			slide = 0.0
	var at := Color(c.x, c.y, c.z, rng.randf())
	var way := Color(v.x, v.y, v.z, r / 15.0 + rng.randf() * 0.05)
	var how := Color(land, rng.randf_range(-15.0, 15.0), goes, slide)
	var deep := INF
	for k in poly.size():
		deep = minf(deep, mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, poly[k], poly[(k + 1) % poly.size()])))
	var face := VetFront.glint(Vector3(mid.x, mid.y, 0.0))
	for k in poly.size():
		var edge := VetFront.glint(Vector3(poly[k].x, poly[k].y, 0.0))
		for e in [[mid, deep], [poly[k], 0.0], [poly[(k + 1) % poly.size()], 0.0]]:
			st.set_uv(Vector2(e[1], 0.0))
			st.set_uv2(Vector2(face, edge))
			st.set_normal(Vector3.BACK)
			st.set_custom(0, at)
			st.set_custom(1, way)
			st.set_custom(2, how)
			st.add_vertex(Vector3((e[0] as Vector2).x, (e[0] as Vector2).y, K.GLASS))


func _say(what: String, k: float) -> void:
	(_pieces.material_override as ShaderMaterial).set_shader_parameter(what, k)


## A small round hole.
func hole() -> void:
	if broken or _hole >= 0.0:
		return
	_hole = 0.0
	_crack.visible = true


func burst() -> void:
	if age >= 0.0:
		return
	broken = true
	age = 0.0
	for n in _clear:
		n.visible = false
	if _crack != null:
		_crack.visible = false
	_pieces.visible = true
	_say("t", 0.0)


func tick(delta: float) -> void:
	if age >= 0.0:
		if age < 12.0:
			age += delta
			_say("t", age)
	elif _hole >= 0.0:
		_hole += delta
		# There at once, and then it creeps.
		var k := 0.62 * (1.0 - exp(-_hole * 26.0)) + 0.16 * smoothstep(0.55, 0.62, _hole) + 0.22 * smoothstep(1.25, 1.33, _hole) + 0.45 * smoothstep(1.9, 2.6, _hole)
		if not is_equal_approx(k, _grow):
			_grow = k
			(_crack.material_override as ShaderMaterial).set_shader_parameter("grow", k)
