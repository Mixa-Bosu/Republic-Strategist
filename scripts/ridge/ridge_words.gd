class_name RidgeWords
extends Control
## What comes out of the set, and what goes into it: a small box of words (the
## look of the live scenes' own) that hangs over a point in the picture with its
## tip at it, Rook's by his head, theirs over the lamp of the hole they're in.
## Unlike a line in a scene it goes only as fast as it's told to: Rook's words
## come while the key is down, and stay as they are when it isn't.

const WIDE := 330.0
const EDGE := 18.0

var line: Speech
var clock := 0.0               ## seconds of it said so far
var who := ""
var side := 0                  ## 0: over the point, 1: right of it, -1: left of it
var off := Rect2()             ## it keeps off this part of the picture (somebody's head), as far as its tip lets it: aside, side 0 only
var _aside := 0.0              # pixels it hangs to the right of the point for that
var _box: PanelContainer
var _name: Label
var _words: Label
var _tip := Vector2.ZERO
var _fade := 0.0
var _new := 0
var _shows := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(11))
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	_name = UITheme.title("", 15)
	col.add_child(_name)
	_words = UITheme.label("", 20, UITheme.TEXT, true)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_words)
	draw.connect(_tail)
	visible = false


## A new line. voice "" = nobody hums it. slow: letters a second (0: his own).
func say(called: String, voice: String, text: String, radio := false, cps := 0.0) -> void:
	hush()
	who = called
	var opts := {"radio": radio}
	if cps > 0.0:
		opts.cps = cps
	line = Speech.new(voice, text, opts)
	clock = 0.0
	_name.text = String(RidgeMen.NAMES.get(called, called))
	_name.visible = _name.text != ""
	_name.add_theme_color_override("font_color", Color(String(RidgeMen.COLS.get(called, "ffffff"))).lerp(UITheme.TEXT, 0.25))
	_words.text = line.plain
	_words.visible_characters = 0
	var w := _words.get_theme_font("font").get_multiline_string_size(line.plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 6.0
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 200.0, WIDE)
	_new = 3
	if not _shows:
		_fade = 0.0
	_shows = true
	visible = true


## So much more of it.
func go(delta: float) -> void:
	if line == null:
		return
	clock += delta
	Sfx.talk_over()
	var n := line.at(clock)
	_words.visible_characters = n if n < line.plain.length() else -1


func said() -> bool:
	return line == null or clock >= line.total


## How many of its letters are out, 0 to 1.
func part() -> float:
	return 1.0 if line == null else clampf(clock / maxf(line.total, 0.01), 0.0, 1.0)


## Somebody else's key went down: his words stop where they are.
func cut() -> void:
	if line == null:
		return
	line.stop()
	if not said():
		var n := maxi(_words.visible_characters, 0)
		_words.text = line.plain.substr(0, n).strip_edges() + "—"
		_words.visible_characters = -1
	line = null


## He stops for breath: no more hum, the words stay.
func holds() -> void:
	if line != null and line._mouth != null and is_instance_valid(line._mouth):
		Voice.hush(line._mouth)


func hush() -> void:
	if line != null:
		line.stop()
	line = null


func away() -> void:
	hush()
	_shows = false


func shows() -> bool:
	return _shows


## Every frame: where in the picture it belongs (in this control's own pixels).
func at(point: Vector2, delta: float) -> void:
	_new = maxi(_new - 1, 0)
	_fade = move_toward(_fade, 1.0 if _shows and _new == 0 else 0.0, delta / (0.12 if _shows else 0.25))
	modulate.a = _fade
	visible = _shows or _fade > 0.0
	if not visible:
		return
	_box.reset_size()
	var s := _box.size
	var p := Vector2(point.x - s.x * 0.5, point.y - s.y - 13.0)
	var to := _keeps_off(Rect2(Vector2(p.x, maxf(p.y, EDGE)), s), point.x)
	_aside = to if _fade <= 0.0 else lerpf(_aside, to, 1.0 - exp(-9.0 * delta))
	p.x += _aside
	if side != 0:
		p = Vector2(point.x + 16.0 if side > 0 else point.x - 16.0 - s.x, point.y - s.y * 0.5)
	_box.position = Vector2(clampf(p.x, EDGE, maxf(EDGE, size.x - s.x - EDGE)), clampf(p.y, EDGE, maxf(EDGE, size.y - s.y - EDGE))).round()
	_tip = point
	queue_redraw()


## How far aside a box has to go: to the side of it where the one who speaks is.
func _keeps_off(r: Rect2, x: float) -> float:
	if not off.has_area() or off.end.y < r.position.y - 6.0 or off.position.y > r.end.y + 6.0:
		return 0.0
	var most := maxf(0.0, r.size.x * 0.5 - 24.0)
	if x >= off.get_center().x:
		return clampf(off.end.x + 8.0 - r.position.x, 0.0, most)
	return clampf(off.position.x - 8.0 - r.end.x, -most, 0.0)


func _tail() -> void:
	if _box.size.x < 20.0:
		return
	var r := Rect2(_box.position, _box.size)
	if side != 0:
		var x := r.position.x if side > 0 else r.end.x
		var d := -1.0 if side > 0 else 1.0
		var y := clampf(_tip.y, r.position.y + 16.0, r.end.y - 16.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 9), Vector2(x, y + 9), Vector2(x + 12.0 * d, y)]), UITheme.LINE)
		return
	var x := clampf(_tip.x, r.position.x + 18.0, r.end.x - 18.0)
	var y := r.end.y - 1.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x + 9, y), Vector2(x, y + 13)]), UITheme.LINE)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6.5, y - 1.5), Vector2(x + 6.5, y - 1.5), Vector2(x, y + 9.5)]), Color(UITheme.PANEL, 1.0))
