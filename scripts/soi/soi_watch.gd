class_name SoiWatch
extends Node3D
## A droid on watch, for the parts where nobody may see you (Soi's story: the
## fortress on Mygeeto; made so that other chapters can use it). It walks its
## round, stops, looks about, and has eyes and ears:
##
##   var w := SoiWatch.new().setup("b1", "snow")
##   place.add_child(w)
##   w.round_of([{"at": Vector3(..), "wait": 2.0, "look": 90.0}, Vector3(..)])
##   w.sees = func(from, to) -> bool: ...     nothing stands between the two
##   w.route = func(from, to) -> Array: ...   the way there on foot (optional)
##   w.whom = func() -> Array: ...            [{"at": his chest, "head": .., "low": bool, "noise": metres}]
##   w.tick(dt)                               every frame, by whoever owns it
##
## What it notices fills `seen` (0 to 1): fast near by and right ahead, slowly
## far off, at the edge of its sight or when you are low. At DOUBT it stops and
## looks, at 1 it has you: alarm. Something it only heard it goes to look at.
## breaks(): shot, it goes down. off(): shut down with the key (SoiKey), on its
## feet: its arms drop, its head is on its chest. From further off it looks like
## one that stands there. (wake(): somebody has started it again.)
##
## It never moves by itself between ticks, has no opinion on walls (sees and
## route do) and fires at nobody.

signal noticed(who: SoiWatch, at: Vector3)      ## it stops and looks that way
signal lost(who: SoiWatch)                      ## nothing there. Back to its round
signal alarm(who: SoiWatch, at: Vector3)        ## it has seen you
signal stepped(who: SoiWatch)                   ## a foot put down, for the sound

enum {ROUND, STOP, DOUBT, CHECK, SEARCH, BACK, SEEN, OFF, FIXED}

const PACE := 1.15               ## metres a second on its round, and when it goes to look
const HURRY := 1.7
const EYES := 1.72               ## how high it looks from
const FAR := 15.0                ## metres it can see a man who stands, and one who is low
const FAR_LOW := 9.5
const WIDE := 34.0               ## degrees to each side it sees well, and barely
const EDGE := 62.0
const NEAR := 1.5                ## this close it notices you from any side but behind
const QUICK := 0.32              ## seconds to be seen at two metres, and at the end of its sight
const SLOW := 2.3
const DOUBT_AT := 0.34
const FORGETS := 0.16            ## of `seen` a second, when nothing is there any more

var kind := "b1"
var rig: DroidRig
var state := ROUND
var t := 0.0                     ## seconds in it
var seen := 0.0
var spot := Vector3.ZERO         ## where it thinks something is
var yaw := 0.0                   ## which way its body faces (radians, 0 looks along +z)
var head := 0.0                  ## and its head, from there (+ to its left)
var speed := 0.0
var sees := Callable()
var route := Callable()
var whom := Callable()
var lamp: Node3D                 ## the light on its shoulder (beam)
var floor_at := Callable()        ## (Vector2) -> how high the ground is there (empty: it stays as high as it is)
var ears := 1.0                  ## how well it hears (0 = deaf)
var far := FAR
var far_low := FAR_LOW
var dull := 1.0                  ## how much longer it takes to make him out (1: as QUICK and SLOW)
var alone := false               ## nobody wakes it
var tag := ""
var held := false                ## somebody has a hand at its neck: it does nothing any more
var plants := false: set = _set_plants    ## its feet stay where it puts them, and it turns on the spot in steps of its own (Boots)

var _way: Array = []             # [{at, wait, look}]
var _loop := true
var _i := 0
var _dir := 1
var _path: Array = []            # Vector3s still to walk
var _wait := 0.0
var _head_to := 0.0
var _scan := randf() * TAU
var _look: Variant = null        # radians, where it turns to while it waits
var _yaw_v := 0.0
var _foot := 0.0
var _slump := 0.0
var _beam: MeshInstance3D
var _spot: SpotLight3D
var _col := Color("ffe2b0")


func setup(what := "b1", paint := "") -> SoiWatch:
	kind = what
	rig = DroidRig.create(what == "oom", false, false, "b1" if what == "oom" else what, paint)
	add_child(rig)
	if rig._sk != null:
		var s := Slump.new()
		s.who = self
		rig._sk.add_child(s)
	return self


