class_name VetFlightPages
extends CanvasLayer
## What VetFlight puts on the glass besides VetHud: a page of the book, big, the
## pencil writing itself; the keys that go with it; your two answers; one word
## when you call it out.
##
##   pages.open("breathe")                        it slides up; the pencil writes
##   pages.keys([["E", "Fuel off", 0.4], ...])    what to press, and how far each is done (1 = done)
##   pages.ring(0.6)                              a breath, 0 out to 1 in; ring(-1) none
##   pages.shut()
##   pages.ask(["All the rest of them.", ...]); pages.answer(0)
##   pages.shout("Left!", -1)                     from that side

const HIGH := 590.0                    ## how high a page is (the window is 720)

var up := ""                           ## the page that is open, or ""
var asked: Array = []                  ## what you can answer now
var _root: Control
var _dim: ColorRect
var _sheet: BookPages.Sheet
var _k := 0.0
var _keys: VBoxContainer
var _key_rows: Array = []
var _ring: Ring
var _ask: VBoxContainer
var _word: Label
var _word_t := 9.0
var _word_way := 0.0
var _t := 0.0


func _init() -> void:
	layer = 41
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(0.0, 0.02, 0.05, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)
	_keys = VBoxContainer.new()
	_keys.add_theme_constant_override("separation", 12)
	_root.add_child(_keys)
	_ring = Ring.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_root.add_child(_ring)
	_ask = VBoxContainer.new()
	_ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ask.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ask.offset_bottom = -128
	_ask.offset_top = -128
	_ask.add_theme_constant_override("separation", 8)
	_root.add_child(_ask)
	_word = VetHud._lab("", 66)
	_word.add_theme_font_override("font", UITheme.font(700))
	_word.add_theme_constant_override("shadow_outline_size", 10)
	_word.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_word.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_word.grow_vertical = Control.GROW_DIRECTION_BOTH
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.modulate.a = 0.0
	_root.add_child(_word)


func open(page: String) -> void:
	if _sheet != null:
		_sheet.queue_free()
	up = page
	_sheet = BookPages.sheet(page)
	_sheet.custom_minimum_size = BookPages.SIZE * HIGH / BookPages.SIZE.y
	_sheet.size = _sheet.custom_minimum_size
	_sheet.pencil = 0.0
	_sheet.pivot_offset = _sheet.size * Vector2(0.5, 1.0)
	_root.add_child(_sheet)
	_root.move_child(_sheet, 1)
	_t = 0.0
	Sfx.play("job_cloth", -6.0)


func shut() -> void:
	if up != "":
		Sfx.play("job_cloth", -10.0, 0.0, 1.15)
	up = ""
	keys([])
	ring(-1.0)


## [[the key, what it does, 0 to 1 done], ...]
func keys(rows: Array) -> void:
	while _key_rows.size() > rows.size():
		(_key_rows.pop_back()[0] as Control).queue_free()
	for i in rows.size():
		if i >= _key_rows.size() or _key_rows[i][1] != rows[i][0]:
			if i < _key_rows.size():
				(_key_rows[i][0] as Control).queue_free()
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			var cap := UITheme.key_cap(rows[i][0], Color("d8f3ff"), 22)
			h.add_child(cap)
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 3)
			h.add_child(col)
			var l := VetHud._lab(rows[i][1], 24)
			col.add_child(l)
			var b := VetHud._bar(150.0)
			b.custom_minimum_size.y = 5
			col.add_child(b)
			_keys.add_child(h)
			_keys.move_child(h, i)
			var row := [h, rows[i][0], l, b]
			if i < _key_rows.size():
				_key_rows[i] = row
			else:
				_key_rows.append(row)
		var k := clampf(float(rows[i][2]), 0.0, 1.0)
		(_key_rows[i][2] as Label).text = rows[i][1]
		(_key_rows[i][3] as ProgressBar).value = k
		var c := UITheme.GREEN if k >= 1.0 else UITheme.TEXT
		(_key_rows[i][2] as Label).add_theme_color_override("font_color", c)
		(_key_rows[i][3] as ProgressBar).self_modulate = c


func ring(k: float) -> void:
	_ring.visible = k >= 0.0
	_ring.k = k
	_ring.queue_redraw()


func ask(rows: Array) -> void:
	asked = rows
	for c in _ask.get_children():
		c.queue_free()
	for i in rows.size():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box(Color(0.016, 0.063, 0.11, 0.72), Color(0.62, 0.88, 1.0, 0.25), 3, 8))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.custom_minimum_size.x = 420
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		h.add_child(UITheme.key_cap(str(i + 1), Color("d8f3ff"), 18))
		h.add_child(VetHud._lab(rows[i], 21))
		_ask.add_child(p)
	if not rows.is_empty():
		Sfx.play("ui_panel", -12.0)


func shout(word: String, way := 0.0) -> void:
	_word.text = word
	_word_t = 0.0
	_word_way = way


func _process(delta: float) -> void:
	_t += delta
	_word_t += delta
	_word.modulate.a = smoothstep(0.0, 0.06, _word_t) * (1.0 - smoothstep(0.45, 0.85, _word_t))
	_word.pivot_offset = _word.size * 0.5
	_word.scale = Vector2.ONE * (1.0 + 0.35 * exp(-_word_t * 14.0))
	var win := _root.size
	_word.position = Vector2(win.x * 0.5 - _word.size.x * 0.5 + _word_way * (150.0 + 40.0 * smoothstep(0.0, 0.5, _word_t)), win.y * 0.36)
	_k = move_toward(_k, 1.0 if up != "" else 0.0, delta * 2.6)
	var k := 1.0 - pow(1.0 - _k, 3.0)
	_dim.color.a = 0.34 * k
	if _sheet != null:
		if _k <= 0.0 and up == "":
			_sheet.queue_free()
			_sheet = null
		else:
			var at := Vector2(win.x * 0.5 + 6.0, (win.y - _sheet.size.y) * 0.5)
			_sheet.position = at + Vector2(60.0, win.y * 0.98) * (1.0 - k)
			_sheet.rotation_degrees = lerpf(12.0, 1.4, k) + 0.35 * sin(_t * 1.3)
			_sheet.pencil = clampf((_t - 0.55) / 1.3, 0.0, 1.0)
			_keys.position = Vector2(at.x + _sheet.size.x + 30.0, win.y * 0.40)
			_keys.modulate.a = smoothstep(0.7, 1.0, _k)
			_ring.position = Vector2(at.x + _sheet.size.x + 104.0, win.y * 0.62)
	else:
		_keys.position = Vector2(win.x * 0.5 - 90.0, win.y * 0.56)
		_keys.modulate.a = 1.0


## A breath: it widens as you breathe in.
class Ring:
	extends Control
	var k := 0.0
	func _draw() -> void:
		draw_arc(Vector2.ZERO, 62.0, 0.0, TAU, 64, Color(UITheme.TEXT, 0.35), 1.5, true)
		var r := lerpf(20.0, 62.0, clampf(k, 0.0, 1.0))
		draw_circle(Vector2.ZERO, r, Color(UITheme.TEXT, 0.13))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, UITheme.GREEN if k >= 1.0 else UITheme.TEXT, 3.0, true)
