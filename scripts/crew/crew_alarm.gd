class_name CrewAlarm
extends RefCounted
## What the men do when the ship goes to red (ShipAlert). They leave what they
## are at and go to their stations at a hurried walk, one after the other,
## whoever is nearest to you first. Where you can't see it they are there
## already. Nobody strolls or chats until it's over, and one or two of them have
## a word for you as they go by.

## Who belongs where: the first of these that is free.
const STATIONS := {
	"minks": ["table left", "table right"],
	"uro": ["crew bank", "by the crew bank"],
	"rook": ["targeting", "table far"],
	"starrs": ["far console", "window right"],
	"pike": ["the medbay desk", "the medicine shelf"],
	"sully": ["the foot of the bed", "the near bed's end"],
	"torque": ["hangar console", "by the console"],
	"crowe": ["gunship door", "by the door"],
	"looker": ["by the door", "gunship door"],
	"finch": ["gunship nose", "by the nose"],
	"halves": ["back racks", "the open lockers"],
	"dumpling": ["the open lockers", "back racks"],
}
## The men without a name in the story, by what they're trained for.
const BY_CLASS := {
	"pilot": ["the nav station", "the systems panel", "by the nose", "hangar mouth"],
	"medic": ["the near bed's end", "the bacta tank", "the second bed"],
	"signaller": ["window right", "window left"],
}
const ANY := ["hangar mouth", "by the crates", "by the mouth", "the containers", "by the fuel tank", "crates", "window left"]
## On this deck, for whoever would have to wait too long for the lift.
const SPARE := {"hub": ["back racks", "window left", "window right", "by the crew bank", "table right"],
	"hangar": ["by the tool cart", "by the crates", "hangar mouth", "by the mouth"]}
const MOST := 5                # walking at a time
const RIDES := 2               # and how many of them take the lift
const ROOM := 2.5              # nobody sets off with another on the move that near
## The ones who don't walk like that in a hurry: how they do then.
const HURRY := {"officer": "march", "pad": "march", "stroll": "easy", "slouch": "easy", "swagger": "jaunty", "waddle": "plain", "heavy": "plain", "tired": "plain"}
const NEAR := 7.0              # a man has a word for you from that far
const WORDS := 2
const GIVES_UP := 25.0         # seconds after which it isn't worth saying

var on := false
var _room: Node
var _kind := ""
var _line: Array = []          # the men who still have to set off
var _planned := false
var _gap := 0.0
var _rides := 0
var _meant := {}               # names of the places somebody is on his way to
var _words := 0                # how many more of them say something
var _word_in := 0.0
var _t := 0.0
var _spoke := ""


func _init(room: Node) -> void:
	_room = room


static func way(gait: String) -> String:
	return HURRY.get(gait, gait)


## hurry: to their stations. Else somebody has a word about it, and that's all.
func begin(kind: String, hurry: bool) -> void:
	_kind = kind
	_t = 0.0
	_spoke = ""
	_words = WORDS if hurry else 1
	_word_in = randf_range(1.6, 2.6)
	_planned = not hurry
	_line.clear()
	if not hurry or _room._roam.still:
		return
	on = true
	_room._roam.alarmed = true
	_room._chat.alarmed = true
	_room._chat.quiet()


## Whoever is on his way still gets there; then they get on with things again,
## not all at once.
## (Pirates are still worth a word after they've gone, unless `all` of it is over.)
func end(all := false) -> void:
	_line.clear()
	if on or all:
		_kind = ""
	if not on:
		return
	on = false
	_room._roam.alarmed = false
	_room._chat.alarmed = false
	for m: CrewWalk.Man in _room._roam.men.values():
		m.left = randf_range(6.0, 70.0)


func tick(delta: float, covered: bool) -> void:
	if _kind == "" or covered or _room._roam.still:
		return
	_t += delta
	if not on and (_words <= 0 or _t > GIVES_UP):
		_kind = ""
		return
	_talk(delta)
	if not on or not _room._roam.on:
		return
	if not _planned:
		_planned = true
		_plan()
	_gap -= delta
	if _gap > 0.0 or _line.is_empty() or hurrying() >= MOST:
		return
	var i := _line.find_custom(_clear)
	if i < 0:
		_gap = 0.2
		return
	var m: CrewWalk.Man = _line.pop_at(i)
	if _can(m):
		_gap = randf_range(0.4, 0.9) if _send(m) else 0.0


## Nobody is setting off right next to him, or coming by: those two would only
## be in each other's way.
func _clear(m: CrewWalk.Man) -> bool:
	return not _room._roam.men.values().any(func(o: CrewWalk.Man):
		return o != m and o.rig != null and o.deck == m.deck and o.doing in [CrewWalk.RISE, CrewWalk.TURN, CrewWalk.WALK] and o.pos().distance_to(m.pos()) < ROOM)


## How many are on their way.
func hurrying() -> int:
	return _room._roam.men.values().filter(func(m: CrewWalk.Man): return m.alarm and m.doing != CrewWalk.STAY).size()


