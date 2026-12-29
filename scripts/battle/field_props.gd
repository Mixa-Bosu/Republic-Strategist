class_name FieldProps
extends RefCounted
## What stands on and round the big fields: cover that belongs to the world it is
## on, and camps, droid yards and wrecks beside the field.
## The models are in assets/env/field (Poly Haven, ambientCG and our own, CC0;
## the wrecks are cut from the game's own ships, CC BY, see CREDITS.md).
##
## A tile is 1.7 m. Most pieces are two tiles long, their long side on x, so
## two pieces of cover side by side become one thing. Every map picks a few
## kinds out of its world's list, and looks like one place.

const DIR := "field/"

## kind -> what it is. two: [file, node] for two tiles in a row; one: for a
## single tile ("cut": the left half of the two-tile model). tall: full cover.
## rock: it takes the world's rock colour. few: at most that many on a map.
const KINDS := {
	# half cover
	"durasteel": {"two": ["half_durasteel"], "one": ["half_durasteel", "", "cut"]},
	"sandbags": {"two": ["half_sandbags_2t"], "one": ["half_sandbags_1t"]},
	"cargo": {"two": ["half_cargo_crate"], "one": ["half_cargo_crate", "", "cut"]},
	"ammo": {"two": ["half_ammo_crates"]},
	"drums": {"two": ["half_drums"], "one": ["half_drums", "", "cut"]},
	"wall_low": {"two": ["half_broken_wall"], "few": 3},
	"cases": {"one": ["half_supply_cases"]},
	"tarp_low": {"two": ["half_tarp_cargo"], "few": 3},
	"engine": {"two": ["half_engine_wreck"], "few": 1},
	"slab": {"two": ["half_slab"], "one": ["half_slab", "", "cut"]},
	"road": {"two": ["half_road_barrier"]},
	"pipes_low": {"two": ["half_pipes"], "few": 3},
	"power": {"two": ["half_power_cabinets"], "few": 2},
	"wood": {"one": ["half_wood_crates"]},
	"bank": {"two": ["pipes", "Bank"], "few": 2},
	"duct": {"two": ["ducts", "DuctLong"], "one": ["ducts", "Duct"], "few": 3},
	"scrap": {"two": ["scrap_heap", "ScrapHeap"], "few": 2},
	"rubble": {"two": ["rubble", "RubbleHeap"], "one": ["rubble", "RubbleLow"], "few": 4},
	"cart": {"one": ["workshop", "StoreCart"], "few": 2},
	"stump": {"one": ["stumps", "stump_low"], "few": 3},
	"log": {"two": ["log_big"], "few": 3},
	"low_ledge": {"one": ["low_ledge"], "rock": true},
	"low_grey": {"one": ["low_grey"], "rock": true},
	"low_cream": {"one": ["low_cream"], "rock": true},
	"low_mossy": {"two": ["low_mossy"], "rock": true},
	"low_orange": {"two": ["low_orange"], "rock": true},
	"low_ice": {"one": ["low_ice"]},
	"snow_low": {"one": ["snow_low"]},
	"crystal_low": {"two": ["crystals", "crystal_low"]},
	# full cover
	"container": {"tall": true, "two": ["full_container_short"], "few": 3},
	"stack": {"tall": true, "two": ["full_crate_stack"], "one": ["full_crate_stack", "", "cut"]},
	"wall_high": {"tall": true, "two": ["full_broken_wall"], "few": 3},
	"genny": {"tall": true, "two": ["full_generator"], "few": 1},
	"shield": {"tall": true, "two": ["full_blast_shield"], "one": ["full_blast_shield", "", "cut"]},
	"tank": {"tall": true, "two": ["full_fuel_tank"], "few": 2},
	"tarp_high": {"tall": true, "two": ["full_tarp_cargo"], "few": 2},
	"rack": {"tall": true, "two": ["droid_rack", "DroidRack"], "few": 2},
	"silo": {"tall": true, "one": ["full_silo"], "few": 3},
	"stump_high": {"tall": true, "one": ["stumps", "stump_high"], "few": 3},
	"tall_block": {"tall": true, "one": ["tall_block"], "rock": true},
	"tall_layer": {"tall": true, "one": ["tall_layer"], "rock": true},
	"tall_cube": {"tall": true, "one": ["tall_cube"], "rock": true},
	"tall_pale": {"tall": true, "one": ["tall_pale"], "rock": true},
	"tall_slab": {"tall": true, "two": ["tall_slab"], "rock": true},
	"tall_grey": {"tall": true, "two": ["tall_grey"], "rock": true},
	"tall_crag": {"tall": true, "two": ["tall_crag"], "rock": true},
	"tall_pale2": {"tall": true, "two": ["tall_pale2"], "rock": true},
	"tall_ice": {"tall": true, "one": ["tall_ice"]},
	"snow_block": {"tall": true, "one": ["snow_block"]},
	"snow_tall": {"tall": true, "two": ["snow_tall"]},
	"crystal_block": {"tall": true, "one": ["crystals", "crystal_block"]},
	"crystal_tall": {"tall": true, "two": ["crystals", "crystal_tall"]},
}

