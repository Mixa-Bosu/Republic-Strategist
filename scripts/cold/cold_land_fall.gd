class_name ColdLandFall
extends Node3D
## "Four minutes, Commander." The whole row fires, the black wall breaks up and
## goes down, and its dust rolls over the field to where you stand. Everything in
## it hangs on one clock, and what flies and rolls is moved by the shaders: a
## handful of draws, as smooth as the picture is fast, the same every time.
##
##   var f := ColdLandFall.new(); place.add_child(f); f.make(place, wall, guns)
##   f.begin()                    the first shells leave now
##   f.tick(dt)
##   f.fires                      0 to 1: how bright it is over there just now
##   f.dust                       0 to 1: how thick it is round you
##   lands (signal): a blast you feel, 1.0 = the hardest ; rolls (signal): it's here ; flat (signal): there's nothing left to fall

signal rolls
signal lands(hard: float)
signal flat

const FLIES := 0.62               ## seconds a shell is on its way
const HERE := 11.6                ## when the dust gets to you
const FLAT := 21.5                ## ... and when it's over
const DUST := "
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rolling dust. The instance's place is where a puff begins; the lengths of its
// axes: how big it is then, how big it gets, how far it rolls towards you.
// COLOR: seconds it lives, metres it rises, how hot, how thick.
// CUSTOM: when it's born, a number of its own, how quickly it spends itself, 1 = again and again
// (0.3: it keeps low, along the ground).
// (no repeat: a puff turns in its square, and in the corners you'd see the next one)
uniform sampler2D t0 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t1 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
uniform float clock = -1.0;
uniform float fires = 0.0;
uniform float wall = -96.0;
varying flat vec4 own;
varying flat vec2 spin;
varying flat vec3 lit;
varying flat float soft;
float h(float n) { return fract(sin(n * 91.17 + 3.1) * 43758.5453); }
float ground(float z) { return -4.6 * smoothstep(-15.0, -58.0, z); }
void vertex() {
	float s = INSTANCE_CUSTOM.y * 100.0;
	float life = COLOR.r;
	float t = clock - INSTANCE_CUSTOM.x;
	if (INSTANCE_CUSTOM.w > 0.5 && t > 0.0) { t = mod(t, life); }
	float k = 1.0 - exp(-max(t, 0.0) / INSTANCE_CUSTOM.z);
	float size = mix(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), sqrt(k));
	float rolls = length(MODEL_MATRIX[2].xyz) - 1.0;
	vec3 p = MODEL_MATRIX[3].xyz;
	p.z += rolls * k;
	p.x += (h(s) - 0.5) * (rolls * 0.45 + size * 0.5) * k;
	p.y += COLOR.g * k;
	// (it tumbles forward over itself as it comes)
	float turn = 0.55 * t * exp(-t * 0.10) * (0.6 + 0.8 * h(s + 1.0));
	p.y += sin(turn * 2.1 + s) * size * 0.10 * step(4.0, rolls);
	bool low = INSTANCE_CUSTOM.w > 0.2 && INSTANCE_CUSTOM.w < 0.4;
	p.y = max(p.y, ground(p.z) + size * (0.24 + 0.16 * h(s + 2.0)) * (low ? 0.35 : 1.0));
	float in_ = smoothstep(0.0, 0.10 * life, t);
	float a = COLOR.a * in_ * (1.0 - smoothstep(0.45, 1.0, t / life)) * step(0.0, t) * step(t, life);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	float far = -v.z;
	a *= smoothstep(1.2, 7.0, far - size * 0.15);
	if (a < 0.004) { size = 0.0; }
	float w = h(s + 3.0) * TAU + turn * (h(s + 4.0) > 0.5 ? 1.0 : -1.0) * 0.6;
	spin = vec2(sin(w), cos(w));
	own = vec4(a, h(s + 5.0), size, s);
	soft = low ? 0.55 : size * 0.12 + 0.3;
	// What lights it: the night from above, the fires behind it, our own lamps in front.
	float hot = COLOR.b * exp(-t * 1.5);
	float near_wall = exp(-max(p.z - wall, 0.0) / 34.0);
	lit = vec3(1.0, 0.46, 0.17) * (hot * 2.4 + fires * near_wall * 0.62) + vec3(0.95, 0.66, 0.42) * 0.20 * smoothstep(-34.0, -12.0, p.z);
	v.xy += VERTEX.xy * size;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
