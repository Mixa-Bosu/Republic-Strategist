class_name CrewCards
extends CrewMeal
## A man at the card table in the mess (v0.235). He sits down as he would to a
## meal, but there's no tray: his pack comes off, his helmet stays on, and his
## hands are on the table. What they do there is laid down in here, move by
## move (`play`), and they follow the real cards (CardTable) as they go.
##
## PlayerCards tells him when. Everything is in his own frame, as in CrewMeal:
## x to his left, y up, z ahead.

const PLAY := 40               # (a phase, after CrewMeal's)
const FLAT := 0.0512           # the middle of his glove over the table top with his hand flat on it
const REACH := 0.705           # as far ahead as his hand goes over the table
const PULL := 11.0             # how quickly one move lets go of him for the next (a spring's pull)

## move -> how long it takes. (A few are as long as they're asked to be.)
const LONG := {"habit": 3.6, "peek": 2.0, "lay": 1.65, "call": 1.6, "pass": 1.8, "win": 2.3, "lose": 2.3, "push": 1.25, "pay": 1.15}
const TAKES := 0.42            # into "lay" and "show": his hand is on the card, and it goes with it
const KNOCKS := [0.36, 0.66]   # into "call"

## What each of them does when his droid is down, and what the others would say he did.
const HABIT := {"torque": "Looked at the ceiling", "rook": "Tapped his fingers", "dumpling": "Looked at the pot",
	"tessek": "Looked at the door", "halves": "Straightened his washers", "pike": "Folded his hands"}
const SITS := {"torque": [9.0, 0.115, 0.53, 0.55, 0.22], "rook": [5.0, 0.20, 0.51, 0.42, 0.12], "dumpling": [11.0, 0.155, 0.54, 0.5, 0.3],
	"tessek": [7.0, 0.18, 0.52, 0.45, 0.2], "halves": [8.0, 0.14, 0.53, 0.5, 0.25], "pike": [6.0, 0.13, 0.52, 0.6, 0.2]}   # how he leans, and his hands: how far apart, ahead, turned in, shut

var table: CardTable
var seat := 1                  # his place there, 1 to 3 from your left
var frozen := false            # you're in a menu: he stays as he is
var eyes := Vector3.INF        # what the table is looking at now (world): whoever's turn it is, a card that's turned over
var eyes_in := 0.0             # and how long till he does
var move := ""                 # what he's doing, "" for nothing
var u := 0.0                   # seconds into it
var with := {}                 # and with what: {card, secs, to}
var tilt := Vector2.ZERO       # his head, over and above what he looks at: radians to his left, and down
var _goes := Callable()        # when he has done it
var _knocked := 0
var _new := true
var _x := PackedFloat32Array() # his hands, his head and his back, all in a row, and how fast they change
var _dx := PackedFloat32Array()
var _rem := PackedFloat32Array()   # what's left of the move before, and how fast that goes
var _drem := PackedFloat32Array()
var _drift := 0.0              # seconds till he looks at something else
var _at := Vector3.INF         # what that is
var _seen := Vector3.INF
var _late := 0.0
var _sits_as := 0              # how he sits while nothing happens: his own way, an arm before him, or sat back
var _sits_for := 12.0          # and seconds till that changes
var _pull := PULL


func _init(w: CrewWalk, man: CrewWalk.Man) -> void:
	super(w, man)
	phase = CARRY
	seat = int(man.place.get("cards", 1))
	table = w.room._cards.table if w.room._cards != null else null
	_drift = randf_range(0.5, 2.5)


## He's sat there already (you were somewhere else as he came).
static func seated(w: CrewWalk, man: CrewWalk.Man) -> CrewCards:
	var it := CrewCards.new(w, man)
	if man.rig.has_pack():
		it._unpack()
		if it._pack != null:
			it._pack.global_transform = it._pack_at(man.rig.global_transform)
	it.phase = PLAY
	it.lean = float(it._sits()[0])
	return it


func sit() -> void:
	_next(DOWN)


func ready() -> bool:
	return false


