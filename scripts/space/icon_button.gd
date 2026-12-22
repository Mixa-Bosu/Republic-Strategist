class_name IconButton
extends Button
## A glass picture button: a line-art icon (SpaceIcons), an optional count
## badge, a cooldown sweep and a lock when the ability isn't unlocked yet.
## Square, or round with its key cap hanging under it (the abilities in a
## space battle). Amber = running or picked. Text shows as a tooltip.

const CAP_H := 14.0          # how far a round button's key cap hangs under it

static var _boxes := {}

var icon_id := ""
var accent := UITheme.GOLD
var cooldown := 0.0          # 0..1 of the cooldown still to go
var cooldown_text := ""
var locked := false
var count := 0
var hotkey := ""
var active := false          # effect currently running (glows)
var caption := ""            # small text under the icon
var word := ""               # or its name beside the icon (the orders under the fleet)
var round_one := false


func _init(id := "", tip := "", size_px := 56.0, is_round := false) -> void:
	icon_id = id
	tooltip_text = tip
	round_one = is_round
	custom_minimum_size = Vector2(size_px, size_px + (CAP_H if is_round else 0.0))
	focus_mode = Control.FOCUS_NONE
	text = ""
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())


static func _box(id: String) -> StyleBoxFlat:
	if not _boxes.has(id):
		var s: StyleBoxFlat
		match id:
			"hot":
				s = UITheme.hot_box()
			"hover":
				s = UITheme.hover_box()
			"off":
				s = UITheme.btn_box()
				s.bg_color = Color(UITheme.PANEL, 0.7)
				s.border_color = Color(UITheme.BLUE, 0.35)
			_:
				s = UITheme.btn_box()
				s.bg_color = Color(UITheme.PANEL, 0.88)
		_boxes[id] = s
	return _boxes[id]


func _draw() -> void:
	var hot := is_hovered() and not disabled
	var lit := active and not disabled or active and cooldown > 0.0
	var kind := "hot" if lit else "hover" if hot else "off" if disabled else "normal"
	var sb := _box(kind)
	var px := size.x
	var r := Rect2(Vector2.ZERO, Vector2(px, px) if round_one else size)
	var mid := r.get_center()
	if round_one:
		draw_circle(mid, px * 0.5 - 1.0, sb.bg_color, true, -1.0, true)
		draw_arc(mid, px * 0.5 - 1.5, 0, TAU, 48, sb.border_color, 2.0, true)
	else:
		draw_style_box(sb, r)
	var col := UITheme.AMBER_TEXT if lit else UITheme.TEXT
	if disabled:
		col = Color(UITheme.MUTED, 0.55)
	var icon_r := Rect2(Vector2(size.x * 0.2, size.y * (0.18 if caption == "" else 0.1)), Vector2(size.x * 0.6, size.y * (0.64 if caption == "" else 0.54)))
	if round_one:
		icon_r = r.grow(-px * 0.24)
	if word != "":
		var tall := size.y * 0.6
		icon_r = Rect2(Vector2(7, (size.y - tall) * 0.5), Vector2(tall, tall))
	if icon_id != "" and not (locked and round_one):
		SpaceIcons.draw(self, icon_id, icon_r, col, maxf(1.5, icon_r.size.x / 18.0))
	var f := UITheme.font(600)
	if word != "":
		draw_string(f, Vector2(icon_r.end.x + 7, size.y * 0.5 + 5), word, HORIZONTAL_ALIGNMENT_LEFT, size.x - icon_r.end.x - 10, 14, col)
	if caption != "":
		var fs := int(clampf(size.x / 5.5, 11, 14))
		draw_string(f, Vector2(2, size.y - 6), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, fs, col)
	if cooldown > 0.0 and not locked:
		_sweep(r, mid)
	if locked:
		if not round_one:
			draw_style_box(_box("off"), r)
		SpaceIcons.draw(self, "lock", Rect2(mid - r.size * 0.2, r.size * 0.4), Color(UITheme.MUTED, 0.75), 1.5)
	if count > 1:
		_chip(Vector2(r.end.x - 9, r.position.y + 9), str(count), UITheme.GOLD if lit else Color("d8f3ff"), 12)
	if hotkey != "":
		if round_one:
			_chip(Vector2(mid.x, r.end.y + 2.0), hotkey, UITheme.GOLD if lit else (Color(UITheme.MUTED, 0.6) if disabled else Color("d8f3ff")), 14)
		else:
			draw_string(f, Vector2(6, 15), hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.MUTED)


## A dark wedge over the part of the cooldown still to run, and its time.
func _sweep(r: Rect2, mid: Vector2) -> void:
	var pts := PackedVector2Array([mid])
	var steps := 24
	var far := r.size.x * 0.5 - 2.0 if round_one else r.size.length()
	for i in steps + 1:
		var a := -PI / 2 + TAU * (1.0 - cooldown) + TAU * cooldown * float(i) / steps
		pts.append(mid + Vector2(cos(a), sin(a)) * far)
	var shade := pts
	if not round_one:
		var res := Geometry2D.intersect_polygons(pts, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))
		shade = res[0] if not res.is_empty() else PackedVector2Array()
	if shade.size() >= 3 and cooldown > 0.01:
		draw_colored_polygon(shade, Color(0.0, 0.03, 0.07, 0.7))
	if cooldown_text != "":
		var fs := int(clampf(r.size.x / 3.8, 11, 17))
		draw_string(UITheme.font(700), Vector2(r.position.x, mid.y + fs * 0.36), cooldown_text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, UITheme.TEXT)


## A small pale plate with a letter or a number on it.
func _chip(at: Vector2, what: String, col: Color, fs: int) -> void:
	var f := UITheme.font(700)
	var w := f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(at - Vector2(w * 0.5 + 5, fs * 0.5 + 2), Vector2(w + 10, fs + 4))
	draw_style_box(_cap(col), r)
	draw_string(f, Vector2(r.position.x, r.end.y - 4), what, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, Color("06263c"))


static func _cap(col: Color) -> StyleBoxFlat:
	var id := "cap" + col.to_html()
	if not _boxes.has(id):
		var s := StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(4)
		_boxes[id] = s
	return _boxes[id]


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()
