class_name CompoundKit
extends RefCounted
## How a droid compound looks: battered walls between heavy posts, a steel cap
## with a lit groove under it, struts, vents and pipes, plated floors, awnings
## over the doors. Each world builds with what it has: clay, old stone, tree
## trunks, cast concrete or steel (SKINS).
## Compound has the plans; BattleView hands over the tiles. The plan's
## measures are kept: a wall fills its tile's middle and stands as tall as
## cover_top says, because men lean on it and shoot past its corners.

const CELL := 1.7                       # BattleView.CELL
const GROUND := "res://assets/ground/"

## wall / trim / floor: [photo in assets/ground, metres per tile, tint, desaturate,
## roughness times, metal, brightness]; worn: bare edges of the wall; paint: the band under
## the cap; top: [colour, how much] of what lies on the upper faces; fort: the slabs and
## buildings round the field, where they are not made like the wall.
const STEEL := ["blue_metal_plate", 3.0, "a8a298", 0.8, 1.7, 0.2, 1.35]
const RUST := ["metal_plates_013", 4.0, "c4b8ac", 0.35, 1.2, 0.2, 1.25]
const PLATE := ["metal_plates_013", 2.6, "b0a494", 0.45, 1.0, 0.25, 1.0]
## Their lamps, as the glass has to be for them to burn orange.
const AMBER := Color("ffba6c")
## The frosted panes of a window with somebody at home.
const WINDOW := Color("ffdcae")
## Over the doors' paint (scuff), and how much lighter the paint has to be under it.
const SCUFF := "blue_metal_plate"
const SCUFF_LIFT := 2.0
const SKINS := {
	"geonosis": {"wall": ["clay_block_wall", 3.0, "e4c0aa", 0.5, 1.0, 0.0, 1.15], "fort": ["concrete_wall_004", 3.5, "ecc4a8", 0.35, 1.0, 0.0, 1.05], "trim": RUST, "floor": ["metal_plates_013", 2.6, "b8aca0", 0.6, 1.0, 0.25, 1.0], "worn": "e0b498", "paint": "4e5666", "top": ["b07850", 0.4]},
	"tatooine": {"wall": ["clay_block_wall", 3.0, "fff0d8", 0.55, 1.0, 0.0, 1.25], "fort": ["concrete_wall_004", 3.5, "f8e4c4", 0.3, 1.0, 0.0, 1.2], "trim": RUST, "floor": PLATE, "worn": "f0dcb8", "paint": "5a6474", "top": ["d4b888", 0.6]},
	"ryloth": {"wall": ["old_stone_wall", 3.0, "fff0d8", 0.1, 1.0, 0.0, 1.0], "fort": ["concrete_wall_004", 3.5, "f0e0c0", 0.3, 1.0, 0.0, 1.1], "trim": STEEL, "floor": PLATE, "worn": "e4d4b0", "paint": "505c70", "top": ["c0a878", 0.45]},
	"utapau": {"wall": ["old_stone_wall", 3.0, "f4ece4", 0.45, 1.0, 0.0, 1.1], "fort": ["concrete_wall_004", 3.5, "e8dccc", 0.4, 1.0, 0.0, 1.1], "trim": RUST, "floor": PLATE, "worn": "dcd4c4", "paint": "505c70", "top": ["b8a890", 0.45]},
	"kashyyyk": {"wall": ["wood_trunk_wall", 2.6, "f4e4d0", 0.15, 1.0, 0.0, 1.35], "fort": ["concrete_wall_004", 3.5, "c0bca4", 0.35, 1.0, 0.0, 1.0], "trim": STEEL, "floor": ["metal_plates_013", 2.6, "9c988c", 0.6, 1.0, 0.25, 1.0], "worn": "b09878", "paint": "4a5a48", "top": ["4e5c34", 0.4]},
	"felucia": {"wall": ["blue_metal_plate", 3.0, "c4ccb0", 0.8, 1.6, 0.15, 1.6], "trim": RUST, "floor": ["metal_plates_013", 2.6, "a4a298", 0.6, 1.0, 0.25, 1.0], "worn": "c8ccb8", "paint": "6e4c62", "top": ["52643a", 0.4]},
	"outpost": {"wall": ["concrete_wall_004", 3.5, "f4dcc0", 0.2, 1.0, 0.0, 1.15], "trim": RUST, "floor": PLATE, "worn": "e4d0b8", "paint": "505c70", "top": ["b8886a", 0.4]},
	"coruscant": {"wall": ["concrete_wall_004", 3.5, "dcdce4", 0.6, 1.0, 0.0, 1.1], "trim": STEEL, "floor": ["blue_metal_plate", 3.0, "a0a0a8", 0.75, 1.3, 0.25, 1.3], "worn": "dcdcdc", "paint": "7a463c", "top": ["808080", 0.0]},
	"kamino": {"wall": ["blue_metal_plate", 3.0, "eceef0", 1.0, 0.9, 0.1, 2.0], "trim": ["blue_metal_plate", 3.0, "a0a4a8", 0.95, 0.9, 0.25, 1.4], "floor": ["blue_metal_plate", 3.0, "a8b4c4", 0.75, 0.9, 0.25, 1.4], "worn": "e8f0f8", "paint": "4c6c88", "top": ["808890", 0.0]},
	"christophsis": {"wall": ["blue_metal_plate", 3.0, "c0cce0", 0.5, 1.3, 0.15, 1.7], "trim": STEEL, "floor": ["blue_metal_plate", 3.0, "98a2b2", 0.75, 1.3, 0.25, 1.3], "worn": "d0dcf0", "paint": "8a6444", "top": ["8898b0", 0.2]},
	"mygeeto": {"wall": ["concrete_wall_004", 3.5, "d4e0f0", 0.5, 1.0, 0.0, 1.1], "trim": ["blue_metal_plate", 3.0, "98a4b4", 0.5, 1.5, 0.2, 1.4], "floor": ["blue_metal_plate", 3.0, "c0c8d2", 0.75, 1.3, 0.25, 1.8], "worn": "e8f0f8", "paint": "505c70", "top": ["f0f6ff", 1.0]},
	"umbara": {"wall": ["blue_metal_plate", 3.0, "a49ec0", 0.6, 1.2, 0.2, 1.8], "trim": ["metal_plates_013", 4.0, "8c88a4", 0.7, 1.0, 0.25, 1.3], "floor": ["metal_plates_013", 2.6, "888698", 0.6, 1.0, 0.25, 1.2], "worn": "b0a8cc", "paint": "3c6a74", "top": ["4a4660", 0.3]},
	"mimban": {"wall": ["concrete_wall_004", 3.5, "b8ae9c", 0.45, 1.0, 0.0, 0.95], "trim": ["metal_plates_013", 4.0, "a49a8c", 0.45, 1.2, 0.2, 1.1], "floor": ["metal_plates_013", 2.6, "8c8478", 0.6, 1.0, 0.25, 0.95], "worn": "a89c88", "paint": "4e5444", "top": ["46392c", 0.6]},
	"mustafar": {"wall": ["metal_plates_013", 4.0, "b8a498", 0.15, 1.0, 0.2, 1.3], "trim": ["blue_metal_plate", 3.0, "7c7068", 0.8, 1.6, 0.25, 1.4], "floor": ["metal_plates_013", 2.6, "8c8480", 0.6, 1.0, 0.25, 1.1], "worn": "c0a898", "paint": "7a4030", "top": ["2c2420", 0.6]},
}

