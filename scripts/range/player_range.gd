class_name PlayerRange
extends RefCounted
## You at the firing range. Take a blaster off the rack, step up to a lane and
## shoot at droids in training paint for as long as you like, or do a round of
## twenty for the board. RangeRoom is the room, RangeHall the droids and the
## bolts, RangeHands your hands, RangePanel what's on the screen, RangeMen the
## others there.
##
## The command room asks what you're looking at (`aim`, `tag`), calls `use` on
## E, gives it the mouse and the keys (`input`) and runs `tick`. Nothing here
## counts for a mission, and nobody reminds you of it.

enum {NONE, STEP, LANE, AWAY}

## How each of them shoots. `gap`: seconds from one shot to the next; `load`:
## shots in it; `off`: how far a shot goes astray (degrees), `opens` how much
## more with every one of them and `most` at the most; `up`: how far it throws
## your view; `power`: of a B1's life. `auto`: it goes on while you hold the button.
const GUNS := {
	"dc15s": {"title": "DC-15S", "gap": 0.15, "load": 30, "off": 0.12, "opens": 0.20, "most": 1.5, "up": 0.34, "power": 1.0, "auto": true, "sound": ["blaster_clone", 1.0], "size": 1.0},
	"e5": {"title": "E-5", "gap": 0.20, "load": 30, "off": 0.45, "opens": 0.30, "most": 2.0, "up": 0.52, "power": 1.0, "auto": true, "sound": ["blaster_light", 0.0], "size": 1.0, "red": true},
	"dc17": {"title": "DC-17", "gap": 0.13, "load": 18, "off": 0.20, "opens": 0.42, "most": 1.6, "up": 0.62, "power": 1.0, "auto": false, "sound": ["blaster_pistol", 0.0], "size": 0.85},
	"dc15a": {"title": "DC-15A", "gap": 0.40, "load": 14, "off": 0.05, "opens": 0.50, "most": 1.0, "up": 1.05, "power": 2.0, "auto": false, "sound": ["rifle_long", 0.0], "size": 1.25},
	"z6": {"title": "Z-6", "gap": 0.055, "load": 140, "off": 0.55, "opens": 0.03, "most": 1.1, "up": 0.09, "power": 0.4, "auto": true, "sound": ["z6_one", -3.0], "size": 0.85, "spin": 0.42},
}
const SOUNDS := ["blaster_clone", "blaster_light", "blaster_pistol", "rifle_long", "z6_one", "z6_spin", "z6_stop", "rifle_check", "gun_reload", "gun_vent", "rack_grab",
	"servo_turn", "droideka_roll", "droid_break_deck", "hit_metal", "hit_ground", "target_ping", "lamp_green", "goal_done", "ui_click"]
const ORDER := ["dc15s", "e5", "dc17", "dc15a", "z6"]
const EYE := 1.47               # your eyes off the deck in a lane: a shooter's knees give a little
const WIDE := 58.0              # the view there, and when you look closer
const CLOSE := 34.0
const YAW := 25.0               # how far you can turn, and look down and up
const DOWN := 24.0
const UP := 14.0
const STEP_TIME := 0.75
const AWAY_TIME := 0.55
const ROOM := Rect2(RangeRoom.X.x + 0.1, RangeRoom.Z0, RangeRoom.RACK.x - 0.16 - RangeRoom.X.x - 0.1, RangeRoom.LINE - 0.3 - RangeRoom.Z0)      # what you walk about in there
const COUNT := 0.75             # seconds from one beep to the next before a round

