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
##   [do switch ID on|off]     his hand goes out to the switch by him, and comes back
##   [do free ID]              his hands are his own again
##   [do dinner|letter|form|margin|halve|clean ID ...]   what he does sat down: ShipSat

const HUG := [Vector3(-0.04, -0.01, 0.225), Vector3(0.90, 0.20, 0.30), Vector3(0.30, 0.05, -0.95), 0.45]      # from his chest: point, fingers, palm, how shut
const HUG_ELBOW := Vector3(0.5, -1.0, -0.1)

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
	ha.lean = 3.0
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
