class_name CineSay
extends Control
## A line said in a cutscene, in a small box over whoever says it, the way
## a clone's line hangs over his head in a fight (KillTalk) and in the hub.
## Where there is no room over him (a close shot), it sits low in the picture
## under him with its point up towards him.
##
## The shot lists its lines in `CineShot.says`; the stage draws them here,
## on the screen and under its white, always the same size. One at a time:
## the last one whose moment has come.
##
##     s.says.append({"at": 1.2, "text": "Everyone catch that?", "by": trooper,
##         "point": func(): return his_head})
##
## at: seconds into the shot · text · by: the trooper who says it (his rank
## and name head the box, his voice hums it; {} for nobody; {title, voice} for
## somebody who isn't on the rolls) · point: gives the
## place in the shot's world the box hangs over · radio: it comes over a
## comlink (said through the set, the box headed "on the comm") · hold:
## seconds it stays after the last letter · till: the second it is gone by at
## the latest (before the picture cuts to something else) · most: the most
## seconds the letters may take (a long line is said faster) · low: true, it
## sits low in the picture, false, it hangs over him (left out: whichever there
## is room for) · aside: how far to the right of him its middle is (pixels) ·
## wide: how long its rows may get (WIDE).

const CPS := 30.0
const HOLD := 1.3
const WIDE := 440.0
const NAME_PX := 15           ## (bigger than a fight's boxes: a cutscene is watched, not played)
const WORDS_PX := 22
const EDGE := 14.0            ## from the edge of the picture
const OVER := 13.0            ## from the place it hangs over to the box's foot
const FOLLOWS := 8.0          ## how closely it keeps up with him (a nod doesn't shake it)
const LOST := 0.15            ## seconds it takes to go once he is out of the picture
const JUMP := 0.08            ## he can't go this far across the screen in a frame: it's a cut

var bars := 0.0               ## how much of the screen's height is black at the top, and as much at the bottom (Cinematic)
var _box: PanelContainer
var _name: Label
var _words: Label
var _line: Speech
var _up := -1                 ## which of the shot's lines is showing
var _for: CineShot
var _tip := Vector2.ZERO      ## where he is on the screen
var _low := false
var _at := Vector2.ZERO       ## the box's corner
var _off := Vector2.ZERO      ## how far it is from where it would hang: a cut doesn't move it
var _placed := false
var _there := 1.0             ## 0: he is out of the picture, and the box with him
var _was := 0.0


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
	_words = UITheme.label("", WORDS_PX)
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


## Who it says is talking: "Cpl. Soi", as a fight's boxes write it.
static func named(t: Dictionary) -> String:
	if t.is_empty():
		return ""
	if t.has("title"):
		return String(t.title)
	var info := Cast.info(String(t.get("cast", t.get("id", ""))))
	return String(info.get("short", Ranks.called(t)))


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
	if e.has("till"):
		stay = minf(stay, float(e.till) - float(e.at))
	if t >= stay:
		_box.hide()
		return
	var n := _line.at(t)
	_words.visible_characters = n if n < _line.plain.length() else -1
	var dt := maxf(time - _was, 0.0)
	_was = time
	_box.reset_size()
	_place(shot, e, picture, dt)
	_box.modulate.a = clampf(minf(t / 0.12, (stay - t) / 0.25), 0.0, 1.0) * _there
	_box.visible = _placed
	_box.queue_redraw()


