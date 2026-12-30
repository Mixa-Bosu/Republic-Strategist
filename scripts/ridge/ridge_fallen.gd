class_name RidgeFallen
extends RefCounted
## The men who were in the holes when it was over: each held still in one
## moment of a clip, and set right from there by hand: how his head hangs, where
## his legs lie, what he has in his fingers. Nothing moves him any more but
## whoever takes hold of him: `rig`'s own transform, or `drops()` and the points
## of his Ragdoll.

var rig: TrooperRig
var rag: Ragdoll               ## drops()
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


## He is limp from here on (Ragdoll), and lies the way he falls.
func drops(floor_at: Callable, push := Vector3.ZERO, solids = null) -> Ragdoll:
	settle()
	rag = Ragdoll.fall(rig, push, floor_at, solids)
	return rag
