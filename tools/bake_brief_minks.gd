extends "res://tools/bake_moves.gd"
## Commander Minks in the briefing (scripts/cine/cine_brief.gd). For
## tools/bake_free.gd ("brief_minks/<name>" in its table), saved as
## assets/anims/brief_minks.res.
##
## How: his legs, his breath and the small shifts of his weight are an idle's.
## On top of it come, each by its own line of marks and none of them on the
## same frame as another: his hips, his back, where his face is turned, and
## each hand by a line of places. Places and angles are his own (x to his left,
## y up, z ahead; degrees round to his left). The seconds in here are the
## clip's own; T0 beside each says when the scene begins it.

const IDLE := "hub/unarmed_idle"
const CROSSED := "walk/folded"


## --- Lines ------------------------------------------------------------------

## A smooth line through marks [[seconds, value], ...] (numbers or places). It
## goes through a mark without stopping, turns round where the marks do and
## never swings out past them; two alike after each other are a rest.
static func glide(line: Array, t: float) -> Variant:
	var n := line.size()
	if t <= float(line[0][0]) or n == 1:
		return line[0][1]
	if t >= float(line[n - 1][0]):
		return line[n - 1][1]
	var i := 0
	while t >= float(line[i + 1][0]):
		i += 1
	var h := float(line[i + 1][0]) - float(line[i][0])
	var u := (t - float(line[i][0])) / h
	var a := 2.0 * u * u * u - 3.0 * u * u + 1.0
	var b0 := (u * u * u - 2.0 * u * u + u) * h
	var c := 3.0 * u * u - 2.0 * u * u * u
	var d := (u * u * u - u * u) * h
	if line[i][1] is Vector3:
		var out := Vector3.ZERO
		for k in 3:
			out[k] = (line[i][1] as Vector3)[k] * a + _pace(line, i, k) * b0 + (line[i + 1][1] as Vector3)[k] * c + _pace(line, i + 1, k) * d
		return out
	return float(line[i][1]) * a + _pace(line, i, -1) * b0 + float(line[i + 1][1]) * c + _pace(line, i + 1, -1) * d


## How fast such a line goes through its mark `i`.
static func _pace(line: Array, i: int, k: int) -> float:
	if i == 0 or i == line.size() - 1:
		return 0.0
	var v := func(j: int) -> float: return float(line[j][1]) if k < 0 else float((line[j][1] as Vector3)[k])
	var h0 := float(line[i][0]) - float(line[i - 1][0])
	var h1 := float(line[i + 1][0]) - float(line[i][0])
	var d0: float = (v.call(i) - v.call(i - 1)) / h0
	var d1: float = (v.call(i + 1) - v.call(i)) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var w0 := 2.0 * h1 + h0
	var w1 := h1 + 2.0 * h0
	return (w0 + w1) / (w0 / d0 + w1 / d1)


## --- His body ---------------------------------------------------------------

## How he stands: an idle's pose, his hips moved and his back turned on top of
## it, his boots where the idle has them. `by`: lines by name (what is not
## given is 0): "over" his hips to his left, "on" ahead, "down" (metres);
## "hip" and "cock" his hips round to his left, and up on his left side;
## "nod", "round", "tilt" his back.
func stands(clip: String, time: float, by: Dictionary, t: float) -> Dictionary:
	var is_ := func(k: String) -> float: return float(glide(by[k], t)) if by.has(k) else 0.0
	var p := pose_of(clip, time)
	p[-1] += (left * is_.call("over") + fore * is_.call("on") - up * is_.call("down")) * m
	var nod: float = is_.call("nod")
	turn(p, "Pelvis", 0.38 * nod, is_.call("hip"), -is_.call("cock"))
	turn(p, "Spine", 0.0, 0.0, 0.7 * is_.call("cock"))
	_plant(p, clip, time)
	bend(p, 0.62 * nod, is_.call("round") - 0.6 * is_.call("hip"), is_.call("tilt"))
	return p


## Which way his head is turned, [nod, round to his left, over to his left].
func facing(p: Dictionary) -> Basis:
	var i := bone("Head1")
	return Basis(_quat_own((b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()))


## Turn his face there, whatever his chest does: a part of it in his neck.
func faces(p: Dictionary, nod: float, round_: float, tilt: float) -> void:
	var want := Basis(Vector3.UP, deg_to_rad(round_)) * Basis(Vector3.RIGHT, deg_to_rad(nod)) * Basis(Vector3.BACK, deg_to_rad(-tilt))
	for part in [["Neck1", 0.38], ["Head1", 1.0]]:
		var off := (want * facing(p).inverse()).get_rotation_quaternion()
		if off.w < 0.0:
			off = -off
		var q := Quaternion.IDENTITY.slerp(off, float(part[1]))
		spin(p, part[0], Quaternion(way(Vector3(q.x, q.y, q.z).normalized()), q.get_angle()) if q.get_angle() > 0.0001 else Quaternion.IDENTITY)


## --- His hands ---------------------------------------------------------------

## One hand by a line of marks. A mark is [seconds, place, fingers' way, the
## way its palm faces, his elbow's way, curl, how close his fingers lie to each
## other (0 to 1, CLOSE if it isn't said)], or [seconds, the name of a rest]:
## as that pose of `rests` has the hand ("hangs": as the idle has it).
## His fingers and the turn of his hand come a moment after the hand.
func goes(p: Dictionary, side: String, line: Array, t: float, rests := {}) -> void:
	var as_: Dictionary = rests.duplicate()
	as_["hangs"] = p.duplicate()
	var lies_at := {}
	for nm: String in as_:
		lies_at[nm] = palm_of(as_[nm], side) + [elbow_of(as_[nm], side)]
	var where := []
	var ways := []
	var elbows := []
	var shut_ := []
	var close_ := []
	for k in line:
		close_.append([k[0], k[6] if k.size() > 6 else CLOSE])
		if k.size() < 3:
			var r: Array = lies_at[k[1]]
			where.append([k[0], r[0]])
			ways.append([k[0], r])
			elbows.append([k[0], r[3]])
			shut_.append([k[0], EASY])
		else:
			where.append([k[0], k[1]])
			ways.append([k[0], [k[1], k[2], k[3]]])
			elbows.append([k[0], (k[4] as Vector3).normalized()])
			shut_.append([k[0], k[5]])
	var at_rest := {}
	var rest_w := 0.0
	for nm: String in as_:
		at_rest[nm] = float(glide(line.map(func(k: Array) -> Array: return [k[0], 1.0 if k.size() < 3 and k[1] == nm else 0.0]), t))
		rest_w = maxf(rest_w, at_rest[nm])
	if rest_w < 0.999:
		var to: Vector3 = glide(where, t)
		var lies := _turned(ways, t - 0.03)
		var elbow: Vector3 = (glide(elbows, t) as Vector3).normalized()
		var curl := []
		for f in 5:
			curl.append(glide(shut_.map(func(x: Array) -> Array: return [x[0], x[1][f]]), t - 0.04 - 0.008 * f))
		_shoulder(p, side, to, 1.0 - rest_w)
		hand(p, side, to, lies[0], lies[1], elbow, curl.map(func(c: float) -> float: return minf(c, 1.0)))
		_together(p, side, lies, curl, glide(close_, t - 0.05))
		_clenched(p, side, to, lies, elbow, curl)
	# (at rest his arm is that pose's own, to the last turn of it)
	for nm: String in as_:
		_arm_as(p, as_[nm], side, smoothstep(0.35, 1.0, at_rest[nm]))


const CLOSE := 0.45


## The fingers of an open hand side by side (`w`: of the way), their last
## joints hanging a little, the outer ones more. A fist is left as it is.
func _together(p: Dictionary, side: String, lies: Array, curl: Array, w: float) -> void:
	var along := way(lies[0])
	var palm := way(lies[1])
	var points := func(k: int) -> Vector3:
		var f := _finger(p, side, k)
		var d := way((f[1] as Vector3) - (f[0] as Vector3))
		return (d - palm * d.dot(palm)).normalized()
	var mid: Vector3 = points.call(2)
	for k in [1, 3, 4]:
		var open := 1.0 - smoothstep(0.35, 0.8, float(curl[k]))
		var d: Vector3 = points.call(k)
		if open > 0.0 and d.length() > 0.5:
			spin(p, "%sFinger%d" % [side, k], Quaternion(palm, d.signed_angle_to(mid, palm) * w * open))
	var hangs := []
	for k in 5:
		hangs.append(w * (6.0 + 3.0 * k) * (1.0 - smoothstep(0.35, 0.8, float(curl[k]))))
	_hook(p, side, along, palm, hangs.map(func(x: float) -> float: return 0.6 * x), hangs)


## His fingers on from round a bar (a curl of 1) to a hand shut hard on itself
## (2): their tips in his palm, his thumb over the first two of them.
func _clenched(p: Dictionary, side: String, to: Vector3, lies: Array, elbow: Vector3, curl: Array) -> void:
	if float(curl.max()) <= 1.0:
		return
	var q := p.duplicate()
	hand(q, side, to, lies[0], lies[1], elbow, [0.0, 0.0, 0.0, 0.0, 0.0])
	var axis := way(lies[0]).cross(way(lies[1])).normalized()
	for k in range(1, 5):
		for part in [["", 84.0 + 3.0 * k], ["1", 112.0], ["2", 66.0]]:
			spin(q, "%sFinger%d%s" % [side, k, part[0]], Quaternion(axis, deg_to_rad(float(part[1]))))
	var first := _finger(q, side, 1)
	var second := _finger(q, side, 2)
	var out: Vector3 = ((first[1] as Vector3) - (first[0] as Vector3)).normalized()
	var edge: Vector3 = ((first[1] as Vector3) - (second[1] as Vector3)).normalized()
	var over: Vector3 = (first[1] as Vector3).lerp(first[2], 0.45)
	var past: Vector3 = (second[1] as Vector3).lerp(second[2], 0.55)
	var thumb := _finger(q, side, 0)
	var bent: Vector3 = (thumb[0] as Vector3).lerp(over, 0.55) + edge * 0.012 + out * 0.014
	aim(q, side + "Finger0", side + "Finger01", spot(bent))
	aim(q, side + "Finger01", side + "Finger02", spot(over + out * 0.018 - edge * 0.002))
	thumb = _finger(q, side, 0)
	spin(q, side + "Finger02", b._arc(way((thumb[3] as Vector3) - (thumb[2] as Vector3)).normalized(), way(past + out * 0.013 - (thumb[2] as Vector3)).normalized()))
	for i in shut:
		var nm: String = b._sk.get_bone_name(i)
		if nm.begins_with(VB + side + "Finger"):
			var w := clampf(float(curl[int(nm.trim_prefix(VB + side + "Finger").left(1))]) - 1.0, 0.0, 1.0)
			p[i] = (p[i] as Quaternion).slerp(q[i], w)


## One arm over to how a pose has it, `w` of the way.
func _arm_as(p: Dictionary, q: Dictionary, side: String, w: float) -> void:
	if w <= 0.0:
		return
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i).trim_prefix(VB)
		for part in ["Clavicle", "UpperArm", "Forearm", "Hand", "Finger"]:
			if nm.begins_with(side + part):
				p[i] = (p[i] as Quaternion).slerp(q[i], w)


