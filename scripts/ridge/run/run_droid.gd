class_name RunDroid
extends RefCounted
## A droid on Rook's run to command. In a trench it stands round a corner where
## you can't see it, steps out, aims, lets go two or three and steps back; it
## gets down behind what is low; and with nothing to stand behind it fights
## where it is. Where it goes is its squad's business (RunSquad).
##
##   var d := RunDroid.new().setup(part, squad, "b1", at, yaw)
##
## fired(droid, from): a bolt leaves it; the part says where that goes.

signal fired(d: RunDroid, from: Vector3)
signal fell(d: RunDroid)

enum {POST, STARTLED, GO, HIDE, OUT, OPEN, BACK, REELS, OFF}

const KINDS := {
	"b1": {"lives": 2, "run": 4.2, "clip": 4.0, "step": 1.5, "tall": 1.86, "aim": [0.26, 0.44], "burst": [2, 4], "gap": [0.20, 0.32], "hides": [0.45, 1.4]},
	"oom": {"lives": 3, "run": 4.2, "clip": 4.0, "step": 1.5, "tall": 1.86, "aim": [0.24, 0.40], "burst": [3, 4], "gap": [0.18, 0.28], "hides": [0.5, 1.5]},
	"gun": {"lives": 3, "run": 4.6, "clip": 4.0, "step": 2.0, "tall": 1.86, "aim": [0.24, 0.4], "burst": [3, 4], "gap": [0.16, 0.24], "hides": [0.4, 1.1]},
	"blade": {"lives": 2, "run": 4.4, "clip": 4.2, "step": 1.6, "tall": 1.86, "aim": [0.3, 0.4], "burst": [0, 0], "gap": [0.2, 0.2], "hides": [0.4, 0.8]},
	"b2": {"lives": 22, "run": 1.45, "clip": 1.5, "step": 0.9, "tall": 1.95, "aim": [0.5, 0.7], "burst": [4, 6], "gap": [0.2, 0.28], "hides": [0.2, 0.4]},
}
const LOW := 1.24                ## how tall it is while it's down
const WIDE := 0.25
const SEES := 15.0               ## metres, before it has been told of you
const HEAD := 0.85               # a hit higher up than that, of its height, is one in the head: that is enough for all but a B2
const BACKS := 8                 # a B2 from behind: so many hits do for it

var up: Node3D                   ## the part (RunPart): place, fx, you ..
var squad: RunSquad
var nr := 0                      ## which one of them it is
var land: RunLand
var kind := "b1"
var how: Dictionary
var rig: DroidRig
var foe: Object                  ## whom it is after: RunYou, or a mate of yours
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var mode: int = POST
var t := 0.0
var lives := 1
var _ducks := false              # hit, it goes back behind its corner (or it shoots back at once)
var stand := {}                  ## where it fights from: {hide, out, low, tile}
var orders := ""                 ## "press": it comes for you
var shots := 0
var firing := false
var blind := Vector3.INF         ## it fires at where you were, not at you
var wrecked: DroidWreck
var _wait := 0.0
var _burst := 0
var _gap := 0.0
var _yaw_v := 0.0
var _way := PackedVector2Array()
var _way_to := Vector2.INF
var _way_t := 0.0
var _at := 0
var _to := Vector3.ZERO
var _stuck := 0.0
var _side := 1.0
var _low := false
var _shy := 0.0
var _notices := 0.0              # 1: it has seen you
var _look := Vector3.ZERO
var _looked := 0.0               # until it looks again whether you see it
var _push := Vector3.ZERO
var _foot := 0
var _dropped: Node3D
var _shape: ShaderMaterial
var _glow_t := -1.0
var beat: Array = []             ## what it walks along before it knows of you: places on the ground
var pace := 1.3                  ## ... and how fast
var _leg := 0
var _over := {}                  # it comes over the sandbags: {from, lip, to, t}
var _rng := RandomNumberGenerator.new()


## One that is only made, for whoever keeps some ready.
static func made(what: String, paint := "") -> DroidRig:
	if what in ["gun", "blade"]:
		return RidgeTrenchDroid.made("commando" if what == "gun" else "blade")
	var r := DroidRig.create(what == "oom", false, false, what if what != "oom" else "b1", paint)
	_edges(r)
	return r


