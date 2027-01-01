class_name CineBrief
extends RefCounted
## The briefing before three detachments go down together: the hangar, the
## ring of men round a droid's map, the march aboard and the gunships leaving.
##
## One set and one clock for all of it. The cuts are only the camera's (VIEWS)
## and the light's (LIGHT); at a cut a man may also stand somewhere else or be
## in another clip (PARTS).
##
## Who is in it: in a mission Commander Minks at the map, you beside him and the
## men you send (cast_of); in the story whoever STORY names. The parts are
## called after the mission's cast: "minks" is the one who explains the map,
## "you" the one who speaks to the men and goes with them.
##
## Space: metres, the middle of the ring on the deck at the origin, x to the
## right and z towards whoever looks at the gunship's open side. She stands
## behind the ring, her nose to +x.

const LONG := 68.2
const MUSIC := -13.0            ## the song under the talking (dB)
const CLONE := 1.8

## The camera. Each cut: when it begins, and its keys [second, place, yaw,
## pitch, field of view across the picture] (degrees; yaw 0 looks along -z,
## and more of it turns left).
const VIEWS := [
	[0.0, [[0.1, Vector3(0.2, 1.02, 20.7), -29.7, 1.26, 62.0], [0.83, Vector3(0.2, 1.02, 20.7), -24.0, 1.17, 62.0], [1.33, Vector3(0.2, 1.02, 20.7), -21.0, 1.1, 62.0], [1.83, Vector3(0.2, 1.02, 20.7), -18.0, 1.04, 62.0],
		[2.33, Vector3(0.2, 1.02, 20.7), -14.8, 0.98, 62.0], [2.92, Vector3(0.2, 1.02, 20.7), -11.5, 0.9, 62.0], [3.33, Vector3(0.2, 1.02, 20.7), -9.4, 0.85, 62.0], [3.75, Vector3(0.2, 1.02, 20.7), -7.6, 0.8, 62.0], [4.17, Vector3(0.2, 1.02, 20.7), -6.1, 0.75, 62.0],
		[4.58, Vector3(0.2, 1.02, 20.7), -5.1, 0.73, 62.0], [5.0, Vector3(0.2, 1.02, 20.7), -4.4, 0.73, 62.0], [5.83, Vector3(0.2, 1.02, 20.7), -3.8, 0.73, 62.0], [6.73, Vector3(0.2, 1.02, 20.7), -3.5, 0.73, 62.0]]],
	[6.73, [[7.0, Vector3(0.37, 3.38, 6.96), 0.0, -18.3, 43.0], [8.8, Vector3(-0.49, 2.70, 6.46), -8.0, -15.0, 43.0]]],
	[8.98, [[9.1, Vector3(-0.70, 1.60, 3.85), -7.0, -5.0, 44.6], [13.0, Vector3(-0.77, 1.50, 2.96), -9.0, -4.0, 44.6], [17.8, Vector3(-0.42, 1.44, 2.35), -5.4, -2.0, 44.6]]],
	[18.03, [[18.3, Vector3(-1.41, 1.12, -0.37), -57.0, 8.0, 62.0], [21.0, Vector3(-1.00, 1.36, -0.12), -40.0, -1.0, 62.0], [25.4, Vector3(-0.80, 1.17, -0.14), -37.5, 7.0, 62.0]]],
	[25.78, [[26.0, Vector3(2.12, 1.62, 1.08), 35.0, -7.0, 53.6], [28.9, Vector3(2.02, 1.59, 0.86), 35.0, -7.6, 53.6]]],
	[29.17, [[29.5, Vector3(0.93, 1.22, -1.22), -145.0, 9.4, 46.0], [31.3, Vector3(0.90, 1.23, -1.18), -144.6, 9.0, 46.0]]],
	[31.37, [[31.6, Vector3(-0.92, 1.54, 0.02), -81.0, -4.0, 48.0], [34.9, Vector3(-0.95, 1.47, 0.36), -77.0, -3.0, 48.0]]],
	[35.08, [[35.3, Vector3(2.41, 1.51, 2.04), 40.0, -4.0, 55.5], [41.0, Vector3(1.50, 1.21, 0.64), 36.0, 4.0, 55.5], [44.3, Vector3(1.21, 1.18, 0.30), 33.0, 6.0, 55.5]]],
	[44.52, [[44.8, Vector3(-0.84, 1.53, -1.18), -80.0, 1.0, 37.0], [47.7, Vector3(-0.83, 1.53, -1.185), -79.3, 1.2, 37.0]]],
	[47.93, [[48.2, Vector3(2.14, 1.64, -0.87), 82.0, -6.0, 40.0], [50.4, Vector3(1.74, 1.62, -1.08), 83.0, -5.0, 40.0]]],
	[50.87, [[51.1, Vector3(1.10, 1.53, 3.64), 7.0, -4.0, 43.0], [53.0, Vector3(0.64, 1.42, 3.40), -4.6, -2.0, 43.0], [54.5, Vector3(0.66, 1.42, 3.47), -5.2, -2.8, 43.0], [56.0, Vector3(0.62, 1.28, 3.40), -4.8, 0.2, 43.0], [57.0, Vector3(0.55, 1.15, 3.58), -6.0, 2.0, 43.0], [58.0, Vector3(0.60, 1.15, 4.28), -5.5, 0.4, 43.0], [59.0, Vector3(0.55, 1.12, 5.20), -5.5, 0.6, 43.0]]],
	[59.08, [[59.41, Vector3(17.28, 3.87, 15.22), 45.3, -8.9, 47.4], [60.0, Vector3(18.75, 4.05, 16.95), 45.3, -8.5, 47.4], [60.59, Vector3(19.95, 4.08, 18.40), 45.4, -7.6, 47.4],
		[61.18, Vector3(20.85, 4.00, 19.60), 45.2, -6.6, 47.4], [61.76, Vector3(21.65, 3.98, 20.85), 44.8, -5.9, 47.4], [62.35, Vector3(22.75, 4.02, 22.35), 44.3, -5.4, 47.4],
		[63.0, Vector3(24.15, 4.02, 23.85), 43.8, -4.8, 47.4], [63.6, Vector3(25.35, 3.96, 24.95), 42.6, -4.2, 47.4], [64.0, Vector3(25.95, 3.92, 25.45), 40.6, -3.7, 47.4],
		[64.4, Vector3(26.4, 3.88, 25.75), 38.1, -3.0, 47.4], [65.0, Vector3(26.75, 3.85, 26.0), 33.3, -2.2, 47.4], [65.3, Vector3(26.8, 3.85, 26.05), 29.5, -1.8, 47.4],
		[65.88, Vector3(26.85, 3.85, 26.1), 21.0, -0.9, 47.4], [66.47, Vector3(26.9, 3.85, 26.1), 13.0, 0.4, 47.4], [67.06, Vector3(26.9, 3.85, 26.1), 4.5, 1.5, 47.4],
		[67.65, Vector3(26.9, 3.85, 26.1), -4.0, 2.3, 47.4], [68.2, Vector3(26.9, 3.85, 26.1), -12.0, 3.0, 47.4]]],
]

