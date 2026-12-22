class_name VnDroid
extends Node3D
## The Separatists' tactical droid as the story shows him: the battlefield's
## own model (DroidRig "tactical") with no blaster, his hands folded in front
## of him. His clips are the clones', baked onto him (tools/bake_anims.gd,
## "officer"). He is a machine: he stands dead still, and his head turns in
## short, quick steps like a camera.

const LIB := "res://assets/anims/droid_officer.res"
const BONE := "ValveBiped.Bip01_"
const TURN := deg_to_rad(110.0)      # his head's speed, a second
const HEAD_FAR := 0.42               # how far it goes to a side
const CHEST := 0.3                   # how much of it his chest follows

var rig: DroidRig
var still := false                   ## look straight ahead (a photograph)
var _sk: Skeleton3D
var _player: AnimationPlayer
var _head := -1
var _chest := -1
var _yaw := 0.0
var _to := 0.0
var _body_yaw := 0.0
var _wait := 1.2
var _busy := 0.0                     # seconds left of a gesture


## Null when his model or his clips aren't there.
static func create() -> VnDroid:
	if not ResourceLoader.exists(LIB):
		return null
	var d := VnDroid.new()
	d.rig = DroidRig.create(false, false, false, "tactical")
	d.add_child(d.rig)
	d._player = d.rig.find_children("*", "AnimationPlayer", true, false).front()
	if d._player == null:
		d.free()
		return null
	d.rig.body.active = false
	d.rig._gun.visible = false
	d._sk = d._player.get_parent()
	d._head = d._sk.find_bone(BONE + "Head1")
	d._chest = d._sk.find_bone(BONE + "Spine2")
	d._player.add_animation_library("officer", load(LIB))
	d.rig.drive("officer/stand")
	d._player.mixer_applied.connect(d._pose)
	return d


## What he does while he says a line: a shake of the head for a no, his hands
## held out for an order.
func say(text: String) -> void:
	var t := text.to_lower()
	gesture("shake" if t.contains(" not ") or t.contains("cannot") else "forward")
	_to = 0.0                        # he looks at you when he talks
	_wait = 2.5


func gesture(clip: String) -> void:
	if not _player.has_animation("officer/" + clip):
		return
	rig.drive("officer/" + clip, 1.0, 0.35)
	_busy = _player.get_animation("officer/" + clip).length - 0.4


func _process(delta: float) -> void:
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			rig.drive("officer/stand", 1.0, 0.4)
	if still:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(1.6, 4.2)
		_to = 0.0 if absf(_to) > 0.05 and randf() < 0.5 else randf_range(-HEAD_FAR, HEAD_FAR)
	_yaw = move_toward(_yaw, _to, TURN * delta)
	_body_yaw = lerpf(_body_yaw, _to * CHEST, 1.0 - exp(-3.0 * delta))


## After the clip: his chest and head turn by themselves.
func _pose() -> void:
	if not is_inside_tree() or _head < 0 or _chest < 0:
		return
	var up := (_sk.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
	for part in [[_chest, _body_yaw], [_head, _yaw - _body_yaw]]:
		var i: int = part[0]
		var over := _sk.get_bone_global_pose(_sk.get_bone_parent(i)).basis.get_rotation_quaternion()
		var now := _sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
		_sk.set_bone_pose_rotation(i, (over.inverse() * Quaternion(up, part[1]) * now).normalized())
