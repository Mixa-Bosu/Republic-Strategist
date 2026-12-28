class_name CineFire
extends MultiMeshInstance3D
## Fire and smoke for the cutscenes in space: every puff is a round billow
## that swells, drifts, burns out from its edges and turns to smoke. One
## picture draws them all (a MultiMesh), and all of it goes by the shot's
## clock: add puffs, then call frame(t).
##
##   puff    one of them
##   burst   a blast: a ball of fire thrown apart, that leaves its smoke
##   burn    a fire that goes on for as long as the shot
##   trail   what a burning piece of wreck leaves behind it

const SHEET := "res://assets/fx/billow.png"      # tools/billow.py

const SHADER := "
shader_type spatial;
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D sheet : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float clock = 0.0;
uniform vec3 sun = vec3(0.3, 0.8, 0.5);      // the way to it, in the world
uniform vec3 smoke_dark : source_color = vec3(0.30, 0.285, 0.29);
uniform vec3 smoke_lit : source_color = vec3(0.90, 0.86, 0.82);
// INSTANCE_CUSTOM: born, how long it lives (below 0: again and again), its own number,
// how hot + how thick its smoke is. COLOR: how it drifts (in its own sizes a second), how far it swells.
varying flat vec4 own;       // age 0-1, number, heat, smoke
varying float r_;
varying vec3 sun_v;

void vertex() {
	float age = clock - INSTANCE_CUSTOM.x;
	float life = abs(INSTANCE_CUSTOM.y);
	float no = INSTANCE_CUSTOM.z;
	if (INSTANCE_CUSTOM.y < 0.0 && age > 0.0) {
		float round_ = floor(age / life);
		age -= round_ * life;
		no = fract(no + round_ * 0.377);
	}
	float u = age / life;
	float s0 = length(MODEL_MATRIX[0].xyz);
	float swell = (1.0 - exp(-3.4 * clamp(u, 0.0, 1.0))) / 0.9666;
	float s = u <= 0.0 || u >= 1.0 ? 0.0 : s0 * mix(0.35, COLOR.a, swell);
	vec3 at = MODEL_MATRIX[3].xyz + mat3(MODEL_MATRIX) * COLOR.rgb * (1.0 - exp(-1.1 * age)) / 1.1;
	float a = no * 6.283 + (no - 0.5) * age * 0.5;
	// (what moves is drawn out the way it goes: a tongue of fire, not a ball)
	vec3 go = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * COLOR.rgb / max(s0, 0.0001);
	float quick = min(length(go.xy), 2.2);
	if (quick > 0.05) { a = atan(go.y, go.x); }
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (VERTEX.xy * vec2(1.0 + 0.30 * quick * (1.0 - 0.6 * u), 1.0 - 0.07 * quick) * s);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	v += normalize(-v) * s * 0.22;          // (out of the plating it stands on)
	v.xy += q;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	VERTEX = v;
	r_ = s;
	sun_v = mat3(VIEW_MATRIX) * sun;
	// (into the puff's own turn, for its light)
	sun_v.xy = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * sun_v.xy;
	own = vec4(clamp(u, 0.0, 1.0), no, floor(INSTANCE_CUSTOM.w) / 32.0, fract(INSTANCE_CUSTOM.w) * 1.02);
	UV = UV * 2.0 - 1.0;
}

