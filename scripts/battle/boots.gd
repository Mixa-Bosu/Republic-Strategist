class_name Boots
extends RefCounted
## His boots stay where he puts them. A clip only knows the ground it was
## recorded on: when he sets off, stops, turns on the spot or steps out of his
## cover, its feet would slide over ours. Here
##  - a boot that is on the ground keeps its place in the world, whatever the
##    clip and his body do over it, and when it lifts it goes back to the clip
##    on its way through the air
##  - a few steps to a place (out of cover, back into it, the last ones of a
##    run, a turn on the spot) are steps of his own: up, over, down, one foot
##    after the other, each to where that boot will stand when he's there
##
## His BodyLayer runs it, right after his clip and before his back, so all
## the rest of him is built on it. Clones, and droids that go on two legs, on a
## battlefield.

const DOWN := 0.026              # metres off its lowest a heel or a toe still counts as on the ground
const UP := 0.045                # ... and once it's down, how high it has to go to count as lifted
const FAR := 0.42                # as far as a boot may be left behind by a clip that runs
const HURRY := 0.2               # ... and as far as it waits there for the clip to lift it
const STRETCH := 0.035           # ... and as far as his hips come down for it as he runs on
const WRENCH := 1.05             # ... and as far round (radians)
const STEP_FAR := 0.085          # standing, he steps when a boot is further off than this
const STEP_ROUND := 0.42         # ... or this far round
const STEP_TIME := 0.28
const STEP_UP := 0.075           # how high he lifts it
const STRIDE := 0.62             # one step takes his middle no further than this,
const LEADS := 0.30              # ... and lands no further ahead of it than this, but for how fast he is going: a boot far out with his weight still behind it, and he'd fall over
const WIDE := 0.86               # ... nor further from the boot that is on the ground: from there on that one goes first
const ROUND := 1.15              # ... nor further round
const VB := "ValveBiped.Bip01_"

var rig: Node3D                 # a TrooperRig, or a DroidRig on two legs
var on := 0.0                    # how much of all this he shows (0 in a move whose clip has its own footwork)
var _leg := {}                   # "l"/"r" -> One
var _root := Vector3.INF
var _going := 0.0                # how fast he moves over the ground, and which way he is to go
var _way := Vector3.ZERO
var _left := 0.0                 # ... and how far he has to go yet
var _went := false               # his clip walked or ran a frame ago
var _comes := false              # his clip walked or ran him here, and he hasn't stood still since
var _home := {}                  # "l"/"r" -> where that boot would stand with him where he is just now
var _sunk := 0.0                 # how far his hips are let down for a boot that is far off
var _sunk_v := 0.0
var trails := FAR                ## as far as he lets one be left behind (SoiMan: less)
var clears := 0.0                ## how high a boot goes at least on its way past the other (metres), in a clip that lets it skim the ground
var brace := 0.0                 ## how far he bends his knees for what he is about to fire (metres)
var haste := 1.0                 ## how much quicker than usual his own steps are (he has far to go in no time, or somebody kicked him)
var past := INF                  ## with more than this to go (metres) his boots go past one another, as they do when he walks
var sure := false                ## his clip's own feet stay where they are on the ground: one that goes on, even slowly, has left it
var shove := Vector3.ZERO        ## how far what he fires pushes him off his middle, his boots staying where they are (metres, in the world)
var _bears := ""                 # the boot he set off from, and how long he stays on it yet (seconds)
var _bears_for := 0.0
var _over_it := {}               # clip -> {"l"/"r": how far through it he is over that boot}
static var _stands := {}         # clip -> {"l"/"r": where that foot is in it (the rig's space)}