## The round it walks: points or {at, wait (seconds there), look (degrees, as a
## mark's yaw)}. loop: from the last on to the first, else back the way it came.
func round_of(points: Array, loop := true, from := 0) -> SoiWatch:
	_way = points.map(func(p): return p if p is Dictionary else {"at": p})
	_loop = loop
	_i = clampi(from, 0, _way.size() - 1)
	position = _way[_i].at
	if _way.size() == 1:
		state = FIXED
		yaw = deg_to_rad(float(_way[0].get("look", 0.0)))
	else:
		state = ROUND
		_next()
		var d := _to(_way[_i].at)
		yaw = atan2(d.x, d.z)
	_place()
	return self


func _set_plants(on: bool) -> void:
	plants = on and rig != null and rig.body != null
	if rig != null and rig.body != null:
		rig.body.battles = on


## The light it carries: a beam you can see in the snow, and what it falls on.
## lit: with a real light (a few of them, no more).
func beam(lit := true, col := Color("ffe2b0")) -> SoiWatch:
	_col = col
	lamp = Node3D.new()
	add_child(lamp)
	lamp.position = Vector3(-0.17, 1.62, 0.1)
	var m := CylinderMesh.new()
	m.top_radius = 0.03
	m.bottom_radius = 1.0
	m.height = 1.0
	m.radial_segments = 28
	m.rings = 1
	m.cap_top = false
	m.cap_bottom = false
	_beam = MeshInstance3D.new()
	_beam.mesh = m
	_beam.material_override = CineKit.shader_mat(BEAM, {"col": Vector3(col.r, col.g, col.b), "k": 0.07})
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (its narrow end at the lamp, the wide one ahead: the light is gone about where one isn't seen any more)
	_beam.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled_local(Vector3(2.6, 10.4, 2.6)), Vector3(0, 0, 5.2))
	lamp.add_child(_beam)
	if lit:
		_spot = SpotLight3D.new()
		_spot.rotation.y = PI
		_spot.light_color = col
		_spot.light_energy = 2.6
		_spot.spot_range = 14.0
		_spot.spot_angle = 17.0
		_spot.spot_attenuation = 0.8
		_spot.shadow_enabled = false
		lamp.add_child(_spot)
	return self


const BEAM := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0, 0.9, 0.7);
uniform float k = 0.07;
uniform float ends = 1.0;      // 1: it fades out along its last half; 0: it ends in something (the snow)
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	// (the side of an engine's cylinder has only half of UV.y)
	float u = clamp(UV.y * 2.0, 0.0, 1.0);
	float fade = (1.0 - 0.65 * u) * (1.0 - ends * smoothstep(0.45, 1.0, u)) * smoothstep(0.0, 0.04, u);
	// (thin where the camera stands close to it, or in it)
	fade *= smoothstep(0.6, 3.5, -VERTEX.z);
	ALBEDO = col;
	ALPHA = clamp(k * rim * fade, 0.0, 1.0);
}
"


