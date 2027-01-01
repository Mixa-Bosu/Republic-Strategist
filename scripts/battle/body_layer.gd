class_name BodyLayer
extends SkeletonModifier3D
## What a fighter's body does on top of the clip he is playing: his back,
## shoulders and head turn to what he aims at or watches, the shot kicks through
## him, a hit rocks him, and both hands stay on his weapon. It runs after the
## AnimationPlayer every frame and the skeleton forgets it afterwards, so
## nothing here can pile up. Works on anything with ValveBiped bones: the clones
## and both kinds of droid.

const VB := "ValveBiped.Bip01_"
## The bones that turn him, and how much of the turn each one takes.
const BACK := [["Spine", 0.2], ["Spine1", 0.3], ["Spine2", 0.5]]
const AIM_YAW := 80.0            # how far he twists before his feet have to turn (degrees)
const AIM_PITCH := 42.0
const LOOK_YAW := 78.0
const LOOK_PITCH := 28.0

var rig: Node3D                  ## the TrooperRig or DroidRig it belongs to

## What he aims at (world space); null = nothing.
var aim_at = null
var aim_rate := 6.0              ## how fast the weapon comes up (1 / seconds, roughly)
var lowers := 9.0                ## ... and at most how fast it goes down again
## What he keeps an eye on when he isn't aiming (world space); null = nothing.
var look_at = null

## Where the ground is under his feet (Underfoot.under), on a field that isn't
## flat; not set = the floor he stands on is.
var under: Callable
var pad := Vector2.ZERO          ## (Underfoot.pad)
var _underfoot: Underfoot

## Hands with something to do: "l" or "r" -> [a point in world space, how
## far it is there (0 to 1), how much it fidgets]. The rig's free hand types,
## bandages, reaches out. A fourth entry lays the palm flat on the point
## (TrooperRig.lay_hand): {fingers, palm: the ways they face (world space),
## elbow, grip, item: a thing in his palm}.
var hands := {}
## 0 to 1: his back goes with his hands when they have far to reach, so that
## his elbows stay bent.
var lean_in := 0.0
var _lean := 0.0
var _lean_want := 0.0
var _lean_way := Vector3.BACK    # where to (the rig's space)
var _reached := 0.0              # the straighter of the arms at work, 0 to 1

## How far down he may bend his head to look (degrees; more when he has a man
## by the shoulders).
var look_down := LOOK_PITCH
## How quickly his head goes round to it, as a spring (radians a second at its
## stiffest): it sets off gently and comes to rest. 0 = straight at it, the old way.
var look_quick := 0.0

## A man who can't stand: he lies on his back whatever clip he fell in, and
## somebody may have him under the arms. null = he can. Else:
##   at    where his hips are on the ground (world space)
##   head  which way his head lies (radians: sin, cos)
##   w     0 to 1: how far he has gone over to this from the way he fell
##   lift  how far his back is off the ground (radians)
##   slope the ground under him, up towards his head (radians)
##   sway  his legs and head, thrown about by every pull (-1 to 1)
## and, if they are there:
##   roll  how far he is turned over about his own length (radians, PI = on his
##         face), roll0 how far he was as he lay
##   legs  how far his legs are lifted by the boots (radians); trail (0 to 1):
##         pulled along by them, his arms stay behind, over his head
##   dead  he doesn't breathe
var limp = null
var _breath := randf() * 6.0
var _alive := 1.0

var aim_w := 0.0                 ## 0 to 1: how far his weapon is up
var keep_pose := false           ## remember where every bone ended up (a droid that may be shot to pieces)
var _last: Array[Transform3D] = []
var _look_w := 0.0
var _aim_dir := Vector3.FORWARD  # the way the barrel points now, in the rig's space (it swings, it doesn't snap)
var _look_dir := Vector3.BACK
var _look_v := Vector2.ZERO            # (how fast it is going round, and up)
var _kick := 0.0                 # the shot: back and up, a spring
var _kick_v := 0.0
var _time := 0.0
var dt := 0.0                    ## this frame, in seconds (0.05 at most)
var _rock := Vector2.ZERO        # a hit: x = tipped back, y = tipped to his left (radians), a spring
var _rock_v := Vector2.ZERO
var ducks := 0.0                 ## seconds he still keeps his head down after a blast near him
var _back: Array = []            # [[bone, share], ...]
var _head := -1
var _neck := -1
var _chest := -1


func setup(of: Node3D) -> void:
	rig = of
	var sk := get_parent() as Skeleton3D
	for e in BACK:
		var i := sk.find_bone(VB + String(e[0]))
		if i != -1:
			_back.append([i, float(e[1])])
			_chest = i
	_head = sk.find_bone(VB + "Head1")
	_neck = sk.find_bone(VB + "Neck1")