## Over him, or low in the picture, always clear of the black bars. Over him it
## goes where he goes, softly; low down it stays where it began. At a cut it
## doesn't move.
func _place(shot: CineShot, e: Dictionary, picture: Vector2, dt: float) -> void:
	var point: Vector3 = (e.point as Callable).call()
	var seen := not shot.cam.is_position_behind(point)
	var tip := _tip
	if seen:
		tip = shot.cam.unproject_position(point) * (size / picture)
		seen = tip.x > 0.0 and tip.x < size.x and absf(tip.y - size.y * 0.5) < size.y
	var s := _box.size
	var top := size.y * bars + EDGE
	var foot := maxf(top, size.y * (1.0 - bars) - EDGE - s.y)
	if not _placed:
		_low = bool(e.get("low", tip.y - OVER - s.y < top))
		_there = 1.0 if seen else 0.0
	_there = move_toward(_there, 1.0 if seen else 0.0, dt / LOST)
	if not seen:
		return
	var room := Rect2(EDGE, top, maxf(size.x - s.x - EDGE * 2.0, 0.0), foot - top)
	var to := Vector2(tip.x - s.x * 0.5 + float(e.get("aside", 0.0)), foot if _low else tip.y - OVER - s.y).clamp(room.position, room.end)
	if not _placed:
		_placed = true
		_at = to
		_off = Vector2.ZERO
	elif not _low:
		if absf(tip.x - _tip.x) + absf(tip.y - _tip.y) > size.x * JUMP:
			_off = _at - to
		_at = _at.lerp(to + _off, 1.0 - exp(-dt * FOLLOWS)).clamp(room.position, room.end)
	_tip = tip
	_box.position = _at.round()


func _start(e: Dictionary) -> void:
	var by: Dictionary = e.get("by", {})
	var radio := bool(e.get("radio", false))
	var id := String(by.get("cast", by.get("id", "")))
	var who := "" if by.is_empty() else String(by.get("voice", "")) if by.has("voice") else Voice.of(by)
	_name.text = ("%s  ·  on the comm" % named(by) if not by.is_empty() else "On the comm") if radio else named(by)
	_name.visible = _name.text != ""
	_name.add_theme_color_override("font_color", Color(String(Cast.info(id).get("col", "bfe6ff"))).lerp(UITheme.TEXT, 0.25))
	var how := {"cps": CPS, "radio": radio}
	if e.has("most"):
		how["max"] = float(e.most)
	_line = Speech.new(who, String(e.text), how)
	_words.text = in_rows(_line.plain, _words.get_theme_font("font"), float(e.get("wide", WIDE)))
	_words.visible_characters = 0
	_box.modulate.a = 0.0
	_placed = false


## The words in as few rows as go into `wide`, all of them about as long: the
## spaces at their ends become line breaks.
static func in_rows(text: String, font: Font, wide: float) -> String:
	var out := PackedStringArray()
	for part in text.split("\n"):
		var words := part.split(" ")
		var most := _rows(words, font, wide)
		# (the narrowest that takes no more rows than that)
		var from := wide * 0.4
		var to := wide
		while most.size() > 1 and to - from > 4.0:
			var mid := (from + to) * 0.5
			var rows := _rows(words, font, mid)
			if rows.size() > most.size():
				from = mid
			else:
				to = mid
				most = rows
		out.append("\n".join(most))
	return "\n".join(out)


static func _rows(words: PackedStringArray, font: Font, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	for w in words:
		if not out.is_empty() and font.get_string_size(out[-1] + " " + w, HORIZONTAL_ALIGNMENT_LEFT, -1, WORDS_PX).x <= wide:
			out[-1] += " " + w
		else:
			out.append(w)
	return out


## The little point on its edge, at whoever is talking (none when he is beside
## it).
func _draw_tip() -> void:
	var s := _box.size
	var to := _tip - _box.position
	if (to.y > -4.0) if _low else (to.y < s.y + 4.0):
		return
	var y := 0.0 if _low else s.y
	var out := -1.0 if _low else 1.0
	var x := clampf(to.x, 26.0, maxf(26.0, s.x - 26.0))
	var lean := clampf((to.x - x) / absf(to.y - y), -1.0, 1.0)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y - out), Vector2(x + 8, y - out), Vector2(x + lean * 10.0, y + out * 10.0)]), UITheme.LINE)
	_box.draw_colored_polygon(PackedVector2Array([Vector2(x - 5.5, y - out * 2.5), Vector2(x + 5.5, y - out * 2.5), Vector2(x + lean * 6.5, y + out * 6.5)]), Color(UITheme.PANEL, 1.0))
