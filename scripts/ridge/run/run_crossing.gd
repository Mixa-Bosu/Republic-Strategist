class_name RunCrossing
extends RunPart
## Across no man's land: Rook goes along the wire from the ridge to where it is
## cut, past a patrol and a gunship that still burns, over flat ground with two
## searchlights on it, and by a tank that doesn't know where it is. Then there
## are sandbags where there shouldn't be any.

const STOPS := {
	"": [Vector2(110.2, 1.7), 90.0],
	"ship": [Vector2(52.0, 1.5), 100.0],
	"wire": [Vector2(8.0, -10.0), 100.0],
	"tank": [Vector2(-70.0, -2.0), 90.0],
}
const ROUND := [Vector2(56, -2.5), Vector2(64, -8.6), Vector2(75, -13.8), Vector2(86, -15.0), Vector2(94, -20.0), Vector2(100, -30.0), Vector2(101, -38.0)]     ## the patrol's
const BY := [Vector2(8, 13), Vector2(20, 11.5), Vector2(31, 6.2), Vector2(40, 6.4), Vector2(50, 8.6), Vector2(64, 13.0), Vector2(84, 18.0)]            ## those who come by the gunship
const HEAR := 13.0
const LOSES := 5.0               ## seconds a searchlight keeps to where it saw you last
const SHELL := 0.55              ## seconds one of the tank's takes
## The pilot in his seat, all of it in the gunship's own space: how far Rook's
## head goes in at the canopy from where he stands (RunCrash.HATCH), what he
## looks at, and what his hand goes round by, over the sill.
const LEANS_IN := Vector3(-0.49, 0.0, 0.0)
const PILOT := Vector3(2.30, 2.12, -4.30)
const OVER_IT := Vector3(2.80, 2.50, -4.52)
## The hand on his shoulder: the middle of the palm, how the fingers lie, the
## way out of the shoulder there, how far each of them is shut, and which way
## the elbow goes.
const SHOULDER := [Vector3(2.379, 2.146, -4.205), Vector3(-0.45, -0.18, 0.87), Vector3(0.65, 0.61, 0.46),
	[Vector3(0.10, 0.10, 0.0), Vector3(0.0, 0.06, 0.05), Vector3(0.0, 0.08, 0.05), Vector3(0.03, 0.10, 0.08), Vector3(0.06, 0.14, 0.10)], Vector3(0.25, 0.75, -0.62)]
const SHAKES := 1.05             ## seconds he shakes him

var land: RunPlain
var tank: Node3D
var _hum: AudioStreamPlayer3D
var _patrol: RunSquad
var _by: RunSquad
var _more: RunSquad
var _guards: Array[RunSquad] = []
var _escort: RunSquad
var _bay := Vector2.ZERO         # the middle of the gunship's
var _here := 0.0                 # how long he has been at her
var _spotted := 0.0
var _lost := 9.0                 # seconds since a lamp had him
var _called := 0
var _called_t := 0.0
var _drive := -1.0               # seconds since the tank set off, less than 0: it stands
var _along := 0.0
var _path := Curve3D.new()
var _fires := 0.0
var _shells := 0                 # that it has fired at him
var _saw := Vector3.ZERO         # where it saw him last
var _lost_him := 0.0             # seconds since then
var _sees := 0.0
var _awake := false
var _shook := 0.0
var _ticked := 0.0
var _lying := 0.0
var _lamps: Array[Node3D] = []
var _watch: RunWatch
var _shaken := -1.0              # seconds since he took him by the shoulder, less than 0: he hasn't
var _pilot := {}                 # how the pilot sat, before that


func set_up(called := "run_plain", w := []) -> void:
	super(called, w)


func _lay() -> void:
	land = place as RunPlain
	_order = STOPS.keys()
	keep("b1", 6)
	var b := land.ship.transform * Vector3(1.8, 0, 0.9)
	_bay = Vector2(b.x, b.z)
	_watch = RunWatch.new(self)
	_watch.clear = _quiet


