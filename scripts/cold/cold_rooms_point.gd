extends SkeletonModifier3D
## A hand that points: the first finger straight, the others shut, for as long
## as ShipHands has that hand at `what`. (ShipHands shuts a hand as one, and
## half shut at the end of an arm held out it hangs like a sleepwalker's.)
##
##   const ColdPoint := preload("res://scripts/cold/cold_rooms_point.gd")
##   ColdPoint.on(hands, "r", "legs")

const TAKES := 0.35

var hands: ShipHands
var s := "r"
var what := ""
var _w := 0.0


static func on(h: ShipHands, side: String, job: String) -> void:
	var p = load("res://scripts/cold/cold_rooms_point.gd").new()
	p.hands = h
	p.s = side
	p.what = job
	p.name = "Points"
	h.rig.skeleton().add_child(p)      # (after ShipHands: the last word on his fingers)


func _process_modification_with_delta(delta: float) -> void:
	if hands == null or not is_instance_valid(hands.rig):
		return
	var at_it := hands.does(s) == what
	_w = move_toward(_w, 1.0 if at_it else 0.0, clampf(delta, 0.0, 0.05) / TAKES)
	if _w <= 0.0:
		return      # (it stays on him, idle: taken off, the skeleton shows his bare clip for one frame, a twitch of his head)
	var rig := hands.rig
	var sk := rig.skeleton()
	var was := {}
	for i: int in rig._fist_shut.get(s, {}):
		was[i] = sk.get_bone_pose_rotation(i)
	rig._grip(s, 0.92, 1.0)
	rig.curl_finger(s, 1, -0.38)      # (as the model holds it it hangs a little)
	var e := TrooperRig.ease(_w)
	for i: int in was:
		sk.set_bone_pose_rotation(i, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), e))
