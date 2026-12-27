class_name Gaze
extends RefCounted
## What a man looks at while nobody asks anything of him (v0.173). Casper: "The
## heads of all the troopers staring toward the enemy as they take cover looks a
## little awkward, can we have some looking forward, some looking at the enemy".
## Each makes up his own mind: one of the enemy, round the edge of his cover,
## the way he faces, out to a side, a mate, his rifle. Nobody stares into the
## rock he is behind: what stands right before his eyes is looked past.
##
## His Fighter asks `at()` every frame; `stir()` tells him that something
## happens over there.

enum { FOE, AHEAD, ASIDE, MATE, GUN, STIR }

const CLEAR := 2.4                  # how far he wants to see at the least (metres)
const NECK := 1.22                  # how far round his head goes from his chest (radians)
const MATES := 9.0                  # who is near enough to look at (metres)

var f: Fighter
var kind := AHEAD
var hold := 0.0                     # seconds until he looks somewhere else
var _who := {}                      # the unit he looks at, for those kinds
var _way := 0.0                     # else which way (world, radians), and how far down
var _dip := 0.0
var _check := 0.0                   # until he asks again whether that is still free to see
var _free := true
var _quick := 7.0
var _rests := 0.0                   # seconds his clip still has his head
var _next := []                     # what stirs: [seconds until he looks, unit or place, for how long]
var _rng := RandomNumberGenerator.new()      # (his own: the rules' dice don't hear of it)


func _init(of: Fighter) -> void:
	f = of
	_rng.randomize()
	hold = _rng.randf_range(0.0, 1.5)


## His clip has his head for so long (he looks his rifle over).
func rest(seconds: float) -> void:
	_rests = seconds
	_next = []


## One of his own he turns to now, to say something ({} = nobody near).
func mate() -> Dictionary:
	var near := _mates()
	if near.is_empty():
		return {}
	kind = MATE
	_who = near[0]
	_check = 0.0
	hold = _rng.randf_range(2.0, 3.0)
	return _who


## Where he looks now (world space), or null: as his clip has it.
func at(delta: float) -> Variant:
	var b: BodyLayer = f.rig.body
	if _rests > 0.0:
		_rests -= delta
		return null
	hold -= delta
	_check -= delta
	if not _next.is_empty():
		_next[0] -= delta
		if _next[0] <= 0.0:
			_turn_to(_next)
			_next = []
	if hold <= 0.0 or not _still_there():
		_choose()
	b.look_quick = _quick
	b.look_down = move_toward(b.look_down, 46.0 if kind == GUN else BodyLayer.LOOK_PITCH, delta * 60.0)
	var eye := b.eyes()
	if kind == GUN:
		return eye + Vector3(sin(_way), 0.0, cos(_way)) * 0.55 + Vector3(0, -0.42, 0)
	var to := eye + Vector3(sin(_way) * cos(_dip), sin(_dip), cos(_way) * cos(_dip)) * 8.0
	if kind in [FOE, MATE, STIR] and not _who.is_empty():
		to = _face_of(_who)
	if _check <= 0.0:
		_check = _rng.randf_range(0.3, 0.5)
		_free = _sees(eye, to)
		if not _free:
			_way = _past(eye, atan2(to.x - eye.x, to.z - eye.z))
			_dip = _rng.randf_range(-0.07, 0.02)
	if not _free:
		to = eye + Vector3(sin(_way) * cos(_dip), sin(_dip), cos(_way) * cos(_dip)) * 8.0
	return to


## Something happens there (a unit, or a place): he may turn his head to it.
func stir(who: Variant, chance := 0.7, seconds := 2.0) -> void:
	if _rng.randf() > chance or not _next.is_empty():
		return
	_next = [_rng.randf_range(0.08, 0.5), who, seconds * _rng.randf_range(0.7, 1.4)]


## He ducks: his eyes on the ground before him for a moment.
func duck(seconds := 0.8) -> void:
	kind = GUN
	_who = {}
	_way = _chest()
	_quick = 11.0
	hold = seconds
	_next = []


func _turn_to(what: Array) -> void:
	kind = STIR
	hold = what[2]
	_quick = 9.5
	_check = 0.0
	if what[1] is Dictionary:
		_who = what[1]
		return
	_who = {}
	var eye: Vector3 = f.rig.body.eyes()
	var to: Vector3 = what[1]
	_way = atan2(to.x - eye.x, to.z - eye.z)
	_dip = clampf(atan2(to.y - eye.y, Vector2(to.x - eye.x, to.z - eye.z).length()), -0.4, 0.4)


## Is what he looks at still there to be seen, and within reach of his neck?
func _still_there() -> bool:
	match kind:
		FOE, STIR:
			return _who.is_empty() or int(_who.hp) > 0 and f.view.shows(_who)
		MATE:
			return int(_who.hp) > 0 and absf(_round(_face_of(_who))) < NECK + 0.25
		AHEAD, ASIDE:
			return absf(angle_difference(_chest(), _way)) < NECK + 0.35
	return true


