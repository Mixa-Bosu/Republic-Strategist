extends SceneTree
## Takes the chest straps out of the BARC trooper's file, mesh and skin, into
## assets/models/chest_straps.scn, so an officer on any unassigned model can
## wear them (Bodygroups.add_parts; Casper, Dec 19: the buckle across the
## chest "shouldnt be textured on, its a bodygroup"). All the unassigned files
## share one skeleton. The paint is each regiment's "<reg>_clone_attachments_b.jpg".
##   godot --headless --path . -s tools/bake_chest_straps.gd

func _init() -> void:
	var from: Node = load("res://assets/models/clone_unassigned_barc.fbx").instantiate()
	var root := Node3D.new()
	root.name = "chest_straps"
	for src: MeshInstance3D in from.find_children("chest_*", "MeshInstance3D", true, false):
		var out := MeshInstance3D.new()
		out.name = src.name
		out.mesh = src.mesh.duplicate()
		out.skin = src.skin.duplicate()
		for i in out.mesh.get_surface_count():
			var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
			plain.resource_name = src.mesh.surface_get_material(i).resource_name
			out.mesh.surface_set_material(i, plain)
		root.add_child(out)
		out.owner = root
		print(out.name)
	var scene := PackedScene.new()
	scene.pack(root)
	print(ResourceSaver.save(scene, "res://assets/models/chest_straps.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
