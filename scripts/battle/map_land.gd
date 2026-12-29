class_name MapLand
extends RefCounted
## The land around a ground battle: the country out to the horizon (mesas,
## mountains, forest hills, a city, the seas of Kamino), each world's landmarks
## (rock spires, crystals, Felucia's giant fungus, Kashyyyk's great trees,
## Umbara's lantern plants), and what lies about on the ground (grass, ferns,
## stones, driftwood). Shapes are built here and dressed by shaders; the small
## plants and stones are Poly Haven scans (assets/env/clutter, CC0).
## Nothing here is cover: it stands off the field, or lies too low to hide in.

## rock: [texture in assets/ground, metres per tile, tint, desaturate];
## level: how light that rock is (0-1).
## shape / high: the far country. spires: [style, how many, from, to metres].
## boulder, stone: the rocks on the field, where they are not the cliffs' own
## (as rock and level); settle, dust: how much lies on them (scan_rock.gdshader).
## clutter: [file, how many, smallest, biggest scale, where] with where =
## "all" (the field too) or "edge" (outside it); a tint as a sixth.
## The rest are scans in assets/env/nature:
## cliffs: [files, how many walls of them, tint ("" = they wear the world's own
## rock), biggest scale]: faces ten metres high and more round the back.
## grow: [file, or file:piece, how many, smallest, biggest scale, where, tint]:
## what is too big or too fine for the clutter.
## hero: [file, or file:piece, how many, smallest, biggest scale, tint]: arches,
## great trees, vents, always off the field.
## marks: [what (puddle, crack, pitted, stripes), how many, smallest, biggest
## size in metres]: what lies on the ground itself.
const WORLDS := {
	"geonosis": {"level": 0.36, "stone": 0.25, "boulder": ["cliff_side", 13.0, "f0a488", 0.0], "rock": ["cliff_side", 13.0, "ffd2b4", 0.0], "shape": "mesas", "high": 30.0, "spires": ["hoodoo", 15, 7.0, 24.0],
		"cliffs": [["cliff_red", "cliff_boulders", "cliff_strata_a"], 3, "", 1.45], "hero": [["rock_arch", 1, 2.2, 3.2, ""], ["vent", 5, 0.8, 1.8, ""]],
		"grow": [["tree_dead", 9, 0.7, 1.2, "edge", "c0a898"], ["low_columns", 10, 0.8, 1.5, "edge", "e8b098"]],
		"clutter": [["stones", 900, 0.8, 3.4, "all", "e8a888"], ["driftwood", 26, 0.8, 1.6, "edge", "d8b8a0"]]},
	"mustafar": {"level": 0.2, "stone": 0.17, "boulder": ["dark_rock", 11.0, "d8d0cc", 0.8], "rock": ["dark_rock", 11.0, "c0a89c", 0.5], "shape": "ridges", "high": 40.0, "spires": ["hoodoo", 12, 6.0, 20.0],
		"cliffs": [["cliff_face", "cliff_strata_b", "cliff_boulders"], 3, "", 1.3], "hero": [["vent", 9, 1.0, 3.0, ""], ["rock_arch", 1, 1.8, 2.6, ""]],
		"clutter": [["stones", 900, 0.9, 3.8, "all", "6a5c58"]]},
	"tatooine": {"level": 0.52, "stone": 0.44, "rock": ["marble_cliff_03", 15.0, "fff0d4", 0.3], "shape": "mesas", "high": 20.0, "spires": ["butte", 8, 5.0, 12.0],
		"cliffs": [["cliff_boulders", "cliff_face"], 2, "", 1.2], "hero": [["rock_arch", 1, 1.4, 2.0, ""], ["giant_shell", 1, 0.8, 1.1, "e8dcc8"]],
		"grow": [["tree_dead", 7, 0.6, 1.0, "edge", "d8ccb8"], ["dead_trunk", 6, 0.7, 1.2, "edge", "e0d4c0"], ["low_columns", 8, 0.8, 1.4, "edge", "f0dcb8"]],
		"clutter": [["stones", 700, 0.8, 3.2, "all", "f0dcb8"], ["bush", 30, 0.7, 1.4, "edge", "d8cc98"], ["driftwood", 14, 0.8, 1.5, "edge"]]},
	"ryloth": {"level": 0.5, "stone": 0.42, "rock": ["marble_cliff_03", 15.0, "ffe6c0", 0.35], "shape": "mesas", "high": 26.0, "spires": ["butte", 9, 5.0, 14.0],
		"cliffs": [["cliff_boulders", "cliff_strata_a", "cliff_strata_b"], 3, "", 1.3], "hero": [["rock_arch", 2, 1.7, 3.0, ""], ["rock_tree", 3, 0.9, 1.4, "f0ecc8"]],
		"grow": [["tree_quiver", 14, 0.9, 1.6, "edge", "f0e8d0"], ["tree_aloe", 20, 0.7, 1.4, "edge", "e8e0c8"], ["dead_trunk", 6, 0.7, 1.3, "edge"]],
		"clutter": [["stones", 800, 0.8, 3.4, "all", "f0dcb8"], ["bush", 90, 0.8, 1.9, "edge", "d8d0a0"], ["grass", 260, 0.6, 1.3, "all", "f0dc9c"], ["driftwood", 24, 0.8, 1.6, "edge"], ["branch", 24, 0.7, 1.2, "all"]]},
	"utapau": {"level": 0.5, "stone": 0.4, "rock": ["marble_cliff_03", 17.0, "f0e6d8", 0.6], "shape": "mesas", "high": 30.0, "spires": ["hoodoo", 11, 6.0, 18.0],
		"cliffs": [["cliff_strata_b", "cliff_strata_a", "cliff_boulders"], 3, "", 1.3], "hero": [["rock_arch", 2, 1.6, 3.2, ""], ["giant_shell", 2, 0.9, 1.5, "e8dcc8"]],
		"grow": [["tree_aloe", 14, 0.7, 1.3, "edge", "d8d4c0"], ["tree_dead", 7, 0.7, 1.1, "edge", "d0c8b8"], ["low_columns", 10, 0.8, 1.5, "edge", "e8dcc8"]],
		"clutter": [["stones", 900, 0.8, 3.6, "all", "e8dcc8"], ["bush", 40, 0.7, 1.5, "edge", "c8c0a0"], ["driftwood", 30, 0.8, 1.7, "edge"]]},
	"outpost": {"level": 0.44, "rock": ["marble_cliff_03", 15.0, "e8d4c0", 0.45], "shape": "mesas", "high": 34.0, "spires": ["butte", 9, 6.0, 16.0],
		"cliffs": [["cliff_red", "cliff_strata_a", "cliff_strata_b"], 3, "", 1.35], "hero": [["rock_arch", 1, 1.8, 2.8, ""]],
		"grow": [["tree_small", 7, 0.7, 1.1, "edge", "c8c090"], ["tree_dead", 8, 0.7, 1.2, "edge", "d0bca8"], ["low_columns", 8, 0.8, 1.4, "edge", "e8b898"]],
		"clutter": [["stones", 900, 0.8, 3.4, "all", "d8c8b4"], ["bush", 110, 0.8, 1.9, "edge", "b8bc94"], ["branch", 26, 0.7, 1.2, "all"], ["grass", 420, 0.7, 1.4, "all", "f0dca0"]]},
	"kashyyyk": {"level": 0.27, "stone": 0.33, "settle": 0.8, "boulder": ["rocky_terrain", 12.0, "d8dcd0", 0.8], "rock": ["bark_brown_02", 5.0, "e8d8c0", 0.15], "far": ["rocky_terrain", 12.0, "d8e0c0", 0.2], "shape": "hills", "high": 26.0, "spires": ["trunk", 13, 34.0, 52.0],
		"war": [7, 6, 2], "cliffs": [["cliff_grey_a", "cliff_grey_b", "cliff_plate"], 2, "b8bca0", 1.2], "hero": [["tree_great", 4, 0.8, 1.3, "d8e0b0"], ["roots:root_arch", 5, 1.0, 2.6, "c8c0a8"], ["roots:root_wall", 5, 0.9, 1.8, "c8c0a8"], ["root_bank", 6, 0.9, 1.6, "a8987c"]],
		"grow": [["fern_big:fern_tree", 26, 0.9, 1.9, "edge", "c0d498"], ["fern_big:fern_big", 60, 0.7, 1.3, "edge", "b8cc90"], ["fern_big:fern_mid", 60, 0.5, 0.9, "all", "b8cc90"], ["tree_jungle", 11, 0.9, 1.6, "edge", "c8d8a0"], ["tree_small", 9, 0.8, 1.5, "edge", "b8c890"]],
		"marks": [["puddle", 9, 1.6, 4.2]],
		"clutter": [["grass", 3600, 0.7, 1.7, "all", "e8f0b8"], ["fern", 230, 0.9, 1.9, "edge", "c8dca0"], ["stones", 260, 1.0, 3.4, "all", "a8a898"], ["log", 7, 1.2, 2.1, "edge"], ["branch", 60, 0.7, 1.4, "all"]]},
	"felucia": {"level": 0.36, "stone": 0.33, "settle": 0.85, "boulder": ["rocky_terrain", 11.0, "d0d8d0", 0.8], "rock": ["rocky_terrain", 11.0, "e0d8d0", 0.3], "shape": "hills", "high": 20.0, "fungus": 26,
		"war": [7, 6, 0], "cliffs": [["cliff_grey_b", "cliff_grey_a"], 1, "b8c8a8", 1.2], "hero": [["root_bank", 5, 0.9, 1.5, "9c8c78"], ["roots:root_arch", 3, 1.0, 2.2, "a8b898"]],
		"grow": [["fel_tree", 14, 0.9, 1.9, "edge"], ["fel_caladium", 26, 0.6, 1.5, "edge"], ["fel_orbifolia", 24, 0.7, 1.7, "edge", "d8d0e0"], ["fel_fleshy", 20, 0.4, 1.3, "edge"], ["fern_big:fern_mid", 40, 0.5, 1.0, "all", "b0dc98"], ["fern_big:fern_tree", 12, 1.0, 2.0, "edge", "b0e0a0"], ["tree_jungle", 5, 0.9, 1.4, "edge", "b8e0a0"]],
		"marks": [["puddle", 12, 1.6, 4.2]],
		"clutter": [["grass", 3200, 0.8, 1.9, "all", "d0f090"], ["broadleaf", 170, 1.0, 2.4, "edge", "c0f0a8"], ["fern", 160, 1.0, 2.2, "edge", "a8e890"], ["stones", 200, 1.0, 3.0, "all", "b8b0a8"]]},
	"mimban": {"level": 0.24, "stone": 0.2, "settle": 0.8, "boulder": ["rocky_terrain", 12.0, "b4aca0", 0.8], "rock": ["brown_mud_rocks_01", 8.0, "c8bcac", 0.3], "shape": "hills", "high": 12.0,
		"war": [16, 5, 5], "grow": [["dead_trunk", 12, 0.8, 1.5, "edge", "6a6054"]],
		"clutter": [["stones", 380, 0.8, 2.6, "all", "4e4c3e"], ["branch", 110, 0.7, 1.5, "all", "5a564a"], ["driftwood", 22, 0.8, 1.7, "all", "565246"], ["log", 6, 1.0, 1.8, "edge", "6a6054"]]},
	"christophsis": {"level": 0.32, "stone": 0.4, "rock": ["rocky_terrain", 12.0, "a8b8d8", 0.9], "shape": "ridges", "high": 18.0, "crystals": [30, 5.0, 17.0, 60, 18.0, 62.0],
		"crystal": ["0c3a66", "8fe4ff", 0.75], "cliffs": [["cliff_boulders", "cliff_strata_a", "cliff_strata_b"], 2, "", 1.25],
		"clutter": [["stones", 700, 0.9, 3.6, "all", "98a8c8"]]},
	"mygeeto": {"level": 0.46, "war": [12, 5, 3], "rock": ["rocky_terrain", 11.0, "a4b4cc", 0.9], "shape": "ridges", "high": 46.0, "crystals": [12, 4.0, 12.0, 26, 14.0, 44.0],
		"crystal": ["5e8fb8", "dcf4ff", 0.3], "cliffs": [["cliff_boulders", "cliff_strata_a", "cliff_strata_b"], 3, "", 1.25], "hero": [["rock_arch", 1, 1.8, 3.0, ""]],
		"clutter": [["stones", 500, 0.9, 3.4, "all", "c0ccd8"]]},
	"umbara": {"level": 0.18, "stone": 0.3, "rock": ["dark_rock", 9.0, "6a6684", 0.7], "shape": "ridges", "high": 30.0, "dim": 0.45, "spires": ["needle", 15, 8.0, 26.0], "lanterns": 90,
		"cliffs": [["cliff_boulders", "cliff_strata_a"], 2, "", 1.25], "hero": [["rock_arch", 1, 1.6, 2.4, ""]],
		"grow": [["umbara_aloe", 16, 0.8, 2.0, "edge"], ["umbara_caladium", 34, 0.5, 1.5, "edge"], ["tree_dead", 10, 0.8, 1.6, "edge", "383448"]],
		"marks": [["puddle", 10, 1.6, 4.2]],
		"clutter": [["stones", 700, 0.9, 3.6, "all", "8880a8"], ["fern", 90, 0.9, 1.8, "edge", "706cc0"]]},
	"coruscant": {"shape": "city", "war": [3, 12, 0], "clutter": [],
		"marks": [["crack", 16, 2.0, 4.5], ["pitted", 12, 1.2, 2.6], ["puddle", 11, 1.8, 4.5], ["stripes", 8, 3.5, 6.5]]},
	"kamino": {"shape": "sea", "war": [0, 9, 0], "clutter": [],
		"marks": [["puddle", 20, 2.0, 6.0], ["crack", 6, 2.0, 3.5], ["stripes", 10, 3.5, 6.5]]},
}

