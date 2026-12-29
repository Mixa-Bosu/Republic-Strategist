class_name CardTable
extends Node3D
## What lies on the card table in the mess: the pack, everybody's cards and the
## washers they play for, and how all of it moves. Its middle is the middle of
## the table top: x away from you, y up, z to your right. Seat 0 is you, 1 to 3
## are the men across from you, from your left to your right.
##
## Nothing here knows the rules (CardHand) or whose turn it is (PlayerCards).
## `tick` moves everything, so a menu that opens stops the cards in the air.

const WIDE := 0.105
const LONG := 0.150
const ROUND := 0.0072          # a card's corners
const THICK := 0.0009
const OVER := 0.0008           # this node's own height over the table top
const STEP := 0.0013           # from one card to the one on top of it
const ASIDE := 0.118           # from one laid card to the next
const WASHER := 0.0026         # how thick a washer is
const WASHER_R := 0.0135

## Where everybody's things lie (x, z): his cards, the ones he's laid, his
## washers. (A man lays with the hand nearest the middle of the table, and
## his next card goes down on the side his stack is.)
const SPOT := [
	{"laid": Vector2(-0.155, 0.0), "pile": Vector2(-0.14, 0.255), "from": -1.0},
	{"stack": Vector2(0.262, -0.555), "laid": Vector2(0.125, -0.47), "pile": Vector2(0.13, -0.73), "from": 1.0},
	{"stack": Vector2(0.262, -0.265), "laid": Vector2(0.125, 0.0), "pile": Vector2(0.13, 0.262), "from": -1.0},
	{"stack": Vector2(0.262, 0.555), "laid": Vector2(0.125, 0.47), "pile": Vector2(0.13, 0.73), "from": -1.0},
]
const PACK := Vector2(0.12, 0.0)       # the pack when nobody plays, and the washers by it
const TIN := Vector2(0.02, 0.20)
const DEAL := Vector2(0.285, 0.0)      # and in front of the man in the middle, who deals
const EACH := 12                       # washers a man sits down with
const EDGE := Vector3(-0.44, 0.0, -0.10)     # where your cards leave your hand and come to it: you don't see that far down

const FACE := {false: preload("res://assets/cards/trooper.jpg"), true: preload("res://assets/cards/droid.jpg")}


## How a card lies: where its middle is, which way it's turned (its top along
## x, its back along y), how far it's tipped up over its short side and turned
## over its long one (radians; PI either way and you see its face), its size.
class Pose:
	var at := Vector3.ZERO
	var rot := Quaternion.IDENTITY
	var tip := 0.0
	var flip := 0.0
	var air := false           # only on its way through here: it doesn't lie like that

	static func of(p: Vector3, yaw := 0.0, t := 0.0, f := 0.0) -> Pose:
		var o := Pose.new()
		o.at = p
		o.rot = Quaternion(Vector3.UP, yaw)
		o.tip = t
		o.flip = f
		return o

	func copy() -> Pose:
		var o := Pose.new()
		o.at = at
		o.rot = rot
		o.tip = tip
		o.flip = flip
		return o

	func mix(to: Pose, k: float) -> Pose:
		var o := Pose.new()
		o.at = at.lerp(to.at, k)
		o.rot = rot.slerp(to.rot, k)
		o.tip = lerpf(tip, to.tip, k)
		o.flip = lerpf(flip, to.flip, k)
		return o

	func xf() -> Transform3D:
		return Transform3D(Basis(rot) * Basis(Vector3.BACK, tip) * Basis(Vector3.RIGHT, flip), at)


