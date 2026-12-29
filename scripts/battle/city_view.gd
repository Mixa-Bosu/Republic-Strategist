class_name CityView
extends Node3D
## A mission fought in a town (v0.118, Mission.info.city): the streets and the
## canal with its bridge (FieldMap has the tiles), the blocks of houses round
## the field on every world, their tanks and ours, and the command post.
## battle_view.gd asks for the floors before it builds anything (heights) and
## mission_view.gd makes one of these.

const ROAD := 0.03            # how high the asphalt lies, and what stands over it
const WALK := 0.13
const DECK := 0.07
const WATER := -3.0
const BED := -6.5
const TOWN := 43.0            # how far the streets run, from the middle of the field
const FAR := 60.0             # ... and the houses, where there is country to stand on
const DIR := "res://assets/ground/"

## What a town on each world is made of. wall / lit / lit2: tower.gdshader's
## colours, lights: how many windows are lit; tall: how high it is built;
## kinds: which of MapLand's towers further off; stone / skin: what the houses
## along the streets are built of, and round: how many of those are domed; road / slab: the asphalt's and the
## paving's tint; drift: how much of the country has blown in; water: "" (a
## canal), "dry" or "lava"; wet: rain on the stones.
const STYLES := {
	"geonosis": {"stone": "clay_block_wall", "skin": "e0a888", "round": 0.4, "wall": "6b4632", "lit": "ff9a4c", "lit2": "ffc890", "lights": 0.2, "tall": 0.8, "kinds": [0, 2, 1, 2], "road": "a08474", "slab": "d8a888", "drift": 0.5, "deep": "120c08", "shallow": "3a2618"},
	"mustafar": {"stone": "concrete_wall_004", "skin": "8c807a", "round": 0.0, "wall": "2c2624", "lit": "ff7a30", "lit2": "ffb060", "lights": 0.3, "tall": 1.0, "kinds": [0, 3, 1], "road": "8c807c", "slab": "7c7270", "drift": 0.3, "water": "lava"},
	"tatooine": {"stone": "clay_block_wall", "skin": "f4dcb4", "round": 0.5, "wall": "8c744e", "lit": "ffc880", "lit2": "ffe0b0", "lights": 0.16, "tall": 0.55, "kinds": [2, 3, 2], "road": "c4ac88", "slab": "e8cca0", "drift": 0.62, "water": "dry"},
	"ryloth": {"stone": "old_stone_wall", "skin": "f0d8a8", "round": 0.3, "wall": "7a6444", "lit": "ffc478", "lit2": "ffe0a8", "lights": 0.2, "tall": 0.7, "kinds": [0, 2, 3], "road": "b8a484", "slab": "e0c89c", "drift": 0.5, "deep": "0c1c1a", "shallow": "2c4a40"},
	"utapau": {"stone": "old_stone_wall", "skin": "e4d8c0", "round": 0.35, "wall": "6c6250", "lit": "ffd090", "lit2": "a8dcff", "lights": 0.22, "tall": 0.85, "kinds": [2, 1, 0], "road": "aca494", "slab": "d4c8b0", "drift": 0.42, "deep": "0c1a1e", "shallow": "28484c"},
	"kashyyyk": {"stone": "wood_trunk_wall", "skin": "d0b890", "round": 0.35, "wall": "3c3224", "lit": "ffb050", "lit2": "ffd890", "lights": 0.3, "tall": 0.8, "kinds": [2, 1, 2], "road": "9c9080", "slab": "a09880", "drift": 0.5, "deep": "081410", "shallow": "20382a"},
	"felucia": {"stone": "clay_block_wall", "skin": "b8c8a8", "round": 0.5, "wall": "3e4a3c", "lit": "ffd070", "lit2": "90ffd0", "lights": 0.28, "tall": 0.65, "kinds": [2, 0, 2], "road": "94988c", "slab": "a4b098", "drift": 0.5, "deep": "0a1c14", "shallow": "2a5038"},
	"christophsis": {"stone": "concrete_slab_wall", "skin": "a8b8d4", "round": 0.0, "wall": "2c3a50", "lit": "9adcff", "lit2": "d8f4ff", "lights": 0.4, "tall": 1.3, "kinds": [1, 0, 3, 1], "road": "8c98b0", "slab": "a8b8d4", "drift": 0.22, "deep": "061420", "shallow": "1c4664"},
	"mygeeto": {"stone": "concrete_wall_006", "skin": "ccd8e8", "round": 0.0, "wall": "5c6a7a", "lit": "ffd8a0", "lit2": "a8dcff", "lights": 0.3, "tall": 1.0, "kinds": [0, 3, 1], "road": "a0acbc", "slab": "c0ccdc", "drift": 0.55, "deep": "0c1e2c", "shallow": "4a7088"},
	"umbara": {"stone": "concrete_wall_004", "skin": "7c78a0", "round": 0.15, "wall": "1c1a2a", "lit": "a890ff", "lit2": "70f0ff", "lights": 0.42, "tall": 1.15, "kinds": [1, 3, 2, 1], "road": "7c7890", "slab": "8c88a8", "drift": 0.3, "deep": "0a0818", "shallow": "2c2458", "wet": 0.3},
	"mimban": {"stone": "old_stone_wall", "skin": "908a7e", "round": 0.1, "wall": "3c382f", "lit": "ffb464", "lit2": "ffe0b0", "lights": 0.14, "tall": 0.55, "kinds": [0, 3, 2], "road": "8a8272", "slab": "888072", "drift": 0.6, "deep": "14110b", "shallow": "3e3524", "wet": 0.35},
	"kamino": {"stone": "concrete_wall_006", "skin": "e0ecf8", "round": 0.55, "wall": "4c5660", "lit": "c8f0ff", "lit2": "ffffff", "lights": 0.4, "tall": 0.9, "kinds": [2, 3, 2], "road": "98a4b0", "slab": "b8c4d0", "drift": 0.0, "deep": "05101a", "shallow": "18384a", "wet": 0.6},
	"coruscant": {"stone": "concrete_wall_006", "skin": "a8a8b4", "round": 0.0, "wall": "2c303c", "lit": "ffb866", "lit2": "8cd0ff", "lights": 0.4, "tall": 1.4, "kinds": [0, 3, 0, 1], "road": "9c9ca4", "slab": "a8a8b0", "drift": 0.0, "deep": "080e14", "shallow": "203440"},
	"outpost": {"stone": "concrete_slab_wall", "skin": "e0ccb0", "round": 0.1, "wall": "5a4e40", "lit": "ffc888", "lit2": "a8d8ff", "lights": 0.24, "tall": 0.75, "kinds": [0, 3, 2], "road": "a49a8c", "slab": "c8b8a0", "drift": 0.42, "deep": "0e1614", "shallow": "30443c"},
}

var view: Node3D              # the BattleView
var mission: Mission
var kind := ""                # "canal", "streets" or "square"
var style := {}
var half := Vector2.ZERO      # half the field, in metres

var _mats := {}
var _spans: Array = []        # the bridge, a tile's width at a time
var _near: Array = []         # houses that can stand in the camera's way: [{box, mat, gone}]
var _look_in := 0.0
var _post := {}               # the command post: {sign, mat, arcs, lamp, ours}
var _t := 0.0


static func town(m: Mission) -> String:
	var k := String(m.info.get("city", "")) if m != null else ""
	return "square" if k == "hold" else k      # (the same square, and yours)


static func style_of(world: String) -> Dictionary:
	return STYLES.get(world, STYLES.outpost)


## What a town reads off the disk, for BattleLoads to read during the ride.
static func files(world: String) -> Array:
	var stone: String = style_of(world).stone
	var out := []
	for n in ["street", "canal", "tower", "house", "holo_mark"]:
		out.append("res://scripts/battle/%s.gdshader" % n)
	for f in ["asphalt_02", "concrete_tiles_02"]:
		for part in ["albedo", "normal", "rh"]:
			out.append("%s%s_%s.jpg" % [DIR, f, part])
	for f in [stone, "concrete_slab_wall", "metal_plates_013", "metal_plates_015"]:
		for part in ["albedo", "normal"]:
			if not out.has("%s%s_%s.jpg" % [DIR, f, part]):
				out.append("%s%s_%s.jpg" % [DIR, f, part])
	out.append(DIR + "tarred_gravel_albedo.jpg")
	return out


## The streets, in tiles: FieldMap's, and to the bridge from both sides.
static func roads(m: Mission) -> Array:
	var out: Array = (m.map.roads as Array).duplicate()
	if town(m) == "canal":
		var b: Rect2i = m.map.bridge
		out.append(Rect2i(0, b.position.y, b.position.x - 1, 3))
		out.append(Rect2i(b.end.x + 1, b.position.y, int(m.map.cols) - b.end.x - 1, 3))
	return out


## {tile: how high its floor lies} for every tile that isn't bare ground.
static func floors(m: Mission) -> Dictionary:
	var out := {}
	if town(m) == "":
		return out
	var all := Rect2i(0, 0, m.map.cols, m.map.rows)
	for r in roads(m):
		for c in FieldMap._cells((r as Rect2i).grow(1)):
			if all.has_point(c) and not out.has(c):
				out[c] = WALK
	for r in roads(m):
		for c in FieldMap._cells(r):
			out[c] = ROAD
	if town(m) == "square":
		for c in FieldMap._cells((m.zone as Rect2i).grow(1)):
			if all.has_point(c):
				out[c] = WALK
	for s in m.map.sites:
		for c in FieldMap._cells(s.rect):
			out.erase(c)
	if town(m) == "canal":
		var k: Rect2i = m.map.canal
		for c in FieldMap._cells(k.grow_individual(1, 0, 1, 0)):
			out[c] = WATER if k.has_point(c) else WALK
		for r in [m.map.bridge, m.map.catwalk]:
			for c in FieldMap._cells(r):
				out[c] = DECK
	return out


