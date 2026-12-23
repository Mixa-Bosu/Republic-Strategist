class_name SpaceFx
extends Node3D
## Everything that flashes, burns or flies in a space battle (v0.60): bolts,
## flashes, fireballs, shock rings, wreckage and the light trails behind
## fighters. Each kind is one MultiMesh whose shader moves its pieces along
## by itself from the moment they are made, so a hundred bolts cost no more
## than writing them down once.
##
## The clock is `now`, the battle's own time in seconds: stop it and every
## bolt hangs where it is.

const COMMON := "
uniform float now = 0.0;
varying vec4 tint;
varying float u;
varying float seed;
vec3 to_view(mat4 v, vec3 w) { return (v * vec4(w, 1.0)).xyz; }
// Seconds since a piece was made. The renderer keeps custom data in half
// floats: five minutes into a battle those only know the time to a quarter of
// a second. So the time comes in two parts (Pool.put).
float since(vec4 c) { return now - c.x - c.w; }
"

const BOLT := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
void vertex() {
	// Origin = where it leaves from, z = the way to go, x = (width, length).
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 way = MODEL_MATRIX[2].xyz;
	float wide = MODEL_MATRIX[0].x;
	float long_ = MODEL_MATRIX[0].y;
	float dist = max(length(way), 0.001);
	vec3 dir = way / dist;
	u = since(INSTANCE_CUSTOM) / INSTANCE_CUSTOM.y;
	tint = COLOR;
	float head = clamp(u, 0.0, 1.0) * dist;
	float tail = max(0.0, u * dist - long_);
	vec3 p = a + dir * mix(head, min(tail, dist), UV.y);
	vec3 eye = CAMERA_POSITION_WORLD - p;
	wide = max(wide, length(eye) * 0.0022);
	vec3 side = normalize(cross(dir, eye) + vec3(0.00001));
	p += side * (UV.x - 0.5) * wide;
	if (u < 0.0 || tail >= dist) { p = vec3(0.0, -99999.0, 0.0); }
	VERTEX = to_view(VIEW_MATRIX, p);
}
void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.35, UV.y);
	ALBEDO = (tint.rgb * pow(side, 1.3) + vec3(1.0) * pow(side, 5.0) * 0.8) * ends * tint.a * 2.4;
}
"

const FLASH := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
void vertex() {
	// x = (size, how much it grows, how far it stands off), y = drift.
	float age = since(INSTANCE_CUSTOM);
	u = age / INSTANCE_CUSTOM.y;
	tint = COLOR;
	seed = INSTANCE_CUSTOM.z;
	vec3 c = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * max(age, 0.0);
	float s = MODEL_MATRIX[0].x * (1.0 + MODEL_MATRIX[0].y * clamp(u, 0.0, 1.0));
	vec3 v = to_view(VIEW_MATRIX, c);
	// The more of the screen it would fill, the softer it is.
	tint.a *= min(1.0, 0.5 * length(v) / max(s, 0.001));
	v -= normalize(v) * MODEL_MATRIX[0].z * s;
	v.xy += (UV - 0.5) * s;
	if (u < 0.0 || u > 1.0) { v = vec3(0.0, 0.0, 99999.0); }
	VERTEX = v;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float fade = pow(1.0 - u, 2.0);
	float halo = pow(max(0.0, 1.0 - d), 2.4);
	float ang = atan(p.y, p.x);
	float rays = pow(max(0.0, 1.0 - d), 1.4) * pow(0.5 + 0.5 * sin(ang * 7.0 + seed * 20.0) * sin(ang * 4.0 - seed * 9.0), 3.0);
	float hot = smoothstep(0.32, 0.0, d);
	ALBEDO = (tint.rgb * (halo + rays * 0.7) + mix(tint.rgb, vec3(1.0), 0.75) * hot) * fade * tint.a * 2.2;
}
"

