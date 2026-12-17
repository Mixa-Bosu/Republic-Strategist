extends Control
## The Story menu: how the war is going, how far the story has come, and a
## card for every story character with how much they like you and how far
## along their own storyline is. Talk to anyone from here.

signal talk_requested(id: String)

var _war: TextureProgressBar
var _war_lbl: Label
var _story: TextureProgressBar
var _story_lbl: Label
var _grid: GridContainer


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.985)
	UITheme.fill(bg)
	add_child(bg)
	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 24
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 14)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	root.add_child(head)
	head.add_child(UITheme.label("STORY", 34, UITheme.ORANGE))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UITheme.button("✕ Close", close))

	# The two big numbers: the war, and the story.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	var w := _meter("WAR EFFORT", "Half how much of the galaxy the Republic holds, half the Separatist strongholds you've taken. 100% = the sector is won.", "blue")
	_war = w[0]
	_war_lbl = w[1]
	top.add_child(w[2])
	var s := _meter("STORY", "All the story chapters you've played with your clones, together.", "gold")
	_story = s[0]
	_story_lbl = s[1]
	top.add_child(s[2])

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_grid)
	root.add_child(UITheme.label("CLICK A CARD TO TALK   ·   RIGHT-CLICK ANYTHING: HELP   ·   ESC  BACK", 13, UITheme.MUTED))


func _meter(title: String, help: String, colour: String) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("help", help)
	var col := VBoxContainer.new()
	p.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	var t := UITheme.label(title, 16, UITheme.MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var n := UITheme.label("", 30, UITheme.TEXT)
	n.add_theme_font_override("font", UITheme.kfont())
	row.add_child(n)
	var b := UITheme.bar(colour, 22)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(b)
	return [b, n, p]


func open() -> void:
	show()
	move_to_front()
	_rebuild()


func close() -> void:
	hide()
	for c in _grid.get_children():
		c.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	_war.value = Game.war_pct() * 100.0
	_war_lbl.text = "%d%%" % int(Game.war_pct() * 100.0)
	_story.value = Game.story_pct() * 100.0
	_story_lbl.text = "%d%%" % int(Game.story_pct() * 100.0)
	for c in _grid.get_children():
		c.queue_free()
	for id in ["minks", "rook", "hunker", "kaela", "tessek", "vale", "winks", "pike", "sully", "torque"]:
		_grid.add_child(_card(id))


func _card(id: String) -> Control:
	var info := Cast.info(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(228, 372)
	b.set_meta("help", "%s: %s" % [info.name, info.bio])
	b.pressed.connect(func(): talk_requested.emit(id))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	UITheme.fill(col)
	col.offset_left = 10
	col.offset_top = 10
	col.offset_right = -10
	col.offset_bottom = -10
	b.add_child(col)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.14, 0.26, 0.44), 6))
	col.add_child(frame)
	var pic := CastPortrait.make(id, 150, false)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_child(pic)
	if Game.has_new_talk(id):
		var nw := UITheme.label("!  NEW", 12, UITheme.ORANGE)
		nw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(nw)
	var nm := UITheme.label(String(info.name).to_upper(), 16, Color(info.col))
	nm.add_theme_font_override("font", UITheme.kfont())
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nm)
	var rl := UITheme.label(String(info.role), 12, UITheme.MUTED)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rl)
	var r := Game.rel(id)
	col.add_child(_small("Relationship · %s" % Cast.rel_name(r), r, "gold"))
	var plot: Array = Talks.PLOT.get(id, [])
	var done := 0
	for c in plot:
		if Game.story.get("done", {}).has(c.id):
			done += 1
	col.add_child(_small("Story · %d/%d chapters" % [done, plot.size()], Game.plot_pct(id) * 100.0, "blue"))
	var next: Dictionary = Game.next_plot(id)
	var hint := ""
	if not next.is_empty():
		hint = "Ready: \"%s\"" % next.title
	elif done < plot.size():
		var c: Dictionary = plot[done]
		hint = "Next chapter later in the war" if Game.rel(id) >= int(c.rel) else "Needs a better relationship"
	else:
		hint = "Story complete"
	var hl := UITheme.label(hint, 11, UITheme.ORANGE if not next.is_empty() else UITheme.MUTED, true)
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(hl)
	return b


func _small(title: String, v: float, colour: String) -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 1)
	var l := UITheme.label(title, 11, UITheme.TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(l)
	var b := UITheme.bar(colour, 12)
	b.value = v
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(b)
	return col
