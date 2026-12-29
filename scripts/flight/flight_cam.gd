class_name FlightCam
extends Camera3D
## Behind your fighter, looking where the hand points, or out of your own eyes
## in the cockpit. She slides about in the picture instead of being nailed to
## the middle of it.

const BACK := 4.05
const UP := 1.18
const FOV := 66.0

var ship: FlightShip
var inside := false
var y := 0.0
var p := 0.0
var back := BACK
var lag := Vector3.ZERO
var shake := 0.0
var held := false            ## somebody else has the camera (the ejection)
var _t := 0.0
var _in := 0.0


func _init() -> void:
	near = 0.05
	far = 4000.0
	fov = FOV


func snap() -> void:
	y = ship.aim_yaw
	p = ship.aim_pitch
	lag = Vector3.ZERO
	back = BACK
	frame(0.0001)


func go_inside(yes: bool) -> void:
	if inside == yes:
		return
	inside = yes
	near = 0.018 if yes else 0.05
	ship.craft.from_inside(yes)
	if ship.pilot:
		headless(ship.pilot.rig, yes)
	if not yes:
		y = ship.aim_yaw
		p = ship.aim_pitch


## Your own head is where the picture is taken from.
static func headless(rig: TrooperRig, yes: bool) -> void:
	for sk in rig.find_children("*", "Skeleton3D", true, false):
		for b in sk.get_bone_count():
			if String(sk.get_bone_name(b)).to_lower().contains("head"):
				sk.set_bone_pose_scale(b, Vector3.ONE * (0.001 if yes else 1.0))


func frame(dt: float) -> void:
	_t += dt
	shake = lerpf(shake, 0.0, 1.0 - exp(-dt * 5.0))
	if held:
		return
	var push := clampf((ship.speed - 24.0) / 32.0, -0.4, 1.0)
	var hum := maxf(0.0, push) * 0.006
	var j := Vector3(sin(_t * 61.0), sin(_t * 53.0 + 1.0), 0) * shake * 0.03
	if inside:
		# In her seat: the picture leans with her, the head looks a little ahead
		# of the turn.
		var b := ship.body.global_basis.orthonormalized()
		var to := Vector2(angle_difference(ship.yaw, ship.aim_yaw), ship.aim_pitch - ship.pitch)
		var look := b * Basis.from_euler(Vector3(to.y * 0.45 + j.y * 0.4, to.x * 0.45 + j.x * 0.4, 0))
		fov = lerpf(fov, 74.0 + maxf(0.0, push) * 12.0, 1.0 - exp(-dt * 4.0))
		var eyes := ship.spot(StarFighter.EYES)
		global_transform = Transform3D(look, eyes + look * Vector3(sin(_t * 39.0), sin(_t * 47.0), 0) * hum * 0.12)
		return
	y = lerp_angle(y, ship.aim_yaw, 1.0 - exp(-dt * 11.0))
	p = lerpf(p, ship.aim_pitch, 1.0 - exp(-dt * 11.0))
	back = lerpf(back, BACK + push * 1.3, 1.0 - exp(-dt * 3.0))
	fov = lerpf(fov, FOV + maxf(0.0, push) * 17.0, 1.0 - exp(-dt * 4.0))
	var side_v := ship.vel - ship.fwd() * ship.speed
	lag = lag.lerp(-side_v * 0.05, 1.0 - exp(-dt * 6.0))
	var look := FlightShip.dir_of(y, p)
	var b := Basis.from_euler(Vector3(p, y, ship.bank * 0.10))
	var at := ship.position - look * back + b.y * UP + lag
	global_transform = Transform3D(b.rotated(b.x, sin(_t * 47.0) * hum + j.y).rotated(b.y, sin(_t * 39.0) * hum + j.x), at + b * j)