const FIRE := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.7) * 0.28 + noise(p * 4.3 + 9.1) * 0.14 + noise(p * 8.9 + 1.3) * 0.08;
}
void vertex() {
	float age = since(INSTANCE_CUSTOM);
	u = age / INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.z;
	tint = COLOR;
	vec3 c = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * max(age, 0.0) * (1.0 - 0.35 * clamp(u, 0.0, 1.0));
	float k = clamp(u, 0.0, 1.0);
	float s = MODEL_MATRIX[0].x * (0.3 + 0.7 * pow(k, 0.42));
	vec3 v = to_view(VIEW_MATRIX, c);
	float a = seed * 6.283 + (seed - 0.5) * k * 1.3;
	vec2 q = (UV - 0.5) * s;
	v -= normalize(v) * s * 0.18;
	v.xy += vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
	if (u < 0.0 || u > 1.0) { v = vec3(0.0, 0.0, 99999.0); }
	VERTEX = v;
}
void fragment() {
	// A ball of burning gas: bright and tight at first, then it opens up,
	// tears into rags and goes out from red to soot.
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float off = seed * 57.0;
	vec2 q = p * (1.7 - 0.5 * u) + off;
	float warp = fbm(q * 1.4 + u * 0.9);
	float n = fbm(q * 1.9 + warp * 1.6 - p * u * 0.8);
	float body = 1.0 - d * d * 0.95 + (n - 0.5) * 1.25;
	float thick = smoothstep(0.12 + u * 0.75, 0.42 + u * 0.8, body);
	float heat = clamp(body * 1.05 - u * 1.5 + (n - 0.42) * 1.2, 0.0, 1.0) * thick;
	vec3 soot = vec3(0.035, 0.03, 0.028);
	vec3 col = mix(soot, vec3(0.75, 0.1, 0.02), smoothstep(0.02, 0.22, heat));
	col = mix(col, vec3(1.6, 0.52, 0.09), smoothstep(0.18, 0.5, heat));
	col = mix(col, vec3(2.2, 1.55, 0.8), smoothstep(0.5, 0.92, heat));
	col = mix(col, col.bgr * vec3(0.7, 0.9, 1.6) + vec3(0.0, 0.1, 0.25), tint.r);
	ALBEDO = col;
	ALPHA = clamp(thick * (1.0 - smoothstep(0.55, 1.0, u)) * (0.45 + 0.55 * smoothstep(0.0, 0.2, heat)) * tint.a, 0.0, 1.0);
}
"

const RING := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
void vertex() {
	u = since(INSTANCE_CUSTOM) / INSTANCE_CUSTOM.y;
	tint = COLOR;
	seed = INSTANCE_CUSTOM.z;
	float k = 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 2.4);
	vec3 p = MODEL_MATRIX[3].xyz + (MODEL_MATRIX[0].xyz * (UV.x * 2.0 - 1.0) + MODEL_MATRIX[1].xyz * (UV.y * 2.0 - 1.0)) * k;
	if (u < 0.0 || u > 1.0) { p = vec3(0.0, -99999.0, 0.0); }
	VERTEX = to_view(VIEW_MATRIX, p);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float rag = 0.95 + 0.012 * sin(a * 5.0 + seed * 30.0) + 0.008 * sin(a * 13.0 + seed * 11.0);
	float line = smoothstep(rag, rag - 0.02, d) * smoothstep(rag - 0.26, rag - 0.02, d);
	ALBEDO = mix(tint.rgb, vec3(1.0), pow(line, 4.0) * 0.6) * pow(line, 1.6) * pow(1.0 - u, 1.7) * tint.a * 1.7;
}
"

const SHARD := "
shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
mat3 turned(vec3 ax, float ang) {
	float c = cos(ang);
	float s = sin(ang);
	float o = 1.0 - c;
	return mat3(vec3(o * ax.x * ax.x + c, o * ax.x * ax.y + ax.z * s, o * ax.z * ax.x - ax.y * s),
		vec3(o * ax.x * ax.y - ax.z * s, o * ax.y * ax.y + c, o * ax.y * ax.z + ax.x * s),
		vec3(o * ax.z * ax.x + ax.y * s, o * ax.y * ax.z - ax.x * s, o * ax.z * ax.z + c));
}
void vertex() {
	// x = speed, y = spin (axis * turns a second), z = (size, life, stretch).
	float age = since(INSTANCE_CUSTOM);
	float life = MODEL_MATRIX[2].y;
	u = age / life;
	seed = INSTANCE_CUSTOM.z;
	tint = COLOR;
	vec3 spin = MODEL_MATRIX[1].xyz;
	mat3 r = turned(normalize(spin + vec3(0.0001)), length(spin) * age + seed * 6.0);
	float s = MODEL_MATRIX[2].x * smoothstep(1.0, 0.75, u);
	vec3 p = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * age * (1.0 - 0.25 * clamp(u, 0.0, 1.0)) + r * (VERTEX * vec3(1.0, 0.45, MODEL_MATRIX[2].z)) * s;
	if (u < 0.0 || u > 1.0) { p = vec3(0.0, -99999.0, 0.0); }
	NORMAL = normalize(mat3(VIEW_MATRIX) * (r * NORMAL));
	VERTEX = to_view(VIEW_MATRIX, p);
}
void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.7;
	METALLIC = 0.2;
	float hot = pow(clamp(1.0 - u * 1.9, 0.0, 1.0), 2.0) * INSTANCE_HEAT;
	EMISSION = vec3(1.6, 0.42, 0.07) * hot;
}
"

