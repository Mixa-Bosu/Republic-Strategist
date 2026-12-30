class_name Terrain
extends RefCounted
## Builds a 3D battlefield for a planet: rolling ground, rocks for cover,
## tall spires for walls and scenery around the edges. All procedural, so
## every battle looks a little different.

## Colours and scenery per planet. "tall" is the shape used for walls and scenery.
const BIOMES := {
	"geonosis": {"ground": ["a8552e", "c7743f", "8a3f22"], "rock": "9b4a2a", "sky": "c98a5a", "horizon": "e8a872", "sun": "ffd2a0", "tall": "spire"},
	"christophsis": {"ground": ["5d6b7a", "7c8b99", "4a5561"], "rock": "7fd4ff", "sky": "1b2a44", "horizon": "6c87a8", "sun": "d8ecff", "tall": "crystal"},
	"felucia": {"ground": ["3f6b2a", "5d8a35", "2c4f22"], "rock": "b5557a", "sky": "6aa36a", "horizon": "c9e29b", "sun": "fff2c0", "tall": "tree"},
	"kashyyyk": {"ground": ["4e5a2c", "6b7438", "3a4220"], "rock": "6b5640", "sky": "8fb3c4", "horizon": "c7d9c0", "sun": "fff0d0", "tall": "tree"},
	"mygeeto": {"ground": ["cfe3ef", "e9f3f8", "aac6d6"], "rock": "7fa8c4", "sky": "9fb7c9", "horizon": "e6eef4", "sun": "ffffff", "tall": "crystal", "cold": true},
	"ryloth": {"ground": ["b8a06a", "d1bb85", "8f7a4c"], "rock": "8a7550", "sky": "d9b47a", "horizon": "f0dcaa", "sun": "fff0c8", "tall": "spire"},
	"umbara": {"ground": ["2a2536", "3a3350", "1c1926"], "rock": "4a4066", "sky": "0c0a14", "horizon": "2c2440", "sun": "9a8cff", "tall": "crystal"},
	"utapau": {"ground": ["9c8c74", "b5a68c", "7a6c58"], "rock": "8a7a62", "sky": "b8a688", "horizon": "dccaa8", "sun": "fff0d8", "tall": "spire"},
	"kamino": {"ground": ["3c4650", "56626c", "2c343c"], "rock": "6d7780", "sky": "3a444e", "horizon": "7a8692", "sun": "c8d6e4", "tall": "block"},
	"ship": {"ground": ["3a3f47", "454b55", "2c3036"], "rock": "6b7480", "sky": "05070c", "horizon": "141a24", "sun": "c8d4ff", "tall": "block", "indoor": true},
	# Worlds of their own among the red ones.
	"mustafar": {"ground": ["2a2422", "3a302c", "191514"], "rock": "3a2e2a", "sky": "3a1510", "horizon": "8a3a20", "sun": "ffb084", "tall": "spire"},
	"tatooine": {"ground": ["c8aa78", "dcc090", "a08458"], "rock": "a88a62", "sky": "a9bccb", "horizon": "e8d4ac", "sun": "fff0c8", "tall": "spire"},
	"coruscant": {"ground": ["4a4f57", "5d636c", "3a3e44"], "rock": "6e747d", "sky": "c98a5a", "horizon": "f0b27a", "sun": "ffe0b0", "tall": "block"},
	"mimban": {"ground": ["4a4034", "5c5142", "342c24"], "rock": "5a5044", "sky": "8c8c86", "horizon": "9a968a", "sun": "e4e0d4", "tall": "stump"},
	# The droid outpost in the canyons of Anaxes (the 5th Fleet opening).
	"outpost": {"ground": ["7d6c5a", "93816b", "5f5245"], "rock": "857462", "sky": "a9b4bc", "horizon": "e0d6c4", "sun": "fff0d8", "tall": "block"},
}

