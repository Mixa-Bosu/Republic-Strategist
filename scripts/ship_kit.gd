class_name ShipKit
extends RefCounted
## Real walls, decks and ceilings for the Mixoo-1's rooms. This lays pieces of
## Quaternius's Modular Sci-Fi MegaKit (CC0) over the rooms' flat-coloured
## boxes, with their own panel lines, bolts and wear, and lights them with lamps
## that cast shadows. The boxes stay behind the pieces: they are what stops
## light and what the walker bumps into.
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
	"med": {"MI_Trim_03": "dfe6ea", "MI_Trim_01": "a9bac2", "MI_Trim_02": "8aa6b0", "MI_Trim_03_Dark": "8fa0ab"},
	"med_deck": {"*": "98a8ae"},
	# The bunk room: warm grey.
	"bunk": {"MI_Trim_03": "a7a39b", "MI_Trim_01": "938f88", "MI_Trim_02": "87837c", "MI_Trim_03_Dark": "86827c"},
	"bunk_deck": {"*": "77736d"},
	# Lockers: gunmetal with a green cast.
	"lock": {"MI_Trim_03": "8d989a", "MI_Trim_01": "7f8b8d", "MI_Trim_02": "72807f", "MI_Trim_03_Dark": "6f7c7e"},
	"lock_deck": {"*": "6b7476"},
	# The corridor.
	"hall": {"MI_Trim_03": "8a97a8", "MI_Trim_01": "7c899a", "MI_Trim_02": "6f7e92", "MI_Trim_03_Dark": "6a7789"},
	"hall_deck": {"*": "66707d"},
	"lift_deck": {"*": "c2ccd8"},
	# The war room: the darkest, so the holotable is what you look at.
	"war": {"MI_Trim_03": "6c7d93", "MI_Trim_01": "66768b", "MI_Trim_02": "5f7088", "MI_Trim_03_Dark": "55647a"},
	"war_deck": {"*": "8794a4"},
	"war_dais": {"*": "5f6d80"},
	"war_desk": {"*": "8493a9"},
	# The hangar, the mess hall and the reactor room.
	"hangar": {"MI_Trim_03": "8793a1", "MI_Trim_01": "7d8997", "MI_Trim_02": "77838f", "MI_Trim_03_Dark": "6e7a88"},
	"hangar_deck": {"*": "7d858e"},
	"mess": {"MI_Trim_03": "b9b2a4", "MI_Trim_01": "9c968b", "MI_Trim_02": "a2745a", "MI_Trim_03_Dark": "968c7e"},
	"mess_deck": {"*": "b8b0a4"},
	"galley": {"MI_Trim_03": "b4b2a8", "MI_Trim_01": "8f8f8a", "MI_Trim_02": "8d8f90", "MI_Trim_03_Dark": "74777a"},
	"engine": {"MI_Trim_03": "7d8288", "MI_Trim_01": "74777b", "MI_Trim_02": "8a6d55", "MI_Trim_03_Dark": "666b70"},
	"engine_deck": {"*": "686c70"},
	# The big panelled walls of the bunk room, the lockers and the reactor room:
	# a shade under the rest, or the lamps make them the brightest thing there.
	"bunk_wall": {"MI_Trim_03": "8c8276", "MI_Trim_01": "7d746a", "MI_Trim_02": "766d63", "MI_Trim_03_Dark": "766f66"},
	"lock_wall": {"MI_Trim_03": "6d7a78", "MI_Trim_01": "64716f", "MI_Trim_02": "606e6c", "MI_Trim_03_Dark": "606c6d"},
	"engine_wall": {"MI_Trim_03": "6c6257", "MI_Trim_01": "685f57", "MI_Trim_02": "8a6d55", "MI_Trim_03_Dark": "5a5651"},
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
		if m.resource_name.contains("_Dark"):
			# (its own texture is nearly black: the skirtings read as holes)
			c.albedo_color = Color(c.albedo_color.r * 2.0, c.albedo_color.g * 2.0, c.albedo_color.b * 2.0)
	# Bare metal only shows what it reflects, and in these rooms that is mostly
	# dark: painted metal takes the lamps' light instead.
	c.metallic = 0.25
	c.roughness = 0.9
	if not paint.contains("deck"):
		# (a lamp on a wall or a roof is a soft light on paint, not a white spot)
		c.metallic_specular = 0.15
	if m.resource_name.begins_with("M_Light"):
		c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		c.albedo_color = Color(0.85, 0.93, 1.0)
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
	LampShadows.mind(l)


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


