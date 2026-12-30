extends RefCounted
## How a B1 goes in the ranks, worked out from a few numbers instead of a man's
## clips: it marches with its blaster across its body or slung on its back, it
## jogs, it sits folded on the ground and comes up out of that. A foot that is
## down goes back exactly as fast as the droid goes ahead, so no foot slides.
## tools/bake_march.gd makes clips and pictures of it.
##
##   var m := Moves.new(rig)
##   m.pose("across", 0.3)      puts its bones there; m.gun: its blaster against its chest
##
## Everything here is in the rig's own space: metres, x to its left, y up, z ahead.
## A turn is how far a bone is from the way it stands at rest.

const VB := "ValveBiped.Bip01_"
const WALK := 1.46               ## metres a second
const WALK_SECS := 0.98          ## for two steps
const RUN := 3.4
const RUN_SECS := 0.68
const UP_SECS := 2.80            ## out of the fold till it stands
const LOOKS := 1.15              ## all heads turn and come back
const TAKES := 1.10              ## the blaster comes off its back
const SETS_OFF := 0.56           ## the first step

const CLIPS := {
	"across": WALK_SECS, "slung": WALK_SECS, "run": RUN_SECS, "wake": UP_SECS,
	"off": LOOKS + TAKES + SETS_OFF, "off_slung": LOOKS + SETS_OFF,
}

## v: metres a second, secs: two steps, down: how long a foot is on the ground
## (seconds), z0: how far ahead it comes down, heel: how far its toes are up
## then, push: how far its heel is up as it leaves (radians), rises: when that
## begins, meets: how much of the ground's speed it has as it comes down, by: the ankle on its way through the air [part of it, y, z].
const GAITS := {
	"walk": {"v": WALK, "secs": WALK_SECS, "down": 0.572, "z0": 0.350, "heel": 0.30, "slap": 0.085, "push": 0.88, "rises": 0.31,
		"by": [[0.30, 0.245, -0.215], [0.68, 0.215, 0.195]], "tip": [[0.30, 0.52], [0.68, -0.04]], "wide": 0.082},
	"run": {"v": RUN, "secs": RUN_SECS, "down": 0.210, "z0": 0.275, "heel": 0.06, "slap": 0.03, "push": 0.86, "rises": 0.070,
		"by": [[0.30, 0.465, -0.40], [0.62, 0.500, 0.16]], "tip": [[0.30, 1.05], [0.62, 0.42]], "wide": 0.070, "meets": 0.35},
}

const ANKLE := 0.12
const HEEL := Vector3(0, 0.12, 0.072)        # from the heel on the ground to the ankle
const BALL := Vector3(0, 0.081, -0.076)      # from the joint of the toes to the ankle
const TIP := Vector3(0, 0.039, -0.080)       # from the tip of its toes to their joint
const PALM := Vector3(0.082, -0.026, 0.0)    # from the wrist to the middle of the palm (DroidRig)
const GRIP := Vector3(0, -0.10, 0.01)        # on the E-5 (DroidRig)
const FORE := Vector3(0, -0.060, -0.235)

var sk: Skeleton3D
var gun := Transform3D.IDENTITY  ## against its chest (Spine4, metres)
var stretch := 0.0               ## how straight the straighter leg is (1 = as long as it gets)
var _x: Transform3D              # from the skeleton's space to the rig's
var _xq: Quaternion
var _rest: Array[Transform3D] = []
var _rel: Array[Transform3D] = []
var _up := PackedInt32Array()
var _g: Array[Transform3D] = []
var _turn := {}                  # bone -> its turn; the others go with the bone they hang from
var _at := Vector3.ZERO          # its hips
var _i := {}


