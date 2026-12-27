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
##   [do free ID]              his hands are his own again
##   [do dinner|letter|form|margin|halve|clean ID ...]   what he does sat down: ShipSat

const HUG := [Vector3(-0.04, -0.01, 0.225), Vector3(0.90, 0.20, 0.30), Vector3(0.30, 0.05, -0.95), 0.45]      # from his chest: point, fingers, palm, how shut
const HUG_ELBOW := Vector3(0.5, -1.0, -0.1)

const HAT_ELBOW := Vector3(0.62, -0.9, 0.3)      # both hands at his helmet: elbows down and ahead
const SEATED := ["sitting_idle", "life/sit_down"]

signal ticked(delta: float)

var place: LivePlace
var stage: LiveStage
var t := 0.0
var things := {}                 # man's id -> [what, the node]
var spare := {}                  # what he has in his left hand, besides
var _how := {}                   # man's id -> how he holds it
var _fold := {}                  # book -> [now, wanted]
var _sat := {}                   # man's id -> ShipSat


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
			_at_side(man(id), hands(id))
	for id in _sat.keys():
		if man(id) == null or not is_instance_valid((_sat[id] as ShipSat).m.rig):
			_sat.erase(id)
		else:
			(_sat[id] as ShipSat).tick(delta)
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
	if stage == null or a == "" or man(a) == null:
		return false
	match what:
		"book", "permits", "lunch", "hold":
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
		"free":
			if _sat.has(man(a).id):
				(_sat[man(a).id] as ShipSat).gone()
				_sat.erase(man(a).id)
			hands(a).free_up()
		_:
			return false
	return true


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
	var b := VetAboardThings.handbook()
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
	_loose(man(id), true)
	hands(id).keep(n, "r", lies(what))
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
	n.queue_free()
	things.erase(id)
	_how.erase(id)
	_loose(man(id), false)


func sits(m: LiveMan) -> bool:
	return m.pose in SEATED


## How a thing lies in a palm: z along the fingers, y out of the palm.
static func lies(what: String) -> Transform3D:
	match what:
		"permits":
			return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.016, 0.045))
		"pad", "bar":
			return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.014 if what == "pad" else 0.03, 0.03))
		"lunch":
			return Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.0, 0.036, 0.055))
	return Transform3D(Basis.IDENTITY, Vector3(0.012, VetAboardThings.THICK / 2.0 + 0.008, 0.075))


## Where his chest is, in his own frame: what he holds against himself goes
## up and down with it.
static func chest(m: LiveMan) -> Vector3:
	return m.rig.global_transform.affine_inverse() * m.man.bone_pos("chest")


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
	if how != "read" and was == "read":
		h.free_up("l")
		h.keep(n, "r", lies(what), 0.7)
	match how:
		"hug":
			h.to("r", "hug", func(): return [chest(m) * Vector3(0.6, 1, 1) + HUG[0], HUG[1], HUG[2], HUG[3]], 0.75, HUG_ELBOW)
		"side":
			h.closed["r"] = 0.55
			_at_side(m, h)
		"read":
			_read(m, h, n)
		_ when sits(m):
			# (over his right knee, clear of what may lie on them)
			h.to("r", "lap", func(): return [chest(m) * Vector3(0.5, 1, 1) + Vector3(-0.245, 0.13, 0.20), Vector3(0.42, 0.10, 0.90), Vector3(0.75, 0.65, -0.1), 0.45], 0.8, Vector3(0.55, -1.0, -0.35))
		_:
			h.to("r", "low", func(): return [chest(m) * Vector3(0.5, 1, 1) + Vector3(-0.145, -0.10, 0.30), Vector3(0.30, 0.02, 0.95), Vector3(0.12, 1.0, 0.0), 0.42], 0.6, Vector3(0.45, -1.0, -0.35))


## Down beside him: while he walks that arm swings with his steps.
func _at_side(m: LiveMan, h: ShipHands) -> void:
	if m.speed > 0.25:
		if h.busy("r"):
			h.free_up("r")
	else:
		h.to("r", "side", func(): return [Vector3(chest(m).x * 0.7 - 0.255, 0.80, 0.055), Vector3(0.05, -0.97, 0.22), Vector3(0.97, 0.05, 0.05), 0.55], 0.6, Vector3(0.18, -0.2, -1.0))


