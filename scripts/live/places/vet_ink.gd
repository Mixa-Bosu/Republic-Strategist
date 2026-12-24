extends VetPlace
## Scene 22: the command room of the Mixoo-1 that evening. The table is off,
## the lights are down, and Minks has his book open on it under one lamp:
## seven names in pencil on the left, a clean page on the right, and this time
## he has a pen.
##
## Metres, y up. The book lies on the rim of the table at +z, and whoever
## writes stands there and leans over it. You stand at the table's edge to his
## left. (The room is turned a little under all that, so that behind him there
## is something to look at.)
##
## Cues:
##   write NAME|NUMBER|LINE    whoever has the pen writes it, letter by letter: two lines, in ink
##   pen                       Minks gives it to the one who came back, and makes room for him

const TURNED := -45.0                     # the room, under this scene
const DECK := RoomDressing.DAIS_H
const TOP := 0.8945                       # the flat ring of the table
const BOOK_AT := Vector3(0.0, TOP + 0.0105, 0.655)
const BOOK_TIPS := 5.0                    # degrees: its near edge lies up on the rim
const BIG := 1.18                         # his book is a big one
const LEAF := Vector2(0.146, 0.202) * BIG # one page
const PAPER := Vector2(870, 1200)         # ... in the units it is drawn in
const INK := Color("16193a")
const GRAPHITE := Color(0.15, 0.15, 0.18, 0.86)

const NAMES := [["Capt. Uro", "gets everybody else out first"], ["Lt. Looker", "sees it before you do"], ["Cpl. Starrs", "a terrible hand at cards"], ["Cpl. Finch", "I spy"],
	["Pte. Marker", "never put the bag down"], ["Pte. Plasma", "does exactly what he's told, loudly"], ["Pte. Crowe", "sleeps anywhere. Not in his boots"]]

## How each of them writes: how far it leans, how big, how unsteady, how wide, letters a second.
const HANDS := {"minks": {"lean": 0.24, "big": 1.0, "wild": 0.035, "wide": 0.92, "pace": 5.0}, "mate": {"lean": -0.03, "big": 1.12, "wild": 0.085, "wide": 1.06, "pace": 3.4}}

signal ticked(delta: float)

var crew := {}                            # id -> VetFieldsMan
var writer := "minks"                     # who has the pen
var row := 0                              # how many are in ink already
var _room: Node3D
var _book: Node3D
var _left: Leaf
var _right: Leaf
var _pen: Node3D
var _scratch: AudioStreamPlayer3D
var _nib := Vector3.ZERO                  # where the point of the pen is to be
var _nib_hand := Vector3.ZERO             # the same as his hand has it: it doesn't follow every loop
var _tip_off := Vector3(-0.07, -0.05, -0.06)   # from his palm to the point of the pen, as he holds it
var _at_it := {"minks": 1.0, "mate": 0.0} # how far each is bent over the page
var _with := {"minks": 1.0, "mate": 0.0}  # in whose hand the pen is
var _grip_w := {"minks": 1.0, "mate": 0.0}
var _on_paper := 0.0                      # how strictly the pen keeps to the line
var _busy := false
var _lamp: SpotLight3D
var _taken := {}
var _t := 0.0
var seen := Callable()                   # a test looks at a man here, once he is posed: seen.call(id)


func build(_args: Array) -> void:
	var t0 := Time.get_ticks_msec()
	for f in [_put_room, _put_book, _light_, _marks, _people]:
		f.call()
		if OS.get_environment("TIMES") != "":
			print("  ", f.get_method(), " ", Time.get_ticks_msec() - t0)
			t0 = Time.get_ticks_msec()
	_cams()
	floor_at = floor_y
	sound = "room_war"
	sound_db = -13.0
	rim = 0.42


# ================================================================ the room, the table, the lamp

