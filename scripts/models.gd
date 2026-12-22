class_name Models
extends RefCounted
## Loads your 3D models (assets/models/) and gets them ready to use:
## scaled, textured, arms down. Used by the holotable room and battles.

const TROOPER_MODELS := ["res://assets/models/clone_trooper.glb", "res://assets/models/clone_trooper.fbx"]
const OFFICER_MODELS := ["res://assets/models/clone_officer.glb", "res://assets/models/clone_officer.fbx"]
const MEDIC_MODELS := ["res://assets/models/clone_medic.glb", "res://assets/models/clone_medic.fbx"]
const ARC_MODELS := ["res://assets/models/clone_arc.glb", "res://assets/models/clone_arc.fbx"]
const PILOT_MODELS := ["res://assets/models/clone_pilot.glb", "res://assets/models/clone_pilot.fbx"]
const UNASSIGNED_MODELS := ["res://assets/models/clone_unassigned.glb", "res://assets/models/clone_unassigned.fbx"]   # plain trooper, no legion (Casper)
## Casper's one-file trooper with every attachment as its own mesh: bodygroups
## are shown and hidden in code (see Bodygroups).
const UNASSIGNED_ALL := ["res://assets/models/clone_unassigned_all.glb", "res://assets/models/clone_unassigned_all.fbx"]
const ARF_MODELS := ["res://assets/models/clone_arf.glb", "res://assets/models/clone_arf.fbx"]   # 327th ARF trooper (AussiWozzi)
const SCIENTIST_MODELS := ["res://assets/models/scientist.glb"]   # the man we escort (honky / smartinius), on the clones' skeleton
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
static func make_trooper(height: float, officer := false, medic := false, variant := "") -> Node3D:
	var scene := find_scene(OFFICER_MODELS) if officer else find_scene(MEDIC_MODELS) if medic else trooper_scene()
	if variant == "arc":
		scene = find_scene(ARC_MODELS)
	elif variant == "pilot":
		scene = find_scene(PILOT_MODELS)
	elif variant == "arf":
		scene = find_scene(ARF_MODELS)
	elif variant == "scientist":
		scene = find_scene(SCIENTIST_MODELS)
	elif variant.begins_with("unassigned"):
		scene = find_scene(UNASSIGNED_MODELS)
		if variant.contains(":"):
			# The unassigned regiment (Casper, Dec 18): one file per kit.
			var kit := String(Bodygroups.decode(variant.get_slice(":", 1)).armour)
			var all := find_scene([Bodygroups.file_of(kit)] + UNASSIGNED_ALL)
			if all:
				scene = all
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
	if variant.begins_with("unassigned:"):
		var b := Bodygroups.decode(variant.get_slice(":", 1))
		Bodygroups.add_parts(model, b)
		fix_materials(model, Bodygroups.tex_prefixes(b))
		Bodygroups.apply(model, b)
	else:
		fix_materials(model, "unassigned_" if variant.begins_with("unassigned") else "")
	if medic:
		_medic_markings(model)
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
## prefix: look for "<prefix><material>.jpg" first (the unassigned trooper's
## plain textures), then "<material>.jpg".
## Materials with no texture of their own borrow another sheet. Casper: the
## right eye uses the clone face, the ammo pouch the regular attachments sheet
## (v0.28; it gives the dark ARF chest pouch).
const MAT_ALIAS := {"right_eye": "face_clone", "ammopouch": "clone_attachments"}
## Per mesh, ahead of MAT_ALIAS: Bly's bandolier shares the pouch material, but
## the attachments sheet turns it into black and white patches, so it keeps the
## plain kilt cloth until the real ammopouch sheet turns up.
const MESH_MAT_ALIAS := {"bly_strap": {"ammopouch": "arfkilt"}}


## prefix: a texture prefix ("unassigned_") or a list of them, most specific first.
static func fix_materials(n: Node, prefix: Variant = "") -> void:
	var prefixes: Array = prefix if prefix is Array else ([prefix] if String(prefix) != "" else [])
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if m is BaseMaterial3D and m.albedo_texture == null:
				var mname: String = m.resource_name.to_lower()
				# A texture named after the material (e.g. body.jpg) wins.
				var tex: Texture2D = null
				var alias: String = MAT_ALIAS.get(mname, "")
				for mesh_key in MESH_MAT_ALIAS:
					if String(n.name).to_lower().begins_with(mesh_key) and MESH_MAT_ALIAS[mesh_key].has(mname):
						alias = MESH_MAT_ALIAS[mesh_key][mname]
				for want in [mname, alias]:
					if want == "":
						continue
					for p in prefixes:
						if tex == null:
							tex = model_texture(String(p) + want)
					if tex == null:
						tex = model_texture(want)
				if tex:
					var tm := mat(Color.WHITE, 0.0, 0.6)
					tm.albedo_texture = tex
					n.set_surface_override_material(i, tm)
					continue
				var col := Color("e6e6e2")
				var rough := 0.6
				# Helmetless clone without his face textures yet: flat skin and hair.
				if "face" in mname or "skin" in mname:
					col = Color("a8775a")
				elif "hair" in mname:
					col = Color("1e1713")
				elif "eye" in mname:
					col = Color("231a14")
				elif "visor" in mname:
					col = Color("0d0f14")
					rough = 0.2
				elif "body" in mname:
					col = Color("2b2b2b")
				n.set_surface_override_material(i, mat(col, 0.0, rough))
	for c in n.get_children():
		fix_materials(c, prefixes)