func _enters(at: String) -> void:
	var e: Array = STOPS.get(at, STOPS[""])
	rifle = "dc15s"
	var p: Vector2 = e[0]
	walk.pos = Vector3(p.x, land.lie(p.x, p.y), p.y)
	walk.yaw = deg_to_rad(e[1])
	walk.pitch = -0.05
	_patrol = null
	_by = null
	_more = null
	_guards.clear()
	_escort = null
	_here = 0.0
	_spotted = 0.0
	_lost = 9.0
	_called = 0
	_drive = -1.0
	_awake = false
	_sees = 0.0
	_lying = 0.0
	for l in _lamps:
		if is_instance_valid(l):
			l.queue_free()
	_lamps.clear()
	goal("Reach command")
	var up := land.climbable(RunPlain.START, 0)
	use((land.ladder[0].at as Transform3D) * Vector3(0, 1.3, 0), "Climb up", func() -> void: walk.climb(up),
		func() -> bool: return not walk.held and land.in_trench(walk.pos.x, walk.pos.z), 1.7)
	if at == "":
		walk.pos = up.foot
		walk.yaw = PI * 0.5
		after(0.0, func() -> void: walk.climb(up))
	_man_of_the_wire()
	_at_the_wreck()
	_watch.starts({"": 24.0, "ship": 34.0, "wire": 26.0}.get(at, 999.0))
	if not past("tank"):
		_by_the_lamps()
	_a_tank()


# ================================================================ the patrol

## Four of them along the wire, the first with a lamp.
func _patrol_comes() -> void:
	_patrol = squad("patrol", [], 2, [], true)
	_patrol.eyes = 13.0
	for i in 4:
		var d := (ROUND[1] as Vector2) - (ROUND[0] as Vector2)
		var p: Vector2 = (ROUND[0] as Vector2) - d.normalized() * (1.9 * i) + d.normalized().orthogonal() * (0.35 if i % 2 else -0.35)
		var r := put(_patrol, "b1", land.lies(p), 90.0 - rad_to_deg(d.angle()))
		r.beat = ROUND.slice(1).map(func(q: Vector2) -> Vector2: return q + Vector2(0.25, 0.35) * (0.8 if i % 2 else -0.8))
		if i == 0:
			_with_lamp(r)


## A lamp on its shoulder: one sees the fog in front of it before one sees it.
func _with_lamp(d: RunDroid) -> void:
	var n := Node3D.new()
	d.rig.add_child(n)
	n.position = Vector3(-0.17, 1.60, 0.12)
	_lamps.append(n)
	var s := SpotLight3D.new()
	n.add_child(s)
	s.rotation = Vector3(-0.10, PI, 0)
	s.light_color = Color("ffe2b0")
	s.light_energy = 3.4
	s.spot_range = 15.0
	s.spot_angle = 24.0
	s.spot_attenuation = 0.7
	s.shadow_enabled = false
	ColdLandLamps.cone(n, Vector3.ZERO, Vector3(0, -1.1, 11.0), 6.4, Color("ffdca8"), 0.11, 1.5)
	var g := CineKit.glow(0.9, Color("ffe2b0"), 0.9)
	n.add_child(g)
	g.position.z = 0.06
	d.fell.connect(func(_d: RunDroid) -> void: n.visible = false)


func _by_the_wire() -> void:
	if at_mark != "":
		return
	if _patrol == null:
		if walk.pos.x < 102.0:
			_patrol_comes()
		return
	if not _patrol.asleep or _patrol.left() == 0:
		if _said.has("heard patrol") and once("patrol cut off"):
			hud.hush()
		return
	if _nearest(_patrol) < HEAR and once("heard patrol"):
		for l: Array in [["b1", "Is it far?"], ["b1b", "Is what far?"], ["b1", "Anything."]]:
			say(l[0], l[1])


func _nearest(s: RunSquad) -> float:
	var best := INF
	if s != null:
		for d in s.droids:
			if d.alive():
				best = minf(best, d.far())
	return best


# ================================================================ the gunship

