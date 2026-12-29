class_name ColdLandActs
extends RefCounted
## What the men do at the tanks that no clip knows: Commander Bulwark shakes
## everybody's hand, and one man's twice; he points at the wall; they look round
## at the tank he has polished; they leave over the step. Two men's hands go to
## one point that moves, so they meet and move together.
##
## Everything here runs on the place's own clock (tick), so that it comes out
## the same at every speed.

signal ticked

const APART := 0.80                    ## metres between two men who shake hands
const HIGH := 1.10                     ## how high their hands are
const ColdPoint := preload("res://scripts/cold/cold_rooms_point.gd")

var place: ColdLand
var t := 0.0
var dt := 0.0
var quick := false                     ## the story is waiting for him: he gets on with it
var shown := false                     ## he has pointed it out
var told := false                      ## he has a hand he won't let go of, and something to say
var _turns := 0
var _run := 0                          ## a new act ends the old one
var glance := {}                       ## id -> seconds until he may look about again


func _init(p: ColdLand) -> void:
	place = p


func tick(delta: float) -> void:
	dt = delta
	t += delta
	ticked.emit()
	if int(t * 3.0) != int((t - delta) * 3.0):
		_nobody_frozen()


## Whoever is held in a clip that doesn't go round (his arms at his sides, for as
## long as it takes) would stand like a post once it's over: on to the other one.
func _nobody_frozen() -> void:
	if place.stage == null:
		return
	# (and [put you X] after [view eyes] takes your own body away again: your hand
	# has to be there when he shakes it)
	var s := place.stage
	if s.me != null and s.own != null and s.own.on and s.me.rig != null and not s.me.rig.visible and not s.me.hidden:
		s.me.rig.visible = true
	for m: LiveMan in s.men.values():
		if m.body != null:
			m.body.across = 0.16         # (the planks: a boot half off them lies over their edge)
		if is_instance_valid(m.rig) and m.man != null and not m.free and m.pose in LiveMan.LOOSE and m.clip == m.pose and m.man.anim == m.pose and (m.man.clip_left() < 0.8 or m._ran_out()):
			m.pose = LiveMan.LOOSE[1 - LiveMan.LOOSE.find(m.pose)]
			m._play(m.pose, 0.7)


func wait(secs: float) -> void:
	var end := t + secs
	while t < end:
		await ticked


func until(what: Callable, most := 6.0) -> void:
	var end := t + most
	while t < end and not bool(what.call()):
		await ticked


# ---------------------------------------------------------------- who is there

func man(id: String) -> LiveMan:
	var s := place.stage
	if s == null:
		return null
	var m: LiveMan = s.men.get(s.key(id))
	return m if m != null and is_instance_valid(m.rig) and m.man != null else null


func hands(id: String) -> ShipHands:
	return ShipHands.of(man(id))


## Your own men, senior first: whoever came.
func yours() -> Array:
	var out := []
	for i in range(1, 9):
		var m := man("m%d" % i)
		if m != null and m.rig.visible:
			out.append("m%d" % i)
	return out


## His own frame from here.
static func his(m: LiveMan) -> Transform3D:
	return m.rig.global_transform.affine_inverse()


func you_eye() -> Vector3:
	var s := place.stage
	return s.you.eye().origin if s.view != "room" else s.me.eyes()


## Off to a spot on his own two feet, looking at `at` when he's there.
func send(id: String, spot: Vector3, at: Vector3, wait_ := 0.0) -> void:
	var m := man(id)
	if m == null:
		return
	m.go([Vector3(spot.x, place.lie(spot.x, spot.z), spot.z)], atan2(at.x - spot.x, at.z - spot.z))
	m.wait = wait_


func _there(m: LiveMan) -> bool:
	return m.doing == LiveMan.STAND and m.arrived


## His arms at his sides (he's about to need them), or his own business again.
func loose(id: String, on := true) -> void:
	var m := man(id)
	if m == null or m.man == null:
		return
	if on:
		var c: String = m.clip if m.clip in LiveMan.LOOSE else LiveMan.LOOSE[int(id.right(1)) % 2]
		if m.clip != c:
			m.holds(c)
		m.pose = c
	else:
		m.pose = ""
		m.stood = randf_range(2.5, 9.0)


