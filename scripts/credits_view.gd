class_name CreditsView
extends Control
## The credits (Casper, Dec 23: "one on the main menu with every artist on
## it"). The title screen's Credits button opens it: the parts of the game on
## the left, the people on the right, each with what they made. A click on a
## work or a name opens its page in the browser. Who is in it: credits.gd.

const LEFT := 232.0
const RIGHT := 872.0
const TALL := 616.0
const INNER := RIGHT - 40.0 - 16.0     # what a card row may use (pane padding, scroll bar)

var _left: GlassPane
var _right: GlassPane
var _menu: VBoxContainer
var _box: VBoxContainer
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _pick := 0
var _text := ""                        ## the licence text that is open


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	UITheme.fill(dim)
	add_child(dim)
	_left = GlassPane.new(0.05, true, 14)
	_right = GlassPane.new(-0.03, true, 20)
	var all := LEFT + 22.0 + RIGHT
	for p in [[_left, -all * 0.5, LEFT], [_right, all * 0.5 - RIGHT, RIGHT]]:
		var g: GlassPane = p[0]
		g.anchor_left = 0.5
		g.anchor_right = 0.5
		g.anchor_top = 0.5
		g.anchor_bottom = 0.5
		g.offset_left = p[1]
		g.offset_right = p[1] + p[2]
		g.offset_top = -TALL * 0.5 - 8.0
		g.offset_bottom = TALL * 0.5 - 8.0
		add_child(g)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 4)
	_left.add_child(_menu)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_right.add_child(_box)
	_build_menu()
	Sfx.wire_buttons(_menu)
	hide()


func open(at := 0) -> void:
	_go(at)
	# A title tile that was clicked before keeps the keys: Space would press it
	# and the arrows would walk along the tiles, all behind this page.
	get_viewport().gui_release_focus()
	show()
	move_to_front()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_ESCAPE:
			if event.echo:
				return
			close()
		KEY_UP, KEY_W:
			_go(posmod(_pick - 1, _tabs.size()))
		KEY_DOWN, KEY_S:
			_go(posmod(_pick + 1, _tabs.size()))
		KEY_PAGEUP:
			_scroll.scroll_vertical -= int(_scroll.size.y * 0.8)
		KEY_PAGEDOWN, KEY_SPACE:
			_scroll.scroll_vertical += int(_scroll.size.y * 0.8)
		_:
			return
	get_viewport().set_input_as_handled()


# ================================================================ the parts

func _build_menu() -> void:
	var head := HBoxContainer.new()
	_menu.add_child(head)
	var t := UITheme.title("Credits", 30)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.key_cap("Esc", Color("d8f3ff"), 13))
	for i in Credits.SECTIONS.size() + 1:
		var last := i == Credits.SECTIONS.size()
		var b := UITheme.icon_button("book" if last else String(Credits.SECTIONS[i].icon),
			"Licences" if last else String(Credits.SECTIONS[i].name), _go.bind(i), 19)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu.add_child(b)
		_tabs.append(b)
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(push)
	var back := UITheme.icon_button("left", "Back", close)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.custom_minimum_size.y = 40
	_menu.add_child(back)


func _go(i: int) -> void:
	_pick = i
	for k in _tabs.size():
		UITheme.tab_style(_tabs[k], k == i)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:      # thirteen of them have to fit
			var sb: StyleBox = _tabs[k].get_theme_stylebox(st)
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
		_tabs[k].add_theme_color_override("icon_normal_color", UITheme.AMBER_TEXT if k == i else UITheme.LINE)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	if i < Credits.SECTIONS.size():
		_build_people(Credits.SECTIONS[i])
	else:
		_build_licences()
	for c in _box.get_children():      # (not _box itself: that adds a connection every time)
		Sfx.wire_buttons(c)


# ================================================================ the people

func _head(text: String, sub: String) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_box.add_child(col)
	col.add_child(UITheme.title(text, 26))
	if sub != "":
		col.add_child(UITheme.label(sub, 16, UITheme.MUTED))


func _build_people(s: Dictionary) -> void:
	_head(String(s.name), String(s.get("sub", "")))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	var people: Array = s.people
	if people.size() == 1:
		_scroll.add_child(_card(people[0], INNER, 2))
	else:
		# Two columns, each card on the shorter one, so the order still reads
		# from the top down.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_scroll.add_child(row)
		var cols: Array = []
		var tall := [0.0, 0.0]
		for k in 2:
			var c := VBoxContainer.new()
			c.custom_minimum_size.x = (INNER - 12.0) * 0.5
			c.add_theme_constant_override("separation", 10)
			row.add_child(c)
			cols.append(c)
		for p in people:
			var k := 0 if tall[0] <= tall[1] else 1
			var card := _card(p, (INNER - 12.0) * 0.5, 1)
			cols[k].add_child(card)
			tall[k] += card.get_combined_minimum_size().y + 10.0
	if s.has("note"):
		_box.add_child(UITheme.label(String(s.note), 15, UITheme.MUTED, true))


