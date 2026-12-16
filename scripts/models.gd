class_name Models
extends RefCounted
## Loads your 3D models (assets/models/) and gets them ready to use:
## scaled, textured, arms down. Used by the holotable room and battles.

const TROOPER_MODELS := ["res://assets/models/clone_trooper.glb", "res://assets/models/clone_trooper.fbx"]
const OFFICER_MODELS := ["res://assets/models/clone_officer.glb", "res://assets/models/clone_officer.fbx"]
const TROOPER_TURN := 0.0     # degrees to spin your trooper model if it faces the wrong way

static var _trooper_cache: PackedScene
static var _trooper_checked := false


static func trooper_scene() -> PackedScene:
	if not _trooper_checked:
		_trooper_checked = true
		_trooper_cache = find_scene(TROOPER_MODELS)
	return _trooper_cache


static func find_scene(paths: Array) -> PackedScene:
	for path in paths:
		if ResourceLoader.exists(path):
			var scene = load(path)
			if scene is PackedScene:
				return scene
	return null


static func load_model(paths: Array) -> Node3D:
	var scene := find_scene(paths)
	return scene.instantiate() if scene else null


## Your trooper model scaled to a height, feet on y = 0, facing +Z.
## Returns null when there's no model file.
## officer = the 327th officer model (kama, pauldron) used for Commander Rook.
static func make_trooper(height: float, officer := false) -> Node3D:
	var scene := find_scene(OFFICER_MODELS) if officer else trooper_scene()
	if scene == null:
		return null
	var model: Node3D = scene.instantiate()
	var holder := Node3D.new()
	holder.add_child(model)
	var box := bounds(model, Transform3D.IDENTITY)
	if box.size.y > 0.001:
		var k := height / box.size.y
		model.scale = Vector3.ONE * k
		model.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	model.rotation_degrees.y = TROOPER_TURN
	fix_materials(model)
	# Bone poses only stick once the skeleton is in the scene.
	model.ready.connect(relax_arms.bind(model), CONNECT_ONE_SHOT)
	return holder


## Models often come in a T- or A-pose. Swing the upper arms down to the sides.
static func relax_arms(model: Node) -> void:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	# Skeleton space -> model space, to know which way is up and out.
	var to_model := Transform3D.IDENTITY
	var n: Node = sk
	while n != model and n is Node3D:
		to_model = n.transform * to_model
		n = n.get_parent()
	var up := (to_model.basis.inverse() * Vector3.UP).normalized()
	var out_axis := (to_model.basis.inverse() * Vector3.RIGHT).normalized()
	# Upper arm first, then forearm, so the whole arm ends up hanging straight.
	for pair in [["upperarm", "forearm"], ["forearm", "hand"]]:
		for i in sk.get_bone_count():
			if not pair[0] in sk.get_bone_name(i).to_lower():
				continue
			var child := -1
			for j in sk.get_bone_children(i):
				if pair[1] in sk.get_bone_name(j).to_lower():
					child = j
			if child == -1:
				continue
			var from := sk.get_bone_global_pose(i)
			var arm := sk.get_bone_global_pose(child).origin - from.origin
			var mx := (to_model * from.origin).x
			var side := signf(mx) if absf(mx) > 0.0001 else 1.0
			# Mostly straight down, slightly out from the body.
			var want := -up + out_axis * side * 0.15
			var q := Quaternion(arm.normalized(), want.normalized())
			var new_global := Basis(q) * from.basis
			var parent := sk.get_bone_parent(i)
			var parent_basis := sk.get_bone_global_pose(parent).basis if parent != -1 else Basis.IDENTITY
			sk.set_bone_pose_rotation(i, (parent_basis.inverse() * new_global).get_rotation_quaternion())


## Combined bounds of every mesh under a node, in the node's parent space.
static func bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is Node3D:
		xf = xf * n.transform
	if n is MeshInstance3D and n.mesh:
		out = xf * n.mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := bounds(c, xf)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


## If the model's textures weren't found, give it clean armour colours instead of grey.
static func fix_materials(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D and m.albedo_texture == null:
				var mname: String = m.resource_name.to_lower()
				# A texture named after the material (e.g. body.jpg) wins.
				var tex := model_texture(mname)
				if tex:
					var tm := mat(Color.WHITE, 0.0, 0.6)
					tm.albedo_texture = tex
					n.set_surface_override_material(i, tm)
					continue
				var col := Color("e6e6e2")
				var rough := 0.6
				if "visor" in mname:
					col = Color("0d0f14")
					rough = 0.2
				elif "body" in mname:
					col = Color("2b2b2b")
				n.set_surface_override_material(i, mat(col, 0.0, rough))
	for c in n.get_children():
		fix_materials(c)


static func model_texture(mat_name: String) -> Texture2D:
	for ext in [".jpg", ".png"]:
		var path: String = "res://assets/models/" + mat_name + ext
		if ResourceLoader.exists(path):
			return load(path)
	return null


## Small see-through hologram of a trooper for the map.


static func mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


static func glow(col: Color, alpha: float, vertex_colors: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col, alpha)
	m.vertex_color_use_as_albedo = vertex_colors
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 1.0 or vertex_colors:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	return m


## Start a model's own animation (spinning clouds, orbiting moons...) on loop.
static func play_loop(model: Node) -> void:
	for ap in model.find_children("*", "AnimationPlayer", true, false):
		var list: PackedStringArray = ap.get_animation_list()
		if list.is_empty():
			continue
		var anim: Animation = ap.get_animation(list[0])
		anim.loop_mode = Animation.LOOP_LINEAR
		ap.play(list[0])
