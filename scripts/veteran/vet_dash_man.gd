class_name VetDashMan
extends RefCounted
## A man who runs from cover to cover under fire: your pilot in chapter six,
## and the pilot and the last of the two on the way out. He runs, throws himself
## against a pillar with his back to it, slides along it, looks round its edge,
## is thrown over by a hit and rolls back, ducks under a shot, and holds a
## trolley between himself and the rifle.
##
## Whoever plays him says where he wants to go (`want`, a direction on the
## ground) and calls tick(). He never teleports: every change of pose carries
## on from the way his body was turning (BodyLayer.ease_over), and when the rig
## has to face another way it is turned under him (`face`).

enum {FREE, TAKE, COVER, THROWN, ROLL, DUCK, PUSH, PULL, DEAD}

const RUN := 5.3                 # metres a second
const RUN_CLIP := 4.4            # ... and what the clip was made for
const WALK_CLIP := 1.8
const GAP := 0.48                # how far his middle is from what he leans on, sitting
const STANDS := 0.53             # ... and on his feet, what he has on his back in between
const ALONG := 1.7               # along a wall, standing and low
const ALONG_LOW := 1.45
const PULL_FAR := 1.41           # his middle from the middle of the trolley
const TROLLEY := 1.7
const AHEAD := 0.22              # how far off a thing he stops that he walks at (his arms and boots are before him)
const VB := "ValveBiped.Bip01_"

var rig: TrooperRig
var place: LivePlace
var solids: VetDashSolids
var walk := HubWalk.new()        # (for what he bumps into)
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var mode := FREE
var t := 0.0                     # seconds in it
var want := Vector3.ZERO         # where he wants to go: a direction, 0 to 1 long
var top := RUN
var slot := {}                   # the place at a cover he is at, or on his way to
var cover: VetDashCover
var u := 0.0                     # how far along it he is
var threat := false              # somebody is about to fire: he doesn't slip out by accident
var peek := 0.0                  # -1 to 1: how far he looks round the edge, along `slot.along`
var look: Variant = null         # what he watches (world)
var hits := 0
var free_for := 9.0              # seconds since he let go of something
var speed := 0.0                 # how fast he really goes
var sway: Sway
var trolley: Node3D
var steps := 0                   # feet put down
var hurt_from := Vector3.ZERO
var shove := Vector3.ZERO        ## a blast throws him that way (metres a second): it takes a few frames
var low_idle := false            ## in the open he sits on his heels when he waits
var on_step := Callable()        # called with where, for the sound
var rag: Ragdoll                 ## he is down for good, and falls as he falls
var _yaw_v := 0.0
var _side := -1.0                # which way he last went along it (the rig's x)
var _edge := 0.0                 # how long he has been pushing past the edge
var _away := 0.0
var _into := 0.0                 # how long he has been pushed straight at it
var _fresh := false              # the hand has let go since he got here
var _round := 0.0                # seconds he may still take round its corner
var _corner := {}
var eye_right := Vector3.RIGHT   ## the camera's right, set by who has the camera
var _seen := {}
var _end := 0.0                  # which end of it he goes round (-1 or 1 along the slot); 0: the nearer one
var _goes_by := 1.0              # ... and which that is
var _no_go := 0.0                # seconds he hasn't got any nearer
var _to_go := Vector3.ZERO       # what he runs to: there, or its corner first
var _turn_clip := false
var _roll_to := {}
var _roll_from := Vector3.ZERO
var _roll_secs := 1.0
var _half := 0
var _y := 0.0
var _runs := false
var _still := 0.0                # how long nobody has wanted him anywhere
var stops := false               ## he stands still where something is right before him (else he slides along it)
var _wall := 0.0                 # how long something has been right before him
var _held := false               # ... and it is what holds him up
var _fresh_off := false          # ... but he has only just come out from behind it
var _on := 1.0                   # how much of the way before him is free (0 to 1)
var _loose := false              # his hands are on their way back from what they held


## r: made with {"set": "loco"}.
func setup(r: TrooperRig, p: LivePlace, s: VetDashSolids, at: Transform3D) -> VetDashMan:
	rig = r
	place = p
	solids = s
	walk.walls = p.walls
	walk.boxes = p.boxes
	walk.circles = p.circles
	add_poses(r)
	# (his elbows bend the way the arm goes, whatever roll the clip left it)
	r.hinged = {"l": true, "r": true}
	if r.body != null:
		var under := place.tread_at if place.tread_at.is_valid() else place.floor_at
		var feet := Footing.new(r)
		feet.tread = under
		r.body.boots = feet
		if under.is_valid():
			# (on a deck or a rung over the place's own floor it's that one he has under him)
			r.body.under = func(x: float, z: float, y: float) -> float:
				return float(place.tread_at.call(Vector2(x, z))) if place.tread_at.is_valid() else _ground(Vector3(x, y, z))
	sway = Sway.new()
	sway.man = self
	r._sk.add_child(sway)
	sway.setup(r)
	put(at)
	return self


## Here, at once (a new start; nobody sees it).
func put(at: Transform3D) -> void:
	if rag != null:
		rag.up_again()
		rag = null
	pos = at.origin
	_y = _ground(pos)
	pos.y = _y
	yaw = atan2(at.basis.z.x, at.basis.z.z)
	_yaw_v = 0.0
	vel = Vector3.ZERO
	shove = Vector3.ZERO
	mode = FREE
	t = 0.0
	cover = null
	slot = {}
	peek = 0.0
	want = Vector3.ZERO
	free_for = 9.0
	hits = 0
	if rig.body != null:
		rig.body.hands = {}
	_set_rig()


## In his place behind something, at once.
func put_in(s: Dictionary) -> void:
	slot = s
	cover = s.cover
	u = s.u
	_side = -1.0
	put_at(s.pos, _in_yaw())
	_go(COVER)
	_hold(0.0)


func put_at(p: Vector3, to: float) -> void:
	pos = Vector3(p.x, _ground(p), p.z)
	_y = pos.y
	yaw = to
	_set_rig()


## That was one too many: he goes limp (Ragdoll). push: what it does to him,
## metres a second.
func dies(push: Vector3) -> void:
	hits += 1
	_loose = false
	cover = null
	slot = {}
	trolley = null
	peek = 0.0
	want = Vector3.ZERO
	shove = Vector3.ZERO
	if rig.body != null:
		rig.body.hands = {}
	_go(DEAD)
	sway._aside = Vector3.ZERO
	if not rig._sk.skeleton_updated.is_connected(sway.falls):
		rig._sk.skeleton_updated.connect(sway.falls)
	rag = Ragdoll.fall(rig, push, place.floor_at, solids)
	rag.landed.connect(func(at: Vector3, fast: float) -> void:
		Sfx.play_from("body_fall", place, at, clampf(-9.0 + fast * 2.5, -9.0, 2.0), 0.08)
		Sfx.play_from("armour_move", place, at, -6.0, 0.15, 0.9))


func _go(m: int) -> void:
	mode = m
	if rig != null and rig.body != null and rig.body.boots is Footing:
		(rig.body.boots as Footing).shut = []
	t = 0.0
	_edge = 0.0
	_away = 0.0
	_into = 0.0
	_round = 0.0
	_end = 0.0
	_no_go = 0.0
	_fresh = false


func _set_rig() -> void:
	rig.position = pos
	rig.rotation.y = yaw


# ================================================================ poses of his own

static var _lib: AnimationLibrary

## He has no rifle to hold, so behind something he stands as the moves with
## empty hands end, and not as the soldiers do. One look each way.
const POSES := {
	"wall_l": ["act", "to_cover", 0.999], "wall_r": ["act", "cover_right", 0.18],
	"low_l": ["act", "to_cover2", 0.999], "low_r": ["act", "sneak_right", 0.18],
}

static func add_poses(r: TrooperRig) -> void:
	if _lib == null:
		_lib = AnimationLibrary.new()
		for k in POSES:
			var from := TrooperRig.anim_lib(POSES[k][0]).get_animation(POSES[k][1])
			_lib.add_animation(k, still(from, from.length * float(POSES[k][2])))
	if r._player != null and not r._player.has_animation_library("dash"):
		r._player.add_animation_library("dash", _lib)


## One moment of a clip, as a clip.
static func still(a: Animation, at: float) -> Animation:
	var o := Animation.new()
	o.length = 1.0
	o.loop_mode = Animation.LOOP_LINEAR
	for i in a.get_track_count():
		var kind := a.track_get_type(i)
		var n := o.add_track(kind)
		o.track_set_path(n, a.track_get_path(i))
		match kind:
			Animation.TYPE_ROTATION_3D:
				o.rotation_track_insert_key(n, 0.0, a.rotation_track_interpolate(i, at))
			Animation.TYPE_POSITION_3D:
				o.position_track_insert_key(n, 0.0, a.position_track_interpolate(i, at))
			Animation.TYPE_SCALE_3D:
				o.scale_track_insert_key(n, 0.0, a.scale_track_interpolate(i, at))
			Animation.TYPE_VALUE:
				o.track_insert_key(n, 0.0, a.value_track_interpolate(i, at))
	return o


# ================================================================ a frame

func tick(dt: float) -> void:
	if dt <= 0.0:
		return
	t += dt
	if mode == DEAD:
		# (he lies where the fall has left him; the rig stays where he stood)
		var at := rag.middle()
		speed = 0.0
		vel = Vector3.ZERO
		pos = Vector3(at.x, _ground(at), at.z)
		return
	free_for += dt
	var before := pos
	if shove.length() > 0.05:
		var by := shove * minf(1.0, dt * 14.0)
		vel += by
		shove -= by
	if rig.body != null:
		rig.body.stand_at = null
	match mode:
		FREE:
			_free(dt)
		TAKE:
			_take(dt)
		COVER:
			_cover(dt)
		THROWN, ROLL:
			_thrown(dt)
		DUCK:
			_duck(dt)
		PUSH:
			_push(dt)
		PULL:
			_pull(dt)
	if _loose:
		_hands_back(dt)
	sway.holds_to = 1.0 if mode in [FREE, TAKE, COVER] and not _loose else 0.0
	speed = Vector2(pos.x - before.x, pos.z - before.z).length() / dt
	var g := _ground(pos)
	_y = lerpf(_y, g, 1.0 - exp(-(22.0 if speed > 2.0 else 14.0) * dt))
	pos.y = _y
	_set_rig()
	if rig.body != null and rig.body.boots is Footing:
		(rig.body.boots as Footing).beside = _close_by() if stops and mode in [FREE, TAKE, COVER] else []
	_boots_sound()


