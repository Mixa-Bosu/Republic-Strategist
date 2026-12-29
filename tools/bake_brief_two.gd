extends "res://tools/bake_moves.gd"
## The leader of the second detachment, and the rest of the men, in the briefing (scripts/cine/cine_brief.gd). For tools/bake_free.gd
## ("brief_two/<name>" in its table), saved as assets/anims/brief_two.res.
##
## A man who stands is three things on top of each other:
##   - how he moves without meaning to: his hips, back and head out of a
##     recording of somebody waiting (`_waiting`), each against how that man
##     stood on the whole, and put on the way this one stands;
##   - his weight, over from one leg to the other now and then (`_weight`), his
##     boots nailed down where they are (`_boots`);
##   - what he does on purpose: where he looks, and his rifle, which goes with
##     his chest a little late (`_late`), both hands on it.
## Besides "gun" and "free" (tools/bake_moves.gd) a clip can say in its notes
##   alone   a line of [seconds, 0 to 1]: 1 = only one hand is on the rifle
##   fist    "l": it is in his left hand

const BACK := ["Pelvis", "Spine", "Spine1", "Spine2", "Spine4", "Neck1", "Head1"]
const UPRIGHT := "hub/unarmed_idle"

## --- How he stands ------------------------------------------------------------

## Out of a recording: how each part of his back is turned against how it is on
## the whole, and his hips' place against theirs, a frame at a time, `long`
## seconds that go round: the last `over` seconds run into what came before the
## beginning (0: they don't go round).
func _waiting(file: String, from: float, long: float, over := 1.4) -> Array:
	var ps := taken(file, from - over, from + long)
	var e := int(round(over * FPS))
	var n := int(round(long * FPS))
	var rows := []
	for p in ps:
		var rot: Array = b._stand(p)[1]
		var row := {-1: p[-1]}
		for nm in BACK:
			row[nm] = rot[bone(nm)]
		rows.append(row)
	var out := []
	for j in n + 1:
		var row: Dictionary = (rows[j + e] as Dictionary).duplicate()
		var w := smoothstep(0.0, 1.0, float(j - (n - e)) / e) if e > 0 else 0.0
		if w > 0.0:
			var before: Dictionary = rows[j + e - n]
			for k in row:
				row[k] = (row[k] as Vector3).lerp(before[k], w) if k is int else (row[k] as Quaternion).slerp(before[k], w)
		out.append(row)
	# How he stood on the whole.
	var mean := {-1: Vector3.ZERO}
	for nm in BACK:
		var sum := Quaternion(0, 0, 0, 0)
		var first: Quaternion = out[0][nm]
		for j in n:
			var q: Quaternion = out[j][nm]
			sum += q if q.dot(first) >= 0.0 else -q
		mean[nm] = sum.normalized()
	for j in n:
		mean[-1] += out[j][-1] / n
	var d := (mean.Pelvis as Quaternion) * (b._rest_w[bone("Pelvis")] as Quaternion).inverse() * fore
	var straight := Quaternion(up, atan2(fore.x, fore.z) - atan2(d.x, d.z))
	for row in out:
		for nm in BACK:
			row[nm] = (straight * (row[nm] as Quaternion) * (mean[nm] as Quaternion).inverse() * straight.inverse()).normalized()
		row[-1] = straight * ((row[-1] as Vector3) - (mean[-1] as Vector3))
	return out


## That on top of how he stands: `much` of it in his back, `head` in his neck
## and his head, `hips` of the way his hips went.
func _alive(p: Dictionary, row: Dictionary, much := 1.0, head := 0.5, hips := 1.0) -> void:
	var rot: Array = b._stand(p)[1]
	var to := {}
	for nm in BACK:
		var k := head if nm in ["Neck1", "Head1"] else much
		to[nm] = Quaternion.IDENTITY.slerp(row[nm], minf(k, 1.0)) * (rot[bone(nm)] as Quaternion)
	for nm in BACK:
		var now: Quaternion = b._stand(p)[1][bone(nm)]
		spin(p, nm, (to[nm] as Quaternion) * now.inverse())
	p[-1] += Vector3(row[-1].x, 0.35 * row[-1].y, row[-1].z) * hips


## His weight over onto one leg: 1 all on his left, -1 all on his right. That
## hip goes out and up, the other knee gives, his back curves to stay over it
## and that shoulder comes down.
func _weight(p: Dictionary, u: float, how_far := 0.05) -> void:
	p[-1] += (left * how_far * u - up * 0.010 * u * u) * m
	turn(p, "Pelvis", 0.0, 2.5 * u, -4.2 * u)
	turn(p, "Spine", 0.0, -1.0 * u, 2.6 * u)
	turn(p, "Spine1", 0.0, -1.0 * u, 2.4 * u)
	turn(p, "Spine2", 0.0, -0.5 * u, 1.4 * u)
	turn(p, "Neck1", 0.0, 0.0, -1.0 * u)
	turn(p, "Head1", 0.0, 0.0, -1.2 * u)


## His boots flat on the deck where he stands: [to his left, ahead (metres,
## where his ankle is), toes out (degrees, + to his left)], and his heel up
## (degrees) if it is.
func _boots(p: Dictionary, l: Array, r: Array) -> void:
	for s in ["L_", "R_"]:
		var it: Array = l if s == "L_" else r
		var i := bone(s + "Foot")
		var high: float = (b._at(VB + s + "Foot") as Vector3).y / m
		var heel := deg_to_rad(float(it[3])) if it.size() > 3 else 0.0
		var yaw := Quaternion(up, deg_to_rad(float(it[2])))
		var lay := yaw * Quaternion(left, heel) * (b._rest_w[i] as Quaternion)
		# (up on his toes: it is his toes that stay where they are)
		var toe: Vector3 = ((b._at(VB + s + "Toe0") as Vector3) - (b._at(VB + s + "Foot") as Vector3)) / m
		var off := yaw * (toe - Quaternion(left, heel) * toe)
		_step(p, s, spot(Vector3(it[0], high, it[1])) + off * m, lay, yaw * fore)


## A line that goes round is a little late: what it is, and what it was a few
## frames ago. (His rifle hangs from his shoulders: it follows them.)
static func _late(xs: Array, frames: int, k: float, round_ := true) -> Array:
	var out := []
	var n := xs.size() - 1
	for j in xs.size():
		var x: Transform3D = xs[j]
		for d in range(1, frames + 1):
			var before: Transform3D = xs[posmod(j - d, n) if round_ else maxi(j - d, 0)]
			x = x.interpolate_with(before, k)
		out.append(x)
	return out


## A place for his rifle that moves by itself a little: [grip, barrel, top]
## with a drift of a few millimetres and a degree or so in it.
static func _lies_easy(v: Array, t: float, seed: float, long: float, by := 1.0) -> Transform3D:
	var x := lies(v)
	x.origin += Vector3(0.004 * drift(t, seed, long), 0.005 * drift(t, seed + 1.3, long), 0.004 * drift(t, seed + 2.9, long)) * by
	x.basis = Basis(x.basis.x, deg_to_rad(1.6 * by * drift(t, seed + 4.0, long))) * Basis(Vector3.UP, deg_to_rad(1.4 * by * drift(t, seed + 5.7, long))) * x.basis
	return x.orthonormalized()


## A breath: 0 out, 1 in; quicker in than out.
static func _breath(t: float, every: float, off := 0.0) -> float:
	var u := fposmod(t / every + off, 1.0)
	return smoothstep(0.0, 0.42, u) * (1.0 - smoothstep(0.5, 1.0, u))


## His chest up and his shoulders with it as he breathes in.
func _breathes(p: Dictionary, u: float, k := 1.0) -> void:
	turn(p, "Spine2", -1.3 * k * (u - 0.4))
	turn(p, "Neck1", 0.9 * k * (u - 0.4))
	_shoulders(p, 1.5 * k * (u - 0.4), 1.5 * k * (u - 0.4))


## His shoulders up (degrees), each on its own; and forward.
func _shoulders(p: Dictionary, l: float, r: float, l_fwd := 0.0, r_fwd := 0.0) -> void:
	turn(p, "L_Clavicle", 0.0, -l_fwd, -l)
	turn(p, "R_Clavicle", 0.0, r_fwd, r)


## A hand's turn is shared out between his wrist and his forearm; round the
## back of it that can go over from one side to the other in a frame. Kept on
## the side it is on, through the whole clip.
func _rolls_on(out: Array, side: String) -> void:
	var was := 0.0
	for j in out.size():
		var is_ := roll_of(out[j], side)
		var best := is_
		for k in [-0.9 * PI, 0.9 * PI]:
			if absf(is_ + k - was) < absf(best - was):
				best = is_ + k
		if best != is_:
			rolled(out[j], side, best)
		was = best


## Both hands on it.
func _both(p: Dictionary, x: Transform3D, r_elbow: Vector3, l_elbow := Vector3(0.8, -0.8, -0.1), at := UNDER, curl := ON_FORE) -> void:
	grip(p, x, 1.0, ON_GRIP, r_elbow)
	_under(p, x, l_elbow, at, 1.0, curl)


## His left under its barrel, his forearm turned as a clip that has it there.
func _under(p: Dictionary, x: Transform3D, elbow: Vector3, at := UNDER, w := 1.0, curl := ON_FORE) -> void:
	var g := x.basis
	hand(p, "L_", x.origin + g * at, (g.x - g.z * 0.35).normalized(), g.y, elbow, curl, w)


## The same further out under its barrel, his thumb up the side of it.
const FAR_UNDER := Vector3(-0.012, 0.026, -0.325)
const THUMB_UP := [0.12, 0.8, 0.85, 0.9, 0.95]


## --- The men who stand there --------------------------------------------------

## One of them: `who` says how. t: the moment of each frame.
##   long, once (he does not go round), rec [file, from], much [of it in his
##   back, his head, his hips], boots l and r,
##   lean [forward, to his left, tilt], leans (a line: further forward),
##   weight line, face / chin / tilt lines,
##   chest line (how far his chest goes with his face), hold (a rifle's place,
##   given for his chest) or a Callable(t) that gives it (none: his arms are
##   left as they hang), elbows, breath [s, at], fore and curl (where his left
##   is under it, and how), goes (a line of where his hips are over his boots:
##   to his left, up, ahead), hitch (a line: his right shoulder up, degrees)
func _man(who: Dictionary) -> Array:
	var long := float(who.long)
	var n := int(round(long * FPS))
	var once: bool = who.get("once", false)
	var rows := _waiting(who.rec[0], who.rec[1], long, 0.0 if once else 1.4)
	var lean: Array = who.get("lean", [0.0, 0.0, 0.0])
	var much: Array = who.get("much", [1.0, 0.5, 1.0])
	var out := []
	var xs := []
	for j in n + 1:
		var t := j / FPS
		var p := pose_of(UPRIGHT, 0.0)
		_alive(p, rows[j], much[0], much[1], much[2])
		var chest_ := on(who.chest, t)
		var face := on(who.face, t)
		var fwd := float(lean[0]) + on(who.get("leans", [[0.0, 0.0]]), t)
		bend(p, fwd, chest_ + float(lean[1]), float(lean[2]) + on(who.get("side", [[0.0, 0.0]]), t))
		_weight(p, on(who.weight, t), float(who.get("far", 0.05)))
		if who.has("goes"):
			p[-1] += way(path(who.goes, t)) * m
		if who.has("hitch"):
			_shoulders(p, 0.0, on(who.hitch, t))
		var breath := _breath(t, long / float(who.breaths), float(who.get("breath_at", 0.0)))
		_breathes(p, breath, float(who.get("deep", 1.0)))
		look(p, on(who.chin, t) + 0.25 * float(lean[0]) - 0.95 * fwd, face - chest_ - float(lean[1]), on(who.tilt, t))
		_boots(p, who.boots[0], who.boots[1])
		var hold = who.get("hold")
		if hold is Callable:
			hold = hold.call(t)
		if hold != null:
			xs.append(carried(p, _lies_easy(hold, t, float(who.get("seed", 1.0)), long)))
		out.append(p)
	if xs.is_empty():
		return out
	xs = _late(xs, 4, 0.22, not once)
	for j in out.size():
		_both(out[j], xs[j], who.r_elbow, who.l_elbow, who.get("fore", UNDER), who.get("curl", ON_FORE))
	for s in ["L_", "R_"]:
		_rolls_on(out, s)
	notes["gun"] = xs
	notes["free"] = 1.0e6
	return out


## The sentry behind the ring: upright, his rifle across him in both hands, his
## eyes going round the hangar, over the men's heads, and back. 11 s.
const G_HOLD := [Vector3(-0.16, 1.09, 0.24), Vector3(0.82, -0.36, 0.44), Vector3(0.36, 0.93, 0.08)]

