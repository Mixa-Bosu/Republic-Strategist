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
## there), "leaves" when he can turn away.

## Where a hand goes on each, from Guns.LIST (scripts/battle/guns.gd: that file
## needs the game running).
const ON := {
	"dc15a": {"grip": {"at": Vector3(0.0, -0.033, 0.1065), "fingers": Vector3(0.0, -0.3, -0.954), "palm": Vector3(-1.0, 0.0, 0.0)},
		"other": {"at": Vector3(0.0, 0.006, -0.15), "fingers": Vector3(0.8, 0.0, -0.6), "palm": Vector3(0.0, 1.0, 0.0)}},
	"dc17": {"grip": {"at": Vector3(0.0, -0.038, 0.058), "fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1.0, 0.0, 0.0)}},
	"z6": {"grip": {"at": Vector3(0.0, 0.034, 0.463), "fingers": Vector3(0.0, 0.25, -0.97), "palm": Vector3(-1.0, 0.0, 0.0)},
		"other": {"at": Vector3(-0.02, 0.166, -0.012), "fingers": Vector3(0.0, -0.1, -1.0), "palm": Vector3(0.0, -1.0, 0.1)}},
	"rps6": {"grip": {"at": Vector3(0.0, -0.048, -0.162), "fingers": Vector3(0.0, -0.5, -0.86), "palm": Vector3(-1.0, 0.0, 0.0)},
		"other": {"at": Vector3(0.0, 0.008, -0.40), "fingers": Vector3(0.8, 0.0, -0.6), "palm": Vector3(0.0, 1.0, 0.0)}},
}
const ALL_ROUND := [0.85, 0.9, 0.95, 1.0, 1.0]

## On the board, 0.66 m before him: [grip, barrel, top].
const RACK_15A := [Vector3(-0.063, 1.386, 0.584), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)]
const RACK_Z6 := [Vector3(-0.28, 1.17, 0.545), Vector3(0.5, 0.866, 0.0), Vector3(0.0, 0.0, -1.0)]
const RACK_17 := [Vector3(-0.150, 1.27, 0.62), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)]
const RACK_RPS := [Vector3(-0.30, 1.32, 0.565), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)]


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