## World -> land: what grew or fell there; kit: what was brought. wild: how
## much of the cover out in the open is the land's own (0-1). sets: what may
## stand beside the field (SETS).
const WORLDS := {
	"geonosis": {"wild": 0.55, "land": ["low_ledge", "low_orange", "low_grey", "tall_block", "tall_slab", "tall_crag", "tall_layer"],
		"kit": ["sandbags", "durasteel", "drums", "engine", "pipes_low", "ammo", "scrap", "container", "shield", "genny", "silo", "rack", "wall_high"],
		"sets": ["tanks", "racks", "yard", "depot", "tower", "camp", "vulture", "laat", "dead_tank", "dead_aat"]},
	"mustafar": {"wild": 0.45, "land": ["low_ledge", "low_grey", "low_orange", "tall_block", "tall_crag", "tall_slab"],
		"kit": ["durasteel", "pipes_low", "bank", "drums", "cargo", "tank", "genny", "silo", "shield", "stack"],
		"sets": ["yard", "depot", "racks", "pad", "vulture", "dead_aat"]},
	"tatooine": {"wild": 0.5, "land": ["low_ledge", "low_cream", "low_orange", "tall_layer", "tall_slab", "tall_block"],
		"kit": ["sandbags", "wood", "cases", "tarp_low", "drums", "scrap", "tarp_high", "container", "silo", "stack"],
		"sets": ["home", "market", "gate", "camp", "v19", "laat", "dead_aat"], "always": ["home", "market"]},
	"ryloth": {"wild": 0.5, "land": ["low_ledge", "low_cream", "low_orange", "tall_layer", "tall_slab", "tall_block"],
		"kit": ["sandbags", "wood", "wall_low", "slab", "ammo", "rubble", "wall_high", "stack", "tarp_high", "container"],
		"sets": ["camp", "armour", "ruin", "tower", "tanks", "vulture", "laat", "dead_tank"]},
	"utapau": {"wild": 0.5, "land": ["low_ledge", "low_cream", "low_orange", "tall_layer", "tall_slab", "tall_crag"],
		"kit": ["sandbags", "pipes_low", "wood", "cases", "drums", "tank", "silo", "stack", "container"],
		"sets": ["camp", "depot", "yard", "pad", "tanks", "v19", "vulture", "dead_aat"]},
	"kashyyyk": {"wild": 0.6, "land": ["low_mossy", "low_grey", "low_ledge", "stump", "log", "tall_cube", "tall_grey", "stump_high"],
		"kit": ["sandbags", "wood", "ammo", "cases", "tarp_low", "tarp_high", "stack", "container"],
		"sets": ["camp", "racks", "armour", "tower", "v19", "vulture", "laat", "dead_tank"]},
	"felucia": {"wild": 0.6, "land": ["low_mossy", "low_grey", "low_ledge", "log", "tall_cube", "tall_grey"],
		"kit": ["sandbags", "wood", "cases", "ammo", "tarp_low", "tarp_high", "stack", "silo"],
		"sets": ["camp", "depot", "tower", "tanks", "v19", "laat", "dead_tank", "dead_aat"]},
	"mimban": {"wild": 0.4, "land": ["stump", "log", "low_grey", "stump_high", "tall_grey"],
		"kit": ["sandbags", "wood", "ammo", "drums", "tarp_low", "engine", "tarp_high", "stack"],
		"sets": ["camp", "armour", "dead_tank", "dead_aat", "laat"], "always": ["camp"]},
	"christophsis": {"wild": 0.45, "land": ["crystal_low", "low_grey", "low_ledge", "crystal_block", "crystal_tall", "tall_pale2"],
		"kit": ["durasteel", "power", "cargo", "slab", "cases", "shield", "genny", "container", "stack"],
		"sets": ["yard", "racks", "ruin", "tanks", "pad", "vulture", "dead_tank", "dead_aat"]},
	"mygeeto": {"wild": 0.55, "land": ["snow_low", "low_ice", "crystal_low", "snow_block", "snow_tall", "tall_ice"],
		"kit": ["sandbags", "durasteel", "cargo", "cases", "ammo", "container", "genny", "shield", "stack"],
		"sets": ["camp", "armour", "yard", "depot", "tower", "vulture", "laat", "dead_aat"]},
	"umbara": {"wild": 0.45, "land": ["low_grey", "low_ledge", "low_orange", "tall_pale", "tall_pale2", "tall_block"],
		"kit": ["durasteel", "power", "cargo", "cases", "drums", "genny", "shield", "silo", "tank", "stack"],
		"sets": ["racks", "depot", "tanks", "camp", "v19", "laat", "dead_tank"]},
	"outpost": {"wild": 0.3, "land": ["low_orange", "low_ledge", "low_grey", "tall_slab", "tall_block"],
		"kit": ["sandbags", "slab", "wall_low", "ammo", "cases", "durasteel", "drums", "wall_high", "container", "stack", "genny", "tarp_high"],
		"sets": ["camp", "armour", "tower", "pad", "ruin", "vulture", "v19", "dead_aat"]},
	"kamino": {"wild": 0.0, "land": [],
		"kit": ["durasteel", "cases", "power", "cargo", "bank", "shield", "container", "silo", "genny", "stack"], "sets": ["pad", "armour", "v19", "dead_tank"]},
	"coruscant": {"wild": 0.0, "land": [],
		"kit": ["road", "slab", "durasteel", "power", "cases", "cargo", "rubble", "container", "shield", "wall_high", "genny", "stack"],
		"sets": ["yard", "ruin", "camp", "armour", "pad", "vulture", "dead_aat"]},
}

