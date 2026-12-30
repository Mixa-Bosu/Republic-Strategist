class_name RangeMen
extends RefCounted
## The men at the firing range: who shoots how well, the carbines on the counters
## for them, whose lane is whose, and what they say about your rounds and theirs.
## CrewShoot is a man doing it.

## The most each of them has hit in a round of twenty, when you come aboard.
const BEST := {"sully": 20, "rook": 19, "pike": 17, "chime": 9, "dumpling": 6}
## One shot of his: how likely it hits, the seconds he needs to see a droid,
## and the seconds to the next shot.
const SHOTS := {
	"sully": [0.88, 0.28, 0.30], "rook": [0.40, 0.32, 0.30], "looker": [0.46, 0.42, 0.34], "pike": [0.40, 0.45, 0.40],
	"crowe": [0.32, 0.55, 0.42], "finch": [0.22, 0.22, 0.17], "halves": [0.22, 0.45, 0.36], "dumpling": [0.09, 0.60, 0.30],
}
const ANYBODY := [0.3, 0.45, 0.36]
const POWER := 1.5                    # so a B2 takes two
const LANES := [0, 2]                 # the middle one is always yours
const QUIET := 7.0                    # seconds from one remark to the next, at the least

var you: PlayerRange
var guns := {}                        # lane -> {node, home (the world)}
var _said := 0.0
var _comes := 12.0                    # seconds till somebody has heard you and comes along
var _last := {}


func _init(p: PlayerRange) -> void:
	you = p
	for i in LANES:
		var n := TrooperRig.blaster_model(1.8)
		if n == null:
			n = Node3D.new()
		RangeHands._finish(n)
		RoomDressing._set_layer(n, RangeRoom.LAYER)
		n.name = "Carbine%d" % (i + 1)
		you.hall.add_child(n)
		# (on its side, its barrel down the lane)
		var ahead := Vector3(0.90, 0.0, 0.436)
		var b := Basis(Vector3.UP, (-ahead).cross(Vector3.UP), -ahead)
		var at := Vector3(RangeRoom.LANES[i] - 0.16, 1.036 + 0.034, RangeRoom.LINE - 0.155)
		n.transform = Transform3D(b, at - b * RangeHands.grip_of("dc15s"))
		guns[i] = {"node": n, "home": n.global_transform}


## His name as the board has it.
static func called(id: String) -> String:
	return Cast.short_of(id).get_slice(" ", Cast.short_of(id).get_slice_count(" ") - 1)


func _walk() -> CrewWalk:
	return you.room._roam


## Who has that lane: he's in it, or on his last steps to it. "" for nobody.
func at(i: int) -> String:
	var w := _walk()
	for id in w.men:
		var m: CrewWalk.Man = w.men[id]
		if m.rig != null and int(m.place.get("lane", -1)) == i and m.deck == "hangar" and CrewLife.room_at(m.rig.position) == "range":
			return id
	return ""


## You're at the range by yourself: after a while one of them who likes to
## shoot and has nothing to tell you drops what he's doing and takes a lane.
func tick(delta: float) -> void:
	_comes -= delta
	if _comes > 0.0:
		return
	_comes = randf_range(50.0, 90.0)
	var w := _walk()
	if not w.on or not w.roaming() or Game.mourning() != "" or w.men.values().any(func(m): return m.rig != null and m.place.has("lane")):
		return
	var some: Array = w.men.values().filter(func(m): return m.rig != null and m.doing == CrewWalk.STAY and not m.held and not m.busy and m.next.is_empty() \
			and m.meal == null and m.rest == null and "shoot" in m.life.get("jobs", []) and not m.life.has("follows") and not w.hurt(m.id) and not w.braced(m) and not w._news.get(m.id, false))
	some.shuffle()
	for m: CrewWalk.Man in some:
		var lanes := w._free_places(m, "range").filter(func(p): return p.has("lane"))
		if not lanes.is_empty() and w.go(m, lanes.pick_random()):
			m.left = randf_range(60.0, 120.0)
			return


## You've come in.
func hears() -> void:
	_comes = randf_range(6.0, 20.0)


## You've taken a lane: whoever was coming for it does something else.
func makes_room(i: int) -> void:
	var w := _walk()
	for m: CrewWalk.Man in w.men.values():
		if m.rig != null and int(m.place.get("lane", -1)) == i:
			w._divert(m, w._open_place(m))


## A man's round is done.
func scored(id: String, n: int) -> void:
	var s := you._story()
	var his := int((s.men as Dictionary).get(id, BEST.get(id, 0)))
	if n > his:
		s.men[id] = n
	you.board()
	Game.queue_save()
	if n > his and BEST.has(id):
		_says(id, "better")
	elif n == 20 and RangeLines.has(id, "full"):
		_says(id, "full")
	elif randf() < 0.6:
		_says(id, "done" if n > 9 or id == "dumpling" and n > 0 else "bad")


## Your round is: somebody there has something to say about it.
func on_yours(n: int, was: int) -> void:
	var w := _walk()
	var some := []
	for id in w.men:
		var m: CrewWalk.Man = w.men[id]
		if m.rig != null and not m.busy and not m.held and m.doing == CrewWalk.STAY and CrewLife.room_at(m.rig.position) == "range" and RangeLines.OF.has(id):
			some.append(id)
	if some.is_empty():
		return
	var id: String = some.pick_random()
	var his := int((you._story().men as Dictionary).get(id, BEST.get(id, 0)))
	_says(id, "beat" if his > 0 and n > his and was <= his else ("all" if n == 20 else ("high" if n >= 16 else ("middle" if n >= 8 else "low"))))


func _says(id: String, what: String) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _said < QUIET or not (you.room._chat._hi.over or you.room._chat._hi.said()):
		return
	var text := RangeLines.of(id, what, _last.get(id, ""))
	if text != "" and you.room._chat.remark(id, text):
		_last[id] = text
		_said = now