const EDGE := 45.0                       # half the near ground (Terrain.SIZE)
const REACH := 200.0
const DIR := "res://assets/env/clutter/"

static var _meshes := {}
static var _mats := {}


static func has(key: String) -> bool:
	return WORLDS.has(key)


## Do this world's hills stop being hills (a paved city, a sea platform)?
static func paved(key: String) -> bool:
	return String(WORLDS.get(key, {}).get("shape", "")) in ["city", "sea"]


## Everything round the field. inner: half the field's size; free: free.call(
## point, room) says whether something that wide may stand there; sun_yaw in
## degrees (what stands sunward casts no shadow, or the field would lie in
## the dark). town: the field lies in a town (CityView has the houses): only
## the far country and what stands beyond the last street.
static func build(root: Node3D, key: String, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, sun_yaw: float, town := false, laid := Callable()) -> void:
	var w: Dictionary = WORLDS.get(key, {})
	if w.is_empty():
		return
	var sun := Vector2(sin(deg_to_rad(sun_yaw)), cos(deg_to_rad(sun_yaw)))
	match String(w.shape):
		"city":
			_city(root, rng)
		"sea":
			_ocean(root, rng)
		_:
			root.add_child(_country(key, w, noise, flat))
	if town:
		return
	if w.has("spires"):
		_spires(root, key, w, noise, flat, inner, rng, free, sun)
	if w.has("crystals"):
		_crystals(root, w, noise, flat, inner, rng, free)
	if w.has("fungus"):
		_fungi(root, int(w.fungus), noise, flat, inner, rng, free, sun)
	if w.has("lanterns"):
		_lanterns(root, int(w.lanterns), noise, flat, inner, rng, free)
	if w.has("cliffs"):
		_cliffs(root, key, w.cliffs, noise, flat, rng, sun)
	for h in w.get("hero", []):
		_heroes(root, key, h, noise, flat, inner, rng, free, sun)
	for c in w.get("grow", []):
		_grow(root, c, noise, flat, inner, rng, free)
	for c in w.get("marks", []):
		_marks(root, c, noise, flat, inner, rng)
	for c in w.clutter:
		_scatter(root, c, noise, flat, inner, rng, free, laid)


# ---------------------------------------------------------------- the far country

static func _far_height(shape: String, high: float, noise: FastNoiseLite, big: FastNoiseLite, x: float, z: float, flat: Vector2) -> float:
	var o := maxf(absf(x), absf(z)) - EDGE
	var h := Terrain.height(noise, x, z, flat)
	if o <= 0.0:
		return h
	var m := smoothstep(0.0, 26.0, o)
	var n := big.get_noise_2d(x, z)
	match shape:
		"mesas":
			var step := smoothstep(-0.02, 0.05, n) * 0.5 + smoothstep(0.14, 0.2, n) * 0.32 + smoothstep(0.32, 0.36, n) * 0.18
			return lerpf(h, 1.0 + h * 0.35 + step * high * (0.85 + 0.5 * big.get_noise_2d(z * 0.4, x * 0.4)), m)
		"ridges":
			var r := 1.0 - absf(n) * 2.1
			return lerpf(h, h * 0.4 + maxf(r, 0.0) * maxf(r, 0.0) * high * smoothstep(0.0, 110.0, o + 25.0), m)
		_:
			return lerpf(h, h * 0.6 + (n * 0.5 + 0.5) * high * smoothstep(0.0, 130.0, o + 10.0), m)


static func _far_noise(noise: FastNoiseLite) -> FastNoiseLite:
	var big := FastNoiseLite.new()
	big.seed = noise.seed + 31
	big.frequency = 0.0085
	big.fractal_octaves = 4
	return big


## A ring of land from the edge of the near ground out into the haze.
static func _country(key: String, w: Dictionary, noise: FastNoiseLite, flat: Vector2) -> MeshInstance3D:
	var big := _far_noise(noise)
	var out: Array[float] = [-1.4]
	var step := 2.4
	while out[-1] < REACH - EDGE:
		out.append(out[-1] + step)
		step *= 1.07
	var around := 280
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in out.size():
		for i in around + 1:
			var a := TAU * i / around
			var d := Vector2(sin(a), cos(a))
			var r := (EDGE + out[k]) / maxf(absf(d.x), absf(d.y))
			# (past the near ground the square ring rounds off into a circle)
			r = lerpf(r, EDGE + out[k] + 8.0, smoothstep(4.0, 60.0, out[k]))
			var x := d.x * r
			var z := d.y * r
			var h := _far_height(String(w.shape), float(w.high), noise, big, x, z, flat)
			if k == 0:
				h -= 0.25
			vs.append(Vector3(x, h, z))
	for k in out.size() - 1:
		for i in around:
			var p := k * (around + 1) + i
			idx.append_array([p, p + 1, p + around + 1, p + 1, p + around + 2, p + around + 1])
	var m := MeshInstance3D.new()
	m.name = "Country"
	m.mesh = _commit(vs, idx)
	m.material_override = rock_mat(key, "far" if w.has("far") else "rock")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _commit(vs: PackedVector3Array, idx: PackedInt32Array, cols := PackedColorArray()) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = idx
	if not cols.is_empty():
		arr[Mesh.ARRAY_COLOR] = cols
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	return st.commit()


## The world's rock (or bark) with its own sand, snow or grass on the flat parts.
static func rock_mat(key: String, which := "rock") -> ShaderMaterial:
	var id := key + which
	if _mats.has(id):
		return _mats[id]
	var w: Dictionary = WORLDS[key]
	if which == "boulder":         # the same rock at a boulder's own scale
		var small := rock_mat(key).duplicate() as ShaderMaterial
		small.set_shader_parameter("rock_size", 3.2)
		small.set_shader_parameter("bump", 1.3)
		small.set_shader_parameter("top_size", 3.0)
		_mats[id] = small
		return small
	var r: Array = w[which]
	var g: Array = Terrain.GROUND[key].base
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/land_rock.gdshader")
	m.set_shader_parameter("rock_albedo", load("%s%s_albedo.jpg" % [Terrain.GROUND_DIR, r[0]]))
	m.set_shader_parameter("rock_normal", load("%s%s_normal.jpg" % [Terrain.GROUND_DIR, r[0]]))
	m.set_shader_parameter("top_albedo", load("%s%s_albedo.jpg" % [Terrain.GROUND_DIR, g[0]]))
	m.set_shader_parameter("rock_size", float(r[1]))
	m.set_shader_parameter("top_size", float(g[1]) * 1.6)
	m.set_shader_parameter("rock_tint", _v(String(r[2])))
	m.set_shader_parameter("top_tint", _v(String(g[2])))
	if w.has("dim"):               # (the ground's own colour, darker on the heights)
		m.set_shader_parameter("top_tint", _v(String(g[2])) * float(w.dim))
	m.set_shader_parameter("level", float(w.get("level", 0.16)) * (1.4 if which == "far" else 1.0))
	m.set_shader_parameter("rock_desat", float(r[3]))
	m.set_shader_parameter("top_desat", float(g[3]))
	if String(w.shape) == "hills":
		m.set_shader_parameter("top_from", 0.42)
		m.set_shader_parameter("top_full", 0.72)
	if String(r[0]).begins_with("bark"):
		m.set_shader_parameter("top_from", 1.2)
		m.set_shader_parameter("top_full", 1.4)
		m.set_shader_parameter("foot", Vector3(0.5, 0.62, 0.36))
		m.set_shader_parameter("foot_high", 6.0)
	_mats[id] = m
	return m


## The scanned boulders come from ten places on Earth: each keeps its own
## cracks and edges, and takes the colour of this world's cliffs, its dust round
## the foot and its sand or snow on top (scan_rock.gdshader).
static func dress_rock(key: String, n: Node3D) -> void:
	if n == null or not WORLDS.get(key, {}).has("rock"):
		return
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if base != null and base.albedo_texture != null:
				mi.set_surface_override_material(s, _scan_mat(key, base))


