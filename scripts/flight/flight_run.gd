class_name FlightRun
extends Node
## One flight of yours from beginning to end (Casper, Dec 28 and 29): from the
## holotable or the catwalk into your fighter (FlightLaunch), the sortie itself
## (FlightLesson, FlightPatrol), and home again (FlightHome), all over the
## Mixoo-1's rooms as they stand. Modelled on SoiRun.
##
## main.gd makes one, puts it in the tree and calls start(). `over` with what
## Wings.landed made of it, once you are back in the room.

signal over(card: Dictionary)

var main: Node
var order := {}                ## {kind, level, seed}
var with := {}                 ## the clone on your wing ({} = alone)
var part: FlightPart
var scene: FlightLaunch        ## the way there, and the way back
var at := ""                   ## "there", "up", "back"
var card := {}
var _layer: CanvasLayer
var _sheet: ColorRect
var _mouse := Input.MOUSE_MODE_VISIBLE
var _ended := false
var _began := false
var _ready_ := false
var _up := false
var _kept: Array = []          ## the files of the sky, till it is built
var _waits := false            ## the developer menu is open over it


func _init() -> void:
	name = "FlightRun"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 9            # (under the menus, over every 3D picture)
	add_child(_layer)
	_sheet = ColorRect.new()
	_sheet.color = Color.BLACK
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.hide()
	UITheme.fill(_sheet)
	_layer.add_child(_sheet)


## from: "table" from the war room, "deck" from beside her.
func start(m: Node, what: Dictionary, mate: Dictionary, from := "table") -> void:
	main = m
	order = what.duplicate()
	with = mate
	at = "there"
	for path in files(order):
		ResourceLoader.load_threaded_request(path)
	scene = FlightLaunch.begin(main.room, _pair().merged({"from": from}))
	scene.process_mode = Node.PROCESS_MODE_PAUSABLE
	scene.hold = _still_loading
	scene.over.connect(_there, CONNECT_ONE_SHOT)


## What the sky is made of, read from the disk while you climb in.
static func files(what: Dictionary) -> Array:
	var kinds := ["mixoo", "vulture"]
	var level := int(what.get("level", 0))
	if level >= 1:
		kinds.append("trifighter")
	if level >= 3:
		kinds.append("hyena")
	var out := ["res://assets/ground/dark_rock_albedo.jpg", "res://assets/ground/dark_rock_normal.jpg", ShipSkin.PANELS, ShipSkin.PANELS_N, HullPaint.PLATES, HullPaint.PLATES_N,
		"res://scripts/space/space_view.gd"]
	for k in kinds:
		for path in HoloMap.SHIP_MODELS.get(k, []):
			if ResourceLoader.exists(path):
				out.append(path)
				break
	if String(what.get("kind", "")) == "courier":
		out.append(SeparatistShuttle.MODEL)
	return out


func lesson() -> bool:
	return String(order.get("kind", "")) == Wings.LESSON


## Who goes with you, as the scenes want him.
func _pair() -> Dictionary:
	if lesson():
		return {"mate": VnBust.look_of("hunker"), "cast": "hunker", "who": "hunker"}
	if with.is_empty():
		return {}
	return {"mate": Wings.look_of(with), "cast": "", "who": Aboard.id_of(with), "uid": int(with.get("uid", -1))}


func busy() -> bool:
	return not _ended


func stop() -> void:
	_ended = true
	Picture.in_space(false, get_tree())
	if scene != null and is_instance_valid(scene):
		scene.put_back()
	scene = null
	_drop()
	queue_free()


# ================================================================ up there

## (Asked on the black at the end of the way there: the sky is put up behind it.)
func _still_loading() -> bool:
	if not _began:
		_began = true
		_build()
	return not _ready_


func _build() -> void:
	await get_tree().process_frame
	if _ended:
		return
	for path in files(order):
		_kept.append(ResourceLoader.load_threaded_get(path))
	Picture.in_space(true, get_tree())
	part = (FlightLesson.new() as FlightPart) if lesson() else FlightPatrol.new()
	part.process_mode = Node.PROCESS_MODE_PAUSABLE
	part.visible = false
	add_child(part)
	part.over.connect(_part_over, CONNECT_ONE_SHOT)
	part.begin(_args())
	_kept.clear()
	_ready_ = true


