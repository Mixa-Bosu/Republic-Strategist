class_name ColdRennLoose
extends RefCounted
## What isn't tied down on General Renn's dead bridge (cold_bridge): his cup
## and the tea that was in it, forms, screws, two droids that were hit. All of
## it hangs in the air, turns slowly, each thing its own way, and nothing falls.
##
##   var l := ColdRennLoose.new(place, steel)
##   l.tick(dt)

const FORMS := "res://assets/models/cold_forms.jpg"

## A sheet of paper that lies on nothing: bent a little, and never quite the same way.
const SHEET := "
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float own = 0.0;
uniform float curl = 0.05;
void vertex() {
	vec2 q = UV - 0.5;
	float s = sin(TIME * 0.9 + own * 7.0);
	VERTEX.y += curl * (4.0 * q.x * q.x - 0.3) * (0.7 + 0.3 * s) + 0.5 * curl * q.y * q.x * 4.0 * sin(TIME * 0.6 + own * 3.0) + curl * 0.6 * (4.0 * q.y * q.y - 0.3) * cos(own * 9.0);
	NORMAL = normalize(vec3(-curl * 8.0 * q.x * 3.0, 1.0, -curl * 8.0 * q.y * cos(own * 9.0) * 2.0));
}
void fragment() {
	vec3 p = texture(t, part.xy + UV * part.zw).rgb;
	ALBEDO = (FRONT_FACING ? p : vec3(0.62, 0.64, 0.61)) * 0.92;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.35);
	EMISSION = ALBEDO * vec3(0.020, 0.024, 0.032);
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
"

## A ball of tea. It hasn't made up its mind about its shape.
const TEA := "
shader_type spatial;
uniform vec3 col : source_color = vec3(0.36, 0.13, 0.03);
varying vec3 lp;
void vertex() {
	float w = 0.10 * sin(VERTEX.y * 70.0 + TIME * 2.1) + 0.07 * sin(VERTEX.x * 90.0 - TIME * 1.6) + 0.05 * sin(VERTEX.z * 110.0 + TIME * 2.9);
	VERTEX *= 1.0 + w;
	lp = NORMAL;
}
void fragment() {
	float e = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = col * (0.5 + 0.8 * e);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	EMISSION = col * (0.10 + 0.45 * e);
}
"

const SWAYS := 0.34             # radians the droid over his desk turns, one way and back

var p: LiveSet
var steel: ColdRooms.Steel
var things: Array = []          # [node, where, how far it goes, its axis, turns (rad/s), its own moment]
var t := 0.0
var _rng := RandomNumberGenerator.new()


func _init(place: LiveSet, s: ColdRooms.Steel) -> void:
	p = place
	steel = s
	_rng.seed = 77
	_cup()
	_papers()
	_bits()
	_droids()


func _hang(n: Node3D, at: Vector3, axis: Vector3, spin: float, far := 0.03, first := Vector3.ZERO) -> void:
	n.position = at
	n.rotation = first
	things.append([n, at, far, axis.normalized(), spin, _rng.randf() * 10.0, n.basis])


func _cup() -> void:
	var white := VetKit.worn(Color("dfe5ec"), 1.0, 0.05, 0.16, 0.0, 0.0)
	var cup := Node3D.new()
	p.add_child(cup)
	VetKit.lathe(cup, [[0.0, -0.030], [0.026, -0.032], [0.030, -0.030], [0.040, -0.010], [0.046, 0.015], [0.0475, 0.032], [0.0450, 0.032], [0.0435, 0.015], [0.036, -0.014], [0.0, -0.020]], white, Vector3.ZERO, 40)
	for i in 8:
		var a := deg_to_rad(-80.0 + i * 20.0)
		var b := deg_to_rad(-80.0 + (i + 1) * 20.0)
		VetKit.rod(cup, Vector3(0.043 + cos(a) * 0.022, 0.004 + sin(a) * 0.019, 0), Vector3(0.043 + cos(b) * 0.022, 0.004 + sin(b) * 0.019, 0), 0.0036, white)
	var plate := Node3D.new()
	p.add_child(plate)
	VetKit.lathe(plate, [[0.0, 0.0], [0.045, 0.0], [0.050, 0.004], [0.082, 0.014], [0.080, 0.017], [0.046, 0.009], [0.0, 0.008]], white, Vector3.ZERO, 40)
	_hang(cup, Vector3(1.16, 1.20, -0.70), Vector3(0.4, 0.7, 0.6), 0.21, 0.025, Vector3(0.5, 0.4, 0.9))
	_hang(plate, Vector3(1.44, 1.06, -0.86), Vector3(0.8, 0.5, -0.2), 0.16, 0.02, Vector3(0.3, 0, -0.4))
	var tea := CineKit.shader_mat(TEA)
	for e in [[Vector3(1.02, 1.34, -0.66), 0.027], [Vector3(1.09, 1.385, -0.70), 0.009], [Vector3(0.95, 1.295, -0.61), 0.006], [Vector3(0.98, 1.41, -0.74), 0.0045]]:
		var b := SphereMesh.new()
		b.radius = e[1]
		b.height = 2.0 * e[1]
		b.radial_segments = 28
		b.rings = 14
		var m := MeshInstance3D.new()
		m.mesh = b
		m.material_override = tea
		p.add_child(m)
		_hang(m, e[0], Vector3.UP, 0.1, 0.02)