## What stands beside the field: [file, node, x, z, degrees] in metres from
## its middle, on ground levelled for it. half: how far it reaches.
## smoke: where it still smoulders.
const SETS := {
	# Ours: tents, a map table under canvas, stores.
	"camp": {"half": Vector2(7.6, 4.4), "ours": true, "items": [
		["tent", "TentOlive", -4.6, -1.0, 4.0], ["tarp_shelter", "TarpOlive", 2.4, -1.2, -3.0], ["camp", "MapDesk", 2.4, -1.4, 0.0],
		["camp", "BriefingScreen", 4.2, -2.4, -35.0], ["camp", "Stool", 1.7, -0.3, 20.0], ["camp", "Stool", 3.1, -0.2, -50.0],
		["camp", "AidCart", -1.0, -2.6, 8.0], ["camp", "FuelCans", -1.3, 1.9, 30.0], ["half_ammo_crates", "", 5.8, 1.6, 74.0],
		["half_supply_cases", "", 0.2, 3.0, -8.0], ["workshop", "Generator", 6.6, -2.9, 10.0], ["floodlights", "StandDouble", -0.8, 0.4, 25.0], ["floodlights", "StandSingle", 6.9, 3.4, -140.0]]},
	# Theirs: a crane over containers.
	"yard": {"half": Vector2(7.4, 4.0), "items": [
		["gantry_crane", "GantryCrane", 0.0, 0.0, 0.0], ["full_container", "", -2.4, -0.2, 2.0], ["full_crate_stack", "", 2.4, 0.5, -6.0],
		["half_cargo_crate", "", 1.8, -2.4, 3.0], ["half_pipes", "", -2.6, 3.0, 0.0], ["workshop", "HandTruck", 4.4, 2.6, 40.0], ["floodlights", "Mast", 6.8, -3.2, 20.0]]},
	"racks": {"half": Vector2(6.8, 4.2), "items": [
		["droid_rack", "DroidRack", -4.2, -2.2, 0.0], ["droid_rack", "DroidRack", 0.0, -2.2, 0.0], ["droid_rack", "DroidRack", 4.2, -2.2, 0.0],
		["droid_rack", "DroidRack", -2.1, 1.0, 0.0], ["full_generator", "", 3.6, 1.6, 90.0], ["workshop", "ToolCart", 0.9, 1.7, 65.0], ["lamp_post", "LampPost", -5.9, 2.4, 0.0]]},
	"depot": {"half": Vector2(6.0, 3.8), "items": [
		["full_silo", "", -4.4, -1.8, 0.0], ["full_silo", "", -2.3, -1.8, 0.0], ["full_fuel_tank", "", 1.6, -1.8, 0.0], ["pipes", "Bank", -3.2, 0.9, 0.0],
		["half_drums", "", 3.2, 1.7, 14.0], ["workshop", "Compressor", 4.9, -1.2, 80.0], ["pipes", "Valve", -0.6, -0.6, 0.0], ["lamp_post", "LampPost", 5.4, -3.0, 0.0]]},
	"ruin": {"half": Vector2(5.4, 3.6), "items": [
		["broken_wall", "BrokenWall", -2.6, -2.2, 0.0], ["broken_wall", "BrokenWallLow", 1.2, -2.3, 0.0], ["broken_wall", "BrokenWall", 3.9, -0.2, 90.0],
		["rubble", "RubbleHeap", 0.3, 0.2, 25.0], ["rubble", "RubbleLow", -3.4, 0.9, 70.0], ["rubble", "RubbleLow", 2.1, 2.2, -20.0]]},
	# Armour: theirs drawn up, one of ours by its stores.
	"tanks": {"half": Vector2(6.6, 4.6), "items": [
		["aat", "", -3.3, -0.3, 14.0], ["aat", "", 3.2, 0.2, -9.0], ["workshop", "ToolCart", 0.1, 3.1, 30.0], ["half_drums", "", 0.0, -3.6, 4.0]]},
	"armour": {"half": Vector2(6.4, 4.4), "ours": true, "items": [
		["tx130", "", -2.6, 0.0, 12.0], ["half_ammo_crates", "", 2.4, -1.8, -10.0], ["half_supply_cases", "", 4.6, -1.0, 24.0],
		["workshop", "Generator", 2.2, 1.9, -30.0], ["workshop", "HandTruck", 4.4, 2.4, 60.0], ["floodlights", "Mast", 5.6, -3.4, -20.0]]},
	"tower": {"half": Vector2(3.9, 3.9), "items": [
		["watchtower", "", 0.0, 0.0, 0.0], ["half_sandbags_2t", "", -0.9, 3.3, 3.0], ["half_sandbags_2t", "", 3.3, 1.2, 88.0], ["half_wood_crates", "", -3.1, -2.6, 20.0]]},
	"pad": {"half": Vector2(6.3, 7.7), "items": [
		["landing_pad", "", 0.0, 0.0, 0.0], ["half_cargo_crate", "", 4.6, 6.6, -14.0], ["floodlights", "Mast", -5.4, 6.4, 150.0]]},
	# Tatooine lives here.
	"home": {"half": Vector2(6.6, 4.4), "items": [
		["tat_house_a", "", -1.6, -0.6, 0.0], ["tat_vaporator", "", 5.4, -2.4, 0.0], ["tat_vaporator", "", 5.0, 2.6, 40.0], ["tat_crate_a", "", 3.0, 3.0, 20.0], ["tat_crate_b", "", 3.9, 3.5, -30.0]]},
	"market": {"half": Vector2(7.2, 4.2), "items": [
		["tat_house_b", "", -4.2, -0.8, 0.0], ["tat_stall", "", 1.2, 0.4, 0.0], ["tat_stall", "", 4.6, -0.2, -8.0], ["tat_crate_a", "", 1.0, 0.2, 80.0], ["tat_crate_b", "", 1.8, 1.0, 10.0],
		["half_wood_crates", "", 4.8, -0.6, 5.0], ["tat_crate_b", "", 3.6, 1.6, 50.0], ["tat_vaporator", "", 6.6, -3.2, 0.0]]},
	"gate": {"half": Vector2(9.6, 4.6), "far": true, "items": [
		["tat_arch", "", 3.6, 0.6, 0.0], ["tat_tower_a", "", -5.2, -0.2, 0.0], ["tat_vaporator", "", -0.4, 3.4, 0.0]]},
	# What came down in the fighting before.
	"dead_tank": {"half": Vector2(3.6, 4.6), "wreck": true, "smoke": Vector3(0.0, 1.5, -0.8), "items": [["wreck_tx130", "", 0.0, 0.0, 0.0]]},
	"dead_aat": {"half": Vector2(4.6, 4.8), "wreck": true, "smoke": Vector3(0.0, 1.6, -1.2), "items": [["wreck_aat", "wreck_aat", -0.8, 0.0, 0.0], ["wreck_aat", "AATGun", 3.6, 1.2, 25.0]]},
	"vulture": {"half": Vector2(5.6, 4.2), "wreck": true, "smoke": Vector3(0.4, 1.4, 0.0), "items": [
		["wreck_vulture", "VultureHull", 0.0, -0.4, 0.0], ["wreck_vulture", "VultureWing", 2.6, 3.0, 28.0]]},
	"v19": {"half": Vector2(4.8, 3.8), "wreck": true, "smoke": Vector3(0.2, 1.2, 0.0), "items": [
		["wreck_v19", "V19Hull", -0.6, -0.6, 0.0], ["wreck_v19", "V19Wing", 3.0, 2.2, 40.0]]},
	"laat": {"half": Vector2(6.6, 7.4), "wreck": true, "smoke": Vector3(0.0, 3.4, 1.0), "items": [["wreck_laat", "LaatHull", 0.0, 0.0, 0.0]]},
}

