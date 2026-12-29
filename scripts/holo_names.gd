class_name HoloNames
extends Node3D
## The worlds' names on the galaxy map (HoloMap). Close to they're as big as they
## are; from further off they grow, so that they can always be read, and then there
## isn't room for all of them: each looks for a free side of its world, the
## important ones first, and whoever finds none waits till you come closer.
## On foot, across the room, only names big enough to read are there at all.

const HIGH := 0.0245           # metres a name is high, close to
const LEAST := 0.0185          # and at least this much of the screen's height, at the table
const FONT := 32
const GAP := 0.004             # metres between a world and its name
const EVERY := 0.07            # seconds between two looks for who has room
const FADES := 5.0             # per second
const SIDES := [Vector2(0, -1), Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]

var at_table := false          # you stand over the map (not on foot)
var _names := {}               # id -> {label, siege, core, at, r, wide, rank, side, shows, a, station}
var _was := []                 # the view they were last placed for
var _in := 0.0
var _moving := false           # some of them are on their way in or out


func add(id: String, text: String, at: Vector3, radius: float, station: bool, core := "", cis := false) -> void:
	var col := Color(0.5, 0.85, 1.0, 0.8) if station else Color(0.92, 0.97, 1.0, 0.97)
	var n := {"at": at, "r": radius, "rank": -1.0 if station else 0.0, "side": 0, "shows": false, "a": 0.0, "col": col, "station": station, "core": null}
	n.label = _label(text, FONT if not station else FONT - 6, col)
	n.wide = _wide(n.label)
	n.siege = _label("", FONT, UITheme.GOLD)
	if core != "":
		n.core = _label(core, FONT - 10, Color(0.55, 0.78, 1.0, 0.9) if cis else Color(1.0, 0.55, 0.5, 0.9))
		n.rank = 3.0
	_names[id] = n


## What stands over a world while somebody fights for it.
func siege(id: String) -> Label3D:
	return _names[id].siege


func _label(text: String, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = UITheme.font(500)
	l.text = text
	l.font_size = size
	l.pixel_size = HIGH / FONT
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col
	l.outline_size = 6
	l.outline_modulate = Color(0.0, 0.03, 0.08, 0.85)
	l.render_priority = 13
	l.outline_render_priority = 12
	l.visible = text == ""        # (the names wait till they have their place)
	add_child(l)
	return l


static func _wide(l: Label3D) -> float:
	return l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size


## How much bigger than life something written at `at` (map space) has to be.
func grows(at: Vector3) -> float:
	var cam := get_viewport().get_camera_3d()
	if not at_table or cam == null:
		return 1.0
	return maxf(1.0, LEAST * _seen_high(cam, global_transform * at) / HIGH)


## How many metres the screen is high, as far away as that.
static func _seen_high(cam: Camera3D, at: Vector3) -> float:
	var deep := maxf(0.05, (at - cam.global_position).dot(-cam.global_basis.z))
	return 2.0 * deep * tan(deg_to_rad(cam.fov) * 0.5)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	_in -= delta
	var view := [cam.global_transform, cam.fov, at_table]
	if view != _was or _in <= 0.0:
		_was = view
		_place(cam)
	if _in <= 0.0:
		_in = EVERY if at_table else EVERY * 3.0
		_find_room(cam)
	if _moving:
		_fade(delta)


## Each beside its world, turned to you, as big as it needs to be.
func _place(cam: Camera3D) -> void:
	var b := (global_basis.inverse() * cam.global_basis).orthonormalized()
	for id: String in _names:
		var n: Dictionary = _names[id]
		n.k = grows(n.at)
		var l: Label3D = n.label
		if l.visible:
			var way: Vector2 = SIDES[n.side]
			var off := Vector2(way.x * (n.wide * n.k * 0.5 + n.r + GAP * 1.5), way.y * (n.r + GAP + HIGH * 0.46 * n.k))
			l.position = n.at + b.x * off.x + b.y * off.y
			l.scale = Vector3.ONE * n.k
			if n.core != null and n.core.visible:
				n.core.position = l.position - b.y * HIGH * 0.95 * n.k
				n.core.scale = l.scale
		if n.siege.text != "":
			n.siege.position = n.at + b.y * (n.r + GAP + HIGH * 0.5 * n.k)
			n.siege.scale = Vector3.ONE * n.k


func _find_room(cam: Camera3D) -> void:
	var map := get_parent() as HoloMap
	var high := get_viewport().get_visible_rect().size.y
	var taken: Array[Rect2] = []
	var list := []
	for id: String in _names:
		var n: Dictionary = _names[id]
		var at := global_transform * (n.at as Vector3)
		if cam.is_position_behind(at):
			n.shows = false
			continue
		n.px = high / _seen_high(cam, at)            # pixels to the metre there
		n.on = cam.unproject_position(at)
		var dot: Vector2 = Vector2.ONE * (n.r * n.px + 1.0)
		taken.append(Rect2(n.on - dot, dot * 2.0))
		if n.siege.text != "":
			var s: Vector2 = Vector2(_wide(n.siege), HIGH) * n.k * n.px
			taken.append(Rect2(n.on - Vector2(s.x * 0.5, (n.r + GAP) * n.px + s.y), s))
		list.append([(100.0 if id == map.selected_planet else 0.0) + (20.0 if n.siege.text != "" else 0.0) + (10.0 if id == Game.HOME else 0.0) \
			+ float(n.rank) + float(Game.planets.get(id, {}).get("income", 0)) * 0.01 + (0.4 if n.shows else 0.0), id])
	list.sort_custom(func(a, b): return a[0] > b[0])
	for e in list:
		var n: Dictionary = _names[e[1]]
		var size: Vector2 = Vector2(n.wide, HIGH * 0.86) * n.k * n.px
		var shows := false
		if at_table or n.k * HIGH * n.px > LEAST * high * 0.62:
			for i in SIDES.size():
				var side: int = (n.side + i) % SIDES.size()
				if side == 1 and n.siege.text != "":
					continue
				var way: Vector2 = SIDES[side]
				var mid: Vector2 = n.on + Vector2(way.x * (size.x * 0.5 + (n.r + GAP * 1.5) * n.px), -way.y * (size.y * 0.54 + (n.r + GAP) * n.px))
				var r := Rect2(mid - size * 0.5, size)
				if taken.all(func(o: Rect2): return not o.intersects(r)):
					taken.append(r.grow_individual(size.y * 0.35, 0, size.y * 0.35, 0))      # (as far as two words are apart)
					n.side = side
					shows = true
					break
		if shows != n.shows:
			n.shows = shows
			_moving = true
		if n.core != null:
			n.core.visible = shows and n.side == 0 and n.k < 1.3


func _fade(delta: float) -> void:
	_moving = false
	for id: String in _names:
		var n: Dictionary = _names[id]
		var to := 1.0 if n.shows else 0.0
		if n.a == to:
			continue
		n.a = move_toward(n.a, to, delta * FADES)
		_moving = true
		var l: Label3D = n.label
		if n.a > 0.0 and not l.visible:
			l.visible = true
			_was = []      # (it has yet to be put beside its world)
		elif n.a <= 0.0:
			l.visible = false
		l.modulate.a = n.col.a * n.a
		l.outline_modulate.a = 0.85 * n.a