void fragment() {
	float u = own.x;
	float r = length(UV);
	if (r > 1.0) { discard; }
	vec2 at = vec2(own.y * 7.3, own.y * 3.1);
	vec2 q = UV * 0.21 * mix(1.15, 0.85, u) + at;
	vec2 stir = texture(sheet, UV * 0.16 + at.yx + u * 0.05).gb - 0.5;
	vec2 w = q + stir * 0.16;
	float big = texture(sheet, w).r;
	float fine = texture(sheet, w * 2.6 + stir * 0.12 + 0.3).r;
	float body = big * 0.68 + fine * 0.32;          // 0 between the billows, 1 on top of them
	float ball = 1.0 - r * r;
	// It wears away from the rim and between the billows as it ages.
	float left = ball * 0.95 - 0.10 + (body - 0.62) * mix(2.5, 2.7, u) - smoothstep(0.25, 1.0, u) * 1.10;
	float a = smoothstep(0.0, mix(0.28, 0.95, u), left) * smoothstep(1.0, 0.72, r);
	// How hot: the heart longest, the tops of the billows go dark first, and it
	// goes on glowing in the folds between them.
	float t = own.z * (1.60 - 1.34 * pow(u, 0.62)) + ball * 0.34 * (1.0 - u) - (body - 0.30) * mix(1.75, 2.0, u);
	t = clamp(t, 0.0, 1.3) * step(0.01, own.z);
	vec3 fire = vec3(0.24, 0.022, 0.002) * smoothstep(0.0, 0.28, t);
	fire += vec3(0.68, 0.19, 0.016) * smoothstep(0.20, 0.62, t);
	fire += vec3(0.60, 0.44, 0.07) * smoothstep(0.52, 0.95, t);
	fire += vec3(0.60, 0.90, 0.60) * smoothstep(0.88, 1.30, t);
	fire *= 1.75;
	// Its smoke, lit from the sun's side and by what burns under it.
	vec2 e = vec2(0.012, 0.0);
	vec2 slope = vec2(texture(sheet, w + e.xy).r - big, texture(sheet, w + e.yx).r - big) * -7.0;
	vec3 n = normalize(vec3(UV * 0.9 + slope, sqrt(max(ball, 0.0)) + 0.25));
	float lit = clamp(dot(n, normalize(sun_v)) * 0.8 + 0.2, 0.0, 1.0);
	vec3 smoke = mix(smoke_dark, smoke_lit, lit * mix(0.45, 1.0, body));
	if (own.z > 0.01) {        // (a crust of soot while it burns; it pales as it cools)
		smoke = smoke * mix(0.22, 1.0, smoothstep(0.30, 0.80, u)) + vec3(0.42, 0.075, 0.008) * own.z * smoothstep(0.9, 0.2, u) * (1.0 - body);
	}
	// It thins out against whatever stands in it.
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	float near_ = clamp((VERTEX.z - p.z / p.w) / (r_ * 0.30), 0.0, 1.0);
	a *= near_ * smoothstep(0.0, 0.08, u);
	// Fire hides what burns behind it as smoke does. (Laid over each other as
	// light, thirty puffs of it were one white ball with nothing in it.)
	float thick = a * own.w * (1.0 - smoothstep(0.55, 1.0, u)) * mix(1.0, 0.45 + 0.75 * smoothstep(0.2, 0.75, fine), smoothstep(0.3, 0.7, u));
	float flame = a * (1.0 - smoothstep(0.7, 1.0, u));
	ALPHA = max(thick, flame * smoothstep(0.05, 0.5, t) * 0.94);
	ALBEDO = fire * flame + smoke * ALPHA * (1.0 - smoothstep(0.0, 0.4, t));
}
"

var towards := Vector3.ZERO  ## where the camera is from here: what is nearer to it is drawn last
var _puffs: Array = []       # [at, size, born, life, number, heat, smoke, drift, swell]
var _new := false
var _rng := RandomNumberGenerator.new()


func _init(seed_ := 7) -> void:
	_rng.seed = seed_
	material_override = CineKit.shader_mat(SHADER, {"sheet": load(SHEET)})
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = CineKit.quad()


## The way to the sun, for the smoke.
func lit_from(way: Vector3) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("sun", way.normalized())


## One puff at `at`, born at `when`: `size` across when it has swelled to 1.
## `drift` = how it moves, in the scene's units a second. life < 0: it comes
## again and again.
func puff(at: Vector3, size: float, when: float, life: float, heat := 1.0, smoke := 0.8, drift := Vector3.ZERO, swell := 1.0) -> void:
	_puffs.append([at, size, when, life, _rng.randf(), heat, smoke, drift / size, swell])
	_new = true


func way() -> Vector3:
	return Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()


## A blast `size` across that leaves its smoke for `lasts` seconds. `out` = the
## way it is thrown (away from the hull), `n` how many puffs.
func burst(at: Vector3, size: float, when: float, lasts := 2.4, out := Vector3.ZERO, n := 9) -> void:
	for i in n:
		var to := (way() + out).normalized()
		var far := _rng.randf()
		puff(at + to * size * 0.10 * far, size * _rng.randf_range(0.34, 0.62) * lerpf(1.15, 0.7, far), when + 0.05 * far, lasts * _rng.randf_range(0.55, 1.0),
			_rng.randf_range(0.75, 1.0), _rng.randf_range(0.6, 0.9), to * size * lerpf(0.06, 0.42, far))