const SETS_MOST := 3     # on one map, besides a wreck
const CELL := 1.7

var world := ""
var row := {}
var rng: RandomNumberGenerator
var tint := Color.WHITE
var _low := []          # this map's own kinds: [kit, land]
var _tall := []
var _used := {}

static var _halves := {}
static var _open := {}


static func has(key: String) -> bool:
	return WORLDS.has(key) and EnvProps.has(DIR + "half_durasteel.glb")


func _init(key: String, r: RandomNumberGenerator, rock_tint: Color) -> void:
	world = key
	row = WORLDS[key]
	rng = r
	tint = rock_tint
	for tall in [false, true]:
		var kit := _pick(row.kit, tall, 3 if tall else 4)
		var land := _pick(row.land, tall, 3)
		if tall:
			_tall = [kit, land]
		else:
			_low = [kit, land]


## `most` kinds out of a list. At least one of them has a two-tile piece and
## one a single.
func _pick(from: Array, tall: bool, most: int) -> Array:
	var all := from.filter(func(k): return KINDS[k].get("tall", false) == tall)
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = all[i]
		all[i] = all[j]
		all[j] = t
	var out := all.slice(0, most)
	for want in ["one", "two"]:
		if not out.any(func(k): return KINDS[k].has(want) and not KINDS[k].has("few")):
			for k in all:
				if KINDS[k].has(want) and not KINDS[k].has("few") and not out.has(k):
					out.append(k)
					break
	return out


