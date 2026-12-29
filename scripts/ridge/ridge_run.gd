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

signal over

## [its name, what it is, the part's file, what the pause menu calls it, an autosave here]
const PARTS := [
	["aboard", "story", "", "Rook's lockers", true],
	["soup", "part", "ridge_soup", "The soup", true],
	["set", "part", "ridge_set", "The set", true],
	["trench", "part", "ridge_trench", "The trench", true],
	["wire", "part", "ridge_wire", "Out along the wire", true],
	["told", "story", "", "Rook's lockers", false],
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
var _mouse := Input.MOUSE_MODE_VISIBLE
var _ended := false


static func row(called: String) -> Array:
	for r in PARTS:
		if r[0] == called:
			return r
	return PARTS[0]


## Has it been written yet?
static func here(r: Array) -> bool:
	if r[1] == "story":
		return FileAccess.file_exists(Ridge.story_path(r[0]))
	return stands_in.has(r[2]) or ResourceLoader.exists(DIR % r[2])


## What comes after it.
static func after(called: String) -> String:
	for i in PARTS.size():
		if PARTS[i][0] == called:
			return String(PARTS[i + 1][0]) if i + 1 < PARTS.size() else ""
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
	_play(from if from != "" else String(PARTS[0][0]))


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	main.vn.live.names = {}
	_drop_part()
	queue_free()


func _play(called: String) -> void:
	if _ended:
		return
	_black()
	if called == "":
		_ended = true
		main.vn.live.names = {}
		Ridge.finish()
		over.emit()
		return
	at = called
	var r := row(called)
	if not here(r):
		push_warning("RidgeRun: no such part yet: " + called)
		_play(after(called))
		return
	Ridge.state().part = called
	Game.queue_save()
	if r[4]:
		Saves.autosave("%s: %s" % [PLACE, r[3]])
	if r[1] == "story":
		_story(called)
	else:
		_part(String(r[2]))


func _next() -> void:
	_play(after(at))


## The black is there at once, and goes away slowly.
func _black() -> void:
	if _up != null:
		_up.kill()
		_up = null
	_sheet.modulate.a = 1.0
	_sheet.show()


# ================================================================ a scene

func _story(called: String) -> void:
	main.vn.live.names = Ridge.names()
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


## How far you had got in it: what it said itself (VetPart.reached).
func _args() -> Dictionary:
	var s := Ridge.state()
	return (s.get("mark", {}) as Dictionary).duplicate(true) if String(s.get("mark_in", "")) == at else {}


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
