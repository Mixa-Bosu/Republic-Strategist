class_name RidgeOver
extends RefCounted
## Over the top: how Rook gets out of the trench by a ladder of three rungs that
## ends at the edge. He takes hold, keeps low for a look, pushes himself up with
## his legs, his chest over the edge and his hands on the mud, gets a knee up
## there, then the other boot, and comes up out of a crouch as he walks on.
##
## All of it is marks: where his hips, boots, hands and one knee are at a time,
## and how he is bent. Boots, hands and knee that are on something stay there;
## his hips go over them. Metres from the foot of the ladder: d ahead (over the
## edge), up, and to his right. RidgeWalker has one of these while he is at it.

const VB := "ValveBiped.Bip01_"
const LONG := 4.45               ## seconds from the ladder to standing out there
const NEAR := 0.36               ## metres from where he stands for it that he may begin
const STANDS := -0.50            ## how far ahead of the ladder his hips are then
const ENDS := 1.56               ## and he, out there
const TAKES_GUN := 3.16          ## seconds until his rifle comes round off his back
const GRABS := 3.34               ## ... until his hand goes for it
const HAS_GUN := 3.90             ## ... and until he has it before him
const AFTER := "idle"            ## the clip he stands in then

const EDGE_HAND := 0.315         ## where his right hand has the edge, his left one the ladder
const RAIL := Vector3(0.0, 1.165, -0.272)
const KNEE_AT := 0.36            ## where he kneels on it
const KNEE_UP := 0.078           ## (a knee is as thick as that)

var man: RidgeWalker
var rig: TrooperRig
var t := -1.0                    ## seconds in it, -1: he is still on his way there
var waits := 0.0                 ## seconds he has been on his way there
var aside := 0.0                 ## ... and how much of it he goes away from the wall, round somebody
var foot := Vector3.ZERO         ## of the ladder
var fore := Vector3.FORWARD
var right := Vector3.RIGHT
var _hips: Array = []            # [t, d, up, right]
var _bent: Array = []            # [t, hips, chest, head: degrees forward]
var _round: Array = []           # [t, hips, chest, head: degrees round to his left, hips tipped to his left]
var _boots := {}                 # side -> [t, d, up, right (of the ball of it), heel up, toe out, how flat its tip lies]
var _hands := {}                 # side -> [t, d, up, right, fingers down, fingers in, palm turned in, grip]
var _soles := {}                 # side -> the ankle from the ball of the boot, standing
var _rests := {}                 # bone -> its turn as he stands, his own space
var _bones := {}
var _steps: Array = []           # [t, what is heard]
var _knee := Vector3.ZERO        # where his right one is put down
var _from := Vector3.ZERO        # where he stood as he began
var _v := Vector3.ZERO           # ... and how he was going
var _to := Vector3.ZERO
var now := {}                    ## what he looks like in this frame, for tests


func _init(m: RidgeWalker, l: Dictionary) -> void:
	man = m
	rig = m.rig
	foot = l.at
	fore = -(l.out as Vector3).normalized()
	right = fore.cross(Vector3.UP)
	var sk := rig._sk
	var up := rig._to_model.basis.orthonormalized().get_rotation_quaternion()
	for nm: String in ["Pelvis", "Spine", "Spine1", "Spine2", "Neck1", "Head1", "L_Clavicle", "R_Clavicle", "L_Thigh", "L_Calf", "L_Foot", "L_Toe0", "R_Thigh", "R_Calf", "R_Foot", "R_Toe0"]:
		var i := sk.find_bone(VB + nm)
		_bones[nm] = i
		_rests[nm] = up * sk.get_bone_global_rest(i).basis.get_rotation_quaternion()
	for s in ["l", "r"]:
		_soles[s] = _rest_at(s.to_upper() + "_Foot") - _rest_at(s.to_upper() + "_Toe0") * Vector3(1, 0, 1)


func _rest_at(nm: String) -> Vector3:
	return rig._to_model * rig._sk.get_bone_global_rest(_bones[nm]).origin


# ================================================================ the marks

func _ground(d: float, r := 0.0) -> float:
	var p := foot + fore * d + right * r
	return float(man.place.floor_at.call(Vector2(p.x, p.z))) - foot.y


