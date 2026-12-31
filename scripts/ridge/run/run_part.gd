class_name RunPart
extends VetPart
## What every part of Rook's run to command does alike: you in first person
## with what you carry, the droids and what they do to you, the things one
## can press E at, and going back to the last place you got to when you go
## down.
##
## A part of its own fills in: _lay() (the place and who is in it), _enters(at)
## (as it stands at that checkpoint), _runs(dt) (what goes on).

const BLUE := RidgeTrench.BLUE
const OURS := RidgeTrench.OURS
const RED := RidgeTrench.RED
const HURT := 0.32               ## what a bolt does to you; at 1 you're down
const GRACE := 1.0               ## seconds after one of them before the next can
const OVER := 1.3                ## metres over your chest: from up there, down into a trench, they shoot badly
const SLASH := 0.36
const FAR := 60.0
const VIEW := 64.0
const CLOSER := 46.0
const FULL := 4                  ## packs you can carry
const BLAST := 3.3               ## metres round a detonator
const MOST_BOMBS := 3
const RUNS_LOUD := 9.0           ## metres: how far off your boots can be heard
const WALKS_LOUD := 2.0
## Who says something: the voice, and the name that stands there.
const TALKS := {"rook": ["rook", "Rook"], "sgt": ["sgt", "Sergeant"], "epsilon": ["epsilon", "Epsilon"], "trooper": ["epsilon", "Trooper"], "captain": ["captain", "Captain"],
	"medic": ["medic", "Medic"], "sentry": ["sentry", "Sentry"], "second": ["clone4", "Second sentry"], "b1": ["b1", "Droid"], "b1b": ["b1", "Droid"], "oom": ["b1", "Droid commander"]}
const REACH := 1.9               ## how far off something can be to press E at it

var pad := Callable()            ## a test plays: () -> {move, turn, fire, aim, run, down, use, load, throw}
var quick := DisplayServer.get_name() == "headless"
var fx: BattleFx
var bits: VetDashFx
var walk: RunWalk
var you: RunYou
var hands: RunHands
var lamp: RunLamp                ## on the rifle, once he has found it
var sight: RunSight
var squads := {}                 ## name -> RunSquad
var droids: Array[RunDroid] = []
var bombs_: Array[RunBomb] = []
var traps: Array[RunTrap] = []
var fists: RunFists              ## what your hands do with no rifle in them
var defuse: RunDefuse            ## him with his hands in one of the engineers' charges
var mate: RunMate                ## Epsilon, if he's with you
var work: RunWork                ## what he has both hands at
var laden := false               ## his hands are full: he goes slowly, and his rifle is on his back
var papers: RunPapers            ## the notes, and the map he carries
var orders: RunOrders            ## ... and what you can tell him
var uses: Array[Dictionary] = [] ## {at, key, text, do, r, when}
var at_mark := ""                ## the last place you got to
var clock := 0.0
var rifle := ""                  ## what you have in your hands ("dc15s", or nothing)
var left := 30                   ## shots in it
var packs := 3
var bombs := 2
var hits := 0
var downed := 0
var tries := 0
var log_: Array = []
var _order := []                 # the checkpoints, the first of them first
var _marks := {}                 # what you had there
var _story := {}                 # ... and RunStory
var _mate_was := {}              # ... and how Epsilon was
var _wheel := 0                  # how far the mouse wheel has turned since the last frame
var _wheel_in := false
var _downs := 0                  # how often since the last checkpoint
var _soon: Array = []
var _busy := true
var _down := -1.0
var _fading := false
var _fall := {}
var _fire := false
var _was := {}
var _gap := 0.0
var _bloom := 0.0
var _punch := Vector2.ZERO
var _punch_v := Vector2.ZERO
var _turned := Vector2.ZERO
var _whistled := 9.0
var _said := {}
var _shot := {}                  # squad -> which of them you have shot
var _near: Dictionary = {}
var _pressed := false
var _e_took := false             # E was pressed at something: it's not for leaning until you let go of it
var _held := {}                  # what E is being held on: {u, t}
var _spent := false              # it has done something since it went down
var _goal := ""
var _task := ["", ""]            # the goal as the part has set it
var _breaths: AudioStreamPlayer
var _fov := VIEW
var _throw := -1.0
var _pool := {}
var _pool_t := 0.0
var _rng := RandomNumberGenerator.new()


func set_up(called: String, w := []) -> void:
	super(called, w)
	_rng.seed = 38
	var land := place as RunLand
	fx = BattleFx.new()
	fx.dust = Color("3a332b")
	fx.mist = land.mist
	fx.floor_at = land.lie
	land.add_child(fx)
	bits = VetDashFx.new().setup(land, cam)
	land.add_child(bits)
	walk = RunWalk.new(land)
	walk.landed.connect(_landed)
	you = RunYou.new(walk)
	hands = RunHands.on(self)
	hands.loaded.connect(_loaded)
	lamp = RunLamp.fitted(hands)
	fists = RunFists.new(self)
	work = RunWork.new(self)
	papers = RunPapers.new(self)
	defuse = RunDefuse.new(self)
	sight = RunSight.new()
	hud.add_child(sight)
	hud.move_child(sight, 0)
	orders = RunOrders.on(self)
	cam.cull_mask = 0xFFFFF
	cam.near = 0.03
	_breaths = AudioStreamPlayer.new()
	_breaths.stream = RidgeTrench.breathing()
	_breaths.volume_db = -60.0
	add_child(_breaths)
	_lay()


