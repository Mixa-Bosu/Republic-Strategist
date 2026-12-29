class_name Lull
extends Node
## The field while you think (v0.173). Casper: "some idle fire that happens
## between the troopers and droids", "some idle animations like very
## occasionally one checks their rifle". Nothing here touches the rules: no
## shot hits, nobody moves a tile, the dice aren't asked. It waits until
## nothing else is going on and stops the moment you do something.

const CALM := 2.2                   # seconds of quiet before anything starts
const GAP := Vector2(3.5, 8.0)      # between two exchanges of fire (seconds)
const LATER := 2.4                  # and how much longer those get while you take your time
const TIRED := 70.0                 # (after so many seconds)
const FAR := 15.0                   # who still shoots at whom (tiles)
const BACK := 0.5                   # how often somebody fires back
const MOVES := Vector2(9.0, 24.0)   # between two men who pass the time
const QUIET := -7.0                 # how much softer than a real shot (dB)
const MANY := -12.0                 # ... with all of them at it, right by the camera,
const MOST := -5.0                  # and the most any of it comes to there (Sfx.play_from)

static var on := DisplayServer.get_name() != "headless"

var view: BattleView
var _calm := 0.0
var _fire_in := 4.0
var _move_in := 6.0
var _now := {}                      # the shot being fired: {"f", "at", "go"}
var _blaze := 0.0                   # all of them at it, for so many seconds more
var _busy_at := {}                  # ... and when each of them is next
var _going := []                    # those shots: as _now, but as many as there are
var _rng := RandomNumberGenerator.new()


func _init(of: BattleView) -> void:
	view = of
	name = "Lull"
	_rng.randomize()


func _process(delta: float) -> void:
	if not on:
		return
	if _blaze > 0.0:
		_all_at_it(delta)
		return
	if not _quiet():
		stop()
		return
	_calm += delta
	if _calm < CALM:
		return
	_fire_in -= delta
	_move_in -= delta
	if _fire_in <= 0.0 and _now.is_empty():
		_fire_in = _rng.randf_range(GAP.x, GAP.y) * lerpf(1.0, LATER, clampf(_calm / TIRED, 0.0, 1.0))
		_open_up()
	if _move_in <= 0.0:
		_move_in = _rng.randf_range(MOVES.x, MOVES.y)
		_pass_time()


## Is it your turn, with nothing going on and nothing being aimed?
func _quiet() -> bool:
	var b: Node = view.rules
	if b == null or not view.is_visible_in_tree() or not b.animate or not b.player_turn or b.busy or b._ending or b.mode != "move" \
			or view.landing() or view.aim.active():
		return false
	for v: Dictionary in view._units.values():
		if int(v.get("volley", 0)) > 0:
			return false
		var f := v.get("fighter") as Fighter
		if f == null or f.done or not _now.is_empty() and is_same(f, _now.f) or _going.any(func(it): return is_same(it.f, f)):
			continue
		if f.held or not f.target.is_empty() or not f._job.is_empty() and f._job.do == "run":
			return false
	return true


## They are in the middle of it as this field comes up (VetRise): everybody who
## has somebody to shoot at does, each in his own time. After that it's as
## always, with no wait first. `not_yet`: {uid: seconds} for who starts later.
func blaze(seconds: float, not_yet := {}) -> void:
	_blaze = seconds
	_busy_at = not_yet
	_hush(seconds > 0.0)
	_calm = CALM
	_fire_in = 0.8


func _hush(on_: bool) -> void:
	if view.fx != null:
		view.fx.heard = MANY + 4.0 if on_ else 0.0
		view.fx.heard_most = MOST if on_ else 3.0


func _all_at_it(delta: float) -> void:
	_blaze -= delta
	if _blaze < 0.5:
		return                       # (they get to the end of what they're firing)
	for uid in view._units:
		var f := view._units[uid].get("fighter") as Fighter
		if f == null or f.done:
			continue
		if not _busy_at.has(uid):
			_busy_at[uid] = _rng.randf_range(0.0, 0.7)
		_busy_at[uid] -= delta
		if _busy_at[uid] > 0.0 or not _can_fire(f, _blaze > 1.4):
			continue
		var foes: Array = f._foes().filter(func(o): return _worth(f, o) > 0.0 and _over_there(f, o))
		if foes.is_empty():
			continue
		_busy_at[uid] = _rng.randf_range(1.5, 2.2)
		_fire(f, foes[_rng.randi() % foes.size()], 9, false)


## Is that one on the other side of what he's behind? (Behind his back: he'd turn
## round to you with it in the middle of the picture.)
func _over_there(f: Fighter, o: Dictionary) -> bool:
	var d := Vector2(f.stance.dir)
	return not f.clone or f.stance.kind != Fighter.LOW or Vector2(o.cell - f.u.cell).normalized().dot(d) > 0.25


## Another field: nothing of the last one is left.
func reset() -> void:
	_now = {}
	_going = []
	if _blaze > 0.0:
		_hush(false)
	_blaze = 0.0
	_calm = 0.0


## Whatever is going on here is over: you have something for them to do.
func stop() -> void:
	_calm = 0.0
	_fire_in = minf(_fire_in, _rng.randf_range(1.0, 4.0))
	var all := _going if _now.is_empty() else _going + [_now]
	_now = {}
	_going = []
	for it in all:
		_break_off(it)


func _break_off(it: Dictionary) -> void:
	var f: Fighter = it.f
	var at: Dictionary = it.at
	it.go = false
	if is_instance_valid(f) and not f.done and not f.held and is_same(f.target, at) and int(view._units.get(f.u.t.uid, {}).get("volley", 0)) <= 0:
		f.stand_down()