## How a hand lies between its marks: [its fingers' way, its palm's].
static func _turned(line: Array, t: float) -> Array:
	var qs := []
	for k in line:
		var x: Vector3 = (k[1][1] as Vector3).normalized()
		var y: Vector3 = ((k[1][2] as Vector3) - x * (k[1][2] as Vector3).dot(x)).normalized()
		var q := Basis(x, y, x.cross(y)).get_rotation_quaternion()
		if not qs.is_empty() and q.dot(qs[-1][1]) < 0.0:
			q = -q
		qs.append([k[0], q])
	var xyz: Vector3 = glide(qs.map(func(k: Array) -> Array: return [k[0], Vector3(k[1].x, k[1].y, k[1].z)]), t)
	var w: float = glide(qs.map(func(k: Array) -> Array: return [k[0], k[1].w]), t)
	var q := Quaternion(xyz.x, xyz.y, xyz.z, w).normalized()
	return [q * Vector3.RIGHT, q * Vector3.UP]


## His shoulder goes with a hand that is far from him: ahead, across him, up.
func _shoulder(p: Dictionary, side: String, to: Vector3, w: float) -> void:
	var me := 1.0 if side == "L_" else -1.0
	var d := to - spot_of(p, side + "UpperArm")
	var ahead := smoothstep(0.1, 0.55, d.z) * 9.0 + smoothstep(0.0, 0.4, -me * d.x) * 8.0
	var high := smoothstep(-0.35, 0.1, d.y) * 7.0
	turn(p, side + "Clavicle", 0.0, -me * ahead * w, -me * high * w)


## How an open hand is as he talks with it, and as he points with it.
const TALKS := [0.2, 0.14, 0.17, 0.21, 0.26]
const SHOWS := [0.25, 0.05, 0.12, 0.18, 0.24]
## His first finger out, the others let in; and a flat hand, its fingers shut.
const THAT := [0.75, 0.0, 0.85, 0.95, 1.0]
const FLAT := [0.36, 0.1, 0.12, 0.16, 0.22]
## The way his elbow goes with his right hand out before him.
const R_DOWN := Vector3(-0.55, -0.8, -0.2)
const R_OUT := Vector3(-0.95, -0.35, -0.1)


## A clip: `long` seconds of `pose` (seconds -> his pose).
func _clip_of(long: float, pose: Callable) -> Array:
	var out := []
	for j in int(round(long * FPS)) + 1:
		out.append(pose.call(j / FPS))
	return out


## --- Over the map ------------------------------------------------------------

## Round the map as it comes up: his weight on one leg, his hands low. His
## right hand comes down from asking for it as the scene begins on him, and
## his eyes go from the men on his right to those on his left; it comes up
## again to show them the way. A loop, 9 s: seen from far off he goes on with
## it, a word with his hand, a look at the man beside him, his other leg.
func ring() -> Array:
	var long := 9.0
	var by := {
		"over": [[0.0, -0.01], [0.6, -0.035], [1.9, -0.045], [2.4, -0.03], [3.4, 0.0], [4.6, 0.035], [6.4, 0.04], [7.8, 0.02], [9.0, -0.01]],
		"cock": [[0.0, 0.0], [0.7, -1.6], [1.9, -2.0], [3.4, 0.0], [4.8, 2.0], [6.6, 1.8], [9.0, 0.0]],
		"hip": [[0.0, 4.0], [0.8, -3.0], [2.0, 0.0], [2.6, 4.0], [4.4, 3.0], [6.0, 7.0], [7.6, 0.0], [9.0, 4.0]],
		"nod": [[0.0, 7.0], [0.55, 3.5], [1.2, 3.0], [1.9, 4.0], [2.4, 7.0], [3.2, 5.0], [4.6, 3.0], [6.2, 2.5], [8.0, 4.0], [9.0, 7.0]],
		"round": [[0.0, 9.0], [0.5, -4.0], [1.1, -5.0], [1.8, -2.0], [2.25, 6.0], [2.8, 4.0], [3.6, -6.0], [4.6, 2.0], [5.4, 12.0], [6.4, 10.0], [7.6, -4.0], [8.4, 3.0], [9.0, 9.0]],
	}
	var nod := [[0.0, 16.0], [0.3, 14.0], [0.62, 4.0], [0.95, 3.0], [1.3, 6.0], [1.7, 5.0], [2.05, 9.0], [2.35, 13.0], [2.9, 6.0], [3.3, 9.0], [3.6, 5.0], [4.6, 4.0], [5.2, 1.0], [5.7, 5.0], [6.0, 1.0], [6.6, 3.0], [7.4, 8.0], [8.3, 9.0], [9.0, 16.0]]
	var round_ := [[0.0, 26.0], [0.28, 20.0], [0.68, -9.0], [0.9, -8.0], [1.25, 26.0], [1.75, 38.0], [2.2, 30.0], [2.8, 6.0], [3.3, -24.0], [3.9, -28.0], [4.5, 0.0], [5.1, 48.0], [6.3, 50.0], [7.0, 8.0], [7.7, -12.0], [8.4, 14.0], [9.0, 26.0]]
	var tilt := [[0.0, 2.0], [0.7, 0.0], [1.6, 3.0], [2.4, 0.0], [3.6, 4.0], [4.8, 0.0], [5.8, -4.0], [7.2, 0.0], [9.0, 2.0]]
	var right_ := [
		[0.0, Vector3(-0.065, 1.075, 0.36), Vector3(0.62, 0.02, 0.78), Vector3(0.5, 0.75, -0.4), R_DOWN, TALKS],
		[0.17, Vector3(-0.075, 1.05, 0.36), Vector3(0.58, -0.12, 0.8), Vector3(0.55, 0.7, -0.4), R_DOWN, TALKS],
		[0.40, Vector3(-0.15, 0.94, 0.30), Vector3(0.4, -0.55, 0.72), Vector3(0.8, 0.35, -0.3), Vector3(-0.5, -0.6, -0.6), EASY],
		[0.78, "hangs"], [1.76, "hangs"],
		[2.02, Vector3(-0.21, 0.805, 0.20), Vector3(0.22, -0.88, 0.42), Vector3(0.88, 0.1, -0.3), Vector3(-0.4, -0.3, -0.85), EASY],
		[2.25, Vector3(-0.05, 0.95, 0.33), Vector3(0.9, -0.25, 0.35), Vector3(0.1, -0.75, -0.6), R_OUT, TALKS],
		[2.5, Vector3(0.0, 1.05, 0.38), Vector3(0.8, 0.0, 0.6), Vector3(0.1, -0.95, -0.2), R_OUT, SHOWS],
		[2.8, Vector3(-0.10, 1.0, 0.43), Vector3(0.45, -0.15, 0.88), Vector3(0.35, -0.9, -0.2), R_DOWN, SHOWS],
		[3.1, Vector3(-0.22, 1.02, 0.42), Vector3(0.1, -0.1, 0.98), Vector3(0.6, 0.6, 0.2), R_DOWN, TALKS],
		[3.45, Vector3(-0.27, 0.97, 0.36), Vector3(0.05, -0.35, 0.92), Vector3(0.75, 0.5, 0.2), R_DOWN, TALKS],
		[4.1, "hangs"], [7.95, "hangs"],
		[8.4, Vector3(-0.20, 0.94, 0.30), Vector3(0.35, -0.4, 0.8), Vector3(0.75, 0.4, -0.3), R_DOWN, EASY],
		[8.8, Vector3(-0.08, 1.07, 0.35), Vector3(0.6, 0.05, 0.78), Vector3(0.5, 0.75, -0.4), R_DOWN, TALKS],
		[9.0, Vector3(-0.065, 1.075, 0.36), Vector3(0.62, 0.02, 0.78), Vector3(0.5, 0.75, -0.4), R_DOWN, TALKS],
	]
	return _clip_of(long, func(t: float) -> Dictionary:
		var p := stands(IDLE, 2.0 + 1.4 * (0.5 - 0.5 * cos(TAU * t / long)), by, t)
		faces(p, glide(nod, t) + 0.7 * drift(t, 2.0, long), glide(round_, t) + drift(t, 0.7, long), glide(tilt, t))
		goes(p, "R_", right_, t)
		return p)