class One:
	var thigh := -1
	var calf := -1
	var foot := -1
	var toe := -1
	var rest_foot := 0.0         # how high the ankle and the toe joint are, standing flat (his own space)
	var rest_toe := 0.0
	var side := Vector3.RIGHT    # the way across it, level when he stands (the foot bone's own space)
	var a := 0.0                 # thigh and shin (the skeleton's space)
	var b := 0.0
	var down := false
	var held := false            # it is down though his clip still has it in the air
	var off := Vector3.ZERO      # how far it is from where the clip has it (world, level), and how far round
	var turn := 0.0
	var off_v := Vector3.ZERO    # ... and how fast that changes
	var turn_v := 0.0
	var lift := 0.0
	var low := 0.0               # how high the clip has it
	var short := 0.0             # how far his hips have to come down for that leg to reach it (metres)
	var clip := Vector3.ZERO     # where the clip has the ankle, the toe, and which way it points (world)
	var clip_toe := Vector3.ZERO
	var clip_yaw := 0.0
	var at := Vector3.ZERO       # where it is, and how fast it goes
	var v := Vector3.ZERO
	var step := -1.0             # a step of his own: how far through it he is (0 to 1), or -1
	var from := Vector3.ZERO     # ... from where, how fast, to where
	var from_v := Vector3.ZERO
	var from_h := 0.0
	var from_yaw := 0.0
	var to := Vector3.ZERO
	var to_yaw := 0.0
	var arc := 0.0
	var time := STEP_TIME
	var fresh := true
	var clear := 0.0             # how far it is lifted to clear the ground


func _init(of: Node3D) -> void:
	rig = of
	for s in ["l", "r"]:
		var it := leg(rig._sk, rig._to_model, String(s).to_upper())
		if it == null:
			_leg.clear()
			return
		_leg[s] = it


## His left ("L") or right ("R") leg, or null if it hasn't all its bones.
static func leg(sk: Skeleton3D, to_rig: Transform3D, side: String) -> One:
	var it := One.new()
	var up := VB + side
	it.thigh = sk.find_bone(up + "_Thigh")
	it.calf = sk.find_bone(up + "_Calf")
	it.foot = sk.find_bone(up + "_Foot")
	it.toe = sk.find_bone(up + "_Toe0")
	if -1 in [it.thigh, it.calf, it.foot, it.toe]:
		return null
	var flat := to_rig * sk.get_bone_global_rest(it.foot)
	var toe := to_rig * sk.get_bone_global_rest(it.toe).origin
	it.rest_foot = flat.origin.y
	it.rest_toe = toe.y
	var ahead := toe - flat.origin
	ahead.y = 0.0
	it.side = flat.basis.orthonormalized().inverse() * Vector3.UP.cross(ahead.normalized())
	it.a = sk.get_bone_global_rest(it.thigh).origin.distance_to(sk.get_bone_global_rest(it.calf).origin)
	it.b = sk.get_bone_global_rest(it.calf).origin.distance_to(sk.get_bone_global_rest(it.foot).origin)
	return it


## Which way it points: across it is level however far his heel is up.
func _yaw_of(b: Basis, it: One) -> float:
	var across := b.orthonormalized() * it.side
	return atan2(-across.z, across.x)


## Where his feet are in a clip he stands still in (the rig's space). "clip@2.2":
## 2.2 seconds into it.
func _stand(what: String) -> Dictionary:
	var key := what if rig is TrooperRig else String((rig as DroidRig).kind) + ":" + what      # (each kind has a build of its own)
	if _stands.has(key):
		return _stands[key]
	var out := {}
	var clip := what.get_slice("@", 0)
	var when := float(what.get_slice("@", 1)) if "@" in what else 0.0
	if rig._player.has_animation(clip):
		var anim: Animation = rig._player.get_animation(clip)
		var sk: Skeleton3D = rig._sk
		var pose := {}
		for t in anim.get_track_count():
			var nm := String(anim.track_get_path(t).get_concatenated_subnames())
			var i := sk.find_bone(nm)
			if i == -1:
				continue
			if not pose.has(i):
				pose[i] = sk.get_bone_rest(i)
			var x: Transform3D = pose[i]
			match anim.track_get_type(t):
				Animation.TYPE_POSITION_3D:
					x.origin = anim.position_track_interpolate(t, when)
				Animation.TYPE_ROTATION_3D:
					x.basis = Basis(anim.rotation_track_interpolate(t, when))
			pose[i] = x
		for s in _leg:
			var i: int = _leg[s].foot
			var g := Transform3D.IDENTITY
			while i != -1:
				g = (pose[i] if pose.has(i) else sk.get_bone_rest(i)) * g
				i = sk.get_bone_parent(i)
			out[s] = rig._to_model * g
	_stands[key] = out
	return out


