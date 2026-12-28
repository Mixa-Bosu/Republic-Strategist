class_name SoiClimb
extends VetPart
## Team A at the top (Soi's story): up out of the cloud on the outside of the
## tower, two droids to shoot, four charges on the array, and off the end of a
## gantry with a running jump onto the gunship that comes up beside it. From
## her door you set the charges off (SoiBlast).
##
## All of it can be done by one man (Casper, Dec 28: "if you get to the top with
## just one clone you can still complete the mission"): the other shoots with
## you if he is up there by then, sets charges of his own, and never stands
## between you and the next thing.
##
##   begin({"team": [soldier]})       or two of them
##   over({"how": "won"})             nobody can lose up here
##
## W and S: up and down a ladder, Shift: faster. Otherwise as in SoiSneak.

const START := 12                ## the rung you are on when it begins, and the other man's
const START_MATE := 4
const APART := 2.95              ## metres he stays under you
const POINT := 1.15              ## metres off a place to use it
## Where the two droids stand and what they look at (x, z, yaw).
const POSTS := [["gap", Vector2(0.9, 1.5), 0.0], ["west", Vector2(-5.9, 0.9), 270.0]]
const SHIP_AT := Vector3(3.8, SoiTowerPlace.DECK + 1.1, SoiTowerPlace.OUT + 2.75)
const AIMS := 0.34               ## seconds from the word to the shot
const COMES := 7.0               ## seconds she takes to come up

const SoiTowerPlace := preload("res://scripts/live/places/soi_tower.gd")

var team: Array = []
var left := 0                    ## how many went down in front of the tower
var you: SoiMan
var mate: SoiMate
var watches: Array[SoiWatch] = []
var ways: SoiWays
var eye := VetRunCam.new()
var pad := Callable()            ## a test plays: see SoiSneak
var clock := 0.0
var stage := "up"                ## up, ring, up2, deck, out, jump, away, blown
var set_ := 0                    ## charges set
var log_: Array = []
var fx: BattleFx
var ship: Node3D
var _ship_t := -1.0
var _busy := true
var _said := {}
var _use := false
var _use_was := false
var _low_was := false
var _run := false
var _near := {}
var _mine := {}                  # a charge's place -> who is at it
var _shots: Array = []           # who has his rifle on what: [man, droid, how long, when he fires]
var _bolts := {}                 # a droid that has seen you -> until it fires again
var _aim: SoiWatch               # what you would shoot
var _blast: SoiBlast
var _back := 0.0                 # how much further off the camera is, on a ladder
var _stood := 0.0                # how long you have been in his way
var _t := 0.0                    # since the jump began, or the last cut
var _wind := 0.0
var _cut := 0.0
var _blow_at := -1.0


func begin(what := {}) -> void:
	super(what)
	set_up("soi_tower")
	team = (what.get("team", []) as Array).slice(0, 2)
	left = int(what.get("left", 0))
	if team.is_empty():
		team = [{"id": "nobody", "rank": "private", "name": "Trooper"}]
	fx = BattleFx.new()
	fx.dust = Color("9aa0ae")
	place.add_child(fx)
	var men := []
	for i in team.size():
		var r := SoiMan.rig_of(team[i])
		place.add_child(r)
		var m := SoiMan.new()
		m.setup(r, place, place.solids_ring, place.marks.ladder)
		m.walk.boxes = place.plan_ring
		m.level = place.RING
		m.runs_as(String(team[i].get("cast", "")), str(team[i].get("id", i)), men[0].style if i == 1 else "")
		m.on_step = _step.bind(i)
		m.on_rung = _rung.bind(i)
		m.climb({"at": place.FOOT, "out": Vector3(0, 0, 1), "top": place.TOP_1, "from": START if i == 0 else START_MATE, "low": 2, "done": _off_ladder.bind(i)})
		men.append(m)
	you = men[0]
	you.wears_key()
	you.pace = maxf(you.pace, 1.0)
	ways = SoiWays.new().setup(place.solids_ring, Rect2(-5, -9, 10, 10), 0.34)
	if men.size() > 1:
		mate = SoiMate.new().setup(men[1], you, ways)
		mate.calm = true
	for e in POSTS:
		var w := SoiWatch.new()
		w.setup("b1", "snow")
		w.tag = e[0]
		place.add_child(w)
		w.floor_at = func(_p: Vector2) -> float: return place.DECK
		w.round_of([{"at": Vector3(e[1].x, place.DECK, e[1].y), "wait": 0.0, "look": e[2]}], false)
		w.position.y = place.DECK
		w.ears = 0.25                    # (in this wind)
		w.sees = _clear
		w.whom = _whom
		w.route = func(a: Vector3, b: Vector3) -> Array: return ways.way(a, b)      # (round the dish's base)
		w.alarm.connect(func(who: SoiWatch, _at: Vector3): _seen_by(who))
		watches.append(w)
	eye.setup(cam, place.solids)
	eye.yaw = deg_to_rad(-14.0)
	eye.pitch = 0.16
	for i in 24:
		for m in men:
			m.tick(1.0 / 30.0)
	eye.snap(you)
	_look_from(0.0)
	var mark := SoiEyes.new()
	mark.cam = cam
	mark.rows = func() -> Array:
		return [{"at": _aim.global_position + Vector3.UP * 0.95 if _aim != null else Vector3.ZERO, "k": 1.0 if stage == "deck" and _aim != null and not _aim.is_off() else 0.0, "aim": true}]
	hud.add_child(mark)
	hud.move_child(mark, 0)
	hud.goals([["Climb the tower", false]])
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(1.6)
	_busy = false


