extends Control
## The brig: a captured Separatist admiral, and what you do with them. It plays
## as a transmission from Lt. Rook in the same chunky box as the story dialogue:
## his live portrait on the left, his name plate, the line typed out, and your
## answers in boxes.
##  * Republic Intelligence: everything about the Separatist world they know
##    best, and a good deal about two more. They never come back.
##  * Ransom through the Hutts: credits now, but they go back to the war and
##    they remember how you beat them.
## Keys: Up/Down (or W/S) pick, Enter/Space confirms, 1-3 pick directly,
## Esc leaves them in the brig for later.

const WIDTH := 900.0

var _id := ""
var _speaker := ""
var _stage := "ask"          # "ask" (choose) or "done" (Rook's answer)
var _keys: Label
const KEYS_ASK := "↑ ↓: choose   ·   Enter: answer   ·   Esc: later"
const KEYS_DONE := "Enter: continue   ·   Esc: close"
var _opts: Array = []        # [{text, sub, act}]
var _pick := 0
var _line: Speech      # what is being said: types it, stops for breath, hums

var _pic_holder: Control
var _name: Label
var _sub: Label
var _text: RichTextLabel
var _list: VBoxContainer


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.45)
	UITheme.fill(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var box := PanelContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 24
	box.offset_right = 24 + WIDTH
	box.offset_top = -404
	box.offset_bottom = -34
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 16))
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)

	# Left: the portrait in a notched frame, like the story dialogue.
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
	col.add_child(UITheme.label("◉ Incoming transmission  ·  Brig", 12, UITheme.GOLD))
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
	_text.custom_minimum_size.y = 74
	_text.add_theme_font_size_override("normal_font_size", 17)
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


## Opens on this prisoner, or the first one still waiting. False if the brig is
## empty.
func open(id := "") -> bool:
	var list: Array = Game.prisoners()
	if list.is_empty():
		close()
		return false
	_id = id if id in list else String(list[0])
	_stage = "ask"
	_keys.text = KEYS_ASK
	var adm: Dictionary = Admirals.by_id(_id)
	var tr: Dictionary = Admirals.TRAITS[adm.trait]
	var ransom: int = Admirals.RANSOM_DROID if adm.droid else Admirals.RANSOM
	_set_speaker()
	_sub.text = "Prisoner: %s  ·  %s  ·  %s%s" % [adm.name, adm.who, tr.name, ("  ·  In the brig: %d more" % (list.size() - 1)) if list.size() > 1 else ""]
	var line := ""
	if _speaker == "rook":
		if adm.droid:
			line = "We pulled %s's memory core out of the wreck, sir. Intelligence can strip it for everything it knows about their worlds. Or the Hutts' slicers will pay %d credits for it and sell it straight back to the Separatists. Your call. You know mine." % [adm.short, ransom]
		else:
			line = "%s is in the brig, sir. Intelligence will get everything about their worlds out of this one. Or the Hutts will broker a ransom: %d credits, and we get to fight the same admiral twice. Your call. You know mine." % [adm.short, ransom]
	elif _speaker == "minks":
		line = "Sir, %s is in our brig. Republic Intelligence has asked for %s. The Hutts have sent word too: they'll pay %d credits to broker a ransom. It's your decision." % [
			adm.name, "the memory core" if adm.droid else "the prisoner", ransom]
	else:
		line = "%s is in the brig, Commander. Republic Intelligence wants %s. The Hutts will pay %d credits to broker a ransom." % [
			adm.name, "the memory core" if adm.droid else "the prisoner", ransom]
	_say(line)
	_opts = [
		{"text": "\"Hand %s to Republic Intelligence.\"" % ("it" if adm.droid else "them"),
			"sub": "Intel: %s. Admiral: gone for good." % _gives(adm.droid), "act": "intel"},
		{"text": "\"Let the Hutts have %s.\"  +%d credits" % ["it" if adm.droid else "them", ransom],
			"sub": "Credits now. Admiral: returns, with a counter to your tactics.%s" % (" Tracking tag: on the map." if Brig.has("tag") else ""), "act": "ransom"},
		{"text": "\"Leave %s in the brig for now.\"" % ("it" if adm.droid else "them"),
			"sub": "Later: brig, evidence boxes" if adm.droid else "Later: brig, at the cell", "act": "later"},
	]
	_pick = 0
	_build_opts()
	show()
	move_to_front()
	return true


## What Intelligence would get out of him.
static func _gives(droid: bool) -> String:
	var on := Game.intel_worlds(droid)
	if on.is_empty():
		return "nothing new"
	var first := "100%% on 1 %s" % ("stronghold" if Game.defence_tier(on[0]) == "heavy" else "world")
	return first if on.size() == 1 else "%s, +50%% on %d %s" % [first, on.size() - 1, "world" if on.size() == 2 else "worlds"]


func close() -> void:
	hide()
	if _line != null:
		_line.stop()
	for c in _pic_holder.get_children():
		c.queue_free()
	_speaker = ""


## Rook makes the report; Minks if Rook has fallen; fleet comms if both have.
func _set_speaker() -> void:
	var who := ""
	for id in ["rook", "minks"]:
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
	_line = Speech.type_out(_text, _speaker if _speaker != "" else "comms", line)
	Sfx.play("text_blip", -8.0)


func _build_opts() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in _opts.size():
		var o: Dictionary = _opts[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 44 if String(o.get("sub", "")) != "" else 30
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
		var t := UITheme.label("%d   %s" % [i + 1, o.text], 15, UITheme.TEXT)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(t)
		if String(o.get("sub", "")) != "":
			var sl := UITheme.label("      " + String(o.sub), 11, UITheme.MUTED)
			sl.clip_text = true
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(sl)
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
	Sfx.play("ui_click")
	var act: String = _opts[i].act
	var adm: Dictionary = Admirals.by_id(_id)
	match act:
		"intel":
			var got: String = Game.prisoner_intel(_id)
			var names := got.get_slice("Intel: ", 1) if got.contains("Intel: ") else ""
			_answer("Good. %s" % ("I'll walk the core to the shuttle myself, sir." if adm.droid else "The guard will see them off the ship, sir.") if _speaker == "rook" else "Understood, sir. Intelligence will be pleased.", names)
		"ransom":
			var sum: int = Admirals.RANSOM_DROID if adm.droid else Admirals.RANSOM
			Game.prisoner_ransom(_id)
			_answer("Your call, sir. The Hutts' courier is already waiting. I'll remember the face." if _speaker == "rook" else "As you say, sir. The Hutts' courier is waiting.", "+%d credits" % sum)
		"later":
			close()
		"next":
			if not open():
				close()
		_:
			close()


## The speaker's reply once you've decided, with what you got.
func _answer(line: String, got: String) -> void:
	_stage = "done"
	_keys.text = KEYS_DONE
	_say(line + (("\n[color=#e9b824]%s[/color]" % got) if got != "" else ""))
	var more: int = Game.prisoners().size()
	_opts = [{"text": "▸ Next prisoner (%d)" % more, "sub": "", "act": "next"}] if more > 0 else [{"text": "▸ Close", "sub": "", "act": "close"}]
	_pick = 0
	_build_opts()


func _process(delta: float) -> void:
	if not visible:
		return
	if _line != null:
		_line.tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	if event.echo and event.keycode not in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		get_viewport().set_input_as_handled()     # (a key held down decides nothing)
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
