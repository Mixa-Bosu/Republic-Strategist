class_name VetRun
extends Node
## Plays the way to 1140 Prism Court and back, one part after another: the
## scenes (story/veteran/*.txt, over main.gd's story player), the playable
## parts (VetPart), the landing fight (battle.start_landing) and the page in
## Minks's book where somebody gets his name (VetName). Between two of them
## the screen is black, but for the name: that page lies over Minks's room.
##
## Where you are is Veteran.state().part, saved as each part begins: closing
## the game anywhere brings you back to the beginning of that part, or to the
## last checkpoint in it (`mark`).
##
## main.gd makes one, puts it in the tree and calls start(). `over` when Minks's
## book is shut and you're aboard again.

signal over

## [its name, what it is ("story", "part", "fight", "name"), the part's file, what
## the pause menu calls it, an autosave here]
const PARTS := [
	["codes", "story", "", "The blockade", true],
	["street", "story", "", "Chaleydonia", false],
	["up", "story", "", "1140 Prism Court", false],
	["flat", "story", "", "Three chairs", false],
	["floor", "part", "vet_floor", "The floor", true],
	["breach", "story", "", "Out of the flat", false],
	["landing", "fight", "", "The landing", true],
	["lift", "story", "", "The lift", false],
	["main", "part", "vet_main", "The main street", true],
	["dash", "part", "vet_dash", "The pilot", true],
	["shaft", "story", "", "Under the lift", false],
	["two", "story", "", "Two respirators", true],
	["out", "part", "vet_out", "The way out", false],
	["ramp", "story", "", "The ramp", false],
	["flight", "part", "vet_flight", "How to fly", true],
	["fields", "story", "", "The crystal fields", false],
	["home", "story", "", "Page forty-one", false],
	["ink", "story", "", "In ink", true],
	["name", "name", "", "In ink", false],
	["ink2", "story", "", "In ink", false],
]

var main: Node
var part: VetPart              ## the playable part that is up now
var at := ""                   ## the part's name
var _layer: CanvasLayer
var _sheet: ColorRect
var _held: CanvasLayer         ## black, over the fight and its buttons till both are there
var _reads := false            ## the fight's files are being read behind what's before it
var _rise: VetRise             ## the fight, built already: the breach goes up into it
var _again: Control            ## "Halves is down": once more
var _mouse := Input.MOUSE_MODE_VISIBLE
var _ended := false


static func row(called: String) -> Array:
	for r in PARTS:
		if r[0] == called:
			return r
	return PARTS[0]


## Has this part been built yet?
static func here(r: Array) -> bool:
	match String(r[1]):
		"story":
			return FileAccess.file_exists(Veteran.story_path(r[0]))
		"part":
			return ResourceLoader.exists("res://scripts/veteran/%s.gd" % r[2])
	return true


static func after(called: String) -> String:
	for i in PARTS.size():
		if PARTS[i][0] == called:
			return String(PARTS[i + 1][0]) if i + 1 < PARTS.size() else ""
	return ""


func _init() -> void:
	name = "VetRun"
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
func _process(_delta: float) -> void:
	if _reads:
		BattleLoads.tick()


func start(m: Node) -> void:
	main = m
	main.room.visible = false
	Sfx.music("", -10.0, 1.5)
	var from := String(Veteran.state().get("part", ""))
	_play(from if from != "" else String(PARTS[0][0]))


## Is one of ours on the screen? (main.gd: the war's clock waits.)
func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	if _reads:
		_reads = false
		BattleLoads.drop()
	if _rise != null and is_instance_valid(_rise):
		_rise.stop()
	_rise = null
	_drop_part()
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	at = called
	if _rise != null and called != "landing":
		_rise.stop()
		_rise = null
	if called == "floor":
		_reads = true
		BattleLoads.ahead("landing")
	# (Minks's room stays where it is while somebody gets his name, and after)
	# (and the breach has gone up into the fight)
	var up := called == "landing" and _rise != null
	_sheet.visible = not up and not (called in ["name", "ink2"] and main.vn.visible and main.vn.live.on())
	if called == "":
		_ended = true
		Veteran.run_over()
		over.emit()
		return
	var r := row(called)
	if not here(r):
		_play(after(called))
		return
	Veteran.state().part = called
	Veteran.set_flags()
	Game.queue_save()
	if r[4]:
		Saves.autosave("Christophsis: %s" % r[3])
	match String(r[1]):
		"story":
			_story(called)
		"part":
			_part(String(r[2]))
		"fight":
			_fight()
		"name":
			_names(Veteran.nameless())


func _next() -> void:
	if at == Veteran.COME_HOME:
		Veteran.come_home()
	_play(after(at))


# ================================================================ a scene

func _story(called: String) -> void:
	if main.vn.get("live") != null:
		main.vn.live.names = Veteran.names()
	if called == "breach" and here(row("landing")):
		await _build_ahead()
		if at != called or _ended:
			return
	main._play_story(Veteran.story_path(called), _next, Veteran.stand_in())
	# (The scene comes up out of its own black.)
	await get_tree().process_frame
	await get_tree().process_frame
	if at == called and not _ended:
		_sheet.hide()


# ================================================================ a playable part