func _can(m: CrewWalk.Man) -> bool:
	var crew: CrewWalk = _room._roam
	return m.rig != null and not m.held and not m.busy and m.dash == null and m.most == INF and not crew.hurt(m.id) and not m.life.has("works") \
		and not crew.hatless(m) and not crew.braced(m) and not (_room._brig != null and _room._brig.guides(m.id))


func _plan() -> void:
	var crew: CrewWalk = _room._roam
	var eye: Vector3 = _room._camera.global_position
	_meant.clear()
	_rides = 0
	_gap = 0.0
	var all := crew.men.values().filter(_can)
	all.sort_custom(func(a: CrewWalk.Man, b: CrewWalk.Man): return eye.distance_squared_to(a.rig.position) < eye.distance_squared_to(b.rig.position))
	for m: CrewWalk.Man in all:
		if _sees(m.rig.position, CrewLife.room_at(m.rig.position), m.deck):
			_line.append(m)
			continue
		var to := _station(m)
		if to.is_empty() or _there(m, to):
			continue
		if _sees(to.at, to.room, to.deck):
			_line.append(m)
		else:
			crew._put(m, to)


## Off he goes, or he stays where he is if there's nowhere for him.
func _send(m: CrewWalk.Man) -> bool:
	var crew: CrewWalk = _room._roam
	var to := _station(m)
	if not to.is_empty() and to.deck != m.deck:
		if _rides < RIDES:
			_rides += 1
		else:
			to = _first(m, SPARE.get(m.deck, []))
	if to.is_empty() or _there(m, to) or crew.polite.shut_off(m, to):
		return false
	m.alarm = true
	if not crew._divert(m, to):
		m.alarm = false
		return false
	_meant[to.name] = true
	return true


func _there(m: CrewWalk.Man, to: Dictionary) -> bool:
	return m.deck == to.deck and (m.place.at as Vector3).distance_to(to.at) < 0.3


## Where he belongs now. Somebody who has something to tell you stays where you
## find him, and the watch in the brig has its station.
func _station(m: CrewWalk.Man) -> Dictionary:
	var crew: CrewWalk = _room._roam
	if crew._news.get(m.id, false) or m.post.has("guard") or m.life.get("watch", false):
		return m.post
	if m.id == "plasma":
		for p in crew.places:
			if p.room == "reactor" and p.kind == "console" and _open(m, p):
				return p
	var some: Array = STATIONS.get(m.id, [])
	if Aboard.is_man(m.id):
		some = BY_CLASS.get(Classes.of(Aboard.trooper(m.id)), []) + ANY
	var to := _first(m, some)
	return m.post if to.is_empty() else to


func _first(m: CrewWalk.Man, names: Array) -> Dictionary:
	for n in names:
		var p: Dictionary = _room._roam.place_named(n)
		if not p.is_empty() and _open(m, p):
			return p
	return {}


func _open(m: CrewWalk.Man, p: Dictionary) -> bool:
	var crew: CrewWalk = _room._roam
	return m.place == p or not (crew._shut(p) or crew.closed(p.room) or p.deck != m.deck and _room.lift_locked() or _meant.has(p.name) or crew._taken(p, m))


## Could you see somebody there from where you are, or nearly?
func _sees(at: Vector3, where: String, deck: String) -> bool:
	if deck != _room._deck:
		return false
	match where:
		"hall", "bunk", "lock":
			if not _room._roam._open("annex"):
				return false
		"med", "mess":
			if not _room._roam._open(where):
				return false
		"reactor", "range", "brig", "memorial":
			if not _room._decks.hangar.has(where) or not (_room._decks.hangar[where] as Node3D).visible:
				return false
	var cam: Camera3D = _room._camera
	var far := cam.global_position.distance_to(at)
	return far < 5.0 or far < 30.0 and cam.is_position_in_frustum(at + Vector3.UP)


# ---------------------------------------------------------------- a word as they go by

func _talk(delta: float) -> void:
	if _words <= 0 or _t > GIVES_UP or not _room.walking or _room._ui_busy():
		return
	_word_in -= delta
	if _word_in > 0.0:
		return
	_word_in = 0.5
	var you: Vector3 = _room._walk.pos
	var some: Array = _room._crew.keys().filter(func(id: String) -> bool:
		var rig: TrooperRig = _room.crew_rig(id)
		return id != _spoke and rig != null and rig.visible and rig.position.distance_to(you) < NEAR and not _room._roam.hurt(id) and _room._roam.abed(id) == null)
	# (rather somebody you have before you)
	some.sort_custom(func(a, b): return _off(a) < _off(b))
	for id in some:
		var text := AlarmLines.pick(id, _kind)
		if text != "" and _room._chat.ask_you(id, text):
			_spoke = id
			_words -= 1
			_word_in = randf_range(4.0, 6.0)
			return


func _off(id: String) -> float:
	var to: Vector3 = _room.crew_rig(id).position - _room._walk.pos
	return Vector2(to.x, to.z).length() * (2.0 if to.normalized().dot(_room._walk.forward()) < 0.3 else 1.0)
