class_name BrigFolk
extends RefCounted
## The people who can end up in the brig (Brig.held), each as a figure:
## officers and lords of the other side, in what they were taken in. They are
## made like the townspeople (VetFolk): assets/models/town_NAME.scn with a head
## of their own; the cloth under their coats is one of the town's.
##
##   var r := BrigFolk.make(cell, held_row, at)

## looks: his own top, legs, boots, shirt, hands, then trim, leather, metal,
## boots, second cloth, marks.
const WHO := {
	"vorrak": {"id": "vorrak", "cloth": "friend", "size": 0.985, "dust": 0.0, "hands": GLOVES, "looks": [
		["3c4552", "262a31", "17171a", "3c4552", "17171a", "3c4552", "1b1b1e", "9a9384", "17171a", "272c35", "8c3a22"]]},
	"kessin": {"id": "kessin", "cloth": "step", "size": 1.0, "dust": 0.0, "hands": GLOVES, "looks": [
		["33302f", "26262a", "1a1716", "33302f", "201c1a", "33302f", "201c1a", "a5926a", "1a1716", "57231f", "45191b"]]},
	"teske": {"id": "teske", "cloth": "clerk", "size": 0.98, "dust": 0.1, "looks": [
		["4a4038", "2c2a29", "1a1716", "4a4038", "201c1a", "4a4038", "241d18", "8d8778", "1a1716", "332c27", "a4501f"]]},
	"vessimo": {"id": "vessimo", "cloth": "clerk", "size": 1.0, "dust": 0.0, "skin": Vector3.ONE, "hands": Vector3(0.62, 0.8, 0.8), "looks": [
		["3c2f3d", "2b2630", "1c191c", "3c2f3d", "4a3b2c", "3c2f3d", "2a2320", "9c7f48", "1c191c", "54412c", "6d5430"]]},
	"uln": {"id": "uln", "cloth": "clerk", "size": 1.02, "dust": 0.0, "skin": Vector3.ONE, "hands": Vector3(0.66, 0.5, 0.43), "looks": [
		["3c4552", "262a31", "17171a", "3c4552", "17171a", "3c4552", "1b1b1e", "9a9384", "17171a", "272c35", "8c3a22"]]},
	"karn": {"id": "karn", "cloth": "clerk", "size": 1.1, "dust": 0.0, "skin": Vector3.ONE, "hands": Vector3(0.88, 1.0, 1.05), "looks": [
		["24393b", "1f2426", "151617", "24393b", "4a3b2c", "24393b", "1d1f20", "a89c82", "151617", "1b2628", "1b2628"]]},
}
const GLOVES := Vector3(0.12, 0.14, 0.16)
const LIFT := [0.8, 1.4, 1.9, 1.0, 1.2, 1.7, 0.0, 0.0]        # what lies over what (VetFolk.LIFT)


## How each of them passes the time: the clips he goes through ([clip, least,
## most seconds]), and what he does now and then in between.
const WAYS := {
	"vorrak": {"clips": [["walk/parade", 20.0, 36.0], ["gest/idle_neutral", 9.0, 16.0]], "now": ["gest/look_away", "gest/sigh"]},
	"kessin": {"clips": [["walk/folded", 20.0, 36.0], ["walk/chin", 10.0, 18.0]], "now": ["gest/dismissing", "gest/look_away"]},
	"teske": {"clips": [["gest/idle_neutral", 8.0, 14.0], ["walk/akimbo", 8.0, 14.0], ["gest/weight_shift", 9.0, 9.4]], "now": ["gest/angry", "gest/annoyed_shake", "gest/hands_forward"]},
	"vessimo": {"clips": [["sitting_idle", 20.0, 40.0]], "sits": true},
	"uln": {"clips": [["gest/weight_shift", 9.0, 18.8], ["walk/at_ease", 14.0, 26.0]], "now": ["gest/look_away"]},
	"karn": {"clips": [["walk/chin", 16.0, 30.0], ["walk/parade", 14.0, 26.0]], "now": ["gest/thoughtful_shake", "gest/long_nod"]},
	"renn": {"clips": [["walk/parade", 30.0, 60.0], ["unarmed_idle", 12.0, 20.0]]},
}


static func make(up: Node3D, h: Dictionary, at: Transform3D) -> TrooperRig:
	var r: TrooperRig
	if h.id == "renn":
		r = VetAboardRenn.make(up, at)
	else:
		var w: Dictionary = (WHO.get(h.id, WHO.teske) as Dictionary).duplicate()
		w.lift = LIFT
		r = VetFolk.person(up, at, w)
	var t := Habit.new()
	t.name = "Time"
	t.rig = r
	t.way = WAYS.get(h.id, WAYS.teske)
	r.add_child(t)
	return r


static func sits(h: Dictionary) -> bool:
	return WAYS.get(h.id, {}).get("sits", false)


## One of the Coruscant Guard on watch, `k` for which.
static func coruscant(up: Node3D, _k: int) -> TrooperRig:
	var r := TrooperRig.create(1.8, Color.WHITE, Cast.look_of("guardsman"), true)
	r.both_hands = true
	r.anim_set = "hub"
	r.anim = CrewRifle.WATCH
	up.add_child(r)
	return r


## What he does all day: his clips, a gesture now and then, and when you come
## up to his cell his head and his eyes go with you.
class Habit extends Node:
	const NEAR := 4.2
	const MOST := 48.0                # degrees his head goes round
	var rig: TrooperRig
	var way := {}
	var still := false                # somebody else has him now
	var _wait := randf_range(6.0, 14.0)
	var _to := Vector2.ZERO           # his head: round to his left, down

	func _ready() -> void:
		process_priority = 20         # (after his clip)
		rig.play_cycle(way.clips, 0.0)

	func _process(delta: float) -> void:
		if still:
			return
		var want := Vector2.ZERO
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(rig.global_position) < NEAR:
			var eyes := rig.global_position + Vector3.UP * (rig.height() * (0.66 if way.get("sits", false) else 0.92))
			var d := rig.global_basis.orthonormalized().inverse() * (cam.global_position - eyes)
			var round := rad_to_deg(atan2(d.x, d.z))
			if absf(round) < 100.0:
				want = Vector2(clampf(round, -MOST, MOST), clampf(rad_to_deg(-atan2(d.y, Vector2(d.x, d.z).length())), -14.0, 14.0))
		_to = _to.lerp(want, 1.0 - exp(-3.2 * delta))
		if _to.length() > 0.2:
			rig.nudge("head", _to.y * 0.8, _to.x * 0.8)
			var face := VetFolk.face(rig)
			if face != null:
				face.look = Vector2(clampf(want.x - _to.x * 0.8, -16.0, 16.0), clampf(want.y - _to.y * 0.8, -6.0, 8.0))
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(12.0, 26.0)
			if way.has("now") and not rig.is_gesturing():
				rig.gesture((way.now as Array).pick_random(), 0.45)
