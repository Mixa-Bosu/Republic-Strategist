class_name VetPortLife
extends RefCounted
## The people in the street who have nothing to do with you: some walk their
## rounds, some talk, sit, drink tea, sweep. Nobody looks at you twice; once,
## most of them do.
##
##   var life := VetPortLife.new(place, town)
##   life.walker("miner", [Vector3(...), ...], "tired", 0.3)
##   life.stander("girl", at, yaw, [["life/talking", 5, 9], ...])
##   life.sitter("old", at, yaw, 0.42)
##   life.tick(delta)
##
## They step round you and round each other, and stop if they can't. Everybody
## is something you can't walk through (in the place's `movers`, moved along
## with him). Their boots, their turns and where they look are CrewBody's work,
## as the crew's are.

const G := CrewLife.GAITS
const RING := 0.26                      # how high the ring of a bar stool is

class Man:
	var rig: TrooperRig
	var circle: Array = []              # his place in the walker's floor plan
	var path: Curve3D
	var at := 0.0                       # metres along it
	var pace := 1.1
	var gait := "easy"
	var speed := 0.0
	var goes := 0.0                     # ... and how fast he really gets on
	var side := 0.0                     # how far he has stepped aside
	var lane := 0.0                     # and where he walks when nobody is there
	var walls := {}                     # what stands beside his path, by the half metre (_walls)
	var lift := [0.0, 0.0]              # how high his boots go, one and the other, for a kerb
	var with: Man                       # the one he walks with
	var to: Man                         # and the one he talks to, if he stands or sits
	var body: CrewBody
	var cycle: Array = []               # what he does while he stands: [[clip, shortest, longest], ...]
	var next := 0
	var left := 0.0                     # seconds till the next of them
	var clip := ""
	var sits := false
	var hangs := 0.0                    # how much wider he is for what hangs from his hand
	var stage: Object                   # the scene player's hold on him, if he's one of the story's men (LiveMan)
	var spoke := 0.0
	var behind := 0.0
	var yaw := 0.0
	var seen := 0.0                     # how long he has looked at you
	var stares := false
	var busy := false                   # something else moves his head
	var glance := 0.0                   # seconds till he looks at his friend again, or away
	var minds := false
	var work := Vector3.INF             # what his hands are at (world)
	var held := false                   # stands still for you
	var waits := 0.0                    # ... and for how long already
	var rests := 1                      # posed every so many frames
	var owed := 0.0                     # seconds he hasn't been posed for
	var wide := 0.24
	var far := 60.0                     # from here on he isn't drawn (INF: the story's)

var place: Node3D
var town: VetPortTown
var men: Array[Man] = []
var others: Array = []                  # rigs they make way for (your two)
var story := {}                         # id -> Man: those the scene player may speak through
var _rng := RandomNumberGenerator.new()
var _eye := Vector3.ZERO
var _ahead := Vector3.FORWARD
var _frame := 0
var _droids: VetPortDroids
var _kinds := {}                         # how many of a kind there are: the second one wears other colours


func _init(to: LivePlace, on: VetPortTown) -> void:
	place = to
	town = on
	_rng.seed = 8


## The droids of the street (VetPortDroids), who live with them.
func droids() -> VetPortDroids:
	if _droids == null:
		_droids = VetPortDroids.new(self)
	return _droids


## Everybody else who is about, as things to call one a frame (VetPortCrowd).
func crowd(_of: Node = null) -> Array:
	return VetPortCrowd.crowd(self, town)


func ground(p: Vector3) -> float:
	return town.floor_at(Vector2(p.x, p.z))


func tread(p: Vector3) -> float:
	return town.tread_at(Vector2(p.x, p.z))


func _make(kind: String, at: Vector3, yaw: float) -> Man:
	var m := Man.new()
	_kinds[kind] = int(_kinds.get(kind, -1)) + 1
	m.rig = VetFolk.kind(place, at, yaw, kind, _kinds[kind])
	_known(m)
	return m


func _known(m: Man, r := 0.24) -> void:
	_body(m)
	for g: GeometryInstance3D in m.rig.find_children("*", "GeometryInstance3D", true, false):
		g.lod_bias = 0.8
	VetFolk.snug(m.rig)
	VetPortAfter.clear(m.rig, func() -> bool: return m.sits)
	m.circle = [Vector2(m.rig.position.x, m.rig.position.z), r]
	m.wide = r
	(place as LivePlace).movers.append(m.circle)
	men.append(m)


