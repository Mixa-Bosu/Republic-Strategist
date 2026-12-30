class_name WorksBoard
extends Control
## The work order for a room of the ship (Works): what it costs, what you have,
## and who goes to work on it. Click the men (arrows and Enter do it too), then
## the button. While they're at it: how far they are, and other men for it.

signal started(id: String)

const WIDE := 640.0
const COLS := 4
const TILE := Vector2(148, 58)

var id := ""
var _pane: PanelContainer
var _foot: HBoxContainer
var _go: Button
var _all: Array = []           # everybody who could do it (Works.men)
var _who: Array = []           # and those you've picked
var _tiles: Array = []         # [Button, his row of _all]
var _at := -1                  # which of them the keys are on
var _said := ""
var _turns: Label
var _bar: TextureProgressBar
var _stale := false
var _scrolled := 0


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
	_go = UITheme.call_to(UITheme.icon_button("wrench", "", _begin))
	_go.custom_minimum_size = Vector2(190, 44)
	_foot.add_child(_go)
	Sfx.wire_buttons(_foot)
	Game.changed.connect(func(): _stale = true)


## The war goes on while you read.
func _process(_delta: float) -> void:
	if not _stale or not is_visible_in_tree():
		return
	_stale = false
	if Works.open(id):
		close()
		return
	_fill()


func open(what: String) -> void:
	if not is_node_ready():
		await ready
	id = what
	_said = ""
	_at = -1
	_scrolled = 0
	_who = Works.crew() if Works.on(id) else []
	_fill()
	show()
	move_to_front()


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var way := Vector2.ZERO
	match (event as InputEventKey).keycode:
		KEY_ESCAPE, KEY_E:
			close()
		KEY_UP, KEY_W:
			way = Vector2.UP
		KEY_DOWN, KEY_S:
			way = Vector2.DOWN
		KEY_LEFT, KEY_A:
			way = Vector2.LEFT
		KEY_RIGHT, KEY_D:
			way = Vector2.RIGHT
		KEY_ENTER, KEY_KP_ENTER:
			if _at < 0 or _at >= _tiles.size():
				_begin()
			else:
				_toggle(_tiles[_at][1])
		_:
			return
	get_viewport().set_input_as_handled()
	if way != Vector2.ZERO:
		_step(way)


## The keys go to the next tile that way; down from the last of them to the button.
func _step(way: Vector2) -> void:
	if _tiles.is_empty():
		return
	Sfx.play("ui_tab")
	var last := _tiles.size() - 1
	if _at < 0 or _at > last:
		_at = 0 if way != Vector2.UP or _at < 0 else last
	else:
		var from: Vector2 = (_tiles[_at][0] as Control).global_position
		var best := -1
		var least := INF
		for i in _tiles.size():
			var to: Vector2 = (_tiles[i][0] as Control).global_position - from
			var on := to.dot(way)
			var off := absf(to.cross(way))
			if on > 4.0 and (off < 4.0 or way.x == 0.0) and on + off * 2.0 < least:
				least = on + off * 2.0
				best = i
		if best >= 0:
			_at = best
		elif way == Vector2.DOWN:
			_at = _tiles.size()
	for i in _tiles.size():
		_paint(i)
	_go.grab_focus() if _at > last else _go.release_focus()
	if _at <= last:
		var sc := _pane.find_child("Men", true, false) as ScrollContainer
		if sc != null:
			sc.ensure_control_visible(_tiles[_at][0])


func _toggle(e: Dictionary) -> void:
	_said = ""
	var at := _who.find_custom(func(t): return is_same(t, e.t))
	if at >= 0:
		_who.remove_at(at)
	elif _locked() != "" or e.why != "":
		_said = _locked() if _locked() != "" else "%s: %s" % [e.t.name, String(e.why).to_lower()]
	elif _who.size() >= Works.MOST:
		_said = "Troopers: %d at most" % Works.MOST
	else:
		_who.append(e.t)
	Sfx.play("ui_confirm" if _said == "" else "ui_refused")
	_fill()


## Nobody can be sent there yet, whoever it is ("" = they can).
func _locked() -> String:
	var why := Works.problem(id)
	return "" if Works.on(id) else why


func _begin() -> void:
	if _go.disabled:
		Sfx.play("ui_refused")
		return
	if Works.on(id):
		Works.assign(_who)
		Sfx.play("ui_confirm")
	else:
		_said = Works.start(id, _who)
		Sfx.play("ui_refused" if _said != "" else "credits_spent")
		if _said != "":
			_fill()
			return
	started.emit(id)
	close()


# ================================================================ what it shows