static func _scan_mat(key: String, base: BaseMaterial3D) -> ShaderMaterial:
	var id := "scan_%s_%d" % [key, base.get_instance_id()]
	if _mats.has(id):
		return _mats[id]
	var w: Dictionary = WORLDS[key]
	var r: Array = w.get("boulder", w.get("far", w.rock))
	var g: Array = Terrain.GROUND[key].base
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/scan_rock.gdshader")
	m.set_shader_parameter("scan_albedo", base.albedo_texture)
	m.set_shader_parameter("scan_normal", base.normal_texture)
	m.set_shader_parameter("rock_albedo", load("%s%s_albedo.jpg" % [Terrain.GROUND_DIR, r[0]]))
	m.set_shader_parameter("top_albedo", load("%s%s_albedo.jpg" % [Terrain.GROUND_DIR, g[0]]))
	m.set_shader_parameter("rock_tint", _v(String(r[2])))
	m.set_shader_parameter("rock_desat", float(r[3]))
	m.set_shader_parameter("top_size", float(g[1]))
	m.set_shader_parameter("top_tint", _v(String(g[2])))
	m.set_shader_parameter("top_desat", float(g[3]))
	m.set_shader_parameter("level", float(w.get("stone", w.get("level", 0.3))))
	m.set_shader_parameter("settle", float(w.get("settle", 0.5)))
	m.set_shader_parameter("dust", float(w.get("dust", 0.75)))
	_mats[id] = m
	return m


static func _v(html: String) -> Vector3:
	var c := Color(html)
	return Vector3(c.r, c.g, c.b)


# ---------------------------------------------------------------- places

## A spot round the field: far enough out for its size, low on the camera's
## side. Vector3.INF when none was found.
static func _spot(noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, room: float, tall: bool, far := 40.0) -> Vector3:
	for attempt in 16:
		var p := Vector3(rng.randf_range(-far, far), 0, rng.randf_range(-far, far))
		if absf(p.x) < inner.x + room and absf(p.z) < inner.y + room:
			continue
		if tall and p.z > -inner.y * 0.4 and absf(p.x) < inner.x + 12.0:
			continue
		if tall and p.z > 14.0:
			continue
		if not free.call(p, room):
			continue
		p.y = Terrain.height(noise, p.x, p.z, flat)
		return p
	return Vector3.INF


## The lowest ground under something r metres wide each way at p: where its
## foot has to be, or its low side hangs in the air on a slope.
static func _foot(noise: FastNoiseLite, flat: Vector2, p: Vector3, r: float) -> float:
	var low := Terrain.height(noise, p.x, p.z, flat)
	for i in 16:
		var a := TAU * i / 16.0
		var d := r * (1.0 if i % 2 == 0 else 0.6)
		low = minf(low, Terrain.height(noise, p.x + sin(a) * d, p.z + cos(a) * d, flat))
	return low


static func _sunward(p: Vector3, sun: Vector2) -> bool:
	return Vector2(p.x, p.z).dot(sun) > 0.0


# ---------------------------------------------------------------- spires, buttes, needles, great trees

## A turned shape, ten metres tall, roughed up. radius.call(t, angle) and
## lean.call(t) say how wide it is and where its middle stands at height t (0-1).
static func _turned(rings: int, segs: int, radius: Callable, lean: Callable, high := 10.0) -> ArrayMesh:
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in rings + 1:
		var t := float(k) / rings
		var c: Vector2 = lean.call(t)
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var r: float = radius.call(t, a)
			vs.append(Vector3(c.x + sin(a) * r, t * high, c.y + cos(a) * r))
	for k in rings:
		for i in segs:
			var p := k * (segs + 1) + i
			idx.append_array([p, p + segs + 1, p + 1, p + 1, p + segs + 1, p + segs + 2])
	return _commit(vs, idx)


static func _spire_mesh(style: String, n: int) -> ArrayMesh:
	var id := "%s%d" % [style, n]
	if _meshes.has(id):
		return _meshes[id]
	var ns := FastNoiseLite.new()
	ns.seed = 900 + n * 17 + style.hash() % 1000
	ns.frequency = 1.0
	ns.fractal_octaves = 3
	# Rock laid down in beds: hard ones stand out, soft ones wear back.
	var bed := func(t: float, per: float) -> float:
		var v := ns.get_noise_2d(floorf(t * per) * 7.31, 3.0)
		var w := ns.get_noise_2d((floorf(t * per) + 1.0) * 7.31, 3.0)
		return lerpf(v, w, smoothstep(0.72, 1.0, fposmod(t * per, 1.0)))
	var mesh: ArrayMesh
	match style:
		"butte":
			mesh = _turned(34, 40, func(t: float, a: float) -> float:
				var face := 5.2 + 1.5 * ns.get_noise_2d(cos(a) * 0.9, sin(a) * 0.9) * 2.0
				var skirt := 3.4 * pow(1.0 - minf(t / 0.34, 1.0), 1.4)
				var r: float = face * (1.0 + 0.10 * bed.call(t, 9.0) + 0.05 * bed.call(t, 23.0)) + skirt
				r *= 1.0 + 0.16 * ns.get_noise_3d(cos(a) * 2.4, t * 1.2, sin(a) * 2.4)
				r *= 1.0 - 0.16 * t
				return r * (1.0 if t < 0.94 else sqrt(maxf(1.0 - pow((t - 0.94) / 0.06, 2.0), 0.0))),
				func(_t: float) -> Vector2: return Vector2.ZERO)
		"needle":
			var bend := Vector2(ns.get_noise_1d(1.0), ns.get_noise_1d(9.0)) * 5.0
			mesh = _turned(30, 14, func(t: float, a: float) -> float:
				var r := lerpf(1.15, 0.05, pow(t, 0.75)) * (1.0 + 0.35 * ns.get_noise_3d(cos(a) * 1.3, t * 5.0, sin(a) * 1.3))
				return r + 1.4 * exp(-t * 14.0) * (0.6 + 0.4 * sin(a * 3.0 + n)),
				func(t: float) -> Vector2: return bend * t * t + Vector2(sin(t * 7.0 + n), cos(t * 5.0)) * 0.18 * t)
		"trunk":
			mesh = _turned(40, 36, func(t: float, a: float) -> float:
				var roots := pow(absf(cos(a * 2.5 + ns.get_noise_1d(a * 0.0 + n) * 3.0)), 3.0) * 0.75 + pow(absf(cos(a * 1.5 + n)), 5.0) * 0.5
				var flare := exp(-t * 30.0) * 1.5 * roots + exp(-t * 11.0) * 0.28
				return 0.52 * (1.0 - 0.45 * t) * (1.0 + 0.2 * ns.get_noise_3d(cos(a) * 1.6, t * 5.0, sin(a) * 1.6) + 0.07 * cos(a * 9.0 + n)) + flare * 0.75,
				func(t: float) -> Vector2: return Vector2(ns.get_noise_1d(t * 1.5), ns.get_noise_1d(t * 1.5 + 50.0)) * 0.7 * t)
		_:   # hoodoo
			mesh = _turned(44, 24, func(t: float, a: float) -> float:
				var r := lerpf(1.55, 0.62, pow(t, 0.8)) + 1.3 * exp(-t * 7.0)
				r *= 1.0 + 0.34 * bed.call(t, 11.0) + 0.14 * bed.call(t, 27.0)
				r *= 1.0 + 0.42 * ns.get_noise_3d(cos(a) * 1.1, t * 1.6, sin(a) * 1.1)
				return maxf(r, 0.1) * (1.0 if t < 0.95 else sqrt(maxf(1.0 - pow((t - 0.95) / 0.05, 2.0), 0.0))),
				func(t: float) -> Vector2: return Vector2(ns.get_noise_1d(t * 1.2), ns.get_noise_1d(t * 1.2 + 40.0)) * 1.6 * t)
	_meshes[id] = mesh
	return mesh


