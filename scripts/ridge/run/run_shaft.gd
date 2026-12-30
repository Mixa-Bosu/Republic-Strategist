class_name RunShaft
extends RunPart
## Through the old mine to command's trenches. Our engineers left charges in it
## and the droids have dug their way in. A lamp on the rifle shows the charges
## to him and him to the droids; without it there is only the sight in his
## visor. Past the low water the roof comes down: no rifle, no lamp, three of
## them to get by with bare hands, and a spade halfway. Then the old lift, and
## the long way up into the grey.
##
## Its places lie one behind the other along the right way (RunMine.on_main),
## however many ways round there are in between, and each has a checkpoint at
## its door (DOORS).

const MUSIC := "the_vision"
const MUSIC_DB := -19.0
const FIGHT_DB := -33.0
const WADES_LOUD := 8.0          ## metres: how far off you can be heard in the water
## Metres along the right way where each place begins. "woken" is where he
## comes to behind the fall.
const DOORS := [["gallery", 21.9], ["water", 69.9], ["fall", 119.1], ["woken", 136.0], ["dark", 143.6], ["spade", 177.7], ["pipes", 209.5], ["lift", 243.6], ["up", 262.6], ["grey", 319.0]]
const SHOOK := 12.6              ## metres along the last way before it: the guns begin
const COMES_DOWN := 18.0         ## ... and where he is when the roof goes
const OUT := 344.5               ## the open air
## The charges that are left, in the order one comes to them.
const CHARGES := ["way in", "gallery", "board", "water", "lift", "exit"]
const HARD := [0, 1, 2, 3, 3, 4]    ## ... and how hard each is (RunWorks); easier each time one has gone off
const LIE := 0.30                ## metres over the floor: his eyes, on his back
const UP := 0.62                 ## radians he looks up then, with one of them on him
const ALONG := 0.10              ## ... and along the way, before that
const SPOTS := 149.4             ## metres along the right way: where the first one turns its head

var mine: RunMine
var stir: RunStir
var struggle: RunStruggle
var charges := {}                ## name -> RunTrap: the ones that are still there
var _blown := {}                 # name -> how often that one has gone off
var gone := 0.0                  ## metres along the right way
var _through := -1               # the last door he has gone through
var _look_t := 0.0
var _calm := 9.0                 # seconds since one of them was last after him
var _loud := true                # the music is up
var _lying := 0.0                # 1: on his back, 0: on his feet
var _rises := false
var _tips := 0.0                 # 1: he looks up at the one on him
var _woke := 0                   # how often he has come to there
var _lie_look := Vector2.ZERO
var _way := Vector3.FORWARD      # from his head to his boots
var _dark := false               # nothing to be seen or done
var _shell_t := 9.0
var _drip_t := 0.0
var _creak_t := 6.0
var _glare := 1.0                # how much of the lamp there is
var _shown := -1.0               # seconds the lamp's key has been on the screen
var _mate_lamp := 0.0
var _mate_lit := false
var _on_top: RunHunter            # the one that drops on him
var _saved := false              # Epsilon has turned up at the lift
var _quiet_t := 0.0              # seconds since there was nobody left there to turn up for
var _over_him: Node3D            # the planks on his legs


func set_up(called := "run_mine", w := []) -> void:
	super(called, w)


func _lay() -> void:
	mine = place as RunMine
	_order = [""] + DOORS.map(func(d: Array) -> String: return d[0])
	stir = RunStir.new(self)
	hands.glow = 0.42
	keep("blade", 3)
	_over_him = Node3D.new()
	mine.add_child(_over_him)
	for i in 3:
		RunMineKit.broken(_over_him, Vector3([1.25, 1.05, 1.30][i], 0.036, 0.2), Transform3D(Basis.IDENTITY, Vector3.ZERO), 300 + i)
	_over_him.visible = false
	if not quick:
		Sfx.music(MUSIC, MUSIC_DB, 5.0)


func later() -> Array:
	var out := super() + [RidgeTrenchDroid.ribbon(), RunMine.grit(), RunPool.drop_mat(), RunMineKit.rope(), RunMineKit.soot()]
	for e: Array in [[RunMineKit.CHALK, 0.30], [RunMineKit.PALE, 0.18]]:
		out.append(RunMineKit.brush(e[0], e[1]))
	return out


# ================================================================ as it stands at each door

