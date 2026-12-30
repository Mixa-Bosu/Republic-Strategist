class_name RunSquad
extends RefCounted
## A handful of droids that hold a stretch of trench. It gives each of them a
## corner to stand behind, lets no more than a few fire at a time, sends one of
## them closer when you stay out of sight, and takes them back a stretch when
## it has lost too many.
##
##   var s := RunSquad.new(part, "pile", [zone, the one behind it])
##   s.add("b1", at, yaw)

signal woke
signal done                      ## the last of them is down
signal fell_back(to: int)

const NEAR := 3.6                # metres: no corner closer to you than this
const FAR := 26.0
const FRESH := 0.45              # seconds it trusts what it knows of who sees what

var up: Node3D
var called := ""
var land: RunLand
var droids: Array[RunDroid] = []
var holds: Array = []            ## zones, the first one first: tile -> true
var at := 0                      ## which of them now
var backs := []                  ## so many left of them, and they go back to the next one
var most := 2                    ## how many fire at a time
var asleep := true
var presses := 5.0               ## seconds you may stay out of sight before one comes (0: never)
var eyes := RunDroid.SEES        ## metres: how far off one of them sees you, before it has been told
var reach := 99.0               ## metres: further off than this it is too dark to hit you ..
var lit := false                ## .. unless there's a light on you
var last_seen := Vector3.INF     ## where your head was when one of them last saw it
var checked := false             ## the part has taken out those you had shot before
var _all := 0
var _saw := -99.0
var _seen := {}                  # tile -> [when, could you see it]
var _t := 0.0
var _quiet := 0.0
var _last := 0.0                 # when one of them last began to fire
var _rng := RandomNumberGenerator.new()


func _init(part: Node3D, name_: String, zones: Array) -> void:
	up = part
	called = name_
	land = part.place
	holds = zones
	_rng.seed = hash(name_)


## How they get about: along the trenches, or on the ground above.
func ways() -> RunWays:
	return land.ways


func add(kind: String, where: Vector3, deg := 0.0, rig: DroidRig = null) -> RunDroid:
	var who: RunDroid = RunHunter.new() if kind == "blade" else RunDisguise.new() if kind == "fraud" else RunGunner.new() if kind == "gunner" else RunDroid.new()
	var d := who.setup(up, self, "b1" if kind == "gunner" else kind, where, deg, rig)
	d.fell.connect(_fell)
	d.nr = _all
	_all += 1
	droids.append(d)
	return d


func left() -> int:
	return droids.filter(func(d: RunDroid) -> bool: return d.alive()).size()


func wake(by: RunDroid = null) -> void:
	if not asleep:
		return
	asleep = false
	for d in droids:
		var far := d.pos.distance_to(by.pos) if by != null else 4.0
		d.wake(0.0 if d == by else 0.12 + far * 0.05 + _rng.randf() * 0.25)
	woke.emit()


func tick(dt: float) -> void:
	_t += dt
	for d in droids:
		d.tick(dt)
	if asleep or left() == 0:
		return
	# You can't be got at from anywhere: one of them comes.
	var any := droids.any(func(d: RunDroid) -> bool: return d.alive() and (d.firing or d.mode == RunDroid.OPEN))
	_quiet = 0.0 if any else _quiet + dt
	if presses > 0.0 and _quiet > presses:
		_quiet = 0.0
		var may := droids.filter(func(d: RunDroid) -> bool: return d.mode == RunDroid.HIDE and d.orders == "")
		may.sort_custom(func(a: RunDroid, b: RunDroid) -> bool: return a.far() < b.far())
		if not may.is_empty():
			(may[0] as RunDroid).orders = "press"


func _fell(_d: RunDroid) -> void:
	if asleep:
		wake(_d)
	var n := left()
	if n == 0:
		done.emit()
	elif at < backs.size() and n <= int(backs[at]) and at + 1 < holds.size():
		at += 1
		fell_back.emit(at)
		for d in droids:
			if d.alive() and d.kind != "b2":
				d.orders = "back"


func saw(at_: Vector3) -> void:
	last_seen = at_
	_saw = _t


## Does it still know where you are?
func knows() -> bool:
	return _t - _saw < 6.0


## Is it told to leave where it stands?
func moves_on(d: RunDroid) -> bool:
	return d.orders in ["back", "press"]


