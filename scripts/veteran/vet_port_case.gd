class_name VetPortCase
extends RefCounted
## The long case ("DRILL BITS") in one man's hand, down at his side: his arm
## hangs straight, his fist is round the grip, and the case goes with his
## hips as he walks.
##
##   VetPortCase.give(rig)            in his left hand. Free it to take it off him.

const GRIP := Vector3(0, 0.186, 0)


static func give(rig: TrooperRig, s := "l") -> Node3D:
	var n := VetKit.long_case(rig, Vector3.ZERO)
	n.name = "LongCase"
	VetKit.weld(n)
	var out := 1.0 if s == "l" else -1.0
	var now := [Vector3.ZERO, 0.0]           # how far it hangs behind his step, and its swing
	VetPortAfter.on(rig, func(delta: float) -> void:
		if not is_instance_valid(n) or not n.visible:
			return
		var k := rig.size()
		var inv := rig.global_transform.affine_inverse()
		var hip := inv * rig.bone_pos("pelvis")
		var off := (hip - Vector3(0, 0.905 * k, 0)) * Vector3(0.6, 0.9, 0.5)
		now[0] = (now[0] as Vector3).lerp(off, 1.0 - exp(-14.0 * delta))
		var foot := (inv * rig.bone_pos(s + "_foot")).z - (inv * rig.bone_pos(("r" if s == "l" else "l") + "_foot")).z
		now[1] = lerpf(now[1], -foot * 5.0, 1.0 - exp(-7.0 * delta))
		var fist := Vector3(out * 0.302, 0.775, 0.02) * k + (now[0] as Vector3)
		var b := Basis(Vector3.UP, deg_to_rad(out * 2.0)) * Basis(Vector3.RIGHT, deg_to_rad(3.0 + float(now[1])))
		n.transform = Transform3D(b, fist - b * GRIP)
		var g := rig.global_basis
		VetPortAfter.hand(rig, s, rig.global_transform * (fist + Vector3(out * 0.012, 0.004, 0)), g * Vector3(-out * 0.18, -1.0, 0.05), g * Vector3(-out, -0.12, 0), Vector3(out * 0.35, 0, -1), 0.95))
	return n