## One card on the table.
class Piece:
	var node: MeshInstance3D
	var pose := Pose.new()
	var seat := -1             # whose it is, -1: the pack's
	var card: CardHand.Card    # what it is, once it's been laid (yours: from the start)
	var droid := false
	var runs := []             # what it still has to do: {to, secs, arc, ease, wait, t, from, then}
	var follow := Callable()   # a Pose it keeps to while it has nothing else to do (in your hand)
	var home: Pose             # where it lies when nobody reaches for it
	var rim := 0.0             # how bright its rim glows, and what that's on its way to
	var rim_to := 0.0
	var gold := false
	var in_hand := false       # yours: CardArms has its shadow

	## Over there in `secs`, when it's done with what it's doing. `to`: a Pose,
	## or a Callable that gives one. `arc`: metres it's lifted on the way.
	func go(to: Variant, secs: float, arc := 0.0, wait := 0.0, soft := true, then := Callable()) -> void:
		runs.append({"to": to, "secs": maxf(secs, 0.001), "arc": arc, "wait": wait, "soft": soft, "t": 0.0, "from": null, "then": then})
		if to is Pose and not to.air:
			home = to

	func stop() -> void:
		runs.clear()

	func busy() -> bool:
		return not runs.is_empty()

	func tick(delta: float) -> void:
		var left := delta
		while left > 0.0 and not runs.is_empty():
			var r: Dictionary = runs[0]
			if r.wait > 0.0:
				var w := minf(r.wait, left)
				r.wait -= w
				left -= w
				continue
			if r.from == null:
				r.from = pose.copy()
			var step := minf(left, r.secs - r.t)
			r.t += step
			left -= step
			var u: float = r.t / r.secs
			var to: Pose = r.to if r.to is Pose else r.to.call()
			pose = (r.from as Pose).mix(to, TrooperRig.ease(u) if r.soft else 1.0 - pow(1.0 - u, 3.0))
			pose.at.y += r.arc * sin(PI * u)
			if r.t >= r.secs - 1e-5:
				pose = to.copy()
				if not runs.is_empty() and runs[0] == r:
					runs.pop_front()
				if (r.then as Callable).is_valid():
					r.then.call()
		if runs.is_empty() and follow.is_valid():
			pose = follow.call()
		if follow.is_valid() != in_hand:
			in_hand = not in_hand
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if in_hand else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rim = move_toward(rim, rim_to, delta * 6.0)
		node.transform = pose.xf()


var pieces: Array[Piece] = []
var stacks := [[], [], [], []]     # each man's cards he hasn't laid (yours: in your hand)
var laid := [[], [], [], []]       # and those he has, in the order he laid them
var purse := [0, 0, 0, 0]          # washers lying before each of them
var lift := [0.0, 0.0, 0.0, 0.0]   # how far a man has the near edge of his cards up, to look at them (radians)
var tin := EACH * 4                # and in the middle, before and after a game
var _flying := []                  # washers on their way: {a, b, t, secs, wait, to, then}
var _washers: MultiMeshInstance3D
var _under: MultiMeshInstance3D    # the soft shadow where a card touches the table
var _rounds: MultiMeshInstance3D   # and where a stack of washers does
var _rims: MultiMeshInstance3D
var _stale := true

static var _meshes := {}


func _init() -> void:
	name = "CardTable"
	for i in 12:
		var p := Piece.new()
		p.node = MeshInstance3D.new()
		p.node.mesh = _card()
		add_child(p.node)
		pieces.append(p)
		_faces(p, i % 3 == 2)
	_washers = _many(_ring(), _steel(), 224, false)
	_under = _many(_sheet(), _shade(false), 12, true)
	_rounds = _many(_spot(), _shade(true), 80, false)
	_rims = _many(_glow(), _light(), 12, true)
	put_away()


func _many(mesh: Mesh, mat: Material, most: int, tinted: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-0.8, -0.1, -1.6), Vector3(1.6, 1.2, 3.2))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _faces(p: Piece, droid: bool) -> void:
	p.droid = droid
	p.node.material_override = _paper(droid)


# ---------------------------------------------------------------- where things lie

static func _flat(s: Vector2, y := 0.0) -> Vector3:
	return Vector3(s.x, y, s.y)


## A little askew, the way a hand puts things down.
static func _askew(most: float) -> float:
	return randf_range(-most, most)


