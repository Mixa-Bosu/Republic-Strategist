class_name RidgeNoises
extends RefCounted
## What there is to hear on the long way out along the wire: the wrecks settling,
## a dead tree that gives, and at night somebody walking a little way off, who
## stops. tick() it with where you are.

const WOOD := [Vector2(14.0, -13.0), Vector2(47.0, 15.0)]      # from corner to corner

## [where it comes from, as far as one hears it, what, dB, pitch, from how many seconds to how many between them]
var _things: Array = []
var _next: Array = []
var _steps := 0
var _step_t := 14.0
var _walker := Vector3.ZERO
var _way := Vector3.ZERO
var place: Node3D
var night := false


func _init(p: Node3D, dark: bool) -> void:
	place = p
	night = dark
	_things = [
		[place.TANK, 17.0, "hull_settles", -11.0, 0.72, 11.0, 24.0],
		[place.GUNSHIP, 24.0, "hull_settles", -8.0, 0.58, 9.0, 19.0],
		[place.GUNSHIP, 20.0, "wreck_door_sticks", -17.0, 0.62, 16.0, 34.0],
	]
	for e: Array in _things:
		_next.append(randf_range(1.0, 5.0))
	_next.append(randf_range(2.0, 6.0))


func tick(dt: float, you: Vector3) -> void:
	for i in _things.size():
		var e: Array = _things[i]
		if Vector2(you.x, you.z).distance_to(e[0]) > float(e[1]):
			continue
		_next[i] -= dt
		if _next[i] <= 0.0:
			_next[i] = randf_range(e[5], e[6])
			Sfx.play_from(e[2], place, _on(e[0], 1.6), e[3], 0.10, e[4], -4.0)
	if you.x > WOOD[0].x - 6.0 and you.x < WOOD[1].x:
		_next[-1] -= dt
		if _next[-1] <= 0.0:
			_next[-1] = randf_range(8.0, 19.0)
			var a := randf() * TAU
			var p := (Vector2(you.x, you.z) + Vector2.from_angle(a) * randf_range(9.0, 17.0)).clamp(WOOD[0], WOOD[1])
			Sfx.play_from("floor_groan", place, _on(p, 3.0), -15.0, 0.16, 0.66, -6.0)
	if night:
		_somebody(dt, you)


## Five to nine steps, out to one side and going your way. And then none.
func _somebody(dt: float, you: Vector3) -> void:
	_step_t -= dt
	if _step_t > 0.0:
		return
	if _steps <= 0:
		_steps = randi_range(5, 9)
		var side := 1.0 if randf() < 0.5 else -1.0
		_walker = you + Vector3(randf_range(-7.0, 3.0), 0.0, side * randf_range(11.0, 15.0))
		_way = Vector3(1.0, 0.0, -side * 0.15).normalized() * 0.62
	Sfx.play_from("step_b1", place, _on(Vector2(_walker.x, _walker.z), 0.1), -12.0, 0.10, 0.78, -6.0)
	_walker += _way
	_steps -= 1
	_step_t = randf_range(0.56, 0.64) if _steps > 0 else randf_range(24.0, 46.0)


func _on(p: Vector2, high: float) -> Vector3:
	return Vector3(p.x, place.lie(p.x, p.y) + high, p.y)
