class_name SystemMenu
extends Control
## The game menu: pause, save and load. Esc on foot opens it; the title screen's
## Load tile opens its load page.
##
## In the glass look: the ship blurs behind two panes. On the left what you can
## do, on the right how the war stands, or your saves when you pick those.
## The war stays paused while it's open.
##
## In the middle of a ground battle everything on the field stands still behind
## it, and the right pane shows how the fight stands. There is no saving there.

signal load_requested(slot: String)
signal exit_requested           ## back to the title screen
signal help_requested
signal sync_requested           ## read the clone army tracker again
signal dev_requested
signal closed

const LEFT := 300.0
const RIGHT := 560.0
const TALL := 520.0
const BLUR := "
shader_type canvas_item;
uniform sampler2D under : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 deep : source_color = vec4(0.0, 0.035, 0.08, 1.0);
uniform float dark = 0.52;
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		c += textureLod(under, SCREEN_UV + vec2(cos(a), sin(a) * 1.6) * 0.006, 3.0).rgb;
	}
	COLOR = vec4(mix(c / 8.0, deep.rgb, dark), 1.0);
}
"
## What a save is, by its slot: icon.
const KIND := [["last", "play"], ["quick", "bolt"], ["auto", "ff"], ["save", "flag"], ["test", "wrench"]]

var _left: GlassPane
var _right: GlassPane
var _menu: VBoxContainer
var _box: VBoxContainer
var _page := "main"
var _in_game := true           ## false: opened from the title (load only)
var _name_edit: LineEdit
var _note: Label
var _rows: Array = []          ## [{button, icon, label, page}]
var _pick := 0                 ## the row the keys are on
var _sure := ""                ## the slot whose delete or write-over was clicked once
var _fight: Node = null        ## battle.gd, when it was opened over a fight
var _frozen := false
var _speed := 1.0              ## how fast time went when it was frozen


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visibility_changed.connect(_freeze)
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = BLUR
	dim.material = sm
	UITheme.fill(dim)
	add_child(dim)
	_left = GlassPane.new(0.05, true, 16)
	_right = GlassPane.new(-0.04, true, 20)
	for p in [_left, _right]:
		p.anchor_left = 0.5
		p.anchor_right = 0.5
		p.anchor_top = 0.5
		p.anchor_bottom = 0.5
		p.offset_top = -TALL * 0.5 - 6.0
		p.offset_bottom = TALL * 0.5 - 6.0
		add_child(p)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 7)
	_left.add_child(_menu)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_right.add_child(_box)
	hide()


## in_game false = from the title screen: only the load page. fight: the ground
## battle under it, which stops until this is shut.
func open(page := "main", in_game := true, fight: Node = null) -> void:
	_fight = fight
	_in_game = in_game
	_page = page
	_pick = 0
	_left.visible = in_game
	var all := LEFT + 26.0 + RIGHT if in_game else RIGHT
	_left.offset_left = -all * 0.5
	_left.offset_right = -all * 0.5 + LEFT
	_right.offset_left = all * 0.5 - RIGHT
	_right.offset_right = all * 0.5
	_build_menu()
	_build()
	show()
	move_to_front()
	modulate.a = 0.0
	create_tween().set_ignore_time_scale().tween_property(self, "modulate:a", 1.0, 0.12)


## A fight stands still from the moment this covers it until it's gone, however
## it goes. (The tree's own pause stops what moves, the clock's speed the timers:
## those run on through a pause.)
func _freeze() -> void:
	var on := visible and _fight != null
	if on == _frozen or not is_inside_tree():
		return
	_frozen = on
	if on:
		_speed = Engine.time_scale
	get_tree().paused = on
	Engine.time_scale = 0.0 if on else _speed


func close() -> void:
	hide()
	closed.emit()


func _go(page: String) -> void:
	_page = page
	_sure = ""
	_build()
	_mark()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_ESCAPE:
			if event.echo:
				return
			if _page != "main" and _in_game:
				_go("main")
			else:
				close()
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			if not _in_game:
				return
			var by := -1 if event.keycode in [KEY_UP, KEY_W] else 1
			_pick = posmod(_pick + by, _rows.size())
			while (_rows[_pick].button as Button).disabled:
				_pick = posmod(_pick + by, _rows.size())
			_mark()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _in_game or event.echo:
				return
			(_rows[_pick].button as Button).pressed.emit()
		_:
			return
	get_viewport().set_input_as_handled()


# ================================================================ the left pane

