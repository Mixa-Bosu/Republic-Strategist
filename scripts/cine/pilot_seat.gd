class_name PilotSeat
extends Node
## A clone sat at a ship's controls: upright in a high-backed seat, both fists
## round the grips, his boots on the pedals, his head and chest free to move.
##
## He is posed in code ("act"), no clip under him: a sitting clip slouches and
## looks about. This runs after his rig every frame and has the last word on
## his hips, his legs, his arms and his fingers. What the scene moves (the
## yoke, the throttle, the pedals, his head, his chest) his hands and boots follow.
##
##   var pilot := PilotSeat.on_rig(rig, ship)
##   pilot.hold("l", yoke_grip_l)      # a Node3D (a marker in the model, on the part that moves)...
##   pilot.hold("r", throttle_grip)    # ...or a Transform3D in `space`
##   pilot.press("l", pedal_l); pilot.press("r", pedal_r)
## and every frame, whatever the shot wants of these:
##   rig.head_turn (+ to his left), rig.head_nod (+ down), rig.head_tilt,
##   rig.chest_turn (+ to his left), pilot.sway
##   pilot.touch("r", a_button, w)     # w 0 to 1: that hand leaves the grip and puts a finger on it
## Keep head_turn within 35 degrees either way (his breathing hoses fold flat
## beyond that) and add chest_turn for more.
##
## The rig stands where the floor would be SEAT_TOP under his seat, facing the
## way he flies (+z, like the "Place" markers).

const SEAT_TOP := 0.42                         ## the top of the cushion over the rig's origin, as for the sitting clips
const HIPS := Vector3(0.0, -0.427, 0.0)        ## from where his model stands to where it sits
const RECLINE := 6.0                           ## degrees his whole back leans on the seat's
const KNEES_OUT := 0.12                        ## his knees a touch apart
const TOES_OUT := 5.0                          ## degrees his boots turn out on the pedals
const HEAD_LEVEL := 0.75                       ## how much of his back's sway his head gives back
## His hands on a grip of about 34 mm across. The two are not modelled alike
## (measured): closed further than this his right first knuckle grows a spike.
const CLOSE := {"l": 0.5, "r": 0.36}
## From the middle of a grip to what TrooperRig.grip_of() calls the fist:
## x out of his palm, z along his fingers.
const IN_FIST := {"l": Vector3(-0.006, 0.0, 0.009), "r": Vector3(-0.010, 0.0, 0.020)}
const THUMB_OFF := 0.3                         ## his thumb lies up the grip, by the buttons
const THUMB_CURL := 0.5
const THERE := 0.0003                          ## near enough for a fingertip, metres
const ROLL := 0.5                              ## how much of a hand's turn his forearm takes (more, and his sleeve tears at the wrist)
const POINT := 0.55                            ## the other fingers of a hand that presses a button

var rig: TrooperRig
var space: Node3D                              ## what a Transform3D given to hold() or press() is in (the ship)
var sway := Vector2.ZERO                       ## his back, from his seat (degrees: x over to his right, y forward)
var elbows := {"l": 0.55, "r": 0.55}           ## how far each elbow hangs out (0 under his shoulder, 1 out at 45 degrees)
var grips := {}                                ## "l"/"r" -> Node3D or Transform3D: the middle of his fist, +y up the grip (to his thumb)
var pedals := {}                               ## "l"/"r" -> the same: under the ball of his boot, +y out of the pedal to his sole
## How far a fist on its way between two grips is open (0..1).
var loosen := {"l": 0.0, "r": 0.0}
var touches := {}                              ## "l"/"r" -> [Node3D or Transform3D: a button, +y out of it to him; how far he is there; the way he comes at it]
var _boot := {}                                # "l"/"r" -> his ankle from the ball of his boot, the sole flat, the toes ahead (z)


static func on_rig(r: TrooperRig, in_space: Node3D = null) -> PilotSeat:
	var p := PilotSeat.new()
	p.rig = r
	p.space = in_space
	r.pose = "act"
	r.act = {"gun_hide": true}
	r.head_free = 0.0
	r.loose = 0.0
	r.snap_pose()
	r.add_child(p)
	return p


func _init() -> void:
	process_priority = 10      # after his rig has posed him, and after the scene has moved the controls


func hold(s: String, what: Variant) -> void:
	if what == null:
		grips.erase(s)
	else:
		grips[s] = what


func press(s: String, what: Variant) -> void:
	if what == null:
		pedals.erase(s)
	else:
		pedals[s] = what


## One hand off its grip and a fingertip on a button, `w` of the way (0 = back on the grip).
## `way`: how the hand comes at it. In `space`, for a right hand (a left one
## mirrors them): aim, where the finger points (it should stand on the button at 45
## degrees or more); palm, where his palm faces (or the button); elbow, where his
## elbow goes. curl (POINT) of the other fingers and thumb (0), 1 is shut; knuckle and
## straight (-0.2), the first finger at its knuckle and beyond it (0 as the model
## holds it); lift (0), degrees his arm swings up on the way.
func touch(s: String, what: Variant, w: float, way := {}) -> void:
	if what == null or w <= 0.0:
		touches.erase(s)
	else:
		touches[s] = [what, clampf(w, 0.0, 1.0), way]