## Dark things in a dark trench: some light stays on their edges, and the mist
## doesn't swallow them whole (RidgeTrenchDroid.SHAPE).
static var _lit := {}

static func _edges(r: DroidRig) -> void:
	var s := CineKit.shader_mat(RidgeTrenchDroid.SHAPE, {"most": 0.42})
	s.render_priority = -10
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		m.material_overlay = s
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as BaseMaterial3D
			if was == null or was.albedo_texture == null:
				continue
			if not _lit.has(was):
				var n := was.duplicate() as BaseMaterial3D
				if not was.emission_enabled:
					n.emission_enabled = true
					n.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					n.emission_texture = was.albedo_texture
					n.emission = Color(0.72, 0.82, 1.0)
					n.emission_energy_multiplier = 0.11
				n.rim_enabled = true
				n.rim = 0.35
				n.rim_tint = 0.4
				_lit[was] = n
			m.set_surface_override_material(i, _lit[was])
	r.set_meta("shape", s)
	dull(r)


## Its blaster is all metal: under a night sky it would shine as pale as the fog.
static var _dull: BaseMaterial3D

static func dull(r: DroidRig) -> void:
	var g := r._gun as MeshInstance3D
	if g == null or g.mesh == null:
		return
	if _dull == null:
		var was := g.mesh.surface_get_material(0) as BaseMaterial3D
		if was == null:
			return
		_dull = was.duplicate()
		_dull.metallic = 0.25
		_dull.metallic_specular = 0.3
		_dull.roughness = 0.8
		_dull.roughness_texture = null
	g.set_surface_override_material(0, _dull)


func setup(part: Node3D, of: RunSquad, what: String, at: Vector3, deg: float, r: DroidRig = null) -> RunDroid:
	up = part
	squad = of
	land = part.place
	kind = what
	how = KINDS[what]
	lives = how.lives
	foe = part.you
	_rng.seed = hash(at) + hash(what)
	rig = r if r != null else made(what)
	if rig.get_parent() == null:
		land.add_child(rig)
	rig.visible = true
	rig.process_mode = Node.PROCESS_MODE_INHERIT
	if rig.body != null:
		rig.body.keep_pose = true
	_shape = rig.get_meta("shape") if rig.has_meta("shape") else null
	pos = Vector3(at.x, land.lie(at.x, at.z), at.z)
	yaw = deg_to_rad(deg)
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_wait = _rng.randf_range(0.4, 3.0)
	_place()
	rig.drive("idle", _rng.randf_range(0.9, 1.1), 0.0)
	return self


func alive() -> bool:
	return mode != OFF


func awake() -> bool:
	return mode != OFF and mode != POST


func tall() -> float:
	return LOW if _low else float(how.tall)


## How far along a shot it meets it, or -1.
func struck(from: Vector3, way: Vector3, kindly := 0.0) -> float:
	return HubWalk.ray_cylinder(from, way, pos, WIDE + kindly, tall()) if alive() and rig.visible else -1.0


func middle() -> Vector3:
	return pos + Vector3.UP * (tall() * 0.72)


func far() -> float:
	return Vector2(foe.pos.x - pos.x, foe.pos.z - pos.z).length()


## Does it step over our charges? (One that goes about its business does.)
func knows_traps() -> bool:
	return false


## It heard something there. loud: how far off that can be heard, metres.
func hears(at: Vector3, loud: float) -> void:
	if mode == POST and Vector2(at.x - pos.x, at.z - pos.z).length() < loud:
		squad.wake(self)


## Somebody has told it. after: how long that takes to get through to it.
func wake(after := 0.0) -> void:
	if mode == POST:
		_go(STARTLED)
		_wait = after


# ================================================================ a frame

func tick(dt: float) -> void:
	if mode == OFF:
		return
	t += dt
	_wait -= dt
	_looked -= dt
	_way_t -= dt
	if not _over.is_empty():
		_vaults(dt)
		return
	match mode:
		POST:
			_post(dt)
		STARTLED:
			_startled(dt)
		GO:
			_runs(dt)
		HIDE:
			_hides(dt)
		OUT:
			_out(dt)
		OPEN:
			_open(dt)
		BACK:
			_steps_back(dt)
		REELS:
			_reels(dt)
	_place()
	_feet()
	_dims(dt)


