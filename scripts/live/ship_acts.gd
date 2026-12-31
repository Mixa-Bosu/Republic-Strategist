class_name ShipActs
extends RefCounted
## What people do with things in the scenes aboard, for the ship's places
## (ship.gd, ship_hangar.gd): each of them makes one and hands it the words it
## doesn't know itself.
##
##   [do book ID]              Hunker's handbook out from behind his back, into his hand
##   [do book ID hug|low|read|side|off]     how he has it: against his chest, before him,
##                             open in both hands, down at his side, gone. Whoever has none gets it
##   [do permits ID] [do lunch ID]       three miners' permits, or a parcel, in his hand
##   [do hold ID book|pad|bar|off]       the same by the ship's word
##   [do give ID ID]           what he holds, into the other's hand      [wait_cue give]
##   [do point ID MARK SECS]   at a mark, or a man
##   [do shoulder ID ID|off]   a hand on the other's shoulder
##   [do pick ID]              the box that stands before him ([prop box ...]), into his arms  [wait_cue pick]
##   [do lower ID MARK]        and down on a mark again                   [wait_cue lower]
##   [do shelve ID]            the upper one of the two trays he carries, onto Marker's bunk   [wait_cue shelve]
##   [do settle ID [bag|bar]]  once he's before his bunk: his kit bag down on it, his helmet off and
##                             beside it (bag: not that), a ration bar out of the bag (bar)   [wait_cue settle]
##   [do nibble ID]            a bite of what he holds
##   [do switch ID on|off]     his hand goes out to the switch by him, and comes back
##   [do names ID write|rub WHO|off]   Minks with his book of names on his knees: ShipNames
##   [do free ID]              his hands are his own again
##   [do dinner|letter|form|margin|halve|clean ID ...]   what he does sat down: ShipSat
##   [do report ID read]  [do paper ID low]     Vale's folder with an old report in it, and one sheet
##   [do rifle|leaf|cross|five|nods ID ...]   [do lamp on|off]   Lieutenant Rook's scenes (story/ridge): RidgeActs

const HUG := [Vector3(-0.04, -0.01, 0.245), Vector3(0.93, 0.20, 0.12), Vector3(0.12, 0.05, -0.98)]      # from his chest: point, fingers, palm
const LOW := [Vector3(-0.145, -0.10, 0.30), Vector3(0.30, 0.02, 0.95), Vector3(0.12, 1.0, 0.0)]
const LOW_ELBOW := Vector3(0.45, -1.0, -0.35)
const LEG := 0.105                # from the middle of his leg to the outside of its plates
const HUG_ELBOW := Vector3(0.5, -1.0, -0.1)

const HAT_ELBOW := Vector3(0.62, -0.9, 0.3)      # both hands at his helmet: elbows down and ahead
const SEATED := ["sitting_idle", "life/sit_down"]

signal ticked(delta: float)

var place: LivePlace
var stage: LiveStage
var t := 0.0
var things := {}                 # man's id -> [what, the node]
var spare := {}                  # what he has in his left hand, besides
var _round := {}                 # things that lie in a hand the other way round: a book, for him who has just been given it
var _how := {}                   # man's id -> how he holds it
var _fold := {}                  # book -> [now, wanted]
var _sat := {}                   # man's id -> ShipSat
var names := {}                  # man's id -> ShipNames
var _ridge: RidgeActs


func _init(p: LivePlace) -> void:
	place = p


func tick(delta: float) -> void:
	t += delta
	for b in _fold.keys():
		if not is_instance_valid(b):
			_fold.erase(b)
			continue
		var f: Array = _fold[b]
		if f[0] != f[1]:
			f[0] = move_toward(f[0], f[1], delta / 0.8)
			VetAboardThings.fold(b, smoothstep(0.0, 1.0, f[0]))
	for id in _how:
		if _how[id] == "side" and man(id) != null:
			_at_side(man(id), hands(id), "r", things[id][0])
	for id in spare:
		if man(id) != null and is_instance_valid(spare[id][1]) and spare[id][2]:
			_at_side(man(id), hands(id), "l", spare[id][0])
	for id in _sat.keys():
		if man(id) == null or not is_instance_valid((_sat[id] as ShipSat).m.rig):
			_sat.erase(id)
		else:
			(_sat[id] as ShipSat).tick(delta)
	for id in names.keys():
		var b: ShipNames = names[id]
		if man(id) == null or not is_instance_valid(b.m.rig):
			names.erase(id)
		elif b.m.speed > 0.2:              # (he's got up: it's back on his belt)
			b.gone()
			names.erase(id)
		else:
			b.tick(delta)
	ticked.emit(delta)


func wait(secs: float) -> void:
	var till := t + secs
	while t < till:
		await ticked


func man(id: String) -> LiveMan:
	return stage._man(id) if stage != null else null


func hands(id: String) -> ShipHands:
	return ShipHands.of(man(id))


func cue(what: String, args: Array) -> bool:
	var a := String(args[0]).to_lower() if args.size() > 0 else ""
	var b := String(args[1]).to_lower() if args.size() > 1 else ""
	if what == "lamp" and stage != null:
		return _rook().cue(what, a, b)
	if stage == null or a == "" or man(a) == null:
		return false
	match what:
		"book", "permits", "lunch", "report", "paper", "hold":
			if what == "hold":        # (the ship's word: [do hold ID book])
				what = b if b in ["book", "pad", "bar", "permits", "lunch"] else "book"
				b = "off" if b == "off" else ("side" if b == "bar" else "low")
			if what == "book" and b == "":
				_draw(a)
			elif b == "off":
				_lose(a)
			else:
				_has(a, what)
				holds(a, b if b != "" else "low")
		"give":
			_give(a, b)
		"point":
			_point(a, b, float(args[2]) if args.size() > 2 else 1.4)
		"shoulder":
			_shoulder(a, b)
		"pick":
			_lift(a)
		"lower":
			_lower(a, b)
		"shelve":
			_shelve(a)
		"settle":
			_settle(a, b)
		"nibble":
			_nibble(a)
		"switch":
			_switch(a, b != "off")
		"dinner", "letter", "form", "margin", "halve", "clean":
			var m := man(a)
			if not _sat.has(m.id):
				_sat[m.id] = ShipSat.new(self, m)
			(_sat[m.id] as ShipSat).cue(what, b)
		"names":
			var m := man(a)
			if b == "off":
				if names.has(m.id):
					(names[m.id] as ShipNames).gone()
					names.erase(m.id)
				return true
			if not names.has(m.id):
				names[m.id] = ShipNames.new(self, m)
			(names[m.id] as ShipNames).cue(b, String(args[2]).to_lower() if args.size() > 2 else "")
		"free":
			if _sat.has(man(a).id):
				(_sat[man(a).id] as ShipSat).gone()
				_sat.erase(man(a).id)
			hands(a).free_up()
		_:
			return what in RidgeActs.WORDS and _rook().cue(what, a, b)
	return true


