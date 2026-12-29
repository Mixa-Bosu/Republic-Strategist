class_name FlightShip
extends Node3D
## Your fighter in the air: how she flies. 10 m to the unit, bow along -Z. The
## node itself only turns and climbs, `body` leans and rolls, `craft` is the
## StarFighter you see.
##
## The pilot's hand: aim_yaw, aim_pitch (where he looks: she follows), gas
## (-1 brake .. 1 throttle), slide (-1 left .. 1 right), boost, roll(side).

const SCALE := 0.18                  ## drawn a little under twice her size, or she'd be a speck beside the ships
const MIDDLE := Vector3(0, 0.17, 0)  ## her wings hang down: she turns round the middle of all of her
const CRUISE := 24.0
const FAST := 32.0
const SLOW := 10.0
const BOOST := 56.0
const ROLL := 0.72                   ## seconds a barrel roll takes
const OFF := 1.0                     ## how far her nose may be behind the hand (radians)
const REACH := 0.95                  ## a shot this close to her middle is a hit

## What Wings.stats() gives (the upgrades), as she comes from the yard.
var stats := {"speed": 1.0, "boost": 1.0, "shield": 100.0, "hull": 100.0, "damage": 1.0, "cooling": 1.0, "torpedoes": 4}

var craft: StarFighter
var pilot: FlightSeat
var body: Node3D

var aim_yaw := 0.0
var aim_pitch := 0.0
var gas := 0.0
var slide := 0.0
var boost := false

var yaw := 0.0
var pitch := 0.0
var yaw_v := 0.0
var pitch_v := 0.0
var bank := 0.0
var bank_v := 0.0
var speed := CRUISE
var vel := Vector3.ZERO
var roll_t := -1.0
var roll_dir := 1.0
var roll_wait := 0.0
var hull := 100.0
var shield := 100.0
var energy := 1.0
var tired := false                   ## the boost ran dry: it has to fill up a little first
var heat := 0.0
var hot := false                     ## the guns ran too hot and cool down
var kick := 0.0
var since_hit := 99.0
var dead := false
var firing := false
var _flash := 0.0
var _sway := Vector3.ZERO
var _t := 0.0
var _hurt := -1.0


func setup(look: String, with := {}) -> void:
	stats.merge(with, true)
	hull = stats.hull
	shield = stats.shield
	body = Node3D.new()
	add_child(body)
	craft = StarFighter.new(false)
	craft.scale = Vector3.ONE * SCALE
	craft.position = MIDDLE
	body.add_child(craft)
	craft.set_canopy(0.0)
	craft.set_fold(0.0)
	craft.stretch = 2.1
	craft.set_coat(stats.get("coat"))
	craft.screens()
	if look != "":
		pilot = FlightSeat.put(craft, look)


static func dir_of(y: float, p: float) -> Vector3:
	return Vector3(-sin(y) * cos(p), sin(p), -cos(y) * cos(p))


static func angles_of(d: Vector3) -> Vector2:
	return Vector2(atan2(-d.x, -d.z), asin(clampf(d.normalized().y, -1.0, 1.0)))


func fwd() -> Vector3:
	return dir_of(yaw, pitch)


func aim() -> Vector3:
	return dir_of(aim_yaw, aim_pitch)


## Put her somewhere, pointing at something, at a speed.
func stand(at: Vector3, way: Vector3, pace := CRUISE) -> void:
	var a := angles_of(way)
	position = at
	yaw = a.x
	pitch = a.y
	aim_yaw = yaw
	aim_pitch = pitch
	speed = pace
	vel = fwd() * pace
	yaw_v = 0.0
	pitch_v = 0.0
	bank = 0.0
	bank_v = 0.0
	rotation = Vector3(pitch, yaw, 0)


## The hand on the mouse, in radians.
func steer(dy: float, dp: float) -> void:
	aim_yaw = wrapf(aim_yaw + dy, -PI, PI)
	aim_pitch = clampf(aim_pitch + dp, -1.35, 1.35)
	var ahead := angle_difference(yaw, aim_yaw)
	if absf(ahead) > OFF:
		aim_yaw = wrapf(yaw + clampf(ahead, -OFF, OFF), -PI, PI)
	aim_pitch = clampf(aim_pitch, pitch - OFF, pitch + OFF)


func roll(side: float) -> bool:
	if roll_t >= 0.0 or roll_wait > 0.0 or dead:
		return false
	roll_t = 0.0
	roll_dir = side
	return true


func rolling() -> bool:
	return roll_t >= 0.0


func boosting() -> bool:
	return boost and not tired and energy > 0.0


## A place on her (metres, as in StarFighter) in the world.
func spot(p: Vector3) -> Vector3:
	return craft.global_transform * p


