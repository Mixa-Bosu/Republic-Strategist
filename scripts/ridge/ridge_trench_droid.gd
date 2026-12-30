class_name RidgeTrenchDroid
extends RefCounted
## A commando droid that comes at our trench from behind (RidgeTrench), out of
## the fog: first its eyes, then a shape that runs. One with an E-5 stops, lets
## go two or three, comes nearer and in the end stands over you at the lip. One
## with a blade doesn't stop: it leaps the lip, lands on the boards and comes
## along the trench. The first bolt throws it, the second takes it apart.
##
##   var d := RidgeTrenchDroid.new().setup(part, "gun", Vector2(-47, 3), {"late": 2.0, "stands": [Vector2(-40, 2), ..]})
##   var d := RidgeTrenchDroid.new().setup(part, "blade", Vector2(-46, 0), {"over": 1.4})
##   d.tick(dt)
##
## fired(droid, from): a bolt leaves it, whoever has the fight says where it
## goes. cuts(droid): its edge is there. fell(droid).

signal fired(d: RidgeTrenchDroid, from: Vector3)
signal cuts(d: RidgeTrenchDroid)
signal lands(d: RidgeTrenchDroid)
signal fell(d: RidgeTrenchDroid)

enum {WAIT, RUNS, SHOOTS, LEAPS, HUNTS, CUTS, REELS, OFF}

const RUN := {"blade": 4.5, "gun": 3.7}
const RUN_CLIP := {"blade": 4.2, "gun": 4.0}
const SIDE := 1.45               ## a step to the side, with it up (metres a second)
const TALL := 1.86
const LIVES := 2
## The leap, by the seconds of its clip: from where, off the ground, down again,
## and up on its feet.
const LEAP := [0.42, 0.95, 1.60, 2.30]
const LEAP_PACE := 1.12
const REACH := 1.36              ## it cuts from here
const GAP := 0.98                ## and comes no nearer than this
const TOUCHES := 1.62            ## as far as its edge gets
const CUT_PACE := 1.12
const EYE := Vector3(0.067, -0.176, 0.0475)      ## its right eye, from its head bone (the left one: -z)

## The mist is laid over whatever is solid, by how far off it is, and at ten
## metres a droid has its colour. This is drawn after the mist: the dark shape
## of the droid, with what light there is on its edges. Near by one sees the
## droid itself, and far off nothing but its eyes.
##   glow: a light on all of it (a hit, its own shot); its alpha is how much.
const SHAPE := "shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 dark : source_color = vec3(0.075, 0.095, 0.125);
uniform vec3 pale : source_color = vec3(0.62, 0.76, 0.95);
uniform vec4 glow : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float most = 0.66;
uniform float ground_y = -100.0;
void fragment() {
	float far = length(VERTEX);
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float up = (INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).y;
	float edge = pow(1.0 - face, 2.6) * (0.55 + 0.45 * up);
	float high = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - ground_y;
	float there = smoothstep(3.0, 8.0, far) * (1.0 - smoothstep(14.5, 20.0, far));
	there *= most * mix(0.35, 1.0, smoothstep(0.0, 0.9, high));
	ALBEDO = mix(mix(dark, pale, edge), glow.rgb * (0.55 + 0.45 * face), glow.a);
	ALPHA = max(there, glow.a * 0.9);
}"
const MOST := 0.66
const STRUCK := Color(0.80, 0.92, 1.0)           ## a bolt has it: all of it goes white
const STRUCK_FOR := 0.16
const FIRES := Color(1.0, 0.36, 0.20)            ## its own shot, on itself