func _at_the_ship(dt: float) -> void:
	if past("wire") or walk.pos.x > 66.0:
		return
	var here := Vector2(walk.pos.x, walk.pos.z)
	var far := here.distance_to(RunPlain.SHIP)
	if at_mark == "" and far < 15.0:
		mark("ship")
	if at_mark != "ship":
		return
	if far < 13.0:
		_here += dt
	if _by == null:
		if here.distance_to(_bay) < 4.5 and _here > 1.5 or _here > 12.0 or here.x < 34.0:
			_three_come()
	elif _by.left() == 0 and _more == null and once("more"):
		after(3.2, _three_more)


func _three_come() -> void:
	_by = squad("by", [], 2, [], true)
	_by.eyes = 11.0
	_by.presses = 3.5
	for i in 3:
		var d := (BY[1] as Vector2) - (BY[0] as Vector2)
		var side := Vector2(0, 0.9 * (i - 1))
		var r := put(_by, "b1", land.lies((BY[0] as Vector2) - d.normalized() * 1.6 * i + side), 90.0)
		r.pace = 1.45
		r.beat = BY.slice(1).map(func(q: Vector2) -> Vector2: return q + side)


## For the noise: out of the fog, from where he has come from.
func _three_more() -> void:
	_more = squad("more", [], 2, [], true)
	_more.presses = 3.0
	var i := 0
	for p: Vector2 in [Vector2(65, 5), Vector2(67, 12), Vector2(63, 20)]:
		var d := put(_more, "b1", land.lies(p), -90.0)
		d.wake(0.2 + 0.5 * i)
		i += 1
	_more.asleep = false
	_more.saw(you.head())
	_more.done.connect(func() -> void:
		after(1.6, func() -> void: say("rook", "They've gone round us.")))


# ================================================================ the end of the wire

func _man_of_the_wire() -> void:
	papers.lay("pad", land.spots.pad)
	var gone := {}
	var r := land.dead[0]
	use(RunDead.pulse(r, r.global_position).at, "Check him", func() -> void:
		gone["yes"] = true
		work.feels_for(r),
		func() -> bool: return gone.is_empty(), 1.7)


## The two who came down with the gunship. He has a word for the first of them,
## and one for the other.
func _at_the_wreck() -> void:
	_shaken = -1.0
	_pilot_sits(0.0)
	var gone := {}
	var says := func(words: String) -> void:
		var first := gone.size() == 1
		after(2.2, func() -> void: say("rook", "Not everyone made it out." if first else words))
	var t := land.crash.trooper
	use(RunDead.pulse(t, t.global_position).at, "Check him", func() -> void:
		gone["trooper"] = true
		work.feels_for(t)
		says.call("He got clear. Not far enough."),
		func() -> bool: return not gone.has("trooper") and _calm(), 1.7)
	use(land.crash.pilot.bone_pos("head"), "Check the pilot", func() -> void:
		gone["pilot"] = true
		_leans_in()
		says.call("Still strapped in."),
		func() -> bool: return not gone.has("pilot") and _calm(), 2.6)


## Over the edge of the open canopy: a hand on the pilot's shoulder, and he
## shakes him a little.
func _leans_in() -> void:
	var x := land.crash.global_transform
	var up := x.basis.orthonormalized()
	var h := x * RunCrash.HATCH
	var stand := land.lies(Vector2(h.x, h.z))
	work.at_it({"at": x * PILOT, "stand": stand, "over": up * LEANS_IN, "tall": 1.74, "in": 1.15, "secs": 2.6, "out": 1.05,
		"by": x * OVER_IT,
		"hands": func(side: String, _k: float) -> Array:
			if side == "l":
				return []
			var back := _torso_turns(_shaken)
			var spine: Vector3 = _pilot.spine
			return [x * (spine + back * (SHOULDER[0] - spine)), up * (back * SHOULDER[1]), up * (back * -SHOULDER[2]), 0.3, SHOULDER[3], up * SHOULDER[4]],
		"each": func(k: float) -> void:
			if _shaken < 0.0 and k > 0.13:
				_shaken = 0.0
				Sfx.play("armour_move", -15.0, 0.08, 0.9)})


