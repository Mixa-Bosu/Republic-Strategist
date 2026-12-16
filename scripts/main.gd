extends Node
## Runs the show: title -> opening story -> tutorial fight -> journey to Anaxes
## -> the campaign at the holotable, with battles and story scenes along the way.

const INTRO := "res://story/intro.txt"
const TUTORIAL_END := "res://story/tutorial_end.txt"
const ARRIVAL := "res://story/arrival.txt"
const VICTORY := "res://story/victory.txt"
const DEFEAT := "res://story/defeat.txt"

var room: Node3D
var vn: Control
var battle: Control
var planet_view: Control
var _ui: Control
var _title: Control
var _title_note: Label
var _continue_btn: Button
var _prompt: PanelContainer
var _prompt_text: Label
var _file_dialog: FileDialog
var _battle_queue: Array = []
var _after_vn := Callable()


func _ready() -> void:
	room = preload("res://scripts/command_room.gd").new()
	room.visible = false
	add_child(room)
	room.end_turn_requested.connect(_on_end_turn)
	room.import_requested.connect(_open_import)
	room.planet_requested.connect(_open_planet)

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = Control.new()
	UITheme.fill(_ui)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UITheme.build()
	Sfx.wire_buttons(_ui)
	layer.add_child(_ui)

	var battle_view := BattleView.new()
	battle_view.hide()
	add_child(battle_view)
	battle = preload("res://scripts/battle/battle.gd").new()
	battle.view = battle_view
	battle.hide()
	battle.finished.connect(_on_battle_finished)
	_ui.add_child(battle)

	planet_view = preload("res://scripts/planet_view.gd").new()
	planet_view.hide()
	planet_view.closed.connect(_close_planet)
	planet_view.import_requested.connect(_open_import)
	_ui.add_child(planet_view)

	vn = preload("res://scripts/vn/vn_player.gd").new()
	vn.hide()
	vn.finished.connect(_on_vn_finished)
	_ui.add_child(vn)

	_build_title()
	_build_prompt()
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.json ; Clone army tracker export"])
	_file_dialog.title = "Pick your clone army tracker export"
	_file_dialog.use_native_dialog = true
	_file_dialog.file_selected.connect(_link_tracker)
	add_child(_file_dialog)
	get_window().files_dropped.connect(func(files: PackedStringArray):
		if files.size() > 0:
			_link_tracker(files[0]))


# ================================================================ flow

func new_game() -> void:
	_title.hide()
	var keep_path := Game.tracker_path
	Game.new_campaign()
	Game.tracker_path = keep_path
	Game.phase = "tutorial"
	Game.queue_save()
	_play_story(INTRO, start_tutorial)


func continue_game() -> void:
	if not Game.load_game():
		_title_note.text = "Couldn't read the save. Start a new campaign?"
		return
	_title.hide()
	_resync_tracker()
	match Game.phase:
		"tutorial":
			start_tutorial()
		"travel":
			_travel()
		_:
			_enter_room(true)


func start_tutorial() -> void:
	room.visible = false
	battle.start_tutorial()


func _travel() -> void:
	Game.start_travel()
	_enter_room(false)
	room.play_travel(func():
		Game.arrive_home()
		_resync_tracker()
		_play_story(ARRIVAL, func(): _enter_room(false)))


func _enter_room(intro: bool) -> void:
	room.selected_planet = Game.HOME if Game.phase == "campaign" else ""
	room.selected_army = {}
	room.visible = true
	room.make_camera_current()
	room.refresh()
	if intro:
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
	if Game.game_over != "" or _prompt.visible or battle.visible or Game.phase != "campaign":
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
		rep += Game.fit_count(a)
	for a in Game.armies_at(pid, Game.CIS):
		cis += Game.army_size(a)
	_prompt_text.text = "Contact at %s!\n%d troopers ready vs %d droids." % [Game.planets[pid].name, rep, cis]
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
	if pid == "tutorial":
		if winner == Game.REPUBLIC:
			_play_story(TUTORIAL_END, _travel)
		else:
			# Nobody stays down in the tutorial: try again.
			start_tutorial()
		return
	Game.apply_battle(pid, survivors, winner)
	room.visible = true
	room.make_camera_current()
	_report(pid, winner)
	_next_battle()


