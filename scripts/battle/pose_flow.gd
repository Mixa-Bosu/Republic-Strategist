class_name PoseFlow
extends SkeletonModifier3D
## A man you look at for a while and close up (a commander on the comm
## station): how he stands, changes the way he stands, and moves as he talks.
## Casper, Dec 23: "I want super high effort, animations to be smooth and
## natural looking and everything".
##
## An AnimationPlayer fades one clip into the next at one flat speed, so a
## hand that comes off a hip starts and stops with a snap (a change of 2 to 4
## metres a second in one frame, measured), both arms leave together and his
## boots slide to where the next clip has them. Here:
##  - his body never stops. The ways one man stands are made on the same idle
##    (the list below), so only his arms change and his boots stay planted
##  - an arm speeds up and slows down like an arm does, the shoulder first, the
##    hand last, one side a moment before the other
##  - a gesture is laid over that from the waist up. He goes straight back from
##    the top of it to his hips or his folded arms, he doesn't drop them first
##  - with his hands on something, a nod is his head's, his back goes with it a bit
##  - his head moves a little while he talks (nobody sees his mouth), and turns
##    to who he talks to
##
##   var flow := PoseFlow.new()
##   flow.stand(rig, ContactLines.stance(reg))     # the rig is in the tree, anim_set "hub", nothing playing
##   flow.gesture("gest/nod"); flow.talking = true; flow.watch = the camera's place

## Ways to stand that go together, made on one idle (tools/bake_walks.gd, STANDS):
##   unarmed_idle        walk/akimbo, walk/parade
##   gest/weight_shift   walk/folded, walk/chin
##   gest/idle_neutral   walk/at_ease, walk/belt, walk/one_hip

const VB := "ValveBiped.Bip01_"
## Clips with his hands on something: a small gesture leaves them there.
const PLACED := ["walk/akimbo", "walk/hips", "walk/folded", "walk/chin", "walk/one_hip", "walk/belt", "walk/at_ease", "walk/parade", "walk/guarding", "walk/favouring"]
const ON_HIPS := ["walk/akimbo", "walk/hips"]      ## both of them: he can open one and leave the other
const BEHIND := ["walk/at_ease", "walk/parade"]    ## behind his back


## Gestures the crew make with their hands. Here they all come down to one:
## he opens his hands (or one of them: the others leave it in front of his
## belt, which looks wrong on a man who stands still).
const HANDS := ["gest/hands_forward", "gest/happy_hand", "gest/happy_hand2", "gest/dismissing"]
const OPEN := "gest/hands_forward"
## Where in it his hands are on their way up, and where they are at the top
## (seconds). With his hands on his hips he goes from there to the top, holds
## it a moment and goes back, without letting his arms hang in between.
const OPEN_FROM := 0.4
const OPEN_TOP := 1.05
const HOLD := 0.4                ## seconds at the top
const BIG_PACE := 0.82           ## they are quick for a man who just stands and talks
const CHANGE := 1.25             ## seconds an arm takes from one way of standing to the next
const LATE := 0.16               ## how much later his other arm starts
const LEAN := 0.6                ## how much of a big gesture his back and head take over
const IN := 0.65                 ## seconds into a gesture of his hands
const OUT := 1.0                 ## and back out of it
const SMALL_IN := 0.25           ## the same for a nod: the clip itself starts and ends at rest,
const SMALL_OUT := 0.5           ## and most of a nod is over in half a second
const TALK_TURN := 0.85          ## how much of the way to `watch` his head turns when he talks
const IDLE_TURN := 0.65          ## and when he waits for you
const TURN_MAX := 32.0           ## degrees
const EVEN := [[-2, 0.07], [-1, 0.24], [0, 0.38], [1, 0.24], [2, 0.07]]     ## how much of the poses beside it goes into one

## Which part of him a bone is, and how much later it starts than his shoulder.
enum {LEGS, BACK, HEAD, ARM_R, ARM_L}
const PART := {"Pelvis": [LEGS, 0.0], "Thigh": [LEGS, 0.0], "Calf": [LEGS, 0.0], "Foot": [LEGS, 0.0], "Toe": [LEGS, 0.0],
	"Spine": [BACK, 0.0], "Neck": [HEAD, 0.0], "Head": [HEAD, 0.05],
	"Clavicle": [ARM_R, 0.0], "UpperArm": [ARM_R, 0.02], "Forearm": [ARM_R, 0.07], "Hand": [ARM_R, 0.12], "Finger": [ARM_R, 0.04]}

