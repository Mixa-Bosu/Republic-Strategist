class_name BrigWalk
extends RefCounted
## Somebody is handed over: two of the guard come to his cell, the shield goes
## down, and he walks between them out through the hangar to the lift. The first
## of them rides up with him, the other goes back to his post (BrigDesk.home).
##
## The guards walk by themselves (CrewWalk.go), only never further from him than
## a few steps (Man.most). He goes where the first one went. With nobody free to
## take him he stays where he is until you look away.

enum {CALL, COME, OPEN, RISE, WALK, RIDE, STAND}

const PATIENCE := 8.0            # seconds to wait for two of them to have time
const COMING := 14.0             # and for them to get there, or more if it's a long way
const RISES := 1.15              # to get up off the bunk
const GAIT := "walk/officer"     # his hands stay behind his back
const WAITS := "walk/parade"
const BEHIND := 1.0              # metres he keeps from the one ahead
const FAR := 2.3                 # and how far the two of them let him fall behind
const YOU := 0.95                # you're in his way
const GIVES_UP := 7.0            # seconds, then he walks past you anyway

var desk: BrigDesk
var rig: TrooperRig
var i := 0                       # his cell
var state := CALL
var lead: CrewWalk.Man
var rear: CrewWalk.Man
var _sits := false
var _t := 0.0
var _coming := COMING
var _x := Transform3D()          # the cell, in the world
var _way := PackedVector2Array()
var _total := 0.0
var _gone := 0.0
var _out := 0.0                  # how much of his way lies before the first guard's
var _speed := 0.0
var _yaw := 0.0
var _clip := ""
var _held := 0.0
var _lit := BrigRoom.LAYER
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _in := false
var _aside := false


static func begin(d: BrigDesk, gone: Dictionary) -> BrigWalk:
	var w := BrigWalk.new()
	w.desk = d
	w.i = gone.i
	w.rig = gone.rig
	w._sits = BrigFolk.sits(gone.who)
	w._x = Transform3D(Basis.IDENTITY, d._base()) * (d.cells.rows[w.i].x as Transform3D)
	return w


## False once he's gone.
func tick(delta: float) -> bool:
	var room := desk.room
	if not is_instance_valid(rig) or room._deck != "hangar" or not room.walking or (lead != null and (lead.rig == null or rear.rig == null)):
		stop()
		return false
	_t += delta
	match state:
		CALL:
			if room._ui_busy():
				_t = 0.0
			elif _call():
				_next(COME)
			elif _t > PATIENCE:
				_next(STAND)
		COME:
			if _t > _coming and not (_near(lead) and _near(rear)):
				_give_up()
			elif (_there(lead) and _there(rear)) or _t > _coming:
				desk.cells.open(i, true)
				Sfx.play_near("cell_key", desk.key_of(i), 0.0, 1.0, 9.0)
				_next(OPEN)
		OPEN:
			if _t > 0.75:
				_own()
				_next(RISE)
		RISE:
			if _sits:
				var k := smoothstep(0.0, 1.0, _t / RISES)
				rig.global_position = _from.lerp(_to, k)
				if _t < RISES:
					_shade(true)
					return true
			_set_off()
			_next(WALK)
		WALK, RIDE:
			_walk(delta)
			if state == RIDE and lead.leg == "away":
				stop()
				return false
		STAND:
			if not desk.here() or _unseen():
				stop()
				return false
	if state < STAND:
		_show()
	else:
		_shade(true)
	return true


func _next(s: int) -> void:
	state = s
	_t = 0.0