func _init(rig: DroidRig) -> void:
	sk = rig._sk
	_x = rig.global_transform.affine_inverse() * sk.global_transform
	_xq = _x.basis.get_rotation_quaternion()
	for i in sk.get_bone_count():
		var r := _x * sk.get_bone_global_rest(i)
		_rest.append(Transform3D(r.basis.orthonormalized(), r.origin))
		_g.append(_rest[i])
		_up.append(sk.get_bone_parent(i))
		_rel.append(_rest[_up[i]].affine_inverse() * _rest[i] if _up[i] >= 0 else _rest[i])
		_i[sk.get_bone_name(i).trim_prefix(VB)] = i


# ================================================================ the clips

func pose(clip: String, t: float) -> void:
	match clip:
		"across", "slung":
			_march(t / WALK_SECS, clip == "slung")
		"run":
			_run(t / RUN_SECS)
		"wake":
			_wake(t)
		"off":
			_off(t, false)
		"off_slung":
			_off(t, true)
	_write()


## How far it has come in the clips it sets off in (metres).
func went(clip: String, t: float) -> float:
	var s := clampf((t - float(CLIPS[clip]) + SETS_OFF) / SETS_OFF, 0.0, 1.0)
	var far := _first()
	return WALK * SETS_OFF * (s * s * s - s * s) + far * (3.0 * s * s - 2.0 * s * s * s)


## ... till its left foot comes down for the first time: then it is in the march.
## (Its right foot has stayed where it stood.)
func _first() -> float:
	return WALK * WALK_SECS * 0.5 - float(GAITS.walk.z0) + STAND_Z


const STAND_Z := -0.005
const STAND_Y := 0.916


## Two steps on the march, u: 0 to 1, its left foot coming down at 0.
func _march(u: float, slung: bool, w := 1.0) -> void:
	_turn.clear()
	var a := TAU * u
	var b := 0.012 * cos(2.0 * (a - TAU * 0.29))
	_at = Vector3(0.014 * cos(a - TAU * 0.30), lerpf(STAND_Y, 0.874 + b, w), 0.030)
	_at.x *= w
	_put("Pelvis", _e(2.0, -4.5 * cos(a) * w, 1.6 * sin(a) * w))
	# (every foot that comes down goes through all of it once more, metal on metal)
	var clank := (_ring(u, WALK_SECS) + _ring(u + 0.5, WALK_SECS)) * w
	var side := cos(a - TAU * 0.27)
	_chest(_e((2.5 + 1.0 * cos(2.0 * (a - TAU * 0.10)) + 1.1 * clank) * w, 4.0 * cos(a - TAU * 0.02) * w, (-2.6 * side + 0.5 * clank * signf(side)) * w))
	_head(_e((3.0 * sin(2.0 * (a - TAU * 0.06)) + 1.5 * clank) * w, 0, 0), _e((1.0 - 1.2 * clank) * w, 1.2 * cos(a) * w, -0.8 * side * w))
	_solve()
	_feet("walk", u)
	if slung:
		gun = SLUNG
		gun.origin.y += 0.002 * clank
		_swings(a, w)
	else:
		gun = _across(a, clank, w)
		_holds("R", 1.0)
		_holds("L", 1.0)
	_solve()


func _run(u: float) -> void:
	_turn.clear()
	var a := TAU * u
	_at = Vector3(0.010 * cos(a - TAU * 0.16), 0.876 + 0.030 * cos(2.0 * (a - TAU * 0.42)), 0.022)
	_put("Pelvis", _e(9.0, -7.0 * cos(a - TAU * 0.02), 2.4 * sin(a + TAU * 0.05)))
	var clank := _ring(u, RUN_SECS) + _ring(u + 0.5, RUN_SECS)
	var side := cos(a - TAU * 0.18)
	_chest(_e(8.0 + 2.6 * cos(2.0 * (a - TAU * 0.14)), 7.5 * cos(a - TAU * 0.02), -3.4 * side))
	_head(_e(9.0 + 4.0 * sin(2.0 * (a - TAU * 0.05)), 0, 0), _e(2.0 - 1.6 * clank, 2.0 * cos(a), -1.0 * side))
	_solve()
	_feet("run", u)
	gun = _ported(a, clank)
	_holds("R", 1.0)
	_holds("L", 1.0)
	_solve()