## Open before him, a hand under each side.
func _read(m: LiveMan, h: ShipHands, n: Node3D) -> void:
	var at := func() -> Transform3D:
		var c := chest(m)
		return m.rig.global_transform * Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.62), Vector3(c.x * 0.6, c.y + 0.02, c.z + 0.31))
	# (the hinge is the middle of an open book, the back of it is on his palms)
	var shift := Transform3D(Basis.IDENTITY, Vector3(VetAboardThings.WIDE / 2.0, 0, 0))
	h.keep(n, func() -> Transform3D: return (at.call() as Transform3D) * shift, Transform3D.IDENTITY, 0.75)
	var me := func() -> Transform3D: return m.rig.global_transform.affine_inverse() * (at.call() as Transform3D)
	for s in [1.0, -1.0]:
		var side := "l" if s > 0.0 else "r"
		h.to(side, "read", func():
			var x: Transform3D = me.call()
			return [x * Vector3(-s * 0.105, -0.030, 0.045), x.basis * Vector3(s * 0.26, -0.38, -0.90), x.basis * Vector3(s * 0.10, 0.92, -0.38), 0.38, 0.6], 0.75, Vector3(0.40, -1.0, -0.30))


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

## His right hand is wanted: what's in it goes down at his left side.
func _other_hand(id: String) -> void:
	if not things.has(id):
		return
	var h := hands(id)
	var n: Node3D = things[id][1]
	var how := lies(things[id][0])
	if _how.get(id, "") == "read":
		h.free_up("l")
	if spare.has(id) and is_instance_valid(spare[id]):
		(spare[id] as Node3D).queue_free()
	spare[id] = n
	h.keep(n, "l", Transform3D(how.basis, how.origin * Vector3(-1, 1, 1)), 0.55)
	h.closed["l"] = 0.55
	things.erase(id)
	_how.erase(id)


## Between them, at the height of their belts, a little nearer to him who gives.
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
	if _how.get(from, "") == "read":
		holds(from, "low")
		await wait(0.75)
	var ha := ShipHands.of(a)
	var hb := ShipHands.of(b)
	_other_hand(by)
	var way := func() -> Vector3:
		var d := b.rig.global_position - a.rig.global_position
		return Vector3(d.x, 0, d.z).normalized()
	var mid := func() -> Vector3:
		# (each reaches with his right: the middle lies a little to the side)
		var p := a.rig.global_position.lerp(b.rig.global_position, 0.5)
		# (to somebody who sits it's lower, and nearer to him: he doesn't get up for it)
		if sits(b):
			var c := b.rig.global_transform * Vector3(-0.10, 0, 0.54)
			return Vector3(c.x, b.man.bone_pos("chest").y + 0.22, c.z)
		return Vector3(p.x, (a.rig.global_position.y + b.rig.global_position.y) * 0.5 + 1.10, p.z)
	var inside := func(m: LiveMan, v: Vector3) -> Vector3: return m.rig.global_basis.orthonormalized().inverse() * v
	var place_of := func(m: LiveMan, back: float, low: float) -> Array:
		var w: Vector3 = way.call()
		var toward := w if m == a else -w
		var side := toward.cross(Vector3.UP)
		var p: Vector3 = (mid.call() as Vector3) - toward * back - Vector3.UP * low
		return [m.rig.global_transform.affine_inverse() * p, inside.call(m, toward + Vector3.UP * 0.06), inside.call(m, Vector3.UP - side * 0.15), 0.4]
	_loose(b, true)
	a.hears(b.eyes(), 0.0)
	ha.to("r", "give", func(): return place_of.call(a, 0.115, 0.0), 0.75, Vector3(0.7, -1.0, -0.2))
	ha.lean = 20.0 if sits(b) else 3.0
	await wait(0.5)
	b.hears(n.global_position, 0.0)
	hb.to("r", "take", func(): return place_of.call(b, 0.085, 0.006), 0.7, Vector3(0.7, -1.0, -0.2))
	hb.lean = 3.0
	await wait(0.78)
	if not is_instance_valid(n):
		return
	hb.keep(n, "r", lies(what), 0.5)
	ha.drop(n)
	things.erase(from)
	_how.erase(from)
	things[by] = [what, n]
	_loose(a, false)
	_loose(b, true)
	Sfx.play_at("job_cloth", n, -14.0)
	await wait(0.16)
	ha.free_up("r")
	ha.lean = 0.0
	await wait(0.18)
	hb.lean = 0.0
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
	if h._jobs.has(s) and String(h._jobs[s][0]).begins_with("point"):
		h.free_up(s)
	if m.look is Vector3 and (m.look as Vector3) == goal:
		m.look = null


