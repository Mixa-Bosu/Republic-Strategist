class_name BrigBoard
extends Control
## Your console in the brig: who has the guard, who sits in which cell, and
## what the place can be fitted with (Brig.UPGRADES). Up and down go through all
## of it, Enter or a click does it.

signal changed
signal raised                  # the second floor is bought
signal guard_wanted            # who's on guard (BrigPost)
signal prisoner_wanted(id: String)     # what becomes of him, or "core": of the memory cores

const WIDE := 640.0

var _pane: PanelContainer
var _foot: HBoxContainer
var _items: Array = []         # what can be picked: {key, act, paint}
var _pick := 0
var _mouse := Vector2.ZERO     # where the pointer lay when the rows came: it picks once it has moved
var _stale := false
var _said := ""


func _init() -> void:
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_pane = PanelContainer.new()
	_pane.offset_left = 34
	_pane.offset_right = 34 + WIDE
	_pane.offset_top = 26
	add_child(_pane)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.offset_left = 34
	_foot.offset_right = 34 + WIDE
	_foot.anchor_top = 1
	_foot.anchor_bottom = 1
	_foot.offset_top = -70
	_foot.offset_bottom = -26
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	var back := UITheme.icon_button("left", "Back", close)
	back.custom_minimum_size = Vector2(0, 44)
	_foot.add_child(back)
	Sfx.wire_buttons(_foot)
	Game.changed.connect(func(): _stale = true)


## The war goes on while you read.
func _process(_delta: float) -> void:
	if _stale and is_visible_in_tree():
		_fill()


func open() -> void:
	if not is_node_ready():
		await ready
	_said = ""
	_items = []
	_pick = 0
	_fill()
	show()
	move_to_front()


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var by := 0
	match (event as InputEventKey).keycode:
		KEY_ESCAPE, KEY_E:
			close()
		KEY_UP, KEY_W, KEY_LEFT, KEY_A:
			by = -1
		KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
			by = 1
		KEY_ENTER, KEY_KP_ENTER:
			if not _items.is_empty():
				(_items[_pick].act as Callable).call()
		_:
			return
	get_viewport().set_input_as_handled()
	if by != 0 and _items.size() > 1:
		_pick = posmod(_pick + by, _items.size())
		Sfx.play("ui_tab")
		_mark()


func _mark() -> void:
	for i in _items.size():
		(_items[i].paint as Callable).call(i == _pick)


## Something in the panel you can pick. `plain`: its look when it isn't.
func _item(key: String, b: Button, act: Callable, plain := Color(UITheme.LINE, 0.55)) -> void:
	var i := _items.size()
	b.pressed.connect(act)
	b.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion and _pick != i and b.get_global_mouse_position().distance_to(_mouse) > 6.0:
			_pick = i
			_mark())
	_items.append({"key": key, "act": act, "paint": func(on: bool):
		var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
		if not on:
			sb.bg_color = Color(UITheme.PANEL, 0.6)
			sb.border_color = plain
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, sb)})


func _fill() -> void:
	_stale = false
	_mouse = get_global_mouse_position()
	var on: String = _items[_pick].key if _pick < _items.size() else ""
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	_items = []
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_pane.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var name_ := UITheme.title("Brig", 22)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_)
	head.add_child(UITheme.line_icon("credit", 20, UITheme.GOLD))
	head.add_child(UITheme.label(str(int(Game.credits[Game.REPUBLIC])), 18, UITheme.GOLD))
	col.add_child(_section("On guard", Brig.counted(), Brig.working()))
	col.add_child(_guard())
	var held := Brig.held()
	col.add_child(_section("Cells", "Prisoners: %d" % held.size(), true))
	col.add_child(_cells(held))
	var n := Brig.cores().size()
	if n > 0:
		var b := _bar(56)
		_item("core", b, func(): _decide("core"), Color(BrigKit.HOT, 0.6))
		var row: HBoxContainer = b.get_meta("row")
		row.add_child(UITheme.line_icon("core", 24, BrigKit.HOT))
		row.add_child(_words("Evidence", "Memory cores: %d" % n))
		row.add_child(UITheme.label("Decide", 15, UITheme.GOLD))
		col.add_child(b)
	var many := Brig.UPGRADES.keys().filter(Brig.has).size()
	var how := "%d / %d" % [many, Brig.UPGRADES.size()] if Brig.up_open() else "Locked: guided tour"
	col.add_child(_section("Upgrades", _said if _said != "" else how, _said == "" and Brig.up_open()))
	for id in Brig.UPGRADES:
		col.add_child(_upgrade(id))
	_pick = clampi(_pick, 0, maxi(_items.size() - 1, 0))
	for i in _items.size():
		if _items[i].key == on:
			_pick = i
	_mark()
	Sfx.wire_buttons(_pane)