## What keeps his boots where he put them and turns his head. (The scene player
## gives the story's men new ones.)
func _body(m: Man) -> CrewBody:
	if m.body == null or not is_instance_valid(m.body):
		m.body = null
		var sk := m.rig.skeleton()
		for c in sk.get_children():
			if c is CrewBody and not c.is_queued_for_deletion():
				m.body = c
		if m.body == null:
			m.body = CrewBody.on_rig(m.rig)
		VetPortAfter.in_order(sk)
	return m.body


## Round and round along these points. gait: one of the crew's walks. from: how
## far round he is when you come (0 to 1). with: the one he keeps up with.
func walker(kind: String, points: Array, gait: String, pace: float, from := 0.0, with: Man = null, behind := 0.0, lane := 0.0) -> Man:
	var m := _make(kind, points[0], 0.0)
	if with == null:
		m.path = Curve3D.new()
		m.path.bake_interval = 0.25
		var n := points.size()
		for i in n:
			var p: Vector3 = points[i]
			var a: Vector3 = points[(i + n - 1) % n]
			var b: Vector3 = points[(i + 1) % n]
			var r := minf(2.4, minf(p.distance_to(a), p.distance_to(b)) * 0.45)
			# (a corner becomes a bend)
			var p0 := p + (a - p).normalized() * r
			var p1 := p + (b - p).normalized() * r
			m.path.add_point(p0, Vector3.ZERO, (p - p0) * 0.55)
			m.path.add_point(p1, (p - p1) * 0.55, Vector3.ZERO)
		m.path.add_point(m.path.get_point_position(0), Vector3.ZERO, Vector3.ZERO)
		m.at = from * m.path.get_baked_length()
	else:
		m.path = with.path
		m.with = with
		m.behind = behind
		m.at = fposmod(with.at - behind, m.path.get_baked_length())
	m.gait = gait
	m.pace = pace
	m.speed = pace
	m.lane = lane
	m.side = lane
	m.rig.play_anim("walk/" + gait, 0.0)
	m.body.walking = true
	_step(m, 0.0, true)
	VetPortAfter.on(m.rig, func(delta: float) -> void: VetPortAfter.treads(m.rig, m.lift, func(p: Vector3) -> float: return tread(place.to_local(p)), delta))
	return m


## Somebody who stands about. cycle: [[clip, shortest, longest], ...]
func stander(kind: String, at: Vector3, yaw: float, cycle: Array) -> Man:
	at.y = ground(at)
	var m := _make(kind, at, yaw)
	m.yaw = deg_to_rad(yaw)
	does(m, cycle)
	return m


## From now on he does these, one after another.
func does(m: Man, cycle: Array, blend := 0.0) -> void:
	m.cycle = cycle
	m.next = _rng.randi() % cycle.size()
	_does_next(m, blend)


func _does_next(m: Man, blend: float) -> void:
	var e: Array = m.cycle[m.next % m.cycle.size()]
	m.next += 1
	m.clip = e[0]
	if m.clip == "gest/weight_shift":
		# (from one leg to the other and no further: it doesn't go round)
		m.left = 9.42 - 0.7
		m.rig.play_anim(m.clip, blend, 0.0)
	else:
		m.left = _rng.randf_range(float(e[1]), float(e[2]))
		m.rig.play_anim(m.clip, blend, _rng.randf())
	m.rig.clip_speed(1.0)


## Two who talk to each other: when they don't look at you they look at him.
static func pair(a: Man, b: Man) -> void:
	a.to = b
	b.to = a


## And somebody who sits: at = under him, high = the seat over the ground.
func sitter(kind: String, at: Vector3, yaw: float, high: float, cycle := [["sitting_idle", 9.0, 16.0], ["sitting_talking", 4.0, 7.0]]) -> Man:
	at.y = ground(at)
	var m := _make(kind, at, yaw)
	m.yaw = deg_to_rad(yaw)
	m.sits = true
	seat(m.rig, at, yaw, high)
	does(m, cycle)
	if high > 0.55:
		VetPortAfter.on(m.rig, _on_the_ring.bind(m.rig, at.y + RING))
	return m