var talking := false             ## he is saying something
var watch = null                 ## who he talks to (world space)
var turn_max := TURN_MAX         ## how far round his head goes for that
var back_too := 0.35             ## how much of a nod his back goes with
var ways := []                   ## [[clip, at least, at most (seconds)], ...]
var clip := ""                   ## the way he stands now

var _rig: TrooperRig
var _sk: Skeleton3D
var _part := PackedInt32Array()
var _late := PackedFloat32Array()
static var _read := {}           ## clip -> {turns: [every pose of each bone, or null], hips, length, many, loops}
var _cut := {}                   ## those of them he has
var _at := 0.0                   ## where in the idle he is
var _now := {}                   ## the clip he stands in
var _was := {}                   ## the one he comes out of, or {}
var _since := 9.0                ## seconds since he left that one
var _first := ARM_R              ## the arm that goes first
var _way := 0
var _left := 0.0
var _opened := false             ## the last gesture was one with his hands
var _laid := []                  ## the gestures he is at (`gesture`)
var _said := 0.0                 ## 0 to 1: how much he talks, and how fast that changes
var _said_v := 0.0
var _clock := 0.0
var _seed := 0.0
var _neck := -1
var _head := -1
var _bones := {}
var _extra := Vector3.ZERO       ## what his head does on its own (degrees: down, to his left, over)
var _off := 0.0                  ## how far to his left `watch` is from where his head points as he stands
var _faced := 0.0                ## how far he has turned to it, and how fast
var _faced_v := 0.0


## Give him ways to stand. He starts in the first of them.
func stand(rig: TrooperRig, cycle: Array) -> void:
	_learn(rig)
	ways = cycle
	for w in ways:
		_open(rig, w[0])
	clip = ways[0][0]
	_now = _cut[clip]
	_at = randf() * _now.length
	_left = randf_range(ways[0][1], ways[0][2])
	_sk.add_child(self)
	_sk.move_child(self, 0)      # (before anything else that is laid on him)


## Which bone is what on him.
func _learn(rig: TrooperRig) -> void:
	_rig = rig
	_sk = rig.skeleton()
	for i in _sk.get_bone_count():
		var nm := _sk.get_bone_name(i).trim_prefix(VB)
		_bones[nm] = i
		var what := [BACK, 0.0]
		for k in PART:
			if nm.trim_prefix("L_").trim_prefix("R_").begins_with(k):
				what = PART[k]
		_part.append(ARM_L if what[0] == ARM_R and nm.begins_with("L_") else what[0])
		_late.append(what[1])
	_neck = _bones.get("Neck1", -1)
	_head = _bones.get("Head1", -1)
	_seed = randf() * 100.0


## A clip read into evenly spaced poses, each one evened out a little with the
## ones beside it. Some clips have ten keys a second with straight lines
## between them, and some a tick where the loop closes: up close you see both.
func _open(rig: TrooperRig, key: String) -> Dictionary:
	if _cut.has(key):
		return _cut[key]
	var a := _clip_of(rig, key)
	if a == null:
		return {}
	# (townspeople have more bones than a clone: the same clip is read once for each)
	var k := "%s/%d" % [key, rig.skeleton().get_bone_count()]
	if not _read.has(k):
		_read[k] = _read_in(a)
	_cut[key] = _read[k]
	return _cut[key]


func _clip_of(rig: TrooperRig, key: String) -> Animation:
	return rig._player.get_animation(key) if rig._player.has_animation(key) else null


