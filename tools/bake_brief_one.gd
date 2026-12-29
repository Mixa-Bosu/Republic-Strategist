extends "res://tools/bake_moves.gd"
## The leaders of the first and the third detachment in the briefing (scripts/cine/cine_brief.gd). For tools/bake_free.gd
## ("brief_one/<name>" in its table), saved as assets/anims/brief_one.res.
##
## Who stands: his breathing and his small sways are an idle's, his weight goes
## from leg to leg over boots that never move, his arms hang from his shoulders
## with the elbows a little out. Who goes: his steps are written down boot by
## boot (when it leaves the deck, when it is down, where), and where his hips are
## and how he is turned follows from them (_goes).

const BASE := "hub/unarmed_idle"
const SOLE := 0.118                     # his ankle over the sole of a boot that stands
const BALL := Vector3(0.0, -0.09, 0.135)       # from there to where the boot bends, and to its heel
const HEEL := Vector3(0.0, -0.118, -0.055)
const HIPS_AHEAD := 0.063               # how far ahead of his own middle his hips are as he stands
const THUMB_IN := [0.45, 0.5, 0.56, 0.62, 0.66]


## --- Standing ---------------------------------------------------------------

## An idle, there and back so that it has no seam in `round` seconds.
func _idle(t: float, round: float, from := 0.5, long := 5.0) -> Dictionary:
	return pose_of(BASE, from + long * (0.5 - 0.5 * cos(TAU * t / round)))


## His hips over to one leg (`w`: 1 the left, -1 the right): the hip he stands on
## is up, the other knee eases, and his back makes up for it.
func _weight(p: Dictionary, w: float, way_: float, tilts := 3.2) -> void:
	p[-1] += (left * way_ * w - up * 0.004 * absf(w)) * m
	turn(p, "Pelvis", 0.0, -2.0 * w, -tilts * w)
	turn(p, "Spine", 0.0, 1.0 * w, 0.55 * tilts * w)
	turn(p, "Spine1", 0.0, 1.0 * w, 0.6 * tilts * w)


## A boot: `at` = where it stands (his own space, y = how high the ground is
## there), the way it points (degrees to his left), and how it is tipped: its
## heel up over its ball, or (under 0) its toe up over its heel.
func _boot(p: Dictionary, s: String, at_: Vector3, yaw: float, tip := 0.0, knee_out := 0.0) -> void:
	var y := deg_to_rad(yaw)
	var piv := BALL if tip > 0.0 else HEEL
	var a := at_ + Vector3(0.0, SOLE, 0.0) + (piv - piv.rotated(Vector3.RIGHT, deg_to_rad(tip))).rotated(Vector3.UP, y)
	var q := Quaternion(up, y) * Quaternion(left, deg_to_rad(tip))
	var i := bone(s + "Foot")
	var me := 1.0 if s == "L_" else -1.0
	var k := y + deg_to_rad(me * knee_out)
	_step(p, s, spot(a), q * b._rest_w[i], way(Vector3(sin(k), 0.0, cos(k))))
	var toe := bone(s + "Toe0")
	var flat := Quaternion(up, y) * Quaternion(left, deg_to_rad(minf(tip, maxf(tip - 42.0, 0.0)))) * (b._rest_w[toe] as Quaternion)
	p[toe] = ((b._stand(p)[1][i] as Quaternion).inverse() * flat).normalized()


## How far round to his left his shoulders are (radians).
func _shoulders(p: Dictionary) -> float:
	var d := spot_of(p, "L_UpperArm") - spot_of(p, "R_UpperArm")
	return atan2(-d.z, d.x)


## An arm that hangs: his wrist from his shoulder (x: away from him, y up, z
## ahead, turned with his shoulders), his elbow out so far and back, his palm to
## his thigh and `back` of the way behind him.
func _hangs(p: Dictionary, side: String, v: Vector3, elbow: Vector3, curl: Array, back := 0.45, w := 1.0) -> void:
	var me := 1.0 if side == "L_" else -1.0
	var y := _shoulders(p)
	var wrist := spot_of(p, side + "UpperArm") + Vector3(me * v.x, v.y, v.z).rotated(Vector3.UP, y)
	var out := Vector3(me * elbow.x, elbow.y, elbow.z).rotated(Vector3.UP, y)
	var palm := Vector3(-me, 0.0, -back).normalized().rotated(Vector3.UP, y)
	_wrist(p, side, wrist, Vector3(-me * 0.12, -1.0, 0.1), palm, out, curl, w)


## His wrist at a place, his hand going on the way his forearm does (`bent`: so
## much of the way towards `along` from there, 0 to 1).
func _wrist(p: Dictionary, side: String, wrist: Vector3, along: Vector3, palm: Vector3, elbow: Vector3, curl: Array, w := 1.0, bent := 0.35) -> void:
	along = along.normalized()
	var sh := spot_of(p, side + "UpperArm")
	var mid: Vector3 = b._bend(p, side, spot(wrist), way(elbow))[1]
	var d := mid - Vector3(b._at(VB + "Pelvis").x, 0.0, b._at(VB + "Pelvis").z)
	var joint := Vector3(d.dot(left), d.y, d.dot(fore)) / m + Vector3(0.0, 0.0, AHEAD)
	var arm := (wrist - joint).normalized()
	var his := arm.slerp(along, bent).normalized() if arm.dot(along) > -0.99 else arm
	palm = (palm - his * palm.dot(his)).normalized()
	hand(p, side, wrist + his * 0.075 + palm * b.PALM, his, palm, elbow, curl, w)


## The first detachment's leader, listening: upright, his weight on his right
## leg, his elbows out and his hands half shut before his belt. His eyes go from
## the one who talks to the map as it comes up (0.5), back to him (2.2), over to
## the one beside him (5), the map (6.4) and him again. 10 s, round and round.
const ONE_LONG := 10.0
const ONE_FEET := {"L_": [Vector3(0.150, 0.0, 0.085), 17.0], "R_": [Vector3(-0.105, 0.0, 0.0), -11.0]}
const ONE_L := Vector3(0.115, -0.478, 0.095)
const ONE_R := Vector3(0.125, -0.486, 0.065)

func listens() -> Array:
	var out := []
	for j in int(ONE_LONG * FPS) + 1:
		var t := j / FPS
		var w := on([[0.0, -0.75], [3.3, -0.85], [4.9, 0.6], [7.3, 0.7], [8.7, -0.7], [10.0, -0.75]], t)
		var eyes := _through_loop([[0.0, -27.0], [0.42, -27.0], [0.86, -8.0], [1.95, -11.0], [2.4, -25.0], [3.6, -21.0], [4.75, -23.0], [5.2, -39.0], [6.2, -36.0], [6.75, -5.0], [7.9, -8.0], [8.4, -24.0], [10.0, -27.0]], t)
		var chin := _through_loop([[0.0, 0.5], [0.38, 0.0], [0.8, 12.0], [1.95, 10.0], [2.36, 1.0], [3.5, 1.5], [3.78, 6.5], [4.1, 0.5], [4.7, 1.0], [5.15, -1.0], [6.2, 1.0], [6.7, 11.5], [7.9, 9.5], [8.35, 0.0], [9.2, 1.5], [10.0, 0.5]], t)
		var over := _through_loop([[0.0, -1.0], [0.9, 2.0], [2.5, -1.5], [3.9, 2.5], [5.2, -3.5], [6.8, 1.5], [8.4, -2.0], [10.0, -1.0]], t)
		out.append(_stood(t, ONE_LONG, w, eyes, chin, over, ONE_FEET, [ONE_L, ONE_R], 1.0))
	return out