## How each world is dressed with the environment packs (see EnvProps).
## tint: the scanned rocks' colour for that world; cover: scanned rocks or the
## sci-fi kit's crates; pillars: tall cover is a standing rock; plants / trees:
## what grows there. The sky and the light are MapLook's, the far country and
## the landmarks MapLand's.
## From the Sketchfab packs: base = how many Fort Sunfire buildings stand around
## the field (on levelled ground), pylon = the odds of the Moss comms mast on
## the skyline, lab = Kamino's cloning tanks and lab consoles, cafe = the
## Genesis kitchen's benches and tables as city cover.
const DRESS := {
	"geonosis": {"tint": "f0a070", "cover": "rock", "pillars": true, "plants": [], "base": 4, "pylon": 0.5},
	"mustafar": {"tint": "6a5a54", "cover": "rock", "pillars": true, "plants": [], "base": 3, "pylon": 0.5},
	"tatooine": {"tint": "f0dcb8", "cover": "rock", "pillars": true, "plants": ["succulent"], "base": 3, "pylon": 0.3},
	"ryloth": {"tint": "f4e2bc", "cover": "rock", "pillars": true, "plants": ["succulent", "shrub"], "base": 3, "pylon": 0.35},
	"utapau": {"tint": "e8dcc4", "cover": "rock", "pillars": true, "plants": ["succulent"], "base": 3, "pylon": 0.4},
	"kashyyyk": {"tint": "c8c4b4", "cover": "rock", "plants": ["shrub", "pine_roots"], "base": 2, "pylon": 0.25},
	"felucia": {"tint": "b8c8b0", "cover": "rock", "plants": ["shrub"], "base": 2, "pylon": 0.25},
	"christophsis": {"tint": "b8c4dc", "cover": "rock", "plants": [], "base": 3, "pylon": 0.5},
	"mygeeto": {"tint": "f0f6ff", "cover": "rock", "plants": [], "base": 3, "pylon": 0.5},
	"umbara": {"tint": "9a90b4", "cover": "rock", "plants": [], "base": 3, "pylon": 0.5},
	"mimban": {"tint": "8a7f70", "cover": "rock", "plants": [], "base": 0, "pylon": 0.0},
	"kamino": {"cover": "kit", "lab": true},
	"coruscant": {"cover": "kit", "cafe": true},
	"ship": {"cover": "kit"},
	"outpost": {"tint": "d8c8b0", "cover": "kit", "plants": ["shrub", "succulent"], "base": 4, "pylon": 1.0},
}