func _world(d: float, up: float, r: float) -> Vector3:
	return foot + fore * d + right * r + Vector3.UP * up


func _mine(p: Vector3) -> Vector3:
	var o := p - foot
	return Vector3(o.dot(fore), o.y, o.dot(right))


## A boot flat on the ground there, on a slope as that is.
func _stood(at: float, d: float, r: float, heel := 0.0, out := 6.0) -> Array:
	var a := _ground(d - 0.13, r)
	var b := _ground(d + 0.05, r)
	return [at, d, _ground(d, r), r, heel - rad_to_deg(atan2(b - a, 0.18)), out, 1.0]


func _on_rung(at: float, n: int, r: float, heel := 0.0) -> Array:
	return [at, -0.030 - 0.03 * (n - 1), n * SoiKit.RUNG + 0.027, r, heel, 5.0, 1.0]


func _on_mud(at: float, d: float, r: float, grip := 0.22) -> Array:
	return [at, d, _ground(d, r) + 0.018, r, 12.0, 14.0, 0.0, grip]


## Where he stands to get hold of it.
func spot() -> Vector3:
	return _world(STANDS - 0.08, 0.0, 0.0)


func begin() -> void:
	t = 0.0
	_from = man.pos
	_v = man.vel
	var g := _ground(ENDS)
	_to = _world(ENDS, g, 0.0)
	var p := _mine(man.part("pelvis"))
	var k := _ground(KNEE_AT, 0.13) + KNEE_UP
	_knee = Vector3(KNEE_AT, k, 0.13)
	var m := _ground(0.8)
	_hips = [[0.0, p.x, p.y, p.z], [0.45, lerpf(p.x, STANDS, 0.72), 0.86, p.z * 0.3], [0.82, STANDS, 0.772, 0.0], [0.94, STANDS, 0.772, 0.0], [1.18, STANDS + 0.012, 0.822, -0.015], [1.34, STANDS + 0.008, 0.815, 0.012], [1.47, STANDS - 0.012, 0.745, 0.015],
		[1.71, -0.49, 1.00, 0.03], [1.92, -0.45, 1.25, 0.03], [2.08, -0.36, 1.46, 0.0], [2.22, -0.21, k + 0.365, -0.03], [2.44, 0.055, k + 0.33, 0.02], [2.60, 0.125, k + 0.355, 0.055], [2.80, 0.24, k + 0.41, 0.085], [3.00, 0.37, k + 0.43, 0.045],
		[3.16, 0.50, m + 0.42, -0.02], [3.36, 0.74, m + 0.61, -0.03], [3.58, 1.02, g + 0.86, 0.0], [3.84, 1.36, g + 0.85, 0.03], [4.10, ENDS + 0.04, g + 0.862, 0.01], [LONG, ENDS + 0.08, g + 0.881, 0.0]]
	_bent = [[0.0, 2.0, 5.0, 0.0], [0.45, 14.0, 26.0, 8.0], [0.80, 25.0, 49.0, 10.0], [1.36, 25.0, 50.0, 7.0], [1.50, 30.0, 58.0, 14.0], [1.70, 36.0, 66.0, 20.0], [1.92, 48.0, 78.0, 28.0], [2.08, 60.0, 88.0, 32.0], [2.22, 66.0, 92.0, 34.0],
		[2.44, 60.0, 84.0, 28.0], [2.62, 54.0, 78.0, 24.0], [3.00, 40.0, 60.0, 16.0], [3.16, 34.0, 54.0, 14.0], [3.36, 28.0, 48.0, 12.0], [3.58, 22.0, 42.0, 10.0], [3.86, 13.0, 28.0, 6.0], [4.15, 6.0, 13.0, 2.0], [LONG, 2.0, 6.0, 0.0]]
	_round = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.80, 2.0, 18.0, 0.0, -2.0], [0.98, 2.0, 18.0, 4.0, -2.0], [1.16, 2.0, 18.0, 24.0, -2.0], [1.36, 2.0, 14.0, -16.0, -2.0], [1.54, 2.0, 12.0, 0.0, -1.0], [1.92, -6.0, 6.0, 0.0, -4.0], [2.20, 4.0, -8.0, 0.0, 6.0],
		[2.44, 6.0, -6.0, 0.0, 6.0], [2.62, 2.0, 4.0, 0.0, -4.0], [2.84, -4.0, 2.0, 0.0, -14.0], [3.04, -10.0, -4.0, 0.0, -5.0], [3.58, 7.0, -4.0, 0.0, 2.0], [4.00, -4.0, 0.0, 0.0, -1.0], [LONG, 0.0, 0.0, 0.0, 0.0]]
	_marks_boots()
	_marks_hands()
	_steps = [[0.36, "mud"], [0.78, "rung"], [0.86, "hand"], [1.52, "push"], [1.90, "rung"], [2.12, "hand"], [2.44, "knee"], [3.08, "mud"], [3.14, "push"], [3.64, "mud"], [4.04, "mud"]]


