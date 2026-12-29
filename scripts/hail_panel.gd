extends Control
## Pirates on an open frequency. They taunt, you talk back: pay the toll,
## haggle, bluff, threaten, or fight it out.

signal fight_aboard(e: Dictionary)   # boarding: a corridor fight aboard your ship
signal fight_space(key: String)      # interdiction: a space battle in deep space

const TAUNTS := [
	"\"Well, well. A Republic ship all alone out here. Cut your engines, trooper.\"",
	"\"This lane's got a toll, and today you're paying it.\"",
	"\"Nice ship. Be a shame if something happened to it. Let's talk credits.\"",
	"\"Don't reach for those guns. We've got you lined up three ways.\"",
	"\"The war doesn't reach this far out. Out here, we're the law.\"",
]

const WIDTH := 900.0
const DEAF := 600       # ms after the call opens (by itself) in which nothing is answered yet

var _e := {}
var _since := 0         # Time.get_ticks_msec() when it opened
var _box: PanelContainer
var _who: Label
var _where: Label
var _line: Label
var _reply: Label
var _ship: Control            # the frame their ship turns in
var _list: VBoxContainer
var _opts: Array = []         # [words, what it does, the other words of AnswerRow.make...]
var _pick := -1             # -1: none is marked yet
var _trading := false        # looking at what's in their hold


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.45)
	UITheme.fill(dim)
	add_child(dim)
	_box = PanelContainer.new()
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 24
	_box.offset_right = 24 + WIDTH
	_box.offset_top = -34
	_box.offset_bottom = -34
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN      # (its foot stays put)
	_box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.BLUE, 16))
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.16, 0.3, 0.5), 8))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(frame)
	_ship = Control.new()
	_ship.custom_minimum_size = Vector2(220, 220)
	frame.add_child(_ship)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	col.add_child(UITheme.label("◉ Incoming transmission  ·  Open channel", 14, UITheme.GOLD))
	_who = UITheme.title("", 24)
	col.add_child(_who)
	_where = UITheme.label("", 14, UITheme.MUTED)
	_where.clip_text = true
	col.add_child(_where)
	col.add_child(UITheme.rule())
	_reply = UITheme.label("", 16, UITheme.LINE, true)
	col.add_child(_reply)
	_line = UITheme.label("", 17, UITheme.TEXT, true)
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL      # (the answers stand at the foot)
	col.add_child(_line)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 5)
	col.add_child(_list)


func open(e: Dictionary) -> void:
	_e = e
	var her: String = Game.army_by_id(e.army_id).get("name", "your ship")
	_who.text = e.captain
	_where.text = {"interdict": "Pulled %s out of hyperspace", "collect": "Hutt debt collectors, closing on %s"}.get(e.kind, "About to board %s") % her
	_line.text = TAUNTS[randi() % TAUNTS.size()] + "\n\"%d credits and you fly away in one piece.\"" % e.toll
	_say("")
	for c in _ship.get_children():
		_ship.remove_child(c)
		c.queue_free()
	var view := ShipThumbs.spinning({"ship": String(e.get("ships", ["corsair"])[0])}, Vector2i(220, 220))
	UITheme.fill(view)
	_ship.add_child(view)
	_trading = false
	_build_answers()
	_box.custom_minimum_size.y = 0.0
	_since = Time.get_ticks_msec()
	show()


## What you said last.
func _say(text: String) -> void:
	_reply.text = text
	_reply.visible = text != ""
	_line.custom_minimum_size.y = 50.0 if _reply.visible else 82.0


func _build_answers() -> void:
	if _trading:
		# Their hold: one set of ship plans, cheaper than a trader's, no questions.
		var o: Dictionary = Game.lab.pirate_offer(_e)
		var short: bool = Game.credits[Game.REPUBLIC] < int(o.price)
		_show_answers([["Buy  ·  %d credits" % int(o.price), _buy, "Not enough credits" if short else ""],
			["Not today", _no_deal]])
		return
	var list := [["Pay %d" % _e.toll, _pay, "Not enough credits" if Game.credits[Game.REPUBLIC] < int(_e.toll) else ""]]
	if _e.talks < 3:
		list.append(["Haggle", _talk.bind("haggle")])
		list.append(["Bluff", _talk.bind("bluff")])
	list.append(["Threaten", _talk.bind("threaten")])
	list.append(["Repel boarders" if _e.kind == "board" else "Open fire", _fight])
	# Pirates sell what they steal (not the Hutts' collectors: they're on a job).
	if _e.kind != "collect" and not Game.lab.pirate_offer(_e).get("sold", false):
		list.append(["Trade?", _trade])
	_show_answers(list)


