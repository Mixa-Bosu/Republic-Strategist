class_name ShipNames
extends RefCounted
## Minks in the bunk room with his book of names open on his knees: one hand on
## its edge, his pencil in the fingers of the other. ShipActs makes one for him.
## (Casper, Dec 25: "When Minks is writing in his book, his book is floating in
## front of him.")
##
##   [do hold ID book]            it lies open on his knees, and he looks at it
##   [do names ID write]          he writes the last two of the seven. He stops
##                                while he looks up at somebody              [wait_cue names]
##   [do names ID rub WHO,WHO]    his pencil turned round: he rubs them out,
##                                one after the other                        [wait_cue names]
##   [do names ID off]            he puts it away

const LAP := Vector3(-0.01, 0.640, 0.392)  # his thighs are at 0.58. (Casper, Dec 28: "his writing hand clips through his chest": there's room for that arm between him and the book now)
const TIPS := 0.26                         # its far edge is the higher one ...
const ROLL := -0.12                        # ... and so is the left one: that's on his hand
const REST := Vector2(560, 720)            # where his pencil waits, over the right-hand page
const LEANS := 6.0                         # degrees he's bent over it
const WRITES := 14.0                       # seconds, for the last two of them
const ELBOW_R := Vector3(0.95, -0.45, 0.10)    # well out to his side
const NODS := 24.0                         # degrees his head goes down besides, to read what's on his knees ("he is also not looking down at his book")
const ELBOW_L := Vector3(0.55, -0.90, -0.40)

var acts: ShipActs
var m: LiveMan
var h: ShipHands
var book: NamesBook
var pencil: Node3D
var busy := false
var _nib := Vector3.ZERO                   # where the point of it is to be, in the book's frame
var _slow := Vector3.INF
var _tip := Vector3(-0.05, -0.05, 0.05)    # from his palm to the point, in his frame
var _far := 1.0
var _down := 0.0                           # how strictly it keeps to the paper
var _lift := 0.0                           # it's off the paper while he looks up
var _flip := 0.0                           # 1: the other end of it is on the paper
var _run := 0                              # which job this is: a new one ends the last
var _page: Vector3                         # what he looks at, when he looks at it
var _rng := RandomNumberGenerator.new()


func _init(a: ShipActs, man: LiveMan) -> void:
	acts = a
	m = man
	h = ShipHands.of(man)
	_rng.seed = 77
	book = NamesBook.new()
	pencil = ShipSat.make_pencil()
	for n in [book, pencil]:
		acts.place.add_child(n)
		LiveStage.show_up(n)
	book.names()
	h.keep(book, func() -> Transform3D: return m.rig.global_transform * _lies())
	h.keep(pencil, _pencil_at)
	h.pen["r"] = 1.0
	_nib = book.spot(REST, 0.03)
	h.to("l", "book", _edge, 0.7, ELBOW_L)
	h.to("r", "pencil", _writing, 0.7, ELBOW_R)
	h.lean = LEANS
	reads()


func cue(how: String, who := "") -> void:
	match how:
		"write":
			_write()
		"rub":
			_rub(who.split(",", false))
		_:
			reads()


## He looks down at the page.
func reads() -> void:
	_page = m.rig.global_transform * _lies() * Vector3(-0.03, 0.02, 0)
	m.look = _page


func gone() -> void:
	_run += 1
	if m.look is Vector3 and m.look == _page:
		m.look = null
	for n in [book, pencil]:
		if is_instance_valid(n):
			h.drop(n)
			n.queue_free()
	h.pen.erase("r")
	h.free_up()
	h.lean = 0.0
	h.head.y = 0.0


func tick(_delta: float) -> void:
	h.head.y = NODS if m.look is Vector3 and m.look == _page else 0.0
	if book.is_inside_tree() and not busy:
		book.left.rest()
		book.right.rest()


## Where it lies, in his own frame: it goes up and down with his knees, not
## with his breath.
func _lies() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, TIPS) * Basis(Vector3.BACK, ROLL), LAP)


## His left hand: round the outer edge of the book, his thumb on the page.
func _edge() -> Array:
	var x := _lies()
	return [x * Vector3(-NamesBook.LEAF.x - 0.020, -0.012, 0.045), x.basis * Vector3(0.36, -0.06, -0.93), x.basis * Vector3(0.70, 0.66, 0.28), 0.0, 0.5]


## His right hand, so that the pencil in it is on the line.
func _writing() -> Array:
	var at := _lies() * (_nib + Vector3(0, _lift, 0))
	# (his hand glides along, his fingers do the small of it)
	_slow = at if _slow == Vector3.INF else _slow.lerp(at, 0.12)
	return [_slow - _tip, Vector3(0.34, -0.34, 0.88), Vector3(0.74, -0.66, -0.08), 0.3]


func _pencil_at() -> Transform3D:
	var held := PenHand.lies(h.rig)
	_tip = _tip.lerp(m.rig.global_transform.basis.orthonormalized().inverse() * (held.origin - h.rig.palm_point("r")), 0.2)
	var nib := m.rig.global_transform * _lies() * (_nib + Vector3(0, _lift, 0))
	_far = nib.distance_to(held.origin)
	var tip := held.origin.lerp(nib, _down * (1.0 - smoothstep(0.025, 0.08, _far)))
	var x := PenHand.along(tip, held * Vector3(0, 0.07, 0) - tip)
	if _flip > 0.0:
		var mid := Vector3(0, ShipSat.PENCIL * 0.5, 0)
		x = x * Transform3D(Basis(Vector3.RIGHT, PI * TrooperRig.ease(_flip)), Vector3.ZERO).translated(mid) * Transform3D(Basis.IDENTITY, -mid)
	return x


# ---------------------------------------------------------------- what he does