var up: Node3D                   ## the part: place, fx, lie(), trees, chain, clear(), mates
var kind := "gun"
var rig: DroidRig
var walk := HubWalk.new()
var foe: RidgeTrenchMan
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO
var mode := WAIT
var t := 0.0
var lives := LIVES
var inside := false              ## it is down in the trench
var stands: Array = []           ## where it stops to fire (Vector2), the last one at the lip
var over := 0.0                  ## a blade: where along the trench it comes in (z)
var may := Callable()            ## (this one) -> may it open fire now?
var wrecked: DroidWreck
var shots := 0
var cut_at := false              ## that cut has had its moment
var _wait := 0.0
var _burst := 0
var _bursts := 0
var _gap := 0.0
var _yaw_v := 0.0
var _side := 1.0
var _sidles := 0.0
var _low := false
var _firing := false
var _a := Vector3.ZERO           # the leap: from, to
var _b := Vector3.ZERO
var _clip := 0.0
var _hop := false
var _cut := []
var _foot := 0
var _push := Vector3.ZERO
var _stuck := 0.0
var _eyes: Array = []            # their materials
var _halo: StandardMaterial3D
var _look: BoneAttachment3D
var _shape: ShaderMaterial
var _lit_by := Color.TRANSPARENT
var _lit_for := 0.0
var _lit_t := -1.0
var _trail: MeshInstance3D
var _been := []
var _trail_t := -1.0
var _rng := RandomNumberGenerator.new()


func setup(part: Node3D, what: String, from: Vector2, more := {}) -> RidgeTrenchDroid:
	up = part
	kind = what
	_rng.seed = hash(from) + int(more.get("late", 0.0) * 100.0)
	rig = more.get("rig")
	if rig == null:
		rig = made(kind)
		up.place.add_child(rig)
	if rig.body != null:
		rig.body.keep_pose = true
	_shape = rig.get_meta("shape")
	_lights_up()
	stands = (more.get("stands", []) as Array).duplicate()
	over = float(more.get("over", 0.0))
	pos = Vector3(from.x, up.lie(from.x, from.y), from.y)
	yaw = PI * 0.5
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_wait = float(more.get("late", 0.0))
	walk.boxes = up.place.boxes
	walk.circles = up.mates
	_place()
	rig.visible = false
	rig.process_mode = Node.PROCESS_MODE_DISABLED
	return self


## Its body alone, for whoever keeps some ready (it takes a moment to make).
static func made(what: String) -> DroidRig:
	var r := DroidRig.create(false, false, false, "blade" if what == "blade" else "commando")
	_seen_at_night(r)
	var s := CineKit.shader_mat(SHAPE)
	s.render_priority = -10          # over the mist, under its eyes
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = s
	r.set_meta("shape", s)
	return r


## It would be a dark thing in the dark: a little light stays on its edges.
static var _lit := {}

static func _seen_at_night(r: DroidRig) -> void:
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null:
			continue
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
					n.emission = Color(0.62, 0.74, 1.0)
					n.emission_energy_multiplier = 0.10
				n.rim_enabled = true
				n.rim = 0.22
				n.rim_tint = 0.5
				_lit[was] = n
			m.set_surface_override_material(i, _lit[was])


## What one sees of it first: two eyes, and what the fog makes of them.
func _lights_up() -> void:
	_look = BoneAttachment3D.new()
	_look.bone_name = "ValveBiped.Bip01_Head1"
	rig._sk.add_child(_look)
	for s: float in [1.0, -1.0]:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.15
		m.mesh = q
		m.position = Vector3(EYE.x, EYE.y - 0.02, EYE.z * s)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := glare(Color(0.92, 0.96, 1.0))
		m.material_override = mat
		_eyes.append(mat)
		_look.add_child(m)
	var h := MeshInstance3D.new()
	var big := QuadMesh.new()
	big.size = Vector2.ONE * 0.55
	h.mesh = big
	h.position = Vector3(EYE.x, EYE.y - 0.03, 0.0)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo = glare(Color(0.55, 0.72, 1.0))
	h.material_override = _halo
	_look.add_child(h)


## A light that the fog doesn't swallow.
static func glare(col: Color) -> StandardMaterial3D:
	var m := BattleFx.paint("flare", Color(col, 0.0), true)
	m.disable_fog = true
	return m


func alive() -> bool:
	return mode != OFF


## It is out there, and one could hit it.
func about() -> bool:
	return mode != OFF and mode != WAIT


## How far along a shot it meets it, or -1.
func struck(from: Vector3, way: Vector3, kindly := 0.0) -> float:
	if not about():
		return -1.0
	return HubWalk.ray_cylinder(from, way, pos + Vector3.UP * (0.45 if mode == LEAPS else 0.0), 0.26 + kindly, 1.3 if mode == LEAPS or _low else TALL)


