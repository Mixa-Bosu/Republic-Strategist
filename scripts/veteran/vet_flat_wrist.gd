extends RefCounted
## What a wrist can do and what it can't. A scene says where a palm goes and how
## the hand lies there; this turns it into something the arm of a living man
## gets to: his elbow comes up or in first, then his forearm rolls, then his
## wrist bends, none of them further than it goes. The palm stays on its place.

const ROLL := 74.0             ## degrees his hand rolls about his forearm, from how it hangs at rest
const BEND := 56.0             ## and bends at the wrist
const HELP := 48.0             ## how far his elbow goes round to save the wrist
const EASY := 0.94             ## of his arm's length he reaches freely; the rest comes slowly, or his elbow snaps straight
const PALM := 0.085            ## from his wrist to the middle of his palm

static var _rests := {}        ## rig -> side -> how far his palm at rest is rolled from facing his thigh


## `to`: [point, fingers, palm, grip, elbow (his own space), hook], as VetLiftMan
## and TrooperRig.lay_hand want it; back comes the same, as he can do it.
## `shoulder`: where that is as he's drawn, if it isn't where his clip has it.
static func within(rig: TrooperRig, s: String, to: Array, shoulder := Vector3.INF) -> Array:
	var a := rig.bone_pos(s + "_upper").distance_to(rig.bone_pos(s + "_fore"))
	var sh := shoulder if shoulder != Vector3.INF else rig.bone_pos(s + "_upper")
	var b := rig.bone_pos(s + "_fore").distance_to(rig.bone_pos(s + "_hand"))
	var me := rig.global_basis.orthonormalized()
	var fingers := (to[1] as Vector3).normalized()
	var palm: Vector3 = to[2]
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var hint: Vector3 = me * (to[4] if to.size() > 4 else Vector3(0.85 if s == "l" else -0.85, -0.45, -0.35))
	var side := 1.0 if s == "l" else -1.0
	var rest := _rest(rig, s)
	var f := fingers
	var p := palm
	var short := Vector3.ZERO
	for pass_i in 3:
		var d := (to[0] as Vector3) - f * PALM - sh
		var far := clampf(d.length(), absf(a - b) + 0.01, 9.0)
		var dir := d.normalized()
		var free := (a + b) * EASY
		if far > free:
			var rest_of_it := (a + b) * (1.0 - EASY)
			far = free + rest_of_it * (1.0 - exp(-(far - free) / rest_of_it))
			short = dir * (far - d.length())
		else:
			short = Vector3.ZERO
		var pole := (hint - dir * hint.dot(dir)).normalized()
		var ang := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
		var elbow := sh + (dir * cos(ang) + pole * sin(ang)) * a
		var fore := (sh + dir * far - elbow).normalized()
		# (facing his thigh, thumb ahead: the hand of an arm that just hangs)
		var in_ := ((elbow - sh).cross(fore) * side).normalized().rotated(fore, rest)
		var over := Quaternion(fore, fingers) if fore.dot(fingers) > -0.999 else Quaternion(in_, PI)
		var lies := over.inverse() * palm
		var roll := in_.signed_angle_to(lies - fore * lies.dot(fore), fore)
		if pass_i == 0:
			var more := roll - clampf(roll, -deg_to_rad(ROLL * 0.55), deg_to_rad(ROLL * 0.55))
			hint = pole.rotated(dir, _soft(more, deg_to_rad(HELP)))
			continue
		var bent := over.get_angle()
		f = (Quaternion(over.get_axis().normalized(), _soft(bent, deg_to_rad(BEND))) * fore).normalized() if bent > 0.001 else fore
		p = (Quaternion(fore, f) * in_.rotated(fore, _soft(roll, deg_to_rad(ROLL)))).normalized()
	var out := to.duplicate()
	out[0] = (to[0] as Vector3) + short
	out[1] = f
	out[2] = p
	if out.size() < 5:
		out.append(Vector3.ZERO)
	out[4] = me.inverse() * hint
	return out


## How far his palm is rolled about his forearm there (radians, 0 = as it hangs):
## past half a turn there's no hand that goes that way.
static func roll_at(rig: TrooperRig, s: String, to: Array) -> float:
	var a := rig.bone_pos(s + "_upper").distance_to(rig.bone_pos(s + "_fore"))
	var b := rig.bone_pos(s + "_fore").distance_to(rig.bone_pos(s + "_hand"))
	var sh := rig.bone_pos(s + "_upper")
	var fingers := (to[1] as Vector3).normalized()
	var palm: Vector3 = to[2]
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var d := (to[0] as Vector3) - fingers * PALM - sh
	var dir := d.normalized()
	var far := clampf(d.length(), absf(a - b) + 0.01, (a + b) * 0.99)
	var hint: Vector3 = rig.global_basis.orthonormalized() * (to[4] as Vector3)
	var pole := (hint - dir * hint.dot(dir)).normalized()
	var ang := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var elbow := sh + (dir * cos(ang) + pole * sin(ang)) * a
	var fore := (sh + dir * far - elbow).normalized()
	var in_ := ((elbow - sh).cross(fore) * (1.0 if s == "l" else -1.0)).normalized().rotated(fore, _rest(rig, s))
	var over := Quaternion(fore, fingers) if fore.dot(fingers) > -0.999 else Quaternion(in_, PI)
	var lies := over.inverse() * palm
	return in_.signed_angle_to(lies - fore * lies.dot(fore), fore)