# ================================================================ idle fire

func _open_up() -> void:
	var pairs := []
	var sum := 0.0
	for v: Dictionary in view._units.values():
		var f := v.get("fighter") as Fighter
		if not _can_fire(f):
			continue
		for o: Dictionary in f._foes():
			var w := _worth(f, o)
			if w > 0.0:
				pairs.append([f, o, w])
				sum += w
	var r := _rng.randf() * sum
	for p in pairs:
		r -= p[2]
		if r <= 0.0:
			_fire(p[0], p[1], 0)
			return


func _can_fire(f: Fighter, him_too := false) -> bool:
	if f == null or f.done or not f.moves or not f.idle() or f.watch_dir != null or f.flat or f.busy_hands or f.eyes_on != null or not view.shows(f.u):
		return false
	var u := f.u
	if u.get("idle", false) or int(u.get("stunned", 0)) > 0 or int(u.hp) <= 0 or not him_too and is_same(u, view.rules.selected) or String(u.get("weapon", "rifle")) == "sniper":
		return false
	if f.clone:
		var me := f.rig as TrooperRig
		return me.armed and not me.is_gesturing() and me.gun != "z6" and not me._tube_out()
	return not (f.rig is DroidekaRig or f.rig is BladeRig or f.rig is SharpRig or f.rig is RocketRig and f.held or f.rig is RadioRig and (f.rig as RadioRig).calling) and f.small == ""


## How likely it is that he fires at that one (0: not at all).
func _worth(f: Fighter, o: Dictionary) -> float:
	var him := view.fighter(o)
	if him == null or him.done or int(o.hp) <= 0 or not view.shows(o) or not him._foes().any(func(x): return is_same(x, f.u)):
		return 0.0                    # (nobody shoots at a man who doesn't know of him)
	if VetLanding.spares(view.rules, o):
		return 0.0                    # (they never do there)
	var far := Vector2(o.cell).distance_to(Vector2(f.u.cell))
	if far > FAR or not view.rules.sight_line(f.u.cell, o.cell).ok:
		return 0.0
	return (0.4 if is_same(o, view.rules.selected) else 1.0) / (3.0 + far)


func _fire(f: Fighter, at: Dictionary, back: int, only := true) -> void:
	var it := {"f": f, "at": at, "go": true}
	if only:
		_now = it
	else:
		_going.append(it)
	var lead := f.aim_time(at)
	f.aim(at)
	var tw := view._tw()
	tw.tween_interval(lead + _rng.randf_range(0.15, 0.5))
	var n := _rng.randi_range(1, 3)
	for i in n:
		tw.tween_callback(func(): _bolt(it, i))
		tw.tween_interval(_rng.randf_range(0.13, 0.3))
	tw.tween_interval(_rng.randf_range(0.25, 0.8))
	tw.tween_callback(func():
		if not it.go:
			return
		if only:
			_now = {}
		else:
			_going.erase(it)
		if is_instance_valid(f) and is_same(f.target, at):
			f.stand_down()
		var him := view.fighter(at)
		if back < 2 and _rng.randf() < BACK and _can_fire(him) and _worth(him, f.u) > 0.0:
			# (He has had enough of that.)
			view.after(_rng.randf_range(0.5, 1.6), func():
				if _calm > CALM and _now.is_empty() and _can_fire(him):
					_fire(him, f.u, back + 1)))


func _bolt(it: Dictionary, i: int) -> void:
	var f: Fighter = it.f
	if not it.go or not is_instance_valid(f) or f.done or not is_same(f.target, it.at) or f._up() < 0.75:
		return
	var from: Vector3 = f.rig.muzzle()
	var miss := view._miss_place(f.u, it.at, from)
	var to: Vector3 = miss[0]
	if view.goals != null and view.goals.stops(from, to):
		to = view.goals.skin(from, to)
		miss[1] = "shield"
	f.rig.recoil()
	var many := _blaze > 0.0
	view.gun_heard(f.u, i, false, MANY if many else QUIET, 0.08, MOST if many else 3.0)
	view.fx.muzzle(from, (to - from).normalized(), Color("ff3b3b") if f.u.side == Game.CIS else Color("4fc3ff"), 0.9)
	view.fx.bolt(from, to, Color("ff3b3b") if f.u.side == Game.CIS else Color("4fc3ff"), miss[1], 0.9)
	if i > 0:
		return
	var him := view.fighter(it.at)
	view.after(from.distance_to(to) / BattleFx.SPEED, func():
		if not is_instance_valid(him) or him.done:
			return
		Sfx.play_at("bolt_past", him.node, MANY if many else QUIET, 0.08, 1.0, 0.0, MOST if many else 3.0)
		if him.idle() and him.gaze != null:
			him.gaze.duck(_rng.randf_range(0.5, 1.0))
			him.rock((him.node.position - from).normalized(), 0.45))
	view.stir(f.u, 0.35, 1.4)


# ================================================================ passing the time

func _pass_time() -> void:
	var who := []
	for v: Dictionary in view._units.values():
		var f := v.get("fighter") as Fighter
		if f == null or f.done or not f.moves or not f.idle() or f.flat or f.busy_hands or f.eyes_on != null or not view.shows(f.u) or f.watch_dir != null or int(f.u.hp) <= 0 or int(f.u.get("stunned", 0)) > 0:
			continue
		who.append(f)
	if not who.is_empty():
		(who[_rng.randi() % who.size()] as Fighter).pass_time(_rng)
