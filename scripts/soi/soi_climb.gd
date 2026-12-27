class_name SoiClimb
extends VetPart
## Team A at the top (Soi's story): up out of the cloud on the outside of the
## tower, two droids switched off at the same moment, four charges on the
## array, and off with a running jump onto the gunship that comes up beside
## the deck. From her door you set the charges off.
##
##   begin({"team": [soldier, soldier]})
##   over({"how": "won"})             nobody can lose up here
##
## W and S: up and down a ladder, Shift: faster. Otherwise as in SoiSneak.

const START := 12                ## the rung you are on when it begins, and the other man's
const START_MATE := 4
const APART := 2.95              ## metres he stays under you
const POINT := 1.15              ## metres off a place to use it
## Where the two droids stand and what they look at (x, z, yaw).
const POSTS := [["gap", Vector2(1.2, 2.45), 0.0], ["west", Vector2(-7.9, -2.6), 270.0]]
const SHIP_AT := Vector3(3.7, SoiTowerPlace.DECK + 1.1, 5.95)
const COMES := 7.0               ## seconds she takes to come up

const SoiTowerPlace := preload("res://scripts/live/places/soi_tower.gd")

var team: Array = []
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
var _his: SoiWatch               # the droid he takes
var _strike := false
var _back := 0.0                 # how much further off the camera is, on a ladder
var _stood := 0.0                # how long you have been in his way
var _t := 0.0                    # since the jump began, or the last cut
var _wind := 0.0
var _cut := 0.0
var _shot := []                  # one of them has turned round: who shoots it, and how long since
var _blow_at := -1.0
var _blown := 0


func begin(what := {}) -> void:
	super(what)
	set_up("soi_tower")
	team = what.get("team", [])
	while team.size() < 2:
		team.append({"id": "nobody%d" % team.size(), "rank": "private", "name": "Trooper"})
	fx = BattleFx.new()
	fx.dust = Color("9aa0ae")
	place.add_child(fx)
	var men := []
	for i in 2:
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
	you.pace = maxf(you.pace, 1.0)
	ways = SoiWays.new().setup(place.solids_ring, Rect2(-5, -9, 10, 10), 0.34)
	mate = SoiMate.new().setup(men[1], you, ways)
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
		w.alarm.connect(func(who: SoiWatch, _at: Vector3): _seen_by(who))
		watches.append(w)
	eye.setup(cam, place.solids)
	eye.yaw = deg_to_rad(-14.0)
	eye.pitch = 0.16
	for i in 24:
		you.tick(1.0 / 30.0)
		mate.man.tick(1.0 / 30.0)
	eye.snap(you)
	_look_from(0.0)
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
		if not you.busy():
			you.look = you.pos + Vector3.UP * 1.4 + eye.ahead() * 8.0
	_things()
	you.tick(dt)
	_the_other(dt)
	for w in watches:
		if you.pos.y > place.RING + 3.0:
			w.tick(dt)
	_where()
	_shoots(dt)
	_ship(dt)
	_blows(dt)
	place.tick(dt)
	_screen()
	eye.shake = _shaken()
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
	var m := mate.man.pos
	var o := cam.global_position
	mate.man.rig.visible = Vector2(o.x - m.x, o.z - m.z).length() > 0.62 or o.y > m.y + 2.1 or o.y < m.y - 0.3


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
	if high:
		m.crouched = true
	_note("%s off at %.1f" % ["you" if who == 0 else "mate", m.pos.y])
	if who == 0:
		stage = "deck" if high else "ring"
		mate.trail = [you.pos]
		hud.goals([["Switch off the droids: %d/2" % _off_count(), false]] if high else [["Climb to the top", false]])
		if high:
			ways = SoiWays.new().setup(place.solids_deck, Rect2(-10, -12, 19, 17), 0.34)
	elif high:
		mate.ways = ways


func _up(m: SoiMan, who: int) -> void:
	m.level = null
	m.climb({"at": place.UP_2, "out": Vector3(1, 0, 0), "top": place.TOP_2, "from": 0, "low": 1, "done": _off_ladder.bind(who)})


