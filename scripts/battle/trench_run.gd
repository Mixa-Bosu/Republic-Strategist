class_name TrenchRun
extends RefCounted
## A run that goes over the lip of a trench, or through deep mud (Mimban): where
## he is at every moment of it, worked out before he sets off. Battle waits on
## the seconds Fighter.move() promises, so a climb is not something that
## happens on the way: it is written into this timetable, and he keeps to it.
##
## A climb is a clip of its own (tools/bake_trench.gd), that says how far from
## the lip he is and how high at each moment ("ahead", "up"). Between two of
## them he runs as ever, only that he has to come down to the pace the clip
## begins at, and sets off again from the one it ends at.

const STEP := 0.05                # metres between two entries of the table
const SOAK := 0.25                # ... and how far off its edge the mud begins to hold him
const CLIPS := {"": "res://assets/anims/trench.res", "b1": "res://assets/anims/trench_b1.res", "radio": "res://assets/anims/trench_b1.res", "sharp": "res://assets/anims/trench_b1.res",
	"b2": "res://assets/anims/trench_b2.res", "commando": "res://assets/anims/trench_commando.res", "blade": "res://assets/anims/trench_commando.res",
	"tactical": "res://assets/anims/trench_tactical.res"}
const WADE := 0.54                # what is left of anybody's pace in deep mud, who has no clip for it
const HURT := 1.3                 # a man who limps takes so much longer over a climb
## Of a climb that has to begin or end close to the lip (he stood against the
## wall already, or stops there): the seconds of it that must be left.
const LATE := {"climb": 0.17, "drop": 0.10}
const SOON := {"climb": 0.76, "drop": 0.68}

var f: Fighter
var job: Dictionary
var over: Array = []              # the climbs: [{at, up, clip, s0, s1, t0, t1, rate, near, far, y0, y1, when}]
var mud := PackedByteArray()      # is there mud at that entry of a plain table (STEP apart)?
var _s := PackedFloat32Array()    # how far along he is...
var _t := PackedFloat32Array()    # ... and when
var _i := 0
var last := 0.0                   ## how fast he goes when it ends
var slow := 1.0                   ## see stretch()


## The timetable of this run, or null: it goes over no lip and through no mud.
static func of(fighter: Fighter, run: Dictionary) -> TrenchRun:
	var dug := fighter.view.trenches()
	if dug == null:
		return null
	var out := TrenchRun.new()
	out.f = fighter
	out.job = run
	out._look(dug)
	return out if not out.over.is_empty() or out.mud.has(1) else null


## The clips of this rig's kind, in its player as "trench/...".
static func clips(rig: Node3D) -> bool:
	var p: AnimationPlayer = rig.get("_player")
	if p == null:
		return false
	if p.has_animation_library("trench"):
		return true
	var file: String = CLIPS.get((rig as DroidRig).kind if rig is DroidRig else "", "")
	if file == "" or not ResourceLoader.exists(file):
		return false
	p.add_animation_library("trench", load(file))
	return true


## Along the way: where it goes over a lip, and where there is mud.
func _look(dug: Trenches) -> void:
	var curve: Curve3D = job.curve
	var n := ceili(float(job.len) / STEP)
	var p := curve.sample_baked(0.0)
	var was := dug.tile(p.x, p.z)
	for i in n + 1:
		var s := minf(float(job.len), i * STEP)
		p = curve.sample_baked(s, true)
		var c := dug.tile(p.x, p.z)
		mud.append(int(dug.mud.has(c)))
		if c != was and dug.has(c) != dug.has(was) and not over.is_empty() and s - float(over[-1].at) < 0.4:
			over.pop_back()                    # (he only brushed a corner)
		elif c != was and dug.has(c) != dug.has(was):
			over.append({"at": s - STEP * 0.5, "up": dug.has(was), "from": was, "to": c})
		was = c
	if not over.is_empty() and not TrenchRun.clips(f.rig):
		over.clear()
	for i in over.size():
		_fix(over[i], float(over[i - 1].s1) if i > 0 else 0.0)