## Ground textures per world: the Poly Haven sets in assets/ground, mixed by
## scripts/battle/ground.gdshader. Each layer is [texture, metres per tile,
## colour multiplier, desaturate 0-1], and for the patch an optional angle in
## radians (Mygeeto's snow ruts).
## base: the battlefield. patch: blended in by a slow noise ("patches" = how
## much of the field). slope: steep ground and the hills ("hills" = how rocky
## the far hills get). "wet": rain-soaked, darker and glossier (Kamino).
## path: the worn track that winds across the field, see path_z.
## Ship decks keep the painted deck plating.
const GROUND := {
	"geonosis": {"base": ["gravelly_sand", 7.0, "ffe8d4", 0.0], "patch": ["mud_cracked_dry_03", 5.0, "c49070", 0.45], "slope": ["rocky_terrain", 10.0, "f0b090", 0.8], "path": ["dirt_floor", 4.0, "a87c5c", 0.1], "patches": 0.42, "hills": 0.85},
	"outpost": {"base": ["gravelly_sand", 7.0, "ffffff", 0.0], "patch": ["mud_cracked_dry_03", 5.0, "dcc4a8", 0.55], "slope": ["rocky_terrain", 10.0, "f0dcc8", 0.6], "path": ["muddy_tracks", 4.0, "ffe8d0", 0.35], "patches": 0.36, "hills": 0.8},
	"ryloth": {"base": ["dense_sand", 7.0, "fff0c8", 0.0], "patch": ["gravelly_sand", 7.0, "fff0d0", 0.3], "slope": ["rocky_terrain", 10.0, "f8dcb0", 0.65], "path": ["dirt_floor", 4.0, "b4b09c", 0.15], "patches": 0.35, "hills": 0.8},
	"utapau": {"base": ["dense_sand", 7.0, "f4ece0", 0.15], "patch": ["coral_mud_01", 7.0, "c8c0b0", 0.4], "slope": ["rocky_terrain", 10.0, "e8dccc", 0.75], "path": ["dirt_floor", 4.0, "a8a498", 0.4], "patches": 0.33, "hills": 0.85},
	"kashyyyk": {"base": ["forest_leaves_02", 5.0, "ccccac", 0.15], "patch": ["grass_ground", 6.0, "ffffff", 0.0], "slope": ["rocky_terrain", 10.0, "ffffff", 0.1], "path": ["muddy_tracks", 4.0, "a8a08c", 0.45], "patches": 0.5, "hills": 0.55},
	"felucia": {"base": ["rocky_terrain_02", 7.0, "e0f8d0", 0.0], "patch": ["brown_mud_03", 5.0, "b0b088", 0.0], "slope": ["rocky_terrain", 10.0, "e8d8e8", 0.2], "path": ["muddy_tracks", 4.0, "a89c80", 0.3], "patches": 0.4, "hills": 0.5},
	"christophsis": {"base": ["rock058", 6.0, "b0bcd8", 0.3], "patch": ["gravelly_sand", 7.0, "9aa8c0", 0.9], "slope": ["rock058", 9.0, "98a8c8", 0.4], "path": ["gravelly_sand", 4.0, "8c98b0", 0.9], "patches": 0.35, "hills": 0.7},
	"umbara": {"base": ["ground031", 5.0, "6c6488", 0.7], "patch": ["rocky_terrain_02", 7.0, "8a84b0", 0.85], "slope": ["dark_rock", 9.0, "e0d4ff", 0.5], "path": ["dirt_floor", 4.0, "7c789c", 0.8], "patches": 0.4, "hills": 0.8},
	"mustafar": {"base": ["rock035", 7.0, "fff0e8", 0.55], "patch": ["mud_cracked_dry_03", 5.0, "544c4a", 0.8], "slope": ["dark_rock", 10.0, "a89890", 0.6], "path": ["tarred_gravel", 4.0, "a89c98", 0.5], "patches": 0.45, "hills": 0.8, "lava": 1.0},
	"tatooine": {"base": ["dense_sand", 8.0, "fff0d0", 0.0], "patch": ["mud_cracked_dry_03", 5.0, "c8b894", 0.1], "slope": ["rocky_terrain", 11.0, "f4dcb8", 0.6], "path": ["dirt_floor", 4.0, "b4b4a4", 0.15], "patches": 0.3, "hills": 0.6},
	"mimban": {"base": ["brown_mud_02", 5.0, "fff0dc", 0.0], "patch": ["brown_mud_03", 5.0, "dccab4", 0.1], "slope": ["brown_mud_rocks_01", 5.0, "d8ccbc", 0.15], "path": ["muddy_tracks", 4.0, "d0e0dc", 0.55], "patches": 0.45, "hills": 0.35, "mire": 1.0},
	# The cities: Kamino's rain-soaked platforms, Coruscant's streets.
	"kamino": {"base": ["concrete_floor_damaged_01", 9.0, "f4faff", 0.75], "patch": ["dirty_concrete", 9.0, "b4bcc4", 0.85], "slope": ["concrete_slab_wall", 9.0, "d8e0ec", 0.3], "patches": 0.3, "hills": 0.9, "wet": 0.6, "paving": 2},
	"coruscant": {"base": ["concrete_floor_damaged_01", 8.0, "e4e8f4", 0.6], "patch": ["hangar_concrete_floor", 6.0, "ffffff", 0.7], "slope": ["concrete_wall_006", 9.0, "e8e8e8", 0.3], "patches": 0.3, "hills": 0.9, "wet": 0.2, "paving": 1},
	"mygeeto": {"base": ["snow_02", 7.0, "f4f8ff", 0.0], "patch": ["ice003", 7.0, "d8e4f4", 0.55], "slope": ["snow_field_aerial", 24.0, "ffffff", 0.0], "path": ["snow013", 4.0, "e8eef8", 0.0], "patches": 0.24, "hills": 0.9},
}
## Two shades of each world's ground (they come and go over the field, as
## multipliers) and what gathers against rocks and walls: its colour over the
## ground's own lightness, and how thick it lies (0-1).
const SHADES := {
	"geonosis": {"tones": ["f0c4b0", "ffecd4"], "lift": [0.95, 1.35], "drift": "f4c4a0", "thick": 0.75},
	"outpost": {"tones": ["e8dcd0", "fff2da"], "lift": [0.95, 1.2], "drift": "f4dcb8", "thick": 0.7},
	"ryloth": {"tones": ["ecdcd0", "fff4e0"], "lift": [0.95, 1.25], "drift": "ffe8c0", "thick": 0.75},
	"utapau": {"tones": ["dcd8d8", "fff4e0"], "lift": [0.95, 1.2], "drift": "f4e8d4", "thick": 0.7},
	"tatooine": {"tones": ["f4dcc0", "fff8e4"], "lift": [0.95, 1.15], "drift": "fff0cc", "thick": 0.85},
	"kashyyyk": {"tones": ["f0d8b4", "d4f0b0"], "lift": [1.05, 1.5], "drift": "c8ac84", "thick": 0.65},
	"felucia": {"tones": ["f0d8c8", "d8ffb8"], "lift": [0.95, 1.35], "drift": "b8a888", "thick": 0.6},
	"christophsis": {"tones": ["c0d0f0", "f4eeec"], "lift": [1.4, 2.1], "drift": "c8d4e8", "thick": 0.6},
	"umbara": {"tones": ["c4b8e4", "d4e4e4"], "lift": [1.25, 1.9], "drift": "a8a4d8", "thick": 0.6},
	"mustafar": {"tones": ["e4d0cc", "e4e8f0"], "lift": [1.3, 2.2], "drift": "b8b0b0", "thick": 0.7},
	"mygeeto": {"tones": ["d4e2fa", "ffffff"], "lift": [1.25, 1.55], "drift": "f8fbff", "thick": 0.9},
	"coruscant": {"tones": ["d4dcf0", "fff8f0"], "lift": [1.3, 1.65], "drift": "8c8478", "thick": 0.3},
	"mimban": {"tones": ["d8ccc0", "f0ecdc"], "lift": [0.8, 1.1], "drift": "6a5c4a", "thick": 0.5},
	"kamino": {"tones": ["d8e6f4", "ffffff"], "lift": [1.75, 2.05], "drift": "788088", "thick": 0.15},
}
const GROUND_DIR := "res://assets/ground/"

