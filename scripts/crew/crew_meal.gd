class_name CrewMeal
extends RefCounted
## One clone's meal in the mess hall (v0.78, the last of the walking clones'
## rooms Casper asked for: "walk around by themselves to different rooms to do
## different things"). At the counter he takes a tray, a bowl and a mug, Stew
## fills the bowl, he carries it to his seat, takes off his pack (Casper:
## "make sure he takes it off if he sits at mess") and his helmet, and eats.
## When he goes it all happens the other way round, and the tray goes in the
## slot at the end of the counter.
##
## CrewWalk takes him from place to place and calls `tick`; CrewBody calls
## `pose` once his clip, his back and his legs are done, for this to put
## everything where it is and his hands on it. All in his own frame: x to his
## left, y up, z ahead.

enum {TAKE, SERVE, CARRY, DROP, DOWN, PACK_OFF, HAT_OFF, EAT, HAT_ON, PACK_ON, UP}

const SECS := {TAKE: 3.4, SERVE: 3.9, DROP: 1.4, DOWN: 0.8, PACK_OFF: 2.7, HAT_OFF: 1.8, HAT_ON: 1.6, PACK_ON: 2.7, UP: 0.85}
const HELD := Vector3(0, 1.03, 0.36)         # a tray in both hands, standing
const HELD_LOW := Vector3(0, 0.84, 0.4)      # and sitting
const TRAY_OUT := MessHall.SIT - MessHall.PLACE     # how far ahead of him it is on the table
const HAT_AT := Vector3(0.36, 0, 0.03)       # his helmet on the table, from his tray
# His right hand with a strap of his pack in it (Casper: "he still bends his
# arm backwards to take his backpack off"): from his chest out over his
# shoulder and down till his arm hangs at his side. It never goes behind him,
# the pack does: it slides down his back and stands on the deck.
const PACK_WAY := [Vector3(-0.15, 0.92, 0.2), Vector3(-0.34, 0.95, 0.24), Vector3(-0.44, 0.72, 0.1), Vector3(-0.4, 0.46, -0.06)]
const PACK_AT := Vector3(-0.34, 0, -0.46)    # and where it stands on the deck
const LONG_AT := Vector3(0, 0, -0.34)         # a rocket launcher lies along the bench, behind him
const BENCH_TOP := 0.455                      # its low end comes to rest there as he sits down
const PACKED := 2.1                          # seconds until it's on his back again
const MOUTH := Vector3(0, 1.54, 0.155)      # as his model stands at rest
const BITES := 14.0
const BITE := 2.3
const DRINK := 2.6

var walk: CrewWalk
var m: CrewWalk.Man
var phase := TAKE
var t := 0.0
var lean := 0.0                # degrees he bends forward for it
var swing := 0.0               # radians his shoulders turn to his left
var dip := 0.0                 # and tip that way
var bare := false              # his helmet is off
var unpacked := false          # and whatever he has on his back
var slung := false             # a launcher: still on his back, and it slides up it as he sits
var leaving := false
var hushed := 0.0              # seconds he takes no new mouthful for: somebody's telling a joke
var food := 1.0
var _line := {}
var _tray: Node3D
var _bowl: Node3D
var _mug: Node3D
var _spoon: Node3D
var _hat: Node3D
var _pack: Node3D
var _took := {}                # "bowl"/"mug" -> where he took it from (world)
var _off_from := Transform3D.IDENTITY
var _bite := -1.0              # seconds into a mouthful
var _drink := -1.0             # or a drink
var _wait := 1.0               # till the next
var _served := false
var _hands := CrewHands.new()


func _init(w: CrewWalk, man: CrewWalk.Man) -> void:
	walk = w
	m = man
	_line = w.room._dressing.mess_line


## He's eating already: he sat down while you were somewhere else.
static func laid(w: CrewWalk, man: CrewWalk.Man) -> CrewMeal:
	var it := CrewMeal.new(w, man)
	it._new_tray()
	it.food = randf_range(0.35, 0.95)
	MessHall.fill(it._bowl, it.food)
	it._unpack()
	it._bare()
	it.phase = EAT
	it._wait = randf_range(0.5, 4.0)
	it.lean = 9.0
	it._things(man.rig.global_transform)
	return it