func _enters(at: String) -> void:
	var i := _door(at)
	var after_ := i >= _door("woken")
	var on := mine.on_main(3.2 if i < 0 else float(DOORS[i][1]) + 0.4)
	charges.clear()
	struggle = null
	fists.grips = Callable()
	_on_top = null
	_saved = false
	_quiet_t = 0.0
	_through = i
	_dark = false
	_rises = false
	_lying = 1.0 if at == "woken" else 0.0
	_lie_look = Vector2.ZERO
	_tips = 0.0
	_calm = 9.0
	_shown = -1.0
	_shell_t = 9.0
	mine.pool.legs.resize(2)
	_over_him.visible = false
	mine.dress.fallen(after_)
	_shuts(after_)
	mine.dress.bench_lamp.visible = i < 0
	mine.dress.spade.visible = not bool(RunStory.get_of("spade", false))
	lamp.there = i >= 0 and not after_
	lamp.on = false
	rifle = "" if after_ else "dc15s"
	if after_:
		fists.raise()
	else:
		fists.lower()
	fists.takes_spade(after_ and bool(RunStory.get_of("spade", false)))
	walk.pos = on.at
	walk.yaw = atan2(-on.way.x, -on.way.z)
	walk.pitch = -0.06
	gone = mine.gone_by(walk.pos)
	_lays_charges(after_)
	_hangs_chimes(i)
	_uses(i)
	_whos_there(i)
	_mate_here(i)
	_goals()
	stir.anew(maxf(gone, 10.0), 118.0 if not after_ else 338.0)
	match at:
		"":
			_starts_out()
		"woken":
			_wakes()


static func _door(at: String) -> int:
	for i in DOORS.size():
		if DOORS[i][0] == at:
			return i
	return -1


## What came down lies across the way: nobody gets through there.
func _shuts(yes: bool) -> void:
	for k: float in [-0.6, 0.0, 0.6, 1.2]:
		var q := mine.dress.by("fall", RunMineDress.FALLS + k)
		(mine.ways as RunMineWays).shut(q, 0.8, yes)
		(mine.tall_ways as RunMineWays).shut(q, 0.8, yes)


func _goals() -> void:
	var more := "Optional: Clear charges: %d/%d" % [RunStory.charges(), RunStory.CHARGES] if RunStory.knows_charges() else ""
	if _door(at_mark) < _door("woken"):
		goal("Cross the mine", more)
	elif _lying < 0.5 or _said.has("way out"):
		goal("Find a way out", more)
	else:
		goal("")


# ---------------------------------------------------------------- the charges

func _lays_charges(after_: bool) -> void:
	var d := mine.dress
	if not after_:
		_charge("way in", func() -> RunTrap: return _wire(20.4, 1.0, true))
		_charge("gallery", func() -> RunTrap: return _wire(34.6, -1.0, true))
		_charge("board", func() -> RunTrap:
			var p := mine.on_main(61.5)
			return RunTrap.board(self, p.at, rad_to_deg(atan2(p.way.x, p.way.z)), -p.way))
		_charge("water", func() -> RunTrap: return RunTrap.post(self, d.post, d.post_out, Vector3(d.post_out.x, 0, d.post_out.z)))
		return
	_charge("lift", func() -> RunTrap: return _wire(254.6, 1.0, false))
	_charge("exit", func() -> RunTrap: return RunTrap.post(self, d.exit_post, d.exit_out))


func _charge(called: String, how_: Callable) -> void:
	if called in RunStory.state().charges:
		return
	var t: RunTrap = how_.call()
	charges[called] = t
	t.hard = maxi(0, int(HARD[CHARGES.find(called)]) - int(_blown.get(called, 0)))
	var is_gone := func(_t: RunTrap) -> void:
		charges.erase(called)
		RunStory.charge_gone(called)
		_goals()
	# (nobody gets his hands on what he can't see)
	var may: Callable = t._use.when
	t._use.when = func() -> bool: return t.seen and may.call()
	t.off.connect(func(_t: RunTrap) -> void: _blown[called] = int(_blown.get(called, 0)) + 1)
	t.off.connect(is_gone)
	t.safe.connect(is_gone)


## A wire across the right way there. The charge is on that side (1 right), and
## on the other there's just room to get by.
func _wire(s: float, side: float, rag: bool) -> RunTrap:
	var p := mine.on_main(s)
	var q := Vector2(p.at.x, p.at.z)
	var x := (p.way as Vector3).cross(Vector3.UP) * side
	var a: Array = mine.dress.wall(q, x, RunTrap.SHIN)
	var b: Array = mine.dress.wall(q, -x, RunTrap.SHIN)
	var from: Vector3 = a[0] - x * 0.075
	var to: Vector3 = b[0] + x * 0.60
	from.y = mine.deck(from.x, from.z)
	to.y = mine.deck(to.x, to.z)
	return RunTrap.wire(self, from, to, -(p.way as Vector3) if rag else Vector3.ZERO)


