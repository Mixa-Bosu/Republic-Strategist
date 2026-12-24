extends RefCounted
## Moves nobody in the open libraries recorded, worked out here for
## tools/bake_free.gd ("own/<name>" in its table calls `<name>()` in here).
## Each starts and ends in a pose out of a clip the game has already, so that
## he goes into it and comes out of it without a jump.
##
## How: every frame starts as that clip's own pose (his breathing stays in),
## and then his hips, back, head, legs and hands are moved on top of it, each
## by a line of [seconds, how much] marks. Nothing in him starts or stops all
## at once: his eyes go first, his chest after them, his hips and knees last.

const FPS := 30.0
const VB := "ValveBiped.Bip01_"

## What goes with a clip besides his bones, by its name: put in its metas.
var notes := {}
var b                        # the baker (tools/bake_free.gd)
var m := 1.0                 # a metre in the game, on the baker's skeleton
var fore: Vector3            # the way he faces, his left, up
var left: Vector3
var up := Vector3.UP


func _init(baker) -> void:
	b = baker
	m = b._metre()
	fore = Vector3(b._front.x, 0.0, b._front.z).normalized()
	left = up.cross(fore).normalized()
	_both_shut()


var shut := {}                # {finger bone: its turn in a fist}, both hands


## The clip the fists are out of has his left hand half open: his left one is
## his right one's mirror image. Which signs that turns over, his hands at rest
## say themselves.
func _both_shut() -> void:
	var fist: Dictionary = b._fingers.fist
	var pairs := []
	for i in fist:
		var nm: String = b._sk.get_bone_name(i)
		if nm.begins_with(VB + "R_Finger"):
			shut[i] = fist[i]
			pairs.append([i, b._sk.find_bone(nm.replace("R_Finger", "L_Finger"))])
	var best := 1.0e9
	for s in [[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1]]:
		var off := 0.0
		for pair in pairs:
			var r: Quaternion = b._sk.get_bone_rest(pair[0]).basis.get_rotation_quaternion()
			off += Quaternion(r.x * s[0], r.y * s[1], r.z * s[2], r.w).angle_to(b._sk.get_bone_rest(pair[1]).basis.get_rotation_quaternion())
		if off < best:
			best = off
			for pair in pairs:
				var q: Quaternion = fist[pair[0]]
				shut[pair[1]] = Quaternion(q.x * s[0], q.y * s[1], q.z * s[2], q.w)
	print("fists: mirrored to %.1f degrees a bone" % rad_to_deg(best / maxi(1, pairs.size())))


## --- Lines of marks ---------------------------------------------------------

## Where a line of [[seconds, value], ...] is at `t`: eased from mark to mark,
## the way a hand or a head goes from one place to the next.
static func on(line: Array, t: float) -> float:
	if t <= float(line[0][0]):
		return float(line[0][1])
	for i in line.size() - 1:
		var t1 := float(line[i + 1][0])
		if t < t1:
			var u := (t - float(line[i][0])) / (t1 - float(line[i][0]))
			u = u * u * u * (u * (6.0 * u - 15.0) + 10.0)
			return lerpf(float(line[i][1]), float(line[i + 1][1]), u)
	return float(line[-1][1])


## Three of them as one place.
static func at(x: Array, y: Array, z: Array, t: float) -> Vector3:
	return Vector3(on(x, t), on(y, t), on(z, t))


## A little of his own, never twice the same: about -1 to 1. It is back where
## it began after `round` seconds.
static func drift(t: float, seed: float, round: float) -> float:
	var w := TAU / round
	return 0.5 * sin(w * t + seed) + 0.32 * sin(2.0 * w * t + 2.3 * seed) + 0.18 * sin(3.0 * w * t + 4.1 * seed)


## --- His body ---------------------------------------------------------------

## His pose at a moment of a clip the game has.
func pose_of(path: String, time: float) -> Dictionary:
	var a: Animation = b._clip(path)
	return pose_in(a, fmod(time, a.length))


func pose_in(a: Animation, time: float) -> Dictionary:
	var p := {-1: b._at(VB + "Pelvis")}
	for i in b._sk.get_bone_count():
		p[i] = b._sk.get_bone_rest(i).basis.get_rotation_quaternion()
	for t in a.get_track_count():
		var i: int = b._sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
		if i == -1:
			continue
		if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			p[i] = a.rotation_track_interpolate(t, time)
		elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and b._sk.get_bone_name(i) == VB + "Pelvis":
			p[-1] = b._x * a.position_track_interpolate(t, time)
	return p


func bone(nm: String) -> int:
	return b._sk.find_bone(VB + nm)


## Where a joint of his is.
func place(p: Dictionary, nm: String) -> Vector3:
	return b._stand(p)[0][bone(nm)]


## Turn one bone, and all that hangs on it, in the world: degrees forward
## (nod), round to his left (turn), and over to his left (tilt).
func turn(p: Dictionary, nm: String, nod: float, to_left := 0.0, tilt := 0.0) -> void:
	var q := Quaternion(up, deg_to_rad(to_left)) * Quaternion(left, deg_to_rad(nod)) * Quaternion(fore, deg_to_rad(-tilt))
	spin(p, nm, q)


func spin(p: Dictionary, nm: String, q: Quaternion) -> void:
	var i := bone(nm)
	var u: int = b._parent[i]
	var rot: Array = b._stand(p)[1]
	var above: Quaternion = rot[u] if u != -1 else b._x.basis.orthonormalized().get_rotation_quaternion()
	p[i] = (above.inverse() * q * (rot[i] as Quaternion)).normalized()


## Turn his back: shared out over it, so that it bends and does not hinge.
func bend(p: Dictionary, nod: float, to_left := 0.0, tilt := 0.0) -> void:
	for part in [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35]]:
		turn(p, part[0], nod * part[1], to_left * part[1], tilt * part[1])


## Turn his head: a third of it in the neck.
func look(p: Dictionary, nod: float, to_left := 0.0, tilt := 0.0) -> void:
	turn(p, "Neck1", nod * 0.35, to_left * 0.35, tilt * 0.35)
	turn(p, "Head1", nod * 0.65, to_left * 0.65, tilt * 0.65)


## Point a bone at a place: its child ends up on the line there.
func aim(p: Dictionary, nm: String, child: String, to: Vector3) -> void:
	var st: Array = b._stand(p)
	var from: Vector3 = st[0][bone(nm)]
	spin(p, nm, b._arc(st[0][bone(child)] - from, to - from))


## --- The man sat in the gunship's door --------------------------------------

## He sees them come, shifts over to his right to let them by, first the one
## side of him and then the other, and looks round at them over his left
## shoulder. 16 cm. The clip moves him: put him back that much when it ends,
## or go on with seat_watch, which sits him where this one leaves him.
const SHIFT := 0.16
const SEAT := "hub/sitting_idle"


func seat_over() -> Array:
	var out := []
	for j in int(3.6 * FPS) + 1:
		out.append(_seated(j / FPS, 0.0))
	return out


## ... and sits watching them board: a loop, 8 seconds. His eyes go from the
## man who is coming to the one who climbs in past him, and back to the next.
func seat_watch() -> Array:
	var out := []
	for j in int(8.0 * FPS) + 1:
		out.append(_watching(j / FPS))
	return out


func _seated(t: float, _u: float) -> Dictionary:
	var p := pose_of(SEAT, t)
	# His hips go over in two goes. Each time the side that moves comes up off
	# the deck, his weight on the other one.
	var over := on([[0.62, 0.0], [0.98, 0.55], [1.12, 0.6], [1.5, 1.04], [1.8, 1.0]], t)
	var rock := on([[0.5, 0.0], [0.78, 7.5], [1.05, 0.0], [1.28, -6.5], [1.56, 1.2], [1.85, 0.0]], t)       # + his right side up
	var lift := on([[0.55, 0.0], [0.8, 1.0], [1.05, 0.25], [1.28, 0.9], [1.55, -0.12], [1.8, 0.0]], t)
	# He leans forward to do it, and into the way he goes.
	var fwd := on([[0.3, 0.0], [0.72, 15.0], [1.25, 12.0], [1.9, -5.0], [2.8, -3.0], [3.5, 0.0]], t)
	var into := on([[0.4, 0.0], [0.75, 8.0], [1.05, -5.0], [1.35, -10.0], [1.8, 3.0], [2.3, 0.0]], t)         # + over to his left
	_shift(p, over, rock, lift, on([[0.7, 0.0], [1.12, 0.55], [1.28, 0.62], [1.66, 1.03], [2.0, 1.0]], t))
	# He sees them; a look down at where he is going; round to them.
	var face := on([[0.0, 0.0], [0.34, 34.0], [0.55, 32.0], [0.85, -14.0], [1.15, -8.0], [1.62, 64.0], [2.3, 78.0], [2.6, 40.0], [3.05, 36.0], [3.6, WATCH_FROM[0]]], t)
	var chest := on([[0.08, 0.0], [0.5, 11.0], [0.95, -7.0], [1.2, -4.0], [1.85, 27.0], [2.4, 31.0], [3.0, 16.0], [3.6, WATCH_FROM[1]]], t)
	var chin := on([[0.0, 0.0], [0.34, -3.0], [0.55, -2.0], [0.82, 16.0], [1.1, 12.0], [1.62, -9.0], [2.3, -12.0], [2.65, -2.0], [3.6, WATCH_FROM[2]]], t)
	bend(p, fwd, chest, into - 0.5 * rock)
	look(p, chin - 0.8 * fwd, face - chest, -0.6 * into + 0.04 * (face - chest))
	return p


## Where the one leaves his head, chest and chin and the other takes them up.
const WATCH_FROM := [32.0, 12.0, -2.0]


func _watching(t: float) -> Dictionary:
	var a: Animation = b._clip(SEAT)
	# (there and back through it: no seam)
	var p := pose_of(SEAT, 3.6 + (0.5 - 0.5 * cos(TAU * t / 8.0)) * minf(3.0, a.length - 3.7) if a.length > 4.6 else 0.0)
	_shift(p, 1.0, 0.0, 0.0, 1.0)
	var face := on([[0.2, WATCH_FROM[0]], [0.62, 68.0], [1.5, 80.0], [1.85, 27.0], [2.75, 33.0], [3.15, 60.0], [3.5, 62.0], [3.86, 12.0], [4.5, 10.0], [4.85, 34.0], [5.5, 41.0], [5.95, 80.0], [6.9, 86.0], [7.35, 33.0], [8.0, WATCH_FROM[0]]], t)
	var chest := on([[0.3, WATCH_FROM[1]], [0.95, 28.0], [1.6, 32.0], [2.2, 11.0], [2.9, 12.0], [3.45, 24.0], [4.2, 0.0], [4.7, 2.0], [5.4, 14.0], [6.2, 33.0], [6.9, 35.0], [7.7, WATCH_FROM[1]]], t)
	var chin := on([[0.2, WATCH_FROM[2]], [0.65, -13.0], [1.1, -9.0], [1.24, -3.0], [1.38, -11.0], [1.85, -1.0], [2.75, -3.0], [3.15, -12.0], [3.86, 7.0], [4.5, 6.0], [4.85, -2.0], [5.95, -14.0], [6.9, -12.0], [7.35, -2.0], [8.0, WATCH_FROM[2]]], t)
	# (he leans back a little to look up at them, and out to see who is next)
	var lean := 2.5 * drift(t, 1.0, 8.0) - 0.2 * chest + on([[3.4, 0.0], [4.0, 9.0], [4.6, 8.0], [5.3, 0.0]], t)
	bend(p, lean, chest, 2.0 * drift(t, 2.6, 8.0) - 0.1 * chest)
	# His legs swing over the drop, each its own way.
	for s in ["L_", "R_"]:
		var way := 2.0 if s == "L_" else 5.1
		turn(p, s + "Calf", -7.0 * drift(t, way, 8.0) - 4.0 * drift(t, way + 1.0, 4.0), 0.0, 2.0 * drift(t, way + 2.0, 8.0))
	look(p, chin - 0.8 * lean, face - chest, 0.04 * (face - chest))
	return p


## His hips `over` (0 to 1) of the way to his right, rocked (degrees, his right
## side up) and lifted (0 to 1, a few centimetres); his knees `knees` of the
## way, and his shins swing after them.
func _shift(p: Dictionary, over: float, rock: float, lift: float, knees: float) -> void:
	var was := {}
	for s in ["L_", "R_"]:
		was[s] = [place(p, s + "Calf"), place(p, s + "Foot")]
	p[-1] += (-left * SHIFT * over + up * 0.026 * maxf(lift, -0.2)) * m
	turn(p, "Pelvis", 0.0, 0.0, rock)
	# (his back does not go with the rock of his hips)
	turn(p, "Spine", 0.0, 0.0, -0.6 * rock)
	for s in ["L_", "R_"]:
		var knee: Vector3 = was[s][0] - left * SHIFT * knees * m + up * 0.012 * maxf(lift, 0.0) * m
		var foot: Vector3 = was[s][1] - left * SHIFT * (knees - 1.6 * (over - knees)) * m
		aim(p, s + "Thigh", s + "Calf", knee)
		aim(p, s + "Calf", s + "Foot", foot)


## --- His hands --------------------------------------------------------------
## Places are in the game's metres, in his own space: x to his left, y up from
## his boots, z ahead of him.

const AHEAD := 0.078          # the game stands him this far ahead of his own middle

func spot(v: Vector3) -> Vector3:
	return (left * v.x + up * v.y + fore * (v.z - AHEAD)) * m + Vector3(b._at(VB + "Pelvis").x, 0.0, b._at(VB + "Pelvis").z)


func way(v: Vector3) -> Vector3:
	return left * v.x + up * v.y + fore * v.z


## A joint of his, the same way round.
func spot_of(p: Dictionary, nm: String) -> Vector3:
	var v := place(p, nm) - Vector3(b._at(VB + "Pelvis").x, 0.0, b._at(VB + "Pelvis").z)
	return Vector3(v.dot(left), v.y, v.dot(fore)) / m + Vector3(0.0, 0.0, AHEAD)


## The middle of his palm at `to`, his fingers along `along`, his palm facing
## `palm`, his elbow out towards `elbow`; w: how far his arm goes there from
## where the clip has it. curl: his fingers' [thumb, first, middle, ring,
## little], 0 straight to 1 a fist.
func hand(p: Dictionary, side: String, to: Vector3, along: Vector3, palm: Vector3, elbow: Vector3, curl: Array, w := 1.0) -> void:
	if w <= 0.0:
		return
	var keep := {}
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i).trim_prefix(VB + side)
		if nm in ["UpperArm", "Forearm", "Hand"] or nm.begins_with("Finger"):
			keep[i] = p[i]
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	var wrist := spot(to - along * 0.075 - palm * b.PALM)
	b._reach(p, side, wrist, way(along), way(palm), way(elbow), 1.0)
	for i in shut:
		var nm: String = b._sk.get_bone_name(i)
		if nm.begins_with(VB + side + "Finger"):
			p[i] = (p[i] as Quaternion).slerp(shut[i], float(curl[int(nm.trim_prefix(VB + side + "Finger").left(1))]))
	if w < 1.0:
		for i in keep:
			p[i] = (keep[i] as Quaternion).slerp(p[i], w)


## Where the tips of his first two fingers are, between them.
func tips(p: Dictionary, side: String) -> Vector3:
	var sum := Vector3.ZERO
	for f in ["Finger1", "Finger2"]:
		var last := spot_of(p, side + f + "2")
		sum += last + (last - spot_of(p, side + f + "1")).normalized() * 0.02
	return sum * 0.5


## Which way his elbow points as the clip has it.
func elbow_of(p: Dictionary, side: String) -> Vector3:
	var a := spot_of(p, side + "UpperArm")
	var c := spot_of(p, side + "Hand")
	var e := spot_of(p, side + "Forearm")
	return (e - (a + (c - a).normalized() * (e - a).dot((c - a).normalized()))).normalized()


const OPEN := [0.2, 0.12, 0.14, 0.18, 0.24]
const EASY := [0.35, 0.35, 0.42, 0.5, 0.55]
const FIST := [1.0, 1.0, 1.0, 1.0, 1.0]
const POINT := [0.75, 0.05, 0.75, 0.95, 1.0]
const TWO := [0.75, 0.05, 0.08, 0.95, 1.0]


static func curls(a: Array, c: Array, u: float) -> Array:
	var out := []
	for i in 5:
		out.append(lerpf(float(a[i]), float(c[i]), u))
	return out


## A line of places: [[seconds, place], ...].
static func path(line: Array, t: float) -> Vector3:
	if t <= float(line[0][0]):
		return line[0][1]
	for i in line.size() - 1:
		var t1 := float(line[i + 1][0])
		if t < t1:
			var u := (t - float(line[i][0])) / (t1 - float(line[i][0]))
			u = u * u * u * (u * (6.0 * u - 15.0) + 10.0)
			return (line[i][1] as Vector3).lerp(line[i + 1][1], u)
	return line[-1][1]


## --- The handle over his head ------------------------------------------------

## Where the loops and straps are, over whoever stands at his place in the
## shuttle or the gunship.
const HANDLE := Vector3(0.28, 1.74, 0.26)
const STAND := "hub/unarmed_idle"


