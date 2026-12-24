extends "res://tools/bake_moves.gd"
## Off the wall, a move for each gun that isn't a carbine (v0.150; Casper, Dec
## 23: "I want animations for each of these on what it would look like walking
## running crouching firing grabbing off the wall and in cutscenes"). For
## tools/bake_free.gd ("gun/<name>" in its table), saved as
## assets/anims/guns.res. "shuttle/rack_grab" is the carbine's; these start
## the way it does (in on the left boot, out of a last step), so that a scene
## can put any of them in its place.
##
## Notes: "grab" when it leaves the wall, "rack" / "rack_l" where it hangs till
## then, "gun" / "gun_l" where it is every 1/30 s after that (its grip, his own
## space, a man of 1.8 m), "hands" how far each hand is on it, [[seconds, 0 to
## 1], ...], "free" when the scene lets go of it (GunHold's hold takes it from
## there; "free_l" the one in his left hand), "haste" how much faster than in a
## battle he puts them away then, "leaves" when he can turn away.

## Where a hand goes on each, from Guns.LIST (scripts/battle/guns.gd: that file
## needs the game running).
const ON := {
	"dc15a": {"grip": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(0.0, -0.3, -0.954), "palm": Vector3(-1.0, 0.0, 0.0)},
		"first": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(-0.899, 0.202, -0.388), "palm": Vector3(-0.326, 0.284, 0.902)},
		"high": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(-0.395, -0.497, -0.773), "palm": Vector3(-0.914, 0.122, 0.388)},
		"other": {"at": Vector3(0.0, 0.006, -0.125), "fingers": Vector3(0.8, 0.0, -0.6), "palm": Vector3(0.0, 1.0, 0.0)}},
	"dc17": {"grip": {"at": Vector3(0.0, -0.038, 0.058), "fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1.0, 0.0, 0.0)}},
	# (upright, his fist is over its grip from above: "under" in Guns)
	"z6": {"grip": {"at": Vector3(0.0, 0.034, 0.463), "fingers": Vector3(-0.49, -0.84, 0.23), "palm": Vector3(-0.82, 0.36, -0.45)},
		"other": {"at": Vector3(-0.05, 0.166, -0.012), "fingers": Vector3(0.41, -0.32, -0.86), "palm": Vector3(0.0, -0.94, 0.35)}},
	"rps6": {"grip": {"at": Vector3(0.0, -0.048, -0.162), "fingers": Vector3(0.0, -0.17, -0.985), "palm": Vector3(-1.0, 0.0, 0.0)},
		"other": {"at": Vector3(0.018, -0.002, -0.34), "fingers": Vector3(0.96, 0.26, 0.10), "palm": Vector3(-0.26, 0.96, -0.06)},
		"tube": {"at": Vector3(0.0, 0.065, 0.04), "fingers": Vector3(0.95, 0.0, -0.3), "palm": Vector3(0.0, -1.0, 0.0)}},      # (round it, behind its sight)
}
const ALL_ROUND := [0.85, 0.9, 0.95, 1.0, 1.0]

## On the board, 0.66 m before him: [grip, barrel, top].
const RACK_15A := [Vector3(-0.164, 1.327, 0.584), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)]
const RACK_Z6 := [Vector3(-0.10, 0.975, 0.515), Vector3(0.53, 0.848, 0.0), Vector3(0.0, 0.0, -1.0)]
## (The pistols on rods up their barrels, their butts to him, as an armoury has
## them: his hands take them the way they'll hold them. Upright on the board,
## no wrist could take one down and turn it over into a holster. His right one;
## the other is its mirror.)
const RACK_17 := [Vector3(-0.185, 1.235, 0.425), Vector3(0.0, 0.13, 0.99), Vector3(0.0, 1.0, 0.0)]
## Home in his right holster (tools/bake_holsters.gd): its grip from his hip
## bone, its barrel and its top, as he stands at rest. MUZZLE: of a DC-17.
const HOLSTERED := [Vector3(-0.184731, 0.113347, -0.103562), Vector3(-0.260349, -0.942049, 0.211569), Vector3(0.08051, 0.197181, 0.977056)]
const MUZZLE := Vector3(0.0, 0.022, -0.166)
const RACK_RPS := [Vector3(-0.218, 1.50, 0.565), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)]


## Between his shoulders, turned the way his chest faces: what a hold's place
## is measured from (GunHold._frame).
func yoke(p: Dictionary) -> Transform3D:
	var ahead := chest(p).basis.z
	return Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), (spot_of(p, "L_UpperArm") + spot_of(p, "R_UpperArm")) * 0.5)