## Another ladder under him, him under you; and what he does up there.
func _the_other(dt: float) -> void:
	var m := mate.man
	if m.mode == SoiMan.CLIMB:
		var room := you.pos.y - m.pos.y if you.mode == SoiMan.CLIMB else 99.0
		if you.mode != SoiMan.CLIMB and you.pos.y - m.pos.y < 2.4 and SoiMate._flat(you.pos, m.pos - (m.job.out as Vector3) * 1.2) < 0.75:
			room = 0.0             # (you stand where he would step off)
			_stood += dt
			if _stood > 2.5:
				_say("move%d" % int(m.pos.y > place.RING), "Move up a bit. I'm still on the ladder.")
		m.rise = 1.0 if room > APART + 0.35 or m.rise > 0.0 and room > APART else 0.0
		m.sprint = room > APART + 1.6
		m.tick(dt)
		return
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


func _at_the_top(m: SoiMan, dt: float) -> void:
	if _off_count() < 2:
		m.crouched = true
		if _his == null or _his.is_off() or not _strike and you.pos.distance_to(_his.global_position) < 3.4 and _other_of(_his).global_position.distance_to(you.pos) > 3.4:
			_his = watches[0] if watches[0].global_position.distance_to(you.pos) > watches[1].global_position.distance_to(you.pos) else watches[1]
			if _his.is_off():
				_his = _other_of(_his)
		var back := Vector3(sin(_his.yaw), 0, cos(_his.yaw))
		if m.busy():
			pass
		elif _strike and SoiMate._flat(m.pos, _his.global_position) < 1.75 and not _his.held:
			mate.wait_at = null
			m.switch_off(_his, func(): m.crouched = true)
			var it := _his
			m.job["click"] = func(): _clicked(it)
		else:
			mate.wait_at = _his.global_position - back * (1.0 if _strike else 1.5)
			_say("two", "Two of them, looking the wrong way. On you.")
		mate.tick(dt)
		if not m.busy() and m.want.length() < 0.1:
			m.turn_to = _his.global_position
		return
	# Then he sets charges of his own.
	if m.busy():
		mate.tick(dt)
		return
	if set_ + _mine.size() < place.points.size() or _mine.values().has("mate"):
		var p := _his_point()
		if p >= 0:
			var at := _stand_at(p)
			m.crouched = false
			mate.wait_at = at
			if SoiMate._flat(m.pos, at) < 0.45:
				mate.wait_at = null
				_plant(m, p, "mate")
			mate.tick(dt)
			return
	m.crouched = false
	mate.wait_at = place.marks.edge.origin + Vector3(1.0, 0, -0.9)
	mate.tick(dt)
	if m.want.length() < 0.1:
		m.turn_to = place.marks.edge.origin + Vector3(1.0, 0, 9.0)


func _other_of(w: SoiWatch) -> SoiWatch:
	return watches[1] if w == watches[0] else watches[0]


func _clicked(w: SoiWatch) -> void:
	_note("off " + w.tag)
	Sfx.play_from("switches", place, w.global_position + Vector3.UP * 1.5, -2.0, 0.05)
	Sfx.play_from("power_down", place, w.global_position + Vector3.UP * 1.5, -12.0, 0.05, 1.5)
	if _off_count() == 1:
		_strike = true
	hud.goals([["Switch off the droids: %d/2" % _off_count(), false]])
	if _off_count() == 2:
		_say("clear", "Clear. Four charges, four corners. I'll start over here.")
		_goals()


func _switch(w: SoiWatch) -> void:
	_strike = true
	if _his == w:
		_his = _other_of(w)
	var low := you.crouched
	you.crouched = false
	you.switch_off(w, func(): you.crouched = low)
	you.job["click"] = func(): _clicked(w)


## One of them has turned round after all: the other man is quicker.
func _seen_by(w: SoiWatch) -> void:
	if w.is_off():
		return
	_note("seen by " + w.tag)
	var up: bool = mate.man.pos.y > place.DECK - 1.0
	var m := mate.man if up else you
	_shot = [m, w, 0.0]
	m.foe = w.global_position + Vector3.UP * 1.3
	m.turn_to = w.global_position