## What stands so close to him that a boot could go into it: [the way into its
## space, its half size, where he is in that].
func _close_by() -> Array:
	var p := Vector2(pos.x, pos.z)
	var out := []
	for b in walk.boxes:
		var x: Transform2D = b[0]
		var half: Vector2 = b[1]
		if p.distance_to(x.origin) > half.length() + 1.1 or b.size() > 2 and (pos.y < b[2] or pos.y >= b[3]):
			continue
		var inv := x.affine_inverse()
		var at := inv * p
		if absf(at.x) > half.x or absf(at.y) > half.y:
			out.append([inv, half, at])
	return out


## A few steps, and he stands there.
func _stands(at: Vector3, to: float) -> void:
	if rig.body != null:
		rig.body.stand_at = Transform3D(Basis(Vector3.UP, to), Vector3(at.x, _ground(at), at.z))


## What he held he lets go of, and his hands go back to what the rest does.
func _hands_back(dt: float) -> void:
	var h: Dictionary = rig.body.hands if rig.body != null else {}
	for s in h.keys():
		h[s][1] = float(h[s][1]) - dt * 4.5
		if float(h[s][1]) <= 0.0:
			h.erase(s)
	_loose = not h.is_empty()


## The floor. On stairs the slope runs along the front of the steps: he stands
## on them, so a little lower.
func _ground(p: Vector3) -> float:
	var h := float(place.floor_at.call(Vector2(p.x, p.z))) if place.floor_at.is_valid() else 0.0
	return h


func _move(dt: float) -> void:
	var a := Vector2(pos.x, pos.z)
	var by := a + Vector2(vel.x, vel.z) * dt
	var b := walk.resolve(by)
	if walk.resolve(b).distance_to(b) > 0.02 and walk.resolve(a).distance_to(a) < 0.02:
		b = a                     # (no room between two things: he stays out of there)
	if free_for < 0.5:
		# (he stood closer to it than one can walk: off it within a few steps)
		b = by + (b - by).limit_length((0.4 + free_for * 6.0) * dt + vel.length() * dt)
	pos.x = b.x
	pos.z = b.y
	var real := (b - a) / dt
	# (what stops him takes his speed)
	vel = Vector3(real.x, 0.0, real.y).limit_length(maxf(vel.length(), 0.01))


const LONG := 0.75               # how much room he needs round his middle, lying or going over

## Head over heels he takes up more room than on his feet: away from what stands
## beside him.
func _keeps_off(dt: float) -> void:
	var p := Vector2(pos.x, pos.z)
	var off := Vector2.ZERO
	for i in 8:
		var q := p + Vector2.from_angle(i * TAU / 8.0) * (LONG - 0.3)
		off += walk.resolve(q) - q
	if off.length() < 0.01:
		return
	p = walk.resolve(p + off.normalized() * minf(off.length() * 0.5, 2.6 * dt))
	pos.x = p.x
	pos.z = p.y


## Running along something he keeps his arms and boots clear of it.
func _elbow_room(dt: float) -> void:
	if not stops or vel.length() < 0.5:
		return
	var most := minf(vel.length() * 0.45, 1.3) * dt
	var p := Vector2(pos.x, pos.z)
	var side := Vector2(vel.z, -vel.x).normalized()
	var off := 0.0
	for s: float in [-1.0, 1.0]:
		var q := p + side * s * 0.17
		off += (walk.resolve(q) - q).dot(side)
	if absf(off) > 0.005:
		p = walk.resolve(p + side * clampf(off, -most, most))
		pos.x = p.x
		pos.z = p.y


## Turn towards a heading like a body does, and no faster.
func _swing(to: float, w: float, most: float, dt: float) -> void:
	var off := angle_difference(yaw, to)
	_yaw_v += (off * w * w - 2.0 * w * _yaw_v) * dt
	_yaw_v = clampf(_yaw_v, -most, most)
	yaw += _yaw_v * dt


## From now on the rig faces `to`, and his body doesn't notice: it is turned
## back by as much, and gets there with the next change of clip.
func face(to: float) -> void:
	var by := angle_difference(yaw, to)
	yaw += by
	_yaw_v = 0.0
	var b := rig.body
	if b == null or b._eased.is_empty() or absf(by) < 0.001:
		return
	var sk := rig._sk
	var up := rig._to_model.basis.orthonormalized()
	var q := (up.inverse() * Basis(Vector3.UP, -by) * up).get_rotation_quaternion()
	for k in b._eased.size():
		if sk.get_bone_parent(b._eased[k]) == -1:
			b._was1[k] = q * b._was1[k]
			b._was2[k] = q * b._was2[k]
	# (his hips are a little before his middle)
	var mid := rig._to_model.affine_inverse() * Vector3.ZERO
	b._hips1 = mid + Basis(q) * (b._hips1 - mid)
	b._hips2 = mid + Basis(q) * (b._hips2 - mid)


## Which way his hips face in the world (radians).
func hips_yaw() -> float:
	var sk := rig._sk
	var i: int = rig._bone.pelvis
	var up := rig._to_model.basis.orthonormalized()
	var turn := sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	var f := up * (turn * (up.inverse() * Vector3.BACK))
	return yaw + atan2(f.x, f.z)


# ---------------------------------------------------------------- on his feet

func _free(dt: float) -> void:
	var w := want.limit_length(1.0)
	if _round > 0.0:
		_round -= dt
		var past := (pos - (_corner.mid as Vector3)).dot(_corner.along) - float(_corner.far)
		if past > 0.3 or w.dot(_corner.into) < 0.35 * w.length() or w.length() < 0.2:
			_round = 0.0
		else:
			w = ((_corner.along as Vector3) + w * smoothstep(-0.7, 0.3, past) * 1.2).normalized() * w.length()
	var to := _free_way(w * top, dt) if w.length() > 0.1 else Vector3.ZERO
	var goes := to != Vector3.ZERO
	var rate := (19.0 if free_for > 0.25 else 26.0) if goes else 15.0
	# (turning round costs him a moment)
	var was := vel
	vel = vel.move_toward(to, rate * dt)
	_brakes(to)
	_move(dt)
	if free_for >= 0.4:
		_elbow_room(dt)
	var v := vel.length()
	if w.length() > 0.1:
		# (along what he is up against, he goes the way it lets him)
		var on := (vel if v > 0.5 else to) if _on < 0.75 and goes else w
		_swing(atan2(on.x, on.z), 12.0, 9.5, dt)
	else:
		_swing(yaw, 12.0, 9.5, dt)
	var fore := Vector3(sin(yaw), 0, cos(yaw))
	_still = 0.0 if goes else _still + dt
	if _still > 0.0 and _still < 0.09 and _runs and v > 1.5:
		pass          # (a finger off the key for a moment is no stop)
	elif goes:
		# (what he is off to, not what he does yet: no walk for a tenth of a second)
		var pace := maxf(v, minf(to.length(), v + 1.5))
		if pace > 2.6 - (0.3 if _runs else 0.0):
			_runs = true
			_play("act/run", clampf(v / RUN_CLIP, 0.7, 1.35), 0.2)
		else:
			_runs = false
			_play("act/walk", clampf(v / WALK_CLIP, 0.5, 1.6), 0.22)
	else:
		# He comes to a stop: the last steps are his own, to where he'll stand.
		_runs = false
		_play("melee/haunches" if low_idle else "gest/idle_neutral", 1.0, 0.36)
		if v > 0.15:
			_stands(pos + vel.normalized() * v * v / (2.0 * rate), yaw)
	var acc := (vel - was) / dt
	# (into it; hardly at all while he is still turned the other way)
	sway.tip_to = fore * (0.17 * clampf(v / RUN, 0.0, 1.0)) + (acc * 0.012).limit_length(0.16) * lerpf(0.3, 1.0, smoothstep(-0.5, 0.5, fore.dot(acc.normalized())))
	sway.crouch_to = 0.0 if v > 0.5 or low_idle else (0.1 if threat else 0.03)


## The way he wants to go (metres a second), as far as what stands before him
## lets him: he slows down for it, goes along it, or stands there, and doesn't
## walk on the spot with his boots in it.
func _free_way(to: Vector3, dt: float) -> Vector3:
	_on = 1.0
	if not stops:
		_wall = 0.0
		_held = false
		return to
	_fresh_off = false
	var v := _short_of(Vector2(to.x, to.z), 11.0)
	_on = v.length() / to.length()
	_wall = clampf(_wall + (dt if _on < 0.4 else -dt), 0.0, 0.25) if _on < 0.75 and not _fresh_off else 0.0
	# (once he stands he doesn't set off again for every small turn of the hand)
	_held = _wall > 0.06 or _held and _wall > 0.0
	return Vector3.ZERO if _held else Vector3(v.x, 0.0, v.y)


## As much of a speed as lets him stop, braking that hard, before what stands in
## the way of it.
func _short_of(v: Vector2, hard: float) -> Vector2:
	var p := Vector2(pos.x, pos.z)
	var way := v.normalized()
	for i in range(1, 11):
		var q := p + way * i * 0.1
		var off := walk.resolve(q) - q
		var n := off.normalized()
		if off.length() < 0.02 or way.dot(n) > -0.1:
			continue
		_fresh_off = free_for < 0.4 and way.dot(n) > -0.8      # (coming out from behind something he starts close to it)
		var left := maxf(i * 0.1 * -way.dot(n) - off.length() - AHEAD, 0.0)
		return v + n * maxf(-v.dot(n) - sqrt(2.0 * hard * left), 0.0)
	return v


