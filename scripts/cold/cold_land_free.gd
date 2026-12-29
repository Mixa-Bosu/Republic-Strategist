class_name ColdLandFree
extends RefCounted
## The hour you have to yourself at the 38th's tanks, before the alarm posts go
## off, and how they come back from there. Your men stroll off, Commander Bulwark
## goes on polishing, and five of his have something to say: the lookout on the
## bank, the one across from Gauge's empty place at the cards, the one at the
## stove, the one on the fender with his tins, the one with the spanner.
##
##   var f := ColdLandFree.new(place, acts)
##   f.things()            the empty place, the tins, the lookout's glasses, the
##                         three red lights far off (after ColdLandCamp.men)
##   f.begin()             off they go
##   f.met("crew9")        you've talked to him: one more on the goal list
##   f.over()              the goal list goes
##   f.back()              the ones from the yard come in along the planks
##   f.tick(dt)

const FIVE := ["crew9", "crew3", "crew5", "crew1", "crew6"]
const BANK := Vector2(-1.05, -12.35)                 ## where the lookout stands
const POSTS := Vector3(-68.0, 20.6, 0.0)             ## the red lights, on their masts behind the wall (up from LOW)
const APART := Vector3(6.5, 0.0, -5.0)               ## from one to the next
## Where your men go, and what they look at there: [x, z, yaw, seconds till he sets off].
const STROLL := [[-8.10, 3.95, 215.0, 1.4], [8.35, -0.55, 8.0, 2.3], [1.25, -11.95, 178.0, 3.4], [4.75, -3.30, 166.0, 5.0],
	[-10.45, 3.95, 146.0, 2.9], [1.75, 9.30, 20.0, 4.2], [2.45, -12.15, 190.0, 5.6], [6.95, 0.15, 74.0, 6.4]]
## Where they stand when the others come back: out of the way of the planks, their eyes on them.
const WAITS := [[3.75, -3.75, 268.0], [2.70, -1.60, 250.0], [4.80, -3.10, 264.0], [-0.95, -0.90, 214.0], [2.20, -5.75, 296.0], [3.60, -5.10, 282.0], [1.05, -1.25, 232.0], [5.60, -4.10, 270.0]]
## ... and where these end up: Bulwark, his man, your two.
const HOME := {"bulwark": Vector2(0.52, -3.98), "crew6": Vector2(-0.30, -2.98), "m1": Vector2(-0.10, -5.10), "m2": Vector2(-1.55, -3.10)}

var place: ColdLand
var acts: ColdLandActs
var hud: VetHud
var talked := {}
var _tins: Array = []                ## [node, speed, spin, how often it has hit the ground]
var _falls := false
var _glasses: Node3D
var _t := 0.0


func _init(p: ColdLand, a: ColdLandActs) -> void:
	place = p
	acts = a


# ================================================================ what is there for it

func things() -> void:
	var t := ColdLandCamp.TABLE
	# Gauge's place at the cards: his stool, his helmet on it, his hand dealt.
	var s := EnvProps.named("field/camp.glb", "Stool", Color("b0a596"))
	s.position = place.on(t.x + 0.12, t.y + 1.02, -0.02)
	s.rotation_degrees.y = 190.0
	place.add_child(s)
	place.solid(s.position, Vector3(0.4, 0.4, 0.4), 0.0)
	var back := Models.mat(Color("8c3126"), 0.0, 0.7)
	for k in 5:
		place.box(Vector3(0.060, 0.0016, 0.090), Vector3(t.x + 0.10 + 0.004 * k, place.land(t.x, t.y) + 0.4465 + k * 0.0017, t.y + 0.20), back, place, Vector3(0, 184.0 + 4.0 * sin(k * 2.3), 0))
	# A stack of ration tins on the fender, by the elbow of the man with the mug.
	var h: Node3D = place.get("guns").hulls[3]
	for i in 7:
		var row := i % 2
		var n := VetProps.put(place, "tin", Vector3.ZERO, 0.0, 0.92)
		var up := 0.106 * (i / 2)
		n.transform = h.transform * Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * 0.92), Vector3(-1.99 + 0.012 * sin(i * 3.1), 0.690 + up, -2.12 - 0.118 * row + 0.01 * cos(i * 1.7)))
		_tins.append([n, Vector3.ZERO, Vector3.ZERO, 0])
	# Three red lights over the far corner of the wall: the alarm posts behind it,
	# as long as they are on.
	if String(Cold.state().get("part", "")) == "easy":
		return
	for i in 3:
		var at := post(i)
		place.box(Vector3(0.34, 9.0, 0.34), at - Vector3(0, 4.5, 0), Models.mat(Color("0d0f14"), 0.3, 0.7), place)
		for e: Array in [[4.2, 0.9], [1.3, 1.0]]:
			var g := CineKit.glow(e[0], Color("ff3322"), e[1])
			g.position = at
			place.add_child(g)


