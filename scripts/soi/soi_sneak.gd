class_name SoiSneak
extends VetPart
## Team A, by night, in the snow (Soi's story): two men through the droids'
## fort to the foot of the tower. You are the first of them, seen from behind;
## the other one follows. Nobody is shot: a droid is gone round, waited out, or
## switched off from behind.
##
##   begin({"team": [soldier, soldier]})        dictionaries off the roster
##   over({"how": "won", "tanks": 0 to 3, "off": n})       at the ladder, unseen
##   over({"how": "caught", "tanks": n, "at": Vector3})    they have you: a fight
##
## WASD: go. C or Ctrl: low, and up again. Shift: run. E: whatever is there.
## Low he makes no sound; jogging he is heard a few steps off, running halfway
## across the yard. Under a lamp he is seen from much further than in the dark.
## The rounds are written down here; the place itself is soi_fort.

const TANKS := 3                 ## so many charges to spare
const DARK := 0.60               ## how far they see you in the dark, next to a lamp's light
const NEAR := 1.15               ## metres off a thing to use it
const LADDER_NEAR := 1.3
const WAKES := 0.62              ## of the hall a second, jogging in it
const SETTLES := 0.09
const FINDS := 9.0               ## metres from which one sees that another stands there asleep

## kind, paint, light, way there and back or round, its points (x, z, seconds it
## waits there, which way it looks then)
const ROUNDS := [
	["road", "b1", "snow", true, false, [[-6.4, 36.4, 2.4, 200.0], [12.6, 35.4, 2.6, 60.0]]],
	["gate_l", "b1", "snow", false, false, [[8.0, 30.0, 0.0, -14.0]]],
	["gate_r", "b1", "snow", false, false, [[13.9, 30.0, 0.0, 12.0]]],
	["wall", "b1", "snow", false, false, [[4.8, 25.9, 2.2, 90.0], [-7.0, 26.0, 2.4, 180.0]]],
	["tanks", "b1", "snow", true, false, [[-0.5, 22.9, 1.6, 300.0], [-0.5, 14.5], [6.2, 14.5], [6.3, 20.4, 1.6, 40.0]]],
	["crates", "b1", "snow", false, true, [[-6.9, 4.3, 1.4, 270.0], [-6.5, 12.0], [-1.3, 12.0, 1.6, 40.0], [-1.3, 4.3]]],
	["door", "b1", "snow", false, false, [[2.4, 3.3, 0.0, 0.0]]],
	["hall", "oom", "commander", false, true, [[-9.6, -5.0], [9.2, -5.0, 2.0, 180.0], [9.2, -9.1], [-9.6, -9.1, 2.0, 0.0]]],
	["alley", "b2", "snow", true, false, [[14.3, -1.0, 2.6, 0.0], [14.2, -16.6, 2.8, 160.0]]],
	["yard", "b1", "snow", true, true, [[-4.4, -27.4], [4.2, -26.4, 1.4, 30.0], [3.6, -39.8, 1.6, 200.0], [-3.8, -36.8]]],
	["ladder", "b1", "snow", false, false, [[11.6, -28.6, 2.2, 0.0], [3.4, -30.8, 2.6, 270.0]]],
	["hub", "b2", "snow", false, false, [[-4.4, -33.6, 0.0, 62.0]]],
]
## Where its housing sits, what it goes over, how wide.
const LAMPS := [
	[Vector3(15.2, 6.7, 24.6), [Vector3(-9.0, 0, 13.2), Vector3(-1.4, 0, 13.4), Vector3(6.6, 0, 14.4), Vector3(6.2, 0, 21.4), Vector3(-0.6, 0, 23.6)], 1.9],
	[Vector3(-6.3, 8.0, -28.0), [Vector3(-2.0, 0, -21.4), Vector3(9.0, 0, -25.6), Vector3(5.0, 0, -29.6), Vector3(-1.4, 0, -38.0)], 1.9],
]