## A clip that was recorded on the spot lets the boot he stands on go by under
## him. How far he goes over it between `t0` and `t` (seconds) if it is the boot
## that stays (his own space; evened out over a tenth of a second).
func passes(clip: String, s: String, t0: float, t: float) -> Vector3:
	var out := Vector3.ZERO
	for i in range(-2, 3):
		out += _sole_in(clip, s, t0 + i * 0.025) - _sole_in(clip, s, t + i * 0.025)
	return out / 5.0


## How much further ahead that boot is there than where he stands in `then`.
func between(s: String, clip: String, t: float, then: String) -> Vector3:
	return _sole_in(clip, s, t) - _sole_in(then, s, 0.0)


const TICK := 1.0 / 60.0

func _sole_in(clip: String, s: String, t: float) -> Vector3:
	var i := floori(t / TICK)
	var out := []
	for k in [i, i + 1]:
		var foot: Transform3D = _stand("%s@%.4f" % [clip, k * TICK]).get(s, Transform3D.IDENTITY)
		out.append(foot * (rig._sk as Skeleton3D).get_bone_rest((_leg[s] as One).toe).origin)
	return (out[0] as Vector3).lerp(out[1], t / TICK - i) * Vector3(1.0, 0.0, 1.0)


## How far through a clip that walks or runs (0 to 1) he is over his left boot,
## the other one in the air, and over his right one.
func over(clip: String) -> Dictionary:
	if _over_it.has(clip):
		return _over_it[clip]
	var out := {}
	if rig._player.has_animation(clip) and not _leg.is_empty():
		var length: float = rig._player.get_animation(clip).length
		for s in _leg:
			var best := INF
			for i in 24:
				var f: Transform3D = _stand("%s@%.4f" % [clip, length * i / 24.0]).get(s, Transform3D.IDENTITY)
				var o: Transform3D = _stand("%s@%.4f" % [clip, length * i / 24.0]).get("r" if s == "l" else "l", Transform3D.IDENTITY)
				# (on the ground, near his middle, and the other one up)
				var cost := maxf(0.0, f.origin.y - (_leg[s] as One).rest_foot - 0.02) * 8.0 + Vector2(f.origin.x, f.origin.z).length() - minf(o.origin.y - (_leg[s] as One).rest_foot, 0.3)
				if cost < best:
					best = cost
					out[s] = i / 24.0
	_over_it[clip] = out
	return out


## Where in `clip` (seconds) he goes on out of another one, `u` of the way
## through that (0 to 1): on the boot he is on. Out of one he stands in he sets off
## (`way`) from the boot that is ahead, with the one that is behind.
func goes_on(from: String, u: float, clip: String, way: Vector3, stood := true) -> float:
	var next := over(clip)
	if next.size() < 2:
		return 0.0
	var length: float = rig._player.get_animation(clip).length
	if not stood:
		return fposmod(u - float(over(from).get("l", 0.0)) + float(next.l), 1.0) * length
	var l: One = _leg.l
	var r: One = _leg.r
	var on_left := (l.at - r.at).dot(way) >= 0.0
	if l.step >= 0.0 or r.step >= 0.0:
		on_left = l.step < r.step      # (one of them is on its way already)
	_bears = "l" if on_left else "r"
	_bears_for = 0.24
	return float(next.l if on_left else next.r) * length