## A boot as it is in the world, as a mark: [d, up, right (of its ball), heel up, toe out, tip flat].
func _as_mark(s: String, x: Transform3D) -> Array:
	var d := x.basis.get_rotation_quaternion() * (_rests[s.to_upper() + "_Foot"] as Quaternion).inverse()
	var toes := d * Vector3.BACK
	var p := _mine(x.origin - d * (_soles[s] as Vector3))
	var out := rad_to_deg(atan2(toes.dot(right), toes.dot(fore))) * (1.0 if s == "r" else -1.0)
	return [p.x, p.y, p.z, rad_to_deg(asin(clampf(-toes.y, -1.0, 1.0))), out, 1.0]


func _marks_boots() -> void:
	var m := _ground(0.8)
	var soles: Treads = rig.body.boots
	var l := _as_mark("l", soles.seen.l)
	var r := _as_mark("r", soles.seen.r)
	# (the last two where his clip has them, out there)
	var ends := {}
	var x := Transform3D(Basis(Vector3.UP, atan2(fore.x, fore.z)), _to)
	var feet := soles._stand(AFTER)
	for s: String in feet:
		var f: Transform3D = x * (feet[s] as Transform3D)
		ends[s] = _as_mark(s, Transform3D(f.basis.orthonormalized(), f.origin))
	_boots.l = [[0.0] + l, [0.06] + l, [0.20, lerpf(l[0], -0.40, 0.45), 0.09, lerpf(l[2], -0.10, 0.45), 14.0, 6.0, 0.0], _stood(0.36, -0.40, -0.10), _stood(1.36, -0.40, -0.10), _stood(1.54, -0.40, -0.10, 14.0),
		[1.64, -0.48, 0.26, -0.11, 48.0, 6.0, 0.0], [1.77, -0.40, 0.66, -0.12, 36.0, 6.0, 0.0], _on_rung(1.90, 2, -0.10, -6.0), _on_rung(2.14, 2, -0.10, 0.0), _on_rung(2.28, 2, -0.10, 40.0),
		[2.42, -0.27, 0.74, -0.10, 72.0, 6.0, 0.0], [2.55, -0.31, 0.97, -0.10, 84.0, 6.0, 0.0], [2.68, -0.24, 1.17, -0.13, 82.0, 6.0, 0.0], [2.80, 0.01, 1.285, -0.21, 62.0, 7.0, 0.0], [2.91, 0.35, _ground(0.35) + 0.15, -0.23, 34.0, 7.0, 0.0], [3.01, 0.64, _ground(0.64) + 0.055, -0.17, 12.0, 6.0, 0.0], _stood(3.10, 0.78, -0.13), _stood(3.34, 0.78, -0.13, 6.0), _stood(3.64, 0.78, -0.13, 42.0),
		[3.80, 1.18, _ground(1.18) + 0.09, -0.09, 34.0, 6.0, 0.0], [4.06] + ends.l, [LONG] + ends.l]
	_boots.r = [[0.0] + r, [0.28] + r, [0.45, lerpf(r[0], -0.20, 0.40), 0.16, lerpf(r[2], 0.10, 0.45), 30.0, 5.0, 0.0], [0.62, -0.16, 0.44, 0.10, 12.0, 5.0, 0.0], _on_rung(0.78, 1, 0.095, -6.0), _on_rung(1.50, 1, 0.095, -2.0), _on_rung(1.78, 1, 0.095, 12.0), _on_rung(1.92, 1, 0.095, 42.0),
		[2.07, -0.26, 0.66, 0.12, 62.0, 5.0, 0.0], [2.21, -0.314, 1.00, 0.14, 78.0, 4.0, 0.0], [2.33, -0.19, 1.085, 0.13, 78.0, 3.0, 0.0], [2.44, -0.105, _knee.y - 0.10, 0.13, 76.0, 3.0, 0.0], [3.04, -0.105, _knee.y - 0.10, 0.13, 76.0, 3.0, 0.0],
		[3.18, -0.02, _knee.y + 0.05, 0.14, 72.0, 4.0, 0.0], [3.32, 0.36, _ground(0.36) + 0.20, 0.14, 58.0, 4.0, 0.0], [3.45, 0.88, m + 0.10, 0.13, 34.0, 5.0, 0.0], [3.55, lerpf(0.88, ends.r[0], 0.72), lerpf(m + 0.10, ends.r[1], 0.55), 0.12, 14.0, 5.0, 0.0], [3.66] + ends.r, [LONG] + ends.r]


