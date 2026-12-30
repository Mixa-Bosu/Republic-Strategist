class_name RidgeTrenchMate
extends RefCounted
## The sergeant, who is in the trench with you (RidgeTrench). He has his place
## along the wall, keeps down behind it, comes up, lets go a few, and is down
## again; and when one of them gets in he goes to meet it. Once it has cut him
## he fires from where he sits (RidgeHurt). Whoever has the fight says whom he
## sees and where his bolts go.

var up: Node3D                   ## the part (RidgeTrench)
var man: RidgeTrenchMan
var who := ""
var hurt: RidgeHurt              ## he's down by the wall
var post := Vector2.ZERO
var target: RidgeTrenchDroid
var may_shoot := true
var ducks := 0.0                 ## he is in your line of fire: down for this long
var shots := 0
var last_shot := -9.0
var _wait := 0.0
var _burst := 0
var _gap := 0.0
var _looks := 0.0
var _look := Vector3.ZERO
var _asked := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func setup(part: Node3D, name_: String, at: Vector2) -> RidgeTrenchMate:
	up = part
	who = name_
	post = at
	_rng.seed = hash(name_) + 5
	var r := RidgeMen.make(up.place, who, {"gun": "dc15s", "set": "loco", "mud": 0.6})
	man = RidgeTrenchMan.new()
	man.setup(r, up.place, up.place.solids, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(at.x, 0, at.y)))
	man.walk.circles = []
	man.on_step = func(p: Vector3, v: float) -> void: Sfx.play_from("step_ground", up.place, p, -20.0 + minf(v, 5.0), 0.12)
	_wait = _rng.randf_range(0.3, 1.2)
	return self


## It has cut him: down by the wall there.
func falls(spot: Transform3D) -> void:
	_down_there()
	hurt.falls(spot)


## He has been down there since before.
func sits(spot: Transform3D) -> void:
	_down_there()
	hurt.sits(spot)
	man.pos = spot.origin


func _down_there() -> void:
	man.stop_it()
	man.goal = null
	man.want = Vector3.ZERO
	man.aiming = false
	man.sits()
	target = null
	_burst = 0
	hurt = RidgeHurt.new(man.rig)
	hurt.look_at = func() -> Vector3: return _look


func gone() -> void:
	man.rig.queue_free()


## Back at his place, as if nothing had been (a new start).
func again() -> void:
	target = null
	ducks = 0.0
	_burst = 0
	_wait = _rng.randf_range(0.4, 1.4)
	man.stop_it()
	man.goal = null
	man.aiming = false
	man.down = false
	man.turn_to = null
	man.look = null
	man.rig.end_gesture()
	man.put(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(post.x, 0, post.y)))


func tick(dt: float) -> void:
	_clock += dt
	_wait -= dt
	_asked -= dt
	if hurt != null:
		_from_down_there(dt)
		return
	ducks -= dt
	_goes()
	_picks()
	var near := target != null and target.inside
	var walks := man.goal != null
	if target != null and not walks and (ducks <= 0.0 or near) and may_shoot:
		var at := target.middle()
		man.aim_to = at if man.aim_w() < 0.1 else man.aim_to.lerp(at, 1.0 - exp(-12.0 * dt))
		man.aiming = _wait <= 0.0 or near
		man.down = not near
		if man.ready():
			_gap -= dt
			if _gap <= 0.0 and _burst > 0:
				if up.free_for(self, target):
					_burst -= 1
					_gap = _rng.randf_range(0.2, 0.3)
					shots += 1
					last_shot = _clock
					up.mate_fires(self, target)
				else:
					_gap = 0.25
			elif _burst <= 0 and _gap <= -0.15:
				_burst = _rng.randi_range(2, 4)
				_wait = _rng.randf_range(0.5, 1.0) if near else _rng.randf_range(0.7, 1.7)
	else:
		man.aiming = false
		man.down = ducks > 0.0
		_looks_out(dt)
	man.tick(dt)


func _picks() -> void:
	if _asked <= 0.0 or target != null and not target.about():
		_asked = 0.35
		var t: RidgeTrenchDroid = up.sees(self)
		if t != target:
			target = t
			_wait = maxf(_wait, _rng.randf_range(0.25, 0.6))
			_burst = _rng.randi_range(2, 4)


## By the wall, his rifle in one hand: now and then one or two.
func _from_down_there(dt: float) -> void:
	hurt.tick(dt)
	man.pos = man.rig.position
	if not hurt.down:
		return
	_picks()
	if target == null:
		# (one is about to come over up there: his rifle is waiting for it)
		var it: RidgeTrenchDroid = up.gets_in()
		if it != null and absf(it.over - man.pos.z) < 3.2:
			hurt.aim(Vector3(up.lip_x(it.over) - 0.2, man.pos.y + 2.1, it.over))
			_wait = minf(_wait, 0.1)
			return
	if target == null or not may_shoot or _wait > 0.0:
		hurt.rest()
		_looks_out(dt)
		return
	hurt.aim(target.middle())
	if not hurt.ready():
		return
	_gap -= dt
	if _gap > 0.0:
		return
	if _burst <= 0:
		_burst = _rng.randi_range(1, 3)
		_wait = _rng.randf_range(0.9, 1.8)
	elif up.free_for(self, target):
		_burst -= 1
		_gap = _rng.randf_range(0.32, 0.5)
		shots += 1
		last_shot = _clock
		hurt.shot()
		up.mate_fires(self, target)
	else:
		_gap = 0.3


## To his place. But where one is about to get in there he goes, and stands in
## its way.
func _goes() -> void:
	var to := post
	var near := 0.12
	var it: RidgeTrenchDroid = up.gets_in()
	if it != null:
		var side := signf(man.pos.z - it.over) if absf(man.pos.z - it.over) > 0.1 else -1.0
		to = Vector2(it.pos.x, it.pos.z) if it.inside else Vector2(up.mid_x(it.over + side * 1.1), it.over + side * 1.1)
		near = 1.3 if it.inside else 0.35
	var here := Vector2(man.pos.x, man.pos.z)
	if here.distance_to(to) < near or it == null and man.goal == null and here.distance_to(to) < 0.45:
		man.goal = null
		man.want = Vector3.ZERO
		return
	var p := Vector3(to.x, 0, to.y)
	if not up.clear(man.pos, p):
		var q: Vector2 = up.along(man.pos, p)
		p = Vector3(q.x, 0, q.y)
	man.goal = p


## Nobody to be seen: he looks where they came from.
func _looks_out(dt: float) -> void:
	_looks -= dt
	if _looks <= 0.0:
		_looks = _rng.randf_range(1.2, 3.0)
		_look = Vector3(man.pos.x - 9.0, man.pos.y + 1.7, man.pos.z + _rng.randf_range(-7.0, 7.0))
	man.look = _look
	man.turn_to = Vector3(man.pos.x - 6.0, 0, man.pos.z + (_look.z - man.pos.z) * 0.3)
