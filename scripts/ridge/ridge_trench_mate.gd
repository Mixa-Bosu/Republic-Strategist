class_name RidgeTrenchMate
extends RefCounted
## One of those who are in the trench with you (RidgeTrench): the sergeant, or a
## man whose name you don't know. He has his place along the wall, keeps down
## behind it, comes up, lets go a few, and is down again. When one with a blade
## is at him he stops it with his rifle. Whoever has the fight says whom he sees
## and where his bolts go.

var up: Node3D                   ## the part (RidgeTrench)
var man: RidgeTrenchMan
var who := ""                    ## "sgt", "a", "b", "c"
var post := Vector2.ZERO
var target: RidgeTrenchDroid
var may_shoot := true
var ducks := 0.0                 ## he is in your line of fire: down for this long
var shots := 0
var last_shot := -9.0
var tends: RidgeTrenchMan        ## the one he looks after
var _wait := 0.0
var _burst := 0
var _gap := 0.0
var _looks := 0.0
var _look := Vector3.ZERO
var _asked := 0.0
var _parry := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func setup(part: Node3D, name_: String, at: Vector2) -> RidgeTrenchMate:
	up = part
	who = name_
	post = at
	_rng.seed = hash(name_) + 5
	var r := RidgeMen.make(up.place, who, {"gun": "dc15s", "set": "loco", "mud": 0.75 if who != "sgt" else 0.6})
	man = RidgeTrenchMan.new()
	man.setup(r, up.place, up.place.solids, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(at.x, 0, at.y)))
	man.walk.circles = []
	man.on_step = func(p: Vector3, v: float) -> void: Sfx.play_from("step_ground", up.place, p, -20.0 + minf(v, 5.0), 0.12)
	_wait = _rng.randf_range(0.3, 1.2)
	return self


func alive() -> bool:
	return man.mode != VetDashMan.DEAD


## Back at his place, as if nothing had been (a new start).
func again() -> void:
	target = null
	tends = null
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
	if not alive() or man.busy():
		man.tick(dt)
		return
	_wait -= dt
	ducks -= dt
	_parry -= dt
	_goes()
	_asked -= dt
	if _asked <= 0.0 or target != null and not target.about():
		_asked = 0.35
		var t: RidgeTrenchDroid = up.sees(self)
		if t != target:
			target = t
			_wait = maxf(_wait, _rng.randf_range(0.25, 0.6))
			_burst = _rng.randi_range(2, 4)
	var near := target != null and target.inside
	var walks := man.goal != null
	if target != null and not walks and (ducks <= 0.0 or near) and may_shoot:
		var at := target.middle()
		man.aim_to = at if man.aim_w() < 0.1 else man.aim_to.lerp(at, 1.0 - exp(-12.0 * dt))
		man.aiming = _wait <= 0.0 or near
		man.down = not near
		if man.ready() and _parry <= 0.0:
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
				_wait = _rng.randf_range(0.5, 1.0) if near else _rng.randf_range(0.9, 2.2)
	else:
		man.aiming = false
		man.down = ducks > 0.0
		_looks_out(dt)
	man.tick(dt)


## To his place, or to where he has been sent.
func _goes() -> void:
	var to := post
	if tends != null:
		to = Vector2(tends.pos.x, tends.pos.z)
	var here := Vector2(man.pos.x, man.pos.z)
	var near := 1.1 if tends != null else 0.12
	if here.distance_to(to) < near or tends == null and man.goal == null and here.distance_to(to) < 0.45:
		man.goal = null
		man.want = Vector3.ZERO
		if tends != null:
			_kneels()
		return
	var p := Vector3(to.x, 0, to.y)
	if not up.clear(man.pos, p):
		var q: Vector2 = up.along(man.pos, p)
		p = Vector3(q.x, 0, q.y)
	man.goal = p


## By the one who was hit, both hands on him.
func _kneels() -> void:
	var c := tends
	tends = null
	var chest: Vector3 = c.rag.middle() if c.rag != null else c.pos + Vector3.UP * 0.2
	var from := (man.pos - chest) * Vector3(1, 0, 1)
	var at := chest + from.normalized() * 0.62
	var q := man.walk.resolve(Vector2(at.x, at.z))
	man.work({"at": Vector3(q.x, man.pos.y, q.y), "face": chest, "point": chest + Vector3.UP * 0.10, "secs": 7.0, "kneel": true, "wide": 0.10, "lean": 0.42, "fiddles": 1.6})


## Nobody to be seen: he looks where they came from.
func _looks_out(dt: float) -> void:
	_looks -= dt
	if _looks <= 0.0:
		_looks = _rng.randf_range(1.2, 3.0)
		_look = Vector3(man.pos.x - 9.0, man.pos.y + 1.7, man.pos.z + _rng.randf_range(-7.0, 7.0))
	man.look = _look
	man.turn_to = Vector3(man.pos.x - 6.0, 0, man.pos.z + (_look.z - man.pos.z) * 0.3)


## Its edge comes down on him: his rifle's across him.
func parries(d: RidgeTrenchDroid) -> void:
	_parry = 0.8
	man.aiming = false
	man.turn_to = d.pos
	man.rig.gesture("melee/block", 0.1, 1.3)
