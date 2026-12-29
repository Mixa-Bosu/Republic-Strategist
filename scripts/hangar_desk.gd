class_name HangarDesk
extends Control
## The deck console in the hangar: the gunship's team over the gunship, your
## ships on the left, and the men on their way in on the right. Supplies and the
## brig are down here too.
## The command room moves the camera and answers the signals.

signal closed
signal ships_requested                 # the Armoury's ships page
signal ship_requested(id: int)
signal teams_requested                 # the detachment screen
signal supplies_requested
signal brig_requested
signal sync_requested
signal kamino_requested

const GS := preload("res://scripts/game_state.gd")
const ArmyScreen := preload("res://scripts/army_screen.gd")

## Where the camera stands and looks, from the hangar's own origin.
const EYE := Vector3(8.6, 1.7, 7.6)
const LOOK := Vector3(-1.4, 3.5, -5.0)
const FOV := 60.0

var _thumbs: ShipThumbs
var _team: PanelContainer
var _ships: GlassPane
var _dock: GlassPane
var _brig: Button
var _pick := 0               # which team the gunship pane shows
var _tick := 0.0
var _door := Vector2.INF     # the gunship's door on the screen


func _init(thumbs: ShipThumbs) -> void:
	_thumbs = thumbs
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_team = PanelContainer.new()
	_team.anchor_left = 0.5
	_team.anchor_right = 0.5
	_team.offset_left = -240
	_team.offset_right = 240
	_team.offset_top = 26
	_team.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_team)
	_ships = GlassPane.new(0.05)
	_ships.offset_left = 34
	_ships.offset_right = 34 + 290
	add_child(_ships)
	_dock = GlassPane.new(-0.05)
	_dock.anchor_left = 1
	_dock.anchor_right = 1
	_dock.offset_left = -34 - 290
	_dock.offset_right = -34
	add_child(_dock)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_top = -70
	foot.offset_bottom = -26
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	var back := UITheme.icon_button("left", "Leave console", close)
	back.custom_minimum_size = Vector2(0, 44)
	foot.add_child(back)
	var sup := UITheme.icon_button("crate", "Supplies", func(): supplies_requested.emit())
	sup.custom_minimum_size = Vector2(0, 44)
	foot.add_child(sup)
	_brig = UITheme.icon_button("lock", "Brig", func(): brig_requested.emit())
	_brig.custom_minimum_size = Vector2(0, 44)
	foot.add_child(_brig)


func open() -> void:
	show()
	_pick = 0
	refresh()


func close() -> void:
	if visible:
		hide()
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_E]:
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if not visible:
		return
	_tick += delta
	if _tick > 1.0:
		_tick = 0.0
		_fill_dock()


## The gunship's door on the screen: the team pane's line points at it.
func set_door(p: Vector2) -> void:
	if p != _door:
		_door = p
		queue_redraw()


func _draw() -> void:
	if _door == Vector2.INF or _team == null:
		return
	var from := Vector2(_team.position.x + _team.size.x * 0.62, _team.position.y + _team.size.y)
	draw_line(from, _door, Color(UITheme.GOLD, 0.9), 1.6, true)
	draw_circle(_door, 3.4, UITheme.GOLD)


func refresh() -> void:
	_fill_team()
	_fill_ships()
	_fill_dock()
	_brig.visible = not Game.prisoners().is_empty()
	UITheme.call_to(_brig)
	queue_redraw()


static func _clear(p: Control) -> VBoxContainer:
	for c in p.get_children():
		p.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	return col


## Every detachment you have: [{sq, army}].
static func teams() -> Array:
	var out := []
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				if not sq.troopers.is_empty():
					out.append({"sq": sq, "army": a})
	return out


func _fill_team() -> void:
	var col := _clear(_team)
	var all := teams()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UITheme.title(Muster.craft_name(Game.pad_craft), 22))
	if all.is_empty():
		names.add_child(UITheme.label("No teams yet", 15, UITheme.MUTED))
		return
	_pick = posmod(_pick, all.size())
	var sq: Dictionary = all[_pick].sq
	names.add_child(UITheme.label("%s, aboard %s" % [sq.name, all[_pick].army.name], 15, UITheme.MUTED))
	if all.size() > 1:
		for step in [-1, 1]:
			var b := UITheme.icon_button("left" if step < 0 else "right", "", func():
				_pick += step
				_fill_team())
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(b)
	var edit := UITheme.icon_button("person", "Change", func(): teams_requested.emit())
	edit.tooltip_text = "Manage your detachments"
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	col.add_child(row)
	# Whoever leads them sits up front, bigger, with his rank and his name.
	var boss: Dictionary = ArmyScreen.commanding_officer(sq)
	row.add_child(_seat(boss, 62))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(who)
	who.add_child(UITheme.label("Not in a detachment" if sq.get("spare", false) else "Detachment Commander", 14, UITheme.MUTED))
	var named := HBoxContainer.new()
	named.add_theme_constant_override("separation", 6)
	who.add_child(named)
	named.add_child(UITheme.title("%s %s" % [Ranks.info(String(boss.rank)).n, boss.name], 19))
	if Ranks.icon(String(boss.rank)) != null:
		named.add_child(Ranks.badge(String(boss.rank), 24))
	who.add_child(UITheme.label("Squad Size: %s" % TeamStats.soldiers(sq), 14, UITheme.MUTED))
	for l in TeamStats.care(TeamStats.going(sq)) if not sq.get("spare", false) else []:
		who.add_child(UITheme.label("%s: %s" % [l[0], l[1]], 14, UITheme.ACCENT if l[2] else UITheme.MUTED))
	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.4)
	rule.custom_minimum_size = Vector2(1, 0)
	row.add_child(rule)
	# (Of a detachment that's too big: the ones who go down.)
	var men: Array = sq.troopers if TeamStats.waiting(sq) == 0 else TeamSize.landing(sq.troopers.filter(func(t): return not t.get("wounded", false)))
	men = men.filter(func(t): return not is_same(t, boss))
	for t in men.slice(0, 7):
		row.add_child(_seat(t, 48))
	if men.size() > 7:
		row.add_child(UITheme.label("+%d" % (men.size() - 7), 16, UITheme.MUTED))