## One person: the name, then what they made.
func _card(p: Dictionary, wide: float, columns: int) -> Control:
	var pane := PanelContainer.new()
	pane.custom_minimum_size.x = wide
	pane.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.BLUE, 0.4), 9, 10))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	pane.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var name_l := UITheme.title(String(p.who), 20)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(name_l)
	if String(p.get("url", "")) != "":
		var b := UITheme.icon_button("person", "Page", _open.bind(String(p.url)), 15)
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = String(p.url)
		b.set_meta("help", "")      # no help box from Hunker on a right click
		_slim(b)
		top.add_child(b)
	var works := GridContainer.new()
	works.columns = columns
	works.add_theme_constant_override("h_separation", 10)
	works.add_theme_constant_override("v_separation", 4)
	col.add_child(works)
	var each := (wide - 20.0 - 10.0 * (columns - 1)) / columns
	for w in p.works:
		works.add_child(_work(w, each))
	if p.has("names"):
		col.add_child(_small(", ".join(p.names), wide - 20.0))
	if p.has("note"):
		col.add_child(_small(String(p.note), wide - 20.0))
	return pane


func _small(text: String, wide: float) -> Label:
	var l := UITheme.label(text, 14, UITheme.MUTED, true)
	l.custom_minimum_size.x = wide
	l.add_theme_constant_override("line_spacing", -4)
	return l


func _slim(b: Button) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = UITheme.btn_box(8) if st == "normal" else UITheme.hover_box(8)
		if st == "normal":
			sb.bg_color = Color(UITheme.BLUE_DEEP, 0.35)
			sb.border_color = Color(UITheme.BLUE, 0.45)
		sb.set_border_width_all(1)
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, sb)


## One work: what it is in the game over its own title, the licence beside it.
func _work(w: Array, wide: float) -> Control:
	var what := String(w[0])
	var title := String(w[1]) if w.size() > 1 else ""
	var url := String(w[2]) if w.size() > 2 else ""
	var lic := String(w[3]) if w.size() > 3 else ""
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(wide, 46 if title != "" else 28)
	var idle := UITheme.box(Color(UITheme.BLUE_DEEP, 0.0), Color.TRANSPARENT, 7, 0)
	var lit := UITheme.box(Color(0.13, 0.46, 0.68, 0.7), Color("d8f3ff"), 7, 0)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, lit if url != "" and st in ["hover", "pressed"] else idle)
	if url != "":
		b.pressed.connect(_open.bind(url))
		b.tooltip_text = "%s\n%s" % [title, url]
		b.set_meta("help", "")
	else:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	UITheme.fill(h)
	h.offset_left = 6
	h.offset_right = -6
	b.add_child(h)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -5)
	h.add_child(v)
	for row in ([[what, 14, UITheme.MUTED], [title, 17, UITheme.TEXT]] if title != "" else [[what, 16, UITheme.TEXT]]):
		var l := UITheme.label(String(row[0]), int(row[1]), row[2])
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	if lic != "":
		var c := UITheme.label(lic, 13, UITheme.LINE)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(c)
	if url != "":
		h.add_child(UITheme.line_icon("right", 14, Color(UITheme.LINE, 0.7)))
	return b


## A page in the browser. Only web addresses, whatever is in the list.
func _open(url: String) -> void:
	if url.begins_with("https://") or url.begins_with("http://"):
		OS.shell_open(url)


# ================================================================ the licences

func _build_licences() -> void:
	_head("Licences", "What each licence allows, and the full texts")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.BLUE, 0.4), 9, 6))
	_box.add_child(card)
	card.add_child(grid)
	for id in Credits.MEANS:
		grid.add_child(_work([Credits.MEANS[id], id, Credits.LICENCES[id]], (INNER - 6.0) * 0.5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_box.add_child(row)
	var texts := LicenceTexts.all()
	if _text == "":
		_text = String(texts.keys()[0])
	for id in texts:
		var b := UITheme.button(String(id), func():
			_text = id
			_go(_pick))
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.tab_style(b, id == _text)
		row.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(_scroll)
	_scroll.add_child(_small((texts[_text] as Callable).call(), INNER))
