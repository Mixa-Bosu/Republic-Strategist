class_name SharpRig
extends DroidRig
## A B1 with the long rifle (DroidKinds "sharp"): the same droid, clips and
## paint, with an E-5s in its hands. Aiming, it leans its head down behind the
## scope. On overwatch it sweeps its lane: from one spot to the next, a look at
## each, and a thin red light shows where it is looking.

const BUTT := Vector3(0, -0.026, 0.341)
const MUZZLE := Vector3(0, 0.002, -0.872)
const EYEPIECE := Vector3(0, 0.15, 0.15)
const LENS := Vector3(0, 0.15, -0.168)
const EYE := Vector3(0.045, -0.105, 0.052)     # its right eye, from its head bone (up, back, right)
const RELIEF := 0.05                           # how far behind the scope that stays
const NECK := 44.0                             # degrees its neck goes over for it, at most
const PAD := Vector3(-0.02, 0.035, 0.03)       # the butt sits higher than an E-5's (added to SHOULDER)

## The sweep.
const LOOKS := Vector2(1.1, 2.6)               # seconds it looks at one spot
const TURN := 0.32                             # radians a second between them
const EDGE := 0.8                              # how much of its cone it uses

const LIGHT := Color(1.0, 0.09, 0.05)
const LIGHT_WIDE := 0.018
const LIGHT_FAR := 13.0 * 1.7

static var _e5s_mesh: Mesh
static var _light_mat: ShaderMaterial
static var _dot_mat: ShaderMaterial
var half := 0.0                ## half its cone in radians while it is on overwatch, else 0
var _sweep := 0.0
var _from := 0.0
var _to := 0.0
var _at := 0.0                 # seconds into this swing and look
var _swing := 0.0
var _look := 1.0
var _on := 0.0                 # the light, 0 to 1
var _line: MeshInstance3D
var _dot: MeshInstance3D
var _head := -1
var _neck := -1


func _e5() -> Node3D:
	if _e5s_mesh == null:
		var model := Models.load_model(["res://assets/models/e5s.glb"])
		if model != null:
			_e5s_mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
			model.free()
	if _e5s_mesh == null:
		return super()
	gun_butt = BUTT
	gun_tip = MUZZLE
	gun_pad = SHOULDER + PAD
	_head = _sk.find_bone("ValveBiped.Bip01_Head1")
	_neck = _sk.find_bone("ValveBiped.Bip01_Neck1")
	var gun := MeshInstance3D.new()
	gun.mesh = _e5s_mesh
	return gun


# ---------------------------------------------------------------- the scope

func hold_weapon(layer: BodyLayer, w: float, aim: Vector3) -> void:
	super(layer, w, aim)
	if _dying or _gun == null or _head == -1 or _neck == -1 or w < 0.002:
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var g := _gun.transform
	var head := to_rig * _sk.get_bone_global_pose(_head)
	var keep := _sk.get_bone_global_pose(_head).basis.get_rotation_quaternion()
	var hb := head.basis.orthonormalized()
	var goal := g * EYEPIECE + g.basis.z * RELIEF - hb * EYE        # where its head would have to be
	var root := (to_rig * _sk.get_bone_global_pose(_neck)).origin
	var was := head.origin - root
	var want := goal - root
	if was.length() < 0.01 or want.length() < 0.01:
		return
	var q := Quaternion(was.normalized(), want.normalized())
	var most := deg_to_rad(NECK)
	if q.get_angle() > most:
		q = Quaternion(q.get_axis(), most)
	q = Quaternion.IDENTITY.slerp(q, w)
	var r := to_rig.basis.orthonormalized().get_rotation_quaternion()
	BodyLayer._turn(_sk, _neck, r.inverse() * q * r)
	BodyLayer._set_global(_sk, _head, keep)


# ---------------------------------------------------------------- its lane

## Where in its cone it is looking (radians off the middle).
func sweep(delta: float) -> float:
	if half <= 0.0:
		_sweep = 0.0
		return 0.0
	_at += delta
	if _at >= _swing + _look:
		_at = 0.0
		_from = _sweep
		# Over to the other side more often than not.
		var side := -signf(_from) if absf(_from) > 0.02 and randf() < 0.75 else (1.0 if randf() < 0.5 else -1.0)
		_to = side * randf_range(0.15, 1.0) * half * EDGE
		_swing = maxf(0.5, absf(_to - _from) / TURN)
		_look = randf_range(LOOKS.x, LOOKS.y)
	_sweep = lerpf(_from, _to, smoothstep(0.0, 1.0, _at / maxf(0.01, _swing)))
	return _sweep


## On overwatch, or off it (0).
func watch(half_: float) -> void:
	if half_ > 0.0 and half <= 0.0:
		_from = 0.0
		_to = 0.0
		_at = 0.0
		_swing = 0.01
		_look = 1.4
	half = half_


func _process(delta: float) -> void:
	super(delta)
	_on = move_toward(_on, 1.0 if half > 0.0 and not _dying and body != null and body.aim_w > 0.9 else 0.0, delta * (1.4 if half > 0.0 else 5.0))
	if _on <= 0.0:
		if _line != null:
			_line.hide()
			_dot.hide()
		return
	_light()


## A thin red light from under the scope to whatever it falls on.
func _light() -> void:
	if _line == null:
		_make_light()
	var gt := _gun.global_transform
	var from := gt * LENS
	var way := -gt.basis.z.normalized()
	var far := LIGHT_FAR
	var hit := {}
	var world := get_world_3d()
	if world != null:
		var q := PhysicsRayQueryParameters3D.create(from, from + way * LIGHT_FAR, Solid.LAYER | Solid.FLOOR)
		hit = world.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			far = from.distance_to(hit.position)
	_line.visible = is_visible_in_tree()
	_line.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, far)), from)
	_line.set_instance_shader_parameter("on", _on)
	_line.set_instance_shader_parameter("far", far)
	_dot.visible = _line.visible and not hit.is_empty()
	if _dot.visible:
		_dot.global_position = hit.position - way * 0.03
		_dot.set_instance_shader_parameter("on", _on)


func _make_light() -> void:
	if _light_mat == null:
		_light_mat = ShaderMaterial.new()
		_light_mat.shader = load("res://scripts/battle/aim_light.gdshader")
		_light_mat.set_shader_parameter("tint", LIGHT)
		_light_mat.set_shader_parameter("wide", LIGHT_WIDE)
		_dot_mat = ShaderMaterial.new()
		_dot_mat.shader = load("res://scripts/battle/aim_dot.gdshader")
		_dot_mat.set_shader_parameter("tint", LIGHT)
	var strip := QuadMesh.new()
	strip.size = Vector2(1, 1)
	_line = MeshInstance3D.new()
	_line.mesh = strip
	_line.material_override = _light_mat
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.custom_aabb = AABB(Vector3(-0.5, -0.5, -1.0), Vector3(1, 1, 1))
	_line.top_level = true
	add_child(_line)
	_dot = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	_dot.mesh = q
	_dot.material_override = _dot_mat
	_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dot.top_level = true
	add_child(_dot)