## The land a town stands on, for Terrain: as level as a table, with a ditch
## where the canal goes.
static func level(m: Mission, noise: FastNoiseLite, cols: int, _rows: int) -> void:
	noise.set_meta("hills", 0.0)
	noise.set_meta("pads", level_pads(m, cols))


static func level_pads(m: Mission, cols: int) -> Array:
	var out := [{"c": Vector2.ZERO, "half": Vector2(FAR, FAR), "level": 0.0, "ease": 12.0}]
	if town(m) == "canal":
		var k: Rect2i = m.map.canal
		out.append({"c": Vector2((k.position.x + k.size.x * 0.5 - cols * 0.5) * BattleView.CELL, 0.0), "half": Vector2(k.size.x * BattleView.CELL * 0.5 + 0.75, TOWN - 2.0), "level": BED, "ease": 0.1})
	return out


## What the ground between the streets is laid with (Terrain.GROUND's rows):
## slabs, and the world's own ground blown over them.
static func ground(world: String) -> Dictionary:
	var g: Dictionary = Terrain.ground_spec(world)
	if g.is_empty():
		return {}
	var s := style_of(world)
	var out := g.duplicate(true)
	out.erase("path")
	if float(s.drift) > 0.0:
		out.patch = (g.base as Array).duplicate()
		out.base = ["concrete_floor_damaged_01", 6.0, String(s.slab), 0.45]
		out.patches = float(s.drift)
	out.paving = 3
	out.hills = 0.0
	return out


func build(v: Node3D, m: Mission) -> void:
	view = v
	mission = m
	kind = town(m)
	style = style_of(view._world)
	half = Vector2(view.cols, view.rows) * BattleView.CELL * 0.5
	_lay_streets()
	if kind == "canal":
		_dig_canal()
		_span()
		_gangway()
	var rng := RandomNumberGenerator.new()
	rng.seed = view._noise.seed
	_houses(rng)
	_furnish(rng)
	if kind == "square":
		_command_post(m.map.landmark)


## What a man can't walk through or a bolt fly through (Solid).
func solids() -> Array:
	return [_post.foot] if not _post.is_empty() else []


# ================================================================ materials

func _photo(file: String, part: String) -> Texture2D:
	return load("%s%s_%s.jpg" % [DIR, file, part])


static func _v(c: String) -> Vector3:
	var k := Color(c)
	return Vector3(k.r, k.g, k.b)


## The street shader over a photo. `what`: 0 a road, 1 slabs.
func _paving(file: String, size: float, tint: String, what: int, drift: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/street.gdshader")
	m.set_shader_parameter("tex", _photo(file, "albedo"))
	m.set_shader_parameter("tex_n", _photo(file, "normal"))
	m.set_shader_parameter("tex_rh", _photo(file, "rh"))
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("tint", _v(tint))
	m.set_shader_parameter("kind", what)
	m.set_shader_parameter("drift", drift)
	var g: Dictionary = Terrain.ground_spec(view._world)
	if not g.is_empty():
		m.set_shader_parameter("dust", _photo(g.base[0], "albedo"))
		m.set_shader_parameter("dust_size", float(g.base[1]))
		m.set_shader_parameter("dust_tint", _v(g.base[2]))
		m.set_shader_parameter("dust_desat", float(g.base[3]))
	m.set_shader_parameter("wet", float(style.get("wet", 0.0)))
	if view.scars != null:
		m.set_shader_parameter("scars", view.scars.texture())
		m.set_shader_parameter("scars_wide", GroundScars.WIDE)
	return m


## A photo laid on from every side, for walls, girders and piers.
func _stone(file: String, size: float, tint: Color, metal := 0.0, rough := 0.85) -> StandardMaterial3D:
	var key := "%s%.1f%s" % [file, size, tint]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _photo(file, "albedo")
	m.normal_enabled = true
	m.normal_texture = _photo(file, "normal")
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / size
	m.metallic = metal
	m.roughness = rough
	_mats[key] = m
	return m


func _light(c: Color, power: float) -> StandardMaterial3D:
	var key := "light%s%.1f" % [c, power]
	if not _mats.has(key):
		_mats[key] = CineLaat.glow_mat(c, power)
	return _mats[key]


## Boxes that end up as one mesh for each material.
class Boxes:
	var _of := {}
	var _box := BoxMesh.new()

	func add(mat: Material, size: Vector3, at: Vector3, basis := Basis.IDENTITY) -> void:
		if not _of.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_of[mat] = st
		_box.size = size
		(_of[mat] as SurfaceTool).append_from(_box, 0, Transform3D(basis, at))

	func done(root: Node3D, shadow := true) -> void:
		for mat in _of:
			var n := MeshInstance3D.new()
			n.mesh = (_of[mat] as SurfaceTool).commit()
			n.material_override = mat
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow and not (mat is BaseMaterial3D and (mat as BaseMaterial3D).emission_enabled) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(n)


# ================================================================ the streets

func _metres(r: Rect2i) -> Rect2:
	return view._metres(r)


## A street's rect in metres; where it meets the edge of the field it runs on.
func _run_on(r: Rect2i) -> Rect2:
	var q := _metres(r)
	if r.size.x > r.size.y or kind != "streets":
		if r.position.x <= 0:
			q = q.merge(Rect2(-TOWN, q.position.y, 1.0, q.size.y))
		if r.end.x >= int(view.cols):
			q = q.merge(Rect2(TOWN - 1.0, q.position.y, 1.0, q.size.y))
	else:
		q = q.merge(Rect2(q.position.x, -TOWN, q.size.x, 1.0))
		q = q.merge(Rect2(q.position.x, TOWN - 1.0, q.size.x, 1.0))
	return q


func _lay_streets() -> void:
	var list := roads(mission)
	var laid := []
	for r in list:
		laid.append(_run_on(r))
	for i in laid.size():
		var q: Rect2 = laid[i]
		var m := _paving("asphalt_02", 4.0, String(style.road), 0, float(style.drift) * 0.55)
		var c := q.get_center()
		m.set_shader_parameter("rect", Vector4(c.x, c.y, q.size.x * 0.5, q.size.y * 0.5))
		m.set_shader_parameter("along_x", q.size.x > q.size.y)
		for j in laid.size():
			if j != i and (laid[j] as Rect2).intersects(q):
				var o: Rect2 = (laid[j] as Rect2).intersection(q)
				m.set_shader_parameter("cross_at", Vector4(o.get_center().x, o.get_center().y, o.size.x * 0.5, o.size.y * 0.5))
		var pm := PlaneMesh.new()
		pm.size = q.size
		var n := MeshInstance3D.new()
		n.mesh = pm
		n.material_override = m
		n.position = Vector3(c.x, ROAD - 0.004 * i, c.y)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	# The pavement: tile by tile on the field, in long strips beyond it.
	var slab := _paving("concrete_tiles_02", 5.0, String(style.slab), 1, float(style.drift) * 0.8)
	if kind == "square":
		var z := _metres(mission.zone)
		slab.set_shader_parameter("ring", Vector4(z.get_center().x, z.get_center().y, 2.6, 4.6))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in view._floors:
		if is_equal_approx(float(view._floors[c]), WALK):
			_slab_tile(st, c)
	for i in laid.size():
		var q: Rect2 = laid[i]
		for side: float in [-1.0, 1.0]:
			if q.size.x > q.size.y:
				for x in [[q.position.x, -half.x], [half.x, q.end.x]]:
					if float(x[1]) - float(x[0]) > 0.5:
						_slab_strip(st, Rect2(float(x[0]), q.get_center().y + side * (q.size.y * 0.5 + 0.85) - 0.85, float(x[1]) - float(x[0]), 1.7))
			else:
				for y in [[q.position.y, -half.y], [half.y, q.end.y]]:
					if float(y[1]) - float(y[0]) > 0.5:
						_slab_strip(st, Rect2(q.get_center().x + side * (q.size.x * 0.5 + 0.85) - 0.85, float(y[0]), 1.7, float(y[1]) - float(y[0])))
	var walk := MeshInstance3D.new()
	walk.mesh = st.commit()
	walk.material_override = slab
	walk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(walk)


func _slab_tile(st: SurfaceTool, c: Vector2i) -> void:
	var r := _metres(Rect2i(c, Vector2i.ONE))
	_slab_strip(st, r, [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].map(func(d): return float(view._floors.get(c + d, 0.0)) < WALK - 0.01))


## A slab with its top at WALK and a side where one is asked for (left, right,
## far, near).
func _slab_strip(st: SurfaceTool, r: Rect2, sides := [true, true, true, true]) -> void:
	var a := Vector3(r.position.x, WALK, r.position.y)
	var b := Vector3(r.end.x, WALK, r.position.y)
	var c := Vector3(r.end.x, WALK, r.end.y)
	var d := Vector3(r.position.x, WALK, r.end.y)
	_face(st, a, b, c, d, Vector3.UP)
	var low := Vector3(0, -WALK - 0.02, 0)
	if sides[0]:
		_face(st, d + low, a + low, a, d, Vector3.LEFT)
	if sides[1]:
		_face(st, b + low, c + low, c, b, Vector3.RIGHT)
	if sides[2]:
		_face(st, a + low, b + low, b, a, Vector3.FORWARD)
	if sides[3]:
		_face(st, c + low, d + low, d, c, Vector3.BACK)


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_uv(Vector2(p.x, p.z) * 0.1)
		st.add_vertex(p)


# ================================================================ the canal

var _canal := Rect2()

func _dig_canal() -> void:
	_canal = _metres(mission.map.canal)
	var x0 := _canal.position.x
	var x1 := _canal.end.x
	var long := TOWN * 2.0 - 2.0
	var wall := _stone("concrete_slab_wall", 4.0, Color(String(style.slab)).darkened(0.35))
	var lip := _stone("concrete_wall_006", 3.0, Color(String(style.slab)).darkened(0.22))
	var dark := _stone("metal_plates_013", 2.0, Color("4a4e55"), 0.4, 0.6)
	var glow := _light(Color(String(style.lit2)), 1.6)
	var k := Boxes.new()
	for s: float in [-1.0, 1.0]:
		var x := x0 if s < 0.0 else x1
		# (The wall stands a little out into the canal: the ground behind it slopes.)
		k.add(wall, Vector3(0.62, -BED, long), Vector3(x - s * 0.02, BED * 0.5 + 0.05, 0))
		# (The edge stone stops where the bridge and the gangway come ashore.)
		var gaps := [_metres(mission.map.bridge), _metres(mission.map.catwalk)]
		gaps.sort_custom(func(a, b): return a.position.y < b.position.y)
		var z0 := -long * 0.5
		for g: Rect2 in gaps + [Rect2(0, long * 0.5, 0, 0)]:
			if g.position.y - z0 > 0.05:
				k.add(lip, Vector3(0.5, 0.16, g.position.y - z0), Vector3(x - s * 0.1, WALK + 0.02, (z0 + g.position.y) * 0.5))
			z0 = maxf(z0, g.end.y)
		k.add(glow, Vector3(0.05, 0.06, long), Vector3(x - s * 0.36, -0.32, 0))
		# Ribs down the wall, and a pipe along it.
		for i in 20:
			k.add(lip, Vector3(0.34, 2.9, 0.5), Vector3(x - s * 0.34, -1.6, lerpf(-long * 0.5 + 2.0, long * 0.5 - 2.0, i / 19.0)))
		k.add(dark, Vector3(0.24, 0.24, long), Vector3(x - s * 0.44, -1.15, 0))
		# The quay beyond the field.
		for z: float in [-1.0, 1.0]:
			var from := half.y
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_slab_strip(st, Rect2(x + (-1.7 if s < 0.0 else 0.0), from if z > 0.0 else -long * 0.5, 1.7, long * 0.5 - from))
			var q := MeshInstance3D.new()
			q.mesh = st.commit()
			q.material_override = _paving("concrete_tiles_02", 5.0, String(style.slab), 1, float(style.drift) * 0.8)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q)
	# Where it goes underground, under the houses at either end.
	for z: float in [-1.0, 1.0]:
		var at := z * (long * 0.5 - 1.0)
		k.add(wall, Vector3(_canal.size.x + 3.0, 2.6, 2.4), Vector3((x0 + x1) * 0.5, 0.2, at))
		k.add(lip, Vector3(_canal.size.x + 3.6, 0.3, 2.9), Vector3((x0 + x1) * 0.5, 1.55, at))
		k.add(_stone("dark_rock", 3.0, Color("08080a")), Vector3(_canal.size.x, 6.0, 0.4), Vector3((x0 + x1) * 0.5, -3.6, at + z * 0.6))
	k.done(self)
	if String(style.get("water", "")) == "dry":
		return
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(_canal.size.x, long)
	water.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/canal.gdshader")
	m.set_shader_parameter("mid", _canal.get_center().x)
	m.set_shader_parameter("half_w", _canal.size.x * 0.5 - 0.3)
	if String(style.get("water", "")) == "lava":
		m.set_shader_parameter("heat", 1.0)
		m.set_shader_parameter("pace", 0.25)
	else:
		m.set_shader_parameter("deep", _v(style.deep))
		m.set_shader_parameter("shallow", _v(style.shallow))
	water.material_override = m
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(_canal.get_center().x, WATER, 0)
	add_child(water)
	if String(style.get("water", "")) == "lava":
		for i in 4:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.42, 0.14)
			l.omni_range = 11.0
			l.light_energy = 1.6
			l.position = Vector3(_canal.get_center().x, -1.4, lerpf(-half.y, half.y, (i + 0.5) / 4.0))
			add_child(l)