## Over the sandbags and down into the trench, `after` seconds from now: from
## there on it knows about you. from: where it comes running from, up there.
func comes_over(from: Vector3, to: Vector3, after := 0.0) -> void:
	var way := (to - from) * Vector3(1, 0, 1)
	var lip := to - way.normalized() * 1.35
	if to.y > land.top(to.x, to.z) - 0.8:
		to.y = _up_there(to)
	_over = {"from": from, "lip": Vector3(lip.x, _up_there(lip) + 0.55, lip.z), "to": to, "t": -after, "was": false}
	pos = Vector3(from.x, _up_there(from), from.z)
	yaw = atan2(way.x, way.z)
	rig.visible = false
	rig.position = pos
	rig.rotation.y = yaw


## Up on the ground there, or on what stands on it.
func _up_there(p: Vector3) -> float:
	var g := land.top(p.x, p.z)
	return maxf(g, land.stands(p.x, p.z, g + 0.6))


func _vaults(dt: float) -> void:
	_over.t = float(_over.t) + dt
	var u: float = _over.t
	if u < 0.0:
		return
	if not rig.visible:
		rig.visible = true
		rig.drive("run", 1.0, 0.0)
	var a: Vector3 = _over.from
	var lip: Vector3 = _over.lip
	var b: Vector3 = _over.to
	var runs := Vector2(a.x, a.z).distance_to(Vector2(lip.x, lip.z)) / 4.6
	if u < runs:
		var p := a.lerp(lip, u / runs)
		p.y = lerpf(_up_there(p), lip.y, smoothstep(0.72, 1.0, u / runs))
		pos = p
	else:
		if not _over.was:
			_over.was = true
			rig.drive("idle_aiming", 1.0, 0.18)
			Sfx.play_from("armour_move", land, pos, 0.0, 0.1, 0.8)
		var s := (u - runs) / 0.62
		pos = lip.lerp(b, minf(s, 1.0))
		pos.y = lerpf(lip.y, b.y, minf(s, 1.0) * minf(s, 1.0)) + 0.32 * sin(minf(s, 1.0) * PI)
		if s >= 1.0:
			pos = b
			_over = {}
			Sfx.play_from("boots_land", land, pos, 2.0, 0.08, 0.8)
			_landed()
	rig.position = pos
	rig.rotation.y = yaw


## It's in the trench, and it knows you are too.
func _landed() -> void:
	_go(STARTLED)
	_wait = 0.0


func _go(m: int) -> void:
	rig.carry = ""
	mode = m
	t = 0.0
	firing = false


func _place() -> void:
	var g := land.stands(pos.x, pos.z, pos.y)
	pos.y = g if absf(g - pos.y) > 0.6 else lerpf(pos.y, g, 0.3)
	rig.position = pos
	rig.rotation.y = yaw


func _swing(to: float, w: float, most: float, dt: float) -> void:
	_yaw_v += (angle_difference(yaw, to) * w * w - 2.0 * w * _yaw_v) * dt
	_yaw_v = clampf(_yaw_v, -most, most)
	yaw += _yaw_v * dt


func _to_foe() -> float:
	return atan2(foe.pos.x - pos.x, foe.pos.z - pos.z)


func _eyes_on(at: Variant, aims := false) -> void:
	if rig.body != null:
		rig.body.look_at = null if aims else at
		rig.body.aim_at = at if aims else null


## Can it see him from there, over the rifle in its arms?
func sees_from(p: Vector3) -> bool:
	if far() > squad.reach and not squad.lit:
		return false
	return land.sees(p + Vector3.UP * (1.42 if not _low else 0.95), foe.head() + Vector3.DOWN * 0.06)


# ================================================================ before it knows

func _post(dt: float) -> void:
	if not beat.is_empty():
		_on_beat(dt)
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.6, 4.4)
		var a := yaw + _rng.randf_range(-1.0, 1.0)
		_look = pos + Vector3(sin(a) * 6.0, _rng.randf_range(1.1, 1.8), cos(a) * 6.0)
	_eyes_on(_look)
	if _looked > 0.0:
		return
	_looked = 0.12
	if notices(foe):
		_notices += 0.12 * lerpf(3.4, 1.1, clampf(far() / squad.eyes, 0.0, 1.0))
	else:
		_notices = maxf(0.0, _notices - 0.05)
	if _notices >= 1.0:
		squad.wake(self)