var team: Array = []
var you: SoiMan
var mate: SoiMate
var watches: Array[SoiWatch] = []
var lamps: Array[SoiLamp] = []
var ways: SoiWays
var eye := VetRunCam.new()
var pad := Callable()            ## a test plays: () -> {"move": Vector2, "turn": Vector2, "low": bool, "run": bool, "use": bool}
var clock := 0.0
var rigged := 0
var turned_off := 0
var hall := 0.0                  ## how awake they are in there, 0 to 1
var caught := false
var opened := false              ## the grate is off
var in_yard := false
var log_: Array = []
var _busy := true
var _said := {}
var _use := false
var _use_was := false
var _low_was := false
var _run := false
var _near := {}
var _look := {}                  # watch -> [when, chest, head]
var _rings: SoiEyes
var _grate_box: VetDashSolids.Box
var _circles := {}
var _hum: Node
var _mumble := 3.0
var _hint := 6.5
var _found := {}                 # one that is switched off -> who is on the way to it
var _over_in := -1.0
var _them := Vector3.ZERO
var _up_t := -1.0                # since he took hold of the ladder


func begin(what := {}) -> void:
	super(what)
	set_up("soi_fort")
	team = what.get("team", [])
	while team.size() < 2:
		team.append({"id": "nobody%d" % team.size(), "rank": "private", "name": "Trooper"})
	var men := []
	for i in 2:
		var r := SoiMan.rig_of(team[i])
		place.add_child(r)
		var m := SoiMan.new()
		m.setup(r, place, place.solids, place.marks["from" if i == 0 else "from2"])
		m.runs_as(String(team[i].get("cast", "")), str(team[i].get("id", i)), men[0].style if i == 1 else "")
		m.on_step = _step.bind(i)
		m.crouched = true
		m._k = 1.0
		men.append(m)
	you = men[0]
	ways = SoiWays.new().setup(place.solids, Rect2(-22, -46, 44, 92))
	mate = SoiMate.new().setup(men[1], you, ways)
	mate.must_low = place.low_at
	for b in place.solids.list:
		if b.tag == "grate":
			_grate_box = b
	_post()
	eye.setup(cam, place.solids)
	eye.yaw = deg_to_rad(6.0)
	eye.pitch = -0.12
	_rings = SoiEyes.new()
	_rings.cam = cam
	_rings.rows = _marks_now
	hud.add_child(_rings)
	hud.move_child(_rings, 0)
	for i in 20:
		you.tick(1.0 / 30.0)
		mate.man.tick(1.0 / 30.0)
	eye.snap(you)
	_goals()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(1.0)
	_busy = false


## Everybody at his post.
func _post() -> void:
	for e in ROUNDS:
		var w := SoiWatch.new()
		w.setup(e[1], e[2])
		w.tag = e[0]
		place.add_child(w)
		if e[3]:
			w.beam(true)
		w.floor_at = place.floor_at
		var pts := []
		for p in e[5]:
			var d := {"at": Vector3(p[0], 0.0, p[1])}
			if (p as Array).size() > 2:
				d["wait"] = p[2]
				d["look"] = p[3]
			pts.append(d)
		w.round_of(pts, e[4])
		w.position.y = float(place.floor_at.call(Vector2(w.position.x, w.position.z))) if place.floor_at.is_valid() else 0.0
		w.sees = _sees.bind(w)
		w.whom = _whom
		w.route = ways.way
		w.alarm.connect(func(who: SoiWatch, at: Vector3): _seen_by(who.tag, at))
		w.noticed.connect(_noticed)
		w.lost.connect(func(who: SoiWatch): _found.erase(who))
		w.stepped.connect(func(who: SoiWatch): Sfx.play_from("step_b2" if who.kind == "b2" else "step_b1", place, who.global_position, -11.0, 0.12))
		if w.kind == "b2":
			w.ears = 0.7
		watches.append(w)
		var c := [Vector2(w.position.x, w.position.z), 0.26]
		_circles[w] = c
		place.circles.append(c)
	for e in LAMPS:
		var l := SoiLamp.new()
		l.position = e[0]
		place.add_child(l)
		l.setup(e[1], e[2])
		l.sees = func(a: Vector3, b: Vector3) -> bool: return _clear(a.lerp(b, 0.03), b)
		l.whom = _whom
		l.alarm.connect(func(_l: SoiLamp, at: Vector3): _seen_by("lamp", at))
		lamps.append(l)


