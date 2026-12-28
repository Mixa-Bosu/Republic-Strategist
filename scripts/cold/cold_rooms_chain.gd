class_name ColdChain
extends RefCounted
## Men who come out of the dark in a line, each with a hand on the shoulder of
## the one in front: they've been in there for weeks, and nobody lets go.
##
##   var c := ColdChain.new(place)
##   c.add(man, way, "r", from_seat)     the first one leads. way: his own, from where
##                                       he stands on to the common one; hand: which of
##                                       his is on the shoulder before him
##   c.go = true ; c.tick(dt)            each sets off as the one before him is far enough
##
## Everybody's way ends at the same point, and they keep apart by how far they
## have left to it. The walk is the one of LiveMan: his boots are down where
## they are, and his steps are his own (so they aren't in time).

const APART := 0.59                      # metres from one to the next
const PACE := 0.80
const OFF := 1.5                         # m/s2 they get going with
const REACH := 0.80                      # from here on his hand finds the shoulder
const UP := "life/stand_up"
const RISES := 1.09                      # seconds till a man who sat is on his feet
const AHEAD := 0.28                      # and how far that takes him from where he sat
const FADES := 1.15                      # a change of clip takes his body so many times what it's asked (CrewFlow.REST)

class Link:
	var m: LiveMan
	var way: PackedVector2Array
	var total := 0.0
	var gone := 0.0
	var v := 0.0
	var hand := "r"
	var gait := "walk/tired"
	var side := 0.0                      # beside the middle of the way
	var side_now := 0.0
	var seated := false
	var rises := -1.0                    # seconds since he began to get up
	var sat_at := Vector3.ZERO
	var walks := false
	var steps := 0.0
	var own := 1.0                       # how long his steps are beside another man's (and so many fewer): nobody walks in step
	var late := 0.0                      # how long he takes to notice that they're off
	var holds := false
	var shoulders := {}                  # his own, as he was last seen (in his own frame)
	var out := false
	var back := Vector2.ZERO             # how far his rig still is behind his way: his clip has him that much ahead of it ...
	var back_was := Vector2.ZERO
	var back_t := 0.0                    # ... and this goes out of the one as it goes into the other
	var back_in := 1.0
	var far := 0.0                       # seconds that shoulder has been out of his reach

var p: Node3D
var links: Array[Link] = []
var go := false
var t := 0.0
var in_the_way := Callable()             # () -> Vector2: where you stand
var sees := false                        # they look at whom they're told to (LiveMan.look), or where they're going
var arm := INF                           # metres to that shoulder from his own: from further away he doesn't try, and lets go


func _init(place: Node3D) -> void:
	p = place


func add(m: LiveMan, way: Array, hand := "r", seated := false, late := 0.4, side := 0.0) -> Link:
	var l := Link.new()
	l.m = m
	l.hand = hand
	l.late = late
	l.side = side
	l.seated = seated
	l.sat_at = m.rig.position
	var from := m.pos()
	if seated:
		from += Vector2(sin(m.yaw), cos(m.yaw)) * AHEAD
	l.way = PackedVector2Array([from])
	for q: Vector2 in way:
		l.way.append(q)
	l.total = CrewPaths.length(l.way)
	l.gait = "walk/" + ["tired", "heavy", "slouch", "plain", "sore", "stroll", "stiff"][links.size() % 7]
	links.append(l)
	m.free = true
	if m.body != null:
		m.body.after = _posed.bind(l)
	return l


## How far from the end the last of them still is.
func left() -> float:
	return links[-1].total - links[-1].gone if not links.is_empty() else 0.0


func tick(dt: float) -> void:
	if not go or dt <= 0.0:
		return
	t += dt
	for i in links.size():
		_step(i, dt)