## Folded on the ground, and out of it: its legs push it up, then its chest
## comes upright, then its head swings out and nods.
func _wake(t: float) -> void:
	_turn.clear()
	var legs := _servo(t, 0.12, 1.48)
	var back := _servo(t, 1.34, 1.86)
	var neck := _servo(t, 1.74, 2.18)
	var head := _servo(t, 1.80, 2.26)
	# (as it gets its power, a shiver goes through it; at every stop it rings a little)
	var jolt := 0.7 * _shake(t, 0.02) - 0.9 * _shake(t, 1.46) - 0.7 * _shake(t, 1.86)
	_at = Vector3(0, lerpf(0.215, STAND_Y, legs), lerpf(-0.165, 0.030, legs) - 0.030 * sin(PI * legs))
	_at.y -= 0.006 * _shake(t, 1.48)
	_put("Pelvis", _e(lerpf(-14.0, 2.0, legs) + 5.0 * sin(PI * legs), 0, 0))
	_chest(_e(lerpf(lerpf(13.0, 17.0, legs), 0.0, back) + 1.3 * jolt, 0, 0.4 * jolt))
	var chest := lerpf(lerpf(13.0, 17.0, legs), 0.0, back)
	_head(_e(lerpf(134.0, 0.0, neck) - 6.0 * _shake(t, 2.18), 0, 0), _e(lerpf(chest + 82.0 - 4.0 * legs, 0.0, head) + 9.0 * _shake(t, 2.26), 0, 0))
	_solve()
	_stands()
	gun = SLUNG
	_hangs(lerpf(0.0, 3.0, legs) - 7.0 * sin(PI * legs) - 2.0 * jolt, lerpf(12.0, 9.0, smoothstep(0.0, 0.5, legs)), lerpf(34.0, 11.0, smoothstep(0.0, 0.5, legs)))
	_solve()


## All heads turn, once, the same way; the blaster comes off its back; the left
## foot goes first.
func _off(t: float, slung: bool) -> void:
	var look := _servo(t, 0.06, 0.36) - _servo(t, 0.80, 1.12)
	var take := 1.0 if slung else clampf((t - LOOKS) / TAKES, 0.0, 1.0)
	var goes := t - (float(CLIPS["off_slung" if slung else "off"]) - SETS_OFF)
	if goes > 0.0:
		_sets_off(goes, slung)
		return
	_turn.clear()
	_at = Vector3(0, STAND_Y, 0.030)
	var reach := sin(PI * smoothstep(0.0, 0.62, take)) if not slung else 0.0
	_put("Pelvis", _e(2.0, 0, 0))
	_chest(_e(1.5 * reach, -9.0 * reach, 2.0 * reach))
	_head(_e(-2.0 * reach, 14.0 * look, 0), _e(1.0 * look + 2.0 * _shake(t, 0.36), 52.0 * look - 5.0 * _shake(t, 0.36) - 6.0 * reach, 0))
	_solve()
	_stands()
	if slung:
		gun = SLUNG
		_hangs(3.0, 9.0, 11.0)
	else:
		_takes(take)
	_solve()