func skip() -> void:
	_end({"how": "won", "tanks": rigged, "off": turned_off})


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
			_hint = minf(_hint, 0.0)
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
	_look_old(dt)
	var h := _hand() if not _busy else Vector2.ZERO
	if not caught:
		you.want = eye.flat(h) if not _busy and not you.busy() else Vector3.ZERO
		you.sprint = _run and you.want.length() > 0.1
		if you.sprint and you.crouched and not place.low_at(you.pos):
			you.crouched = false           # (he can't run bent double)
		you.must_crouch = place.low_at(you.pos + you.vel * 0.12) or place.low_at(you.pos)
		if not you.busy():
			you.look = you.pos + Vector3.UP * 1.4 + eye.ahead() * 8.0
		_things()
	you.tick(dt)
	mate.tick(dt)
	for w in watches:
		if w.has_meta("away"):
			continue
		w.tick(dt)
		_circles[w][0] = Vector2(w.global_position.x, w.global_position.z)
	for l in lamps:
		l.tick(dt)
	if not caught:
		_asleep(dt)
		_finds()
		_where()
	elif _over_in > 0.0:
		_over_in -= dt
		_fight_starts(dt)
		if _over_in <= 0.0:
			_gone()
	_sounds(dt)
	place.tick(dt)
	_screen(dt)
	eye.tick(you, dt)
	_hidden()
	if _up_t >= 0.0:
		_upward(dt)


func _step(at: Vector3, speed: float, who: int) -> void:
	var on := "step_deck" if place.inside(at) else "step_ground"
	var quiet := (-22.0 if you.is_low() else -10.0) if who == 0 else -20.0
	Sfx.play_from(on, place, at, quiet + minf(speed, 5.0) * 1.0, 0.1, 0.96)
	if randf() < 0.3:
		Sfx.play_from("armour_move", place, at, -24.0, 0.15, 1.1)


# ================================================================ who sees what

func _whom() -> Array:
	if caught or _busy:
		return []
	var k: float = place.lit(you.pos)
	if place.inside(you.pos):
		k = 0.35
	return [{"at": you.chest(), "head": you.head_at(), "low": you.is_low(), "noise": you.noise(), "shows": lerpf(DARK, 1.0, k)}]


func _clear(a: Vector3, b: Vector3) -> bool:
	return place.hides.ray(a, b).is_empty()


## The same for one of them, not worked out anew every frame.
func _sees(a: Vector3, b: Vector3, w: SoiWatch) -> bool:
	var i := 2 if absf(b.y - you.head_at().y) < 0.001 else 1
	if not _look.has(w):
		_look[w] = [randf() * 0.08, null, null]
	var e: Array = _look[w]
	if e[i] == null:
		e[i] = _clear(a, b)
	return e[i]


func _look_old(dt: float) -> void:
	for w in _look:
		var e: Array = _look[w]
		e[0] -= dt
		if e[0] <= 0.0:
			e[0] = 0.07
			e[1] = null
			e[2] = null


## In the hall it is the noise that counts.
func _asleep(dt: float) -> void:
	var loud := you.noise() if place.inside(you.pos) else 0.0
	if loud > 0.5:
		hall = minf(1.0, hall + WAKES * loud / SoiMan.HEARD[1] * dt)
		if hall > 0.45 and not _said.has("wakes"):
			_say("wakes", "Slow down. They're stirring.")
	else:
		hall = maxf(0.0, hall - SETTLES * dt)
	place.hall_red = lerpf(place.hall_red, hall, 1.0 - exp(-5.0 * dt))
	if hall >= 1.0:
		_seen_by("hall", you.pos)


