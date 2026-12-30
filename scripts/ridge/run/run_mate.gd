class_name RunMate
extends Node3D
## PTE Epsilon, once he's out from under his beam: he limps along behind you
## with one arm held in, gets down when you do, fires a small pistol, and dies
## if nobody helps him up. RunPart.mate is null when Rook goes alone.
##
## He walks where you walked (your trail), so nothing you went round is ever
## under his boot. What he's told to do lies in `mode` and `fires`: RunOrders
## changes them, and so may a part.

signal went_down()               ## he can't get up by himself
signal up_again()
signal died()

enum {FOLLOWS, STAYS, GOES, DOWN, DEAD, AWAY, LAID}       ## LAID: on his back under that roof, till he's bandaged
enum {FREE, HOLDS, WITH_YOU}     ## when he fires: as he likes, never, once you have

const WIDE := 0.24
const LEAVES := 3.1              ## metres you're ahead of him before he sets off
const STOPS := 2.3               ## ... and where he stops again
const HASTE := 3.8               # as fast as that leg lets him
const POINT := 0.32              # metres between two points of your trail
const SEES := 24.0
const HITS := 0.34               ## the odds of one of his
const LOAD := 12                 ## shots in it
const TAKES := 0.30              ## what a bolt does to him; at 1 he's down
const BLEEDS := 30.0             ## seconds until it's too late
const HELP := 1.6                ## seconds you hold E for him
const QUIET := 6.0               ## with you: so long after the last of them he stops firing
const COVERS := 2.8              ## seconds he aims at where one of them has ducked
const RELOAD := 2.5
const LAMP_LATE := 0.4
const LEAN_AFTER := 9.0          ## seconds you stand about before he finds a wall
const BACK := 0.22               # metres from his shoulder joint to a wall he has his back on
const TIPS := 0.10               # ... how far all of him leans over to it from his boots (radians)
const SLIM := 0.06               # ... and how much closer to a wall he gets with it than walking by
const BURIED := Vector4(0.95, 0.70, 0.85, 0.30)      ## the dirt on him, after a night under a roof (TrooperMud)

var part: RunPart
var land: RunLand
var mode: int = FOLLOWS
var fires: int = FREE
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var low := false                 ## he's down on his haunches
var noise := 0.0                 ## (they only listen for you)
var hurt := 0.0
var falls := 0                   ## how often he has gone down
var left := LOAD
var rig: TrooperRig
var body: RunMateBody
var stand := {}                  ## where he keeps to: {hide, out, low, yaw}
var foe: RunDroid                ## the one he has picked
var helped := -1.0               ## seconds you have been holding his hand, or -1
var ordered := ""                ## what Rook has told him: "wait", "position", or nothing

var _t := 0.0
var _yaw_v := 0.0
var _rng := RandomNumberGenerator.new()
var _before: int = FOLLOWS       # what he was at before he went down


static func on(p: RunPart, at: Vector3, deg := 0.0) -> RunMate:
	var m := RunMate.new()
	m.part = p
	m.land = p.place as RunLand
	m.fires = WITH_YOU if m.land is RunMine else FREE
	m.land.add_child(m)
	m._made()
	m.falls = int(RunStory.get_of("epsilon_falls", 0))      # (what he took on the way here, he still has)
	m.turns_up(at, deg)
	return m


func _made() -> void:
	_rng.seed = 6612
	rig = RidgeMen.make(self, "epsilon", {"gun": "dc17_one", "set": "loco", "libs": ["limp"], "mud": 0.75})
	TrooperMud.level_to(rig, BURIED)
	body = RunMateBody.on(rig)
	body.dusty()
	rig.body.look_quick = 8.0
	rig.body.aim_rate = 3.4


func alive() -> bool:
	return mode != DEAD


## Is he about, on his feet?
func here() -> bool:
	return mode in [FOLLOWS, STAYS, GOES]


func says(text: String, now := false) -> void:
	part.say("epsilon", text, now)


# ================================================================ what he's told

## Behind you again.
func follow() -> void:
	if not here() and mode != AWAY:
		return
	_is_there()
	mode = FOLLOWS
	ordered = ""
	stand = {}
	_then = Callable()
	_out = false
	if _climb.is_empty():
		_cuts_corner()


## Here, where he is, till he's told something else.
func waits_here() -> void:
	if not here():
		return
	var on_ := land.keep_out(_me() + _flat(vel) * 0.22, WIDE, pos.y)
	var at := Vector3(on_.x, pos.y, on_.y)
	if not _climb.is_empty():        # (at the end of that ladder, then)
		at = _climb.b
	stand = {"hide": at, "out": at, "low": false}
	mode = STAYS
	ordered = "wait"
	_then = Callable()
	_out = false


func _is_there() -> void:
	visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT


## He goes there and stays, facing that way.
func stay_at(at: Vector3, deg := 0.0) -> void:
	takes({"hide": at, "out": at, "low": false, "yaw": deg_to_rad(deg)})


## He goes there by himself, then this happens.
func go_to(at: Vector3, then := Callable()) -> void:
	takes({"hide": at, "out": at, "low": false}, then)


## He goes to that place and fights from there. s: {hide, out: where he steps
## to fire (the same one: nothing to step out of), low: he's down behind it,
## yaw: the way he watches}.
func takes(s: Dictionary, then := Callable()) -> void:
	if not here() and mode != AWAY:
		return
	_is_there()
	stand = s.duplicate()
	ordered = ""
	_then = then
	_out = false
	mode = GOES
	_way.clear()
	_way_t = 0.0
	_stuck = 0.0


## He is somewhere else for now: not seen, not hit.
func away() -> void:
	mode = AWAY
	visible = false
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	_lets_be()


func turns_up(at: Vector3, deg := 0.0) -> void:
	pos = Vector3(at.x, land.stands(at.x, at.z, at.y), at.z)
	yaw = deg_to_rad(deg)
	vel = Vector3.ZERO
	if not _climb.is_empty():        # (he was on a ladder)
		_climb = {}
		rig.carry = ""
		body.gives_w = 0.0
	mode = FOLLOWS
	ordered = ""
	stand = {}
	visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	_trail_anew()
	_place(1.0)


## Taps the wall, so many times.
func taps(n: int) -> void:
	var w := _wall_by(1.5)
	_tap = {"n": n, "done": 0, "t": -0.55, "wall": w}
	if w.is_empty():
		return
	# (between two posts, not on one)
	var out: Vector3 = w.out
	var hand: Vector3 = w.at + out.cross(Vector3.UP) * AHEAD
	var c := land.dug.mid(land.dug.tile(hand.x + out.x * 0.3, hand.z + out.z * 0.3))
	if absf(out.x) > absf(out.z):
		hand.z = clampf(hand.z, c.y - 0.42, c.y + 0.42)
	else:
		hand.x = clampf(hand.x, c.x - 0.42, c.x + 0.42)
	var m: Dictionary = land.meets(Vector3(hand.x, pos.y + 1.0, hand.z) + out * 0.5, -out, 1.0)
	_tap.hand = m.at if m.what != "" and m.what != "ground" else w.at      # (a post by itself: on it, then)


## Up that ladder (as RunWalk.climb has them) and down again on the far side,
## at `beyond`; then this happens.
func climbs_over(l: Dictionary, beyond: Vector3, then := Callable()) -> void:
	takes({"hide": l.foot, "out": l.foot, "low": false}, func() -> void:
		var o: Vector2 = l.out
		var face := atan2(-o.x, -o.y)
		_begins_climb({"a": l.foot, "b": l.top, "yaw": face, "up": true, "rail": l.rail, "then": func() -> void:
			_begins_climb({"a": l.top, "b": beyond, "yaw": face + PI, "up": false, "rail": l.rail, "then": func() -> void:
				_trail_anew()
				stand = {"hide": pos, "out": pos, "low": false}
				mode = STAYS
				if then.is_valid():
					then.call()})}))


## His good hand up beside his head, with nothing in it.
func gives_in(yes: bool) -> void:
	_gives_in = yes
	rig.gun_away = yes or not armed
	if not yes:
		body.gives_w = 0.0


var _gives_in := false

func _hand_up(dt: float) -> void:
	if not _gives_in or not _climb.is_empty():
		return
	body.gives_w = move_toward(body.gives_w, 1.0, dt / 0.7)
	var b := rig.global_basis.orthonormalized()
	body.gives = [rig.global_transform * (Vector3(-0.40, 1.52, 0.20) * rig.size() + Vector3(0, 0.006 * sin(_t * 2.1), 0)), (b * Vector3(-0.15, 1.0, 0.05)).normalized(), (b * Vector3(0.1, 0.05, 1.0)).normalized(), Vector3(-0.5, -0.85, 0.05), 0.10]


func looks_at(p: Vector3) -> void:
	_gaze = p
	_gaze_t = 3.0


## Something was heard there.
func hears(at: Vector3, _loud: float) -> void:
	if at.distance_to(pos) > 1.5 and at.distance_to(part.you.pos) > 1.0:
		_heard = at + Vector3.UP
		_heard_t = 2.2


## What the last checkpoint keeps of him. (Plain numbers: it may lie in a saved game.)
func kept() -> Dictionary:
	var out := {"fires": fires, "falls": falls, "hurt": minf(hurt, 0.6), "left": left, "armed": armed}
	if ordered != "" and mode in [STAYS, GOES]:
		var a: Vector3 = stand.hide
		var b: Vector3 = stand.out
		out.told = [ordered, a.x, a.y, a.z, b.x, b.y, b.z, 1 if stand.low else 0, stand.get("yaw", yaw)]
	return out


func back_to(was: Dictionary) -> void:
	fires = int(was.get("fires", fires))
	falls = int(was.get("falls", 0))
	hurt = float(was.get("hurt", 0.0))
	left = int(was.get("left", LOAD))
	armed = bool(was.get("armed", mode != LAID))
	rig.gun_away = not armed
	if was.has("told") and mode != AWAY:
		var e: Array = was.told
		turns_up(Vector3(e[1], e[2], e[3]), rad_to_deg(float(e[8])))
		stand = {"hide": pos, "out": Vector3(e[4], e[5], e[6]), "low": int(e[7]) == 1, "yaw": float(e[8])}
		mode = STAYS
		ordered = String(e[0])


# ================================================================ a frame

func tick(dt: float) -> void:
	_t += dt
	_shines(dt)
	match mode:
		AWAY:
			return
		DOWN:
			_lies(dt)
			return
		DEAD:
			_kneels(dt)
			return
		LAID:
			_waits_there(dt)
			return
	if _pack == null and rig.hold != null and not rig.hold.guns.is_empty():
		_cuts_pack()
	_keeps_trail()
	if _rises >= 0.0:
		_gets_up(dt)
		return
	if not _climb.is_empty():
		_climbs(dt)
		return
	_senses(dt)
	_minds(dt)
	_dresses(dt)
	_fights(dt)
	_eyes(dt)
	_place(dt)
	_hand_up(dt)
	if hurt > 0.0:
		_since += dt
		if _since > 4.0:
			hurt = move_toward(hurt, 0.0, 0.06 * dt)


