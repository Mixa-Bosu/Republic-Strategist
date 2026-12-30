class_name RunVisor
extends Node3D
## The sight in his visor, for when there is no lamp: no colours, grain, and
## not much more than edges, out to five or six metres. What burns blooms white
## in it. It comes on by itself in the dark, with a click and a whirr, and goes
## off again as soon as there is light enough.
##
## A weak lamp at his eyes lights the rock (it leaves out whatever has the
## layer HIDES: wires and charges; white armour has a weaker one of its own), a
## sheet before the camera draws the edges of things, and the picture as a whole
## goes through the glass last.

const HIDES := 1 << 18           ## a layer: what this sight doesn't show
const PALE := 1 << 17            ## a layer: white armour, which would only be a glare in it
const REACH := 7.6
const POWER := 2.3
const FOR_PALE := 0.32           # of that, for what is white
const CLOSE := Vector2(0.35, 0.55)  # how much of its lamp and of its gain is left for what is close
const DRAGS := 0.010             # seconds the picture lags behind when he turns
const ON := 0.4                  # seconds until it's there
const EDGES := "
shader_type spatial;
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;
// Where one thing ends and the next, further one begins, and where a surface
// breaks: a thin grey line, fainter with every metre.
uniform sampler2D deep : hint_depth_texture, repeat_disable, filter_nearest;
uniform float k = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float far(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(vec3(uv, texture(deep, uv).r) * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}
void fragment() {
	vec2 px = 1.25 / VIEWPORT_SIZE;
	float c = far(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = far(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = far(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = far(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = far(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float bend = (abs(l + r - 2.0 * c) + abs(u + d - 2.0 * c)) / max(c, 0.2);
	float line = smoothstep(0.012, 0.075, bend);
	float near = 1.0 - smoothstep(1.2, 6.2, c);
	// (never one clean stroke: it comes and goes along the edge)
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(deep, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	line *= smoothstep(0.30, 0.72, noise(at * 7.0) * 0.7 + noise(at * 31.0) * 0.3);
	ALBEDO = vec3(0.12 * line * near * near * k * smoothstep(0.28, 0.6, c));
}"
const GLASS := "
shader_type canvas_item;
uniform sampler2D seen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float k = 0.0;         // how much of it one has
uniform float gain = 1.0;      // it turns itself down for what is close
uniform float strain = 0.0;    // it comes on: noise, and too bright
uniform vec2 turn = vec2(0.0); // how far the picture went since the last frames
uniform float t = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float lum(vec3 c) { return dot(c, vec3(0.30, 0.52, 0.18)); }
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec3 clean = textureLod(seen, uv, 0.0).rgb;
	// it drags behind when he turns
	float l = lum(clean) * 0.40;
	float off = hash(uv * size + vec2(t * 61.0, t * 37.0));
	float soft = log2(max(length(turn * size) / 10.0, 1.0)) * 0.6;
	float whole = 0.0;
	float sum = 0.0;
	for (int i = 0; i < 10; i++) {
		float f = (float(i) + off) / 10.0;
		float w = 1.0 - 0.75 * f;
		sum += lum(textureLod(seen, uv + turn * f, soft).rgb) * w;
		whole += w;
	}
	l += sum / whole * 0.60;
	l *= gain;
	// what is there comes out hard: black, a little grey, and lines
	float round_ = lum(textureLod(seen, uv, 2.6).rgb) * gain;
	float v = l * 1.9 + max(l - round_, 0.0) * 2.6;
	v = pow(max(v - 0.012, 0.0), 0.86);
	v = v / (1.0 + v * 0.75);
	// and what burns, blooms
	float glow = (lum(textureLod(seen, uv, 3.6).rgb) * 0.55 + lum(textureLod(seen, uv, 5.2).rgb) * 0.45) * gain;
	v += smoothstep(0.10, 0.9, glow) * 0.85 + max(glow - 0.03, 0.0) * 0.35;
	// grain, and lines like an old tube's
	vec2 cell = floor(uv * size / (size.y / 540.0));
	float g = hash(cell + floor(t * 24.0) * vec2(17.3, 9.1));
	float slow = hash(floor(cell / 3.0) + floor(t * 9.0) * vec2(5.1, 3.7));
	v += (g - 0.42) * (0.030 + 0.10 * sqrt(max(v, 0.0))) + (slow - 0.5) * 0.010;
	v *= 0.95 + 0.05 * sin(uv.y * size.y * 1.6);
	v = mix(v, v * 1.7 + g * 0.45 + 0.10, strain);
	// the rim of the glass
	vec2 p = (uv * 2.0 - 1.0) * vec2(1.0, 0.92);
	float rim = pow(pow(abs(p.x), 3.6) + pow(abs(p.y), 3.6), 1.0 / 3.6);
	v *= 1.0 - 0.75 * smoothstep(0.62, 1.04, rim);
	vec3 c = vec3(max(v, 0.0)) * vec3(0.95, 0.98, 1.0);
	COLOR = vec4(mix(clean, c, k), 1.0);
}"

var on := false
var k := 0.0                     ## how far on it is just now
var close := 0.0                 ## 1: he has something right before his eyes (it would only glare)
var _since := 9.0
var _light: OmniLight3D
var _soft: OmniLight3D
var _edges: ShaderMaterial
var _sheet: MeshInstance3D
var _glass: ShaderMaterial
var _pane: CanvasLayer
var _was := Vector2.ZERO
var _turn := Vector2.ZERO
var _t := 0.0


func _init() -> void:
	name = "Visor"
	_light = OmniLight3D.new()
	_light.light_color = Color(0.93, 0.96, 1.0)
	_light.omni_range = REACH
	_light.omni_attenuation = 0.45
	_light.light_specular = 0.25
	_light.light_energy = 0.0
	_light.light_cull_mask = 0xFFFFF & ~HIDES & ~PALE
	add_child(_light)
	_soft = _light.duplicate()
	_soft.light_cull_mask = PALE
	add_child(_soft)
	_edges = CineKit.shader_mat(EDGES)
	_edges.render_priority = -100
	_sheet = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_sheet.mesh = q
	_sheet.material_override = _edges
	_sheet.extra_cull_margin = 16000.0
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	_pane = CanvasLayer.new()
	_pane.layer = 5
	add_child(_pane)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass = CineKit.shader_mat(GLASS)
	r.material = _glass
	_pane.add_child(r)
	_shows()


## All of a man in white armour, so that one can make him out in it.
static func pale(n: Node) -> void:
	for m: Node in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).layers = PALE


## bright: he sees well enough without it.
func tick(dt: float, cam: Camera3D, bright: bool) -> void:
	_t += dt
	_since += dt
	if on == bright and _since > (0.0 if bright else 0.7):
		on = not bright
		_since = 0.0
		if on:
			Sfx.play("visor_on", -15.0, 0.03)
		else:
			Sfx.play("visor_off", -19.0, 0.03)
	k = move_toward(k, 1.0 if on else 0.0, dt / (ON * 0.45 if on else 0.14))
	global_transform = cam.global_transform
	var a := Vector2(cam.global_rotation.y, cam.global_rotation.x)
	var d := Vector2(angle_difference(_was.x, a.x), angle_difference(_was.y, a.y))
	_was = a
	var wide := deg_to_rad(cam.fov)
	_turn = _turn.lerp(Vector2(-d.x, d.y).limit_length(0.35) / wide / maxf(dt, 0.001) * DRAGS, 1.0 - exp(-20.0 * dt))
	_shows()


func _shows() -> void:
	_light.visible = k > 0.01
	_soft.visible = _light.visible
	_sheet.visible = k > 0.01
	_pane.visible = k > 0.001
	if k <= 0.001:
		return
	# (it swings in: too bright for a moment, then it settles)
	var settle := smoothstep(0.0, ON, _since) if on else 1.0
	_light.light_energy = POWER * k * lerpf(1.5, 1.0, settle) * lerpf(1.0, CLOSE.x, close)
	_soft.light_energy = _light.light_energy * FOR_PALE
	_edges.set_shader_parameter("k", k)
	_glass.set_shader_parameter("k", k)
	_glass.set_shader_parameter("gain", lerpf(1.0, CLOSE.y, close))
	_glass.set_shader_parameter("strain", (1.0 - settle) * 0.8 if on else 0.0)
	_glass.set_shader_parameter("turn", _turn if Picture.drags() else Vector2.ZERO)
	_glass.set_shader_parameter("t", fmod(_t, 60.0))