## The bridge: a road's width of deck in five lengths, each its own piece, so
## that it can come down.
func _span() -> void:
	var r := _metres(mission.map.bridge)
	var steel := _stone("metal_plates_013", 2.4, Color("7c838c"), 0.45, 0.55)
	var dark := _stone("metal_plates_015", 2.0, Color("3c4149"), 0.45, 0.6)
	var stone := _stone("concrete_slab_wall", 4.0, Color(String(style.slab)).darkened(0.35))
	var glow := _light(Color("ffc46a"), 1.7)
	var road := _paving("asphalt_02", 4.0, String(style.road), 0, float(style.drift) * 0.5)
	road.set_shader_parameter("rect", Vector4(r.get_center().x, r.get_center().y, r.size.x * 0.5, r.size.y * 0.5))
	road.set_shader_parameter("along_x", true)
	var n := int(mission.map.bridge.size.x)
	var wide := r.size.y
	for i in n:
		var s := Node3D.new()
		s.position = Vector3(r.position.x + (i + 0.5) * r.size.x / n, 0, r.get_center().y)
		add_child(s)
		var k := Boxes.new()
		var long := r.size.x / n
		k.add(steel, Vector3(long - 0.03, 0.34, wide + 0.5), Vector3(0, DECK - 0.18, 0))
		for z: float in [-1.0, 1.0]:
			# A girder either side, its flange, and the light along the kerb.
			k.add(steel, Vector3(long - 0.03, 0.72, 0.26), Vector3(0, -0.1, z * (wide * 0.5 + 0.2)))
			k.add(dark, Vector3(long - 0.03, 0.1, 0.44), Vector3(0, 0.28, z * (wide * 0.5 + 0.2)))
			k.add(dark, Vector3(0.16, 0.74, 0.34), Vector3(-long * 0.5 + 0.2, -0.1, z * (wide * 0.5 + 0.24)))
			k.add(glow, Vector3(long - 0.5, 0.05, 0.03), Vector3(0, 0.17, z * (wide * 0.5 + 0.055)))
			k.add(dark, Vector3(long - 0.03, 0.6, 0.2), Vector3(0, -0.6, z * wide * 0.28))
		k.done(s)
		var top := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(long, wide)
		top.mesh = pm
		top.material_override = road
		top.position.y = DECK + 0.002
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(top)
		_spans.append(s)
	# Two piers in the water, and a lit post at each corner.
	var p := Boxes.new()
	for x: float in [-1.0, 1.0]:
		var at := r.get_center().x + x * r.size.x * 0.2
		p.add(stone, Vector3(0.95, -BED - 1.0, wide * 0.82), Vector3(at, BED * 0.5 - 0.6, r.get_center().y))
		p.add(stone, Vector3(1.4, 0.5, wide * 0.95), Vector3(at, -1.05, r.get_center().y))
		for z: float in [-1.0, 1.0]:
			var post := Vector3(r.get_center().x + x * (r.size.x * 0.5 - 0.42), 0, r.get_center().y + z * (wide * 0.5 + 0.62))
			p.add(steel, Vector3(0.5, 3.6, 0.5), post + Vector3(0, 0.3, 0))
			p.add(dark, Vector3(0.62, 0.3, 0.62), post + Vector3(0, 0.6, 0))
			p.add(dark, Vector3(0.62, 0.16, 0.62), post + Vector3(0, 2.16, 0))
			p.add(glow, Vector3(0.36, 0.3, 0.36), post + Vector3(0, 2.36, 0))
	p.done(self)


## The gangway: a grating one man wide, rails you can shoot through.
func _gangway() -> void:
	var r := _metres(mission.map.catwalk)
	var c := r.get_center()
	var grate := _stone("metal_plates_015", 0.9, Color("767d86"), 0.5, 0.5)
	var dark := _stone("metal_plates_013", 2.0, Color("3c4149"), 0.45, 0.6)
	var k := Boxes.new()
	k.add(grate, Vector3(r.size.x + 0.5, 0.1, 1.36), Vector3(c.x, DECK - 0.05, c.y))
	for z: float in [-1.0, 1.0]:
		k.add(dark, Vector3(r.size.x + 0.4, 0.24, 0.1), Vector3(c.x, DECK - 0.1, c.y + z * 0.7))
		for h: float in [0.5, 0.92]:
			k.add(dark, Vector3(r.size.x, 0.045, 0.045), Vector3(c.x, DECK + h, c.y + z * 0.7))
		for i in 6:
			k.add(dark, Vector3(0.06, 0.95, 0.06), Vector3(lerpf(r.position.x + 0.1, r.end.x - 0.1, i / 5.0), DECK + 0.47, c.y + z * 0.7))
	for i in 3:
		k.add(dark, Vector3(0.14, 0.14, 1.5), Vector3(lerpf(r.position.x + 1.0, r.end.x - 1.0, i / 2.0), DECK - 0.2, c.y))
	k.done(self)


