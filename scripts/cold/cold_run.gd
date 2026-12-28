class_name ColdRun
extends Node
## Plays the hunt for General Renn on Umbara, one part after another: the ride
## down, Bulwark and his tanks, the way in, the prison, the cells, the office,
## the yard, the chase, who goes with Rook, the boarding, the bridge, the wall.
## The scenes are story/cold/*.txt over main.gd's story player, the fights
## battle.start_cold (ColdFight), the flights Cinematic. Modelled on SoiRun.
##
## Where you are is Cold.state().part, saved as each part begins: closing the
## game anywhere brings you back to the beginning of that part.
##
## main.gd makes one, puts it in the tree and calls start(). `over` with the
## card for the report when it's done.

signal over(card: Dictionary)

## [its name, what it is, which fight, what the pause menu calls it, an autosave here]
const PARTS := [
	["ride", "cine", "", "The way down", true],
	["line", "story", "", "Men with legs", false],
	["in", "story", "", "The loading door", false],
	["prison", "fight", "prison", "Cold Store Nine", true],
	["cells", "story", "", "The cells", true],
	["office", "story", "", "The office", false],
	["yard", "story", "", "The yard", false],
	["chase", "story", "", "Let me take this one", true],
	["who", "pick", "", "Who goes", false],
	["across", "cine", "", "Boarding party", false],
	["ship", "fight", "ship", "His ship", true],
	["bridge", "story", "", "One item, awake", true],
	["wall", "story", "", "Four minutes", true],
	["one", "story", "", "That's one", false],
]

var main: Node
var at := ""
var _layer: CanvasLayer
var _sheet: ColorRect
var _again: Control
var _page: ColdPick
var _ended := false
var _flying := false           # the way down is on, up to the gunship's own ride
var _flown := 0.0              # ... for so many seconds
var _skipped := false          # ... and you have had enough of it
var _fought: Array = []        # who went into the fight that is on


static func row(called: String) -> Array:
	for r in PARTS:
		if r[0] == called:
			return r
	return PARTS[0]


## What comes after it.
static func after(called: String) -> String:
	for i in PARTS.size():
		if PARTS[i][0] == called:
			return String(PARTS[i + 1][0]) if i + 1 < PARTS.size() else ""
	return ""


func _init() -> void:
	name = "ColdRun"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 9            # (under the story's words and the menus, over every 3D picture)
	add_child(_layer)
	_sheet = ColorRect.new()
	_sheet.color = Color.BLACK
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_sheet)
	_layer.add_child(_sheet)


## From where the campaign stands.
func start(m: Node) -> void:
	main = m
	main.room.visible = false
	Sfx.music("", -10.0, 1.5)
	var from := String(Cold.state().get("part", ""))
	_play(from if from != "" else String(PARTS[0][0]))


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	main.vn.live.names = {}
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	at = called
	if called == "":
		_ended = true
		main.vn.live.names = {}
		over.emit(Cold.finish())
		return
	_sheet.show()
	var r := row(called)
	Cold.state().part = called
	Cold.set_flags()
	Game.queue_save()
	if r[4]:
		Saves.autosave("Umbara: %s" % r[3])
	match String(r[1]):
		"story":
			_story(called)
		"pick":
			_pick()
		"cine":
			_ride() if called == "ride" else _across()
		"fight":
			_fight(String(r[2]))


func _next() -> void:
	_play(after(at))


# ================================================================ a scene

func _story(called: String) -> void:
	main.vn.live.names = Cold.cast_for(called)
	main._play_story(Cold.story_path(called), _next)
	# (The scene comes up out of its own black.)
	await get_tree().process_frame
	await get_tree().process_frame
	if at == called and not _ended:
		_sheet.hide()


# ================================================================ down, and across

## The Mixoo-1 comes out of hyperspace over Umbara, your men run aboard the
## gunship, she drops out of the hangar and goes down through the cloud. One key
## and you are down; without the cutscenes you simply are.
func _ride() -> void:
	var cin: Cinematic = main.cinematic
	if cin == null or main.loader == null or CineLaat.style() != "full":
		_next()
		return
	var with: Array = [{"name": "General", "rank": "general", "look": LiveLooks.you(), "hero": true}] + Cold.men()
	Sfx.battle_music(true, "ground", Cold.WORLD)
	_flying = true
	_flown = 0.0
	_skipped = false
	var clock := func(): _flown += minf(get_process_delta_time(), 0.1)
	cin.play([{"shot": "renn_over", "tick": clock, "opts": {"planet": Cold.WORLD, "sky": "webs"}},
		{"shot": "embark", "tick": clock, "dip": true, "veil": CineWeather.look(CineWeather.look_for(Cold.WORLD)).veil,
			"opts": {"party": with, "outside": "canyon" if main.room.in_canyon() else "space"}}],
		"Umbara", "%d aboard" % with.size(), func():
		_flying = false
		if _skipped:
			_down()
		else:
			main._drop_in(with, "Umbara", _down, Cold.WORLD, true))


