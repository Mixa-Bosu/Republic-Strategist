class_name PlayerCopilot
extends RefCounted
## The seat beside Hunker. You come round to it, its chair turns to meet you, and
## once you're down it takes you round to the glass. It's yours for as long as
## you like: he says a word now and then (CopilotLines), and mostly doesn't.
##
## The command room asks what you're looking at (`aim`), shows its `tag` and
## calls `use`; `tick` runs the rest. No body of your own. The chair follows when
## you look far round, so its headrest stays behind your head.

enum {NONE, COME, SIT, SAT, UP}

const SEAT := ShipDecks.COPILOT
const EYES := 1.19                # your eyes, sitting
const HEAD := 0.06                # and how far they are ahead of the chair's middle
const PACE := 1.9                 # m/s, the steps to it
const SETS_OFF := 0.4             # seconds you take to get up to that, and to stop
const STOPS := 0.5
const SLIDES := 1.1               # seconds your yoke takes to come out to you
const SIT_TIME := 0.95
const UP_TIME := 1.35
const CHAIR := 3.3                # how quickly the chair turns (a spring's pull)
const LOOSE := 0.95               # radians you can look to a side before the chair comes along
const ROUND := PI / 2.0           # and as far as it goes (its back clears the yoke)
const NECK := 1.3                 # radians you look round off your chest at most
const ALONG := -0.02              # and how far up you look as you're brought round to the glass
const STAYS := 25.0               # seconds something he brought up is still open
## Seconds till he says something, and between two things he says.
const FIRST := Vector2(16.0, 30.0)
const BETWEEN := Vector2(60.0, 140.0)
const CHATS := Vector2(100.0, 200.0)     # and quiet seconds after the men have talked behind you
const EDGE := 2.4                 # metres off at most, what he says at the edge of your view

static var taken := false         # you're sitting in it (SoFar "copilot")

var room: Node3D
var pilot: CrewPilot
var phase := NONE
var t := 0.0
var chair: Node3D
var yoke: Node3D
var _root: Node3D
var _side := 1.0                  # 1: the chair's turned in to the middle, -1: out to the hull
var _way: PackedVector3Array = [] # the curve you walk, and its length
var _long := 0.0
var _out_by := 0.0                # your yoke: 0 in the dash, 1 before you
var _turn := Swing.new()          # the chair, 0 = to the glass, 1.57 = to your left
var _yaw := Swing.new()           # what is turned in your view, over the mouse
var _pitch := Swing.new()
var _carried := 0.0               # the chair a frame ago, while it takes you round
var _at := Vector3.ZERO           # where you were put last
var _free := false                # you've let go of the keys you came with
var _wait := 0.0
var _brings := randf() < 0.5      # he brings something up next, or it's only a remark
var _open := {}                   # what he has just brought up, and for how long
var _left := 0.0
var _talked := false
var _chatted := false


## A spring that never swings past. `to` is where it's pulled; it sets off softly.
class Swing:
	var at := 0.0
	var v := 0.0
	var pull := 0.0

	func put(x: float) -> void:
		at = x
		pull = x
		v = 0.0

	## Returns how far it came in this frame.
	func go(to: float, q: float, delta: float) -> float:
		var was := at
		pull = lerpf(pull, to, 1.0 - exp(-q * 2.0 * delta))
		var short := at - pull
		var goes := (v + short * q) * delta
		var left := exp(-q * delta)
		at = pull + (short + goes) * left
		v = (v - goes * q) * left
		return at - was


func _init(r: Node3D) -> void:
	room = r
	taken = false
	var deck: Dictionary = r._decks.cockpit
	_root = deck.root
	chair = deck.copilot_seat
	yoke = deck.yokes[1]
	CockpitFit.push(yoke, 0.0)
	pilot = CrewPilot.new(r)
	_cup()


## Sitting there, or on your way down or up.
func sits() -> bool:
	return phase != NONE


func moving() -> bool:
	return phase in [COME, SIT, UP]


## No body of yours to look down at: you're in the chair, or about to be.
func unseen() -> bool:
	return phase in [SIT, SAT, UP] or (phase == COME and t > 0.5)