func _place(dt: float) -> void:
	var g := land.stands(pos.x, pos.z, pos.y)
	pos.y = g if absf(g - pos.y) > 0.6 else lerpf(pos.y, g, 1.0 - exp(-14.0 * dt))
	rig.position = pos
	rig.rotation = Vector3(-TIPS * TrooperRig.ease(_props), yaw, 0.0)


func _swing(to: float, w: float, most: float, dt: float) -> void:
	_yaw_v += (angle_difference(yaw, to) * w * w - 2.0 * w * _yaw_v) * dt
	_yaw_v = clampf(_yaw_v, -most, most)
	yaw += _yaw_v * dt


## You, on the ground plan, and how far off that is.
func _you() -> Vector2:
	return Vector2(part.you.pos.x, part.you.pos.z)


func _me() -> Vector2:
	return Vector2(pos.x, pos.z)


## Getting up, with your hand in his?
func rising() -> bool:
	return _rises >= 0.0


## Where his head is drawn (in the place).
func head_at() -> Vector3:
	return land.to_local(body.seen.head) if body.seen.has("head") else head()


func head() -> Vector3:
	return pos + Vector3.UP * (1.14 if low else 1.62)


func chest() -> Vector3:
	return pos + Vector3.UP * (0.78 if low else 1.16)


# ================================================================ your trail

var _trail := PackedVector3Array()
var _long := PackedFloat32Array()     # how far along it each point is
var _at := 0                          # the one he's making for
var _ladders := {}                    # point -> the climb that goes on from there (RunWalk)
var _on_it := false                   # you are on one just now
var _skip_t := 0.0


func _trail_anew() -> void:
	_trail = PackedVector3Array([pos])
	_long = PackedFloat32Array([0.0])
	_ladders.clear()
	_at = 0
	_step_to(part.you.pos)


func _step_to(p: Vector3) -> void:
	_long.append(_long[-1] + _trail[-1].distance_to(p))
	_trail.append(p)


func _keeps_trail() -> void:
	var w := part.walk
	if w.held:
		if not w._climb.is_empty() and not _on_it:
			_on_it = true
			_step_to(w._climb.a)
			_ladders[_trail.size() - 1] = {"a": w._climb.a, "b": w._climb.b, "yaw": w._climb.yaw, "up": w._climb.up}
		return
	if _on_it:
		_on_it = false
		_step_to(w.pos)
		return
	var far := w.pos.distance_to(_trail[-1])
	if far > 4.0:                    # (you are somewhere else all at once)
		_trail_anew()
	elif far > POINT:
		_step_to(w.pos)
	if _at > 400:
		_forgets(_at - 20)


func _forgets(n: int) -> void:
	_trail = _trail.slice(n)
	_long = _long.slice(n)
	_at -= n
	var some := {}
	for k: int in _ladders:
		if k >= n:
			some[k - n] = _ladders[k]
	_ladders = some


## Metres from him to you, the way you went.
func behind() -> float:
	return pos.distance_to(_trail[_at]) + _long[-1] - _long[_at] + _trail[-1].distance_to(part.you.pos)


## Along it: what he's past, he's past. You may have gone round in a ring, or
## come back by him; then he goes on from where he is on it.
func _along(dt: float) -> void:
	while _at < _trail.size() - 1 and not _ladders.has(_at) and _flat(_trail[_at]).distance_to(_me()) < 0.34:
		_at += 1
	_skip_t -= dt
	if _skip_t > 0.0:
		return
	_skip_t = 0.2
	# (only as far as the next ladder)
	var i := _trail.size() - 1
	for k: int in _ladders:
		if k >= _at:
			i = mini(i, k)
	while i > _at:
		if _flat(_trail[i]).distance_to(_me()) < 0.8 and absf(_trail[i].y - pos.y) < 0.6:
			_at = i
			return
		i -= 1


## Told to come along from somewhere else: the short way to you, if there is one.
func _cuts_corner() -> void:
	var way := _path(_you())
	if way.is_empty() or RunWays.long(way) > behind() - 1.0:
		return
	_trail = PackedVector3Array([pos])
	_long = PackedFloat32Array([0.0])
	_ladders.clear()
	_at = 0
	for p in way:
		_step_to(Vector3(p.x, land.lie(p.x, p.y), p.y))
	_step_to(part.you.pos)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## A way there that doesn't go over a charge, or nothing.
func _path(to: Vector2) -> PackedVector2Array:
	if land.ways == null or absf(land.lie(to.x, to.y) - pos.y) > 1.2 and not land is RunMine:
		return PackedVector2Array()
	var way := land.ways.path(_me(), to)
	for tr: RunTrap in part.traps:
		if tr.mode != RunTrap.SET:
			continue
		for i in way.size() - 1:
			if Geometry2D.segment_intersects_segment(way[i], way[i + 1], _flat(tr.a), _flat(tr.b)) != null or Geometry2D.get_closest_point_to_segment(_flat(tr.a), way[i], way[i + 1]).distance_to(_flat(tr.a)) < 0.35:
				return PackedVector2Array()
	return way


## Can he get there by himself?
func gets_to(at: Vector3) -> bool:
	var to := _flat(at)
	if to.distance_to(_me()) < 0.5:
		return true
	if absf(at.y - pos.y) < 0.5 and to.distance_to(_me()) < 6.0 and _free(_me(), to):
		return true
	var way := _path(to)
	return not way.is_empty() and way[-1].distance_to(to) < 0.95 and RunWays.long(way) < 45.0


# ================================================================ where to

var _then := Callable()
var _way := PackedVector2Array()
var _way_i := 0
var _way_t := 0.0
var _stuck := 0.0
var _going := false              # he's on his way after you
var _aside := Vector2.INF        # out of your way: there
var _aside_t := 0.0
var _out := false                # he has stepped out to fire
var _still := 0.0                # how long you have stood about
var _leans := false
var _lean_at := {}
var _tap := {}                   # {n, done, t, wall}
var _told := {}                  # the droids he has tapped for
var _listen_t := 1.0


func _minds(dt: float) -> void:
	_way_t -= dt
	_aside_t -= dt
	_still = _still + dt if part.walk.going < 0.25 and part.walk.vel.length() < 0.25 else 0.0
	rig.body.stand_at = null
	match mode:
		FOLLOWS:
			_follows(dt)
		GOES:
			_goes(dt)
		STAYS:
			_stays(dt)
	if _roof < 1.45:                 # (you may be through that hole already)
		low = true
	_makes_room(dt)


func _follows(dt: float) -> void:
	_along(dt)
	if _guards and not _danger():
		_leans = false
		_steps(_me(), _guard_yaw, dt)
		return
	low = part.walk.low if part.walk.low == _you_low else low
	_low_t = _low_t + dt if part.walk.low != _you_low else 0.0
	if _low_t > 0.28:
		_you_low = part.walk.low
	var far := behind()
	var by := _me().distance_to(_you())
	if by < LEAVES and by < far and absf(pos.y - part.you.pos.y) < 0.8 and _free(_me(), _you()):
		far = by                     # (your way there went round something: he's with you all the same)
	if _listens(dt, far):
		return
	if _in_your_way():
		_leans = false
		_steps(_aside, _aside_yaw(), dt, 1.35)
		return
	if _going:
		_going = far > STOPS
	else:
		_going = far > LEAVES
	if not _going:
		_waits(dt)
		return
	_leans = false
	if _ladders.has(_at) and _flat(_trail[_at]).distance_to(_me()) < 0.45:
		_begins_climb(_ladders[_at])
		return
	# (as fast as you, and a little more the further off you are)
	var top := clampf(part.walk.going * 0.9 + (far - STOPS - 0.4) * 0.9, 0.9, HASTE if far > 6.0 else 2.9)
	_walks(_flat(_trail[_next(_at)]), top, dt)


## As far on along your trail as he can go straight to. (By a charge: right
## where you put your feet.)
func _next(i: int) -> int:
	var most := mini(_trail.size() - 1, i + 3)
	for tr: RunTrap in part.traps:
		if tr.mode == RunTrap.SET and tr.a.distance_to(pos) < 3.0:
			most = i
	for k in range(i, most):
		if _ladders.has(k):
			return k
	return most if _flat(_trail[i]).distance_to(_me()) < 0.7 else i


var _you_low := false
var _low_t := 0.0


## Nothing to do but be there: he turns to what you look at, and after a while
## has the wall take his weight.
func _waits(dt: float) -> void:
	if _leans and (_still < 0.4 and part.walk.going > 0.6 or _danger()):
		_leans = false
	if not _leans and _still > LEAN_AFTER and not low and not _danger() and not _by_charge():
		_leans = _finds_wall()
		if not _leans:
			_still = 0.0
	_finds_view(dt)
	if _view != Vector2.INF:
		_steps(_view, _watches(), dt)
		return
	var by := _too_near(dt)
	if by != Vector2.INF:
		_leans = false
		_steps(by, _aside_yaw(), dt)
		return
	if _leans:
		var out: Vector3 = _lean_at.out
		var to := _flat(_lean_at.at) + Vector2(out.x, out.z) * (WIDE - SLIM + 0.01)
		_steps(to, atan2(out.x, out.z), dt)
		return
	_steps(_me(), _watches(), dt)


## One as high as his shoulders, that he can get his back to.
func _finds_wall() -> bool:
	_lean_at = _wall_by(1.3)
	if _lean_at.is_empty():
		return false
	var out: Vector3 = _lean_at.out
	var to := _flat(_lean_at.at) + _flat(out) * (WIDE - SLIM + 0.01)
	var up: Vector3 = _lean_at.at + Vector3.UP * 0.35 + out * 0.2
	return land.keep_out(to, WIDE - SLIM, pos.y).distance_to(to) < 0.03 and land.meets(up, -out, 0.45).what != ""


var _view := Vector2.INF         # from there he can see them
var _view_t := 0.0


## You're in a fight and he sees none of them from where he is, or only past
## your back: a step or two to where he does, but not into your line.
func _finds_view(dt: float) -> void:
	if not _danger() or low or not _may_fire():
		_view = Vector2.INF
		return
	_view_t -= dt
	if _view_t > 0.0 or foe != null and _past_you(_fires_from(), foe.middle(), 0.42):
		return
	_view_t = 1.4
	var eye := part.walk.eye()
	var look := Vector2(-eye.basis.z.x, -eye.basis.z.z).normalized()
	var best := _seen_from(_me()) + 0.3
	_view = Vector2.INF
	if _by_charge():
		return
	for i in 16:
		var p := _me() + Vector2.from_angle(TAU * i / 8.0) * (0.7 if i < 8 else 1.35)
		var q := land.keep_out(p, WIDE + 0.02, pos.y)
		var off := q - _you()
		if off.length() < 0.8 or off.dot(look) > 0.5 or off.dot(look) > -0.4 and absf(look.cross(off)) < 0.55 or not _free(_me(), q):
			continue
		var good := _seen_from(q) - q.distance_to(_me()) * 0.2
		if good > best:
			best = good
			_view = q