## Switched off, everything in it sinks: its back a little, its neck, and its
## head onto its chest. After whatever else moves it.
class Slump extends SkeletonModifier3D:
	const SINKS := {"Spine1": 0.10, "Spine2": 0.12, "Neck1": 0.42, "Head1": 0.62}
	var who: SoiWatch
	var _b := []

	func _process_modification_with_delta(_delta: float) -> void:
		if who == null or who._slump <= 0.0:
			return
		var sk := get_skeleton()
		if _b.is_empty():
			for k in SINKS:
				_b.append([sk.find_bone("ValveBiped.Bip01_" + String(k)), float(SINKS[k])])
		# (it drops, and hangs there with a nod)
		var k := smoothstep(0.0, 0.8, who._slump) * (1.0 + 0.18 * sin(clampf((who._slump - 0.55) / 0.45, 0.0, 1.0) * PI))
		if who.state == OFF and who._slump >= 1.0:
			k = 1.0
		var x := (sk.global_transform.basis.orthonormalized().inverse() * who.rig.global_basis.x).normalized()
		for e in _b:
			if int(e[0]) != -1:
				BodyLayer._turn(sk, e[0], Quaternion(x, float(e[1]) * k))
		_arms(sk)

	## Its arms drop, the left one first, the blaster hangs in the right one's fingers.
	func _arms(sk: Skeleton3D) -> void:
		var r := who.rig
		if r._hand_l == -1 or r._hand_r == -1 or r._dying:
			return
		var to_rig := r.global_transform.affine_inverse() * sk.global_transform
		var back := to_rig.affine_inverse()
		for side in [["l", r._arm_l, r._hand_l, 0.10, 0.62], ["r", r._arm_r, r._hand_r, 0.22, 0.80]]:
			var k := TrooperRig.ease(who._slump, side[3], side[4])
			if k <= 0.0:
				continue
			# (it swings through a little, and hangs)
			var swing := 0.10 * sin(clampf((who._slump - float(side[4]) + 0.12) / 0.32, 0.0, 1.0) * PI)
			var bones: Array = [side[1][0], side[1][1], side[2]]
			for f in r._fingers(String(side[0]).to_upper()):
				bones.append_array((f as Array).slice(0, 3))
			var was := {}
			for i in bones:
				was[i] = sk.get_bone_pose_rotation(i)
			var sh := to_rig * sk.get_bone_global_pose(side[1][0]).origin
			var el := to_rig * sk.get_bone_global_pose(side[1][1]).origin
			var ha := to_rig * sk.get_bone_global_pose(side[2]).origin
			var q := 1.0 if side[0] == "l" else -1.0
			var hangs := sh + Vector3(0.035 * q, -0.985, 0.10 - swing).normalized() * (sh.distance_to(el) + el.distance_to(ha)) * 0.975
			BodyLayer.arm_to(sk, side[1][0], side[1][1], side[2], back * hangs, false)
			if side[0] == "r" and r._gun != null:
				var gun := r._gun.transform
				var dir := Vector3(-0.04, -0.90, 0.44 - swing).normalized()
				var b := Basis.looking_at(dir, Vector3.BACK)
				var g := Transform3D(b, to_rig * sk.get_bone_global_pose(side[2]).origin + Vector3(0, -0.075, 0.01) - b * DroidRig.E5_GRIP)
				r._grasp(to_rig, side[1], side[2], g * DroidRig.E5_GRIP, Basis(-b.z * 0.80 - b.y * 0.60, b.x, Vector3.ZERO), "R", [[18.0, 62.0, 70.0], [55.0, 130.0, 200.0]])
				r._gun.transform = Transform3D(Basis(gun.basis.get_rotation_quaternion().slerp(g.basis.get_rotation_quaternion(), k)), gun.origin.lerp(g.origin, k))
			for i in bones:
				sk.set_bone_pose_rotation(i, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), k))


# ================================================================ a frame

func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	t += dt
	if held and state != OFF:
		# (it stops where it is, and has no time to turn round)
		speed = move_toward(speed, 0.0, 9.0 * dt)
		_yaw_v = 0.0
		_head_to = 0.0
		_pose(dt)
		return
	if broken:
		return
	if state == OFF:
		_slump = move_toward(_slump, 1.0, dt * 1.8)
		_pose(dt)
		return
	_slump = move_toward(_slump, 0.0, dt * 1.6)
	_senses(dt)
	match state:
		ROUND:
			if _go(PACE, dt):
				_wait = float(_way[_i].get("wait", 0.0))
				_look = deg_to_rad(float(_way[_i].look)) if _way[_i].has("look") else null
				_to_state(STOP if _wait > 0.0 else ROUND)
				if _wait <= 0.0:
					_next()
		STOP, FIXED:
			_slow(dt)
			if _look != null:
				_swing(float(_look), dt)
			# (it looks about while it stands, not from the first moment)
			_scan += dt * 0.75
			_head_to = 0.62 * sin(_scan) * smoothstep(0.5, 1.4, t)
			if state == STOP and t > _wait:
				_look = null
				_next()
				_to_state(ROUND)
		DOUBT:
			_slow(dt)
			_face(spot, dt)
			if t > 1.5 and seen < DOUBT_AT * 0.7 or t > 2.6:
				_path = _road(spot)
				_to_state(CHECK if not _path.is_empty() else SEARCH)
		CHECK:
			if _go(HURRY if seen > 0.5 else PACE * 1.1, dt) or t > 14.0:
				_to_state(SEARCH)
		SEARCH:
			_slow(dt)
			_head_to = 0.95 * sin(t * 1.5)
			_swing(yaw + 0.35 * cos(t * 0.8) * dt * 6.0, dt)
			if t > 4.6:
				_path = _road(_way[_i].at)
				_to_state(BACK)
				lost.emit(self)
		BACK:
			if _path.is_empty() or _go(PACE, dt):
				if _way.size() == 1:
					_look = deg_to_rad(float(_way[0].get("look", 0.0)))
					_to_state(FIXED)
				else:
					_to_state(ROUND)
					_next()
		SEEN:
			_slow(dt)
			_face(spot, dt)
	_place()
	_pose(dt)