## Where the charge of generator rect `r` hangs: on the girder beside its tile.
func charge_at(r: Rect2i) -> Vector3:
	var b := _metres(mission.map.bridge)
	var t := _metres(r).get_center()
	var far := t.y < b.get_center().y
	return Vector3(t.x, 0.5, b.get_center().y + (b.size.y * 0.5 + 0.34) * (-1.0 if far else 1.0))


## They blow it. Length by length, from the middle, and whoever is on it goes
## down with it.
func blow_bridge(hits: Array) -> float:
	var r := _metres(mission.map.bridge)
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	view.look_at_place(mid, 24.0, 40.0)
	view.after(0.9, func():
		# (Nothing to lie on there any more: whatever comes off them goes under.)
		for c in FieldMap._cells(mission.map.bridge):
			view._floors[c] = WATER - 1.2
		view.fx.flash(mid + Vector3(0, 2.0, 0), Color(1.0, 0.8, 0.5), 14.0, 26.0, 0.5)
		view._blown(mid, hits)
		view._shatter(mid, 3.4)
		for h in hits:
			_drown(h.u)
		# (And whoever lay on it already.)
		for v: Dictionary in view._units.values():
			if not v.get("fallen", false) or hits.any(func(h): return view._units.get(h.u.t.uid, {}) == v) or not is_instance_valid(v.node):
				continue
			if not r.has_point(Vector2(v.node.position.x, v.node.position.z)):
				continue
			if is_instance_valid(v.label):
				(v.label as Node3D).hide()
			view.at_rest(v)
			if is_instance_valid(v.get("rag")):
				for n: Node3D in (v.rag as Ragdoll).dropped:
					if is_instance_valid(n) and not n is BoneAttachment3D:
						_sink(n, randf_range(0.0, 0.25))
			var wreck = v.get("wreck")
			_sink(wreck if is_instance_valid(wreck) else v.node, randf_range(0.0, 0.25)))
	for i in _spans.size():
		var s: Node3D = _spans[i]
		view.after(0.9 + absf(i - 2.0) * 0.16, func(): _drop_span(s, i))
	view.after(0.95, func(): Sfx.play("bridge_fall"))
	view.after(1.0, func():
		for c in FieldMap._cells(mission.map.bridge):
			if view._cover.has(c) and is_instance_valid(view._cover[c]):
				_sink(view._cover[c], randf_range(0.0, 0.25)))
	return 3.4


