class_name RidgeFallen
extends RefCounted
## The men who were in the holes when it was over: each held still in one
## moment of a clip, and set right from there by hand: how his head hangs, where
## his legs lie, what he has in his fingers. Nothing moves him any more but
## whoever takes hold of him (`rig`'s own transform).

var rig: TrooperRig
var _ready_ := false


## clip and second: how he lies. After `settle()` he is there.
func _init(up: Node3D, who: String, clip: String, at: float, opts := {}) -> void:
	var o := {"set": "hub", "mud": 0.9}
	o.merge(opts, true)
	rig = RidgeMen.make(up, who, o)
	rig.play_anim(clip, 0.0, at)
	rig.clip_speed(0.001)


## A frame or two later his bones are where the clip has them: held there.
func settle() -> void:
	if _ready_:
		return
	_ready_ = true
	rig.set_process(false)
	rig._player.advance(0.0)   # (under VetPart.warm_up nothing has run yet: he'd stay on the clip's first frame)
	rig._player.active = false


## Sat against something behind him, his chin on his chest. head and chest:
## degrees (forward, to his left, over); legs: which way his thighs and his
## calves lie in his own space, his left one first.
func sits(head: Vector3, chest: Vector3, legs: Array) -> void:
	settle()
	rig.nudge("spine", chest.x * 0.4, chest.y * 0.4, chest.z * 0.4)
	rig.nudge("chest", chest.x * 0.6, chest.y * 0.6, chest.z * 0.6)
	rig.nudge("head", head.x, head.y, head.z)
	for i in 2:
		var s := ["l", "r"][i] as String
		_leg(s + "_thigh", s + "_calf", legs[i][0])
		_leg(s + "_calf", s + "_foot", legs[i][1])


func _leg(bone: String, child: String, own: Vector3) -> void:
	var w := (rig.global_basis.orthonormalized() * own).normalized()
	rig._point(bone, child, (rig._model.global_transform.basis.orthonormalized().inverse() * w).normalized())


## A hand of his on something, in the world: [palm, fingers, the palm's way, elbow (his own space), grip].
func hand(s: String, h: Array) -> void:
	rig.lay_hand(s, h[0], h[1], h[2], h[3], h[4])


## Moved so that his hips are there.
func hips_at(p: Vector3) -> void:
	rig.global_position += p - rig.bone_pos("pelvis")


var _limp := []        # [bone, its child, how it was turned, where it points once he's down (the world)]

## Turned over onto his back, his arms and legs don't stay as they were: they
## come down beside him. head: which way that is from his hips, flat.
func lets_fall(head: Vector3) -> void:
	settle()
	_limp.clear()
	for s: String in ["l", "r"]:
		# (what's his left now is his right once he's over)
		var o := rig.bone_pos(s + "_thigh") - rig.bone_pos(("r" if s == "l" else "l") + "_thigh")
		var side := -(o - head * o.dot(head)).normalized() * Vector3(1, 0, 1)
		var bent := 0.34 if s == "r" else 0.10
		for b: Array in [["_thigh", "_calf", -head + side * bent + Vector3.DOWN * 0.10], ["_calf", "_foot", -head - side * bent * 0.9 + Vector3.DOWN * 0.07],
				["_upper", "_fore", -head * 0.75 + side * 0.72 + Vector3.DOWN * 0.22], ["_fore", "_hand", -head * 0.95 + side * 0.25 + Vector3.DOWN * 0.10]]:
			var bone: String = s + b[0]
			_limp.append([bone, s + b[1], rig._sk.get_bone_pose_rotation(rig._bone[bone]), (b[2] as Vector3).normalized()])


## k: 0 as he was, 1 down.
func falls(k: float) -> void:
	var sk: Skeleton3D = rig._sk
	for m: Array in _limp:
		var i: int = rig._bone[m[0]]
		sk.set_bone_pose_rotation(i, m[2])
		var g := sk.get_bone_global_pose(i)
		var now := (sk.get_bone_global_pose(rig._bone[m[1]]).origin - g.origin).normalized()
		var to := (sk.global_basis.orthonormalized().inverse() * (m[3] as Vector3)).normalized()
		var turn := Basis(Quaternion.IDENTITY.slerp(Quaternion(now, to), k))
		var up := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis
		sk.set_bone_pose_rotation(i, (up.inverse() * turn * g.basis).get_rotation_quaternion())