const DUCK := Vector2(-0.95, 0.0) # how far he bends forward when he ducks (_rock)
const HIPS_UP := 0.12            # his hips off the ground when he lies on them (metres)
const LIES_ON := 0.055           # ... and the bones of his arms
## Bones in the order they hang, and what each does when he is limp: [bone,
## share of the lift his back takes].
const LIMP_BACK := [["Pelvis", 0.12], ["Spine", 0.35], ["Spine1", 0.65], ["Spine2", 1.0], ["Spine4", 1.0], ["Neck1", 0.9], ["Head1", 0.8]]
## Arms and legs: [bone, the one it points at, which way (outwards, towards
## his head, up out of his chest)]. His right hand is on the wound, the other
## arm trails.
const LIMP_LIMBS := [
	["L_UpperArm", "L_Forearm", Vector3(0.5, -0.82, -0.2)], ["L_Forearm", "L_Hand", Vector3(0.28, -0.95, 0.02)],
	["R_UpperArm", "R_Forearm", Vector3(0.52, -0.8, 0.12)], ["R_Forearm", "R_Hand", Vector3(-0.72, -0.42, 0.52)],
	["L_Hand", "L_Finger2", Vector3(0.2, -0.97, -0.12)], ["R_Hand", "R_Finger2", Vector3(-0.86, -0.42, -0.28)],
	["L_Thigh", "L_Calf", Vector3(0.13, -1.0, 0.03)], ["L_Calf", "L_Foot", Vector3(0.1, -1.0, -0.12)],
	["R_Thigh", "R_Calf", Vector3(0.2, -1.0, 0.2)], ["R_Calf", "R_Foot", Vector3(0.1, -1.0, -0.33)]]


