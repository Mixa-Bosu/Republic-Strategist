class_name ShipDeck
extends RefCounted
## Part 6 (boarding): the inside of a crippled Separatist ship, laid out on
## the battle grid and built from ThisisBranden's spaceship modules pack
## (https://thisisbranden.itch.io/spaceship-modules).
##
## The kit is made of 8 m modules. At scale 0.85 one module is exactly four
## battle tiles: three tiles of floor, then one tile that is wall or a door
## before the next module. A deck is three modules wide (a row of rooms, the
## main corridor, another row of rooms) and as long as the ship is big:
##
##   HANGAR (3x3 modules) - corridor modules - BRIDGE (3x3 modules)
##
## plan() only works out the layout (tiles, doors, rooms, where things are);
## build() makes the 3D deck from it, with the roof and the top of every wall
## cut away so the battle camera sees inside.

const KITS := ["res://assets/models/hallway_kit.glb", "res://assets/models/hallway_kit_extras.glb"]
const S := 0.85          # kit scale: 8 m module -> 6.8 m = 4 tiles
const TILE := 1.7        # BattleView.CELL
const SHUTTLE_LONG := 8.3    ## the attack shuttle parked in the hangar, ramp tip to engines (the deck's craft are well under real size)
const SHUTTLE_Z := Vector2(-12.46, 9.0)   ## and the same in her own space, real size
const MOD := 4           # tiles per module
const ROWS := 11
const CUT := 1.35        # walls are sliced off at this height (metres)
const FLOOR := 0
const CRATE := 1
const WALL := 2

## The main corridor, module by module, from the hangar to the bridge.
##   hall                plain corridor
##   door                corridor that ends in a bulkhead door
##   t:<room>            junction with one side room
##   x:<room>:<room>     junction with a room on each side
## Rooms: security (the console that locks the pods), pods (escape pods),
## barracks (a long room of droids), stores (crates and a strongbox).
## wait = rounds the leader spends wiping the computers before he runs.
## party = how many of the detachment fit in the first wave.
## crew = how full the posts are (a big ship's droids are spread thinner).
const SIZES := {
	"frigate": {"spine": ["hall", "x:security:barracks", "door", "t:pods"], "wait": 3, "party": 8, "crew": 1.0},
	"capital": {"spine": ["hall", "x:security:barracks", "door", "t:stores", "t:pods", "hall"], "wait": 4, "party": 10, "crew": 1.0},
	"super": {"spine": ["hall", "t:stores", "door", "x:security:barracks", "hall", "door", "x:pods:barracks", "t:stores"], "wait": 6, "party": 12, "crew": 0.9},
}

const ROOM_NAMES := {
	"hangar": "Hangar", "bridge": "Bridge", "security": "Security station", "pods": "Escape pods",
	"barracks": "Droid racks", "stores": "Stores",
}


# ================================================================ layout

