class_name RunDawn
extends RunPart
## Command's own trenches at first light. Rook comes out of the mine with a
## spade and no rifle; a trooper with no mud on him has one. The droids hold
## the rest of it, up to the barricade, and the men behind that have seen a
## trooper wave at them before (RunGate).

## Where he starts again: the tile, which way he looks, and how much of it is behind him.
const STOPS := {
	"": [Vector2i(68, 36), 90.0],
	"rifle": [Vector2i(54, 30), 90.0],
	"first": [Vector2i(44, 33), 180.0],
	"gun": [Vector2i(40, 15), 0.0],
	"flood": [Vector2i(22, 13), 180.0],
	"aid": [Vector2i(17, 19), 90.0],
	"bend": [Vector2i(10, 23), 0.0],
	"gate": [Vector2i(8, 19), 90.0],
}
const MUSIC := "juggernaut"
const MUSIC_DB := -15.0
const BANDAGE := 2.2

var far: RunFar
var ours: RunOurs
var manned: RunManned
var gate: RunGate
var fraud: RunFraud
var bandaged := false
var _heard_them := 0             # flashes in the fog so far
var _shows := 0.0
var _west := 0.0
var _taken := -1.0               # seconds since you've had the heavy blaster


func set_up(called := "run_far", w := []) -> void:
	super(called, w)


func _lay() -> void:
	far = place as RunFar
	_order = STOPS.keys()
	keep("b1", 6)
	keep("b2", 1)
	keep("gun", 1)
	ours = RunOurs.new(self)
	manned = RunManned.new(self, far.gun)
	gate = RunGate.new(self)
	fraud = RunFraud.new_one(self)


func _enters(at: String) -> void:
	var e: Array = STOPS.get(at, STOPS[""])
	walk.pos = place.mid(e[0])
	walk.yaw = deg_to_rad(e[1])
	walk.pitch = -0.03
	manned.reset()
	_taken = -1.0
	_heard_them = 0
	bandaged = past("aid")
	if at == "":
		rifle = ""
		packs = 0
	elif rifle == "":
		rifle = "dc15s"
		packs = maxi(packs, 3)
	ours.on = false
	ours.knows_you = false
	ours.up_until.clear()
	_mate_here(at)
	fraud.enters(not past("rifle"))
	gate.enters(past("gate"))
	if not past("first"):
		_a_row()
	if not past("gun"):
		_heavy()
	if not past("flood"):
		_flood()
	if not past("aid"):
		_shelf()
	if not past("bend"):
		_bend()
	if not past("gate"):
		_last_lot()
	use(far.gun.global_transform * Vector3(0, 1.15, 0.55), "Take the blaster", _takes_gun, _gun_free, 1.5)
	if at == "":
		goal("Reach command")
		after(2.2, func() -> void: say("rook", "There's no lamp."))
	elif not past("gate"):
		goal("Clear the trench")
	if past("aid") and not past("gate"):
		_clones_fire()
		Sfx.music(MUSIC, MUSIC_DB, 1.5)


## Epsilon comes out of the mine right behind him. He keeps his pistol down
## until there's something to fire at.
func _mate_here(at: String) -> void:
	if not RunStory.with_epsilon():
		return
	var back := Vector3(sin(walk.yaw), 0.0, cos(walk.yaw))
	var p := far.keep_out(Vector2(walk.pos.x + back.x * 1.3, walk.pos.z + back.z * 1.3), RunMate.WIDE, walk.pos.y)
	mate = RunMate.on(self, Vector3(p.x, walk.pos.y, p.y), rad_to_deg(walk.yaw) + 180.0)
	mate.fires = RunMate.HOLDS if at == "" else RunMate.FREE


# ================================================================ who is there

func _done(called: String, then := Callable()) -> Callable:
	return func() -> void:
		mark(called)
		if then.is_valid():
			then.call()


## Four of them, on their way along it in a row.
func _a_row() -> void:
	var s := squad("first", [place.zone(Vector2i(44, 32), Vector2i(47, 34)), place.zone(Vector2i(40, 30), Vector2i(44, 34))], 2, [2])
	for i in 4:
		put(s, "b1", place.mid(Vector2i(40, 33 - i)) + Vector3(0.0, 0, 0.3), 0.0)
	s.done.connect(_done("first"))


