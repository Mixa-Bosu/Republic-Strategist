class_name RangePanel
extends Control
## What's on the screen while you stand in a lane of the firing range (v0.237):
## the small sight, what's left in your gun, your keys, and how a round went.
## PlayerRange says what's in it.

const EDGE := 34.0

var spread := 0.0                ## how far your shots go astray (radians)
var close := 0.0                 ## how close you look (0 to 1): the sight gets finer
var fov := 58.0
var _sight: Sight
var _name: Label
var _left: Label
var _word: Label
var _keys: GridContainer
var _key_is := []
var _count: Label
var _tally: Label
var _sheet: PanelContainer
var _sheet_rows: VBoxContainer
var _sheet_t := 0.0
var _count_t := 0.0


## Four short lines and a dot. They open up as your shots go wider, and turn
## for a moment when one of them has hit something.
class Sight:
	extends Control
	var gap := 6.0
	var hit := 0.0
	var fell := false
	var dim := 1.0

	func _draw() -> void:
		var c := size / 2.0
		var dark := Color(0, 0.03, 0.06, 0.55 * dim)
		var col := Color(0.86, 0.96, 1.0, 0.85 * dim)
		for w in [[dark, 3.4], [col, 1.5]]:
			for a in 4:
				var d := Vector2.RIGHT.rotated(a * PI / 2.0)
				draw_line(c + d * gap, c + d * (gap + 6.0), w[0], w[1], true)
			draw_circle(c, 1.9 if w[1] > 2.0 else 1.1, w[0])
		if hit > 0.0:
			var k := smoothstep(0.0, 0.45, hit)
			var tint := Color(UITheme.GOLD if fell else Color.WHITE, k * dim)
			for a in 4:
				var d := Vector2.RIGHT.rotated(PI / 4.0 + a * PI / 2.0)
				var from := 6.0 + 4.0 * (1.0 - k)
				draw_line(c + d * from, c + d * (from + (8.0 if fell else 5.0)), tint, 2.0, true)


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_sight = Sight.new()
	UITheme.fill(_sight)
	add_child(_sight)
	# Bottom right: the gun and its shots.
	var low := VBoxContainer.new()
	low.add_theme_constant_override("separation", 2)
	low.alignment = BoxContainer.ALIGNMENT_END
	low.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	low.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.offset_right = -EDGE
	low.offset_bottom = -26
	low.offset_left = -EDGE
	low.offset_top = -26
	add_child(low)
	_name = _shade(UITheme.title("", 22))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	low.add_child(_name)
	_left = _shade(UITheme.label("", 18, UITheme.BLUE))
	_left.add_theme_font_override("font", UITheme.font(600))
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	low.add_child(_left)
	# Bottom left: the keys.
	_keys = GridContainer.new()
	_keys.columns = 2
	_keys.add_theme_constant_override("h_separation", 9)
	_keys.add_theme_constant_override("v_separation", 5)
	_keys.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_left = EDGE
	_keys.offset_bottom = -26
	_keys.offset_top = -26
	add_child(_keys)
	# Top middle: the count before a round, and how it stands.
	_count = _shade(UITheme.title("", 64, UITheme.GOLD))
	_tally = _shade(UITheme.label("", 21))
	_tally.add_theme_font_override("font", UITheme.font(600))
	for e in [[_count, 118.0], [_tally, 30.0]]:
		var l: Label = e[0]
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.offset_top = e[1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
	# (on a dark strip as wide as its words: aiming brings the lamps up behind them)
	_tally.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tally.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tally.offset_top = 24.0
	_tally.offset_bottom = 24.0
	var strip := UITheme.box(Color(UITheme.PANEL, 0.78), Color(UITheme.LINE, 0.0), 10, 5)
	strip.content_margin_left = 16.0
	strip.content_margin_right = 16.0
	_tally.add_theme_stylebox_override("normal", strip)
	_tally.visible = false
	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.92), UITheme.LINE, 18))
	_sheet.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sheet.offset_top = 66
	_sheet.visible = false
	add_child(_sheet)
	_sheet_rows = VBoxContainer.new()
	_sheet_rows.custom_minimum_size.x = 250
	_sheet_rows.add_theme_constant_override("separation", 3)
	_sheet.add_child(_sheet_rows)
	for n in find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _shade(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.05, 0.85))
	l.add_theme_constant_override("shadow_outline_size", 5)
	return l


## The gun in your hands: its name, and what's left in it.
func gun(called: String, left: String, low := false) -> void:
	_name.text = called
	_left.text = left
	_left.add_theme_color_override("font_color", UITheme.GOLD if low else UITheme.BLUE)


## What your keys do right now: [["Space", "Round of 20"], ...].
func keys(list: Array) -> void:
	if list == _key_is:
		return
	_key_is = list
	for c in _keys.get_children():
		_keys.remove_child(c)
		c.queue_free()
	for e in list:
		var cap := UITheme.key_cap(e[0], Color("d8f3ff"), 13)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_keys.add_child(cap)
		var l := _shade(UITheme.label(e[1], 16))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_keys.add_child(l)


func count(what: String) -> void:
	_count.text = what
	_count_t = 1.0


func tally(what: String) -> void:
	if what == _tally.text:
		return
	_tally.text = what
	_tally.visible = what != ""
	_tally.reset_size()


## One of your shots is home: what it did.
func hits(fell: bool) -> void:
	_sight.hit = 0.6 if fell else 0.35
	_sight.fell = fell


## How a round went: its title, and rows of [what, how much, bright?].
func sheet(called: String, rows: Array) -> void:
	for c in _sheet_rows.get_children():
		_sheet_rows.remove_child(c)
		c.queue_free()
	var t := UITheme.title(called, 34, UITheme.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sheet_rows.add_child(t)
	for r in rows:
		var row := HBoxContainer.new()
		var a := UITheme.label(r[0], 17, UITheme.MUTED)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(a)
		var b := UITheme.label(r[1], 17, UITheme.GOLD if r.size() > 2 and r[2] else UITheme.TEXT)
		b.add_theme_font_override("font", UITheme.font(700))
		row.add_child(b)
		_sheet_rows.add_child(row)
	for n in _sheet_rows.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.modulate.a = 0.0
	_sheet.visible = true
	_sheet.reset_size()
	_sheet_t = 7.0


func sheet_up() -> bool:
	return _sheet.visible


func drop_sheet() -> void:
	_sheet_t = minf(_sheet_t, 0.3)


func tick(delta: float, ready_: bool) -> void:
	var px := tan(spread) / tan(deg_to_rad(fov) / 2.0) * size.y / 2.0
	_sight.gap = lerpf(_sight.gap, maxf(4.0, px), 1.0 - exp(-24.0 * delta))
	_sight.hit = maxf(0.0, _sight.hit - delta)
	_sight.dim = move_toward(_sight.dim, 1.0 if ready_ else 0.0, delta * 6.0)
	_sight.queue_redraw()
	# (your eye is down the barrel then, and the lane's screen comes up behind them)
	_keys.modulate.a = 1.0 - smoothstep(0.1, 0.6, close)
	_count_t = maxf(0.0, _count_t - delta / 0.55)
	_count.modulate.a = smoothstep(0.0, 0.5, _count_t)
	if _sheet.visible:
		_sheet_t -= delta
		_sheet.modulate.a = move_toward(_sheet.modulate.a, 1.0 if _sheet_t > 0.3 else 0.0, delta * 4.0)
		if _sheet_t <= 0.0:
			_sheet.visible = false
