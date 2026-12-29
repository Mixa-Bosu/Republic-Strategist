class_name FlightLesson
extends FlightPart
## Hunker's lesson, once, the first time you take her out: rings round the
## Mixoo-1, the boost, rolling out of his shots, guns, a torpedo, and then the
## wreck he picked turns out to have somebody asleep on it.

const RINGS := [
	[Vector3(-4, -7, -44), Vector3(-0.35, -0.05, -1)], [Vector3(-30, -2, -66), Vector3(-0.9, 0.25, -0.35)], [Vector3(-54, 10, -40), Vector3(-0.2, 0.25, 1)],
	[Vector3(-44, 15, 6), Vector3(0.55, 0.0, 1)], [Vector3(-10, 13, 36), Vector3(1, -0.05, 0.25)], [Vector3(28, 6, 24), Vector3(0.65, -0.3, -1)]]
const WRECK := Vector3(130, -16, -190)

var at := ""                         ## which part of the lesson
var at_t := 0.0
var rings: Array[FlightRing] = []
var ring := 0
var wreck: ShipRig
var core: Dictionary
var asleep: Array[FlightFlyer] = []
var _missed := 0.0
var _rolls := 0
var _volley := -1.0
var _volleys := 0
var _rolled := false
var _step := 0
var _seen_t := 0.0
var _was := Vector3.ZERO
var _ring_mark := []
var _embers := 0.0


func build() -> void:
	no_end = true
	help.by_chance = false           # (once, near the end of the fight)
	help.lines = {
		"call": ["One's got on my tail, sir! Shoot him off me! I'm %s!"],
		"still": ["Any time you like, sir! It's getting warm back here!"],
		"free": ["HA! Beautiful! When your wing pilot shouts like that, sir, that's what it means."],
		"lost": ["That's me done, sir."]}
	w.still = true
	w.on_you = 2
	for r in RINGS:
		var g := FlightRing.new()
		w.add_child(g)
		g.hang(r[0], (r[1] as Vector3).normalized())
		g.hide()
		rings.append(g)
	w.expect(["vulture"])
	wreck = w.rig("munificent", "cis", WRECK, 118.0)
	wreck.rotation.x = 0.34
	wreck.rotation.z = -0.5
	wreck.engines(false, 0.0)
	wreck.power = 0.0
	wreck._throttle(0.0)
	if wreck.lamps:
		wreck.lamps.hide()
	core = w.mark("Reactor", func(): return wreck.to_world(wreck.on_hull(Vector3(0.0, 0.05, -0.12))), 50.0, 3.4, {"shown": false, "lock": false})
	for i in 5:
		var p: Array = _perch(i)
		asleep.append(w.asleep("vulture", p[0], p[1], p[2]))


## Where one sits on her, folded up: a place, where it looks, its up.
func _perch(i: int) -> Array:
	var goal: Vector3 = wreck.to_world(wreck.on_hull(Vector3([-0.05, 0.05, 0.0, -0.03, 0.06][i], 0.2, [0.10, 0.16, 0.24, 0.32, -0.02][i])))
	var n := wreck.hit_point(goal)
	var up: Vector3 = n[1]
	var way := up.cross(wreck.global_basis.x).normalized().rotated(up, i * 1.3)
	return [(n[0] as Vector3) + up * 0.45, way, up]


func later() -> Array:
	return [[CineKit.shader_mat(ShipRig.BURN_SHADER, {}), true, true]]


func start() -> void:
	live = true
	_go_on("rings")


func may(what: String) -> bool:
	var order := ["rings", "chase", "roll", "guns", "torpedo", "woken", "fight", "home"]
	return order.find(at) >= {"boost": 1, "roll": 2, "guns": 3, "torpedo": 4}[what]


func hunker(text: String, now := false) -> void:
	say("hunker", "Sgt. Hunker", text, now)


