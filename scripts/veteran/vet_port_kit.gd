class_name VetPortKit
extends RefCounted
## What the port of Chaleydonia and the streets behind it are built from: the
## paint, the wet ground, crystal towers, lamps, shops, stalls, speeders, the
## landing pad and its gate. Used by the walk through the evening (vet_port)
## and by the same pad at night (vet_pad).
##
## Shapes go into a VetPortPile; one pile for every eight or ten metres, since
## this renderer lights a mesh only with the eight lamps nearest to it.

# ================================================================ paint

## [colour, (roughness, metal), (light it gives off, 1 = crystal)]
static func paint(c: Variant, rough := 0.6, metal := 0.1, lit := 0.0, crystal := 0.0) -> Array:
	return [c if c is Color else Color(c), Vector2(rough, metal), Vector2(lit, crystal)]


static var STONE := paint("56698a", 0.55, 0.05)
static var PALE := paint("7386a2", 0.6, 0.05)
static var DEEP := paint("33435e", 0.5, 0.1)
static var DARK := paint("202a39", 0.45, 0.4)
static var BLACK := paint("14181f", 0.6, 0.2)
static var STEEL := paint("8d949d", 0.35, 0.7)
static var IRON := paint("454d59", 0.45, 0.6)
static var WOOD := paint("6d4327", 0.6, 0.0)
static var OLD_WOOD := paint("51402f", 0.75, 0.0)
static var BRASS := paint("a07a36", 0.35, 0.8)
static var RUBBER := paint("17191d", 0.9, 0.0)
static var CLOTH_RED := paint("a33d2e", 0.95, 0.0)
static var CLOTH_CREAM := paint("d9cdb4", 0.95, 0.0)
static var PAPER := paint("cfc6ae", 0.95, 0.0)
static var CRYSTAL := paint("5fb8ea", 0.12, 0.25, 0.16, 1.0)
static var CRYSTAL_DIM := paint("35719f", 0.14, 0.25, 0.05, 1.0)
static var CRYSTAL_HOT := paint("bfeaff", 0.1, 0.1, 2.2, 1.0)
static var WARM := paint("ffc27a", 0.5, 0.0, 1.5)
static var HAZARD := paint("c98a2b", 0.55, 0.1)

const WARM_LIGHT := Color("ffbd78")
const COLD_LIGHT := Color("a4dcff")

const TOWN := "shader_type spatial;
render_mode CULL;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dust = 0.5;
uniform float foot = 0.45;
uniform float glow = 1.0;
varying vec3 wp; varying vec3 wn;
void vertex() { PLACE }
void fragment() {
	vec3 wnn = normalize(wn);
	vec3 w = pow(abs(wnn), vec3(6.0)); w /= w.x + w.y + w.z;
	float mean = max(dot(textureLod(grime, vec2(0.5), 10.0).rgb, vec3(0.333)), 0.01);
	vec3 q = wp / 2.3;
	float g = dot(texture(grime, q.zy).rgb * w.x + texture(grime, q.xz).rgb * w.y + texture(grime, q.xy).rgb * w.z, vec3(0.333)) / mean;
	vec3 q2 = wp / 8.7 + 0.31;
	float g2 = dot(texture(grime, q2.zy).rgb * w.x + texture(grime, q2.xz).rgb * w.y + texture(grime, q2.xy).rgb * w.z, vec3(0.333)) / mean;
	float cry = UV2.y;
	float k = mix(clamp(g * mix(1.0, g2, 0.8), 0.25, 1.7), 1.0, cry);
	k *= mix(1.0 - foot, 1.0, smoothstep(0.0, 0.8, wp.y));
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float up = smoothstep(0.6, 0.95, wnn.y) * dust * smoothstep(0.75, 1.25, g2 * g) * (1.0 - step(0.3, UV2.x));
	vec3 col = mix(c * k, vec3(0.17, 0.22, 0.30), up * 0.7) * COLOR.a;
	ALBEDO = col;
	ROUGHNESS = clamp(mix(UV.x + (1.0 - k) * 0.35, 1.0, up * 0.6), 0.08, 1.0);
	METALLIC = UV.y * (1.0 - up);
	SPECULAR = 0.45;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	// (crystal: every facet its own shade, the edge you look along brightest)
	float facet = 0.5 + 0.5 * dot(wnn, normalize(vec3(0.55, 0.35, 0.75)));
	EMISSION = c * UV2.x * glow * mix(1.0, 0.10 + 1.25 * facet * facet + 1.5 * fres + 0.35 * smoothstep(0.8, 0.0, wp.y), cry);
}"

static var _mats := {}


static func _grime() -> Texture2D:
	return load(VetKit.GRIME)


## The paint of everything that stands still.
static func town(both := false) -> ShaderMaterial:
	var key := "town%s" % both
	if not _mats.has(key):
		_mats[key] = CineKit.shader_mat(TOWN.replace("CULL", "cull_disabled" if both else "cull_back").replace("PLACE",
			"wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL;"), {"grime": _grime()})
	return _mats[key]


## The same for a thing that moves: its dirt moves with it.
static func own(dust := 0.2) -> ShaderMaterial:
	var key := "own%.2f" % dust
	if not _mats.has(key):
		_mats[key] = CineKit.shader_mat(TOWN.replace("CULL", "cull_back").replace("PLACE",
			"wp = VERTEX + vec3(0.0, 0.8, 0.0); wn = NORMAL;"), {"grime": _grime(), "dust": dust, "foot": 0.0})
	return _mats[key]


## Glass to look through, with the evening in it.
const GLASS := "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec3 I = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 N = normalize(wn); if (dot(N, I) > 0.0) { N = -N; }
	vec3 R = reflect(I, N);
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(-I, N), 0.0, 1.0), 4.0);
	vec3 sky = mix(vec3(0.10, 0.17, 0.30), vec3(0.20, 0.28, 0.46), smoothstep(0.0, 0.5, R.y));
	sky += vec3(0.30, 0.17, 0.12) * exp(-pow(R.y * 5.0, 2.0)) * smoothstep(0.2, -0.9, R.z);
	float streak = smoothstep(0.35, 0.5, fract((wp.x + wp.z) * 0.33 + wp.y * 0.21)) * smoothstep(0.9, 0.55, fract((wp.x + wp.z) * 0.33 + wp.y * 0.21));
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.06; SPECULAR = 0.6; METALLIC = 0.0;
	EMISSION = (sky * (0.55 + 0.35 * streak) + c * 0.08);
	ALPHA = clamp(COLOR.a * 0.5 + f * 0.8 + streak * 0.05, 0.0, 0.92);
}"

static func glass() -> ShaderMaterial:
	if not _mats.has("glass"):
		_mats["glass"] = CineKit.shader_mat(GLASS)
	return _mats["glass"]


# ================================================================ the wet street

## Asphalt or flagstones with water standing in them. What shines nearby (lit
## windows, signs: `rc` and so on) is reflected where it really is, clear in the
## puddles and smeared over the damp stone.
const GROUND := "shader_type spatial;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walk_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 rc[8]; uniform vec4 rn[8]; uniform vec4 rk[8]; uniform int many = 0;
uniform float wet = 1.0; uniform float hum = 0.0; uniform vec3 low = vec3(0.15, 0.26, 0.48); uniform vec3 high = vec3(0.06, 0.11, 0.24); uniform vec3 band = vec3(0.35, 0.17, 0.10);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	bool stone = UV2.y > 0.5;
	vec3 a; vec3 t;
	if (stone) { vec2 u = wp.xz / 2.4; a = texture(walk, u).rgb; t = texture(walk_n, u).xyz; }
	else { vec2 u = wp.xz / 3.4; a = texture(road, u).rgb; t = texture(road_n, u).xyz; }
	t = t * 2.0 - 1.0; t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	float m1 = dot(texture(grime, wp.xz / 13.0 + 0.2).rgb, vec3(0.333));
	float m2 = dot(texture(grime, wp.zx / 4.7).rgb, vec3(0.333));
	float mean = dot(textureLod(grime, vec2(0.5), 10.0).rgb, vec3(0.333));
	float pool = (m1 / mean - 1.0) * 1.3 + (m2 / mean - 1.0) * 0.5;
	float pud = smoothstep(0.03, 0.20, pool + UV2.x - 0.42) * wet * step(0.02, UV2.x) * smoothstep(0.9, 0.99, wn.y);
	float damp = smoothstep(-0.45, 0.05, pool + UV2.x - 0.36) * wet;
	float far = length(wp - CAMERA_POSITION_WORLD);
	vec3 flatn = normalize(wn);
	vec3 bump = normalize(vec3(t.x * 0.9, t.z, -t.y * 0.9));
	bump = normalize(mix(bump, vec3(0.0, 1.0, 0.0), smoothstep(6.0, 40.0, far) * 0.7));
	vec3 N = wn.y > 0.9 ? bump : flatn;
	vec3 rip = vec3(sin(wp.x * 31.0 + TIME * 23.0) + sin((wp.x + wp.z) * 47.0 - TIME * 31.0), 0.0, sin(wp.z * 37.0 - TIME * 27.0)) * hum * 0.05;
	N = normalize(mix(N, vec3(0.0, 1.0, 0.0) + rip, pud));
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * a * 3.3 * mix(0.75, 1.2, clamp(m1 / mean * m2 / mean, 0.0, 1.4) / 1.4);
	c *= mix(1.0, 0.74, damp); c *= mix(1.0, 0.55, pud);
	ALBEDO = c * COLOR.a;
	ROUGHNESS = mix(mix(UV.x, UV.x * 0.62, damp), 0.07, pud);
	SPECULAR = mix(0.4, 0.55, damp);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	vec3 I = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 R = reflect(I, normalize(mix(vec3(0.0, 1.0, 0.0), N, 0.55)));
	R.y = abs(R.y) + 0.001;
	float f = 0.03 + 0.97 * pow(1.0 - clamp(dot(-I, N), 0.0, 1.0), 5.0);
	vec3 seen = mix(low, high, smoothstep(0.0, 0.6, R.y)) * smoothstep(0.1, 0.55, R.y);
	seen += band * exp(-pow((R.y - 0.12) * 5.0, 2.0)) * smoothstep(0.75, 1.0, -normalize(R.xz).y) * 0.6;
	for (int i = 0; i < 8; i++) {
		if (i >= many) { break; }
		vec3 n = vec3(rn[i].x, 0.0, rn[i].y);
		float dn = dot(R, n);
		float far_ = dot(rc[i].xyz - wp, n) / (abs(dn) > 0.0001 ? dn : 0.0001);
		if (far_ > 0.0) {
			vec3 h = wp + R * far_ - rc[i].xyz;
			float u = abs(dot(h, vec3(-n.z, 0.0, n.x)));
			float b = 0.03 + far_ * mix(0.30, 0.015, pud);
			seen += rk[i].rgb * rn[i].w * smoothstep(rc[i].w + b, rc[i].w - b, u) * smoothstep(rn[i].z + b * 2.4, rn[i].z - b, abs(h.y)) * smoothstep(-0.05, 0.25, -dn) * mix(0.22 / (1.0 + far_ * 0.25), 1.0, pud);
		}
	}
	EMISSION = seen * mix(f * 0.9 * damp, min(f * 1.6 + 0.04, 1.0), pud) + pow(COLOR.rgb, vec3(2.2)) * step(1.0, UV.y) * 1.6;
	METALLIC = 0.0;
}"