## Twice, and not hard.
func _torso_turns(t: float) -> Basis:
	if t <= 0.0 or t >= SHAKES:
		return Basis.IDENTITY
	var u := t / SHAKES
	var push := sin(u * TAU * 2.0) * sin(PI * u)
	return Basis(Vector3(-0.25, 0.45, 0.86).normalized(), deg_to_rad(3.2) * push)


## The pilot, that long after it: his head has rolled over to the side, and
## that is how it stays.
func _pilot_sits(t: float) -> void:
	var r: TrooperRig = land.crash.pilot
	var sk := r.skeleton()
	if _pilot.is_empty():
		var ship: Transform3D = land.crash.global_transform.affine_inverse() * sk.global_transform
		_pilot = {"to": ship.basis.orthonormalized().inverse(), "bones": []}
		for n: String in ["Spine", "Neck1", "Head1"]:
			var b := sk.find_bone("ValveBiped.Bip01_" + n)
			_pilot.bones.append([b, sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized(), sk.get_bone_pose_rotation(b)])
			if n == "Spine":
				_pilot["spine"] = ship * sk.get_bone_global_pose(b).origin
	# (it goes slowly at first, a little too far, and comes to rest)
	var s := maxf(0.0, t - 0.22)
	var rolls := 1.0 - exp(-3.4 * s) * (cos(5.2 * s) + 3.4 / 5.2 * sin(5.2 * s))
	var over := Basis(Vector3.UP, deg_to_rad(-17.0)) * Basis(Vector3.RIGHT, deg_to_rad(-6.0)) * Basis(Vector3.BACK, deg_to_rad(26.0))
	var turn := over.get_rotation_quaternion()
	var all := [_torso_turns(t).get_rotation_quaternion(), Quaternion.IDENTITY.slerp(turn, 0.45 * rolls), Quaternion.IDENTITY.slerp(turn, 0.55 * rolls)]
	for i in 3:
		var e: Array = _pilot.bones[i]
		var there: Basis = (e[1] as Basis).inverse() * (_pilot.to as Basis)
		sk.set_bone_pose_rotation(e[0], ((there * Basis(all[i] as Quaternion) * there.inverse()).get_rotation_quaternion() * (e[2] as Quaternion)).normalized())


## Is nobody after him?
func _calm() -> bool:
	return squads.values().all(func(s: RunSquad) -> bool: return s.asleep or s.left() == 0)


## May their gunship come over now?
func _quiet() -> bool:
	return walk.pos.x < 98.0 and walk.pos.x > -56.0 and at_mark != "tank" and not busy() and _calm()


func _at_the_end() -> void:
	if at_mark in ["wire", "tank"]:
		return
	var d := Vector2(walk.pos.x, walk.pos.z).distance_to(RunPlain.CUT)
	if d < 6.0 and (_by == null or _by.left() == 0 or _by.asleep) and (_more == null or _more.left() == 0):
		mark("wire")
	if d < 2.8 and once("cut"):
		after(0.7, func() -> void: say("rook", "Cut."))


# ================================================================ the searchlights

func _by_the_lamps() -> void:
	for i in land.lamps_.size():
		var l := land.lamps_[i]
		l.after = Vector3.INF
		var s := squad("guard%d" % i, [], 1, [], true) as RunOpenSquad
		s.keeps = true
		s.eyes = 9.0
		s.reach = 17.0
		s.presses = 0.0
		var at := l.position
		put(s, "b1", land.lies(Vector2(at.x + 1.5, at.z - 1.3)), 90.0)
		put(s, "b1", land.lies(Vector2(at.x - 0.4, at.z + 1.7)), 60.0)
		_guards.append(s)