## Is he sat there with his hands on the table?
func plays() -> bool:
	return phase == PLAY and not leaving


## Off with him to do this. `then` once it's done (or when something else comes).
func play(what: String, some := {}, then := Callable()) -> void:
	var was := _goes
	move = what
	u = 0.0
	with = some
	_goes = then
	_knocked = 0
	_new = true
	_pull = PULL
	if was.is_valid():
		was.call()


func long() -> float:
	return float(with.get("secs", LONG.get(move, 1.0)))


## Everybody looks there, each in his own time.
func look(at: Vector3, wait := 0.0) -> void:
	eyes = at
	eyes_in = wait


# ---------------------------------------------------------------- a frame of it

func tick(delta: float) -> bool:
	t += delta
	match phase:
		DOWN:
			if t >= 0.4:
				_next(PACK_OFF if m.rig.has_pack() or slung else PLAY)
		PACK_OFF:
			if t >= float(SECS[PACK_OFF]):
				_next(PLAY)
		PACK_ON:
			if t >= float(SECS[PACK_ON]):
				_next(UP)
		UP:
			if t >= 0.25:
				phase = CARRY
				t = 0.0
		PLAY:
			if leaving and (move == "" or u > 0.8):
				play("")
				_next(PACK_ON if unpacked else UP)
	if phase in [PACK_OFF, PACK_ON]:
		_pack_steps()
		_new = true
	if phase == PLAY and not frozen:
		_on_with_it(delta)
	else:
		tilt = tilt * exp(-6.0 * delta)
	var to: float = {CARRY: 0.0, DOWN: 7.0, PACK_OFF: 9.0, PACK_ON: 9.0, UP: 10.0}.get(phase, 0.0)
	if phase != PLAY:
		lean = lerpf(lean, to, 1.0 - exp(-5.0 * delta))
		_pack_turn()
	if m.rig != null and not m.rig.is_visible_in_tree() and _pack != null:
		_pack.global_transform = _pack_at(m.rig.global_transform)
	return false


func _on_with_it(delta: float) -> void:
	if move != "":
		u += delta
		if move == "call" and _knocked < KNOCKS.size() and u >= float(KNOCKS[_knocked]):
			_knocked += 1
			Sfx.play("knuckles", -2.0 if _knocked == 1 else 0.0, 0.05)
		if u >= long():
			move = ""
			u = 0.0
			with = {}
			_new = true
			var done := _goes
			_goes = Callable()
			if done.is_valid():
				done.call()
	else:
		_sits_for -= delta
		if _sits_for <= 0.0:
			# (nobody sits the same way for ever)
			_sits_for = randf_range(9.0, 20.0)
			_sits_as = (_sits_as + randi_range(1, 2)) % 3
			_new = true
			_pull = 4.5
	var want := _wants()
	if _x.is_empty():
		_x = want.duplicate()
		_dx.resize(want.size())
		_rem.resize(want.size())
		_drem.resize(want.size())
		_new = false
	if _new:
		# (whatever he was at, it goes over into this without a jerk)
		_new = false
		for i in want.size():
			_rem[i] = _x[i] - want[i]
			_drem[i] = _dx[i]
	var left := exp(-_pull * delta)
	for i in want.size():
		var b := _drem[i] + _pull * _rem[i]
		_rem[i] = (_rem[i] + b * delta) * left
		_drem[i] = (_drem[i] - _pull * b * delta) * left
		var now := want[i] + _rem[i]
		_dx[i] = clampf((now - _x[i]) / maxf(delta, 0.0001), -4.0, 4.0)
		_x[i] = now
	tilt = Vector2(_x[20], _x[21])
	lean = _x[22]
	swing = _x[23]
	dip = 0.0
	if table != null:
		table.lift[seat] = _x[24]
	_wander(delta)


