class_name CrewFlow
extends PoseFlow
## The commanders' movement (PoseFlow) for the crew aboard. Casper, Dec 23, on
## "Hub crew": "yes please"; and before that "I want super high effort,
## animations to be smooth and natural looking and everything".
##
## A man on the comm station only stands there. The crew walk, sit, eat and
## work as well, so their AnimationPlayer keeps going and this comes right
## after it (before CrewBody: his boots, his back, where he looks):
##  - from one clip to the next he isn't faded. The player is in the new one at
##    once, and what his body was off from it goes away the way a body moves:
##    on from the speed it had, his shoulders before his hands, one arm a
##    moment before the other (`carry`, which TrooperRig calls)
##  - hands that come out from behind his back go round his sides, not through him
##  - a gesture is laid over the way he stands. With his hands on something, or
##    something in them, it's only his head's
##  - his head goes with what he says, as long as he says it (`talking`)
## While he only stands there it does nothing and costs nothing.

## The ways a man stands: from one to another of these his arms take their time.
const STANDS := ["unarmed_idle", "standing", "bored", "gest/idle_neutral", "gest/idle_happy", "gest/idle_happy2", "gest/idle_sad", "gest/weight_shift",
	"melee/idle", "melee/look", "melee/look2", "walk/at_ease", "walk/hips", "walk/belt", "walk/folded", "walk/chin", "walk/one_hip", "walk/akimbo", "walk/parade",
	"walk/reading", "walk/console", "walk/guarding", "walk/favouring", "hurt/idle"]
## And those with his arms hanging, free to do something.
const HANGS := ["unarmed_idle", "standing", "bored", "gest/idle_neutral", "gest/idle_happy", "gest/idle_happy2", "gest/idle_sad", "gest/weight_shift",
	"melee/idle", "melee/look", "melee/look2"]
const SIDES := "unarmed_idle"        ## his arms at his sides: the way round from his back to his front
const ROUND := 0.8                   ## how near to that they come
const LONG := 1.6                    ## how much longer than a fade his arms take from one stand to another ...
const LONGEST := 1.3                 ## ... at most (seconds)
const REST := 1.15                   ## the same for all of him, and for every other change
const GOES_ON := 0.5                 ## seconds the speed he had takes to die down
const LEGS_GO_ON := 0.24             ## ... and in his legs: they stop him
const SIDE := 6.0                    ## degrees out to the side a knee gives, at most, more than in his clip
const MINDS := 0.15                  ## seconds until that counts in full
const FASTEST := 12.0                ## radians a second: more than that is a clip that was cut
const NECK := 66.0                   ## degrees: how far round he looks if he can't turn to you
const BACK_OF := 130.0               ## and past this you're behind him: over which shoulder he looks stays as it was
const ROUND_TOO := 20.0              ## degrees his shoulders come round with it, if he leans on the table (Chime)
const UP := 30.0                     ## and how far up or down
const BIP := "ValveBiped.Bip01_"
const STRAIGHT := 4.0                ## degrees before a knee is straight that it begins to slow down
const STALE := 8                     ## frames after which a change nobody saw begin is let go

var alone := false                   ## nobody but this turns his head (CommandRoom sets `watch`)
var full := false                    ## there's something in his hands (CrewWalk)
var minds := false                   ## he looks at somebody: tell CrewBody how far his clip has his head from straight ahead ...
var strays := Vector3.ZERO           ## ... to his left, down and tipped to his left (radians), so that he keeps his eyes on him
var _minding := 0.0                  ## 0 to 1: how much of it (`minds`, eased), and how fast that changes
var _minding_v := 0.0

