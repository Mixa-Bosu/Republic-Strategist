class_name CrewBroom
extends RefCounted
## A man sweeping, a push at a time (v0.205). He stands half side-on to the way
## he's going, his left boot ahead: that one goes forward, his weight and the
## broom go after it, and as he draws the broom back his right boot closes up.
##
## (Before this it was a clip of somebody sweeping in short strokes of his own,
## slid along the deck, with his hands put on a broom that kept another time.
## Casper: "When a trooper is sweeping in the mess they start shaking and
## clipping through themselves, looks real awkward.")
##
## Everything's in the frame of the way he's going: x to its left, y up from the
## deck, z along it. CrewJob calls `tick` and puts him where `root` says, its
## hands go on `stick`; CrewBody calls `pose` for his hips and his legs.

const AWAY := -0.6            # radians he's turned from the way he's going: his left shoulder leads
const PUSH := 2.35            # seconds for a push and back
const ON := 0.25              # metres he gets on with each
const SET := 1.15             # seconds to set himself for the first
const END := 1.1              # and to stand up straight after the last
const HIGH := 0.045           # a boot's step
const LEAD := Vector2(0.12, 0.20)      # his boots as he's set (x, z)
const REAR := Vector2(-0.09, -0.17)
const POINTS := [-0.12, -0.95]          # and which way they point
const STICK := 1.36           # from the bristles to his right hand
const GRIP := 0.23            # and from there down to his left

# Through one push (0 to 1). His hips: x y z.
const HIPS := [[0.0, -0.005, 0.878, -0.01], [0.16, -0.02, 0.874, 0.04], [0.52, 0.02, 0.862, 0.295], [0.72, 0.028, 0.872, 0.275], [1.0, -0.005, 0.878, 0.24]]
const HEAD := [[0.0, 0.83], [0.07, 0.83], [0.52, 1.32], [0.58, 1.32], [0.96, 1.08], [1.0, 1.08]]      # the broom's, along the way
const OFF := [[0.0, 0.0], [0.60, 0.0], [0.76, 0.035], [0.93, 0.0], [1.0, 0.0]]      # and off the deck
const HAND := [[0.0, -0.20, 0.21], [0.08, -0.20, 0.205], [0.52, -0.08, 0.285], [0.60, -0.08, 0.285], [0.97, -0.20, 0.21], [1.0, -0.20, 0.21]]   # his right one, from his hips, the way he faces (x, z)
const BOW := [[0.0, 14.0], [0.05, 14.0], [0.46, 23.0], [0.58, 23.0], [0.94, 14.0], [1.0, 14.0]]
const SWING := [[0.0, -0.22], [0.05, -0.22], [0.48, -0.06], [0.58, -0.06], [0.95, -0.22], [1.0, -0.22]]
const HEEL := [[0.0, 0.0], [0.22, 0.0], [0.56, 0.5], [0.66, 0.42], [0.84, 0.05], [0.9, 0.0], [1.0, 0.0]]      # his right one, off the deck as his weight goes forward (radians)

var from := Vector3.ZERO      # where he starts (on the deck), and which way he goes
var yaw := 0.0
var pushes := 5
var t := 0.0
var _till := 0.0              # when he leaves off, and where he stands then
var _rests := 0.0
var _boots := []              # where they were: [x z height way] each, in this frame
var _hips := Vector3.ZERO     # and how far his hips had given, and how fast
var _hips_v := Vector3.ZERO
var _off := Vector3.ZERO      # where he really was as he started


func _init(at: Vector3, way: float, times: int) -> void:
	from = at
	yaw = way
	pushes = times
	_till = SET + PUSH * pushes
	_rests = ON * pushes


## He's been at it a while.
func midway() -> void:
	t = SET + PUSH * (randi_range(0, pushes - 1) + randf())
	_boots = [[], []]


## A bit of it. True when he stands there again.
func tick(delta: float) -> bool:
	t = minf(t + delta, _till + END)
	return t >= _till + END


## Is he about to begin another push?
func sets_out(delta: float) -> bool:
	if t < SET or t >= _till:
		return t < SET and t + delta >= SET
	return stroke() + delta / PUSH >= 1.0 and done() < pushes - 1


