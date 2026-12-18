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
	var ps := _scene(KIT)
	if ps == null:
		return null
	var root: Node = ps.instantiate()
	_fix_materials(KIT, root)
	var keep := root.get_node_or_null(piece_name)
	if keep == null:
		# The bundling step left a suffix on each piece's holder node.
		keep = root.get_node_or_null(piece_name + "_001")
	if keep == null:
		root.free()
		return null
	return _hold(root, keep, tint)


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
			if m and file == KIT:
				# Full metal reads as black without reflection probes (the
				# compatibility renderer): keep some of the shine, not all.
				m.metallic = minf(m.metallic, 0.35)
				m.roughness = maxf(m.roughness, 0.5)
			if m and m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.45
				m.cull_mode = BaseMaterial3D.CULL_DISABLED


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
