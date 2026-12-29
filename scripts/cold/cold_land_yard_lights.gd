class_name ColdLandYardLights
extends RefCounted
## All that shines and drifts in the yard behind Cold Store Nine and is not a
## real lamp (there may only be eight of those to a mesh): the light a lamp throws
## down a wall and on the ground, windows, the lamps themselves, warning lamps
## that blink, steam, smoke, the wire on top of the walls and the searchlights.
## Every kind is one draw, and all that moves is moved by the shaders.
##
##   var l := ColdLandYardLights.new(place)
##   l.wall_lamp(at, out) ; l.pane(...) ; l.puffs(...)
##   l.done()                 after the last of them
##   l.tick(dt)
##   l.fires = 0.4            how bright the guns are at the front just now

const COLD := Color("cfe0ff")
const WARM := Color("ffc68e")
const EYE := Vector3(0.3, 1.6, 4.2)         ## from here the air is sorted, back to front

## The light of a lamp on what it hangs on. The instance: a sheet with its
## face to +z. COLOR: colour, how bright. CUSTOM.x: 0 down a wall from its
## upper edge, 1 a round pool, 2 along a whole lamp line; CUSTOM.y: 1 = it blinks
## with the warning lamps, from CUSTOM.z on.
const WASH := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 plate = vec2(3.5, 1.75);
uniform float clock = 0.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec4 col;
varying flat float kind;
void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	wp = w.xyz;
	wn = abs(normalize(MODEL_MATRIX[2].xyz));
	col = COLOR;
	kind = INSTANCE_CUSTOM.x;
	if (INSTANCE_CUSTOM.y > 0.5) {
		col.a *= pow(max(0.0, sin(clock * 3.6 + INSTANCE_CUSTOM.z)), 3.0);
	}
	vec4 v = VIEW_MATRIX * w;
	// (a hair nearer to you, so that it never fights with the wall it lies on)
	v.xyz *= 0.9975;
	col.a *= exp(length(v.xyz) * -0.006);
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, UV.y);
	float l;
	if (kind < 0.5) {
		float wide = 0.16 + 0.84 * pow(u.y, 0.75);
		l = exp(-pow(u.x / wide, 2.0) * 3.2) * pow(1.0 - u.y, 1.5) * smoothstep(0.0, 0.05, u.y) * (1.0 - smoothstep(0.75, 1.0, abs(u.x)));
	} else if (kind < 1.5) {
		float d = length(UV * 2.0 - 1.0);
		l = pow(max(0.0, 1.0 - d), 1.7);
	} else {
		l = exp(-u.y * 3.4) * (1.0 - u.y) * (1.0 - smoothstep(0.93, 1.0, abs(u.x)));
	}
	vec2 q = wn.y > 0.6 ? wp.xz : (wn.x > wn.z ? wp.zy : wp.xy);
	float d = dot(texture(g, q * 0.13).rgb, vec3(0.333));
	q.x += floor(q.y / plate.y) * plate.x * 0.5;
	vec2 f = abs(fract(q / plate) - 0.5) * plate;
	vec2 w2 = fwidth(q) + 0.004;
	vec2 e = smoothstep(plate * 0.5 - 0.012 - w2, plate * 0.5 - 0.012 + w2 * 0.2, f) * clamp(0.05 / w2, 0.0, 1.0);
	float tone = fract(sin(dot(floor(q / plate), vec2(12.98, 78.23))) * 43758.5);
	ALBEDO = col.rgb * col.a * l * (0.40 + 1.25 * d) * (0.86 + 0.28 * tone) * (1.0 - 0.6 * max(e.x, e.y));
}
"

## The dark under and round what stands on the ground. The instance: a sheet on
## the ground. COLOR.a: how dark. CUSTOM.xy: how much of its half the soft rim takes.
const UNDER := "
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying flat vec2 rim;
varying flat float dark;
void vertex() {
	rim = INSTANCE_CUSTOM.xy;
	dark = COLOR.a;
	vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.9985;
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 d = max(vec2(0.0), (abs(UV * 2.0 - 1.0) - (1.0 - rim)) / rim);
	float l = max(0.0, 1.0 - length(d));
	ALBEDO = vec3(0.003, 0.004, 0.008);
	ALPHA = dark * l * l;
}
"