## When nobody asks for his attention: his own cards, the man beside him, you.
func _wander(delta: float) -> void:
	if eyes_in > 0.0:
		eyes_in -= delta
	elif eyes != _seen:
		_seen = eyes
		_late = randf_range(3.0, 6.0)      # (and there they stay a while)
	_late -= delta
	_drift -= delta
	if _drift > 0.0:
		return
	_drift = randf_range(1.6, 4.5)
	var some := [_eye() + Vector3(0, -0.1, 0), _world(Vector3(0.05, 0.0, randf_range(-0.2, 0.2))), _world(Vector3(CardTable.SPOT[seat].stack.x, 0.0, CardTable.SPOT[seat].stack.y))]
	for o: CrewWalk.Man in walk.men.values():
		if o != m and o.rig != null and o.meal is CrewCards and o.doing == CrewWalk.STAY:
			some.append(o.rig.global_position + Vector3(0, 1.28, 0))
	_at = some.pick_random()


func gaze() -> Vector3:
	if phase != PLAY:
		return super() if phase in [PACK_OFF, PACK_ON] else (_world(Vector3(0.2, 0, 0)) if phase in [DOWN, UP] else Vector3.INF)
	match move:
		"habit":
			match m.id:
				"torque": return Vector3.INF if u < 2.7 else _eye()
				"dumpling": return _pot() if u < 2.6 else _eye()
				"tessek": return _door() if u < 2.5 else _eye()
				"halves": return _world(CardTable.washer_at(seat, 0, 1)) if u < 2.8 else _eye()
			return _eye() if u < 1.6 else _at_table()
		"peek", "lay", "show", "push":
			if move == "lay" and u > 1.05 or move == "show" and u > long() - 0.3:
				return _at_table()
			return _world(_card_at())
		"deal", "gather", "shuffle":
			return _world(Vector3(CardTable.DEAL.x, 0.03, CardTable.DEAL.y))
		"call":
			return _eye()
		"win", "pay":
			return _world(CardTable.washer_at(seat, 0, 1)) if u < 1.3 else _eye()
		"lose":
			return _world(Vector3(0.3, 0.0, _mine().z * 0.75))
	return _at_table()


## Whoever's turn it is, or what he makes of the time.
func _at_table() -> Vector3:
	return _seen if _seen != Vector3.INF and (_late > 0.0 or fmod(t, 7.0) < 4.0) else _at


# ---------------------------------------------------------------- where things are

func _me() -> Transform3D:
	return m.rig.global_transform


func _world(p: Vector3) -> Vector3:
	return table.global_transform * p if table != null else _me() * Vector3(0, 0.8, 0.7)


## A place on the table in his own frame.
func _in(p: Vector3) -> Vector3:
	return _me().affine_inverse() * _world(p)


func _mine() -> Vector3:
	return table.global_transform.affine_inverse() * m.rig.global_position


func _eye() -> Vector3:
	return walk.room._camera.global_position


func _pot() -> Vector3:
	return walk.room._cook.global_position + Vector3(0, 1.0, 0) if walk.room._cook != null else _eye()


func _door() -> Vector3:
	var d: Dictionary = walk.room._dressing.get("mess_door", {})
	return (d.at as Vector3) + Vector3(0, 1.5, 0) if d.has("at") else _eye()


## Where the card he's busy with is now.
func _card_at() -> Vector3:
	var p: CardTable.Piece = with.get("card")
	if p != null:
		return p.pose.at
	return Vector3(CardTable.SPOT[seat].stack.x, 0.0, CardTable.SPOT[seat].stack.y)


## The hand he plays with: the one nearest the middle of the table. 1: his left.
func _inner() -> float:
	return 1.0 if seat == 1 else -1.0


## And the one nearest his washers.
func _outer() -> float:
	return 1.0 if seat == 2 else -_inner()


func _sits() -> Array:
	return SITS.get(m.id, SITS.rook)


# ---------------------------------------------------------------- his moves

## 0 till a, 1 from b to c, 0 again from d on.
static func _up(at: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, at) - smoothstep(c, d, at)


static func _blend(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), CrewHands.swing(a[1], b[1], k), CrewHands.swing(a[2], b[2], k), lerpf(a[3], b[3], k)]