## How many of them he'd see from there, or where they step out to fire.
func _seen_from(p: Vector2) -> float:
	var eye := Vector3(p.x, pos.y + 1.45, p.y)
	var n := 0.0
	for d in part.droids:
		if d.alive() and knows(d) and d.pos.distance_to(pos) < SEES:
			var at: Vector3 = (d.stand.get("out", d.pos) if d.mode != RunDroid.OFF else d.pos) + Vector3.UP * 1.3
			if _past_you(eye, at, 0.55) and land.sees(eye, at):
				n += 1.0
	return n


## Does a line from there to there stay that far off you?
func _past_you(from: Vector3, to: Vector3, wide: float) -> bool:
	for up: float in [0.5, 1.2, part.you.head().y - part.you.pos.y]:
		var p := part.you.pos + Vector3.UP * up
		if Geometry3D.get_closest_point_to_segment(p, from, to).distance_to(p) < wide:
			return false
	return true


var _near_t := 0.0
var _back := Vector2.INF


## You have been standing right before him for a moment: a step back, to there.
func _too_near(dt: float) -> Vector2:
	var off := _me() - _you()
	var far := off.length()
	if _back != Vector2.INF:
		_near_t += dt
		if _near_t > 1.8 or _me().distance_to(_back) < 0.08 or far > 1.7:
			_back = Vector2.INF
			_near_t = -2.0
		return _back
	_near_t = _near_t + dt if far < 1.2 and part.walk.going < 0.2 else minf(_near_t, 0.0)
	if _near_t > 0.7 and not _by_charge():
		_near_t = 0.0
		var to := land.keep_out(_you() + off / maxf(far, 0.01) * 1.55, WIDE + 0.04, pos.y)
		if to.distance_to(_you()) > far + 0.2 and _free(_me(), to):
			_back = to
		else:
			_near_t = -2.0
	return _back


## The way he stands while he waits: about where you look, but never his back to you.
func _watches() -> float:
	var y := part.walk.yaw + PI
	var to := _you() - _me()
	if mode != FOLLOWS and to.length() > 5.0:
		return yaw
	var at := atan2(to.x, to.y)
	if mode == FOLLOWS and absf(angle_difference(at, y)) > 1.2:
		y = at + signf(angle_difference(at, y)) * 1.2
	# (a boot goes round for a good reason only)
	return yaw if absf(angle_difference(yaw, y)) < 0.5 else y


func _goes(dt: float) -> void:
	low = false
	var to := _flat(stand.hide)
	var far := to.distance_to(_me())
	if far < 0.55 or _stuck > 2.0:
		if _stuck > 2.0:
			stand.hide = pos
			stand.out = pos
		mode = STAYS
		if _then.is_valid():
			var do := _then
			_then = Callable()
			do.call()
		return
	if _way_t <= 0.0 and _way.is_empty():
		_way = _path(to)
		_way_i = 0
		_way_t = 2.0
	var top := clampf(far * 1.6, 0.9, 2.9)
	if _way.is_empty() or _free(_me(), to) and far < 6.0:
		_walks(to, top, dt)
		return
	while _way_i < _way.size() - 1 and (_way[_way_i].distance_to(_me()) < 0.4 or _free(_me(), _way[_way_i + 1]) and _way[_way_i].distance_to(_me()) < 1.5):
		_way_i += 1
	_walks(_way[_way_i] if _way_i < _way.size() - 1 else to, top, dt)


func _stays(dt: float) -> void:
	low = bool(stand.low) and not _out or (_you_low_near() and not _out)
	var face := float(stand.yaw) if stand.has("yaw") else _watches()
	if _danger() and foe != null and _out:
		var to := foe.pos - pos
		face = atan2(to.x, to.z)
	elif _in_your_way():
		_steps(_aside, _aside_yaw(), dt, 1.35)
		return
	_steps(_flat(stand.out if _out else stand.hide), face, dt)


## He's told to wait, and you get down right beside him: so does he.
func _you_low_near() -> bool:
	return part.walk.low and _you().distance_to(_me()) < 4.0


# ---------------------------------------------------------------- on his feet

## Along to there; he turns before he goes.
func _walks(to: Vector2, top: float, dt: float) -> void:
	var d := to - _me()
	if d.length() < 0.02:
		vel = vel.move_toward(Vector3.ZERO, 7.0 * dt)
		_moves(dt)
		return
	var w := d.normalized()
	var face := atan2(w.x, w.y)
	var off := absf(angle_difference(yaw, face))
	if low:
		top = minf(top, 1.75)
	if land.has_method("slow"):
		top *= float(land.call("slow", pos))
	top *= clampf(1.35 - off, 0.12, 1.0)
	_swing(face, 8.5, 5.5, dt)
	vel = vel.move_toward(Vector3(w.x, 0, w.y) * top, 6.5 * dt)
	_moves(dt)


## A step or two over to there, his front to `face`: his boots see to that (Boots).
func _steps(to: Vector2, face: float, dt: float, top := 0.95) -> void:
	var d := to - _me()
	if rig.body.aim_at != null:      # (his front goes where his pistol does)
		face = _to_foe()
	if d.length() > 1.4:
		_walks(to, 1.6, dt)
		return
	var goal := Transform3D(Basis(Vector3.UP, face), Vector3(to.x, pos.y, to.y))
	if d.length() > 0.05 or absf(angle_difference(yaw, face)) > 0.06:
		rig.body.stand_at = global_transform * goal
	var want := d * 3.2
	vel = vel.move_toward(Vector3(want.x, 0, want.y).limit_length(top), 3.8 * top * dt)
	_swing(face, 5.5, 3.4, dt)
	_moves(dt)


## As `vel` has it, and out of the walls.
func _moves(dt: float) -> void:
	if vel.length() < 0.004:
		return
	var was := _me()
	_slim = move_toward(_slim, SLIM if _leans else 0.0, 0.3 * dt)
	var now := land.keep_out(was + _flat(vel) * dt, WIDE - _slim, pos.y)
	pos.x = now.x
	pos.z = now.y
	var real := was.distance_to(now) / maxf(dt, 0.001)
	_stuck = _stuck + dt if real < vel.length() * 0.35 and vel.length() > 0.5 else maxf(0.0, _stuck - dt)


func _free(a: Vector2, b: Vector2) -> bool:
	var x := (b - a).normalized().orthogonal() * 0.2
	var y := pos.y + 0.7
	for s: float in [-1.0, 1.0]:
		var p := a + x * s
		var q := b + x * s
		if not land.sees(Vector3(p.x, y, p.y), Vector3(q.x, y, q.y)):
			return false
	return true


## You come back his way, or aim past him: he gets against the wall.
func _in_your_way() -> bool:
	var me := _me()
	var off := me - _you()
	var far := off.length()
	var eye := part.walk.eye()
	var look := Vector2(-eye.basis.z.x, -eye.basis.z.z).normalized()
	var v := _flat(part.walk.vel)
	var comes := far < 2.3 and v.length() > 0.5 and v.normalized().dot(off / maxf(far, 0.01)) > 0.55
	var in_line := far < 9.0 and look.dot(off) > 0.2 and absf(look.cross(off)) < 0.5 and (part.walk.aims or part.you.noise > 12.0)
	if comes or in_line or far < 0.62:
		if _aside_t <= -0.4 or _aside == Vector2.INF:
			_aside = _room_beside(v.normalized() if comes else look if in_line or far < 0.05 else off / far)
		_aside_t = 0.7 if comes else 0.35
	if _aside_t <= 0.0:
		_aside = Vector2.INF
		return false
	return true


## A charge that's still set, close by: he doesn't put a foot where you had none.
func _by_charge() -> bool:
	for tr: RunTrap in part.traps:
		if tr.mode == RunTrap.SET and Geometry3D.get_closest_point_to_segment(pos, tr.a, tr.b).distance_to(pos) < 2.2:
			return true
	return false


## The side with a wall to get against, across the way you come: the one he's on
## already, unless there's no room, so that he doesn't step over right before you.
func _room_beside(way: Vector2) -> Vector2:
	if _by_charge():
		return _me()
	var side := way.orthogonal()
	var best := _me()
	var most := -1.0
	for s: float in [-1.0, 1.0]:
		var w := side * s
		var far := float(land.meets(pos + Vector3.UP * 0.95, Vector3(w.x, 0, w.y), 1.6).far)
		var go := clampf(far - WIDE - 0.05, 0.0, 0.85)
		var off := absf(side.dot(_me() + w * go - _you())) + (0.15 if far < 1.5 else 0.0)
		if side.dot(_me() - _you()) * s < -0.06:
			off -= 0.25
		if off > most:
			most = off
			best = _me() + w * go
	return best


## His back to that wall, his face to you.
func _aside_yaw() -> float:
	var to := _you() - _me()
	return atan2(to.x, to.y) if to.length() > 0.7 else yaw


## Nobody stands in anybody. Where he has nowhere to go, it's you who gives way.
func _makes_room(dt: float) -> void:
	var off := _me() - _you()
	var far := off.length()
	if far > 0.5 or far < 0.001 or absf(pos.y - part.you.pos.y) > 1.0:
		return
	var way := off / far
	var p := land.keep_out(_me() + way * minf((0.5 - far) * 0.35, 1.6 * dt), WIDE, pos.y)
	pos.x = p.x
	pos.z = p.y
	far = p.distance_to(_you())
	if far < 0.44 and not part.walk.held:
		var q := land.keep_out(_you() - way * minf(0.44 - far, 1.8 * dt), HubWalk.BODY, part.walk.pos.y)
		part.walk.pos.x = q.x
		part.walk.pos.z = q.y


## The wall nearest to him: {at, out, far}, or nothing.
func _wall_by(most: float) -> Dictionary:
	var best := {}
	for i in 12:
		var a := yaw + TAU * i / 12.0
		var m: Dictionary = land.meets(pos + Vector3.UP * 1.05, Vector3(sin(a), 0, cos(a)), most)
		if m.what != "" and m.what != "ground" and float(m.far) < float(best.get("far", most)):
			best = {"at": m.at, "far": m.far, "out": (m.out as Vector3).slide(Vector3.UP).normalized()}
			if (best.out as Vector3).length() < 0.5:
				best.out = -Vector3(sin(a), 0, cos(a))
	if not best.is_empty():
		_squares(best)
	return best