## The forms he had with him. They were a stack.
func _papers() -> void:
	var g := PlaneMesh.new()
	g.size = Vector2(0.21, 0.28)
	g.subdivide_width = 7
	g.subdivide_depth = 9
	var at := [Vector3(1.02, 1.42, -0.95), Vector3(0.52, 1.92, -1.30), Vector3(-0.70, 1.78, -1.45), Vector3(-1.18, 1.22, -0.70), Vector3(1.50, 1.98, 0.42), Vector3(-1.42, 1.96, 0.55), Vector3(1.55, 1.35, 0.95), Vector3(-0.55, 2.16, 0.35), Vector3(0.85, 2.18, 0.80), Vector3(-1.62, 1.50, 1.75), Vector3(1.30, 0.62, 0.35), Vector3(-1.05, 0.55, -1.55)]
	for i in at.size():
		var m := MeshInstance3D.new()
		m.mesh = g
		var k := (i * 3) % 8
		m.material_override = CineKit.shader_mat(SHEET, {"t": load(FORMS), "part": Vector4((k % 4) * 0.25 + 0.001, (k / 4) * 0.5 + 0.002, 0.248, 0.496), "own": _rng.randf(), "curl": _rng.randf_range(0.010, 0.026)})
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (it would lie in stripes on itself)
		p.add_child(m)
		_hang(m, at[i], Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1, 1)), _rng.randf_range(0.10, 0.24) * (1 if i % 2 else -1), 0.05, Vector3(_rng.randf_range(0.5, 1.6), _rng.randf_range(-1.2, 1.2), _rng.randf_range(-0.6, 0.6)))
	var pen := Node3D.new()
	p.add_child(pen)
	ColdRooms.pen(pen, Vector3.ZERO, 0)
	_hang(pen, Vector3(0.93, 1.27, -0.60), Vector3(0.9, 0.3, 0.2), 0.34, 0.03, Vector3(0.4, 0.8, 0))


