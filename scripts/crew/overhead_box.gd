class_name OverheadBox
extends Sprite3D
## A small dialogue box over a clone's head, in the room itself: like the one
## when you speak to him, but in 3D, smaller and without his portrait. It turns
## to face you, its letters come one by one with his hum (Speech), and it stays
## easy to read from about a metre to six; further off it's only "...", so you
## know somebody is talking.

const PX := 0.00125          # metres a pixel (the box is drawn at twice its size)
const SIZE := Vector2i(400, 200)
const WIDE := 300.0          # a line of words is no longer than this
const NEAR := 6.0            # readable up to here
const FAR := 13.0            # and seen up to here
const CLOSE := 0.8           # it doesn't look any bigger from nearer than from there
const STEEP := 0.38          # how far up you'd have to look for the foot of it, at most (up for each metre away)
const LOWER := 0.09          # and how far down it comes for that, at most
const HOLD := 1.7            # seconds it stays once he's said it
const CPS := 30.0
const LETTERS := 21          # the size of his words

var rig: Node3D               # whose it is
var line: Speech
var t := 0.0
var over := true              # nothing to say
var tall := 1.85
var spot := Vector3.INF       # where it hangs, for a man who isn't upright
var pinned := false           # he's out of your sight, and it hangs at the edge of it (PlayerCopilot)
var small := 1.0              # of its size (you look closer at the card table, and it would grow: PlayerCards)
var _text := ""
var _dots := false
var _aloud := false           # he's saying it now: his head goes with it (CrewFlow)
var _root: Control
var _box: PanelContainer
var _look: SpeechShape
var _name: Label
var _words: Label
var _view: SubViewport


func _init() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.size = SIZE * 2
	_view.size_2d_override = SIZE
	_view.size_2d_override_stretch = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_root = Control.new()
	_root.size = SIZE
	_view.add_child(_root)
	var box := PanelContainer.new()
	_look = UITheme.speech_box(11)
	box.add_theme_stylebox_override("panel", _look)
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -22
	box.offset_top = -22
	_root.add_child(box)
	_box = box
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	_name = UITheme.title("", 15)
	col.add_child(_name)
	_words = UITheme.label("", LETTERS, UITheme.TEXT, true)
	_words.add_theme_font_override("font", UITheme.font(600))      # (no theme reaches a picture of its own)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	col.add_child(_words)
	box.resized.connect(_point)
	texture = _view.get_texture()
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	offset = Vector2(0, SIZE.y - 14)     # the point's end is this node
	render_priority = 10
	layers = 1 | 16 | 32 | 1 << (RangeRoom.LAYER - 1) | 1 << (BrigRoom.LAYER - 1) | 1 << (MemorialRoom.LAYER - 1)
	visible = false


## He says a line. `who` is his id in Cast (and his voice).
func say(his: Node3D, who: String, text: String, high := 1.85) -> void:
	hush()
	rig = his
	tall = high
	spot = Vector3.INF
	pinned = false
	small = 1.0
	t = 0.0
	over = false
	var info := Cast.info(who)
	_name.text = Cast.short_of(who)
	_name.add_theme_color_override("font_color", Color(String(info.get("col", "eefaff"))).lerp(UITheme.TEXT, 0.25))
	line = Speech.new(who, text, {"cps": CPS, "at": his})
	_text = line.plain
	_dots = false
	_fill()
	_say_on(true)
	modulate.a = 0.0


## It grows both ways from the middle, so he's always under the middle of it. At
## the edge of your sight there is nobody under it.
func _point() -> void:
	if pinned:
		_look.blunt(_box)
	else:
		_look.point_at(SpeechShape.DOWN, Vector2(_box.size.x * 0.5, 999.0), _box)


func _say_on(yes: bool) -> void:
	if yes != _aloud and is_instance_valid(rig) and rig is TrooperRig and (rig as TrooperRig).flow != null:
		(rig as TrooperRig).flow.talking = yes
	_aloud = yes


func hush() -> void:
	_say_on(false)
	if line != null:
		line.stop()
	line = null
	over = true
	visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _fill() -> void:
	_name.visible = not _dots
	_words.text = "..." if _dots else _text
	var f := _words.get_theme_font("font")
	var w := f.get_multiline_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x + 4.0
	# (two even rows rather than a long one and a single word)
	_words.custom_minimum_size.x = w if w <= WIDE else clampf(w * 0.56, 170.0, WIDE)


## One frame. `eye` is where you look from, `clear` that he's in the room
## you're in, so nothing but a door frame could cut the box.
func tick(delta: float, eye: Vector3, clear: bool) -> void:
	if over:
		return
	if rig == null or not is_instance_valid(rig):
		hush()
		return
	t += delta
	_say_on(t < line.total)
	var n := line.at(t)
	var stay := line.total + HOLD + minf(1.0, _text.length() * 0.012)
	if t >= stay:
		hush()
		return
	var head := rig.global_position + Vector3(0, tall + 0.05, 0) if spot == Vector3.INF else spot
	var far := eye.distance_to(head)
	visible = rig.is_visible_in_tree() and far < FAR
	if not visible:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_point()
	var dots := far > (NEAR + 0.4 if not _dots else NEAR)
	if dots != _dots:
		_dots = dots
		_fill()
	_words.visible_characters = 1 + int(t * 2.5) % 3 if _dots else (n if n < _text.length() else -1)
	no_depth_test = clear
	# (right before you, it comes down to his helmet: it would hang out of your sight)
	var up := Vector2(head.x - eye.x, head.z - eye.z).length() * STEEP
	if spot == Vector3.INF:
		head.y = clampf(eye.y + up, head.y - LOWER, head.y)
	global_position = head
	pixel_size = PX * 1.75 * clampf(far, CLOSE, NEAR) / 2.5 * small
	modulate.a = clampf(minf(t / 0.15, (stay - t) / 0.25), 0.0, 1.0)


## All the words are out (he may still be holding the box up).
func said() -> bool:
	return over or t >= line.total


## Where his words are on the screen.
func on_screen(cam: Camera3D) -> Rect2:
	if not visible or cam.is_position_behind(global_position):
		return Rect2()
	var p := cam.unproject_position(global_position)
	var k := p.distance_to(cam.unproject_position(global_position + cam.global_basis.y * pixel_size * 2.0))
	return Rect2(p - Vector2(_box.size.x * 0.5, _box.size.y + 15.0) * k, _box.size * k)