func _build_menu() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	_rows.clear()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_menu.add_child(head)
	var t := UITheme.title("Paused", 30)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UITheme.key_cap("Esc", Color("d8f3ff"), 13))
	_gap(4)
	_row("play", "Resume", close, "main")
	if _fight == null:
		var sv := _row("flag", "Save game", func(): _go("save"), "save")
		sv.disabled = Game.phase == "new" or not Game.can_save()
		if sv.disabled:
			sv.tooltip_text = Game.save_block()
			sv.modulate.a = 0.5
	_row("up", "Load game", func(): _go("load"), "load")
	if _fight != null:
		if _fight.standing().get("log", false):
			_row("list", "Battle log", func():
				close()
				_fight.hud.show_log(true))
		_row("book", "Help", func(): help_requested.emit())      # (over this, so the fight goes on waiting)
	else:
		_row("book", "Help", func(): _leave(help_requested))
		# Only tracker campaigns sync: the others get their clones from Kamino.
		if Game.json_led and not Game.in_scene:
			_row("person", "Sync tracker", func(): _leave(sync_requested))
		_row("wrench", "Developer", func(): _leave(dev_requested))
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(push)
	if _fight != null:
		_walk_out("left", "Title screen", func():
			hide()
			exit_requested.emit())
		_walk_out("x", "Quit game", func(): get_tree().quit())
	else:
		_row("left", "Title screen", func():
			Game.save_game()
			hide()
			exit_requested.emit()).tooltip_text = "Saves first"
		_row("x", "Quit game", func():
			Game.save_game()
			get_tree().quit()).tooltip_text = "Saves first"
	_mark()


## A way out in the middle of a fight, which isn't saved: asked twice.
func _walk_out(icon: String, text: String, go: Callable) -> void:
	var at := _rows.size()
	var kept: bool = _fight.standing().get("chapter", false)
	var b := _row(icon, text, func():
		var l: Label = _rows[at].label
		if l.text == text:
			l.text = "Back to the last save. Sure?" if kept else "Battle is lost. Sure?"
		else:
			go.call())
	b.tooltip_text = String(_fight.standing().get("saved", "Saved: beginning of this part")) if kept else "This battle is not saved"
	b.mouse_exited.connect(func(): (_rows[at].label as Label).text = text)


func _leave(to: Signal) -> void:
	close()
	to.emit()


func _gap(h: float, box: Control = _menu) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = h
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(g)


func _row(icon: String, text: String, on: Callable, page := "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 44
	b.pressed.connect(on)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 13)
	UITheme.fill(h)
	h.offset_left = 14
	h.offset_right = -10
	b.add_child(h)
	var i := UITheme.line_icon(icon, 21)
	h.add_child(i)
	var l := UITheme.label(text, 18)
	l.add_theme_font_override("font", UITheme.font(600))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	_menu.add_child(b)
	var at := _rows.size()
	b.mouse_entered.connect(func():
		_pick = at
		_mark())
	_rows.append({"button": b, "icon": i, "label": l, "page": page})
	return b


## Amber on the row you're on, and an amber mark on the page that is open.
func _mark() -> void:
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var on := i == _pick
		var here: bool = r.page != "" and r.page == _page and _page != "main"
		var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
		if not on:
			sb.bg_color = Color(UITheme.BLUE_DEEP, 0.3)
			sb.border_color = UITheme.GOLD if here else Color(UITheme.BLUE, 0.4)
			sb.set_border_width_all(1)
		for st in ["normal", "hover", "pressed", "disabled"]:
			(r.button as Button).add_theme_stylebox_override(st, sb)
		(r.icon as TextureRect).modulate = UITheme.AMBER_TEXT if on or here else UITheme.LINE
		(r.label as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if on or here else UITheme.TEXT)


# ================================================================ the right pane

func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_note = null
	match _page:
		"save":
			_build_save()
		"load":
			_build_load()
		_ when _fight != null:
			_build_fight()
		_:
			_build_war()


func _head(text: String, sub: String) -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_box.add_child(col)
	col.add_child(UITheme.title(text, 26))
	_note = UITheme.label(sub, 16, UITheme.MUTED)
	col.add_child(_note)


## How the fight stands: the mission box and the count of heads.
func _build_fight() -> void:
	var f: Dictionary = _fight.standing()
	if f.get("chapter", false):
		# (A part of the Christophsis chapter: VetRun.)
		_head(String(f.title), String(f.place))
		_line("flag", String(f.get("saved", "Saved: beginning of this part")))
		_foot([["Esc", "Resume"]])
		return
	_head(String(f.title), "%s, round %d" % [f.place, int(f.round)])
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for s in [["helmet", int(f.up), "Clones up", UITheme.TEXT], ["med", int(f.down), "Clones down", UITheme.ACCENT if int(f.down) > 0 else UITheme.MUTED],
			["droid", int(f.wrecked), "Droids down", UITheme.TEXT]]:
		grid.add_child(_tile(s[0], s[1], s[2], s[3]))
	var steps := RichTextLabel.new()
	steps.bbcode_enabled = true
	steps.fit_content = true
	steps.scroll_active = false
	steps.add_theme_font_size_override("normal_font_size", 17)
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(steps)
	BattleHud.write_goals(steps, f, 16)
	var last := Saves.newest(Game.test_campaign())
	_line("flag", "Battles are not saved. Last save: %s" % (Saves.when_text(float(last.saved_at)) if not last.is_empty() else "none"))
	_foot([["Tab", "Next clone"], ["1-8", "Actions"], ["Esc", "Resume"]])


