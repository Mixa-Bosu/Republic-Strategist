class_name RunStruggle
extends RefCounted
## One of them on top of Rook while he lies on his back: it leans on its blade
## with all it weighs, and he holds its arm off with both hands. It bears down,
## then draws back a little to do it again: that is when he has to push (E).
## Against its whole weight a push does next to nothing. Pushed far enough he
## gets his boots under it and it flies off.
##
##   var s := RunStruggle.new(part, droid, way)      way: along the ground, from his head to his boots
##   s.push()        s.tick(dt)                      each frame, after the droids'

signal over(won: bool)

const FROM := 0.50                ## how far off the blade is at the start: 0 in him, 1 he's rid of it
const PUSH := 0.215               ## what a push does while it draws back
const LATE := 0.012               ## ... and against its weight
const LEANS := 0.155              ## a second, that it gets back
const BEARS := 0.86               ## seconds it bears down
const DRAWS := 0.40               ## ... and draws back
const DROPS := 0.46               ## seconds until it is down on him
const HIGH := 0.75                ## metres it leaps up
const COMES := 2.3                ## ... and how far off it leaps from
const OFF := 1.42                 ## metres from his eyes to where it stands
const TIPS := 0.42                ## radians it leans over him

var part: RunPart
var d: RunHunter
var way := Vector3.FORWARD
var k := FROM
var t := 0.0
var done := false
var _shown := FROM
var _give := 0.0                  # a push, as one sees it
var _grunt := 0.0
var _beat := 0.0                  # seconds into one go of it
var _pushed := false              # he has pushed this time
var _drawn := 0.0
var _times := 0
var _at := Vector3.ZERO
var _shine: OmniLight3D           # its eyes, so near, light what is before them


func _init(p: RunPart, droid: RunHunter, along: Vector3) -> void:
	part = p
	d = droid
	way = along
	_at = part.walk.pos + way * OFF
	d.held()
	d.pos = Vector3(_at.x, part.place.lie(_at.x, _at.z), _at.z)
	d.yaw = atan2(-way.x, -way.z)
	part.fists.grips = _grips
	d.rig.drive("idle", 1.6, 0.0)
	_shine = OmniLight3D.new()
	_shine.light_color = Color(1.0, 0.93, 0.78)
	_shine.omni_range = 1.7
	_shine.light_energy = 0.55
	_shine.light_specular = 0.8
	part.place.add_child(_shine)
	_puts()


func push() -> void:
	if done or t < DROPS:
		return
	var now := draws() and not _pushed
	k += PUSH if now else LATE
	_give = minf(1.0, _give + (1.0 if now else 0.25))
	part._punch_v += Vector2(0.12, 0.35) * (1.0 if now else 0.4)
	if now:
		_pushed = true
		Sfx.play("armour_move", -5.0, 0.1, 0.8)
		Sfx.play_from("blade_clash", part.place, d.head(), -14.0, 0.1, 0.8)
	if _grunt <= 0.0:
		_grunt = 0.9
		Voice.grunt("rook", "heave", {"db": -7.0})
	if part._rng.randf() < 0.35:
		Sfx.play("armour_move", -12.0, 0.15, 0.9)


func tick(dt: float) -> void:
	if done:
		return
	var was := t
	t += dt
	_grunt -= dt
	_give = maxf(0.0, _give - dt * 4.0)
	if was < DROPS and t >= DROPS:
		Sfx.play("body_fall", 0.0, 0.05, 0.9)
		Sfx.play_from("hit_metal", part.place, d.pos + Vector3.UP, 2.0, 0.08, 0.7)
		Voice.grunt("rook", "hurt", {"db": -4.0})
		part.bits.shake = 0.9
		part._punch_v += Vector2(0.6, -1.8)
	if t >= DROPS:
		# (each time it has had him it is less sure of itself)
		var before := draws()
		_beat = fmod(_beat + dt, BEARS + DRAWS)
		if draws() and not before:
			_pushed = false
			_times += 1
			Sfx.play_from("servo_turn", part.place, d.head(), 2.0, 0.05, 1.3)
		elif before and not draws():
			Sfx.play_from("knuckles", part.place, d.head(), 0.0, 0.1, 1.7)
			Sfx.play("blade_clash", -21.0, 0.1, 0.6)
		if not draws():
			k -= LEANS * pow(0.84, part._downs) * dt
	_drawn = lerpf(_drawn, 1.0 if draws() else 0.0, 1.0 - exp(-16.0 * dt))
	_shown = lerpf(_shown, k, 1.0 - exp(-9.0 * dt))
	part.bits.shake = maxf(part.bits.shake, 0.10 + 0.14 * clampf(1.0 - k, 0.0, 1.0))
	_puts()
	if k >= 1.0:
		_ends(true)
	elif k <= 0.0:
		_ends(false)