func _shoulder(id: String, on: String) -> void:
	var m := man(id)
	var h := hands(id)
	if on == "off" or on == "":
		h.free_up("r")
		h.lean = 0.0
		return
	var o := man(on)
	h.lean = 2.0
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
	m.carry("tray")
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
		var a := CrewHands.on_tray(x, -1.0)
		var b := [x * Vector3(-0.214, 0.016, -0.07), x.basis * Vector3(0.12, -0.12, 0.98), x.basis * Vector3(0.98, 0.15, 0.05), 0.22, 0.3]
		var k: float = on.rests
		return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).slerp((b[1] as Vector3).normalized(), k), (a[2] as Vector3).slerp((b[2] as Vector3).normalized(), k), lerpf(a[3], b[3], k), lerpf(a[4], b[4], k)], 0.5, Vector3(1.0, -0.55, -0.3))
	await wait(0.62)
	was = (under.call() as Transform3D) * rides
	var to := home.global_transform.orthonormalized()
	if was.basis.x.dot(to.basis.x) < 0.0:
		to.basis = to.basis * Basis(Vector3.UP, PI)
	on.at = was
	on.stays = false
	h.lean = 9.0
	# (up before him first, and then in over the edge of it)
	var over := Transform3D(was.basis.slerp(to.basis, 0.7), was.origin.lerp(to.origin, 0.42))
	over.origin.y = to.origin.y + 0.10
	await _go(1.5, func(u: float):
		var a := was.interpolate_with(over, u)
		var b := over.interpolate_with(to, u)
		on.at = a.interpolate_with(b, u)
		on.rests = smoothstep(0.72, 0.95, u))
	Sfx.play_from("tray", place, to.origin, -14.0, 0.1, 1.0)
	place.cue("things", ["tray", "on"])
	top.visible = false
	await wait(0.22)
	h.free_up("r")
	h.lean = 0.0
	await wait(0.18)
	h.free_up("l")
	h.drop(top)
	top.queue_free()
	place.done.emit("shelve")


## His bag down on his bunk, both hands to his helmet, that beside the bag, and
## a bar out of it (Casper: "when he takes his helmet off theres also no
## animation").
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
		var to := Transform3D(mine.basis.orthonormalized() * Basis(Vector3.UP, 0.12), mine * Vector3(along - 0.24 * side, 0.315, 0.26))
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
	await _doff(id, Transform3D(m.rig.global_basis.orthonormalized() * Basis(Vector3.UP, 0.3), mine * Vector3(along + 0.13 * side, 0.003, 0.27)))
	if then != "":
		# (a hand into the bag, and out again)
		var deep := mine * Vector3(along - 0.24 * side, 0.20, 0.29)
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
		var x := (on.from as Transform3D).orthonormalized().interpolate_with(to, on.to)
		var out := m.rig.global_basis.z.normalized()
		var bow := sin(PI * float(on.to))
		x.origin += out * 0.10 * bow + Vector3.UP * 0.05 * bow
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