## Windows. COLOR: what burns behind it, how bright. CUSTOM.x: 0 it burns, 1 it
## is going out, 2 dark, 3 a cabin you look up into; .y a number of its own; .z how many bars; .w wide / high.
const PANE := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float clock = 0.0;
varying flat vec4 col;
varying flat vec4 own;
void vertex() {
	col = COLOR;
	own = INSTANCE_CUSTOM;
}
void fragment() {
	float up = 1.0 - UV.y;
	float on = 1.0;
	if (own.x > 0.5 && own.x < 1.5) {
		float t = clock * 7.0 + own.y * 31.0;
		on = fract(sin(floor(t) * 12.9 + own.y) * 437.5) > 0.55 ? 1.0 : 0.22;
		on = fract(clock * 0.11 + own.y) > 0.6 ? on : 0.9;
	}
	// (the lamp in the ceiling, the wall below it, and somebody's shelf in front of that)
	float room = 0.42 + 0.58 * smoothstep(0.35, 0.98, up);
	room *= 1.0 - 0.45 * smoothstep(0.30, 0.18, up);
	vec3 c = col.rgb * col.a * room * on;
	if (own.x > 2.5) {
		// (its ceiling with two lamps in it, dark desks along the bottom)
		float lamp_ = smoothstep(0.10, 0.02, abs(abs(UV.x - 0.5) - 0.22)) * smoothstep(0.62, 0.70, up) * smoothstep(0.92, 0.84, up);
		c = col.rgb * (col.a * mix(0.10, 1.0, smoothstep(0.16, 0.95, up)) + lamp_ * 1.2);
	} else if (own.x > 1.5) {
		c = mix(vec3(0.010, 0.012, 0.020), vec3(0.050, 0.056, 0.095), pow(up, 2.0));
	}
	float n = own.z;
	if (n > 0.5) {
		float b = abs(fract(UV.x * (n + 1.0) + 0.5) - 0.5) / (n + 1.0);
		float w = fwidth(UV.x) + 0.0001;
		float thick = 0.055 / (n + 1.0) + 0.012;
		c *= mix(0.12, 1.0, smoothstep(thick - w * 0.5, thick + w * 0.5, min(b, 0.5)));
	}
	ALBEDO = c;
}
"

## Lamps you look into: the lens and the soft light round it. COLOR: colour,
## power. CUSTOM.x: how it burns (0 steady, 1 turning warning lamp, 2 a beacon
## on and off, 3 fire, 4 fires behind the roofs that flare up with the guns), .y from when on.
const BULB := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float clock = 0.0;
uniform float fires = 0.0;
varying flat vec4 c;
varying flat float soft;
void vertex() {
	c = COLOR;
	float k = INSTANCE_CUSTOM.x;
	float t = clock + INSTANCE_CUSTOM.y;
	soft = step(3.5, k);
	if (k > 3.5) { c.a *= (0.5 + 3.0 * fires) * (0.92 + 0.08 * sin(t * 3.1)); }
	else if (k > 2.5) { c.a *= 0.72 + 0.16 * sin(t * 11.0) + 0.12 * sin(t * 17.3 + 1.0); }
	else if (k > 1.5) { c.a *= smoothstep(0.0, 0.05, fract(t * 0.7)) * (1.0 - smoothstep(0.45, 0.6, fract(t * 0.7))); }
	else if (k > 0.5) { c.a *= 0.12 + 0.88 * pow(max(0.0, sin(clock * 3.6 + INSTANCE_CUSTOM.y)), 3.0); }
	vec3 at = MODEL_MATRIX[3].xyz;
	vec4 v = VIEW_MATRIX * vec4(at, 1.0);
	float far = length(v.xyz);
	float s = max(length(MODEL_MATRIX[0].xyz), far * 0.008);
	c.a *= exp(far * -0.004);
	v.xyz -= normalize(v.xyz) * min(0.25, s * 0.5);
	v.xy += VERTEX.xy * s;
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo = pow(max(0.0, 1.0 - d), 2.8) * 0.40;
	float core = smoothstep(0.13, 0.05, d) * 1.6 * (1.0 - soft);
	ALBEDO = (c.rgb * halo + mix(c.rgb, vec3(1.0), 0.6) * core) * c.a;
}
"