func middle() -> Vector3:
	return pos + Vector3.UP * (0.95 if _low else 1.3)


func far() -> float:
	return Vector2(foe.pos.x - pos.x, foe.pos.z - pos.z).length() if foe != null else 99.0


# ================================================================ a frame

func tick(dt: float) -> void:
	if mode == OFF:
		return
	t += dt
	_wait -= dt
	match mode:
		WAIT:
			if _wait <= 0.0:
				rig.visible = true
				rig.process_mode = Node.PROCESS_MODE_INHERIT
				_go(RUNS)
			return
		RUNS:
			_runs(dt)
		SHOOTS:
			_shoots(dt)
		LEAPS:
			_leaps(dt)
		HUNTS:
			_hunts(dt)
		CUTS:
			_cutting(dt)
		REELS:
			_reels(dt)
	_place()
	_feet()
	_shine()
	_glimmers(dt)
	_edge(dt)


func _go(m: int) -> void:
	mode = m
	t = 0.0


func _place() -> void:
	if mode != LEAPS:
		var g: float = up.lie(pos.x, pos.z)
		pos.y = g if absf(g - pos.y) > 0.5 else lerpf(pos.y, g, 0.35)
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


func _eyes_on(at: Variant, aims := false) -> void:
	if rig.body == null:
		return
	rig.body.look_at = null if aims else at
	rig.body.aim_at = at if aims else null


## Over the ground towards p, round the trees and the others.
func _walks(p: Vector2, top: float, dt: float) -> void:
	var here := Vector2(pos.x, pos.z)
	var w := (p - here).normalized()
	var x := Vector2(-w.y, w.x)
	var by := Vector2.ZERO
	for e: Array in up.trees:
		var d: Vector2 = e[0] - here
		var on := d.dot(w)
		if on < -0.3 or on > 2.6:
			continue
		var beside := d.dot(x)
		var need := float(e[1]) + 0.55
		if absf(beside) < need:
			by -= x * (signf(beside) if absf(beside) > 0.02 else _side) * (need - absf(beside)) * (1.0 - maxf(on, 0.0) / 2.6) * 3.0
	for o: RidgeTrenchDroid in up.droids:
		if o != self and o.about() and o.inside == inside:
			var d := Vector2(pos.x - o.pos.x, pos.z - o.pos.z)
			if d.length() < 1.0:
				by += (d.normalized() if d.length() > 0.01 else x) * (1.0 - d.length()) * 1.6
	w = (w + by).limit_length(1.0)
	var to := Vector3(w.x, 0, w.y) * top
	vel = vel.move_toward(to, 15.0 * dt)
	var was := here
	here += Vector2(vel.x, vel.z) * dt
	if inside:
		here = walk.resolve(here)
	else:
		for e: Array in up.trees:
			var d: Vector2 = here - e[0]
			var r := float(e[1]) + 0.3
			if d.length() < r and d.length() > 0.001:
				here = e[0] + d.normalized() * r
	pos.x = here.x
	pos.z = here.y
	var real := was.distance_to(here) / maxf(dt, 0.001)
	_stuck = _stuck + dt if real < top * 0.3 else 0.0
	if real > 0.4:
		_swing(atan2(vel.x, vel.z), 12.0, 9.0, dt)
	rig.drive("run_forward", clampf(real / float(RUN_CLIP[kind]), 0.5, 1.25), 0.18)


# ================================================================ out in the fog