## The place's own: what stands there and who.
func _lay() -> void:
	pass


## As it is at that checkpoint ("" = from the start).
func _enters(_at: String) -> void:
	pass


func _runs(_dt: float) -> void:
	pass


func begin(what := {}) -> void:
	super(what)
	at_mark = str(what.get("at", ""))
	for k in ["packs", "bombs", "left"]:
		if what.has(k):
			set(k, int(what[k]))
	if what.has("rifle"):
		rifle = String(what.rifle)
	_marks = {"packs": packs, "bombs": bombs, "left": left, "rifle": rifle}
	_mate_was = what.get("mate", {})
	if what.has("story"):
		RunStory.back_to(what.story)
	_story = RunStory.copy()
	_starts()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_in(0.8)


func _starts() -> void:
	_busy = false
	_down = -1.0
	_soon.clear()
	you.hurt = 0.0
	you.since = 9.0
	walk.vel = Vector3.ZERO
	walk.held = false
	walk.low = false
	walk.lean = 0.0
	walk.tall = HubWalk.EYE
	walk.air = false
	walk._climb = {}
	walk._aside = {}
	walk._tilt = 0.0
	walk.up_v = 0.0
	_punch = Vector2.ZERO
	_punch_v = Vector2.ZERO
	_bloom = 0.0
	_throw = -1.0
	laden = false
	work.reset()
	papers.again()
	orders.reset()
	_enters(at_mark)
	if mate != null and not _mate_was.is_empty():
		mate.back_to(_mate_was)
	hands.clear()
	if rifle != "":
		hands.show_gun(rifle)
	fists.reset()
	defuse.reset()


func later() -> Array:
	var out := super() + [VetDashFx.looks(), RidgeTrenchDroid.glare(Color.WHITE)] + papers.later()
	var streak := BattleFx.paint("streak", Color.WHITE, true, false)
	var core := Models.glow(Color.WHITE, 1.0)
	core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m: BaseMaterial3D in [streak, core]:
		m.disable_fog = true
		out.append(m)
	for e: Array in BattleFx.looks().filter(func(x: Variant) -> bool: return x is Array and (x[0] as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
		(e[0] as BaseMaterial3D).disable_fog = true
		out.append(e)
	out.append_array(orders.later())
	if place.mist != null:
		out.append([place.mist.smoke(BattleFx.tex("smoke_a"), Color.WHITE), true, false])
	if place is RunMine:
		out.append_array(RunTin.looks())
	return out


## Can't be fired at or made to do anything just now?
func busy() -> bool:
	return _busy or you.out


# ================================================================ who is there

func squad(called: String, zones: Array, most := 2, back := [], open := false) -> RunSquad:
	var s: RunSquad = RunOpenSquad.new(self, called, zones) if open else RunSquad.new(self, called, zones)
	s.most = most
	s.backs = back
	squads[called] = s
	return s


func put(s: RunSquad, kind: String, at: Vector3, deg := 0.0) -> RunDroid:
	var have: Array = _pool.get(kind, [])
	var d := s.add(kind, at, deg, have.pop_back() if not have.is_empty() else null)
	d.fired.connect(_incoming)
	d.fell.connect(_fell)
	if d is RunHunter:
		(d as RunHunter).cuts.connect(_cut_by)
	droids.append(d)
	return d


## Some that stand ready, so that nothing has to be made while you play.
func keep(kind: String, n: int) -> void:
	if not _pool.has(kind):
		_pool[kind] = []
	while (_pool[kind] as Array).size() < n:
		var r := RunDroid.made(kind)
		place.add_child(r)
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
		(_pool[kind] as Array).append(r)


## How many of them stand ready?
func stands_by(kind: String) -> int:
	return (_pool.get(kind, []) as Array).size()


func drop(called: String) -> void:
	if not squads.has(called):
		return
	for d: RunDroid in squads[called].droids:
		droids.erase(d)
		d.away()
	squads.erase(called)


# ================================================================ the hand

func _unhandled_input(e: InputEvent) -> void:
	if ended or pad.is_valid():
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((e as InputEventMouseMotion).relative)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventMouseButton:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_wheel -= int(e.pressed)
			MOUSE_BUTTON_WHEEL_DOWN:
				_wheel += int(e.pressed)
			MOUSE_BUTTON_MIDDLE:
				_wheel_in = e.pressed


func _look(rel: Vector2) -> void:
	if defuse.on():
		defuse.turns(rel)
	if _busy or walk.held:
		return
	var k := rel * (_fov / 72.0)
	walk.look(k)
	_turned -= k * HubWalk.SENS


func _hand() -> Dictionary:
	if pad.is_valid():
		var h: Dictionary = pad.call()
		_look(h.get("turn", Vector2.ZERO))
		return h
	var mine := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var turned := _wheel
	_wheel = 0
	return {
		"move": VetDash.keys(),
		"fire": mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		"aim": mine and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),
		"run": Input.is_key_pressed(KEY_SHIFT),
		"down": Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_CTRL),
		"use": Input.is_physical_key_pressed(KEY_E),
		"load": Input.is_physical_key_pressed(KEY_R),
		"throw": Input.is_physical_key_pressed(KEY_G),
		"lamp": Input.is_physical_key_pressed(KEY_F),
		"left": Input.is_physical_key_pressed(KEY_Q),
		"right": Input.is_physical_key_pressed(KEY_E),
		"map": Input.is_physical_key_pressed(KEY_M),
		"scroll": turned,
		"pick": _wheel_in,
	}