var room: Node3D
var hall: RangeHall
var hands: RangeHands
var panel: RangePanel
var men: RangeMen
var phase := NONE
var t := 0.0
var lane := 0
var near := 0.0                  ## how far the view is in at the lane: 0 on your feet, 1 there
var gun := ""                    ## what you've taken off the rack
var left := {}                   ## and how many shots there are in each
var close := 0.0                 ## how far you've looked closer
var _wants_close := false
var _pulls := false              # your finger's on the trigger
var _fresh := false              # and hasn't fired since it went there
var _gap := 0.0
var _spin := 0.0
var _whine: AudioStreamPlayer
var _bloom := 0.0
var _leaves := false             # you've thought better of it on your way in
var _aim := Vector2.ZERO         # which way you look: left and up of straight ahead
var _aim_was := Vector2.ZERO
var _punch := Vector2.ZERO       # what the shots did to that, and it settles again
var _punch_v := Vector2.ZERO
var _from := {}
var _count := -1.0               # seconds into the count before a round, or -1
var _beeps := 0
var _round := false
var _shots := 0
var _done_t := 0.0
var _was_there := false
var _yaw_was := Vector2.ZERO     # which way you looked a frame ago, on your feet
var _back := ""                  # the one that's on its way back to the rack
var _rng := RandomNumberGenerator.new()


func _init(r: Node3D) -> void:
	room = r
	var h: Dictionary = room._decks.get("hangar", {})
	if not h.has("range"):
		return
	hall = RangeHall.make(h)
	men = RangeMen.new(self)
	for i in 3:
		hall.lanes[i].fell.connect(_fell.bind(i))
		hall.lanes[i].over.connect(_over.bind(i))
	_racks()
	board()


## Are you in a lane, or on your way there or back?
func shoots() -> bool:
	return phase != NONE


func _story() -> Dictionary:
	if not Game.story.has("range"):
		Game.story.range = {"gun": "dc15s", "best": 0, "bests": {}, "rounds": 0, "men": {}, "seen": {}}
	return Game.story.range


# ---------------------------------------------------------------- the rack

static func open(key: String) -> bool:
	return not key in ["dc15a", "z6"] or Guns.open(key)


## What hangs on the rack: all you may shoot, but for the one you have (or
## still have in your hands).
func _racks() -> void:
	var guns: Dictionary = room._decks.hangar.range_rack.guns
	for k in guns:
		(guns[k].node as Node3D).visible = open(k) and k != gun and k != _back


func _take(key: String) -> void:
	gun = key
	if key != "":
		_story().gun = key
		if not left.has(key):
			left[key] = GUNS[key].load       # (the first time you have it: full)
	_racks()


# ---------------------------------------------------------------- the board

## Everybody's best, the best first: whoever of them you know, and you once
## you've done a round.
func board() -> void:
	if hall == null:
		return
	var rows := []
	var s: Dictionary = Game.story.get("range", {})
	var theirs: Dictionary = RangeMen.BEST.merged(s.get("men", {}), true)
	for id in theirs:
		if Cast.known(id) and not Cast.gone(id):
			rows.append([RangeMen.called(id), int(theirs[id])])
	rows.append(["You", int(s.get("best", 0))])
	rows.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[0] != "You" and b[0] == "You")
	hall.show_board(rows.slice(0, 6) if rows.slice(0, 6).any(func(r): return r[0] == "You") else rows.slice(0, 5) + [["You", int(s.get("best", 0))]])


# ---------------------------------------------------------------- what you look at

func _here() -> bool:
	return hall != null and room.walking and room._deck == "hangar" and (hall.info.range as Node3D).visible


## While the ship gets ready (RoomWarm): the droids out, your hands and every gun
## up, a shot and all it leaves behind, each drawn once. Or the first of each
## would stop the picture for a moment when it's really wanted.
func warm(on: bool) -> void:
	if hall == null:
		return
	if on:
		for s in SOUNDS:
			Sfx.stream(s)
		_have_hands()
		hands.warm(Transform3D(Basis(Vector3.UP, PI), _base() + Vector3(RangeRoom.LANES[1], EYE, RangeRoom.LINE + 1.2)))
	elif hands != null:
		hands.clear()
	hall.warm(on)


func _have_hands() -> void:
	if hands == null:
		hands = RangeHands.make(room)
		hands.loaded.connect(_loaded)


## Can anybody see in there? (Through its open door as well.)
func open_to() -> bool:
	return _was_there


func _base() -> Vector3:
	return hall.global_position