## Lengths of pipe in two of the frames on the way.
func _hangs_chimes(i: int) -> void:
	var where := [98.0] if i <= _door("water") else [235.5] if i >= _door("woken") and i <= _door("pipes") else []
	for s: float in where:
		var best := {}
		for f: Dictionary in mine.timber.frames:
			if float(f.high) > 1.80 and (best.is_empty() or absf(float(f.gone) - s) < absf(float(best.gone) - s)):
				best = f
		if not best.is_empty():
			RunChimes.hung(self, best)


func made_safe(t: RunTrap) -> void:
	super(t)
	if once("breath"):
		Voice.grunt("rook", "relief", {"db": -8.0})


func goes_up(t: RunTrap, at: Vector3) -> void:
	super(t, at)
	stir._gone()


# ---------------------------------------------------------------- what he can press E at

func _uses(i: int) -> void:
	var d := mine.dress
	if i < 0:
		use(d.bench.origin, "Take the lamp", _takes_lamp, func() -> bool: return not lamp.there, 1.9)
	if i >= _door("woken"):
		use(d.spade_at, "Take the spade", _takes_spade, func() -> bool: return d.spade.visible and not fists.busy(), 1.8)


func _takes_lamp() -> void:
	mine.dress.bench_lamp.visible = false
	lamp.there = true
	Sfx.play("rack_grab", -4.0, 0.05)
	Sfx.play("switches", -9.0, 0.05, 0.9)
	hands.away = true
	after(0.45, func() -> void: hands.away = false)
	_shown = 0.0
	_note("lamp")


func _takes_spade() -> void:
	mine.dress.spade.visible = false
	RunStory.put("spade", true)
	Sfx.play("rack_grab", -3.0, 0.05, 0.85)
	Sfx.play("spade_hit", -20.0, 0.05, 1.3)
	fists.takes_spade()
	_note("spade in his hands")


# ---------------------------------------------------------------- who is there

func _whos_there(i: int) -> void:
	if i <= _door("gallery"):
		_gallery_men()
	elif i == _door("water"):
		_water_man()
	elif i == _door("dark"):
		_dark_man()
	elif i in [_door("spade"), _door("pipes")]:
		_last_man()
	elif i == _door("lift"):
		_lift_men()


func _spot(called: String, s: float) -> Vector3:
	return mine.along(called, s).at


func _main(s: float) -> Vector3:
	return mine.on_main(s).at


func _hunter(of: String, at: Vector3, rounds: Array, sly: bool) -> RunHunter:
	var s: RunSquad = squads[of] if squads.has(of) else squad(of, [])
	var d := put(s, "blade", at, 0.0) as RunHunter
	d.rounds = rounds
	d.sly = sly
	if rounds.size() > 1:
		d.yaw = atan2(rounds[1].x - at.x, rounds[1].z - at.z)
	return d


func _gallery_men() -> void:
	if squads.has("gallery"):
		return
	_hunter("gallery", _main(50.0), [_main(50.0), _main(31.5), _spot("south", 9.0), _spot("south", 24.0)], true)
	_hunter("gallery", _spot("north", 20.0), [_spot("north", 20.0), _spot("north", 6.0), _main(48.0), _main(63.5)], true)


## It stands in the water with its eyes off, in the mouth of a side way.
func _water_man() -> void:
	if squads.has("water"):
		return
	var at := _main(104.0)
	var by := _main(104.0)
	var least := 9.0
	for n in mine.nooks.all:
		if float(n.gone) > 90.0 and absf(float(n.gone) - 103.0) < least and mine.pool.deep(n.at) > 0.1:
			least = absf(float(n.gone) - 103.0)
			by = n.by
			at = (n.at as Vector3).lerp(n.by, 0.45)
	var d := _hunter("water", at, [], false)
	d.yaw = atan2(by.x - at.x, by.z - at.z) + 0.5
	d.sleeps = true
	mine.pool.legs.resize(2)
	mine.pool.legs.append(Vector3(at.x, mine.pool.level, at.z))


func _dark_man() -> void:
	if not squads.has("dark"):
		_hunter("dark", _main(170.0), [_main(170.0), _main(152.0), _spot("dcross", 6.0)], false)


func _last_man() -> void:
	if not squads.has("last"):
		_hunter("last", _main(204.0), [_main(204.0), _main(192.0), _spot("dark2", 12.0), _main(214.0)], false)


