class_name TransmissionPanel
extends Control
## XCOM 2-style transmissions: one of your team radios in at the top of the
## screen with their portrait on the right. Only shows while you're zoomed in on
## the holotable; anything said while you're zoomed out waits (for a little
## while) until you zoom back in.
## Click one to fly the camera to where it happened; "force" lines (your own
## orders) play even zoomed out; catch-up lines never go stale.

signal clicked(pid: String)
signal speaker_clicked(who: String)   # e.g. a High Command call: click to answer it

## The radio key-up before someone talks: slow and long, with static under the
## whole transmission.
## The big news is heard before it is read: instead of the radio's beep.
const NEWS := {
	"launch": "warn_attack", "counter": "warn_attack", "ambush": "warn_attack",
	"built": "build_done", "room_ready": "build_done", "orbital_ready": "build_done", "new_ship": "build_done", "ship_repaired": "build_done",
	"research_done": "research_done", "class_open": "research_done",
	"captured": "world_won", "captured_core": "world_won", "freed": "world_won",
	"lost": "world_lost",
}
const STATIC := "radio_static"
const STATIC_DB := -38.0

const MAX_WAIT_MS := 120000     # older than this when its turn comes: dropped
const MAX_QUEUE := 6
const WIDTH := 540.0
const LONGEST := 7.0            # seconds: a long message is said faster than this would take

var can_show := Callable()      # -> bool: is the map zoomed in and on screen?
var can_force := Callable()     # -> bool: is the map on screen at all?
var waits := Callable()         # -> bool: is somebody showing you something? (the next one waits)

var _queue: Array = []          # {who, text, made, pid, force, keep}
var _state := "idle"            # idle, in, hold, out
var _hold := 0.0
var _shown := 0.0
var _cur := {}
var _box: PanelContainer
var _text: RichTextLabel
var _head: Label
var _dot: ColorRect
var _pic_slot: PanelContainer
var _name: Label
var _tw: Tween
var _line: Speech      # what is being said: types it, stops for breath, hums
var _view: Label
var _static: AudioStreamPlayer
var _stw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1
	anchor_right = 1
	_place(0.0)
	offset_top = 96
	offset_bottom = 96 + 128
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(row)
	add_child(row)
	# The message: a dark see-through box with a steel-blue frame.
	_box = PanelContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.gui_input.connect(_box_input)
	var st := UITheme.speech_box(12, Color(UITheme.PANEL, 0.88), Color(UITheme.LINE, 0.8))
	_box.add_theme_stylebox_override("panel", st)
	_box.resized.connect(func(): st.point_at(SpeechShape.RIGHT, Vector2(_box.size.x + 99.0, 44.0), _box))
	row.add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 6)
	hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hr)
	_dot = ColorRect.new()
	_dot.custom_minimum_size = Vector2(8, 8)
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dot.color = UITheme.GOLD
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hr.add_child(_dot)
	_head = UITheme.label("Incoming transmission", 13, UITheme.ORANGE)
	_head.add_theme_font_override("font", UITheme.kfont())
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(_head)
	_view = UITheme.label("▸ View", 13, UITheme.BLUE)
	_view.add_theme_font_override("font", UITheme.kfont())
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hr.add_child(_view)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("normal_font_size", 17)
	_text.add_theme_color_override("default_color", UITheme.TEXT)
	col.add_child(_text)
	# The speaker: portrait with a name plate under it.
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 0)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(right)
	_pic_slot = PanelContainer.new()
	_pic_slot.custom_minimum_size = Vector2(96, 96)
	_pic_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic_slot.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.9), 0, 0))
	right.add_child(_pic_slot)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.9), 0, 3))
	right.add_child(plate)
	_name = UITheme.label("", 14, UITheme.TEXT)
	_name.add_theme_font_override("font", UITheme.kfont())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(_name)
	modulate.a = 0.0
	visible = false
	# Faint open-channel static while someone's on the radio (loops).
	_static = AudioStreamPlayer.new()
	_static.stream = Sfx.stream(STATIC)
	_static.volume_db = -60.0
	add_child(_static)


## Static fades in under a transmission and out after it.
func _static_to(db: float, t: float) -> void:
	if _static == null or _static.stream == null:
		return
	if _stw:
		_stw.kill()
	if db > -50.0:
		if Sfx.muted:
			return
		if not _static.playing:
			_static.volume_db = -60.0
			_static.play(randf() * 3.0)
	elif not _static.playing:
		return
	_stw = create_tween()
	_stw.tween_property(_static, "volume_db", db, t)
	if db <= -50.0:
		_stw.tween_callback(_static.stop)


## Queue a line. who = a story clone id, or "" for plain fleet comms.
## pid = the world it's about (click to fly there). force: play even when
## zoomed out (answers to your own orders). keep: never goes stale.
## chan: the regiment whose channel it is about (Contacts), "" = none.
## kind: what happened (Transmissions.LINES): the big ones have a sound of their own.
func push(who: String, text: String, pid := "", force := false, keep := false, chan := "", kind := "") -> void:
	var e := {"kind": kind, "who": who, "text": text, "made": Time.get_ticks_msec(), "pid": pid, "force": force, "keep": keep, "chan": chan}
	if force:
		# Your own orders get answered first.
		var at := 0
		while at < _queue.size() and _queue[at].get("force", false):
			at += 1
		_queue.insert(at, e)
	else:
		_queue.append(e)
	var cap := MAX_QUEUE + _queue.filter(func(q): return q.get("keep", false)).size()
	while _queue.size() > cap:
		var drop := -1
		for i in _queue.size():
			if not _queue[i].get("keep", false) and not _queue[i].get("force", false):
				drop = i
				break
		_queue.remove_at(maxi(drop, 0))