## On a high stool: his boots on its ring, not in the air.
func _on_the_ring(_delta: float, rig: TrooperRig, y: float) -> void:
	var g := rig.global_transform
	var k := rig.size()
	for s: String in ["l", "r"]:
		var a := 1.0 if s == "l" else -1.0
		var was := g.affine_inverse() * rig.bone_pos(s + "_foot")
		var to := Vector3(a * 0.115 * k, 0, 0.125 * k)
		to.y = y - rig.position.y + 0.105 * k
		to += (was - Vector3(a * 0.13 * k, 0.105 * k, 0.40 * k)) * 0.12
		rig.put_foot(s, g * to, 1.0, g.basis.orthonormalized() * Basis(Vector3.UP, a * 0.12) * Basis(Vector3.RIGHT, 0.10) * _boot(rig, s))


## How a boot's bone lies when he stands on the flat of it, toes ahead.
var _boots := {}
func _boot(rig: TrooperRig, s: String) -> Basis:
	var key := "%d%s" % [rig.get_instance_id(), s]
	if not _boots.has(key):
		_boots[key] = (rig._to_model * rig.skeleton().get_bone_global_rest(rig._bone[s + "_foot"])).basis.orthonormalized()
	return _boots[key]


## Sat down on something `high` metres up.
static func seat(r: TrooperRig, at: Vector3, yaw: float, high: float) -> void:
	r.position = at + Vector3(0, high - 0.405 * r.size(), 0)
	r.rotation = Vector3(0, deg_to_rad(yaw), 0)


## Somebody with a broom: a stroke to his right, across in front of him, and
## back. (The crew's broom, and the crew's way of holding it.)
func sweeper(kind: String, at: Vector3, yaw: float) -> Man:
	var m := stander(kind, at, yaw, [["gest/idle_neutral", 30.0, 60.0]])
	m.busy = true
	var n := CrewTools.broom()
	m.rig.add_child(n)
	var clock := [0.0]
	VetPortAfter.on(m.rig, func(delta: float) -> void:
		clock[0] += delta
		var t: float = clock[0]
		var u := fmod(t, 2.1) / 2.1
		var s := -cos(PI * u / 0.62) if u < 0.62 else cos(PI * (u - 0.62) / 0.38)
		var up := 0.05 * sin(PI * (u - 0.62) / 0.38) if u >= 0.62 else 0.0
		var k := m.rig.size()
		var turn := 14.0 * sin(t * 0.11)
		m.rig.rotation.y = m.yaw + deg_to_rad(turn)
		VetPortAfter.turn(m.rig, "spine", 9.0, -4.0 * s)
		VetPortAfter.turn(m.rig, "chest", 6.0, -6.0 * s)
		VetPortAfter.turn(m.rig, "head", 12.0, -6.0 * s)
		var x := CrewTools.along(Vector3(0.1 + 0.3 * s, up + 0.004, 0.66 - 0.1 * s * s) * k, Vector3(-0.13 - 0.05 * s, 1.24, 0.35 + 0.02 * s) * k, Vector3(0.35, 0, 1.0))
		n.transform = x
		var g := m.rig.global_transform
		var d := x.basis.y.normalized()
		for side: String in ["r", "l"]:
			var away := -1.0 if side == "r" else 1.0
			var f := Vector3(-away * 0.55, 0.1, 0.8)
			var fingers := (f - d * d.dot(f)).normalized()
			var palm := (Vector3(-away * 0.4, 0, -1.0) - d * d.dot(Vector3(-away * 0.4, 0, -1.0))).normalized() if side == "r" else (Vector3(-away, 0, 0) - d * d.dot(Vector3(-away, 0, 0))).normalized()
			VetPortAfter.hand(m.rig, side, g * (x * Vector3(0, 1.22 if side == "r" else 1.0, 0) - palm * 0.013), g.basis * fingers, g.basis * palm, Vector3(away, -0.7, -0.35), 0.9)
		if u - delta / 2.1 < 0.0:
			Sfx.play_at("broom_sweep_%d" % (1 + randi() % 3), m.rig, -7.0))
	return m


