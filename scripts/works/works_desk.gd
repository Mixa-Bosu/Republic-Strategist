class_name WorksDesk
extends RefCounted
## You and the rooms that aren't there yet (Works): what the closed door, the
## bare wall or the wreck tells you, the work order you open there (WorksBoard),
## and the moment the room is done. WorksSite is what stands there meanwhile.
##
## The command room asks what you're looking at (`aim`, `tag`), calls `use` on E
## and `refresh` when something has changed.

const DARK := 4.4              # seconds it's dark while they finish it
const BLOWS := [[0.5, "hammer_metal"], [0.95, "hammer_metal"], [1.7, "crate_land"], [2.4, "hammer_metal"], [2.75, "hammer_metal"], [3.6, "module_fit"]]
const EVERY := 0.5             # seconds between two looks, while a room waits to be shown

var room: Node3D
var board: WorksBoard
var _tw: Tween
var _torch: AudioStreamPlayer
var _raising := ""
var _wait := 0.0
var _round := []               # what the crew's ways were last worked out for
var _lit := ""                 # the room with its work lamps on


func _init(r: Node3D) -> void:
	room = r


func _info(id: String) -> Dictionary:
	return room._dressing if id == "mess" else room._decks.get("hangar", {})


# ---------------------------------------------------------------- how the rooms look

## Every room as the campaign has it. One that's done while you look on is
## finished in the dark, and one you can't watch just now waits (tick).
func refresh(now := false) -> void:
	if _raising != "" and not now:
		return
	for id: String in Works.JOBS:
		var closed := Works.closed(id)
		if closed == WorksSite.shut(_info(id), id):
			if closed and id == "range":
				WorksSite.fit(_info(id), id, true)      # (the wrecks that lie there)
			_seal(id, closed)
			continue
		if not closed and not now and _seen(id):
			if room._ui_busy() or room._lifting or room._moving_view:
				_wait = EVERY
				return
			_raise(id)
			return
		_swap(id, closed)
	_lamps()
	_ways()


## The crew walk round what stands there.
func _ways() -> void:
	var now := [_lit, Works.JOBS.keys().map(shows_shut)]
	if now != _round:
		_round = now
		room._roam.stand("hub", WorksSite.in_the_way(room._dressing))
		room._roam.stand("hangar", WorksSite.in_the_way(_info("range")))


func shows_shut(id: String) -> bool:
	return WorksSite.shut(_info(id), id)


func _swap(id: String, closed: bool) -> void:
	WorksSite.fit(_info(id), id, closed)
	_seal(id, closed)
	if id == "mess":
		if room._pot_sound != null:
			room._pot_sound.stream_paused = closed
		if room._cards != null and room._cards.table != null:
			room._cards.table.visible = not closed
	if closed and id == "mess":
		if room._dinner != null:
			room._dinner.clear()
		if room._cards != null:
			room._cards.clear()
	elif closed and id == "range" and room._range != null:
		room._range.clear()
	room._roam.works_changed(id)
	if id == "brig" and room._brig != null:
		room._brig.refresh()
	if id == "memorial" and room._hall != null:
		room._hall.refresh(true)
	if room._deck != "hub" or id == "mess":
		room._walk_obstacles()


## The doors in the hangar don't open for anybody till then.
func _seal(id: String, closed: bool) -> void:
	var door: Dictionary = _info(id).get(id + "_door", {}) if id != "mess" else {}
	if not door.is_empty():
		door.sealed = closed


## The work lamps burn where they're at it.
func _lamps() -> void:
	var at := String(Works.job().get("id", "")) if Works.hands() > 0 else ""
	if at == _lit:
		return
	if _lit != "":
		WorksSite.lamps(_info(_lit), _lit, false)
	if at != "":
		WorksSite.lamps(_info(at), at, true)
	_lit = at


## Can you see it from where you are?
func _seen(id: String) -> bool:
	if not room.visible or not room.walking and not room._moving_view:
		return false
	if id == "mess":
		return (room._dressing.mess as Node3D).is_visible_in_tree()
	return room._deck == "hangar" and (id != "range" or (room._decks.hangar.reactor as Node3D).is_visible_in_tree())


func tick(delta: float) -> void:
	if _wait <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0:
		refresh()


## It goes dark, they put the last of it in, and there it is.
func _raise(id: String) -> void:
	_raising = id
	panels_shut()
	room._lifting = true
	room._hud.tags.clear()
	room._make_fade()
	Sfx.play("torch_strike", -4.0)
	_tw = room.create_tween()
	_tw.tween_method(func(k: float): room._fade.modulate.a = k, 0.0, 1.0, 0.7)
	_tw.tween_callback(func():
		_torch = Sfx.play("torch_above", -7.0)
		_swap(id, false)
		_lamps()
		_ways()
		_look(id))
	var at := 0.0
	for e in BLOWS:
		_tw.tween_interval(float(e[0]) - at)
		_tw.tween_callback(func(): Sfx.play(e[1], -5.0, 0.08))
		at = e[0]
	_tw.tween_callback(_torch_off.bind(0.6))
	_tw.tween_interval(DARK - at)
	_tw.tween_method(func(k: float): room._fade.modulate.a = 1.0 - k, 0.0, 1.0, 1.1)
	_tw.tween_callback(func():
		_raising = ""
		room._lifting = false
		room._fade.hide()
		refresh())