## Pressed this very frame.
func _fresh(h: Dictionary, what: String) -> bool:
	return bool(h.get(what, false)) and not bool(_was.get(what, false))


# ================================================================ a frame

func _process(delta: float) -> void:
	if place == null or ended:
		return
	step(minf(delta, 0.05))


func step(dt: float) -> void:
	clock += dt
	_turned = Vector2.ZERO
	var h := _hand()
	orders.tick(h, dt)
	if _down >= 0.0:
		_lies(dt, _fresh(h, "fire") or _fresh(h, "down"))
	elif not _busy and not papers.acts(h, dt) and not work.acts(h, dt):
		_acts(h, dt)
	_was = h
	you.fists = rifle == "" and fists.up
	you.tick(dt)
	_whistled += dt
	for e: Array in _soon.duplicate():
		if clock >= float(e[0]):
			_soon.erase(e)
			(e[1] as Callable).call()
	for k: String in squads.keys():
		var s := squads[k] as RunSquad
		if not s.checked:
			_stays_down(s)
		s.tick(dt)
	for b: RunBomb in bombs_.duplicate():
		b.tick(dt)
	for tr: RunTrap in traps:
		tr.tick(dt)
	if mate != null:
		mate.tick(dt)
	_runs(dt)
	place.tick(dt)
	bits.tick(dt)
	_pool_t -= dt
	if _pool_t <= 0.0:
		_pool_t = 0.3
		for k: String in _pool:
			if (_pool[k] as Array).size() < 3:
				keep(k, (_pool[k] as Array).size() + 1)
				break
	_view(dt)
	_screen()


func _acts(h: Dictionary, dt: float) -> void:
	if defuse.on():
		_near = {}
		defuse.acts(h, dt)
		return
	if laden:
		h = h.duplicate()
		for k in ["fire", "aim", "run", "down", "throw", "load", "left", "right", "map"]:
			h.erase(k)
	if _fresh(h, "down") and not walk.held and (not walk.low or walk.can_stand()):
		walk.low = not walk.low
	walk.aims = bool(h.get("aim", false)) and rifle != "" and not hands.busy() and _throw < 0.0
	walk.aims = walk.aims or laden
	walk.runs = bool(h.get("run", false))
	if walk.runs and walk.low and walk.can_stand() and (h.get("move", Vector2.ZERO) as Vector2).y > 0.5:
		walk.low = false
	if walk.step(h.get("move", Vector2.ZERO), dt):
		_step(walk.going)
	if _fresh(h, "lamp") and lamp.there:
		lamp.on = not lamp.on
		Sfx.play("switches", -10.0, 0.05, 1.3)
	if rifle == "" and fists.up:
		fists.acts(h, _fresh(h, "fire"), _fresh(h, "aim"), dt)
	_guns(h, dt)
	_presses(_fresh(h, "use"), bool(h.get("use", false)), dt)
	# (E is for what lies there first; with nothing to press it at, you lean out)
	if _fresh(h, "use"):
		_e_took = not _near.is_empty() or _pressed
	var side := float(bool(h.get("right", false)) and not _e_took) - float(bool(h.get("left", false)))
	walk.asks = side if not walk.held and not walk.runs else 0.0


## Something made a noise there that carries so many metres.
func noise_at(at: Vector3, loud: float) -> void:
	for d in droids:
		if d.alive():
			d.hears(at, loud)
	if mate != null:
		mate.hears(at, loud)


func _step(speed: float) -> void:
	var quiet := -9.0 if walk.low else 0.0
	var on: bool = place.in_trench(you.pos.x, you.pos.z)
	Sfx.play("step_ground", -19.0 + minf(speed, 5.0) * 1.6 + quiet, 0.1, 0.9 if on else 1.0)
	if _rng.randf() < 0.4:
		Sfx.play("armour_move", -25.0 + quiet * 0.5, 0.15, 1.1)
	var wet := clampf(walk.wades / 0.4, 0.0, 1.0)
	if wet > 0.15:
		Sfx.play("water_splash", -21.0 + wet * 8.0 + quiet * 0.6, 0.12, 0.8 + 0.25 * _rng.randf())
		mud(you.pos + Vector3(0, walk.wades + 0.05, 0) + walk.forward() * 0.3, int(3 + 6 * wet), 0.35)
	you.noise = maxf(you.noise, RUNS_LOUD if speed > 3.6 else wet * (3.0 if walk.low else 7.0) if wet > 0.3 else 0.0 if walk.low else WALKS_LOUD * clampf(speed / 2.4, 0.0, 1.0))