## A hand on its way from one lie to another as its arm takes it there: his wrist
## goes across, his elbow swings, and in between his hand keeps to the forearm it
## sits on. `a`, `b`: [palm, fingers, palm's way, elbow (his own space), grip].
## `rolls` keeps which way round it rolls, from frame to frame.
static func between(rig: TrooperRig, s: String, a: Array, b: Array, e: float, off: Vector3, rolls: Array) -> Array:
	var bends := []
	var wrists := []
	for i in 2:
		var to: Array = [a, b][i]
		var f := (to[1] as Vector3).normalized()
		var w: Vector3 = (to[0] as Vector3) - f * PALM
		var own := _forearm(rig, s, w, to[3]).inverse()
		var bend := Quaternion(Vector3.RIGHT, own * f) if (own * f).x > -0.999 else Quaternion(Vector3.UP, PI)
		var lies := bend.inverse() * (own * (to[2] as Vector3))
		var roll := atan2(lies.z, lies.y)
		if rolls.size() <= i:
			rolls.append(roll)
		rolls[i] = float(rolls[i]) + wrapf(roll - float(rolls[i]), -PI, PI)
		bends.append(bend)
		wrists.append(w)
	var at := (wrists[0] as Vector3).lerp(wrists[1], e) + off
	var elbow := (a[3] as Vector3).lerp(b[3], e)
	var arm := _forearm(rig, s, at, elbow)
	var bent := (bends[0] as Quaternion).slerp(bends[1], e)
	var rolled := lerpf(rolls[0], rolls[1], e)
	var fingers := arm * (bent * Vector3.RIGHT)
	return [at + fingers * PALM, fingers, arm * (bent * Vector3(0, cos(rolled), sin(rolled))), elbow, lerpf(a[4], b[4], e)]


## His forearm with his wrist there: x along it, y where his palm looks when it hangs.
static func _forearm(rig: TrooperRig, s: String, wrist: Vector3, elbow_to: Vector3) -> Basis:
	var sh := rig.bone_pos(s + "_upper")
	var a := sh.distance_to(rig.bone_pos(s + "_fore"))
	var b := rig.bone_pos(s + "_fore").distance_to(rig.bone_pos(s + "_hand"))
	var d := wrist - sh
	var dir := d.normalized()
	var far := clampf(d.length(), absf(a - b) + 0.01, (a + b) * 0.99)
	var hint: Vector3 = rig.global_basis.orthonormalized() * elbow_to
	var pole := (hint - dir * hint.dot(dir)).normalized()
	var ang := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var elbow := sh + (dir * cos(ang) + pole * sin(ang)) * a
	var fore := (sh + dir * far - elbow).normalized()
	var in_ := ((elbow - sh).cross(fore) * (1.0 if s == "l" else -1.0)).normalized().rotated(fore, _rest(rig, s))
	return Basis(fore, in_, fore.cross(in_))


## x, but it comes up against `most` softly.
static func _soft(x: float, most: float) -> float:
	var free := most * 0.7
	if absf(x) <= free:
		return x
	return signf(x) * (most - (most - free) * exp(-(absf(x) - free) / (most - free)))


static func _rest(rig: TrooperRig, s: String) -> float:
	var key := "%d%s" % [rig.get_instance_id(), s]
	if _rests.has(key):
		return _rests[key]
	var sk := rig.skeleton()
	var at := func(i: int) -> Vector3: return rig._to_model * sk.get_bone_global_rest(i).origin
	var roll := 0.0
	if rig._fingers.has(s + "_mid1") and rig._fingers.has(s + "_index") and rig._fingers.has(s + "_pinky"):
		var side := 1.0 if s == "l" else -1.0
		var hand: Vector3 = at.call(rig._bone[s + "_hand"])
		var fore: Vector3 = (hand - at.call(rig._bone[s + "_fore"])).normalized()
		var arm: Vector3 = at.call(rig._bone[s + "_fore"]) - at.call(rig._bone[s + "_upper"])
		var fingers: Vector3 = (at.call(rig._fingers[s + "_mid1"]) - hand).normalized()
		var across: Vector3 = at.call(rig._fingers[s + "_index"]) - at.call(rig._fingers[s + "_pinky"])
		var palm := fingers.cross(across.normalized()) * side
		palm = Quaternion(fingers, fore) * palm
		var in_ := (arm.cross(Vector3.BACK) * side).normalized()
		in_ = (in_ - fore * in_.dot(fore)).normalized()
		roll = in_.signed_angle_to(palm - fore * palm.dot(fore), fore)
	_rests[key] = roll
	return roll