func _marks_hands() -> void:
	_hands.r = [[0.30, -0.28, 1.16, 0.26, 20.0, 0.0, 40.0, 0.4], [0.62, 0.08, 1.36, 0.27, 8.0, 8.0, 10.0, 0.15], _on_mud(0.86, EDGE_HAND, 0.27), _on_mud(2.22, EDGE_HAND, 0.27), [2.35, 0.50, _ground(0.5) + 0.12, 0.29, 14.0, 10.0, 10.0, 0.3],
		_on_mud(2.48, 0.62, 0.28), _on_mud(2.86, 0.62, 0.28), [3.10, 0.66, _ground(0.6) + 0.20, 0.29, 50.0, 4.0, 50.0, 0.4]]
	_hands.l = [[0.22, -0.30, 1.10, -0.29, 10.0, 0.0, 90.0, 0.3], [0.52, -0.10, 1.26, -0.31, 0.0, 0.0, 90.0, 0.25], [0.74, RAIL.x, RAIL.y, RAIL.z, 0.0, 0.0, 90.0, 0.92], [1.84, RAIL.x, RAIL.y, RAIL.z, 0.0, 0.0, 90.0, 0.92], [1.98, 0.24, 1.38, -0.30, 10.0, 8.0, 30.0, 0.15],
		_on_mud(2.13, 0.54, -0.33), _on_mud(2.66, 0.54, -0.33), [2.90, 0.64, _ground(0.62) + 0.24, -0.35, 40.0, 14.0, 30.0, 0.35]]


# ================================================================ a frame

## How high his hips have come since he had hold of it.
func risen() -> float:
	return maxf(0.0, _on(_hips, t, 2) - 0.80) if t > 1.0 else 0.0


func step(dt: float) -> bool:
	if t < 0.0:
		return false
	var was := t
	t += dt
	if was <= 0.22 and t > 0.22:
		man.reach("l", _hand.bind("l"), 0.46)
	if was <= 0.30 and t > 0.30:
		man.reach("r", _hand.bind("r"), 0.46)
	# (off they go to where his rifle is held, and that comes there as they do)
	if was <= HAS_GUN - 0.22 and t > HAS_GUN - 0.22:
		man.let_hand("l", 0.36)
	if was <= HAS_GUN and t > HAS_GUN:
		man.let_hand("r", 0.2)
	if t > TAKES_GUN and rig.hold != null:
		for s in ["l", "r"]:
			rig.hold.own[s] = 1.0 + dt * 3.6
	if was <= TAKES_GUN and t > TAKES_GUN:
		man._slung_to = 0.0
	if not rig.on_back and rig.across > 0.0:
		# (with the weight it has, and it doesn't slam into his hands)
		rig.across += dt / TrooperRig.BACK_OUT * (0.25 + 0.30 * (1.0 - smoothstep(0.0, 0.30, rig.across)))
	for e: Array in _steps:
		if was <= float(e[0]) and t > float(e[0]):
			_sounds(e[1])
	return t >= LONG