## Which way that wall really looks, from two spots on it, and the one right before him.
func _squares(w: Dictionary) -> void:
	var from := pos + Vector3.UP * 1.05
	var out: Vector3 = w.out
	var side := out.cross(Vector3.UP) * 0.14
	var a: Dictionary = land.meets(from + side, -out, float(w.far) + 0.4)
	var b: Dictionary = land.meets(from - side, -out, float(w.far) + 0.4)
	if a.what in ["", "ground"] or b.what in ["", "ground"]:
		return
	var n := ((a.at as Vector3) - (b.at as Vector3)).slide(Vector3.UP).cross(Vector3.UP).normalized()
	n *= signf(n.dot(out))
	if n.dot(out) < 0.8:
		return
	var m: Dictionary = land.meets(from, -n, float(w.far) + 0.4)
	if not m.what in ["", "ground"] and float(m.far) < float(w.far) + 0.1:
		w.at = m.at
		w.far = m.far
		w.out = n


# ---------------------------------------------------------------- his boots, to hear

var _beat := 0.0                 # how far through his two steps he was
var _off := {"l": false, "r": false}      # which of them was off the ground

## Each as it lands: walking, by his clip; a step on the spot, by his boots.
func _strides() -> void:
	var clip := rig.playing()
	var now := rig.clip_phase()
	var gone := fposmod(now - _beat, 1.0)
	for s: String in _off:
		var lands := false
		if _strode:
			var at := 0.0
			for g: Dictionary in gaits("walk_low" if low else ""):
				if s == "r" and g.clip == clip:
					at = g.right
			lands = gone < 0.5 and fposmod(at - _beat, 1.0) < gone
			_off[s] = false
		elif rig.body.boots != null and not rig.body.boots._leg.is_empty():
			var up: bool = rig.body.boots._leg[s].step >= 0.0
			lands = _off[s] and not up
			_off[s] = up
		if lands:
			_treads(s == "r")
	_beat = now


## (He comes down hard on the good one, and puts the other one down with care.)
func _treads(good: bool) -> void:
	var wet: bool = land.has_method("slow") and float(land.call("slow", pos)) < 0.95
	Sfx.play_from("water_splash" if wet else "step_ground", land, pos, (-13.0 if good else -19.0) - (6.0 if low else 0.0) - (0.0 if _strode else 5.0), 0.1, 0.95)
	if good and _strode and _rng.randf() < 0.4:
		Sfx.play_from("armour_move", land, pos + Vector3.UP, -20.0, 0.15, 1.1)


# ================================================================ a ladder

const OFF := 0.34                # metres he hangs out from it
const RAIL := 0.44               # ... and that far over the edge its rails end (RunLand.ladder_at)
var _climb := {}

func _begins_climb(c: Dictionary) -> void:
	_climb = c.duplicate()
	_gives_in = false
	_climb.t = 0.0
	_climb.from = pos
	_climb.u = 0.0
	vel = Vector3.ZERO
	low = false
	_lets_be()
	rig.carry = "away"


## Hand over hand with the one he has. His pistol is on his thigh meanwhile.
func _climbs(dt: float) -> void:
	var c := _climb
	c.t = float(c.t) + dt
	var a: Vector3 = c.a
	var b: Vector3 = c.b
	var in_ := Vector3(sin(float(c.yaw) + PI), 0, cos(float(c.yaw) + PI))
	var foot := (a if c.up else b) + in_ * (0.42 - OFF) * (1.0 if c.up else 0.0)
	var rise := absf(b.y - a.y)
	_swing(atan2(in_.x, in_.z), 8.0, 5.0, dt)
	rig.body.look_at = pos + in_ * 0.6 + Vector3.UP * (2.6 if c.up else 0.6)
	if float(c.t) < 0.7:
		var k := TrooperRig.ease(float(c.t) / 0.7)
		var at: Vector3 = foot if c.up else Vector3(foot.x, a.y, foot.z)
		pos = (c.from as Vector3).lerp(at, k)
		rig.drive("limp/walk_85", 0.9, 0.3)
	elif float(c.u) < rise:
		c.u = minf(rise, float(c.u) + dt * 0.86 * (0.72 + 0.5 * absf(sin(float(c.u) / SoiKit.RUNG * PI * 0.5))))
		var turns := float(c.u) / (SoiKit.RUNG * 2.0)
		var y := a.y + (float(c.u) if c.up else -float(c.u))
		pos = Vector3(lerpf(pos.x, foot.x, 1.0 - exp(-9.0 * dt)), y, lerpf(pos.z, foot.z, 1.0 - exp(-9.0 * dt)))
		rig.drive_to("rescue/climb_ladder", fposmod(turns if c.up else -turns, 3.0) * 1.2, 0.86 / (SoiKit.RUNG * 2.0) * 1.2 * (1.0 if c.up else -1.0), 0.35, 0.05)
		if int(float(c.u) / SoiKit.RUNG) != int((float(c.u) - dt * 0.86) / SoiKit.RUNG):
			Sfx.play_from("step_deck", land, pos, -15.0, 0.12, 0.8)
	else:
		if not c.has("over"):
			c.over = 0.0
			c.at = pos
		c.over = minf(1.0, float(c.over) + dt / 0.9)
		pos = (c.at as Vector3).lerp(b, TrooperRig.ease(float(c.over)))
		rig.drive("limp/walk_85", 1.0, 0.35)
		if float(c.over) >= 1.0:
			var then: Callable = c.get("then", Callable())
			_climb = {}
			rig.carry = ""
			if then.is_valid():
				then.call()
				return
			_at = mini(_at + 1, _trail.size() - 1)
	rig.position = pos
	rig.rotation.y = yaw
	_holds_on(in_, a if c.up else b, dt)


## Above the top rung there is nothing left to take hold of: his hand is on the
## end of the rail then, for as long as he gets to it.
func _holds_on(in_: Vector3, foot: Vector3, dt: float) -> void:
	var from: Vector3 = body.seen.get("r_upper", Vector3.ZERO)
	var end := foot + in_ * 0.42 + in_.cross(Vector3.UP) * 0.235
	end.y = float(_climb.rail) if _climb.has("rail") else land.deck(foot.x, foot.z) + land.dug.deep + RAIL
	var on := not _climb.is_empty() and from.y > end.y - 0.12 and float(_climb.get("over", 0.0)) < 0.3 and float(_climb.t) > 0.35
	body.gives_w = move_toward(body.gives_w, 1.0 if on else 0.0, dt / 0.35)
	if body.gives_w <= 0.0 or not on:
		return
	var way := (end - from).limit_length(0.50)
	body.gives = [from + way, (in_ + Vector3.DOWN * 0.5).normalized(), (Vector3.DOWN + in_ * -0.5).normalized(), Vector3(-0.6, -0.3, -0.7), 0.62]


# ================================================================ how he stands and goes

func _dresses(_dt: float) -> void:
	var v := _flat(vel).length()
	var ahead := v > 0.01 and Vector2(sin(yaw), cos(yaw)).dot(_flat(vel) / v) > 0.4
	var stepping: bool = rig.body.stand_at != null
	if v > (0.3 if _strode else 0.45) and ahead and not stepping:
		_goes_along(v, _dt)
		_strode = true
	else:
		_strode = false
		rig.drive("idle_crouching" if low else "limp/stand", 1.0, 0.36)
	_strides()
	# (a low roof: he gets his head under it)
	_roof_t -= _dt
	if _roof_t <= 0.0:
		_roof_t = 0.12
		var on := pos + Vector3(vel.x, 0, vel.z) * 0.3 + Vector3.UP * 0.85
		_roof = 0.85 + float(land.meets(on, Vector3.UP, 1.3).far)
	var over := (1.30 if low else 1.80) - _roof
	_bows = lerpf(_bows, clampf(over, 0.0, 0.42), 1.0 - exp(-7.0 * _dt))
	rig.body.squat = _bows * 0.45 if _bows > 0.01 else 0.0
	# (his back goes against the wall once he stands before it)
	_props = move_toward(_props, 1.0 if _leans and v < 0.12 and not stepping else 0.0, _dt / 0.7)
	if _props <= 0.0:
		_tips = 0.0
	elif body.seen.has("r_upper"):
		var off := (land.to_local(body.seen.r_upper) - (_lean_at.at as Vector3)).dot(_lean_at.out) - BACK
		_tips = clampf(_tips + off * 4.0 * _dt, 0.0, 0.45)
	rig.body.bows = _bows * 1.5 - _tips * TrooperRig.ease(_props)


## His walks, or his runs: the one made for a speed next to this. They all begin
## with the same step, so from one to another he is as far through it as he was.
func _goes_along(v: float, dt: float) -> void:
	_fades -= dt * rig._player.speed_scale      # (the player counts it so too)
	var best := {}
	var least := INF
	for g: Dictionary in gaits("walk_low" if low else ""):
		var off := absf(log(v / (float(g.speed) * rig.size())))
		if g.clip == rig.playing():
			off = -1.0 if _fades > 0.0 else off - 0.05
		if off < least:
			least = off
			best = g
	var pace := clampf(v / (float(best.speed) * rig.size()), 0.6, 1.3)
	if rig.playing() == best.clip or rig.is_gesturing():
		rig.drive(best.clip, pace, 0.25)
		return
	if _strode and rig.playing().begins_with("limp/"):
		# (they go in step, so one fades into the other, and is let finish)
		var on := rig.clip_phase()
		rig._player.play(best.clip, FADES * pace)
		rig._player.seek(on * float(best.secs), true)
		rig.drive(best.clip, pace, 0.25)
		_fades = FADES * pace
	else:                            # (from where he stands the bad one goes first)
		rig.drive_to(best.clip, SETS_OFF * float(best.secs), pace, 0.32)
		_beat = SETS_OFF
		_fades = 0.0


const FADES := 0.18
var _fades := 0.0
const SETS_OFF := 0.68
static var _gaits := {}

## Those in assets/anims/limp.res, upright or down: [{clip, speed, right: when
## his right boot lands (the left one does at 0), secs}].
static func gaits(which: String) -> Array:
	if _gaits.is_empty():
		_gaits = {"": [], "walk_low": []}
		var lib := TrooperRig.anim_lib("limp")
		for n in lib.get_animation_list():
			var a := lib.get_animation(n)
			if a.has_meta("speed"):
				_gaits["walk_low" if String(n).begins_with("walk_low") else ""].append({"clip": "limp/" + n, "speed": a.get_meta("speed"), "right": a.get_meta("right"), "secs": a.length})
	return _gaits[which]


var _strode := false
var _roof := 2.2                 # metres over his boots
var _roof_t := 0.0
var _bows := 0.0
var _props := 0.0                # how far he has his back against a wall
var _slim := 0.0                 # ... how far he has got to it (SLIM)
var _tips := 0.0                 # ... and how far he leans over to it (radians)