## Somebody on his round sees one that stands there with its head on its chest.
func _finds() -> void:
	for w in watches:
		if w.is_off() or w.held or w.state == SoiWatch.SEEN:
			continue
		for o in watches:
			if not o.is_off():
				continue
			var d := o.global_position.distance_to(w.global_position)
			if _found.get(w) == o:
				if d < 1.5 and w.state in [SoiWatch.SEARCH, SoiWatch.CHECK]:
					_found.erase(w)
					o.wake()
					Sfx.play_from("radio_droid", place, o.global_position, -6.0, 0.1)
					_note("woken " + o.tag)
				continue
			if d > FINDS or _found.values().has(o) or absf(rad_to_deg(angle_difference(w.yaw + w.head, atan2(o.global_position.x - w.global_position.x, o.global_position.z - w.global_position.z)))) > 40.0:
				continue
			if int(clock * 5.0) % 3 != 0 or not _clear(w.eyes(), o.eyes()):
				continue
			_found[w] = o
			w.hears(o.global_position)


func _noticed(w: SoiWatch, _at: Vector3) -> void:
	Sfx.play_from("radio_droid", place, w.global_position + Vector3.UP * 1.6, -9.0, 0.12, 1.05)
	_note("noticed by " + w.tag)


## They have him.
func _seen_by(who: String, at: Vector3) -> void:
	if caught or ended:
		return
	caught = true
	_them = at
	_note("caught by " + who)
	hud.prompt()
	hud.goal("")
	hud.goals([])
	you.stop_it()
	mate.man.stop_it()
	you.want = Vector3.ZERO
	you.crouched = true
	_over_in = 3.6
	mate.man.crouched = true
	hud.hit(0.8)
	place.hall_red = 1.0
	Sfx.play("alert_red", -6.0)
	for w in watches:
		if w.state != SoiWatch.SEEN and not w.is_off():
			w.hears(you.pos)
	hud.radio(Voice.of(team[1]), Ranks.called(team[1]), "They've seen us! Get down!", true)


var _bolt := 0.0
var _ours := [0.75, 0.95]        # until each of us fires again
var _fx: BattleFx