## He had his hands behind his back: they come round his hips, one a little
## later than the other, before he does anything else with them. (One clip
## laid over the other would wring both elbows on the way.)
func from_behind(id: String) -> void:
	var h := hands(id)
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		h.to(s, "side", func() -> Array: return [Vector3(d * 0.335, 0.87, 0.03), Vector3(-d * 0.05, -1.0, 0.16).normalized(), Vector3(-d, 0.0, -0.15).normalized(), 0.30], 0.30 if s == "l" else 0.42, Vector3(0.55, -0.2, -1.0))
	await wait(0.5)


# ---------------------------------------------------------------- the handshake

## Bulwark `a` takes the hand of `b`. how: "plain", "both" (his left comes over
## it), "arm" (his left goes to the man's arm), "long" (he forgets to let go:
## he holds on until `lets_go` says so). from: where he stands to do it.
## goes_on: the next man stands beside this one, and his hand goes straight to him.
func shake(a_id: String, b_id: String, how := "plain", from_ := Vector3.INF, lets_go := Callable(), goes_on := false) -> void:
	var a := man(a_id)
	var b := man(b_id)
	if a == null or b == null:
		return
	var me_too := b == place.stage.me
	loose(a_id)
	if not me_too:
		loose(b_id)
	# Up to him, and square to him.
	var spot := _before(a, b) if from_ == Vector3.INF else from_
	if Vector2(spot.x, spot.z).distance_to(a.pos()) > 0.16:
		a.pace = 1.75 if not quick or how == "again" else 2.15
		a.go([spot], null)
		a.to["see"] = _goal(b)
	else:
		a.face(_goal(b))
	if not me_too:
		b.look = a
		if b.arrived and absf(angle_difference(b.yaw, b._yaw_to(spot))) > 0.25:
			b.face(spot)
	a.look = you_eye() if told else (b if not me_too else null)
	# (his hand goes out on the last step, before he stands, and from the man
	# beside this one it comes straight across)
	var last_step := 0.34 if not quick else 0.62
	var turned := 0.8 if not quick else 1.15
	await until(func() -> bool:
		var near := a.pos().distance_to(Vector2(spot.x, spot.z)) < last_step
		var square := absf(angle_difference(a.yaw, a._yaw_to(b.rig.global_position))) < turned
		return (_there(a) or near and square) and (me_too or b.arrived and absf(angle_difference(b.yaw, b._yaw_to(a.rig.global_position))) < 0.9), 6.0)
	if me_too or told:
		a.look = you_eye()
	if a.rig.global_position.distance_to(b.rig.global_position) > 1.45:
		return
	var ha := hands(a_id)
	var hb := ShipHands.of(b)
	# The one point both palms lie on: between them, and it goes up and down.
	var g := {"y": 0.0, "side": 0.0}
	var high := HIGH + (0.14 if me_too else 0.0)
	var meet := func() -> Vector3:
		var m := (a.rig.global_position + b.rig.global_position) * 0.5
		var x := (b.rig.global_position - a.rig.global_position).normalized().cross(Vector3.UP)
		return Vector3(m.x, minf(a.rig.global_position.y, b.rig.global_position.y) + high + float(g.y), m.z) + x * float(g.side)
	var grip := {"k": 0.10}
	var place_of := func(m: LiveMan, o: LiveMan, up: float) -> Array:
		var way := (o.rig.global_position - m.rig.global_position)
		way.y = 0.0
		way = way.normalized()
		var left := Vector3.UP.cross(way)
		var x := his(m)
		var p: Vector3 = meet.call() - left * 0.012 + Vector3.UP * up
		var fingers := (way + Vector3.UP * (0.10 + 1.6 * float(g.y)) + left * 0.10).normalized()
		return [x * p, x.basis.orthonormalized() * fingers, x.basis.orthonormalized() * (left + Vector3.UP * 0.12).normalized(), float(grip.k)]
	_turns += 1
	ha.to("r", "shake%d" % _turns, func() -> Array: return place_of.call(a, b, 0.0), 0.50 if not quick else 0.40, Vector3(0.75, -0.75, -0.35))
	ha.lean = 5.0
	await wait(0.13 if not quick else 0.06)
	if hb != null:
		hb.to("r", "shake", func() -> Array: return place_of.call(b, a, -0.004), 0.52 if not quick else 0.40, Vector3(0.75, -0.75, -0.35))
		if not me_too:
			hb.lean = 2.5
	await wait(0.44 if not quick else 0.36)
	# They have each other: fingers shut, and up and down.
	Sfx.play_from("job_cloth", place, meet.call(), -10.0, 0.1, 1.3)
	if how == "both":
		ha.to("l", "over", func() -> Array:
			var way := (b.rig.global_position - a.rig.global_position).normalized()
			var left := Vector3.UP.cross(way)
			var x := his(a)
			return [x * (meet.call() + left * 0.050 + way * 0.035 + Vector3.UP * 0.030), x.basis.orthonormalized() * (way * 0.85 - left * 0.30 + Vector3.UP * 0.30).normalized(), x.basis.orthonormalized() * (-left - Vector3.UP * 0.55).normalized(), 0.40], 0.42)
	elif how == "arm":
		ha.to("l", "arm", func() -> Array:
			var x := his(a)
			var p := b.man.bone_pos("r_upper").lerp(b.man.bone_pos("r_fore"), 0.35) if b.man._bone.has("r_fore") else b.man.bone_pos("r_upper") + Vector3.DOWN * 0.10
			var way := (b.rig.global_position - a.rig.global_position).normalized()
			var left := Vector3.UP.cross(way)
			return [x * (p + left * 0.060), x.basis.orthonormalized() * (way * 0.80 + Vector3.UP * 0.55).normalized(), x.basis.orthonormalized() * (-left).normalized(), 0.30], 0.45)
	var secs: float = {"plain": 0.82, "both": 1.35, "arm": 0.95, "long": 0.7, "again": 1.5}.get(how, 0.9)
	var hz := 2.15
	if quick and not how in ["long", "again"]:
		secs = minf(secs * 0.7, 0.62)
	if OS.has_environment("COLDLOG"):
		print("SHAKE %5.1f %s %s quick %s" % [t, b_id, how, quick])
	var from := t
	while t - from < secs or lets_go.is_valid() and t - from < 9.0 and not bool(lets_go.call()):
		var u := t - from
		grip.k = lerpf(0.10, 0.52, smoothstep(0.0, 0.16, u))
		var on := smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(secs - 0.35, secs, u))
		g.y = -0.050 * sin(u * TAU * hz) * on * (1.0 if u < 1.0 else 0.75)
		if quick and not how in ["long", "again"] and secs > 0.8 and u > 0.5:
			secs = minf(secs, u + 0.35)
		await ticked
	g.y = 0.0
	# And they let go, not in the same moment.
	grip.k = 0.12
	await wait(0.08)
	if goes_on:
		ha.free_up("l")
	else:
		ha.free_up()
		ha.lean = 0.0
	await wait(0.07)
	if hb != null:
		hb.free_up("r")
		hb.lean = 0.0