func skip() -> void:
	_end({"how": "won"})


func _end(res: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finish(res)


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		eye.turn((e as InputEventMouseMotion).relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _hand() -> Vector2:
	var low := false
	var use := false
	var move := Vector2.ZERO
	if pad.is_valid():
		var h: Dictionary = pad.call()
		eye.turn(h.get("turn", Vector2.ZERO))
		if h.has("yaw"):
			eye.yaw = float(h.yaw)
		you.crouched = bool(h.get("low", you.crouched))
		_run = bool(h.get("run", false))
		use = bool(h.get("use", false))
		move = h.get("move", Vector2.ZERO)
	else:
		low = Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
		if low and not _low_was:
			you.crouched = not you.crouched
		_low_was = low
		_run = Input.is_key_pressed(KEY_SHIFT)
		use = Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		move = VetDash.keys()
	_use = use and not _use_was
	_use_was = use
	return move


# ================================================================ a frame

## (the gunship that comes for you, and what the array does when it goes)
func later() -> Array:
	return super() + SoiBlast.looks() + [CineLaat.gunship([], false)]


func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	var h := _hand() if not _busy else Vector2.ZERO
	if stage in ["jump", "away", "blown"]:
		_scene(dt)
		place.tick(dt)
		return
	if you.mode == SoiMan.CLIMB:
		you.want = Vector3.ZERO
		you.sprint = _run
		# (a gust presses him to the rungs)
		you.rise = h.y * lerpf(1.0, 0.45, place.gust)
	else:
		you.want = eye.flat(h) if not _busy and not you.busy() else Vector3.ZERO
		you.sprint = _run and you.want.length() > 0.1
		if you.sprint:
			you.crouched = false
		if not _shots.is_empty() and _shots.any(func(e): return e[0] == you and float(e[2]) < float(e[3]) + 0.12):
			you.want = Vector3.ZERO        # (he stands still for it)
		elif _stood > 0.35 and h == Vector2.ZERO and not you.busy():
			you.want = _room_for * 0.6     # (out of the other one's way, off the top of the ladder)
		if not you.busy():
			you.look = you.pos + Vector3.UP * 1.4 + eye.ahead() * 8.0
	_things()
	you.tick(dt)
	_the_other(dt)
	for w in watches:
		if you.pos.y > place.RING + 3.0:
			w.tick(dt)
	_where()
	_shoot_on(dt)
	_they_fire(dt)
	_ship(dt)
	place.tick(dt)
	_screen()
	eye.shake = _shaken()
	eye.close = move_toward(eye.close, 1.0 if stage == "deck" and _aim != null and you.want.length() < 0.2 else 0.0, dt * 2.2)
	eye.tick(you, dt)
	_look_from(dt)


## On a ladder the camera stands off further, and never goes in through the
## deck he is climbing to.
func _look_from(dt: float) -> void:
	var on := you.mode == SoiMan.CLIMB
	_back = lerpf(_back, 1.5 if on and you.job.get("stage", "") != "off" else 0.0, 1.0 - exp(-2.2 * dt)) if dt > 0.0 else 1.5
	var c := cam.global_position
	var b := c - eye.ahead() * _back
	var hit: Dictionary = place.solids.ray(c, b, 0.17)
	cam.global_position = c.lerp(b, 1.0 if hit.is_empty() else maxf(0.0, float(hit.t)))
	if mate == null:
		return
	var m := mate.man.pos
	var o := cam.global_position
	mate.man.rig.visible = Vector2(o.x - m.x, o.z - m.z).length() > 0.8 or o.y > m.y + 2.1 or o.y < m.y - 0.3


func _shaken() -> Transform3D:
	var k: float = place.gust * (0.0032 if you.mode == SoiMan.CLIMB else 0.0014) + fx.shake * 0.02
	return Transform3D(Basis.from_euler(Vector3(sin(clock * 11.3) + sin(clock * 17.9), sin(clock * 9.7) + sin(clock * 21.1), sin(clock * 7.1)) * k * 0.6), Vector3.ZERO)


func _step(at: Vector3, speed: float, who: int) -> void:
	Sfx.play_from("step_deck", place, at, (-20.0 if you.is_low() else -11.0) + minf(speed, 5.0) - (4.0 if who == 1 else 0.0), 0.1, 0.96)


func _rung(at: Vector3, who: int) -> void:
	Sfx.play_from("step_deck", place, at, -15.0 if who == 0 else -21.0, 0.12, 1.35)
	if randf() < 0.4:
		Sfx.play_from("armour_move", place, at + Vector3.UP, -20.0, 0.15, 1.1)


# ================================================================ up

## Somebody steps off at the top of a ladder.
func _off_ladder(who: int) -> void:
	var m: SoiMan = you if who == 0 else mate.man
	var high: bool = m.pos.y > place.DECK - 1.0
	m.solids = place.solids_deck if high else place.solids_ring
	m.walk.boxes = place.plan_deck if high else place.plan_ring
	m.level = place.DECK if high else place.RING
	m.free_for = 9.0
	_note("%s off at %.1f" % ["you" if who == 0 else "mate", m.pos.y])
	if who == 0:
		stage = "deck" if high else "ring"
		if mate != null:
			mate.trail = [you.pos]
		_goals()
		if high:
			ways = SoiWays.new().setup(place.solids_deck, Rect2(-10, -12, 19, 22), 0.34)
	elif high:
		mate.ways = ways


func _up(m: SoiMan, who: int) -> void:
	m.level = null
	m.climb({"at": place.UP_2, "out": Vector3(1, 0, 0), "top": place.TOP_2, "from": 0, "low": 1, "done": _off_ladder.bind(who)})


## Another ladder under him, him under you; and what he does up there.
var _room_for := Vector3.ZERO

func _the_other(dt: float) -> void:
	if mate == null:
		return
	var m := mate.man
	if m.mode == SoiMan.CLIMB:
		var room := you.pos.y - m.pos.y if you.mode == SoiMan.CLIMB else 99.0
		var off_at: Vector3 = m.job.at - (m.job.out as Vector3) * SoiMan.OFF_IN
		if you.mode != SoiMan.CLIMB and you.pos.y - m.pos.y < 2.6 and SoiMate._flat(you.pos, off_at) < 0.9:
			# (you stand where he would step off: he waits a moment, and you make room)
			room = 0.0 if m.on_ladder() and you.pos.y - m.pos.y > 0.3 else room
			_stood += dt
			_room_for = (you.pos - off_at) * Vector3(1, 0, 1)
			_room_for = (_room_for.normalized() - (m.job.out as Vector3)).normalized() if _room_for.length() > 0.1 else -(m.job.out as Vector3)
			if _stood > 2.5:
				_say("move%d" % int(m.pos.y > place.RING), "Move up a bit. I'm still on the ladder.")
		else:
			_stood = 0.0
		m.rise = 1.0 if room > APART + 0.35 or m.rise > 0.0 and room > APART else 0.0
		m.sprint = room > APART + 1.6
		m.tick(dt)
		return
	_stood = 0.0
	if m.pos.y < place.DECK - 1.0:
		if you.pos.y < place.DECK - 1.0 and you.mode != SoiMan.CLIMB:
			mate.wait_at = null
			mate.tick(dt)
			return
		# You are on your way up the second: he comes when there's room.
		var foot: Vector3 = place.marks.up.origin
		mate.wait_at = foot + Vector3(0, 0, 1.15)
		if (you.pos.y > place.RING + APART + 0.3) and SoiMate._flat(m.pos, mate.wait_at) < 0.5 and not m.busy():
			mate.wait_at = null
			_up(m, 1)
		mate.tick(dt)
		return
	_at_the_top(m, dt)


# ================================================================ the two droids

func _off_count() -> int:
	return watches.filter(func(w): return w.is_off()).size()


func _up_here(m: SoiMan) -> bool:
	return m.pos.y > place.DECK - 0.5 and m.mode != SoiMan.CLIMB


func _alive() -> Array:
	return watches.filter(func(w): return not w.is_off())


const STANDS := [Vector2(1.2, -2.0), Vector2(-0.3, -1.7), Vector2(-1.9, -1.4), Vector2(3.6, -1.6), Vector2(3.8, -0.2), Vector2(4.4, -3.6)]
var _stands := Vector2(1.2, -2.0)
var _stands_in := 0.0

## What speaks against him standing there: too near you (you'd turn the picture
## right through him), in your line, no line of his own, behind your back, far.
func _how_bad(c: Vector2, m: SoiMan, his: SoiWatch) -> float:
	var p := Vector3(c.x, place.DECK, c.y)
	var bad := SoiMate._flat(p, m.pos) * 0.35
	bad += maxf(0.0, 2.6 - SoiMate._flat(p, you.pos)) * 6.0
	if (p - you.pos).dot(eye.ahead()) < 0.3:
		bad += 2.0
	if _aim != null:
		var on := Geometry2D.get_closest_point_to_segment(c, Vector2(you.pos.x, you.pos.z), Vector2(_aim.global_position.x, _aim.global_position.z))
		bad += 5.0 if on.distance_to(c) < 0.8 else 0.0
	if not place.solids_deck.ray(p + Vector3.UP * 1.5, his.global_position + Vector3.UP * 1.3).is_empty():
		bad += 5.0
	return bad


func _at_the_top(m: SoiMan, dt: float) -> void:
	if _shots.any(func(e): return e[0] == m and float(e[2]) < float(e[3]) + 0.12):
		# (he stands still for it, and turns to it)
		m.want = Vector3.ZERO
		m.turn_to = m.foe
		m.tick(dt)
		return
	if _off_count() < 2:
		# He stands a few steps to the side of you, his rifle on the one you haven't
		# got yours on.
		var his := _alive().filter(func(w): return w != _aim)
		var w: SoiWatch = his[0] if not his.is_empty() else _alive()[0]
		_stands_in -= dt
		if _stands_in <= 0.0:
			_stands_in = 0.6
			var now := _how_bad(_stands, m, w)
			for c: Vector2 in STANDS:
				var bad := _how_bad(c, m, w)
				if bad < now - 1.2:
					now = bad
					_stands = c
		mate.wait_at = Vector3(_stands.x, place.DECK, _stands.y)
		mate.tick(dt)
		if m.want.length() < 0.1:
			m.turn_to = w.global_position
			m.foe = w.global_position + Vector3.UP * 1.3
			_say("two", "Two of them, and one key. I'll shoot when you do.")
		return
	# Then he sets charges of his own.
	if not _shots.any(func(e): return e[0] == m):
		m.foe = null
	if m.busy():
		mate.tick(dt)
		return
	if set_ + _mine.size() < place.points.size() or _mine.values().has("mate"):
		var p := _his_point()
		if p >= 0:
			var at := _stand_at(p)
			m.crouched = false
			mate.wait_at = at
			if SoiMate._flat(m.pos, at) < 0.75 and m.want.length() < 0.35:
				mate.wait_at = null
				_plant(m, p, "mate")
			mate.tick(dt)
			return
	m.crouched = false
	mate.wait_at = place.marks.gantry.origin + Vector3(-1.6, 0, -0.7)
	mate.tick(dt)
	if m.want.length() < 0.1:
		m.turn_to = place.marks.edge.origin + Vector3(0.0, 0, 9.0)


## The one ahead of you, if nothing stands between.
func _aimed() -> SoiWatch:
	var best: SoiWatch
	var least := 58.0
	for w: SoiWatch in _alive():
		var d := w.global_position - you.pos
		var off := absf(rad_to_deg(angle_difference(atan2(d.x, d.z), atan2(eye.ahead().x, eye.ahead().z))))
		if w.state == SoiWatch.SEEN:
			off *= 0.5
		if off < least and _open_to(you, w):
			least = off
			best = w
	return best


## Nothing between him and it. (What it stands up against, or in, is no cover
## to it: nobody may ever be left with a droid he can't shoot.)
func _open_to(m: SoiMan, w: SoiWatch) -> bool:
	var a := m.chest() + Vector3.UP * 0.2
	var b := w.global_position + Vector3.UP * 1.3
	var hit: Dictionary = place.solids_deck.ray(a, b)
	return hit.is_empty() or a.lerp(b, float(hit.t)).distance_to(b) < 0.75


## Your shot, and his with it if he's up here.
func _shoot(w: SoiWatch) -> void:
	hud.hush()
	_puts_down(you, w, AIMS)
	for o: SoiWatch in _alive():
		if o == w:
			continue
		if mate != null and _up_here(mate.man) and not mate.man.busy():
			_puts_down(mate.man, o, AIMS + 0.22)
		else:
			o.hears(you.pos)


func _puts_down(m: SoiMan, w: SoiWatch, at: float) -> void:
	for e in _shots:
		if e[1] == w:
			if m != you or e[0] == you or float(e[2]) >= float(e[3]):
				return
			# (he was about to: you are quicker, and he takes the other one)
			(e[0] as SoiMan).foe = null
			(e[0] as SoiMan).turn_to = null
			_shots.erase(e)
			break
	m.crouched = false
	_shots.append([m, w, 0.0, at])


func _shoot_on(dt: float) -> void:
	for e in _shots.duplicate():
		var m: SoiMan = e[0]
		var w: SoiWatch = e[1]
		var was: float = e[2]
		e[2] = was + dt
		var b := w.global_position + Vector3.UP * 1.3
		if was < float(e[3]):
			m.foe = b
			m.turn_to = w.global_position
			# (not over his shoulder: he has to have turned to it)
			if e[2] >= float(e[3]) and absf(angle_difference(m.yaw, atan2(b.x - m.pos.x, b.z - m.pos.z))) > 0.5 and float(e[3]) < 1.4:
				e[3] = float(e[3]) + 0.08
			elif e[2] >= float(e[3]):
				m.fire(fx)
				_hit(w, m)
		elif e[2] > float(e[3]) + 0.75:
			m.foe = null
			m.turn_to = null
			_shots.erase(e)


## It goes down where it stands.
func _hit(w: SoiWatch, m: SoiMan) -> void:
	var b := w.global_position + Vector3.UP * 1.3
	await get_tree().create_timer(m.pos.distance_to(b) / 62.0).timeout
	if ended or w.is_off():
		return
	fx.sparks(b, (m.pos - w.global_position).normalized(), 24, Color(1.0, 0.8, 0.5), 1.2)
	fx.flash(b, Color(1.0, 0.7, 0.4), 2.0, 3.0, 0.15)
	Sfx.play_from("droid_break", place, b, -3.0, 0.1)
	w.breaks("death_front_head" if absf(rad_to_deg(angle_difference(w.yaw, atan2(m.pos.x - b.x, m.pos.z - b.z)))) < 90.0 else "death_back")
	_note("%s down, by %s" % [w.tag, "you" if m == you else "mate"])
	_goals()
	if _off_count() == 2:
		_say("clear", "Both down. Four charges, four corners. I'll start over here.")


## One of them has turned round after all.
func _seen_by(w: SoiWatch) -> void:
	if w.is_off() or _bolts.has(w):
		return
	_note("seen by " + w.tag)
	_bolts[w] = 0.7
	if mate != null and _up_here(mate.man) and not mate.man.busy():
		_say("loud", "So much for quiet.")
		_puts_down(mate.man, w, 0.75)


## ... and fires. It doesn't hit much.
func _they_fire(dt: float) -> void:
	for w: SoiWatch in _bolts.keys():
		if w.is_off():
			_bolts.erase(w)
			continue
		w.spot = you.chest()
		_bolts[w] = float(_bolts[w]) - dt
		if _bolts[w] > 0.0:
			continue
		_bolts[w] = randf_range(0.8, 1.5)
		var a := w.rig.muzzle()
		var side := Vector3(randf_range(0.5, 1.1) * (1.0 if randf() < 0.5 else -1.0), randf_range(-0.2, 0.6), 0.0)
		var b := you.chest() + (eye.right() * side.x) + Vector3.UP * side.y
		var end := a + (b - a).normalized() * (a.distance_to(b) + 14.0)
		var h: Dictionary = place.solids_deck.ray(a, end)
		if not h.is_empty():
			end = a.lerp(end, float(h.t))
		w.rig.recoil()
		SoiKit.bolt(place, a, end, Color("ff3a20"))
		Sfx.play_from("blaster_light", place, a, -3.0, 0.1)


func _whom() -> Array:
	if _busy or you.pos.y < place.DECK - 0.6:
		return []
	return [{"at": you.chest(), "head": you.head_at(), "low": you.is_low(), "noise": you.noise(), "shows": 0.7}]


func _clear(a: Vector3, b: Vector3) -> bool:
	return place.solids_deck.ray(a, b).is_empty()


# ================================================================ the charges

func _stand_at(i: int) -> Vector3:
	var p: Dictionary = place.points[i]
	var at: Vector3 = p.at + p.out * 0.66
	return Vector3(at.x, place.DECK, at.z)


func _his_point() -> int:
	for i in place.points.size():
		if _mine.get(i, "") == "mate":
			return i
	var best := -1
	var least := 99.0
	for i in place.points.size():
		if place.points[i].done or _mine.has(i) or SoiMate._flat(you.pos, _stand_at(i)) < 2.4:
			continue
		var d := SoiMate._flat(mate.man.pos, _stand_at(i))
		if d < least:
			least = d
			best = i
	if best >= 0:
		_mine[best] = "mate"
	return best


func _plant(m: SoiMan, i: int, who: String) -> void:
	var p: Dictionary = place.points[i]
	_mine[i] = who
	var c := SoiKit.charge()
	place.array.add_child(c)
	p["charge"] = c
	var at: Vector3 = p.at
	var out: Vector3 = p.out
	m.work({"at": _stand_at(i), "face": at, "point": at + out * 0.06, "secs": 2.1 if who == "you" else 3.6, "kneel": true, "thing": c, "down": Transform3D(Basis.looking_at(-out, Vector3.UP), at),
		"done": func():
			p.done = true
			_mine.erase(i)
			set_ += 1
			_note("charge %d by %s" % [set_, who])
			Sfx.play_from("charge_set", place, at, -6.0)
			_goals()
			if set_ == 2:
				_say("half", "You ever been this high without a ship round you?")
			if set_ == place.points.size():
				_all_set()})
	Sfx.play_from("grenade_arm", place, at, -12.0)
	if m == you:
		eye.side_on(_stand_at(i), atan2(-out.x, -out.z))


func _goals() -> void:
	if stage == "out":
		hud.goals([["Board the gunship", false]])
	elif stage != "deck":
		hud.goals([["Climb to the top", false]])
	elif _off_count() < 2:
		hud.goals([["Shoot the droids: %d/2" % _off_count(), false]])
	else:
		hud.goals([["Plant charges: %d/%d" % [set_, place.points.size()], false]])


func _all_set() -> void:
	stage = "out"
	hud.radio("pilot", "Pilot", "I'm coming up on your south side. There's a gantry. Get to the end of it.", true)
	_goals()
	_ship_t = 0.0
	ship = CineLaat.gunship([], false)
	place.add_child(ship)
	CineLaat.set_lamp(ship, 1.0)
	_fly(0.0)
	Sfx.loop_at("gunship_ride", ship, 0.0, 9.0, 90.0)
	Sfx.play("laat_pass", -8.0)


# ================================================================ the gunship

## She comes up out of the cloud beside the deck, nose to the west, her door
## to the gap in the rail.
func _fly(t: float) -> void:
	var u := clampf(t / COMES, 0.0, 1.0)
	var s := 1.0 - pow(1.0 - u, 2.6)
	var at := SHIP_AT + Vector3((1.0 - s) * 16.0, -(1.0 - s) * 27.0, (1.0 - s) * 13.0)
	ship.position = at + Vector3(0.05 * sin(clock * 0.8), 0.045 * sin(clock * 1.3), 0.04 * sin(clock * 1.05))
	ship.rotation = Vector3(deg_to_rad(-7.0 * (1.0 - s) + 0.5 * sin(clock * 0.9)), PI * 0.5, deg_to_rad(5.0 * sin(PI * u) + 0.7 * sin(clock * 0.7)))


func _ship(dt: float) -> void:
	if ship == null:
		return
	_ship_t += dt
	_fly(_ship_t)
	if _ship_t > COMES - 1.4 and mate != null and _up_here(mate.man):
		_say("ship", "There's our lift. After you.")


func ready_to_jump() -> bool:
	return ship != null and _ship_t > COMES


# ================================================================ what there is to do

func _things() -> void:
	_near = {}
	if _busy or you.busy():
		return
	var p := you.pos
	match stage:
		"ring":
			if SoiMate._flat(p, place.marks.up.origin) < 1.0:
				_near = {"text": "Climb", "do": func():
					stage = "up2"
					_note("second ladder")
					_up(you, 0)}
		"deck":
			_aim = _aimed() if _off_count() < 2 else null
			if _shots.any(func(e): return e[0] == you):
				pass
			elif _aim != null:
				_near = {"text": "Shoot", "do": _shoot.bind(_aim)}
				you.foe = _aim.global_position + Vector3.UP * 1.3
				you.turn_to = _aim.global_position
			else:
				you.foe = null
				you.turn_to = null
			if _off_count() == 2:
				for i in place.points.size():
					if not place.points[i].done and not _mine.has(i) and SoiMate._flat(p, _stand_at(i)) < POINT:
						_near = {"text": "Plant charge", "do": _plant.bind(you, i, "you")}
		"out":
			if ready_to_jump() and p.z > place.DECK_Z.y - 0.9 and p.x > place.GAP.x - 0.4 and p.x < place.GAP.y + 0.4:
				_near = {"text": "Jump", "do": _jump}
	if _use and not _near.is_empty():
		(_near.do as Callable).call()
		_near = {}


func _where() -> void:
	if stage == "up":
		if you.pos.y > place.SEA + 1.2:
			_say("above", "Would you look at that.")
		elif clock > 3.5:
			_say("cloud", "Can't see a thing. Just keep going up.")
	if place.gust > 0.6 and you.mode == SoiMan.CLIMB and you.pos.y > place.SEA + 2.0:
		_say("gust", "Gust! Hold on.")
	if stage == "up2" and you.pos.y > place.RING + 5.0:
		_say("up2", "Quiet now. Somebody's walking about up there.")


func _screen() -> void:
	if _busy:
		return
	if not _near.is_empty():
		hud.prompt("E", _near.text)
	elif you.mode == SoiMan.CLIMB and clock < 7.0:
		hud.prompt("W", "Climb")
	else:
		hud.prompt()


func _say(key: String, text: String) -> void:
	if _said.has(key) or mate == null:
		return
	_said[key] = true
	hud.radio(Voice.of(team[1]), Ranks.called(team[1]), text)


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])