func guards(but := {}) -> Array:
	var who := {"long": 11.0, "rec": ["cmu/41_10w", 2.0], "much": [1.0, 0.4, 1.0], "breaths": 3, "seed": 1.7,
		"boots": [[0.135, -0.02, 14.0], [-0.155, 0.02, -20.0]], "lean": [-1.0, 0.0, 0.0],
		"weight": [[0.0, 0.25], [2.6, 0.2], [3.9, -0.55], [8.0, -0.4], [9.3, 0.25], [11.0, 0.25]],
		"chest": [[0.0, 0.0], [1.0, 0.0], [2.3, 7.0], [3.6, 7.0], [5.2, -5.0], [7.4, -6.0], [9.2, 0.0], [11.0, 0.0]],
		"face": [[0.0, 0.0], [0.7, 0.0], [1.5, 28.0], [2.6, 33.0], [3.7, 30.0], [4.7, -18.0], [5.7, -26.0], [7.2, -24.0], [8.4, 2.0], [9.7, 5.0], [11.0, 0.0]],
		"chin": [[0.0, 0.0], [1.4, -3.0], [2.8, 1.0], [4.4, 3.0], [5.8, -3.0], [7.4, 2.0], [9.0, -1.0], [11.0, 0.0]],
		"tilt": [[0.0, 0.0], [1.6, 2.0], [3.6, 1.0], [5.2, -2.5], [7.4, -1.0], [9.0, 0.0], [11.0, 0.0]],
		"hold": G_HOLD, "r_elbow": Vector3(-0.95, -0.55, -0.15), "l_elbow": Vector3(0.75, -0.85, 0.0)}
	who.merge(but, true)
	return _man(who)


## The same man with a comrade close on his left: his rifle low before him, its
## muzzle at the deck.
func guards_low() -> Array:
	return guards({"hold": [Vector3(-0.15, 1.05, 0.23), Vector3(0.56, -0.76, 0.33), Vector3(0.64, 0.65, 0.41)], "r_elbow": Vector3(-0.8, -0.75, -0.3), "l_elbow": Vector3(0.7, -0.9, -0.05)})


## The man at the left end of the ring: his rifle low, muzzle down to his left,
## his weight on his right leg. His eyes go from whoever talks to the map. 9 s.
func waits_l() -> Array:
	return _man({"long": 9.0, "rec": ["cmu/40_12w", 2.4], "much": [1.0, 0.5, 1.2], "breaths": 2, "breath_at": 0.3, "seed": 3.1,
		"boots": [[0.165, 0.09, 22.0], [-0.12, -0.05, -14.0]], "lean": [1.5, 6.0, 0.0],
		"weight": [[0.0, -0.8], [3.4, -0.75], [4.7, 0.35], [6.9, 0.3], [8.2, -0.8], [9.0, -0.8]],
		"chest": [[0.0, 0.0], [2.2, 0.0], [3.6, 4.0], [6.0, 4.0], [7.6, 0.0], [9.0, 0.0]],
		"face": [[0.0, 4.0], [1.9, 5.0], [2.6, 16.0], [4.6, 18.0], [5.3, 2.0], [7.0, 0.0], [7.8, 5.0], [9.0, 4.0]],
		"chin": [[0.0, 2.0], [1.7, 3.0], [2.5, 13.0], [4.4, 14.0], [5.2, 1.0], [7.2, 3.0], [9.0, 2.0]],
		"tilt": [[0.0, -2.0], [2.4, -1.0], [4.4, 3.0], [6.6, 2.0], [8.4, -2.0], [9.0, -2.0]],
		"hold": [Vector3(-0.15, 1.05, 0.23), Vector3(0.72, -0.52, 0.42), Vector3(0.42, 0.84, 0.34)], "r_elbow": Vector3(-0.7, -0.8, -0.45), "l_elbow": Vector3(0.8, -0.8, -0.1)})


## The big back at the left as we look over his shoulder: his rifle up in the
## crook of his left arm. 10 s.
func waits_r() -> Array:
	return _man({"long": 10.0, "rec": ["cmu/40_12w", 14.0], "much": [1.2, 0.5, 1.3], "breaths": 2, "breath_at": 0.1, "deep": 1.3, "seed": 5.3,
		"boots": [[0.13, -0.05, 12.0], [-0.17, 0.06, -24.0]], "lean": [2.0, -4.0, 0.0],
		"weight": [[0.0, 0.5], [1.6, 0.6], [3.4, 0.5], [4.6, -0.7], [6.6, -0.6], [8.6, 0.55], [10.0, 0.5]], "far": 0.06, "side": [[0.0, 1.0], [2.4, 2.0], [4.6, -2.0], [6.6, -1.0], [8.8, 1.0], [10.0, 1.0]],
		"chest": [[0.0, 3.0], [2.0, 3.0], [3.9, -1.0], [6.4, -3.0], [8.5, 2.0], [10.0, 3.0]],
		"face": [[0.0, 0.0], [1.0, 1.0], [1.7, 13.0], [3.6, 15.0], [4.4, 3.0], [6.0, 2.0], [6.7, -7.0], [8.2, -6.0], [9.1, 0.0], [10.0, 0.0]],
		"chin": [[0.0, 1.0], [1.4, 2.0], [2.2, 7.0], [3.8, 6.0], [4.8, 0.0], [6.6, 3.0], [8.4, 1.0], [10.0, 1.0]],
		"tilt": [[0.0, 1.0], [2.0, 3.0], [4.4, -2.0], [7.0, -3.0], [8.9, 1.0], [10.0, 1.0]],
		"hold": [Vector3(-0.09, 1.06, 0.24), Vector3(0.80, 0.42, 0.20), Vector3(-0.35, 0.88, 0.15)], "r_elbow": Vector3(-0.75, -0.75, -0.35), "l_elbow": Vector3(0.5, -1.0, 0.1)})


## The one in the middle, whose rifle points into the picture: held level before
## his chest, its muzzle out to his left and a little up. 11 s.
const C_HOLD := [Vector3(-0.07, 1.20, 0.29), Vector3(0.77, 0.17, 0.60), Vector3(-0.14, 0.98, -0.08)]

func waits_c() -> Array:
	return _man({"long": 11.0, "rec": ["cmu/41_11w", 2.0], "much": [1.2, 0.5, 1.4], "breaths": 2, "breath_at": 0.6, "deep": 1.2, "seed": 7.9,
		"boots": [[0.16, 0.05, 24.0], [-0.13, -0.05, -12.0]], "lean": [1.0, 0.0, 0.0],
		"weight": [[0.0, -0.6], [2.8, -0.7], [4.3, 0.6], [7.4, 0.7], [8.8, -0.55], [11.0, -0.6]],
		"chest": [[0.0, 0.0], [2.4, 1.0], [4.4, -3.0], [6.8, -2.0], [8.6, 2.0], [11.0, 0.0]],
		"face": [[0.0, 15.0], [2.0, 17.0], [2.8, -8.0], [5.2, -9.0], [6.0, 6.0], [8.0, 8.0], [9.2, 16.0], [11.0, 15.0]],
		"chin": [[0.0, 0.0], [2.2, 1.0], [3.2, 6.0], [5.0, 7.0], [6.2, 0.0], [8.8, 2.0], [11.0, 0.0]],
		"tilt": [[0.0, -1.0], [3.4, 1.0], [5.8, 3.0], [8.6, -2.0], [11.0, -1.0]],
		"hold": C_HOLD, "r_elbow": Vector3(-1.0, -0.4, -0.1), "l_elbow": Vector3(0.35, -1.0, 0.2), "fore": FAR_UNDER, "curl": THUMB_UP})


## The one at the right end: his rifle down his front, muzzle at the deck, his
## left hand round it low. 12.5 s.
func waits_e(but := {}) -> Array:
	var who := {"long": 12.5, "rec": ["cmu/41_10w", 4.0], "much": [1.2, 0.5, 1.4], "breaths": 3, "breath_at": 0.75, "seed": 9.4,
		"boots": [[0.12, -0.04, 10.0], [-0.17, 0.07, -22.0]], "lean": [2.5, 5.0, 0.0],
		"weight": [[0.0, 0.75], [4.2, 0.8], [5.6, -0.35], [8.6, -0.45], [10.2, 0.7], [12.5, 0.75]],
		"chest": [[0.0, 0.0], [3.0, 0.0], [4.8, 5.0], [8.0, 5.0], [10.0, 0.0], [12.5, 0.0]],
		"face": [[0.0, 3.0], [3.2, 4.0], [4.0, 15.0], [6.4, 17.0], [7.2, 3.0], [9.4, 1.0], [10.4, 4.0], [12.5, 3.0]],
		"chin": [[0.0, 1.0], [2.8, 2.0], [3.9, 9.0], [6.2, 10.0], [7.2, 1.0], [10.4, 4.0], [12.5, 1.0]],
		"tilt": [[0.0, 2.0], [3.4, 1.0], [5.6, -2.0], [9.0, -3.0], [11.0, 2.0], [12.5, 2.0]],
		"hold": [Vector3(-0.06, 1.15, 0.24), Vector3(0.30, -0.92, 0.25), Vector3(0.62, 0.42, 0.66)], "r_elbow": Vector3(-0.55, -0.85, -0.3), "l_elbow": Vector3(0.75, -0.7, 0.0)}
	who.merge(but, true)
	return _man(who)


## The same man where only his right shoulder is before us: that arm hangs, its
## elbow behind him, so that the shell of it lies closed on his shoulder.
func shoulder() -> Array:
	return waits_e({"hold": [Vector3(-0.17, 1.03, 0.25), Vector3(0.42, -0.79, 0.44), Vector3(0.62, 0.42, 0.66)], "r_elbow": Vector3(-0.35, -0.45, -0.82), "hitch": [[0.0, -3.0]],
		"goes": [[0.0, Vector3(0.0, -0.06, 0.0)], [0.9, Vector3(-0.005, -0.06, 0.0)], [2.1, Vector3(-0.07, -0.055, 0.0)], [4.0, Vector3(-0.07, -0.055, 0.0)], [9.0, Vector3(0.0, -0.06, 0.0)], [12.5, Vector3(0.0, -0.06, 0.0)]]})


## Two backs that we look between, close behind them, 9.1 s each. The left one:
## his weight goes from his left leg on to his right one ahead of it and his arm
## goes out before him, so that his shoulder stays at the edge of the picture as
## we come nearer.
func backs_l() -> Array:
	return _man({"long": 9.1, "once": true, "rec": ["cmu/40_12w", 14.0], "much": [1.1, 0.5, 1.0], "breaths": 2, "breath_at": 0.1, "deep": 1.3, "seed": 5.3,
		"boots": [[0.36, 0.05, 16.0], [-0.06, 0.31, -24.0]], "lean": [2.0, -4.0, 0.0], "leans": [[4.4, 0.0], [7.0, 2.0], [9.1, 3.0]],
		"weight": [[0.0, 0.3], [2.2, 0.5], [4.6, 0.8], [7.4, 0.0], [9.1, -0.5]], "far": 0.05,
		"goes": [[0.0, Vector3(0.26, -0.03, 0.13)], [1.6, Vector3(0.25, -0.03, 0.14)], [3.8, Vector3(0.18, -0.03, 0.17)], [5.8, Vector3(0.16, -0.02, 0.24)], [7.4, Vector3(0.12, -0.005, 0.30)], [9.1, Vector3(0.05, 0.0, 0.32)]],
		"side": [[0.0, -2.0], [3.0, 1.0], [5.4, 2.0], [7.2, 3.0], [9.1, 4.0]],
		"hitch": [[0.0, 0.0], [4.0, 1.0], [6.0, 7.0], [7.6, 9.0], [9.1, 9.0]],
		"chest": [[0.0, 0.0], [3.2, 2.0], [5.4, 3.0], [8.0, 5.0], [9.1, 6.0]],
		"face": [[0.0, 2.0], [1.0, 3.0], [1.7, 13.0], [3.6, 15.0], [4.6, 5.0], [6.0, 4.0], [6.8, -5.0], [9.1, -4.0]],
		"chin": [[0.0, 1.0], [1.4, 2.0], [2.2, 7.0], [3.8, 6.0], [4.8, 0.0], [6.6, 3.0], [9.1, 1.0]],
		"tilt": [[0.0, 1.0], [2.0, 3.0], [4.4, -2.0], [7.0, -3.0], [9.1, -1.0]],
		"hold": func(t: float) -> Array:
			return [Vector3(-0.09, 1.06, 0.24).lerp(Vector3(-0.24, 1.10, 0.36), on([[4.2, 0.0], [6.6, 1.0]], t)), Vector3(0.80, 0.42, 0.20), Vector3(-0.35, 0.88, 0.15)],
		"r_elbow": Vector3(-0.55, -0.9, -0.1), "l_elbow": Vector3(0.5, -1.0, 0.1)})


## The right one, his rifle into the picture as waits_c has it: he looks over at
## the left of the ring first, then ahead.
func backs_r() -> Array:
	return _man({"long": 9.1, "once": true, "rec": ["cmu/41_11w", 4.4], "much": [1.1, 0.5, 1.0], "breaths": 2, "breath_at": 0.6, "deep": 1.2, "seed": 7.9,
		"boots": [[0.20, 0.05, 24.0], [-0.20, -0.05, -14.0]], "lean": [1.0, 0.0, 0.0],
		"weight": [[0.0, -0.3], [1.2, -0.2], [3.8, 0.8], [5.4, 0.85], [7.4, 0.2], [9.1, -0.3]], "far": 0.05,
		"goes": [[0.0, Vector3(0.0, -0.05, 0.0)], [1.2, Vector3(0.0, -0.05, 0.0)], [2.8, Vector3(0.05, -0.05, 0.0)], [4.6, Vector3(0.16, -0.05, 0.0)], [5.6, Vector3(0.155, -0.045, 0.0)], [7.2, Vector3(0.11, -0.03, 0.0)], [9.1, Vector3(0.03, -0.02, 0.0)]],
		"side": [[0.0, 0.0], [2.6, 0.0], [4.6, 5.0], [6.2, 5.0], [9.1, 2.0]],
		"chest": [[0.0, -4.0], [1.4, -4.0], [4.2, 1.0], [6.8, 2.0], [9.1, 1.0]],
		"face": [[0.0, 24.0], [1.2, 25.0], [2.1, 4.0], [3.6, -4.0], [5.2, -6.0], [6.0, 6.0], [9.1, 7.0]],
		"chin": [[0.0, 0.0], [2.2, 1.0], [3.2, 6.0], [5.0, 7.0], [6.2, 0.0], [9.1, 2.0]],
		"tilt": [[0.0, -1.0], [3.4, 1.0], [5.8, 3.0], [9.1, -2.0]],
		"hold": func(t: float) -> Array:
			var u := on([[0.4, 0.0], [3.8, 1.0]], t)
			return [(C_HOLD[0] as Vector3) + Vector3(-on([[0.0, 0.06], [2.6, 0.065], [4.6, 0.16], [9.1, 0.17]], t), on([[2.0, 0.0], [4.6, 0.03], [5.8, 0.045], [9.1, 0.09]], t), 0.0), Vector3(0.58, 0.13, 0.80).lerp(C_HOLD[1], u), C_HOLD[2]],
		"r_elbow": Vector3(-1.0, -0.4, -0.1), "l_elbow": Vector3(0.35, -1.0, 0.2), "fore": FAR_UNDER, "curl": THUMB_UP})