## Where he is, or is on his way to.
static func _goal(m: LiveMan) -> Vector3:
	return m.to.at if not m.arrived and m.to.has("at") else m.rig.global_position


## Where he stands to reach two men without a step in between: as far from the
## one as from the other, on the side they look to.
func _between_two(a: LiveMan, b: LiveMan) -> Vector3:
	var p := _goal(a)
	var q := _goal(b)
	var mid := (p + q) * 0.5
	var half := p.distance_to(q) * 0.5
	var n := (q - p).cross(Vector3.UP).normalized()
	var you := place.stage.me.rig.global_position if place.stage.me != null else mid
	var in_ := Vector3(0.2, 0, you.z - 2.2) - mid
	if n.dot(in_) < 0.0:
		n = -n
	var s := mid + n * sqrt(maxf(APART * APART - half * half, 0.42 * 0.42))
	return Vector3(s.x, place.lie(s.x, s.z), s.z)


## Where he stands to shake his hand: before him, on the side he comes from.
func _before(a: LiveMan, b: LiveMan) -> Vector3:
	var at := _goal(b)
	var way := Vector3(sin(b.yaw), 0, cos(b.yaw))
	var to_him := a.rig.global_position - at
	to_him.y = 0.0
	if b != place.stage.me and to_him.length() > 0.1:
		way = way.slerp(to_him.normalized(), 0.35).normalized() if way.dot(to_him.normalized()) > -0.6 else way
	var p := at + way * APART
	return Vector3(p.x, place.lie(p.x, p.z), p.z)