## ... the marks of a line that goes round.
func _through_loop(line: Array, t: float) -> float:
	return on(line, fposmod(t, float(line[-1][0])) if t > float(line[-1][0]) else t)


## Somebody who stands and looks about. `eyes`, `chin`, `over`: where his head is
## (to his left, down, tilted to his left); his chest comes a fifth of the way,
## most of it from his hips (his belly's plates gape if only his back turns).
const HIPS_TURN := 0.14

func _stood(t: float, round: float, w: float, eyes: float, chin: float, over: float, feet: Dictionary, arms: Array, own: float, up_ := 0.013, wide := 0.033, tilts := 3.2) -> Dictionary:
	var p := _idle(t, round)
	p[-1] += up * up_ * m
	_weight(p, w + 0.12 * drift(t, 1.7 * own, round), wide, tilts)
	turn(p, "Pelvis", 0.0, HIPS_TURN * eyes)
	p[-1] += fore * 0.007 * drift(t, 3.1 * own, round) * m
	var br := sin(TAU * t * roundf(round / 3.4) / round + own)
	bend(p, -1.2 - 0.9 * br + 0.12 * chin, (0.2 - HIPS_TURN) * eyes + 1.2 * drift(t, 0.7 * own, round), 0.0)
	look(p, chin + 0.9 * br + 1.0 * drift(t, 2.2 * own, round), 0.8 * eyes + 1.6 * drift(t, 4.4 * own, round), over + 1.0 * drift(t, 5.3 * own, round))
	for k in 2:
		var s: String = ["L_", "R_"][k]
		_boot(p, s, feet[s][0], feet[s][1])
		var lag := drift(t - 0.25 - 0.2 * k, (2.0 + 1.3 * k) * own, round)
		var v: Vector3 = arms[k] + Vector3(0.006 * lag + 0.004 * br, 0.004 * br, 0.010 * drift(t, (3.0 + 2.1 * k) * own, round))
		_hangs(p, s, v, Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.5 + 0.5 * drift(t, 6.0 + 2.0 * k, round)))
	return p