static func ground_mat() -> ShaderMaterial:
	return CineKit.shader_mat(GROUND, {"grime": _grime(),
		"road": load("res://assets/ground/asphalt_02_albedo.jpg"), "road_n": load("res://assets/ground/asphalt_02_normal.jpg"),
		"walk": load("res://assets/ground/concrete_tiles_02_albedo.jpg"), "walk_n": load("res://assets/ground/concrete_tiles_02_normal.jpg")})


## Paint for the ground. wet: 0 dry, 0.4 puddles here and there, 0.6 a lot.
static func floor_paint(c: Variant, wet := 0.4, stone := false, rough := 0.72) -> Array:
	return [Color(c), Vector2(rough, 0.0), Vector2(wet, 1.0 if stone else 0.0)]


## Tell a piece of ground what shines near it. shines: [[middle, the way it
## faces, half its width, half its height, colour, power], ...]
static func reflect_in(mat: ShaderMaterial, near: Vector3, shines: Array) -> void:
	var l := shines.duplicate()
	l.sort_custom(func(a, b): return (a[0] as Vector3).distance_squared_to(near) < (b[0] as Vector3).distance_squared_to(near))
	var c := PackedVector4Array()
	var n := PackedVector4Array()
	var k := PackedVector4Array()
	for i in 8:
		var e: Array = l[i] if i < l.size() else [Vector3.ZERO, Vector3.BACK, 0.0, 0.0, Color.BLACK, 0.0]
		var col: Color = (e[4] as Color).srgb_to_linear()
		c.append(Vector4(e[0].x, e[0].y, e[0].z, e[2]))
		n.append(Vector4(e[1].x, e[1].z, e[3], e[5]))
		k.append(Vector4(col.r, col.g, col.b, 0))
	mat.set_shader_parameter("rc", c)
	mat.set_shader_parameter("rn", n)
	mat.set_shader_parameter("rk", k)
	mat.set_shader_parameter("many", mini(8, l.size()))


# ================================================================ the city

## The crystal towers. Behind their windows are rooms: you see a wall, a floor
## and a ceiling, and they move as you walk by.
const CITY := "shader_type spatial;
uniform vec3 deep = vec3(0.018, 0.075, 0.175); uniform vec3 bright = vec3(0.35, 0.75, 1.0); uniform vec3 warm = vec3(1.0, 0.66, 0.34);
uniform float lit = 1.0; uniform float flash = 0.0; uniform vec3 fdir = vec3(0.0, 0.2, -1.0);
varying vec3 p; varying vec3 n;
float h(vec2 q) { return fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float id = floor(UV2.x + 0.5);
	vec3 nn = normalize(n);
	vec3 a = normalize(cross(vec3(0.0, 1.0, 0.0), nn) + 1e-4);
	vec2 cell = vec2(1.25, 2.1) * max(UV2.y, 0.2);
	float u = dot(p, a);
	vec2 g = vec2(u, p.y) / cell;
	vec2 c = floor(g); vec2 f = fract(g); vec2 w = fwidth(g) + 0.012;
	float kind = h(c * 1.7 + id);
	vec2 lo = vec2(0.20, 0.24); vec2 hi = vec2(0.80, kind > 0.6 ? 0.80 : 0.68);
	float win = smoothstep(lo.x, lo.x + w.x, f.x) * smoothstep(hi.x, hi.x - w.x, f.x) * smoothstep(lo.y, lo.y + w.y, f.y) * smoothstep(hi.y, hi.y - w.y, f.y);
	float r = h(c + id * 0.37 + floor(nn.xz * 7.0));
	float on = step(1.0 - 0.27 * COLOR.r, r);
	float face = 0.5 + 0.5 * dot(nn, normalize(vec3(0.4, 0.5, 0.6)));
	vec3 V = normalize(CAMERA_POSITION_WORLD - p);
	float fres = pow(1.0 - clamp(dot(nn, V), 0.0, 1.0), 3.0);
	float seam = smoothstep(0.965, 1.0, f.y) * 0.35 + smoothstep(0.985, 1.0, f.x) * 0.12;
	float vein = abs(sin(p.y * 0.21 + u * 0.33 + sin(u * 0.7 + id) * 1.7)); vein = pow(1.0 - vein, 14.0);
	vec3 body = mix(deep, bright * 0.42, pow(face, 1.6) * 0.75 + 0.10 * sin(p.y * 0.07 + id)) * mix(0.75, 1.2, COLOR.g);
	body *= mix(1.35, 0.8, smoothstep(0.0, 45.0, p.y)) * mix(0.45, 1.0, smoothstep(0.0, 5.0, p.y));
	float frame = win * (1.0 - smoothstep(lo.x + 0.03, lo.x + 0.03 + w.x, f.x) * smoothstep(hi.x - 0.03, hi.x - 0.03 - w.x, f.x) * smoothstep(lo.y + 0.02, lo.y + 0.02 + w.y, f.y) * smoothstep(hi.y - 0.02, hi.y - 0.02 - w.y, f.y));
	frame = max(frame, win * smoothstep(0.02 + w.x, 0.02, abs(f.x - 0.5)) * step(0.35, kind));
	float dark = win * (1.0 - on);
	ALBEDO = mix(body, vec3(0.006, 0.014, 0.03), max(dark, win) * 0.8);
	ROUGHNESS = mix(0.18, 0.05, win); METALLIC = 0.35 * (1.0 - win); SPECULAR = 0.7;
	vec3 e = vec3(0.0);
	if (win * on > 0.0) {
		vec3 d = vec3(-dot(V, a), -V.y, dot(V, nn));
		vec2 half_ = (hi - lo) * cell * 0.5 * vec2(1.35, 1.15);
		vec2 q = (f - (lo + hi) * 0.5) * cell;
		float deep_ = 1.6;
		float tz = deep_ / max(d.z, 0.02);
		float tx = (sign(d.x) * half_.x - q.x) / (abs(d.x) > 0.001 ? d.x : 0.001);
		float ty = (sign(d.y) * half_.y - q.y) / (abs(d.y) > 0.001 ? d.y : 0.001);
		float t = min(tz, min(tx, ty));
		vec3 hit = vec3(q, 0.0) + d * t;
		float sh = t == tz ? 0.85 : (t == ty ? (d.y > 0.0 ? 1.15 : 0.35) : 0.6);
		sh *= mix(0.6, 1.25, smoothstep(-half_.y, half_.y, hit.y));
		float rr = fract(r * 13.7);
		vec3 wc = mix(warm, bright, step(0.86, fract(r * 7.3)));
		wc = mix(wc, vec3(1.0, 0.82, 0.62), step(0.7, fract(r * 31.7)) * 0.6);
		if (t == tz && rr > 0.35) { float s = step(abs(hit.x - (rr - 0.6) * 0.8), 0.16 + rr * 0.1) * step(hit.y, -half_.y * 0.1 + rr * 0.2); sh *= mix(1.0, 0.35, s); }
		float cur = step(0.55, h(c + 5.0)); sh = mix(sh, 0.5 + 0.12 * sin(f.x * 70.0), cur * step(abs(f.x - 0.5), 0.5) * step(0.32 * rr, abs(f.x - 0.5)));
		float soft = smoothstep(0.12, 0.5, max(w.x, w.y));
		e = wc * mix(sh, 0.7, soft) * (0.35 + 0.95 * rr) * win * on * (1.0 - frame * 0.85);
	}
	e += dark * vec3(0.03, 0.06, 0.12) * (0.4 + fres * 3.0);
	float edge = smoothstep(0.0, 1.0, face);
	EMISSION = e * lit * 1.15 + bright * (0.018 + 0.10 * edge * edge + 0.38 * fres + vein * 0.10) * (0.55 + 0.45 * lit) * (1.0 - win) * mix(0.35, 1.0, smoothstep(0.0, 8.0, p.y)) + body * seam * 0.8;
	EMISSION += vec3(0.5, 0.7, 1.0) * flash * (0.10 + 0.9 * fres) * smoothstep(-0.2, 0.7, dot(nn, normalize(fdir))) * 0.6;
}"


static func city_mat(lit := 1.0) -> ShaderMaterial:
	var key := "city%.2f" % lit
	if not _mats.has(key):
		_mats[key] = CineKit.shader_mat(CITY, {"lit": lit})
	return _mats[key]


## The far light that comes and goes on the towers (0 to 1), from that way.
static func flash(k: float, way: Vector3) -> void:
	for key: String in _mats:
		if key.begins_with("city"):
			(_mats[key] as ShaderMaterial).set_shader_parameter("flash", k)
			(_mats[key] as ShaderMaterial).set_shader_parameter("fdir", way)


