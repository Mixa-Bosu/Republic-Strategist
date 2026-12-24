class_name VetHaze
extends MultiMeshInstance3D
## A bank of gas or mist that drifts: a few hundred soft sprites in one draw.
## All of its moving is done on the graphics card, so it costs the game itself
## nothing, and a bank in the distance is as cheap as a cup of steam.
##
##   var h := VetHaze.make(self, AABB(Vector3(-20, 0, -40), Vector3(40, 4, 12)), 180, 4.0, Color("c9d6b8"), 0.16)
##   h.flow = Vector3(0.4, 0, 0.9)     which way it drifts, metres a second
##   h.level = 0.0                     how much of it is there (0 to 1)
##   h.tick(delta)                     every frame, or it stands still
##
## In a small room (the lift):
##   h.fill = 0.3                      how high it stands: 0.3 of the box, thin on top
##   h.corners = 1.0                   it lies in the corners first, the middle last
##   h.heavy = 0.6                     thicker near the floor
##   h.edge = Vector3(0, 0.3, 0)       right up to the walls (see edge)
##   h.lamp(0, at, Color.RED, 1.5)     a light that shines in it, up to three

const CODE := "shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D t : source_color, filter_linear_mipmap;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
uniform vec3 col = vec3(1.0);
uniform float alpha = 0.2;
uniform vec3 room = vec3(1.0);
uniform vec3 off = vec3(0.0);
uniform vec3 edge = vec3(1.0);
uniform float low = 0.0;
uniform float size = 1.0;
uniform float level = 1.0;
uniform float fill = 1.0;
uniform float corners = 0.0;
uniform float heavy = 0.0;
uniform float spread = 1.0;
uniform float clock = 0.0;
uniform float swirl = 0.3;
uniform float soft = 0.35;
uniform vec2 near = vec2(0.2, 0.9);
uniform vec4 lamp_at[3];
uniform vec3 lamp_col[3];
varying flat vec4 paint;
varying flat vec2 spin;
float h(float n) { return fract(sin(n * 91.17) * 43758.5453); }
void vertex() {
	vec3 u = INSTANCE_CUSTOM.xyz;
	float s = INSTANCE_CUSTOM.w;
	vec3 q = mod(u * room + off * mix(0.75, 1.25, h(s)), room);
	vec3 in_ = q / room;
	q.y = room.y * pow(in_.y, 1.0 + heavy);
	vec2 side = abs(in_.xz - 0.5) * 2.0;
	float out_ = clamp(length(side) / 1.3, 0.0, 1.0);
	float tall = fill * mix(1.0, smoothstep(0.35, 1.0, out_) + fill * 0.5, corners * (1.0 - fill));
	q.y *= min(tall, 1.0);
	float a = clock * mix(0.10, 0.22, h(s + 1.0)) * TAU + s * 40.0;
	q += vec3(sin(a), sin(a * 0.7 + 2.0) * 0.35, cos(a * 0.9)) * swirl * mix(0.4, 1.0, h(s + 2.0));
	vec3 e = max(edge, vec3(0.001));
	float k = smoothstep(0.0, e.x, min(q.x, room.x - q.x) + step(edge.x, 0.0)) * smoothstep(0.0, e.z, min(q.z, room.z - q.z) + step(edge.z, 0.0));
	k *= smoothstep(0.0, e.y, max(tall, 0.02) * room.y - q.y + step(edge.y, 0.0) + (1.0 - low) * 0.15 * e.y) * mix(1.0, smoothstep(0.0, e.y, q.y), low);
	float thin = h(s + 3.0) * 0.8;
	k *= smoothstep(thin, thin + 0.2, level);
	float big = size * mix(0.65, 1.35, h(s + 4.0)) * mix(0.75, 1.0, k);
	float wider = mix(1.0, spread, in_.y);
	q.xz = room.xz * 0.5 + (q.xz - room.xz * 0.5) * wider;
	big *= wider;
	vec4 v = VIEW_MATRIX * (MODEL_MATRIX * vec4(q, 1.0));
	float far = -v.z;
	k *= smoothstep(near.x, near.y, far);
	if (k * alpha < 0.002) { big = 0.0; }
	vec3 lit = col * mix(0.82, 1.12, h(s + 5.0));
	for (int i = 0; i < 3; i++) {
		if (lamp_at[i].w > 0.0) {
			float d = length(q - lamp_at[i].xyz) / lamp_at[i].w;
			lit += lamp_col[i] * pow(clamp(1.0 - d, 0.0, 1.0), 2.0);
		}
	}
	paint = vec4(lit, k * alpha);
	float w = h(s + 6.0) * TAU + clock * mix(-0.10, 0.10, h(s + 7.0));
	spin = vec2(sin(w), cos(w));
	v.xy += VERTEX.xy * big;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 u = UV - 0.5;
	u = mat2(vec2(spin.y, spin.x), vec2(-spin.x, spin.y)) * u + 0.5;
	float z = texture(dt, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	ALBEDO = paint.rgb;
	ALPHA = texture(t, u).a * paint.a * smoothstep(0.0, soft, gap) * smoothstep(0.5, 0.36, length(UV - 0.5));
}"

## Which way it drifts, in metres a second. Change it whenever you like: the
## gas turns, it doesn't jump.
var flow := Vector3.ZERO
## How much of it is there, 0 to 1. It thins out sprite by sprite.
var level := 1.0:
	set(v):
		level = v
		_mat.set_shader_parameter("level", v)
## How high it stands in its box, 0 to 1.
var fill := 1.0:
	set(v):
		fill = v
		_mat.set_shader_parameter("fill", v)
## 1: it lies in the corners and along the walls first.
var corners := 0.0:
	set(v):
		corners = v
		_mat.set_shader_parameter("corners", v)
## 1: thick at the bottom, thin higher up.
var heavy := 0.0:
	set(v):
		heavy = v
		_mat.set_shader_parameter("heavy", v)
## A column of smoke: how many times wider it is at the top than at the foot
## (made with a narrow, tall box and a flow that goes up; turn the node to lean it).
var spread := 1.0:
	set(v):
		spread = v
		_mat.set_shader_parameter("spread", v)
		custom_aabb = AABB(Vector3.ZERO, _box).grow(_size * 0.7 * maxf(v, 1.0) + maxf(_box.x, _box.z) * 0.5 * maxf(v - 1.0, 0.0))
var colour := Color.WHITE:
	set(v):
		colour = v
		_mat.set_shader_parameter("col", Vector3(v.r, v.g, v.b))
var alpha := 0.2:
	set(v):
		alpha = v
		_mat.set_shader_parameter("alpha", v)
## Over how many metres it fades at the sides of the box (x, z) and at its top
## (y). It leaves the box on one side and comes in on the other, so an axis it
## drifts along needs some; one it doesn't drift along can have 0.
var edge := Vector3.ONE:
	set(v):
		edge = v
		_mat.set_shader_parameter("edge", v)
## Every sprite goes round a little by itself: how far, in metres.
var swirl := 0.3:
	set(v):
		swirl = v
		_mat.set_shader_parameter("swirl", v)
## How soon it fades in front of your eyes: gone at x metres, all there at y.
var near := Vector2(0.2, 0.9):
	set(v):
		near = v
		_mat.set_shader_parameter("near", v)

var _mat: ShaderMaterial
var _box := Vector3.ONE
var _size := 1.0
var _off := Vector3.ZERO
var _clock := 0.0
var _lamp_at := [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _lamp_col := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]


## box: where it is, in `up`'s space. size: how wide one sprite is, in metres.
## alpha: how thick one of them is (0.1 to 0.3; many of them add up).
static func make(up: Node3D, box: AABB, count: int, size: float, col: Color, thick := 0.2) -> VetHaze:
	var h := VetHaze.new()
	h._set_up(box, count, size, col, thick)
	up.add_child(h)
	return h


func _set_up(box: AABB, count: int, size: float, col: Color, thick: float) -> void:
	_mat = CineKit.shader_mat(CODE, {"t": VetKit.puff_tex(), "room": box.size, "size": size, "soft": clampf(size * 0.3, 0.06, 2.0)}) as ShaderMaterial
	_box = box.size
	_size = size
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([box.position, box.size, count])
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = count
	for i in count:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ZERO, box.size).grow(size * 0.7)
	position = box.position
	name = "Haze"
	colour = col
	alpha = thick
	swirl = minf(size * 0.18, 0.6)
	edge = Vector3(minf(size, box.size.x * 0.3), minf(size * 0.6, box.size.y * 0.4), minf(size, box.size.z * 0.3))
	add_to_group("loose")
	tick(0.0)


func tick(delta: float) -> void:
	_clock += delta
	_off += flow * delta
	_mat.set_shader_parameter("clock", _clock)
	_mat.set_shader_parameter("off", _off)
	_mat.set_shader_parameter("low", clampf(absf(flow.y) * 20.0, 0.0, 1.0))


## A light in it, which: 0 to 2. at: in the space the bank was made in. reach
## in metres; 0 puts it out.
func lamp(which: int, at: Vector3, col: Color, reach: float, power := 1.0) -> void:
	var p := at - position
	_lamp_at[which] = Vector4(p.x, p.y, p.z, reach)
	_lamp_col[which] = Vector3(col.r, col.g, col.b) * power
	_mat.set_shader_parameter("lamp_at", _lamp_at)
	_mat.set_shader_parameter("lamp_col", _lamp_col)
