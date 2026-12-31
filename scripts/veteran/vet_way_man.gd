class_name VetWayMan
extends VetFieldsMan
## One of your two on the way round the gate: low, from one hiding place to
## the next, down on his heels behind it, and the other one brings you on with
## his hand. The walking, the turning and his boots are VetFieldsMan's; here he
## does it bent over, his hands off the ground and off a rifle he hasn't got in
## them.
##
##   var m := VetWayMan.new(rig, floor)     then m.low = true, m.go(points, yaw)
##   m.beckon()                             one wave: come on

const STEP := "loco/walk_crouching_forward"
const COVERS := 2.13             # metres a second his boots go by in that clip
const LANDS := 0.28              # how far into it his left boot comes down
const DOWN := "melee/haunches"
const COME := "board/knee_signal"

var low := false: set = _set_low
var treads := Callable()         # how high the floor is under a boot
var room := Callable()           # (from, to) -> bool: is there nothing solid between two points?
var _come := 0.0                 # seconds left of a wave


func _init(r: TrooperRig, ground := Callable(), boots := Callable()) -> void:
	super(r, ground)
	treads = boots
	own()
	learn(r)
	gait = "plain"
	pace = 1.15


func own() -> void:
	super()
	if body != null:
		body.floor_at = treads


## The clip under the name the walks are looked up by, his left boot coming
## down at its start as in all of them.
static func learn(r: TrooperRig) -> void:
	if r._player == null or not r._player.has_animation(STEP) or not r._player.has_animation_library("walk"):
		return
	var lib := r._player.get_animation_library("walk")
	if not lib.has_animation("low"):
		lib.add_animation("low", VetFieldsMan.begins_at(r._player.get_animation(STEP), LANDS))


func _set_low(on: bool) -> void:
	if low == on:
		return
	low = on
	gait = "low" if on else "plain"
	stand = DOWN if on else "gest/idle_neutral"
	pace = 1.55 if on else 1.15
	step_db = -16.0 if on else -8.0
	if on:
		hand("r", _hangs.bind("r"), 0.5)
		hand("l", _hangs.bind("l"), 0.5)
	else:
		let_go("r")
		let_go("l")
	if doing == STAY:
		play(stand, 0.7)


## Where a hand is as he goes along bent over: before his hip, his arm bent,
## the one forward while the other boot is.
func _hangs(s: String) -> Array:
	var g := rig.global_transform
	var inv := g.affine_inverse()
	var k := rig.size()
	var out := 1.0 if s == "l" else -1.0
	var hip := inv * rig.bone_pos("pelvis")
	var chest := inv * rig.bone_pos("chest")
	var by := (inv * rig.bone_pos("r_foot")).z - (inv * rig.bone_pos("l_foot")).z
	var p := Vector3(hip.x + out * 0.25 * k, lerpf(hip.y, chest.y, 0.34), maxf(hip.z, chest.z - 0.1) + (0.17 + out * by * 0.13) * k)
	var b := g.basis.orthonormalized()
	return [g * p, b * Vector3(-out * 0.22, -0.42, 0.88).normalized(), b * Vector3(-out * 0.92, -0.35, -0.1).normalized(), Vector3(out * 0.7, -0.35, -0.6), 0.45]


## Down on his heels his knees go out half a metre before him: with a wall on
## that side he turns round by the other.
func _round(by: float) -> float:
	if not room.is_valid() or absf(by) < 1.9:
		return by
	var other := by - signf(by) * TAU
	return other if _knocks(other) < _knocks(by) else by


func _knocks(by: float) -> int:
	var n := 0
	var from := rig.global_position + Vector3(0, 0.4, 0)
	for i in 13:
		var a := yaw + by * i / 12.0
		if not room.call(from, from + Vector3(sin(a), 0, cos(a)) * 0.62):
			n += 1
	return n


func beckon() -> void:
	_come = 2.2
	play(COME, 0.35, 0.0)


func tick(delta: float) -> void:
	super(delta)
	if doing == WALK and rig.anim == "walk/low":
		var v := maxf(speed, 0.15) / COVERS
		var stride := clampf(0.42 + 0.42 * v, 0.45, 0.85)
		if body != null and is_instance_valid(body):
			body.stride = stride
		rig.clip_speed(clampf(v / stride, 0.35, 1.7))
	if not low:
		return
	# (on his heels, or with a hand up, his hands are where the clip has them)
	var own_ := doing == STAY and rig.anim in [DOWN, COME]
	for s in ["r", "l"]:
		var h: Dictionary = _hands.get(s, {})
		var on: bool = not h.is_empty() and float(h.goal) > 0.0
		if own_ and on:
			let_go(s, 0.45)
		elif not own_ and not on:
			hand(s, _hangs.bind(s), 0.4)
	if _come > 0.0:
		_come -= delta
		if (_come <= 0.0 or doing != STAY) and rig.anim == COME:
			_come = 0.0
			if doing == STAY:
				play(DOWN, 0.5)


func waving() -> bool:
	return _come > 0.0