## The medic shares the 327th textures, except his attachments sheet has the red crosses.
static func _medic_markings(n: Node) -> void:
	var tex := model_texture("clone_medic_attachments")
	if tex == null:
		return
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(i)
			if m == null:
				m = mi.mesh.surface_get_material(i)
			var mname := m.resource_name.to_lower() if m else ""
			var cur: Texture2D = m.albedo_texture if m is BaseMaterial3D else null
			var cur_path := cur.resource_path.get_file() if cur else ""
			if "attachments" in mname or "clone_attachments" in cur_path:
				var tm := mat(Color.WHITE, 0.0, 0.6)
				tm.albedo_texture = tex
				mi.set_surface_override_material(i, tm)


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
static func play_loop(model: Node, speed: float = 1.0) -> void:
	for ap in model.find_children("*", "AnimationPlayer", true, false):
		var list: PackedStringArray = ap.get_animation_list()
		if list.is_empty():
			continue
		var anim: Animation = ap.get_animation(list[0])
		anim.loop_mode = Animation.LOOP_LINEAR
		ap.speed_scale = speed
		ap.play(list[0])


## A Venator-class Star Destroyer built from simple shapes: the dagger hull
## with its raised spine, twin command towers at the back, red bow stripes
## and three big engines. Nose along +Z, length in metres. Stands in until a
## real model is dropped in as assets/models/venator.glb.
static func make_venator(length: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Venator"
	var L := length
	var W := L * 0.56
	var H := L * 0.11
	var hull_col := Color("b9bdc4")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0, 0, L * 0.5)
	var rl := Vector3(-W * 0.5, 0, -L * 0.5)
	var rr := Vector3(W * 0.5, 0, -L * 0.5)
	var top := Vector3(0, H, -L * 0.42)
	var spine := Vector3(0, H * 0.75, L * 0.05)
	var bottom := Vector3(0, -H * 0.7, -L * 0.45)
	var tris := [
		[nose, spine, rl], [nose, rr, spine],         # bow deck
		[spine, top, rl], [spine, rr, top],           # rear deck
		[rl, top, Vector3(-W * 0.5, H * 0.35, -L * 0.5)], [rr, Vector3(W * 0.5, H * 0.35, -L * 0.5), top],
		[Vector3(-W * 0.5, H * 0.35, -L * 0.5), top, Vector3(0, H, -L * 0.5)],
		[top, Vector3(W * 0.5, H * 0.35, -L * 0.5), Vector3(0, H, -L * 0.5)],
		[nose, rl, bottom], [nose, bottom, rr],       # belly
		[rl, Vector3(-W * 0.5, H * 0.35, -L * 0.5), Vector3(0, H, -L * 0.5)],   # stern plate
		[rl, Vector3(0, H, -L * 0.5), bottom], [bottom, Vector3(0, H, -L * 0.5), rr],
		[rr, Vector3(0, H, -L * 0.5), Vector3(W * 0.5, H * 0.35, -L * 0.5)],
	]
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var n := (c - a).cross(b - a).normalized()
		for v in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(v)
	var hull := MeshInstance3D.new()
	hull.mesh = st.commit()
	var hm := mat(hull_col, 0.35, 0.55)
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = hm
	root.add_child(hull)
	# Red stripes down both sides of the bow.
	for side in [-1.0, 1.0]:
		var a: Vector3 = nose
		var b: Vector3 = Vector3(side * W * 0.5, 0, -L * 0.5)
		for k in 2:
			var s0 := a.lerp(b, 0.06 + k * 0.08)
			var s1 := a.lerp(b, 0.12 + k * 0.08)
			var stripe := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(L * 0.006, L * 0.004, s0.distance_to(s1))
			stripe.mesh = bx
			stripe.material_override = mat(Color("b3262b"), 0.2, 0.6)
			stripe.position = (s0 + s1) * 0.5 + Vector3(0, H * 0.1, 0)
			root.add_child(stripe)
			stripe.look_at_from_position(stripe.position, s1 + Vector3(0, H * 0.1, 0), Vector3.UP)
	# Twin command towers with wide flat bridges.
	for side in [-1.0, 1.0]:
		var tower := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(L * 0.035, H * 1.3, L * 0.07)
		tower.mesh = tb
		tower.material_override = mat(hull_col.darkened(0.1), 0.35, 0.55)
		tower.position = Vector3(side * L * 0.05, H * 1.4, -L * 0.36)
		root.add_child(tower)
		var bridge := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(L * 0.09, H * 0.28, L * 0.045)
		bridge.mesh = bb
		bridge.material_override = mat(hull_col, 0.35, 0.5)
		bridge.position = tower.position + Vector3(0, H * 0.75, -L * 0.005)
		root.add_child(bridge)
	# Three main engines glowing blue at the stern.
	for k in 3:
		var eng := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		var r := L * (0.045 if k == 1 else 0.035)
		cy.top_radius = r
		cy.bottom_radius = r
		cy.height = L * 0.06
		eng.mesh = cy
		eng.material_override = mat(Color("5d6168"), 0.5, 0.5)
		eng.rotation_degrees.x = 90
		eng.position = Vector3((k - 1) * L * 0.09, H * 0.35, -L * 0.52)
		root.add_child(eng)
		var fire := MeshInstance3D.new()
		var fc := CylinderMesh.new()
		fc.top_radius = r * 0.8
		fc.bottom_radius = r * 0.8
		fc.height = L * 0.005
		fire.mesh = fc
		fire.material_override = glow(Color(0.5, 0.8, 1.0), 1.0)
		fire.rotation_degrees.x = 90
		fire.position = eng.position + Vector3(0, 0, -L * 0.031)
		root.add_child(fire)
	return root
