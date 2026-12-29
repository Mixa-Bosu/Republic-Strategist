class_name HubTags
extends Control
## Glass tags floating over things in the ship: the holotable, a clone who wants
## you, a door. Each hangs above its spot on a thin line. The one you're looking
## at also shows its keys ([E] Talk).
## The command room works out what to show; this only draws it.

const FADE := 6.0            # how fast a tag comes and goes (per second)
const EDGE := 14.0           # never closer to the edge of the screen

var keep_off: Array[Rect2] = []   # what no tag may cover (what a clone is saying)
var cards: Array = []             # the glass round the edge of the screen (Rect2): the goal, the comlink, ...
var _tags := {}              # id -> _Tag


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## list: [{id, at: where it points (world), lift: px above it, title, sub,
## amber: the sub line needs you, keys: [["E", "Talk"], ...]}]
func show_tags(list: Array, cam: Camera3D, delta: float) -> void:
	var wanted := {}
	for t in list:
		if cam.is_position_behind(t.at):
			continue
		wanted[t.id] = true
		if not _tags.has(t.id):
			_tags[t.id] = _Tag.new()
			add_child(_tags[t.id])
		var tag: _Tag = _tags[t.id]
		tag.put(t)
		var p := cam.unproject_position(t.at)
		tag.point = p
		tag.reset_size()
		var top := p - Vector2(tag.size.x * 0.5, tag.size.y + float(t.get("lift", 46.0)))
		tag.position = top.clamp(Vector2(EDGE, EDGE), size - tag.size - Vector2(EDGE, EDGE))
	for id in _tags.keys():
		var tag: _Tag = _tags[id]
		var on: bool = wanted.has(id)
		tag.on = on
		tag.modulate.a = move_toward(tag.modulate.a, 1.0 if on else 0.0, delta * FADE)
		if not on and tag.modulate.a <= 0.0:
			tag.queue_free()
			_tags.erase(id)
	_keep_apart(delta)
	queue_redraw()


## Two tags on top of each other: the farther one (added later) moves up, or
## down where there's no room above.
func _keep_apart(delta: float) -> void:
	var done: Array = keep_off + cards
	for id in _tags:
		var tag: _Tag = _tags[id]
		var r := Rect2(tag.position, tag.size)
		for _i in 3:
			for o in done:
				if r.grow(4.0).intersects(o):
					var above: float = o.position.y - r.size.y - 8.0
					r.position.y = above if above >= EDGE else o.end.y + 8.0
		# (it slides there, no hop; one that has only just come starts there)
		var push := r.position.y - tag.position.y
		tag.push = push if tag.modulate.a < 0.2 else lerpf(tag.push, push, 1.0 - exp(-14.0 * delta))
		tag.position.y += tag.push
		done.append(r)


## Does one of them say this already?
func says(text: String) -> bool:
	return text != "" and _tags.values().any(func(t: _Tag): return t.sub == text and t.on)


func clear() -> void:
	for id in _tags:
		_tags[id].queue_free()
	_tags.clear()
	queue_redraw()


func _draw() -> void:
	for id in _tags:
		var t: _Tag = _tags[id]
		if t.point == Vector2.INF:
			continue
		var col := Color(UITheme.GOLD if t.amber else UITheme.LINE, 0.85 * t.modulate.a)
		var from := Vector2(clampf(t.point.x, t.position.x + 14.0, t.position.x + t.size.x - 14.0), t.position.y + t.size.y - 1.0)
		if from.y < t.point.y - 4.0:
			for piece in _round_words(from, t.point):
				draw_polyline(piece, col, 1.6, true)
			draw_circle(t.point, 3.2, col)


## The thin line without the part that would cross what a clone is saying.
func _round_words(from: Vector2, to: Vector2) -> Array:
	var pieces := [PackedVector2Array([from, to])]
	for r: Rect2 in keep_off + cards:
		if not r.has_area():
			continue
		var box := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])
		var left := []
		for piece in pieces:
			left.append_array(Geometry2D.clip_polyline_with_polygon(piece, box))
		pieces = left
	return pieces


class _Tag extends PanelContainer:
	var point := Vector2.INF
	var amber := false
	var sub := ""
	var on := false          # still wanted, or on its way out
	var push := 0.0          # how far it has moved aside, in pixels
	var _sig := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0.0

	func put(t: Dictionary) -> void:
		var sig := str([t.title, t.get("sub", ""), t.get("amber", false), t.get("keys", [])])
		if sig == _sig:
			return
		_sig = sig
		amber = bool(t.get("amber", false))
		sub = String(t.get("sub", ""))
		add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.GOLD if amber else UITheme.LINE, 9))
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		add_child(col)
		if String(t.title) != "":
			col.add_child(UITheme.title(String(t.title), 18))
		if String(t.get("sub", "")) != "":
			col.add_child(UITheme.label(String(t.sub), 14, UITheme.GOLD if amber else UITheme.MUTED))
		var keys: Array = t.get("keys", [])
		if not keys.is_empty():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			col.add_child(row)
			for k in keys:
				if row.get_child_count() > 0:
					var gap := Control.new()
					gap.custom_minimum_size.x = 6
					row.add_child(gap)
				row.add_child(UITheme.key_cap(String(k[0]), Color("d8f3ff"), 13))
				row.add_child(UITheme.label(String(k[1]), 15))
		for n in find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