func _runs(dt: float) -> void:
	_low = false
	if kind == "blade":
		_eyes_on(foe.chest() if foe != null and t > 0.6 else null)
		var off: float = up.lip_x(over) - 0.80
		var a := Vector2(off - 1.6, over)
		var here := Vector2(pos.x, pos.z)
		var to := a if here.x < a.x - 0.15 else Vector2(off, over)
		_walks(to, RUN.blade, dt)
		if pos.x > off - 0.35 and absf(pos.z - over) < 0.6:
			_takes_off()
		return
	_eyes_on(null)
	if stands.is_empty():
		_go(SHOOTS)
		return
	var p: Vector2 = stands[0]
	var d := p.distance_to(Vector2(pos.x, pos.z))
	_walks(p, minf(float(RUN.gun), 1.0 + d * 3.0), dt)
	if d < 0.3 or t > 9.0 or _stuck > 0.8 and d < 2.0:
		stands.pop_front()
		_go(SHOOTS)
		_low = _rng.randf() < 0.45 and not stands.is_empty()
		_bursts = _rng.randi_range(1, 2) if not stands.is_empty() else 999
		_rest(0.35)


func _rest(least := 0.5) -> void:
	_wait = _rng.randf_range(least, least + 0.5)
	_burst = _rng.randi_range(2, 3)
	_gap = 0.0
	_firing = false


## It stands and fires, takes a step to the side, fires again, and comes on.
func _shoots(dt: float) -> void:
	vel = Vector3.ZERO
	if foe == null:
		rig.drive("idle_aiming", 1.0, 0.2)
		return
	_swing(_to_foe(), 9.0, 7.0, dt)
	_eyes_on(foe.chest(), true)
	if _sidles > 0.0:
		_sidles -= dt
		var s := Vector2(cos(yaw), -sin(yaw)) * _side
		var p := Vector2(pos.x, pos.z) + s * SIDE * dt
		var free := true
		for e: Array in up.trees:
			free = free and p.distance_to(e[0]) > float(e[1]) + 0.3
		if up.lip_x(p.y) - p.x < 0.62 or not free:
			_side = -_side
		else:
			pos.x = p.x
			pos.z = p.y
		rig.drive("walk_left" if _side > 0.0 else "walk_right", 1.0, 0.25)
		if _sidles <= 0.0:
			_rest(0.25)
		return
	rig.drive("idle_crouching_aiming" if _low else "idle_aiming", 1.0, 0.22)
	if _wait > 0.0:
		return
	_gap -= dt
	if _burst > 0:
		if not _firing and may.is_valid() and not may.call(self):
			return
		_firing = true
		if _gap <= 0.0:
			_burst -= 1
			_gap = _rng.randf_range(0.2, 0.32)
			_shoot()
		return
	_firing = false
	if _gap > -0.3:
		return
	_bursts -= 1
	if _bursts <= 0 and not stands.is_empty():
		_go(RUNS)
	elif _rng.randf() < 0.6 and not _low:
		_sidles = _rng.randf_range(0.5, 1.0)
		_side = -_side if _rng.randf() < 0.7 else _side
	else:
		_rest(0.8)


## Has it just begun to let go some?
func firing() -> bool:
	return mode == SHOOTS and _firing


func _shoot() -> void:
	shots += 1
	var from := rig.muzzle()
	rig.recoil()
	_lights(Color(FIRES, 0.42), 0.12)
	fired.emit(self, from)


# ================================================================ over the lip

func _takes_off() -> void:
	_go(LEAPS)
	_a = pos
	var x: float = up.mid_x(over)
	_b = Vector3(x + _rng.randf_range(-0.05, 0.2), up.lie(x, over), over + _rng.randf_range(-0.3, 0.3))
	_clip = LEAP[0]
	_hop = false
	vel = Vector3.ZERO
	(rig as BladeRig).gesture("leap", 0.14, LEAP_PACE, LEAP[0], LEAP[3])


func _leaps(dt: float) -> void:
	_clip += dt * LEAP_PACE
	var k := smoothstep(float(LEAP[0]) + 0.1, LEAP[2], _clip)
	pos.x = lerpf(_a.x, _b.x, k)
	pos.z = lerpf(_a.z, _b.z, k)
	var d := clampf((_clip - float(LEAP[1])) / (float(LEAP[2]) - float(LEAP[1])), 0.0, 1.0)
	# (the clip goes higher than one needs to over a lip)
	pos.y = lerpf(_a.y, _b.y, d * d) - 0.32 * sin(PI * k)
	_swing(PI * 0.5 if foe == null else lerp_angle(PI * 0.5, _to_foe(), smoothstep(1.0, 1.9, _clip)), 9.0, 6.0, dt)
	_eyes_on(foe.chest() if foe != null else null)
	if not _hop and _clip >= float(LEAP[2]):
		_hop = true
		inside = true
		pos = _b
		lands.emit(self)
	if _hop and _clip > float(LEAP[2]) + 0.14 and foe != null and foe != up.man and far() < REACH + 0.2 and absf(angle_difference(yaw, _to_foe())) < 0.7:
		# (for the sergeant it has it raised already as it lands)
		_cuts_at()
	elif _clip >= float(LEAP[3]) - 0.06:
		_go(HUNTS)


