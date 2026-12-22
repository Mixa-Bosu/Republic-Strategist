class_name EnvProps
extends RefCounted
## Casper's environment packs (v0.33) for the ground battles:
## - photo-scanned rocks and plants from Poly Haven (Rob Tuytel, cleanup by
##   Rico Cilliers, CC0), cut down to a few thousand triangles in Blender
##   (tools/README in the project files has the steps);
## - Quaternius's Modular Sci-Fi MegaKit (CC0) for ship interiors and crates.
## A model file can hold several variants side by side at its origin: piece()
## hands back one of them, sitting on y = 0 and centred on x / z.

const DIR := "res://assets/env/"
const ROCKS := {
	"boulder_a": "rocks/boulder_a.glb",      # 1.4 m round boulder
	"boulder_b": "rocks/boulder_b.glb",      # 1.2 m long boulder (stood up: a pillar)
	"rock_c": "rocks/rock_c.glb",            # 3 m sea-worn rock
	"outcrop_a": "rocks/outcrop_a.glb",      # 10 m flat outcrops, 1-1.5 m high
	"outcrop_b": "rocks/outcrop_b.glb",
	"outcrop_c": "rocks/outcrop_c.glb",
	"scatter_a": "rocks/scatter_a.glb",      # a 4.6 m patch of small stones
	"field_a": "rocks/field_a.glb",          # big rocky ground patches (20-60 m)
	"field_b": "rocks/field_b.glb",
}
const PLANTS := {
	"fir_tree": "plants/fir_tree.glb",       # 2 fir trees, 14 m
	"shrub": "plants/shrub.glb",             # 2 bushes, 1-1.4 m
	"succulent": "plants/succulent.glb",     # 4 small succulents, 20-35 cm
	"pine_roots": "plants/pine_roots.glb",   # 2 root clumps
}
const KIT := "scifi_kit.glb"

## Casper's Sketchfab packs (v0.44), all CC BY 4.0 (credits in the README).
## Cut down in Blender to the pieces the battles use; tools/README in the
## project files has the steps.
const PROPS := {
	# "Star Wars - DF.9 Turret Battle of Hoth" by judpro: Turret (Base + Head,
	# barrel along +z, head pivot at the top of the column). 3 m tall.
	"turret": "props/turret_df9.glb",
	# "Sci Fi Science Lab" by Desant_Art: Terminal (1.4 m), Door (Frame,
	# LeafL, LeafR: 2.8 m wide, 3.1 m tall), Tank (the glowing specimen
	# tank, 9 m tall).
	"lab": "props/lab.glb",
	# "Star Wars Genesis - kitchen_assets_kit" by Leonard_Doye / Leoskateman:
	# tables, benches, stools, a chair and three cookers, real size.
	"kitchen": "props/kitchen.glb",
	# Our own comms mast (v0.79.5): Tower (53 m, dishes and a lattice top; its foot
	# sinks 2.4 m into the pad) and Pad (24 m landing ring).
	"pylon": "props/pylon.glb",
	# "Star Wars Outlaws Fort Sunfire (Ext) Assets" by honky: buildings,
	# sloped walls, barricades and fences. The pack came with no colours, so
	# it wears our own paint (grey panels and grime from its own normal map),
	# tinted for each world. Exported at the pack's own scale: x FORT_SCALE
	# in battle (a barricade is then about 1.2 m, a sloped wall 5.5 m).
	"fort": "props/sunfire.glb",
}
const FORT_SCALE := 1.5
const FORT_BUILDINGS := ["bunker", "gatehouse", "guardhouse", "blockhouse", "hut", "cabin", "tower", "pad", "pen", "gate"]
# Barricades for half cover (the slotted one twice: it's the chunkiest).
const FORT_BARRIERS := ["barrier_a", "barrier_b", "barrier_slot_s", "block_a", "barrier_cable", "barrier_slot_s"]
const KITCHEN := ["chair", "double_bench", "inner_bench", "outer_bench", "simple_bench", "stool", "strait_bench",
	"table_round_large", "table_round_small", "table_strait_large", "cooker_large", "cooking_large_heating_pod", "cooking_station"]

static var _scenes := {}
static var _fixed := {}
static var _tints := {}


static func has(file: String) -> bool:
	return ResourceLoader.exists(DIR + file)


static func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load(DIR + file) if has(file) else null
	return _scenes[file]


## How many variants a file holds.
static func count(file: String) -> int:
	var ps := _scene(file)
	if ps == null:
		return 0
	var root := ps.instantiate()
	var n := root.get_child_count()
	root.free()
	return n


## One variant of a model file (idx < 0: a random one), base on y = 0.
static func piece(file: String, idx := -1, rng: RandomNumberGenerator = null, tint := Color.WHITE) -> Node3D:
	var ps := _scene(file)
	if ps == null:
		return null
	var root: Node = ps.instantiate()
	_fix_materials(file, root)
	var kids := root.get_children()
	if kids.is_empty():
		root.free()
		return null
	var pick: int = idx if idx >= 0 else (rng.randi() if rng else randi()) % kids.size()
	pick = clampi(pick, 0, kids.size() - 1)
	return _hold(root, kids[pick], tint)