func _in_the_light(dt: float) -> void:
	if walk.pos.x > 16.0 or _guards.is_empty():
		return
	var lit := false
	for l in land.lamps_:
		if not busy() and walk.pos.x < 4.0 and l.on_him(you):
			lit = true
	_spotted = minf(1.0, _spotted + dt * 2.2) if lit else maxf(0.0, _spotted - dt * 0.8)
	_lost = 0.0 if lit and _spotted > 0.7 else _lost + dt
	var on := _lost < LOSES
	for i in land.lamps_.size():
		var l := land.lamps_[i]
		if on:
			if _lost < 0.05:
				l.after = walk.pos
		else:
			l.after = Vector3.INF
	if _spotted > 0.7 and _lost < 0.05:
		if once("lamp has him"):
			_note("in the light")
			Sfx.play_from("b1_alert", place, land.lamps_[0].position, 4.0, 0.05)
		for g in _guards:
			g.wake()
		_called_t -= dt
		if _called < 2 and _called_t <= 0.0:
			_called_t = 22.0
			_called += 1
			after(3.0, _they_come.bind(_called))
	for g in _guards:
		g.lit = _lost < 0.8
	for k in ["called1", "called2"]:
		if squads.has(k):
			(squads[k] as RunSquad).lit = _lost < 0.8


## Three from the far side of the lamps, to where the light is.
func _they_come(n: int) -> void:
	if past("tank"):
		return
	var s := squad("called%d" % n, [], 2, [], true)
	s.presses = 3.0
	s.reach = 22.0
	for i in 3:
		var p := Vector2(minf(walk.pos.x - 24.0, -44.0), clampf(walk.pos.z + (i - 1) * 6.0, -24.0, 24.0))
		put(s, "b1", land.lies(p), 90.0).wake(0.4 * i)
	s.asleep = false
	s.saw(you.head())


func _ends_at(from: Vector3, to: Vector3) -> void:
	for l in land.lamps_:
		if l.shot(from, to):
			l.breaks()
			fx.sparks(l.head(), (from - to).normalized(), 26, Color(1.0, 0.86, 0.6), 1.3)
			sight.hit(true)
			_note("a lamp is out")
			for g in _guards:
				g.wake()
			for o in land.lamps_:
				if not o.dead:
					o.after = walk.pos + Vector3(_rng.randf_range(-4, 4), 0, _rng.randf_range(-4, 4))
					_lost = minf(_lost, LOSES - 2.5)
	if tank != null and tank.visible and tank.position.distance_to(to) < 4.0:
		Sfx.play_from("hit_metal", place, to, 0.0, 0.1)
		_tank_knows()


# ================================================================ the tank

func _a_tank() -> void:
	if tank == null:
		tank = EnvProps.scene_part(RunArmy.TANK, "aat")
		EnvProps.tint(tank, Color("8d8a80"))
		place.add_child(tank)
		for s: float in [-1.0, 1.0]:
			ColdLandLamps.cone(tank, Vector3(s * 0.62, 0.95, 2.2), Vector3(s * 1.1, -0.6, 17.0), 5.0, Color("ffd9a2"), 0.10, 1.4)
			var g := CineKit.glow(0.9, Color("ffdca8"), 0.9)
			tank.add_child(g)
			g.position = Vector3(s * 0.62, 0.95, 2.3)
		var l := SpotLight3D.new()
		tank.add_child(l)
		l.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.10), Vector3(0, 1.0, 2.1))
		l.light_color = Color("ffd6a0")
		l.light_energy = 3.2
		l.spot_range = 20.0
		l.spot_angle = 27.0
		l.spot_attenuation = 0.7
		_hum = Sfx.loop_at("tank_hover", tank, 1.0, 7.0, 60.0)
		var h := RunPlain.HOLE
		_path.clear_points()
		for p: Array in [[Vector2(-101.0, 10.5), Vector2(3, 0.0)], [Vector2(-95.0, 9.6), Vector2(3, -0.8)], [h + Vector2(0.0, 4.5), Vector2(4, 0.2)], [h + Vector2(12.0, 7.5), Vector2(4, 2.4)], [h + Vector2(26.0, 20.0), Vector2(4, 5)], [h + Vector2(36.0, 38.0), Vector2(3, 6)]]:
			var q: Vector2 = p[0]
			var t_: Vector2 = p[1]
			_path.add_point(Vector3(q.x, 0, q.y), -Vector3(t_.x, 0, t_.y), Vector3(t_.x, 0, t_.y))
	_along = 0.0
	tank.visible = true
	_puts_tank(1.0)
	_escort = squad("escort", [], 2, [], true)
	_escort.eyes = 11.0
	_escort.reach = 20.0
	for e: Array in [[Vector2(3.6, -3.4), 40.0], [Vector2(5.2, -2.3), 215.0], [Vector2(-1.5, -3.6), 120.0], [Vector2(-3.4, 3.2), 60.0]]:
		put(_escort, "b1", land.lies(Vector2(-101.0, 10.5) + (e[0] as Vector2)), e[1])
	_escort.woke.connect(func() -> void: _tank_knows())