func _sounds(what: String) -> void:
	var at := man.pos
	match what:
		"mud":
			if man.on_step.is_valid():
				man.on_step.call(at, 1.4)
		"rung":
			Sfx.play_from("step_crew", man.place, at, -15.0, 0.1, 0.8)
		"hand":
			Sfx.play_from("step_ground", man.place, at, -24.0, 0.12, 1.3)
			Sfx.play_from("job_cloth", man.place, at, -20.0, 0.1)
		"push":
			Sfx.play_from("armour_move", man.place, at, -16.0, 0.12, 0.95)
		"knee":
			Sfx.play_from("step_ground", man.place, at, -14.0, 0.1, 0.72)
			Sfx.play_from("armour_move", man.place, at, -14.0, 0.12, 0.85)


## Where he is as far as anybody else is concerned: under his hips, and up on
## the ground by the time he's over the edge.
func at() -> Vector3:
	var u := TrooperRig.ease(t, 0.0, 0.8)
	var comes := _from + _v * (minf(t, 0.5) - minf(t, 0.5) * minf(t, 0.5))
	var d := _on(_hips, t) - 0.08
	var r := _on(_hips, t, 3)
	var p := _world(d, 0.0, r).lerp(_to, TrooperRig.ease(t, LONG - 0.5, LONG))
	p = comes.lerp(p, u)
	# (as high as what is under him, for whatever keeps itself off the ground)
	p.y = lerpf(_from.y, lerpf(foot.y + _ground(maxf(d, 0.4)), _to.y, TrooperRig.ease(t, LONG - 0.7, LONG)), TrooperRig.ease(t, 1.5, 2.9))
	return p


## How much of him is all this, and not the clip he stands in.
func _w() -> float:
	return TrooperRig.ease(t, 0.0, 0.5) * (1.0 - TrooperRig.ease(t, LONG - 0.75, LONG))


func _hand(s: String) -> Array:
	var line: Array = _hands[s]
	var k := 1.0 if s == "r" else -1.0
	var p := _world(_on(line, t), _on(line, t, 2), _on(line, t, 3))
	var down := deg_to_rad(_on(line, t, 4))
	var in_ := deg_to_rad(_on(line, t, 5))
	var roll := deg_to_rad(_on(line, t, 6))
	var ahead := (fore * cos(in_) - right * k * sin(in_)).normalized()
	var fingers := ahead * cos(down) + Vector3.DOWN * sin(down)
	var palm := (Vector3.DOWN * cos(down) - ahead * sin(down)) * cos(roll) + (-right * k) * sin(roll)
	# (on the rail his arm hangs from it; on the mud his elbows are out)
	var rail := smoothstep(20.0, 70.0, rad_to_deg(roll))
	var elbow := (right * k * 0.75 + Vector3.UP * 0.15 - fore * 0.6).lerp(right * k * 0.55 + Vector3.DOWN * 0.75 - fore * 0.35, rail)
	var out := [p, fingers.normalized(), palm.normalized(), _on(line, t, 7), elbow.normalized()]
	out = VetFloorMan._between(out, _waits(s), TrooperRig.ease(t, 2.92, 3.20) if s == "r" else TrooperRig.ease(t, 2.74, 3.10))
	if s == "r" and _gun_grip.size() > 0:
		out = VetFloorMan._between(out, _gun_grip, _has_it())
	return out


## Off the mud, and ready for his rifle: his right hand by his hip, his left one ahead of him.
func _waits(s: String) -> Array:
	var from := man.part(s + "_upper")
	if s == "r":
		return [from + fore * 0.02 + Vector3.DOWN * 0.47 + right * 0.07, (Vector3.DOWN * 0.9 + fore * 0.4).normalized(), (-right * 0.9 - fore * 0.25).normalized(), 0.35, (-fore * 0.85 + right * 0.5 + Vector3.DOWN * 0.2).normalized()]
	return [from + fore * 0.30 + Vector3.DOWN * 0.34 + right * 0.06, (fore * 0.8 + right * 0.5 + Vector3.DOWN * 0.15).normalized(), (right * 0.6 + Vector3.DOWN * 0.6 - fore * 0.2).normalized(), 0.35, (-right * 0.6 - fore * 0.4 + Vector3.DOWN * 0.7).normalized()]


var _gun_grip: Array = []        # his right hand on his rifle, wherever that is by now

func _has_it() -> float:
	return TrooperRig.ease(t, GRABS, GRABS + 0.25)