# ================================================================ what he sees

var _look_t := 0.0
var _awake := 0.0                # seconds since one of them was last awake
var _unseen := 0.0
var _loosed := false             # with you: you have fired
var _gaze := Vector3.INF
var _gaze_t := 0.0
var _heard := Vector3.INF
var _heard_t := 0.0
var _idle_look := Vector3.INF
var _idle_t := 0.0
var _looks := Vector3.INF


## Has it noticed either of you?
static func knows(d: RunDroid) -> bool:
	return not (d as RunHunter).unaware() if d is RunHunter else d.awake()


func _danger() -> bool:
	return _awake < 1.5


func _senses(dt: float) -> void:
	_awake += dt
	if part.you.noise > 20.0:
		_loosed = true
	_look_t -= dt
	if _look_t > 0.0:
		return
	_look_t = 0.14
	var best: RunDroid = null
	var least := INF
	var eye := _fires_from()
	for d in part.droids:
		if not d.alive() or not knows(d):
			continue
		_awake = 0.0
		var far := d.pos.distance_to(pos)
		if far > SEES or not land.sees(eye, d.middle()):
			continue
		# (rather the one he's at, and one you don't stand before)
		far += (0.0 if d == foe else 3.0) + (0.0 if _past_you(eye, d.middle(), 0.42) else 8.0)
		if far >= least:
			continue
		least = far
		best = d
	# (one that has ducked: he keeps his pistol on that place for a while)
	_unseen = 0.0 if best != null else _unseen + 0.14
	if best != null or foe != null and (_unseen > COVERS or not foe.alive() or not knows(foe)):
		foe = best
	if _awake > QUIET:
		_loosed = false


## His eyes, where he fires from.
func _fires_from() -> Vector3:
	var at: Vector3 = stand.out if mode == STAYS and stand.has("out") else pos
	var high := 1.0 if low and not (mode == STAYS and bool(stand.get("low", false))) else 1.45
	return Vector3(at.x, pos.y + high, at.z)


func _may_fire() -> bool:
	if not armed:
		return false
	match fires:
		HOLDS:
			return false
		WITH_YOU:
			return _loosed
	return true


## What his head is turned to.
func _eyes(dt: float) -> void:
	_gaze_t -= dt
	_heard_t -= dt
	_idle_t -= dt
	var b := rig.body
	if b.aim_at != null:
		b.look_at = null
		return
	var to := Vector3.INF
	if _gaze_t > 0.0:
		to = _gaze
	elif not _tap.is_empty():
		to = pos + Vector3(sin(yaw), 0.0, cos(yaw)) * 1.5 + Vector3.UP * 1.45 if int(_tap.done) == 0 else part.you.head()
	elif foe != null and _danger():
		to = foe.middle()
	elif _heard_t > 0.0:
		to = _heard
	else:
		if _idle_t <= 0.0:
			_idle_t = _rng.randf_range(1.4, 4.2)
			var e := part.walk.eye()
			var r := _rng.randf()
			if r < 0.5:               # what you look at
				_idle_look = e.origin - e.basis.z * minf(9.0, float(land.meets(e.origin, -e.basis.z, 9.0).far))
			elif r < 0.68:            # you
				_idle_look = Vector3.INF
			else:                     # up and down the place
				var a := yaw + _rng.randf_range(-1.1, 1.1)
				_idle_look = pos + Vector3(sin(a) * 6.0, _rng.randf_range(0.5, 2.0), cos(a) * 6.0)
		to = _idle_look if _idle_look != Vector3.INF else part.you.head()
	if vel.length() > 1.0 and _gaze_t <= 0.0:
		# (on his way he looks where he's going)
		to = to.lerp(pos + vel.normalized() * 5.0 + Vector3.UP * 1.0, 0.6)
	_looks = to if _looks == Vector3.INF else _looks.lerp(to, 1.0 - exp(-7.0 * dt))
	b.look_at = _looks


# ================================================================ corners

## Droids round the next bend that don't know you're there: he stops by it,
## listens, and taps the wall once for each. True while he's at that.
func _listens(dt: float, far: float) -> bool:
	if not _tap.is_empty():
		return _tapping(dt)
	_listen_t -= dt
	if _listen_t > 0.0 or _danger() or far > 5.0 or land.ways == null:
		return false
	_listen_t = 0.5
	var ones := []
	for d in part.droids:
		if not d.alive() or knows(d) or _told.has(d) or d.pos.distance_to(pos) > 13.0 or land.sees(head(), d.middle()):
			continue
		var way := land.ways.path(_me(), _flat(d.pos))
		if way.size() < 2 or RunWays.long(way) > 13.0:
			continue
		# (the bend it's behind: right before him, or he goes on)
		var i := 1
		while i < way.size() - 1 and _free(_me(), way[i]):
			i += 1
		if way[i - 1].distance_to(_me()) < 2.6:
			ones.append(d)
	if ones.is_empty() or _wall_by(1.5).is_empty() or _by_charge():
		return false
	for d: RunDroid in ones:
		_told[d] = true
	taps(mini(ones.size(), 5))
	return true


const TAP := 0.46
const AHEAD := 0.34              # metres before him that he taps it

func _tapping(dt: float) -> bool:
	var w: Dictionary = _tap.wall
	if w.is_empty() or _danger():
		_tap = {}
		return false
	var out: Vector3 = w.out
	# (sideways to it, that shoulder nearer)
	var along := out.cross(Vector3.UP)
	var goal := _flat((_tap.hand as Vector3) - along * AHEAD + out * 0.50)
	var face := atan2(along.x, along.z)
	face = lerp_angle(face, atan2(-out.x, -out.z), 0.35)
	_steps(goal, face, dt)
	if _me().distance_to(goal) > 0.16 and float(_tap.t) < 0.0:
		return true
	_tap.t = float(_tap.t) + dt
	if float(_tap.t) >= TAP * (int(_tap.done) + 1) and int(_tap.done) < int(_tap.n):
		_tap.done = int(_tap.done) + 1
		Sfx.play_from("pipe_tap" if land is RunMine else "hit_ground", land, w.at, -9.0, 0.05, 1.5)
	if float(_tap.t) > TAP * int(_tap.n) + 0.9:
		_tap = {}
		return false
	var k := clampf((float(_tap.t) + 0.35) / 0.35, 0.0, 1.0) * (1.0 - smoothstep(TAP * int(_tap.n) + 0.12, TAP * int(_tap.n) + 0.45, float(_tap.t)))
	if k > 0.0:
		_butt_to(w, k)
	return true


## His pistol's butt against that wall: back from it, and at it.
func _butt_to(w: Dictionary, k: float) -> void:
	var out: Vector3 = w.out
	var beat := fposmod(float(_tap.t) / TAP, 1.0) if float(_tap.t) > 0.0 and int(_tap.done) < int(_tap.n) else 0.0
	var off := 0.10 * pow(sin(PI * pow(beat, 0.7)), 1.4) if int(_tap.done) < int(_tap.n) else 0.05
	var up := Vector3.UP
	var b := Basis(up.cross(out).normalized() * -1.0, out, -up).orthonormalized()
	if b.determinant() < 0.0:
		b.x = -b.x
	b = Basis(b.x, -0.25) * b
	var hand: Vector3 = _tap.hand
	var at := Vector3(hand.x, pos.y + (1.04 if not low else 0.68), hand.z)
	var butt := Vector3(0.0, -0.112, 0.078)
	_has_gun(Transform3D(b, at + out * off - b * butt), k)


# ---------------------------------------------------------------- his pistol, where a move wants it

var _led_from := Transform3D.IDENTITY
var _led := -9                   # the frame it was last led

## There (in the world), k of the way from where he had it.
func _has_gun(to: Transform3D, k: float) -> void:
	if rig.hold == null or rig.hold.guns.is_empty():
		return
	var g: GunHold.Held = rig.hold.guns[0]
	var now := Engine.get_process_frames()
	if now - _led > 2:
		_led_from = g.now
	_led = now
	var goal := rig.global_transform.affine_inverse() * to
	rig.hold.lead(0, _led_from.interpolate_with(goal, TrooperRig.ease(k)), {"r": 1.0})


# ================================================================ firing

var _gap := 1.0                  # until he aims again, or lets the next one go
var _burst := 0
var _on_him := 0.0               # how long he has had it on him
var _aim := Vector3.INF
var _loads := -1.0


func _fights(dt: float) -> void:
	_gap -= dt
	if _loads >= 0.0:
		_reloads(dt)
		return
	var may := _may_fire() and foe != null and foe.alive() and _tap.is_empty()
	if armed and left <= 0 or not _danger() and left < LOAD / 2 and _awake > 2.5 and mode != GOES:
		if _flat(vel).length() < 0.6:
			_loads = 0.0
			_down_it_goes()
			return
	if not may or mode == GOES or _flat(vel).length() > 1.1:
		if _gap < -0.5 or mode == GOES:
			_down_it_goes()
		return
	if rig.body.aim_at == null and _gap > 0.0:
		return
	if rig.body.aim_at == null:
		_burst = _rng.randi_range(2, 4)
		_on_him = 0.0
		_aim = foe.middle()
		_out = mode == STAYS
	_aim = _aim.lerp(foe.middle() + foe.vel * 0.05, 1.0 - exp(-8.0 * dt))
	rig.body.aim_at = land.global_transform * _aim
	if _out and _flat(stand.out).distance_to(_me()) > 0.14:
		return
	var on := rig.body.aim_w > 0.96 and absf(angle_difference(yaw, _to_foe())) < 0.7
	_on_him = _on_him + dt if on else 0.0
	if _on_him < 0.32 or _gap > 0.0:
		return
	if not _clear():
		_gap = 0.25
		return
	_fires_one()
	_burst -= 1
	left -= 1
	_gap = _rng.randf_range(0.42, 0.85)
	if _burst <= 0:
		_gap = _rng.randf_range(0.9, 1.9)
		_burst = _rng.randi_range(2, 4)
		if mode == STAYS and (bool(stand.get("low", false)) or _flat(stand.out).distance_to(_flat(stand.hide)) > 0.1):
			_down_it_goes()


func _to_foe() -> float:
	return atan2(_aim.x - pos.x, _aim.z - pos.z)


func _down_it_goes() -> void:
	rig.body.aim_at = null
	_out = false


func _lets_be() -> void:
	_down_it_goes()
	rig.body.look_at = null
	rig.body.stand_at = null
	rig.body.squat = 0.0
	rig.body.bows = 0.0
	_loads = -1.0
	_tap = {}
	_leans = false
	foe = null
	if _fresh != null:
		_fresh.visible = false
		_pack_in(true)


