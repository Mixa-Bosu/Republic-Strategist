class_name ShipKit
extends RefCounted
## Real walls, decks and ceilings for the Mixoo-1's rooms (v0.57, Casper: "lets
## rebuild the hubs textures and all that, make EVERYTHING look better"). The
## rooms used to be flat-coloured boxes. This lays pieces of Quaternius's
## Modular Sci-Fi MegaKit (CC0) over them, with their own panel lines, bolts
## and wear, and lights them with lamps that cast shadows. The boxes stay
## behind the pieces: they are what stops light and what the walker bumps into.
##
## The kit's own numbers: walls are 4 m long and 3 m tall with their inside at
## x = -2, tops run from 3 to 5 m, decks are 4 x 4 m and flat.

const FILE := "res://assets/env/ship_kit.glb"
const LONG := 4.0
const TALL := 3.0
## How far a wall piece's deepest part sits behind its face: the face goes
## this far in front of the slab, or the piece sinks into it.
const DEPTH := {"WallAstra_Straight_Flat": 0.115, "WallAstra_Straight_Divided": 0.115, "WallAstra_Straight": 0.115,
	"WallBand_Straight": 0.215, "WallWindow_Straight": 0.215, "TopCables_Straight": 0.18,
	"WallAstra_Straight_Flat_Window": 0.2}

## Each room's paint: material name -> tint over the kit's texture. Longer
## names win ("MI_Trim_03_Dark" over "MI_Trim_03").
const PAINT := {
	# The medbay: clean and pale, a dark skirting.
	"med": {"MI_Trim_03": "dfe6ea", "MI_Trim_01": "a9bac2", "MI_Trim_02": "8aa6b0", "MI_Trim_03_Dark": "414e57"},
	"med_deck": {"*": "98a8ae"},
	# The bunk room: warm grey.
	"bunk": {"MI_Trim_03": "a7a39b", "MI_Trim_01": "938f88", "MI_Trim_02": "87837c", "MI_Trim_03_Dark": "3a3a3c"},
	"bunk_deck": {"*": "77736d"},
	# Lockers: gunmetal with a green cast.
	"lock": {"MI_Trim_03": "8d989a", "MI_Trim_01": "7f8b8d", "MI_Trim_02": "72807f", "MI_Trim_03_Dark": "2c3436"},
	"lock_deck": {"*": "6b7476"},
	# The corridor.
	"hall": {"MI_Trim_03": "8a97a8", "MI_Trim_01": "7c899a", "MI_Trim_02": "6f7e92", "MI_Trim_03_Dark": "262d37"},
	"hall_deck": {"*": "66707d"},
	# The war room: the darkest, so the holotable is what you look at.
	"war": {"MI_Trim_03": "6c7d93", "MI_Trim_01": "66768b", "MI_Trim_02": "5f7088", "MI_Trim_03_Dark": "1f2630"},
	"war_deck": {"*": "8794a4"},
	"war_dais": {"*": "5f6d80"},
	"war_desk": {"*": "66758a"},
	# The hangar, the mess hall and the reactor room.
	"hangar": {"MI_Trim_03": "8793a1", "MI_Trim_01": "7d8997", "MI_Trim_02": "77838f", "MI_Trim_03_Dark": "2a313a"},
	"hangar_deck": {"*": "7d858e"},
	"mess": {"MI_Trim_03": "b9b2a4", "MI_Trim_01": "9c968b", "MI_Trim_02": "a2745a", "MI_Trim_03_Dark": "45413c"},
	"mess_deck": {"*": "b8b0a4"},
	"engine": {"MI_Trim_03": "7d8288", "MI_Trim_01": "74777b", "MI_Trim_02": "8a6d55", "MI_Trim_03_Dark": "25282c"},
	"engine_deck": {"*": "686c70"},
	"ceil": {"*": "aab4bc"},
	"ceil_dark": {"*": "9aa6b4"},
}

static var _scene: PackedScene
static var _lib := {}      # piece name -> [[Mesh, Transform3D], ...]
static var _mats := {}     # "paint/material" -> material


static func ready() -> bool:
	return ResourceLoader.exists(FILE)


## The meshes that make up one piece.
static func _parts(piece: String) -> Array:
	if _scene == null:
		if not ready():
			return []
		_scene = load(FILE)
		var root: Node = _scene.instantiate()
		for c in root.get_children():
			var list := []
			_collect(c, Transform3D.IDENTITY, list)
			_lib[String(c.name)] = list
		root.free()
	return _lib.get(piece, [])