## Towers all round, out to the haze. keep: places (x, z) where none may stand.
static func city(up: Node3D, seed_: int, mid: Vector2, reach: float, keep: Array, foot_y := 0.0, lit := 1.0, step := 23.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var heaps := {}
	var cells := int(reach / step)
	for ix in range(-cells, cells + 1):
		for iz in range(-cells, cells + 1):
			var p := mid + Vector2(ix, iz) * step + Vector2(rng.randf_range(-0.34, 0.34), rng.randf_range(-0.34, 0.34)) * step
			var far := p.distance_to(mid)
			var r := rng.randf_range(6.0, 11.0)
			var h := rng.randf_range(34, 88) * (1.0 + 0.6 * smoothstep(60.0, 200.0, far)) * (1.6 if rng.randf() < 0.1 else 1.0)
			if far > reach or keep.any(func(k: Rect2): return k.grow(r * 1.16).has_point(p)):
				continue
			var key := Vector2i(floori((p.x - mid.x) / 75.0), floori((p.y - mid.y) / 75.0))
			if not heaps.has(key):
				heaps[key] = VetPortPile.new()
			var heap: VetPortPile = heaps[key]
			heap.tower(rng, Vector3(p.x, foot_y, p.y), r, h, 5 + rng.randi() % 3, 0.03, lit)
			for i in rng.randi() % 3:
				var a := rng.randf() * TAU
				var q := p + Vector2(sin(a), cos(a)) * r
				var rr := r * rng.randf_range(0.3, 0.55)
				if not keep.any(func(k: Rect2): return k.grow(rr * 1.2).has_point(q)):
					heap.tower(rng, Vector3(q.x, foot_y, q.y), rr, h * rng.randf_range(0.25, 0.7), 5 + rng.randi() % 3, 0.09, lit)
	for key in heaps:
		var mi: MeshInstance3D = (heaps[key] as VetPortPile).commit(up, city_mat(1.0), false, "City")
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## The sky: the last light low over the end of the street, cloud, a few stars.
const SKY := "shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front;
uniform sampler2D noise : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 low = vec3(0.145, 0.225, 0.40); uniform vec3 mid = vec3(0.075, 0.125, 0.27); uniform vec3 high = vec3(0.018, 0.034, 0.095);
uniform vec3 band = vec3(0.95, 0.42, 0.22); uniform float glow = 0.6; uniform float stars = 0.5;
uniform vec3 west = vec3(0.0, 0.0, -1.0); uniform float flash = 0.0; uniform vec3 fdir = vec3(0.0, 0.2, -1.0);
varying vec3 d;
float h(vec3 q) { return fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() { d = VERTEX; }
void fragment() {
	vec3 v = normalize(d); float y = max(v.y, 0.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.22, y)); c = mix(c, high, smoothstep(0.18, 0.75, y));
	float w = pow(clamp(0.5 + 0.5 * dot(normalize(v.xz + 1e-5), normalize(west.xz)), 0.0, 1.0), 3.0);
	c += band * glow * w * exp(-y * 7.0) + vec3(0.32, 0.14, 0.30) * glow * w * exp(-pow((y - 0.22) * 5.0, 2.0)) * 0.55;
	vec2 u = v.xz / (y + 0.18);
	float n = texture(noise, u * 0.11 + TIME * 0.0006).r * 0.6 + texture(noise, u * 0.31 - TIME * 0.0009).r * 0.4;
	float cl = smoothstep(0.42, 0.66, n) * smoothstep(0.02, 0.2, y);
	vec3 cc = mix(high * 1.5 + vec3(0.03, 0.04, 0.07), band * 0.5, w * exp(-y * 3.4) * glow);
	c = mix(c, cc, cl * 0.75);
	vec3 g = floor(v * 260.0); float s = step(0.9978, h(g)) * smoothstep(0.12, 0.5, y) * (1.0 - cl);
	c += vec3(0.7, 0.85, 1.0) * s * h(g + 3.0) * stars * (0.7 + 0.3 * sin(TIME * 2.0 + h(g) * 60.0));
	float a = max(dot(v, normalize(fdir)), 0.0);
	c += vec3(0.75, 0.85, 1.0) * flash * (pow(a, 6.0) * 0.55 + pow(a, 40.0) * 0.9) * (0.35 + 0.9 * cl);
	ALBEDO = c;
}"


static func sky(up: Node3D, west := Vector3(0, 0, -1), glow := 0.6) -> ShaderMaterial:
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.seed = 8
	fn.frequency = 0.012
	fn.fractal_octaves = 5
	nt.noise = fn
	var sm := SphereMesh.new()
	sm.radius = 1800
	sm.height = 3600
	sm.radial_segments = 32
	sm.rings = 16
	var mi := MeshInstance3D.new()
	mi.name = "Sky"
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = CineKit.shader_mat(SKY, {"noise": nt, "west": west, "glow": glow})
	up.add_child(mi)
	return mi.material_override


# ================================================================ in the air

## Crystal dust, wherever you are: it goes along with whoever looks.
const MOTES := "shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 room = vec3(16.0, 7.0, 16.0); uniform vec3 drift = vec3(0.10, -0.035, 0.16); uniform float k = 1.0; uniform float shake = 0.0;
varying float a;
float h(float n) { return fract(sin(n * 91.17) * 43758.5453); }
void vertex() {
	vec3 b = INSTANCE_CUSTOM.xyz * room; float s = INSTANCE_CUSTOM.w * 100.0;
	vec3 q = b + drift * TIME * mix(0.5, 1.5, h(s)) + vec3(sin(TIME * 0.4 + s), sin(TIME * 0.31 + s * 2.0) * 0.6, cos(TIME * 0.37 + s)) * 0.25;
	vec3 cam = CAMERA_POSITION_WORLD;
	q = cam + mod(q - cam, room) - room * 0.5;
	float far = distance(q, cam);
	float glint = pow(0.5 + 0.5 * sin(TIME * mix(0.8, 2.6, h(s + 1.0)) + s * 7.0), 10.0);
	a = (0.10 + 0.9 * glint) * smoothstep(0.35, 1.2, far) * smoothstep(room.x * 0.5, room.x * 0.3, far) * k;
	float big = mix(0.004, 0.011, h(s + 2.0)) * (1.0 + far * 0.10);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(q, 1.0) + vec4(VERTEX.xy * big, 0.0, 0.0));
}
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(0.62, 0.84, 1.0) * a * smoothstep(1.0, 0.1, r); }"


static func motes(up: Node3D, count := 420) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	mm.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var mi := MultiMeshInstance3D.new()
	mi.name = "Motes"
	mi.multimesh = mm
	mi.material_override = CineKit.shader_mat(MOTES)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	up.add_child(mi)
	return mi


## Lights of what flies between the towers, in lanes.
const TRAFFIC := "shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
varying vec3 c;
void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float run_ = fract(cu.x + TIME * cu.y);
	vec3 q = (MODEL_MATRIX * vec4(0.0, 0.0, run_ - 0.5, 1.0)).xyz;
	c = mix(vec3(1.0, 0.86, 0.62), vec3(1.0, 0.16, 0.08), step(0.5, cu.z)) * smoothstep(0.0, 0.08, run_) * smoothstep(1.0, 0.92, run_);
	vec4 v = VIEW_MATRIX * vec4(q, 1.0);
	POSITION = PROJECTION_MATRIX * (v + vec4(VERTEX.xy * (0.35 + -v.z * 0.0045) * cu.w, 0.0, 0.0));
}
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = c * pow(max(0.0, 1.0 - r), 2.2) * 2.2; }"


## lanes: [[from, to, how many], ...]
static func traffic(up: Node3D, lanes: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	var many := 0
	for l in lanes:
		many += int(l[2]) * 2
	mm.instance_count = many
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var i := 0
	for l in lanes:
		var way: Vector3 = l[1] - l[0]
		var side := way.normalized().cross(Vector3.UP)
		for k in int(l[2]):
			var off := side * rng.randf_range(-3, 3) + Vector3(0, rng.randf_range(-2.5, 2.5), 0)
			var u := rng.randf()
			var sp := rng.randf_range(16.0, 26.0) / way.length()
			for tail in 2:
				var b := Basis(side, Vector3.UP, way)
				mm.set_instance_transform(i, Transform3D(b, ((l[0] as Vector3) + l[1]) * 0.5 + off))
				mm.set_instance_custom_data(i, Color(u - tail * 3.5 / way.length(), sp, float(tail), 0.8 if tail else 1.1))
				i += 1
	var mi := MultiMeshInstance3D.new()
	mi.name = "Traffic"
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3.ONE * -600, Vector3.ONE * 1200)
	mi.material_override = CineKit.shader_mat(TRAFFIC)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(mi)
	return mi


## The soft dark under people's feet: one patch each, all in one go.
const BLOT := "shader_type spatial; render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled; void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = vec3(0.004, 0.008, 0.018); ALPHA = pow(max(0.0, 1.0 - r), 1.4) * 0.62; }"

static func blots(up: Node3D, count: int) -> MultiMesh:
	var q := PlaneMesh.new()
	q.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Blots"
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3.ONE * -300, Vector3.ONE * 600)
	mi.material_override = CineKit.shader_mat(BLOT)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(mi)
	return mm


## A lamp that goes out softly when you're far from it.
static func light(up: Node3D, at: Vector3, col: Color, power: float, reach: float, shadow := false, fades := 30.0) -> OmniLight3D:
	var l := ShipKit.lamp(up, at, col, power, reach, shadow)
	l.distance_fade_enabled = true
	l.distance_fade_begin = fades
	l.distance_fade_length = 8.0
	l.distance_fade_shadow = 9.0
	l.light_specular = 0.55
	return l


static func beam(up: Node3D, from: Vector3, to: Vector3, col: Color, power: float, angle: float, reach: float, shadow := false, fades := 34.0) -> SpotLight3D:
	var l := ShipKit.spot(up, from, to, col, power, angle, reach, shadow)
	l.distance_fade_enabled = true
	l.distance_fade_begin = fades
	l.distance_fade_length = 8.0
	l.distance_fade_shadow = 10.0
	return l


## The glow round lamps, all of them in one draw. at: [[where, size, colour], ...]
const GLOWS := "shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D dt : hint_depth_texture, filter_nearest; uniform float k = 1.0;
varying vec3 c; varying float far;
void vertex() {
	vec4 v = VIEW_MATRIX * vec4((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, 1.0);
	c = INSTANCE_CUSTOM.rgb * smoothstep(0.3, 1.5, -v.z) * exp(v.z * 0.012);
	v.xy += VERTEX.xy * INSTANCE_CUSTOM.a;
	far = v.z;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p);
	float z = texture(dt, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float open_ = smoothstep(-0.7, 0.0, far - q.z / q.w);
	float g = pow(max(0.0, 1.0 - r), 3.0);
	float s = max(0.0, 1.0 - abs(p.x) * 22.0 - abs(p.y) * 1.2) + max(0.0, 1.0 - abs(p.y) * 22.0 - abs(p.x));
	ALBEDO = c * k * open_ * (g * 0.55 + pow(max(0.0, 1.0 - r * 3.0), 2.0) * 0.6 + s * g * 0.25);
}"

static func glows(up: Node3D, list: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = list.size()
	var box := AABB(list[0][0] if not list.is_empty() else Vector3.ZERO, Vector3.ZERO)
	for i in list.size():
		var e: Array = list[i]
		var c: Color = (e[2] as Color).srgb_to_linear()
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, e[0]))
		mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, e[1]))
		box = box.expand(e[0])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Glows"
	mi.multimesh = mm
	mi.custom_aabb = box.grow(2.0)
	mi.material_override = CineKit.shader_mat(GLOWS)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(mi)
	return mi


# ================================================================ a piece of street

## Eight or ten metres of the place: what is solid, what is glass, the ground.
class Plot:
	var node: Node3D
	var solid := VetPortPile.new()
	var pane := VetPortPile.new()
	var ground := VetPortPile.new()
	var floor_mat: ShaderMaterial
	var mid := Vector3.ZERO

	func _init(up: Node3D, called: String, where: Vector3) -> void:
		node = Node3D.new()
		node.name = called
		up.add_child(node)
		mid = where

	func push(to: Transform3D) -> Array:
		return [solid.push(to), pane.push(to), ground.push(to)]

	func pop(was: Array) -> void:
		solid.pop(was[0])
		pane.pop(was[1])
		ground.pop(was[2])

	func finish(shines: Array) -> void:
		solid.commit(node, VetPortKit.town(), true, "Solid")
		var g := pane.commit(node, VetPortKit.glass(), false, "Panes")
		if g != null:
			g.sorting_offset = 0.0
		if not ground.is_empty():
			floor_mat = VetPortKit.ground_mat()
			ground.commit(node, floor_mat, false, "Ground")
			VetPortKit.reflect_in(floor_mat, mid, shines.filter(func(s): return (s[0] as Vector3).distance_to(mid) < 17.0))


static func put(at: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)


## A flat piece of ground, x0..x1 by z0..z1 at height y.
static func slab(p: VetPortPile, x0: float, x1: float, z0: float, z1: float, y: float, c: Array) -> void:
	p.quad(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), c)


# ================================================================ lamps

