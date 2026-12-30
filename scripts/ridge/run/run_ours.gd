class_name RunOurs
extends RefCounted
## What the clones at the barricade let go down the trench: at the droids, at
## Rook if he stands up in it, and otherwise at nothing, so that nobody comes.
##
##   var o := RunOurs.new(part)
##   o.from = [Vector3, ..]     where their rifles are
##   o.to = [a, b]              the stretch they fire along (one point of it each time)
##   o.on = true;  o.tick(dt)

const SEES := 26.0
const HITS := 0.20               ## the odds of one of theirs on a droid
const UPRIGHT := 0.85            ## ... on one that has jumped up
const AT_YOU := 0.30
const LOOKS := 0.55              ## seconds you may stand up before they've noticed

var part: RunPart
var on := false
var from: Array[Vector3] = []
var to: Array[Vector3] = []
var who: Array = []              ## (RidgeTrenchMan each, or nothing: then only the bolt is seen)
var spares := false              ## they leave the droids alone for now
var knows_you := false           ## they don't fire at you any more
var rate := 1.0
var up_until := {}               ## droid -> until when it stands there
var fired := 0
var _wait := 1.0
var _burst := 0
var _gap := 0.0
var _i := 0
var _at: Variant = null          # the droid, or you, or a place
var _up := 0.0
var _rng := RandomNumberGenerator.new()


func _init(p: RunPart) -> void:
	part = p
	_rng.seed = 6612


func tick(dt: float) -> void:
	if not on or from.is_empty():
		return
	_up = _up + dt if _sees_you() else maxf(0.0, _up - dt * 2.0)
	_wait -= dt * rate
	if _wait > 0.0:
		return
	if _burst <= 0:
		_i = _rng.randi() % from.size()
		_burst = _rng.randi_range(2, 4)
		_at = _picks()
		_gap = 0.0
	_gap -= dt
	if _gap > 0.0:
		return
	_gap = 0.17
	_burst -= 1
	_one()
	if _burst <= 0:
		_wait = _rng.randf_range(0.5, 1.5) if up_until.is_empty() else 0.12


func _sees_you() -> bool:
	if knows_you or part.busy() or part.walk.low or part.walk.tall < 1.25:
		return false
	var h := part.you.head()
	for f in from:
		if f.distance_to(h) < SEES and part.place.sees(f, h):
			return true
	return false


## A droid that has jumped up, or one that shows itself; you, if you do; or
## the trench.
func _picks() -> Variant:
	var f := from[_i]
	var may: Array = []
	for d: RunDroid in up_until.keys():
		if not d.alive() or part.clock > float(up_until[d]):
			up_until.erase(d)
		elif part.place.sees(f, _head(d)):
			may.append(d)
	if not may.is_empty():
		return may[_rng.randi() % may.size()]
	if _up > LOOKS and _rng.randf() < 0.6:
		return part.you
	if not spares:
		for d in part.droids:
			if d.alive() and d.rig.visible and f.distance_to(d.pos) < SEES and part.place.sees(f, _head(d)):
				may.append(d)
		if not may.is_empty() and _rng.randf() < 0.75:
			return may[_rng.randi() % may.size()]
	return null


static func _head(d: RunDroid) -> Vector3:
	return d.pos + Vector3.UP * (d.tall() - 0.22)


func _one() -> void:
	fired += 1
	var f := from[_i]
	var man: RidgeTrenchMan = who[_i] if _i < who.size() else null
	if man != null:
		f = man.rig.muzzle()
		man.shot()
	var end := Vector3.ZERO
	var hits := false
	var d: RunDroid = _at if _at is RunDroid else null
	if d != null and d.alive():
		hits = _rng.randf() < (UPRIGHT if up_until.has(d) else HITS)
		end = d.middle() if hits and part.place.sees(f, d.middle()) else _head(d)
	elif _at is RunYou:
		end = part.you.chest() if part.place.sees(f, part.you.chest()) else part.you.head()
		hits = _rng.randf() < AT_YOU
	elif to.size() > 1:
		end = to[0].lerp(to[1], _rng.randf()) + Vector3(0, _rng.randf_range(-0.2, 0.5), 0)
	if not hits:
		var side := (end - f).cross(Vector3.UP).normalized()
		end += side * _rng.randf_range(0.25, 0.75) * (1.0 if _rng.randf() < 0.5 else -1.0) + Vector3.UP * _rng.randf_range(-0.1, 0.4)
	var way := (end - f).normalized()
	var m: Dictionary = part.place.meets(f, way, f.distance_to(end) + (18.0 if not hits else -0.1))
	if m.what != "":
		hits = false
	var stop: Vector3 = m.at if not hits else end
	part._muzzle(f, way, RunPart.BLUE)
	part._glows(f, RunPart.BLUE, 0.6)
	Sfx.play_from("blaster_clone", part.place, f, -2.0, 0.06)
	var secs := part._bolt(f, stop, RunPart.BLUE, "air" if hits else RunPart._ends(m.what))
	part._past(f, stop)
	part._soon.append([part.clock + secs, func() -> void:
		if not hits:
			if m.what != "":
				part.mud(stop, 12, 0.6)
		elif d != null:
			if d.alive():
				part._strikes(stop, way)
				d.hit(stop, way, 2.0 if d.kind == "b2" else 1.0)
		elif not part.busy() and part.you.head().distance_to(stop) < 0.8 and not part.walk.low:
			part._hit(way, RunPart.HURT)])


## Something went off there: whoever is near it jumps up, and that's seen.
func jump_up(at: Vector3) -> void:
	for d in part.droids:
		if d.alive() and d.kind != "b2" and d.pos.distance_to(at) < 7.5:
			up_until[d] = part.clock + 2.6
			d.jumps_up()
	_wait = minf(_wait, 0.25)
	_burst = 0