## His hips: where they are and how they are turned from the way they are at rest.
func _hips(p: Dictionary) -> Transform3D:
	var i := bone("Pelvis")
	var q: Quaternion = (b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()
	return Transform3D(Basis(_quat_own(q)), spot_of(p, "Pelvis"))


## His right hand on his belt, the thumb behind it and his fingers easy before it,
## his elbow out behind him. It goes where his hips go.
const ON_BELT := [Vector3(-0.088, 0.176, 0.118), Vector3(0.66, -0.74, 0.10), Vector3(0.12, -0.02, -0.99)]
const BELT_CURL := [0.30, 0.30, 0.36, 0.42, 0.48]

func _to_belt(p: Dictionary, w := 1.0) -> void:
	var x := _hips(p)
	var y := _shoulders(p)
	hand(p, "R_", x * (ON_BELT[0] as Vector3), x.basis * (ON_BELT[1] as Vector3), x.basis * (ON_BELT[2] as Vector3), Vector3(-0.80, -0.20, -0.56).rotated(Vector3.UP, y), BELT_CURL, w)


## The third detachment's leader: heavier, his boots apart, his arms down at his
## sides, his chin down at the map; one look across at who is talking.
const THREE_LONG := 10.5
const THREE_FEET := {"L_": [Vector3(0.185, 0.0, 0.055), 21.0], "R_": [Vector3(-0.17, 0.0, 0.02), -19.0]}
const THREE_L := Vector3(0.150, -0.492, 0.045)
const THREE_R := Vector3(0.140, -0.497, 0.070)

func stands() -> Array:
	var out := []
	for j in int(THREE_LONG * FPS) + 1:
		var t := j / FPS
		var w := on([[0.0, 0.35], [2.6, 0.5], [4.4, -0.45], [8.2, -0.55], [9.9, 0.35], [10.5, 0.35]], t)
		var eyes := _through_loop([[0.0, 26.0], [0.6, 25.0], [1.1, 9.0], [1.6, 11.0], [2.05, 40.0], [3.05, 42.0], [3.6, 25.0], [5.1, 23.0], [5.65, 41.0], [7.3, 38.0], [7.9, 7.0], [9.6, 9.0], [10.1, 25.0], [10.5, 26.0]], t)
		var chin := _through_loop([[0.0, 3.0], [0.55, 3.0], [1.05, 13.0], [1.6, 11.0], [2.0, 3.0], [3.0, 4.0], [3.5, 13.0], [5.1, 11.5], [5.6, 3.0], [6.2, 2.5], [6.45, 7.0], [6.8, 3.0], [7.3, 3.0], [7.85, 13.5], [9.6, 12.0], [10.05, 4.0], [10.5, 3.0]], t)
		var over := _through_loop([[0.0, 1.0], [1.2, -1.5], [2.2, 3.0], [3.8, -2.0], [5.8, 2.5], [8.0, -1.5], [10.5, 1.0]], t)
		out.append(_stood(t, THREE_LONG, w, eyes, chin, over, THREE_FEET, [THREE_L, THREE_R], 2.3, 0.007, 0.028))
	return out


## The two of them as the map comes up (0.5 s in). The first one's helmet comes
## round from who is talking to the droid as it lights up, then over and down to
## the map as his weight goes to his left leg, his arm after it. 2.7 s.
func sees() -> Array:
	var out := []
	for j in int(2.7 * FPS) + 1:
		var t := j / FPS
		var w := on([[0.0, -0.85], [0.55, -0.95], [1.42, 0.55], [2.7, 0.7]], t)
		var eyes := on([[0.0, -40.0], [0.36, -40.0], [0.80, 13.0], [1.06, 16.0], [1.40, 4.0], [2.0, 1.0], [2.7, -3.0]], t)
		var chin := on([[0.0, 0.0], [0.34, -0.5], [0.56, 5.0], [0.82, -3.0], [1.0, -2.0], [1.36, 14.0], [1.62, 12.0], [2.2, 13.5], [2.7, 12.0]], t)
		var over := on([[0.0, 1.5], [0.4, 1.5], [0.72, 4.0], [1.0, 1.0], [1.44, -9.0], [1.9, -7.0], [2.7, -8.0]], t)
		# (his arms hang behind as his hips go over, and swing in after them)
		var lag := on([[0.55, 0.0], [1.02, -1.0], [1.5, 0.55], [1.95, 0.0]], t)
		var l := ONE_L + Vector3(0.026 * lag, 0.004 * absf(lag), 0.022 * on([[0.7, 0.0], [1.3, 1.0], [2.2, 0.6]], t))
		var r := ONE_R + Vector3(-0.022 * lag, 0.0, -0.012 * on([[0.8, 0.0], [1.5, 1.0]], t))
		out.append(_stood(t, 8.1, w, eyes, chin, over, ONE_FEET, [l, r], 1.0, 0.013, 0.034))
	return out


## The third one's chin comes up as the light goes by him, he looks along it to
## the droid, and leans in over the map a little after the other. 2.7 s.
func sees_too() -> Array:
	var out := []
	for j in int(2.7 * FPS) + 1:
		var t := j / FPS
		var w := on([[0.0, 0.55], [0.9, 0.6], [1.75, -0.45], [2.7, -0.55]], t)
		var eyes := on([[0.0, 45.0], [0.5, 44.0], [0.96, -7.0], [1.2, -9.0], [1.62, 9.0], [2.2, 6.0], [2.7, 8.0]], t)
		var chin := on([[0.0, 2.0], [0.42, 2.5], [0.66, 4.5], [0.95, -5.0], [1.16, -4.0], [1.6, 13.0], [2.0, 11.5], [2.7, 12.5]], t)
		var over := on([[0.0, 2.0], [0.6, 1.0], [1.1, -2.0], [1.7, 3.0], [2.7, 2.0]], t)
		var leans := on([[1.05, 0.0], [1.85, 1.0]], t)
		var lag := on([[0.95, 0.0], [1.4, 1.0], [1.95, -0.4], [2.4, 0.0]], t)
		var p := _stood(t, 8.1, w, eyes, chin - 2.0 * leans, over, THREE_FEET, [THREE_L + Vector3(-0.022 * lag, 0.0, 0.016 * leans), THREE_R], 2.3, 0.007, 0.030)
		bend(p, 3.5 * leans)
		_to_belt(p)
		out.append(p)
	return out


## The first detachment's leader beside the second's: he looks ahead, turns his
## head to him as he starts to talk (0.8), hears him out with his head a little on
## one side, a small nod, and looks ahead again (3.2). 3.8 s.
func turns() -> Array:
	var out := []
	for j in int(3.8 * FPS) + 1:
		var t := j / FPS
		var w := on([[0.0, -0.6], [0.7, -0.7], [1.9, 0.35], [3.0, 0.4], [3.8, -0.1]], t)
		var eyes := on([[0.0, 46.0], [0.72, 47.0], [1.14, 69.0], [1.9, 64.0], [2.9, 66.0], [3.1, 65.0], [3.55, 46.0], [3.8, 44.0]], t)
		var chin := on([[0.0, -2.0], [0.6, -3.0], [0.9, 2.5], [1.3, -2.0], [1.85, -1.0], [2.12, 4.5], [2.42, -1.0], [3.1, -2.0], [3.34, 1.5], [3.7, -3.0]], t)
		var over := on([[0.0, 0.0], [0.8, 0.0], [1.35, 3.5], [2.6, 2.0], [3.2, 2.0], [3.7, -1.0]], t)
		out.append(_stood(t, 7.6, w, eyes, chin, over, ONE_FEET, [ONE_L + Vector3(0.01, 0.0, 0.0), ONE_R], 1.6, 0.013, 0.033, 1.8))
	return out


## --- Going --------------------------------------------------------------------

## A man who goes somewhere, by his boots. `at_` = where he stands and faces as
## the clip begins, in the scene's own marks (x, z, degrees); every place below
## is in those too. `steps` = {"L_": [[leaves, down, x, z, way, how high], ...],
## "R_": ...}, in seconds of the clip. Worked out from that, for each frame:
##   hips   over the boot he stands on as the other comes through, between the
##          two as it comes down; already on their way there before it leaves
##   yaw    between the two ways his boots point, a little ahead of them
##   up     onto a higher floor as he straightens the leg he has put there
class Way extends RefCounted:
	var at_: Vector3
	var steps := {}
	var stood := {}              ## side -> [x, z, way, how high] to begin with
	var hips := PackedVector2Array()
	var yaw := PackedFloat32Array()
	var high := PackedFloat32Array()


## Where a boot is at `t`: [x, z, way, how high the ground is it is on or over,
## how high it is over it, how it is tipped, is it standing].
func _boot_at(g: Way, s: String, t: float) -> Array:
	var was: Array = g.stood[s]
	for k in (g.steps[s] as Array).size():
		var st: Array = g.steps[s][k]
		var next := [st[2], st[3], st[4], st[5] if st.size() > 5 else 0.0]
		var far := Vector2(next[0] - was[0], next[1] - was[1])
		var ahead := far.dot(Vector2(sin(deg_to_rad(next[2])), cos(deg_to_rad(next[2]))))
		var off := clampf(far.length() / 0.75, 0.40, 1.0) * 40.0
		var toe_up := clampf(ahead / 0.7, 0.0, 1.0) * 15.0
		var climbs: float = next[3] - was[3]
		# (a boot that has far to turn does the first of it on its ball, as he
		# comes round over it)
		var round_: float = next[2] - was[2]
		var first := signf(round_) * clampf(0.5 * (absf(round_) - 40.0), 0.0, 45.0)
		off = maxf(off, 0.8 * absf(first))
		if climbs > 0.1:
			toe_up = 4.0
		if t < float(st[0]):
			# (his heel comes up before the boot leaves)
			var peel := smoothstep(float(st[0]) - 0.06 - 0.12 * off / 40.0, float(st[0]), t)
			return _on_ball(was, first * peel * peel) + [was[3], 0.0, off * peel * peel + _heel(g, s, k, t), true]
		if t < float(st[1]):
			was = _on_ball(was, first) + [was[3]]
			var u := (t - float(st[0])) / (float(st[1]) - float(st[0]))
			var e := smoothstep(0.0, 0.93, u)
			var tip := lerpf(off, -toe_up, smoothstep(0.0, 0.8, u))
			var turned: float = lerpf(was[2], next[2], smoothstep(0.05, 0.95, u))
			var y: float = lerpf(was[3], next[3], smoothstep(0.0, 0.62, u))
			var lift := (0.03 + 0.05 * clampf(far.length() / 0.7, 0.0, 1.0)) * sin(PI * pow(u, 1.1))
			if climbs > 0.1:
				# (straight up off the deck first, and only then on over her sill)
				e = smoothstep(0.09, 0.99, u)
				tip = lerpf(off, -toe_up, smoothstep(0.0, 0.7, u))
				y = lerpf(was[3], next[3], smoothstep(0.0, 0.42, u))
				lift = 0.07 * sin(PI * smoothstep(0.08, 1.0, u))
			return [lerpf(was[0], next[0], e), lerpf(was[1], next[1], e), turned, y, lift, tip, false]
		was = next
	return [was[0], was[1], was[2], was[3], 0.0, _heel(g, s, (g.steps[s] as Array).size(), t), true]


## A boot that has turned on its ball by so many degrees: [x, z, way].
static func _on_ball(stood: Array, by: float) -> Array:
	var a := deg_to_rad(stood[2])
	var c := deg_to_rad(stood[2] + by)
	return [stood[0] + BALL.z * (sin(a) - sin(c)), stood[1] + BALL.z * (cos(a) - cos(c)), stood[2] + by]


## Where a boot stands when he stands at (x, z) facing `yaw`, as one of a step's
## marks: [x, z, way].
static func _stance(feet: Dictionary, s: String, x: float, z: float, yaw: float, near := 1.0) -> Array:
	var v: Vector3 = ((feet[s][0] as Vector3) * Vector3(near, 1.0, 1.0)).rotated(Vector3.UP, deg_to_rad(yaw))
	return [x + v.x, z + v.z, yaw + float(feet[s][1])]


## A boot that has just come down on its heel: its toe follows.
func _heel(g: Way, s: String, k: int, t: float) -> float:
	if k == 0:
		return 0.0
	var st: Array = g.steps[s][k - 1]
	var was: Array = g.stood[s] if k == 1 else [g.steps[s][k - 2][2], g.steps[s][k - 2][3]]
	var way_ := Vector2(sin(deg_to_rad(st[4])), cos(deg_to_rad(st[4])))
	var toe_up := clampf(Vector2(st[2] - was[0], st[3] - was[1]).dot(way_) / 0.7, 0.0, 1.0) * 15.0
	var from_y: float = 0.0 if k == 1 else (g.steps[s][k - 2][5] if (g.steps[s][k - 2] as Array).size() > 5 else 0.0)
	if (st[5] if st.size() > 5 else 0.0) - from_y > 0.1:
		toe_up = 4.0
	return -toe_up * (1.0 - smoothstep(0.0, 0.1, t - float(st[1])))


static func _soft(line: PackedFloat32Array, sigma: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := line.size()
	var r := int(ceil(sigma * 3.0))
	for j in n:
		var sum := 0.0
		var w := 0.0
		for k in range(-r, r + 1):
			var g := exp(-0.5 * k * k / (sigma * sigma))
			sum += line[clampi(j + k, 0, n - 1)] * g
			w += g
		out.append(sum / w)
	return out


func _way_of_boots(at_: Vector3, feet: Dictionary, steps: Dictionary, long: float) -> Way:
	var g := Way.new()
	g.at_ = at_
	g.steps = steps
	var turned := deg_to_rad(at_.z)
	for s in feet:
		var v: Vector3 = (feet[s][0] as Vector3).rotated(Vector3.UP, turned)
		g.stood[s] = [at_.x + v.x, at_.y + v.z, at_.z + float(feet[s][1]), 0.0]
	# the steps in the order they come
	var all := []
	for s in steps:
		for k in (steps[s] as Array).size():
			all.append([steps[s][k][0], steps[s][k][1], s, k])
	all.sort_custom(func(a, c): return a[0] < c[0])
	var spots := func(s: String, k: int) -> Vector2:
		var st: Array = g.stood[s] if k < 0 else (steps[s][k] as Array).slice(2)
		return Vector2(st[0], st[1])
	var here := {"L_": -1, "R_": -1}
	var first := Vector2(at_.x, at_.y) + Vector2(sin(turned), cos(turned)) * HIPS_AHEAD
	var line := [[0.0, Vector3(first.x, 0.0, first.y)]]
	var highs := [[0.0, 0.0]]
	for i in all.size():
		var st: Array = all[i]
		var s: String = st[2]
		var o := "R_" if s == "L_" else "L_"
		var a: Vector2 = spots.call(s, here[s])
		var c: Vector2 = spots.call(s, st[3])
		var on_: Vector2 = spots.call(o, here[o])
		var t0 := float(st[0])
		var t1 := float(st[1])
		var before := float(line[-1][0])
		var rested := t0 - (float(all[i - 1][1]) if i > 0 else 0.0)
		if rested > 0.45:
			# (he has stood still: his weight is between his boots till shortly before)
			var mid := a.lerp(on_, 0.5) if i > 0 else first
			if i > 0:
				line.append([float(all[i - 1][1]) + 0.32, Vector3(mid.x, 0.0, mid.y)])
			if t0 - 0.36 > float(line[-1][0]) + 0.05:
				line.append([t0 - 0.36, Vector3(mid.x, 0.0, mid.y)])
		var climbs: float = float(steps[s][st[3]][5] if (steps[s][st[3]] as Array).size() > 5 else 0.0) - (0.0 if int(here[s]) < 0 or (steps[s][here[s]] as Array).size() < 6 else float(steps[s][here[s]][5]))
		var p0 := a.lerp(on_, 0.64)
		var p1 := a.lerp(c, 0.5).lerp(on_, 0.70)
		var p2 := on_.lerp(c, 0.42)
		if climbs > 0.1 and absf(float(highs[-1][1]) - climbs) > 0.1:
			# (the first boot up: he goes on over it at the same pace, and up as he
			# pushes off the other)
			p2 = on_.lerp(c, 0.40)
			highs.append([t1 - 0.12, 0.0])
			highs.append([t1 + 0.40, climbs])
		if t0 > float(line[-1][0]) + 0.05:
			line.append([t0, Vector3(p0.x, 0.0, p0.y)])
		line.append([lerpf(t0, t1, 0.5), Vector3(p1.x, 0.0, p1.y)])
		line.append([t1, Vector3(p2.x, 0.0, p2.y)])
		here[s] = st[3]
	var e := (spots.call("L_", here["L_"]) as Vector2).lerp(spots.call("R_", here["R_"]), 0.5)
	line.append([float(line[-1][0]) + 0.4, Vector3(e.x, 0.0, e.y)])
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var ups := PackedFloat32Array()
	for j in int(long * FPS) + 1:
		var t := j / FPS
		var h := flow(line, t)
		xs.append(h.x)
		zs.append(h.z)
		ys.append(0.5 * (float(_boot_at(g, "L_", t + 0.07)[2]) + float(_boot_at(g, "R_", t + 0.07)[2])))
		ups.append(on(highs, t))
	xs = _soft(xs, 1.8)
	zs = _soft(zs, 1.8)
	g.yaw = _soft(ys, 2.6)
	g.high = _soft(ups, 1.2)
	for j in xs.size():
		g.hips.append(Vector2(xs[j], zs[j]))
	return g


## His leg as TrooperRig.put_foot bends it to a boot that stands, his thigh and
## shin from their rest and a straight knee to his front: so nothing of it turns
## when a boot is taken hold of or let go.
func _as_held(p: Dictionary, s: String) -> void:
	var hip := place(p, s + "Thigh")
	var ankle := place(p, s + "Foot")
	var line := (ankle - hip).normalized()
	var bent := place(p, s + "Calf") - hip
	bent = (bent - line * bent.dot(line)) / m
	var lies: Quaternion = b._stand(p)[1][bone(s + "Foot")]
	for part in ["Thigh", "Calf"]:
		var i := bone(s + part)
		p[i] = ((b._rest_w[b._parent[i]] as Quaternion).inverse() * (b._rest_w[i] as Quaternion)).normalized()
	_step(p, s, ankle, lies, bent * 8.0 + way(Vector3(0.12 if s == "L_" else -0.12, 0.0, 1.0)) * 0.25)


## The clip of it: `body` is given each moment (seconds, the way his hips are
## turned) and gives the pose his body is in, standing where a clip stands; here
## he is put where the way has him, his boots on their marks. His hips come down
## as far as his boots need, smoothly.
const KNEE := 0.5

func _goes(g: Way, body: Callable) -> Array:
	var n := g.hips.size()
	var poses := []
	var boots := []
	var short := PackedFloat32Array()
	var reach := {}
	for s in ["L_", "R_"]:
		reach[s] = (b._at(VB + s + "Thigh").distance_to(b._at(VB + s + "Calf")) + b._at(VB + s + "Calf").distance_to(b._at(VB + s + "Foot"))) / m
	var root := PackedFloat32Array()
	var began := deg_to_rad(g.at_.z)
	var from := Vector2(g.at_.x, g.at_.y)
	for j in n:
		var t := j / FPS
		var yaw := deg_to_rad(g.yaw[j])
		var p: Dictionary = body.call(t, g.yaw[j])
		# where his own middle is: his hips are a little ahead of it
		var mid := g.hips[j] - Vector2(sin(yaw), cos(yaw)) * HIPS_AHEAD
		var off := Vector3(mid.x - from.x, 0.0, mid.y - from.y).rotated(Vector3.UP, -began)
		root.append_array([off.x, off.z, yaw - began, g.high[j]])
		var needs := 0.0
		var two := {}
		for s in ["L_", "R_"]:
			var at_boot := _boot_at(g, s, t)
			var v := Vector3(at_boot[0] - mid.x, float(at_boot[3]) + float(at_boot[4]) - g.high[j], at_boot[1] - mid.y).rotated(Vector3.UP, -yaw)
			two[s] = [v, float(at_boot[2]) - g.yaw[j], float(at_boot[5])]
			# (how much too far off his hip joint is for that boot)
			_boot(p, s, v, two[s][1], two[s][2])
			var piv := BALL if float(at_boot[5]) > 0.0 else HEEL
			var ankle := v + Vector3(0.0, SOLE, 0.0) + (piv - piv.rotated(Vector3.RIGHT, deg_to_rad(at_boot[5]))).rotated(Vector3.UP, deg_to_rad(two[s][1]))
			var hip := spot_of(p, s + "Thigh")
			var flat := Vector2(hip.x - ankle.x, hip.z - ankle.z).length()
			var most := float(reach[s]) * (0.99 if at_boot[6] else 0.975)
			var high := sqrt(maxf(most * most - flat * flat, 0.01))
			needs = maxf(needs, hip.y - ankle.y - high)
		poses.append(p)
		boots.append(two)
		short.append(needs)
	# (the most he needs in the frames round each, and that made smooth)
	var wide := PackedFloat32Array()
	for j in n:
		var most := 0.0
		for k in range(-3, 4):
			most = maxf(most, short[clampi(j + k, 0, n - 1)])
		wide.append(most)
	wide = _soft(wide, 1.7)
	for j in n:
		var p: Dictionary = poses[j]
		p[-1] -= up * wide[j] * m
		for s in ["L_", "R_"]:
			# (a boot that points far off his front takes his knee only half as far)
			var off: float = boots[j][s][1]
			var over := off - clampf(off, -20.0, 20.0)
			_boot(p, s, boots[j][s][0], off, boots[j][s][2], 4.0 - (1.0 if s == "L_" else -1.0) * (1.0 - KNEE) * over)
			for again in 3:
				_as_held(p, s)
	notes["root"] = root
	return poses


## His upper body in a walk: `marks` = [[second, the boot that comes down then],
## ...]; what of the walk's own hips goes over the ground stays out of it.
const WALKS := "act/walk"
const COMES_DOWN := {"L_": 0.22, "R_": 0.73}

func _walk_at(marks: Array, t: float) -> Dictionary:
	var line := []
	var was := -9.0
	for k in marks.size():
		var c := float(COMES_DOWN[marks[k][1]])
		while c < was:
			c += b._clip(WALKS).length
		line.append([float(marks[k][0]), c])
		was = c
	var c := 0.0
	var n := line.size()
	if t <= float(line[0][0]):
		c = float(line[0][1]) + (t - float(line[0][0])) * (float(line[1][1]) - float(line[0][1])) / (float(line[1][0]) - float(line[0][0]))
	elif t >= float(line[n - 1][0]):
		c = float(line[n - 1][1]) + (t - float(line[n - 1][0])) * (float(line[n - 1][1]) - float(line[n - 2][1])) / (float(line[n - 1][0]) - float(line[n - 2][0]))
	else:
		c = flow(line.map(func(a): return [a[0], Vector3(a[1], 0.0, 0.0)]), t).x
	var q := pose_of(WALKS, fposmod(c, b._clip(WALKS).length))
	var mid := b._at(VB + "Pelvis") as Vector3
	q[-1] = Vector3(mid.x, q[-1].y, mid.z) + fore * (HIPS_AHEAD - AHEAD) * m
	return q


## His head where he looks: `to` = the way his eyes go in the scene's degrees, by
## way of `yaw` (his hips') and `chest` (his shoulders over them).
func _eyes(p: Dictionary, to: float, yaw: float, chest: float, chin: float, over: float) -> void:
	look(p, chin, clampf(to - yaw - chest, -72.0, 72.0), over)


## The first detachment's leader comes up to the two who talk: out of the picture
## to begin with, three steps to their side, and as the hooded one holds out a
## hand to him one more, right up to them, with a nod. The marks are the scene's
## own (where he stands, which way he faces) and its seconds; "root" takes him along.
const UP_AT := Vector3(2.08, 0.02, -150.0)
const UP_FROM := 18.03
const UP_LONG := 7.9
## [the boot, leaves, down, where he stands then: x, z, the way he faces, how
## wide his boots are apart (1 = as he stands)].
const UP_STEPS := [
	["R_", 20.02, 20.42, 2.00, -0.42, -162.0, 0.7], ["L_", 20.46, 20.86, 1.93, -0.80, -146.0, 0.75], ["R_", 20.90, 21.28, 1.83, -1.045, -112.0, 0.9], ["L_", 21.34, 21.70, 1.805, -1.06, -80.0, 1.0],
	["R_", 24.00, 24.30, 1.60, -1.135, -84.0, 1.0], ["L_", 24.46, 24.74, 1.58, -1.15, -74.0, 0.95]]


func comes_up() -> Array:
	var steps := {"L_": [], "R_": []}
	for a in UP_STEPS:
		(steps[a[0]] as Array).append([a[1] - UP_FROM, a[2] - UP_FROM] + _stance(ONE_FEET, a[0], a[3], a[4], a[5], a[6]))
	var g := _way_of_boots(UP_AT, ONE_FEET, steps, UP_LONG)
	var walk := UP_STEPS.slice(0, 4).map(func(a): return [a[2], a[0]])
	return _goes(g, func(t: float, yaw: float) -> Dictionary: return _coming_up(t, t + UP_FROM, yaw, walk))


func _coming_up(t: float, at_: float, yaw: float, walk: Array) -> Dictionary:
	var p := _idle(t + 1.5, 9.0)
	p[-1] += up * 0.011 * m
	var still := on([[19.6, 1.0], [20.0, 0.0], [21.75, 0.0], [22.4, 1.0], [23.6, 1.0], [24.0, 0.0], [24.95, 0.0], [25.5, 1.0]], at_)
	_weight(p, on([[18.0, 0.5], [19.6, 0.6], [21.7, 0.1], [22.35, -0.75], [23.5, -0.7], [23.95, 0.65], [24.9, 0.1], [25.5, -0.6], [26.0, -0.65]], at_), 0.032 * still + 0.02 * on([[23.45, 0.0], [23.85, 1.0], [24.1, 0.0]], at_), 2.6)
	var br := sin(TAU * t / 3.5)
	var nod := on([[20.0, 0.0], [20.4, 2.5], [21.3, 2.0], [21.8, 0.0], [23.9, 0.0], [24.25, 3.0], [24.95, 1.0], [25.35, 2.0], [26.0, 1.5]], at_)
	var chest := on([[19.7, 0.0], [20.9, 5.0], [21.25, 9.0], [21.9, 0.0], [23.75, 0.0], [24.2, 5.0], [24.6, -4.0], [25.1, -3.0], [26.0, -4.0]], at_)
	turn(p, "Pelvis", 0.0, 0.5 * chest)
	bend(p, -1.2 - 0.9 * br + nod, 0.5 * chest + 1.0 * drift(t, 1.3, 9.0))
	# (his eyes on whoever talks, down to the hand held out to him, and up again)
	var to := on([[18.0, -140.0], [20.0, -138.0], [20.7, -118.0], [21.4, -103.0], [22.3, -99.0], [22.9, -95.0], [23.7, -99.0], [24.05, -106.0], [24.5, -104.0], [25.0, -92.0], [26.0, -93.0]], at_)
	var chin := on([[18.0, 2.0], [20.2, 4.0], [21.5, 1.0], [22.5, 2.5], [23.7, 1.0], [24.12, 9.5], [24.45, 8.0], [24.82, 0.0], [25.05, -0.5], [25.28, 7.5], [25.6, 0.5], [26.0, 1.0]], at_)
	_eyes(p, to, yaw, chest, chin - 0.75 * nod, on([[21.5, 0.0], [22.6, 2.5], [23.8, 1.0], [24.6, -2.5], [25.3, 1.5], [26.0, 1.0]], at_) + drift(t, 2.0, 9.0))
	var lag := on([[23.7, 0.0], [24.1, 1.0], [24.5, -0.6], [24.95, 0.3], [25.3, 0.0]], at_)
	_hangs(p, "L_", ONE_L + Vector3(0.006 * drift(t, 2.0, 9.0) - 0.014 * lag, 0.0, 0.010 * drift(t, 5.0, 9.0) + 0.05 * lag), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.5))
	_hangs(p, "R_", ONE_R + Vector3(0.006 * drift(t, 3.0, 9.0) + 0.014 * lag, 0.0, 0.010 * drift(t, 1.0, 9.0) - 0.05 * lag), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.35))
	mixed(p, _with_his(p, _walk_at(walk, at_), nod), on([[19.95, 0.0], [20.4, 0.75], [21.0, 0.7], [21.6, 0.0]], at_))
	return p