func _put_room() -> void:
	_room = Node3D.new()
	_room.name = "WarRoom"
	add_child(_room)
	_room.rotation_degrees.y = TURNED
	var info := {"blinkers": [], "spinners": [], "walls": [], "boxes": [], "circles": []}
	var step := TAU / RoomDressing.SIDES
	var side := 2.0 * RoomDressing.RADIUS * tan(step / 2.0)
	RoomDressing._floor(_room)
	RoomDressing._dais(_room)
	for i in RoomDressing.SIDES:
		var pivot := Node3D.new()
		pivot.rotation.y = i * step + PI
		_room.add_child(pivot)
		match String(RoomDressing.LAYOUT[i]):
			"window":
				RoomDressing._viewport_wall(pivot, side, RoomDressing.RADIUS, info)
			"door":
				RoomDressing._door_wall(pivot, side, RoomDressing.RADIUS, info)
			_:
				RoomDressing._wall(pivot, side, RoomDressing.RADIUS, i, RoomDressing.LAYOUT[i], info)
		# (the doors to the bunks and the mess are shut)
		for d in [[RoomDressing.SIDE_WALL, RoomDressing.SIDE_AT, RoomDressing.SIDE_W, RoomDressing.SIDE_H], [RoomDressing.MESS_WALL, RoomDressing.MESS_AT, RoomDressing.MESS_W, RoomDressing.MESS_H]]:
			if d[0] == i:
				RoomDressing._box(pivot, Vector3(d[2], d[3], 0.08), Vector3(d[1], float(d[3]) / 2.0, RoomDressing.RADIUS + 0.1), Models.mat(RoomDressing.TRIM, 0.5, 0.5))
				RoomDressing._box(pivot, Vector3(0.03, d[3], 0.03), Vector3(d[1], float(d[3]) / 2.0, RoomDressing.RADIUS + 0.05), Models.mat(RoomDressing.DARK, 0.5, 0.6))
	for i in RoomDressing.SIDES:
		var a := i * step + step / 2.0
		var r := RoomDressing.RADIUS / cos(step / 2.0) - 0.3
		var at := Vector3(-sin(a) * r, 0, -cos(a) * r)
		ShipKit.put(_room, "Column_Hollow", at, a, Vector3(0.68, RoomDressing.HEIGHT / 5.0, 0.68), "war")
	RoomDressing._ceiling(_room, RoomDressing.RADIUS)
	(info.window_space as Node3D).visible = false
	(info.window_planet as Node3D).visible = false
	# Night: what is left of her own lamps.
	for l: Light3D in _room.find_children("*", "Light3D", true, false):
		if l == info.get("window_glow"):
			continue
		l.visible = false
	for pivot in _room.get_children():
		VetKit.weld(pivot, [info.window_dome])
	var table: Node3D = Models.load_model(["res://assets/models/holotable.glb"])
	_room.add_child(table)
	for m: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
		var was := m.get_active_material(0) as BaseMaterial3D
		if was != null and was.resource_name in ["Glow", "M_Screens"]:
			var off := was.duplicate() as BaseMaterial3D
			off.emission_enabled = false
			off.albedo_color = Color("1a222e")
			off.roughness = 0.35
			m.set_surface_override_material(0, off)


func _light_() -> void:
	light = Node3D.new()
	add_child(light)
	env.ambient_light_color = Color("2c3b55")
	env.ambient_light_energy = 1.15
	# One lamp on the table, over the book, from the left: his hand is never in its way.
	var at := Vector3(-0.47, TOP, 0.42)
	var to := BOOK_AT + Vector3(0.05, 0.02, 0.02)
	var yaw := rad_to_deg(atan2(to.x - at.x, to.z - at.z))
	VetProps.put(self, "lamp_desk", at, yaw)
	var bulb := at + Basis(Vector3.UP, deg_to_rad(yaw)) * VetProps.bulb_of("lamp_desk")
	_lamp = ShipKit.spot(light, bulb, to, Color("ffdca8"), 1.15, 62, 4.2, true)
	_lamp.spot_attenuation = 0.8
	ShipKit.lamp(light, bulb + Vector3(0.04, 0.05, 0.08), Color("ffcf94"), 0.42, 2.6, false)
	# What the ship leaves on at night, and the stars at the window.
	for e in [[Vector3(0.0, 4.4, -0.4), Color("7f9fd4"), 1.9, 8.5], [Vector3(3.2, 2.6, -4.6), Color("5fa0e0"), 1.1, 6.0], [Vector3(-3.6, 2.6, -4.2), Color("6f8fc8"), 0.9, 6.0], [Vector3(4.6, 2.6, 2.6), Color("ffb070"), 0.6, 5.0], [Vector3(-4.2, 2.6, 3.4), Color("6f93cc"), 0.6, 5.0]]:
		ShipKit.lamp(light, e[0], e[1], e[2], e[3], false)


func floor_y(p: Vector2) -> float:
	return DECK if p.length() < RoomDressing.DAIS_R else 0.0


# ================================================================ the book

## How high a page lies: it comes up out of the fold in a round, and falls a
## little to its edge. u: 0 at the fold, 1 at the edge.
static func _lies(u: float) -> float:
	return (0.006 + 0.013 * (1.0 - exp(-u * 8.0)) * (1.0 - 0.22 * u * u)) * BIG