## Lay him out: every bone goes from where the clip has it to where a man on
## his back has it.
func _go_limp(sk: Skeleton3D, dt: float) -> void:
	_breath += dt
	_alive = move_toward(_alive, 0.0 if limp.get("dead", false) else 1.0, dt)
	var w := TrooperRig.ease(float(limp.w))
	var lift: float = float(limp.lift) + sin(_breath * 2.4) * 0.018 * _alive
	var sway: float = limp.sway
	var roll: float = limp.get("roll", 0.0)
	var legs: float = limp.get("legs", 0.0)
	var taut := smoothstep(0.1, 0.5, legs)          # (held by his boots, his legs are straight)
	var ground := Basis(Vector3.UP, float(limp.head) + PI) * Basis(Vector3.RIGHT, float(limp.slope))
	var on := ground * Basis(Vector3.BACK, roll)
	var over := (on * Basis(Vector3.BACK, -float(limp.get("roll0", 0.0))) * ground.inverse()).get_rotation_quaternion()      # (what he has been turned over so far)
	var sb := sk.global_transform.basis.orthonormalized()
	var stand := rig.global_transform.basis.orthonormalized().inverse() * sb      # (the skeleton at rest, standing up)
	var from := {}
	over = sb.get_rotation_quaternion().inverse() * over * sb.get_rotation_quaternion()
	for i in sk.get_bone_count():
		from[i] = over * sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	# `b`: how his standing body is turned to lie there, in the world.
	var put := func(i: int, b: Basis):
		var q := (sb.inverse() * b * stand * sk.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
		_set_global(sk, i, q if w >= 1.0 else _part_way(i, from[i], q, w))
	var laid := func(up: float) -> Basis:
		return on * Basis(Vector3.RIGHT, up - PI * 0.5)
	for e in LIMP_BACK:
		var i := sk.find_bone(VB + String(e[0]))
		if i == -1:
			continue
		var b: Basis = laid.call(lift * float(e[1]))
		if e[0] == "Head1":
			b = b * Basis(Vector3.RIGHT, 0.12 + 0.1 * absf(sway)) * Basis(Vector3.UP, 0.2 * sway) * Basis(Vector3.BACK, 0.12 + 0.16 * sway)
		put.call(i, b)
		if e[0] == "Pelvis":
			var at := sk.global_transform.affine_inverse() * ((limp.at as Vector3) + ground * Vector3(0, HIPS_UP, 0))
			var pa := sk.get_bone_parent(i)
			var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
			sk.set_bone_pose_position(i, sk.get_bone_pose_position(i).lerp(px.affine_inverse() * at, w))
	for s in ["L", "R"]:
		var c := sk.find_bone(VB + s + "_Clavicle")
		if c != -1:
			put.call(c, (laid.call(lift) as Basis) * Basis(Vector3.BACK, (0.3 if s == "L" else -0.3) * clampf(lift, 0.0, 1.0)))
	for e in LIMP_LIMBS:
		var i := sk.find_bone(VB + String(e[0]))
		var j := sk.find_bone(VB + String(e[1]))
		if i == -1 or j == -1:
			continue
		var left: bool = String(e[0]).begins_with("L")
		var leg: bool = "Thigh" in e[0] or "Calf" in e[0]
		var d: Vector3 = e[2]
		if leg:
			d = d.normalized().lerp(LEG_TAUT[int("Calf" in e[0])], taut)
		elif left and limp.has("trail"):
			d = d.normalized().slerp(ARM_BEHIND[FREE_ARM.find(e[0])].normalized(), float(limp.trail))
		d.x *= 1.0 if left else -1.0
		if leg:
			d.x += 0.09 * sway * (1.0 - taut * 0.7)
		var body: Basis = laid.call(-legs if leg else lift)
		var rest := (stand * (sk.get_bone_global_rest(j).origin - sk.get_bone_global_rest(i).origin)).normalized()
		d = d.normalized()
		if not leg:
			# His arms lie on the ground, not in it: no elbow, wrist or finger
			# goes lower than it is thick.
			var a := (sk.global_transform * sk.get_bone_global_pose(i).origin - (limp.at as Vector3)).dot(ground.y)
			var far := (sk.global_transform.basis * (sk.get_bone_global_rest(j).origin - sk.get_bone_global_rest(i).origin)).length()
			var way := body * d
			var up := way.dot(ground.y)
			var least := lerpf(-0.98, clampf((LIES_ON - a) / maxf(far, 0.01), -0.98, 0.7), smoothstep(0.1, 0.7, w))
			if up < least:
				var flat := (way - ground.y * up).normalized()
				d = body.inverse() * (flat * sqrt(1.0 - least * least) + ground.y * least)
		put.call(i, body * Basis(Quaternion(rest, d)))
	for s in ["L", "R"]:
		var f := sk.find_bone(VB + s + "_Foot")
		if f != -1:           # his boots fall outwards
			put.call(f, (laid.call(-legs) as Basis) * Basis(Vector3.UP, (0.55 if s == "L" else -0.45) * (1.0 - 0.6 * taut)) * Basis(Vector3.RIGHT, 0.35))


## From one way a bone lies to another, w of it. The two may move: about half a
## turn apart it goes on round the side it began on (the shorter way would jump
## from one side to the other).
func _part_way(bone: int, a: Quaternion, b: Quaternion, w: float) -> Quaternion:
	var d := (a.inverse() * b).normalized()
	if d.dot(_round.get(bone, Quaternion.IDENTITY)) < 0.0:
		d = -d
	_round[bone] = d
	var axis := Vector3(d.x, d.y, d.z)
	if axis.length() < 0.0001:
		return b
	return a * Quaternion(axis.normalized(), 2.0 * atan2(axis.length(), d.w) * w)


var _round := {}                 # bone -> the way it is going round (_part_way)


## Where to take hold of him (world space): behind his left and right armpits,
## or by his ankles. In the order the one who has him needs them, his left hand
## first: he looks at him from over his head, or from his feet.
func pits() -> Array:
	return _pits if limp != null else []


func ankles() -> Array:
	return _ankles if limp != null else []


## ... or what sticks up of him while he is turned over: a shoulder ("L_UpperArm")
## or a knee ("L_Calf"), where it is right now.
func grip(bone: String) -> Vector3:
	return _grips.get(bone, Vector3.ZERO)


## How far he lies turned over about his own length: 0 on his back, PI on his
## face. head: which way his head lies (radians).
func rolled(head: float) -> float:
	var up := (rig as TrooperRig).chest_faces() if rig is TrooperRig else Vector3.UP
	up = Basis(Vector3.UP, head + PI).inverse() * up
	return atan2(-up.x, up.y)


var _pits: Array = []
var _ankles: Array = []
var _grips := {}


## His legs when somebody has him by the boots (thigh, shin), and the arm that
## isn't on his wound when he is pulled along by them: as LIMP_LIMBS.
const LEG_TAUT := [Vector3(0.1, -0.99, 0.05), Vector3(0.05, -0.99, -0.05)]
const FREE_ARM := ["L_UpperArm", "L_Forearm", "L_Hand"]
const ARM_BEHIND := [Vector3(0.62, 0.78, -0.1), Vector3(0.12, 0.98, 0.06), Vector3(-0.1, 0.98, -0.1)]


## The weapon goes off. `power`: 1 is a rifle shot.
func kick(power := 1.0) -> void:
	_kick_v += 9.0 * power


## Something hits him: `push` is the way it was going (world space),
## `power` 1 is one blaster bolt.
func rock(push: Vector3, power := 1.0) -> void:
	if rig == null:
		return
	var d := rig.global_transform.basis.orthonormalized().inverse() * push
	_rock_v += Vector2(-d.z, d.x).normalized() * 3.4 * power


## How far the weapon is thrown up and back right now (0 to about 1).
func kicked() -> float:
	return clampf(_kick, -0.2, 1.4)


## Where his eyes are (world space).
func eyes() -> Vector3:
	var sk := get_skeleton()
	if _head == -1 or sk == null:
		return rig.global_position + Vector3(0, 1.6, 0)
	return sk.global_transform * last_pose(_head).origin + Vector3(0, 0.08, 0)


## Which way his chest faces against the way the clip's rest does, about the
## upright (radians, in the rig's space): half a turn with his back to a wall.
func chest_yaw() -> float:
	var sk := get_skeleton()
	if _chest == -1 or sk == null:
		return 0.0
	var turn := (sk.get_bone_global_pose(_chest).basis.orthonormalized() * sk.get_bone_global_rest(_chest).basis.orthonormalized().inverse())
	var to_rig := (rig.global_transform.affine_inverse() * sk.global_transform).basis.orthonormalized()
	var f := to_rig * (turn * (to_rig.inverse() * Vector3(0, 0, 1)))
	return atan2(f.x, f.z)


## Which way his head is turned now (radians, in the rig's space).
func looks_yaw() -> float:
	return atan2(_look_dir.x, _look_dir.z)


## He turns by that much under a head that stays on what he has his eyes on.
func look_stays(round: float) -> void:
	_look_dir = _look_dir.rotated(Vector3.UP, -round)


## From one clip into the next: he keeps the speed he had, slows down into the
## new one and never stops dead or sets off with a jerk. How far every bone was
## off the new clip's pose when it began dies away along
## (1 + wt + (wt)^2 / 2) e^-wt, which has no kink at either end.
var _easing := false
var _ease_want := 0.0
var _ease_t := 0.0
var _ease_w := 18.0
var _eased := PackedInt32Array()       # the bones it does: all of them but his fingers
var _off := PackedVector3Array()       # how far off each was, as an axis times its angle...
var _off_v := PackedVector3Array()     # ... and how fast that was going
var _was1: Array[Quaternion] = []      # where the last frame had them, and the one before
var _was2: Array[Quaternion] = []
var _hips := -1
var _hips_off := Vector3.ZERO
var _hips_v := Vector3.ZERO
var _chest_off := Vector3.ZERO
var _hips1 := Vector3.ZERO
var _hips2 := Vector3.ZERO
var _seen := 0                         # frames it has looked at so far


## The clip he is in takes him away from the middle of his figure. With the
## next one the figure goes back to where it belongs (its node), and he is still
## where he was and eases over from there.
var goes_home := false


## The clip has just been changed: over into it in about `blend` seconds, the
## way a fade of that length would.
func ease_over(blend: float) -> void:
	_ease_want = maxf(blend, 0.02)


static func _turn_of(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v := Vector3(q.x, q.y, q.z)
	var l := v.length()
	return v * 2.0 if l < 0.00001 else v / l * (2.0 * atan2(l, q.w))


## How he lies now, for the one who takes his place and gets up: every bone,
## his hips in the world.
func lies_as() -> Dictionary:
	var sk := get_parent() as Skeleton3D
	if sk == null or not sk.is_inside_tree():
		return {}
	if limp != null and not _lay.is_empty():
		return {"at": sk.global_transform, "bones": _lay.duplicate()}
	var out := {}
	for i in sk.get_bone_count():
		out[sk.get_bone_name(i)] = sk.get_bone_pose(i)
	return {"at": sk.global_transform, "bones": out}


var _lay := {}                   # bone -> how it was when he was last looked at, laid out (_go_limp)


## He begins from there, and is in his clip in about `blend` seconds.
func comes_from(lay: Dictionary, blend: float) -> void:
	var sk := get_parent() as Skeleton3D
	var r := rig as TrooperRig
	if r == null or r._player == null or sk == null:
		return
	r._player.advance(0.0)                  # (or the first look at him is at how he stands with no clip)
	_what_eases(sk)
	var to: Transform3D = sk.global_transform.affine_inverse() * (lay.at as Transform3D)
	for k in _eased.size():
		var bone := sk.get_bone_name(_eased[k])
		if not lay.bones.has(bone):
			return
		var x: Transform3D = lay.bones[bone]
		if sk.get_bone_parent(_eased[k]) == -1:
			x = to * x
		_was1[k] = x.basis.get_rotation_quaternion()
		_was2[k] = _was1[k]
		if _eased[k] == _hips:
			_hips1 = x.origin
			_hips2 = x.origin
	if _chest != -1:
		_chest_off = (lay.bones[sk.get_bone_name(_chest)] as Transform3D).origin - sk.get_bone_pose_position(_chest)     # (a limp back gives a little)
	_seen = 2
	r._hang_w = 1.0 if r._one_handed() else 0.0      # (his left hand is nowhere near his rifle)
	ease_over(blend)


## Somebody takes hold of him: from how he lies into `how` (limp), in about
## `blend` seconds.
func laid_out(how: Dictionary, blend: float) -> void:
	var sk := get_parent() as Skeleton3D
	if limp == null and sk != null:
		if not active:
			quiet()                         # (he was limp: this has him again)
			active = true
		_what_eases(sk)
		for k in _eased.size():
			_was1[k] = sk.get_bone_pose_rotation(_eased[k])
			_was2[k] = _was1[k]
		if _hips != -1:
			_hips1 = sk.get_bone_pose_position(_hips)
			_hips2 = _hips1
		_seen = 2
		ease_over(blend)
		_round.clear()
	limp = how


## Nothing left of what he was doing.
func quiet() -> void:
	aim_at = null
	look_at = null
	hands.clear()
	aim_w = 0.0
	_look_w = 0.0
	_kick = 0.0
	_kick_v = 0.0
	_rock = Vector2.ZERO
	_rock_v = Vector2.ZERO
	ducks = 0.0
	_easing = false
	_ease_want = 0.0


func _what_eases(sk: Skeleton3D) -> void:
	if _eased.is_empty():
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			if nm.begins_with(VB) and not "Finger" in nm:
				_eased.append(i)
				_was1.append(Quaternion.IDENTITY)
				_was2.append(Quaternion.IDENTITY)
				_off.append(Vector3.ZERO)
				_off_v.append(Vector3.ZERO)
			if nm == VB + "Pelvis":
				_hips = i


func _ease_step(sk: Skeleton3D) -> void:
	_what_eases(sk)
	var n := _eased.size()
	if dt <= 0.0:                      # (looked at a second time in one frame: he is as he was the first time)
		if _seen >= 2 and (_easing or _ease_want > 0.0):
			for k in n:
				sk.set_bone_pose_rotation(_eased[k], _was1[k])
			if _hips != -1:
				sk.set_bone_pose_position(_hips, _hips1)
		return
	if _ease_want > 0.0 and _seen >= 2:
		if goes_home:
			goes_home = false
			_ease_want = maxf(_ease_want, 0.55)      # (just up, he takes his time to crouch again)
			var was := sk.global_transform
			rig.position = Vector3(0.0, rig.position.y, 0.0)
			var to := sk.global_transform.affine_inverse() * was
			_hips1 = to * _hips1
			_hips2 = to * _hips2
		_ease_w = 2.67 / (0.62 * _ease_want + 0.02)
		_ease_t = 0.0
		_easing = true
		for k in n:
			var now := sk.get_bone_pose_rotation(_eased[k]).inverse()
			_off[k] = _turn_of(_was1[k] * now)
			_off_v[k] = ((_off[k] - _turn_of(_was2[k] * now)) / dt).limit_length(12.0)
		if _hips != -1:
			var p := sk.get_bone_pose_position(_hips)
			_hips_off = _hips1 - p
			_hips_v = (_hips1 - _hips2) / dt
	_ease_want = 0.0
	if _easing:
		_ease_t += dt
		var w := _ease_w
		var t := _ease_t
		var e := exp(-w * t)
		var a := (1.0 + w * t + 0.5 * w * w * t * t) * e
		var b := (t + w * t * t) * e
		for k in n:
			var o := _off[k] * a + _off_v[k] * b
			var l := o.length()
			if l > 0.0001:
				var i := _eased[k]
				sk.set_bone_pose_rotation(i, (Quaternion(o / l, l) * sk.get_bone_pose_rotation(i)).normalized())
		if _hips != -1:
			sk.set_bone_pose_position(_hips, sk.get_bone_pose_position(_hips) + _hips_off * a + _hips_v * b)
		if _chest_off != Vector3.ZERO:
			sk.set_bone_pose_position(_chest, sk.get_bone_pose_position(_chest) + _chest_off * a)
		_easing = w * t < 11.0
		if not _easing:
			_chest_off = Vector3.ZERO
	for k in n:
		_was2[k] = _was1[k]
		_was1[k] = sk.get_bone_pose_rotation(_eased[k])
	if _hips != -1:
		_hips2 = _hips1
		_hips1 = sk.get_bone_pose_position(_hips)
	_seen += 1


## Clips whose feet only stand, walk or run: over those his boots stay where
## they are on the ground (Boots). Anything else (a roll, a kick, a man getting
## up) has footwork of its own.
const FOOTWORK := ["act/run", "act/walk", "run/fire_gun", "gest/idle_neutral", "hurt/idle", "hurt/walk", "hurt/run", "fight/wall", "fight/wall_l", "fight/pwall", "fight/pwall_l", "fight/low", "fight/low_l", "trench/wade_run", "rescue/drag_man",
	"rescue/reload", "rescue/reload_low", "rescue/hit_chest", "rescue/hit_chest_aim", "rescue/hit_head", "rescue/hit_low",
	"melee/swing", "melee/chop", "melee/block", "gest/hands_forward"]
var boots: Boots
var battles := false             ## a droid with a Fighter: Boots for it as well
var stoop := 0.0                 ## how far he keeps his head down, knees bent, until he has somebody in his sights (metres: a man at the lip of a trench)
var bows := 0.0                  ## how far he goes about bent forward, under a low roof (radians)
var squat := 0.0                 ## how far he bends his knees to get his hands down to somebody (metres)
var kicking := false             ## he is in Fighter.boot()
var stand_at = null              ## where he is about to stand (the rig's transform in the world), while a few steps take him there

func _boots_step(sk: Skeleton3D) -> void:
	var r := rig as TrooperRig
	if r.anim_set != "loco" or r._player == null:
		return
	if boots == null:
		boots = Boots.new(r)
	var c := String(r._player.current_animation)
	var drags := "drag" in c
	var rounds := stand_at != null and "to_wall" in c      # (round with his back to a wall: that clip's own steps, and no boot slides under him)
	var goes := "walk" in c or "run" in c or "sprint" in c or "strafe" in c or drags and r._player.speed_scale > 0.1 or rounds
	if kicking and c == Fighter.BOOT:
		# (up to there with a step of his own, and then the clip lifts the other boot)
		goes = r._player.current_animation_position > Fighter.BOOT_PLANT
		if not goes:
			c = "%s@%.2f" % [c, Fighter.BOOT_PLANT]
	var mine := limp == null and not r._dying and (not "/" in c or kicking or c.begins_with("pistol/") or c.begins_with("mix/") or c.begins_with("limp/") or c in FOOTWORK or rounds)
	var hold := r.in_hands()
	if hold != null:
		var st: Array = hold.stand(TrooperRig.ease(aim_w))
		boots.brace = st[0]
		var back := rig.global_transform.basis * -_aim_dir
		boots.shove = Vector3(back.x, 0.0, back.z).normalized() * float(st[1])
	else:
		boots.brace = 0.0
		boots.shove = Vector3.ZERO
	if stoop > 0.0 and not goes:
		boots.brace = maxf(boots.brace, stoop * (1.0 - TrooperRig.ease(aim_w)) * r.size())
	boots.brace = maxf(boots.brace, squat * r.size())
	if drags and not goes:             # (held still in it: he stands as he does there)
		c = "%s@%.1f" % [c, r._player.current_animation_position]
	boots.sure = c.begins_with("limp/")
	boots.step(sk, dt, c, goes, mine, stand_at)


## The same for a droid that goes on two legs. (Its clips are a man's, put on
## other legs: there's no foot of its own that this would spoil.) A long way off
## it is left to its clips.
const BLADE_FEET := ["blade/idle", "blade/swing", "blade/chop"]
const FEET_TO := 36.0            # metres from the camera
var _near := true

func _droid_boots(sk: Skeleton3D) -> void:
	var r := rig as DroidRig
	if not battles or r._player == null:
		return
	var cam := r.get_viewport().get_camera_3d()
	_near = cam == null or cam.global_position.distance_squared_to(r.global_position) < FEET_TO * FEET_TO
	if not _near and (boots == null or boots.on <= 0.0):
		if boots != null:
			boots.forget()
		return
	if boots == null:
		r._to_model = r.global_transform.affine_inverse() * sk.global_transform
		boots = Boots.new(r)
	var c := String(r._player.current_animation)
	var goes := "walk" in c or "run" in c or "sprint" in c or "strafe" in c
	boots.step(sk, dt, c, goes, _near and not r._dying and (not "/" in c or c.begins_with("walks/") or c in BLADE_FEET) and not "death" in c, stand_at)


func _ground_step(sk: Skeleton3D, player: AnimationPlayer, dying: bool) -> void:
	if not under.is_valid() or player == null:
		return
	if _underfoot == null:
		_underfoot = Underfoot.new(sk, rig.global_transform.affine_inverse() * sk.global_transform, under)
		_underfoot.pad = pad
	_underfoot.step(sk, rig, dt, limp == null and not dying and Underfoot.stands_in(String(player.current_animation)))


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or rig == null or not is_instance_valid(rig):
		return
	dt = minf(delta, 0.05)
	if rig is TrooperRig:
		if limp == null:
			_ease_step(sk)
		_boots_step(sk)
		_ground_step(sk, (rig as TrooperRig)._player, (rig as TrooperRig)._dying)
	elif rig is DroidRig and (rig as DroidRig).kind != "droideka":
		_ease_step(sk)
		_droid_boots(sk)
		_ground_step(sk, (rig as DroidRig)._player, (rig as DroidRig)._dying or not _near)
	# The springs: stiff enough to be over in about a third of a second.
	_kick_v += (-260.0 * _kick - 22.0 * _kick_v) * dt
	_kick += _kick_v * dt
	ducks = maxf(0.0, ducks - dt)
	_rock_v += (-150.0 * (_rock - (DUCK if ducks > 0.0 else Vector2(-bows, 0.0))) - 13.0 * _rock_v) * dt
	_rock += _rock_v * dt
	if limp != null:
		_go_limp(sk, dt)
		_ease_step(sk)
		for i in _eased:
			_lay[sk.get_bone_name(i)] = sk.get_bone_pose(i)
		_pits = []
		var back := Basis(Vector3.UP, float(limp.head) + PI) * Basis(Vector3.RIGHT, float(limp.slope)) * Basis(Vector3.BACK, float(limp.get("roll", 0.0))) * Basis(Vector3.RIGHT, float(limp.lift) - PI * 0.5)
		for s in ["L", "R"]:
			var a := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(VB + s + "_UpperArm")).origin
			_grips[s + "_UpperArm"] = a
			_pits.append(a + back * Vector3(0.05 if s == "L" else -0.05, -0.1, -0.07))
		_ankles = []
		for s in ["R", "L"]:
			_ankles.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(VB + s + "_Foot")).origin)
			_grips[s + "_Calf"] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(VB + s + "_Calf")).origin
		return
	aim_w = move_toward(aim_w, 1.0 if aim_at != null else 0.0, dt * (aim_rate if aim_at != null else minf(aim_rate * 0.7, lowers) * (2.0 if kicking else 1.0)))
	_look_w = move_toward(_look_w, 1.0 if look_at != null and aim_at == null else 0.0, dt * (5.2 if kicking else 2.6))
	var to_rig := (rig.global_transform.affine_inverse() * sk.global_transform)
	var to_sk := to_rig.basis.orthonormalized().inverse()
	var w := TrooperRig.ease(aim_w)
	if rig is TrooperRig and (rig as TrooperRig).in_hands() != null:
		w = aim_w * aim_w * aim_w * (aim_w * (aim_w * 6.0 - 15.0) + 10.0)      # (softer still at both ends: a heavy gun starts slowly)
		(rig as TrooperRig).in_hands().back(sk, dt)
	if rig is TrooperRig and (rig as TrooperRig).tube_done() != null:
		(rig as TrooperRig).tube_done().back(sk, dt)

	if w > 0.001 and rig.has_method("barrel"):
		var hold: Array = rig.barrel(to_rig)          # [where the grip is, which way the clip points it]
		if aim_at != null:
			var want: Vector3 = (rig.global_transform.affine_inverse() * (aim_at as Vector3)) - (hold[0] as Vector3)
			want = _within(want.normalized(), 0.0, AIM_YAW, AIM_PITCH)
			_aim_dir = _swing(_aim_dir, want, 1.0 - exp(-14.0 * dt)) if aim_w > 0.35 else want
		var was: Vector3 = hold[1]
		var yaw := angle_difference(atan2(was.x, was.z), atan2(_aim_dir.x, _aim_dir.z)) * w
		var pitch := (asin(clampf(_aim_dir.y, -1.0, 1.0)) - asin(clampf(was.y, -1.0, 1.0))) * w
		_twist(sk, to_sk, yaw, pitch)

	# The shot goes through his shoulders, the hit through all of him.
	var k := kicked()
	if absf(k) > 0.004 or _rock.length() > 0.002:
		var side := to_sk * Vector3(1, 0, 0)
		var fore := to_sk * Vector3(0, 0, 1)
		var q := Quaternion(side.normalized(), -deg_to_rad(4.5) * k - _rock.x) * Quaternion(fore.normalized(), -_rock.y)
		for e in _back:
			_turn(sk, e[0], Quaternion.IDENTITY.slerp(q, float(e[1])))

	_lean_step(sk, to_rig, dt)
	if _head != -1 and _look_w > 0.001 and w < 0.99:
		if look_at != null:
			var eye := to_rig * sk.get_bone_global_pose(_head).origin
			var want := ((rig.global_transform.affine_inverse() * (look_at as Vector3)) - eye).normalized()
			# (as far round as his neck goes, and there by way of the front: with
			# somebody right behind him his head flew from one shoulder to the other)
			var at := chest_yaw()
			var now := angle_difference(at, atan2(_look_dir.x, _look_dir.z))
			var round := angle_difference(at, atan2(want.x, want.z))
			if absf(round) > 2.4 and absf(now) > 0.5 and signf(round) != signf(now):
				round -= TAU * signf(round)
			round = clampf(round, -deg_to_rad(LOOK_YAW), deg_to_rad(LOOK_YAW))
			now = clampf(now, -deg_to_rad(LOOK_YAW), deg_to_rad(LOOK_YAW))
			var high := asin(clampf(_look_dir.y, -1.0, 1.0))
			var to := asin(clampf(want.y, -1.0, 1.0))
			if look_quick > 0.0:
				if _look_w < 0.02:
					_look_v = Vector2.ZERO
				var n := maxi(1, ceili(dt / 0.012))
				var d := dt / n
				for i in n:
					_look_v += (Vector2(round - now, to - high) * look_quick * look_quick - _look_v * 2.0 * look_quick) * d
					now += _look_v.x * d
					high += _look_v.y * d
				round = at + now
			else:
				round = at + now + clampf((round - now) * (1.0 - exp(-7.0 * dt)), -7.0 * dt, 7.0 * dt)
				high = lerpf(high, to, 1.0 - exp(-7.0 * dt))
			_look_dir = Vector3(sin(round) * cos(high), sin(high), cos(round) * cos(high))
		var lw := TrooperRig.ease(_look_w) * (1.0 - w)
		var turn := (sk.get_bone_global_pose(_head).basis.orthonormalized() * sk.get_bone_global_rest(_head).basis.orthonormalized().inverse())
		var f := (to_rig.basis.orthonormalized() * (turn * (to_sk * Vector3(0, 0, 1)))).normalized()
		var body := chest_yaw()
		var goal := _within(_look_dir, body, LOOK_YAW, look_down)
		var y := angle_difference(atan2(f.x, f.z), atan2(goal.x, goal.z)) * lw
		var p := (asin(clampf(goal.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))) * lw
		var axis := to_sk * Vector3(cos(atan2(goal.x, goal.z)), 0.0, -sin(atan2(goal.x, goal.z)))
		var q := Quaternion(axis.normalized(), -p) * Quaternion((to_sk * Vector3.UP).normalized(), y)
		if _neck != -1:
			_turn(sk, _neck, Quaternion.IDENTITY.slerp(q, 0.4))
			_turn(sk, _head, Quaternion.IDENTITY.slerp(q, 0.6))
		else:
			_turn(sk, _head, q)

	if rig.has_method("hold_weapon"):
		rig.hold_weapon(self, w, _aim_dir)
	for s in hands:
		var h: Array = hands[s]
		var up := sk.find_bone(VB + String(s).to_upper() + "_UpperArm")
		var fo := sk.find_bone(VB + String(s).to_upper() + "_Forearm")
		var ha := sk.find_bone(VB + String(s).to_upper() + "_Hand")
		if up == -1 or fo == -1 or ha == -1 or float(h[1]) < 0.001:
			continue
		_time += dt
		var p: Vector3 = h[0]
		if float(h[2]) > 0.0:
			p += Vector3(sin(_time * 11.0), sin(_time * 17.0 + 1.0) * 0.7, sin(_time * 13.0 + 2.0)) * 0.03 * float(h[2])
		if h.size() > 3 and rig is TrooperRig:
			var how: Dictionary = h[3]
			(rig as TrooperRig).lay_hand(s, p, how.fingers, how.palm, how.get("elbow", Vector3.ZERO), float(how.get("grip", 0.3)), -1.0, TrooperRig.ease(float(h[1])))
			if how.get("item") != null and is_instance_valid(how.item):
				(how.item as Node3D).global_transform = Transform3D(Basis.looking_at(how.palm, how.fingers), (rig as TrooperRig).palm_point(s) + (how.palm as Vector3).normalized() * 0.012)
			if float(h[1]) > 0.5:
				_reached = maxf(_reached, _straight(sk, up, fo, ha))
			continue
		var from := sk.get_bone_global_pose(ha).origin
		var to := (sk.global_transform.affine_inverse() * p)
		arm_to(sk, up, fo, ha, from.lerp(to, TrooperRig.ease(float(h[1]))), false)
	if keep_pose:
		_last.resize(sk.get_bone_count())
		for i in sk.get_bone_count():
			_last[i] = sk.get_bone_global_pose(i)


