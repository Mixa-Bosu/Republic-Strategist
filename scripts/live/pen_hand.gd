class_name PenHand
extends RefCounted
## A pen or a pencil in somebody's fingers the way you write with it: between
## the pads of his thumb and his first finger, on the side of the second one,
## its other end over the web of his thumb.
##
##   PenHand.hold(rig, k)        his fingers go round it (k: how far, 0 to 1). After the arm is posed
##   PenHand.lies(rig)           where the pen is in them then (world): y runs up it, from its point
##
## Ways a joint points are in his hand's own frame: along the fingers, out of
## the palm, towards his first finger. (Found by a search for pads 22 mm apart
## that meet on the pen, with joints that bend as joints do.)

const WAYS := {
	"thumb": [Vector3(0.68, 0.73, 0.04), Vector3(0.65, 0.76, 0.01), Vector3(0.34, 0.88, 0.31)],
	"index": [Vector3(0.79, 0.61, 0.0), Vector3(-0.08, 1.0, 0.0), Vector3(-0.42, 0.91, 0.0)],
	"mid": [Vector3(0.62, 0.78, 0.02), Vector3(-0.22, 0.97, 0.03), Vector3(-0.50, 0.86, 0.05)],
	"ring": [Vector3(0.50, 0.86, 0.05), Vector3(-0.55, 0.83, 0.05), Vector3(-0.85, 0.50, 0.05)],
	"pinky": [Vector3(0.42, 0.90, 0.05), Vector3(-0.70, 0.70, 0.05), Vector3(-0.95, 0.25, 0.05)],
}
const BONES := {"thumb": ["0", "thumb"], "index": ["1", "index"], "mid": ["2", "middle"], "ring": ["3", "ring"], "pinky": ["4", "pinky"]}
const POINT := 0.034                       # from between his pads to the point of it
const WEB := Vector3(0.061, 0.002, 0.050)  # where the rest of it lies, from his wrist


## His fingers' bones: {"thumb": [three of them], ...}.
static func chains(rig: TrooperRig, s: String) -> Dictionary:
	var key := "fingers_" + s
	if rig.has_meta(key):
		return rig.get_meta(key)
	var sk := rig.skeleton()
	var out := {}
	for f in BONES:
		var chain := []
		for j in 3:
			var a: String = "_" + s + "_finger" + BONES[f][0] + ("" if j == 0 else str(j))
			var b: String = ("left" if s == "l" else "right") + "hand" + String(BONES[f][1]) + str(j + 1)
			for i in sk.get_bone_count():
				var n := sk.get_bone_name(i).to_lower()
				if n.ends_with(a) or n.ends_with(b):
					chain.append(i)
					break
		if chain.size() == 3:
			out[f] = chain
	rig.set_meta(key, out)
	return out


## Every joint turned so that each bone points a given way: bone -> its
## rotation. `h`: the frame those ways are in, in the skeleton's (none: his
## hand's own, _frame).
static func turns(rig: TrooperRig, s: String, ways: Dictionary, h: Variant = null) -> Dictionary:
	var sk := rig.skeleton()
	var all := chains(rig, s)
	var out := {}
	if all.size() < 5:
		return out
	# (from the open hand, whatever he holds at the moment)
	var was := {}
	for f in all:
		for i in all[f]:
			was[i] = sk.get_bone_pose_rotation(i)
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	var x: Basis = h if h is Basis else _frame(rig, s, all)
	for f in all:
		var chain: Array = all[f]
		for j in 3:
			var i: int = chain[j]
			var g := rig._bone_global(i).basis.orthonormalized()
			var kid: Vector3 = (rig._bone_global(chain[j + 1]).origin - rig._bone_global(i).origin).normalized() if j < 2 else g.x
			var q := Quaternion(kid, (x * (ways[f][j] as Vector3)).normalized())
			var pb := rig._bone_global(sk.get_bone_parent(i)).basis.orthonormalized()
			sk.set_bone_pose_rotation(i, (pb.inverse() * (Basis(q) * g)).get_rotation_quaternion())
			out[i] = sk.get_bone_pose_rotation(i)
	for i in was:
		sk.set_bone_pose_rotation(i, was[i])
	return out


## His fingers round a pen, once worked out.
static func _shape(rig: TrooperRig, s: String) -> Dictionary:
	var key := "pen_" + s
	if not rig.has_meta(key):
		rig.set_meta(key, {"chains": chains(rig, s), "turns": turns(rig, s, WAYS)})
	return rig.get_meta(key)


## His hand's own frame, in the skeleton's: along the fingers, out of the palm,
## towards his first finger.
static func _frame(rig: TrooperRig, s: String, all: Dictionary) -> Basis:
	var hand := rig._bone_global(rig._bone[s + "_hand"]).origin
	var k := (rig._bone_global(all.index[0]).origin - rig._bone_global(all.pinky[0]).origin).normalized()
	var f := rig._bone_global(all.mid[0]).origin - hand
	f = (f - k * f.dot(k)).normalized()
	var n := f.cross(k) * (-1.0 if s == "r" else 1.0)
	return Basis(f, n, k)


static func hold(rig: TrooperRig, k := 1.0, s := "r") -> void:
	if k <= 0.001 or not rig._bone.has(s + "_hand"):
		return
	var sk := rig.skeleton()
	var turns: Dictionary = _shape(rig, s).turns
	for i in turns:
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(turns[i], k))


## Where it lies in his fingers.
static func lies(rig: TrooperRig, s := "r") -> Transform3D:
	var shape := _shape(rig, s)
	if (shape.chains as Dictionary).size() < 5:
		return rig.global_transform
	var sk := rig.skeleton()
	var x := sk.global_transform
	var h := x.basis.orthonormalized() * _frame(rig, s, shape.chains)
	var pads := (rig.finger_tip(s) + thumb_tip(rig, s)) * 0.5
	var web := x * rig._bone_global(rig._bone[s + "_hand"]).origin + h * WEB
	var way := (web - pads).normalized()
	return along(pads - way * POINT, way)


## The middle of the end of his thumb.
static func thumb_tip(rig: TrooperRig, s := "r") -> Vector3:
	var shape := _shape(rig, s)
	if not shape.has("tip"):
		shape.tip = rig.tip_of(shape.chains.thumb[2])
	return rig.skeleton().global_transform * (rig._bone_global(shape.chains.thumb[2]) * (shape.tip as Vector3))


## Where that is when he holds it, seen from the middle of his palm: along his
## fingers, out of the palm, and across.
static func pads(rig: TrooperRig, s := "r") -> Vector3:
	var shape := _shape(rig, s)
	if not shape.has("pads"):
		var sk := rig.skeleton()
		var was := {}
		for i in shape.turns:
			was[i] = sk.get_bone_pose_rotation(i)
		hold(rig, 1.0, s)
		var h := sk.global_transform.basis.orthonormalized() * _frame(rig, s, shape.chains)
		shape.pads = h.inverse() * ((rig.finger_tip(s) + thumb_tip(rig, s)) * 0.5 - rig.palm_point(s))
		for i in was:
			sk.set_bone_pose_rotation(i, was[i])
	return shape.pads


## y along it.
static func along(tip: Vector3, way: Vector3) -> Transform3D:
	var y := way.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), tip)
