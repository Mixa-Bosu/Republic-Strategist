class_name FlightPlan
extends Control
## The page before a flight (Casper, Dec 29: "another clone pilot you nominate
## beforehand (you can choose to fly solo but it's a lot harder ...)"): what
## there is to fly, who is on your wing, and the state she is in. From the
## holotable's checklist and list of ships, or from beside her on the catwalk.
##
##   plan.open("table" or "deck")
##   plan.launched      what to fly, who with ({} = alone), and from where

signal launched(what: Dictionary, mate: Dictionary, from: String)
signal closed
signal workshop_requested(from: String)

const LEFT := 34.0
const WIDE := 640.0
const ROW := 62
const SHOWN := 5                ## that many pilots before the list scrolls

var from := "table"
var _pane: PanelContainer
var _foot: HBoxContainer
var _go: Button
var _shop: Button
var _flights: Array = []
var _flight := 0
var _pilots: Array = []         ## {} last: alone
var _pick := 0
var _stands_in := false         ## the one you want is hurt or away: this one is only for today


func _init() -> void:
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_pane = PanelContainer.new()
	_pane.offset_left = LEFT
	_pane.offset_right = LEFT + WIDE
	_pane.offset_top = 26
	add_child(_pane)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 12)
	_foot.offset_left = LEFT
	_foot.offset_right = LEFT + WIDE
	_foot.anchor_top = 1
	_foot.anchor_bottom = 1
	_foot.offset_top = -70
	_foot.offset_bottom = -26
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	var back := UITheme.icon_button("left", "Not yet", close)
	back.custom_minimum_size = Vector2(0, 44)
	_foot.add_child(back)
	_shop = UITheme.icon_button("wrench", "Upgrades", func():
		hide()
		workshop_requested.emit(from))
	_shop.custom_minimum_size = Vector2(0, 44)
	_foot.add_child(_shop)
	_go = UITheme.call_to(UITheme.icon_button("up", "Launch", _launch))
	_go.custom_minimum_size = Vector2(150, 44)
	_foot.add_child(_go)
	Sfx.wire_buttons(_foot)


func open(where := "table") -> void:
	from = where
	_flights = Wings.sorties()
	_flight = 0
	_pilots = Wings.pilots()
	_pilots.append({})
	_pick = _pilots.size() - 1
	var uid := int(Wings.state().get("mate", 0))
	_stands_in = uid != 0
	for i in _pilots.size():
		if int(_pilots[i].get("uid", 0)) == uid and uid != 0:
			_pick = i
			_stands_in = false
	if _pilots.size() > 1 and (_stands_in or uid == 0 and not Wings.state().get("chose", false)):
		_pick = 0             # (somebody rather than nobody)
	_fill()
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _lesson() -> bool:
	return not _flights.is_empty() and String(_flights[_flight].kind) == Wings.LESSON


func _launch() -> void:
	if _go.disabled or _flights.is_empty():
		Sfx.play("ui_refused")
		return
	var mate: Dictionary = {} if _lesson() else _pilots[_pick]
	if not _lesson() and not _stands_in:
		Wings.pick_mate(mate)
	Sfx.play("ui_confirm")
	hide()
	launched.emit(_flights[_flight], mate, from)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var by := 0
	match (event as InputEventKey).keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
			return
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_launch()
			return
		KEY_UP, KEY_W:
			by = -1
		KEY_DOWN, KEY_S:
			by = 1
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			if _flights.size() > 1:
				get_viewport().set_input_as_handled()
				_flight = posmod(_flight + (1 if (event as InputEventKey).keycode in [KEY_RIGHT, KEY_D] else -1), _flights.size())
				Sfx.play("ui_tab")
				_fill()
			return
	var n := (event as InputEventKey).keycode - KEY_1
	if by == 0 and n >= 0 and n < _pilots.size() and n < 9:
		by = n - _pick
	if by != 0 and not _lesson() and _pilots.size() > 1:
		get_viewport().set_input_as_handled()
		_pick = posmod(_pick + by, _pilots.size())
		_stands_in = false
		Sfx.play("ui_tab")
		_fill()


# ================================================================ the page