func _shoots(dt: float) -> void:
	if _shot.is_empty():
		return
	var m: SoiMan = _shot[0]
	var w: SoiWatch = _shot[1]
	_shot[2] += dt
	if w.is_off() and _shot[2] < 5.0:
		m.foe = null
		_shot = []
		return
	if _shot[2] >= 0.42 and _shot[2] - dt < 0.42:
		m.fire(fx)
		var b := w.global_position + Vector3.UP * 1.3
		fx.sparks(b, (m.pos - w.global_position).normalized(), 24, Color(1.0, 0.8, 0.5), 1.2)
		Sfx.play_from("droid_break", place, b, -4.0, 0.1)
		w.off()
		_say("loud", "So much for quiet.")
		_clicked(w)
		_shot[2] = 5.0
	elif _shot[2] > 5.7:
		m.foe = null
		m.turn_to = null
		_shot = []


func _whom() -> Array:
	if _busy or you.pos.y < place.DECK - 0.6:
		return []
	return [{"at": you.chest(), "head": you.head_at(), "low": you.is_low(), "noise": you.noise(), "shows": 0.8}]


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


func _goals() -> void:
	if stage == "out":
		hud.goals([["Board the gunship", false]])
	else:
		hud.goals([["Plant charges: %d/%d" % [set_, place.points.size()], false]])


func _all_set() -> void:
	stage = "out"
	hud.radio("pilot", "Pilot", "Team A, I'm right underneath you. Stay off the south edge.", true)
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
	if _ship_t > COMES - 1.4:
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
			for w in watches:
				if not w.is_off() and not w.held and w.behind(p, 1.4):
					_near = {"text": "Switch off", "do": _switch.bind(w)}
			if _near.is_empty() and _off_count() == 2:
				for i in place.points.size():
					if not place.points[i].done and not _mine.has(i) and SoiMate._flat(p, _stand_at(i)) < POINT:
						_near = {"text": "Plant charge", "do": _plant.bind(you, i, "you")}
		"out":
			if ready_to_jump() and SoiMate._flat(p, place.marks.edge.origin) < 1.9:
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
	if _said.has(key):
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
	# (the picture changes here: both a few steps back for their run)
	var x: float = place.marks.edge.origin.x
	var edge_z: float = place.DECK_Z.y - 0.2
	mate.man.stop_it()
	you.crouched = false
	mate.man.crouched = false
	for e in [[mate.man, x + 0.55, 4.0, 0.0], [you, x - 0.35, 6.2, 0.0]]:
		var m: SoiMan = e[0]
		m._k = 0.0
		m.want = Vector3.ZERO
		m.put_at(Vector3(e[1], place.DECK, edge_z - e[2]), 0.0)
		m.speed = 3.6
		m.leap({"edge": Vector3(e[1], place.DECK, edge_z), "to": Vector3(e[1] - 0.1, floor_y, SHIP_AT.z - 0.35), "done": func(): pass})
		m.job["v"] = 3.6
	for w in watches:
		w.visible = true


func _scene(dt: float) -> void:
	_t += dt
	match stage:
		"jump":
			_ship_t += dt
			_fly(COMES + 1.0)
			you.tick(dt)
			mate.man.tick(dt)
			# Behind them for the run, then from the far side of her bay as they
			# come in through the door.
			var in_ := mate.man.mode != SoiMan.LEAP or String(mate.man.job.get("stage", "run")) != "run"
			if in_ and not _said.has("cut"):
				_said["cut"] = true
				_cut = _t
			if _said.has("cut"):
				var x := ship.global_transform
				cam.fov = 68.0
				cam.look_at_from_position(x * Vector3(-1.12, 0.2, 0.72), x * Vector3(2.6, -0.5, 1.35))
			else:
				cam.fov = 52.0
				var at := Vector3(7.0 - 0.5 * _t, place.DECK + 1.95 - 0.12 * _t, -4.6 + 1.7 * _t)
				cam.look_at_from_position(at, Vector3(4.7, place.DECK + 0.75, 4.2))
			cam.global_position += Vector3(0, 0.012 * sin(clock * 13.0), 0.01 * sin(clock * 17.0))
			var both := you.mode != SoiMan.LEAP and mate.man.mode != SoiMan.LEAP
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
	mate.man.rig.visible = false
	ship.queue_free()
	ship = CineLaat.gunship([team[0], team[1]], true)
	place.add_child(ship)
	CineLaat.set_lamp(ship, 1.0)
	hud.goals([["Destroy the array", false]])
	Sfx.loop("gunship_ride", ship, -9.0)
	Sfx.play("laat_pass", -10.0)


