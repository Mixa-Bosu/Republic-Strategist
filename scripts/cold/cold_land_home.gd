class_name ColdLandHome
extends RefCounted
## The evening after, at the tanks: nineteen men come out of the dark field in a
## line, each with a hand on the shoulder of the one in front. Commander Bulwark
## counts them with one finger, and then he counts them again. Hatch stands next
## to his own tank and doesn't know her. Then they all look at the black wall.
##
##   var h := ColdLandHome.new(place) ; h.build()      marks, and the sixteen without a name
##   h.home()       they come (cue home) ; counted     signal through place.done
##   h.her()        "Where's my tank?"                 h.polished()
##   h.look_at_it() the line breaks up, you go up to the front
##   h.word()       "Four minutes, Commander."         h.flinch(1.0)   h.duck()   h.after_it()

## The way they come: from behind the tanks on the left, through the light of
## their lamps, to where the polished one stands.
const WAY := [Vector2(-17.0, -31.0), Vector2(-9.5, -21.5), Vector2(-4.2, -16.9), Vector2(-0.4, -14.6), Vector2(1.55, -12.1), Vector2(2.25, -9.55)]
const FIRST := 7.6                    ## how far the first still has to go when you see them
const APART := 0.60
const FRONT := Vector2(0.10, -8.35)   ## where you see it from
## Where each of them goes when the line breaks up, and which way he looks: left
## and right of you, never before a gun, and the middle left open for the wall.
## The first three have names and stay with their tank. The ones behind them go
## down the right side and the back half of the line down the left one, whoever
## is in front the furthest: so nobody has to get past anybody.
const PLACES := [
	[3.02, -9.86, 176.0], [2.98, -11.02, 184.0], [3.08, -12.16, 178.0],
	[2.62, -4.72, 188.0], [1.50, -6.50, 184.0], [2.92, -8.00, 191.0], [1.98, -9.05, 186.0], [2.04, -10.30, 182.0], [2.20, -11.55, 189.0], [2.92, -13.22, 180.0],
	[-3.02, -4.62, 172.0], [-2.12, -6.28, 176.0], [-1.28, -6.78, 171.0], [-2.10, -9.05, 175.0], [-3.10, -10.06, 168.0], [-2.24, -10.92, 178.0], [-3.06, -11.62, 170.0], [-2.38, -12.42, 174.0], [-3.02, -13.42, 169.0]]
const LAST_RIGHT := 9                 ## (number 9 is the last who goes down the right side)
const YOURS := [[-2.42, -7.45, 24.0], [2.38, -7.30, -120.0], [-3.02, -8.95, 60.0], [1.89, -5.48, 200.0], [-1.32, -5.35, 160.0], [3.12, -5.86, 210.0], [-3.04, -5.82, 150.0], [0.75, -4.65, 190.0]]

var place: ColdLand
var acts: ColdLandActs
var chain: ColdChain
var all: Array = []                   ## their ids, first to last
var counting := false
var broke := false
var _mine := false
var _way := PackedVector2Array()
var _long := 0.0


func _init(p: ColdLand, a: ColdLandActs) -> void:
	place = p
	acts = a


func build() -> void:
	for q in WAY:
		_way.append(q)
	_long = CrewPaths.length(_way)
	all = ["hatch", "gauge", "tread"]
	for i in 16:
		all.append("w%d" % (i + 1))
	for i in all.size():
		var x := _start(i)
		place.marks["c%d" % (i + 1)] = x
		var to: Array = PLACES[i]
		place.mark("q%d" % (i + 1), place.on(to[0], to[1]), to[2])
	for i in 8:
		place.mark("y%d" % (i + 1), place.on(YOURS[i][0], YOURS[i][1]), YOURS[i][2])
	place.mark("start", place.on(-0.55, -5.9), 170.0)
	place.mark("count", place.on(-1.75, -9.75), 74.0)
	place.mark("front", place.on(FRONT.x, FRONT.y), 180.0)
	var kinds := ["infantry", "ordnance", "infantry", "heavy", "pilot", "infantry", "ordnance", "infantry"]
	for i in 16:
		var id: String = all[i + 3]
		var rig := ColdLandCamp.clone(id, kinds[i % 8], "corporal" if i % 5 == 2 else "private", 7120 + i * 37)
		rig.wear(false)
		place.add_child(rig)
		rig.transform = place.marks["c%d" % (i + 4)]
		place.men[id] = rig