## What he still has of a run that was meant for somewhere else doesn't carry
## him into something.
func _brakes(to: Vector3) -> void:
	if not stops or vel.length() < 0.5 or vel.distance_to(to) < 0.5:
		return
	var v := _short_of(Vector2(vel.x, vel.z), 30.0)
	vel = Vector3(v.x, vel.y, v.y)


func _play(clip: String, pace := 1.0, blend := 0.2) -> void:
	var was := rig.playing()
	if was == clip or not _walks(clip) or rig.body == null or rig.body.boots == null:
		rig.drive(clip, pace, blend)
		return
	# (from one gait to the next on the same boot; from where he stood the one
	# that is behind goes first)
	var way := vel if vel.length() > 0.3 else want
	rig.drive_to(clip, rig.body.boots.goes_on(was, rig.clip_phase(), clip, way, not _walks(was)), pace, blend)


## Is it a clip in which he puts one boot before the other?
static func _walks(clip: String) -> bool:
	var c := clip.get_file()
	return c.begins_with("run") or c.begins_with("walk")


# ---------------------------------------------------------------- behind something

## Go and press yourself against it. s: from VetDashCover.slot().
func take(s: Dictionary) -> void:
	slot = s
	cover = s.cover
	u = s.u
	_turn_clip = false
	_go(TAKE)


func _in_yaw() -> float:
	var o: Vector3 = slot.out
	return atan2(-o.x, -o.z)


func _take(dt: float) -> void:
	if cover == null or not cover.stands:
		leave(Vector3.ZERO)
		return
	var far := _comes_to(dt)
	if far < 0.0:
		return
	var fore := Vector3(sin(yaw), 0, cos(yaw))
	if not _turn_clip:
		if far > 0.95 and (t < 1.2 or _end != 0.0):
			_swing(atan2(_to_go.x, _to_go.z), 14.0, 12.0, dt)
			_play("act/run", clampf(vel.length() / RUN_CLIP, 0.7, 1.3), 0.16)
			sway.tip_to = fore * 0.15
			return
		_turn_clip = true
		_side = -1.0
		var into: Vector3 = -(slot.out as Vector3)
		if fore.dot(into) > 0.1:
			# Up to it, round, and back against it: his own steps do that.
			face(_in_yaw())
			_seen = {"clip": "act/to_cover2" if cover.low else "act/to_cover", "at": 0.3}
		else:
			face(_in_yaw())
			_seen = {}
		_set_rig()
	sway.tip_to = Vector3.ZERO
	var on := t
	if not _seen.is_empty():
		_seen.at += dt * 1.75
		if float(_seen.at) < (1.2 if cover.low else 1.08):
			rig.drive_to(_seen.clip, _seen.at, 1.75, 0.16)
		else:
			_seen = {}
	if _seen.is_empty():
		_hold(0.42)
		if far > 0.03:
			_stands(slot.pos, _in_yaw())
	if far < 0.05 and vel.length() < 0.3 and _seen.is_empty() or on > 1.5 and (far < 0.5 or not stops):
		_go(COVER)
		_seen = {}


## On his way there, round the end of it if that is between. How far it still
## is, or -1: he can't get there, and lets it be.
func _comes_to(dt: float) -> float:
	_to_go = slot.pos - pos
	_to_go.y = 0.0
	var far := _to_go.length()
	var round: Variant = _way_round()
	if round != null and t < (1.6 if _end == 0.0 else 3.6):
		# It is in the way: round its corner first.
		_to_go = (round as Vector3) - pos
		_to_go.y = 0.0
		far += 1.0
		vel = vel.move_toward(_to_go.normalized() * RUN, 30.0 * dt)
	else:
		var w := 8.6
		vel += (_to_go * w * w - vel * 2.0 * w).limit_length(36.0) * dt
		vel = vel.limit_length(RUN * 1.06)
	_move(dt)
	if round != null:
		_elbow_room(dt)
	_no_go = _no_go + dt if far > 0.4 and vel.length() < 0.6 and t > 0.1 else 0.0
	if stops and (_no_go > 0.2 or t > 4.0):
		# (no way past there: round the other end)
		if _end != 0.0 or t > 4.0:
			leave(Vector3.ZERO)
			return -1.0
		_end = -_goes_by
		_no_go = 0.0
	return far


## The corner he has to go round to get behind it, or null.
func _way_round() -> Variant:
	var mid: Vector3 = slot.mid
	var out: Vector3 = slot.out
	var along: Vector3 = slot.along
	var o := (pos - mid).dot(out)
	if o > 0.22:
		return null
	var a := (pos - mid).dot(along)
	var half := float(slot.half) + cover.margin
	var s := signf(a) if absf(a) > 0.12 else (signf(vel.dot(along)) if absf(vel.dot(along)) > 0.3 else 1.0)
	var other := _end != 0.0
	if other:
		s = _end
	elif not _gets_by(s) and _gets_by(-s):
		s = -s                    # (something else stands right beside it there)
		other = true
	_goes_by = s
	if other and a * s < half + 0.25:
		# (behind it, along to that end)
		var deep := (mid - cover.at).dot(out) * 2.0
		if o < -(deep + 0.2):
			return mid + along * s * (half + 0.5) - out * (deep + 0.45)
		return mid + along * signf(a) * (half + 0.42) - out * (deep + 0.6)
	if absf(a) < half + 0.33:
		return mid + along * s * (half + 0.5) + out * minf(o + 0.12, 0.3)
	return mid + along * s * (half + 0.36) + out * 0.5


## Is there a way past that end of it (-1 or 1 along the slot)?
func _gets_by(s: float) -> bool:
	var c: Vector3 = (slot.mid as Vector3) + (slot.along as Vector3) * s * (float(slot.half) + cover.margin + 0.42)
	for k: float in [0.25, -0.35, -0.8]:
		var p := c + (slot.out as Vector3) * k
		if walk.resolve(Vector2(p.x, p.z)).distance_to(Vector2(p.x, p.z)) >= 0.12:
			return false
	return true


## How far his middle is from what he is behind.
func room_for(low: bool) -> float:
	return GAP if low else STANDS


## May he go on along it, or does something else stand there?
func _room(at: float) -> bool:
	return cover.room((slot.mid as Vector3) + (slot.along as Vector3) * at + (slot.out as Vector3) * room_for(cover.low), walk)


## The way he stands, or sits, against it.
func _hold(blend := 0.26) -> void:
	_play("dash/%s_%s" % ["low" if cover.low else "wall", "l" if _side < 0.0 else "r"], 1.0, blend)


func _cover(dt: float) -> void:
	if cover == null or not cover.stands:
		leave(Vector3.ZERO)
		return
	var out: Vector3 = slot.out
	var along: Vector3 = slot.along
	var a := want.dot(along)
	var o := want.dot(out)
	# Away from it.
	_away = _away + dt if o > 0.45 and o > absf(a) * 0.55 else 0.0
	if _away > (0.3 if threat else 0.06):
		leave(want)
		return
	var half := float(slot.half)
	var go := 0.0
	# Straight at it: he wants past it, so he runs round the corner of it. (The
	# hand that brought him here has to let go first, or hold on for a while.)
	_fresh = _fresh or want.length() < 0.3
	_into = _into + dt if o < -0.5 and absf(a) < -o else 0.0
	if _into > 0.0:
		var side := _open_side()
		if side == 0.0:
			a = 0.0
		elif absf(side) < 1.0:
			a = signf(side)                         # (along to the next piece of it)
		else:
			a = 0.0
			if _into > ((0.7 if threat else 0.08) if _fresh else (INF if threat else 0.8)):
				_corner = {"mid": slot.mid, "along": along * side, "far": half + cover.margin, "into": -out}
				leave(along * side)
				_round = 1.8
				return
	if absf(a) > 0.25:
		go = signf(a) * (ALONG_LOW if cover.low else ALONG) * clampf(absf(a) * 1.3, 0.4, 1.0)
	var at_edge := go != 0.0 and (u * signf(go) >= half - 0.02 or not _room(u + signf(go) * 0.08))
	if at_edge:
		var next := _beside(signf(go))
		if not next.is_empty():
			# (the next piece of the same wall)
			slot = next
			cover = next.cover
			u = next.u
			at_edge = false
	if at_edge:
		go = 0.0
		_edge += dt
		if _edge > (0.75 if threat else 0.24):
			leave(want)
			return
	else:
		_edge = maxf(0.0, _edge - dt * 3.0)
	u = clampf(u + go * dt, -maxf(half, absf(u)), maxf(half, absf(u)))
	# He looks round the edge he is at.
	var near := 0.0
	if half - absf(u) < 0.3 and not threat:
		near = signf(u) if half > 0.12 else (signf(a) if absf(a) > 0.2 else 0.0)
	peek = lerpf(peek, near if go == 0.0 else 0.0, 1.0 - exp(-6.0 * dt))
	var to: Vector3 = (slot.mid as Vector3) + along * (u + peek * 0.1) + out * room_for(cover.low)
	to.y = 0.0
	var here := Vector3(pos.x, 0, pos.z)
	var w := 14.0
	vel += ((to - here) * w * w - vel * 2.0 * w).limit_length(40.0) * dt
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	_against(go, dt)


## The way he is behind it, going along it (`go`: which way) or not.
func _against(go: float, dt: float) -> void:
	var along: Vector3 = slot.along
	_swing(_in_yaw(), 14.0, 12.0, dt)
	sway.tip_to = along * peek * 0.24
	sway.crouch_to = 0.12 if threat else 0.0
	if go != 0.0:
		var x := Vector3(cos(yaw), 0, -sin(yaw))       # (the rig's own +x)
		_side = signf(x.dot(along) * go)
		var pace := absf(vel.dot(along))
		if cover.low:
			_play("act/sneak_left" if _side < 0.0 else "act/sneak_right", clampf(pace / 1.05, 0.5, 1.6), 0.2)
		else:
			_play("act/cover_left" if _side < 0.0 else "act/cover_right", clampf(pace / 1.13, 0.5, 1.7), 0.2)
	else:
		_hold()


