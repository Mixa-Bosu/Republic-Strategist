extends Node
## Runs the show: title screen -> story -> command room -> battles -> story.

const INTRO := "res://story/intro.txt"
const VICTORY := "res://story/victory.txt"
const DEFEAT := "res://story/defeat.txt"

var room: Node3D
var vn: Control
var battle: Control
var _ui: Control
var _title: Control
var _title_note: Label
var _prompt: PanelContainer
var _prompt_text: Label
var _file_dialog: FileDialog
var _player_armies: Array = []   # last imported army ([] = sample army)
var _battle_queue: Array = []
var _after_vn := Callable()


func _ready() -> void:
	room = preload("res://scripts/command_room.gd").new()
	room.visible = false
	add_child(room)
	room.end_turn_requested.connect(_on_end_turn)
	room.import_requested.connect(_open_import)

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = Control.new()
	UITheme.fill(_ui)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UITheme.build()
	layer.add_child(_ui)

	var battle_view := BattleView.new()
	battle_view.hide()
	add_child(battle_view)
	battle = preload("res://scripts/battle/battle.gd").new()
	battle.view = battle_view
	battle.hide()
	battle.finished.connect(_on_battle_finished)
	_ui.add_child(battle)

	vn = preload("res://scripts/vn/vn_player.gd").new()
	vn.hide()
	vn.finished.connect(_on_vn_finished)
	_ui.add_child(vn)

	_build_title()
	_build_prompt()
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.json ; Clone army tracker save"])
	_file_dialog.title = "Pick your clone army tracker export"
	_file_dialog.use_native_dialog = true
	_file_dialog.file_selected.connect(_import_file)
	add_child(_file_dialog)
	get_window().files_dropped.connect(func(files: PackedStringArray):
		if files.size() > 0:
			_import_file(files[0]))


# ================================================================ flow

func start_campaign(play_intro: bool = true) -> void:
	_title.hide()
	Game.new_campaign(_player_armies.duplicate(true))
	if play_intro:
		_play_story(INTRO, _enter_room)
	else:
		_enter_room()


func _enter_room() -> void:
	room.selected_planet = ""
	room.selected_army = {}
	room.visible = true
	room.refresh()
	room.play_intro()


func _play_story(path: String, then: Callable) -> void:
	_after_vn = then
	room.visible = false
	vn.play(path)


func _on_vn_finished() -> void:
	var next := _after_vn
	_after_vn = Callable()
	if next.is_valid():
		next.call()


func _on_end_turn() -> void:
	if Game.game_over != "" or _prompt.visible or battle.visible:
		return
	_battle_queue = Game.end_player_turn()
	room.refresh()
	_next_battle()


func _next_battle() -> void:
	if _battle_queue.is_empty():
		Game.finish_turn()
		room.toast("Turn %d. Credits in: +%d" % [Game.turn, Game.income_of(Game.REPUBLIC)])
		if Game.game_over != "":
			_play_story(VICTORY if Game.game_over == Game.REPUBLIC else DEFEAT, _show_title)
		return
	var pid: String = _battle_queue.pop_front()
	var rep := 0
	var cis := 0
	for a in Game.armies_at(pid, Game.REPUBLIC):
		rep += Game.army_size(a)
	for a in Game.armies_at(pid, Game.CIS):
		cis += Game.army_size(a)
	_prompt_text.text = "Contact at %s!\n%d clones vs %d droids." % [Game.planets[pid].name, rep, cis]
	_prompt.set_meta("planet", pid)
	_prompt.show()


func _fight(auto: bool) -> void:
	_prompt.hide()
	var pid: String = _prompt.get_meta("planet")
	if auto:
		var winner := Game.auto_resolve(pid)
		_report(pid, winner)
		_next_battle()
	else:
		room.visible = false
		battle.start(pid)


func _on_battle_finished(pid: String, survivors: Dictionary, winner: String) -> void:
	Game.apply_battle(pid, survivors, winner)
	room.visible = true
	room.make_camera_current()
	_report(pid, winner)
	_next_battle()


func _report(pid: String, winner: String) -> void:
	var name: String = Game.planets[pid].name
	room.toast("Victory at %s! 🎉" % name if winner == Game.REPUBLIC else "We lost the fight at %s…" % name)


func _show_title() -> void:
	room.visible = false
	_title.show()
	_update_title_note()


# ================================================================ import

func _open_import() -> void:
	_file_dialog.popup_centered_ratio(0.6)


func _import_file(path: String) -> void:
	var result := ArmyImport.load_file(path)
	if not result.ok:
		_toast_any(result.error)
		return
	_player_armies = result.armies
	_update_title_note()
	var was_playing := room.visible
	start_campaign(not was_playing)
	Game.army_source = path.get_file()
	room.refresh()
	_toast_any("Loaded %d troopers from %s. New campaign started!" % [result.troopers, path.get_file()])


func _toast_any(text: String) -> void:
	if room.visible:
		room.toast(text)
	elif _title_note:
		_title_note.text = text


# ================================================================ screens

func _build_title() -> void:
	_title = ColorRect.new()
	_title.color = Color("05070c")
	UITheme.fill(_title)
	_ui.add_child(_title)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -210
	box.offset_bottom = 210
	box.add_theme_constant_override("separation", 14)
	_title.add_child(box)
	var t := UITheme.label("REPUBLIC STRATEGIST", 44, UITheme.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var sub := UITheme.label("Lead your own clone army across the galaxy.", 17, UITheme.MUTED, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(Control.new())
	for b in [
		UITheme.button("New campaign", func(): start_campaign()),
		UITheme.button("Load my army (tracker JSON)", _open_import),
		UITheme.button("Quit", func(): get_tree().quit()),
	]:
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", 19)
		box.add_child(b)
	_title_note = UITheme.label("", 14, UITheme.MUTED, true)
	_title_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title_note)
	_update_title_note()


func _update_title_note() -> void:
	if _title_note:
		_title_note.text = "Using the sample army. Drop a tracker export on this window to use yours." \
			if _player_armies.is_empty() else "Your army is loaded: %d armies ready." % _player_armies.size()


func _build_prompt() -> void:
	_prompt = PanelContainer.new()
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 0.5
	_prompt.anchor_bottom = 0.5
	_prompt.offset_left = -220
	_prompt.offset_right = 220
	_prompt.offset_top = -90
	_prompt.offset_bottom = 90
	_prompt.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.ACCENT, 12, 20))
	_prompt.hide()
	_ui.add_child(_prompt)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_prompt.add_child(col)
	_prompt_text = UITheme.label("", 19, UITheme.TEXT, true)
	_prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_prompt_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	row.add_child(UITheme.button("Fight it ⚔", func(): _fight(false)))
	row.add_child(UITheme.button("Auto-resolve", func(): _fight(true)))
