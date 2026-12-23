extends Control
## Hunker's call (Casper, space overhaul part 5): the decision Sgt Hunker
## radios in during a space battle, played as a transmission in the same
## chunky box as the story dialogue and the brig: his live portrait on the
## left, the line typed out, your choices in boxes with what each one does,
## and the time you have left. The battle keeps running behind it.
## Keys: Up/Down (or W/S) pick, Enter/Space confirms, 1-3 pick directly,
## Esc puts it off (he waits until the clock runs out, then takes the safe
## choice himself).

const HK := preload("res://scripts/space/hunker_calls.gd")
const WIDTH := 900.0
const KEYS_ASK := "↑ ↓: choose   ·   Enter: answer   ·   Esc: later"
const KEYS_DONE := "Enter  close"

var key := ""                # the battle
var _speaker := ""
var _stage := "ask"          # "ask" or "done" (his reply)
var _opts: Array = []        # [{label, sub, off}]
var _pick := 0
var _line: Speech      # what is being said: types it, stops for breath, hums (v0.56)
var _call_at := -1.0         # which call the options were built for

var _pic_holder: Control
var _head: Label
var _name: Label
var _sub: Label
var _text: RichTextLabel
var _list: VBoxContainer
var _keys: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.4)
	UITheme.fill(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var box := PanelContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 24
	box.offset_right = 24 + WIDTH
	box.offset_top = -34
	box.offset_bottom = -34
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN   # (its foot stays put, v0.120)
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 16))
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.16, 0.3, 0.5), 8))
	frame.custom_minimum_size = Vector2(236, 236)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(frame)
	_pic_holder = Control.new()
	_pic_holder.custom_minimum_size = Vector2(220, 220)
	frame.add_child(_pic_holder)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	_head = UITheme.label("◉ Incoming transmission", 12, UITheme.GOLD)
	col.add_child(_head)
	_name = UITheme.label("", 24, UITheme.ORANGE)
	_name.add_theme_font_override("font", UITheme.kfont())
	col.add_child(_name)
	_sub = UITheme.label("", 13, UITheme.MUTED)
	_sub.clip_text = true
	col.add_child(_sub)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.BLUE, 0.45)
	rule.custom_minimum_size.y = 2
	col.add_child(rule)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size.y = 70
	_text.add_theme_font_size_override("normal_font_size", 16)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_line.finish())
	col.add_child(_text)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	col.add_child(_list)
	_keys = UITheme.label(KEYS_ASK, 11, Color(UITheme.MUTED, 0.8))
	col.add_child(_keys)


## The first battle with a call waiting ("" if none).
static func waiting_key() -> String:
	for k in Game.battles:
		if Game.battles[k].has("call"):
			return String(k)
	return ""


## Seconds left to answer the call in this battle (0 if none waits).
static func seconds_left(k: String) -> float:
	var b: Dictionary = Game.battles.get(k, {})
	if not b.has("call"):
		return 0.0
	return maxf(0.0, float(b.call.until) - float(b.last)) / maxf(1.0, Game.space.pace_of(b))


static func clock(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]


## Opens on the call waiting in this battle (or any battle if k is "").
## False if nobody is waiting for an answer.
func open(k: String = "") -> bool:
	if k == "" or not Game.battles.get(k, {}).has("call"):
		k = waiting_key()
	var b: Dictionary = Game.battles.get(k, {})
	if not b.has("call"):
		close()
		return false
	key = k
	_stage = "ask"
	_keys.text = KEYS_ASK
	_call_at = float(b.call.at)
	var shown: Dictionary = HK.shown(b.call)
	_set_speaker()
	_head.text = "◉ Incoming transmission  ·  Space battle: %s" % String(b.label)
	_say(String(shown.line))
	_opts = []
	for i in shown.opts.size():
		var o: Dictionary = shown.opts[i]
		_opts.append({"label": o.label, "sub": o.sub, "def": o.def, "off": Game.space.call_problem(b, i)})
	_pick = 0
	_build_opts()
	_tick()
	show()
	move_to_front()
	Sfx.play("radio_b", -10.0)
	return true


func close() -> void:
	hide()
	if _line != null:
		_line.stop()
	for c in _pic_holder.get_children():
		c.queue_free()
	_speaker = ""
	key = ""