## Where the light of the first, second or third one is.
static func post(i: int) -> Vector3:
	return Vector3(POSTS.x, ColdLand.LOW + POSTS.y, ColdLandWall.Z - 9.0) + APART * float(i)


## What the lookout has at his eyes.
static func glasses() -> Node3D:
	var n := Node3D.new()
	var hull := Models.mat(Color("3a3f3a"), 0.35, 0.55)
	var dark := Models.mat(Color("15181a"), 0.4, 0.45)
	var parts := [[Vector3(0.168, 0.066, 0.088), Vector3(0, 0, 0.0), hull], [Vector3(0.150, 0.020, 0.070), Vector3(0, 0.041, -0.004), dark], [Vector3(0.036, 0.022, 0.040), Vector3(0, 0.058, 0.0), hull], [Vector3(0.140, 0.050, 0.026), Vector3(0, -0.002, -0.052), dark]]
	for e in parts:
		var m := MeshInstance3D.new()
		m.mesh = ShipKit.box(e[0])
		m.material_override = e[2]
		m.position = e[1]
		n.add_child(m)
	for s in [-1.0, 1.0]:
		var tube := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.031
		c.bottom_radius = 0.027
		c.height = 0.050
		c.radial_segments = 20
		tube.mesh = c
		tube.material_override = dark
		tube.rotation_degrees.x = 90.0
		tube.position = Vector3(s * 0.043, 0, 0.066)
		n.add_child(tube)
		var lens := MeshInstance3D.new()
		var d := CylinderMesh.new()
		d.top_radius = 0.025
		d.bottom_radius = 0.025
		d.height = 0.002
		d.radial_segments = 20
		lens.mesh = d
		lens.material_override = Models.glow(Color("6a2f1c"), 0.55)
		lens.rotation_degrees.x = 90.0
		lens.position = Vector3(s * 0.043, 0, 0.0915)
		n.add_child(lens)
	return n


## The lookout: both elbows out, the glasses at his visor, slowly along the wall
## and back. Talked to he takes them down, and shows you where.
func looks_out(i: ColdLandCamp.Idler, dt: float) -> void:
	if _glasses == null:
		_glasses = glasses()
		place.add_child(_glasses)
		i.data["down"] = 0.0
		i.data["shows"] = 0.0
		i.hands.keep(_glasses, func() -> Transform3D:
			var u := smoothstep(0.0, 1.0, float(i.data.down))
			var r := i.rig
			var hd := r.global_transform.affine_inverse() * r.bone_pos("head")
			var eyes := Transform3D(Basis(Vector3.RIGHT, 0.04), hd + Vector3(0, 0.055, 0.205))
			var chest := Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0.05, 1.20, 0.30))
			return r.global_transform * eyes.interpolate_with(chest, u))
	i.data.down = move_toward(float(i.data.down), float(i.data.get("asked", 0.0)), dt / 0.7)
	i.data.shows = move_toward(float(i.data.shows), float(i.data.get("points", 0.0)), dt / 0.8)
	var sweep := sin(i.t * 0.17) + 0.35 * sin(i.t * 0.41 + 1.0)
	i.hands.turn = 10.0 * sweep * (1.0 - float(i.data.down))
	for s in ["l", "r"]:
		var d := 1.0 if s == "l" else -1.0
		if s == "l" and float(i.data.get("points", 0.0)) > 0.5:
			continue
		i.hands.to(s, "glasses", func() -> Array:
			var g: Transform3D = i.rig.global_transform.affine_inverse() * _glasses.global_transform
			var at := g * Vector3(d * 0.098, -0.012, 0.004)
			return [at, (g.basis * Vector3(-d * 0.30, 0.55, 0.78)).normalized(), (g.basis * Vector3(-d * 0.96, -0.16, 0.05)).normalized(), 0.42], 0.01 if i.data.get("held", false) else 0.6, Vector3(1.0, -0.42, 0.10))
	i.data["held"] = true


# ================================================================ the hour itself

func _need_hud() -> void:
	if hud == null:
		hud = VetHud.new()
		place.add_child(hud)


func _list() -> void:
	_need_hud()
	hud.goals([["Choose two men: Commander Bulwark", false], ["Optional: Talk to the 38th: %d/%d" % [talked.size(), FIVE.size()], talked.size() >= FIVE.size()]])


func met(id: String) -> void:
	if not talked.has(id):
		talked[id] = true
		_list()


func over() -> void:
	if hud != null:
		hud.goals([])