## Where the man with number `i` is when you first see them, on his way.
func _start(i: int) -> Transform3D:
	var s := _long - FIRST - i * APART
	var p := CrewPaths.smooth(_way, s, _long)
	var q := CrewPaths.smooth(_way, s + 0.3, _long)
	return Transform3D(Basis(Vector3.UP, atan2(q.x - p.x, q.y - p.y)), place.on(p.x, p.y))


func home() -> void:
	chain = ColdChain.new(place)
	for i in all.size():
		var m := acts.man(all[i])
		if m == null:
			continue
		m.put(_start(i))
		var s := _long - FIRST - i * APART
		var left := []
		for q in _way:
			if CrewPaths.length(_way) - _to_end(q) > s + 0.5:
				left.append(q)
		var l := chain.add(m, left, "r" if (i * 5) % 7 < 4 else "l", false, 0.0, [0.0, -0.06, 0.05, -0.03, 0.07, 0.0, -0.05][i % 7])
		l.own = [1.0, 0.91, 1.09, 0.96][i % 4]
	chain.go = true
	_count()


func _to_end(q: Vector2) -> float:
	var i := WAY.find(q)
	return CrewPaths.length(_way.slice(i)) if i < WAY.size() - 1 else 0.0


func tick(dt: float) -> void:
	if chain != null and not broke:
		chain.tick(dt)
	_your_eyes(dt)


## While it comes down your eyes are on it: the picture draws in on the wall,
## slowly, and lets go of it again when it's over. You can still look about.
func _your_eyes(dt: float) -> void:
	var s := place.stage
	var f: ColdLandFall = place.get("fall")
	if s == null or f == null or not f.going or s.me == null:
		return
	if not s.view in ["eyes", "free"] or f.clock > ColdLandFall.FLAT + 4.0:
		if _mine:
			s.flown = {}
			_mine = false
		return
	_mine = true
	var k := smoothstep(-0.5, 3.4, f.clock) * (1.0 - smoothstep(ColdLandFall.FLAT - 1.0, ColdLandFall.FLAT + 3.6, f.clock))
	var at := s.you.eye()
	if float(s._shake[1]) > 0.0:
		s._shake[1] = float(s._shake[1]) - dt
		var a := pow(clampf(float(s._shake[1]) / float(s._shake[2]), 0.0, 1.0), 1.4) * float(s._shake[0]) / 14.0
		var t := acts.t * TAU
		at *= Transform3D(Basis.from_euler(Vector3(sin(t * 6.3) + 0.6 * sin(t * 9.7 + 1.0), 0.6 * sin(t * 5.1 + 2.0), 0.9 * sin(t * 7.1 + 0.5)) * 0.010 * a), Vector3(sin(t * 5.7), sin(t * 8.9 + 0.7), 0.0) * 0.014 * a)
	s.flown = {"at": at, "fov": lerpf(LiveStage.FOV_EYES, 52.0, k)}


# ---------------------------------------------------------------- he counts

func _head(i: float) -> Vector3:
	var a := acts.man(all[clampi(floori(i), 0, all.size() - 1)])
	var b := acts.man(all[clampi(floori(i) + 1, 0, all.size() - 1)])
	if a == null or b == null:
		return place.on(0, -14, 1.5)
	var up := Vector3(0, 1.42, 0)
	return (a.rig.global_position + up).lerp(b.rig.global_position + up, smoothstep(0.35, 0.95, fposmod(i, 1.0)))