func _drop_span(s: Node3D, i: int) -> void:
	var at := s.position
	for z: float in [-1.6, 1.6]:
		view.fx.explosion(at + Vector3(randf_range(-0.4, 0.4), 0.3, z), 1.25, Color(1.0, 0.72, 0.38), false)
	view.fx.sparks(at + Vector3(0, 0.4, 0), Vector3.UP, 26, Color(1.0, 0.7, 0.3), 2.2)
	view.fx.puff(at + Vector3(0, 0.8, 0), 9, Color(0.14, 0.13, 0.12, 0.85), 2.4, 3.0, 2.8)
	Sfx.play_from("boom_grenade", self, at, 1.0, 0.1, 0.9)
	var rest := WATER + randf_range(-0.7, 0.1)
	var tw := s.create_tween()
	tw.tween_property(s, "position:y", 0.5, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position:y", rest, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "rotation", Vector3(randf_range(-0.35, 0.35), randf_range(-0.25, 0.25), (2.0 - i) * 0.2 + randf_range(-0.2, 0.2)), 0.7)
	tw.tween_callback(func(): splash(Vector3(at.x, WATER, at.z), 1.0))


## A column of water and the spray that comes down from it (or the dust of a
## dry bed).
func splash(at: Vector3, big := 1.0) -> void:
	var dry := String(style.get("water", "")) != ""
	Sfx.play_from("cover_smash" if dry else "water_splash", self, at, 0.0 if big > 0.8 else -4.0)
	var col := Color(view.fx.dust, 0.7) if dry else Color(0.8, 0.88, 0.92, 0.7)
	view.fx.puff(at + Vector3(0, 0.3, 0), 14, col, 1.7 * big, 3.4 * big, 1.3)
	view.fx.puff(at + Vector3(0, 0.1, 0), 10, Color(col, 0.45), 2.6 * big, 0.8, 1.6)


func _drown(u: Dictionary) -> void:
	var v: Dictionary = view._units.get(u.t.uid, {})
	if v.is_empty():
		return
	view.after(0.35, func():
		if not is_instance_valid(v.node):
			return
		var rag = v.get("rag")
		if is_instance_valid(rag):
			# (Limp, he falls by himself once there is nothing under him.)
			(rag as Ragdoll).falls_through()
			view.after(0.75, func():
				if is_instance_valid(v.node):
					splash(Vector3(v.node.position.x, WATER, v.node.position.z), 0.6)
					v.node.hide()
					(rag as Ragdoll).clear_up())
			return
		var tw: Tween = v.node.create_tween()
		tw.tween_property(v.node, "position:y", WATER - 1.6, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			splash(Vector3(v.node.position.x, WATER, v.node.position.z), 0.6)
			v.node.hide()))


func _sink(n: Node3D, delay: float) -> void:
	view.after(delay, func():
		if not is_instance_valid(n):
			return
		var tw := n.create_tween().set_parallel()
		tw.tween_property(n, "position:y", WATER - 1.4, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation", n.rotation + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 0.8)
		tw.chain().tween_callback(n.hide))


# ================================================================ the houses

func _tower_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/tower.gdshader")
	m.set_shader_parameter("wall", _v(style.wall))
	m.set_shader_parameter("lit", _v(style.lit))
	m.set_shader_parameter("lit2", _v(style.lit2))
	m.set_shader_parameter("lights", float(style.lights))
	return m


## Rows of houses with streets between them, all round the field: low where
## the camera looks from, the skyline at the back.
func _houses(rng: RandomNumberGenerator) -> void:
	var paved: bool = MapLand.paved(view._world)
	var reach := TOWN - 1.5 if paved else FAR
	var keep: Array[Rect2] = [Rect2(-half, half * 2.0).grow(2.6)]
	for r in roads(mission):
		keep.append(_run_on(r).grow(2.0))
	if kind == "canal":
		keep.append(Rect2(_canal.position.x, -TOWN, _canal.size.x, TOWN * 2.0).grow(2.2))
	var lz: Dictionary = view._lz
	if not lz.is_empty():
		keep.append(Rect2(float(lz.x) - 11.0, float(lz.z) - 11.5, float(lz.edge) - float(lz.x) + 12.0, 24.0))
	var sun := Vector2(sin(view._sun.rotation.y), cos(view._sun.rotation.y))
	var steep: float = maxf(0.25, tan(absf(view._sun.rotation.x)))
	# Rows: those level with the field, then outward both ways.
	var rows := []
	var z := -half.y - 2.6
	while z > -reach:
		var d := rng.randf_range(8.0, 11.5)
		rows.append([z - d, d])
		z -= d + (4.6 if rows.size() % 2 == 0 else 1.0)
	z = half.y + 2.6
	while z < reach:
		var d := rng.randf_range(8.0, 11.5)
		rows.append([z, d])
		z += d + (4.6 if rows.size() % 2 == 0 else 1.0)
	z = -half.y - 2.6
	while z < half.y:
		var d := minf(rng.randf_range(8.0, 11.0), half.y + 2.6 - z)
		if d < 5.0:
			break
		rows.append([z, d])
		z += d + 1.0
	var far := [[], [], [], []]
	for row in rows:
		var x := -reach
		while x < reach:
			var w := rng.randf_range(7.0, 13.0)
			var lot := Rect2(x, float(row[0]), w, float(row[1]))
			var fits := false
			for shrink in [1.0, 0.75, 0.55]:
				lot.size.x = w * shrink
				if lot.size.x >= 5.0 and not keep.any(func(k): return (k as Rect2).intersects(lot)):
					fits = true
					break
			if not fits:
				x += 1.2
				continue
			x += lot.size.x + (0.7 if rng.randf() < 0.7 else 3.4)
			var c := lot.get_center()
			if c.length() > reach * 1.25 or paved and maxf(absf(c.x) + lot.size.x * 0.5, absf(c.y) + lot.size.y * 0.5) > reach + 1.0:
				continue
			_house(rng, lot, sun, steep, far)
	var mat := _tower_mat()
	for k in 4:
		MapLand._many(self, MapLand._tower_mesh(k), mat, far[k], false)


func _house(rng: RandomNumberGenerator, lot: Rect2, sun: Vector2, steep: float, far: Array) -> void:
	var c := lot.get_center()
	var out := Vector2(maxf(0.0, absf(c.x) - half.x), maxf(0.0, absf(c.y) - half.y)).length()      # metres from the field
	var t := clampf(out / 42.0, 0.0, 1.0)
	var tall := float(style.tall)
	var h := 0.0
	if c.y > half.y * 0.6:
		h = lerpf(rng.randf_range(3.2, 5.0), rng.randf_range(4.5, 9.0), t)       # (the camera looks over these)
	elif absf(c.x) > half.x:
		h = lerpf(rng.randf_range(4.5, 8.0), rng.randf_range(9.0, 24.0), t) * tall
	else:
		h = lerpf(rng.randf_range(6.0, 10.0), rng.randf_range(12.0, 40.0), t) * tall
	h = maxf(h, 3.0)
	var lz: Dictionary = view._lz
	if not lz.is_empty() and c.x < -half.x + 4.0 and c.y > float(lz.z) - 14.0:
		h = minf(h, 5.0)          # (the gunship comes in over these)
	if out > 26.0:
		var kinds: Array = style.kinds
		var k: int = kinds[rng.randi() % kinds.size()]
		if h < 11.0 and k == 1:
			k = 3
		var b := Basis(Vector3.UP, (rng.randi() % 4) * PI / 2)
		# (A quarter turn swaps its sides.)
		var size := Vector3(lot.size.x, h, lot.size.y) if absf(b.x.x) > 0.5 else Vector3(lot.size.y, h, lot.size.x)
		if k in [1, 2]:
			size.x = minf(size.x, size.z)
			size.z = size.x
		(far[k] as Array).append(Transform3D(b.scaled_local(size), Vector3(c.x, -0.4, c.y)))
		return
	var made := House.new(rng)
	made.build(Vector3(lot.size.x, h, lot.size.y), rng.randf() < float(style.round))
	var n := MeshInstance3D.new()
	n.mesh = made.done()
	n.position = Vector3(c.x, -0.05, c.y)
	var m := _house_mat()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	# (What stands sunward and high would put the whole field in the dark.)
	if h < 6.5 or c.dot(sun) < 0.0 or out > h / steep:
		var s := MeshInstance3D.new()
		s.mesh = n.mesh
		s.position = n.position
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(s)
	_near.append({"box": AABB(Vector3(lot.position.x, -0.5, lot.position.y), Vector3(lot.size.x, h + 0.5, lot.size.y)).grow(0.3), "mat": m, "gone": 0.0, "want": 0.0, "node": n})


var _house_first: ShaderMaterial

func _house_mat() -> ShaderMaterial:
	if _house_first == null:
		_house_first = ShaderMaterial.new()
		_house_first.shader = load("res://scripts/battle/house.gdshader")
		_house_first.set_shader_parameter("stone", _photo(style.stone, "albedo"))
		_house_first.set_shader_parameter("stone_n", _photo(style.stone, "normal"))
		_house_first.set_shader_parameter("roof", _photo("tarred_gravel", "albedo"))
		_house_first.set_shader_parameter("size", 3.4)
		_house_first.set_shader_parameter("tint", _v(style.skin))
		_house_first.set_shader_parameter("roof_tint", _v(style.skin).lerp(Vector3(0.8, 0.82, 0.86), 0.55))
		_house_first.set_shader_parameter("trim", _v(style.wall).lerp(Vector3(0.24, 0.26, 0.3), 0.4))
		_house_first.set_shader_parameter("lit", _v(style.lit))
		_house_first.set_shader_parameter("lit2", _v(style.lit2))
		_house_first.set_shader_parameter("lights", minf(0.8, float(style.lights) * 1.5))
		_house_first.set_shader_parameter("wet", float(style.get("wet", 0.0)))
	return _house_first.duplicate()


## One house as one mesh, its foot on y = 0 round its own middle: blocks set
## on and against each other or a domed drum, with parapets, ledges, pillars
## at the corners and machines on the roof (house.gdshader dresses it).
class House:
	const WALL := 0.0
	const ROOF := 0.25
	const TRIM := 0.5
	const PLAIN := 0.75
	var _st := SurfaceTool.new()
	var _rng: RandomNumberGenerator
	var _num := 0.0

	func _init(rng: RandomNumberGenerator) -> void:
		_rng = rng
		_num = rng.randf()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func done() -> ArrayMesh:
		return _st.commit()

	func build(size: Vector3, domed: bool) -> void:
		if domed and size.y < 14.0:
			_drum(size)
			return
		var w := size.x
		var d := size.z
		var h := size.y
		match _rng.randi() % 4 if h > 5.0 else _rng.randi() % 2:
			0:
				block(Vector2.ZERO, Vector2(w, d), 0.0, h, true)
			1:
				# Two of them against each other, one lower.
				var part := _rng.randf_range(0.4, 0.62)
				var low := h * _rng.randf_range(0.55, 0.8)
				var s := 1.0 if _rng.randf() < 0.5 else -1.0
				block(Vector2(s * w * (part * 0.5 - 0.5), 0), Vector2(w * part, d), 0.0, h, true)
				block(Vector2(s * w * part * 0.5, 0), Vector2(w * (1.0 - part), d * _rng.randf_range(0.8, 1.0)), 0.0, low, true)
			2:
				# A tower set back on its foot.
				var foot := h * _rng.randf_range(0.35, 0.55)
				block(Vector2.ZERO, Vector2(w, d), 0.0, foot, false)
				var k := Vector2(w, d) * _rng.randf_range(0.6, 0.78)
				block((Vector2(w, d) - k) * 0.5 * Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8)), k, foot, h, true)
			_:
				var foot := h * _rng.randf_range(0.6, 0.75)
				block(Vector2.ZERO, Vector2(w, d), 0.0, foot, true)
				var k := Vector2(w * _rng.randf_range(0.34, 0.5), d * _rng.randf_range(0.5, 0.8))
				block((Vector2(w, d) - k) * 0.5 * Vector2(1.0 if _rng.randf() < 0.5 else -1.0, _rng.randf_range(-0.6, 0.6)), k, foot, h, false)

	## Four walls with windows, pillars at the corners, a ledge, a parapet and
	## the roof inside it.
	func block(at: Vector2, size: Vector2, y0: float, y1: float, busy: bool) -> void:
		var a := at - size * 0.5
		var b := at + size * 0.5
		var c := [Vector2(a.x, b.y), Vector2(b.x, b.y), Vector2(b.x, a.y), Vector2(a.x, a.y)]
		for i in 4:
			wall(c[i], c[(i + 1) % 4], y0, y1, WALL)
			if y1 - y0 > 2.6:
				box(Vector3(c[i].x, (y0 + y1) * 0.5, c[i].y), Vector3(0.42, y1 - y0, 0.42), TRIM if _num > 0.55 else PLAIN)
		var rim := 0.5
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			box(Vector3(at.x, y1 + rim * 0.5 - 0.1, at.y + s * size.y * 0.5), Vector3(size.x + 0.34, rim + 0.2, 0.3), PLAIN)
			box(Vector3(at.x + s * size.x * 0.5, y1 + rim * 0.5 - 0.1, at.y), Vector3(0.3, rim + 0.2, size.y + 0.34), PLAIN)
			box(Vector3(at.x, y1 - 0.42, at.y + s * size.y * 0.5), Vector3(size.x + 0.5, 0.14, 0.5), TRIM)
			box(Vector3(at.x + s * size.x * 0.5, y1 - 0.42, at.y), Vector3(0.5, 0.14, size.y + 0.5), TRIM)
		top(a, b, y1)
		if y0 < 0.1 and y1 > 4.0:
			# A canopy along the street, on one side or two.
			for i in 4:
				if _rng.randf() < 0.45:
					var m: Vector2 = (c[i] + c[(i + 1) % 4]) * 0.5
					var out := (m - at).normalized()
					var long: float = c[i].distance_to(c[(i + 1) % 4]) * _rng.randf_range(0.3, 0.7)
					box(Vector3(m.x + out.x * 0.5, 2.62, m.y + out.y * 0.5), Vector3(absf(out.y) * long + absf(out.x) * 1.1, 0.12, absf(out.x) * long + absf(out.y) * 1.1), TRIM)
		if busy:
			_machines(at, size - Vector2(1.4, 1.4), y1)

	## What stands on a roof: a hut with a door, boxes that hum, a mast.
	func _machines(at: Vector2, room: Vector2, y: float) -> void:
		if room.x < 1.0 or room.y < 1.0:
			return
		var spot := func(r: Vector2) -> Vector2:
			var k := (room - r).max(Vector2.ZERO) * 0.5
			return at + Vector2(_rng.randf_range(-k.x, k.x), _rng.randf_range(-k.y, k.y))
		if room.x > 4.0 and room.y > 4.0:
			var s := Vector2(_rng.randf_range(1.8, 2.6), _rng.randf_range(1.8, 2.8))
			var p: Vector2 = spot.call(s)
			box(Vector3(p.x, y + 1.1, p.y), Vector3(s.x, 2.2, s.y), PLAIN)
			box(Vector3(p.x, y + 2.24, p.y), Vector3(s.x + 0.24, 0.12, s.y + 0.24), TRIM)
		for i in _rng.randi_range(2, 5):
			var s := Vector2(_rng.randf_range(0.6, 1.6), _rng.randf_range(0.6, 1.3))
			var p: Vector2 = spot.call(s)
			var h := _rng.randf_range(0.4, 1.0)
			box(Vector3(p.x, y + h * 0.5, p.y), Vector3(s.x, h, s.y), TRIM)
			box(Vector3(p.x, y + h + 0.03, p.y), Vector3(s.x * 0.7, 0.07, s.y * 0.7), PLAIN)
		if _rng.randf() < 0.6:
			var p: Vector2 = spot.call(Vector2(0.4, 0.4))
			var h := _rng.randf_range(2.4, 4.4)
			box(Vector3(p.x, y + h * 0.5, p.y), Vector3(0.08, h, 0.08), TRIM)
			for k in 3:
				box(Vector3(p.x, y + h * (0.6 + 0.16 * k), p.y), Vector3(0.9 - 0.22 * k, 0.05, 0.05), TRIM)
		if _rng.randf() < 0.5:
			# A pipe across it.
			var z: float = (spot.call(Vector2.ZERO) as Vector2).y
			box(Vector3(at.x, y + 0.22, z), Vector3(room.x, 0.2, 0.2), TRIM)

	## A round house under a dome, with a lower one leaning on it.
	func _drum(size: Vector3) -> void:
		var r := minf(size.x, size.z) * 0.5
		var s := 1.0 if _rng.randf() < 0.5 else -1.0
		var spare := size.x - r * 2.0
		var at := Vector2(-s * spare * 0.5, 0) if spare > 0.0 else Vector2.ZERO
		var h := size.y * 0.72
		var n := 28
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var p := at + Vector2(cos(a), -sin(a)) * r
			var q := at + Vector2(cos(b), -sin(b)) * r
			wall(p, q, 0.0, h, WALL, TAU * r * i / n, TAU * r, true, at)
			var o := 1.0 + 0.22 / r
			_ledge(at, a, b, r, r * o, h - 0.12, h + 0.14)
			# The dome, in rings.
			for k in 6:
				var u0 := k / 6.0 * PI * 0.5
				var u1 := (k + 1) / 6.0 * PI * 0.5
				var rise := size.y - h
				var g := func(ang: float, u: float) -> Vector3:
					return Vector3(at.x + cos(ang) * cos(u) * r * 0.96, h + sin(u) * rise, at.y - sin(ang) * cos(u) * r * 0.96)
				var pts := [g.call(a, u0), g.call(b, u0), g.call(b, u1), g.call(a, u1)]
				var no := []
				for w: Vector3 in pts:
					no.append(((w - Vector3(at.x, h, at.y)) / Vector3(r, maxf(rise, 0.1), r)).normalized())
				_quad(pts, no, [Vector2(r * a, u0 * r), Vector2(r * b, u0 * r), Vector2(r * b, u1 * r), Vector2(r * a, u1 * r)], Vector2(1, 1), PLAIN)
		box(Vector3(at.x, size.y + 0.1, at.y), Vector3(0.5, 0.4, 0.5), TRIM)
		if size.z > 6.0:
			var k := Vector2(maxf(spare + r * 0.7, 3.0), size.z * 0.62)
			block(Vector2(s * (size.x * 0.5 - k.x * 0.5), 0), k, 0.0, maxf(2.9, h * 0.62), true)

	func _ledge(at: Vector2, a: float, b: float, r0: float, r1: float, y0: float, y1: float) -> void:
		var p := func(ang: float, r: float, y: float) -> Vector3: return Vector3(at.x + cos(ang) * r, y, at.y - sin(ang) * r)
		var na := Vector3(cos(a), 0, -sin(a))
		var nb := Vector3(cos(b), 0, -sin(b))
		_quad([p.call(a, r1, y0), p.call(b, r1, y0), p.call(b, r1, y1), p.call(a, r1, y1)], [na, nb, nb, na], [Vector2(0, y0), Vector2(0.3, y0), Vector2(0.3, y1), Vector2(0, y1)], Vector2.ONE, TRIM)
		_quad([p.call(a, r1, y1), p.call(b, r1, y1), p.call(b, r0 * 0.9, y1), p.call(a, r0 * 0.9, y1)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ONE, Vector2.ONE, Vector2.ZERO], Vector2.ONE, TRIM)

	## From `a` to `b` along the ground, seen from the right hand side of that.
	func wall(a: Vector2, b: Vector2, y0: float, y1: float, what: float, from := 0.0, whole := 0.0, round := false, mid := Vector2.ZERO) -> void:
		var d := b - a
		var flat := Vector3(-d.y, 0, d.x).normalized() * -1.0
		var na := flat if not round else Vector3(a.x - mid.x, 0, a.y - mid.y).normalized()
		var nb := flat if not round else Vector3(b.x - mid.x, 0, b.y - mid.y).normalized()
		var long := d.length()
		_quad([Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)], [na, nb, nb, na],
			[Vector2(from, y0), Vector2(from + long, y0), Vector2(from + long, y1), Vector2(from, y1)], Vector2(whole if whole > 0.0 else long, y1), what)

	func top(a: Vector2, b: Vector2, y: float) -> void:
		_quad([Vector3(a.x, y, b.y), Vector3(b.x, y, b.y), Vector3(b.x, y, a.y), Vector3(a.x, y, a.y)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ONE, ROOF)

	func box(at: Vector3, size: Vector3, what: float) -> void:
		var a := Vector2(at.x, at.z) - Vector2(size.x, size.z) * 0.5
		var b := Vector2(at.x, at.z) + Vector2(size.x, size.z) * 0.5
		var c := [Vector2(a.x, b.y), Vector2(b.x, b.y), Vector2(b.x, a.y), Vector2(a.x, a.y)]
		var y0 := at.y - size.y * 0.5
		var y1 := at.y + size.y * 0.5
		for i in 4:
			wall(c[i], c[(i + 1) % 4], y0, y1, what)
		_quad([Vector3(a.x, y1, b.y), Vector3(b.x, y1, b.y), Vector3(b.x, y1, a.y), Vector3(a.x, y1, a.y)], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2(0, y1), Vector2(1, y1), Vector2(1, y1), Vector2(0, y1)], Vector2.ONE, what)

	func _quad(p: Array, n: Array, uv: Array, uv2: Vector2, what: float) -> void:
		for i in [0, 2, 1, 0, 3, 2]:
			_st.set_color(Color(what, _num, 0.0))
			_st.set_normal(n[i])
			_st.set_uv(uv[i])
			_st.set_uv2(uv2)
			_st.add_vertex(p[i])