## Is it just drawing back?
func draws() -> bool:
	return t >= DROPS and _beat >= BEARS


## Where it is, how it leans and where its hands are.
func _puts() -> void:
	var fall := clampf(t / DROPS, 0.0, 1.0)
	fall = 1.0 - fall
	var e := part._eye()
	var weight := 1.0 - _shown
	d.rig.position = Vector3(_at.x, d.pos.y + HIGH * 4.0 * fall * (1.0 - fall) * 0.6, _at.z) + way * (COMES * fall + 0.05 * _drawn)
	d.rig.rotation = Vector3(TIPS + 0.16 * (weight - 0.5) - 0.05 * _give - 0.09 * _drawn - 0.3 * fall, d.yaw, 0.03 * sin(t * 3.1))
	var s := RunStoop.on(d.rig)
	d._down = 0.0
	s.down = 0.50 - 0.05 * _give
	var shake := Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), sin(t * 29.0 + 2.0)) * 0.006 * (0.5 + weight)
	var near := lerpf(-0.42, -0.65, clampf(_shown, 0.0, 1.0)) - 0.03 * _give - 0.05 * _drawn
	# (the blade lies across before his face, and the edge looks at him; its other hand lies flat on the back of it)
	var along := e.basis * Vector3(0.95, 0.10 + 0.05 * sin(t * 2.7), 0.16 * weight).normalized()
	var fist := e * (Vector3(-0.27, 0.0 - 0.05 * weight, near) + shake)
	var fingers := (e.basis * Vector3(-0.25, 1.0, 0.0)).normalized()
	var palm := (e.basis * Vector3(0.0, -0.25, 1.0)).normalized()
	s.reach = {"r": fist, "l": fist + along * 0.47 + palm * 0.03 - fingers * 0.075}
	s.edge = [along, e.basis * Vector3(0.0, -0.45, 1.0)]
	s.press = [fingers, palm]
	d.rig.body.look_at = e.origin
	_shine.position = e * Vector3(0.02, 0.16, -0.72)


## He has it by both wrists. Until it is near enough his hands are only held up
## against it.
func _grips(side: String) -> Array:
	var x := 1.0 if side == "r" else -1.0
	var up := [Vector3(0.05 + 0.13 * x, -0.10 + 0.02 * x, -0.42), Vector3(-0.15 * x, 0.9, -0.35).normalized(), Vector3(0, 0.25, -1).normalized(), 0.18]
	var has := smoothstep(DROPS - 0.12, DROPS + 0.10, t)
	var arm: Array = RunStoop.on(d.rig).arms.get("l" if side == "r" else "r", [])
	if arm.is_empty() or has <= 0.0:
		return up
	var into := part._eye().affine_inverse()
	var hand: Vector3 = into * (arm[0] as Vector3)
	var elbow: Vector3 = into * (arm[1] as Vector3)
	var go := (elbow - hand).normalized()
	var at := hand + go * 0.060
	var from := RunFists.SHOULDER * Vector3(x, 1, 1)
	var f := at - from
	f = (f - go * f.dot(go)).normalized()
	# (his palms are under it, and push it away)
	var palm := go.cross(f).normalized()
	if palm.dot((at - from).normalized()) < 0.0:
		palm = -palm
	var held := [at - palm * 0.050, f, palm, 0.72]
	if has >= 1.0:
		return held
	return [(up[0] as Vector3).lerp(held[0], has), (up[1] as Vector3).slerp(held[1], has), (up[2] as Vector3).slerp(held[2], has), lerpf(up[3], held[3], has)]


func _ends(won: bool) -> void:
	done = true
	part.fists.grips = Callable()
	var s := RunStoop.on(d.rig)
	s.reach = {}
	s.edge = []
	s.press = []
	s.arms = {}
	if is_instance_valid(_shine):
		_shine.queue_free()
	d.rig.rotation.x = 0.0
	d.rig.rotation.z = 0.0
	if won:
		Sfx.play("hit_armour", 1.0, 0.05, 0.8)
		Sfx.play("armour_move", -2.0, 0.05, 0.8)
		Voice.grunt("rook", "heave", {"db": -2.0})
		part.bits.shake = 0.7
		part._punch_v += Vector2(0.0, 1.6)
		d.pos = part.walk.pos + way * 1.5
		d.thrown(way, 4.6, 1.9)
	over.emit(won)
