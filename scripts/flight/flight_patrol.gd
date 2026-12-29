class_name FlightPatrol
extends FlightPart
## What Commander Minks sends you out for (Wings.offer), a few minutes each:
##   scouts    droid fighters near the Mixoo-1, in waves
##   posts     three listening posts among the rocks, with fighters asleep by them
##   courier   a droid shuttle with a clock on it: shoot out its engines
##   course    no orders: rings against the clock
## With a wing pilot you hear where they come from. Alone you get your orders
## and nothing else, and one more of them goes for you at a time. In a bad
## fight he may need you as well (FlightHelp).
##
## args: as for FlightPart, and kind, level (0 to 4), best (the course, seconds).

const WAVES := [[4, 4], [4, 5], [4, 5, 5], [5, 5, 6], [6, 6, 7]]
const POSTS := [Vector3(-78, 12, -196), Vector3(58, -26, -268), Vector3(176, 22, -190)]
const JUMP := [100.0, 95.0, 90.0, 85.0, 80.0]        ## the courier's clock
const COURSE := [Vector3(0, -8, -46), Vector3(-10, -2, -98), Vector3(-50, 12, -140), Vector3(-106, 20, -130), Vector3(-140, 10, -84), Vector3(-136, -8, -28),
	Vector3(-104, -18, 22), Vector3(-60, -6, 58), Vector3(-14, 14, 64), Vector3(26, 18, 38), Vector3(18, 5, -2)]
const LAPS := 3
const NUMBER := ["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"]

var kind := "scouts"
var level := 0
var won := false
var stage := 0
var wait := -1.0
var posts: Array = []                ## {node, mark, guards, up}
var courier: Node3D
var clock := 0.0                     ## the courier's, or yours on the course
var rings: Array[FlightRing] = []
var ring := 0
var _way := 0.0
var _pace := 0.0
var _bank := 0.0
var _engines: Array = []
var _gone := -1.0
var _spin := Vector3.ZERO
var _going := false
var _was := Vector3.ZERO
var _guards: Array = []
var _turned := false
var _limps := false


func build() -> void:
	kind = String(args.get("kind", "scouts"))
	level = clampi(int(args.get("level", 0)), 0, WAVES.size() - 1)
	w.on_you = (3 if level >= 3 else 2) + int(w.mate == null)
	w.expect(["vulture"] + (["trifighter"] if level >= 1 else []) + (["hyena"] if level >= 3 else []))
	match kind:
		"scouts":
			w.belt(Vector3(-190, -20, -230), Vector3(170, 30, -300), 150, 46.0, 20.0, _off_road)
		"posts": _put_posts()
		"courier": _put_courier()
		"course": _put_rings()


## Nothing lies before the hangar.
func _off_road(at: Vector3, r: float) -> bool:
	return at.distance_to(bay) > 70.0 + r


## The first of these comes apart in the middle of play (ListeningPost._break).
func later() -> Array:
	return [[CineKit.shader_mat(ListeningPost.TORN, {}), false, true]] if kind == "posts" else []


func start() -> void:
	live = true
	may_land = true              # (whenever you like, but right under her: E is the roll as well)
	reach = 13.0
	match kind:
		"scouts":
			minks(["Vulture scouts in our orbit, sir, and they're counting our guns. Shoot them down.", "Droid scouts, sir. They've seen the ship. I'd rather they didn't tell anybody.", "Contacts, sir. Scouts by the look of it. None of them goes home."].pick_random())
			wait = 2.4
			hud.goal("Neutralise all hostiles")
		"posts":
			minks(["Three listening posts in those rocks, sir. They hear everything we say. Destroy them.", "There's something in those rocks that knows our codes, sir. Three of them. Destroy them all."].pick_random())
			_count_posts()
		"courier":
			minks(["A droid courier, sir, on its way to its jump point. Shoot out the engines. I want what it's carrying.", "That shuttle's carrying orders, sir. Shoot out its engines before it jumps."].pick_random())
			clock = JUMP[level]
			_going = true
		"course":
			_was = w.ship.position
			mate_says("After you, sir.")


func minks(text: String, now := false) -> void:
	say("minks", "Cmdr. Minks", text, now)


## What your wing pilot sees and you should know. With a droid behind him he has
## no eyes for it: Commander Minks says it instead, once he has said where he is.
func _spots(text: String, now := false) -> void:
	if help != null and help.called:
		minks(text, now and not hud.talking())
	else:
		mate_says(text, now)