func _put_book() -> void:
	_book = Node3D.new()
	_book.name = "Book"
	add_child(_book)
	_book.position = BOOK_AT
	_book.rotation_degrees = Vector3(BOOK_TIPS, 4.0, 0)
	var cover := VetKit.worn(Color("5a2f22"), 0.4, 0.8, 0.8, 0.0, 0.0)
	var block := StandardMaterial3D.new()
	block.albedo_color = Color("c9bd9f")
	block.roughness = 1.0
	for s in [-1.0, 1.0]:
		VetKit.box(_book, Vector3(LEAF.x + 0.009, 0.005, LEAF.y + 0.014), Vector3(s * (LEAF.x + 0.009) * 0.5, 0.0026, 0), cover)
		_pages(s, block)
	_left = _leaf(-1.0)
	_right = _leaf(1.0)
	_left.pencil = true
	var y := 190.0
	for i in NAMES.size():
		var tilt: float = [-0.4, 0.3, -0.2, 0.5, -0.3, 0.2, -0.5][i]
		for l in [[NAMES[i][0], 112.0, y, 50.0], [NAMES[i][1], 150.0, y + 60.0, 29.0]]:
			for st: PackedVector2Array in _strokes(l[0], "minks", Vector2(l[1], l[2]), l[3], tilt):
				_left.done.append([st, GRAPHITE, 5.8 if l[3] > 40.0 else 4.6])
		y += 150.0
	_left.changed()
	# The pen: dark, a brass point. Its own y runs from the point to the end.
	_pen = Node3D.new()
	_pen.name = "Pen"
	add_child(_pen)
	var body := VetKit.worn(Color("20242c"), 0.2, 0.3, 0.3, 0.5, 0.0)
	var brass := VetKit.worn(Color("b98f3a"), 0.2, 0.4, 0.3, 0.8, 0.0)
	VetKit.lathe(_pen, [[0.0002, 0.0], [0.0016, 0.007], [0.0022, 0.013]], brass, Vector3.ZERO, 12)
	VetKit.lathe(_pen, [[0.0024, 0.013], [0.0042, 0.024], [0.0046, 0.060], [0.0047, 0.132], [0.0034, 0.138], [0.0, 0.139]], body, Vector3.ZERO, 14)
	VetKit.lathe(_pen, [[0.0050, 0.084], [0.0051, 0.087], [0.0050, 0.090]], brass, Vector3.ZERO, 14)
	_scratch = AudioStreamPlayer3D.new()
	_scratch.unit_size = 1.6
	_scratch.max_distance = 9.0
	_book.add_child(_scratch)