# ================================================================ in the trench

func _hunts(dt: float) -> void:
	if foe == null:
		rig.drive("idle", 1.0, 0.3)
		return
	_eyes_on(foe.chest())
	var d := far()
	var free: bool = up.clear(pos, foe.pos)
	if d < REACH and free:
		_swing(_to_foe(), 12.0, 9.0, dt)
		vel = vel.move_toward(Vector3.ZERO, 20.0 * dt)
		if _wait <= 0.0 and absf(angle_difference(yaw, _to_foe())) < 0.5:
			_cuts_at()
		else:
			rig.drive("idle", 1.0, 0.25)
		return
	# (somebody else of its own is at him: it waits its turn)
	for o: RidgeTrenchDroid in up.droids:
		if o != self and o.inside and o.about() and o.foe == foe and o.far() < d and d < 3.0 and pos.distance_to(o.pos) < 1.35:
			rig.drive("idle", 1.0, 0.3)
			_swing(_to_foe(), 9.0, 7.0, dt)
			vel = Vector3.ZERO
			return
	var p: Vector2 = Vector2(foe.pos.x, foe.pos.z) if free else up.along(pos, foe.pos)
	_walks(p, RUN.blade * (0.82 if d < 3.0 else 1.0), dt)


func _cuts_at() -> void:
	_go(CUTS)
	cut_at = false
	var clip: String = "swing" if _rng.randf() < 0.5 else "chop"
	_cut = CloseFx.CUTS[clip]
	(rig as BladeRig).gesture(clip, 0.12, CUT_PACE, _cut[1], _cut[2])
	_trail_t = -((float(_cut[0]) - float(_cut[1])) / CUT_PACE - 0.2)


func _cutting(dt: float) -> void:
	var land := (float(_cut[0]) - float(_cut[1])) / CUT_PACE
	if foe != null:
		_eyes_on(foe.chest())
		# (it turns with you for as long as it is still drawing back)
		if t < land - 0.12:
			_swing(_to_foe(), 9.0, 5.0, dt)
			if far() > GAP and up.clear(pos, foe.pos):
				var w := (foe.pos - pos) * Vector3(1, 0, 1)
				var q := walk.resolve(Vector2(pos.x, pos.z) + Vector2(w.x, w.z).normalized() * 0.9 * dt)
				pos.x = q.x
				pos.z = q.y
	if t >= land and not cut_at:
		cut_at = true
		cuts.emit(self)
	if t >= (float(_cut[2]) - float(_cut[1])) / CUT_PACE:
		_go(HUNTS)
		_wait = maxf(_wait, _rng.randf_range(0.35, 0.75))


## Would its edge get to him, where he is now?
func reaches(p: Vector3) -> bool:
	var d := (p - pos) * Vector3(1, 0, 1)
	return d.length() < TOUCHES and absf(angle_difference(yaw, atan2(d.x, d.z))) < 0.95


## It has done what it came for: a moment before it looks for the next one.
func rests(secs: float) -> void:
	_wait = maxf(_wait, secs)


## A bolt has thrown it, or a boot: back a step.
func thrown(way: Vector3, k := 1.0, secs := 0.55) -> void:
	if mode in [OFF, WAIT, LEAPS]:
		return
	_push = way * k
	_wait = secs
	_trail_t = -1.0
	_go(REELS)