## How the war stands, in numbers.
func _build_war() -> void:
	if Game.phase == "new":
		_head("No campaign yet", "")
	else:
		_head(Saves.chapter_text(Game.save_data()), "Turn %d, %s" % [Game.turn, Game.day_text().to_lower().replace(" · ", ", ")])
	var men := 0
	var hurt := 0
	var ships := 0
	for a in Game.armies:
		if a.faction != Game.REPUBLIC:
			continue
		ships += 1 if a.get("ship", "") != "" else 0
		for sq in a.squads:
			for t in sq.troopers:
				men += 1
				hurt += 1 if t.get("wounded", false) else 0
	var worlds := Game.planets.values().filter(func(p): return p.owner == Game.REPUBLIC).size()
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	for s in [["planet", worlds, "World held" if worlds == 1 else "Worlds held", UITheme.TEXT], ["helmet", men, "Clones", UITheme.TEXT], ["ship", ships, "Ship" if ships == 1 else "Ships", UITheme.TEXT],
			["med", hurt, "Wounded", UITheme.ACCENT if hurt > 0 else UITheme.MUTED], ["star", Game.fallen.size(), "Fallen", UITheme.TEXT if not Game.fallen.is_empty() else UITheme.MUTED],
			["credit", int(Game.credits.get(Game.REPUBLIC, 0)), "Credits", UITheme.TEXT]]:
		grid.add_child(_tile(s[0], s[1], s[2], s[3]))
	var next := _next_goal()
	if next != "":
		_line("target", next)
	var last := Saves.newest(Game.test_campaign())
	_line("check" if not last.is_empty() else "flag", "Last saved %s" % Saves.when_text(float(last.saved_at)) if not last.is_empty() else "No save yet")
	_foot([["F5", "Quicksave"], ["F9", "Quickload"], ["Space", "Pause the war"]])


## The bottom of the pane: the voices, the picture, and the keys worth knowing.
func _foot(list: Array) -> void:
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(push)
	_box.add_child(_voices())
	_box.add_child(_picture())
	_box.add_child(_blur())
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 8)
	_box.add_child(keys)
	for k in list:
		keys.add_child(UITheme.key_cap(k[0], Color(UITheme.LINE, 0.8), 12))
		var l := UITheme.label(k[1], 14, UITheme.MUTED)
		l.custom_minimum_size.x = 92
		keys.add_child(l)


## What the story wants from you now, in the words the hub uses.
static func _next_goal() -> String:
	if Game.phase != "campaign":
		return ""
	var list: Array = Prologue.objectives() if Prologue.active() else ChipStory.objectives() + SideStories.objectives()
	for o in list:
		if not o.done:
			return String(o.text)
	return ""


func _line(icon: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	row.add_child(UITheme.line_icon(icon, 20, UITheme.LINE))
	var l := UITheme.label(text, 16, UITheme.TEXT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)


func _tile(icon: String, n: int, word: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), Color(UITheme.BLUE, 0.45), 9, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(UITheme.line_icon(icon, 28, UITheme.LINE))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	v.add_child(UITheme.title(_thousands(n), 27, col))
	v.add_child(UITheme.label(word, 14, UITheme.MUTED))
	return p


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ",")
	return ("-" if n < 0 else "") + s