## They set off once he comes round the corner before.
func _they_come() -> void:
	if not squads.has("first") or not (squads.first as RunSquad).asleep:
		return
	var way: Array = []
	for c: Vector2i in [Vector2i(40, 34), Vector2i(44, 34), Vector2i(44, 32), Vector2i(47, 32), Vector2i(47, 34), Vector2i(50, 34), Vector2i(50, 30)]:
		way.append(place.dug.mid(c))
	for d: RunDroid in squads.first.droids:
		d.beat = way.duplicate()
		d.pace = 1.45
	after(2.0, func() -> void:
		if squads.has("first") and (squads.first as RunSquad).asleep:
			for l: String in ["Is this our trench now?", "We are in it.", "Then it is ours."]:
				say("b1", l))


## One behind it, three beside him, and it looks down the whole of it.
func _heavy() -> void:
	var s := squad("heavy", [place.zone(Vector2i(40, 13), Vector2i(43, 20))], 2)
	s.eyes = 21.0
	var g := put(s, "gunner", place.mid(RunFar.GUN), 0.0) as RunGunner
	g.behind(far.gun)
	put(s, "b1", place.mid(Vector2i(40, 15)) + Vector3(0.2, 0, 0.2), 10.0)
	put(s, "b1", place.mid(Vector2i(42, 14)), 60.0)
	put(s, "b1", place.mid(Vector2i(43, 16)), 0.0)
	s.done.connect(func() -> void:
		after(5.0, _from_behind))


## Four more, the way he came. By then it's his.
func _from_behind() -> void:
	if squads.has("behind") or past("gun"):
		return
	# (not on top of him, if he has still to come up here)
	if walk.pos.z > place.mid(Vector2i(40, 24)).z:
		after(1.0, _from_behind)
		return
	var s := squad("behind", [place.zone(Vector2i(40, 20), Vector2i(43, 34)), place.zone(Vector2i(40, 17), Vector2i(41, 24))], 3)
	for i in 4:
		put(s, "b1", place.mid([Vector2i(44, 34), Vector2i(44, 33), Vector2i(45, 32), Vector2i(46, 32)][i]), -90.0)
	s.presses = 1.6
	s.eyes = 30.0
	s.wake()
	s.saw(you.head())
	if manned.on or walk.pos.distance_to(far.gun.position) < 6.0:
		say("rook", "Behind me.")
	s.done.connect(_done("gun"))


## On the ground over the water, three to each side.
func _flood() -> void:
	var s := RunLipSquad.new(self, "flood", [])
	s.most = 2
	squads["flood"] = s
	var up_there: RunWays = place.ways_up()
	for c: Vector2i in place.tiles("f"):
		for d: Vector2i in Trenches.DIRS4:
			if place.dug.has(c + d):
				continue
			var m: Vector2 = place.dug.mid(c)
			var edge := m + Vector2(d) * 1.42
			var back := m + Vector2(d) * 2.9
			if up_there.open(up_there.square(edge)) and up_there.open(up_there.square(back)):
				s.posts.append([edge, back])
	for e: Array in [[Vector2i(31, 14), 90.0], [Vector2i(30, 11), 120.0], [Vector2i(27, 12), 90.0], [Vector2i(26, 10), 60.0], [Vector2i(24, 12), 90.0], [Vector2i(23, 10), 90.0]]:
		var m: Vector2 = place.dug.mid(e[0])
		put(s, "b1", Vector3(m.x, place.top(m.x, m.y), m.y), e[1])
	s.eyes = 11.0
	s.done.connect(func() -> void:
		if _on_dry():
			mark("flood"))


func _on_dry() -> bool:
	var c: Vector2i = place.dug.tile(walk.pos.x, walk.pos.z)
	return c.x == 22 and c.y >= 13 and c.y <= 16


# ---------------------------------------------------------------- the aid post

func _shelf() -> void:
	use((far.spots.bandages as Transform3D).origin, "Take the bandages", _takes_bandages, func() -> bool: return not bandaged, 1.6)


## One round his own arm, and what is left for whoever is with him.
func _takes_bandages() -> void:
	bandaged = true
	var at: Vector3 = (far.spots.bandages as Transform3D).origin
	work.at_it({"at": at, "secs": BANDAGE, "tall": 1.45,
		"hands": func(side: String, k: float) -> Array:
			var e := walk.eye()
			var b := e.basis
			# (his left arm comes across, and the other goes from the shelf to it and round it)
			var goes := TrooperRig.ease(k, 0.12, 0.32)
			if side == "l":
				return [e * Vector3(-0.22, -0.66, -0.24).lerp(Vector3(0.13, -0.10, -0.41), goes), (b.x * 0.9 + b.y * 0.35).normalized(), -b.z, 0.55]
			var a := maxf(0.0, k - 0.30) * TAU * 3.6
			var round_ := e * Vector3(-0.02, -0.17, -0.40) + (b.y * cos(a) - b.z * sin(a)) * 0.088
			var turns := 1.0 * sin(a)
			return [(at + Vector3(0, 0.05, 0)).lerp(round_, goes) + b.y * 0.07 * sin(PI * goes), (at - e.origin).normalized().lerp(-b.x, goes), Vector3.DOWN.lerp(-b.y * cos(turns) + b.z * sin(turns), goes), 0.75],
		"each": func(k: float) -> void:
			if k > 0.2 and once("cloth"):
				Sfx.play("medkit", -8.0, 0.05),
		"else": func() -> void:
			bandaged = false
			_said.erase("cloth"),
		"then": func() -> void:
			you.hurt = 0.0
			if mate != null and mate.alive():
				mate.hurt = 0.0
			_both_doors()})