# ================================================================ the jump, and what comes after

func _jump() -> void:
	_note("jump")
	stage = "jump"
	_t = 0.0
	hud.prompt()
	hud.goals([])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var floor_y: float = SHIP_AT.y + CineLaat.FLOOR
	# (the picture changes here: out along the gantry at a run, him ahead of
	# you if he is up here. If not, she takes him off the ladder.)
	var x: float = place.marks.edge.origin.x
	var edge_z: float = place.OUT - 0.2
	you.crouched = false
	you.foe = null
	_both = mate != null and _up_here(mate.man)
	var men := [[you, x - 0.2, 5.6, x - 0.5]]
	if _both:
		mate.man.stop_it()
		mate.man.crouched = false
		mate.man.foe = null
		men.append([mate.man, x + 0.2, 3.3, x + 0.45])
	elif mate != null:
		mate.man.rig.visible = false
	for e in men:
		var m: SoiMan = e[0]
		m._k = 0.0
		m.want = Vector3.ZERO
		m.put_at(Vector3(e[1], place.DECK, edge_z - e[2]), 0.0)
		m.speed = 3.6
		m.leap({"edge": Vector3(e[1], place.DECK, edge_z), "to": Vector3(e[3], floor_y, SHIP_AT.z - 0.35), "done": func(): pass})
		m.job["v"] = 3.6