float thick(vec2 u, float which) {
	return which > 0.5 ? texture(t0, u).a : texture(t1, u).a;
}
void fragment() {
	vec2 q = UV - 0.5;
	vec2 u = vec2(q.x * spin.y - q.y * spin.x, q.x * spin.x + q.y * spin.y) + 0.5;
	vec2 up = vec2(-spin.x, spin.y) * -0.10;
	float d = thick(u, own.y);
	float above = thick(clamp(u + up, 0.0, 1.0), own.y);
	float light_ = clamp(0.62 + (d - above) * 1.5 - q.y * 0.55, 0.0, 1.3);
	vec3 night = mix(vec3(0.050, 0.044, 0.066), vec3(0.235, 0.215, 0.285), light_);
	ALBEDO = night + lit * (0.35 + 0.65 * light_) * mix(0.75, 1.25, own.y);
	float z = texture(dt, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	ALPHA = clamp(d * 1.55, 0.0, 1.0) * own.x * clamp(gap / soft, 0.0, 1.0);
}
"
const BLAZE := "
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// What burns: fireballs (0), the star in the first moment (1), hot pieces that
// fly (2) and the flames afterwards (3). The instance's place is where it
// begins; its axes: how big it is then, how big it gets, and for a hot piece
// which way it flies. CUSTOM: when, its own number, how long, which of the four.
uniform sampler2D fire : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dot_ : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D flame : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock = -1.0;
uniform float veil = 0.0;      // the dust that lies between you and the flames
varying flat vec4 own;
varying flat vec2 spin;
varying flat vec3 col;
float h(float n) { return fract(sin(n * 91.17 + 3.1) * 43758.5453); }
void vertex() {
	float s = INSTANCE_CUSTOM.y * 100.0;
	float kind = floor(INSTANCE_CUSTOM.w + 0.5);
	float life = INSTANCE_CUSTOM.z;
	float t = clock - INSTANCE_CUSTOM.x;
	float u = clamp(t / life, 0.0, 1.0);
	float size = mix(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0 - pow(1.0 - u, 3.0));
	vec3 p = MODEL_MATRIX[3].xyz;
	vec2 to = VERTEX.xy * size;
	float w = h(s) * TAU;
	spin = vec2(sin(w), cos(w));
	float a = step(0.0, t) * step(t, life);
	vec4 v;
	if (kind < 0.5) {
		p += vec3(h(s + 1.0) - 0.5, h(s + 2.0) * 0.7, h(s + 3.0) * 0.6) * size * 0.7;
		col = mix(vec3(1.0, 0.80, 0.42), vec3(0.85, 0.22, 0.05), smoothstep(0.05, 0.7, u)) * 1.9 * pow(1.0 - u, 1.6);
		v = VIEW_MATRIX * vec4(p, 1.0);
	} else if (kind < 1.5) {
		col = vec3(1.0, 0.74, 0.42) * 0.85 * pow(1.0 - u, 2.2);
		v = VIEW_MATRIX * vec4(p, 1.0);
		v.z += 1.5;
	} else if (kind < 2.5) {
		vec3 way = MODEL_MATRIX[2].xyz;
		vec3 q = p + way * t - vec3(0.0, 4.9, 0.0) * t * t;
		vec3 vel = way - vec3(0.0, 9.8, 0.0) * t;
		a *= step(-5.2, q.y);
		v = VIEW_MATRIX * vec4(q, 1.0);
		vec2 along = (VIEW_MATRIX * vec4(vel, 0.0)).xy;
		along = length(along) > 0.01 ? normalize(along) : vec2(0.0, 1.0);
		float thin = max(0.05, -v.z * 0.0011);
		float long_ = thin * 2.0 + length(vel) * 0.045;
		to = along * VERTEX.y * long_ * 2.0 + vec2(-along.y, along.x) * VERTEX.x * thin * 2.6;
		spin = vec2(0.0, 1.0);
		col = mix(vec3(1.0, 0.72, 0.36), vec3(0.9, 0.24, 0.05), u) * 1.6 * (1.0 - u);
	} else {
		t = max(t, 0.0);
		a = smoothstep(0.0, 2.5, t) * (1.0 - veil);
		float b = clock * (2.2 + 1.6 * h(s + 1.0)) + s;
		float beat = 0.80 + 0.13 * sin(b * 2.3) + 0.10 * sin(b * 5.1 + 1.0);
		to = vec2(VERTEX.x * (0.86 + 0.06 * sin(b * 3.7)), VERTEX.y + 0.42) * length(MODEL_MATRIX[1].xyz) * beat;
		to.x += sin(b * 1.9 + VERTEX.y * 3.0) * 0.10 * max(VERTEX.y + 0.4, 0.0) * length(MODEL_MATRIX[1].xyz);
		spin = vec2(0.0, 1.0);
		col = vec3(1.0, 0.47, 0.13) * 1.25;
		v = VIEW_MATRIX * vec4(p, 1.0);
	}
	if (a < 0.01) { to = vec2(0.0); }
	own = vec4(a, kind, u, s);
	v.xy += to;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	vec2 u = vec2(q.x * spin.y - q.y * spin.x, q.x * spin.x + q.y * spin.y) + 0.5;
	float d;
	vec3 c = col;
	if (own.y < 0.5) {
		vec4 x = texture(fire, u);
		float hole = smoothstep(own.z * 1.1 - 0.25, own.z * 1.1 + 0.15, x.a * (0.6 + 0.6 * x.r));
		d = x.a * hole;
		c = mix(c, vec3(1.0, 0.93, 0.78) * length(c), x.r * x.r * 0.55 * (1.0 - own.z));
	} else if (own.y < 1.5) {
		d = pow(max(0.0, 1.0 - length(q) * 2.0), 2.6);
	} else if (own.y < 2.5) {
		d = pow(max(0.0, 1.0 - length(q) * 2.0), 1.2);
	} else {
		vec4 x = texture(flame, u + vec2(sin(clock * 5.0 + own.w + u.y * 7.0) * 0.035 * (1.0 - u.y), 0.0));
		float halo = pow(max(0.0, 1.0 - length(q + vec2(0.0, -0.10)) * 2.0), 1.8) * 0.34;
		d = x.a * 0.95 + halo;
		c = mix(c, vec3(1.0, 0.80, 0.40) * 1.5, smoothstep(0.45, 0.95, x.a) * smoothstep(0.25, 0.85, u.y));
	}
	ALBEDO = c * d * own.x;
}
"
## Broken stone thrown out of the wall by a shell. The instance's place is the
## hit, its axes the piece's size; COLOR: the way it flies, m/s; CUSTOM: when,
## its own number, how hot it leaves, how light it is.
const RUBBLE := "
shader_type spatial;
render_mode cull_back, world_vertex_coords, shadows_disabled;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock = -1.0;
varying vec3 own;
varying vec3 q_;
float ground(float z) { return -4.6 * smoothstep(-15.0, -58.0, z); }
void vertex() {
	float t = clock - INSTANCE_CUSTOM.x;
	float s = INSTANCE_CUSTOM.y * 100.0;
	vec3 from = MODEL_MATRIX[3].xyz;
	vec3 o = VERTEX - from;
	q_ = o + s;
	vec3 v = COLOR.rgb;
	float k = 9.8;
	float rest = ground(from.z + v.z * 1.2) + 0.08;
	float down = (v.y + sqrt(max(v.y * v.y + 2.0 * k * (from.y - rest), 0.0))) / k;
	float f = clamp(t, 0.0, down);
	float after = max(t - down, 0.0);
	vec3 p = from + v * f - vec3(0.0, 0.5 * k * f * f, 0.0);
	p.xz += v.xz * 0.12 * (1.0 - exp(-after * 5.0));
	vec3 a = normalize(vec3(sin(s), cos(s * 1.7), sin(s * 2.3 + 1.0)));
	float turn = (4.0 + 7.0 * fract(s * 0.37)) * (f + 0.10 * (1.0 - exp(-after * 6.0)));
	float c = cos(turn), n = sin(turn), m = 1.0 - c;
	mat3 r = mat3(vec3(c + a.x * a.x * m, a.y * a.x * m + a.z * n, a.z * a.x * m - a.y * n),
		vec3(a.x * a.y * m - a.z * n, c + a.y * a.y * m, a.z * a.y * m + a.x * n),
		vec3(a.x * a.z * m + a.y * n, a.y * a.z * m - a.x * n, c + a.z * a.z * m));
	VERTEX = p + r * o * step(0.0, t) * smoothstep(0.0, 0.05, t);
	NORMAL = r * NORMAL;
	own = vec3(INSTANCE_CUSTOM.z * exp(-max(t, 0.0) * 3.2), INSTANCE_CUSTOM.w, 0.0);
}
void fragment() {
	float d = dot(texture(g, q_.xy * 0.6 + q_.zz * 0.4).rgb, vec3(0.333));
	ALBEDO = mix(vec3(0.045, 0.052, 0.074), vec3(0.115, 0.105, 0.112), own.y) * (0.4 + 1.2 * d);
	ROUGHNESS = 0.92;
	EMISSION = vec3(1.0, 0.36, 0.09) * own.x * smoothstep(0.20, 0.32, d) * 1.6;
}
"
const SCRAPS := 16                ## of them, for every shell

var place: ColdLand
var wall: ColdLandWall
var guns: ColdLandGuns
var clock := -1.0
var going := false
var fires := 0.0
var dust := 0.0
var _smoke: ShaderMaterial
var _blaze: ShaderMaterial
var _rubble: ShaderMaterial
var _glow: OmniLight3D
var _flash: DirectionalLight3D      # the blasts on everything that faces them
var _side := 0.0                    # where along the wall the last ones were, metres
var _shot := 0                     # how many have left
var _hit := 0
var _done := {}
var _r := RandomNumberGenerator.new()
var _puffs: Array = []             # [start, size, grows, rolls, life, rises, hot, thick, born, spends, again]
var _burn: Array = []              # [start, size, grows, way, born, life, kind]


func make(p: ColdLand, w: ColdLandWall, g: ColdLandGuns) -> void:
	place = p
	wall = w
	guns = g
	name = "Fall"
	_r.seed = 28
	_plan()
	_build()
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, 7.0, face() + 40.0)
	_glow.light_color = Color(1.0, 0.56, 0.26)
	_glow.omni_range = 78.0
	_glow.omni_attenuation = 0.7
	_glow.light_energy = 0.0
	_glow.visible = false
	add_child(_glow)
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color(1.0, 0.52, 0.24)
	_flash.light_energy = 0.0
	_flash.light_specular = 0.6
	_flash.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_flash.visible = false
	_flash.rotation.y = PI
	add_child(_flash)