func _seat(t: Dictionary, px: int) -> Control:
	var hurt: bool = t.get("wounded", false)
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.ACCENT if hurt else UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.tooltip_text = String(t.name) + (", wounded" if hurt else "")
	seat.add_child(HoloHeads.bust(t, px, HoloHeads.HURT if hurt else HoloHeads.BLUE))
	TeamStats.scar_on(seat, t)
	return seat


func _fill_ships() -> void:
	var col := _clear(_ships)
	col.add_child(UITheme.title("Ships", 22))
	var list := Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") != "")
	for a in list.slice(0, 5):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 54
		b.pressed.connect(func(): ship_requested.emit(int(a.id)))
		b.tooltip_text = "Repairs, crew, fighters, fittings"
		col.add_child(b)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		UITheme.fill(row)
		row.offset_left = 8
		row.offset_right = -10
		b.add_child(row)
		var tr := TextureRect.new()
		tr.texture = _thumbs.thumb(a.ship)
		tr.modulate = Color(0.62, 0.95, 1.35)
		tr.custom_minimum_size = Vector2(76, 44)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tr)
		var txt := VBoxContainer.new()
		txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt.add_theme_constant_override("separation", 0)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(txt)
		var nm := UITheme.title(String(a.name), 17)
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		txt.add_child(nm)
		var fixing: bool = a.has("repair")
		txt.add_child(UITheme.label("In repairs" if fixing else ("In battle" if Game.battles.has(a.get("planet", "")) else "Ready"), 14, UITheme.GOLD if fixing else UITheme.MUTED))
		if a.has("hull"):
			var hull := UITheme.bar("blue", 5)
			hull.max_value = SpaceStats.max_hull(a)
			hull.value = float(a.hull)
			txt.add_child(hull)
		for c in txt.get_children():
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if list.size() > 5:
		col.add_child(UITheme.label("and %d more" % (list.size() - 5), 14, UITheme.MUTED))
	col.add_child(UITheme.icon_button("wrench", "Your ships", func(): ships_requested.emit()))
	_sit(_ships)


## Who's on the way: the tracker's men through your docks, or the clones on
## order from Kamino.
func _fill_dock() -> void:
	var col := _clear(_dock)
	col.add_child(UITheme.title("Dock", 22))
	var rows := 0
	for pid in Game.planets:
		for s in Game.planets[pid].get("slots", []):
			if s.kind == "dock" and s.has("current") and rows < 4:
				rows += 1
				col.add_child(_man(s.current, "%s, %s" % [Game.planets[pid].name, GS.duration_text(Game.seconds_left(s))]))
	if Game.json_led:
		if not Game.arrivals.is_empty():
			col.add_child(UITheme.label("%d more waiting%s" % [Game.arrivals.size(), "" if Game.dock_count() > 0 else ": needs a Dock on one of your worlds"], 15, UITheme.TEXT, true))
		elif rows == 0:
			col.add_child(UITheme.label("Incoming: none", 15, UITheme.TEXT))
		col.add_child(UITheme.icon_button("person", "Sync with the tracker", func(): sync_requested.emit()))
	else:
		if Kamino.waiting() > 0:
			col.add_child(UITheme.label("Ready on Kamino: %d clones. Send a ship." % Kamino.waiting(), 15, UITheme.GOLD, true))
		for o in Kamino.state().orders:
			col.add_child(UITheme.label("From Kamino: %d clones, %s" % [int(o.n), GS.duration_text(maxf(0.0, float(o.ready_at) - GS._now()))], 15, UITheme.TEXT, true))
			rows += 1
		if rows == 0 and Kamino.waiting() == 0:
			col.add_child(UITheme.label("Incoming: none", 15, UITheme.TEXT))
		if Kamino.online():
			col.add_child(UITheme.icon_button("comm", "Order from Kamino", func(): kamino_requested.emit()))
		else:
			col.add_child(UITheme.label("Kamino orders: need Chime's long range array", 14, UITheme.MUTED, true))
	_sit(_dock)


func _man(t: Dictionary, status: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(HoloHeads.bust(t, 44))
	var txt := VBoxContainer.new()
	txt.add_theme_constant_override("separation", 0)
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(txt)
	txt.add_child(UITheme.title(String(t.name), 17))
	txt.add_child(UITheme.label(status, 14, UITheme.MUTED))
	return row


## A side pane is as tall as its words, and stands a little above the middle.
func _sit(p: Control) -> void:
	var fit := func():
		if not is_instance_valid(p):
			return
		var h := p.get_combined_minimum_size().y
		p.offset_top = maxf(150.0, (size.y - h) * 0.52)
		p.offset_bottom = p.offset_top + h
	fit.call()
	fit.call_deferred()