const ARM_BENT := 0.84           # how much of an arm's length he likes to reach
const LEAN_MOST := 0.7           # how far his back goes down (radians)

## See `lean_in`: his back follows how straight his arms came out last time,
## until the elbows have their bend.
func _lean_step(sk: Skeleton3D, to_rig: Transform3D, dt: float) -> void:
	_lean_want = clampf(_lean_want + (_reached - ARM_BENT) * 16.0 * dt, 0.0, LEAN_MOST) if lean_in > 0.2 else 0.0
	_reached = 0.0
	_lean = lerpf(_lean, _lean_want * lean_in, 1.0 - exp(-11.0 * dt))
	if _lean < 0.004:
		return
	var way := Vector3.ZERO
	for s in hands:
		way += (rig.global_transform.affine_inverse() * (hands[s][0] as Vector3)) * Vector3(1, 0, 1)
	if way.length() > 0.01:
		_lean_way = way.normalized()
	var axis := (to_rig.basis.orthonormalized().inverse() * Vector3.UP.cross(_lean_way)).normalized()
	for e in _back:
		_turn(sk, e[0], Quaternion(axis, _lean * float(e[1])))


## How straight an arm is: 1 = locked.
func _straight(sk: Skeleton3D, up: int, fo: int, ha: int) -> float:
	var a := sk.get_bone_global_pose(up).origin
	var b := sk.get_bone_global_pose(fo).origin
	var c := sk.get_bone_global_pose(ha).origin
	return a.distance_to(c) / maxf(a.distance_to(b) + b.distance_to(c), 0.000001)


