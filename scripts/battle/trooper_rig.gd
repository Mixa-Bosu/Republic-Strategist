class_name TrooperRig
extends Node3D
## Animates a trooper in code by bending its bones: idle breathing, running,
## aiming, recoil. Works with the Source-style (ValveBiped) skeleton of the
## 327th model and any skeleton with similar bone names. If there's no model,
## it builds a simple stand-in and animates that instead.
##
## Real animations (e.g. from Mixamo) can replace this later; see README.

enum { IDLE, RUN, AIM }

const BONES := {
	"spine": ["spine1", "spine_01", "spine"],
	"l_thigh": ["l_thigh", "leftupleg", "thigh_l"],
	"r_thigh": ["r_thigh", "rightupleg", "thigh_r"],
	"l_calf": ["l_calf", "leftleg", "calf_l"],
	"r_calf": ["r_calf", "rightleg", "calf_r"],
	"l_upper": ["l_upperarm", "leftarm", "upperarm_l"],
	"r_upper": ["r_upperarm", "rightarm", "upperarm_r"],
	"l_fore": ["l_forearm", "leftforearm", "lowerarm_l"],
	"r_fore": ["r_forearm", "rightforearm", "lowerarm_r"],
	"r_hand": ["r_hand", "righthand", "hand_r"],
}

var state := IDLE
var _model: Node3D
var _sk: Skeleton3D
var _bone := {}       # key -> bone index
var _axis := {}       # key -> swing axis in the bone's parent space
var _rest := {}       # key -> rest rotation (after arms were relaxed)
var _t := randf() * 10.0
var _recoil := 0.0
var _aim_blend := 0.0
var _run_blend := 0.0
var _ready_done := false


static func create(height: float, team: Color) -> TrooperRig:
	var rig := TrooperRig.new()
	rig._model = Models.make_trooper(height)
	if rig._model == null:
		rig._model = _stand_in(height, team)
	rig.add_child(rig._model)
	return rig


func _ready() -> void:
	# The model relaxes its arms in its own ready, which runs before ours.
	var found := _model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	_sk = found[0]
	for key in BONES:
		for want in BONES[key]:
			if _bone.has(key):
				break
			for i in _sk.get_bone_count():
				if _sk.get_bone_name(i).to_lower().ends_with(want):
					_bone[key] = i
					break
	# Swing axis = the model's left-right axis, written in each bone's parent space.
	var to_model := Transform3D.IDENTITY
	var node: Node = _sk
	while node != self and node is Node3D:
		to_model = node.transform * to_model
		node = node.get_parent()
	var side_axis := (to_model.basis.inverse() * Vector3.RIGHT).normalized()
	for key in _bone:
		var i: int = _bone[key]
		var parent := _sk.get_bone_parent(i)
		var pb := _sk.get_bone_global_pose(parent).basis.orthonormalized() if parent != -1 else Basis.IDENTITY
		_axis[key] = (pb.inverse() * side_axis).normalized()
		_rest[key] = _sk.get_bone_pose_rotation(i)
	_add_blaster()
	_ready_done = true


## Swing a bone forward (negative) or back (positive), in degrees.
func _swing(key: String, degrees: float) -> void:
	if not _bone.has(key):
		return
	var q := Quaternion(_axis[key], deg_to_rad(degrees))
	_sk.set_bone_pose_rotation(_bone[key], q * _rest[key])


func recoil() -> void:
	_recoil = 1.0


func _process(delta: float) -> void:
	_t += delta
	_recoil = move_toward(_recoil, 0.0, delta * 6.0)
	_aim_blend = move_toward(_aim_blend, 1.0 if state == AIM else 0.0, delta * 5.0)
	_run_blend = move_toward(_run_blend, 1.0 if state == RUN else 0.0, delta * 6.0)
	if _sk == null:
		_animate_stand_in()
		return
	if not _ready_done:
		return
	var run := _t * 11.0
	var sw := sin(run) * _run_blend
	var breathe := sin(_t * 2.0) * 1.5
	# Legs
	_swing("l_thigh", -sw * 38.0)
	_swing("r_thigh", sw * 38.0)
	_swing("l_calf", maxf(0.0, -cos(run)) * 55.0 * _run_blend + 4.0 * _run_blend)
	_swing("r_calf", maxf(0.0, cos(run)) * 55.0 * _run_blend + 4.0 * _run_blend)
	# Body lean + bob
	_swing("spine", -10.0 * _run_blend + breathe * (1.0 - _run_blend) - 6.0 * _aim_blend)
	_model.position.y = absf(sin(run)) * 0.06 * _run_blend
	# Arms: swing when running, raise the blaster when aiming.
	var kick := _recoil * 12.0
	_swing("l_upper", lerpf(sw * 30.0, -55.0, _aim_blend) + kick * 0.5)
	_swing("r_upper", lerpf(-sw * 30.0 - 10.0 * _run_blend, -80.0, _aim_blend) + kick)
	_swing("l_fore", lerpf(-25.0 * _run_blend, -55.0, _aim_blend))
	_swing("r_fore", lerpf(-35.0 * _run_blend, -10.0, _aim_blend) - kick * 0.5)


