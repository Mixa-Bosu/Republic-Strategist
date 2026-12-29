class_name HubWalk
extends RefCounted
## Walking round the war room in first person: WASD and the mouse, no jumping or
## crouching, no body of your own. Collisions are worked out on the floor plan
## (x, z) against what RoomDressing and the command room hand over: the walls,
## boxes (consoles, crates, pillars) and circles (the holotable, the crew).
## Everything the walker needs is plain maths, so it runs the same in a headless
## test.

const EYE := 1.57          # eye height: just under a clone's visor
const SPEED := 2.3         # m/s, a brisk walk
const ACCEL := 9.0         # how fast you get up to speed and stop
const BODY := 0.3          # your radius on the floor plan
const SENS := 0.0022       # radians per pixel of mouse movement
const PITCH_MAX := 1.25    # about 72 degrees up or down
const REACH := 3.4         # how far away you can talk to someone or use the table
const STEP_EVERY := 0.62   # metres per footstep

var pos := Vector3.ZERO    # feet
var yaw := 0.0             # 0 = looking down -Z
var pitch := 0.0
var vel := Vector3.ZERO
var tall := EYE            # your eyes off the deck now (lower when you sit)
var fast := 1.0            # times that pace (a story scene you run in)
var walls: Array = []      # [Vector2 outward normal, float distance]: keep n.p <= d
var boxes: Array = []      # [Transform2D (box -> floor plan), Vector2 half size], or with three more: only there for feet from this high to that, and whether the crew mind it too (BrigUpper.only)
var circles: Array = []    # [Vector2 centre, float radius]
var floor_at := Callable() # floor height at an (x, z), or empty for a flat floor
var _bob := 0.0
var _stride := 0.0


## Turn the head by a mouse movement (pixels).
func look(rel: Vector2) -> void:
	yaw -= rel.x * SENS
	pitch = clampf(pitch - rel.y * SENS, -PITCH_MAX, PITCH_MAX)


func forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Walk for one frame. input: x = strafe right, y = forward (both -1..1).
## Returns true on the frame a footstep lands. A long frame is walked in
## short steps, so a hitch can't carry you through a thin wall.
func step(input: Vector2, delta: float) -> bool:
	var landed := false
	var left := minf(delta, 0.25)
	while left > 0.0:
		var dt := minf(left, 0.04)
		landed = _step(input, dt) or landed
		left -= dt
	return landed


func _step(input: Vector2, delta: float) -> bool:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var want := forward() * input.y + right * input.x
	if want.length() > 1.0:
		want = want.normalized()
	vel = vel.lerp(want * SPEED * fast, 1.0 - exp(-ACCEL * delta))
	if vel.length() < 0.01 and want == Vector3.ZERO:
		vel = Vector3.ZERO
	var before := Vector2(pos.x, pos.z)
	var p := resolve(before + Vector2(vel.x, vel.z) * delta)
	pos.x = p.x
	pos.z = p.y
	var h := 0.0
	if floor_at.is_valid():
		h = float(floor_at.call(p))
	pos.y = lerpf(pos.y, h, 1.0 - exp(-14.0 * delta))
	var moved := p.distance_to(before)
	# (never faster than you walk: what pushes you aside doesn't send you sliding)
	vel = (Vector3(p.x - before.x, 0.0, p.y - before.y) / maxf(delta, 0.0001)).limit_length(SPEED * maxf(fast, 1.0)) if moved > 0.0 else Vector3.ZERO
	# A gentle bob while you walk, settling when you stop.
	var speed := moved / maxf(delta, 0.0001)
	var was := floori(_bob / PI)
	_bob += moved / (STEP_EVERY * maxf(1.0, fast)) * PI
	_stride = lerpf(_stride, clampf(speed / SPEED, 0.0, 1.35), 1.0 - exp(-8.0 * delta))
	return floori(_bob / PI) != was and speed > 0.4


## Where the camera sits and looks.
func eye() -> Transform3D:
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var bob_y := absf(sin(_bob)) * 0.028 * _stride - 0.014 * _stride
	var sway := Vector3(cos(yaw), 0.0, -sin(yaw)) * sin(_bob) * 0.012 * _stride
	return Transform3D(b, pos + Vector3(0.0, tall + bob_y, 0.0) + sway)


## Push a floor-plan point out of everything solid.
func resolve(p: Vector2) -> Vector2:
	for _i in 4:
		for c in circles:
			var d: Vector2 = p - c[0]
			var r: float = float(c[1]) + BODY
			if d.length() < r:
				p = c[0] + (d.normalized() if d.length() > 0.0001 else Vector2(0, 1)) * r
		for bx in boxes:
			if bx.size() > 2 and (pos.y < bx[2] or pos.y >= bx[3]):
				continue
			var xf: Transform2D = bx[0]
			var half: Vector2 = bx[1]
			var l := xf.affine_inverse() * p
			var near := Vector2(clampf(l.x, -half.x, half.x), clampf(l.y, -half.y, half.y))
			var off := l - near
			if off.length() >= BODY:
				continue
			if off.length() > 0.0001:
				l = near + off.normalized() * BODY
			else:
				# Inside the box: out by the shortest way.
				var gx := half.x - absf(l.x)
				var gy := half.y - absf(l.y)
				if gx < gy:
					l.x = signf(l.x if l.x != 0.0 else 1.0) * (half.x + BODY)
				else:
					l.y = signf(l.y if l.y != 0.0 else 1.0) * (half.y + BODY)
			p = xf * l
		for w in walls:
			var n: Vector2 = w[0]
			var over := n.dot(p) - (float(w[1]) - BODY)
			if over > 0.0:
				p -= n * over
	return p


## A ray from the eye into the room hits a standing cylinder (crew, table)
## at this distance, or -1. The cylinder has a top and a bottom.
static func ray_cylinder(o: Vector3, d: Vector3, base: Vector3, r: float, h: float) -> float:
	var ox := o.x - base.x
	var oz := o.z - base.z
	var a := d.x * d.x + d.z * d.z
	var c := ox * ox + oz * oz - r * r
	var lo := -INF
	var hi := INF
	if a < 0.000001:
		if c > 0.0:
			return -1.0
	else:
		var b := 2.0 * (ox * d.x + oz * d.z)
		var disc := b * b - 4.0 * a * c
		if disc < 0.0:
			return -1.0
		var s := sqrt(disc)
		lo = (-b - s) / (2.0 * a)
		hi = (-b + s) / (2.0 * a)
	# Between the bottom and the top.
	if absf(d.y) < 0.000001:
		if o.y < base.y or o.y > base.y + h:
			return -1.0
	else:
		var ta := (base.y - o.y) / d.y
		var tb := (base.y + h - o.y) / d.y
		lo = maxf(lo, minf(ta, tb))
		hi = minf(hi, maxf(ta, tb))
	if hi < maxf(lo, 0.0):
		return -1.0
	return maxf(lo, 0.0)


## A box for the floor plan from a node's transform in room space and its
## full size (x, z used).
static func box_from(xf: Transform3D, size: Vector3) -> Array:
	var ax := xf.basis.x
	var az := xf.basis.z
	var t := Transform2D(Vector2(ax.x, ax.z).normalized(), Vector2(az.x, az.z).normalized(), Vector2(xf.origin.x, xf.origin.z))
	return [t, Vector2(size.x * Vector2(ax.x, ax.z).length(), size.z * Vector2(az.x, az.z).length()) * 0.5]