## What's under a page: the rest of the book on that side, its edges showing.
func _pages(s: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := LEAF.x
	var h := LEAF.y * 0.5
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		for v in ([a, b, c, a, c, d] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b, a, d, c]):
			st.set_normal(n)
			st.add_vertex(v)
	var n := 12
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var y0 := _lies(u0) - 0.0004
		var y1 := _lies(u1) - 0.0004
		for z in [-1.0, 1.0]:
			quad.call(Vector3(s * u0 * w, 0.005, z * h), Vector3(s * u1 * w, 0.005, z * h), Vector3(s * u1 * w, y1, z * h), Vector3(s * u0 * w, y0, z * h), Vector3(0, 0, z))
	# (the leaves lie a hair apart: a stair of them)
	for k in 5:
		var a := lerpf(0.005, _lies(1.0) - 0.0004, k / 5.0)
		var b := lerpf(0.005, _lies(1.0) - 0.0004, (k + 1) / 5.0)
		var x := s * (w + 0.0008 * (2.0 - absf(k - 2.0)) * 0.5)
		quad.call(Vector3(x, a, -h), Vector3(x, a, h), Vector3(x, b, h), Vector3(x, b, -h), Vector3(s, 0, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	_book.add_child(mi)


## The page you see, and what is drawn on it.
func _leaf(s: float) -> Leaf:
	var leaf := Leaf.new()
	leaf.left = s < 0.0
	leaf.vp = SubViewport.new()
	leaf.vp.size = Vector2i(812, 1120)
	leaf.vp.disable_3d = true
	leaf.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	leaf.size = Vector2(leaf.vp.size)
	leaf.vp.add_child(leaf)
	add_child(leaf.vp)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	for i in n + 1:
		var u := float(i) / n
		var e := 0.01
		var slope := (_lies(minf(u + e, 1.0)) - _lies(maxf(u - e, 0.0))) / ((minf(u + e, 1.0) - maxf(u - e, 0.0)) * LEAF.x)
		for z in 2:
			st.set_uv(Vector2(1.0 - u if s < 0.0 else u, z))
			st.set_normal(Vector3(-s * slope, 1, 0).normalized())
			st.add_vertex(Vector3(s * u * LEAF.x, _lies(u), (z - 0.5) * LEAF.y))
	for i in n:
		var a := i * 2
		for v in ([a, a + 2, a + 1, a + 1, a + 2, a + 3] if s > 0.0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2]):
			st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaf.mat = StandardMaterial3D.new()
	leaf.mat.roughness = 0.95
	leaf.mat.metallic_specular = 0.2
	leaf.mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.mat.albedo_texture = leaf.vp.get_texture()
	leaf.mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = leaf.mat
	_book.add_child(mi)
	return leaf


## Where a spot on the right-hand page is, in the place.
func _spot(p: Vector2, up := 0.0) -> Vector3:
	var u := clampf(p.x / PAPER.x, 0.0, 1.0)
	return _book.transform * Vector3(u * LEAF.x, _lies(u) + up, (p.y / PAPER.y - 0.5) * LEAF.y)


## A line in somebody's hand: strokes in the page's units, a capital `tall`.
func _strokes(text: String, who: String, at: Vector2, tall: float, tilt := 0.0) -> Array:
	var h: Dictionary = HANDS[who]
	var out := []
	var rot := deg_to_rad(tilt)
	for line: PackedVector2Array in BookPages.hand(text, h.wild).strokes:
		var pts := PackedVector2Array()
		for p in line:
			pts.append(at + Vector2((p.x - p.y * float(h.lean)) * float(h.wide), p.y).rotated(rot) * tall)
		out.append(pts)
	return out


## A page of it, drawn.
class Leaf:
	extends Control
	var left := false
	var pencil := false
	var done: Array = []          ## [points, colour, width]: what is written
	var now: Array = []           ## the stroke that is being written, as far as it is
	var vp: SubViewport
	var mat: StandardMaterial3D
	var _grain: Texture2D = load(VetKit.GRIME)
	var _still := false

	## Draw it again.
	func changed() -> void:
		_still = false
		mat.albedo_texture = vp.get_texture()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()

	## Nothing more is written for now: a copy that stays sharp from far away too.
	func rest() -> void:
		if _still or not is_inside_tree():
			return
		_still = true
		await RenderingServer.frame_post_draw
		if not _still or not is_inside_tree():
			return
		var im := vp.get_texture().get_image()
		if im == null or im.is_empty():
			return
		im.generate_mipmaps()
		mat.albedo_texture = ImageTexture.create_from_image(im)

	func _draw() -> void:
		var k := size.x / 870.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
		var all := Rect2(0, 0, 870, 1200)
		draw_rect(all, Color("e6dcc4"))
		draw_texture_rect_region(_grain, all, Rect2(120 if left else 380, 60, 520, 717), Color(0.84, 0.76, 0.60, 0.20))
		for i in 14:
			draw_line(Vector2(0, 116 + i * 75), Vector2(870, 116 + i * 75), Color(0.52, 0.60, 0.66, 0.42), 2.0)
		var m := 88.0 if left else 70.0
		draw_line(Vector2(m, 0), Vector2(m, 1200), Color(0.69, 0.35, 0.29, 0.38), 2.0)
		for d in done:
			_line(d)
		if not now.is_empty():
			_line(now)
		# The fold, and where thumbs have been.
		var a := 870.0 if left else 0.0
		for e in [[210.0, Color(0.20, 0.13, 0.07, 0.42)], [70.0, Color(0.10, 0.07, 0.04, 0.45)]]:
			var b := absf(a - float(e[0]))
			var c: Color = e[1]
			draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1200), Vector2(a, 1200)], [c, Color(c, 0), Color(c, 0), c])
		var o := 870.0 - a
		var w := absf(o - 90.0)
		var brown := Color(0.42, 0.30, 0.14, 0.22)
		draw_polygon([Vector2(o, 0), Vector2(w, 0), Vector2(w, 1200), Vector2(o, 1200)], [brown, Color(brown, 0), Color(brown, 0), brown])
		draw_polygon([Vector2(0, 1200), Vector2(870, 1200), Vector2(870, 1110), Vector2(0, 1110)], [brown, brown, Color(brown, 0), Color(brown, 0)])

	func _line(d: Array) -> void:
		var p: PackedVector2Array = d[0]
		if p.size() < 2:
			return
		draw_polyline(p, d[1], d[2], true)
		draw_circle(p[0], float(d[2]) * 0.48, d[1])
		if pencil:
			# (graphite: a second, thinner line that doesn't quite lie on the first)
			draw_set_transform(Vector2(0.9, -0.7) * size.x / 870.0, 0.0, Vector2.ONE * size.x / 870.0)
			draw_polyline(p, Color(d[1], 0.30), float(d[2]) * 0.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size.x / 870.0)


# ================================================================ where, and who