## Down to it with bent knees, a hand under each side, and up. From then on it's
## [carry ID box].
func _lift(id: String) -> void:
	var m := man(id)
	var h := hands(id)
	var box := place.get_node_or_null("Prop_box") as Node3D
	if box == null:
		m.carry("box")
		place.done.emit("pick")
		return
	var grip: Vector2 = LiveThings.GRIP.box
	var under := func(s: float) -> Array:
		var x := m.rig.global_transform.affine_inverse() * box.global_transform
		# (whichever way round it stands: his left hand on his left side)
		var q := 1.0 if (x.basis.x.x > 0.0) else -1.0
		var along := x.basis.x.normalized() * q
		var ahead := along.cross(Vector3.UP)
		if absf(along.x) < 0.5:
			along = Vector3.RIGHT
			ahead = Vector3.BACK
		return [x.origin + along * s * grip.x + Vector3.UP * grip.y + ahead * 0.03, ahead * 0.95 - along * s * 0.12 + Vector3.DOWN * 0.12, -along * s + Vector3.UP * 0.12, 0.35]
	var low := maxf(0.0, 1.02 - (box.global_position.y - m.rig.global_position.y))
	h.sink = clampf(low * 0.42, 0.0, 0.34)
	h.lean = clampf(low * 48.0, 0.0, 34.0)
	for s in [1.0, -1.0]:
		h.to("l" if s > 0.0 else "r", "box", under.bind(s), 0.8, Vector3(0.8, -0.75, -0.35))
	m.look = box.global_position
	await wait(1.0)
	# up: along a bow, towards where he carries it
	var from := box.global_transform
	var u := 0.0
	h.sink = 0.0
	h.lean = 0.0
	Sfx.play_at("job_cloth", box, -8.0)
	while u < 1.0:
		var e := TrooperRig.ease(u)
		var c := chest(m)
		var there := m.rig.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(c.x * 0.7, clampf(c.y - 0.30, 0.55, 1.2), c.z + 0.31))
		var q := 1.0 if (m.rig.global_basis.x.dot(from.basis.x) > 0.0) else -1.0
		var way := Transform3D(from.basis * Basis(Vector3.UP, 0.0 if q > 0.0 else PI), from.origin)
		var x := way.interpolate_with(there, e)
		x.origin.y += 0.05 * sin(PI * e)
		box.global_transform = x
		u += (await ticked) / 1.05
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
	h.free_up()
	while absf(h._sink) > 0.003:      # (up on his feet again before he goes anywhere)
		await ticked
	place.done.emit("pick")


func _lower(id: String, at: String) -> void:
	var m := man(id)
	var h := hands(id)
	if m.held != "box" or m.thing == null:
		place.done.emit("lower")
		return
	var box := LiveThings.make("box")
	box.name = "Prop_box"
	var from := m.thing.global_transform
	place.add_child(box)
	LiveStage.show_up(box)
	box.global_transform = from
	var grip: Vector2 = LiveThings.GRIP.box
	for s in [1.0, -1.0]:
		h.to("l" if s > 0.0 else "r", "box", func() -> Array:
			var x := m.rig.global_transform.affine_inverse() * box.global_transform
			return [x * Vector3(s * grip.x, grip.y, 0.03), x.basis * Vector3(-0.12 * s, -0.12, 0.95), x.basis * Vector3(-s, 0.12, 0), 0.35], 0.05, Vector3(0.8, -0.75, -0.35))
	await wait(0.08)
	m.carry("off")
	var to := place.global_transform * stage.spot(at)
	if m.rig.global_basis.x.dot(to.basis.x) < 0.0:
		to.basis = to.basis * Basis(Vector3.UP, PI)
	var low := maxf(0.0, 1.02 - (to.origin.y - m.rig.global_position.y))
	h.sink = clampf(low * 0.42, 0.0, 0.34)
	h.lean = clampf(low * 48.0, 0.0, 34.0)
	m.look = to.origin
	var u := 0.0
	while u < 1.0:
		var x := from.interpolate_with(to, TrooperRig.ease(u))
		x.origin.y += 0.03 * sin(PI * u)
		box.global_transform = x
		u += (await ticked) / 1.05
	box.global_transform = to
	Sfx.play_at("ramp_thud", box, -22.0)
	h.sink = 0.0
	h.lean = 0.0
	await wait(0.12)
	h.free_up()
	m.look = null
	place.done.emit("lower")