## At one of the stops along the counter.
func at_stop(what: String) -> void:
	t = 0.0
	match what:
		"take":
			phase = TAKE
			_new_tray()
			_bowl.visible = false
			_mug.visible = false
			_spoon.visible = false
			MessHall.fill(_bowl, 0.0)
			food = 0.0
		"serve":
			phase = SERVE
			_served = false
		"drop":
			phase = DROP


## He's sat down with it.
func sit() -> void:
	phase = DOWN
	t = 0.0


## Time to go: he finishes his mouthful first.
func pack() -> void:
	leaving = true


func packed() -> bool:
	return phase == CARRY


## Is he sat there eating, with time for a chat?
func ready() -> bool:
	return phase == EAT and not leaving


## Everything put away at once.
func clear() -> void:
	for n: Node3D in [_tray, _bowl, _mug, _spoon, _hat, _pack]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_tray = null
	_hat = null
	_pack = null
	if m.rig != null and is_instance_valid(m.rig):
		m.rig.wear(true, true)
	if bare:
		Cast.bare.erase(m.id)
	Cast.eating.erase(m.id)
	bare = false
	unpacked = false
	slung = false


## A launcher reaches down to his knees: on its sling it stands on the bench as
## he sits down, and slides up his back. (Any other pack stays as it is.)
func slings(on: bool) -> void:
	if on and not unpacked and m.rig.has_pack():
		_unpack()
		slung = _pack != null and TrooperRig.too_long(_pack)
		if not slung:
			_packed_up()
	elif not on and slung:
		slung = false
		_packed_up()


## The same man in a new rig (his look changed).
func dress() -> void:
	m.rig.wear(not bare, not unpacked)


## A frame of it. True when he's done where he stands and can walk on.
func tick(delta: float) -> bool:
	t += delta
	if phase == EAT:
		_eat(delta)
	elif phase != CARRY and t >= float(SECS[phase]):
		match phase:
			TAKE, SERVE, UP:
				phase = CARRY
				t = 0.0
				return true
			DROP:
				return true
			DOWN:
				_next(PACK_OFF if m.rig.has_pack() else HAT_OFF)
			PACK_OFF:
				_next(HAT_OFF)
			HAT_OFF:
				_next(EAT)
				_wait = randf_range(0.3, 1.2)
			HAT_ON:
				_next(PACK_ON if unpacked else UP)
			PACK_ON:
				_next(UP)
	match phase:
		SERVE:
			if not _served and t > 0.4:
				_served = true
				if walk.room._cook != null:
					walk.room._cook.serve(_bowl.global_position + Vector3(0, 0.03, 0))
			food = clampf((t - 2.15) / 0.45, 0.0, 1.0)
			MessHall.fill(_bowl, food)
		HAT_OFF:
			if not bare and t > 0.55:
				_bare()
		HAT_ON:
			if bare and t > 1.36:
				_hatted()
		PACK_OFF, PACK_ON:
			_pack_steps()
	var to: float = {TAKE: 21.0, SERVE: 16.0 if t < 0.7 or t > 3.0 else 5.0, DROP: 17.0 if t < 1.0 else 0.0, CARRY: 0.0, DOWN: 15.0,
		PACK_OFF: 9.0, PACK_ON: 9.0, HAT_OFF: 5.0, HAT_ON: 3.0, UP: 13.0, EAT: 9.0 + (6.0 if _bite > 0.3 and _bite < 2.1 else 0.0) - (6.0 if _drink > 0.8 else 0.0)}[phase]
	lean = lerpf(lean, to, 1.0 - exp(-5.0 * delta))
	_pack_turn()
	if m.rig != null and not m.rig.is_visible_in_tree():
		_things(m.rig.global_transform)   # (nobody's bones move behind a shut door)
	return false


## It comes off his back, or it's back on it.
func _pack_steps() -> void:
	if phase == PACK_OFF and t > 0.5:
		slung = false
		if not unpacked:
			_unpack()
	elif phase == PACK_ON and unpacked and t > PACKED and not slung:
		slung = TrooperRig.too_long(_pack)
		if not slung:
			_packed_up()


## His shoulders go with it.
func _pack_turn() -> void:
	var p := _off() if phase in [PACK_OFF, PACK_ON] else 0.0
	var after := smoothstep(0.25, 0.85, p) * (1.0 - smoothstep(2.05, 2.6, t) if phase == PACK_OFF else smoothstep(0.0, 0.5, t))
	swing = -0.22 * after
	dip = -0.13 * after * smoothstep(0.55, 1.0, p)


func _next(p: int) -> void:
	if phase == HAT_ON and _hat != null:
		_hat.queue_free()
		_hat = null
	phase = p
	t = 0.0
	if p == HAT_OFF:
		# (out of sight till it comes off: his hands know where it is)
		_loose_hat()


## What he's looking at (world), or Vector3.INF.
func gaze() -> Vector3:
	var me := m.rig.global_transform
	match phase:
		TAKE, DROP, DOWN, UP:
			return _tray.global_position if _tray != null else Vector3.INF
		SERVE:
			if t > 0.7 and t < 2.0 and walk.room._cook != null:
				return walk.room._cook.global_position + Vector3(0, 1.65, 0)
			return _bowl.global_position
		HAT_OFF:
			return _hat.global_position if _hat != null and t > 0.9 else Vector3.INF
		HAT_ON:
			return _hat.global_position if _hat != null and t < 0.8 else Vector3.INF
		PACK_OFF, PACK_ON:
			return me * Vector3(-0.8, 0.4, 0.3) if _off() > 0.15 or (phase == PACK_ON and t < 1.0) else Vector3.INF
		EAT:
			if _bite >= 0.0 and _bite < 0.95:
				return _bowl.global_position
			if _drink > 0.9 and _drink < 1.9:
				return me * Vector3(0, 1.35, 1.6)
			if m.look != Vector3.INF:
				return m.look + Vector3(0, 1.2, 0)
			if _bite >= 0.0 or fmod(t, 11.0) < 5.0:
				return me * Vector3(0.1, 0.85, 1.5)
			return me * Vector3(0.9 * sin(t * 0.21), 1.15, 2.5)
	return Vector3.INF


func _eat(delta: float) -> void:
	hushed = maxf(0.0, hushed - delta)
	if _bite >= 0.0:
		var was := _bite
		_bite += delta
		if was < 0.8 and _bite >= 0.8:
			food = maxf(0.0, food - 1.0 / BITES)
			MessHall.fill(_bowl, food)
		if _bite >= BITE:
			_bite = -1.0
			_wait = randf_range(0.05, 0.5) if randf() < 0.45 else randf_range(1.2, 4.0)
		return
	if _drink >= 0.0:
		_drink += delta
		if _drink >= DRINK:
			_drink = -1.0
			_wait = randf_range(1.0, 3.0)
		return
	if leaving:
		_next(HAT_ON)
		return
	if m.held or _talks():
		_wait = maxf(_wait, randf_range(0.4, 1.0))
		return   # (not with his mouth full)
	if hushed > 0.0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if food > 0.03 and randf() < 0.8:
		_bite = 0.0
	elif randf() < 0.6:
		_drink = 0.0
	else:
		_wait = randf_range(2.0, 6.0)


## A spoon or a mug at his mouth?
func mouth_full() -> bool:
	return _bite >= 0.0 or _drink >= 0.0


## Is he saying something?
func _talks() -> bool:
	return m.rig.flow != null and m.rig.flow.talking


# ---------------------------------------------------------------- his things

func _new_tray() -> void:
	_tray = _put(MessHall.tray())
	_bowl = _put(MessHall.bowl())
	_spoon = _bowl.get_node("Spoon")
	_bowl.remove_child(_spoon)
	_put(_spoon)
	_mug = _put(MessHall.mug())


func _put(n: Node3D) -> Node3D:
	(walk.room._dressing.mess as Node3D).add_child(n)
	RoomDressing._set_layer(n, RoomDressing.ANNEX_LAYER)
	return n


func _loose_hat() -> void:
	_hat = m.rig.take_off("helmet")
	if _hat != null:
		_put(_hat)
		_hat.visible = false


func _hat_worn() -> Transform3D:
	return m.body.worn(_hat, "helmet") if m.body != null else m.rig.worn_at(_hat, "helmet")


func _bare() -> void:
	if _hat == null:
		_loose_hat()
	if _hat == null:
		return
	_off_from = _hat_worn()
	_hat.global_transform = _off_from
	_hat.visible = true
	bare = true
	Cast.bare[m.id] = true
	Cast.eating[m.id] = true
	m.rig.wear(false, not unpacked)


func _hatted() -> void:
	bare = false
	Cast.bare.erase(m.id)
	Cast.eating.erase(m.id)
	m.rig.wear(true, not unpacked)
	_hat.visible = false          # (his hands are still on it)


func _unpack() -> void:
	if not m.rig.has_pack():
		return
	_pack = m.rig.take_off("back")
	if _pack == null:
		return
	_put(_pack)
	_off_from = m.body.worn(_pack, "back") if m.body != null else m.rig.worn_at(_pack, "back")
	_pack.global_transform = _off_from
	unpacked = true
	m.rig.wear(not bare, false)


func _packed_up() -> void:
	unpacked = false
	m.rig.wear(not bare, true)
	_pack.queue_free()
	_pack = null


## How low he holds the tray: from standing (0) to sat at the table (1).
func _low() -> float:
	if m.doing != CrewWalk.RISE and not CrewWalk.sits_at(m.place):
		return 0.0
	match m.doing:
		CrewWalk.SETTLE: return m.bench.low() if m.bench != null else 0.0
		CrewWalk.RISE: return m.bench.low() if m.bench != null else 1.0
		CrewWalk.STAY: return 1.0
	return 0.0


## His tray on the table before him.
func _table(me: Transform3D) -> Transform3D:
	var b := me.basis.orthonormalized()
	var at := me.origin + b.z * TRAY_OUT
	return Transform3D(b, Vector3(at.x, MessHall.TABLE_Y, at.z))


static func _mix(a: Transform3D, b: Transform3D, k: float, up := 0.0) -> Transform3D:
	var x := a.interpolate_with(b, k)
	x.origin.y += up * sin(PI * k)
	return x


static func _ease(at: float, from: float, to: float) -> float:
	return TrooperRig.ease((at - from) / (to - from))


## Everything where it is now.
func _things(me: Transform3D) -> void:
	if _tray == null:
		return
	var held := me * Transform3D(Basis.IDENTITY, HELD.lerp(HELD_LOW, _low()))
	var at := held
	match phase:
		TAKE:
			at = _mix(_line.tray, _line.take, _ease(t, 0.6, 1.15), 0.04)
			at = _mix(at, held, _ease(t, 2.8, 3.35))
		SERVE:
			at = _mix(held, _line.serve, _ease(t, 0.0, 0.45))
			at = _mix(at, held, _ease(t, 3.25, 3.8))
		DROP:
			at = _mix(held, _line.drop, _ease(t, 0.0, 0.45))
			at = _mix(at, _line.gone, _ease(t, 0.5, 1.2))
			if t > 1.2:
				for n: Node3D in [_tray, _bowl, _mug, _spoon]:
					n.visible = false
		DOWN:
			at = _mix(held, _table(me), _ease(t, 0.1, 0.72))
		UP:
			at = _mix(_table(me), held, _ease(t, 0.2, 0.8))
		CARRY:
			pass
		_:
			at = _table(me)
	_tray.global_transform = at
	var bowl := at * Transform3D(Basis.IDENTITY, MessHall.BOWL_AT)
	var mug := at * Transform3D(Basis.IDENTITY, MessHall.MUG_AT)
	if phase == TAKE:
		bowl = _taken("bowl", _bowl, bowl, 1.62, 2.12)
		mug = _taken("mug", _mug, mug, 1.78, 2.28)
	if _drink >= 0.0:
		# To his lips by its rim, tipped, and back.
		var tip := 0.75 * (_ease(_drink, 0.95, 1.4) - _ease(_drink, 1.6, 1.95))
		var b := me.basis.orthonormalized() * Basis(Vector3.RIGHT, -tip - 0.1)
		var there := Transform3D(b, _mouth(me) - b * Vector3(0, 0.088, -0.036))
		mug = _mix(mug, there, _sip())
	_bowl.global_transform = bowl
	_mug.global_transform = mug
	_spoon.global_transform = _spoon_at(me, bowl)
	if _hat != null:
		_hat.global_transform = _hat_at(me)
	if _pack != null:
		_pack.global_transform = _pack_at(me)