func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if phase != NONE or not _here() or was != "":
		return ""
	var from := o - _base()
	var out := ""
	var guns: Dictionary = room._decks.hangar.range_rack.guns
	for k in guns:
		if not open(k):
			continue
		var g: Dictionary = guns[k]
		var at: Vector3 = g.at
		var hit := HubWalk.ray_cylinder(from, d, at - Vector3(0, float(g.high) / 2.0 + 0.05, 0), maxf(0.16, float(g.wide) * 0.5), float(g.high) + 0.1)
		if hit >= 0.0 and hit < minf(best, 2.6):
			best = hit
			out = "range_gun:" + k
	for i in 3:
		var hit := HubWalk.ray_cylinder(from, d, Vector3(RangeRoom.LANES[i], 0.55, RangeRoom.LINE), 0.85, 1.05)
		if hit >= 0.0 and hit < minf(best, 2.8) and from.z < RangeRoom.LINE - 0.4:
			best = hit
			out = "range_lane:%d" % i
	return out


func tag(what: String) -> Dictionary:
	if what.begins_with("range_gun:"):
		var k := what.trim_prefix("range_gun:")
		var g: Dictionary = room._decks.hangar.range_rack.guns[k]
		var best := int((_story().bests as Dictionary).get(k, 0))
		return {"id": what, "at": _base() + (g.at as Vector3) + Vector3(0, float(g.high) / 2.0 + 0.06, 0), "lift": 22.0, "title": GUNS[k].title,
			"sub": "Best: %d of 20" % best if best > 0 else "Shots: %d" % GUNS[k].load, "keys": [["E", "Put it back" if k == gun else "Take it"]]}
	var i := int(what.trim_prefix("range_lane:"))
	var who := men.at(i)
	var out := {"id": what, "at": _base() + Vector3(RangeRoom.LANES[i], 1.42, RangeRoom.LINE), "lift": 34.0, "title": "Lane %d" % (i + 1), "sub": "Blaster: %s" % GUNS[_yours()].title, "keys": [["E", "Step up"]]}
	if who != "":
		out.sub = "Taken: %s" % RangeMen.called(who)
		out.keys = []
	return out


## The one in your hands, or that you had last.
func _yours() -> String:
	if gun != "":
		return gun
	var k := String(_story().gun)
	return k if GUNS.has(k) and open(k) else "dc15s"


func use(what: String) -> void:
	if phase != NONE or not _here():
		return
	if what.begins_with("range_gun:"):
		var k := what.trim_prefix("range_gun:")
		_off_rack(k)
		Sfx.play("rack_grab", -2.0, 0.05)
		return
	var i := int(what.trim_prefix("range_lane:"))
	if men.at(i) != "":
		Sfx.play("ui_refused")
		return
	_step_up(i)


# ---------------------------------------------------------------- in your hands on your feet

## You take that one off the rack, or hang it back if it's the one you have.
func _off_rack(k: String) -> void:
	_have_hands()
	if k == gun:
		_puts_down()
	elif hands.shown and hands.visible:
		_back = hands.key
		_take(k)
		hands.swap(k)
	else:
		_back = ""
		_take(k)
		_yaw_was = Vector2(room._walk.yaw, room._walk.pitch)
		hands.turn = Vector2.ZERO
		var at: Vector3 = _eye().affine_inverse() * (_base() + (room._decks.hangar.range_rack.guns[k].at as Vector3))
		hands.show_gun(k, at.limit_length(0.62) + Vector3(0.06, -0.12, 0.0))
		hands.carry = 1.0


## Down with it: it hangs on the rack again as soon as it's out of your hands.
func _puts_down() -> void:
	if hands != null and hands.visible:
		_back = hands.key
		hands.put_away()
	_take("")


## On your feet in there with a blaster: it goes where you go, held low, out of
## the way while you talk to somebody, and down when you go out of the door.
func _carries(delta: float) -> void:
	if _back != "" and (hands == null or not hands.visible or hands.shown and hands.key != _back):
		_back = ""
		_racks()
	if hands == null or not hands.visible:
		return
	var w: HubWalk = room._walk
	var look := Vector2(w.yaw, w.pitch)
	if phase == NONE:
		var at := w.pos - _base()
		if (gun != "" or hands.shown) and at.z < RangeRoom.Z0 - 0.02:
			_puts_down()
			Sfx.play("rack_grab", -9.0, 0.05)
		hands.near = 0.0
		hands.carry = 1.0
		hands.turn = hands.turn.lerp(Vector2(wrapf(look.x - _yaw_was.x, -PI, PI), look.y - _yaw_was.y) / maxf(delta, 0.0001), 1.0 - exp(-14.0 * delta))
		hands.tuck = lerpf(hands.tuck, 1.0 - smoothstep(0.55, 0.95, _free_ahead(Vector2(at.x, at.z), w.forward(), w.pitch)), 1.0 - exp(-9.0 * delta))
		hands.away = room._ui_busy() or room._facing != ""
	else:
		hands.away = false
	hands.step = Vector2(w._bob, w._stride)
	_yaw_was = look