func _reels(dt: float) -> void:
	var p := Vector2(pos.x, pos.z) + Vector2(_push.x, _push.z) * dt
	if inside:
		p = walk.resolve(p)
	elif up.lip_x(p.y) - p.x < 0.55:
		p.x = pos.x
	pos.x = p.x
	pos.z = p.y
	_push *= exp(-5.0 * dt)
	vel = Vector3.ZERO
	if kind != "blade":
		rig.drive("idle_crouching" if _low else "idle", 1.0, 0.12)
		_eyes_on(foe.chest() if foe != null else null)
	if _wait <= 0.0:
		if kind == "blade":
			_go(HUNTS if inside else RUNS)
			_wait = 0.1
		else:
			_go(SHOOTS)
			_rest(0.3)


# ================================================================ the end of it

## A bolt has it. way: the way it was going. True if that was the last of it.
func hit(at: Vector3, way: Vector3) -> bool:
	if not about():
		return false
	lives -= 1
	var fx: BattleFx = up.fx
	var n := fx.get_child_count()
	if lives > 0:
		fx.sparks(at, -way, 12, Color(1.0, 0.75, 0.35), 1.0)
		up.through_fog(n)
		_lights(STRUCK, STRUCK_FOR)
		if rig.body != null:
			rig.body.rock(Vector3(way.x, 0, way.z), 2.2)
		if foe != null and foe != up.man and inside:
			pass            # (nothing but the second one stops it on its way to the sergeant)
		elif mode in [HUNTS, CUTS] or mode == SHOOTS:
			thrown(Vector3(way.x, 0, way.z).normalized(), 2.4, 0.5)
			if kind == "blade":
				(rig as BladeRig).gesture("react_left" if _rng.randf() < 0.5 else "react_right", 0.08, 1.35, 0.05, 0.80)
		elif mode == RUNS:
			vel *= 0.3
		return false
	var was := mode
	_go(OFF)
	if rig.body != null:
		rig.body.aim_at = null
		rig.body.look_at = null
	_trail_t = -1.0
	if _trail != null:
		_trail.queue_free()
		_trail = null
	_look.visible = false
	fx.sparks(at, -way, 20, Color(1.0, 0.75, 0.35), 1.2)
	fx.puff(at, 3, Color(0.12, 0.12, 0.12, 0.6), 0.55, 1.0, 1.0)
	up.through_fog(n)
	fx.crackle(at, 3, 0.55)
	Sfx.play_from("droid_break", up.place, at, 1.0, 0.07)
	var push := way * _rng.randf_range(1.7, 2.6)
	push.y = 0.5
	if was == LEAPS:
		push += (_b - _a).normalized() * 1.6
	wrecked = DroidWreck.from_rig(rig, up.place, push, false, func(x: float, z: float) -> float: return up.lie(x, z))
	if wrecked != null:
		_drops_it(push)
		_dies_down()
		rig.visible = false
		rig.process_mode = Node.PROCESS_MODE_DISABLED
		if wrecked.body() != null:
			fx.smoulder(wrecked.body(), _rng.randf_range(4.0, 7.0))
	else:
		rig.play_death()
	fell.emit(self)
	return true


## What it had in its hands goes its own way.
var _gun: Node3D

func _drops_it(push: Vector3) -> void:
	if kind == "blade":
		var b := rig as BladeRig
		_gun = b._sword
		b.drop(up.place, push, up.lie(pos.x, pos.z))
		return
	if rig._gun == null:
		return
	var g := rig._gun
	_gun = g
	var at := g.global_transform
	g.reparent(up.place, true)
	g.global_transform = at
	var land := at.origin + push * 0.3 + Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3))
	if not inside:
		land.x = minf(land.x, up.lip_x(land.z) - 0.35)
	land.y = up.lie(land.x, land.z) + 0.045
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
	tw.chain().tween_callback(func() -> void: Sfx.play_from("hit_ground", up.place, land, -12.0, 0.1, 1.5))


## Gone, without a sound (a new start, or the oldest of what lies about).
func away() -> void:
	mode = OFF
	if is_instance_valid(wrecked):
		wrecked.queue_free()
	if is_instance_valid(_gun):
		_gun.queue_free()
	if is_instance_valid(_trail):
		_trail.queue_free()
	if is_instance_valid(rig):
		rig.queue_free()