## Your boots are in the mud: the music sinks under the voices.
func _down() -> void:
	Sfx.mission_music()
	_next()


## The key that takes you out of the hangar takes you all the way down. (Noted
## here on its way to the cutscene, which is the one that answers it.)
func _input(event: InputEvent) -> void:
	# (Its first half second takes no key, and so neither does this.)
	if not _flying or _flown <= 0.5:
		return
	if (event is InputEventKey and not event.echo) or event is InputEventMouseButton or event is InputEventJoypadButton:
		if event.is_pressed():
			_skipped = true


## Rook, Vale, Chime and the rest go across to the ship that floats there.
func _across() -> void:
	var cin: Node = main.cinematic
	var party := Cold.three() + Cold.board()
	if cin == null or CineLaat.style() != "full":
		_next()
		return
	Sfx.battle_music(true, "ground")
	cin.play([{"shot": "shuttle_embark", "opts": {"party": party, "outside": "space"}},
		{"shot": "renn_board", "opts": {"planet": Cold.WORLD, "sky": "webs"}}], "Boarding party", "%d aboard" % party.size(), _next)


# ================================================================ who goes

func _pick() -> void:
	var over_it := CanvasLayer.new()
	over_it.layer = 11           # (over the story, which takes every click that gets as far as it)
	add_child(over_it)
	_page = ColdPick.new()
	_page.theme = main._ui.theme
	over_it.add_child(_page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_page.chosen_men.connect(func(who: Array):
		over_it.queue_free()
		_page = null
		Cold.pick_board(who)
		_next(), CONNECT_ONE_SHOT)
	_page.open_for("board")


# ================================================================ a fight

func _fight(which: String) -> void:
	await get_tree().process_frame
	if _ended:
		return
	var with := {"men": Cold.men(), "hurt": Cold.state().get("hurt", {})}
	if which == "ship":
		with = {"men": Cold.three() + Cold.board(), "hurt": {}}
	_fought = with.men
	main.battle.start_cold(which, with)
	await get_tree().process_frame
	await get_tree().process_frame
	if not _ended:
		_sheet.hide()


## battle.finished said ColdFight.PID (main.gd hands it on).
func fought(won: bool) -> void:
	_sheet.show()
	main.battle.hide()
	if not won:
		_once_more()
		return
	Cold.book(ColdFight.out, _fought)
	_next()


## Nobody dies of a lost fight in here: that one again, or a break.
func _once_more() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_again = CenterContainer.new()
	_again.theme = main._ui.theme
	UITheme.fill(_again)
	_layer.add_child(_again)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_again.add_child(col)
	var r: Dictionary = ColdFight.ROWS[String(row(at)[2])]
	var t := UITheme.title(String(ColdFight.out.get("why", r.lost)), 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var why := UITheme.label(String(r.brief), 19, UITheme.MUTED)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(why)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	col.add_child(foot)
	foot.add_child(UITheme.icon_button("left", "Title screen", func(): main.exit_to_title()))
	foot.add_child(UITheme.call_to(UITheme.icon_button("play", "Try again", func():
		_again.queue_free()
		_again = null
		_play(at))))
	for b in foot.get_children():
		(b as Control).custom_minimum_size = Vector2(170, 46)
	Sfx.wire_buttons(foot)
	_again.modulate.a = 0.0
	_again.create_tween().tween_property(_again, "modulate:a", 1.0, 0.5)


# ================================================================ Esc

## (In a scene and in a fight the pause menu is theirs to open.)
func _unhandled_input(event: InputEvent) -> void:
	if _page == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if (event as InputEventKey).keycode == KEY_ESCAPE and not main.system_menu.visible:
		get_viewport().set_input_as_handled()
		main.system_menu.open("main", true, self)


## The pause menu's page (SystemMenu): where you are, and what is saved.
func standing() -> Dictionary:
	return {"title": String(row(at)[3]), "place": "Umbara", "chapter": true}