func _marks() -> void:
	start = "start"
	mark("start", Vector3(-1.22, DECK, 0.78), 96.0)
	mark("book", Vector3(0.25, DECK, 1.24), 186.0)       # whoever writes
	mark("mate", Vector3(1.13, DECK, 1.13), 236.0)
	mark("beside", Vector3(-0.52, DECK, 1.74), 158.0)    # where Minks goes to make room
	mark("vale", Vector3(0.62, DECK, -1.38), -20.0)
	mark("door", _room.transform * Vector3(0, 0, 6.4), 180.0 + TURNED)
	# To sit and look from: over the page, and from where you stand.
	marks["page"] = _seen_from(Vector3(-0.022, 1.24, 0.80), Vector3(-0.012, TOP, 0.655))
	marks["table"] = _seen_from(Vector3(-1.08, 1.64, 0.86), Vector3(0.30, 1.02, 0.52))
	circles.append([Vector2.ZERO, 1.12])
	for i in RoomDressing.SIDES:
		var out := _room.basis * RoomDressing.wall_out(i)
		walls.append([Vector2(out.x, out.z), RoomDressing.RADIUS - 1.6])


static func _seen_from(eye: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(to - eye, Vector3.UP, true), eye)


func _people() -> void:
	for id in ["minks", "vale"]:
		var r := TrooperRig.create(VetMen.TALL, Color.WHITE, Cast.look_of(id), false)
		r.anim_set = "hub"
		r.anim = "gest/idle_neutral"
		add_child(r)
		r.transform = marks["book" if id == "minks" else "vale"]
		men[id] = r
	var mate := person("mate", "mate", {"flour": 0.0})
	mate.anim = "gest/idle_neutral"
	for id in ["minks", "vale", "mate"]:
		var m := VetFieldsMan.new(men[id], floor_y)
		m.gait = {"minks": "plain", "vale": "plain", "mate": "easy"}[id]
		m.pace = {"minks": 0.95, "vale": 1.0, "mate": 0.85}[id]
		m.stand = {"minks": "gest/idle_neutral", "vale": "walk/folded", "mate": "gest/idle_neutral"}[id]
		m.step_db = -14.0
		m.careful = true
		crew[id] = m
		m.play(m.stand, 0.0)
	_nib = _spot(Vector2(300, 240), 0.045)
	_nib_hand = _nib
	_lean_in("minks", 0.02)


func _cams() -> void:
	var all := AABB(Vector3(-9, -1, -9), Vector3(18, 7, 18))
	camera("corner", Vector3(-3.15, 2.45, -1.55), Vector3(0.12, 1.02, 0.62), 38, all)
	camera("far", Vector3(2.9, 2.5, 3.5), Vector3(-0.05, 1.0, 0.1), 46, null)
	camera("page", Vector3(-0.022, 1.37, 0.865), Vector3(-0.012, TOP, 0.650), 42, null)
	camera("across", Vector3(0.02, 1.62, -1.12), Vector3(0.50, 1.12, 1.0), 44, null)


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	if delta <= 0.0:
		return
	_t += delta
	_hold_them(delta)
	_wait_well(delta)
	for m: VetFieldsMan in crew.values():
		m.tick(delta)
	ticked.emit(delta)
	_nib_hand = _nib_hand.lerp(_nib, 1.0 - exp(-17.0 * delta))
	if _t > 0.3 and not _busy:
		_left.rest()
		_right.rest()


## Whoever only stands there shifts his weight now and then, and looks from
## the book to whoever stands across it.
func _wait_well(delta: float) -> void:
	for id: String in crew:
		var m: VetFieldsMan = crew[id]
		_idle[id] = float(_idle.get(id, {"minks": 7.0, "vale": 3.5, "mate": 2.0}[id])) - delta
		if _idle[id] > 0.0:
			continue
		_idle[id] = rng.randf_range(5.0, 8.5)
		if m.busy() or float(_at_it.get(id, 0.0)) > 0.0 or (_busy and id == "mate") or m.rig.is_gesturing():
			continue
		m.rig.gesture("gest/weight_shift", 0.5, 0.9)
		if get_parent() == null or not get_parent().get_parent() is LiveStage:
			var at: Array = [_book.position, (men["vale" if id != "vale" else "mate"] as Node3D).position + Vector3(0, 1.6, 0), (marks.start as Transform3D).origin + Vector3(0, 1.6, 0)]
			m.look(at[rng.randi() % 3])


var _idle := {}


## The scene player leaves the three of them to this place: it only says where
## they look.
func _hold_them(delta: float) -> void:
	var stage := get_parent().get_parent() as LiveStage if get_parent() != null else null
	for id: String in crew:
		var w: VetFieldsMan = crew[id]
		if stage != null and stage.men.has(id):
			var lm: LiveMan = stage.men[id]
			if not _taken.has(id):
				_taken[id] = true
				lm.free = true
				if lm.body != null:
					w.body = lm.body
					w.body.bow = w._bow[0]
					w.body.upright = true
					w.body.loose = true
			if lm.free:
				lm._mind(delta)
				if not _eyes.has(id):
					w.look(lm.looks)
		if w.body != null and is_instance_valid(w.body):
			w.body.after = _posed.bind(id)