# ---------------------------------------------------------------- his arm

## At a point in the world, one finger ahead, not quite straight. `at` is asked
## every frame. Which hand: the one that's free, or on the side of it.
func point(id: String, at: Callable, side := "") -> String:
	var m := man(id)
	var h := hands(id)
	if h == null:
		return ""
	var s := side
	if s == "":
		s = "l" if (his(m) * (at.call() as Vector3)).x > 0.0 else "r"
	finger(h, s, "point")
	h.to(s, "point", func() -> Array: return aim(m, s, at.call()), 0.75, Vector3(0.9, -0.55, -0.3))
	return s


## While that hand is at `job`, its first finger is straight and the others shut.
static func finger(h: ShipHands, s: String, job: String) -> void:
	var key := "points_%s_%s" % [s, job]
	if not h.has_meta(key):
		h.set_meta(key, true)
		ColdPoint.on(h, s, job)


static func aim(m: LiveMan, s: String, at: Vector3, long := 0.60) -> Array:
	var g := his(m) * at
	var sh := Vector3(0.18 if s == "l" else -0.18, 1.42, 0.02)
	var way := (g - sh).normalized()
	way.y = clampf(way.y, -0.62, 0.45)
	way.z = maxf(way.z, 0.05)
	# (what is on his other side, or behind him, while he still turns: his arm waits
	# for his body and doesn't go across his chest)
	var out := way.x if s == "l" else -way.x
	if out < -0.22:
		way = Vector3(-0.22 if s == "l" else 0.22, way.y, maxf(way.z, 0.75))
	way = way.normalized()
	return [sh + way * long, way, Vector3(-0.35 if s == "l" else 0.35, -0.9, 0.05), 0.24]


func stop_pointing(id: String) -> void:
	var h := hands(id)
	if h == null:
		return
	for s in ["l", "r"]:
		if h.does(s) == "point":
			h.free_up(s)


# ---------------------------------------------------------------- the scene "line"