func _lies(d: float) -> Array:
	var s := _sits()
	if _sits_as == 1 and d != _inner():
		return [Vector3(d * 0.03, _in(Vector3.ZERO).y + FLAT, 0.475), Vector3(-d * 0.86, -0.02, 0.5), Vector3(0, -1, 0), s[4]]
	if _sits_as == 2:
		return [Vector3(d * (float(s[1]) + 0.03), _in(Vector3.ZERO).y + FLAT, float(s[2]) - 0.055), Vector3(-d * (float(s[3]) + 0.15), -0.03, 0.85), Vector3(0, -1, 0), s[4]]
	return [Vector3(d * float(s[1]), _in(Vector3.ZERO).y + FLAT, float(s[2])), Vector3(-d * float(s[3]), -0.03, 0.85), Vector3(0, -1, 0), s[4]]


## His hand on a place on the table, his palm down.
func _over(at: Vector3, d: float, more := 0.0, turned := 0.12) -> Array:
	var p := _in(at)
	return [Vector3(p.x, p.y + FLAT + more, minf(p.z, REACH)), Vector3(-turned * d, -0.12, 0.98), Vector3(0, -1, -0.1), 0.25]


## His palm against the back of a card, wherever that is on its way to being
## held up.
func _holds(p: CardTable.Piece, d: float) -> Array:
	var x := _me().affine_inverse() * table.global_transform * p.pose.xf()
	var b := x.basis.orthonormalized()
	var up := smoothstep(0.1, 1.2, p.pose.tip)
	var at := x.origin - b.x * lerpf(0.0, 0.034, up) + b.y * lerpf(FLAT, 0.062, up)
	at.z = minf(at.z, REACH)
	var out := [at, b.x.lerp(Vector3(0, 0.9, 0.25), 0.55 * up), (-b.y).lerp(Vector3(-0.2 * d, 0.1, 1.0), 0.5 * up), lerpf(0.25, 0.12, up)]
	# (and as it goes down on its back again he lets go of it: his hand comes out
	# from behind it, towards him)
	return _blend(out, [Vector3(x.origin.x, x.origin.y + FLAT + 0.022, minf(x.origin.z - 0.115, REACH)), Vector3(-0.1 * d, 0.12, 0.98), Vector3(0, -1, 0.1), 0.3], smoothstep(2.05, 3.0, p.pose.tip))