## Which clip, how much of it, and from where to where. free: he is on foot from there.
func _fix(e: Dictionary, free: float) -> void:
	var what := "climb" if e.up else "drop"
	var top := f.view.lip_top(e.from if e.up else e.to, (e.to - e.from) * (1 if e.up else -1))
	e.clip = "trench/%s%s" % [what, "_bags" if top > 0.17 else ""]
	var a: Animation = f.rig._player.get_animation(e.clip)
	e.ahead = a.get_meta("ahead")
	e.high = a.get_meta("up")
	e.hand = a.get_meta("hand")
	var k: float = a.length / (0.94 if e.up else 1.0)
	e.rate = f.pace / (HURT if f.clone and (f.rig as TrooperRig).hurt else 1.0)
	e.long = a.length
	e.starts = fposmod(float(a.get_meta("base")[0]) / 0.5, 1.0)          # (how far into a stride he is then, and after it)
	e.ends = fposmod(float(a.get_meta("base")[1]) / 0.5, 1.0)
	# He may stand nearer to the lip than the clip begins, or stop nearer to it.
	var room := float(e.at) - free
	e.t0 = _when(e, -room, 0.0, LATE[what] * k)
	e.near = minf(1.0, room / maxf(0.01, -_on(e.ahead, e, e.t0)))
	e.s0 = float(e.at) + _on(e.ahead, e, e.t0) * float(e.near)
	var left := float(job.len) - float(e.at)
	e.t1 = _when(e, left, SOON[what] * k, a.length)
	e.far = minf(1.0, left / maxf(0.01, _on(e.ahead, e, e.t1)))
	e.s1 = float(e.at) + _on(e.ahead, e, e.t1) * float(e.far)
	e.y0 = _ground(e.s0)
	e.y1 = _ground(e.s1)


## When in the clip he is `z` metres from the lip, between those two moments.
func _when(e: Dictionary, z: float, from: float, to: float) -> float:
	var t := from if z < 0.0 else to
	while (z < 0.0 and t < to and _on(e.ahead, e, t) < z) or (z > 0.0 and t > from and _on(e.ahead, e, t) > z):
		t += 0.005 if z < 0.0 else -0.005
	return clampf(t, from, to)


## One of a clip's lines (sixty entries a second) at a moment of it.
static func _on(line: PackedFloat32Array, e: Dictionary, t: float) -> float:
	var x := clampf(t / float(e.long), 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(x), line.size() - 2)
	return lerpf(line[i], line[i + 1], x - i)


func _along(e: Dictionary, t: float) -> float:
	var z := _on(e.ahead, e, t)
	return float(e.at) + z * float(e.near if z < 0.0 else e.far)


func _ground(s: float) -> float:
	var p := (job.curve as Curve3D).sample_baked(s, true)
	return f.view.footing(p.x, p.z)


## How fast he could go there, if there were no lips: Fighter's own pace, and
## in the mud what that leaves of it.
func _free(s: float) -> float:
	return minf(f._own_pace(job, s), lerpf(100.0, _wades(), _soaked(s)))


func _wades() -> float:
	var a := f.wade_clip()
	return minf(float(job.top), a.get_meta("speed") * f.pace) if a != null else float(job.top) * WADE


## 0 on firm ground, 1 in the mud, and in between at its edge.
func _soaked(s: float) -> float:
	var near := SOAK * 2.0
	for i in range(maxi(0, ceili((s - SOAK) / STEP)), mini(mud.size() - 1, floori((s + SOAK) / STEP)) + 1):
		if mud[i] == 1:
			near = minf(near, absf(i * STEP - s))
	return clampf(1.0 - near / SOAK, 0.0, 1.0)


## Write the table. Returns how long the whole run takes.
func plot() -> float:
	_s.clear()
	_t.clear()
	_i = 0
	var t: float = job.curl
	var s := 0.0
	var v := -1.0
	_s.append(s)
	_t.append(t)
	for k in over.size() + 1:
		var e: Dictionary = over[k] if k < over.size() else {}
		var to: float = e.s0 if not e.is_empty() else float(job.len)
		# On foot: as fast as he can, but in time for what comes.
		var n := ceili((to - s) / STEP)
		if n > 0:
			var ds := (to - s) / n
			var pace := PackedFloat32Array()
			for i in n + 1:
				pace.append(_free(s + ds * i))
			if v >= 0.0:
				pace[0] = minf(pace[0], v)
			if not e.is_empty():
				pace[n] = minf(pace[n], _speed(e, e.t0 + 0.02))
			for i in n:
				pace[i + 1] = minf(pace[i + 1], sqrt(pace[i] * pace[i] + 2.0 * Fighter.ACCEL * ds))
			for i in range(n - 1, -1, -1):
				pace[i] = minf(pace[i], sqrt(pace[i + 1] * pace[i + 1] + 2.0 * Fighter.BRAKE * ds))
			for i in n:
				t += 2.0 * ds / maxf(0.3, pace[i] + pace[i + 1])
				s += ds
				_s.append(s)
				_t.append(t)
			v = pace[n]
		if e.is_empty():
			break
		e.when = t
		var frames := ceili((float(e.t1) - float(e.t0)) * 60.0)
		for i in range(1, frames + 1):
			var at := lerpf(e.t0, e.t1, float(i) / frames)
			_s.append(maxf(_s[-1], _along(e, at)))
			_t.append(t + (at - float(e.t0)) / float(e.rate))
		t += (float(e.t1) - float(e.t0)) / float(e.rate)
		s = maxf(s, float(e.s1))
		v = _speed(e, float(e.t1) - 0.02)
	last = maxf(0.5, v)
	slow = 1.0
	return t