## "Move out": the first detachment's leader hears the last of it, takes a step
## round to his men, and gives them the sign: his right arm comes up from his
## side, elbow out, his hand flat over it, and goes across before him to the
## gunship. He goes round after it and walks up into her bay in his stride, past
## you, turns about by his left and stands between you and the second
## detachment's leader, seeing them in. The way is laid out in the scene's own
## marks and seconds, from where cut 10 has him. "root" takes him along.
const OUT_AT := Vector3(1.55, -1.00, -78.0)
const OUT_FROM := 50.87
const OUT_LONG := 8.3
const BAY_UP := 0.244              # (CineBrief.STEP; her floor ends at z = -2.28 - 0.092 x)
## Seconds of the scene.
const OUT_STEPS := {
	"L_": [[52.60, 52.96, 1.515, -0.80, 6.0], [54.30, 54.64, 1.40, -1.02, 62.0], [55.04, 55.38, 1.33, -1.53, 160.0], [55.74, 56.12, 1.46, -2.65, 162.0, BAY_UP], [56.57, 56.95, 2.19, -3.95, 192.0, BAY_UP], [57.29, 57.66, 2.44, -4.08, 362.0, BAY_UP]],
	"R_": [[52.95, 53.31, 1.24, -0.93, -20.0], [54.68, 55.07, 1.41, -0.95, 84.0], [55.38, 55.74, 1.56, -1.95, 166.0], [56.13, 56.56, 2.10, -3.27, 164.0, BAY_UP], [56.94, 57.30, 2.12, -4.30, 280.0, BAY_UP], [57.70, 57.94, 2.23, -4.21, 336.0, BAY_UP]],
}
const OUT_WALK := [[55.07, "R_"], [55.38, "L_"], [55.74, "R_"], [56.12, "L_"], [56.56, "R_"], [56.95, "L_"], [57.32, "R_"]]
## His right wrist from his shoulder: [second, x out from him, y, z ahead], and
## the way his fingers go, his palm and his elbow, at the same marks.
const SIGN := [
	[53.55, Vector3(0.125, -0.486, 0.065), Vector3(-0.12, -1.0, 0.1), Vector3(-1.0, 0.0, -0.45), Vector3(0.62, 0.0, -0.78)],
	[53.65, Vector3(0.145, -0.481, 0.070), Vector3(0.05, -1.0, 0.15), Vector3(-1.0, 0.0, -0.3), Vector3(0.50, -0.25, -0.83)],
	[53.72, Vector3(0.215, -0.455, 0.090), Vector3(0.4, -0.9, 0.25), Vector3(-0.9, 0.1, 0.1), Vector3(0.32, -0.55, -0.77)],
	[53.79, Vector3(0.350, -0.330, 0.130), Vector3(1.0, -0.25, 0.3), Vector3(-0.45, 0.3, 0.8), Vector3(0.12, -0.85, -0.50)],
	[53.86, Vector3(0.420, -0.095, 0.150), Vector3(0.7, 0.65, 0.25), Vector3(-0.55, 0.3, 0.8), Vector3(0.12, -0.98, -0.20)],
	[53.93, Vector3(0.385, 0.100, 0.125), Vector3(0.2, 1.0, 0.1), Vector3(-0.75, 0.1, 0.65), Vector3(0.42, -0.90, -0.05)],
	[54.00, Vector3(0.325, 0.205, 0.090), Vector3(-0.02, 1.0, 0.05), Vector3(-0.85, 0.0, 0.5), Vector3(0.6, -0.79, 0.0)],
	[54.07, Vector3(0.300, 0.228, 0.080), Vector3(-0.05, 1.0, 0.05), Vector3(-0.87, 0.0, 0.48), Vector3(0.62, -0.78, 0.0)],
	[54.13, Vector3(0.285, 0.222, 0.095), Vector3(-0.1, 1.0, 0.15), Vector3(-0.88, -0.1, 0.45), Vector3(0.64, -0.76, 0.05)],
	[54.19, Vector3(0.230, 0.190, 0.180), Vector3(-0.35, 0.85, 0.4), Vector3(-0.8, -0.5, 0.3), Vector3(0.7, -0.7, 0.15)],
	[54.25, Vector3(0.070, 0.095, 0.305), Vector3(-0.8, 0.4, 0.45), Vector3(-0.45, -0.85, 0.1), Vector3(0.75, -0.6, 0.3)],
	[54.32, Vector3(-0.170, -0.045, 0.360), Vector3(-1.0, -0.05, 0.2), Vector3(-0.05, -0.97, -0.2), Vector3(0.77, -0.5, 0.42)],
	[54.39, Vector3(-0.245, -0.080, 0.350), Vector3(-1.0, -0.08, 0.12), Vector3(0.0, -0.95, -0.3), Vector3(0.77, -0.47, 0.43)],
	[54.49, Vector3(-0.225, -0.062, 0.352), Vector3(-1.0, 0.0, 0.12), Vector3(0.0, -0.95, -0.3), Vector3(0.77, -0.47, 0.43)],
	[54.76, Vector3(-0.215, -0.075, 0.350), Vector3(-1.0, -0.02, 0.12), Vector3(0.0, -0.95, -0.3), Vector3(0.77, -0.5, 0.38)],
	[54.92, Vector3(-0.175, -0.170, 0.345), Vector3(-0.9, -0.3, 0.3), Vector3(-0.2, -0.9, -0.35), Vector3(0.8, -0.55, 0.2)],
	[55.08, Vector3(-0.105, -0.300, 0.300), Vector3(-0.7, -0.6, 0.4), Vector3(-0.5, -0.7, -0.45), Vector3(0.85, -0.35, -0.1)],
	[55.28, Vector3(0.000, -0.415, 0.205), Vector3(-0.4, -0.9, 0.3), Vector3(-0.85, -0.3, -0.45), Vector3(0.75, -0.1, -0.5)],
	[55.50, Vector3(0.095, -0.478, 0.105), Vector3(-0.15, -1.0, 0.12), Vector3(-1.0, 0.0, -0.45), Vector3(0.62, 0.0, -0.78)],
]