const SIZE := 90.0        # metres across
const RES := 90           # grid steps across


static func biome(planet_id: String) -> Dictionary:
	return BIOMES[biome_key(planet_id)]


static func biome_key(planet_id: String) -> String:
	if BIOMES.has(planet_id):
		return planet_id
	var k := Galaxy.biome_of(planet_id)
	return k if BIOMES.has(k) else "geonosis"


static func dress(planet_id: String) -> Dictionary:
	return DRESS.get(biome_key(planet_id), {})


## Height of the ground at a point, down in a trench or a shell hole too
## (Trenches; land() is what it would be without them).
static func height(noise: FastNoiseLite, x: float, z: float, flat: Vector2) -> float:
	var h := land(noise, x, z, flat)
	if noise.has_meta("trenches"):
		h += (noise.get_meta("trenches") as Trenches).delta(x, z)
	return h


## Height of the land at a point. The battle area (inside flat_radius) stays
## gentle so troopers stand level; it gets hilly further out.
static func land(noise: FastNoiseLite, x: float, z: float, flat: Vector2) -> float:
	if noise.has_meta("indoor"):
		return 0.0
	var d := out(noise, x, z, flat)
	var hills := smoothstep(1.0, 2.2, d) * float(noise.get_meta("hills", 1.0))
	var h := noise.get_noise_2d(x, z) * (0.25 + hills * 9.0) + hills * 2.5
	if noise.has_meta("pads"):
		# Level ground under the buildings around the field: each pad is
		# {c: centre, half: half size, level}, eased into the hills.
		for p in noise.get_meta("pads"):
			var q := Vector2(absf(x - p.c.x), absf(z - p.c.y)) - Vector2(p.half)
			var w := 1.0 - smoothstep(0.0, float(p.get("ease", 5.0)), maxf(q.x, q.y))
			if w > 0.0:
				h = lerpf(h, float(p.level), w)
	# The hills men fight from on a mission's field (FieldMap).
	if noise.has_meta("mounds"):
		h += mound(noise, x, z) * FieldMap.HILL_UP
	if noise.has_meta("mire"):
		# Flooded low ground is a hand deep and full of humps, never a lake.
		var hump := 0.13 * sin(x * 1.9 + 1.3 * sin(z * 0.8)) * sin(z * 1.6 + 1.1 * sin(x * 0.7)) + 0.10 * sin(x * 0.73 + z * 0.51)
		var bed := -0.13 + hump
		if h < bed + 0.1:
			h = lerpf(bed, h, 0.12) if h < bed else lerpf(bed, h, 0.12 + 0.88 * smoothstep(0.0, 0.1, h - bed))
	return h