var _both := false               # he jumps too


func _scene(dt: float) -> void:
	_t += dt
	match stage:
		"jump":
			_ship_t += dt
			_fly(COMES + 1.0)
			you.tick(dt)
			if _both:
				mate.man.tick(dt)
			# Behind them for the run, then from the far side of her bay as they
			# come in through the door.
			var first := mate.man if _both else you
			var in_ := first.mode != SoiMan.LEAP or String(first.job.get("stage", "run")) != "run"
			if in_ and not _said.has("cut"):
				_said["cut"] = true
				_cut = _t
			if _said.has("cut"):
				var x := ship.global_transform
				cam.fov = 68.0
				cam.look_at_from_position(x * Vector3(-1.12, 0.2, 0.72), x * Vector3(2.6, -0.5, 1.35))
			else:
				cam.fov = 60.0
				var at := Vector3(place.marks.edge.origin.x - 0.75, place.DECK + 1.95, you.pos.z - 2.5 + 0.25 * _t)
				cam.look_at_from_position(at, Vector3(place.marks.edge.origin.x + 0.1, place.DECK + 0.95, you.pos.z + 3.4))
			cam.global_position += Vector3(0, 0.012 * sin(clock * 13.0), 0.01 * sin(clock * 17.0))
			var both := you.mode != SoiMan.LEAP and (not _both or mate.man.mode != SoiMan.LEAP)
			if both and not _said.has("landed"):
				_said["landed"] = true
				_t = 0.0
			if both and _t > 0.35 or _t > 6.0:
				_aboard()
		"away":
			_flies_off(dt)
			if _blow_at < 0.0:
				hud.prompt("E", "Detonate")
				if _press() or _t > 25.0:
					_blow_at = 0.0
					_blast = SoiBlast.new()
					place.add_child(_blast)
					_blast.begin(place, fx)
					hud.prompt()
					hud.goals([])
					Sfx.play("charge_beep", -4.0)
		"blown":
			_flies_off(dt)
	_blows(dt)