## Works out a deck. Everything is in tiles: grid[x][y], x along the ship
## (hangar at 0, bridge at the far end), y across it.
static func plan(size: String, rng: RandomNumberGenerator) -> Dictionary:
	var spec: Dictionary = SIZES.get(size, SIZES.frigate)
	var spine: Array = spec.spine
	var k := spine.size()
	var cols := MOD * (k + 6) - 1
	var grid := []
	for x in cols:
		var col := []
		col.resize(ROWS)
		col.fill(WALL)
		grid.append(col)
	var d := {
		"size": size, "cols": cols, "rows": ROWS, "grid": grid, "wait": int(spec.wait), "party": int(spec.party), "crew": float(spec.crew),
		"pieces": [],      # {name, mi, mj, rot}: kit pieces by module
		"doors": [],       # {cell, out: Vector2i, open}
		"rooms": [],       # {kind, cells, door, name}
		"posts": [],       # {cells, n, room}: where the garrison stands
		"props": [],       # {kind, cell, ...}: things the view puts down
		"poi": {},         # "console" / "helm" / "loot<n>" -> tile, "pods" -> tiles
		"deploy": [],      # where the boarding party starts
		"cover": {},       # tile -> "console" / "rack" (what a CRATE tile looks like; cargo if not listed)
	}
	# ---- the hangar: the attack shuttle has set you down in it (CineShuttle.land)
	_carve(grid, 0, 0, 10, 10)
	d.pieces.append({"name": "Room_Big_Square", "mi": 2, "mj": 1, "rot": 90})
	d.doors.append({"cell": Vector2i(11, 5), "out": Vector2i(1, 0), "open": false})
	grid[11][5] = FLOOR
	var hangar := _cells(0, 0, 10, 10)
	d.rooms.append({"kind": "hangar", "cells": hangar, "door": Vector2i(11, 5), "name": ROOM_NAMES.hangar})
	# The attack shuttle stands at the stern, where she set you down, and
	# nobody can stand under her. (Until v0.130 it was the gunship that was
	# parked on these squares, which is why the prop is still called "laat":
	# a fight saved before then knows it by that name.)
	for x in range(0, 5):
		for y in range(3, 8):
			grid[x][y] = WALL
	d.props.append({"kind": "laat", "cell": Vector2i(2, 5)})
	for x in range(1, 7):
		for y in range(0, ROWS):
			if grid[x][y] == FLOOR and (x >= 5 or y <= 2 or y >= 8):
				d.deploy.append(Vector2i(x, y))
	for c in [Vector2i(7, 2), Vector2i(7, 8), Vector2i(8, 4), Vector2i(8, 6), Vector2i(9, 1), Vector2i(9, 9), Vector2i(10, 3), Vector2i(10, 7)]:
		if rng.randf() < 0.8:
			grid[c.x][c.y] = CRATE
	# ---- the main corridor
	var loot := 0
	var flip: bool = rng.randf() < 0.5
	for s in k:
		var mi := 3 + s
		var x0 := MOD * mi
		var parts: PackedStringArray = String(spine[s]).split(":")
		_carve(grid, x0, 4, x0 + 3, 6)
		var hall := _cells(x0, 4, x0 + 2, 6)
		var last: bool = s == k - 1
		match parts[0]:
			"hall":
				d.pieces.append({"name": "Hall_Light" if s % 2 == 0 else "Hall_NoLight", "mi": mi, "mj": 1, "rot": 90})
			"door":
				d.pieces.append({"name": "Hall_Door_End", "mi": mi, "mj": 1, "rot": -90})
				grid[x0 + 3][4] = WALL
				grid[x0 + 3][6] = WALL
				d.doors.append({"cell": Vector2i(x0 + 3, 5), "out": Vector2i(1, 0), "open": false, "bulkhead": true})
			"t", "x":
				var sides := [-1 if flip else 1]
				if parts[0] == "x":
					sides.append(-sides[0])
					d.pieces.append({"name": "Hall_Junction_X", "mi": mi, "mj": 1, "rot": 0})
				else:
					d.pieces.append({"name": "Hall_Junction_T", "mi": mi, "mj": 1, "rot": 180 if sides[0] < 0 else 0})
				flip = not flip
				for r in sides.size():
					var kind := String(parts[1 + r])
					# A long room reaches over the next module: only if nothing else is there.
					var next_plain: bool = s + 1 < k and not String(spine[s + 1]).contains(":")
					var prev_plain: bool = s > 0 and not String(spine[s - 1]).contains(":")
					var grow := 0
					if kind == "barracks":
						grow = 1 if next_plain else (-1 if prev_plain else 0)
					var room := _room(d, mi, sides[r], kind, grow)
					if kind == "stores":
						d.poi["loot%d" % loot] = room.back
						loot += 1
		if last:
			# The bridge's own door closes the end of the corridor.
			grid[x0 + 3][4] = WALL
			grid[x0 + 3][6] = WALL
		# Cover along the corridor walls, never two side by side.
		if parts[0] in ["hall", "door"]:
			var cx: int = x0 + rng.randi() % 3
			grid[cx][4 if rng.randf() < 0.5 else 6] = CRATE
			if rng.randf() < 0.6:
				var cx2: int = x0 + (cx - x0 + 1 + rng.randi() % 2) % 3
				if absi(cx2 - cx) > 0:
					grid[cx2][6 if grid[cx][4] == CRATE else 4] = CRATE
		# Who stands in it. The first corridor is the picket line.
		var n := 2 if s == 0 or parts[0] == "door" else 1
		d.posts.append({"cells": hall.filter(func(c): return grid[c.x][c.y] == FLOOR), "n": n, "room": "corridor"})
	# ---- the bridge
	var bi := 3 + k
	var bx := MOD * bi
	var centre := Vector2i(bx + 5, 5)
	var bridge := []
	for x in range(bx, bx + 11):
		for y in ROWS:
			if Vector2(x - centre.x, y - centre.y).length() <= 5.3:
				grid[x][y] = FLOOR
				bridge.append(Vector2i(x, y))
	d.pieces.append({"name": "Room_Big_Round", "mi": bi, "mj": 1, "rot": -90})
	d.doors.append({"cell": Vector2i(bx - 1, 5), "out": Vector2i(-1, 0), "open": false, "bridge": true})
	d.rooms.append({"kind": "bridge", "cells": bridge, "door": Vector2i(bx - 1, 5), "name": ROOM_NAMES.bridge})
	d.poi["helm"] = Vector2i(bx + 9, 5)
	d.leader = Vector2i(bx + 8, 5)
	# Consoles: a ring of stations around the holo-table in the middle.
	for c in [Vector2i(0, 0), Vector2i(-2, -3), Vector2i(-2, 3), Vector2i(2, -3), Vector2i(2, 3), Vector2i(4, -2), Vector2i(4, 2), Vector2i(-3, -1), Vector2i(-3, 1)]:
		var t: Vector2i = centre + c
		grid[t.x][t.y] = CRATE
		d.cover[t] = "holotable" if c == Vector2i(0, 0) else "console"
	d.props.append({"kind": "helm", "cell": d.poi.helm, "side": 0})
	d.posts.append({"cells": bridge.filter(func(c): return grid[c.x][c.y] == FLOOR and c.x >= bx + 5 and c != d.poi.helm and c != d.leader), "n": 2, "room": "bridge", "guard": true})
	d.posts.append({"cells": bridge.filter(func(c): return grid[c.x][c.y] == FLOOR and c.x < bx + 5), "n": 1, "room": "bridge"})
	# Nobody is posted right at a door (it would stand open from the start),
	# and the picket keeps out of sight of the hangar.
	for post in d.posts:
		post.cells = post.cells.filter(func(c):
			for door in d.doors:
				if maxi(absi(c.x - door.cell.x), absi(c.y - door.cell.y)) <= 1:
					return false
			return true)
	return d