const TRAIL := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
" + COMMON + "
varying float age;      // 0 at the engine, 1 where it has gone out
varying float t;        // when this bit of it was made
varying float thin;     // a far one is drawn wider than it is, and fainter for it
void vertex() {
	// One stretch of a trail, bent from the way she pointed at its start (y)
	// to the way at its end (custom xyz), so the stretches run into each
	// other. z = the way it went. x = (when it started, how long it took,
	// width). Custom w: her own number, below zero = she is burning.
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 way = MODEL_MATRIX[2].xyz;
	vec3 d0 = MODEL_MATRIX[1].xyz;
	vec3 d1 = INSTANCE_CUSTOM.xyz;
	float h = UV.y;
	float long_ = INSTANCE_CUSTOM.w < 0.0 ? 1.7 : 1.05;
	t = MODEL_MATRIX[0].x + MODEL_MATRIX[0].y * h;
	age = (now - t) / long_;
	seed = abs(INSTANCE_CUSTOM.w);
	tint = COLOR;
	vec3 p = a + way * (3.0 - 2.0 * h) * h * h + d0 * h * (h - 1.0) * (h - 1.0) + d1 * h * h * (h - 1.0);
	vec3 run = way * 6.0 * h * (1.0 - h) + d0 * (3.0 * h * h - 4.0 * h + 1.0) + d1 * (3.0 * h * h - 2.0 * h);
	vec3 eye = CAMERA_POSITION_WORLD - p;
	// It leaves the nozzle narrow, opens up, and thins out to a thread.
	float k = clamp(age, 0.0, 1.0);
	float real_ = MODEL_MATRIX[0].z * (0.5 + 0.5 * smoothstep(0.0, 0.07, k)) * mix(1.0, 0.22, pow(k, 0.7));
	float far_ = length(eye);
	float wide = clamp(real_, far_ * 0.0042, far_ * 0.022);
	thin = pow(min(1.0, real_ / wide), 0.55);
	// ... and right past the camera it goes soft, not a beam across the screen.
	thin *= smoothstep(0.2, 1.8, far_);
	// Seen from straight behind it would pile up into one bright blot.
	thin *= 0.3 + 0.7 * sqrt(max(0.0, 1.0 - pow(dot(normalize(run + vec3(0.00001)), normalize(eye)), 2.0)));
	p += normalize(cross(run, eye) + vec3(0.00001)) * (UV.x - 0.5) * wide;
	if (now - MODEL_MATRIX[0].x - MODEL_MATRIX[0].y > long_ || now < MODEL_MATRIX[0].x) { p = vec3(0.0, -99999.0, 0.0); }
	VERTEX = to_view(VIEW_MATRIX, p);
}
float puff(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(fract(sin(i * 12.9898) * 43758.5453), fract(sin((i + 1.0) * 12.9898) * 43758.5453), f * f * (3.0 - 2.0 * f));
}
void fragment() {
	float s = 1.0 - abs(UV.x * 2.0 - 1.0);
	float left = clamp(1.0 - age, 0.0, 1.0);
	// A white-hot core near the engine, her colour round it, wisps at the end.
	float core = smoothstep(0.62, 1.0, s) * pow(left, 5.0);
	float glow = pow(s, 2.0) * pow(left, 1.7);
	float wisp = mix(1.0, 0.35 + 0.95 * puff(t * 17.0 + seed * 61.0), smoothstep(0.08, 0.6, age));
	ALBEDO = (tint.rgb * glow * wisp + mix(tint.rgb, vec3(1.0), 0.75) * core * 0.9) * tint.a * thin;
}
"