## Where his hand is on the grip of it, as it is about to come round.
func _finds_gun(dt: float) -> void:
	if not rig._in_hand.has("r") or t < TAKES_GUN:
		return
	var was := rig.across
	rig.across = move_toward(was, 1.0 if rig.on_back else 0.0, dt / (TrooperRig.BACK_IN if rig.on_back else TrooperRig.BACK_OUT))
	# (not up between his shoulders: he has it as it comes past his hip)
	rig.across = minf(rig.across, 0.50)
	var h := rig.global_transform * rig._round_back() * (rig._in_hand.r as Transform3D)
	rig.across = was
	var b := h.basis.orthonormalized()
	var sk := rig._sk
	var mid := sk.get_bone_rest(rig._fingers.r_mid1).origin
	var k := (sk.get_bone_rest(rig._fingers.r_index).origin - sk.get_bone_rest(rig._fingers.r_pinky).origin).normalized()
	var f := (mid - k * mid.dot(k)).normalized()
	var long := sk.global_transform.basis.get_scale().x
	_gun_grip = [h.origin + b * (rig._palm_local("r") * long), b * mid.normalized(), b * -f.cross(k), 0.92, (right * 0.75 - fore * 0.65 + Vector3.DOWN * 0.2).normalized()]


## Degrees forward, round to his left, and over to his left.
static func _by(nod: float, to_left := 0.0, tilt := 0.0) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(to_left)) * Quaternion(Vector3.RIGHT, deg_to_rad(nod)) * Quaternion(Vector3.BACK, deg_to_rad(-tilt))


## His whole body, once his clip has run (his hands come after it).
func pose(sk: Skeleton3D) -> void:
	if t < 0.0:
		return
	var w := _w()
	var g := sk.global_transform
	var inv := g.affine_inverse()
	var out := g.basis.orthonormalized().get_rotation_quaternion().inverse()
	var me := Quaternion(Vector3.UP, man.yaw)
	# How the clip has him.
	var clip := {}
	for nm: String in _bones:
		var x := sk.get_bone_global_pose(_bones[nm])
		clip[nm] = [g * x.origin, (g.basis.orthonormalized() * x.basis.orthonormalized()).get_rotation_quaternion()]
	var set_ := func(nm: String, q: Quaternion, much: float) -> void:
		BodyLayer._set_global(sk, _bones[nm], out * (clip[nm][1] as Quaternion).slerp(q, much))
	# His hips, his back and his head.
	var hips := _world(_on(_hips, t), _on(_hips, t, 2), _on(_hips, t, 3))
	var a := [_on(_bent, t, 1), _on(_bent, t, 2), _on(_bent, t, 3)]
	var o := [_on(_round, t, 1), _on(_round, t, 2), _on(_round, t, 3)]
	var tip := _on(_round, t, 4)
	set_.call("Pelvis", me * _by(a[0], o[0], tip) * (_rests.Pelvis as Quaternion), w)
	var kneels := TrooperRig.ease(t, 2.24, 2.44) * (1.0 - TrooperRig.ease(t, 3.00, 3.16))
	var on_it := TrooperRig.ease(t, 2.38, 2.50) * (1.0 - TrooperRig.ease(t, 2.96, 3.06))
	sk.set_bone_pose_position(_bones.Pelvis, inv * (clip.Pelvis[0] as Vector3).lerp(hips, w))
	if on_it > 0.0:
		# (his hips go round that knee, as far from it as his thigh is long)
		var k := _world(_knee.x, _knee.y, _knee.z)
		var h := g * sk.get_bone_global_pose(_bones.R_Thigh).origin
		var flat := Vector2(h.x - k.x, h.z - k.z).length()
		var long := (_rest_at("R_Thigh") - _rest_at("R_Calf")).length()
		var by := k.y + sqrt(maxf(0.0, long * long - flat * flat)) - h.y
		now.knee_off = by
		hips.y += by * on_it
		sk.set_bone_pose_position(_bones.Pelvis, inv * (clip.Pelvis[0] as Vector3).lerp(hips, w))
	for e: Array in [["Spine", 0.30], ["Spine1", 0.65], ["Spine2", 1.0]]:
		set_.call(e[0], me * _by(lerpf(a[0], a[1], e[1]), lerpf(o[0], o[1], e[1]), tip * (1.0 - float(e[1]))) * (_rests[e[0]] as Quaternion), w)
	for e: Array in [["Neck1", 0.45], ["Head1", 1.0]]:
		set_.call(e[0], me * _by(lerpf(a[1], a[2], e[1]), lerpf(o[1], o[2], e[1])) * (_rests[e[0]] as Quaternion), w)
	for s: String in ["l", "r"]:
		_leg(sk, s, clip, me, out, w, kneels if s == "r" else 0.0)
	var was: Variant = _gun_grip[0] if _gun_grip.size() > 0 else null
	_finds_gun(rig.body.dt)
	# (his hand was told where that was a frame ago: it's quick)
	if was is Vector3 and rig.body.hands.has("r"):
		rig.body.hands.r[0] += ((_gun_grip[0] as Vector3) - (was as Vector3)) * _has_it()