## He's at the gap with his back to you, hands behind him, looking at the wall.
## He hears the gunship's door, turns round and comes. Everybody gets a hand.
func greet() -> void:
	var b := man("bulwark")
	if b == null or place.stage.me == null:
		return
	_run += 1
	var run := _run
	quick = false
	shown = false
	told = false
	from_behind("bulwark")
	b.look = null
	await wait(0.45)
	b.pose = ""
	b.pace = 1.62
	var you := place.stage.me
	var goal := _before(b, you)
	b.go([goal], null)
	b.to["see"] = you.rig.global_position
	# Both arms out, on the way: look who's come.
	await until(func() -> bool: return b.doing == LiveMan.GO, 3.0)
	await wait(0.5)
	var h := ShipHands.of(b)
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		h.to(s, "open", func() -> Array: return [Vector3(d * 0.50, 1.10 + 0.02 * sin(t * 6.0 + d), 0.34), Vector3(d * 0.50, 0.14, 0.85).normalized(), Vector3(-d * 0.62, 0.72, 0.30).normalized(), 0.10], 0.7 if s == "l" else 0.85, Vector3(0.9, -0.6, -0.4))
	b.look = you if place.stage.view == "room" else null
	await until(func() -> bool: return b.pos().distance_to(Vector2(goal.x, goal.z)) < 1.9, 6.0)
	h.free_up("l")
	h.free_up("r")
	# You first, if you're still there.
	if Vector2(you.rig.global_position.x, you.rig.global_position.z).distance_to(Vector2(goal.x, goal.z)) < APART + 0.5:
		you.look = _between(b, you)
		await shake("bulwark", "you", "both")
		you.look = null
	if run != _run:
		return
	place.done.emit("hand")
	# "That's it there."
	await until(func() -> bool: return shown, 3.4)
	if run != _run:
		return
	# Then everybody else: down the left side and up the right one, two from where
	# he stands, and there he is at the first man again.
	var all := yours()
	var odd := all.filter(func(i): return int(i.right(1)) % 2 == 1)
	var even := all.filter(func(i): return int(i.right(1)) % 2 == 0)
	even.reverse()
	var hows := ["arm", "plain", "plain", "both", "plain", "plain", "arm", "plain"]
	var stops := []
	for i in range(0, odd.size(), 2):
		stops.append(odd.slice(i, i + 2))
	# (from the back: whoever is over stands alone at the far end)
	var k := even.size() % 2
	if k == 1:
		stops.append([even[0]])
	for i in range(k, even.size(), 2):
		stops.append(even.slice(i, i + 2))
	you.look = b
	var n := 0
	for stop: Array in stops:
		var at := _between_two(man(stop[0]), man(stop[1])) if stop.size() > 1 else Vector3.INF
		for j in stop.size():
			if run != _run:
				return
			n += 1
			if n == all.size():
				# The last hand he holds on to, and tells you.
				await _tells_you(stop[j], at)
			else:
				await shake("bulwark", stop[j], hows[(n - 1) % hows.size()], at, Callable(), j + 1 < stop.size())
			_after_it(stop[j], n - 1)
	# And there is the first one again, and he gets another one. He looks at the
	# hand, and lets it happen: the Commander is talking to you.
	if run == _run and all.size() > 1:
		var m := man(all[0])
		var spot := _goal(m) + Vector3(0.70, 0, -0.42)
		spot.y = place.lie(spot.x, spot.z)
		_lets_it(m, all[0], all)
		b.pace = 1.5
		await shake("bulwark", all[0], "again", spot)
		m.look = null
		m.hears(b.eyes(), 0.1)
	if run != _run:
		return
	if not told:
		told = true
		place.done.emit("shaken")
	hands("bulwark").turn = 0.0
	loose("bulwark", false)
	b.look = null
	b.pace = 1.2
	stands_before_you()
	await until(func() -> bool: return _there(b), 6.0)
	b.pace = 0.0


## He has this man's hand, and doesn't let go, because he's telling you something.
func _tells_you(id: String, at: Vector3) -> void:
	var b := man("bulwark")
	var begun := t
	await shake("bulwark", id, "long", at, func() -> bool:
		if not told:
			told = true
			begun = t
			b.look = you_eye()
			hands("bulwark").turn = 24.0 if (his(b) * you_eye()).x > 0.0 else -24.0
			place.done.emit("shaken")
		return t - begun > 3.0)
	hands("bulwark").turn = 0.0


## His eyes go down to that hand, and up again. The man beside him saw it too.
func _lets_it(m: LiveMan, id: String, all: Array) -> void:
	await until(func() -> bool: return hands(id).busy("r"), 8.0)
	await wait(0.35)
	m.look = m.man.bone_pos("r_hand") if m.man._bone.has("r_hand") else m.rig.global_position + Vector3.UP
	await wait(1.5)
	m.look = null
	m.hears(man("bulwark").eyes(), 0.05)
	for o: String in all:
		if o != id:
			man(o).hears(m.eyes(), 0.2 + 0.35 * float(int(o.right(1)) % 3))


func _between(a: LiveMan, b: LiveMan) -> Vector3:
	return (a.rig.global_position + b.rig.global_position) * 0.5 + Vector3.UP * 1.20


## Back to where he talks to you from.
func stands_before_you() -> void:
	var b := man("bulwark")
	var spot: Vector3 = (place.marks["talk"] as Transform3D).origin
	b.go([spot], null)
	b.to["see"] = place.stage.me.rig.global_position