func _rook() -> RidgeActs:
	if _ridge == null:
		_ridge = RidgeActs.new(self)
	return _ridge


# ---------------------------------------------------------------- something in his hand

func _make(what: String) -> Node3D:
	match what:
		"permits":
			return VetAboardThings.permits()
		"lunch":
			return VetAboardThings.lunch()
		"pad":
			return CrewWalk._datapad()
		"bar":
			return LiveThings.bar()
		"paper":
			return RidgeReport.sheet()
	var b := RidgeReport.make() if what == "report" else VetAboardThings.handbook()
	_fold[b] = [0.0, 0.0]
	return b


func _has(id: String, what: String) -> Node3D:
	if things.has(id) and things[id][0] == what:
		return things[id][1]
	_lose(id)
	var n := _make(what)
	place.add_child(n)
	LiveStage.show_up(n)
	things[id] = [what, n]
	man(id).full = true
	_loose(man(id), true)
	_lay(id, n, what, "low")
	return n


## Nobody stands with folded arms and a book in one hand.
func _loose(m: LiveMan, on: bool) -> void:
	if sits(m):
		return
	if on and (m.pose == "" or not m.pose in LiveMan.LOOSE):
		m.pose = LiveMan.LOOSE[hash(m.id) % 2]
	elif not on and m.pose in LiveMan.LOOSE:
		m.pose = ""
	if m.doing == LiveMan.STAND:
		m._stand(0.7)


func _lose(id: String) -> void:
	if not things.has(id):
		return
	var n: Node3D = things[id][1]
	var h := hands(id)
	h.drop(n)
	h.free_up()
	h.closed = {}
	h.grips("r")
	h.grips("l")
	_round.erase(n)
	n.queue_free()
	things.erase(id)
	if man(id) != null:
		man(id).full = false
	_how.erase(id)
	_loose(man(id), false)


func sits(m: LiveMan) -> bool:
	return m.pose in SEATED


## How big what they hold is: across the hand, how thick, along the fingers.
const SIZE := {
	"book": Vector3(0.159, VetAboardThings.THICK, 0.221),
	"pad": Vector3(0.15, 0.014, 0.21),
	"permits": Vector3(0.11, 0.010, 0.11),
	"lunch": Vector3(0.121, 0.064, 0.157),
	"bar": Vector3(0.045, 0.021, 0.16),
	"report": Vector3(0.20, 0.013, 0.28),
	"paper": Vector3(0.157, 0.003, 0.217),
}


## How his fingers are round it, and how it lies in that palm then (HoldHand):
## z along the fingers, y out of the palm.
func _grip(what: String, how: String, s := "r", turned := false) -> Array:
	var size: Vector3 = SIZE.get(what, SIZE.book)
	var q := -1.0 if s == "l" else 1.0
	var shape := "under"
	var x := Transform3D(Basis(Vector3.UP, PI) if turned else Basis.IDENTITY, Vector3.ZERO)
	match how:
		"side":
			shape = "hang"
			if what == "lunch":        # (by its string)
				return ["", 0.0, x * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, VetAboardThings.LOOP + 0.028)), 0.85]
		"hug":                         # (upright against him, his hand across it)
			shape = "flat"
			x.origin = Vector3(0.012 * q, HoldHand.SKIN + size.y * 0.5, 0.040)
			x.basis = Basis(Vector3.UP, -PI / 2.0 * q)
			return [shape, 0.0, x, 0.0]
	if what == "bar":
		return ["", 0.0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.03)), 0.42]
	if what == "lunch":
		shape = "beside"
	x.origin = HoldHand.lies(shape, size, s)
	if what == "paper":                # (one sheet hides no fingers in it: it lies on them, further out, sloped as they are)
		x.origin += Vector3(0, 0.018, 0.036)
		return [shape, 0.018, Transform3D(Basis(Vector3.RIGHT, -0.13) * x.basis, x.origin), 0.0]
	if what == "permits":
		x.origin.z -= 0.03
	return [shape, size.y, x, 0.0]


## ... and there it goes, in so many seconds.
func _lay(id: String, n: Node3D, what: String, how: String, takes := 0.0, s := "r") -> void:
	var h := hands(id)
	var g := _grip(what, how, s, _round.get(n, false))
	h.keep(n, s, g[2], takes)
	h.grips(s, g[0], g[1])
	if float(g[3]) > 0.0:
		h.closed[s] = g[3]
	else:
		h.closed.erase(s)
	var loop := n.get_node_or_null("Loop") as Node3D
	if loop != null:
		loop.visible = how == "side"


## Where his chest is, in his own frame: what he holds against himself goes
## up and down with it.
static func chest(m: LiveMan) -> Vector3:
	return m.rig.global_transform.affine_inverse() * m.man.bone_pos("chest")


## The same with the way his chest is turned: when he turns round his feet and
## his chest don't turn as one, and what he holds before himself goes with his
## chest, or it would pass through his body.
static func front(m: LiveMan, across := 0.6) -> Transform3D:
	var c := chest(m)
	var f := m.rig.global_basis.orthonormalized().inverse() * m.man.chest_faces()
	var yaw := atan2(f.x, f.z) if Vector2(f.x, f.z).length() > 0.3 else 0.0
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x * across, c.y, c.z))