func _landed(speed: float) -> void:
	Sfx.play("boots_land", -12.0 + minf(speed, 7.0) * 1.2, 0.06, 0.95)
	Sfx.play("water_splash", -20.0, 0.1, 1.2)
	bits.shake = maxf(bits.shake, clampf(speed / 11.0, 0.0, 0.45))


# ================================================================ E

## Something to press E at. do: what then. when: only while that is so.
func use(at: Vector3, text: String, do: Callable, when := Callable(), r := REACH, key := "E") -> Dictionary:
	var u := {"at": at, "text": text, "do": do, "when": when, "r": r, "key": key}
	uses.append(u)
	return u


## What you stand at and look at, and whether you press it. Some of it (u.hold,
## in seconds) one has to keep the key down for.
func _presses(now: bool, down := false, dt := 0.0) -> void:
	_near = {}
	_pressed = false
	if walk.held:
		return
	var e := walk.eye()
	var best := 0.55
	for u in uses:
		if (u.when as Callable).is_valid() and not (u.when as Callable).call():
			continue
		var to: Vector3 = (u.at as Vector3) - e.origin
		if to.length() > float(u.r) + 0.4 or Vector2(to.x, to.z).length() > float(u.r):
			continue
		var look := to.normalized().dot(-e.basis.z) if to.length() > 0.5 else 1.0
		if look > best:
			best = look
			_near = u
	if rifle == "" and fists.from_behind() != null:
		_near = {"key": "E", "text": "Pull it down", "do": fists.pull_down}
	_pressed = false
	sight.held = 0.0
	if orders.takes_e(_near):
		_near = {}
		_held = {}
		if now:
			orders.gives()
			_pressed = true
			_spent = true
		return
	if not down or _near.is_empty() or not _held.is_empty() and not is_same(_held.u, _near):
		_held = {}
	_spent = _spent and down and not now
	now = now and not _near.has("hold")
	if down and not _spent and _held.is_empty() and _near.has("hold"):
		_held = {"u": _near, "t": 0.0}
	if not _held.is_empty():
		_held.t = float(_held.t) + dt
		sight.held = float(_held.t) / float(_near.hold)
		now = sight.held >= 1.0
	if now and not _near.is_empty():
		_pressed = true
		var u := _near
		_near = {}
		_held = {}
		_spent = true
		sight.held = 0.0
		(u.do as Callable).call()


# ================================================================ your blaster

func _guns(h: Dictionary, dt: float) -> void:
	_gap = maxf(_gap - dt, -0.02 if _fire else 0.0)
	_fire = bool(h.get("fire", false))
	_bloom = maxf(0.0, _bloom - dt * maxf(1.6, _bloom * 3.4))
	_throws(h, dt)
	if rifle == "":
		return
	var g: Dictionary = PlayerRange.GUNS[rifle]
	if _fresh(h, "load") and left < int(g.load) and not hands.busy() and _throw < 0.0:
		_reload()
	if not _fire or _throw >= 0.0 or not hands.ready_to_fire() or walk.held:
		return
	if walk.fast > 1.2 and walk.going > 3.0:
		return
	if left <= 0:
		if _fresh(h, "fire") or packs > 0:
			_reload()
		return
	while _gap <= 0.0 and left > 0:
		_shoot(g)


## Where a shot of yours ended that has hit none of them.
func _ends_at(_from: Vector3, _to: Vector3) -> void:
	pass


func _reload() -> void:
	if packs <= 0:
		if _whistled > 0.3:
			Sfx.play("switches", -12.0, 0.05, 1.5)
		return
	hands.reload()


func _loaded() -> void:
	packs = maxi(0, packs - 1)
	left = int(PlayerRange.GUNS[rifle].load)


## Whom a shot meets first, and how far off.
func _first(from: Vector3, way: Vector3, most: float) -> Array:
	var who: RunDroid = null
	for d in droids:
		var s := d.struck(from, way, 0.03 + clampf(from.distance_to(d.pos) * 0.010, 0.0, 0.13))
		if s > 0.0 and s < most:
			most = s
			who = d
	return [who, most]


func _shoot(g: Dictionary) -> void:
	left -= 1
	_gap += float(g.gap)
	var e := walk.eye()
	var off := (float(g.off) + _bloom + 1.1 * clampf(walk.going / 4.0, 0.0, 1.0)) * lerpf(1.0, 0.45, hands.near)
	var way := (-e.basis.z).rotated((Basis(e.basis.z, _rng.randf() * TAU) * e.basis.x).normalized(), deg_to_rad(off) * sqrt(_rng.randf()))
	var m: Dictionary = place.meets(e.origin, way, FAR)
	var hit := _first(e.origin, way, float(m.far))
	var to := e.origin + way * float(hit[1])
	var from := hands.muzzle()
	if from.distance_to(to) < 0.8:
		from = e.origin + way * 0.3
	var go := (to - from).normalized()
	hands.fire(OURS, float(g.size))
	fx.flash(from + go * 0.2, OURS, 1.6, 5.0, 0.07)
	_glows(from + go * 0.6, BLUE, 0.22)
	Sfx.play(g.sound[0], float(g.sound[1]) - 4.0, 0.04)
	_bloom = minf(float(g.most), _bloom + float(g.opens))
	_punch_v += Vector2(_rng.randf_range(-0.35, 0.35), 1.0) * deg_to_rad(float(g.up)) * 26.0 * (1.0 - 0.35 * hands.near)
	bits.shake = maxf(bits.shake, 0.12)
	you.noise = 26.0
	var d: RunDroid = hit[0]
	for o in droids:
		if o != d and o.awake():
			var p := o.middle()
			if Geometry3D.get_closest_point_to_segment(p, from, to).distance_to(p) < 0.85:
				o.whistled()
	var secs := from.distance_to(to) / BattleFx.SPEED
	_soon.append([clock + secs, func() -> void:
		for tr: RunTrap in traps:
			tr.shot(e.origin, to + go * 0.1)])
	if d == null:
		_bolt(from, to, BLUE, _ends(m.what))
		_soon.append([clock + secs, func() -> void:
			if m.what != "":
				mud(to, 14, 0.7)
			_ends_at(e.origin, to)])
		return
	_bolt(from, to, BLUE, "air")
	_soon.append([clock + secs, func() -> void:
		if d.alive():
			_strikes(to, go)
			sight.hit(d.hit(to, go))])


