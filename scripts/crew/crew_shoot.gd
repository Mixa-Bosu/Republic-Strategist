class_name CrewShoot
extends RefCounted
## A clone in a lane of the firing range (v0.237): he takes the carbine off the
## counter, puts it to his shoulder and does a round of twenty of his own, then
## lays it back where it was. CrewJob has him there ("shoot") and calls `tick`
## while he stands there and `pose` once the rest of him is posed; RangeLane
## sends his droids, RangeMen knows how well he shoots and where his carbine
## lies. Behind a shut door he only stands there: his round starts when
## somebody comes in.
## In his own frame: x to his left, y up, z ahead.

const TAKES := 1.9             # seconds to pick it up, and to lay it down
const REST := [0.62, 1.60]     # in those: from when on it leaves the counter, and it's before his chest
## Where its grip is from his right shoulder, and the way its barrel points:
## to his shoulder, and let down while nothing's there to shoot at.
const AIMS := Vector3(-0.058, -0.005, 0.262)
const LOW := [Vector3(0.055, -0.150, 0.270), Vector3(0.32, -0.60, 0.73)]
const FORE := Vector3(0.0, 0.016, -0.262)      # his other hand, from its grip
const LEAN := 9.0              # degrees he leans in to it
const OVER := 17.0             # and over the counter, for where it lies
const CHEEK := 7.0             # and tips his head over to it
const HIGH := {"b1": 1.30, "b2": 1.42}         # metres off the deck he aims at a droid

var job: CrewJob
var m: CrewWalk.Man
var men: RangeMen
var hall: RangeHall
var lane: RangeLane
var i := 0
var gun := {}                  # {node, home}: his carbine on the counter
var on := false                # his round is on
var done := false              # and he's had it
var up := 0.0                  # 0: let down, 1: at his shoulder
var _up_v := 0.0
var _wants := 0.0
var _at := Vector3.ZERO        # what he points it at (the hall's space), and how fast that moves
var _at_v := Vector3.ZERO
var _after: RangeLane.Cart     # the one he's after
var _since := 0.0              # seconds he's been after it
var _astray := Vector3.INF     # where this shot goes instead, if it does
var _next := 0.0               # seconds till he can fire again
var _idle := 0.0
var _kick := RangeHands.Spring.new(24.0, 0.62)     # x: metres back, y: degrees up
var _ends := -1.0              # the last one's gone: seconds till he's done
var _skill: Array
var _suit: MeshInstance3D
var _bent := 0.0
var _rng := RandomNumberGenerator.new()


func _init(j: CrewJob) -> void:
	job = j
	m = j.m
	i = int(m.place.get("lane", 0))
	men = j.walk.room._range.men
	hall = men.you.hall
	lane = hall.lanes[i]
	gun = men.guns[i]
	_skill = RangeMen.SHOTS.get(m.id, RangeMen.ANYBODY)
	_rng.randomize()
	_at = _ahead()
	lane.over.connect(_over)


## Straight down his lane.
func _ahead() -> Vector3:
	return Vector3(RangeRoom.LANES[i], 1.25, RangeRoom.LINE + 13.0)


# ---------------------------------------------------------------- his round

## A frame of it. True when he's had his round.
func tick(delta: float) -> bool:
	if hall.still:
		return false                       # (you're in a menu: his droids stand still as well)
	if not men.you.open_to():
		on = false
		_wants = 0.0
		_moves(delta)
		return done
	if on and lane.name_ != RangeMen.called(m.id):
		on = false                         # (you've been away: his lane was cleared)
	if not on and not done:
		_begins()
	_sees(delta)
	_moves(delta)
	if _ends >= 0.0:
		_ends -= delta
		if _ends < 0.0:
			done = true
			on = false
	return done


func _begins() -> void:
	on = true
	_ends = -1.0
	lane.reset()
	lane.begin(RangeMen.called(m.id))
	lane.shooter = hall.to_local(m.rig.global_position) + Vector3(0, 1.3, 0)
	hall.shown.erase(i)