static var _mats := {}


static func skin(key: String) -> Dictionary:
	return SKINS.get(key, SKINS.outpost)


## Years of scrapes and rust over a door's clean paint. The leaves keep their
## own seams; the photo lies over them and slides with them.
static func scuff(leaf: Node, paint := Color.WHITE) -> void:
	for mi: MeshInstance3D in leaf.find_children("*", "MeshInstance3D", true, false) + ([leaf] if leaf is MeshInstance3D else []):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if base == null or base.emission_enabled:
				continue
			var id := "scuff_%d_%s" % [base.get_instance_id(), paint.to_html()]
			if not _mats.has(id):
				var m := base.duplicate() as BaseMaterial3D
				m.albedo_color = base.albedo_color * paint * SCUFF_LIFT
				m.detail_enabled = true
				m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
				m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
				m.detail_albedo = load(GROUND + SCUFF + "_albedo.jpg")
				m.detail_normal = load(GROUND + SCUFF + "_normal.jpg")
				m.uv2_triplanar = true
				m.uv2_scale = Vector3.ONE * 0.45
				_mats[id] = m
			mi.set_surface_override_material(i, _mats[id])


## A material of this world's compound: "wall", "trim", "floor", "deck" (the side
## of a platform), or "frame" (the trim's steel for a model that is not built
## here: a door's frame).
static func mat(key: String, which: String) -> ShaderMaterial:
	var id := key + which
	if _mats.has(id):
		return _mats[id]
	var s := skin(key)
	var p: Array = s.get("fort", s.wall) if which == "deck" else s["trim" if which == "frame" else which]
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/compound.gdshader")
	if which == "frame":                # (some of the pack's faces look inwards)
		m.shader = CineKit.shader((m.shader as Shader).code.replace("render_mode ", "render_mode cull_disabled, "))
	_dirty(m, key, p, which)
	m.set_shader_parameter("plain", 1.0 if which == "frame" else 0.0)
	m.set_shader_parameter("tread", 1.0 if which == "floor" else 0.0)
	_mats[id] = m
	return m


## The photo and the dirt of it, for either shader (wall_paint.gdshaderinc).
static func _dirty(m: ShaderMaterial, key: String, p: Array, which: String) -> void:
	var s := skin(key)
	for k in ["albedo", "normal", "rh"]:
		m.set_shader_parameter("wall_" + k, load("%s%s_%s.jpg" % [GROUND, p[0], k]))
	m.set_shader_parameter("grime_runs", load(GROUND + "decal_grime_runs.png"))
	m.set_shader_parameter("size", float(p[1]))
	m.set_shader_parameter("tint", _v(p[2]) * float(p[6]))
	m.set_shader_parameter("desat", float(p[3]))
	m.set_shader_parameter("shine", float(p[4]))
	m.set_shader_parameter("metal", float(p[5]))
	m.set_shader_parameter("worn", _v(s.worn) if which in ["wall", "deck"] else Vector3(0.62, 0.60, 0.57))
	m.set_shader_parameter("wear", 0.45 if which in ["wall", "deck"] else 0.7)
	m.set_shader_parameter("paint", _v(s.paint))
	var g: Array = Terrain.BIOMES.get(key, Terrain.BIOMES.outpost).ground
	# (where it is green, what splashes up a wall is still mud)
	m.set_shader_parameter("earth", _v({"felucia": "4c4232", "kashyyyk": "4a4032"}.get(key, g[0])))
	m.set_shader_parameter("foot", 0.35 if key in ["kamino", "coruscant"] else 0.8)
	m.set_shader_parameter("top_col", _v(s.top[0]))
	m.set_shader_parameter("top_much", float(s.top[1]) * (0.55 if which == "floor" else 1.0))


