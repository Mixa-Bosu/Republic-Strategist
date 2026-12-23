class_name PerkHex
extends Button
## One perk as a hexagon in the class's colour with its icon.
##   plain    no trooper: just a picture
##   owned    his: filled, bright edge
##   open     he can take it now: amber, breathing
##   passed   he took the other one: nearly gone
##   rank     needs a higher rank: dim, but you can see what's coming

var perk := {}
var state := "plain"
var on := false
var _t := 0.0
var _pic := TextureRect.new()


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pic)
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _ready() -> void:
	_pic.texture = UITheme.line_tex(String(perk.get("icon", "")))


func _process(delta: float) -> void:
	if state == "open":
		_t += delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	var tint := Color(Classes.info(String(perk.get("cls", ""))).col)
	var back := Color(0.02, 0.09, 0.16, 0.92)
	var fill := Color(tint, 0.0)
	var ring := Color(UITheme.LINE, 0.35)
	var pic := Color(UITheme.MUTED, 0.55)
	match state:
		"plain":
			fill = Color(tint, 0.3)
			ring = Color(tint.lightened(0.25), 0.95)
			pic = UITheme.TEXT
		"owned":
			fill = Color(tint, 0.6)
			ring = tint.lightened(0.55)
			pic = Color.WHITE
		"open":
			var p := 0.5 + 0.5 * sin(_t * 3.6)
			fill = Color(UITheme.AMBER_DEEP, 0.55 + 0.4 * p)
			ring = UITheme.GOLD
			pic = UITheme.AMBER_TEXT
		"passed":
			back = Color(back, 0.5)
			ring = Color(UITheme.LINE, 0.16)
			pic = Color(UITheme.MUTED, 0.34)
	if is_hovered() or on:
		ring = Color(ring, 1.0).lightened(0.35)
		pic = Color(pic, maxf(pic.a, 0.85))
		fill.a = maxf(fill.a, 0.28)
	var pts := _hexagon(c, r)
	draw_colored_polygon(pts, back)
	if fill.a > 0.0:
		draw_colored_polygon(pts, fill)
	var line := pts.duplicate()
	line.append(pts[0])
	line.append(pts[1])
	draw_polyline(line, ring, 3.0 if state in ["owned", "open"] or on else 2.0, true)
	if on:
		var out := _hexagon(c, r + 4.0)
		out.append(out[0])
		draw_polyline(out, Color(ring, 0.6), 1.5, true)
	# (A node of its own, which holds on to the picture until it's painted.)
	var s := r * 1.18
	_pic.position = c - Vector2(s, s) * 0.5
	_pic.size = Vector2(s, s)
	_pic.modulate = pic


static func _hexagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 6:
		var a := PI / 6.0 + k * TAU / 6.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts
