class_name VetWay
extends RefCounted
## The way round the gate, past three droids on their rounds: you go from one
## hiding place to the next (VetWayYard.HIDES), one of your men goes ahead,
## looks, and waves you on when nobody is looking; the other one comes behind
## you. Seen means pulled back to the last place you hid, and a droid that comes
## and has a look. Nothing worse.
##
##   var w := VetWay.new(place, town)       the droids are there from the start
##   w.go("second", "first")                off they go (that one ahead, that one behind)
##   w.tick(delta)
##   w.done                                 you're in the lane
##   w.reached                              which hiding place you got to last
##
## Who sees what is SoiWatch's. Whether it's clear is worked out ahead: every
## droid's round is run on for as many seconds as the dash takes.

const HIDES := VetWayYard.HIDES
## The way to each of them from the one before.
const LEGS := [[], [Vector3(-1.45, 0, -18.5), Vector3(-3.0, 0, -18.4)], [Vector3(-9.0, 0, -19.2), Vector3(-14.0, 0, -20.1), Vector3(-17.1, 0, -20.6)], [Vector3(-17.45, 0, -26.4)],
	[Vector3(-16.5, 0, -31.3), Vector3(-16.45, 0, -35.6), Vector3(-16.45, 0, -38.8)], [Vector3(-16.4, 0, -41.3)], [Vector3(-14.85, 0, -44.7), Vector3(-14.6, 0, -46.5)]]
## Where he waits who goes ahead, and he who comes behind.
const AHEAD := [Vector3(-1.35, 0, -19.36), Vector3(-7.75, 0, -18.5), Vector3(-17.25, 0, -24.8), Vector3(-16.55, 0, -30.35), Vector3(-16.75, 0, -40.75), Vector3(-14.75, 0, -43.55), Vector3(-14.2, 0, -51.2)]
const BEHIND := [Vector3(1.6, 0, -19.3), Vector3(-5.7, 0, -18.5), Vector3(-17.9, 0, -21.6), Vector3(-17.75, 0, -27.95), Vector3(-18.5, 0, -40.55), Vector3(-15.4, 0, -41.2), Vector3(-14.85, 0, -47.7)]
## Which way he looks out from there (degrees).
const OUT := [180.0, 235.0, 165.0, 160.0, 125.0, 170.0, 180.0]
const NEAR := 1.75               # this near a hiding place you're in it
const YOURS := 1.25              # how fast you go, low, when it's worked out if it's clear

const ROUNDS := [
	[{"at": Vector3(3.2, 0, -25.6), "wait": 2.4, "look": 60.0}, {"at": Vector3(-10.6, 0, -27.6), "wait": 2.2, "look": 160.0}],
	[{"at": Vector3(-4.6, 0, -34.0), "wait": 3.0, "look": 90.0}, {"at": Vector3(-11.4, 0, -33.6), "wait": 2.4, "look": 20.0}],
	[{"at": Vector3(-10.5, 0, -41.5), "wait": 1.6, "look": 60.0}, {"at": Vector3(-10.5, 0, -44.9), "wait": 4.6, "look": 95.0}]]

const CAUGHT := ["It looked this way. Again, sir. Slower.", "Down, sir. ...It's turning. Wait.", "Not while it's walking at us, sir.", "That was close. It thought you were a crate.",
	"Easy. Let it go past first.", "It's only got two eyes, sir. Both of them were on you.", "Wait for the hand, sir. He can see it from there."]
const PUZZLED := [["Something moved.", "It has stopped."], ["I saw a man.", "I do not see a man."], ["Who is there?", "Nobody. That is good."], ["There is somebody here.", "There is not."]]

var place: LivePlace
var town: VetPortTown
var droids: Array[SoiWatch] = []
var reached := 0
var active := false
var done := false
var times := 0                   # how often you were seen
var eye := Callable()            # () -> Transform3D: where you look from
var scout: VetWayMan
var mate: VetWayMan
var _scout_id := ""
var _mate_id := ""
var _scout_at := 0
var _mate_at := 0
var _look_t := 0.0
var _is_clear := false
var _wave_t := 0.0
var _still := 0.0
var _grace := 0.0
var _gate := 0.0
var _line := -1
var _held := false
var _back := false
var _who: SoiWatch
var _quiet := 0.0


func _init(to: LivePlace, on: VetPortTown) -> void:
	place = to
	town = on
	for i in ROUNDS.size():
		var w := SoiWatch.new().setup("b1")
		place.add_child(w)
		w.plants = true
		w.floor_at = town.floor_at
		w.round_of(ROUNDS[i], true, i % 2)
		w.whom = _whom
		w.sees = sees
		w.route = _beat.bind(w)
		w.alarm.connect(_caught)
		w.lost.connect(_lost)
		w.stepped.connect(func(d: SoiWatch) -> void: Sfx.play_at("step_b1", d, -10.0, 0.08))
		droids.append(w)


## Nothing solid between two points. (And whoever has been fetched back a few
## times finds them more and more short-sighted.)
func sees(a: Vector3, b: Vector3) -> bool:
	if times > 2 and a.distance_to(b) > maxf(4.0, 14.0 - 2.5 * times):
		return false
	return town.blinds.ray(a, b).is_empty()


func go(ahead: String, behind: String) -> void:
	_scout_id = ahead
	_mate_id = behind
	active = true
	scout = _hire(ahead)
	mate = _hire(behind)
	_scout_at = maxi(reached, 0)


## The scene player has them till now; from here on they're this one's.
func _hire(id: String) -> VetWayMan:
	var stage := place.stage as LiveStage if place.stage != null else null
	if stage != null and stage.men.has(id):
		(stage.men[id] as LiveMan).stay()
		stage.let_go(id)
	if not place.men.has(id):
		return null
	var m := VetWayMan.new(place.men[id], town.floor_at, town.tread_at)
	m.room = func(a: Vector3, b: Vector3) -> bool: return town.blinds.ray(a, b).is_empty()
	m.low = true
	return m


## And back to the story, on their feet.
func let_go() -> void:
	active = false
	for m in [scout, mate]:
		if m != null:
			m.low = false
			m.look(Vector3.INF)




func you() -> Vector3:
	var e: Transform3D = eye.call()
	return Vector3(e.origin.x, 0, e.origin.z)


func _busy() -> bool:
	var stage := place.stage as LiveStage if place.stage != null else null
	return stage != null and not stage.walkabout.held.is_empty()


# ================================================================ what they see

## Behind the boxes at the ramp, and in each of the hiding places, nobody sees you.
func _hidden(p: Vector3) -> bool:
	if p.z > -20.0 and absf(p.x) < 8.3 or p.z > -13.0:
		return true
	if p.z < -46.2:
		return true
	for i in range(1, HIDES.size()):
		if p.distance_to(HIDES[i][1]) < 1.15:
			return true
	return false


func _whom() -> Array:
	if done or _grace > 0.0 or _busy():
		return []
	var p := you()
	if _hidden(p):
		return []
	var low := place.you_low
	return [{"at": p + Vector3(0, 0.55 if low else 1.05, 0), "head": p + Vector3(0, 1.0 if low else 1.55, 0), "low": low}]


## It goes and looks, but no further than its own round and a step off it.
func _beat(_from: Vector3, to: Vector3, w: SoiWatch) -> Array:
	var a: Vector3 = w._way[0].at
	var b: Vector3 = w._way[1].at
	var on := Geometry3D.get_closest_point_to_segment(to, a, b)
	var off := (to - on) * Vector3(1, 0, 1)
	var out := on + off.limit_length(1.8)
	return [out if town.blinds.ray(on + Vector3.UP * 0.5, out + Vector3.UP * 0.5 + off.normalized() * 0.4).is_empty() else on]


## The two at the gate look at papers. But they aren't blind.
func _gate_sees(delta: float) -> void:
	var p := you()
	var out := false
	if not done and _grace <= 0.0 and not _busy() and not _hidden(p) and p.z > VetPortTown.GATE_Z and p.z < -20.0:
		for x in [-1.72, 1.95]:
			var e := Vector3(x, 1.7, -36.7)
			if e.distance_to(p) < 14.0 and sees(e, p + Vector3(0, 1.0 if place.you_low else 1.5, 0)):
				out = true
	_gate = clampf(_gate + delta * (0.8 if out else -0.6), 0.0, 1.0)
	if _gate >= 1.0:
		_gate = 0.0
		_pull(p)


func _caught(w: SoiWatch, at: Vector3) -> void:
	# (it has seen something: it goes and looks, and doesn't shout)
	w.seen = 0.3
	w.spot = at
	w._path = _beat(w.position, at, w)
	w._to_state(SoiWatch.DOUBT)
	_who = w
	_pull(at)


func _pull(_at: Vector3) -> void:
	times += 1
	_grace = 3.4
	_line = (_line + 1 + (randi() % 2 if _line >= 0 else 0)) % CAUGHT.size()
	var stage := place.stage as LiveStage if place.stage != null else null
	if stage == null:
		return
	var id := _mate_id if _mate_id != "" else "first"
	# (at the container's corner a little further off the wall: there are two of you, one behind the other)
	var back: Vector3 = HIDES[reached][1] + Vector3(0, 0, 0.42 if reached == 1 else 0.0)
	place.marks["way_back"] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(HIDES[reached][2]))), back)
	stage.pulled(id, "way_back", CAUGHT[_line])
	_quiet = 3.2


## One of them says it, to nobody in particular.
func _droid_says(line: String) -> void:
	var stage := place.stage as LiveStage if place.stage != null else null
	if stage != null and not stage.talking():
		stage._strip_say("droid1", line, false, "Droid", Color("#b98a4b"))


func _lost(w: SoiWatch) -> void:
	if w == _who:
		_who = null
		_droid_says(PUZZLED[times % PUZZLED.size()][1])


# ================================================================ is it clear?

## Would any of them see somebody who goes along these points at that pace,
## starting in `after` seconds?
func clear(points: Array, pace := YOURS, after := 0.4) -> bool:
	var way: Array = points
	var long := 0.0
	for i in way.size() - 1:
		long += (way[i] as Vector3).distance_to(way[i + 1])
	for w in droids:
		if not w.state in [SoiWatch.ROUND, SoiWatch.STOP]:
			var near := INF
			for p: Vector3 in way:
				near = minf(near, p.distance_to(w.position))
			if near < 16.0:
				return false
			continue
		var pos := w.position
		var yaw := w.yaw
		var i := w._i
		var wait: float = maxf(0.0, w._wait - w.t) if w.state == SoiWatch.STOP else -1.0
		var look := yaw
		var t := 0.0
		var dt := 0.3
		while t < long / pace + after + 0.4:
			var man := _along(way, (t - after) * pace)
			if t >= after * 0.5:
				var d := man - pos
				var off := absf(rad_to_deg(angle_difference(yaw, atan2(d.x, d.z))))
				if d.length() < 12.5 and off < (SoiWatch.EDGE if wait < 0.0 else SoiWatch.EDGE + 14.0) or d.length() < 2.0:
					if not _hidden(man) and (sees(pos + Vector3.UP * 1.7, man + Vector3.UP * 1.0) or sees(pos + Vector3.UP * 1.7, man + Vector3.UP * 0.55)):
						return false
			# and on with its round
			if wait >= 0.0:
				wait -= dt
				yaw = lerp_angle(yaw, look, 0.5)
				if wait < 0.0:
					i = (i + 1) % w._way.size()
			else:
				var to: Vector3 = (w._way[i].at as Vector3) - pos
				to.y = 0.0
				if to.length() < SoiWatch.PACE * dt:
					wait = float(w._way[i].get("wait", 0.0))
					look = deg_to_rad(float(w._way[i].get("look", rad_to_deg(yaw))))
				else:
					var want := atan2(to.x, to.z)
					yaw = lerp_angle(yaw, want, 0.55)
					if absf(angle_difference(yaw, want)) < 0.9:
						pos += to.normalized() * SoiWatch.PACE * dt
			t += dt
	return true


static func _along(way: Array, s: float) -> Vector3:
	s = maxf(0.0, s)
	for i in way.size() - 1:
		var d := (way[i] as Vector3).distance_to(way[i + 1])
		if s <= d and d > 0.001:
			return (way[i] as Vector3).lerp(way[i + 1], s / d)
		s -= d
	return way[-1]


func _leg(from: Vector3, k: int, to: Vector3) -> Array:
	return [from] + LEGS[k] + [to]


# ================================================================ every frame