## Off the counter and onto his tray, between two moments.
func _taken(key: String, thing: Node3D, home: Transform3D, a: float, b: float) -> Transform3D:
	var src: Node3D = _line[key]
	if not _took.has(key):
		_took[key] = src.global_transform
	if not thing.visible and t >= a:
		thing.visible = true
		if key == "bowl":
			_spoon.visible = true
		src.visible = false          # (Stew puts another one there in a while)
		src.set_meta("back", Time.get_ticks_msec() + 9000)
	return _mix(_took[key], home, _ease(t, a, b), 0.06)


func _mouth(me: Transform3D) -> Vector3:
	return (m.body.head if m.body != null and m.rig.is_visible_in_tree() else me * Transform3D(Basis.IDENTITY, Vector3(0, -0.56, 0.05))) * MOUTH


func _spoon_at(me: Transform3D, bowl: Transform3D) -> Transform3D:
	var b := me.basis.orthonormalized()
	var rest := MessHall.SPOON_REST.normalized()
	var lying := bowl * Transform3D(Basis.looking_at(-rest, Vector3.UP), Vector3(0.012, 0.012 + 0.02 * food, 0.012))
	if _bite < 0.2:
		return lying
	var round := PI * _ease(_bite, 0.35, 0.8)
	var in_it := bowl * Vector3(0.012 * cos(round) - 0.01, 0.012 + 0.02 * food + 0.012 * sin(round), 0.012 + 0.03 * sin(round))
	var k := _ease(_bite, 0.75, 1.35) - _ease(_bite, 1.6, 2.2)
	var tip := in_it.lerp(_mouth(me), k) + b * Vector3(-0.02, 0.03, 0.05) * sin(PI * k)
	var dir := b * rest.slerp(Vector3(-0.6, -0.34, 0.72).normalized(), k)
	# (it lies the way the bowl does, and moves the way he does)
	return lying.interpolate_with(Transform3D(Basis.looking_at(-dir, Vector3.UP), tip), _ease(_bite, 0.2, 0.55) - _ease(_bite, 1.95, 2.28))


func _hat_at(me: Transform3D) -> Transform3D:
	var b := me.basis.orthonormalized()
	var on := _table(me) * Transform3D(Basis(Vector3.UP, 0.45), HAT_AT)
	var lift := b * Vector3(0, 0.17, 0.09)
	if phase == HAT_OFF and not bare:
		return _hat_worn()
	if phase == HAT_OFF:
		var up := _off_from.translated(lift * _ease(t, 0.55, 1.05))
		return _mix(up, on, _ease(t, 0.95, 1.5), 0.03)
	if phase == HAT_ON:
		var worn := _hat_worn()
		var over := worn.translated(lift * (1.0 - _ease(t, 1.0, 1.36)))
		return _mix(on, over, _ease(t, 0.5, 1.05), 0.03)
	return on


func _pack_at(me: Transform3D) -> Transform3D:
	var b := me.basis.orthonormalized()
	var long := TrooperRig.too_long(_pack)
	var down := Transform3D(b if long else b * Basis(Vector3.UP, 0.3), me * (LONG_AT if long else PACK_AT))
	down.origin.y = 0.012
	down = TrooperRig.put_down(_pack, down)
	if not phase in [PACK_OFF, PACK_ON] and not slung:
		return down
	var worn: Transform3D = m.body.worn(_pack, "back") if m.body != null else m.rig.worn_at(_pack, "back")
	if long:
		# (up his back by as much as it would be in the bench)
		var deep := BENCH_TOP + me.origin.y - worn.origin.y
		worn.origin += worn.basis.y.normalized() * (deep if deep > 0.05 else pow(maxf(deep + 0.05, 0.0), 2.0) / 0.2) / maxf(worn.basis.y.normalized().y, 0.5)
	if slung:
		return worn
	var p := _off()
	var x := worn.interpolate_with(down, smoothstep(0.1, 0.95, p))
	x.origin = worn.origin.bezier_interpolate(worn.origin + b * Vector3(-0.03, -0.04, -0.16), down.origin + Vector3(0, 0.35, 0) - b.z * 0.06, down.origin, p)
	return x


## How far off his back his pack is: 0 still on it, 1 on the deck.
func _off() -> float:
	return smoothstep(0.5, 2.05, t) if phase == PACK_OFF else 1.0 - smoothstep(0.5, PACKED, t)