## Steam and smoke that never ends: a puff is born, grows, drifts, thins out and
## begins again. The instance's place is where; its x and y axes: how big it is
## then and in the end; its z axis: how far it goes, and which way. COLOR: its own
## colour, how thick. CUSTOM: seconds it lives, where in that it starts, how much
## the fire under it lights it, how quickly it gets there (below 1: fast at first).
const AIR := "
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D t0 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D t1 : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
uniform float clock = 0.0;
uniform float fires = 0.0;
varying flat vec4 paint;
varying flat vec3 hot;
varying flat vec2 spin;
varying flat vec2 own;
float h(float n) { return fract(sin(n * 91.17 + 3.1) * 43758.5453); }
void vertex() {
	float s = INSTANCE_CUSTOM.y * 100.0;
	float at_ = clock / INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y;
	float u = fract(at_);
	float lap = floor(at_);
	float r1 = h(s + lap * 1.7);
	float r2 = h(s + lap * 2.9 + 5.0);
	float size = mix(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), sqrt(u)) * (0.8 + 0.4 * r1);
	vec3 p = MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz * pow(u, INSTANCE_CUSTOM.w);
	p.xz += (vec2(r1, r2) - 0.5) * size * 0.55;
	p.x += sin(u * 5.0 + s) * size * 0.10;
	float a = COLOR.a * smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.38, 1.0, u));
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	a *= smoothstep(0.8, 4.0, -v.z - size * 0.2);
	if (a < 0.004) { size = 0.0; }
	paint = vec4(COLOR.rgb, a);
	hot = vec3(1.0, 0.42, 0.14) * INSTANCE_CUSTOM.z * exp(-u * 2.6) * (0.55 + 1.6 * fires);
	float w = h(s + 3.0) * TAU + u * (r2 - 0.5) * 2.2;
	spin = vec2(sin(w), cos(w));
	own = vec2(h(s + 4.0), max(size * 0.16, 0.12));
	v.xy += VERTEX.xy * size;
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	vec2 u = vec2(q.x * spin.y - q.y * spin.x, q.x * spin.x + q.y * spin.y) + 0.5;
	vec2 up = vec2(-spin.x, spin.y) * -0.10;
	float d = own.x > 0.5 ? texture(t0, u).a : texture(t1, u).a;
	vec2 u2 = clamp(u + up, 0.0, 1.0);
	float over = own.x > 0.5 ? texture(t0, u2).a : texture(t1, u2).a;
	float top = clamp(0.60 + (d - over) * 1.4 - q.y * 0.6, 0.0, 1.25);
	ALBEDO = paint.rgb * mix(0.35, 1.25, top) + hot * clamp(1.15 - top + 0.25 * d, 0.1, 1.2);
	float z = texture(dt, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	ALPHA = clamp(d * 1.5, 0.0, 1.0) * paint.a * clamp(gap / own.y, 0.0, 1.0);
}
"

## The wire on top of a wall: four threads of light that run along it, and a
## shiver that goes from post to post. UV: metres along, 0 to 1 up.
const WIRE := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col = vec3(0.42, 0.62, 1.0);
uniform float clock = 0.0;
varying float far;
void vertex() { far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	float y = UV.y * 4.0;
	float w = max(fwidth(y), 0.0005);
	float jig = sin(UV.x * 9.0 + clock * 23.0) * sin(UV.x * 3.1 - clock * 9.0) * 0.05;
	float d = abs(fract(y + jig) - 0.5);
	float l = (1.0 - smoothstep(0.02, 0.02 + w, d)) * clamp(0.06 / w, 0.15, 1.0);
	float run = 0.55 + 0.45 * pow(0.5 + 0.5 * sin(UV.x * 0.22 - clock * 1.7), 6.0);
	ALBEDO = col * l * run * exp(-far * 0.006) * 0.9;
}
"

var place: ColdLand
var fires := 0.0
var _t := 40.0                     ## (the air is well under way in the first picture)
var _under: Array = []
var _feet: MultiMesh
var _wash: Array = []              # [Transform3D, Color, Color]
var _pane: Array = []
var _bulb: Array = []
var _air: Array = []
var _mats: Array[ShaderMaterial] = []
var _wire := SurfaceTool.new()
var _wired := false
var _beams: Array = []             # [node, lamp, middle, how far to each side, how high, how long a sweep takes, from when]


func _init(p: ColdLand) -> void:
	place = p


# ================================================================ say what there is

## A sheet on a wall or on the ground, `out` its face, `mid` its middle.
static func sheet(mid: Vector3, out: Vector3, size: Vector2) -> Transform3D:
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.FORWARD
	var x := up.cross(out).normalized()
	return Transform3D(Basis(x * size.x, out.cross(x).normalized() * size.y, out), mid)


## Light down a wall from a lamp at `top` (on the wall): `size` metres wide and long.
func wash(top: Vector3, out: Vector3, size: Vector2, col := COLD, power := 0.12, blinks := -1.0) -> void:
	_wash.append([sheet(top + Vector3(0, -size.y * 0.5, 0) + out * 0.02, out, size), Color(col, power), Color(0, 1.0 if blinks >= 0.0 else 0.0, maxf(blinks, 0.0))])