## He wasn't looked after for a while: what comes next has nothing to do with it.
func forget() -> void:
	_root = Vector3.INF


## Once a frame. `goes`: his clip walks or runs (its own feet lift; else he
## stands, and steps by himself). `mine`: his clip has no footwork of its own
## that this would spoil. `goal`: where he'll stand when he is there (the
## rig's transform, in the world), or null: here.
func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
	if _leg.is_empty():
		return
	if dt <= 0.0:                      # (a second time in one frame)
		if on > 0.0 and _root != Vector3.INF:
			_put(sk, sk.global_transform, 0.0, _went or _comes)
		return
	var here := rig.global_transform
	var root := here.origin
	var far := _root == Vector3.INF or root.distance_to(_root) > 0.6
	if far:                            # (where his boots were last says nothing about where they go)
		for s in _leg:
			(_leg[s] as One).fresh = true
	_going = 0.0 if far else lerpf(_going, Vector2(root.x - _root.x, root.z - _root.z).length() / dt, 1.0 - exp(-30.0 * dt))
	var gone_by := Vector3.ZERO if far else (root - _root) * Vector3(1.0, 0.0, 1.0)
	_root = root
	# (a step he is in the middle of comes down first, where his clip wants that boot)
	on = move_toward(on, 1.0 if mine or not far and maxf(_leg.l.step, _leg.r.step) >= 0.0 else 0.0, dt * 7.0)
	if mine and not goes and not far and on < 0.5 and _lies_as(_leg.l) and _lies_as(_leg.r):
		on = 1.0                       # (both boots are where that move left them: they stay there at once, and go on from it)
	var world := sk.global_transform
	var k := here.basis.get_scale().y
	if _went and not goes:             # (he stops: a boot on its way after his clip sets out afresh, for where he'll stand)
		for s in _leg:
			(_leg[s] as One).step = -1.0
	_went = goes
	_comes = goes or (_comes and (_going > 0.25 or _leg.l.step >= 0.0 or _leg.r.step >= 0.0))
	_bears_for = maxf(0.0, _bears_for - dt) if goes else 0.0
	var ends := {}
	if not goes and mine:
		var next := here if goal == null else _toward(here, goal)
		var feet := _stand(clip)
		_way = Vector3.ZERO if goal == null else ((goal as Transform3D).origin - root) * Vector3(1.0, 0.0, 1.0)
		_left = _way.length()
		_way = _way.normalized() if _way.length() > 0.05 else Vector3.ZERO
		for s in feet:
			ends[s] = next * (feet[s] as Transform3D)
			_home[s] = here * (feet[s] as Transform3D).origin
		if goal != null and not _comes and ends.size() == 2:
			_no_splits(ends, k)
	for s in _leg:
		var it: One = _leg[s]
		var fx := world * sk.get_bone_global_pose(it.foot)
		var tx := world * sk.get_bone_global_pose(it.toe).origin
		var yaw := _yaw_of(fx.basis, it)
		var hf := fx.origin.y - root.y - it.rest_foot * k
		var ht := tx.y - root.y - it.rest_toe * k
		if far or it.fresh:
			it.fresh = false
			it.off = Vector3.ZERO
			it.turn = 0.0
			it.step = -1.0
			it.lift = 0.0
			it.down = false
			it.held = false
			it.clip = fx.origin
			it.clip_toe = tx
			it.clip_yaw = yaw
			it.at = fx.origin
			it.v = Vector3.ZERO
		it.low = minf(hf, ht)
		if goes or not mine:
			it.held = false
		elif it.down:
			it.held = it.low >= DOWN * k       # (standing, it is he who lifts it)
		# (as fast as he is or faster: it swings past the other, however low)
		var swings: bool = goes and _going > (0.2 if sure else 1.0) and not (s == _bears and _bears_for > 0.0) and minf((fx.origin - it.clip).dot(gone_by), (tx - it.clip_toe).dot(gone_by)) > gone_by.length_squared() * (0.2 if sure else 0.75)
		it.down = mine and it.step < 0.0 and not swings and (it.held or it.low < (UP if it.down else DOWN) * k)
		var off0 := it.off
		var turn0 := it.turn
		if it.step >= 0.0:
			_stepping(it, dt, fx.origin, yaw, root.y, k, ends.get(s))
		elif it.down:
			# What is on the ground doesn't move: the heel, the toe, or
			# whichever of the two goes the less.
			var by_foot := fx.origin - it.clip
			var by_toe := tx - it.clip_toe
			by_foot.y = 0.0
			by_toe.y = 0.0
			var gone := by_foot
			if ht < UP * k and (hf >= UP * k or by_toe.length() < by_foot.length()):
				gone = by_toe
			it.off = (it.off - gone).limit_length((trails if goes else 0.95) * k)
			it.turn = clampf(it.turn - angle_difference(it.clip_yaw, yaw), -WRENCH, WRENCH)
			it.lift = lerpf(it.lift, -it.low if it.held else maxf(0.0, -it.low), 1.0 - exp(-24.0 * dt))
			if goes and (it.short > STRETCH or (it.off.length() > HURRY * trails / FAR * k or absf(it.turn) > 0.7) and _other(s).step < 0.0):
				# (left behind: his clip would let it drag)
				_lift_off(it, {}, s, k)
		else:
			# In the air: back to the clip, well before it comes down.
			var w := 22.0 if goes else 14.0
			var e := exp(-w * dt)
			var ov := it.off_v + it.off * w
			it.off = (it.off + ov * dt) * e
			var tv := it.turn_v + it.turn * w
			it.turn = (it.turn + tv * dt) * e
			if goes and goal != null:      # (round with his back to a wall it has a long way to go: up off the floor with it)
				it.lift = lerpf(it.lift, maxf(0.0, -it.low) + minf(STEP_UP, it.off.length() * 0.3), 1.0 - exp(-24.0 * dt))
			else:
				it.lift *= e
		it.off_v = (it.off - off0) / dt
		it.turn_v = (it.turn - turn0) / dt
		it.clip = fx.origin
		it.clip_toe = tx
		it.clip_yaw = yaw
		var at := fx.origin + it.off + Vector3.UP * it.lift
		it.v = it.v.lerp((at - it.at) / dt, 1.0 - exp(-60.0 * dt))
		it.at = at
	if not goes and mine:
		_shuffle(ends, k, goal != null)
	haste = move_toward(haste, 1.0, dt * 2.0)
	_put(sk, world, dt, goes or _comes)


