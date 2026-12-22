class_name SystemMenu
extends Control
## The game menu (v0.48; Casper, Dec 21: "you can pause whenever you want and
## save and load, and there are also autosaves"). Esc on foot
## opens it; the title screen's Load tile opens its load page.
##
## Pages: main (resume, save, load, exit), save (a new named save, or write
## over one of yours), load (every slot, newest first; delete your own).
## The war stays paused while it's open.

signal load_requested(slot: String)
signal exit_requested           ## back to the title screen
signal help_requested
signal sync_requested           ## read the clone army tracker again
signal dev_requested
signal closed

var _box: VBoxContainer
var _page := "main"
var _in_game := true           ## false: opened from the title (load only)
var _name_edit: LineEdit
var _note: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	UITheme.fill(dim)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -330
	panel.offset_right = 330
	panel.offset_top = -300
	panel.offset_bottom = 300
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), UITheme.ORANGE, 0, 18))
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)
	hide()


## in_game false = from the title screen: only the load page.
func open(page := "main", in_game := true) -> void:
	_in_game = in_game
	_page = page
	_build()
	show()
	move_to_front()


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _page != "main" and _in_game:
			_page = "main"
			_build()
		else:
			close()


func _build() -> void:
	for c in _box.get_children():
		c.queue_free()
	match _page:
		"save":
			_build_save()
		"load":
			_build_load()
		_:
			_build_main()


func _title(text: String) -> void:
	var t := UITheme.label(text, 26, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.font(500))
	_box.add_child(t)


func _wide(text: String, on: Callable) -> Button:
	var b := UITheme.button(text, on)
	b.custom_minimum_size = Vector2(0, 48)
	_box.add_child(b)
	return b


func _build_main() -> void:
	_title("Menu")
	var where := "%s · Turn %d · %s" % [Game.day_text(), Game.turn, Saves.chapter_text(Game.save_data())] if Game.phase != "new" else ""
	_box.add_child(UITheme.label(where, 15, UITheme.MUTED))
	_box.add_child(UITheme.label("The war is paused while this menu is open.", 14, UITheme.MUTED, true))
	_wide("Resume", close)
	var sv := _wide("Save game", func():
		_page = "save"
		_build())
	sv.disabled = Game.phase == "new" or not Game.can_save()
	if sv.disabled:
		sv.tooltip_text = Game.save_block()
	_wide("Load game", func():
		_page = "load"
		_build())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	var side := [["Help", help_requested], ["Developer", dev_requested]]
	# Only tracker campaigns sync: the others get their clones from Kamino.
	if Game.json_led:
		side.insert(1, ["Sync tracker", sync_requested])
	for it in side:
		var b := UITheme.button(it[0], func():
			close()
			(it[1] as Signal).emit())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 42
		row.add_child(b)
	_wide("Voices: %s" % Voice.LEVELS[Voice.level()], func():
		Voice.set_level((Voice.level() + 2) % 3)      # on, quiet, off, on...
		_build()
		Voice.grunt("minks", "ready"))
	_wide("Exit to title screen", func():
		Game.save_game()
		hide()
		exit_requested.emit())
	_wide("Quit to desktop", func():
		Game.save_game()
		get_tree().quit())
	_box.add_child(UITheme.label("F5 quicksave · F9 quickload · Space pauses · + and - change speed", 13, UITheme.MUTED, true))


func _build_save() -> void:
	_title("Save game")
	_box.add_child(UITheme.label("A new save, or pick one of yours to write over it.", 14, UITheme.MUTED, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.text = "%s · Turn %d" % [Saves.chapter_text(Game.save_data()), Game.turn]
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size.y = 42
	_name_edit.max_length = 48
	row.add_child(_name_edit)
	var go := UITheme.button("Save", func():
		var n := _name_edit.text.strip_edges()
		Saves.save_new(n if n != "" else "Saved game")
		_say("Saved.")
		_build())
	go.custom_minimum_size = Vector2(110, 42)
	row.add_child(go)
	_name_edit.text_submitted.connect(func(_t): go.pressed.emit())
	_note = UITheme.label("", 14, UITheme.GOLD)
	_box.add_child(_note)
	var mine := Saves.list().filter(func(m): return String(m.slot).begins_with("save_"))
	_box.add_child(_slots(mine, true))
	_wide("Back", func():
		_page = "main"
		_build())


func _build_load() -> void:
	_title("Load game")
	_box.add_child(UITheme.label("Last played, autosaves, quicksave and your own saves, newest first.", 14, UITheme.MUTED, true))
	_note = UITheme.label("", 14, UITheme.GOLD)
	_box.add_child(_note)
	_box.add_child(_slots(Saves.list(), false))
	_wide("Back" if _in_game else "Close", func():
		if _in_game:
			_page = "main"
			_build()
		else:
			close())


func _say(text: String) -> void:
	if _note and is_instance_valid(_note):
		_note.text = text


## The list of slots: name, day/turn/chapter, when; a button each.
func _slots(list: Array, saving: bool) -> Control:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 300
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	if list.is_empty():
		col.add_child(UITheme.label("No saves of your own yet." if saving else "No saves yet.", 15, UITheme.MUTED))
	for m in list:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.5), 2, 8))
		col.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(UITheme.label(String(m.get("name", "")), 17, UITheme.TEXT if m.ok else UITheme.MUTED))
		var sub := "%s · Turn %d · %s" % [m.get("day", ""), int(m.get("turn", 0)), m.get("chapter", "")] if m.ok \
			else "From before v0.48 (real-time war, old story): can't be loaded"
		info.add_child(UITheme.label(sub, 13, UITheme.MUTED))
		info.add_child(UITheme.label("Saved %s" % Saves.when_text(float(m.saved_at)), 12, Color(UITheme.MUTED, 0.8)))
		var slot := String(m.slot)
		if saving:
			h.add_child(_small("Write over", func():
				Saves.write(slot, Game.save_data(), String(m.get("name", ""))) 
				_say("Saved over \"%s\"." % m.get("name", ""))
				_build()))
		elif m.ok:
			h.add_child(_small("Load", func():
				hide()
				load_requested.emit(slot)))
		if slot.begins_with("save_") or not m.ok:
			h.add_child(_small("Delete", func():
				Saves.delete(slot)
				_build()))
	return scroll


func _small(text: String, on: Callable) -> Button:
	var b := UITheme.button(text, on)
	b.custom_minimum_size = Vector2(96, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b