const AWAY := [[0.0, Vector3(3.7, 0.0, 5.95)], [3.0, Vector3(0.5, 0.8, 15.0)], [7.0, Vector3(-10.0, 3.0, 31.0)], [14.0, Vector3(-34.0, 7.0, 52.0)], [26.0, Vector3(-80.0, 10.0, 92.0)], [60.0, Vector3(-220.0, 20.0, 210.0)]]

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
	if stage == "away" or _blow_at < 2.0:
		cam.fov = 58.0
		var eye_ := x * Vector3(-0.62, 0.28, 1.05)
		var tower := Vector3(-1.0, place.DECK + 1.0, -3.0)
		cam.look_at_from_position(eye_, tower.lerp(x * Vector3(6.0, 0.1, 1.05), 0.16))
	else:
		# From the outside: the whole of it goes over into the clouds.
		cam.fov = 46.0
		var k := _blow_at - 2.0
		cam.look_at_from_position(Vector3(-27.0 - k * 0.5, place.DECK + 7.0, 27.0 + k * 0.4), Vector3(-4.0 - 0.9 * k, place.DECK + 1.5 - 1.1 * k, -4.0))
	cam.global_transform = cam.global_transform * Transform3D(Basis.from_euler(Vector3(sin(clock * 23.0), sin(clock * 19.0), 0.0) * fx.shake * 0.02), Vector3.ZERO)


## One after the other, and then the array goes over the side.
func _blows(dt: float) -> void:
	if _blow_at < 0.0:
		return
	_blow_at += dt
	while _blown < place.points.size() and _blow_at > 0.75 + _blown * 0.34:
		var p: Dictionary = place.points[_blown]
		_blown += 1
		fx.explosion(p.at + p.out * 0.4, 2.6, Color(1.0, 0.72, 0.38), false)
		Sfx.play("boom_big" if _blown == 1 else "boom_grenade", -3.0)
		if is_instance_valid(p.get("charge")):
			(p.charge as Node3D).visible = false
		place.fire(p.at + p.out * 0.3, 1.3, 9.0, 4.0)
	if _blow_at > 2.3 and not _said.has("falls"):
		_said["falls"] = true
		stage = "blown"
		_note("falls")
		for b in place.beacons:
			b.visible = false
		place.beacons.clear()
		Sfx.play("bridge_fall", -2.0)
		fx.explosion(place.DISH + Vector3(1.0, 2.2, 0), 3.6, Color(1.0, 0.66, 0.3), false)
		_tips()
	if _blow_at > 8.6 and not ended and not _busy:
		_gone()


## Its foot gives on one side: over the west edge and down into the cloud.
func _tips() -> void:
	var a: Node3D = place.array
	var hinge := Node3D.new()
	hinge.position = Vector3(place.DECK_X.x + 0.4, place.DECK, 0)
	place.add_child(hinge)
	a.reparent(hinge)
	var tw := hinge.create_tween()
	tw.set_parallel()
	tw.tween_property(hinge, "rotation", Vector3(0.10, 0.06, 1.75), 3.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(hinge, "position:y", place.SEA - 40.0, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(2.5)
	tw.tween_property(hinge, "position:x", place.DECK_X.x - 7.0, 3.0).set_delay(2.3)


func _gone() -> void:
	_busy = true
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(1.0)
	_end({"how": "won"})