## The first shots, before the fight itself: both of them turn on whoever saw
## them, low, and fire back.
func _fight_starts(dt: float) -> void:
	eye.shake = Transform3D(Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.003), Vector3.ZERO)
	_rings.visible = _over_in > 2.9
	if _fx == null:
		_fx = BattleFx.new()
		_fx.dust = Color("9aa0ae")
		place.add_child(_fx)
	var near: Array = watches.filter(func(w): return not w.is_off() and w.global_position.distance_to(you.pos) < 26.0 and (w.state == SoiWatch.SEEN or _clear(w.eyes(), you.head_at())))
	near.sort_custom(func(a, b): return a.global_position.distance_to(you.pos) < b.global_position.distance_to(you.pos))
	var at: Vector3 = _them if near.is_empty() else near[0].global_position
	var men := [you, mate.man]
	for i in 2:
		var m: SoiMan = men[i]
		var foe: Vector3 = (near[mini(i, near.size() - 1)].global_position + Vector3.UP * 1.2) if not near.is_empty() else at + Vector3.UP * 1.2
		m.foe = foe
		m.turn_to = foe
		_ours[i] -= dt
		if _ours[i] <= 0.0 and absf(angle_difference(m.yaw, atan2(foe.x - m.pos.x, foe.z - m.pos.z))) < 0.4:
			_ours[i] = randf_range(0.28, 0.62)
			m.fire(_fx, Vector3(randf_range(-0.5, 0.5), randf_range(-0.1, 0.6), randf_range(-0.5, 0.5)))
	# (the picture comes round to them)
	eye.yaw = lerp_angle(eye.yaw, atan2(-(at.x - you.pos.x), -(at.z - you.pos.z)) + 0.22, 1.0 - exp(-4.0 * dt))
	_bolt -= dt
	if _bolt > 0.0 or near.is_empty():
		return
	_bolt = randf_range(0.10, 0.24)
	var w: SoiWatch = near[randi() % mini(3, near.size())]
	w.spot = you.chest()
	if w.state != SoiWatch.SEEN:
		w._to_state(SoiWatch.SEEN)
	var a := w.eyes() + w.ahead() * 0.6 - Vector3.UP * 0.3
	for i in 5:
		var b := you.pos + Vector3(randf_range(-1.9, 1.9), randf_range(0.2, 2.3), randf_range(-1.9, 1.9))
		var end := a + (b - a).normalized() * 34.0
		if Geometry3D.get_closest_point_to_segment(cam.global_position, a, end).distance_to(cam.global_position) < 0.9 or Geometry3D.get_closest_point_to_segment(you.chest(), a, end).distance_to(you.chest()) < 0.42:
			continue
		var h: Dictionary = place.solids.ray(a, end, 0.0)
		if not h.is_empty():
			end = a.lerp(end, float(h.t))
		SoiKit.bolt(place, a, end, Color("ff3a20"))
		if not h.is_empty():
			var at_ := end
			get_tree().create_timer(a.distance_to(end) / 62.0).timeout.connect(func(): if is_instance_valid(_fx): _fx.sparks(at_, (a - at_).normalized(), 10, Color(1.0, 0.6, 0.35), 0.7))
		break
	Sfx.play_from("blaster_b2" if w.kind == "b2" else "blaster_light", place, a, -3.0, 0.1)
	if randf() < 0.5:
		Sfx.play_from("bolt_past", place, you.pos + Vector3.UP * 1.6, -4.0, 0.1)


func _gone() -> void:
	_busy = true
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(0.35)
	_end({"how": "caught", "tanks": rigged, "off": turned_off, "at": you.pos})


# ================================================================ what there is to do

## [key prompt, what it does]: the nearest thing at hand.
func _things() -> void:
	_near = {}
	if _busy or you.busy():
		return
	var p := you.pos
	for w in watches:
		if w.kind != "b2" and not w.is_off() and not w.held and w.behind(p, 1.4) and _clear(you.chest(), w.global_position + Vector3.UP * 1.3):
			_near = {"text": "Switch off", "do": _switch.bind(w)}
	if _near.is_empty() and not opened and p.distance_to(place.marks.grate.origin) < 1.0:
		_near = {"text": "Pull the grate", "do": _pull}
	if _near.is_empty() and rigged < TANKS:
		for t: Dictionary in place.tanks:
			if not t.done and SoiMate._flat(p, _by_tank(t)) < NEAR:
				_near = {"text": "Rig tank", "do": _rig_tank.bind(t)}
	if _near.is_empty() and SoiMate._flat(p, place.LADDER) < LADDER_NEAR:
		_near = {"text": "Climb", "do": _climb}
	if _use and not _near.is_empty():
		(_near.do as Callable).call()
		_near = {}


func _switch(w: SoiWatch) -> void:
	var low := you.crouched
	you.crouched = false
	you.switch_off(w, func(): you.crouched = low)
	you.job["click"] = func():
		turned_off += 1
		_note("off " + w.tag)
		Sfx.play_from("switches", place, w.global_position + Vector3.UP * 1.5, -2.0, 0.05)
		Sfx.play_from("power_down", place, w.global_position + Vector3.UP * 1.5, -12.0, 0.05, 1.5)
		if turned_off == 1:
			_say("off", "Huh. They really do have a switch.")