static func _carve(grid: Array, x0: int, y0: int, x1: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if x >= 0 and x < grid.size():
				grid[x][y] = FLOOR


static func _cells(x0: int, y0: int, x1: int, y1: int) -> Array:
	var out := []
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			out.append(Vector2i(x, y))
	return out


## A side room off the junction at module mi. side: -1 = the row above the
## corridor (y 0-2), +1 = below (y 8-10). grow: a long room reaches one
## module towards the bridge (+1) or the hangar (-1).
static func _room(d: Dictionary, mi: int, side: int, kind: String, grow: int) -> Dictionary:
	var grid: Array = d.grid
	var x0 := MOD * mi
	var y0 := 0 if side < 0 else 8
	var xa := x0
	var xb := x0 + 2
	var piece := "Room_Small"
	if grow != 0:
		# Room_Long_R reaches along the piece's own +x, _L along -x.
		var right: bool = (grow > 0) == (side < 0)
		piece = "Room_Long_R" if right else "Room_Long_L"
		if grow > 0:
			xb = x0 + 6
		else:
			xa = x0 - 4
	_carve(grid, xa, y0, xb, y0 + 2)
	var door := Vector2i(x0 + 1, 3 if side < 0 else 7)
	grid[door.x][door.y] = FLOOR
	d.pieces.append({"name": piece, "mi": mi, "mj": 0 if side < 0 else 2, "rot": 0 if side < 0 else 180})
	d.doors.append({"cell": door, "out": Vector2i(0, 1 if side < 0 else -1), "open": false})
	var back_y := y0 if side < 0 else y0 + 2
	var room := {"kind": kind, "cells": _cells(xa, y0, xb, y0 + 2), "door": door, "name": ROOM_NAMES.get(kind, kind),
		"back": Vector2i(x0 + 1, back_y), "side": side}
	d.rooms.append(room)
	var free: Array = room.cells.duplicate()
	match kind:
		"security":
			d.poi["console"] = room.back
			d.props.append({"kind": "console", "cell": room.back, "side": side})
			free.erase(room.back)
			d.posts.append({"cells": free, "n": 1, "room": kind})
		"pods":
			var pods := []
			for x in range(x0, x0 + 3):
				pods.append(Vector2i(x, back_y))
				free.erase(Vector2i(x, back_y))
			d.poi["pods"] = pods
			d.pod_door = door
			d.props.append({"kind": "pods", "cells": pods, "side": side})
			d.posts.append({"cells": free, "n": 1, "room": kind})
		"barracks":
			# Racks down the back wall are cover; the droids stand in front.
			for x in range(xa + 1, xb, 2):
				if x != x0 + 1:
					grid[x][back_y] = CRATE
					d.cover[Vector2i(x, back_y)] = "rack"
					free.erase(Vector2i(x, back_y))
			d.posts.append({"cells": free, "n": 3 if grow != 0 else 2, "room": kind})
		"stores":
			for c in [Vector2i(x0, back_y), Vector2i(x0 + 2, back_y)]:
				grid[c.x][c.y] = CRATE
				free.erase(c)
			free.erase(room.back)
			d.props.append({"kind": "loot", "cell": room.back, "side": side})
			d.posts.append({"cells": free, "n": 1, "room": kind})
	return room


## Tile -> index into d.doors.
static func door_map(d: Dictionary) -> Dictionary:
	var out := {}
	for i in d.doors.size():
		out[d.doors[i].cell] = i
	return out


## The room a tile belongs to ("" in the corridor).
static func room_at(d: Dictionary, c: Vector2i) -> Dictionary:
	for r in d.rooms:
		if r.cells.has(c):
			return r
	return {}


# ================================================================ 3D

const CUT_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// A kit piece with its roof and upper walls sliced away. The inside of the
// cut walls is drawn as a flat dark cap so they read as solid.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float cut = 1.35;
uniform vec3 cap : source_color = vec3(0.025, 0.03, 0.04);
varying float wy;
void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	if (wy > cut) {
		discard;
	}
	vec3 a = texture(tex, UV).rgb * tint.rgb;
	if (FRONT_FACING) {
		ALBEDO = a;
		EMISSION = a * glow;
		ROUGHNESS = 0.85;
	} else {
		ALBEDO = cap;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
"""

static var _meshes := {}      # piece name -> Mesh
static var _mats := {}        # source material id -> ShaderMaterial
static var _shader: Shader
static var _white: ImageTexture


static func _load_kit() -> void:
	if not _meshes.is_empty():
		return
	for path in KITS:
		var sc: PackedScene = load(path)
		if sc == null:
			continue
		var root := sc.instantiate()
		for c in root.get_children():
			if c is MeshInstance3D:
				_meshes[String(c.name)] = (c as MeshInstance3D).mesh
		root.free()


static func _cut_mat(m: Material, tint: Color) -> ShaderMaterial:
	var key := str(m.get_instance_id() if m != null else 0) + tint.to_html()
	if _mats.has(key):
		return _mats[key]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CUT_SHADER
	if _white == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	var bm := m as BaseMaterial3D
	var col := tint
	var glow := 0.0
	var tex: Texture2D = _white
	if bm != null:
		if bm.albedo_texture != null:
			tex = bm.albedo_texture
		col = Color(bm.albedo_color.r * tint.r, bm.albedo_color.g * tint.g, bm.albedo_color.b * tint.b)
		if bm.emission_enabled:
			glow = 1.6
			col = Color.WHITE
	sm.set_shader_parameter("tex", tex)
	sm.set_shader_parameter("tint", col)
	sm.set_shader_parameter("glow", glow)
	sm.set_shader_parameter("cut", CUT)
	_mats[key] = sm
	return sm


## One kit piece, scaled to the battle grid, with the cut-away material.
static func piece(pname: String, tint: Color) -> MeshInstance3D:
	_load_kit()
	var n := MeshInstance3D.new()
	var mesh: Mesh = _meshes.get(pname)
	if mesh == null:
		return n
	n.mesh = mesh
	for i in mesh.get_surface_count():
		n.set_surface_override_material(i, _cut_mat(mesh.surface_get_material(i), tint))
	n.scale = Vector3.ONE * S
	return n


## Where a tile is in the deck's own space (the same as BattleView.cell_pos).
static func tile_pos(d: Dictionary, c: Vector2) -> Vector3:
	return Vector3((c.x - (int(d.cols) - 1) / 2.0) * TILE, 0.0, (c.y - (int(d.rows) - 1) / 2.0) * TILE)


## Builds the deck under 'parent'. Returns what the view needs to animate:
## {"doors": [ {top, bottom} per door ], "marks": {poi id -> Node3D}}.
static func build(d: Dictionary, parent: Node3D, tint := Color(0.62, 0.68, 0.8)) -> Dictionary:
	var out := {"doors": [], "marks": {}}
	for p in d.pieces:
		var n := piece(String(p.name), tint)
		n.position = tile_pos(d, Vector2(MOD * int(p.mi) + 1, MOD * int(p.mj) + 1))
		n.rotation_degrees.y = float(p.rot)
		parent.add_child(n)
	# Doors: two leaves that part, the kit's own.
	for door in d.doors:
		var holder := Node3D.new()
		var out_dir := Vector2(door.out)
		holder.position = tile_pos(d, Vector2(door.cell) + out_dir * 0.25)
		holder.rotation.y = atan2(out_dir.x, out_dir.y)
		parent.add_child(holder)
		var top := piece("Door_Small_Top", tint)
		var bottom := piece("Door_Small_Bottom", tint)
		holder.add_child(top)
		holder.add_child(bottom)
		out.doors.append({"top": top, "bottom": bottom, "open": false})
	return out


# ================================================================ dressing

## Dark, cold and lit by its own lamps: a Separatist ship with the power low.
static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("020305")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("7f8fb4")
	e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.glow_enabled = true
	e.glow_intensity = 0.9
	return e


static func _box(size: Vector3, col: Color, metal := 0.4, rough := 0.6) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = rough
	m.material_override = mat
	return m


static func _lit(size: Vector3, col: Color, energy := 2.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	m.material_override = mat
	return m


## What stands on a cover tile: cargo by default, a bridge console, a rack
## of folded droids, or the holo-table.
static func make_cover(kind: String, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	# Cargo is the sci-fi kit's crates and barrels from v0.34 (Quaternius).
	if kind == "":
		var pick: String = ["Prop_Crate3", "Prop_Crate4", "Prop_Barrel_Large", "Prop_Crate3"][rng.randi() % 4]
		var n := EnvProps.kit(pick)
		if n != null and pick == "Prop_Barrel_Large":
			for j in 3:
				var bar := EnvProps.kit(pick) if j > 0 else n
				EnvProps.fit_height(bar, 1.05)
				bar.position = Vector3(cos(j * TAU / 3.0), 0, sin(j * TAU / 3.0)) * 0.32
				root.add_child(bar)
			root.rotation.y = rng.randf() * TAU
			return root
		if n != null:
			EnvProps.fit_height(n, rng.randf_range(0.95, 1.1))
			n.rotation.y = (rng.randi() % 4) * PI / 2 + rng.randf_range(-0.15, 0.15)
			return n
	match kind:
		"console":
			var base := _box(Vector3(1.25, 0.85, 0.8), Color("2b303b"), 0.6, 0.45)
			base.position.y = 0.425
			root.add_child(base)
			var screen := _lit(Vector3(1.05, 0.04, 0.55), Color("3fa9ff") if rng.randf() < 0.7 else Color("ff8a3a"), 0.9)
			screen.position = Vector3(0, 0.87, 0)
			screen.rotation_degrees.x = 8
			root.add_child(screen)
			root.rotation.y = rng.randi_range(0, 3) * PI / 2
		"rack":
			var frame := _box(Vector3(1.3, 1.25, 0.5), Color("3a3f4a"), 0.7, 0.4)
			frame.position.y = 0.625
			root.add_child(frame)
			for i in 3:
				var slot := _box(Vector3(0.28, 0.95, 0.12), Color("b9a57a"), 0.2, 0.7)
				slot.position = Vector3(-0.4 + i * 0.4, 0.62, 0.28)
				root.add_child(slot)
			var strip := _lit(Vector3(1.3, 0.05, 0.05), Color("ff4a3a"), 2.2)
			strip.position = Vector3(0, 1.26, 0.25)
			root.add_child(strip)
		"holotable":
			var foot := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.75
			cyl.bottom_radius = 0.6
			cyl.height = 0.8
			foot.mesh = cyl
			var fm := StandardMaterial3D.new()
			fm.albedo_color = Color("262b35")
			fm.metallic = 0.7
			fm.roughness = 0.4
			foot.material_override = fm
			foot.position.y = 0.4
			root.add_child(foot)
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 0.66
			dm.bottom_radius = 0.66
			dm.height = 0.03
			disc.mesh = dm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color("3fa9ff")
			gm.emission_enabled = true
			gm.emission = Color("3fa9ff")
			gm.emission_energy_multiplier = 2.5
			disc.material_override = gm
			disc.position.y = 0.82
			root.add_child(disc)
			var holo := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.5, 0.9, 0.16)
			holo.mesh = pm
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.3, 0.75, 1.0, 0.35)
			hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			hm.cull_mode = BaseMaterial3D.CULL_DISABLED
			holo.material_override = hm
			holo.rotation_degrees = Vector3(90, 0, 90)
			holo.position.y = 1.25
			root.add_child(holo)
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("5fb8ff")
			lamp.omni_range = 6.0
			lamp.light_energy = 1.2
			lamp.position.y = 1.6
			root.add_child(lamp)
		_:
			var cols := [Color("4a4f3c"), Color("3d4654"), Color("5a4634"), Color("44484f")]
			var w := rng.randf_range(1.05, 1.3)
			var h := rng.randf_range(0.8, 1.05)
			var crate := _box(Vector3(w, h, w), cols[rng.randi() % cols.size()], 0.3, 0.7)
			crate.position.y = h / 2.0
			root.add_child(crate)
			var band := _lit(Vector3(w + 0.02, 0.06, w + 0.02), Color("ffb347"), 0.9)
			band.position.y = h * 0.72
			root.add_child(band)
			if rng.randf() < 0.35:
				var top := _box(Vector3(w * 0.6, h * 0.55, w * 0.6), cols[rng.randi() % cols.size()], 0.3, 0.7)
				top.position.y = h + h * 0.275
				top.rotation.y = rng.randf() * 0.6
				root.add_child(top)
			root.rotation.y = rng.randf_range(-0.2, 0.2)
	return root


## A ring on the floor with a name floating over it: stand here.
static func _mark(text: String, col: Color) -> Node3D:
	var root := Node3D.new()
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.7
	ring.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	ring.material_override = mat
	ring.position.y = 0.06
	ring.name = "Ring"
	root.add_child(ring)
	var l := Label3D.new()
	l.text = text
	l.font = UITheme.font(400)
	l.font_size = 40
	l.pixel_size = 0.011
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.position.y = 2.7
	l.name = "Label"
	root.add_child(l)
	return root


## Our attack shuttle where she set them down, at the size the deck's craft
## are, her ramp down towards the room (Casper, Dec 23: "lets make it so it
## stays here so the guys arent stranded. And replace the LAAT model in the
## mission with the shuttle"). Until v0.130 the gunship was parked here.
static func parked_shuttle() -> Node3D:
	var holder := Node3D.new()
	holder.name = "ParkedShuttle"
	var ship := AttackShuttle.create()
	AttackShuttle.wings(ship, 1.0)
	AttackShuttle.hatch(ship, 1.0)
	AttackShuttle.legs(ship, 1.0)
	var k := SHUTTLE_LONG / (SHUTTLE_Z.y - SHUTTLE_Z.x)
	ship.scale = Vector3.ONE * k
	# (her nose is -z: turned to the room, and her middle over the middle of
	# her squares)
	ship.rotation.y = -PI / 2.0
	ship.position = Vector3(-(SHUTTLE_Z.x + SHUTTLE_Z.y) / 2.0 * k, 0.0, 0.0)
	holder.add_child(ship)
	return holder


## Lamps, what is parked in the hangar, consoles, the escape pods and the
## marks you can stand on. `laat`: what stands on the "laat" prop's squares,
## on the deck and turned as it should be (parked_shuttle()). Returns
## {"marks": {poi id -> Node3D}, "pods": [hatch lamps]}.
static func dress(d: Dictionary, parent: Node3D, laat: Node3D) -> Dictionary:
	var out := {"marks": {}, "pods": []}
	# Lamps: one per corridor module, a few in the big rooms, one per side room.
	var lamps := []
	for p in d.pieces:
		var at := Vector2(MOD * int(p.mi) + 1, MOD * int(p.mj) + 1)
		var pname := String(p.name)
		if pname.begins_with("Room_Big"):
			var deep := Vector2(-4, 0) if int(p.rot) > 0 else Vector2(4, 0)
			lamps.append([at + deep + Vector2(0, -3), Color("b8c8ff"), 12.0, 1.3])
			lamps.append([at + deep + Vector2(0, 3), Color("b8c8ff"), 12.0, 1.3])
			lamps.append([at + deep * 1.9, Color("ff7a5a") if int(p.rot) < 0 else Color("b8c8ff"), 11.0, 1.2])
		elif pname.begins_with("Room"):
			lamps.append([at, Color("ffc48a"), 8.0, 1.1])
		else:
			lamps.append([at, Color("ff5a44") if int(p.mi) % 2 == 0 else Color("c8d4ff"), 9.0, 1.15])
	for e in lamps:
		var lamp := OmniLight3D.new()
		lamp.light_color = e[1]
		lamp.omni_range = float(e[2])
		lamp.light_energy = float(e[3])
		lamp.position = tile_pos(d, e[0]) + Vector3(0, 3.4, 0)
		parent.add_child(lamp)
	for pr in d.props:
		match String(pr.kind):
			"laat":
				if laat != null:
					laat.position = tile_pos(d, Vector2(pr.cell))
					parent.add_child(laat)
			"console":
				var m := _mark("SECURITY CONSOLE", Color("5fd0ff"))
				m.position = tile_pos(d, Vector2(pr.cell))
				parent.add_child(m)
				out.marks["console"] = m
				_wall_panel(d, parent, pr.cell, int(pr.side), Color("5fd0ff"))
			"helm":
				var m2 := _mark("HELM", Color("ffd166"))
				m2.position = tile_pos(d, Vector2(pr.cell))
				parent.add_child(m2)
				out.marks["helm"] = m2
				var desk := make_cover("console", RandomNumberGenerator.new())
				desk.rotation.y = PI / 2
				desk.position = tile_pos(d, Vector2(pr.cell) + Vector2(0.85, 0))
				desk.scale = Vector3(1.4, 1.0, 0.7)
				parent.add_child(desk)
			"loot":
				var id := ""
				for k in d.poi:
					if String(k).begins_with("loot") and d.poi[k] == pr.cell:
						id = k
				var m3 := _mark("STRONGBOX", Color("7dff9a"))
				m3.position = tile_pos(d, Vector2(pr.cell))
				parent.add_child(m3)
				out.marks[id] = m3
				var back := Vector2(0, -0.62 if int(pr.side) < 0 else 0.62)
				var chest: Node3D = EnvProps.kit("Prop_Chest")
				if chest != null:
					EnvProps.fit_width(chest, 0.9)
					chest.rotation.y = 0.0 if int(pr.side) < 0 else PI
					chest.position = tile_pos(d, Vector2(pr.cell) + back * 0.9)
				else:
					chest = _box(Vector3(0.9, 0.5, 0.3), Color("59512f"), 0.6, 0.4)
					chest.position = tile_pos(d, Vector2(pr.cell) + back) + Vector3(0, 0.25, 0)
				parent.add_child(chest)
			"pods":
				var cells: Array = pr.cells
				for c in cells:
					var back2 := Vector2(0, -0.58 if int(pr.side) < 0 else 0.58)
					var hatch := MeshInstance3D.new()
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.55
					cyl.bottom_radius = 0.55
					cyl.height = 0.12
					hatch.mesh = cyl
					var hm := StandardMaterial3D.new()
					hm.albedo_color = Color("ff9a3a")
					hm.emission_enabled = true
					hm.emission = Color("ff9a3a")
					hm.emission_energy_multiplier = 2.0
					hatch.material_override = hm
					hatch.rotation_degrees.x = 90
					hatch.position = tile_pos(d, Vector2(c) + back2) + Vector3(0, 0.75, 0)
					parent.add_child(hatch)
					out.pods.append(hatch)
				var mid: Vector2i = cells[cells.size() / 2]
				var m4 := _mark("ESCAPE PODS", Color("ff9a3a"))
				m4.get_node("Ring").visible = false
				m4.position = tile_pos(d, Vector2(mid))
				parent.add_child(m4)
				out.marks["pods"] = m4
	return out


static func _wall_panel(d: Dictionary, parent: Node3D, cell: Vector2i, side: int, col: Color) -> void:
	var back := Vector2(0, -0.62 if side < 0 else 0.62)
	var base := _box(Vector3(1.2, 1.1, 0.3), Color("2b303b"), 0.6, 0.45)
	base.position = tile_pos(d, Vector2(cell) + back) + Vector3(0, 0.55, 0)
	parent.add_child(base)
	var screen := _lit(Vector3(1.0, 0.5, 0.04), col, 2.0)
	screen.position = base.position + Vector3(0, 0.25, 0.17 if side < 0 else -0.17)
	parent.add_child(screen)