## --- The leader of the second detachment --------------------------------------

## His rifle low before him in both hands, muzzle to his left and a little
## down: as he listens, looks at his chief and then at the map. 10 s.
const LOW := [Vector3(-0.16, 1.11, 0.25), Vector3(0.84, -0.22, 0.48), Vector3(0.24, 0.97, 0.02)]

func listens(but := {}) -> Array:
	var who := {"long": 10.0, "rec": ["cmu/41_11w", 3.0], "much": [1.0, 0.5, 1.2], "breaths": 3, "seed": 11.2,
		"boots": [[0.15, 0.06, 20.0], [-0.14, -0.05, -16.0]], "lean": [1.0, 0.0, 0.0],
		"weight": [[0.0, -0.5], [3.4, -0.6], [4.8, 0.5], [7.4, 0.55], [8.8, -0.5], [10.0, -0.5]],
		"chest": [[0.0, 0.0], [2.6, 0.0], [4.0, 4.0], [6.6, 3.0], [8.4, 0.0], [10.0, 0.0]],
		"face": [[0.0, 0.0], [2.4, -2.0], [4.2, 1.0], [6.2, 0.0], [6.8, 15.0], [8.3, 16.0], [9.0, 1.0], [10.0, 0.0]],
		"chin": [[0.0, 0.0], [2.2, 1.5], [3.4, -1.0], [6.1, 1.0], [6.75, 12.0], [8.1, 13.0], [8.95, 0.0], [10.0, 0.0]],
		"tilt": [[0.0, 0.0], [2.6, 2.5], [4.6, 1.0], [6.4, 0.0], [7.8, 3.0], [10.0, 0.0]],
		"hold": LOW, "r_elbow": Vector3(-0.9, -0.65, -0.2), "l_elbow": Vector3(0.45, -1.0, 0.0)}
	who.merge(but, true)
	return _man(who)


## The same with his knees softer, for a place close beside us.
func listens_low() -> Array:
	return listens({"goes": [[0.0, Vector3(0.0, -0.05, 0.0)]]})


## We are close behind him: he looks across at one of the two who talk, then at
## the other, and leans in over the map as he listens. 3.5 s.
func leans_in() -> Array:
	return _man({"long": 3.5, "once": true, "rec": ["cmu/41_11w", 5.0], "much": [1.0, 0.5, 0.8], "breaths": 1, "breath_at": 0.3, "deep": 1.2, "seed": 6.4,
		"boots": [[0.16, 0.20, 18.0], [-0.17, -0.13, -20.0]], "lean": [3.0, 0.0, 0.0],
		"weight": [[0.0, 0.1], [0.6, 0.15], [2.2, -0.35], [3.5, -0.4]],
		"goes": [[0.0, Vector3(0.0, -0.025, -0.02)], [0.3, Vector3(0.0, -0.025, -0.015)], [2.3, Vector3(0.0, -0.035, 0.105)], [2.9, Vector3(0.0, -0.038, 0.165)], [3.5, Vector3(0.0, -0.04, 0.205)]],
		"leans": [[0.0, 0.0], [0.4, 0.5], [2.6, 8.0], [3.5, 9.5]],
		"chest": [[0.0, 5.0], [0.5, 5.0], [1.7, 1.0], [3.5, 0.0]],
		"face": [[0.0, 24.0], [0.35, 24.0], [1.15, 8.0], [2.3, 6.0], [3.5, 7.0]],
		"chin": [[0.0, 3.0], [0.4, 3.0], [1.2, 1.0], [1.9, 1.5], [2.2, 4.5], [2.55, 1.0], [3.5, 1.5]],
		"tilt": [[0.0, 1.0], [0.9, 0.0], [1.8, -2.0], [3.5, -2.5]],
		"hold": LOW, "r_elbow": Vector3(-0.9, -0.65, -0.2), "l_elbow": Vector3(0.45, -1.0, 0.0)})


## Low close-up of him: he has been spoken to. His chin comes up and his head
## round to whoever it was, tilting as it stays there; a small nod. 2.4 s.
const RAISED := [Vector3(-0.17, 1.17, 0.24), Vector3(0.80, 0.08, 0.56), Vector3(-0.02, 0.99, -0.06)]

func hears() -> Array:
	return _man({"long": 2.4, "once": true, "rec": ["cmu/41_10w", 7.0], "much": [1.0, 0.6, 1.0], "breaths": 1, "breath_at": 0.86, "deep": 1.3, "seed": 2.2, "goes": [[0.0, Vector3(0.0, -0.045, 0.0)]],
		"boots": [[0.15, 0.06, 20.0], [-0.14, -0.05, -16.0]], "lean": [-0.5, -5.0, 0.0],
		"weight": [[0.0, -0.45], [0.15, -0.45], [1.5, 0.2], [2.4, 0.25]],
		"chest": [[0.0, -1.0], [0.1, -1.0], [0.75, 3.0], [1.9, 2.0], [2.4, 0.0]],
		"face": [[0.0, -5.0], [0.08, -5.0], [0.45, -9.0], [1.0, -11.0], [1.95, -15.0], [2.4, -24.0]],
		"chin": [[0.0, 3.0], [0.06, 3.0], [0.4, -4.0], [0.9, -4.5], [1.18, 1.5], [1.42, -2.5], [1.9, -2.0], [2.4, 0.0]],
		"tilt": [[0.0, 0.5], [0.12, 0.5], [0.65, 5.0], [1.3, 6.5], [2.1, 5.5], [2.4, 4.0]],
		"hold": func(t: float) -> Array:
			var u := on([[0.05, 0.0], [0.8, 1.0], [2.4, 0.8]], t)
			return [Vector3(-0.17, 1.22, 0.25) - Vector3(0.0, 0.022, 0.0) * u, Vector3(0.74, 0.10, 0.62) + Vector3(0.0, 0.02, 0.0) * u, Vector3(-0.02, 0.99, -0.06)],
		"r_elbow": Vector3(-0.8, -0.85, -0.25), "l_elbow": Vector3(0.9, -0.75, 0.05), "curl": THUMB_UP})


## --- His question -------------------------------------------------------------
## 3.9 s. His rifle goes from before him, muzzle up and round, down to hang at
## his right side; his left hand stays behind as it leaves, opens, comes up
## before his chest, thumb up, stays there while he asks, goes out to the man
## and drops, palm up: a short shrug.

## [seconds, its grip, its barrel, its top], given for his chest.
const Q_GUN := [
	[0.00, Vector3(-0.17, 1.15, 0.24), Vector3(0.89, 0.06, 0.42), Vector3(0.0, 1.0, -0.05)],
	[0.68, Vector3(-0.17, 1.15, 0.24), Vector3(0.89, 0.06, 0.42), Vector3(0.0, 1.0, -0.05)],
	[0.96, Vector3(-0.185, 1.165, 0.25), Vector3(0.86, 0.15, 0.48), Vector3(-0.1, 0.98, -0.12)],
	[1.16, Vector3(-0.23, 1.19, 0.285), Vector3(0.70, 0.26, 0.66), Vector3(-0.15, 0.96, -0.2)],
	[1.34, Vector3(-0.29, 1.185, 0.325), Vector3(0.46, 0.28, 0.84), Vector3(-0.08, 0.96, -0.26)],
	[1.49, Vector3(-0.345, 1.13, 0.345), Vector3(0.24, 0.14, 0.96), Vector3(0.0, 0.99, -0.14)],
	[1.63, Vector3(-0.385, 1.03, 0.32), Vector3(0.08, -0.16, 0.98), Vector3(0.0, 0.98, 0.16)],
	[1.77, Vector3(-0.405, 0.92, 0.25), Vector3(-0.02, -0.52, 0.85), Vector3(0.0, 0.85, 0.52)],
	[1.92, Vector3(-0.40, 0.835, 0.175), Vector3(-0.02, -0.78, 0.62), Vector3(0.0, 0.62, 0.78)],
	[2.13, Vector3(-0.39, 0.80, 0.125), Vector3(0.01, -0.90, 0.44), Vector3(0.0, 0.44, 0.90)],
	[2.46, Vector3(-0.385, 0.80, 0.125), Vector3(0.02, -0.88, 0.47), Vector3(0.0, 0.47, 0.88)],
	[3.90, Vector3(-0.385, 0.80, 0.12), Vector3(0.03, -0.89, 0.45), Vector3(0.0, 0.45, 0.89)]]
## [seconds, the middle of his left palm, his fingers' way, his palm's, his elbow's].
const Q_HAND := [
	[0.94, Vector3(0.095, 1.145, 0.345), Vector3(-0.40, 0.08, 0.91), Vector3(-0.30, 0.95, -0.10), Vector3(0.85, -0.75, 0.0)],
	[1.10, Vector3(0.070, 1.150, 0.36), Vector3(-0.72, 0.02, 0.69), Vector3(-0.10, 0.95, -0.28), Vector3(0.80, -0.85, 0.02)],
	[1.23, Vector3(0.045, 1.180, 0.362), Vector3(-0.85, 0.10, 0.50), Vector3(0.02, 0.88, -0.45), Vector3(0.70, -0.95, 0.05)],
	[1.34, Vector3(0.025, 1.245, 0.355), Vector3(-0.89, 0.24, 0.37), Vector3(0.10, 0.80, -0.58), Vector3(0.62, -1.0, 0.05)],
	[1.46, Vector3(0.005, 1.320, 0.340), Vector3(-0.89, 0.36, 0.27), Vector3(0.16, 0.74, -0.65), Vector3(0.58, -1.0, 0.05)],
	[1.60, Vector3(-0.010, 1.378, 0.328), Vector3(-0.89, 0.38, 0.22), Vector3(0.18, 0.74, -0.64), Vector3(0.56, -1.0, 0.05)],
	[1.80, Vector3(-0.018, 1.392, 0.325), Vector3(-0.90, 0.36, 0.22), Vector3(0.17, 0.76, -0.62), Vector3(0.56, -1.0, 0.05)],
	[2.15, Vector3(-0.022, 1.384, 0.330), Vector3(-0.91, 0.33, 0.24), Vector3(0.16, 0.79, -0.59), Vector3(0.56, -1.0, 0.05)],
	[2.46, Vector3(-0.034, 1.392, 0.336), Vector3(-0.92, 0.31, 0.25), Vector3(0.16, 0.80, -0.58), Vector3(0.56, -1.0, 0.05)],
	[2.62, Vector3(-0.042, 1.366, 0.348), Vector3(-0.92, 0.26, 0.29), Vector3(0.14, 0.85, -0.50), Vector3(0.57, -1.0, 0.04)],
	[2.76, Vector3(-0.050, 1.298, 0.368), Vector3(-0.91, 0.18, 0.36), Vector3(0.10, 0.92, -0.36), Vector3(0.60, -1.0, 0.02)],
	[2.92, Vector3(-0.062, 1.232, 0.388), Vector3(-0.90, 0.10, 0.42), Vector3(0.06, 0.97, -0.22), Vector3(0.58, -1.0, 0.0)],
	[3.10, Vector3(-0.080, 1.216, 0.400), Vector3(-0.89, 0.10, 0.44), Vector3(0.06, 0.98, -0.18), Vector3(0.55, -1.0, 0.0)],
	[3.32, Vector3(-0.092, 1.226, 0.404), Vector3(-0.89, 0.13, 0.43), Vector3(0.08, 0.98, -0.18), Vector3(0.55, -1.0, 0.0)],
	[3.60, Vector3(-0.086, 1.220, 0.402), Vector3(-0.89, 0.12, 0.43), Vector3(0.08, 0.98, -0.18), Vector3(0.55, -1.0, 0.0)],
	[3.90, Vector3(-0.082, 1.216, 0.400), Vector3(-0.90, 0.11, 0.42), Vector3(0.08, 0.98, -0.18), Vector3(0.55, -1.0, 0.0)]]
## His fingers as it lets go, as it is held up, and as it goes out to them.
const LET_GO := [0.2, 0.22, 0.28, 0.34, 0.40]
const CUPPED := [0.0, 0.10, 0.17, 0.25, 0.34]
const HELD_OUT := [0.0, 0.03, 0.08, 0.14, 0.22]