## A piece of cover for one tile or two in a row, centred, its long side on x
## before it is turned. brought: rather crates and barriers than rocks.
## Null when this world has nothing of the kind.
func cover(two: bool, tall: bool, brought: bool) -> Node3D:
	var lists: Array = _tall if tall else _low
	var size := "two" if two else "one"
	for turn in 2:
		var list: Array = lists[0 if brought == (turn == 0) else 1]
		var fit := list.filter(func(k): return KINDS[k].has(size) and int(_used.get(k, 0)) < int(KINDS[k].get("few", 99)))
		if not fit.is_empty():
			return make(fit[rng.randi() % fit.size()], two)
	return null


## One of KINDS, fitted to its tiles.
func make(kind: String, two: bool) -> Node3D:
	var k: Dictionary = KINDS[kind]
	var what: Array = k["two" if two else "one"]
	var n := model(String(what[0]), String(what[1]) if what.size() > 1 else "", Color.WHITE)
	if n == null:
		return null
	var rock: bool = k.get("rock", false)
	if rock:
		EnvProps.tint(n, tint)
		MapLand.dress_rock(world, n)
	elif kind.begins_with("crystal") and MapLand.WORLDS[world].has("crystal"):
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = MapLand.crystal_mat(world, true)
	else:
		EnvProps.tint(n, _shade())
		# (bare metal mirrors the sky: under a dark one a crate's far side went black)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			for i in (m as MeshInstance3D).mesh.get_surface_count():
				var own := (m as MeshInstance3D).get_surface_override_material(i) as BaseMaterial3D
				if own != null:
					own.metallic = minf(own.metallic, 0.35)
	if what.size() > 2:
		_cut(n, String(what[0]))
	var s := EnvProps.size_of(n)
	var tall: bool = k.get("tall", false)
	var long := (CELL * 2.0 - 0.06) if two else CELL
	var deep := 1.6 if tall else 1.5
	n.scale = Vector3(clampf(long / s.x, 0.3, 1.08), 1.0 if tall else clampf(1.12 / s.y, 0.8, 1.2), clampf(deep / s.z, 0.3, 1.0))
	n.set_meta("kind", kind)
	_used[kind] = int(_used.get(kind, 0)) + 1
	return n