## Something to carry home: a crate before his chest in both hands, or a jug or
## a bag from one of them.
func carries(m: Man, what: String) -> void:
	var k := m.rig.size()
	var n := Node3D.new()
	n.name = "Carries"
	m.rig.add_child(n)
	var s := VetPortPile.new()
	if what == "crate":
		VetPortKit.crate(s, Transform3D(Basis.IDENTITY, Vector3(0, -0.15, 0)), Vector3(0.44, 0.3, 0.32), VetPortKit.WOOD)
	elif what == "jug":
		VetPortKit.jug(s, Transform3D(Basis.IDENTITY, Vector3(-0.1, -0.45, 0)))
	else:
		s.lathe([[0.0, -0.44], [0.13, -0.42], [0.16, -0.3], [0.13, -0.14], [0.05, -0.05], [0.03, 0.0], [0.05, 0.03]], Vector3.ZERO, VetPortKit.paint("7a6a4c", 0.95), 20)
	var mi := s.commit(n, VetPortKit.own(0.1), true, "Load")
	mi.visibility_range_end = 40.0
	m.hangs = 0.0 if what == "crate" else 0.14
	VetPortAfter.on(m.rig, func(_delta: float) -> void:
		var g := m.rig.global_transform
		if what == "crate":
			var c := (m.rig.global_transform.affine_inverse() * m.rig.bone_pos("chest"))
			n.position = Vector3(c.x * 0.6, 1.03 * k + (c.y - 1.25 * k) * 0.6, 0.40 * k)
			for side: String in ["l", "r"]:
				var e := 1.0 if side == "l" else -1.0
				VetPortAfter.hand(m.rig, side, g * (n.position + Vector3(e * 0.232, -0.07, 0.0)), g.basis * Vector3(-e * 0.1, -0.15, 1.0).normalized(), g.basis * Vector3(-e, 0.1, 0), Vector3(e, -0.6, -0.5), 0.25)
		else:
			# (from his right hand, straight down whatever the arm does)
			n.global_position = m.rig.palm_point("r") + Vector3(0, -0.015, 0)
			n.global_basis = Basis(Vector3.UP, m.rig.global_rotation.y))


## One of the place's own men (the woman, the hawker) lives by the same rules.
func adopt(r: TrooperRig, r_of := 0.26) -> Man:
	var m := Man.new()
	m.rig = r
	m.yaw = r.rotation.y
	m.far = INF
	_known(m, r_of)
	return m


func tick(delta: float) -> void:
	var cam := place.get_viewport().get_camera_3d() if place.is_inside_tree() else null
	if cam != null:
		_eye = place.to_local(cam.global_position)
		_ahead = -cam.global_basis.z
	_frame += 1
	if not story.is_empty() and place.is_inside_tree():
		var stage := place.get_viewport().get_parent() as LiveStage
		if stage != null:
			for id: String in story:
				if stage.men.has(id):
					# (he took them all in as men who stand about; one of them sits)
					(story[id] as Man).stage = stage.men[id]
					(stage.men[id] as LiveMan).free = true
			story = {}
	for i in men.size():
		var m := men[i]
		var n := _rests(m)
		if n != m.rests:
			_wakes(m, n)
		m.owed += delta
		# (too far off to see: he goes his way, but nobody poses him or draws him)
		var away := m.rig.position.distance_to(_eye) > m.far + (0.0 if m.rig.visible else -2.0)
		if away == m.rig.visible:
			m.rig.visible = not away
		if away:
			if n == 1:
				_wakes(m, 5)
			if m.path != null and (_frame + i) % 6 == 0:
				_step(m, m.owed)
				(m.circle as Array)[0] = Vector2(m.rig.position.x, m.rig.position.z)
				m.owed = 0.0
			elif m.path == null:
				m.owed = 0.0
			continue
		if n > 1 and (_frame + i) % n != 0:
			continue
		var by := m.owed
		m.owed = 0.0
		if n > 1:
			# (awake while it's his turn, or what carries him from one clip into the next lets go)
			m.rig.process_mode = Node.PROCESS_MODE_INHERIT
		if m.path != null:
			_step(m, by)
		(m.circle as Array)[0] = Vector2(m.rig.position.x, m.rig.position.z)
		if _his_own(m, by):
			if not m.cycle.is_empty():
				m.left -= by
				if m.left <= 0.0:
					_does_next(m, 0.7)
			_head(m, by)
		if n > 1:
			_pose(m, by)
			m.rig.process_mode = Node.PROCESS_MODE_DISABLED


	if _droids != null:
		_droids.tick(delta, _eye)


