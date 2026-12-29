class_name ColdPick
extends VetPick
## Who comes along to Cold Store Nine, on VetPick's page. Three times:
##   open_for("down")    who goes down with you. The rest stay on the Mixoo-1
##   open_for("two")     two of them for the alarm posts, with Commander Bulwark.
##                       In the camp it lies over the scene and can be put off
##   open_for("board")   who goes with Rook, Vale and Chime, out of the rest.
##                       Nobody has to: the three go on their own if you like

signal chosen_men(who: Array)

var what := "down"
var over_camp := false
var _stage: TeamStage          ## the ones who go, standing on the projector
var _care: VBoxContainer       ## is there a medic with them, and who dies if there is none
var _back: TextureRect         ## behind the second page: nothing but dark blue


## (Nobody says anything here, so the list has the room of VetPick's box too.)
func _ready() -> void:
	super()
	_pane.offset_bottom = -84
	_stage = TeamStage.new()
	_stage.anchor_right = 1.0
	_stage.anchor_bottom = 1.0
	_stage.offset_left = LEFT + WIDE + 10
	_stage.offset_right = -20
	_stage.offset_top = 60
	_stage.offset_bottom = -84
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	move_child(_stage, 0)
	var dark := Gradient.new()
	dark.colors = PackedColorArray([Color("0d2a44"), Color("050d18"), Color("02060c")])
	dark.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = dark
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.68, 0.72)
	tex.fill_to = Vector2(0.68, -0.35)
	_back = TextureRect.new()
	_back.texture = tex
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_back)
	add_child(_back)
	move_child(_back, 0)
	hidden.connect(func(): _stage.wake(false))


func open_for(which: String, over_scene := false) -> void:
	what = which
	over_camp = over_scene
	chosen.clear()
	_queue.clear()
	_say_nothing()
	_foot.get_child(0).visible = what == "down" or over_camp      # ("Not yet")
	match what:
		"down":
			_free = Cold.free_men()
		"two":
			_free = Cold.standing()
			chosen = _free.duplicate() if _free.size() <= Cold.LEAST else []
		"board":
			_free = Cold.left_aboard()
	_back.visible = what != "down" and not over_camp
	_stage.wake(true)
	show()
	_frame()
	_fill()
	if what == "board":      # (up out of the black the chase ends in)
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _need() -> int:
	return mini(Cold.LEAST, _free.size()) if what != "board" else 0


func _most() -> int:
	return mini({"down": Cold.most(), "two": Cold.LEAST, "board": Cold.fill()}[what], _free.size())


func _leave() -> void:
	if chosen.size() < _need():
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	hide()
	var out := chosen.duplicate()
	out.sort_custom(TeamSize.before)
	chosen_men.emit(out)


func close() -> void:
	if what == "down" or over_camp:
		super()


## Over the camp its keys are its own: the scene behind it doesn't turn a line on
## Enter, nor open the pause menu on Esc.
func _input(event: InputEvent) -> void:
	if over_camp and is_visible_in_tree() and event is InputEventKey and event.pressed and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if not event.echo:
			super._unhandled_input(event)
		get_viewport().set_input_as_handled()


## (Where there is no way back, Esc is the pause menu: ColdRun.)
func _unhandled_input(event: InputEvent) -> void:
	if what != "down" and not over_camp and event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		return
	super(event)


## The page's own frame, once as it opens. (The list is filled again with every
## click: in here it stays where you have scrolled it.)
func _frame() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_pane.add_child(col)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	col.add_child(names)
	names.add_child(UITheme.title({"down": "Who comes down", "two": "Two men", "board": "Who goes"}[what], 24))
	names.add_child(UITheme.label({"down": "Cold Store Nine, Umbara", "two": "Alarm posts, Cold Store Nine", "board": "General Renn's ship"}[what], 15, UITheme.GOLD))
	if what == "two":
		names.add_child(UITheme.label("With them: Commander Bulwark, 1 trooper of the 38th", 15, UITheme.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 6)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(all)
	if what == "board":
		all.add_child(UITheme.label("Must live: 3", 14, UITheme.MUTED))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		all.add_child(row)
		for t in Cold.three():
			row.add_child(_fixed(t))
	all.add_child(UITheme.label("%s: %d" % [{"down": "Free to pick", "two": "Down here", "board": "Left on the Mixoo-1"}[what], _free.size()], 14, UITheme.MUTED))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_child(_list)
	_care = VBoxContainer.new()
	_care.add_theme_constant_override("separation", -1)
	_care.tooltip_text = TeamStats.CARE
	_care.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(_care)


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in _free.size():
		_list.add_child(_row(_free[i], i, _free[i] in chosen))
	Sfx.wire_buttons(_pane)
	_tally()
	var go := chosen.duplicate()
	go.sort_custom(TeamSize.before)
	go = (Cold.three() if what == "board" else []) + go
	_stage.show_men(go, what == "board")
	_cares(go)


## The rule every ground fight has (Downed), for the ones who are picked.
func _cares(go: Array) -> void:
	for c in _care.get_children():
		_care.remove_child(c)
		c.queue_free()
	for e in TeamStats.care(go):
		var l := UITheme.label("%s: %s" % [e[0], e[1]], 15, UITheme.AMBER_TEXT if e[2] else UITheme.MUTED)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_care.add_child(l)


func _seat(t: Dictionary, px: int) -> Control:
	var seat: PanelContainer = super(t, px)
	TeamStats.scar_on(seat, t)
	return seat


## One of the three who go whatever you pick.
func _fixed(t: Dictionary) -> Control:
	var b := _slab(true)
	b.disabled = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := _inside(b)
	row.add_child(_seat(t, 52))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(who)
	who.add_child(UITheme.title(Cast.short_of(String(t.cast)), 19, UITheme.AMBER_TEXT))
	who.add_child(UITheme.label(String(Classes.info(Classes.of(t)).get("name", "Infantry")), 14))
	return b


func _tally() -> void:
	_count.text = "Picked: %d of %d" % [chosen.size(), _most()] if not _free.is_empty() else ""
	if chosen.size() < _need():
		_count.text += ". At least: %d" % _need()      # (why there is no going yet)
	elif what == "down":
		_count.text += ". Staying on the Mixoo-1: %d" % (_free.size() - chosen.size())
	_go.disabled = chosen.size() < _need()


func _toggle(t: Dictionary) -> void:
	for i in chosen.size():
		if is_same(chosen[i], t):
			chosen.remove_at(i)
			_fill()
			return
	if chosen.size() >= _most():
		if chosen.is_empty():
			return
		chosen.pop_back()        # (one more takes the last one's place)
	chosen.append(t)
	_fill()
