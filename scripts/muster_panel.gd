class_name MusterPanel
extends Control
## The pick at the gunship (Casper, Dec 22: "select the squad/detachment to
## go on the next ground mission / to assign on the LAAT"): the detachment
## that goes, shown the way the deck console shows a team (its leader up
## front with his rank, his men beside him), arrows when there is more than
## one to pick from, and Launch. The hub's view stands back to the gunship
## behind it, as it does for the console.

signal launched(army_id: int, squad_name: String)
signal closed

const ArmyScreen := preload("res://scripts/army_screen.gd")

## The gunship's door on the screen (the hub sets it): the pane's line ends there.
var door := Vector2.INF:
	set(p):
		if p != door:
			door = p
			queue_redraw()

## Asked every frame for that point while the pick is open.
var door_from := Callable()

var _pane: PanelContainer
var _foot: HBoxContainer
var _teams: Array = []
var _pick := 0
var _where := ""


func _init() -> void:
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_pane = PanelContainer.new()
	_pane.anchor_left = 0.5
	_pane.anchor_right = 0.5
	_pane.offset_left = -240
	_pane.offset_right = 240
	_pane.offset_top = 26
	_pane.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_pane)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 12)
	_foot.anchor_right = 1
	_foot.anchor_top = 1
	_foot.anchor_bottom = 1
	_foot.offset_top = -70
	_foot.offset_bottom = -26
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	var back := UITheme.icon_button("left", "Not yet", close)
	back.custom_minimum_size = Vector2(0, 44)
	_foot.add_child(back)
	var go := UITheme.call_to(UITheme.icon_button("up", "Launch", _launch))
	go.custom_minimum_size = Vector2(150, 44)
	_foot.add_child(go)
	Sfx.wire_buttons(_foot)


## teams: [{sq, army}], the first one picked. where: the pane's second line.
func open(teams: Array, where: String) -> void:
	_teams = teams
	_where = where
	_pick = 0
	_fill()
	show()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _launch() -> void:
	if _teams.is_empty():
		return
	var e: Dictionary = _teams[_pick]
	hide()
	launched.emit(int(e.army.id), String(e.sq.name))


func _process(_delta: float) -> void:
	if visible and door_from.is_valid():
		door = door_from.call()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _draw() -> void:
	if door == Vector2.INF or _pane == null:
		return
	var from := Vector2(_pane.position.x + _pane.size.x * 0.62, _pane.position.y + _pane.size.y)
	draw_line(from, door, Color(UITheme.GOLD, 0.9), 1.6, true)
	draw_circle(door, 3.4, UITheme.GOLD)


func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_pane.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UITheme.title("Gunship", 22))
	names.add_child(UITheme.label(_where, 15, UITheme.GOLD))
	if _teams.is_empty():
		names.add_child(UITheme.label("Nobody fit to go", 15, UITheme.MUTED))
		return
	_pick = posmod(_pick, _teams.size())
	var sq: Dictionary = _teams[_pick].sq
	var men: Array = Muster.riders(sq)
	if _teams.size() > 1:
		for step in [-1, 1]:
			var b := UITheme.icon_button("left" if step < 0 else "right", "", func():
				_pick += step
				_fill())
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(b)
	col.add_child(UITheme.label("%s, %d men%s" % [sq.name, men.size(), "" if _teams.size() == 1 else "  (%d of %d)" % [_pick + 1, _teams.size()]], 15, UITheme.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	col.add_child(row)
	# Whoever leads them sits up front, bigger, with his rank and his name.
	var boss: Dictionary = ArmyScreen.commanding_officer(sq)
	if boss.get("wounded", false) and not men.is_empty():
		boss = men[0]
	row.add_child(_seat(boss, 62))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(who)
	who.add_child(UITheme.label("Leader", 14, UITheme.MUTED))
	var named := HBoxContainer.new()
	named.add_theme_constant_override("separation", 6)
	who.add_child(named)
	named.add_child(UITheme.title(String(boss.name), 19))
	if Ranks.icon(String(boss.rank)) != null:
		named.add_child(Ranks.badge(String(boss.rank), 24))
	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.4)
	rule.custom_minimum_size = Vector2(1, 0)
	row.add_child(rule)
	var rest: Array = men.filter(func(t): return not is_same(t, boss))
	for t in rest.slice(0, 7):
		row.add_child(_seat(t, 48))
	if rest.size() > 7:
		row.add_child(UITheme.label("+%d" % (rest.size() - 7), 16, UITheme.MUTED))
	Sfx.wire_buttons(_pane)
	queue_redraw()


func _seat(t: Dictionary, px: int) -> Control:
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.tooltip_text = String(t.name)
	seat.add_child(HoloHeads.bust(t, px, HoloHeads.BLUE))
	return seat
