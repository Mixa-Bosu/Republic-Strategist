class_name VetProps
extends RefCounted
## Furniture and things for the Christophsis chapter: the veteran's flat, the
## lobby, his landing, the street (Dec 24). Found models (Poly Haven, CC0, and
## the speeders, cart, crystals, lift doors and mast from Sketchfab, CC BY), cut
## down, toned to the clones' colours, with our own dirt and dust on them.
## What each looks like: ztest/PROPS.md. The files: assets/env/veteran.
##
##   VetProps.put(self, "chair_good", Vector3(1, 0, 2), 30)
##
## Metres. A thing's front faces +z at yaw 0, and yaw is in degrees. "at" is
## where it touches: the middle of its foot on the floor or on a table, the
## middle of its back on a wall, the point on the ceiling it hangs from. They
## are plain meshes with one paint each, so VetKit.weld() puts all that are the
## same into one. Lamps glow by themselves: the light is yours to add, at bulb_of().

const DIR := "res://assets/env/veteran/"

## name -> size; how: "floor", or "table" (small things), "wall", "hang", or
## "foot" (on the floor with its back on a wall: the middle of its back edge);
## tops: the heights something can stand on, from below; seat: where you sit;
## bulb: the middle of the lamp; box: what you bump into, if it isn't its size;
## back: how far it goes into the wall behind the point it stands on.
const PROPS := {
	# to sit on
	"chair_good": {"size": Vector3(0.958, 1.111, 1.131), "seat": 0.394},
	"chair_arm": {"size": Vector3(0.82, 1.023, 0.987), "seat": 0.536},
	"chair_wood": {"size": Vector3(0.505, 0.998, 0.523), "seat": 0.462},
	"stool_wood": {"size": Vector3(0.308, 0.463, 0.325), "seat": 0.463},
	"stool_metal": {"size": Vector3(0.448, 0.458, 0.472), "seat": 0.454},
	"stool_high": {"size": Vector3(0.461, 1.023, 0.47), "seat": 0.701},
	"footstool": {"size": Vector3(0.637, 0.45, 0.497), "seat": 0.446},
	"sofa_day": {"size": Vector3(1.973, 1.015, 0.855), "box": Vector3(1.95, 0.55, 0.82), "seat": 0.462},
	"sofa_leather": {"size": Vector3(2.214, 0.923, 0.9), "box": Vector3(2.2, 0.8, 0.88), "seat": 0.548},
	"bench_back": {"size": Vector3(2.4, 0.867, 0.67), "seat": 0.45},
	"bench_flat": {"size": Vector3(1.84, 0.45, 0.6), "seat": 0.45},
	"cushion": {"size": Vector3(0.468, 0.369, 0.349), "how": "table"},
	# tables and cupboards
	"tea_table": {"size": Vector3(0.844, 0.53, 0.844), "tops": [0.529]},
	"table_low": {"size": Vector3(0.778, 0.498, 0.752), "tops": [0.494]},
	"table_long": {"size": Vector3(1.876, 0.748, 0.887), "tops": [0.748]},
	"nightstand": {"size": Vector3(0.479, 0.585, 0.483), "tops": [0.585]},
	"cabinet_blue": {"size": Vector3(0.837, 2.158, 0.607), "tops": [0.024, 0.402, 0.765, 0.98, 1.327, 1.591, 1.839, 2.061]},
	"cabinet_low": {"size": Vector3(1.327, 0.83, 0.575), "tops": [0.084, 0.327, 0.569, 0.83]},
	"cabinet_kitchen": {"size": Vector3(0.944, 0.934, 0.487), "tops": [0.722, 0.934]},
	"sideboard": {"size": Vector3(1.952, 0.626, 0.468), "tops": [0.158, 0.626]},
	"drawers": {"size": Vector3(1.336, 0.938, 0.553), "tops": [0.114, 0.932]},
	"desk_metal": {"size": Vector3(1.8, 0.764, 0.805), "tops": [0.764]},
	"shelf_worn": {"size": Vector3(1.209, 2.002, 0.36), "tops": [0.062, 0.104, 0.38, 0.651, 0.931, 1.238, 1.613, 2.001]},
	"shelf_metal": {"size": Vector3(0.915, 1.843, 0.48), "tops": [0.417, 0.893, 1.368, 1.843]},
	"shelf_wide": {"size": Vector3(1.998, 2.081, 0.469), "tops": [0.273, 0.59, 0.977, 1.576, 2.071]},
	"shelf_wall": {"size": Vector3(0.953, 1.914, 0.257), "tops": [0.129, 0.349, 0.608, 0.867, 1.126, 1.385, 1.644, 1.914]},
	"stove": {"size": Vector3(0.518, 0.884, 0.666), "tops": [0.113, 0.221, 0.377, 0.869]},
	# on tables and shelves
	"kettle": {"size": Vector3(0.249, 0.262, 0.214), "how": "table"},
	"teapot": {"size": Vector3(0.177, 0.177, 0.289), "how": "table"},
	"cup": {"size": Vector3(0.107, 0.067, 0.133), "how": "table"},
	"cup_tea": {"size": Vector3(0.107, 0.067, 0.133), "how": "table"},
	"cup_blue": {"size": Vector3(0.107, 0.067, 0.133), "how": "table"},
	"saucer": {"size": Vector3(0.149, 0.016, 0.149), "how": "table"},
	"plate": {"size": Vector3(0.215, 0.02, 0.215), "how": "table"},
	"pot_sugar": {"size": Vector3(0.102, 0.099, 0.142), "how": "table"},
	"tin": {"size": Vector3(0.087, 0.13, 0.087), "how": "table"},
	"tin_oil": {"size": Vector3(0.115, 0.205, 0.154), "how": "table"},
	"thermos": {"size": Vector3(0.139, 0.306, 0.1), "how": "table"},
	"pot": {"size": Vector3(0.286, 0.276, 0.286), "how": "table"},
	"pan": {"size": Vector3(0.191, 0.052, 0.449), "how": "table"},
	"jar": {"size": Vector3(0.196, 0.278, 0.197), "how": "table"},
	"jug": {"size": Vector3(0.153, 0.29, 0.153), "how": "table"},
	"books_row": {"size": Vector3(0.351, 0.258, 0.187), "how": "table"},
	"books_few": {"size": Vector3(0.231, 0.261, 0.176), "how": "table"},
	"books_pile": {"size": Vector3(0.266, 0.16, 0.194), "how": "table", "tops": [0.022, 0.062, 0.108, 0.159]},
	"radio": {"size": Vector3(0.394, 0.251, 0.327), "how": "table"},
	"scope": {"size": Vector3(0.451, 0.295, 0.225), "how": "table", "glow": 0.8},
	"frame_stand": {"size": Vector3(0.191, 0.237, 0.095), "how": "table"},
	"hat": {"size": Vector3(0.323, 0.124, 0.35), "how": "table"},
	"bowl": {"size": Vector3(0.176, 0.099, 0.168), "how": "table"},
	"bowl_fruit": {"size": Vector3(0.274, 0.174, 0.261), "how": "table"},
	"board": {"size": Vector3(0.382, 0.035, 0.21), "how": "table"},
	"pot_clay": {"size": Vector3(0.328, 0.186, 0.25), "how": "table"},
	# on the floor
	"clock": {"size": Vector3(0.626, 2.191, 0.427)},
	"suitcase": {"size": Vector3(0.61, 0.5, 0.21), "tops": [0.025, 0.47]},
	"boots": {"size": Vector3(0.236, 0.343, 0.27), "both": true},
	"toolbox": {"size": Vector3(0.44, 0.245, 0.244)},
	"churn": {"size": Vector3(0.334, 0.488, 0.331)},
	"can_water": {"size": Vector3(0.4, 0.197, 0.252)},
	"clock_hour": {"size": Vector3(0.017, 0.089, 0.001), "low": -0.003, "how": "table", "both": true},
	"clock_minute": {"size": Vector3(0.011, 0.166, 0), "low": -0.013, "how": "table", "both": true},
	"rug": {"size": Vector3(2.7, 0.013, 1.9), "box": Vector3(0.01, 0.01, 0.01), "both": true, "cut": true},
	"rug_long": {"size": Vector3(2.4, 0.013, 0.8), "box": Vector3(0.01, 0.01, 0.01), "both": true, "cut": true},
	"doormat": {"size": Vector3(0.72, 0.016, 0.45), "box": Vector3(0.01, 0.01, 0.01)},
	"coat_stand": {"size": Vector3(0.495, 1.837, 0.43), "box": Vector3(0.35, 1.84, 0.35)},
	# on walls
	"frame_tall": {"size": Vector3(0.594, 0.841, 0.016), "low": -0.421, "how": "wall"},
	"frame_wide": {"size": Vector3(0.865, 0.575, 0.038), "low": -0.287, "how": "wall"},
	"frame_small": {"size": Vector3(0.297, 0.421, 0.008), "low": -0.21, "how": "wall"},
	"shelf_small": {"size": Vector3(0.562, 0.9, 0.228), "low": -0.45, "how": "wall"},
	"power_box": {"size": Vector3(0.392, 0.579, 0.12), "low": -0.289, "how": "wall"},
	"switch_box": {"size": Vector3(0.176, 1.862, 0.063), "low": -0.227, "how": "wall"},
	"camera": {"size": Vector3(0.17, 0.285, 0.554), "low": -0.143, "how": "wall"},
	"aircon": {"size": Vector3(0.8, 0.928, 0.374), "low": -0.464, "how": "wall"},
	"pipes": {"size": Vector3(0.577, 2.736, 0.308), "how": "foot"},
	"shutter": {"size": Vector3(1.188, 2.4, 0.3), "how": "foot"},
	"shutter_wide": {"size": Vector3(2.52, 2.406, 0.3), "how": "foot"},
	"awning": {"size": Vector3(2.5, 0.7, 1.261), "low": -0.7, "how": "wall", "both": true},
	# lamps
	"lamp_floor": {"size": Vector3(0.438, 1.64, 0.438), "box": Vector3(0.3, 1.64, 0.3), "bulb": Vector3(0, 1.45, 0), "both": true, "glow": 0.95},
	"lamp_shade": {"size": Vector3(0.536, 0.965, 0.536), "low": -0.965, "how": "hang", "bulb": Vector3(0, -0.94, 0), "both": true, "glow": 1.2},
	"lamp_works": {"size": Vector3(0.495, 0.976, 0.495), "low": -0.976, "how": "hang", "bulb": Vector3(0, -0.85, 0), "glow": 0.8},
	"lamp_globe": {"size": Vector3(0.397, 0.875, 0.396), "low": -0.875, "how": "hang", "bulb": Vector3(0, -0.72, 0), "glow": 0.7},
	"lamp_desk": {"size": Vector3(0.144, 0.643, 0.44), "how": "table", "bulb": Vector3(0, 0.565, 0.14), "glow": 1},
	"lamp_wall": {"size": Vector3(0.246, 0.387, 0.125), "low": -0.193, "how": "wall", "bulb": Vector3(0, 0, 0.09), "glow": 0.8},
	"lamp_tube": {"size": Vector3(1.323, 0.06, 0.085), "low": -0.06, "how": "hang", "bulb": Vector3(0, -0.06, 0), "glow": 1.6},
	"lamp_yard": {"size": Vector3(0.372, 0.611, 0.48), "low": -0.305, "how": "wall", "bulb": Vector3(0, -0.2, 0.28), "both": true, "glow": 0.8},
	"lamp_stand": {"size": Vector3(0.86, 1.906, 0.849), "bulb": Vector3(-0.05, 1.8, 0.06), "glow": 1.6},
	"lamp_lantern": {"size": Vector3(0.134, 0.323, 0.106), "how": "table", "bulb": Vector3(0, 0.12, 0), "glow": 1.2},
	"lamp_street": {"size": Vector3(0.3, 4.38, 1.44), "box": Vector3(0.32, 4.4, 0.32), "bulb": Vector3(0, 4.2, 0.99), "glow": 1.8},
	# plants
	"plant_big": {"size": Vector3(0.701, 0.841, 0.656), "box": Vector3(0.48, 0.84, 0.48), "both": true},
	"plant_small": {"size": Vector3(0.168, 0.267, 0.184), "how": "table", "both": true},
	"plant_tall": {"size": Vector3(1.054, 2.202, 0.997), "box": Vector3(0.46, 2.2, 0.46), "both": true},
	"plant_mid": {"size": Vector3(0.828, 1.277, 0.785), "box": Vector3(0.46, 1.28, 0.46), "both": true},
	"planter": {"size": Vector3(1.438, 0.453, 0.513), "tops": [0.375]},
	"planter_green": {"size": Vector3(1.456, 0.809, 0.685), "box": Vector3(1.44, 0.6, 0.52), "both": true},
	# street and landing
	"trolley": {"size": Vector3(1.586, 1.552, 0.79), "box": Vector3(1.3, 1, 0.75)},
	"cart": {"size": Vector3(1.082, 0.819, 0.638), "tops": [0.167, 0.764]},
	"sign_wet": {"size": Vector3(0.3, 0.63, 0.359)},
	"bin": {"size": Vector3(0.613, 0.983, 0.528)},
	"bag": {"size": Vector3(0.528, 0.573, 0.463)},
	"box_card": {"size": Vector3(0.386, 0.342, 0.516)},
	"boxes_card": {"size": Vector3(1.087, 0.753, 0.643)},
	"crate_wood": {"size": Vector3(0.824, 0.349, 0.408), "tops": [0.334]},
	"crate_long": {"size": Vector3(1.242, 0.465, 0.52), "tops": [0.442]},
	"crate_old": {"size": Vector3(0.885, 0.331, 0.513), "tops": [0.315]},
	"crate_plastic": {"size": Vector3(0.505, 0.278, 0.278)},
	"crate_tote": {"size": Vector3(0.631, 0.419, 0.457)},
	"barrel": {"size": Vector3(0.563, 0.88, 0.563), "tops": [0.87]},
	"barrel_old": {"size": Vector3(0.634, 0.93, 0.639), "tops": [0.902]},
	# droids and port things (Dec 28; "as": it wears that one's pictures). The
	# fly_ ones hang in the air: "at" is their middle. A droid that goes about
	# is VetDroid's, out of its parts.
	"gonk": {"size": Vector3(0.392, 1.12, 0.519), "box": Vector3(0.45, 1.12, 0.52), "glow": 1.4},
	"gonk_body": {"size": Vector3(0.392, 0.876, 0.519), "low": 0.244, "as": "gonk", "glow": 1.4},
	"gonk_leg_l": {"size": Vector3(0.139, 0.257, 0.263), "as": "gonk"},
	"gonk_leg_r": {"size": Vector3(0.139, 0.257, 0.263), "as": "gonk"},
	"astromech": {"size": Vector3(0.7, 1.06, 0.658), "glow": 1.2},
	"astromech_body": {"size": Vector3(0.7, 0.765, 0.658), "as": "astromech", "glow": 1.2},
	"astromech_head": {"size": Vector3(0.616, 0.367, 0.503), "low": 0.693, "as": "astromech", "glow": 1.2},
	"astromech_b": {"size": Vector3(0.728, 1.04, 0.589)},
	"pit_droid": {"size": Vector3(0.399, 1.19, 0.363)},
	"mouse_droid": {"size": Vector3(0.167, 0.27, 0.436)},
	"vaporator": {"size": Vector3(0.925, 5.086, 0.924), "box": Vector3(0.6, 5.0, 0.6)},
	"barrel_grey": {"size": Vector3(0.514, 0.92, 0.514), "tops": [0.9]},
	"barrel_rust": {"size": Vector3(0.462, 0.62, 0.462), "tops": [0.61]},
	"crate_orange": {"size": Vector3(0.646, 0.62, 0.646), "tops": [0.62]},
	"cooler": {"size": Vector3(0.817, 0.86, 0.826), "tops": [0.86], "glow": 1.2},
	"fly_car": {"size": Vector3(4.722, 1.251, 5.6), "low": -0.625, "how": "fly", "both": true, "glow": 2.4},
	"fly_car_b": {"size": Vector3(2.21, 1.061, 6.2), "low": -0.532, "how": "fly", "both": true, "glow": 2.4},
	"fly_truck": {"size": Vector3(2.957, 3.2, 9.6), "low": -1.985, "how": "fly"},
	"fly_bus": {"size": Vector3(4.072, 2.313, 9.0), "low": -1.105, "how": "fly", "glow": 2.0},
	"gas_bottle": {"size": Vector3(0.337, 0.554, 0.337)},
	"jerrycan": {"size": Vector3(0.35, 0.455, 0.172)},
	"jerry_clean": {"size": Vector3(0.219, 0.3, 0.106)},
	"broom": {"size": Vector3(0.489, 1.453, 0.113)},
	"bucket": {"size": Vector3(0.33, 0.495, 0.308)},
	"basket": {"size": Vector3(0.44, 0.135, 0.337)},
	"ladder": {"size": Vector3(0.649, 1.808, 1.039)},
	"hand_truck": {"size": Vector3(0.546, 1.29, 0.633)},
	"generator": {"size": Vector3(0.818, 0.577, 0.564)},
	"wheelchair": {"size": Vector3(0.824, 1.103, 1.089), "seat": 0.556},
	"barrier": {"size": Vector3(1.564, 1.111, 0.437)},
	"table_fold": {"size": Vector3(0.692, 0.726, 0.692), "tops": [0.725]},
	"chair_fold": {"size": Vector3(0.491, 0.858, 0.612), "seat": 0.392},
	# hanging and pipes
	"duct": {"size": Vector3(0.663, 0.513, 1.81), "low": -0.513, "how": "hang"},
	# speeders, crystals, the cart, lift doors, the mast (sketchfab)
	"speeder_a": {"size": Vector3(2.214, 1.273, 3.73), "box": Vector3(2.1, 1.1, 3.6)},
	"speeder_b": {"size": Vector3(1.262, 1.128, 3.64), "box": Vector3(1.26, 1.1, 3.6)},
	"speeder_c": {"size": Vector3(1.262, 1.277, 3.73), "box": Vector3(1.26, 1.1, 3.6)},
	"speeder_d": {"size": Vector3(2.652, 1.005, 3.303), "box": Vector3(2.5, 1, 3.3)},
	"speeder_e": {"size": Vector3(2.214, 1.005, 3.327), "box": Vector3(2.1, 1, 3.3)},
	"speeder_f": {"size": Vector3(2.652, 1.128, 3.64), "box": Vector3(2.5, 1.1, 3.6)},
	"speeder_bike": {"size": Vector3(0.85, 1.315, 3.785), "box": Vector3(0.8, 1.1, 3.7), "seat": 0.8},
	"food_cart": {"size": Vector3(2.241, 2.36, 1.614), "box": Vector3(2, 2.3, 1), "tops": [0.98], "bulb": Vector3(0.05, 1.87, 0), "glow": 2.2},
	"crystal_a": {"size": Vector3(0.957, 0.55, 0.639), "glow": 1.3},
	"crystal_b": {"size": Vector3(1.637, 1.85, 2.365), "glow": 1.3},
	"crystal_c": {"size": Vector3(2.508, 4, 2.748), "box": Vector3(1.9, 4, 2), "glow": 1.3},
	"crystal_far": {"size": Vector3(2.508, 3.994, 2.748), "box": Vector3(1.9, 4, 2), "glow": 1.3},
	"lift_frame": {"size": Vector3(2.177, 2.643, 0.36), "how": "foot", "back": 0.23},
	"lift_door_l": {"size": Vector3(0.799, 2.281, 0.055), "low": 0.012},
	"lift_door_r": {"size": Vector3(0.799, 2.281, 0.055), "low": 0.012},
	"mast_head": {"size": Vector3(1.091, 6.117, 2.023), "bulb": Vector3(-0.03, 6.06, 0.23), "glow": 1.5},
	"mast": {"size": Vector3(11.3, 24.246, 6), "low": -0.01, "box": Vector3(0.01, 0.01, 0.01), "tops": [17.12], "bulb": Vector3(-0.04, 24.2, 0.27), "glow": 1.5},
}