## A street lamp: an iron post, three claws, and a crystal that glows between
## them. Gives back where its light is (for the list of glows).
static func post_lamp(pl: Plot, at: Vector3, yaw: float, rng: RandomNumberGenerator, high := 3.0, out := 0.0) -> Vector3:
	var p := pl.solid
	var was := p.push(put(at, yaw))
	p.lathe([[0.0, 0.34], [0.05, 0.34], [0.075, 0.26], [0.085, 0.08], [0.16, 0.05], [0.17, 0.0]], Vector3.ZERO, DARK, 10)
	p.rod(Vector3(0, 0.3, 0), Vector3(0, high - 0.12, 0), 0.042, DARK, 8, 0.03)
	p.lathe([[0.03, 0.05], [0.055, 0.03], [0.055, -0.03], [0.03, -0.05]], Vector3(0, high * 0.5, 0), IRON, 8)
	var top := Vector3(0, high, out)
	if out > 0.0:
		p.cable([Vector3(0, high - 0.5, 0), Vector3(0, high - 0.12, out * 0.3), Vector3(0, high - 0.1, out)], 0.026, DARK, 0.0, 6)
	p.lathe([[0.0, 0.0], [0.09, 0.0], [0.05, -0.1], [0.0, -0.12]], top, DARK, 8)
	for i in 3:
		var a := TAU * i / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		p.cable([top + d * 0.07, top + d * 0.17 + Vector3(0, 0.14, 0), top + d * 0.13 + Vector3(0, 0.34, 0), top + d * 0.05 + Vector3(0, 0.45, 0)], 0.012, DARK, 0.0, 4)
	p.shard(top, Vector3(rng.randf_range(-0.03, 0.03), 0.42, rng.randf_range(-0.03, 0.03)), 0.075, CRYSTAL_HOT, rng)
	for i in 3:
		var a := TAU * (i + 0.5) / 3.0
		p.shard(top + Vector3(sin(a), 0, cos(a)) * 0.05, Vector3(sin(a) * 0.12, rng.randf_range(0.18, 0.3), cos(a) * 0.12), 0.04, CRYSTAL_HOT, rng)
	p.pop(was)
	return put(at, yaw) * (top + Vector3(0, 0.22, 0))


# ================================================================ house fronts