## The clones' voices: off, quiet or on.
func _voices() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(UITheme.line_icon("comm", 21, UITheme.LINE))
	var l := UITheme.label("Voices", 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for i in Voice.LEVELS.size():
		var b := UITheme.button(String(Voice.LEVELS[i]), func():
			Voice.set_level(i)
			_build()
			Voice.grunt("minks", "ready"))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(82, 36)
		UITheme.tab_style(b, Voice.level() == i)
		h.add_child(b)
	return h


## How finely it's drawn: tried out at once, right behind the menu.
func _picture() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(UITheme.line_icon("eye", 21, UITheme.LINE))
	var l := UITheme.label("Picture", 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for i in Picture.LEVELS.size():
		var b := UITheme.button(String(Picture.LEVELS[i]), func():
			Picture.set_level(i, get_tree())
			_build())
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(82, 36)
		b.tooltip_text = Picture.ABOUT[i]
		UITheme.tab_style(b, Picture.level() == i)
		h.add_child(b)
	return h


## Whether the picture drags behind as you turn.
func _blur() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(UITheme.line_icon("ff", 21, UITheme.LINE))
	var l := UITheme.label("Motion blur", 17)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for yes: bool in [false, true]:
		var b := UITheme.button("On" if yes else "Off", func():
			Picture.set_drags(yes)
			_build())
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(82, 36)
		UITheme.tab_style(b, Picture.drags() == yes)
		h.add_child(b)
	return h


# ---------------------------------------------------------------- save, load

func _build_save() -> void:
	_head("Save game", "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.text = "%s, turn %d" % [Saves.chapter_text(Game.save_data()), Game.turn]
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size.y = 44
	_name_edit.max_length = 48
	row.add_child(_name_edit)
	var go := UITheme.call_to(UITheme.button("Save", func():
		var n := _name_edit.text.strip_edges()
		Saves.save_new(n if n != "" else "Saved game")
		_build()
		Sfx.play("game_saved")
		_say("Saved.")))
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(110, 44)
	row.add_child(go)
	_name_edit.text_submitted.connect(func(_t): go.pressed.emit())
	var mine := Saves.list().filter(func(m): return String(m.slot).begins_with("save_") and bool(m.get("test", false)) == Game.test_campaign())
	_box.add_child(_slots(mine, true))


func _build_load() -> void:
	_head("Load game", "Newest first")
	_box.add_child(_slots(Saves.list(), false))
	if not _in_game:
		var b := UITheme.key_button("Esc", "Back", close)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_box.add_child(b)


func _say(text: String) -> void:
	if _note != null and is_instance_valid(_note):
		_note.text = text
		_note.add_theme_color_override("font_color", UITheme.GREEN)


## The list of saves. A click on one loads it (or writes over it, asked
## twice); the cross deletes one of your own, asked twice too.
func _slots(list: Array, saving: bool) -> Control:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 7)
	UITheme.scroll_into(scroll, col)
	if list.is_empty():
		col.add_child(UITheme.label("No saves yet" if saving else "No saves yet", 16, UITheme.MUTED))
	for m in list:
		col.add_child(_slot(m, saving))
	return scroll


func _slot(m: Dictionary, saving: bool) -> Control:
	var slot := String(m.slot)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 56
	b.disabled = not m.ok
	row.add_child(b)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	UITheme.fill(h)
	h.offset_left = 13
	h.offset_right = -13
	b.add_child(h)
	var icon := "flag"
	for k in KIND:
		if slot.begins_with(k[0]):
			icon = k[1]
	h.add_child(UITheme.line_icon(icon, 22, UITheme.LINE if m.ok else UITheme.MUTED))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var name_l := UITheme.label(String(m.get("name", "")).replace(" · ", ", "), 17, UITheme.TEXT if m.ok else UITheme.MUTED)
	name_l.add_theme_font_override("font", UITheme.font(600))
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(name_l)
	v.add_child(UITheme.label("Turn %d, %s" % [int(m.get("turn", 0)), m.get("chapter", "")] if m.ok else "Old version, can't be loaded", 14, UITheme.MUTED))
	var ask := saving and _sure == "over " + slot
	var when := UITheme.label("Overwrite?" if ask else Saves.when_text(float(m.saved_at)), 15, UITheme.GOLD if ask else UITheme.MUTED)
	h.add_child(when)
	if ask:
		UITheme.call_to(b)
	for c in [v, when] + v.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func():
		if not saving:
			hide()
			load_requested.emit(slot)
		elif _sure != "over " + slot:
			_sure = "over " + slot
			_build()
		else:
			_sure = ""
			Saves.write(slot, Game.save_data(), String(m.get("name", "")))
			_build()
			Sfx.play("game_saved")
			_say("Saved over \"%s\"." % m.get("name", "")))
	if slot.begins_with("save_") or slot.begins_with(Saves.TEST) or not m.ok:
		var sure := _sure == "delete " + slot
		var x := UITheme.button("Delete?" if sure else "", func():
			if _sure != "delete " + slot:
				_sure = "delete " + slot
			else:
				_sure = ""
				Saves.delete(slot)
			_build())
		x.focus_mode = Control.FOCUS_NONE
		x.tooltip_text = "Delete save"
		x.custom_minimum_size = Vector2(78 if sure else 44, 56)
		if sure:
			UITheme.call_to(x)
		else:
			x.icon = UITheme.line_tex("x")
			x.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			x.add_theme_constant_override("icon_max_width", 16)
		row.add_child(x)
	return row
