class_name ColdLandLamps
extends RefCounted
## The lamps of the 38th's camp: work lamps on posts along the planks, a string
## of bulbs from one to the next, what a tank burns while she waits (two lamps
## ahead into the mist, a warm slit behind the driver, a red one at the back,
## and the glow of her engines on the mud), and the light you can see in the air.
## All that shines with a real light is few and near: a mesh here knows eight.
##
##   var l := ColdLandLamps.new(place)
##   l.camp(props) ; l.tanks(guns)
##   l.bulbs()            after the last string: all of them in one draw
##   l.tick(dt)           the string sways, a bad bulb flickers
##   l.blink = 1.0        (the ground shakes: they swing)

const CONE := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Light in the mist: a cone you look through, thick in its middle, thin at its
// edges, and gone where it's far from the lamp.
uniform vec3 col = vec3(1.0, 0.9, 0.7);
uniform float k = 0.10;
uniform float dies = 1.6;
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	float u = clamp(UV.y, 0.0, 1.0);
	float fade = pow(1.0 - u, dies) * smoothstep(0.0, 0.03, u);
	fade *= smoothstep(0.5, 3.0, -VERTEX.z);
	ALBEDO = col * k * rim * fade;
}
"
const BULB := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A small lamp: the bulb itself and the soft light round it, turned to you.
varying flat vec4 c;
void vertex() {
	c = COLOR;
	vec3 at = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	s = max(s, length(CAMERA_POSITION_WORLD - at) * 0.010);
	vec4 v = VIEW_MATRIX * vec4(at, 1.0);
	v.xyz -= normalize(v.xyz) * min(0.12, s * 0.5);
	v.xy += VERTEX.xy * s;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo = pow(max(0.0, 1.0 - d), 2.6) * 0.42;
	float core = smoothstep(0.15, 0.07, d) * 1.7;
	ALBEDO = (c.rgb * halo + mix(c.rgb, vec3(1.0), 0.55) * core) * c.a;
}
"
const WARM := Color("ffb768")
const POSTS := [
	# x, z, high, how strong, how far (0: the bulb alone lights nothing)
	[-2.45, 6.95, 2.55, 2.3, 7.5],
	[3.15, 6.75, 2.6, 2.1, 7.5],
	[-4.15, 0.35, 2.7, 2.2, 7.5],
	[4.75, -0.55, 2.7, 1.9, 7.0],
	[-2.05, -4.75, 2.6, 1.9, 7.0],
	[4.55, -4.55, 2.6, 2.1, 7.0],
]

static var _cone: Shader

var place: ColdLand
var blink := 0.0
var _t := 0.0
var _bulbs: Array = []              # [Transform3D, Color]
var _strings: Array = []            # [a, b, sag, first bulb, how many]
var _mm: MultiMesh
var _bad := -1


func _init(p: ColdLand) -> void:
	place = p


## Posts along the planks and bulbs strung between them.
func camp(props: Node3D, more := []) -> void:
	var wood := LiveSet.worn(Color("5a4a3c"), 0.8, 0.9, 0.8, 0.0, 0.0)
	var iron := LiveSet.worn(Color("3a3836"), 0.8, 0.8, 0.55, 0.5)
	var tops: Array[Vector3] = []
	for e in POSTS + more:
		var foot := place.on(e[0], e[1], -0.1)
		var top := foot + Vector3(0, float(e[2]) + 0.1, 0)
		var lean := Vector3(place.rng.randf_range(-0.05, 0.05), 0, place.rng.randf_range(-0.05, 0.05))
		var in_ := Vector3(signf(0.2 - float(e[0])), 0, 0) * 0.34
		place.rod(foot, top + lean, 0.035, wood, props)
		place.rod(top + lean + Vector3(0, -0.10, 0), top + lean + in_ + Vector3(0, 0.02, 0), 0.014, iron, props)
		place.rod(top + lean + Vector3(0, -0.38, 0), top + lean + in_ * 0.6 + Vector3(0, -0.04, 0), 0.010, iron, props)
		# (a tin shade, with the bulb under it)
		var at := top + lean + in_ + Vector3(0, -0.06, 0)
		place.lathe([[0.02, 0.09], [0.05, 0.075], [0.145, 0.0], [0.15, -0.008], [0.13, 0.0], [0.02, 0.06]], iron, at, 0.0, 360.0, 18, props)
		bulb(at + Vector3(0, -0.035, 0), 0.62, WARM, 1.0)
		place.warm_lamp(at + Vector3(0, -0.10, 0), float(e[3]), float(e[4]), false, Color("ffbe7c"))
		place.post(foot, 0.10)
		tops.append(top + lean + Vector3(0, -0.02, 0))
	string(tops[0], tops[2], 0.55, 8, props)
	string(tops[1], tops[3], 0.60, 8, props)
	string(tops[2], tops[4], 0.45, 6, props)
	string(tops[3], tops[5], 0.42, 6, props)


