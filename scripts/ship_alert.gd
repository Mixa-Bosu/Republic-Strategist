class_name ShipAlert
extends RefCounted
## Red alert. One of your worlds or ships is attacked: every lamp aboard goes over
## to red, the march comes in and the men hurry to their posts (CrewAlarm). It
## stands until you have answered the attack, or the attack is over.

const RED := Color(1.0, 0.16, 0.10)
const IN := 2.5          # seconds for all the lamps to go over, from the war room outwards
const OUT := 5.0         # and back
const FULL := 90.0       # seconds aboard before it settles
const REST := 0.65       # how red the rooms are after that
const SETTLES := 9.0
const LEAST := 12.0      # a battle you leave to your captains: it stays this long all the same
const AGAIN := 300.0     # seconds from one that has the men run to the next
const POLL := 0.5

## What isn't a lamp: a hologram, the tank in the medbay, the cooler in the mess,
## the reactor itself, space in the window, a cell's signal.
const NOT_LAMPS := [Color("59bfff"), Color("7ff0c0"), Color("7fd0ff"), Color("6fdcff"), Color("6f8fc8"), Color("ff5327")]
## How much of a light goes over. The rest, and all the light that comes from
## nowhere, stays as cool as it was: that's what you see the men's colours by.
const LAMP := 0.80
const SPOT := 0.60             # (the ones that pick somebody out)
const DIM := 0.80              # how strong a light still is then
const WHITE := [0.92, 0.50]    # both for the medbay, which is white all over

var on := false
var quiet := false             # no march, no hurry: you have had those a moment ago
var kind := ""                 # what started it: "space", "ship", "ground", "pirates"
var crew: CrewAlarm
var _room: Node
var _k := 0.0                  # how far the lamps have gone over, 0 to 1
var _level := 1.0              # how red that is: 1, and REST once it has settled
var _painted := Vector2(0, 1)  # both, as the lamps have them now
var _t := 0.0                  # seconds aboard since it began
var _look_t := 0.0
var _known := []               # the attacks it knows of
var _boarding := true          # nothing looked at yet: whatever is going on isn't news
static var _fuss_at := -AGAIN
static var _drill := false     # the developer menu's: nobody is attacking
var _lights := []              # [light, where, its own colour, how much of it goes over, how strong it is then]
var _own := []                 # lamps with a paint of their own
var _shield := []              # the one across the hangar's mouth, the same way
var _pad: Light3D              # the pad's lamp belongs to CraftSwap while it has one going
var _pad_owed := false


func _init(room: Node) -> void:
	_room = room
	crew = CrewAlarm.new(room)


## Every attack on you that is going on: id -> what kind.
static func attacks() -> Dictionary:
	var out := {}
	if Game.phase != "campaign" or Game.game_over != "":
		return out
	for key in Game.battles:
		var b: Dictionary = Game.battles[key]
		if String(b.get("over", "")) != "" or b.get("test", false):
			continue
		match String(b.get("kind", "")):
			"defence":
				out["space:" + String(key)] = "space"
			"clash", "scout", "relief":
				out["space:" + String(key)] = "ship"
			"pirate":
				out["space:" + String(key)] = "pirates"
	for a in Game.armies:
		# (while they fight over it in orbit nobody has landed yet)
		if Game.hostile(a.faction) and a.faction != Game.PIRATE and a.planet != "" and Game.planets[a.planet].owner == Game.REPUBLIC \
				and not Game.battles.has(a.planet) and not (a.squads as Array).is_empty() and not Game.in_transit(a):
			out["ground:" + String(a.planet)] = "ground"
	for e in Game.encounters:
		out["pirates:%d" % int(e.id)] = "pirates"
	if _drill:
		out["drill"] = "space"
	return out


## (Developer menu) The whole of it with nobody attacking, and its end.
static func drill() -> bool:
	_drill = not _drill
	_fuss_at = -AGAIN
	return _drill


## You have decided what to do about it.
func answered(id: String) -> void:
	var done: Array = Game.flags.get("alarm_answered", [])
	if not done.has(id):
		done.append(id)
	Game.flags["alarm_answered"] = done
	_look_t = 0.0


## Another campaign: what is going on in that one when you come aboard is old news.
func forget() -> void:
	on = false
	_k = 0.0
	_known.clear()
	_boarding = true
	_look_t = 0.0
	_fuss_at = -AGAIN
	crew.end(true)
	lamps_off()


## Every frame the room is in the picture. `away`: a scene, the title or a loading
## screen is over it. Those use the same lamps, as they always burn.
func tick(delta: float, away: bool, covered: bool) -> void:
	if away:
		lamps_off()
		return
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = POLL
		_look()
	if on and not covered:
		_t += delta
	if _t > FULL and crew.on:
		crew.end()
	crew.tick(delta, covered)
	_k = move_toward(_k, 1.0 if on else 0.0, delta / (IN if on else OUT))
	if on:
		_level = move_toward(_level, REST if quiet or _t > FULL else 1.0, delta * (1.0 - REST) / SETTLES)
	if _pad_owed and _room._swap == null:
		_pad_owed = false
		_painted.x = -1.0
	if _painted != Vector2(_k, _level) and (_k > 0.0 or _painted.x != 0.0):
		_paint(_k, _level)