func _section(what: String, how: String, fine: bool) -> Control:
	var row := HBoxContainer.new()
	var l := UITheme.label(what, 15, UITheme.LINE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(UITheme.label(how, 14, UITheme.MUTED if fine else UITheme.GOLD))
	return row


## A wide button; its row is in its meta.
func _bar(high: float) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, high)
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in [["left", 12], ["right", 12], ["top", 5], ["bottom", 5]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	b.set_meta("row", row)
	return b


func _words(top: String, under: String, col := UITheme.TEXT) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UITheme.title(top, 17, col)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(t)
	v.add_child(UITheme.label(under, 13, UITheme.MUTED))
	return v


func _guard() -> Control:
	var b := _bar(66)
	var row: HBoxContainer = b.get_meta("row")
	var sq := Brig.squad()
	if sq.is_empty() and Brig.lent():
		row.add_child(_words("Coruscant Guard", "On loan"))
		b.disabled = true
		b.add_theme_stylebox_override("disabled", UITheme.btn_box())
		return b
	_item("guard", b, func(): guard_wanted.emit())
	if sq.is_empty():
		row.add_child(_words("Nobody", "Military Police: %s" % ("0/%d" % Brig.LEAST if Handbooks.known("mp") else "locked")))
	else:
		row.add_child(_words(String(sq.name), "Troopers: %d" % (sq.troopers as Array).size()))
		var men := Brig.roster()
		for t in men.slice(0, BrigPost.SEATS):
			row.add_child(BrigPost.seat(t))
		if men.size() > BrigPost.SEATS:
			row.add_child(UITheme.label("+%d" % (men.size() - BrigPost.SEATS), 15, UITheme.MUTED))
	row.add_child(UITheme.line_icon("swap", 20, UITheme.LINE))
	return b


## Two rows of cells: everything has to be a little lower to fit.
static func _tall() -> bool:
	return Brig.cells() > Brig.CELLS


## One tile a cell, in the light its door has. A row for each floor.
func _cells(held: Array) -> Control:
	var floors := VBoxContainer.new()
	floors.add_theme_constant_override("separation", 6)
	floors.add_child(_floor(held, 0, Brig.CELLS))
	if _tall():
		floors.add_child(_floor(held, Brig.CELLS, Brig.cells()))
	return floors


func _floor(held: Array, from: int, to: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in range(from, to):
		var who := {}
		for h in held:
			if int(h.cell) == i:
				who = h
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 68 if _tall() else 70)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_contents = true
		var light: Color = BrigKit.IDLE if who.is_empty() else BrigKit.HOT
		var todo := "" if who.is_empty() else BrigDesk.decides(who)
		if todo != "":
			_item(String(who.id), b, func(): _decide(String(who.id)), Color(light, 0.75))
		else:
			var sb := UITheme.btn_box()
			sb.bg_color = Color(UITheme.PANEL, 0.6)
			sb.border_color = Color(light, 0.35 if who.is_empty() else 0.75)
			b.disabled = true
			b.add_theme_stylebox_override("disabled", sb)
		var v := VBoxContainer.new()
		UITheme.fill(v)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		for l: Label in [UITheme.title(str(i + 1), 20, Color(light, 0.6 if who.is_empty() else 1.0)), UITheme.label(_short(who), 12, UITheme.MUTED if who.is_empty() else UITheme.TEXT)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		if todo != "":
			var d := UITheme.label("Decide" if todo == "Decide" else "Question", 11, UITheme.GOLD)
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(d)
		row.add_child(b)
	return row


static func _short(who: Dictionary) -> String:
	if who.is_empty():
		return "Empty"
	return String(who.name).get_slice(" ", String(who.name).get_slice_count(" ") - 1)


func _upgrade(id: String) -> Control:
	var u: Dictionary = Brig.UPGRADES[id]
	var b := _bar(50 if _tall() else 56)
	var row: HBoxContainer = b.get_meta("row")
	var own := Brig.has(id)
	var why := Brig.up_problem(id)
	_item(id, b, func(): _buy(id))
	row.add_child(UITheme.line_icon(u.icon, 26, UITheme.GREEN if own else (UITheme.LINE if why == "" else UITheme.MUTED)))
	var first := Brig.up_first(id) if Brig.up_open() else ""
	row.add_child(_words(u.name, _trail() if id == "tag" and not Brig.tracked().is_empty() else (first if first != "" else String(u.about)), UITheme.TEXT if own or why == "" else UITheme.MUTED))
	if own:
		row.add_child(UITheme.line_icon("check", 20, UITheme.GREEN))
	else:
		row.add_child(UITheme.line_icon("credit", 17, UITheme.GOLD if why == "" else UITheme.MUTED))
		row.add_child(UITheme.label(str(u.credits), 17, UITheme.GOLD if why == "" else UITheme.MUTED))
	return b


## Where the ones with a tag are.
static func _trail() -> String:
	var on := Brig.tracked()
	return "   ".join(on.keys().map(func(id) -> String:
		return "%s: %s" % [Admirals.by_id(id).short, Game.planets[on[id]].name if on[id] != "" else "in reserve"]))


func _buy(id: String) -> void:
	_said = Brig.buy(id)
	Sfx.play("ui_confirm" if _said == "" else "ui_refused")
	if _said == "" and id == "floor":
		raised.emit()
		return
	changed.emit()
	_fill()


func _decide(id: String) -> void:
	close()
	prisoner_wanted.emit(id)
