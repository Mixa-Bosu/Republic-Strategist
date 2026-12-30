class_name RunDuel
extends RefCounted
## How a commando droid fights a man who has no rifle. It keeps just out of his
## reach, goes round him with its blade up, and a fist that comes then only
## meets steel. It comes in with one of its MOVES: a slash, a chop or a rush
## can be caught, a kick and a leap one has to get out of the way of. Now and
## then it only makes as if, the more so when he has caught it before. After a
## cut that went past him, and when it has been thrown, it is open. The worse
## it is off, the less it waits.

const GRIT := 140.0               ## what it can take
## What each blow of his takes off it.
const HURTS := {"jab": 9.0, "cross": 11.0, "hook": 17.0, "heavy": 26.0, "elbow": 11.0, "slam": 24.0, "spade": 48.0}
const AWAY := 2.05                ## metres it keeps from him between two cuts
const WAITS := 2.9                ## ... while another one is at him
const LOSES := 4.4                ## further off than this it runs after him again
const HOP := 0.26                 ## seconds it jumps back for
const TAKES := 3                  ## blows it lets land before it gets away
## clip, where in it the blow lands, the part of it that is played, how fast,
## what it does to him, how far round it and how far off it still has him.
const MOVES := {
	"slash": {"clip": "swing", "at": 0.80, "from": 0.12, "to": 1.50, "pace": 1.12, "much": 0.38, "wide": 0.80, "far": 1.62, "catch": true},
	"chop": {"clip": "chop", "at": 0.82, "from": 0.16, "to": 1.70, "pace": 1.08, "much": 0.50, "wide": 0.32, "far": 1.70, "catch": true},
	"back": {"clip": "backhand", "at": 1.42, "from": 0.88, "to": 2.30, "pace": 1.18, "much": 0.38, "wide": 0.90, "far": 1.60, "catch": true},
	"rush": {"clip": "swing", "at": 0.80, "from": 0.20, "to": 1.50, "pace": 1.0, "much": 0.42, "wide": 0.70, "far": 1.62, "catch": true},
	"kick": {"clip": "kick", "at": 0.69, "from": 0.10, "to": 1.25, "pace": 1.05, "much": 0.14, "wide": 0.42, "far": 1.55, "catch": false},
	"leap": {"clip": "leap", "at": 1.74, "from": 0.85, "to": 2.90, "pace": 1.0, "much": 0.60, "wide": 0.45, "far": 1.75, "catch": false},
}

var d: RunHunter
var grit := GRIT
var move := {}                    ## the one it is in, or nothing
var called := ""
var past := false                 ## its last one went past him
var cuts_ := 0                    ## how often it has come at him
var _next := 0.7                  # seconds until it comes in
var _open := 0.0                  # ... and that it still stands open
var _took := 0                    # blows since it was open last
var _hop := 0.0
var _round := 1.0
var _round_t := 0.0
var _then := ""                   # what follows this one
var _fake := -1.0                 # seconds into it that it breaks off
var _faked := false
var _landed := false
var _was := ""
var _hitch := 0.0
var _rng := RandomNumberGenerator.new()


func _init(droid: RunHunter) -> void:
	d = droid
	_rng.seed = hash(d.pos) + 7


func hurt() -> float:
	return 1.0 - grit / GRIT


## Can he get at it now?
func is_open() -> bool:
	return _open > 0.0 or d.mode in [RunDroid.REELS, RunHunter.HELD] or d.mode == RunHunter.CUTS and _landed


## Seconds until the blow lands.
func lands_in() -> float:
	return (float(move.at) - float(move.from)) / float(move.pace) - d.t if not move.is_empty() else 9.0


func begins() -> void:
	_next = _rng.randf_range(0.35, 0.8)
	_open = 0.0
	_round = 1.0 if _rng.randf() < 0.5 else -1.0


# ================================================================ between two cuts

