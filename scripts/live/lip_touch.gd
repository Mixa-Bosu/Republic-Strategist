class_name LipTouch
extends RefCounted
## A man's fingers go to a moustache that isn't there any more (the fire,
## story/side/hunker_fire.txt): up to where the curl of it stood beside his
## cheek, nothing; in along his lip to the middle of it, nothing; and there
## they stay until off(). (Casper, Dec 28: "When Hunker goes to touch his
## moustache he also misses his face and clips his nose". No clip knows where
## his face is: the fingertip is laid on it here, measured, and put right.)
## Everything in his head's own way round (x to his left, y up, z ahead), so
## his hand goes with his head as he looks round.

const UP := 1.05                             # seconds up to it, and down again
const DOWN := 1.15
const WAITS := 0.35                          # ... at the end of it, before he feels along his lip
const ALONG := 1.0                           # ... and to the middle
const OFF := 0.0075                          # metres the middle of his fingertip is off his skin: how thick it is
## The way of his fingertip, from beside the end of the curl to the middle of
## his lip: metres from Handlebar.LIP.
const WAY := [Vector3(-0.071, 0.012, -0.020), Vector3(-0.052, 0.003, -0.010), Vector3(-0.032, -0.001, -0.001), Vector3(-0.014, 0.0, 0.001), Vector3(0.001, 0.001, 0.001)]
const FINGERS := [Vector3(0.50, 0.80, -0.33), Vector3(0.62, 0.70, -0.35)]      # which way they point, there and there
const PALM := Vector3(0.10, -0.42, -0.90)
const ELBOW := Vector3(-0.62, -0.75, 0.22)
const BY := Vector3(-0.20, -0.10, 0.24)      # his hand comes up past here (from his lip): clear of his chin

var m: LiveMan
var u := 0.0
var on := true
var since := 0.0
var _way := Curve3D.new()


func _init(who: LiveMan) -> void:
	m = who
	for p in WAY:
		_way.add_point(p)


func off() -> void:
	on = false


func over() -> bool:
	return not on and u <= 0.0


## After everything else that poses him.
func apply(delta: float) -> void:
	var rig := m.man
	if rig == null or rig.skeleton() == null:
		return
	u = move_toward(u, 1.0 if on else 0.0, delta / (UP if on else DOWN))
	if u >= 1.0:
		since += delta
	if u <= 0.0:
		return
	var w := TrooperRig.ease(u)
	var in_ := TrooperRig.ease(clampf((since - WAITS) / ALONG, 0.0, 1.0))
	var head := rig.bone_moved("head")
	var turn := head.basis.orthonormalized()
	var lip := rig._to_model * Handlebar.LIP
	var p := _way.sample_baked(_way.get_baked_length() * in_)
	# (off his skin: ahead of his lip, out to the side of his cheek)
	var out := Vector3(0, 0, 1).slerp(Vector3(-0.72, 0, 0.69).normalized(), smoothstep(-0.02, -0.062, p.x))
	var at := head * (lip + p + out * OFF)
	var fingers := turn * (FINGERS[0] as Vector3).lerp(FINGERS[1], in_).normalized()
	var elbow := (ELBOW as Vector3)
	var low := rig.palm_point("r")
	var keep := rig._arm_as_is("r")
	var hinged := rig.hinged
	rig.hinged = {"r": true}
	var to := at - fingers * 0.1
	for i in 5:
		rig._reach("r", to, fingers, elbow, 0.0, turn * PALM)
		_hand()
		to += at - rig.finger_tip("r")
	if w < 0.999:
		var by := head * (lip + BY)
		to = low.lerp(by, w).lerp(by.lerp(to, w), w)
		rig._reach("r", to, fingers, elbow, 0.0, turn * PALM)
		_hand()
		for i in keep:
			rig._sk.set_bone_pose_rotation(i, rig._part_way(i, keep[i], rig._sk.get_bone_pose_rotation(i), smoothstep(0.0, 0.55, w)))
	rig.hinged = hinged


## His first finger nearly straight, the others a little less so each.
func _hand() -> void:
	m.man._grip("r", 0.22, 0.7)
	m.man.curl_finger("r", 3, 0.3)
	m.man.curl_finger("r", 4, 0.38)