## The foot of a house along the street: bays between pilasters, a sign over
## them, a cornice, and rooms you can look into. xf: the middle of the front at
## pavement height, looking out to the street. bays: [[kind, width], ...] from
## left to right as you stand before it; kinds: window, door, shutter, open,
## wall, vent, gate. opts: sign, sign_col, awning [paint, paint], room (what is
## in there), light (colour), high (4.1), deep (2.6), lamps (true).
## Gives back {shines, light: where the lamp in the room is, doors: [...]}.
static func front(pl: Plot, xf: Transform3D, bays: Array, opts: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var s := pl.solid
	var was := pl.push(xf)
	var wide := 0.0
	for b in bays:
		wide += float(b[1])
	var high: float = opts.get("high", 4.1)
	var deep: float = opts.get("deep", 2.6)
	var skin: Array = opts.get("skin", STONE)
	var trim: Array = opts.get("trim", DARK)
	var light: Color = opts.get("light", WARM_LIGHT)
	var out := {"shines": [], "doors": [], "wide": wide}
	var top := 2.85
	var x := -wide / 2.0
	var rooms := []            # [x0, x1] of what you can see into
	for i in bays.size():
		var kind: String = bays[i][0]
		var w: float = bays[i][1]
		var mid := x + w / 2.0
		# the pilaster on its left, and one on the right of the last
		for e in ([x, x + w] if i == bays.size() - 1 else [x]):
			var px := clampf(e, -wide / 2.0 + 0.14, wide / 2.0 - 0.14)
			s.box(Vector3(0.28, top + 0.12, 0.34), Vector3(px, (top + 0.12) / 2.0, -0.02), skin)
			s.box(Vector3(0.34, 0.32, 0.42), Vector3(px, 0.16, 0), DEEP)
			s.box(Vector3(0.34, 0.09, 0.42), Vector3(px, top - 0.05, 0), trim)
		var x0 := x + 0.14
		var x1 := x + w - 0.14
		var iw := x1 - x0
		match kind:
			"window":
				s.box(Vector3(iw, 0.5, 0.22), Vector3(mid, 0.25, -0.05), DEEP)
				s.box(Vector3(iw, 0.05, 0.32), Vector3(mid, 0.52, -0.02), trim)
				s.box(Vector3(iw, 0.1, 0.14), Vector3(mid, top - 0.05, -0.06), trim)
				var many := maxi(1, roundi(iw / 1.15))
				for k in many + 1:
					s.box(Vector3(0.05, top - 0.5, 0.09), Vector3(lerpf(x0 + 0.025, x1 - 0.025, float(k) / many), (top + 0.5) / 2.0, -0.07), trim)
				s.box(Vector3(iw, 0.045, 0.08), Vector3(mid, 2.25, -0.07), trim)
				pl.pane.quad(Vector3(x0, 0.52, -0.07), Vector3(x1, 0.52, -0.07), Vector3(x1, top, -0.07), Vector3(x0, top, -0.07), paint(Color(light.r, light.g, light.b, 0.10)))
				rooms.append([x0, x1])
				out.shines.append([xf * Vector3(mid, 1.65, 0), xf.basis.z, iw / 2.0, 1.1, light, 0.55])
			"door":
				s.box(Vector3(iw, 0.1, 0.6), Vector3(mid, 0.05, -0.2), PALE)
				s.box(Vector3(iw, 0.12, 0.12), Vector3(mid, 2.3, -0.32), trim)
				for sx in [x0 + 0.04, x1 - 0.04]:
					s.box(Vector3(0.08, 2.3, 0.12), Vector3(sx, 1.15, -0.32), trim)
				s.box(Vector3(iw - 0.16, 0.34, 0.05), Vector3(mid, 0.3, -0.32), WOOD)
				s.box(Vector3(iw - 0.16, 0.1, 0.05), Vector3(mid, 1.05, -0.32), WOOD)
				s.box(Vector3(0.09, 2.1, 0.05), Vector3(x0 + 0.12, 1.15, -0.32), WOOD)
				s.box(Vector3(0.09, 2.1, 0.05), Vector3(x1 - 0.12, 1.15, -0.32), WOOD)
				s.rod(Vector3(x1 - 0.2, 0.9, -0.24), Vector3(x1 - 0.2, 1.3, -0.24), 0.014, BRASS, 6)
				pl.pane.quad(Vector3(x0, 0.1, -0.32), Vector3(x1, 0.1, -0.32), Vector3(x1, top, -0.32), Vector3(x0, top, -0.32), paint(Color(light.r, light.g, light.b, 0.10)))
				rooms.append([x0, x1])
				out.doors.append(xf * Vector3(mid, 0, 0.3))
				out.shines.append([xf * Vector3(mid, 1.5, -0.3), xf.basis.z, iw / 2.0, 1.3, light, 0.45])
			"open":
				s.box(Vector3(iw, 0.98, 0.5), Vector3(mid, 0.49, -0.15), WOOD)
				for k in int(iw / 0.4):
					s.box(Vector3(0.03, 0.8, 0.02), Vector3(x0 + 0.2 + k * 0.4, 0.5, 0.11), OLD_WOOD)
				s.box(Vector3(iw + 0.05, 0.06, 0.72), Vector3(mid, 1.03, -0.08), OLD_WOOD)
				s.box(Vector3(iw, 0.34, 0.1), Vector3(mid, top - 0.17, -0.06), trim)
				s.rod(Vector3(x0, 0.2, 0.2), Vector3(x1, 0.2, 0.2), 0.022, BRASS, 6)
				rooms.append([x0, x1])
				out.shines.append([xf * Vector3(mid, 1.8, 0), xf.basis.z, iw / 2.0, 0.85, light, 0.8])
			"shutter":
				s.box(Vector3(iw, top, 0.06), Vector3(mid, top / 2.0, -0.16), IRON, Vector3.ZERO, 0.0)
				for k in 20:
					s.box(Vector3(iw - 0.08, 0.10, 0.045), Vector3(mid, 0.14 + k * 0.135, -0.115), IRON if k % 7 else paint("545d6a", 0.5, 0.5), Vector3(-14, 0, 0))
				s.box(Vector3(iw, 0.1, 0.1), Vector3(mid, 0.06, -0.1), DARK)
				for sx in [x0 + 0.04, x1 - 0.04]:
					s.box(Vector3(0.08, top, 0.12), Vector3(sx, top / 2.0, -0.08), DARK)
				s.box(Vector3(0.14, 0.05, 0.06), Vector3(mid, 0.2, -0.05), BRASS)
			"gate":
				s.box(Vector3(iw, top, 0.05), Vector3(mid, top / 2.0, -0.5), BLACK, Vector3.ZERO, 0.0)
				s.box(Vector3(iw, 0.06, 0.08), Vector3(mid, 2.2, -0.14), DARK)
				s.box(Vector3(iw, 0.06, 0.08), Vector3(mid, 0.25, -0.14), DARK)
				for k in int(iw / 0.13):
					s.rod(Vector3(x0 + 0.08 + k * 0.13, 0.08, -0.14), Vector3(x0 + 0.08 + k * 0.13, 2.45, -0.14), 0.012, DARK, 5)
			"vent":
				s.box(Vector3(iw, top, 0.2), Vector3(mid, top / 2.0, -0.12), DEEP)
				s.box(Vector3(iw - 0.3, 0.9, 0.06), Vector3(mid, 1.9, 0.0), DARK)
				for k in 7:
					s.box(Vector3(iw - 0.4, 0.05, 0.08), Vector3(mid, 1.55 + k * 0.12, 0.03), IRON, Vector3(28, 0, 0))
				s.box(Vector3(iw - 0.5, 0.5, 0.24), Vector3(mid, 0.55, 0.04), IRON)
				s.box(Vector3(0.12, 0.05, 0.05), Vector3(mid, 0.7, 0.17), paint("e8583a", 0.5, 0, 2.0))
				s.rod(Vector3(mid - iw * 0.3, 0.8, 0.05), Vector3(mid - iw * 0.3, 1.5, 0.05), 0.04, IRON)
			_:
				s.box(Vector3(iw, top, 0.2), Vector3(mid, top / 2.0, -0.12), skin)
				s.box(Vector3(iw, 0.5, 0.26), Vector3(mid, 0.25, -0.1), DEEP)
				if iw > 1.2:
					s.box(Vector3(iw - 0.5, 0.04, 0.03), Vector3(mid, 1.0, -0.01), DEEP)
					s.box(Vector3(iw - 0.5, 0.04, 0.03), Vector3(mid, 2.4, -0.01), DEEP)
		x += w
	# over the bays: the board for the sign, two ledges, a row of blocks
	s.box(Vector3(wide, 0.62, 0.3), Vector3(0, top + 0.36, -0.02), opts.get("board", trim))
	s.box(Vector3(wide + 0.06, 0.08, 0.52), Vector3(0, top + 0.71, 0.04), skin)
	s.box(Vector3(wide, high - top - 0.75, 0.3), Vector3(0, (high + top + 0.75) / 2.0, -0.05), skin)
	for k in int(wide / 0.62):
		s.box(Vector3(0.18, 0.14, 0.16), Vector3(-wide / 2.0 + 0.31 + k * 0.62, high - 0.2, 0.14), skin)
	s.box(Vector3(wide + 0.1, 0.12, 0.62), Vector3(0, high - 0.05, 0.1), PALE)
	# the rest of the house's foot: roof, sides, back
	s.box(Vector3(wide, 0.2, 7.0), Vector3(0, high - 0.12, -3.6), DEEP)
	for e in [-1.0, 1.0]:
		s.box(Vector3(0.25, high - 0.1, 7.0), Vector3(e * (wide / 2.0 - 0.13), high / 2.0 - 0.05, -3.6), skin)
	s.box(Vector3(wide, high - 0.1, 0.2), Vector3(0, high / 2.0, -7.0), skin)
	if rooms.is_empty():
		s.box(Vector3(wide, high - 0.1, 0.1), Vector3(0, high / 2.0, -0.6), BLACK, Vector3.ZERO, 0.0)
	else:
		var a := INF
		var b := -INF
		for r in rooms:
			a = minf(a, r[0])
			b = maxf(b, r[1])
		_room(pl, a, b, deep, top, opts, light, rng)
		out.light = xf * Vector3((a + b) / 2.0, 2.3, -0.75)
		out.span = b - a
	if opts.has("awning"):
		_awning(s, float(opts.get("awning_x", 0.0)), float(opts.get("awning_w", wide - 0.3)), top + 0.02, 1.25, opts.awning[0], opts.awning[1])
	if opts.has("sign"):
		VetKit.words(pl.node, opts.sign, xf * Vector3(float(opts.get("sign_x", 0.0)), top + 0.36, 0.145), rad_to_deg(xf.basis.get_euler().y), 0.0062, opts.get("sign_col", Color("ffe2b0")), 56, float(opts.get("sign_lit", 1.1)))
	pl.pop(was)
	return out


## Striped cloth on a frame, a little slack between its ribs.
static func _awning(s: VetPortPile, x: float, w: float, y: float, out: float, one: Array, two: Array) -> void:
	var many := maxi(4, roundi(w / 0.42))
	for i in many:
		var a := x - w / 2.0 + w * i / many
		var b := a + w / many
		var c: Array = one if i % 2 == 0 else two
		var rows := []
		for k in 5:
			var u := k / 4.0
			var yy := y - 0.42 * u - 0.05 * sin(PI * u)
			rows.append(PackedVector3Array([Vector3(a, yy, 0.14 + out * u), Vector3((a + b) / 2.0, yy - 0.012, 0.14 + out * u), Vector3(b, yy, 0.14 + out * u)]))
		s.loft(rows, c, false, true)
		var e := y - 0.42
		s.loft([PackedVector3Array([Vector3(a, e, 0.14 + out), Vector3((a + b) / 2.0, e, 0.145 + out), Vector3(b, e, 0.14 + out)]),
			PackedVector3Array([Vector3(a, e - 0.1, 0.15 + out), Vector3((a + b) / 2.0, e - 0.19, 0.15 + out), Vector3(b, e - 0.1, 0.15 + out)])], c, false, true)
	s.rod(Vector3(x - w / 2.0, y - 0.43, 0.13 + out), Vector3(x + w / 2.0, y - 0.43, 0.13 + out), 0.016, DARK, 6)
	for e in [-1.0, 1.0]:
		s.rod(Vector3(x + e * (w / 2.0 - 0.03), y - 0.43, 0.13 + out), Vector3(x + e * (w / 2.0 - 0.03), y - 0.95, 0.14), 0.014, DARK, 6)
		s.rod(Vector3(x + e * (w / 2.0 - 0.03), y - 0.43, 0.13 + out), Vector3(x + e * (w / 2.0 - 0.03), y - 0.02, 0.14), 0.014, DARK, 6)


## A room behind glass, as deep as you can see into it. Its light is painted in
## a little (it glows by itself), the rest comes from the lamp in it.
static func _room(pl: Plot, a: float, b: float, deep: float, high: float, opts: Dictionary, light: Color, rng: RandomNumberGenerator) -> void:
	var s := pl.solid
	var w := b - a
	var mid := (a + b) / 2.0
	var wall: Color = opts.get("wall", Color("9a7a5a"))
	var tint := wall.lerp(light, 0.25)
	var back := paint(tint, 0.8, 0.0, 0.34)
	var dim := paint(tint.darkened(0.25), 0.8, 0.0, 0.22)
	s.quad(Vector3(a, 0, -deep), Vector3(b, 0, -deep), Vector3(b, high, -deep), Vector3(a, high, -deep), back)
	s.quad(Vector3(a, 0, -0.1), Vector3(a, 0, -deep), Vector3(a, high, -deep), Vector3(a, high, -0.1), dim)
	s.quad(Vector3(b, 0, -deep), Vector3(b, 0, -0.1), Vector3(b, high, -0.1), Vector3(b, high, -deep), dim)
	s.quad(Vector3(a, 0.06, -0.1), Vector3(b, 0.06, -0.1), Vector3(b, 0.06, -deep), Vector3(a, 0.06, -deep), paint("6b513a", 0.5, 0.0, 0.1))
	s.quad(Vector3(a, high, -deep), Vector3(b, high, -deep), Vector3(b, high, -0.1), Vector3(a, high, -0.1), dim)
	s.box(Vector3(w, 0.12, 0.05), Vector3(mid, 0.12, -deep + 0.02), DARK)
	var glow := paint(light, 0.5, 0.0, 2.4)
	for k in maxi(1, roundi(w / 2.4)):
		var lx := a + w * (k + 0.5) / maxi(1, roundi(w / 2.4))
		s.rod(Vector3(lx, high, -0.9), Vector3(lx, 2.36, -0.9), 0.008, BLACK, 4)
		s.lathe([[0.03, 0.12], [0.16, 0.02], [0.165, 0.0], [0.0, 0.0]], Vector3(lx, 2.28, -0.9), opts.get("shade", IRON), 12)
		s.ball(Vector3(lx, 2.25, -0.9), Vector3.ONE * 0.055, glow, 8)
	match String(opts.get("room", "")):
		"parts":
			_shelves(s, a + 0.15, b - 0.15, -deep + 0.2, [0.55, 1.05, 1.55, 2.05], func(x: float, y: float) -> void:
				var kind := rng.randi() % 4
				if kind == 0:
					s.box(Vector3(rng.randf_range(0.16, 0.3), rng.randf_range(0.12, 0.26), 0.22), Vector3(x, y + 0.1, -deep + 0.2), [WOOD, IRON, paint("7d858f"), paint("6e6332")][rng.randi() % 4])
				elif kind == 1:
					s.lathe([[0.0, 0.2], [0.08, 0.2], [0.09, 0.0]], Vector3(x, y, -deep + 0.2), [STEEL, BRASS, IRON][rng.randi() % 3], 10)
				elif kind == 2:
					s.rod(Vector3(x - 0.1, y + 0.07, -deep + 0.2), Vector3(x + 0.12, y + 0.07, -deep + 0.2), 0.07, IRON, 10)
				else:
					s.lathe([[0.05, 0.05], [0.1, 0.05], [0.1, 0.0], [0.05, 0.0]], Vector3(x, y + 0.08, -deep + 0.12), RUBBER, 12, Basis(Vector3.RIGHT, 1.2)))
			s.box(Vector3(1.5, 0.08, 0.6), Vector3(mid, 0.86, -1.2), OLD_WOOD)
			for e in [-0.65, 0.65]:
				s.box(Vector3(0.07, 0.84, 0.5), Vector3(mid + e, 0.42, -1.2), IRON)
			s.box(Vector3(0.36, 0.24, 0.28), Vector3(mid - 0.3, 1.02, -1.2), paint("8a4a30", 0.5, 0.3))
			s.rod(Vector3(mid + 0.2, 0.92, -1.3), Vector3(mid + 0.62, 0.92, -1.12), 0.03, STEEL)
			for k in 3:
				s.cable([Vector3(a + 0.3 + k * 0.12, 2.7, -0.7), Vector3(a + 0.24 + k * 0.12, 2.1, -0.7), Vector3(a + 0.36 + k * 0.12, 2.1, -0.7), Vector3(a + 0.3 + k * 0.12, 2.7, -0.7)], 0.016, RUBBER)
		"crystals":
			_shelves(s, a + 0.15, b - 0.15, -deep + 0.22, [0.6, 1.2, 1.8], func(x: float, y: float) -> void:
				if rng.randf() < 0.75:
					s.box(Vector3(0.14, 0.05, 0.14), Vector3(x, y + 0.025, -deep + 0.22), DARK)
					s.shards(Vector3(x, y + 0.05, -deep + 0.22), rng.randf_range(0.14, 0.34), 3, [CRYSTAL_HOT, CRYSTAL, paint("ffb0d8", 0.12, 0.2, 0.9, 1.0), paint("b6ffd8", 0.12, 0.2, 0.8, 1.0)][rng.randi() % 4], rng))
			s.box(Vector3(w * 0.7, 0.06, 0.5), Vector3(mid, 0.8, -0.55), paint("2a3550", 0.9))
			s.box(Vector3(w * 0.68, 0.74, 0.44), Vector3(mid, 0.4, -0.55), DARK)
			for k in int(w * 0.7 / 0.42):
				s.shards(Vector3(mid - w * 0.33 + 0.2 + k * 0.42, 0.83, -0.55 + rng.randf_range(-0.1, 0.1)), rng.randf_range(0.16, 0.46), 4, [CRYSTAL, CRYSTAL_HOT][rng.randi() % 2], rng)
		"lamps":
			for k in int(w / 0.5) * 2:
				var lx := rng.randf_range(a + 0.25, b - 0.25)
				var ly := rng.randf_range(1.5, 2.45)
				var lz := rng.randf_range(-deep + 0.4, -0.4)
				var c: Array = paint([Color("ffc27a"), Color("ff9a6a"), Color("bfeaff"), Color("ffe6b0"), Color("9be0c0")][rng.randi() % 5], 0.4, 0.0, 1.5)
				s.rod(Vector3(lx, high, lz), Vector3(lx, ly, lz), 0.005, BLACK, 4)
				if rng.randf() < 0.5:
					s.ball(Vector3(lx, ly - 0.1, lz), Vector3(0.1, 0.13, 0.1), c, 10)
				else:
					s.lathe([[0.03, 0.2], [0.12, 0.06], [0.12, 0.0], [0.05, -0.05]], Vector3(lx, ly - 0.2, lz), c, 8)
			_shelves(s, a + 0.15, b - 0.15, -deep + 0.2, [0.55, 1.1], func(x: float, y: float) -> void:
				s.lathe([[0.0, 0.3], [0.09, 0.26], [0.11, 0.14], [0.03, 0.12], [0.03, 0.03], [0.08, 0.0]], Vector3(x, y, -deep + 0.2), [WARM, BRASS, paint("bfeaff", 0.4, 0, 1.2)][rng.randi() % 3], 10))
		"cloth":
			_shelves(s, a + 0.15, b - 0.15, -deep + 0.22, [0.5, 0.95, 1.4, 1.85], func(x: float, y: float) -> void:
				var c := paint([Color("a33d2e"), Color("d9b45a"), Color("4a7a8a"), Color("7b5a86"), Color("d9cdb4"), Color("47705a")][rng.randi() % 6], 0.95, 0.0, 0.12)
				s.rod(Vector3(x, y + 0.08, -deep + 0.36), Vector3(x, y + 0.08, -deep + 0.06), 0.075, c, 10)
				if rng.randf() < 0.7:
					s.rod(Vector3(x + 0.08, y + 0.22, -deep + 0.36), Vector3(x + 0.08, y + 0.22, -deep + 0.06), 0.07, paint((c[0] as Color).lightened(0.2), 0.95, 0.0, 0.12), 10))
			for k in 2:
				var x := mid + (k * 2 - 1) * minf(w * 0.24, 0.9)
				s.rod(Vector3(x, 0.06, -0.8), Vector3(x, 1.0, -0.8), 0.02, IRON)
				s.lathe([[0.05, 1.62], [0.07, 1.55], [0.2, 1.46], [0.21, 1.3], [0.14, 1.08], [0.24, 0.8], [0.36, 0.34]], Vector3(x, 0, -0.8), paint(["7a3b5a", "31617a"][k], 0.95, 0.0, 0.08), 16)
		"tea":
			_shelves(s, a + 0.15, b - 0.15, -deep + 0.2, [1.25, 1.65, 2.05], func(x: float, y: float) -> void:
				s.lathe([[0.0, 0.2], [0.05, 0.2], [0.055, 0.17], [0.075, 0.16], [0.08, 0.0]], Vector3(x, y, -deep + 0.2), paint([Color("a07a36"), Color("5a7a6a"), Color("9a4a34"), Color("c8b894")][rng.randi() % 4], 0.5, 0.2, 0.06), 10))
			s.box(Vector3(w - 0.4, 0.9, 0.5), Vector3(mid, 0.45, -deep + 0.4), WOOD)
			s.box(Vector3(w - 0.3, 0.05, 0.6), Vector3(mid, 0.92, -deep + 0.4), STEEL)
			for k in 2:
				var x := mid - w * 0.22 + k * w * 0.4
				s.lathe([[0.0, 0.62], [0.03, 0.6], [0.12, 0.52], [0.17, 0.42], [0.17, 0.1], [0.12, 0.05], [0.14, 0.0]], Vector3(x, 0.94, -deep + 0.42), [BRASS, STEEL][k], 16)
				s.rod(Vector3(x, 1.06, -deep + 0.6), Vector3(x, 1.06, -deep + 0.72), 0.014, STEEL, 6)
			for k in int(w / 0.55):
				var x := a + 0.4 + k * 0.55 + rng.randf_range(-0.1, 0.1)
				s.lathe([[0.034, 0.07], [0.04, 0.07], [0.03, 0.0], [0.0, 0.0]], Vector3(x, 1.06, 0.04), PAPER if k % 2 else paint("6a8a9a", 0.4), 8)
		"water":
			for k in int(w / 0.5):
				s.box(Vector3(0.015, high - 0.2, 0.01), Vector3(a + 0.25 + k * 0.5, high / 2.0, -deep + 0.01), paint("5a7a8a", 0.4, 0, 0.1))
			s.box(Vector3(w * 0.62, 1.05, 0.45), Vector3(mid - w * 0.12, 0.52, -1.5), DEEP)
			s.box(Vector3(w * 0.64, 0.05, 0.6), Vector3(mid - w * 0.12, 1.07, -1.48), PALE)
			s.lathe([[0.0, 2.5], [0.2, 2.48], [0.42, 2.3], [0.42, 0.4], [0.3, 0.2], [0.3, 0.06]], Vector3(b - 0.62, 0, -deep + 0.6), STEEL, 18)
			for y in [0.7, 1.5, 2.2]:
				s.lathe([[0.43, 0.05], [0.44, 0.0], [0.43, -0.05]], Vector3(b - 0.62, y, -deep + 0.6), IRON, 18)
			s.lathe([[0.0, 0.03], [0.1, 0.03], [0.1, 0.0]], Vector3(b - 0.62, 1.8, -deep + 1.03), PAPER, 14, Basis(Vector3.RIGHT, PI / 2))
			s.box(Vector3(0.008, 0.08, 0.01), Vector3(b - 0.65, 1.785, -deep + 1.07), paint("c03020", 0.5, 0, 0.6), Vector3(0, 0, 50))
			s.box(Vector3(0.5, 0.7, 0.02), Vector3(mid - w * 0.2, 1.9, -deep + 0.02), PAPER)
		"hall":
			for k in 7:
				s.box(Vector3(minf(1.3, w * 0.5), 0.18, 0.28), Vector3(mid + w * 0.16, 0.15 + k * 0.18, -1.0 - k * 0.24), PALE)
			for k in 8:
				s.box(Vector3(0.24, 0.17, 0.1), Vector3(a + 0.25 + (k % 2) * 0.27, 1.1 + (k / 2) * 0.2, -deep + 0.06), BRASS)
			s.shards(Vector3(a + 0.4, 0.06, -1.5), 0.8, 4, CRYSTAL, rng)


static func _shelves(s: VetPortPile, a: float, b: float, z: float, rows: Array, put_: Callable) -> void:
	for y: float in rows:
		s.box(Vector3(b - a, 0.03, 0.34), Vector3((a + b) / 2.0, y - 0.015, z), OLD_WOOD, Vector3.ZERO, 0.0)
		var x := a + 0.16
		while x < b - 0.1:
			put_.call(x, y)
			x += 0.33
	for x in [a, b]:
		s.box(Vector3(0.04, float(rows[-1]) + 0.35, 0.34), Vector3(x, (float(rows[-1]) + 0.35) / 2.0, z), OLD_WOOD, Vector3.ZERO, 0.0)


# ================================================================ what stands about

## A bench of slats on iron legs, its long side along x, its back towards -z.
static func bench(s: VetPortPile, xf: Transform3D, w := 1.9) -> void:
	var was := s.push(xf)
	for i in 4:
		s.box(Vector3(w, 0.03, 0.095), Vector3(0, 0.405, -0.17 + i * 0.115), WOOD if i % 2 else OLD_WOOD)
	for i in 3:
		s.box(Vector3(w, 0.085, 0.026), Vector3(0, 0.56 + i * 0.115, -0.265 - i * 0.022), WOOD if i % 2 else OLD_WOOD, Vector3(-10, 0, 0))
	for e in [-1.0, 1.0]:
		var x: float = e * (w / 2.0 - 0.16)
		s.cable([Vector3(x, 0, 0.2), Vector3(x, 0.38, 0.17), Vector3(x, 0.385, -0.2), Vector3(x, 0.85, -0.33)], 0.018, DARK, 0.0, 6)
		s.cable([Vector3(x, 0.38, -0.12), Vector3(x, 0.2, -0.22), Vector3(x, 0, -0.27)], 0.018, DARK, 0.0, 6)
		s.box(Vector3(0.07, 0.02, 0.1), Vector3(x, 0.01, 0.2), DARK)
	s.pop(was)


## A stone tub with crystal growing in it instead of a tree.
static func planter(s: VetPortPile, xf: Transform3D, r: float) -> void:
	var was := s.push(xf)
	s.lathe([[0.0, 0.42], [r - 0.12, 0.42], [r - 0.12, 0.52], [r, 0.52], [r + 0.02, 0.46], [r - 0.08, 0.38], [r - 0.12, 0.08], [r - 0.02, 0.04], [r - 0.02, 0.0]], Vector3.ZERO, DEEP, 8)
	s.pop(was)


static func crate(s: VetPortPile, xf: Transform3D, size: Vector3, p: Array = []) -> void:
	var was := s.push(xf)
	var skin: Array = p if not p.is_empty() else paint("7d858f", 0.6, 0.2)
	s.box(size - Vector3(0.03, 0.02, 0.03), Vector3(0, size.y / 2.0, 0), skin)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			s.box(Vector3(0.06, size.y, 0.06), Vector3(x * (size.x - 0.05) / 2.0, size.y / 2.0, z * (size.z - 0.05) / 2.0), IRON)
	for y in [0.03, size.y - 0.03]:
		s.box(Vector3(size.x, 0.05, size.z), Vector3(0, y, 0), IRON)
	s.box(Vector3(size.x * 0.4, size.y * 0.25, size.z + 0.004), Vector3(0, size.y * 0.52, 0), HAZARD if int(size.x * 100) % 2 else DEEP, Vector3.ZERO, 0.0)
	s.pop(was)


## A water jug, twenty litres, with a cap and a grip.
static func jug(s: VetPortPile, xf: Transform3D, p: Array = []) -> void:
	var was := s.push(xf)
	var c: Array = p if not p.is_empty() else paint("4f7fa0", 0.4, 0.0)
	s.lathe([[0.0, 0.44], [0.045, 0.44], [0.045, 0.37], [0.09, 0.34], [0.145, 0.28], [0.15, 0.24], [0.14, 0.2], [0.15, 0.16], [0.15, 0.03], [0.12, 0.0]], Vector3.ZERO, c, 12)
	s.lathe([[0.0, 0.47], [0.05, 0.47], [0.05, 0.42]], Vector3.ZERO, PAPER, 10)
	s.cable([Vector3(0.05, 0.36, 0), Vector3(0.1, 0.44, 0), Vector3(0.15, 0.38, 0), Vector3(0.145, 0.28, 0)], 0.012, c, 0.0, 5)
	s.pop(was)


static func bin(s: VetPortPile, xf: Transform3D) -> void:
	var was := s.push(xf)
	s.lathe([[0.0, 0.86], [0.2, 0.84], [0.25, 0.78], [0.25, 0.74], [0.23, 0.72], [0.21, 0.02], [0.2, 0.0]], Vector3.ZERO, IRON, 12)
	for y in [0.2, 0.5]:
		s.lathe([[0.222, 0.03], [0.234, 0.0], [0.222, -0.03]], Vector3(0, y, 0), DARK, 12)
	s.pop(was)


static func cone(s: VetPortPile, xf: Transform3D) -> void:
	var was := s.push(xf)
	s.box(Vector3(0.34, 0.03, 0.34), Vector3(0, 0.015, 0), RUBBER)
	s.lathe([[0.02, 0.5], [0.05, 0.36]], Vector3.ZERO, HAZARD, 12)
	s.lathe([[0.05, 0.36], [0.085, 0.22]], Vector3.ZERO, PAPER, 12)
	s.lathe([[0.085, 0.22], [0.13, 0.03]], Vector3.ZERO, HAZARD, 12)
	s.pop(was)


## A pillar tap for the whole street: two spouts, a wheel, a lamp that says no.
static func standpipe(s: VetPortPile, xf: Transform3D) -> void:
	var was := s.push(xf)
	s.box(Vector3(1.5, 0.14, 0.9), Vector3(0, 0.07, 0), DEEP)
	s.box(Vector3(1.3, 0.03, 0.7), Vector3(0, 0.145, 0), DARK)
	s.lathe([[0.0, 1.5], [0.1, 1.48], [0.17, 1.4], [0.17, 1.28], [0.13, 1.24], [0.13, 0.36], [0.2, 0.28], [0.22, 0.14]], Vector3.ZERO, paint("5f7f95", 0.5, 0.4), 14)
	for e in [-1.0, 1.0]:
		s.cable([Vector3(e * 0.1, 1.02, 0), Vector3(e * 0.3, 1.06, 0), Vector3(e * 0.42, 1.0, 0), Vector3(e * 0.43, 0.88, 0)], 0.028, BRASS, 0.0, 8)
		s.lathe([[0.04, 0.03], [0.04, -0.03]], Vector3(e * 0.43, 0.88, 0), BRASS, 8)
		s.rod(Vector3(e * 0.26, 1.06, 0), Vector3(e * 0.26, 1.17, 0), 0.01, IRON, 5)
		s.rod(Vector3(e * 0.26 - 0.06, 1.17, 0), Vector3(e * 0.26 + 0.06, 1.17, 0), 0.012, IRON, 5)
	s.ball(Vector3(0, 1.55, 0), Vector3.ONE * 0.05, paint("ff5a38", 0.4, 0, 2.6), 10)
	s.box(Vector3(0.24, 0.3, 0.02), Vector3(0, 0.98, 0.135), PAPER)
	s.pop(was)


## A notice, one of a few, pasted a bit crooked.
static func poster(pl: Plot, xf: Transform3D, w: float, h: float, words: String, back: Color, ink: Color, px := 0.0016) -> void:
	var s := pl.solid
	var was := s.push(xf)
	s.box(Vector3(w, h, 0.006), Vector3(0, 0, 0.004), paint(back, 0.9), Vector3.ZERO, 0.0)
	s.pop(was)
	if words != "":
		var l := VetKit.words(pl.node, words, xf * Vector3(0, 0, 0.0085), 0, px, ink, 48, 0.55)
		l.basis = xf.basis
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Washing across an alley or under a window: a line with cloths on it.
static func washing(s: VetPortPile, a: Vector3, b: Vector3, rng: RandomNumberGenerator) -> void:
	s.cable([a, b], 0.006, PAPER, 0.18, 4)
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP)
	var u := 0.12
	while u < 0.88:
		var w := rng.randf_range(0.3, 0.6)
		var h := rng.randf_range(0.4, 0.85)
		var p := a.lerp(b, u) - Vector3(0, 0.18 * 4.0 * u * (1.0 - u), 0)
		var c := paint([Color("b9b2a0"), Color("7a4a4a"), Color("4a6a80"), Color("8a8a70"), Color("6a5a7a")][rng.randi() % 5], 0.95)
		var rows := []
		for k in 4:
			var row := PackedVector3Array()
			for j in 5:
				row.append(p + way * w * (j / 4.0) * (1.0 - 0.05 * k) + Vector3(0, -h * k / 3.0, 0) + side * sin(j * 1.9 + u * 9.0) * 0.035 * k)
			rows.append(row)
		s.loft(rows, c, false, true)
		u += (w + rng.randf_range(0.08, 0.3)) / a.distance_to(b)