## Who is in the picture in each cut: [clip, Vector3(x, z, the way he faces in
## degrees: 0 looks along +z, more of it to his left), how far into the clip he
## is as the cut begins, how fast it is played]. A clip that goes somewhere (it
## carries its "root") takes him along from there. Not named: he is not there.
const RING := {
	"minks": ["brief_minks/ring", Vector3(-0.42, -1.22, 8.0)],
	"you": ["brief_you/ring", Vector3(0.52, -1.86, -14.0)],
	"one": ["brief_one/sees", Vector3(1.34, -0.84, -62.0)],
	"two": ["brief_two/listens", Vector3(1.95, 0.10, -102.0)],
	"three": ["brief_one/sees_too", Vector3(-1.29, -0.60, 68.0)],
	"guard": ["brief_two/guards_low", Vector3(-2.18, -1.75, 28.0)],
	"l1": ["brief_two/waits_l", Vector3(-1.72, 0.61, 104.0)],
	"l2": ["brief_two/waits_r", Vector3(-0.94, 2.00, 158.0)],
	"c1": ["brief_two/waits_c", Vector3(0.12, 2.22, 186.0)],
	"r1": ["brief_two/waits_e", Vector3(1.50, 2.25, -92.0)],
}
const SCENE := [
	{"l1": ["brief_two/waits_l", Vector3(-2.42, 0.55, 98.0)],
		"l2": ["brief_two/waits_r", Vector3(-1.64, 1.75, 152.0), 2.0],
		"three": ["brief_one/stands", Vector3(-1.25, -0.55, 70.0)],
		"minks": ["brief_minks/ring", Vector3(-0.83, -1.25, 20.0)],
		"m1": ["brief_two/waits_e", Vector3(-0.13, 1.95, 172.0), 6.0],
		"you": ["brief_you/ring", Vector3(0.34, -1.70, -10.0)],
		"c1": ["brief_two/waits_c", Vector3(0.69, 1.75, 190.0)],
		"one": ["brief_one/listens", Vector3(1.75, -1.00, -60.0)],
		"two": ["brief_two/listens", Vector3(2.24, -0.10, -96.0)],
		"r1": ["brief_two/waits_e", Vector3(2.43, 1.15, -106.0)],
		"guard": ["brief_two/guards", Vector3(3.67, 0.30, -84.0)]},
	RING,
	{"minks": ["brief_minks/points", Vector3(-0.47, -1.04, 22.0)],
		"you": ["brief_you/listens", Vector3(0.57, -1.64, -12.0)],
		"l2": ["brief_two/backs_l", Vector3(-0.90, 1.87, 160.0)],
		"c1": ["brief_two/backs_r", Vector3(0.14, 2.05, 190.0)]},
	{"minks": ["brief_minks/fist", Vector3(-0.48, -1.37, 10.0)],
		"you": ["brief_you/steps", Vector3(0.62, -1.36, -46.0)],
		"one": ["brief_one/comes_up", Vector3(2.08, 0.02, -150.0)]},
	{"guard": ["brief_two/guards", Vector3(-2.15, -1.73, 62.0), 3.0],
		"minks": ["brief_minks/folds", Vector3(-0.51, -1.38, 28.0)],
		"you": ["brief_you/tells", Vector3(0.47, -1.50, 14.0)],
		"one": ["brief_one/listens", Vector3(1.47, -1.02, -70.0), 1.5],
		"two": ["brief_two/leans_in", Vector3(1.89, 0.24, -146.0)]},
	{"two": ["brief_two/hears", Vector3(1.80, 0.13, -146.0)],
		"r1": ["brief_two/waits_e", Vector3(1.68, 1.66, -160.0), 1.0]},
	{"one": ["brief_one/turns", Vector3(1.18, -0.84, -67.0)],
		"two": ["brief_two/asks", Vector3(1.56, 0.18, -104.0)]},
	{"guard": ["brief_two/guards", Vector3(-2.17, -1.89, 58.0), 0.6],
		"three": ["brief_one/stands", Vector3(-1.47, -0.38, 74.0), 2.0],
		"minks": ["brief_minks/orders", Vector3(-0.46, -1.36, 30.0)],
		"you": ["brief_you/watches", Vector3(0.66, -1.31, 14.0)],
		"two": ["brief_two/listens_low", Vector3(1.99, 0.42, -126.0), 5.0],
		"r1": ["brief_two/shoulder", Vector3(1.58, 1.80, -145.0), 1.0]},
	{"minks": ["brief_minks/hears", Vector3(0.30, -1.72, 15.0)],
		"you": ["brief_you/vows", Vector3(1.01, -1.40, -74.0)],
		"one": ["brief_one/listens", Vector3(1.90, -0.93, -67.0), 2.0]},
	{"guard": ["brief_two/guards", Vector3(-2.13, -1.77, 84.0), 5.0],
		"three": ["brief_one/goes", Vector3(-1.21, -0.58, 84.0)],
		"minks": ["brief_minks/answers", Vector3(-0.71, -1.28, 45.0)],
		"you": ["brief_you/sees_off", Vector3(0.63, -1.42, -26.0)]},
	{"minks": ["brief_minks/answers", Vector3(-0.71, -1.28, 45.0), 2.6],
		"you": ["brief_you/boards", Vector3(0.69, -1.46, -10.0)],
		"one": ["brief_one/moves_out", Vector3(1.55, -1.00, -78.0)],
		"three": ["brief_one/follows", Vector3(-0.73, -1.79, 214.0)],
		"two": ["brief_two/boards", Vector3(1.45, 0.24, -145.0)],
		"c1": ["brief_two/c1_out", Vector3(0.34, 1.86, 186.0)],
		"r1": ["brief_two/r1_out", Vector3(1.86, 1.62, -172.0)],
		"m1": ["brief_two/runner_a", Vector3(-2.10, 3.80, 152.0)],
		"m2": ["brief_two/runner_b", Vector3(-1.25, 3.72, 169.0)],
		"l2": ["brief_two/runner_c", Vector3(-2.90, 3.05, 156.0)]},
	{"you": ["brief_you/ring", Vector3(-0.10, -4.45, 40.0)],
		"one": ["brief_two/waits_e", Vector3(0.52, -4.70, 5.0), 3.0],
		"two": ["brief_two/waits_c", Vector3(-0.62, -4.05, 75.0), 2.0]},
]
const LAST := 11
const DOOR_SHUT := 61.6         ## who is aboard is seen until then
const ROLES := ["minks", "you", "one", "two", "three", "guard", "l1", "l2", "c1", "r1", "m1", "m2"]
const LEADERS := ["one", "two", "three"]
## The others' places, the ones that are seen best first.
const OTHERS := ["guard", "r1", "c1", "l2", "l1", "m1", "m2"]
## What a man does who has no such clip.
const STANDS := "gest/idle_neutral"
const LIBS := ["brief_minks", "brief_you", "brief_one", "brief_two"]
const GUNS_AWAY := ["minks", "you", "one", "three"]
## Seconds at which something new comes into the picture (Cinematic's `warm`),
## what costs most first.
const WARM := [1.0, 65.0, 61.9, 59.2, 7.3, 31.6, 51.4, 29.4, 66.0, 7.9, 64.6, 35.3, 18.2]

## The gunship: her middle, her nose turned to +x.
const SHIP_AT := Vector3(1.75, 0.0, -3.9)
const SHIP_UP := -ShipDecks.LAAT_LOW + ShipDecks.LAAT_LIFT
## Her open side: the z of her sill, and from where to where it is open (x).
const SILL_Z := SHIP_AT.z + CineHangar.DOOR_X
const BAY := Vector2(SHIP_AT.x - 1.93, SHIP_AT.x + 0.52)


## What the scene is played with.
class Brief extends RefCounted:
	var s: CineShot
	var t := 0.0
	var men := {}                 ## role -> the man (CineHangar.move_at)
	var who := {}                 ## role -> the trooper he is ({} = nobody in particular)
	var ship: Node3D
	var hall: Node3D              ## the room (BriefHall)
	var map: Node3D               ## the droid and its map (BriefMap)
	var life: Node3D              ## the walkers and whoever else is about (BriefLife)
	var lift: Node3D              ## the gunships, once they move (BriefLift)
	var wings := []               ## the gunship's
	var music := false            ## it brings the theme in itself
	var world := ""               ## where they are going


static func make(opts := {}) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	s.length = LONG
	s.cam.keep_aspect = Camera3D.KEEP_WIDTH
	s.cam.near = 0.08
	s.cam.far = 400.0
	s.sun.visible = false
	s.fill.visible = false
	var b := Brief.new()
	b.s = s
	var kind := String(opts.get("kind", "raid"))
	if STORY.has(kind) and not opts.has("cast"):
		opts = opts.duplicate()
		opts["cast"] = story_cast(kind)
	_room(b, opts)
	_cast(b, opts)
	var lit := _lights(b)
	b.music = opts.has("world")
	b.world = String(opts.get("world", ""))
	var sound := BriefSound.make(s)
	s.says = BriefLines.all(opts.get("lines", BriefLines.by_kind(kind)), b.who, func(role: String) -> Vector3: return _over(b, role))
	s.step(func(t: float, dt: float) -> void:
		b.t = t
		var cut := cut_at(t)
		_people(b, dt)
		_camera(b)
		for part in [b.hall, b.map, b.life, b.lift]:
			part.frame(t, cut, dt, s)
		lit.call(cut)
		(b.hall as BriefHall).expose(s.env)
		sound.frame(b, cut, dt))
	return s


## ---------------------------------------------------------------- the camera

static func cut_at(t: float) -> int:
	var i := 0
	while i + 1 < VIEWS.size() and t >= float(VIEWS[i + 1][0]) - 0.0005:
		i += 1
	return i


## A key's number at `k` (0-4: x, y, z, yaw, pitch; 5: the field of view).
static func _of(key: Array, k: int) -> float:
	return float((key[1] as Vector3)[k]) if k < 3 else float(key[k - 1])


## Where a cut's keys have the camera at `t`: a smooth line through them that
## starts and ends at the pace of its first and last stretch.
static func view_at(keys: Array, t: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := keys.size()
	var i := 0
	while i + 2 < n and t > float(keys[i + 1][0]):
		i += 1
	for k in 6:
		if n == 1:
			out.append(_of(keys[0], k))
			continue
		var t0 := float(keys[i][0])
		var t1 := float(keys[i + 1][0])
		var v0 := _of(keys[i], k)
		var v1 := _of(keys[i + 1], k)
		var here := (v1 - v0) / (t1 - t0)
		var m0 := here
		var m1 := here
		if i > 0:
			m0 = _bend(keys, i, k)
		if i + 2 < n:
			m1 = _bend(keys, i + 1, k)
		if t < t0:
			out.append(v0 + m0 * (t - t0))
			continue
		if t > t1:
			out.append(v1 + m1 * (t - t1))
			continue
		var h := t1 - t0
		var u := (t - t0) / h
		out.append(v0 * (2.0 * u * u * u - 3.0 * u * u + 1.0) + m0 * h * (u * u * u - 2.0 * u * u + u) + v1 * (3.0 * u * u - 2.0 * u * u * u) + m1 * h * (u * u * u - u * u))
	return out


## How fast a number is changing at key `i`: between what it does before and
## after, and not at all where it turns back.
static func _bend(keys: Array, i: int, k: int) -> float:
	var h0 := float(keys[i][0]) - float(keys[i - 1][0])
	var h1 := float(keys[i + 1][0]) - float(keys[i][0])
	var d0 := (_of(keys[i], k) - _of(keys[i - 1], k)) / h0
	var d1 := (_of(keys[i + 1], k) - _of(keys[i], k)) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var w0 := 2.0 * h1 + h0
	var w1 := h1 + 2.0 * h0
	return (w0 + w1) / (w0 / d0 + w1 / d1)


## How long the shutter is open (seconds).
const SHUTTER := 0.025


static func _camera(b: Brief) -> void:
	var keys: Array = VIEWS[cut_at(b.t)][1]
	var v := view_at(keys, b.t)
	var w := view_at(keys, b.t - SHUTTER)
	b.s.smear = Vector2(v[3] - w[3], (v[4] - w[4]) * 16.0 / 9.0) / v[5]
	var cam := b.s.cam
	cam.position = Vector3(v[0], v[1], v[2])
	cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0.0)
	# (a picture wider than 16 to 9 shows more at its sides, not less of their heads)
	var size := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(16.0, 9.0)
	var wide := maxf(size.x / maxf(size.y, 1.0) * 9.0 / 16.0, 1.0)
	cam.fov = v[5] if wide < 1.001 else rad_to_deg(2.0 * atan(tan(deg_to_rad(v[5]) * 0.5) * wide))


## ---------------------------------------------------------------- the people

## Does this mission (Operation.live) get a briefing? It takes three jobs, three
## detachments, and something to say.
static func wanted(live: Dictionary) -> bool:
	if (live.teams as Array).size() != LEADERS.size() or (live.jobs as Array).size() != LEADERS.size():
		return false
	if BriefLines.of(live).size() != BriefLines.WHEN.size():
		push_warning("CineBrief: %s needs %d lines (Operation.OPS, brief)" % [live.kind, BriefLines.WHEN.size()])
		return false
	return true


## Who plays what, for the mission that is on (Operation.live): the leaders of
## its three jobs are the three Minks talks to, and their men have the other
## places, one of each detachment in turn. A place that nobody is left for is
## a plain clone's.
static func cast_of(live: Dictionary) -> Dictionary:
	var out := {}
	var rest := []
	for i in LEADERS.size():
		var j: Dictionary = live.jobs[i]
		out[LEADERS[i]] = j.boss
		rest.append((j.men as Array).filter(func(t): return not is_same(t, j.boss)))
	var n := 0
	for role: String in OTHERS:
		for k in rest.size():
			var from: Array = rest[(n + k) % rest.size()]
			if not from.is_empty():
				out[role] = from.pop_front()
				n += k + 1
				break
	# (whoever stands with his back close to the camera should be a slim one)
	for role: String in AT_THE_CAMERA:
		for other: String in OTHERS:
			if out.has(role) and out.has(other) and not AT_THE_CAMERA.has(other) and _bulk(out[other]) < _bulk(out[role]):
				var his: Dictionary = out[role]
				out[role] = out[other]
				out[other] = his
	return out


const AT_THE_CAMERA := ["c1", "l2", "r1"]
## Who goes aboard last, seen from the wide shot: the right one and the left one.
const LAST_TWO := ["r1", "c1"]


## The story's own briefings, by the scene's kind: part -> who plays it (Cast).
## "convoy": the Admiral sends the 77th to get you out of your pod.
const STORY := {
	"convoy": {"minks": "jorgensen", "you": "minks", "one": "pike", "two": "rook", "three": "uro",
		"guard": "tessek", "r1": "sully", "c1": "crowe", "l2": "finch", "l1": "starrs", "m1": "torque", "m2": "plasma"},
}
## The regiment of whoever else is about in them.
const STORY_REG := "77"


## Who plays what in one of the story's, as cast_of() has it for a mission.
static func story_cast(kind: String) -> Dictionary:
	var out := {}
	var who: Dictionary = STORY.get(kind, {})
	for role: String in who:
		var info := Cast.info(who[role])
		out[role] = {"cast": who[role], "name": info.name, "rank": info.rank, "role": info.role}
	return out


## How broad a man's back is: 0 his armour alone, 1 a pack on it, 2 a poncho or
## something that sticks out.
static func _bulk(t: Dictionary) -> int:
	var b := Bodygroups.of(t)
	if b.poncho or String(b.back) in ["radio", "jet", "cody", "rocket"]:
		return 2
	return 0 if String(b.back) == "none" else 1


const KIT := "clone_unassigned:"


## A trooper's look for the briefing: they are about to leave, so everybody has
## his helmet on. `slim`: without what would hide the others from the camera.
static func _kitted(look: String, slim: bool) -> String:
	if not look.begins_with(KIT):
		return look
	var b := Bodygroups.decode(look.trim_prefix(KIT))
	b.helmet = true
	# (in front of the camera it stands right across whoever is behind him)
	b.antenna = false
	if slim and (b.poncho or String(b.back) != "pack"):
		b.poncho = false
		b.back = "none"
	return KIT + Bodygroups.encode(b)


## What a role looks like, by the trooper who plays it.
static func _look(opts: Dictionary, role: String) -> String:
	var t: Dictionary = (opts.get("cast", {}) as Dictionary).get(role, {})
	if t.has("cast") and GUNS_AWAY.slice(0, 2).has(role):
		return Cast.look_of(t.cast)
	# (what they do with a rifle is made for the carbine)
	return _kitted(Guns.plain(TrooperRig.look_for(t if not t.is_empty() else PLAIN)), AT_THE_CAMERA.has(role))


static func _cast(b: Brief, opts: Dictionary) -> void:
	var given: Dictionary = opts.get("cast", {})
	for role: String in ROLES:
		var t: Dictionary = given.get(role, {})
		var look := ""
		if role == "minks" and t.is_empty():
			look = Cast.look_of("minks", true)
		elif role == "you" and t.is_empty():
			look = LiveLooks.you()
		else:
			look = _look(opts, role)
		b.who[role] = t
		var m := _man(b, look, not GUNS_AWAY.has(role))
		(m.rig as Node).set_meta("role", role)
		m["dark"] = look.begins_with(KIT) and Bodygroups.reg_of(String(Bodygroups.decode(look.trim_prefix(KIT)).armour)) == "83" and role != "you"
		b.men[role] = m
		m["cut"] = -1
		for i in SCENE.size():
			var part: Array = (SCENE[i] as Dictionary).get(role, [])
			if part.is_empty():
				continue
			(m.parts as Dictionary)[i] = _leg(part, float(VIEWS[i][0]), float(b.men.size()))


## A clone without a name: plain armour, nobody's colours.
const PLAIN := {"name": "Trooper", "rank": "private", "role": ""}


## The same in a regiment's paint ("" = nobody's).
static func plain(reg: String) -> Dictionary:
	return PLAIN if reg == "" else PLAIN.merged({"reg": reg})


## One man's part in a cut as CineHangar.move_at plays it.
static func _leg(part: Array, t0: float, own: float) -> Dictionary:
	var clip := String(part[0])
	var at: Vector3 = part[1]
	var from := float(part[2]) if part.size() > 2 else 0.0
	var rate := float(part[3]) if part.size() > 3 else 1.0
	var base := CineHangar._at(at.x, at.y, deg_to_rad(at.z), SHIP_UP + CineLaat.FLOOR if t0 >= float(VIEWS[LAST][0]) else 0.0)
	var a := CineSteps._clip(clip)
	if a == null:
		return {"kind": "stand", "clip": STANDS, "t0": t0, "at": base, "phase": 1.37 * own, "blend": 0.0}
	if a.has_meta("root"):
		return {"kind": "clip", "clip": clip, "t0": t0, "t1": t0 + (a.length - from) / rate, "rate": rate, "c0": from, "c1": a.length - 0.001, "base": base, "blend": 0.0}
	return {"kind": "stand", "clip": clip, "t0": t0, "at": base, "rate": rate, "phase": from - t0 * rate, "blend": 0.0}


## Where the box of what he says hangs: over his head.
static func _over(b: Brief, role: String) -> Vector3:
	if role == "pilot":
		# (the one in the front seat)
		return b.lift.near.global_transform * (BriefLift.FRONT_SEAT + Vector3(0.0, 1.3, 0.0))
	return (b.men[role].rig as TrooperRig).bone_pos("head") + Vector3(0.0, 0.34, 0.0)


static func _man(b: Brief, look: String, armed := true) -> Dictionary:
	var rig := TrooperRig.create(CLONE, Color.WHITE, look, armed)
	rig.anim_set = "loco"
	rig.libs = LIBS
	rig.head_free = 0.0
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.5
	b.s.add_child(rig)
	var feet := CineSteps.Feet.new(rig, b.s)
	feet.ground = Callable(CineBrief, "step_at")
	feet.over = Callable(CineBrief, "over_step")
	feet.whole = true
	return {"rig": rig, "feet": feet, "legs": [], "leg": 0, "feet_from": 0.0, "parts": {}}


## How high what a man treads on is at (x, z): the hangar's deck, and the
## gunship's bay floor inside her sill, whose rounded edge runs a little slanted.
static func deck_at(x: float, z: float) -> float:
	return _tread(x, z, SHIP_UP + CineLaat.FLOOR)


## The same for the men round the map, who go aboard where her floor is a step
## up from the deck.
static func step_at(x: float, z: float) -> float:
	return _tread(x, z, STEP)


const STEP := SHIP_UP + CineLaat.FLOOR - BriefLift.SUNK
const EDGE := -2.28             ## where her floor ends, at x = 0 ...
const SLANT := -0.092           ## ... and how much further in for each metre to the right
const ROUND := 0.06             ## how far out her sill is round


static func _tread(x: float, z: float, up: float) -> float:
	if x < BAY.x - 1.0 or x > BAY.y + 0.5:
		return 0.0
	return up * clampf(1.0 - (z - EDGE - SLANT * x) / ROUND, 0.0, 1.0)


## How high a boot in the air has to be on its way over her sill: it goes up
## over the last stretch of deck.
const BEFORE := 0.30


static func over_deck(x: float, z: float) -> float:
	return _above(x, z, SHIP_UP + CineLaat.FLOOR)


static func over_step(x: float, z: float) -> float:
	return _above(x, z, STEP)


static func _above(x: float, z: float, up: float) -> float:
	if x < BAY.x - 1.0 or x > BAY.y + 0.5:
		return 0.0
	var out := z - EDGE - SLANT * x
	return (up + 0.015 * TrooperRig.ease(out, -0.25, 0.0)) * (1.0 - TrooperRig.ease(out, ROUND, ROUND + BEFORE))


## Clips whose boots already are where they tread, the step up included. Held to
## the deck as well, a boot that rolls onto its toe would pull the leg straight.
const ON_THEIR_WAY := ["brief_two/boards", "brief_two/c1_out", "brief_two/r1_out", "brief_two/runner_a", "brief_two/runner_b", "brief_two/runner_c", "brief_you/boards", "brief_one/moves_out", "brief_one/follows", "brief_one/goes", "brief_one/comes_up"]


static func _people(b: Brief, dt: float) -> void:
	var cut := cut_at(b.t)
	for role: String in b.men:
		var m: Dictionary = b.men[role]
		var rig: TrooperRig = m.rig
		var parts: Dictionary = m.parts
		rig.visible = parts.has(cut) and b.t < DOOR_SHUT
		rig.process_mode = Node.PROCESS_MODE_INHERIT if rig.visible else Node.PROCESS_MODE_DISABLED
		if not rig.visible:
			m.cut = -1
			continue
		if int(m.cut) != cut:
			# (a cut: nothing of him goes over from what he did before it)
			m.cut = cut
			m.legs = [parts[cut]]
			m.leg = 0
			for k in ["y", "y_t0", "y_w", "vy", "sink", "sink_t"]:
				m.erase(k)
			(m.feet as CineSteps.Feet).let_go()
			(m.feet as CineSteps.Feet).ground = Callable(CineBrief, "deck_at" if cut == LAST else "step_at")
			m["feet_from"] = 1.0e9 if ON_THEIR_WAY.has(String(parts[cut].clip)) else 0.0
			if rig._player != null:
				rig._player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				rig._player.stop(true)
		else:
			# (his clip is moved on before he is put where it has him, and
			# poses him afresh when the clock stands still)
			rig._player.advance(maxf(dt, 0.0))
		CineHangar.move_at(b.t, m, dt)
		var clip := String(m.legs[0].clip)
		if rig.armed and CineMoves.note(clip, "gun") != null:
			# (Stretches of it he has the rifle in one hand.)
			rig.one_hand_w = CineMoves._line(CineMoves.note(clip, "alone", [[0.0, 0.0]]), rig.clip_time())
			CineMoves.rifle(rig, clip, 0.0, 1.0e6, 0.3, true)