## One finger along the line, a small stop at every man; at the last one he
## holds it a moment, and then he goes back and does it again, quicker.
func _count() -> void:
	var b := acts.man("bulwark")
	if b == null:
		return
	acts.loose("bulwark")
	var g := {"i": 0.0, "dip": 0.0}
	b.look = _head(0.0)
	# (square to the front half of the line, and round to the back half when he gets
	# there: his arm goes along it and never across his chest)
	await acts.wait(0.55)
	_faces(b, 138.0)
	await acts.wait(0.95)
	var h := acts.hands("bulwark")
	ColdLandActs.finger(h, "r", "count")
	h.to("r", "count", func() -> Array:
		return ColdLandActs.aim(b, "r", _head(g.i) + Vector3(0, float(g.dip), 0), 0.56), 0.7, Vector3(0.9, -0.55, -0.3))
	counting = true
	await acts.wait(0.5)
	for round_ in 2:
		var beat := 0.35 if round_ == 0 else 0.23
		var from := acts.t
		var far := false
		while true:
			g.i = minf((acts.t - from) / beat, float(all.size() - 1) + 0.0)
			g.dip = -0.10 - 0.55 * pow(sin(PI * fposmod(g.i, 1.0)), 2.0) * (1.0 if g.i < all.size() - 1 else 0.0)
			b.look = _head(maxf(0.0, float(g.i) - 0.4))
			if not far and g.i > 6.5:
				far = true
				_faces(b, 182.0)
			_with_it(b, h, g.i)
			if (acts.t - from) / beat > all.size() - 0.4:
				break
			await acts.ticked
		await acts.wait(0.55 if round_ == 0 else 0.35)
		if round_ == 0:
			# (back to the first one: that can't be right, or can it?)
			var back := acts.t
			_faces(b, 138.0)
			while acts.t - back < 0.75:
				g.i = lerpf(all.size() - 1.0, 0.0, smoothstep(0.0, 0.75, acts.t - back))
				b.look = _head(g.i)
				_with_it(b, h, g.i)
				await acts.ticked
			await acts.wait(0.15)
	counting = false
	h.turn = 0.0
	h.free_up("r")
	b.look = acts.you_eye()
	await acts.wait(0.35)
	place.done.emit("counted")


static func _faces(m: LiveMan, yaw: float) -> void:
	m.face(m.rig.global_position + Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw))) * 4.0)


## His shoulders go with his arm.
func _with_it(m: LiveMan, h: ShipHands, i: float) -> void:
	h.turn = clampf(rad_to_deg(angle_difference(m.yaw, m._yaw_to(_head(i)))) * 0.45, -24.0, 24.0)


# ---------------------------------------------------------------- his tank

func _tank() -> Node3D:
	return (place.get("guns") as ColdLandGuns).hulls[ColdLandGuns.SHINE]


## "Where's my tank?" He looks past her for his own.
func asks() -> void:
	var a := acts.man("hatch")
	var b := acts.man("bulwark")
	if a == null or b == null:
		return
	b.look = null
	b.pace = 1.3
	b.go([place.on(0.95, -9.15)], null)
	b.to["see"] = a.rig.global_position
	a.look = Vector3(-6.0, 1.4, -8.0)
	await acts.wait(1.5)
	a.look = b


