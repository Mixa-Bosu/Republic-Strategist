class_name VetMainDroid
extends RefCounted
## One of the droids in the main street (VetMain). He stands about until
## somebody tells him, is startled, runs for something to get behind, comes up,
## aims, lets go two or three, and goes down again. He comes nearer when he has
## nothing to shoot at. One bolt and he is in pieces.
##
##   var d := VetMainDroid.new().setup(place, fx, post, yaw, {"paint": "", "boss": false})
##   d.foe = man; d.wake(0.4); d.tick(dt)
##
## fired(droid, from): a bolt leaves him; who has the fight says where it goes.

signal fired(d: VetMainDroid, from: Vector3)
signal fell(d: VetMainDroid)

enum {POST, STARTLED, GO, HIDE, UP, OPEN, OFF}

const RUN := 4.3
const RUN_CLIP := 4.0
const WALK := 1.5
const GAP := 0.9                 # his middle from what he kneels behind, the leg he has before him in between
const TALL := 1.86
const LOW := 1.28

var place: LivePlace
var fx: BattleFx
var rig: DroidRig
var foe: VetGunMan
var solids: VetDashSolids
var walk := HubWalk.new()
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var mode := POST
var t := 0.0
var group := 0
var which := 0                   # ... and which of them
var boss := false                ## the yellow one: he waves the others on
var post := Vector3.ZERO
var may := Callable()            ## (this one) -> may he open fire now?
var taken := Callable()          ## (cover) -> somebody else is at it
var cover: VetDashCover
var slot := {}
var shots := 0
var wrecked: DroidWreck
var dropped: Node3D              # his blaster, once it lies there
var _to := Vector3.ZERO          # where he runs
var _wait := 0.0
var _burst := 0
var _gap := 0.0
var _yaw_v := 0.0
var _idle := 0.0                 # how long he has had nothing to shoot at
var _stuck := 0.0
var _round := 1.0                # which way round a thing he goes
var _blocked := false
var _look := Vector3.ZERO
var _foot := 0
var _side := 1.0
var _rng := RandomNumberGenerator.new()


func setup(p: LivePlace, f: BattleFx, at: Vector3, deg: float, more := {}) -> VetMainDroid:
	place = p
	fx = f
	solids = p.solids
	boss = more.get("boss", false)
	_rng.seed = hash(at)
	rig = DroidRig.create(boss, false, false, "b1", String(more.get("paint", "")))
	p.add_child(rig)
	if rig.body != null:
		rig.body.keep_pose = true
		rig.body.battles = true      # (his feet stay where he puts them: Boots)
		rig.body.under = func(x: float, z: float, _y: float) -> float: return _ground(x, z)
	_seen_at_night()
	walk.walls = p.walls
	walk.boxes = p.boxes
	walk.circles = p.circles
	pos = at
	post = at
	yaw = deg_to_rad(deg)
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_place()
	rig.drive("idle", _rng.randf_range(0.9, 1.1), 0.0)
	return self


## How high it is there: a kerb is a kerb, not the slope he walks up it by.
func _ground(x: float, z: float) -> float:
	return float((place.tread_at if place.tread_at.is_valid() else place.floor_at).call(Vector2(x, z)))


## He would be a dark thing in a dark street: some of the town's light stays on
## him. (Once for each of his paints; the droids of other places keep theirs.)
static var _lit := {}

func _seen_at_night() -> void:
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as BaseMaterial3D
			if was == null or was.albedo_texture == null or was.emission_enabled:
				continue
			if not _lit.has(was):
				var n := was.duplicate() as BaseMaterial3D
				n.emission_enabled = true
				n.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				n.emission_texture = was.albedo_texture
				n.emission = Color(0.62, 0.74, 1.0)
				n.emission_energy_multiplier = 0.42
				n.rim_enabled = true
				n.rim = 0.8
				n.rim_tint = 0.3
				_lit[was] = n
			m.set_surface_override_material(i, _lit[was])


## Somebody has seen him. after: how long it takes to get through to this one.
func wake(after := 0.0) -> void:
	if mode == POST:
		_go(STARTLED)
		_wait = after