## An open hand that asks for something: its fingers spread and its thumb stood
## up out of the palm, `u` of the way.
func _asks_with(p: Dictionary, side: String, u: float) -> void:
	if u <= 0.0:
		return
	var at_ := place(p, side + "Finger2")
	var along := (at_ - place(p, side + "Hand")).normalized()
	var over := (place(p, side + "Finger1") - place(p, side + "Finger4")).normalized()       # from his little finger to his first
	var palm := along.cross(over) if side == "L_" else over.cross(along)
	if palm.dot(_curls_to(p, side)) < 0.0:
		palm = -palm
	for f in [[1, 9.0], [2, 2.0], [3, -5.0], [4, -13.0]]:
		var q := Quaternion(along.cross(over).normalized(), deg_to_rad(float(f[1]) * u))
		spin(p, "%sFinger%d" % [side, f[0]], q)
	var root := place(p, side + "Finger0")
	var now := (place(p, side + "Finger01") - root).normalized()
	aim(p, side + "Finger0", side + "Finger01", root + now.slerp((along * 0.35 + over * 0.60 + palm * 0.72).normalized(), 0.85 * u) * 0.05 * m)


## The way his fingers curl: out of his palm.
func _curls_to(p: Dictionary, side: String) -> Vector3:
	var a := place(p, side + "Finger2")
	var c := place(p, side + "Finger21")
	var d := place(p, side + "Finger22")
	var first := (c - a).normalized()
	return (d - c) - first * (d - c).dot(first)


## A line of [seconds, vector, vector, ...] gone through without a stop.
static func _lines(rows: Array, t: float) -> Array:
	var out := []
	for k in range(1, (rows[0] as Array).size()):
		out.append(flow(rows.map(func(r: Array) -> Array: return [r[0], r[k]]), t))
	return out


func asks() -> Array:
	var long := 3.9
	var n := int(round(long * FPS))
	var rows := _waiting("cmu/41_10w", 9.0, long, 0.0)
	var out := []
	var xs := []
	for j in n + 1:
		var t := j / FPS
		var p := pose_of(UPRIGHT, 0.0)
		_alive(p, rows[j], 1.0, 0.5, 1.0)
		# His weight goes onto his right leg under the rifle as it swings out, and
		# off it again as he puts it to him.
		var w := on([[0.0, 0.25], [0.62, 0.35], [1.45, -0.75], [2.3, -0.65], [3.05, -0.15], [3.9, -0.2]], t)
		var hips := on([[0.0, 0.0], [0.75, 1.0], [1.7, -2.5], [2.6, -2.5], [3.9, -2.0]], t)
		var chest_ := on([[0.0, -4.0], [0.72, -1.0], [1.5, -5.0], [2.0, -5.0], [2.62, -7.0], [3.0, -3.0], [3.9, -3.5]], t)
		var face := on([[0.0, -20.0], [0.05, -20.0], [0.5, -37.0], [1.1, -36.0], [1.75, -39.0], [2.5, -43.0], [3.05, -38.0], [3.9, -40.0]], t)
		var nod := on([[0.0, 0.0], [0.45, 1.0], [0.95, 3.5], [1.35, -1.0], [1.72, 2.0], [2.0, -2.0], [2.35, 0.0], [2.62, -3.0], [2.98, 3.0], [3.3, -1.0], [3.9, -0.5]], t)
		var tilt := on([[0.0, 1.0], [0.8, 0.0], [1.6, -3.0], [2.4, -1.0], [2.72, 0.0], [3.08, 9.0], [3.45, 7.0], [3.9, 7.5]], t)
		var fwd := on([[0.0, 0.0], [0.6, -1.0], [1.3, 2.0], [2.2, 2.0], [2.62, 5.0], [3.05, 1.0], [3.9, 2.0]], t)
		turn(p, "Pelvis", 0.0, hips)
		bend(p, fwd, chest_, on([[0.0, 0.0], [0.7, 1.0], [1.5, -3.0], [2.4, -1.5], [3.1, 1.0], [3.9, 0.5]], t))
		_weight(p, w)
		_breathes(p, _breath(t, 3.4, 0.62), 1.2)
		# (the shrug: both of them up, the left one more, and down again)
		var shrug := on([[2.62, 0.0], [2.98, 1.0], [3.22, 0.85], [3.75, 0.15], [3.9, 0.12]], t)
		var lifts := on([[0.9, 0.0], [1.5, 1.0], [2.6, 1.0], [2.95, 0.2], [3.9, 0.2]], t)
		var drags := on([[0.75, 0.0], [1.1, -0.6], [1.75, 1.0], [2.3, 0.8], [3.9, 0.8]], t)
		_shoulders(p, 10.0 * shrug + 3.0 * lifts, 8.0 * shrug - 4.0 * drags, 6.0 * lifts, 3.0 * on([[0.6, 0.0], [1.15, 1.0], [1.7, -0.6], [3.9, -0.4]], t))
		look(p, nod - 0.7 * fwd, face - chest_ - hips, tilt)
		_boots(p, [0.15, 0.06, 20.0], [-0.14, -0.05, -16.0])
		var gun := _lines(Q_GUN, t)
		xs.append(carried(p, _lies_easy(gun, t, 6.1, 7.0, 0.8)))
		out.append(p)
	xs = _late(xs, 3, 0.2, false)
	for j in out.size():
		var t := j / FPS
		var p: Dictionary = out[j]
		var x: Transform3D = xs[j]
		var hangs := on([[0.75, 0.0], [1.7, 1.0]], t)
		grip(p, x, 1.0, ON_GRIP, Vector3(-0.9, -0.65, -0.2).slerp(Vector3(-0.55, -0.35, -0.75), hangs))
		# His left: under the rifle until it lifts off it, then on its own.
		var g := x.basis
		var lets_go := on([[0.86, 0.0], [1.08, 1.0]], t)
		var q := _lines(Q_HAND, t)
		var c := chest(p) * chest(pose_of(ARMED, 0.0)).affine_inverse()
		var own := [c * (q[0] as Vector3), c.basis * (q[1] as Vector3), c.basis * (q[2] as Vector3)]
		var there := [x.origin + g * UNDER, (g.x - g.z * 0.35).normalized(), g.y]
		var way_ := between(there, own, lets_go)
		var curl := curls(curls(curls(ON_FORE, LET_GO, on([[0.78, 0.0], [1.04, 1.0]], t)), CUPPED, on([[1.12, 0.0], [1.52, 1.0]], t)), HELD_OUT, on([[2.4, 0.0], [2.9, 1.0], [3.4, 0.7], [3.9, 0.6]], t))
		hand(p, "L_", (there[0] as Vector3).lerp(own[0], lets_go), way_[0], way_[1], Vector3(0.8, -0.8, 0.0).lerp(q[3], lets_go), curl)
		_asks_with(p, "L_", on([[0.90, 0.0], [1.30, 1.0], [2.3, 0.85], [2.95, 1.1], [3.9, 1.0]], t))
	for s in ["L_", "R_"]:
		_rolls_on(out, s)
	notes["gun"] = xs
	notes["free"] = 1.0e6
	notes["alone"] = [[0.84, 0.0], [0.92, 1.0]]
	return out


## --- Men who go somewhere ------------------------------------------------------
##
## A man on his way is put together out of stretches (Way): he stands, he
## walks, he gets up on something, he turns about, one running over into the
## next (`_on_to`). Where that takes him is reckoned up frame by frame and bent
## a little, so that he is where he should be when he should be (`_goes`). Then
## his boots: while one of them stands it stays on its spot, flat on the deck
## or on the gunship's floor, and what that is different from what his clip has
## goes out of it, or into it, while it is in the air. His hips give where a
## leg would not reach. Last his rifle and his hands.

## Her floor is a step up from the deck: how high, and where it ends towards the
## ring (z, at x = 0, and how much further in for each metre to the right).
const BAY_UP := 0.244
const EDGE := -2.28
const SLANT := -0.092
## Nobody treads on that edge: the joint of his toes is at least so far this
## side of it, or so far inside.
const SHORT_OF := 0.24
const INSIDE := 0.35
## How much room there is under a boot that swings over it, and how long before
## and after the first boot is up there his hips go up.
const CLEARS := 0.045
const RISES := Vector2(0.20, 0.24)
## How high the joint of a man's toes and his ankle are over what he stands on.
const TOE := 0.02
const ANKLE := 0.118
## His ankle, his boot flat: ahead of it his toes, and how much lower.
const HEEL_TO_TOE := Vector2(0.136, 0.09)
## The least there is between his shin and the way his boot points (radians).
const ANKLE_BENDS := 1.08
## A boot stands while its toes go slower than this (m/s) in his clip.
const TREADS := 0.55
## How far a standing boot's toes can point in or out from the way he faces
## (degrees): further round than that he turns on the ball of it.
const TOES_IN := 24.0
const TOES_OUT := 46.0


## A stretch of his way.
class Way extends RefCounted:
	var poses := []
	var by := []               ## from the frame before: [to his left, ahead (metres), round to his left (radians)]
	var far := []              ## how long his steps are against the pose's
	var down := []             ## which boots stand [left, right], where the clip says so (1, 0; -1: it doesn't)

	func add(p: Dictionary, v: Vector3, steps := 1.0, boots := [-1, -1]) -> void:
		poses.append(p)
		by.append(v)
		far.append(steps)
		down.append(boots)


func _stays(poses: Array) -> Way:
	var w := Way.new()
	for p in poses:
		w.add(p, Vector3.ZERO)
	return w


## How fast a clip that walks on the spot goes (metres a second): what its
## standing boots do under him.
var _paces := {}

func _pace(clip: String) -> float:
	if not _paces.has(clip):
		var a: Animation = b._clip(clip)
		if a.has_meta("feet"):
			_paces[clip] = float(a.get_meta("speed"))
			return _paces[clip]
		var n := 60
		var sum := 0.0
		var count := 0
		var was := {}
		for k in n + 1:
			var p := pose_in(a, a.length * k / n)
			var toes := {"L_": spot_of(p, "L_Toe0"), "R_": spot_of(p, "R_Toe0")}
			if k > 0:
				var s := "L_" if toes["L_"].y < toes["R_"].y else "R_"
				var v: float = -((toes[s] as Vector3).z - (was[s] as Vector3).z) / (a.length / n)
				if v > 0.0:
					sum += v
					count += 1
			was = toes
		_paces[clip] = sum / count
	return _paces[clip]


## How far into a clip that walks on the spot a boot of his comes down
## (seconds).
func _comes_down(clip: String, side: String) -> float:
	var a: Animation = b._clip(clip)
	if a.has_meta("feet"):
		return float((a.get_meta("feet") as PackedFloat32Array)[0 if side == "L_" else 2]) * a.length
	var n := int(round(a.length * FPS))
	var stands := []
	for k in n:
		var x := spot_of(pose_in(a, a.length * k / n), side + "Toe0")
		var y := spot_of(pose_in(a, a.length * ((k + 1) % n) / n), side + "Toe0")
		stands.append(Vector3(y.x - x.x, y.y - x.y, y.z - x.z + _pace(clip) * a.length / n).length() * n / a.length < TREADS)
	# (the longest time it stands, and the beginning of that)
	var best := 0
	var from := 0
	for k in n:
		var long := 0
		while long < n and stands[(k + long) % n]:
			long += 1
		if long > best:
			best = long
			from = k
	return a.length * from / n


## He walks or runs as `clip` does, from `from` seconds into it: `rate`, a line
## over this stretch's time, is how fast it is played, `far` how long his steps
## are against the clip's.
func _walks(clip: String, from: float, long: float, rate: Array, far := [[0.0, 1.0]]) -> Way:
	var w := Way.new()
	var a: Animation = b._clip(clip)
	var c := from
	var feet: PackedFloat32Array = a.get_meta("feet", PackedFloat32Array())
	for j in int(round(long * FPS)) + 1:
		var r := on(rate, j / FPS)
		if j > 0:
			c += r / FPS
		var boots := [-1, -1]
		if not feet.is_empty():
			for k in 2:
				boots[k] = 1 if fposmod(c / a.length - feet[k * 2], 1.0) <= fposmod(feet[k * 2 + 1] - feet[k * 2], 1.0) else 0
		w.add(pose_in(a, fposmod(c, a.length)), Vector3(0.0, _pace(clip) * r * on(far, j / FPS) / FPS, 0.0), on(far, j / FPS), boots)
	return w


## The same, begun where it must be for his `side` boot to come down `at`
## seconds into this stretch.
func _walks_to(clip: String, side: String, at_: float, long: float, rate: Array, far := [[0.0, 1.0]]) -> Way:
	var gone := 0.0
	for j in range(1, int(round(at_ * FPS)) + 1):
		gone += on(rate, j / FPS) / FPS
	return _walks(clip, fposmod(_comes_down(clip, side) - gone, b._clip(clip).length), long, rate, far)


## He does what a clip that takes him somewhere (its "root") does, from c0 to
## c1, `rate` times as fast.
func _does(clip: String, c0: float, c1: float, rate: float) -> Way:
	var w := Way.new()
	var a: Animation = b._clip(clip)
	var root: PackedFloat32Array = a.get_meta("root")
	var n := int(round((c1 - c0) / rate * FPS))
	var was := []
	for j in n + 1:
		var c := lerpf(c0, c1, float(j) / n)
		var r := _rooted(root, c)
		# (the way his hips went: the game goes by a spot AHEAD behind them)
		var is_at := Vector2(float(r[0]) - AHEAD * sin(r[2]), float(r[1]) - AHEAD * cos(r[2]))
		var v := Vector3.ZERO
		if j > 0:
			var d := (is_at - (was[0] as Vector2)).rotated(float(was[1]))
			v = Vector3(d.x, d.y, float(r[2]) - float(was[1]))
		w.add(pose_in(a, minf(c, a.length)), v)
		was = [is_at, r[2]]
	return w