## ... and along a lamp line, from a to b, `long` metres down (or up, below 0).
func strip(a: Vector3, b: Vector3, out: Vector3, long: float, col := COLD, power := 0.10) -> void:
	var mid := (a + b) * 0.5 + Vector3(0, -long * 0.5, 0) + out * 0.02
	var x := sheet(mid, out, Vector2(a.distance_to(b), absf(long)))
	if long < 0.0:
		x.basis.y = -x.basis.y
	_wash.append([x, Color(col, power), Color(2.0, 0, 0)])


func pool(at: Vector3, size: Vector2, col := COLD, power := 0.12, blinks := -1.0) -> void:
	_wash.append([sheet(Vector3(at.x, 0.012, at.z), Vector3.UP, size), Color(col, power), Color(1.0, 1.0 if blinks >= 0.0 else 0.0, maxf(blinks, 0.0))])


## The dark under a thing of this size that stands at `at`; rim: how far it reaches out (m).
func under(at: Vector3, size: Vector2, yaw := 0.0, dark := 0.8, rim := 0.55) -> void:
	var all := size + Vector2.ONE * rim * 2.0
	var x := Basis(Vector3.UP, deg_to_rad(yaw)) * sheet(Vector3.ZERO, Vector3.UP, all).basis
	_under.append([Transform3D(x, Vector3(at.x, 0.008, at.z)), Color(0, 0, 0, dark), Color(minf(1.0, rim * 2.6 / all.x), minf(1.0, rim * 2.6 / all.y), 0)])


func bulb(at: Vector3, size: float, col := COLD, power := 1.0, how := 0.0, from := 0.0) -> void:
	_bulb.append([Transform3D(Basis.from_scale(Vector3.ONE * size), at), Color(col, power), Color(how, from, 0)])


## A lamp in a hood on a wall: `at` on the wall, `out` away from it. Its hood
## goes into the kit; high: how far it is down to the ground there.
func wall_lamp(k: ColdLandYardKit, at: Vector3, out: Vector3, col := COLD, power := 1.0, high := -1.0, wide := 4.6) -> void:
	if high < 0.0:
		high = at.y
	var across := out.cross(Vector3.UP).normalized()
	var was := k.shade
	k.shade = false
	k.bar(ColdLandYardKit.paint("trim"), at - across * 0.34 + out * 0.20, at + across * 0.34 + out * 0.20, 0.40, 0.12)
	k.bar(ColdLandYardKit.lit(col, 1.5), at - across * 0.26 + out * 0.24 + Vector3(0, -0.075, 0), at + across * 0.26 + out * 0.24 + Vector3(0, -0.075, 0), 0.20, 0.03)
	k.shade = was
	bulb(at + out * 0.26 + Vector3(0, -0.10, 0), 1.0, col, 0.8 * power)
	wash(at, out, Vector2(wide, minf(high, wide * 1.5)), col, 0.42 * power)
	if high <= 9.0:
		var foot := at + out * 1.1
		pool(Vector3(foot.x, 0, foot.z), Vector2(wide, wide * 0.8) if absf(out.z) > 0.5 else Vector2(wide * 0.8, wide), col, 0.17 * power * clampf(5.0 / high, 0.4, 1.0))


## A window: its middle, its face, wide and high; how: 0 burns, 1 going out, 2 dark.
func pane(at: Vector3, out: Vector3, size: Vector2, col := COLD, power := 0.8, how := 0.0, bars := 0) -> void:
	_pane.append([sheet(at, out, size), Color(col, power), Color(how, randf_from(at), bars, size.x / size.y)])


static func randf_from(at: Vector3) -> float:
	return fposmod(sin(at.dot(Vector3(12.98, 78.23, 37.7))) * 43758.5, 1.0)


## n puffs out of one place: how big first and last (m), how far they go and
## which way, seconds each lives.
func puffs(at: Vector3, n: int, small: float, big: float, way: Vector3, life: float, col: Color, thick: float, hot := 0.0, spread := 0.3, quick := 0.8) -> void:
	for i in n:
		var r := randf_from(at + Vector3(i, i * 0.7, 0))
		var off := Vector3(r - 0.5, 0, randf_from(at + Vector3(0, i, i * 1.3)) - 0.5) * 2.0 * spread
		_air.append([Transform3D(Basis(Vector3(small, 0, 0), Vector3(0, big, 0), way + Vector3(0, 0, 0.001)), at + off), Color(col, thick), Color(life, fposmod(float(i) / n + r * 0.4 / n, 1.0), hot, quick)])


