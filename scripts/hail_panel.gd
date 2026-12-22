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

var _e := {}
var _who: Label
var _line: Label
var _reply: Label
var _buttons: HBoxContainer
var _trading := false        # looking at what's in their hold (part 3)


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	UITheme.fill(dim)
	add_child(dim)
	var box := PanelContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -330
	box.offset_right = 330
	box.offset_top = -170
	box.offset_bottom = 170
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), Color("c8643c"), 0, 18))
	add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)
	col.add_child(UITheme.label("◉ Incoming transmission · open frequency", 14, Color("c8643c")))
	_who = UITheme.label("", 24, UITheme.ORANGE)
	col.add_child(_who)
	_line = UITheme.label("", 17, UITheme.TEXT, true)
	col.add_child(_line)
	_reply = UITheme.label("", 15, Color("7fd4ff"), true)
	col.add_child(_reply)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	col.add_child(_buttons)


func open(e: Dictionary) -> void:
	_e = e
	var a := Game.army_by_id(e.army_id)
	var where := "dragged %s out of hyperspace" % a.get("name", "your ship") if e.kind == "interdict" else "is closing on %s to board" % a.get("name", "your ship")
	if e.kind == "collect":
		where = "(hired by the Hutts to collect your debt) is closing on %s" % a.get("name", "your ship")
	_who.text = "%s %s" % [e.captain, where]
	_line.text = TAUNTS[randi() % TAUNTS.size()] + "\n\"%d credits and you fly away in one piece.\"" % e.toll
	_reply.text = ""
	_trading = false
	_build_buttons()
	show()
	Sfx.play("alert")


func _build_buttons() -> void:
	for c in _buttons.get_children():
		c.queue_free()
	if _trading:
		# Their hold: one set of ship plans, cheaper than a trader's, no questions.
		var o: Dictionary = Game.lab.pirate_offer(_e)
		var buy := UITheme.button("Buy  ·  %d credits" % int(o.price), func():
			_line.text = Game.lab.buy_from_pirates(_e)
			_reply.text = ""
			_trading = false
			_build_buttons())
		buy.disabled = Game.credits[Game.REPUBLIC] < int(o.price)
		_buttons.add_child(buy)
		_buttons.add_child(UITheme.button("Not today", func():
			_line.text = "\"Suit yourself. Now, about that toll: %d credits.\"" % _e.toll
			_reply.text = ""
			_trading = false
			_build_buttons()))
		return
	_buttons.add_child(UITheme.button("Pay %d" % _e.toll, _pay))
	if _e.talks < 3:
		_buttons.add_child(UITheme.button("Haggle", _talk.bind("haggle")))
		_buttons.add_child(UITheme.button("Bluff", _talk.bind("bluff")))
	_buttons.add_child(UITheme.button("Threaten", _talk.bind("threaten")))
	_buttons.add_child(UITheme.button("Repel boarders ⚔" if _e.kind == "board" else "Open fire ⚔", _fight))
	# Pirates sell what they steal (not the Hutts' collectors: they're on a job).
	if _e.kind != "collect" and not Game.lab.pirate_offer(_e).get("sold", false):
		var tb := UITheme.button("Trade?", _trade)
		tb.set_meta("help", "Ask what's in their hold. Pirates sell stolen ship plans cheaper than any trader, dark-market gear included.")
		_buttons.add_child(tb)


func _trade() -> void:
	var o: Dictionary = Game.lab.pirate_offer(_e)
	var m: Dictionary = Galaxy.MODULES[o.id]
	_reply.text = "You: \"What's in your hold?\""
	_line.text = "\"Might have something. Fell off a Separatist freighter: plans for %s. %d credits, no questions.\"\n%s" % [String(m.name).to_lower(), int(o.price), m.about]
	_trading = true
	_build_buttons()


func _pay() -> void:
	var text := Game.pay_toll(_e)
	if Game.encounter_by_id(_e.id).is_empty():
		_close_with(text)
	else:
		_reply.text = text


func _talk(how: String) -> void:
	var r := Game.talk(_e, how)
	_line.text = r.text
	_reply.text = {"haggle": "You: \"That's robbery. Name a fair price.\"",
		"bluff": "You: \"There's a Republic battle group a jump behind me.\"",
		"threaten": "You: \"Back off, or my troopers will make you regret it.\""}[how]
	if r.get("fight", false):
		await get_tree().create_timer(1.2).timeout
		_fight()
		return
	if r.get("done", false):
		await get_tree().create_timer(1.6).timeout
		hide()
		return
	_build_buttons()


func _fight() -> void:
	var r := Game.fight_pirates(_e)
	hide()
	if r == "board":
		fight_aboard.emit(_e)
	elif r != "":
		fight_space.emit(r)


func _close_with(text: String) -> void:
	_line.text = text
	for c in _buttons.get_children():
		c.queue_free()
	await get_tree().create_timer(1.6).timeout
	hide()