## How far it is from there to a wall, the rack or the counters. You hold it
## above a counter unless you look down at that, and the door is open by the
## time you're near it.
func _free_ahead(at: Vector2, way: Vector3, pitch: float) -> float:
	var out := 9.0
	var line := ROOM.end.y + 0.9 * (1.0 - smoothstep(0.35, 0.70, -pitch))
	for e in [[at.x, way.x, ROOM.position.x, ROOM.end.x], [at.y, way.z, ROOM.position.y, line]]:
		if absf(float(e[1])) > 0.01:
			out = minf(out, maxf(0.0, ((float(e[3]) if float(e[1]) > 0.0 else float(e[2])) - float(e[0])) / float(e[1])))
	if way.z < -0.01:
		var side := ROOM.position.x if way.x < 0.0 else ROOM.end.x
		var through := at.x + way.x * (ROOM.position.y - at.y) / way.z
		if absf(through - RangeRoom.DOOR_X) < RangeRoom.DOOR_W / 2.0 - 0.15:
			out = (side - at.x) / way.x if absf(way.x) > 0.01 else 9.0
	return out


## Have you got a blaster before your eyes while you walk? (The rest of you is
## out of sight then: HubBody.)
func carries() -> bool:
	return phase == NONE and hands != null and hands.visible and hands._up > 0.0


# ---------------------------------------------------------------- into a lane and out of it

func _step_up(i: int) -> void:
	lane = i
	_leaves = false
	if gun == "":
		_take(_yours())
		Sfx.play("rack_grab", -4.0, 0.05)
	if not left.has(gun):
		left[gun] = GUNS[gun].load
	var w: HubWalk = room._walk
	_from = {"pos": w.pos, "yaw": w.yaw, "pitch": w.pitch}
	w.vel = Vector3.ZERO
	phase = STEP
	men.makes_room(i)
	t = 0.0
	near = 0.0
	close = 0.0
	_wants_close = false
	_pulls = false
	_aim = Vector2(0.0, deg_to_rad(-3.0))
	_aim_was = _aim
	_punch = Vector2.ZERO
	_punch_v = Vector2.ZERO
	_bloom = 0.0
	_count = -1.0
	_round = false
	var l := hall.lanes[i]
	l.reset()
	l.name_ = "You"
	l.shooter = _spot(i) - _base() + Vector3(0, EYE - 0.1, 0)
	hall.shown[i] = {"you": true, "word": "Free"}
	room._hud.at_table(true)
	if panel == null or not is_instance_valid(panel):
		panel = RangePanel.new()
		room._hud.add_child(panel)
	panel.visible = true
	panel.tally("")
	_keys()
	_have_hands()
	hands.near = 0.0


func _loaded() -> void:
	left[gun] = GUNS[gun].load
	_keys()


func _spot(i: int) -> Vector3:
	return _base() + Vector3(RangeRoom.LANES[i] - 0.06, 0.0, RangeRoom.STAND)


func _step_back() -> void:
	if phase == STEP:
		_leaves = true       # (as soon as you stand there)
	if phase != LANE:
		return
	phase = AWAY
	t = 0.0
	_pulls = false
	_wants_close = false
	_whine_off()
	hands.let_be()
	_lane_shut()
	var w: HubWalk = room._walk
	_from = {"pos": w.pos, "yaw": w.yaw, "pitch": w.pitch, "close": close}
	_racks()


## Nobody shoots there any more.
func _lane_shut() -> void:
	var l := hall.lanes[lane]
	l.stop()
	l.name_ = ""
	l.hits = 0
	l.gone = 0
	hall.shown.erase(lane)
	_round = false
	_count = -1.0