## A fire that stays, `size` across, low over the hole it comes out of: broad
## billows that roll off along `lies` (the way the hull runs there), and a few
## long tongues of it that get away. `out` = the way the hole faces.
func burn(at: Vector3, size: float, out: Vector3, when := 0.0, life := 1.6, n := 16, lies := Vector3.ZERO) -> void:
	out = out.normalized()
	var wide := (lies if lies != Vector3.ZERO else way()).slide(out).normalized()
	for i in n:
		var l := life * _rng.randf_range(0.7, 1.4)
		var side := (way().slide(out) * 0.45 + wide * _rng.randf_range(-0.35, 0.5)) * size
		if i % 4 != 3:
			var to := out * _rng.randf_range(0.10, 0.30) + wide * _rng.randf_range(0.1, 0.45) + way() * 0.16
			puff(at + side * _rng.randf(), size * _rng.randf_range(0.34, 0.62), when + l * float(i) / n, -l, _rng.randf_range(0.66, 0.95), 0.5, to * size, 1.15)
		else:
			var to := out * _rng.randf_range(0.35, 0.9) + wide * _rng.randf_range(0.2, 0.9) + way() * 0.3
			puff(at + side * 0.4, size * _rng.randf_range(0.16, 0.30), when + l * float(i) / n, -l * 0.8, _rng.randf_range(0.6, 0.85), 0.35, to * size, 1.3)


## Smoke that pours out of her for as long as the shot, and hangs about.
func fume(at: Vector3, size: float, out: Vector3, when := 0.0, life := 6.0, n := 7) -> void:
	for i in n:
		var l := life * _rng.randf_range(0.8, 1.2)
		puff(at + way() * size * 0.12, size * _rng.randf_range(0.7, 1.1), when + l * float(i) / n, -l, 0.0, _rng.randf_range(0.35, 0.6), (out.normalized() + way() * 0.4) * size * _rng.randf_range(0.3, 0.5), 1.3)


## Behind a burning piece that flies off from `at` with `speed` at `when`.
func trail(at: Vector3, speed: Vector3, size: float, when: float, secs := 2.6) -> void:
	var n := clampi(int(speed.length() * secs / (size * 0.2)), 8, 90)     # (close enough to be one streak)
	for i in n:
		var k := (i + _rng.randf()) / n
		puff(at + speed * secs * k + way() * size * 0.14, size * lerpf(1.0, 0.5, k) * _rng.randf_range(0.7, 1.25), when + secs * k, lerpf(3.2, 1.6, k) * _rng.randf_range(0.6, 1.3),
			_rng.randf_range(0.55, 0.95), 0.7, speed * 0.16 + way() * size * 0.3, 1.9)


func frame(t: float) -> void:
	if _new:
		_new = false
		_fill()
	(material_override as ShaderMaterial).set_shader_parameter("clock", t)


func _fill() -> void:
	# (big and far out: nothing of it may be left out because its middle is off the screen)
	if towards != Vector3.ZERO:
		_puffs.sort_custom(func(a, b): return (a[0] as Vector3).dot(towards) < (b[0] as Vector3).dot(towards))
	var box := AABB()
	multimesh.instance_count = 0
	multimesh.instance_count = _puffs.size()
	for i in _puffs.size():
		var p: Array = _puffs[i]
		var size: float = p[1]
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), p[0]))
		var d: Vector3 = p[7]
		multimesh.set_instance_color(i, Color(d.x, d.y, d.z, p[8]))
		multimesh.set_instance_custom_data(i, Color(p[2], p[3], p[4], floorf(float(p[5]) * 32.0) + clampf(float(p[6]), 0.0, 1.0) * 0.98))
		var reach := Vector3.ONE * size * (2.0 + d.length())
		var b := AABB((p[0] as Vector3) - reach, reach * 2.0)
		box = b if i == 0 else box.merge(b)
	custom_aabb = box