func _to_state(s: int) -> void:
	state = s
	t = 0.0


## What it sees and hears of whoever is about.
func _senses(dt: float) -> void:
	if state == SEEN or not whom.is_valid():
		return
	var most := 0.0
	var at := Vector3.ZERO
	var eye := eyes()
	for w: Dictionary in whom.call():
		var k := sight_of(w, eye)
		if k > most:
			most = k
			at = w.at
		# A noise: it doesn't see anybody by it, it goes to look.
		var loud := float(w.get("noise", 0.0)) * ears
		if loud > 0.0 and k <= 0.0 and global_position.distance_to(w.at) < loud and seen < DOUBT_AT + 0.02:
			_notice(w.at, DOUBT_AT + 0.02)
	if most > 0.0:
		seen = minf(1.0, seen + most * dt)
		if seen >= DOUBT_AT:
			_notice(at, seen)
		if seen >= 1.0:
			spot = at
			_to_state(SEEN)
			alarm.emit(self, at)
	else:
		seen = maxf(0.0, seen - (FORGETS if not state in [DOUBT, CHECK] else FORGETS * 0.4) * dt)


## How fast it is filling up with him: `seen` a second, 0 = not at all.
func sight_of(w: Dictionary, eye := eyes()) -> float:
	var low := bool(w.get("low", false))
	var d: Vector3 = (w.at as Vector3) - eye
	var flat := Vector2(d.x, d.z).length()
	var reach := (far if not low else far_low) * float(w.get("shows", 1.0))
	if flat > reach or absf(d.y) > 4.0 + flat * 0.4:
		return 0.0
	var off := absf(rad_to_deg(angle_difference(yaw + head, atan2(d.x, d.z))))
	var angle := 1.0 if off < WIDE else 1.0 - smoothstep(WIDE, EDGE, off)
	if flat < NEAR and off < 105.0:
		angle = maxf(angle, 0.7)
	if angle <= 0.01:
		return 0.0
	# (his head, or all of him)
	var shown := 0.0
	for p in ["at", "head"]:
		if w.has(p) and (not sees.is_valid() or bool(sees.call(eye, w[p]))):
			shown += 0.5
	if shown <= 0.0:
		return 0.0
	var secs := lerpf(QUICK, SLOW, clampf((flat - 2.0) / maxf(reach - 2.0, 0.1), 0.0, 1.0))
	return angle * (0.45 + 0.55 * shown) * (0.75 if low else 1.0) / (secs * dull)


## Something over there.
func _notice(at: Vector3, how: float) -> void:
	seen = maxf(seen, how)
	spot = at
	if state in [ROUND, STOP, FIXED, BACK]:
		_path = []
		_to_state(DOUBT)
		noticed.emit(self, at)
	elif state == SEARCH or state == CHECK and _path.size() <= 1:
		_path = _road(at)
		state = CHECK


## A bang, a droid that shouts: come and look.
func hears(at: Vector3) -> void:
	if state != OFF and state != SEEN:
		_notice(at, DOUBT_AT + 0.05)


## Somebody has got to it from behind. Next is off().
func grab() -> void:
	held = true
	_path = []