## He shows them the way over the map: a place low on it, over to his right,
## then the tower to his left. (T0 8.98)
func points() -> Array:
	const T0 := 8.98
	var by := {
		"over": [[9.0, 0.0], [9.5, 0.01], [10.6, 0.005], [11.5, -0.03], [12.1, -0.035], [12.5, -0.01], [12.85, 0.0], [13.1, -0.005], [13.6, -0.04], [14.2, -0.06], [14.8, -0.066], [15.6, -0.075], [16.6, -0.058], [17.4, -0.066], [18.1, -0.075]],
		"on": [[9.0, 0.0], [9.5, -0.01], [11.0, -0.01], [11.8, -0.02], [12.6, -0.02], [14.1, -0.015], [14.8, 0.0], [18.1, 0.0]],
		"down": [[9.0, 0.005], [9.5, 0.015], [11.0, 0.012], [11.8, 0.03], [12.7, 0.035], [14.1, 0.025], [14.8, 0.008], [18.1, 0.01]],
		"hip": [[9.0, 0.0], [9.5, 7.0], [10.6, 7.0], [11.6, -7.0], [12.1, -6.0], [12.8, 7.0], [14.1, 5.0], [14.9, -5.0], [18.1, -7.0]],
		"cock": [[9.0, 0.0], [9.5, 1.0], [11.0, 0.0], [11.7, -2.0], [12.7, 1.5], [13.6, 0.0], [14.9, -2.5], [16.6, -2.0], [18.1, -2.8]],
		"nod": [[9.0, 8.0], [9.45, 19.0], [10.0, 21.0], [10.6, 19.0], [11.1, 17.0], [11.4, 20.0], [11.75, 32.0], [12.1, 33.0], [12.5, 38.0], [13.0, 36.0], [13.6, 30.0], [14.0, 29.0], [14.36, 27.5], [14.88, 6.0], [15.2, 4.0], [15.7, 6.5], [16.6, 4.5], [17.2, 7.0], [18.1, 5.0]],
		"round": [[9.0, 4.0], [9.33, 11.0], [9.55, 14.0], [10.6, 14.0], [11.0, 8.0], [11.17, 2.0], [11.33, -6.0], [11.55, -15.0], [11.9, -18.0], [12.12, -17.0], [12.35, -7.0], [12.6, 8.0], [12.9, 16.0], [13.3, 18.0], [14.0, 14.0], [14.33, 4.0], [14.75, -9.0], [15.3, -8.0], [15.8, -13.0], [17.0, -10.0], [18.1, -13.0]],
		"tilt": [[9.0, 0.0], [9.5, 2.0], [10.8, 1.0], [11.6, -3.0], [12.1, -3.0], [12.8, 1.0], [13.6, -1.5], [14.3, -2.0], [14.9, 0.0], [18.1, 0.0]],
	}
	# His face: down at the place, to the man on his left, over the men.
	var nod := [[9.0, 17.0], [9.5, 23.0], [9.95, 22.0], [10.25, 4.0], [10.75, 3.0], [11.05, 18.0], [11.3, 16.0], [11.5, 14.0], [11.85, 26.0], [12.05, 24.0], [12.4, 28.0], [12.7, 21.0], [13.0, 13.0], [13.35, 7.0], [13.9, 8.0], [14.15, 20.0], [14.35, 22.0], [14.75, 2.0], [15.15, -1.0], [15.38, 9.0], [15.6, 7.0], [15.8, 11.0], [16.0, 7.0], [16.4, 9.0], [16.75, 5.0], [16.95, 10.0], [17.2, 6.0], [17.55, 4.0], [17.75, 9.0], [18.05, 6.0]]
	var round_ := [[9.0, 22.0], [9.4, 32.0], [9.95, 32.0], [10.4, 68.0], [10.8, 69.0], [11.05, 36.0], [11.35, -14.0], [11.8, -30.0], [12.05, -30.0], [12.35, 10.0], [12.65, 25.0], [13.0, 30.0], [13.35, 34.0], [13.95, 30.0], [14.3, 14.0], [14.7, 58.0], [14.95, 70.0], [15.2, 69.0], [15.55, -20.0], [15.85, -34.0], [16.5, -36.0], [17.0, -24.0], [17.5, -20.0], [18.05, -24.0]]
	var tilt := [[9.0, 0.0], [9.5, 4.0], [10.4, 0.0], [11.3, 0.0], [11.8, 5.0], [12.3, 2.0], [13.0, 3.0], [14.0, 2.0], [14.8, 0.0], [15.3, 0.0], [15.7, 9.0], [16.4, 10.0], [17.0, 8.0], [18.05, 6.0]]
	# His right hand. (Palm down as it points, over to face them as it opens.)
	var in_ := Vector3(0.6, -0.8, 0.1)
	var down := Vector3(0.25, -0.95, -0.15)
	var hand_ := [
		[8.9, Vector3(-0.032, 0.97, 0.331), Vector3(0.93, -0.22, 0.3), Vector3(0.1, -0.7, -0.7), R_OUT, TALKS],
		[9.17, Vector3(0.04, 1.151, 0.411), Vector3(0.88, 0.05, 0.47), Vector3(0.0, -0.95, -0.3), R_OUT, SHOWS],
		[9.33, Vector3(0.158, 1.147, 0.511), Vector3(0.80, 0.0, 0.6), Vector3(0.0, -1.0, -0.1), R_OUT, THAT],
		[9.52, Vector3(0.103, 0.975, 0.531), Vector3(0.69, -0.36, 0.63), Vector3(-0.2, -0.88, -0.35), R_OUT, THAT],
		[9.8, Vector3(0.054, 0.918, 0.491), Vector3(0.66, -0.43, 0.62), Vector3(-0.22, -0.85, -0.4), R_OUT, THAT],
		[10.4, Vector3(0.074, 0.914, 0.491), Vector3(0.66, -0.41, 0.63), Vector3(-0.22, -0.85, -0.4), R_OUT, THAT],
		[10.62, Vector3(0.078, 0.93, 0.491), Vector3(0.68, -0.35, 0.64), Vector3(-0.18, -0.88, -0.35), R_OUT, THAT],
		[10.82, Vector3(0.128, 1.03, 0.511), Vector3(0.74, -0.2, 0.62), Vector3(0.0, -0.95, -0.3), R_OUT, THAT],
		[11.0, Vector3(0.111, 1.09, 0.471), Vector3(0.84, 0.0, 0.52), Vector3(0.0, -1.0, 0.0), R_OUT, THAT],
		[11.17, Vector3(0.077, 1.10, 0.411), Vector3(0.93, 0.0, 0.36), Vector3(0.0, -1.0, 0.0), R_OUT, TALKS],
		[11.33, Vector3(0.008, 1.02, 0.371), Vector3(0.95, -0.2, 0.22), Vector3(0.0, -0.9, -0.4), R_OUT, TALKS],
		[11.5, Vector3(-0.242, 0.89, 0.381), Vector3(0.35, -0.75, 0.55), Vector3(0.55, -0.5, -0.6), R_OUT, TALKS],
		[11.72, Vector3(-0.422, 0.85, 0.411), Vector3(-0.25, -0.62, 0.74), Vector3(0.45, -0.75, -0.4), Vector3(-0.8, -0.2, -0.6), SHOWS],
		[12.05, Vector3(-0.442, 0.83, 0.431), Vector3(-0.22, -0.66, 0.72), Vector3(0.45, -0.75, -0.4), Vector3(-0.8, -0.2, -0.6), SHOWS],
		[12.33, Vector3(-0.357, 0.81, 0.431), Vector3(0.1, -0.85, 0.52), Vector3(0.75, -0.2, -0.6), Vector3(-0.9, -0.2, -0.4), TALKS],
		[12.5, Vector3(-0.242, 0.79, 0.491), Vector3(0.3, -0.76, 0.58), Vector3(0.6, -0.3, -0.7), R_OUT, TALKS],
		[12.67, Vector3(-0.033, 0.88, 0.571), Vector3(0.55, -0.45, 0.7), Vector3(0.2, -0.75, -0.6), R_OUT, TALKS],
		[12.83, Vector3(0.112, 0.985, 0.611), Vector3(0.65, -0.18, 0.74), Vector3(0.55, -0.6, -0.55), R_OUT, FLAT, 0.95],
		[13.02, Vector3(0.128, 0.947, 0.631), Vector3(0.62, -0.36, 0.7), Vector3(0.6, -0.45, -0.65), R_OUT, FLAT, 0.95],
		[13.5, Vector3(0.103, 0.93, 0.621), Vector3(0.62, -0.40, 0.68), Vector3(0.6, -0.45, -0.65), R_OUT, FLAT, 0.95],
		[13.95, Vector3(0.093, 0.925, 0.621), Vector3(0.64, -0.38, 0.67), Vector3(0.6, -0.45, -0.65), R_OUT, FLAT, 0.95],
		[14.17, Vector3(0.069, 0.937, 0.611), Vector3(0.72, -0.25, 0.64), Vector3(0.45, -0.75, -0.5), R_OUT, FLAT, 0.95],
		[14.33, Vector3(0.048, 0.935, 0.531), Vector3(0.88, -0.12, 0.46), Vector3(0.2, -0.95, -0.25), R_DOWN, FLAT, 0.95],
		[14.5, Vector3(-0.01, 0.945, 0.42), Vector3(0.90, -0.10, 0.42), Vector3(0.25, -0.92, -0.25), Vector3(-0.6, -0.75, -0.3), FLAT, 0.8],
		[14.57, Vector3(-0.05, 0.925, 0.385), Vector3(0.85, -0.25, 0.44), Vector3(0.4, -0.8, -0.35), Vector3(-0.65, -0.7, -0.4), TALKS, 0.7],
		[14.65, Vector3(-0.135, 0.875, 0.34), Vector3(0.62, -0.6, 0.48), Vector3(0.65, -0.35, -0.5), Vector3(-0.65, -0.6, -0.5), TALKS],
		[14.73, Vector3(-0.205, 0.805, 0.275), Vector3(0.35, -0.86, 0.36), Vector3(0.85, 0.1, -0.4), Vector3(-0.65, -0.5, -0.6), EASY],
		[14.82, Vector3(-0.255, 0.775, 0.19), Vector3(0.12, -0.96, 0.22), Vector3(0.95, 0.1, -0.2), Vector3(-0.65, -0.35, -0.7), EASY],
		[15.12, "hangs"],
		[18.2, "hangs"],
	]
	return _clip_of(18.03 - T0 + 0.1, func(s: float) -> Dictionary:
		var t := T0 + s
		var p := stands(IDLE, 2.0 + 0.9 * s, by, t)
		faces(p, glide(nod, t) + 0.8 * drift(t, 0.4, 5.3), glide(round_, t) + 1.2 * drift(t, 1.9, 6.1), glide(tilt, t))
		goes(p, "R_", hand_, t)
		return p)


