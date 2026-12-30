class_name RidgeLying
extends RefCounted
## Fives-Two on the boards: how he lies there is the carry's (VetFieldsCarry),
## and this is what's alive of him. He breathes, short and not deep; his head
## goes round to whoever he talks to; his hand lies on his plate.
##
##   var l := RidgeLying.new(rig, ground)
##   l.lies(where)                  he lies there already
##   l.looks = func(): return point (or an empty Callable: at the sky)
##   l.tick(dt)

const BREATHS := 21.0            ## a minute
const ROUND := 52.0              ## degrees his head goes round, on the boards
const UP := 20.0                 ## and how far it comes up off them

var rig: TrooperRig
var ground: Callable
var carry: VetFieldsCarry
var looks := Callable()
var talks := 0.0                 ## 1: he says something
var _head := Vector3.ZERO        # how his head is turned by now (degrees), and how fast that changes
var _head_v := Vector3.ZERO
var _t := 0.0


func _init(r: TrooperRig, floor_at: Callable) -> void:
	rig = r
	ground = floor_at


func lies(where: Transform3D, by: VetFieldsMan) -> void:
	if carry == null:
		carry = VetFieldsCarry.new(by, rig, ground)
	carry.lying(where)


func down() -> bool:
	return carry != null and not carry.has and not carry._lie.is_empty() and float(carry.on.head) >= 1.0


func tick(dt: float) -> void:
	if not down() or dt <= 0.0:
		return
	_t += dt
	carry._pose_lost(dt)
	# In quicker than out, and it stops him short.
	var u := fposmod(_t * BREATHS / 60.0, 1.0)
	var b := sin(PI * smoothstep(0.0, 0.42, u)) if u < 0.21 else cos(PI * 0.5 * smoothstep(0.21, 0.80, u))
	b = clampf(b, 0.0, 1.0)
	rig.nudge("spine", -0.7 * b)
	rig.nudge("chest", -1.9 * b)
	var to := Vector3(2.0, 0.0, 0.0)
	if looks.is_valid():
		var x := rig.bone_moved("chest").basis.orthonormalized()
		var d := x.inverse() * ((looks.call() as Vector3) - rig.bone_pos("head")).normalized()
		to = Vector3(clampf(-rad_to_deg(asin(clampf(d.y, -1.0, 1.0))), -8.0, UP), clampf(rad_to_deg(atan2(d.x, maxf(d.z, 0.05))), -ROUND, ROUND), 0.0)
		to.z = -to.y * 0.12
	to += Vector3(1.4 * sin(_t * 0.7) + 1.6 * b + talks * 1.2 * sin(_t * 5.1), 1.5 * sin(_t * 0.43 + 1.0), 0.0)
	dt = minf(dt, 0.05)
	_head_v += ((to - _head) * 22.0 - _head_v * 9.4) * dt
	_head += _head_v * dt
	rig.nudge("head", _head.x, _head.y, _head.z)