## Who's talking right now ("" when quiet), and what about. For tests.
func current() -> Dictionary:
	return _cur if _state in ["in", "hold"] else {}


## In the middle of a line?
func talking() -> bool:
	return _state == "in"


func queued() -> int:
	return _queue.size()


func busy() -> bool:
	return _state != "idle" or not _queue.is_empty()


func _ok(e: Dictionary = {}) -> bool:
	if e.get("force", false) and can_force.is_valid():
		return can_force.call()
	return can_show.call() if can_show.is_valid() else is_visible_in_tree()


## Clicked: fly to where it happened, and let the next one through.
func _box_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if _state not in ["in", "hold"]:
		return
	accept_event()
	var pid := String(_cur.get("pid", ""))
	if pid != "":
		clicked.emit(pid)
	speaker_clicked.emit(String(_cur.get("who", "")))
	if _state == "in":
		# First click finishes the typing; the next one moves on.
		if _tw:
			_tw.kill()
		_line.finish()
		_state = "hold"
		_hold = 2.0
		if pid == "":
			return
	_out(0.15)


func _process(delta: float) -> void:
	_dot.modulate.a = 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 260.0))
	match _state:
		"idle":
			if _queue.is_empty() or not _ok(_queue[0]) or waits.is_valid() and waits.call():
				return
			var e: Dictionary = _queue.pop_front()
			if not e.get("keep", false) and not e.get("force", false) and Time.get_ticks_msec() - int(e.made) > MAX_WAIT_MS:
				return   # stale: it's in the intel console anyway
			_show(e)
		"in", "hold":
			_shown += delta
			if not _ok(_cur):
				# Zoomed out mid-sentence: put it back if it barely started.
				if _shown < 1.2:
					_queue.push_front(_cur)
				_out(0.12, false)
				return
			if _state == "in":
				if _shown > 0.15 and not _line.tick(delta):
					_state = "hold"
					# Shorter when more messages are waiting behind this one.
					_hold = (2.4 + _line.plain.length() * 0.024) * (0.6 if _queue.size() >= 2 else 1.0)
				return
			_hold -= delta
			if _hold <= 0.0:
				_out(0.3)


func _show(e: Dictionary) -> void:
	_cur = e
	_state = "in"
	_shown = 0.0
	var who: String = e.who
	for c in _pic_slot.get_children():
		c.queue_free()
	if who != "" and not Cast.info(who).is_empty():
		var info := Cast.info(who)
		var pic := CastPortrait.make(who, 96, true)
		_pic_slot.add_child(pic)
		var scan := _Scanlines.new()
		_pic_slot.add_child(scan)
		_name.text = String(info.get("short", info.get("name", who)))
		_name.add_theme_color_override("font_color", Color(info.get("col", "e4e9f0")))
	else:
		_pic_slot.add_child(_CommsIcon.new())
		_name.text = Transmissions.COMMS.name
		_name.add_theme_color_override("font_color", Color(Transmissions.COMMS.col))
	_line = Speech.type_out(_text, who if who != "" else "comms", e.text, {"radio": true, "max": LONGEST})
	_view.visible = String(e.get("pid", "")) != ""
	_box.tooltip_text = "Click to fly there." if _view.visible else ""
	visible = true
	_place(36.0)
	Sfx.play(String(NEWS.get(String(e.get("kind", "")), "call_in")), -3.0)
	_static_to(STATIC_DB, 0.6)
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_tw.tween_method(_place, 36.0, 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Sits left of the side panel; dx slides it in from the right.
func _place(dx: float) -> void:
	offset_right = -350.0 + dx
	offset_left = offset_right - WIDTH


## Another campaign: whatever was still to be said belongs to the last one.
func clear() -> void:
	_queue.clear()
	if _state in ["in", "hold"]:
		_out(0.1, false)


func _out(t: float, signs_off := true) -> void:
	_state = "out"
	if signs_off:
		Sfx.play("call_out", -3.0)
	if _line != null:
		_line.stop()
	_static_to(-60.0, maxf(t, 0.5))
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, t)
	_tw.tween_callback(func():
		visible = false
		for c in _pic_slot.get_children():
			c.queue_free()
		_state = "idle")


## Faint holo scanlines over the portrait, with one bright line rolling down.
class _Scanlines extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.3, 0.7, 1.0, 0.07), 1.0)
			y += 3.0
		var roll := fmod(Time.get_ticks_msec() / 22.0, size.y + 20.0) - 10.0
		draw_rect(Rect2(0, roll, size.x, 2), Color(0.5, 0.85, 1.0, 0.12))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.5, 0.9, 0.06))


## No one left to talk: a plain comms symbol instead of a face.
class _CommsIcon extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, 14)
		var col := Color("7fd4ff")
		draw_circle(c, 5.0, col)
		var t := Time.get_ticks_msec() / 400.0
		for k in 3:
			var a := 0.4 + 0.6 * absf(sin(t - k * 0.6))
			draw_arc(c, 14.0 + k * 10.0, -PI * 0.8, -PI * 0.2, 16, Color(col, a), 2.0)