## On its way, and in no hurry.
func _on_beat(dt: float) -> void:
	var to: Vector2 = beat[_leg]
	var d := to - Vector2(pos.x, pos.z)
	if d.length() < 0.35:
		_leg += 1
		if _leg >= beat.size():
			beat = []
			_leg = 0
			vel = Vector3.ZERO
			rig.drive("idle", 1.0, 0.3)
			return
	vel = vel.move_toward(Vector3(d.x, 0, d.y).normalized() * pace, 4.0 * dt)
	_moves(dt)
	_swing(atan2(vel.x, vel.z), 5.0, 2.4, dt)
	var clip := rig.strolls("march", "across") if kind != "b2" else "stalk"
	if pace > 2.4:
		rig.drive("run_forward", pace / float(how.clip), 0.25)
	else:
		rig.drive(clip, pace / 1.46, 0.25)
	var h := int(t * pace * 1.35)
	if h != _foot:
		_foot = h
		Sfx.play_from("step_b1", land, pos, -9.0, 0.1)


## Has it a chance to: near enough, in front of it, nothing between; or he is loud.
func notices(who: Object) -> bool:
	var d := Vector2(who.pos.x - pos.x, who.pos.z - pos.z)
	if d.length() < float(who.noise):
		_notices = 1.0
		return true
	if d.length() > squad.eyes * (0.6 if bool(who.get("low")) else 1.0):
		return false
	if d.length() > 1.6 and absf(angle_difference(yaw, atan2(d.x, d.y))) > 1.25:
		return false
	return land.sees(pos + Vector3.UP * 1.65, who.head())


func _startled(dt: float) -> void:
	_eyes_on(foe.head() if _wait < 0.15 else _look)
	if _wait > 0.0:
		return
	_swing(_to_foe(), 9.0, 6.5, dt)
	rig.drive("idle_aiming", 1.0, 0.22)
	if t > 0.5 and _wait < -0.45:
		_chooses()


# ================================================================ where to

func _chooses() -> void:
	stand = squad.stand_for(self)
	if stand.is_empty():
		_go(OPEN)
		_rest()
		return
	_to = stand.hide
	_stuck = 0.0
	_go(GO)


## The squares it gets about on.
func ways() -> RunWays:
	return squad.ways()


## Along the squares of RunWays. True once it's there.
func _heads(to: Vector3, top: float, dt: float) -> bool:
	var here := Vector2(pos.x, pos.z)
	var end := Vector2(to.x, to.z)
	if _way_to.distance_to(end) > 0.5 or _way_t <= 0.0:
		_way = ways().path(here, end)
		_way_to = end
		_way_t = 1.2
		_at = 0
	var next := end
	# (as far along it as there's a straight way to)
	while _at < _way.size() - 1 and _way[_at].distance_to(here) < 0.45:
		_at += 1
	if _at < _way.size() - 1:
		next = _way[_at]
		if _at + 1 < _way.size() and _free(here, _way[_at + 1]):
			next = _way[_at + 1]
	var d := next - here
	var left := here.distance_to(end)
	var w := d.normalized() if d.length() > 0.01 else Vector2.ZERO
	for o: RunDroid in up.droids:
		if o != self and o.alive():
			var off := here - Vector2(o.pos.x, o.pos.z)
			if off.length() < 0.8 and off.length() > 0.01:
				w += off.normalized() * (0.8 - off.length()) * 1.4
	vel = vel.move_toward(Vector3(w.x, 0, w.y).limit_length(1.0) * minf(top * land.slow(pos), 1.0 + left * 3.6), 17.0 * dt)
	_moves(dt)
	return left < 0.16


func _free(a: Vector2, b: Vector2) -> bool:
	var x := (b - a).normalized().orthogonal() * 0.22
	var y := pos.y + 0.7
	for s: float in [-1.0, 1.0]:
		var p := a + x * s
		var q := b + x * s
		if not land.sees(Vector3(p.x, y, p.y), Vector3(q.x, y, q.y)):
			return false
	return true


