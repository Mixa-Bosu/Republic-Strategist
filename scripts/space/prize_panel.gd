extends Control
## Prizes (Casper, space overhaul part 6): the crippled Separatist ships left
## adrift after a battle you won, and what to do with each one. Played as a
## transmission from Sgt Hunker, in the same box as his calls and the brig.
##   Board her     a detachment of yours fights its way along her deck
##   Hunker's dice the same boarding, rolled (for when you'd rather not)
##   Strip her     the old salvage: quick, safe, and whoever is aboard gets away
## Keys: Up/Down (or W/S) pick, Enter/Space confirms, 1-6 pick directly, Esc closes.

signal board_requested(id: int, army_id: int, squad_name: String)

const WIDTH := 940.0
const TYPE_SPEED := 90.0
const KEYS_ASK := "↑ ↓  choose   ·   ENTER  confirm   ·   ESC  close"
const KEYS_DONE := "ENTER  continue"

var _stage := "list"         # "list" (which ship), "ask" (what to do), "done" (what happened)
var _id := -1                # the ship being discussed
var _opts: Array = []        # [{label, sub, off, act}]
var _pick := 0
var _typing := 0.0
var _speaker := ""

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
	dim.color = Color(0, 0.01, 0.03, 0.45)
	UITheme.fill(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var box := PanelContainer.new()
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = 24
	box.offset_right = 24 + WIDTH
	box.offset_top = -520
	box.offset_bottom = -34
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.065, 0.97), UITheme.BLUE, 16))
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
	_head = UITheme.label("◉ PRIZES", 12, UITheme.GOLD)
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
	_text.custom_minimum_size.y = 64
	_text.add_theme_font_size_override("normal_font_size", 16)
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_text.visible_ratio = 1.0)
	col.add_child(_text)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	col.add_child(_list)
	_keys = UITheme.label(KEYS_ASK, 11, Color(UITheme.MUTED, 0.8))
	col.add_child(_keys)


