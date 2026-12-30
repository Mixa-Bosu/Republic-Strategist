class_name RunManned
extends RefCounted
## Rook behind the droids' heavy blaster: it turns with his eyes as far as it
## goes round, fires for as long as you hold it down, and has to cool when the
## barrel glows.
##
##   var m := RunManned.new(part, gun)
##   m.takes()  m.lets_go()
##   if m.on: m.acts(h, dt)        in place of what his keys do otherwise

const BEHIND := Vector3(0.0, 0.235, 0.80)      ## his eyes, from what it tips on
const GAP := 0.105
const BITES := 2.6                             ## what one bolt of it does, next to his rifle
const COOL := 0.35                             ## once it's too hot: until it's down to this
const IN := 0.30
const FAR := 60.0

var part: RunPart
var gun: RunRepeater
var on := false
var shots := 0
var _t := 0.0
var _gap := 0.0
var _hot := false
var _lent := false
var _from := Vector3.ZERO


func _init(p: RunPart, g: RunRepeater) -> void:
	part = p
	gun = g


func takes() -> void:
	if on:
		return
	on = true
	_t = 0.0
	_gap = 0.25
	_lent = false
	var w := part.walk
	w.low = false
	w.lean = 0.0
	w.asks = 0.0
	w.vel = Vector3.ZERO
	w.going = 0.0
	_from = w.eye().origin
	part.hands.away = true
	Sfx.play("switches", -9.0, 0.05, 0.8)


func lets_go() -> void:
	if not on:
		return
	on = false
	part.work.lends(Callable())
	part.hands.away = false
	var w := part.walk
	w.pos.y = part.place.lie(w.pos.x, w.pos.z)
	w.tall = clampf(w.tall, 1.0, HubWalk.EYE)


## The part starts again.
func reset() -> void:
	on = false
	_lent = false
	_hot = false
	gun.hot = 0.0
	gun.by(0.0, 0.0)


func acts(h: Dictionary, dt: float) -> void:
	_t += dt
	var w := part.walk
	var home := gun.rotation.y
	# (as far as it goes, and no further)
	var off := clampf(angle_difference(home, w.yaw), -RunRepeater.ROUND, RunRepeater.ROUND)
	w.yaw = home + off
	w.pitch = clampf(w.pitch, -RunRepeater.UP, RunRepeater.UP)
	var k := TrooperRig.ease(clampf(_t / IN, 0.0, 1.0))
	gun.by(lerpf(gun.turn.rotation.y, off, k), lerpf(gun.gun.rotation.x, w.pitch, k))
	var eye := _from.lerp(gun.gun.global_transform * BEHIND, k)
	w.pos = Vector3(eye.x, part.place.lie(eye.x, eye.z), eye.z)
	w.tall = eye.y - w.pos.y
	w.dip = 0.0
	w.vel = Vector3.ZERO
	w.going = 0.0
	w._stride = lerpf(w._stride, 0.0, 1.0 - exp(-10.0 * dt))
	if not _lent and _t > 0.22:
		_lent = true
		part.work.lends(func(side: String, _k: float) -> Array: return gun.grip(side))
	if gun.hot >= 1.0 and not _hot:
		_hot = true
		Sfx.play("gun_vent", -4.0, 0.05)
	elif gun.hot < COOL:
		_hot = false
	_gap = maxf(_gap - dt, -0.02 if bool(h.get("fire", false)) else 0.0)
	while _gap <= 0.0 and bool(h.get("fire", false)) and not _hot and k >= 1.0:
		_fires()
	if part._fresh(h, "use") and _t > 0.4 or (h.get("move", Vector2.ZERO) as Vector2).y < -0.5 and _t > 0.8:
		lets_go()


func _fires() -> void:
	_gap += GAP
	shots += 1
	gun.kicks()
	var e := part.walk.eye()
	var way := (-e.basis.z + e.basis.x * part._rng.randf_range(-0.008, 0.008) + e.basis.y * part._rng.randf_range(-0.008, 0.008)).normalized()
	# (its own shield doesn't count)
	var start := e.origin + way * 1.7
	var m: Dictionary = part.place.meets(start, way, FAR)
	var hit := part._first(start, way, float(m.far))
	var to := start + way * float(hit[1])
	var from := gun.muzzle()
	var go := (to - from).normalized()
	part._muzzle(from, go, RunPart.RED, 1.2)
	part._glows(from + go * 0.4, RunPart.RED, 0.5)
	Sfx.play_from("blaster_b2", part.place, from, -2.0, 0.05)
	part._punch_v += Vector2(part._rng.randf_range(-0.3, 0.3), 0.35) * 0.22
	part.bits.shake = maxf(part.bits.shake, 0.16)
	part.you.noise = 26.0
	var secs := part._bolt(from, to, RunPart.RED, "air" if hit[0] != null else RunPart._ends(m.what))
	var d: RunDroid = hit[0]
	for o in part.droids:
		if o != d and o.awake():
			var p := o.middle()
			if Geometry3D.get_closest_point_to_segment(p, from, to).distance_to(p) < 0.85:
				o.whistled()
	part._soon.append([part.clock + secs, func() -> void:
		if d == null:
			if m.what != "":
				part.mud(to, 14, 0.7)
		elif d.alive():
			part._strikes(to, go)
			part.sight.hit(d.hit(to, go, BITES))])