## Screws, a panel off the wall, a cell of theirs, crates' lids.
func _bits() -> void:
	var trim := steel.mat("trim")
	var grey := VetKit.worn(Color("5b6570"), 1.0, 0.3, 0.4, 0.6, 0.1)
	var lid := Node3D.new()
	p.add_child(lid)
	VetKit.box(lid, Vector3(0.46, 0.02, 0.32), Vector3.ZERO, trim)
	VetKit.box(lid, Vector3(0.36, 0.012, 0.22), Vector3(0, 0.014, 0), grey)
	_hang(lid, Vector3(-1.45, 2.05, -0.35), Vector3(0.6, 0.3, 0.7), 0.13, 0.05, Vector3(0.9, 0.3, 0.4))
	var box := Node3D.new()
	p.add_child(box)
	VetKit.box(box, Vector3(0.30, 0.20, 0.22), Vector3.ZERO, steel.mat("wall"))
	VetKit.box(box, Vector3(0.31, 0.02, 0.23), Vector3(0, 0.055, 0), trim)
	VetKit.box(box, Vector3(0.05, 0.05, 0.012), Vector3(0, 0.02, 0.112), grey)
	_hang(box, Vector3(-1.92, 1.98, 1.10), Vector3(0.3, 0.8, 0.5), 0.11, 0.05, Vector3(0.5, 0.6, 0.2))
	var cell := Node3D.new()
	p.add_child(cell)
	VetKit.rod(cell, Vector3(0, 0, -0.05), Vector3(0, 0, 0.05), 0.018, grey)
	VetKit.rod(cell, Vector3(0, 0, -0.02), Vector3(0, 0, 0.02), 0.021, steel.mat("trim"))
	_hang(cell, Vector3(-1.28, 1.52, -1.36), Vector3(0.9, 0.2, 0.5), 0.5, 0.03, Vector3(0.3, 0.9, 0))
	for i in 22:
		var n := Node3D.new()
		p.add_child(n)
		if i % 3 == 0:
			VetKit.rod(n, Vector3(0, 0, -0.010), Vector3(0, 0, 0.010), 0.0026, grey)
			VetKit.rod(n, Vector3(0, 0, 0.010), Vector3(0, 0, 0.014), 0.0052, grey)
		else:
			VetKit.box(n, Vector3(_rng.randf_range(0.012, 0.045), 0.002, _rng.randf_range(0.010, 0.03)), Vector3.ZERO, grey if i % 2 else trim)
		var side := 1.0 if i % 2 else -1.0
		_hang(n, Vector3(side * _rng.randf_range(0.5, 1.7), _rng.randf_range(0.6, 2.2), _rng.randf_range(-2.1, 2.3)), Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)), _rng.randf_range(0.3, 0.9), 0.04)


## Two of his that stood between them and him. Nobody has told them to lie down.
func _droids() -> void:
	for e in [[Vector3(-1.36, 1.50, -1.70), Vector3(-0.5, 5.2, 2.4), Vector3(0.2, 1.0, 0.35), 0.045, 1.0], [Vector3(1.74, 2.00, 1.18), Vector3(1.45, 0.35, 0.25), Vector3(-0.3, 0.8, -0.5), -0.055, -1.0]]:
		var hold := Node3D.new()
		p.add_child(hold)
		var r := DroidRig.create(false)
		hold.add_child(r)
		r.position = Vector3(0, -1.0, 0)
		_hang(hold, e[0], e[2], e[3], 0.05, e[1])
		if float(e[3]) > 0.0:
			hold.set_meta("sways", true)
		_limp.call_deferred(r, float(e[4]))


## Nothing in it is on: its arms and legs hang as they were let go.
func _limp(r: DroidRig, k: float) -> void:
	if not is_instance_valid(r) or r._sk == null:
		return
	r.set_process(false)
	if r._player != null:
		r._player.stop()
	if r.body != null:
		r.body.active = false
	if r._gun != null:
		r._gun.visible = false
	var sk := r._sk
	sk.reset_bone_poses()
	var by := {"L_UpperArm": Vector3(-0.3, 0.2, 0.9 * k), "R_UpperArm": Vector3(0.4, 0.3, 0.5 * k), "L_Forearm": Vector3(0, 0.1, -0.9), "R_Forearm": Vector3(0, 0, -0.55),
		"L_Thigh": Vector3(0.1, 0.05, -0.75), "R_Thigh": Vector3(-0.1, 0, -0.25), "L_Calf": Vector3(0, 0, 0.95), "R_Calf": Vector3(0, 0, 0.6), "Head1": Vector3(0.3 * k, 0.2, 0.5), "Spine2": Vector3(0.1 * k, 0.1, 0.2)}
	for n: String in by:
		var i := sk.find_bone("ValveBiped.Bip01_" + n)
		if i >= 0:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion.from_euler(by[n]))


func tick(dt: float) -> void:
	t += dt
	for e in things:
		var n: Node3D = e[0]
		var o: float = e[5]
		var far: float = e[2]
		n.position = (e[1] as Vector3) + Vector3(sin(t * 0.23 + o), sin(t * 0.31 + o * 2.3), cos(t * 0.19 + o * 1.7)) * far
		# (the droid over his desk only turns so far, and back again: all the way round its boots go through the desk)
		var turned := t * float(e[4]) if not n.has_meta("sways") else signf(e[4]) * SWAYS * sin(t * absf(e[4]) / SWAYS)
		n.basis = Basis(e[3], turned) * (e[6] as Basis)
