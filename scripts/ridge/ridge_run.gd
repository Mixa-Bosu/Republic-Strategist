class_name RidgeRun
extends Node
## Plays Lieutenant Rook's story, one part after another: at his lockers, then
## what he tells you (you're Private Rook in it), and his lockers again. The
## scenes aboard are story/ridge/*.txt over main.gd's story player, the rest are
## VetParts in scripts/ridge. Modelled on SoiRun and VetRun.
##
## Where you are is Ridge.state().part, saved as each part begins, and `mark`
## for how far you got in it (VetPart.reached): closing the game anywhere brings
## you back there.
##
## main.gd makes one, puts it in the tree and calls start(). `over` when he has
## told you all of it and you're aboard again.

signal over(card: Dictionary)

## [its name, what it is, the part's file, what the pause menu calls it, an autosave here]
const PARTS := [
	["aboard", "story", "", "Rook's lockers", true],
	["soup", "part", "ridge_soup", "The soup", true],
	["set", "part", "ridge_set", "The set", true],
	["trench", "part", "ridge_trench", "The trench", true],
	["wire", "part", "ridge_wire", "Out along the wire", true],
	["medic", "part", "ridge_medic", "Fives-Two", true],
	["plain", "part", "run/run_crossing", "No man's land", true],
	["ruin", "part", "run/run_trench", "The second trench", true],
	["mine", "part", "run/run_shaft", "The mine", true],
	["far", "part", "run/run_dawn", "First light", true],
	["report", "part", "run/run_report", "Command", true],
	["told", "story", "", "Rook's lockers", false],
]
## The same ridge, for a night, once he has asked you for it.
const NIGHT := [
	["mission", "fight", "", "The ridge", true],
	["last", "part", "ridge_last", "The set", true],
]
const DIR := "res://scripts/ridge/%s.gd"
const PLACE := "Mimban"

static var stands_in := {}     ## {file: script} for a part that isn't written yet (tests)

var main: Node
var part: VetPart              ## the playable part that is up now
var at := ""                   ## the part's name
var _layer: CanvasLayer
var _sheet: ColorRect
var _up: Tween                 # the black going away
var _again: Control            # lost: that one again?
var _mouse := Input.MOUSE_MODE_VISIBLE
var _ended := false


## The parts he plays now.
static func rows() -> Array:
	return NIGHT if Ridge.step() == "night" else PARTS


static func row(called: String) -> Array:
	for r in PARTS + NIGHT:
		if r[0] == called:
			return r
	return PARTS[0]


## Has it been written yet?
static func here(r: Array) -> bool:
	if r[1] == "fight":
		return true
	if r[1] == "story":
		return FileAccess.file_exists(Ridge.story_path(r[0]))
	return stands_in.has(r[2]) or ResourceLoader.exists(DIR % r[2])


## What comes after it.
static func after(called: String) -> String:
	for all in [PARTS, NIGHT]:
		for i in all.size():
			if all[i][0] == called:
				return String(all[i + 1][0]) if i + 1 < all.size() else ""
	return ""


func _init() -> void:
	name = "RidgeRun"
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
	var from := String(Ridge.state().get("part", ""))
	_play(from if from != "" else String(rows()[0][0]))


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	main.vn.live.names = {}
	main.battle.hud.modulate.a = 1.0
	_drop_part()
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	_black()
	if called == "":
		_ended = true
		main.vn.live.names = {}
		if Ridge.step() == "night":
			over.emit(Ridge.finish_night())
			return
		Ridge.finish()
		over.emit({})
		return
	at = called
	var r := row(called)
	if not here(r):
		push_warning("RidgeRun: no such part yet: " + called)
		_play(after(called))
		return
	Ridge.state().part = called
	if called == "medic" and String(Ridge.state().get("mark_in", "")) != called:
		RunStory.fresh()
	Game.queue_save()
	if r[4]:
		Saves.autosave("%s: %s" % [PLACE, r[3]])
	if r[1] == "story":
		_story(called)
	elif r[1] == "fight":
		_fight()
	else:
		_part(String(r[2]))


func _next() -> void:
	_play(after(at))


## The black is there at once, and goes away slowly.
func _black() -> void:
	if _up != null:
		_up.kill()
		_up = null
		main.battle.hud.modulate.a = 1.0
	_sheet.modulate.a = 1.0
	_sheet.show()