## Everything back in the middle, at once: the pack squared up, the washers in
## neat stacks beside it.
func put_away() -> void:
	for k in 4:
		stacks[k] = []
		laid[k] = []
		purse[k] = 0
	tin = EACH * 4
	_flying.clear()
	for i in pieces.size():
		var p := pieces[i]
		p.stop()
		p.follow = Callable()
		p.tick(0.0)
		p.seat = -1
		p.card = null
		p.rim = 0.0
		p.rim_to = 0.0
		p.pose = Pose.of(_flat(PACK, i * STEP) + Vector3(_askew(0.001), 0, _askew(0.001)), 0.14 + _askew(0.02))
		p.home = p.pose
		p.node.transform = p.pose.xf()
	_stale = true
	_draw_small()


## Where seat `s` lays card `i` of `n`. (Yours stay where you put them: the
## first in the middle, then one on either side.)
static func laid_at(s: int, i: int, n: int) -> Vector3:
	var at: Vector2 = SPOT[s].laid
	if s == 0:
		return Vector3(at.x, 0.0, at.y + [0.0, 1.0, -1.0][i] * ASIDE)
	return Vector3(at.x, 0.0, at.y + (i - (n - 1) / 2.0) * ASIDE)


## The cards of `s` on the table from your left to your right.
func across(s: int) -> Array:
	var out: Array = laid[s].duplicate()
	out.sort_custom(func(a: Piece, b: Piece): return a.home.at.z < b.home.at.z)
	return out


func piece_of(c: CardHand.Card) -> Piece:
	for p in pieces:
		if p.card == c and c != null:
			return p
	return null


# ---------------------------------------------------------------- the cards

## All the cards slide in to the man in the middle, face down again. How long it takes.
## `late`: seconds till your hand is down with the ones you still have: those
## come over the edge of the table before you.
func gather(late := 0.0) -> float:
	var last := 0.0
	var n := 0
	var order := pieces.duplicate()
	order.sort_custom(func(a: Piece, b: Piece): return a.pose.at.distance_squared_to(_flat(DEAL)) < b.pose.at.distance_squared_to(_flat(DEAL)))
	for p: Piece in order:
		p.stop()
		p.rim_to = 0.0
		if not p.follow.is_valid() and (Basis(p.pose.rot) * Vector3.RIGHT).x < 0.0:
			# (a card looks the same upside down: none has to come round on its way)
			p.pose.rot *= Quaternion(Vector3.UP, PI)
		var wait := 0.12 + n * 0.028
		var far := p.pose.at.distance_to(_flat(DEAL))
		if p in stacks[0] and p.follow.is_valid() and late > 0.0:
			p.go(p.follow, late)
			p.go(Pose.of(EDGE + Vector3(_askew(0.02), 0, _askew(0.05)), _askew(0.3)), 0.001)
			far = EDGE.distance_to(_flat(DEAL))
			last = maxf(last, late + wait + 0.34 + far * 0.45)
		p.follow = Callable()
		var secs := 0.34 + far * 0.45
		var turns := absf(p.pose.tip) + absf(p.pose.flip) > 0.5
		p.go(Pose.of(_flat(DEAL, n * STEP) + Vector3(_askew(0.012), 0, _askew(0.012)), _askew(0.25)), secs, 0.075 if turns else 0.004, wait)
		last = maxf(last, wait + secs)
		n += 1
	for k in 4:
		stacks[k] = []
		laid[k] = []
	pieces.assign(order)
	for p in pieces:
		p.seat = -1
		p.card = null
	return last


## The pack in two halves, and one card after the other falls in from either
## side. How long that takes.
func shuffle() -> float:
	const HALF := 0.062
	for i in pieces.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		@warning_ignore("integer_division")
		var up := i / 2
		var p := pieces[i]
		p.go(Pose.of(_flat(DEAL, up * STEP) + Vector3(0, 0, side * HALF), side * 0.05), 0.26, 0.01, 0.02 * up)
		var over := Pose.of(_flat(DEAL, 0.016 + up * 0.0045) + Vector3(0, 0, side * HALF * 0.72))
		over.rot = Quaternion(Vector3.UP, side * 0.03) * Quaternion(Vector3.RIGHT, -side * 0.22)
		over.air = true
		p.go(over, 0.16, 0.0, 0.42 + i * 0.042 - (0.26 + 0.02 * up) - 0.16 if i > 3 else 0.0)
		p.go(Pose.of(_flat(DEAL, i * STEP) + Vector3(_askew(0.0015), 0, _askew(0.0015)), _askew(0.03)), 0.11, 0.0)
	return 0.42 + pieces.size() * 0.042 + 0.16