## What stands about in the streets off the field: lamps, a wreck, rubble, and
## smoke over the roofs further back.
func _furnish(rng: RandomNumberGenerator) -> void:
	var post := Boxes.new()
	var steel := Models.mat(Color("23272d"), 0.5, 0.5)
	var glow := _light(Color(String(style.lit)), 2.4)
	var pools := []
	var list := roads(mission)
	for r in list:
		var q := _run_on(r)
		var along: bool = q.size.x > q.size.y
		var from := q.position.x if along else q.position.y
		var to := q.end.x if along else q.end.y
		var i := 0
		var s := from + 3.0
		while s < to:
			var side := -1.0 if i % 2 == 0 else 1.0
			i += 1
			var p := Vector2(s, q.get_center().y + side * (q.size.y * 0.5 + 0.5)) if along else Vector2(q.get_center().x + side * (q.size.x * 0.5 + 0.5), s)
			s += 7.5
			if Rect2(-half, half * 2.0).grow(0.6).has_point(p) or DropOff.keep_clear(view._lz, Vector3(p.x, 0, p.y), 1.0):
				continue
			var o := Vector3(p.x, 0, p.y)
			var arm := Vector3(0, 0, -side) if along else Vector3(-side, 0, 0)
			post.add(steel, Vector3(0.14, 4.6, 0.14), o + Vector3(0, 2.3, 0))
			post.add(steel, Vector3(0.1, 0.1, 0.1) + arm.abs() * 1.3, o + Vector3(0, 4.55, 0) + arm * 0.65)
			post.add(glow, Vector3(0.24, 0.05, 0.24) + arm.abs() * 0.5, o + Vector3(0, 4.48, 0) + arm * 1.1)
			pools.append(o + arm * 1.2)
	post.done(self)
	_light_pools(pools)
	# Something burning a few streets off.
	for i in 3:
		var n := Node3D.new()
		n.position = Vector3(rng.randf_range(-half.x - 14.0, half.x + 20.0), rng.randf_range(4.0, 9.0), -half.y - rng.randf_range(14.0, 34.0))
		add_child(n)
		view.fx.smoke_over(n, Vector3.ZERO, 3.2)


## The light under the street lamps: painted, not cast (a street is one mesh,
## and a mesh takes eight lights at most).
func _light_pools(at: Array) -> void:
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1.0))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.4, Color(1, 1, 1, 0.42))
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = tex
	m.albedo_color = Color(Color(String(style.lit)), 0.17)
	var pm := PlaneMesh.new()
	pm.size = Vector2(7.5, 7.5)
	var spots := at.map(func(p: Vector3): return Transform3D(Basis.IDENTITY, Vector3(p.x, WALK + 0.03, p.z)))
	MapLand._many(self, pm, m, spots, false)


# ================================================================ out of the camera's way

func _process(delta: float) -> void:
	_t += delta
	if not _post.is_empty():
		# (It keeps its face to you, or half the time it would be a line of light.)
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var d: Vector3 = cam.global_position - _post.at
			var up := atan2(d.y - POST_UP, Vector2(d.x, d.z).length())
			(_post.sign as Node3D).rotation = Vector3(-clampf(up, 0.0, 0.6), atan2(d.x, d.z) + 0.45 * sin(_t * 0.8), 0)
		(_post.sign as Node3D).position.y = POST_UP + sin(_t * 1.4) * 0.06
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.12
		_clear_sight()
	for h in _near:
		if h.gone != h.want:
			h.gone = move_toward(float(h.gone), float(h.want), delta * 4.0)
			(h.mat as ShaderMaterial).set_shader_parameter("gone", h.gone)
			(h.node as Node3D).visible = h.gone < 1.0