static func _way(p: float) -> Vector3:
	return (PACK_WAY[0] as Vector3).bezier_interpolate(PACK_WAY[1], PACK_WAY[2], PACK_WAY[3], p)


# ---------------------------------------------------------------- his hands

## Called by his body when everything else about him is posed.
func pose(delta: float) -> void:
	if _tray == null or m.rig == null:
		return
	var me := m.rig.global_transform
	_things(me)
	var inv := me.affine_inverse()
	match phase:
		CARRY, SERVE, UP, DOWN:
			_both_on_tray(inv, 0.35)
		TAKE:
			if t < 1.2:
				_hands.on("r", "tray", _edge(inv, -1.0), 0.45)
			elif t < 2.2:
				_hands.on("r", "bowl", _side(inv * (_took.get("bowl", _bowl.global_transform) if t < 1.62 else _bowl.global_transform), -1.0, 0.07, 0.035), 0.4)
			else:
				_hands.on("r", "tray", _edge(inv, -1.0), 0.4)
			if t < 1.32:
				_hands.on("l", "tray", _edge(inv, 1.0), 0.45)
			elif t < 2.35:
				_hands.on("l", "mug", _side(inv * (_took.get("mug", _mug.global_transform) if t < 1.78 else _mug.global_transform), 1.0, 0.04, 0.045), 0.42)
			else:
				_hands.on("l", "tray", _edge(inv, 1.0), 0.4)
		DROP:
			if t < 0.85:
				_both_on_tray(inv, 0.3)
			else:
				_hands.free_up(["l", "r"])
		PACK_OFF, PACK_ON:
			_pack_hands()
		HAT_OFF, HAT_ON:
			# (it stands to his left: his right hand doesn't go all the way)
			for s in ["l", "r"]:
				var with: bool = (t < (1.5 if s == "l" else 1.12)) if phase == HAT_OFF else (t < 1.42 and (s == "l" or t > 0.45))
				if with:
					_hands.on(s, "hat", _on_hat(inv, 1.0 if s == "l" else -1.0), 0.48)
				else:
					_hands.on(s, "rest", _rest(1.0 if s == "l" else -1.0), 0.45)
		EAT:
			if _bite >= 0.0 or (_wait < 0.55 and _hands.holds("r") == "spoon"):
				_hands.on("r", "spoon", _on_spoon(inv), 0.35)
			else:
				_hands.on("r", "rest", _rest(-1.0), 0.5)
			if _drink >= 0.0 and _drink < 2.35:
				_hands.on("l", "mug", _on_mug(inv), 0.42)
			else:
				_hands.on("l", "rest", _rest(1.0), 0.5)
	_hands.apply(m.rig, delta, _elbows())


func _elbows() -> Dictionary:
	return {"tray": CrewHands.TRAY_ELBOW, "hat": Vector3(0.6, -1.0, -0.1), "strap": Vector3(0.45, -1.0, 0.1), "rest": Vector3(0.8, -0.35, -0.5), "pack": Vector3(0.45, -1.0, 0.1).slerp(Vector3(0.4, -0.35, -0.85), smoothstep(0.1, 0.6, _off())),
		"mug": Vector3(0.85, -0.45, -0.3).slerp(Vector3(0.35, -1.0, 0.2).normalized(), _sip())}


func _pack_hands() -> void:
	if phase == PACK_OFF:
		if t < 0.45:
			_straps(["l", "r"])
			return
		if t < 2.0:
			_hands.on("r", "pack", _on_pack(), 0.2)
		else:
			_hands.on("r", "rest", _rest(-1.0), 0.55)
		_hands.on("l", "rest", _rest(1.0), 0.6)
		return
	if t < PACKED:
		_hands.on("r", "pack", _on_pack(), 0.45)
	else:
		_straps(["r"])
	if t > 1.6:
		_straps(["l"])
	else:
		_hands.on("l", "rest", _rest(1.0), 0.45)


func _both_on_tray(inv: Transform3D, takes: float) -> void:
	_hands.on("l", "tray", _edge(inv, 1.0), takes)
	_hands.on("r", "tray", _edge(inv, -1.0), takes)