func _report(pid: String, winner: String) -> void:
	var name: String = Game.planets[pid].name
	room.toast("Victory at %s! 🎉" % name if winner == Game.REPUBLIC else "We lost the fight at %s… the wounded need an Infirmary." % name)


func _show_title() -> void:
	room.visible = false
	_title.show()
	_update_title_note()


func _open_planet(pid: String) -> void:
	room.visible = false
	planet_view.open(pid)


func _close_planet() -> void:
	_enter_room(false)


# ================================================================ tracker link

func _open_import() -> void:
	_file_dialog.popup_centered_ratio(0.6)


func _link_tracker(path: String) -> void:
	var result := Game.sync_tracker(path)
	var text: String
	if not result.ok:
		text = result.error
	elif Game.phase != "campaign":
		text = "Tracker linked: %d troopers. They'll ship to your docks once you take command." % result.total
	else:
		text = "Tracker synced: %d new troopers heading for your docks." % result.added
		if Game.dock_count() == 0:
			text += " Build a Republic Dock to receive them!"
	if room.visible:
		room.toast(text)
	if planet_view.visible:
		planet_view.refresh()
	if _title_note:
		_title_note.text = text


## Re-read the linked tracker export on every launch so new figures queue up.
func _resync_tracker() -> void:
	if Game.tracker_path != "" and FileAccess.file_exists(Game.tracker_path):
		var r := Game.sync_tracker(Game.tracker_path)
		if r.ok and r.added > 0:
			Game.message.emit("%d new troopers from your tracker are heading for the docks." % r.added)


# ================================================================ screens

func _build_title() -> void:
	_title = StarField.new()
	UITheme.fill(_title)
	_ui.add_child(_title)
	# Battlefront-style front page: title top-left, a row of big tiles,
	# a key hint along the bottom.
	var t := UITheme.label("REPUBLIC STRATEGIST", 54, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.font(500))
	t.position = Vector2(96, 56)
	_title.add_child(t)
	var sub := UITheme.label("YOU REMEMBER NOTHING. THE REPUBLIC STILL NEEDS YOU.", 16, UITheme.MUTED)
	sub.add_theme_font_override("font", UITheme.font(300))
	sub.position = Vector2(100, 132)
	_title.add_child(sub)
	var row := HBoxContainer.new()
	row.anchor_top = 0.5
	row.anchor_bottom = 0.5
	row.offset_left = 96
	row.offset_top = -120
	row.offset_right = 96 + 4 * 250
	row.offset_bottom = 150
	row.add_theme_constant_override("separation", 0)
	_title.add_child(row)
	_continue_btn = MenuTile.make("Continue", "continue", continue_game)
	for b in [
		_continue_btn,
		MenuTile.make("New campaign", "new", new_game),
		MenuTile.make("Link tracker", "link", _open_import),
		MenuTile.make("Quit", "quit", func(): get_tree().quit()),
	]:
		b.custom_minimum_size = Vector2(250, 270)
		row.add_child(b)
	_title_note = UITheme.label("", 14, UITheme.MUTED, true)
	_title_note.anchor_top = 1.0
	_title_note.anchor_bottom = 1.0
	_title_note.offset_left = 96
	_title_note.offset_top = -120
	_title_note.offset_right = 1000
	_title_note.offset_bottom = -90
	_title.add_child(_title_note)
	var hint := UITheme.label("|   ◉  SELECT   |", 15, UITheme.TEXT)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 96
	hint.offset_top = -70
	_title.add_child(hint)
	_update_title_note()


func _update_title_note() -> void:
	if _continue_btn:
		_continue_btn.visible = Game.has_save()
	if _title_note:
		_title_note.text = "Tracker linked: %s" % Game.tracker_path.get_file() if Game.tracker_path != "" \
			else "Tip: export your army from the clone army tracker and drop the file on this window."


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
	_prompt.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.ORANGE, 12, 20))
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
