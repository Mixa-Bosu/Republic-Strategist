class_name SoiRun
extends Node
## Plays Corporal Soi's story on Mygeeto, one part after another: the call, who
## goes up, the two gunships, Team A through the fortress and up the tower, the
## city, the cannons, the shot across the valley, the ledge. The scenes are
## story/soi/*.txt over main.gd's story player, the playable parts VetPart, the
## fights battle.start_soi (SoiFight). Modelled on VetRun.
##
## Where you are is Soi.state().part, saved as each part begins: closing the
## game anywhere brings you back to the beginning of that part.
##
## main.gd makes one, puts it in the tree and calls start(). `over` with the
## card for the report when it's done.

signal over(card: Dictionary)

## [its name, what it is, its file or its fight, what the pause menu calls it, an autosave here]
const PARTS := [
	["call", "story", "", "The call", true],
	["pick", "pick", "", "Two teams", false],
	["split", "story", "", "Two teams", false],
	["lift", "cine", "", "Two teams", false],
	["sneak", "part", "soi_sneak", "Team A: the fortress", true],
	["tower", "fight", "tower", "Team A: the tower", true],          # (only if they were seen)
	["climb", "part", "soi_climb", "Team A: the array", true],
	["hold", "story", "", "Team B: Jygat", false],
	["city", "fight", "hold", "Team B: Jygat", true],
	["guns", "story", "", "The cannons", false],
	["cannons", "fight", "guns", "The cannons", true],
	["shot", "part", "soi_gunner", "The command hub", true],
	["after", "story", "", "The ledge", false],
]

var main: Node
var part: VetPart              ## the playable part that is up now
var at := ""
var _layer: CanvasLayer
var _sheet: ColorRect
var _again: Control
var _page: SoiPick
var _mouse := Input.MOUSE_MODE_VISIBLE
var _ended := false
var _fought: Array = []        # who went into the fight that is on


static func row(called: String) -> Array:
	for r in PARTS:
		if r[0] == called:
			return r
	return PARTS[0]


## What comes after it, as things stand.
static func after(called: String) -> String:
	for i in PARTS.size():
		if PARTS[i][0] == called:
			var next := String(PARTS[i + 1][0]) if i + 1 < PARTS.size() else ""
			return "climb" if next == "tower" and not Soi.state().get("caught", false) else next
	return ""


func _init() -> void:
	name = "SoiRun"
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
	var from := String(Soi.state().get("part", ""))
	_play(from if from != "" else String(PARTS[0][0]))


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	main.vn.live.names = {}
	_drop_part()
	_drop_page()
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	at = called
	if called == "":
		_ended = true
		main.vn.live.names = {}
		over.emit(Soi.finish())
		return
	# (The place they stand in stays while you pick.)
	_sheet.visible = not (called == "pick" and main.vn.visible and main.vn.live.on())
	var r := row(called)
	Soi.state().part = called
	Soi.set_flags()
	Game.queue_save()
	if r[4]:
		Saves.autosave("Mygeeto: %s" % r[3])
	match String(r[1]):
		"story":
			_story(called)
		"pick":
			_pick()
		"cine":
			_lift()
		"part":
			_part(String(r[2]))
		"fight":
			_fight(String(r[2]))


func _next() -> void:
	_play(after(at))


# ================================================================ a scene

func _story(called: String) -> void:
	main.vn.live.names = Soi.cast_for(called)
	main._play_story("res://story/soi/%s.txt" % called, _next)
	# (The scene comes up out of its own black.)
	await get_tree().process_frame
	await get_tree().process_frame
	if at == called and not _ended:
		_sheet.hide()


# ================================================================ who climbs