## As `vel` has it, and out of the walls. How fast that was in the end.
func _moves(dt: float) -> float:
	var was := Vector2(pos.x, pos.z)
	var now := land.keep_out(was + Vector2(vel.x, vel.z) * dt, WIDE, pos.y)
	pos.x = now.x
	pos.z = now.y
	var real := was.distance_to(now) / maxf(dt, 0.001)
	_stuck = _stuck + dt if real < vel.length() * 0.35 else maxf(0.0, _stuck - dt)
	return real


func _runs(dt: float) -> void:
	_low = false
	_eyes_on(null)
	var top: float = how.run
	var there := _heads(_to, top, dt)
	var real := vel.length()
	if real > 0.3:
		_swing(atan2(vel.x, vel.z), 12.0, 9.0, dt)
	rig.drive("run_forward" if kind != "b2" else "stalk", clampf(real / float(how.clip), 0.5, 1.3), 0.18)
	if there or _stuck > 1.2 or t > 9.0:
		_go(HIDE)
		_wait = _rng.randf_range(how.hides[0], how.hides[1])
	elif orders == "press" and far() < 9.0 and _looked <= 0.0:
		# (it was coming for you, and there you are)
		_looked = 0.2
		if sees_from(pos):
			_go(OPEN)
			_rest()


# ================================================================ round its corner, and out

func _rest() -> void:
	foe = up.whom(self)
	_wait = _rng.randf_range(how.aim[0], how.aim[1])
	_burst = _rng.randi_range(how.burst[0], how.burst[1])
	_gap = 0.0


func _hides(dt: float) -> void:
	vel = Vector3.ZERO
	_low = bool(stand.get("low", false))
	var face: Vector3 = stand.get("out", foe.pos)
	_swing(_to_foe() if _low else atan2(face.x - pos.x, face.z - pos.z) if Vector2(face.x - pos.x, face.z - pos.z).length() > 0.2 else _to_foe(), 9.0, 7.0, dt)
	_eyes_on(foe.head())
	rig.drive("idle_crouching" if _low else "idle_aiming", 1.0, 0.24)
	pos = pos.lerp(Vector3(_to.x, pos.y, _to.z), 1.0 - exp(-7.0 * dt))
	if _looked <= 0.0:
		_looked = 0.22
		if _seen_here():
			# (you have come round to where it can't stay)
			_go(OPEN)
			_rest()
			return
		if squad.moves_on(self):
			_chooses()
			return
	if _wait < 0.0 and squad.may_fire(self):
		_go(OUT)
		_rest()


func _seen_here() -> bool:
	return land.sees(foe.head(), pos + Vector3.UP * (1.35 if not _low else 0.8))


func _out(dt: float) -> void:
	var to: Vector3 = stand.out
	_low = false
	var d := Vector2(to.x - pos.x, to.z - pos.z)
	_swing(_to_foe(), 10.0, 8.0, dt)
	_eyes_on(foe.chest(), true)
	if d.length() > 0.05:
		_sidles(d, dt)
	else:
		vel = Vector3.ZERO
		rig.drive("idle_aiming", 1.0, 0.18)
	_shoots(dt)


## Sideways, its front to you.
func _sidles(d: Vector2, dt: float) -> void:
	var w := d.normalized() * minf(float(how.step), d.length() / maxf(dt, 0.001))
	vel = Vector3(w.x, 0, w.y)
	_moves(dt)
	var left := Vector2(cos(yaw), -sin(yaw)).dot(d.normalized())
	rig.drive("walk_left" if left > 0.0 else "walk_right", 1.0, 0.16)


## Aim, let go its two or three, and down again.
func _shoots(dt: float) -> void:
	if _wait > 0.0:
		return
	_gap -= dt
	if _burst > 0:
		if _gap <= 0.0:
			if not firing:
				blind = Vector3.INF
				if sees_from(pos):
					squad.saw(foe.head())
				elif squad.knows() and _rng.randf() < 0.75 and land.sees(pos + Vector3.UP * 1.42, squad.last_seen):
					blind = squad.last_seen
				else:
					_burst = 0
					_gap = -0.5
					return
			firing = true
			_burst -= 1
			_gap = _rng.randf_range(how.gap[0], how.gap[1])
			_shoot()
		return
	if _gap > -0.28:
		return
	firing = false
	if mode == OUT:
		_go(BACK)
	else:
		_wait = 0.0