## A small balcony with a rail, something on it.
static func balcony(s: VetPortPile, xf: Transform3D, w: float, rng: RandomNumberGenerator, lit := true) -> void:
	var was := s.push(xf)
	s.box(Vector3(w, 0.14, 1.0), Vector3(0, -0.07, 0.5), DEEP)
	for e in [-1.0, 1.0]:
		s.cable([Vector3(e * w * 0.35, -0.1, 0.85), Vector3(e * w * 0.35, -0.5, 0.1)], 0.035, DARK, 0.0, 5)
	for y in [0.5, 1.0]:
		s.rod(Vector3(-w / 2.0, y, 0.97), Vector3(w / 2.0, y, 0.97), 0.018, DARK, 5)
		for e in [-1.0, 1.0]:
			s.rod(Vector3(e * w / 2.0, y, 0.97), Vector3(e * w / 2.0, y, 0.0), 0.018, DARK, 5)
	for k in int(w / 0.16):
		s.rod(Vector3(-w / 2.0 + 0.08 + k * 0.16, 0, 0.97), Vector3(-w / 2.0 + 0.08 + k * 0.16, 1.0, 0.97), 0.009, DARK, 4)
	s.box(Vector3(w * 0.8, 2.1, 0.12), Vector3(0, 1.05, 0.02), DARK)
	var c: Array = paint(WARM_LIGHT, 0.6, 0.0, 1.0 if lit else 0.0)
	if not lit:
		c = BLACK
	s.box(Vector3(w * 0.34, 1.9, 0.05), Vector3(-w * 0.19, 1.0, 0.08), c, Vector3.ZERO, 0.0)
	s.box(Vector3(w * 0.34, 1.9, 0.05), Vector3(w * 0.19, 1.0, 0.08), c, Vector3.ZERO, 0.0)
	match rng.randi() % 3:
		0: s.shards(Vector3(w * 0.3, 0, 0.6), 0.5, 4, CRYSTAL, rng)
		1: washing(s, Vector3(-w * 0.45, 1.75, 0.8), Vector3(w * 0.45, 1.75, 0.8), rng)
		2:
			s.box(Vector3(0.5, 0.4, 0.4), Vector3(w * 0.25, 0.2, 0.5), WOOD)
			jug(s, put(Vector3(-w * 0.25, 0, 0.6)))
	s.pop(was)