func _press() -> bool:
	if pad.is_valid():
		return bool((pad.call() as Dictionary).get("use", false)) and _t > 1.0
	return _t > 0.4 and (Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


## In her bay: the two of them on the straps, the tower going away behind them.
func _aboard() -> void:
	stage = "away"
	_t = 0.0
	you.rig.visible = false
	if mate != null:
		mate.man.rig.visible = false
		if not _both:
			hud.radio("pilot", "Pilot", "Picked your mate up off the ladder on the way in. Everybody's aboard.", true)
	elif left > 0:
		hud.radio("pilot", "Pilot", "Picked your mate up at the foot of the tower. Everybody's aboard.", true)
	ship.queue_free()
	ship = CineLaat.gunship(team.duplicate(), true)
	place.add_child(ship)
	CineLaat.set_lamp(ship, 1.0)
	hud.goals([["Destroy the array", false]])
	Sfx.loop("gunship_ride", ship, -9.0)
	Sfx.play("laat_pass", -10.0)


const AWAY := [[0.0, Vector3(3.8, 0.0, 11.8)], [3.0, Vector3(1.0, 0.8, 20.0)], [7.0, Vector3(-9.0, 3.0, 35.0)], [14.0, Vector3(-32.0, 7.0, 56.0)], [26.0, Vector3(-78.0, 10.0, 96.0)], [60.0, Vector3(-220.0, 20.0, 210.0)]]

func _flies_off(_dt: float) -> void:
	var p: Vector3 = AWAY[-1][1]
	for i in AWAY.size() - 1:
		if _t < float(AWAY[i + 1][0]):
			var k := (_t - float(AWAY[i][0])) / (float(AWAY[i + 1][0]) - float(AWAY[i][0]))
			var a: Vector3 = AWAY[maxi(i - 1, 0)][1]
			var d: Vector3 = AWAY[mini(i + 2, AWAY.size() - 1)][1]
			p = (AWAY[i][1] as Vector3).cubic_interpolate(AWAY[i + 1][1], a, d, k)
			break
	var knocks: Variant = null
	CineLaat.ride(ship, clock, Vector3(p.x, SHIP_AT.y + p.y, p.z), 4.0 * smoothstep(0.5, 3.0, _t), -2.0, knocks)
	ship.rotation.y = PI * 0.5 + 0.26 * smoothstep(0.5, 6.0, _t)
	var x := ship.global_transform
	if _blast == null or not _blast.cut:
		cam.fov = 58.0
		var eye_ := x * Vector3(-0.62, 0.28, 1.05)
		var tower := Vector3(-1.0, place.DECK + 1.0, -3.0)
		cam.look_at_from_position(eye_, tower.lerp(x * Vector3(6.0, 0.1, 1.05), 0.16))
	else:
		# From the outside, a way off: all of it, and the clouds under it.
		ship.visible = false
		cam.fov = 48.0
		var k := _blast.t - SoiBlast.GLOWS
		var down := smoothstep(2.2, 5.6, k)
		cam.look_at_from_position(Vector3(-27.0 - k * 0.7, place.DECK + 5.0 + k * 0.3, 27.0 + k * 0.7), Vector3(-1.6, place.DECK + 0.8 - 10.5 * down, -4.0))
	cam.global_transform = cam.global_transform * Transform3D(Basis.from_euler(Vector3(sin(clock * 23.0), sin(clock * 19.0), 0.0) * fx.shake * 0.02), Vector3.ZERO)


func _blows(dt: float) -> void:
	if _blast == null:
		return
	_blow_at += dt
	_blast.tick(dt)
	if _blast.cut and stage != "blown":
		stage = "blown"
		_note("blown")
	if _blast.finished() and not ended and not _busy:
		_gone()


func _gone() -> void:
	_busy = true
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(1.0)
	_end({"how": "won"})