## Which end of it he can get round, the nearer one first: -1 or 1 along the
## slot; half of that where only the next piece of it begins there; 0 neither.
func _open_side() -> float:
	var near := 1.0 if u >= 0.0 else -1.0
	if absf(u) < 0.1:
		near = signf(eye_right.dot(slot.along)) if absf(eye_right.dot(slot.along)) > 0.3 else 1.0
	var next := 0.0
	for s: float in [near, -near]:
		if _gets_by(s):
			return s
		if next == 0.0 and not _beside(s).is_empty():
			next = s * 0.5
	return next


## Is he on his way round the thing he was behind?
func rounding() -> bool:
	return mode == FREE and _round > 0.0


## The piece of the same wall that begins where this one ends.
func _beside(way: float) -> Dictionary:
	var along: Vector3 = slot.along
	var p := pos + along * way * 0.55
	for c: VetDashCover in place.get("covers"):
		if c == cover or not c.stands or c.kind != cover.kind or c.at.distance_to(cover.at) > cover.size.z + 0.4:
			continue
		for f in c.faces():
			if (f[1] as Vector3).dot(slot.out) > 0.95:
				var half := maxf(0.0, float(f[3]) - c.margin)
				var at := (pos - (f[0] as Vector3)).dot(f[2])
				if absf(at) > float(f[3]) + 0.45 or (c.at - cover.at).dot(along) * way < 0.0:
					continue
				var v := clampf((p - (f[0] as Vector3)).dot(f[2]), -half, half)
				return {"cover": c, "out": f[1], "along": f[2], "u": at, "half": half, "mid": f[0], "safe": true, "pos": (f[0] as Vector3) + (f[2] as Vector3) * v + (f[1] as Vector3) * room_for(c.low)}
	return {}


## Out of it. to: where he is off to (0 = only up).
func leave(to: Vector3) -> void:
	peek = 0.0
	free_for = 0.0
	_loose = true
	var h := hips_yaw()
	face(atan2(to.x, to.z) if to.length() > 0.2 else h)
	vel = vel * 0.5 + to.limit_length(1.0) * 0.6
	cover = null
	slot = {}
	sway.crouch_to = 0.0
	_go(FREE)
	_play("act/run" if to.length() > 0.2 else "gest/idle_neutral", 1.0, 0.2 if to.length() > 0.2 else 0.32)
	_set_rig()


# ---------------------------------------------------------------- hit

## The bolt has him. s: the place he ends up in, rolling ({} = nowhere).
func thrown(from: Vector3, s: Dictionary) -> void:
	hits += 1
	_loose = true
	hurt_from = from
	_roll_to = s
	cover = null
	var push := pos - from
	push.y = 0.0
	push = push.normalized()
	var go := push
	if not s.is_empty():
		var back: Vector3 = s.pos - pos
		back.y = 0.0
		go = (push * 0.35 + back.normalized()).normalized()
	face(atan2(-go.x, -go.z))
	vel = go * 4.6
	peek = 0.0
	sway.crouch_to = 0.0
	sway.tip_to = Vector3.ZERO
	if rig.body != null:
		rig.body.rock(Vector3(push.x, 0, push.z), 1.2)
	_go(THROWN)
	_play("rescue/knocked_back", 1.0, 0.14)
	_set_rig()


const FLY := 0.52                # seconds off his feet

func _thrown(dt: float) -> void:
	if mode == THROWN:
		vel = vel.move_toward(Vector3.ZERO, 5.0 * dt)
		_move(dt)
		_keeps_off(dt)
		_play("rescue/knocked_back", 1.0, 0.12)
		if t > FLY:
			if _roll_to.is_empty():
				vel = vel.move_toward(Vector3.ZERO, 14.0 * dt)
				return
			var to: Vector3 = _roll_to.pos - pos
			to.y = 0.0
			_roll_secs = clampf(to.length() / 4.4, 0.8, 1.5)
			_roll_from = pos
			face(atan2(to.x, to.z))
			_go(ROLL)
			rig.drive_to("act/roll", 0.16, 0.98 / _roll_secs, 0.24)
			_set_rig()
		return
	var to: Vector3 = _roll_to.pos - pos
	to.y = 0.0
	var left := maxf(_roll_secs - t, 0.05)
	var far := to.length()
	# (round the end of it, not into it)
	var had := cover
	slot = _roll_to
	cover = _roll_to.cover
	var round: Variant = _way_round()
	cover = had
	if round != null:
		to = (round as Vector3) - pos
		to.y = 0.0
	vel = vel.lerp(to.normalized() * minf(far / left * 1.15, 7.0), 1.0 - exp(-9.0 * dt))
	_move(dt)
	if far > 0.8:
		_keeps_off(dt)
	_swing(atan2(to.x, to.z), 10.0, 8.0, dt) if to.length() > 0.5 else _swing(yaw, 10.0, 8.0, dt)
	rig.drive_to("act/roll", 0.16 + t / _roll_secs * 0.98, 0.98 / _roll_secs, 0.2)
	if t >= _roll_secs * 0.92 or far < 0.3:
		if (_roll_to.cover as VetDashCover).stands:
			take(_roll_to)
			_side = -1.0
		else:
			leave(Vector3.ZERO)


# ---------------------------------------------------------------- down, hands over his head

func duck(at: Vector3) -> void:
	hurt_from = at
	_loose = false
	vel = Vector3.ZERO
	cover = null
	_go(DUCK)