const FLICK := 0.15            # seconds from one card dealt to the next

## Three each, one at a time from the top. `yours`: what your three are. `held`
## gives the Pose of your card number k in your hand. How long it takes.
func deal(yours: Array, held: Callable) -> float:
	var at := 0.0
	for k in 3:
		for s in 4:
			var p: Piece = pieces[11 - (k * 4 + s)]
			p.seat = s
			stacks[s].append(p)
			if s == 0:
				_faces(p, yours[k])
				p.go(Pose.of(EDGE + Vector3(_askew(0.01), k * STEP, _askew(0.02)), _askew(0.2)), 0.42, 0.012, at, false)
				p.follow = held.bind(p)
			else:
				var to := _flat(SPOT[s].stack, k * STEP) + Vector3(_askew(0.006), 0, _askew(0.006))
				p.go(Pose.of(to, PI + _askew(0.09)), 0.24 + 0.24 * to.distance_to(_flat(DEAL)), 0.012, at, false)
			at += FLICK
	return at + 0.4


## Seat `s` puts his next card down: which one that is, and the others make
## room. You start it yourself (`p.go(rest_of(...))`) once his hand is on it.
func take(s: int, card: CardHand.Card, mine: Piece = null) -> Piece:
	var p: Piece = mine if mine != null else stacks[s].back()
	stacks[s].erase(p)
	p.follow = Callable()
	p.card = card
	if s > 0:
		_faces(p, card.droid)
	laid[s].append(p)
	return p


## Where the cards seat `s` has laid belong now: piece -> Pose.
func rests(s: int) -> Dictionary:
	var out := {}
	var n: int = laid[s].size()
	for i in n:
		# (the newest is the one nearest to where it came from)
		var place := i if SPOT[s].from > 0.0 or s == 0 else n - 1 - i
		var p: Piece = laid[s][i]
		var way := p.home if p.home != null else p.pose
		var yaw := _askew(0.05)
		if i < n - 1 and way != null:
			yaw = way.rot.get_euler().y - PI
		var to := Pose.of(laid_at(s, place, n), yaw + PI)
		out[p] = to
	return out


## The pose of a card held up so that you see its face, `up` metres over the table.
static func shown(at: Vector3) -> Pose:
	var o := Pose.of(at, PI, deg_to_rad(118.0))
	o.air = true
	return o


## Face up where it lies.
static func turned(p: Piece) -> Pose:
	var to := p.home.copy()
	if p.seat == 0:
		to.flip = PI
	else:
		to.tip = PI
	return to


## Everything still face down on the table turns over where it lies.
func show_rest() -> float:
	var n := 0
	for s in 4:
		for p: Piece in across(s):
			if absf(p.home.tip) + absf(p.home.flip) < 1.0:
				p.rim_to = 0.0
				p.go(turned(p), 0.42, 0.085, n * 0.07)
				n += 1
	return 0.0 if n == 0 else n * 0.07 + 0.42


# ---------------------------------------------------------------- the washers

## Seat `s`'s washer number `i`, the bottom ones first.
static func washer_at(s: int, i: int, n: int) -> Vector3:
	const RING := [Vector2(0, 0), Vector2(0.034, 0.022), Vector2(0.006, -0.040), Vector2(-0.034, 0.014), Vector2(0.040, -0.022), Vector2(-0.030, -0.032), Vector2(0.004, 0.050), Vector2(-0.066, -0.006)]
	var at: Vector2 = SPOT[s].pile
	var high := 4 if n <= 32 else 6
	@warning_ignore("integer_division")
	var ring: Vector2 = RING[(i / high) % 8]
	var off := Vector2(sin(i * 12.9898 + s * 40.0), cos(i * 7.13 + s * 20.0)) * 0.0022
	return _flat(at + ring + off, WASHER * (i % high))