## "It was Hatch last night." Two fingers to his helmet, as he had them there last
## night; an open hand for the soup; and at the last words his head goes to the
## tank behind him, and comes back.
func hatch_rang() -> void:
	var b := man("bulwark")
	if b == null:
		return
	var run := _run
	await until(func() -> bool: return told and _there(b) and not hands("bulwark").busy("r"), 3.0)
	if run != _run or not _there(b):
		return
	loose("bulwark")
	b.on_comms("on")
	await wait(2.1)
	b.on_comms("off")
	if run != _run:
		return
	var h := hands("bulwark")
	h.to("l", "soup", func() -> Array: return [Vector3(0.30, 1.13 + 0.012 * sin(t * 5.0), 0.36), Vector3(0.42, 0.18, 0.88).normalized(), Vector3(-0.62, 0.74, 0.20).normalized(), 0.14], 0.55, Vector3(0.85, -0.65, -0.3))
	h.head = Vector2(5.0, 7.0)
	await wait(1.35)
	h.free_up("l")
	h.head = Vector2.ZERO
	if run != _run:
		return
	var tank: Node3D = (place.get("guns") as ColdLandGuns).hulls[ColdLandGuns.SHINE]
	b.look = tank.global_transform * Vector3(0.6, 1.15, -1.6)
	h.turn = 26.0
	h.head = Vector2(36.0, -3.0)
	await wait(1.5)
	if run != _run:
		return
	h.turn = 0.0
	h.head = Vector2.ZERO
	b.look = you_eye()
	await wait(0.7)
	if run == _run:
		loose("bulwark", false)


## What a man does with himself when he has his hand back.
func _after_it(id: String, i: int) -> void:
	var m := man(id)
	if m == null:
		return
	m.look = null
	loose(id, false)
	var clip: String = ["gest/nod", "", "life/confused", "gest/acknowledging", "", "gest/hard_nod", "", "gest/weight_shift"][i % 8]
	await wait(0.35 + 0.2 * (i % 3))
	if clip != "" and m.doing == LiveMan.STAND:
		m.once(clip)


## "That's it there." He steps beside you, looks where you look, and his arm
## goes out past you: at the gate, over the backs of the tanks.
func there(secs := 1.9) -> void:
	var b := man("bulwark")
	if b == null:
		return
	var at := Vector3(-4.0, ColdLand.LOW - 9.0, ColdLandWall.Z)
	var me := place.stage.me
	await until(func() -> bool: return not hands("bulwark").busy("r") and not hands("bulwark").busy("l"), 1.6)
	b.look = at
	b.pace = 1.3
	b.go([place.on(1.12, 4.90)], PI - 0.62)
	await wait(0.35)
	if me != null:
		me.look = Vector3(5.0, ColdLand.LOW + 2.0, ColdLandWall.Z)
	await until(func() -> bool: return b.pos().distance_to(Vector2(1.12, 4.90)) < 0.3 and absf(angle_difference(b.yaw, PI)) < 0.9, 2.2)
	point("bulwark", func() -> Vector3: return at, "l")
	# Everybody looks where he points, one after the other.
	var k := 0
	for id in yours():
		k += 1
		var m := man(id)
		if m.look == null:
			m.hears(at, 0.35 + 0.23 * ((k * 5) % 7))
	await wait(1.15)
	# (and round to you, with his arm still out: four minutes)
	b.look = you_eye()
	await wait(maxf(0.4, secs - 1.15))
	stop_pointing("bulwark")
	await wait(0.25)
	shown = true
	b.look = null


## Nobody says anything. He looks over at the tank, and goes there, and lays
## his hand on her. And so do they all: go there, and stand and look.
func hush() -> void:
	var s := place.stage
	var b := man("bulwark")
	var tank := (place.get("guns") as ColdLandGuns).hulls[ColdLandGuns.SHINE]
	var her := tank.global_transform * Vector3(0.6, 1.15, -1.6)
	_run += 1
	var run := _run
	if b != null:
		b.look = her
		hands("bulwark").free_up()
		hands("bulwark").turn = 0.0
		hands("bulwark").head = Vector2.ZERO
		if b.comms != null and b.comms.busy():
			b.on_comms("off")
		loose("bulwark", false)
	await wait(0.6)
	if s.me != null and s.me.look == b:
		s.me.look = null
	if b != null:
		b.pace = 1.32
		var spot := tank.global_transform * Vector3(0.72, 0, -3.37)
		b.go([place.on(0.55, -1.4), place.on(3.1, -4.6), place.on(spot.x, spot.z)], tank.rotation.y)
	var k := 0
	for id in yours():
		k += 1
		var m := man(id)
		m.hears(her, 0.3 + 0.32 * ((k * 3) % 8))
		_over_there(id, 1.5 + 0.55 * ((k * 3) % 8) + 0.13 * k, her)
	await wait(0.8)
	if s.me != null:
		s.walk("you", ["tank"])
		s.me.look = her
	# His hand on her, flat, where he has been at her with the cloth.
	await until(func() -> bool: return b == null or _there(b), 14.0)
	if run != _run:
		return
	if b != null:
		var h := hands("bulwark")
		b.look = her + Vector3(0, 0.25, 0)
		var from := t
		loose("bulwark")
		h.to("r", "her", func() -> Array:
			var u := t - from
			# (flat on the big plate at her back, over a spot he isn't sure of)
			var p := tank.global_transform * Vector3(0.44 + 0.07 * sin(u * 2.1), 1.20 + 0.03 * sin(u * 1.3), -2.90)
			var b_ := his(b).basis * tank.global_basis
			return [his(b) * p, (b_ * Vector3(0.35, 0.85, 0.25)).normalized(), (b_ * Vector3(0.05, 0.12, 1.0)).normalized(), 0.06], 0.8, Vector3(0.8, -0.6, -0.2))
		h.lean = 6.0
	await until(func() -> bool: return s.me == null or s.me.arrived, 6.0)
	await wait(1.7)
	place.done.emit("hush")