## Everybody has time. Yours go and look at things, he goes back to his tank.
func begin() -> void:
	acts._run += 1
	var s := place.stage
	if s.me != null:
		s.me.look = null
	_list()
	var k := 0
	for id in acts.yours():
		var e: Array = STROLL[int(id.right(1)) - 1]
		_strolls(id, e)
		k += 1
	_polishes()


func _strolls(id: String, e: Array) -> void:
	await acts.wait(float(e[3]))
	var m := acts.man(id)
	if m == null:
		return
	m.look = null
	acts.loose(id, false)
	m.pace = 1.22 + 0.05 * (int(id.right(1)) % 4)
	m.go([place.on(e[0], e[1])], deg_to_rad(float(e[2])))


## Commander Bulwark at the plate he isn't sure about, with the cloth.
func _polishes() -> void:
	var b := acts.man("bulwark")
	if b == null:
		return
	var run := acts._run
	var tank := (place.get("guns") as ColdLandGuns).hulls[ColdLandGuns.SHINE]
	var spot := tank.global_transform * Vector3(0.72, 0, -3.37)
	await acts.wait(2.4)
	if run != acts._run:
		return
	acts.loose("bulwark", false)
	b.look = null
	b.pace = 1.2
	b.go([place.on(spot.x, spot.z)], tank.rotation.y)
	await acts.until(func() -> bool: return acts._there(b), 14.0)
	if run != acts._run:
		return
	acts.loose("bulwark")
	var h := acts.hands("bulwark")
	var from := acts.t
	b.look = tank.global_transform * Vector3(0.44, 1.25, -2.9)
	h.to("r", "her", func() -> Array:
		var u := acts.t - from
		# (round and round over one spot, and every so often he looks at it from the side)
		var rub := smoothstep(0.0, 0.6, fposmod(u, 7.0)) * (1.0 - smoothstep(5.0, 5.6, fposmod(u, 7.0)))
		var p := tank.global_transform * Vector3(0.44 + 0.085 * cos(u * 5.2) * rub, 1.20 + 0.055 * sin(u * 5.2) * rub, -2.90)
		var f := ColdLandActs.his(b).basis * tank.global_basis
		return [ColdLandActs.his(b) * p, (f * Vector3(0.35, 0.85, 0.25)).normalized(), (f * Vector3(0.05, 0.12, 1.0)).normalized(), 0.08], 0.8, Vector3(0.8, -0.6, -0.2))
	h.lean = 7.0


## He has heard you behind him: his hand comes off her, and he turns round.
func turns() -> void:
	var b := acts.man("bulwark")
	if b == null:
		return
	acts._run += 1
	var h := acts.hands("bulwark")
	h.free_up()
	h.lean = 0.0
	acts.loose("bulwark", false)
	b.face(acts.you_eye())
	b.look = acts.you_eye()


## What one of the five does while he tells you.
func tells(id: String, what: String) -> void:
	var i := _idler(id)
	if i == null:
		return
	match what:
		"down":
			i.data["asked"] = 1.0
			await acts.wait(0.55)
			i.data["points"] = 1.0
			var at := post(1)
			i.hands.to("l", "point", func() -> Array: return _aims(i, at), 0.7, Vector3(0.9, -0.55, -0.3))
			ColdLandActs.finger(i.hands, "l", "point")
			await acts.wait(3.4)
			i.hands.free_up("l")
			i.data["points"] = 0.0
			i.data["held"] = false
		"round":
			_turns_to(i)
		"up":
			# (and back to his wall)
			await acts.wait(0.4)
			var m := acts.man(id)
			if m != null:
				m.look = null
				m.face(place.on(BANK.x, BANK.y - 4.0))
			await acts.wait(0.9)
			i.data["asked"] = 0.0
		"ready":
			# (the nut can wait: he's coming along)
			i.act = Callable()
			i.hands.free_up()
			i.hands.lean = 0.0
			i.hands.head = Vector2.ZERO
			var m := acts.man(id)
			if m != null:
				m.pose = "gest/idle_neutral"
			await acts.wait(0.25)
			_turns_to(i)
		"tins":
			i.data["toast"] = 1.0
			await acts.wait(0.62)
			_knock()
			await acts.wait(1.1)
			i.data["toast"] = 0.0


func _turns_to(i: ColdLandCamp.Idler) -> void:
	var m := acts.man(i.id)
	if m != null:
		m.face(acts.you_eye())
		m.look = acts.you_eye()


func _aims(i: ColdLandCamp.Idler, at: Vector3) -> Array:
	var g := i.rig.global_transform.affine_inverse() * at
	var sh := Vector3(0.18, 1.42, 0.02)
	var way := (g - sh).normalized()
	way.z = maxf(way.z, 0.05)
	way = way.normalized()
	return [sh + way * 0.60, way, Vector3(-0.35, -0.9, 0.05), 0.24]