## Two of them who have time: police before the others, their commander last.
func _call() -> bool:
	var door := _x * Vector3(0, 0, -0.8) - desk._base()
	if absf(BrigRoom.floor_at(Vector2(door.x, door.z)) - door.y) > 0.5:
		return false      # (cell 15: they don't go over the way in)
	var room := desk.room
	var free := (room._roam.men as Dictionary).values().filter(func(m: CrewWalk.Man) -> bool:
		return m.rig != null and m.life.has("duty") and m.deck == "hangar" and m.doing == CrewWalk.STAY and not m.held and not m.busy \
			and BrigRoom.has(m.rig.position) and not room._roam.hurt(m.id) and not room._roam.braced(m))
	if free.size() < 2:
		return false
	var plan: CrewPaths = room._roam._plans.get("hangar")
	var far := {}
	for m in free:
		var there: float = m.rig.position.distance_to(_x.origin) if not BrigRoom.tall else CrewPaths.length(plan.way(m.pos(), Vector2(door.x, door.z) + Vector2(desk._base().x, desk._base().z)))
		far[m] = (100.0 if int(m.life.duty) == 0 else 0.0) + (20.0 if m.rifle == null else 0.0) + there
	free.sort_custom(func(a, b): return far[a] < far[b])
	# The first stands on the side they'll leave by.
	var step: Vector3 = room._lift_of("hangar").step
	var before := _x * Vector3(0, 0, -1.2)
	var way := plan.way(plan.nearest(Vector2(before.x, before.z)), Vector2(step.x, step.z))
	if way.is_empty():
		return false
	var on := CrewPaths.at(way, 1.2)
	var side := 1.0 if (_x.affine_inverse() * Vector3(on.x, before.y, on.y)).x > 0.0 else -1.0
	var a: CrewWalk.Man = free[0]
	var b: CrewWalk.Man = free[1]
	if (_x.affine_inverse() * a.rig.position).x * side < (_x.affine_inverse() * b.rig.position).x * side:
		a = free[1]
		b = free[0]
	if not _send(a, _x * Vector3(side * 1.25, 0, -0.95)) or not _send(b, _x * Vector3(side * -1.25, 0, -0.95)):
		for m in [a, b]:
			m.busy = false
		return false
	lead = a
	rear = b
	_coming = maxf(COMING, maxf(a.total, b.total) / 1.1 + 5.0)
	return true


func _send(m: CrewWalk.Man, at: Vector3, face := Vector3.INF, called := "the cell door") -> bool:
	var plan: CrewPaths = desk.room._roam._plans.get("hangar")
	var p := plan.nearest(Vector2(at.x, at.z))
	m.busy = true
	return desk.room._roam.go(m, {"name": "%s %s" % [called, m.id], "room": "brig" if BrigRoom.has(at) else "hangar", "deck": "hangar",
		"at": Vector3(p.x, desk._base().y + BrigRoom.floor_at(p), p.y), "face": _x * Vector3(0, 0, 0.4) if face == Vector3.INF else face, "kind": "stand", "guard": true}.merged(_with_rifle(m)))


## They can't get to him: they go back, and he stays where he is.
func _give_up() -> void:
	for m in [lead, rear]:
		m.busy = false
		desk.home.append([m, 1.0])
	lead = null
	rear = null
	_next(STAND)


func _near(m: CrewWalk.Man) -> bool:
	return m.deck == "hangar" and m.rig.position.distance_to(_x.origin) < 4.0


func _there(m: CrewWalk.Man) -> bool:
	return m.doing == CrewWalk.STAY or m.doing == CrewWalk.TURN and m.rig.position.distance_to(m.place.at) < 0.3


## From here on he's ours to move.
func _own() -> void:
	var habit := rig.get_node_or_null("Time")
	if habit != null:
		habit.still = true
	var face := VetFolk.face(rig)
	if face != null:
		face.look = Vector2.ZERO
	rig.reparent(desk.room, true)
	_yaw = rig.global_rotation.y
	_from = rig.global_position
	_to = _from + rig.global_basis.z.normalized() * 0.46
	if _sits:
		rig.play_anim("walk/parade", 0.95)
		_clip = WAITS