func _lift_men() -> void:
	if squads.has("lift"):
		return
	var a := RunMineDress.LIFT + Vector2(2.6, -2.8)
	var b := RunMineDress.LIFT + Vector2(-2.8, 2.6)
	_hunter("lift", mine.spot(a.x, a.y), [mine.spot(a.x, a.y), mine.spot(RunMineDress.LIFT.x - 2.4, RunMineDress.LIFT.y - 1.8), _spot("bore1", 6.0)], false)
	_hunter("lift", mine.spot(b.x, b.y), [mine.spot(b.x, b.y), mine.spot(RunMineDress.LIFT.x + 2.6, RunMineDress.LIFT.y + 1.0), _main(256.8)], false)


# ---------------------------------------------------------------- Epsilon

func _mate_here(i: int) -> void:
	if not RunStory.with_epsilon():
		return
	var back := mine.on_main(maxf(1.4, gone - 1.9))
	mate = RunMate.on(self, back.at, rad_to_deg(atan2(back.way.x, back.way.z)))
	mate.died.connect(func() -> void: RunStory.epsilon_is("dead"))
	RunVisor.pale(mate)
	_mate_lit = false
	_mate_lamp = 0.0
	if i >= _door("woken") and i <= _door("lift"):
		mate.away()


func _with_him() -> bool:
	return mate != null and mate.alive() and mate.here()


## His goes on a moment after yours, and off with it.
func _his_lamp(dt: float) -> void:
	if not _with_him() or not mate.has_method("lamp_on"):
		return
	var yes := lamp.on and lamp.there
	_mate_lamp = 0.0 if yes == _mate_lit else _mate_lamp + dt
	if _mate_lamp > 0.4:
		_mate_lamp = 0.0
		_mate_lit = yes
		mate.call("lamp_on", yes)


func _his_words() -> void:
	if not _with_him():
		return
	if you.pos.distance_to(_spot("in", 17.4)) < 2.6 and once("in pieces"):
		mate.says("He didn't look down.")
	for called: String in charges:
		var t: RunTrap = charges[called]
		if t.mode == RunTrap.SET and _calm > 3.0 and t.a.distance_to(you.pos) < 4.2 and mine.sees(you.head(), t.a + t.out * 0.2 + Vector3.UP * 0.15) and once("look down " + called):
			mate.says("Look down.")
	if _saved and you.pos.distance_to(mine.dress.crates) < 3.4 and _calm > 2.0 and once("kit"):
		mate.says("That's our new kit. It never came.")


# ================================================================ what happens

func _starts_out() -> void:
	after(1.6, func() -> void: say("rook", "The medic's got to come back this way."))
	if mate != null:
		after(5.4, func() -> void: mate.says("There's seven charges in there. I carried them for the engineers."))
		after(9.6, func() -> void: mate.says("Where there's a white rag on the roof, look down."))


func _runs(dt: float) -> void:
	_look_t -= dt
	if _look_t <= 0.0:
		_look_t = 0.1
		gone = mine.gone_by(you.pos)
		_at_a_door()
	_calm = 0.0 if droids.any(func(d: RunDroid) -> bool: return d.mode in [RunHunter.HUNTS, RunHunter.CUTS, RunHunter.DUELS, RunHunter.HELD, RunDroid.REELS]) or struggle != null else _calm + dt
	_sounds(dt)
	_guns_above(dt)
	_his_lamp(dt)
	_his_words()
	if _dark:
		return
	stir.tick(dt, gone, _calm > 5.0 and _lying <= 0.0)
	if struggle != null:
		struggle.tick(dt)
	_tips = move_toward(_tips, 1.0 if struggle != null else 0.0, dt / 0.42)
	if _rises:
		_lying = maxf(0.0, _lying - dt / 1.25)
		if _lying <= 0.0:
			_on_his_feet()
	if _through >= _door("fall") and not past("woken") and not busy():
		_before_the_fall()
	if squads.has("lift"):
		_he_turns_up(dt)
	if gone > OUT and not busy() and walk.pos.distance_to(_main(OUT)) < 2.0:
		_out()


## The next place, and who is in it. Once nobody is after him he comes back to
## the last door he has gone through.
func _at_a_door() -> void:
	if busy() or _dark or _lying > 0.0 or _main(gone).distance_to(you.pos) > 1.6:
		return
	while _through + 1 < DOORS.size() and gone >= float(DOORS[_through + 1][1]):
		_through += 1
		_whos_there(_through)
	if _calm < 1.0 or _through <= _door(at_mark) or DOORS[_through][0] == "woken":
		return
	mark(DOORS[_through][0])
	if past("spade"):
		drop("dark")
	if past("lift"):
		drop("last")


# ---------------------------------------------------------------- the roof comes down