## At once, whatever you were doing: you're somewhere else, or another
## campaign is loaded.
func clear() -> void:
	if hall == null:
		return
	if phase != NONE:
		_lane_shut()
		phase = NONE
		room._walk.tall = HubWalk.EYE
		room._hud.at_table(false)
		_whine_off()
		if panel != null and is_instance_valid(panel):
			panel.visible = false
	if hands != null:
		hands.clear()
	near = 0.0
	close = 0.0
	gun = ""
	_back = ""
	_was_there = false
	hall.clear()
	_racks()
	board()


## How wide the view is (the command room asks).
func wide(walk: float) -> float:
	return lerpf(walk, lerpf(WIDE, CLOSE, TrooperRig.ease(close)), near)


# ---------------------------------------------------------------- the mouse and the keys

func input(event: InputEvent) -> bool:
	if phase == NONE:
		return false
	if event is InputEventMouseMotion:
		if phase == LANE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look(event.relative)
		return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			trigger(event.pressed)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_wants_close = event.pressed and phase == LANE
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_next(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return true
		match event.keycode:
			KEY_E, KEY_ESCAPE:
				_step_back()
			KEY_R:
				_reload()
			KEY_Q:
				_next(1)
			KEY_SPACE:
				_start()
			KEY_TAB:
				return false
		return true
	return false


func look(rel: Vector2) -> void:
	var k := HubWalk.SENS * wide(72.0) / 72.0
	_aim.x = clampf(_aim.x - rel.x * k, -deg_to_rad(YAW), deg_to_rad(YAW))
	_aim.y = clampf(_aim.y - rel.y * k, -deg_to_rad(DOWN), deg_to_rad(UP))


func trigger(down: bool) -> void:
	_pulls = down and phase == LANE
	_fresh = _pulls


func _next(by: int) -> void:
	if phase != LANE or hands.busy() or _round or _count >= 0.0:
		return
	var have := ORDER.filter(func(k): return open(k))
	var k: String = have[posmod(have.find(gun) + by, have.size())]
	_whine_off()
	_take(k)
	hands.swap(k)
	_keys()


func _reload() -> void:
	if phase == LANE and not hands.busy() and int(left.get(gun, 0)) < int(GUNS[gun].load):
		_whine_off()
		hands.reload()


func _start() -> void:
	if phase != LANE or _round or _count >= 0.0:
		return
	var l := hall.lanes[lane]
	l.stop()
	_count = 0.0
	_beeps = 0
	panel.drop_sheet()
	hall.shown[lane] = {"you": true, "word": "Ready"}
	if int(left.get(gun, 0)) < int(GUNS[gun].load):
		_reload()
	_keys()


func _keys() -> void:
	if panel == null or not is_instance_valid(panel) or not GUNS.has(gun):
		return
	var out := []
	if _round or _count >= 0.0:
		out = [["R", "Cool it down" if gun == "z6" else "Reload"], ["E", "Stop"]]
	else:
		out = [["Space", "Round of 20"], ["R", "Cool it down" if gun == "z6" else "Reload"], ["Q", "Next blaster"], ["E", "Step back"]]
	panel.keys(out)


# ---------------------------------------------------------------- shooting

func _shoot() -> void:
	var g: Dictionary = GUNS[gun]
	left[gun] = int(left[gun]) - 1
	_gap += float(g.gap)
	_fresh = false
	_shots += 1
	var eye := _eye()
	var astray := deg_to_rad(_off())
	var turn := Basis(eye.basis.z, _rng.randf() * TAU)
	var way := (-eye.basis.z).rotated((turn * eye.basis.x).normalized(), astray * sqrt(_rng.randf()))
	var from := hall.to_local(eye.origin)
	var to := hall.ahead(from, way, lane)
	var muzzle := hall.to_local(hands.muzzle())
	if to.z < muzzle.z + 0.3:
		to = from + way * 30.0
	var col := RangeHall.RED if g.get("red", false) else RangeHall.BLUE
	hall.fire(muzzle, to, lane, "you", g.power, col, g.size)
	hands.fire(col, g.size)
	var calm := 1.0 - 0.35 * close
	_bloom = minf(float(g.most), _bloom + float(g.opens))
	_punch_v += Vector2(_rng.randf_range(-0.35, 0.35), 1.0) * deg_to_rad(float(g.up)) * 26.0 * calm
	Sfx.play(g.sound[0], g.sound[1], 0.04)


## How far off a shot goes right now (degrees).
func _off() -> float:
	var g: Dictionary = GUNS[gun]
	return (float(g.off) + _bloom) * lerpf(1.0, 0.55, close)


func _eye() -> Transform3D:
	return room.eyes()


func _whine_off() -> void:
	if _whine != null and is_instance_valid(_whine):
		_whine.queue_free()
		Sfx.play("z6_stop", -8.0)
	_whine = null
	_spin = 0.0


func _fell(by: String, i: int) -> void:
	if by != "you" or phase == NONE or panel == null:
		return
	panel.hits(true)
	Sfx.play("ui_click", -13.0, 0.03)
	if _round and i == lane:
		_tell()


func _tell() -> void:
	var l := hall.lanes[lane]
	panel.tally("Droids: %d of %d    Hits: %d" % [mini(l.gone + 1, RangeLane.ROUND), RangeLane.ROUND, l.hits] if _round else "")


func _over(i: int) -> void:
	if i != lane or not _round:
		return
	_done_t = 0.9


## The round is done, and the last of them has stopped rolling.
func _ends() -> void:
	_round = false
	var s := _story()
	var n := hall.lanes[lane].hits
	var was := int(s.best)
	s.rounds = int(s.rounds) + 1
	s.best = maxi(was, n)
	(s.bests as Dictionary)[gun] = maxi(int((s.bests as Dictionary).get(gun, 0)), n)
	board()
	var rows: Array = (hall.info.range_board as RangeScreen).page.data.get("rows", [])
	var place := 1
	for r in rows:
		if r[0] == "You":
			break
		place += 1
	panel.tally("")
	panel.sheet("%d of 20" % n, [["Your best", str(s.best), n > was], ["Shots", str(_shots)], ["On the board", "%d of %d" % [place, rows.size()]]])
	Sfx.play("goal_done" if n > was else "lamp_green", -5.0)
	hall.shown[lane] = {"you": true, "of": RangeLane.ROUND, "hits": n, "gone": RangeLane.ROUND}
	men.on_yours(n, was)
	Game.queue_save()
	_keys()


# ---------------------------------------------------------------- a frame of it

## True while you're in a lane: the walking is up to this.
func tick(delta: float) -> bool:
	if hall == null:
		return false
	var there := _here()
	if there and not _was_there:
		_racks()
		board()
		men.hears()
	elif not there and _was_there:
		clear()
	_was_there = there
	if not there:
		return false
	var busy: bool = room._ui_busy()
	hall.still = busy
	if not busy:
		hall.tick(delta)
		men.tick(delta)
	_carries(delta)
	if phase == NONE:
		return false
	if not room.walking or room._lifting or phase == LANE and (room._walk.pos as Vector3).distance_to(_spot(lane)) > 0.8:
		clear()
		return false
	var w: HubWalk = room._walk
	w._stride *= exp(-8.0 * delta)
	panel.visible = not busy and phase != AWAY
	if busy:
		_pulls = false
		_wants_close = false
		return true
	t += delta
	match phase:
		STEP:
			near = TrooperRig.ease(t / STEP_TIME)
			w.pos = (_from.pos as Vector3).lerp(_spot(lane), near)
			w.tall = lerpf(HubWalk.EYE, EYE, near)
			w.yaw = lerp_angle(_from.yaw, PI + _aim.x, near)
			w.pitch = lerpf(_from.pitch, _aim.y, near)
			hands.carry = 1.0 - near
			if t > STEP_TIME * 0.45 and not hands.shown:
				hands.show_gun(gun)
			if t >= STEP_TIME:
				phase = LANE
				near = 1.0
				hall.lanes[lane].free = true
				if _leaves:
					_step_back()
		LANE:
			_lane(delta)
		AWAY:
			var k := TrooperRig.ease(t / AWAY_TIME)
			near = 1.0 - k
			close = move_toward(close, 0.0, delta * 5.0)
			hands.near = TrooperRig.ease(close)
			hands.carry = k
			w.pos = (_from.pos as Vector3).lerp(_spot(lane) + Vector3(0, 0, -0.45), k)
			w.tall = lerpf(EYE, HubWalk.EYE, k)
			if t >= AWAY_TIME:
				phase = NONE
				near = 0.0
				close = 0.0
				w.tall = HubWalk.EYE
				room._hud.at_table(false)
				panel.visible = false
				return false
	return true


func _lane(delta: float) -> void:
	var w: HubWalk = room._walk
	var g: Dictionary = GUNS[gun]
	close = move_toward(close, 1.0 if _wants_close and not hands.busy() else 0.0, delta / 0.20)
	# What the shots do to your view: up, and most of the way back by itself.
	var lefts := delta
	while lefts > 0.00001:
		var dt := minf(lefts, 1.0 / 120.0)
		lefts -= dt
		_punch_v += (-_punch * 210.0 - _punch_v * 24.0) * dt
		_punch += _punch_v * dt
	w.yaw = PI + _aim.x + _punch.x
	w.pitch = _aim.y + _punch.y
	w.pos = _spot(lane)
	w.tall = EYE
	var rate := (_aim - _aim_was) / maxf(delta, 0.0001)
	_aim_was = _aim
	hands.turn = hands.turn.lerp(rate, 1.0 - exp(-22.0 * delta))
	hands.near = TrooperRig.ease(close)
	_counts(delta)
	# The trigger.
	_bloom = maxf(0.0, _bloom - delta * maxf(1.6, _bloom * 3.4))
	_gap = maxf(_gap - delta, -0.02 if _pulls else 0.0)
	var spin := float(g.get("spin", 0.0))
	if spin > 0.0:
		var goes: bool = _pulls and hands.ready_to_fire() and int(left[gun]) > 0
		_spin = move_toward(_spin, 1.0 if goes else 0.0, delta / spin)
		if goes and _whine == null:
			_whine = Sfx.play("z6_spin", -7.0)
		elif not goes and _whine != null:
			_whine_off()
	if _pulls and hands.ready_to_fire():
		if int(left[gun]) <= 0:
			if _fresh or g.auto:
				_fresh = false
				_reload()
		elif (g.auto or _fresh) and (spin == 0.0 or _spin >= 1.0):
			var shots := 0
			while _gap <= 0.0 and int(left[gun]) > 0 and shots < 4:
				_shoot()
				shots += 1
				if not g.auto:
					break
	hands.tick(delta)
	var n := int(left.get(gun, 0))
	if gun == "z6":
		panel.gun(g.title, "Cooling" if hands.busy() else "Heat: %d%%" % int(100.0 * (1.0 - n / float(g.load))), n < int(g.load) / 5)
	else:
		panel.gun(g.title, "Loading" if hands.busy() else "Shots: %d / %d" % [n, g.load], n <= int(g.load) / 5)
	panel.spread = deg_to_rad(_off())
	panel.close = close
	panel.fov = wide(WIDE)
	panel.tick(delta, hands.ready_to_fire())
	if _done_t > 0.0:
		_done_t -= delta
		if _done_t <= 0.0:
			_ends()


func _counts(delta: float) -> void:
	if _count < 0.0:
		return
	_count += delta
	var n := int(_count / COUNT)
	if n >= _beeps and _beeps < 3 and _count > 0.25:
		panel.count(str(3 - _beeps))
		Sfx.play("target_ping", -6.0, 0.0, 0.8)
		_beeps += 1
	elif _count >= COUNT * 3.0 + 0.1:
		_count = -1.0
		_round = true
		_shots = 0
		hall.shown[lane] = {"you": true}
		hall.lanes[lane].begin("You")
		Sfx.play("lamp_green", -4.0)
		_tell()
		_keys()


## After the camera is where it goes this frame (the command room, _apply_view).
func follow(eye: Transform3D) -> void:
	if hands != null and hands.visible:
		if phase != LANE:
			hands.tick(room.get_process_delta_time())
		hands.global_transform = eye