static func _tin_at(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var k := i / 8
	@warning_ignore("integer_division")
	return _flat(TIN + Vector2((k % 2) * 0.031, (k / 2) * 0.031) + Vector2(sin(i * 3.1), cos(i * 5.7)) * 0.0008, WASHER * (i % 8))


## Everybody gets his twelve out of the middle. How long it takes.
func hand_out() -> float:
	var coming := [0, 0, 0, 0]
	for i in EACH * 4:
		var s := i % 4
		tin -= 1
		coming[s] += 1
		_fly(_tin_at(tin), washer_at(s, coming[s] - 1, EACH), i * 0.026, 0.36, s, i % 5 == 0)
	_stale = true
	return EACH * 4 * 0.026 + 0.4


## And back when it's over.
func hand_in() -> float:
	var n := 0
	for s in 4:
		for i in range(purse[s] - 1, -1, -1):
			if tin + n < EACH * 4:
				_fly(washer_at(s, i, purse[s]), _tin_at(tin + n), n * 0.02, 0.4, -1, n % 5 == 0)
				n += 1
		purse[s] = 0
	_stale = true
	return n * 0.02 + 0.45


## One washer from seat `a` to seat `b`. (A man with none left has written it on a bit of paper.)
## `slides`: pushed, along the table.
func pay(a: int, b: int, wait: float, then: Callable, slides := false) -> void:
	_flying.append({"a": a, "b": b, "t": 0.0, "secs": 0.62 if slides else 0.46, "wait": wait, "to": b, "rings": true, "then": then, "one": true, "slides": slides})


func _fly(a: Vector3, b: Vector3, wait: float, secs: float, to: int, rings: bool) -> void:
	_flying.append({"a": a, "b": b, "t": 0.0, "secs": secs, "wait": wait, "to": to, "rings": rings, "then": Callable()})


func _fly_on(delta: float) -> void:
	for f in _flying.duplicate():
		if f.wait > 0.0:
			f.wait -= delta
			continue
		if f.has("one") and f.a is int:
			# (off the top of his pile only now, and onto the other as it is then)
			var a: int = f.a
			f.a = washer_at(a, maxi(purse[a] - 1, 0), purse[a]) if purse[a] > 0 else _flat((SPOT[a].pile as Vector2))
			purse[a] = maxi(0, purse[a] - 1)
			var on: int = _flying.reduce(func(n, o): return n + int(o != f and o.has("one") and not o.a is int and o.to == f.to), 0)
			f.b = washer_at(f.to, purse[f.to] + on, purse[f.to] + on + 1)
		f.t += delta
		if f.t >= f.secs:
			_flying.erase(f)
			if f.to >= 0:
				purse[f.to] += 1
			else:
				tin += 1
			if f.rings:
				Sfx.play("washer", 0.0, 0.07)
			if (f.then as Callable).is_valid():
				f.then.call()


## Everybody gets up: the pack back in the middle, the washers in their stacks
## beside it, whatever they were in the middle of.
func tidy() -> void:
	for f in _flying.duplicate():
		if f.a is int:
			_flying.erase(f)      # (it hadn't left his pile yet)
		elif f.to >= 0:
			f.to = -1
			f.then = Callable()
			f.b = _tin_at(mini(tin + _flying.find(f), EACH * 4 - 1))
	var n := _flying.size()
	for s in 4:
		lift[s] = 0.0
		for i in range(purse[s] - 1, -1, -1):
			if tin + n < EACH * 4:
				_fly(washer_at(s, i, purse[s]), _tin_at(tin + n), n * 0.018, 0.4, -1, n % 5 == 0)
				n += 1
		purse[s] = 0
		stacks[s] = []
		laid[s] = []
	var up := 0
	var held := 0
	var order := pieces.duplicate()
	order.sort_custom(func(a: Piece, b: Piece): return a.pose.at.distance_squared_to(_flat(PACK)) < b.pose.at.distance_squared_to(_flat(PACK)))
	for p: Piece in order:
		# (the ones in your hand go first, and off at once: it's on its way down)
		var mine := p.follow.is_valid()
		var wait := (held if mine else up) * 0.03
		held += int(mine)
		p.stop()
		p.follow = Callable()
		p.seat = -1
		p.card = null
		p.rim_to = 0.0
		p.go(Pose.of(_flat(PACK, up * STEP) + Vector3(_askew(0.001), 0, _askew(0.001)), 0.14 + _askew(0.02)), 0.4 + p.pose.at.distance_to(_flat(PACK)) * 0.4, 0.05, wait, not mine)
		up += 1
	pieces.assign(order)
	_stale = true


# ---------------------------------------------------------------- a frame of it

func tick(delta: float) -> void:
	for p in pieces:
		p.tick(delta)
	for s in [1, 2, 3]:
		if lift[s] > 0.001:
			for k in stacks[s].size():
				_lift(stacks[s][k], lift[s] * (1.0 - 0.13 * k))
	if not _flying.is_empty():
		_fly_on(delta)
		_stale = true
	_draw_small()


## A card of his with its near edge up, the far one on the table.
func _lift(p: Piece, by: float) -> void:
	if p.busy():
		return
	var up := p.pose.copy()
	up.tip = -by
	up.at += Basis(up.rot) * Vector3(LONG / 2.0 * (1.0 - cos(by)), 0, 0) + Vector3(0, LONG / 2.0 * sin(by), 0)
	p.node.transform = up.xf()


## Is everything where it belongs?
func still() -> bool:
	return _flying.is_empty() and pieces.all(func(p: Piece): return not p.busy())


## Which card of yours or theirs is under a look from `o` along `d` (both as
## this node has them)? Where it lies counts, not where it's lifted to.
func under(o: Vector3, d: Vector3, some: Array) -> Piece:
	var best: Piece = null
	var near := INF
	for p: Piece in some:
		var lies: Pose = p.follow.call() if p.follow.is_valid() else p.home
		if lies == null:
			continue
		var inv := lies.xf().affine_inverse()
		var a := inv * o
		var b := inv.basis * d
		if absf(b.y) < 1e-5:
			continue
		var t := -a.y / b.y
		var at := a + b * t
		var spare := 0.012 if not p.follow.is_valid() else 0.0
		if t > 0.0 and t < near and absf(at.x) < LONG / 2.0 + spare and absf(at.z) < WIDE / 2.0 + spare:
			near = t
			best = p
	return best


func _draw_small() -> void:
	# The rims of the cards you may take, just under them.
	var n := 0
	var rims := _rims.multimesh
	var under_ := _under.multimesh
	for p in pieces:
		if p.rim > 0.01:
			var x := p.pose.xf()
			rims.set_instance_transform(n, x)
			var c := UITheme.GOLD if p.gold else UITheme.LINE
			rims.set_instance_color(n, Color(c, p.rim * (1.0 if p.gold else 0.75)))
			n += 1
	rims.visible_instance_count = n
	n = 0
	for p in pieces:
		# (only what lies on the table itself, or nearly: the lamp does the rest)
		var y := p.pose.at.y
		var near := 1.0 - y / 0.03
		if near <= 0.0 or (y > STEP * 0.5 and not p.busy()):
			continue
		var b := p.pose.xf().basis
		var turn := atan2(-b.x.z, b.x.x)
		under_.set_instance_transform(n, Transform3D(Basis(Vector3.UP, turn), Vector3(p.pose.at.x - 0.002, n * 0.00001 - OVER + 0.0003, p.pose.at.z + 0.001)))
		under_.set_instance_color(n, Color(0, 0, 0, 0.55 * near))
		n += 1
	under_.visible_instance_count = n
	if _stale:
		_stale = false
		var w := _washers.multimesh
		var k := 0
		var flat := []
		for s in 4:
			for i in purse[s]:
				var at := washer_at(s, i, purse[s])
				w.set_instance_transform(k, Transform3D(Basis(Vector3.UP, i * 1.7), at))
				k += 1
				if at.y < 0.0001:
					flat.append(at)
		for i in tin:
			w.set_instance_transform(k, Transform3D(Basis(Vector3.UP, i * 1.7), _tin_at(i)))
			k += 1
			if i % 8 == 0:
				flat.append(_tin_at(i))
		for f in _flying:
			if f.a is int:
				continue
			var u: float = clampf(f.t / f.secs, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			var a: Vector3 = f.a
			if f.get("slides", false):
				# (your fingers take it as far as they go, and it runs on from there)
				w.set_instance_transform(k, Transform3D(Basis(Vector3.UP, u * 2.0), a.lerp(f.b, 1.0 - pow(1.0 - u, 2.2) * (1.0 + 1.2 * u))))
				k += 1
				continue
			var at := a.lerp(f.b, e) + Vector3(0, minf(0.13, 0.05 + 0.12 * a.distance_to(f.b)) * sin(PI * u), 0)
			w.set_instance_transform(k, Transform3D(Basis(Vector3(0.3, 0, 1).normalized(), sin(PI * u) * 1.4) * Basis(Vector3.UP, u * 5.0), at))
			k += 1
		w.visible_instance_count = k
		var rounds := _rounds.multimesh
		for i in mini(flat.size(), rounds.instance_count):
			rounds.set_instance_transform(i, Transform3D(Basis.IDENTITY, (flat[i] as Vector3) + Vector3(-0.0015, 0.0005 - OVER, 0.001)))
		rounds.visible_instance_count = mini(flat.size(), rounds.instance_count)


# ---------------------------------------------------------------- what they're made of

## Round the edge of a card: points on a rectangle with round corners.
static func _outline(w: float, l: float, r: float, each := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in 4:
		var mid := Vector2((l / 2.0 - r) * [1, -1, -1, 1][c], (w / 2.0 - r) * [1, 1, -1, -1][c])
		for i in each + 1:
			var a := PI / 2.0 * (c + float(i) / each)
			out.append(mid + Vector2(cos(a), sin(a)) * r)
	return out


## Its back on top, its face underneath, and the paper's edge between them. On
## the picture its back is the left half, its face the right one.
static func _card() -> Mesh:
	if _meshes.has("card"):
		return _meshes.card
	var line := _outline(WIDE, LONG, ROUND)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := line.size()
	for side in 2:
		var up := 1.0 if side == 0 else -1.0
		for i in n:
			st.set_normal(Vector3(0, up, 0))
			var u := 0.5 + up * line[i].y / WIDE
			st.set_uv(Vector2((u + side) / 2.0, 0.5 - line[i].x / LONG))
			st.add_vertex(Vector3(line[i].x, THICK / 2.0 * up, line[i].y))
		for i in range(1, n - 1):
			for v in ([0, i, i + 1] if side == 0 else [0, i + 1, i]):
				st.add_index(side * n + v)
	for i in n + 1:
		var p := line[i % n]
		var out := Vector2(p.x, p.y).normalized()
		for e in 2:
			st.set_normal(Vector3(out.x, 0, out.y))
			st.set_uv(Vector2(0.012, 0.5))      # (a spot of bare paper)
			st.add_vertex(Vector3(p.x, THICK * (0.5 - e), p.y))
	for i in n:
		var a := 2 * n + i * 2
		for v in [a, a + 1, a + 2, a + 2, a + 1, a + 3]:
			st.add_index(v)
	_meshes.card = st.commit()
	return _meshes.card


static func _paper(droid: bool) -> Material:
	var key := "paper %s" % droid
	if not _meshes.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = FACE[droid]
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.roughness = 0.62
		m.metallic_specular = 0.32
		_meshes[key] = m
	return _meshes[key]


## A washer: flat, with its edges rubbed round and a hole in it.
static func _ring() -> Mesh:
	if _meshes.has("ring"):
		return _meshes.ring
	const N := 22
	var r := WASHER_R
	var hole := r * 0.47
	# [how far out, how high, the way it faces (out, up), how worn]
	var line := [[hole, 0.0, Vector2(-1, 0), 0.35], [hole, WASHER, Vector2(-1, 0), 0.5], [hole, WASHER, Vector2(-0.4, 1), 0.95], [hole + 0.0008, WASHER, Vector2(0, 1), 0.72],
		[r - 0.0012, WASHER, Vector2(0, 1), 0.78], [r - 0.0003, WASHER - 0.0003, Vector2(0.7, 0.7), 1.15], [r, WASHER - 0.0009, Vector2(1, 0.1), 0.8], [r, 0.0004, Vector2(1, 0), 0.45], [r - 0.0005, 0.0, Vector2(1, -0.5), 0.3]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in line:
		for j in N + 1:
			var a := TAU * j / N
			var way: Vector2 = (e[2] as Vector2).normalized()
			st.set_normal(Vector3(cos(a) * way.x, way.y, sin(a) * way.x))
			st.set_color(Color.WHITE * float(e[3]))
			st.add_vertex(Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
	for i in line.size() - 1:
		for j in N:
			var p := i * (N + 1) + j
			var q := p + N + 1
			for v in [p, q, p + 1, q, q + 1, p + 1]:
				st.add_index(v)
	_meshes.ring = st.commit()
	return _meshes.ring


static func _steel() -> Material:
	if not _meshes.has("steel"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("d9d6cf")
		m.vertex_color_use_as_albedo = true
		m.metallic = 0.35
		m.roughness = 0.4
		_meshes.steel = m
	return _meshes.steel


## What a shadow lies on: as big as a card, or as a washer, and the soft edge.
static func _sheet() -> Mesh:
	if not _meshes.has("sheet"):
		var q := PlaneMesh.new()
		q.size = Vector2(LONG, WIDE) + Vector2.ONE * SOFT * 2.0
		_meshes.sheet = q
	return _meshes.sheet


static func _spot() -> Mesh:
	if not _meshes.has("spot"):
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * (WASHER_R + 0.007) * 2.0
		_meshes.spot = q
	return _meshes.spot


const SOFT := 0.011

static func _shade(round_one: bool) -> Material:
	var key := "shade %s" % round_one
	if not _meshes.has(key):
		const N := 64
		var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
		var half := (Vector2(LONG, WIDE) / 2.0 + Vector2.ONE * SOFT) if not round_one else Vector2.ONE * (WASHER_R + 0.007)
		for y in N:
			for x in N:
				var p := Vector2(absf(x - (N - 1) / 2.0), absf(y - (N - 1) / 2.0)) / ((N - 1) / 2.0) * half
				var out := 0.0          # metres past its edge
				if round_one:
					out = (p.length() - WASHER_R + 0.002) / 0.009
				else:
					var past := p - Vector2(LONG, WIDE) / 2.0 + Vector2.ONE * 0.006
					out = Vector2(maxf(0.0, past.x), maxf(0.0, past.y)).length() / (SOFT + 0.006)
				img.set_pixel(x, y, Color(0, 0, 0, pow(1.0 - clampf(out, 0.0, 1.0), 2.0) * (0.55 if round_one else 1.0)))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = not round_one
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.render_priority = -1
		_meshes[key] = m
	return _meshes[key]


## The bright line round a card you may take.
static func _glow() -> Mesh:
	if _meshes.has("glow"):
		return _meshes.glow
	const OUT := 0.0045
	var a := _outline(WIDE - 0.001, LONG - 0.001, ROUND)
	var b := _outline(WIDE + OUT * 2.0, LONG + OUT * 2.0, ROUND + OUT)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in a.size() + 1:
		var k := i % a.size()
		st.add_vertex(Vector3(a[k].x, 0, a[k].y))
		st.add_vertex(Vector3(b[k].x, 0, b[k].y))
	for i in a.size():
		for v in [i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3]:
			st.add_index(v)
	_meshes.glow = st.commit()
	return _meshes.glow


static func _light() -> Material:
	if not _meshes.has("light"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_meshes.light = m
	return _meshes.light