## The loose ends of the runs of pipe, in each one's own frame: where, and which
## way it looks. The coolant's pipes are 0.1 m thick (radius), the red ones 0.042.
const PIPE_ENDS := {"RunA": [[Vector3(0, 1.64, -2.58), Vector3.FORWARD], [Vector3(0, 0.12, 1.9), Vector3.FORWARD]],
	"RunB": [[Vector3(-0.01, 0.32, -3.44), Vector3.DOWN], [Vector3(-0.02, 0.81, 3.51), Vector3.BACK]],
	"RedRun": [[Vector3(0, 0.01, -0.96), Vector3.DOWN], [Vector3(0, 0.01, 0.96), Vector3.DOWN]],
	"RedStraight": [[Vector3(0, 0.057, -0.88), Vector3.FORWARD], [Vector3(0, 0.057, 0.88), Vector3.BACK]]}

## A run of pipe along a wall that goes somewhere at both its ends: down through
## the deck, or round a bend and into the wall. `wall`: from the pipe to the face of
## that wall, straight. `painted`: in the ship's own scuffed paint, for one you
## pass close by (its own picture is coarse).
static func pipe_run(parent: Node3D, name: String, at: Vector3, yaw: float, tint: Color, k: float, wall: Vector3, painted := false) -> void:
	var run := prop(parent, "pipes", name, at, yaw, tint, k)
	if run == null:
		return
	var red := name.begins_with("Red")
	var r := (0.042 if red else 0.1) * k
	var steel := metal(Color("3a3f45"), 0.35, 0.5, "satin")
	var paint := metal(Color("6b3a2a"), 0.35, 0.5, "satin")
	var coat: Material = null if not painted else (paint if red else metal(Color("8c8576"), 0.3, 0.55))
	_coated(run, coat)
	for e in PIPE_ENDS[name]:
		var from: Vector3 = run.transform * (e[0] as Vector3)
		var way: Vector3 = run.basis.orthonormalized() * (e[1] as Vector3)
		var to := Vector3(from.x, 0.0, from.z)
		var on := Vector3.DOWN
		if way.y > -0.5:
			on = wall.normalized()
			if red:
				# (a block on its end, and a stub out of that)
				EmptyBeds._tube(parent, from - way * 0.05, from + way * 0.05, r * 1.7, steel)
				to = from + wall
			else:
				# The bend: it comes in along z and leaves along y, 0.16 m further on.
				var b := Basis(on.cross(way), on, way)
				var bend := prop(parent, "pipes", "Elbow", from, 0.0, tint)
				_coated(bend, coat)
				bend.transform = Transform3D(b.scaled_local(Vector3.ONE * k), from - b * Vector3(0, 0.12, -0.35) * k)
				from = bend.transform * Vector3(0, 0.28, 0.23)
				to = from + wall - on * 0.16 * k
		if red:
			EmptyBeds._tube(parent, from, to, r, paint)
		else:
			var rest := prop(parent, "pipes", "Straight", from, 0.0, tint)
			_coated(rest, coat)
			var side := on.cross(Vector3.BACK if absf(on.z) < 0.5 else Vector3.RIGHT).normalized()
			rest.transform = Transform3D(Basis(side * k, on.cross(side) * k, on * from.distance_to(to) / 2.26), (from + to) * 0.5)
			rest.position -= rest.basis.y * 0.124
		EmptyBeds._tube(parent, to - on * 0.035, to + on * 0.22, r * 1.65, steel)


static func _coated(n: Node3D, mat: Material) -> void:
	if mat != null:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat


# ================================================================ painted metal, doors and signs

const SKIN := "res://assets/ship/"
const FITTINGS := "res://assets/env/ship_doors.glb"

static var _metals := {}      # colour, metal, roughness -> material
static var _boxes := {}       # size -> chamfered box
static var _fittings := {}    # name -> Mesh