## How far out a point lies: up to 1 it is still the battle area. (One that goes
## on further to the east than to the west has the "east" of it in metres.)
static func out(noise: FastNoiseLite, x: float, z: float, flat: Vector2) -> float:
	var wide: float = noise.get_meta("east") if x > 0.0 and noise.has_meta("east") else flat.x
	return Vector2(absf(x) / wide, absf(z) / flat.y).length()


## How far up a hill of the field this spot lies: 0 on the flat, 1 on top.
static func mound(noise: FastNoiseLite, x: float, z: float) -> float:
	var up := 0.0
	for m in noise.get_meta("mounds", []):
		up = maxf(up, FieldMap.rise(m, Vector2(x, z)))
	return up


## The track across a battlefield: where it runs at x (metres). It winds from
## the clones' end to the droids' and on into the hills.
static func path_z(noise: FastNoiseLite, x: float, flat: Vector2) -> float:
	var s := noise.seed * 0.37
	return flat.y * (0.34 * sin(x * 0.055 + s) + 0.13 * sin(x * 0.142 + s * 2.3)) + flat.y * 0.12 * sin(s * 5.1)


## key: the biome (BIOMES), which picks the ground textures (GROUND); spec: a
## row of its own instead (the streets of a town, CityView).
static func build_ground(noise: FastNoiseLite, flat: Vector2, b: Dictionary, key := "", spec := {}) -> MeshInstance3D:
	var g: Dictionary = {} if noise.has_meta("indoor") else (spec if not spec.is_empty() else ground_spec(key))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := SIZE / RES
	var cols: Array = b.ground.map(func(c): return Color(c))
	var tint := FastNoiseLite.new()
	tint.seed = noise.seed + 7
	tint.frequency = 0.08
	var patches := FastNoiseLite.new()
	patches.seed = noise.seed + 13
	patches.frequency = 0.06
	patches.fractal_octaves = 3
	# Where the corners lie: every metre, and close together along a trench's walls.
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var dug: Trenches = noise.get_meta("trenches") if noise.has_meta("trenches") else null
	if dug != null:
		xs = dug.lines(true, dug.span.x, step)
		zs = dug.lines(false, dug.span.y, step)
		dug.high = PackedFloat32Array()
	else:
		for i in RES + 1:
			xs.append(-SIZE / 2 + i * step)
		zs = xs
	for z in zs:
		for x in xs:
			var t := tint.get_noise_2d(x, z) * 0.5 + 0.5
			var h := height(noise, x, z, flat)
			if dug != null:
				dug.high.append(h)
			if not g.is_empty():
				# r: a slow light/dark wash; g: where the patch layer shows;
				# b: how rocky (the hills outside the battle area).
				var pn := patches.get_noise_2d(x, z) * 0.5 + 0.5
				var amount: float = g.get("patches", 0.4)
				var pw := smoothstep(1.0 - amount - 0.12, 1.0 - amount + 0.12, pn)
				var d := out(noise, x, z, flat)
				var hills := smoothstep(1.05, 2.0, d) * float(g.get("hills", 0.7)) * float(noise.get_meta("hills", 1.0))
				# The slopes of a hill on the field show some rock too.
				var up := mound(noise, x, z)
				hills = maxf(hills, up * (1.0 - up) * 1.7 * float(g.get("hills", 0.7)))
				hills = clampf(hills + (tint.get_noise_2d(z * 1.7, x * 1.7)) * 0.25 * hills, 0.0, 1.0)
				st.set_color(Color(lerpf(0.86, 1.08, t), pw, hills))
			else:
				if noise.has_meta("indoor"):
					# Deck plating: a grid of panels.
					t = 0.25 if (int(floor(x / 1.7)) + int(floor(z / 1.7))) % 2 == 0 else 0.6
				var col: Color = cols[0].lerp(cols[1], t)
				col = col.lerp(cols[2], clampf(h / 8.0, 0.0, 0.6))
				st.set_color(col)
			if g.has("path"):
				# How far along the track and how far off its middle.
				var pz := path_z(noise, x, flat)
				var lean := path_z(noise, x + 0.5, flat) - path_z(noise, x - 0.5, flat)
				st.set_uv2(Vector2((z - pz) / sqrt(1.0 + lean * lean), x))
			st.set_uv(Vector2(x, z) * 0.1)
			st.add_vertex(Vector3(x, h, z))
	var wide := xs.size()
	for iz in zs.size() - 1:
		for ix in wide - 1:
			var i := iz * wide + ix
			st.add_index(i)
			st.add_index(i + 1)
			st.add_index(i + wide)
			st.add_index(i + 1)
			st.add_index(i + wide + 1)
			st.add_index(i + wide)
	st.generate_normals()
	if not g.is_empty():
		st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	if not g.is_empty():
		m.material_override = ground_material(g, key)
		return m
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	if not noise.has_meta("indoor"):
		# Grit and pebbles: a fine noise in the colour and the normals, so
		# the ground doesn't look like flat paint.
		mat.albedo_texture = _grit(noise.seed, false)
		mat.normal_enabled = true
		mat.normal_texture = _grit(noise.seed, true)
		mat.normal_scale = 0.9
		mat.uv1_scale = Vector3(3.2, 3.2, 1)
	m.material_override = mat
	return m