var _eyes := {}                           # id -> what this place has him look at

func _look(id: String, at: Variant) -> void:
	if at is Vector3:
		_eyes[id] = at
		(crew[id] as VetFieldsMan).look(at)
	else:
		_eyes.erase(id)
		(crew[id] as VetFieldsMan).look(Vector3.INF)


## He is posed for this frame: his fingers close on the pen, and the pen goes
## where his hand is.
func _posed(delta: float, id: String) -> void:
	_pose(delta, id)
	if seen.is_valid():
		seen.call(id)


func _pose(delta: float, id: String) -> void:
	var m: VetFieldsMan = crew[id]
	m._after(delta)
	var w := float(_with.get(id, 0.0))
	var g := float(_grip_w.get(id, 0.0))
	if g > 0.001:
		m.rig._grip("r", 0.62 * g, 0.42 * g, 0.55 * g)
	if w <= 0.0:
		return
	var at := _in_hand(m.rig)
	if id != writer:
		return
	if _given != Transform3D.IDENTITY and _passed < 1.0:
		at = _given.interpolate_with(at, TrooperRig.ease(_passed))
	var k := _on_paper
	if float(_at_it[id]) > 0.98:
		_tip_off = at.origin - m.rig.palm_point("r")
	if k > 0.0:
		# (the point is on the line, whatever his hand does: he moves it with his fingers)
		var web := at * Vector3(0, 0.10, 0)
		var tip := at.origin.lerp(_nib, k)
		at = _along(tip, web - tip)
	_pen.transform = at


var _given := Transform3D.IDENTITY
var _passed := 1.0


## How the pen lies in a hand that writes: past the tip of the first finger,
## over the web of his thumb.
func _in_hand(r: TrooperRig) -> Transform3D:
	var tip := r.finger_tip("r")
	var knuckle := r.skeleton().global_transform * r._bone_global(r._fingers["r_index"]).origin
	var wrist := r.bone_pos("r_hand")
	var palm := r.palm_point("r")
	var out := (palm - (knuckle + wrist) * 0.5)
	out = (out - (knuckle - wrist).normalized() * out.dot((knuckle - wrist).normalized())).normalized()
	var a := tip + out * 0.009
	var b := knuckle.lerp(wrist, 0.18) + out * 0.022
	var way := (b - a).normalized()
	return _along(a - way * 0.030, way)


static func _along(tip: Vector3, way: Vector3) -> Transform3D:
	var y := way.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), tip)


# ================================================================ hands

## Where a hand that writes goes: so that the pen in it is on the line.
func _writes(id: String) -> Array:
	var b := (men[id] as TrooperRig).global_basis.orthonormalized()
	return [_nib_hand - _tip_off, (b * Vector3(0.42, -0.40, 0.82)).normalized(), (b * Vector3(0.62, -0.72, -0.10)).normalized(), Vector3(-0.8, -0.35, -0.35), 0.6]


## The other hand holds the book open, low on the left-hand page.
func _holds(id: String) -> Array:
	var b := (men[id] as TrooperRig).global_basis.orthonormalized()
	var at := _book.transform * Vector3(-0.150 * BIG, _lies(1.0) + 0.006, 0.066 * BIG)
	return [at, (b * Vector3(-0.30, -0.10, 0.95)).normalized(), Vector3.DOWN, Vector3(0.8, -0.2, -0.35), 0.12]


func _lean_in(id: String, secs: float) -> void:
	var m: VetFieldsMan = crew[id]
	if secs < 0.1:                       # (he has been at it before you see him)
		m._bow = [37.0, 37.0, 1.0, 37.0, 1.0]
		m.body.bow = 37.0
	m.bow(37.0 if id == "minks" else 33.0, secs * 1.15)
	m.turn_bone("chest", Vector3(0, 13, 0), secs * 1.15)
	m.hand("l", _holds.bind(id), secs, Vector3(0, 0.05, 0))
	m.hand("r", _writes.bind(id), secs * 1.1, Vector3(0, 0.06, 0))
	_look(id, _book.transform * Vector3(0.09, 0, 0))


func _stand_up(id: String, secs: float) -> void:
	var m: VetFieldsMan = crew[id]
	m.bow(0.0, secs * 1.2)
	m.turn_bone("chest", Vector3.ZERO, secs * 1.2)
	m.let_go("l", secs)
	m.hand("r", _before_him.bind(id), secs, Vector3(0, 0.03, 0))
	_look(id, null)


## His left hand on the edge of the table, as he stands at it.
func _on_rim() -> Array:
	return [Vector3(0.10, TOP + 0.055, 0.905), Vector3(-0.30, -0.12, -0.94).normalized(), Vector3(0, -1, -0.12).normalized(), Vector3(0.8, -0.1, -0.5), 0.14]