## A place for a hand, as seen from his chest.
static func _before(m: LiveMan, at: Vector3, fingers: Vector3, palm: Vector3, shut := 0.0) -> Array:
	var x := front(m)
	return [x * at, x.basis * fingers, x.basis * palm, shut]


func holds(id: String, how: String) -> void:
	var m := man(id)
	var h := hands(id)
	if not things.has(id):
		return
	var what: String = things[id][0]
	var n: Node3D = things[id][1]
	var was: String = _how.get(id, "")
	_how[id] = how
	if _fold.has(n):
		_fold[n][1] = 1.0 if how == "read" else 0.0
	if was == "read" and how != "read":
		_round[n] = true          # (he had it the right way up for himself)
		h.free_up("l")
		h.grips("l")
	if how == "read":
		_read(m, h, n)
		return
	_lay(id, n, what, how, 0.7 if was != "" else 0.0)
	match how:
		"hug":
			h.to("r", "hug", func(): return _before(m, HUG[0], HUG[1], HUG[2]), 0.75, HUG_ELBOW)
		"side":
			_at_side(m, h, "r", what)
		_ when sits(m):
			# (over his right knee, clear of what may lie on them)
			h.to("r", "lap", func(): return [chest(m) * Vector3(0.5, 1, 1) + Vector3(-0.245, 0.13, 0.20), Vector3(0.42, 0.10, 0.90), Vector3(0.75, 0.65, -0.1), 0.0], 0.8, Vector3(0.55, -1.0, -0.35))
		_:
			var bow := _bow(-1.0) if was == "side" else _cover.bind(n)
			h.to("r", "low", func(): return _before(m, LOW[0] + bow.call(), LOW[1], LOW[2]), 0.7, LOW_ELBOW)


## A cover that opens or shuts comes up towards him: the book is a little
## further out as long as it does.
func _cover(n: Node3D) -> Vector3:
	return Vector3(0, 0, 0.10) * sin(PI * smoothstep(0.0, 1.0, float(_fold[n][0]))) if _fold.has(n) else Vector3.ZERO


## Between his side and his front a hand with something in it goes round his
## hip, not through it: how far out of the straight way it is by now.
func _bow(q: float, takes := 0.7) -> Callable:
	var began := t
	return func() -> Vector3:
		var u := clampf((t - began) / takes, 0.0, 1.0)
		return Vector3(q * 0.17, 0.02, 0.10) * sin(PI * TrooperRig.ease(u))


## Down beside him, clear of his leg: while he walks that arm swings with his
## steps. From the one to the other it's clear of it too.
func _at_side(m: LiveMan, h: ShipHands, s: String, what: String) -> void:
	if h.does(s) == "side":
		return
	var q := -1.0 if s == "r" else 1.0
	var thick: float = HoldHand.SKIN + (SIZE.get(what, SIZE.book) as Vector3).y + 0.022
	var bow := _bow(q, 0.6)
	var swing := {"by": 1.0 if m.speed > 0.25 else 0.0, "at": t}
	h.to(s, "side", func() -> Array:
		swing.by = move_toward(swing.by, 1.0 if m.speed > 0.25 else 0.0, maxf(t - float(swing.at), 0.0) / 0.6)
		swing.at = t
		var x := m.rig.global_transform.affine_inverse()
		var at := Vector3(chest(m).x * 0.7 + q * 0.255, 0.80, 0.055)
		var fingers := Vector3(-q * 0.03, -0.97, 0.20)
		var e := TrooperRig.ease(swing.by)
		if e > 0.0:
			var way := x.basis.orthonormalized() * (m.man.bone_pos(s + "_hand") - m.man.bone_pos(s + "_fore")).normalized()
			at = at.lerp(x * h.palm(s).origin, e)
			fingers = fingers.lerp(Vector3(-q * 0.03, minf(way.y, -0.5), way.z), e)
		# (its lower end is by his knee)
		var hip := x * m.man.bone_pos(s + "_thigh")
		var knee := x * m.man.bone_pos(s + "_calf")
		var least := maxf(q * hip.x, q * hip.lerp(knee, 0.7).x) + LEG + thick
		at.x = q * maxf(q * at.x, least)
		at += bow.call()
		return [at, fingers, Vector3(-q, 0.02, 0.0), 0.0], 0.6, Vector3(0.18, -0.2, -1.0))


## Open before him, a hand under each side.
func _read(m: LiveMan, h: ShipHands, n: Node3D) -> void:
	var at := func() -> Transform3D:
		var x := front(m)
		return m.rig.global_transform * Transform3D(x.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.62), x * (Vector3(0, 0.02, 0.33) + _cover(n)))
	# (the hinge is the middle of an open book, the back of it is on his palms)
	var shift := Transform3D(Basis.IDENTITY, Vector3(VetAboardThings.WIDE / 2.0, 0, 0))
	h.keep(n, func() -> Transform3D: return (at.call() as Transform3D) * shift, Transform3D.IDENTITY, 0.75)
	h.closed.erase("r")
	var me := func() -> Transform3D: return m.rig.global_transform.affine_inverse() * (at.call() as Transform3D)
	for s in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		h.grips(side, "under", 0.017)
		h.to(side, "read", func():
			var x: Transform3D = me.call()
			return [x * Vector3(-s * 0.112, -0.026, 0.050), x.basis * Vector3(s * 0.10, -0.10, -0.99), x.basis * Vector3(s * 0.17, 0.98, -0.10), 0.0], 0.75, Vector3(0.40, -1.0, -0.30))


## The handbook out from behind his back.
func _draw(id: String) -> void:
	var m := man(id)
	var h := hands(id)
	h.to("r", "back", func(): return [Vector3(-0.27, 1.0, -0.10), Vector3(0.25, -0.75, -0.6), Vector3(0.55, 0.0, 0.8), 0.5], 0.55, Vector3(1.0, -0.1, -0.6))
	h.turn = -7.0
	await wait(0.62)
	var n := _has(id, "book")
	n.visible = true
	await wait(0.08)
	h.turn = 0.0
	h.to("r", "round", func(): return [Vector3(-0.42, 1.03, 0.16), Vector3(0.2, -0.2, 0.95), Vector3(0.75, 0.6, 0.0), 0.5], 0.42, Vector3(1.0, -0.7, -0.5))
	await wait(0.36)
	holds(id, "low")
	if m.look == null:
		m.hears(n.global_position, 0.1)
	place.done.emit("book")