# ================================================================ what one sees and hears of it

func _feet() -> void:
	if mode not in [RUNS, HUNTS] or vel.length() < 1.0:
		return
	var h := int(t * 4.2)
	if h != _foot:
		_foot = h
		Sfx.play_from("step_b1", up.place, pos, -7.0 if inside else -11.0, 0.12, 0.92)


## Its eyes: all there is of it far off, nothing much from near by.
func _shine() -> void:
	var c := rig.get_viewport().get_camera_3d() if rig.is_inside_tree() else null
	if c == null:
		return
	var to := c.global_position - _look.global_position
	var d := to.length()
	var face := (-_look.global_basis.y).normalized().dot(to / maxf(d, 0.01))
	var k := smoothstep(0.05, 0.5, face) * (1.0 - smoothstep(14.0, 21.0, d))
	for m: StandardMaterial3D in _eyes:
		m.albedo_color.a = k * (0.30 + 0.70 * smoothstep(2.0, 6.0, d))
	_halo.albedo_color.a = k * 0.62 * smoothstep(2.5, 9.0, d)
	# (far off there's more fog for them to light)
	(_look.get_child(2) as Node3D).scale = Vector3.ONE * lerpf(1.0, 2.2, smoothstep(4.0, 14.0, d))


## A light on all of it, that goes out again.
func _lights(col: Color, secs: float) -> void:
	_lit_by = col
	_lit_for = secs
	_lit_t = 0.0


func _glimmers(dt: float) -> void:
	_shape.set_shader_parameter("ground_y", pos.y)
	if _lit_t < 0.0:
		return
	var k := 1.0 - _lit_t / _lit_for
	_lit_t = _lit_t + dt if k > 0.0 else -1.0
	_shape.set_shader_parameter("glow", Color(_lit_by, _lit_by.a * clampf(k * 1.6, 0.0, 1.0)))


## What is left of it: white for a moment, and in the end it lies in the mist
## like everything else.
func _dies_down() -> void:
	var s := _shape
	var bits := wrecked.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in bits:
		m.material_overlay = s
	s.set_shader_parameter("glow", STRUCK)
	var tw := wrecked.create_tween().set_parallel()
	tw.tween_method(func(k: float) -> void: s.set_shader_parameter("glow", Color(STRUCK, k)), 1.0, 0.0, 0.24)
	tw.tween_method(func(k: float) -> void: s.set_shader_parameter("most", k), MOST, 0.0, 3.5)
	tw.chain().tween_callback(func() -> void:
		for m: MeshInstance3D in bits:
			if is_instance_valid(m):
				m.material_overlay = null)


## The light the edge leaves in the air, for as long as it's moving (CloseFx).
func _edge(dt: float) -> void:
	const FADE := 0.16
	const LONG := 0.34
	if mode == CUTS:
		var was := _trail_t
		_trail_t += dt
		if was < 0.0 and _trail_t >= 0.0:
			Sfx.play_from("blade_swing", up.place, pos + Vector3.UP * 1.3, 1.0, 0.06)
			if _trail == null:
				_trail = MeshInstance3D.new()
				_trail.mesh = ImmediateMesh.new()
				_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_trail.material_override = ribbon()
				up.place.add_child(_trail)
			_been.clear()
	elif _trail_t >= 0.0:
		_trail_t += dt
	if _trail == null or _trail_t < 0.0:
		return
	var r := rig as BladeRig
	if _trail_t < LONG and mode == CUTS:
		_been.append([r.tip(), r.middle(), _trail_t])
	while not _been.is_empty() and _trail_t - float(_been[0][2]) > FADE:
		_been.pop_front()
	var im := _trail.mesh as ImmediateMesh
	im.clear_surfaces()
	if _been.size() < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for b: Array in _been:
		var k := 1.0 - (_trail_t - float(b[2])) / FADE
		im.surface_set_color(Color(CloseFx.PALE, 0.55 * k))
		im.surface_add_vertex(b[0])
		im.surface_set_color(Color(CloseFx.PALE, 0.0))
		im.surface_add_vertex(b[1])
	im.surface_end()


static func ribbon() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	return mat
