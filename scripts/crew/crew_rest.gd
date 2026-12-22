class_name CrewRest
extends RefCounted
## A clone on his back: asleep in a bunk while his shift is off (Casper:
## "others just find a spot or rotate shifts as we need 3 people awake at all
## times to man everything"), or hurt, on the medbay's table or in a bunk,
## till he's patched up (v0.93).
##
## He sits on the edge of the bunk, or stands by the table, and is down the
## next time you aren't looking; he gets up the same way. His helmet and his
## pack stand on the deck beside him meanwhile. CrewWalk calls `tick`,
## CrewBody `pose` instead of what it does for a man on his feet.

## How he lies: the clip and where in it, and where his model stands in the
## bed's own frame (x towards the pillow, y up, the middle of the mattress at
## its origin).
const LIES := "life/lie_down"
const LIES_AT := 0.995
const IN_BED := Vector3(-0.52, -0.08, 0.08)
const SLEEPERS := 2                  # as many as this are asleep at a time
const SLEEP := Vector2(150.0, 330.0)
const TIRED := Vector2(500.0, 900.0) # and seconds before the same man lies down again
const WAITS := 2.5                   # he sits there this long before he lies down

var walk: CrewWalk
var m: CrewWalk.Man
var place: Dictionary          # the bed
var down := false              # he's lying there
var hurt := false              # and not because he's tired
var leaving := false
var t := 0.0
var _hat: Node3D
var _pack: Node3D
var _look := 0.0               # radians his head is turned out of the pillow
var _axis := Vector3.UP
var _side := 0.0               # and which way it lolls while he sleeps
var _breath := randf() * 6.0


func _init(w: CrewWalk, man: CrewWalk.Man) -> void:
	walk = w
	m = man
	place = m.place
	hurt = w.hurt(m.id)
	_side = randf_range(0.25, 0.5) * (1.0 if randf() < 0.5 else -1.0)


## A frame of it. True when he's up again and can go.
func tick(delta: float) -> bool:
	t += delta
	if walk.watched(m) or m.held or m.busy:
		return leaving and not down and not m.held
	if not down and leaving:
		return true
	if not down and t > WAITS:
		lie()
	elif down and leaving:
		clear()
		return true
	return false


func lie() -> void:
	down = true
	var bed: Transform3D = place.bed
	m.rig.global_transform = bed * Transform3D(Basis(Vector3.UP, PI), IN_BED)
	m.yaw = m.rig.rotation.y
	if m.body != null:
		m.body.reset()
	_settle()
	_put_off()
	if not hurt:
		m.left = randf_range(SLEEP.x, SLEEP.y)


## Up again, all his things on.
func clear() -> void:
	if bare():
		Cast.bare.erase(m.id)
		Cast.eating.erase(m.id)
	for n: Node3D in [_hat, _pack]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_hat = null
	_pack = null
	if m.rig != null and is_instance_valid(m.rig):
		m.rig.wear(true, true)
		m.rig.lies_down(0.0)
		m.rig.clip_speed(1.0)
		m.rig.remove_meta("job")
		if down:
			m.rig.position = place.at
			m.yaw = CrewWalk._yaw_to(place.at, place.face)
			m.rig.rotation = Vector3(0, m.yaw, 0)
	if m.body != null and is_instance_valid(m.body):
		m.body.lying = null
		m.body.reset()
	down = false
	m.tired = randf_range(TIRED.x, TIRED.y)


## The same man in a new rig (his look changed).
func dress() -> void:
	if down:
		m.rig.wear(_hat == null, _pack == null)
		_settle()


## Is his helmet off?
func bare() -> bool:
	return _hat != null


func _settle() -> void:
	m.rig.set_meta("job", "rest")   # (he doesn't talk with his hands)
	m.clip = LIES
	m.rig.play_anim(LIES, 0.0, LIES_AT)
	m.rig.clip_speed(0.0)
	m.rig.lies_down(1.8)


func _put_off() -> void:
	var bed: Dictionary = place
	if _hat == null:
		_hat = _stand(m.rig.take_off("helmet"), bed.hat, place.face)
		if _hat != null:
			Cast.bare[m.id] = true
			Cast.eating[m.id] = true
	if _pack == null and m.rig.has_pack():
		_pack = _stand(m.rig.take_off("back"), bed.pack, place.face)
	m.rig.wear(_hat == null, _pack == null)


func _stand(n: Node3D, at: Vector3, face: Vector3) -> Node3D:
	if n == null:
		return null
	var room: Node3D = walk.room._dressing[{"bunk": "annex"}.get(place.room, place.room)]
	room.add_child(n)
	RoomDressing._set_layer(n, RoomDressing.ANNEX_LAYER)
	n.global_position = at
	n.global_rotation = Vector3(0, CrewWalk._yaw_to(place.at, face) + randf_range(-0.4, 0.4), 0)
	return n


## Where his head is, for his tag and his words.
func head() -> Vector3:
	return (place.bed as Transform3D) * Vector3(0.62, 0.16, 0.0)


## And the middle of him, for you to look at.
func middle() -> Vector3:
	return (place.bed as Transform3D) * Vector3(0.2, 0.0, 0.0)


## Is he asleep, so that you'd have to wake him?
func asleep() -> bool:
	return down and not hurt


## CrewBody's word on a man who's lying down: he breathes, and turns his head
## to whoever has something to say to him.
func pose(sk: Skeleton3D, body: CrewBody, delta: float) -> void:
	_breath += delta * (1.15 if asleep() else 1.7)
	if m.rig.armed:
		# His rifle's on the deck beside him, on its side.
		var on := (place.bed as Transform3D) * (Vector3(-0.64, 0, 0.6) if place.kind == "bunk" else Vector3(-0.85, 0, 0.0))
		m.rig.gun_put(m.rig.global_transform.affine_inverse() * Transform3D(Basis.looking_at(-place.bed.basis.x, place.bed.basis.z), Vector3(on.x, 0.04, on.z)))
	var world := sk.global_transform.basis.get_rotation_quaternion()
	var bed := (place.bed as Transform3D).basis.orthonormalized()
	if body.chest_bone() >= 0:
		body._twist(sk, world, body.chest_bone(), Quaternion(bed.z, 0.022 * sin(_breath)))
	var to := 0.0
	if asleep():
		_axis = bed.x
		to = _side
	elif body.gaze != Vector3.INF:
		var face := (m.rig.bone_moved("head").basis * Vector3(0, 0, 1)).normalized()
		var want := head().direction_to(body.gaze)
		var axis := face.cross(want)
		if axis.length() > 0.05:
			_axis = _axis.slerp(axis.normalized(), 1.0 - exp(-5.0 * delta)) if absf(_look) > 0.05 and _axis.dot(axis) > -0.9 else axis.normalized()
			to = minf(face.angle_to(want), 0.95)
	_look = lerpf(_look, to, 1.0 - exp(-3.5 * delta))
	if absf(_look) > 0.01:
		for e in body._neck:
			body._twist(sk, world, e[0], Quaternion(_axis.normalized(), _look * float(e[1])))