func step(dt: float) -> void:
	match kind:
		"scouts": _do_scouts(dt)
		"posts": _do_posts(dt)
		"courier": _do_courier(dt)
		"course": _do_course(dt)
	if not won and not _limps and kind != "course" and w.ship.hull < float(w.ship.stats.hull) * 0.35:
		_limps = true
		if not may_land or reach < LAND:
			hud.ways = [{"at": bay, "text": "Hangar"}]
		if w.mate_up():
			_spots("She won't take much more, sir. Hangar's open.", true)
		else:
			minks("Hangar's open if you need it, sir.", true)


func outcome() -> String:
	return "won" if won else "home"


## The orders are carried out: home.
func _done(lines: Array) -> void:
	won = true
	minks(lines.pick_random())
	open_bay()
	hud.goal("Land", "Hangar: Mixoo-1")


## A mixed bag of so many: the more of these you've flown, the worse they are.
func _come(many: int, at: Vector3, way: Vector3) -> Array:
	var out := []
	var tri := clampi(level, 0, 3) if level >= 1 else 0
	var hy := 1 if level >= 3 and stage > 0 else 0
	var x := way.cross(Vector3.UP).normalized()
	for i in many:
		var k := "trifighter" if i < tri else ("hyena" if i < tri + hy else "vulture")
		var f := w.droid(k, at + x * ((i % 4) - 1.5) * 5.0 + Vector3.UP * (randf_range(-1.5, 1.5) + floorf(i / 4.0) * 2.5) - way * floorf(i / 4.0) * 6.0, way)
		f.speed = 24.0
		w._new_prey(f)
		out.append(f)
	return out


func _hostiles() -> int:
	return w.left()


# ================================================================ scouts

func _do_scouts(dt: float) -> void:
	var waves: Array = WAVES[level]
	if wait >= 0.0:
		wait -= dt
		if wait < 0.0:
			_wave(waves)
	if stage == 0:
		return
	var n := _hostiles()
	if not won:
		# (your wing pilot has them on his screen; alone you find out)
		hud.goal("Neutralise all hostiles", ("Wave: %d/%d\n" % [stage, waves.size()] if w.mate_up() else "") + "Remaining hostiles: %s" % (str(n) if stage >= waves.size() or w.mate_up() else "Unknown"))
	if wait < 0.0 and not won:
		if stage < waves.size() and n <= 1:
			wait = 1.6
		elif stage >= waves.size() and n == 0:
			_done(["Screen's clear. Come home, sir.", "That's all of them, sir. Hangar's open.", "Nothing left out there but you, sir. Come home."])


func _wave(waves: Array) -> void:
	var many: int = waves[stage]
	var a := w.ship.position
	var from: Vector3
	if stage == 0:
		from = Vector3(randf_range(-60, 60), 26, -250)
	else:
		# from a side of you that they weren't on yet, not through your ship
		var yaw: float = w.ship.yaw + [1.7, -1.7, 2.6].pick_random()
		from = a + Vector3(-sin(yaw), 0.22, -cos(yaw)).normalized() * 190.0
		from = from.limit_length(EDGE - 30.0)
	_come(many, from, (a - from).normalized())
	stage += 1
	if w.target == null and stage == 1:
		w.next_target()
	if stage == 1:
		mate_says("%s of them, sir, %s. I'm with you." % [NUMBER[many], side_of(from)])
	else:
		_spots("%s more, sir, %s!" % [NUMBER[many], side_of(from)], true)


# ================================================================ listening posts