func _duck(dt: float) -> void:
	vel = vel.move_toward(Vector3.ZERO, 20.0 * dt)
	_move(dt)
	sway.tip_to = Vector3(sin(yaw), 0, cos(yaw)) * 0.5 * smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(1.0, 1.5, t))
	_play("melee/haunches", 1.0, 0.12)
	var b := rig.body
	if b != null:
		var w := smoothstep(0.02, 0.2, t) * (1.0 - smoothstep(0.95, 1.4, t))
		var head := rig.bone_pos("head")
		var fore := Vector3(sin(yaw), 0, cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		for s in ["l", "r"]:
			var k := 1.0 if s == "l" else -1.0
			b.hands[s] = [head + right * 0.13 * k + Vector3.UP * 0.16 - fore * 0.04, w, 0.0, {"fingers": (-fore + Vector3.UP * 0.3 - right * k * 0.4).normalized(), "palm": (Vector3.DOWN - right * k * 0.4).normalized(), "elbow": rig.global_basis.inverse() * (right * k + fore * 0.8).normalized(), "grip": 0.25}]
	if t > 1.45 or t > 1.0 and want.length() > 0.3:
		_loose = true
		sway.tip_to = Vector3.ZERO
		_go(FREE)


# ---------------------------------------------------------------- the trolley

## He takes hold of its bar, the thing between himself and the street.
func hold_on(n: Node3D, c: VetDashCover) -> void:
	trolley = n
	cover = c
	var z := n.global_transform.basis.z.normalized()
	slot = {"cover": c, "out": -z, "along": Vector3(z.z, 0, -z.x), "pos": n.position - z * PULL_FAR, "half": 0.0, "u": 0.0, "mid": n.position - z * 0.53, "safe": true}
	_yaw_v = 0.0
	_loose = false
	_at_it = false
	_grab = 0.0
	_go(PUSH)


## Where he has to stand to take it.
static func behind(n: Node3D) -> Vector3:
	return n.position - n.transform.basis.z.normalized() * PULL_FAR


var _at_it := false              # he stands where he can push it
var _grab := 0.0                 # how much of his hands is on its bar

func _push(dt: float) -> void:
	var z := trolley.transform.basis.z.normalized()
	var stand := behind(trolley)
	if not _at_it:
		# Up to it, and down behind it.
		var to := stand - pos
		to.y = 0.0
		var w := 7.5
		vel += (to * w * w - vel * 2.0 * w).limit_length(22.0) * dt
		pos += vel * dt
		_grab = 0.0
		_at_it = to.length() < 0.12 and vel.length() < 0.8 and absf(angle_difference(yaw, trolley.rotation.y)) < 0.5
		if to.length() > 0.45:
			_play("walk_crouching_forward", clampf(vel.length() / 2.13, 0.5, 1.4), 0.3)
		else:
			_play("idle_crouching", 1.0, 0.4)
			_stands(stand, trolley.rotation.y)
	else:
		var back := clampf(want.dot(-z), -0.6, 1.0)
		var aside := want.dot(Vector3(z.z, 0, -z.x))
		var goal := -z * back * TROLLEY + Vector3(z.z, 0, -z.x) * aside * 0.6
		if want.length() < 0.15:
			goal = Vector3.ZERO
		vel = vel.lerp(goal, 1.0 - exp(-5.0 * dt))
		var keep := pos
		_move(dt)
		var by := pos - keep
		by.y = 0.0
		trolley.position += by
		# (it is his rudder too)
		var turn := clampf(aside * 0.22, -0.22, 0.22)
		var is_yaw := trolley.rotation.y
		trolley.rotation.y = lerp_angle(is_yaw, turn, 1.0 - exp(-3.0 * dt))
		pos = pos.lerp(Vector3(stand.x + by.x, pos.y, stand.z + by.z), 1.0 - exp(-12.0 * dt))
		solids.shift("trolley", trolley.position, trolley.rotation.y)
		solids.plan(place.boxes)
		cover.at = trolley.position
		cover.yaw = trolley.rotation.y
		var v := vel.dot(-z)
		if absf(v) > 0.18:
			_play("walk_crouching_backward" if v > 0.0 else "walk_crouching_forward", clampf(absf(v) / 2.13, 0.45, 1.3), 0.25)
		else:
			_play("idle_crouching", 1.0, 0.3)
	_swing(trolley.rotation.y, 9.0, 5.5, dt)
	sway.tip_to = -z * 0.1 * clampf(vel.length() / TROLLEY, 0.0, 1.0)
	_grab = move_toward(_grab, 1.0 if _at_it else 0.0, dt * 2.6)
	_hands_on(smoothstep(0.0, 1.0, _grab))
	if _at_it and rig.body != null and rig.body.boots is Footing:
		(rig.body.boots as Footing).shut = [trolley.position - z * 0.55, -z]


## Both hands on its bar.
func _hands_on(w: float) -> void:
	var b := rig.body
	if b == null:
		return
	for s in ["l", "r"]:
		var k := 1.0 if s == "l" else -1.0
		var bar := trolley.global_transform * Vector3(0.21 * k, 1.035, -0.74)
		var z := trolley.global_transform.basis.z.normalized()
		var x := trolley.global_transform.basis.x.normalized()
		b.hands[s] = [bar, w, 0.0, {"fingers": (z + Vector3.DOWN * 0.25).normalized(), "palm": Vector3.DOWN, "elbow": rig.global_basis.inverse() * (x * k * 0.8 + Vector3.DOWN).normalized(), "grip": 0.85}]


func let_go() -> void:
	trolley = null
	leave(Vector3.ZERO)


# ---------------------------------------------------------------- the doors of the lift

var _seam := Vector3.ZERO
var _seam_in := Vector3.FORWARD
var _pull_t := 0.0               # seconds since he faces them
var pull := 0.0                  ## how hard he is at it, 0 to 1
var gap := 0.0                   ## how far each door has moved

## Fingers in the seam between the two doors. at: the seam at the height of his
## hands; into: the way through them.
func take_doors(at: Vector3, into: Vector3) -> void:
	_seam = at
	_seam_in = into
	cover = null
	trolley = null
	_loose = true
	_pull_t = 0.0
	_yaw_v = 0.0
	_go(PULL)


## Has he got his fingers in between them?
func pulls() -> bool:
	return mode == PULL and _pull_t > 0.6


func _pull(dt: float) -> void:
	var stand := _seam - _seam_in * 0.58
	var to := stand - pos
	to.y = 0.0
	vel = to * 8.0
	pos += vel.limit_length(3.0) * dt
	# Round to the doors first, on his feet, one boot after the other.
	_swing(atan2(_seam_in.x, _seam_in.z), 6.5, 3.6, dt)
	var off := absf(angle_difference(yaw, atan2(_seam_in.x, _seam_in.z)))
	if _pull_t <= 0.0 and off > 0.5:
		_play("gest/idle_neutral", 1.0, 0.32)
		sway.crouch_to = 0.3
		sway.tip_to = Vector3.ZERO
		return
	_pull_t += dt
	sway.crouch_to = 0.0
	_play("idle_crouching", 1.0, 0.4)
	var heave := pull * (0.6 + 0.4 * sin(t * 5.2)) * smoothstep(0.4, 1.0, _pull_t)
	sway.tip_to = -_seam_in * 0.22 * heave
	var side := Vector3(-_seam_in.z, 0, _seam_in.x)
	var b := rig.body
	if b == null:
		return
	var w := smoothstep(0.1, 0.6, _pull_t)
	if _loose or w <= 0.0:
		return
	for s in ["l", "r"]:
		# (his left is at -x when he looks along -z)
		var left := Vector3(cos(yaw), 0, -sin(yaw)) * (1.0 if s == "l" else -1.0)
		var at := _seam + left * (0.035 + gap) + Vector3.UP * (0.04 if s == "l" else -0.14)
		b.hands[s] = [at, w, 0.0, {"fingers": (_seam_in + Vector3.UP * 0.2).normalized(), "palm": left, "elbow": rig.global_basis.inverse() * (left + Vector3.DOWN * 0.3).normalized(), "grip": 0.4}]


# ================================================================ sounds and what others ask

func _boots_sound() -> void:
	if not mode in [FREE, TAKE, COVER, PUSH] or speed < 0.7:
		return
	var h := int(rig.clip_phase() * 2.0 + 0.15)
	if h != _half:
		_half = h
		steps += 1
		if on_step.is_valid():
			on_step.call(pos, speed)


## Is he where the rifle can't have him?
func hidden() -> bool:
	return mode == COVER or mode == PUSH and t > 0.3 or mode == TAKE and slot.has("pos") and (slot.pos as Vector3).distance_to(Vector3(pos.x, (slot.pos as Vector3).y, pos.z)) < 0.55


## Where the rifle points: his chest.
func chest() -> Vector3:
	match mode:
		COVER, TAKE:
			return pos + Vector3.UP * (0.5 if cover != null and cover.low else 1.1)
		PUSH, PULL:
			return pos + Vector3.UP * 0.62
		THROWN, ROLL, DUCK, DEAD:
			return pos + Vector3.UP * 0.4
	return pos + Vector3.UP * 1.1


## How high the camera keeps its eye on him.
func tall() -> float:
	match mode:
		COVER, TAKE:
			return 1.16 if cover != null and cover.low else 1.5
		PUSH, PULL:
			return 1.3
		THROWN, ROLL:
			return 0.95
		DUCK:
			return 1.1
		DEAD:
			return lerpf(1.45, 0.75, smoothstep(0.0, 0.7, t))
	return 1.52


# ================================================================ his back and what hangs on him

## Leans his back (into a run, out of a corner), breathes, and swings the
## second respirator on its strap. After the BodyLayer, before he is drawn.
class Sway extends SkeletonModifier3D:
	var man: VetDashMan
	var tip_to := Vector3.ZERO       ## which way and how far he leans (world, radians)
	var crouch_to := 0.0             ## how far he pulls his head in
	var tip := Vector3.ZERO
	var tip_v := Vector3.ZERO
	var crouch := 0.0
	var breath := 0.35               ## how hard he breathes, 0 to 1: up when he runs, down slowly
	var _t := 0.0
	var _gaze := Vector2.ZERO        # where his head is turned, from his chest: round, up (radians)
	var _gaze_v := Vector2.ZERO
	var _gaze_to := Vector2.ZERO
	var _gaze_w := 0.0               # ... and how much of that is his own doing
	var _behind := false
	var _back := []
	var _neck := -1
	var _head := -1
	var _pelvis := -1
	var _chest := -1
	var pack: Node3D                 # the respirator on the strap
	var strap: MeshInstance3D
	var _swing := Vector3.ZERO       # how far it is from where it hangs
	var _swing_v := Vector3.ZERO
	var _hung := Vector3.INF
	var _drop := 0.36
	const FLAT := 0.145              # how high its middle is when it lies on the ground
	var _aside := Vector3.ZERO       # to which side of him it comes to lie
	var bar: Node3D                  # its handle, and how much of his left hand is on it
	var holds := 0.0
	var holds_to := 0.0

	func setup(r: TrooperRig) -> void:
		var sk := get_parent() as Skeleton3D
		for e in [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35]]:
			_back.append([sk.find_bone(VB + String(e[0])), float(e[1])])
		_neck = sk.find_bone(VB + "Neck1")
		_head = sk.find_bone(VB + "Head1")
		_pelvis = sk.find_bone(VB + "Pelvis")
		_chest = sk.find_bone(VB + "Spine2")

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		var dt := minf(delta, 0.05)
		if sk == null or man == null or dt <= 0.0:
			return
		_t += dt
		if man.mode == DEAD:
			return
		var w := 11.0
		tip_v += ((tip_to - tip) * w * w - tip_v * 2.0 * w) * dt
		tip += tip_v * dt
		crouch = lerpf(crouch, crouch_to, 1.0 - exp(-7.0 * dt))
		breath = lerpf(breath, 1.0 if man.speed > 2.5 else 0.35, 1.0 - exp(-(0.5 if man.speed > 2.5 else 0.12) * dt))
		var sb := sk.global_transform.basis.orthonormalized()
		var inv := sb.inverse()
		var air := sin(_t * lerpf(2.0, 5.4, breath)) * (0.012 + 0.026 * breath)
		var fore := sb * _facing(sk, _pelvis)
		fore.y = 0.0
		var lean := tip + fore.limit_length(1.0) * crouch
		var k := lean.length()
		if k > 0.002:
			var ax := (inv * Vector3.UP.cross(lean / k)).normalized()
			for e in _back:
				BodyLayer._turn(sk, e[0], Quaternion(ax, k * float(e[1])))
			# His head stays up over most of it.
			BodyLayer._turn(sk, _neck, Quaternion(ax, -k * 0.35))
			BodyLayer._turn(sk, _head, Quaternion(ax, -k * 0.35))
		# (his chest comes up, and his head gives it back)
		var f := _facing(sk, _chest)
		var side := (inv * Vector3.UP.cross(sb * f)).normalized()
		BodyLayer._turn(sk, _back[1][0], Quaternion(side, -air))
		BodyLayer._turn(sk, _neck, Quaternion(side, air * 0.8))
		_watch(sk, sb, dt)
		_holds_on()
		if pack != null:
			_hang(sk, dt)
			_hold_bar(dt)

	## His hands stay on what they are on, however his back leans.
	func _holds_on() -> void:
		var b := man.rig.body
		if b == null:
			return
		for s: String in b.hands:
			var h: Array = b.hands[s]
			if h.size() == 4 and float(h[1]) > 0.001:
				var how: Dictionary = h[3]
				man.rig.lay_hand(s, h[0], how.fingers, how.palm, how.get("elbow", Vector3.ZERO), float(how.get("grip", 0.3)), -1.0, TrooperRig.ease(float(h[1])))

	## His head goes after what he watches. All of it is measured from his chest,
	## so it can't turn further than a neck does, and it has a weight: it sets
	## off and stops softly. What is right behind him he leaves alone, and does
	## not look for over one shoulder and then the other.
	func _watch(sk: Skeleton3D, sb: Basis, dt: float) -> void:
		var c := sb * _facing(sk, _chest)
		var level := Vector2(c.x, c.z).length()
		var on := man.look != null and not man.mode in [THROWN, ROLL, DUCK]
		var cy := atan2(c.x, c.z)
		var cp := asin(clampf(c.y, -1.0, 1.0))
		if on:
			var d: Vector3 = ((man.look as Vector3) - sk.global_transform * sk.get_bone_global_pose(_head).origin).normalized()
			var y := angle_difference(cy, atan2(d.x, d.z))
			_behind = absf(y) > (1.8 if _behind else 2.3)
			if not _behind:
				if absf(y) > 1.75 and absf(_gaze_to.x) > 0.4:
					y = absf(y) * signf(_gaze_to.x)
				_gaze_to = Vector2(clampf(y, -1.12, 1.12), clampf(asin(clampf(d.y, -1.0, 1.0)), maxf(-0.6, cp - 0.7), minf(0.45, cp + 0.66)))
		var f := sb * _facing(sk, _head)
		var fy := angle_difference(cy, atan2(f.x, f.z))
		var fp := asin(clampf(f.y, -1.0, 1.0))
		if _gaze_w < 0.01:
			_gaze = Vector2(fy, fp)
			_gaze_v = Vector2.ZERO
		_gaze_w = lerpf(_gaze_w, 1.0 if on and not _behind else 0.0, 1.0 - exp(-4.5 * dt))
		var w := 9.0
		_gaze_v += ((_gaze_to - _gaze) * w * w - _gaze_v * 2.0 * w) * dt
		_gaze_v = _gaze_v.limit_length(6.5)
		_gaze += _gaze_v * dt
		var k := TrooperRig.ease(_gaze_w) * smoothstep(0.25, 0.6, level) * smoothstep(0.1, 0.4, Vector2(f.x, f.z).length())
		if k < 0.002:
			return
		var to := cy + _gaze.x
		var inv := sb.inverse()
		var q := Quaternion((inv * Vector3(cos(to), 0.0, -sin(to))).normalized(), -(_gaze.y - fp) * k) * Quaternion((inv * Vector3.UP).normalized(), angle_difference(fy, _gaze.x) * k)
		BodyLayer._turn(sk, _neck, Quaternion.IDENTITY.slerp(q, 0.4))
		BodyLayer._turn(sk, _head, Quaternion.IDENTITY.slerp(q, 0.6))

	## Which way a bone faces (the skeleton's space).
	func _facing(sk: Skeleton3D, i: int) -> Vector3:
		var turn := sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
		return (turn * (man.rig._to_model.basis.orthonormalized().inverse() * Vector3.BACK)).normalized()

	## He falls (Ragdoll lays nothing else on his bones any more): once his pose
	## of the frame is there.
	func falls() -> void:
		if man.mode == DEAD and pack != null:
			_hang(man.rig._sk, clampf(get_process_delta_time(), 0.001, 0.05))

	## The respirator at his hip: it hangs from the strap over his other
	## shoulder, and swings as he goes.
	func _hang(sk: Skeleton3D, dt: float) -> void:
		var g := sk.global_transform
		var hip := g * sk.get_bone_global_pose(_pelvis).origin
		var ch := g * sk.get_bone_global_pose(_chest)
		var f := g.basis.orthonormalized() * _facing(sk, _pelvis)
		var spine := (ch.origin - hip).normalized()
		var left := spine.cross(f).normalized()
		f = left.cross(spine).normalized()
		var on := hip + left * 0.255 + f * 0.01 + spine * 0.09        # where it is hooked on (beside him: behind him his elbow went up to his ears)
		if _hung == Vector3.INF or _hung.distance_to(on) > 1.2:
			_hung = on
			_swing = Vector3.ZERO
			_swing_v = Vector3.ZERO
		var v := (on - _hung) / dt
		_hung = on
		# A weight on a strap: it lags behind and swings through.
		_swing_v += (-_swing * 90.0 - _swing_v * 9.0 - (v - Vector3(man.vel.x, 0, man.vel.z)) * 3.0) * dt
		_swing = (_swing + _swing_v * dt).limit_length(0.12)
		if _swing.dot(left) < -0.02:
			_swing -= left * (_swing.dot(left) + 0.02)       # (his hip is in the way)
		var down := (-spine * 0.55 + Vector3.DOWN * 0.45 + _swing * 2.2).normalized()
		var face := left
		if man.mode == DEAD:
			# It comes down with him, and lies flat on the ground beside his thigh.
			var lies := 1.0 - smoothstep(0.25, 0.75, hip.y - man.pos.y)
			var aside := left if Vector2(left.x, left.z).length() > 0.45 else f
			aside = (aside * Vector3(1, 0, 1)).normalized()
			_aside = aside if _aside == Vector3.ZERO else _aside.lerp(aside, 1.0 - exp(-9.0 * dt)).normalized()
			var legs := (-spine * Vector3(1, 0, 1)).normalized()
			var at := hip + _aside * 0.38
			var free := man.walk.resolve(Vector2(at.x + legs.x * _drop, at.z + legs.z * _drop)) - Vector2(legs.x, legs.z) * _drop
			on = on.lerp(Vector3(free.x, man.pos.y + FLAT, free.y), lies)
			down = down.lerp(legs, lies).normalized()
			face = left.lerp(_aside, lies).normalized()
		var y := -down
		var z := (face - y * face.dot(y)).normalized()
		var hangs := on + down * _drop
		if man.mode == DEAD:
			hangs.y = maxf(hangs.y, man.pos.y + FLAT)
		pack.global_transform = Transform3D(Basis(y.cross(z).normalized() * 0.86, y * 0.86, z * 0.86), hangs)
		# The strap: over his right shoulder, across his chest, and behind him
		# between his back and what is on it.
		var over := ch.origin + spine * 0.285 - left * 0.085
		_lay_strap([on - f * 0.02, hip + spine * 0.2 + left * 0.16 - f * 0.12, ch.origin + spine * 0.1 - left * 0.02 - f * 0.135, over - f * 0.04,
			over + f * 0.07, ch.origin + spine * 0.17 - left * 0.045 + f * 0.205, ch.origin - spine * 0.02 + left * 0.07 + f * 0.222,
			hip + spine * 0.2 + left * 0.185 + f * 0.11, on + f * 0.03], hip, spine)


	const STRAP_WIDE := 0.034
	const STRAP_BITS := 5            ## between one of its places and the next

	## A flat band through these places, its face away from the middle of him.
	func _lay_strap(at: Array, foot: Vector3, up: Vector3) -> void:
		var m := strap.mesh as ImmediateMesh
		m.clear_surfaces()
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in at.size() - 1:
			var a: Vector3 = at[maxi(0, i - 1)]
			var b: Vector3 = at[i]
			var c: Vector3 = at[i + 1]
			var d: Vector3 = at[mini(at.size() - 1, i + 2)]
			for k in STRAP_BITS + (1 if i == at.size() - 2 else 0):
				var u := float(k) / STRAP_BITS
				var p := b.cubic_interpolate(c, a, d, u)
				var along := (b.cubic_interpolate(c, a, d, u + 0.05) - b.cubic_interpolate(c, a, d, u - 0.05)).normalized()
				var o := p - foot
				o = (o - up * o.dot(up) + up * 0.25 * smoothstep(0.40, 0.62, o.dot(up))).normalized()
				var side := along.cross(o).normalized() * STRAP_WIDE * 0.5
				for e: float in [-1.0, 1.0]:
					m.surface_set_normal(side.cross(along).normalized())
					m.surface_add_vertex(p + side * e)
		m.surface_end()


	## His left hand round the handle of the one at his hip, whenever it has nothing
	## else to do, so he holds it and it isn't just stuck to him.
	func _hold_bar(dt: float) -> void:
		var b := man.rig.body
		if b == null or bar == null:
			return
		var others: bool = b.hands.has("l") and float(b.hands.l[1]) > 0.05
		holds = move_toward(holds, 0.0 if others else holds_to, dt * (3.4 if holds_to > holds and not others else 5.0))
		if holds <= 0.001:
			if b.hands.has("l") and b.hands.l.size() == 5:
				b.hands.erase("l")
			return
		if not others:
			# (so that nobody else thinks this hand is free: it is put there below)
			b.hands["l"] = [bar.global_position, 0.02, 0.0, {"fingers": Vector3.DOWN, "palm": Vector3.RIGHT, "grip": 0.8}, "bar"]
		var x := bar.global_transform.basis.orthonormalized()
		var out := x.z                           # (away from him; x.x is behind him)
		# His elbow is out behind him, whichever way the rig faces.
		var elbow := man.rig.global_basis.inverse() * (out * 0.5 - x.y * 0.3 + x.x * 0.8)
		man.rig.lay_hand("l", bar.global_position, (-x.y + out * 0.25).normalized(), (-out - x.y * 0.2).normalized(), elbow, 0.92, -1.0, TrooperRig.ease(holds))