static func clock(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d:%02d" % [m / 60, m % 60]


## Opens on the ships adrift (straight on the ship if there is only one, or
## on the one with this id). False if nothing is adrift.
func open(id := -1) -> bool:
	var all: Array = Game.derelicts()
	if all.is_empty():
		close()
		return false
	_set_speaker()
	if id >= 0 and not Game.derelict_by_id(id).is_empty():
		_ask(id)
	elif all.size() == 1:
		_ask(int(all[0].id))
	else:
		_show_list()
	show()
	move_to_front()
	Sfx.play("radio_b", -10.0)
	return true


func close() -> void:
	hide()
	for c in _pic_holder.get_children():
		c.queue_free()
	_speaker = ""
	_id = -1


## Hunker runs the prize crews; Minks if Hunker has fallen; fleet comms if both have.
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
	_name.text = String(info.name).to_upper()
	_name.add_theme_color_override("font_color", Color(info.col))
	_pic_holder.add_child(CastPortrait.make(who, 220, true))


func _say(line: String) -> void:
	_text.text = line
	_text.visible_ratio = 0.0
	_typing = 0.0
	Sfx.play("text_blip", -8.0)


func _aboard(d: Dictionary) -> String:
	var n := int(round(float(Game.PRIZE_CREW[String(d.deck)]) * float(d.get("garrison", 1.0))))
	var s := "about %d droids aboard" % n
	if d.has("leader") and not d.get("leader_gone", false):
		s += "  ·  ★ %s" % String(d.leader.name)
	return s


# ---------------------------------------------------------------- which ship

func _show_list() -> void:
	_stage = "list"
	_id = -1
	_keys.text = KEYS_ASK
	var all: Array = Game.derelicts()
	_head.text = "◉ PRIZES  ·  %d SHIPS ADRIFT" % all.size()
	_sub.text = "Each one drifts for four hours. After that the salvage crews strip her."
	_say("%d of theirs dead in space, sir, droids still aboard every one. Which do you want to look at?" % all.size())
	_opts = []
	for d in all.slice(0, 5):
		_opts.append({"label": "%s  ·  over %s" % [Game.prize_title(d), Game.planets[d.pid].name],
			"sub": ("Hunker's story: she waits for you  ·  %s" % _aboard(d)) if d.has("story") else "Drifts for %s more  ·  %s" % [clock(Game.prize_left(d)), _aboard(d)], "act": "ask", "id": int(d.id)})
	_opts.append({"label": "Close", "sub": "", "act": "close"})
	_pick = 0
	_build_opts()


# ---------------------------------------------------------------- what to do with her

func _ask(id: int) -> void:
	var d: Dictionary = Game.derelict_by_id(id)
	if d.is_empty():
		_show_list() if not Game.derelicts().is_empty() else close()
		return
	_stage = "ask"
	_id = id
	_keys.text = KEYS_ASK
	var pname: String = Game.planets[d.pid].name
	_head.text = "◉ PRIZE  ·  %s OVER %s" % [Game.prize_title(d).to_upper(), pname.to_upper()]
	var lead := ""
	if d.has("leader") and not d.get("leader_gone", false):
		lead = " %s is on her bridge, and will run for a pod the moment we're aboard." % String(d.leader.name)
	var again := " Second go at her, mind: they know we're coming." if int(d.get("tried", 0)) > 0 else ""
	_say("The %s is dead in space over %s, sir.%s%s Say the word and I'll put a gunship in her hangar." % [Game.prize_title(d), pname, lead, again])
	var problem: String = Game.prize_problem(d)
	var parties: Array = Game.prize_parties(String(d.pid))
	_opts = []
	for i in mini(2, parties.size()):
		var p: Dictionary = parties[i]
		var odds: Dictionary = Game.prize_odds(d, p.squad)
		_opts.append({"label": "Board her with %s (%d fit) from %s" % [String(p.squad.name), int(p.fit), String(p.army.name)],
			"sub": "You fight it on her deck: %d men against %s." % [int(odds.men), _aboard(d).split("  ·  ")[0].replace(" aboard", "")],
			"off": problem, "act": "board", "army": int(p.army.id), "squad": String(p.squad.name)})
	if parties.is_empty():
		_opts.append({"label": "Board her", "sub": "", "off": problem if problem != "" else "No detachment in orbit.", "act": "none"})
	else:
		var best: Dictionary = parties[0]
		var o2: Dictionary = Game.prize_odds(d, best.squad)
		var catch := ", %d%% to catch %s" % [int(round(float(o2.catch) * 100.0)), "her leader"] if float(o2.catch) > 0.0 else ""
		_opts.append({"label": "Let Hunker run the boarding with %s" % String(best.squad.name),
			"sub": "By the dice: %d%% to take her%s. About %d in 10 of the party get hit." % [int(round(float(o2.take) * 100.0)), catch, int(round(float(o2.down) * 10.0))],
			"off": problem, "act": "dice", "army": int(best.army.id), "squad": String(best.squad.name)})
	var v: Dictionary = Game.strip_value(d)
	_opts.append({"label": "Strip her from outside", "sub": "+%d credits, +%d supplies, nobody hurt. Whoever is aboard gets away." % [int(v.credits), int(v.supplies)], "act": "strip",
		"off": "Hunker: \"Over my dead body, sir. She's the Emberwake. We take her whole.\"" if d.has("story") else ""})
	var on: bool = Game.eco.get("prize_board", false)
	_opts.append({"label": "Standing order: Hunker boards on his own  [%s]" % ("ON" if on else "OFF"),
		"sub": "ON: he rolls a boarding at once whenever the odds are %d%% or better, also while you're away." % int(Game.PRIZE_AUTO_ODDS * 100.0), "act": "standing"})
	_opts.append({"label": "Not yet" if Game.derelicts().size() == 1 else "Back to the list", "sub": "", "act": "back"})
	_pick = 0
	_build_opts()
	_tick()


func _result(lines: Array, note: String) -> void:
	_stage = "done"
	_keys.text = KEYS_DONE
	_sub.text = note
	_sub.add_theme_color_override("font_color", UITheme.MUTED)
	_say("\n".join(lines) if not lines.is_empty() else "Done, sir.")
	_opts = [{"label": "▸ Close" if Game.derelicts().is_empty() else "▸ Next ship", "sub": "", "act": "next"}]
	_pick = 0
	_build_opts()


## After a boarding you fought yourself: what came of it.
func show_result(lines: Array, note: String) -> void:
	_set_speaker()
	_head.text = "◉ PRIZES  ·  BOARDING REPORT"
	_result(lines, note)
	show()
	move_to_front()
	Sfx.play("radio_b", -10.0)


func _find(army_id: int, squad_name: String) -> Dictionary:
	var a: Dictionary = Game.army_by_id(army_id)
	if a.is_empty():
		return {}
	for sq in a.get("squads", []):
		if String(sq.name) == squad_name:
			return {"army": a, "squad": sq}
	return {}


func _choose(i: int) -> void:
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0   # first press finishes the line
		return
	if i < 0 or i >= _opts.size():
		return
	var o: Dictionary = _opts[i]
	if String(o.get("off", "")) != "":
		Sfx.play("ui_hover", -4.0)
		return
	Sfx.play("ui_click")
	var d: Dictionary = Game.derelict_by_id(_id)
	match String(o.get("act", "")):
		"close":
			close()
		"ask":
			_ask(int(o.id))
		"back":
			if Game.derelicts().size() > 1:
				_show_list()
			else:
				close()
		"next":
			if Game.derelicts().is_empty():
				close()
			elif Game.derelicts().size() == 1:
				_ask(int(Game.derelicts()[0].id))
			else:
				_show_list()
		"standing":
			Game.eco.prize_board = not Game.eco.get("prize_board", false)
			var keep := _pick
			_ask(_id)
			_text.visible_ratio = 1.0
			_pick = keep
			_mark()
		"strip":
			if d.is_empty():
				_ask(_id)
				return
			var text: String = Game.strip_prize(d)
			_result([text], "Your call: strip her.")
		"dice":
			var who := _find(int(o.army), String(o.squad))
			if d.is_empty() or who.is_empty():
				_ask(_id)
				return
			var title: String = Game.prize_title(d)
			var lines: Array = Game.board_prize_dice(d, who.army, who.squad)
			_result(lines, "Hunker ran the boarding of the %s with %s." % [title, String(o.squad)])
		"board":
			if d.is_empty() or _find(int(o.army), String(o.squad)).is_empty():
				_ask(_id)
				return
			var id := _id
			close()
			board_requested.emit(id, int(o.army), String(o.squad))


func _build_opts() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in _opts.size():
		var o: Dictionary = _opts[i]
		var off: String = String(o.get("off", ""))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 44 if String(o.get("sub", "")) != "" or off != "" else 28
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
		var t := UITheme.label("%d   %s" % [i + 1, o.label] if _stage != "done" else String(o.label), 15, UITheme.TEXT)
		t.clip_text = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(t)
		var sub: String = off if off != "" else String(o.get("sub", ""))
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
			(inner.get_child(0) as Label).add_theme_color_override("font_color", UITheme.ORANGE if on else UITheme.TEXT)


## The clock on the ship being discussed; she may also be gone by now.
func _tick() -> void:
	if _stage != "ask":
		return
	var d: Dictionary = Game.derelict_by_id(_id)
	if d.is_empty():
		_result(["She's gone, sir. Somebody else dealt with her while we were talking."], "")
		return
	var left: float = Game.prize_left(d)
	_sub.text = "Drifts for %s more, then the salvage crews strip her  ·  %s" % [clock(left), _aboard(d)]
	if d.has("story"):
		_sub.text = "Hunker's men keep her from getting under way: she waits for you  ·  %s" % _aboard(d)
	_sub.add_theme_color_override("font_color", Color("ff8a80") if left < 900.0 else UITheme.MUTED)


func _process(delta: float) -> void:
	if not visible:
		return
	if _text.visible_ratio < 1.0:
		_typing += delta * TYPE_SPEED
		_text.visible_ratio = minf(1.0, _typing / maxf(1.0, _text.get_total_character_count()))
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
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var i: int = event.keycode - KEY_1
			if i < _opts.size():
				_pick = i
				_mark()
				_choose(i)
		_:
			return
	get_viewport().set_input_as_handled()
