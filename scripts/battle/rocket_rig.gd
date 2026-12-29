class_name RocketRig
extends DroidRig
## A super battle droid with a rocket launcher for a left hand (DroidKinds
## "rocket"): Casper's own B2, his rocket paint and the cannon arm that came
## with it. Its right arm shoots as any B2's does. For a rocket the left one
## comes up and stays on the spot: the nose of the round shows in the tube, a
## red light goes with it, and when it has flown the tube smokes.

const TUBE := "cgi_b2_cannon"
const HAND := "cgi_b2_normalhand"
const PAINT_JOB := "rocket"
const UP_IN := 0.6                 # seconds to bring the tube up, and to lower it
const DOWN_IN := 0.9
const PAST := 0.215                # metres from its wrist to the mouth of the tube
const NOSE := 0.10                 # how far the round looks out of it
const LIGHT := Color(1.0, 0.13, 0.05)

var at = null                      ## the place the tube points at (world space), or null
var loaded := true                 ## is there one in the tube
var _up := 0.0
var _kicks := 0.0                  # just fired: the arm is thrown up and back
var _to := Vector3(0, 0, 1)        # which way the tube points (its own space)
var _shoulder := Vector3.ZERO
var _mouth := Vector3.ZERO         # where the tube ends and begins, as it was last drawn (its own space)
var _back := Vector3.ZERO
var _round: Node3D
var _lamp: MeshInstance3D
var _limp := false
var _out := 0.0                    # how far the round has come forward


func _build_rigged(_kind: String, commander: bool, _variant: String) -> bool:
	if not super("b2", commander, PAINT_JOB):
		return false
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with(TUBE):
			m.visible = true
			_paint(m, "b2", false, PAINT_JOB)
		elif String(m.name).begins_with(HAND):
			m.visible = false
	_round = _shell()
	add_child(_round)
	return true


func hold_weapon(layer: BodyLayer, w: float, aim: Vector3) -> void:
	super(layer, w * (1.0 - _up), aim)
	if _dying or _limp or _hand_l == -1:
		return
	var to_rig := global_transform.affine_inverse() * _sk.global_transform
	if _up > 0.001:
		_shoulder = to_rig * _sk.get_bone_global_pose(_arm_l[0]).origin
		if at != null:
			var want: Vector3 = (global_transform.affine_inverse() * (at as Vector3) - _shoulder).normalized()
			_to = _to.slerp(want, 0.25).normalized() if _up > 0.05 else want
		var way := (_to + Vector3(0, 0.26 * _kicks, 0)).normalized()
		# Its upper arm a little down and out, and the tube dead on the mark.
		var upper := (way + Vector3(0.16, -0.42 + 0.45 * _kicks, -0.35 * _kicks)).normalized()
		var k := TrooperRig.ease(_up)
		_lays(to_rig, _arm_l[0], _arm_l[1], upper, TrooperRig.ease(minf(_up * 1.25, 1.0)))
		_lays(to_rig, _arm_l[1], _hand_l, way, k)
	_seat(to_rig)


## Turns a bone so that the next one lies that way from it (its own space), as
## far as k.
func _lays(to_rig: Transform3D, bone: int, next: int, way: Vector3, k: float) -> void:
	var is_ := _sk.get_bone_global_pose(next).origin - _sk.get_bone_global_pose(bone).origin
	var want := to_rig.basis.orthonormalized().inverse() * way
	BodyLayer._turn(_sk, bone, Quaternion.IDENTITY.slerp(BodyLayer._arc(is_, want), k))


## The round sits in the tube, wherever that points.
func _seat(to_rig: Transform3D) -> void:
	var el := to_rig * _sk.get_bone_global_pose(_arm_l[1]).origin
	var ha := to_rig * _sk.get_bone_global_pose(_hand_l).origin
	var way := (ha - el).normalized()
	if way.length() < 0.5:
		return
	_mouth = ha + way * PAST
	_back = el
	var up := Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT
	_round.transform = Transform3D(Basis.looking_at(way, up), ha + way * (PAST - 0.16 + (NOSE + 0.05) * _out))


## The mouth of the tube while that is up, else its right wrist.
func muzzle() -> Vector3:
	return global_transform * _mouth if _up > 0.5 else super()


## ... and the end the fire comes out of.
func vent() -> Vector3:
	return global_transform * _back


## Its rocket leaves.
func fires() -> void:
	loaded = false
	_out = 0.0
	_kicks = 1.0
	_round.visible = false


func ready_to_fire() -> bool:
	return at != null and _up > 0.98


func _process(delta: float) -> void:
	super(delta)
	if _limp:
		return
	_up = move_toward(_up, 1.0 if at != null else 0.0, delta / (UP_IN if at != null else DOWN_IN))
	_kicks = move_toward(_kicks, 0.0, delta * 1.9)
	if _round == null:
		return
	_round.visible = loaded and not _dying
	_out = move_toward(_out, 1.0 if at != null and _up > 0.6 else 0.0, delta * 2.6)
	var on := _out * (0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.018)) if at != null else 0.0
	_lamp.visible = on > 0.02
	_lamp.scale = Vector3.ONE * (0.6 + 0.6 * on)


func cut_as() -> String:
	return "rocket"


## It goes down in one piece: the round, if there is one, stays in the tube
## wherever that ends up.
func goes_limp() -> void:
	at = null
	_limp = true
	_lamp.visible = false
	_round.visible = loaded
	var hand := BoneAttachment3D.new()
	hand.bone_name = _sk.get_bone_name(_hand_l)
	_sk.add_child(hand)
	# (Its own place is only worked out with the next frame: seen from the hand as it was drawn.)
	var at_hand := (_sk.global_transform * body.last_pose(_hand_l)).affine_inverse() * _round.global_transform
	_round.reparent(hand, false)
	_round.transform = at_hand


func play_death() -> bool:
	at = null
	return super()


## The round in the tube, and the light on the side of it.
func _shell() -> Node3D:
	var n := RocketRound.new()
	_lamp = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.16
	_lamp.mesh = q
	_lamp.position = Vector3(0.0, 0.09, -0.05)
	_lamp.material_override = BattleFx.paint("flare", LIGHT, true)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.visible = false
	n.add_child(_lamp)
	return n