## His boots (Boots), told about the moves that only he makes: what is on the
## ground stays there when he goes sideways along a wall, turns his back to it,
## crouches or gets up. And his knees: they bend the way his hips and that boot
## point (the rig may face the wall he has his back to), and only one way.
class Footing extends Boots:
	const STEPS := ["act/sneak_left", "act/sneak_right", "act/cover_left", "act/cover_right", "act/to_cover", "act/to_cover2"]
	const SIDE := 8.0                ## degrees out to the side a knee gives, at most
	const LEAST := 3.0               ## ... and how much it stays bent
	const UPWARD := 0.78             ## radians his foot bends up from how it stands, and down
	const DOWNWARD := 0.85
	const TWIST := 0.6              ## radians a boot is left behind when he turns
	const PAD := 0.125                 ## metres the middle of his knee is off the ground when he is down on it

	var bend := 0.0                  ## how far he gets down on his knees, standing (metres)
	var tread := Callable()          ## how high it is under a boot at (x, z)
	var shut := []                   ## [a place, the way out from it]: neither boot goes past there
	var beside := []                 ## what stands close by (VetDashMan._close_by): no boot goes into it
	var _kept := {}                  # foot -> how far it is held out of that
	var _over := {}                  # foot -> how far what is under it is over the ground he goes on (kerbs, steps)
	var _up := 0.0                   # how far his hips are up for the knee he is on
	var _hips := -1
	var _front := Vector3.BACK       # which way he faces at rest (the skeleton's space)
	var _runs_with := {}             # foot -> its step goes after a clip that walks
	var _slip := {}                  # foot -> how far it is off the way of its step
	var _late := {}                  # foot -> that step was nearly over then
	var _ball := {}                  # foot -> where the ball of a boot on the ground stands (the world)
	var _flat := {}                  # foot -> the angle of shin and foot, standing
	var _sole := {}                  # foot -> its ball, heel and tip on the ground, standing flat (the foot's space)
	var _hinge := {}                 # calf -> {axis, from, to}: how that knee folds (the thigh's space)

	func _init(of: TrooperRig) -> void:
		super(of)
		clears = 0.075
		var sk := of._sk
		_hips = sk.find_bone(VB + "Pelvis")
		_front = of._to_model.basis.orthonormalized().inverse() * Vector3.BACK
		if _leg.is_empty():
			return
		var across := (sk.get_bone_global_rest(_leg.l.thigh).origin - sk.get_bone_global_rest(_leg.r.thigh).origin).normalized()
		for s in _leg:
			var it: One = _leg[s]
			var axis := sk.get_bone_global_rest(it.thigh).basis.orthonormalized().inverse() * across
			var flat := sk.get_bone_global_rest(it.foot)
			var ball := sk.get_bone_global_rest(it.toe).origin
			var up := of._to_model.basis.orthonormalized().inverse() * Vector3.UP
			var fore := ball - flat.origin
			fore = (fore - up * fore.dot(up)).normalized()
			var size := of._to_model.basis.get_scale().y
			var ground := func(q: Vector3, over: float) -> Vector3: return q + up * (over - (of._to_model * q).y) / size
			_sole[it.foot] = [flat.affine_inverse() * (ground.call(ball, 0.0) as Vector3), flat.affine_inverse() * (ground.call(flat.origin - fore * 0.05 / size, 0.0) as Vector3), flat.affine_inverse() * (ground.call(ball + fore * 0.08 / size, 0.03) as Vector3)]
			_flat[it.foot] = (sk.get_bone_global_rest(it.calf).origin - flat.origin).angle_to(ball - flat.origin)
			_hinge[it.calf] = {"axis": axis.normalized(), "from": sk.get_bone_rest(it.calf).origin.normalized(), "to": sk.get_bone_rest(it.foot).origin.normalized()}

	func step(sk: Skeleton3D, dt: float, clip: String, goes: bool, mine: bool, goal = null) -> void:
		brace += bend
		if clip in STEPS:
			goes = true
			mine = true
		elif clip.begins_with("dash/") or clip == "melee/haunches":
			goes = false
			mine = true
		# (out of one move into the next the way his leg was going may take a
		# knee past straight)
		for i in _hinge:
			sk.set_bone_pose_rotation(i, _only_way(_hinge[i], sk.get_bone_pose_rotation(i)))
		# (he runs off from a boot that is still far behind: up with it, now)
		if goes:
			for s in _leg:
				var it: One = _leg[s]
				if it.down and it.step < 0.0 and it.off.length() > 0.33:
					_lift_off(it, {}, s, 1.0)
		if tread.is_valid():
			for s in _leg:
				_look_down(_leg[s], goes, dt)
		super.step(sk, dt, clip, goes, mine, goal)
		_off_his_knees(sk, dt)
		if shut.is_empty():
			_off_things(sk, dt)

	## What is under a boot, or will be in a moment: running up steps or a kerb
	## it is over the edge before it comes down.
	func _look_down(it: One, goes: bool, dt: float) -> void:
		var high := 0.0
		if goes:
			for k: float in [0.0, 0.07]:
				var p := it.clip_toe + it.off + it.v * k
				high = maxf(high, float(tread.call(Vector2(p.x, p.z))) - rig.global_position.y)
		var was: float = _over.get(it.foot, 0.0)
		_over[it.foot] = move_toward(was, minf(high, 0.3), (3.4 if high > was else 1.4) * dt)

	## Down on one knee, the plate on it is on the ground, not in it: his hips
	## come up for it, and his boots stay where they are.
	func _off_his_knees(sk: Skeleton3D, dt: float) -> void:
		if _leg.is_empty():
			return
		var world := sk.global_transform
		var low := INF
		for s in _leg:
			low = minf(low, (world * sk.get_bone_global_pose((_leg[s] as One).calf).origin).y - rig.global_position.y)
		_up = lerpf(_up, clampf(PAD - low, 0.0, 0.1) * on, 1.0 - exp(-18.0 * dt)) if dt > 0.0 else _up
		if _up < 0.002:
			return
		var feet := {}
		for s in _leg:
			feet[s] = sk.get_bone_global_pose((_leg[s] as One).foot)
		var pa := sk.get_bone_parent(_hips)
		var px := sk.get_bone_global_pose(pa) if pa != -1 else Transform3D.IDENTITY
		sk.set_bone_pose_position(_hips, px.affine_inverse() * (sk.get_bone_global_pose(_hips).origin + world.basis.inverse() * Vector3.UP * _up))
		for s in _leg:
			set_foot(sk, _leg[s], feet[s].origin, feet[s].basis.get_rotation_quaternion(), world, rig.global_transform)

	## A boot that swings, or comes down, where something stands stays before it.
	func _off_things(sk: Skeleton3D, dt: float) -> void:
		var world := sk.global_transform
		for s in _leg:
			var it: One = _leg[s]
			var was: Vector3 = _kept.get(it.foot, Vector3.ZERO)
			if beside.is_empty() and was == Vector3.ZERO or not _sole.has(it.foot):
				continue
			var fx := sk.get_bone_global_pose(it.foot)
			var by := Vector3.ZERO
			for p: Vector3 in _sole[it.foot]:
				var at := world * (fx * p)
				for b in beside:
					var out := _out_of(b, Vector2(at.x, at.z))
					if out.length() > Vector2(by.x, by.z).length():
						by = Vector3(out.x, 0.0, out.y)
			by *= on
			# (it is let go gently)
			by = by if by.length() >= was.length() else was.move_toward(by, 0.9 * dt)
			_kept[it.foot] = by
			if by.length() > 0.002:
				set_foot(sk, it, world.affine_inverse() * (world * fx.origin + by), fx.basis.get_rotation_quaternion(), world, rig.global_transform)

	## How far a point that is in it has to go to be out of it, on the side he is.
	static func _out_of(b: Array, p: Vector2) -> Vector2:
		var l: Vector2 = b[0] * p
		var half: Vector2 = (b[1] as Vector2) + Vector2(0.03, 0.03)
		if absf(l.x) >= half.x or absf(l.y) >= half.y:
			return Vector2.ZERO
		var him: Vector2 = b[2]
		var out := Vector2(INF, INF)
		if absf(him.x) > half.x:
			out = Vector2(half.x * signf(him.x) - l.x, 0.0)
		if absf(him.y) > half.y and half.y - l.y * signf(him.y) < out.length():
			out = Vector2(0.0, half.y * signf(him.y) - l.y)
		return Vector2.ZERO if out.x == INF else (b[0] as Transform2D).affine_inverse().basis_xform(out)

	func _only_way(h: Dictionary, q: Quaternion) -> Quaternion:
		var axis: Vector3 = h.axis
		var to := (q * (h.to as Vector3)).normalized()
		var out := axis.dot(to)
		var ahead := ((h.from as Vector3) - axis * axis.dot(h.from)).normalized()
		var bend := rad_to_deg(ahead.signed_angle_to(to - axis * out, axis))
		var side := rad_to_deg(asin(clampf(out, -1.0, 1.0)))
		var left := bend - LEAST
		var b := bend if left >= 6.0 else LEAST + 6.0 * exp(left / 6.0 - 1.0)
		var o := SIDE * tanh(side / SIDE)
		if absf(b - bend) < 0.05 and absf(o - side) < 0.05:
			return q
		var u := deg_to_rad(b)
		var v := deg_to_rad(o)
		var now := (ahead * cos(u) + axis.cross(ahead) * sin(u)) * cos(v) + axis * sin(v)
		return Quaternion(to, now.normalized()) * q

	func _stepping(it: One, dt: float, clip: Vector3, yaw: float, ground: float, k: float, end) -> void:
		var was := it.turn
		var stepped := it.step > 0.0
		super._stepping(it, dt, clip, yaw, ground, k, end)
		var down := stepped and it.step < 0.0
		# (he sets off, or stops, with that boot in the air: it goes on from
		# where it is to its new place)
		if _runs_with.get(it.foot, end == null) != (end == null) and (it.step > 0.0 or down):
			_slip[it.foot] = (it.at + it.v * dt - clip - it.off) * Vector3(1, 0, 1)
			_late[it.foot] = down or it.step > 0.7 and end == null
		_runs_with[it.foot] = end == null
		if _slip.has(it.foot):
			# (all but down already: it comes down there, and takes a new step)
			it.off += (_slip[it.foot] as Vector3) * (1.0 if _late[it.foot] else 1.0 - TrooperRig.ease(it.step))
			if not _late[it.foot]:
				_slip[it.foot] = (_slip[it.foot] as Vector3) * exp(-7.0 * dt)
			if it.step < 0.0 or it.step >= 1.0:
				_slip.erase(it.foot)
		# (never the long way round, and no faster than a foot turns)
		it.turn = clampf(was + clampf(it.turn - was, -16.0 * dt, 16.0 * dt), -TWIST, TWIST)

	func _lift_off(it: One, ends: Dictionary, which: String, k: float) -> void:
		super._lift_off(it, ends, which, k)
		if ends.is_empty():
			it.arc = maxf(it.arc, 0.05) * 1.6      # (he runs: well clear of the ground)

	func _put(sk: Skeleton3D, world: Transform3D, dt: float, goes: bool) -> void:
		for s in _leg:
			var it: One = _leg[s]
			it.turn = clampf(it.turn, -TWIST, TWIST)
			if it.step < 0.0 and it.low < 0.0:
				it.lift = maxf(it.lift, -it.low)      # (not into the floor, however fast he gets up)
			if _over.get(it.foot, 0.0) > 0.0:
				it.lift = maxf(it.lift, float(_over[it.foot]) - it.low)
		super._put(sk, world, dt, goes)

	## None of it under the ground, nor in what he pushes, however his foot is
	## tipped.
	func _clear(it: One, to: Vector3, lies: Quaternion, world: Transform3D) -> Vector3:
		var under := 0.0
		var b := Basis(lies)
		var past := 0.0
		for p: Vector3 in _sole[it.foot]:
			if not shut.is_empty():
				past = maxf(past, ((shut[0] as Vector3) - world * (to + b * p)).dot(shut[1]))
			under = maxf(under, rig.global_position.y + float(_over.get(it.foot, 0.0)) - (world * (to + b * p)).y)
		if under <= 0.0 and past <= 0.0:
			return to
		return world.affine_inverse() * (world * to + Vector3.UP * under + ((shut[1] as Vector3) * past if past > 0.0 else Vector3.ZERO))

	## When his hips turn further than the ankle gives, the boot goes round on
	## the ball of it, which stays where it is.
	func _pivot(sk: Skeleton3D, it: One, to: Vector3, lies: Quaternion, world: Transform3D) -> Vector3:
		var ball := world * (to + Basis(lies) * sk.get_bone_pose_position(it.toe))
		var high := ball.y - rig.global_position.y - it.rest_toe
		if not it.down or high > UP or on < 0.99:
			_ball.erase(it.foot)
			return to
		if _ball.has(it.foot):
			var by: Vector3 = (_ball[it.foot] as Vector3) - ball
			by.y = 0.0
			if by.length() < 0.3:
				it.off += by
				it.at += by
				return world.affine_inverse() * (world * to + by)
		_ball[it.foot] = ball
		return to

	## One leg to its place.
	func _bend(sk: Skeleton3D, it: One, to: Vector3, lies: Quaternion, world: Transform3D) -> void:
		to = _clear(it, _pivot(sk, it, to, lies, world), lies, world)
		var hip := sk.get_bone_global_pose(it.thigh).origin
		var knee := sk.get_bone_global_pose(it.calf).origin
		var ankle := sk.get_bone_global_pose(it.foot).origin
		var a := hip.distance_to(knee)
		var b := knee.distance_to(ankle)
		if a < 0.000001 or b < 0.000001 or to.distance_to(hip) < 0.000001:
			return
		var line := (ankle - hip).normalized()
		var bent := (knee - hip) - line * (knee - hip).dot(line)
		var turn := sk.get_bone_global_pose(_hips).basis.orthonormalized() * sk.get_bone_global_rest(_hips).basis.orthonormalized().inverse()
		var hips := (turn * _front).normalized()
		# Where his knee goes; and when his shin leans further over that boot than
		# an ankle gives, his heel comes up (or its tip, the other way about).
		var toes := sk.get_bone_pose_position(it.toe)
		var way := []
		for i in 3:
			way = _knee(sk, it, hip, to, lies, a, b, hips, bent)
			var shin: Vector3 = (hip + (way[0] as Vector3) * float(way[2])) - (way[1] as Vector3)
			var ahead := Basis(lies) * toes
			var angle := (-shin).angle_to(ahead)
			var by := angle - clampf(angle, float(_flat[it.foot]) - UPWARD, float(_flat[it.foot]) + DOWNWARD)
			var axis := ahead.cross(-shin)
			if absf(by) < 0.01 or axis.length() < 0.0000001 * ahead.length():
				break
			lies = Quaternion(axis.normalized(), by) * lies
			if by < 0.0:
				to += ahead - Basis(lies) * toes
			to = _clear(it, to, lies, world)
		var dir: Vector3 = way[0]
		var to_knee: Vector3 = way[1]
		var pole: Vector3 = way[3]
		BodyLayer._turn(sk, it.thigh, BodyLayer._arc(knee - hip, to_knee - hip))
		# (his thigh rolls until the knee's hinge lies across the bend)
		var h: Dictionary = _hinge[it.calf]
		var along := (to_knee - hip).normalized()
		var is_ := sk.get_bone_global_pose(it.thigh).basis.orthonormalized() * (h.axis as Vector3)
		is_ = (is_ - along * is_.dot(along)).normalized()
		var want := pole.cross(dir)
		want = (want - along * want.dot(along)).normalized()
		BodyLayer._turn(sk, it.thigh, Quaternion(along, clampf(is_.signed_angle_to(want, along), -0.9, 0.9)))
		var k2 := sk.get_bone_global_pose(it.calf).origin
		var a2 := sk.get_bone_global_pose(it.foot).origin
		BodyLayer._turn(sk, it.calf, BodyLayer._arc(a2 - k2, hip + dir * float(way[2]) - k2))
		BodyLayer._set_global(sk, it.foot, lies)

	## [the way from his hip to that ankle, his knee, how far the ankle is, the
	## way the knee bends]. It bends as his hips and that boot point, and as the
	## clip has it where that says anything.
	func _knee(sk: Skeleton3D, it: One, hip: Vector3, to: Vector3, lies: Quaternion, a: float, b: float, hips: Vector3, bent: Vector3) -> Array:
		var d := to - hip
		var dist := clampf(d.length(), absf(a - b) * 1.02, (a + b) * 0.9975)
		var dir := d.normalized()
		var boot := (Basis(lies) * sk.get_bone_global_rest(it.foot).basis.orthonormalized().inverse() * _front).normalized()
		var f := hips + boot * 1.2
		f = f - dir * f.dot(dir)
		f = f.normalized() if f.length() > 0.1 else hips
		var hint := f.lerp(bent.normalized(), smoothstep(0.06, 0.3, bent.length() / a))
		hint += f * maxf(0.0, 0.5 - hint.dot(f))
		var pole := (hint - dir * hint.dot(dir)).normalized()
		var ca := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
		return [dir, hip + dir * (a * ca) + pole * (a * sqrt(1.0 - ca * ca)), dist, pole]