# ================================================================ what flies, parked

static func _ring(z: float, y: float, hw: float, hh: float, k := 3.0, m := 20, flat := 0.0) -> PackedVector3Array:
	var o := PackedVector3Array()
	for j in m:
		var a := TAU * j / m
		var c := cos(a)
		var s := sin(a)
		var p := Vector3(signf(c) * pow(absf(c), 2.0 / k) * hw, y + signf(s) * pow(absf(s), 2.0 / k) * hh, z)
		if flat > 0.0 and p.y < y:
			p.y = y + (p.y - y) * (1.0 - flat)
		o.append(p)
	return o


## A speeder at the kerb, on its two skids. Its nose is towards +z. kind 0: an
## open one with a windscreen, 1: a van for goods, 2: a small one with one seat.
static func speeder(pl: Plot, xf: Transform3D, kind: int, col: Color, rng: RandomNumberGenerator) -> Vector3:
	var s := pl.solid
	var was := pl.push(xf)
	var skin := paint(col, 0.38, 0.3)
	var dark := paint(col.darkened(0.55), 0.5, 0.3)
	var size := Vector3(1.6, 1.3, 4.0)
	match kind:
		0:
			var y := 0.62
			s.loft([_ring(2.02, y - 0.02, 0.10, 0.05), _ring(1.95, y - 0.01, 0.42, 0.13), _ring(1.6, y, 0.6, 0.2), _ring(0.9, y + 0.03, 0.74, 0.25), _ring(0.1, y + 0.03, 0.8, 0.27),
				_ring(-0.9, y + 0.04, 0.78, 0.28), _ring(-1.5, y + 0.05, 0.62, 0.24), _ring(-1.75, y + 0.05, 0.4, 0.16)], skin, true, false, 3)
			s.loft([_ring(1.7, y - 0.17, 0.5, 0.08), _ring(0.0, y - 0.22, 0.7, 0.09), _ring(-1.5, y - 0.17, 0.5, 0.08)], dark, true, false, 3)
			# the hole you sit in, two seats, a wheel
			s.box(Vector3(1.2, 0.05, 1.5), Vector3(0, y + 0.285, -0.18), dark, Vector3.ZERO, 0.02)
			s.box(Vector3(1.08, 0.04, 1.36), Vector3(0, y + 0.305, -0.18), BLACK, Vector3.ZERO, 0.0)
			for e in [-0.29, 0.29]:
				s.box(Vector3(0.44, 0.14, 0.5), Vector3(e, y + 0.36, -0.3), paint("5a3a2a", 0.7), Vector3(4, 0, 0), 0.05)
				s.box(Vector3(0.44, 0.46, 0.13), Vector3(e, y + 0.56, -0.62), paint("5a3a2a", 0.7), Vector3(-14, 0, 0), 0.05)
			s.box(Vector3(1.1, 0.16, 0.2), Vector3(0, y + 0.34, 0.5), dark, Vector3(-20, 0, 0), 0.04)
			s.lathe([[0.14, 0.012], [0.155, 0.0], [0.14, -0.012]], Vector3(-0.29, y + 0.5, 0.28), BLACK, 14, Basis(Vector3.RIGHT, 1.1))
			var rows := []
			for i in 4:
				var u := i / 3.0
				var row := PackedVector3Array()
				for j in 9:
					var a := lerpf(-1.15, 1.15, j / 8.0)
					row.append(Vector3(sin(a) * (0.66 - 0.1 * u), y + 0.29 + 0.34 * u, 0.32 + cos(a) * (0.42 - 0.12 * u) - 0.22 * u))
				rows.append(row)
			pl.pane.loft(rows, paint(Color(0.5, 0.75, 1.0, 0.12)), false)
			# two engines on short wings
			for e in [-1.0, 1.0]:
				s.box(Vector3(0.36, 0.05, 0.6), Vector3(e * 0.86, y + 0.12, -1.05), dark, Vector3(0, 0, e * 10))
				_pod(s, Vector3(e * 1.08, y + 0.17, -1.0), 0.19, 1.35, skin, dark)
			s.box(Vector3(0.05, 0.3, 0.5), Vector3(0, y + 0.42, -1.4), skin, Vector3(-18, 0, 0), 0.02)
			size = Vector3(2.5, 1.2, 4.0)
		1:
			var y := 0.95
			s.loft([_ring(2.3, y - 0.35, 0.5, 0.16, 4.0), _ring(2.2, y - 0.28, 0.82, 0.28, 4.5), _ring(1.75, y - 0.16, 0.92, 0.42, 5.0), _ring(1.15, y + 0.1, 0.96, 0.72, 6.0), _ring(0.8, y + 0.16, 0.98, 0.8, 7.0)], skin, true, false, 1)
			s.box(Vector3(1.98, 1.72, 2.9), Vector3(0, y + 0.18, -0.68), paint(col.lerp(Color("8a94a0"), 0.55), 0.55, 0.25), Vector3.ZERO, 0.06)
			for k in 5:
				s.box(Vector3(2.02, 1.6, 0.05), Vector3(0, y + 0.18, 0.55 - k * 0.6), dark)
			s.box(Vector3(2.0, 0.2, 4.2), Vector3(0, y - 0.72, -0.1), DARK, Vector3.ZERO, 0.05)
			for e in [-1.0, 1.0]:
				pl.pane.quad(Vector3(e * 0.985, y + 0.2, 1.55), Vector3(e * 0.985, y + 0.2, 0.95), Vector3(e * 0.95, y + 0.66, 0.95), Vector3(e * 0.95, y + 0.56, 1.35), paint(Color(0.5, 0.75, 1.0, 0.5)), true)
				s.box(Vector3(0.05, 0.05, 2.7), Vector3(e * 1.0, y + 0.95, -0.7), IRON)
				_pod(s, Vector3(e * 0.62, y - 0.5, -2.25), 0.2, 0.55, IRON, dark)
				s.box(Vector3(0.9, 1.4, 0.03), Vector3(e * 0.46, y + 0.16, -2.15), paint(col.darkened(0.2), 0.5, 0.2))
				s.box(Vector3(0.04, 0.3, 0.05), Vector3(e * 0.12, y + 0.1, -2.19), STEEL)
			pl.pane.quad(Vector3(-0.8, y + 0.12, 1.86), Vector3(0.8, y + 0.12, 1.86), Vector3(0.76, y + 0.62, 1.2), Vector3(-0.76, y + 0.62, 1.2), paint(Color(0.5, 0.75, 1.0, 0.5)), true)
			for k in 3:
				s.rod(Vector3(-0.7 + k * 0.7, y + 1.06, 0.3), Vector3(-0.7 + k * 0.7, y + 1.06, -1.9), 0.05, IRON, 6)
			size = Vector3(2.1, 2.0, 4.8)
		_:
			var y := 0.55
			s.loft([_ring(1.5, y + 0.02, 0.05, 0.04), _ring(1.35, y + 0.03, 0.16, 0.09), _ring(0.7, y + 0.08, 0.22, 0.15), _ring(0.1, y + 0.05, 0.2, 0.14), _ring(-0.6, y + 0.08, 0.26, 0.17), _ring(-1.0, y + 0.08, 0.18, 0.12)], skin, true, false, 3)
			s.box(Vector3(0.28, 0.1, 0.62), Vector3(0, y + 0.24, -0.35), paint("3a2a22", 0.7), Vector3(-3, 0, 0), 0.04)
			s.rod(Vector3(-0.36, y + 0.42, 0.42), Vector3(0.36, y + 0.42, 0.42), 0.016, BLACK, 6)
			s.rod(Vector3(0, y + 0.2, 0.55), Vector3(0, y + 0.42, 0.42), 0.024, IRON, 6)
			for e in [-1.0, 1.0]:
				s.box(Vector3(0.05, 0.03, 0.5), Vector3(e * 0.32, y - 0.2, -0.1), DARK)
				s.rod(Vector3(e * 0.12, y + 0.02, 1.2), Vector3(e * 0.34, y - 0.02, 1.75), 0.022, IRON, 6)
				s.box(Vector3(0.3, 0.02, 0.24), Vector3(e * 0.36, y - 0.03, 1.8), dark, Vector3(0, e * 12, 0))
				_pod(s, Vector3(e * 0.24, y - 0.02, -0.85), 0.1, 0.6, IRON, dark)
			size = Vector3(1.0, 1.1, 3.0)
	# what it stands on, its lamps
	for e in [-1.0, 1.0]:
		var x: float = e * (0.5 if kind != 2 else 0.2)
		s.box(Vector3(0.09, 0.04, size.z * 0.42), Vector3(x, 0.025, -0.1), IRON)
		for z in [-0.5, 0.4]:
			s.rod(Vector3(x, 0.04, z), Vector3(x * 0.8, 0.45, z), 0.026, IRON, 6)
		var back := -1.78 if kind == 0 else (-2.17 if kind == 1 else -1.02)
		s.box(Vector3(0.16 if kind != 2 else 0.06, 0.05, 0.03), Vector3(e * (0.26 if kind == 0 else (0.8 if kind == 1 else 0.1)), 0.7 if kind != 1 else 0.5, back), paint("d8301c", 0.4, 0.0, 0.7))
		s.box(Vector3(0.18 if kind != 2 else 0.05, 0.06, 0.04), Vector3(e * (0.3 if kind == 0 else (0.62 if kind == 1 else 0.06)), 0.62 if kind != 1 else 0.66, 1.93 if kind == 0 else (2.24 if kind == 1 else 1.38)), paint("dff2ff", 0.3, 0.0, 0.35))
	pl.pop(was)
	return size