func _before_the_fall() -> void:
	var p := Geometry3D.get_closest_point_to_segment(you.pos, _spot("fall", SHOOK), _spot("fall", COMES_DOWN + 4.0))
	if p.distance_to(you.pos) > 2.2:
		return
	var s := gone - mine.gone_by(_spot("fall", 0.0))
	if s > SHOOK and once("guns"):
		_note("guns")
		_shell(1.1)
		after(1.5, func() -> void: _shell(0.7))
		if _with_him():
			mate.stay_at(_spot("fall", SHOOK - 2.4), rad_to_deg(atan2(mine.along("fall", SHOOK).way.x, mine.along("fall", SHOOK).way.z)))
	if s > SHOOK + 2.6 and once("creaks"):
		Sfx.play_from("timber_creak", mine, _spot("fall", RunMineDress.FALLS) + Vector3.UP * 1.8, 4.0, 0.05, 0.8)
		mine.trickle(_spot("fall", RunMineDress.FALLS) + Vector3.UP * 1.8, 1.4)
	if s > COMES_DOWN and once("falls"):
		_comes_down()


func _comes_down() -> void:
	_note("the roof")
	_shell(1.6)
	Sfx.play_from("timber_creak", mine, _spot("fall", RunMineDress.FALLS + 0.6) + Vector3.UP * 1.8, 6.0, 0.02, 0.65)
	after(0.55, func() -> void:
		Sfx.play("roof_falls", 1.0)
		bits.shake = 1.2
		walk.held = true
		walk._climb = {}
		stir._gone()
		Voice.grunt("rook", "hurt", {"db": -2.0})
		_drops_on_him())
	after(1.30, _goes_black)


## Planks and stones past his eyes, and a wall of dust.
func _drops_on_him() -> void:
	var e := walk.eye()
	# (for a moment the day looks in where the roof was)
	mine.flares(e.origin - e.basis.z * 0.5 + Vector3.UP * 0.35, Color("c4ccd6"), 0.34, 0.95)
	for i in 10:
		var n := RunMineKit.broken(mine, Vector3(_rng.randf_range(0.5, 1.2), 0.036, 0.2), Transform3D.IDENTITY, 310 + i) if i < 4 else MeshInstance3D.new()
		if i >= 4:
			(n as MeshInstance3D).mesh = RunMineKit.stone(20 + i % 6, mine.rock)
			mine.add_child(n)
			n.scale = Vector3.ONE * _rng.randf_range(0.14, 0.34)
		var at := e.origin - e.basis.z * _rng.randf_range(0.6, 1.9) + e.basis.x * _rng.randf_range(-0.5, 0.5)
		n.position = at + Vector3.UP * 0.5
		n.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)
		var tw := n.create_tween().set_parallel()
		var secs := _rng.randf_range(0.35, 0.6)
		tw.tween_property(n, "position", Vector3(at.x, mine.deck(at.x, at.z) + 0.1, at.z), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "rotation", n.rotation + Vector3(2.0, 1.0, 1.5), secs)
		tw.chain().tween_interval(1.4)
		tw.chain().tween_callback(n.queue_free)
	for s: float in [0.0, 1.2, 2.4]:
		var p := _spot("fall", RunMineDress.FALLS + s)
		mine.trickle(p + Vector3.UP * 1.8, 0.6)
		mud(p + Vector3.UP, 40, 1.4)
	mine.dress.dust_wall(_spot("fall", COMES_DOWN - 0.4), mine.along("fall", COMES_DOWN).way)
	mine.dress.dust_wall(_spot("fall", COMES_DOWN + 2.4), -mine.along("fall", COMES_DOWN).way)
	_punch_v += Vector2(0.8, -2.6)


func _goes_black() -> void:
	if _down >= 0.0:
		return
	_dark = true
	_busy = true
	for k: String in squads.keys():
		drop(k)
	for b in bombs_:
		b.queue_free()
	if mate != null:
		mate.follow()
	hud.hush()
	hud.prompt()
	hud.goal("")
	_goal = ""
	hud.fade_out(0.10)
	Sfx.play("ears_ring", -6.0)
	Sfx.play("body_fall", -2.0, 0.05)
	RunStory.put("rifle", false)
	rifle = ""
	left = 0
	packs = 0
	lamp.there = false
	lamp.on = false
	after(3.4, func() -> void:
		mark("woken")
		_marks.rifle = ""
		_marks.packs = 0
		_marks.left = 0
		hands.clear()
		_reset()
		hud.fade_in(3.2))


