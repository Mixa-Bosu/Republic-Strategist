class_name TrophyDesk
extends RefCounted
## You in front of the tool board in the hangar (TrophyWall): the tag of what you
## look at, and whoever has come to see what's new on it.
##
## The command room asks what you're looking at (`aim`, `tag`) and runs `tick`.

const REACH := 2.3
const PLACES := ["the tool board", "by the tool board"]      ## CrewLife.places
const HEARS := 3.6                # metres: he says his word when you're this near

var room: Node3D
var wall: TrophyWall
var _stale := false               # something has come, and you're standing there
var _look := 0.0
var _comes := 8.0                 # seconds till somebody goes to see what's new
var _last := ""


func _init(r: Node3D) -> void:
	room = r
	wall = (room._decks.get("hangar", {}) as Dictionary).get("trophies")


## The board as the campaign has it. Nothing turns up while you look at it: then
## it waits till you don't (tick). `now`: it's dark, or you've only just come.
func refresh(now := false) -> void:
	if wall == null:
		return
	Trophies.sync()
	_stale = not now and _seen()
	if not _stale:
		wall.refresh(now)


func _seen() -> bool:
	if not room.visible or room._deck != "hangar":
		return false
	var cam: Camera3D = room._camera
	return cam.global_position.distance_to(wall.global_position) < 30.0 and cam.is_position_in_frustum(wall.to_global(Vector3(0, 2.0, 0)))


## The first time it's drawn is behind the loading screen: with a piece of each
## paint on it, so that none of them has to be made ready when it turns up.
func warm(on: bool) -> void:
	if wall != null:
		wall.warm(on)


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or wall == null:
		return
	_look = 0.4
	if _stale and not _seen():
		refresh()
	if not (Trophies.state().fresh as Array).is_empty():
		_somebody(0.4)


# ---------------------------------------------------------------- what you look at

func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if was != "" or wall == null or room._deck != "hangar":
		return ""
	var at := wall.to_local(o)
	if at.z < 0.0 or at.z > REACH + 0.5:
		return ""
	var hit := wall.under(at, wall.global_basis.inverse() * d, minf(best, REACH))
	return "trophy:" + hit if hit != "" else ""


func tag(what: String) -> Dictionary:
	var id := what.trim_prefix("trophy:")
	var says := Trophies.words(id)
	var b := wall.box_of(id)
	return {"id": what, "at": wall.to_global(Vector3(b.get_center().x, b.end.y - 0.01, b.get_center().z)), "lift": 20.0, "title": says[0], "sub": says[1]}


# ---------------------------------------------------------------- and who else does

## Something new hangs there: one of them drops by to see it, and has a word to
## say about it when you come along.
func _somebody(delta: float) -> void:
	var w: CrewWalk = room._roam
	if not w.on or not w.roaming() or Game.mourning() != "":
		return
	var fresh: Array = Trophies.state().fresh
	for m: CrewWalk.Man in w.men.values():
		if m.rig == null or not String(m.place.get("name", "")) in PLACES or TrophyLines.of(m.id, fresh) == "":
			continue
		if m.doing != CrewWalk.STAY:
			return                     # (on his way)
		if not _can(w, m):
			continue
		if room.walking and room._deck == "hangar" and m.rig.global_position.distance_to(room._walk.pos) < HEARS:
			_says(m)
		return
	_comes -= delta
	if _comes > 0.0:
		return
	_comes = randf_range(40.0, 70.0)
	var some: Array = w.men.values().filter(func(m: CrewWalk.Man) -> bool: return _can(w, m) and not m.life.has("follows") and TrophyLines.of(m.id, fresh) != "")
	some.shuffle()
	for m: CrewWalk.Man in some:
		var free := w._free_places(m, "hangar").filter(func(p: Dictionary) -> bool: return p.name in PLACES)
		if not free.is_empty() and w.go(m, free[0]):
			m.left = randf_range(80.0, 130.0)
			return


static func _can(w: CrewWalk, m: CrewWalk.Man) -> bool:
	return m.rig != null and m.doing == CrewWalk.STAY and not m.held and not m.busy and m.next.is_empty() and m.meal == null and m.rest == null \
		and not w.hurt(m.id) and not w.braced(m) and not w._news.get(m.id, false)


func _says(m: CrewWalk.Man) -> void:
	var chat = room._chat
	if room._ui_busy() or not (chat._hi.over or chat._hi.said()):
		return
	var fresh: Array = Trophies.state().fresh
	var text := TrophyLines.of(m.id, fresh, _last)
	if text == "":
		text = _last
	if not chat.remark(m.id, text):
		return
	_last = text
	fresh.clear()
	m.left = minf(m.left, randf_range(14.0, 26.0))
	Game.queue_save()