## Is that boot where his clip has it, and on the ground?
func _lies_as(it: One) -> bool:
	return not it.fresh and it.step < 0.0 and it.low < DOWN and it.off.length() < 0.004 and absf(it.turn) < 0.01 and absf(it.lift) < 0.004


## Where his next step is for: his goal, or as far towards it as one goes.
func _toward(here: Transform3D, goal: Transform3D) -> Transform3D:
	var way := goal.origin - here.origin
	var round := angle_difference(here.basis.get_euler().y, goal.basis.get_euler().y)
	var level := Vector2(way.x, way.z).length()
	var stride := minf(STRIDE, (LEADS + _going * 0.12) * here.basis.get_scale().y)
	if level <= stride and absf(round) <= ROUND:
		return goal
	var x := minf(1.0, stride / maxf(level, 0.001))
	return Transform3D(Basis(Vector3.UP, clampf(round, -ROUND, ROUND)) * here.basis, here.origin + way * x)


## However far he has to go, a boot comes down no further from the one he
## stands on than his legs like: the rest is for the step after it.
func _no_splits(ends: Dictionary, k: float) -> void:
	var own := ((ends.l as Transform3D).origin - (ends.r as Transform3D).origin) * Vector3(1.0, 0.0, 1.0)
	var most := maxf(WIDE * k, own.length() * 1.02)
	var pulled := {}
	for s in ends:
		var it: One = _leg[s]
		var o := _other(s)
		if o.fresh:
			continue
		# (both in the air: from where the other was, or where it is going)
		var stands := o.at if o.step < 0.0 else (o.from if it.step > o.step else o.to)
		var x: Transform3D = ends[s]
		var way := (x.origin - stands) * Vector3(1.0, 0.0, 1.0)
		if way.length() > most:
			x.origin -= way.normalized() * (way.length() - most)
			pulled[s] = x
	ends.merge(pulled, true)


