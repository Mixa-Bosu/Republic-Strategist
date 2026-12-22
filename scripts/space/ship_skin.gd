class_name ShipSkin
extends RefCounted
## What a warship's hull needs in a space battle (v0.60): points on the
## plating for hits, fires and burns (data/ship_points.json, baked by
## tools/bake_ship_points.gd), and plating with lit windows for the models
## that came in plain colours (tools/hull_panels.py).
##
## Everything here is in ship lengths from the middle of the hull, with the
## bow along +Z and the deck up +Y, like SpaceCombat.HP.

const PANELS := "res://assets/space/hull_panels.jpg"
const PANELS_N := "res://assets/space/hull_panels_n.jpg"
const WINDOWS := "res://assets/space/hull_windows.jpg"

## Ship models whose hulls have no textures of their own: how many times the
## plating repeats along the hull, and how brightly the windows burn.
const PLATED := {
	"frigate": [2.4, 0.9], "mixoo": [2.4, 0.9], "command": [3.0, 1.2], "recusant": [3.2, 1.4],
	"lucrehulk": [4.5, 1.8], "pirate_frigate": [2.2, 0.8], "corsair": [2.2, 0.8], "corvette": [2.2, 0.8],
	"dropship": [1.3, 0.0], "shuttle": [1.3, 0.0],
	# (Stand-ins built from shapes.)
	"subjugator": [4.0, 1.8], "hutt_cruiser": [2.6, 1.0], "gunship": [1.4, 0.0], "battery": [1.2, 0.6],
	"shieldgen": [1.8, 0.9], "ioncannon": [1.8, 0.7],
}

static var _points := {}
static var _read := false
static var _mats := {}


## Every baked point of a ship: [position, normal].
static func points(kind: String) -> Array:
	if not _read:
		_read = true
		var f := FileAccess.open("res://data/ship_points.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else null
		if d is Dictionary:
			for k in d:
				var list := []
				for p in d[k]:
					list.append([Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]).normalized()])
				_points[k] = list
	return _points.get(kind, [])


## A point on the plating that faces `toward` (a direction in the ship's own
## space), picked at random; ZERO direction = anywhere. [position, normal].
static func pick(kind: String, toward := Vector3.ZERO, min_up := -2.0) -> Array:
	var list := points(kind)
	if list.is_empty():
		var d := toward.normalized() if toward != Vector3.ZERO else Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
		return [d * Vector3(0.14, 0.08, 0.45), d]
	var best: Array = list[randi() % list.size()]
	if toward == Vector3.ZERO and min_up < -1.0:
		return best
	var bs := -9.0
	for i in 10:
		var p: Array = list[randi() % list.size()]
		if (p[1] as Vector3).y < min_up:
			continue
		var s: float = (p[1] as Vector3).dot(toward) + randf() * 0.5
		if s > bs:
			bs = s
			best = p
		if s > 0.75:
			break
	return best


## Gives a plain-coloured ship model plating, seams and lit windows. Models
## with textures of their own keep them; bare metal that would turn black in
## this renderer is toned down.
static func dress(model: Node, kind: String, length: float) -> void:
	var plate: Array = PLATED.get(kind, [])
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var own := (mi as MeshInstance3D).material_override
			var m := (own if own != null else mesh.surface_get_material(i)) as BaseMaterial3D
			if m == null:
				continue
			(mi as MeshInstance3D).material_override = null
			if own != null:
				(mi as MeshInstance3D).set_surface_override_material(i, m)
			var tag := (m.resource_name + " " + mi.name).to_lower()
			if m.emission_enabled and m.emission_texture == null and (tag.contains("engine") or tag.contains("thrust")):
				# A lit plate where the engine should be: the nozzle's own fire
				# (ShipRig) does that better, over a dark bell.
				(mi as MeshInstance3D).set_surface_override_material(i, _bell(m))
				continue
			var plain: bool = m.albedo_texture == null and not m.emission_enabled and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			if plate.is_empty() or not plain:
				if m.metallic > 0.35 and m.metallic_texture == null:
					(mi as MeshInstance3D).set_surface_override_material(i, _toned(m))
				continue
			# Triplanar in the world's scale: the plates keep their size however
			# the file was scaled, but they must move with the ship, so it is
			# the model's own space with the model's scale taken out.
			(mi as MeshInstance3D).set_surface_override_material(i, _plated(m, kind, float(plate[0]), float(plate[1]), _own_scale(mi, model), length))


## How big one unit of a mesh ends up along each of its own axes (some files
## squash their parts, so the three can differ).
static func _own_scale(mi: Node, top: Node) -> Vector3:
	var b := Basis.IDENTITY
	var n: Node = mi
	while n != null:
		if n is Node3D:
			b = (n as Node3D).transform.basis * b
		if n == top:
			break
		n = n.get_parent()
	return Vector3(b.x.length(), b.y.length(), b.z.length())


static func _bell(m: BaseMaterial3D) -> BaseMaterial3D:
	var key := "e%d" % m.get_instance_id()
	if not _mats.has(key):
		var c := StandardMaterial3D.new()
		c.albedo_color = Color(0.05, 0.06, 0.08)
		c.roughness = 0.6
		c.emission_enabled = true
		c.emission = Color(0.03, 0.07, 0.16)
		_mats[key] = c
	return _mats[key]


static func _toned(m: BaseMaterial3D) -> BaseMaterial3D:
	var key := "t%d" % m.get_instance_id()
	if not _mats.has(key):
		var c: BaseMaterial3D = m.duplicate()
		c.metallic = 0.25
		c.roughness = maxf(c.roughness, 0.5)
		_mats[key] = c
	return _mats[key]


static func _plated(m: BaseMaterial3D, kind: String, reps: float, glow: float, scale: Vector3, length: float) -> BaseMaterial3D:
	var key := "p%d %s %.3f %s" % [m.get_instance_id(), kind, length, scale]
	if not _mats.has(key):
		var c: BaseMaterial3D = m.duplicate()
		c.albedo_texture = load(PANELS)
		c.uv1_triplanar = true
		c.uv1_triplanar_sharpness = 6.0
		c.uv1_scale = scale * (reps / length)
		c.normal_enabled = true
		c.normal_texture = load(PANELS_N)
		c.normal_scale = 0.8
		c.metallic = minf(c.metallic, 0.25)
		c.roughness = clampf(c.roughness, 0.5, 0.8)
		# White hulls glare under this sun: a touch of grey keeps the seams.
		c.albedo_color = Color(c.albedo_color.r * 0.86, c.albedo_color.g * 0.86, c.albedo_color.b * 0.88, c.albedo_color.a)
		if glow > 0.0:
			c.emission_enabled = true
			c.emission = Color.BLACK
			c.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			c.emission_texture = load(WINDOWS)
			c.emission_energy_multiplier = glow
		_mats[key] = c
	return _mats[key]