func _put_posts() -> void:
	w.belt(Vector3(-170, 6, -200), Vector3(260, 6, -236), 250, 44.0, 24.0, func(at: Vector3, r: float) -> bool:
		return _off_road(at, r) and POSTS.all(func(p): return at.distance_to(p) > 15.0 + r))
	for i in POSTS.size():
		var at: Vector3 = POSTS[i]
		var r := ListeningPost.new()
		w.add_child(r)
		r.position = at
		r.rotation = Vector3([0.1, -0.14, 0.2][i], 0.7 + i * 2.2, [0.12, -0.2, 0.16][i])
		var post := {"node": r, "guards": [], "up": true}
		post["mark"] = w.mark("Listening post", func(): return r.global_position, 55.0 + 9.0 * level, 1.7, {"guns": 3 + mini(level, 2), "node": r})
		# rocks of its own to hide by, and who sleeps on them
		for k in 2 + int(level >= 2):
			var a := TAU * (k / 3.0 + i * 0.21)
			var out := Vector3(cos(a), 0.25 * sin(a * 2.0), sin(a)).normalized()
			var big := 2.6 + 1.3 * fmod(i * 0.37 + k * 0.61, 1.0)
			var rock_at := at + out * (11.0 + big)
			var rock := w.rock(rock_at, big)
			var up := (out * 0.35 + Vector3.UP).normalized()
			post.guards.append(w.asleep("trifighter" if level >= 2 and k == 0 else "vulture", rock_at + up * (w.rock_out(rock, up) + 0.45), up.cross(out).normalized(), up))
		w.solids.append({"ends": func(): return [r.global_position + r.global_basis.y.normalized() * -0.9, r.global_position + r.global_basis.y.normalized() * 3.0], "r": 1.25, "of": r})
		posts.append(post)
	w.mark_hit.connect(func(m: Dictionary, _torpedo: bool): _stir(m))
	w.mark_down.connect(_post_down)


func _stir(m: Dictionary) -> void:
	for p in posts:
		if p.mark == m and not p.guards.is_empty():
			# (one of them may have seen you coming)
			var slept: bool = p.guards.any(func(f): return f.state == FlightFlyer.SLEEP)
			var many: int = p.guards.filter(func(f): return f.state == FlightFlyer.SLEEP or f.awake()).size()
			for f: FlightFlyer in p.guards:
				w.wake(f)
			p.guards = []
			if slept and _once("stir", 20.0):
				_spots("%s coming off those rocks, sir!" % ("One fighter" if many == 1 else "%s fighters" % NUMBER[many]), true)


func _post_down(m: Dictionary) -> void:
	for p in posts:
		if p.mark == m:
			_stir(m)
			p.up = false
			(p.node as ListeningPost).down(w.fx)
			w.solids = w.solids.filter(func(s): return s.of != p.node)
			w.cam.shake = maxf(w.cam.shake, 1.0)
	_count_posts()
	var n: int = posts.reduce(func(k, p): return k + int(not p.up), 0)
	if n < POSTS.size():
		_spots(["That's one off the air.", "Two down. One to go, sir."][n - 1])


func _count_posts() -> void:
	hud.goal("Destroy listening posts", "Listening posts: %d/%d" % [posts.reduce(func(k, p): return k + int(not p.up), 0), POSTS.size()])


func _do_posts(dt: float) -> void:
	for p in posts:
		(p.node as ListeningPost).frame(dt, w.ship.position)
	if won:
		return
	# (fly close by and they wake up too)
	for p in posts:
		if not p.guards.is_empty() and p.node.global_position.distance_to(w.ship.position) < 46.0:
			_stir(p.mark)
	if posts.any(func(p): return p.up):
		return
	var n := w.awake()
	if n > 0:
		hud.goal("Neutralise all hostiles", "Remaining hostiles: %d" % n)
	else:
		_done(["Quiet at last. Come home, sir.", "They've gone deaf, sir. Well done. Come home."])


# ================================================================ the courier

const COURIER := 0.34
const ROUND := 236.0