static var _mesh := {}
static var _dark := {}


## Put one up. With the wrong name you get a box, and a word in the log.
static func put(up: Node3D, name: String, at: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var n: Node3D
	if name == "clock":
		n = _clock()
	else:
		n = MeshInstance3D.new()
		(n as MeshInstance3D).mesh = mesh_of(name)
	n.name = name.to_pascal_case()
	up.add_child(n, true)
	n.position = at
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * scale
	return n


## Things on top of something: put_on(self, "cup", table, "tea_table", Vector2(0.1, 0.2)).
## where: x and z from its middle, turned with it. top: which of its heights
## from below (-1: the highest).
static func put_on(up: Node3D, name: String, under: Node3D, under_name: String, where := Vector2.ZERO, yaw := 0.0, top := -1, scale := 1.0) -> Node3D:
	var all := tops_of(under_name)
	var y: float = all[top] if not all.is_empty() else box_of(under_name).y
	var at := under.transform * Vector3(where.x, y, where.y)
	return put(up, name, at, under.rotation_degrees.y + yaw, scale)


## How big it is, for collision: width, height, depth.
static func box_of(name: String) -> Vector3:
	var d: Dictionary = PROPS.get(name, {})
	return d.get("box", d.get("size", Vector3.ONE * 0.5))


## Its real size.
static func size_of(name: String) -> Vector3:
	return (PROPS.get(name, {}) as Dictionary).get("size", Vector3.ONE * 0.5)


## Put it up and make it solid for whoever walks there.
static func put_solid(place: LivePlace, up: Node3D, name: String, at: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var size := box_of(name) * scale
	var mid := at
	if (PROPS.get(name, {}) as Dictionary).get("how", "floor") in ["foot", "wall"]:
		mid += Basis(Vector3.UP, deg_to_rad(yaw)).z * (size.z * 0.5 - float(PROPS[name].get("back", 0.0)) * scale)
	place.solid(mid, size, yaw)
	return put(up, name, at, yaw, scale)


## The heights something can stand on, from below.
static func tops_of(name: String) -> Array:
	return (PROPS.get(name, {}) as Dictionary).get("tops", [])


## How high you sit on it.
static func seat_of(name: String) -> float:
	return (PROPS.get(name, {}) as Dictionary).get("seat", 0.45)


## The middle of its lamp, from where it stands or hangs.
static func bulb_of(name: String) -> Vector3:
	return (PROPS.get(name, {}) as Dictionary).get("bulb", Vector3.ZERO)


static func names() -> Array:
	return PROPS.keys()


## Its light goes out (before you weld).
static func off(n: Node3D) -> void:
	var mi := n as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if m == null or not m.emission_enabled:
		return
	if not _dark.has(m):
		var d := m.duplicate() as StandardMaterial3D
		d.emission_enabled = false
		d.albedo_color = Color(0.45, 0.47, 0.5)
		_dark[m] = d
	mi.material_override = _dark[m]


## The clock's hands. Ten hours to a round here, and fifty minutes.
static func clock_at(n: Node3D, hours: float) -> void:
	var h := n.get_node_or_null("Hour") as Node3D
	var m := n.get_node_or_null("Minute") as Node3D
	if h != null and m != null:
		h.rotation.z = -TAU * fposmod(hours, 10.0) / 10.0
		m.rotation.z = -TAU * fposmod(hours, 1.0)


static func _clock() -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = mesh_of("clock")
	body.name = "Case"
	n.add_child(body)
	for p in [["Hour", "clock_hour", 0.0935], ["Minute", "clock_minute", 0.0965]]:
		var h := MeshInstance3D.new()
		h.mesh = mesh_of(p[1])
		h.name = p[0]
		h.position = Vector3(-0.0058, 1.7307, p[2])
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_to_group("loose")
		n.add_child(h)
	clock_at(n, 7.3)
	return n


static func mesh_of(name: String) -> Mesh:
	if _mesh.has(name):
		return _mesh[name]
	var d: Dictionary = PROPS.get(name, {})
	var file := DIR + name + ".glb"
	var out: Mesh = null
	if not d.is_empty() and ResourceLoader.exists(file):
		var s := (load(file) as PackedScene).instantiate()
		for mi in s.find_children("*", "MeshInstance3D", true, false):
			out = (mi as MeshInstance3D).mesh
		s.free()
	if out == null:
		push_warning("VetProps: no %s" % name)
		var b := BoxMesh.new()
		b.size = box_of(name)
		var a := ArrayMesh.new()
		var st := SurfaceTool.new()
		st.append_from(b, 0, Transform3D(Basis(), Vector3(0, b.size.y * 0.5, 0)))
		st.commit(a)
		a.surface_set_material(0, VetKit.worn(Color("5b6470")))
		out = a
	else:
		out.surface_set_material(0, _paint(name, d))
	_mesh[name] = out
	return out


static func _paint(name: String, d: Dictionary) -> Material:
	var m := StandardMaterial3D.new()
	name = d.get("as", name)
	m.albedo_texture = _pic(name, "a")
	m.normal_enabled = true
	m.normal_texture = _pic(name, "n")
	var o := _pic(name, "o")
	m.ao_enabled = true
	m.ao_texture = o
	m.ao_light_affect = 0.35
	m.roughness_texture = o
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = o
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic_specular = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if d.has("glow"):
		m.emission_enabled = true
		m.emission_texture = _pic(name, "g")
		m.emission_energy_multiplier = d.glow
	if d.has("both"):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if d.has("cut"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
	return m


static func _pic(name: String, which: String) -> Texture2D:
	var f := "%s%s_%s.webp" % [DIR, name, which]
	return load(f) as Texture2D if ResourceLoader.exists(f) else null