func _idler(id: String) -> ColdLandCamp.Idler:
	for i: ColdLandCamp.Idler in (place.get("camp") as ColdLandCamp).idle:
		if i.id == id:
			return i
	return null


## His elbow goes into the stack.
func _knock() -> void:
	if _falls:
		return
	_falls = true
	for k in _tins.size():
		var out := 1.0 - 0.1 * (k / 2)
		_tins[k][1] = Vector3(1.05 + 0.34 * (k / 2) + 0.2 * sin(k * 2.9), 0.55 + 0.22 * (k / 2), 0.95 * out + 0.45 * sin(k * 1.7))
		_tins[k][2] = Vector3(3.0 + k, 2.0 * sin(k * 2.0), -5.0 + 1.3 * k)
	Sfx.play_from("hammer_metal_2", place, (_tins[4][0] as Node3D).position, -13.0, 0.1, 1.7)


func tick(dt: float) -> void:
	_t += dt
	if not _falls:
		return
	for k in _tins.size():
		var e: Array = _tins[k]
		var n: Node3D = e[0]
		if int(e[3]) >= 4:
			continue
		e[1].y -= 9.8 * dt
		n.position += e[1] * dt
		var w: Vector3 = e[2]
		if w.length() > 0.01:
			n.global_rotate(w.normalized(), w.length() * dt)
		var low := place.land(n.position.x, n.position.z) + 0.045
		if n.position.y < low and e[1].y < 0.0:
			n.position.y = low
			e[3] = int(e[3]) + 1
			# (mud: they jump once, a hand high, and roll a little)
			var hard := absf(float(e[1].y))
			e[1] = Vector3(e[1].x * 0.45, hard * 0.24, e[1].z * 0.45)
			e[2] = w * 0.45
			if hard > 1.2:
				Sfx.play_from("hammer_metal_%d" % (1 + k % 4), place, n.position, -20.0 + 1.5 * hard, 0.12, 1.5 + 0.12 * (k % 3))
			if int(e[3]) >= 4:
				_lies(n)


## On its side, or on its end: a tin doesn't stop on its edge.
func _lies(n: Node3D) -> void:
	var b := n.basis.orthonormalized()
	var k := n.scale.x
	var up := b.y
	var to := Vector3.UP if up.y > 0.72 else (Vector3.DOWN if up.y < -0.72 else Vector3(up.x, 0, up.z).normalized())
	var axis := up.cross(to)
	if axis.length() > 0.001:
		b = Basis(axis.normalized(), up.angle_to(to)) * b
	var t := n.create_tween()
	t.tween_property(n, "quaternion", b.get_rotation_quaternion(), 0.14)
	n.scale = Vector3.ONE * k


# ================================================================ back again

## You wait at the tank. In they come along the planks: Commander Bulwark, the
## man with the wire cutters, and whoever of your two is on his feet.
func back(n: int, his_man: bool) -> void:
	acts._run += 1
	var run := acts._run
	var s := place.stage
	var row := -3.62
	var order := ["bulwark"] + (["crew6"] if his_man else []) + ["m1", "m2"].slice(0, n)
	(place.get("camp") as ColdLandCamp).let_off("crew6", his_man)
	# The others stand about already.
	var k := 0
	for id in acts.yours():
		if order.has(id):
			continue
		var e: Array = WAITS[k % WAITS.size()]
		var m := acts.man(id)
		m.put(Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), place.on(e[0], e[1])))
		k += 1
	var x := -7.0
	for id in order:
		var m := acts.man(id)
		if m == null:
			continue
		m.put(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, place.lie(x, row), row + (0.14 if order.find(id) % 2 == 0 else -0.14))))
		x -= 1.45
	if s.me != null:
		s.me.look = Vector3(-5.0, 1.35, -3.7)
	for id in order:
		_comes(id, order.find(id))
	var b := acts.man("bulwark")
	await acts.until(func() -> bool: return b == null or b.pos().distance_to(HOME.bulwark) < 1.5, 9.0)
	if run != acts._run:
		return
	if s.me != null:
		s.me.look = acts.man("crew6") if his_man else b
	await acts.wait(0.5)
	place.done.emit("back")


func _comes(id: String, i: int) -> void:
	var m := acts.man(id)
	if m == null:
		return
	m.look = null
	m.pace = [1.52, 1.44, 1.38, 1.46][i % 4]
	var to: Vector2 = HOME[id]
	m.wait = 0.0
	m.go([place.on(-2.0, -3.62), place.on(to.x, to.y)], null)
	if place.stage.me != null:
		m.to["see"] = place.stage.me.rig.global_position
	acts._minds(id)