func tick(dt: float) -> void:
	var far := d.far()
	_open = maxf(0.0, _open - dt)
	d._eyes_on(d.foe.chest())
	d._swing(d._to_foe(), 12.0, 8.0, dt)
	var out := ((d.pos - (d.foe.pos as Vector3)) * Vector3(1, 0, 1)).normalized()
	if _hop > 0.0:
		_hop -= dt
		d.vel = out * 4.6 * clampf(_hop / HOP + 0.35, 0.0, 1.0)
		d._moves(dt)
		_steps(dt)
		return
	if _open > 0.0:
		d.vel = d.vel.move_toward(Vector3.ZERO, 14.0 * dt)
		d._moves(dt)
		d.rig.drive("idle", 0.7, 0.2)
		return
	if far > LOSES or not d.land.sees(d.pos + Vector3.UP, (d.foe.pos as Vector3) + Vector3.UP * 0.9):
		d._go(RunHunter.HUNTS)
		return
	_took = 0
	_next -= dt
	var mine: bool = d.up.may_cut(d)
	# (he is right at it: it won't wait for long)
	if far < 1.45:
		_next = minf(_next, 0.22)
	if _next <= 0.0 and mine:
		_comes_in(far)
		return
	_round_t -= dt
	if _round_t <= 0.0:
		_round_t = _rng.randf_range(0.6, 1.5)
		_round = [1.0, -1.0, 0.0][_rng.randi_range(0, 2)] if _round != 0.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
	var keeps := AWAY + 0.16 * sin(d.t_all * 1.7) if mine else WAITS
	var want := Vector3(out.z, 0, -out.x) * _round * (0.95 if mine else 1.5) + out * clampf((keeps - far) * 3.0, -2.0, 2.1)
	d.vel = d.vel.move_toward(want, 9.0 * dt)
	var meant := d.vel.length()
	if d._moves(dt) < meant * 0.4 and _round != 0.0 and _round_t < 0.9:
		_round = -_round
		_round_t = _rng.randf_range(0.5, 1.0)
	_steps(dt)


## Its feet go the way it goes, its blade stays on him.
func _steps(dt: float) -> void:
	var v := d.vel.length()
	if v < 0.22:
		d.rig.drive("idle", 1.0, 0.25)
		return
	var ahead := d.vel.dot(Vector3(sin(d.yaw), 0, cos(d.yaw)))
	var side := d.vel.dot(Vector3(cos(d.yaw), 0, -sin(d.yaw)))
	if absf(side) > absf(ahead) * 1.1:
		d.rig.drive("blade/step_left" if side > 0.0 else "blade/step_right", clampf(v / 1.05, 0.55, 1.7), 0.18)
	elif ahead > 0.0:
		d.rig.drive("walk_forward", clampf(v / 1.25, 0.6, 1.7), 0.2)
	else:
		d.rig.drive("blade/step_back", clampf(v / 1.1, 0.6, 2.2), 0.18)
	_hitch -= dt
	if hurt() > 0.55 and _hitch <= 0.0:
		_hitch = _rng.randf_range(1.2, 3.0)
		_spits()


# ================================================================ in

func _comes_in(far: float) -> void:
	var tall := d.land.head_room(d.pos) > 3.2 and d.land.head_room(d.foe.pos) > 3.2
	# (caught by the arm twice, it uses its boots more)
	var knows := clampf(d.up.fists.caught - 1, 0, 4)
	var may := {"slash": 3.0, "chop": 3.0, "kick": 0.0 if cuts_ < 2 else 1.4 + 1.2 * hurt() + 0.9 * knows, "rush": 0.0 if far < 1.9 else 1.2, "leap": 2.4 if tall and far > 1.8 and cuts_ > 0 else 0.0}
	if may.has(_was):
		may[_was] = float(may[_was]) * 0.35
	var all := 0.0
	for k: String in may:
		all += may[k]
	var at := _rng.randf() * all
	var takes := "slash"
	for k: String in may:
		at -= float(may[k])
		if at <= 0.0:
			takes = k
			break
	# (the first of them comes plainly, so that he learns how it looks)
	var sly := clampf(0.08 * d.up.fists.caught + 0.16 * hurt(), 0.0, 0.40) if d.up.fists.caught > 0 and not _faked else 0.0
	_faked = false
	_then = "back" if takes == "slash" and cuts_ > 1 and _rng.randf() < 0.30 + 0.35 * hurt() else ""
	_cuts(takes)
	if takes in ["slash", "chop", "rush"] and _rng.randf() < sly:
		_faked = true
		_fake = lands_in() - _rng.randf_range(0.20, 0.27)
		_then = ""