## Every how many frames it's worth posing him.
func _rests(m: Man) -> int:
	if m.stage != null and not (m.stage as LiveMan).free:
		return 1
	var d := m.rig.position - _eye
	var far := d.length()
	if far > 7.0 and _ahead.dot(d) < far * 0.35:
		return 5
	return 1 if far < 13.0 else (2 if far < 23.0 else (3 if far < 45.0 else 5))


## From now on he's posed by himself (1), or by _pose().
func _wakes(m: Man, n: int) -> void:
	m.rests = n
	m.rig.process_mode = Node.PROCESS_MODE_INHERIT if n == 1 else Node.PROCESS_MODE_DISABLED


## All that would have happened to him in the frames since, at once.
func _pose(m: Man, delta: float) -> void:
	m.rig._process(delta)
	if m.rig._player != null:
		m.rig._player.advance(delta)
	m.rig.skeleton().advance(delta)


## Is he doing his evening's business, or has the story got him? A command of
## the story's takes him over; when he has said what he had to say he goes on
## by himself.
func _his_own(m: Man, delta: float) -> bool:
	var b := _body(m)
	if m.stage == null:
		if m.path == null:
			b.upright = not m.sits and not m.busy
			b.still = m.sits
		return true
	var l := m.stage as LiveMan
	if l.free:
		b.walking = false
		b.upright = not m.sits and not m.busy
		b.still = m.sits
		return true
	m.spoke = m.spoke + delta if l.talk <= 0.0 and l.doing == LiveMan.STAND and l.look == null and not m.busy else 0.0
	if m.sits and l.pose == "":
		l.pose = m.clip
	if m.spoke > 1.2:
		m.spoke = 0.0
		l.free = true
		if not m.cycle.is_empty():
			_does_next(m, 0.7)
	return false