func _read_in(a: Animation) -> Dictionary:
	var loops := a.loop_mode != Animation.LOOP_NONE
	var n := _sk.get_bone_count()
	var many := maxi(4, roundi(a.length * (15.0 if loops else 30.0)))
	var count := many if loops else many + 1
	var turned := {}             # bone -> its turn in every pose
	var hips: Array[Vector3] = []
	for t in a.get_track_count():
		var i := _sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
		if i == -1:
			continue
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			if i == _bones.get("Pelvis", -1):
				for f in count:
					hips.append(a.position_track_interpolate(t, a.length * f / many))
			continue
		if a.track_get_type(t) != Animation.TYPE_ROTATION_3D:
			continue
		var raw: Array[Quaternion] = []
		for f in count:
			raw.append(a.rotation_track_interpolate(t, a.length * f / many))
		var even: Array[Quaternion] = []
		for f in count:
			var sum := Quaternion(0, 0, 0, 0)
			for e in EVEN:
				var g: int = posmod(f + e[0], count) if loops else clampi(f + e[0], 0, count - 1)
				sum += raw[g] * float(e[1] if raw[g].dot(raw[f]) >= 0.0 else -e[1])
			even.append(sum.normalized())
		turned[i] = even
	if not hips.is_empty():
		var raw := hips.duplicate()
		for f in count:
			var sum := Vector3.ZERO
			for e in EVEN:
				sum += raw[posmod(f + e[0], count) if loops else clampi(f + e[0], 0, count - 1)] * float(e[1])
			hips[f] = sum
	var turns := []
	for i in n:
		turns.append(turned.get(i, null))
	return {"turns": turns, "hips": hips, "length": a.length, "many": many, "loops": loops}


## Where between which poses a moment is: [before, from, to, after, how far].
static func _when(c: Dictionary, t: float) -> Array:
	var x: float = t / c.length * c.many
	var f := floori(x)
	var out := []
	for k in [-1, 0, 1, 2]:
		out.append(posmod(f + k, c.many) if c.loops else clampi(f + k, 0, c.many))
	out.append(x - f)
	return out


static func _turn_at(c: Dictionary, i: int, w: Array) -> Quaternion:
	var q: Array[Quaternion] = c.turns[i]
	return q[w[1]].spherical_cubic_interpolate(q[w[2]], q[w[0]], q[w[3]], w[4])


static func _hips_at(c: Dictionary, w: Array) -> Vector3:
	return (c.hips[w[1]] as Vector3).cubic_interpolate(c.hips[w[2]], c.hips[w[0]], c.hips[w[3]], w[4])


## His hands are on something.
func placed() -> bool:
	return clip in PLACED


## They are behind his back, or on their way from there.
func _behind() -> bool:
	return clip in BEHIND or not _was.is_empty() and _ways_clip(-1) in BEHIND


## One of the crew's gestures (GesturePick). False if he has no such clip, or
## it is one of those where he only shifts his feet: he does that anyway.
## `arms_too`: with his arms, wherever they are now.
func gesture(key: String, arms_too := false) -> bool:
	var big := key in HANDS
	var arms := [ARM_R, ARM_L]
	if big and (_opened or _behind()):
		# not twice running, and hands behind his back stay there: the short way
		# to the front goes through him
		key = "gest/acknowledging"
		big = false
	elif big:
		if key != OPEN and clip in ON_HIPS:
			arms = [ARM_L]
		key = OPEN
	_opened = big
	var c := _open(_rig, key) if _rig != null else {}
	if c.is_empty() or c.loops or c.length > 5.0:
		return false
	for g in _laid:
		if g.off < 0.0:
			g.off = 0.0
	var long: float = c.length
	# (s: seconds since he began, t: where in the clip, leave: when he starts
	# to go back, off: seconds since something else came up, or -1)
	var g := {"c": c, "s": 0.0, "t": 0.0, "pace": BIG_PACE if big else 1.0, "off": -1.0, "big": big,
		"head_only": placed() and not big and not arms_too, "arms": arms, "whole": arms_too,
		"first": _leads(clip, ""), "home": _leads("", clip)}
	g.leave = maxf(long * 0.4, long - (OUT * 0.8 if big or arms_too else SMALL_OUT)) / g.pace
	if big and placed():
		g.t = OPEN_FROM
		g.top = OPEN_TOP
		g.leave = (g.top - g.t) / g.pace + HOLD
	_laid.append(g)
	return true


func busy() -> bool:
	return not _laid.is_empty()


## The next way he stands, now.
func change() -> void:
	if ways.size() < 2:
		return
	_way = (_way + 1) % ways.size()
	_left = randf_range(ways[_way][1], ways[_way][2])
	_was = _now
	clip = ways[_way][0]
	_now = _cut[clip]
	_since = 0.0
	_first = _leads(_ways_clip(-1), clip)