func _cuts(which: String) -> void:
	d._go(RunHunter.CUTS)
	d.gone_by += 1
	cuts_ += 1
	called = which
	_was = which
	move = MOVES[which]
	past = false
	_landed = false
	_fake = -1.0
	(d.rig as BladeRig).gesture(move.clip, 0.10, float(move.pace), move.from, move.to)
	d._trail_t = -(lands_in() - 0.2) if which != "kick" else -INF
	if which in ["kick", "leap"]:
		d.flares()
		Sfx.play_from("servo_turn", d.land, d.pos + Vector3.UP, 1.0, 0.05, 1.5 if which == "kick" else 1.1)


## Would it have somebody there?
func reaches(p: Vector3) -> bool:
	var to := (p - d.pos) * Vector3(1, 0, 1)
	return to.length() < float(move.far) and (absf(angle_difference(d.yaw, atan2(to.x, to.z))) < float(move.wide) or to.length() < 0.5)


func cutting(dt: float) -> void:
	var left := lands_in()
	d._eyes_on(d.foe.chest())
	var far := d.far()
	if left > 0.13:
		d._swing(d._to_foe(), 13.0 if left > 0.25 else 7.0, 8.0, dt)
		var gap := 1.12 if called == "kick" else RunHunter.GAP
		if far > gap:
			var top := 5.6 if called in ["rush", "leap"] else 3.9
			d.vel = ((d.foe.pos as Vector3) - d.pos) * Vector3(1, 0, 1)
			d.vel = d.vel.normalized() * minf((far - gap) / maxf(left - 0.06, 0.08), top)
			d._moves(dt)
	else:
		d.vel = d.vel.move_toward(Vector3.ZERO, 26.0 * dt)
		d._moves(dt)
	if _fake > 0.0 and d.t >= _fake:
		_breaks_off()
		return
	if left <= 0.0 and not _landed:
		_landed = true
		past = true
		d.cuts.emit(d)
		if d.mode != RunHunter.CUTS or not d.alive():
			move = {}
			return
		if past and called in ["chop", "leap"]:
			_into_the_floor()
	var ends := (float(move.to) - float(move.from)) / float(move.pace)
	if _then != "" and _landed and d.t > lands() + 0.16:
		var which := _then
		_then = ""
		_cuts(which)
	elif _landed and d.t > (lands() + 0.42 if not past else ends):
		_done()


func lands() -> float:
	return (float(move.at) - float(move.from)) / float(move.pace)


## A cut that never comes, and the next one right behind it.
func _breaks_off() -> void:
	_fake = -1.0
	move = {}
	d._trail_t = -1.0
	d.rig.drive("idle", 1.4, 0.10)
	(d.rig as BladeRig).ends_gesture(0.12)
	d._go(RunHunter.DUELS)
	_next = _rng.randf_range(0.10, 0.26)
	d.up._note("%s only makes as if" % d.kind)


## Out of it again. If it went past him it needs a moment.
func _done() -> void:
	_open = maxf(_open, (0.62 if called in ["chop", "leap"] else 0.46) - 0.16 * hurt()) if past else 0.0
	move = {}
	d._go(RunHunter.DUELS)
	_next = (lerpf(1.35, 0.55, hurt()) * _rng.randf_range(0.7, 1.35)) + _open
	if not past:
		_hop = HOP * 0.6