## The first step: every part of it goes from how it stands into the march as
## that is when the left foot lands. Its feet stay where they are on the ground.
func _sets_off(t: float, slung: bool) -> void:
	var s := t / SETS_OFF
	var w := smoothstep(0.0, 1.0, s)
	var clip := "off_slung" if slung else "off"
	var here := went(clip, float(CLIPS[clip]) - SETS_OFF + t)
	_march((t - SETS_OFF) / WALK_SECS, slung, w)
	# (the right one is down all the while, at the end of its step)
	var walk: Dictionary = GAITS.walk
	var end := _down(walk, WALK_SECS * 0.5 + (t - SETS_OFF))
	var tip := maxf(0.0, float(end[2])) * w
	_foot("R", _on_toes(STAND_Z - here, tip), tip, _toes(tip), walk.wide)
	var from := Vector2(ANKLE, STAND_Z)
	var land := _down(walk, 0.0)
	var to := Vector2(float(land[0]), float(land[1]) + _first())
	var fly := smoothstep(0.10, 1.0, s)
	var z := lerpf(from.y, to.y, fly * 0.55 + 0.45 * clampf((s - 0.10) / 0.90, 0.0, 1.0) * fly)
	var y := lerpf(from.x, to.x, fly) + 0.115 * sin(PI * clampf((s - 0.08) / 0.92, 0.0, 1.0)) ** 1.2
	var tips := lerpf(0.0, float(land[2]), smoothstep(0.55, 1.0, s)) + 0.42 * sin(PI * smoothstep(0.02, 0.75, s))
	_foot("L", Vector2(y, z - here), tips, tips * 0.5 if tips > 0.0 else tips, walk.wide)
	_solve()


# ================================================================ legs

## Both feet of a gait. u: 0 to 1, the left one coming down at 0.
func _feet(gait: String, u: float) -> void:
	var p: Dictionary = GAITS[gait]
	stretch = 0.0
	for s: String in ["L", "R"]:
		var t := fposmod(u + (0.0 if s == "L" else 0.5), 1.0) * float(p.secs)
		var f := _down(p, t) if t < float(p.down) else _flies(p, (t - float(p.down)) / (float(p.secs) - float(p.down)))
		_foot(s, Vector2(f[0], f[1]), f[2], f[3], p.wide)


func _stands() -> void:
	stretch = 0.0
	for s: String in ["L", "R"]:
		_foot(s, Vector2(ANKLE, STAND_Z), 0.0, 0.0, GAITS.walk.wide)


## A foot that is on the ground for t seconds: [ankle y, z, how far its heel is
## up (its toes: below 0), how far its toes are]. It rolls over its heel, lies
## flat, and rolls over its toes.
func _down(p: Dictionary, t: float) -> Array:
	var z := float(p.z0) - float(p.v) * t
	var up := float(p.heel) * (1.0 - smoothstep(0.0, float(p.slap), t))
	if up > 0.0:
		var a := HEEL.rotated(Vector3.RIGHT, -up)
		return [a.y, z - HEEL.z + a.z, -up, -up]
	var tip := float(p.push) * pow(clampf((t - float(p.rises)) / (float(p.down) - float(p.rises)), 0.0, 1.0), 1.7)
	var at := _on_toes(z, tip)
	return [at.x, at.y, tip, _toes(tip)]


## Its toes stay flat until its heel is well up, then they go up as well.
static func _toes(tip: float) -> float:
	return maxf(0.0, tip - 0.42)


## Where its ankle is with its heel up by `tip`, over the tip of its toes.
func _on_toes(z: float, tip: float) -> Vector2:
	var a := TIP.rotated(Vector3.RIGHT, _toes(tip)) + BALL.rotated(Vector3.RIGHT, tip)
	return Vector2(a.y, z - BALL.z - TIP.z + a.z)


## ... and through the air, s: 0 to 1: it leaves and lands as fast as the ground.
func _flies(p: Dictionary, s: float) -> Array:
	var long := float(p.secs) - float(p.down)
	var e := 0.004
	var off0 := _down(p, float(p.down) - e)
	var off := _down(p, float(p.down) - 0.00001)
	var on := _down(p, 0.0)
	var on1 := _down(p, e)
	var keys := [[0.0, off[0], off[1], off[2]]]
	for i in (p.by as Array).size():
		keys.append([p.by[i][0], p.by[i][1], p.by[i][2], p.tip[i][1]])
	keys.append([1.0, on[0], on[1], on[2]])
	var out := [0.0, 0.0, 0.0, 0.0]
	for c in 3:
		var v0 := (float(off[c]) - float(off0[c])) / e * long
		var v1 := (float(on1[c]) - float(on[c])) / e * long
		if c == 1:
			v1 *= float(p.get("meets", 1.0))
		if c == 0:                       # (it comes down softly, its heel still goes on down a bit after)
			v1 = minf(v1, -0.10)
		out[c] = _through(keys, c + 1, v0, v1, s)
	out[3] = lerpf(float(off[3]), float(on[2]), smoothstep(0.0, 1.0, s))
	return out