static func spire(key: String, style: String, h: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _spire_mesh(style, rng.randi() % 4)
	m.material_override = rock_mat(key)
	m.scale = Vector3.ONE * h / 10.0
	m.rotation.y = rng.randf() * TAU
	return m


static func _spires(root: Node3D, key: String, w: Dictionary, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, sun: Vector2) -> void:
	var s: Array = w.spires
	var style := String(s[0])
	var wide: float = {"butte": 0.85, "needle": 0.16, "trunk": 0.09}.get(style, 0.2)
	for i in int(s[1]):
		var h := rng.randf_range(float(s[2]), float(s[3])) * (1.0 if i % 3 > 0 else 0.7)
		var p := _spot(noise, flat, inner, rng, free, h * wide + 0.8, true)
		if p == Vector3.INF:
			continue
		var low := _foot(noise, flat, p, h * float({"butte": 0.85, "needle": 0.2, "trunk": 0.16}.get(style, 0.33)))
		if p.y - low > h * 0.45:       # (the edge of a levelled yard: too steep to stand on)
			continue
		p.y = low
		var m := spire(key, style, h, rng)
		m.position = p - Vector3(0, 0.5 + h * 0.02, 0)
		if h > 9.0 and _sunward(p, sun) and style != "needle":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	if style != "trunk":
		return
	# The rest of the forest: more great trees, away into the haze.
	var sets := [[], [], [], []]
	for i in 110:
		var a := rng.randf() * TAU
		var d := rng.randf_range(52.0, 165.0)
		sets[i % 4].append(_stand(Vector3(sin(a) * d, -1.0, cos(a) * d), rng.randf_range(6.5, 10.5), rng, 0.03))
	for k in 4:
		_many(root, _spire_mesh("trunk", k), rock_mat(key), sets[k], false)


# ---------------------------------------------------------------- crystals

## A cluster of crystal shards, its tallest one metre high: flat faces, a
## chisel tip, smaller shards leaning out round the foot.
static func crystal_mesh(n: int) -> ArrayMesh:
	var id := "crystal%d" % n
	if _meshes.has(id):
		return _meshes[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + n * 13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in 9:
		var h := 1.0 if k == 0 else rng.randf_range(0.18, 0.72)
		var r := h * rng.randf_range(0.075, 0.115) + 0.012
		var out := 0.0 if k == 0 else rng.randf_range(0.1, 0.26)
		var a := k * 2.4 + rng.randf() * 0.7
		var tilt := Basis(Vector3(cos(a), 0, -sin(a)), (0.08 if k == 0 else rng.randf_range(0.12, 0.62))) * Basis(Vector3.UP, rng.randf() * TAU)
		var at := Vector3(sin(a), 0, cos(a)) * out - Vector3(0, 0.05, 0)
		var sides := 5 + rng.randi() % 2
		var shade := rng.randf()
		var lo := []
		var hi := []
		for i in sides:
			var b := TAU * i / sides
			var rr := r * rng.randf_range(0.8, 1.15)
			lo.append(at + tilt * Vector3(cos(b) * rr * 0.8, 0, sin(b) * rr * 0.8))
			hi.append(at + tilt * Vector3(cos(b) * rr, h * (0.74 + 0.12 * cos(b + shade * 6.0)), sin(b) * rr))
		var tip := at + tilt * Vector3(r * (shade - 0.5) * 0.9, h, 0)
		for i in sides:
			var j := (i + 1) % sides
			var quad := [[lo[i], 0.0], [hi[i], 0.75], [lo[j], 0.0], [lo[j], 0.0], [hi[i], 0.75], [hi[j], 0.75], [hi[i], 0.75], [tip, 1.0], [hi[j], 0.75]]
			for q in quad:
				st.set_color(Color(q[1], shade, 0))
				st.add_vertex(q[0])
	st.generate_normals()
	_meshes[id] = st.commit()
	return _meshes[id]


static func crystal_mat(key: String, cover := false) -> ShaderMaterial:
	var id := key + "crystal" + ("_low" if cover else "")
	if _mats.has(id):
		return _mats[id]
	var c: Array = WORLDS.get(key, {}).get("crystal", ["0c3a66", "8fe4ff", 0.7])
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/crystal.gdshader")
	m.set_shader_parameter("deep", _v(String(c[0])))
	m.set_shader_parameter("bright", _v(String(c[1])))
	m.set_shader_parameter("glow", maxf(float(c[2]) * 0.55, 0.36) if cover else float(c[2]))
	if cover:                      # (the field's own clumps, FieldProps)
		m.set_shader_parameter("high", 1.5)
	_mats[id] = m
	return m


## How far a shape reaches out from its middle below this height.
static func _reach(mesh: Mesh, up: float) -> float:
	var far := 0.05
	var f := mesh.get_faces()
	for i in range(0, f.size(), 3):
		for j in 3:
			var a := f[i + j]
			var b := f[i + (j + 1) % 3]
			if a.y > up and b.y > up:
				continue
			if a.y > up:
				a = b.lerp(a, (up - b.y) / (a.y - b.y))
			elif b.y > up:
				b = a.lerp(b, (up - a.y) / (b.y - a.y))
			far = maxf(far, maxf(Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length()))
	return far


## A cluster on a tile: no wider than the tile up to a man's height.
static func crystal(key: String, h: float, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = crystal_mesh(rng.randi() % 4)
	m.material_override = crystal_mat(key)
	var wide := minf(1.25 * h, 0.76 / _reach(m.mesh, 1.7 / h))
	m.scale = Vector3(wide, h, wide)
	n.add_child(m)
	n.rotation.y = rng.randf() * TAU
	return n


## ground: ground.call(x, z) = how high the land is there, NAN where none should
## stand. Without it the far ones stand at 0, on a battle map's level country.
static func _crystals(root: Node3D, w: Dictionary, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, ground := Callable()) -> void:
	var c: Array = w.crystals
	var key := "christophsis" if w == WORLDS.christophsis else "mygeeto"
	var sets := [[], [], [], []]
	for i in int(c[0]):
		var h := rng.randf_range(float(c[1]), float(c[2])) * (1.0 if i % 3 > 0 else 0.45)
		var p := _spot(noise, flat, inner, rng, free, h * 0.3 + 0.6, h > 3.5)
		if p != Vector3.INF:
			_rooted(sets[i % 4], _stand(p - Vector3(0, h * 0.03, 0), h, rng, 0.12), h, ground)
	# Small ones, all round.
	for i in int(c[0]) * 2:
		var h := rng.randf_range(0.6, 2.2)
		var p := _spot(noise, flat, inner, rng, free, h * 0.35 + 0.3, false)
		if p != Vector3.INF:
			_rooted(sets[i % 4], _stand(p, h, rng, 0.3), h, ground)
	# And the great ones, out in the haze.
	for i in int(c[3]):
		var a := rng.randf() * TAU
		var d := rng.randf_range(58.0, 175.0)
		var h := rng.randf_range(float(c[4]), float(c[5])) * (0.6 + d / 250.0)
		_rooted(sets[i % 4], _stand(Vector3(sin(a) * d, 0.0, cos(a) * d), h, rng, 0.2), h, ground)
	for k in 4:
		_many(root, crystal_mesh(k), crystal_mat(key), sets[k], true)


## Its foot in the lowest ground under it: on a slope the far side would hang
## in the air.
static func _rooted(to: Array, at: Transform3D, h: float, ground: Callable) -> void:
	if ground.is_valid():
		var low := INF
		for i in 9:
			var out := Vector2.ZERO if i == 0 else Vector2(sin(i * TAU / 8.0), cos(i * TAU / 8.0)) * h * 0.33
			var y := float(ground.call(at.origin.x + out.x, at.origin.z + out.y))
			if is_nan(y):
				return
			low = minf(low, y)
		at.origin.y = low - h * 0.08
	to.append(at)


static func _stand(p: Vector3, s: float, rng: RandomNumberGenerator, tilt := 0.0) -> Transform3D:
	var b := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf() * tilt) * Basis(Vector3.UP, rng.randf() * TAU)
	return Transform3D(b.scaled(Vector3.ONE * s), p)


## A thing whose long way in its file is up lies on the ground, along it, on its
## flat side (a fork has both its ends down), and is in it by a third.
static func _lay(p: Vector3, s: float, rng: RandomNumberGenerator, box: AABB, high: Callable) -> Transform3D:
	var way := Vector3.BACK.rotated(Vector3.UP, rng.randf() * TAU)
	var side_up := rng.randf() * 2.0
	var roll := (0.0 if box.size.x >= box.size.z else PI * 0.5) + floorf(side_up) * PI + (fposmod(side_up, 1.0) - 0.5) * 0.5
	var half := box.size.y * 0.42 * s
	var a := p - way * half
	var b := p + way * half
	a.y = high.call(a)
	b.y = high.call(b)
	var up := (b - a).normalized()
	up = up.rotated(up.cross(Vector3.UP).normalized(), rng.randf_range(-0.05, 0.05))
	var side := up.cross(Vector3.UP).normalized()
	var lies := (Basis(side, up, side.cross(up)) * Basis(Vector3.UP, roll)).scaled(Vector3.ONE * s)
	var mid := (a + b) * 0.5 + Vector3.UP * minf(box.size.x, box.size.z) * 0.5 * s * rng.randf_range(0.15, 0.4)
	return Transform3D(lies, mid - lies * box.get_center())


static func _many(root: Node3D, mesh: Mesh, mat: Material, at: Array, shadow: bool, colors := []) -> MultiMeshInstance3D:
	if at.is_empty() or mesh == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		if not colors.is_empty():
			mm.set_instance_color(i, colors[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	return n


# ---------------------------------------------------------------- Felucia's giant fungus

const FUNGUS := [
	# stalk foot, stalk, cap top, cap rim, underneath
	["b9a98c", "e6d3c0", "a33b52", "f08a78", "ffd9a8"],
	["9aa08a", "d8dcc8", "7a3f7c", "d583b4", "ffc8d8"],
	["a89a78", "efe0b8", "c06a2e", "f5b45c", "fff0b0"],
	["7f9a90", "c8e0d4", "2f7a78", "7fd0b8", "d8ffd8"],
]


static func fungus_mesh(kind: int, n: int) -> ArrayMesh:
	var id := "fungus%d_%d" % [kind, n]
	if _meshes.has(id):
		return _meshes[id]
	var c: Array = FUNGUS[n % FUNGUS.size()].map(func(h): return Color(String(h)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + n * 5 + kind * 71
	var ph := rng.randf() * TAU
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var segs := 42
	# [radius, height, colour, light through it, how wavy] from the ground up,
	# over the cap and back underneath to the stalk.
	var line := []
	if kind == 0:         # a parasol
		var cap := rng.randf_range(0.34, 0.46)
		var droop := rng.randf_range(0.05, 0.16)
		for k in 9:
			var t := k / 8.0
			line.append([0.034 + 0.085 * exp(-t * 7.0) + 0.012 * sin(t * 9.0 + ph), t * 0.86, (c[0] as Color).lerp(c[1], minf(t * 2.0, 1.0)), 0.12, 0.10])
		for k in 7:
			var t := (k + 1) / 7.0
			line.append([lerpf(0.04, cap * 0.985, t), 0.86 - 0.035 * sin(t * PI) - droop * t * t, (c[4] as Color).lerp(c[3], t * 0.5), 0.75, 0.05 * t])
		for k in 12:
			var t := (k + 1) / 12.0
			var a := t * PI * 0.5
			line.append([cap * cos(a), 0.86 - droop + (0.14 + droop) * sin(a), (c[3] as Color).lerp(c[2], minf(t * 1.7, 1.0)), 0.4 * (1.0 - t), 0.05 * (1.0 - t)])
	elif kind == 1:       # a pitcher: a fat bulb with an open, glowing mouth
		for k in 16:
			var t := k / 15.0
			var r := 0.1 + 0.2 * pow(sin(minf(t * 1.12, 1.0) * PI * 0.86 + 0.16), 1.4)
			line.append([r, t * 0.86, (c[2] as Color).lerp(c[3], t).lerp(c[0], 0.35 * (1.0 - t)), 0.25 + 0.3 * t, 0.07])
		line.append([0.135, 0.91, c[3], 0.6, 0.12])
		line.append([0.15, 0.965, (c[3] as Color).lerp(c[4], 0.5), 0.9, 0.3])
		line.append([0.19, 0.99, c[4], 0.9, 0.34])
		line.append([0.13, 0.955, c[4], 1.0, 0.2])
		line.append([0.09, 0.78, c[2], 1.4, 0.05])
		line.append([0.0, 0.55, c[4], 1.6, 0.0])
	else:                 # shelves one over another up a stalk
		for k in 4:
			var y := 0.2 + k * 0.21
			var r := 0.3 * (1.0 - k * 0.17)
			line.append([0.055 - k * 0.006, y - 0.12 if k > 0 else 0.0, c[1], 0.15, 0.1])
			line.append([0.05, y, c[4], 0.6, 0.05])
			line.append([r * 0.6, y - 0.012, c[4], 0.8, 0.08])
			line.append([r, y - 0.03, c[3], 0.7, 0.14])
			line.append([r * 0.96, y + 0.012, c[3], 0.4, 0.14])
			line.append([r * 0.55, y + 0.05, c[2], 0.15, 0.08])
			line.append([0.05, y + 0.075, c[2], 0.1, 0.05])
		line.append([0.0, 1.0, c[3], 0.4, 0.0])
	for q in line:
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var wave := 1.0 + float(q[4]) * (sin(a * 5.0 + ph) * 0.6 + sin(a * 3.0 + ph * 2.0) * 0.6 + sin(a * 11.0) * 0.15)
			var bend := Vector2.ZERO
			if kind == 1:        # (swollen between its ribs, and leaning over)
				wave *= 1.0 - 0.17 * pow(absf(cos(a * 3.5 + ph)), 7.0) * sin(clampf(float(q[1]), 0.0, 1.0) * PI)
				bend = Vector2(sin(ph), cos(ph)) * 0.13 * pow(float(q[1]), 2.0)
			vs.append(Vector3(sin(a) * q[0] * wave + bend.x, float(q[1]) + (wave - 1.0) * 0.12 * float(q[0]) * 4.0, cos(a) * q[0] * wave + bend.y))
			var col: Color = q[2]
			cs.append(Color(col.r, col.g, col.b, q[3]))
	for k in line.size() - 1:
		for i in segs:
			var p := k * (segs + 1) + i
			idx.append_array([p, p + segs + 1, p + 1, p + 1, p + segs + 1, p + segs + 2])
	_meshes[id] = _commit(vs, idx, cs)
	return _meshes[id]


static func fungus_mat(glow := 0.35) -> ShaderMaterial:
	var id := "fungus%.2f" % glow
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/battle/fungus.gdshader")
		m.set_shader_parameter("glow", glow)
		_mats[id] = m
	return _mats[id]


## One giant fungus, h metres tall. slim: thin enough to stand on a tile.
static func fungus(h: float, rng: RandomNumberGenerator, slim := false) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var kind: int = 1 if slim else [0, 0, 1, 2][rng.randi() % 4]
	m.mesh = fungus_mesh(kind, rng.randi() % 4)
	m.material_override = fungus_mat()
	m.scale = Vector3.ONE * h
	m.rotation = Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
	n.add_child(m)
	return n


static func _fungi(root: Node3D, count: int, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, sun: Vector2) -> void:
	for i in count:
		var h := rng.randf_range(5.0, 17.0) if i % 2 == 0 else rng.randf_range(1.6, 4.0)
		var tall := h > 4.0
		var p := _spot(noise, flat, inner, rng, free, h * (0.28 if tall else 0.35) + 0.4, tall, 43.0)
		if p == Vector3.INF:
			continue
		var f := fungus(h, rng)
		f.position = p - Vector3(0, 0.15 + h * 0.01, 0)
		if h > 9.0 and _sunward(p, sun):
			(f.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(f)
		# Little ones round its foot.
		for j in rng.randi() % 4:
			var a := rng.randf() * TAU
			var s := rng.randf_range(0.5, 1.5)
			var q := p + Vector3(sin(a), 0, cos(a)) * (h * 0.12 + rng.randf_range(0.6, 1.8))
			if absf(q.x) < inner.x + s * 0.4 and absf(q.z) < inner.y + s * 0.4 or not free.call(q, 0.6):
				continue
			var kid := fungus(s, rng)
			kid.position = Vector3(q.x, Terrain.height(noise, q.x, q.z, flat) - 0.05, q.z)
			root.add_child(kid)
	# The jungle's back wall, out in the haze.
	var sets := [[], [], [], []]
	for i in 90:
		var a := rng.randf() * TAU
		var d := rng.randf_range(50.0, 130.0)
		var h := rng.randf_range(12.0, 34.0)
		sets[i % 4].append(_stand(Vector3(sin(a) * d, 0.0, cos(a) * d), h, rng, 0.08))
	for k in 4:
		_many(root, fungus_mesh(0 if k < 3 else 2, k), fungus_mat(), sets[k], false)


# ---------------------------------------------------------------- Umbara's lantern plants

static func _lantern_mesh(n: int) -> ArrayMesh:
	var id := "lantern%d" % n
	if _meshes.has(id):
		return _meshes[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + n
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var stem := Color("241c3c")
	var tip: Color = [Color("8a4dff"), Color("38c8ff"), Color("ff4fa0")][n % 3]
	var segs := 7
	for s in 6:
		var a := s * 1.047 + rng.randf()
		var h := rng.randf_range(0.45, 1.0)
		var reach := rng.randf_range(0.12, 0.42)
		var base := vs.size()
		var rings := 15
		for k in rings + 1:
			var t := float(k) / rings
			# Up and over, the bulb hanging at the end of the stalk.
			var mid := Vector3(sin(a) * reach * t * t, h * sin(minf(t * 1.75, 2.2)), cos(a) * reach * t * t)
			var bulb := exp(-pow((t - 0.92) / 0.055, 2.0))
			var r := lerpf(0.022, 0.007, t) + 0.045 * h * bulb
			var col := stem.lerp(tip, clampf(bulb * 1.4 + t * t * 0.25, 0.0, 1.0))
			for i in segs + 1:
				var b := TAU * (i % segs) / segs
				vs.append(mid + Vector3(sin(b) * r, 0, cos(b) * r) + Vector3(0, 0.0, 0))
				cs.append(Color(col.r, col.g, col.b, clampf(bulb * 6.0 + t * 0.6, 0.05, 6.0)))
		for k in rings:
			for i in segs:
				var p := base + k * (segs + 1) + i
				idx.append_array([p, p + segs + 1, p + 1, p + 1, p + segs + 1, p + segs + 2])
	_meshes[id] = _commit(vs, idx, cs)
	return _meshes[id]


static func _lanterns(root: Node3D, count: int, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable) -> void:
	var sets := [[], [], []]
	var pools := []
	var tints := []
	for i in count:
		var h := rng.randf_range(0.7, 2.0) if i % 5 > 0 else rng.randf_range(2.4, 5.0)
		var p := _spot(noise, flat, inner, rng, free, h * 0.4 + 0.2, h > 3.0, 36.0)
		if p == Vector3.INF:
			continue
		var k := i % 3
		sets[k].append(_stand(p - Vector3(0, 0.05, 0), h, rng, 0.1))
		pools.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * h * 2.3), p + Vector3(0, 0.12, 0)))
		tints.append([Color("6a35ff"), Color("1f9fe0"), Color("e0307f")][k])
	for k in 3:
		_many(root, _lantern_mesh(k), fungus_mat(1.5), sets[k], false)
	# Their light on the ground: soft discs, so no real lamps are spent on them.
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _disc()
	m.albedo_color = Color(0.4, 0.4, 0.4)
	m.disable_fog = true
	_many(root, quad, m, pools, false, tints)


static func _disc() -> Texture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0, 0, 0, 0))
	g.add_point(0.45, Color(0.25, 0.25, 0.25, 0.3))
	t.gradient = g
	return t


# ---------------------------------------------------------------- the city

static func _tower_mat() -> ShaderMaterial:
	if not _mats.has("tower"):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/battle/tower.gdshader")
		_mats["tower"] = m
	return _mats["tower"]


## Four kinds of tower, one metre tall and one across: stepped slabs, a
## tapered needle, a round one with a crown, a finned block. UV.x runs round
## the walls and UV.y is 1 on roofs (tower.gdshader dresses them).
static func _tower_mesh(kind: int) -> ArrayMesh:
	var id := "tower%d" % kind
	if _meshes.has(id):
		return _meshes[id]
	# [half width, height] going up; sides; turn
	var line: Array = [
		[[0.5, 0.0], [0.5, 0.52], [0.40, 0.52], [0.40, 0.74], [0.27, 0.74], [0.27, 0.9], [0.05, 0.9], [0.03, 1.0]],
		[[0.5, 0.0], [0.46, 0.1], [0.36, 0.12], [0.24, 0.72], [0.30, 0.74], [0.30, 0.78], [0.12, 0.84], [0.015, 1.0]],
		[[0.44, 0.0], [0.40, 0.6], [0.5, 0.64], [0.5, 0.72], [0.38, 0.75], [0.38, 0.86], [0.2, 0.9], [0.02, 0.92], [0.02, 1.0]],
		[[0.5, 0.0], [0.5, 0.36], [0.42, 0.40], [0.42, 0.82], [0.48, 0.84], [0.48, 0.88], [0.34, 0.95], [0.34, 0.97]]][kind]
	var sides: int = [4, 8, 16, 4][kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var fin := func(i: int) -> float:
		return (1.0 / cos(PI / sides)) * (1.0 if kind != 3 else 1.0)
	for k in line.size() - 1:
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var b := TAU * (i + 1.5) / sides
			var f: float = fin.call(i)
			var ra := float(line[k][0]) * f
			var rb := float(line[k + 1][0]) * f
			var ya := float(line[k][1])
			var yb := float(line[k + 1][1])
			var p := [Vector3(sin(a) * ra, ya, cos(a) * ra), Vector3(sin(b) * ra, ya, cos(b) * ra), Vector3(sin(a) * rb, yb, cos(a) * rb), Vector3(sin(b) * rb, yb, cos(b) * rb)]
			var u0 := float(i)
			var span := 1.0
			var flat := 1.0 if absf(yb - ya) < 0.021 or float(line[k + 1][0]) < 0.1 else 0.0
			for q in [[0, u0], [2, u0], [1, u0 + span], [1, u0 + span], [2, u0], [3, u0 + span]]:
				st.set_uv(Vector2(q[1], flat))
				# (the wall's own width at this height, so windows keep their size)
				st.set_uv2(Vector2(2.0 * (ra if q[0] < 2 else rb) * sin(PI / sides), 0.0))
				st.add_vertex(p[q[0]])
	# A roof for the ones that end flat.
	var last: Array = line[-1]
	if float(last[0]) > 0.1:
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			var b := TAU * (i + 1.5) / sides
			var r := float(last[0]) / cos(PI / sides)
			for v in [Vector3(sin(a) * r, last[1], cos(a) * r), Vector3(0, last[1], 0), Vector3(sin(b) * r, last[1], cos(b) * r)]:
				st.set_uv(Vector2(0, 1))
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(v)
	st.generate_normals()
	_meshes[id] = st.commit()
	return _meshes[id]


static func _city(root: Node3D, rng: RandomNumberGenerator) -> void:
	var sets := [[], [], [], []]
	var step := 14.0
	var n := int(REACH / step)
	for gx in range(-n, n + 1):
		for gz in range(-n, n + 1):
			var p := Vector3(gx * step + rng.randf_range(-2, 2), -0.5, gz * step + rng.randf_range(-2, 2))
			var d := maxf(absf(p.x), absf(p.z))
			if d < 51.0 or Vector2(p.x, p.z).length() > REACH + 10.0 or rng.randf() < 0.18:
				continue
			# The avenues that run out from the square stay open.
			if (absf(p.x) < 10.0 or absf(p.z) < 10.0) and d < 165.0:
				continue
			var tall := rng.randf()
			var h := lerpf(5.0, 22.0, tall * tall) if d < 78.0 else lerpf(14.0, 165.0, pow(tall, 3.0)) * (0.7 + d / 330.0)
			var kind: int = [0, 0, 3, 3, 1, 2][rng.randi() % 6] if h > 34.0 else [0, 3, 3][rng.randi() % 3]
			var wide := rng.randf_range(9.0, 13.5) * (1.0 + h / 220.0)
			var b := Basis(Vector3.UP, (rng.randi() % 4) * PI / 2)
			sets[kind].append(Transform3D(b.scaled(Vector3(wide, h, wide if kind in [1, 2] else rng.randf_range(8.5, 13.0))), p))
	for k in 4:
		_many(root, _tower_mesh(k), _tower_mat(), sets[k], false)
	# The plain below the towers.
	var floor_m := MeshInstance3D.new()
	var ring := PlaneMesh.new()
	ring.size = Vector2.ONE * REACH * 2.4
	floor_m.mesh = ring
	floor_m.position.y = -0.6
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.09, 0.09, 0.1)
	fm.roughness = 0.9
	floor_m.material_override = fm
	floor_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_m)
	_traffic(root, rng)
	_lamp_posts(root, rng, Color("ffd6a0"))


## Speeders in their lanes, between the towers and over them.
static func _traffic(root: Node3D, rng: RandomNumberGenerator) -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(1.5, 0.16, 0.4)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/battle/traffic.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = streak
	var lanes := []
	for k in 9:
		var turn: float = [0.0, PI / 2, 0.06, PI / 2 + 0.05][k % 4]
		var side := rng.randf_range(52.0, 120.0) * (1.0 if k % 2 == 0 else -1.0)
		var off := Vector3(0, rng.randf_range(20.0, 62.0), side) if k % 4 in [0, 2] else Vector3(side, rng.randf_range(20.0, 62.0), 0)
		lanes.append([turn, off, 1.0 if rng.randf() < 0.5 else -1.0])
	var per := 34
	mm.instance_count = lanes.size() * per
	for k in lanes.size():
		for i in per:
			var id := k * per + i
			var dir := float(lanes[k][2])
			mm.set_instance_transform(id, Transform3D(Basis(Vector3.UP, float(lanes[k][0])), (lanes[k][1] as Vector3) + Vector3(0, rng.randf_range(-0.6, 0.6), 0)))
			mm.set_instance_custom_data(id, Color(rng.randf(), dir * rng.randf_range(15.0, 19.0), 0, 0))
			mm.set_instance_color(id, Color(1.0, 0.93, 0.78) if dir > 0.0 else Color(1.0, 0.32, 0.2))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (the shader moves them: their own box says nothing about where they are)
	n.custom_aabb = AABB(Vector3(-220, 0, -220), Vector3(440, 120, 440))
	root.add_child(n)


## Lamps on posts round the square: the heads only glow, no real light spent.
static func _lamp_posts(root: Node3D, _rng: RandomNumberGenerator, col: Color) -> void:
	var post := BoxMesh.new()
	post.size = Vector3(0.16, 5.4, 0.16)
	var head := BoxMesh.new()
	head.size = Vector3(1.5, 0.1, 0.3)
	var posts := []
	var heads := []
	for i in 14:
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector3(lerpf(-40.0, 40.0, (i / 2) / 6.0), 0, -27.0) if i < 7 * 2 and side > 0.0 else Vector3(lerpf(-40.0, 40.0, (i / 2) / 6.0), 0, 33.0)
		posts.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 2.7, 0)))
		heads.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 5.35, 0)))
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.16, 0.17, 0.19)
	pm.roughness = 0.6
	_many(root, post, pm, posts, true)
	_many(root, head, CineLaat.glow_mat(col, 2.4), heads, false)


