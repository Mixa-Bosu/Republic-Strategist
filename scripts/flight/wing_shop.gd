class_name WingShop
extends Control
## The workshop's terminal on the catwalk (Casper, Dec 29: "On the catwalk
## let's also make a terminal where you can buy upgrades for your ship"): five
## parts of her, three steps each, and her paint. The view stands off to look
## at her meanwhile (command_room.look_at_fighter), so what you buy and paint
## is on the ship in front of you.

signal closed
signal painted

const LEFT := 34.0
const WIDE := 620.0

var _pane: PanelContainer
var _foot: HBoxContainer
var _pick := 0
var _sure := ""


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
	_foot.offset_left = LEFT
	_foot.offset_right = LEFT + WIDE
	_foot.anchor_top = 1
	_foot.anchor_bottom = 1
	_foot.offset_top = -70
	_foot.offset_bottom = -26
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	var back := UITheme.icon_button("left", "Back", close)
	back.custom_minimum_size = Vector2(150, 44)
	_foot.add_child(back)
	Sfx.wire_buttons(_foot)


func open() -> void:
	_pick = 0
	_fill()
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_ESCAPE:
			close()
		KEY_UP, KEY_W:
			_move(-1)
		KEY_DOWN, KEY_S:
			_move(1)
		KEY_ENTER, KEY_KP_ENTER:
			_buy(Wings.PARTS[_pick])
		_:
			var n := (event as InputEventKey).keycode - KEY_1
			if n < 0 or n >= Wings.PARTS.size():
				return
			_move(n - _pick)
	get_viewport().set_input_as_handled()


func _move(by: int) -> void:
	if by == 0:
		return
	_pick = posmod(_pick + by, Wings.PARTS.size())
	Sfx.play("ui_tab")
	_fill()


func _buy(part: String) -> void:
	if Wings.buy(part) != "":
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	Sfx.play("servo_turn", -8.0, 0.05)
	_fill()


func _paint(id: String) -> void:
	if Wings.paint(id) != "":
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	painted.emit()
	_fill()


# ================================================================ the page

func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_pane.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var t := UITheme.title("Fighter workshop", 24)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 6)
	purse.add_child(UITheme.line_icon("credit", 20, UITheme.GOLD))
	purse.add_child(UITheme.label("Credits: %d" % int(Game.credits[Game.REPUBLIC]), 17, UITheme.GOLD))
	head.add_child(purse)
	for i in Wings.PARTS.size():
		col.add_child(_part_row(i))
	col.add_child(UITheme.label("Paint", 14, UITheme.MUTED))
	var coats := HFlowContainer.new()
	coats.add_theme_constant_override("h_separation", 8)
	coats.add_theme_constant_override("v_separation", 8)
	col.add_child(coats)
	for id in Wings.COATS:
		coats.add_child(_coat(String(id)))
	Sfx.wire_buttons(_pane)


static func _shown(v: float, how: String) -> String:
	return "%d%%" % roundi(v * 100.0) if how == "%" else str(int(v))


func _part_row(i: int) -> Control:
	var part: String = Wings.PARTS[i]
	var info: Dictionary = Wings.UPGRADES[part]
	var l := Wings.level(part)
	var on := i == _pick
	var box := PanelContainer.new()
	var sb: StyleBoxFlat = UITheme.btn_box(10)
	sb.bg_color = Color(UITheme.PANEL, 0.6)
	sb.border_color = UITheme.GOLD if on else Color(UITheme.LINE, 0.55)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _pick != i:
			_move(i - _pick))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(UITheme.line_icon(String(info.icon), 28, UITheme.AMBER_TEXT if on else UITheme.LINE))
	var what := VBoxContainer.new()
	what.add_theme_constant_override("separation", 0)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(what)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	what.add_child(top)
	top.add_child(UITheme.title(String(info.name), 18, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	top.add_child(_pips(l))
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 6)
	what.add_child(facts)
	for r in info.rows:
		var steps: Array = Wings.LEVELS[r[1]]
		facts.add_child(UITheme.label("%s:" % r[0], 14, UITheme.MUTED))
		facts.add_child(UITheme.label(_shown(float(steps[l]), r[2]), 14))
		if l + 1 < steps.size():
			facts.add_child(UITheme.label("+%s" % _shown(float(steps[l + 1]) - float(steps[l]), r[2]), 14, UITheme.GREEN))
		var gap := Control.new()
		gap.custom_minimum_size.x = 8
		facts.add_child(gap)
	var p := Wings.price(part)
	if p <= 0:
		var full := UITheme.label("Full", 15, UITheme.GREEN)
		full.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(full)
	else:
		var b := UITheme.icon_button("credit", "Buy: %d" % p, _buy.bind(part), 18)
		b.custom_minimum_size = Vector2(118, 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var short := p - int(Game.credits[Game.REPUBLIC])
		b.disabled = short > 0
		if short > 0:
			b.tooltip_text = "Short: %d credits" % short
		elif on:
			UITheme.call_to(b)
		row.add_child(b)
	return box


func _pips(l: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(20, 7)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", UITheme.box(UITheme.GOLD if i < l else Color(UITheme.LINE, 0.18), Color(UITheme.GOLD if i < l else UITheme.LINE, 0.7), 2, 0))
		row.add_child(p)
	return row


func _coat(id: String) -> Button:
	var c: Dictionary = Wings.COATS[id]
	var on := String(Wings.state().get("coat", "")) == id
	var own := Wings.owns_coat(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(180, 40)
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb if st != "hover" or on else UITheme.hover_box())
	var row := HBoxContainer.new()
	UITheme.fill(row)
	row.offset_left = 10
	row.offset_right = -10
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var dab := Panel.new()
	dab.custom_minimum_size = Vector2(20, 20)
	dab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dab.add_theme_stylebox_override("panel", UITheme.box(c.col if c.col != null else Color("7a1f1c"), Color(1, 1, 1, 0.5), 4, 0))
	row.add_child(dab)
	var l := UITheme.label(String(c.name), 15, UITheme.AMBER_TEXT if on else UITheme.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if not own:
		row.add_child(UITheme.line_icon("credit", 15, UITheme.GOLD))
		row.add_child(UITheme.label(str(int(c.cost)), 14, UITheme.GOLD))
		b.disabled = int(Game.credits[Game.REPUBLIC]) < int(c.cost)
		if b.disabled:
			b.tooltip_text = "Credits: %d of %d" % [int(Game.credits[Game.REPUBLIC]), int(c.cost)]
	b.pressed.connect(_paint.bind(id))
	return b