## A bolt has gone past it: back behind its corner, and it stays there a while.
func whistled() -> void:
	if kind == "b2" or _rng.randf() > 0.6:
		return
	if mode == OUT:
		_go(BACK)
		_shy = _rng.randf_range(0.5, 1.4)
	elif mode == HIDE:
		_wait = maxf(_wait, _rng.randf_range(0.3, 0.9))


func _steps_back(dt: float) -> void:
	var to: Vector3 = stand.hide
	var d := Vector2(to.x - pos.x, to.z - pos.z)
	_swing(_to_foe(), 10.0, 8.0, dt)
	_eyes_on(foe.chest(), true)
	if d.length() < 0.08 or t > 1.4:
		_go(HIDE)
		_wait = _rng.randf_range(how.hides[0], how.hides[1]) + _shy
		_shy = 0.0
		# (not always the same corner: he has his sights on that one)
		if _rng.randf() < 0.4:
			var s := squad.stand_for(self)
			if not s.is_empty() and s.tile != stand.tile:
				stand = s
				_to = s.hide
				_go(GO)
		return
	_sidles(d, dt)


## Nothing to stand behind: it fires where it is, goes a step aside, looks for
## something better.
func _open(dt: float) -> void:
	_low = false
	_swing(_to_foe(), 9.0, 7.0, dt)
	_eyes_on(foe.chest(), true)
	if _burst <= 0 and _wait <= 0.0 and not firing:
		if t > 1.0:
			var s := squad.stand_for(self)
			if not s.is_empty():
				stand = s
				_to = s.hide
				_go(GO)
				return
		var x := Vector2(cos(yaw), -sin(yaw)) * _side
		_sidles(x, dt)
		if _stuck > 0.2:
			_side = -_side
			_stuck = 0.0
		if _wait < -_rng.randf_range(0.5, 1.0):
			_rest()
		return
	vel = Vector3.ZERO
	rig.drive("idle_aiming", 1.0, 0.2)
	_shoots(dt)


func _shoot() -> void:
	shots += 1
	var from := rig.muzzle()
	rig.recoil()
	_glow(Color(RidgeTrenchDroid.FIRES, 0.30))
	fired.emit(self, from)


# ================================================================ hit

## A bolt has it. True if that was the last it took.
func hit(at: Vector3, way: Vector3, much := 1.0) -> bool:
	if mode == OFF:
		return false
	var behind := Vector2(sin(yaw), cos(yaw)).dot(Vector2(way.x, way.z).normalized()) > 0.35
	lives -= ceili(much * (float(how.lives) / BACKS if kind == "b2" and behind else 1.0))
	if kind != "b2" and at.y > pos.y + tall() * HEAD:
		lives = 0
	if mode == POST:
		squad.wake(self)
	if lives > 0:
		_glow(Color(RidgeTrenchDroid.STRUCK, 0.8 if kind != "b2" else 0.35))
		if rig.body != null:
			rig.body.rock(Vector3(way.x, 0, way.z), 2.0 if kind != "b2" else 0.8)
		if kind != "b2":
			_push = Vector3(way.x, 0, way.z).normalized() * 2.2
			_ducks = mode in [OUT, BACK] and _rng.randf() < 0.5
			_go(REELS)
			_wait = 0.26
		return false
	_falls_apart(at, way)
	return true


## A detonator has done for it.
func blown(way: Vector3) -> void:
	if mode == OFF:
		return
	if mode == POST:
		squad.wake(self)
	lives = 0
	_falls_apart(middle(), way, true)


## Something has gone off beside it: it's on its feet, whatever is flying about.
func jumps_up() -> void:
	if mode == OFF or not _over.is_empty():
		return
	if mode == POST:
		squad.wake(self)
	_low = false
	vel = Vector3.ZERO
	_look = pos + Vector3(sin(yaw), 1.6, cos(yaw))
	_go(STARTLED)
	_wait = _rng.randf_range(1.0, 1.7)
	rig.drive("idle_aiming", 1.0, 0.14)