## A curve through keys [when, ...] with those speeds at its ends.
static func _through(keys: Array, c: int, v0: float, v1: float, s: float) -> float:
	var n := keys.size()
	var k := 0
	while k < n - 2 and s > float(keys[k + 1][0]):
		k += 1
	var speed := func(i: int) -> float:
		if i == 0:
			return v0
		if i == n - 1:
			return v1
		return (float(keys[i + 1][c]) - float(keys[i - 1][c])) / (float(keys[i + 1][0]) - float(keys[i - 1][0]))
	var h := float(keys[k + 1][0]) - float(keys[k][0])
	var q := clampf((s - float(keys[k][0])) / h, 0.0, 1.0)
	var a := float(keys[k][c])
	var b := float(keys[k + 1][c])
	return (2.0 * q * q * q - 3.0 * q * q + 1.0) * a + (q * q * q - 2.0 * q * q + q) * h * float(speed.call(k)) + (3.0 * q * q - 2.0 * q * q * q) * b + (q * q * q - q * q) * h * float(speed.call(k + 1))


## One foot there (ankle y, z), its heel up by `tip`, its toes by `toe`.
func _foot(s: String, at: Vector2, tip: float, toe: float, wide: float) -> void:
	var k := 1.0 if s == "L" else -1.0
	var out := Quaternion(Vector3.UP, 0.10 * k)
	var hip := _g[_i[s + "_Thigh"]].origin
	var to := Vector3(wide * k + 0.010 * k, at.x, at.y)
	var a := _rest[_i[s + "_Thigh"]].origin.distance_to(_rest[_i[s + "_Calf"]].origin)
	var b := _rest[_i[s + "_Calf"]].origin.distance_to(_rest[_i[s + "_Foot"]].origin)
	stretch = maxf(stretch, hip.distance_to(to) / (a + b))
	_limb(s + "_Thigh", s + "_Calf", s + "_Foot", to, Vector3(0.16 * k, 0.25, 1.0), Vector3(0, 0, 1))
	_put(s + "_Foot", out * Quaternion(Vector3.RIGHT, tip))
	_put(s + "_Toe0", out * Quaternion(Vector3.RIGHT, toe))


# ================================================================ arms

## The blaster on its back beside its pack, muzzle up behind its right shoulder.
const SLUNG := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(-0.134, -0.075, -0.150))


## Across its body: the grip at its right side, the muzzle down to its left.
func _across(a: float, clank: float, w: float) -> Transform3D:
	var way := Vector3(0.80, -0.42 - 0.012 * clank * w, 0.30)
	var b := _facing(way, Vector3(0.10, 1.0, 0.18))
	b = Basis(Vector3.BACK, deg_to_rad(1.6 * cos(a - TAU * 0.33) * w)) * b
	var grip := Vector3(-0.150, -0.285, 0.265)
	grip += Vector3(0.004 * cos(a - TAU * 0.36), 0.006 * cos(2.0 * (a - TAU * 0.20)) - 0.005 * clank, 0.0) * w
	return Transform3D(b, grip - b * GRIP)


## ... and as it runs, a bit higher and closer.
func _ported(a: float, clank: float) -> Transform3D:
	var way := Vector3(0.82, -0.30, 0.30)
	var b := _facing(way, Vector3(0.10, 1.0, 0.10))
	b = Basis(Vector3.BACK, deg_to_rad(3.6 * cos(a - TAU * 0.25))) * b
	var grip := Vector3(-0.155, -0.265, 0.262)
	grip += Vector3(0.008 * cos(a - TAU * 0.3), 0.012 * cos(2.0 * (a - TAU * 0.24)) - 0.006 * clank, 0.0)
	return Transform3D(b, grip - b * GRIP)