## ---------------------------------------------------------------- the room

static func _room(b: Brief, opts: Dictionary) -> void:
	var kind := String(opts.get("kind", "raid"))
	var s := b.s
	s.env.background_color = Color("06070a")
	s.env.ambient_light_color = Color("39424f")
	s.env.ambient_light_energy = 0.8
	s.env.tonemap_mode = Environment.TONE_MAPPER_AGX
	s.env.tonemap_exposure = 1.3
	# (its blacks are never quite black, and its colours are held back)
	var tint := Gradient.new()
	tint.set_color(0, Color(0.024, 0.024, 0.029))
	tint.set_color(1, Color(0.97, 0.975, 0.98))
	var grade := GradientTexture1D.new()
	grade.gradient = tint
	s.env.adjustment_enabled = true
	s.env.adjustment_saturation = 0.88
	s.env.adjustment_color_correction = grade
	b.ship = CineLaat.gunship([])
	b.ship.rotation.y = -PI * 0.5
	b.ship.position = SHIP_AT + Vector3(0.0, SHIP_UP, 0.0)
	s.add_child(b.ship)
	CineKit.throttle(b.ship, 0.0)
	b.wings = _wings_apart(b.ship)
	b.hall = BriefHall.make()
	b.map = BriefMap.make(kind)
	b.life = BriefLife.make(LAST_TWO.map(func(role: String) -> String: return _look(opts, role)), plain(STORY_REG if STORY.has(kind) else ""))
	b.lift = BriefLift.make(b.ship)
	for part: Node3D in [b.hall, b.map, b.life, b.lift]:
		s.add_child(part)


## Her wings hang over the ring, in front of the men: they are meshes of their
## own here and only drawn in the two wide shots. Returns them. (Ship space:
## x across her, y up, z towards her tail.)
static func _wings_apart(ship: Node3D) -> Array:
	return BriefLift.apart(ship, func(p: Vector3, q: Vector3, r: Vector3) -> bool:
		var x := minf(absf(p.x), minf(absf(q.x), absf(r.x)))
		return x > 3.85 or x > 1.95 and minf(p.y, minf(q.y, r.y)) > 0.9 and minf(p.z, minf(q.z, r.z)) > 2.2, "Wing")


## ---------------------------------------------------------------- the light

## The gunship is on this layer as well, so that a lamp can leave her out of
## the shadows it throws (her wing hangs over the ring) and of its light.
const SHIP_LAYER := 1 << 18

## How each cut is lit: key [place, what it is aimed at, its colour, strength,
## the angle of its cone], rim [place, aim, colour, strength], hull [strength
## of the light on the gunship behind them], around [colour and strength of
## the light from everywhere], and how bright the picture is.
const LIGHT := [
	{"key": [Vector3(0.0, 6.8, 1.6), Vector3(0.0, 0.0, -0.3), "fff6e6", 6.0, 27.0], "rim": [Vector3(3.5, 4.0, -5.0), Vector3(0, 1.0, 0), "cfe0ff", 0.0], "hull": 0.6, "slab": [Vector3(5.0, 8.0, 4.0), Vector3(2.6, 1.5, -2.8), 20.0]},
	{"key": [Vector3(0.1, 6.6, 1.2), Vector3(0.1, 0.0, -0.5), "f3f3f2", 1.9, 22.0], "rim": [Vector3(3.0, 4.5, -3.0), Vector3(0, 1.0, 0.6), "c4d6f5", 0.63], "hull": 0.55, "slab": [Vector3(4.5, 6.0, 4.0), Vector3(2.9, 1.7, -2.6), 20.0], "exposure": 0.95, "around": ["39424f", 0.20]},
	{"key": [Vector3(-2.4, 4.6, 1.0), Vector3(0.1, 1.0, -1.3), "f6f1e8", 2.0, 24.0], "rim": [Vector3(2.6, 4.2, -2.6), Vector3(0, 1.3, 0.8), "bcd0f2", 0.50], "hull": 0.8, "slab": [Vector3(4.2, 5.0, 3.5), Vector3(3.0, 1.7, -2.6), 18.0], "exposure": 0.85, "around": ["35404f", 0.20]},
	{"key": [Vector3(-2.6, 3.6, 0.6), Vector3(-0.35, 1.2, -1.35), "ffedcf", 1.87, 16.0], "rim": [Vector3(1.8, 3.4, -3.0), Vector3(0, 1.4, -1.4), "a9c4ee", 0.48], "hull": 0.65, "slab": [Vector3(1.5, 5.0, 3.5), Vector3(2.4, 1.6, -2.0), 26.0], "exposure": 0.75, "around": ["303a4a", 0.24]},
	{"key": [Vector3(-0.9, 4.2, 1.6), Vector3(0.0, 1.2, -1.4), "dfe9ff", 1.76, 26.0], "rim": [Vector3(3.4, 3.8, -1.6), Vector3(1.2, 1.4, -1.0), "b9cdf0", 0.40], "hull": 0.68, "exposure": 0.88, "around": ["35404f", 0.28]},
	{"key": [Vector3(0.6, 4.4, -1.8), Vector3(1.8, 1.3, 0.2), "f1f4fb", 0.95, 13.0], "rim": [Vector3(3.6, 3.6, 1.8), Vector3(1.8, 1.4, 0.2), "c0d2f2", 0.48], "hull": 1.27, "exposure": 0.45, "around": ["303a48", 0.26]},
	{"key": [Vector3(-0.9, 3.6, 0.6), Vector3(1.4, 2.0, -0.35), "f8f4ec", 2.8, 15.0], "rim": [Vector3(3.4, 3.4, -2.2), Vector3(1.6, 1.4, -0.4), "b4caf0", 0.48], "hull": 1.63, "exposure": 0.46, "around": ["35404f", 0.24]},
	{"key": [Vector3(0.9, 4.4, 1.0), Vector3(0.0, 1.2, -1.3), "e9eefa", 1.70, 21.0], "rim": [Vector3(-3.0, 3.6, -3.0), Vector3(-0.2, 1.4, -1.2), "b4c8ea", 0.56], "hull": 0.61, "exposure": 0.78, "around": ["2f3947", 0.26]},
	{"key": [Vector3(-2.2, 3.4, -2.6), Vector3(0.5, 1.3, -1.3), "ffeedd", 1.26, 28.0], "rim": [Vector3(1.6, 3.2, 0.8), Vector3(0.5, 1.4, -1.3), "7fb2ff", 1.00], "hull": 0.77, "exposure": 0.70, "around": ["303a4a", 0.28]},
	{"key": [Vector3(1.4, 4.0, 0.9), Vector3(-0.72, 1.4, -1.3), "f3ede2", 1.75, 14.0], "rim": [Vector3(-2.8, 3.4, -3.0), Vector3(-0.6, 1.4, -1.2), "aac4ee", 0.70], "hull": 0.77, "exposure": 0.60, "around": ["303a48", 0.28]},
	{"key": [Vector3(0.4, 6.0, 2.4), Vector3(0.6, 0.6, -0.8), "eeeeea", 0.80, 32.0], "rim": [Vector3(3.4, 4.2, -2.4), Vector3(0.6, 1.2, 0), "c8d2e2", 0.45], "hull": 0.80, "exposure": 0.75, "around": ["3a3b3d", 0.30]},
	{"key": [Vector3(2.4, 7.0, 0.8), Vector3(1.6, 0.0, -1.4), "f6f3ec", 14.0, 24.0], "rim": [Vector3(3.5, 4.0, -5.0), Vector3(0, 1.0, 0), "cfe0ff", 0.0], "hull": 0.60},
]


