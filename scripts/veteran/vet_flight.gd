class_name VetFlight
extends VetPart
## Scene 19, chapters two to nine: the pilot is in the back, the man you have
## left is in his seat with the book on his knees, and you're in the other one.
##
## He flies and you help: your stick and his are the same stick. He sees a bend
## late, does too much about it, and then too much the other way. Three
## stretches of one course (VetFlightCity):
##   0  out of the city, between the towers       A/D or the mouse, W/S the nose
##   1  the port's guns: call it before he fires   A "Left!"  D "Right!"
##   2  one engine, over the last roofs, down on the plain
## At each hard bit he finds the page and reads it out to you (VetFlightReads),
## and time goes a little slower while he does: Breathe / Away from the light /
## the three things. On the glass there's only which key (VetFlightPages).
##
## Whatever you touch costs hull. No hull: the same stretch again, with a bit
## more hull and a bit more of a clue about him each time.
##
## begin({}) or, for tests, {"stretch": 0 to 2, "quiet": true (no sound of men), "hull": 80}
## finish({"how": "won", "hull": 0 to 100})
##
## `pad` plays it instead of the keys (tests): a Callable that gives
## {"x": -1..1, "y": -1..1 (+ nose up), "call": -1/0/1, "space": bool, "fuel": bool, "pick": 0 none, 1, 2}

const SIDE := 34.0               ## how hard a bank pulls her round, m/s²
const BANK := 0.85               ## the stick right over: this far on her side (radians)
const LIFT := 26.0               ## the stick right back, m/s²
const STARTS := [-380.0, VetFlightCity.GUNS - 90.0, VetFlightCity.ENGINE - 70.0]
const CRUISE := 78.0
const DOWN := VetFlightCity.PLAIN + 760.0        ## where the wing touches
const GOALS := ["Get out of the city", "Get past the guns", "Get out of the city"]
const AIM := 1.15                ## from a gun's light to its shot
const YOURS := 0.8              ## how much of the stick is yours
const DRAG := 0.95
const LURCH := 2.0              ## how hard he pulls her about for nothing
const SLOWS := {"breathe": 0.42, "guns": 0.30, "engine": 0.40}   ## how fast it all goes while he reads that
const LEAST := 60.0              ## what you begin a stretch again with, at least

var city: VetFlightCity
var fx: VetFlightFx
var pages: VetFlightPages
var pad := Callable()
var hull := 100.0
var stretch := 0
var restarts := 0
var hits := 0
var log: Array = []                  ## what happened (tests)
# ---- where she is: s along the course, x to the right of its middle, y over it
var s := 0.0
var x := 0.0
var y := 0.0
var v := 50.0
var vx := 0.0
var vy := 0.0
var roll := 0.0                      ## radians, + right side down
var turn_rate := 0.0
var stick := Vector2.ZERO            ## both of you together
var his := Vector2.ZERO
var you := Vector2.ZERO
var wild := 1.0                      ## how badly he flies
var calm := false
# ---- time
var t := 0.0                         ## her own time (it goes slow on a page)
var now := 0.0
var rate := 1.0
var _want_rate := 1.0
# ---- what's going on
var _late := Vector4.ZERO            # x, vx, y, vy as he sees them
var _mouse := Vector2.ZERO
var _tries := [0, 0, 0]
var _said := {}
var _mood := 0.4                     # no two flights are the same
var _asked := ""                     # which question is up
var _ask_t := 0.0
var _page_t := 0.0
var _breath := 0.0
var _breaths := 0
var _shot := {}                      # the gun that is aiming: {gun, t, secs, call}
var _next_shot := 0.0
var _shots := 0
var _dodge := 0.0
var _dodge_t := 9.0
var _dead := 0.0                     # the left engines: how much of her pull is gone
var _steps := [0.0, 0.0, 0.0]        # fuel, nose, lean
var _wrong := 0.0
var _safe := 0.0                     # nothing touches her for so long
var _falling := -1.0                 # seconds since she lost her hull
var _crash := -1.0
var _crash_at := {}
var _flare := 0.0
var _kick := Vector3.ZERO            # the camera: pushed, and how fast
var _kick_v := Vector3.ZERO
var _look := Vector2(-52.0, -6.0)
var _look_to := Vector2(0.0, -2.5)
var _was := {}                       # keys as they were
var _engine: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _alarm: AudioStreamPlayer
var _voice := ""
var _name := ""
var _black_t := 0.0
var _out_t := -1.0
var _beats := {}
var _reads := 0.0                    # seconds he's still looking at the book


