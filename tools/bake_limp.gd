extends "res://tools/bake_walks.gd"
## How PTE Epsilon gets about on the leg the beam came down on (RunMate): short,
## even steps, a little less time on the left one and a small dip over it, his
## back and his head still. The pack's injured walk and run are no use for that:
## each step is a lunge, and his head goes down half a metre with it.
## Nothing of these is a recording but the way his back and shoulders hang. A
## boot that is down goes back under him exactly as fast as he goes, its heel
## comes up over the toes that stay where they are, and on its way through the
## air it starts and ends as fast as it was on the ground; the legs are set to
## reach them (two-bone IK), so that no foot slides.
## All of them begin with his left heel landing, so he can go over from any of
## them to the next at the same point of his step. assets/anims/limp.res; each
## has its speed (a man of 1.8 m), and when his right boot lands, in its metas.
##
##   godot --headless --path . res://tools/bake_limp.tscn
##
## speed     metres a second; steps: how many he takes in one
## duty      how much of a cycle (two steps) each boot is down
## limp      how much sooner the right one lands than half way, and is down the longer, of a cycle
## strike    degrees his toes are up as he lands; push: his heel, as it leaves
## lift      metres a boot goes up on its way; drag: how much of that the left one does
## under     metres his boot is behind his hips at the middle of its step
## drop      metres his hips are lower than he stands; bob: up and down; at: when they are lowest, of a step
## dip       metres more over the bad leg; over: degrees he leans out over it
## lean      degrees his back tips forward; tilt: his hips; head: how far he looks down
## the rest as in bake_walks.gd
const LIMP := {"duty": 0.60, "limp": 0.042, "strike": 11.0, "push": 32.0, "lift": 0.080, "drag": 0.60, "under": 0.070, "drop": 0.018, "bob": 0.010, "at": 0.06, "dip": 0.014, "over": 2.2,
	"lean": 7.0, "tilt": 2.0, "head": 5.0, "sway": 0.020, "twist": 2.4, "list": 1.4, "swing": 11.0, "mid": 2.0, "elbow": 26.0, "bend": 6.0, "out": 12.0}
const GOES := {
	"walk_50": {"speed": 0.50, "steps": 1.25, "duty": 0.66, "strike": 7.0, "push": 22.0, "lift": 0.055, "sway": 0.026, "swing": 6.0, "bob": 0.007},
	"walk_85": {"speed": 0.85, "steps": 1.62, "duty": 0.63, "strike": 9.0, "push": 27.0, "lift": 0.068, "sway": 0.023, "swing": 9.0, "bob": 0.009},
	"walk_130": {"speed": 1.30, "steps": 2.02},
	"walk_175": {"speed": 1.75, "steps": 2.38, "duty": 0.55, "strike": 11.0, "push": 34.0, "lift": 0.095, "sway": 0.015, "lean": 8.0, "swing": 15.0, "elbow": 32.0, "bend": 8.0, "bob": 0.011, "drop": 0.028},
	# (from here on both boots are off the ground for a moment, and his hips
	# are lowest with one right under him)
	"run_220": {"speed": 2.20, "steps": 2.72, "duty": 0.42, "limp": 0.034, "strike": 3.0, "push": 34.0, "lift": 0.140, "under": 0.085, "drop": 0.040, "bob": 0.013, "at": 0.34, "dip": 0.012, "sway": 0.010, "lean": 9.0, "tilt": 3.0, "swing": 18.0, "elbow": 48.0, "bend": 10.0, "mid": -4.0, "twist": 3.4},
	"run_270": {"speed": 2.70, "steps": 2.90, "duty": 0.37, "limp": 0.030, "strike": 2.0, "push": 37.0, "lift": 0.170, "under": 0.090, "drop": 0.044, "bob": 0.017, "at": 0.34, "dip": 0.012, "sway": 0.009, "lean": 10.0, "tilt": 4.0, "swing": 21.0, "elbow": 54.0, "bend": 11.0, "mid": -6.0, "twist": 3.8},
	"run_325": {"speed": 3.25, "steps": 3.02, "duty": 0.335, "limp": 0.027, "strike": 2.0, "push": 40.0, "lift": 0.200, "under": 0.095, "drop": 0.048, "bob": 0.020, "at": 0.34, "dip": 0.012, "sway": 0.008, "lean": 11.0, "tilt": 5.0, "swing": 24.0, "elbow": 58.0, "bend": 12.0, "mid": -8.0, "twist": 4.2},
	"run_380": {"speed": 3.80, "steps": 3.12, "duty": 0.305, "limp": 0.024, "strike": 2.0, "push": 42.0, "lift": 0.230, "under": 0.100, "drop": 0.052, "bob": 0.022, "at": 0.34, "dip": 0.012, "sway": 0.008, "lean": 12.0, "tilt": 6.0, "swing": 27.0, "elbow": 62.0, "bend": 13.0, "mid": -9.0, "twist": 4.6},
	# down under a low roof
	"walk_low_70": {"speed": 0.70, "steps": 1.50, "duty": 0.64, "strike": 5.0, "push": 24.0, "lift": 0.065, "drop": 0.290, "bob": 0.005, "lean": 41.0, "tilt": 18.0, "head": 10.0, "sway": 0.022, "swing": 5.0, "elbow": 50.0, "mid": 24.0, "under": 0.01},
	"walk_low_125": {"speed": 1.25, "steps": 1.98, "duty": 0.60, "strike": 6.0, "push": 28.0, "lift": 0.080, "drop": 0.290, "bob": 0.007, "lean": 42.0, "tilt": 19.0, "head": 10.0, "sway": 0.018, "swing": 8.0, "elbow": 50.0, "mid": 24.0, "under": 0.01},
	"walk_low_175": {"speed": 1.75, "steps": 2.35, "duty": 0.55, "strike": 5.0, "push": 32.0, "lift": 0.095, "drop": 0.290, "bob": 0.009, "lean": 43.0, "tilt": 20.0, "head": 10.0, "sway": 0.014, "swing": 10.0, "elbow": 52.0, "mid": 24.0, "under": 0.01},
}
## He stands on the good one, the other a little ahead of it, its knee loose.
const STANDS_FOR := 8.0          # seconds of it, round and round
const FINE := 60.0               # frames a second (at 30 a boot gives between two of them)

