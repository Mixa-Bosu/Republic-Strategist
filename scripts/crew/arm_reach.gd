class_name ArmReach
extends RefCounted
## An arm taken from wherever its clip has it to a place for its hand, `w` of the
## way: at 0 nothing has moved, and in between nothing jumps. For moves that are
## laid over any way of standing (GunBrace, HelmetArm). Call `to`, again if the
## place depends on where the elbow is, and then `hand`.
##
## All in his own space (metres, x to his left, y up, z ahead).

const REACHES := 0.03      # metres short of its full length from where on an arm only gets there little by little
const BENT := 0.10         # metres an elbow is off the line from his shoulder to his hand, more or less
const ROLLS := 0.6         # how much of a turn of his hand his forearm takes over


static func at(rig: TrooperRig, bone: String) -> Transform3D:
	var sk := rig.skeleton()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var b := sk.get_bone_global_pose(rig._bone[bone])
	return Transform3D((to_rig.basis * b.basis).orthonormalized(), to_rig * b.origin)


## His wrist to `to`, his elbow out that way.
static func to(rig: TrooperRig, s: String, to_: Vector3, elbow: Vector3, w: float) -> void:
	var sk := rig.skeleton()
	var to_rig := rig.global_transform.affine_inverse() * sk.global_transform
	var up: int = rig._bone[s + "_upper"]
	var fo: int = rig._bone[s + "_fore"]
	var ha: int = rig._bone[s + "_hand"]
	var from := to_rig * sk.get_bone_global_pose(up).origin
	var mid := to_rig * sk.get_bone_global_pose(fo).origin
	var long := from.distance_to(mid) + mid.distance_to(to_rig * sk.get_bone_global_pose(ha).origin)
	var far := to_ - from
	var short := REACHES * rig.size() * w
	if far.length() > long - short and short > 0.0001:
		to_ = from + far.normalized() * (long - short * exp((long - short - far.length()) / short))
	BodyLayer.arm_to(sk, up, fo, ha, to_rig.affine_inverse() * to_, false)
	from = to_rig * sk.get_bone_global_pose(up).origin
	mid = to_rig * sk.get_bone_global_pose(fo).origin
	var line := (to_rig * sk.get_bone_global_pose(ha).origin - from).normalized()
	var now := (mid - from) - line * (mid - from).dot(line)
	var want := elbow - line * elbow.dot(line)
	if want.length() < 0.001 or now.length() < 0.001:
		return
	# (nearly straight, an arm has no elbow to speak of: it takes the way it's asked at once)
	want = now * (1.0 - w) + want.normalized() * BENT * rig.size() * w
	BodyLayer._turn(sk, up, Quaternion((to_rig.basis.orthonormalized().inverse() * line).normalized(), now.signed_angle_to(want, line)))


## His hand turned like that, and his forearm over with it. `rolled` is what
## `roll` said before the arm was moved.
static func hand(rig: TrooperRig, s: String, turned: Basis, rolled: float) -> void:
	var sk := rig.skeleton()
	var fo: int = rig._bone[s + "_fore"]
	var ha: int = rig._bone[s + "_hand"]
	var in_sk := ((rig.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized().inverse() * turned).get_rotation_quaternion()
	BodyLayer._set_global(sk, ha, in_sk)
	var over := wrapf(roll(rig, s) - rolled, -PI, PI) * ROLLS
	var axis := (sk.get_bone_global_pose(ha).origin - sk.get_bone_global_pose(fo).origin).normalized()
	BodyLayer._turn(sk, fo, Quaternion(axis, over))
	BodyLayer._set_global(sk, ha, in_sk)


## How far his hand is turned over on his forearm (radians about it).
static func roll(rig: TrooperRig, s: String) -> float:
	var sk := rig.skeleton()
	var ha: int = rig._bone[s + "_hand"]
	var axis := sk.get_bone_rest(ha).origin.normalized()
	var by := sk.get_bone_pose_rotation(ha) * sk.get_bone_rest(ha).basis.get_rotation_quaternion().inverse()
	return 2.0 * atan2(Vector3(by.x, by.y, by.z).dot(axis), by.w)