## --- With the man beside him ---------------------------------------------------

## A word with weight: his left hand comes up open before him and shuts into a
## fist, and he holds it there; then it goes down and he has turned to the man
## beside him, and hears him out. (T0 18.03)
func fist() -> Array:
	const T0 := 18.03
	var by := {
		"over": [[18.0, 0.0], [18.7, 0.03], [20.35, 0.065], [21.15, -0.005], [22.6, -0.02], [24.2, 0.0], [25.8, 0.01]],
		"on": [[18.0, 0.0], [18.7, 0.025], [20.1, 0.02], [21.0, 0.0], [25.8, 0.0]],
		"down": [[18.0, 0.03], [18.35, 0.026], [18.75, 0.045], [18.98, 0.037], [20.3, 0.035], [21.05, 0.02], [25.8, 0.02]],
		"hip": [[18.0, -8.0], [18.7, -12.0], [20.3, -10.0], [21.3, 4.0], [23.5, 7.0], [25.8, 6.0]],
		"cock": [[18.0, 0.0], [18.8, 1.5], [20.2, 1.0], [21.3, -1.5], [23.4, -2.0], [25.8, -0.8]],
		"nod": [[18.0, 6.0], [18.3, 9.0], [18.68, 29.0], [18.9, 27.0], [19.45, 28.5], [20.1, 26.0], [20.35, 24.0], [20.7, 13.0], [21.15, 3.0], [21.7, 2.0], [22.6, 5.0], [23.4, 4.0], [24.6, 5.5], [25.8, 4.5]],
		"round": [[18.0, -14.0], [18.3, -15.0], [18.66, -23.0], [19.6, -21.0], [20.3, -18.0], [20.8, -6.0], [21.3, 8.0], [22.4, 12.0], [24.0, 14.0], [25.8, 13.0]],
		"tilt": [[18.0, 0.0], [18.7, 3.0], [20.1, 3.0], [21.0, 0.0], [23.0, -1.5], [25.8, 0.0]],
	}
	var nod := [[18.0, 3.0], [18.3, 1.0], [18.62, 14.0], [18.85, 12.0], [19.2, 9.0], [19.45, 13.0], [19.7, 10.0], [20.1, 10.0], [20.32, 16.0], [20.55, 12.0], [20.9, -1.0], [21.5, -3.0], [22.2, -2.0], [22.62, 7.0], [22.95, 6.0], [23.12, 10.0], [23.4, 4.0], [24.0, 1.5], [24.5, 4.0], [25.0, 7.0], [25.25, 9.0], [25.6, 5.0], [25.8, 5.0]]
	var round_ := [[18.0, 0.0], [18.35, 2.0], [18.7, -8.0], [19.3, -4.0], [20.1, -6.0], [20.4, 2.0], [20.62, 20.0], [20.92, 48.0], [21.4, 52.0], [22.3, 51.0], [23.1, 46.0], [24.1, 49.0], [24.55, 54.0], [25.2, 50.0], [25.8, 48.0]]
	var tilt := [[18.0, 0.0], [18.7, 4.0], [20.1, 3.0], [20.8, 0.0], [22.6, -3.0], [23.6, -4.0], [25.8, -1.0]]
	const DOWN := Vector3(0.05, -1.0, 0.0)
	const UNDER_IT := Vector3(-0.35, -0.9, -0.2)
	# (the fist: up a little at the wrist, the shut fingers towards his right)
	const FIST_WAY := Vector3(0.64, 0.30, 0.70)
	const FIST_PALM := Vector3(-0.80, 0.42, 0.35)
	var left_ := [
		[17.93, Vector3(0.27, 0.80, 0.24), Vector3(0.0, -0.8, 0.6), Vector3(-0.95, 0.0, 0.2), Vector3(0.6, -0.4, -0.7), EASY],
		[18.13, Vector3(0.25, 0.86, 0.37), Vector3(0.0, -0.55, 0.83), Vector3(-0.9, 0.15, 0.3), Vector3(0.45, -0.75, -0.5), EASY],
		[18.21, Vector3(0.215, 0.912, 0.433), Vector3(-0.04, -0.34, 0.94), Vector3(-0.86, 0.33, 0.15), Vector3(0.3, -0.87, -0.4), EASY],
		[18.285, Vector3(0.188, 0.976, 0.483), Vector3(-0.1, -0.05, 0.98), Vector3(-0.8, 0.5, 0.0), Vector3(0.12, -0.95, -0.3), TALKS],
		[18.34, Vector3(0.184, 1.068, 0.50), Vector3(-0.1, 0.27, 0.95), Vector3(-0.8, 0.5, -0.2), Vector3(-0.05, -0.95, -0.27), OPEN],
		[18.385, Vector3(0.20, 1.193, 0.494), Vector3(-0.04, 0.60, 0.79), Vector3(-0.83, 0.4, -0.3), Vector3(-0.2, -0.93, -0.22), OPEN],
		[18.425, Vector3(0.226, 1.291, 0.479), Vector3(0.05, 0.84, 0.50), Vector3(-0.87, 0.25, -0.38), UNDER_IT, OPEN],
		[18.465, Vector3(0.26, 1.345, 0.466), Vector3(0.13, 0.94, 0.27), Vector3(-0.9, 0.17, -0.4), UNDER_IT, OPEN],
		[18.505, Vector3(0.303, 1.372, 0.465), Vector3(0.22, 0.96, 0.16), Vector3(-0.9, 0.2, -0.35), UNDER_IT, OPEN],
		[18.545, Vector3(0.346, 1.348, 0.488), Vector3(0.33, 0.91, 0.21), Vector3(-0.88, 0.26, -0.18), UNDER_IT, EASY],
		[18.59, Vector3(0.389, 1.273, 0.539), Vector3(0.48, 0.76, 0.38), Vector3(-0.84, 0.34, 0.08), UNDER_IT, GRIPS],
		[18.635, Vector3(0.423, 1.198, 0.596), Vector3(0.60, 0.50, 0.58), Vector3(-0.79, 0.41, 0.33), UNDER_IT, HARD],
		[18.695, Vector3(0.435, 1.15, 0.64), FIST_WAY, FIST_PALM, UNDER_IT, HARD],
		[18.80, Vector3(0.433, 1.135, 0.645), FIST_WAY, FIST_PALM, UNDER_IT, HARD],
		[18.92, Vector3(0.43, 1.17, 0.637), FIST_WAY + Vector3(0.0, 0.06, 0.0), FIST_PALM, UNDER_IT, HARD],
		[19.32, Vector3(0.429, 1.185, 0.633), FIST_WAY + Vector3(0.0, 0.1, 0.0), FIST_PALM, UNDER_IT, HARD],
		[19.45, Vector3(0.432, 1.152, 0.641), FIST_WAY, FIST_PALM, UNDER_IT, HARD],
		[19.62, Vector3(0.429, 1.18, 0.634), FIST_WAY + Vector3(0.0, 0.07, 0.0), FIST_PALM, UNDER_IT, HARD],
		[20.10, Vector3(0.422, 1.19, 0.627), FIST_WAY + Vector3(0.0, 0.1, 0.0), FIST_PALM, UNDER_IT, HARD],
		[20.32, Vector3(0.375, 1.215, 0.60), Vector3(0.45, 0.55, 0.68), Vector3(-0.8, 0.5, 0.1), UNDER_IT, HARD],
		[20.42, Vector3(0.335, 1.235, 0.555), Vector3(0.32, 0.68, 0.64), Vector3(-0.85, 0.45, -0.05), DOWN, HARD],
		[20.52, Vector3(0.30, 1.24, 0.495), Vector3(0.22, 0.72, 0.6), Vector3(-0.88, 0.4, -0.1), DOWN, HARD],
		[20.61, Vector3(0.275, 1.20, 0.435), Vector3(0.15, 0.55, 0.8), Vector3(-0.92, 0.3, -0.05), DOWN, GRIPS],
		[20.69, Vector3(0.262, 1.11, 0.39), Vector3(0.1, 0.1, 0.98), Vector3(-0.95, 0.15, 0.05), Vector3(0.25, -0.95, -0.15), TALKS],
		[20.78, Vector3(0.262, 0.985, 0.335), Vector3(0.06, -0.45, 0.85), Vector3(-0.96, 0.0, 0.1), Vector3(0.45, -0.75, -0.45), EASY],
		[20.90, Vector3(0.28, 0.86, 0.23), Vector3(0.06, -0.8, 0.5), Vector3(-0.96, -0.05, 0.1), Vector3(0.6, -0.4, -0.7), EASY],
		[21.20, "hangs"], [25.9, "hangs"],
	]
	return _clip_of(25.78 - T0 + 0.1, func(s: float) -> Dictionary:
		var t := T0 + s
		var p := stands(IDLE, 6.2 + 0.7 * s, by, t)
		faces(p, glide(nod, t) + 0.8 * drift(t, 1.4, 4.9), glide(round_, t) + 1.2 * drift(t, 0.2, 5.7), glide(tilt, t))
		goes(p, "L_", left_, t)
		return p)