# ---------------------------------------------------------------- what you're looking at

func aim(o: Vector3, d: Vector3, best: float, was: String) -> String:
	if room._deck != "cockpit":
		return ""
	var at := INF
	if phase == NONE:
		at = HubWalk.ray_cylinder(o, d, _root.global_transform * SEAT, 0.42, 1.25)
	elif phase == SAT and was == "":
		at = HubWalk.ray_cylinder(o, d, _root.global_transform * (yoke.position - Vector3(0, 0.1, 0)), 0.2, 0.28)
	return "copilot" if at >= 0.0 and at < best else ""


func tag() -> Dictionary:
	if phase == SAT:
		return {"id": "copilot", "at": _root.global_transform * (yoke.position + Vector3(0, 0.1, 0)), "lift": 30.0, "title": "", "sub": "", "keys": [["E", "Get up"]]}
	return {"id": "copilot", "at": _root.global_transform * (SEAT + Vector3(0, 1.3, 0)), "lift": 34.0, "title": "Co-pilot's seat", "sub": "", "keys": [["E", "Sit down"]]}


# ---------------------------------------------------------------- what you do

## E, on the seat or (sitting) on the yoke.
func use() -> void:
	if phase == NONE:
		_sit_down()
	elif phase == SAT:
		_get_up()


## E at nothing gets you up again.
func input(event: InputEvent) -> bool:
	if phase != SAT or t < 0.4 or not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_E or room._look_at != "":
		return false
	_get_up()
	return true


func _go(p: int) -> void:
	phase = p
	t = 0.0


func _sit_down() -> void:
	var w: HubWalk = room._walk
	var from := _flat(w.pos)
	_side = -1.0 if from.x > SEAT.x + 0.3 and from.z < 0.2 else 1.0
	var stand := SEAT + (Vector3(-0.51, 0, 0.14) if _side > 0.0 else Vector3(0.53, 0, 0.08))
	_curve(from, Vector3(0.24 if _side > 0.0 else 1.42, 0, minf(-0.78 if _side > 0.0 else -0.9, from.z - 0.1)), stand)
	w.vel = Vector3.ZERO
	w.yaw = wrapf(w.yaw, -PI, PI)
	_yaw.put(w.yaw)
	_pitch.put(w.pitch)
	_at = w.pos
	_go(COME)
	Sfx.play("armour_move", 0.0, 0.06)


func _get_up() -> void:
	var w: HubWalk = room._walk
	room._walk_obstacles()
	var look := wrapf(w.yaw, -PI, PI)
	_side = -1.0 if look < -0.9 else 1.0
	var to := _out(_side)
	if to == Vector3.INF:
		_side = -_side
		to = _out(_side)
		if to == Vector3.INF:
			to = _flat(room._decks.cockpit.lift.step)      # (somebody on both sides of you)
	_curve(_flat(w.pos), SEAT + Vector3(-0.62 if _side > 0.0 else 0.6, 0, 0.1), to)
	w.yaw = look
	_yaw.put(look)
	_pitch.put(w.pitch)
	_open = {}
	_go(UP)
	_seated(false)
	Sfx.play("armour_move", 0.0, 0.06)
	if randf() < 0.4 and _may_talk():
		room._chat.remark("hunker", CopilotLines.bye(_talked))


## Where you stand up to on that side, INF if somebody's in the way.
func _out(side: float) -> Vector3:
	var want := Vector2(0.1, -0.68) if side > 0.0 else Vector2(1.52, -0.95)
	var p: Vector2 = (room._walk as HubWalk).resolve(want)
	return Vector3(p.x, 0, p.y) if p.distance_to(want) < 0.3 else Vector3.INF


## You're in it, or out of it: Hunker, the screen and the men's chats go by that.
func _seated(yes: bool) -> void:
	taken = yes
	pilot.beside = yes
	room._hud.at_table(yes)
	if yes and room._chat.chat.get("id", "") == "wicks_seat":
		room._chat.quiet()      # (they were talking about the empty seat)