## A lamp for the hooded one alone, who is hard to see in the dark: how far
## round him it hangs from the camera's side and how high (degrees), its colour
## and strength.
const YOU_LAYER := 1 << 19
const ON_YOU := {
	1: [-60.0, 55.0, "ecdcc8", 1.8],
	2: [-70.0, 50.0, "ecdcc8", 3.2],
	3: [-75.0, 50.0, "f3dcc0", 3.0],
	4: [-70.0, 50.0, "ecdcc8", 2.6],
	7: [-80.0, 50.0, "e8dfd2", 2.6],
	8: [-28.0, 30.0, "f6dcc0", 2.6],
	9: [-68.0, 20.0, "f0dcc6", 4.5],
	10: [-25.0, 35.0, "f0e2d0", 1.2],
}
## The same for a leader in the 83rd's dark kit, in the cuts where he is one of
## those it is about: who, and the lamp.
const DARK_LAYER := 1 << 20
const ON_DARK := {
	1: ["one", -30.0, 35.0, "dfe6f2", 2.0],
	3: ["one", 20.0, 30.0, "dfe6f2", 1.6],
	4: ["two", 40.0, 40.0, "dfe6f2", 1.0],
	5: ["two", -35.0, 30.0, "e6ebf4", 5.0],
	6: ["two", -35.0, 30.0, "dfe8f8", 4.0],
	7: ["three", -40.0, 30.0, "dfe8f8", 2.5],
	8: ["one", -35.0, 30.0, "e6ebf4", 3.0],
	9: ["three", -40.0, 30.0, "e6ebf4", 3.0],
	10: ["two", -20.0, 40.0, "e6e6e2", 1.5],
}
## And for the rifles in the close shots, which are black on black without.
const GUN_LAYER := 1 << 21
const ON_GUNS := {5: 2.6, 6: 3.5, 7: 2.0}
const BEFORE_MAP := 4.8
## What the camera's own side is lit with, for the backs that are near it.
const NEAR_SIDE := {1: 0.4, 2: 0.20, 4: 0.12, 7: 0.10, 10: 0.20}
## So much more of it for whoever stands there in the 83rd's dark kit.
const DARK_SIDE := {2: 0.9, 7: 0.5, 10: 1.6}