var _from: Array[Quaternion] = []    ## how he was when the change began, bone by bone
var _from_v := PackedVector3Array()  ## and how fast each was turning
var _from_hips := Vector3.ZERO
var _hips_was := Vector3.ZERO
var _hips_from := Vector3.ZERO
var _pace := 1.0                     ## how fast the new clip ran then
var _at_first := PackedVector3Array()  ## how far off the new clip that is (an axis times its angle), in his parent bone's space
var _hips_first := Vector3.ZERO
var _apart := PackedVector3Array()   ## the same, from where that clip would have been a frame before
var _speed := PackedVector3Array()   ## and how fast he was leaving it
var _hips_apart := Vector3.ZERO
var _hips_speed := Vector3.ZERO
var _waits := false                  ## a change is on its way: the player has yet to show it
var _shown := false                  ## it has
var _heard: AnimationPlayer          ## which player that is
var _asked := 0                      ## the frame it was asked for in
var _going := false                  ## he's on his way into a clip
var _gone := 0.0                     ## seconds since he began
var _takes := 0.5                    ## and how long his body and his arms take
var _arms_take := 0.5
var _other := 0.05                   ## how much later his other arm starts
var _leaves := ""                    ## the clip he comes from
var _round := false                  ## his hands go round him
var _raised := 0.0                   ## degrees his head is up to look at you, and how fast that changes
var _raised_v := 0.0
var _around := 0.0                   ## degrees his shoulders have come round to you (`alone`), and how fast that changes
var _around_v := 0.0
var _lasts := PackedFloat32Array()   ## GOES_ON or LEGS_GO_ON, bone by bone
var _hinges := []                    ## his knees: they only bend one way
var _tracks := {}                    ## clip -> [[track, bone], ...], the track of his hips


static func on_rig(r: TrooperRig, old: CrewFlow = null) -> CrewFlow:
	if r.skeleton() == null:
		return null
	if r.flow != null and is_instance_valid(r.flow):
		r.flow.cut()       # (he's worn this helmet before)
		r.flow.alone = false
		r.flow.turn_max = TURN_MAX
	else:
		r.flow = CrewFlow.new()
		r.flow._learn(r)
		r.skeleton().add_child(r.flow)
		r.skeleton().move_child(r.flow, 0)
	if old != null and is_instance_valid(old) and old != r.flow:
		# (not `talking`: whoever set it has the old one, and wouldn't end it here)
		for k in ["_laid", "_said", "_said_v", "_clock", "_seed", "_opened"]:
			r.flow.set(k, old.get(k))
		old._laid = []
		old.talking = false
	return r.flow


## His, whoever he is. Somebody who never leaves his place (Chime at the table,
## the medic on duty) has no CrewBody to look round for him and only gets this
## once he says something: his neck and his head are all he has for that.
static func of(r: TrooperRig) -> CrewFlow:
	if r.flow == null or not is_instance_valid(r.flow):
		var f := on_rig(r)
		if f != null:
			f.alone = true
			f.turn_max = NECK / IDLE_TURN      # (`_look` turns him part of the way: he has only this)
			f.back_too = 0.0
	return r.flow


## The clip of hands on a console has ten poses a second, with straight lines
## between them: you'd see that in his fingers.
static func round_off(key: String) -> void:
	var a: Animation = TrooperRig.anim_lib(key.get_slice("/", 0)).get_animation(key.get_slice("/", 1))
	for t in a.get_track_count():
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_CUBIC)


func _learn(rig: TrooperRig) -> void:
	super(rig)
	var n := _sk.get_bone_count()
	_from.resize(n)
	_from_v.resize(n)
	_at_first.resize(n)
	_apart.resize(n)
	_speed.resize(n)
	_lasts.resize(n)
	_lasts.fill(GOES_ON)
	for i in n:
		if ["Thigh", "Calf", "Foot", "Toe"].any(func(k): return k in _sk.get_bone_name(i)):
			_lasts[i] = LEGS_GO_ON
	_hinges = []
	var sides := (_sk.get_bone_global_rest(_sk.find_bone(BIP + "L_Thigh")).origin - _sk.get_bone_global_rest(_sk.find_bone(BIP + "R_Thigh")).origin).normalized()
	for h in [["L_Thigh", "L_Calf", "L_Foot"], ["R_Thigh", "R_Calf", "R_Foot"]]:
		var a := _sk.find_bone(BIP + h[0])
		var b := _sk.find_bone(BIP + h[1])
		var c := _sk.find_bone(BIP + h[2])
		if a == -1 or b == -1 or c == -1:
			continue
		# (it folds back about the line through his hips)
		var axis := _sk.get_bone_global_rest(a).basis.orthonormalized().inverse() * sides
		_hinges.append({"bone": b, "axis": axis.normalized(), "from": _sk.get_bone_rest(b).origin.normalized(), "to": _sk.get_bone_rest(c).origin.normalized()})