func _step(m: Man, delta: float, first := false) -> void:
	var long := m.path.get_baked_length()
	var here := m.path.sample_baked(m.at, true)
	var ahead := m.path.sample_baked(fposmod(m.at + 0.45, long), true)
	var back := m.path.sample_baked(fposmod(m.at - 0.15, long), true)
	var way := ((ahead - back) * Vector3(1, 0, 1)).normalized()
	var left := Vector3(way.z, 0, -way.x)
	# Who is in his way?
	var want := m.pace
	var aside := m.lane
	var near: Array = [_eye]
	for r: Node3D in others:
		near.append(r.position)
	for p: Vector3 in near:
		var d := (p - m.rig.position) * Vector3(1, 0, 1)
		var f := d.dot(way)
		if absf(p.y - m.rig.position.y) > 3.0 or f < -0.5 or f > 3.4:
			continue
		var l := (p - here).dot(left)
		if absf(l - m.lane) < 0.95:
			var go := m.lane + 0.85 * (-1.0 if l > m.lane else 1.0)
			aside = clampf(go, -0.75, 0.75)
			if f > 0.0 and f < 2.2 and absf(d.dot(left)) < 0.55:
				# (an arm's length off, not nose to nose)
				want = minf(want, 0.0 if f < 1.2 else 0.45)
	# And the others who live here: round whoever stands about, to his own right
	# of whoever comes towards him, and behind whoever goes the same way.
	var gaps: Array = []
	for o in men:
		if o == m or o == m.with or o.with == m:
			continue
		var d := (o.rig.position - m.rig.position) * Vector3(1, 0, 1)
		var f := d.dot(way)
		if f < -0.7 or f > 4.2 or absf(d.dot(left)) > 1.5:
			continue
		var l := (o.rig.position - here).dot(left)
		if o.path != null and Vector3(sin(o.yaw), 0, cos(o.yaw)).dot(way) > 0.4:
			if f > 0.0 and f < 1.7 and absf(l - m.side) < 0.6:
				want = minf(want, o.speed * 0.9 if f < 1.3 else o.speed)
			continue
		var need := 0.46 + o.wide
		gaps.append([l - need, l + need if o.path == null else 9.0])
		if f > 0.0 and f < 0.9 and absf(l - m.side) < 0.42:
			# (no way past her now, with all of you beside her: he stands still, and only edges round)
			want = minf(want, 0.0 if o.path == null and f < 0.62 and m.waits < 6.0 else 0.25)
	var close: Array = []
	for e: Array in town.posts:
		var d := ((e[0] as Vector3) - m.rig.position) * Vector3(1, 0, 1)
		var f := d.dot(way)
		if f > -0.5 and f < 3.4 and absf(d.dot(left)) < 1.5:
			var l := ((e[0] as Vector3) - here).dot(left)
			gaps.append([l - 0.33 - float(e[1]), l + 0.33 + float(e[1])])
			if f < 1.1:
				close.append([l, float(e[1]) + 0.28])
	if _droids != null:
		for o in _droids.all:
			var d := (o.node.position - m.rig.position) * Vector3(1, 0, 1)
			var f := d.dot(way)
			if f > -0.7 and f < 3.4 and absf(d.dot(left)) < 1.5:
				var l := (o.node.position - here).dot(left)
				var r := 0.34 + float(o.circle[1]) + m.hangs
				gaps.append([l - r, l + r])
				if f > 0.0 and f < 0.75 and absf(l - m.side) < r - 0.08:
					want = minf(want, 0.0 if m.waits < 6.0 else 0.25)
	gaps.append_array(_walls(m, long))
	if not gaps.is_empty():
		aside = _way_through(aside, gaps)
	# (right before a post he keeps to the side of it he is on)
	for e: Array in close:
		var s := 1.0 if m.side > e[0] else -1.0
		aside = e[0] + s * maxf(s * (aside - e[0]), e[1])
	# (nobody takes a corner at full pace)
	var there := m.path.sample_baked(fposmod(m.at + 1.5, long), true) - m.path.sample_baked(fposmod(m.at + 0.9, long), true)
	want = minf(want, m.pace * (1.0 - 0.4 * clampf(absf(way.signed_angle_to(there * Vector3(1, 0, 1), Vector3.UP)) / 0.9, 0.0, 1.0)))
	if m.with != null:
		# He keeps up with his friend.
		var gap := fposmod(m.with.at - m.behind - m.at + long * 0.5, long) - long * 0.5
		want = clampf(m.with.speed + gap * 0.8, 0.0, m.pace * 1.35) if want > 0.0 else 0.0
	m.speed = want if first else move_toward(m.speed, want, delta * (2.6 if want < m.speed else 1.1))
	# (sideways only as fast as his feet can take him there)
	var drift := clampf((aside - m.side) * 1.6, -0.1 - m.speed * 0.55, 0.1 + m.speed * 0.55)
	m.side = aside if first else m.side + drift * delta
	# Two of them, side by side, can't shut the street: who has stood in your way
	# for a moment lets you brush past.
	m.waits = m.waits + delta if m.speed < 0.2 else maxf(0.0, m.waits - delta * 0.5)
	m.circle[1] = move_toward(m.circle[1], 0.02 if m.waits > 0.7 else m.wide, delta * 0.4)
	m.at = fposmod(m.at + m.speed * delta, long)
	# (whoever stands about may leave him no room beside a lamp post: he never goes through it)
	for e: Array in town.posts:
		var d := (here + left * m.side - (e[0] as Vector3)) * Vector3(1, 0, 1)
		var r := float(e[1]) + 0.26
		var by := d.dot(left)
		var on := d.dot(way)
		if absf(on) < r and absf(by) < sqrt(r * r - on * on):
			m.side = move_toward(m.side, m.side - by + (1.0 if by > 0.0 else -1.0) * sqrt(r * r - on * on), delta * 1.6)
	var p := here + left * m.side
	# (as high as the lower of the two places his boots go to)
	p.y = minf(ground(p - way * 0.16), ground(p + way * 0.22))
	var was := m.rig.position
	m.rig.position = p if first else Vector3(p.x, lerpf(was.y, p.y, 1.0 - exp(-9.0 * delta)), p.z)
	var goes := way * maxf(m.speed, 0.5) + left * (0.0 if first else drift)
	var to := atan2(goes.x, goes.z)
	m.yaw = to if first else lerp_angle(m.yaw, to, 1.0 - exp(-5.0 * delta))
	m.rig.rotation.y = m.yaw
	var g: Array = G[m.gait]
	m.body.walking = not m.held and m.speed > 0.1
	m.body.upright = m.held
	if m.speed < 0.12 and not m.held:
		m.held = true
		m.rig.play_anim("gest/idle_neutral", 0.45)
		m.rig.clip_speed(1.0)
	elif m.held and m.speed > 0.2:
		m.held = false
		m.rig.play_anim("walk/" + m.gait, 0.4)
	# (his feet go as fast as he really gets on, round a bend and to a side too)
	var goes_on := ((m.rig.position - was) * Vector3(1, 0, 1)).length() / maxf(delta, 0.001)
	m.goes = m.speed if first else lerpf(m.goes, goes_on, 1.0 - exp(-10.0 * delta))
	if not m.held:
		m.rig.clip_speed(clampf(m.goes / (float(g[0]) * m.rig.size()), 0.25, 1.5))