## Out of it at once: you've been put somewhere else, or another campaign is
## loaded.
func clear() -> void:
	if phase != NONE:
		var w: HubWalk = room._walk
		if room._deck == "cockpit" and not _strayed():
			w.pos = _root.global_transform * Vector3(0.1, 0, -0.68)
		w.tall = HubWalk.EYE
		w.vel = Vector3.ZERO
		_go(NONE)
		_seated(false)
		for b in _boxes():
			b.pinned = false
			b.spot = Vector3.INF
	_open = {}
	_turn.put(0.0)
	_out_by = 0.0
	CockpitFit.push(yoke, 0.0)
	chair.rotation.y = PI
	pilot.put_back()


func _strayed() -> bool:
	return (room._walk.pos as Vector3).distance_to(_at) > 0.5


# ---------------------------------------------------------------- a frame of it

## `input`: the way you want to walk. True while you don't.
func tick(delta: float, input: Vector2) -> bool:
	if phase == NONE:
		_rest(delta)
		return false
	var w: HubWalk = room._walk
	if room._lifting and room._deck == "cockpit" and not _strayed():
		return true      # (the Tab menu is taking you off somewhere: it's still going dark)
	if not room.walking or room._deck != "cockpit" or _strayed():
		clear()
		return false
	delta = minf(delta, 0.05)
	t += delta
	w.vel = Vector3.ZERO
	match phase:
		COME:
			_coming(w, delta)
		SIT:
			_sitting(w, delta)
		SAT:
			_sat(w, delta, input)
		UP:
			_rising(w, delta)
	_at = w.pos
	chair.rotation.y = PI + _turn.at
	_slides(1.0 if phase == SAT and (_carried == INF or absf(_turn.at) < 0.8) else 0.0, delta)
	pilot.talks = room._chat._yours
	pilot.tick(delta)
	for b in _boxes():
		if phase != NONE or b.pinned:
			_hang(b)
	return phase != NONE


## You're on your feet: the chair goes back to face the glass, and Hunker to the
## cabin.
func _rest(delta: float) -> void:
	_slides(0.0, delta)
	# (what he was saying as you got up still hangs there)
	for b in _boxes():
		if b.pinned:
			_hang(b)
	if absf(_turn.at) > 0.0005 or pilot._away:
		if room._deck != "cockpit" and not room._lifting:
			_turn.put(0.0)
			pilot.put_back()
		else:
			_turn.go(0.0, 2.6, minf(delta, 0.05))
			pilot.tick(delta)
		chair.rotation.y = PI + _turn.at


## The yoke comes out of the dash to you, and goes back in.
func _slides(to: float, delta: float) -> void:
	if _out_by == to:
		return
	if (to == 1.0 and _out_by == 0.0) or (to == 0.0 and _out_by == 1.0):
		Sfx.play("servo_turn", -17.0, 0.04, 0.7)
	_out_by = move_toward(_out_by, to, delta / SLIDES)
	CockpitFit.push(yoke, TrooperRig.ease(_out_by))


func _coming(w: HubWalk, delta: float) -> void:
	# (up to your pace and down from it, and a few steps don't get there)
	var v := minf(PACE, _long / 0.6)
	var takes := _long / v + (SETS_OFF + STOPS) / 2.0
	var k := clampf(t / takes, 0.0, 1.0)
	var on := v * (_ramp(t, SETS_OFF) + STOPS / 2.0 - _ramp(takes - t, STOPS) + clampf(t, SETS_OFF, takes - STOPS) - SETS_OFF)
	_turn.go(_side * ROUND, 4.2, delta)
	w.yaw += _yaw.go(_side * ROUND if k > 0.5 else 0.0, 3.6, delta)
	w.pitch += _pitch.go(-0.3, 3.0, delta)
	_walks(w, _along(on / _long), delta)
	if k >= 1.0 and absf(_turn.at - _side * ROUND) < 0.25:
		_go(SIT)
		Sfx.play("armour_move", 0.0, 0.06)


## Seconds' worth of a full pace in the first `x` of `r` seconds of getting up to
## it (and that much less in the last of stopping).
static func _ramp(x: float, r: float) -> float:
	var k := clampf(x / r, 0.0, 1.0)
	return r * (k * k * k - k * k * k * k / 2.0)