## The ground texture set for a biome (see GROUND), or {} when the world has
## none or its textures are missing.
static func ground_spec(key: String) -> Dictionary:
	var g: Dictionary = GROUND.get(key, {})
	if g.is_empty():
		return {}
	for layer in ["base", "patch", "slope"] + (["path"] if g.has("path") else []):
		for part in ["albedo", "normal", "rh"]:
			if not ResourceLoader.exists("%s%s_%s.jpg" % [GROUND_DIR, g[layer][0], part]):
				return {}
	return g


static var _ground_mats := {}


static func _rgb(html: String) -> Vector3:
	var c := Color(html)
	return Vector3(c.r, c.g, c.b)


static func ground_material(g: Dictionary, world := "") -> ShaderMaterial:
	var key := world + str(g)
	if _ground_mats.has(key):
		return _ground_mats[key]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/battle/ground.gdshader")
	mat.set_shader_parameter("path_wide", 1.5 if g.has("path") else 0.0)
	for layer in ["base", "patch", "slope"] + (["path"] if g.has("path") else []):
		var l: Array = g[layer]
		for part in (["albedo", "normal"] if layer == "path" else ["albedo", "normal", "rh"]):
			mat.set_shader_parameter("%s_%s" % [layer, part], load("%s%s_%s.jpg" % [GROUND_DIR, l[0], part]))
		mat.set_shader_parameter(layer + "_size", float(l[1]))
		var c := Color(String(l[2]))
		mat.set_shader_parameter(layer + "_tint", Vector3(c.r, c.g, c.b))
		mat.set_shader_parameter(layer + "_desat", float(l[3]))
		if layer == "patch" and l.size() > 4:
			mat.set_shader_parameter("patch_angle", float(l[4]))
	var sh: Dictionary = SHADES.get(world, {})
	if not sh.is_empty():
		for i in 2:
			mat.set_shader_parameter(["tone_a", "tone_b"][i], _rgb(String(sh.tones[i])) * float(sh.lift[i]))
		mat.set_shader_parameter("drift", _rgb(String(sh.drift)) / maxf(_rgb(String(sh.drift)).dot(Vector3.ONE / 3.0), 0.01) * 1.12)
		mat.set_shader_parameter("drift_most", float(sh.thick))
	mat.set_shader_parameter("wet", float(g.get("wet", 0.0)))
	mat.set_shader_parameter("mire", float(g.get("mire", 0.0)))
	mat.set_shader_parameter("paving", int(g.get("paving", 0)))
	mat.set_shader_parameter("lava", float(g.get("lava", 0.0)))
	_ground_mats[key] = mat
	return mat


static var _grit_tex := {}


## A tiling grit texture: colour (light, around 0.8-1.05) or a normal map.
static func _grit(seed_v: int, normal: bool) -> Texture2D:
	var key := "n" if normal else "c"
	if _grit_tex.has(key):
		return _grit_tex[key]
	var n := FastNoiseLite.new()
	n.seed = 4242 + (1 if normal else 0)
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.045
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 5
	n.fractal_gain = 0.6
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	if normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	else:
		var g := Gradient.new()
		g.set_color(0, Color(0.74, 0.72, 0.70))
		g.set_color(1, Color(1.06, 1.05, 1.03))
		t.color_ramp = g
	_grit_tex[key] = t
	return t


## A lumpy boulder about knee-to-waist high: half cover.
static func make_rock(rng: RandomNumberGenerator, col: Color, size: float = 1.0) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 0.6
	sphere.height = 1.2
	sphere.radial_segments = 12
	sphere.rings = 8
	var mesh := _lumpy(sphere, rng, 0.25, Vector3(1.0, 0.75, 1.0) * size)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _rock_mat(col)
	m.rotation.y = rng.randf() * TAU
	return m