## ... and out of the table's way while he turns beside it.
func _by_belt(id: String) -> Array:
	var r: TrooperRig = men[id]
	var b := r.global_basis.orthonormalized()
	return [r.global_position + b * Vector3(0.13, 1.04, 0.31), (b * Vector3(-0.62, 0.12, 0.76)).normalized(), (b * Vector3(-0.60, -0.45, -0.62)).normalized(), Vector3(0.45, -0.9, -0.3), 0.35]


## The pen in front of his chest.
func _before_him(id: String) -> Array:
	var r: TrooperRig = men[id]
	var b := r.global_basis.orthonormalized()
	return [r.global_position + b * Vector3(-0.10, 1.08, 0.30), (b * Vector3(0.62, 0.30, 0.72)).normalized(), (b * Vector3(0.55, -0.35, -0.75)).normalized(), Vector3(-0.8, -0.6, -0.2), 0.6]


# ================================================================ cues

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"write": _write(" ".join(PackedStringArray(args)))
		"pen": _give()
		_: return false
	return true


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


## fn.call(0 to 1) over so many seconds.
func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(clampf(t / secs, 0.0, 1.0))


func _write(what: String) -> void:
	while _busy:
		await ticked
	_busy = true
	var p := what.split("|")
	var called := p[0].strip_edges()
	var number := p[1].strip_edges() if p.size() > 1 else ""
	var words := p[2].strip_edges() if p.size() > 2 else ""
	if row == 0 and String(Game.flags.get("v_unnamed", "no")) == "yes":
		called += ", 77th"                # (he never had a name before)
	var who := writer
	var h: Dictionary = HANDS[who]
	var y := 200.0 + row * 262.0
	row += 1
	var strokes := _strokes(called, who, Vector2(104, y), 74.0 * float(h.big))
	var end := 104.0
	for s: PackedVector2Array in strokes:
		for q in s:
			end = maxf(end, q.x)
	if number != "" and number != called and not called.contains(number):
		var x := maxf(end + 60.0, 480.0)
		strokes.append_array(_strokes(number, who, Vector2(minf(x, 600.0), y - 4.0), 38.0 * float(h.big)))
	for l in _fits(words, who, 47.0 * float(h.big), 700.0):
		y += 84.0
		strokes.append_array(_strokes(l, who, Vector2(136, y), 47.0 * float(h.big)))
	# To the paper.
	if float(_at_it[who]) < 0.98:
		_lean_in(who, 1.1)
		_nib = _spot(strokes[0][0], 0.03)
		await _during(1.2, func(u: float) -> void: _at_it[who] = u)
	var speed := 0.0
	for s: PackedVector2Array in strokes:
		speed += CrewPaths.length(s)
	speed = maxf(speed / (float(called.length() + number.length() + words.length()) / float(h.pace)), 300.0) * 1.35
	var here := _nib
	var was_x: float = strokes[0][0].x
	var letters := 0
	for s: PackedVector2Array in strokes:
		# Over to where the next one begins ...
		var to: Vector2 = s[0]
		var gap := here.distance_to(_spot(to))
		var high := clampf(gap * 0.28, 0.0016, 0.012)
		var from := here
		var lift := clampf(gap / 0.30, 0.045, 0.55)
		if gap > 0.0012:
			if gap > 0.05:
				await _secs(0.12)
			await _during(lift, func(u: float) -> void:
				var e := u * u * (3.0 - 2.0 * u)
				_nib = from.lerp(_spot(to), e) + Vector3.UP * high * 4.0 * e * (1.0 - e)
				_on_paper = move_toward(_on_paper, 1.0, 0.12))
		if letters % 4 == 0:
			_scratches()
		letters += 1
		# ... and along it.
		var long := CrewPaths.length(s)
		var secs := maxf(long / speed, 0.045)
		await _during(secs, func(u: float) -> void:
			var e := lerpf(u, u * u * (3.0 - 2.0 * u), 0.55) * long
			var cut := _part_of(s, e)
			_nib = _spot(cut[-1])
			_right.now = [cut, INK, 6.6]
			_right.changed())
		_right.done.append([s, INK, 6.6])
		_right.now = []
		here = _nib
		was_x = s[-1].x
	_right.changed()
	# The pen comes up, and he looks at it.
	var off := here
	await _during(0.7, func(u: float) -> void:
		var e := TrooperRig.ease(u)
		_nib = off + (Vector3(0.012, 0.035, 0.012)) * e
		_on_paper = 1.0 - e)
	_busy = false
	done.emit("write")


## So much of a line, from its start.
static func _part_of(s: PackedVector2Array, long: float) -> PackedVector2Array:
	var out := PackedVector2Array([s[0]])
	for i in s.size() - 1:
		var d := s[i].distance_to(s[i + 1])
		if d >= long:
			out.append(s[i].lerp(s[i + 1], long / maxf(d, 0.001)))
			return out
		long -= d
		out.append(s[i + 1])
	return out