func alive() -> bool:
	return mode != OFF


func awake() -> bool:
	return mode != OFF and mode != POST


func tall() -> float:
	return LOW if mode == HIDE else TALL


## How far along a shot it meets him, or -1.
func struck(from: Vector3, way: Vector3, kindly := 0.0) -> float:
	if not alive():
		return -1.0
	return HubWalk.ray_cylinder(from, way, pos, 0.25 + kindly, tall())


func middle() -> Vector3:
	return pos + Vector3.UP * (tall() * 0.72)


# ================================================================ a frame

func tick(dt: float) -> void:
	if mode == OFF:
		return
	t += dt
	_wait -= dt
	if rig.body != null:
		rig.body.stand_at = null
	match mode:
		POST:
			_post(dt)
		STARTLED:
			_startled(dt)
		GO:
			_run(dt)
		HIDE:
			_hide(dt)
		UP, OPEN:
			_fight(dt)
	_place()
	_feet()


func _go(m: int) -> void:
	mode = m
	t = 0.0


func _place() -> void:
	pos.y = float(place.floor_at.call(Vector2(pos.x, pos.z)))
	if rig.body != null and rig.body.boots != null and not rig.body.boots is Claws:
		rig.body.boots = Claws.new(rig)
		rig.body.boots.clears = 0.07
	rig.position = pos
	rig.rotation.y = yaw


func _swing(to: float, w: float, most: float, dt: float) -> void:
	var off := angle_difference(yaw, to)
	_yaw_v += (off * w * w - 2.0 * w * _yaw_v) * dt
	_yaw_v = clampf(_yaw_v, -most, most)
	yaw += _yaw_v * dt


func _to_foe() -> float:
	var d := foe.pos - pos
	return atan2(d.x, d.z)


func _far() -> float:
	return Vector2(foe.pos.x - pos.x, foe.pos.z - pos.z).length()


func _eyes_on(at) -> void:
	if rig.body != null:
		rig.body.look_at = at
		rig.body.aim_at = null


# ---------------------------------------------------------------- at his post

func _post(_dt: float) -> void:
	if _wait <= 0.0:
		_wait = _rng.randf_range(1.6, 4.0)
		var a := yaw + _rng.randf_range(-0.9, 0.9)
		_look = pos + Vector3(sin(a) * 6.0, _rng.randf_range(1.2, 1.9), cos(a) * 6.0)
	_eyes_on(_look)


func _startled(dt: float) -> void:
	_eyes_on(foe.chest() if _wait < 0.15 else _look)
	if _wait > 0.0:
		return
	_swing(_to_foe(), 9.0, 6.5, dt)
	rig.drive("idle_aiming", 1.0, 0.22)
	if t > 0.75 + (0.35 if boss else 0.0) and _wait < -0.6:
		_choose()


# ---------------------------------------------------------------- where to

## Something to get behind, not too far, not at the foe's elbow, and nobody at
## it yet; else he fights where he stands.
func _choose(nearer := false) -> void:
	var eye := foe.pos + Vector3.UP * 1.5
	var best := {}
	var least := INF
	for c: VetDashCover in place.covers:
		if not c.low or c == foe.cover or taken.is_valid() and taken.call(c, self):
			continue
		var s := c.slot(pos, eye, GAP, true, solids, walk)
		if s.is_empty():
			continue
		var p: Vector3 = s.pos
		var to_foe := Vector2(p.x - foe.pos.x, p.z - foe.pos.z).length()
		var far := float(s.far)
		if to_foe < 6.5 or far > (15.0 if nearer else 10.0) or nearer and (to_foe > _far() - 3.0 or c == cover):
			continue
		var cost := far + absf(to_foe - (10.0 if nearer else 15.0)) * 0.7 + _rng.randf() * 3.0
		if cost < least:
			least = cost
			best = s
	if best.is_empty():
		if nearer:
			return
		cover = null
		slot = {}
		_go(OPEN)
		_rest()
		return
	cover = best.cover
	slot = best
	_to = best.pos
	_stuck = 0.0
	_go(GO)