## One of the fort pack's pieces (EnvProps.prop("fort", ...)) in this world's
## paint: cast concrete, or the compound's own wall where that is steel.
static func fort(n: Node3D, key: String) -> Node3D:
	if n == null:
		return null
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var high := mi.mesh.get_aabb().end.y
		var id := "fort%s%.2f" % [key, high]
		if not _mats.has(id):
			var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
			if src == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/battle/fort.gdshader")
			var s := skin(key)
			var p: Array = s.get("fort", s.wall)
			_dirty(m, key, p, "wall")
			m.set_shader_parameter("broken", load(GROUND + "decal_pitted.png"))
			m.set_shader_parameter("cracks", load(GROUND + "decal_crack.png"))
			m.set_shader_parameter("cracked", 1.0 if String(p[0]).begins_with("concrete") else 0.0)
			m.set_shader_parameter("seams", src.albedo_texture)
			m.set_shader_parameter("seams_normal", src.normal_texture)
			m.set_shader_parameter("high", high)
			m.set_shader_parameter("band", 1.0 if high > 3.0 else 0.0)
			_mats[id] = m
		mi.material_override = _mats[id]
	return n


static func _v(c: String) -> Vector3:
	var k := Color(c)
	return Vector3(k.r, k.g, k.b)


## The lit groove under a wall's cap, on both faces of it: in the middle of a
## length along `way`, `off` out from it.
static func groove(k: Kit, mid: Vector3, way: Vector3, off: float, long: float, glow: Color, power: float) -> void:
	for s: float in [-1.0, 1.0]:
		var out := Vector3(way.z, 0, way.x).abs() * s
		k.lamp(glow, mid + out * off, way.abs() * long + out.abs() * 0.03 + Vector3(0, 0.05, 0), out, power, {"throw": 0.0, "high": 0.030, "each": 0.75})


## The whole building into `scenery`. cells: tile -> char (Compound.place);
## doors: [{cell, vault}].
static func build(view: BattleView, scenery: Node3D, key: String, cells: Dictionary, doors: Array) -> void:
	var wall := mat(key, "wall")
	var trim := mat(key, "trim")
	var plate := mat(key, "floor")
	var tile := view.cell_pos(Vector2i.ZERO)
	plate.set_shader_parameter("plate_at", Vector2(tile.x, tile.z))
	var dark := Models.mat(Color("26241f"), 0.3, 0.7)
	var off := view.dark_place()         # (no light burns there)
	var glow := Color("b9a995") if off else AMBER
	var power := 0.10 if off else 1.5
	var k := Kit.new()
	var mast: Vector2i = view._mast_cell(cells)

	for c in cells:
		if String(cells[c]) in [".", "c", "T", "V", "D", "X"]:
			var at := view.cell_pos(c)
			k.level(at.y, at.y + 3.0)
			k.box(plate, at + Vector3(0, 0.005, 0), Vector3(CELL, 0.06, CELL))
			if String(cells[c]) in ["D", "X"]:
				var ax := Compound.door_across_x(cells, c)
				k.box(trim, at + Vector3(0, 0.025, 0), Vector3(CELL, 0.06, 0.5) if ax else Vector3(0.5, 0.06, CELL), 0.8)

	for c in cells:
		if String(cells[c]) != "#":
			continue
		var h: float = view._wall_h(cells, c)
		var tall := h > 2.0
		var at := view.cell_pos(c)
		k.level(at.y, at.y + h)
		var conn := []
		var by_door := false
		for d in [Vector2i.RIGHT, Vector2i(0, 1), Vector2i.LEFT, Vector2i(0, -1)]:
			var n := String(cells.get(c + d, ""))
			if n in ["#", "D", "X"]:
				conn.append(d)
			if n in ["D", "X"]:
				by_door = true
		var straight: bool = conn.size() == 2 and conn[0] + conn[1] == Vector2i.ZERO
		if c == mast:
			k.post(at, [[0.36, 0.36, 0.0, trim, 0.3, 0.0], [0.36, 0.36, 0.3, trim, 1.0, 0.0], [0.31, 0.31, 0.38, wall, 0.0, 0.0],
				[0.3, 0.3, h - 0.16, trim, 0.5, 0.0], [0.33, 0.33, h - 0.12, trim, 0.4, 0.0], [0.33, 0.33, h, trim, 0.0, 0.0]], 0.07)
		elif straight and not by_door:
			_middle(k, c, at, h, conn, _outside(view, cells, c, conn[0]), wall, trim, dark)
		else:
			_pillar(k, at, h, conn, by_door, wall, trim, glow, power)

		# The wall itself, right and down (each run once), and half runs into doors.
		for d in [Vector2i.RIGHT, Vector2i(0, 1), Vector2i.LEFT, Vector2i(0, -1)]:
			var nb: Vector2i = c + d
			var what := String(cells.get(nb, ""))
			if what == "#" and (d == Vector2i.LEFT or d == Vector2i(0, -1)):
				continue
			if not what in ["#", "D", "X"]:
				continue
			var long := CELL if what == "#" else CELL * 0.5
			var hh: float = minf(h, view._wall_h(cells, nb)) if what == "#" else h
			var way := Vector3(d.x, 0, d.y)
			var mid := at + way * (long / 2.0)
			k.level(at.y, at.y + hh)
			if hh > 2.0:
				k.run(mid, way, long, [[0.30, 0.0, trim, 0.2, 0.0], [0.30, 0.24, trim, 1.0, 0.0], [0.21, 0.34, wall, 0.0, 0.0], [0.19, hh - 0.66, wall, 0.0, 1.0],
					[0.185, hh - 0.44, trim, 0.6, 0.0], [0.185, hh - 0.38, dark, 0.0, 0.0], [0.13, hh - 0.36, dark, 0.0, 0.0], [0.13, hh - 0.24, dark, 0.0, 0.0],
					[0.22, hh - 0.22, trim, 0.4, 0.0], [0.22, hh - 0.05, trim, 1.0, 0.0], [0.17, hh, trim, 0.0, 0.0]])
				if what == "#" and (c.x + c.y) % 2 == 0:
					groove(k, mid + Vector3(0, hh - 0.3, 0), way, 0.142, 0.7, glow, power)
				var o := _outside(view, cells, c, d)
				if what == "#" and o != Vector3.ZERO and (c.x + 2 * c.y) % 3 != 0:
					_pipes(k, mid + o * 0.27, way, long, trim, dark)
			else:
				k.run(mid, way, long, [[0.30, 0.0, trim, 0.2, 0.0], [0.30, 0.2, trim, 1.0, 0.0], [0.21, 0.29, wall, 0.0, 0.0],
					[0.195, hh - 0.18, trim, 0.4, 0.0], [0.235, hh - 0.15, trim, 0.3, 0.0], [0.235, hh - 0.05, trim, 1.0, 0.0], [0.19, hh, trim, 0.0, 0.0]])

	for d in doors:
		if not d.vault:
			_awning(k, view, cells, d.cell, trim, dark)
	k.commit(scenery)


