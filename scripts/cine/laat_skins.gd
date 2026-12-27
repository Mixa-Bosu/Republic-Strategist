class_name LaatSkins
extends RefCounted
## Gunships in a regiment's own paint. Take one from CineLaat.gunship() (or
## laat.glb from Models.load_model) and hand it over before anybody sees it:
##     var ship := CineLaat.gunship([])
##     LaatSkins.miasma(ship)
## Everything the ship can do stays: her lamp, straps, men, doors and engines.

const DIR := "res://assets/models/laat_miasma_"
## Which of the ship's materials gets which new sheet.
const SHEETS := {"LAAT_HULL": "hull.jpg", "LAAT_INT_EXT": "parts.jpg"}

static var _mats := {}                  # material name -> ours (every ship shares them)


## The 83rd's: charcoal, acid green, teeth on the nose and a canary in a gas mask
## under the cockpit, with a tank and a spray bar under each wing, two filters
## on the roof, hoses along the wings, wash pipes over the doors and a mast
## that tastes the air. Private Flamsley painted her himself (Casper, Dec 27),
## and his name is under the bird.
static func miasma(ship: Node3D) -> void:
	if ship == null or ship.has_node("miasma_rig"):
		return
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D and SHEETS.has(m.resource_name):
				mi.set_surface_override_material(i, _painted(m))
	var scene := load(DIR + "rig.glb") as PackedScene
	if scene == null:
		return
	var rig := scene.instantiate() as Node3D
	rig.name = "miasma_rig"
	if not _mats.has("rig"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(DIR + "rig.jpg")
		m.roughness = 0.62
		m.metallic_specular = 0.35
		_mats["rig"] = m
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _mats["rig"]
	var cups := rig.find_child("cups", true, false) as Node3D
	if cups != null:
		var spin := Spin.new()
		spin.cups = cups
		rig.add_child(spin)
	ship.add_child(rig)


static func _painted(m: BaseMaterial3D) -> BaseMaterial3D:
	var id := m.resource_name
	if not _mats.has(id):
		var k := m.duplicate() as BaseMaterial3D
		k.albedo_texture = load(DIR + String(SHEETS[id]))
		_mats[id] = k
	return _mats[id]


## The little cups on the mast: they turn with the wind, never quite evenly.
class Spin extends Node:
	var cups: Node3D
	var _t := randf() * 60.0

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(cups):
			cups.rotate_y(delta * (9.0 + 3.0 * sin(_t * 0.7) + 2.0 * sin(_t * 1.9)))