## The wall's face, in the place.
func face() -> float:
	return ColdLandWall.Z + wall.position.z


func _plan() -> void:
	var off := wall.position
	var foot := ColdLand.LOW
	for h: Array in wall.hits:
		var at: Vector3 = (h[1] as Vector3) + off
		var t: float = h[0]
		_burn.append([at, 5.0, 15.0, Vector3.ZERO, t, 0.30, 1])
		for k in 3:
			_burn.append([at, 2.0, _r.randf_range(5.0, 8.5), Vector3.ZERO, t + k * 0.045, _r.randf_range(0.55, 0.95), 0])
		for k in 7:
			var a := _r.randf_range(-1.35, 1.35)
			var v := _r.randf_range(8.0, 24.0)
			_burn.append([at, 1.0, 1.0, Vector3(sin(a) * v, cos(a) * v * 0.8 + 3.0, _r.randf_range(4.0, 17.0)), t, _r.randf_range(1.3, 3.0), 2])
		for k in 4:
			_puffs.append([at + Vector3(_r.randf_range(-2, 2), _r.randf_range(-2, 1), 1.0), 2.0, _r.randf_range(6.5, 11.0), _r.randf_range(1.0, 7.0), _r.randf_range(3.0, 5.0), _r.randf_range(-3.0, 4.0), 1.0, 0.55, t + 0.04 * k, 0.9, 0.0])
	# What the wall throws up as it comes down: a bank that rolls, and the tall
	# cloud that stands where it was.
	var x := -156.0
	while x < 156.0:
		var mid := 1.0 - smoothstep(40.0, 95.0, absf(x))
		var born := wall.goes(x)
		for k in 6:
			var far := _r.randf_range(30.0, 62.0) + mid * 26.0 * _r.randf()
			_puffs.append([Vector3(x + _r.randf_range(-4, 4), foot + 1.0, face() + _r.randf_range(-3, 7)), _r.randf_range(5.0, 9.0), _r.randf_range(17.0, 29.0), far, _r.randf_range(11.0, 17.0), _r.randf_range(0.0, 4.0), 0.55, 0.80, born + _r.randf_range(1.5, 3.4), _r.randf_range(2.8, 4.2), 0.0])
		for k in 3:
			_puffs.append([Vector3(x + _r.randf_range(-5, 5), foot + _r.randf_range(3, 9), face() - _r.randf_range(0, 22)), _r.randf_range(7.0, 11.0), _r.randf_range(20.0, 34.0), _r.randf_range(4.0, 20.0), _r.randf_range(10.0, 17.0), _r.randf_range(6.0, 24.0), 0.7, 0.66, born + _r.randf_range(1.5, 3.2), _r.randf_range(2.6, 4.6), 0.0])
		x += 5.4
	# What gets as far as us, and goes by on both sides.
	for i in 54:
		var side := _r.randf_range(-46.0, 46.0)
		_puffs.append([Vector3(side, foot + 1.0, face() + 24.0), _r.randf_range(6.0, 9.0), _r.randf_range(11.0, 17.0), _r.randf_range(58.0, 96.0), _r.randf_range(11.0, 15.0), _r.randf_range(0.0, 3.5), 0.1, 0.50, 5.6 + absf(side) * 0.02 + _r.randf_range(0.0, 2.6), _r.randf_range(3.0, 4.2), 0.0])
	# And low over the edge of the bank, round your boots and theirs: what they
	# hold their arms up for. (From where you stand the field behind that edge is
	# out of sight, and without this the whole cloud stopped at it in a line.)
	for i in 150:
		var from := _r.randf_range(-32.0, -13.0)
		var wide := _r.randf_range(-15.0, 15.0) * (1.0 if i % 3 != 0 else 1.9)
		_puffs.append([Vector3(wide, place.land(wide, from) + 0.2, from), _r.randf_range(1.6, 2.8), _r.randf_range(3.6, 6.4), _r.randf_range(7.0, 14.0), _r.randf_range(4.5, 8.0), 0.1, 0.0, _r.randf_range(0.40, 0.66), HERE - 2.6 + (from + 32.0) * 0.09 + _r.randf_range(0.0, 3.6), _r.randf_range(2.0, 3.2), 0.3])
	# Afterwards: thin smoke from where it still burns.
	for i in 38:
		var fx_ := lerpf(-112.0, 112.0, (i + _r.randf()) / 38.0)
		var at := Vector3(fx_, foot + _r.randf_range(0.2, 0.9), face() + _r.randf_range(-12.0, 9.0))
		_burn.append([at, 1.0, _r.randf_range(3.4, 7.6) * (1.0 if i % 3 != 0 else 0.5), Vector3.ZERO, wall.goes(fx_) + 3.0 + _r.randf_range(0.0, 4.0), 999.0, 3])
		if i in [2, 11, 14, 23, 30, 36]:
			for k in 9:
				_puffs.append([at, 1.4, _r.randf_range(9.0, 14.0), 2.0, 13.0, _r.randf_range(16.0, 21.0) + float((i * 5) % 9), 0.55, 0.34, 11.0 + k * 13.0 / 9.0 - 13.0 + 3.0, 6.0, 1.0])
	# And what each shot kicks up under her.
	for h: Array in wall.hits:
		var g: Node3D = guns.hulls[int(h[2])]
		for s in [-1.0, 1.0]:
			var from: Vector3 = g.transform * Vector3(s * 1.9, 0.25, _r.randf_range(0.4, 2.8))
			_puffs.append([from, 0.7, _r.randf_range(2.4, 3.8), -_r.randf_range(0.6, 2.2) + 0.0, _r.randf_range(1.8, 2.8), 0.5, 0.0, 0.34, float(h[0]) - FLIES, 0.55, 0.0])


