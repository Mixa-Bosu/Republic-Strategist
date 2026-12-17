class_name CommandWheel
extends Control
## A radial order wheel around one of your ships (space battles). Inner ring:
## orders. Outer ring: the ship's abilities. Hover a segment to read what it
## does in the info box under the wheel; click to use it. Esc or a click
## outside closes it.
##
## Each item: {id, icon, title, kind ("Order"/"Ability"), about, ready (bool),
##             wait (0..1 cooldown left), wait_text, locked, active, ring (0/1)}

signal picked(item: Dictionary)

const R_IN := [58.0, 104.0]
const R_OUT := [110.0, 150.0]
const GAP := 0.045          # radians between segments
const BLUE := Color(0.35, 0.62, 0.95)

var center := Vector2(640, 360)
var title := ""
var items: Array = []
var _hover := -1
var _open_t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func open_at(at: Vector2, heading: String, list: Array) -> void:
	center = at
	title = heading
	items = list
	_hover = -1
	_open_t = 0.0
	visible = true
	queue_redraw()


func close() -> void:
	visible = false
	_hover = -1


func _process(delta: float) -> void:
	if visible:
		_open_t = minf(1.0, _open_t + delta * 7.0)
		queue_redraw()


## The wheel stays on screen even when the ship sits near an edge.
func _c() -> Vector2:
	var m := R_OUT[1] + 12.0
	return Vector2(clampf(center.x, m, size.x - m), clampf(center.y, m, size.y - m - 120.0))


func _ring_items(ring: int) -> Array:
	return items.filter(func(it): return int(it.get("ring", 0)) == ring)


## [start angle, end angle] of item i in its ring (starts at the top, clockwise).
func _span(it: Dictionary) -> Vector2:
	var ring := _ring_items(int(it.get("ring", 0)))
	var n := ring.size()
	var i := ring.find(it)
	var arc := TAU / n if n > 2 else PI * 0.42
	var a0 := -PI * 0.5 - arc * n * 0.5 + arc * i if n <= 2 else -PI * 0.5 - arc * 0.5 + arc * i
	return Vector2(a0 + GAP * 0.5, a0 + arc - GAP * 0.5)