# ---------------------------------------------------------------- from one to the other

## His right hand is wanted: what's in it goes over into his left, before him,
## and down at that side.
func _other_hand(id: String) -> void:
	if not things.has(id):
		return
	var m := man(id)
	var h := hands(id)
	var what: String = things[id][0]
	var n: Node3D = things[id][1]
	if _how.get(id, "") == "read":
		h.free_up("l")
		h.grips("l")
	if spare.has(id) and is_instance_valid(spare[id][1]):
		(spare[id][1] as Node3D).queue_free()
	if _how.get(id, "") != "low":
		holds(id, "low")
	var mirror := Vector3(-1, 1, 1)
	h.grips("l", "under", (SIZE.get(what, SIZE.book) as Vector3).y)
	# (his left comes in under the other end of it)
	h.to("l", "over", func(): return _before(m, LOW[0] * mirror + Vector3(-0.02, -0.004, 0.02), Vector3(-0.72, 0.02, 0.70), LOW[2] * mirror), 0.6, LOW_ELBOW)
	await wait(0.62)
	if not is_instance_valid(n) or not things.has(id) or things[id][1] != n:
		return
	things.erase(id)
	_how.erase(id)
	_lay(id, n, what, "low", 0.4, "l")
	h.grips("r")
	h.free_up("r")
	await wait(0.34)
	if not is_instance_valid(n):
		return
	spare[id] = [what, n, true]
	_lay(id, n, what, "side", 0.6, "l")
	_at_side(m, h, "l", what)


## Till he has turned round to that man. An arm that sets off for where he will
## be looking goes through himself.
func _turned(m: LiveMan, to: Callable, least := 0.5) -> void:
	var till := t + 2.5
	while t < till and is_instance_valid(m.rig):
		var d: Vector3 = (to.call() as Vector3) - m.rig.global_position
		var off := Vector2(d.x, d.z).angle_to(Vector2(m.rig.global_basis.z.x, m.rig.global_basis.z.z))
		if absf(off) < least or d.length() < 0.05:
			return
		await ticked


## Between them, at the height of their belts. Each has it by his own end, his
## right hand beside the other's: nothing turns or slides when one lets go.
func _give(from: String, by: String) -> void:
	var a := man(from)
	var b := man(by)
	if a != null and b != null and a.held == "bag" and a.thing != null and sits(b):
		await _bag_back(a, b)
		place.done.emit("give")
		return
	if a == null or b == null or not things.has(from):
		place.done.emit("give")
		return
	var what: String = things[from][0]
	var n: Node3D = things[from][1]
	if things.has(by):
		await _other_hand(by)
	if _how.get(from, "") != "low":
		holds(from, "low")
		await wait(0.75 if _fold.has(n) else 0.4)
	await _turned(a, func(): return b.rig.global_position)
	if not sits(b):
		await _turned(b, func(): return a.rig.global_position)
	if not is_instance_valid(n):
		return
	var ha := ShipHands.of(a)
	var hb := ShipHands.of(b)
	var way := func() -> Vector3:
		var d := b.rig.global_position - a.rig.global_position
		return Vector3(d.x, 0, d.z).normalized()
	# the middle of the thing, and from there his palm: x to his left, y up, z towards the other man
	var middle := func() -> Vector3:
		var p := a.rig.global_position.lerp(b.rig.global_position, 0.5) - (way.call() as Vector3) * 0.02
		# (to somebody who sits it's lower, and nearer to him: he doesn't get up for it)
		if sits(b):
			var c := b.rig.global_transform * Vector3(-0.10, 0, 0.54)
			return Vector3(c.x, b.man.bone_pos("chest").y + 0.22, c.z)
		return Vector3(p.x, (a.rig.global_position.y + b.rig.global_position.y) * 0.5 + 1.10, p.z)
	var la: Transform3D = _grip(what, "low", "r", _round.get(n, false))[2]
	var lb := Vector3(maxf(la.origin.x, 0.078 - la.origin.x), la.origin.y, la.origin.z)
	var palm := func(m: LiveMan, lies: Vector3) -> Array:
		var z: Vector3 = (way.call() as Vector3) * (1.0 if m == a else -1.0)
		var x := Basis(Vector3.UP.cross(z), Vector3.UP, z)
		var me := m.rig.global_transform.affine_inverse()
		var mine := m.rig.global_basis.orthonormalized().inverse()
		return [me * ((middle.call() as Vector3) - x * lies), mine * z, mine * Vector3.UP, 0.0]
	_loose(b, true)
	a.hears(b.eyes(), 0.0)
	ha.to("r", "give", func(): return palm.call(a, la.origin), 0.75, Vector3(0.7, -1.0, -0.2))
	ha.lean = 20.0 if sits(b) else 3.0
	await wait(0.5)
	b.hears(n.global_position, 0.0)
	hb.grips("r", "flat")
	hb.to("r", "take", func(): return palm.call(b, lb + Vector3.UP * 0.004), 0.7, Vector3(0.7, -1.0, -0.2))
	hb.lean = 3.0
	await wait(0.62)
	if not is_instance_valid(n):
		return
	var g := _grip(what, "low")
	hb.grips("r", g[0], g[1])
	await wait(0.26)
	if not is_instance_valid(n):
		return
	ha.drop(n)
	things.erase(from)
	_how.erase(from)
	things[by] = [what, n]
	_how[by] = "low"
	_round[n] = not _round.get(n, false)
	_lay(by, n, what, "low", 0.35)
	ha.grips("r")
	_loose(a, false)
	_loose(b, true)
	Sfx.play_at("job_cloth", n, -14.0)
	await wait(0.22)
	ha.free_up("r")
	ha.lean = 0.0
	await wait(0.18)
	hb.lean = 0.0
	if _how.get(by, "") == "low":
		holds(by, "low")
	b.hears(a.eyes(), 0.5)
	place.done.emit("give")