func _choose() -> void:
	var foes := f._foes().filter(func(o): return f.view.shows(o))
	var mates := _mates()
	var asleep: bool = f.u.get("idle", false)
	var droid: bool = not f.clone
	var w := {FOE: 0.0, AHEAD: 24.0, ASIDE: 26.0, MATE: 0.0, GUN: 0.0}
	if not foes.is_empty():
		# (The more of them watch the enemy already, the less he has to.)
		w[FOE] = 50.0 * (1.35 - f.view.share_on_foes(f.u.side)) * (0.8 if f.stance.kind == Fighter.HIGH else 1.0)
		w[ASIDE] = 14.0
	if not mates.is_empty():
		w[MATE] = 8.0 if droid else 14.0
	if f.clone and (f.rig as TrooperRig).armed:
		w[GUN] = 5.0
	if f.watch_dir != null:
		w = {FOE: 80.0 if not foes.is_empty() else 0.0, AHEAD: 0.0, ASIDE: 30.0, MATE: 4.0 if not mates.is_empty() else 0.0, GUN: 0.0}
	if kind != FOE and w.has(kind):
		w[kind] = float(w[kind]) * 0.35         # (not the same again)
	var sum := 0.0
	for k in w:
		sum += w[k]
	var r := _rng.randf() * sum
	for k in w:
		r -= w[k]
		if r <= 0.0 and w[k] > 0.0:
			kind = k
			break
	_who = {}
	_check = 0.0
	_quick = _rng.randf_range(5.5, 7.5) if not droid else _rng.randf_range(8.0, 11.0)
	var chest := _chest()
	match kind:
		FOE:
			_who = foes[0] if foes.size() == 1 or _rng.randf() < 0.45 else foes[_rng.randi() % foes.size()]
			hold = _rng.randf_range(2.6, 6.5)
		MATE:
			_who = mates[_rng.randi() % mini(3, mates.size())]
			hold = _rng.randf_range(1.0, 2.6)
			# (Now and then the other one looks back.)
			var him := f.view.fighter(_who)
			if him != null and him.gaze != null and _rng.randf() < 0.4:
				him.gaze.stir(f.u, 1.0, 1.3)
		GUN:
			_way = chest + _rng.randf_range(-0.2, 0.2)
			hold = _rng.randf_range(0.8, 1.7)
		AHEAD:
			_way = _open(chest, 0.0, 0.42)
			_dip = _rng.randf_range(-0.1, 0.03)
			hold = _rng.randf_range(2.0, 5.0)
		ASIDE:
			_way = _open(chest, 0.45, 1.1)
			_dip = _rng.randf_range(-0.08, 0.06)
			hold = _rng.randf_range(1.4, 3.8)
	_not_again(chest)
	if asleep:
		hold *= 1.6
		_quick *= 0.7


## Behind a rock most of what he could look at comes down to the same corner of
## it. Then he turns his head to the other side for a while instead.
func _not_again(chest: float) -> void:
	if kind in [MATE, GUN] or _rng.randf() < 0.2:
		return
	var eye: Vector3 = f.rig.body.eyes()
	var way := _way
	if kind == FOE:
		var face := _face_of(_who)
		way = atan2(face.x - eye.x, face.z - eye.z)
		if not _sees(eye, face):
			way = _past(eye, way)
	var now: float = f.node.rotation.y + f.rig.body.looks_yaw()
	if absf(angle_difference(now, way)) > 0.26:
		return
	var side := -signf(angle_difference(chest, now))
	if side == 0.0:
		side = 1.0
	for i in 8:
		# (If the rock is on that side, further round on this one.)
		var other := chest + (side * _rng.randf_range(0.35, 1.1) if i < 4 else -side * _rng.randf_range(0.8, NECK))
		if _sees(eye, eye + Vector3(sin(other), 0.0, cos(other)) * 8.0):
			kind = ASIDE
			_who = {}
			_way = other
			_dip = _rng.randf_range(-0.08, 0.05)
			hold = _rng.randf_range(1.4, 3.4)
			return


## Those of his own he could look at, the nearest first.
func _mates() -> Array:
	var out := []
	if f.view.rules == null:
		return out
	for o in f.view.rules.units:
		if o.side != f.u.side or is_same(o, f.u) or int(o.hp) <= 0 or not f.view.shows(o):
			continue
		var p := _face_of(o)
		if p.distance_to(f.node.position) < MATES and absf(_round(p)) < NECK:
			out.append(o)
	out.sort_custom(func(a, b): return Vector2(a.cell).distance_squared_to(Vector2(f.u.cell)) < Vector2(b.cell).distance_squared_to(Vector2(f.u.cell)))
	return out


## A way to look that is so far off his chest (radians, to either side) and
## isn't up against something.
func _open(chest: float, least: float, most: float) -> float:
	var eye: Vector3 = f.rig.body.eyes()
	var way := chest
	for i in 6:
		way = chest + _rng.randf_range(least, most) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if _sees(eye, eye + Vector3(sin(way), 0.0, cos(way)) * 8.0):
			break
	return way


## The nearest way to `want` that isn't into something: round the edge of his
## cover, if his neck goes that far.
func _past(eye: Vector3, want: float) -> float:
	var chest := _chest()
	var off := clampf(angle_difference(chest, want), -NECK, NECK)
	var best := chest + off
	for i in 26:
		var turn := off - signf(off) * 0.1 * i
		if absf(turn) > NECK:
			break
		if _sees(eye, eye + Vector3(sin(chest + turn), 0.0, cos(chest + turn)) * 8.0):
			return chest + turn - signf(off) * 0.06
	return best


func _sees(eye: Vector3, to: Vector3) -> bool:
	if f.view.solid == null:
		return true
	var way := to - eye
	return way.length() < 0.6 or f.view.solid.between(eye, eye + way.limit_length(CLEAR)).is_empty()


func _chest() -> float:
	return f.node.rotation.y + f.rig.body.chest_yaw()


## How far round from his chest that is.
func _round(p: Vector3) -> float:
	var way := p - f.node.position
	return angle_difference(_chest(), atan2(way.x, way.z))


func _face_of(o: Dictionary) -> Vector3:
	var him := f.view.fighter(o)
	return f.view.hit_place(o) + Vector3(0, 0.34 if him != null and him.tall() > 0.9 else 0.22, 0)