static func _collect(n: Node, up: Transform3D, list: Array) -> void:
	var xf := up
	if n is Node3D:
		xf = up * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		list.append([(n as MeshInstance3D).mesh, xf])
	for c in n.get_children():
		_collect(c, xf, list)


static func _paint(paint: String, m: Material) -> Material:
	if not (m is BaseMaterial3D) or paint == "":
		return m
	var key := paint + "/" + m.resource_name
	if _mats.has(key):
		return _mats[key]
	var c := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
	var row: Dictionary = PAINT.get(paint, {})
	var best := ""
	for k in row:
		if (String(k) == "*" and best == "") or (m.resource_name.begins_with(k) and (best == "*" or String(k).length() > best.length())):
			best = k
	if best != "" and not m.resource_name.begins_with("M_"):
		c.albedo_color = Color(String(row[best]))
	# Bare metal only shows what it reflects, and in these rooms that is mostly
	# dark: painted metal takes the lamps' light instead.
	c.metallic = 0.25
	c.roughness = 0.9
	if m.resource_name.begins_with("M_Light"):
		c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		c.albedo_color = Color(0.85, 0.93, 1.0)
	if m.resource_name.begins_with("MI_PaddedWall"):
		# The window wall comes with its panes boarded up: take the boards off.
		c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		c.albedo_color.a = 0.0
	if m.resource_name.begins_with("M_Glass"):
		c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		c.albedo_color = Color(0.55, 0.7, 0.9, 0.07)
		c.metallic = 0.0
		c.roughness = 0.1
	_mats[key] = c
	return c


## One piece, as it comes out of the kit.
static func piece(name: String, paint := "") -> Node3D:
	var h := Node3D.new()
	h.name = name
	for p in _parts(name):
		var mi := MeshInstance3D.new()
		mi.mesh = p[0]
		mi.transform = p[1]
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			var q := _paint(paint, m)
			if q != m:
				mi.set_surface_override_material(s, q)
		h.add_child(mi)
	return h


## Put one piece down.
static func put(parent: Node3D, name: String, at: Vector3, yaw := 0.0, scale := Vector3.ONE, paint := "") -> Node3D:
	var p := piece(name, paint)
	parent.add_child(p)
	p.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), at)
	return p


## A run of wall pieces standing on a line from a to b, facing `inward`. They
## stretch a little so a whole number fits. `names` are used in turn.
static func wall(parent: Node3D, names: Variant, a: Vector3, b: Vector3, inward: Vector3, paint: String, tall := TALL, want := LONG) -> void:
	var list: Array = names if names is Array else [names]
	if _parts(String(list[0])).is_empty():
		return
	var len := a.distance_to(b)
	var n := maxi(1, roundi(len / want))
	var dir := (b - a).normalized()
	inward = inward.normalized()
	if Vector3.UP.cross(dir).dot(inward) < 0.0:
		dir = -dir
		a = b
	for i in n:
		var name := String(list[i % list.size()])
		var h := Node3D.new()
		var p := piece(name, paint)
		h.add_child(p)
		p.position.x = 2.0          # its face on the line
		# The slab behind it stops the light: panels needn't cast shadows too.
		if name != "WallAstra_Straight_Divided":
			for m in p.get_children():
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(h)
		h.basis = Basis(inward, Vector3.UP * (tall / TALL), dir.normalized() * (len / n / LONG))
		h.position = a + dir * (len / n) * (i + 0.5) + inward * float(DEPTH.get(name, 0.02))
		if name == "WallAstra_Straight_Divided":
			# Its plates sit too deep for our walls: plain ones on the slab.
			var plate := piece("ShortWall_WhitePlate2_Straight", paint)
			plate.position = Vector3(1.92, 0.78, 0.0)
			plate.scale.y = 1.06
			h.add_child(plate)


## The upper part of a tall wall: the kit's tops, stretched from lo to hi.
static func tops(parent: Node3D, names: Variant, a: Vector3, b: Vector3, inward: Vector3, paint: String, lo: float, hi: float, want := LONG) -> void:
	var k := (hi - lo) / 2.0
	var y := Vector3.UP * (lo - 3.0 * k)
	wall(parent, names, a + y, b + y, inward, paint, TALL * k, want)