func _other(s: String) -> One:
	return _leg["r" if s == "l" else "l"]


## How far a boot is out ahead of him, or will be, the way he is going (metres).
func _out(s: String) -> float:
	var it: One = _leg[s]
	return ((it.to if it.step >= 0.0 else it.at) - (_home[s] as Vector3)).dot(_way)


## Is there a boot that ought to be somewhere else?
func _shuffle(ends: Dictionary, k: float, hurry: bool) -> void:
	if ends.is_empty():
		return
	for s in _leg:
		var it: One = _leg[s]
		if it.step < 0.0 and not it.down:
			_lift_off(it, ends, s, k)       # (it is in the air: down with it, there)
	var which := ""
	var most := 1.0
	var slack := 1.0 if hurry else 1.0 + _going * 2.5      # (while he is moved about, no hurry)
	for s in _leg:
		var it: One = _leg[s]
		if it.step >= 0.0:
			continue
		var end: Transform3D = ends[s]
		var off := it.at - end.origin
		off.y = 0.0
		# (one after the other; sooner if it is far behind, but not both in
		# the air, unless a clip brought him: that is a jump)
		var first := 0.6 - clampf((off.length() / k - 0.45) * 1.2, 0.0, 0.4)
		if hurry and not _comes:
			first = 0.8 / haste
		if _other(s).step >= 0.0 and _other(s).step < first:
			continue
		# (and not before his weight is over the one that is out ahead of him)
		var s2 := "r" if s == "l" else "l"
		if hurry and _out(s2) > (LEADS + _going * 0.12) * k and _out(s2) > _out(s):
			continue
		var turn := angle_difference(_yaw_of(end.basis, it), it.clip_yaw + it.turn)
		var bad := maxf(off.length() / (STEP_FAR * k), absf(turn) / STEP_ROUND) / slack
		# Of two that have as far to go, the one on the side he goes to. Where it
		# takes him more than a step, the one behind, and it goes past the other.
		var side := clampf((it.at - _other(s).at).dot(-off.normalized()) * 1.5, -0.4, 0.4)
		bad *= 1.0 + (-side if hurry and _left > past * k else side) + (0.1 if (turn < 0.0) == (s == "l") else -0.1)
		if bad > most:
			most = bad
			which = s
	if which != "":
		_lift_off(_leg[which], ends, which, k)


## A step of his own begins.
func _lift_off(it: One, ends: Dictionary, which: String, k: float) -> void:
	it.step = 0.0
	it.from = it.at
	it.from_yaw = it.clip_yaw + it.turn
	it.from_h = maxf(0.0, it.low + it.lift)
	it.from_v = it.v                   # (its heel may be on the way up already)
	var end: Vector3 = (ends[which] as Transform3D).origin if ends.has(which) else it.clip
	it.to = end
	it.to_yaw = _yaw_of((ends[which] as Transform3D).basis, it) if ends.has(which) else it.clip_yaw
	var way := Vector2(end.x - it.at.x, end.z - it.at.z).length() / k
	var round := absf(angle_difference(it.from_yaw, it.to_yaw))
	if it.down:
		it.time = STEP_TIME * (1.0 + 0.4 * clampf(maxf(way / 0.45, round / 2.0), 0.0, 1.0)) * (1.0 if ends.has(which) else 0.8)
		it.arc = STEP_UP * k * clampf(0.3 + way / 0.3 + round * 0.5, 0.0, 1.25)
	else:
		it.time = clampf(0.17 + way * 0.24, 0.17, 0.34)
		it.arc = STEP_UP * k * clampf(way / 0.4, 0.0, 1.0) * clampf(1.0 - it.from_h / (0.12 * k), 0.0, 1.0)      # (not along the ground)
	it.time /= haste
	it.down = false