## What stands along his path from half a metre behind him to two ahead, benches,
## boxes and houses: from where to where it leaves him no room.
func _walls(m: Man, long: float) -> Array:
	var out: Array = []
	var many := maxi(1, int(long * 2.0))
	for k in range(-1, 4):
		var c := posmod(int(m.at * 2.0) + k, many)
		if not m.walls.has(c):
			m.walls[c] = _beside(m.path, c * 0.5, long)
		out.append_array(m.walls[c])
	return out


func _beside(path: Curve3D, at: float, long: float) -> Array:
	var here := path.sample_baked(at, true)
	var way := ((path.sample_baked(fposmod(at + 0.45, long), true) - path.sample_baked(fposmod(at - 0.15, long), true)) * Vector3(1, 0, 1)).normalized()
	var out: Array = []
	for e: Array in town.solids:
		var size: Vector3 = e[1]
		var d := here - (e[0] as Vector3)
		if maxf(absf(d.x), absf(d.z)) > (size.x + size.z) * 0.5 + 1.5:
			continue
		var turn := Basis(Vector3.UP, -deg_to_rad(float(e[2])))
		var p := turn * d
		var v := turn * Vector3(way.z, 0, -way.x)
		var from := -9.0
		var to := 9.0
		for i in [0, 2]:
			var half := size[i] * 0.5 + 0.3
			if absf(v[i]) < 0.0001:
				if absf(p[i]) > half:
					to = -9.0
			else:
				var a := (-half - p[i]) / v[i]
				var b := (half - p[i]) / v[i]
				from = maxf(from, minf(a, b))
				to = minf(to, maxf(a, b))
		if from < to and from < 1.0 and to > -1.0:
			out.append([from, to])
	return out


## The way past them all that is nearest to where he'd go. gaps: from where to
## where there is somebody.
static func _way_through(at: float, gaps: Array) -> float:
	var best := at
	var least := INF
	var tries := [at]
	for g: Array in gaps:
		tries.append_array([float(g[0]) - 0.01, float(g[1]) + 0.01])
	for t: float in tries:
		if absf(t) > 0.95 and t != at:
			continue
		var bad := absf(t - at)
		for g: Array in gaps:
			bad += 10.0 * maxf(0.0, minf(t - float(g[0]), float(g[1]) - t))
		if bad < least:
			least = bad
			best = t
	return best


## He looks at you as you pass, once, and then goes on with his evening. Or at
## the one he talks to, most of the time.
func _head(m: Man, delta: float) -> void:
	var b := _body(m)
	if m.busy or not m.rig.is_inside_tree():
		b.gaze = Vector3.INF
		return
	var h := m.rig.bone_pos("head")
	var to := m.rig.global_basis.inverse() * (place.to_global(_eye) - h)
	var far := to.length()
	var turn := rad_to_deg(atan2(to.x, to.z))
	# (he goes on looking a little past where he'd have begun)
	var sees := far < (9.0 if m.stares else 5.2) + (0.6 if m.minds else 0.0) and absf(turn) < (92.0 if m.minds else 80.0) and far > 0.4
	if sees:
		m.seen += delta
	elif far > 16.0:
		m.seen = 0.0
	m.minds = sees and (m.stares or (m.seen > 0.25 and m.seen < 2.4))
	var at := Vector3.INF
	if m.minds:
		at = place.to_global(_eye)
	elif m.work != Vector3.INF:
		at = m.work
	elif m.to != null and is_instance_valid(m.to.rig):
		m.glance -= delta
		if m.glance < -1.6:
			m.glance = _rng.randf_range(3.0, 7.0)
		if m.glance > 0.0:
			at = m.to.rig.bone_pos("head")
	b.gaze = at
	var flow := m.rig.flow as CrewFlow
	if flow != null:
		flow.minds = at != Vector3.INF and m.path == null