func moves_out() -> Array:
	var steps := {}
	for s in OUT_STEPS:
		steps[s] = OUT_STEPS[s].map(func(a): return [a[0] - OUT_FROM, a[1] - OUT_FROM] + (a as Array).slice(2))
	var g := _way_of_boots(OUT_AT, ONE_FEET, steps, OUT_LONG)
	return _goes(g, func(t: float, yaw: float) -> Dictionary: return _moving_out(t, t + OUT_FROM, yaw))


func _moving_out(t: float, at_: float, yaw: float) -> Dictionary:
	var p := _idle(t + 1.0, 12.0)
	var still := on([[52.3, 1.0], [52.7, 0.0], [53.25, 0.0], [53.5, 0.35], [53.8, 0.0], [57.75, 0.0], [58.3, 1.0]], at_)
	p[-1] += up * 0.010 * m
	var w := on([[50.87, -0.7], [51.6, -0.75], [52.7, -0.6], [53.1, 0.0], [57.7, 0.0], [58.25, -0.65], [58.7, -0.6], [59.2, 0.0]], at_)
	_weight(p, w, 0.033 * still)
	# --- his back: a breath in before the sign, into it, and over his knee as he climbs
	var nod := on([[53.4, 0.0], [53.66, 3.0], [54.0, -4.0], [54.16, -3.0], [54.37, 5.0], [54.85, 2.0], [55.35, 5.0], [55.7, 5.0], [56.10, 10.0], [56.32, 9.0], [56.75, 3.0], [57.3, 0.0], [57.75, 1.5], [58.3, 0.0]], at_)
	var chest := on([[50.87, -5.0], [51.8, -6.0], [52.15, -9.0], [52.45, -8.0], [52.8, 6.0], [53.15, 7.0], [53.55, 3.0], [53.95, -9.0], [54.11, -9.0], [54.36, 17.0], [54.65, 12.0], [55.15, 11.0], [55.6, 1.0], [56.5, 0.0], [56.85, 11.0], [57.15, 10.0], [57.5, 2.0], [57.85, -4.0], [58.4, -7.0], [58.9, -4.0]], at_)
	var side := on([[53.65, 0.0], [53.97, 4.5], [54.15, 4.0], [54.37, -2.0], [54.95, 0.0], [56.6, 0.0], [56.98, -2.5], [57.45, 0.0]], at_)
	var br := sin(TAU * t / 3.3)
	# (and his hips: back onto his right leg as the arm goes up, over to the left as it goes across)
	p[-1] += left * on([[53.65, 0.0], [54.0, -0.022], [54.15, -0.020], [54.41, 0.020], [54.75, 0.0]], at_) * m
	turn(p, "Pelvis", 0.35 * maxf(nod - 5.0, 0.0), 0.45 * chest + on([[53.65, 0.0], [54.0, -3.0], [54.37, 3.0], [54.8, 0.0]], at_))
	bend(p, -1.2 - 0.9 * br * still + nod - 0.35 * maxf(nod - 5.0, 0.0), 0.55 * chest + 1.0 * drift(t, 0.7, 9.0), side)
	# --- his eyes
	var to := on([[50.87, -102.0], [51.5, -104.0], [51.9, -120.0], [52.3, -112.0], [52.72, -66.0], [53.0, -47.0], [53.43, -37.0], [53.67, -11.0], [53.98, 0.0], [54.14, 3.0], [54.38, 28.0], [54.68, 34.0], [54.96, 60.0], [55.40, 154.0], [55.75, 166.0], [56.2, 168.0], [56.50, 188.0], [56.88, 280.0], [57.15, 318.0], [57.45, 322.0], [57.95, 320.0], [58.3, 336.0], [58.75, 339.0], [59.15, 326.0]], at_)
	var chin := on([[50.87, 1.0], [51.4, 6.0], [51.62, 1.0], [52.6, 2.0], [53.2, 5.0], [53.58, 6.0], [53.95, -2.0], [54.16, -2.0], [54.35, 4.0], [54.75, 1.0], [55.25, 3.0], [55.52, 9.0], [55.86, 11.0], [56.25, 3.0], [57.1, 1.0], [57.8, 3.0], [58.3, 7.0], [58.8, 6.0], [59.15, 2.0]], at_)
	_eyes(p, to, yaw, chest, chin - 0.75 * nod, 0.10 * (to - yaw - chest) * 0.5 - side * 0.7 + 1.0 * drift(t, 2.0, 9.0))
	# --- his arms at his sides
	var left_out := on([[53.75, 0.0], [54.05, 0.03], [54.36, 0.05], [54.9, 0.0]], at_)
	_hangs(p, "L_", ONE_L + Vector3(left_out + 0.006 * drift(t, 2.0, 9.0), 0.3 * left_out, -0.8 * left_out + 0.01 * drift(t, 5.0, 9.0)), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.5))
	_hangs(p, "R_", ONE_R + Vector3(0.006 * drift(t, 3.0, 9.0), 0.0, 0.01 * drift(t, 1.0, 9.0)), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.3))
	# --- the sign
	var u := on([[53.42, 0.0], [53.56, 1.0], [55.3, 1.0], [55.62, 0.0]], at_)
	if u > 0.0:
		var lifts := on([[53.66, 0.0], [54.0, 1.0], [54.15, 1.0], [54.37, 0.55], [54.75, 0.4], [55.3, 0.0]], at_)
		var forth := on([[54.09, 0.0], [54.35, 1.0], [54.75, 0.8], [55.3, 0.0]], at_)
		turn(p, "R_Clavicle", 0.0, 13.0 * forth, 11.0 * lifts)
		var v := _marks(SIGN, 1, at_)
		var y := _shoulders(p) - deg_to_rad(6.0) * forth
		var of := func(a: Vector3) -> Vector3: return Vector3(-a.x, a.y, a.z).rotated(Vector3.UP, y)
		var flat := on([[53.7, 0.0], [53.97, 1.0], [54.78, 1.0], [55.2, 0.0]], at_)
		_wrist(p, "R_", spot_of(p, "R_UpperArm") + of.call(v), of.call(_marks(SIGN, 2, at_)), of.call(_marks(SIGN, 3, at_)), of.call(_marks(SIGN, 4, at_)), curls(curls(THUMB_IN, LOOSE_FIST, 0.3), [0.3, 0.06, 0.05, 0.08, 0.12], flat), u, 0.5)
	# --- and he walks
	var goes := on([[55.10, 0.0], [55.45, 0.85], [56.45, 0.85], [56.85, 0.4], [57.25, 0.0]], at_)
	mixed(p, _with_his(p, _walk_at(OUT_WALK, at_), nod), goes)
	return p