func _process(_delta: float) -> void:
	if rig == null or not rig._ready_done or rig._sk == null or rig._leg.is_empty():
		return
	if _boot.is_empty():
		_learn()
	rig._model.position = HIPS
	rig.nudge("pelvis", -RECLINE)
	rig.nudge("spine", sway.y * 0.5, 0.0, sway.x * 0.5)
	rig.nudge("chest", sway.y * 0.5, 0.0, sway.x * 0.5)
	rig.nudge("head", RECLINE - sway.y * HEAD_LEVEL, 0.0, -sway.x * HEAD_LEVEL)
	for s in pedals:
		_leg(s, _where(pedals[s]))
	for s in grips:
		_hand(s, _where(grips[s]))
		if float(loosen[s]) > 0.0:
			rig._grip(s, float(CLOSE[s]) * (1.0 - float(loosen[s])), 0.0, THUMB_OFF)
	for s in touches:
		var from := rig._arm_as_is(s)
		var way: Dictionary = touches[s][2]
		_finger(s, _where(touches[s][0]), way)
		var turn := _turned(s)
		for i in from:
			rig._sk.set_bone_pose_rotation(i, (from[i] as Quaternion).slerp(rig._sk.get_bone_pose_rotation(i), float(touches[s][1])))
		_roll_fore(s, turn * ROLL * float(touches[s][1]))
		if way.has("lift"):        # over what stands between the grip and the button
			rig.nudge(s + "_upper", -float(way.lift) * sin(PI * float(touches[s][1])))


## A control, in the world.
func _where(what: Variant) -> Transform3D:
	if what is Node3D:
		return (what as Node3D).global_transform.orthonormalized()
	# (a ship may be drawn smaller than she is: FlightShip)
	var t: Transform3D = what
	var on := space.global_transform if space != null else rig.global_transform
	return Transform3D(on.basis.orthonormalized() * t.basis, on * t.origin)


func _learn() -> void:
	rig.lies_down(1.5)         # (his meshes keep the box of the man standing: or he is culled as if he stood)
	for s in ["l", "r"]:
		var foot: Transform3D = rig._to_model * rig._sk.get_bone_global_rest(rig._bone[s + "_foot"])
		var toe: Transform3D = rig._to_model * rig._sk.get_bone_global_rest(rig._bone[s + "_toe"])
		var way := toe.origin - foot.origin
		var ball := Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), Vector3(toe.origin.x, 0.0, toe.origin.z - 0.03))
		_boot[s] = ball.affine_inverse() * foot


## The sole of his boot flat on a pedal, his leg bent to reach it.
func _leg(s: String, pedal: Transform3D) -> void:
	var L: Dictionary = rig._leg[s]
	var side := float(L.side)
	var y := pedal.basis.y.normalized()
	var ahead := rig.global_basis.z.normalized().rotated(rig.global_basis.y.normalized(), deg_to_rad(TOES_OUT * side))
	var z := (ahead - y * ahead.dot(y)).normalized()
	var inv := rig._model.global_transform.affine_inverse()
	var foot := Transform3D(inv.basis.orthonormalized() * Basis(y.cross(z), y, z), inv * pedal.origin) * (_boot[s] as Transform3D)
	var hip: Vector3 = rig._to_model * rig._bone_global(rig._bone[s + "_thigh"]).origin
	var a := float(L.a)
	var b := float(L.b)
	var d := foot.origin - hip
	var dist := clampf(d.length(), absf(a - b) + 0.01, (a + b) * 0.998)
	var dir := d.normalized()
	var ang := acos(clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0))
	var up := Vector3(side * KNEES_OUT, 1.0, 0.35)
	var pole := (up - dir * up.dot(dir)).normalized()
	var knee := hip + (dir * cos(ang) + pole * sin(ang)) * a
	rig._point(s + "_thigh", s + "_calf", knee - hip)
	rig._point(s + "_calf", s + "_foot", hip + dir * dist - knee)
	var i: int = rig._bone[s + "_foot"]
	var shin := rig._bone_global(rig._sk.get_bone_parent(i)).basis.orthonormalized()
	rig._sk.set_bone_pose_rotation(i, (shin.inverse() * rig._to_model.basis.orthonormalized().inverse() * foot.basis.orthonormalized()).get_rotation_quaternion())