## Flat under the edge of his tray, his thumb over the rim, or by its sides
## while it lies on something. Side 1 for his left.
func _edge(inv: Transform3D, side: float) -> Array:
	return CrewHands.on_tray(inv * _tray.global_transform, side, _rests())


## Is his tray lying on something (1), so that he has it by its sides?
func _rests() -> float:
	match phase:
		TAKE: return 1.0 - _ease(t, 2.7, 3.0)
		SERVE: return _ease(t, 0.15, 0.45) - _ease(t, 3.15, 3.45)
		DROP: return _ease(t, 0.15, 0.45)
		DOWN: return _ease(t, 0.05, 0.45)
		UP: return 1.0 - _ease(t, 0.42, 0.78)
	return 0.0


## Round the side of a bowl or a mug.
static func _side(x: Transform3D, side: float, r: float, y: float) -> Array:
	return [x.origin + Vector3(r * side, y, -0.012), Vector3(-0.35 * side, -0.1, 0.93), Vector3(-1.0 * side, 0, -0.2), 0.5]


## Round his mug: from the side on the table, and as he lifts it his forearm
## comes up under it, his fingers round the front of it.
func _on_mug(inv: Transform3D) -> Array:
	var x := inv * _mug.global_transform
	var k := _sip()
	var palm := Vector3(-1.0, 0, -0.2).normalized().slerp(Vector3(-0.8, 0, -0.6), k)
	return [x * Vector3(0, 0.045, 0) - palm * 0.041, Vector3(-0.35, -0.1, 0.93).normalized().slerp(Vector3(-0.53, 0.45, 0.72).normalized(), k), palm, 0.72]


## How far up to his mouth his mug is.
func _sip() -> float:
	return _ease(_drink, 0.45, 1.05) - _ease(_drink, 1.75, 2.35) if _drink >= 0.0 else 0.0


## A hand on the table by his tray.
func _rest(side: float) -> Array:
	var y := MessHall.TABLE_Y + 0.045 - m.rig.global_position.y
	return [Vector3(0.27 * side, y, 0.41), Vector3(-0.7 * side, -0.05, 0.7), Vector3(0.1 * side, -1, 0), 0.35]


func _on_spoon(inv: Transform3D) -> Array:
	var x := inv * _spoon.global_transform
	var k := (_ease(_bite, 0.75, 1.35) - _ease(_bite, 1.6, 2.2)) if _bite >= 0.0 else 0.0
	return [x * Vector3(0, 0, 0.115), Vector3(0.45, -0.35, 0.8).normalized().slerp(Vector3(0.85, 0.2, -0.45).normalized(), k),
		Vector3(0.55, -0.8, -0.1).normalized().slerp(Vector3(-0.35, -0.55, -0.75).normalized(), k), 0.72]


func _on_hat(inv: Transform3D, side: float) -> Array:
	var x := inv * _hat.global_transform if _hat != null else inv * m.body.worn_shape("helmet")
	var size: Vector3 = _hat.get_meta("size") if _hat != null else Vector3(0.27, 0.3, 0.3)
	# (his fingers up while it's by his face, ahead when it goes down on the table)
	var fingers := Vector3(-0.15 * side, 0.95, -0.28).lerp(Vector3(-0.12 * side, 0.1, 0.99), smoothstep(1.25, 0.95, x.origin.y))
	return [x * Vector3(size.x * 0.47 * side, size.y * 0.4, 0.02), fingers, Vector3(-1.0 * side, 0, 0), 0.12]


## His fist round the strap of it: up at his chest, ahead as it passes his
## ribs, down when his arm hangs.
func _on_pack() -> Array:
	var p := _off()
	var k := smoothstep(0.05, 0.9, p)
	return [_way(p), Vector3(0.35 * (1.0 - k), cos(PI * k), 0.1 + 0.9 * sin(PI * k)).normalized(), Vector3(0, 0, -1).slerp(Vector3(1, 0, 0.05).normalized(), smoothstep(0.0, 0.45, p)), 0.75]


func _straps(which: Array) -> void:
	for s in which:
		var side := 1.0 if s == "l" else -1.0
		_hands.on(s, "strap", [Vector3(0.15 * side, 0.9, 0.2), Vector3(-0.35 * side, 0.85, 0.1), Vector3(0, 0, -1), 0.6], 0.4)