## A line of marks, gone through without stopping: the `k`th thing in each.
func _marks(line: Array, k: int, t: float) -> Vector3:
	return flow(line.map(func(a): return [a[0], a[k]]), t)


## A walking pose with his own back and head on it, so that how he leans and
## where he looks are the same whether he walks or not.
func _with_his(p: Dictionary, q: Dictionary, nod: float) -> Dictionary:
	bend(q, 0.7 * nod)
	q[bone("Neck1")] = p[bone("Neck1")]
	q[bone("Head1")] = p[bone("Head1")]
	return q


## The third detachment's leader is told, and goes: he hears the last of it, nods,
## his right boot comes round and his shoulders with it while his eyes stay on
## the two of them, then he is round to his left and walks off the way he came.
## Marks and seconds are the scene's. "root" takes him along.
const GONE_AT := Vector3(-1.21, -0.58, 84.0)
const GONE_FROM := 47.93
const GONE_LONG := 5.2
const GONE_STEPS := {
	"L_": [[49.84, 50.25, -1.32, -0.76, 152.0], [50.92, 51.24, -1.60, -0.70, 246.0], [51.70, 52.10, -2.70, -0.64, 266.0], [52.56, 52.98, -3.93, -0.60, 268.0]],
	"R_": [[49.28, 49.68, -1.04, -0.50, 112.0], [50.42, 50.80, -1.05, -0.71, 186.0], [51.28, 51.66, -2.12, -0.86, 266.0], [52.14, 52.52, -3.32, -0.84, 270.0]],
}
const GONE_WALK := [[50.80, "R_"], [51.24, "L_"], [51.66, "R_"], [52.10, "L_"], [52.52, "R_"], [52.98, "L_"]]