var _flat := {}                  # "L"/"R" -> [ankle, toe joint, heel] as he stands flat, his own space


func _ready() -> void:
	await _man()
	var g := _solve({})
	for S in ["L", "R"]:
		var ankle := _place(g, S + "_Foot")
		_flat[S] = [ankle, _place(g, S + "_Toe0"), Vector3(ankle.x, 0.0, ankle.z - 0.07)]
	var out := AnimationLibrary.new()
	for k in GOES:
		var w := LIMP.duplicate()
		w.merge(GOES[k], true)
		var a := _goes(w)
		a.set_meta("speed", float(w.speed))
		a.set_meta("right", 0.5 - float(w.limp))
		out.add_animation(k, a)
		print("LIMP %s  %.2f m/s  a step %.2f m" % [k, w.speed, float(w.speed) / float(w.steps)])
	out.add_animation("stand", _stands())
	print("saved assets/anims/limp.res err=%d" % ResourceSaver.save(out, "res://assets/anims/limp.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


## How his back, head and shoulders hang: the middle of a plain walk.
func _hangs() -> Dictionary:
	var clip := _clip("act/walk")
	var raw := []
	for f in 24:
		raw.append(_pose(clip, clip.length * f / 24.0))
	var mid := {}
	for bone in raw[0]:
		if bone != "pos":
			mid[bone] = _mean(raw.map(func(p): return p[bone]))
	mid.pos = raw[0].pos
	return mid


## How far the heel is up (degrees), x of the way through the time that boot is down.
static func _heel(x: float, strike: float, push: float) -> float:
	var up := maxf(0.0, (x - 0.46) / 0.54)
	return -strike * pow(maxf(0.0, 1.0 - x / 0.22), 2.0) + push * up * up * (1.4 - 0.4 * up)


## Where the ankle is while that boot is down: [ankle, degrees its heel is up].
func _down(S: String, x: float, w: Dictionary, hips: float) -> Array:
	var bad := S == "L"
	var secs := 2.0 / float(w.steps)
	var long := float(w.speed) * secs * (float(w.duty) + (-0.7 if bad else 0.7) * float(w.limp))
	var side := 1.0 if bad else -1.0
	var e: Array = _flat[S]
	var tip := _heel(x, float(w.strike) * (0.6 if bad else 1.0), float(w.push) * (0.86 if bad else 1.0))
	var round := _about(Vector3.UP, side * (5.0 + (5.0 if bad else 0.0)))
	var at := Vector3((e[0] as Vector3).x * 0.80 + (0.014 if bad else 0.0), (e[0] as Vector3).y, hips - float(w.under) + (0.5 - x) * long)
	# (its heel comes up over the toe joint, or its toes over the heel)
	var pin: Vector3 = round * ((e[1] if tip > 0.0 else e[2]) as Vector3 - e[0])
	return [at + pin - round * (_about(Vector3.RIGHT, tip) * ((e[1] if tip > 0.0 else e[2]) as Vector3 - e[0])), tip, round]


## ... and at any time: [ankle, the boot's turn, how far its toes bend].
func _boot(S: String, u: float, w: Dictionary, hips: float) -> Array:
	var bad := S == "L"
	var lasts := float(w.duty) + (-0.7 if bad else 0.7) * float(w.limp)
	var x := fposmod(u - (0.0 if bad else 0.5 - float(w.limp)), 1.0) / lasts
	if x <= 1.0:
		var e := _down(S, x, w, hips)
		return [e[0], (e[2] as Quaternion) * _about(Vector3.RIGHT, e[1]) * (_stood[S] as Quaternion), maxf(0.0, e[1])]
	var s := (x - 1.0) * lasts / (1.0 - lasts)
	const D := 0.002
	var a := _down(S, 1.0, w, hips)
	var a0 := _down(S, 1.0 - D, w, hips)
	var b := _down(S, 0.0, w, hips)
	var b1 := _down(S, D, w, hips)
	var k := (1.0 - lasts) / lasts / D
	var over := s * s * s * (s * (6.0 * s - 15.0) + 10.0)
	var off := s * pow(1.0 - s, 4.0)                  # (as fast as it was on the ground when it leaves)
	var on := -(1.0 - s) * pow(s, 4.0)                # (and when it lands)
	var at: Vector3 = (a[0] as Vector3).lerp(b[0], over) + ((a[0] as Vector3) - a0[0]) * k * off + ((b1[0] as Vector3) - b[0]) * k * on
	at.y += float(w.lift) * (float(w.drag) if bad else 1.0) * 28.94 * s * s * pow(1.0 - s, 3.0)
	at.x += 0.016 * sin(PI * s) * (1.0 if bad else 0.0)      # (a stiff leg goes a little round)
	var tip := lerpf(a[1], b[1], over) + (float(a[1]) - float(a0[1])) * k * off + (float(b1[1]) - float(b[1])) * k * on
	return [at, (a[2] as Quaternion) * _about(Vector3.RIGHT, tip) * (_stood[S] as Quaternion), maxf(0.0, a[1]) * (1.0 - smoothstep(0.0, 0.4, s))]


func _goes(w: Dictionary) -> Animation:
	var mid := _hangs()
	var g_mid := _solve(mid)
	var ways := {}
	for bone in ["Pelvis", "Spine", "Spine1", "Spine4", "Head1"]:
		ways[bone] = _way(g_mid, bone)
	var secs := 2.0 / float(w.steps)
	var n := roundi(secs * FINE)
	var at := _place(g_mid, "Pelvis")
	var lands := 0.5 - float(w.limp)
	var warp := (0.5 - lands) / pow(sin(PI * lands), 2.0)
	var top := _place(_solve({}), "Pelvis").y - float(w.drop) - at.y
	var frames := []
	var low := 0.0
	for round_i in 14:
		frames.clear()
		low = INF
		var short := 0.0
		for f in n:
			var t := float(f) / n
			var u := t + warp * pow(sin(PI * t), 2.0)            # (0 as the left one lands, 0.5 as the right one does)
			var bad := pow(0.5 + 0.5 * _wave(u, 0.2), 2.0)      # (on his bad leg)
			var p: Dictionary = mid.duplicate()
			var hip := Vector3(float(w.sway) * _wave(u, 0.25), top - float(w.bob) * _wave(u, float(w.at) * 0.5, 2.0) - float(w.dip) * bad, 0.004 * _wave(u, 0.2, 2.0))
			p.pos = (mid.pos as Vector3) + _xf.basis.inverse() * hip
			_face(p, "Pelvis", _about(Vector3.UP, -float(w.twist) * 0.9 * _wave(u)) * _about(Vector3.BACK, float(w.list) * _wave(u, 0.2)) * _about(Vector3.RIGHT, float(w.tilt)) * (ways.Pelvis as Quaternion))
			var chest := _about(Vector3.UP, float(w.twist) * _wave(u, 0.03)) * _about(Vector3.BACK, -float(w.list) * 0.4 * _wave(u, 0.24) - float(w.over) * bad) * _about(Vector3.RIGHT, float(w.lean) + 0.6 * _wave(u, float(w.at) * 0.5 + 0.06, 2.0))
			_face(p, "Spine", chest * (ways.Spine as Quaternion), 0.3)
			_face(p, "Spine1", chest * (ways.Spine1 as Quaternion), 0.6)
			_face(p, "Spine4", chest * (ways.Spine4 as Quaternion))
			_face(p, "Head1", _about(Vector3.UP, float(w.twist) * 0.15 * _wave(u, 0.06)) * _about(Vector3.RIGHT, float(w.head) + 0.4 * _wave(u, 0.3, 2.0)) * (ways.Head1 as Quaternion))
			_arms(p, w, u)
			for S in ["L", "R"]:
				short = maxf(short, _sets(p, S, _boot(S, t, w, at.z)))
				low = minf(low, _sole(_solve(p), S))
			frames.append(p)
		if short <= 0.0015:
			break
		top -= maxf(short, 0.003)
	print("   hips %.3f (%.3f standing), a boot at its lowest %.1f mm" % [at.y + top, _place(_solve({}), "Pelvis").y, low * 1000.0])
	return _bake(frames, secs)[0]


## One leg to a boot: how much too far away that is.
func _sets(p: Dictionary, S: String, e: Array) -> float:
	var far := _leg(p, S, e[0], e[1])
	p[S + "_Toe0"] = _sk.get_bone_rest(_i[S + "_Toe0"]).basis.get_rotation_quaternion()
	if float(e[2]) > 0.0:
		_turn(p, S + "_Toe0", _about((e[1] as Quaternion) * (_stood[S] as Quaternion).inverse() * Vector3.RIGHT, -float(e[2])))
	return far


## He breathes, and his weight is on the right one.
func _stands() -> Animation:
	var mid := _hangs()
	var g_mid := _solve(mid)
	var ways := {}
	for bone in ["Pelvis", "Spine", "Spine1", "Spine4", "Head1"]:
		ways[bone] = _way(g_mid, bone)
	var at := _place(g_mid, "Pelvis")
	var top := _place(_solve({}), "Pelvis").y - 0.020 - at.y
	var w := LIMP.duplicate()
	w.merge({"swing": 0.0, "mid": 5.0, "elbow": 24.0, "bend": 0.0, "out": 12.0}, true)
	var frames := []
	var n := roundi(STANDS_FOR * 15.0)
	for f in n:
		var u := float(f) / n
		var p: Dictionary = mid.duplicate()
		var breath := _wave(u, 0.1, 2.0)
		var hip := Vector3(-0.030 + 0.005 * _wave(u, 0.3), top + 0.0015 * breath, 0.005 * _wave(u, 0.55) - 0.01)
		p.pos = (mid.pos as Vector3) + _xf.basis.inverse() * hip
		_face(p, "Pelvis", _about(Vector3.UP, 3.0) * _about(Vector3.BACK, -2.2) * _about(Vector3.RIGHT, 2.0) * (ways.Pelvis as Quaternion))
		var chest := _about(Vector3.UP, 1.0 + 0.8 * _wave(u, 0.4)) * _about(Vector3.BACK, 1.6 + 0.3 * _wave(u, 0.35)) * _about(Vector3.RIGHT, 7.5 - 0.7 * breath)
		_face(p, "Spine", chest * (ways.Spine as Quaternion), 0.3)
		_face(p, "Spine1", chest * (ways.Spine1 as Quaternion), 0.6)
		_face(p, "Spine4", chest * (ways.Spine4 as Quaternion))
		_face(p, "Head1", _about(Vector3.RIGHT, 6.0 + 0.4 * _wave(u, 0.2, 2.0)) * (ways.Head1 as Quaternion))
		_arms(p, w, 0.0)
		for S in ["L", "R"]:
			var e: Array = _flat[S]
			var to := Vector3((e[0] as Vector3).x * (1.15 if S == "L" else 0.95), (e[0] as Vector3).y, at.z - 0.075 + (0.075 if S == "L" else -0.030))
			_sets(p, S, [to, _about(Vector3.UP, 15.0 if S == "L" else -8.0) * (_stood[S] as Quaternion), 0.0])
		frames.append(p)
	return _bake(frames, STANDS_FOR)[0]