## The raised platforms (BattleView._decks), 1.8 m up: plated on top, their
## sides in bays between ribs with a hatch, a vent, braces or pipes in each,
## lamps under the lip, ramps with ridges to climb by. ramps: tiles that are one.
static func build_decks(scenery: Node3D, key: String, decks: Array, ramps: Dictionary, spot: Callable) -> void:
	if decks.is_empty():
		return
	var trim := mat(key, "trim")
	var plate := mat(key, "floor")
	var tile: Vector3 = spot.call(Vector2i.ZERO)
	plate.set_shader_parameter("plate_at", Vector2(tile.x, tile.z))
	var side := mat(key, "deck")
	var dark := Models.mat(Color("26241f"), 0.3, 0.7)
	var up := FieldMap.HILL_UP
	var k := Kit.new()
	for d in decks:
		var y: float = d.level
		var tiles: Rect2i = d.tiles.top
		k.level(y, y + up)
		for q in FieldMap._cells(tiles):
			var p: Vector3 = spot.call(q)
			p.y = y
			k.box(plate, p + Vector3(0, up - 0.02, 0), Vector3(CELL - 0.02, 0.05, CELL - 0.02))
			for e in [-1.0, 1.0]:                # the seam round each plate stands proud
				k.box(trim, p + Vector3(e * (CELL * 0.5 - 0.025), up - 0.01, 0), Vector3(0.04, 0.05, CELL - 0.01), 0.8)
				k.box(trim, p + Vector3(0, up - 0.01, e * (CELL * 0.5 - 0.025)), Vector3(CELL - 0.01, 0.05, 0.04), 0.8)
			for way in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if tiles.has_point(q + way):
					continue
				var o := Vector3(way.x, 0, way.y)
				_bay(k, q, p + o * CELL * 0.5, o, up, ramps.has(q + way), [side, trim, dark])
		var c := Vector3(d.top.get_center().x, y, d.top.get_center().y)
		for s in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			k.post(c + s * Vector3(d.top.size.x, 0, d.top.size.y) * 0.5 - s * 0.1, [[0.14, 0.14, 0.0, trim, 0.2, 0.0], [0.14, 0.14, 0.22, trim, 1.0, 0.0], [0.11, 0.11, 0.3, trim, 0.4, 0.0],
				[0.11, 0.11, up - 0.3, trim, 0.4, 0.0], [0.13, 0.13, up - 0.22, trim, 0.4, 0.0], [0.13, 0.13, up + 0.11, trim, 1.0, 0.0], [0.09, 0.09, up + 0.15, trim, 0.0, 0.0]], 0.04)
		for r in d.ramps:
			_ramp(k, r, y, up, [side, trim, plate])
	k.commit(scenery)


