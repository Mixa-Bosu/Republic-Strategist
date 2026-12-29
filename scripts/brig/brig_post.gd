class_name BrigPost
extends Control
## Which detachment has the guard in the brig: a row for each of the Mixoo-1's,
## with how many Military Police are in it. The one on duty is amber. Click one
## (or its number), then the button.

signal changed
signal teams_requested
signal done

const WIDE := 640.0
const ROW_H := 74
const SEATS := 6

var _pane: PanelContainer
var _foot: HBoxContainer
var _go: Button
var _teams: Array = []
var _pick := 0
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
	_foot.add_theme_constant_override("separation", 12)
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
	_go = UITheme.call_to(UITheme.icon_button("lock", "Guard the brig", _give))
	_go.custom_minimum_size = Vector2(190, 44)
	_foot.add_child(_go)
	Sfx.wire_buttons(_foot)


func open() -> void:
	if not is_node_ready():
		await ready
	_teams = Game.mixoo_ship().get("squads", []).filter(func(sq): return not sq.get("spare", false) and not (sq.troopers as Array).is_empty())
	_said = ""
	_pick = 0
	for i in _teams.size():
		if Brig.guards(_teams[i]):
			_pick = i
	if Brig.squad().is_empty():
		# (the one with the most police, to begin with)
		for i in _teams.size():
			if Brig.police(_teams[i]).size() > Brig.police(_teams[_pick]).size():
				_pick = i
	_fill()
	show()
	move_to_front()


func close() -> void:
	if visible:
		hide()
		done.emit()


func _give() -> void:
	if _teams.is_empty():
		return
	var sq: Dictionary = _teams[_pick]
	_said = Brig.close() if Brig.guards(sq) else Brig.post(Game.mixoo_ship(), sq)
	Sfx.play("ui_confirm" if _said == "" else "ui_refused")
	changed.emit()
	if _said == "":
		close()
	else:
		_fill()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var by := 0
	match (event as InputEventKey).keycode:
		KEY_ESCAPE, KEY_E:
			close()
		KEY_UP, KEY_W:
			by = -1
		KEY_DOWN, KEY_S:
			by = 1
		KEY_ENTER, KEY_KP_ENTER:
			_give()
		_:
			var n := (event as InputEventKey).keycode - KEY_1
			if n < 0 or n >= _teams.size():
				return
			by = n - _pick
	get_viewport().set_input_as_handled()
	if by != 0 and _teams.size() > 1:
		_pick = posmod(_pick + by, _teams.size())
		_said = ""
		Sfx.play("ui_tab")
		_fill()


func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_pane.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UITheme.title("Brig", 22))
	names.add_child(UITheme.label(Brig.counted("Military Police on guard"), 15, UITheme.GREEN if Brig.working() else UITheme.GOLD))
	names.add_child(UITheme.label("Prisoners: %d   Cells: %d" % [Brig.held().size(), Brig.cells()], 14, UITheme.MUTED))
	var change := UITheme.icon_button("helmet", "Change teams", func():
		close()
		teams_requested.emit(), 18)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(change)
	_go.visible = not _teams.is_empty()
	if _teams.is_empty():
		names.add_child(UITheme.label("Detachments: none", 15, UITheme.MUTED))
		Sfx.wire_buttons(_pane)
		return
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _teams.size() > 5:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = 5 * (ROW_H + 6)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		scroll.add_child(rows)
		(func(): scroll.ensure_control_visible(rows.get_child(_pick))).call_deferred()
	else:
		col.add_child(rows)
	for i in _teams.size():
		rows.add_child(_row(i))
	var sq: Dictionary = _teams[_pick]
	var on := Brig.guards(sq)
	var why := _said
	if why == "":
		why = Brig.close_problem() if on else Brig.post_problem(Game.mixoo_ship(), sq)
	_go.text = "Close the brig" if on else "Guard the brig"
	_go.disabled = why != ""
	if why != "":
		col.add_child(UITheme.label(why, 14, UITheme.GOLD))
	elif not on:
		col.add_child(UITheme.label("On guard: not available for missions", 14, UITheme.MUTED))
	Sfx.wire_buttons(_pane)


func _row(i: int) -> Button:
	var sq: Dictionary = _teams[i]
	var on := i == _pick
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, ROW_H)
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	if not on:
		sb.bg_color = Color(UITheme.PANEL, 0.6)
		sb.border_color = Color(UITheme.LINE, 0.55)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb if st != "hover" or on else UITheme.hover_box())
	b.pressed.connect(func():
		if _pick != i:
			_pick = i
			_said = ""
			_fill())
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in [["left", 10], ["right", 12], ["top", 6], ["bottom", 6]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	if _teams.size() > 1:
		var cap := UITheme.key_cap(str(i + 1), UITheme.AMBER_TEXT if on else Color("d8f3ff"), 14)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -3)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(who)
	var name_ := UITheme.title(String(sq.name), 18, UITheme.AMBER_TEXT if on else UITheme.TEXT)
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.add_child(name_)
	var n := Game.patrol_mps(sq)
	who.add_child(UITheme.label("Military Police: %d" % n, 13, UITheme.GREEN if n >= Brig.LEAST else UITheme.MUTED))
	if Brig.guards(sq):
		who.add_child(UITheme.label("On guard", 13, UITheme.GOLD))
	var men: Array = (sq.troopers as Array).duplicate()
	men.sort_custom(func(x, y): return Classes.of(x) == "mp" and Classes.of(y) != "mp")
	for t in men.slice(0, SEATS):
		row.add_child(seat(t))
	if men.size() > SEATS:
		row.add_child(UITheme.label("+%d" % (men.size() - SEATS), 15, UITheme.MUTED))
	return b


## His face, in gold if he's one of the police.
static func seat(t: Dictionary) -> Control:
	var mp := Classes.of(t) == "mp"
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.GOLD if mp else UITheme.BLUE, 8, 2))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(HoloHeads.bust(t, 42, HoloHeads.BLUE))
	return p
