class_name RadioRig
extends DroidRig
## A B1 with a long-range radio on its back (DroidRadio): the same droid, clips
## and paint. While it calls it is down on a knee with the handset at its head
## and its blaster in the other hand; the lead runs back to the set.

const PACK := Vector3(0, 1.17, -0.035)         # the bottom of the set at rest, against its back
const EAR := Vector3(0.02, -0.055, -0.066)     # the handset, from its head bone (up, back, right)
const LEADS := 9

var pack: RadioPack
var calling := false
var _call := 0.0               # 0 to 1: how far the handset is at its head
var _holder: BoneAttachment3D
var _set: Node3D               # the handset
var _lead: Array[MeshInstance3D] = []
var _head := -1


func _build_rigged(droid_kind: String, commander: bool, variant: String) -> bool:
	if not super(droid_kind, commander, variant):
		return false
	var to_rig := Transform3D.IDENTITY
	var n: Node = _sk
	while n != self:
		to_rig = (n as Node3D).transform * to_rig
		n = n.get_parent()
	var bone := _sk.find_bone("ValveBiped.Bip01_Spine2")
	_head = _sk.find_bone("ValveBiped.Bip01_Head1")
	_holder = BoneAttachment3D.new()
	_holder.bone_name = "ValveBiped.Bip01_Spine2"
	_sk.add_child(_holder)
	pack = RadioPack.new()
	_holder.add_child(pack)
	pack.transform = (to_rig * _sk.get_bone_global_rest(bone)).affine_inverse() * Transform3D(Basis.IDENTITY, PACK)
	_set = Node3D.new()
	add_child(_set)
	var dark := Models.mat(Color("2b2a27"), 0.3, 0.5)
	RadioPack._add(_set, RadioPack._part("grip", func(): return RadioPack.block(Vector3(0.026, 0.15, 0.03), 0.006)), dark, Vector3.ZERO)
	for y in [-0.068, 0.068]:
		RadioPack._add(_set, RadioPack._part("cup", func(): return RadioPack.tube(0.026, 0.03, 12)), dark, Vector3(-0.018, y, 0), Vector3(0, 0, 90))
	for i in LEADS:
		_lead.append(RadioPack._add(self, RadioPack._part("lead", func(): return RadioPack.tube(0.0055, 1.0, 5)), dark, Vector3.ZERO))
	return true


## Down on a knee with the handset (or up again).
func call_up(yes: bool) -> void:
	calling = yes
	pack.on = yes


## The call is broken off: it is hit, stunned, or its comms are gone.
func call_cut(for_good := false) -> void:
	calling = false
	pack.cut(for_good)


func _process(delta: float) -> void:
	super(delta)
	_call = move_toward(_call, 1.0 if calling and not _dying else 0.0, delta * 2.6)


func hold_weapon(layer: BodyLayer, w: float, aim: Vector3) -> void:
	super(layer, w, aim)
	if _dying or _hand_l == -1:
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	var pack_at := global_transform.affine_inverse() * pack.global_transform if pack.is_inside_tree() else Transform3D(Basis.IDENTITY, PACK)
	pack_at.basis = pack_at.basis.orthonormalized()
	var hook := pack_at * Transform3D(Basis.from_euler(Vector3(0, PI, 0)), RadioPack.HOOK)
	if _call < 0.002:
		_set.transform = hook
		_run_lead(pack_at)
		return
	var c := _call * _call * (3.0 - 2.0 * _call)
	var head := to_rig * _sk.get_bone_global_pose(_head)
	var hb := head.basis.orthonormalized()
	# A head's x runs up through it, its y out of the back and its z to its
	# right. One end of the handset is by its ear, the other by its mouth.
	var up := (hb.x * 0.93 + hb.y * 0.36).normalized()
	var out := (-hb.z - up * up.dot(-hb.z)).normalized()
	var ear := Transform3D(Basis(out, up, out.cross(up)).orthonormalized(), head.origin + hb * EAR)
	_set.transform = hook.interpolate_with(ear, clampf(c * 1.5 - 0.5, 0.0, 1.0) if calling else c)
	# Its left hand lets go of the blaster and closes round the handset.
	var from := (to_rig * _sk.get_bone_global_pose(_hand_l)).origin
	var way := Basis(ear.basis.z * 0.55 + up * 0.8 - out * 0.1, out, Vector3.ZERO)
	var goal := from.lerp(ear.origin + out * 0.012, c)
	_grasp(to_rig, _arm_l, _hand_l, goal, way, "L", [[60.0, 130.0, 200.0], [60.0, 130.0, 200.0]])
	_run_lead(pack_at)


## The lead from the set to the handset hangs between them.
func _run_lead(pack_at: Transform3D) -> void:
	var a := pack_at * RadioPack.LEAD
	var b := _set.transform * Vector3(0, -0.08, 0)
	var sag := maxf(0.05, 0.62 - a.distance_to(b)) * 0.5
	var last := a
	for i in LEADS:
		var k := float(i + 1) / LEADS
		var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * sag, 0)
		var d := p - last
		var y := d.normalized() if d.length() > 0.001 else Vector3.UP
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		_lead[i].transform = Transform3D(Basis(x, y * maxf(0.001, d.length() * 1.04), x.cross(y)), (last + p) * 0.5)
		last = p


## It goes down in one piece: the handset hangs on the pack again, the pack stays on it.
func hangs_up() -> void:
	if pack == null or not pack.is_inside_tree():
		return
	pack.cut(true)
	var at := global_transform.affine_inverse() * pack.global_transform
	at.basis = at.basis.orthonormalized()
	_set.transform = at * Transform3D(Basis.from_euler(Vector3(0, PI, 0)), RadioPack.HOOK)
	_run_lead(at)
	for n: Node3D in [_set] + _lead:
		n.reparent(_holder, true)


## It is shot to pieces: the set stays on what is left of its body.
func leave_pack(on_to: Node3D) -> void:
	if on_to == null or pack == null or not pack.is_inside_tree():
		return
	var at := pack.global_transform.orthonormalized()
	pack.get_parent().remove_child(pack)
	on_to.add_child(pack)
	pack.global_transform = at
	pack.cut(true)