## Something tall: full cover that also blocks shots.
static func make_tall(kind: String, rng: RandomNumberGenerator, col: Color, h: float) -> Node3D:
	var root := Node3D.new()
	match kind:
		"crystal":
			for i in 3:
				var c := CylinderMesh.new()
				c.top_radius = 0.02
				c.bottom_radius = 0.35 * (1.0 - i * 0.2)
				c.height = h * (1.0 - i * 0.25)
				c.radial_segments = 6
				var m := MeshInstance3D.new()
				m.mesh = c
				m.position = Vector3(rng.randf_range(-0.4, 0.4), c.height * 0.45, rng.randf_range(-0.4, 0.4))
				m.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
				var mat := _rock_mat(col)
				mat.emission_enabled = true
				mat.emission = col
				mat.emission_energy_multiplier = 0.6
				mat.metallic = 0.3
				mat.roughness = 0.2
				m.material_override = mat
				root.add_child(m)
		"tree":
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.35
			trunk.bottom_radius = 0.6
			trunk.height = h
			var t := MeshInstance3D.new()
			t.mesh = _lumpy(trunk, rng, 0.12, Vector3.ONE)
			t.position.y = h / 2
			t.material_override = _rock_mat(col.darkened(0.2))
			root.add_child(t)
			var cap := SphereMesh.new()
			cap.radius = h * 0.35
			cap.height = h * 0.4
			var c := MeshInstance3D.new()
			c.mesh = _lumpy(cap, rng, 0.3, Vector3.ONE)
			c.position.y = h
			c.material_override = _rock_mat(col.lightened(0.15))
			root.add_child(c)
		"block":
			var b := BoxMesh.new()
			b.size = Vector3(1.3, h, 1.3)
			var m := MeshInstance3D.new()
			m.mesh = b
			m.position.y = h / 2
			m.material_override = _rock_mat(col)
			root.add_child(m)
			var top := BoxMesh.new()
			top.size = Vector3(1.5, 0.15, 1.5)
			var tm := MeshInstance3D.new()
			tm.mesh = top
			tm.position.y = h
			tm.material_override = _rock_mat(col.lightened(0.2))
			root.add_child(tm)
		_:  # Geonosis-style rock spire
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.15
			cyl.bottom_radius = 0.8
			cyl.height = h
			cyl.radial_segments = 10
			cyl.rings = 6
			var m := MeshInstance3D.new()
			m.mesh = _lumpy(cyl, rng, 0.3, Vector3.ONE)
			m.position.y = h / 2
			m.rotation.y = rng.randf() * TAU
			m.material_override = _rock_mat(col)
			root.add_child(m)
	return root


## The plain environment: aboard a ship, and outdoors only when a sky photo is
## missing (MapLook has the real ones).
static func make_environment(b: Dictionary) -> Environment:
	if b.get("indoor", false):
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(b.sky)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("8090b0")
		e.ambient_light_energy = 0.6
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.glow_enabled = true
		e.glow_intensity = 0.8
		return e
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(b.sky)
	sky_mat.sky_horizon_color = Color(b.horizon)
	sky_mat.ground_horizon_color = Color(b.horizon)
	sky_mat.ground_bottom_color = Color(b.ground[2])
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(b.sky).lerp(Color("8090a0"), 0.5)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(b.horizon).darkened(0.1)
	env.fog_density = 0.006
	env.glow_enabled = true
	env.glow_intensity = 0.6
	return env


## Pushes every vertex of a mesh in or out a little so it looks natural.
static func _lumpy(prim: PrimitiveMesh, rng: RandomNumberGenerator, amount: float, squash: Vector3) -> ArrayMesh:
	var arr := ArrayMesh.new()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, prim.get_mesh_arrays())
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(arr, 0)
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = 1.4
	for i in mdt.get_vertex_count():
		var v := mdt.get_vertex(i)
		var push := 1.0 + n.get_noise_3dv(v) * amount
		mdt.set_vertex(i, Vector3(v.x * push, v.y, v.z * push) * squash)
	var out := ArrayMesh.new()
	mdt.commit_to_surface(out)
	var st := SurfaceTool.new()
	st.create_from(out, 0)
	st.generate_normals()
	return st.commit()


static func _rock_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.95
	return m