func _puts_tank(k: float) -> void:
	var p := _path.sample_baked(_along)
	var q := _path.sample_baked(minf(_along + 1.6, _path.get_baked_length()))
	var y := (land.top(p.x, p.z) + land.top(q.x, q.z)) * 0.5
	tank.position = Vector3(p.x, lerpf(tank.position.y, y + 0.38 + 0.04 * sin(clock * 1.3), k), p.z)
	var way := q - p
	if way.length() > 0.1:
		tank.rotation.y = lerp_angle(tank.rotation.y, atan2(way.x, way.z), k)
	tank.rotation.x = 0.012 * sin(clock * 0.9)
	tank.rotation.z = 0.014 * sin(clock * 0.7 + 1.0)


func _tank_knows() -> void:
	if _awake:
		return
	_awake = true
	_shells = 0
	_saw = walk.pos
	_lost_him = 0.0
	_fires = 1.1
	_escort.wake()
	hud.hush()


## Down in a hole, where neither of them can look.
func _tucked() -> bool:
	return walk.low and land.lie(walk.pos.x, walk.pos.z) < land.bare(walk.pos.x, walk.pos.z) - 0.45


func _by_the_tank(dt: float) -> void:
	if tank == null or walk.pos.x > -56.0:
		return
	if walk.pos.x < -66.0 and at_mark != "tank":
		mark("tank")
		_note("tank")
	var d := Vector2(walk.pos.x - tank.position.x, walk.pos.z - tank.position.z)
	var far := d.length()
	if not _awake and far < 27.0 and once("heard tank"):
		if _escort.left() > 1:
			for l: Array in [["b1", "Can I ride on the tank?"], ["b1b", "Are you a tank?"], ["b1", "No."], ["b1b", "Then walk."]]:
				say(l[0], l[1])
		after(7.0, func() -> void:
			if _drive < 0.0 and not _awake:
				_drive = 0.0
				_sets_off())
	_lying = _lying + dt if _tucked() else 0.0
	if _drive >= 0.0 and not _awake:
		_drive += dt
		var was := _along
		_along = minf(_along + dt * 2.5 * smoothstep(0.0, 2.5, _drive), _path.get_baked_length())
		if was < _path.get_baked_length() - 0.1:
			_puts_tank(1.0 - exp(-5.0 * dt))
		else:
			tank.visible = false
	else:
		_puts_tank(1.0 - exp(-3.0 * dt))
	if tank.visible:
		# (it shakes the ground, and what's on the edge of the hole comes down on you)
		var close := clampf(1.0 - (far - 3.0) / 11.0, 0.0, 1.0)
		if _drive > 1.0:
			bits.shake = maxf(bits.shake, close * 0.42)
			_shook -= dt
			if close > 0.45 and _shook <= 0.0:
				_shook = 0.22
				var e := walk.eye().origin
				mud(e + Vector3(_rng.randf_range(-0.8, 0.8), 0.7, _rng.randf_range(0.2, 1.2)), 5, 0.3)
		_ticked -= dt
		if _ticked <= 0.0:
			_ticked = 0.2
			_eyes_of_it(d, far)
	if _awake:
		_fires -= dt
		if not busy() and far < 34.0 and not _tucked() and land.sees(tank.position + Vector3.UP * 1.9, you.head()):
			_lost_him = 0.0
			_saw = walk.pos + walk.vel * SHELL * 0.6
		else:
			_lost_him += dt
		if _fires <= 0.0 and tank.visible and not busy() and far < 34.0 and _lost_him < 1.2:
			_fires = 3.8 if _shells == 0 else 2.6
			_cannon()
		elif _lost_him > 9.0 and _escort.droids.all(func(r: RunDroid) -> bool: return not r.alive()):
			_awake = false
			if _drive < 0.0:
				_drive = 0.0
				_sets_off()