func _pull() -> void:
	var g: Node3D = place.grate
	var at: Vector3 = g.position
	var hold := func() -> Vector3: return g.to_global(Vector3(0.0, 0.62, 0.05))
	_say("grate", "Easy. Those hinges are older than us.")
	Sfx.play_from("hull_whine", place, at, -20.0, 0.1, 1.7)
	you.work({"at": Vector3(at.x, 0, at.z + 0.66), "face": at, "point": hold, "secs": 1.5, "kneel": true, "wide": 0.34, "fiddles": 0.3, "lean": 0.0,
		"does": func(k: float): g.position.z = at.z + 0.16 * smoothstep(0.35, 0.9, k),
		"done": func():
			Sfx.play_from("hammer_metal", place, at, -18.0, 0.1, 0.8)
			var tw := g.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tw.tween_property(g, "position", Vector3(at.x - 1.62, 0.02, at.z + 0.42), 0.7)
			tw.tween_property(g, "rotation", Vector3(-0.2, 0.12, 0.0), 0.7)
			opened = true
			place.solids.drop("grate")
			place.solids.plan(place.boxes)
			if _grate_box != null:
				ways.opened(_grate_box)
			_note("grate")
			_goals()})


## Where he kneels at a tank.
func _by_tank(t: Dictionary) -> Vector3:
	var n: Node3D = t.node
	var out := -n.global_basis.z.normalized()
	return Vector3(t.at.x, 0, t.at.z) + out * 0.66


func _rig_tank(t: Dictionary) -> void:
	var n: Node3D = t.node
	var out := -n.global_basis.z.normalized()
	var c := SoiKit.charge()
	place.add_child(c)
	var at: Vector3 = t.at
	you.work({"at": _by_tank(t), "face": at, "point": at + out * 0.06, "secs": 1.9, "kneel": true, "thing": c, "down": Transform3D(Basis.looking_at(-out, Vector3.UP), at),
		"done": func():
			t.done = true
			rigged += 1
			Sfx.play_from("charge_set", place, at, -8.0)
			_note("tank %d" % rigged)
			_goals()
			if rigged == TANKS:
				_say("tanks", "That's the last of the spares.")})
	Sfx.play_from("grenade_arm", place, at, -12.0)


func _climb() -> void:
	_busy = true
	_up_t = 0.0
	_note("ladder")
	hud.prompt()
	hud.goals([])
	hud.goal("")
	you.crouched = false
	you.must_crouch = false
	you.climb(_rungs())
	mate.man.crouched = false
	mate.wait_at = place.LADDER + Vector3(0.95, 0, 0.75)


func _rungs() -> Dictionary:
	return {"at": place.LADDER + Vector3(0, 0.1, -0.42), "out": Vector3(0, 0, 1), "top": 78, "from": 0, "low": 0, "done": func(): pass}


## The two of them go up into the snow; seen from the foot of the tower.
func _upward(dt: float) -> void:
	_up_t += dt
	you.rise = 1.0
	var m := mate.man
	if m.on_ladder():
		m.rise = 1.0
	elif m.mode != SoiMan.CLIMB and you.pos.y > 2.9 and SoiMate._flat(m.pos, mate.wait_at) < 0.5 and not m.busy():
		mate.wait_at = null
		m.climb(_rungs())
	if _up_t > 1.5:
		if not _said.has("cut"):
			# (nobody walks past the camera, or past him, in this picture)
			_said["cut"] = true
			_rings.visible = false
			for w in watches:
				if not w.is_off() and SoiMate._flat(w.global_position, place.LADDER) < 16.0:
					w.visible = false
					w.process_mode = Node.PROCESS_MODE_DISABLED
					w.set_meta("away", true)
		var at: Vector3 = place.LADDER + Vector3(2.5, 0.75, 3.3)
		cam.fov = 58.0
		m.rig.visible = true
		cam.look_at_from_position(at, Vector3(place.LADDER.x - 0.1, maxf(1.5, you.pos.y + 0.95) * 0.86 + 0.3, place.LADDER.z - 0.2))
	if _up_t > 7.2 and _up_t - dt <= 7.2:
		_tops()