## The same run, in so many seconds: all of it slower.
func stretch(time: float) -> void:
	slow = _t[-1] / time
	for i in _t.size():
		_t[i] /= slow


## How fast he goes over the ground at a moment of a climb.
func _speed(e: Dictionary, t: float) -> float:
	return maxf(0.4, (_along(e, t + 0.02) - _along(e, t - 0.02)) / 0.04 * float(e.rate))


## Where he is `t` seconds into the run.
func at(t: float) -> float:
	if t <= _t[0]:
		return _s[0]
	if _t[_i] > t:
		_i = 0
	while _i < _t.size() - 2 and _t[_i + 1] < t:
		_i += 1
	return lerpf(_s[_i], _s[_i + 1], clampf((t - _t[_i]) / maxf(0.0001, _t[_i + 1] - _t[_i]), 0.0, 1.0))


## How fast he goes `s` metres into it.
func pace(s: float) -> float:
	var i := clampi(_s.bsearch(s) - 1, 0, _s.size() - 2)
	return (_s[i + 1] - _s[i]) / maxf(0.0001, _t[i + 1] - _t[i])


## The climb he is in at that moment, or {}, with `now` = where in its clip.
## before: also so many seconds ahead of it (`wait` = how many are left).
func climb(t: float, before := 0.0) -> Dictionary:
	for e in over:
		var x := (t * slow - float(e.when)) * float(e.rate)
		if x > -before and x < float(e.t1) - float(e.t0):
			e.now = float(e.t0) + maxf(0.0, x)
			e.wait = maxf(0.0, -x)
			return e
	return {}


## How high he is in a climb (the ground's height, for him).
func height(e: Dictionary) -> float:
	var a := _on(e.high, e, e.t0)
	var b := _on(e.high, e, e.t1)
	return lerpf(e.y0, e.y1, clampf((_on(e.high, e, e.now) - a) / (b - a), 0.0, 1.0))


## Does his boot come down on the far side of the lip in these `delta` seconds?
func lands(e: Dictionary, delta: float) -> bool:
	var was := float(e.now) - delta * float(e.rate) * slow
	return absf(_on(e.high, e, was) - (1.0 if e.up else 0.0)) >= 0.03 and absf(_on(e.high, e, e.now) - (1.0 if e.up else 0.0)) < 0.03


## Which of his hands is off his rifle then (0 to 1).
func hand(e: Dictionary) -> float:
	return clampf(_on(e.hand, e, e.now) * 1.6, 0.0, 1.0)


## The last lip he went over, or {}.
func before(s: float) -> Dictionary:
	var out := {}
	for e in over:
		if float(e.s1) <= s + 0.02:
			out = e
	return out


## The next lip on his way from there, or {}.
func next(s: float) -> Dictionary:
	for e in over:
		if float(e.s0) >= s:
			return e
	return {}


func in_mud(s: float) -> bool:
	return mud[clampi(roundi(s / STEP), 0, mud.size() - 1)] == 1


## About how much longer he takes along these tiles than he would over firm ground.
static func longer(fighter: Fighter, tiles: Array, top: float) -> float:
	var dug := fighter.view.trenches()
	if dug == null:
		return 0.0
	var out := 0.0
	var was := dug.tile(fighter._plan.x, fighter._plan.z)
	var climbs := TrenchRun.clips(fighter.rig)
	var wade := fighter.wade_clip()
	var slow := minf(top, wade.get_meta("speed") * fighter.pace) if wade != null else top * WADE
	for c: Vector2i in tiles:
		var way := dug.climbs(was, c)
		if way != 0 and climbs:
			var a: Animation = fighter.rig._player.get_animation("trench/climb" if way > 0 else "trench/drop")
			var ahead: PackedFloat32Array = a.get_meta("ahead")
			out += a.length / fighter.pace - (ahead[-1] - ahead[0]) / top + 0.15
		if dug.mud.has(c):
			out += BattleView.CELL / slow - BattleView.CELL / top
		was = c
	return maxf(0.0, out)