func _item_at(p: Vector2) -> int:
	var d := p - _c()
	var r := d.length()
	var ang := atan2(d.y, d.x)
	for i in items.size():
		var it: Dictionary = items[i]
		var rr: Array = R_IN if int(it.get("ring", 0)) == 0 else R_OUT
		if r < rr[0] or r > rr[1]:
			continue
		var sp := _span(it)
		var a := ang
		while a < sp.x:
			a += TAU
		if a <= sp.y:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _item_at(event.position)
		if h != _hover:
			_hover = h
			if h != -1:
				Sfx.play("ui_hover")
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			var i := _item_at(event.position)
			if i == -1:
				if event.position.distance_to(_c()) > R_OUT[1] + 6.0:
					close()
				accept_event()
				return
			var it: Dictionary = items[i]
			if it.get("locked", false) or not it.get("ready", true):
				Sfx.play("ui_click")
			else:
				close()
				picked.emit(it)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			close()
			accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _sector(c: Vector2, r0: float, r1: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := maxi(6, int((a1 - a0) * 18.0))
	for k in steps + 1:
		var a := lerpf(a0, a1, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r1)
	for k in steps + 1:
		var a := lerpf(a1, a0, float(k) / steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r0)
	return pts


func _draw() -> void:
	var c := _c()
	var grow := ease(_open_t, 0.4)
	# Soft dark disc behind the wheel.
	draw_circle(c, R_OUT[1] * grow + 16.0, Color(0.0, 0.02, 0.05, 0.45))
	draw_arc(c, R_OUT[1] * grow + 16.0, 0, TAU, 72, Color(BLUE, 0.25), 1.0)
	for i in items.size():
		var it: Dictionary = items[i]
		var rr: Array = R_IN if int(it.get("ring", 0)) == 0 else R_OUT
		var sp := _span(it)
		var r0: float = rr[0] * grow
		var r1: float = rr[1] * grow
		var hot := i == _hover
		var off: bool = it.get("locked", false) or not it.get("ready", true)
		var fill := Color(0.03, 0.06, 0.11, 0.92)
		if it.get("active", false):
			fill = Color(0.12, 0.22, 0.36, 0.95)
		if hot:
			fill = Color(0.95, 0.55, 0.15, 0.9) if not off else Color(0.25, 0.25, 0.28, 0.95)
		var poly := _sector(c, r0, r1, sp.x, sp.y)
		draw_colored_polygon(poly, fill)
		# Cooldown: a darker sweep over the part still recharging.
		var w: float = float(it.get("wait", 0.0))
		if w > 0.0:
			draw_colored_polygon(_sector(c, r0, r1, sp.x, lerpf(sp.x, sp.y, w)), Color(0, 0, 0, 0.55))
		var edge := Color(1, 1, 1, 0.85) if hot else Color(BLUE, 0.55)
		poly.append(poly[0])
		draw_polyline(poly, edge, 2.0 if hot else 1.2, true)
		# Chunky outer lip, Empire-at-War style.
		draw_arc(c, r1 - 2.0, sp.x + 0.02, sp.y - 0.02, 12, Color(BLUE, 0.9) if not hot else Color.WHITE, 3.0)
		var mid := (sp.x + sp.y) * 0.5
		var ic := c + Vector2(cos(mid), sin(mid)) * (r0 + r1) * 0.5
		var s := 26.0 * grow
		var col := Color(0.05, 0.05, 0.06) if hot and not off else (Color(1, 1, 1, 0.3) if off else Color(0.88, 0.93, 1.0))
		SpaceIcons.draw(self, "lock" if it.get("locked", false) else String(it.icon), Rect2(ic - Vector2(s, s) * 0.5, Vector2(s, s)), col, 2.0)
		if it.get("wait_text", "") != "" and not it.get("locked", false):
			_text(ic + Vector2(0, s * 0.5 + 9), String(it.wait_text), 10, Color(1, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 60)
	# Centre: the ship's name.
	draw_circle(c, R_IN[0] * grow - 6.0, Color(0.02, 0.04, 0.08, 0.9))
	draw_arc(c, R_IN[0] * grow - 6.0, 0, TAU, 48, Color(BLUE, 0.7), 2.0)
	_text(c + Vector2(0, 4), title.to_upper(), 11, UITheme.ORANGE, HORIZONTAL_ALIGNMENT_CENTER, 96)
	_info_box(c)


func _info_box(c: Vector2) -> void:
	if _hover == -1:
		return
	var it: Dictionary = items[_hover]
	var w := 380.0
	var pos := Vector2(clampf(c.x - w * 0.5, 8.0, size.x - w - 8.0), minf(c.y + R_OUT[1] + 24.0, size.y - 118.0))
	var r := Rect2(pos, Vector2(w, 104))
	draw_rect(r, Color(0.02, 0.035, 0.06, 0.95))
	draw_rect(Rect2(r.position, Vector2(w, 4)), Color(BLUE, 0.95))
	draw_rect(r, Color(BLUE, 0.6), false, 1.5)
	# Icon tile on the left, like a unit card.
	var tile := Rect2(pos + Vector2(10, 16), Vector2(52, 52))
	draw_rect(tile, Color(0.06, 0.1, 0.16))
	draw_rect(tile, Color(BLUE, 0.7), false, 1.0)
	SpaceIcons.draw(self, String(it.icon), tile.grow(-10), Color(0.9, 0.95, 1.0), 2.0)
	var sub := String(it.get("kind", "Order"))
	if it.get("locked", false):
		sub += " · locked"
	elif not it.get("ready", true):
		sub += " · recharging %s" % it.get("wait_text", "")
	elif it.get("active", false):
		sub += " · running"
	_text(pos + Vector2(74, 30), "%s" % String(it.title).to_upper(), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 84)
	_text(pos + Vector2(74, 48), sub, 11, UITheme.ORANGE, HORIZONTAL_ALIGNMENT_LEFT, w - 84)
	var f := UITheme.font()
	draw_multiline_string(f, pos + Vector2(74, 66), String(it.get("about", "")), HORIZONTAL_ALIGNMENT_LEFT, w - 84, 12, 3, Color(0.8, 0.86, 0.95))


func _text(at: Vector2, t: String, sz: int, col: Color, align: HorizontalAlignment, width: float) -> void:
	var f := UITheme.font()
	var x := at.x - width * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	draw_string(f, Vector2(x, at.y), t, align, width, sz, col)