## Somebody wants him: he stands up from where he's got to.
func leave() -> void:
	if t < _till:
		_till = t
		_rests = hips().z * TrooperRig.ease(t / SET, 0.0, 0.9)


## How far through a push he is, and how many he's done.
func stroke() -> float:
	return clampf((t - SET) / PUSH, 0.0, float(pushes)) - done()


func done() -> int:
	return clampi(floori((t - SET) / PUSH), 0, pushes - 1)


## 0: he stands with the broom at his side, 1: he sweeps.
func at_it() -> float:
	return TrooperRig.ease(t / SET, 0.12, 1.0) * (1.0 - TrooperRig.ease(_ends(), 0.0, 0.85))


func _ends() -> float:
	return clampf((t - _till) / END, 0.0, 1.0)


func _along() -> float:
	return ON * done()


func frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), from)


## Where his hips are over the deck, in this frame.
func hips() -> Vector3:
	var h := CrewKeys.at(HIPS, stroke())
	h.z += _along()
	return h


## Where his rig belongs (world).
func root() -> Vector3:
	var h := hips()
	var face := Vector3(sin(AWAY), 0, cos(AWAY))
	var on := TrooperRig.ease(t / SET, 0.0, 0.9)
	var at := Vector3(h.x, 0, h.z) - face * 0.063 * on
	at = at.lerp(Vector3(0, 0, _rests), TrooperRig.ease(_ends(), 0.0, 0.9))
	return frame() * (at * on)


func bow() -> float:
	return CrewKeys.one(BOW, stroke()) * at_it()


func swing() -> float:
	return CrewKeys.one(SWING, stroke()) * at_it()


## The broom as he sweeps with it (world): where its handle goes into its head
## (that turns there, and lies flat on the deck), and where his right hand is.
func stick() -> Array:
	var u := stroke()
	var neck := Vector3(-0.03, CrewTools.NECK + CrewKeys.one(OFF, u), CrewKeys.one(HEAD, u) + _along())
	var h := hips()
	var hand := Basis(Vector3.UP, AWAY) * Vector3(CrewKeys.one(HAND, u, 1), 0, CrewKeys.one(HAND, u, 2)) + Vector3(h.x, 0, h.z)
	var flat := Vector2(hand.x - neck.x, hand.z - neck.z)
	var long := STICK - CrewTools.NECK
	hand.y = neck.y + sqrt(maxf(0.01, long * long - flat.length_squared()))
	return [frame() * neck, frame() * hand]


## What he has his eyes on: the deck before the broom.
func eyes() -> Vector3:
	return frame() * Vector3(0.0, 0.0, ON * (done() + smoothstep(0.1, 0.9, stroke())) + 1.35)


# ---------------------------------------------------------------- his hips and his legs