## One tile's length of a platform's side. at: the foot of its edge.
static func _bay(k: Kit, q: Vector2i, at: Vector3, o: Vector3, up: float, ramp: bool, mats: Array) -> void:
	var side: Material = mats[0]
	var trim: Material = mats[1]
	var dark: Material = mats[2]
	var along := Vector3(absf(o.z), 0, absf(o.x))
	var r := Vector3.UP.cross(o) * CELL * 0.5
	var out := func(n: float, h: float) -> Vector3: return at + o * n + Vector3(0, h, 0)
	# From the foot up: a plinth, the wall set back, the lip.
	var line := [[0.0, -0.3, trim, 0.2], [0.0, 0.2, trim, 1.0], [-0.13, 0.28, side, 0.0], [-0.13, up - 0.3, trim, 0.3], [0.0, up - 0.22, trim, 0.4], [0.0, up - 0.02, trim, 1.0], [-0.03, up, trim, 0.0]]
	for i in line.size() - 1:
		var a: Vector3 = out.call(line[i][0], line[i][1])
		var b: Vector3 = out.call(line[i + 1][0], line[i + 1][1])
		k.quad(line[i][2], a - r, a + r, b + r, b - r, line[i][3])
	if ramp:
		return
	k.box(trim, out.call(-0.09, up + 0.07), along * CELL + o.abs() * 0.16 + Vector3(0, 0.14, 0), 0.7)
	# The lamp under the lip, in its housing.
	k.box(trim, out.call(-0.06, up - 0.262), along * CELL * 0.66 + o.abs() * 0.12 + Vector3(0, 0.035, 0), 0.9)
	for s in [-1.0, 1.0]:
		k.box(trim, out.call(-0.06, up - 0.295) + r * s * 0.63, along * 0.05 + o.abs() * 0.11 + Vector3(0, 0.075, 0), 0.9)
	k.lamp(Color("8fcfff"), out.call(-0.028, up - 0.300), along * CELL * 0.58 + o.abs() * 0.02 + Vector3(0, 0.036, 0), o, 1.2, {"throw": 0.0, "high": 0.034}, Basis(o.cross(Vector3.DOWN), deg_to_rad(24.0)))
	for s in [-1.0, 1.0]:
		k.box(trim, out.call(-0.09, up * 0.5) + r * s * 0.94, along * 0.12 + o.abs() * 0.12 + Vector3(0, up - 0.5, 0), 0.8)
	var mid: Vector3 = out.call(-0.12, up * 0.49)
	match posmod(q.x * 3 + q.y * 5 + int(o.x) * 2 + int(o.z), 5):
		0:                                    # a hatch with a wheel to turn
			k.box(trim, mid, along * 0.86 + o.abs() * 0.05 + Vector3(0, 0.92, 0), 0.9)
			k.box(side, mid + o * 0.02, along * 0.72 + o.abs() * 0.05 + Vector3(0, 0.78, 0), 0.5)
			k.box(trim, mid + o * 0.06 + r.normalized() * 0.2, along * 0.05 + o.abs() * 0.06 + Vector3(0, 0.26, 0), 0.9)
			k.box(dark, mid + o * 0.045 - Vector3(0, 0.02, 0) - r.normalized() * 0.34, along * 0.04 + o.abs() * 0.04 + Vector3(0, 0.16, 0))
			k.box(dark, mid + o * 0.045 + Vector3(0, 0.26, 0) - r.normalized() * 0.34, along * 0.04 + o.abs() * 0.04 + Vector3(0, 0.16, 0))
		1:                                    # a vent
			k.box(trim, mid, along * 1.1 + o.abs() * 0.05 + Vector3(0, 0.62, 0), 0.9)
			k.box(dark, mid + o * 0.02, along * 1.0 + o.abs() * 0.03 + Vector3(0, 0.52, 0))
			for i in 6:
				k.box(trim, mid + o * 0.035 + Vector3(0, -0.21 + i * 0.084, 0), along * 1.0 + o.abs() * 0.045 + Vector3(0, 0.03, 0), 0.5)
		2:                                    # pipes, on brackets
			for h in [[0.30, 0.055, trim], [0.16, 0.035, dark], [0.06, 0.035, trim]]:
				k.pipe(h[2], mid + o * 0.06 + Vector3(0, h[0], 0) - r * 0.96, mid + o * 0.06 + Vector3(0, h[0], 0) + r * 0.96, h[1])
			for s in [-0.5, 0.5]:
				k.box(trim, mid + o * 0.05 + r * s + Vector3(0, 0.18, 0), along * 0.07 + o.abs() * 0.14 + Vector3(0, 0.42, 0), 0.8)
		_:                                    # braces
			var turn := 1.0 if posmod(q.x + q.y, 2) == 0 else -1.0
			var tall := up - 0.62
			var lean := atan2(tall, CELL * 0.86) * turn
			k.box(trim, mid + o * 0.01, along * (Vector2(CELL * 0.86, tall).length() - 0.1) + o.abs() * 0.07 + Vector3(0, 0.1, 0), 0.8, Basis(o, lean))


## A ramp: solid sides, a plated slope with ridges, a rail either side.
static func _ramp(k: Kit, r: Dictionary, y: float, up: float, mats: Array) -> void:
	var side: Material = mats[0]
	var trim: Material = mats[1]
	var plate: Material = mats[2]
	var climb := Vector3(r.way.x, 0, r.way.y)
	var q: Rect2 = r.rect
	var long := float(r.long)
	var wide: float = absf(r.way.y) * q.size.x + absf(r.way.x) * q.size.y
	var foot := Vector3(r.foot.x, y, r.foot.y)
	var head := foot + climb * long + Vector3(0, up, 0)
	var under := foot + climb * long - Vector3(0, 0.3, 0)
	var low := foot - Vector3(0, 0.3, 0)
	var e := climb.cross(Vector3.UP) * (wide * 0.5 - 0.05)      # to the right, going up
	k.quad(plate, foot - e, foot + e, head + e, head - e)
	k.quad(side, low + e, under + e, head + e, foot + e)
	k.quad(side, under - e, low - e, foot - e, head - e)
	k.quad(trim, low - e, low + e, foot + e, foot - e, 0.6)
	var slope := (head - foot).normalized()
	var tilt := Basis(slope, slope.cross(climb.cross(Vector3.UP)).normalized() * -1.0, climb.cross(Vector3.UP)).orthonormalized()
	var steps := int(round(long / 0.32))
	for i in steps:
		k.box(trim, foot.lerp(head, (i + 0.5) / steps) + Vector3(0, 0.012, 0), Vector3(0.07, 0.05, wide - 0.34), 0.9, tilt)
	for s in [-1.0, 1.0]:
		k.box(trim, foot.lerp(head, 0.5) + e * s + Vector3(0, 0.02, 0), Vector3((head - foot).length(), 0.16, 0.13), 0.8, tilt)