## (1 is a hand shut round a bar, 2 one shut on nothing: _clenched)
const GRIPS := [0.75, 0.75, 0.8, 0.85, 0.9]
const HARD := [2.0, 2.0, 2.0, 2.0, 2.0]


## His arms folded before him: walk/folded's, laid on his chest as it is in
## `p`, let down by `low` degrees (both as one, round the line through his
## shoulders: they stay locked in each other).
func crossed(p: Dictionary, time: float, low := LOW) -> Dictionary:
	var out := p.duplicate()
	var q := pose_of(CROSSED, time)
	for s in ["L_", "R_"]:
		_arm_as(out, q, s, 1.0)
	var line := (place(out, "L_UpperArm") - place(out, "R_UpperArm")).normalized()
	for s in ["L_", "R_"]:
		spin(out, s + "UpperArm", Quaternion(line, deg_to_rad(low)))
	_thumb_in(out, "R_")
	return out


## The thumb of a hand laid along its first finger, on the palm's side of it.
func _thumb_in(p: Dictionary, side: String) -> void:
	var palm: Vector3 = (palm_of(p, side)[2] as Vector3).normalized()
	var first := _finger(p, side, 1)
	var base: Vector3 = _finger(p, side, 0)[0]
	aim(p, side + "Finger0", side + "Finger01", spot(base.lerp(first[0], 0.62) + palm * 0.02))
	aim(p, side + "Finger01", side + "Finger02", spot((first[0] as Vector3).lerp(first[1], 0.55) + palm * 0.02))
	var thumb := _finger(p, side, 0)
	var to: Vector3 = (first[1] as Vector3) + palm * 0.018
	spin(p, side + "Finger02", b._arc(way((thumb[3] as Vector3) - (thumb[2] as Vector3)).normalized(), way(to - (thumb[2] as Vector3)).normalized()))


## He looks at who spoke, then out over the men as the other answers him, and
## folds his arms: the left one across first, the right one up under it.
## (T0 25.78)
func folds() -> Array:
	const T0 := 25.78
	var by := {
		"over": [[25.7, 0.0], [27.2, 0.01], [28.1, -0.045], [29.3, -0.05]],
		"down": [[25.7, 0.0], [27.45, -0.004], [28.05, 0.008], [29.3, 0.004]],
		"hip": [[25.7, 4.0], [27.3, 3.0], [28.1, -9.0], [29.3, -10.0]],
		"cock": [[25.7, 0.0], [27.3, 0.5], [28.2, -2.4], [29.3, -2.6]],
		"nod": [[25.7, 5.0], [26.3, 3.0], [27.35, 2.0], [27.6, 4.5], [27.95, 1.0], [28.3, -1.0], [28.6, 1.0], [29.3, 0.5]],
		"round": [[25.7, 3.0], [26.4, 4.0], [27.4, 2.0], [27.7, -8.0], [28.05, -17.0], [28.6, -16.0], [29.3, -17.0]],
		"tilt": [[25.7, 0.0], [27.5, 0.0], [28.1, 2.0], [29.3, 1.0]],
	}
	var nod := [[25.7, 12.0], [25.95, 13.0], [26.25, 3.0], [26.7, 2.0], [26.95, 5.5], [27.2, 2.0], [27.42, 3.0], [27.58, 9.0], [27.8, 4.0], [28.2, -1.0], [28.6, 0.0], [28.85, 4.0], [29.1, 1.0], [29.3, 1.0]]
	var round_ := [[25.7, -10.0], [25.95, -8.0], [26.25, 15.0], [26.8, 18.0], [27.4, 16.0], [27.65, 4.0], [27.95, -14.0], [28.3, -17.0], [28.65, -14.0], [28.95, -4.0], [29.3, 2.0]]
	var tilt := [[25.7, 0.0], [26.4, 3.0], [27.3, 2.0], [28.0, -2.0], [29.3, -3.0]]
	var left_ := [
		[25.7, "hangs"], [27.35, "hangs"],
		[27.50, Vector3(0.27, 0.80, 0.20), Vector3(-0.1, -0.85, 0.45), Vector3(-0.9, 0.1, 0.2), Vector3(0.75, -0.3, -0.6), EASY],
		[27.605, Vector3(0.14, 0.80, 0.33), Vector3(-0.45, -0.7, 0.5), Vector3(-0.6, 0.1, -0.7), Vector3(0.9, -0.3, -0.2), EASY],
		[27.70, Vector3(0.03, 0.89, 0.38), Vector3(-0.8, -0.35, 0.4), Vector3(-0.2, 0.0, -0.95), Vector3(0.95, -0.3, 0.0), TALKS],
		[27.83, Vector3(-0.15, 1.07, 0.37), Vector3(-0.97, 0.1, 0.08), Vector3(0.0, -0.1, -0.98), Vector3(0.95, -0.35, 0.15), TALKS],
		[27.95, Vector3(-0.23, 1.14, 0.30), Vector3(-0.92, 0.05, -0.3), Vector3(0.2, -0.3, -0.92), Vector3(0.8, -0.35, 0.4), TALKS],
		[28.28, "crossed"], [29.4, "crossed"],
	]
	var right_ := [
		[25.7, "hangs"], [27.26, "hangs"],
		[27.46, Vector3(-0.33, 0.81, 0.14), Vector3(-0.12, -0.92, 0.3), Vector3(0.9, 0.0, 0.3), Vector3(-0.8, -0.2, -0.6), EASY],
		[27.64, Vector3(-0.34, 0.82, 0.27), Vector3(-0.05, -0.85, 0.5), Vector3(0.9, 0.1, 0.35), Vector3(-0.9, -0.2, -0.4), EASY],
		[27.76, Vector3(-0.27, 0.82, 0.36), Vector3(0.2, -0.75, 0.6), Vector3(0.85, 0.3, 0.1), Vector3(-0.95, -0.25, -0.1), EASY],
		[27.87, Vector3(-0.15, 0.89, 0.37), Vector3(0.7, -0.3, 0.45), Vector3(0.6, 0.55, -0.5), Vector3(-0.95, -0.3, 0.05), TALKS],
		[27.985, Vector3(-0.04, 0.99, 0.32), Vector3(0.93, 0.25, 0.1), Vector3(0.3, 0.3, -0.9), Vector3(-0.9, -0.45, 0.1), OPEN],
		[28.15, Vector3(0.03, 1.12, 0.265), Vector3(0.82, 0.5, 0.2), Vector3(0.35, 0.1, -0.93), Vector3(-0.85, -0.5, 0.2), OPEN],
		[28.38, "crossed"], [29.4, "crossed"],
	]
	return _clip_of(29.17 - T0 + 0.1, func(s: float) -> Dictionary:
		var t := T0 + s
		var p := stands(IDLE, 1.0 + 0.9 * s, by, t)
		faces(p, glide(nod, t) + 0.7 * drift(t, 2.2, 4.1), glide(round_, t) + drift(t, 1.1, 5.0), glide(tilt, t))
		var q := {"crossed": crossed(p, 1.0 + 0.6 * s, LOW)}
		goes(p, "L_", left_, t, q)
		goes(p, "R_", right_, t, q)
		return p)


