class_name RunSearch
extends RunOpenSquad
## Droids sent to where you were seen last: they come running in two files with
## their commander ahead, spread out round the place, look into the holes there,
## and go again when there's nobody.
##
##   var s := RunSearch.new(part, "search", [])
##   part.squads["search"] = s
##   s.sent(8, from, to)        s.spot = ..    it has been moved on to there

signal there
signal off_again

enum { COME, SPREAD, LEAVE }

const RUNS := 3.1
const WALKS := 1.15
const FILES := 0.75              ## metres from the middle of the column to either file
const BEHIND := 1.7
const ROUNDS := 3                ## so often each of them looks somewhere else

var stage := COME
var spot := Vector2.ZERO
var home := Vector2.ZERO         ## where they came from
var chief: RunDroid
var _next := {}                  # who, and when he looks somewhere else
var _done := {}
var _round := 0.0


func sent(n: int, from: Vector2, to: Vector2) -> void:
	spot = to
	home = from
	var d := (to - from).normalized()
	var side := Vector2(-d.y, d.x)
	for i in n + 1:
		var back := 0.0 if i == 0 else BEHIND * (1.0 + (i - 1) / 2)
		var off := 0.0 if i == 0 else (FILES if i % 2 else -FILES)
		var p := from - d * back + side * off
		var r: RunDroid = up.put(self, "oom" if i == 0 else "b1", Vector3(p.x, 0, p.y), rad_to_deg(atan2(d.x, d.y)))
		if i == 0:
			chief = r
		r.pace = RUNS
		r.beat = _along(p, to - d * (2.0 + back * 0.6) + side * off * 2.2)


## It has gone on from there: so do they.
func moves_to(to: Vector2) -> void:
	if to.distance_to(spot) < 3.0:
		return
	spot = to
	if stage != COME:
		stage = COME
		_done.clear()
	for i in droids.size():
		var r := droids[i]
		if r.alive() and r.mode == RunDroid.POST:
			var p := Vector2(r.pos.x, r.pos.z)
			var d := (to - p).normalized()
			r.pace = RUNS
			r._leg = 0
			r.beat = _along(p, to - d * (2.0 + 0.8 * i) + Vector2(-d.y, d.x) * (0.0 if i == 0 else FILES * 2.0 * (1 if i % 2 else -1)))


func _along(a: Vector2, b: Vector2) -> Array:
	var way := ways().path(a, b)
	if way.is_empty():
		return [b]
	return Array(way).slice(1) if way.size() > 1 else [b]


func tick(dt: float) -> void:
	super(dt)
	if not asleep or left() == 0:
		return
	_round += dt
	match stage:
		COME:
			var lead := _lead()
			if lead == null or lead.beat.is_empty() or Vector2(lead.pos.x, lead.pos.z).distance_to(spot) < 4.0:
				stage = SPREAD
				_round = 0.0
				for i in droids.size():
					_next[i] = 0.3 + 0.28 * i
				there.emit()
		SPREAD:
			var busy_ := false
			for i in droids.size():
				var r := droids[i]
				if not r.alive():
					continue
				if int(_done.get(i, 0)) > ROUNDS:
					continue
				busy_ = true
				if not r.beat.is_empty():
					continue
				_next[i] = float(_next[i]) - dt
				if float(_next[i]) <= 0.0:
					_next[i] = _rng.randf_range(1.8, 3.6)
					_done[i] = int(_done.get(i, 0)) + 1
					if int(_done[i]) <= ROUNDS:
						r.pace = WALKS
						r.beat = _along(Vector2(r.pos.x, r.pos.z), _look_at(i, r))
			if not busy_:
				stage = LEAVE
				off_again.emit()
				var d := (spot - home).normalized()
				for i in droids.size():
					var r := droids[i]
					if r.alive():
						r.pace = 1.6
						r.beat = _along(Vector2(r.pos.x, r.pos.z), home + Vector2(-d.y, d.x) * (FILES if i % 2 else -FILES) - d * BEHIND * (i / 2))


func _lead() -> RunDroid:
	if chief != null and chief.alive():
		return chief
	for r in droids:
		if r.alive():
			return r
	return null


## Somewhere round the place, a hole for choice.
func _look_at(i: int, r: RunDroid) -> Vector2:
	if r == chief:
		return spot + Vector2.from_angle(_rng.randf() * TAU) * 1.5
	var a := i * TAU / maxf(droids.size(), 1.0) + _rng.randf_range(-0.5, 0.5)
	var best := spot + Vector2.from_angle(a) * _rng.randf_range(3.0, 9.0)
	for h: Dictionary in land.dug.holes:
		var c: Vector2 = h.at
		if float(h.r) > 1.5 and c.distance_to(best) < 3.2:
			# (from its edge, not from the bottom of it)
			best = c + (best - c).normalized() * float(h.r) * 0.9
			break
	return best


## Have those who are left gone off into the fog?
func away() -> bool:
	return stage == LEAVE and asleep and droids.all(func(r: RunDroid) -> bool: return not r.alive() or r.beat.is_empty() or r.far() > 42.0)