# ================================================================ a scene

func _story(called: String) -> void:
	main.vn.live.names = Ridge.names()
	Ridge.set_flags()
	main._play_story(Ridge.story_path(called), _next)
	# (The scene comes up out of its own black, and not before the place is there:
	# until then the story player shows an empty box for words.)
	for i in 240:
		if at != called or _ended or not main.vn.visible or main.vn.live.on():
			break
		await get_tree().process_frame
	for i in 3:
		await get_tree().process_frame
	if at == called and not _ended:
		_sheet.hide()


# ================================================================ a playable part

func _part(file: String) -> void:
	await get_tree().process_frame        # (the black is on the screen before the place is built)
	if _ended:
		return
	part = (stands_in[file] if stands_in.has(file) else load(DIR % file) as GDScript).new()
	part.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(part)
	part.over.connect(_part_over, CONNECT_ONE_SHOT)
	part.reached.connect(_reached)
	var it: Node = part
	if _by_itself(it.get_script()):
		it.set_up()
	it.begin(_args())
	await it.warm_up()
	if _ended or part != it:
		return
	await get_tree().process_frame
	_sheet.hide()          # (a part comes up out of a black of its own: VetHud)


## Does it want its place built from outside, before begin()? (RidgeSet does: a
## set_up of its own that needs nothing. The others see to it in begin.)
static func _by_itself(s: GDScript) -> bool:
	for m in s.get_script_method_list():
		if m.name == "set_up":
			return (m.args as Array).size() == (m.default_args as Array).size()      # (the first one is its own, VetPart's comes after it)
	return false


## How far you had got in it: what it said itself (VetPart.reached). At the
## start of a part of the run to command, what Rook brings from the last one.
func _args() -> Dictionary:
	var s := Ridge.state()
	if String(s.get("mark_in", "")) == at:
		return (s.get("mark", {}) as Dictionary).duplicate(true)
	if String(row(at)[2]).begins_with("run/"):
		return (s.get("carry", {}) as Dictionary).duplicate(true)
	return {}


func _reached(where: Dictionary) -> void:
	var s := Ridge.state()
	s.mark_in = at
	s.mark = where.duplicate(true)
	Game.queue_save()


func _part_over(res: Dictionary) -> void:
	_black()
	_drop_part()
	if String(res.get("how", "won")) == "lost":
		_play(at)              # (that one again, from its last checkpoint)
		return
	var s := Ridge.state()
	s.erase("mark_in")
	s.erase("mark")
	Ridge.book(at, res)
	s.carry = {}
	for k: String in ["packs", "bombs", "left", "rifle", "mate"]:
		if res.has(k):
			s.carry[k] = res[k]
	_next()


func _drop_part() -> void:
	if part != null and is_instance_valid(part):
		part.queue_free()
	part = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Tests: straight on to the next part.
func skip() -> void:
	if part != null:
		part.skip()


# ================================================================ the fight

func _fight() -> void:
	await get_tree().process_frame
	if _ended:
		return
	main.battle.start_ridge(Ridge.teams())
	main.battle.hud.modulate.a = 0.0      # (it lies over this black: they come up together)
	await get_tree().process_frame
	await get_tree().process_frame
	if _ended:
		return
	_up = _sheet.create_tween()
	_up.tween_interval(0.25)
	_up.tween_property(_sheet, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_up.parallel().tween_property(main.battle.hud, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_up.tween_callback(_sheet.hide)


## battle.finished said "ridge" (main.gd hands it on).
func fought(won: bool) -> void:
	_black()
	main.battle.hide()
	if not won:
		_once_more()
		return
	Ridge.state().out = RidgeFight.out.duplicate(true)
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
	for l: Label in [UITheme.title(String(RidgeFight.out.get("why", RidgeFight.ROW.lost)), 34), UITheme.label(String(RidgeFight.ROW.brief), 19, UITheme.MUTED)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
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
		(b as Control).custom_minimum_size.y = 46
	Sfx.wire_buttons(foot)
	_again.modulate.a = 0.0
	_again.create_tween().tween_property(_again, "modulate:a", 1.0, 0.5)


# ================================================================ Esc

## (In a scene the pause menu is the story player's to open.)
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
	return {"title": String(row(at)[3]), "place": PLACE, "chapter": true}