## Down with your back to it, and then it takes you round.
func _sitting(w: HubWalk, delta: float) -> void:
	var u := clampf(t / SIT_TIME, 0.0, 1.0)
	var was := _turn.at
	var turns := u > 0.72
	_turn.go(0.0 if turns else _side * ROUND, CHAIR if turns else 4.2, delta)
	w.yaw += _yaw.go(_side * ROUND, 4.6, delta) + (_turn.at - was if turns else 0.0)
	w.pitch += _pitch.go(ALONG if turns else -0.22, 2.4 if turns else 3.4, delta)
	var k := TrooperRig.ease(u)
	var here := (_way[_way.size() - 1] as Vector3).lerp(_head(), k)
	_put(w, here, lerpf(HubWalk.EYE, EYES, TrooperRig.ease((u - 0.06) / 0.94)) + _gives(t - SIT_TIME * 0.85))
	w._stride *= exp(-8.0 * delta)
	if u >= 1.0:
		_go(SAT)
		_carried = _turn.at
		_free = false
		_talked = false
		_chatted = false
		_seated(true)
		_arrived()


## The cushion gives a little as you come down on it.
static func _gives(after: float) -> float:
	return 0.0 if after <= 0.0 else -0.032 * exp(-6.0 * after) * sin(11.0 * after)


func _sat(w: HubWalk, delta: float, input: Vector2) -> void:
	# Your look is your own as soon as the chair has brought you round.
	var carries := _carried != INF
	var look := wrapf(w.yaw + room._talk_view.off.x, -PI, PI)
	var want := clampf(signf(look) * maxf(0.0, absf(look) - LOOSE) * 1.15, -ROUND, ROUND)
	if carries:
		want = 0.0
	_turn.go(want, CHAIR, delta)
	if carries:
		w.yaw += _turn.at - _carried + _yaw.go(_side * ROUND, 4.6, delta)
		w.pitch += _pitch.go(ALONG, 2.4, delta)
		_carried = _turn.at
		if absf(_turn.at) < 0.004 and absf(_yaw.at - _side * ROUND) < 0.004:
			_carried = INF
			w.yaw = wrapf(w.yaw, -PI, PI)
	else:
		# (you don't look through the back of your own head)
		w.yaw = clampf(wrapf(w.yaw, -PI, PI), -ROUND - NECK, ROUND + NECK)
	_put(w, _head(), EYES + _gives(t + SIT_TIME * 0.15))
	w._stride *= exp(-8.0 * delta)
	if input.length() < 0.1:
		_free = _free or not room._ui_busy()
	elif _free and t > 0.4:
		_get_up()
		return
	if room._ui_busy():
		_free = false
	else:
		_company(delta)


func _rising(w: HubWalk, delta: float) -> void:
	var u := clampf((t - 0.3) / UP_TIME, 0.0, 1.0)
	_turn.go(_side * ROUND if u < 0.62 else 0.0, 4.4 if u < 0.62 else 2.6, delta)
	w.yaw += _yaw.go(_side * ROUND * 1.12, 3.4, delta)
	w.pitch += _pitch.go(-0.12, 2.6, delta)
	var k := TrooperRig.ease(u)
	var up := TrooperRig.ease(u / 0.72)
	var was := w.pos
	_put(w, _along(k) if u > 0.0 else _head(), lerpf(EYES, HubWalk.EYE, up))
	_steps(w, _flat(w.pos - was).length() * up, delta)
	if u >= 1.0:
		w.tall = HubWalk.EYE
		w.yaw = wrapf(w.yaw, -PI, PI)
		_go(NONE)


## Your eyes over the chair, as it's turned.
func _head() -> Vector3:
	return SEAT + Vector3(-sin(_turn.at), 0, -cos(_turn.at)) * HEAD


func _put(w: HubWalk, at: Vector3, tall: float) -> void:
	w.pos = _root.global_transform * _flat(at)
	w.tall = tall