## What he brings: one respirator on his back (VetMen, `pack`), the other on a
## strap at his left hip, and the cutter at the back of his belt.
func load_up(up: Node3D) -> void:
	var p := VetMen.pack(up)
	if p != null:
		sway.pack = p
		# (its tubes are rolled up inside: the copies have no names, so by their mesh)
		var hoses := rig.find_children("radio_hoses*", "MeshInstance3D", true, false).map(func(m): return m.mesh)
		for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			m.visible = not m.mesh in hoses
		sway.bar = handle(p)
	var web := StandardMaterial3D.new()
	web.albedo_color = Color("26282d")
	web.roughness = 0.9
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	var s := MeshInstance3D.new()
	s.mesh = ImmediateMesh.new()
	s.material_override = web
	s.top_level = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.extra_cull_margin = 4.0
	up.add_child(s)
	s.global_transform = Transform3D.IDENTITY
	sway.strap = s
	var hip := BoneAttachment3D.new()
	hip.bone_name = VB + "Pelvis"
	rig._sk.add_child(hip)
	var tool := cutter(hip)
	# Its place across the back of his belt (his holster is on that hip), in the rig's
	# space, taken into the bone's.
	var i := rig._sk.find_bone(VB + "Pelvis")
	var bone := rig._to_model * rig._sk.get_bone_global_rest(i)
	tool.transform = bone.affine_inverse() * Transform3D(Basis(Vector3.BACK, 1.45) * Basis(Vector3.UP, 0.2), bone.origin + Vector3(-0.115, 0.15, -0.15))