## A bone's place in the skeleton as he was last seen (this layer's turns
## included, which the skeleton itself has forgotten by now).
func last_pose(bone: int) -> Transform3D:
	if bone >= 0 and bone < _last.size():
		return _last[bone]
	var sk := get_parent() as Skeleton3D
	return sk.get_bone_global_pose(bone) if bone >= 0 else Transform3D.IDENTITY


## Keep a direction (the rig's space) within reach of the way he faces.
static func _within(d: Vector3, facing: float, yaw_max: float, pitch_max: float) -> Vector3:
	var y := clampf(angle_difference(facing, atan2(d.x, d.z)), -deg_to_rad(yaw_max), deg_to_rad(yaw_max)) + facing
	var p := clampf(asin(clampf(d.y, -1.0, 1.0)), -deg_to_rad(pitch_max), deg_to_rad(pitch_max))
	return Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))


static func _swing(a: Vector3, b: Vector3, by: float) -> Vector3:
	if a.length() < 0.01 or a.dot(b) < -0.98:
		return b
	return a.slerp(b, by).normalized()


func _twist(sk: Skeleton3D, to_sk: Basis, yaw: float, pitch: float) -> void:
	var up := (to_sk * Vector3.UP).normalized()
	var heading := atan2(_aim_dir.x, _aim_dir.z)
	var side := (to_sk * Vector3(cos(heading), 0.0, -sin(heading))).normalized()
	var q := Quaternion(side, -pitch) * Quaternion(up, yaw)
	for e in _back:
		_turn(sk, e[0], Quaternion.IDENTITY.slerp(q, float(e[1])))


