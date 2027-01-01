class_name MusterPanel
extends Control
## The pick at the gunship: every detachment that can go is a row of its own,
## its leader up front, its stats beside him and his men after, the way the deck
## console shows a team. Click a row (or its number) and Launch. The hub's view
## stands back to the gunship behind it, as it does for the console.

signal launched(army_id: int, squad_name: String)
signal closed
## "Change teams": somebody who can build detachments should open (the
## button only shows while something listens).
signal teams_requested
## A landing of your own (Muster "ground"): the dice settle it with the picked
## detachment, or it is planned as a mission with several jobs after all.
signal dice(army_id: int, squad_name: String)
signal jobs_requested
## The men picked for a rescue (Ambush): entries of Ambush.free_men().
signal picked(men: Array)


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
var _dice: Button
var _jobs: Button
var _go: Button
var _teams: Array = []
var _pick := 0
var _where := ""
var _men: RescuePick          ## in place of the detachments (Muster "rescue")


func _init() -> void:
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_pane = PanelContainer.new()
	# (Down the left: with four detachments it would otherwise stand right in
	# front of the ship it is about.)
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
	_foot.add_child(UITheme.key_button("Esc", "Not yet", close))
	_jobs = UITheme.icon_button("person", "Plan jobs", func():
		hide()
		jobs_requested.emit())
	_dice = UITheme.icon_button("ff", "Auto-resolve", func(): _send(dice))
	for b in [_jobs, _dice]:
		b.custom_minimum_size = Vector2(0, 44)
		_foot.add_child(b)
	_go = UITheme.call_to(UITheme.icon_button("up", "Launch", _launch))
	_go.custom_minimum_size.y = 44
	_foot.add_child(_go)
	Sfx.wire_buttons(_foot)


## teams: [{sq, army}], the first one picked. where: the pane's second line.
func open(teams: Array, where: String) -> void:
	_teams = teams
	_where = where
	_pick = 0
	if _men != null:
		_men.queue_free()
		_men = null
	_fill()
	show()


## The list again (the teams were changed while the pick was up): the same
## detachment stays picked if it is still there.
func refresh() -> void:
	var was := String(_teams[_pick].sq.name) if _pick < _teams.size() else ""
	_teams = Muster.teams()
	_pick = 0
	for i in _teams.size():
		if String(_teams[i].sq.name) == was:
			_pick = i
	_fill()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _launch() -> void:
	_send(launched)


func _send(how: Signal) -> void:
	if Muster.waiting() == "rescue":
		if _men.ready_to_go():
			Sfx.play("ui_confirm")
			hide()
			picked.emit(_men.chosen())
		return
	if _teams.is_empty():
		return
	var e: Dictionary = _teams[_pick]
	Sfx.play("ui_confirm")
	hide()
	how.emit(int(e.army.id), String(e.sq.name))


func _process(_delta: float) -> void:
	if visible and door_from.is_valid():
		door = door_from.call()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var by := 0
	match (event as InputEventKey).keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
			return
		KEY_UP, KEY_W:
			by = -1
		KEY_DOWN, KEY_S:
			by = 1
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_launch()
			return
	var n := (event as InputEventKey).keycode - KEY_1
	if by == 0 and n >= 0 and n < _teams.size():
		by = n - _pick
		if by == 0:
			get_viewport().set_input_as_handled()
			return
	if by != 0 and _teams.size() > 1:
		get_viewport().set_input_as_handled()
		_pick = posmod(_pick + by, _teams.size())
		Sfx.play("ui_tab")
		_fill()


func _draw() -> void:
	if door == Vector2.INF or _pane == null:
		return
	var from := Vector2(_pane.position.x + _pane.size.x, clampf(door.y, _pane.position.y + 20.0, _pane.position.y + _pane.size.y - 20.0))
	draw_line(from, door, Color(UITheme.GOLD, 0.9), 1.6, true)
	draw_circle(door, 3.4, UITheme.GOLD)