func _ways_clip(back: int) -> String:
	return ways[posmod(_way + back, ways.size())][0]


## Which arm goes first from one way of standing to another. Folded, his left
## one lies on top: it has to be the first to leave and the last to come back.
static func _leads(from: String, to: String) -> int:
	if from == "walk/folded":
		return ARM_L
	if to == "walk/folded":
		return ARM_R
	return ARM_R if randf() < 0.5 else ARM_L


## From 0 to 1 the way a hand goes from one place to another: it starts slowly,
## is quickest halfway and comes to rest slowly (no jerk at either end).
static func ease_over(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * u * (10.0 + u * (6.0 * u - 15.0))


## Slow, uneven, never the same twice: -1 to 1.
func _drift(speed: float, which: float) -> float:
	var t := _clock * speed + _seed + which * 17.3
	return (sin(t) + 0.6 * sin(t * 1.73 + which) + 0.35 * sin(t * 2.91 + which * 2.0)) / 1.6


func _process_modification_with_delta(delta: float) -> void:
	if _now.is_empty() or _sk == null:
		return
	delta = minf(delta, 0.05)
	_clock += delta
	_at += delta
	_since += delta
	_left -= delta
	if _left <= 0.0 and _laid.is_empty() and _since > CHANGE + 1.0:
		change()
	# (a spring that is just stiff enough: no jump when he starts or stops talking)
	_said_v += ((1.0 if talking else 0.0) - _said) * 9.0 * delta - _said_v * 6.0 * delta
	_said += _said_v * delta
	var n := _sk.get_bone_count()
	var turns: Array[Quaternion] = []
	turns.resize(n)
	var t := _when(_now, fposmod(_at, _now.length))
	var hips := _hips_at(_now, t) if not _now.hips.is_empty() else _sk.get_bone_rest(_bones.Pelvis).origin
	var changing := not _was.is_empty()
	var t_was := _when(_was, fposmod(_at, _was.length)) if changing else []
	if changing and not _was.hips.is_empty():
		hips = _hips_at(_was, t_was).lerp(hips, ease_over(_since / CHANGE))
	for i in n:
		var q := _sk.get_bone_rest(i).basis.get_rotation_quaternion()
		if _now.turns[i] != null:
			q = _turn_at(_now, i, t)
		if changing and _was.turns[i] != null:
			var start := _late[i]
			if _part[i] in [ARM_L, ARM_R] and _part[i] != _first:
				start += LATE
			q = _turn_at(_was, i, t_was).slerp(q, ease_over((_since - start) / CHANGE))
		turns[i] = q
	if changing and _since > CHANGE + LATE + 0.2:
		_was = {}
	_off = _away(turns) if watch != null else 0.0
	for g in _laid:
		_lay(g, turns, delta)
	_laid = _laid.filter(func(g): return not g.get("done", false))
	_live(turns)
	for i in n:
		_sk.set_bone_pose_rotation(i, turns[i])
	_sk.set_bone_pose_position(_bones.Pelvis, hips)
	_look(delta)


## A gesture on top of the way he stands.
func _lay(g: Dictionary, turns: Array[Quaternion], delta: float) -> void:
	g.s += delta
	var real: float = g.s
	var out_at: float = g.leave
	# (towards the top of it the clip comes to a stop)
	g.t += delta * g.pace * (clampf((g.top - g.t) / 0.2, 0.0, 1.0) if g.has("top") else 1.0)
	if g.off >= 0.0:
		g.off += delta
	var c: Dictionary = g.c
	var t := _when(c, minf(g.t, c.length))
	var start := _when(c, 0.0)
	var into: float = IN if g.big or g.whole else SMALL_IN
	var out: float = OUT if g.big or g.whole else SMALL_OUT
	var stop := ease_over(g.off / 0.7) if g.off >= 0.0 else 0.0
	var any := false
	# (his hips stay as he stands: his back makes up for how the clip has them)
	var p: int = _bones.Pelvis
	var from_hips := Quaternion.IDENTITY
	if c.turns[p] != null:
		from_hips = turns[p].inverse() * _turn_at(c, p, t)
	for i in turns.size():
		if _part[i] == LEGS or c.turns[i] == null:
			continue
		var late := _late[i]
		var back := late
		if _part[i] in [ARM_L, ARM_R]:
			if not _part[i] in g.arms:
				continue
			late += LATE * 0.5 if _part[i] != g.first else 0.0
			back += LATE if _part[i] != g.home else 0.0
		var w := ease_over((real - late * 0.6) / into) * (1.0 - ease_over((real - out_at - back) / out)) * (1.0 - stop)
		if real < out_at + back + out and stop < 1.0:
			any = true
		if w <= 0.0:
			continue
		var q := _turn_at(c, i, t)
		if g.head_only:
			# only what the clip does to his head, and a bit of what it does to his back
			var share := 1.0 if _part[i] == HEAD else (back_too if _part[i] == BACK else 0.0)
			if share > 0.0:
				var by := _turn_at(c, i, start).inverse() * q
				turns[i] = turns[i] * Quaternion.IDENTITY.slerp(by, w * share)
			continue
		if i == _bones.get("Spine", -1):
			q = from_hips * q
		turns[i] = turns[i].slerp(q, w * (LEAN if g.big and _part[i] in [BACK, HEAD] else 1.0))
	g.done = not any


## What keeps him alive: his chest and head are never quite still, and his head
## goes with what he says.
func _live(turns: Array[Quaternion]) -> void:
	if _neck == -1 or _head == -1:
		return
	var s := clampf(_said, 0.0, 1.2)
	var nod := _drift(0.45, 1.0) * 0.8 + s * (_drift(3.1, 2.0) * 2.1 + _drift(1.3, 6.0) * 1.2)
	var turn := _drift(0.31, 3.0) * 1.6 + s * _drift(1.7, 4.0) * 2.3
	var tilt := _drift(0.27, 5.0) * 0.7 + s * _drift(1.1, 7.0) * 1.4
	_extra = Vector3(nod, turn, tilt)


## How far `watch` is to the left of where his head points (degrees), before
## any gesture: he can shake his head without losing who he talks to.
func _away(turns: Array[Quaternion]) -> float:
	var ahead := _ahead(turns)
	var to: Vector3 = _rig.global_transform.affine_inverse() * (watch as Vector3)
	return rad_to_deg(wrapf(atan2(to.x, to.z) - atan2(ahead.x, ahead.z), -PI, PI))


## Which way his head points (in the rig's space).
func _ahead(turns: Array[Quaternion]) -> Vector3:
	return _head_turn(turns) * Vector3.BACK


## How it's turned from the way he'd stand to attention.
func _head_turn(turns: Array[Quaternion]) -> Quaternion:
	var q := Quaternion.IDENTITY
	var i := _head
	while i != -1:
		q = turns[i] * q
		i = _sk.get_bone_parent(i)
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform
	var turn := to_rig.basis.orthonormalized().get_rotation_quaternion()
	return turn * q * (turn * _sk.get_bone_global_rest(_head).basis.get_rotation_quaternion()).inverse()


## Turn his neck and head, in the rig's space, once the rest of him is there.
func _look(delta: float) -> void:
	if _neck == -1 or _head == -1:
		return
	var to_rig := _rig.global_transform.affine_inverse() * _sk.global_transform
	var want := clampf(_off, -turn_max, turn_max) * lerpf(IDLE_TURN, TALK_TURN, clampf(_said, 0.0, 1.0))
	_faced_v += (want - _faced) * 16.0 * delta - _faced_v * 8.0 * delta
	_faced += _faced_v * delta
	for e in [[_neck, 0.45], [_head, 0.55]]:
		var b := (to_rig * _sk.get_bone_global_pose(e[0])).basis.orthonormalized()
		var turn := Quaternion(Vector3.UP, deg_to_rad((_faced + _extra.y) * e[1])) * Quaternion(Vector3.RIGHT, deg_to_rad(_extra.x * e[1])) * Quaternion(Vector3.BACK, deg_to_rad(_extra.z * e[1]))
		# (that turn, seen from the bone itself)
		var own := b.inverse() * Basis(turn) * b
		_sk.set_bone_pose_rotation(e[0], _sk.get_bone_pose_rotation(e[0]) * own.get_rotation_quaternion())
