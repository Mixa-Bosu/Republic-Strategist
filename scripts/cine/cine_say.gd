class_name CineSay
extends Control
## A line said in a cutscene, in a small box over whoever says it, the way
## a clone's line hangs over his head in a fight (KillTalk) and in the hub
## (Casper, Dec 23, on the gunship taking the next detachment down: "include
## some overhead text saying 'Got that lads?' or something").
##
## The shot lists its lines in `CineShot.says`; the stage draws them here,
## on the screen and under its white, always the same size. One at a time:
## the last one whose moment has come.
##
##     s.says.append({"at": 1.2, "text": "Got that, lads?", "by": trooper,
##         "point": func(): return his_head})
##
## at: seconds into the shot · text · by: the trooper who says it (his rank
## and name head the box, his voice hums it; {} for nobody) · point: gives the
## place in the shot's world the box hangs over · radio: it comes over a
## comlink (said through the set, the box headed "on the comm") · hold:
## seconds it stays after the last letter.

const CPS := 30.0
const HOLD := 1.3
const WIDE := 380.0
const NAME_PX := 15           ## (bigger than a fight's boxes: a cutscene is watched, not played)
const WORDS_PX := 22
const EDGE := 14.0            ## from the edge of the screen
const OVER := 13.0            ## from the place it hangs over to the box's foot

var _box: PanelContainer
var _name: Label
var _words: Label
var _line: Speech
var _up := -1                 ## which of the shot's lines is showing
var _for: CineShot
var _tip := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(10))
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	_box.add_child(col)
	_name = UITheme.title("", NAME_PX)
	col.add_child(_name)
	_words = UITheme.label("", WORDS_PX, UITheme.TEXT, true)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_words)
	_box.draw.connect(_draw_tip)
	_box.hide()


## Nobody says anything any more (the shot is gone).
func clear() -> void:
	if _line != null:
		_line.stop()
	_line = null
	_up = -1
	_for = null
	_box.hide()


## Who it says is talking: "Cpl Soi", as a fight's boxes write it.
static func named(t: Dictionary) -> String:
	if t.is_empty():
		return ""
	var info := Cast.info(String(t.get("cast", t.get("id", ""))))
	return String(info.get("short", "%s %s" % [KillTalk.RANKS.get(String(t.get("rank", "")), ""), t.get("name", "")])).strip_edges()


## A frame of `shot`, `time` seconds in. `picture` is the size its camera
## draws at (the stage's viewport), which is not always this control's.
func frame(shot: CineShot, time: float, picture: Vector2) -> void:
	if shot != _for:
		clear()
		_for = shot
	var want := -1
	for i in shot.says.size():
		if time >= float(shot.says[i].at):
			want = i
	if want != _up:
		if _line != null:
			_line.stop()
		_line = null
		_up = want
		# (A line with no words only takes the one before it down.)
		if want >= 0 and String(shot.says[want].text) != "":
			_start(shot.says[want])
	if _line == null:
		_box.hide()
		return
	var e: Dictionary = shot.says[_up]
	var t := time - float(e.at)
	var stay := _line.total + float(e.get("hold", HOLD))
	var point: Vector3 = (e.point as Callable).call()
	if t >= stay or shot.cam.is_position_behind(point):
		_box.hide()
		return
	var n := _line.at(t)
	_words.visible_characters = n if n < _line.plain.length() else -1
	_tip = shot.cam.unproject_position(point) * (size / picture)
	_box.reset_size()         # (a wrapped label knows its height a frame late)
	var s := _box.size
	_box.position = Vector2(clampf(_tip.x - s.x * 0.5, EDGE, maxf(EDGE, size.x - s.x - EDGE)),
		clampf(_tip.y - OVER - s.y, EDGE, maxf(EDGE, size.y - s.y - EDGE))).round()
	_box.modulate.a = clampf(minf(t / 0.12, (stay - t) / 0.25), 0.0, 1.0)
	_box.show()
	_box.queue_redraw()


func _start(e: Dictionary) -> void:
	var by: Dictionary = e.get("by", {})
	var radio := bool(e.get("radio", false))
	var id := String(by.get("cast", by.get("id", "")))
	var who := "" if by.is_empty() else Voice.of(by)
	_name.text = ("%s  ·  on the comm" % named(by) if not by.is_empty() else "On the comm") if radio else named(by)
	_name.visible = _name.text != ""
	_name.add_theme_color_override("font_color", Color(String(Cast.info(id).get("col", "bfe6ff"))).lerp(UITheme.TEXT, 0.25))
	_line = Speech.new(who, String(e.text), {"cps": CPS, "radio": radio})
	_words.text = _line.plain
	_words.visible_characters = 0
	var w := _words.get_theme_font("font").get_string_size(_line.plain, HORIZONTAL_ALIGNMENT_LEFT, -1, WORDS_PX).x + 4.0
	_words.autowrap_mode = TextServer.AUTOWRAP_OFF if w <= WIDE else TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 200.0, WIDE)
	_box.modulate.a = 0.0


## The little point under it, at whoever is talking (none when the box had
## to stay on the screen and he is beside or above it).
func _draw_tip() -> void:
	var s := _box.size
	if _tip.y < _box.position.y + s.y + 4.0:
		return
	var x := clampf(_tip.x - _box.position.x, 18.0, s.x - 18.0)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, s.y - 1), Vector2(x + 8, s.y - 1), Vector2(x, s.y + 10)]), UITheme.LINE)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.5, s.y - 2.5), Vector2(x + 5.5, s.y - 2.5), Vector2(x, s.y + 6.5)]), Color(UITheme.PANEL, 1.0))