static func _many(up: Node3D, n: int, code: String) -> Array:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-260, -12, -190), Vector3(520, 90, 260))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := CineKit.shader_mat(code, {})
	m.material_override = mat
	up.add_child(m)
	return [mm, mat, m]


## A bank of rolling dust (or steam) out of a list of puffs: [where, how big it
## is then, how big it gets, how far it rolls towards +z, seconds it lives,
## metres it rises, how hot, how thick, when it's born, how quickly it spends
## itself, 1 = again and again]. Give the material its `clock` and its `fires`.
static func cloud(up: Node3D, puffs: Array, r: RandomNumberGenerator) -> ShaderMaterial:
	# (whoever ends up nearest to you is drawn last)
	puffs.sort_custom(func(a, b): return (a[0] as Vector3).z + absf(float(a[3])) < (b[0] as Vector3).z + absf(float(b[3])))
	var made := _many(up, puffs.size(), DUST)
	var mm: MultiMesh = made[0]
	var mat: ShaderMaterial = made[1]
	mat.set_shader_parameter("t0", load("res://assets/fx/smoke_b.png"))
	mat.set_shader_parameter("t1", load("res://assets/fx/smoke_c.png"))
	for i in puffs.size():
		var e: Array = puffs[i]
		var roll: float = 1.0 + maxf(0.0, float(e[3]))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(e[1], 0, 0), Vector3(0, e[2], 0), Vector3(0, 0, roll)), e[0]))
		mm.set_instance_color(i, Color(e[4], e[5], e[6], e[7]))
		mm.set_instance_custom_data(i, Color(e[8], r.randf(), e[9], e[10]))
	return mat