## Through both ways in at once.
func _both_doors() -> void:
	if squads.has("aid") or past("aid"):
		return
	var s := squad("aid", [place.zone(Vector2i(16, 15), Vector2i(23, 21))], 2)
	put(s, "b2", place.mid(Vector2i(16, 18)), 0.0)
	put(s, "b1", place.mid(Vector2i(16, 20)), 180.0)
	put(s, "b1", place.mid(Vector2i(19, 15)), 90.0)
	put(s, "b1", place.mid(Vector2i(18, 15)), 90.0)
	s.presses = 1.2
	s.eyes = 30.0
	s.wake()
	s.saw(you.head())
	for d: RunDroid in s.droids:
		d.orders = "press"
	s.done.connect(_done("aid"))


# ---------------------------------------------------------------- where the clones fire

func _bend() -> void:
	var s := squad("bend", [place.zone(Vector2i(10, 22), Vector2i(16, 25))], 2)
	for e: Array in [[Vector2i(14, 25), Vector2(0.95, -0.35)], [Vector2i(14, 25), Vector2(1.05, 0.40)], [Vector2i(12, 25), Vector2(-0.15, 0.35)], [Vector2i(10, 24), Vector2(0.1, 0.2)]]:
		_faces_west(put(s, "b1", place.mid(e[0]) + Vector3(e[1].x, 0, e[1].y), -90.0))
	_faces_west(put(s, "b2", place.mid(Vector2i(13, 25)) + Vector3(0.1, 0, -0.1), -90.0))
	s.eyes = 9.0
	s.done.connect(_done("bend"))


func _last_lot() -> void:
	var s := squad("last", [place.zone(Vector2i(5, 19), Vector2i(10, 23))], 3)
	for e: Array in [["b1", Vector2i(8, 19), Vector2(0.95, 0.45)], ["b1", Vector2i(8, 19), Vector2(0.95, -0.4)], ["b1", Vector2i(6, 19), Vector2(0.35, 0.4)], ["b1", Vector2i(6, 19), Vector2(0.45, -0.35)], ["b1", Vector2i(9, 19), Vector2(0.6, 0.1)],
			["b2", Vector2i(7, 19), Vector2(0.25, 0.0)], ["gun", Vector2i(5, 19), Vector2(0.4, 0.45)], ["gun", Vector2i(5, 19), Vector2(0.2, -0.4)]]:
		_faces_west(put(s, e[0], place.mid(e[1]) + Vector3(e[2].x, 0, e[2].y), -90.0))
	s.eyes = 5.5
	s.woke.connect(func() -> void:
		if _said.has("heard last"):
			say("b1", "...Oh.", true))
	s.done.connect(_all_down)


func _faces_west(d: RunDroid) -> void:
	d.rig.drive("idle_aiming", 1.0, 0.0)
	d._wait = 1e9
	d._look = d.pos + Vector3(-8.0, 1.6, 0.0)


## They have the barricade before them, and let it have a bolt now and then.
func _they_fire(dt: float) -> void:
	_west -= dt
	if _west > 0.0:
		return
	_west = _rng.randf_range(0.25, 0.9)
	for k: String in ["bend", "last"]:
		if not squads.has(k) or not (squads[k] as RunSquad).asleep:
			continue
		var may: Array = (squads[k] as RunSquad).droids.filter(func(d: RunDroid) -> bool: return d.alive())
		if may.is_empty():
			continue
		var d: RunDroid = may[_rng.randi() % may.size()]
		var from := d.rig.muzzle()
		var to: Vector3 = far.nest() if k == "bend" else (far.spots.over as Transform3D).origin + Vector3(0, 1.6, 0)
		to += Vector3(0, _rng.randf_range(0.1, 0.9), _rng.randf_range(-1.0, 1.0))
		var way := (to - from).normalized()
		var m: Dictionary = place.meets(from, way, 40.0)
		_muzzle(from, way, RED)
		_glows(from, RED, 0.4)
		Sfx.play_from("blaster_light" if d.kind != "b2" else "blaster_b2", place, from, -2.0, 0.06)
		_bolt(from, m.at, RED, _ends(m.what))