## (one who is posed in code has no player: the clip from its library)
func _clip_of(rig: TrooperRig, key: String) -> Animation:
	if rig._player != null:
		return super(rig, key)
	var lib := TrooperRig.anim_lib(key.get_slice("/", 0))
	return lib.get_animation(key.get_slice("/", 1)) if lib != null and lib.has_animation(key.get_slice("/", 1)) else null


## The clip he stands in, also once it has run out (its last pose is still his).
func _clip() -> String:
	return String(_rig._player.assigned_animation) if _rig._player != null else ""


## Nothing of what he was at is left: he's somewhere else all at once.
func cut() -> void:
	_waits = false
	_going = false
	_laid = []
	_opened = false


# ---------------------------------------------------------------- from one clip into the next

## TrooperRig is about to play `to`, where it would have faded for `blend`
## seconds. Call it before the player changes; then play it at once.
func carry(to: String, blend: float) -> void:
	if blend <= 0.0 or _sk == null or not _rig.can_process() or _clip() == "":
		_waits = false
		_going = false
		return
	if _heard != _rig._player:
		# (Vale only gets his once he has something to walk with)
		_heard = _rig._player
		_heard.mixer_applied.connect(func(): _shown = true)
	if not _waits:
		_leaves = _clip()
		_mark()
		_how_fast(_from_v, true)
		if _going:
			# (still on his way into this one: that goes on top)
			for i in _from_v.size():
				var o := _off_at(i, _gone)
				_from_v[i] = _turned(o) * _from_v[i] + (o - _off_at(i, _gone - 1.0 / 60.0)) * 60.0
			_hips_was += (_hips_off(_gone) - _hips_off(_gone - 1.0 / 60.0)) * 60.0
	_waits = true
	_shown = false
	_asked = Engine.get_process_frames()
	var stands := _leaves in STANDS and to in STANDS and blend >= 0.4
	_takes_then = maxf(blend, 0.1) * REST
	_arms_then = clampf(blend * LONG, _takes_then, LONGEST) if stands else _takes_then
	_round_then = stands and (_leaves in BEHIND) != (to in BEHIND) and not _leaves in HANGS and not to in HANGS
	_first = _leads(_leaves, to)
	if not to in STANDS:
		let_go()


var _takes_then := 0.5
var _arms_then := 0.5
var _round_then := false


## How he is at this moment.
func _mark() -> void:
	for i in _from.size():
		var q := _sk.get_bone_pose_rotation(i)
		if _going:
			q = _with(i, q, _gone)
		_from[i] = q
	_from_hips = _sk.get_bone_pose_position(_bones.Pelvis) + (_hips_off(_gone) if _going else Vector3.ZERO)