func _build() -> void:
	_smoke = cloud(self, _puffs, _r)
	_smoke.set_shader_parameter("wall", face())
	var made := _many(self, _burn.size(), BLAZE)
	var mm: MultiMesh = made[0]
	_blaze = made[1]
	_blaze.set_shader_parameter("fire", load("res://assets/fx/fire.png"))
	_blaze.set_shader_parameter("dot_", load("res://assets/fx/dot.png"))
	_blaze.set_shader_parameter("flame", load("res://assets/fx/muzzle_a.png"))
	for i in _burn.size():
		var e: Array = _burn[i]
		var way: Vector3 = e[3]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(e[1], 0, 0), Vector3(0, e[2], 0), way if way != Vector3.ZERO else Vector3(0, 0, 1)), e[0]))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(e[4], _r.randf(), e[5], e[6]))
	_puffs.clear()
	_burn.clear()
	for c in get_children():
		if c is MultiMeshInstance3D:
			c.visible = false
	_scraps()


## (They are there from the start, nothing to be seen of them before their hit.)
func _scraps() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _lump(r)
	mm.instance_count = wall.hits.size() * SCRAPS
	mm.custom_aabb = AABB(Vector3(-260, -12, -190), Vector3(520, 90, 260))
	var i := 0
	for h: Array in wall.hits:
		var at: Vector3 = (h[1] as Vector3) + wall.position
		for k in SCRAPS:
			var big := lerpf(0.22, 1.05, pow(r.randf(), 2.4))
			var a := r.randf_range(-1.3, 1.3)
			var v := r.randf_range(5.0, 17.0) * lerpf(1.15, 0.7, big)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(big * r.randf_range(0.7, 1.3), big * r.randf_range(0.35, 0.9), big)), at + Vector3(r.randf_range(-1.6, 1.6), r.randf_range(-1.3, 1.3), 0.3)))
			mm.set_instance_color(i, Color(sin(a) * v, cos(a) * v * 0.75 + 2.5, r.randf_range(3.0, 13.0)))
			mm.set_instance_custom_data(i, Color(float(h[0]) + r.randf() * 0.03, r.randf(), 1.0 if r.randf() < 0.3 else 0.0, r.randf()))
			i += 1
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rubble = CineKit.shader_mat(RUBBLE, {"g": load(LiveSet.GRIME)})
	m.material_override = _rubble
	add_child(m)