## On his back in the dust, behind it.
func _wakes() -> void:
	var p := mine.along("fall", RunMineDress.WAKES)
	walk.pos = p.at
	_way = p.way
	walk.yaw = atan2(-_way.x, -_way.z)
	walk.pitch = 0.0
	walk.held = true
	walk._climb = {}
	_lying = 1.0
	fists.lower()
	var x := _way.cross(Vector3.UP)
	_over_him.visible = true
	for i in 3:
		var n := _over_him.get_child(i) as Node3D
		n.transform = Transform3D(Basis(Vector3.UP, walk.yaw + [0.22, -0.30, 0.10][i]) * Basis(Vector3.BACK, [0.34, -0.22, 0.62][i]), p.at + _way * [0.62, 0.98, 1.30][i] + x * [-0.04, 0.10, -0.12][i] + Vector3.UP * [0.40, 0.52, 0.70][i])
	mine.trickle(p.at + _way * 0.9 + Vector3.UP * 1.7, 2.5)
	after(1.4, func() -> void: mine.trickle(p.at - _way * 0.4 + x * 0.3 + Vector3.UP * 1.7, 1.5))
	_woke += 1
	after(2.2 if _woke < 2 else 1.0, func() -> void:
		fists.raise()
		Sfx.play("armour_move", -8.0, 0.1, 0.8))
	if _woke > 1:
		# (he has been here before, and knows what comes)
		_said["way out"] = true
		_goals()
		after(1.2, _one_goes_by.bind(0.6))
		return
	after(3.4, func() -> void: say("rook", "...Where's my rifle?"))
	after(5.4, func() -> void:
		_said["way out"] = true
		_goals())
	if mate == null:
		after(6.2, _one_goes_by.bind(2.6))
		return
	var there := {"at": mine.dress.behind_it, "unit": 5.0, "db": 5.0, "dull": 900.0}
	for e: Array in [[7.4, "epsilon", "Rook?"], [9.0, "rook", "I've lost my rifle."], [11.2, "epsilon", "I've still got mine."], [13.4, "rook", "That's good."], [15.2, "epsilon", "There's a side tunnel. I'll come round to you. Stay there."]]:
		after(float(e[0]), func() -> void:
			if e[1] == "rook":
				say("rook", e[2])
			else:
				hud.voice_from("epsilon", "Epsilon", e[2], there))
	after(17.6, _one_goes_by.bind(2.6))
	after(21.4, func() -> void: say("rook", "...I can't."))


## Far down the way one of them goes across, by the light that is left there.
## Halfway it stops, and after `waits` seconds it turns its head to him.
func _one_goes_by(waits: float) -> void:
	# (it comes again, even if he had got it)
	_shot.erase("first")
	var from := mine.along("dwest", 4.6).at as Vector3
	_on_top = _hunter("first", from, [], false)
	_on_top.goes_by(_main(SPOTS), waits)
	_on_top.runs_at.connect(_leaps_at_him, CONNECT_ONE_SHOT)
	_note("one goes by")


## It has seen him move, and it is there.
func _leaps_at_him() -> void:
	if _dark or not you.alive():
		return
	struggle = RunStruggle.new(self, _on_top, _way)
	struggle.over.connect(_rid_of_it)
	_note("it leaps at him")
	for i in 3:
		var n := _over_him.get_child(i) as Node3D
		var tw := n.create_tween().set_parallel()
		var to: Vector3 = n.position + _way.cross(Vector3.UP) * [0.42, -0.45, 0.30][i]
		to.y = mine.deck(to.x, to.z) + 0.03
		tw.tween_property(n, "position", to, 0.3)
		tw.tween_property(n, "rotation:z", 0.0, 0.3)


func _rid_of_it(won: bool) -> void:
	struggle = null
	_note("struggle %s" % ("won" if won else "lost"))
	if won:
		_rises = true
		_on_top.rounds = [_main(150.0), _main(143.0)]
		return
	var e := _eye()
	you.hurt = 1.0
	Sfx.play("blade_hit", 0.0, 0.05)
	hud.hit(1.0)
	_falls(_way)
	if not _fall.is_empty():
		_fall.from = e


func _on_his_feet() -> void:
	_rises = false
	walk.held = false
	walk.pitch = -0.05


# ---------------------------------------------------------------- at the lift

## The first one that has him there is Epsilon's.
func _he_turns_up(dt: float) -> void:
	if _saved or mate == null or not mate.alive():
		return
	var d: RunHunter = null
	for o: RunHunter in squads.lift.droids:
		if o.alive() and (o.mode == RunHunter.CUTS and o.t > 0.25 or o.mode == RunHunter.HUNTS and o.far() < 1.9):
			d = o
	if d == null:
		_comes_round(dt)
		return
	_saved = true
	var best := _main(245.0)
	var least := 9.0
	for p: Vector3 in [_main(244.5), _spot("bore1", 2.4), _main(256.0), mine.spot(RunMineDress.LIFT.x - 2.9, RunMineDress.LIFT.y - 3.2)]:
		# (a place he sees it from, and not one you're looking at)
		var to := (p - you.pos) * Vector3(1, 0, 1)
		var seen := to.normalized().dot(walk.forward())
		if to.length() > 2.4 and mine.sees(p + Vector3.UP * 1.45, d.middle()) and seen < least:
			least = seen
			best = p
	mate.turns_up(best, rad_to_deg(atan2(d.pos.x - best.x, d.pos.z - best.z)))
	mate.looks_at(d.middle())
	_note("Epsilon turns up")
	after(0.12, func() -> void: _shoots_it(d))