## The kit bag he carries, onto the knees of somebody who sits (50_home.txt).
func _bag_back(a: LiveMan, b: LiveMan) -> void:
	var ha := ShipHands.of(a)
	var hb := ShipHands.of(b)
	var bag := LiveThings.make("bag")
	place.add_child(bag)
	bag.global_transform = a.thing.global_transform
	LiveStage.show_up(bag)
	a.carry("off")
	ha.fist("r")
	var from := bag.global_transform
	var on := {"u": 0.0}
	var knees := func() -> Transform3D: return b.rig.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 0.975, 0.33))
	# (up over his knees, then down on them)
	var way := func() -> Transform3D:
		var x := from.interpolate_with(knees.call(), on.u)
		x.origin.y += 0.16 * sin(PI * minf(1.0, float(on.u) * 1.06))
		return x
	ha.keep(bag, way)
	ha.to("r", "bag", func():
		var x := a.rig.global_transform.affine_inverse() * (way.call() as Transform3D)
		return [x.origin, Vector3(0.1, -0.55, 0.8), Vector3(0.95, 0.0, 0.1), 1.0], 0.25, Vector3(0.6, -0.7, -0.6))
	ha.lean = 20.0
	a.hears(b.eyes(), 0.0)
	_go(1.35, func(u: float): on.u = u)
	await wait(0.55)
	b.hears(bag.global_position, 0.0)
	for s in [1.0, -1.0]:
		hb.to("l" if s > 0.0 else "r", "bag", func():
			var x := b.rig.global_transform.affine_inverse() * (way.call() as Transform3D)
			return [x * Vector3(0.165 * s, -0.13, 0.0), Vector3(-0.1 * s, -0.25, 0.95), Vector3(-s, 0.0, 0.0), 0.2], 0.75, Vector3(0.9, -0.6, -0.3))
	await wait(0.95)
	Sfx.play_from("job_cloth", place, bag.global_position, -6.0, 0.1, 1.5)
	hb.keep(bag, way)
	ha.drop(bag)
	ha.closed.erase("r")
	ha.free_up("r")
	ha.lean = 0.0
	await wait(0.3)
	b.hears(a.eyes(), 0.5)


# ---------------------------------------------------------------- his arm

## At a thing, as you show somebody: not quite straight, one finger ahead.
func _point(id: String, at: String, secs: float) -> void:
	var m := man(id)
	var h := hands(id)
	var goal := stage.spot(at).origin
	var other := stage.men.has(stage.key(at)) and not place.marks.has(at)
	if other:
		goal = (stage.men[stage.key(at)] as LiveMan).eyes() - Vector3.UP * 0.4
	var to_him := m.rig.global_transform.affine_inverse() * goal
	var s := "l" if to_him.x > 0.12 or things.has(id) and to_him.x > -0.5 else "r"
	h.to(s, "point", func() -> Array:
		var g := m.rig.global_transform.affine_inverse() * goal
		var sh := Vector3(0.18 if s == "l" else -0.18, 1.42, 0.02)
		var way := (g - sh).normalized()
		way.y = clampf(way.y, -0.62, 0.35)
		way.z = maxf(way.z, 0.12)
		way = way.normalized()
		return [sh + way * 0.545, way, Vector3(-0.35 if s == "l" else 0.35, -0.9, 0.05), 0.24], 0.75, Vector3(0.9, -0.6, -0.3))
	m.look = goal
	await wait(secs)
	if h.does(s) == "point":
		h.free_up(s)
		if s == "r" and things.has(id):       # (what he pointed with goes back where he had it)
			holds(id, _how.get(id, "low"))
	if m.look is Vector3 and (m.look as Vector3) == goal:
		m.look = null


func _shoulder(id: String, on: String) -> void:
	var m := man(id)
	var h := hands(id)
	if on == "off" or on == "":
		h.free_up("r")
		h.lean = 0.0
		h.turn = 0.0
		return
	var o := man(on)
	await _turned(m, func(): return o.rig.global_position)
	h.lean = 6.0
	h.turn = 10.0
	h.to("r", "shoulder", func() -> Array:
		# (the one across from him: his left)
		var p := o.man.bone_pos("l_upper") + Vector3.UP * 0.095 + o.rig.global_basis.x.normalized() * 0.045
		var x := m.rig.global_transform.affine_inverse()
		var way := (o.rig.global_position - m.rig.global_position).normalized()
		return [x * (p - way * 0.03), x.basis.orthonormalized() * (way + Vector3.UP * 0.12), Vector3(0.10, -1.0, 0.05), 0.30], 0.75, Vector3(0.9, -0.8, -0.1))


## Odom's hand goes out to the switch on the set beside him, and stays there
## until you've agreed.
func _switch(id: String, on: bool) -> void:
	var o := man(id).rig.get_node_or_null("ShipOdom") as ShipOdom
	if o != null:
		o.reach(on, place.get("switch_at"))


# ---------------------------------------------------------------- things he puts down

## A smooth way from here to there in `secs`, a frame at a time.
func _go(secs: float, step: Callable) -> void:
	var from := t
	while t < from + secs:
		step.call(TrooperRig.ease((t - from) / secs))
		await ticked
	step.call(1.0)