## Which way lies the open country, for a wall that runs along `d`?
static func _outside(view: BattleView, cells: Dictionary, c: Vector2i, d: Vector2i) -> Vector3:
	var side := Vector2i(d.y, d.x)
	var a := not view._room_tile(cells, c + side)
	var b := not view._room_tile(cells, c - side)
	if a == b:
		return Vector3.ZERO
	return Vector3(side.x, 0, side.y) * (1.0 if a else -1.0)


## The post at a corner, an end or beside a door.
static func _pillar(k: Kit, at: Vector3, h: float, conn: Array, by_door: bool, wall: Material, trim: Material, glow: Color, power: float) -> void:
	var tall := h > 2.0
	var ph := h + (0.3 if tall else 0.12)
	k.level(at.y, at.y + ph)
	if not tall:
		k.post(at, [[0.45, 0.45, 0.0, trim, 0.2, 0.0], [0.45, 0.45, 0.24, trim, 1.0, 0.0], [0.35, 0.35, 0.35, wall, 0.0, 0.0], [0.33, 0.33, ph - 0.24, trim, 0.4, 0.0],
			[0.39, 0.39, ph - 0.2, trim, 0.3, 0.0], [0.39, 0.39, ph - 0.07, trim, 1.0, 0.0], [0.30, 0.30, ph, trim, 0.0, 0.0]], 0.09)
		return
	k.post(at, [[0.46, 0.46, 0.0, trim, 0.2, 0.0], [0.46, 0.46, 0.3, trim, 1.0, 0.0], [0.36, 0.36, 0.42, wall, 0.0, 0.0], [0.33, 0.33, ph - 0.98, wall, 0.0, 1.0],
		[0.325, 0.325, ph - 0.72, wall, 0.0, 0.0], [0.32, 0.32, ph - 0.36, trim, 0.4, 0.0], [0.40, 0.40, ph - 0.3, trim, 0.3, 0.0],
		[0.40, 0.40, ph - 0.1, trim, 1.0, 0.0], [0.28, 0.28, ph, trim, 0.0, 0.0]], 0.1)
	for d in [Vector2i.RIGHT, Vector2i(0, 1), Vector2i.LEFT, Vector2i(0, -1)]:
		if d in conn:
			continue
		var o := Vector3(d.x, 0, d.y)
		var across := Vector3(absf(o.z), 0, absf(o.x))
		# A steel plate bolted down the free faces, a lamp in it beside a door.
		k.box(trim, at + o * 0.34 + Vector3(0, 1.12, 0), across * 0.34 + o.abs() * 0.08 + Vector3(0, 1.1, 0), 0.5)
		if by_door:
			k.bars(glow, at + o * 0.38 + Vector3(0, 1.16, 0), o, 0.86, power, {"bar": 0.19, "edge": Vector2(0.17, 0.51), "throw": 0.0 if power < 0.5 else 0.4})


## Halfway along a wall: a steel rib, and outside a strut or a vent.
static func _middle(k: Kit, c: Vector2i, at: Vector3, h: float, conn: Array, out: Vector3, wall: Material, trim: Material, dark: Material) -> void:
	var along := Vector3(absf(conn[0].x), 0, absf(conn[0].y))
	var tall := h > 2.0
	var hx := func(a: float, o: float) -> Array: return [a, o] if along.x > 0.5 else [o, a]
	var foot: Array = hx.call(0.17, 0.34)
	var body: Array = hx.call(0.10, 0.245)
	k.post(at, [[foot[0], foot[1], 0.0, trim, 0.3, 0.0], [foot[0], foot[1], 0.28, trim, 1.0, 0.0], [body[0], body[1], 0.38, trim, 0.35, 0.0],
		[body[0], body[1], h - 0.02, trim, 1.0, 0.0], [body[0] - 0.03, body[1] - 0.03, h + 0.03, trim, 0.0, 0.0]], 0.035)
	if out == Vector3.ZERO:
		return
	if (c.x + c.y) % 2 == 0:
		k.strut(trim, at + out * 0.2, out, 0.4, h * 0.66, 0.14)
	elif tall:
		# A vent with its slats, beside the rib.
		var v := at + along * 0.42 + out * 0.2 + Vector3(0, 0.98, 0)
		k.box(trim, v, along * 0.5 + out.abs() * 0.06 + Vector3(0, 0.4, 0), 0.8)
		k.box(dark, v + out * 0.03, along * 0.42 + out.abs() * 0.02 + Vector3(0, 0.32, 0))
		for i in 4:
			k.box(trim, v + out * 0.04 + Vector3(0, -0.12 + i * 0.08, 0), along * 0.42 + out.abs() * 0.03 + Vector3(0, 0.025, 0), 0.4)