func _walks(w: HubWalk, to: Vector3, delta: float) -> void:
	var was := w.pos
	_put(w, to, HubWalk.EYE)
	_steps(w, _flat(w.pos - was).length(), delta)


## Your steps, as HubWalk has them.
func _steps(w: HubWalk, moved: float, delta: float) -> void:
	var was := floori(w._bob / PI)
	w._bob += moved / HubWalk.STEP_EVERY * PI
	w._stride = lerpf(w._stride, clampf(moved / maxf(delta, 0.0001) / HubWalk.SPEED, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	if floori(w._bob / PI) != was and moved / maxf(delta, 0.0001) > 0.4:
		Sfx.play("step_deck", 0.0, 0.05)


func _curve(a: Vector3, b: Vector3, c: Vector3) -> void:
	_way.clear()
	_long = 0.0
	for i in 25:
		var k := i / 24.0
		_way.append(a.lerp(b, k).lerp(b.lerp(c, k), k))
		if i > 0:
			_long += _way[i].distance_to(_way[i - 1])
	_long = maxf(_long, 0.05)


## So far along the curve, 0 to 1, by its length.
func _along(k: float) -> Vector3:
	var left := clampf(k, 0.0, 1.0) * _long
	for i in range(1, _way.size()):
		var part := _way[i].distance_to(_way[i - 1])
		if left <= part or i == _way.size() - 1:
			return _way[i - 1].lerp(_way[i], clampf(left / maxf(part, 0.0001), 0.0, 1.0))
		left -= part
	return _way[-1]


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


# ---------------------------------------------------------------- his company

func _state() -> Dictionary:
	return Game.story.get_or_add("copilot", {})


## Is he there, and in a mood to say something?
func _may_talk() -> bool:
	return pilot.rig() != null and Cast.known("hunker") and not Game.cast_wounded("hunker") and Game.mourning() == ""


## What he says as you sit down, if anything.
func _arrived() -> void:
	var s := _state()
	var first := not s.has("sat")
	s.sat = int(s.get("sat", 0)) + 1
	_wait = randf_range(FIRST.x, FIRST.y)
	_left = 0.0
	if pilot.rig() == null or not Cast.known("hunker"):
		return
	var line := ""
	if Game.mourning() != "":
		line = CopilotLines.SAD if int(s.get("sad", -1)) != Game.turn else ""
		s.sad = Game.turn
	elif first:
		line = CopilotLines.first()
	elif randf() < 0.5:
		line = CopilotLines.hello()
	if line != "":
		_say(line)


## Now and then a word, and long quiet stretches between them.
func _company(delta: float) -> void:
	var chat: CrewTalk = room._chat
	_left -= delta
	if _left <= 0.0:
		_open = {}
	# (nor do the men come up one after the other to talk behind you)
	if not chat.chat.is_empty():
		_chatted = true
		_wait = maxf(_wait, 30.0)
		return
	if _chatted or t < 0.1:
		_chatted = false
		chat._wait = maxf(chat._wait, randf_range(CHATS.x, CHATS.y))
	_wait -= delta
	if _wait > 0.0 or not chat._hi.over or not _may_talk():
		return
	_wait = randf_range(BETWEEN.x, BETWEEN.y)
	# (every other time it's only a remark)
	_brings = not _brings
	var it := CopilotLines.next_talk(_state()) if _brings and not Game.has_new_talk("hunker") else {}
	if it.is_empty():
		_say(CopilotLines.remark())
	elif _say(String(it.open)):
		_state().tried.append(it.id)
		_open = it
		_left = STAYS
		pilot.eyes_on_you = randf_range(3.0, 4.5)


## Over his shoulder, or to the stars.
func _say(line: String) -> bool:
	if not room._chat.remark("hunker", line):
		return false
	if randf() < 0.6:
		pilot.eyes_on_you = randf_range(2.4, 4.0)
	return true


## You turn to him: what he has just brought up, or the first time something of
## his own. {} = he talks as he always does.
func topic() -> Dictionary:
	if phase != SAT or not _may_talk() or Game.has_new_talk("hunker"):
		return {}
	var it := _open
	var brought_up := not it.is_empty()
	if not brought_up and not _talked:
		it = CopilotLines.next_talk(_state())
	if it.is_empty():
		return {}
	_open = {}
	_talked = true
	_wait = randf_range(BETWEEN.x, BETWEEN.y)
	_state().get_or_add("heard", []).append(it.id)
	return CopilotLines.nodes(it, brought_up)


func _boxes() -> Array[OverheadBox]:
	return [room._chat._hi, room._chat._box]


## What he says when you aren't looking at him hangs at the edge of your view,
## on his side.
func _hang(box: OverheadBox) -> void:
	if box.over or box.rig == null or not is_instance_valid(box.rig):
		return
	var eye: Transform3D = room.eyes()
	var head := box.rig.global_position + Vector3(0, box.tall + 0.05, 0)
	var far := Vector2(head.x - eye.origin.x, head.z - eye.origin.z).length()
	head.y = clampf(eye.origin.y + far * OverheadBox.STEEP, head.y - OverheadBox.LOWER, head.y)
	var p := eye.affine_inverse() * head
	var size: Vector2 = room.get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(room.WALK_FOV) / 2.0)
	var wide := high * size.x / maxf(size.y, 1.0)
	var aside := absf(atan2(p.x, -p.z))
	var x := p.x / (-p.z * wide) if p.z < -0.02 and aside < 1.45 else signf(p.x) * INF
	var y := p.y / (-p.z * high) if p.z < -0.02 else 0.0
	y = lerpf(y, 0.2, smoothstep(0.65, 1.1, aside))
	# The box is as wide on the screen as it's far from the middle of it, near enough.
	var at := Vector2(signf(x) * 0.7, clampf(y, -0.5, 0.6))
	var most := 0.7
	var tops := 0.0
	for _i in 3:
		var long := Vector3(at.x * wide, at.y * high, 1.0).length()
		var px := OverheadBox.PX * 1.75 / 2.5 * 2.0 * long      # a pixel of it, where the view is a metre deep
		most = 0.97 - box._box.size.x * 0.5 * px / wide
		tops = 0.94 - (box._box.size.y + 26.0) * px / high
		at = Vector2(clampf(x, -most, most), clampf(y, -0.5, tops))
	box.pinned = absf(x) > most or y > tops
	if box.pinned:
		var way := Vector3(at.x * wide, at.y * high, -1.0).normalized()
		box.spot = eye * (way * clampf(eye.origin.distance_to(head), OverheadBox.CLOSE, EDGE))
		box.global_position = box.spot      # (at once: a frame late, it swims when you turn)
	else:
		box.spot = Vector3.INF


# ---------------------------------------------------------------- what Wick left there

## His mug, in the ring on the hull side's console.
func _cup() -> void:
	var at := Vector3(ShipDecks.HALF_W - 0.44 - 0.062, 0.585, -1.86)
	var steel := CockpitFit.trim()
	var ring := MeshInstance3D.new()
	var to := TorusMesh.new()
	to.inner_radius = 0.0405
	to.outer_radius = 0.0485
	to.rings = 28
	to.ring_segments = 10
	ring.mesh = to
	ring.position = at + Vector3(0, 0.045, 0)
	ring.material_override = steel
	_root.add_child(ring)
	for y: float in [0.0, 0.045]:
		CockpitFit.rod(_root, at + Vector3(0.046, y, 0), at + Vector3(0.066, y, 0), 0.005, steel)
	CockpitFit.rod(_root, at + Vector3(-0.03, 0, 0), at + Vector3(0.046, 0, 0), 0.005, steel)
	var mug := MessHall.mug()
	mug.get_child(1).free()      # (empty, and washed)
	mug.position = at + Vector3(0, 0.006, 0)
	_root.add_child(mug)
	var band := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0384
	c.bottom_radius = 0.0381
	c.height = 0.014
	c.cap_top = false
	c.cap_bottom = false
	band.mesh = c
	band.position.y = 0.068
	band.material_override = Models.mat(Color("6fa89f"), 0.0, 0.6)
	mug.add_child(band)