static func _pod(s: VetPortPile, mid: Vector3, r: float, l: float, skin: Array, dark: Array) -> void:
	var b := Basis(Vector3.RIGHT, PI / 2.0)      # the lathe's height along z
	s.lathe([[r * 0.55, l * 0.5], [r * 0.9, l * 0.46], [r, l * 0.3], [r * 1.02, 0.0], [r * 0.9, -l * 0.35], [r * 0.66, -l * 0.5]], mid, skin, 16, b)
	s.lathe([[0.0, l * 0.44], [r * 0.56, l * 0.5]], mid, BLACK, 16, b)
	s.lathe([[r * 1.04, l * 0.1], [r * 1.07, l * 0.04], [r * 1.04, -l * 0.02]], mid, dark, 16, b)
	s.lathe([[r * 0.64, -l * 0.5], [r * 0.3, -l * 0.38], [0.0, -l * 0.38]], mid, paint("3a4658", 0.5, 0.4), 14, b)


# ================================================================ the food cart

## The dumpling cart: two big wheels, a steel top, a stack of steamer baskets
## with a lid, a pot, a striped roof with a string of little lamps. You stand
## before it at +z, the man behind it at -z. Gives back what moves: lid,
## dumplings (six in the top basket), steam_at, light_at, paper (a pile of it).
const CART_TOP := 0.98
const BASKET := Vector3(-0.42, 1.36, 0.02)      # the floor of the top basket

static func cart(up: Node3D, at: Vector3, yaw: float, _open := true) -> Dictionary:
	var n := Node3D.new()
	n.name = "Cart"
	up.add_child(n)
	n.transform = put(at, yaw)
	VetProps.put(n, "food_cart", Vector3.ZERO)
	# the steamers on their plate, and the paper he wraps in
	var s := VetPortPile.new()
	var cane := paint("6e5636", 0.85)
	var hoop := paint("4a3822", 0.85)
	for i in 2:
		var y := CART_TOP + 0.03 + i * 0.15
		s.lathe([[0.19, 0.15], [0.21, 0.15], [0.21, 0.0], [0.19, 0.0]], Vector3(BASKET.x, y, BASKET.z), cane, 24)
		s.lathe([[0.213, 0.03], [0.217, 0.015], [0.213, 0.0]], Vector3(BASKET.x, y + 0.11, BASKET.z), hoop, 24)
	s.lathe([[0.19, 0.1], [0.21, 0.1], [0.21, 0.0], [0.19, 0.0], [0.19, 0.1]], Vector3(BASKET.x, BASKET.y - 0.03, BASKET.z), cane, 24)
	s.lathe([[0.0, 0.0], [0.195, 0.0]], Vector3(BASKET.x, BASKET.y, BASKET.z), paint("55432a", 0.9), 24)
	s.lathe([[0.0, 0.05], [0.2, 0.05], [0.23, 0.0]], Vector3(BASKET.x, CART_TOP - 0.02, BASKET.z), IRON, 20)
	s.box(Vector3(0.17, 0.035, 0.17), Vector3(0.02, CART_TOP + 0.018, 0.3), PAPER)
	# what it costs, on a slate at the edge
	var slate := Basis(Vector3.RIGHT, deg_to_rad(-12))
	var stands := Vector3(0.52, CART_TOP + 0.075, 0.40)
	s.box(Vector3(0.34, 0.15, 0.014), stands, paint("241f1b", 0.8), Vector3(-12, 0, 0), 0.0)
	for e in [-0.17, 0.17]:
		s.box(Vector3(0.018, 0.165, 0.022), stands + Vector3(e, 0, 0), OLD_WOOD, Vector3(-12, 0, 0), 0.0)
	s.commit(n, own(0.05), true, "Pots")
	VetProps.put(n, "pot", Vector3(0.22, CART_TOP, -0.06), 30, 1.15)
	for e in [["bowl", 0.72, 0.16, 0], ["tin_oil", 0.60, -0.28, 20], ["jar", 0.78, -0.24, 70], ["tin", 0.47, -0.33, 0], ["plate", 0.86, 0.06, 0]]:
		VetProps.put(n, e[0], Vector3(e[1], CART_TOP, e[2]), e[3])
	VetKit.words(n, "STEAMED BUNS", Vector3(-0.02, 0.80, 0.4625), 0, 0.0020, Color("b8a27c"), 48, 0.7)
	var price := VetKit.words(n, "2 CREDITS", Vector3.ZERO, 0, 0.0013, Color("e6d3a4"), 48, 0.75)
	price.transform = Transform3D(slate, stands + slate * Vector3(0, 0, 0.0085))
	# the lid and what is under it
	var l := VetPortPile.new()
	l.lathe([[0.0, 0.085], [0.1, 0.078], [0.18, 0.05], [0.215, 0.01], [0.215, -0.02], [0.2, -0.02], [0.18, 0.03], [0.0, 0.06]], Vector3.ZERO, paint("7d623e", 0.85), 24)
	l.cable([Vector3(-0.045, 0.075, 0), Vector3(-0.03, 0.115, 0), Vector3(0.03, 0.115, 0), Vector3(0.045, 0.075, 0)], 0.011, paint("4a3822", 0.85), 0.0, 6)
	var lid := l.commit(n, own(0.05), true, "Lid")
	lid.position = BASKET + Vector3(0, 0.09, 0)
	var buns: Array = []
	for i in 6:
		var a := TAU * i / 5.0
		var b := bun()
		n.add_child(b)
		b.position = BASKET + (Vector3(sin(a), 0, cos(a)) * 0.115 if i < 5 else Vector3.ZERO) + Vector3(0, 0.004, 0)
		b.rotation.y = a
		buns.append(b)
	return {"node": n, "lid": lid, "buns": buns, "steam_at": BASKET + Vector3(0, 0.05, 0), "pot_at": Vector3(0.22, CART_TOP + 0.24, -0.06), "light_at": VetProps.bulb_of("food_cart") - Vector3(0, 0.07, -0.1), "paper_at": Vector3(0.02, CART_TOP + 0.04, 0.3)}


static var _bun: ArrayMesh

## A steamed bun, about this big, pleated at the top. It stands on its foot.
static func bun() -> MeshInstance3D:
	if _bun == null:
		var s := VetPortPile.new()
		var dough := paint("eadfc6", 0.7)
		var rings := []
		for e in [[0.028, 0.0], [0.043, 0.008], [0.048, 0.022], [0.043, 0.038], [0.028, 0.05], [0.012, 0.056], [0.004, 0.062]]:
			var ring := PackedVector3Array()
			for j in 24:
				var a := TAU * j / 24.0 + float(e[1]) * 9.0
				var k: float = 1.0 + 0.09 * sin(a * 9.0) * smoothstep(0.02, 0.05, e[1])
				ring.append(Vector3(sin(a) * e[0] * k, e[1], cos(a) * e[0] * k))
			rings.append(ring)
		s.loft(rings, dough, true, false, 3)
		_bun = s.mesh()
	var mi := MeshInstance3D.new()
	mi.name = "Bun"
	mi.mesh = _bun
	mi.material_override = own(0.0)
	return mi


## A square of paper, half folded round something.
static func wrap() -> MeshInstance3D:
	var s := VetPortPile.new()
	var rows := []
	for i in 6:
		var r: float = [0.012, 0.03, 0.045, 0.052, 0.056, 0.06][i]
		var y: float = [-0.006, -0.004, 0.006, 0.024, 0.04, 0.052][i]
		var ring := PackedVector3Array()
		for j in 16:
			var a := TAU * j / 16.0
			var k := 1.0 + (0.16 * sin(a * 4.0 + 0.6) + 0.05 * sin(a * 7.0)) * (i / 5.0)
			ring.append(Vector3(sin(a) * r * k, y + 0.012 * sin(a * 4.0) * (i / 5.0), cos(a) * r * k))
		rows.append(ring)
	s.loft(rows, PAPER, true, true)
	var mi := MeshInstance3D.new()
	mi.name = "Paper"
	mi.mesh = s.mesh()
	mi.material_override = own(0.0)
	return mi