func goes() -> Array:
	var steps := {}
	for s in GONE_STEPS:
		steps[s] = GONE_STEPS[s].map(func(a): return [a[0] - GONE_FROM, a[1] - GONE_FROM] + (a as Array).slice(2))
	var g := _way_of_boots(GONE_AT, THREE_FEET, steps, GONE_LONG)
	return _goes(g, func(t: float, yaw: float) -> Dictionary: return _going(t, t + GONE_FROM, yaw))


func _going(t: float, at_: float, yaw: float) -> Dictionary:
	var p := _idle(t + 2.0, 13.0)
	p[-1] += up * 0.006 * m
	var still := on([[48.9, 1.0], [49.4, 0.0]], at_)
	_weight(p, on([[47.9, 0.4], [48.7, 0.5], [49.25, -0.35]], at_), 0.028 * still, 3.2 * still)
	var nod := on([[49.2, 0.0], [49.45, 2.0], [50.0, 0.0], [50.7, 2.0], [51.3, 4.0]], at_)
	var chest := on([[47.93, 8.0], [48.9, 9.0], [49.3, 6.0], [49.7, 8.0], [50.15, 7.0], [50.6, 2.0], [51.0, 12.0], [51.5, 0.0]], at_)
	var br := sin(TAU * t / 3.6 + 1.0)
	turn(p, "Pelvis", 0.0, 0.6 * chest)
	bend(p, -1.0 - 0.9 * br + nod, 0.4 * chest + 1.0 * drift(t, 1.6, 9.0), on([[48.3, 0.0], [48.9, -1.2], [49.6, 1.5], [50.4, 0.0]], at_))
	var to := on([[47.93, 126.0], [48.5, 132.0], [49.1, 129.0], [49.9, 138.0], [50.45, 142.0], [50.65, 149.0], [50.85, 164.0], [51.1, 212.0], [51.4, 262.0], [51.8, 270.0]], at_)
	var chin := on([[47.93, 1.0], [48.35, 3.0], [48.8, 1.5], [49.18, 1.0], [49.36, 9.5], [49.62, 0.5], [50.3, 2.0], [50.7, 1.0], [51.0, 7.0], [51.5, 1.0]], at_)
	_eyes(p, to, yaw, chest, chin - 0.75 * nod, on([[47.93, 1.5], [48.6, 3.0], [49.3, 1.0], [50.0, 3.5], [50.6, 1.0], [51.0, 0.0]], at_) + drift(t, 2.0, 9.0))
	# (his arms are a little behind his shoulders as they come round)
	var lag := on([[49.3, 0.0], [49.6, 1.0], [50.05, -0.3], [50.45, 0.2], [50.8, 1.0], [51.2, 0.0]], at_)
	_hangs(p, "L_", THREE_L + Vector3(0.02 * lag + 0.006 * drift(t, 2.0, 9.0), 0.0, 0.05 * lag + 0.008 * drift(t, 5.0, 9.0)), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.5))
	_hangs(p, "R_", THREE_R + Vector3(0.03 * lag + 0.006 * drift(t, 3.0, 9.0), 0.01 * lag, -0.05 * lag + 0.008 * drift(t, 1.0, 9.0)), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.35))
	mixed(p, _with_his(p, _walk_at(GONE_WALK, at_), nod), on([[50.8, 0.0], [51.3, 0.9], [53.2, 0.9]], at_))
	return p