func _put_courier() -> void:
	w.belt(Vector3(-240, 0, -170), Vector3(240, 0, -250), 210, 40.0, 26.0, func(at: Vector3, r: float) -> bool:
		if not _off_road(at, r):
			return false
		for i in 60:
			if _course_at(i * 0.105).distance_to(at) < r + 9.0:
				return false
		return true)
	courier = SeparatistShuttle.create()
	courier.scale = Vector3.ONE * COURIER
	SeparatistShuttle.set_ramp(courier, 0.0)
	SeparatistShuttle.set_legs(courier, 0.0)
	SeparatistShuttle.engines(courier, 1.0)
	w.add_child(courier)
	_way = PI - 0.62
	_pace = 24.0
	for i in 2:
		var at := SeparatistShuttle.spot(courier, "Engine%d" % (i + 1)).origin
		var e := CineKit.engine(at + Vector3(0, 0, 0.25), 0.42, SeparatistShuttle.FIRE, i * 2.0)
		courier.add_child(e)
		_engines.append({"fire": e, "mark": w.mark("Engine", func(): return courier.global_transform * at, 72.0 + 7.0 * level, 1.15, {"e": i, "vel": _drift}), "at": at})
	w.mark("Tail gun", func(): return courier.global_transform * Vector3(0, 5.2, 2.0), 9e9, 0.0, {"shown": false, "lock": false, "guns": 2})
	w.mark_down.connect(_engine_out)
	w.solids.append({"ends": func(): return [courier.global_transform * Vector3(0, 3.0, -4.6), courier.global_transform * Vector3(0, 3.0, 4.6)], "r": 1.1, "of": courier})
	_fly_courier(0.0001)
	# who goes with it
	for k in 2 + level:
		var f := w.droid("trifighter" if level >= 2 and k < level - 1 else "vulture", courier.position + courier.basis.z.normalized() * (9.0 + 3.0 * k) + courier.basis.x.normalized() * (4.0 if k % 2 else -4.0), -courier.basis.z.normalized())
		f.speed = 24.0
		f.state = FlightFlyer.LOOSE
		f.t = 3.0 + k
		_guards.append(f)


func _course_at(a: float) -> Vector3:
	var r := ROUND + 26.0 * sin(a * 1.7)
	return Vector3(sin(a) * r, 20.0 * sin(a * 2.3) + 4.0, cos(a) * r)


func _fly_courier(dt: float) -> void:
	var here := _course_at(_way)
	var way := (_course_at(_way + 0.01) - here).normalized()
	_way += _pace * dt / ROUND
	var turn := way.cross((_course_at(_way + 0.06) - _course_at(_way + 0.05)).normalized()).y
	_bank = lerpf(_bank, clampf(turn * 5.0, -0.5, 0.5) + 0.06 * sin(t * 1.3), 1.0 - exp(-dt * 2.0))
	courier.position = here
	courier.basis = (Basis.looking_at(way, Vector3.UP) * Basis(Vector3.BACK, _bank)).scaled(Vector3.ONE * COURIER)


func _engine_out(m: Dictionary) -> void:
	if not m.has("e"):
		return
	var e: Dictionary = _engines[int(m.e)]
	(e.fire as Node3D).hide()
	w.boom(m.spot.call(), 3.2, _drift())
	var out: int = _engines.reduce(func(n, x): return n + int(not x.mark.alive), 0)
	SeparatistShuttle.engines(courier, 0.5 if out == 1 else 0.0)
	if out == 1:
		_spots("One engine's out! It's slowing down.", true)
	else:
		_going = false
		for x in w.marks:
			if x.name == "Tail gun":
				x.alive = false
		_spin = Vector3(randf_range(0.05, 0.1), randf_range(0.1, 0.18), randf_range(-0.2, 0.2))


func _drift() -> Vector3:
	return -courier.basis.z.normalized() * _pace


func _do_courier(dt: float) -> void:
	if courier == null:
		return
	var out: int = _engines.reduce(func(n, x): return n + int(not x.mark.alive), 0)
	if _gone >= 0.0:
		if _streaks(dt):
			minks(["It's gone, sir. Come home. There'll be another.", "Jumped. Next one won't, sir. Come home."].pick_random(), true)
			open_bay()
			hud.goal("Land", "Hangar: Mixoo-1")
		return
	if _going:
		_pace = move_toward(_pace, 25.0 + level * 0.5 if out == 0 else 17.0, dt * 6.0)
		_fly_courier(dt)
		clock -= dt
		hud.goal("Shoot out engines", "Engines: %d/2\nJump: %d:%02d" % [out, int(maxf(clock, 0.0)) / 60, int(maxf(clock, 0.0)) % 60])
		if clock < 15.0 and _once("jump", 999.0):
			Sfx.play("alarm_low", -8.0)
			_spots("It's lining up to jump, sir!", true)
		if clock <= 0.0:
			_going = false
			_gone = 0.0
			for m in w.marks:
				m.alive = false
				m.hp = 0.0
			Sfx.play("hyper_out", -2.0)
		return
	_tumbles(dt)
	if not won:
		var n := w.awake()
		if n > 0:
			if _once("rest", 999.0):
				minks("Good. A gunship's on its way to it. Keep those fighters off, sir.", true)
			hud.goal("Neutralise all hostiles", "Remaining hostiles: %d" % n)
		else:
			_done(["The gunship has it, sir. Come home.", "That's our mail now, sir. Come home."])