## Somebody has shut it down from behind.
func off() -> void:
	held = false
	seen = 0.0
	speed = 0.0
	_path = []
	_to_state(OFF)


## Broken for good: shot. It falls: `clip` is how.
var broken := false

func breaks(clip := "death_front_head") -> void:
	off()
	broken = true
	if rig != null and rig.has_clip(clip):
		rig.falls = clip
	if rig == null or not rig.play_death():
		_slump = 1.0
	if _beam != null:
		_beam.visible = false
	if _spot != null:
		_spot.visible = false


func is_off() -> bool:
	return state == OFF


## Another one has woken it. It has no idea what happened, and has a look round.
func wake() -> void:
	if state == OFF and not broken:
		_to_state(SEARCH)


## Where the key goes: flat on the big plate of the pack on its back, between
## the shoulders. x to the side, y up, z out of its back. It stands side-on
## behind its rifle, so its back isn't where its legs point away from: 50
## degrees round to its left. (Spine4's frame, measured.)
const PORT_AT := Vector3(-0.0041, -0.1701, 0.0)
const PORT_OUT := Vector3(-0.16, -0.987, 0.0)
var _port: BoneAttachment3D

func port() -> Transform3D:
	var out := -rig.global_basis.z.normalized() if rig != null else Vector3(-sin(yaw), 0, -cos(yaw))
	var at_ := global_position + Vector3.UP * 1.36 + out * 0.17
	if rig != null:
		if _port == null:
			var sk := rig.find_children("*", "Skeleton3D", true, false)
			if not sk.is_empty() and (sk[0] as Skeleton3D).find_bone("ValveBiped.Bip01_Spine4") >= 0:
				_port = BoneAttachment3D.new()
				_port.bone_name = "ValveBiped.Bip01_Spine4"
				sk[0].add_child(_port)
		if _port != null:
			var x := _port.global_transform.orthonormalized()
			at_ = x * PORT_AT
			out = (x.basis * PORT_OUT).normalized()
	var side := Vector3.UP.cross(out).normalized()
	return Transform3D(Basis(side, out.cross(side), out), at_)


## Can he be got at from there (metres off, and it has its back to him)?
func behind(p: Vector3, reach := 1.25, off := 100.0) -> bool:
	if state == OFF or state == SEEN:
		return false
	var d := p - global_position
	if absf(d.y) > 0.8 or Vector2(d.x, d.z).length() > reach:
		return false
	return absf(rad_to_deg(angle_difference(yaw, atan2(d.x, d.z)))) > off


func eyes() -> Vector3:
	return global_position + Vector3.UP * EYES + ahead() * 0.12


func ahead() -> Vector3:
	return Vector3(sin(yaw + head), 0, cos(yaw + head))


## As it was at the start of its round (a new try).
func reset(from := 0) -> void:
	seen = 0.0
	held = false
	head = 0.0
	_head_to = 0.0
	_slump = 0.0
	_look = null
	t = 0.0
	round_of(_way, _loop, from)


# ================================================================ on its feet

func _to(p: Vector3) -> Vector3:
	var d := p - position
	d.y = 0.0
	return d


func _next() -> void:
	if _way.size() < 2:
		return
	if _loop:
		_i = (_i + 1) % _way.size()
	else:
		if _i + _dir < 0 or _i + _dir >= _way.size():
			_dir = -_dir
		_i += _dir
	_path = [_way[_i].at]


## The way there: round what stands about, if somebody knows it.
func _road(p: Vector3) -> Array:
	if route.is_valid():
		return route.call(global_position, p)
	return [p]


## One frame along its path. True: there.
func _go(pace: float, dt: float) -> bool:
	if _path.is_empty():
		_slow(dt)
		return true
	var d := _to(_path[0])
	if d.length() < (0.12 if _path.size() == 1 else 0.45):
		_path.pop_front()
		if _path.is_empty():
			return true
		d = _to(_path[0])
	var want := atan2(d.x, d.z)
	var off := absf(angle_difference(yaw, want))
	_swing(want, dt)
	_head_to = clampf(angle_difference(yaw, want), -0.7, 0.7) * 0.8 + 0.22 * sin(_scan)
	_scan += dt * 0.9
	# (round a corner it goes slower, and on the spot when that is behind it)
	var v := pace * clampf(1.25 - off / 1.1, 0.0, 1.0) * clampf(0.35 + d.length() / 0.9 if _path.size() == 1 else 1.0, 0.35, 1.0)
	speed = move_toward(speed, v, 3.2 * dt)
	var by := Vector3(sin(yaw), 0, cos(yaw)).lerp(d.normalized(), 0.35).normalized() * speed * dt
	position += by.limit_length(d.length())
	return false