## A hold of Guns.HOLDS as he stands now: [at, way, up].
func held(p: Dictionary, h: Array) -> Transform3D:
	return yoke(p) * lies(h)


## The same thing for his other hand.
static func over_there(v: Array) -> Array:
	return v.map(func(x): return Vector3(-x.x, x.y, x.z))


## One of his hands to its place on a gun whose grip is at `x`: up from his
## side by way of `by`, `u` of the way there, shut on it by `shut`.
func to_gun(p: Dictionary, stand: Dictionary, s: String, x: Transform3D, gun: Dictionary, which: String, u: float, shut_: float, by: Vector3, elbow: Vector3, mirror := false) -> void:
	if u <= 0.0:
		return
	var on_it: Dictionary = gun[which]
	var place_: Vector3 = on_it.at - gun.grip.at
	var f: Vector3 = on_it.fingers
	var pm: Vector3 = on_it.palm
	if mirror:
		f.x = -f.x
		pm.x = -pm.x
	var g := x.basis
	var there := x.origin + g * place_ - (g * pm).normalized() * 0.013
	var low := spot_of(p, s + "Hand") + Vector3(0.0, -0.07, 0.03)
	var to := low.lerp(by, u).lerp(by.lerp(there, u), u)
	var inward := 1.0 if s == "R_" else -1.0
	var along := Vector3(0.0, -1.0, 0.25).normalized().slerp(Vector3(0.12 * inward, 0.30, 0.94).normalized(), minf(1.6 * u, 1.0)).slerp((g * f).normalized(), smoothstep(0.45, 1.0, u))
	var palm := Vector3(inward, 0.0, 0.1).lerp((g * pm).normalized(), smoothstep(0.1, 1.0, u))
	hand(p, s, to, along, palm, elbow_of(stand, s).lerp(elbow, smoothstep(0.1, 0.8, u)), curls(REACHING, ALL_ROUND, shut_), smoothstep(0.0, 0.18, u))


## How he moves with it: every line in seconds. into: his weight in over his
## front boot and back (m), sinks: how far his knees give (m), and his back's
## lean, turn to his left and tilt, and where he looks (nod, left), in degrees.
func _body(t: float, mv: Dictionary) -> Dictionary:
	var p := pose_of(ARMED, t)
	arms_from(p, pose_of(STAND, t))
	var into := on(mv.into, t)
	p[-1] += (fore * into - up * on(mv.sinks, t) + left * on(mv.get("over", [[0.0, 0.0]]), t)) * m
	turn(p, "Pelvis", 0.0, on(mv.get("hips", [[0.0, 0.0]]), t))
	var twist := on(mv.twist, t)
	var lean := on(mv.lean, t)
	bend(p, lean, twist, on(mv.get("tilt", [[0.0, 0.0]]), t))
	_plant(p, ARMED, t)
	look(p, on(mv.nod, t) - 0.8 * lean, on(mv.face, t) - twist - on(mv.get("hips", [[0.0, 0.0]]), t), -0.04 * twist)
	return p