## Off its back, t: 0 to 1: its right hand goes back for the grip, pulls it down
## and out, swings it round its side to the front; its left one catches the barrel.
func _takes(t: float) -> void:
	var side := Transform3D(_facing(Vector3(-0.28, 0.93, 0.20), Vector3(0.35, 0.10, 0.90)), Vector3.ZERO)
	side.origin = Vector3(-0.310, -0.300, -0.060) - side.basis * GRIP
	var front := Transform3D(_facing(Vector3(0.05, 0.62, 0.80), Vector3(0.15, 0.80, -0.55)), Vector3.ZERO)
	front.origin = Vector3(-0.285, -0.300, 0.200) - front.basis * GRIP
	var held := _across(0.0, 0.0, 0.0)
	var keys := [[0.0, SLUNG], [0.36, SLUNG], [0.55, side], [0.74, front], [1.0, held], [1.2, held]]
	gun = _along(keys, t)
	_hangs(3.0, 9.0, 11.0)
	_solve()
	var hung := _arms()
	_holds("R", 1.0)
	_solve()
	_mix(hung, "R", smoothstep(0.02, 0.36, t))
	_hangs_one("L", 3.0 + 22.0 * smoothstep(0.35, 0.8, t), 9.0, 11.0 + 45.0 * smoothstep(0.35, 0.85, t))
	_solve()
	hung = _arms()
	_holds("L", 1.0)
	_solve()
	_mix(hung, "L", smoothstep(0.62, 0.97, t))


static func _along(keys: Array, t: float) -> Transform3D:
	var k := 0
	while k < keys.size() - 2 and t > float(keys[k + 1][0]):
		k += 1
	var q := smoothstep(0.0, 1.0, clampf((t - float(keys[k][0])) / (float(keys[k + 1][0]) - float(keys[k][0])), 0.0, 1.0))
	return (keys[k][1] as Transform3D).interpolate_with(keys[k + 1][1], q)


## Both arms hanging, swinging against its legs.
func _swings(a: float, w: float) -> void:
	for s: String in ["L", "R"]:
		var k := -1.0 if s == "L" else 1.0
		var ahead := k * cos(a - TAU * 0.03)
		_hangs_one(s, 3.0 + (17.0 * ahead - 1.0) * w, 9.0 + 1.0 * w, 11.0 + (9.0 + 9.0 * k * cos(a - TAU * 0.10)) * w)


func _hangs(ahead: float, out: float, bend: float) -> void:
	_hangs_one("L", ahead, out, bend)
	_hangs_one("R", ahead, out, bend)


## ahead: degrees its upper arm is in front of straight down, out: off its side,
## bend: its elbow.
func _hangs_one(s: String, ahead: float, out: float, bend: float) -> void:
	var k := 1.0 if s == "L" else -1.0
	var tilt := Quaternion(Vector3.BACK, deg_to_rad(out) * k)
	var down := func(deg: float) -> Vector3:
		return tilt * (Quaternion(Vector3.RIGHT, -deg_to_rad(deg)) * Vector3.DOWN)
	var pole := tilt * (Quaternion(Vector3.RIGHT, -deg_to_rad(ahead)) * Vector3.FORWARD)
	_bone(s + "_UpperArm", s + "_Forearm", down.call(ahead), pole, Vector3.FORWARD)
	_bone(s + "_Forearm", s + "_Hand", down.call(ahead + bend), pole, Vector3.FORWARD)
	var x: Vector3 = down.call(ahead + bend + 4.0)
	var y := (Vector3(k, 0, 0.35)).normalized()
	_hand(s, _frame(x, y), [[20.0, 42.0, 58.0], [24.0, 50.0, 70.0]])