## Out of his cell, and then the way the first of them goes.
func _set_off() -> void:
	var at := rig.global_position
	_way = PackedVector2Array([Vector2(at.x, at.z)])
	var l := _x.affine_inverse() * at
	if absf(l.x) > 0.25:
		_add(_x * Vector3(0, 0, 0.95))
	_add(_x * Vector3(0, 0, -0.55))
	_total = CrewPaths.length(_way)
	_out = _total


func _add(p: Vector3) -> void:
	_way.append(Vector2(p.x, p.z))


func _walk(delta: float) -> void:
	var room := desk.room
	var at := Vector2(rig.position.x, rig.position.z)
	var l := _x.affine_inverse() * rig.global_position
	if lead.place.deck == "hangar" and l.z < 0.75:
		_lead_on()
	if lead.place.deck != "hangar":
		# (a crumb wherever the first one has been)
		var p := lead.pos()
		if lead.doing == CrewWalk.WALK and _way[-1].distance_to(p) > 0.2:
			_way.append(p)
			_total += _way[-2].distance_to(p)
		if lead.leg == "in" and not _aside:
			# (he leaves him room in there)
			_aside = true
			var spot: Vector3 = (room._lift_of("hangar").car as Vector3) + Vector3(-0.42, 0, 0.16)
			lead.way[-1] = Vector2(spot.x, spot.z)
			lead.total = CrewPaths.length(lead.way)
		if state == WALK and lead.doing == CrewWalk.RIDE:
			_into_lift()
	if rear.place.name.begins_with("the cell") and _gone > _out + 0.6:
		var lift: Dictionary = room._lift_of("hangar")
		_send(rear, (lift.step as Vector3) + Vector3(1.45, 0, 0.1), lift.car, "the lift")
	if i in desk.cells.leaves and _gone > _out + 1.6:
		desk.cells.leave(i, false)
		desk.close(i)
	# How fast: a few steps behind him, and not into you.
	var ahead := at.distance_to(lead.pos())
	var want := clampf((ahead - BEHIND) * 1.7, 0.0, 1.35) if state == WALK else 0.85
	if _gone < _out and state == WALK:
		want = 0.95
	want = minf(want, sqrt(2.0 * maxf(0.0, _total - _gone)) + 0.02)
	var to := CrewPaths.smooth(_way, minf(_gone + 0.25, _total), _total)
	var now := CrewPaths.smooth(_way, _gone, _total)
	var dir := (to - now).normalized() if to.distance_to(now) > 0.01 else Vector2(sin(_yaw), cos(_yaw))
	var you := Vector2(room._walk.pos.x, room._walk.pos.z) - at
	var blocked := absf(room._walk.pos.y - rig.position.y) < BrigUpper.HALFWAY and you.dot(dir) > 0.0 and you.length() < YOU + 0.25 and absf(you.dot(Vector2(-dir.y, dir.x))) < 0.5
	if blocked and _held < GIVES_UP:
		_held += delta
		want = 0.0
		if _speed < 0.1:
			room._roam.asks.held_up(lead, delta)
	elif not blocked:
		_held = maxf(0.0, _held - delta * 2.0)
	lead.most = INF if lead.leg != "" else clampf((FAR - ahead) * 2.0, 0.0, 2.0)
	rear.most = clampf((rear.pos().distance_to(at) - 1.05) * 1.7, 0.0, 1.5)
	_speed = move_toward(_speed, want, delta * (3.0 if want < _speed else 1.8))
	var off := absf(angle_difference(_yaw, atan2(dir.x, dir.y)))
	if _gone < _total - 0.03 and (_speed > 0.03 or want > 0.0):
		_yaw += clampf(angle_difference(_yaw, atan2(dir.x, dir.y)), -3.4 * delta, 3.4 * delta)
		_gone = minf(_gone + _speed * clampf(1.25 - off / 1.1, 0.1, 1.0) * delta, _total)
	elif state == RIDE:
		_in = true
		_yaw += clampf(angle_difference(_yaw, float(room._lift_of("hangar").out_yaw) + PI), -2.6 * delta, 2.6 * delta)
	if state == RIDE and not _in and _gone > _total - 0.12:
		_in = true
	if state == RIDE and not _in:
		lead.t = 0.0          # (the doors wait for him)
	var p := CrewPaths.smooth(_way, _gone, _total)
	var y := _x.origin.y + BrigRoom.SILL if l.z > 0.0 and l.z < 3.0 and absf(l.x) < 1.4 else desk._base().y + BrigRoom.floor_at(p)
	rig.position = Vector3(p.x, lerpf(rig.position.y, y, 1.0 - exp(-14.0 * delta)), p.y)
	rig.rotation = Vector3(0, _yaw, 0)
	var going := _speed > 0.12
	if (GAIT if going else WAITS) != _clip:
		_clip = GAIT if going else WAITS
		rig.play_anim(_clip, 0.4, 0.1 if going else -1.0)
	rig.clip_speed(clampf(_speed / (float(CrewLife.GAITS.officer[0]) * rig.scale.y), 0.45, 1.4) if going else 1.0)