func _go_on(to: String) -> void:
	at = to
	at_t = 0.0
	_step = 0
	hud.prompt()
	hud.ways = []
	hud.drop_queue()
	match to:
		"rings":
			hunker("Stick's yours, sir. I've hung some rings round the ship. Fly through them.")
			for g in rings:
				g.show()
			_was = w.ship.position
			hud.prompt("Mouse", "Steer")
		"chase":
			hunker("Ha! You've done this before, sir. ...Have you?")
			hunker("Now the good part. Shift, and don't let go till you've caught me!")
			hud.goal("Catch Hunker")
			hud.prompt("Shift", "Boost")
			w.mate.state = FlightFlyer.AWAY
			_run_ahead()
		"roll":
			hunker("That's cheating! I only had a head start because I cheated!", true)
			hunker("Now I shoot at you. Training bolts, sir. You'll only feel it in your teeth.")
			hud.goal("Roll out of fire", "Shots: 0/3")
			w.mate.state = FlightFlyer.FORM
			w.mate.slot = Vector3(1.5, 2.2, 20.0)
			_volley = -7.5
		"guns":
			hunker("Remember that one, sir. The droids don't use training bolts.")
			hunker("Now, vultures! Dead ones. I painted faces on them. Shoot the faces.")
			w.mate.slot = Vector3(5.4, 0.6, 1.0)
			_targets()
			hud.goal("Destroy targets", "Targets: 0/4")
			hud.prompt("Left click", "Fire")
		"torpedo":
			hunker("That was my favourite face. Good shooting, sir.", true)
			hunker("See that wreck? She's been drifting here for weeks. Put a torpedo in her reactor.")
			core.shown = true
			core.lock = true
			hud.goal("Destroy reactor")
			hud.prompt("Hold right click", "Lock on")
			w.torpedoes = maxi(w.torpedoes, 4)
		"fight":
			core.shown = false
			w.still = false
			w.mate.aim = 0.034             # (he leaves you some)
			w.mate.rate = 0.6
			hunker("Sir. That's not scrap coming off her. They're AWAKE!", true)
			hud.goal("Neutralise all hostiles", "Remaining hostiles: 5")
			w.torpedoes = maxi(w.torpedoes, 4)
			Sfx.play("space_alert", -8.0)
		"home":
			hunker("Ha! All of them! Did you see that? Somebody write that down!")
			open_bay()
			hud.goal("Land", "Hangar: Mixoo-1")


func step(dt: float) -> void:
	at_t += dt
	w.mate.hp = maxf(w.mate.hp, w.mate.full * 0.4)       # (he stays to the end of his own lesson)
	for i in rings.size():
		if rings[i].visible:
			rings[i].frame(dt, at == "rings" and i == ring)
	match at:
		"rings": _do_rings()
		"chase": _do_chase()
		"roll": _do_roll(dt)
		"guns": _do_guns()
		"torpedo": _do_torpedo()
		"woken": _do_woken()
		"fight": _do_fight()
		"home": _do_home()
	_burning(dt)


# ================================================================ one: the rings

func _do_rings() -> void:
	var now := w.ship.position
	var g := rings[ring]
	var how := g.between(_was, now)
	_was = now
	if how == 1:
		g.passed = true
		ring += 1
		Sfx.play("capture_step", -6.0, 0.0, 1.0 + ring * 0.05)
		if ring == 1:
			hud.prompt("W / S", "Faster / slower")
		elif ring == 2:
			hunker("Don't fight her. Look where you want to go, and she comes along.")
		elif ring == 3:
			hud.prompt("A / D", "Slide sideways")
		elif ring == 5:
			hud.prompt()
		if ring >= rings.size():
			_go_on("chase")
			return
	elif how == -1:
		_missed = t
		if _once("missed", 12.0):
			hunker("Missed it, sir. Round again. It's not going anywhere.")
	hud.goal("Fly through rings", "Rings: %d/%d" % [ring, rings.size()])
	hud.ways = [{"at": rings[ring].global_position, "text": "Ring"}] if now.distance_to(rings[ring].global_position) > 26.0 or not w.cam.is_position_in_frustum(rings[ring].global_position) else []