func _reels(dt: float) -> void:
	vel = _push
	_moves(dt)
	_push *= exp(-6.0 * dt)
	rig.drive("idle_aiming", 1.0, 0.12)
	if _wait > 0.0:
		return
	if _ducks:
		_go(BACK)
		return
	_go(OPEN)
	_rest()


func _falls_apart(at: Vector3, way: Vector3, blown := false) -> void:
	_go(OFF)
	if rig.body != null:
		rig.body.aim_at = null
		rig.body.look_at = null
	var fx: BattleFx = up.fx
	var n := fx.get_child_count()
	fx.sparks(at, -way, 20, Color(1.0, 0.75, 0.35), 1.2)
	fx.puff(at, 3, Color(0.12, 0.12, 0.12, 0.6), 0.5, 1.0, 1.0)
	up.through_fog(n)
	fx.crackle(at, 3, 0.5)
	Sfx.play_from("droid_break", land, at, 1.0, 0.07)
	# (no harder than there's room for, or its pieces would go into the wall)
	var flat := Vector3(way.x, 0, way.z).normalized()
	var push := flat * minf(_rng.randf_range(1.7, 2.6), 0.6 + 1.6 * land.earth(pos + Vector3.UP * 0.8, flat, 2.0))
	push.y = 0.5 if not blown else 2.4
	var y := land.down_in(pos)
	var high := pos.y
	wrecked = DroidWreck.from_rig(rig, land, push, blown, func(x: float, z: float) -> float: return land.deck(x, z) if y else land.stands(x, z, high))
	if wrecked != null:
		_drops(push)
		for m: MeshInstance3D in wrecked.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = null
		rig.visible = false
		rig.process_mode = Node.PROCESS_MODE_DISABLED
		if wrecked.body() != null:
			fx.smoulder(wrecked.body(), _rng.randf_range(4.0, 7.0))
	else:
		rig.play_death()
	fell.emit(self)


## Its blaster goes its own way.
func _drops(push: Vector3) -> void:
	if rig._gun == null:
		return
	var g := rig._gun
	_dropped = g
	var at := g.global_transform
	g.reparent(land, true)
	g.global_transform = at
	g.visible = true
	var there := at.origin + push * 0.3 + Vector3(_rng.randf_range(-0.25, 0.25), 0, _rng.randf_range(-0.25, 0.25))
	var p := land.keep_out(Vector2(there.x, there.z), 0.2, pos.y)
	there = Vector3(p.x, land.stands(p.x, p.y, pos.y) + 0.045, p.y)
	var lies := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.BACK, PI / 2.0 * _side)
	var size := at.basis.get_scale()
	var secs := sqrt(maxf(at.origin.y - there.y, 0.1) * 2.0 / 9.8)
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "global_position:x", there.x, secs)
	tw.tween_property(g, "global_position:z", there.z, secs)
	tw.tween_property(g, "global_position:y", there.y, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var from := at.basis.orthonormalized().get_rotation_quaternion()
	var to := lies.get_rotation_quaternion()
	tw.tween_method(func(k: float) -> void: g.global_basis = Basis(from.slerp(to, k)).scaled_local(size), 0.0, 1.0, secs)
	tw.chain().tween_callback(func() -> void: Sfx.play_from("hit_ground", land, there, -12.0, 0.1, 1.5))


## Gone, without a sound.
func away() -> void:
	mode = OFF
	for n: Variant in [wrecked, _dropped, rig]:
		if is_instance_valid(n):
			(n as Node).queue_free()


func _feet() -> void:
	if mode != GO or vel.length() < 1.0:
		return
	var h := int(t * 4.2)
	if h != _foot:
		_foot = h
		Sfx.play_from("step_b1", land, pos, -7.0, 0.1)


func _glow(col: Color) -> void:
	if _shape != null:
		_shape.set_shader_parameter("glow", col)
		_glow_t = 0.0


func _dims(dt: float) -> void:
	if _shape == null:
		return
	_shape.set_shader_parameter("ground_y", pos.y)
	if _glow_t >= 0.0:
		_glow_t += dt
		if _glow_t > 0.12:
			_glow_t = -1.0
			_shape.set_shader_parameter("glow", Color(1, 1, 1, 0))