## His left hand goes up to the handle, shuts on it, and he settles his weight
## under it. He is looking for it before his hand is there. 1.9 s; his hand is
## on it from 0.62 and stays.
func handle_up() -> Array:
	notes["grab"] = 0.62
	var out := []
	for j in int(1.9 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		var u := on([[0.08, 0.0], [0.62, 1.0]], t)
		var hang := on([[0.6, 0.0], [0.95, 1.0], [1.3, 0.75], [1.8, 0.85]], t)
		# His side stretches up to it, then he lets himself hang a little.
		bend(p, -4.0 * u + 3.0 * hang, on([[0.0, 0.0], [0.5, -9.0], [1.2, -4.0], [1.9, -4.0]], t), -5.0 * u + 1.5 * hang)
		p[-1] += (left * 0.022 * hang - up * 0.004 * hang) * m
		_plant(p, STAND, t)
		look(p, on([[0.0, 0.0], [0.3, -24.0], [0.6, -22.0], [1.05, 3.0], [1.9, 0.0]], t), on([[0.0, 0.0], [0.3, 20.0], [0.6, 19.0], [1.1, 5.0], [1.9, 4.0]], t))
		var low := spot_of(p, "L_Hand")
		var to := path([[0.08, low + Vector3(0.0, -0.06, 0.0)], [0.36, Vector3(0.27, 1.42, 0.40)], [0.62, HANDLE]], t)
		to = to.lerp(low.lerp(Vector3(0.27, 1.30, 0.44), u).lerp(Vector3(0.27, 1.30, 0.44).lerp(HANDLE, u), u), 1.0 - on([[0.4, 0.0], [0.62, 1.0]], t))
		var along := Vector3(0.0, -1.0, 0.1).slerp(Vector3(-0.05, 0.95, 0.3).normalized(), u)
		hand(p, "L_", to, along, Vector3(-0.85, 0.0, -0.1).lerp(Vector3(-0.35, 0.2, 0.9), u), elbow_of(p, "L_").lerp(Vector3(0.75, -0.6, 0.25), smoothstep(0.15, 0.8, u)), curls(OPEN, FIST, on([[0.5, 0.0], [0.68, 1.0]], t)), on([[0.02, 0.0], [0.2, 1.0]], t))
		out.append(p)
	return out


## --- The handle, held (v0.132) -------------------------------------------------
## Casper on handle_up, close up in her bay: "When he holds the handle his hand
## is clipping through it, and his fingers dont wrap around properly". Her
## handles are a bar 16 cm long and 2 cm thick, hung from the roof by its ends
## and lying across the man under it, from his left to his right. handle_up
## shut his fist on the bar's own middle, his knuckles a quarter turn off it:
## the bar went through his fingers. Here his hand comes up behind the bar,
## its palm to it, his fingers go over it and shut round it: the bar lies in
## the crook of his fingers, his thumb under it, his knuckles along it.
const BAR_R := 0.011
const BAR_THUMB := 0.85
## His fingers as they go up over it, and his hand round it: which way his
## fingers lie, which way his palm faces, his elbow.
const BAR_ALONG := Vector3(-0.25, 0.94, 0.2)
const BAR_PALM := Vector3(0.0, -0.2, 0.98)
const BAR_ELBOW := Vector3(0.62, -0.62, 0.48)
## The bar from the middle of his palm, up and off his palm: at the root of
## his fingers, where a hand takes a bar.
const BAR_IN := Vector2(0.033, 0.008)
## The fist the game's clips have is a loose one, its fingertips straight
## out from its second joints. Round a bar a finger goes on: its second
## joint a little more as it shuts, and its last one down the bar's far side.
const HOOK := 16.0
const FINGER_R := 0.009        # half a gloved finger's thickness


## His fingers' last two joints bent on, degrees: `mid` and `tip` are for
## [thumb, first .. little] (the thumb's are not used).
func _hook(p: Dictionary, side: String, along: Vector3, palm: Vector3, mid: Array, tip: Array) -> void:
	var axis := way(along).cross(way(palm)).normalized()
	for k in range(1, 5):
		if float(mid[k]) != 0.0:
			spin(p, "%sFinger%d1" % [side, k], Quaternion(axis, deg_to_rad(float(mid[k]))))
		if float(tip[k]) != 0.0:
			spin(p, "%sFinger%d2" % [side, k], Quaternion(axis, deg_to_rad(float(tip[k]))))


## A finger's bones as a line of places (his own space): its knuckle, its
## two joints and its tip.
func _finger(p: Dictionary, side: String, k: int) -> Array:
	var st: Array = b._stand(p)
	var i1 := bone("%sFinger%d1" % [side, k])
	var i2 := bone("%sFinger%d2" % [side, k])
	var j1: Vector3 = st[0][i1]
	var j2: Vector3 = st[0][i2]
	# (its last bone lies in itself as its second one does)
	var lies: Vector3 = (st[1][i1] as Quaternion).inverse() * (j2 - j1).normalized()
	var tip: Vector3 = j2 + (st[1][i2] as Quaternion) * lies * 0.024 * m
	var out := []
	for v in [st[0][bone("%sFinger%d" % [side, k])], j1, j2, tip]:
		var d: Vector3 = v - Vector3(b._at(VB + "Pelvis").x, 0.0, b._at(VB + "Pelvis").z)
		out.append(Vector3(d.dot(left), d.y, d.dot(fore)) / m + Vector3(0.0, 0.0, AHEAD))
	return out


## How near a bar lying across him at `bar` is to the middle line of a
## finger's bones: its first two (0, 1), or its last (2).
func _finger_gap(p: Dictionary, side: String, k: int, bar: Vector3, from := 0, to := 3) -> float:
	var pts := _finger(p, side, k)
	var q := Vector2(bar.y, bar.z)
	var least := 1.0
	for i in range(from, to):
		var a := Vector2(pts[i].y, pts[i].z)
		var c := Vector2(pts[i + 1].y, pts[i + 1].z)
		var u := clampf((q - a).dot(c - a) / maxf((c - a).length_squared(), 1e-9), 0.0, 1.0)
		least = minf(least, q.distance_to(a.lerp(c, u)))
	return least


var _round_bar := {}

## How his fingers shut round the bar, found once: each goes on shutting
## until its second bone lies on it, and then its tip goes on down the far
## side until that does, as a finger takes hold of a thing (the short ones
## shut further than the long ones). {curl, mid, tip}: each for [thumb,
## first .. little], the last two in degrees for _hook.
func round_bar() -> Dictionary:
	if not _round_bar.is_empty():
		return _round_bar
	var along := BAR_ALONG.normalized()
	var palm := (BAR_PALM - along * BAR_PALM.dot(along)).normalized()
	var out := {"curl": [BAR_THUMB, 0.3, 0.3, 0.3, 0.3], "mid": [0.0, 0.0, 0.0, 0.0, 0.0], "tip": [0.0, 0.0, 0.0, 0.0, 0.0]}
	for k in range(1, 5):
		var c := 0.3
		while c <= 1.0001:
			var p := pose_of(STAND, 0.0)
			var curl := [BAR_THUMB, 0.3, 0.3, 0.3, 0.3]
			var mid := [0.0, 0.0, 0.0, 0.0, 0.0]
			curl[k] = c
			mid[k] = HOOK * c
			hand(p, "L_", HANDLE - _bar_in(palm), along, palm, BAR_ELBOW, curl)
			_hook(p, "L_", along, palm, mid, [0.0, 0.0, 0.0, 0.0, 0.0])
			if _finger_gap(p, "L_", k, HANDLE, 0, 2) < BAR_R + FINGER_R:
				break
			out.curl[k] = c
			out.mid[k] = HOOK * c
			c += 0.02
		var bent := 0.0
		while bent <= 95.0:
			var p := pose_of(STAND, 0.0)
			var tip := [0.0, 0.0, 0.0, 0.0, 0.0]
			tip[k] = bent
			hand(p, "L_", HANDLE - _bar_in(palm), along, palm, BAR_ELBOW, out.curl)
			_hook(p, "L_", along, palm, out.mid, tip)
			if _finger_gap(p, "L_", k, HANDLE, 2, 3) < BAR_R + FINGER_R - 0.001:
				break
			out.tip[k] = bent
			bent += 3.0
	_round_bar = out
	print("round a bar: his fingers shut ", out)
	return out


## His fingers shut round the bar this far (0 open as he reaches, 1 on it):
## what `hand` wants, and then _shut_on.
func bar_curl(w: float) -> Array:
	return curls(REACHING, round_bar().curl, w)


func _shut_on(p: Dictionary, along: Vector3, palm: Vector3, w: float) -> void:
	var none := [0.0, 0.0, 0.0, 0.0, 0.0]
	_hook(p, "L_", along, palm, curls(none, round_bar().mid, w), curls(none, round_bar().tip, w))


## His thumb goes under the bar and up its near side to meet his first
## finger: a hand shut round a bar and not hooked over it (Casper: "his
## fingers dont wrap around properly"). Where its two joints and its tip
## are then, from the bar's middle line (his own space).
const THUMB_ROUND := [Vector3(-0.028, -0.054, -0.014), Vector3(-0.030, -0.030, 0.002), Vector3(-0.030, -0.013, 0.019)]

func _thumb_round(p: Dictionary, bar: Vector3, w: float) -> void:
	if w <= 0.0:
		return
	var keep := {}
	for nm in ["L_Finger0", "L_Finger01", "L_Finger02"]:
		keep[bone(nm)] = p[bone(nm)]
	aim(p, "L_Finger0", "L_Finger01", spot(bar + THUMB_ROUND[0]))
	aim(p, "L_Finger01", "L_Finger02", spot(bar + THUMB_ROUND[1]))
	var f := _finger(p, "L_", 0)
	spin(p, "L_Finger02", b._arc(way(f[3] - f[2]), way(THUMB_ROUND[2] - THUMB_ROUND[1])))
	if w < 1.0:
		for i in keep:
			p[i] = (keep[i] as Quaternion).slerp(p[i], w)


## The bar from the middle of his palm (the bar lies across him).
func _bar_in(palm: Vector3) -> Vector3:
	var n_ := Vector3(0.0, palm.y, palm.z).normalized()
	return n_.cross(Vector3(1, 0, 0)) * BAR_IN.x + n_ * BAR_IN.y


## His hand on a bar at `bar`: how far up to it (0 as the clip has his arm,
## 1 round it), and how far shut.
func _on_bar(p: Dictionary, bar: Vector3, shut_w: float, w := 1.0, give := Vector3.ZERO) -> void:
	var along := (BAR_ALONG + give).normalized()
	var palm := BAR_PALM
	palm = (palm - along * palm.dot(along)).normalized()
	hand(p, "L_", bar - _bar_in(palm), along, palm, BAR_ELBOW, bar_curl(shut_w), w)
	_shut_on(p, along, palm, shut_w * w)
	_thumb_round(p, bar, smoothstep(0.5, 1.0, shut_w) * w)


## Under it, at ease: how he stands with his hand on it. `hang`: how much of
## his weight he lets it take (his side stretches up to it and he leans a
## little under it), `over`: his hips over his left boot (1) or his right
## (-1), `round`: his chest turned to his left, degrees.
func _under_bar(p: Dictionary, clip_t: float, hang: float, over: float, round: float, nod := 0.0) -> void:
	p[-1] += (left * (0.006 + 0.024 * over) + fore * 0.008 * hang - up * (0.004 * hang + 0.01 * absf(over))) * m
	turn(p, "Pelvis", 0.0, 0.35 * round, 2.2 * over)
	turn(p, "Spine", 0.0, 0.0, -1.5 * over)
	_plant(p, STAND, clip_t)
	bend(p, nod - 1.5 + 2.5 * hang, round, -5.0 + 1.6 * hang)
	turn(p, "L_Clavicle", 0.0, 0.0, -7.0)


## His left hand goes up to the handle over him and shuts on it, and he
## settles under it. His eyes find it before his hand does. 1.9 s; his
## fingers are over the bar from 0.6 and shut round it by 0.74. It ends as
## handle_hold begins.
func handle_take() -> Array:
	notes["grab"] = 0.6
	var out := []
	for j in int(1.9 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		var u := on([[0.06, 0.0], [0.6, 1.0]], t)
		# His body goes to it a little before his hand is there, and gives under
		# it once it is: up onto the leg on that side, then down and at ease.
		var up_to := on([[0.0, 0.0], [0.5, 1.0], [0.75, 1.0], [1.25, 0.0]], t)
		var hang := on([[0.55, 0.0], [1.05, 1.0], [1.45, 0.78], [1.9, 0.85]], t)
		var over := on([[0.0, 0.0], [0.5, 0.75], [1.2, 0.5], [1.9, 0.6]], t)
		var round := on([[0.0, 0.0], [0.45, -7.0], [1.3, -3.0], [1.9, -3.0]], t)
		var stretch := maxf(u * (1.0 - hang), 0.0)
		var q := p.duplicate()
		_under_bar(q, t, hang, over, round, -3.5 * stretch)
		# (the last of the reach, his heel a little light: nothing of it stays)
		q[-1] += up * 0.012 * up_to * (1.0 - hang) * m
		_plant(q, STAND, t)
		var ease := on([[0.0, 0.0], [0.5, 1.0]], t)
		mixed(p, q, ease)
		look(p, on([[0.0, 0.0], [0.28, -22.0], [0.6, -20.0], [1.05, 2.0], [1.9, 0.0]], t), on([[0.0, 0.0], [0.28, 17.0], [0.6, 16.0], [1.1, 3.0], [1.9, 2.0]], t) - round * 0.5,
			on([[0.0, 0.0], [0.3, 3.0], [1.1, 0.0]], t))
		# His hand: off his side, up before his chest and over the bar from
		# behind it, in one go. His fingers open on the way and shut round it.
		var low := spot_of(p, "L_Hand") + Vector3(0.0, -0.06, 0.0)
		var along1 := BAR_ALONG.normalized()
		var palm1 := (BAR_PALM - along1 * BAR_PALM.dot(along1)).normalized()
		var held := HANDLE - _bar_in(palm1)
		# (it comes to the bar from under and behind: the last of its way is
		# along its own fingers, so they go over the bar and not through it)
		var before := held - along1 * 0.07 - palm1 * 0.035
		var by := Vector3(0.25, 1.26, 0.34)
		var v := on([[0.06, 0.0], [0.47, 1.0]], t)
		var to := low.lerp(by, v).lerp(by.lerp(before, v), v)
		to = to.lerp(held, on([[0.4, 0.0], [0.6, 1.0]], t))
		var along := Vector3(0.0, -1.0, 0.1).slerp(Vector3(-0.1, 0.55, 0.83).normalized(), minf(v * 1.6, 1.0)).slerp(along1, smoothstep(0.35, 1.0, v))
		var palm := Vector3(-0.85, 0.0, -0.1).slerp(Vector3(-0.5, -0.55, 0.65), minf(v * 1.5, 1.0)).slerp(palm1, smoothstep(0.3, 1.0, v))
		var shut_w := on([[0.52, 0.0], [0.74, 1.0]], t)
		hand(p, "L_", to, along, palm, elbow_of(p, "L_").lerp(BAR_ELBOW, smoothstep(0.1, 0.75, v)), curls(curls(EASY, TO_BAR, smoothstep(0.1, 0.85, v)), round_bar().curl, shut_w), on([[0.02, 0.0], [0.22, 1.0]], t))
		_shut_on(p, along, palm, shut_w)
		# (his thumb comes round under it as his fingers come down on it)
		_thumb_round(p, HANDLE, on([[0.58, 0.0], [0.84, 1.0]], t))
		if j == int(1.9 * FPS):
			print("handle_take: the bar from his fingers' bones ", [1, 2, 3, 4].map(func(k): return snappedf(_finger_gap(p, "L_", k, HANDLE), 0.001)))
		out.append(p)
	return out


## He stands under it, his hand on it, for as long as she takes: a loop of
## 8 s that begins where handle_take ends. His weight goes over onto his
## other leg and comes back, he hangs on it a little more and a little less,
## he looks down the bay and at the deck, and once he shifts his grip. Each
## man plays it from his own moment at his own pace (Casper, of men who all
## stood the same: "they all look like they have got metal rods in their
## backs, and are all staring staight forward").
const HOLD_LOOP := 8.0

func handle_hold() -> Array:
	var out := []
	for j in int(HOLD_LOOP * FPS) + 1:
		var t := j / FPS
		var base := 1.9 + 1.7 * (0.5 - 0.5 * cos(TAU * t / HOLD_LOOP))
		var p := pose_of(STAND, base)
		var hang := on([[0.0, 0.85], [1.4, 0.6], [3.2, 1.0], [5.2, 0.7], [6.6, 0.95], [HOLD_LOOP, 0.85]], t)
		var over := on([[0.0, 0.6], [1.6, 0.7], [3.3, -0.75], [5.6, -0.6], [7.0, 0.5], [HOLD_LOOP, 0.6]], t)
		var round := on([[0.0, -3.0], [1.2, 5.0], [2.6, 3.0], [4.0, -6.0], [5.8, -4.0], [HOLD_LOOP, -3.0]], t)
		var nod := on([[0.0, 0.0], [4.0, 0.0], [4.6, 2.5], [5.6, 2.0], [6.4, 0.0], [HOLD_LOOP, 0.0]], t)
		_under_bar(p, base, hang, over, round, nod)
		look(p, on([[0.0, 0.0], [1.0, -2.0], [2.6, 0.0], [4.1, 3.0], [4.7, 15.0], [5.6, 13.0], [6.4, 1.0], [HOLD_LOOP, 0.0]], t),
			on([[0.0, 2.0], [0.9, 2.0], [1.5, 24.0], [2.5, 21.0], [3.3, 4.0], [4.6, -7.0], [5.7, -9.0], [6.5, -16.0], [7.2, -13.0], [HOLD_LOOP, 2.0]], t) - round * 0.5,
			on([[0.0, 0.0], [1.5, 2.0], [3.3, -1.0], [4.7, -2.5], [6.4, 0.0], [HOLD_LOOP, 0.0]], t))
		# His grip: once he lets his fingers go and takes it again.
		var grip := 1.0 - 0.42 * on([[2.9, 0.0], [3.15, 1.0], [3.4, 0.0]], t)
		_on_bar(p, HANDLE, grip, 1.0, Vector3(0.05, 0.0, 0.03) * drift(t, 2.1, HOLD_LOOP))
		out.append(p)
	return out


## --- The hatch's button (v0.132) -----------------------------------------------
## Their leader shuts her hatch. Casper, of an arm laid on the button over a
## man standing still: "The hand pressing the button needs to be smoothed out,
## just dont raise and then extend and press, do it at the same time to be
## more natural, and his body doesnt need to seem so stiff throughout it".
## So it is one move of all of him. His eyes are on the button first; his
## weight goes onto the boot nearer it and into it, his left shoulder with it;
## his hand comes up off his side and out to it in one arc, turning flat as it
## goes (half a second of it: a man's reach, not a jab), is on it at 0.6 s,
## in with it by 0.68, and off as he looks
## round to his left to see her hatch come up. 2.3 s. The button is at the
## note "button" from where he stands (his own space); "press" is the moment
## it is in.
const BUTTON := Vector3(0.17, 1.33, 0.46)

func press_hatch() -> Array:
	notes["button"] = BUTTON
	notes["press"] = 0.64
	var out := []
	for j in int(2.3 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		# ---- his body: into it ahead of his hand, and round to the hatch after
		var into := on([[0.0, 0.0], [0.5, 1.0], [0.74, 1.08], [1.08, 0.7], [1.78, 0.25], [2.3, 0.2]], t)
		var to_hatch := on([[0.7, 0.0], [1.43, 1.0], [2.3, 0.92]], t)
		p[-1] += (left * (0.028 * into + 0.012 * to_hatch) + fore * 0.04 * into - up * (0.006 + 0.012 * into)) * m
		turn(p, "Pelvis", 2.0 * into, -3.0 * into + 7.0 * to_hatch, 1.8 * into)
		turn(p, "Spine", 0.0, 0.0, -1.2 * into)
		_plant(p, STAND, t)
		bend(p, 7.5 * into - 2.0 * to_hatch, -8.0 * into * (1.0 - to_hatch) + 13.0 * to_hatch, 2.0 * into)
		var reach := on([[0.05, 0.0], [0.58, 1.0], [0.8, 1.0], [1.33, 0.0]], t)
		turn(p, "L_Clavicle", 0.0, -7.0 * reach, -2.0 * reach)
		look(p, on([[0.0, 0.0], [0.3, 17.0], [0.68, 19.0], [1.13, 3.0], [2.3, 2.0]], t),
			on([[0.0, 0.0], [0.3, 14.0], [0.7, 12.0], [1.18, 52.0], [1.88, 48.0], [2.3, 50.0]], t) - (13.0 * to_hatch - 8.0 * into * (1.0 - to_hatch)) * 0.6,
			on([[0.0, 0.0], [0.45, 2.0], [1.18, -3.0], [2.3, -2.0]], t))
		# ---- his hand
		var low := spot_of(p, "L_Hand") + Vector3(0.0, -0.065, 0.0)
		var pressed := on([[0.58, 0.0], [0.68, 1.0], [0.76, 1.0], [0.88, 0.0]], t)
		var on_it := BUTTON + Vector3(0.0, 0.0, 0.01 * pressed)
		var u := on([[0.04, 0.0], [0.6, 1.0]], t)
		var by := Vector3(0.27, 1.0, 0.3)
		var to := low.lerp(by, u).lerp(by.lerp(on_it, u), u)
		# ... and off it and down again, a lazier way than it came
		var d := on([[0.84, 0.0], [1.63, 1.0]], t)
		var by2 := Vector3(0.25, 1.04, 0.22)
		to = to.lerp(by2, d).lerp(by2.lerp(low, d), d)
		var flat := Vector3(-0.2, 0.93, 0.32).normalized()
		var along := Vector3(0.0, -1.0, 0.1).slerp(Vector3(-0.1, 0.1, 1.0).normalized(), minf(u * 1.7, 1.0)).slerp(flat, smoothstep(0.4, 1.0, u))
		along = along.slerp(Vector3(-0.05, -0.2, 1.0).normalized(), minf(d * 2.0, 1.0)).slerp(Vector3(0.0, -1.0, 0.1), smoothstep(0.4, 1.0, d))
		var palm := Vector3(-0.85, 0.0, -0.1).slerp(Vector3(-0.45, -0.75, 0.3), minf(u * 1.7, 1.0)).slerp(Vector3(0.0, -0.33, 0.95), smoothstep(0.35, 1.0, u))
		palm = palm.slerp(Vector3(-0.6, -0.7, 0.2), minf(d * 2.0, 1.0)).slerp(Vector3(-0.85, 0.0, -0.1), smoothstep(0.4, 1.0, d))
		var elbow := elbow_of(p, "L_").lerp(Vector3(0.7, -0.68, -0.2), smoothstep(0.1, 0.7, u) * (1.0 - smoothstep(0.3, 1.0, d)))
		var curl := curls(curls(EASY, [0.3, 0.1, 0.1, 0.13, 0.18], smoothstep(0.25, 0.9, u)), EASY, smoothstep(0.1, 0.8, d))
		hand(p, "L_", to, along, palm, elbow, curl, on([[0.02, 0.0], [0.2, 1.0]], t) * (1.0 - on([[1.38, 0.0], [1.73, 1.0]], t)))
		out.append(p)
	return out


## His boots stay where the clip has them, whatever was done to his hips.
func _plant(p: Dictionary, clip: String, t: float) -> void:
	var was := pose_of(clip, t)
	for s in ["L_", "R_"]:
		var st: Array = b._stand(was)
		var foot: Vector3 = st[0][bone(s + "Foot")]
		var turned: Quaternion = st[1][bone(s + "Foot")]
		_step(p, s, foot, turned, st[0][bone(s + "Calf")] - st[0][bone(s + "Thigh")])


## His ankle at a place, his boot turned so, his knee out towards `knee`.
func _step(p: Dictionary, s: String, foot: Vector3, turned: Quaternion, knee: Vector3) -> void:
	var hip := place(p, s + "Thigh")
	var a: float = b._at(VB + s + "Thigh").distance_to(b._at(VB + s + "Calf"))
	var c: float = b._at(VB + s + "Calf").distance_to(b._at(VB + s + "Foot"))
	var d := foot - hip
	var far := clampf(d.length(), absf(a - c) + 0.01, (a + c) * 0.9995)
	d = d.normalized()
	var out := (knee - d * knee.dot(d))
	out = out.normalized() if out.length() > 0.001 else fore
	var cosine := (a * a + far * far - c * c) / (2.0 * a * far)
	aim(p, s + "Thigh", s + "Calf", hip + d * a * cosine + out * a * sqrt(maxf(0.0, 1.0 - cosine * cosine)))
	aim(p, s + "Calf", s + "Foot", hip + d * far)
	var i := bone(s + "Foot")
	var rot: Array = b._stand(p)[1]
	p[i] = ((rot[b._parent[i]] as Quaternion).inverse() * turned).normalized()


## --- "Go, go, go!" ---------------------------------------------------------------

## Their leader by her door, sending them in with his left hand. Casper, of
## five goes at it. An arm posed on a man standing still: "his lower half does
## not move in the slightest ... his elbow bends but his arm doesnt". A
## recording of a man waving traffic through: "keeps his fingers and hand in
## the same position while his body moves the entire time ... swinging his
## whole arm around rather than just directing, he does a little kick with his
## legs as well". Five jabs in under four seconds: "does too much pointing
## there, slow it down you dont need him to be so vicious with it, and his
## body leans into it too much, I want him to look natural and less like his
## hand is guiding his body, but I dont want his legs to stand up stiff as
## well, find a balance". A soft point from the elbow, drawn back before his
## chest and put out again: "still doing this weird thing with his arm, I want
## it so that he raises his arm up, his fingers outstretch to be flat and he
## brings it straight out, at the gunship and then puts his arm and fingers
## back to a natural position, his other arm with the rifle can be put over
## his shoulder like hes resting the blaster there".
## So it is one plain signal, the same one each time round: his hand comes up
## beside his helmet, opening flat as it comes, its edge to her door; goes
## straight out at the door until his arm is straight, and is held there; and
## comes down to hang at his side as it hung, his fingers easy again. His
## body does one slow thing of its own in that time, not one for each of his
## hand's: his weight settles onto the leg nearer the door a little before
## his hand goes up, stays there, and goes back as it comes down, and his
## chest is a few degrees round to the door for as long.
## His rifle (direct_on) rests on his right shoulder the while, its grip in
## his right hand before his chest, the way a man carries one he will not
## need for a minute: its top on his shoulder, his hand as it would hold it
## to fire, only with his elbow bent right up. (The other way up his forearm
## would have to turn half round.) direct_bare is the same with nothing in
## that hand: it hangs. direct_off takes the rifle down off his shoulder
## into the hand it hangs in as he runs (0.9 s; go on from its end).
## The door is DOOR degrees round to his left of the way he faces. "out": the
## moments his hand is out at the door; "held": [from, to] of the loop in
## which it is held out there, and "rest": in which it is coming down or is
## down (the loop's end and beginning are one stretch of it): the moments he
## can leave off (direct_off from the first, direct_off_low from the other);
## "gun": where his rifle lies.
const DOOR := 50.0
const GO_LOOP := 4.6
## When his hand starts up, is up, goes out, is out, starts down, is down.
const GO_T := [0.35, 1.08, 1.2, 1.68, 2.6, 3.55]
## His palm from his left shoulder, along the line to her door and above it:
## up beside his helmet, and out.
const GO_UP := Vector2(0.2, 0.235)
const GO_OUT := Vector2(0.59, -0.025)
## On his right shoulder: its grip, its barrel (up and back over it), its top
## (down onto the shoulder). His own space, as he stands (STAND at 2.0 s).
const ON_SHOULDER := [Vector3(-0.228, 1.452, 0.085), Vector3(0.05, 0.53, -0.85), Vector3(0.0, -0.85, -0.53)]
## ... and down in that hand at his side, as he will run with it (the rig's
## own hold there: DropOff.LOW_HAND from his shoulder, LOW_WAY).
const LOW_FROM_SHOULDER := Vector3(-0.01, -0.5, 0.17)
const LOW_WAY := Vector3(0.03, -0.82, 0.57)
const OFF_LONG := 0.95


func direct_on() -> Array:
	return _directing(true)


func direct_bare() -> Array:
	return _directing(false)


func _directing(armed: bool) -> Array:
	notes["out"] = [float(GO_T[3])]
	notes["rest"] = [float(GO_T[4]) + 0.3, GO_LOOP + float(GO_T[0])]
	notes["held"] = [float(GO_T[3]) + 0.1, float(GO_T[4]) + 0.05]
	notes["door"] = DOOR
	if armed:
		notes["free"] = 1.0e6
	var guns := []
	var out := []
	for j in int(GO_LOOP * FPS) + 1:
		var t := j / FPS
		var p := _directs_at(t, armed, guns)
		out.append(p)
	if armed:
		notes["gun"] = guns
	return out


## The moment of the idle he stands in that the loop is at, at `t`.
func _go_base(t: float) -> float:
	return 2.0 + 1.4 * (0.5 - 0.5 * cos(TAU * t / GO_LOOP))


func _directs_at(t: float, armed: bool, guns: Array) -> Dictionary:
	var d := Vector3(sin(deg_to_rad(DOOR)), 0.0, cos(deg_to_rad(DOOR)))
	var thumb_up := Vector3(-d.z, 0.0, d.x)
	var T := GO_T
	var base := _go_base(t)
	var p := pose_of(STAND, base)
	# How far his arm is from hanging (0-1), and from up beside his helmet out
	# to the door (0-1: a touch past it, and back, as a straightened arm does).
	var u := on([[T[0], 0.0], [T[0] + 0.5, 1.0], [T[4] + 0.3, 1.0], [T[5], 0.0]], t)
	var rise := on([[T[0], 0.0], [T[1], 1.0]], t)
	var g := on([[T[2], 0.0], [T[3], 1.02], [T[3] + 0.22, 1.0]], t)
	var fall := on([[T[4], 0.0], [T[5], 1.0]], t)
	var is_up := on([[T[0] + 0.1, 0.0], [T[1] - 0.1, 1.0], [T[4] + 0.15, 1.0], [T[5] - 0.2, 0.0]], t)
	# ---- his body: once in the loop, and ahead of his hand
	var weight := on([[0.0, 0.1], [T[0] + 0.45, 1.0], [T[3], 0.86], [T[4], 0.94], [T[5] + 0.3, -0.2], [GO_LOOP, 0.1]], t)
	var round_to := on([[0.0, 0.1], [T[0] + 0.55, 0.7], [T[3] + 0.1, 1.0], [T[4], 0.95], [T[5] + 0.2, 0.0], [GO_LOOP, 0.1]], t)
	p[-1] += (left * 0.04 * weight + fore * 0.006 * round_to - up * (0.008 + 0.013 * absf(weight))) * m
	# (the hip over the leg he stands on is the higher one)
	turn(p, "Pelvis", 0.0, 4.0 * round_to, 2.6 * weight)
	turn(p, "Spine", 0.0, 0.0, -1.8 * weight)
	_plant(p, STAND, base)
	bend(p, 0.5 + 1.2 * round_to, 2.0 + 5.5 * round_to, 1.0 * round_to)
	turn(p, "L_Clavicle", 0.0, -2.0 * is_up, -3.0 * is_up * (1.0 - 0.4 * g))
	# His eyes: on the man coming (the scene turns his head to him), to her
	# door as his hand goes out at it, and back to them before it is down.
	look(p, on([[0.0, 2.0], [T[1], 3.0], [T[3], 4.0], [T[5], 2.0], [GO_LOOP, 2.0]], t),
		on([[0.0, 2.0], [T[1] - 0.2, 4.0], [T[3] - 0.1, 26.0], [T[3] + 0.5, 24.0], [T[4] + 0.2, 3.0], [GO_LOOP, 2.0]], t) - (2.0 + 5.5 * round_to) * 0.6,
		on([[0.0, 0.0], [T[3], 2.0], [T[4] + 0.2, 0.0], [GO_LOOP, 0.0]], t))
	# ---- his rifle on his other shoulder (before his left arm: it is in
	# his chest's space, and his chest is where it will be)
	if armed:
		var x := carried(p, lies(ON_SHOULDER), STAND)
		x.origin.y += 0.004 * drift(t, 0.4, GO_LOOP)
		_grip_raked(p, x, 1.0)
		guns.append(x)
	# ---- his left hand
	var sh := spot_of(p, "L_UpperArm")
	var low := spot_of(p, "L_Hand") + Vector3(0.01, -0.07, 0.02)
	var top := sh + d * GO_UP.x + Vector3(0.0, GO_UP.y, 0.0)
	# (held out, a hand gives a little: it is not on a rail)
	var far := sh + d * (GO_OUT.x - 0.012 * on([[T[3] + 0.2, 0.0], [T[4], 1.0]], t)) + Vector3(0.0, GO_OUT.y - 0.012 * on([[T[3] + 0.2, 0.0], [T[4], 1.0]], t), 0.0)
	# Up: forward of him and up past his shoulder, his elbow leading.
	var by_up := sh + d * 0.34 + Vector3(0.0, -0.24, 0.0)
	var to := low.lerp(by_up, rise).lerp(by_up.lerp(top, rise), rise)
	# Out: straight, but for the little rise a hand makes on its way.
	to = to.lerp(far, g) + Vector3(0.0, 0.02 * sin(PI * clampf(g, 0.0, 1.0)), 0.0)
	# Down: his arm swings down from his shoulder, and gives at the elbow.
	var by_down := sh + d * 0.47 + Vector3(0.0, -0.4, 0.0)
	to = to.lerp(by_down, fall).lerp(by_down.lerp(low, fall), fall)
	var a_up := (Vector3(0.0, 0.985, 0.0) + d * 0.12 + thumb_up * 0.06).normalized()
	var a_out := (d + Vector3(0.0, 0.05, 0.0)).normalized()
	var a_low := (Vector3(0.0, -0.9, 0.0) + d * 0.35).normalized()
	var along := a_low.slerp(a_up, smoothstep(0.15, 0.95, rise)).slerp(a_out, clampf(g, 0.0, 1.0)).slerp(a_low, smoothstep(0.2, 1.0, fall))
	# (the edge of his hand to her door all the way: his thumb is uppermost
	# as it is out)
	var palm_out := (thumb_up * 0.97 + Vector3(0.0, -0.24, 0.0)).normalized()
	var palm := thumb_up.slerp(palm_out, clampf(g, 0.0, 1.0))
	var e_up := (Vector3(0.0, -0.62, 0.0) + thumb_up * -0.62 + d * 0.3).normalized()
	var e_out := (Vector3(0.0, -0.9, 0.0) + thumb_up * -0.4).normalized()
	var elbow := Vector3(0.3, -0.5, -0.8).normalized().slerp(e_up, rise).slerp(e_out, clampf(g, 0.0, 1.0)).slerp(Vector3(0.3, -0.5, -0.8).normalized(), fall)
	# His fingers: flat by the time it is up, and easy again on its way down.
	var flat := on([[T[0] + 0.15, 0.0], [T[1] - 0.05, 1.0], [T[4] + 0.1, 1.0], [T[5] - 0.25, 0.0]], t)
	hand(p, "L_", to, along, palm, elbow, curls(EASY, KNIFE, flat), u)
	# His hand goes with his forearm, the way a flat hand does: up beside his
	# helmet his fingers are straight up, and they come over to her door only
	# as his arm goes out to it, in one line with it when it is out. (Casper,
	# Dec 24: "hand seems to be always pointed at the direction instead of
	# initially pointed up and then moving sideways as he extends his arm ...
	# his hand is just ever so slightly pointing too much down and its
	# slightly clipping through his armour": it was turned to the door on its
	# own, ahead of his arm, and a touch below the line of it once out.)
	var with_arm := smoothstep(0.55, 1.0, rise) * (1.0 - smoothstep(0.1, 0.7, fall))
	if with_arm > 0.0:
		for i in 3:
			var arm := (spot_of(p, "L_Hand") - spot_of(p, "L_Forearm")).normalized()
			# (a touch more upright than his forearm until it is out: his
			# fingers are the last of him to come over)
			var his := arm.slerp(Vector3.UP, 0.22 * (1.0 - clampf(g, 0.0, 1.0)) * (1.0 - fall)).normalized()
			hand(p, "L_", to, along.slerp(his, with_arm).normalized(), palm, elbow, curls(EASY, KNIFE, flat), u)
	return p


## His right hand on the grip of a rifle that lies back over his shoulder
## (`over` 1) or hangs in it at his side (0). Over his shoulder his fist is
## not as it is to fire: the grip lies deeper across his palm, his wrist
## less bent (it rests there, he does not aim it).
func _grip_raked(p: Dictionary, x: Transform3D, over: float) -> void:
	var fingers := Vector3(0.0, -lerpf(0.3, 0.56, over), -lerpf(0.954, 0.83, over)).normalized()
	# (Over his shoulder his elbow is down and a little out to his side, not
	# forward under his hand: the butt of it comes down before his chest
	# there, and his forearm was in it.
	# Casper, Dec 24: "Sois forearm at the end clips into the butt of his rifle".)
	var elbow := Vector3(-0.3, -0.4, -0.85).lerp(Vector3(-0.62, -0.75, 0.22), over)
	hand(p, "R_", x.origin, x.basis * fingers, -x.basis.x, elbow, ON_GRIP)


## Off his shoulder with it, and he is ready to go: his rifle up off his
## shoulder, over forward and down into the hand at his side, muzzle to the
## deck ahead of him; his eyes go to her door. direct_off goes on from the
## loop with his left hand held out (any moment of that): it comes down as
## the loop has it come down, his rifle with it. direct_off_low goes on from
## the loop's rest, his left hand down already. OFF_LONG seconds each; go on
## from the end.
func direct_off() -> Array:
	return _direct_off(float(GO_T[4]))


func direct_off_low() -> Array:
	return _direct_off(GO_LOOP)


func _direct_off(from: float) -> Array:
	notes["free"] = OFF_LONG - 0.1
	var guns := []
	var out := []
	for j in int(OFF_LONG * FPS) + 1:
		var t := j / FPS
		var none := []
		var p := _directs_at(from + t, false, none)
		var k := on([[0.0, 0.0], [OFF_LONG - 0.06, 1.0]], t)
		look(p, 1.0 * k, 18.0 * on([[0.15, 0.0], [0.75, 1.0]], t))
		var a := carried(p, lies(ON_SHOULDER), STAND)
		var c := Transform3D(Basis.looking_at(LOW_WAY, Vector3.UP), spot_of(p, "R_UpperArm") + LOW_FROM_SHOULDER)
		# (by way of upright before his shoulder: over the top and forward,
		# the way his elbow opens, and it does not sweep the men coming)
		var by := Transform3D(Basis.looking_at(Vector3(0.0, 0.954, 0.3), Vector3(0.0, 0.3, -0.954)), Vector3(-0.26, 1.2, 0.33))
		var x := round_by(a, by, c, k)
		_grip_raked(p, x, 1.0 - smoothstep(0.0, 0.6, k))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## --- Off at a run -----------------------------------------------------------------

## Their leader goes himself. (Casper, Dec 24, of the run he had, a clip slid
## along a line from a stand: "he runs like a little bitch ... it feels like
## hes not using any of the animations we had, plus he pulls his gun down
## really slowly before he begins moving ... as he starts running he puts
## his gun down. Also at the beginning of his run his legs clip", "his
## blaster seems to be attached to something and is in a fixed position
## rather than moving with him".) His legs and hips are a man's who breaks
## from a stand into a run (CMU 104_54: "run_off" in tools/bake_free.gd): his
## weight goes forward, his left boot steps out, and two strides on he is at
## three metres a second. On top of that, here:
##   - he turns as he goes. The recording runs straight; he stands half
##     turned away from her door. His first step opens him to it (RUN_PIVOT,
##     while his right boot is the one on the deck) and he comes on round as
##     he gets up to his pace (RUN_ARC): the way he goes (the note "root") is
##     bent, and his boots stay where they tread ("stands": when each is
##     down, [from, to] seconds, so that whoever plays it can hold them);
##   - his head goes first, his eyes where he is going before his hips are;
##   - his rifle comes down off his shoulder as he pushes off, over forward
##     and into both his hands low across him, where he runs with it ("gun").
##     His left hand comes in under its barrel from wherever it was: held out
##     at her door (run_off) or down at his side (run_off_low).
## It goes on from direct_on at any moment of its "held" (run_off) or "rest"
## (run_off_low), and ends as board/leap_2 begins, his left boot coming down.
const RUN_PIVOT := [40.0, 0.1, 0.56]
const RUN_ARC := 41.0
const LEAP_ON := "board/leap_2"


func run_off(poses: Array, root: PackedFloat32Array) -> void:
	_runs_off(poses, root, float(GO_T[4]))


func run_off_low(poses: Array, root: PackedFloat32Array) -> void:
	_runs_off(poses, root, GO_LOOP)


func _runs_off(poses: Array, root: PackedFloat32Array, from: float) -> void:
	var n := poses.size()
	var long := (n - 1) / FPS
	# ---- when each boot stands, as the recording went (before it is bent)
	var stands := {}
	for s in ["L_", "R_"]:
		var places := []
		for j in n:
			var toe: Vector3 = spot_of(poses[j], s + "Toe0")
			var a := root[j * 4 + 2]
			places.append(Vector3(toe.x * cos(a) + toe.z * sin(a) + root[j * 4], toe.y + root[j * 4 + 3], toe.z * cos(a) - toe.x * sin(a) + root[j * 4 + 1]))
		var low := 1.0e9
		for v in places:
			low = minf(low, (v as Vector3).y)
		var spans := []
		var since := -1
		for j in n:
			var v: Vector3 = places[j]
			var speed := ((places[mini(j + 1, n - 1)] as Vector3) - (places[maxi(j - 1, 0)] as Vector3)).length() * FPS / float(mini(j + 1, n - 1) - maxi(j - 1, 0))
			var down := v.y < low + 0.05 and speed < 0.7
			if down and since < 0:
				since = j
			if since >= 0 and (not down or j == n - 1):
				var till := (j if down else j - 1) / FPS
				# (one stance, if it was let go of for a frame or two in the middle)
				if not spans.is_empty() and since / FPS - float(spans[-1][1]) < 0.14:
					spans[-1][1] = till
				else:
					spans.append([since / FPS, till])
				since = -1
		stands[s.left(1).to_lower()] = spans
	notes["stands"] = stands
	# ---- the way he goes, bent round to her door
	var turns := PackedFloat32Array()
	for j in n:
		var t := j / FPS
		turns.append(deg_to_rad(float(RUN_PIVOT[0]) * on([[RUN_PIVOT[1], 0.0], [RUN_PIVOT[2], 1.0]], t) + RUN_ARC * on([[float(RUN_PIVOT[2]) - 0.06, 0.0], [long, 1.0]], t)))
	var went := [Vector2(root[0], root[1])]
	for j in range(1, n):
		var step := Vector2(root[j * 4] - root[j * 4 - 4], root[j * 4 + 1] - root[j * 4 - 3])
		var a := 0.5 * (turns[j] + turns[j - 1])
		went.append((went[j - 1] as Vector2) + Vector2(step.x * cos(a) + step.y * sin(a), step.y * cos(a) - step.x * sin(a)))
	for j in n:
		root[j * 4] = (went[j] as Vector2).x
		root[j * 4 + 1] = (went[j] as Vector2).y
		root[j * 4 + 2] += turns[j]
	notes["pace"] = snappedf(((went[n - 1] as Vector2) - (went[n - 6] as Vector2)).length() / (5.0 / FPS), 0.01)
	# ---- himself
	var leap := pose_of(LEAP_ON, 0.0)
	var guns := []
	for j in n:
		var t := j / FPS
		var p: Dictionary = poses[j]
		var none := []
		var as_was := []
		var q := _directs_at(from + t, false, none)         # as he stood, his left hand going on as it was
		var armed := _directs_at(from + t, true, as_was)     # ... and with his rifle on his shoulder
		# His back: from how he stood into the lean of the run he is getting
		# into, no further (the recording's man had empty hands and threw
		# himself at it).
		var back := q.duplicate()
		stood(back, leap, on([[0.12, 0.0], [0.8, 1.0]], t))
		stood(p, back, 0.85)
		# (where he will be heading four tenths of a second on)
		var lead := clampf(rad_to_deg(turns[mini(j + 12, n - 1)] - turns[j]), 0.0, 42.0) * smoothstep(0.0, 0.18, t)
		look(p, -4.0 * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.5, 0.9, t)), 0.85 * lead)
		# (and he leans into the bend as he comes round it at a run)
		var leans := 9.0 * on([[float(RUN_PIVOT[2]) - 0.1, 0.0], [long - 0.22, 1.0], [long, 0.75]], t)
		turn(p, "Pelvis", 0.0, 0.0, 0.5 * leans)
		bend(p, 0.0, 0.22 * lead, 0.5 * leans)
		# ---- his rifle: up off his shoulder, over forward, down across him
		arms_from(p, q)
		var k := on([[0.03, 0.0], [0.62, 1.0]], t)
		var a := carried(p, lies(ON_SHOULDER), STAND)
		var by := carried(p, Transform3D(Basis.looking_at(Vector3(0.12, 0.95, 0.28), Vector3(0.0, 0.3, -0.954)), Vector3(-0.23, 1.27, 0.36)), STAND)
		var c := carried(p, lies(AT_A_RUN), SPRINT)
		var x := round_by(a, by, c, k)
		var over := 1.0 - smoothstep(0.0, 0.55, k)
		var fingers := Vector3(0.0, -lerpf(0.3, 0.56, over), -lerpf(0.954, 0.83, over)).normalized()
		hand(p, "R_", x.origin, x.basis * fingers, -x.basis.x, CARRY_ELBOW.lerp(Vector3(-0.62, -0.75, 0.22), over), ON_GRIP)
		# ---- his left hand in under its barrel as it comes down to him
		fore_end(p, x, on([[0.16, 0.0], [0.6, 1.0]], t))
		# ---- out into the leap
		var home := smoothstep(long - 0.2, long, t)
		_arms_home(p, leap, home)
		stood(p, leap, home)
		# ---- in from how he stood
		var into := smoothstep(0.0, 0.25, t)
		mixed(p, _moved(armed, p), 1.0 - into)
		guns.append((as_was[0] as Transform3D).interpolate_with(x, into))
	notes["gun"] = guns
	notes["free"] = long - 0.32
	notes["from"] = from
	print("  run_off from %.2f: %.2f s, ends %.2f m to his left, %.2f m ahead, turned %.0f, at %.2f m/s; stands %s" % [from, long, root[n * 4 - 4], root[n * 4 - 3], rad_to_deg(root[n * 4 - 2]), float(notes.pace), str(stands)])


## --- His helmet ---------------------------------------------------------------

## Both hands, from before his belt up over his head and down onto it: a look
## at it first, his head bowed into it, a push and a small twist until it sits,
## his hands off it and down. 2.9 s; it is on from 1.42.
## The note "helmet" is where the helmet is and how it is turned at every
## 1/30 s, for a man 1.8 m tall, in his own space: the place of its middle
## and its turn from level. (Scenes read it through CineMoves.helmet.)
const SQUARE := Vector3(0.107, 0.0125, -0.019)      # ... and the grey square on its left side, from its middle
const HAT := Vector3(0.0, 0.09, 0.006)       # its middle from his head bone; it is 23 cm wide


func helmet_on() -> Array:
	var on_at := 1.42
	notes["on"] = on_at
	notes["off_hands"] = 1.86
	var moves := []
	var out := []
	for j in int(2.9 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		bend(p, on([[0.0, 5.0], [0.45, 4.0], [0.95, -5.0], [1.4, 4.0], [1.62, 5.0], [2.3, -2.0], [2.9, 0.0]], t), on([[1.5, 0.0], [1.68, 2.5], [1.85, -1.5], [2.2, 0.0]], t))
		look(p, on([[0.0, 26.0], [0.4, 24.0], [0.98, 13.0], [1.3, 17.0], [1.55, 15.0], [2.1, -6.0], [2.9, 0.0]], t), on([[1.5, 0.0], [1.66, -5.0], [1.8, 4.0], [2.0, 0.0]], t))
		# How his head is, as the thing sits on it.
		var st: Array = b._stand(p)
		var h: Quaternion = (st[1][bone("Head1")] as Quaternion) * b._rest_w[bone("Head1")].inverse()
		var sits: Vector3 = spot_of(p, "Head1") + _own(h * way(HAT))
		var down := on([[0.98, 0.0], [on_at, 1.0]], t)
		var at := path([[0.0, Vector3(0.0, 1.16, 0.40)], [0.3, Vector3(0.0, 1.17, 0.39)], [0.98, Vector3(0.0, 1.965, 0.15)]], t)
		# (up in front of him and over, not through his chin)
		at.z += 0.13 * sin(PI * on([[0.3, 0.0], [0.98, 1.0]], t))
		at = at.lerp(sits, down)
		at.y -= 0.006 * on([[1.42, 0.0], [1.52, 1.0], [1.66, 0.0]], t)
		var tip := on([[0.0, 30.0], [0.3, 26.0], [0.75, -14.0], [0.98, -8.0]], t)
		var q := Quaternion(left, deg_to_rad(tip)).slerp(h, down)
		var off := on([[1.74, 0.0], [2.45, 1.0]], t)
		for side in ["L_", "R_"]:
			var me := 1.0 if side == "L_" else -1.0
			# Flat on its sides, under the ears: from below as he carries it,
			# up along them over his head.
			var high := on([[0.35, 0.0], [0.85, 1.0]], t)
			var to := at + _own(q * way(Vector3(me * 0.119, lerpf(-0.045, -0.03, high), lerpf(0.0, 0.0, high))))
			var along := _own(q * way(Vector3(-me * 0.06, 0.35, 0.94).lerp(Vector3(-me * 0.14, 0.9, 0.42), high)))
			var palm := _own(q * way(Vector3(-me, 0.0, 0.05)))
			var low := spot_of(p, side + "Hand") + Vector3(0.0, -0.075, 0.0)
			var by := Vector3(me * 0.27, 1.28, 0.34)
			var w := 1.0 - on([[2.2, 0.0], [2.75, 1.0]], t)
			to = to.lerp(by, off).lerp(by.lerp(low, off), off)
			along = along.lerp(Vector3(-me * 0.1, -0.2, 1.0), off)
			palm = palm.lerp(Vector3(-me * 0.9, -0.3, 0.0), off)
			hand(p, side, to, along, palm, Vector3(me * 0.8, -0.75, 0.12).lerp(elbow_of(pose_of(STAND, t), side), off), curls(ROUND_IT, EASY, off), w)
		out.append(p)
		moves.append([at, q])
	var xf := []
	for mv in moves:
		var bs := Basis(_quat_own(mv[1]))
		xf.append(Transform3D(bs, (mv[0] as Vector3)))
	notes["helmet"] = xf
	return out


## --- Seating his helmet (v0.132) -------------------------------------------------
## Casper, of a helmet put on in the shuttle: "Ditch the helmet being put on
## here, just cut to someone looking like theyre securing their helmet". He
## has it on. Both hands come up in front of him to its cheeks, his elbows
## down before his chest (not out, as a man's are who lifts one on); a push
## down into it and a small twist either way until it sits, his chin going
## down with the push; his right hand is off it first, his left gives it one
## more press and follows, and he looks up. 2.3 s; his hands are on it from
## "on" to "off".
func helmet_seat() -> Array:
	notes["on"] = 0.52
	notes["off"] = 1.5
	var out := []
	for j in int(2.3 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		var push := on([[0.52, 0.0], [0.68, 1.0], [0.9, 0.3], [1.04, 0.85], [1.3, 0.0]], t)
		var twist := on([[0.58, 0.0], [0.76, -6.5], [0.96, 5.0], [1.14, -1.5], [1.34, 0.0]], t)
		bend(p, on([[0.0, 0.0], [0.5, 4.0], [1.1, 3.0], [1.75, -1.0], [2.3, 0.0]], t), twist * 0.2)
		look(p, on([[0.0, 0.0], [0.45, 8.0], [0.68, 13.0], [0.9, 8.5], [1.04, 12.0], [1.45, 3.0], [1.9, -3.0], [2.3, 0.0]], t), twist,
			on([[0.6, 0.0], [0.78, 2.0], [0.98, -2.0], [1.2, 0.0]], t))
		for side in ["R_", "L_"]:
			var me := 1.0 if side == "L_" else -1.0
			var late := 0.07 if side == "L_" else 0.0
			var u := on([[0.03 + late, 0.0], [0.48 + late, 1.0]], t)
			var d := on([[1.42, 0.0], [2.02, 1.0]], t) if side == "L_" else on([[1.12, 0.0], [1.74, 1.0]], t)
			# (how his head is now, with whatever was done to it)
			var st: Array = b._stand(p)
			var h: Quaternion = (st[1][bone("Head1")] as Quaternion) * b._rest_w[bone("Head1")].inverse()
			var mid: Vector3 = spot_of(p, "Head1") + _own(h * way(HAT))
			# Flat on its cheek under the ear piece, the heel of his hand by
			# its rim, his fingers up along it.
			var on_it := mid + _own(h * way(Vector3(me * SEAT_OUT, -0.068 - 0.007 * push, 0.042)))
			var along := _own(h * way(Vector3(-me * 0.10, 0.9, -0.16)))
			var palm := _own(h * way(Vector3(-me, 0.12, 0.1)))
			var low := spot_of(p, side + "Hand") + Vector3(0.0, -0.07, 0.0)
			var by := Vector3(me * 0.25, 1.2, 0.34)
			var to := low.lerp(by, u).lerp(by.lerp(on_it, u), u)
			var by2 := Vector3(me * 0.27, 1.22, 0.3)
			to = to.lerp(by2, d).lerp(by2.lerp(low, d), d)
			var a := Vector3(0.0, -1.0, 0.1).slerp(Vector3(-me * 0.1, 0.35, 0.93).normalized(), minf(u * 1.8, 1.0)).slerp(along.normalized(), smoothstep(0.4, 1.0, u))
			a = a.slerp(Vector3(-me * 0.1, -0.2, 1.0).normalized(), minf(d * 2.0, 1.0)).slerp(Vector3(0.0, -1.0, 0.1), smoothstep(0.4, 1.0, d))
			var pm := Vector3(-me * 0.85, 0.0, -0.1).slerp(palm, smoothstep(0.2, 1.0, u)).slerp(Vector3(-me * 0.85, 0.0, -0.1), smoothstep(0.2, 1.0, d))
			var elbow := elbow_of(p, side).lerp(Vector3(me * 0.3, -0.92, 0.25), smoothstep(0.1, 0.7, u) * (1.0 - smoothstep(0.3, 1.0, d)))
			var curl := curls(curls(EASY, ON_CHEEK, smoothstep(0.3, 0.9, u)), EASY, smoothstep(0.1, 0.8, d))
			hand(p, side, to, a, pm, elbow, curl, smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.75, 1.0, d)))
		out.append(p)
	return out


## (Casper, Dec 24: "He doesnt actually touch his helmet when he readjusts it,
## his hands his a little far out". They were at the width of its ear pieces,
## which its cheeks are narrower than, and half shut on air. From the front
## and from over him now: his palms lie on it, his fingers along it.)
const SEAT_OUT := 0.1          # the middle of his palm from the middle of his helmet, on its cheek
const ON_CHEEK := [0.3, 0.2, 0.22, 0.25, 0.3]


## A direction of the world in his own terms (x to his left, y up, z ahead).
func _own(v: Vector3) -> Vector3:
	return Vector3(v.dot(left), v.dot(up), v.dot(fore))


func _quat_own(q: Quaternion) -> Quaternion:
	var f := Basis(left, up, fore)
	return (f.inverse() * Basis(q) * f).get_rotation_quaternion()


## --- The comlink --------------------------------------------------------------

## Two fingers of his left hand to the side of his helmet, a word, and down:
## 2.6 s, his fingers on it from 0.48 to 1.75.
func comm_press() -> Array:
	notes["press"] = 0.48
	notes["off"] = 1.75
	var out := []
	for j in int(2.6 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(STAND, t)
		var u := on([[0.05, 0.0], [0.48, 1.0], [1.75, 1.0], [2.2, 0.0]], t)
		bend(p, 3.0 * u, 6.0 * u, 1.5 * u)
		look(p, on([[0.0, 0.0], [0.5, 9.0], [1.0, 4.0], [1.12, 8.0], [1.28, 3.0], [1.7, 3.0], [2.2, 0.0]], t), on([[0.0, 0.0], [0.45, 10.0], [1.0, -4.0], [1.7, -8.0], [2.4, 0.0]], t), 5.0 * u)
		_to_comlink(p, u, on([[0.48, 0.0], [0.56, 1.0], [0.68, 0.0]], t) + on([[1.62, 0.0], [1.7, 1.0], [1.8, 0.0]], t))
		out.append(p)
	return out


## The first two fingers of his left hand to the grey square high on the ear
## piece of his helmet (Casper: "his hand just doesnt meet the grey square on
## the side of his helmet"), `u` of the way there from where the pose has that
## hand; press: how far they push it in (0..1).
func _to_comlink(p: Dictionary, u: float, press := 0.0) -> void:
	if u <= 0.0:
		return
	var st: Array = b._stand(p)
	var h: Quaternion = (st[1][bone("Head1")] as Quaternion) * b._rest_w[bone("Head1")].inverse()
	var ear: Vector3 = spot_of(p, "Head1") + _own(h * way(HAT + SQUARE))
	var along := _own(h * way(Vector3(-0.50, 0.55, -0.46))).normalized()
	var out_from := _own(h * way(Vector3.RIGHT))
	var palm := Vector3(-0.45, -0.1, -0.85)
	var elbow := Vector3(0.75, -0.55, 0.45)
	# (his two fingertips are on it, so his palm is a hand's length off:
	# laid there once, measured, and put right)
	var there := ear - along * TIP
	for k in 3:
		var q := p.duplicate()
		hand(q, "L_", there, along, palm, elbow, TWO)
		there += ear + along * 0.014 + _own(h * way(Vector3.BACK)) * -0.009 + out_from * (0.004 - 0.006 * press) - tips(q, "L_")
	var low := spot_of(p, "L_Hand") + Vector3(0.0, -0.075, 0.0)
	var by := Vector3(0.30, 1.24, 0.36)
	var to := low.lerp(by, u).lerp(by.lerp(there, u), u)
	var way_in := Vector3(0.0, -1.0, 0.15).slerp(Vector3(-0.2, 0.2, 0.95).normalized(), minf(u * 2.0, 1.0)).slerp(along, smoothstep(0.45, 1.0, u))
	hand(p, "L_", to, way_in, Vector3(-0.9, 0.0, -0.1).lerp(palm, u), elbow_of(p, "L_").lerp(elbow, smoothstep(0.15, 0.8, u)), curls(EASY, TWO, smoothstep(0.2, 0.7, u)), smoothstep(0.0, 0.25, u))


## --- His rifle ----------------------------------------------------------------
## Where it is, is where its grip is and how it is turned (barrel, top), in his
## own space. The note "gun" of a clip is that at every 1/30 s for a man 1.8 m
## tall: CineMoves.rifle puts it there, since one hand alone doesn't say how a
## rifle lies.

const ARMED := "hub/rifle_idle"
## In both hands before him, as rifle_idle has it, muzzle to the deck.
const HELD := [Vector3(-0.10, 1.02, 0.26), Vector3(0.69, -0.63, 0.37), Vector3(0.49, 0.77, 0.40)]
## The same on the move: up by his right ribs, elbows out, muzzle low to his
## left and clear of his knees. (Casper on the first one, down at his belt:
## "I think his right arm is being pulled back and the rifle is too far down".)
const ON_THE_MOVE := [Vector3(-0.13, 1.17, 0.27), Vector3(0.82, -0.40, 0.40), Vector3(0.36, 0.88, 0.22)]
## ... and at a run, as loco/sprint_forward has it at its beginning.
const AT_A_RUN := [Vector3(-0.01, 0.85, 0.33), Vector3(0.92, -0.38, 0.13), Vector3(0.09, 0.52, 0.85)]
const CARRY_ELBOW := Vector3(-0.85, -0.6, -0.15)
## On the rack: barrel up, its side to him, as RoomDressing hangs them, when he
## stands 0.63 m from the board.
const RACK := [Vector3(-0.063, 1.386, 0.603), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)]
## On its way from there: before his chest, muzzle up, its top to him.
const BROUGHT := [Vector3(-0.15, 1.27, 0.37), Vector3(0.30, 0.94, 0.02), Vector3(0.0, 0.02, -1.0)]
const GRIP_FINGERS := Vector3(0.0, -0.3, -0.954)          # (TrooperRig's own)
const ON_GRIP := [0.9, 0.78, 0.92, 1.0, 1.0]
const UNDER := Vector3(-0.012, 0.026, -0.25)              # his other palm from its grip: up to the barrel from under it
const ON_FORE := [0.55, 0.8, 0.85, 0.9, 0.95]
const ROUND_IT := [0.4, 0.38, 0.41, 0.46, 0.52]      # (a helmet between his hands)
const REACHING := [0.1, 0.1, 0.12, 0.16, 0.2]
## ... and open to take a bar over him: not a flat blade of a hand, each
## finger a little more bent than the one before it.
const TO_BAR := [0.16, 0.13, 0.2, 0.28, 0.36]


static func lies(v: Array) -> Transform3D:
	return Transform3D(Basis.looking_at(v[1], v[2]), v[0])


## His chest: where it is and how it is turned from the way it stands at rest.
func chest(p: Dictionary) -> Transform3D:
	var i := bone("Spine2")
	var q: Quaternion = (b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()
	return Transform3D(Basis(_quat_own(q)), spot_of(p, "Spine2"))


## A place before his chest, given for how he stands with it (ARMED), as his
## chest is now.
func carried(p: Dictionary, x: Transform3D, clip := ARMED) -> Transform3D:
	return chest(p) * chest(pose_of(clip, 0.0)).affine_inverse() * x


## His back, neck and head stood as another pose has them (in the world, not
## bone on bone), `w` of the way: how far he leans and turns.
func stood(p: Dictionary, q: Dictionary, w: float, parts := ["Spine", "Spine1", "Spine2", "Spine4", "Neck1", "Head1"]) -> void:
	var there: Array = b._stand(q)[1]
	for nm in parts:
		var i := bone(nm)
		if i == -1:
			continue
		var now: Quaternion = b._stand(p)[1][i]
		spin(p, nm, now.slerp(there[i], w) * now.inverse())


## A man with a rifle in both hands does not swing his shoulders as he walks:
## some of it taken out, his head left where it looks.
func steady(p: Dictionary, w: float) -> void:
	var ahead := chest(p).basis.z
	var yaw := rad_to_deg(atan2(ahead.x, ahead.z))
	bend(p, 0.0, -w * yaw)
	look(p, 0.0, w * yaw)


## From a to c, round by way of `by`.
static func round_by(a: Transform3D, by: Transform3D, c: Transform3D, k: float) -> Transform3D:
	return a.interpolate_with(by, k).interpolate_with(by.interpolate_with(c, k), k)


## His right hand on its grip.
func grip(p: Dictionary, x: Transform3D, w: float, curl: Array = ON_GRIP, elbow := Vector3(-0.55, -0.9, -0.5)) -> void:
	hand(p, "R_", x.origin, x.basis * GRIP_FINGERS, -x.basis.x, elbow, curl, w)


## His left under its barrel.
func fore_end(p: Dictionary, x: Transform3D, w: float, curl: Array = ON_FORE) -> void:
	var g := x.basis
	hand(p, "L_", x.origin + g * UNDER, (g.x - g.z * 0.35).normalized(), g.y, Vector3(0.8, -0.8, -0.1), curl, w)


## His arms as another clip has them.
func arms_from(p: Dictionary, q: Dictionary, sides := ["L_", "R_"]) -> void:
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i)
		for s in sides:
			for part in ["Clavicle", "UpperArm", "Forearm", "Hand", "Finger"]:
				if nm.begins_with(VB + s + part):
					p[i] = q[i]


## Off the wall and away, 1.5 s: his weight goes in with the hand, he has the
## grip at 0.30, tears it off its peg, and his other hand catches it at 0.74,
## his eyes already on where he is going (his left). Go on from it any time
## after 1.0. It ends in rifle_idle but for his head.
func rack_grab() -> Array:
	notes["grab"] = 0.30
	notes["both"] = 0.74
	notes["free"] = 1.0              # both hands say where it is from here on
	notes["rack"] = lies(RACK)
	var out := []
	var guns := []
	for j in int(1.5 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(ARMED, t)
		var as_is := pose_of(ARMED, t)
		var side := pose_of(STAND, t)
		arms_from(p, side)
		# In on his front foot, and back off it with the thing in his hand.
		var into := on([[-0.12, 0.0], [0.27, 1.0], [0.29, 1.0], [0.56, -0.45], [1.1, 0.0]], t)
		p[-1] += (fore * 0.085 * into - up * (0.035 * absf(into) + 0.02 * on([[0.6, 0.0], [0.8, 1.0], [1.15, 0.0]], t)) + left * 0.02 * into) * m
		turn(p, "Pelvis", 0.0, 10.0 * into)
		var twist := on([[-0.1, 6.0], [0.27, 24.0], [0.29, 24.0], [0.54, -16.0], [0.76, -10.0], [1.2, 9.0], [1.5, 8.0]], t)
		var lean := on([[-0.1, 5.0], [0.27, 12.0], [0.3, 12.0], [0.55, -5.0], [0.8, 7.0], [1.3, 2.0], [1.5, 1.0]], t)
		bend(p, lean, twist, on([[0.0, 0.0], [0.28, -4.0], [0.6, 3.0], [1.1, 0.0]], t))
		_plant(p, ARMED, t)
		var face := on([[0.0, 4.0], [0.34, 6.0], [0.48, 4.0], [0.86, 42.0], [1.5, 38.0]], t)
		look(p, on([[0.0, -3.0], [0.3, -2.0], [0.5, 10.0], [0.8, 1.0], [1.5, 0.0]], t) - 0.8 * lean, face - twist - 10.0 * into, -0.04 * twist)
		# The rifle: off its peg toward him, round before his chest, down into
		# both hands with a drop that he catches.
		var held := carried(p, lies(HELD))
		held.origin.y -= 0.03 * on([[0.7, 0.0], [0.88, 1.0], [1.12, 0.0]], t)
		# (torn off: it's away at once, and only the end of it is soft)
		var s := clampf((t - 0.29) / 0.62, 0.0, 1.0)
		var k := lerpf(on([[0.0, 0.0], [1.0, 1.0]], s), 1.0 - (1.0 - s) * (1.0 - s), 0.6)
		var x := round_by(lies(RACK), carried(p, lies(BROUGHT)), held, k)
		x.origin += Vector3(0.0, 0.05, -0.02) * on([[0.28, 0.0], [0.35, 1.0], [0.58, 0.0]], t)
		# His right hand: up from his side, open, onto the grip, shut.
		var u := on([[0.0, 0.0], [0.28, 1.0]], t)
		var low := spot_of(p, "R_Hand") + Vector3(0.0, -0.07, 0.03)
		var by := Vector3(-0.24, 1.14, 0.42)
		var g := x.basis
		var to := low.lerp(by, u).lerp(by.lerp(x.origin - g.z * 0.0, u), u)
		var along := Vector3(0.0, -1.0, 0.25).normalized().slerp(Vector3(0.0, 0.35, 0.94), minf(1.6 * u, 1.0)).slerp((g * GRIP_FINGERS).normalized(), smoothstep(0.5, 1.0, u))
		var palm := Vector3(1.0, 0.0, 0.1).lerp(-g.x, u)
		hand(p, "R_", to, along, palm, elbow_of(side, "R_").lerp(Vector3(-0.6, -0.8, -0.35), smoothstep(0.1, 0.8, u)), curls(REACHING, ON_GRIP, on([[0.2, 0.0], [0.29, 1.0]], t)), smoothstep(0.0, 0.12, t))
		# His left swings out of the way, and up under it as it comes round.
		var c := on([[0.36, 0.0], [0.74, 1.0]], t)
		var back := spot_of(p, "L_Hand") + Vector3(0.0, -0.07, 0.03)
		var out_there := Vector3(0.30, 0.95, 0.38)
		var fg := x.origin + g * UNDER
		var lt := back.lerp(out_there, c).lerp(out_there.lerp(fg, c), c)
		var la := Vector3(0.0, -1.0, 0.25).normalized().slerp(Vector3(-0.3, 0.1, 0.95).normalized(), minf(1.6 * c, 1.0)).slerp((g.x - g.z * 0.35).normalized(), smoothstep(0.45, 1.0, c))
		var lp := Vector3(-1.0, 0.0, 0.1).lerp(g.y, c)
		hand(p, "L_", lt, la, lp, elbow_of(side, "L_").lerp(Vector3(0.8, -0.8, -0.1), smoothstep(0.1, 0.8, c)), curls(REACHING, ON_FORE, on([[0.68, 0.0], [0.78, 1.0]], t)), smoothstep(0.3, 0.42, t))
		rolled(p, "L_", lerp_angle(roll_of(side, "L_"), roll_of(as_is, "L_"), c))
		_arms_home(p, as_is, on([[0.95, 0.0], [1.3, 1.0]], t))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## How far his hand is turned against his forearm, round the forearm (radians).
func roll_of(p: Dictionary, side: String) -> float:
	var k := bone(side + "Hand")
	var n: Vector3 = (b._sk.get_bone_rest(k) as Transform3D).origin.normalized()
	var l: Quaternion = p[k]
	return wrapf(2.0 * atan2(Vector3(l.x, l.y, l.z).dot(n), l.w), -PI, PI)


## His forearm rolled until that is `to`; his hand stays as it is. Worked out
## from the hand alone (hand()) it can jump half a turn from one frame to the
## next, with his left under a rifle (Casper: "a strange clip at the end of
## picking the weapons up").
func rolled(p: Dictionary, side: String, to: float) -> void:
	var i := bone(side + "Forearm")
	var k := bone(side + "Hand")
	var n: Vector3 = (b._sk.get_bone_rest(k) as Transform3D).origin.normalized()
	var r := Quaternion(n, roll_of(p, side) - to)
	p[i] = ((p[i] as Quaternion) * r).normalized()
	p[k] = (r.inverse() * (p[k] as Quaternion)).normalized()


## His arms over to how a clip has them, `w` of the way, turned with his chest.
func _arms_home(p: Dictionary, q: Dictionary, w: float) -> void:
	if w <= 0.0:
		return
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i)
		for part in ["L_Clavicle", "L_UpperArm", "L_Forearm", "L_Hand", "L_Finger", "R_Clavicle", "R_UpperArm", "R_Forearm", "R_Hand", "R_Finger"]:
			if nm.begins_with(VB + part):
				p[i] = (p[i] as Quaternion).slerp(q[i], w)


## A look over his rifle before it starts: up before him, one side of it, over
## to the other, the slide pulled and let go, and down into both hands again.
## 3.6 s. check_rifle stands; check_walk does it on the walk: three rounds of
## walk_rifle, so it can start and end wherever walk_to_run takes over.
func check_rifle() -> Array:
	return _check(ARMED, 0.0)


func check_walk() -> Array:
	var speeds_up := _speeds_up()
	notes["speed"] = b._clip(STROLL).get_meta("speed")
	return _check(STROLL, in_step(STROLL, speeds_up[0], speeds_up[1]))


## Walking with it low in both hands: stride/easy's legs. It goes round.
const STROLL := "stride/easy"


func walk_rifle() -> Array:
	notes["speed"] = b._clip(STROLL).get_meta("speed")
	var speeds_up := _speeds_up()
	var from := in_step(STROLL, speeds_up[0], speeds_up[1])
	var out := []
	for j in int(round(b._clip(STROLL).length * FPS)) + 1:
		var p := pose_of(STROLL, from + j / FPS)
		steady(p, 0.5)
		out.append(_walks_with(p))
	return out


const SHOWN := [Vector3(-0.12, 1.17, 0.31), Vector3(0.86, 0.42, 0.28), Vector3(-0.30, 0.86, -0.42)]


func _check(clip: String, from: float) -> Array:
	notes["tug"] = 1.98              # the slide goes home
	notes["free"] = 2.95
	var out := []
	var guns := []
	for j in int(3.6 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(clip, from + t)
		if clip != ARMED:
			steady(p, 0.5)
		var up_ := on([[0.12, 0.0], [0.62, 1.0], [2.42, 1.0], [2.95, 0.0]], t)
		bend(p, 5.0 * up_, on([[0.2, 0.0], [0.7, 5.0], [1.1, -4.0], [1.6, 3.0], [2.4, 2.0], [2.9, 0.0]], t))
		look(p, on([[0.0, 0.0], [0.42, 24.0], [2.3, 26.0], [2.62, -2.0], [3.1, 0.0]], t), on([[0.0, 0.0], [0.45, 14.0], [0.95, 10.0], [1.3, 17.0], [1.7, 6.0], [2.3, 6.0], [2.65, 0.0]], t), on([[0.5, 0.0], [0.95, 0.0], [1.25, 9.0], [1.5, 7.0], [1.8, -3.0], [2.4, 0.0]], t))
		var held := carried(p, lies(HELD if clip == ARMED else ON_THE_MOVE))
		var shown := carried(p, lies(SHOWN))
		# Over on its side, and back past level.
		var roll := on([[0.45, 0.0], [0.8, 16.0], [0.98, 14.0], [1.32, -46.0], [1.5, -44.0], [1.76, 6.0], [2.3, 0.0]], t)
		var x := held.interpolate_with(shown, up_)
		x.basis = Basis(-x.basis.z.normalized(), deg_to_rad(roll)) * x.basis
		x.basis = Basis(Vector3.UP, deg_to_rad(on([[0.9, 0.0], [1.3, -10.0], [1.76, 2.0], [2.3, 0.0]], t))) * x.basis
		# (the slide's snap knocks it a little)
		x.origin -= -x.basis.z * (0.012 * on([[1.72, 0.0], [1.9, 1.0], [1.97, -0.6], [2.12, 0.0]], t))
		grip(p, x, 1.0, ON_GRIP, Vector3(-0.7, -0.8, -0.3) if clip == ARMED else CARRY_ELBOW)
		# His left: on the fore-end, back to the slide, a tug, home again.
		var g := x.basis
		var there := on([[1.44, 0.0], [1.7, 1.0], [2.02, 1.0], [2.3, 0.0]], t)
		var tug := on([[1.72, 0.0], [1.9, 1.0], [1.975, 0.0]], t)
		var fg := x.origin + g * UNDER
		var slide := x.origin - g.z * (0.17 - 0.075 * tug) + g.y * 0.085 - g.x * 0.045
		var to := fg.lerp(slide, there) - g.x * 0.05 * sin(PI * there)
		var along := (g.x - g.z * 0.35).normalized().slerp((g.x * 0.5 - g.z * 0.6 + g.y * 0.45).normalized(), there)
		var palm := g.y.slerp((g.x * 0.75 - g.y * 0.6).normalized(), there)
		hand(p, "L_", to, along, palm, Vector3(0.8, -0.8, -0.1), curls(ON_FORE, [0.6, 0.7, 0.75, 0.85, 0.9], there), 1.0)
		rolled(p, "L_", roll_of(pose_of(ARMED, 0.0), "L_") + deg_to_rad(95.0) * there)      # (palm up to palm down, his forearm half of it)
		if clip == ARMED:
			_arms_home(p, pose_of(clip, t), 1.0 - on([[0.0, 0.0], [0.25, 1.0], [2.9, 1.0], [3.2, 0.0]], t))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## --- The pilot ------------------------------------------------------------------
## In his seat (hub/sitting_idle: his hips 0.49 m up), a hand on each stick.
## Every press is in the note "press": [seconds, which hand, the button's
## place], so that a scene can put a button there and light it.

const STICKS := {"L_": Vector3(0.17, 0.80, 0.52), "R_": Vector3(-0.17, 0.80, 0.52)}
const TIP := 0.105           # from the middle of his palm to the tip of his first finger


## A hand on its stick. `off`: pushed that far from where it stands.
func _on_stick(p: Dictionary, side: String, off := Vector3.ZERO) -> Array:
	var me := 1.0 if side == "L_" else -1.0
	return [(STICKS[side] as Vector3) + off, Vector3(-0.12 * me, 0.18, 0.95), Vector3(-me, 0.0, -0.1), Vector3(me * 0.55, -0.8, -0.2), [0.8, 0.75, 0.9, 0.95, 1.0]]


## His hand on its way along a row of places. Each is [seconds he's there,
## seconds he leaves, kind, place]: "stick", "up" (a switch over his head, his
## palm ahead), "on" (a button before him), "lever".
func _works(p: Dictionary, side: String, row: Array, t: float) -> void:
	var me := 1.0 if side == "L_" else -1.0
	var had: Array = []
	for i in row.size():
		var now := _way_of(p, side, row[i], t)
		if i == 0:
			had = now
			continue
		var from := float(row[i - 1][1])
		var u := on([[from, 0.0], [float(row[i][0]), 1.0]], t)
		if u <= 0.0:
			break
		# (a little back toward him between one and the next)
		var arc := sin(PI * u) * minf(0.05, 0.3 * (had[0] as Vector3).distance_to(now[0]))
		had = [(had[0] as Vector3).lerp(now[0], u) - Vector3(-0.3 * me, 0.0, 1.0).normalized() * arc,
			(had[1] as Vector3).normalized().slerp((now[1] as Vector3).normalized(), u), (had[2] as Vector3).lerp(now[2], u),
			(had[3] as Vector3).lerp(now[3], u), curls(had[4], now[4], smoothstep(0.1, 0.8, u))]
	hand(p, side, had[0], had[1], had[2], had[3], had[4])


func _way_of(p: Dictionary, side: String, stop: Array, t: float) -> Array:
	var me := 1.0 if side == "L_" else -1.0
	var there: float = stop[0]
	match stop[2]:
		"stick":
			return _on_stick(p, side, stop[3])
		"lever":
			return [stop[3], Vector3(-0.25 * me, 0.25, 0.9), Vector3(-0.55 * me, -0.8, 0.1), Vector3(me * 0.6, -0.75, -0.3), [0.7, 0.75, 0.8, 0.85, 0.9]]
		"up":
			# He flicks it ahead with the tip of his finger.
			var along := Vector3(-0.10 * me, 0.86, 0.42).normalized()
			var flick := on([[there - 0.07, -0.022], [there + 0.05, 0.016], [there + 0.2, 0.0]], t)
			return [(stop[3] as Vector3) - along * TIP + Vector3(0.0, 0.0, flick), along, Vector3(-0.2 * me, -0.42, 0.88), Vector3(me * 0.7, -0.65, 0.3), POINT]
	var ahead := Vector3(-0.18 * me, 0.12, 0.96).normalized()
	var press := on([[there - 0.06, 0.03], [there + 0.03, -0.006], [there + 0.09, -0.004], [there + 0.2, 0.025]], t)
	return [(stop[3] as Vector3) - ahead * (TIP + press), ahead, Vector3(-0.35 * me, -0.9, 0.12), Vector3(me * 0.75, -0.65, -0.1), POINT]


## The presses of a row, for the note.
static func presses(rows: Dictionary) -> Array:
	var out := []
	for side in rows:
		for stop in rows[side]:
			if stop[2] in ["up", "on"]:
				out.append([stop[0], side.left(1).to_lower(), stop[3]])
	out.sort_custom(func(a, c): return a[0] < c[0])
	return out


func _flies(t: float) -> Dictionary:
	var a: Animation = b._clip(SEAT)
	var p := pose_of(SEAT, fmod(t, a.length))
	bend(p, 3.0)
	return p


## Hands on the sticks, small corrections, his eyes over his dials and out
## ahead again. A loop, 6 s.
func pilot_idle() -> Array:
	var out := []
	for j in int(6.0 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(SEAT, 0.6 + 1.2 * (0.5 - 0.5 * cos(TAU * t / 6.0)))
		var chest_ := 2.0 * drift(t, 1.7, 6.0)
		bend(p, 3.0 + 1.2 * drift(t, 0.4, 6.0), chest_, 1.2 * drift(t, 3.0, 6.0))
		look(p, on([[0.7, 0.0], [1.0, 15.0], [1.7, 13.0], [2.0, 0.0], [3.7, -1.0], [3.95, 11.0], [4.5, 12.0], [4.8, 0.0]], t),
			on([[0.7, 0.0], [1.0, 17.0], [1.35, 17.0], [1.55, 4.0], [1.7, 4.0], [2.0, -2.0], [3.7, -2.0], [3.95, -22.0], [4.5, -20.0], [4.8, 0.0]], t) - chest_, 1.5 * drift(t, 5.0, 6.0))
		for side in ["L_", "R_"]:
			var way := 1.0 if side == "L_" else 1.4
			var h := _on_stick(p, side, Vector3(0.012 * drift(t, 2.2, 6.0), 0.004 * drift(t, way, 6.0), 0.014 * drift(t, 3.3 * way, 6.0)))
			hand(p, side, h[0], h[1], h[2], h[3], h[4])
		out.append(p)
	return out


## Waking her up, 4 s: three switches over his head with his right hand, two
## buttons before him with his left while the right is still coming down, one
## more with his right, and back on the sticks.
func pilot_switches() -> Array:
	var rows := {
		"R_": [[0.0, 0.05, "stick", Vector3.ZERO], [0.62, 0.70, "up", Vector3(-0.24, 1.40, 0.44)], [0.94, 1.02, "up", Vector3(-0.16, 1.41, 0.44)],
			[1.26, 1.36, "up", Vector3(-0.08, 1.42, 0.44)], [2.52, 2.64, "on", Vector3(-0.07, 0.93, 0.70)], [3.3, 9.0, "stick", Vector3.ZERO]],
		"L_": [[0.0, 1.0, "stick", Vector3.ZERO], [1.66, 1.74, "on", Vector3(0.21, 0.90, 0.69)], [1.98, 2.08, "on", Vector3(0.12, 0.93, 0.70)], [2.7, 9.0, "stick", Vector3.ZERO]],
	}
	notes["press"] = presses(rows)
	var out := []
	for j in int(4.0 * FPS) + 1:
		var t := j / FPS
		var p := _flies(t)
		var reach := on([[0.1, 0.0], [0.6, 1.0], [1.3, 1.0], [1.8, 0.0]], t)
		var ahead := on([[1.2, 0.0], [1.68, 1.0], [2.6, 1.0], [3.2, 0.0]], t)
		var chest_ := on([[0.1, 0.0], [0.6, 9.0], [1.3, 6.0], [1.7, -8.0], [2.05, -6.0], [2.5, 7.0], [3.2, 0.0]], t)
		bend(p, -5.0 * reach + 6.0 * ahead, chest_, 4.0 * reach)
		look(p, on([[0.0, 0.0], [0.32, -30.0], [1.2, -31.0], [1.5, 16.0], [2.05, 18.0], [2.3, 15.0], [2.55, 17.0], [2.95, 0.0], [4.0, 0.0]], t),
			on([[0.0, 0.0], [0.32, -26.0], [0.94, -18.0], [1.2, -11.0], [1.5, 20.0], [2.0, 11.0], [2.3, -8.0], [2.6, -9.0], [3.0, 2.0], [4.0, 0.0]], t) - chest_)
		for side in rows:
			_works(p, side, rows[side], t)
		out.append(p)
	return out


## One button, 1.8 s: he looks, his right hand presses it at 0.62, his eyes are
## up again before his hand is back.
func pilot_press() -> Array:
	var rows := {"R_": [[0.0, 0.08, "stick", Vector3.ZERO], [0.62, 0.8, "on", Vector3(-0.12, 0.92, 0.70)], [1.4, 9.0, "stick", Vector3.ZERO]],
		"L_": [[0.0, 9.0, "stick", Vector3.ZERO]]}
	notes["press"] = presses(rows)
	var out := []
	for j in int(1.8 * FPS) + 1:
		var t := j / FPS
		var p := _flies(t)
		var u := on([[0.08, 0.0], [0.6, 1.0], [0.82, 1.0], [1.4, 0.0]], t)
		bend(p, 6.0 * u, 8.0 * u)
		look(p, on([[0.0, 0.0], [0.34, 17.0], [0.72, 16.0], [1.05, -4.0], [1.5, 0.0]], t), on([[0.0, 0.0], [0.34, -12.0], [0.72, -11.0], [1.05, 0.0]], t) - 8.0 * u)
		for side in rows:
			_works(p, side, rows[side], t)
		out.append(p)
	return out


## Taking her up, 3 s: his left hand over to the lever beside him (on it at
## 0.55), forward with it to 1.65 while his right eases its stick back, and the
## push sets him back in his seat. The note "lever": where it starts and ends.
const LEVER := [Vector3(0.30, 0.74, 0.40), Vector3(0.30, 0.79, 0.60)]


func pilot_go() -> Array:
	notes["lever"] = [0.7, 1.65, LEVER[0], LEVER[1]]
	var out := []
	for j in int(3.0 * FPS) + 1:
		var t := j / FPS
		var p := _flies(t)
		var push := on([[0.7, 0.0], [1.65, 1.0]], t)
		var back := on([[1.0, 0.0], [1.6, 1.0], [2.2, 0.7], [3.0, 0.75]], t)
		var chest_ := on([[0.0, 0.0], [0.5, 9.0], [0.75, 8.0], [1.6, -7.0], [2.4, -3.0]], t)
		bend(p, 3.0 * push - 8.0 * back, chest_, 1.5 * drift(t, 2.0, 1.5) * back)
		look(p, on([[0.0, 0.0], [0.3, 17.0], [0.62, 15.0], [0.9, -2.0], [1.7, -8.0], [3.0, -5.0]], t) + 5.0 * back - 3.0 * push, on([[0.0, 0.0], [0.3, 24.0], [0.62, 22.0], [0.9, 0.0], [1.9, 0.0], [2.2, -16.0], [2.55, -15.0], [2.85, 0.0]], t) - chest_)
		var place_ := (LEVER[0] as Vector3).lerp(LEVER[1], push)
		_works(p, "L_", [[0.0, 0.05, "stick", Vector3.ZERO], [0.55, 9.0, "lever", place_]], t)
		_works(p, "R_", [[0.0, 9.0, "stick", Vector3(0.0, 0.01, -0.07) * on([[0.8, 0.0], [1.7, 1.0]], t) + Vector3(0.006, 0.0, 0.006) * drift(t, 1.0, 3.0)]], t)
		out.append(p)
	return out


## --- Off a recording -------------------------------------------------------------

## A stretch of a recording (tools/bake_free.gd reads it), frame by frame, with
## the way he goes left in it; `mirror`: his left for his right.
func taken(file: String, from: float, to: float, mirror := false) -> Array:
	var a: Animation = b._bake([file, {"from": from, "to": to, "hands": "fist"}])
	var out := []
	for j in int(round((to - from) * FPS)) + 1:
		var p := pose_in(a, minf(j / FPS, a.length))
		out.append(mirrored(p) if mirror else p)
	return out


## The same pose the other way about. His bones at rest are each other's mirror
## image, so what turned the one turns the other, over the other way.
func mirrored(p: Dictionary) -> Dictionary:
	var glob: Array = b._stand(p)[1]
	var world := []
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i)
		var other: int = i
		if nm.contains("_L_"):
			other = b._sk.find_bone(nm.replace("_L_", "_R_"))
		elif nm.contains("_R_"):
			other = b._sk.find_bone(nm.replace("_R_", "_L_"))
		var d: Quaternion = (glob[other] as Quaternion) * b._rest_w[other].inverse()
		var axis := Vector3(d.x, d.y, d.z)
		axis = -axis + 2.0 * left * axis.dot(left)
		world.append((Quaternion(axis.x, axis.y, axis.z, d.w) * b._rest_w[i]).normalized())
	var out := {}
	for i in world.size():
		var u: int = b._parent[i]
		var over: Quaternion = world[u] if u != -1 else b._x.basis.orthonormalized().get_rotation_quaternion()
		out[i] = (over.inverse() * (world[i] as Quaternion)).normalized()
	var hips: Vector3 = p[-1]
	var mid := b._at(VB + "Pelvis") as Vector3
	out[-1] = hips - 2.0 * left * (hips - mid).dot(left)
	return out



## All of it turned about the place he starts from, degrees to his left.
func yawed(ps: Array, deg: float) -> void:
	var from: Vector3 = ps[0][-1]
	for p in ps:
		turn(p, "Pelvis", 0.0, deg)
		p[-1] = from + (p[-1] - from).rotated(up, deg_to_rad(deg))


## The moment of a clip that goes round when his legs are most as they are in
## `p` and go on as they do to `q`, a frame later.
func in_step(path: String, p: Dictionary, q: Dictionary) -> float:
	var legs := func(x: Dictionary) -> Array:
		var hips := spot_of(x, "Pelvis")
		return ["L_Calf", "L_Foot", "R_Calf", "R_Foot"].map(func(nm: String) -> Vector3: return spot_of(x, nm) - hips)
	var a: Array = legs.call(p)
	var a2: Array = legs.call(q)
	var long: float = b._clip(path).length
	var best := 1.0e9
	var out := 0.0
	for k in 60:
		var t := long * k / 60.0
		var c: Array = legs.call(pose_of(path, t))
		var c2: Array = legs.call(pose_of(path, t + 1.0 / FPS))
		var off := 0.0
		for i in 4:
			off += (a[i] as Vector3).distance_squared_to(c[i]) + 9.0 * ((a2[i] - a[i]) as Vector3).distance_squared_to(c2[i] - c[i])
		if off < best:
			best = off
			out = t
	return out


## One pose into another, `w` of the way, his hips' place too.
func mixed(p: Dictionary, q: Dictionary, w: float) -> void:
	if w <= 0.0:
		return
	for i in p:
		p[i] = (p[i] as Vector3).lerp(q[i], w) if i == -1 else (p[i] as Quaternion).slerp(q[i], w)


## A foot of his: where it is, how it's turned, which way the knee is out.
func _footing(p: Dictionary, s: String) -> Array:
	var st: Array = b._stand(p)
	return [st[0][bone(s + "Foot")], st[1][bone(s + "Foot")], st[0][bone(s + "Calf")] - st[0][bone(s + "Thigh")]]


## Out of the run and down on his right knee, rifle up, looking out: 1.9 s,
## off a man who ran in and turned (CMU 127_05, the other way about). The run
## before it is loco/sprint_forward from its note "enter", at "speed" m/s;
## it ends as loco/idle_crouching begins. The way he goes is in the note
## "root", as bake_free.gd's "root" has it: CineSteps.root_at.
const KNEEL := "loco/idle_crouching"
const SPRINT := "loco/sprint_forward"


func run_to_knee() -> Array:
	var long := 1.9
	var ps := taken("cmu/127_05", 0.0, 1.6, true)
	yawed(ps, 3.8)
	var enter := in_step(SPRINT, ps[0], ps[1])
	notes["enter"] = enter
	var knee0 := pose_of(KNEEL, 0.0)
	var low: float = b._clip(KNEEL).length
	# He goes down where his left boot stands.
	var stands: Vector3 = _footing(ps[int(1.06 * FPS)], "L_")[0]
	var there: Vector3 = stands - (_footing(knee0, "L_")[0] as Vector3)
	there.y = 0.0
	var out := []
	var root := []
	for j in int(long * FPS) + 1:
		var t := j / FPS
		# (the recording is slowed to a stop: the man stood up again)
		var rt := t if t < 0.93 else 0.93 + 0.14 * (1.0 - exp(-(t - 0.93) / 0.14))
		var f := rt * FPS
		var p: Dictionary = (ps[int(f)] as Dictionary).duplicate()
		mixed(p, ps[int(f) + 1], f - int(f))
		var q := pose_of(KNEEL, fposmod(t - long, low))
		q[-1] += there
		var w := on([[0.62, 0.0], [1.42, 1.0]], t)
		var feet := {}
		for s in ["L_", "R_"]:
			feet[s] = [_footing(p, s), _footing(q, s)]
		# He leaned far over to his right in the turn: a man running straight in
		# does not.
		var lean := spot_of(p, "Head1") - spot_of(p, "Pelvis")
		bend(p, 0.0, 0.0, -0.75 * rad_to_deg(atan2(lean.x, lean.y)) * smoothstep(0.15, 0.6, t))
		mixed(p, q, w)
		p[-1] -= up * (0.03 * on([[1.0, 0.0], [1.38, 1.0], [1.75, 0.0]], t)) * m
		bend(p, 5.0 * on([[1.05, 0.0], [1.36, 1.0], [1.75, 0.0]], t))
		look(p, -5.0 * on([[1.05, 0.0], [1.36, 1.0], [1.75, 0.0]], t))
		# Boots: the left stays where it came down, the right goes over onto its toe.
		for s in ["L_", "R_"]:
			var a: Array = feet[s][0]
			var c: Array = feet[s][1]
			var u := on([[0.95, 0.0], [1.3, 1.0]], t)
			_step(p, s, (a[0] as Vector3).lerp(c[0], u), (a[1] as Quaternion).slerp(c[1], u), (a[2] as Vector3).lerp(c[2], w))
		arms_from(p, pose_of(SPRINT, enter + t))
		_arms_home(p, q, on([[0.5, 0.0], [1.3, 1.0]], t))
		# In from the run.
		mixed(p, _moved(pose_of(SPRINT, enter + t), p), 1.0 - smoothstep(0.0, 0.2, t))
		var stay: Vector3 = (b._at(VB + "Pelvis") as Vector3).lerp(q[-1] - there, w)
		var gone: Vector3 = p[-1] - stay
		gone.y = 0.0
		p[-1] -= gone
		out.append(p)
		root.append(_own(gone) / m)
	notes["root"] = _root(root)
	notes["speed"] = snappedf((root[5].z - root[0].z) / (5.0 / FPS), 0.01)
	return out


func _speeds_up() -> Array:
	var ps := taken("cmu/127_04", 2.03, 3.56)
	var far: Vector3 = _own(ps[-1][-1] - ps[0][-1])
	yawed(ps, -rad_to_deg(atan2(far.x, far.z)))
	return ps


## A walk that breaks into a run, 1.5 s (CMU 127_04): in as walk_rifle begins
## and check_walk ends, out into loco/sprint_forward at the note "leave". The
## way he goes is in "root"; he comes in at about 1 m/s and leaves at "speed".
func walk_to_run() -> Array:
	var ps := _speeds_up()
	var n := ps.size() - 1
	var enter := in_step(STROLL, ps[0], ps[1])
	var leave := in_step(SPRINT, ps[n - 1], ps[n]) + 1.0 / FPS
	notes["leave"] = fposmod(leave, b._clip(SPRINT).length)
	var sways := [pose_of(STROLL, enter)[-1], pose_of(SPRINT, leave)[-1]]
	for i in 2:
		sways[i] -= b._at(VB + "Pelvis")
		sways[i].y = 0.0
	var out := []
	var root := []
	for j in n + 1:
		var t := j / FPS
		var p: Dictionary = ps[j]
		var run := pose_of(SPRINT, fposmod(leave + (j - n) / FPS, b._clip(SPRINT).length))
		var walk := pose_of(STROLL, enter + t)
		steady(walk, 0.5)
		# His legs are the recording's. The man in it had empty hands and threw
		# himself into it, chin out over his knees (Casper: "its like his chest
		# and skull are trying to escape from his body"); a man with a rifle
		# only leans as far as the run he is going into.
		var u := on([[0.3, 0.0], [1.15, 1.0]], t)
		var feet := [_footing(p, "L_"), _footing(p, "R_")]
		var back := walk.duplicate()
		stood(back, run, u)
		stood(p, walk, 0.7 * (1.0 - u), ["Pelvis"])
		stood(p, run, 0.7 * u, ["Pelvis"])
		stood(p, back, 0.9)
		for k in 2:
			_step(p, ["L_", "R_"][k], feet[k][0], feet[k][1], feet[k][2])
		# His rifle stays before his chest all the way, from how he walks with
		# it to how he runs with it.
		var x := carried(p, lies(ON_THE_MOVE)).interpolate_with(carried(p, lies(AT_A_RUN), SPRINT), on([[0.35, 0.0], [1.15, 1.0]], t))
		x.origin.y += 0.05 * on([[0.3, 0.0], [0.6, 1.0], [0.9, 1.0], [1.2, 0.0]], t)      # (clear of his knees as they come up)
		grip(p, x, 1.0, ON_GRIP, CARRY_ELBOW)
		fore_end(p, x, 1.0)
		rolled(p, "L_", lerp_angle(roll_of(pose_of(ARMED, 0.0), "L_"), roll_of(run, "L_"), on([[0.35, 0.0], [1.0, 1.0]], t)))
		_arms_home(p, run, on([[1.0, 0.0], [n / FPS, 1.0]], t))
		mixed(p, _moved(_walks_with(walk), p), 1.0 - smoothstep(0.0, 0.3, t))
		mixed(p, _moved(run, p), smoothstep(1.2, n / FPS, t))
		var gone: Vector3 = p[-1] - (b._at(VB + "Pelvis") as Vector3)
		gone.y = 0.0
		# (His hips sway a little about his place in the walk and in the run:
		# they start where the one has them and end where the other does.)
		var sway: Vector3 = (sways[0] as Vector3).lerp(sways[1], smoothstep(0.0, n / FPS, t))
		p[-1] -= gone - sway
		out.append(p)
		root.append(_own(gone - sway) / m)
	notes["root"] = _root(root)
	notes["speed"] = snappedf((root[n].z - root[n - 5].z) / (5.0 / FPS), 0.01)
	return out


## A walking pose with the rifle in his hands.
func _walks_with(p: Dictionary) -> Dictionary:
	var x := carried(p, lies(ON_THE_MOVE))
	grip(p, x, 1.0, ON_GRIP, CARRY_ELBOW)
	fore_end(p, x, 1.0)
	rolled(p, "L_", roll_of(pose_of(ARMED, 0.0), "L_"))
	return p


## A pose at the place another one is, over the ground.
func _moved(p: Dictionary, to: Dictionary) -> Dictionary:
	p[-1] = Vector3(to[-1].x, p[-1].y, to[-1].z)
	return p


## His way over the ground as the clip's meta "root" has it: left, ahead, how
## far he has turned and how far he is up, since the first frame.
static func _root(went: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for v in went:
		out.append_array([v.x - went[0].x, v.z - went[0].z, 0.0, 0.0])
	return out


## --- On the title's table ------------------------------------------------------
## The holograms on the title screen: one man at a time, big, with nothing else
## to look at. Each of these starts and ends in the way he stands there.

## Where the middle of his palm is as a pose has it, which way his fingers go
## and which way it faces: what hand() takes, read back.
func palm_of(p: Dictionary, side: String) -> Array:
	var wrist := spot_of(p, side + "Hand")
	var along := (spot_of(p, side + "Finger2") - wrist).normalized()
	var thumb := spot_of(p, side + "Finger1") - spot_of(p, side + "Finger4")
	var palm := (along.cross(thumb) if side == "L_" else thumb.cross(along)).normalized()
	return [wrist + along * 0.075 + palm * b.PALM, along, palm]


## Between two ways a hand lies ([.., fingers, palm]).
static func between(a: Array, c: Array, u: float) -> Array:
	var f := func(v: Array) -> Quaternion:
		var x: Vector3 = (v[1] as Vector3).normalized()
		var y: Vector3 = ((v[2] as Vector3) - x * (v[2] as Vector3).dot(x)).normalized()
		return Basis(x, y, x.cross(y)).get_rotation_quaternion()
	var q: Quaternion = (f.call(a) as Quaternion).slerp(f.call(c), u)
	return [q * Vector3.RIGHT, q * Vector3.UP]


static func bow(a: Vector3, by: Vector3, c: Vector3, u: float) -> Vector3:
	return evenly(func(x: float) -> Vector3: return a.lerp(by, x).lerp(by.lerp(c, x), x), u)


## `u` of the way along a line, by how long it is: a hand that goes round
## something is quickest halfway and nowhere else.
static func evenly(line: Callable, u: float) -> Vector3:
	var n := 40
	var far := PackedFloat32Array([0.0])
	var was: Vector3 = line.call(0.0)
	for i in n:
		var now: Vector3 = line.call((i + 1.0) / n)
		far.append(far[i] + was.distance_to(now))
		was = now
	var want := clampf(u, 0.0, 1.0) * far[n]
	for i in n:
		if want <= far[i + 1]:
			return line.call((i + (want - far[i]) / maxf(far[i + 1] - far[i], 1.0e-6)) / n)
	return was


## A hand on its way out of how a clip has it: `first` is that ([place,
## fingers, palm], read back with palm_of), `now` is where it is by now. What
## the reach makes a little different from the clip goes out of it over the
## first part of the way (`left`, 1 to 0), so that nothing snaps as it begins.
func hand_from(p: Dictionary, side: String, first: Array, now: Array, elbow: Vector3, curl: Array, left_: float) -> void:
	var q := p.duplicate()
	hand(q, side, first[0], first[1], first[2], elbow_of(p, side), curl)
	var was := p.duplicate()
	hand(p, side, now[0], now[1], now[2], elbow, curl)
	var there: Array = b._stand(p)
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i).trim_prefix(VB + side)
		if nm in ["UpperArm", "Forearm", "Hand"] or nm.begins_with("Finger"):
			var off: Quaternion = ((q[i] as Quaternion).inverse() * (was[i] as Quaternion)).normalized()
			p[i] = ((p[i] as Quaternion) * Quaternion.IDENTITY.slerp(off, left_)).normalized()
	# (that is how his arm is rolled; where his elbow and his hand are, and how
	# the hand is turned, stays what was asked for)
	aim(p, side + "UpperArm", side + "Forearm", there[0][bone(side + "Forearm")])
	aim(p, side + "Forearm", side + "Hand", there[0][bone(side + "Hand")])
	spin(p, side + "Hand", (there[1][bone(side + "Hand")] as Quaternion) * (b._stand(p)[1][bone(side + "Hand")] as Quaternion).inverse())


## A hand from where the clip has it (at his back, on his hip) down to his
## side: `u` of the way there, out round him by way of `by`. At 0 it is the
## clip's own.
func to_side(p: Dictionary, side: String, u: float, by: Vector3) -> void:
	if u <= 0.0:
		return
	var me := 1.0 if side == "L_" else -1.0
	var from := palm_of(p, side)
	var low := at_seam(p, side)
	var lies := between(from, low, smoothstep(0.0, 0.9, u))
	# (his elbow goes back, not up and out, till the hand is round him)
	var elbow := elbow_of(p, side).slerp(Vector3(me * 0.35, 0.0, -1.0).normalized(), smoothstep(0.0, 0.6, u))
	hand_from(p, side, from, [bow(from[0], Vector3(me * by.x, by.y, by.z), low[0], u), lies[0], lies[1]], elbow, AT_SEAM, 1.0 - smoothstep(0.0, 0.85, u))


const AT_SEAM := [0.12, 0.16, 0.18, 0.2, 0.24]

## His thumb on the seam: where that hand is, its fingers, its palm.
func at_seam(p: Dictionary, side: String) -> Array:
	var me := 1.0 if side == "L_" else -1.0
	return [spot_of(p, "Pelvis") + Vector3(me * 0.235, -0.115, 0.012), Vector3(me * 0.03, -1.0, 0.1).normalized(), Vector3(-me, 0.0, 0.0)]


## The salute, out of whatever he is doing with his hands and back into it.
## Casper on the first one, which was cut off at his side and faded into the
## next clip: "The end of Minks' salute into his at ease looks a little like
## the transition between animations isnt smooth". So he does it all himself:
## his hands come out from behind him to his sides, up goes the right one,
## held; it comes down past his chest as his elbow drops, rests on the seam
## for a breath, and then both go round behind him, the left one first.
func salute_at_ease() -> Array:
	return _saluting("walk/parade", Vector3(0.32, 0.92, -0.24))


func salute_hips() -> Array:
	return _saluting("walk/hips", Vector3(0.35, 0.95, 0.06))


func salute_idle() -> Array:
	return _saluting(STAND, Vector3(0.27, 0.85, 0.04))


func _saluting(stand: String, by: Vector3) -> Array:
	notes["visor"] = 1.42
	notes["away"] = 2.7
	var out := []
	for j in int(5.6 * FPS) + 1:
		var t := j / FPS
		var p := pose_of(stand, t)
		# How far each hand is out of the way he stands and at his side.
		var l := on([[0.18, 0.0], [0.86, 1.0], [3.66, 1.0], [4.62, 0.0]], t)
		var r := on([[0.12, 0.0], [0.78, 1.0], [3.8, 1.0], [4.82, 0.0]], t)
		var up_ := on([[0.8, 0.0], [1.42, 1.0], [2.7, 1.0], [3.46, 0.0]], t)
		# He comes to attention: his back straight, his chest out and a breath
		# in it; lets that go again as his hands go back.
		var stiff := on([[0.1, 0.0], [0.8, 1.0], [3.6, 1.0], [4.7, 0.0]], t)
		var tall := {-1: p[-1]}
		for i in b._sk.get_bone_count():
			tall[i] = b._sk.get_bone_rest(i).basis.get_rotation_quaternion()
		stood(p, tall, 0.75 * stiff)
		bend(p, on([[0.1, 0.0], [0.75, -2.2], [1.42, -1.4], [2.7, -1.6], [3.3, -0.4], [3.6, -0.8], [4.3, 1.6], [5.1, 0.0]], t), on([[0.7, 0.0], [1.35, 1.8], [2.8, 1.8], [3.5, 0.0]], t), on([[0.7, 0.0], [1.35, 1.0], [2.75, 1.0], [3.4, 0.0]], t))
		look(p, on([[0.0, 0.0], [0.6, -2.0], [1.4, 0.0], [2.75, 0.5], [3.1, 3.5], [3.7, -1.0], [4.3, 2.0], [5.1, 0.0]], t), on([[0.7, 0.0], [1.35, -1.8], [2.8, -1.8], [3.5, 0.0], [4.0, 0.0], [4.5, 3.0], [5.3, 0.0]], t))
		# (his shoulders go up a little with his hands and down after them)
		for s in ["L_", "R_"]:
			var me := 1.0 if s == "L_" else -1.0
			turn(p, s + "Clavicle", 0.0, 0.0, me * -on([[3.6, 0.0], [4.05, 2.6], [4.9, 0.0]], t))
		to_side(p, "L_", l, by)
		if up_ <= 0.0:
			to_side(p, "R_", r, by)
		else:
			_to_visor(p, up_, t > 2.0)
		out.append(p)
	return out


## His right hand from his side to the edge of his visor, `u` of the way; on
## the way down his elbow drops first and his hand after it.
func _to_visor(p: Dictionary, u: float, down: bool) -> void:
	var low := at_seam(p, "R_")
	var st: Array = b._stand(p)
	var h: Quaternion = (st[1][bone("Head1")] as Quaternion) * b._rest_w[bone("Head1")].inverse()
	var tip: Vector3 = spot_of(p, "Head1") + _own(h * way(Vector3(-0.101, 0.132, 0.064)))
	var out_there := Vector3(-0.9, -0.42, 0.10).normalized()
	# At the visor the hand goes on as the forearm comes, nearly.
	var at_visor := Vector3(0.72, 0.69, 0.0).normalized()
	for k in 8:
		var arm: Array = b._bend(p, "R_", spot(tip - at_visor * 0.178), way(out_there))
		at_visor = (_own(((arm[2] as Vector3) - (arm[1] as Vector3)).normalized()) * 0.72 + Vector3(0.80, 0.60, 0.0).normalized() * 0.28).normalized()
	var palm := Vector3(0.52, -0.80, -0.28).normalized()
	var there: Vector3 = tip - at_visor * (0.178 - 0.075) + palm * b.PALM
	var hip := spot_of(p, "Pelvis")
	var by := hip + (Vector3(-0.33, 0.30, 0.32) if down else Vector3(-0.27, 0.30, 0.25))
	var lies := between(low, [there, at_visor, palm], smoothstep(0.05, 0.95, u))
	var mid := Vector3(-0.5, -0.8, -0.35).normalized()
	var elbow := Vector3(-0.35, 0.0, -1.0).normalized().slerp(mid, smoothstep(0.0, 0.5, u)).slerp(out_there, smoothstep(0.4, 1.0, u))
	hand(p, "R_", bow(low[0], by, there, u), lies[0], lies[1], elbow, curls(AT_SEAM, [0.0, 0.0, 0.0, 0.0, 0.0], smoothstep(0.0, 0.4, u)))


## Their commander on his helmet's comm, his other hand still behind him:
## two fingers to the ear piece, he listens, says something, looks round at
## them, and the hand goes back behind him. 6.4 s.
func comms_at_ease() -> Array:
	notes["press"] = 1.05
	notes["off"] = 3.9
	var out := []
	for j in int(6.4 * FPS) + 1:
		var t := j / FPS
		var p := pose_of("walk/parade", t)
		var u := on([[0.15, 0.0], [1.1, 1.0], [3.9, 1.0], [5.5, 0.0]], t)
		bend(p, 2.5 * u + on([[4.6, 0.0], [5.1, 1.5], [5.9, 0.0]], t), on([[0.3, 0.0], [1.1, 5.0], [2.4, 3.0], [3.1, -6.0], [4.2, -4.0], [5.3, 0.0]], t), 1.2 * u)
		look(p, on([[0.2, 0.0], [0.95, 9.0], [1.7, 7.0], [1.95, 11.0], [2.2, 6.0], [2.42, 10.0], [2.7, 4.0], [3.0, 5.0], [3.2, 9.0], [3.42, 3.0], [3.66, 7.0], [3.9, 1.0], [4.25, 5.0], [4.7, 0.0], [5.5, 0.0]], t),
			on([[0.2, 0.0], [0.95, 11.0], [2.3, 7.0], [3.0, -20.0], [3.9, -16.0], [4.6, -4.0], [5.5, 0.0]], t), 4.0 * u)
		var from := palm_of(p, "L_")
		var elbow0 := elbow_of(p, "L_")
		var st: Array = b._stand(p)
		var h: Quaternion = (st[1][bone("Head1")] as Quaternion) * b._rest_w[bone("Head1")].inverse()
		var ear: Vector3 = spot_of(p, "Head1") + _own(h * way(HAT + SQUARE))
		var along := _own(h * way(Vector3(-0.50, 0.55, -0.46))).normalized()
		var press := 0.006 * (on([[1.1, 0.0], [1.18, 1.0], [1.32, 0.0]], t) + on([[2.75, 0.0], [2.83, 1.0], [3.7, 1.0], [3.85, 0.0]], t))
		var out_from := _own(h * way(Vector3.RIGHT))
		var palm := Vector3(-0.45, -0.1, -0.85)
		var elbow := Vector3(0.75, -0.55, 0.45)
		# (laid there once, measured, and put right: comm_press)
		var there := ear - along * TIP
		for k in 3:
			var q := p.duplicate()
			hand(q, "L_", there, along, palm, elbow, TWO)
			there += ear + along * 0.014 + _own(h * way(Vector3.BACK)) * -0.009 + out_from * (0.004 - press) - tips(q, "L_")
		# From behind him out past his hip, up before his chest, in to his ear.
		# And down again close to him, his hand easy as soon as it is off it, or
		# it looks as if he held it out to somebody.
		var side := [Vector3(0.31, 0.93, -0.03), Vector3(0.0, -1.0, 0.2).normalized(), Vector3(-1.0, 0.0, 0.1)]
		var front := [Vector3(0.34, 1.22, 0.22), Vector3(-0.12, 0.55, 0.82).normalized(), Vector3(-0.9, 0.1, -0.35)]
		var down := t > 2.5
		if down:
			front = [Vector3(0.29, 1.16, 0.17), Vector3(-0.1, -0.45, 0.89).normalized(), Vector3(-0.95, -0.25, -0.1)]
		var line := [from[0], side[0], front[0], there]
		var c := evenly(func(x: float) -> Vector3: return _through(line, x), u)
		var lies := between(from, side, smoothstep(0.0, 0.36, u))
		lies = between([0, lies[0], lies[1]], front, smoothstep(0.25, 0.68, u))
		lies = between([0, lies[0], lies[1]], [0, along, palm], smoothstep(0.6, 1.0, u))
		hand_from(p, "L_", from, [c, lies[0], lies[1]], elbow0.slerp(Vector3(0.42, -0.45, -0.8).normalized(), smoothstep(0.0, 0.35, u)).slerp(elbow.normalized(), smoothstep(0.35, 0.95, u)), curls(EASY, TWO, smoothstep(0.82, 1.0, u) if down else smoothstep(0.55, 0.95, u)), 1.0 - smoothstep(0.0, 0.5, u))
		out.append(p)
	return out


## A smooth line through these places, `u` of the way along it.
static func _through(at_: Array, u: float) -> Vector3:
	var n := at_.size() - 1
	var x := clampf(u, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	var a: Vector3 = at_[i]
	var c: Vector3 = at_[i + 1]
	var before: Vector3 = at_[i - 1] if i > 0 else a * 2.0 - c
	var after: Vector3 = at_[i + 2] if i + 2 <= n else c * 2.0 - a
	return a.cubic_interpolate(c, before, after, x - i)


## On guard: his rifle up across his chest in both hands, muzzle over his left
## shoulder, and his eyes going round. A loop, 9 s.
const ACROSS := [Vector3(-0.13, 1.08, 0.27), Vector3(0.62, 0.77, 0.13), Vector3(0.45, -0.22, -0.86)]

func guard() -> Array:
	notes["free"] = 1.0e6            # (never back to his own hold)
	var guns := []
	var out := []
	var long := 9.0
	for j in int(long * FPS) + 1:
		var t := j / FPS
		var p := pose_of(ARMED, _there_and_back(ARMED, t, long))
		var face := on([[0.0, 0.0], [0.9, 0.0], [1.6, 38.0], [2.9, 42.0], [3.9, 6.0], [4.7, 4.0], [5.5, -36.0], [6.9, -40.0], [8.0, 0.0], [long, 0.0]], t)
		var chest_ := on([[0.0, 0.0], [1.1, 0.0], [2.1, 11.0], [3.1, 12.0], [4.3, 1.0], [4.9, 0.0], [6.0, -9.0], [7.1, -10.0], [8.4, 0.0], [long, 0.0]], t)
		var own := 1.2 * drift(t, 1.7, long)
		p[-1] += left * 0.012 * drift(t, 0.6, long) * m
		_plant(p, ARMED, _there_and_back(ARMED, t, long))
		bend(p, own, chest_)
		look(p, -own + on([[0.0, 1.0], [2.2, -3.0], [4.4, 3.0], [6.2, -3.0], [8.2, 1.0], [long, 1.0]], t), face - chest_)
		var x := carried(p, lies(ACROSS))
		grip(p, x, 1.0, ON_GRIP, Vector3(-0.8, -0.7, -0.25))
		fore_end(p, x, 1.0)
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## The moment of a clip that a loop of `long` seconds plays at `t`: there and
## back through a piece of it, so that it has no seam.
func _there_and_back(clip: String, t: float, long: float) -> float:
	return (0.5 - 0.5 * cos(TAU * t / long)) * minf(4.0, b._clip(clip).length - 0.1)


## Easy: his rifle on his right shoulder, his left hand on his hip, a look
## round now and then. A loop, 9 s.
const SHOULDERED := [Vector3(-0.20, 1.245, 0.285), Vector3(-0.02, 0.63, -0.777), Vector3(0.0, 0.777, 0.63)]

func shoulder() -> Array:
	notes["free"] = 1.0e6
	var guns := []
	var out := []
	var long := 9.0
	for j in int(long * FPS) + 1:
		var t := j / FPS
		# (both hands on his hips as he stands so: only his right arm is other)
		var p := pose_of("walk/hips", _there_and_back("walk/hips", t, long))
		var face := on([[0.0, 0.0], [1.4, 0.0], [2.1, 24.0], [3.8, 27.0], [4.6, 0.0], [5.6, -3.0], [6.2, -16.0], [7.3, -14.0], [8.1, 0.0], [long, 0.0]], t)
		var own := 1.4 * drift(t, 3.1, long)
		bend(p, own - 1.0, 0.18 * face)
		look(p, -own + on([[0.0, 0.0], [1.4, 0.0], [2.2, -4.0], [3.8, -2.0], [4.8, 5.0], [5.7, 3.0], [8.2, 0.0], [long, 0.0]], t), 0.82 * face, 0.05 * face)
		var x := carried(p, lies(SHOULDERED), "walk/hips")
		x.origin.y += 0.006 * drift(t, 0.4, long)
		grip(p, x, 1.0, ON_GRIP, Vector3(-0.55, -0.95, -0.15))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## --- On one knee, and up off it ------------------------------------------------

## A flat hand, its fingers together.
const KNIFE := [0.2, 0.04, 0.03, 0.05, 0.08]
## His left hand up beside his helmet, and out ahead of him the way they are
## to go (he is on his knee: his shoulder is 0.8 m up).
const SIGNAL_UP := Vector3(0.3, 1.11, 0.25)
const SIGNAL_OUT := Vector3(0.21, 0.87, 0.67)
const SIGNAL_LOOKS := 56.0     ## how far round to his left he looks at them (degrees)

## Their leader on his knee among his men (Casper: "I want the commander to,
## once he takes a kneel, give a hand signal to the others, looking to his
## left"). He looks round at them, his left hand comes off his carbine and up
## beside his helmet, flat, and goes out ahead of him twice: that way. Then it
## is back under the barrel and his eyes are to his front again. His chest
## comes round a little with his head and goes forward with his hand. 3.2 s,
## out of loco/idle_crouching and back into it. "off": his left hand is off the
## carbine from, to (it is in his right alone: rig.one_hand); "go": the
## moments his hand is out.
func knee_signal() -> Array:
	var long := 3.2
	notes["off"] = [0.3, 2.95]
	notes["go"] = [1.14, 2.08]
	var out := []
	for j in int(long * FPS) + 1:
		var t := j / FPS
		var p := pose_of(KNEEL, t)
		var seen := on([[0.0, 0.0], [0.52, 1.0], [2.42, 1.0], [3.08, 0.0]], t)
		# 0 by his helmet, 1 out ahead: out, held, half way back, out again.
		var g := on([[0.82, -0.08], [0.9, -0.08], [1.14, 1.06], [1.26, 1.0], [1.46, 1.0], [1.8, 0.2], [1.86, 0.2], [2.08, 1.05], [2.2, 1.0], [2.38, 1.0], [2.95, 0.3]], t)
		var u := on([[0.3, 0.0], [0.82, 1.0], [2.38, 1.0], [2.95, 0.0]], t)
		var go := maxf(g, 0.0) * u
		# His chest: round to them with his head, forward and a little back
		# to his right as his hand goes out (his left shoulder goes with it).
		var round := on([[0.08, 0.0], [0.66, 1.0], [2.5, 1.0], [3.15, 0.0]], t)
		bend(p, 1.0 * round + 2.5 * go, 11.0 * round - 4.0 * go, -1.5 * round)
		var nod := 3.5 * (on([[1.0, 0.0], [1.15, 1.0], [1.4, 0.0]], t) + on([[1.95, 0.0], [2.09, 1.0], [2.34, 0.0]], t))
		look(p, on([[0.0, 0.0], [0.22, 5.0], [0.55, -1.0], [2.4, -1.0], [2.7, 4.0], [3.1, 0.0]], t) + nod, (SIGNAL_LOOKS - 11.0) * seen + 4.0 * go, 3.0 * seen)
		var low := spot_of(p, "L_Hand") + Vector3(0.02, 0.02, 0.07)
		var tgt := SIGNAL_UP.lerp(SIGNAL_OUT, g) + Vector3(0.0, 0.035 * sin(PI * clampf(g, 0.0, 1.0)), 0.0)
		var by := Vector3(0.36, 0.78, 0.4)
		var to := low.lerp(by, u).lerp(by.lerp(tgt, u), u)
		var along := Vector3(0.0, -0.2, 1.0).normalized().slerp(Vector3(-0.05, 0.93, 0.36).normalized(), smoothstep(0.1, 0.9, u)).slerp(Vector3(0.0, 0.03, 1.0).normalized(), clampf(g, 0.0, 1.0) * u)
		var palm := Vector3(-0.2, 1.0, 0.0).normalized().slerp(Vector3(-1.0, 0.0, 0.1).normalized(), smoothstep(0.0, 0.7, u))
		var elbow := Vector3(0.8, -0.8, -0.1).lerp(Vector3(0.8, -0.55, 0.2), u).lerp(Vector3(0.55, -0.83, 0.0), go)
		hand(p, "L_", to, along, palm, elbow, curls(ON_FORE, KNIFE, smoothstep(0.15, 0.6, u)), smoothstep(0.0, 0.2, u))
		# His hand goes with his forearm, as their leader's does by the gunship
		# (_directs_at; Casper, Dec 24, of this one: "same with the hand signal
		# and sois notes"): straight up beside his helmet, over only as his
		# forearm comes over, and in one line with it once it is out. It was
		# level out there with his forearm twenty degrees up: bent down at the
		# wrist.
		var with_arm := smoothstep(0.55, 1.0, u)
		if with_arm > 0.0:
			for i in 3:
				var arm := (spot_of(p, "L_Hand") - spot_of(p, "L_Forearm")).normalized()
				var his := arm.slerp(Vector3.UP, 0.22 * (1.0 - clampf(g, 0.0, 1.0))).normalized()
				hand(p, "L_", to, along.slerp(his, with_arm).normalized(), palm, elbow, curls(ON_FORE, KNIFE, smoothstep(0.15, 0.6, u)), smoothstep(0.0, 0.2, u))
		out.append(p)
	return out


## Up off his knee and away. He is on his right knee, his left boot flat
## before him (loco/idle_crouching from `q0`): that is a walk's own moment as
## its left heel has come down, only with his hips half a metre lower. So his
## weight comes forward over that boot, it stays where it is, his hips come
## up over it as his right leg comes through for the first step, and he is
## in the walk as that boot comes down, at the walk's own pace.
##   walk   Callable(seconds of the walk) -> its pose
##   from   the moment of the walk his boots are as he kneels (left down ahead)
##   to     ... and the moment his right heel comes down
##   long   seconds from the knee to that
##   speed  how fast the walk goes (m/s for a second of it)
## Returns [poses (he stays where he is), how far he has gone at each (m)].
## The walk goes on from `to` at `speed`.
func _rises(walk: Callable, from: float, to: float, long: float, speed: float, q0 := 0.0, leans := 9.0) -> Array:
	var k := long / (to - from)
	var q_feet := [_footing(pose_of(KNEEL, q0), "L_"), _footing(pose_of(KNEEL, q0), "R_")]
	# (so that the walk's left boot is on his: the walk is put this far back)
	var p_first: Dictionary = walk.call(from)
	var off: float = _own(q_feet[0][0] - _footing(p_first, "L_")[0]).z / m
	var poses := []
	var gone := []
	for j in int(round(long * FPS)) + 1:
		var t := minf(j / FPS, long)
		var c := from + (to - from) * pow(t / long, k)
		var q := pose_of(KNEEL, q0 + t)
		var p: Dictionary = walk.call(c)
		var travel := speed * (c - from) + off
		p[-1] += fore * travel * m
		var w := on([[0.06 * long, 0.0], [0.86 * long, 1.0]], t)
		var pf := [_footing(p, "L_"), _footing(p, "R_")]
		var x := q.duplicate()
		mixed(x, p, w)
		# Nose over toes: he leans into it as he pushes up, and is upright
		# again as he comes onto the walk.
		var lean := on([[0.0, 0.0], [0.36 * long, 1.0], [0.96 * long, 0.0]], t)
		x[-1] += fore * 0.05 * lean * m
		bend(x, leans * lean)
		look(x, -0.55 * leans * lean)
		# His carbine stays in both his hands all the way: where the knee has
		# it before his chest, over to where the walk has it, and his hands
		# on it as they are in the one and the other. (Each arm on its own
		# from the one pose to the other, they came apart on the way.)
		var hold := smoothstep(0.0, 0.15, w) * (1.0 - smoothstep(0.85, 1.0, w))
		if hold > 0.0:
			# (The carbine lies from his right fist to his left, whatever the
			# pose: that line is what goes over from the one to the other,
			# and each hand keeps to it as it had it. A line taken from the
			# way his right hand is turned was out by 40 degrees in the
			# poses of the hub's clips, and with it his left hand went under
			# his right on the way to a carry of ours: muzzle at the deck.)
			var gun_q := _fists(q)
			var gun_p := _fists(p)
			var gun := chest(x) * (chest(q).affine_inverse() * gun_q).interpolate_with(chest(p).affine_inverse() * gun_p, w)
			var rq := _hand_of(q, "R_")
			var rp := _hand_of(p, "R_")
			var lq := _hand_of(q, "L_")
			var lp := _hand_of(p, "L_")
			var iq := gun_q.basis.inverse()
			var ip := gun_p.basis.inverse()
			var on_it: Vector3 = (gun_q.affine_inverse() * (lq[0] as Vector3)).lerp(gun_p.affine_inverse() * (lp[0] as Vector3), w)
			var elbows := [elbow_of(x, "R_"), elbow_of(x, "L_")]
			var fingers := {}
			for i in x:
				if i != -1 and b._sk.get_bone_name(i).contains("Finger"):
					fingers[i] = x[i]
			hand(x, "R_", gun.origin, gun.basis * (iq * (rq[1] as Vector3)).slerp(ip * (rp[1] as Vector3), w), gun.basis * (iq * (rq[2] as Vector3)).slerp(ip * (rp[2] as Vector3), w), elbows[0], ON_GRIP, hold)
			hand(x, "L_", gun * on_it, gun.basis * (iq * (lq[1] as Vector3)).slerp(ip * (lp[1] as Vector3), w), gun.basis * (iq * (lq[2] as Vector3)).slerp(ip * (lp[2] as Vector3), w), elbows[1], ON_FORE, hold)
			for i in fingers:
				x[i] = fingers[i]
		# His left boot stays down where it is; his right leaves its toe and
		# comes through.
		var ur := on([[0.3 * long, 0.0], [0.74 * long, 1.0]], t)
		var feet := [w, ur]
		for i in 2:
			var a: Array = q_feet[i]
			var e: Array = pf[i]
			var f: float = feet[i]
			var at_: Vector3 = (a[0] as Vector3).lerp(e[0], f)
			if i == 1:
				at_ += up * 0.035 * sin(PI * f) * m
			_step(x, ["L_", "R_"][i], at_, (a[1] as Quaternion).slerp(e[1], f), (a[2] as Vector3).lerp(e[2], f))
		var rooted := travel * w
		x[-1] -= fore * rooted * m
		poses.append(x)
		gone.append(rooted)
	return [poses, gone]


## A hand as a pose has it: [the middle of its palm, the way its fingers lie,
## the way its palm faces] (what hand() takes).
func _hand_of(p: Dictionary, side: String) -> Array:
	var i := bone(side + "Hand")
	var d: Quaternion = (b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()
	var flat0: Array = b._palm(side)
	var along := _own(d * (flat0[0] as Vector3)).normalized()
	var palm := _own(d * (flat0[1] as Vector3)).normalized()
	return [spot_of(p, side + "Hand") + along * 0.075 + palm * b.PALM, along, palm]


## The line his carbine lies along in a pose: from the middle of his right
## palm (where this is) to the middle of his left (the way its -z looks), the
## top of it to the top of his chest.
func _fists(p: Dictionary) -> Transform3D:
	var r: Vector3 = _hand_of(p, "R_")[0]
	var l: Vector3 = _hand_of(p, "L_")[0]
	return Transform3D(Basis.looking_at(l - r, chest(p).basis.y), r)


## The walks a man gets up into: [clip, from, to, seconds, m/s].
const RISE_WALKS := {
	"go": ["loco/walk_forward", 0.355, 0.78, 0.96, 1.65],
	"low": ["loco/walk_crouching_forward", 0.44, 0.78, 0.9, 1.9],
}


func _rise_into(kind: String) -> Array:
	var r: Array = RISE_WALKS[kind]
	var clip := String(r[0])
	var made := _rises(func(c: float) -> Dictionary: return pose_of(clip, c), float(r[1]), float(r[2]), float(r[3]), float(r[4]))
	notes["leave"] = float(r[2])
	notes["speed"] = float(r[4])
	notes["root"] = _root((made[1] as Array).map(func(d: float) -> Vector3: return Vector3(0.0, 0.0, d)))
	return made[0]


## A trooper up off his knee into loco/walk_forward, his rifle up: 0.96 s. The
## walk goes on from the note "leave" at "speed"; his way is in "root".
func rise_go() -> Array:
	return _rise_into("go")


## ... and into loco/walk_crouching_forward, low: 0.9 s.
func rise_low() -> Array:
	return _rise_into("low")


## His carbine in his right hand alone, down before his right leg, as his left
## is at his helmet.
const ONE_LOW := [Vector3(-0.2, 1.0, 0.24), Vector3(0.2, -0.78, 0.6), Vector3(0.1, 0.62, 0.78)]
const RISE_LONG := 1.04
const COMMS_ON := [0.5, 1.95]    ## his fingers are on his comlink from, to (seconds after he is up)

## Their leader up off his knee and after his men at a walk, two fingers of
## his left hand to the comlink on his helmet as he goes (Casper: "he gets up
## and begins walking while he uses his comms"). shuttle/walk_rifle's walk,
## his carbine low in his right hand while his left is up. 4.6 s; his way is in
## "root" (CineSteps.root_at), and the walk goes on from "leave" at "speed".
## "arms": from when the carbine is where the note "gun" has it; "free": when
## it is his own again; "press", "off": his fingers on the comlink.
func rise_comms() -> Array:
	var walk := "shuttle/walk_rifle"
	var whole: float = b._clip(walk).length
	var speed := float(b._clip(STROLL).get_meta("speed"))
	var from := 0.52
	var to := 1.12
	var made := _rises(func(c: float) -> Dictionary: return pose_of(walk, c), from, to, RISE_LONG, speed, 0.0, 8.0)
	var poses: Array = made[0]
	var gone: Array = made[1]
	var long := 4.6
	var up_at := RISE_LONG
	notes["arms"] = up_at - 0.1
	notes["press"] = up_at + float(COMMS_ON[0])
	notes["off"] = up_at + float(COMMS_ON[1])
	notes["free"] = up_at + float(COMMS_ON[1]) + 0.62
	notes["speed"] = speed
	var out := []
	var root := []
	var guns := []
	for j in int(long * FPS) + 1:
		var t := j / FPS
		var p: Dictionary
		var far: float
		if j < poses.size():
			p = poses[j]
			far = gone[j]
		else:
			var c := to + (t - RISE_LONG)
			p = pose_of(walk, c)
			far = float(gone[-1]) + speed * (t - RISE_LONG)
		var a := t - up_at
		# His left hand: up as he comes onto his feet, on it, a word, and down.
		var u := on([[-0.14, 0.0], [COMMS_ON[0], 1.0], [COMMS_ON[1], 1.0], [COMMS_ON[1] + 0.52, 0.0]], a)
		var press := on([[COMMS_ON[0], 0.0], [COMMS_ON[0] + 0.08, 1.0], [COMMS_ON[0] + 0.22, 0.0]], a) + on([[COMMS_ON[1] - 0.14, 0.0], [COMMS_ON[1] - 0.06, 1.0], [COMMS_ON[1] + 0.05, 0.0]], a)
		bend(p, 2.0 * u, 3.5 * u, 1.0 * u)
		look(p, on([[-0.1, 0.0], [0.45, 7.0], [0.9, 3.0], [1.05, 6.5], [1.22, 2.5], [1.9, 3.0], [2.4, 0.0]], a), on([[-0.1, 0.0], [0.42, 7.0], [1.0, -3.0], [1.9, -5.0], [2.5, 0.0]], a), 4.0 * u)
		# His carbine: down into his right hand alone once his left has left
		# it, and up again before that hand is back.
		var one := on([[0.02, 0.0], [0.46, 1.0], [COMMS_ON[1] - 0.05, 1.0], [COMMS_ON[1] + 0.36, 0.0]], a)
		var x := carried(p, lies(ON_THE_MOVE)).interpolate_with(carried(p, lies(ONE_LOW)), one)
		grip(p, x, on([[-0.3, 0.0], [0.0, 1.0]], a), ON_GRIP, CARRY_ELBOW.lerp(Vector3(-0.5, -0.5, -0.75), one))
		_to_comlink(p, u, press)
		guns.append(x)
		out.append(p)
		root.append(Vector3(0.0, 0.0, far))
	notes["leave"] = fposmod(to + (long - RISE_LONG), whole)
	notes["gun"] = guns
	notes["root"] = _root(root)
	return out



## --- Up into a gunship ---------------------------------------------------------

## A line of places gone through without a stop at any of them (its two ends
## apart): [[seconds, place], ...].
static func flow(line: Array, t: float) -> Vector3:
	var n := line.size()
	if t <= float(line[0][0]):
		return line[0][1]
	for i in n - 1:
		var t0 := float(line[i][0])
		var t1 := float(line[i + 1][0])
		if t < t1:
			var p0: Vector3 = line[i][1]
			var p1: Vector3 = line[i + 1][1]
			var m0 := Vector3.ZERO if i == 0 else (p1 - (line[i - 1][1] as Vector3)) / (t1 - float(line[i - 1][0]))
			var m1 := Vector3.ZERO if i == n - 2 else ((line[i + 2][1] as Vector3) - p0) / (float(line[i + 2][0]) - t0)
			var h := t1 - t0
			var u := (t - t0) / h
			var u2 := u * u
			var u3 := u2 * u
			return p0 * (2.0 * u3 - 3.0 * u2 + 1.0) + m0 * h * (u3 - 2.0 * u2 + u) + p1 * (3.0 * u2 - 2.0 * u3) + m1 * h * (u3 - u2)
	return line[n - 1][1]


## Her floor is half a metre off the deck: nobody in armour walks up that as
## up a stair. The recordings (a man stepping up onto a box, "step_up" and
## "step_up_2" of tools/bake_free.gd) give his legs and his hips; his arms hung
## dead still at his sides in them from the first frame to the last, so a man
## came off his run and his arms dropped (Casper, Dec 24: "their arms snap
## beside them ... make their arms and bodies look natural as if theyre
## actually heaving themselves up"). His back, his head and both his arms
## are worked here, on top of the recording, two ways.
## `at`: when his knee starts up, his boot is on her floor, he starts to push
## and he is up (seconds of the recording).

## The one whose left boot goes up first: his free hand comes down on that
## thigh as it rises and he pushes himself up off it, his rifle swung up
## before his other hip against it.
func heave_knee(poses: Array, _root: PackedFloat32Array) -> void:
	var at := [0.8, 1.2, 1.5, 1.9]
	for j in poses.size():
		var t := j / FPS
		var p: Dictionary = poses[j]
		var in_it := on([[at[0] - 0.2, 0.0], [at[2] - 0.04, 1.0], [at[3] + 0.02, 0.1]], t)
		bend(p, 13.0 * in_it, 5.0 * in_it, 4.0 * in_it)
		# (down at her sill as his boot goes for it, and up into her as he comes)
		look(p, on([[at[0] - 0.35, 4.0], [at[0] + 0.1, 15.0], [at[1] + 0.05, 9.0], [at[2] + 0.1, -11.0], [at[3], -3.0]], t), -5.0 * in_it)
		# ---- his left hand: forward off his run, onto his thigh above the knee
		var sh := spot_of(p, "L_UpperArm")
		var free := sh + flow([[0.3, Vector3(0.01, -0.44, 0.06)], [0.62, Vector3(-0.03, -0.36, 0.21)], [at[1], Vector3(-0.03, -0.33, 0.26)], [at[3] + 0.05, Vector3(0.05, -0.5, 0.05)]], t)
		var hip := spot_of(p, "L_Thigh")
		var knee := spot_of(p, "L_Calf")
		var down := (knee - hip).normalized()
		var top := (Vector3(0.0, 1.0, 0.0) - down * down.y).normalized()
		var on_it := on([[at[0] + 0.02, 0.0], [at[1] - 0.04, 1.0], [at[3] - 0.2, 1.0], [at[3] + 0.04, 0.0]], t)
		var pressed := hip.lerp(knee, 0.7) + top * THIGH_R + Vector3(-0.012, 0.0, 0.0)
		var along := Vector3(-0.1, -0.55, 0.83).lerp(down + Vector3(-0.22, 0.0, 0.0), on_it)
		var palm := Vector3(-0.92, -0.2, -0.33).lerp(-top, on_it)
		var elbow := Vector3(0.4, -0.3, -0.86).lerp(Vector3(0.82, 0.1, -0.56), on_it)
		hand(p, "L_", free.lerp(pressed, on_it), along, palm, elbow, curls(LOOSE_FIST, ON_THIGH, on_it))
		# ---- his right, with the rifle: up before his hip as his knee comes up,
		# back down past it as he drives
		_trails(p, flow([[0.3, Vector3(-0.05, -0.47, -0.08)], [0.62, Vector3(-0.05, -0.47, -0.05)], [at[1], Vector3(-0.03, -0.3, 0.19)], [at[2], Vector3(-0.03, -0.28, 0.21)], [at[3] + 0.05, Vector3(-0.06, -0.5, -0.01)]], t),
			Vector3(-0.35, -0.3, -0.9))


## The other: his right boot goes up first, the rifle lifted back clear of
## that knee, and his free arm thrown forward as he leans in and pulled down
## past him as he comes up.
func heave_swing(poses: Array, _root: PackedFloat32Array) -> void:
	var at := [0.9, 1.3, 1.55, 2.0]
	for j in poses.size():
		var t := j / FPS
		var p: Dictionary = poses[j]
		var in_it := on([[at[0] - 0.2, 0.0], [at[2] - 0.04, 1.0], [at[3] + 0.02, 0.1]], t)
		bend(p, 12.0 * in_it, -6.0 * in_it, -3.0 * in_it)
		look(p, on([[at[0] - 0.35, 4.0], [at[0] + 0.1, 14.0], [at[1] + 0.05, 8.0], [at[2] + 0.1, -11.0], [at[3], -3.0]], t), 7.0 * in_it)
		var sh := spot_of(p, "L_UpperArm")
		var reach := on([[at[0] - 0.1, 0.0], [at[1] + 0.05, 1.0], [at[2], 1.0], [at[3], 0.0]], t)
		var free := sh + flow([[0.3, Vector3(0.05, -0.46, -0.02)], [0.62, Vector3(0.06, -0.45, -0.11)], [at[1], Vector3(-0.1, -0.22, 0.3)], [at[2], Vector3(-0.09, -0.2, 0.34)], [at[3], Vector3(0.04, -0.44, -0.12)], [at[3] + 0.3, Vector3(0.04, -0.5, 0.03)]], t)
		hand(p, "L_", free, Vector3(-0.1, -0.55, 0.83).lerp(Vector3(-0.25, 0.45, 0.86), reach), Vector3(-0.92, -0.2, -0.33).lerp(Vector3(-0.9, -0.3, -0.3), reach),
			Vector3(0.3, -0.3, -0.9).lerp(Vector3(0.12, -0.9, -0.42), reach), LOOSE_FIST)
		_trails(p, flow([[0.3, Vector3(-0.05, -0.44, 0.1)], [0.62, Vector3(-0.05, -0.43, 0.15)], [at[1], Vector3(-0.08, -0.36, -0.08)], [at[2], Vector3(-0.08, -0.35, -0.1)], [at[3], Vector3(-0.07, -0.5, 0.04)], [at[3] + 0.3, Vector3(-0.06, -0.5, 0.02)]], t),
			Vector3(-0.18, -0.12, -0.98))


const THIGH_R := 0.098          # from the middle of his thigh to the middle of a palm laid on its plate
const LOOSE_FIST := [0.5, 0.55, 0.62, 0.68, 0.72]
const ON_THIGH := [0.25, 0.2, 0.22, 0.26, 0.32]
## (DropOff.TRAIL and TRAIL_SWING: the way a rifle trailed in the one hand
## points, which the game gives it whatever his hand does)
const TRAIL_WAY := Vector3(0.0, -0.9, 0.38)
const TRAIL_SWINGS := 0.9

## His right hand, the rifle trailed in it, at a place from his shoulder: his
## fist turned as its grip is.
func _trails(p: Dictionary, from_shoulder: Vector3, elbow: Vector3) -> void:
	var way_down := (TRAIL_WAY + Vector3(0.0, 0.0, TRAIL_SWINGS * from_shoulder.z)).normalized()
	var g := Basis.looking_at(way_down, Vector3(0.0, 0.35, 1.0))
	hand(p, "R_", spot_of(p, "R_UpperArm") + from_shoulder, g * GRIP_FINGERS, -g.x, elbow, ON_GRIP)


## --- Round to face the way he rides --------------------------------------------

## The recordings of a man who turns about ("about_left" and the rest of
## tools/bake_free.gd's turns): theirs let his arms hang locked straight and
## watched the floor all the way round, which on a soldier reads as arms
## snapped to his sides. Here his head goes up and round ahead of him (he looks
## where he is turning to before his body is there), his chest after it, and
## his arms hang as arms do: a little bent, his hands before his hips, slow to
## follow his body round. `rifle`: his right hand has one trailed in it.
func easy_about(poses: Array, root: PackedFloat32Array) -> void:
	_easy_turn(poses, root, true)


func easy_turn(poses: Array, root: PackedFloat32Array) -> void:
	_easy_turn(poses, root, false)


const HANGS := 0.535          # shoulder to wrist, his elbow easy (0.547 is his arm out straight)
const HUNG_LOW := Vector3(0.0, -0.82, 0.57)          # (DropOff.LOW_WAY)

func _easy_turn(poses: Array, root: PackedFloat32Array, rifle: bool) -> void:
	var n := poses.size()
	# (how far behind his body his arms are as it comes round)
	var behind := PackedFloat32Array()
	var slow := root[2]
	for j in n:
		slow += (root[j * 4 + 2] - slow) * (1.0 - exp(-1.0 / (FPS * 0.14)))
		behind.append(slow - root[j * 4 + 2])
	for j in n:
		var p: Dictionary = poses[j]
		# (where he will be facing a third of a second on)
		var lead := clampf(rad_to_deg(root[mini(j + 10, n - 1) * 4 + 2] - root[j * 4 + 2]), -26.0, 26.0)
		bend(p, -3.0, 0.3 * lead)
		look(p, -13.0, 0.5 * lead)
		for side in ["L_", "R_"]:
			var out := 1.0 if side == "L_" else -1.0
			var sh := spot_of(p, side + "UpperArm")
			var v := (spot_of(p, side + "Hand") - sh).normalized().rotated(Vector3(1.0, 0.0, 0.0), deg_to_rad(-7.0)) * HANGS
			var to := sh + v
			to = Vector3(to.x, 0.0, to.z).rotated(Vector3.UP, 0.8 * behind[j]) + Vector3(0.0, to.y, 0.0)
			var elbow := Vector3(out * 0.25, -0.2, -0.95)
			if rifle and side == "R_":
				var g := Basis.looking_at(HUNG_LOW, Vector3(0.0, 0.35, 1.0))
				var along := g * GRIP_FINGERS
				hand(p, side, to + along * 0.075, along, -g.x, elbow, ON_GRIP)
			else:
				var along := Vector3(-out * 0.08, -0.93, 0.36).normalized()
				hand(p, side, to + along * 0.075, along, Vector3(-out * 0.9, 0.05, -0.42), elbow, EASY)


## --- Their leader into the gunship: round in the air ---------------------------

## Their leader ran in, landed on one leg still going forward, and then had to
## come round more than a quarter turn and a step to his left on the spot: no
## turn we have does that, and what was made of them tipped his hips and left
## his boots pointing the way he came (Casper: "his hips and body all contorts
## and look a bit weird"). A man who jumps in to face his men comes round IN
## THE AIR. CMU 91_51 is a man who jumps a metre forward and a quarter turn to
## his left, landing on both feet: "board/leap_in" is the run-in and take-off
## of "board/leap_2" (the others' leap), his legs gathered under him over the
## second half of the flight into that recording's, and its landing down to
## the bottom of his knees' give; "board/land_in" is the rest of it, up and
## round the last of the turn, his rifle let down into the one hand.
##
## Seconds of "board/leap_in": his boot leaves the deck, he is down on her
## floor (CineHangar.WAYS_IN's "lift" for it), and the clip ends.
const IN_OFF := 0.45
const IN_LAND := 1.0
const IN_SPLIT := 1.1
## How far he flies (metres, his hips, take-off to touchdown): the recording's
## man jumped from a stand, he comes at a run. What the scene is off by is put
## in while he is off the ground (CineHangar: "flight").
const IN_FAR := 1.1
## Her floor over the deck (CineHangar.FLOOR_UP), and how he gets up there:
## as a thing thrown does, with so much fall in it (metres he would drop in
## the time, were he not going up: 1.13 is the earth's). Casper: "his jump is
## a little high": at 1.0 his hips top out a hand under where they stand.
const IN_UP := 0.49
const IN_FALL := 1.0
## His legs go from the one recording's to the other's between these.
const IN_GATHER := [0.6, 0.92]
## His boots are no nearer her floor than this on the way: from when, at its
## most by when, and how much (metres under his ankles over what they stand
## at, IN_SOLE).
const IN_TUCK := [0.66, 0.83, 0.14]
const IN_SOLE := 0.118

func leap_in(poses: Array, root: PackedFloat32Array) -> void:
	var run: PackedFloat32Array = b._clip(LEAP_ON).get_meta("root")
	var jump := root.duplicate()
	var n := poses.size()
	var keep := int(round(IN_SPLIT * FPS)) + 1
	var h_run: float = pose_of(LEAP_ON, 0.0)[-1].y
	var h_jump: float = poses[0][-1].y
	var stands := h_jump + jump[(n - 1) * 4 + 3] * m
	var off := _rooted(run, IN_OFF)
	var j_off := _rooted(jump, IN_OFF)
	var j_land := _rooted(jump, IN_LAND)
	var before := _rooted(run, IN_OFF - 0.15)
	var way_on := Vector2(off[0] - before[0], off[1] - before[1]).normalized()
	var round := float(off[2]) - float(j_off[2])
	var d0 := h_run + float(off[3]) * m
	var d1 := IN_UP * m + h_jump + float(j_land[3]) * m
	var fall := IN_FALL * m
	for j in keep:
		var c := j / FPS
		var r := _rooted(run, c)
		var q := _rooted(jump, c)
		# ---- where he is over the ground, and the way he is turned
		var at := Vector2(r[0], r[1])
		var turned := float(r[2])
		if c > IN_OFF:
			var s := minf((c - IN_OFF) / (IN_LAND - IN_OFF), 1.0)
			at = Vector2(off[0], off[1]) + way_on * IN_FAR * s
			if c > IN_LAND:
				var on := Vector2(q[0] - j_land[0], q[1] - j_land[1])
				at += Vector2(on.x * cos(round) + on.y * sin(round), -on.x * sin(round) + on.y * cos(round))
			turned = float(off[2]) + float(q[2]) - float(j_off[2])
		# ---- how high his hips are over the deck: the run's, a throw's, the
		# landing's
		var s := (c - IN_OFF) / (IN_LAND - IN_OFF)
		var thrown := d0 + (d1 - d0 + fall) * s - fall * s * s
		var high := lerpf(h_run + float(r[3]) * m, thrown, smoothstep(IN_OFF - 0.03, IN_OFF + 0.07, c))
		high = lerpf(high, IN_UP * m + h_jump + float(q[3]) * m, smoothstep(IN_LAND - 0.07, IN_LAND + 0.03, c))
		# (what of that is his pose's and what the scene lifts him by)
		var own := lerpf(h_run, stands, smoothstep(IN_OFF, 0.9, c))
		var x := clampf((c - IN_OFF) / (IN_LAND - IN_OFF), 0.0, 1.0)
		var lifted := IN_UP * x * x * x * (10.0 + x * (-15.0 + 6.0 * x))
		root[j * 4] = at.x
		root[j * 4 + 1] = at.y
		root[j * 4 + 2] = turned
		root[j * 4 + 3] = (high - own) / m - lifted
		# ---- his body: the run's, and from the middle of the flight the
		# jump's, the rifle in both hands before his chest still
		var p := pose_of(LEAP_ON, minf(c, b._clip(LEAP_ON).length))
		var w := smoothstep(IN_GATHER[0], IN_GATHER[1], c)
		if w > 0.0:
			var land: Dictionary = poses[j]
			var gun := carried(land, lies(AT_A_RUN), SPRINT)
			grip(land, gun, 1.0, ON_GRIP, CARRY_ELBOW)
			fore_end(land, gun, 1.0)
			mixed(p, land, w)
		p[-1].y = own
		# ---- his boots: the recording's man came down from higher, his legs
		# hanging; up onto her floor on so low a throw they would skim it for
		# the last quarter second. His knees come up under him as he crosses
		# her sill, and his boots go down for her floor at the last.
		if c > IN_TUCK[0] and c < IN_LAND:
			var over := IN_TUCK[2] * smoothstep(IN_TUCK[0], IN_TUCK[1], c) - 0.4 * (1.0 - smoothstep(IN_TUCK[0] - 0.04, IN_TUCK[0] + 0.08, c))
			if c > IN_TUCK[1]:
				var u := (c - IN_TUCK[1]) / (IN_LAND - IN_TUCK[1])
				over = IN_TUCK[2] * (1.0 - u * u)
			var least := own - high + (IN_UP + IN_SOLE + over) * m
			for side in ["L_", "R_"]:
				var foot := _footing(p, side)
				var is_at: Vector3 = foot[0]
				# (the higher of the two, without a corner where they cross)
				var d := (is_at.y - least) / (0.03 * m)
				var up_to := least + 0.03 * m * log(1.0 + exp(clampf(d, -30.0, 30.0)))
				if up_to > is_at.y + 0.0005 * m:
					_step(p, side, Vector3(is_at.x, up_to, is_at.z), foot[1], foot[2])
		poses[j] = p
	poses.resize(keep)
	root.resize(keep * 4)
	notes["off"] = IN_OFF
	notes["land"] = IN_LAND


## The rest of that landing: up out of it and round the last of his turn. Its
## pose stands as high as he ends, and what he is under that is in the way he
## goes (see bake_free.gd's "root"), so that he ends on her floor and not over
## it.
const IN_STANCE := "hub/unarmed_idle"
const IN_SETTLES := [0.3, 0.92]
const IN_STEPS := [[0.32, 0.58], [0.56, 0.82]]
const IN_UPRIGHT := [0.0, 0.12, 2.0]
const IN_LOOKS_DOWN := 8.0
const IN_STEP_UP := 0.045

func land_in(poses: Array, root: PackedFloat32Array) -> void:
	var n := poses.size()
	var rises := root[(n - 1) * 4 + 3]
	for j in n:
		root[j * 4 + 3] -= rises
		poses[j][-1].y += rises * m
	_easy_turn(poses, root, true)
	# The recording's man threw his shoulders back as he came up, to stop
	# himself: his hips out before his feet and his back arched over them,
	# which on a man in armour reads as a body bent the wrong way. Ours comes
	# up with his back over his hips (no further back than IN_UPRIGHT[2]
	# degrees forward of straight up) and takes his step.
	for j in n:
		var w := smoothstep(IN_UPRIGHT[0], IN_UPRIGHT[1], j / FPS)
		# (his head: _easy_turn lifts it, for men who watched the floor as
		# they turned. This one had his chin up already: he looks at where
		# he has come down, and up at his men as he rises)
		look(poses[j], 13.0 + IN_LOOKS_DOWN * (1.0 - smoothstep(0.1, 0.45, j / FPS)))
		for again in 2:
			var line := spot_of(poses[j], "Neck1") - spot_of(poses[j], "Pelvis")
			var short: float = IN_UPRIGHT[2] - rad_to_deg(atan2(line.z, line.y))
			if w > 0.0 and short > 0.0:
				bend(poses[j], short * w * (1.5 if again == 0 else 1.0))
	# The recording's man came down with his feet together and stood so. Ours
	# goes on to stand at his strap (IN_STANCE, as CineHangar plays it from
	# its beginning): he steps out into that as he comes up, the boot with
	# further to go first, and the clip ends as that one begins.
	var idle := pose_of(IN_STANCE, 0.0)
	var ends := {"L_": _footing(idle, "L_"), "R_": _footing(idle, "R_")}
	var last := {"L_": _footing(poses[n - 1], "L_"), "R_": _footing(poses[n - 1], "R_")}
	var order := ["L_", "R_"]
	if (last["R_"][0] as Vector3).distance_to(ends["R_"][0]) > (last["L_"][0] as Vector3).distance_to(ends["L_"][0]):
		order = ["R_", "L_"]
	for j in n:
		var c := j / FPS
		var p: Dictionary = poses[j]
		var feet := {"L_": _footing(p, "L_"), "R_": _footing(p, "R_")}
		mixed(p, idle, smoothstep(IN_SETTLES[0], IN_SETTLES[1], c))
		for k in 2:
			var side: String = order[k]
			var u := smoothstep(IN_STEPS[k][0], IN_STEPS[k][1], c)
			var at: Vector3 = (feet[side][0] as Vector3).lerp(ends[side][0], u) + up * (IN_STEP_UP * m * 4.0 * u * (1.0 - u))
			_step(p, side, at, (feet[side][1] as Quaternion).slerp(ends[side][1], u), (feet[side][2] as Vector3).lerp(ends[side][2], u).normalized())
	notes["steps"] = {order[0].substr(0, 1).to_lower(): IN_STEPS[0], order[1].substr(0, 1).to_lower(): IN_STEPS[1]}


## Where a recording's "root" has him at a moment of it: [left, ahead, turn, up].
func _rooted(root: PackedFloat32Array, c: float) -> Array:
	var last := root.size() / 4 - 1
	var f := clampf(c * FPS, 0.0, float(last))
	var i := mini(int(f), maxi(last - 1, 0))
	var u := f - i
	var out := []
	for k in 4:
		out.append(lerpf(root[i * 4 + k], root[mini(i + 1, last) * 4 + k], u))
	return out