func _sets_off() -> void:
	# (its men go beside it, on the side away from the hole)
	var i := 0
	for r in _escort.droids:
		if r.alive():
			r.pace = 1.9
			var off := Vector2(-1.0 - i * 1.7, 3.6 + 0.8 * (i % 2))
			r.beat = []
			for k in range(1, 9):
				var p := _path.sample_baked(_path.get_baked_length() * k / 8.0)
				var q := _path.sample_baked(_path.get_baked_length() * k / 8.0 - 1.0)
				var w := Vector2(p.x - q.x, p.z - q.z).normalized()
				r.beat.append(Vector2(p.x, p.z) + w * off.x + Vector2(-w.y, w.x) * off.y)
			i += 1


## Has it seen him?
func _eyes_of_it(d: Vector2, far: float) -> void:
	if _awake or busy():
		return
	var ahead := Vector2(sin(tank.rotation.y), cos(tank.rotation.y))
	var most := 10.5 if walk.low else 18.0
	var yes: bool = far < 3.4 or not _tucked() and far < most and absf(ahead.angle_to(d)) < 1.0 and land.sees(tank.position + Vector3.UP * 1.9, you.head())
	_sees = _sees + 0.2 if yes else maxf(0.0, _sees - 0.1)
	if _sees > 1.0:
		_tank_knows()


func _cannon() -> void:
	var from := tank.to_global(Vector3(0, 1.75, 3.2))
	var to := _saw
	if _shells == 0:
		# (the first one falls short, and he knows)
		to += ((from - to) * Vector3(1, 0, 1)).normalized() * 4.0
	_shells += 1
	to.y = land.top(to.x, to.z)
	var way := (to - from).normalized()
	_muzzle(from, way, RED, 2.6)
	_glows(from, RED, 1.2)
	Sfx.play_from("tank_cannon", place, from, 4.0, 0.05)
	_bolt(from, to, RED, "ground")
	after(SHELL, func() -> void: _blast(to + Vector3.UP * 0.2, 1.35))


# ================================================================ a frame

func _runs(dt: float) -> void:
	for l in land.lamps_:
		l.tick(dt)
	_by_the_wire()
	_at_the_ship(dt)
	if _shaken >= 0.0 and _shaken < 4.0:
		_shaken += dt
		_pilot_sits(_shaken)
	_at_the_end()
	_in_the_light(dt)
	_by_the_tank(dt)
	_watch.tick(dt)
	# those who have gone off into the fog
	for k: String in squads.keys():
		var s := squads[k] as RunSquad
		if s.asleep and k in ["patrol", "by"] and _nearest(s) > 46.0 and s.droids.any(func(d: RunDroid) -> bool: return d._leg > 2 or d.beat.is_empty()):
			drop(k)
			if k == "by":
				once("more")
	if walk.pos.x < RunPlain.ENDS and once("over"):
		_there()


func _hints() -> void:
	var hide := not walk.low and (
		_patrol != null and _patrol.asleep and _nearest(_patrol) < 24.0
		or tank != null and tank.visible and not _awake and walk.pos.x < -78.0 and _drive < 9.0 and at_mark == "tank")
	if hide:
		hud.prompt("Space", "Get down")
	else:
		super()


func _there() -> void:
	_busy = true
	hud.hush()
	await hud.fade_out(0.8)
	if not ended:
		finish(takes_along())