# ---------------------------------------------------------------- detonators

## Off his belt, primed, and away. While the key is down he keeps it by his ear.
func _throws(h: Dictionary, dt: float) -> void:
	if _throw < 0.0:
		if _fresh(h, "throw") and bombs > 0 and not hands.busy() and not hands.away and not walk.held:
			_throw = 0.0
			Sfx.play("armour_move", -16.0, 0.1, 1.1)
		return
	if _throw < RunHands.GONE and (walk.held or hands.away):
		_throw = -1.0               # (it stays with him)
		return
	var was := _throw
	_throw += dt
	if was < RunHands.READY and _throw >= RunHands.READY and bool(h.get("throw", false)):
		_throw = RunHands.READY - 0.0001
	if _went_by(was, RunHands.GRABS):
		Sfx.play("ui_click", -15.0, 0.06, 0.55)
	if _went_by(was, RunHands.PRIMES - 0.03):
		Sfx.play("grenade_arm", -6.0)
	if _went_by(was, RunHands.READY):
		_punch_v += Vector2(-0.25, 0.45)
		Voice.grunt("rook", "heave", {"db": -9.0})
	if _went_by(was, RunHands.GONE):
		_lets_go()
	if _throw >= RunHands.DONE:
		_throw = -1.0


func _went_by(was: float, t: float) -> bool:
	return was < t and _throw >= t


func _lets_go() -> void:
	bombs -= 1
	var e := walk.eye()
	var way := (-e.basis.z + Vector3.UP * 0.22).normalized()
	var x := hands.leaves()
	if not place.sees(e.origin, x.origin + way * 0.10):
		x.origin = e.origin
	var b := RunBomb.thrown(place, x, way * 12.0 + walk.vel * 0.6)
	b.off.connect(_blast)
	bombs_.append(b)
	b.tree_exiting.connect(func() -> void: bombs_.erase(b))
	_punch_v += Vector2(0.5, -0.9)


## big: 1 a detonator, 1.5 one of the engineers' charges.
func _blast(at: Vector3, big := 1.0) -> void:
	var g := Vector3(at.x, (place as RunLand).under(at), at.z)
	var n := fx.get_child_count()
	fx.explosion(g, 0.9 * big, Color(1.0, 0.72, 0.38))
	through_fog(n)
	mud(g + Vector3.UP * 0.1, 46, 1.6)
	_glows(g + Vector3.UP * 0.6, Color(1.0, 0.62, 0.3), 1.0 * big, 0.35 * big)
	Sfx.play_from("boom_grenade", place, at, 2.0 * big, 0.08)
	noise_at(at, 40.0)
	for tr: RunTrap in traps:
		if tr.mode == RunTrap.SET and tr.a.distance_to(at) < 2.4:
			after(0.12, tr.goes_off)
	var mine := you.head().distance_to(at)
	bits.shake = maxf(bits.shake, clampf(1.25 - mine / 14.0, 0.0, 1.0))
	var eye := at + Vector3.UP * 0.25
	for d in droids:
		var far := d.pos.distance_to(g)
		if not d.alive() or far > BLAST or far > 1.0 and not place.sees(eye, d.middle()):
			continue
		var way := (d.middle() - eye).normalized()
		if d.kind == "b2" and far > 1.6:
			d.hit(d.middle(), way, 11.0)
		else:
			d.blown(way)
	if mate != null:
		mate.blasted(at, big)
	if mine < BLAST * big and place.sees(eye, you.head()) and not busy():
		_hit((you.head() - at).normalized(), lerpf(1.05, 0.35, clampf((mine - 1.0) / 2.3, 0.0, 1.0)) * big)


# ---------------------------------------------------------------- the engineers' charges

## It has clicked under your boot.
func clicked(_t: RunTrap) -> void:
	bits.shake = maxf(bits.shake, 0.2)
	_note("click")


## The charge out of it goes in your belt, if there's room.
func made_safe(t: RunTrap) -> void:
	_note("made safe: %s" % t.kind)
	bombs = mini(MOST_BOMBS, bombs + 1)