func _fill() -> void:
	_go.disabled = false
	if _men != null and _men.get_parent() != null:
		_men.get_parent().remove_child(_men)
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
	# (a boarding party goes by attack shuttle, and she is what stands there then)
	names.add_child(UITheme.title(Muster.craft_name(Muster.craft()), 22))
	names.add_child(UITheme.label(_where, 15, UITheme.GOLD))
	for line in Muster.facts():
		names.add_child(UITheme.label(String(line), 14, UITheme.MUTED, true))
	var landing := Muster.waiting() == "ground"
	_dice.visible = landing and not _teams.is_empty()
	_jobs.visible = landing and Muster.jobs_at(String(Game.ground_call.pid)) != ""
	if Muster.waiting() == "rescue":
		if _men == null:
			_men = RescuePick.new()
			_men.changed.connect(func(): _go.disabled = not _men.ready_to_go())
		col.add_child(_men)
		_men.fill()
		queue_redraw()
		return
	if not teams_requested.get_connections().is_empty():
		var change := UITheme.icon_button("helmet", "Change teams", func(): teams_requested.emit(), 18)
		change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(change)
	if _teams.is_empty():
		names.add_child(UITheme.label("No one fit for duty", 15, UITheme.MUTED))
		Sfx.wire_buttons(_pane)
		return
	_pick = posmod(_pick, _teams.size())
	col.add_child(UITheme.label("Who goes" if _teams.size() > 1 else "Going", 14, UITheme.MUTED))
	# One row a detachment; more than four of them scroll.
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll: ScrollContainer = null
	if _teams.size() > 4:
		scroll = ScrollContainer.new()
		scroll.custom_minimum_size.y = 4 * (ROW_H + 6)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		col.add_child(scroll)
		UITheme.scroll_into(scroll, rows)
	else:
		col.add_child(rows)
	for i in _teams.size():
		rows.add_child(_row(i))
	if scroll != null:
		scroll.ensure_control_visible.call_deferred(rows.get_child(_pick))
	Sfx.wire_buttons(_pane)
	queue_redraw()


const LEFT := 34.0
const WIDE := 680.0
const ROW_H := 86
## How many of his men's faces a row shows before it says "+2".
const SEATS := 5

## A detachment: the face of the man who takes it down, bigger, its name and
## its stats (label and value, not a sentence), and the men who go with him.
## The picked one is amber.
func _row(i: int) -> Button:
	var sq: Dictionary = _teams[i].sq
	var men: Array = Muster.riders(sq)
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
	var boss: Dictionary = men[0] if not men.is_empty() else Game.leader_of(sq)
	row.add_child(_seat(boss, 56))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -3)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(who)
	who.add_child(_cut(UITheme.title(String(sq.name), 19, UITheme.AMBER_TEXT if on else UITheme.TEXT)))
	# What it is, as stats, in the words every screen uses (TeamStats). When
	# its commander is hurt and stays aboard, the row also names who takes it
	# down instead: the man whose face is on it.
	var facts: Array = TeamStats.lines(sq, Muster.room())
	if not sq.get("spare", false) and not men.is_empty() and not is_same(boss, Game.leader_of(sq)):
		facts = facts.slice(0, 2)
		facts.append(["Acting Commander", "%s %s" % [Ranks.info(String(boss.rank)).n, boss.name], false])
	facts = facts.slice(0, 4)
	b.set_meta("help", TeamStats.CARE)
	b.custom_minimum_size.y = ROW_H + 16 * maxi(facts.size() - 2, 0)
	for e in facts:
		var fact := HBoxContainer.new()
		fact.add_theme_constant_override("separation", 6)
		fact.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fact.add_child(UITheme.label("%s:" % e[0], 13, UITheme.MUTED))
		fact.add_child(_cut(UITheme.label(String(e[1]), 13, UITheme.ACCENT if e[2] else UITheme.TEXT)))
		who.add_child(fact)
	var rest: Array = men.filter(func(t): return not is_same(t, boss))
	for t in rest.slice(0, SEATS):
		row.add_child(_seat(t, 40))
	if rest.size() > SEATS:
		row.add_child(UITheme.label("+%d" % (rest.size() - SEATS), 15, UITheme.MUTED))
	return b


## A line that takes what room there is, and ends in dots when that's too little.
func _cut(l: Label) -> Label:
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	return l


func _seat(t: Dictionary, px: int) -> Control:
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.tooltip_text = String(t.get("name", ""))
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(HoloHeads.bust(t, px, HoloHeads.BLUE))
	TeamStats.scar_on(seat, t)
	return seat