## A cable from one post to the next, bulbs on it.
func string(a: Vector3, b: Vector3, sag: float, n: int, up: Node3D) -> void:
	var pts := []
	for i in 15:
		pts.append(_hang(a, b, sag, i / 14.0))
	place.cable(pts, 0.008, LiveSet.worn(Color("17161a"), 0.5, 0.6, 0.5, 0.0, 0.0), up)
	_strings.append([a, b, sag, _bulbs.size(), n])
	for i in n:
		bulb(_hang(a, b, sag, (i + 0.5) / n) + Vector3(0, -0.055, 0), 0.22, Color("ffb05c"), 0.75)
	if _bad < 0:
		_bad = _bulbs.size() - 3


static func _hang(a: Vector3, b: Vector3, sag: float, u: float) -> Vector3:
	return a.lerp(b, u) + Vector3(0, -sag * 4.0 * u * (1.0 - u), 0)


func bulb(at: Vector3, size: float, col: Color, power: float) -> void:
	_bulbs.append([at, size, Color(col.r, col.g, col.b, power)])


func bulbs() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = CineKit.quad()
	_mm.instance_count = _bulbs.size()
	for i in _bulbs.size():
		var e: Array = _bulbs[i]
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(e[1])), e[0]))
		_mm.set_instance_color(i, e[2])
	var m := MultiMeshInstance3D.new()
	m.name = "Bulbs"
	m.multimesh = _mm
	m.material_override = CineKit.shader_mat(BULB, {})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place.add_child(m)


## The light in the air from `at` towards `to`, `wide` metres across at its end.
static func cone(up: Node3D, at: Vector3, to: Vector3, wide: float, col: Color, k := 0.10, dies := 1.6) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.05
	c.bottom_radius = wide * 0.5
	c.height = at.distance_to(to)
	c.radial_segments = 24
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = CineKit.shader_mat(CONE, {"col": Vector3(col.r, col.g, col.b), "k": k, "dies": dies})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var way := (to - at).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(side, -way, side.cross(-way)), (at + to) * 0.5)
	up.add_child(m)
	return m


## What the tanks burn while they wait.
func tanks(guns: ColdLandGuns, lit: Array) -> void:
	for i in guns.hulls.size():
		var h := guns.hulls[i]
		var m := MeshInstance3D.new()
		for s in [-1.0, 1.0]:
			cone(h, Vector3(s * 1.55, 0.95, 3.0), Vector3(s * 2.1, -1.2, 21.0), 5.4, Color("ffd9a2"), 0.085, 1.35)
		_on_hull(h, i)
		if i in lit:
			var l := place.beam(Vector3(0, 1.0, 3.1), Vector3(0, -0.6, 12.0), 2.6, 38.0, 17.0, false, Color("ffd6a0"))
			l.reparent(h, false)
			l.transform = Transform3D(Basis.looking_at(Vector3(0, -0.16, 1.0), Vector3.UP), Vector3(0, 1.0, 3.1))
			var e := ShipKit.lamp(h, Vector3(0, 0.22, -3.4), Color("5fb4ff"), 1.3, 4.2, false)
			e.name = "Engine"


func _on_hull(h: Node3D, i: int) -> void:
	for g in [[Vector3(-1.62, 0.92, -3.05), 0.34, Color("ff4a2a"), 0.9], [Vector3(1.62, 0.92, -3.05), 0.34, Color("ff4a2a"), 0.9], [Vector3(-1.55, 0.95, 3.02), 0.8, Color("ffdca8"), 0.8], [Vector3(1.55, 0.95, 3.02), 0.8, Color("ffdca8"), 0.8]]:
		var q := CineKit.glow(g[1], g[2], g[3])
		q.position = g[0]
		h.add_child(q)


func tick(dt: float) -> void:
	_t += dt
	blink = move_toward(blink, 0.0, dt / 3.0)
	if _mm == null:
		return
	# The strings swing a little in the wind, and a lot when the ground shakes.
	var far := 0.022 + 0.09 * blink
	for k in _strings.size():
		var s: Array = _strings[k]
		var across := ((s[1] as Vector3) - (s[0] as Vector3)).cross(Vector3.UP).normalized()
		for i in int(s[4]):
			var u := (i + 0.5) / float(s[4])
			var at := _hang(s[0], s[1], s[2], u) + across * sin(_t * 1.25 + k * 1.7 + u * 0.8) * far * sin(PI * u) + Vector3(0, -0.055, 0)
			_mm.set_instance_transform(int(s[3]) + i, Transform3D(Basis.from_scale(Vector3.ONE * 0.22), at))
	if _bad >= 0:
		var on := 1.0 if fposmod(_t, 7.3) > 0.9 or fposmod(_t * 13.0, 1.0) > 0.55 else 0.25
		var c: Color = _bulbs[_bad][2]
		_mm.set_instance_color(_bad, Color(c.r, c.g, c.b, c.a * on))
