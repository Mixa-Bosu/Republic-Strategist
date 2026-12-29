class_name OwnClimb
extends RefCounted
## You on the hangar's ladder, seen out of your own eyes: a real man climbs it
## (FlightMan, who is you with his head off, as LiveBody does it), and the view
## sits where his eyes are. So your own gloves take hold of the rungs in front
## of you and your boots are on the ones below.
##
##   own.ready()                 made while nobody looks (dressing him takes a moment)
##   own.start(way, walk)        1 up, -1 down, from where you stand
##   own.tick(dt, walk) -> bool  true while it goes on; moves the walker

const HASTE := 1.3             ## you are in more of a hurry than he is
const NECK := Vector3(0, 0.10, 0.15)      ## from his head's bone to his eyes: up, ahead

var room: Node3D
var man: FlightMan
var rig: TrooperRig
var way := 0
var t := 0.0
var on_step := Callable()
var _place: LivePlace
var _eye := Vector3.ZERO
var _from := Vector3.ZERO      # your eyes as you began
var _yaw := 0.0
var _pitch := 0.0
var _off := 0.0                # how far the end of it is on, 0 to 1
var _over := false
var _stands := Vector3.ZERO    # and where you are then


func _init(r: Node3D) -> void:
	room = r


func ready() -> void:
	if is_instance_valid(rig):
		return
	rig = LiveStage.dressed("you", LiveLooks.you())
	rig.name = "YouClimbing"
	rig.anim_set = "loco"
	room.add_child(rig)
	if rig.skeleton() == null:
		rig.queue_free()
		rig = null
		return
	_place = LivePlace.new()
	man = FlightMan.new()
	man.setup(rig, _place, null, Transform3D.IDENTITY)
	var off := LiveBody.Headless.new()
	off.name = "Headless"
	rig.skeleton().add_child(off)
	# (nor the hood: it hangs in your eyes with no head in it)
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("poncho") or String(m.name).begins_with("hood"):
			m.visible = false
	rig.visible = false
	rig.process_mode = Node.PROCESS_MODE_DISABLED


func start(way_: int, w: HubWalk, foot: Vector3) -> void:
	ready()
	way = way_
	t = 0.0
	_off = 0.0
	_over = false
	_yaw = w.yaw
	_pitch = w.pitch
	_from = w.eye().origin
	_eye = _from
	if man == null:
		way = 0
		return
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	rig.visible = true
	man.level = w.pos.y
	man.ground = func(_p: Vector3) -> float: return w.pos.y
	man.put(Transform3D(Basis(Vector3.UP, w.yaw + PI), w.pos))
	man.level = null
	man.ground = Callable()
	man.rise = 1.0 if way > 0 else -1.0
	man.sprint = true
	man.on_rung = func(p: Vector3) -> void:
		if on_step.is_valid():
			on_step.call(p)
	var deck := foot.y - FlightDeck.LADDER.y + (FlightDeck.FLOOR if way > 0 else 0.0)
	var l := {"at": foot, "out": Vector3(-1, 0, 0), "top": FlightDeck.RUNGS, "done": func(): _done(deck)}
	if way > 0:
		man.climb(l)
	else:
		man.climbs_down(l)


## Off it: a step on, clear of it, and he stands.
func _done(deck: float) -> void:
	_over = true
	man.level = deck
	man.ground = func(_p: Vector3) -> float: return deck
	_stands = Vector3(FlightDeck.LADDER.x + 0.78, deck, man.pos.z) if way > 0 else Vector3(FlightDeck.LADDER.x - 0.72, deck, man.pos.z)


func stop() -> void:
	way = 0
	if is_instance_valid(rig):
		rig.visible = false
		rig.process_mode = Node.PROCESS_MODE_DISABLED


static func _e(a: float, b: float, x: float) -> float:
	var k := clampf((x - a) / (b - a), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func tick(dt: float, w: HubWalk) -> bool:
	if way == 0:
		return false
	t += dt
	if man != null:
		man.tick(dt * HASTE)
	var stage := String(man.job.get("stage", "")) if man != null else ""
	var facing := -PI / 2.0                          # (the wall the ladder is on)
	var fore := man.fore() if man != null else Vector3.RIGHT
	var head := rig.bone_at("head") if man != null else Vector3.INF
	# his eyes, without every little nod of his head
	var his := _from
	if head != Vector3.INF:
		his = head + Vector3.UP * NECK.y + fore * NECK.z
		# (never nearer to the rungs than you could look at them from)
		his.x = minf(his.x, FlightDeck.LADDER.x - 0.27) if stage in ["on", "mount"] else his.x
	_eye += (his - _eye) * (1.0 - exp(-(13.0 if t > 0.3 else 7.0) * dt))
	var k := _e(0.0, 0.42, t)
	var eye := _from.lerp(_eye, k)
	# where you look: the rungs over you, then the deck as your eyes come over it
	var yaw := 0.0
	var pitch := 0.0
	if way > 0:
		var left := float(FlightDeck.RUNGS) * SoiKit.RUNG - (man.climbed() if man != null else 0.0)
		var over := 1.0 if stage in ["off", ""] else 0.0
		var goes := float(man.job.get("k", 1.0)) if over > 0.0 and man != null and stage == "off" else (1.0 if _over else 0.0)
		yaw = lerp_angle(lerp_angle(_yaw, facing, _e(0.0, 0.5, t)), 0.22, _e(0.12, 0.95, goes))
		pitch = lerpf(_pitch, lerpf(0.36, -0.10, 1.0 - _e(0.4, 1.9, left)), _e(0.0, 0.6, t))
		pitch = lerpf(pitch, -0.05, _e(0.2, 0.9, goes))
	else:
		var low := man.climbed() if man != null and man.mode == SoiMan.CLIMB else 0.0
		var back := stage in ["on", ""]
		yaw = lerp_angle(_yaw, atan2(-fore.x, -fore.z), _e(0.0, 0.5, t))
		pitch = lerpf(_pitch, -0.62, _e(0.1, 0.8, t))
		if back:
			pitch = lerpf(-0.62, 0.06, clampf(1.0 - low / (float(FlightDeck.RUNGS) * SoiKit.RUNG), 0.0, 1.0))
	if _over:
		# (the last of it: your eyes to where a man who stands there has them)
		_off = move_toward(_off, 1.0, dt / 0.4)
		eye = eye.lerp(_stands + Vector3.UP * w.tall, smoothstep(0.0, 1.0, _off))
	w.yaw = yaw if way > 0 else lerp_angle(w.yaw, yaw, 1.0 - exp(-14.0 * dt))
	w.pitch = lerpf(w.pitch, pitch, 1.0 - exp(-12.0 * dt))
	w.pos = eye - Vector3.UP * w.tall
	w.vel = Vector3.ZERO
	w._stride = 0.0
	if _over and _off >= 1.0:
		w.pos = _stands
		stop()
		return false
	return true
