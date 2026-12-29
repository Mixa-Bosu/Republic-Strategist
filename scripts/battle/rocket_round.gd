class_name RocketRound
extends Node3D
## The rocket B2's round: grey body, red nose. In his tube it is only that;
## in the air it burns and leaves a trail (light it with burns(), let it go
## with spent(), which leaves the smoke hanging).

const NOSE := Color("6e2217")
const BODY := Color("5f666e")
const FIRE := Color(1.0, 0.72, 0.38)
const SMOKE := Color(1.0, 0.88, 0.74)
const HANGS := 1.7              # how long the smoke stays, in seconds

var _flames := []
var _light: OmniLight3D
var _trail: CPUParticles3D


func _init() -> void:
	_tube(0.042, 0.042, 0.26, 0.0, BODY, 0.55)
	_tube(0.008, 0.042, 0.09, -0.175, NOSE, 0.35)
	_tube(0.034, 0.026, 0.05, 0.15, Color("2b2e33"), 0.7)


func _tube(front: float, back: float, long: float, z: float, col: Color, metal: float) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = front
	c.bottom_radius = back
	c.height = long
	c.radial_segments = 14
	m.mesh = c
	m.rotation.x = -PI / 2
	m.position.z = z
	m.material_override = Models.mat(col, metal, 0.5)
	add_child(m)


## Fins out, engine lit.
func burns() -> void:
	for i in 4:
		var fin := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.006, 0.075, 0.085)
		fin.mesh = b
		fin.position = Vector3(0, 0.07, 0.1).rotated(Vector3.BACK, PI / 4 + i * PI / 2)
		fin.rotation.z = PI / 4 + i * PI / 2
		fin.material_override = Models.mat(BODY, 0.55, 0.5)
		add_child(fin)
	# The flame: a white heart, then three larger and dimmer behind it.
	for f in [[0.22, 0.6, Color(1.0, 0.94, 0.82)], [0.3, 1.15, FIRE], [0.5, 0.8, FIRE], [0.72, 0.5, Color(1.0, 0.5, 0.2)]]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(f[1])
		m.mesh = q
		m.position.z = f[0]
		m.material_override = BattleFx.paint("flare", f[2], true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_flames.append(m)
	_light = OmniLight3D.new()
	_light.light_color = FIRE
	_light.omni_range = 4.0
	_light.light_energy = 2.2
	_light.position.z = 0.35
	add_child(_light)
	_trail = CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.95
	_trail.mesh = puff
	var mat := BattleFx.paint("smoke_b", SMOKE, false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	_trail.material_override = mat
	_trail.local_coords = false
	_trail.fixed_fps = 0
	_trail.fract_delta = true
	_trail.lifetime = HANGS
	_trail.amount = int(HANGS * 110)
	_trail.lifetime_randomness = 0.25
	_trail.direction = Vector3.BACK
	_trail.spread = 25.0
	_trail.initial_velocity_min = 0.3
	_trail.initial_velocity_max = 1.4
	_trail.damping_min = 1.5
	_trail.damping_max = 2.5
	_trail.gravity = Vector3(0, 0.22, 0)
	_trail.angle_max = 360.0
	_trail.scale_amount_min = 0.7
	_trail.scale_amount_max = 1.25
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.22))
	grow.add_point(Vector2(0.15, 0.6))
	grow.add_point(Vector2(1, 1.3))
	_trail.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.8, 0.55, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.07, Color(1, 1, 1, 0.8))
	fade.add_point(0.5, Color(1, 1, 1, 0.45))
	_trail.color_ramp = fade
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.position.z = 0.4
	add_child(_trail)
	_trail.emitting = true


func _process(_delta: float) -> void:
	for m in _flames:
		m.scale = Vector3.ONE * randf_range(0.8, 1.15)
	if _light != null:
		_light.light_energy = randf_range(1.8, 2.6)


## It has hit something: gone, and the smoke behind it thins out by itself.
func spent() -> void:
	if _trail != null and is_inside_tree():
		_trail.reparent(get_parent())
		_trail.emitting = false
		var t := _trail
		get_tree().create_timer(HANGS + 0.2).timeout.connect(func():
			if is_instance_valid(t):
				t.queue_free())
	queue_free()