## Two pipes along the outside, on brackets.
static func _pipes(k: Kit, mid: Vector3, way: Vector3, long: float, trim: Material, dark: Material) -> void:
	var a := mid - way * long * 0.5
	var b := mid + way * long * 0.5
	k.pipe(trim, a + Vector3(0, 1.62, 0), b + Vector3(0, 1.62, 0), 0.055)
	k.pipe(dark, a + Vector3(0, 1.49, 0), b + Vector3(0, 1.49, 0), 0.03)
	var across := Vector3(absf(way.z), 0, absf(way.x))
	k.box(trim, mid + Vector3(0, 1.57, 0), way.abs() * 0.07 + across * 0.16 + Vector3(0, 0.3, 0), 0.6)


## A steel awning over an outside door, but not on the camera's side.
static func _awning(k: Kit, view: BattleView, cells: Dictionary, c: Vector2i, trim: Material, dark: Material) -> void:
	var o := Vector2i.ZERO
	for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i(0, -1), Vector2i(0, 1)]:
		if not cells.has(c + s) and view._room_tile(cells, c - s):
			o = s
	if o == Vector2i.ZERO or o == Vector2i(0, 1):
		return
	var out := Vector3(o.x, 0, o.y)
	var along := Vector3(absf(out.z), 0, absf(out.x))
	var at := view.cell_pos(c)
	k.level(at.y, at.y + 2.9)
	var tilt := Basis(out.cross(Vector3.UP).normalized(), deg_to_rad(-9.0))
	var mid := at + out * 0.62 + Vector3(0, 2.8, 0)
	k.box(trim, mid, along * CELL * 1.08 + out.abs() * 0.95 + Vector3(0, 0.07, 0), 0.7, tilt)
	k.box(trim, mid + out * 0.47 + Vector3(0, -0.11, 0), along * CELL * 1.08 + out.abs() * 0.05 + Vector3(0, 0.16, 0), 0.9)
	k.lamp(AMBER, mid + tilt * Vector3(0, -0.055, 0), along * CELL * 0.6 + out.abs() * 0.09 + Vector3(0, 0.03, 0), Vector3.DOWN, 0.10 if view.dark_place() else 1.4, {"throw": 0.35}, tilt)
	for s in [-1.0, 1.0]:
		k.pipe(dark, at + along * s * CELL * 0.5 + out * 0.3 + Vector3(0, 2.25, 0), at + along * s * CELL * 0.5 + out * 1.0 + Vector3(0, 2.7, 0), 0.035)