class Pool:
	extends RefCounted
	## A ring of pieces: a new one takes the place of the oldest.
	var mm := MultiMesh.new()
	var node := MultiMeshInstance3D.new()
	var mat: ShaderMaterial
	var n := 0

	func _init(code: String, mesh: Mesh, many: int, order := 0) -> void:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = many
		mat = CineKit.shader_mat(code)
		mat.render_priority = order
		node.multimesh = mm
		node.material_override = mat
		node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in many:
			mm.set_instance_custom_data(i, Color(-1000.0, 0.01, 0.01, 0.0))

	## custom = (when it starts, how long it lasts, seed, unused). Returns its
	## place in the ring.
	func put(xf: Transform3D, col: Color, custom: Color) -> int:
		# (Two parts that half floats can hold: see COMMON's since().)
		custom.a = fposmod(custom.r, 4.0)
		custom.r -= custom.a
		return put_raw(xf, col, custom)

	func put_raw(xf: Transform3D, col: Color, custom: Color, at := -1) -> int:
		var i := at
		if at < 0:
			i = n % mm.instance_count
			n += 1
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, col)
		mm.set_instance_custom_data(i, custom)
		return i

	func clear() -> void:
		for i in mini(n, mm.instance_count):
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
			mm.set_instance_custom_data(i, Color(-1000.0, 0.01, 0.01, 0.0))
		n = 0


const TRAILS := 4800     ## stretches of trail at once
const BENDS := 4         ## how many flat pieces a stretch is made of

var now := 0.0
var _bolts: Pool
var _flashes: Pool
var _fires: Pool
var _rings: Pool
var _shards: Pool
var _trails: Pool
var _pools: Array = []


func _init() -> void:
	_fires = Pool.new(FIRE, CineKit.quad(), 320, 1)
	_shards = Pool.new(SHARD.replace("INSTANCE_HEAT", "tint.a"), _chunk(), 420)
	_rings = Pool.new(RING, CineKit.quad(), 24, 2)
	_trails = Pool.new(TRAIL, _strip(), TRAILS, 2)
	_bolts = Pool.new(BOLT, CineKit.quad(), 420, 3)
	_flashes = Pool.new(FLASH, CineKit.quad(), 320, 4)
	_pools = [_fires, _shards, _rings, _trails, _bolts, _flashes]
	for p in _pools:
		add_child(p.node)


func clear() -> void:
	for p in _pools:
		p.clear()


func frame(dt: float) -> void:
	now += dt
	for p in _pools:
		p.mat.set_shader_parameter("now", now)


# ---------------------------------------------------------------- making things

## A bolt. Returns the time (on `now`) at which it lands. `wait` = seconds
## until it leaves.
func bolt(from: Vector3, to: Vector3, col: Color, width: float, length: float, speed: float, wait := 0.0) -> float:
	var way := to - from
	var long := maxf(0.02, way.length() / speed)
	_bolts.put(Transform3D(Basis(Vector3(width, length, 0), Vector3.ZERO, way), from), col, Color(now + wait, long, 0, 0))
	return now + wait + long


func flash(at: Vector3, size: float, col: Color, long: float, power := 1.0, grow := 0.4, wait := 0.0, drift := Vector3.ZERO) -> void:
	_flashes.put(Transform3D(Basis(Vector3(size, grow, 0.25), drift, Vector3.ZERO), at), Color(col, power), Color(now + wait, long, randf(), 0))


## One ball of fire. ion = 1 burns blue.
func fire(at: Vector3, size: float, long: float, drift := Vector3.ZERO, wait := 0.0, ion := 0.0, power := 1.0) -> void:
	_fires.put(Transform3D(Basis(Vector3(size, 0, 0), drift, Vector3.ZERO), at), Color(ion, 0, 0, power), Color(now + wait, long, randf(), 0))


## A shock ring lying across `up`.
func ring(at: Vector3, size: float, long: float, col: Color, up := Vector3.UP, wait := 0.0) -> void:
	var x := up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.FORWARD).normalized()
	var y := x.cross(up).normalized()
	_rings.put(Transform3D(Basis(x * size, y * size, up), at), col, Color(now + wait, long, randf(), 0))


