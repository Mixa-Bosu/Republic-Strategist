class_name RunStoop
extends SkeletonModifier3D
## A droid under a roof that is too low for it: its hips go down, its knees
## bend, its back tips forward and its head stays up. It runs after its clip
## and its BodyLayer, and its feet stay where those have them.
##
##   var s := RunStoop.on(rig)        s.down = 0.3        metres

const MOST := 0.62                ## metres it can make itself lower
const TIPS := 0.62                ## radians its back tips at the most

var down := 0.0                   ## how much lower it is than it stands
var reach := {}                   ## "r", "l" -> where that hand is instead (world space)
var edge := []                    ## [where its blade goes from its hand, where the edge looks] (world space), or as its clip has it
var press := []                   ## [where the fingers of its left hand go, where its palm looks] (world space)
var arms := {}                    ## ... and where hand and elbow came out: side -> [hand, elbow]
var _rig: DroidRig
var _legs: Array = []
var _hips := -1
var _back: Array[int] = []
var _neck := -1


static func on(rig: DroidRig) -> RunStoop:
	if rig.has_meta("stoop"):
		return rig.get_meta("stoop")
	var s := RunStoop.new()
	s._rig = rig
	rig._sk.add_child(s)
	var to_rig := rig.global_transform.affine_inverse() * rig._sk.global_transform
	for side: String in ["L", "R"]:
		var it := Boots.leg(rig._sk, to_rig, side)
		if it != null:
			s._legs.append(it)
			s._hips = rig._sk.get_bone_parent(it.thigh)
	for b: String in ["Spine", "Spine1", "Spine2"]:
		var i := rig._sk.find_bone("ValveBiped.Bip01_" + b)
		if i != -1:
			s._back.append(i)
	s._neck = rig._sk.find_bone("ValveBiped.Bip01_Neck1")
	rig.set_meta("stoop", s)
	return s


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if down < 0.01 and reach.is_empty() or _hips == -1 or not is_instance_valid(_rig):
		return
	var world := sk.global_transform
	var here := _rig.global_transform
	var inv := world.affine_inverse()
	var tips := TIPS * clampf(down / MOST, 0.0, 1.0)
	# (what the back takes off by tipping, the knees needn't)
	var sinks := maxf(0.0, down - 0.72 * (1.0 - cos(tips)) - 0.10 * sin(tips))
	var feet := []
	for it: Boots.One in _legs:
		var f := sk.get_bone_global_pose(it.foot)
		feet.append([f.origin, f.basis.get_rotation_quaternion()])
	var pa := sk.get_bone_parent(_hips)
	var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
	# (its hips go back a little, or it would fall on its face)
	var off := inv.basis * (Vector3.DOWN * sinks - here.basis.z.normalized() * 0.22 * sin(tips))
	sk.set_bone_pose_position(_hips, px.affine_inverse() * (sk.get_bone_global_pose(_hips).origin + off))
	var side := (inv.basis * here.basis.x).normalized()
	for i in _back:
		BodyLayer._turn(sk, i, Quaternion(side, tips / _back.size()))
	if _neck != -1:
		BodyLayer._turn(sk, _neck, Quaternion(side, -tips * 0.85))
	for i in _legs.size():
		Boots.set_foot(sk, _legs[i], feet[i][0], feet[i][1], world, here)
	for s: String in reach:
		var arm := "ValveBiped.Bip01_%s_" % s.to_upper()
		var fore := sk.find_bone(arm + "Forearm")
		var hand := sk.find_bone(arm + "Hand")
		BodyLayer.arm_to(sk, sk.find_bone(arm + "UpperArm"), fore, hand, inv * (reach[s] as Vector3), false)
		if s == "r" and not edge.is_empty():
			_turns_blade(sk, hand, (inv.basis * (edge[0] as Vector3)).normalized(), (inv.basis * (edge[1] as Vector3)).normalized())
		if s == "l" and not press.is_empty():
			var x := (inv.basis * (press[0] as Vector3)).normalized()
			var y := -(inv.basis * (press[1] as Vector3))
			y = (y - x * y.dot(x)).normalized()
			BodyLayer._set_global(sk, hand, Basis(x, y, x.cross(y)).get_rotation_quaternion())
		arms[s] = [world * sk.get_bone_global_pose(hand).origin, world * sk.get_bone_global_pose(fore).origin]
	# (its blade goes with its hand)
	if _rig.has_method("hold_weapon"):
		_rig.call("hold_weapon", _rig.body, 0.0, Vector3.FORWARD)


## Turn its hand so that the blade in it lies like that (BladeRig.hold_weapon
## has it come out on the thumb's side, a little forward).
static func _turns_blade(sk: Skeleton3D, hand: int, up: Vector3, flat: Vector3) -> void:
	flat = (flat - up * flat.dot(up)).normalized()
	var x := flat * 0.96 + up * 0.28
	var z := flat * 0.28 - up * 0.96
	BodyLayer._set_global(sk, hand, Basis(x, z.cross(x), z).get_rotation_quaternion())