## Nobody there he could shoot, or Rook is past them: he comes out of that side
## tunnel all the same.
func _comes_round(dt: float) -> void:
	var free: bool = (squads.lift as RunSquad).left() == 0 or gone > float(DOORS[_door("up")][1])
	_quiet_t = _quiet_t + dt if free and _calm > 1.0 else 0.0
	if _quiet_t < 2.5:
		return
	var best := Vector3.INF
	var least := INF
	for p: Vector3 in [_spot("bore1", 2.4), _spot("bore1", 7.0), _main(244.5), _main(256.0), _main(264.0)]:
		var far := p.distance_to(you.pos)
		var to := (p - you.pos) * Vector3(1, 0, 1)
		if far > 3.0 and far < least and (to.normalized().dot(walk.forward()) < 0.2 or not mine.sees(you.head(), p + Vector3.UP * 1.3)):
			least = far
			best = p
	if best == Vector3.INF:
		return
	_saved = true
	mate.turns_up(best, rad_to_deg(atan2(you.pos.x - best.x, you.pos.z - best.z)))
	mate.says("It's me.")
	_note("Epsilon comes round")


func _shoots_it(d: RunHunter) -> void:
	if not d.alive():
		return
	var from := mate.pos + Vector3.UP * 1.42 + (d.pos - mate.pos).normalized() * 0.45
	var to := d.middle() + Vector3.UP * 0.12
	var go := (to - from).normalized()
	Sfx.play_from("blaster_light", mine, from, 2.0, 0.04)
	_muzzle(from, go, BLUE)
	_glows(from, BLUE, 0.6)
	var secs := _bolt(from, to, BLUE, "air")
	after(secs, func() -> void:
		if d.alive():
			_strikes(to, go)
			d.hit(to, go, 9.0))
	after(0.9, func() -> void:
		if mate != null and mate.here():
			mate.follow())


# ---------------------------------------------------------------- out

func _out() -> void:
	if not once("out"):
		return
	_note("out")
	if not quick:
		Sfx.music("", MUSIC_DB, 4.0)
	finish(takes_along())


# ================================================================ your eyes and hands

func _acts(h: Dictionary, dt: float) -> void:
	if _dark:
		return
	if struggle != null:
		if _fresh(h, "use"):
			struggle.push()
		return
	if _lying > 0.0:
		return
	super(h, dt)
	if _shown >= 0.0:
		_shown += dt
		if lamp.on:
			_shown = -1.0


## Nor do they while he gets to his feet.
func may_cut(d: RunHunter) -> bool:
	return _lying <= 0.0 and super(d)


## On his back he can turn his head, not more.
func _look(rel: Vector2) -> void:
	if _lying <= 0.0 or struggle != null or _busy:
		super(rel)
		return
	_lie_look = (_lie_look - rel * HubWalk.SENS * 0.6).clamp(Vector2(-0.7, -0.45), Vector2(0.7, 0.35))


func _eye() -> Transform3D:
	var e: Transform3D = super()
	if _lying <= 0.0 or _down >= 0.0:
		return e
	var look := _lie_look if struggle == null else Vector2.ZERO
	var breath := 0.012 * sin(clock * 1.7)
	var b := Basis.from_euler(Vector3(lerpf(ALONG, UP, TrooperRig.ease(_tips)) + look.y + breath + _punch.y, atan2(-_way.x, -_way.z) + look.x + _punch.x, 0.05))
	var on_back := Transform3D(b, walk.pos + Vector3.UP * (LIE + breath * 0.5))
	if not _rises:
		return on_back
	# (over one elbow, and up)
	var k := TrooperRig.ease(1.0 - _lying)
	var way := on_back.interpolate_with(e, k)
	way.basis = way.basis * Basis(Vector3.BACK, -0.30 * sin(k * PI))
	way.origin += _way.cross(Vector3.UP) * 0.16 * sin(k * PI)
	return way