## Torn plating thrown out from `at`.
func shards(at: Vector3, many: int, size: float, speed: float, long: float, drift := Vector3.ZERO, away := Vector3.ZERO, col := Color(0.42, 0.42, 0.44), wait := 0.0) -> void:
	for i in many:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		if away != Vector3.ZERO:
			d = (d + away * 1.1).normalized()
		var v := drift + d * speed * randf_range(0.25, 1.0)
		var spin := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * randf_range(1.0, 7.0)
		var s := size * pow(randf(), 1.8) + size * 0.18
		_shards.put(Transform3D(Basis(v, spin, Vector3(s, long * randf_range(0.6, 1.0), randf_range(0.6, 2.4))), at + d * size * 0.6),
			Color(col.darkened(randf() * 0.4), randf_range(0.4, 1.0)), Color(now + wait, 0, randf(), 0))


## One stretch of a fighter's trail, from a (made at ta, she pointed along da)
## to b (tb, db). piece = one of hers from before that is still growing (-1 =
## a new one). Returns which piece it is.
func trail(a: Vector3, da: Vector3, ta: float, b: Vector3, db: Vector3, tb: float, width: float, col: Color, own: float, burning := false, piece := -1) -> int:
	var gap := a.distance_to(b)
	return _trails.put_raw(Transform3D(Basis(Vector3(ta, tb - ta, width), da * gap, b - a), a), col,
		Color(db.x * gap, db.y * gap, db.z * gap, -0.01 - own if burning else 0.01 + own), piece)


# ---------------------------------------------------------------- put together

## A small blast: a fighter, a satellite, a hit on a big ship's plating.
func pop(at: Vector3, size: float, drift := Vector3.ZERO, wait := 0.0) -> void:
	flash(at, size * 3.4, Color(1.0, 0.72, 0.4), 0.28, 1.0, 0.3, wait, drift)
	for i in 3:
		fire(at + _rnd(size * 0.22), size * randf_range(1.0, 1.7), randf_range(0.55, 0.95), drift * 0.5 + _rnd(size * 0.5), wait + i * 0.045)
	shards(at, 5, size * 0.13, size * 3.0, 1.6, drift * 0.4, Vector3.ZERO, Color(0.35, 0.34, 0.34), wait)


## A whole ship's worth.
func blast(at: Vector3, size: float, drift := Vector3.ZERO, wait := 0.0, shock := true) -> void:
	flash(at, size * 3.6, Color(1.0, 0.78, 0.5), 0.55, 1.1, 0.5, wait, drift)
	for i in 9:
		var off := _rnd(size * 0.42)
		fire(at + off, size * randf_range(0.9, 1.7), randf_range(1.1, 2.3), drift * 0.4 + off * 0.7, wait + i * 0.05)
	shards(at, 20, size * 0.1, size * 1.9, 4.5, drift * 0.4, Vector3.ZERO, Color(0.38, 0.38, 0.4), wait)
	if shock:
		ring(at, size * 3.4, 1.5, Color(1.0, 0.62, 0.32, 0.5), Vector3(randfn(0, 0.25), 1, randfn(0, 0.25)).normalized(), wait + 0.05)


static func _rnd(r: float) -> Vector3:
	return Vector3(randfn(0, 0.55), randfn(0, 0.55), randfn(0, 0.55)) * r


## A quad cut across, to bend: (UV.y runs along it).
static func _strip() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BENDS:
		for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(c[0], float(i + c[1]) / BENDS))
			st.add_vertex(Vector3(c[0] - 0.5, float(i + c[1]) / BENDS - 0.5, 0))
	return st.commit()


## A torn piece of plating: a squashed, uneven wedge.
static func _chunk() -> ArrayMesh:
	var p := [Vector3(-0.5, -0.4, -0.5), Vector3(0.55, -0.35, -0.3), Vector3(0.1, -0.3, 0.6), Vector3(-0.15, 0.5, 0.05), Vector3(0.4, 0.3, 0.25)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[0, 1, 2], [0, 3, 1], [1, 3, 4], [1, 4, 2], [2, 4, 3], [0, 2, 3]]:
		var n: Vector3 = (p[f[2]] - p[f[0]]).cross(p[f[1]] - p[f[0]]).normalized()
		for i in f:
			st.set_normal(n)
			st.add_vertex(p[i])
	return st.commit()