## All of him, `u` seconds into what he's at: his left hand and his right (ten
## each), his head's tilt, how he leans and turns, and how far he has his cards up.
func _wants() -> PackedFloat32Array:
	var h := {1.0: _lies(1.0), -1.0: _lies(-1.0)}
	var d := _inner()
	var head := Vector2.ZERO       # degrees: to his left, down
	var bow: float = float(_sits()[0]) + [0.0, 2.5, -4.5][_sits_as]
	var turn := 0.0
	var cards := 0.0
	var a := 0.0
	var b := 0.0
	match move:
		"":
			# (nobody's hands lie dead still)
			h[d][0] += Vector3(0.004 * sin(t * 0.7), 0, 0.007 * sin(t * 0.43 + seat))
			bow += 0.8 * sin(t * 0.31 + seat * 2.0)
		"habit":
			match m.id:
				"torque":      # the ceiling, as if none of it were his doing
					a = _up(u, 0.1, 0.8, 2.6, 3.4)
					head = Vector2(-6.0 + 8.0 * sin(u * 2.2), -34.0) * a
					bow -= 9.0 * a
				"rook":        # his fingers tap
					a = _up(u, 0.15, 0.4, 2.9, 3.2)
					var beat := pow(absf(sin(u * 8.4)), 0.7)
					h[-1.0][0] += Vector3(0, 0.012 + 0.016 * beat, 0) * a
					h[-1.0][1] = (h[-1.0][1] as Vector3).normalized() + Vector3(0, 0.02 + 0.40 * beat, 0) * a
					h[-1.0][2] = Vector3(0, -1, 0.40 * beat * a)
					head = Vector2(3.0, 5.0) * a
				"dumpling":    # over his shoulder, at the pot
					a = _up(u, 0.1, 0.9, 2.5, 3.4)
					turn = 30.0 * signf(_in_world(_pot()).x) * a
					bow -= 5.0 * a
				"tessek":      # and he at the door
					a = _up(u, 0.1, 0.7, 2.3, 3.2)
					turn = 24.0 * signf(_in_world(_door()).x) * a
				"halves":      # his washers, till they're in line
					a = _up(u, 0.1, 0.6, 2.7, 3.4)
					var pile := CardTable.washer_at(seat, 0, 1)
					d = _outer()
					h[d] = _blend(h[d], _over(pile + Vector3(0.05, 0.0, 0.012 * sin(u * 7.0)), d, 0.008), a)
					bow += 5.0 * a
				_:             # his hands, one in the other
					a = _up(u, 0.1, 0.7, 2.8, 3.5)
					for s: float in [1.0, -1.0]:
						h[s] = _blend(h[s], [Vector3(s * 0.038, _in(Vector3.ZERO).y + FLAT + (0.055 if s < 0.0 else 0.012), 0.50), Vector3(-s * 0.85, 0.1, 0.5), Vector3(-s * 0.1, -1, 0.0), 0.5], a)
					bow += 3.0 * a
		"peek":        # the near edge of his cards up, just for him
			a = _up(u, 0.0, 0.42, 1.35, 1.95)
			cards = 0.62 * _up(u, 0.36, 0.72, 1.12, 1.42)
			var edge := Vector3(CardTable.SPOT[seat].stack.x + 0.085 - 0.04 * cards, 0.11 * cards, CardTable.SPOT[seat].stack.y)
			h[d] = _blend(h[d], [_in(edge) + Vector3(0, FLAT * 0.72, 0), Vector3(-0.1 * d, -0.1 + 0.55 * cards, 0.95), Vector3(0, -1, 0.35 * cards), 0.36], a)
			var by := _in(Vector3(edge.x - 0.02, 0, edge.z)) - Vector3(d * 0.115, 0, 0)
			h[-d] = _blend(h[-d], [by + Vector3(0, FLAT + 0.03, 0), Vector3(d * 0.55, 0.25, 0.85), Vector3(d * 0.85, -0.45, 0.1), 0.3], a * 0.9)
			head.y = 13.0 * a
			bow += 7.0 * a
		"lay":         # one of his cards from his stack to the middle, face down
			a = _up(u, 0.0, 0.36, 1.0, 1.6)
			h[d] = _blend(h[d], _over(_card_at() + Vector3(0.012, 0.0, 0.0), d, 0.006), a)
			h[d][0].y += 0.045 * sin(PI * clampf(u / TAKES, 0.0, 1.0)) * (1.0 - smoothstep(0.7, 1.0, u / TAKES))
			bow += 6.0 * _up(u, 0.35, 0.85, 0.95, 1.5)
			head.y = 6.0 * a
		"call":        # his knuckles on the table, twice, and a look at you
			a = _up(u, 0.0, 0.26, 0.95, 1.45)
			var knock := _up(u, 0.25, 0.35, 0.37, 0.48) + _up(u, 0.55, 0.65, 0.67, 0.78)
			h[d] = _blend(h[d], [Vector3(d * 0.17, _in(Vector3.ZERO).y + FLAT + 0.11 - 0.077 * knock, 0.60), Vector3(-0.2 * d, -0.55, 0.8), Vector3(-0.1 * d, -0.75, -0.6), 0.95], a)
			head.y = 5.0 * knock * a
			bow += 3.0 * a
		"pass":        # not him: a hand up, his head from side to side
			a = _up(u, 0.0, 0.4, 1.0, 1.7)
			h[d] = _blend(h[d], [Vector3(d * 0.25, _in(Vector3.ZERO).y + FLAT + 0.17, 0.52), Vector3(0.15 * d, 0.85, 0.35), Vector3(-0.15 * d, -0.25, 0.95), 0.12], a)
			head.x = 11.0 * sin(u * 8.0) * a
			bow -= 6.0 * a
		"show":        # one he laid himself: up it comes, for you to see, and down on its back
			var p: CardTable.Piece = with.get("card")
			var ends := long()
			a = _up(u, 0.0, 0.36, ends - 0.60, ends - 0.05)
			if p != null:
				h[d] = _blend(h[d], _holds(p, d), a)
			bow += 5.0 * _up(u, 0.0, 0.4, 0.5, 0.95)
		"win":         # both his arms round what's his now
			a = _up(u, 0.0, 0.5, 0.75, 1.4)
			b = _up(u, 1.15, 1.5, 1.8, 2.25)
			var mid := _in(CardTable.washer_at(seat, 0, 1))
			for s: float in [1.0, -1.0]:
				h[s] = _blend(h[s], [Vector3(clampf(mid.x + s * lerpf(0.21, 0.13, smoothstep(0.5, 0.95, u)), -0.42, 0.42), _in(Vector3.ZERO).y + FLAT + 0.012, minf(mid.z - 0.03, 0.69)), Vector3(-s * 0.75, -0.05, 0.6), Vector3(-s * 0.55, -0.55, -0.62), 0.3], a)
			bow += 10.0 * a - 5.0 * b
			head.y = -8.0 * b
		"lose":        # his head goes down, and then back in his seat
			a = _up(u, 0.0, 0.45, 0.9, 1.4)
			b = _up(u, 0.9, 1.35, 1.65, 2.25)
			head.y = 20.0 * a - 12.0 * b
			bow += 6.0 * a - 9.0 * b
		"push":        # what's before him over to the man who deals
			a = _up(u, 0.0, 0.42, 0.78, 1.25)
			var from := Vector3(0.17, 0.0, CardTable.SPOT[seat].laid.y)
			var to := Vector3(0.22, 0.0, CardTable.SPOT[seat].laid.y * 0.60)
			h[d] = _blend(h[d], _over(from.lerp(to, smoothstep(0.3, 0.75, u)), d, 0.004, 0.45), a)
			bow += 5.0 * a
		"gather":      # the whole lot in towards him, squared up between his hands
			a = _up(u, 0.0, 0.3, long() - 0.3, long())
			var near := smoothstep(0.25, long() * 0.72, u)
			for s: float in [1.0, -1.0]:
				h[s] = _blend(h[s], [Vector3(s * lerpf(0.30, 0.088, near), _in(Vector3.ZERO).y + FLAT * lerpf(0.9, 0.8, near) + 0.004, lerpf(0.68, 0.61, near)), Vector3(-s * lerpf(0.5, 0.12, near), -0.08, 0.9), Vector3(-s * lerpf(0.35, 0.95, near), -0.75, 0.0), 0.2], a)
			bow += 7.0 * a * (1.0 - 0.6 * near)
		"shuffle":     # a half in each hand, and they fall together
			a = _up(u, 0.0, 0.22, long() - 0.2, long())
			var runs := _up(u, 0.40, 0.48, 0.90, 1.0)
			for s: float in [1.0, -1.0]:
				h[s] = _blend(h[s], [Vector3(s * (0.112 - 0.018 * runs), _in(Vector3.ZERO).y + FLAT + 0.012 + 0.014 * runs + 0.003 * runs * sin(u * 75.0), 0.585), Vector3(-s * 0.32, -0.1 + 0.15 * runs, 0.95), Vector3(-s * 0.6, -0.8, 0.1), 0.34], a)
			head.y = 5.0 * a
			bow += 3.0 * a
		"deal":        # the pack under one hand, and with the other they go round
			a = _up(u, 0.0, 0.25, long() - 0.45, long())
			var at := _in(Vector3(CardTable.DEAL.x, 0.0, CardTable.DEAL.y))
			h[1.0] = _blend(h[1.0], [at + Vector3(0.062, FLAT * 0.85, -0.055), Vector3(-0.55, -0.1, 0.82), Vector3(-0.75, -0.65, 0.0), 0.34], a)
			var n := maxf(0.0, u - 0.3) / CardTable.FLICK
			var one := n - floorf(n)
			var who := int(n) % 4
			var way := Vector3([0.0, 1.0, 0.0, -1.0][who] * -1.0, 0, [1.0, 0.15, -0.8, 0.15][who]) if n < 12.0 else Vector3.ZERO
			h[-1.0] = _blend(h[-1.0], [at + Vector3(-0.045, FLAT + 0.016 + 0.012 * sin(PI * one), -0.035) + way * 0.05 * sin(PI * one) * pow(1.0 - one, 0.3), Vector3(0.30, -0.15, 0.94), Vector3(0.12, -0.98, 0.0), 0.36], a)
			turn = 5.0 * way.x * a * 0.4
			bow += 4.0 * a
		"pay":         # off his pile, and over to him
			a = _up(u, 0.0, 0.44, 0.68, 1.15)
			var pile := CardTable.washer_at(seat, 0, 1)
			var over: Vector3 = with.get("to", Vector3(-0.1, 0.0, 0.2))
			d = _outer()
			h[d] = _blend(h[d], _over(pile + (over - pile).limit_length(0.09) * smoothstep(0.36, 0.7, u), d, 0.012), a)
			bow += 4.0 * a
	var out := PackedFloat32Array()
	var top := _in(Vector3.ZERO).y
	for s: float in [1.0, -1.0]:
		# (his fingertips on the table and not in it: the more they're bent, the
		# higher his palm)
		var palm := clampf(-(h[s][2] as Vector3).normalized().y, 0.0, 1.0)
		var least := top + lerpf(0.030, FLAT + 0.042 * maxf(h[s][3], 0.0) + 0.05 * maxf(0.0, -(h[s][1] as Vector3).normalized().y - 0.05), palm)
		var over := (h[s][0] as Vector3).y - least
		h[s][0].y = least + 0.5 * (over + sqrt(over * over + 0.00005))
		for k in 3:
			var v: Vector3 = h[s][k]
			if k > 0:
				v = v.normalized()
			out.append_array([v.x, v.y, v.z])
		out.append(h[s][3])
	out.append_array([deg_to_rad(head.x), deg_to_rad(head.y), bow, deg_to_rad(turn), cards])
	return out


