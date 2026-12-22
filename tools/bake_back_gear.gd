extends SceneTree
## Takes the comm box with the aerial (Commander Gree's back gear) out of the
## 5th Fleet trooper's file, mesh and skin, into assets/models/back_gear.scn,
## so a trooper on the unassigned model can wear it (Bodygroups.add_parts).
## The paint is ours: assets/models/77_gree_bodygroups.jpg.
##   godot --headless --path . -s tools/bake_back_gear.gd

func _init() -> void:
	var from: Node = load("res://assets/models/clone_5_trooper.fbx").instantiate()
	var src: MeshInstance3D = from.find_children("gree_back_gear*", "MeshInstance3D", true, false)[0]
	var out := MeshInstance3D.new()
	out.name = "gree_back_gear_smd"
	out.mesh = src.mesh.duplicate()
	out.skin = src.skin.duplicate()
	for i in out.mesh.get_surface_count():
		var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
		plain.resource_name = src.mesh.surface_get_material(i).resource_name
		out.mesh.surface_set_material(i, plain)
		print(i, " ", plain.resource_name)
	var scene := PackedScene.new()
	scene.pack(out)
	print(ResourceSaver.save(scene, "res://assets/models/back_gear.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
