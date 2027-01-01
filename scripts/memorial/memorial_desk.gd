class_name MemorialDesk
extends RefCounted
## You in the memorial hall: whose niche you stand before, his service record,
## and the roll call at the rifle (RollCall). MemorialRoom is the room,
## MemorialWall who is in it.
##
## The command room asks what you're looking at (`aim`, `tag`), calls `use` on E
## and runs `tick`.

const REACH := 2.5
const FINE := 6.0              # metres from its door: from there on its shadows count

var room: Node3D
var info: Dictionary
var wall: MemorialWall
var call: RollCall
var _view: Viewport
var _was := []                 # how the shadows were set up


func _init(r: Node3D) -> void:
	room = r
	info = room._decks.get("hangar", {})


func _base() -> Vector3:
	return (info.root as Node3D).position


func open() -> bool:
	return info.has("memorial") and not Works.closed("memorial")


## Are you in there?
func here() -> bool:
	return room.walking and room._deck == "hangar" and MemorialRoom.has(room._walk.pos)


## The hall as it is now: the first time all of it is made, and after that only
## who has come since. That takes a moment, so it's done while it's dark (`now`);
## otherwise the helmets come one a frame (tick).
func refresh(now := false) -> void:
	if not open():
		clear()
		return
	if wall == null:
		if not now:
			return
		MemorialRoom.fill(info)
		wall = MemorialWall.new()
		info.memorial.add_child(wall)
	var all := Game.fallen.duplicate()
	all.reverse()
	wall.show_all(all, now)
	if now:
		_hats_off()


## Whoever stands in there has his helmet under his arm by the time you see him.
func _hats_off() -> void:
	for m: CrewWalk.Man in room._roam.men.values():
		if m.rig != null and m.doing == CrewWalk.STAY and m.place.get("room", "") == "memorial" and CrewLife.room_at(m.rig.position) == "memorial":
			room._roam.hat_off(m)


## Another campaign, or you're somewhere else at once.
func clear() -> void:
	if call != null:
		call.over()
		call = null
	_shadows(false)


func warm(on: bool) -> void:
	if on and open():
		refresh(true)


func tick(delta: float) -> void:
	if wall == null:
		return
	wall.tick()
	if call != null and not call.tick(delta):
		call = null
	var seen: bool = (info.memorial as Node3D).is_visible_in_tree()
	var eye: Vector3 = room._camera.global_position - _base()
	_shadows(seen and room._deck == "hangar" and eye.distance_to(Vector3(MemorialRoom.DOOR_X, 1.5, ShipDecks.HG_BACK)) < FINE or here())
	if seen:
		wall.shine(eye)
	# (out of there, and once you don't see it, it's on his head again)
	for m: CrewWalk.Man in room._roam.men.values():
		if m.rig != null and m.moves != null and m.moves.has_hat() and CrewLife.room_at(m.rig.position) != "memorial" and not room._roam.watched(m):
			room._roam.hat_on(m)


## The stars throw long shadows in there, the only ones: while you're in they have
## a quarter of the shadow map to themselves, in full depth.
func _shadows(on: bool) -> void:
	if on == (_view != null):
		return
	if on:
		_view = room.get_viewport()
		_was = [_view.positional_shadow_atlas_16_bits, _view.get_positional_shadow_atlas_quadrant_subdiv(0)]
		_view.positional_shadow_atlas_16_bits = false
		_view.set_positional_shadow_atlas_quadrant_subdiv(0, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1)
	else:
		if is_instance_valid(_view):
			_view.positional_shadow_atlas_16_bits = _was[0]
			_view.set_positional_shadow_atlas_quadrant_subdiv(0, _was[1])
		_view = null


# ---------------------------------------------------------------- what you look at

func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if was != "" or wall == null or call != null or room._deck != "hangar" or not MemorialRoom.has(o) or not open():
		return ""
	var p := o - _base()
	var stand := HubWalk.ray_cylinder(p, d, MemorialRoom.CROSS, 0.36, 1.72)
	var who := wall.under(p, d, minf(best, REACH))
	if stand >= 0.0 and stand < minf(best, REACH) and (who.is_empty() or stand < float(who[1])):
		return "memorial_rifle"
	return "memorial_niche:%d" % who[0] if not who.is_empty() else ""


func tag(what: String) -> Dictionary:
	if what == "memorial_rifle":
		var n := Game.fallen.size()
		var out := {"id": what, "at": _base() + MemorialRoom.CROSS + Vector3(0, MemorialRoom.HAT_Y + 0.30, 0), "lift": 26.0, "title": "Roll call", "sub": "Fallen: %s" % (str(n) if n > 0 else "none")}
		if n > 0:
			out["keys"] = [["E", "Begin"]]
		return out
	var i := int(what.get_slice(":", 1))
	var t: Dictionary = wall.men[i]
	return {"id": "memorial_niche", "at": _base() + MemorialRoom.niche(i) * Vector3(0, MemorialRoom.SIZE - 0.03, 0.02), "lift": 20.0, "title": Ranks.called(t), "sub": "\n".join(about(t)),
		"keys": [["E", "Service record"]]}


## His number, where he fell, and what was written about him, if anything was.
static func about(t: Dictionary) -> Array:
	var num := String(t.get("num", ""))
	var where := String((t.get("fell", {}) as Dictionary).get("p", ""))
	var said := epitaph(t)
	return [num if CloneNames.has_name(t) else "", "Last battle: " + where if where != "" else "", "\"%s\"" % said if said != "" else ""].filter(func(s: String) -> bool: return s != "")


## The line they left for him in the freighter (Veteran), "" for anybody else.
static func epitaph(t: Dictionary) -> String:
	for k in ["v_pilot_line", "v_lost_line"]:
		var p := String(Game.flags.get(k, "")).split("|")
		if p.size() == 3 and p[1] != "" and p[1] == String(t.get("num", Veteran._number(t))):
			return p[2]
	return ""


func use(what: String) -> void:
	if what == "memorial_rifle":
		if not Game.fallen.is_empty():
			call = RollCall.new(self)
	else:
		room.trooper_requested.emit(int(wall.men[int(what.get_slice(":", 1))].get("uid", -1)))


## Are they reading the names?
func busy() -> bool:
	return call != null


## A key or a click while they do. True: it's been dealt with.
func input(event: InputEvent) -> bool:
	return call != null and call.input(event)