## The first of them sets off for the war room.
func _lead_on() -> void:
	var roam: CrewWalk = desk.room._roam
	var some := roam.places.filter(func(p): return p.room == "war" and p.kind == "stand" and not p.has("jobs") and not p.has("guard") and not roam._taken(p, lead))
	var to: Dictionary = (some.pick_random() as Dictionary).duplicate() if not some.is_empty() else {}
	if to.is_empty():
		return
	to.guard = true
	to.merge(_with_rifle(lead), true)
	roam.go(lead, to)


## (Only if it's in his hands: he doesn't go and fetch it first.)
static func _with_rifle(m: CrewWalk.Man) -> Dictionary:
	return {"watch": true} if m.rifle != null and m.rifle.has else {}


## In beside him.
func _into_lift() -> void:
	state = RIDE
	var lift: Dictionary = desk.room._lift_of("hangar")
	var at := Vector2(rig.position.x, rig.position.z)
	_way = PackedVector2Array([at])
	if at.distance_to(Vector2(lift.step.x, lift.step.z)) > 0.4 and at.y < lift.step.z:
		_add(lift.step)
	_add((lift.car as Vector3) + Vector3(0.45, 0, -0.10))
	_total = CrewPaths.length(_way)
	_gone = 0.0
	_out = 0.0


## Lit by the room he's in, and drawn when that is.
func _show() -> void:
	if state < RISE:
		_shade(true)
		return
	var there := BrigRoom.has(rig.position)
	var lit := BrigRoom.LAYER if there else 1
	if lit != _lit:
		_lit = lit
		RoomDressing._set_layer(rig, lit)
	rig.visible = (desk.info.brig as Node3D).visible or not there
	_shade(there)


func _shade(there: bool) -> void:
	if rig.is_visible_in_tree():
		desk.room._roam.shade_under(rig, "brig" if there else "hangar")


func _unseen() -> bool:
	var cam: Camera3D = desk.room._camera
	return not cam.is_position_in_frustum(_x * Vector3(0, 1.2, 1.0))


## Is he that near to there?
func near(p: Vector2, reach: float) -> bool:
	return state >= WALK and state < STAND and is_instance_valid(rig) and Vector2(rig.position.x, rig.position.z).distance_to(p) < reach


## [where, how he's moving], for the crew to walk round.
func body() -> Array:
	if state < WALK or state >= STAND or not is_instance_valid(rig):
		return []
	return [Vector2(rig.position.x, rig.position.z), Vector2(sin(_yaw), cos(_yaw)) * _speed]


## He's off the ship, or you are elsewhere: both of them go back.
func stop() -> void:
	if is_instance_valid(rig):
		rig.queue_free()
	desk.cells.leave(i, false)
	desk.close(i)
	for m in [lead, rear]:
		if m != null:
			m.busy = false
			m.most = INF
			desk.home.append([m, 1.2 if m == rear else 3.5])
	lead = null
	rear = null
