class_name LiveBox
extends Control
## What somebody says in a scene that plays in real time (LiveStage), in a
## small box over his head: the look of the ones the crew talk in aboard
## (OverheadBox). It's drawn on the screen and not in the room, so you can read
## it from a camera in the far corner as well as from a step away, and when he
## is out of the picture it stays at the edge he's behind.

const WIDE := 340.0
const EDGE := 16.0
const OVER := 13.0           # how far over the point it hangs
const HOLD := 1.15           # seconds a line stays once he's said it ...
const HOLD_LETTER := 0.013   # ... and this much more for every letter
const CPS := 32.0

var man: LiveMan             # whose it is
var line: Speech
var t := 0.0                 # seconds since all his words are out
var over := true
var stays := 0.0
var on_air := false          # he's a hologram: it sounds like one
var hold := 1.0              # how much of that he takes ([pace])
var _box: PanelContainer
var _name: Label
var _words: Label
var _tip := Vector2.ZERO
var _at := Vector2.INF       # where it is now: it glides after him
var _fade := 0.0
var _off := false            # he's out of the picture
var _tall := 1.98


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
	col.add_child(_words)
	draw.connect(_draw_tip)
	visible = false


func say(his: LiveMan, voice: String, shown: String, colour: Color, text: String, high := 1.98) -> void:
	hush()
	man = his
	_tall = high
	_name.text = shown
	_name.visible = shown != ""
	_name.add_theme_color_override("font_color", colour.lerp(UITheme.TEXT, 0.25))
	line = Speech.type_out(_words, voice, text, {"cps": CPS, "at": his.rig, "unit": 14.0, "radio": on_air})
	_words.text = line.plain
	_words.visible_characters = 0
	stays = HOLD + line.plain.length() * HOLD_LETTER
	var f := _words.get_theme_font("font")
	var w := f.get_multiline_string_size(line.plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 6.0
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 200.0, WIDE)
	t = 0.0
	over = false
	_at = Vector2.INF
	_fade = 0.0
	visible = true


func typing() -> bool:
	return not over and line != null and line.typing()


## A click: all his words at once, and another one moves on.
func hurry() -> void:
	if typing():
		line.finish()
	else:
		t = stays


func hush() -> void:
	if line != null:
		line.stop()
	line = null
	over = true
	visible = false


## One frame. `cam` looks into the place, `shown` is how big its picture is
## on the screen.
func tick(delta: float, cam: Camera3D, shown: Vector2, picture: Vector2) -> void:
	if over:
		if visible:
			_fade = move_toward(_fade, 0.0, delta / 0.2)
			modulate.a = _fade
			visible = _fade > 0.0
		return
	if man == null or man.rig == null or not is_instance_valid(man.rig):
		hush()
		return
	if line.typing():
		line.tick(delta)
	else:
		t += delta
	_fade = move_toward(_fade, 1.0, delta / 0.14)
	modulate.a = _fade
	var head := man.rig.global_position + Vector3(0, _tall, 0)
	var on := cam.global_transform.affine_inverse() * head
	var behind := on.z > -0.15
	var p := cam.unproject_position(head) * shown / picture
	if behind:
		# (over the edge he's nearest to, low down)
		p = Vector2(shown.x + 400.0 if on.x > 0.0 else -400.0, shown.y * 0.5)
	_box.reset_size()
	var s := _box.size
	var to := Vector2(clampf(p.x - s.x * 0.5, EDGE, maxf(EDGE, shown.x - s.x - EDGE)),
		clampf(p.y - OVER - s.y, 62.0, maxf(62.0, shown.y - s.y - 90.0)))
	_off = behind or p.x < -20.0 or p.x > shown.x + 20.0 or p.y < 30.0
	_at = to if _at == Vector2.INF or _at.distance_to(to) > 260.0 else _at.lerp(to, 1.0 - exp(-16.0 * delta))
	_box.position = _at.round()
	_tip = p
	queue_redraw()


## Is he done, and has it been up long enough to read?
func done() -> bool:
	return over or (not typing() and t >= stays * hold)


## The little point under it, at whoever is talking. At the edge it points
## out of the picture, his way.
func _draw_tip() -> void:
	if _box.size.x < 20.0:
		return
	var r := Rect2(_box.position, _box.size)
	if _off:
		var left := _tip.x < r.get_center().x
		var x := r.position.x if left else r.end.x
		var d := -1.0 if left else 1.0
		var y := r.get_center().y
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 9), Vector2(x, y + 9), Vector2(x + 12.0 * d, y)]), UITheme.LINE)
		return
	var x := clampf(_tip.x, r.position.x + 18.0, r.end.x - 18.0)
	var y := r.end.y - 1.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x + 9, y), Vector2(x, y + 13)]), UITheme.LINE)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6.5, y - 1.5), Vector2(x + 6.5, y - 1.5), Vector2(x, y + 9.5)]), Color(UITheme.PANEL, 1.0))