func _pick() -> void:
	var men := Soi.everybody()
	if men.size() <= 2:
		Soi.pick(men)
		_next()
		return
	# (Among main.gd's own pages: over the story, whose place stands behind this
	# one, and under the pause menu, which comes to the front as it opens.)
	_page = SoiPick.new()
	main._ui.add_child(_page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_page.picked.connect(func(a: Dictionary, b: Dictionary):
		_drop_page()
		Soi.pick([a, b])
		_next(), CONNECT_ONE_SHOT)
	_page.choose(men)


func _drop_page() -> void:
	if _page != null and is_instance_valid(_page):
		_page.hide()
		_page.queue_free()
	_page = null


# ================================================================ two gunships off the ice

func _lift() -> void:
	if main.vn.visible:
		main.vn.hide()
	var cin: Node = main.cinematic
	if cin == null or CineLaat.style() != "full":
		_next()
		return
	Sfx.battle_music(true, "ground")
	var two := Soi.packed(Soi.team("a"))
	if not two.is_empty():
		two[0]["shutdown_key"] = true        # (on his belt: SoiHandOver)
	cin.play([{"shot": "ground_embark", "opts": {"party": two, "outside": Soi.WORLD, "also": 1, "hour": "dusk"}}],
		"Team A", "%d aboard" % Soi.team("a").size(), _next)


# ================================================================ a playable part

func _part(file: String) -> void:
	await get_tree().process_frame        # (the black is on the screen before the place is built)
	if _ended:
		return
	part = (load("res://scripts/soi/%s.gd" % file) as GDScript).new()
	part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(part)
	part.over.connect(_part_over, CONNECT_ONE_SHOT)
	var it: Node = part
	it.begin(_args())
	await it.warm_up()
	if _ended or part != it:
		return
	await get_tree().process_frame
	_sheet.hide()


func _args() -> Dictionary:
	if at != "shot":
		var two := Soi.team("a")
		var left := []
		if at == "climb":
			# (whoever went down in front of the tower stays there: the other one
			# goes up by himself, with the pack)
			var down: Array = Soi.state().get("down", []).map(func(u): return int(u))
			var up := two.filter(func(t): return not int(t.get("uid", -1)) in down)
			if not up.is_empty():
				left = two.filter(func(t): return int(t.get("uid", -1)) in down).map(func(t): return int(t.uid))
				two = up
			Soi.state().left = left
		return {"team": Soi.packed(two), "left": left.size()}
	var all: Array = Soi.everybody()
	if all.is_empty():
		all = Beside.men("496")            # (none of yours left)
		return {"gunner": all[0], "men": all.slice(1)}
	return {"gunner": all[0], "men": Beside.men("496") + all.slice(1)}


func _part_over(res: Dictionary) -> void:
	_sheet.show()
	if at == "sneak":
		var s := Soi.state()
		s.caught = String(res.get("how", "")) == "caught"
		s.rigged = int(res.get("tanks", 0))
	_drop_part()
	_next()


func _drop_part() -> void:
	if part != null and is_instance_valid(part):
		part.queue_free()
	part = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ================================================================ a fight

func _fight(which: String) -> void:
	await get_tree().process_frame
	if _ended:
		return
	var s := Soi.state()
	var two := Soi.packed(Soi.team("a"))
	var with := {"men": two, "hurt": Soi.patched(), "caught": s.get("caught", false)}
	match which:
		"hold":
			with.men = Soi.team("b")
			with.later = two
			with.tanks = SoiFight.TANKS - int(s.get("rigged", 0))
		"guns":
			# (each in his place, whoever has the pack with it on)
			with.men = Soi.everybody().map(func(t):
				for e in two:
					if int(e.uid) == int(t.uid):
						return e
				return t)
	_fought = with.men + with.get("later", [])
	main.battle.start_soi(which, with)
	await get_tree().process_frame
	await get_tree().process_frame
	if not _ended:
		_sheet.hide()


## battle.finished said "soi" (main.gd hands it on).
func fought(won: bool) -> void:
	_sheet.show()
	main.battle.hide()
	if not won:
		_once_more()
		return
	Soi.book(SoiFight.out, _fought)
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
	var r: Dictionary = SoiFight.ROWS[String(row(at)[2])]
	var t := UITheme.title(String(r.lost), 34)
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

func _unhandled_input(event: InputEvent) -> void:
	if part == null and _page == null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if (event as InputEventKey).keycode == KEY_ESCAPE and not main.system_menu.visible:
		get_viewport().set_input_as_handled()
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		main.system_menu.closed.connect(_back, CONNECT_ONE_SHOT)
		main.system_menu.open("main", true, self)


func _back() -> void:
	if part != null and is_instance_valid(part) and not _ended:
		Input.mouse_mode = _mouse


## The pause menu's page (SystemMenu): where you are, and what is saved.
func standing() -> Dictionary:
	return {"title": String(row(at)[3]), "place": "Mygeeto", "chapter": true}


# ================================================================ the dev menu

## Straight to the end of whatever is up now.
func skip() -> void:
	if part != null:
		part.skip()