## A piece of broken stone about a metre across, all flat sides.
static func _lump(r: RandomNumberGenerator) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 6
	ball.rings = 2
	var moved := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for v in ball.get_faces():
		var key := v.snappedf(0.01)
		if not moved.has(key):
			moved[key] = v * r.randf_range(0.62, 1.12) + Vector3(r.randf_range(-0.09, 0.09), r.randf_range(-0.09, 0.09), r.randf_range(-0.09, 0.09))
		st.add_vertex(moved[key])
	st.generate_normals()
	return st.commit()


func begin() -> void:
	clock = float(wall.hits[0][0]) - FLIES - 0.02
	going = true
	for c in get_children():
		if c is Node3D:
			c.visible = true


func _once(what: String, at: float) -> bool:
	if clock < at or _done.has(what):
		return false
	_done[what] = true
	return true


func tick(dt: float) -> void:
	if not going:
		return
	clock += dt
	wall.clock = clock
	wall.light(clock)
	_smoke.set_shader_parameter("clock", clock)
	_blaze.set_shader_parameter("clock", clock)
	_rubble.set_shader_parameter("clock", clock)
	_blaze.set_shader_parameter("veil", smoothstep(7.0, 9.5, clock) * (1.0 - smoothstep(HERE + 3.0, FLAT - 3.5, clock)))
	while _shot < wall.hits.size() and clock >= float(wall.hits[_shot][0]) - FLIES:
		var h: Array = wall.hits[_shot]
		guns.fire(int(h[2]), (h[1] as Vector3) + wall.position, FLIES)
		_shot += 1
	var burst := 0.0
	while _hit < wall.hits.size() and clock >= float(wall.hits[_hit][0]):
		burst += 0.16 if clock > 3.0 else 0.22
		_side = lerpf(_side, (wall.hits[_hit][1] as Vector3).x, 0.5)
		if _hit % 3 == 0:
			_boom(_hit)
		_hit += 1
	# (it comes up quickly and dies slowly: nothing here blinks)
	fires = lerpf(fires, clampf(fires + burst * 2.2, 0.0, 1.0), 1.0) if burst > 0.0 else fires * exp(-dt * 0.85)
	if _smoke != null:
		_lit = lerpf(_lit, fires, 1.0 - exp(-dt * 9.0))
	# (and what goes on burning over there keeps a glow in its smoke)
	_smoke.set_shader_parameter("fires", maxf(_lit, 0.42 * smoothstep(8.0, 13.0, clock)))
	place.sky_mat.set_shader_parameter("flash", _lit * 0.42)
	_glow.light_energy = maxf(_lit * 2.3, 0.35 * smoothstep(8.0, 13.0, clock))
	_flash.light_energy = _lit * 0.7 * (1.0 - smoothstep(7.0, 9.5, clock))
	_flash.rotation = Vector3(-0.10, lerp_angle(_flash.rotation.y, PI - clampf(_side, -70.0, 70.0) / 70.0 * 0.95, 1.0 - exp(-dt * 6.0)), 0.0)
	_sounds()
	_air()