func _stepping(it: One, dt: float, clip: Vector3, yaw: float, ground: float, k: float, end) -> void:
	it.step = minf(1.0, it.step + dt / it.time)
	var x := it.step
	var goes_to: Vector3 = (end as Transform3D).origin if end != null else clip
	var points := _yaw_of((end as Transform3D).basis, it) if end != null else yaw
	# (what he steps to may move while he does; less and less so as it comes down)
	var f := 1.0 - exp(-22.0 * dt) if end != null else 1.0
	it.to += ((goes_to - it.to) * f).limit_length((1.15 - x) * 6.0 * k * dt if end != null else INF)
	it.to_yaw = lerp_angle(it.to_yaw, points, f)
	if clears > 0.0 and end != null:
		# (it has turned out a longer one than it set off for: higher, not along the ground)
		var way := Vector2(it.to.x - it.from.x, it.to.z - it.from.z).length() / k
		it.arc = move_toward(it.arc, maxf(it.arc, STEP_UP * k * clampf(way / 0.4, 0.0, 1.0) * clampf(1.0 - it.from_h / (0.12 * k), 0.0, 1.0)), 0.7 * dt)
	var x2 := x * x
	var x3 := x2 * x
	var p := it.from + (it.to - it.from) * (3.0 * x2 - 2.0 * x3)
	p += it.from_v * it.time * (x3 - 2.0 * x2 + x)
	it.off = Vector3(p.x - clip.x, 0.0, p.z - clip.z)
	# (never round the other way from one frame to the next: a boot that points
	# half a turn away from where his clip has it was on his left side, then on his right)
	var turn := angle_difference(yaw, it.from_yaw + angle_difference(it.from_yaw, it.to_yaw) * TrooperRig.ease(x, 0.05, 0.95))
	it.turn = move_toward(it.turn, clampf(it.turn + angle_difference(it.turn, turn), -1.6, 1.6), 20.0 * dt)
	var high := it.from_h * (1.0 - 3.0 * x2 + 2.0 * x3) + it.from_v.y * it.time * (x3 - 2.0 * x2 + x)
	# (up quickly, down softly)
	high = maxf(0.0, high) + it.arc * sin(PI * pow(x, 0.85)) * (1.0 - 0.15 * x)
	it.lift = high - it.low if end != null else maxf(0.0, high - it.low)
	if x >= 1.0:
		it.step = -1.0
		it.down = true
		it.held = end != null and it.low > DOWN * k