func _in_world(p: Vector3) -> Vector3:
	return _me().affine_inverse() * p


# ---------------------------------------------------------------- his hands

func pose(delta: float) -> void:
	if m.rig == null:
		return
	if _pack != null:
		_pack.global_transform = _pack_at(_me())
	match phase:
		PACK_OFF, PACK_ON:
			_pack_hands()
		DOWN, UP:
			for s in ["l", "r"]:
				_hands.on(s, "cards", _lies(1.0 if s == "l" else -1.0), 0.5)
		PLAY:
			# (where the cards are now: they've moved since `tick`. A move he was
			# given since then waits for the next one.)
			var x := _x.duplicate()
			if not _new or _x.is_empty():
				x = _wants()
				for i in 20:
					x[i] += _rem[i] if i < _rem.size() else 0.0
			for k in 2:
				var o := k * 10
				_hands.on("l" if k == 0 else "r", "cards", [Vector3(x[o], x[o + 1], x[o + 2]), Vector3(x[o + 3], x[o + 4], x[o + 5]).normalized(), Vector3(x[o + 6], x[o + 7], x[o + 8]).normalized(), clampf(x[o + 9], 0.0, 1.0)], 0.5)
		_:
			_hands.free_up(["l", "r"])
	_hands.apply(m.rig, delta, _elbows())


func _elbows() -> Dictionary:
	return {"cards": Vector3(0.62, -0.75, -0.25), "strap": Vector3(0.45, -1.0, 0.1), "rest": Vector3(0.8, -0.35, -0.5),
		"pack": Vector3(0.45, -1.0, 0.1).slerp(Vector3(0.4, -0.35, -0.85), smoothstep(0.1, 0.6, _off()))}


func clear() -> void:
	if table != null and is_instance_valid(table):
		table.lift[seat] = 0.0
	super()