## Scuffed, painted metal in any colour. Every plain-coloured box aboard wears
## it: the scratches and stains are laid on from three sides, so nothing needs
## its own unwrapping. Meshes carry their worn edges in the vertex colour (flats
## 0.8, edges 1.0).
## `coat`: "paint" is that; "satin" a smooth plate with a few hair scratches,
## for what you pass a hand's breadth from (the scuffs' patches look like marble
## there); "steel" is bare and brushed, up a wall and along a counter
## (tools/ship_metals.py).
static func metal(col: Color, metallic := 0.3, rough := 0.6, coat := "paint") -> StandardMaterial3D:
	var key := "%s/%.2f/%.2f/%s" % [col.to_html(), metallic, rough, coat]
	if _metals.has(key):
		return _metals[key]
	var m := StandardMaterial3D.new()
	# (the paint and the flats' vertex colour darken it by about a third)
	m.albedo_color = Color(col.r * 1.5, col.g * 1.5, col.b * 1.5)
	m.vertex_color_use_as_albedo = true
	m.metallic = minf(metallic, 0.35 if coat != "steel" else 0.6)
	m.roughness = clampf(rough * 1.5, 0.3, 1.0)
	m.albedo_texture = load(SKIN + coat + "_albedo.jpg")
	m.roughness_texture = load(SKIN + coat + "_rough.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(SKIN + coat + "_normal.jpg")
	m.normal_scale = 0.7
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.8
	_metals[key] = m
	return m


## The same paint over a plain-coloured material; anything lit from within,
## see-through or already textured stays as it is.
static func dressed(mat: Material) -> Material:
	var s := mat as StandardMaterial3D
	if s == null or s.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or s.albedo_texture != null \
			or s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or s.emission_enabled or s.uv1_triplanar:
		return mat
	return metal(s.albedo_color, s.metallic, s.roughness)


## A box with its edges cut, the cut a shade brighter where the paint has worn.
## Thin strips stay plain boxes.
static func box(size: Vector3) -> Mesh:
	var key := "%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if _boxes.has(key):
		return _boxes[key]
	var least := minf(size.x, minf(size.y, size.z))
	if least < 0.045:
		var b := BoxMesh.new()
		b.size = size
		_boxes[key] = b
		return b
	var c := clampf(least * 0.1, 0.004, 0.018)
	var h := size / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat := Color(0.8, 0.8, 0.8)
	var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	# The corner of the flat on side `a` (its sign sa) at signs s.
	var at := func(a: int, s: Vector3) -> Vector3:
		var p := Vector3((h.x - c) * s.x, (h.y - c) * s.y, (h.z - c) * s.z)
		p[a] = h[a] * s[a]
		return p
	var quad := func(p: Array, n: Array, col: Color) -> void:
		var up: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
		var order := [0, 2, 1, 0, 3, 2] if up.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2, 0, 2, 3]
		for i in order:
			st.set_color(col)
			st.set_normal(n[i])
			st.add_vertex(p[i])
	for a in 3:
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for sa in [-1.0, 1.0]:
			var p := []
			for e in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var s := Vector3.ZERO
				s[a] = sa
				s[u] = e[0]
				s[v] = e[1]
				p.append(at.call(a, s))
			var n: Vector3 = axes[a] * sa
			quad.call(p, [n, n, n, n], flat)
	# The twelve cut edges, between the flats on sides u and v along a.
	for a in 3:
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for su in [-1.0, 1.0]:
			for sv in [-1.0, 1.0]:
				var s0 := Vector3.ZERO
				s0[a] = -1.0
				s0[u] = su
				s0[v] = sv
				var s1 := s0
				s1[a] = 1.0
				var nu: Vector3 = axes[u] * su
				var nv: Vector3 = axes[v] * sv
				quad.call([at.call(u, s0), at.call(u, s1), at.call(v, s1), at.call(v, s0)], [nu, nu, nv, nv], Color.WHITE)
	# The eight corners.
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				var p := [at.call(0, s), at.call(1, s), at.call(2, s)]
				var n := [Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(0, 0, sz)]
				var order := [0, 2, 1] if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(s) > 0.0 else [0, 1, 2]
				for i in order:
					st.set_color(Color.WHITE)
					st.set_normal(n[i])
					st.add_vertex(p[i])
	st.index()
	var mesh := st.commit()
	_boxes[key] = mesh
	return mesh