## How fast each bone turns in the clip he's in (radians a second, in its
## parent bone's space): on its way to where it is now, or on from there.
func _how_fast(out: PackedVector3Array, before: bool) -> void:
	out.fill(Vector3.ZERO)
	var hips := Vector3.ZERO
	var p := _rig._player
	var key := String(p.current_animation)
	var pace := p.get_playing_speed() if key != "" else 0.0
	if pace != 0.0:
		var a := p.get_animation(key)
		if not _tracks.has(key):
			var all := []
			var hip := -1
			for t in a.get_track_count():
				var i := _sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
				if i == -1:
					continue
				if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and not "Finger" in _sk.get_bone_name(i):
					all.append([t, i])
				elif a.track_get_type(t) == Animation.TYPE_POSITION_3D and i == _bones.Pelvis:
					hip = t
			_tracks[key] = [all, hip]
		var step := 1.0 / 60.0 * pace
		var t1 := p.current_animation_position
		var t0 := t1 - step if before else t1 + step
		if a.loop_mode != Animation.LOOP_NONE:
			t0 = fposmod(t0, a.length)
		else:
			t0 = clampf(t0, 0.0, a.length)
		var by := 60.0 if before else -60.0
		for e in _tracks[key][0]:
			out[e[1]] = _turn_of(a.rotation_track_interpolate(e[0], t1) * a.rotation_track_interpolate(e[0], t0).inverse()) * by
		if _tracks[key][1] != -1:
			hips = (a.position_track_interpolate(_tracks[key][1], t1) - a.position_track_interpolate(_tracks[key][1], t0)) * by
	_hips_was = hips


static func _turn_of(q: Quaternion) -> Vector3:
	return BodyLayer._turn_of(q)


static func _turned(o: Vector3) -> Quaternion:
	var l := o.length()
	return Quaternion(o / l, l) if l > 0.00001 else Quaternion.IDENTITY


## The player is in the new clip: how far off is he, and how fast does he leave it?
func _begin(delta: float) -> void:
	_waits = false
	_going = false
	if Engine.get_process_frames() - _asked > STALE:
		return
	_going = true
	_gone = 0.0
	_takes = _takes_then
	_arms_take = _arms_then
	_other = LATE * minf(1.0, _arms_take / CHANGE)
	_round = _round_then and not _open(_rig, SIDES).is_empty()
	_hips_from = _hips_was
	for i in _from.size():
		_at_first[i] = _turn_of(_from[i] * _sk.get_bone_pose_rotation(i).inverse())
	_hips_first = _from_hips - _sk.get_bone_pose_position(_bones.Pelvis)
	_leave_at(delta)


## With what speed he leaves it: his own, less the clip's. (That one has not
## moved yet in the first of his frames, `step` long.)
func _leave_at(step: float) -> void:
	_pace = _rig._player.get_playing_speed()
	_how_fast(_speed, false)
	for i in _from.size():
		var clips := (_turned(_at_first[i]) * _speed[i]).limit_length(FASTEST)
		_apart[i] = _at_first[i] + clips * step
		_speed[i] = _from_v[i].limit_length(FASTEST) - clips
	_hips_was = _hips_was.limit_length(3.0)
	_hips_apart = _hips_first + _hips_was * step
	_hips_speed = _hips_from.limit_length(3.0) - _hips_was


## How far a bone still is from its clip, `t` seconds after the change began.
func _off_at(i: int, t: float) -> Vector3:
	var o := _apart[i] * (1.0 - ease_over(_through(i, t)))
	if t < _lasts[i]:
		o += _speed[i] * (t * pow(1.0 - t / _lasts[i], 3.0))
	return o


## How far through it he is, 0 to 1: each part of him in its own time.
func _through(i: int, t: float) -> float:
	if _part[i] in [ARM_L, ARM_R]:
		return (t - _late[i] * _arms_take / CHANGE - (_other if _part[i] != _first else 0.0)) / _arms_take
	return t / _takes


func _hips_off(t: float) -> Vector3:
	var o := _hips_apart * (1.0 - ease_over(t / _takes))
	if t < GOES_ON:
		o += _hips_speed * (t * pow(1.0 - t / GOES_ON, 3.0))
	return o


## His clip's turn of a bone, and what's left of the way he was.
func _with(i: int, q: Quaternion, t: float) -> Quaternion:
	var out := _turned(_off_at(i, t)) * q
	if _round and _part[i] in [ARM_L, ARM_R]:
		var sides: Dictionary = _cut[SIDES]
		if sides.turns[i] != null:
			var u := clampf(_through(i, t), 0.0, 1.0)
			out = out.slerp(sides.turns[i][0], ROUND * 16.0 * u * u * (1.0 - u) * (1.0 - u))
	return out