## The same man a little further on, seen from the other side: he stands aside for
## his chief, looks after him, turns to his left and follows him off. 5.5 s.
const AFTER_AT := Vector3(-0.73, -1.79, 214.0)
const AFTER_FEET := {"L_": [Vector3(0.135, 0.0, 0.10), 24.0], "R_": [Vector3(-0.115, 0.0, -0.05), 10.0]}      # (his toes off her sill)
const AFTER_FROM := 50.87
const AFTER_LONG := 5.5
## (Left of her bay her side stands out as far as z = -1.87 at his knees: he
## goes by clear of it.)
const AFTER_STEPS := {
	"L_": [[51.04, 51.44, -1.06, -1.48, 262.0], [52.07, 52.46, -1.98, -1.42, 268.0], [52.88, 53.26, -3.02, -1.42, 268.0]],
	"R_": [[51.60, 52.04, -1.36, -1.61, 268.0], [52.48, 52.87, -2.62, -1.62, 268.0], [53.30, 53.62, -3.06, -1.64, 262.0]],
}
const AFTER_WALK := [[51.44, "L_"], [52.04, "R_"], [52.46, "L_"], [52.87, "R_"], [53.26, "L_"], [53.62, "R_"]]


func follows() -> Array:
	var steps := {}
	for s in AFTER_STEPS:
		steps[s] = AFTER_STEPS[s].map(func(a): return [a[0] - AFTER_FROM, a[1] - AFTER_FROM] + (a as Array).slice(2))
	var g := _way_of_boots(AFTER_AT, AFTER_FEET, steps, AFTER_LONG)
	return _goes(g, func(t: float, yaw: float) -> Dictionary: return _following(t, t + AFTER_FROM, yaw))


func _following(t: float, at_: float, yaw: float) -> Dictionary:
	var p := _idle(t + 2.0, 13.0)
	p[-1] += up * 0.006 * m
	# (his weight is on his right leg already, so that the left one is free)
	var still := on([[50.95, 1.0], [51.35, 0.0]], at_)
	_weight(p, -0.6, 0.028 * still, 3.0 * still)
	var nod := on([[50.87, -1.0], [51.45, 2.0], [51.95, 4.0], [53.0, 3.0], [53.6, 0.0]], at_)
	var chest := on([[50.87, 9.0], [51.2, 12.0], [51.75, 5.0], [52.3, 0.0]], at_)
	turn(p, "Pelvis", 0.0, 0.5 * chest)
	bend(p, -1.0 + nod, 0.5 * chest)
	_eyes(p, on([[50.87, 252.0], [51.3, 264.0], [51.75, 272.0], [52.3, 270.0]], at_), yaw, chest, on([[50.87, 4.0], [51.3, 1.0], [52.0, 1.0]], at_) - 0.75 * nod, on([[50.87, 3.0], [51.5, 0.0]], at_))
	var lag := on([[50.9, 0.0], [51.25, 1.0], [51.7, 0.0]], at_)
	_hangs(p, "L_", THREE_L + Vector3(-0.02 * lag, 0.0, -0.03 * lag), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.5))
	_hangs(p, "R_", THREE_R + Vector3(0.02 * lag, 0.0, 0.03 * lag), Vector3(0.62, 0.0, -0.78), curls(THUMB_IN, LOOSE_FIST, 0.35))
	mixed(p, _with_his(p, _walk_at(AFTER_WALK, at_), nod), on([[51.2, 0.0], [51.85, 0.85], [53.1, 0.85], [53.6, 0.0]], at_))
	return p