func _into_the_floor() -> void:
	var at := d.pos + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.25
	at.y = d.land.lie(at.x, at.z) + 0.06
	Sfx.play_from("blade_clash", d.land, at, -7.0, 0.1, 0.7)
	Sfx.play_from("spade_hit", d.land, at, -10.0, 0.1, 1.3)
	d.up.mud(at, 8, 0.5)
	_sparks(at, Vector3.UP, 5)


# ================================================================ what he does to it

## A blow of his gets there. What it came to: "guard" (it had its blade up),
## "open", or "down".
func takes(what: String, at: Vector3, way: Vector3) -> String:
	d.last = d.foe.pos
	d._lost = 0.0
	d._notices = 1.0
	d.sleeps = false
	var winds := d.mode == RunHunter.CUTS and not _landed
	if not is_open() and not winds and d.mode in [RunHunter.DUELS, RunHunter.HUNTS]:
		return _on_its_guard(what, at, way)
	_took += 1
	grit -= float(HURTS[what]) * (1.3 if winds else 1.0)
	d.up._note("%s: %.0f left" % [what, grit])
	d._glow(Color(RidgeTrenchDroid.STRUCK, 0.22))
	if grit <= 0.0:
		d.done_for(at, way)
		return "down"
	if hurt() > 0.55:
		d.half_blind()
		_spits()
	if what == "elbow":
		if d.rig.body != null:
			d.rig.body.rock(way, 1.8)
		return "open"
	if what in ["hook", "heavy", "slam", "spade"]:
		_open = 0.55 if what == "slam" else 0.30
		move = {}
		d.thrown(way, {"hook": 1.9, "heavy": 2.8, "slam": 0.8, "spade": 3.0}[what], 0.45 if what != "slam" else 0.9)
	elif d.rig.body != null:
		# (a blow while it winds up hurts it, but its blade still comes)
		d.rig.body.rock(way, 2.4)
		if not winds:
			d.vel = way * 0.8
			d._moves(0.06)
	if _took >= TAKES and what != "slam":
		_open = 0.0
		_hop = HOP
		_next = _rng.randf_range(0.45, 0.8)
		d._wait = minf(d._wait, 0.10)       # (it's off, reeling or not)
	return "open"


func _on_its_guard(what: String, at: Vector3, way: Vector3) -> String:
	Sfx.play_from("blade_clash", d.land, at, -5.0 if what in ["heavy", "spade"] else -11.0, 0.08, 1.2)
	_sparks(at, -way, 5)
	if d.mode == RunHunter.HUNTS:
		d._go(RunHunter.DUELS)
	if what in ["heavy", "spade"]:
		# (that goes through its guard)
		grit -= float(HURTS[what]) * 0.25
		_open = 0.85 if what == "heavy" else 0.6
		_next = _open + _rng.randf_range(0.3, 0.7)
		d.thrown(way, 2.2, 0.34)
		if grit <= 0.0:
			d.done_for(at, way)
			return "down"
		return "open"
	(d.rig as BladeRig).gesture("block", 0.07, 1.7, 0.22, 0.95)
	d.vel = way * 0.6
	if _rng.randf() < 0.55:
		_next = minf(_next, _rng.randf_range(0.16, 0.34))
	return "guard"


## Out of his hands again, or up from where it was thrown.
func shaken(secs: float) -> void:
	_open = maxf(_open, secs)
	_took = 0
	move = {}
	_next = secs + _rng.randf_range(0.3, 0.8)


func _spits() -> void:
	var at := d.pos + Vector3.UP * _rng.randf_range(1.1, 1.6)
	_sparks(at, Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)).normalized(), 5)
	Sfx.play_from("sparks", d.land, at, -12.0, 0.1, 1.2)


func _sparks(at: Vector3, way: Vector3, n: int) -> void:
	var from: int = d.up.fx.get_child_count()
	d.up.fx.sparks(at, way, n, Color(1.0, 0.78, 0.45), 0.6)
	d.up.through_fog(from)