## The way he was going may take a knee past straight, or out to the side: it
## goes as far as a knee goes, and slows down before that. What his clip does
## with it is always all right, and so is the way he had it as he began (`how`:
## 0 there, or his foot jumps 2 cm in a frame, and 1 a moment later).
func _only_way(turns: Array[Quaternion], how := 1.0) -> void:
	for h in _hinges:
		var i: int = h.bone
		var is_ := _bend(h, turns[i])
		var own := _bend(h, _sk.get_bone_pose_rotation(i))
		var least := minf(own.x, 0.0)
		var bend := is_.x + _short_of(is_.x - least) - _short_of(own.x - least)
		var side := own.y + SIDE * tanh((is_.y - own.y) / SIDE)
		bend = lerpf(is_.x, bend, how)
		side = lerpf(is_.y, side, how)
		if absf(bend - is_.x) < 0.05 and absf(side - is_.y) < 0.05:
			continue
		var axis: Vector3 = h.axis
		var ahead := ((h.from as Vector3) - axis * axis.dot(h.from)).normalized()
		var u := deg_to_rad(bend)
		var v := deg_to_rad(side)
		var to := (ahead * cos(u) + axis.cross(ahead) * sin(u)) * cos(v) + axis * sin(v)
		turns[i] = Quaternion((turns[i] * (h.to as Vector3)).normalized(), to.normalized()) * turns[i]


## How far it's bent, and how far out to the side (degrees).
static func _bend(h: Dictionary, q: Quaternion) -> Vector2:
	var axis: Vector3 = h.axis
	var to := (q * (h.to as Vector3)).normalized()
	var along := axis.dot(to)
	var ahead: Vector3 = h.from
	return Vector2(rad_to_deg((ahead - axis * axis.dot(ahead)).signed_angle_to(to - axis * along, axis)), rad_to_deg(asin(clampf(along, -1.0, 1.0))))


## What keeps it from getting there: nothing until STRAIGHT degrees before.
static func _short_of(left: float) -> float:
	return 0.0 if left >= STRAIGHT else STRAIGHT * exp(left / STRAIGHT - 1.0) - left


# ---------------------------------------------------------------- his hands and his head

func placed() -> bool:
	return not clip in HANGS or full or (_rig.armed and _rig.both_hands and not _rig.gun_away) or not _rig.hand_targets.is_empty()


## His hands are where he can't open them from: something's in them or under
## them, or they are behind his back.
func _behind() -> bool:
	return placed() and not clip in ["walk/hips", "walk/akimbo", "walk/belt", "walk/folded"] or _going and _leaves in BEHIND


## One of the crew's gestures. False: he hasn't got it, or does nothing for it.
func gesture(key: String, arms_too := false) -> bool:
	clip = _clip()
	return super(key, arms_too)


## Whatever he's at, his hands have nothing to do with it.
func head_only() -> bool:
	return _laid.all(func(g): return g.head_only)


## Out of whatever he was doing with his hands, without a jerk.
func let_go() -> void:
	for g in _laid:
		if g.off < 0.0:
			g.off = 0.0


# ---------------------------------------------------------------- every frame