# ---------------------------------------------------------------- Kamino

static func _ocean(root: Node3D, rng: RandomNumberGenerator) -> void:
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * REACH * 2.6
	pm.subdivide_width = 150
	pm.subdivide_depth = 150
	sea.mesh = pm
	sea.position.y = -9.0
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/sea.gdshader")
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sea)
	# The platform's rim: a pale kerb with a light strip, and its side.
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.52, 0.56, 0.6)
	white.roughness = 0.35
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.14, 0.16)
	dark.roughness = 0.5
	var glow := CineLaat.glow_mat(Color(0.65, 0.9, 1.0), 1.8)
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2)
		for part in [[Vector3(92.0, 0.9, 1.6), Vector3(0, 0.2, EDGE), white], [Vector3(91.0, 7.0, 0.8), Vector3(0, -3.6, EDGE - 0.2), dark], [Vector3(88.0, 0.12, 0.08), Vector3(0, 0.35, EDGE - 0.83), glow]]:
			var n := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = part[0]
			n.mesh = b
			n.material_override = part[2]
			n.basis = turn
			n.position = turn * (part[1] as Vector3)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(n)
	# Tipoca City: domes on their stalks above the waves.
	var hull := StandardMaterial3D.new()
	hull.vertex_color_use_as_albedo = true
	hull.roughness = 0.4
	var spots := [[-0.35, 92.0, 1.0], [0.22, 118.0, 1.35], [-0.95, 128.0, 1.2], [0.85, 104.0, 0.9], [1.6, 122.0, 1.2], [-1.7, 108.0, 1.0], [2.6, 130.0, 1.3], [-2.6, 125.0, 1.1], [-0.05, 176.0, 1.7], [0.55, 170.0, 1.3], [-0.62, 180.0, 1.5]]
	var at := []
	for s in spots:
		var a := float(s[0]) + rng.randf_range(-0.08, 0.08)
		at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * float(s[2])), Vector3(sin(a) * s[1], -10.0, -cos(a) * s[1])))
	_many(root, _dome_mesh(), hull, at, false)
	_many(root, _dome_lights(), CineLaat.glow_mat(Color(0.75, 0.93, 1.0), 2.2), at, false)
	_lamp_posts(root, rng, Color("c8ecff"))