## One stretch and then another, the last `over` frames of the one into the
## first of the other.
func _on_to(a: Way, c: Way, over: int) -> Way:
	var w := Way.new()
	var na := a.poses.size() - over
	for j in na:
		w.add(a.poses[j], a.by[j], a.far[j], a.down[j])
	for j in c.poses.size():
		var p: Dictionary = c.poses[j]
		var v: Vector3 = c.by[j]
		var far := float(c.far[j])
		var boots: Array = c.down[j]
		if j < over:
			var u := smoothstep(0.0, 1.0, (j + 1.0) / (over + 1.0))
			var q: Dictionary = (a.poses[na + j] as Dictionary).duplicate()
			mixed(q, p, u)
			p = q
			v = (a.by[na + j] as Vector3).lerp(v, u)
			far = lerpf(float(a.far[na + j]), far, u)
			if u < 0.5:
				boots = a.down[na + j]
		w.add(p, v, far, boots)
	return w


## The first `n` frames of a stretch.
func _until(w: Way, n: int) -> Way:
	var out := Way.new()
	for j in mini(n, w.poses.size()):
		out.add(w.poses[j], w.by[j], w.far[j], w.down[j])
	return out


## Out of a walk into a clip that takes him somewhere, at the moment round
## `at_` (seconds) and at the place in the clip's first `slack` seconds from
## c0 where his legs are most alike.
func _breaks_into(w: Way, at_: float, clip: String, c0: float, slack: float, c1: float, rate: float, over: int, near := 5) -> Way:
	var a: Animation = b._clip(clip)
	var legs := func(x: Dictionary) -> Array:
		var hips := spot_of(x, "Pelvis")
		return ["L_Calf", "L_Foot", "R_Calf", "R_Foot"].map(func(nm: String) -> Vector3: return spot_of(x, nm) - hips)
	var best := 1.0e9
	var cut := 0
	var from := c0
	var middle := int(round(at_ * FPS))
	for j in range(middle - near, mini(middle + near, w.poses.size() - over - 2) + 1):
		var p: Array = legs.call(w.poses[j])
		var p2: Array = legs.call(w.poses[j + 1])
		for k in int(slack * FPS) + 1:
			var q: Array = legs.call(pose_in(a, c0 + k / FPS))
			var q2: Array = legs.call(pose_in(a, c0 + k / FPS + rate / FPS))
			var off := 0.0
			for i in 4:
				off += (p[i] as Vector3).distance_squared_to(q[i]) + 6.0 * ((p2[i] - p[i]) as Vector3).distance_squared_to(q2[i] - q[i])
			if off < best:
				best = off
				cut = j
				from = c0 + k / FPS
	return _on_to(_until(w, cut + over / 2), _does(clip, maxf(from - over / 2 * rate / FPS, 0.0), c1, rate), over)


## How far a place is from the edge of her floor (metres; under 0: inside).
static func _short_of(x: float, z: float) -> float:
	return z - EDGE - SLANT * x


## What he treads on at a place.
static func _floor_at(x: float, z: float) -> float:
	return BAY_UP if _short_of(x, z) < 0.0 else 0.0


## How high a boot that swings by has to be at a place: up before it is over the
## edge, and down again only well inside.
static func _swings_over(x: float, z: float) -> float:
	var out := _short_of(x, z)
	return (BAY_UP + CLEARS * smoothstep(-0.20, -0.04, out)) * (1.0 - smoothstep(0.09, 0.38, out))


static func _round(v: Vector2, yaw: float) -> Vector2:
	# (his left and ahead -> the hangar's x and z)
	return Vector2(v.x * cos(yaw) + v.y * sin(yaw), -v.x * sin(yaw) + v.y * cos(yaw))


## He goes his way. `from` is where he starts, as the scene's table has him: x,
## z, the way he faces (degrees). `faces`: [seconds, degrees], `is_at`:
## [seconds, x, z], where he should be by then. body: (seconds, his pose),
## what he does with his back and his head. stands: {"L_": [[from, to], ...]},
## when a boot stands whatever his clips have it do (he goes from standing into
## a walk); [from, to, x, z] says where its toes are as well, and "else": [from,
## to] is when they stand at no other time. Where he comes to the gunship he
## goes up on her floor in his stride: the boot that is first in there takes him
## up (`rises`: from how long before it is down to how long after). calm: a line,
## how much of the up and down of his hips is taken out. Returns his poses;
## "root" is in the notes.
func _goes(w: Way, from: Vector3, faces: Array, is_at: Array, body := Callable(), stands := {}, rises := RISES, calm := []) -> Array:
	var n := w.poses.size()
	# ---- the way he is turned and where he is
	var yaws := PackedFloat32Array()
	var yaw := deg_to_rad(from.z)
	for j in n:
		yaw += float((w.by[j] as Vector3).z) if j > 0 else 0.0
		yaws.append(yaw)
	var line := [[0.0, 0.0]]
	for k in faces:
		line.append([float(k[0]), deg_to_rad(float(k[1])) - yaws[mini(int(round(float(k[0]) * FPS)), n - 1)]])
	var turned := yaws.duplicate()
	for j in n:
		turned[j] += on(line, j / FPS)
	var spots := PackedVector2Array([Vector2(from.x, from.y)])
	for j in range(1, n):
		var v: Vector3 = w.by[j]
		spots.append(spots[j - 1] + _round(Vector2(v.x, v.y), turned[j - 1]))
	var bends := [[0.0, Vector3.ZERO]]
	for k in is_at:
		var there := spots[mini(int(round(float(k[0]) * FPS)), n - 1)]
		bends.append([float(k[0]), Vector3(float(k[1]) - there.x, 0.0, float(k[2]) - there.y)])
	for j in n:
		var more := flow(bends, j / FPS)
		spots[j] += Vector2(more.x, more.z)
	# ---- his boots as his clips have them, and when they stand
	var plain := PackedVector2Array([Vector2.ZERO])          # his way as his clips have it, not bent
	var plain_yaw := PackedFloat32Array([0.0])
	for j in range(1, n):
		var v: Vector3 = w.by[j]
		plain.append(plain[j - 1] + _round(Vector2(v.x, v.y), plain_yaw[j - 1]))
		plain_yaw.append(plain_yaw[j - 1] + v.z)
	var feet := {}
	for s in ["L_", "R_"]:
		var f := {"side": s, "toe": [], "ankle": [], "own": [], "turn": [], "yaw": PackedFloat32Array(), "knee": [], "heel": [], "tip": [], "back": [], "toes": PackedFloat32Array(), "pace": PackedFloat32Array()}
		for j in n:
			var st: Array = b._stand(w.poses[j])
			var own_toe := spot_of(w.poses[j], s + "Toe0")
			var own_ankle := spot_of(w.poses[j], s + "Foot")
			# (shorter steps: his boots don't get as far before and behind him)
			var less := ((own_ankle.z + own_toe.z) * 0.5 - spot_of(w.poses[j], "Pelvis").z) * (float(w.far[j]) - 1.0)
			own_toe.z += less
			own_ankle.z += less
			# (the ends of his boot, down at the sole)
			var foot: Quaternion = (st[1][bone(s + "Foot")] as Quaternion) * (b._rest_w[bone(s + "Foot")] as Quaternion).inverse()
			var front: Quaternion = (st[1][bone(s + "Toe0")] as Quaternion) * (b._rest_w[bone(s + "Toe0")] as Quaternion).inverse()
			var tip := own_toe + _own(front * way(Vector3(0.0, -TOE, 0.085)))
			var back := own_ankle + _own(foot * way(Vector3(0.0, -ANKLE, -0.065)))
			for it in [["toe", own_toe], ["ankle", own_ankle], ["tip", tip], ["back", back]]:
				var v: Vector3 = it[1]
				var xz := spots[j] + _round(Vector2(v.x, v.z), turned[j])
				f[it[0]].append(Vector3(xz.x, v.y, xz.y))
			var g := plain[j] + _round(Vector2(own_toe.x, own_toe.z), plain_yaw[j])
			f.own.append(Vector3(g.x, own_toe.y, g.y))
			var sole: Vector3 = _own(foot * way(Vector3(0.0, -0.1, -0.04)))
			g = plain[j] + _round(Vector2(own_ankle.x + sole.x, own_ankle.z + sole.z), plain_yaw[j])
			f.heel.append(Vector3(g.x, own_ankle.y + sole.y, g.y))
			f.turn.append(st[1][bone(s + "Foot")])
			# (the way his boot points, by what is across it: his toes may be hanging
			# straight down)
			var points: Vector3 = (foot * left).cross(up)
			f.yaw.append(turned[j] + atan2(points.dot(left), points.dot(fore)))
			# (what his knee bends round. While his leg is straight there is nothing to
			# read it off: his hips' own left then)
			var thigh := ((st[0][bone(s + "Calf")] as Vector3) - (st[0][bone(s + "Thigh")] as Vector3)).normalized()
			var shin := ((st[0][bone(s + "Foot")] as Vector3) - (st[0][bone(s + "Calf")] as Vector3)).normalized()
			f.knee.append(thigh.cross(shin) + left * 0.2)
		for j in n:
			var a := maxi(j - 1, 0)
			var c := mini(j + 1, n - 1)
			# (his heel comes down before his toes and is up before them: it stands
			# while one of them does)
			f.toes.append((f.own[c] as Vector3).distance_to(f.own[a]) * FPS / (c - a))
			var pace := minf(f.toes[j], (f.heel[c] as Vector3).distance_to(f.heel[a]) * FPS / (c - a))
			var told := int((w.down[j] as Array)[0 if s == "L_" else 1])
			f.pace.append(pace if told < 0 else minf(pace, TREADS * 0.9) if told == 1 else maxf(pace, TREADS * 1.1))
		if stands.has("else"):
			for j in range(int(round(float(stands.else[0]) * FPS)), mini(int(round(float(stands.else[1]) * FPS)), n - 1) + 1):
				f.pace[j] = maxf(f.pace[j], TREADS * 1.1)
		for it in stands.get(s, []):
			for j in range(int(round(float(it[0]) * FPS)), mini(int(round(float(it[1]) * FPS)), n - 1) + 1):
				f.pace[j] = minf(f.pace[j], TREADS * 0.9)
		f["stands"] = _stands_when(f.pace)
		feet[s] = f
	# ---- where they stand, and what that puts right
	var first := n + 1000                   # (the frame his first boot is up on her floor)
	for s in ["L_", "R_"]:
		var f: Dictionary = feet[s]
		var marks := []
		for it: Vector2i in f.stands:
			var sum := Vector2.ZERO
			var way_ := Vector2.ZERO
			var all := 0.0
			var low := 1.0e9
			for j in range(it.x, it.y + 1):
				var t: Vector3 = f.toe[j]
				var wt := 1.0 / pow(0.05 + f.toes[j], 2.0)
				sum += Vector2(t.x, t.z) * wt
				way_ += Vector2(sin(f.yaw[j]), cos(f.yaw[j])) * wt
				all += wt
				low = minf(low, t.y)
			var stood := sum / all
			var told := false
			for k in stands.get(s, []):
				if k.size() > 2 and absi(int(round(float(k[0]) * FPS)) - it.x) <= 2:
					stood = Vector2(k[2], k[3])
					told = true
			var out := _short_of(stood.x, stood.y)
			var well := INSIDE if way_.y < 0.0 else 0.18      # (his heels to the edge, or his toes)
			var high := BAY_UP if out < (SHORT_OF - INSIDE) * 0.5 else 0.0
			var moved := minf(-well - out, 0.0) if high > 0.0 else maxf(SHORT_OF - out, 0.0)
			stood.y += moved
			if high > 0.0:
				if marks.is_empty() or float(marks[-1].floor) == 0.0:
					_lands_flat(f, it.x, low, turned)
				first = mini(first, it.x)
			marks.append({"a": it.x, "c": it.y, "at": stood, "yaw": atan2(way_.x, way_.y), "up": high + TOE - low, "floor": high, "told": told})
		f["marks"] = marks
	for s in ["L_", "R_"]:
		var f: Dictionary = feet[s]
		var marks: Array = f.marks
		_lets_go(f, marks, func(j: int) -> Vector3:
			var hip := spot_of(w.poses[j], s + "Thigh")
			var xz := spots[j] + _round(Vector2(hip.x, hip.z), turned[j])
			return Vector3(xz.x, hip.y + BAY_UP * smoothstep(first / FPS - rises.x, first / FPS + rises.y, j / FPS), xz.y))
		for k in range(1, marks.size()):
			if float(marks[k].floor) > float(marks[k - 1].floor):
				_lifts_over(f, marks, k)
		var puts := []
		for j in n:
			puts.append(_put_right(f, marks, j))
		f["puts"] = puts
	# ---- his legs
	var out := []
	var root := []
	var short := PackedFloat32Array()
	var wants := []
	for j in n:
		var p: Dictionary = (w.poses[j] as Dictionary).duplicate()
		if body.is_valid():
			body.call(j / FPS, p)
		var high := BAY_UP * smoothstep(first / FPS - rises.x, first / FPS + rises.y, j / FPS)
		var row := {}
		var give := 0.0
		for s in ["L_", "R_"]:
			var f: Dictionary = feet[s]
			var put: Array = f.puts[j]
			var toe: Vector3 = (f.toe[j] as Vector3) + (put[0] as Vector3)
			var out_by := rad_to_deg(wrapf(f.yaw[j] + float(put[1]) - turned[j], -PI, PI)) * (1.0 if s == "L_" else -1.0)
			var too_far := out_by - clampf(out_by, -TOES_IN, TOES_OUT)
			var lay := Quaternion(up, float(put[1]) - deg_to_rad(too_far) * (1.0 if s == "L_" else -1.0))
			var off: Vector3 = lay * ((f.ankle[j] as Vector3) - (f.toe[j] as Vector3))
			toe.y = maxf(toe.y, _floor_at(toe.x, toe.z) + TOE)
			var ankle := toe + off
			ankle.y = maxf(ankle.y, _floor_at(ankle.x, ankle.z) + ANKLE - 0.006)
			# (his heel is not in the floor: then the boot lies flat)
			var turned_to: Quaternion = f.turn[j]
			var back := ankle + lay * ((f.back[j] as Vector3) - (f.ankle[j] as Vector3))
			var sinks := smoothstep(0.0, 0.012, _floor_at(back.x, back.z) - back.y)
			if sinks > 0.0:
				var ahead: float = f.yaw[j] + float(put[1])
				ankle = ankle.lerp(toe + Vector3(-sin(ahead) * HEEL_TO_TOE.x, HEEL_TO_TOE.y, -cos(ahead) * HEEL_TO_TOE.x), sinks)
				turned_to = turned_to.slerp(Quaternion(up, f.yaw[j] - turned[j]) * (b._rest_w[bone(s + "Foot")] as Quaternion), sinks)
			# (from the hangar's way round to his own)
			var d := Vector2(ankle.x, ankle.z) - spots[j]
			var mine := Vector3(d.x * cos(turned[j]) - d.y * sin(turned[j]), ankle.y - high, d.x * sin(turned[j]) + d.y * cos(turned[j]))
			var hip := place(p, s + "Thigh")
			var long: float = (b._at(VB + s + "Thigh").distance_to(b._at(VB + s + "Calf")) + b._at(VB + s + "Calf").distance_to(b._at(VB + s + "Foot"))) * 0.992
			var to := spot(mine)
			# (in the air it comes along before his leg is straight)
			var reach := hip.distance_to(to) / long
			if reach > 0.92:
				to = hip + (to - hip) * lerpf(1.0, (0.92 + 0.07 * (1.0 - exp((0.92 - reach) / 0.07))) / reach, _in_air(f.marks, j))
			row[s] = [to, lay * turned_to, lay * (f.knee[j] as Vector3)]
			var level := Vector2(to.x - hip.x, to.z - hip.z).length()
			give = maxf(give, hip.y - to.y - sqrt(maxf(long * long - level * level, 0.0)))
		short.append(give)
		wants.append(row)
		out.append(p)
		root.append([spots[j].x, spots[j].y, turned[j], high])
	if not calm.is_empty():
		# (he slows down: his hips go up and down less with each step)
		var highs := PackedFloat32Array()
		for p in out:
			highs.append(p[-1].y)
		for j in n:
			var sum := 0.0
			for d in range(-7, 8):
				sum += highs[clampi(j + d, 0, n - 1)] / 15.0
			out[j][-1].y = lerpf(highs[j], sum, on(calm, j / FPS))
	var bent := {"L_": [], "R_": []}                         # how far his toes are bent up off his own pose
	for j in n:
		# (his hips give before the leg needs it, and come up after)
		var sum := 0.0
		for d in range(-3, 4):
			var top := 0.0
			for e in range(-3, 4):
				top = maxf(top, short[clampi(j + d + e, 0, n - 1)])
			sum += top / 7.0
		out[j][-1].y -= sum
		for s in ["L_", "R_"]:
			var it: Array = wants[j][s]
			_step(out[j], s, it[0], it[1], ((it[0] as Vector3) - place(out[j], s + "Thigh")).cross(it[2]))
			# (in the air his boot does not bend up at the ankle further than one can)
			var shin := (place(out[j], s + "Calf") - place(out[j], s + "Foot")).normalized()
			var points := (it[1] as Quaternion) * (b._rest_w[bone(s + "Foot")] as Quaternion).inverse() * fore
			var over_bent := maxf(ANKLE_BENDS - shin.angle_to(points), 0.0) * _in_air(feet[s].marks, j)
			if over_bent > 0.02:
				_step(out[j], s, it[0], Quaternion(shin.cross(points).normalized(), over_bent) * (it[1] as Quaternion), ((it[0] as Vector3) - place(out[j], s + "Thigh")).cross(it[2]))
			# (the front of his boot bends up at the toes and does not go into the floor)
			var i := bone(s + "Toe0")
			var turn_: Quaternion = b._stand(out[j])[1][i]
			var lies_: Quaternion = turn_ * (b._rest_w[i] as Quaternion).inverse()
			var tip := spot_of(out[j], s + "Toe0") + _own(lies_ * way(Vector3(0.0, -TOE, 0.085)))
			var xz := spots[j] + _round(Vector2(tip.x, tip.z), turned[j])
			var sinks := smoothstep(0.0, 0.012, _floor_at(xz.x, xz.y) - tip.y - float(root[j][3]))
			bent[s].append(Quaternion.IDENTITY)
			if sinks > 0.0:
				var ahead: Vector3 = (lies_ * left).cross(up).normalized()
				var flat := Quaternion(up, atan2(ahead.dot(left), ahead.dot(fore))) * (b._rest_w[i] as Quaternion)
				var over: Quaternion = b._stand(out[j])[1][b._parent[i]]
				var own_: Quaternion = out[j][i]
				out[j][i] = (over.inverse() * turn_.slerp(flat, sinks)).normalized()
				bent[s][j] = (own_.inverse() * (out[j][i] as Quaternion)).normalized()
	# (they come back slowly once his boot is off the floor)
	for s in bent:
		var i := bone(s + "Toe0")
		for j in n:
			var most: Quaternion = bent[s][j]
			var own_: Quaternion = (out[j][i] as Quaternion) * most.inverse()
			for d in range(-3, 7):
				var k := clampi(j - d, 0, n - 1)
				var left_ := Quaternion.IDENTITY.slerp(bent[s][k], 1.0 - smoothstep(0.0, 1.0, absf(d) / (7.0 if d > 0 else 4.0)))
				if left_.get_angle() > most.get_angle():
					most = left_
			out[j][i] = (own_ * most).normalized()
	var rows := PackedFloat32Array()
	for r in root:
		var d := Vector2(float(r[0]) - float(root[0][0]), float(r[1]) - float(root[0][1]))
		var y := deg_to_rad(from.z)
		rows.append_array([d.x * cos(y) - d.y * sin(y), d.x * sin(y) + d.y * cos(y), float(r[2]) - y, float(r[3])])
	notes["root"] = rows
	return out