## Two trays in his arms: he takes the lower one on his left hand alone, and
## the upper one goes up onto the bunk before him with his right (night.txt).
func _shelve(id: String) -> void:
	var m := man(id)
	var h := hands(id)
	var home: Node3D
	for n: Node3D in place.get_tree().get_nodes_in_group(EmptyBeds.GROUP):
		if n.name == "LeftTray" and place.is_ancestor_of(n):
			home = n
	if m.held != "trays" or m.thing == null or home == null:
		place.cue("things", ["tray", "on"])
		place.done.emit("shelve")
		return
	var inv := func() -> Transform3D: return m.rig.global_transform.affine_inverse()
	var top := Node3D.new()
	place.add_child(top)
	MessHall._meal(top, Vector3.ZERO, 0.0, 0.8)
	var was: Transform3D = (m.thing.get_node("Top") as Node3D).global_transform
	# (it's the same one: only his other hand comes and goes)
	var low := m.thing.global_transform
	m.carry("tray")
	m.thing.global_transform = low
	var under := func() -> Transform3D: return m.thing.global_transform if m.thing != null else m.rig.global_transform
	var on := {"at": was, "rests": 0.0, "stays": true}
	var rides := (under.call() as Transform3D).affine_inverse() * was
	h.keep(top, func() -> Transform3D: return (under.call() as Transform3D) * rides if on.stays else on.at)
	LiveStage.show_up(top)
	m.look = home.global_position
	h.to("l", "one", func():
		var x: Transform3D = (inv.call() as Transform3D) * (under.call() as Transform3D)
		return [x * Vector3(0.055, -0.020, -0.01), x.basis * Vector3(-0.55, 0.02, 0.83), x.basis * Vector3(-0.1, 1.0, 0.05), -0.36], 0.55, Vector3(0.9, -0.7, -0.2))
	await wait(0.2)
	h.to("r", "top", func():
		# (a dinner's far side is its tray's near one)
		var x: Transform3D = (inv.call() as Transform3D) * ((under.call() as Transform3D) * rides if on.stays else on.at) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		# from under its side to under its near rim: nothing of his hand is between it and the bed
		var a := CrewHands.on_tray(x, -1.0)
		var b := [x * Vector3(-0.135, -0.022, -0.168), x.basis * Vector3(0.10, 0.10, 0.99), x.basis * Vector3(0.12, 0.98, -0.12), -0.15, 0.5]
		var k: float = on.rests
		return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), k), (a[2] as Vector3).normalized().slerp((b[2] as Vector3).normalized(), k), lerpf(a[3], b[3], k), lerpf(a[4], b[4], k)], 0.5, Vector3(1.0, -0.55, -0.3))
	await wait(0.62)
	was = (under.call() as Transform3D) * rides
	var to := home.global_transform.orthonormalized()
	if was.basis.x.dot(to.basis.x) < 0.0:
		to.basis = to.basis * Basis(Vector3.UP, PI)
	on.at = was
	on.stays = false
	h.lean = 13.0
	# Up before the bunk till it's over the edge of the mattress, and only then
	# in over it: straight there his hand would go through the bunk.
	var bunk := (home.get_parent() as Node3D).global_transform.orthonormalized()      # its front to z+
	var lies := bunk.affine_inverse() * to.origin
	var way := Curve3D.new()
	way.bake_interval = 0.02
	for e in [[bunk.affine_inverse() * was.origin, Vector3.ZERO, Vector3(0.0, 0.14, 0.12)],
			[Vector3(lies.x, lies.y + 0.05, lies.z + 0.40), Vector3(0.0, -0.22, 0.02), Vector3(0.0, 0.06, -0.06)],
			[lies, Vector3(0.0, 0.055, 0.14), Vector3.ZERO]]:
		way.add_point(e[0], e[1], e[2])
	var far := way.get_baked_length()
	await _go(1.9, func(u: float):
		on.at = Transform3D(was.basis.slerp(to.basis, smoothstep(0.0, 0.7, u)), bunk * way.sample_baked(far * u, true))
		on.rests = smoothstep(0.0, 0.42, u))
	Sfx.play_from("tray", place, to.origin, -14.0, 0.1, 1.0)
	place.cue("things", ["tray", "on"])
	top.visible = false
	await wait(0.15)
	# (his hand back out from under the rim, and down when it's clear of the edge)
	var clear := bunk * Vector3(lies.x + 0.10, lies.y - 0.08, lies.z + 0.46)
	h.to("r", "clear", func(): return [(inv.call() as Transform3D) * clear, Vector3(0.10, 0.25, 0.96), Vector3(0.35, 0.90, -0.2), -0.05, 0.3], 0.4, Vector3(1.0, -0.55, -0.3))
	h.lean = 0.0
	await wait(0.36)
	h.free_up("r")
	await wait(0.18)
	h.free_up("l")
	h.drop(top)
	top.queue_free()
	place.done.emit("shelve")


## His bag down on his bunk, both hands to his helmet, that beside the bag, and
## a bar out of it.
func _settle(id: String, then: String) -> void:
	var m := man(id)
	var h := hands(id)
	var till := t + 12.0
	while t < till and (not m.arrived or m.doing != LiveMan.STAND):
		await ticked
	await wait(0.15)
	var mine := place.global_transform * stage.spot("on_bunk_" + id)     # the middle of the mattress before him, its front to z+
	var side := 1.0 if m.rig.global_basis.x.dot(mine.basis.x) > 0.0 else -1.0
	var inv := func() -> Transform3D: return m.rig.global_transform.affine_inverse()
	# (within his reach, wherever along the bed he stands)
	var along: float = (mine.affine_inverse() * m.rig.global_position).x
	m.look = mine.origin
	if m.held == "bag" and m.thing != null:
		var bag := LiveThings.make("bag")
		place.add_child(bag)
		bag.global_transform = m.thing.global_transform
		LiveStage.show_up(bag)
		bag.name = "Prop_%s_bag" % id
		m.carry("off")
		h.fist("r")
		var from := bag.global_transform
		var on := {"at": from}
		var to := Transform3D(mine.basis.orthonormalized() * Basis(Vector3.UP, 0.12), mine * Vector3(along - 0.24 * side, 0.335, 0.36))
		h.keep(bag, func() -> Transform3D: return on.at)
		h.to("r", "bag", func():
			var x: Transform3D = (inv.call() as Transform3D) * (on.at as Transform3D)
			return [x.origin, Vector3(0.1, -0.75, 0.6), Vector3(0.95, 0.0, 0.1), 1.0], 0.25, Vector3(0.6, -0.5, -0.8))
		h.lean = 22.0
		h.sink = 0.10
		await _go(1.15, func(u: float):
			on.at = from.interpolate_with(to, u)
			on.at.origin.y += 0.12 * sin(PI * u))
		Sfx.play_from("job_cloth", place, to.origin, -4.0, 0.1, 1.5)
		await wait(0.12)
		h.closed.erase("r")
		h.free_up("r")
		h.drop(bag)
		h.lean = 0.0
		h.sink = 0.0
		if then == "bag":
			m.look = null
			place.done.emit("bag")
			return
		await wait(0.55)
	await _doff(id, Transform3D(m.rig.global_basis.orthonormalized() * Basis(Vector3.UP, 0.3), mine * Vector3(along + 0.13 * side, 0.003, 0.36)))
	if then != "":
		# (a hand into the bag, and out again)
		var deep := mine * Vector3(along - 0.24 * side, 0.22, 0.38)
		m.look = deep
		h.to("r", "in", func(): return [(inv.call() as Transform3D) * deep, Vector3(0.05, -0.6, 0.8), Vector3(0.9, -0.3, -0.2), 0.35], 0.6, Vector3(0.6, -0.5, -0.8))
		h.lean = 20.0
		h.sink = 0.08
		await wait(0.85)
		Sfx.play_from("job_cloth", place, deep, -8.0, 0.1, 1.2)
		_has(id, then)
		holds(id, "low")
		h._jobs["r"][2] = 0.95      # (no hurry with it)
		h.lean = 0.0
		h.sink = 0.0
		await wait(0.8)
	m.look = null
	place.done.emit("settle")