func pose(sk: Skeleton3D, b: CrewBody, _delta: float) -> void:
	var w := sk.global_transform
	var world := w.basis.get_rotation_quaternion()
	var me := b.rig.global_transform
	var here := frame()
	var inv := here.affine_inverse()
	var fresh := _boots.is_empty()
	# His hips, from where they were.
	var has := w * sk.get_bone_global_pose(b._pelvis).origin
	if fresh:
		_hips = b._hip
		_hips_v = b._hip_v
	var on := TrooperRig.ease(t / SET, 0.0, 0.75)
	var ends := _ends()
	var want := here * hips()
	var by := (_hips + _hips_v * t * (1.0 - on)) * (1.0 - on) + (want - has) * on * (1.0 - TrooperRig.ease(ends, 0.0, 0.9))
	var up := sk.get_bone_parent(b._pelvis)
	var pb := (w * sk.get_bone_global_pose(up)).basis if up >= 0 else w.basis
	var clips := []
	for f: CrewBody.Foot in b._feet:
		clips.append(w * sk.get_bone_global_pose(f.foot))
	sk.set_bone_pose_position(b._pelvis, sk.get_bone_pose_position(b._pelvis) + pb.inverse() * by)
	b._hip = by
	b._hip_v = Vector3.ZERO
	if fresh:
		for i in 2:
			var f: CrewBody.Foot = b._feet[i]
			var foot: Transform3D = clips[i]
			var at := foot.origin + CrewBody._flat(f.off)
			if f.at != Vector3.ZERO and f.at.distance_to(at) < 0.5:
				at = f.at
			var p := inv * at
			_boots.append([p.x, p.z, p.y, angle_difference(yaw, CrewBody._yaw(foot.basis * Basis(b._rest_yaw(sk, f))) + f.turn)])
	var sure := on * (1.0 - TrooperRig.ease(ends, 0.1, 0.9))
	for i in 2:
		var f: CrewBody.Foot = b._feet[i]
		var foot: Transform3D = clips[i]
		var rest := b._rest_yaw(sk, f)
		var own := CrewBody._yaw(foot.basis * Basis(rest))
		var x := _boot(0 if f.side > 0.0 else 1, inv * foot.origin, angle_difference(yaw, own))
		var at: Vector3 = here * (x[0] as Vector3)
		var turned := angle_difference(own, yaw + float(x[1]))
		var q := (Quaternion(Vector3.UP, turned) * foot.basis.get_rotation_quaternion()).slerp(Quaternion(Vector3.UP, yaw + float(x[1])) * Quaternion(Vector3.RIGHT, x[2]) * rest.inverse(), x[3])
		var toes := Vector3(sin(yaw + float(x[1])), 0, cos(yaw + float(x[1])))
		f.turn = turned * (1.0 - sure)
		b._reach(sk, w, world, f, at, q, 0.0, (toes + me.basis.z * 0.5 + Vector3(0, 0.25, 0)).normalized(), sure)
		# (and on from here if he leaves off)
		f.at = at
		f.was = foot.origin
		f.off = CrewBody._flat(at - foot.origin)
		f.turn = turned
		f.on = -1
		f.step = -1.0
		f.off_v = Vector3.ZERO
		f.turn_v = 0.0
		f.stands = at
		f.deck = me.origin.y
		f.under_him = me.origin.y


## A boot (0: his left one, ahead): [where its ankle is, which way it points,
## how far its heel's up, and how much of that isn't his clip's], all in this frame. clip: where his clip has it, and
## which way: that's where it goes at the end.
func _boot(i: int, clip: Vector3, clip_way: float) -> Array:
	var set_at: Vector2 = LEAD if i == 0 else REAR
	var u := stroke()
	# How many times it has gone on, and how far it is on its way now.
	var goes := smoothstep(0.03, 0.31, u) if i == 0 else smoothstep(0.60, 0.88, u)
	var lift := CrewBody.up_and_down((u - 0.03) / 0.28 if i == 0 else (u - 0.60) / 0.28)
	var z := set_at.y + _along() + ON * goes
	var at := Vector2(set_at.x, z)
	var way: float = POINTS[i]
	var high := 0.115
	var sure := 1.0
	var tip := CrewKeys.one(HEEL, u) if i == 1 else -0.10 * CrewBody.up_and_down((u - 0.16) / 0.2)
	if t < SET and not (_boots[i] as Array).is_empty():
		var k := TrooperRig.ease(t / SET, 0.04 if i == 0 else 0.46, 0.50 if i == 0 else 0.92)
		var was: Array = _boots[i]
		at = Vector2(was[0], was[1]).lerp(at, k)
		way = lerp_angle(was[3], way, k)
		high = lerpf(was[2], high, k)
		lift = CrewBody.up_and_down(k)
		tip = 0.0
		sure = k
	var ends := _ends()
	if ends > 0.0:
		var k := TrooperRig.ease(ends, 0.42 if i == 0 else 0.02, 0.92 if i == 0 else 0.5)
		at = at.lerp(Vector2(clip.x, clip.z), k)
		way = lerp_angle(way, clip_way, k)
		high = lerpf(high, clip.y, k)
		lift = lift * (1.0 - k) + CrewBody.up_and_down(k)
		tip *= 1.0 - k
		sure *= 1.0 - k
	# (up on the ball of it)
	var ahead := Vector3(sin(way), 0, cos(way))
	var up := Vector3(0, high, 0) - ahead * CrewBody.BALL
	var tipped := up.rotated(Vector3.UP.cross(ahead), tip)
	return [Vector3(at.x, 0, at.y) + ahead * CrewBody.BALL + tipped + Vector3(0, lift * HIGH, 0), way, tip, sure]