## A hand on the blaster, wherever that is now.
func _holds(s: String, _w: float) -> void:
	var chest := _g[_i["Spine4"]] * _rest[_i["Spine4"]].affine_inverse()
	var here := chest * Transform3D(Basis.IDENTITY, _rest[_i["Spine4"]].origin) * gun
	var b := here.basis
	if s == "R":
		var h := _frame(-b.z * 0.90 - b.y * 0.42, b.x)
		_limb_to("R", here * GRIP, h, chest.basis * Vector3(-1.0, -0.55, -0.50))
		_hand("R", h, [[18.0, 62.0, 70.0], [55.0, 130.0, 200.0]])
	else:
		var h := _frame(b.x * 0.90 + b.z * 0.30 + b.y * 0.12, -b.y)
		_limb_to("L", here * FORE, h, chest.basis * Vector3(1.0, -0.62, -0.30))
		_hand("L", h, [[42.0, 100.0, 165.0], [42.0, 100.0, 165.0]])


func _limb_to(s: String, palm: Vector3, h: Basis, pole: Vector3) -> void:
	_limb(s + "_UpperArm", s + "_Forearm", s + "_Hand", palm - h * PALM, pole, Vector3.FORWARD)


## A hand lies that way (x: along its fingers, y: out of its back) and its two
## long fingers are bent so far (degrees, joint by joint).
func _hand(s: String, h: Basis, bends: Array) -> void:
	var hand: int = _i[s + "_Hand"]
	var q := (h * _rest[hand].basis.inverse()).get_rotation_quaternion()
	_turn[hand] = q
	for f in 2:
		var names := ["Finger%d" % (f + 1), "Finger%d1" % (f + 1), "Finger%d2" % (f + 1), "Finger%d2_end" % (f + 1)].map(func(n: String) -> int: return _i[s + "_" + n])
		for j in 3:
			var a := deg_to_rad(float(bends[f][j]))
			var was := q * (_rest[names[j + 1]].origin - _rest[names[j]].origin).normalized()
			_turn[names[j]] = Quaternion(was, h * Vector3(cos(a), -sin(a), 0)) * q


# ================================================================ bones

static func _e(pitch: float, yaw: float, roll: float) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(yaw)) * Quaternion(Vector3.RIGHT, deg_to_rad(pitch)) * Quaternion(Vector3.BACK, deg_to_rad(roll))


func _put(bone: String, q: Quaternion) -> void:
	_turn[_i[bone]] = q


## Its chest turned so far, its back in between.
func _chest(q: Quaternion) -> void:
	var hips: Quaternion = _turn[_i["Pelvis"]]
	_put("Spine", hips.slerp(q, 0.30))
	_put("Spine1", hips.slerp(q, 0.68))
	_put("Spine2", q)
	_put("Spine4", q)


## neck: against its chest, head: against the world.
func _head(neck: Quaternion, head: Quaternion) -> void:
	_put("Neck1", (_turn[_i["Spine4"]] as Quaternion) * neck)
	_put("Head1", head)


static func _frame(x: Vector3, y: Vector3) -> Basis:
	var a := x.normalized()
	var b := (y - a * y.dot(a)).normalized()
	return Basis(a, b, a.cross(b))


## Its -z that way, as near to upright as `up` is.
static func _facing(way: Vector3, up: Vector3) -> Basis:
	return Basis.looking_at(way.normalized(), up)


## A bone points at `way` and its hollow side (`rest_pole` at rest) towards `pole`.
func _bone(bone: String, next: String, way: Vector3, pole: Vector3, rest_pole: Vector3) -> void:
	var was := _frame(_rest[_i[next]].origin - _rest[_i[bone]].origin, rest_pole)
	_turn[_i[bone]] = (_frame(way, pole) * was.inverse()).get_rotation_quaternion()