## His helmet off with both hands, over his head and down to where it stays.
func _doff(id: String, to: Transform3D) -> void:
	var m := man(id)
	var h := hands(id)
	var hat := m.man.take_off("helmet")
	if hat == null or not m.hat:
		if hat != null:
			hat.free()
		return
	place.add_child(hat)
	hat.visible = false
	hat.name = "Prop_%s_hat" % id
	RoomDressing._set_layer(hat, RoomDressing.ANNEX_LAYER)
	var on := {"off": 0.0, "from": Transform3D.IDENTITY, "to": -1.0, "seen": Transform3D.IDENTITY}
	# (out of his way first, then up: the rim of it passes his nose and his ears)
	var now := func() -> Transform3D:
		if on.to < 0.0:
			var up := m.rig.global_basis.orthonormalized() * Vector3(0, 0.235 * float(on.off), 0.075 * float(on.off) * float(on.off))
			on.seen = m.man.worn_at(hat, "helmet").translated(up)
			return on.seen
		# (down before him, and only then in under the bunk above)
		var x := (on.from as Transform3D).orthonormalized().interpolate_with(to, on.to)
		var way := (on.from as Transform3D).origin.lerp(to.origin, 0.32 * smoothstep(0.0, 0.35, on.to) + 0.68 * smoothstep(0.45, 1.0, on.to))
		x.origin = Vector3(way.x, x.origin.y + 0.05 * sin(PI * float(on.to)), way.z)
		return x
	h.keep(hat, now)
	var size: Vector3 = hat.get_meta("size")
	var by := func(side: float) -> Array:
		var x := m.rig.global_transform.affine_inverse() * (now.call() as Transform3D)
		var low := clampf(on.to, 0.0, 1.0)      # (his fingers go down with it)
		var fingers := Vector3(-0.12 * side, 0.98, 0.05).lerp(Vector3(-0.12 * side, -0.35, 0.92), smoothstep(0.0, 0.7, low))
		return [x * Vector3(size.x * 0.47 * side, size.y * 0.36, 0.02), fingers, x.basis.orthonormalized() * Vector3(-side, 0, 0), 0.12]
	for side in [1.0, -1.0]:
		h.to("l" if side > 0.0 else "r", "hat", by.bind(side), 0.62, HAT_ELBOW)
	h.head = Vector2(0.0, 9.0)
	await wait(0.72)
	Sfx.play_from("helmet_off" if Sfx.has("helmet_off") else "job_cloth", place, m.eyes(), -6.0, 0.1, 1.5)
	hat.visible = true
	m.man.wear(false)
	m.hat = false
	await _go(0.62, func(u: float): on.off = u)
	h.head = Vector2.ZERO
	for side in [1.0, -1.0]:
		h.to("l" if side > 0.0 else "r", "low", by.bind(side), 0.8, Vector3(0.75, -0.85, -0.05))
	on.from = on.seen      # (as he was last drawn: out here his bones are his clip's)
	on.to = 0.0
	h.lean = 24.0
	h.sink = 0.12
	m.look = to.origin
	await _go(1.45, func(u: float): on.to = u)
	Sfx.play_from("tray", place, to.origin, -22.0, 0.1, 1.0)
	await wait(0.1)
	h.free_up()
	h.drop(hat)
	h.lean = 0.0
	h.sink = 0.0
	await wait(0.45)


## Up to his mouth with it, a bite, and down again.
func _nibble(id: String) -> void:
	var m := man(id)
	var h := hands(id)
	if not things.has(id):
		return
	var how: String = _how.get(id, "low")
	h.to("r", "eat", func() -> Array:
		var lips := m.rig.global_transform.affine_inverse() * (m.man.bone_moved("head") * CrewMeal.MOUTH)
		return [lips + Vector3(-0.055, -0.045, 0.045), Vector3(0.72, 0.42, -0.35), Vector3(0.35, 0.25, -0.9), 0.5], 0.8, Vector3(0.75, -0.9, 0.1))
	h.head = Vector2(0.0, 6.0)
	await wait(1.25)
	h.head = Vector2.ZERO
	holds(id, how)
	place.done.emit("nibble")


# ---------------------------------------------------------------- the box of papers

## How far down and over he is with a box in his hands that stands `high` over his
## boots: his arms reach it. On the floor that is a deep squat.
func _stoop(h: ShipHands, high: float, over := 0.0) -> void:
	var low := maxf(0.0, 1.02 - high)
	var deep := maxf(0.0, low - 0.5)
	h.sink = clampf(low * 0.42 + deep * 0.16, 0.0, 0.5)
	var bends := low * 48.0 + deep * 40.0
	h.lean = clampf(bends + over, 0.0, maxf(36.0, minf(bends, 66.0)))