## From when to when a boot stands (frames).
static func _stands_when(pace: PackedFloat32Array) -> Array:
	var runs := []
	var a := -1
	for j in pace.size() + 1:
		var down := j < pace.size() and pace[j] < TREADS
		if down and a < 0:
			a = j
		elif not down and a >= 0:
			if not runs.is_empty() and a - (runs[-1] as Vector2i).y <= 2:
				runs[-1] = Vector2i((runs[-1] as Vector2i).x, j - 1)
			else:
				runs.append(Vector2i(a, j - 1))
			a = -1
	return runs.filter(func(r: Vector2i) -> bool: return r.y - r.x >= 4 or r.y == pace.size() - 1)


## Whether a boot is in the air (1) or stands, or is about to (0).
static func _in_air(marks: Array, j: int) -> float:
	var off := 1000
	for k: Dictionary in marks:
		off = mini(off, maxi(int(k.a) - j, j - int(k.c)))
	return smoothstep(0.0, 3.0, off)


## A boot leaves its mark no later than his leg is nearly straight behind him,
## and early enough to get to the next one without a jerk. hip: (frame) where
## that leg begins.
func _lets_go(f: Dictionary, marks: Array, hip: Callable) -> void:
	var long: float = (b._at(VB + f.side + "Thigh").distance_to(b._at(VB + f.side + "Calf")) + b._at(VB + f.side + "Calf").distance_to(b._at(VB + f.side + "Foot"))) / m
	for k in marks.size() - 1:
		var it: Dictionary = marks[k]
		var next: Dictionary = marks[k + 1]
		if it.told and next.told:
			continue
		for _i in 6:
			var put := _put_right(f, marks, it.c)
			var toe: Vector3 = (f.toe[it.c] as Vector3) + (put[0] as Vector3)
			var ankle := toe + ((f.ankle[it.c] as Vector3) - (f.toe[it.c] as Vector3)).rotated(Vector3.UP, put[1])
			if it.c - it.a <= 5 or ankle.distance_to(hip.call(it.c)) < long * 0.975:
				break
			it.c -= 1
		var far: float = (it.at as Vector2).distance_to(next.at)
		var least := int(round(minf(0.14 + 0.24 * far, 0.30) * FPS)) if far > 0.08 else 0
		while next.a - it.c < least and it.c - it.a > 5:
			it.c -= 1
		while next.a - it.c < least and next.c - next.a > 5 and float(next.floor) == float(it.floor):
			next.a += 1


## A boot that comes down on her floor comes down on all of its sole, not on
## the heel as on the deck. `a`: the frame it is down, `low`: how high its toes
## are then in the clip.
func _lands_flat(f: Dictionary, a: int, low: float, turned: PackedFloat32Array) -> void:
	for j in range(maxi(a - 6, 0), mini(a + 6, f.toe.size())):
		var w := smoothstep(a - 7.0, a - 1.0, j) * (1.0 - smoothstep(a + 1.0, a + 6.0, j))
		var along := Vector3(sin(f.yaw[j]), 0.0, cos(f.yaw[j]))
		var toe: Vector3 = f.toe[j]
		var flat := Vector3(toe.x, lerpf(toe.y, low, w * smoothstep(a - 3.0, a, j)), toe.z)
		for it in [["ankle", along * -HEEL_TO_TOE.x + Vector3.UP * HEEL_TO_TOE.y], ["tip", along * 0.085 - Vector3.UP * TOE], ["back", along * (-HEEL_TO_TOE.x - 0.065) - Vector3.UP * TOE]]:
			f[it[0]][j] = flat + ((f[it[0]][j] as Vector3) - toe).lerp(it[1], w)
		f.toe[j] = flat
		f.turn[j] = (f.turn[j] as Quaternion).slerp(Quaternion(up, f.yaw[j] - turned[j]) * (b._rest_w[bone("L_Foot" if f.side == "L_" else "R_Foot")] as Quaternion), w)


## A boot on its way up on her floor, before it comes down on its mark `k`: how
## much higher than it goes by itself it has to go, and when it is highest.
func _lifts_over(f: Dictionary, marks: Array, k: int) -> void:
	var a := int(marks[k - 1].c)
	var c := int(marks[k].a)
	marks[k]["lift"] = 0.0
	marks[k]["top"] = 0.5
	var ways := []
	var top := 0.0
	for j in range(a, c + 1):
		ways.append(_put_right(f, marks, j))
		var u := float(j - a) / (c - a)
		var toe: Vector3 = (f.toe[j] as Vector3) + (ways[-1][0] as Vector3)
		if top == 0.0 and _short_of(toe.x, toe.z) < 0.10:
			top = clampf(u, 0.35, 0.72)
	marks[k]["top"] = top
	var most := 0.0
	for j in range(a + 1, c):
		var way_: Array = ways[j - a]
		var hump := _hump(float(j - a) / (c - a), top)
		for end in ["tip", "back", "toe", "ankle"]:
			var at_: Vector3 = (f.toe[j] as Vector3) + (way_[0] as Vector3) + ((f[end][j] as Vector3) - (f.toe[j] as Vector3)).rotated(Vector3.UP, way_[1])
			var need := _swings_over(at_.x, at_.z) + (0.0 if end in ["tip", "back"] else TOE if end == "toe" else ANKLE)
			if hump > 0.12:
				most = maxf(most, (need - at_.y) / hump)
	marks[k]["lift"] = most


## Up and down again once, highest (1) at `top` of the way, and still at both ends.
static func _hump(u: float, top: float) -> float:
	const Q := 1.6
	var p := maxf(Q * top / (1.0 - top), 1.3)
	var most := p / (p + Q)
	return pow(u, p) * pow(1.0 - u, Q) / (pow(most, p) * pow(1.0 - most, Q)) if u > 0.0 and u < 1.0 else 0.0