## So many seconds of this job, fn.call(0 to 1). False: he does something else now.
func _during(run: int, secs: float, fn := Callable()) -> bool:
	var t := 0.0
	while t < secs:
		var d: float = await acts.ticked
		if run != _run or not is_instance_valid(book) or not is_instance_valid(m.rig):
			return false
		if not (m.look is Vector3 and m.look == _page):
			# (he has looked up: his pencil comes off the paper)
			_down = move_toward(_down, 0.0, d / 0.25)
			_lift = move_toward(_lift, 0.03, d * 0.09)
			h.lean = LEANS * 0.5
			continue
		h.lean = LEANS * 1.3
		_down = move_toward(_down, 1.0, d / 0.3)
		if _lift > 0.0:                    # (back to where he was in the line)
			_lift = move_toward(_lift, 0.0, d * 0.09)
			continue
		t += d
		if fn.is_valid():
			fn.call(clampf(t / secs, 0.0, 1.0))
	return true


func _begin() -> int:
	_run += 1
	busy = true
	reads()
	return _run


func _write() -> void:
	var run := _begin()
	book.names(5)
	# All of it on one clock, however many pictures a second there are: over to
	# where a stroke begins, and along it.
	var moves := []
	var secs := 0.0
	var at := Vector2.ZERO
	for s in book.row(5) + book.row(6):
		var line: PackedVector2Array = s[0]
		if at != Vector2.ZERO:
			var gap := at.distance_to(line[0])
			secs += clampf(gap / 1500.0, 0.012, 0.5)
			moves.append([secs, at, line[0], clampf(gap * 0.00006, 0.0012, 0.008)])
		var far := CrewPaths.length(line)
		secs += maxf(far / 620.0, 0.02)
		moves.append([secs, s, far])
		at = line[-1]
	_nib = book.spot((moves[0][1][0] as PackedVector2Array)[0], 0.012, -1.0)
	if not await _during(run, 0.8):
		return
	var step := [0, 0.0]                   # (the move he is at, and when the last scratch was heard)
	if not await _during(run, WRITES, func(u: float) -> void:
			var t := u * secs
			while int(step[0]) < moves.size():
				var v: Array = moves[step[0]]
				var from: float = moves[int(step[0]) - 1][0] if int(step[0]) > 0 else 0.0
				var k := clampf((t - from) / maxf(float(v[0]) - from, 0.0001), 0.0, 1.0)
				if v.size() == 4:
					_nib = book.spot((v[1] as Vector2).lerp(v[2], smoothstep(0.0, 1.0, k)), float(v[3]) * 4.0 * k * (1.0 - k), -1.0)
				else:
					var cut := part_of(v[1][0], k * float(v[2]))
					_nib = book.spot(cut[-1], 0.0, -1.0)
					book.left.now = [cut, v[1][1], v[1][2]]
					if k >= 1.0:
						book.left.done.append(v[1])
						book.left.now = []
				if k < 1.0:
					break
				step[0] = int(step[0]) + 1
			book.left.changed()
			if u * WRITES > float(step[1]):
				step[1] = u * WRITES + 0.42
				_scratches()):
		return
	_ends(run)


func _rub(who: PackedStringArray) -> void:
	var run := _begin()
	book.names()
	for id in who:
		var i := NamesBook.WHO.find(id)
		for l in book.row(i) if i >= 0 else []:
			l[1] = NamesBook.GRAPHITE      # (still to be rubbed out)
	book.left.changed()
	_nib = book.spot(REST, 0.035)
	if not await _during(run, 0.5, func(u: float) -> void: _flip = u):
		return
	for id in who:
		var i := NamesBook.WHO.find(id)
		if i < 0:
			continue
		var y := 190.0 + i * 150.0
		var end := 0.0
		for l in book.row(i):
			for p in l[0]:
				end = maxf(end, p.x)
		var was := _nib
		var to := book.spot(Vector2(100, y), 0.001, -1.0)
		if not await _during(run, 0.55, func(u: float) -> void: _nib = was.lerp(to, smoothstep(0.0, 1.0, u)) + Vector3(0, 0.02 * u * (1.0 - u), 0)):
			return
		_scratches(1.6)
		if not await _during(run, 1.7, func(u: float) -> void:
				var x := lerpf(100.0, end + 30.0, u)
				_nib = book.spot(Vector2(x + 26.0 * sin(u * 61.0), y + 8.0 + 54.0 * sin(u * 47.0)), 0.001, -1.0)
				book.rub(i, x)):
			return
		book.rub(i, INF)
		if not await _during(run, 0.35, func(u: float) -> void: _nib.y += 0.0012 * u):
			return
	if not await _during(run, 0.6, func(u: float) -> void: _flip = 1.0 - u):
		return
	_ends(run)


## Done: his pencil waits over the other page.
func _ends(run: int) -> void:
	acts.place.done.emit("names")
	var was := _nib
	var to := book.spot(REST, 0.03)
	await _during(run, 0.8, func(u: float) -> void: _nib = was.lerp(to, smoothstep(0.0, 1.0, u)))
	if run == _run:
		busy = false
		h.lean = LEANS


func _scratches(slow := 2.7) -> void:
	if not Sfx.muted:
		Sfx.play_from("broom_sweep_%d" % (1 + _rng.randi() % 3), acts.place, book.global_position, -29.0, 0.1, slow)


## So much of a line, from its start.
static func part_of(s: PackedVector2Array, long: float) -> PackedVector2Array:
	var out := PackedVector2Array([s[0]])
	for i in s.size() - 1:
		var d := s[i].distance_to(s[i + 1])
		if d >= long:
			out.append(s[i].lerp(s[i + 1], long / maxf(d, 0.001)))
			return out
		long -= d
		out.append(s[i + 1])
	return out