## A house between the camera and the field fades out until it isn't.
func _clear_sight() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var free: bool = view.landing() or view.aim.active()
	var spots := []
	if not free:
		for ix in 7:
			for iz in 5:
				spots.append(Vector3(lerpf(-half.x, half.x, ix / 6.0), 0.2, lerpf(-half.y, half.y, iz / 4.0)))
	for h in _near:
		var box: AABB = h.box
		h.want = 0.0
		if free:
			continue
		if box.has_point(eye):
			h.want = 1.0
			continue
		for p in spots:
			if box.intersects_segment(eye, p):
				h.want = 1.0
				break


# ================================================================ the command post

const POST_UP := 3.05
const THEIRS := Color("ff4a38")
const OURS := Color("6fd0ff")

func _command_post(r: Rect2i) -> void:
	var at := Vector3(_metres(r).get_center().x, WALK, _metres(r).get_center().y)
	var foot := Node3D.new()
	foot.position = at
	add_child(foot)
	var steel := _stone("metal_plates_013", 2.0, Color("8a919b"), 0.45, 0.5)
	var dark := _stone("metal_plates_015", 1.6, Color("343941"), 0.45, 0.6)
	for ring in [[1.02, 1.12, 0.22, 0.11, dark], [0.74, 0.92, 0.5, 0.47, steel], [0.5, 0.62, 0.26, 0.85, dark], [0.3, 0.44, 0.16, 1.06, steel]]:
		var n := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = ring[0]
		cy.bottom_radius = ring[1]
		cy.height = ring[2]
		cy.radial_segments = 8
		n.mesh = cy
		n.material_override = ring[4]
		n.position.y = ring[3]
		n.rotation.y = PI / 8
		foot.add_child(n)
	# Four consoles leaning on it.
	for i in 4:
		var b := Basis(Vector3.UP, i * PI / 2 + PI / 4)
		var con := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.72, 0.3)
		con.mesh = bm
		con.material_override = steel
		con.transform = Transform3D(b * Basis(Vector3.RIGHT, -0.32), b * Vector3(0, 0.5, 0.92))
		foot.add_child(con)
	_post = {"foot": foot, "at": at, "ours": false, "share": 0.0, "lit": []}
	var lens := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.26
	disc.bottom_radius = 0.26
	disc.height = 0.04
	lens.mesh = disc
	lens.position.y = 1.16
	_post.lens = Models.glow(THEIRS, 1.0)
	lens.material_override = _post.lens
	foot.add_child(lens)
	# The screens on the consoles.
	for i in 4:
		var b := Basis(Vector3.UP, i * PI / 2 + PI / 4)
		var scr := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.48, 0.3)
		scr.mesh = qm
		scr.material_override = _post.lens
		scr.transform = Transform3D(b * Basis(Vector3.RIGHT, -0.32), b * Vector3(0, 0.62, 1.12))
		scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foot.add_child(scr)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.24
	cone.top_radius = 0.95
	cone.height = 1.5
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	beam.position.y = 1.92
	_post.beam = _holo(THEIRS, 0.09)
	beam.material_override = _post.beam
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foot.add_child(beam)
	var sign := Node3D.new()
	sign.position.y = POST_UP
	foot.add_child(sign)
	_post.sign = sign
	_post.light = _holo(THEIRS, 0.95)
	_post.mark = MeshInstance3D.new()
	(_post.mark as MeshInstance3D).mesh = emblem(false)
	(_post.mark as MeshInstance3D).material_override = _post.light
	(_post.mark as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.add_child(_post.mark)
	var lamp := OmniLight3D.new()
	lamp.light_color = THEIRS
	lamp.omni_range = 9.0
	lamp.light_energy = 2.2
	lamp.position.y = 2.6
	foot.add_child(lamp)
	_post.lamp = lamp
	# Round it on the ground: as many arcs as it takes turns to hold it.
	for i in Mission.CAPTURE:
		var arc := MeshInstance3D.new()
		arc.mesh = _arc(i, Mission.CAPTURE)
		var m := Models.glow(THEIRS, 1.0)
		arc.material_override = m
		arc.position.y = 0.02
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foot.add_child(arc)
		(_post.lit as Array).append(m)


func _holo(c: Color, a: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/holo_mark.gdshader")
	m.set_shader_parameter("col", Color(c, a))
	return m


static func _arc(i: int, of: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gap := 0.09
	var from := TAU * i / of + gap
	var to := TAU * (i + 1) / of - gap
	for k in 24:
		var a := lerpf(from, to, k / 24.0)
		var b := lerpf(from, to, (k + 1) / 24.0)
		var p := [Vector3(sin(a), 0, -cos(a)) * 1.5, Vector3(sin(b), 0, -cos(b)) * 1.5, Vector3(sin(b), 0, -cos(b)) * 1.68, Vector3(sin(a), 0, -cos(a)) * 1.68]
		_face(st, p[0], p[1], p[2], p[3], Vector3.UP)
	return st.commit()


static var _signs := {}

## Whose post it is, as an emblem two metres across that reads from both sides:
## the Republic's cog, or the Separatists' hexagon.
static func emblem(ours: bool) -> ArrayMesh:
	if _signs.has(ours):
		return _signs[ours]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(r0: float, r1: float, sides: int, turn: float) -> void:
		for i in sides:
			var a := TAU * i / sides + turn
			var b := TAU * (i + 1) / sides + turn
			_face(st, Vector3(cos(a), sin(a), 0) * r0, Vector3(cos(a), sin(a), 0) * r1, Vector3(cos(b), sin(b), 0) * r1, Vector3(cos(b), sin(b), 0) * r0, Vector3.BACK)
	# A bar out from the middle: how wide at each end.
	var spoke := func(a: float, r0: float, r1: float, w0: float, w1: float) -> void:
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0)
		_face(st, d * r0 - s * w0, d * r1 - s * w1, d * r1 + s * w1, d * r0 + s * w0, Vector3.BACK)
	st.set_color(Color.WHITE)
	if ours:
		ring.call(0.80, 0.96, 48, 0.0)
		ring.call(0.0, 0.17, 24, 0.0)
		for i in 8:
			spoke.call(TAU * i / 8.0, 0.17, 0.82, 0.035, 0.15)
			spoke.call(TAU * i / 8.0, 0.95, 1.06, 0.12, 0.09)
	else:
		ring.call(0.84, 1.0, 6, PI / 6)
		ring.call(0.50, 0.57, 6, PI / 6)
		ring.call(0.0, 0.22, 6, PI / 6)
		for i in 6:
			spoke.call(TAU * i / 6.0 + PI / 6, 0.2, 0.52, 0.05, 0.05)
			spoke.call(TAU * i / 6.0, 0.48, 0.76, 0.17, 0.05)
	_signs[ours] = st.commit()
	return _signs[ours]


## How much of it is yours by now: arc by arc, and with the last the emblem
## changes over.
func post_state(taken: int, of: int) -> void:
	if _post.is_empty():
		return
	for i in (_post.lit as Array).size():
		var m: StandardMaterial3D = _post.lit[i]
		var c := OURS if i < taken else THEIRS
		m.albedo_color = c
		m.emission = c
	var ours := taken >= of
	if ours == _post.ours:
		if taken > 0:
			Sfx.play_at("capture_step", _post.foot, 0.0, 0.0, 0.8 + 0.1 * taken)
		return
	_post.ours = ours
	var col := OURS if ours else THEIRS
	var mark: MeshInstance3D = _post.mark
	var tw := mark.create_tween()
	tw.tween_property(mark, "scale", Vector3(0.02, 1.0, 1.0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		mark.mesh = emblem(ours)
		for m in [_post.light, _post.beam]:
			var was: Color = (m as ShaderMaterial).get_shader_parameter("col")
			(m as ShaderMaterial).set_shader_parameter("col", Color(col, was.a))
		(_post.lens as StandardMaterial3D).albedo_color = col
		(_post.lens as StandardMaterial3D).emission = col
		(_post.lamp as OmniLight3D).light_color = col
		view.fx.flash((_post.at as Vector3) + Vector3(0, 2.6, 0), col, 9.0, 14.0, 0.6)
		Sfx.play_at("capture_done", _post.foot, 0.0, 0.0))
	tw.tween_property(mark, "scale", Vector3.ONE * 1.25, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mark, "scale", Vector3.ONE, 0.4)


# ================================================================ the tanks

## Their turret swings round to where the next shell is going.
func tank_aims(t: Dictionary, c: Vector2i) -> void:
	var rig := rig_of(t)
	if rig == null:
		return
	rig.aim_at(view.cell_pos(c))
	Sfx.play_at("servo_turn", view._units[t.t.uid].node, 0.0, 0.03)


func rig_of(u: Dictionary) -> TankRig:
	return view._units.get(u.t.uid, {}).get("rig") as TankRig


## The shell comes down. Returns how long it is worth watching.
func tank_fires(gun: Dictionary, c: Vector2i, _cells: Array, hits: Array) -> float:
	var to: Vector3 = view.cell_pos(c)
	var rig := rig_of(gun)
	if rig != null:
		rig.aim_at(to)
	view.look_at_place(to, 26.0)
	view.after(0.55, func():
		var from: Vector3 = rig.muzzle() if rig != null else view.cell_pos(gun.cell) + Vector3(0, 2.4, 0)
		if rig != null:
			rig.recoil()
			Sfx.play_at("tank_cannon", view._units[gun.t.uid].node, 0.0, 0.05)
		HeavyBolt.muzzle(view.fx, from, (to - from).normalized(), true, 0.55)
		view.fx.puff(from, 5, Color(0.5, 0.48, 0.45, 0.5), 1.1, 0.8, 1.0)
		HeavyBolt.shot(view.fx, from, to, true, "air", 0.5, SHELL, from.distance_to(to) * 0.05))
	view.after(0.55 + SHELL, func():
		HeavyBolt.burst(view.fx, to + Vector3(0, 0.1, 0), Vector3(0, -1, 0), "ground", true, 1.35)
		view.fx.shake = maxf(view.fx.shake, 0.75)
		view._shatter(to, BattleView.CELL * 1.7)
		view.scar(to, 4.6, "crater")
		Sfx.play_from("boom_grenade", self, to, 2.0, 0.08, 0.9)
		view._blown(to, hits))
	return 0.55 + SHELL + 1.1


const SHELL := 0.36           # how long it is in the air


## A clone sticks a charge on it, and it goes off under his hands' reach.
func sticky(u: Dictionary, t: Dictionary, h: Dictionary) -> float:
	var r: Rect2i = t.rect
	var spot := Vector2i(clampi(u.cell.x, r.position.x, r.end.x - 1), clampi(u.cell.y, r.position.y, r.end.y - 1))
	var w: float = view.use_at(u, spot, "plant")
	view.grunt(u, "go")
	var edge: Vector3 = view.cell_pos(spot)
	var man: Vector3 = view._units[u.t.uid].node.position
	var at := edge.lerp(man, 0.35) + Vector3(0, 1.0, 0)
	var box := {}
	view.after(w * 0.75, func(): box["n"] = mission_view()._charge_box(at, 1.1))
	view.after(w + 1.0, func():
		if box.has("n") and is_instance_valid(box.n):
			box.n.queue_free()
		view.fx.explosion(at, 0.95, Color(1.0, 0.72, 0.38), false)
		view.fx.sparks(at, (at - edge).normalized() + Vector3.UP, 34, Color(1.0, 0.7, 0.3), 2.0)
		Sfx.play_at("boom_grenade", view._units[t.t.uid].node, 0.0, 0.08)
		var rig := rig_of(t)
		if rig != null:
			rig.rock((edge - man) * Vector3(1, 0, 1))
		view._blown(at, [h]))
	return w + 1.9


func mission_view() -> MissionView:
	return get_parent() as MissionView


## One is knocked out: its magazine goes, the turret comes down crooked, and
## it burns until the fight is over. On any field, not only in a town: the 38th
## bring theirs to other fights too (Contacts.help).
static func tank_dies(view: Node3D, goals: MissionView, u: Dictionary) -> void:
	var v: Dictionary = view._units[u.t.uid]
	var rig := v.rig as TankRig
	var at := rig.middle()
	var eye: Vector3 = (view.camera.global_position - at).normalized()
	rig.wreck()
	view.fx.explosion(at + eye * 1.8 + Vector3(0, 0.8, 0), 1.9, Color(1.0, 0.72, 0.38), false)
	view.fx.flash(at + Vector3(0, 2.0, 0), Color(1.0, 0.8, 0.5), 12.0, 18.0, 0.5)
	view.fx.sparks(at + eye * 1.2 + Vector3(0, 1.4, 0), Vector3.UP, 46, Color(1.0, 0.7, 0.3), 2.4)
	for k in 3:
		view.after(0.2 + k * 0.3, func(): view.fx.puff(at + Vector3(0, 1.4 + k * 0.6, 0), 8, Color(0.12, 0.11, 0.1, 0.8), 2.2, 3.2, 2.8))
	Sfx.play_at("boom_big", v.node, 0.0, 0.05)
	view.scar(at, 5.0, "scorch")
	goals._gut(rig.hull(), eye)
	goals._plates(at, eye)
	var fire := Node3D.new()
	goals.add_child(fire)
	fire.position = at
	goals._burn(fire)
	view.after(0.55, func():
		view.fx.explosion(at + eye * 1.4 + Vector3(0.5, 1.6, -0.4), 1.2, Color(1.0, 0.72, 0.38), false))


## A tank on the field: a unit like a gun turret to the rules (Mission
## ._add_tanks), four tiles by three to look at. The droids' is an AAT whose
## turret goes all the way round; ours a TX-130, which swings on the spot.
class TankRig extends BattleView.TurretRig:
	const FLOAT := 0.22          # neither has wheels
	const SWING := 0.6           # how far ours turns from where it points
	const TALL := 1.72           # men high, for its tag
	var ours := false
	var way := 0.0               # where the hull points
	var off := Vector3.ZERO      # from the tile it stands on to its middle
	var _hull: Node3D
	var _turret: Node3D
	var _gun: Node3D
	var _tip := Vector3.ZERO     # where a shot leaves it, in _gun's space
	var _rest := Vector3.ZERO
	var _side := 1.0
	var _dead := false
	var _t := randf() * 10.0
	var _lean := Vector3.ZERO
	var _size := Vector3.ZERO
	var _hum: AudioStreamPlayer3D

	static func create(mine: bool, spot: Dictionary) -> TankRig:
		var r := TankRig.new()
		r.ours = mine
		var a: Rect2i = spot.rect
		var d := (Vector2(a.position) + Vector2(a.size) * 0.5 - Vector2(0.5, 0.5) - Vector2(spot.mid)) * BattleView.CELL
		r.off = Vector3(d.x, 0, d.y)
		r.way = atan2(float(spot.way.x), float(spot.way.y))
		r._size = Vector3(a.size.x * BattleView.CELL, 2.7 if mine else 3.1, a.size.y * BattleView.CELL)
		return r

	func _ready() -> void:
		var what := "tx130" if ours else "aat"
		_hull = Node3D.new()
		_hull.position = off + Vector3(0, FLOAT, 0)
		_hull.rotation.y = way
		add_child(_hull)
		_hum = Sfx.loop_at("tank_hover", _hull, 0.0, 6.0, 34.0)
		var m := EnvProps.scene_part("field/%s.glb" % what, what)
		if m != null:
			_hull.add_child(m)
			_turret = m.find_child("Turret", true, false)
			_gun = m.find_child("Gun", true, false)
		if _gun == null:
			_gun = _hull
			_tip = Vector3(1.15, 1.28, 2.0)
		else:
			_tip = Vector3(0, 0.03, 3.6)
			_rest = _gun.position
		_eye = MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.045 if ours else 0.09        # (the camera sits right behind ours)
		sp.height = sp.radius * 2.0
		_eye.mesh = sp
		_eye.material_override = Models.glow(Color("6fd0ff") if ours else Color("ff3a2a"), 1.0)
		_eye.position = Vector3(0, 2.36, -1.6) if ours else Vector3(0, 0.72, -0.9)
		(_turret if _turret != null else _hull).add_child(_eye)

	func hull() -> Node3D:
		return _hull

	func middle() -> Vector3:
		return global_position + off

	## The room it takes up (for whoever wants to put a camera there).
	func box() -> AABB:
		return AABB(middle() - Vector3(_size.x * 0.5, 0, _size.z * 0.5), _size)

	func muzzle() -> Vector3:
		return _gun.to_global(Vector3(_tip.x * _side, _tip.y, _tip.z))

	## Turn to a place on the field.
	func aim_at(p: Vector3) -> void:
		if _dead:
			return
		var d := p - middle()
		var to := atan2(d.x, d.z)
		if _turret != null:
			var from := _turret.rotation.y
			_turret.create_tween().tween_property(_turret, "rotation:y", from + angle_difference(from, to - way), 0.5).set_trans(Tween.TRANS_SINE)
		else:
			var yaw := way + clampf(angle_difference(way, to), -SWING, SWING)
			_hull.create_tween().tween_property(_hull, "rotation:y", _hull.rotation.y + angle_difference(_hull.rotation.y, yaw), 0.5).set_trans(Tween.TRANS_SINE)

	func recoil() -> void:
		_kick = 1.0
		_side = -_side if _turret == null else 1.0

	## Knocked sideways by something that went off against it.
	func rock(push: Vector3) -> void:
		_lean = push.normalized()

	func wreck() -> void:
		_dead = true
		Sfx.fade_out(_hum, 0.8)
		set_eye(Color("1a1a1a"))
		var tw := _hull.create_tween().set_parallel()
		tw.tween_property(_hull, "position:y", -0.06, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_hull, "rotation:z", randf_range(0.05, 0.1) * (1.0 if randf() < 0.5 else -1.0), 0.4)
		if _turret != null:
			var up := _turret.position
			var t2 := _turret.create_tween()
			t2.tween_property(_turret, "position:y", up.y + 1.4, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t2.parallel().tween_property(_turret, "rotation:z", randf_range(0.16, 0.34) * (1.0 if randf() < 0.5 else -1.0), 0.5)
			t2.parallel().tween_property(_gun, "rotation:x", 0.16, 0.5)
			t2.tween_property(_turret, "position:y", up.y - 0.12, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	func _process(delta: float) -> void:
		if _dead:
			return
		_t += delta
		_kick = move_toward(_kick, 0.0, delta * 3.5)
		_lean = _lean.move_toward(Vector3.ZERO, delta * 2.4)
		_hull.position = off + Vector3(0, FLOAT + sin(_t * 1.7) * 0.035, 0) + _lean * 0.22
		if _turret != null:
			_gun.position = _rest - Vector3(0, 0, _kick * 0.5)
			_hull.rotation.x = -_kick * 0.02 + sin(_t * 1.1) * 0.006
		else:
			_hull.rotation.x = -_kick * 0.035 + sin(_t * 1.1) * 0.006