## "I polished it." His thumb, at what stands right behind Hatch.
func polished() -> void:
	var a := acts.man("hatch")
	var b := acts.man("bulwark")
	if a == null or b == null:
		return
	var her := _tank().global_transform * Vector3(1.4, 1.0, 0.2)
	await acts.until(func() -> bool: return b.doing == LiveMan.STAND, 3.0)
	acts.point("bulwark", func() -> Vector3: return her)
	b.look = a
	await acts.wait(0.75)
	_free("hatch")
	a.look = her
	a.face(her)
	await acts.wait(1.5)
	acts.stop_pointing("bulwark")
	acts.loose("bulwark", false)
	# He goes the two steps up to her, and his hand goes over the paint.
	a.pace = 1.0
	var at := _tank().global_transform * Vector3(2.86, 0, 0.55)
	a.go([place.on(at.x, at.z)], null)
	a.to["see"] = her
	await acts.until(func() -> bool: return a.arrived and a.doing == LiveMan.STAND, 4.0)
	var h := acts.hands("hatch")
	var from := acts.t
	h.to("r", "paint", func() -> Array:
		var x := ColdLandActs.his(a)
		var u := sin((acts.t - from) * 1.5 - 1.2)
		var p := _tank().global_transform * Vector3(1.93, 0.715, 0.55 + 0.16 * u)
		return [x * p, (x.basis * (_tank().global_basis * Vector3(-1.0, 0.0, 0.25))).normalized(), Vector3(0, -1, 0), 0.05], 0.8, Vector3(0.8, -0.5, -0.3))
	h.lean = 12.0
	await acts.wait(3.4)
	h.free_up("r")
	h.lean = 0.0


## One of the line is his own man again.
func _free(id: String) -> void:
	var m := acts.man(id)
	if m == null or not m.free:
		return
	var h := acts.hands(id)
	h.free_up()
	# (LiveMan.take_over without its reset of the body: he comes straight out of a
	# walk, and a reset would jerk his hips back by a hand's breadth)
	m.free = false
	m.yaw = CrewBody._yaw(m.rig.global_basis)
	m.doing = LiveMan.STAND
	m.turn = {}
	m.spin = 0.0
	m.speed = 0.0
	m.clip = m.man.playing()
	acts.loose(id)
	m.pose = ""
	m.stood = randf_range(4.0, 9.0)
	# (and the one behind him has nobody to hold on to any more)
	var i := all.find(id)
	if i >= 0 and i + 1 < all.size() and acts.man(all[i + 1]) != null:
		acts.hands(all[i + 1]).free_up()
	if chain != null:
		chain.links = chain.links.filter(func(l): return l.m != m)
		# (nobody moves up into his place: they have come as far as they wanted to)
		for l in chain.links:
			l.late = INF


# ---------------------------------------------------------------- the wall

## They let go of each other, one after the other, and find a place to see it
## from. Bulwark goes up to the front, and you with him.
func look_at_it() -> void:
	var s := place.stage
	var b := acts.man("bulwark")
	var wall := Vector3(0, 3.0, -96.0)
	broke = true
	for i in all.size():
		_goes(i, wall)
	if b != null:
		b.look = null
		b.pace = 1.3
		b.go([place.on(-1.15, -10.35)], PI - 0.10)
	await acts.wait(0.7)
	if s.me != null:
		s.walk("you", ["front"])
		s.me.look = wall
	var k := 0
	for id in acts.yours():
		k += 1
		acts.man(id).look = null
		acts.man(id).hears(wall, 0.4 + 0.3 * ((k * 3) % 8))
		_turns_to_it(id, 0.8 + 0.45 * ((k * 5) % 8), wall)
	await acts.until(func() -> bool: return b == null or acts._there(b), 5.0)
	if b != null:
		b.look = acts.you_eye()
		b.face(acts.you_eye())


func _turns_to_it(id: String, late: float, wall: Vector3) -> void:
	await acts.wait(late)
	var m := acts.man(id)
	if m != null and m.arrived:
		m.face(wall)