## Hunker makes the call; Minks if Hunker has fallen; fleet comms if both have.
func _set_speaker() -> void:
	var who := ""
	for id in ["hunker", "minks"]:
		if who == "" and not Game.cast_dead(id):
			who = id
	if who == _speaker and _pic_holder.get_child_count() > 0:
		return
	_speaker = who
	for c in _pic_holder.get_children():
		c.queue_free()
	if who == "":
		_name.text = String(Transmissions.COMMS.name)
		_name.add_theme_color_override("font_color", Color(String(Transmissions.COMMS.col)))
		return
	var info := Cast.info(who)
	_name.text = String(info.name)
	_name.add_theme_color_override("font_color", Color(info.col))
	_pic_holder.add_child(CastPortrait.make(who, 220, true))


func _say(line: String) -> void:
	_line = Speech.type_out(_text, _speaker if _speaker != "" else "comms", line, {"radio": true})
	Sfx.play("text_blip", -8.0)


func _build_opts() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in _opts.size():
		var o: Dictionary = _opts[i]
		var off: String = String(o.get("off", ""))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46 if String(o.get("sub", "")) != "" else 30
		b.mouse_entered.connect(func():
			_pick = i
			_mark())
		b.pressed.connect(func(): _choose(i))
		var inner := VBoxContainer.new()
		UITheme.fill(inner)
		inner.offset_left = 10
		inner.offset_right = -10
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 0)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		var t := UITheme.label("%d   %s" % [i + 1, o.label] if _stage == "ask" else String(o.label), 15, UITheme.TEXT)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(t)
		var sub: String = String(o.get("sub", ""))
		if off != "":
			sub = off
		elif o.get("def", false):
			sub += "  (default)"
		if sub != "":
			var sl := UITheme.label("      " + sub, 11, Color("ff8a80") if off != "" else UITheme.MUTED)
			sl.clip_text = true
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(sl)
		if off != "":
			b.modulate = Color(1, 1, 1, 0.55)
		_list.add_child(b)
	_mark()


func _mark() -> void:
	for i in _list.get_child_count():
		var b: Button = _list.get_child(i)
		var on := i == _pick
		var box: StyleBox = UITheme.hot_box(Color(UITheme.ORANGE, 0.14), 8) if on else UITheme.btn_box(8)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, box)
		var inner: Node = b.get_child(0)
		if inner.get_child_count() > 0:
			(inner.get_child(0) as Label).add_theme_color_override("font_color", UITheme.GOLD if on else UITheme.TEXT)


func _choose(i: int) -> void:
	if _line != null and _line.typing():
		_line.finish()   # first press finishes the line
		return
	if i < 0 or i >= _opts.size():
		return
	if _stage == "done":
		Sfx.play("ui_click")
		close()
		return
	var b: Dictionary = Game.battles.get(key, {})
	if not b.has("call"):
		_too_late(b)
		return
	if String(_opts[i].get("off", "")) != "":
		Sfx.play("ui_hover", -4.0)
		return
	Sfx.play("ui_click")
	var label: String = String(_opts[i].label)
	var say: String = Game.space.answer_call(b, i)
	_answer(say, "Your call: %s" % label.replace("\"", ""))


## His reply once it's decided.
func _answer(line: String, note: String) -> void:
	_stage = "done"
	_keys.text = KEYS_DONE
	_sub.text = note
	_say(line)
	_opts = [{"label": "▸ Close", "sub": ""}]
	_pick = 0
	_build_opts()


## The clock ran out (or the battle ended) while the box was open.
func _too_late(b: Dictionary) -> void:
	var said: Dictionary = b.get("call_said", {})
	if said.is_empty():
		close()
		return
	_answer(String(said.say), "Time's up. Hunker chose: %s" % String(said.pick))


func _tick() -> void:
	if _stage != "ask":
		return
	var b: Dictionary = Game.battles.get(key, {})
	if not b.has("call") or float(b.call.at) != _call_at:
		_too_late(b)
		return
	var left := seconds_left(key)
	_sub.text = "%s  ·  time left: %s (default: safe choice)" % [String(HK.shown(b.call).title), clock(left)]
	_sub.add_theme_color_override("font_color", Color("ff8a80") if left < 15.0 else UITheme.MUTED)


func _process(delta: float) -> void:
	if not visible:
		return
	if _line != null:
		_line.tick(delta)
	_tick()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	match event.keycode:
		KEY_UP, KEY_W:
			_pick = (_pick - 1 + _opts.size()) % _opts.size()
			_mark()
		KEY_DOWN, KEY_S:
			_pick = (_pick + 1) % _opts.size()
			_mark()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_choose(_pick)
		KEY_ESCAPE:
			close()
		KEY_1, KEY_2, KEY_3:
			var i: int = event.keycode - KEY_1
			if i < _opts.size():
				_pick = i
				_mark()
				_choose(i)
		_:
			return
	get_viewport().set_input_as_handled()