## Is it dark just now while they finish a room?
func in_the_dark() -> bool:
	return _raising != ""


## You face it when it's light again.
func _look(id: String) -> void:
	var walk: HubWalk = room._walk
	var to: Vector3
	match id:
		"mess":
			if room._room_here() != "mess":
				return
			to = (room._dressing.mess as Node3D).global_transform * Vector3((MessHall.X.x + MessHall.X.y) / 2.0, 0, (MessHall.Z.x + MessHall.Z.y) / 2.0)
		"range":
			to = (room._decks.hangar.root as Node3D).position + Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK)
		_:
			to = (room._decks.hangar.root as Node3D).position + Vector3(BrigRoom.DOOR_X if id == "brig" else MemorialRoom.DOOR_X, 0, ShipDecks.HG_BACK)
	var d := to - walk.pos
	if Vector2(d.x, d.z).length() > 1.0:
		walk.yaw = atan2(-d.x, -d.z)
		walk.pitch = 0.0
	walk.vel = Vector3.ZERO
	room._apply_view()


## Another campaign, or you're somewhere else at once: everything as it is now.
func clear() -> void:
	panels_shut()
	_wait = 0.0
	if _raising != "":
		_raising = ""
		if _tw != null and _tw.is_valid():
			_tw.kill()
		room._lifting = false
		room._fade.hide()
		_torch_off(0.3)
	refresh(true)


func _torch_off(secs: float) -> void:
	if _torch != null and is_instance_valid(_torch) and _torch.playing:
		Sfx.fade_out(_torch, secs)


## While the ship gets ready (RoomWarm): the wreck too, if it's still to come.
func warm(on: bool) -> void:
	if on and "mess" in Works.state().get("shut", []):
		WorksSite.fit(room._dressing, "mess", true)
	elif not on:
		refresh(true)


# ---------------------------------------------------------------- what you look at

func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if was != "":
		return ""
	if room._deck == "hub":
		# (all of the mess is the job: wherever you look in there)
		return "works:mess" if WorksSite.shut(room._dressing, "mess") and room._room_here() == "mess" else ""
	if room._deck != "hangar":
		return ""
	var base: Vector3 = (room._decks.hangar.root as Node3D).position
	for e in [["range", Vector3(RangeRoom.DOOR_X, 0, RangeRoom.BACK), 1.15, 2.8], ["range", Vector3(-4.22, 0, RangeRoom.BACK - 0.68), 0.65, 1.0], ["brig", Vector3(BrigRoom.DOOR_X, 0, ShipDecks.HG_BACK), 1.35, 3.0],
			["memorial", Vector3(MemorialRoom.DOOR_X, 0, ShipDecks.HG_BACK), 1.35, 3.0], ["memorial", WorksSite.SET_OUT, 0.65, 1.0]]:
		if not WorksSite.shut(room._decks.hangar, e[0]):
			continue
		var t := HubWalk.ray_cylinder(o, d, base + (e[1] as Vector3), e[2], e[3])
		if t >= 0.0 and t < maxf(best, 3.0):
			return "works:" + String(e[0])
	return ""


func tag(what: String) -> Dictionary:
	var id := what.trim_prefix("works:")
	var at: Vector3
	match id:
		"mess":
			# (ahead of you, not in the middle of the room)
			var eye: Vector3 = room._camera.global_position
			var ahead: Vector3 = -room._camera.global_basis.z
			at = eye + (Vector3(ahead.x, 0, ahead.z).normalized() * 2.4) + Vector3(0, 0.05, 0)
		"range":
			at = (room._decks.hangar.root as Node3D).position + Vector3(RangeRoom.DOOR_X, 2.2, RangeRoom.BACK - 0.4)
		_:
			at = (room._decks.hangar.root as Node3D).position + Vector3(BrigRoom.DOOR_X if id == "brig" else MemorialRoom.DOOR_X, 2.35, ShipDecks.HG_BACK - 0.6)
	var why := Works.problem(id)
	var out := {"id": what, "at": at, "lift": 26.0, "title": String(Works.JOBS[id].name), "sub": Works.sub(id), "amber": why == "" or Works.on(id) and Works.hands() == 0}
	if not why in ["", "In progress"] and not Works.on(id):
		out.sub = why
	out["keys"] = [["E", "Troopers" if Works.on(id) else String(Works.JOBS[id].do)]]
	return out


func use(what: String) -> void:
	open(what.trim_prefix("works:"))


## The work order for one of them.
func open(id: String) -> void:
	if Works.open(id):
		return
	if board == null or not is_instance_valid(board):
		board = WorksBoard.new()
		room._hud.get_parent().add_child(board)
		Sfx.screen(board)
		board.started.connect(func(_id: String): refresh())
	board.open(id)


func busy() -> bool:
	return board != null and is_instance_valid(board) and board.visible


func panels_shut() -> void:
	if busy():
		board.close()