static func _lamp(b: Brief, called: String, reach: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = called
	l.spot_range = reach
	b.s.add_child(l)
	return l


static func _aim(l: SpotLight3D, how: Array) -> void:
	l.light_color = Color(String(how[2]))
	l.light_energy = float(how[3])
	l.visible = l.light_energy > 0.0
	l.look_at_from_position(how[0], how[1], Vector3.UP if absf((how[1] - how[0]).normalized().y) < 0.99 else Vector3.BACK)


## Hangs a lamp before a man: [how far round him from the camera's side, how high
## (degrees), its colour, its strength].
static func _beside(l: OmniLight3D, b: Brief, role: String, on: Array) -> void:
	var head := (b.men[role].rig as TrooperRig).bone_pos("head")
	var to := b.s.cam.position - head
	to.y = 0.0
	var up := deg_to_rad(on[1])
	l.position = head + (to.normalized() * cos(up)).rotated(Vector3.UP, deg_to_rad(on[0])) * 1.6 + Vector3.UP * 1.6 * sin(up)
	l.light_color = Color(String(on[2]))
	l.light_energy = float(on[3])


## Returns what puts the lamps where a cut has them.
static func _lights(b: Brief) -> Callable:
	for mi: MeshInstance3D in b.ship.find_children("*", "MeshInstance3D", true, false):
		mi.layers = SHIP_LAYER
	var key := _lamp(b, "Key", 20.0)
	key.shadow_enabled = true
	key.shadow_caster_mask = 0xFFFFFFFF & ~SHIP_LAYER
	key.light_cull_mask = 0xFFFFFFFF & ~SHIP_LAYER
	key.shadow_blur = 1.4
	key.spot_attenuation = 0.8
	key.spot_angle_attenuation = 1.0
	var rim := _lamp(b, "Rim", 12.0)
	rim.light_cull_mask = 0xFFFFFFFF & ~SHIP_LAYER
	rim.spot_angle = 48.0
	rim.light_specular = 0.7
	var hull := _lamp(b, "Hull", 22.0)
	hull.light_cull_mask = SHIP_LAYER
	hull.spot_angle = 52.0
	hull.spot_attenuation = 0.6
	var own := OmniLight3D.new()
	own.name = "OnYou"
	own.omni_range = 4.0
	own.light_cull_mask = YOU_LAYER
	own.light_specular = 0.4
	b.s.add_child(own)
	var you: TrooperRig = b.men.you.rig
	for mi in you.find_children("*", "VisualInstance3D", true, false):
		(mi as VisualInstance3D).layers = YOU_LAYER
	var dark := OmniLight3D.new()
	dark.name = "OnDark"
	dark.omni_range = 3.2
	dark.light_cull_mask = DARK_LAYER
	dark.light_specular = 0.5
	b.s.add_child(dark)
	var guns := OmniLight3D.new()
	guns.name = "OnGuns"
	guns.omni_range = 4.0
	guns.light_color = Color("cfdcf2")
	guns.light_cull_mask = GUN_LAYER
	guns.light_specular = 1.0
	b.s.add_child(guns)
	for role: String in b.men:
		var m: Dictionary = b.men[role]
		if m.dark:
			for mi in (m.rig as Node).find_children("*", "VisualInstance3D", true, false):
				(mi as VisualInstance3D).layers |= DARK_LAYER
	var fill := OmniLight3D.new()
	fill.name = "NearSide"
	fill.omni_range = 4.5
	fill.light_color = Color("ece5da")
	fill.light_cull_mask = 0xFFFFFFFF & ~SHIP_LAYER
	fill.light_specular = 0.2
	b.s.add_child(fill)
	var dim := fill.duplicate() as OmniLight3D
	dim.name = "DarkSide"
	dim.light_cull_mask = DARK_LAYER
	dim.light_specular = 0.3
	b.s.add_child(dim)
	var any_dark := AT_THE_CAMERA.any(func(role: String) -> bool: return bool(b.men[role].dark))
	# The light on the deck in the middle of the ring, with their shadows in it.
	var pool := _lamp(b, "Pool", 16.0)
	pool.shadow_enabled = true
	pool.shadow_caster_mask = 0xFFFFFFFF & ~SHIP_LAYER
	pool.light_cull_mask = BriefHall.DECK_LAYER
	pool.shadow_blur = 1.2
	pool.spot_angle = 18.0
	pool.spot_angle_attenuation = 1.5
	pool.light_color = Color("f3f3f2")
	pool.look_at_from_position(Vector3(0.1, 6.6, 0.3), Vector3(0.0, 0.0, -0.6), Vector3.BACK)
	var lit := [-1]
	return func(cut: int) -> void:
		pool.visible = cut == 1
		if cut == 1:
			# (the hall's own lamp is on them until the droid throws its map)
			var on := 1.0 - TrooperRig.ease(b.t, 7.2, 7.7)
			key.light_energy = lerpf(float(LIGHT[1].key[3]), BEFORE_MAP, on)
			pool.light_energy = lerpf(60.0, 300.0, on)
			fill.light_energy = lerpf(NEAR_SIDE[1], 0.6, on)
		fill.visible = NEAR_SIDE.has(cut)
		if fill.visible:
			if cut != 1:
				fill.light_energy = NEAR_SIDE[cut]
			fill.position = Vector3(-0.3, 3.6, 4.2) if cut == 1 else b.s.cam.position + b.s.cam.basis * Vector3(-0.5, 0.9, 0.6)
		dim.visible = any_dark and DARK_SIDE.has(cut)
		if dim.visible:
			dim.light_energy = DARK_SIDE[cut]
			dim.position = fill.position
		own.visible = ON_YOU.has(cut)
		if own.visible:
			_beside(own, b, "you", ON_YOU[cut])
		dark.visible = ON_DARK.has(cut) and bool(b.men[ON_DARK[cut][0]].dark)
		if dark.visible:
			_beside(dark, b, ON_DARK[cut][0], (ON_DARK[cut] as Array).slice(1))
		guns.visible = ON_GUNS.has(cut)
		if guns.visible:
			guns.light_energy = ON_GUNS[cut]
			guns.position = b.s.cam.position + b.s.cam.basis * Vector3(-0.9, 0.7, 0.2)
		if int(lit[0]) == cut:
			return
		lit[0] = cut
		for role: String in b.men if guns.visible else {}:
			var gun := (b.men[role].rig as TrooperRig).gun_node()
			for mi in gun.find_children("*", "VisualInstance3D", true, false) if gun != null else []:
				(mi as VisualInstance3D).layers |= GUN_LAYER
		var how: Dictionary = LIGHT[cut]
		for w: MeshInstance3D in b.wings:
			w.visible = cut == LAST
		_aim(key, how.key)
		# (her roof keeps it off the men who are aboard)
		key.shadow_caster_mask = 0xFFFFFFFF if cut == 10 else 0xFFFFFFFF & ~SHIP_LAYER
		if cut == 1:
			key.light_energy = BEFORE_MAP
		key.spot_angle = float(how.key[4])
		key.spot_angle_attenuation = 0.5 if cut == 6 else 1.0
		key.shadow_blur = 4.0 if cut == 6 else 1.4
		_aim(rim, how.rim)
		var slab: Array = how.get("slab", [Vector3(1.0, 8.5, 5.5), Vector3(2.0, 1.6, -3.6), 52.0])
		var shaft: Array = BriefLift.SHAFT.get(cut, [slab[0], slab[1], "f0e6d8" if cut == 0 else "b4caf2" if cut in [1, 2, 3, 6] else "cddaf0", 5.0 * float(how.hull), slab[2], 1.0])
		_aim(hull, shaft)
		hull.spot_angle = shaft[4]
		hull.spot_angle_attenuation = shaft[5]
		if how.has("around"):
			var env := b.s.env
			env.ambient_light_color = Color(String(how.around[0]))
			env.ambient_light_energy = float(how.around[1])
			env.tonemap_exposure = float(how.exposure)
			# (the hall's air: what is far off goes grey)
			env.fog_enabled = true
			env.fog_light_color = Color("3b3e45")
			env.fog_light_energy = 0.8 / float(how.exposure)
			env.fog_density = 0.013
			env.fog_sky_affect = 0.0
			env.glow_enabled = true
			env.glow_intensity = 0.5
			env.glow_bloom = 0.02
			env.glow_hdr_threshold = 1.0