func _over() -> void:
	if on:
		_ends = 1.1
		men.scored(m.id, lane.hits)
		hall.shown[i] = {"hits": lane.hits, "gone": RangeLane.ROUND, "of": RangeLane.ROUND}


## Which of his droids he's after, and is it time to fire?
func _sees(delta: float) -> void:
	_next -= delta
	var best: RangeLane.Cart = null
	for c in lane.carts:
		if c.live() and c.phase != RangeLane.BACK and c.z < RangeRoom.GATE_Z - 0.7 and (best == null or c == _after or (best != _after and c.z < best.z)):
			best = c
	if best != _after:
		_after = best
		_since = 0.0
		_astray = Vector3.INF
		_next = maxf(_next, float(_skill[1]) * _rng.randf_range(0.8, 1.35))
	if _after == null:
		_idle += delta
		if _idle > 1.1:
			_wants = 0.25
		return
	_idle = 0.0
	_wants = 1.0
	_since += delta
	if _next > 0.0 or up < 0.92:
		return
	var way := _barrel()
	var on_it := _spot(_after) - _at
	if on_it.length() > 0.10 + 0.012 * (_after.z - RangeRoom.LINE):
		return
	_fires(way)


## Where he aims on it.
func _spot(c: RangeLane.Cart) -> Vector3:
	var high: float = HIGH.get(c.kind, 1.3) + (0.12 if c.sheet.visible else 0.0)
	return Vector3(lane.position.x + c.node.position.x + c.tips.position.x, high, c.z)


func _fires(_way: Vector3) -> void:
	var from := hall.to_local(muzzle())
	var to := _spot(_after)
	if _rng.randf() > float(_skill[0]):
		# Wide of it: over a shoulder, or into the deck before it.
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		to += Vector3(side * _rng.randf_range(0.34, 0.62), _rng.randf_range(-0.35, 0.45), 0.0)
	else:
		to += Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.12, 0.08), 0.0)
	hall.fire(from, to, i, m.id, RangeMen.POWER)
	Sfx.play_from("blaster_clone", hall, from, -3.0, 0.05)
	_kick.v += Vector3(0.62, 38.0 + _rng.randf_range(-8.0, 8.0), 0.0)
	_next = float(_skill[2]) * _rng.randf_range(0.8, 1.5)


# ---------------------------------------------------------------- the carbine

## What he does with it, whether or not anybody sees him.
func _moves(delta: float) -> void:
	var left := delta
	var want := _spot(_after) if _after != null and _after.live() else _ahead()
	var quick := lerpf(7.0, 13.0, clampf(float(_skill[0]) * 1.2, 0.0, 1.0))
	while left > 0.00001:
		var dt := minf(left, 1.0 / 90.0)
		left -= dt
		_at_v += ((want - _at) * quick * quick - _at_v * 2.0 * quick) * dt
		_at += _at_v * dt
		_up_v += ((_wants - up) * 64.0 - _up_v * 16.0) * dt
		up += _up_v * dt
	_kick.go(Vector3.ZERO, delta)


## While he picks it up, or lays it down.
func rests(delta: float) -> void:
	_wants = 0.0
	_after = null
	_moves(delta)


func lean(what: String, t: float) -> float:
	match what:
		"take":
			return OVER if t < REST[0] + 0.05 else 0.0
		"put":
			return OVER if t > 0.20 and t < REST[1] - REST[0] + 0.20 else 0.0
	return LEAN * clampf(up, 0.0, 1.0)


## Which way it points (the world).
func _barrel() -> Vector3:
	return -_held().basis.z.normalized()


func muzzle() -> Vector3:
	return _held() * (RangeHands.GUNS.dc15s.muzzle as Vector3)


## The carbine in his hands: a place in the world for its own origin.
func _held() -> Transform3D:
	var rig := m.rig
	var b := rig.global_basis.orthonormalized()
	var sh := rig.bone_pos("r_upper")
	var k := clampf(up, 0.0, 1.0)
	var grip := sh + b * (LOW[0] as Vector3).lerp(AIMS, k)
	var way := (hall.to_global(_at) - (sh + b * AIMS)).normalized()
	var q := Basis.looking_at(b * (LOW[1] as Vector3).normalized(), Vector3.UP).get_rotation_quaternion().slerp(Basis.looking_at(way, Vector3.UP).get_rotation_quaternion(), k)
	var g := Basis(q) * Basis(Vector3.RIGHT, deg_to_rad(_kick.x.y))
	grip += g.z * _kick.x.x
	return Transform3D(g, grip - g * RangeHands.grip_of("dc15s"))