func _tops() -> void:
	if DisplayServer.get_name() != "headless":
		await hud.fade_out(1.2)
	_end({"how": "won", "tanks": rigged, "off": turned_off})


# ================================================================ where he is, what is said

func _where() -> void:
	var p := you.pos
	if not in_yard and opened and p.z < place.SOUTH - 1.6:
		in_yard = true
		_note("in")
		_goals()
		_say("in", "Five tanks, three spare charges. Up to you.")
	if not opened and p.z < 37.5:
		_say("road", "Wait till that light turns round.")
	if in_yard and p.z < 7.0:
		if p.x < 6.0:
			_say("hall", "They're asleep in there. Slowly does it.")
		elif p.x > 11.0:
			_say("alley", "Super in the alley. No sneaking up on that one.")
	if p.z < place.BACK - 1.0:
		_say("tower", "There it is. That's a long way up.")
		if not _said.has("goal2"):
			_said["goal2"] = true
			_goals()


func _goals() -> void:
	if not opened:
		hud.goals([["Reach the drain", false]])
		return
	if not in_yard:
		hud.goals([["Get through the drain", false]])
		return
	var rows := [["Climb the tower" if _said.has("goal2") else "Reach the tower", false]]
	rows.append(["Optional: Rig tanks: %d/%d" % [rigged, TANKS], rigged >= TANKS])
	hud.goals(rows)


## The other one, in your helmet. Each of them once.
func _say(key: String, text: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	hud.radio(Voice.of(team[1]), Ranks.called(team[1]), text)


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])


## One of them near you says something to itself.
func _sounds(dt: float) -> void:
	_mumble -= dt
	if _mumble > 0.0 or caught:
		return
	_mumble = randf_range(6.0, 13.0)
	for w in watches:
		if not w.is_off() and w.kind != "b2" and w.global_position.distance_to(you.pos) < 12.0 and w.state in [SoiWatch.ROUND, SoiWatch.STOP]:
			Sfx.play_from("servo_turn" if randf() < 0.6 else "radio_droid", place, w.eyes(), -17.0, 0.15, 1.2)
			return


## Which part of the fort that is: one is not seen from another over its wall.
func _part_of(p: Vector3) -> int:
	if p.z > place.SOUTH:
		return 0
	if p.z > place.MID:
		return 1
	if p.z < place.BACK:
		return 4
	return 2 if absf(p.x) < place.HALL else 3

const OPEN := [[0, 1], [1, 2], [1, 3], [2, 4], [3, 4]]


## Nobody is drawn who is behind a wall anyway, and the other one isn't with
## the camera in him.
func _hidden() -> void:
	var c := cam.global_position
	var here := _part_of(c)
	for w in watches:
		var there := _part_of(w.global_position)
		var a := mini(here, there)
		var b := maxi(here, there)
		w.visible = here == there or [a, b] in OPEN and (a != 0 or c.distance_to(place.marks.grate.origin) < 9.0)
	var m := mate.man.pos
	mate.man.rig.visible = Vector2(c.x - m.x, c.z - m.z).length() > 0.62 or c.y > m.y + 2.1


func _marks_now() -> Array:
	var out := []
	for w in watches:
		out.append({"at": w.global_position + Vector3.UP * 2.25, "k": w.seen if not w.is_off() else 0.0})
	for l in lamps:
		out.append({"at": l.global_position + Vector3.UP * 0.7, "k": l.seen})
	out.append({"at": Vector3(clampf(you.pos.x, -8.0, 8.0), 3.1, clampf(you.pos.z - 3.0, -15.0, -1.0)), "k": hall, "heard": true})
	return out


func _screen(dt: float) -> void:
	if caught or _busy:
		return
	if not _near.is_empty():
		hud.prompt("E", _near.text)
	elif _hint > 0.0:
		_hint -= dt
		hud.prompt("C", "Stand up / crouch")
	else:
		hud.prompt()
