class_name ColdRennShrug
extends SkeletonModifier3D
## A man who has no idea either: both shoulders up to his helmet, his hands
## open before him, his head to one side. Then all of it down again, the
## shoulders first.
##
##   var s := ColdRennShrug.on_rig(rig)
##   s.at(seconds, man)          every frame. True: it's over

const UP := 0.42
const HOLDS := 1.10
const OVER := 1.95
const HIGH := 0.42               # radians his collarbones go up
const TILT := 0.24

var rig: TrooperRig
var k := 0.0                     # his shoulders
var tilt := 0.0
var _sent := 0


static func on_rig(r: TrooperRig) -> ColdRennShrug:
	var h := ShipHands.on_rig(r)
	var s := ColdRennShrug.new()
	s.rig = r
	s.name = "Shrug"
	r.skeleton().add_child(s)
	r.skeleton().move_child(s, h.get_index())      # (his arms start from where his shoulders are)
	return s


func at(t: float, _m: LiveMan) -> bool:
	var h := ShipHands.on_rig(rig)
	if _sent == 0:
		_sent = 1
		h.to("r", "shrug", func() -> Array: return [Vector3(-0.340, 1.235, 0.300), Vector3(-0.66, 0.16, 0.73), Vector3(0.10, 1.0, -0.10), 0.12], 0.42, Vector3(0.55, -0.85, -0.15))
		h.to("l", "shrug", func() -> Array: return [Vector3(0.325, 1.200, 0.310), Vector3(0.62, 0.12, 0.77), Vector3(-0.12, 1.0, -0.06), 0.14], 0.50, Vector3(0.55, -0.85, -0.15))
	elif _sent == 1 and t > HOLDS + 0.08:
		_sent = 2
		h.free_up()
	k = smoothstep(0.05, UP, t) * (1.0 - smoothstep(HOLDS, HOLDS + 0.38, t))
	tilt = smoothstep(0.12, UP + 0.12, t) * (1.0 - smoothstep(HOLDS + 0.1, OVER - 0.1, t))
	if t > OVER:
		k = 0.0          # (it stays on him, idle: taken off, the skeleton shows his bare clip for one frame, and his head jumped 30 degrees)
		tilt = 0.0
		return true
	return false


func _process_modification_with_delta(_delta: float) -> void:
	if rig == null or k + tilt <= 0.001:
		return
	var sk := rig.skeleton()
	var ahead := sk.global_basis.orthonormalized().inverse() * rig.global_basis.z.normalized()
	for s in ["l", "r"]:
		var i := sk.get_bone_parent(rig._bone[s + "_upper"])
		if i >= 0:
			_turn(sk, i, Quaternion(ahead.normalized(), HIGH * k * (1.0 if s == "l" else -1.0)))
	var head := sk.find_bone("ValveBiped.Bip01_Head1")
	if head >= 0:
		_turn(sk, head, Quaternion(ahead.normalized(), -TILT * tilt))


static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var g := sk.get_bone_global_pose(i)
	sk.set_bone_global_pose(i, Transform3D(Basis(q) * g.basis, g.origin))