func _leg(sk: Skeleton3D, s: String, clip: Dictionary, me: Quaternion, out: Quaternion, w: float, kneels: float) -> void:
	var k := s.to_upper() + "_"
	var g := sk.global_transform
	var line: Array = _boots[s]
	var side := 1.0 if s == "l" else -1.0          # (his own x is to his left)
	var toe_out := deg_to_rad(_on(line, t, 5)) * side
	var heel := deg_to_rad(_on(line, t, 4))
	var stands := Quaternion(Vector3.UP, atan2(fore.x, fore.z) + toe_out)
	var lies := stands * Quaternion(Vector3.RIGHT, heel)
	var ball := _world(_on(line, t), _on(line, t, 2), _on(line, t, 3))
	var ankle := ball + lies * (_soles[s] as Vector3)
	var hip := g * sk.get_bone_global_pose(_bones[k + "Thigh"]).origin
	var d0 := _rest_at(k + "Calf") - _rest_at(k + "Thigh")
	var d1 := _rest_at(k + "Foot") - _rest_at(k + "Calf")
	var a := d0.length()
	var b := d1.length()
	var way := ankle - hip
	var far := clampf(way.length(), absf(a - b) + 0.05, (a + b) * 0.997)
	now[s + "_leg"] = way.length() / (a + b)
	way = way.normalized()
	# Which way his knee goes: ahead, a little out; or where the clip has it.
	var ahead := me * _by(0.0, _on(_round, t, 1) + side * _on(KNEES[s], t)) * Vector3.BACK
	var pole := (ahead - way * ahead.dot(way)).normalized()
	var ck: Vector3 = (clip[k + "Calf"][0] as Vector3) - (clip[k + "Thigh"][0] as Vector3)
	var cw: Vector3 = ((clip[k + "Foot"][0] as Vector3) - (clip[k + "Thigh"][0] as Vector3)).normalized()
	var cp := ck - cw * ck.dot(cw)
	if cp.length() > 0.01:
		cp = cp.normalized()
		pole = cp.lerp(pole, w)
		pole = (pole - way * pole.dot(way)).normalized()
	var bend := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var thigh := way * cos(bend) + pole * sin(bend)
	if kneels > 0.0:
		thigh = thigh.slerp((_world(_knee.x, _knee.y, _knee.z) - hip).normalized(), kneels)
	var knee := hip + thigh * a
	var shin := (hip + way * far - knee).normalized()
	now[s + "_knee"] = knee
	now[s + "_ankle"] = knee + shin * b
	now[s + "_ball"] = ball
	now[s + "_tip"] = ball + stands * Quaternion(Vector3.RIGHT, heel - _on(line, t, 6) * clampf(heel, 0.0, 0.7) * 0.8) * Vector3(0, 0, 0.07)
	# Each bone along there, its hinge across the bend. (As the clip has it rolled, where that has him.)
	var hinge := pole.cross(way).normalized()
	var turned := _along(me * d0.normalized(), thigh) * me
	turned = _roll(turned, thigh, hinge)
	var q := turned * (_rests[k + "Thigh"] as Quaternion)
	var qc := _along(ck.normalized(), thigh) * (clip[k + "Thigh"][1] as Quaternion)
	BodyLayer._set_global(sk, _bones[k + "Thigh"], out * qc.slerp(q, w))
	var low := _along(turned * d1.normalized(), shin) * turned
	q = low * (_rests[k + "Calf"] as Quaternion)
	qc = _along(((clip[k + "Foot"][0] as Vector3) - (clip[k + "Calf"][0] as Vector3)).normalized(), shin) * (clip[k + "Calf"][1] as Quaternion)
	BodyLayer._set_global(sk, _bones[k + "Calf"], out * qc.slerp(q, w))
	BodyLayer._set_global(sk, _bones[k + "Foot"], out * (clip[k + "Foot"][1] as Quaternion).slerp(lies * (_rests[k + "Foot"] as Quaternion), maxf(w, _feet())))
	# (his weight on the ball of it: the tip stays flat)
	var flat := _on(line, t, 6) * clampf(heel, 0.0, 0.7) * 0.8
	BodyLayer._set_global(sk, _bones[k + "Toe0"], out * (clip[k + "Toe0"][1] as Quaternion).slerp(lies * Quaternion(Vector3.RIGHT, -flat) * (_rests[k + "Toe0"] as Quaternion), maxf(w, _feet())))


