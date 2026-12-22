class_name OrdersMenu
extends Control
## The orders menu (Casper, v0.20): click a ship waiting at the edge of a
## hostile world and this opens in the middle of the screen. Pass through,
## Scout, Siege or Wait: the ship doesn't move on until you pick one. Wait
## (or Esc) just lets go of the ship, and Cmdr. Minks radios to confirm.

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

signal chosen(a: Dictionary, order: String)

const ORDERS := ["pass", "scout", "siege", "wait"]
const NAMES := {"pass": "Pass through", "scout": "Scout", "siege": "Siege", "wait": "Wait", "relief": "Relieve"}


## The orders on offer for this ship: Soi's 496th add RELIEVE on Mygeeto (v0.52).
static func orders_for(a: Dictionary) -> Array:
	var out: Array = ORDERS.duplicate()
	if SideStories.relief_here(a):
		out.insert(3, "relief")
	return out

var army: Dictionary = {}
var _cards := {}          # order -> _Card


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func is_open() -> bool:
	return visible


## Open for this ship. Does nothing if it isn't waiting for orders.
func open(a: Dictionary) -> void:
	if not Game.awaiting_orders(a):
		return
	army = a
	_build()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)
	Sfx.play("ui_confirm", -6.0)


func close() -> void:
	visible = false
	army = {}
	for c in get_children():
		c.queue_free()


## Can this order be given? "" if yes, otherwise why not.
static func why_not(a: Dictionary, order: String) -> String:
	match order:
		"pass":
			if a.get("pending_path", []).is_empty():
				return "Its route ends here. Choose Wait, then click a world beyond to plot a course through."
		"relief":
			return SideStories.relief_problem(a)
		"scout":
			if not GS.is_small_ship(a):
				return "Only a small ship (Mixoo, frigate, shuttle or dropship) can fly low enough to scout."
			if a.has("fleet") and Game.fleet_members(a).filter(func(m): return m.planet == a.planet and not Game.in_transit(m)).size() > 1:
				return "A whole fleet can't sneak around. Leave the fleet to scout alone."
	return ""


## The text on each card, filled in for this ship and world.
static func blurb(a: Dictionary, order: String) -> String:
	var pid: String = a.planet
	var pname: String = Game.planets[pid].name
	match order:
		"pass":
			var onward: Array = a.get("pending_path", [])
			var to := String(Game.planets[onward[-1]].name) if not onward.is_empty() else "your next world"
			return "Keep going to %s. Hostile space is slow going, and ships with upgrades or cargo may be stopped and searched." % to
		"scout":
			return "Fly low over %s and watch. Intel grows the longer you stay: troops, then warships, their commander and weak spots. So does the chance of being spotted." % pname
		"siege":
			var fleet := ""
			if Game.knows_ships(pid):
				var n := Game.enemy_ships_at(pid).size()
				fleet = "No warships guard it: straight to landings." if n == 0 else "%d enemy warship%s in orbit." % [n, "" if n == 1 else "s"]
			else:
				fleet = "Their fleet is unknown: scout or buy intel first."
			return "Attack. Stage 1: space battle. Stage 2: land detachments by LAAT. Stage 3: hold against their counter-attack. %s" % fleet
		"relief":
			var party := SideStories.relief_party(a)
			var who := String(party.squad.name) if not party.is_empty() else "A detachment"
			return ("Soi's brothers of the 496th are pinned down on a ridge. A gunship slips past their fleet: %s lands beside them. No space battle. %s" % [who, Cast.along_line("relief")]).strip_edges()
		"wait":
			return "Hold quietly at the system edge. The ship stops asking for orders; click it any time to decide. It can still be found."
	return ""


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_cards.clear()
	var shade := ColorRect.new()
	shade.color = Color(0, 0.01, 0.03, 0.62)
	UITheme.fill(shade)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	UITheme.fill(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 0)
	var st := UITheme.frame(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.95), 18)
	st.border_width_top = 3
	st.border_color = UITheme.ORANGE
	panel.add_theme_stylebox_override("panel", st)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var pid: String = army.planet
	var p: Dictionary = Game.planets[pid]
	var k := UITheme.label("Awaiting orders", 12, UITheme.GOLD)
	k.add_theme_font_override("font", UITheme.kfont())
	col.add_child(k)
	var title := UITheme.label("%s  ·  at the edge of %s" % [String(army.name), String(p.name)], 26, UITheme.TEXT)
	title.add_theme_font_override("font", UITheme.kfont())
	col.add_child(title)
	var bits := ["%s world" % {Game.CIS: "Separatist", Game.HUTT: "Hutt", Game.PIRATE: "Pirate"}.get(p.owner, "Hostile")]
	bits.append("intel %d%%" % Game.intel_level(pid))
	if Galaxy.core_info(pid).size() > 0 and pid in Galaxy.cis_core_ids():
		bits.append("Separatist core world")
	if army.has("fleet"):
		bits.append("%s (%d ships)" % [Game.fleet_name(army), Game.fleet_members(army).size()])
	var sub := UITheme.label("  ·  ".join(bits), 14, Color(Game.FACTION_COLOR[p.owner]).lightened(0.35))
	col.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var orders := orders_for(army)
	for i in orders.size():
		var o: String = orders[i]
		var card := _Card.new()
		card.order = o
		card.key = i + 1
		card.title = NAMES[o]
		card.text = blurb(army, o)
		card.why = why_not(army, o)
		if o == "siege":
			# Sgt Hunker's read on the fight (v0.30), once their fleet is known.
			var odds: Dictionary = Game.space.odds(pid, Game.armies_at(pid, Game.REPUBLIC).filter(func(m): return m.get("ship", "") != "" and not Game.in_transit(m)))
			if not odds.is_empty() and not Game.enemy_ships_at(pid).is_empty():
				card.note = "Hunker's read: %s\n\"%s\"" % [odds.word, odds.text]
				card.note_col = odds.col
		card.picked.connect(_pick)
		row.add_child(card)
		_cards[o] = card
	var foot := UITheme.label("The ship won't move on until you decide.   1-%d to pick  ·  Esc = Wait" % orders.size(), 13, UITheme.MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)