## One of our own fittings (tools/ship_doors.py, assets/env/ship_doors.glb): a
## door leaf, a doorway's casing, a sign board... `paint` is its plates'
## colour, `glow` its lights'.
static func fitting(name: String, paint: Color, glow: Color, energy := 1.0) -> MeshInstance3D:
	if _fittings.is_empty() and ResourceLoader.exists(FITTINGS):
		var scene: Node = (load(FITTINGS) as PackedScene).instantiate()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			_fittings[String(mi.name)] = (mi as MeshInstance3D).mesh
		scene.free()
	var m := MeshInstance3D.new()
	m.name = name
	m.mesh = _fittings.get(name)
	if m.mesh == null:
		return m
	# (you pass a doorway's casing with your nose to it: no scuffs that size)
	var coat := "satin" if name.begins_with("Frame") else "paint"
	for s in m.mesh.get_surface_count():
		var kind := String(m.mesh.surface_get_material(s).resource_name)
		var mat: Material
		match kind:
			"paint":
				mat = metal(paint, 0.25, 0.6, coat)
			"trim":
				mat = metal(Color("4a5564").lerp(paint, 0.25), 0.35, 0.5, coat)
			"dark":
				mat = metal(Color("1d232b"), 0.35, 0.45)
			"accent":
				mat = metal(Color("c4811f"), 0.1, 0.6)
			"screen":
				mat = metal(Color("0b1016"), 0.1, 0.25)
			_:
				mat = _light(glow, energy)
		m.set_surface_override_material(s, mat)
	return m


static var _lights := {}
static func _light(col: Color, energy: float) -> Material:
	var key := "%s/%.2f" % [col.to_html(), energy]
	if not _lights.has(key):
		_lights[key] = RoomDressing._emit(col, energy)
	return _lights[key]


## A doorway with its two leaves. `front` and `back` are the rooms either side
## (the same axes; front is toward -z), `at` the middle of the doorway on the
## floor in the middle of the wall, `yaw` turns the lot. The leaves hang in
## `front`, lit from both sides (`layers`), and are never hidden with a room.
## Returns them as [node, shut x, open x].
static func door(front: Node3D, back: Node3D, kind: String, at: Vector3, w: float, paint: Color, back_paint: Color, glow: Color, layers: int) -> Array:
	casing(front, back, kind, at, 0.0, paint, back_paint, glow)
	return leaves(front, kind, at, w, paint, glow, layers)


static func leaves(parent: Node3D, kind: String, at: Vector3, w: float, paint: Color, glow: Color, layers: int) -> Array:
	var out := []
	for s in [-1.0, 1.0]:
		var node := Node3D.new()
		node.name = "Leaf"
		node.position = at
		parent.add_child(node)
		# (seen from the front, the leaf at +x is the model's own right half)
		var m := fitting("Leaf%s%s" % [kind, "R" if s > 0.0 else "L"], paint, glow, 0.9)
		m.layers = layers
		node.add_child(m)
		out.append([node, at.x, at.x + s * (w / 2.0 - 0.03)])
	return out


## The casing of a doorway, one half in each room so each is lit by its own.
static func casing(front: Node3D, back: Node3D, kind: String, at: Vector3, yaw: float, paint: Color, back_paint: Color, glow: Color) -> void:
	for e in [[front, 0.0, paint], [back, PI, back_paint]]:
		if e[0] == null:
			continue
		var f := fitting("Frame" + kind, e[2], glow)
		(e[0] as Node3D).add_child(f)
		f.position = at
		f.rotation.y = yaw + float(e[1])


## A lit name board on a wall that faces -z before `yaw`.
static func board(parent: Node3D, kind: String, text: String, at: Vector3, yaw: float, col: Color, scale := 1.0, shift := 0.0) -> Node3D:
	var b := fitting(kind, Color("5b6878"), col, 0.9)
	parent.add_child(b)
	b.position = at
	b.rotation.y = yaw
	b.scale = Vector3.ONE * scale
	for side in ([0.0, PI] if kind == "Blade" else [0.0]):
		var l := Label3D.new()
		l.text = text
		l.font_size = 72
		l.pixel_size = 0.0019
		l.outline_size = 0
		l.modulate = col.lerp(Color.WHITE, 0.45)
		l.position = Vector3(shift, 0.012, -0.050).rotated(Vector3.UP, side)
		l.rotation.y = PI + side
		b.add_child(l)
	return b


## The control beside a door: housing, keys and a live little screen.
static func control(parent: Node3D, at: Vector3, yaw: float, paint: Color, glow: Color, mode := 0, seed := 1.0) -> Node3D:
	var c := fitting("Control", paint, glow)
	parent.add_child(c)
	c.position = at
	c.rotation.y = yaw
	if mode >= 0:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.16, 0.125)
		q.mesh = qm
		q.position = Vector3(0, 0.0825, -0.0725)
		q.rotation.y = PI
		q.material_override = RoomScreens.screen_material(mode, glow, seed, 1.28)
		c.add_child(q)
	return c