func _part(file: String) -> void:
	var path := "res://scripts/veteran/%s.gd" % file
	await get_tree().process_frame        # (the black is on the screen before the place is built)
	if _ended:
		return
	if not ResourceLoader.exists(path):
		push_warning("VetRun: no such part yet: " + path)
		_next()
		return
	part = (load(path) as GDScript).new()
	part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(part)
	part.over.connect(_part_over, CONNECT_ONE_SHOT)
	part.reached.connect(_reached)
	var it: Node = part
	it.begin(_args())
	await it.warm_up()
	if _ended or part != it:
		return
	await get_tree().process_frame
	_sheet.hide()


## What each of them wants to know (their own files say what).
func _args() -> Dictionary:
	var s := Veteran.state()
	var h: Dictionary = s.get("hurt", {})
	match at:
		"main", "dash":
			var a := {"filters": s.get("air", [71, 66, 68])}
			if String(s.get("mark_in", "")) == at:
				a["at"] = s.get("mark", {})
			return a
		"out", "flight", "floor":
			return {"hurt": h}
	return {}


## A checkpoint in the part that is on.
func _reached(where: Dictionary) -> void:
	var s := Veteran.state()
	s.mark_in = at
	s.mark = where
	Game.queue_save()


func _part_over(res: Dictionary) -> void:
	_sheet.show()
	var s := Veteran.state()
	s.erase("mark_in")
	s.erase("mark")
	if res.has("hurt"):
		s.hurt = res.hurt
	if res.has("filters"):
		s.air = res.filters
	_drop_part()
	_next()


func _drop_part() -> void:
	if part != null and is_instance_valid(part):
		part.queue_free()
	part = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ================================================================ the landing

## The breach goes up into it in one shot (VetRise), so it is built before that
## one begins, in the black there is anyway.
func _build_ahead() -> void:
	await get_tree().process_frame        # (the black is on the screen)
	if _ended:
		return
	_rise = VetRise.new(main)
	add_child(_rise)
	_listen()
	await _rise.build(Veteran.state().get("hurt", {}))
	_heard()


## Somebody has skipped the breach: the fight comes up out of black.
func _comes_up() -> void:
	var l := CanvasLayer.new()
	l.layer = 20
	add_child(l)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(black)
	l.add_child(black)
	var tw := l.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(black, "color:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func _listen() -> void:
	if _reads:
		BattleLoads.stop()
		BattleLoads.listen()


func _heard() -> void:
	if _reads:
		_reads = false
		BattleLoads.drop()
		get_tree().create_timer(LaatLoader.LISTEN).timeout.connect(BattleLoads.learn)


func _fight() -> void:
	if _rise != null:
		var skipped := _rise.playing      # (else it's up there already)
		_rise.at_once()
		_rise.queue_free()
		_rise = null
		main.vn.modulate.a = 1.0          # (put away by now: for the next scene)
		_sheet.hide()
		if skipped:
			_comes_up()
		return
	_held = CanvasLayer.new()
	_held.layer = 20
	add_child(_held)
	var black := ColorRect.new()
	black.color = Color.BLACK
	UITheme.fill(black)
	_held.add_child(black)
	await get_tree().process_frame
	if _ended:
		return
	_listen()
	main.battle.start_landing({"hurt": Veteran.state().get("hurt", {})})
	_heard()
	await get_tree().process_frame
	await get_tree().process_frame
	_sheet.hide()
	_held.queue_free()
	_held = null


## battle.finished said "landing" (main.gd hands it on).
func fought(won: bool) -> void:
	_sheet.show()
	main.battle.hide()
	var l: Dictionary = main.battle.landing
	if not won:
		_once_more(l.get("down", []))
		return
	Veteran.state().hurt = l.get("hurt", {})
	var k: Dictionary = l.get("kills", {})
	for role in k:
		Veteran.add_kills(role, int(k[role]))
	_next()


## One of them went down (or both), and it takes two in that lift. It never
## happened: the landing again, or a break.
func _once_more(down: Array) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_again = CenterContainer.new()
	_again.theme = UITheme.build()
	UITheme.fill(_again)
	_layer.add_child(_again)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_again.add_child(col)
	var t := UITheme.title("Both men down" if down.size() != 1 else "%s is down" % Veteran.name_of(String(down[0])), 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var why := UITheme.label("Mission failed. Required: %s" % ("both men alive" if down.size() != 1 else "%s alive" % Veteran.name_of(String(down[0]))), 19, UITheme.MUTED)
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


# ================================================================ a name for the book

func _names(left: Array) -> void:
	if left.is_empty():
		_next()
		return
	var t: Dictionary = left.pop_front()
	# (over the story too: its room stands behind this page, and it takes every
	# click that gets as far as it)
	var over_it := CanvasLayer.new()
	over_it.layer = 11
	add_child(over_it)
	main.vn.live.page_over = true      # (or the scene, seen through your eyes, takes the mouse back every frame)
	var page := VetName.new()
	over_it.add_child(page)
	page.done.connect(func():
		over_it.queue_free()
		main.vn.live.page_over = false
		_names(left), CONNECT_ONE_SHOT)
	page.open(t)


# ================================================================ Esc

func _unhandled_input(event: InputEvent) -> void:
	if part == null or not (event is InputEventKey) or not event.pressed or event.echo:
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
	return {"title": String(row(at)[3]), "place": "Christophsis", "chapter": true}


# ================================================================ the dev menu

## Straight to the end of whatever is up now.
func skip() -> void:
	if part != null:
		part.skip()
