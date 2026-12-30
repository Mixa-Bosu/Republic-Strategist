class_name RunGunner
extends RunDroid
## A droid behind the heavy blaster. It stays there: it keeps to where it saw
## you last, lets go long bursts that walk across that spot, and has to let the
## barrel cool in between. That is when one can move.

const BURST := [9, 13]
const GAP := 0.105
const COOLS := [1.5, 2.2]
const STRAYS := 0.55             ## metres its shots walk to each side

var gun: RunRepeater
var _n := 0
var _walks := 0.0


func behind(g: RunRepeater) -> RunGunner:
	gun = g
	var p := g.to_global(Vector3(0, 0, 0.80))
	pos = Vector3(p.x, land.lie(p.x, p.z), p.z)
	yaw = g.rotation.y + PI
	if rig._gun != null:
		rig._gun.visible = false
	_place()
	return self


func _landed() -> void:
	_go(OPEN)


func _startled(dt: float) -> void:
	_eyes_on(foe.head())
	rig.drive("idle_aiming", 1.0, 0.22)
	if _wait > -0.3:
		return
	_go(OPEN)
	_wait = 0.35
	_burst = _rng.randi_range(BURST[0], BURST[1])
	if squad.last_seen == Vector3.INF:
		squad.saw(foe.head())
	gun.at(squad.last_seen, dt)


func _open(dt: float) -> void:
	vel = Vector3.ZERO
	rig.drive("idle_aiming", 1.0, 0.2)
	var sees := land.sees(gun.muzzle(), foe.head()) or land.sees(gun.muzzle(), foe.chest())
	if sees and _looked <= 0.0:
		_looked = 0.10
		squad.saw(foe.chest())
	var to: Vector3 = squad.last_seen if squad.last_seen != Vector3.INF else gun.muzzle() + gun.way() * 10.0
	_walks += dt
	var x := gun.gun.global_basis.x.normalized() * sin(_walks * 5.1) * STRAYS * (1.0 if not firing else 0.8)
	var off := gun.at(to + x, dt)
	# (it goes round with it)
	var p := gun.turn.global_transform * Vector3(0, 0, 0.80)
	pos.x = lerpf(pos.x, p.x, 1.0 - exp(-8.0 * dt))
	pos.z = lerpf(pos.z, p.z, 1.0 - exp(-8.0 * dt))
	yaw = gun.rotation.y + gun.turn.rotation.y + PI
	_eyes_on(to)
	if _wait > 0.0:
		firing = false
		return
	_gap -= dt
	if _burst <= 0:
		_burst = _rng.randi_range(BURST[0], BURST[1])
		_wait = _rng.randf_range(COOLS[0], COOLS[1])
		return
	if _gap > 0.0 or off > 0.12 or up.busy() or not sees and not squad.knows():
		return
	firing = true
	_gap = GAP
	_burst -= 1
	shots += 1
	gun.kicks()
	blind = Vector3.INF if sees else squad.last_seen
	fired.emit(self, gun.muzzle())


func _reels(dt: float) -> void:
	rig.drive("idle_aiming", 1.0, 0.12)
	if _wait <= 0.0:
		_go(OPEN)
	_push = Vector3.ZERO
	vel = Vector3.ZERO
	_moves(dt)


func whistled() -> void:
	pass