## What is right before the lamp doesn't blind him, nor does a charge he has
## before his eyes in the visor.
func _view(dt: float) -> void:
	var at_it := INF
	for t in traps:
		if t._case != null:
			at_it = minf(at_it, t._case.global_position.distance_to(cam.global_position))
	mine.visor.close = move_toward(mine.visor.close, 1.0 - smoothstep(0.4, 1.0, at_it), 4.0 * dt)
	super(dt)
	var far := _eye().origin.distance_to(mine.spot_lit) if mine.spot_lit != Vector3.INF else 9.0
	for d in droids:
		if d.alive() and lamp.shows(d.middle()):
			far = minf(far, d.middle().distance_to(_eye().origin) + 0.4)
	_glare = lerpf(_glare, lerpf(0.30, 1.0, smoothstep(0.6, 5.0, far)), 1.0 - exp(-7.0 * dt))
	lamp.light.light_energy *= _glare


func _hints() -> void:
	if struggle != null:
		if struggle.draws():
			hud.prompt("E", "Push")
		else:
			hud.prompt()
	elif not fists.hint().is_empty():
		var h := fists.hint()
		hud.prompt(h[0], h[1])
	elif _shown >= 0.0 and _shown < 9.0:
		hud.prompt("F", "Lamp")
	else:
		hud.prompt()


func _screen() -> void:
	super()
	if _dark or _lying > 0.0 and struggle == null:
		hud.prompt()


# ================================================================ what one hears

func _step(speed: float) -> void:
	var deep := mine.pool.deep(you.pos)
	if deep < 0.08:
		super(speed)
		return
	var hard := clampf(speed / 2.0, 0.3, 1.5)
	Sfx.play("wade", -13.0 + 5.0 * hard, 0.1, 1.0 if deep > 0.25 else 1.2)
	mine.pool.splash(you.pos + walk.forward() * 0.15, 0.35 + 0.35 * hard)
	you.noise = maxf(you.noise, WADES_LOUD * (0.45 if walk.low else 1.0 if speed < 2.4 else 1.6))


func _sounds(dt: float) -> void:
	_drip_t -= dt
	if _drip_t <= 0.0:
		_drip_t = _rng.randf_range(0.5, 2.6)
		var near := mine.dress.drips.filter(func(p: Vector3) -> bool: return p.distance_to(you.pos) < 16.0)
		if not near.is_empty():
			Sfx.play_from("drip", mine, near[_rng.randi_range(0, near.size() - 1)], -5.0, 0.15)
	_creak_t -= dt
	if _creak_t <= 0.0:
		_creak_t = _rng.randf_range(11.0, 26.0)
		Sfx.play_from("timber_creak", mine, _main(clampf(gone + _rng.randf_range(-9.0, 9.0), 1.0, 340.0)) + Vector3.UP * 1.7, -7.0, 0.15)
	var want := _calm > 4.0 and not _dark
	if want != _loud and not quick:
		_loud = want
		Sfx.music_level(MUSIC_DB if want else FIGHT_DB, 5.0 if want else 0.8)


## The guns up there: far off in the beginning, right over him on the way up.
func _guns_above(dt: float) -> void:
	_shell_t -= dt
	if _shell_t > 0.0 or _dark:
		return
	var up := clampf((gone - 255.0) / 60.0, 0.0, 1.0)
	_shell_t = _rng.randf_range(14.0, 27.0) if up <= 0.0 else _rng.randf_range(3.2, lerpf(9.0, 5.0, up))
	_shell(lerpf(0.35, 0.95, up))


## One of them: a thud one feels more than hears, and dust off the roof.
func _shell(k: float) -> void:
	Sfx.play("boom_far", lerpf(-17.0, -1.0, clampf(k, 0.0, 1.0)), 0.1, 0.62)
	bits.shake = maxf(bits.shake, 0.32 * k)
	if k < 0.3:
		return
	after(0.12, func() -> void:
		for i in 1 + int(k * 3.0):
			var p := _main(clampf(gone + _rng.randf_range(-1.0, 6.5), 1.0, 345.0))
			mine.trickle(p + Vector3.UP * (mine.head_room(p) - 0.12), _rng.randf_range(0.5, 1.1)))
	for l in mine.lanterns:
		if (l.at as Vector3).distance_to(you.pos) < 14.0 and not l.get("out", false):
			_swings(l, k)


## A lantern that hangs there swings with it.
func _swings(l: Dictionary, k: float) -> void:
	var n := l.node as Node3D
	if mine.space(Vector2(n.position.x, n.position.z)) < 0.2 or n.position.y - mine.deck(n.position.x, n.position.z) < 0.8:
		return
	var tw := n.create_tween()
	var a := 0.10 * k
	for i in 5:
		tw.tween_property(n, "rotation:z", a * (1.0 if i % 2 == 0 else -1.0), 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		a *= 0.62
	tw.tween_property(n, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