func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_pane.add_child(col)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	col.add_child(names)
	names.add_child(UITheme.title("Your fighter", 24))
	names.add_child(UITheme.label("V-19 Torrent. %s" % String(Game.planets[Wings.world()].name), 15, UITheme.GOLD))
	col.add_child(_state())
	col.add_child(UITheme.label("Flight", 14, UITheme.MUTED))
	var kinds := VBoxContainer.new()
	kinds.add_theme_constant_override("separation", 6)
	col.add_child(kinds)
	for i in _flights.size():
		kinds.add_child(_flight_row(i))
	col.add_child(UITheme.label("Wing pilot", 14, UITheme.MUTED))
	if _lesson():
		col.add_child(_hunker())
	else:
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 6)
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# (the page ends over the buttons on a 16:9 screen, whatever is on it)
		var fit := SHOWN - int(_flights.size() > 1) - int(Wings.problem() != "")
		if _pilots.size() > fit:
			var scroll := ScrollContainer.new()
			scroll.custom_minimum_size.y = fit * (ROW + 6) - 6
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			col.add_child(scroll)
			scroll.add_child(rows)
		else:
			col.add_child(rows)
		for i in _pilots.size():
			rows.add_child(_pilot_row(i))
		if rows.get_parent() is ScrollContainer:
			(rows.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(rows.get_child(_pick))
	var no := Wings.problem()
	_go.disabled = no != ""
	_go.tooltip_text = no
	_shop.visible = Wings.yours()
	if no != "":
		col.add_child(UITheme.label(no, 16, UITheme.ACCENT))
	Sfx.wire_buttons(_pane)


## What she has now, as stats.
func _state() -> Control:
	var s := Wings.stats()
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 22)
	for e in [["shield", "Shields", str(int(s.shield))], ["hull", "Hull", str(int(s.hull))], ["target", "Damage", "%d%%" % roundi(float(s.damage) * 100.0)], ["ff", "Speed", "%d%%" % roundi(float(s.speed) * 100.0)], ["bomb", "Torpedoes", str(int(s.torpedoes))]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(UITheme.line_icon(e[0], 17, UITheme.LINE))
		h.add_child(UITheme.label("%s:" % e[1], 14, UITheme.MUTED))
		h.add_child(UITheme.label(e[2], 14))
		row.add_child(h)
	return row


func _slab(on: bool, high: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	if not on:
		sb.bg_color = Color(UITheme.PANEL, 0.6)
		sb.border_color = Color(UITheme.LINE, 0.55)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb if st != "hover" or on else UITheme.hover_box())
	return b


func _inside(b: Button) -> HBoxContainer:
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in [["left", 10], ["right", 12], ["top", 5], ["bottom", 5]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	return row


func _two(into: HBoxContainer, big: String, small: String, on: bool) -> void:
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -3)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(who)
	who.add_child(UITheme.title(big, 18, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	if small != "":
		who.add_child(UITheme.label(small, 13, UITheme.MUTED))


func _flight_row(i: int) -> Button:
	var o: Dictionary = _flights[i]
	var k: Dictionary = Wings.KINDS[String(o.kind)]
	var on := i == _flight
	var b := _slab(on, 56)
	b.pressed.connect(func():
		if _flight != i:
			_flight = i
			_fill())
	var row := _inside(b)
	row.add_child(UITheme.line_icon(String(k.icon), 26, UITheme.AMBER_TEXT if on else UITheme.LINE))
	var sub := String(k.goal)
	if String(o.kind) == "course" and float(Wings.state().get("best", 0.0)) > 0.0:
		sub += ". Best time: %s" % FlightPatrol.time_text(float(Wings.state().best))
	_two(row, String(k.name), sub, on)
	if Wings.pay(o) > 0:
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", -2)
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(side)
		for e in [["Difficulty", "%d of 5" % (int(o.get("level", 0)) + 1)], ["Credits", str(Wings.pay(o))]]:
			var l := UITheme.label("%s: %s" % e, 13)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			side.add_child(l)
	return b


func _seat(face: Control) -> Control:
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(face)
	return seat


func _pilot_row(i: int) -> Button:
	var t: Dictionary = _pilots[i]
	var on := i == _pick
	var b := _slab(on, ROW)
	b.pressed.connect(func():
		_stands_in = false
		if _pick != i:
			_pick = i
			_fill())
	var row := _inside(b)
	if _pilots.size() > 1 and i < 9:
		var cap := UITheme.key_cap(str(i + 1), UITheme.AMBER_TEXT if on else Color("d8f3ff"), 14)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
	if t.is_empty():
		row.add_child(UITheme.line_icon("person", 30, UITheme.AMBER_TEXT if on else UITheme.LINE))
		_two(row, "Fly solo", "Pilots aboard: none" if _pilots.size() == 1 else ("" if String(_flights[_flight].kind) == "course" else "Calls: none. Fighters on you: +1"), on)
		return b
	row.add_child(_seat(HoloHeads.bust(t, 46, HoloHeads.BLUE)))
	var past := Game.record_of(t)
	_two(row, "%s %s" % [Ranks.info(String(t.rank)).get("short", ""), t.name] if String(t.rank) != Ranks.UNASSIGNED else String(t.name),
		"Battles: %d. Kills: %d" % [int(past.get("fought", 0)), int(past.get("kills", 0))], on)
	return b


func _hunker() -> Button:
	var b := _slab(true, ROW)
	b.disabled = true
	var row := _inside(b)
	row.add_child(_seat(HoloHeads.bust(Game.cast_trooper("hunker"), 46, HoloHeads.BLUE)))
	_two(row, "Sgt. Hunker", "Instructor", true)
	return b