func _goes(i: int, wall: Vector3) -> void:
	var id: String = all[i]
	# (the front of the line lets go first, and the back half of it a little after:
	# one after the other, never two at once)
	var late := 2.1
	if i in [1, 2]:
		late = [0.15, 0.55][i - 1]
	elif i > 0 and i <= LAST_RIGHT:
		late = 1.60 + 0.44 * (i - 3)
	elif i > 0:
		late = 0.30 + 0.50 * (i - LAST_RIGHT - 1)
	await acts.wait(late + 0.07 * ((i * 5) % 4))
	if id != "hatch":
		_free(id)
	var m := acts.man(id)
	if m == null:
		return
	acts.hands(id).free_up()
	acts.hands(id).lean = 0.0
	m.look = null
	var x: Transform3D = place.marks["q%d" % (i + 1)]
	# (who has the longest way steps out, so nobody treads on his heels)
	m.pace = (1.36 - 0.035 * float((i - 3) if i <= LAST_RIGHT else (i - LAST_RIGHT - 1)) if i > 2 else 1.06) + 0.02 * ((i * 3) % 4)
	# (whoever goes by you goes round you)
	var by := []
	var s := signf(x.origin.x)
	if i > 2:
		for q: Vector2 in [Vector2(1.62, -11.6), Vector2(1.80, -8.75)] if s > 0.0 else [Vector2(-2.12, -12.6), Vector2(-1.98, -8.75)]:
			if q.y > m.pos().y + 0.7 and q.y < x.origin.z - 0.1:
				by.append(place.on(q.x, q.y))
	m.go(by + [x.origin], CrewBody._yaw(x.basis))
	await acts.until(func() -> bool: return acts._there(m), 16.0)
	m.look = null
	m.hears(wall, 0.1)


## The word. He turns round to them, his arm goes up, everybody waits, and it
## comes down.
func word() -> void:
	var b := acts.man("bulwark")
	var s := place.stage
	var wall := Vector3(0, 3.0, -96.0)
	if s.me != null:
		s.me.look = wall
	if b != null:
		var h := acts.hands("bulwark")
		acts.loose("bulwark")
		b.look = null
		b.face(wall)
		await acts.wait(0.9)
		h.to("r", "up", func() -> Array: return [Vector3(-0.25, 2.02 + 0.004 * sin(acts.t * 9.0), 0.10), Vector3(0.05, 1.0, 0.03).normalized(), Vector3(0.1, 0.0, 1.0).normalized(), 0.04], 0.75, Vector3(0.6, 0.1, -0.5))
		h.head = Vector2(12.0, 0.0)
		await acts.wait(1.7)
		h.to("r", "now", func() -> Array: return [Vector3(-0.30, 0.98, 0.50), Vector3(-0.10, -0.25, 0.96).normalized(), Vector3(0.0, -0.96, -0.25).normalized(), 0.04], 0.26, Vector3(0.8, -0.4, -0.3))
		h.head = Vector2.ZERO
		await acts.wait(0.20)
	place.get("fall").begin()
	for id in acts.yours() + all:
		var m := acts.man(id)
		if m != null and m.arrived:
			m.look = wall + Vector3(randf_range(-14, 14), 4.0, 0)
	await acts.wait(0.9)
	if b != null:
		acts.hands("bulwark").free_up("r")
		b.holds("walk/at_ease")


## A blast over there: heads go down for a moment, a knee gives, one or two have
## an arm up, and then they look again. Bulwark stands as he stood.
func flinch(hard: float) -> void:
	var k := 0
	for id in acts.yours() + all:
		k += 1
		_flinches(id, k, hard)