## A strip of one of the kit's low walls (`kit_h` metres high there), `h` high
## with its foot at the line's height: skirtings, sills, counters.
static func strip(parent: Node3D, name: String, a: Vector3, b: Vector3, inward: Vector3, paint: String, h: float, kit_h := 1.0, want := LONG) -> void:
	wall(parent, name, a, b, inward, paint, TALL * h / kit_h, want)


## Deck plates (or ceiling plates, face down) over a rectangle in x and z.
static func deck(parent: Node3D, name: String, lo: Vector2, hi: Vector2, y: float, paint: String, size := 2.0, down := false) -> void:
	if _parts(name).is_empty():
		return
	var nx := maxi(1, roundi((hi.x - lo.x) / size))
	var nz := maxi(1, roundi((hi.y - lo.y) / size))
	var sx := (hi.x - lo.x) / nx
	var sz := (hi.y - lo.y) / nz
	for i in nx:
		for j in nz:
			var p := piece(name, paint)
			parent.add_child(p)
			var b := Basis.from_scale(Vector3(sx / LONG, 1.0, sz / LONG))
			if down:
				b = Basis(Vector3.BACK, PI) * b
			p.transform = Transform3D(b, Vector3(lo.x + sx * (i + 0.5), y, lo.y + sz * (j + 0.5)))
			for m in p.get_children():
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A light panel in the ceiling: the kit's window frame with a bright pane.
static func ceiling_panel(parent: Node3D, at: Vector3, w: float, d: float, col: Color, energy := 1.6) -> void:
	RoomDressing._box(parent, Vector3(w + 0.16, 0.05, d + 0.16), at + Vector3(0, -0.015, 0), Models.mat(Color("1b2026"), 0.5, 0.45))
	var pane := RoomDressing._box(parent, Vector3(w, 0.02, d), at + Vector3(0, -0.045, 0), RoomDressing._emit(col, energy))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in [-0.25, 0.0, 0.25]:
		RoomDressing._box(parent, Vector3(w, 0.03, 0.02), at + Vector3(0, -0.05, d * float(k)), Models.mat(Color("2a3038"), 0.5, 0.45)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A lamp that casts shadows close by and drops them further off, so a room
## you aren't in costs nothing.
static func lamp(parent: Node3D, at: Vector3, col: Color, energy: float, reach: float, shadow := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = at
	parent.add_child(l)
	soften(l, shadow)
	return l


## A spot pointing from one place to another.
static func spot(parent: Node3D, from: Vector3, to: Vector3, col: Color, energy: float, angle: float, reach: float, shadow := false) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.spot_range = reach
	l.spot_angle = angle
	l.spot_attenuation = 0.8
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.BACK
	l.transform = Transform3D(Basis.looking_at(dir, up), from)
	parent.add_child(l)
	soften(l, shadow)
	return l


static func soften(l: Light3D, shadow: bool) -> void:
	l.light_specular = 0.35
	if not shadow:
		return
	l.shadow_enabled = true
	l.shadow_bias = 0.04
	l.shadow_blur = 1.6
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 6.0
	l.distance_fade_shadow = 8.0


## What shiny metal in a room reflects: the room itself, captured once.
## Inside its box it also sets the room's own soft light (col, ambient), in
## place of the whole ship's dark blue.
static func probe(parent: Node3D, mid: Vector3, size: Vector3, col := Color("8090a8"), ambient := 0.5, strength := 0.7) -> ReflectionProbe:
	var r := ReflectionProbe.new()
	r.size = size
	r.position = mid
	r.interior = true
	r.box_projection = true
	r.intensity = strength
	r.max_distance = size.length() * 1.2
	r.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	r.ambient_color = col
	r.ambient_color_energy = ambient
	parent.add_child(r)
	return r


## A piece of one of the Sketchfab props cut down for the ship (assets/env/
## props/ship, credits in assets/env/README.md), standing on the floor with
## its front to +z before `yaw`. Null if the file is missing.
static func prop(parent: Node3D, file: String, name: String, at: Vector3, yaw := 0.0, tint := Color.WHITE, scale := 1.0) -> Node3D:
	var n := EnvProps.named("props/ship/%s.glb" % file, name, tint)
	if n == null:
		return null
	parent.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * scale), at)
	return n
