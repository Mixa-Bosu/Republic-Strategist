extends SceneTree
## Puts Casper's RPS-6 (assets/models/rps6.glb) on a clone's back the way he
## approved it on Whisk of the 50th (Dec 19: "straight and along the side of
## the trooper ... touching the back, and not floating"): upright on the right
## half, tied to the chest bone. Saves assets/models/rps6_back.scn, which
## Bodygroups.add_parts hangs on the skeleton. Its paint is "50_rps6.jpg" (and
## the 77th's "77_rps6.jpg": Pte. Bell, Dec 23); any other regiment's is
## "unassigned_rps6.jpg", or its own "<reg>_rps6.jpg" if it has one.
##   godot --headless --path . -s tools/bake_rps6.gd

const BONE := "ValveBiped.Bip01_Spine2"
## From the launcher's own space to the skeleton's, standing at rest.
const AT := Transform3D(Vector3(0, 0.009902681, -0.0013917299), Vector3(0.01, 0, 0),
	Vector3(0, -0.0013917299, -0.009902681), Vector3(-0.001188045, 0.0012530145, 0.009357314))


func _init() -> void:
	var clone: Node = load("res://assets/models/clone_unassigned_officer.fbx").instantiate()
	var sk: Skeleton3D = clone.find_children("*", "Skeleton3D", true, false)[0]
	var from: Node = load("res://assets/models/rps6.glb").instantiate()
	var root := Node3D.new()
	root.name = "rps6_back"
	var skin := Skin.new()
	skin.add_named_bind(BONE, sk.get_bone_global_rest(sk.find_bone(BONE)).affine_inverse())
	var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
	plain.resource_name = "rps6"
	for src: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		var to := AT * _in_scene(src)
		var mesh := ArrayMesh.new()
		for i in src.mesh.get_surface_count():
			var a: Array = src.mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bones := PackedInt32Array()
			var weights := PackedFloat32Array()
			for j in v.size():
				v[j] = to * v[j]
				n[j] = (to.basis * n[j]).normalized()
				bones.append_array([0, 0, 0, 0])
				weights.append_array([1.0, 0.0, 0.0, 0.0])
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_TANGENT] = null
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			mesh.surface_set_material(i, plain)
		var out := MeshInstance3D.new()
		out.name = "rps6_launcher"
		out.mesh = mesh
		out.skin = skin
		root.add_child(out)
		out.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	print(ResourceSaver.save(scene, "res://assets/models/rps6_back.scn", ResourceSaver.FLAG_COMPRESS))
	quit()


func _in_scene(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