var _lit := 0.0
var _gust: AudioStreamPlayer


func _boom(i: int) -> void:
	var name_: String = ["boom_big", "boom_far", "boom_grenade"][(i / 3) % 3]
	Sfx.play(name_, -13.0 + (3.0 if clock < 1.6 else 0.0), 0.08, 0.86)


func _sounds() -> void:
	var s: LiveStage = place.stage
	var shake := func(k: float, secs: float) -> void:
		if s != null:
			s.shake(k, secs)
	if _once("lands", 0.95):
		shake.call(5.0, 0.9)
		lands.emit(0.8)
	if _once("cracks", 2.9):
		Sfx.play("floor_groan_4", -2.0, 0.0, 0.62)
	if _once("goes", ColdLandWall.STARTS + 0.2):
		Sfx.play("boom_orbital", -7.0, 0.0, 0.9)
		shake.call(9.0, 2.4)
		lands.emit(1.0)
	if _once("falls", ColdLandWall.STARTS + 0.9):
		Sfx.play("bridge_fall", -3.0, 0.0, 0.86)
	if _once("falls2", ColdLandWall.STARTS + 3.0):
		Sfx.play("bridge_fall", -5.0, 0.0, 0.66)
		shake.call(8.0, 3.0)
	if _once("wind", HERE - 2.2):
		Sfx.play("thunder_far", -5.0, 0.0, 0.7)
	if _once("here", HERE - 0.5):
		_gust = Sfx.play("wind_sand", -4.0, 0.0, 0.8)
		shake.call(5.0, 2.0)
		rolls.emit()
	for i in 4:
		if _once("late%d" % i, [15.2, 17.0, 18.1, 20.3][i]):
			Sfx.play(["cover_smash_1", "floor_falls_1", "cover_smash_2", "floor_groan_2"][i], [-20.0, -19.0, -22.0, -20.0][i], 0.0, 0.7)
	if _once("gust", HERE + 5.0):
		if is_instance_valid(_gust):
			Sfx.fade_out(_gust, 14.0)     # (the file is half a minute long: the dust lies down before that)
	if _once("flat", FLAT):
		flat.emit()


## The dust round you: thicker as the bank comes, and then it lies down.
func _air() -> void:
	dust = smoothstep(HERE - 2.4, HERE + 1.0, clock) * (1.0 - 0.80 * smoothstep(HERE + 2.2, FLAT, clock))
	var e := place.env
	e.fog_density = lerpf(0.0030, 0.030, dust * dust)
	e.fog_light_color = Color("36304f").lerp(Color("6e5a5e"), clampf(dust * 1.2, 0.0, 1.0))
	place.sky_mat.set_shader_parameter("dust", dust * 0.72)
	if place.mud != null:
		place.mud.set_shader_parameter("dusty", 0.55 * smoothstep(HERE, FLAT - 3.0, clock))