func begin(what := {}) -> void:
	args = what
	set_up("vet_cockpit", ["flight"])
	VetFieldsGunship.ahead()
	_voice = String(Veteran.man("mate").get("cast", "mate"))
	if _voice == "":
		_voice = "mate"
	_name = Veteran.name_of("mate")
	cam.near = 0.04
	cam.fov = 72.0
	city = VetFlightCity.new()
	place.outside().add_child(city)
	city.build()
	fx = VetFlightFx.new()
	add_child(fx)
	fx.set_up(place, city)
	pages = VetFlightPages.new()
	add_child(pages)
	place.cab.lamp.light_energy = 0.16
	_engine = Sfx.loop("engine_deep", self, -9.0)
	_wind = Sfx.loop("wind_ash", self, -22.0)
	hull = float(args.get("hull", 100.0))
	_to(int(args.get("stretch", 0)), true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(0.9)
	Sfx.play("armour_move_1", -3.0)
	Sfx.play("crate_land", -14.0, 0.0, 0.8, 1.25)


func _exit_tree() -> void:
	super()
	for p in [_engine, _wind, _alarm]:
		if is_instance_valid(p):
			p.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func skip() -> void:
	finish({"how": "won", "hull": 60})


## To the beginning of a stretch.
func _to(which: int, first := false) -> void:
	stretch = which
	s = STARTS[which]
	x = 0.0
	y = 0.0
	vx = 0.0
	vy = 0.0
	v = 46.0 if which == 0 and first else CRUISE
	roll = 0.0
	turn_rate = 0.0
	stick = Vector2.ZERO
	his = Vector2.ZERO
	you = Vector2.ZERO
	_mouse = Vector2.ZERO
	_late = Vector4.ZERO
	_shot = {}
	_shots = 0
	_next_shot = 0.0
	_dodge_t = 9.0
	_dead = 0.0
	_steps = [0.0, 0.0, 0.0]
	_safe = 1.5
	_falling = -1.0
	_page_t = 0.0
	_breath = 0.0
	_breaths = 0
	for e in ["engine", "three", "which"]:
		_said.erase(e)
	_want_rate = 1.0
	pages.shut()
	pages.ask([])
	_asked = ""
	fx.fire(0.0)
	wild = pow(0.8, float(_tries[which]))
	_mood = randf() * TAU
	if which == 0 and first:
		_look = Vector2(-52.0, -8.0)
		if not args.get("quiet", false):
			_say(_opening(), 0.9)
	else:
		_look = Vector2.ZERO
	_note("stretch %d" % which)


func _opening() -> String:
	if Veteran.is_man("mate", "dumpling"):
		return "I can't fly this, sir. I can't even carry a tray straight."
	return Veteran.line("mate", "flies")


func _note(what: String) -> void:
	log.append([snappedf(now, 0.01), what])


var _queue: Array = []

func _say(text: String, after := 0.0) -> void:
	_queue.append([now + after, text])


## He reads that bit to you, and says what he thinks of it. at_once: whatever he
## was saying can wait.
func _read(moment: String, at_once := false, once := true) -> void:
	if args.get("quiet", false) or once and _said.has("read " + moment):
		return
	_said["read " + moment] = true
	if at_once:
		_queue.clear()
		hud.hush()
	for l: String in VetFlightReads.of(moment):
		hud.radio(_voice, _name, l)
		_reads = maxf(_reads, 0.0) + 1.0 + l.length() / 17.0
	_note("reads " + moment)


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse += (e as InputEventMouseMotion).relative
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


static func _key(a: int, b: int) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_key_pressed(b)


## What you hold now. "call" is a press, not a hold; so are "pick" and "fuel".
func _hand(dt: float) -> Dictionary:
	if pad.is_valid():
		var h: Dictionary = pad.call()
		h.merge({"x": 0.0, "y": 0.0, "call": 0, "space": false, "fuel": false, "pick": 0})
		return h
	var left := _key(KEY_A, KEY_LEFT)
	var right := _key(KEY_D, KEY_RIGHT)
	var h := {"x": float(right) - float(left), "y": float(_key(KEY_S, KEY_DOWN)) - float(_key(KEY_W, KEY_UP)), "space": Input.is_key_pressed(KEY_SPACE)}
	h.call = 0
	if right and not _was.get("d", false):
		h.call = 1
	elif left and not _was.get("a", false):
		h.call = -1
	elif absf(_mouse.x) > 70.0:
		h.call = signf(_mouse.x)
	var one := Input.is_key_pressed(KEY_1) or Input.is_key_pressed(KEY_KP_1)
	var two := Input.is_key_pressed(KEY_2) or Input.is_key_pressed(KEY_KP_2)
	h.pick = 1 if one and not _was.get("1", false) else (2 if two and not _was.get("2", false) else 0)
	var e := Input.is_key_pressed(KEY_E)
	h.fuel = e and not _was.get("e", false)
	_was = {"a": left, "d": right, "1": one, "2": two, "e": e}
	# the mouse: a push that goes back to the middle by itself
	h.x += clampf(_mouse.x * 0.011, -1.0, 1.0)
	h.y += clampf(_mouse.y * 0.011, -1.0, 1.0)
	_mouse *= exp(-3.2 * dt)
	return h


# ================================================================ every frame

func later() -> Array:
	return super() + [fx.looks()]


func _process(delta: float) -> void:
	if ended or city == null:
		return
	step(minf(delta, 0.05))


## One step of the whole thing (tests call this themselves).
func step(dt: float) -> void:
	now += dt
	rate = lerpf(rate, _want_rate, 1.0 - exp(-7.0 * dt))
	var h := _hand(dt)
	var sim := dt * rate
	t += sim
	_safe -= sim
	_reads = maxf(0.0, _reads - dt)
	while not _queue.is_empty() and now >= float(_queue[0][0]):
		hud.radio(_voice, _name, _queue.pop_front()[1])
	_talk(h, dt)
	if _crash >= 0.0:
		_crash_tick(sim, dt)
	else:
		_page(h, dt, sim)
		_course(h, sim)
		_guns(h, sim)
		_fly(h, sim)
		_touch()
	_picture(dt, sim)
	_words()


# ---------------------------------------------------------------- flying

func _fly(h: Dictionary, dt: float) -> void:
	# ---- your hand
	var mine := Vector2(clampf(float(h.x), -1.0, 1.0), clampf(float(h.y), -1.0, 1.0))
	if stretch == 1 and s > VetFlightCity.GUNS + 60.0:      # here you shout, and he pulls
		mine = Vector2.ZERO
	if pages.up == "engine":
		mine *= 0.6
	you = you.lerp(mine, 1.0 - exp(-9.0 * dt))
	# ---- his: he sees everything half a second late
	var lag := 1.0 - exp(-dt / 0.42)
	_late += (Vector4(x, vx, y, vy) - _late) * lag
	var room := city.wide(s)
	var need := asin(clampf(city.bend(s + v * 0.12) * v * v / SIDE, -0.95, 0.95)) / BANK
	var lurch := wild * (LURCH * sin(t * 1.05 + _mood) * (0.45 + 0.55 * sin(t * 0.41 + _mood * 2.0)) + 0.14 * sin(t * 2.9))
	his.x = need * (1.0 + 0.22 * wild) - clampf(_late.x / room * (0.30 + 0.40 * wild) + _late.y * 0.030, -0.9, 0.9) + lurch
	his.y = -city.hump(s + v * 0.35) * v * v / LIFT * -1.0 - clampf(_late.z * 0.05 + _late.w * 0.045, -0.7, 0.7) + wild * 0.20 * sin(t * 0.83 + 2.0) * sin(t * 0.37)
	if _dodge_t < 1.0:
		his.x = lerpf(his.x, _dodge, smoothstep(0.0, 0.1, _dodge_t) * smoothstep(1.0, 0.75, _dodge_t))
	elif stretch == 1:
		his.x = clampf(his.x, -0.55, 0.55)
	his = his.clamp(-Vector2.ONE, Vector2.ONE)
	_dodge_t += dt
	var both := (his * 0.8 + you * YOURS).clamp(-Vector2.ONE, Vector2.ONE)
	stick = stick.lerp(both, 1.0 - exp(-11.0 * dt))
	# ---- she has weight: she takes her time to lie over, and to come back
	var lame := _dead * (0.46 if _steps[2] < 1.0 else 0.13)
	turn_rate += ((stick.x * BANK - lame * 0.75 - roll) * 15.0 - turn_rate * 6.6) * dt
	roll += turn_rate * dt
	var fast := CRUISE - 7.0 * you.y * float(stretch != 1)
	if s < 300.0:
		fast = lerpf(46.0, CRUISE, smoothstep(-380.0, 260.0, s))
	if _dead > 0.0:
		fast -= 9.0 * _dead
	v += (fast - v) * (1.0 - exp(-1.1 * dt))
	vx += (SIDE * sin(roll) - city.bend(s) * v * v - vx * DRAG) * dt
	var sink := _dead * (3.4 if _steps[1] < 1.0 else 0.4)
	vy += (LIFT * stick.y - city.hump(s) * v * v - vy * 0.9 - sink) * dt
	x += vx * dt
	y += vy * dt
	s += v * dt


## What she can hit: the towers, a bridge, the street, the last roofs.
func _touch() -> void:
	var room := city.wide(s)
	if absf(x) > room:
		var way := signf(x)
		var hard := absf(vx)
		x = way * room
		vx = -way * maxf(6.0, hard * 0.55)
		turn_rate = -way * 1.7
		if _safe <= 0.0:
			_hurt(7.0 + clampf(hard * 0.45, 0.0, 9.0), way, "tower")
	var top := city.over(s)
	var low := city.under(s)
	if y > top or y < -low:
		var way := signf(y)
		y = top if way > 0.0 else -low
		vy = -way * maxf(5.0, absf(vy) * 0.5)
		if _safe <= 0.0:
			_hurt(10.0, 0.0, "bridge" if absf(top - 60.0) > 1.0 else "roof")


func _hurt(much: float, side: float, by: String) -> void:
	hits += 1
	hull = maxf(0.0, hull - much)
	_safe = 0.9
	_note("%s -%d -> %d  (s %d x %.1f y %.1f)" % [by, roundi(much), roundi(hull), int(s), x, y])
	_jolt(clampf(much / 12.0, 0.5, 1.4), side)
	hud.hit(clampf(much / 14.0, 0.45, 1.0))
	fx.sparks(side if side != 0.0 else -1.0)
	if hull <= 0.0 and _falling < 0.0:
		_falling = 0.0
		restarts += 1
		_tries[stretch] += 1
		_note("lost")
		hud.fade_out(0.55)


## A knock: the whole picture, the deck, the men.
func _jolt(k: float, side: float) -> void:
	place.rattle(minf(k, 1.0))
	_kick_v += Vector3(-side * 0.9, 0.7, 0.35) * k
	Sfx.play("hull_quake_%d" % (1 + hits % 2), -3.0 + 3.0 * (k - 1.0), 0.05)
	Sfx.play("hull_hit_%d" % (1 + hits % 3), -4.0, 0.08)


# ---------------------------------------------------------------- along the way

func _course(_h: Dictionary, dt: float) -> void:
	if _falling >= 0.0:
		_falling += dt
		if _falling > 0.8:
			hull = maxf(minf(LEAST + 10.0 * (_tries[stretch] - 1), 100.0), hull)
			_to(stretch)
			hud.fade_in(0.5)
		return
	if stretch == 0 and s >= STARTS[1]:
		stretch = 1
		_note("out of the city, hull %d at %.1f" % [roundi(hull), now])
		Sfx.play("goal_done", -10.0)
	elif stretch == 1 and s >= STARTS[2]:
		stretch = 2
		wild = pow(0.8, float(_tries[2]))
		_note("past the guns, hull %d at %.1f" % [roundi(hull), now])
		Sfx.play("goal_done", -10.0)
	if stretch == 0:
		var from := pow(0.8, float(_tries[0]))
		wild = from * (0.78 if calm else lerpf(0.25, 1.25, smoothstep(100.0, 620.0, s)))
		if s > 330.0 and s < 480.0 and _tries[0] == 0 and not hud.talking() and _asked == "":
			_read("stick")
		if s > 585.0 and not calm and not _said.has("breathe"):
			_said.breathe = true
			_open("breathe")
			_read("breathe", true)
		if pages.up == "breathe":
			wild *= 0.7
		if s > VetFlightCity.GUNS - 330.0:
			_read("shoot")
	elif stretch == 1:
		wild = 0.5
		if s > VetFlightCity.ENGINE - 330.0 and not hud.talking():
			_read("seven")
	else:
		wild = pow(0.8, float(_tries[2])) * (0.75 if _steps[2] < 1.0 else 0.55)
		if s > VetFlightCity.ENGINE + 40.0 and not _said.has("engine"):
			_said.engine = true
			_engine_goes()
		if _dead > 0.0:
			_dead = minf(1.0, _dead + dt * 1.6)
			if not _said.has("three") and now > float(_beats.engine) + 0.75:
				_said.three = true
				_open("engine")
				_read("one", true, false)
		if s > VetFlightCity.PLAIN - 330.0 and _said.get("which", "") == "":
			_said.which = "asked"
			_say("Which chapter's landing?")
		if s > VetFlightCity.PLAIN - 160.0 and _said.which == "asked":
			_said.which = "answers"
			_question("which", ["All the rest of them.", "Does it matter?"])
		if s > VetFlightCity.PLAIN + 330.0:
			_flare = clampf(_flare + dt * (0.55 * maxf(you.y, 0.0) - 0.12), 0.0, 1.0)
		if s >= DOWN:
			_down()


# ---------------------------------------------------------------- the pages

func _open(page: String) -> void:
	pages.open(page)
	_page_t = 0.0
	_want_rate = float(SLOWS.get(page, 0.4))
	Sfx.play("job_cloth", -9.0)
	_note("page " + page)


func _close(page: String) -> void:
	pages.shut()
	_want_rate = 1.0
	_note("shut " + page)


func _page(h: Dictionary, dt: float, _sim: float) -> void:
	if pages.up == "":
		return
	_page_t += dt
	var ready_ := _page_t > 0.9
	match pages.up:
		"breathe":
			# in while you hold it, out when you let go, twice
			if ready_ and h.space:
				_breath = minf(1.0, _breath + dt / 1.15)
				if _breath >= 1.0:
					_beats.full = true
			else:
				_breath = maxf(0.0, _breath - dt / 0.95)
				if _breath <= 0.0 and _beats.get("full", false):
					_beats.full = false
					_breaths += 1
			pages.ring(_breath)
			pages.keys([["Space", "Let go: out" if _beats.get("full", false) else "Hold: in", (_breaths + _breath * 0.5 + (0.5 - 0.5 * _breath if _beats.get("full", false) else 0.0)) / 2.0 if _breaths < 2 else 1.0]])
			if _breaths >= 2:
				calm = true
				_close("breathe")
				_read("better")
				Sfx.play("goal_done", -10.0)
			elif _page_t > 14.0:
				_close("breathe")
		"guns":
			pages.keys([["A", "Left!", -1.0], ["D", "Right!", -1.0]])
			if _page_t > 10.0:               # (and he fires)
				_close("guns")
				_shot.t = maxf(_shot.t, float(_shot.secs) - 0.1)
		"engine":
			_three(h, dt, ready_)


# ---------------------------------------------------------------- the guns

func _guns(h: Dictionary, dt: float) -> void:
	if stretch != 1 or _falling >= 0.0:
		return
	if _shot.is_empty():
		if s > VetFlightCity.GUNS + 70.0 and s < VetFlightCity.ENGINE - 170.0:
			_next_shot -= dt
			if _next_shot <= 0.0:
				_aim()
		return
	_shot.t += dt
	if _shot.call == 0 and int(h.call) != 0:
		_shot.call = int(h.call)
		_mouse = Vector2.ZERO
		pages.shout("Left!" if _shot.call < 0 else "Right!", float(_shot.call))
		var good := int(_shot.call) == -int(_shot.gun.side)
		_note("call %s %s" % ["left" if _shot.call < 0 else "right", "good" if good else "WRONG"])
		if pages.up == "guns":
			if good:
				_close("guns")
				_shot.t = maxf(_shot.t, float(_shot.secs) - 0.35)
			else:                                    # the page is still there: read it again
				_shot.call = 0
				_hurt(4.0, float(_shot.gun.side), "wrong")
				return
		_dodge = float(_shot.call) * 0.95
		_dodge_t = 0.0
	if pages.up == "guns":
		_shot.t = minf(_shot.t, float(_shot.secs) * 0.8)
		return
	if not _shot.has("shot") and _shot.t >= float(_shot.secs):
		_fire()
	if _shot.has("shot") and _shot.t >= float(_shot.shot):
		_lands()


func _aim() -> void:
	var side: float = -1.0 if _shots == 0 else ([-1.0, 1.0][randi() % 2])
	var best := {}
	for g in city.guns:
		if g.side == side and g.s > s + 150.0 and g.s < s + 360.0:
			best = g
			break
	if best.is_empty():
		return
	var quick := maxf(0.86, AIM - 0.03 * _shots)
	_shot = {"gun": best, "t": 0.0, "secs": quick + 0.12 * _tries[1], "call": 0}
	fx.warn(best, float(_shot.secs) if _shots > 0 else 0.45)
	Sfx.play("charge_beep", -5.0, 0.0, 0.8 if side < 0.0 else 1.0)
	if _shots == 0 and not _said.has("guns"):
		_said.guns = true
		_open("guns")
		_read("guns", true)
	_shots += 1


func _fire() -> void:
	var good: bool = int(_shot.call) == -int(_shot.gun.side)
	var here := _ship()
	var in_ := 0.32
	var at := here.origin - here.basis.z * v * in_
	if good:
		# where you'd have been
		at -= city.at(s).basis.x * float(_shot.call) * (15.0 + 0.5 * absf(vx))
		at.y += randf_range(-1.0, 5.0)
	var d := at.distance_to(_shot.gun.at)
	fx.shoot(_shot.gun, at, d / in_)
	Sfx.play("turret_shot_%d" % (1 + _shots % 2), -5.0, 0.08)
	_shot.shot = float(_shot.t) + in_
	_shot.at = at
	_shot.good = good


func _lands() -> void:
	var g: Dictionary = _shot.gun
	if _shot.good:
		fx.burst(_shot.at, 8.0, -2.0)
		fx.burst((_shot.at as Vector3) + Vector3(randf_range(-9, 9), randf_range(4, 14), 0) + city.at(s).basis.z * -30.0, 6.0, -7.0)
		_kick_v += Vector3(-float(g.side) * 0.22, 0.12, 0.0)
		place.rattle(0.35)
		Sfx.play("bolt_past_%d" % (1 + _shots % 3), -3.0)
		_note("dodged")
		if not hud.talking():
			_read("dodged")
	else:
		fx.burst(_shot.at, 6.0, 1.0)
		_hurt(13.0, float(g.side), "flak" if int(_shot.call) != 0 else "flak (no call)")
		vx -= float(g.side) * 5.0
		turn_rate -= float(g.side) * 1.0
	_shot = {}
	_next_shot = maxf(0.55, 1.25 - 0.08 * _shots)


# ---------------------------------------------------------------- one engine

const THREE := ["Fuel off", "Nose up", "Lean right"]

func _engine_goes() -> void:
	_dead = 0.25
	hits += 1
	_jolt(1.3, -1.0)
	Sfx.play("boom_ship", -4.0)
	hud.flash(Color(1.0, 0.6, 0.3), 0.5, 0.5)
	fx.fire(1.0)
	fx.sparks(-1.0, 70)
	if _alarm == null:
		_alarm = Sfx.loop("alarm_low", self, -11.0)
	_beats.engine = now
	_note("the engine goes")


## Fuel off (E), nose up (hold S), lean on the good one (hold D), in that order.
func _three(h: Dictionary, dt: float, ready_: bool) -> void:
	var i := 0
	while i < 3 and _steps[i] >= 1.0:
		i += 1
	_wrong = maxf(0.0, _wrong - dt)
	if ready_ and i < 3:
		var does := [bool(h.fuel), float(h.y) > 0.5, float(h.x) > 0.5]
		if does[i]:
			_steps[i] = 1.0 if i == 0 else minf(1.0, _steps[i] + dt / 0.75)
			if _steps[i] >= 1.0:
				_wrong = 0.7                     # (your hand is still on it)
				Sfx.play("switches_%d" % (i + 1), -2.0)
				_note(THREE[i])
				if i < 2:
					_read(["two", "three"][i], true, false)
				else:
					_read("lost_one", true)
				if i == 0:
					fx.fire(0.0)
					Sfx.play("power_down", -8.0)
				if i == 2:
					_close("engine")
					if is_instance_valid(_alarm):
						Sfx.fade_out(_alarm, 0.8)
					_alarm = null
					return
		else:
			for j in 3:
				if j != i and _steps[j] < 1.0 and does[j] and _wrong <= 0.0:
					_wrong = 0.9
					Sfx.play("ui_refused", -4.0)
					_hurt(4.0, -1.0, "wrong order")
	pages.keys([["E", THREE[0], _steps[0], i == 0], ["S", THREE[1], _steps[1], i == 1], ["D", THREE[2], _steps[2], i == 2]])
	if _page_t > 16.0:
		_close("engine")
		_steps = [1.0, 1.0, 1.0]
		_hurt(12.0, -1.0, "too long")
		fx.fire(0.0)


# ---------------------------------------------------------------- what you answer him

func _question(id: String, rows: Array) -> void:
	_asked = id
	_ask_t = 0.0
	pages.ask(rows)


func _talk(h: Dictionary, dt: float) -> void:
	if stretch == 0 and not _said.has("hands") and s > -240.0 and _queue.is_empty() and not hud.talking() and s < 200.0 and _tries[0] == 0:
		_said.hands = true
		if not args.get("quiet", false):
			_question("hands", ["Hands on the stick. I'm right here.", "What does the book say?"])
	if _asked == "":
		return
	_ask_t += dt
	var pick := int(h.pick)
	if pick == 0 and _ask_t > (7.0 if _asked == "hands" else 5.5):
		pages.ask([])
		_asked = ""
		return
	if pick == 0:
		return
	Sfx.play("ui_confirm", -10.0)
	pages.ask([])
	_note("%s: %d" % [_asked, pick])
	match _asked:
		"hands":
			if pick == 1:
				_say("Which one's the stick?", 0.25)
			else:
				_read("hands")
		"which":
			if pick == 2:
				_say("It does to ME, sir!", 0.2)
	_asked = ""


func _words() -> void:
	if _crash >= 0.0:
		return
	var goal := String(GOALS[stretch])
	if stretch == 2 and s > VetFlightCity.PLAIN - 60.0:
		goal = "Land"
	hud.goal(goal, "Hull: %d%%" % ceili(hull))
	# ---- what's in the way, and which key helps
	if pages.up != "" or not pages.asked.is_empty() or _falling >= 0.0:
		hud.prompt()
		return
	if stretch == 1:
		if not _shot.is_empty() and _shot.call == 0:
			hud.prompt("A / D", "Left! / Right!")
		else:
			hud.prompt()
		return
	var ahead := 1.6
	var gone := y + vy * ahead * 0.7
	var top := minf(city.over(s + v * 0.6), city.over(s + v * 1.4))
	var low := minf(city.under(s + v * 0.6), city.under(s + v * 1.4))
	var side := x + vx * 1.0
	if stretch == 2 and s > VetFlightCity.PLAIN + 330.0:
		hud.prompt("S", "Nose up")
	elif gone > top - 1.0:
		hud.prompt("W", "Down")
	elif gone < -low + 1.0:
		hud.prompt("S", "Up")
	elif absf(side) > city.wide(s + v * 0.8) - 3.0:
		hud.prompt("D" if side < 0.0 else "A", "Right" if side < 0.0 else "Left")
	elif stretch == 0 and s > 210.0 and s < 560.0 and _tries[0] == 0:
		hud.prompt("A / D", "Stick")
	else:
		hud.prompt()


# ================================================================ down

## The left wing touches first.
func _down() -> void:
	_crash_at = {"s": s, "x": x, "y": _ship().origin.y - city.ground(), "roll": roll, "v": v, "vx": vx}
	_crash = 0.0
	_note("down, hull %d at %.1f, flare %.2f" % [roundi(hull), now, _flare])
	pages.ask([])
	pages.shut()
	hud.prompt()
	hud.goal("")


const CRASH := 11.6
## When she hits something: [second, how hard, from which side]
const KNOCKS := [[0.0, 0.8, -1.0], [0.45, 0.6, -1.0], [1.15, 1.6, 0.0], [1.9, 0.8, -1.0], [2.5, 1.1, 1.0], [3.2, 0.9, -1.0], [3.9, 1.3, -1.0], [4.6, 0.8, 1.0], [5.3, 1.0, 0.0], [6.1, 0.7, -1.0], [6.9, 1.5, 0.0]]

func _crash_tick(_sim: float, dt: float) -> void:
	var was := _crash
	_crash += dt
	var c := _crash
	for k in KNOCKS:
		if was <= float(k[0]) and c > float(k[0]):
			hits += 1
			_jolt(float(k[1]), float(k[2]))
			hud.hit(0.4 * float(k[1]))
			fx.splash(int(8 + 14 * float(k[1])), float(k[2]), v)
			if float(k[1]) > 0.85:
				fx.sparks(float(k[2]) if k[2] != 0.0 else 1.0, 60)
				Sfx.play("boom_grenade_%d" % (1 + hits % 2), -6.0)
	for e in [[0.0, "drag", "hull_quake_1", 0.0], [1.15, "boom", "boom_big", -2.0], [1.3, "slide", "bridge_fall", -3.0], [1.5, "alarm", "alert_red", -10.0], [3.4, "slide2", "hull_quake_2", -2.0], [6.9, "stop", "boom_ship", -5.0], [7.3, "dead", "power_down", -3.0], [8.4, "tick", "sparks", -12.0], [9.6, "tick2", "sparks", -16.0]]:
		if c > float(e[0]) and not _beats.has(e[1]):
			_beats[e[1]] = true
			Sfx.play(e[2], float(e[3]))
	# how fast she still goes
	v = float(_crash_at.v) * (1.0 - 0.18 * smoothstep(0.0, 1.2, c)) * pow(1.0 - smoothstep(1.0, 7.2, c), 1.25)
	s += v * dt
	fx.earth(dt, 0.45 if c < 1.1 else 1.0, v)
	var power := 1.0 - smoothstep(6.9, 7.4, c) if c > 6.9 else (1.0 if fposmod(c * 9.0, 1.0) > 0.25 * smoothstep(1.0, 1.4, c) else 0.35)
	place.cab.power(power)
	fx.beam = power * (0.25 if fposmod(c * 6.3, 1.0) < 0.3 and c > 1.1 else 1.0)
	place.cab.lamp.light_energy = 0.16 * power
	if c > 9.6 and not _beats.has("fade"):
		_beats.fade = true
		hud.fade_out(1.7)
		for p in [_engine, _wind, _alarm]:
			if is_instance_valid(p):
				Sfx.fade_out(p, 1.5)
	if c > CRASH:
		finish({"how": "won", "hull": maxi(1, roundi(hull))})


## How she lies on the ground as she goes over it: [height, pitch, yaw, roll] (degrees, + nose up, left, left side up).
func _slide(c: float) -> Array:
	var a: Dictionary = _crash_at
	var bump := 0.0
	var tip := 0.0
	var lean := 0.0
	for k in KNOCKS:
		var u := c - float(k[0])
		if u > 0.0:
			var w := float(k[1]) * exp(-u * 3.2)
			bump += w * absf(sin(u * 6.5)) * 0.7
			tip += w * sin(u * 8.0) * 3.0
			lean += -float(k[2]) * w * sin(u * 7.0) * 5.0
	var go := 1.0 - smoothstep(5.5, 7.2, c)
	var high := lerpf(float(a.y), 2.9, smoothstep(0.0, 1.15, c)) + bump
	var left := rad_to_deg(-float(a.roll)) * (1.0 - smoothstep(0.0, 0.3, c)) + 17.0 * smoothstep(0.0, 0.25, c) * (1.0 - smoothstep(0.9, 1.4, c)) + 6.0 * smoothstep(1.2, 3.0, c)
	return [high, 2.0 * go + tip - 7.5 * smoothstep(6.4, 7.2, c), 34.0 * smoothstep(0.2, 6.8, c), left + lean + go * 0.6 * sin(c * 23.0)]


# ================================================================ what you see

## Where she is in the city's own space.
func _ship() -> Transform3D:
	var c := city.at(s)
	if _crash >= 0.0:
		var w := _slide(_crash)
		var at := city.at(s).origin
		at += c.basis.x * (x + float(_crash_at.vx) * 0.6 * (1.0 - exp(-_crash)))
		at.y = city.ground() + float(w[0])
		var flat := Basis(Vector3.UP, c.basis.get_euler().y)
		return Transform3D(flat * Basis.from_euler(Vector3(deg_to_rad(w[1]), deg_to_rad(w[2]), deg_to_rad(w[3]))), at)
	var yaw := -atan2(vx, maxf(v, 20.0)) - 0.05 * sin(roll)
	var pitch := atan2(vy, maxf(v, 20.0)) + 0.05 * stick.y
	return Transform3D(c.basis * Basis.from_euler(Vector3(pitch, yaw, -roll)), c.origin + c.basis.x * x + c.basis.y * y)


func _picture(dt: float, sim: float) -> void:
	var at := _ship()
	var e := at.basis.get_euler()
	place.fly.pos = at.origin - Vector3(0, 4.6, -7.5)
	place.fly.rot = Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z))
	place.trim.roll = stick.x
	place.trim.pitch = stick.y
	place.trim.gas = clampf(0.35 + (v - 40.0) / 70.0, 0.0, 1.0)
	place.rattle(0.10 + 0.10 * _dead)
	# ---- him: down at the book, up at what's coming
	if _crash >= 0.0:
		place.heed = Vector2(0.0, 6.0) if _crash < 7.6 else Vector2(-34.0, 4.0)
		place.bow = 7.0 * (1.0 - smoothstep(7.2, 8.4, _crash))
	elif (_reads > 0.0 or pages.up != "") and fposmod(now, 2.9) < 2.0 or (stretch == 0 and s < -120.0):
		# (a line, and up at what's coming, and down for the next)
		place.heed = Vector2(0.0, 26.0)
		place.bow = 3.0
	else:
		place.heed = Vector2(8.0 * -signf(stick.x) * smoothstep(0.3, 0.9, absf(stick.x)), 1.0 + (9.0 if fposmod(now, 6.1) < 0.9 else 0.0))
		place.bow = 3.5
	place.drop_in(now if stretch == 0 and int(args.get("stretch", 0)) == 0 else 99.0)
	if place._dropped:         # (what throws you throws him as well)
		place.lie_over = Vector2(_kick.x * 105.0, _kick.y * 85.0)
	place.tick(dt)
	city.show_from(s)
	fx.tick(sim, s, x, v, Vector2(vx, vy) / maxf(v, 20.0) * 0.4, 1.0)
	# ---- you
	var hurry := smoothstep(40.0, 85.0, v)
	cam.fov = lerpf(cam.fov, 70.0 + 5.0 * hurry - 3.0 * float(pages.up != ""), 1.0 - exp(-3.0 * dt))
	if _crash < 0.0:
		if stretch == 0 and s < -205.0 and args.get("stretch", 0) == 0 and restarts == 0:
			_look_to = Vector2(-50.0, -10.0)
		elif pages.up == "breathe" and _page_t < 1.7:
			_look_to = Vector2(-30.0, -12.0)      # (what has he got there?)
		elif not pages.asked.is_empty():
			_look_to = Vector2(-13.0, -3.0)
		else:
			var b := city.bend(s + v * 1.0)
			_look_to = Vector2(clampf(b * 1900.0, -6.0, 6.0), -2.5)
	else:
		_look_to = Vector2(0.0, -3.0) if _crash < 8.0 else Vector2(-30.0, -7.0)
	_look = _look.lerp(_look_to, 1.0 - exp(-(2.2 if absf(_look_to.x - _look.x) < 25.0 else 1.7) * dt))
	_kick_v += (-_kick * 95.0 - _kick_v * 9.0) * dt
	_kick += _kick_v * dt
	var shake: float = place._shake
	var d := func(f: float, k: float) -> float: return sin(now * f + k) * 0.6 + sin(now * f * 1.7 + k * 2.3) * 0.4
	var g := clampf(turn_rate, -2.0, 2.0) * 0.012
	var pos := VetCockpitKit.EYE + Vector3(g, 0.0, 0.0) + _kick * Vector3(0.55, 0.5, 0.4) + Vector3(d.call(31.0, 0.0), d.call(37.0, 1.0), 0.0) * 0.006 * shake
	var rot := Vector3(deg_to_rad(_look.y) + _kick.y * 0.28 + 0.012 * shake * d.call(29.0, 2.0), deg_to_rad(-_look.x) - _kick.x * 0.25 + 0.010 * shake * d.call(23.0, 4.0), roll * 0.16 - _kick.x * 0.5 + 0.012 * shake * d.call(19.0, 5.0))
	cam.transform = Transform3D(Basis.from_euler(rot), pos)
	if is_instance_valid(_engine):
		_engine.pitch_scale = clampf(0.75 + 0.45 * v / CRUISE + 0.12 * stick.y - 0.18 * _dead, 0.4, 1.6)
	if is_instance_valid(_wind):
		_wind.pitch_scale = clampf(0.7 + 0.6 * v / CRUISE, 0.4, 1.8)
		_wind.volume_db = lerpf(-34.0, -13.0, hurry)