## It jumps: a streak, and it isn't there any more. True as it goes.
func _streaks(dt: float) -> bool:
	_gone += dt
	var k := _gone / 0.32
	courier.position += -courier.basis.z.normalized() * dt * lerpf(30.0, 900.0, k * k)
	courier.scale = Vector3(COURIER, COURIER, COURIER * (1.0 + 9.0 * k * k))
	if k < 1.0:
		return false
	w.fx.flash(courier.position, 14.0, Color(0.75, 0.88, 1.0), 0.35, 1.0)
	courier.queue_free()
	courier = null
	w.marks.clear()
	w.solids.clear()
	return true


## Dead in space: it goes on by itself, slower and slower, and burns.
func _tumbles(dt: float) -> void:
	_pace = move_toward(_pace, 3.0, dt * 5.0)
	courier.position += _drift() * dt
	courier.basis = Basis.from_euler(_spin * dt) * courier.basis
	if randf() < dt * 7.0:
		var e: Dictionary = _engines[randi() % 2]
		w.fx.fire(courier.global_transform * (e.at as Vector3), randf_range(1.2, 2.6), randf_range(0.8, 1.5), _drift() * 0.5)


func drift(dt: float) -> void:
	for p in posts:
		(p.node as ListeningPost).frame(dt, w.ship.position)
	if courier == null:
		return
	if _gone >= 0.0:
		_streaks(dt)
	elif _going:
		_fly_courier(dt)
	else:
		_tumbles(dt)


# ================================================================ the course

func _put_rings() -> void:
	var n := COURSE.size()
	for i in n:
		# (the last looks at the first again)
		var g := FlightRing.new()
		w.add_child(g)
		g.hang(COURSE[i], ((COURSE[(i + 1) % n] as Vector3) - (COURSE[posmod(i - 1, n)] as Vector3)).normalized())
		g.visible = i < 4
		rings.append(g)
	w.belt(Vector3(-200, 10, -60), Vector3(120, 16, -180), 170, 40.0, 24.0, func(at: Vector3, r: float) -> bool:
		if not _off_road(at, r * 0.5) and at.distance_to(bay) < 40.0 + r:
			return false
		for i in n:
			if Geometry3D.get_closest_point_to_segment(at, COURSE[i], COURSE[(i + 1) % n]).distance_to(at) < 9.0 + r:
				return false
		return true, 11)


static func time_text(s: float) -> String:
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


func _do_course(dt: float) -> void:
	var now := w.ship.position
	var n := rings.size()
	for i in n:
		if rings[i].visible:
			rings[i].frame(dt, i == ring % n and ring < n * LAPS)
	var best := float(args.get("best", 0.0))
	if ring >= n * LAPS:
		return
	if ring > 0:
		clock += dt
	var g := rings[ring % n]
	if g.between(_was, now) == 1:
		g.passed = true
		ring += 1
		if ring + 3 < n * LAPS and ring + 3 >= 4:
			rings[(ring + 3) % n].again()
		Sfx.play("capture_step", -6.0, 0.0, 1.0 + (ring % n) * 0.03)
	_was = now
	var more := "Lap: %d/%d\nTime: %s" % [mini(ring / n + 1, LAPS), LAPS, time_text(clock)]
	if best > 0.0:
		more += "\nBest time: %s" % time_text(best)
	hud.goal("Fly through rings", more)
	if ring >= n * LAPS:
		won = true
		var first := best <= 0.0
		hud.goal("Land", "Time: %s\nBest time: %s" % [time_text(clock), time_text(clock if first else minf(best, clock))])
		Sfx.play("goal_done", -4.0)
		if not first and clock < best:
			minks("New best time, sir. Not that anybody's counting. I am.")
		else:
			minks("Hangar's open whenever you've had enough, sir.")
		open_bay()
		return
	var at := rings[ring % n].global_position
	hud.ways = [{"at": at, "text": "Ring"}] if now.distance_to(at) > 26.0 or not w.cam.is_position_in_frustum(at) else []


func finish(res := {"how": "won"}, wait_ := 0.7) -> void:
	res = res.duplicate()
	res["kind"] = kind
	if kind == "course" and won:
		res["time"] = clock
	super(res, wait_)


func skip() -> void:
	won = true
	finish({"how": "won"}, 0.2)