## What is put right on a boot in a frame: [its way (metres), its turn].
func _put_right(f: Dictionary, marks: Array, j: int) -> Array:
	# (held longer than its clip has it stand)
	var late := func(k: Dictionary) -> bool: return k.told and f.toes[int(k.c)] > TREADS * 1.8
	var at_mark := func(k: Dictionary, i: int) -> Array:
		var t: Vector3 = f.toe[i]
		var turned := angle_difference(f.yaw[i], float(k.yaw))
		# (his toes are where it is held, or his heel while his toes are not down yet)
		var from_heel := (t - (f.ankle[i] as Vector3)).rotated(Vector3.UP, turned)
		var flat := Vector2(from_heel.x, from_heel.z) - Vector2(sin(float(k.yaw)), cos(float(k.yaw))) * HEEL_TO_TOE.x
		var is_at: Vector2 = (k.at as Vector2) + flat * smoothstep(0.0, 0.04, HEEL_TO_TOE.y - ((f.ankle[i] as Vector3).y - t.y))
		# (its heel or the ball of it is on the ground until it goes)
		var lowest := minf((f.back[i] as Vector3).y, t.y - TOE)
		var goes := 0.0 if late.call(k) else smoothstep(int(k.c) - 3.0, float(k.c), i)
		return [Vector3(is_at.x - t.x, lerpf(minf(float(k.up), float(k.floor) - lowest), float(k.up), goes), is_at.y - t.z), turned]
	var before := {}
	var after := {}
	for k: Dictionary in marks:
		if j >= int(k.a) and j <= int(k.c):
			return at_mark.call(k, j)
		if j > int(k.c):
			before = k
		elif after.is_empty():
			after = k
	if before.is_empty() and after.is_empty():
		return [Vector3.ZERO, 0.0]
	if before.is_empty():
		return at_mark.call(after, int(after.a))
	if after.is_empty():
		return at_mark.call(before, int(before.c))
	var a: Array = at_mark.call(before, int(before.c))
	var c: Array = at_mark.call(after, int(after.a))
	var u := float(j - int(before.c)) / float(int(after.a) - int(before.c))
	var e := u * u * u * (u * (6.0 * u - 15.0) + 10.0)
	if late.call(before) and not after.told:
		# (it leaves its mark slowly)
		var held := 1.0 - smoothstep(0.0, 6.0, j - int(before.c))
		if held > 0.0:
			var still: Array = at_mark.call(before, j)
			a = [(a[0] as Vector3).lerp(still[0], held), lerpf(float(a[1]), float(still[1]), held)]
	var way_: Vector3 = (a[0] as Vector3).lerp(c[0], e)
	if late.call(before) and after.told:
		# (straight from the one to the other)
		var leaves: Vector3 = (f.toe[int(before.c)] as Vector3) + (a[0] as Vector3)
		var lands: Vector3 = (f.toe[int(after.a)] as Vector3) + (c[0] as Vector3)
		var toe := leaves.lerp(lands, smoothstep(0.0, 1.0, u)) - (f.toe[j] as Vector3)
		way_ = Vector3(toe.x, way_.y, toe.z)
	if float(after.floor) > float(before.floor):
		# (up on her floor)
		way_.y = lerpf((a[0] as Vector3).y, (c[0] as Vector3).y, smoothstep(0.0, 0.8, u)) + float(after.get("lift", 0.0)) * _hump(u, float(after.get("top", 0.5)))
		return [way_, lerpf(float(a[1]), float(c[1]), e)]
	# (clear of the deck all the way: a first short step out of a stand is hardly
	# lifted by itself)
	var far := (before.at as Vector2).distance_to(after.at)
	var least := float(before.floor) + ANKLE + 0.05 * pow(sin(PI * u), 0.7) * smoothstep(0.04, 0.2, far)
	var short := least - ((f.ankle[j] as Vector3).y + way_.y)
	way_.y += 0.015 * log(1.0 + exp(clampf(short / 0.015, -30.0, 30.0))) * smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u)
	return [way_, lerpf(float(a[1]), float(c[1]), e)]


## His rifle in both hands on his way: `hold` (seconds) is where it lies, for
## his chest. in_: a line, 1 = his elbows are down at his sides.
func _carries(out: Array, hold: Callable, r_elbow: Vector3, l_elbow: Vector3, late := 3, in_ := [[0.0, 0.0]]) -> void:
	var xs := []
	for j in out.size():
		xs.append(carried(out[j], _lies_easy(hold.call(j / FPS), j / FPS, 3.3, 6.0, 0.8)))
	xs = _late(xs, late, 0.22, false)
	for j in out.size():
		var u := on(in_, j / FPS)
		_both(out[j], xs[j], r_elbow.lerp(Vector3(-0.45, -1.0, -0.2), u), l_elbow.lerp(Vector3(0.4, -1.0, 0.0), u))
	for s in ["L_", "R_"]:
		_rolls_on(out, s)
	notes["gun"] = xs
	notes["free"] = 1.0e6


## His rifle up along his chest, out of everybody's way, and the same with its
## muzzle down before him.
const UPRIGHT_ACROSS := [Vector3(-0.12, 1.05, 0.255), Vector3(0.42, 0.89, 0.16), Vector3(0.40, -0.10, -0.90)]
const MUZZLE_DOWN := [Vector3(-0.07, 1.15, 0.255), Vector3(0.30, -0.90, 0.31), Vector3(0.62, 0.42, 0.66)]


## One way to hold it and another, `u` of the way there.
static func _hold(a: Array, c: Array, u: float) -> Array:
	return [0, 1, 2].map(func(k: int) -> Vector3: return (a[k] as Vector3).lerp(c[k], u))


## The leader of the second detachment, his orders got: he looks at his chief,
## then up at the gunship, turns to her with his head first, walks over, steps
## up into her bay and turns about in it. 9.7 s.
func boards() -> Array:
	const GO := 3.85
	var stand := _man({"long": GO + 0.3, "once": true, "rec": ["cmu/41_11w", 5.0], "much": [1.0, 0.5, 1.2], "breaths": 1, "breath_at": 0.4, "seed": 4.4,
		"boots": [[0.15, 0.06, 20.0], [-0.14, -0.05, -16.0]], "lean": [1.0, 0.0, 0.0],
		"weight": [[0.0, -0.45], [1.0, -0.5], [2.2, 0.35], [3.3, 0.3], [4.05, 0.75], [4.3, 0.75]],
		"chest": [[0.0, 0.0], [1.3, 0.0], [2.2, -7.0], [3.5, -6.0], [4.1, -10.0], [4.3, -10.0]],
		"face": [[0.0, -4.0], [1.15, -5.0], [1.65, -36.0], [3.4, -33.0], [3.62, -34.0], [4.1, -46.0], [4.3, -46.0]],
		"chin": [[0.0, 2.0], [1.1, 3.0], [1.6, 0.0], [2.3, 1.0], [2.55, 5.0], [2.85, 0.0], [3.6, 0.0], [4.1, -5.0], [4.3, -5.0]],
		"tilt": [[0.0, 0.0], [1.6, 3.0], [3.4, 2.0], [4.2, 0.0]]})
	const GOES_UP := 6.20                   # (his left boot is up on her floor)
	var out_at := (stand.size() - 9) / FPS
	var walk := _walks_to("stride/stern", "L_", GOES_UP - 0.08 - out_at, 3.4, [[0.0, 0.62], [0.7, 0.86], [2.3, 0.86], [3.0, 0.7]], [[0.0, 0.3], [0.7, 0.92], [2.3, 0.92], [3.0, 0.7]])
	var w := _on_to(_stays(stand), walk, 9)
	w = _breaks_into(w, 6.50, "board/about_right", 0.0, 0.3, 2.6, 1.6, 8, 4)
	var rest := _man({"long": 2.0, "once": true, "rec": ["cmu/41_10w", 6.0], "breaths": 1, "seed": 8.0,
		"boots": [[0.15, 0.03, 16.0], [-0.14, -0.03, -14.0]], "weight": [[0.0, 0.0], [1.2, 0.4]], "chest": [[0.0, 0.0]], "face": [[0.0, 0.0]], "chin": [[0.0, 0.0]], "tilt": [[0.0, 0.0]]})
	w = _on_to(w, _stays(rest), 14)
	var out := _goes(w, Vector3(1.45, 0.24, -145.0),
		[[3.6, -145.0], [4.7, -188.0], [5.7, -190.0], [6.4, -190.0], [8.0, -356.0]],
		[[3.8, 1.45, 0.24], [4.9, 1.55, -0.68], [5.44, 1.77, -1.38], [GOES_UP, 1.97, -2.38], [6.8, 2.15, -3.14], [7.42, 2.20, -3.51], [8.0, 2.20, -3.68]],
		func(t: float, p: Dictionary) -> void:
			var goes := on([[3.7, 0.0], [4.2, 1.0], [6.5, 1.0], [7.3, 0.0]], t)
			steady(p, 0.55 * goes)
			var upright := on([[3.7, 0.0], [4.2, 1.0], [6.0, 1.0], [6.6, 0.0]], t)
			bend(p, -10.0 * upright)
			look(p, 7.0 * upright)
			# (over the knee that takes him up, and straight again on top of it)
			var over := on([[5.7, 0.0], [6.15, 1.0], [6.65, 0.0]], t)
			turn(p, "Pelvis", 5.0 * over)
			bend(p, 15.0 * over, 0.0, -2.0 * over)
			look(p, on([[3.9, 0.0], [4.4, -5.0], [5.2, -2.0], [5.7, 8.0], [6.1, -6.0], [6.6, -3.0], [7.4, 0.0]], t), on([[6.3, 0.0], [6.9, -26.0], [7.7, 0.0]], t)),
		{"else": [3.9, 7.25], "R_": [[0.0, 3.98, 1.550, 0.052], [4.36, 4.88, 1.63, -0.38], [5.47, 5.93, 1.97, -1.78], [6.54, 7.0, 2.28, -3.14], [7.32, 7.54, 2.23, -3.33]],
			"L_": [[0.0, 4.38, 1.171, 0.188], [4.88, 5.43, 1.60, -1.17], [5.95, 6.56, 1.92, -2.80], [6.96, 7.42, 2.31, -3.57]]},
		RISES, [[3.8, 0.0], [4.3, 0.7], [6.0, 0.7], [6.6, 0.0]])
	_carries(out, func(t: float) -> Array: return _hold(_hold(LOW, RAISED, on([[5.2, 0.0], [5.72, 1.0]], t)), UPRIGHT_ACROSS, on([[6.1, 0.0], [6.75, 1.0]], t)),
		Vector3(-0.9, -0.65, -0.2), Vector3(0.8, -0.8, 0.0), 3, [[3.8, 0.0], [4.6, 1.0]])
	return out


## --- The men behind him ---------------------------------------------------------