## The long rifle, 1.6 s: his right hand takes it at 0.30 like a carbine, but
## it is twice as long: it comes off upright, his left hand is on it by 0.70,
## and it stays upright before his chest, clear of the board and of the man
## beside him. Its weight arrives a moment after it does.
func grab_dc15a() -> Array:
	notes["grab"] = 0.31
	notes["free"] = 1.05
	notes["leaves"] = 1.22
	notes["rack"] = lies(RACK_15A)
	notes["hands"] = {"r": [[0.24, 0.0], [0.31, 1.0]], "l": [[0.60, 0.0], [0.72, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.27, 0.085], [0.30, 0.085], [0.60, -0.045], [1.2, 0.0]],
		"sinks": [[-0.1, 0.0], [0.27, 0.035], [0.45, 0.01], [0.62, 0.0], [0.86, 0.035], [1.25, 0.0]],
		"hips": [[-0.12, 0.0], [0.27, 10.0], [0.30, 10.0], [0.60, -5.0], [1.2, 0.0]],
		"twist": [[-0.1, 6.0], [0.27, 24.0], [0.30, 24.0], [0.58, -15.0], [0.84, -6.0], [1.3, -4.0], [1.6, -8.0]],
		"lean": [[-0.1, 5.0], [0.27, 12.0], [0.31, 12.0], [0.58, -6.0], [0.88, 5.0], [1.3, 1.0]],
		"tilt": [[0.0, 0.0], [0.28, -4.0], [0.62, 3.0], [1.1, 0.0]],
		"nod": [[0.0, -3.0], [0.3, -2.0], [0.6, -7.0], [0.9, 3.0], [1.5, 0.0]],
		"face": [[0.0, 4.0], [0.34, 6.0], [0.62, 2.0], [0.9, -6.0], [1.35, -34.0], [1.6, -36.0]],
	}
	var out := []
	var guns := []
	for j in int(1.6 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		var s := clampf((t - 0.30) / 0.68, 0.0, 1.0)
		var k := lerpf(on([[0.0, 0.0], [1.0, 1.0]], s), 1.0 - (1.0 - s) * (1.0 - s), 0.55)
		var x := round_by(lies(RACK_15A), carried(p, lies([Vector3(-0.17, 1.27, 0.36), Vector3(0.10, 0.99, -0.06), Vector3(0.35, 0.0, -0.94)])),
			held(p, [Vector3(-0.12, -0.31, 0.20), Vector3(0.24, 0.95, 0.14), Vector3(0.0, 0.0, -1.0)]), k)
		x.origin += Vector3(0.0, 0.045, -0.02) * on([[0.28, 0.0], [0.38, 1.0], [0.62, 0.0]], t)
		x.origin.y -= 0.035 * on([[0.72, 0.0], [0.92, 1.0], [1.25, 0.0]], t)
		to_gun(p, stand, "R_", x, ON.dc15a, "grip", on([[0.0, 0.0], [0.29, 1.0]], t), on([[0.2, 0.0], [0.30, 1.0]], t), Vector3(-0.24, 1.14, 0.42), Vector3(-0.6, -0.8, -0.35))
		to_gun(p, stand, "L_", x, ON.dc15a, "other", on([[0.28, 0.0], [0.70, 1.0]], t), on([[0.64, 0.0], [0.76, 1.0]], t), Vector3(0.28, 1.10, 0.40), Vector3(0.75, -0.75, -0.05))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## The Z-6, 1.9 s. He has both hands on it (0.32, 0.38), sets his knees under
## it, heaves it up off its hooks (0.46) and leans back against it as it comes:
## it drops into his arms and takes his knees with it (0.98), and he stands up
## under it, barrels up past his left shoulder.
func grab_z6() -> Array:
	notes["grab"] = 0.44
	notes["free"] = 1.30
	notes["leaves"] = 1.55
	notes["rack"] = lies(RACK_Z6)
	notes["hands"] = {"r": [[0.26, 0.0], [0.34, 1.0]], "l": [[0.32, 0.0], [0.40, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.30, 0.09], [0.46, 0.085], [0.80, -0.075], [1.10, -0.035], [1.6, 0.0]],
		"sinks": [[-0.1, 0.0], [0.30, 0.04], [0.45, 0.075], [0.66, 0.0], [0.80, 0.015], [1.02, 0.095], [1.45, 0.02], [1.9, 0.015]],
		"hips": [[-0.12, 0.0], [0.30, 6.0], [0.46, 6.0], [0.85, -4.0], [1.4, 0.0]],
		"twist": [[-0.1, 4.0], [0.30, 5.0], [0.46, 6.0], [0.82, -9.0], [1.15, -2.0], [1.6, -8.0]],
		"lean": [[-0.1, 5.0], [0.30, 9.0], [0.46, 7.0], [0.76, -11.0], [1.04, 4.0], [1.45, -4.0], [1.9, -4.0]],
		"tilt": [[0.0, 0.0], [0.46, 2.0], [0.85, -4.0], [1.4, -1.0]],
		"nod": [[0.0, -6.0], [0.35, -9.0], [0.6, -8.0], [1.0, 8.0], [1.4, 0.0]],
		"face": [[0.0, 0.0], [0.40, 4.0], [0.85, 6.0], [1.2, -4.0], [1.6, -32.0], [1.9, -35.0]],
	}
	var out := []
	var guns := []
	for j in int(1.9 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		# Up off its hooks first, slowly for the first moment, then to him.
		var lift := on([[0.42, 0.0], [0.62, 1.0], [0.86, 0.0]], t)
		var k := on([[0.47, 0.0], [1.02, 1.0]], t)
		var x := round_by(lies(RACK_Z6), carried(p, lies([Vector3(-0.26, 1.18, 0.30), Vector3(0.42, 0.90, 0.08), Vector3(-0.1, 0.15, -1.0)])),
			held(p, [Vector3(-0.21, -0.42, 0.145), Vector3(0.36, 0.88, 0.31), Vector3(-0.25, 0.3, -1.0)]), k)
		x.origin += Vector3(0.0, 0.06, -0.03) * lift
		x.origin.y -= 0.045 * on([[0.86, 0.0], [1.06, 1.0], [1.5, 0.0]], t)
		# (its long end lags behind the hands that carry it)
		x.basis = Basis(Vector3.RIGHT, deg_to_rad(on([[0.45, 0.0], [0.70, 7.0], [1.0, -4.0], [1.3, 0.0]], t))) * x.basis
		to_gun(p, stand, "R_", x, ON.z6, "grip", on([[0.0, 0.0], [0.32, 1.0]], t), on([[0.24, 0.0], [0.36, 1.0]], t), Vector3(-0.32, 1.02, 0.36), Vector3(-0.7, -0.7, -0.35))
		to_gun(p, stand, "L_", x, ON.z6, "other", on([[0.02, 0.0], [0.38, 1.0]], t), on([[0.30, 0.0], [0.41, 1.0]], t), Vector3(0.24, 1.22, 0.42), Vector3(0.75, -0.65, 0.0))
		guns.append(x)
		out.append(p)
	notes["gun"] = guns
	return out


## Two DC-17s, 1.5 s: one hand a pistol, his right a breath before his left,
## out and down past his hips, once round his fingers on the way ("spin"), and
## into their holsters ("away").
func grab_twin() -> Array:
	notes["grab"] = 0.29
	notes["grab_l"] = 0.33
	notes["spin"] = 0.40
	notes["away"] = 0.90
	notes["free"] = 1.12
	notes["leaves"] = 1.12
	notes["rack"] = lies(RACK_17)
	notes["rack_l"] = lies(over_there(RACK_17))
	notes["hands"] = {"r": [[0.23, 0.0], [0.29, 1.0], [1.08, 1.0], [1.24, 0.0]], "l": [[0.27, 0.0], [0.33, 1.0], [1.14, 1.0], [1.30, 0.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.27, 0.08], [0.31, 0.08], [0.62, -0.03], [1.1, 0.0]],
		"sinks": [[-0.1, 0.0], [0.27, 0.03], [0.55, 0.0], [0.95, 0.02], [1.3, 0.0]],
		"hips": [[-0.12, 0.0], [0.27, 5.0], [0.31, 5.0], [0.62, -3.0], [1.1, 0.0]],
		"twist": [[-0.1, 5.0], [0.26, 7.0], [0.34, 2.0], [0.62, -5.0], [0.95, 3.0], [1.3, -6.0], [1.5, -8.0]],
		"lean": [[-0.1, 5.0], [0.27, 10.0], [0.31, 10.0], [0.60, -5.0], [0.95, 3.0], [1.3, 0.0]],
		"nod": [[0.0, -2.0], [0.3, 0.0], [0.55, 4.0], [0.85, 15.0], [1.05, 13.0], [1.35, -1.0]],
		"face": [[0.0, 0.0], [0.34, 0.0], [0.65, -4.0], [0.9, -14.0], [1.05, -14.0], [1.4, -36.0]],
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
			var late := 0.0 if s == "R_" else 0.04
			var a := RACK_17 if s == "R_" else over_there(RACK_17)
			var thigh := spot_of(p, s + "Thigh") + Vector3(0.125 * me, 0.02, 0.0)
			var down := [thigh, Vector3(0.04 * me, -1.0, -0.06), Vector3(0.0, 0.0, 1.0)]
			# (off the pegs to beside his ribs, muzzles up and coming over
			# forward, then on down in one swing)
			var by := lies([Vector3(0.30 * me, 1.10, 0.34), Vector3(0.05 * me, 0.25, 1.0), Vector3(-0.2 * me, 1.0, -0.2)])
			var c := clampf((t - 0.28 - late) / 0.72, 0.0, 1.0)
			var k := lerpf(on([[0.0, 0.0], [1.0, 1.0]], c), c, 0.35)
			var x := round_by(lies(a), by, lies(down), k)
			var u := on([[0.0 + late * 0.5, 0.0], [0.28 + late, 1.0]], t)
			var leaves := on([[1.08 + late, 0.0], [1.40 + late, 1.0]], t)
			var q := p.duplicate()
			to_gun(p, stand, s, x, ON.dc17, "grip", u, on([[0.20 + late, 0.0], [0.29 + late, 1.0]], t), Vector3(0.27 * me, 1.12, 0.42), Vector3(0.65 * me, -0.7, -0.45), s == "L_")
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


## The RPS-6, 1.6 s: off its hooks by the grip, his left under the tube, and
## from 0.78 ("sling") up round his right side onto his back: his shoulders
## go with it, and shrug it into place. His hands are empty at the end: his
## carbine hangs beside it (go on with "shuttle/rack_grab" from "leaves").
func grab_rps6() -> Array:
	notes["grab"] = 0.31
	notes["sling"] = 0.80
	notes["free"] = 0.80
	notes["leaves"] = 1.42
	notes["rack"] = lies(RACK_RPS)
	notes["hands"] = {"r": [[0.24, 0.0], [0.31, 1.0]], "l": [[0.52, 0.0], [0.64, 1.0]]}
	var mv := {
		"into": [[-0.12, 0.0], [0.28, 0.08], [0.32, 0.08], [0.64, -0.05], [1.1, -0.02], [1.6, 0.0]],
		"sinks": [[-0.1, 0.0], [0.28, 0.035], [0.55, 0.0], [0.84, 0.045], [1.12, 0.01], [1.30, 0.03], [1.55, 0.0]],
		"hips": [[-0.12, 0.0], [0.28, 9.0], [0.32, 9.0], [0.66, -4.0], [1.05, -7.0], [1.5, 0.0]],
		"twist": [[-0.1, 6.0], [0.28, 20.0], [0.32, 20.0], [0.64, -8.0], [1.02, -24.0], [1.45, 4.0], [1.6, 5.0]],
		"lean": [[-0.1, 5.0], [0.28, 11.0], [0.32, 11.0], [0.60, -4.0], [0.86, 5.0], [1.15, 12.0], [1.5, 4.0]],
		"tilt": [[0.0, 0.0], [0.3, -3.0], [0.66, 2.0], [1.05, -7.0], [1.3, 3.0], [1.55, 0.0]],
		"nod": [[0.0, -2.0], [0.3, -2.0], [0.7, 6.0], [1.1, 6.0], [1.5, -2.0]],
		"face": [[0.0, -8.0], [0.34, -8.0], [0.7, -4.0], [1.05, -16.0], [1.4, 6.0], [1.6, 4.0]],
	}
	var out := []
	var guns := []
	for j in int(1.6 * FPS) + 1:
		var t := j / FPS
		var stand := pose_of(STAND, t)
		var p := _body(t, mv)
		var c := clampf((t - 0.30) / 0.60, 0.0, 1.0)
		var k := lerpf(on([[0.0, 0.0], [1.0, 1.0]], c), c, 0.3)
		var x := round_by(lies(RACK_RPS), carried(p, lies([Vector3(-0.24, 1.24, 0.36), Vector3(0.45, 0.88, 0.10), Vector3(0.6, -0.2, -0.75)])),
			held(p, [Vector3(-0.17, -0.27, 0.20), Vector3(0.72, 0.25, 0.42), Vector3(-0.3, 1.0, 0.0)]), k)
		x.origin += Vector3(0.0, 0.05, -0.02) * on([[0.29, 0.0], [0.40, 1.0], [0.64, 0.0]], t)
		var leaves := on([[0.95, 0.0], [1.3, 1.0]], t)
		var q := p.duplicate()
		to_gun(p, stand, "R_", x, ON.rps6, "grip", on([[0.0, 0.0], [0.29, 1.0]], t), on([[0.2, 0.0], [0.30, 1.0]], t), Vector3(-0.32, 1.12, 0.40), Vector3(-0.65, -0.75, -0.35))
		to_gun(p, stand, "L_", x, ON.rps6, "other", on([[0.24, 0.0], [0.62, 1.0]], t), on([[0.56, 0.0], [0.68, 1.0]], t), Vector3(0.20, 1.05, 0.42), Vector3(0.7, -0.75, 0.0))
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
