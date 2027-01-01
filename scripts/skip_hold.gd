class_name SkipHold
extends Control
## Hold to skip: an icon in a ring, which fills for as long as you hold the
## space bar, or the mouse button on it. Let go before it's full and it runs
## empty again, so nothing is skipped by a stray click.
##
##     var s := SkipHold.new()          # in a story: a pane with a button's face
##     var s := SkipHold.new(true)      # over a film: no pane, and any key or
##                                      # mouse button anywhere counts
##     s.skipped.connect(...)
##     if s.feed(event): get_viewport().set_input_as_handled()   # in the owner's _input
##
## It hangs by its right edge: put the anchors and offset_right, offset_top.

signal skipped

const SIZE := Vector2(138, 44)
const RING := 15.5             ## the ring's radius
const TAP := 0.13              ## seconds a press lasts before the ring begins to fill: a tap never lights it
const EMPTIES := 0.22          ## seconds a full ring takes to run empty
## Seconds you hold it. A game without a screen (a test) has nobody to hold
## it: there a press is enough.
static var secs := 0.9 if DisplayServer.get_name() != "headless" else 0.0

var film := false              ## any key or mouse button counts, wherever the mouse is
var _held: Variant = null      # what you hold: [kind, which]
var _for := 0.0                # seconds
var _full := 0.0               # how much of the ring is lit, 0 to 1
var _hot := 0.0                # the mouse is over it, 0 to 1
var _done := false
var _icon: Texture2D
var _pane: StyleBox


func _init(in_film := false) -> void:
	film = in_film
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE if film else Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if film else Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	_icon = UITheme.line_tex("skip")
	_pane = null if film else UITheme.btn_box()
	visibility_changed.connect(let_go)


## Its right top corner (or right bottom corner) stands so far from that
## corner of the screen.
func corner(bottom: bool, off: Vector2) -> SkipHold:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0 if bottom else 0.0
	anchor_bottom = anchor_top
	offset_right = -off.x
	offset_left = -off.x - SIZE.x
	offset_top = -off.y - SIZE.y if bottom else off.y
	offset_bottom = offset_top + SIZE.y
	return self


## A key or a button goes down or up. True: it's ours, nobody else should have
## it (in a story the space bar also turns the page, so there it's never ours).
func feed(event: InputEvent) -> bool:
	var what: Array = []
	if event is InputEventKey:
		if event.keycode >= KEY_F1 and event.keycode <= KEY_F12:
			return false
		if event.echo:
			return film
		what = ["key", event.keycode]
		if not film and event.keycode != KEY_SPACE:
			return false
	elif event is InputEventMouseButton:
		if event.button_index > MOUSE_BUTTON_MIDDLE:
			return film
		what = ["mouse", event.button_index]
		if not film:
			return false              # (its own _gui_input has those)
	elif event is InputEventJoypadButton:
		what = ["pad", event.button_index]
	else:
		return false
	if event.is_pressed():
		_press(what)
	elif _held != null and _held == what:
		let_go()
	return film


func _gui_input(event: InputEvent) -> void:
	if film or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if event.pressed:
		_press(["mouse", MOUSE_BUTTON_LEFT])
	elif _held != null and _held[0] == "mouse":
		let_go()


func _press(what: Array) -> void:
	if _done or not is_visible_in_tree():
		return
	_held = what
	_for = 0.0
	if secs <= 0.0:
		_skip()


func let_go() -> void:
	_held = null
	_for = 0.0
	if not is_visible_in_tree():
		_full = 0.0
		_done = false


## Ready for the next scene.
func reset() -> void:
	_held = null
	_for = 0.0
	_full = 0.0
	_done = false
	queue_redraw()


func _skip() -> void:
	_done = true
	_held = null
	_full = 1.0
	queue_redraw()
	if not film:
		_done = false         # (a story can go on behind it: to the choice it must not pass)
	skipped.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		let_go()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var was := Vector2(_full, _hot)
	var dt := minf(delta, 0.1)
	if _held != null:
		_for += dt
		_full = clampf((_for - TAP) / maxf(secs - TAP, 0.01), _full if _for < TAP else 0.0, 1.0)
		if _for >= secs:
			_skip()
	elif not _done:
		_full = move_toward(_full, 0.0, dt / EMPTIES)
	_hot = move_toward(_hot, 1.0 if not film and get_global_rect().has_point(get_global_mouse_position()) else 0.0, dt / 0.12)
	if Vector2(_full, _hot) != was:
		queue_redraw()


func _draw() -> void:
	var lit := maxf(_hot * 0.6, minf(1.0, _full * 4.0))
	if _pane != null:
		var box: StyleBoxFlat = _pane
		box.bg_color = Color(UITheme.BLUE_DEEP, 0.72).lerp(Color(0.13, 0.46, 0.68, 0.88), lit)
		box.border_color = UITheme.BLUE.lerp(Color("d8f3ff"), lit)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
	var mid := Vector2(size.x - RING - 9.0, size.y * 0.5)
	var ink := UITheme.LINE.lerp(Color.WHITE, lit)
	draw_circle(mid, RING, Color(UITheme.BG, 0.55), true, -1.0, true)
	draw_arc(mid, RING, 0.0, TAU, 48, Color(UITheme.LINE, 0.4), 2.0, true)
	if _full > 0.0:
		draw_circle(mid, RING * _full, Color(UITheme.BLUE, 0.28), true, -1.0, true)
		draw_arc(mid, RING, -PI * 0.5, -PI * 0.5 + TAU * _full, 48, Color.WHITE, 3.5, true)
	var px := 17.0
	draw_texture_rect(_icon, Rect2(mid - Vector2(px, px) * 0.5, Vector2(px, px)), false, ink)
	# The words, right up to the ring.
	var to := mid.x - RING - 9.0
	_word("Skip", to, size.y * 0.5 - 1.0, 17, UITheme.font(600), Color(UITheme.TEXT, 1.0))
	_word("Hold Space", to, size.y * 0.5 + 13.0, 12, UITheme.font(500), UITheme.MUTED.lerp(Color.WHITE, lit * 0.7))


func _word(text: String, to: float, foot: float, px: int, font: Font, col: Color) -> void:
	var at := Vector2(to - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, foot).round()
	if film:
		draw_string(font, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
