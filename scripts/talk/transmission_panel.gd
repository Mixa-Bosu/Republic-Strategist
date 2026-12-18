class_name TransmissionPanel
extends Control
## XCOM 2-style transmissions (Casper, v0.19): one of your team radios in at
## the top of the screen with their portrait on the right. Only shows while
## you're zoomed in on the holotable; anything said while you're zoomed out
## waits (for a little while) until you zoom back in.

const MAX_WAIT_MS := 120000     # older than this when its turn comes: dropped
const MAX_QUEUE := 6
const WIDTH := 540.0

var can_show := Callable()      # -> bool: is the map zoomed in and on screen?

var _queue: Array = []          # {who, text, made}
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
var _blip := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1
	anchor_right = 1
	_place(0.0)
	offset_top = 96
	offset_bottom = 96 + 128
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(row)
	add_child(row)
	# The message: a dark see-through box with a steel-blue frame.
	_box = PanelContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UITheme.frame(Color(0.01, 0.02, 0.04, 0.88), Color(UITheme.LINE, 0.8), 12)
	st.border_width_left = 4
	st.border_color = Color(UITheme.LINE, 0.8)
	_box.add_theme_stylebox_override("panel", st)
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
	_dot.color = UITheme.ORANGE
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hr.add_child(_dot)
	_head = UITheme.label("INCOMING TRANSMISSION", 11, UITheme.ORANGE)
	_head.add_theme_font_override("font", UITheme.kfont())
	hr.add_child(_head)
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
	_pic_slot.add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.05, 0.1, 0.92), Color(UITheme.LINE, 0.9), 0, 0))
	right.add_child(_pic_slot)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UITheme.box(Color(0.01, 0.02, 0.04, 0.95), Color(UITheme.LINE, 0.9), 0, 3))
	right.add_child(plate)
	_name = UITheme.label("", 12, UITheme.TEXT)
	_name.add_theme_font_override("font", UITheme.kfont())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(_name)
	modulate.a = 0.0
	visible = false


## Queue a line. who = a story clone id, or "" for plain fleet comms.
func push(who: String, text: String) -> void:
	_queue.append({"who": who, "text": text, "made": Time.get_ticks_msec()})
	while _queue.size() > MAX_QUEUE:
		_queue.pop_front()


func busy() -> bool:
	return _state != "idle" or not _queue.is_empty()


func _ok() -> bool:
	return can_show.call() if can_show.is_valid() else is_visible_in_tree()


func _process(delta: float) -> void:
	_dot.modulate.a = 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 260.0))
	match _state:
		"idle":
			if _queue.is_empty() or not _ok():
				return
			var e: Dictionary = _queue.pop_front()
			if Time.get_ticks_msec() - int(e.made) > MAX_WAIT_MS:
				return   # stale: it's in the intel console anyway
			_show(e)
		"in", "hold":
			_shown += delta
			if not _ok():
				# Zoomed out mid-sentence: put it back if it barely started.
				if _shown < 1.2:
					_queue.push_front(_cur)
				_out(0.12)
				return
			if _state == "in":
				_type_blips()
				return
			_hold -= delta
			if _hold <= 0.0:
				_out(0.3)


func _show(e: Dictionary) -> void:
	_cur = e
	_state = "in"
	_shown = 0.0
	_blip = 0
	var who: String = e.who
	for c in _pic_slot.get_children():
		c.queue_free()
	if who != "" and not Cast.info(who).is_empty():
		var info := Cast.info(who)
		var pic := CastPortrait.make(who, 96, true)
		_pic_slot.add_child(pic)
		var scan := _Scanlines.new()
		_pic_slot.add_child(scan)
		_name.text = String(info.get("short", info.get("name", who))).to_upper()
		_name.add_theme_color_override("font_color", Color(info.get("col", "e4e9f0")))
	else:
		_pic_slot.add_child(_CommsIcon.new())
		_name.text = Transmissions.COMMS.name
		_name.add_theme_color_override("font_color", Color(Transmissions.COMMS.col))
	_text.text = e.text
	_text.visible_ratio = 0.0
	visible = true
	_place(36.0)
	Sfx.play("console_beeps", -10.0, 0.1)
	if _tw:
		_tw.kill()
	var typing := clampf(e.text.length() * 0.028, 0.5, 2.6)
	_tw = create_tween().set_parallel()
	_tw.tween_property(self, "modulate:a", 1.0, 0.2)
	_tw.tween_method(_place, 36.0, 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_text, "visible_ratio", 1.0, typing).set_delay(0.15)
	_tw.chain().tween_callback(func():
		_state = "hold"
		# Shorter when more messages are waiting behind this one.
		_hold = (2.6 + e.text.length() * 0.035) * (0.6 if _queue.size() >= 2 else 1.0))


## Sits left of the side panel; dx slides it in from the right.
func _place(dx: float) -> void:
	offset_right = -350.0 + dx
	offset_left = offset_right - WIDTH


## A soft blip every few letters while the line types out.
func _type_blips() -> void:
	var shown := int(_text.visible_ratio * _text.get_total_character_count())
	if shown - _blip >= 4:
		_blip = shown
		Sfx.play("text_blip", -4.0, 0.12)


func _out(t: float) -> void:
	_state = "out"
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