## His boots are where they are told to be from the first to the last frame.
func _feet() -> float:
	return 1.0 - TrooperRig.ease(t, LONG - 0.35, LONG)


## Degrees a knee goes out to its side: his left one comes round the end of the ladder, not through it.
const KNEES := {"l": [[0.0, 12.0], [1.45, 10.0], [1.70, 3.0], [2.30, 3.0], [2.52, 10.0], [2.70, 34.0], [2.86, 44.0], [3.02, 18.0], [3.16, 10.0]],
	"r": [[0.0, 14.0], [0.55, 22.0], [1.45, 22.0], [1.70, 8.0], [2.44, 8.0], [3.10, 14.0]]}


static func _along(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion.IDENTITY if a.dot(b) > 0.999999 else Quaternion(a.normalized(), b.normalized())


static func _roll(turned: Quaternion, along: Vector3, hinge: Vector3) -> Quaternion:
	var is_ := turned * Vector3.RIGHT
	is_ = (is_ - along * is_.dot(along)).normalized()
	var want := (hinge - along * hinge.dot(along)).normalized()
	return Quaternion(along, clampf(is_.signed_angle_to(want, along), -1.0, 1.0)) * turned


# ================================================================ between marks

## Where a line of [[seconds, value, value ...], ...] is at `at_`, value number
## k. It never goes past a mark, and two alike hold him still between them.
static func _on(line: Array, at_: float, k := 1) -> float:
	var n := line.size()
	if at_ <= float(line[0][0]):
		return float(line[0][k])
	if at_ >= float(line[n - 1][0]):
		return float(line[n - 1][k])
	var i := 0
	while float(line[i + 1][0]) <= at_:
		i += 1
	var x0 := float(line[i][0])
	var h := float(line[i + 1][0]) - x0
	var u := (at_ - x0) / h
	var a := float(line[i][k])
	var c := float(line[i + 1][k])
	return a * (1.0 + 2.0 * u) * (1.0 - u) * (1.0 - u) + c * u * u * (3.0 - 2.0 * u) \
			+ h * (_slope(line, i, k) * u * (1.0 - u) * (1.0 - u) - _slope(line, i + 1, k) * u * u * (1.0 - u))


## How steep that line runs through its mark i.
static func _slope(line: Array, i: int, k: int) -> float:
	if i == 0 or i == line.size() - 1:
		return 0.0
	var ha := float(line[i][0]) - float(line[i - 1][0])
	var hc := float(line[i + 1][0]) - float(line[i][0])
	var a := (float(line[i][k]) - float(line[i - 1][k])) / ha
	var c := (float(line[i + 1][k]) - float(line[i][k])) / hc
	if a * c <= 0.0:
		return 0.0
	return 3.0 * (ha + hc) / ((2.0 * hc + ha) / a + (hc + 2.0 * ha) / c)


# ================================================================ his boots

## SoiMan's, and all of him that is on the ladder.
class Treads extends SoiMan.Treads:
	var walker: RidgeWalker
	var seen := {}                   # side -> his ankle, in the world

	func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
		if walker != null and walker.over != null and walker.over.t >= 0.0:
			walker.over.pose(sk)
			_root = Vector3.INF
			return
		super(sk, dt, clip, goes, mine, goal)
		for s in _leg:
			var x := sk.global_transform * sk.get_bone_global_pose((_leg[s] as One).foot)
			seen[s] = Transform3D(x.basis.orthonormalized(), x.origin)