## How far his folded arms are let down (degrees).
const LOW := 17.0


## His hands on his hips, on his belt and over his kama, his fingers back round
## them: they stay there whatever his hips do.
func on_hips(p: Dictionary) -> Dictionary:
	var out := p.duplicate()
	var mid := spot_of(p, "Pelvis")
	var i := bone("Pelvis")
	var turned := Basis(_quat_own((b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()))
	for s in ["L_", "R_"]:
		var me := 1.0 if s == "L_" else -1.0
		hand(out, s, mid + turned * Vector3(me * 0.188, 0.115, -0.02), turned * Vector3(-me * 0.22, -0.40, -0.88), turned * Vector3(-me, -0.12, 0.25), Vector3(me * 0.85, 0.1, -0.5), ON_HIP)
	return out


const ON_HIP := [0.05, 0.22, 0.24, 0.28, 0.32]


## His orders: his arms come apart, his right hand goes out low over the map
## to his right and from place to place on it; then both his hands go to his
## hips, he has a word for the men, and one for the man at his right. (T0 35.08)
func orders() -> Array:
	const T0 := 35.08
	var by := {
		"over": [[35.0, 0.03], [35.6, 0.028], [36.2, 0.005], [37.2, -0.01], [38.0, 0.0], [38.6, 0.01], [39.6, 0.045], [41.0, 0.05], [42.4, -0.01], [43.2, -0.04], [44.6, -0.045]],
		"on": [[35.0, 0.0], [36.2, 0.02], [38.0, 0.02], [38.6, 0.0], [44.6, 0.0]],
		"down": [[35.0, 0.004], [35.55, 0.0], [36.2, 0.015], [38.0, 0.015], [38.55, -0.004], [39.2, 0.006], [44.6, 0.006]],
		"hip": [[35.0, 0.0], [35.6, 2.0], [36.2, -9.0], [38.0, -8.0], [38.7, 2.0], [41.0, 3.0], [42.8, -5.0], [44.6, -6.0]],
		"cock": [[35.0, 1.5], [36.2, -1.0], [38.0, -1.5], [38.8, 0.5], [39.8, 2.8], [41.2, 2.8], [42.6, -0.5], [43.4, -2.4], [44.6, -2.6]],
		"nod": [[35.0, 1.0], [35.5, 6.0], [36.1, 13.0], [36.9, 14.0], [37.6, 13.0], [38.05, 12.0], [38.6, 1.0], [39.3, 3.0], [40.0, 0.0], [40.9, 2.0], [41.9, 6.0], [42.7, 2.0], [44.6, 2.0]],
		"round": [[35.0, 0.0], [35.5, 3.0], [35.85, -4.0], [36.2, -17.0], [37.2, -18.0], [38.0, -15.0], [38.45, -2.0], [38.9, 3.0], [40.4, 2.0], [41.3, -4.0], [42.6, -8.0], [44.6, -9.0]],
		"tilt": [[35.0, 0.0], [36.2, 0.5], [37.2, -1.0], [38.0, 0.5], [38.7, 0.0], [44.6, 0.0]],
	}
	var nod := [[35.0, 3.0], [35.3, 2.0], [35.6, 16.0], [36.0, 20.0], [36.5, 17.0], [37.0, 11.0], [37.4, 12.0], [38.0, 9.0], [38.24, 14.0], [38.5, 1.0], [38.9, 1.0], [39.25, 8.0], [39.6, 2.0], [40.0, -1.0], [40.35, 1.0], [40.75, 10.0], [41.05, 8.0], [41.35, 14.0], [41.7, 10.0], [42.0, 13.0], [42.35, 7.0], [42.68, -5.0], [43.2, -7.0], [43.6, -2.5], [44.0, -5.5], [44.6, -4.0]]
	var round_ := [[35.0, 19.0], [35.35, 20.0], [35.62, 4.0], [35.95, -20.0], [36.5, -26.0], [37.0, -18.0], [37.5, -24.0], [38.05, -22.0], [38.4, 2.0], [38.8, 8.0], [39.2, 22.0], [39.6, 16.0], [40.1, 6.0], [40.6, 9.0], [40.9, 6.0], [41.25, -20.0], [41.8, -24.0], [42.4, -25.0], [42.75, -33.0], [43.4, -34.0], [44.6, -31.0]]
	var tilt := [[35.0, -2.0], [35.6, 0.0], [36.4, -4.0], [38.0, -3.0], [38.6, 0.0], [39.3, -3.0], [40.2, 0.0], [41.3, 7.0], [42.3, 9.0], [42.8, 3.0], [43.35, 3.0], [43.7, 8.0], [44.6, 6.0]]
	const SIDE := Vector3(-0.7, -0.6, -0.4)
	var right_ := [
		[34.9, "crossed"], [35.18, "crossed"],
		[35.45, Vector3(0.02, 1.20, 0.31), Vector3(0.7, 0.68, 0.25), Vector3(0.45, 0.0, -0.9), Vector3(-0.85, -0.5, 0.2), OPEN],
		[35.58, Vector3(0.0, 1.235, 0.36), Vector3(0.55, 0.75, 0.3), Vector3(0.6, 0.0, -0.8), Vector3(-0.85, -0.5, 0.05), OPEN],
		[35.71, Vector3(0.025, 1.22, 0.385), Vector3(0.6, 0.55, 0.5), Vector3(0.65, 0.1, -0.75), Vector3(-0.85, -0.55, 0.0), OPEN],
		[35.81, Vector3(-0.07, 1.195, 0.41), Vector3(0.3, 0.45, 0.8), Vector3(0.9, 0.1, -0.4), Vector3(-0.8, -0.6, 0.0), OPEN],
		[35.92, Vector3(-0.235, 1.115, 0.43), Vector3(-0.2, 0.05, 0.95), Vector3(0.9, -0.35, 0.1), Vector3(-0.75, -0.65, -0.1), OPEN],
		[36.06, Vector3(-0.42, 0.985, 0.39), Vector3(-0.55, -0.35, 0.75), Vector3(0.6, -0.8, 0.0), SIDE, TALKS],
		[36.26, Vector3(-0.54, 0.875, 0.33), Vector3(-0.7, -0.55, 0.45), Vector3(0.35, -0.8, -0.4), SIDE, SHOWS],
		[36.48, Vector3(-0.555, 0.868, 0.33), Vector3(-0.68, -0.6, 0.42), Vector3(0.35, -0.75, -0.45), SIDE, SHOWS],
		[36.72, Vector3(-0.59, 0.90, 0.33), Vector3(-0.72, -0.5, 0.45), Vector3(0.35, -0.8, -0.4), SIDE, SHOWS],
		[36.98, Vector3(-0.60, 0.92, 0.34), Vector3(-0.72, -0.5, 0.47), Vector3(0.35, -0.85, -0.35), SIDE, SHOWS],
		[37.28, Vector3(-0.565, 0.87, 0.36), Vector3(-0.64, -0.62, 0.48), Vector3(0.35, -0.75, -0.45), SIDE, SHOWS],
		[37.58, Vector3(-0.55, 0.868, 0.37), Vector3(-0.62, -0.62, 0.5), Vector3(0.35, -0.75, -0.45), SIDE, SHOWS],
		[37.98, Vector3(-0.525, 0.885, 0.37), Vector3(-0.58, -0.58, 0.55), Vector3(0.4, -0.78, -0.4), SIDE, SHOWS],
		[38.16, Vector3(-0.45, 0.89, 0.34), Vector3(-0.35, -0.75, 0.55), Vector3(0.7, -0.6, -0.4), SIDE, TALKS],
		[38.34, Vector3(-0.33, 0.80, 0.24), Vector3(-0.05, -0.93, 0.35), Vector3(0.95, 0.0, 0.0), Vector3(-0.8, -0.3, -0.5), EASY],
		[38.48, Vector3(-0.31, 0.815, 0.09), Vector3(0.0, -0.98, -0.1), Vector3(0.95, 0.0, -0.1), Vector3(-0.85, 0.0, -0.6), TALKS],
		[38.66, Vector3(-0.262, 0.915, 0.075), Vector3(0.1, -0.82, -0.54), Vector3(0.97, -0.05, 0.08), Vector3(-0.86, 0.05, -0.55), TALKS],
		[38.86, "hips"], [44.7, "hips"],
	]
	var left_ := [
		[34.9, "crossed"], [35.12, "crossed"],
		[35.42, Vector3(-0.16, 1.17, 0.335), Vector3(-0.9, 0.3, -0.05), Vector3(0.1, -0.2, -0.95), Vector3(0.85, -0.4, 0.3), TALKS],
		[35.57, Vector3(-0.03, 1.18, 0.425), Vector3(-0.65, 0.68, 0.3), Vector3(-0.4, 0.0, -0.9), Vector3(0.85, -0.5, 0.05), OPEN],
		[35.69, Vector3(0.09, 1.10, 0.44), Vector3(-0.65, 0.1, 0.7), Vector3(-0.55, -0.45, -0.65), Vector3(0.85, -0.5, 0.0), TALKS],
		[35.80, Vector3(0.22, 0.97, 0.39), Vector3(-0.3, -0.55, 0.75), Vector3(-0.85, -0.2, -0.4), Vector3(0.8, -0.45, -0.3), EASY],
		[35.93, Vector3(0.315, 0.865, 0.29), Vector3(0.0, -0.85, 0.5), Vector3(-0.95, 0.0, -0.1), Vector3(0.75, -0.3, -0.6), EASY],
		[36.10, Vector3(0.335, 0.795, 0.15), Vector3(0.06, -0.97, 0.15), Vector3(-0.96, -0.05, -0.1), Vector3(0.7, -0.15, -0.7), EASY],
		[36.45, "hangs"], [38.3, "hangs"],
		[38.50, Vector3(0.31, 0.815, 0.07), Vector3(0.0, -0.98, -0.1), Vector3(-0.95, 0.0, -0.1), Vector3(0.85, 0.0, -0.6), TALKS],
		[38.68, Vector3(0.267, 0.91, 0.06), Vector3(-0.1, -0.82, -0.54), Vector3(-0.97, -0.05, 0.08), Vector3(0.86, 0.05, -0.55), TALKS],
		[38.88, "hips"], [44.7, "hips"],
	]
	return _clip_of(44.52 - T0 + 0.1, func(s: float) -> Dictionary:
		var t := T0 + s
		var p := stands(IDLE, 3.4 + 0.8 * s, by, t)
		faces(p, glide(nod, t) + 0.8 * drift(t, 0.9, 5.1), glide(round_, t) + 1.2 * drift(t, 2.7, 6.3), glide(tilt, t))
		var q := {"crossed": crossed(p, 2.0 + 0.6 * s, LOW) if t < 36.4 else p, "hips": on_hips(p) if t > 38.2 else p}
		goes(p, "R_", right_, t, q)
		goes(p, "L_", left_, t, q)
		return p)


## He hears him out: his breath, his eyes, and a slow nod at the end. (T0 44.52)
func hears() -> Array:
	const T0 := 44.52
	var by := {
		"over": [[44.4, 0.0], [46.0, -0.012], [48.0, 0.004]],
		"nod": [[44.4, 3.0], [45.6, 1.5], [46.8, 2.0], [47.2, 4.0], [48.0, 2.0]],
		"round": [[44.4, 2.0], [46.2, 2.0], [47.2, 4.0], [48.0, 8.0]],
	}
	var nod := [[44.4, 4.0], [44.95, 5.0], [45.4, 1.5], [46.1, 0.5], [46.55, 2.0], [46.98, 9.0], [47.3, 3.5], [47.55, 5.0], [47.75, 1.0], [48.0, 0.5]]
	var round_ := [[44.4, -23.0], [45.3, -22.0], [45.8, -17.0], [46.6, -19.0], [47.2, -15.0], [47.62, -5.0], [48.0, -2.0]]
	var tilt := [[44.4, 0.0], [45.6, -2.0], [46.8, -1.0], [47.7, -4.0], [48.0, -4.0]]
	return _clip_of(47.93 - T0 + 0.1, func(s: float) -> Dictionary:
		var t := T0 + s
		var p := stands(IDLE, 7.4 + s, by, t)
		faces(p, glide(nod, t) + 0.6 * drift(t, 0.3, 3.7), glide(round_, t) + 0.9 * drift(t, 1.6, 4.3), glide(tilt, t))
		return p)


## --- Away with his men -----------------------------------------------------------

## The walk he goes off with: its clip, how fast it is played, how far it goes
## in a second then (metres; its left heel lands at its beginning).
const WALK := "walk/march"
const WALK_RATE := 0.93
const WALK_PACE := 1.41 * WALK_RATE
## The way he goes (degrees round to his left from where he stood), and the
## moment his left heel comes down for the first step of it.
const OFF_TO := -133.0
const OFF_AT := 50.84


## He answers him over his shoulder with a nod, turns away to his right and
## walks off with the man who waits there. (T0 47.93; he is walking on as it
## ends.) His way is in the note "root".
func answers() -> Array:
	const T0 := 47.93
	var long := 5.0
	var by := {
		"over": [[47.9, 0.035], [48.5, 0.055], [49.5, 0.06], [49.75, 0.05], [50.05, 0.07], [50.32, 0.05], [50.6, 0.0]],
		"on": [[47.9, 0.0], [48.6, 0.02], [49.8, 0.01], [50.3, 0.0]],
		"down": [[47.9, 0.0], [49.7, 0.0], [50.05, 0.022], [50.45, 0.028], [50.8, 0.0]],
		"hip": [[47.9, -4.0], [48.7, 2.0], [49.7, 2.0], [50.0, 0.0]],
		"cock": [[47.9, -2.0], [48.6, -3.2], [49.7, -3.0], [50.3, 0.0]],
		"nod": [[47.9, 11.0], [48.4, 15.0], [48.95, 12.0], [49.4, 12.5], [49.85, 11.0], [50.15, 9.0], [50.5, 7.0], [50.9, 2.0], [51.4, 0.0]],
		"tilt": [[47.9, 5.0], [48.5, 8.0], [49.2, 7.0], [49.75, 7.5], [50.2, -2.0], [50.6, -2.0], [51.0, 0.0]],
	}
	# His chest and his whole self, round from where he stood: his chest leads.
	var chest_ := [[47.9, -5.0], [48.6, 0.0], [49.6, 0.0], [49.92, -4.0], [50.12, -26.0], [50.28, -58.0], [50.44, -86.0], [50.62, -112.0], [50.95, OFF_TO], [51.3, OFF_TO]]
	var self_ := [[49.96, 0.0], [50.14, -16.0], [50.3, -48.0], [50.46, -82.0], [50.66, -114.0], [50.95, OFF_TO]]
	var nod := [[47.9, 1.0], [48.12, 8.0], [48.35, 2.0], [48.55, 6.0], [48.92, -7.0], [49.2, -4.0], [49.4, -8.0], [49.62, -6.0], [49.86, 4.0], [50.08, 0.0], [50.4, 7.0], [50.7, 3.0], [51.1, 2.0], [53.0, 2.0]]
	var round_ := [[47.9, 14.0], [48.2, 20.0], [48.6, 34.0], [49.0, 46.0], [49.5, 49.0], [50.02, 46.0], [50.2, 34.0], [50.38, 9.0], [50.52, -14.0], [50.68, -35.0], [50.80, -52.0], [50.96, -92.0], [51.14, -122.0], [51.4, OFF_TO], [53.0, OFF_TO]]
	var tilt := [[47.9, 5.0], [48.5, 7.0], [49.1, 2.5], [49.7, 6.0], [50.2, 0.0], [50.8, 0.0], [53.0, 0.0]]
	var gone := func(t: float) -> float:
		return float(glide([[49.98, 0.0], [50.25, 0.02], [50.5, 0.11], [50.68, 0.235], [OFF_AT, FIRST], [OFF_AT + 0.4, FIRST + 0.4 * WALK_PACE], [OFF_AT + 0.8, FIRST + 0.8 * WALK_PACE]], t)) if t < OFF_AT + 0.4 else FIRST + WALK_PACE * (t - OFF_AT)
	var d := Vector3(sin(deg_to_rad(OFF_TO)), 0.0, cos(deg_to_rad(OFF_TO)))
	var treads := _treads()
	# Where his boots tread, in the place he starts from: [ankle, how it lies,
	# the way his knee is out].
	var c0 := spot(Vector3.ZERO)
	var there := func(foot: Array, far: float, turned: float) -> Array:
		var q := Quaternion(up, deg_to_rad(turned))
		return [c0 + q * ((foot[0] as Vector3) - c0) + way(d * far) * m, q * (foot[1] as Quaternion), q * (foot[2] as Vector3)]
	var walks := func(t: float, s: String) -> Array:
		var u := fposmod((t - OFF_AT) * WALK_RATE, b._clip(WALK).length)
		var foot := _footing(pose_of(WALK, u), s)
		foot[0] += _held(treads[s], u) * m
		return there.call(foot, FIRST + WALK_PACE * (t - OFF_AT), OFF_TO)
	var out := []
	var root := PackedFloat32Array()
	for j in int(round(long * FPS)) + 1:
		var t := T0 + j / FPS
		var turned: float = glide(self_, t)
		var far: float = gone.call(t)
		var idle_at := 4.0 + 0.9 * minf(t - T0, 2.6)
		by["round"] = [[0.0, float(glide(chest_, t)) - turned]]
		var p := stands(IDLE, idle_at, by, t)
		var first := pose_of(IDLE, idle_at)
		var w := on([[50.36, 0.0], [51.0, 1.0]], t)
		mixed(p, pose_of(WALK, fposmod((t - OFF_AT) * WALK_RATE, b._clip(WALK).length)), w)
		p[-1] -= up * on([[50.2, 0.0], [50.42, 0.006], [50.68, 0.030], [50.80, 0.034], [51.05, 0.012]], t) * m
		# His boots: the right one opens the turn and comes round the rest of the
		# way on its ball; the left one turns on its ball as his hips go, comes
		# past it, and the walk has them from there.
		var boots := {}
		var r0: Array = there.call(_footing(first, "R_"), 0.0, 0.0)
		var l0: Array = there.call(_footing(first, "L_"), 0.0, 0.0)
		var opens: Array = _on_ball(walks.call(maxf(t, 50.60), "R_"), -OPENS * (1.0 - on([[50.58, 0.0], [50.98, 1.0]], t)), 0.0)
		boots["R_"] = _swings(r0, opens, 49.95, 50.31, 0.085, t) if t < 50.31 else opens
		var rolls := _on_ball(l0, -42.0 * on([[50.03, 0.0], [50.50, 1.0]], t), 30.0 * on([[50.10, 0.0], [50.50, 1.0]], t))
		boots["L_"] = _swings(rolls, walks.call(maxf(t, OFF_AT), "L_"), 50.36, OFF_AT, 0.07, t) if t < OFF_AT else walks.call(t, "L_")
		var back := Quaternion(up, -deg_to_rad(turned))
		for s in ["L_", "R_"]:
			var at_: Vector3 = back * ((boots[s][0] as Vector3) - way(d * far) * m - c0) + c0
			_step(p, s, at_, back * (boots[s][1] as Quaternion), back * (boots[s][2] as Vector3))
		# (his arms are a moment behind his chest as it goes round, and off his sides)
		var late := on([[50.0, 0.0], [50.3, 1.0], [50.42, 0.9], [50.8, 0.0]], t)
		for s in ["L_", "R_"]:
			var me := 1.0 if s == "L_" else -1.0
			spin(p, s + "UpperArm", Quaternion(left, me * deg_to_rad(11.0) * late) * Quaternion(fore, me * deg_to_rad(5.0) * late))
			spin(p, s + "Forearm", Quaternion(left, me * deg_to_rad(6.0) * on([[50.06, 0.0], [50.38, 1.0], [50.5, 0.9], [50.9, 0.0]], t)))
		# (his left elbow is off his side as he leans over to the other man)
		var off := on([[47.4, 0.85], [48.6, 1.0], [49.7, 0.92], [50.24, 0.0]], t)
		spin(p, "L_UpperArm", Quaternion(left, deg_to_rad(7.0) * off) * Quaternion(fore, deg_to_rad(17.0) * off))
		spin(p, "L_Forearm", Quaternion(left, deg_to_rad(-16.0) * off) * Quaternion(fore, deg_to_rad(-12.0) * off))
		faces(p, glide(nod, t), float(glide(round_, t)) - turned, glide(tilt, t))
		out.append(p)
		root.append_array([d.x * far, d.z * far, deg_to_rad(turned), 0.0])
	notes["root"] = root
	return out


## How far he has come as his left heel lands, and how much further round (in
## degrees) his right boot has to come on its ball after it opened the turn.
const FIRST := 0.42
const OPENS := -46.0


## When each boot stands in the walk, and how far off standing still the clip
## has it: {side: [from, to (seconds of the clip), what is missing at each]}.
func _treads() -> Dictionary:
	var out := {}
	var long: float = b._clip(WALK).length
	for s in ["L_", "R_"]:
		var low := INF
		var ys := []
		var n := int(round(long * 60.0))
		for k in n:
			var foot: Vector3 = _footing(pose_of(WALK, k / 60.0), s)[0]
			ys.append([foot.dot(up) / m, (foot.dot(fore)) / m + WALK_PACE / WALK_RATE * k / 60.0, foot.dot(left) / m])
			low = minf(low, ys[-1][0])
		# (the stand goes over the clip's seam for the one of them)
		var from := 0
		while not (float(ys[posmod(from, n)][0]) < low + 0.012 and float(ys[posmod(from - 1, n)][0]) >= low + 0.012):
			from += 1
		var to := from
		while float(ys[posmod(to + 1, n)][0]) < low + 0.012:
			to += 1
		var spots := {}
		var mid := Vector2.ZERO
		for k in range(from, to + 1):
			spots[k] = Vector2(float(ys[posmod(k, n)][2]), float(ys[posmod(k, n)][1]) + WALK_PACE / WALK_RATE * long * floorf(float(k) / n))
			mid += spots[k] / float(to + 1 - from)
		out[s] = [from / 60.0, to / 60.0, long, spots, mid]
	return out


## What to add to a boot of the walk at `u` so that it stands still when it
## stands (metres).
func _held(tread: Array, u: float) -> Vector3:
	var from: float = tread[0]
	var to: float = tread[1]
	var long: float = tread[2]
	if u < from:
		u += long
	var off := func(k: float) -> Vector2:
		var a := int(floorf(k))
		var z: Vector2 = tread[3][mini(a, int(round(to * 60.0)))]
		return (tread[4] as Vector2) - z.lerp(tread[3][mini(a + 1, int(round(to * 60.0)))], k - a)
	var e: Vector2
	if u <= to:
		e = off.call(u * 60.0)
	else:
		e = (off.call(to * 60.0) as Vector2).lerp(off.call(from * 60.0), smoothstep(to, from + long, u))
	return left * e.x + fore * e.y


## A boot turned on its ball: so far round to his left, its heel so far up.
func _on_ball(foot: Array, round_: float, heel: float) -> Array:
	var lies: Quaternion = foot[1]
	var i := bone("L_Foot")
	var ahead: Vector3 = (lies * (b._rest_w[i] as Quaternion).inverse()) * fore
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var ball: Vector3 = (foot[0] as Vector3) + ahead * 0.135 * m - up * 0.085 * m
	var q := Quaternion(up, deg_to_rad(round_)) * Quaternion(up.cross(ahead).normalized(), deg_to_rad(heel))
	return [ball + q * ((foot[0] as Vector3) - ball), q * lies, q * (foot[2] as Vector3)]


## A boot from one place to another between two moments, `high` off the deck on
## the way: heel first off it, and quickest halfway.
func _swings(from: Array, to: Array, t0: float, t1: float, high: float, t: float) -> Array:
	var u := on([[t0, 0.0], [t1, 1.0]], t)
	var at_: Vector3 = (from[0] as Vector3).lerp(to[0], u) + up * high * sin(PI * u) * m
	var q := (from[1] as Quaternion).slerp(to[1], smoothstep(0.0, 0.9, u))
	return [at_, q, (from[2] as Vector3).normalized().slerp((to[2] as Vector3).normalized(), u)]