func _step(i: int, dt: float) -> void:
	var l := links[i]
	var m := l.m
	if m == null or not is_instance_valid(m.rig):
		return
	var before: Link = links[i - 1] if i > 0 else null
	# up from where he sits, before anything else
	if l.seated:
		var calls := t > l.late and (before == null or before.gone > 0.15 or before.rises > 0.35)
		if l.rises < 0.0 and calls:
			l.rises = 0.0
			m.clip = UP
			m.man.play_anim(UP, 0.28, 0.0)
			m.man.clip_speed(0.92)
		elif l.rises >= 0.0:
			l.rises += dt
		_eyes(l, before)
		if l.rises < RISES:
			return
		# (up over his own boots. That clip leaves him a step ahead of where it
		# began: as it goes, his rig comes after him, and he stays where he is)
		l.seated = false
		l.gone = 0.0
		l.back = Vector2(sin(m.yaw), cos(m.yaw)) * AHEAD
	var gap := INF
	var want := PACE
	if before != null:
		gap = (l.total - l.gone) - (before.total - before.gone)
		want = clampf(before.v + (gap - APART) * 1.7, 0.0, 1.25)
		if gap < APART * 0.86 or not before.walks and before.v < 0.02 and gap < APART + 0.12:
			want = 0.0
		if before.seated:
			want = 0.0
	elif in_the_way.is_valid():
		var you: Vector2 = in_the_way.call()
		var ahead := CrewPaths.smooth(l.way, minf(l.gone + 0.7, l.total), l.total)
		if you.distance_to(ahead) < 0.62:
			want = 0.0
	# (and nobody runs away from the one behind him, who has only just got up)
	if i + 1 < links.size() and l.gone > 0.45:
		var next_one := links[i + 1]
		var lag := (next_one.total - next_one.gone) - (l.total - l.gone)
		want *= clampf(1.0 - (lag - APART - 0.20) / 0.35, 0.0, 1.0)
	if t < l.late:
		want = 0.0
	want = minf(want, sqrt(2.0 * 1.1 * maxf(0.0, l.total - l.gone)))
	l.v = move_toward(l.v, want, OFF * dt)
	var here := CrewPaths.smooth(l.way, l.gone, l.total)
	var next := CrewPaths.smooth(l.way, minf(l.gone + 0.30, l.total), l.total)
	var dir := (next - here).normalized() if next.distance_to(here) > 0.02 else Vector2(sin(m.yaw), cos(m.yaw))
	var off := angle_difference(m.yaw, atan2(dir.x, dir.y))
	if l.v > 0.0 or absf(off) > 0.02 and l.walks:
		m.yaw = wrapf(m.yaw + clampf(off * 5.0, -2.4, 2.4) * dt, -PI, PI)
	var on := l.v * clampf(1.2 - absf(off) / 1.3, 0.12, 1.0)
	l.gone = minf(l.gone + on * dt, l.total)
	l.side_now = move_toward(l.side_now, l.side * smoothstep(0.3, 1.2, l.gone), 0.35 * dt)
	var at := CrewPaths.smooth(l.way, l.gone, l.total) + Vector2(-dir.y, dir.x) * l.side_now
	# his legs
	var moves := l.v > (0.05 if m.clip != UP else 0.0)
	if moves != l.walks or m.clip == UP:
		l.walks = moves
		m.clip = l.gait if moves else "unarmed_idle"
		if moves:
			m.man.play_anim(l.gait, 0.42, 0.62 + 0.11 * (i % 3))
		else:
			m.man.play_anim("unarmed_idle", 0.5)
			m.man.clip_speed(1.0)
		l.back_was = l.back
		l.back_t = 0.0
		l.back_in = (0.42 if moves else 0.5) * FADES
	if l.back != Vector2.ZERO:
		l.back = l.back_was * (1.0 - PoseFlow.ease_over(l.back_t / l.back_in))
		l.back_t += dt
	m.rig.position = Vector3(at.x - l.back.x, m.stage.floor_y(at), at.y - l.back.y)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	var g: Array = CrewLife.GAITS[l.gait.trim_prefix("walk/")]
	if m.body != null:
		m.body.walking = moves
		m.body.in_step = moves
		m.body.upright = not moves
		m.body.runs_on = []
		m.body.afloor = false
		m.body.still = false
	if moves:
		var k := maxf(on, 0.12) / float(g[0])
		var stride := clampf(sqrt(k) * l.own, 0.35, 1.05)
		if m.body != null:
			m.body.stride = stride
		m.man.clip_speed(clampf(k / stride, 0.5, 1.6))
		l.steps += on * dt
		if l.steps >= float(g[0]) * float(g[1]) * 0.5 * stride:
			l.steps = 0.0
			Sfx.play_at("step_deck", m.rig, -9.0, 0.08, 1.0, 0.0, -5.0)
	_eyes(l, before)
	# and his hand
	if before == null:
		return
	var off_him := _to_shoulder(l, before) if arm < INF else 0.0
	if not l.holds and gap < REACH and l.gone > 0.12 and off_him < arm and not before.seated:
		l.holds = true
		_take_hold(l, before)
	elif l.holds and off_him > arm + 0.10:
		l.far += dt
		if l.far > 0.15:
			l.holds = false
			ShipHands.of(m).free_up(l.hand)
	else:
		l.far = 0.0


