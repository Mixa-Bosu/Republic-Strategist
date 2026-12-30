class_name RunStir
extends RefCounted
## What one sees and hears of them without ever meeting them: a shape that
## crosses the way far ahead, eyes in a side way that go out when the light
## comes round, a lantern that is put out, steel on stone behind one, a stone
## that rolls out of a hole. Which of them come, and where, is another matter
## each time. None of it does anything to anybody.
##
##   stir = RunStir.new(part)     stir.anew(from, to)     stir.tick(dt, gone, calm)

const APART := Vector2(17.0, 31.0)            ## metres along the way from one to the next
const KINDS := ["shape", "eyes", "behind", "clicks", "stone", "dust", "lantern", "eyes", "behind", "shape"]

var part: RunPart
var mine: RunMine
var todo: Array = []              ## [metres along the right way, what]
var _ghost: RunHunter
var _does := ""                   # what the ghost is doing
var _way: PackedVector2Array
var _i := 0
var _t := 0.0
var _off := 0.0                   # ... until it goes
var _pebble: MeshInstance3D
var _roll := {}
var _rng := RandomNumberGenerator.new()


func _init(p: RunPart) -> void:
	part = p
	mine = p.place as RunMine
	_rng.randomize()


## A new lot of them, between there and there.
func anew(from: float, to: float) -> void:
	todo.clear()
	_gone()
	var bag := KINDS.duplicate()
	for i in range(bag.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var was: String = bag[i]
		bag[i] = bag[j]
		bag[j] = was
	var at := from + _rng.randf_range(7.0, 16.0)
	while at < to and not bag.is_empty():
		todo.append([at, bag.pop_back()])
		at += _rng.randf_range(APART.x, APART.y)


## gone: how far he is along the right way. calm: nobody is after him.
func tick(dt: float, gone: float, calm: bool) -> void:
	_t += dt
	_goes(dt)
	_rolls(dt)
	while not todo.is_empty() and gone > float(todo[0][0]):
		var what: String = todo.pop_front()[1]
		if calm and gone < 344.0:
			call("_" + what, gone)
			part._note("stir %s" % what)


## Places beside the way, so far ahead of him.
func _ahead(gone: float, least: float, most: float) -> Array:
	return mine.nooks.all.filter(func(n: Dictionary) -> bool: return float(n.gone) > gone + least and float(n.gone) < gone + most and mine.sees(part.you.head(), n.by + Vector3.UP * 1.5))


# ================================================================ a droid that isn't after him

func _made(at: Vector3, to: Vector3, shine: float) -> void:
	if _ghost == null:
		_ghost = RunHunter.new()
		_ghost.setup(part, RunSquad.new(part, "stir", []), "blade", at, 0.0)
	_ghost.pos = mine.spot(at.x, at.z)
	_ghost.yaw = atan2(to.x - at.x, to.z - at.z)
	_ghost.mode = RunHunter.ROUNDS
	_ghost._bright = shine
	_ghost.rig.process_mode = Node.PROCESS_MODE_INHERIT
	_t = 0.0


func _gone() -> void:
	_does = ""
	if _ghost != null:
		_ghost.rig.visible = false
		_ghost.rig.process_mode = Node.PROCESS_MODE_DISABLED


func _goes(dt: float) -> void:
	if _does == "":
		return
	var g := _ghost
	match _does:
		"crosses":
			if _i >= _way.size():
				_gone()
				return
			var to := _way[_i] - Vector2(g.pos.x, g.pos.z)
			if to.length() < 0.25:
				_i += 1
			g.vel = Vector3(to.x, 0, to.y).normalized() * 1.7
			g.pos += g.vel * dt
			g.yaw = lerp_angle(g.yaw, atan2(to.x, to.y), 1.0 - exp(-8.0 * dt))
			g.rig.drive("walk_forward", 1.3, 0.2)
			g._steps(dt)
		"looks":
			g.vel = Vector3.ZERO
			g.rig.drive("idle", 0.7, 0.2)
			g._eyes_on(part.you.head())
			var to := g.pos + Vector3.UP * 1.5 - part.walk.eye().origin
			var in_beam: bool = part.lamp.k > 0.3 and to.normalized().dot(-part.walk.eye().basis.z) > 0.90
			if _off <= 0.0 and (in_beam or to.length() < 5.0 or _t > 14.0):
				_off = 0.55
				g.sleeps = true
				if _rng.randf() < 0.6:
					Sfx.play_from("claw", mine, g.pos + Vector3.UP * 0.3, -14.0, 0.1, 0.9)
			elif _off > 0.0:
				_off -= dt
				if _off <= 0.0:
					_gone()
					return
	g._place()
	g._fits(dt)
	g._shine(dt)


## It goes across the way, far ahead, from one side into the other.
func _shape(gone: float) -> void:
	var some := _ahead(gone, 8.0, 22.0)
	if some.is_empty():
		_behind(gone)
		return
	var n: Dictionary = some[_rng.randi_range(0, some.size() - 1)]
	var out := ((n.by as Vector3) - (n.at as Vector3)) * Vector3(1, 0, 1)
	var from := Vector2(n.at.x, n.at.z)
	var best := PackedVector2Array()
	for o: Dictionary in mine.nooks.all:
		# (where it goes on: another way that opens near there)
		if o != n and (o.by as Vector3).distance_to(n.by) < 5.0 and ((o.at as Vector3) - (o.by as Vector3)).dot(out) > 0.0:
			best = mine.tall_ways.path(from, Vector2(o.at.x, o.at.z))
	if best.is_empty():
		var on := mine.on_main(float(n.gone) + 7.0)
		best = mine.tall_ways.path(from, Vector2(on.at.x, on.at.z))
	_way = best
	_i = 0
	_made(n.at, n.by, 0.30)
	_ghost.sleeps = false
	_does = "crosses"


## A pair of eyes in a side way.
func _eyes(gone: float) -> void:
	var some := _ahead(gone, 6.0, 15.0)
	if some.is_empty():
		_clicks(gone)
		return
	var n: Dictionary = some[_rng.randi_range(0, some.size() - 1)]
	_made((n.at as Vector3).lerp(n.by, 0.55), n.by, 0.0)
	_ghost.yaw = atan2(part.you.pos.x - n.at.x, part.you.pos.z - n.at.z)
	_ghost.sleeps = false
	_off = 0.0
	_does = "looks"


# ================================================================ what one only hears

func _back(gone: float, far: float) -> Vector3:
	return mine.on_main(maxf(1.0, gone - far)).at + Vector3.UP


func _behind(gone: float) -> void:
	Sfx.play_from("claw", mine, _back(gone, 9.0), 1.0, 0.1, 0.95)
	part.after(_rng.randf_range(1.6, 2.6), func() -> void: Sfx.play_from("step_b1", mine, _back(gone, 11.0), -6.0, 0.1, 0.9))


func _clicks(gone: float) -> void:
	var ahead: Vector3 = mine.on_main(gone + 13.0).at + Vector3.UP * 1.5
	for e: Array in [[0.0, ahead], [_rng.randf_range(1.0, 1.7), _back(gone, 12.0)], [_rng.randf_range(2.4, 3.2), ahead]]:
		for i in 3:
			part.after(float(e[0]) + i * 0.09, func() -> void: Sfx.play_from("knuckles", mine, e[1], 3.0, 0.08, 1.4))


func _dust(gone: float) -> void:
	var p: Vector3 = mine.on_main(gone + 5.0).at
	mine.trickle(p + Vector3.UP * (mine.head_room(p) - 0.12), 1.2)
	Sfx.play_from("timber_creak", mine, p + Vector3.UP * 1.6, 0.0, 0.1)


## The nearest light he can never get to goes out.
func _lantern(gone: float) -> void:
	var best := {}
	var least := 60.0
	for k: String in mine.dress.far_lamps:
		var l: Dictionary = mine.dress.far_lamps[k]
		var far := (l.at as Vector3).distance_to(part.you.pos)
		if not l.get("out", false) and far < least and mine.shows(l.at):
			least = far
			best = l
	if best.is_empty():
		_dust(gone)
		return
	mine.burns(best, false)
	Sfx.play_from("switches", mine, best.at, 4.0, 0.05, 0.7)


# ================================================================ a stone

func _lets_roll(n: Dictionary) -> void:
	if _pebble == null:
		_pebble = MeshInstance3D.new()
		_pebble.mesh = RunMineKit.stone(23, mine.rock)
		_pebble.scale = Vector3.ONE * 0.17
		mine.add_child(_pebble)
	var out := (((n.by as Vector3) - (n.at as Vector3)) * Vector3(1, 0, 1)).normalized()
	_roll = {"from": (n.at as Vector3).lerp(n.by, 0.2), "out": out, "far": 1.75, "t": 0.0}
	_pebble.visible = true
	Sfx.play_from("stones_fall", mine, n.at, -4.0, 0.1, 1.2)


func _stone(gone: float) -> void:
	var some := _ahead(gone, 2.5, 9.0)
	if some.is_empty():
		_behind(gone)
		return
	_lets_roll(some[0])


func _rolls(dt: float) -> void:
	if _roll.is_empty():
		return
	_roll.t = float(_roll.t) + dt
	var k := clampf(float(_roll.t) / 1.7, 0.0, 1.0)
	var far := float(_roll.far) * (1.0 - pow(1.0 - k, 2.2))
	var p: Vector3 = _roll.from + _roll.out * far
	var hop := absf(sin(far * 7.0)) * 0.10 * (1.0 - k)
	_pebble.global_position = Vector3(p.x, mine.deck(p.x, p.z) + 0.07 + hop, p.z)
	_pebble.basis = (Basis((_roll.out as Vector3).cross(Vector3.DOWN), far / 0.085) * Basis(Vector3.UP, 1.0)).scaled(Vector3.ONE * 0.17)
	if k >= 1.0:
		_roll = {}