## His hips: where they are and how they are turned from the way they are at rest.
func _hips(p: Dictionary) -> Transform3D:
	var i := bone("Pelvis")
	var q: Quaternion = (b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()
	return Transform3D(Basis(_quat_own(q)), spot_of(p, "Pelvis"))


## His right hand on his belt in front of his hip, his wrist bent: it goes where
## his hips go. His elbow is out to his side and a little behind him, or (u to 1)
## straight out.
const HIP := [Vector3(-0.145, 0.125, 0.115), Vector3(0.80, -0.42, 0.20), Vector3(0.45, 0.10, -0.90)]

func _on_hip(p: Dictionary, u: float) -> void:
	var x := _hips(p)
	hand(p, "R_", x * (HIP[0] as Vector3), x.basis * (HIP[1] as Vector3), x.basis * (HIP[2] as Vector3), x.basis * Vector3(-0.75, -0.40, -0.50).lerp(Vector3(-0.95, -0.20, -0.18), u), [0.2, 0.3, 0.36, 0.42, 0.48])


## The big back at the left as they go: his right hand on his hip and his
## rifle in his left, first across before his belt, then let down beside him,
## its muzzle out to his left. He watches the others past him and at the last
## goes after them. 8.8 s.
const C_GUN := [
	[0.0, Vector3(0.10, 1.03, 0.29), Vector3(0.30, -0.30, 0.90), Vector3(0.05, 0.95, 0.30)],
	[3.8, Vector3(0.11, 1.03, 0.29), Vector3(0.32, -0.32, 0.89), Vector3(0.05, 0.95, 0.30)],
	[4.3, Vector3(0.19, 1.01, 0.27), Vector3(0.45, -0.34, 0.83), Vector3(0.10, 0.94, 0.30)],
	[4.8, Vector3(0.225, 0.95, 0.20), Vector3(0.52, -0.34, 0.78), Vector3(0.15, 0.93, 0.30)],
	[5.4, Vector3(0.225, 0.905, 0.155), Vector3(0.52, -0.27, 0.81), Vector3(0.12, 0.96, 0.25)],
	[8.7, Vector3(0.225, 0.90, 0.15), Vector3(0.54, -0.26, 0.80), Vector3(0.12, 0.96, 0.25)]]

func c1_out() -> Array:
	const GO := 7.0
	var stand := _man({"long": GO + 0.4, "once": true, "rec": ["cmu/41_11w", 1.0], "much": [1.2, 0.5, 1.4], "breaths": 2, "breath_at": 0.6, "deep": 1.3, "seed": 7.9,
		"boots": [[0.16, 0.05, 22.0], [-0.14, -0.05, -14.0]], "lean": [0.5, 0.0, 0.0],
		"weight": [[0.0, 0.1], [0.9, 0.1], [2.1, -0.85], [3.2, -0.8], [4.6, 0.75], [6.0, 0.6], [6.5, 0.45], [6.95, 0.8], [7.4, 0.9]], "far": 0.06,
		"chest": [[0.0, 0.0], [2.2, 3.0], [3.8, 2.0], [5.0, -4.0], [6.4, -5.0], [7.4, 0.0]],
		"face": [[0.0, -8.0], [1.1, -8.0], [1.7, -22.0], [3.6, -20.0], [4.2, -24.0], [5.4, -20.0], [5.9, 2.0], [6.5, -10.0], [7.0, -6.0]],
		"chin": [[0.0, 2.0], [1.6, 1.0], [2.6, 4.0], [3.1, 1.0], [5.0, 0.0], [5.9, 3.0], [7.0, 1.0]],
		"tilt": [[0.0, 0.0], [1.8, 2.0], [3.6, 1.0], [5.2, -2.0], [7.2, 0.0]]})
	var w := _on_to(_stays(stand), _walks("stride/easy", 0.28, 1.6, [[0.0, 0.9], [0.6, 1.0]], [[0.0, 0.4], [0.7, 0.85]]), 10)
	var out := _goes(w, Vector3(0.34, 1.86, 186.0), [[GO, 186.0], [7.9, 189.0]], [[GO, 0.34, 1.86], [8.2, 0.20, 1.10]],
		func(t: float, p: Dictionary) -> void:
			steady(p, 0.4 * smoothstep(6.9, 7.3, t)),
		{"L_": [[6.9, 7.6]]})
	var xs := []
	for j in out.size():
		xs.append(carried(out[j], _lies_easy(_lines(C_GUN, j / FPS), j / FPS, 2.2, 8.0, 1.0)))
	xs = _late(xs, 4, 0.24, false)
	for j in out.size():
		var p: Dictionary = out[j]
		var x: Transform3D = xs[j]
		var u := on([[3.8, 0.0], [5.2, 1.0]], j / FPS)
		_shoulders(p, -2.5 * u, 2.0)
		hand(p, "L_", x.origin, x.basis * GRIP_FINGERS, x.basis.x, Vector3(0.22, -0.80, -0.55).lerp(Vector3(0.30, 0.0, -0.95), u), ON_GRIP)
		_on_hip(p, on([[4.9, 0.0], [6.3, 1.0]], j / FPS))
	for s in ["L_", "R_"]:
		_rolls_on(out, s)
	notes["gun"] = xs
	notes["free"] = 1.0e6
	notes["fist"] = "l"
	notes["alone"] = [[0.0, 1.0]]
	return out


## The man at the right edge, of whom there is only his rifle to see at first:
## it comes up as he shifts, goes down again, and he walks in past us after
## the others. 8.6 s.
func r1_out() -> Array:
	const GO := 6.1
	var stand := _man({"long": GO + 0.4, "once": true, "rec": ["cmu/41_10w", 5.0], "much": [1.2, 0.5, 1.4], "breaths": 2, "breath_at": 0.75, "seed": 9.4,
		"boots": [[0.14, 0.05, 18.0], [-0.16, -0.05, -16.0]], "lean": [1.5, 0.0, 0.0],
		"weight": [[0.0, 0.7], [1.0, 0.6], [2.6, 0.75], [4.0, 0.7], [4.9, -0.75], [6.0, -0.8], [6.5, -0.8]], "far": 0.07,
		"chest": [[0.0, 0.0], [3.2, 0.0], [4.6, 5.0], [5.6, 3.0], [6.4, 0.0]],
		"face": [[0.0, 8.0], [1.5, 6.0], [2.2, 18.0], [4.0, 14.0], [5.6, 6.0], [6.4, 0.0]],
		"chin": [[0.0, 2.0], [2.0, 4.0], [4.0, 2.0], [6.2, 0.0]], "tilt": [[0.0, 0.0]]})
	var w := _on_to(_stays(stand), _walks("stride/plain", 0.30, 2.35, [[0.0, 0.7], [0.5, 0.95]], [[0.0, 0.35], [0.6, 0.95]]), 10)
	var out := _goes(w, Vector3(1.86, 1.62, -172.0), [[GO, -172.0], [6.8, -176.0], [7.6, -168.0], [8.3, -163.0]], [[GO, 1.86, 1.62], [6.63, 1.86, 1.38], [7.13, 1.86, 0.88], [7.63, 1.78, 0.37], [8.13, 1.62, -0.14]],
		func(t: float, p: Dictionary) -> void:
			steady(p, 0.5 * smoothstep(6.0, 6.5, t)))
	const DOWN := [Vector3(-0.03, 1.04, 0.31), Vector3(0.84, -0.30, 0.45), Vector3(0.27, 0.94, 0.14)]
	const LEVEL := [Vector3(-0.17, 1.14, 0.25), Vector3(0.78, 0.05, 0.62), Vector3(-0.03, 0.99, -0.05)]
	_carries(out, func(t: float) -> Array:
		var u := on([[0.0, 0.0], [3.4, 0.0], [5.2, 1.0], [5.75, 1.0], [6.5, 0.0]], t)
		var v := on([[6.0, 0.0], [6.9, 1.0]], t)
		var x := [0, 1, 2].map(func(k: int) -> Vector3: return (DOWN[k] as Vector3).lerp(LEVEL[k], u))
		return [0, 1, 2].map(func(k: int) -> Vector3: return (x[k] as Vector3).lerp(HELD[k], v)),
		Vector3(-0.85, -0.7, -0.25), Vector3(0.8, -0.75, 0.0))
	return out


## A man who comes running in past us from behind, goes up on her floor in his
## stride and finds his place in there. `who`: gait (the way he runs), sets (s:
## he sets off), lead (the boot that is first on her floor) and lands (s: when),
## long (s: until he turns, or the clip is over), rate [of `gait`, against `lands`],
## far (his steps), turn [clip, from, slack, to, rate] at the end of it, way and faces
## (`_goes`), rises, body (seconds before or after `lands`, his pose). Two that
## end the run without a turn: brakes [from (s), frames it takes, clip, boot, s
## when that is down, until (s), rate, far], steps out of another clip; rest
## [from (s), frames it takes, poses], where he stands.
func _runs_in(who: Dictionary) -> Array:
	var gait := String(who.gait)
	var sets := float(who.sets)
	var lands := float(who.lands)
	var on_way := func(line: Array) -> Array: return line.map(func(k: Array) -> Array: return [float(k[0]) + lands - sets, k[1]])
	var run := _walks_to(gait, who.lead, lands - sets, float(who.long) - sets + 0.5, on_way.call(who.rate), on_way.call(who.far))
	var before := []
	for j in int(round(sets * FPS)) + 2:
		before.append(run.poses[0])
	var w := _on_to(_stays(before), run, 2)
	if who.has("brakes"):
		var k: Array = who.brakes
		var over := int(k[1])
		w = _on_to(_until(w, int(round(float(k[0]) * FPS)) + over), _walks_to(k[2], k[3], float(k[4]) - float(k[0]), float(k[5]) - float(k[0]), k[6], k[7]), over)
	if who.has("rest"):
		var k: Array = who.rest
		w = _on_to(_until(w, int(round(float(k[0]) * FPS)) + int(k[1])), _stays(k[2]), int(k[1]))
	if who.has("turn"):
		var t: Array = who.turn
		w = _breaks_into(w, who.long, t[0], t[1], t[2], t[3], t[4], 8, 6)
	var start: Array = who.way[0]
	return _goes(w, Vector3(start[1], start[2], who.faces[0][1]), who.faces, who.way,
		func(t: float, p: Dictionary) -> void: who.body.call(t - lands, p), who.get("stands", {}), who.get("rises", RISES), on_way.call(who.calm).map(func(k: Array) -> Array: return [float(k[0]) + sets, k[1]]) if who.has("calm") else [])


## From behind us past the big back's left and up in front of the others: one
## long stride over her edge, his head level, then a low step that takes the way
## off him, his other boot up beside it, and there he stands.
func runner_a() -> Array:
	const LANDS := 6.40
	const STEPS := 6.72                     # (his left boot is down again)
	const LONG := 8.6
	var rest := _man({"long": LONG - 6.9, "once": true, "rec": ["cmu/41_10w", 9.0], "breaths": 1, "deep": 1.6, "seed": 6.6,
		"boots": [[0.15, 0.05, 16.0], [-0.15, -0.04, -16.0]], "lean": [2.0, 0.0, 0.0], "weight": [[0.0, 0.2], [0.5, 0.3], [1.3, -0.5]],
		"chest": [[0.0, 0.0], [0.5, 0.0], [1.3, -5.0]], "face": [[0.0, 0.0], [0.25, 0.0], [0.75, -30.0], [1.6, -26.0]], "chin": [[0.0, 0.0], [0.7, 4.0], [1.5, 2.0]], "tilt": [[0.0, 0.0]]})
	var out := _runs_in({"gait": "run/long_gun", "sets": 4.17, "lead": "R_", "lands": LANDS, "long": LANDS + 0.3,
		"rate": [[0.05, 0.86], [0.17, 1.1], [0.9, 1.1]], "far": [[0.05, 1.0], [0.55, 0.5]], "calm": [[-2.0, 0.45], [0.0, 0.45], [0.35, 1.0]],
		"brakes": [LANDS - 0.07, 13, "stride/stern", "L_", STEPS, 7.6, [[0.0, 1.2], [0.4, 1.2], [0.8, 1.0]], [[0.0, 1.0], [0.36, 0.8], [0.7, 0.4]]],
		"rest": [6.95, 10, rest],
		"stands": {"else": [LANDS - 0.1, LONG], "R_": [[LANDS, 6.66, 1.15, -2.73], [7.20, LONG, 1.88, -2.83]], "L_": [[STEPS, LONG, 1.63, -3.15]]},
		"way": [[4.17, -2.10, 3.80], [LANDS, 0.90, -2.40], [STEPS, 1.47, -2.75], [7.05, 1.73, -2.88], [7.4, 1.75, -2.88]],
		"faces": [[0.0, 152.0], [6.2, 152.0], [6.8, 132.0], [7.3, 140.0]], "rises": Vector2(0.24, 0.34),
		"body": func(t: float, p: Dictionary) -> void:
			var over := on([[-0.35, 0.0], [0.02, 1.0], [0.5, 0.0]], t)
			var runs := on([[0.1, 1.0], [0.45, 0.0]], t)
			turn(p, "Pelvis", 2.0 * over)
			bend(p, -10.0 * runs + 3.0 * over)
			look(p, 7.0 * runs - 5.0 * over)})
	_carries(out, func(t: float) -> Array: return _hold(_hold(ON_THE_MOVE, RAISED, on([[5.8, 0.0], [6.25, 1.0]], t)), MUZZLE_DOWN, on([[6.6, 0.0], [7.3, 1.0]], t)),
		Vector3(-0.9, -0.6, -0.2), Vector3(0.8, -0.8, 0.0))
	return out


## After him, a moment later: upright, his rifle in his right hand down beside
## him, his left arm swinging.
func runner_b() -> Array:
	const LANDS := 8.27
	var out := _runs_in({"gait": "run/jog", "sets": 4.75, "lead": "R_", "lands": LANDS, "long": 8.3,
		"rate": [[-1.0, 0.86], [-0.3, 0.78]], "far": [[0.0, 1.0]],
		"way": [[4.75, -1.25, 3.72], [6.38, -0.58, 0.55], [7.13, 0.80, -0.12], [7.63, 1.42, -0.98], [LANDS, 2.05, -2.42]],
		"faces": [[0.0, 169.0], [5.9, 169.0], [6.6, 122.0], [7.3, 138.0], [7.9, 154.0], [8.3, 157.0]],
		"body": func(t: float, p: Dictionary) -> void:
			bend(p, -5.0)
			look(p, -26.0 + on([[-0.6, 0.0], [-0.25, 9.0], [0.15, 0.0]], t))})
	_at_trail(out)
	return out


## The one who goes in at the far end of her door: short and quick up the step,
## his rifle up before his chest, his eyes on his boots.
func runner_c() -> Array:
	const LANDS := 6.73
	var out := _runs_in({"gait": "run/easy_gun", "sets": 4.68, "lead": "L_", "lands": LANDS, "long": 7.38, "stands": {"R_": [[7.24, 7.62]]},
		"rate": [[0.1, 0.92], [0.7, 0.85]], "far": [[0.1, 1.0], [0.7, 0.7]], "calm": [[0.1, 0.0], [0.4, 1.0]], "turn": ["board/about_left", 0.0, 0.5, 2.6, 1.5],
		"way": [[4.68, -2.90, 3.05], [LANDS, -0.55, -2.20], [7.5, 0.0, -3.19], [8.3, 0.05, -3.36]],
		"faces": [[0.0, 156.0], [6.7, 156.0], [7.3, 152.0], [8.3, 260.0]],
		"body": func(t: float, p: Dictionary) -> void:
			var over := on([[-0.3, 0.0], [0.0, 1.0], [0.35, 0.0]], t)
			bend(p, 3.0 * over)
			look(p, 3.0 + 10.0 * on([[-0.7, 0.0], [-0.3, 1.0], [0.05, 0.0]], t))})
	_carries(out, func(_t: float) -> Array: return ACROSS, Vector3(-0.8, -0.7, -0.2), Vector3(0.75, -0.75, 0.0))
	return out


## His rifle in his right hand down beside him, its muzzle ahead and low: it
## goes with his arm, which swings less than the other.
func _at_trail(out: Array) -> void:
	var xs := []
	for p in out:
		var c := chest(p)
		var goes: float = (c.affine_inverse() * spot_of(p, "R_Hand")).z
		var x := lies([Vector3(-0.335, 0.90 + 0.10 * absf(goes), 0.03 + 0.30 * goes), Vector3(-0.10, -0.42 + 0.7 * goes, 0.90), Vector3(0.0, 0.9, 0.42)])
		xs.append(carried(p, x))
	xs = _late(xs, 2, 0.2, false)
	for j in out.size():
		grip(out[j], xs[j], 1.0, ON_GRIP, Vector3(-0.45, -0.2, -0.88))
	_rolls_on(out, "R_")
	notes["gun"] = xs
	notes["free"] = 1.0e6
	notes["alone"] = [[0.0, 1.0]]
