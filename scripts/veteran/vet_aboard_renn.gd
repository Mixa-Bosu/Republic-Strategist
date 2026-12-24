class_name VetAboardRenn
extends RefCounted
## General Renn in the brig's cell (story/veteran/brig.txt), until he gets a
## look of his own: an older man of the town's (VetFolk), all in charcoal, his
## coat shut to the chin by a high collar with a thin line of silver on it.
## Two bars on his chest, no hat, no badge of any side.

const CLOTH := ["23262b", "191b20", "121316", "2a2d33", "1a1b1e", "1d2026", "1b1d22", "24272d", "16171a"]


static func make(up: Node3D, at: Transform3D) -> TrooperRig:
	var r := VetFolk.kind(up, Vector3.ZERO, 0.0, "clerk")
	r.transform = at
	var body := r.skeleton().get_node("town_mesh") as MeshInstance3D
	var m := (body.get_surface_override_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	var p := PackedColorArray()
	for i in 12:
		p.append(Color(CLOTH[i % CLOTH.size()]))
	m.set_shader_parameter("pal", p)
	m.set_shader_parameter("dust", 0.05)
	m.set_shader_parameter("skin", (m.get_shader_parameter("skin") as Vector3) * 0.5)
	body.set_surface_override_material(0, m)
	# (the lamp is right over him: a face as pale as it is on the street would burn out)
	var face := (body.get_surface_override_material(1) as ShaderMaterial).duplicate() as ShaderMaterial
	face.set_shader_parameter("skin", (face.get_shader_parameter("skin") as Vector3) * 0.42)
	body.set_surface_override_material(1, face)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sk := r.skeleton()
	var wool := VetKit.worn(Color("1d2026"), 0.0, 0.92, 0.3, 0.0, 0.0)
	var silver := VetKit.worn(Color("9aa2ab"), 0.2, 0.35, 0.3, 0.8, 0.0)
	# the collar, stood up round his neck
	var b := sk.find_bone("ValveBiped.Bip01_Head1")
	var n := sk.get_bone_parent(b)
	var neck := BoneAttachment3D.new()
	sk.add_child(neck)
	neck.bone_name = sk.get_bone_name(n)
	var base := r.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(n).origin
	var collar := Node3D.new()
	neck.add_child(collar)
	collar.global_transform = r.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.16), base + Vector3(0, 0.0, 0.012))
	VetKit.lathe(collar, [[0.082, -0.035], [0.076, 0.0], [0.072, 0.050], [0.066, 0.050], [0.066, -0.03]], wool, Vector3.ZERO, 28)
	VetKit.lathe(collar, [[0.0745, 0.040], [0.0752, 0.043], [0.0735, 0.047]], silver, Vector3.ZERO, 28)
	return r



## A clip a clone has used already is read in for as many bones as he has, and
## the town's people have more: those stay as they are.
static func spare_bones(r: TrooperRig) -> void:
	var n := r.skeleton().get_bone_count()
	for c: Dictionary in PoseFlow._read.values():
		if (c.turns as Array).size() < n:
			(c.turns as Array).resize(n)