## Down to it with bent knees, a hand on each side, and up. From then on it's
## [carry ID box].
func _lift(id: String) -> void:
	var m := man(id)
	var h := hands(id)
	var box := place.get_node_or_null("Prop_box") as Node3D
	if box == null:
		m.carry("box")
		place.done.emit("pick")
		return
	var foot := m.rig.global_position.y
	var low := maxf(0.0, 1.02 - (box.global_position.y - foot))
	_hold_box(m, h, box, 0.8)
	_stoop(h, box.global_position.y - foot)
	m.look = box.global_position
	await wait(1.1)
	# up: along a bow, towards where he carries it, and out before his knees
	# while they are bent
	var from := box.global_transform
	var out := 0.15 * clampf(low * 1.4, 0.0, 1.0)
	var u := 0.0
	Sfx.play_at("job_cloth", box, -8.0)
	while u < 1.0:
		var e := TrooperRig.ease(u)
		# (before his chest where it is as he straightens, as he carries it)
		var c := m.rig.global_transform.affine_inverse() * h.trunk if h.trunk != Vector3.INF else chest(m)
		var there := m.rig.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.1), LiveMan.box_at(m.man, m.rig.global_transform, c))
		var q := 1.0 if (m.rig.global_basis.x.dot(from.basis.x) > 0.0) else -1.0
		var way := Transform3D(from.basis * Basis(Vector3.UP, 0.0 if q > 0.0 else PI), from.origin)
		var x := way.interpolate_with(there, e)
		x.origin += (Vector3.UP * 0.05 + m.rig.global_basis.z.normalized() * out) * sin(PI * e)
		box.global_transform = x
		_stoop(h, lerpf(x.origin.y - foot, 1.02, e))
		u += (await ticked) / 1.2
	m.look = null
	m.carry("box")
	# (his own hands have it now: the same place, the same grip)
	m._hand = m.rig.global_transform.affine_inverse() * box.global_position
	m.thing.global_transform = box.global_transform
	box.name = "gone"
	box.visible = false
	box.queue_free()
	for s in ["l", "r"]:
		m._arms._hands[s].k = 1.0
	h.sink = 0.0
	h.lean = 0.0
	h.free_up()
	while absf(h._sink) > 0.003:      # (up on his feet again before he goes anywhere)
		await ticked
	place.done.emit("pick")


## A hand on each side of it, by its near half: that's as far as his arms go. The
## lower it is, the more his fingers point down. `by`: nearer still, metres.
func _hold_box(m: LiveMan, h: ShipHands, box: Node3D, takes: float, by := {"by": 0.0}) -> void:
	var grip: Vector2 = LiveThings.GRIP.box
	for s in [1.0, -1.0]:
		h.to("l" if s > 0.0 else "r", "box", func() -> Array:
			var x := m.rig.global_transform.affine_inverse() * box.global_transform
			# (whichever way round it stands: his left hand on his left side)
			var along := x.basis.x.normalized() * (1.0 if x.basis.x.x > 0.0 else -1.0)
			var ahead := along.cross(Vector3.UP)
			if absf(along.x) < 0.5:
				along = Vector3.RIGHT
				ahead = Vector3.BACK
			var down := smoothstep(0.7, 0.1, x.origin.y)
			return [x.origin + along * s * grip.x + x.basis.y * (grip.y + 0.07 * down) - ahead * (0.05 + 0.05 * down + float(by.by)), ahead * lerpf(0.95, 0.72, down) - along * s * 0.12 + Vector3.DOWN * lerpf(0.12, 0.68, down), -along * s + Vector3.UP * 0.12, 0.35], takes, Vector3(0.8, -0.75, -0.35))


func _lower(id: String, at: String) -> void:
	var m := man(id)
	if m.held != "box" or m.thing == null:
		place.done.emit("lower")
		return
	var box := LiveThings.make("box")
	box.name = "Prop_box"
	await set_down(m, box, place.global_transform * stage.spot(at))
	place.done.emit("lower")


## What he has in his arms, down there: with bent knees, a hand under each side
## until it stands. `box` takes the place of what he carried.
func set_down(m: LiveMan, box: Node3D, to: Transform3D) -> void:
	var h := ShipHands.of(m)
	var from := m.thing.global_transform
	place.add_child(box)
	LiveStage.show_up(box)
	box.global_transform = from
	var grip: Vector2 = LiveThings.GRIP.box
	var near := {"by": 0.0}
	h.takes_over()
	_hold_box(m, h, box, 0.05, near)
	await wait(0.08)
	m.carry("off")
	if m.rig.global_basis.x.dot(to.basis.x) < 0.0:
		to.basis = to.basis * Basis(Vector3.UP, PI)
	var foot := m.rig.global_position.y
	var low := maxf(0.0, 1.02 - (to.origin.y - foot))
	# (over, if it isn't right in front of him, and his hands at its near end)
	var far := maxf(0.0, Vector2(to.origin.x - m.rig.global_position.x, to.origin.z - m.rig.global_position.z).length() - 0.42)
	var out := 0.15 * clampf(low * 1.4, 0.0, 1.0)
	m.look = to.origin
	var u := 0.0
	while u < 1.0:
		var e := TrooperRig.ease(u)
		near.by = minf(far * 0.27, 0.1) * 0.5 * e
		var x := from.interpolate_with(to, e)
		x.origin += (Vector3.UP * 0.05 + m.rig.global_basis.z.normalized() * out) * sin(PI * u)
		box.global_transform = x
		# (he goes down before it does)
		_stoop(h, lerpf(1.02, to.origin.y - foot, TrooperRig.ease(u + 0.3)), far * 62.0 * TrooperRig.ease(u + 0.3))
		u += (await ticked) / 1.2
	box.global_transform = to
	Sfx.play_at("ramp_thud", box, -22.0)
	# his hands come out from under it, to the sides and towards him, and only then up
	for s in [1.0, -1.0]:
		h.to("l" if s > 0.0 else "r", "off", func() -> Array:
			var x := m.rig.global_transform.affine_inverse() * box.global_transform
			return [x * Vector3(s * (grip.x + 0.11), grip.y + 0.05, -0.19), x.basis * Vector3(-0.05 * s, -0.1, 0.95), x.basis * Vector3(-s, 0.12, 0), 0.2], 0.3, Vector3(0.9, -0.7, -0.3))
	await wait(0.2)
	h.sink = 0.0
	h.lean = 0.0
	await wait(0.2)
	h.free_up()
	m.look = null