func _fill() -> void:
	var sc := _pane.find_child("Men", true, false) as ScrollContainer
	if sc != null:
		_scrolled = sc.scroll_vertical
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var j: Dictionary = Works.JOBS[id]
	_all = Works.men()
	_who = _who.filter(func(t): return _all.any(func(e): return is_same(e.t, t) and e.why == ""))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	_pane.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	head.add_child(UITheme.line_icon(j.icon, 34, UITheme.LINE))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UITheme.title(j.name, 22))
	names.add_child(UITheme.label(j.about, 14, UITheme.MUTED))
	if Works.on(id):
		_bar = UITheme.bar("gold", 8)
		_bar.value = Works.frac() * 100.0
		col.add_child(_bar)
	else:
		col.add_child(_price(j))
	var row := HBoxContainer.new()
	col.add_child(row)
	var t := UITheme.title("Troopers: %d/%d" % [_who.size(), Works.MOST], 18, UITheme.AMBER_TEXT if not _who.is_empty() else UITheme.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var n := _who.size()
	var one := Works.turns(id, 1)
	row.add_child(UITheme.title("Turns: %d" % Works.turns(id, n) if n > 0 else ("Turns: %d to %d" % [Works.turns(id, Works.MOST), one] if one > Works.turns(id, Works.MOST) else "Turns: %d" % one),
		18, UITheme.GREEN if n > 0 else UITheme.MUTED))
	col.add_child(_men())
	var why := _said if _said != "" else _locked()
	var same := Works.on(id) and _same()
	_go.text = ("Stop work" if _who.is_empty() and Works.hands() > 0 else "Change troopers") if Works.on(id) else String(j.do)
	_go.disabled = _locked() != "" or same or _who.is_empty() and not Works.on(id)
	col.add_child(UITheme.label(why if why != "" else "At work: not available for missions", 14, UITheme.GOLD if why != "" else UITheme.MUTED))
	Sfx.wire_buttons(_pane)


## Is that who's at it already?
func _same() -> bool:
	var now := Works.crew()
	return now.size() == _who.size() and _who.all(func(t): return now.any(func(m): return is_same(m, t)))


## What it takes, in green what you have enough of.
func _price(j: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var needs := [["credit", "Credits", int(j.credits), int(Game.credits[Game.REPUBLIC])], ["crate", "Supplies", int(j.supplies), Game.econ.supplies()]]
	if int(j.get("wrecks", 0)) > 0:
		needs.append(["droid", "Droid wrecks", int(j.wrecks), Works.wrecks(id)])
	for e in needs:
		var ok: bool = e[3] >= e[2]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.GREEN if ok else UITheme.GOLD, 0.6), 10, 8))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 9)
		p.add_child(r)
		r.add_child(UITheme.line_icon(e[0], 24, UITheme.GREEN if ok else UITheme.GOLD))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		r.add_child(v)
		v.add_child(UITheme.title("%s: %d" % [e[1], e[2]], 16))
		v.add_child(UITheme.label("You have: %d" % e[3], 13, UITheme.MUTED if ok else UITheme.GOLD))
	return row


## Everybody aboard, by detachment.
func _men() -> Control:
	_tiles = []
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines := 0.0
	var last := {}
	var grid: GridContainer
	for e in _all:
		if grid == null or not is_same(e.sq, last):
			last = e.sq
			rows.add_child(UITheme.label(String(e.sq.name), 14, UITheme.MUTED))
			grid = GridContainer.new()
			grid.columns = COLS
			grid.add_theme_constant_override("h_separation", 6)
			grid.add_theme_constant_override("v_separation", 6)
			rows.add_child(grid)
			lines += 26.0
		if grid.get_child_count() % COLS == 0:
			lines += TILE.y + 6.0
		grid.add_child(_tile(e))
	if _all.is_empty():
		rows.add_child(UITheme.label("Troopers aboard: none", 15, UITheme.MUTED))
		lines = 30.0
	var sc := ScrollContainer.new()
	sc.name = "Men"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size.y = minf(lines, 392.0)
	sc.add_child(rows)
	(func():
		if is_instance_valid(sc):
			sc.scroll_vertical = _scrolled).call_deferred()
	return sc


func _tile(e: Dictionary) -> Button:
	var t: Dictionary = e.t
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = TILE
	b.clip_contents = true
	b.pressed.connect(func(): _toggle(e))
	var i := _tiles.size()
	_tiles.append([b, e])
	_paint(i)
	var row := HBoxContainer.new()
	UITheme.fill(row)
	row.offset_left = 7
	row.offset_right = -7
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var hurt: bool = t.get("wounded", false)
	var pic := HoloHeads.bust(t, 40, HoloHeads.HURT if hurt else HoloHeads.BLUE)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var on := _picked(t)
	for l: Label in [UITheme.title(String(t.name), 15, UITheme.AMBER_TEXT if on else (UITheme.TEXT if e.why == "" else UITheme.MUTED)),
			UITheme.label(String(e.why) if e.why != "" else String(Classes.info(Classes.of(t)).name), 12, UITheme.ACCENT if hurt else (UITheme.GOLD if e.why != "" else UITheme.MUTED))]:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	b.tooltip_text = "%s, %s" % [t.name, String(Classes.info(Classes.of(t)).name)] + (", %s" % String(e.why).to_lower() if e.why != "" else "")
	return b


func _picked(t: Dictionary) -> bool:
	return _who.any(func(m): return is_same(m, t))


func _paint(i: int) -> void:
	var b: Button = _tiles[i][0]
	var on := _picked(_tiles[i][1].t)
	var free: bool = _tiles[i][1].why == ""
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	if not on:
		sb.bg_color = Color(UITheme.PANEL, 0.6 if free else 0.35)
		sb.border_color = Color(UITheme.LINE, 0.55 if free else 0.25)
	if i == _at:
		sb.border_color = Color.WHITE
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb if st != "hover" or on or not free else UITheme.hover_box())