## The long rifle, 1.6 s: his right hand takes it at 0.31 like a carbine, but
## it is twice as long: it comes off upright and out to his right, past his
## head and not through it, his left hand is on it by 0.72, and it stays up
## across his chest, clear of the board and of the man beside him. Its weight
## arrives with his first step: by then his hips are on their way, and at 0.88
## he is off.
func grab_dc15a() -> Array:
	notes["grab"] = 0.31
	notes["free"] = 1.12
	notes["leaves"] = 0.88
	notes["rack"] = lies(RACK_15A)
	# (his right hand turns on its grip most of the way: it's the clip's till
	# then, but both are GunHold's before he leaves, or it falls out of them)
	notes["hands"] = {"r": [[0.62, 0.0], [0.84, 1.0]], "l": [[0.54, 0.0], [0.76, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.27, 0.075], [0.32, 0.075], [0.66, -0.05], [1.10, -0.18], [1.6, -0.18]],
		"over": [[0.0, 0.0], [0.34, 0.0], [0.64, 0.02], [1.10, -0.05], [1.6, -0.05]],
		"sinks": [[-0.1, 0.0], [0.27, 0.035], [0.46, 0.01], [0.60, 0.01], [0.84, 0.075], [1.25, 0.03], [1.6, 0.03]],
		"hips": [[-0.12, 0.0], [0.27, 8.0], [0.32, 8.0], [0.64, -5.0], [1.02, -20.0], [1.6, -20.0]],
		"twist": [[-0.1, 6.0], [0.27, 15.0], [0.34, 15.0], [0.66, -10.0], [1.0, -14.0], [1.6, -10.0]],
		"lean": [[-0.1, 5.0], [0.27, 10.0], [0.33, 10.0], [0.62, -6.0], [0.90, 6.0], [1.3, 5.0]],
		"tilt": [[0.0, 0.0], [0.28, -4.0], [0.62, 3.0], [1.1, 0.0]],
		"nod": [[0.0, -3.0], [0.3, -2.0], [0.58, 3.0], [0.88, 0.0], [1.5, 0.0]],
		"face": [[0.0, 4.0], [0.34, 6.0], [0.52, 4.0], [0.92, -38.0], [1.4, -46.0]],
	}
	var out := []
	var guns := []
	for j in int(1.6 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		# It ends in the hold "port" of Guns.
		var port := [Vector3(-0.128, -0.274, 0.268), Vector3(0.411, 0.845, 0.342), Vector3(0.31, 0.93, -0.20)]
		var x := round_by(lies(RACK_15A), held(p, [Vector3(-0.263, -0.149, 0.164), Vector3(0.308, 0.867, 0.392), Vector3(0.655, 0.755, 0.026)]),
			held(p, port), on([[0.35, 0.0], [0.90, 1.0]], t))
		x.origin += Vector3(0.0, 0.06, -0.03) * on([[0.32, 0.0], [0.50, 1.0], [0.72, 0.0]], t)
		x.origin.y -= 0.035 * on([[0.68, 0.0], [0.88, 1.0], [1.25, 0.0]], t)
		# (off the board he has it from above, his fingers to the wall)
		var hands: Dictionary = {"grip": ON.dc15a.grip, "right": over_to(ON.dc15a.first, ON.dc15a.high, on([[0.48, 0.0], [0.82, 1.0]], t))}
		to_gun(p, stand, "R_", x, hands, "right", on([[0.0, 0.0], [0.29, 1.0]], t), on([[0.2, 0.0], [0.30, 1.0]], t), Vector3(-0.24, 1.14, 0.42), Vector3(-0.85, -0.48, -0.22))
		left_comes(p, stand, x, ON.dc15a, COMING, on([[0.16, 0.0], [0.72, 1.0]], t), smoothstep(0.14, 0.72, t), on([[0.58, 0.0], [0.72, 1.0]], t), Vector3(0.39, -0.86, 0.34))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## His left hand on its way to a gun, halfway: before his chest, palm to his
## right; and going up to the handle of a Z-6.
const COMING := {"at": Vector3(0.28, 1.10, 0.40), "fingers": Vector3(-0.2, 0.25, 0.95), "palm": Vector3(-0.85, 0.35, -0.35)}
const COMING_UP := {"at": Vector3(0.27, 1.12, 0.36), "fingers": Vector3(0.15, 0.35, 0.92), "palm": Vector3(-0.75, -0.55, 0.33)}

## ... `u` of the way there, turned over as far as `v`: it turns all the way as
## it comes (at the end only, it was a flick of the wrist).
func left_comes(p: Dictionary, stand: Dictionary, x: Transform3D, gun: Dictionary, half: Dictionary, u: float, v: float, shut_: float, elbow: Vector3) -> void:
	var a: Dictionary = gun.other
	var palm := (x.basis * (a.palm as Vector3)).normalized()
	var there := {"at": x * ((a.at as Vector3) - gun.grip.at) - palm * 0.013, "fingers": (x.basis * (a.fingers as Vector3)).normalized(), "palm": palm}
	var side := {"at": spot_of(p, "L_Hand") + Vector3(0.0, -0.07, 0.03), "fingers": Vector3(0.1, -1.0, 0.1).normalized(), "palm": Vector3(-1.0, 0.0, 0.1).normalized()}
	var lies := over_to(over_to(side, half, v), over_to(half, there, v), v)
	var to: Vector3 = over_to(over_to(side, half, u), over_to(half, there, u), u).at
	hand(p, "L_", to, lies.fingers, lies.palm, elbow_of(stand, "L_").lerp(elbow, smoothstep(0.1, 0.8, u)), curls(REACHING, ALL_ROUND, shut_), smoothstep(0.0, 0.35, u))


## A hand on its way from one way of having a grip to another.
static func over_to(a: Dictionary, c: Dictionary, k: float) -> Dictionary:
	return {"at": (a.at as Vector3).lerp(c.at, k), "fingers": (a.fingers as Vector3).slerp(c.fingers, k), "palm": (a.palm as Vector3).slerp(c.palm, k)}


## The Z-6, 1.9 s. Both his fists shut on it (0.33, 0.43) with his knees under
## it; he takes the strain, and it only stirs on its hooks and stays there a
## moment (0.5-0.6); then he leans back against it and it comes off them in one
## go (0.65), upright to his right side. Its weight takes his knees with it
## (0.97) as they start his first step, and he is off under it (1.06), barrels
## up past his left shoulder.
func grab_z6() -> Array:
	notes["grab"] = 0.41
	notes["free"] = 1.30
	notes["leaves"] = 1.06
	notes["rack"] = lies(RACK_Z6)
	notes["hands"] = {"r": [[0.22, 0.0], [0.42, 1.0]], "l": [[0.28, 0.0], [0.46, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.30, 0.10], [0.50, 0.095], [0.86, -0.05], [1.26, -0.20], [1.9, -0.20]],
		"over": [[0.0, 0.0], [0.38, 0.0], [0.74, 0.03], [1.26, -0.05], [1.9, -0.05]],
		"sinks": [[-0.1, 0.0], [0.24, 0.02], [0.43, 0.10], [0.54, 0.09], [0.69, 0.035], [0.76, 0.045], [0.97, 0.12], [1.40, 0.05], [1.9, 0.04]],
		"hips": [[-0.12, 0.0], [0.32, 7.0], [0.50, 7.0], [0.80, -3.0], [1.20, -20.0], [1.9, -20.0]],
		"twist": [[-0.1, 6.0], [0.32, 14.0], [0.50, 14.0], [0.82, -5.0], [1.14, -14.0], [1.9, -10.0]],
		"lean": [[-0.1, 5.0], [0.30, 11.0], [0.44, 10.0], [0.58, -1.0], [0.80, -12.0], [1.04, -3.0], [1.40, -4.0], [1.9, -4.0]],
		"tilt": [[0.0, 0.0], [0.42, 2.0], [0.84, -4.0], [1.35, -1.0]],
		"nod": [[0.0, -2.0], [0.35, 0.0], [0.58, 0.0], [0.92, 10.0], [1.35, 0.0]],
		"face": [[0.0, 0.0], [0.36, 4.0], [0.66, 6.0], [1.06, -38.0], [1.6, -46.0]],
	}
	var out := []
	var guns := []
	for j in int(1.9 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		# Both fists shut, a tug that only lifts it on its hooks while his knees
		# take the strain, and then off them and to his right side, upright,
		# grip end first: never through his chest. It ends in the hold "port"
		# of Guns.
		# (it stirs once, slowly, and doesn't drop back: the camera is on that
		# hand. CineMoves.take still has some of it on its hooks till 0.2 s after
		# "grab")
		var tug := on([[0.41, 0.0], [0.51, 1.2], [0.64, 0.72], [0.98, 0.0]], t)
		var k := on([[0.55, 0.0], [1.09, 1.0]], t)
		var x := round_by(lies(RACK_Z6), held(p, [Vector3(-0.14, -0.300, 0.255), Vector3(0.127, 0.903, 0.41), Vector3(0.346, 0.347, -0.872)]),
			held(p, [Vector3(-0.235, -0.426, 0.208), Vector3(0.06, 0.92, 0.39), Vector3(0.345, 0.933, 0.105)]), k)
		x.origin += Vector3(0.0, 0.020, -0.008) * tug
		x.origin.y -= 0.05 * on([[0.78, 0.0], [0.99, 1.0], [1.45, 0.0]], t)
		# (its long end lags behind the hands that carry it)
		x.basis = Basis(Vector3.RIGHT, deg_to_rad(on([[0.41, 0.0], [0.51, 2.4], [0.62, 1.4], [0.80, -8.0], [1.06, -3.0], [1.30, 0.0]], t))) * x.basis
		# (at the board his boots have him a little further back than here, and
		# higher: what his hands go for is so much nearer and lower, or they
		# would close beside it)
		var there := x.translated(Vector3(0.02, -0.06, 0.01))
		to_gun(p, stand, "R_", there, ON.z6, "grip", on([[-0.18, 0.0], [0.34, 1.0]], t), on([[0.22, 0.0], [0.33, 1.0]], t), Vector3(-0.24, 0.94, 0.36), Vector3(-0.43, 0.21, -0.88))
		left_comes(p, stand, there, ON.z6, COMING_UP, on([[-0.24, 0.0], [0.40, 1.0]], t), smoothstep(-0.24, 0.40, t), on([[0.32, 0.0], [0.43, 1.0]], t), Vector3(0.50, -0.90, 0.25).lerp(Vector3(0.81, -0.54, 0.22), smoothstep(0.46, 0.84, t)))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## His hips: where they are and how they are turned from the way they stand at
## rest.
func hips(p: Dictionary) -> Transform3D:
	var i := bone("Pelvis")
	var q: Quaternion = (b._stand(p)[1][i] as Quaternion) * b._rest_w[i].inverse()
	return Transform3D(Basis(_quat_own(q)), spot_of(p, "Pelvis"))


## A pistol on its way into a holster: its muzzle `short` of its place there (m:
## out to his side, ahead, up), its butt leaning away from his side and it
## tipped, muzzle ahead (degrees), as in GunHold.WAY_IN.
func at_holster(p: Dictionary, me: float, short := Vector3.ZERO, leans := 0.0, ahead := 0.0) -> Transform3D:
	var h := HOLSTERED if me < 0.0 else over_there(HOLSTERED)
	var turn := Basis(Vector3.UP, -me * deg_to_rad(leans)) * Basis(Vector3.RIGHT, deg_to_rad(ahead))
	var muzzle: Vector3 = MUZZLE - ON.dc17.grip.at
	return hips(p) * lies(h) * Transform3D(turn, muzzle + Vector3(-short.x * me, short.y, short.z) - turn * muzzle)


## Through places at their times without a stop, at `t`: [[seconds, place], ...].
static func through(line: Array, t: float) -> Transform3D:
	var n := line.size()
	if t <= float(line[0][0]):
		return line[0][1]
	if t >= float(line[-1][0]):
		return line[-1][1]
	var i := 0
	while t > float(line[i + 1][0]):
		i += 1
	var turn := func(k: int) -> Vector3:
		var a: Quaternion = (line[k][1] as Transform3D).basis.get_rotation_quaternion()
		var c: Quaternion = (line[k + 1][1] as Transform3D).basis.get_rotation_quaternion()
		var q := ((c if a.dot(c) >= 0.0 else -c) * a.inverse()).normalized()
		return Vector3.ZERO if q.get_angle() < 0.00001 else q.get_axis() * q.get_angle()
	var fast := func(k: int) -> Array:      # (how fast it goes by a place, and turns there)
		if k == 0 or k == n - 1:
			return [Vector3.ZERO, Vector3.ZERO]
		var over := float(line[k + 1][0]) - float(line[k - 1][0])
		return [((line[k + 1][1] as Transform3D).origin - (line[k - 1][1] as Transform3D).origin) / over, (turn.call(k - 1) + turn.call(k)) / over]
	var h := float(line[i + 1][0]) - float(line[i][0])
	var x := (t - float(line[i][0])) / h
	var u := x * x * (3.0 - 2.0 * x)
	var u0 := x * (1.0 - x) * (1.0 - x) * h
	var u1 := x * x * (x - 1.0) * h
	var v0: Array = fast.call(i)
	var v1: Array = fast.call(i + 1)
	var at_: Vector3 = (line[i][1] as Transform3D).origin.lerp((line[i + 1][1] as Transform3D).origin, u) + v0[0] * u0 + v1[0] * u1
	var r: Vector3 = turn.call(i) * u + v0[1] * u0 + v1[1] * u1
	var lies_ := (line[i][1] as Transform3D).basis
	return Transform3D((Basis(r.normalized(), r.length()) if r.length() > 0.00001 else Basis.IDENTITY) * lies_, at_)


## Two DC-17s, 1.5 s: one hand a pistol, his right a breath before his left:
## straight back off their rods, out past his sides and once round his fingers
## on the way ("spin", the left one at "spin_l"), and from there GunHold takes
## them in over the back edges of his holsters ("away", "free"), butts behind his hips: his weight is on its
## way to where he goes by then, and he is off ("leaves") while they still slide
## in. "gun" is where his hands have them: only the pistols go round
## (GunHold.twirl). (Casper: "hes hands do a full 360 snapping every bone in that
## mans wrist, the animation is otherwise good except that the pistols ... land
## not in his holsters".)
func grab_twin() -> Array:
	notes["grab"] = 0.29
	notes["grab_l"] = 0.34
	notes["spin"] = 0.35
	notes["spin_l"] = 0.43
	notes["away"] = 0.60
	notes["free"] = 0.60
	notes["free_l"] = 0.70
	notes["haste"] = 1.55
	notes["leaves"] = 0.72
	notes["rack"] = lies(RACK_17)
	notes["rack_l"] = lies(over_there(RACK_17))
	# (evenly: these lines are eased once more in the game)
	notes["hands"] = {"r": [[-0.01, 0.0], [0.07, 0.33], [0.21, 0.67], [0.30, 1.0], [0.99, 1.0], [1.09, 0.7], [1.36, 0.0]], "l": [[0.0, 0.0], [0.09, 0.33], [0.26, 0.67], [0.35, 1.0], [1.07, 1.0], [1.17, 0.7], [1.44, 0.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.27, 0.06], [0.31, 0.06], [0.62, -0.035], [1.1, 0.0]],
		"sinks": [[-0.1, 0.0], [0.27, 0.03], [0.52, 0.0], [0.86, 0.035], [1.3, 0.0]],
		"over": [[0.40, 0.0], [0.86, 0.045]],
		"hips": [[-0.12, 0.0], [0.27, 5.0], [0.31, 5.0], [0.56, -2.0], [0.90, -14.0]],
		"twist": [[-0.1, 5.0], [0.26, 7.0], [0.34, 2.0], [0.55, -4.0], [0.90, -12.0]],
		"lean": [[-0.1, 5.0], [0.27, 9.0], [0.31, 9.0], [0.54, -5.0], [0.90, 9.0]],
		"nod": [[0.0, -2.0], [0.3, 0.0], [0.46, 5.0], [0.62, 13.0], [0.85, 2.0], [1.2, -2.0]],
		"face": [[0.0, 0.0], [0.34, 0.0], [0.46, -4.0], [0.62, -18.0], [0.86, -38.0], [1.4, -40.0]],
	}
	var out := []
	var guns := []
	var guns_l := []
	for j in int(1.5 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		for s in ["R_", "L_"]:
			var me := -1.0 if s == "R_" else 1.0
			var late := 0.0 if s == "R_" else 0.05 + 0.03 * smoothstep(0.4, 0.9, t)
			var a := RACK_17 if s == "R_" else over_there(RACK_17)
			var x := through([[0.29, lies(a)],
				[0.44, held(p, [Vector3(0.235 * me, -0.20, 0.32), Vector3(0.04 * me, -0.02, 1.0), Vector3.UP])],
				[0.58, held(p, [Vector3(0.310 * me, -0.33, 0.130), Vector3(0.05 * me, -0.60, 0.80), Vector3.UP])],
				[0.74, at_holster(p, me, Vector3(0.050, 0.066, 0.170), 10.0, 72.0)],
				[0.80, at_holster(p, me, Vector3(0.0, 0.050, 0.134), 8.0, 63.0)],
				[0.93, at_holster(p, me, Vector3(0.0, 0.046, 0.064), 2.0, 36.0)],
				[1.04, at_holster(p, me)]], t - late)
			var u := smoothstep(-0.13 + late, 0.28 + late, t)
			var leaves := on([[0.94 + late, 0.0], [1.04 + late, 1.0]], t)
			var q := p.duplicate()
			to_gun(p, stand, s, x, ON.dc17, "grip", u, on([[0.20 + late, 0.0], [0.29 + late, 1.0]], t), Vector3(0.25 * me, 1.08, 0.28), Vector3(0.65 * me, -0.7, -0.45), s == "L_")
			for i in b._sk.get_bone_count():
				var nm: String = b._sk.get_bone_name(i)
				for part in ["UpperArm", "Forearm", "Hand", "Finger"]:
					if nm.begins_with(VB + s + part):
						p[i] = (p[i] as Quaternion).slerp(q[i], leaves)
			(guns if s == "R_" else guns_l).append(x)
		out.append(p)
	notes["gun"] = guns
	notes["gun_l"] = guns_l
	return out


## The RPS-6, 2 s. It hangs muzzle up, its grip to the middle of the board, and
## his right hand takes it round the tube, under its sight. It tips over to his
## left and into his other hand, that comes up from his side under it, palm up;
## while that has it (0.69) his right one goes on to the grip. From 1.0
## ("sling") it goes round his right side onto his back, and that isn't in here:
## GunHold does it, both arms with it, the same way as in a fight, while here he
## leans on into his next reach: his carbine hangs beside it (go on with
## "shuttle/rack_grab" from "leaves", without a stop).
func grab_rps6() -> Array:
	notes["grab"] = 0.31
	notes["sling"] = 1.0
	notes["free"] = 1.0
	notes["leaves"] = 1.9
	notes["rack"] = lies(RACK_RPS)
	notes["hands"] = {"r": [[0.90, 0.0], [0.98, 1.0]], "l": [[0.90, 0.0], [0.98, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.28, 0.085], [0.32, 0.085], [0.68, -0.055], [0.98, -0.075], [1.3, -0.03], [1.5, -0.01], [1.9, 0.06]],
		"sinks": [[-0.1, 0.0], [0.28, 0.02], [0.55, 0.0], [0.80, 0.045], [1.15, 0.01], [1.55, 0.03], [1.9, 0.0]],
		"hips": [[-0.12, 0.0], [0.28, 9.0], [0.32, 9.0], [0.68, -3.0], [1.2, -7.0], [1.8, 0.0]],
		"twist": [[-0.1, 6.0], [0.28, 18.0], [0.32, 18.0], [0.70, -6.0], [0.95, -4.0], [1.3, -10.0], [1.62, 0.0], [1.9, 10.0]],
		"lean": [[-0.1, 5.0], [0.28, 10.0], [0.32, 10.0], [0.60, -4.0], [0.84, 5.0], [1.3, 6.0], [1.6, 5.0], [1.9, 9.0]],
		"tilt": [[0.0, 0.0], [0.3, -3.0], [0.70, 2.0], [1.2, -4.0], [1.6, 2.0], [1.9, 0.0]],
		# (his eyes are on it, down with it into his hands, and after it round his side)
		"nod": [[0.0, 5.0], [0.3, 7.0], [0.72, 17.0], [1.0, 17.0], [1.35, 12.0], [1.85, -2.0]],
		"face": [[0.0, -16.0], [0.3, -24.0], [0.66, -6.0], [0.95, -14.0], [1.35, -30.0], [1.8, 4.0], [2.0, 4.0]],
	}
	var out := []
	var guns := []
	var from := []
	for j in int(2.0 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		var y := yoke(p)
		var hangs := lies(RACK_RPS)
		var g_ := hand_way([[0.30, hangs.origin, -hangs.basis.z, hangs.basis.y],
			[0.42, hangs.origin + Vector3(0.0, 0.045, -0.04), Vector3(0.14, 0.98, -0.08), Vector3(-0.98, 0.14, 0.0)],
			[0.56, y * Vector3(-0.17, -0.04, 0.38), y.basis * Vector3(0.78, 0.60, -0.17), y.basis * Vector3(-0.60, 0.78, 0.0)],
			[0.70, y * Vector3(-0.18, -0.07, 0.36), y.basis * Vector3(0.97, 0.13, -0.10), y.basis * Vector3(-0.13, 0.98, 0.0)],
			[0.83, y * Vector3(-0.18, -0.09, 0.33), y.basis * Vector3(0.96, 0.06, 0.12), y.basis * Vector3(-0.07, 1.0, 0.0)],
			[1.0, y * Vector3(-0.18, -0.11, 0.27), y.basis * Vector3(0.90, 0.02, 0.40), y.basis * Vector3(-0.03, 1.0, 0.0)]], t)
		var x := lies(g_)
		var g := x.basis
		var leaves := on([[1.05, 0.0], [1.45, 1.0]], t)
		var q := p.duplicate()
		# His right: to the tube, over with it, and from there back round it to the grip.
		if t <= 0.31:
			to_gun(p, stand, "R_", x, ON.rps6, "tube", on([[0.0, 0.0], [0.29, 1.0]], t), on([[0.2, 0.0], [0.30, 1.0]], t), Vector3(-0.36, 1.12, 0.36), Vector3(-0.35, -0.92, -0.15))
		else:
			var h := hand_way([[0.69, Vector3(0.0, 0.078, 0.04), Vector3(0.95, 0.0, -0.3), Vector3(0.0, -1.0, 0.0)],
				[0.79, Vector3(-0.105, 0.065, -0.03), Vector3(0.78, -0.30, -0.55), Vector3(-0.50, -0.82, -0.27)],
				[0.88, Vector3(-0.065, -0.065, -0.09), Vector3(0.35, -0.15, -0.92), Vector3(-0.90, -0.33, -0.29)],
				[0.97, Vector3(0.013, -0.048, -0.162), Vector3(0.0, -0.17, -0.985), Vector3(-1.0, 0.0, 0.0)]], t)
			var elbow := Vector3(-0.35, -0.92, -0.15).lerp(Vector3(-0.83, -0.34, -0.44), on([[0.31, 0.0], [0.68, 1.0]], t)).lerp(Vector3(-0.62, -0.70, -0.35), on([[0.80, 0.0], [0.90, 1.0]], t)).lerp(Vector3(-0.78, -0.50, -0.35), on([[0.90, 0.0], [1.05, 1.0]], t))
			hand(p, "R_", x.origin + g * ((h[0] as Vector3) - (ON.rps6.grip.at as Vector3)), g * (h[1] as Vector3), g * (h[2] as Vector3), elbow,
					curls(REACHING, ROUND_TUBE.map(func(c): return lerpf(c, 1.0, on([[0.75, 0.0], [0.88, 1.0]], t))), 1.0 - on([[0.67, 0.0], [0.76, 0.8], [0.87, 0.8], [0.97, 0.0]], t)))
		# His left: from his side up before his belly, turning up as it comes, and
		# to the tube from below.
		if t > 0.30:
			var on_it: Dictionary = ON.rps6.other
			var pm := (g * (on_it.palm as Vector3)).normalized()
			if from.is_empty():
				from = palm_of(p, "L_")
			var h := hand_way([[0.30, from[0], from[1], from[2]],
				[0.45, y * Vector3(0.12, -0.33, 0.27), y.basis * Vector3(-0.40, 0.05, 0.92), y.basis * Vector3(-0.60, 0.65, -0.35)],
				[0.57, y * Vector3(0.05, -0.25, 0.38), y.basis * Vector3(-0.35, 0.18, 0.92), y.basis * Vector3(-0.10, 1.0, -0.2)],
				[0.69, x.origin + g * ((on_it.at as Vector3) - (ON.rps6.grip.at as Vector3)) - pm * 0.024, g * (on_it.fingers as Vector3), pm]], t)
			hand(p, "L_", h[0], h[1], h[2], elbow_of(p, "L_").lerp(Vector3(0.45, -0.9, 0.1), smoothstep(0.30, 0.55, t)), curls(REACHING, UNDER_TUBE, on([[0.62, 0.0], [0.71, 1.0]], t)), smoothstep(0.30, 0.42, t))
		for i in b._sk.get_bone_count():
			var nm: String = b._sk.get_bone_name(i)
			for s in ["R_", "L_"]:
				for part in ["UpperArm", "Forearm", "Hand", "Finger"]:
					if nm.begins_with(VB + s + part):
						p[i] = (p[i] as Quaternion).slerp(q[i], leaves)
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


const ROUND_TUBE := [0.5, 0.5, 0.5, 0.52, 0.55]
const UNDER_TUBE := [0.0, 0.50, 0.42, 0.34, 0.20]       # (it lies in that one: GunHold.CRADLE)


## A hand by way of a row of places ([seconds, the middle of its palm, fingers,
## palm]) without a stop at any of them, turning as it goes: [place, fingers,
## palm]. (Blending from arm to arm wrings the forearm on a turn like that.)
static func hand_way(row: Array, t: float) -> Array:
	var i := 0
	while i < row.size() - 2 and t > float(row[i + 1][0]):
		i += 1
	var q := []
	for k in row:
		var x: Vector3 = (k[2] as Vector3).normalized()
		var y: Vector3 = ((k[3] as Vector3) - x * (k[3] as Vector3).dot(x)).normalized()
		q.append(Basis(x, y, x.cross(y)).get_rotation_quaternion())
	var turned := func(a: Quaternion, c: Quaternion) -> Vector3:
		var d := (c * a.inverse()).normalized()
		d = -d if d.w < 0.0 else d
		return Vector3(d.x, d.y, d.z).normalized() * 2.0 * acos(clampf(d.w, -1.0, 1.0))
	var goes := func(n: int) -> Array:      # (how fast it goes through that one)
		if n == 0 or n == row.size() - 1:
			return [Vector3.ZERO, Vector3.ZERO]
		var over: float = float(row[n + 1][0]) - float(row[n - 1][0])
		return [((row[n + 1][1] as Vector3) - row[n - 1][1]) / over, (turned.call(q[n - 1], q[n]) + turned.call(q[n], q[n + 1])) / over]
	var h: float = float(row[i + 1][0]) - float(row[i][0])
	var u := clampf((t - float(row[i][0])) / h, 0.0, 1.0)
	var a: Array = goes.call(i)
	var c: Array = goes.call(i + 1)
	var s1 := u * u * (3.0 - 2.0 * u)
	var s0 := h * (u * u * u - 2.0 * u * u + u)
	var s2 := h * (u * u * u - u * u)
	var turn: Vector3 = (a[1] as Vector3) * s0 + (turned.call(q[i], q[i + 1]) as Vector3) * s1 + (c[1] as Vector3) * s2
	var lies_: Quaternion = q[i] if turn.length() < 0.00001 else Quaternion(turn.normalized(), turn.length()) * (q[i] as Quaternion)
	return [(row[i][1] as Vector3).lerp(row[i + 1][1], s1) + (a[0] as Vector3) * s0 + (c[0] as Vector3) * s2, lies_ * Vector3.RIGHT, lies_ * Vector3.UP]
