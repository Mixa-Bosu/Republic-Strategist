class_name RidgeHeave
extends RefCounted
## Rook, down on a knee, gets both hands under a man who lies face down over
## another, one under his chest and one under his hip, and heaves him over: up
## on his side, a shove, and he goes over by himself, limp (Ragdoll).
##
##   var h := RidgeHeave.new(acts, lobe, way, floor_at, on)    way: from him to the man he heaves, and on; on: Ragdoll.lies_on
##   h.grips()              his hands go under him
##   h.heave()              and up with him
##   h.done_already()       or: it has happened before
##   h.tick(dt)             every frame; h.over: he has let go of him

const SECS := 1.5                ## up on his side
const TILT := 130.0              ## degrees
const LIES := 0.12               ## how high a shoulder or a hip is that lies on the ground
const GOES := 0.34               ## metres he is shoved along meanwhile
const SHOVE := 0.6               ## metres a second, and that is the last of it
const LEAST := 50.0              ## ... once he is that far up
const OFF := 95.0                ## degrees, Rook's hands are off him by then
const LAGS := 0.16               ## his hip comes after his shoulder
const ARM := 0.80                ## as far as Rook's palms get from his shoulder: then he lets go
const FLAT := 0.105              ## how far under a joint his chest and his belly are

signal landed(at: Vector3, speed: float)

const JOINTS := {"s": ["_upper", "s"], "h": ["_thigh", "h"]}      # shoulder and hip: on his rig, and on his Ragdoll

var man: VetFieldsMan
var him: RidgeFallen
var rag: Ragdoll
var _floor := Callable()
var _on: Array = []              # what he lies on (Ragdoll.lies_on)
var way := Vector3.FORWARD
var over := false                ## Rook's hands are off him
var _gone := false               # ... and he goes on over by himself
var _near := "l"
var _far := "r"
var _t := -1.0
var _from := {}                  # "s", "h" -> [where that joint of the near side was, and the far one]
var _knees := {}                 # his knees, from the hip he turns over
var _last := {}                  # "s", "h" -> [palm, fingers, the palm's way]


func _init(m: VetFieldsMan, who: RidgeFallen, way_: Vector3, floor_at: Callable, on := []) -> void:
	man = m
	him = who
	_floor = floor_at
	_on = on
	way = (way_ * Vector3(1, 0, 1)).normalized()
	if (who.rig.bone_pos("l_upper") - who.rig.bone_pos("r_upper")).dot(way) > 0.0:
		_near = "r"
		_far = "l"


func _joint(k: String, side: String) -> Vector3:
	if rag != null and rag._seen == 2:
		return rag.point(k + side)
	return him.rig.bone_pos(side + String(JOINTS[k][0]))


func grips(secs := 0.01) -> void:
	man.hand("r", _palm.bind("s"), secs)
	man.hand("l", _palm.bind("h"), secs)


func heave() -> void:
	_t = 0.0
	rag = him.drops(_floor)
	rag.lies_on = _on
	rag.landed.connect(landed.emit)


## All of it at once: he lies beside them, and nobody has seen how.
func done_already() -> void:
	heave()
	while rag._seen < 2:
		await man.rig.get_tree().process_frame
	while not _gone:
		tick(Ragdoll.STEP)
		rag.hurry(Ragdoll.STEP * 1.5)
	rag.hurry()


## He has done it: his right hand goes to his own thigh, his left one back to his knee.
func hands_back() -> void:
	man.let_go("l", 0.9)
	man.hand("r", _on_his_thigh, 0.8)


func _on_his_thigh() -> Array:
	var b := man.rig.global_basis.orthonormalized()
	var hip: Vector3 = man.rig.bone_pos("r_thigh")
	return [hip.lerp(man.rig.bone_pos("r_calf"), 0.45) + b.z * 0.10 - b.x * 0.05, (Vector3.DOWN + b.z * 0.5 + b.x * 0.35).normalized(), (-b.z + b.x * 0.3).normalized(), Vector3(-0.8, -0.3, -0.5), 0.2]


## The palm on him: [where, fingers, the palm's way, elbow (Rook's own space), grip].
func _palm(k: String) -> Array:
	var elbow := Vector3(-0.7 if k == "s" else 0.7, -0.5, -0.35)
	if not over:
		var c := _joint(k, _near)
		var s := (c - _joint(k, _far)).normalized()
		var up := ((_joint("s", "l") + _joint("s", "r")) - (_joint("h", "l") + _joint("h", "r"))).normalized()
		var n := up.cross(s).normalized()
		n = n if n.dot(way + Vector3.UP) > 0.0 else -n
		_last[k] = [c - s * (0.10 if k == "s" else 0.03) - n * FLAT, (-s + way * 0.25 + Vector3.DOWN * 0.45).normalized(), n]
	var l: Array = _last.get(k, [man.rig.global_position + way * 0.6 + Vector3.UP * 0.4, way, Vector3.UP])
	return [l[0], l[1], l[2], elbow, 0.22]


func tick(dt: float) -> void:
	if _t < 0.0 or _gone or rag._seen < 2:
		return
	if _from.is_empty():
		for k: String in ["s", "h"]:
			_from[k] = [rag.point(k + _near), rag.point(k + _far)]
		for side: String in [_near, _far]:
			_knees[side] = rag.point("k" + side) - rag.point("h" + _far)
	_t += dt
	var turned := 0.0
	for k: String in ["s", "h"]:
		var u := clampf((_t - (LAGS if k == "h" else 0.0)) / SECS, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u) * 0.6 + 0.4 * u * u
		var o: Vector3 = _from[k][0] - _from[k][1]
		var turn := deg_to_rad(TILT) * u
		# (his far side slides down off the man under him, the near one goes over it)
		var b: Vector3 = _from[k][1] + way * GOES * u
		b.y = lerpf(b.y, float(_floor.call(Vector2(b.x, b.z))) + LIES, smoothstep(0.45, 0.95, u))
		rag.holds(k + _far, b)
		rag.holds(k + _near, b + o.rotated(Vector3.UP.cross(way), turn))
		turned = maxf(turned, turn)
		if k == "h":               # (and his legs come along with his hips)
			for side: String in [_near, _far]:
				var knee := b + (_knees[side] as Vector3).rotated(Vector3.UP.cross(way), turn)
				knee.y = maxf(knee.y, float(_floor.call(Vector2(knee.x, knee.z))) + LIES)
				rag.holds("k" + side, knee)
	var too_far := false
	for e: Array in [["r", "s"], ["l", "h"]]:
		if _last.has(e[1]):
			too_far = too_far or man.rig.bone_pos(e[0] + "_upper").distance_to(_last[e[1]][0]) > ARM
	over = over or (too_far and turned > deg_to_rad(LEAST)) or turned > deg_to_rad(OFF)
	if turned > deg_to_rad(TILT - 3.0):
		rag.lets(way * SHOVE)
		_gone = true
