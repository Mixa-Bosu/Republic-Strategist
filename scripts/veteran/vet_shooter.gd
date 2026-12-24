class_name VetShooter
extends Node3D
## The one with the rifle, in a window across the street from 1140 Prism Court.
## Nobody ever sees him. What you get is a glint in the window and a whine that
## climbs, and then you have a second and a half. After the shot he needs three
## seconds.
##
## Whoever puts him up says where he aims (`aim_at`), what stands in between
## (`solids`), calls tick(), and listens:
##   glint            he has somebody, the whine begins
##   shot(hit)        a bolt has arrived: {at, out, tag}; tag "" = nothing was
##                    in its way, it got the one he aimed at

signal glint
signal shot(hit: Dictionary)
signal bang                      # it has left the barrel

enum {OFF, REST, AIM, FLYING}

const REST_SECS := 3.0
const AIM_SECS := 1.4
const SPEED := 165.0             # metres a second
const RED := Color("ff3a20")

var solids: VetDashSolids
var eye := VetLobbyKit.NEST
var aim_at := Callable()         ## -> Vector3
var state := OFF
var t := 0.0
var rest := REST_SECS
var shots := 0
var _star: MeshInstance3D
var _open := 1.0                 # how much of the star one sees from here
var _beam: MeshInstance3D
var _lamp: OmniLight3D
var _whine: AudioStreamPlayer
var _bolt: Node3D
var _far := 0.0
var _gone := 0.0

static var _sound: AudioStreamWAV


func setup(s: VetDashSolids) -> VetShooter:
	solids = s
	name = "Shooter"
	_star = VetKit.star(self, eye, 1.0, Color("cfe4ff"), true)
	_star.visible = false
	_beam = CineKit.glow(1.0, Color("ff8a70"), 0.0)
	add_child(_beam)
	_beam.position = eye
	_beam.visible = false
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ff9a78")
	_lamp.omni_range = 16.0
	_lamp.light_energy = 0.0
	_lamp.visible = false
	add_child(_lamp)
	_lamp.position = eye + Vector3(0, 0, -0.8)
	_whine = AudioStreamPlayer.new()
	_whine.stream = whine()
	_whine.volume_db = -9.0
	add_child(_whine)
	return self


## He has seen somebody. after: seconds until the first glint.
func wake(after := 0.6) -> void:
	state = REST
	rest = maxf(after, 0.01)
	t = 0.0


func sleep() -> void:
	state = OFF
	_star.visible = false
	_whine.stop()
	if _bolt != null:
		_bolt.queue_free()
		_bolt = null


## Seconds until he can fire again, and until he does.
func rest_left() -> float:
	return maxf(0.0, rest - t) if state == REST else 0.0


func until_shot() -> float:
	match state:
		REST:
			return rest - t + AIM_SECS
		AIM:
			return AIM_SECS - t
	return 0.0


func tick(dt: float) -> void:
	t += dt
	match state:
		REST:
			if t >= rest:
				state = AIM
				t = 0.0
				_open = 1.0 if _in_sight() else 0.0
				if not Sfx.muted:
					_whine.play()
				glint.emit()
		AIM:
			# It catches the light, goes, comes back brighter, and stays.
			var u := t / AIM_SECS
			var k := 0.25 + 0.95 * u * u + 0.5 * exp(-pow((u - 0.12) * 16.0, 2.0))
			_open = lerpf(_open, 1.0 if _in_sight() else 0.0, 1.0 - exp(-16.0 * dt))
			_star.visible = _open > 0.03
			_star.scale = Vector3.ONE * (0.5 + 3.4 * k) * _open / maxf(CineKit.quad().size.x, 0.001)
			if t >= AIM_SECS:
				_fire()
		FLYING:
			_fly(dt)
	if _gone > 0.0:
		_gone = maxf(0.0, _gone - dt * 7.0)
		_lamp.light_energy = _gone * 9.0
		_beam.visible = _gone > 0.0
		CineKit.set_power(_beam, _gone * 2.0)
		_beam.scale = Vector3(1, 1, 1) * (0.9 + 1.6 * _gone)
		_lamp.visible = _gone > 0.0


## Is there nothing between the camera and his window? (The star is drawn over
## everything, so that no leaf of glass or railing cuts into it.)
func _in_sight() -> bool:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or solids == null:
		return true
	var hit := solids.ray(eye, c.global_position)
	return hit.is_empty() or String(hit.tag) in ["glass", "door"]


func _fire() -> void:
	state = FLYING
	t = 0.0
	shots += 1
	_far = 0.0
	_star.visible = false
	_whine.stop()
	_gone = 1.0
	Sfx.play("blaster_sniper", 3.0, 0.03, 0.82)
	Sfx.play_from("sniper_rifle", self, eye, 2.0, 0.03)
	_bolt = VetKit.bolt(self, Vector3.ZERO, Vector3(0, 0, -2.6), RED, 0.034)
	bang.emit()


## What the bolt meets on its way to where he aims now.
func trace() -> Dictionary:
	var to: Vector3 = aim_at.call() if aim_at.is_valid() else Vector3.ZERO
	var hit := solids.ray(eye, to)
	return {"at": to, "out": (eye - to).normalized(), "tag": ""} if hit.is_empty() else {"at": hit.at, "out": hit.out, "tag": hit.tag}


func _fly(dt: float) -> void:
	var h := trace()
	var to: Vector3 = h.at
	var way := to - eye
	var all := way.length()
	_far += SPEED * dt
	if _far >= all:
		_bolt.queue_free()
		_bolt = null
		state = REST
		rest = REST_SECS
		t = 0.0
		shot.emit(h)
		return
	_bolt.global_transform = Transform3D(Basis.looking_at(way / all), eye + way / all * minf(_far, all))


# ================================================================ the whine

## It climbs for a second and a half and gets nastier: a thin tone with a
## second one a hair beside it, so that it beats.
static func whine() -> AudioStreamWAV:
	if _sound != null:
		return _sound
	var rate := 22050
	var n := int(rate * AIM_SECS)
	var data := PackedByteArray()
	data.resize(n * 2)
	var a := 0.0
	var b := 0.0
	for i in n:
		var u := float(i) / n
		var hz := 420.0 * pow(5.6, u * u * 0.55 + u * 0.45)
		a += TAU * hz / rate
		b += TAU * hz * (1.006 + 0.012 * u) / rate
		var loud := smoothstep(0.0, 0.08, u) * (0.16 + 0.5 * u * u) * (1.0 - smoothstep(0.985, 1.0, u))
		var s := sin(a) * 0.55 + sin(b) * 0.45 + sin(a * 2.0) * 0.18 * u + sin(a * 3.0) * 0.1 * u * u
		data.encode_s16(i * 2, int(clampf(s * loud, -1.0, 1.0) * 26000.0))
	_sound = AudioStreamWAV.new()
	_sound.format = AudioStreamWAV.FORMAT_16_BITS
	_sound.mix_rate = rate
	_sound.data = data
	return _sound
