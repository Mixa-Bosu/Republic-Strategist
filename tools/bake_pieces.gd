extends SceneTree
## Makes the pieces any clone can put on (Bodygroups.add_parts) out of their
## sources: assets/models/bandolier.scn (our own model, the standard one for
## every regiment: Casper, Dec 23), bandolier_pauldron.scn (the same one lying
## over an officer's pauldron, on the same sheet), bandolier_cross.scn and
## bandolier_both.scn (over the chest strap, and over that and a pauldron),
## cross_strap.scn (the strap across the chest, our own too) and the same over
## a pauldron, over the comm box's canister, and over both, comm_box.scn, shoulder_clip.scn and one_aerial.scn. The sources
## (NAME.json: points, normals, UVs, weights by bone name) are in the project's
## shared folder, strategist/bodygroups/json/.
## The radio backpack and its tubes: radio_pack.scn and radio_hoses.scn, from
## strategist/radio_pack/json/, by name. The same pack over the strap across the
## chest, over the bandolier, over both, and over both and a pauldron:
## radio_pack_cross.scn, _sling.scn, _straps.scn and _pauldron.scn, same place.
## The pack over a poncho and over an ARC's
## chest plate (radio_pack_over.scn, radio_pack_arc.scn) and the poncho's scarf
## (poncho_scarf.scn, poncho_scarf_bare.scn): strategist/chem_regiment/, by name.
## The paint is each regiment's "<reg>_<piece>.jpg".
##   godot --headless --path . -s tools/bake_pieces.gd -- FOLDER [NAME ...]

const PIECES := ["bandolier", "bandolier_pauldron", "bandolier_cross", "bandolier_both", "cross_strap", "cross_strap_pauldron",
	"cross_strap_comm", "cross_strap_comm_pauldron",
	"comm_box", "shoulder_clip", "one_aerial"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var names := Array(args).slice(1) if args.size() > 1 else PIECES
	# All these files share one skeleton: the bones' rest comes from the armour.
	var man: Node = load("res://assets/models/clone_unassigned_officer.fbx").instantiate()
	var armour: MeshInstance3D = man.find_children("clone_armor*", "MeshInstance3D", true, false)[0]
	var bones: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
	var rest := {}
	for k in armour.skin.get_bind_count():
		var bone := String(armour.skin.get_bind_name(k))
		rest[bone if bone != "" else bones.get_bone_name(armour.skin.get_bind_bone(k))] = armour.skin.get_bind_pose(k)
	for n in names:
		_bake(String(args[0]).path_join(n + ".json"), String(n), rest)
	quit()


func _bake(from: String, piece: String, rest: Dictionary) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
	var skin := Skin.new()
	var at := {}
	for w: Dictionary in d.w:
		for bone in w:
			if not at.has(bone):
				at[bone] = skin.get_bind_count()
				skin.add_named_bind(bone, rest[bone])
	var mesh := ArrayMesh.new()
	var mats: Array = d.get("mat", [])   # (a material per triangle; left out: all the piece's own)
	var kinds := [String(d.get("paint", piece))]   # whose sheet it wears
	for m in mats:
		if not m in kinds:
			kinds.append(m)
	for kind in kinds:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in d.idx.size() / 3:
			if not mats.is_empty() and mats[t] != kind:
				continue
			for k in [0, 2, 1]:
				var i := int(d.idx[t * 3 + k])
				var bone_ids := PackedInt32Array([0, 0, 0, 0])
				var shares := PackedFloat32Array([0, 0, 0, 0])
				var names: Array = d.w[i].keys()
				for j in mini(4, names.size()):
					bone_ids[j] = at[names[j]]
					shares[j] = float(d.w[i][names[j]])
				st.set_normal(Vector3(d.n[i][0], d.n[i][1], d.n[i][2]))
				st.set_uv(Vector2(d.uv[i][0], d.uv[i][1]))
				st.set_bones(bone_ids)
				st.set_weights(shares)
				st.add_vertex(Vector3(d.v[i][0], d.v[i][1], d.v[i][2]))
		st.index()
		var plain := StandardMaterial3D.new()   # only its name counts: Models.fix_materials finds the paint by it
		plain.resource_name = kind
		st.set_material(plain)
		st.commit(mesh)
	var out := MeshInstance3D.new()
	out.name = String(d.get("name", kinds[0]))   # ("name": two pieces on one sheet, the radio backpack and its tubes)
	out.mesh = mesh
	out.skin = skin
	var scene := PackedScene.new()
	scene.pack(out)
	print(piece, " ", kinds, " ", ResourceSaver.save(scene, "res://assets/models/%s.scn" % piece, ResourceSaver.FLAG_COMPRESS))