func _clones_fire() -> void:
	ours.on = true
	ours.from = [far.nest() + Vector3(0, 0.15, -0.4), far.nest() + Vector3(0, 0.1, 0.45)]
	ours.who = []
	ours.to = [place.mid(Vector2i(16, 25)) + Vector3.UP * 1.9, place.mid(Vector2i(11, 25)) + Vector3.UP * 2.3]


# ================================================================ the heavy blaster

func _gun_free() -> bool:
	return rifle != "" and not manned.on and (not squads.has("heavy") or (squads.heavy as RunSquad).left() == 0) and walk.pos.z < far.gun.position.z + 0.3


func _takes_gun() -> void:
	manned.takes()
	if not squads.has("behind") and not past("gun"):
		after(1.4, _from_behind)


func _acts(h: Dictionary, dt: float) -> void:
	if manned.on:
		manned.acts(h, dt)
		return
	super(h, dt)


func _falls(way: Vector3) -> void:
	if manned.on:
		manned.lets_go()
	super(way)


func _screen() -> void:
	super()
	if manned.on and not _busy:
		sight.shots = -1
		sight.loading = false


func _blast(at: Vector3, big := 1.0) -> void:
	super(at, big)
	if ours.on:
		ours.jump_up(at)


# ================================================================ a frame

func _runs(dt: float) -> void:
	var c: Vector2i = place.dug.tile(walk.pos.x, walk.pos.z)
	far.gun.tick(dt)
	fraud.tick(dt)
	gate.tick(dt)
	if past("rifle") and not past("first") and c.x <= 51 and c.y >= 31 and once("they come"):
		_they_come()
	if at_mark == "gun" and _on_dry() and (squads.flood as RunSquad).left() == 0:
		mark("flood")
	if past("aid") or squads.has("aid"):
		_flashes(c)
	if past("aid") and not past("gate"):
		_they_fire(dt)
	ours.tick(dt)
	if past("aid") and not past("bend") and c.y <= 22 and c.x == 10:
		mark("bend")
	if past("bend") and not past("gate"):
		_at_the_gate(c)


## The first of it is only light in the fog: red, and red again, and then blue.
func _flashes(c: Vector2i) -> void:
	if not past("aid") or _heard_them > 0 or past("bend") or c.x > 18:
		return
	_heard_them = 1
	var at := far.nest() + Vector3(6.0, 1.2, 0.0)
	for e: Array in [[1.2, RED, "blaster_light"], [1.42, RED, "blaster_light"], [2.6, RED, "blaster_light"], [2.8, RED, "blaster_light"], [4.0, BLUE, "blaster_clone"], [4.17, BLUE, "blaster_clone"], [4.34, BLUE, "blaster_clone"]]:
		after(e[0], func() -> void:
			_glows(at, e[1], 1.6, 0.30)
			Sfx.play_from(e[2], place, at, 3.0, 0.05))
	after(4.3, func() -> void: Sfx.music(MUSIC, MUSIC_DB, 2.5))
	after(5.2, func() -> void: say("rook", "That's ours."))
	after(4.6, _clones_fire)


## They have their backs to him.
func _at_the_gate(c: Vector2i) -> void:
	if c.x <= 10 and c.y <= 21 and once("their other side"):
		ours.from = gate.muzzles()
		ours.who = gate.shooters()
		ours.to = [place.mid(Vector2i(9, 19)) + Vector3.UP * 1.9, place.mid(Vector2i(6, 19)) + Vector3.UP * 2.2]
	var s: RunSquad = squads.get("last")
	if s != null and s.asleep and c.y <= 20 and once("heard last"):
		for l: String in ["Do they know we are in front of them?", "Yes.", "Then who is behind us?"]:
			say("b1", l)


func _all_down() -> void:
	mark("gate")
	ours.on = false
	Sfx.let_go(4.0)
	gate.waits()


# ================================================================ what to press

func _hints() -> void:
	if gate.hint():
		return
	super()


func _presses(now: bool, down := false, dt := 0.0) -> void:
	super(now, down, dt)
	if now and not _pressed and gate.may_shout():
		gate.shouts()
		_pressed = true


## In, past the rifles.
func goes_in() -> void:
	_busy = true
	hud.hush()
	await hud.fade_out(1.2)
	if not ended:
		finish(takes_along())