## Neither you nor a wall in the line of it.
func _clear() -> bool:
	var from := rig.muzzle()
	return _past_you(from, _aim, 0.42) and land.sees(from, foe.middle())


func _fires_one() -> void:
	var from := rig.muzzle()
	var d := foe
	var to := d.middle()
	var way := (to - from).normalized()
	rig.recoil()
	part._muzzle(from, way, RunPart.OURS, 0.85)
	part._glows(from + way * 0.3, RunPart.BLUE, 0.2)
	Sfx.play_from("blaster_pistol", land, from, -1.0, 0.05, 0.96)
	if not land is RunMine:
		for o in part.droids:
			if o.alive():
				o.hears(pos, 24.0)
	if _rng.randf() < HITS:
		var secs := part._bolt(from, to, RunPart.BLUE, "air")
		part._soon.append([part.clock + secs, func() -> void:
			if d.alive():
				part._strikes(to, way)
				d.hit(to, way, 1.0 if d is RunHunter else 2.0)])
		return
	# Past it, high or to a side.
	var side := way.cross(Vector3.UP).normalized()
	to += side * _rng.randf_range(0.28, 0.75) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.2, 0.55)
	way = (to - from).normalized()
	var m: Dictionary = land.meets(from, way, 40.0)
	var end: Vector3 = m.at
	var s := part._bolt(from, end, RunPart.BLUE, RunPart._ends(m.what))
	if m.what != "":
		part._soon.append([part.clock + s, func() -> void: part.mud(end, 10, 0.6)])
	if _rng.randf() < 0.5:
		d.whistled()


# ---------------------------------------------------------------- one hand, and a pack in his belt

var _pack: Node3D                # one that comes out of his pistol, to be shown by itself
var _fresh: Node3D               # ... and the fresh one, in the hand he can't lift

## The empty one drops out, the pistol goes down on the fresh one that the hand
## in the strap holds at his belt, and he knocks that home.
func _reloads(dt: float) -> void:
	var was := _loads
	_loads += dt
	var hips := rig.global_transform * rig.hips()
	var b := hips.basis.orthonormalized()
	# Three places for it: tipped before him, over his belt, down on it.
	var tips := _held(hips.origin + b * Vector3(-0.14, 0.20, 0.36), b, 24.0, -34.0)
	var over := _held(hips.origin + b * Vector3(-0.075, 0.235, 0.275), b, -4.0, 12.0)
	var on := _held(hips.origin + b * Vector3(-0.075, 0.150, 0.255), b, -4.0, 12.0)
	var at := tips
	var k := clampf(_loads / 0.34, 0.0, 1.0)
	if _loads > 0.62:
		at = tips.interpolate_with(over, TrooperRig.ease(_loads, 0.62, 1.05))
	if _loads > 1.05:
		at = over.interpolate_with(on, TrooperRig.ease(_loads, 1.05, 1.20))
	if _loads > 1.42:
		at = on.interpolate_with(over, TrooperRig.ease(_loads, 1.42, 1.70))
	if _loads > 1.70:
		k = 1.0 - smoothstep(1.70, 2.15, _loads)
	if k > 0.0 and _loads < 2.0:
		_has_gun(at, k)
	if _fresh != null:
		_fresh.visible = _loads > 0.30 and _loads < 1.18
		_fresh.global_transform = Transform3D(on.basis * Basis.from_scale(_fresh.get_meta("size")), on.origin)
	if was < 0.44 and _loads >= 0.44:
		_drops_pack()
		Sfx.play_from("rifle_check", land, pos + Vector3.UP, -12.0, 0.05, 1.2)
	if was < 1.18 and _loads >= 1.18:
		_pack_in(true)
		Sfx.play_from("gun_reload", land, pos + Vector3.UP, -8.0, 0.05, 1.15)
		rig.body.rock(-b.z, 0.25)
	if _loads >= RELOAD:
		_loads = -1.0
		left = LOAD
		_gap = 0.2


## The pistol by the middle of its grip, `up` degrees nose up, rolled over to
## the left by so many.
func _held(at: Vector3, b: Basis, up: float, roll: float) -> Transform3D:
	var lies := b * Basis(Vector3.UP, PI) * Basis.from_euler(Vector3(deg_to_rad(up), deg_to_rad(18.0), deg_to_rad(roll)))
	return Transform3D(lies, at - lies * (Guns.LIST.dc17_one.grip as Vector3))


## His pistol's pack comes off by itself (as Rook's do: RangeHands).
func _cuts_pack() -> void:
	var g := rig.hold.guns[0].node as Node3D
	_pack = RangeHands._part(g, RangeHands.GUNS.dc17.pack)
	_pack.set_meta("size", g.global_basis.get_scale())
	_fresh = _pack.duplicate()
	for n: Node3D in [_pack, _fresh]:
		n.visible = false
		n.top_level = true
		add_child(n)


func _pack_in(yes: bool) -> void:
	for n: Node3D in (rig.hold.guns[0].node as Node3D).find_children("Pack*", "MeshInstance3D", true, false):
		n.visible = yes


func _drops_pack() -> void:
	if _pack == null:
		return
	_pack_in(false)
	var n := _pack.duplicate() as Node3D
	n.top_level = false
	land.add_child(n)
	n.visible = true
	var g := rig.hold.guns[0].node as Node3D
	n.global_transform = g.global_transform
	var spin := Vector3(_rng.randf_range(-5, 5), _rng.randf_range(-3, 3), _rng.randf_range(-6, 6))
	var mid: Vector3 = (RangeHands.GUNS.dc17.pack as AABB).get_center()
	var tw := n.create_tween()
	var lies := pos.y + 0.02
	var state := {"v": vel + g.global_basis.orthonormalized() * Vector3(0.0, -0.9, 0.2), "down": false}
	tw.tween_method(func(_k: float) -> void:
		if state.down:
			return
		var dt := n.get_process_delta_time()
		state.v += Vector3.DOWN * 9.8 * dt
		var at := n.global_transform * mid + (state.v as Vector3) * dt
		n.global_basis = Basis.from_euler(spin * dt) * n.global_basis
		if at.y < lies:
			state.down = true
			at.y = lies
		n.global_position = at - n.global_basis * mid
		if state.down:
			Sfx.play_from("hit_metal", land, n.global_position, -20.0, 0.1, 1.5), 0.0, 1.0, 1.2)
	tw.tween_interval(20.0)
	tw.tween_callback(n.queue_free)


# ================================================================ fired at

## Does that one go for him, and not for you?
func draws(d: RunDroid) -> bool:
	if not here() or not _climb.is_empty() or _rises >= 0.0 or d.pos.distance_to(pos) > 26.0:
		return false
	# (from where it steps out to fire)
	var eye: Vector3 = (d.stand.get("out", d.pos) if d.mode == RunDroid.OUT else d.pos) + Vector3.UP * 1.42
	if not land.sees(eye, head()):
		return false
	return part.droids.find(d) % 3 == 1 or not land.sees(eye, part.you.head()) and _rng.randf() < 0.5


## A bolt of its, on its way to him.
func fired_at(d: RunDroid, from: Vector3) -> void:
	var at := chest()
	var way := (at - from).normalized()
	var far := from.distance_to(at)
	part._muzzle(from, way, RunPart.RED, 1.0)
	part._glows(from, RunPart.RED, 0.45)
	Sfx.play_from("blaster_light" if d.kind != "b2" else "blaster_b2", land, from, 0.0, 0.05)
	var seen := land.sees(from, at)
	var p := lerpf(0.30, 0.13, clampf((far - 3.0) / 12.0, 0.0, 1.0)) * (0.6 if low else 1.0) * (0.6 if vel.length() > 1.8 else 1.0)
	if not seen:
		p = p * 0.4 if land.sees(from, head()) else 0.0
	if _rng.randf() < p and _since > 0.9:
		var secs := part._bolt(from, at, RunPart.RED, "air")
		part._soon.append([part.clock + secs, func() -> void:
			if here() and chest().distance_to(at) < 0.7:
				hit(at, way, TAKES)])
		return
	var side := way.cross(Vector3.UP).normalized()
	var to := at + side * _rng.randf_range(0.35, 0.9) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.4, 0.6)
	way = (to - from).normalized()
	var m: Dictionary = land.meets(from, way, far + 16.0)
	var end: Vector3 = m.at
	var s := part._bolt(from, end, RunPart.RED, RunPart._ends(m.what))
	if m.what != "":
		part._soon.append([part.clock + s, func() -> void: part.mud(end, 14, 0.7)])
	part._past(from, end)
	if _rng.randf() < 0.5:
		rig.body.ducks = 0.35


var _since := 9.0                # seconds since the last one that hit him

func hit(at: Vector3, way: Vector3, much: float) -> void:
	if not here() or _rises >= 0.0:
		return
	hurt += much
	_since = 0.0
	part._strikes(at, way)
	Sfx.play_from("hit_armour", land, at, -4.0, 0.08)
	if hurt >= 1.0:
		_falls(way * 1.4)
		return
	rig.body.rock(Vector3(way.x, 0, way.z), 1.5)
	Voice.grunt("epsilon", "hurt", {"at": rig, "db": -4.0})
	if _loads < 0.0:
		_down_it_goes()
		_gap = maxf(_gap, 0.7)


## Something went off there.
func blasted(at: Vector3, big: float) -> void:
	if not here():
		return
	var far := at.distance_to(chest())
	if far < 2.2 * big and land.sees(at + Vector3.UP * 0.3, chest()):
		hit(chest(), (chest() - at).normalized(), lerpf(0.9, 0.3, clampf((far - 0.8) / 1.6, 0.0, 1.0)))
	elif far < 12.0:
		rig.body.ducks = 0.7


# ================================================================ down

const LIES := 0.05               # how far his back is off the ground as he lies (radians)
var rag: Ragdoll
var _limp := {}
var _down_t := 0.0
var _use := {}
var _asked := 0


func _falls(push: Vector3) -> void:
	falls += 1
	RunStory.put("epsilon_falls", falls)
	if _climb.is_empty():
		_before = mode if mode != GOES else STAYS
	else:
		rig.carry = ""
	_climb = {}
	body.gives_w = 0.0
	_lets_be()
	_aside = Vector2.INF
	helped = -1.0
	hurt = 1.0
	for d in part.droids:
		if d.foe == self:
			d.foe = part.you
	Voice.grunt("epsilon", "hurt", {"at": rig, "db": -2.0})
	part._note("epsilon down %d" % falls)
	mode = DOWN if falls < 2 else DEAD
	_down_t = 0.0
	_asked = 0
	rig.body.quiet()
	rag = Ragdoll.fall(rig, Vector3(push.x, 0.0, push.z), _floor, land.solids)
	rag.leans = 1.0              # (the leg that's no good goes first)
	rag.into = land
	rag.slides_off = true
	rag.landed.connect(func(at: Vector3, fast: float) -> void:
		Sfx.play_from("body_fall", land, at, clampf(-9.0 + fast * 2.5, -9.0, 1.0), 0.08)
		Sfx.play_from("armour_move", land, at, -6.0, 0.15, 0.9))
	if mode == DEAD:
		_is_dead()
	else:
		went_down.emit()