func may_fire(d: RunDroid) -> bool:
	if up.busy() or _t - _last < 0.22:
		return false
	var n := 0
	for o: RunDroid in up.droids:
		if o != d and o.alive() and o.mode in [RunDroid.OUT, RunDroid.OPEN]:
			n += 1
	if n >= most:
		return false
	_last = _t
	return true


# ================================================================ corners

## Could you see somebody who stands in the middle of that tile?
func seen(c: Vector2i, eye: Vector3) -> bool:
	var e: Array = _seen.get(c, [])
	if e.is_empty() or _t - float(e[0]) > FRESH or (e[2] as Vector3).distance_to(eye) > 0.6:
		e = [_t, land.sees(eye, land.mid(c) + Vector3.UP * 1.35), eye]
		_seen[c] = e
	return e[1]


## The best place for that one: {hide, out, low, tile}, or nothing.
func stand_for(d: RunDroid) -> Dictionary:
	var eye: Vector3 = d.foe.head()
	var zone: Dictionary = holds[at] if at < holds.size() else {}
	var closer := d.orders == "press"
	if closer:
		zone = _between(d)
	d.orders = "press" if closer else ""
	var may := []
	for c: Vector2i in zone:
		if _taken(c, d):
			continue
		var m := land.dug.mid(c)
		var far := Vector2(d.foe.pos.x, d.foe.pos.z).distance_to(m)
		if far < NEAR or far > FAR or seen(c, eye):
			continue
		for k in 4:
			var n: Vector2i = c + (Trenches.DIRS4[k] as Vector2i)
			if land.dug.has(n) and seen(n, eye):
				var walk := absf(m.x - d.pos.x) + absf(m.y - d.pos.z)
				may.append([walk + absf(far - (6.0 if closer else 11.0)) * 0.6 + _rng.randf() * 2.5, c, k])
	may.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in may.slice(0, 4):
		var s := _corner(e[1], e[2], eye)
		if not s.is_empty():
			return s
	if closer:
		# (no corner nearer than its own: straight at you)
		var p: Vector3 = d.foe.pos
		return {"hide": p, "out": p, "low": false, "tile": land.dug.tile(p.x, p.z)}
	return _low(d, eye, zone)


## Where it steps out from there: as far as one can see it, and back until one can't.
func _corner(c: Vector2i, side: int, eye: Vector3) -> Dictionary:
	var m := land.mid(c)
	var w := Vector3((Trenches.DIRS4[side] as Vector2i).x, 0, (Trenches.DIRS4[side] as Vector2i).y)
	var s := -0.3
	while s < 1.65:
		if land.sees(eye, m + w * s + Vector3.UP * 1.4):
			var hide := m + w * maxf(s - 0.52, -0.5)
			var out := m + w * (s + 0.12)
			return {"hide": hide, "out": out, "low": false, "tile": c}
		s += 0.15
	return {}


func _low(d: RunDroid, eye: Vector3, zone: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	for c: VetDashCover in land.covers:
		if not c.low or not c.stands or not zone.has(land.dug.tile(c.at.x, c.at.z)):
			continue
		var s := c.slot(d.pos, eye, 0.45, true, land.solids)
		if s.is_empty():
			continue
		var p: Vector3 = s.pos
		var tile := land.dug.tile(p.x, p.z)
		if _taken(tile, d) or Vector2(p.x - d.foe.pos.x, p.z - d.foe.pos.z).length() < NEAR:
			continue
		if float(s.far) < least:
			least = float(s.far)
			best = {"hide": p, "out": p, "low": true, "tile": tile}
	return best


func _taken(c: Vector2i, by: RunDroid) -> bool:
	for o: RunDroid in up.droids:
		if o != by and o.alive() and not o.stand.is_empty() and o.stand.tile == c:
			return true
	return false


## The trench round about you, for one that is to come closer.
func _between(d: RunDroid) -> Dictionary:
	var out := {}
	var way := ways().path(Vector2(d.pos.x, d.pos.z), Vector2(d.foe.pos.x, d.foe.pos.z))
	for p in way:
		var c := land.dug.tile(p.x, p.y)
		for k in 4:
			if land.dug.has(c + Trenches.DIRS4[k]):
				out[c + Trenches.DIRS4[k]] = true
		out[c] = true
	return out