func _args() -> Dictionary:
	var out := {"world": Wings.world(), "look": LiveLooks.you(), "stats": Wings.stats(), "kind": String(order.kind), "level": int(order.get("level", 0)),
		"best": float(Wings.state().get("best", 0.0)), "mate": Wings.hunker_args() if lesson() else Wings.mate_args(with)}
	if order.has("seed"):
		seed(int(order.seed))
	return out


func _there() -> void:
	if _ended:
		return
	_sheet.show()
	if not _ready_:
		_still_loading()
		while not _ready_:
			await get_tree().process_frame
			if _ended:
				return
	scene.put_back()
	scene = null
	main.room.visible = false
	at = "up"
	part.visible = true
	part.w.cam.make_current()
	await part.warm_up()
	if _ended:
		return
	await get_tree().process_frame
	_up = true
	part.go()
	_sheet.hide()
	if lesson() or String(order.kind) == "course":
		Sfx.music("music_hub")
	else:
		Sfx.battle_music(false, "space", Wings.world())


func _part_over(res: Dictionary) -> void:
	if _ended:
		return
	_sheet.show()
	_up = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	card = Wings.landed(order, res, with)
	var hurt := 1.0 - float(res.get("hull", 1.0))
	var down := String(res.get("how", "")) == "down"
	var alone: bool = bool(res.get("mate_home", false))      # (he went home before you: his is on its cradle already)
	_drop()
	Picture.in_space(false, get_tree())
	main.room.visible = true
	main.room.make_camera_current()
	Sfx.music("music_hub")
	await get_tree().process_frame
	if _ended:
		return
	if down:
		# (the gunship that picked you up brings you to the lift)
		main.room.stand_on_deck("hangar")
		await get_tree().create_timer(0.4).timeout
		_finish()
		return
	at = "back"
	scene = FlightHome.begin_home(main.room, ({} if alone else _pair()).merged({"hurt": hurt}))
	scene.process_mode = Node.PROCESS_MODE_PAUSABLE
	scene.over.connect(_back_home, CONNECT_ONE_SHOT)
	await get_tree().process_frame
	_sheet.hide()


func _back_home() -> void:
	if _ended:
		return
	scene.put_back()
	scene = null
	main.room.stand_on_deck("catwalk")
	_finish()


func _finish() -> void:
	if _ended:
		return
	_ended = true
	_sheet.show()
	_sheet.create_tween().tween_property(_sheet, "color:a", 0.0, 0.45)
	over.emit(card)


func _drop() -> void:
	if part != null and is_instance_valid(part):
		part.queue_free()
	part = null


# ================================================================ Esc

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or (event as InputEventKey).keycode != KEY_ESCAPE or not _flying():
		return
	get_viewport().set_input_as_handled()
	_menu()


## You have the stick, and nothing lies over the picture.
func _flying() -> bool:
	return _up and not _ended and part != null and not part.ended and not _waits and not main.system_menu.visible


func _menu() -> void:
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.system_menu.closed.connect(_go_on, CONNECT_ONE_SHOT)
	main.system_menu.open("main", true, self)


## Another window came in front of the game: she doesn't fly on without you.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _flying() and not part.hand.is_valid():
		_menu()


## Everything stands still behind the developer menu.
func _process(_delta: float) -> void:
	var on: bool = main != null and main.dev_menu != null and main.dev_menu.visible
	if on == _waits or _ended:
		return
	_waits = on
	for n: Node in [part, scene]:
		if n != null and is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_PAUSABLE
	if on:
		_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = _mouse


func _go_on() -> void:
	if part != null and is_instance_valid(part) and not _ended:
		Input.mouse_mode = _mouse


## The pause menu's page (SystemMenu).
func standing() -> Dictionary:
	return {"title": String(Wings.KINDS[String(order.kind)].name), "place": String(Game.planets[Wings.world()].name), "chapter": true, "saved": "Saved: before take-off"}


## The dev menu and tests: straight to the end of whatever is up now.
func skip() -> void:
	if part != null and _up:
		part.skip()
	elif scene != null and is_instance_valid(scene):
		scene.skip()