## The laboratory pack's tank as the Kaminoans would have it: white metal, and
## pale water with a light in it.
static func clone_tank(n: Node3D) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if base == null:
				continue
			var id := "tank_" + base.resource_name
			if not _mats.has(id):
				var own := base.duplicate() as BaseMaterial3D
				if "Trim" in base.resource_name:
					var img := base.albedo_texture.get_image()
					if img.is_compressed():
						img.decompress()
					img.adjust_bcs(1.0, 1.0, 0.1)
					own.albedo_texture = ImageTexture.create_from_image(img)
					own.albedo_color = Color(0.86, 0.92, 0.97)
				elif "Liquid" in base.resource_name:
					own.albedo_texture = null
					own.albedo_color = Color(0.42, 0.62, 0.70, 0.62)
					own.emission_texture = null
					own.emission = Color(0.36, 0.66, 0.78)
					own.emission_energy_multiplier = 0.45
				elif "Bubble" in base.resource_name:
					own.emission_texture = null
					own.emission = Color(0.7, 0.9, 1.0)
					own.emission_energy_multiplier = 0.6
				_mats[id] = own
			mi.set_surface_override_material(s, _mats[id])


static func _dome_mesh() -> ArrayMesh:
	if _meshes.has("dome"):
		return _meshes["dome"]
	var white := Color(0.5, 0.54, 0.58)
	var shade := Color(0.2, 0.23, 0.26)
	# [radius, height, colour]: the stalk, the saucer's underside, its edge, the dome.
	var line := [[4.2, 0.0, shade], [2.6, 6.0, shade], [2.2, 14.0, shade], [3.0, 18.0, white], [9.0, 20.5, shade], [16.0, 22.6, white], [18.2, 23.8, white], [18.4, 24.6, shade], [17.4, 25.4, white],
		[15.6, 27.6, white], [12.6, 30.2, white], [8.6, 32.2, white], [4.4, 33.3, white], [2.2, 33.8, shade], [1.2, 37.0, shade], [0.3, 44.0, white], [0.0, 44.2, white]]
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	var segs := 48
	for q in line:
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var rib := 1.0 + (0.012 if i % 6 == 0 else 0.0)
			vs.append(Vector3(sin(a) * q[0] * rib, q[1], cos(a) * q[0] * rib))
			cs.append((q[2] as Color).darkened(0.25 if i % 6 == 0 else 0.0))
	for k in line.size() - 1:
		for i in segs:
			var p := k * (segs + 1) + i
			idx.append_array([p, p + segs + 1, p + 1, p + 1, p + segs + 1, p + segs + 2])
	_meshes["dome"] = _commit(vs, idx, cs)
	return _meshes["dome"]


## The lit windows round the saucers, and a lamp on each mast.
static func _dome_lights() -> ArrayMesh:
	if _meshes.has("dome_l"):
		return _meshes["dome_l"]
	var st := SurfaceTool.new()
	var b := BoxMesh.new()
	for i in 40:
		if i % 5 == 4:
			continue
		b.size = Vector3(1.7, 0.4, 0.2)
		var a := TAU * i / 40.0
		st.append_from(b, 0, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 18.5, 24.6, cos(a) * 18.5)))
		if i % 2 == 0:
			st.append_from(b, 0, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 14.3, 29.0, cos(a) * 14.3)))
	b.size = Vector3(0.6, 0.6, 0.6)
	st.append_from(b, 0, Transform3D(Basis.IDENTITY, Vector3(0, 44.4, 0)))
	_meshes["dome_l"] = st.commit()
	return _meshes["dome_l"]


# ---------------------------------------------------------------- what lies on the ground

static func _pieces(file: String) -> Array:
	var id := "clutter_" + file
	if _meshes.has(id):
		return _meshes[id]
	var out := []
	if file == "grass":
		for k in 4:
			out.append(_tuft(k))
	var path := DIR + file + ".glb"
	if ResourceLoader.exists(path):
		var root: Node = (load(path) as PackedScene).instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			out.append((mi as MeshInstance3D).mesh)
		root.free()
	_meshes[id] = out
	return out


## A tuft of grass: three crossed cards with one of the four clumps in
## grass.png, 40 cm wide and 30 high.
static func _tuft(k: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := i * PI / 3.0 + k * 0.3
		var d := Vector3(cos(a), 0, sin(a)) * 0.2
		var off := Vector3(-sin(a), 0, cos(a)) * 0.05 * (i - 1)
		var u := [(k + 0.01) / 4.0, (k + 0.99) / 4.0]
		if i == 1:
			u.reverse()
		var pts := [[off - d, u[0], 1.0], [off - d + Vector3(0, 0.3, 0), u[0], 0.0], [off + d, u[1], 1.0], [off + d + Vector3(0, 0.3, 0), u[1], 0.0]]
		for j in [0, 1, 2, 2, 1, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(pts[j][1], pts[j][2]))
			st.add_vertex(pts[j][0])
	return st.commit()


static func _clutter_mat(file: String, mesh: Mesh, tint: String, wind: float) -> Material:
	var id := "clutter_%s_%s_%.1f" % [file, tint, wind]
	if _mats.has(id):
		return _mats[id]
	var src := mesh.surface_get_material(0) as BaseMaterial3D
	if file != "grass" and src == null:
		return null
	var m: Material
	if file in ["grass", "fern", "broadleaf", "bush"]:
		var s := ShaderMaterial.new()
		s.shader = load("res://scripts/battle/leaf.gdshader")
		s.set_shader_parameter("leaf", load(DIR + "grass.png") if file == "grass" else src.albedo_texture)
		var c := _v(tint)
		s.set_shader_parameter("tint", c)
		s.set_shader_parameter("wind", wind)
		s.set_shader_parameter("tall", {"grass": 0.28, "fern": 0.4, "broadleaf": 0.36, "bush": 0.45}[file])
		m = s
	else:
		var b := src.duplicate() as BaseMaterial3D
		b.albedo_color = Color(tint) * 0.85
		b.metallic = 0.0
		m = b
	_mats[id] = m
	return m


## laid.call(p): a floor lies there, nothing grows through it.
static func _scatter(root: Node3D, c: Array, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, laid := Callable()) -> void:
	var file := String(c[0])
	var meshes := _pieces(file)
	if meshes.is_empty():
		return
	var sets := []
	for m in meshes:
		sets.append([])
	# Things gather: thick here, bare there.
	var drift := FastNoiseLite.new()
	drift.seed = noise.seed + file.hash() % 500
	drift.frequency = 0.075
	var low: bool = file in ["stones", "grass", "branch"]
	var left := int(c[1])
	var tries := left * 5
	while left > 0 and tries > 0:
		tries -= 1
		var p := Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-36, 36))
		# More of it near the field, where it is looked at.
		if rng.randf() > 1.15 - Vector2(p.x / 46.0, p.z / 42.0).length():
			continue
		if rng.randf() > smoothstep(-0.25, 0.3, drift.get_noise_2d(p.x, p.z)):
			continue
		var in_field := absf(p.x) < inner.x and absf(p.z) < inner.y
		if in_field and String(c[4]) == "edge":
			continue
		if not low and not free.call(p, 0.4) or in_field and laid.is_valid() and laid.call(p):
			continue
		var s := rng.randf_range(float(c[2]), float(c[3]))
		s = lerpf(float(c[2]), s, rng.randf())       # mostly small
		if in_field and file == "stones":
			s = minf(s, 1.6)
		p.y = Terrain.height(noise, p.x, p.z, flat) - 0.015 * s
		var k := rng.randi() % sets.size()
		sets[k].append(_lay(p, s, rng, meshes[k].get_aabb(), func(q: Vector3) -> float: return Terrain.height(noise, q.x, q.z, flat)) if file == "driftwood" else _stand(p, s, rng, 0.14))
		left -= 1
	for k in meshes.size():
		_many(root, meshes[k], _clutter_mat(file, meshes[k], String(c[5]) if c.size() > 5 else "ffffff", 1.0), sets[k], not low)