func goes_up(t: RunTrap, at: Vector3) -> void:
	_note("charge gone: %s" % t.kind)
	_blast(at, 1.5)
	place.shaken(at)


# ---------------------------------------------------------------- blades

## Only one of them cuts at you at a time.
func may_cut(d: RunHunter) -> bool:
	if busy():
		return false
	for o in droids:
		if o != d and o is RunHunter and (o as RunHunter).mode == RunHunter.CUTS:
			return false
	return true


func _cut_by(d: RunHunter) -> void:
	if busy() or not d.reaches(you.pos):
		return
	if d.duel != null:
		d.duel.past = false
	if fists.catches(d):
		return
	var way := ((you.pos - d.pos) * Vector3(1, 0, 1)).normalized()
	var kick := d.duels() and d.duel.called == "kick"
	Sfx.play("blade_hit" if not kick else "hit_armour", -2.0, 0.06)
	_hit(way, (float(d.duel.move.much) if d.duels() else SLASH) * pow(0.90, mini(_downs, 4)))
	if kick and you.alive():
		fists.shoved(way)


## Up, and with his hands free?
func alive_now() -> bool:
	return you.alive() and not _busy and _down < 0.0


# ================================================================ what is seen of it

func _bolt(from: Vector3, to: Vector3, col: Color, what: String) -> float:
	var n := fx.get_child_count()
	var ours := col == BLUE
	var secs := fx.bolt(from, to, OURS if ours else col, what, 0.95)
	through_fog(n)
	if secs > 0.0:
		var b := fx.get_child(n) as Node3D
		if ours:
			b.scale = Vector3(RidgeTrench.THICK, RidgeTrench.THICK, 1.2)
		((b.get_child(0) as MeshInstance3D).material_override as BaseMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return secs


## What RunLand.meets() names, as BattleFx knows it.
static func _ends(what: String) -> String:
	return "air" if what == "" else ("ground" if what == "ground" else "cover")


func _strikes(at: Vector3, way: Vector3) -> void:
	var n := fx.get_child_count()
	fx.impact(at, way, "armour", OURS, 1.15)
	through_fog(n)


func _muzzle(at: Vector3, way: Vector3, col: Color, size := 1.0) -> void:
	var n := fx.get_child_count()
	fx.muzzle(at, way, col, size)
	through_fog(n)


func through_fog(from: int) -> void:
	for i in range(from, fx.get_child_count()):
		var c := fx.get_child(i)
		for m: Node in [c] + c.get_children():
			if m is GeometryInstance3D and (m as GeometryInstance3D).material_override is BaseMaterial3D:
				((m as GeometryInstance3D).material_override as BaseMaterial3D).disable_fog = true


func mud(at: Vector3, n: int, power: float) -> void:
	fx.dirt(at, n, power, Color.TRANSPARENT, Vector2(0.015, 0.045))


func _glows(at: Vector3, col: Color, power: float, secs := 0.16) -> void:
	(place as RunLand).flares(at, col, power, secs)
	if place.mist != null and place.mist._spots.size() < 5:
		place.mist.flash(at, power, secs, col)


# ================================================================ what they do to you

## Whom that one goes for: you, or now and then Epsilon.
func whom(d: RunDroid) -> Object:
	return mate if mate != null and not d is RunHunter and mate.draws(d) else you


func _incoming(d: RunDroid, from: Vector3) -> void:
	if d.foe is RunMate and d.blind == Vector3.INF:
		(d.foe as RunMate).fired_at(d, from)
		return
	var blind := d.blind != Vector3.INF
	var chest := you.chest() if not blind else d.blind
	var way := (chest - from).normalized()
	_muzzle(from, way, RED, 1.0)
	_glows(from, RED, 0.45)
	Sfx.play_from("blaster_light" if d.kind != "b2" else "blaster_b2", place, from, 0.0, 0.05)
	var far := from.distance_to(chest)
	if not busy() and not blind and _rng.randf() < _odds(from, far):
		var at := you.chest()
		var secs := _bolt(from, at, RED, "air")
		_soon.append([clock + secs, func() -> void:
			if you.chest().distance_to(at) < 0.6 and not busy():
				_note("%s, %.0f m off, %.1f up" % [d.kind, far, from.y - at.y])
				_hit(way, HURT * (1.0 if d.kind != "b2" else 0.8))])
		return
	# Past you: over the shoulder, into the wall, never at your face.
	var side := way.cross(Vector3.UP).normalized()
	var to := chest + side * (_rng.randf_range(0.05, 0.4) if blind else _rng.randf_range(0.7, 2.4) if from.y - chest.y > OVER else _rng.randf_range(0.42, 1.0)) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.45, 0.55)
	way = (to - from).normalized()
	var m: Dictionary = place.meets(from, way, far + 16.0)
	var end: Vector3 = m.at
	var s := _bolt(from, end, RED, _ends(m.what))
	if m.what != "":
		_soon.append([clock + s, func() -> void: mud(end, 14, 0.7)])
	_past(from, end)