## The ground for his fall: a wall is so high that nothing of him goes over it.
func _floor(p: Vector2) -> float:
	var y := land.stands(p.x, p.y, pos.y)
	return y if land.keep_out(p, 0.03, pos.y).distance_to(p) < 0.004 else y + 2.4


## On his back, a hand on his side, for as long as he has.
func _lies(dt: float) -> void:
	_down_t += dt
	body.active = true
	if _limp.is_empty():
		if rag.still or _down_t > 3.0:
			rag.rest()
			_lies_back()
		return
	var turned := clampf((_down_t - float(_limp.since)) / 1.3, 0.0, 1.0)
	_limp.w = turned
	_limp.roll = float(_limp.roll0) * (1.0 - TrooperRig.ease(turned))
	_limp.sway = 0.35 * sin(_t * 0.7) * sin(_t * 0.23)
	body.looks = part.you.head() if part.you.pos.distance_to(pos) < 6.0 else Vector3.INF
	if _use.is_empty() and turned >= 1.0:
		_use = part.use(_limp.at + Vector3.UP * 0.35, "Help him up", _takes_hand, func() -> bool: return mode == DOWN and helped < 0.0 and part._throw < 0.0, 2.1)
	if helped >= 0.0:
		_helps(dt)
		return
	if _down_t > 3.2 and _asked == 0 or _down_t > 16.0 and _asked == 1:
		_asked += 1
		says("Rook?")
	if int(_down_t / 5.0) != int((_down_t - dt) / 5.0):
		Voice.grunt("epsilon", "effort", {"at": rig, "db": -12.0})
	if _down_t > BLEEDS:
		_bleeds_out()


func _lies_back() -> void:
	var flat := Vector3(1, 0, 1)
	var high := rig.bone_pos("pelvis").y
	var hips := rig.bone_pos("pelvis") * flat
	var to := rig.bone_pos("head") * flat - hips
	var fits := _room_to_lie(_flat(hips), atan2(to.x, to.z))
	hips = Vector3(fits[0].x, 0.0, fits[0].y)
	var a: float = fits[1]
	var way := Vector3(sin(a), 0, cos(a))
	hips.y = land.stands(hips.x, hips.z, high)
	var slope := clampf(atan2(land.stands(hips.x + way.x * 0.6, hips.z + way.z * 0.6, hips.y) - land.stands(hips.x - way.x * 0.6, hips.z - way.z * 0.6, hips.y), 1.2), -0.5, 0.5)
	var roll := rig.body.rolled(a)
	_limp = {"at": hips, "head": a, "w": 0.0, "lift": LIES, "slope": slope, "sway": 0.0, "roll": roll, "roll0": roll, "legs": 0.0, "since": _down_t}
	pos = hips
	rig.body.laid_out(_limp, 0.25)
	body.lying = 1.0


## The nearest place to that with no wall where his head, his hips and his
## boots come, and room for you at his good side: [his hips, the way his head lies].
func _room_to_lie(at: Vector2, a: float) -> Array:
	var best := [at, a]
	var least := INF
	for i: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
		var b := a + i * 0.16
		var w := Vector2(sin(b), cos(b))
		var right := Vector2(-w.y, w.x)
		for over: float in [0.0, 0.14, 0.28]:
			var p := at - right * over
			for n in 5:
				var off := Vector2.ZERO
				for e: Vector2 in [Vector2(0.80, 0.21), Vector2(0.45, 0.28), Vector2(0.0, 0.22), Vector2(-0.88, 0.14)]:
					var q := p + w * e.x
					off += land.keep_out(q, e.y, pos.y) - q
				p += off * 0.7
			var stuck := 0.0
			for e: Vector2 in [Vector2(0.80, 0.21), Vector2(0.0, 0.22), Vector2(-0.88, 0.14)]:
				var q := p + w * e.x
				stuck += land.keep_out(q, e.y, pos.y).distance_to(q)
			var by := p + w * 0.3 + right * 0.72
			var cost := p.distance_to(at) + absf(i) * 0.05 + stuck * 6.0 + land.keep_out(by, 0.24, pos.y).distance_to(by) * 1.5
			if cost < least:
				least = cost
				best = [p, b]
	return best


func _bleeds_out() -> void:
	mode = DEAD
	_limp.dead = true
	_limp.sway = 0.9
	body.looks = Vector3.INF
	_is_dead()


func _is_dead() -> void:
	ordered = ""
	_lamp_to = false
	_lamp_t = 0.3
	RunStory.epsilon_is("dead")
	part.uses.erase(_use)
	_use = {}
	_let_go_of_you()
	part._note("epsilon dead")
	died.emit()


# ---------------------------------------------------------------- your hand

var _rises := -1.0               # seconds into getting up
var _kneel := 0.0                # how far down you are by him
var _spot := Vector2.ZERO        # where, and from where you came there
var _came := Vector2.ZERO
var _leave := Vector2.ZERO       # ... and where to when you get up
var _secs := 0.55                # ... and how long it takes
var _by_him := -1.0              # you kneel by him: he's dead


func _takes_hand() -> void:
	helped = 0.0
	_goes_down_by(bone("r_upper"), 0.74)
	Sfx.play("armour_move", -13.0, 0.1)


## Where that bone of his is, as he lies.
func bone(which: String) -> Vector3:
	return body.seen.get(which, pos) if mode == LAID else rig.bone_pos(which)


## Down on a knee that far from there: beside him rather than on him, clear of
## the walls, and not far from where you stand.
func _goes_down_by(at: Vector3, far: float) -> void:
	_came = _you()
	var head := _flat(bone("head"))
	var feet := _flat((bone("l_foot") + bone("r_foot")) * 0.5)
	var c := _flat(at)
	var down := (feet - head).normalized()
	var side := _flat(bone("r_upper") - bone("l_upper")).slide(down).normalized()
	var best := (side * 0.9 + down * 0.43).normalized()
	var least := INF
	_spot = _came
	for i in 48:
		var near := far - 0.13 * (i / 16)
		var p := c + Vector2.from_angle(TAU * i / 16.0) * near
		var q := land.keep_out(p, 0.26, pos.y)
		if not _free(_came, q):
			continue
		var off := Geometry2D.get_closest_point_to_segment(q, head, feet).distance_to(q)
		var cost := q.distance_to(p) * 1.2 + maxf(0.0, 0.46 - off) * 4.0 + (far - near) * 0.5 + q.distance_to(_came) * 0.1 - 1.1 * best.dot((q - c).normalized())
		# (behind his head you'd be in his way as he comes up)
		cost += 2.5 * maxf(0.0, 0.10 - down.dot(q - head))
		if cost < least:
			least = cost
			_spot = q
	# (and up again a step away from him, or he'd stand in your arms)
	var away := _came - c
	_leave = _came
	if away.length() < 1.35:
		_leave = land.keep_out(c + (away.normalized() if away.length() > 0.1 else Vector2.RIGHT) * 1.35, HubWalk.BODY, pos.y)
		if not _free(_came, _leave):
			_leave = _came
	_secs = clampf(_came.distance_to(_spot) / 1.7, 0.5, 0.95)
	part.walk.held = true
	part.walk.vel = Vector3.ZERO
	part.hands.away = true


func _stands_up_again() -> void:
	part.walk.held = false
	part.hands.away = false


## You go down on a knee by him and give him your left hand. He takes it for as
## long as you hold on; and then he's up.
func _helps(dt: float) -> void:
	var holds := (bool(part._was.get("use", false)) or mode == LAID) and not part.busy()
	helped = helped + dt * (1.0 if _kneel >= 0.8 else 0.55) if holds else helped - dt * 2.4
	_down_t -= dt                    # (he doesn't slip away with your hand in his)
	if helped < 0.0 or part.busy():
		helped = -1.0
		_let_go_of_you()
		return
	_you_kneel(dt, 1.0)
	_clasps(TrooperRig.ease(clampf(helped / 0.55, 0.0, 1.0)), smoothstep(0.6, HELP, helped))
	_limp.lift = LIES + 0.42 * smoothstep(0.7, HELP, helped)
	if helped >= HELP:
		_comes_up()


## How far your eyes are down beside him, and on him.
func _you_kneel(dt: float, to: float) -> void:
	_kneel = move_toward(_kneel, to, dt / _secs)
	var k := TrooperRig.ease(_kneel)
	var w := part.walk
	if to < 0.5 and mode != DOWN:
		_came = _leave
	var p := _came.lerp(_spot, k)
	w.pos.x = p.x
	w.pos.z = p.y
	w.pos.y = lerpf(w.pos.y, land.stands(p.x, p.y, w.pos.y), 1.0 - exp(-10.0 * dt))
	w.tall = lerpf(HubWalk.EYE, 1.0, k)
	var at: Vector3 = rig.bone_pos("head").lerp(rig.bone_pos("chest"), 0.5) if mode == DEAD else (body.seen.get("head", pos) as Vector3).lerp(_clasp, 0.6)
	var d := at - w.eye().origin
	var soft := 1.0 - exp(-6.0 * dt)
	w.yaw = lerp_angle(w.yaw, atan2(-d.x, -d.z), soft)
	w.pitch = lerpf(w.pitch, atan2(d.y, Vector2(d.x, d.z).length()) + 0.12, soft)


const TILT := 0.6
var _clasp := Vector3.ZERO       # where the two hands are

## Your hand and his, one in the other: his from below, its palm up to you,
## yours over it. w: how far each has come; pull: and how far he is on his way up.
func _clasps(w: float, pull: float) -> void:
	var from: Vector3 = body.seen.get("r_upper", rig.bone_pos("r_upper"))
	var eye := part.walk.eye()
	var mine := eye * Vector3(-0.15, -0.30, -0.40)
	var axis := (mine - from).normalized()
	var far := mine.distance_to(from)
	var at := from + axis * clampf(far - 0.50, 0.30, 0.47)
	# (well over his chest: you may have to reach across him)
	var over: float = (body.seen.get("chest", from) as Vector3).y + 0.30 - at.y
	at = from + (at + Vector3.UP * maxf(0.06, over) * (1.0 - pull) - from).limit_length(0.49)
	_clasp = at
	# (yours a little to the left of his, so that you see both)
	var up := (Vector3.UP + eye.basis.y * 0.6).slide(axis).normalized().rotated(axis, 0.62)
	var side := axis.cross(up).normalized()
	# (your wrist bent up, or your own bracer would hide both hands from you)
	axis = axis.rotated(side, -TILT)
	up = up.rotated(side, -TILT)
	body.gives = [at - up * 0.015 - axis * 0.028, (axis + side * 0.22).normalized(), up, Vector3(-0.75, -0.6, 0.05), 0.66]
	body.gives_w = w
	part.hands.gives = [at + up * 0.015 + axis * 0.028, (-axis + side * 0.22).normalized(), -up, 0.70]
	part.hands.gives_w = w