## Three chips of stone, a centimetre or two across at scale 1 / 10: a hundred
## of them cost what one scanned stone does.
static func _chip(k: int) -> ArrayMesh:
	var id := "chip%d" % k
	if _meshes.has(id):
		return _meshes[id]
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 7
	ball.rings = 3
	var arr := ball.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns := FastNoiseLite.new()
	ns.seed = 61 + k * 7
	ns.frequency = 0.9
	for i in vs.size():
		var v := vs[i]
		v *= 1.0 + ns.get_noise_3dv(v * 2.0) * 0.9
		vs[i] = v * [Vector3(1.0, 0.62, 0.8), Vector3(1.25, 0.5, 0.75), Vector3(0.8, 0.8, 0.85)][k]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)          # (chips have edges)
	for i in arr[Mesh.ARRAY_INDEX]:
		st.add_vertex(vs[i])
	st.generate_normals()
	_meshes[id] = st.commit()
	return _meshes[id]


## How much lies at the foot of things, per metre of their outline: chips of
## the world's own rock (or of its pavement), and tufts where grass grows.
const RUBBLE := {
	"geonosis": [5.0, 0.0], "mustafar": [6.0, 0.0], "tatooine": [3.0, 0.0], "ryloth": [4.0, 1.0], "utapau": [4.5, 0.0], "outpost": [4.0, 1.2],
	"kashyyyk": [2.0, 3.0], "felucia": [2.0, 3.0], "christophsis": [5.0, 0.0], "mygeeto": [2.0, 0.0], "umbara": [4.5, 0.0], "mimban": [3.0, 0.4], "coruscant": [1.5, 0.0],
}


## feet: where everything on the field meets the ground. ground:
## ground.call(x, z) = the height there, NAN where a floor lies over it.
## laid.call(p): something nothing grows through.
static func rubble(root: Node3D, key: String, feet: GroundFeet, rng: RandomNumberGenerator, ground: Callable, laid := Callable()) -> void:
	var much: Array = RUBBLE.get(key, [])
	if much.is_empty():
		return
	var chips := [[], [], []]
	var tufts := [[], [], [], []]
	var lay := func(kind: int, p: Vector2) -> void:
		var h: float = ground.call(p.x, p.y)
		if is_nan(h):
			return
		if kind == 0:
			var s := lerpf(0.035, 0.2, pow(rng.randf(), 3.5))
			chips[rng.randi() % 3].append(_stand(Vector3(p.x, h - s * 0.12, p.y), s, rng, 0.5))
		elif not (laid.is_valid() and laid.call(Vector3(p.x, h, p.y))):
			tufts[rng.randi() % 4].append(_stand(Vector3(p.x, h - 0.02, p.y), rng.randf_range(0.6, 1.25), rng, 0.2))
	for i in range(0, feet.lines.size(), 2):
		var a := feet.lines[i]
		var b := feet.lines[i + 1]
		for kind in 2:
			var n := a.distance_to(b) * float(much[kind]) * 0.5
			for q in mini(int(n) + (1 if rng.randf() < n - floorf(n) else 0), 40):
				lay.call(kind, a.lerp(b, rng.randf()) + (b - a).normalized().orthogonal() * (0.1 + 0.6 * pow(rng.randf(), 2.0)) * (1.0 if rng.randf() < 0.5 else -1.0))
	for hull in feet.outlines:
		var mid := Vector2.ZERO
		for i in hull.size() - 1:
			mid += hull[i] / (hull.size() - 1)
		for i in hull.size() - 1:
			var a := hull[i]
			var b := hull[i + 1]
			for kind in 2:
				var n := a.distance_to(b) * float(much[kind])
				var count := int(n) + (1 if rng.randf() < n - floorf(n) else 0)
				for q in mini(count, 40):
					var p := a.lerp(b, rng.randf())
					var out := (p - mid).normalized()
					lay.call(kind, p + out * (0.02 + 0.75 * pow(rng.randf(), 2.2)))
	for k in 3:
		if not chips[k].is_empty():
			_many(root, _chip(k), chip_mat(key), chips[k], false)
	var row: Dictionary = WORLDS[key]
	for c in row.clutter:
		if String(c[0]) == "grass":
			var kinds := _pieces("grass")
			for k in kinds.size():
				if not tufts[k].is_empty():
					_many(root, kinds[k], _clutter_mat("grass", kinds[k], String(c[5]) if c.size() > 5 else "ffffff", 1.0), tufts[k], false)


static func chip_mat(key: String) -> Material:
	var id := "chip_" + key
	if _mats.has(id):
		return _mats[id]
	if paved(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.3, 0.31)
		m.roughness = 0.95
		_mats[id] = m
	else:
		var m := rock_mat(key, "boulder").duplicate() as ShaderMaterial
		m.set_shader_parameter("rock_size", 0.9)
		m.set_shader_parameter("top_from", 1.3)
		m.set_shader_parameter("top_full", 1.5)
		_mats[id] = m
	return _mats[id]


# ---------------------------------------------------------------- cliffs, arches, trees and tall plants

const NATURE := "res://assets/env/nature/"


## [mesh, how big it is] of a scan in assets/env/nature, or [] when it is
## missing. "file:piece" takes one piece out of a file that holds several.
static func _scan(which: String) -> Array:
	var id := "nature_" + which
	if _meshes.has(id):
		return _meshes[id]
	var out := []
	var file := which.get_slice(":", 0)
	var piece := which.get_slice(":", 1) if ":" in which else ""
	if ResourceLoader.exists(NATURE + file + ".glb"):
		var root: Node = (load(NATURE + file + ".glb") as PackedScene).instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if piece == "" or String(mi.name).begins_with(piece):
				out.append((mi as MeshInstance3D).mesh)
		root.free()
	_meshes[id] = out
	return out


static var _crowns: Array[ShaderMaterial] = []     # leaves high enough to hide a man


## The trees open up between the camera and these places (none: they close).
static func open_for(eye: Vector3, places: PackedVector3Array) -> void:
	for l in _crowns:
		l.set_shader_parameter("men_n", mini(places.size(), 32))
		if not places.is_empty():
			l.set_shader_parameter("eye", eye)
			l.set_shader_parameter("men", places)


## A scan in this world's colour: leaves move in the wind, the rest keeps its
## photo. The scan's own mesh is left as it is.
static func _tinted(mesh: Mesh, tint: String, wind := 0.35) -> Mesh:
	var id := "tint_%d_%s" % [mesh.get_instance_id(), tint]
	if _meshes.has(id):
		return _meshes[id]
	var out := mesh.duplicate() as Mesh
	var high := mesh.get_aabb().size.y
	for i in mesh.get_surface_count():
		var src := mesh.surface_get_material(i) as BaseMaterial3D
		if src == null:
			continue
		if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and not src.emission_enabled:
			var l := ShaderMaterial.new()
			l.shader = load("res://scripts/battle/leaf.gdshader")
			l.set_shader_parameter("leaf", src.albedo_texture)
			l.set_shader_parameter("tint", _v(tint))
			l.set_shader_parameter("wind", wind)
			l.set_shader_parameter("tall", high)
			if high > 2.0:
				_crowns.append(l)
			out.surface_set_material(i, l)
		else:
			var b := src.duplicate() as BaseMaterial3D
			b.albedo_color = Color(tint) * 0.85
			b.metallic = 0.0
			if b.emission_enabled:
				b.emission_energy_multiplier *= 2.0
			out.surface_set_material(i, b)
	_meshes[id] = out
	return out


## Walls of cliff round the back of the field: three or four scans shoulder to
## shoulder, their faces to the fight, the hills climbing up behind them.
static func _cliffs(root: Node3D, key: String, c: Array, noise: FastNoiseLite, flat: Vector2, rng: RandomNumberGenerator, sun: Vector2) -> void:
	var files: Array = c[0]
	var walls := int(c[1])
	var turn := rng.randf_range(-0.2, 0.2)
	for k in walls:
		# (from left round the back to right; nothing behind the camera)
		var a := PI + (k - (walls - 1) / 2.0) * 1.25 + turn + rng.randf_range(-0.12, 0.12)
		var r := rng.randf_range(44.0, 50.0)
		var n := rng.randi_range(2, 3)
		var ends := []                 # [where round the field, how high the wall is there, its foot]
		for i in n:
			var got := _scan(String(files[rng.randi() % files.size()]))
			if got.is_empty():
				continue
			var mesh: Mesh = got[0]
			var s := rng.randf_range(float(c[3]) * 0.7, float(c[3]))
			var wide := mesh.get_aabb().size.x * s
			var high := mesh.get_aabb().size.y * s
			var p := Vector3(sin(a), 0, cos(a)) * (r + rng.randf_range(-3.0, 3.0))
			# It stands on the lowest ground under it.
			var side := Vector3(cos(a), 0, -sin(a))
			p.y = 1e9
			for t in [-0.45, -0.2, 0.0, 0.2, 0.45]:
				var q: Vector3 = p + side * wide * t
				p.y = minf(p.y, Terrain.height(noise, q.x, q.z, flat))
			# No two tops in one line: some stand deep in the hill, and they lean.
			p.y -= 0.8 + high * rng.randf_range(0.12, 0.5)
			var lean := Basis(Vector3.BACK, rng.randf_range(-0.09, 0.09)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.02))
			var m := MeshInstance3D.new()
			m.name = "Cliff"
			if String(c[2]) == "":
				m.mesh = mesh
				m.material_override = rock_mat(key, "boulder")
			else:
				m.mesh = _tinted(mesh, String(c[2]))
			m.transform = Transform3D(Basis(Vector3.UP, a + PI + rng.randf_range(-0.16, 0.16)) * lean * Basis.from_scale(Vector3(s, s * rng.randf_range(0.92, 1.2), s)), p)
			if _sunward(p, sun):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(m)
			var top := p.y + high
			if ends.is_empty():
				ends.append([a - wide * 0.46 / r, top])
			ends.resize(1)
			ends.append([a + wide * 0.46 / r, top])
			a += wide * rng.randf_range(0.76, 0.92) / r
		for e in ends:
			_wall_end(root, key, e[0], r, e[1], noise, flat, sun, rng)


