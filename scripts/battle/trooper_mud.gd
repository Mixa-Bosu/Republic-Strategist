class_name TrooperMud
extends RefCounted
## Mud on whoever fights in it (Mimban): thick on the boots, up over the knees of
## a man who kneels, spatters higher up, and more of it as the fight goes on.
## A second pass over his own paint, so nothing else about him changes.
const SHADER := "res://scripts/battle/trooper_mud.gdshader"
const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"     # (VetKit.GRIME)
const CLEAN := ["hair", "beard", "new_head", "visor", "eye", "glass"]   # (not "head": b1_head)
const VB := "ValveBiped.Bip01_"
static var everyone := Vector4.ZERO      # what a man has on him as he arrives; the place sets it AND clears it
static var here := false                 # is this a muddy place?
static var _mat: ShaderMaterial

static func paint() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER)
		_mat.set_shader_parameter("grime", load(GRIME))
		_mat.render_priority = -110      # under SightView's shade (-100)
	return _mat

## The same mesh, and every point knows where it is on him at rest. Once a mesh, for all men.
static func at_rest(src: ArrayMesh, to_rig: Transform3D) -> ArrayMesh:
	if src.has_meta("is_rest") or src.get_blend_shape_count() > 0:
		return src
	if src.has_meta("rest"):
		return src.get_meta("rest")
	var im := ImporterMesh.from_mesh(src)      # (the only way to its LODs)
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := im.get_surface_arrays(s)
		a[Mesh.ARRAY_CUSTOM0] = (to_rig * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)).to_byte_array().to_float32_array()
		var lods := {}
		for l in im.get_surface_lod_count(s):
			lods[im.get_surface_lod_size(s, l)] = im.get_surface_lod_indices(s, l)
		var eight := src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), a, [], lods,
			eight | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	out.custom_aabb = src.custom_aabb
	out.set_meta("is_rest", true)
	src.set_meta("rest", out)
	return out

## Safe to call again (new holsters, helmet back on).
static func wear(rig: Node3D, level := everyone, wet := 1.0) -> void:
	var sk: Skeleton3D = rig._sk
	if sk == null or rig._model == null:
		return
	var to := Transform3D.IDENTITY
	if rig is TrooperRig:
		to = rig._to_model
	else:
		var n: Node = sk
		while n != rig:
			if n is Node3D:
				to = (n as Node3D).transform * to
			n = n.get_parent()
	var j := Vector4(0.094, 0.489, 0.30, 0.0)
	var knee := sk.find_bone(VB + "L_Calf")
	var elbow := sk.find_bone(VB + "L_Forearm")
	if knee != -1 and elbow != -1:
		var k := to * sk.get_bone_global_rest(knee).origin
		j = Vector4(absf(k.x), k.y, absf((to * sk.get_bone_global_rest(elbow).origin).x) * 0.85, 0.0)
	var own: Vector2 = rig.get_meta("mud_own", Vector2(randf(), wet))
	rig.set_meta("mud_own", own)
	var on: Array = []
	for x in rig._model.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		var called := String(mi.name).to_lower()
		if not mi.visible or not mi.mesh is ArrayMesh or mi.material_override != null or mi.get_parent() is BoneAttachment3D \
				or CLEAN.any(func(c): return called.contains(c)):
			continue
		mi.mesh = at_rest(mi.mesh, to if mi.skin != null else Transform3D.IDENTITY)   # (a kama is in the rig's space already)
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var m := mi.get_active_material(i)
			if not m is BaseMaterial3D or (src != null and "visor" in src.resource_name.to_lower()):
				continue
			if mi.get_surface_override_material(i) == null:      # tactical, commando, droideka: everybody's
				m = m.duplicate()
				mi.set_surface_override_material(i, m)
			if m.next_pass == null:
				m.next_pass = paint()
		mi.set_instance_shader_parameter("joint", j)
		mi.set_instance_shader_parameter("own", own)
		on.append(mi)
	rig.set_meta("mud_on", on)
	level_to(rig, rig.get_meta("mud", level))

static func level_to(rig: Node3D, v: Vector4) -> void:
	rig.set_meta("mud", v)
	for mi in rig.get_meta("mud_on", []):
		if is_instance_valid(mi):
			mi.set_instance_shader_parameter("mud", v)

static func add(rig: Node3D, more: Vector4) -> void:
	if rig.has_meta("mud"):
		var m: Vector4 = rig.get_meta("mud")
		level_to(rig, m + more * (Vector4.ONE - m))      # (it never quite fills up)


static var _splash: ShaderMaterial

## ... and on the things that stand about on the field.
static func splash(thing: Node3D, ground: float) -> void:
	if _splash == null:
		_splash = ShaderMaterial.new()
		_splash.shader = load("res://scripts/battle/prop_mud.gdshader")
		_splash.set_shader_parameter("grime", load(GRIME))
		_splash.render_priority = -110
	for mi: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		if mi.material_overlay == null and not mi.material_override is ShaderMaterial:
			mi.material_overlay = _splash
			mi.set_instance_shader_parameter("foot", ground)