## The odds that one hits.
func _odds(from: Vector3, far: float) -> float:
	if you.since < GRACE:
		return 0.0
	var body: bool = place.sees(from, you.chest())
	var head: bool = place.sees(from, you.head())
	if not body and not head:
		return 0.0
	var p := lerpf(0.55, 0.22, clampf((far - 2.0) / 12.0, 0.0, 1.0))
	if from.y - you.chest().y > OVER:
		p *= 0.22
	if not body or absf(walk.lean) > 0.25:
		p *= 0.45
	if walk.going > 3.4:
		p *= 0.55
	if walk.low:
		p *= 0.8
	# (the third time they aren't as good as they were the first)
	return p * pow(0.78, _downs)


## One that goes by your ear.
func _past(from: Vector3, to: Vector3) -> void:
	var c := you.head()
	var p := Geometry3D.get_closest_point_to_segment(c, from, to)
	if p.distance_to(c) < 1.7:
		_soon.append([clock + from.distance_to(p) / BattleFx.SPEED, func() -> void:
			_whistled = 0.0
			bits.shake = maxf(bits.shake, 0.16)
			Sfx.play_from("bolt_past", place, p, -6.0, 0.12)])


func _hit(way: Vector3, much: float) -> void:
	hits += 1
	you.hurt += much
	you.since = 0.0
	_note("hit %d hurt %.2f" % [hits, you.hurt])
	hud.hit(0.5)
	bits.shake = maxf(bits.shake, 0.75)
	# (your head goes with it: away from where it came from)
	var right := Vector3(cos(walk.yaw), 0, -sin(walk.yaw))
	_punch_v += Vector2(-way.dot(right) * 1.6, 0.9)
	Sfx.play("hit_armour", -3.0, 0.08)
	if you.hurt >= 1.0:
		_falls(way)
		return
	Voice.grunt("rook", "hurt", {"db": -5.0})


func _fell(d: RunDroid) -> void:
	downed += 1
	if not _shot.has(d.squad.called):
		_shot[d.squad.called] = []
	(_shot[d.squad.called] as Array).append(d.nr)
	_glows(d.pos + Vector3.UP, Color(1.0, 0.6, 0.25), 0.3, 0.3)
	_note("down %d (%s, %.0f m)" % [downed, d.kind, d.far()])


## Those of them you had shot before you went down yourself aren't there again.
func _stays_down(s: RunSquad) -> void:
	s.checked = true
	var gone: Array = _shot.get(s.called, [])
	if gone.is_empty():
		return
	for d: RunDroid in s.droids.duplicate():
		if d.nr in gone:
			s.droids.erase(d)
			droids.erase(d)
			d.away()
	if s.left() == 0:
		s.done.emit()


## Down: your head goes over to one side and stays by the boards.
func _falls(way: Vector3) -> void:
	_busy = true
	tries += 1
	_downs += 1
	_note("you're down (%s)" % at_mark)
	hud.hush()
	hud.prompt()
	hands.let_be()
	hands.away = true
	_throw = -1.0
	Sfx.play("body_fall", -4.0, 0.05)
	if quick:
		_reset()
		return
	var right := Vector3(cos(walk.yaw), 0, -sin(walk.yaw))
	_fall = {"from": _eye(), "side": 1.0 if way.dot(right) >= 0.0 else -1.0, "way": way}
	_down = 0.0
	_fov = cam.fov
	defuse.falls()


func _lies(dt: float, pressed: bool) -> void:
	if _fading:
		return
	_down += dt
	if _down > 2.0 or _down > 0.7 and pressed:
		_fading = true
		await hud.fade_out(0.4)
		if ended:
			return
		_fading = false
		_reset()
		hud.fade_in(0.5)


## As it was at the last place you got to.
func _reset() -> void:
	fx.clear()
	bits.clear()
	for b in bombs_:
		b.queue_free()
	bombs_.clear()
	for k: String in squads.keys():
		drop(k)
	for tr: RunTrap in traps:
		tr.queue_free()
	traps.clear()
	uses.clear()
	_said.clear()
	for k: String in _marks:
		set(k, _marks[k])
	RunStory.back_to(_story)
	if mate != null:
		mate.queue_free()
		mate = null
	hands.gives_w = 0.0
	hands.away = false
	_starts()


## Is he past that one?
func past(stop: String) -> bool:
	return _order.find(at_mark) >= _order.find(stop)


## You got somewhere: from here on you come back to this. Never to one before
## the last (somebody he had left behind him caught up).
func mark(called: String) -> void:
	if _order.find(called) < _order.find(at_mark):
		return
	at_mark = called
	_downs = 0
	packs = maxi(packs, 1)
	_marks = {"packs": packs, "bombs": bombs, "left": left, "rifle": rifle}
	_story = RunStory.copy()
	_mate_was = mate.kept() if mate != null else {}
	reached.emit({"at": called, "packs": packs, "bombs": bombs, "left": left, "rifle": rifle, "mate": _mate_was, "story": _story})
	_note("mark " + called)


## What he has on him as he leaves here: the next part starts with it.
func takes_along() -> Dictionary:
	var out := {"how": "won", "packs": packs, "bombs": bombs, "left": left, "rifle": rifle}
	if mate != null and mate.alive() and RunStory.with_epsilon():
		out.mate = mate.kept()
		out.mate.erase("told")
		out.mate.erase("fires")
		out.mate.armed = true
	return out


# ================================================================ your eyes