func _run(dt: float) -> void:
	_eyes_on(null)
	var d := _to - pos
	d.y = 0.0
	var far := d.length()
	if far < 0.12 or far < 0.5 and t > 5.0:
		_go(HIDE)
		_wait = _rng.randf_range(0.5, 1.3)
		return
	if t > 9.0:
		# (he can't get there: he fights where he is)
		cover = null
		slot = {}
		_go(OPEN)
		_rest()
		return
	var w := d / maxf(far, 0.01)
	# Round what is in his way, by the end of it that is nearer.
	var shut := _shut(pos, w, far)
	if shut and not _blocked:
		_round = _shorter(w, far)
	_blocked = shut
	if shut or _stuck > 0.25:
		var side := Vector3(w.z, 0, -w.x) * _round
		w = (w * 0.25 + side).normalized()
		if _stuck > 0.9:
			_round = -_round
			_stuck = 0.3
	vel = vel.move_toward(w * minf(RUN, 1.2 + far * 4.0), 16.0 * dt)
	var was := Vector2(pos.x, pos.z)
	var now := walk.resolve(was + Vector2(vel.x, vel.z) * dt)
	if far > 1.2:
		# (along something he keeps his arms and his blaster clear of it)
		var flank := Vector2(cos(yaw), -sin(yaw))
		var off := 0.0
		for s: float in [-1.0, 1.0]:
			var q := now + flank * s * 0.22
			off += (walk.resolve(q) - q).dot(flank)
		if absf(off) > 0.005:
			now = walk.resolve(now + flank * clampf(off, -1.4 * dt, 1.4 * dt))
	pos.x = now.x
	pos.z = now.y
	var real := was.distance_to(now) / maxf(dt, 0.001)
	_stuck = _stuck + dt if real < 1.0 else maxf(0.0, _stuck - dt * 0.5)
	_swing(atan2(vel.x, vel.z), 12.0, 9.0, dt)
	_walks("run_forward", clampf(real / RUN_CLIP, 0.6, 1.3), 0.18)


## Does something stand in the way that he goes from there?
func _shut(from: Vector3, w: Vector3, far: float) -> bool:
	var at := from + Vector3.UP * 0.5
	return not solids.ray(at, at + w * minf(1.6, far), 0.16, cover.id if cover != null and far < 1.2 else "").is_empty()


## Which way round it is the shorter one (as _round).
func _shorter(w: Vector3, far: float) -> float:
	var side := Vector3(w.z, 0, -w.x)
	var open := {1.0: true, -1.0: true}
	for k in range(1, 16):
		for s: float in [_round, -_round]:
			var p := pos + side * s * k * 0.4
			var q := Vector2(p.x, p.z)
			if not open[s]:
				continue
			if walk.resolve(q).distance_to(q) > 0.05:
				open[s] = false
			elif not _shut(p, w, far):
				return s
	return _round


## Into a clip that walks: on the foot he is on.
func _walks(clip: String, pace: float, blend: float) -> void:
	var was := String(rig._player.current_animation) if rig._player != null else ""
	if was == clip or rig.body == null or rig.body.boots == null:
		rig.drive(clip, pace, blend)
		return
	var stood := not ("walk" in was or "run" in was)
	var u: float = rig._player.current_animation_position / maxf(rig._player.current_animation_length, 0.01) if was != "" else 0.0
	rig.drive_from(clip, rig.body.boots.goes_on(was, u, clip, vel, stood), pace, blend)


# ---------------------------------------------------------------- behind it, and up

func _rest() -> void:
	_wait = _rng.randf_range(0.45, 0.8)
	_burst = _rng.randi_range(2, 3)
	_gap = 0.0


func _hide(dt: float) -> void:
	vel = Vector3.ZERO
	_swing(_to_foe(), 9.0, 7.0, dt)
	_eyes_on(foe.chest())
	rig.drive("idle_crouching", 1.0, 0.24)
	pos = pos.lerp(Vector3(_to.x, pos.y, _to.z), 1.0 - exp(-6.0 * dt))
	if rig.body != null and Vector2(_to.x - pos.x, _to.z - pos.z).length() > 0.03:
		rig.body.stand_at = Transform3D(Basis(Vector3.UP, _to_foe()), Vector3(_to.x, pos.y, _to.z))
	# (what he is behind is no use from here any more)
	if cover != null and not _covers_me():
		_choose()
		return
	if _wait < 0.0 and (not may.is_valid() or may.call(self)):
		_go(UP)
		_rest()
		return
	_idle += dt
	if _idle > (4.5 if not boss else 7.0) and foe.hidden():
		_idle = 0.0
		_choose(true)