## From his own shoulder to the one his hand is for.
func _to_shoulder(l: Link, before: Link) -> float:
	var s := -1.0 if l.hand == "r" else 1.0
	var his: Vector3 = before.m.rig.global_transform * (before.shoulders.get(l.hand, Vector3(s * 0.19, 1.42, 0.0)) as Vector3)
	return his.distance_to(l.m.rig.global_transform * (l.shoulders.get(l.hand, Vector3(s * 0.19, 1.42, 0.0)) as Vector3))


## Who he looks at (LiveMan doesn't do it for him while he's in the line).
func _eyes(l: Link, before: Link) -> void:
	var m := l.m
	if not sees or m.body == null:
		return
	if l.seated and l.rises >= 0.0 and l.rises < RISES * 0.75:
		m.looks = Vector3.INF            # (nobody's chin stays up while his back bends)
	elif m.look is LiveMan:
		m.looks = (m.look as LiveMan).eyes()
	elif m.look is Vector3:
		m.looks = m.look
	elif l.seated:
		m.looks = Vector3.INF
	else:
		var on := CrewPaths.at(l.way, minf(l.gone + 2.2, l.total))
		m.looks = Vector3(on.x, m.rig.position.y + 1.3, on.y) if l.total - l.gone > 1.2 and before == null else Vector3.INF
	m.body.gaze = m.looks


## His hand goes to the shoulder before him, and stays on it.
func _take_hold(l: Link, before: Link) -> void:
	var h := ShipHands.of(l.m)
	if h == null:
		return
	var s := -1.0 if l.hand == "r" else 1.0
	h.to(l.hand, "shoulder", func() -> Array:
		var me: Transform3D = l.m.rig.global_transform.affine_inverse()
		var his: Transform3D = before.m.rig.global_transform
		var joint: Vector3 = before.shoulders.get(l.hand, Vector3(s * 0.19, 1.42, 0.0))
		# (on top of the cap of his armour, from behind, the fingers over the front of it)
		var at := his * (joint + Vector3(s * 0.012, 0.098, -0.055))
		return [me * at, (me.basis * his.basis * Vector3(-s * 0.10, -0.16, 1.0)).normalized(), (me.basis * his.basis * Vector3(-s * 0.18, -1.0, -0.12)).normalized(), 0.32],
		0.65, Vector3(0.80, -0.62, -0.15))         # (the elbow is said for a left arm: CrewHands turns it round)


## (after everything else has posed him)
func _posed(dt: float, l: Link) -> void:
	l.m._posed(dt)
	var me := l.m.rig.global_transform.affine_inverse()
	for s: String in ["l", "r"]:
		l.shoulders[s] = me * l.m.man.bone_pos(s + "_upper")