## Two bones that reach for a place, their joint towards `pole`.
func _limb(upper: String, lower: String, end: String, to: Vector3, pole: Vector3, rest_pole: Vector3) -> void:
	var from := _g[_i[upper]].origin
	var a := _rest[_i[upper]].origin.distance_to(_rest[_i[lower]].origin)
	var b := _rest[_i[lower]].origin.distance_to(_rest[_i[end]].origin)
	var way := (to - from).normalized()
	var far := clampf(from.distance_to(to), absf(a - b) * 1.05, (a + b) * 0.9985)
	var side := (pole - way * pole.dot(way)).normalized()
	var c := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var joint := from + way * (a * c) + side * (a * sqrt(1.0 - c * c))
	_bone(upper, lower, joint - from, side, rest_pole)
	_bone(lower, end, from + way * far - joint, side, rest_pole)


func _solve() -> void:
	for i in _g.size():
		var p := _up[i]
		var at := _g[p] * _rel[i].origin if p >= 0 else _at
		var b := Basis(_turn[i] as Quaternion) * _rest[i].basis if _turn.has(i) else (_g[p].basis * _rel[i].basis if p >= 0 else _rest[i].basis)
		_g[i] = Transform3D(b, at)


## How its arms are now, bone against bone.
func _arms() -> Dictionary:
	var out := {}
	for n: String in _i:
		if n.begins_with("L_") or n.begins_with("R_"):
			var i: int = _i[n]
			out[i] = (_g[_up[i]].basis.inverse() * _g[i].basis).get_rotation_quaternion()
	return out


## An arm part of the way from how it was then to how it is now.
func _mix(was: Dictionary, s: String, w: float) -> void:
	var now := _arms()
	for n: String in ["Clavicle", "UpperArm", "Forearm", "Hand", "Finger1", "Finger11", "Finger12", "Finger2", "Finger21", "Finger22", "Finger0", "Finger01", "Finger02"]:
		var i: int = _i[s + "_" + n]
		var b := _g[_up[i]].basis * Basis((was[i] as Quaternion).slerp(now[i], w))
		_g[i].basis = b
		_turn[i] = (b * _rest[i].basis.inverse()).get_rotation_quaternion()


## Onto the skeleton.
func _write() -> void:
	for i in _g.size():
		var p := _up[i]
		if p < 0:
			sk.set_bone_pose_position(i, _x.affine_inverse() * _g[i].origin)
			sk.set_bone_pose_rotation(i, (_xq.inverse() * _g[i].basis.get_rotation_quaternion()).normalized())
		else:
			sk.set_bone_pose_rotation(i, (_g[p].basis.inverse() * _g[i].basis).get_rotation_quaternion())


## Where a bone is now (the rig's space).
func bone(name_: String) -> Transform3D:
	return _g[_i[name_]]


## The blaster in the rig's space.
func gun_at() -> Transform3D:
	var chest := _g[_i["Spine4"]]
	return Transform3D(chest.basis * _rest[_i["Spine4"]].basis.inverse(), chest.origin) * gun


# ================================================================ time

## A motor from one place to another: it gets going at once, runs evenly and stops.
static func _servo(t: float, from: float, to: float) -> float:
	var s := clampf((t - from) / (to - from), 0.0, 1.0)
	var r := 0.28
	var top := 1.0 / (1.0 - r)
	if s < r:
		return 0.5 * top * s * s / r
	if s > 1.0 - r:
		return 1.0 - 0.5 * top * (1.0 - s) * (1.0 - s) / r
	return top * (s - 0.5 * r)


## What goes on ringing in it when something has come to a stop.
static func _shake(t: float, from: float) -> float:
	var s := t - from
	return 0.0 if s <= 0.0 else sin(s * 27.0) * exp(-s * 8.5)


## ... after each step. u: how much of a turn ago that was
static func _ring(u: float, secs: float) -> float:
	var s := fposmod(u, 1.0) * secs
	return sin(s * 30.0) * exp(-s * 11.0)