func _covers_me() -> bool:
	return not solids.ray(foe.pos + Vector3.UP * 1.45, pos + Vector3.UP * 0.55).is_empty()


## Up, on him, and fire.
func _fight(dt: float) -> void:
	_swing(_to_foe(), 9.0, 7.0, dt)
	if rig.body != null:
		rig.body.look_at = null
		rig.body.aim_at = foe.chest()
	var goes := mode == OPEN and _wait < 0.0 and _burst <= 0
	var s := Vector3(cos(yaw), 0, -sin(yaw)) * _side
	vel = vel.move_toward(s * WALK if goes else Vector3.ZERO, (4.5 if goes else 7.0) * dt)
	if mode == OPEN and vel.length() > 0.05:
		var was := Vector2(pos.x, pos.z)
		var now := walk.resolve(was + Vector2(vel.x, vel.z) * dt)
		pos.x = now.x
		pos.z = now.y
		if goes and vel.dot(s) > WALK * 0.8 and now.distance_to(was) < WALK * dt * 0.4:
			_side = -_side
			vel = Vector3.ZERO
	if goes:
		# Out in the street with nothing to get behind: he goes sideways.
		_walks("walk_left" if _side > 0.0 else "walk_right", clampf(vel.length() / WALK, 0.5, 1.0), 0.25)
		if _wait < -1.4:
			if _rng.randf() < 0.5:
				_side = -_side
			_rest()
			if _rng.randf() < 0.6:
				_choose()
		return
	rig.drive("idle_aiming", 1.0, 0.2)
	if _wait > 0.0:
		return
	_gap -= dt
	if _gap <= 0.0 and _burst > 0:
		if not _sees():
			_burst = 0
			_idle += 1.2
			return
		_idle = 0.0
		_burst -= 1
		_gap = _rng.randf_range(0.26, 0.4)
		_shoot()
	elif _burst <= 0 and _gap <= -0.25:
		if mode == UP:
			_go(HIDE)
			_wait = _rng.randf_range(0.9, 2.1)
		else:
			_wait = 0.0


func _sees() -> bool:
	return solids.ray(pos + Vector3.UP * 1.5, foe.chest() + Vector3.UP * 0.25, 0.0, cover.id if cover != null else "").is_empty()


func _shoot() -> void:
	shots += 1
	var from := rig.muzzle()
	rig.recoil()
	var way := (foe.chest() - from).normalized()
	fx.muzzle(from, way, Color("ff4a2a"), 0.9)
	Sfx.play_from("blaster_light", place, from, 0.0, 0.05)
	fired.emit(self, from)


# ---------------------------------------------------------------- the end of him

## A bolt has him. way: the way it was going.
func hit(at: Vector3, way: Vector3) -> void:
	if mode == OFF:
		return
	_go(OFF)
	if rig.body != null:
		rig.body.aim_at = null
		rig.body.look_at = null
	fx.sparks(at, -way, 20, Color(1.0, 0.75, 0.35), 1.2)
	fx.puff(at, 3, Color(0.12, 0.12, 0.12, 0.6), 0.55, 1.0, 1.0)
	fx.crackle(at, 3, 0.55)
	Sfx.play_from("droid_break", place, at, 1.0, 0.07)
	var push := way * _rng.randf_range(1.7, 2.6)
	push.y = 0.5
	wrecked = DroidWreck.from_rig(rig, place, push, false, func(x: float, z: float) -> float: return _ground(x, z))
	if wrecked != null:
		_drops_gun(push)
		rig.visible = false
		rig.process_mode = Node.PROCESS_MODE_DISABLED
		if wrecked.body() != null:
			fx.smoulder(wrecked.body(), _rng.randf_range(4.0, 7.0))
	else:
		rig.play_death()
	fell.emit(self)