## One of every kind of this map's half cover that fits a single tile: what may be
## left of a longer piece. (Not counted: they aren't put anywhere.)
func shorter() -> Array[Node3D]:
	var was := _used.duplicate()
	var out: Array[Node3D] = []
	for kind: String in _low[0] + _low[1]:
		if KINDS[kind].has("one"):
			var n := make(kind, false)
			if n != null:
				out.append(n)
	_used = was
	return out


## Things that were brought here have a little of the world's dust on them.
func _shade() -> Color:
	return Color.WHITE.lerp(tint, 0.3) * 0.92


static func model(file: String, node: String, col: Color) -> Node3D:
	return EnvProps.named(DIR + file + ".glb", node if node != "" else file, col)


## The left half of a piece that is made of two of the same.
static func _cut(n: Node3D, key: String) -> void:
	var mi := n.get_child(0) as MeshInstance3D
	if not _halves.has(key):
		var out := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var mid := mi.mesh.get_aabb().get_center().x
			# Corners of what is left: [from, to, how far between them]. A triangle
			# across the middle is cut there, so every rail ends flat.
			var order := []
			var keep := PackedInt32Array()
			var at := {}
			var cuts := []
			for i in range(0, idx.size(), 3):
				var poly := []
				for q in 3:
					var v0 := idx[i + q]
					var v1 := idx[i + (q + 1) % 3]
					var x0 := vs[v0].x
					var x1 := vs[v1].x
					if x0 <= mid:
						poly.append([v0, v0, 0.0])
					if (x0 <= mid) != (x1 <= mid):
						poly.append([v0, v1, (mid - x0) / (x1 - x0)])
				var ends := poly.filter(func(c): return c[0] != c[1])
				if ends.size() == 2:
					cuts.append(ends)
				for q in range(1, poly.size() - 1):
					for corner in [poly[0], poly[q], poly[q + 1]]:
						if not at.has(corner):
							at[corner] = order.size()
							order.append(corner)
						keep.append(at[corner])
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_INDEX] = keep
			for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
				if a[t] == null:
					continue
				var w: int = a[t].size() / vs.size()
				var to = a[t].duplicate()
				to.resize(order.size() * w)
				for i in order.size():
					for q in w:
						to[i * w + q] = lerp(a[t][order[i][0] * w + q], a[t][order[i][1] * w + q], order[i][2])
				b[t] = to
			_cap(b, vs, a[Mesh.ARRAY_TEX_UV], cuts)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			out.surface_set_material(s, mi.mesh.surface_get_material(s))
		_halves[key] = out
	mi.mesh = _halves[key]
	# (the end that stood against its twin lies in shade in the model's own picture)
	for s in mi.mesh.get_surface_count():
		var m := mi.get_active_material(s) as BaseMaterial3D
		if m != null and m.ao_enabled:
			if not _open.has(m):
				_open[m] = m.duplicate()
				(_open[m] as BaseMaterial3D).ao_enabled = false
			mi.set_surface_override_material(s, _open[m])
	var box := mi.mesh.get_aabb()
	mi.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	n.set_meta("size", box.size)