func fly(dt: float) -> void:
	_t += dt
	var cruise := CRUISE * lerpf(1.0, float(stats.speed), 0.6)
	var fast := FAST * float(stats.speed)
	var want := cruise + (gas * (fast - cruise) if gas > 0.0 else gas * (cruise - SLOW))
	if boosting():
		want = BOOST * float(stats.speed)
		energy = maxf(0.0, energy - dt * 0.28 / float(stats.boost))
		if energy <= 0.0:
			tired = true
	else:
		energy = minf(1.0, energy + dt * 0.13 * float(stats.boost))
		if energy > 0.25:
			tired = false
	speed = lerpf(speed, want, 1.0 - exp(-dt * (2.2 if want > speed else 1.5)))
	since_hit += dt
	if since_hit > 3.0 and not dead:
		shield = minf(float(stats.shield), shield + dt * 0.15 * float(stats.shield))
	var quick := 1.5 if boosting() else 2.3
	var dy := angle_difference(yaw, aim_yaw)
	var dp := aim_pitch - pitch
	yaw_v = lerpf(yaw_v, clampf(dy * 4.2, -quick, quick), 1.0 - exp(-dt * 7.0))
	pitch_v = lerpf(pitch_v, clampf(dp * 4.2, -quick, quick), 1.0 - exp(-dt * 7.0))
	yaw = wrapf(yaw + yaw_v * dt, -PI, PI)
	pitch = clampf(pitch + pitch_v * dt, -1.4, 1.4)
	# She leans into a turn, a little late and a little too far.
	var lean := clampf(yaw_v * 0.80 - slide * 0.38, -1.25, 1.25)
	var step := dt
	while step > 0.0:                # (a stiff spring: never more than a sixtieth at a time)
		var s := minf(step, 1.0 / 60.0)
		bank_v += ((lean - bank) * 46.0 - bank_v * 9.5) * s
		bank += bank_v * s
		step -= s
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var goal := fwd() * speed + side * slide * 10.0
	var spin := 0.0
	roll_wait = maxf(0.0, roll_wait - dt)
	if roll_t >= 0.0:
		roll_t += dt / ROLL
		var k := clampf(roll_t, 0.0, 1.0)
		spin = -roll_dir * TAU * (k * k * (3.0 - 2.0 * k))
		goal += side * roll_dir * 30.0 * sin(PI * k)
		if roll_t >= 1.0:
			roll_t = -1.0
			roll_wait = 0.25
	vel = vel.lerp(goal, 1.0 - exp(-dt * 4.5))
	position += vel * dt
	rotation = Vector3(pitch, yaw, 0)
	kick = lerpf(kick, 0.0, 1.0 - exp(-dt * 18.0))
	# Never quite still: the air of the engines, more of it at speed.
	var live := 0.006 + 0.010 * clampf((speed - CRUISE) / 32.0, 0.0, 1.0)
	_sway = Vector3(sin(_t * 1.7) * 0.6 + sin(_t * 2.9), sin(_t * 1.3 + 1.0), sin(_t * 1.1 + 2.0) + sin(_t * 2.3) * 0.5) * live
	body.rotation = Vector3(pitch_v * 0.10, yaw_v * 0.08, bank + spin) + _sway
	body.position = Vector3(0, _sway.y * 0.8, kick * 0.05)
	heat = maxf(0.0, heat - dt * (0.42 if hot else 0.35) * float(stats.cooling))
	if hot and heat < 0.12:
		hot = false
	craft.burn(clampf(0.35 + speed / 42.0, 0.45, 2.0))
	_flash = maxf(0.0, _flash - dt * 4.5)
	craft.set_flash(_flash)
	var bad := clampf(1.0 - hull / float(stats.hull), 0.0, 1.0)
	if absf(bad - _hurt) > 0.01:
		_hurt = bad
		craft.set_hurt(bad * 0.8)
	craft.hands(clampf(-pitch_v * 0.6, -1.0, 1.0), clampf(-yaw_v * 0.6 + slide * 0.4, -1.0, 1.0), clampf((speed - CRUISE) / 24.0, -1.0, 1.0))
	if pilot:
		pilot.looks(rad_to_deg(dy) * 0.7, rad_to_deg(-dp) * 0.4, 0.0)


## Shot at and hit. Gives what got through the shields.
func take(dmg: float) -> float:
	since_hit = 0.0
	var through := 0.0
	if shield > 0.0:
		shield -= dmg
		_flash = 1.0
		if shield < 0.0:
			through = -shield * 0.5
			shield = 0.0
	else:
		through = dmg
	hull = maxf(0.0, hull - through)
	return through