## His fist round a grip: its knuckles run up it exactly, and the fingers go
## round it whichever way keeps his wrist in line with his forearm (aim, measure, correct).
func _hand(s: String, grip: Transform3D) -> void:
	if not rig._side.has(s):
		return
	var side := float(rig._side[s])
	var up := grip.basis.y.normalized()
	var hint := Vector3(side * float(elbows[s]), -1.0, -0.25)
	var to := grip.origin
	var small := rig.global_basis.get_scale().x
	var fix := Quaternion.IDENTITY
	for pass_i in 6:
		var fore := rig.bone_pos(s + "_hand") - rig.bone_pos(s + "_fore") if pass_i > 0 else rig.global_basis.z
		var fingers := (fore - up * fore.dot(up)).normalized()
		var palm := fingers.cross(up) * side
		rig._reach(s, to, fix * fingers, hint, 0.0, fix * palm)
		rig._grip(s, float(CLOSE[s]), 0.0, THUMB_OFF)
		var got: Array = rig.grip_of(s)
		to += grip.origin + Basis(palm, up, fingers) * (IN_FIST[s] as Vector3) * small - (got[0] as Vector3)
		fix = Quaternion((got[1] as Vector3).normalized(), up) * fix
	var thumb: Array = (rig._thumb_hook.get(s, {}) as Dictionary).keys()
	if thumb.size() == 3:
		rig._sk.set_bone_pose_rotation(thumb[1], rig._fist_open[s][thumb[1]])
		rig._sk.set_bone_pose_rotation(thumb[2], (rig._fist_open[s][thumb[2]] as Quaternion).slerp(rig._fist_shut[s][thumb[2]], THUMB_CURL))


## The tip of his first finger on a button, the finger standing on it as a finger
## that presses does, not lying along the board. Aim, measure on the finger you
## see (its bones lie beside it), correct, until it is there (a quarter of a
## millisecond, only while he presses).
func _finger(s: String, button: Transform3D, way: Dictionary) -> void:
	var index: Array = rig._index_chain.get(s, [])
	if not rig._side.has(s) or index.size() < 3:
		return
	var side := float(rig._side[s])
	var frame := (space.global_basis if space != null else rig.global_basis).orthonormalized()
	var out := button.basis.y.normalized()
	var aim := _mirror(way.get("aim", Vector3(0, 0, -1)), s, frame)
	var palm := _mirror(way.palm, s, frame) if way.has("palm") else -(out + aim * (-out).dot(aim)).normalized()
	var hint := Vector3(side * float(elbows[s]), -1.0, -0.1)
	if way.has("elbow"):
		hint = rig._model.global_basis.orthonormalized().inverse() * _mirror(way.elbow, s, frame)
	var straight := float(way.get("straight", -0.2))
	var knuckle := float(way.get("knuckle", -0.2))
	var to := button.origin - aim * 0.15
	var fix := Quaternion.IDENTITY
	for pass_i in 24:
		rig._reach(s, to, fix * aim, hint, 0.0, fix * palm)
		rig._grip(s, float(way.get("curl", POINT)), 1.0, 0.0)
		for i in rig._thumb_hook.get(s, {}):
			rig._sk.set_bone_pose_rotation(i, (rig._fist_open[s][i] as Quaternion).slerp(rig._fist_shut[s][i], float(way.get("thumb", 0.0))))
		for j in 3:
			var i: int = index[j]
			rig._sk.set_bone_pose_rotation(i, (rig._fist_open[s][i] as Quaternion).slerp(rig._fist_shut[s][i], knuckle if j == 0 else straight))
		var tip := rig.finger_tip(s)
		var got := (tip - rig._sk.global_transform * rig._bone_global(index[0]).origin).normalized()
		var miss := button.origin - tip
		if miss.length() < THERE and got.angle_to(aim) < 0.01:
			break
		fix = Quaternion(got, aim) * fix
		to += miss


static func _mirror(v: Vector3, s: String, frame: Basis) -> Vector3:
	return (frame * Vector3(v.x if s == "r" else -v.x, v.y, v.z)).normalized()


## How far his hand is turned on his forearm, about the forearm's own length
## (0 as at rest, the thumb's side along -y of the forearm).
func _turned(s: String) -> float:
	var low: int = rig._fingers.get(s + "_pinky", -1)
	if low == -1:
		return 0.0
	var thumbward := rig._bone_global(rig._fingers[s + "_index"]).origin - rig._bone_global(low).origin
	thumbward = rig._bone_global(rig._bone[s + "_fore"]).basis.orthonormalized().inverse() * thumbward
	return Vector3.DOWN.signed_angle_to(Vector3(0.0, thumbward.y, thumbward.z), Vector3.RIGHT)


## Turns his forearm under his hand, which stays as it is: on a man the turn is in
## the arm and not in the wrist.
func _roll_fore(s: String, by: float) -> void:
	var roll := Quaternion(Vector3.RIGHT, by)
	var fi: int = rig._bone[s + "_fore"]
	var hi: int = rig._bone[s + "_hand"]
	rig._sk.set_bone_pose_rotation(fi, rig._sk.get_bone_pose_rotation(fi) * roll)
	rig._sk.set_bone_pose_rotation(hi, roll.inverse() * rig._sk.get_bone_pose_rotation(hi))