## Boxes, runs, posts and pipes gathered into one mesh a material.
class Kit:
	class Part:                  # what is made of one material
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var places := PackedVector2Array()
		var colors := PackedColorArray()
		var on := PackedVector2Array()       # metres from the middle of its face, across and up
		var halves := PackedFloat32Array()   # ... and how far it is from there to the edges

	var _parts := {}             # Material -> Part
	var _lamps: RangeKit.Heap
	var _low := 0.0
	var _top := 1.0

	## A lamp in its housing (LampKit.strip): `at` and `size` are its glass, along
	## the axes of `turn`, and it looks along `out`.
	func lamp(col: Color, at: Vector3, size: Vector3, out: Vector3, power := 1.3, o := {}, turn := Basis.IDENTITY) -> void:
		var d := o.duplicate()
		d.out = out
		LampKit.strip(_heap(), Transform3D(turn, at), size, Vector3.ZERO, col, power, d)

	## The lamp of a post or a wall: short bars one over the other, `long` high.
	func bars(col: Color, at: Vector3, out: Vector3, long: float, power := 1.3, o := {}) -> void:
		_heap().add(LampKit.upright(long, col, power, o), Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at), null, false)

	func _heap() -> RangeKit.Heap:
		if _lamps == null:
			_lamps = RangeKit.Heap.new([])
		return _lamps

	## From where to where the thing being built stands (for the dirt on it).
	func level(low: float, top: float) -> void:
		_low = low
		_top = top

	func _of(m: Material) -> Part:
		if not _parts.has(m):
			_parts[m] = Part.new()
		return _parts[m]

	## Corners anticlockwise as seen from outside.
	func quad(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, wear := 0.0, paint := 0.0) -> void:
		var s := _of(m)
		var first := s.points.size()
		tri(m, a, b, c, wear, paint)
		tri(m, a, c, d, wear, paint)
		# Where on the face each corner is: paint comes off along the edges.
		var u := (b - a).normalized()
		var n := (b - a).cross(c - a).normalized()
		var v := n.cross(u)
		var half := Vector2((b - a).length(), absf((d - a).dot(v))) * 0.5
		var mid := (a + b + c + d) * 0.25
		for i in range(first, s.points.size()):
			s.on[i] = Vector2((s.points[i] - mid).dot(u), (s.points[i] - mid).dot(v))
			s.halves[i * 2] = half.x
			s.halves[i * 2 + 1] = half.y

	func tri(m: Material, a: Vector3, b: Vector3, c: Vector3, wear := 0.0, paint := 0.0) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			return
		n = n.normalized()
		var s := _of(m)
		var col := Color(wear, paint, 0)
		for p in [a, c, b]:                 # (the engine's front faces run clockwise)
			s.points.append(p)
			s.normals.append(n)
			s.places.append(Vector2(p.y - _low, _top - p.y))
			s.colors.append(col)
			s.on.append(Vector2.ZERO)
			s.halves.append(0.0)
			s.halves.append(0.0)

	func box(m: Material, at: Vector3, size: Vector3, wear := 0.0, turn := Basis.IDENTITY) -> void:
		var h := size * 0.5
		for f in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP], [Vector3.BACK, Vector3.LEFT, Vector3.UP],
				[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP], [Vector3.UP, Vector3.LEFT, Vector3.BACK * -1.0], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD]]:
			var o: Vector3 = f[0] * h
			var up: Vector3 = f[2] * h
			var right: Vector3 = (f[2] as Vector3).cross(f[0]) * h
			quad(m, at + turn * (o - right - up), at + turn * (o + right - up), at + turn * (o + right + up), at + turn * (o - right + up), wear)

	## A wall along `way`: the same outline on both sides. shape: [how far out,
	## how high, material, wear, paint] from the foot up, each up to the next.
	func run(mid: Vector3, way: Vector3, long: float, shape: Array) -> void:
		for s in [1.0, -1.0]:
			var out: Vector3 = Vector3(-way.z, 0, way.x) * s
			var right: Vector3 = Vector3.UP.cross(out) * long * 0.5
			for i in shape.size() - 1:
				var a: Vector3 = mid + out * float(shape[i][0]) + Vector3(0, shape[i][1], 0)
				var b: Vector3 = mid + out * float(shape[i + 1][0]) + Vector3(0, shape[i + 1][1], 0)
				quad(shape[i][2], a - right, a + right, b + right, b - right, shape[i][3], shape[i][4])
		var last: Array = shape[-1]
		var o := Vector3(-way.z, 0, way.x) * float(last[0])
		var r := Vector3.UP.cross(o).normalized() * long * 0.5
		var t := mid + Vector3(0, last[1], 0)
		quad(last[2], t + o - r, t + o + r, t - o + r, t - o - r, last[3], last[4])

	## A post with its corners cut: [half x, half z, height, material, wear, paint]
	## from the foot up.
	func post(at: Vector3, shape: Array, cut: float) -> void:
		var rings := []
		for l in shape:
			var x: float = l[0]
			var z: float = l[1]
			var ring := []
			for p in [Vector2(-x + cut, z), Vector2(x - cut, z), Vector2(x, z - cut), Vector2(x, -z + cut), Vector2(x - cut, -z), Vector2(-x + cut, -z), Vector2(-x, -z + cut), Vector2(-x, z - cut)]:
				ring.append(at + Vector3(p.x, l[2], p.y))
			rings.append(ring)
		for i in rings.size() - 1:
			for j in 8:
				var q := (j + 1) % 8
				quad(shape[i][3], rings[i][j], rings[i][q], rings[i + 1][q], rings[i + 1][j], maxf(shape[i][4], 0.75 * (j % 2)), shape[i][5])
		var t: Array = rings[-1]
		var m: Material = shape[-1][3]
		quad(m, t[0], t[1], t[2], t[7])
		quad(m, t[7], t[2], t[3], t[6])
		quad(m, t[6], t[3], t[4], t[5])

	## A sloping plate against a wall: `at` is the foot of the wall's face.
	func strut(m: Material, at: Vector3, out: Vector3, deep: float, high: float, wide: float) -> void:
		var r := Vector3.UP.cross(out) * wide * 0.5
		var toe := at + out * deep
		var lip := toe + Vector3(0, 0.12, 0)
		var top := at + Vector3(0, high, 0)
		quad(m, toe - r, toe + r, lip + r, lip - r, 0.6)
		quad(m, lip - r, lip + r, top + r, top - r, 0.8)
		for s in [1.0, -1.0]:
			var e: Vector3 = r * s
			if s > 0.0:
				quad(m, toe + e, at + e, top + e, lip + e, 0.2)
			else:
				quad(m, at + e, toe + e, lip + e, top + e, 0.2)

	func pipe(m: Material, a: Vector3, b: Vector3, r: float) -> void:
		var way := (b - a).normalized()
		var u := way.cross(Vector3.UP).normalized() * r
		var v := way.cross(u).normalized() * r
		for i in 8:
			var p := u * cos(TAU * i / 8.0) + v * sin(TAU * i / 8.0)
			var q := u * cos(TAU * (i + 1) / 8.0) + v * sin(TAU * (i + 1) / 8.0)
			quad(m, a + q, a + p, b + p, b + q, 0.3)

	func commit(parent: Node3D) -> void:
		for m in _parts:
			var s: Part = _parts[m]
			if s.points.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = s.points
			arr[Mesh.ARRAY_NORMAL] = s.normals
			arr[Mesh.ARRAY_TEX_UV] = s.on
			arr[Mesh.ARRAY_TEX_UV2] = s.places
			arr[Mesh.ARRAY_COLOR] = s.colors
			arr[Mesh.ARRAY_CUSTOM0] = s.halves
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			var mi := MeshInstance3D.new()
			mi.name = "Compound"
			mi.mesh = mesh
			mi.material_override = m
			mi.set_meta("aim_skip", true)       # merged walls: the aim camera reads the grid for those
			parent.add_child(mi)
		if _lamps == null:
			return
		var had := parent.get_child_count()
		_lamps.done(parent)
		for i in range(had, parent.get_child_count()):
			parent.get_child(i).name = "CompoundLamps"
			parent.get_child(i).set_meta("aim_skip", true)
		_lamps = null