## A scan of a cliff is cut off straight at its sides. Where a wall of them
## ends, a bluff of the same rock stands in front of the cut, and a lower one
## lets the wall down to the ground.
static func _wall_end(root: Node3D, key: String, a: float, r: float, top: float, noise: FastNoiseLite, flat: Vector2, sun: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 2:
		var at := Vector3(sin(a), 0, cos(a)) * (r + (1.5 if k == 0 else 4.0)) + Vector3(cos(a), 0, -sin(a)) * rng.randf_range(-1.0, 1.0)
		var low := _foot(noise, flat, at, 5.0)
		var h := (top - low) * (1.06 if k == 0 else 0.6) + 0.8
		if h < 2.0:
			continue
		var m := MeshInstance3D.new()
		m.name = "Bluff"
		m.mesh = _spire_mesh("butte", rng.randi() % 4)
		m.material_override = rock_mat(key, "boulder")
		var wide := clampf(h * 0.1, 0.55, 1.25) * (1.0 if k == 0 else 1.15)
		m.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(wide, h / 10.0, wide)), Vector3(at.x, low - 0.8, at.z))
		if _sunward(at, sun):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)


## The big single things: a rock arch, a great tree, a vent.
static func _heroes(root: Node3D, key: String, c: Array, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable, sun: Vector2) -> void:
	var got := _scan(String(c[0]))
	if got.is_empty():
		return
	var left := int(c[1])
	for tries in left * 2:
		if left == 0:
			break
		var mesh: Mesh = got[rng.randi() % got.size()]
		var s := rng.randf_range(float(c[2]), float(c[3]))
		var size := mesh.get_aabb().size * s
		var tree := String(c[0]).begins_with("tree")
		var room := 8.0 * s if tree else maxf(size.x, size.z) * (0.3 if size.x > 12.0 else 0.5)
		var p := _spot(noise, flat, inner, rng, free, room, size.y > 3.5, 41.0)
		for more in 4:                 # a big thing deserves a longer look round
			if p == Vector3.INF:
				p = _spot(noise, flat, inner, rng, free, room, size.y > 3.5, 41.0)
		if p == Vector3.INF:
			continue
		var m := MeshInstance3D.new()
		m.mesh = mesh if String(c[4]) == "" else _tinted(mesh, String(c[4]), 0.12)
		if String(c[4]) == "":
			if mesh.get_surface_count() > 1:      # a vent keeps its dark throat
				m.set_surface_override_material(0, rock_mat(key, "boulder"))
				if key == "mustafar":
					m.set_surface_override_material(1, CineLaat.glow_mat(Color(1.0, 0.36, 0.08), 1.6))
			else:
				m.material_override = rock_mat(key, "boulder")
		# An arch is seen side on, the rest any way round.
		var yaw := rng.randf() * TAU if not String(c[0]).begins_with("rock_arch") else rng.randf_range(-0.6, 0.6)
		var foot := p.y
		for q in [Vector3(size.x * 0.42, 0, 0), Vector3(-size.x * 0.42, 0, 0)]:
			var at: Vector3 = p + (q as Vector3).rotated(Vector3.UP, yaw)
			foot = minf(foot, Terrain.height(noise, at.x, at.z, flat))
		if not tree and not String(c[0]).begins_with("rock_arch"):
			foot = minf(foot, _foot(noise, flat, p, maxf(size.x, size.z) * 0.42))
		p.y = foot - 0.06 * size.y if not tree else p.y - 0.3
		m.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)
		if not tree:                   # nothing of it over the field itself
			var box := m.transform * mesh.get_aabb()
			if Rect2(-inner, inner * 2.0).grow(0.4).intersects(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
				m.free()
				continue
		left -= 1
		if size.y > 9.0 and _sunward(p, sun):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		if String(c[0]) == "vent":
			_smoke(root, p + Vector3(0, size.y * 0.8, 0), s, key == "mustafar")


## Steam out of a vent, or on Mustafar smoke lit from below.
static func _smoke(root: Node3D, at: Vector3, s: float, hot: bool) -> void:
	var g := CPUParticles3D.new()
	g.name = "Steam"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.5 * s
	g.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/fx/smoke_b.png")
	g.material_override = m
	g.amount = 16
	g.lifetime = 6.0
	g.preprocess = 6.0
	g.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	g.emission_sphere_radius = 0.2 * s
	g.direction = Vector3.UP
	g.spread = 8.0
	g.gravity = Vector3(0.16, 0.06, 0.0)
	g.initial_velocity_min = 0.6 * s
	g.initial_velocity_max = 1.0 * s
	g.angle_max = 360.0
	var grow := Curve.new()
	grow.max_value = 3.0
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.8))
	g.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.42, 0.14, 0.0) if hot else Color(0.9, 0.86, 0.8, 0.0))
	fade.set_color(1, Color(0.10, 0.08, 0.08, 0.0) if hot else Color(0.85, 0.82, 0.78, 0.0))
	fade.add_point(0.10, Color(0.85, 0.32, 0.10, 0.85) if hot else Color(0.88, 0.84, 0.78, 0.55))
	fade.add_point(0.40, Color(0.13, 0.09, 0.08, 0.75) if hot else Color(0.86, 0.83, 0.78, 0.36))
	g.color_ramp = fade
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = at
	root.add_child(g)
	if hot:
		var l := OmniLight3D.new()
		l.light_color = Color("ff6a24")
		l.light_energy = 2.2
		l.omni_range = 5.0 * s
		l.position = at + Vector3(0, 0.6 * s, 0)
		root.add_child(l)


## Where a tree's trunk stands in its own model.
const TREE_FOOT := {"tree_small": Vector3(-0.25, 0, -1.12), "tree_jungle": Vector3(-0.15, 0, -0.05)}


## One tree of the forest on its own, for a tile (cover to stand behind), its
## trunk in the middle.
static func tree(rng: RandomNumberGenerator) -> Node3D:
	var kind := "tree_small" if rng.randf() < 0.6 else "tree_jungle"
	var got := _scan(kind)
	if got.is_empty():
		return null
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = _tinted(got[0], "b8c890", 0.25)
	m.position = -(TREE_FOOT[kind] as Vector3)
	n.add_child(m)
	n.set_meta("size", m.mesh.get_aabb().size)      # (what EnvProps.fit_height goes by)
	return n


## Puddles, cracks, worn concrete and painted lines, laid over the ground as it
## rises and falls: one mesh a kind.
static func _marks(root: Node3D, c: Array, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator) -> void:
	var what := String(c[0])
	var file := "%sdecal_%s.png" % [Terrain.GROUND_DIR, what]
	if not ResourceLoader.exists(file):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var had := 0
	var n := 0
	for tries in int(c[1]) * 6:
		if had >= int(c[1]):
			break
		var p := Vector2(rng.randf_range(-inner.x - 9.0, inner.x + 9.0), rng.randf_range(-inner.y - 8.0, inner.y + 6.0))
		var long := rng.randf_range(float(c[2]), float(c[3]))
		var wide := long * rng.randf_range(0.6, 1.0)
		var yaw := rng.randf() * TAU
		if what == "stripes":          # painted along the slabs
			wide = 0.55
			yaw = (rng.randi() % 2) * PI / 2
			p = p.snapped(Vector2(1.7, 1.7))
		var low := 1e9
		var top := -1e9
		for q in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
			var at: Vector2 = p + (q as Vector2 * long).rotated(yaw)
			var h := Terrain.height(noise, at.x, at.y, flat)
			low = minf(low, h)
			top = maxf(top, h)
		if top - low > (0.10 if what == "puddle" else 0.35):
			continue                   # water does not lie on a slope
		had += 1
		var parts := 6
		for j in parts + 1:
			for i in parts + 1:
				var uv := Vector2(float(i) / parts, float(j) / parts)
				var at: Vector2 = p + ((uv - Vector2(0.5, 0.5)) * Vector2(long, wide)).rotated(yaw)
				st.set_uv(uv if what != "stripes" else Vector2(uv.x * long * 0.5, 0.1 + uv.y * 0.3))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(at.x, Terrain.height(noise, at.x, at.y, flat) + 0.035, at.y))
		for j in parts:
			for i in parts:
				var a := n + j * (parts + 1) + i
				for t in [a, a + 1, a + parts + 1, a + 1, a + parts + 2, a + parts + 1]:
					st.add_index(t)
		n += (parts + 1) * (parts + 1)
	if had == 0:
		return
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load(file)
	m.metallic = 0.0
	match what:
		"puddle":
			# (the mud shows through: under a black sky it was a hole in the ground)
			m.albedo_color = Color(0.36, 0.38, 0.42, 0.74)
			m.roughness = 0.03
			m.metallic = 0.4
			m.metallic_specular = 1.0
			# (and at night there is still some sky in it)
			m.emission_enabled = true
			m.emission = Color("4a5c7c")
			m.emission_energy_multiplier = 0.3
		"stripes":
			m.albedo_color = Color(0.8, 0.76, 0.7, 0.5)
			m.roughness = 0.9
		_:
			m.albedo_color = Color(0.75, 0.75, 0.78, 0.9)
			m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Marks_" + what
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Trees and tall plants, each in groves: one draw call a kind.
static func _grow(root: Node3D, c: Array, noise: FastNoiseLite, flat: Vector2, inner: Vector2, rng: RandomNumberGenerator, free: Callable) -> void:
	var got := _scan(String(c[0]))
	if got.is_empty():
		return
	var sets := []
	for m in got:
		sets.append([])
	var drift := FastNoiseLite.new()
	drift.seed = noise.seed + String(c[0]).hash() % 700
	drift.frequency = 0.05
	var left := int(c[1])
	var tries := left * 8
	while left > 0 and tries > 0:
		tries -= 1
		var p := Vector3(rng.randf_range(-43, 43), 0, rng.randf_range(-42, 36))
		var in_field := absf(p.x) < inner.x + 0.6 and absf(p.z) < inner.y + 0.6
		if in_field and String(c[4]) == "edge":
			continue
		if rng.randf() > smoothstep(-0.2, 0.25, drift.get_noise_2d(p.x, p.z)):
			continue
		var s := rng.randf_range(float(c[2]), float(c[3]))
		var k := rng.randi() % got.size()
		var size: Vector3 = (got[k] as Mesh).get_aabb().size * s
		# Low on the camera's side, and nothing in the way of the camp.
		if size.y > 2.6 and p.z > inner.y - 4.0:
			continue
		if not free.call(p, minf(size.x * 0.4, 2.0)):
			continue
		p.y = Terrain.height(noise, p.x, p.z, flat) - 0.03 * size.y
		sets[k].append(_stand(p, s, rng, 0.1))
		left -= 1
	for k in got.size():
		_many(root, _tinted(got[k], String(c[5]) if c.size() > 5 else "ffffff"), null, sets[k], true)
