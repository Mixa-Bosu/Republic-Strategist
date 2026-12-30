class_name RunWatch
extends RefCounted
## The droids' gunship over a stretch of the way, and what follows when its red
## light finds you: a commander and eight of them run to where it saw you last.
##
##   var w := RunWatch.new(part)
##   w.clear = func() -> bool: ..      may it come now?
##   w.starts(30.0)                    at a checkpoint: the first one in so many seconds
##   w.tick(dt)

const EVERY := Vector2(48.0, 82.0)       ## seconds from one to the next
const PARTY := 8
const MOST := 3                          ## so often they are sent for
const FAR := Vector2(38.0, 48.0)         ## metres from you, where they come out of the fog
const OUT := 78.0                        ## and where the gunship does

var part: RunPart
var land: RunLand
var flyer: RunFlyer
var search: RunSearch
var clear := func() -> bool: return true
var edge := Vector2(112.0, 34.0)         ## nobody is put down past that
var passes := 0
var _next := 30.0
var _way := -1                           # how it came the last time
var _sent := 0
var _wants := -1.0                       # seconds until they are sent for
var _make := 0.0
var _talks := 0
var _rng := RandomNumberGenerator.new()


func _init(p: RunPart) -> void:
	part = p
	land = p.place
	_rng.randomize()
	flyer = RunFlyer.new(p)
	flyer.found.connect(_finds)
	flyer.lost.connect(_loses)
	flyer.gone.connect(func() -> void: _next = _rng.randf_range(EVERY.x, EVERY.y))
	part.keep("oom", 1)
	part.keep("b1", PARTY)


func starts(secs: float) -> void:
	if flyer.mode != RunFlyer.AWAY:
		flyer.leaves()
	search = null
	_next = secs
	_wants = -1.0
	_sent = 0
	passes = 0


func tick(dt: float) -> void:
	flyer.tick(dt)
	if flyer.mode == RunFlyer.AWAY and search == null and clear.call():
		_next -= dt
		if _next <= 0.0:
			_comes()
	if _wants >= 0.0:
		_wants -= dt
		if _wants < 0.0:
			_sends()
	if search != null:
		if flyer.mode == RunFlyer.FOUND and search.stage == RunSearch.COME and search.asleep:
			search.moves_to(Vector2(flyer.saw.x, flyer.saw.z))
		if search.left() == 0 or search.away():
			part.drop("search")
			search = null
	elif flyer.mode == RunFlyer.AWAY and _sent < MOST:
		# (one at a time, so that nobody notices)
		_make -= dt
		if _make <= 0.0:
			_make = 0.6
			if part.stands_by("oom") < 1:
				part.keep("oom", 1)
			elif part.stands_by("b1") < PARTY:
				part.keep("b1", part.stands_by("b1") + 1)


# ================================================================ over it comes

## Which way it comes is never what it was the last time.
func _comes() -> void:
	var k := _rng.randi() % 4
	if k == _way:
		k = (k + 1 + _rng.randi() % 3) % 4
	_way = k
	passes += 1
	var you := Vector2(part.walk.pos.x, part.walk.pos.z)
	var on := Vector2(-1, 0)              # all of it runs west
	var side := Vector2(0, 1)
	var s := 1.0 if _rng.randf() < 0.5 else -1.0
	var r: Array = []
	match k:
		0:      # across, ahead of you
			r = [you + on * 22.0 + side * s * OUT, you + on * 13.0 + side * s * 12.0, you + on * 9.0 - side * s * 14.0, you + on * 16.0 - side * s * OUT]
		1:      # towards you, a little to one side
			r = [you + on * OUT + side * s * 16.0, you + on * 20.0 + side * s * 7.0, you - on * 8.0 + side * s * 5.0, you - on * OUT - side * s * 6.0]
		2:      # from behind, and on ahead
			r = [you - on * OUT - side * s * 30.0, you - on * 6.0 - side * s * 9.0, you + on * 18.0 + side * s * 4.0, you + on * OUT + side * s * 26.0]
		3:      # it goes round you once
			r = [you + side * s * OUT, you + on * 16.0 + side * s * 13.0, you + on * 19.0 - side * s * 11.0, you - on * 8.0 - side * s * 15.0, you - on * 14.0 + side * s * 9.0, you + side * s * OUT - on * 20.0]
	flyer.comes(r)
	part._note("gunship %d" % k)


func _finds(at: Vector3) -> void:
	part._note("gunship sees him")
	if search == null and _wants < 0.0 and _sent < MOST:
		_wants = 2.4
	elif search != null:
		search.moves_to(Vector2(at.x, at.z))


func _loses(at: Vector3) -> void:
	part._note("gunship loses him")
	if search != null:
		search.moves_to(Vector2(at.x, at.z))


# ================================================================ and they run

func _sends() -> void:
	var to := Vector2(flyer.saw.x, flyer.saw.z)
	var from := _out_there(to)
	if from == Vector2.INF:
		return
	_sent += 1
	search = RunSearch.new(part, "search", [])
	search.most = 3
	search.presses = 3.4
	part.squads["search"] = search
	# (it's another nine every time, whoever fell the last time)
	part._shot.erase("search")
	search.sent(PARTY, from, to)
	search.there.connect(_they_are_there)
	search.off_again.connect(_they_go)
	part._note("%d come running" % (PARTY + 1))


## Out of the fog, not where you're looking, and somewhere one can walk from.
func _out_there(to: Vector2) -> Vector2:
	var f := part.walk.eye().basis * Vector3.FORWARD
	var look := Vector2(f.x, f.z).normalized()
	var ways := land.ways_up()
	var best := Vector2.INF
	var most := -INF
	for i in 24:
		var d := Vector2.from_angle(i * TAU / 24.0 + _rng.randf_range(-0.1, 0.1))
		var p := to + d * _rng.randf_range(FAR.x, FAR.y)
		if absf(p.x) > edge.x or absf(p.y) > edge.y or not ways.open(ways.square(p)):
			continue
		var way := ways.path(p, to)
		if way.is_empty():
			continue
		var long := 0.0
		for k in way.size() - 1:
			long += (way[k] as Vector2).distance_to(way[k + 1])
		if long > FAR.y * 1.6:
			continue
		var k := -d.dot(look) + _rng.randf() * 0.7 - long * 0.01
		if k > most:
			most = k
			best = p
	return best


const THERE := [[["oom", "It was here a moment ago."], ["b1", "Which moment?"], ["oom", "Spread out."]],
	[["oom", "Search the holes."], ["b1", "All of them?"], ["oom", "The ones with a clone in."]],
	[["oom", "Spread out."], ["b1", "We did that last time."], ["oom", "Spread out further."]]]
const GO := [[["b1", "Maybe it flew away."], ["oom", "Clones do not fly."], ["b1", "The last one did."], ["oom", "...Move out."]],
	[["b1", "I found a boot."], ["oom", "Is there a clone in it?"], ["b1", "No."], ["oom", "Move out."]],
	[["oom", "There is nobody here."], ["b1", "Then who are we talking to?"], ["oom", "Move out."]]]


func _they_are_there() -> void:
	if search != null and search.asleep:
		_talks += 1
		for l: Array in THERE[(_talks - 1) % THERE.size()]:
			part.say(l[0], l[1])


func _they_go() -> void:
	if search != null and search.asleep:
		for l: Array in GO[(_talks - 1) % GO.size()]:
			part.say(l[0], l[1])