# ================================================================ two: the boost

## He goes round the ship in a wide ring, faster than you can without boost.
func _run_ahead() -> void:
	var p := w.mate.pos
	var a := atan2(p.x, p.z) + 0.55
	w.mate.wp = Vector3(sin(a) * 86.0, 6.0 + sin(a * 2.0) * 9.0, cos(a) * 86.0)
	w.mate.t = 1.0


func _do_chase() -> void:
	_run_ahead()
	hud.ways = [{"at": w.mate.pos, "text": "Hunker"}]
	# (he never quite gets away from somebody who tries)
	var d := w.mate.pos.distance_to(w.ship.position)
	w.mate.speed = minf(w.mate.speed, lerpf(38.0, 25.0, smoothstep(6.0, 26.0, at_t)) if d < 60.0 else 26.0)
	if at_t > 2.5 and d < 11.0:
		hud.prompt()
		_go_on("roll")
	elif at_t > 22.0 and _once("slow", 14.0):
		hunker("I'm slowing down, sir! I'm practically parked!")


# ================================================================ three: his guns

func _do_roll(dt: float) -> void:
	_volley += dt
	if w.ship.rolling() and _volley > -0.25 and _volley < 1.0:
		_rolled = true
	if _volley >= -0.45 and _volley - dt < -0.45:
		hud.prompt("Q / E", "Roll")
		Sfx.play("target_ping", -5.0, 0.0, 1.3)
		if _volleys == 0:
			hunker("Now, sir! Roll!", true)
	if _volley >= 0.0 and _volley < 0.5:
		var n := int(_volley / 0.12)
		if n != int((_volley - dt) / 0.12) or _volley - dt < 0.0:
			_training_bolt()
	if _volley >= 1.05:
		_volleys += 1
		hud.prompt()
		if _rolled:
			_rolls += 1
			Sfx.play("capture_step", -6.0, 0.0, 1.0 + _rolls * 0.08)
			if _rolls == 1:
				hunker("Clean through! Again!")
		elif _once("teeth", 9.0):
			hunker(["Teeth, sir? Told you. Roll when the word comes up.", "Q or E, sir. Not a letter to your mother, just the one."][_volleys % 2])
		hud.goal("Roll out of fire", "Shots: %d/3" % _rolls)
		_rolled = false
		_volley = -2.0 - randf() * 0.8
		if _rolls >= 3:
			_go_on("guns")


func _training_bolt() -> void:
	for i in 2:
		var from: Vector3 = w.mate.node.global_transform * StarFighter.MUZZLES[i]
		var goal := w.ship.position + w.ship.vel * (from.distance_to(w.ship.position) / 125.0) + Vector3(randfn(0, 0.25), randfn(0, 0.25), randfn(0, 0.25))
		w.shoot(from, (goal - from).normalized(), false, 0.9, Color(0.35, 1.0, 0.8), 125.0, 70.0, 0.12)
		w.fx.flash(from, 0.8, Color(0.4, 1.0, 0.85), 0.08, 0.7, 0.2, 0.0, w.mate.vel)
	Sfx.play_from("stun_shot", self, w.mate.pos, -2.0, 0.08)


# ================================================================ four: dead ones

func _targets() -> void:
	var b: Basis
	var middle: Vector3
	for turn in [0.0, 1.0, -1.0, 2.0, -2.0, PI]:
		# (clear of the Mixoo-1, and of the wreck)
		b = Basis.from_euler(Vector3(0, w.ship.yaw + turn, 0))
		middle = w.ship.position + b * Vector3(0, 0, -95.0)
		if middle.length() > 70.0 and middle.distance_to(WRECK) > 85.0:
			break
	for i in 4:
		var f := w.droid("vulture", middle, Vector3.FORWARD.rotated(Vector3.UP, i))
		f.state = FlightFlyer.TOWED
		f.hp = 3.0
		f.full = 3.0
		f.tow = middle + b * Vector3([-14.0, 12.0, 0.0, 6.0][i], [2.0, -5.0, 6.0, -1.0][i], [0.0, -12.0, -20.0, -34.0][i])
		f.tow_r = [0.5, 0.5, 9.0, 16.0][i]
		f.tow_v = [0.1, 0.1, 5.0, 8.0][i]
		f.t = 9999.0
	w.next_target()