## The wire over the top of a wall, from a to b.
func wire(a: Vector3, b: Vector3, high := 1.5) -> void:
	if not _wired:
		_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
		_wired = true
	var l := a.distance_to(b)
	for q in [[a, 0.0, 0.0], [b, l, 0.0], [b, l, 1.0], [a, 0.0, 0.0], [b, l, 1.0], [a, 0.0, 1.0]]:
		_wire.set_uv(Vector2(q[1], q[2]))
		_wire.add_vertex(q[0] + Vector3(0, high * float(q[2]), 0))


## A searchlight at `at` that goes to and fro in the air: middle of its sweep and
## how far to each side (degrees, 0 = north, + = east), how high it points.
func search(at: Vector3, mid: float, side: float, high: float, secs: float, from: float, long := 95.0, power := 0.085) -> void:
	var n := Node3D.new()
	n.position = at
	place.add_child(n)
	ColdLandLamps.cone(n, Vector3(0, 0, -0.4), Vector3(0, 0, -long), long * 0.16, Color("bcd3ff"), power, 1.35)
	bulb(at + Vector3(0, 0.05, 0), 2.6, Color("dfeaff"), 0.85)
	_beams.append([n, null, mid, side, high, secs, from])


# ================================================================ and make it

func done() -> void:
	_mats = []
	_many(_under, UNDER, {}, -1)
	_many(_wash, WASH, {"g": load(LiveSet.GRIME)}, 1)
	_many(_pane, PANE, {}, 0)
	_many(_bulb, BULB, {}, 3)
	_air.sort_custom(func(a, b): return _far(a) > _far(b))
	_many(_air, AIR, {"t0": load("res://assets/fx/smoke_b.png"), "t1": load("res://assets/fx/smoke_c.png")}, 2)
	if _wired:
		var m := MeshInstance3D.new()
		m.mesh = _wire.commit()
		m.material_override = CineKit.shader_mat(WIRE, {})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mats.append(m.material_override)
		place.add_child(m)
	for l in [_under, _wash, _pane, _bulb, _air]:
		l.clear()
	tick(0.0)


## The dark under people's feet, for up to n of them: a sheet each, put where
## they are by feet_at() every frame.
func feet(n: int) -> void:
	_feet = MultiMesh.new()
	_feet.transform_format = MultiMesh.TRANSFORM_3D
	_feet.use_colors = true
	_feet.use_custom_data = true
	_feet.mesh = CineKit.quad()
	_feet.instance_count = n
	for i in n:
		_feet.set_instance_color(i, Color(0, 0, 0, 0.9))
		_feet.set_instance_custom_data(i, Color(1.0, 1.0, 0))
		feet_at(i, null)
	_feet.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 3, 40))
	var m := MultiMeshInstance3D.new()
	m.multimesh = _feet
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = CineKit.shader_mat(UNDER, {})
	m.material_override.render_priority = -1
	place.add_child(m)


func feet_at(i: int, who: Node3D) -> void:
	var x := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -1, 0))
	if who != null and who.visible:
		var at := place.to_local(who.global_position)
		x = sheet(Vector3(at.x, at.y + 0.008, at.z), Vector3.UP, Vector2(1.0, 0.9))
	_feet.set_instance_transform(i, x)


static func _far(e: Array) -> float:
	var x: Transform3D = e[0]
	return (x.origin + x.basis.z * 0.4).distance_to(EYE)


func _many(list: Array, code: String, params: Dictionary, order: int) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
		mm.set_instance_custom_data(i, list[i][2])
	mm.custom_aabb = AABB(Vector3(-130, -4, -150), Vector3(260, 110, 260))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := CineKit.shader_mat(code, params)
	mat.render_priority = order
	m.material_override = mat
	_mats.append(mat)
	place.add_child(m)


func tick(dt: float) -> void:
	_t += dt
	for m in _mats:
		m.set_shader_parameter("clock", _t)
		m.set_shader_parameter("fires", fires)
	for b in _beams:
		var u := sin((_t / float(b[5]) + float(b[6])) * TAU)
		# (it waits at either end before it turns back)
		var yaw := float(b[2]) + float(b[3]) * u * (1.5 - 0.5 * u * u)
		(b[0] as Node3D).rotation = Vector3(deg_to_rad(float(b[4]) + 4.0 * sin(_t * 0.21 + float(b[6]) * 9.0)), deg_to_rad(-yaw), 0)