func _over_there(id: String, late: float, her: Vector3) -> void:
	await wait(late)
	var m := man(id)
	if m == null:
		return
	var x: Transform3D = place.marks["g" + id.right(1)]
	m.pace = 1.28 + 0.06 * (int(id.right(1)) % 4)
	m.go([x.origin], CrewBody._yaw(x.basis))
	await until(func() -> bool: return _there(m), 14.0)
	m.look = null
	m.hears(her, 0.05)


## "There's one thing at the back." He comes back from her to you and points past
## the far corner of the wall: once, twice, three times. Then two fingers for your
## men, one for his, and his thumb on his own chest.
func posts() -> void:
	var b := man("bulwark")
	if b == null:
		return
	_run += 1
	var run := _run
	var me := place.stage.me
	var at := ColdLandFree.post(0)
	var g := {"at": at}
	var h := hands("bulwark")
	h.free_up()
	h.lean = 0.0
	loose("bulwark")
	b.look = you_eye()
	if me != null:
		me.look = b
	b.pace = 1.2
	b.go([place.on(2.72, -5.30)], -PI * 0.5 - 0.30)
	await until(func() -> bool: return _there(b) or b.pos().distance_to(Vector2(2.72, -5.30)) < 0.2 and absf(angle_difference(b.yaw, -PI * 0.5 - 0.30)) < 0.5, 5.0)
	b.pace = 0.0
	if run != _run:
		return
	var s := point("bulwark", func() -> Vector3: return g.at, "r")
	await wait(0.3)
	b.look = at
	if me != null:
		me.look = ColdLandFree.post(1) - Vector3(0, 6.0, 0)
	for id in yours():
		man(id).hears(at, 0.4 + 0.17 * ((int(id.right(1)) * 3) % 8))
	await wait(1.1)
	# (one, two, three)
	for i in 3:
		var from := t
		var a: Vector3 = g.at
		var c := ColdLandFree.post(i)
		while t - from < 0.45 and run == _run:
			g.at = a.lerp(c, smoothstep(0.0, 0.3, t - from)) + Vector3(0, 1.6 * sin(clampf((t - from) / 0.45, 0.0, 1.0) * PI), 0)
			await ticked
	if run != _run:
		return
	b.look = you_eye()
	await wait(0.9)
	h.free_up(s)
	if me != null:
		me.look = b