## Turn a bone (and all that hangs from it) by a turn given in the skeleton's space.
static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var g := q * sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	_set_global(sk, i, g)


static func _set_global(sk: Skeleton3D, i: int, g: Quaternion) -> void:
	var up := sk.get_bone_parent(i)
	var pq := sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up != -1 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (pq.inverse() * g).normalized())


## Bring a hand to a place (the skeleton's space) by bending his elbow; the
## elbow stays on the side it is on and the hand keeps the way it lies.
static func arm_to(sk: Skeleton3D, upper: int, fore: int, hand: int, to: Vector3, keep_hand := true) -> void:
	var a := sk.get_bone_global_pose(upper).origin
	var b := sk.get_bone_global_pose(fore).origin
	var c := sk.get_bone_global_pose(hand).origin
	var hq := sk.get_bone_global_pose(hand).basis.get_rotation_quaternion()
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var d := to - a
	if ab < 0.000001 or bc < 0.000001 or d.length() < 0.000001:
		return
	var dist := clampf(d.length(), absf(ab - bc) * 1.02, (ab + bc) * 0.998)
	var dir := d.normalized()
	var pole := (b - a) - dir * (b - a).dot(dir)
	if pole.length() < ab * 0.02:
		pole = (c - a).cross(dir)
		if pole.length() < 0.000001:
			return
	pole = pole.normalized()
	var ca := clampf((ab * ab + dist * dist - bc * bc) / (2.0 * ab * dist), -1.0, 1.0)
	var elbow := a + dir * (ab * ca) + pole * (ab * sqrt(1.0 - ca * ca))
	_turn(sk, upper, _arc(b - a, elbow - a))
	var b2 := sk.get_bone_global_pose(fore).origin
	var c2 := sk.get_bone_global_pose(hand).origin
	_turn(sk, fore, _arc(c2 - b2, a + dir * dist - b2))
	if keep_hand:
		_set_global(sk, hand, hq)


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	var x := a.normalized()
	var y := b.normalized()
	if x.length() < 0.5 or y.length() < 0.5 or x.cross(y).length() < 0.000001:
		return Quaternion.IDENTITY
	return Quaternion(x, y)
