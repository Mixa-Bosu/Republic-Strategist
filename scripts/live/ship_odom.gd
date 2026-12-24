class_name ShipOdom
extends Node
## Ferris Odom on the Mixoo-1's holotable (story/veteran/lead.txt): the man in
## scripts/veteran/odom.gd, two thirds of his size and blue, with his hat in his
## hands and his case beside him, before the patrol's own set on its stand. He
## looks over his shoulder every now and then. The switch is on that set.

const SIZE := 1.16
const K := SIZE / Odom.TALL
const SET_AT := Vector3(-0.40, 0.0, 0.40)          # life size, his own frame
## A man in blue you can see the coat and the face of: lines, his own pictures under them.
const BLUE := "shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled, fog_disabled;
uniform sampler2D t : source_color, hint_default_white, filter_linear_mipmap;
uniform vec3 c : source_color = vec3(1.0);
uniform float power = 1.0;
varying vec3 w;
varying vec3 wn;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec3 a = texture(t, UV).rgb * c;
	float l = pow(dot(a, vec3(0.3, 0.59, 0.11)), 0.75);
	float sh = 0.5 + 0.5 * clamp(dot(normalize(wn), normalize(vec3(-0.75, 0.6, 0.6))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.2);
	float ph = fract(w.y * 105.0 - TIME * 0.5);
	float line = 0.52 + 0.48 * smoothstep(0.12, 0.42, abs(ph - 0.5) * 2.0);
	float roll = smoothstep(0.05, 0.0, abs(fract(w.y * 1.2 - TIME * 0.3) - 0.5)) * 0.22;
	float flick = 0.93 + 0.07 * sin(TIME * 41.0) * sin(TIME * 7.3);
	ALBEDO = (vec3(0.13, 0.42, 0.95) * (l * sh * 2.1 + 0.05 + roll) + vec3(0.42, 0.78, 1.0) * (rim * 0.75 + pow(l * sh, 2.2) * 0.9)) * line * flick * power;
}"
## The same light for himself: his cloth takes its colours from a list (see
## town_cloth.gdshader), his hair is cut out of its picture.
const CLOTH := ["uniform sampler2D t", "uniform vec3 pal[12] : source_color;
varying flat float zone;
varying flat float kind;
uniform sampler2D t", "void vertex() {", "void vertex() { float g = floor(COLOR.g * 64.0 + 0.5); kind = floor(g / 16.0); zone = g - kind * 16.0;",
	"vec3 a = texture(t, UV).rgb * c;", "vec3 p = pal[int(zone + 0.5)];
	vec4 q = texture(t, UV);
	vec3 a = (kind < 0.5 ? mix(p * q.rgb * 2.0, q.rgb, clamp((q.a - 0.06) / 0.94, 0.0, 1.0)) : p) * mix(0.35, 1.25, COLOR.r) * c;"]
const HAIR := ["cull_back", "cull_disabled", "vec3 a = texture(t, UV).rgb * c;", "vec3 a = texture(t, UV).rgb * c * COLOR.r;
	ALPHA = texture(t, UV).a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;"]

var rig: TrooperRig
var hands: ShipHands
var minds := true                 # he looks round by himself
var _t := 0.0
var _next := 3.4
var _side := 1.0


static func make() -> TrooperRig:
	return Odom.figure(SIZE)


## Once he stands in the tree: his light, his things. Says where the switch is,
## as a place for a hand.
static func settle(r: TrooperRig) -> Array:
	var o := ShipOdom.new()
	o.name = "ShipOdom"
	o.rig = r
	r.add_child(o)
	o.hands = ShipHands.on_rig(r)
	var things := Node3D.new()
	things.name = "HisThings"
	r.add_child(things)
	things.scale = Vector3.ONE * K
	VetProps.put(things, "suitcase", Vector3(0.50, 0, 0.02), 14.0)
	o._radio(things)
	var hat := Node3D.new()
	r.add_child(hat)
	var felt := VetProps.put(hat, "hat", Vector3(0, -0.03, 0.155), 0.0)
	felt.basis = felt.basis.scaled(Vector3.ONE * K)
	felt.position *= K
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		_blue(m)
	o._hold_hat(hat)
	return [Vector3(SET_AT.x + 0.045, 1.045, SET_AT.z - 0.03) * K, Vector3(-0.35, -0.42, 0.85), Vector3(0.05, -0.92, -0.35), 0.22]


static func _blue(m: MeshInstance3D) -> void:
	m.set_meta("blue", true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if m.mesh == null:
		return
	for i in m.mesh.get_surface_count():
		var was := m.get_active_material(i)
		var mine := CineKit.shader_mat(BLUE, {})
		if was is BaseMaterial3D:
			var b := was as BaseMaterial3D
			if b.albedo_texture != null:
				mine.set_shader_parameter("t", b.albedo_texture)
			mine.set_shader_parameter("c", b.albedo_color)
		elif was is ShaderMaterial and (was as ShaderMaterial).get_shader_parameter("pal") != null:
			mine = CineKit.shader_mat(_with(CLOTH), {"t": (was as ShaderMaterial).get_shader_parameter("body"), "pal": (was as ShaderMaterial).get_shader_parameter("pal"), "c": Color(1.35, 1.35, 1.35)})
		elif was is ShaderMaterial and (was as ShaderMaterial).get_shader_parameter("face") != null:
			mine.set_shader_parameter("t", (was as ShaderMaterial).get_shader_parameter("face"))
		elif was is ShaderMaterial and (was as ShaderMaterial).get_shader_parameter("strands") != null:
			mine = CineKit.shader_mat(_with(HAIR), {"t": (was as ShaderMaterial).get_shader_parameter("strands")})
		elif was is ShaderMaterial and (was as ShaderMaterial).get_shader_parameter("col") is Color:
			mine.set_shader_parameter("c", (was as ShaderMaterial).get_shader_parameter("col"))
		m.material_override = null
		m.set_surface_override_material(i, mine)


## BLUE with some of its lines changed: [what stands there, what comes instead, ...].
static func _with(lines: Array) -> String:
	var code := BLUE
	for i in range(0, lines.size(), 2):
		code = code.replace(lines[i], lines[i + 1])
	return code


## The patrol's set: a grey box on a stand, a lamp, a switch you can't miss.
func _radio(up: Node3D) -> void:
	var n := Node3D.new()
	n.name = "Set"
	up.add_child(n)
	n.position = SET_AT
	n.rotation.y = 0.35
	var grey := Models.mat(Color("7d8790"), 0.0, 0.8)
	var pale := Models.mat(Color("dfe8ef"), 0.0, 0.8)
	var dark := Models.mat(Color("20262c"), 0.0, 0.8)
	VetKit.rod(n, Vector3(0, 0.0, 0), Vector3(0, 0.80, 0), 0.018, grey)
	for i in 3:
		var a := TAU * i / 3.0
		VetKit.rod(n, Vector3(0, 0.22, 0), Vector3(sin(a) * 0.20, 0.0, cos(a) * 0.20), 0.012, grey)
	VetKit.box(n, Vector3(0.30, 0.17, 0.19), Vector3(0, 0.88, 0), grey)
	VetKit.box(n, Vector3(0.24, 0.10, 0.01), Vector3(0, 0.885, -0.098), dark)
	for i in 4:
		VetKit.box(n, Vector3(0.20, 0.007, 0.012), Vector3(0, 0.85 + i * 0.022, -0.100), pale)
	VetKit.rod(n, Vector3(0.115, 0.96, 0.05), Vector3(0.115, 1.22, 0.05), 0.005, pale)
	# the switch, stood up on top
	VetKit.box(n, Vector3(0.075, 0.018, 0.075), Vector3(-0.02, 0.974, -0.01), dark)
	VetKit.rod(n, Vector3(-0.02, 0.98, -0.01), Vector3(-0.02, 1.035, -0.035), 0.008, pale)
	VetKit.ball(n, Vector3(-0.02, 1.04, -0.037), 0.017, pale, 12)


## His hat before his belt, by the brim, in both hands.
func _hold_hat(hat: Node3D) -> void:
	hat.top_level = true
	var at := func() -> Transform3D:
		var c := rig.global_transform.affine_inverse() * rig.bone_pos("chest")
		return Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(c.x * 0.5, c.y - 0.20 * K, c.z + 0.205 * K))
	hands.keep(hat, func() -> Transform3D: return rig.global_transform * (at.call() as Transform3D))
	for s in [1.0, -1.0]:
		hands.to("l" if s > 0.0 else "r", "hat", func() -> Array:
			var x: Transform3D = at.call()
			return [x * (Vector3(s * 0.126, 0.0, 0.155) * K), Vector3(-s * 0.30, -0.42, 0.85), Vector3(-s * 0.92, 0.25, 0.1), 0.62], 0.05, Vector3(0.85, -0.7, -0.3))


## [do switch odom on|off]
func reach(on: bool, at: Array) -> void:
	if minds != on:
		return
	minds = not on
	if on:
		hands.to("r", "switch", func(): return at, 1.05, Vector3(0.8, -0.75, -0.25))
		hands.lean = 5.0
		hands.turn = -9.0
		hands.head = Vector2(-20.0, 13.0)
	else:
		hands.lean = 0.0
		hands.turn = 0.0
		hands.head = Vector2.ZERO
		_next = 6.0
		var hat: Callable = hands._jobs["l"][1]
		hands.to("r", "hat", func() -> Array:
			var p: Array = (hat.call() as Array).duplicate()
			# (the other side of the same brim)
			var c := rig.global_transform.affine_inverse() * rig.bone_pos("chest")
			p[0] = Vector3(c.x - (p[0] as Vector3).x, (p[0] as Vector3).y, (p[0] as Vector3).z)
			p[1] = (p[1] as Vector3) * Vector3(-1, 1, 1)
			p[2] = (p[2] as Vector3) * Vector3(-1, 1, 1)
			return p, 0.9, Vector3(0.85, -0.7, -0.3))


func _process(delta: float) -> void:
	if not minds or hands == null:
		return
	_t += delta
	if _t > _next:
		if hands.head == Vector2.ZERO:
			_side = -_side if randf() > 0.35 else _side
			hands.head = Vector2(58.0 * _side, 3.0)
			hands.turn = 17.0 * _side
			_next = _t + randf_range(0.9, 1.5)
		else:
			hands.head = Vector2.ZERO
			hands.turn = 0.0
			_next = _t + randf_range(5.0, 9.0)