## "At that front gate. Well. NEAR that front gate." And round the back. He
## comes back from her to you, and stands so that you have his face and the wall.
func plan() -> void:
	var b := man("bulwark")
	if b == null:
		return
	_run += 1
	var me := place.stage.me
	var gate := Vector3(0.0, ColdLand.LOW + 5.0, ColdLandWall.Z)
	var near := Vector3(-34.0, ColdLand.LOW + 5.0, ColdLandWall.Z)
	var round_ := Vector3(-150.0, 4.0, -60.0)
	var g := {"at": gate}
	var h := hands("bulwark")
	h.free_up()
	h.lean = 0.0
	loose("bulwark")
	b.look = you_eye()
	if me != null:
		me.look = b
	b.pace = 1.2
	b.go([place.on(2.72, -5.30)], -PI * 0.5 + 0.12)
	await until(func() -> bool: return _there(b) or b.pos().distance_to(Vector2(2.72, -5.30)) < 0.2 and absf(angle_difference(b.yaw, -PI * 0.5)) < 0.5, 5.0)
	b.pace = 0.0
	var s := point("bulwark", func() -> Vector3: return g.at, "r")
	await wait(0.25)
	b.look = gate
	if me != null:
		me.look = Vector3(1.9, 1.0, -8.0)
	for id in yours():
		man(id).hears(gate, 0.4 + 0.17 * ((int(id.right(1)) * 3) % 8))
	await wait(1.5)
	b.look = you_eye()
	await wait(1.4)
	# ... well.
	b.look = gate
	await wait(0.35)
	var from := t
	while t - from < 0.9:
		g.at = gate.lerp(near, smoothstep(0.0, 0.9, t - from))
		await ticked
	b.look = you_eye()
	await wait(1.1)
	h.free_up(s)
	if me != null:
		me.look = b
	await wait(1.7)
	# He'll look at me: his own thumb on his own chest. And then a big way round.
	h.to("l", "me", func() -> Array: return [Vector3(0.045, 1.24 + 0.012 * sin(t * 7.0), 0.235), Vector3(-0.80, 0.30, -0.12).normalized(), Vector3(-0.05, -0.15, -1.0).normalized(), 0.55], 0.55)
	await wait(1.5)
	h.free_up("l")
	await wait(0.15)
	g.at = near
	point("bulwark", func() -> Vector3: return g.at, "r")
	b.look = near
	from = t
	while t - from < 2.0:
		g.at = near.lerp(round_, smoothstep(0.25, 2.0, t - from))
		await ticked
	b.look = you_eye()
	await wait(0.6)
	h.free_up("r")
	loose("bulwark", false)
	if me != null:
		b.face(me.rig.global_position)


## "Mind the step." He shows them where it is, and they go. The first one steps
## over it, and so do the others, each when he's there.
func step_(says: bool) -> void:
	var b := man("bulwark")
	var me := place.stage.me
	var hole := Vector3(ColdLandCamp.HOLE.get_center().x, 0.0, ColdLandCamp.HOLE.get_center().y)
	if b != null:
		b.look = you_eye()
	if b != null and says:
		loose("bulwark")
		await wait(1.5)
		b.face(hole)
		b.look = hole
		await wait(0.3)
		point("bulwark", func() -> Vector3: return hole)
	if me != null:
		me.look = hole + Vector3(1.2, 0.75, 0)
	leave()
	await wait(3.4)
	stop_pointing("bulwark")
	if b != null:
		b.look = you_eye()


func leave() -> void:
	var all := yours()
	# (whoever is nearest to the planks goes first)
	all.sort_custom(func(a, b): return man(a).pos().distance_to(Vector2(-2.3, -3.6)) < man(b).pos().distance_to(Vector2(-2.3, -3.6)))
	for i in all.size():
		var m := man(all[i])
		m.look = null
		m.pace = 1.32 + 0.05 * (i % 3)
		var row := -3.62 + (0.17 if i % 2 == 0 else -0.17)
		m.go([place.on(-2.5, row), place.on(-9.0, row), place.on(-13.0 - 0.9 * (i % 4), -3.4 + 0.5 * (i % 3))], -PI * 0.5)
		m.wait = 0.15 + i * 0.9
		_minds(all[i])


## His eyes go down to the hole as he comes to it.
func _minds(id: String) -> void:
	var m := man(id)
	var at := Vector2(ColdLandCamp.HOLE.get_center().x, ColdLandCamp.HOLE.get_center().y)
	await until(func() -> bool: return m.pos().distance_to(at) < 1.9, 14.0)
	if m.pos().distance_to(at) > 2.2:
		return
	var h := ShipHands.of(m)
	h.head = Vector2(0.0, 26.0)
	await until(func() -> bool: return m.pos().x < at.x + 0.15, 3.0)
	h.head = Vector2.ZERO