func _process_modification_with_delta(delta: float) -> void:
	if _sk == null or delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	_clock += delta
	_said_v += ((1.0 if talking else 0.0) - _said) * 9.0 * delta - _said_v * 6.0 * delta
	_said += _said_v * delta
	clip = _clip()
	if full and not head_only():
		let_go()      # (he needs his hands)
	if _waits:
		if _shown:
			_begin(delta)
		elif _going:
			_gone += delta
			_mark()
			_gone -= delta
		else:
			_mark()
	if _going:
		_gone += delta
		if _gone < 0.06 and absf(_rig._player.get_playing_speed() - _pace) > 0.05:
			_leave_at(delta)      # (a walk is slowed to his feet only once he's in it)
		if _gone > maxf(GOES_ON, maxf(_takes, _arms_take * 1.1 + _other + 0.02)):
			_going = false
	_minding_v += ((1.0 if minds else 0.0) - _minding) * 25.0 * delta - _minding_v * 10.0 * delta
	_minding += _minding_v * delta
	strays = Vector3.ZERO
	var looks := minds or _minding > 0.002
	if _going or looks or not _laid.is_empty():
		var n := _sk.get_bone_count()
		var turns: Array[Quaternion] = []
		turns.resize(n)
		for i in n:
			var q := _sk.get_bone_pose_rotation(i)
			turns[i] = _with(i, q, _gone) if _going else q
		if _going:
			_only_way(turns, smoothstep(0.0, MINDS, _gone))
		if looks:
			var q := _head_turn(turns)
			var ahead := q * Vector3.BACK
			var left := Vector3.UP.cross(ahead).normalized()
			var crown := q * Vector3.UP
			strays = Vector3(atan2(ahead.x, ahead.z), -asin(clampf(ahead.y, -1.0, 1.0)), atan2(crown.dot(left), crown.dot(ahead.cross(left)))) * _minding
			# (bent double, or on his back, straight down has no left and right to it)
			strays *= smoothstep(0.45, 0.8, Vector2(ahead.x, ahead.z).length())
		for g in _laid:
			_lay(g, turns, delta)
		_laid = _laid.filter(func(g): return not g.get("done", false))
		for i in n:
			_sk.set_bone_pose_rotation(i, turns[i])
		if _going:
			_sk.set_bone_pose_position(_bones.Pelvis, _sk.get_bone_pose_position(_bones.Pelvis) + _hips_off(_gone))
	if absf(_said) < 0.002 and absf(_said_v) < 0.002 and not talking and watch == null and absf(_faced) + absf(_raised) + absf(_around) < 0.05:
		return
	_live([])
	_off = 0.0
	var up := 0.0
	if watch != null:
		var now: Array[Quaternion] = []
		for i in _sk.get_bone_count():
			now.append(_sk.get_bone_pose_rotation(i))
		var ahead := _ahead(now)
		if absf(ahead.y) < 0.8:      # (not on his back)
			var here := _rig.global_transform.affine_inverse()
			var to: Vector3 = here * (watch as Vector3) - here * (_sk.global_transform * _sk.get_bone_global_pose(_head).origin)
			_off = _away(now)
			if absf(_off) > BACK_OF and absf(_faced) > 5.0 and _off * _faced < 0.0:
				_off = -_off
			up = clampf(rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()) - asin(ahead.y)), -UP, UP) * TALK_TURN
	if alone:
		_raised_v += (up - _raised) * 16.0 * delta - _raised_v * 8.0 * delta
		_raised += _raised_v * delta
		_extra.x -= _raised
		if _rig.pose == "lean":
			# (his hands stay where they are on the table: TrooperRig sees to that)
			var far := _off + _around
			var round := signf(far) * ROUND_TOO * smoothstep(45.0, 95.0, absf(far)) if watch != null else 0.0
			_around_v += (round - _around) * 16.0 * delta - _around_v * 8.0 * delta
			_around += _around_v * delta
			_rig.chest_turn = _around
			_rig.chest_lean = absf(_around) * 0.5      # (and down with it: his arms are only so long)
		_off = clampf(_off, -NECK, NECK) / lerpf(IDLE_TURN, TALK_TURN, clampf(_said, 0.0, 1.0))
	_look(delta)


## His clips breathe and look about by themselves: only what goes with his words.
func _live(_turns: Array[Quaternion]) -> void:
	var s := clampf(_said, 0.0, 1.2)
	_extra = Vector3(_drift(3.1, 2.0) * 2.1 + _drift(1.3, 6.0) * 1.2, _drift(1.7, 4.0) * 2.3, _drift(1.1, 7.0) * 1.4) * s