## list: [words, what it does, why it can't be picked]. An empty one: they're
## done talking.
func _show_answers(list: Array) -> void:
	if visible:
		_box.custom_minimum_size.y = _box.size.y      # (or it jumps with every answer)
	_opts = list
	_pick = -1
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in list.size():
		var b := AnswerRow.make(i + 1, String(list[i][0]), "", String(list[i][2]) if list[i].size() > 2 else "")
		b.mouse_entered.connect(func():
			_pick = i
			_mark())
		b.pressed.connect(func(): _choose(i))
		if list[i][0] == "Trade?":
			b.set_meta("help", "Pirates sell ship plans cheap, dark-market gear too")
		_list.add_child(b)
	_mark()


func _mark() -> void:
	for i in _list.get_child_count():
		(_list.get_child(i) as AnswerRow).mark(i == _pick)


func _choose(i: int) -> void:
	if i < 0 or i >= _opts.size() or Time.get_ticks_msec() - _since < DEAF:
		return
	if _opts[i].size() > 2 and String(_opts[i][2]) != "":
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_click")
	(_opts[i][1] as Callable).call()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _opts.is_empty() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_UP, KEY_W:
			_pick = posmod(maxi(_pick, 0) - 1, _opts.size())
			_mark()
		KEY_DOWN, KEY_S:
			_pick = (_pick + 1) % _opts.size()
			_mark()
		KEY_ENTER, KEY_KP_ENTER:
			_choose(_pick)
		KEY_SPACE:
			pass      # (it pauses the war: a press meant for that may not pay them)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_choose(event.keycode - KEY_1)
		_:
			return
	get_viewport().set_input_as_handled()


func _buy() -> void:
	_line.text = Game.deal(func(): return Game.lab.buy_from_pirates(_e))
	_say("")
	_trading = false
	_build_answers()


func _no_deal() -> void:
	_line.text = "\"Suit yourself. Now, about that toll: %d credits.\"" % _e.toll
	_say("")
	_trading = false
	_build_answers()


func _trade() -> void:
	var o: Dictionary = Game.lab.pirate_offer(_e)
	var m: Dictionary = Galaxy.MODULES[o.id]
	_say("You: \"What's in your hold?\"")
	_line.text = "\"Might have something. Fell off a Separatist freighter: plans for %s. %d credits, no questions.\"\n%s" % [String(m.name).to_lower(), int(o.price), m.about]
	_trading = true
	_build_answers()


func _pay() -> void:
	var text: String = Game.deal(func(): return Game.pay_toll(_e))
	if Game.encounter_by_id(_e.id).is_empty():
		_close_with(text)
	else:
		_say("")
		_line.text = text


func _talk(how: String) -> void:
	var r := Game.talk(_e, how)
	_line.text = r.text
	_say({"haggle": "You: \"That's robbery. Name a fair price.\"",
		"bluff": "You: \"There's a Republic battle group a jump behind me.\"",
		"threaten": "You: \"Back off, or my troopers will make you regret it.\""}[how])
	if r.get("fight", false):
		_show_answers([])
		await get_tree().create_timer(1.2).timeout
		_fight()
		return
	if r.get("done", false):
		_show_answers([])
		await get_tree().create_timer(1.6).timeout
		hide()
		return
	_build_answers()


func _fight() -> void:
	var r := Game.fight_pirates(_e)
	hide()
	if r == "board":
		fight_aboard.emit(_e)
	elif r != "":
		fight_space.emit(r)


func _close_with(text: String) -> void:
	_line.text = text
	_show_answers([])
	await get_tree().create_timer(1.6).timeout
	hide()