func _slow(dt: float) -> void:
	speed = move_toward(speed, 0.0, 4.0 * dt)
	if speed > 0.01 and state in [STOP, DOUBT]:
		position += Vector3(sin(yaw), 0, cos(yaw)) * speed * dt * 0.5


func _swing(to: float, dt: float) -> void:
	var off := angle_difference(yaw, to)
	_yaw_v += (off * 30.0 - _yaw_v * 11.0) * dt
	_yaw_v = clampf(_yaw_v, -2.5, 2.5)
	yaw += _yaw_v * dt


func _face(p: Vector3, dt: float) -> void:
	var d := _to(p)
	if d.length() < 0.2:
		return
	var off := angle_difference(yaw, atan2(d.x, d.z))
	# Its head is there first, and then the rest of it.
	_head_to = clampf(off, -1.1, 1.1)
	if t > 0.35:
		_swing(atan2(d.x, d.z), dt)


func _place() -> void:
	if floor_at.is_valid():
		var h := float(floor_at.call(Vector2(position.x, position.z)))
		position.y = h if t == 0.0 else lerpf(position.y, h, 0.25)
	if rig != null:
		rig.rotation.y = yaw


func _pose(dt: float) -> void:
	head = lerpf(head, _head_to if state != OFF else 0.0, 1.0 - exp(-5.0 * dt))
	if rig == null:
		return
	var turning := absf(_yaw_v)
	if state == OFF:
		# (whatever it was doing it stops doing)
		rig.state = DroidRig.IDLE
		rig.drive("idle", 0.0 if t > 0.5 else 1.0 - t * 2.0, 0.3)
	elif state == SEEN:
		rig.state = DroidRig.AIM
		rig.drive("", 1.0, 0.25)
	elif speed > 0.12 or turning > 0.5 and state != OFF and not plants:
		rig.state = DroidRig.IDLE
		rig.drive("stalk" if kind == "b2" else "walk_forward", clampf(maxf(speed, turning * 0.32) / 1.55, 0.4, 1.4), 0.25)
	else:
		rig.state = DroidRig.IDLE
		rig.drive("", 1.0, 0.35)
	if rig.body != null:
		if state == OFF or _slump > 0.02:
			# (the rest is Slump's)
			rig.body.aim_at = null
			rig.body.look_at = global_position + Vector3(sin(yaw), 0, cos(yaw)) * 4.0 + Vector3.UP * 1.5
		elif state == SEEN:
			rig.body.aim_at = spot
			rig.body.look_at = spot
		else:
			rig.body.aim_at = null
			rig.body.look_down = BodyLayer.LOOK_PITCH
			rig.body.look_at = eyes() + ahead() * 6.0 - Vector3.UP * 0.35
	if speed > 0.2:
		_foot += speed * dt
		if _foot > 0.62:
			_foot = 0.0
			stepped.emit(self)
	if lamp != null:
		lamp.rotation.y = yaw + head * 0.85
		lamp.rotation.x = 0.07 + 0.6 * _slump
		lamp.position = Vector3(0, 1.62, 0) + Basis(Vector3.UP, yaw) * Vector3(-0.17, 0, 0.1)
		var c := _col.lerp(Color("ffb43a"), smoothstep(0.15, 0.5, seen)).lerp(Color("ff3a24"), smoothstep(0.6, 1.0, seen))
		var k := 1.0 - _slump
		(_beam.material_override as ShaderMaterial).set_shader_parameter("col", Vector3(c.r, c.g, c.b))
		(_beam.material_override as ShaderMaterial).set_shader_parameter("k", (0.07 + 0.07 * seen) * k)
		if _spot != null:
			_spot.light_color = c
			_spot.light_energy = 2.6 * k