func _let_go_of_you() -> void:
	helped = -1.0
	body.gives_w = 0.0
	part.hands.gives_w = 0.0
	if _kneel > 0.0:
		_stands_up_again()
	_kneel = 0.0


func _comes_up() -> void:
	var lay := rig.body.lies_as()
	_faces_up(float(_limp.head) + PI)
	if rag != null:
		rag.up_again()
		rag = null
	rig.body.limp = null
	_limp = {}
	part.uses.erase(_use)
	_use = {}
	helped = -1.0
	hurt = 0.4
	_since = 0.0
	vel = Vector3.ZERO
	_yaw_v = 0.0
	mode = _before
	body.lying = 0.0
	body.looks = Vector3.INF
	rig.gun_away = true
	rig.position = pos
	rig.rotation.y = yaw
	rig.drive("limp/stand", 1.0, 0.4)
	rig.gesture("rescue/pulled_up", 0.0, 1.25)
	rig.body.comes_from(lay, 0.8)
	_rises = 0.0
	Voice.grunt("epsilon", "relief", {"at": rig, "db": -6.0})
	Sfx.play_from("armour_move", land, pos + Vector3.UP * 0.5, -8.0, 0.1)
	part._note("epsilon up")
	up_again.emit()


## The way he sits up: over his boots, and as far round to you as he can. You
## go back that way with his hand in yours, he comes after it.
func _faces_up(feet: float) -> void:
	var to := _came - _me()
	var want := clampf(angle_difference(feet, atan2(to.x, to.y)), -0.9, 0.9)
	var least := INF
	yaw = feet
	_leave = _spot
	for i: int in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
		var a := feet + clampf(want + i * 0.3, -1.2, 1.2)
		var w := Vector2(sin(a), cos(a))
		var him := _me() + w * COMES
		if not _free(_me(), him):
			continue
		var walls := land.keep_out(him, WIDE, pos.y).distance_to(him) * 2.0 + absf(i) * 0.06
		# (far enough for your rifle to come up between you; or you stay where you are)
		for far: float in [2.0, 1.75, 1.5, 0.0]:
			var me := _me() + w * far
			var mine := land.keep_out(me, HubWalk.BODY, pos.y) if far > 0.0 else _spot
			if far > 0.0 and (not _free(_me(), me) or not _free(_spot, mine)):
				continue
			var cost := walls + (mine.distance_to(me) + (2.0 - far) * 0.5 if far > 0.0 else 3.0)
			if cost < least:
				least = cost
				yaw = a
				_leave = mine
	_came = _spot
	_secs = 1.2


const COMES := 0.76              # metres that clip brings him forward
const PULLED := 1.6              # seconds your hand is still in his
const BACKED := 2.1              # ... and until you have stepped back
const UP := 2.12

func _gets_up(dt: float) -> void:
	_rises += dt
	if _rises < BACKED:
		_kneel = move_toward(_kneel, 0.0, dt / _secs) if _rises > 0.1 else 1.0
		_you_go_back(dt)
	elif part.walk.held:
		_kneel = 0.0
		part.walk.held = false
	if _rises < PULLED:
		_clasps(1.0 - smoothstep(PULLED - 0.32, PULLED, _rises), clampf(_rises / 0.8, 0.0, 1.0))
	elif part.hands.away:
		body.gives_w = 0.0
		part.hands.gives_w = 0.0
		part.hands.away = false
	if _rises >= UP:
		_on_his_feet()
		return
	rig.body.look_at = part.you.head()
	_place(dt)
	var off := _comes_to() - _flat(rig.bone_pos("pelvis"))
	rig.position += Vector3(off.x, 0.0, off.y)


## Where that clip has brought his hips by now. Bit by bit from where he lay: a
## wall in his way stops him.
func _comes_to() -> Vector2:
	var p := _me()
	var bit := (_flat(rig.bone_pos("pelvis")) - p) / 8.0
	for i in 8:
		p = land.keep_out(p + bit, WIDE, pos.y)
	return p


## Up from your knee and back, your eyes on him: no further than your arm goes
## while he has your hand, and then a step more.
func _you_go_back(dt: float) -> void:
	var k := TrooperRig.ease(1.0 - _kneel)
	var w := part.walk
	var p := _spot.lerp(_leave, 0.55 * k + 0.45 * TrooperRig.ease(_rises, PULLED - 0.2, BACKED))
	w.pos = Vector3(p.x, lerpf(w.pos.y, land.stands(p.x, p.y, w.pos.y), 1.0 - exp(-10.0 * dt)), p.y)
	w.tall = lerpf(1.0, HubWalk.EYE, k)
	var d := (body.seen.get("head", pos) as Vector3).lerp(_clasp, 0.6 * body.gives_w) - w.eye().origin
	var soft := 1.0 - exp(-7.0 * dt)
	w.yaw = lerp_angle(w.yaw, atan2(-d.x, -d.z), soft)
	w.pitch = lerpf(w.pitch, atan2(d.y, Vector2(d.x, d.z).length()), soft)


## That clip leaves him a step further on: from here he goes on by himself.
func _on_his_feet() -> void:
	var lay := rig.body.lies_as()
	rig.position = pos
	var p := _comes_to()
	yaw += rig.body.chest_yaw()
	pos = Vector3(p.x, land.stands(p.x, p.y, pos.y), p.y)
	rig.position = pos
	rig.rotation.y = yaw
	rig.end_gesture()
	rig.drive("limp/stand", 1.0, 0.0)
	rig.body.comes_from(lay, 0.6)
	rig.gun_away = not armed
	_rises = -1.0
	_trail_anew()
	if mode == STAYS and stand.is_empty():
		mode = FOLLOWS
	elif mode == STAYS and _flat(stand.hide).distance_to(_me()) > 1.0:      # (he had only been on his way there)
		mode = GOES
		_way.clear()
		_way_t = 0.0
		_stuck = 0.0
	if _then_up.is_valid():
		var do := _then_up
		_then_up = Callable()
		do.call()


# ---------------------------------------------------------------- under his roof

var armed := true                ## he has that pistol
var listens := true              ## Rook may tell him what to do
var _then_up := Callable()


## On his back where the roof came down, his head that way (degrees), nothing
## in his hands and nothing on that arm yet.
func lies_there(at: Vector3, head: float) -> void:
	turns_up(at, head)
	mode = LAID
	armed = false
	body.wrapped(false, false)
	rig.gun_away = true
	_limp = {"at": pos, "head": deg_to_rad(head), "w": 1.0, "lift": LIES, "slope": 0.0, "sway": 0.0, "roll": 0.0, "roll0": 0.0, "legs": 0.0, "since": 0.0}
	rig.body.laid_out(_limp, 0.0)
	body.lying = 1.0


func _waits_there(dt: float) -> void:
	body.active = true
	_limp.sway = 0.35 * sin(_t * 0.7) * sin(_t * 0.23)
	body.looks = part.you.head() if part.you.pos.distance_to(pos) < 6.0 else Vector3.INF
	if helped >= 0.0:
		_helps(dt)
	elif _then_up.is_valid() and not part.busy():
		_before = FOLLOWS
		_takes_hand()


## That arm is tied up, and in a strap round his neck.
func is_bound(strap := true) -> void:
	body.wrapped(true, strap)


## You give him your hand, and he's up; then this happens.
func gets_up(then: Callable) -> void:
	_then_up = then


## He picks up a pistol.
func takes_pistol() -> void:
	if armed or not here():
		return
	armed = true
	rig.gun_away = false
	Sfx.play_from("switches", land, chest(), -10.0, 0.05, 0.8)


## You have both hands full: he looks out for the two of you, and stays put.
func keeps_watch(yes: bool) -> void:
	_guards = yes
	if not yes:
		return
	var most := 0.0
	_guard_yaw = yaw
	for i in 12:
		var a := TAU * i / 12.0
		var way := Vector3(sin(a), 0.0, cos(a))
		var far := float(land.meets(pos + Vector3.UP * 1.1, way, 14.0).far) * (1.0 - 0.7 * maxf(0.0, _flat(way).dot((_you() - _me()).normalized())))
		if far > most:
			most = far
			_guard_yaw = a


var _guards := false
var _guard_yaw := 0.0


## He's dead. You can go down by him; there is nothing to say.
func _kneels(dt: float) -> void:
	body.active = true
	_down_t += dt
	if rag != null and _use.is_empty() and (rag.still or _down_t > 4.0):
		_use = part.use(rag.middle() + Vector3.UP * 0.2, "", func() -> void:
			_by_him = 0.0
			_goes_down_by(rig.bone_pos("chest"), 0.72), func() -> bool: return _by_him < 0.0, 2.1)
	if _by_him < 0.0:
		return
	_by_him += dt
	_you_kneel(dt, 1.0 if _by_him < 3.4 else 0.0)
	if _by_him > 4.0 or part.busy():
		_by_him = -1.0
		_kneel = 0.0
		_stands_up_again()


# ================================================================ his lamp

var _lamp := {}                  # {light, glass}
var _yours := false              # ... and yours, last time he looked
var _lamp_to := false
var _lamp_t := 0.0
var _lamp_k := 0.0


## On with yours, a moment later, and off with it.
func lamp_on(yes: bool) -> void:
	if yes == _lamp_to:
		return
	_lamp_to = yes
	_lamp_t = LAMP_LATE if yes else 0.12
	_has_lamp()


func _has_lamp() -> void:
	if _lamp.is_empty():
		_lamp = body.lamp()


func _shines(dt: float) -> void:
	if part.lamp.there:              # (there was one for each of you)
		_has_lamp()
		if part.lamp.on != _yours:
			_yours = part.lamp.on
			if mode != DEAD:
				lamp_on(_yours)
	if _lamp.is_empty():
		return
	if _lamp_t > 0.0:
		_lamp_t -= dt
		if _lamp_t <= 0.0 and mode != DEAD:
			Sfx.play_from("switches", land, head(), -14.0, 0.05, 1.4)
		return
	_lamp_k = move_toward(_lamp_k, 1.0 if _lamp_to else 0.0, dt / 0.09)
	var l: SpotLight3D = _lamp.light
	l.light_energy = RunMateBody.POWER * _lamp_k
	l.visible = _lamp_k > 0.0
	(_lamp.star as Node3D).visible = l.visible
	(_lamp.glass as StandardMaterial3D).albedo_color = Color(0.10, 0.10, 0.09).lerp(RunLamp.COL * 1.3, _lamp_k)