## A simple DC-15 style blaster in the right hand.
func _add_blaster() -> void:
	if not _bone.has("r_hand"):
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = _bone["r_hand"]
	_sk.add_child(att)
	var gun := Node3D.new()
	att.add_child(gun)
	var parts := [
		[Vector3(0.05, 0.07, 0.42), Vector3(0, 0.0, -0.12), "2b2e33"],
		[Vector3(0.035, 0.035, 0.25), Vector3(0, 0.02, -0.42), "1c1e22"],
		[Vector3(0.04, 0.12, 0.05), Vector3(0, -0.07, 0.0), "1c1e22"],
		[Vector3(0.03, 0.04, 0.12), Vector3(0, 0.06, -0.1), "44474d"],
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		m.mesh = b
		m.position = p[1]
		m.material_override = Models.mat(Color(p[2]), 0.6, 0.4)
		gun.add_child(m)
	# Undo the skeleton's own scale, and point the barrel the way the hand points.
	await get_tree().process_frame
	if not is_instance_valid(gun):
		return
	var hand_g := _sk.get_bone_global_pose(_bone["r_hand"])
	var fore_g := _sk.get_bone_global_pose(_bone["r_fore"]) if _bone.has("r_fore") else hand_g
	var dir_sk := (hand_g.origin - fore_g.origin).normalized()
	var to_world := _sk.global_basis
	var dir_world := (to_world * dir_sk).normalized()
	var up_world := (global_basis * Vector3.FORWARD).normalized()
	var want := Basis.looking_at(dir_world, up_world if absf(dir_world.dot(up_world)) < 0.95 else Vector3.UP)
	# Setting the world basis directly also drops the skeleton's scale.
	gun.global_basis = want
	gun.global_position = att.global_position + dir_world * 0.05


# ---------------------------------------------------------------- no model

static func _stand_in(height: float, team: Color) -> Node3D:
	var root := Node3D.new()
	var armour := Models.mat(Color("e6e6e2"), 0.0, 0.6)
	var parts := {
		"body": [CapsuleMesh, Vector3(0, height * 0.6, 0), Vector3(0.36, height * 0.42, 0.25)],
		"head": [SphereMesh, Vector3(0, height * 0.9, 0), Vector3(0.24, 0.26, 0.26)],
		"l_leg": [BoxMesh, Vector3(0.1, height * 0.22, 0), Vector3(0.13, height * 0.44, 0.15)],
		"r_leg": [BoxMesh, Vector3(-0.1, height * 0.22, 0), Vector3(0.13, height * 0.44, 0.15)],
	}
	for key in parts:
		var p: Array = parts[key]
		var m := MeshInstance3D.new()
		var mesh: PrimitiveMesh = p[0].new()
		m.mesh = mesh
		m.scale = p[2]
		m.name = key
		m.position = p[1]
		m.material_override = armour if key != "head" else Models.mat(team.lerp(Color.WHITE, 0.5), 0.0, 0.5)
		root.add_child(m)
	return root


func _animate_stand_in() -> void:
	var run := _t * 11.0
	_model.position.y = absf(sin(run)) * 0.06 * _run_blend
	_model.rotation.x = -0.15 * _run_blend
	for key in ["l_leg", "r_leg"]:
		var leg := _model.get_node_or_null(key) as Node3D
		if leg:
			leg.rotation.x = sin(run) * 0.6 * _run_blend * (1 if key == "l_leg" else -1)