## The boots where they belong, the knees and hips after them. `goes`: he walks
## or runs, or is just coming to a stop, so one that is off the ground has let
## go of it: his hips don't come down for that. (Setting off round a corner he
## ducked for a leg that was only trailing behind him.)
func _put(sk: Skeleton3D, world: Transform3D, dt: float, goes: bool) -> void:
	var w := TrooperRig.ease(on)
	var inv := world.affine_inverse()
	var axis := (inv.basis * Vector3.UP).normalized()
	var size := inv.basis.get_scale().x
	var want := {}
	var short := 0.0
	for s in _leg:
		var it: One = _leg[s]
		if clears > 0.0 and dt > 0.0:
			var by := smoothstep(0.8, 3.0, Vector2(it.v.x, it.v.z).length()) if goes and not it.down and it.step < 0.0 else 0.0
			it.clear = move_toward(it.clear, clampf(clears - it.low, 0.0, clears * 2.0) * by, 1.2 * dt)
		var shift := (it.off + Vector3.UP * maxf(it.lift, it.clear)) * w
		var turn := it.turn * w
		var fx := sk.get_bone_global_pose(it.foot)
		var at := inv * (world * fx.origin + shift)
		# (it turns about where it stands: the ball of it)
		want[s] = [at, Quaternion(axis, turn) * fx.basis.get_rotation_quaternion(), shift.length() > 0.0008 or absf(turn) > 0.002]
		var hip := sk.get_bone_global_pose(it.thigh).origin
		var reach := (it.a + it.b) * 0.992
		var level := (at - hip) - axis * (at - hip).dot(axis)
		var drop := (hip - at).dot(axis)
		var much := 1.0 if it.down or not goes else smoothstep(0.45, 1.0, it.step)      # (more and more of it as it comes down)
		it.short = 0.0
		if want[s][2] and much > 0.0:
			it.short = (drop - sqrt(maxf(0.0, reach * reach - level.length_squared()))) / size * much
			short = maxf(short, it.short * size)
	short = maxf(short, brace * w * size)
	# (a spring that never swings past: neither his way down nor up again sets off with a jerk)
	var to := clampf(short, 0.0, 0.2 * size)
	var n := maxi(1, ceili(dt / 0.009))
	for i in n:
		var o := 34.0 if to > _sunk else 17.0
		_sunk_v += ((to - _sunk) * o * o - _sunk_v * 2.0 * o) * dt / n
		_sunk = maxf(0.0, _sunk + _sunk_v * dt / n)
	var push := inv.basis * shove * w
	var moved := _sunk > 0.001 * size or push.length() > 0.001 * size
	if moved:
		# (lower at the hips, and both legs stay where they stand)
		var hips := sk.get_bone_parent(int((_leg.l as One).thigh))
		var pa := sk.get_bone_parent(hips)
		var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
		sk.set_bone_pose_position(hips, px.affine_inverse() * (sk.get_bone_global_pose(hips).origin - axis * _sunk + push))
	for s in want:
		if want[s][2] or moved:
			_bend(sk, _leg[s], want[s][0], want[s][1], world)


## One leg to its place. (VetDashMan.Footing bends it its own way.)
func _bend(sk: Skeleton3D, it: One, to: Vector3, lies: Quaternion, world: Transform3D) -> void:
	set_foot(sk, it, to, lies, world, rig.global_transform)


## One leg to its place: the knee stays on the side it is on.
static func set_foot(sk: Skeleton3D, it: One, to: Vector3, lies: Quaternion, world: Transform3D, here: Transform3D) -> void:
	var hip := sk.get_bone_global_pose(it.thigh).origin
	var knee := sk.get_bone_global_pose(it.calf).origin
	var ankle := sk.get_bone_global_pose(it.foot).origin
	var a := hip.distance_to(knee)
	var b := knee.distance_to(ankle)
	var d := to - hip
	if a < 0.000001 or b < 0.000001 or d.length() < 0.000001:
		return
	var dist := clampf(d.length(), absf(a - b) * 1.02, (a + b) * 0.9985)
	var dir := d.normalized()
	var line := (ankle - hip).normalized()
	var bent := (knee - hip) - line * (knee - hip).dot(line)
	# (a straight leg bends the way his boot points)
	var ahead := world.basis.inverse() * (here.basis * Vector3.BACK)
	var hint := bent * 8.0 + ahead.normalized() * a * 0.25
	var pole := (hint - dir * hint.dot(dir)).normalized()
	var ca := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var to_knee := hip + dir * (a * ca) + pole * (a * sqrt(1.0 - ca * ca))
	BodyLayer._turn(sk, it.thigh, BodyLayer._arc(knee - hip, to_knee - hip))
	var k2 := sk.get_bone_global_pose(it.calf).origin
	var a2 := sk.get_bone_global_pose(it.foot).origin
	BodyLayer._turn(sk, it.calf, BodyLayer._arc(a2 - k2, hip + dir * dist - k2))
	BodyLayer._set_global(sk, it.foot, lies)