## His blaster goes its own way.
func _drops_gun(push: Vector3) -> void:
	if rig._gun == null:
		return
	var g := rig._gun
	var at := g.global_transform
	g.reparent(place, true)
	g.global_transform = at
	g.visible = true
	var land := at.origin + push * 0.35 + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
	var free := walk.resolve(Vector2(land.x, land.z))        # (beside what stands there, not in it)
	land.x = free.x
	land.z = free.y
	land.y = _ground(land.x, land.z) + 0.045
	var lies := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.BACK, PI / 2.0 * _side)
	var size := at.basis.get_scale()
	var tw := g.create_tween().set_parallel()
	var secs := sqrt(maxf(at.origin.y - land.y, 0.1) * 2.0 / 9.8)
	tw.tween_property(g, "global_position:x", land.x, secs)
	tw.tween_property(g, "global_position:z", land.z, secs)
	tw.tween_property(g, "global_position:y", land.y, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var from := at.basis.orthonormalized().get_rotation_quaternion()
	var to := lies.get_rotation_quaternion()
	tw.tween_method(func(k: float) -> void: g.global_basis = Basis(from.slerp(to, k)).scaled_local(size), 0.0, 1.0, secs)
	tw.chain().tween_callback(func() -> void:
		dropped = g
		Sfx.play_from("hit_metal", place, land, -12.0, 0.1, 1.5))


## Somebody comes by what is left of him, his feet at `at`: it goes out of his way.
func aside(at: Vector3, v: Vector3) -> void:
	if not is_instance_valid(wrecked) or wrecked.body() == null or at.distance_to(wrecked.body().global_position) > 2.6:
		return
	wrecked.aside(at, v, 0.3, walk.resolve)
	if is_instance_valid(dropped):
		var off := Vector3(dropped.global_position.x - at.x, 0.0, dropped.global_position.z - at.z)
		if off.length() < 0.5 and off.length() > 0.01:
			var to := walk.resolve(Vector2(dropped.global_position.x, dropped.global_position.z) + Vector2(off.x, off.z).normalized() * minf(0.5 - off.length(), 0.12))
			dropped.global_position.x = to.x
			dropped.global_position.z = to.y


## Gone, without a sound (a new start).
func away() -> void:
	mode = OFF
	if is_instance_valid(wrecked):
		wrecked.queue_free()
	if is_instance_valid(rig):
		rig.queue_free()


func _feet() -> void:
	if mode != GO:
		return
	var h := int(t * 2.0 * 2.0)
	if h != _foot:
		_foot = h
		Sfx.play_from("step_b1", place, pos, -7.0, 0.1)


## His feet stay on top of the ground however they are tipped: down on one knee
## the tip of the back one would be in it.
class Claws extends Boots:
	const HEEL := -0.087             # how far his soles go back and ahead of his ankle's middle line (metres, standing)
	const TIP := 0.151
	var _sole := {}                  # foot -> its heel and tip on the ground, standing flat (the foot's space)

	func _put(sk: Skeleton3D, world: Transform3D, dt: float, goes: bool) -> void:
		super(sk, world, dt, goes)
		if _sole.is_empty():
			for s in _leg:
				var it: One = _leg[s]
				var flat := sk.get_bone_global_rest(it.foot)
				var out := []
				for z: float in [HEEL, TIP]:
					out.append(flat.affine_inverse() * (rig._to_model.affine_inverse() * Vector3((rig._to_model * flat.origin).x, 0.0, z)))
				_sole[it.foot] = out
		for s in _leg:
			var it: One = _leg[s]
			var fx := sk.get_bone_global_pose(it.foot)
			var under := 0.0
			for p: Vector3 in _sole[it.foot]:
				under = maxf(under, rig.global_position.y - (world * (fx * p)).y)
			if under > 0.001:
				set_foot(sk, it, world.affine_inverse() * (world * fx.origin + Vector3.UP * under * on), fx.basis.get_rotation_quaternion(), world, rig.global_transform)
