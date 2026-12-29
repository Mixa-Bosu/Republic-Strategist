extends Control
## Hunker's call: the decision Sgt Hunker radios in during a space battle,
## played as a transmission in the same chunky box as the story dialogue and the
## brig: his live portrait on the left, the line typed out, your choices in
## boxes with what each one does, and the time you have left. The battle keeps
## running behind it.
## Keys: Up/Down (or W/S) pick, Enter/Space confirms, 1-3 pick directly,
## Esc puts it off (he waits until the clock runs out, then takes the safe
## choice himself).

const HK := preload("res://scripts/space/hunker_calls.gd")
const WIDTH := 900.0
const KEYS_ASK := "↑ ↓: choose   ·   Enter: answer   ·   Esc: later"
const KEYS_DONE := "Enter: close"

var key := ""                # the battle
var _speaker := ""
var _stage := "ask"          # "ask" or "done" (his reply)
var _opts: Array = []        # [{label, sub, off}]
var _pick := 0
var _line: Speech      # what is being said: types it, stops for breath, hums
var _call_at := -1.0         # which call the options were built for

var _box: PanelContainer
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

	_box = PanelContainer.new()
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 24
	_box.offset_right = 24 + WIDTH
	_box.offset_top = -34
	_box.offset_bottom = -34
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN   # (its foot stays put)
	_box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 16))
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)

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
	_head = UITheme.label("◉ Incoming transmission", 14, UITheme.GOLD)
	col.add_child(_head)
	_name = UITheme.label("", 24, UITheme.ORANGE)
	_name.add_theme_font_override("font", UITheme.kfont())
	col.add_child(_name)
	_sub = UITheme.label("", 14, UITheme.MUTED)
	_sub.clip_text = true
	col.add_child(_sub)
	col.add_child(UITheme.rule())
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size.y = 70
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL      # (the answers stand at the foot)
	_text.add_theme_font_size_override("normal_font_size", 17)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_line.finish())
	col.add_child(_text)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 5)
	col.add_child(_list)
	_keys = UITheme.label(KEYS_ASK, 13, Color(UITheme.MUTED, 0.85))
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
	return true


func close() -> void:
	hide()
	_box.custom_minimum_size.y = 0.0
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
		if who == "" and not Cast.gone(id):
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
		var sub: String = String(o.get("sub", ""))
		if o.get("def", false):
			sub += "  (default)"
		var b := AnswerRow.make(i + 1 if _stage == "ask" else 0, String(o.label), sub, String(o.get("off", "")), "" if _stage == "ask" else "right")
		b.mouse_entered.connect(func():
			_pick = i
			_mark())
		b.pressed.connect(func(): _choose(i))
		_list.add_child(b)
	_mark()


func _mark() -> void:
	for i in _list.get_child_count():
		(_list.get_child(i) as AnswerRow).mark(i == _pick)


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
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_click")
	var label: String = String(_opts[i].label)
	var say: String = Game.space.answer_call(b, i)
	_answer(say, "Your call: %s" % label.replace("\"", ""))


## His reply once it's decided.
func _answer(line: String, note: String) -> void:
	_stage = "done"
	_box.custom_minimum_size.y = _box.size.y      # (or it drops as the answers go)
	_keys.text = KEYS_DONE
	_sub.text = note
	_say(line)
	_opts = [{"label": "Close", "sub": ""}]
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