## Something to carry it by: a bar on two short straps over the top of it.
static func handle(p: Node3D) -> Node3D:
	# The top of the box itself: the aerial on it is thin, so it doesn't count.
	var rows := {}
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		var to := p.global_transform.affine_inverse() * m.global_transform
		for i in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var w := to * v
				var k := int(floor(w.y / 0.02))
				rows[k] = (rows[k] as AABB).expand(w) if rows.has(k) else AABB(w, Vector3.ZERO)
	var box := AABB(Vector3.ZERO, Vector3.ZERO)
	var keys := rows.keys()
	keys.sort()
	keys.reverse()
	for k in keys:
		if (rows[k] as AABB).size.x > 0.16 and (rows[k] as AABB).size.z > 0.05:
			box = rows[k]
			break
	var n := Node3D.new()
	n.name = "Handle"
	p.add_child(n)
	n.position = Vector3(box.get_center().x, box.end.y + 0.045, box.get_center().z)
	var dark := VetKit.worn(Color("24272c"), 0.5, 0.6, 0.8, 0.0, 0.0)
	VetKit.rod(n, Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0), 0.013, dark)
	for e: float in [-1.0, 1.0]:
		VetKit.rod(n, Vector3(e * 0.072, 0, 0), Vector3(e * 0.095, -0.085, 0), 0.007, dark)
	VetKit.ride(n)
	return n


## The torch he cuts the lift's floor with: a grip, a bottle, a brass nozzle.
static func cutter(up: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Cutter"
	up.add_child(n)
	var steel := VetKit.worn(Color("8b9098"), 0.5, 0.6, 0.35, 0.7, 0.0)
	var dark := VetKit.worn(Color("23262b"), 0.5, 0.6, 0.6, 0.2, 0.0)
	var brass := VetKit.worn(Color("a9803c"), 0.4, 0.5, 0.35, 0.8, 0.0)
	var red := VetKit.worn(Color("8f3a2c"), 0.5, 0.7, 0.5, 0.2, 0.0)
	VetKit.lathe(n, [[0.0, 0.03], [0.028, 0.02], [0.034, 0.0], [0.034, -0.15], [0.028, -0.17], [0.0, -0.175]], red, Vector3(0, 0, -0.035), 14)
	VetKit.rod(n, Vector3(0, 0.03, -0.035), Vector3(0, 0.055, 0.02), 0.009, brass)
	VetKit.rod(n, Vector3(0, 0.05, 0.02), Vector3(0, -0.12, 0.03), 0.016, dark)
	VetKit.rod(n, Vector3(0, -0.12, 0.03), Vector3(0, -0.23, 0.045), 0.008, brass)
	VetKit.rod(n, Vector3(0, -0.23, 0.045), Vector3(0, -0.262, 0.07), 0.011, brass)
	VetKit.box(n, Vector3(0.05, 0.05, 0.1), Vector3(0.012, 0.02, -0.005), steel)
	VetKit.weld(n)
	VetKit.ride(n)
	return n