## Close what the cut has opened: every loop of cut edges gets a lid in the paint
## round it. cuts: pairs of [corner, corner, how far between them].
static func _cap(b: Array, vs: PackedVector3Array, uv: PackedVector2Array, cuts: Array) -> void:
	var loop := {}                 # a point on the cut -> the loop it belongs to
	var root := func(k: Vector2i) -> Vector2i:
		while loop[k] != k:
			k = loop[k]
		return k
	var lines := []
	for c in cuts:
		var ends := []
		for e in c:
			var p := vs[e[0]].lerp(vs[e[1]], e[2])
			ends.append([p, uv[e[0]].lerp(uv[e[1]], e[2]), Vector2i(roundi(p.y * 500.0), roundi(p.z * 500.0))])
		if ends[0][2] == ends[1][2]:
			continue
		for e in ends:
			if not loop.has(e[2]):
				loop[e[2]] = e[2]
		loop[root.call(ends[0][2])] = root.call(ends[1][2])
		lines.append(ends)
	var mids := {}
	for l in lines:
		var k: Vector2i = root.call(l[0][2])
		var m: Array = mids.get(k, [Vector3.ZERO, 0, l[0][1]])
		mids[k] = [m[0] + l[0][0] + l[1][0], m[1] + 2, m[2]]
	var v: PackedVector3Array = b[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var t = b[Mesh.ARRAY_TANGENT]
	var u: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = b[Mesh.ARRAY_INDEX]
	for l in lines:
		var m: Array = mids[root.call(l[0][2])]
		var mid: Vector3 = m[0] / m[1]
		# (one patch of paint for the whole lid: the edges' own would smear across it)
		var flat := func(p: Vector3) -> Array: return [p, m[2] + Vector2(p.z - mid.z, mid.y - p.y) * 0.012]
		var tri := [flat.call(l[0][0]), flat.call(l[1][0]), flat.call(mid)]
		# (front faces run clockwise: seen from +x, where the other half was)
		if ((tri[1][0] - tri[0][0]) as Vector3).cross(tri[2][0] - tri[0][0]).x > 0.0:
			tri = [tri[1], tri[0], tri[2]]
		for q in tri:
			idx.append(v.size())
			v.append(q[0])
			n.append(Vector3.RIGHT)
			u.append(q[1])
			if t != null:
				t.append_array([0.0, 0.0, -1.0, 1.0])
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_NORMAL] = n
	b[Mesh.ARRAY_TEX_UV] = u
	b[Mesh.ARRAY_INDEX] = idx
	if t != null:
		b[Mesh.ARRAY_TANGENT] = t


# ================================================================ beside the field

## The sets for this map: [{node, half, wreck, smoke}], not placed yet.
func sets(ours: bool) -> Array:
	var out := []
	var names: Array = (row.sets as Array).duplicate()
	for i in range(names.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = names[i]
		names[i] = names[j]
		names[j] = t
	# Our camp when it is our world; never more than one wreck.
	for s in row.get("always", []) + (["camp"] if ours else []):
		if names.has(s):
			names.erase(s)
			names.push_front(s)
	var wrecks := 0
	for s in names:
		var d: Dictionary = SETS[s]
		if d.get("wreck", false):
			if wrecks > 0 or rng.randf() < 0.25:
				continue
			wrecks += 1
		elif out.size() - wrecks >= SETS_MOST or (d.get("ours", false) and not ours and rng.randf() < 0.6):
			continue
		var node := Node3D.new()
		node.name = "Set_" + s
		for it in d.items:
			var n := model(String(it[0]), String(it[1]), _shade() if not d.get("wreck", false) else Color.WHITE)
			if n == null:
				continue
			n.position = Vector3(it[2], 0, it[3])
			n.rotation.y = deg_to_rad(float(it[4]))
			node.add_child(n)
			var turret := n.find_child("Turret", true, false) as Node3D
			if turret != null:
				turret.rotation.y = rng.randf_range(-0.7, 0.7)
		out.append({"name": s, "node": node, "half": d.half, "wreck": d.get("wreck", false), "smoke": d.get("smoke", null),
			"ours": d.get("ours", false), "far": d.get("far", false)})
	return out