func tick(delta: float) -> void:
	var from := you()
	for w in droids:
		var near := w.position.distance_to(from) < 40.0
		if w.visible != near:
			w.visible = near
			w.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if near:
			w.tick(delta)
	_grace = maxf(0.0, _grace - delta)
	if done:
		_men(delta)
		return
	_gate_sees(delta)
	var p := you()
	for k in range(HIDES.size() - 1, reached, -1):
		if p.distance_to(HIDES[k][1]) < NEAR or k == HIDES.size() - 1 and p.z < -47.0 and p.x < -13.0:
			reached = k
			break
	if reached == HIDES.size() - 1:
		done = true
	if _quiet > 0.0:
		_quiet -= delta
		if _quiet <= 0.0 and _who != null:
			_droid_says(PUZZLED[times % PUZZLED.size()][0])
	if active:
		_lead(delta, p)
		_men(delta)


## The one ahead: on to the next place when you're with him and it's clear, and
## there a hand up for you, when it's clear for you.
func _lead(delta: float, p: Vector3) -> void:
	if scout == null:
		return
	_look_t -= delta
	_wave_t -= delta
	var last := HIDES.size() - 1
	if scout.busy():
		return
	_still += delta
	if _scout_at <= reached and _scout_at < last:
		var next := mini(reached + 1, last)
		var way := _leg(scout.at(), next, AHEAD[next])
		if _scout_at < reached:
			for k in range(reached, _scout_at, -1):
				way = [scout.at()] + LEGS[k] + way.slice(1)
		if _look_t <= 0.0:
			_look_t = 0.25
			_is_clear = _scout_at < reached or clear(way, scout.pace * 0.9)
		if _is_clear and _still > (0.9 if _scout_at == reached else 0.0):
			_scout_at = next
			_still = 0.0
			_is_clear = false
			scout.go(way.slice(1), deg_to_rad(float(OUT[next])))
			scout.look(Vector3.INF)
		return
	if _scout_at > reached:
		# He's there. He looks out, then round at you, and brings you on.
		if _still < 0.7:
			return
		if _look_t <= 0.0:
			_look_t = 0.3
			_is_clear = clear(_leg(HIDES[reached][1], reached + 1, HIDES[reached + 1][1]))
		var to := p - scout.at()
		if _is_clear and not scout.waving():
			if absf(angle_difference(scout.yaw, atan2(to.x, to.z))) > 0.6:
				scout.face(atan2(to.x, to.z))
			elif _wave_t <= 0.0:
				_wave_t = 3.4
				scout.beckon()
			scout.look(p + Vector3(0, 1.5, 0))
		elif not _is_clear and not scout.waving() and _wave_t < 1.0:
			var out := deg_to_rad(float(OUT[_scout_at]))
			if absf(angle_difference(scout.yaw, out)) > 0.5 and _still > 2.0:
				scout.face(out)
			scout.look(_nearest_droid())


func _nearest_droid() -> Vector3:
	var best := Vector3.INF
	var far := INF
	for w in droids:
		var d := w.position.distance_to(scout.at())
		if d < far:
			far = d
			best = w.position + Vector3(0, 1.4, 0)
	return best


## The one behind: to where you are, a moment after you.
func _men(delta: float) -> void:
	var held := _busy()
	if mate != null:
		if held:
			_held = active      # (once round the gate it's the story that has him, whoever pulls you)
		elif _held:
			# (he had you by the shoulder: from here on he's mine again)
			_held = false
			mate = _hire(_mate_id)
			_mate_at = reached
			_back = true
		if not held and active:
			if _mate_at < reached and not mate.busy():
				var way: Array = [mate.at()]
				for k in range(_mate_at + 1, reached + 1):
					way = way + LEGS[k]
				way = way + [BEHIND[reached]]
				if reached - _mate_at > 1 or clear(way, mate.pace * 0.9, 0.2):
					_mate_at = reached
					_back = false
					mate.go(way.slice(1), deg_to_rad(float(OUT[reached])))
			elif _back and not mate.busy():
				# (he stands where he let go of you: back to his own place, off the wall, once you're not in his way)
				var from := mate.at()
				if you().distance_to(Geometry3D.get_closest_point_to_segment(you(), from, BEHIND[reached])) > 0.62:
					_back = false
					if from.distance_to(BEHIND[reached]) > 0.2:
						mate.go([BEHIND[reached]], deg_to_rad(float(OUT[reached])))
			mate.tick(delta)
	if scout != null and active:
		scout.tick(delta)
