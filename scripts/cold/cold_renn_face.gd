class_name ColdRennFace
extends Odom.Mimic
## General Renn's face. Calm: the lid of his one eye hangs a little, he blinks
## seldom, his brows hardly move, and when something amuses him only the
## corners of his mouth know it. The left eye is glass and doesn't turn.
##
##   part       0..1: his mouth is open to say something (and then he doesn't)
##   smile      0..1    worry 0..1    stare true: he has forgotten to blink
##   still      true: his eye stays where it is, too
##
## It minds his coat as well: when he sits it lies over his knees and falls
## from there, and goes back to its pressed folds as he gets up.

const HOOD := 5.0            ## degrees his lid hangs lower than another man's

const CLOSED := 1.5          ## and how much further his lips are shut than the townspeople's

var part := 0.0
var hood := HOOD
var still := false
var _part := 0.0
var _coat: MeshInstance3D
var _sat := -1.0


func _ready() -> void:
	super()
	smile = 0.12
	_s = 0.12
	_wait = 3.0
	_coat = get_skeleton().get_node_or_null("town_mesh") as MeshInstance3D


## (his thighs say how far he has sat down)
func _limbs(sk: Skeleton3D) -> void:
	super(sk)
	if _coat == null or _coat.get_blend_shape_count() == 0:
		return
	var pel := sk.get_bone_global_pose(_b.Pelvis).basis.orthonormalized()
	var back := sk.get_bone_global_rest(_b.Pelvis).basis.orthonormalized() * pel.inverse()
	var up := sk.get_bone_global_rest(_b.T_SkF).basis.y.normalized()
	var fwd := sk.get_bone_global_rest(_b.T_SkF).basis.z.normalized()
	var most := 9.0
	for s: String in ["L", "R"]:
		var k := back * (sk.get_bone_global_pose(_b[s + "_Calf"]).origin - sk.get_bone_global_pose(_b[s + "_Thigh"]).origin)
		most = minf(most, atan2(k.dot(fwd), -k.dot(up)))
	var w := smoothstep(0.45, 1.25, most)
	if absf(w - _sat) > 0.002:
		_sat = w
		_coat.set_blend_shape_value(0, w)


func _look(delta: float) -> void:
	if still:
		_hop = maxf(_hop, 0.4)
		_eye_to = Vector2.ZERO
	var before := _wait
	super(delta)
	if _wait > before + 0.6 and not shut:       # (he has just blinked: it's a while to the next)
		_wait = maxf(_wait, 3.4 + 2.6 * randf())
	var u := 1.0 - _blink / 0.26
	var lid := smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.45, 1.0, u)) if _blink > 0.0 else 0.0
	if shut:
		lid = 1.0
	var sk := get_skeleton()
	for n: String in ["T_LidTL", "T_LidTR"]:
		sk.set_bone_pose_rotation(_b[n], sk.get_bone_pose_rotation(_b[n]) * Quaternion(Vector3.RIGHT, deg_to_rad(hood * (1.0 - lid))))
	_part = lerpf(_part, part, 1.0 - exp(-7.0 * delta))
	_put("T_Jaw", Vector3.RIGHT, deg_to_rad(maxf(6.5 * _mouth, 3.6 * _part) - CLOSED))