func _view(dt: float) -> void:
	var lefts := dt
	while lefts > 0.00001:
		var d := minf(lefts, 1.0 / 120.0)
		lefts -= d
		_punch_v += (-_punch * 210.0 - _punch_v * 24.0) * d
		_punch += _punch_v * d
	var e := _eye()
	var run := clampf((walk.going - 3.2) / 1.6, 0.0, 1.0) if walk.fast > 1.2 else 0.0
	fists.tick(dt)
	defuse.tick(dt, e)
	hands.throws = _throw
	if rifle != "" or hands.visible or hands.bare or _throw >= 0.0:
		# (you lean out first, then the rifle comes up)
		var out := absf(walk._lean_to) < 0.1 or absf(walk.lean) > absf(walk._lean_to) * 0.55
		hands.near = lerpf(hands.near, (1.0 if out else 0.3) if walk.aims and hands.ready_to_fire() and _throw < 0.0 else 0.0, 1.0 - exp(-14.0 * dt))
		hands.lean = walk.lean
		hands.carry = lerpf(hands.carry, run, 1.0 - exp(-9.0 * dt))
		hands.step = Vector2(walk._bob, walk._stride)
		hands.turn = hands.turn.lerp(_turned / maxf(dt, 0.001), 1.0 - exp(-22.0 * dt))
		var room: float = place.meets(e.origin, -e.basis.z, 1.2).far
		hands.tuck = lerpf(hands.tuck, smoothstep(1.0, 0.45, room) * (1.0 - hands.near), 1.0 - exp(-10.0 * dt))
		hands.tick(dt)
	_fov = lerpf(_fov, lerpf(VIEW, CLOSER, TrooperRig.ease(hands.near)) + run * 4.0, 1.0 - exp(-14.0 * dt))
	cam.fov = defuse.lens(_fov)
	cam.global_transform = e * bits.jolt(clock)
	hands.global_transform = e
	work.tick(e)
	papers.tick(dt)
	lamp.tick(dt, e)
	(place as RunLand).eyes(dt, lamp.k if lamp.there else 0.0)
	_breaths.volume_db = lerpf(_breaths.volume_db, lerpf(-60.0, -15.0, clampf(maxf(you.hurt, walk.tired) * 1.4, 0.0, 1.0)), 1.0 - exp(-3.0 * dt))
	if _breaths.volume_db > -45.0 and not _breaths.playing and _breaths.is_inside_tree():
		_breaths.play()
	elif _breaths.volume_db < -55.0 and _breaths.playing:
		_breaths.stop()


func _eye() -> Transform3D:
	if _down >= 0.0:
		var a: Transform3D = _fall.from
		var k := TrooperRig.ease(clampf(_down / 0.62, 0.0, 1.0))
		k = k * k
		var g: float = (place as RunLand).stands(a.origin.x, a.origin.z, a.origin.y - 1.2) + 0.2
		var s: float = _fall.side
		var b := a.basis.get_euler()
		var at := a.origin
		at.y = lerpf(at.y, g, k) + 0.05 * sin(clampf((_down - 0.62) / 0.3, 0.0, 1.0) * PI)
		return Transform3D(Basis.from_euler(Vector3(lerpf(b.x, 0.12, k), b.y - s * 0.25 * k, -s * 1.25 * k)), at)
	var e := walk.eye()
	e = defuse.eye(e)
	e.basis = e.basis * Basis.from_euler(Vector3(_punch.y, _punch.x, 0.0))
	return e


# ================================================================ what is on the glass

func _screen() -> void:
	sight.shots = left if rifle != "" and not defuse.on() else -1
	sight.packs = packs
	sight.bombs = bombs
	sight.loading = hands.busy() and rifle != ""
	if _busy:
		return
	hud.dark(clampf(you.hurt, 0.0, 1.0) * 0.75)
	if papers.tells():
		return
	if traps.any(func(tr: RunTrap) -> bool: return tr.mode == RunTrap.CLICKED):
		hud.prompt("Shift", "Run")
	elif defuse.on():
		var p := defuse.prompt()
		hud.prompt(p[0], p[1])
	elif not _near.is_empty():
		hud.prompt(_near.key, _near.text)
	elif walk.bumps > 0.0:
		hud.prompt("Space", "Get down")
	elif not orders.prompt().is_empty():
		hud.prompt(orders.prompt()[0], orders.prompt()[1])
	elif not papers.hints():
		_hints()


## What to press, when nothing is near: the part's own.
func _hints() -> void:
	hud.prompt()


func goal(text: String, more := "") -> void:
	_task = [text, more]
	# (how many notes he has found stands there for a moment)
	if papers.counts() != "":
		more = papers.counts()
	if text + more != _goal:
		_goal = text + more
		hud.goal(text, more)


func say(who: String, text: String, now := false, db := 0.0) -> void:
	var t: Array = TALKS.get(who, [who, who.capitalize()])
	hud.radio(t[0], t[1], text, now, db)


## Only the first time.
func once(what: String) -> bool:
	if _said.has(what):
		return false
	_said[what] = true
	return true


func after(secs: float, do: Callable) -> void:
	_soon.append([clock + secs, do])


func _note(what: String) -> void:
	log_.append("%.1f %s" % [clock, what])