## Words on as many lines as they need.
func _fits(words: String, who: String, tall: float, wide: float) -> Array:
	var out := []
	var line := ""
	for w in words.split(" ", false):
		var more := (line + " " + w).strip_edges()
		if line != "" and float(BookPages.hand(more, HANDS[who].wild).wide) * float(HANDS[who].wide) * tall > wide:
			out.append(line)
			line = w
		else:
			line = more
	if line != "":
		out.append(line)
	return out


func _scratches() -> void:
	if Sfx.muted:
		return
	_scratch.stream = Sfx.stream("broom_sweep_%d" % (1 + randi() % 3))
	_scratch.volume_db = -27.0
	_scratch.pitch_scale = randf_range(2.3, 3.1)
	if _scratch.stream != null and _scratch.is_inside_tree():
		_scratch.play()


## Minks straightens up and holds it out; the other one takes it. Then he
## makes room, and the other one goes to the book.
func _give() -> void:
	while _busy:
		await ticked
	_busy = true
	var a: VetFieldsMan = crew.minks
	var b: VetFieldsMan = crew.mate
	_stand_up("minks", 1.0)
	a.hand("l", _on_rim, 1.0, Vector3(0, 0.04, 0.03))
	_during(0.8, func(u: float) -> void: _at_it.minks = 1.0 - u)
	await _secs(0.55)
	a.face_at(b.at())
	_look("minks", b.at() + Vector3(0, 1.55, 0))
	await _secs(0.35)
	b.face_at(a.at())
	_look("mate", a.at() + Vector3(0, 1.55, 0))
	while a.busy():
		await ticked
	var mid := (a.at() + b.at()) * 0.5
	var across := (b.at() - a.at()).normalized()
	var between := Vector3(mid.x, DECK + 1.13, mid.z)
	a.hand("r", func() -> Array: return [between - across * 0.10 + Vector3(0, 0.0, 0), (across + Vector3(0, 0.12, 0)).normalized(), (across.cross(Vector3.UP) * -0.8 + Vector3(0, 0.55, 0)).normalized(), Vector3(-0.6, -0.8, -0.2), 0.6], 0.95, Vector3(0, 0.02, 0))
	await _secs(0.6)
	b.hand("r", func() -> Array: return [between + across * 0.115 + Vector3(0, 0.035, 0), (-across + Vector3(0, -0.10, 0)).normalized(), (-across.cross(Vector3.UP) * -0.75 + Vector3(0, -0.65, 0)).normalized(), Vector3(-0.6, -0.8, -0.2), 0.6], 0.9, Vector3(0, 0.03, 0))
	await _during(0.5, func(_u: float) -> void: pass)
	await _during(0.45, func(u: float) -> void: _grip_w.mate = TrooperRig.ease(u))
	await _secs(0.15)
	Sfx.play_at("job_cloth", b.rig, -20.0)
	_given = _pen.transform
	_passed = 0.0
	writer = "mate"
	_with = {"minks": 0.0, "mate": 1.0}
	_during(0.45, func(u: float) -> void: _passed = u)
	await _during(0.3, func(u: float) -> void: _grip_w.minks = 1.0 - TrooperRig.ease(u))
	a.let_go("r", 0.9)
	a.hand("l", _by_belt.bind("minks"), 0.9, Vector3(-0.10, 0.10, -0.06))
	b.hand("r", _before_him.bind("mate"), 1.0, Vector3(0, 0.02, 0))
	await _secs(0.55)
	# Out of his way.
	_look("minks", null)
	var side: Transform3D = marks.beside
	a.go([side.origin], side.basis.get_euler().y)
	var book: Vector3 = marks.book.origin
	await _secs(0.8)
	while a.busy() and a.at().distance_to(book) < 0.80:
		await ticked
	_look("mate", _book.transform * Vector3(0.09, 0, 0))
	var at: Transform3D = marks.book
	b.go([at.origin], at.basis.get_euler().y)
	b.hand("l", _by_belt.bind("mate"), 0.9)
	a.let_go("l", 0.9)
	while b.doing == VetFieldsMan.WALK or b.doing == VetFieldsMan.TURN:
		await ticked
	b.hand("l", _on_rim, 0.9, Vector3(0, 0.10, 0.05))
	while b.busy() or a.busy():
		await ticked
	_nib = _spot(Vector2(110, 420), 0.03)
	_nib_hand = _nib
	_look("minks", _book.transform * Vector3(0.09, 0, 0))
	_lean_in("mate", 1.2)
	await _during(1.35, func(u: float) -> void: _at_it.mate = u)
	_busy = false
	done.emit("pen")