## The lamps as they always burn, at once. What goes on goes on: tick puts them
## back where they were.
func lamps_off() -> void:
	if _painted.x != 0.0:
		_paint(0.0, 1.0)


func _look() -> void:
	var now := attacks()
	var done: Array = Game.flags.get("alarm_answered", [])
	# (nobody can go down there, so there is nothing to answer)
	if on and _t > FULL:
		for id: String in now:
			if id.begins_with("ground:") and not done.has(id) and not Game.ground_contest(id.trim_prefix("ground:")):
				answered(id)
				done = Game.flags.alarm_answered
	if done.any(func(id): return not now.has(id)):
		done = done.filter(func(id): return now.has(id))
		if done.is_empty():
			Game.flags.erase("alarm_answered")
		else:
			Game.flags["alarm_answered"] = done
	if _boarding:
		_boarding = false
		_known = now.keys()
	var open := now.keys().filter(func(id): return not done.has(id))
	var fresh := open.filter(func(id): return not _known.has(id))
	_known = now.keys()
	if on:
		if open.is_empty() and (now.is_empty() or _t >= LEAST or quiet):
			_end()
		elif not fresh.is_empty() and _may_fuss(now[fresh[0]]):
			_begin(now[fresh[0]], true)
	elif not open.is_empty():
		_begin(now[open[0] if fresh.is_empty() else fresh[0]], not fresh.is_empty())


func _may_fuss(what: String) -> bool:
	return what != "pirates" and Time.get_ticks_msec() / 1000.0 - _fuss_at >= AGAIN


func _begin(what: String, fresh: bool) -> void:
	var fuss := fresh and _may_fuss(what)
	quiet = not fresh or (what != "pirates" and not fuss)
	kind = what
	_t = 0.0
	if not on:
		_collect()
		if _k <= 0.0:
			_level = REST if quiet else 1.0
		if not fresh:
			_k = 1.0       # (it was on already, before you came aboard)
	on = true
	if Prologue.active() or not fresh or _room._roam.still:
		return
	if fuss:
		_fuss_at = Time.get_ticks_msec() / 1000.0
		Sfx.attack_music(true)
		crew.begin(what, true)
	elif what == "pirates":
		crew.begin(what, false)


func _end() -> void:
	on = false
	crew.end()


# ---------------------------------------------------------------- the lamps

## Every lamp aboard, with the colour it has of its own. (Rooms are built and
## repaired between two of these, so each time again. One that is still red from
## the last time keeps the colour it was known by.)
func _collect() -> void:
	var known := {}
	for e in _lights:
		if _painted.x != 0.0 and is_instance_valid(e[0]):
			known[e[0]] = e
	_lights.clear()
	var hangar: Node3D = _room._decks.hangar.root
	_pad = _room._decks.hangar.get("pad_lamp")
	var hall: Node = _room._decks.hangar.get("memorial")      # (its light stays as it is)
	var white: Node = _room._dressing.get("med")
	for top: Node in [_room.get_node("WarRoom"), _room._decks.cockpit.root, hangar]:
		for l: Light3D in top.find_children("*", "Light3D", true, false):
			if known.has(l):
				_lights.append(known[l])
				continue
			if hall != null and hall.is_ancestor_of(l):
				continue
			var own := l.light_color
			if l == _pad and _room._swap != null:
				own = _room._swap._lamp_was[1]
			if l == _room._dressing.get("window_glow") or NOT_LAMPS.any(func(c: Color): return c.is_equal_approx(own)):
				continue
			var how := [SPOT if l is SpotLight3D else LAMP, DIM] if white == null or not white.is_ancestor_of(l) else WHITE
			_lights.append([l, l.global_position, own] + how)
	var shield: MeshInstance3D = hangar.get_node_or_null("Shield")
	_shield = [shield, shield.position, HangarBay.SHIELD] if shield != null else []
	_own = []
	for n: Node in [hangar, hangar.get_node_or_null("ReactorRoom")]:
		if n != null:
			_own.append_array(n.get_meta("alarm", []))


func _paint(k: float, level: float) -> void:
	_painted = Vector2(k, level)
	LampKit.alarm(k, lerpf(0.72, 1.0, (level - REST) / (1.0 - REST)), _own)
	for e in _lights:
		if not is_instance_valid(e[0]):
			continue
		if e[0] == _pad and _room._swap != null:
			_pad_owed = true
			continue
		(e[0] as Light3D).light_color = e[2] if k <= 0.0 else _shade(e[2], LampKit.alarm_at(e[1], k), level * float(e[3]), lerpf(1.0, e[4], level))
	if not _shield.is_empty() and is_instance_valid(_shield[0]):
		var c: Color = _shield[2] if k <= 0.0 else _shade(_shield[2], LampKit.alarm_at(_shield[1], k), 0.9, 1.0)
		(_shield[0].material_override as ShaderMaterial).set_shader_parameter("tint", c)


## A lamp's colour on its way: it goes down as it lets go of its own and comes up
## again red, so the two never mix. `much` of it goes over, `strong` is what it
## has left of its strength then.
static func _shade(own: Color, x: float, much: float, strong: float) -> Color:
	var c := own.lerp(RED, much * smoothstep(0.35, 0.65, x))
	var f := lerpf(1.0, strong, x) * (1.0 - 2.2 * x * (1.0 - x))
	f = pow(f, 1.0 / 2.2)
	return Color(c.r * f, c.g * f, c.b * f)