func _pick(order: String) -> void:
	if army.is_empty() or why_not(army, order) != "":
		return
	var a := army
	Sfx.play("ui_click", -4.0)
	close()
	chosen.emit(a, order)


func _gui_input(ev: InputEvent) -> void:
	# A click on the dark around the menu does nothing: you have to choose.
	if ev is InputEventMouseButton:
		accept_event()


func _unhandled_key_input(ev: InputEvent) -> void:
	if not visible or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var kc: int = ev.keycode
	if kc == KEY_ESCAPE:
		_pick("wait")
	elif kc >= KEY_1 and kc < KEY_1 + orders_for(army).size():
		_pick(orders_for(army)[kc - KEY_1])
	else:
		return
	get_viewport().set_input_as_handled()


## One choice: a drawn icon, name, hotkey, what it does (or why you can't).
class _Card extends PanelContainer:
	signal picked(order: String)
	var order := ""
	var key := 1
	var title := ""
	var text := ""
	var why := ""
	var note := ""              # a coloured line under the text (the odds on SIEGE)
	var note_col := Color.WHITE
	var _hover := false
	var _icon: Control

	func _ready() -> void:
		custom_minimum_size = Vector2(200, 270)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if why == "" else Control.CURSOR_FORBIDDEN
		mouse_entered.connect(func():
			_hover = true
			if why == "":
				Sfx.play("ui_hover", -10.0)
			_style())
		mouse_exited.connect(func():
			_hover = false
			_style())
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(top)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(spacer)
		var kl := UITheme.label("[%d]" % key, 12, UITheme.MUTED)
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(kl)
		_icon = _Icon.new()
		_icon.id = "order_" + order
		_icon.custom_minimum_size = Vector2(0, 64)
		col.add_child(_icon)
		var t := UITheme.label(title, 18, UITheme.TEXT)
		t.add_theme_font_override("font", UITheme.kfont())
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t)
		var d := UITheme.label(text, 13, UITheme.MUTED, true)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(d)
		if note != "":
			var nl := UITheme.label(note, 12, note_col, true)
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(nl)
		if why != "":
			var w := UITheme.label(why, 12, Color("ff8a80"), true)
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(w)
		_style()

	func _style() -> void:
		var on := _hover and why == ""
		var st := UITheme.box(Color(UITheme.ORANGE, 0.1) if on else Color(0.02, 0.04, 0.08, 0.95),
			UITheme.GOLD if on else Color(UITheme.LINE, 0.7), 0, 12)
		add_theme_stylebox_override("panel", st)
		modulate = Color(1, 1, 1, 0.45) if why != "" else Color.WHITE
		if _icon:
			_icon.col = UITheme.GOLD if on else (UITheme.GOLD if order != "wait" else UITheme.BLUE)
			_icon.queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if why == "":
				picked.emit(order)


class _Icon extends Control:
	var id := "order_wait"
	var col := UITheme.GOLD

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y)
		SpaceIcons.draw(self, id, Rect2(Vector2((size.x - s) * 0.5, 0), Vector2(s, s)), col, 2.6)