## A named piece of the sci-fi kit (Prop_Crate3, WallAstra_Straight, ...).
static func kit(piece_name: String, tint := Color.WHITE) -> Node3D:
	return named(KIT, piece_name, tint)


## A named piece of any pack file (KIT, or one of PROPS), base on y = 0.
static func named(file: String, piece_name: String, tint := Color.WHITE) -> Node3D:
	var ps := _scene(file)
	if ps == null:
		return null
	var root: Node = ps.instantiate()
	_fix_materials(file, root)
	var keep := root.get_node_or_null(piece_name)
	if keep == null:
		# The bundling step left a suffix on each piece's holder node.
		keep = root.get_node_or_null(piece_name + "_001")
	if keep == null:
		root.free()
		return null
	return _hold(root, keep, tint)


## A named piece where its file has it (its own origin kept), for parts that
## are placed by the file's layout: a curtain on its rail, arms on their mount.
static func scene_part(file: String, piece_name: String) -> Node3D:
	var ps := _scene(file)
	if ps == null:
		return null
	var root: Node = ps.instantiate()
	_fix_materials(file, root)
	var keep := root.get_node_or_null(piece_name)
	if keep == null:
		root.free()
		return null
	root.remove_child(keep)
	root.free()
	(keep as Node3D).position = Vector3.ZERO
	var holder := Node3D.new()
	holder.add_child(keep)
	return holder


## A piece of one of Casper's Sketchfab packs (PROPS key, piece name).
static func prop(pack: String, piece_name: String, tint := Color.WHITE) -> Node3D:
	return named(PROPS.get(pack, ""), piece_name, tint)


static func has_prop(pack: String) -> bool:
	return PROPS.has(pack) and has(PROPS[pack])


## A Fort Sunfire piece at battle scale, painted for the world.
static func fort(piece_name: String, tint := Color.WHITE) -> Node3D:
	var n := prop("fort", piece_name, tint)
	if n != null:
		n.scale = Vector3.ONE * FORT_SCALE
	return n


## Take one child out of an instanced file into its own holder, centred.
static func _hold(root: Node, keep: Node, tint: Color) -> Node3D:
	root.remove_child(keep)
	root.free()
	var holder := Node3D.new()
	holder.add_child(keep)
	var box := Models.bounds(keep, Transform3D.IDENTITY)
	if keep is Node3D:
		(keep as Node3D).position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	holder.set_meta("size", box.size)
	if tint != Color.WHITE:
		_tint(holder, tint)
	return holder


## The size a piece had before any scaling (x, y = height, z).
static func size_of(n: Node3D) -> Vector3:
	return n.get_meta("size", Vector3.ONE)


## Scale a piece so its height is h.
static func fit_height(n: Node3D, h: float) -> void:
	n.scale = Vector3.ONE * (h / maxf(size_of(n).y, 0.01))


## Scale a piece so its widest side is w.
static func fit_width(n: Node3D, w: float) -> void:
	var s := size_of(n)
	n.scale = Vector3.ONE * (w / maxf(maxf(s.x, s.z), 0.01))


## Leaves and twigs: cut out instead of blended (sorts properly, casts shadows).
static func _fix_materials(file: String, root: Node) -> void:
	if _fixed.has(file):
		return
	_fixed[file] = true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var m := mesh.surface_get_material(s) as BaseMaterial3D
			if m and (file == KIT or (file.begins_with("props/") and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)):
				# Full metal reads as black without reflection probes (the
				# compatibility renderer): keep some of the shine, not all.
				m.metallic = minf(m.metallic, 0.35)
				m.roughness = maxf(m.roughness, 0.5)
			if m and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and file.begins_with("plants/"):
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.45
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			if m and m.resource_name.contains("Liquid"):
				# The lab tank's liquid: solid glowing green inside the glass,
				# so the two see-through layers can't sort wrongly.
				m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				m.albedo_color.a = 1.0


## The fort's paint as a material for plain boxes (the compound walls):
## laid on in world space, so wall runs line up, about 4 m per repeat.
static func fort_paint(tint: Color) -> StandardMaterial3D:
	var key := "paint:" + tint.to_html()
	if _tints.has(key):
		return _tints[key]
	var n := prop("fort", "block_a")
	if n == null:
		return null
	var src: BaseMaterial3D = null
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh and m3.mesh.get_surface_count() > 0:
			src = m3.mesh.surface_get_material(0) as BaseMaterial3D
			break
	n.free()
	if src == null:
		return null
	var m := src.duplicate() as StandardMaterial3D
	m.albedo_color = src.albedo_color * tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.25
	m.uv1_triplanar_sharpness = 4.0
	_tints[key] = m
	return m


## Colour a piece after the fact (a vault door's leaves).
static func tint(n: Node, col: Color) -> void:
	_tint(n, col)


## Colour a scanned rock to suit the world (red Geonosis, pale Ryloth...).
static func _tint(n: Node, tint: Color) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for s in m3.mesh.get_surface_count():
			var base := m3.mesh.surface_get_material(s) as BaseMaterial3D
			if base == null:
				continue
			var key := "%d:%s" % [base.get_instance_id(), tint.to_html()]
			if not _tints.has(key):
				var m := base.duplicate() as BaseMaterial3D
				m.albedo_color = base.albedo_color * tint
				_tints[key] = m
			m3.set_surface_override_material(s, _tints[key])