func _flinches(id: String, k: int, hard: float) -> void:
	var m := acts.man(id)
	if m == null or not m.arrived:
		return
	await acts.wait(0.03 + 0.045 * ((k * 5) % 7))
	var h := acts.hands(id)
	var way := (k * 7 + int(hard * 10.0)) % 6
	# (the springs in ShipHands take 0.4 s: he's halfway down when it lets go of him)
	h.lean = hard * [24.0, 13.0, 30.0, 8.0, 18.0, 5.0][way]
	h.sink = hard * [0.12, 0.05, 0.20, 0.03, 0.09, 0.02][way]
	h.head = Vector2([8.0, 0.0, -12.0, 22.0, 0.0, -16.0][way], [16.0, 20.0, 24.0, 6.0, 12.0, 9.0][way]) * hard
	h.turn = hard * [0.0, 9.0, 0.0, 14.0, -10.0, -7.0][way]
	var s := "l" if k % 2 == 0 else "r"
	if way == 2:
		var d := 1.0 if s == "l" else -1.0
		h.to(s, "eyes", func() -> Array: return [Vector3(-d * 0.02, 1.62 - h.sink * 0.8, 0.31 + h.lean * 0.005), Vector3(-d * 0.93, 0.30, 0.05).normalized(), Vector3(-d * 0.05, 0.12, 1.0).normalized(), 0.12], 0.36, Vector3(0.95, 0.15, 0.1))
	await acts.wait(0.36)
	h.lean *= 0.32
	h.sink *= 0.35
	h.turn *= 0.4
	h.head = Vector2(h.head.x * 0.2, 3.0)
	await acts.wait(0.55 + 0.17 * ((k * 3) % 6))
	if h.does(s) == "eyes":
		h.free_up(s)
	h.lean = 0.0
	h.sink = 0.0
	h.turn = 0.0
	h.head = Vector2.ZERO


## The dust is here. Heads go down, an arm before the eyes, a shoulder into it,
## each in his own way. Bulwark stands as he stood.
func duck() -> void:
	var k := 0
	for id in acts.yours() + all:
		k += 1
		_ducks(id, k)


func _ducks(id: String, k: int) -> void:
	var m := acts.man(id)
	if m == null or not m.arrived:
		return
	await acts.wait(0.05 + 0.13 * ((k * 5) % 9))
	var h := acts.hands(id)
	var way := (k * 7) % 5
	h.lean = [13.0, 7.0, 16.0, 5.0, 10.0][way]
	h.head = Vector2([0.0, 30.0, 0.0, -34.0, 0.0][way], [20.0, 8.0, 26.0, 10.0, 16.0][way])
	h.sink = [0.10, 0.03, 0.16, 0.02, 0.07][way]
	h.turn = [0.0, 18.0, 0.0, -20.0, 0.0][way]
	if way != 1:
		var s := "l" if k % 2 == 0 else "r"
		var d := 1.0 if s == "l" else -1.0
		h.to(s, "eyes", func() -> Array: return [Vector3(-d * 0.04, 1.60 - h.sink * 0.8, 0.30 + h.lean * 0.006), Vector3(-d * 0.93, 0.30, 0.05).normalized(), Vector3(-d * 0.05, 0.12, 1.0).normalized(), 0.12], 0.42, Vector3(0.95, 0.15, 0.1))
	await acts.wait(2.6 + 0.35 * ((k * 3) % 7))
	h.free_up()
	h.lean = 0.0
	h.sink = 0.0
	h.turn = 0.0
	h.head = Vector2(0.0, 6.0)
	await acts.wait(1.2)
	h.head = Vector2.ZERO


## "Tell you what." He turns to you, white with dust.
func after_it() -> void:
	var b := acts.man("bulwark")
	if b == null:
		return
	var h := acts.hands("bulwark")
	b.look = acts.you_eye()
	if place.stage.me != null:
		place.stage.me.look = b
	await acts.from_behind("bulwark")
	acts.loose("bulwark")
	b.face(acts.you_eye())
	await acts.wait(1.7)
	# (your channel: two fingers on the button at his wrist)
	h.to("l", "wrist", func() -> Array: return [Vector3(0.06, 1.12, 0.32), Vector3(-0.92, 0.10, 0.38).normalized(), Vector3(-0.1, -0.9, -0.42).normalized(), 0.35], 0.6, Vector3(0.9, -0.55, -0.2))
	h.to("r", "taps", func() -> Array: return [Vector3(0.115, 1.215 - 0.018 * maxf(0.0, sin(acts.t * 8.0)), 0.325), Vector3(0.62, -0.45, 0.64).normalized(), Vector3(0.15, -0.9, -0.4).normalized(), 0.30], 0.65, Vector3(0.9, -0.4, -0.2))
	await acts.wait(2.4)
	h.free_up()
	acts.loose("bulwark", false)