# ---------------------------------------------------------------- his hands on it

## Called by his body when everything else about him is posed. `what`: "take",
## "work" or "put", and `t` how far he is in to that.
func pose(what: String, t: float, hands: CrewHands) -> void:
	var rig := m.rig
	var n: Node3D = gun.node
	var held := _held()
	var home: Transform3D = gun.home
	var k := 1.0
	if what == "take":
		k = TrooperRig.ease(t, REST[0], REST[1])
	elif what == "put":
		k = 1.0 - TrooperRig.ease(t, 0.05, REST[1] - REST[0] + 0.05)
	var x := held
	if k < 1.0:
		x = Transform3D(Basis(home.basis.get_rotation_quaternion().slerp(held.basis.get_rotation_quaternion(), k)), home.origin.lerp(held.origin, k))
		x.origin.y += 0.06 * sin(PI * k)
	n.global_transform = x
	var inv := rig.global_transform.affine_inverse()
	var b := (inv.basis * x.basis).orthonormalized()
	var grip := x * RangeHands.grip_of("dc15s")
	if what == "put" and k <= 0.0:
		hands.free_up(["r"])
	else:
		hands.on("r", "grip", [inv * (grip + x.basis * Vector3(0, 0, 0.012)), b * TrooperRig.GRIP_FINGERS, b * Vector3(-1, 0, 0), 0.95], REST[0])
	if k > 0.35:
		hands.on("l", "fore", [inv * (grip + x.basis * FORE), b * Vector3(0.80, 0.05, -0.60).normalized(), b * Vector3(0.25, 0.97, 0).normalized(), 0.8], 0.5)
	else:
		hands.free_up(["l"])
	rig.nudge("head", 5.0 * clampf(up, 0.0, 1.0), 0.0, CHEEK * clampf(up, 0.0, 1.0))
	_bent = k


## What his elbows do meanwhile (CrewHands: as his left one's would point).
const ELBOWS := {"grip": Vector3(0.55, -0.82, -0.10), "fore": Vector3(0.62, -0.78, -0.10)}


## His right arm's bent so sharply that you'd look into the end of the plate on
## it: the black suit he wears under it fills that.
func sleeve() -> void:
	if _suit == null or not is_instance_valid(_suit):
		_suit = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.5
		ball.height = 1.0
		ball.radial_segments = 20
		ball.rings = 10
		_suit.mesh = ball
		_suit.material_override = ShipKit.metal(Color(0.022, 0.023, 0.026), 0.0, 0.75)
		_suit.top_level = true
		m.rig.add_child(_suit)
	_suit.layers = m.lit if m.lit != 0 else 1 << (RangeRoom.LAYER - 1)
	_suit.visible = _bent > 0.5
	var el := m.rig.bone_pos("r_fore")
	var down := (el - m.rig.bone_pos("r_hand")).normalized()
	var side := down.cross((el - m.rig.bone_pos("r_upper")).normalized()).normalized()
	if side.length() > 0.5:
		_suit.global_transform = Transform3D(Basis(side * 0.080, down * 0.115, side.cross(down) * 0.080), el + down * 0.006)


## What he looks at.
func gaze(what: String) -> Vector3:
	if what != "work":
		return (gun.node as Node3D).global_position
	return hall.to_global(_at)


## His lane is anybody's again, his carbine on the counter.
func clear() -> void:
	if lane.over.is_connected(_over):
		lane.over.disconnect(_over)
	if lane.name_ == RangeMen.called(m.id):
		lane.stop()
		lane.name_ = ""
		hall.shown.erase(i)
	(gun.node as Node3D).global_transform = gun.home
	if _suit != null and is_instance_valid(_suit):
		_suit.queue_free()
	_suit = null