func _do_guns() -> void:
	var n := w.left() - asleep.size()
	hud.goal("Destroy targets", "Targets: %d/4" % (4 - n))
	if n <= 2 and _step == 0:
		_step = 1
		hud.prompt("F", "Nearest target")
		hunker("These ones move. Shoot at the little circle, sir. It knows where they're going.")
	if w.target == null and n > 0 and _step == 0:
		w.next_target()
	if n <= 0:
		_go_on("torpedo")


# ================================================================ five: the wreck

func _do_torpedo() -> void:
	var goal: Vector3 = core.spot.call()
	var d := goal.distance_to(w.ship.position)
	if d > FlightWorld.LOCK:
		hud.prompt("Shift", "Boost")
	elif w.lock >= 1.0:
		hud.prompt("Let go", "Fire")
	else:
		hud.prompt("Hold right click", "Lock on")
	if w.torpedoes <= 0 and core.alive and w._torps.is_empty():
		w.torpedoes = 2
	if not core.alive:
		w.big_boom(goal, 9.0)
		w.cam.shake = 2.0
		for i in 3:
			wreck.burn(wreck.near(goal + Vector3(i * 3 - 3, 0, 2)))
		hud.prompt()
		core.shown = false
		_go_on("woken")
		hunker("Straight down the pipe!", true)


## They were asleep on her.
func _do_woken() -> void:
	for i in asleep.size():
		var f := asleep[i]
		if at_t > 0.7 + i * 0.28:
			w.wake(f)
	if at_t > 2.3:
		_go_on("fight")


func _do_fight() -> void:
	var n := w.left()
	hud.goal("Neutralise all hostiles", "Remaining hostiles: %d" % n)
	if at_t > 3.2 and _step == 0:
		_step = 1
		say("minks", "Cmdr. Minks", "Hunker. Five fighters on my screen. Tell me that's the lesson.")
		hunker("It is now, sir!")
		hud.prompt("F", "Nearest target")
	# Then somebody gets behind him, once, as it may happen to any wing pilot.
	if _step == 1 and help.times == 0 and w.tail == null and n >= 2 and (at_t > 8.0 and not hud.talking() or at_t > 14.0):
		w.mate.hp = w.mate.full
		help.call_him()
	if _step == 1 and not help.called and (help.times > 0 or at_t > 20.0):
		_step = 2
		_seen_t = at_t
		hud.prompt("C", "Cockpit view")
	if _step == 2 and at_t > _seen_t + 7.0:
		_step = 3
		hud.prompt()
	if n <= 0 and (help.saved == 0 or not hud.talking()):       # (his thanks first)
		_go_on("home")


func _do_home() -> void:
	if at_t > 7.0 and _step == 0:
		_step = 1
		hunker("Take her in, sir. Slowly. I've only just mended that door.")


func mate_says(text: String, now := false) -> void:
	hunker(text, now)
	_call_t = 5.5


## The wreck smokes a while.
func _burning(dt: float) -> void:
	if core.alive or w.ship.position.distance_to(wreck.position) > 330.0:
		return
	_embers -= dt
	if _embers < 0.0:
		_embers = randf_range(0.06, 0.2)
		var p: Vector3 = core.spot.call() + Vector3(randfn(0, 2.0), randfn(0, 1.0), randfn(0, 2.0))
		w.fx.fire(p, randf_range(1.6, 4.2), randf_range(0.8, 1.6), Vector3(0, 2, 0))


func outcome() -> String:
	return "won" if at == "home" else "home"


func skip() -> void:
	finish({"how": "won"}, 0.2)
