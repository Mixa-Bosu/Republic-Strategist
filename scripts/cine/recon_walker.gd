class_name ReconWalker
extends Node3D
## A one-man recon walker: an open cab on two long legs that bend backwards,
## a cannon under its chin and a clone in the saddle. All of it is built here
## (no model file), and it walks by the clock alone: walk(t) puts every part of
## it where it is at that second, so a scene can hold it, replay it or jump in.
##
##   var w := ReconWalker.make()
##   w.transform = ...            # where it sets out: +z the way it goes
##   w.walk(t)                    # t = 0: its right foot comes down, the ankle over the origin
##
## Space: metres, y = 0 the deck, +z ahead, +x its own left. The node stays
## where it was put, the walker goes along its +z (gone(t) says how far), and
## a foot that stands does not move at all.
##
## A leg is three bones: the thigh runs back from the hip to the knee, the
## shank down to the hock, the shin forward and down to the ankle. Where the
## foot is and how the shin leans is known at any moment (the tables below);
## hip, knee and hock are then two bones to solve.

## Its bones: thigh, shank, shin, instep (ankle to ball), and the two of a toe.
const THIGH := 0.75
const SHANK := 0.83
const SHIN := 0.80
const INSTEP := 0.474
const TOE := 0.21
## Its hips and its feet, out from the middle.
const HIP_X := 0.45
const TRACK := 0.46
## How far a toe's tip is ahead of the ankle of a foot that stands flat.
const REACH := 0.824
const TOES_OUT := 4.0

## One round of its walk (seconds) and the ground it covers in it (metres).
const CYCLE := 1.46
const STRIDE := 3.46
## How much of a round a foot is on the deck.
const STANDS := 0.63

## The tables: [share of a round since the foot came down, value].
## How the shin leans: degrees it points below level (more than 90: backwards).
const LEANS := [[0.0, 44.0], [0.07, 43.0], [0.14, 46.0], [0.21, 54.5], [0.28, 67.0], [0.35, 81.0], [0.42, 93.0], [0.49, 101.5], [0.56, 105.5], [0.63, 103.0], [0.68, 95.0], [0.74, 78.0], [0.80, 57.0],
	[0.86, 38.0], [0.91, 30.5], [0.95, 33.0], [1.0, 44.0]]
## The instep, the same way.
const INSTEPS := [[0.0, 28.0], [0.035, 28.0], [0.24, 28.0], [0.31, 31.5], [0.38, 39.5], [0.45, 52.0], [0.52, 68.0], [0.58, 84.0], [0.63, 95.0], [0.67, 95.0], [0.71, 80.0], [0.755, 56.0], [0.80, 32.0], [0.845, 15.0],
	[0.885, 11.0], [0.925, 15.0], [0.965, 23.5], [1.0, 28.0]]
## The toes: the bone at the ball, and the claw.
const TOES := [[0.0, -9.0], [0.02, -4.0], [0.045, 4.0], [0.54, 4.0], [0.59, 12.0], [0.63, 27.0], [0.67, 40.0], [0.71, 62.0], [0.755, 84.0], [0.80, 94.0], [0.845, 84.0], [0.885, 62.0], [0.925, 33.0], [0.965, 6.0], [1.0, -9.0]]
const CLAWS := [[0.0, 8.0], [0.02, 13.0], [0.045, 20.95], [0.55, 20.95], [0.59, 23.0], [0.63, 34.0], [0.67, 60.0], [0.71, 95.0], [0.755, 122.0], [0.80, 126.0], [0.845, 108.0], [0.885, 82.0], [0.925, 50.0], [0.965, 22.0], [1.0, 8.0]]
## The ankle on its way through the air: [share of the round, metres ahead of
## where it stood, metres up]. It begins and ends where the standing foot has it.
const FLIES := [[0.67, 0.80, 0.815], [0.71, 1.12, 0.93], [0.76, 1.55, 0.97], [0.81, 2.06, 0.96], [0.86, 2.56, 0.93], [0.90, 2.92, 0.885], [0.935, 3.17, 0.755], [0.967, 3.35, 0.55]]
## How high the hips are over a step (from one foot coming down to the other).
const HIPS := [[0.0, 2.048], [0.07, 2.012], [0.14, 1.945], [0.27, 1.858], [0.38, 1.836], [0.52, 1.885], [0.68, 1.99], [0.82, 2.045], [0.93, 2.062], [1.0, 2.048]]
## How far behind the ankle that lands they are, as it lands.
const BEHIND := 0.11

const PAINT := Color("b4b5ae")
const PANEL := Color("83857f")
const STRIPE := Color("7a2c24")

var rider: TrooperRig                 ## the clone who rides it (null: nobody)
var seat: PilotSeat
var cab: Node3D
var _pelvis: Node3D
var _gun: Node3D
var _aerial: Node3D
var _bars: Node3D
var _legs := []                       # right, left: {the parts, "side"}
var _pistons := []                    # [barrel, rod, node, place on it, node, place on it, how long the barrel is]
var _seed := 0.0


static func make(with_rider := true, look := "", number := 0) -> ReconWalker:
	var w := ReconWalker.new()
	w._seed = float(number) * 7.3
	w._build()
	if with_rider:
		w._mount(look)
	w.walk(0.0)
	return w


# ---------------------------------------------------------------- its walk

## How far ahead of the node its hips are at `t`.
func gone(t: float) -> float:
	var step := t / (CYCLE * 0.5)
	# (it slows as a foot takes the load, and is carried on over it)
	return -BEHIND + STRIDE * t / CYCLE - 0.035 * sin(TAU * (step - 0.12)) - 0.035 * sin(TAU * 0.12)


## Where the walker is at `t`: under its hips, on the deck.
func at(t: float) -> Vector3:
	return transform * Vector3(0.0, 0.0, gone(t))


## Everything of it at `t`.
func walk(t: float) -> void:
	var hips := _hips_at(t)
	_pelvis.transform = hips
	var sits := _cab_at(t)
	cab.transform = sits
	# The gun keeps nearly level whatever the cab does, a moment late.
	_gun.rotation.x = deg_to_rad(-1.0 - 0.8 * _pitch(t) + 0.3 * (_pitch(t) - _pitch(t - 0.10)))
	_aerial.rotation = Vector3(deg_to_rad(9.0 - 1.6 * (_pitch(t - 0.13) - _pitch(t - 0.02))), 0.0, deg_to_rad(1.4 * (_roll(t - 0.16) - _roll(t))))
	for leg: Dictionary in _legs:
		_leg(leg, t, hips)
	for p: Array in _pistons:
		_piston(p)
	if rider != null:
		_ride(t)


## A foot at `t`: [its ankle, instep, toe and claw (degrees below level), the
## share of the round it is in, how far off the deck its sole is].
func foot(side: float, t: float) -> Array:
	var at_t := t / CYCLE + (0.5 if side > 0.0 else 0.0)
	var n := floorf(at_t)
	var p := at_t - n
	var here := _tread(side, n)
	var instep := _along(INSTEPS, p)
	var toe := _along(TOES, p)
	var claw := _along(CLAWS, p)
	if p <= STANDS:
		return [here + _aside(side, _stood(p)), instep, toe, claw, p, 0.0]
	# On its way to the next place: a smooth line from the way it left the deck
	# to the way it comes down on it.
	var next := _tread(side, n + 1.0)
	var over := next - here
	var a := _stood(STANDS)
	var line := [[STANDS, a.z, a.y]]
	for k: Array in FLIES:
		line.append(k)
	var b := _stood(0.0)
	line.append([1.0, STRIDE + b.z, b.y])
	var leaves := (a - _stood(STANDS - 0.02)) / 0.02
	var z := _through(line, 1, p, leaves.z, 1.4)
	var y := _through(line, 2, p, leaves.y, -5.6)
	var u := smoothstep(STANDS, 0.97, p)
	var x := lerpf(_aside(side, a).x, over.x + _aside(side, b).x, u)
	return [Vector3(here.x + x, y, here.z + z * over.z / STRIDE + (1.0 - over.z / STRIDE) * a.z * (1.0 - u)), instep, toe, claw, p, maxf(y - 0.31, 0.0)]


## Its toes point a little out: the foot is turned about the tip it stands on.
static func _aside(side: float, ankle: Vector3) -> Vector3:
	return Vector3((ankle.z - REACH) * sin(deg_to_rad(TOES_OUT * side)), ankle.y, ankle.z)


## Where a foot treads for the n-th time: over there, a little to one side or
## the other, a little longer or shorter.
func _tread(side: float, n: float) -> Vector3:
	var k := n * 2.0 + (0.0 if side < 0.0 else 1.0) + _seed
	return Vector3(side * (TRACK + 0.022 * sin(k * 2.4)), 0.0, (n - (0.5 if side > 0.0 else 0.0)) * STRIDE + 0.03 * sin(k * 1.7 + 0.6) - 0.03 * sin(_seed * 1.7 + 0.6))


## The ankle of a standing foot from the place it treads on: the tip of its toe
## stays, and the foot rolls up over it.
static func _stood(p: float) -> Vector3:
	var toe := deg_to_rad(_along(TOES, p))
	var claw := deg_to_rad(_along(CLAWS, p))
	var tip := Vector3(0.0, 0.0, REACH)
	if p < 0.05:
		# (it lands on the ball, its toes come down after)
		var flat := Vector2(TOE * (cos(deg_to_rad(4.0)) + cos(deg_to_rad(20.95))), TOE * (sin(deg_to_rad(4.0)) + sin(deg_to_rad(20.95))))
		tip = Vector3(0.0, flat.y - TOE * (sin(toe) + sin(claw)), REACH - flat.x + TOE * (cos(toe) + cos(claw)))
	var ball := tip + Vector3(0.0, TOE * (sin(toe) + sin(claw)), -TOE * (cos(toe) + cos(claw)))
	var instep := deg_to_rad(_along(INSTEPS, p))
	return ball + Vector3(0.0, INSTEP * sin(instep), -INSTEP * cos(instep))


## The hips: down as a leg takes the load, up over it, over to the side that
## stands and down on that side, turned with the leg that swings.
func _hips_at(t: float) -> Transform3D:
	var step := t / (CYCLE * 0.5)
	var k := floorf(step)
	var u := step - k
	var more := lerpf(_step_more(k), _step_more(k + 1.0), smoothstep(0.75, 1.0, u))
	var y := 1.955 + (_along(HIPS, u) - 1.955) * more
	var sway := cos(TAU * (t / CYCLE - 0.27))        # (1: over the right leg)
	var basis := Basis.from_euler(Vector3(deg_to_rad(0.45 * _pitch(t)), deg_to_rad(3.0 * sin(TAU * (t / CYCLE - 0.02))), deg_to_rad(_roll(t))))
	return Transform3D(basis, Vector3(-0.055 * sway, y, gone(t)))


func _step_more(k: float) -> float:
	return 1.0 + 0.09 * sin(k * 2.1 + _seed)


## Degrees its nose is down: up as the hips drop away under it, down as they come up.
func _pitch(t: float) -> float:
	var step := t / (CYCLE * 0.5)
	return -2.2 * cos(TAU * (step - 0.13)) - 0.6 * cos(2.0 * TAU * (step - 0.1)) + 0.4 * sin(TAU * step * 0.5 + _seed)


## Degrees its left hip is up: it drops over to the right leg as that takes the
## load, and hangs from it as the left one swings.
func _roll(t: float) -> float:
	var p := t / CYCLE
	return 2.6 * cos(TAU * (p - 0.17)) - 0.8 * cos(3.0 * TAU * (p - 0.06))


## The cab on its springs: it goes with the hips a moment late, and keeps more
## level than they do.
func _cab_at(t: float) -> Transform3D:
	var here := _hips_at(t)
	var y := 0.0
	var x := 0.0
	for i in 4:
		var was := _hips_at(t - 0.02 - 0.022 * i).origin
		y += was.y * 0.25
		x += was.x * 0.25
	var basis := Basis.from_euler(Vector3(deg_to_rad(_pitch(t)), 0.4 * here.basis.get_euler().y, deg_to_rad(0.45 * _roll(t - 0.06))))
	return Transform3D(basis, Vector3(x, lerpf(here.origin.y, y, 0.75), here.origin.z))


func _leg(leg: Dictionary, t: float, hips: Transform3D) -> void:
	var side: float = leg.side
	var f := foot(side, t)
	var ankle: Vector3 = f[0]
	var hip := hips * Vector3(side * HIP_X, 0.0, 0.0)
	# Its plane: through the hip and the ankle, along the way it goes.
	var ahead := Vector3(0.0, 0.0, 1.0)
	var out := ahead.cross(ankle - hip).normalized()
	var up := ahead.cross(out)
	var lean := deg_to_rad(_along(LEANS, float(f[4])))
	var shin := ahead * cos(lean) - up * sin(lean)
	var hock := ankle - shin * SHIN
	var d := hock - hip
	var far := clampf(d.length(), 0.2, (THIGH + SHANK) * 0.997)
	var way := d.normalized()
	var a := acos(clampf((THIGH * THIGH + far * far - SHANK * SHANK) / (2.0 * THIGH * far), -1.0, 1.0))
	# (the knee goes back)
	var thigh := way.rotated(out, a)
	if thigh.dot(ahead) > way.rotated(out, -a).dot(ahead):
		thigh = way.rotated(out, -a)
	var knee := hip + thigh * THIGH
	(leg.thigh as Node3D).transform = _bone(hip, thigh, out)
	(leg.shank as Node3D).transform = _bone(knee, (hock - knee).normalized(), out)
	(leg.shin as Node3D).transform = _bone(hock, shin, out)
	# The foot keeps upright whatever the leg does, its toes a little out.
	var turned := Basis(Vector3.UP, deg_to_rad(TOES_OUT * side))
	var back := (hip - ankle)
	var tilt := Basis(Vector3.BACK, clampf(-atan2(back.x, back.y), -0.3, 0.3) * smoothstep(STANDS, 0.77, float(f[4])) * (1.0 - smoothstep(0.84, 0.97, float(f[4]))))
	var foot_way := turned * tilt
	(leg.instep as Node3D).transform = Transform3D(foot_way * Basis(Vector3.RIGHT, deg_to_rad(f[1])), ankle)
	var ball := ankle + foot_way * (Basis(Vector3.RIGHT, deg_to_rad(f[1])) * Vector3(0.0, 0.0, INSTEP))
	for i in 3:
		var splay := float([-1, 0, 1][i])
		var big := 1.0 if i == 1 else 0.86
		var way_out := foot_way * Basis(Vector3.UP, deg_to_rad(splay * (25.0 + 4.0 * smoothstep(0.02, 0.10, float(f[4])) * (1.0 - smoothstep(0.55, 0.64, float(f[4]))))))
		var base := ball + foot_way * Vector3(splay * 0.098, 0.0, -0.012 * absf(splay))
		# (a shorter toe hangs a little lower on the ball, so that its claw stands on the deck too)
		base.y -= 0.0898 * (1.0 - big) * (1.0 - smoothstep(0.0, 0.1, float(f[5])))
		var one := way_out * Basis(Vector3.RIGHT, deg_to_rad(f[2]))
		var two := way_out * Basis(Vector3.RIGHT, deg_to_rad(f[3]))
		(leg.toes[i][0] as Node3D).transform = Transform3D(one.scaled_local(Vector3.ONE * big), base)
		(leg.toes[i][1] as Node3D).transform = Transform3D(two.scaled_local(Vector3.ONE * big), base + one * Vector3(0.0, 0.0, TOE * big))
	var under: MeshInstance3D = leg.under
	under.position = Vector3(ball.x, 0.007, ball.z)
	under.transparency = clampf(0.25 + float(f[5]) * 2.6, 0.0, 1.0)
	under.scale = Vector3.ONE * (1.0 + float(f[5]) * 0.8)


## A bone from `from` along `way`: its own +y runs down it, +x out to the left.
static func _bone(from: Vector3, way: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(out, way, out.cross(way)), from)


func _piston(p: Array) -> void:
	var a := (p[2] as Node3D).transform * (p[3] as Vector3)
	var b := (p[4] as Node3D).transform * (p[5] as Vector3)
	var out := (p[2] as Node3D).transform.basis.x.normalized()
	var way := (b - a).normalized()
	out = (out - way * out.dot(way)).normalized()
	(p[0] as Node3D).transform = _bone(a, way, out)
	(p[1] as Node3D).transform = _bone(b, -way, -out)


## A value of one of the tables: a soft line through its marks.
static func _along(keys: Array, p: float) -> float:
	var i := 0
	var n := keys.size()
	while i + 2 < n and p > float(keys[i + 1][0]):
		i += 1
	var x0 := float(keys[i][0])
	var x1 := float(keys[i + 1][0])
	var v0 := float(keys[i][1])
	var v1 := float(keys[i + 1][1])
	# (round and round: what comes before the first mark is the last but one)
	var w0 := float(keys[i - 1][0]) if i > 0 else float(keys[n - 2][0]) - 1.0
	var u0 := float(keys[i - 1][1]) if i > 0 else float(keys[n - 2][1])
	var w1 := float(keys[i + 2][0]) if i + 2 < n else 1.0 + float(keys[1][0])
	var u1 := float(keys[i + 2][1]) if i + 2 < n else float(keys[1][1])
	return _soft(p, x0, x1, v0, v1, _slope(w0, x0, x1, u0, v0, v1), _slope(x0, x1, w1, v0, v1, u1))


## The same through marks that begin and end at a given pace.
static func _through(keys: Array, what: int, p: float, m_in: float, m_out: float) -> float:
	var i := 0
	var n := keys.size()
	while i + 2 < n and p > float(keys[i + 1][0]):
		i += 1
	var m0 := m_in
	var m1 := m_out
	if i > 0:
		m0 = _slope(keys[i - 1][0], keys[i][0], keys[i + 1][0], keys[i - 1][what], keys[i][what], keys[i + 1][what])
	if i + 2 < n:
		m1 = _slope(keys[i][0], keys[i + 1][0], keys[i + 2][0], keys[i][what], keys[i + 1][what], keys[i + 2][what])
	return _soft(p, keys[i][0], keys[i + 1][0], keys[i][what], keys[i + 1][what], m0, m1)


static func _slope(x0: float, x1: float, x2: float, v0: float, v1: float, v2: float) -> float:
	var a := (v1 - v0) / (x1 - x0)
	var b := (v2 - v1) / (x2 - x1)
	if absf(a) < 0.0001 or absf(b) < 0.0001:
		return 0.0              # (level before it or after it: it stays level)
	return (a * (x2 - x1) + b * (x1 - x0)) / (x2 - x0)


static func _soft(x: float, x0: float, x1: float, v0: float, v1: float, m0: float, m1: float) -> float:
	var h := x1 - x0
	var u := clampf((x - x0) / h, 0.0, 1.0)
	var uu := u * u
	var uuu := uu * u
	return v0 * (2.0 * uuu - 3.0 * uu + 1.0) + m0 * h * (uuu - 2.0 * uu + u) + v1 * (3.0 * uu - 2.0 * uuu) + m1 * h * (uuu - uu)


# ---------------------------------------------------------------- the man on it

## The top of the saddle in the cab's space, and where his boots stand.
const SADDLE := Vector3(0.0, 0.66, -0.19)
const PEG := Vector3(0.222, 0.20, 0.205)
## Where the pistons from the hips have their upper end, on the engine's side.
const ENGINE := Vector3(0.200, 0.300, -0.300)

func _mount(look: String) -> void:
	rider = TrooperRig.create(1.8, Color.WHITE, look if look != "" else TrooperRig.look_for({"name": "Trooper", "rank": "private", "role": ""}), false)
	cab.add_child(rider)
	rider.position = SADDLE - Vector3(0.0, PilotSeat.SEAT_TOP, 0.0)
	seat = PilotSeat.on_rig(rider, cab)
	for s in ["l", "r"]:
		seat.hold(s, _bars.get_node("Grip" + s.to_upper()))
		var out := 1.0 if s == "l" else -1.0
		seat.press(s, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), PEG * Vector3(out, 1.0, 1.0)))
		seat.elbows[s] = 0.75


## He rides it as a man rides a horse: his back gives to every step, his head
## stays where he is looking.
func _ride(t: float) -> void:
	var late := _pitch(t - 0.09)
	seat.sway = Vector2(1.1 * _roll(t - 0.12), 7.0 - 1.1 * late)
	rider.head_nod = 3.0 + 0.6 * _pitch(t - 0.05) + 1.5 * sin(t * 0.7 + _seed)
	rider.head_turn = 9.0 * sin(t * 0.55 + _seed) + 3.0 * sin(t * 1.3)
	rider.head_tilt = -0.5 * _roll(t - 0.1)
	rider.chest_turn = 2.0 * sin(TAU * (t / CYCLE - 0.05))


# ---------------------------------------------------------------- how it is made

static var _made := {}                # part -> its mesh: two walkers share them


func _build() -> void:
	if _made.is_empty():
		_make_all()
	_pelvis = _part("pelvis", self)
	cab = _part("cab", self)
	_gun = _part("gun", cab, Vector3(0.0, -0.125, 0.790))
	_aerial = _part("aerial", cab, Vector3(0.0, 1.030, -0.560))
	_bars = _part("bars", cab, Vector3(0.0, 0.985, 0.375))
	for s in [["GripL", 1.0], ["GripR", -1.0]]:
		# (the middle of the fist, +y up the grip to his thumb)
		var g := Node3D.new()
		g.name = s[0]
		g.transform = Transform3D(_grip_way(s[1]), _grip_at(s[1]))
		_bars.add_child(g)
	for side in [-1.0, 1.0]:
		var leg := {"side": side}
		for part in ["thigh", "shank", "shin", "instep"]:
			leg[part] = _part(part, self)
		leg["toes"] = []
		for i in 3:
			leg.toes.append([_part("toe" if i == 1 else "toe_side", self), _part("claw" if i == 1 else "claw_side", self)])
		var under := MeshInstance3D.new()
		under.mesh = _made["under"]
		under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(under)
		leg["under"] = under
		_legs.append(leg)
		# The pistons that work the leg: from bone to bone, on the inside of each bend.
		for p: Array in [["thigh", Vector3(0.0, 0.25, -0.135), "shank", Vector3(0.0, 0.30, -0.085), "ram"], ["shank", Vector3(0.0, 0.50, -0.075), "shin", Vector3(0.0, 0.27, -0.072), "ram_thin"],
				["shin", Vector3(0.0, 0.50, 0.062), "instep", Vector3(0.0, 0.075, -0.05), "ram_heel"]]:
			_pistons.append([_part(p[4], self), _part(p[4] + "_rod", self), leg[p[0]], p[1], leg[p[2]], p[3]])
		_pistons.append([_part("ram_hip", self), _part("ram_hip_rod", self), leg.thigh, Vector3(0.0, 0.155, 0.105), cab, ENGINE * Vector3(side, 1.0, 1.0)])


func _part(called: String, up: Node3D, where := Vector3.ZERO) -> Node3D:
	var m := MeshInstance3D.new()
	m.name = called.to_pascal_case()
	m.mesh = _made[called]
	m.position = where
	up.add_child(m, true)
	return m


static func _grip_at(side: float) -> Vector3:
	return Vector3(side * 0.262, 0.034, -0.030)


static func _grip_way(side: float) -> Basis:
	# (out to the side, the ends a little down and back to him)
	return Basis(Vector3.UP, side * deg_to_rad(16.0)) * Basis(Vector3.BACK, side * deg_to_rad(80.0))


static func _make_all() -> void:
	for part in ["pelvis", "cab", "gun", "aerial", "bars", "thigh", "shank", "shin", "instep", "toe", "claw", "toe_side", "claw_side", "ram", "ram_rod", "ram_thin", "ram_thin_rod", "ram_heel", "ram_heel_rod", "ram_hip", "ram_hip_rod"]:
		var f := Forge.new()
		match part:
			"pelvis": _make_pelvis(f)
			"cab": _make_cab(f)
			"gun": _make_gun(f)
			"aerial": _make_aerial(f)
			"bars": _make_bars(f)
			"thigh": _make_thigh(f)
			"shank": _make_shank(f)
			"shin": _make_shin(f)
			"instep": _make_instep(f)
			"toe": _make_toe(f)
			"claw": _make_claw(f)
			"toe_side": _make_toe_side(f)
			"claw_side": _make_claw_side(f)
			"ram": _make_ram(f, 0.031, 0.325)
			"ram_rod": _make_rod(f, 0.017, 0.41)
			"ram_thin": _make_ram(f, 0.024, 0.29)
			"ram_thin_rod": _make_rod(f, 0.013, 0.36)
			"ram_hip": _make_ram(f, 0.020, 0.20)
			"ram_hip_rod": _make_rod(f, 0.012, 0.275)
			"ram_heel": _make_ram(f, 0.019, 0.15)
			"ram_heel_rod": _make_rod(f, 0.010, 0.19)
		_made[part] = f.done()
	_made["under"] = _dark_under()


# (sideways: a round part whose axis runs out to the side)
const ACROSS := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
# (a round part whose axis runs ahead)
const AHEAD := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))


## A joint: a disc across the leg, stepped rings on either face of it, bolts.
static func _joint(f: Forge, where: Vector3, r: float, half: float, bolts: int, rim := "dark") -> void:
	f.turned([[r * 0.80, -half + 0.004], [r * 0.95, -half + 0.004], [r, -half + 0.012], [r, half - 0.012], [r * 0.95, half - 0.004], [r * 0.80, half - 0.004]], Transform3D(ACROSS, where), rim, 28, 0.9)
	for s in [-1.0, 1.0]:
		var cap := Transform3D(ACROSS if s > 0.0 else ACROSS * Basis(Vector3.RIGHT, PI), where)
		f.turned([[r * 0.82, half - 0.012], [r * 0.80, half - 0.010], [r * 0.60, half - 0.006], [r * 0.58, half + 0.006], [r * 0.42, half + 0.010], [r * 0.40, half + 0.002], [r * 0.20, half + 0.002], [r * 0.18, half + 0.012], [0.0, half + 0.014]], cap, "dark" if rim != "dark" else "steel", 24, 0.85)
		for i in bolts:
			var a := TAU * i / bolts
			f.turned([[0.0075, half - 0.010], [0.0075, half + 0.002], [0.0, half + 0.002]], cap.translated_local(Vector3(cos(a), 0.0, sin(a)) * r * 0.71), "steel", 6, 1.0)


static func _make_thigh(f: Forge) -> void:
	# A square beam between thin plates, from the disc at the hip to the knee.
	f.loft_y([[0.08, 0.046, 0.062, 0.0], [0.16, 0.050, 0.066, 0.0], [0.56, 0.048, 0.054, 0.0], [THIGH - 0.03, 0.044, 0.048, 0.0]], 0.012, Transform3D.IDENTITY, "dark", 0.78)
	for s in [-1.0, 1.0]:
		f.plate([Vector2(-0.066, 0.13), Vector2(0.066, 0.13), Vector2(0.074, 0.22), Vector2(0.058, 0.58), Vector2(0.036, 0.655), Vector2(-0.036, 0.655), Vector2(-0.058, 0.58), Vector2(-0.074, 0.22)], 0.016, 0.004, Transform3D(Basis.IDENTITY, Vector3(s * 0.057, 0.0, 0.0)), "steel", 0.62)
		f.box(Vector3(0.008, 0.26, 0.050), Transform3D(Basis.IDENTITY, Vector3(s * 0.066, 0.38, 0.0)), "dark", 0.003, 0.62)
		for y in [0.19, 0.59]:
			f.turned([[0.010, 0.0], [0.010, 0.006], [0.0, 0.006]], Transform3D(ACROSS if s > 0.0 else ACROSS * Basis(Vector3.RIGHT, PI), Vector3(s * 0.064, y, 0.0)), "steel", 6, 1.0)
	_joint(f, Vector3.ZERO, 0.160, 0.062, 8, "paint")
	_joint(f, Vector3(0.0, THIGH, 0.0), 0.102, 0.072, 6)
	# A cap of plate over the knee, on the side it leads with.
	var arc := []
	for i in 8:
		var a := deg_to_rad(lerpf(-62.0, 50.0, i / 7.0))
		arc.append(Vector2(sin(a), cos(a)))
	f.strap(arc, 0.116, 0.014, 0.094, Transform3D(Basis.IDENTITY, Vector3(0.0, THIGH, 0.0)), "paint", 0.95)
	_lug(f, Vector3(0.0, 0.25, -0.135), 0.024)
	_lug(f, Vector3(0.0, 0.155, 0.105), 0.022)
	f.pipe([Vector3(-0.030, 0.06, 0.130), Vector3(-0.036, 0.20, 0.090), Vector3(-0.034, 0.42, 0.074), Vector3(-0.030, 0.62, 0.072), Vector3(-0.024, 0.74, 0.112), Vector3(-0.020, 0.83, 0.080)], 0.009, "rubber", 8)


static func _make_shank(f: Forge) -> void:
	# A short square block under the knee, thin rods down to a second one.
	f.loft_y([[0.05, 0.040, 0.050, 0.0], [0.09, 0.050, 0.060, 0.0], [0.30, 0.050, 0.058, 0.0], [0.33, 0.042, 0.050, 0.0]], 0.010, Transform3D.IDENTITY, "dark", 0.80)
	f.loft_y([[0.28, 0.030, 0.034, 0.006], [0.60, 0.030, 0.034, 0.006]], 0.008, Transform3D.IDENTITY, "steel", 0.62)
	f.loft_y([[0.53, 0.044, 0.050, 0.0], [0.56, 0.052, 0.060, 0.0], [0.72, 0.050, 0.062, 0.0], [SHANK - 0.02, 0.042, 0.054, 0.0]], 0.010, Transform3D.IDENTITY, "dark", 0.80)
	for s in [-1.0, 1.0]:
		f.plate([Vector2(-0.044, 0.10), Vector2(0.050, 0.10), Vector2(0.056, 0.20), Vector2(0.046, 0.40), Vector2(0.020, 0.46), Vector2(-0.026, 0.46), Vector2(-0.044, 0.40)], 0.013, 0.004, Transform3D(Basis.IDENTITY, Vector3(s * 0.056, 0.0, 0.0)), "steel", 0.66)
		f.plate([Vector2(-0.048, 0.60), Vector2(0.050, 0.60), Vector2(0.050, 0.69), Vector2(-0.048, 0.73)], 0.010, 0.003, Transform3D(Basis.IDENTITY, Vector3(s * 0.057, 0.0, 0.0)), "steel", 0.66)
		f.rod(Vector3(s * 0.030, 0.28, 0.050), Vector3(s * 0.030, 0.60, 0.048), 0.010, "bright", 10)
		f.box(Vector3(0.006, 0.12, 0.030), Transform3D(Basis.IDENTITY, Vector3(s * 0.063, 0.25, 0.004)), "rubber", 0.002, 0.8)
	f.box(Vector3(0.090, 0.040, 0.036), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.215, 0.066)), "panel", 0.007, 0.85)
	_lug(f, Vector3(0.0, 0.30, -0.085), 0.024)
	_lug(f, Vector3(0.0, 0.50, -0.075), 0.020)
	f.pipe([Vector3(-0.034, 0.02, 0.096), Vector3(-0.046, 0.14, 0.074), Vector3(-0.048, 0.36, 0.040), Vector3(-0.050, 0.60, 0.066), Vector3(-0.044, 0.75, 0.076), Vector3(-0.036, 0.85, 0.105)], 0.008, "rubber", 8)


static func _make_shin(f: Forge) -> void:
	# The hock's disc sits in a square head; under it a flat shin with a long
	# slot through either side.
	_joint(f, Vector3.ZERO, 0.108, 0.074, 6)
	f.loft_y([[-0.075, 0.046, 0.060, -0.010], [-0.03, 0.054, 0.086, -0.008], [0.10, 0.054, 0.086, -0.004], [0.22, 0.046, 0.070, 0.0], [0.64, 0.038, 0.048, 0.0], [SHIN - 0.05, 0.038, 0.044, 0.0], [SHIN, 0.030, 0.036, 0.0]], 0.012, Transform3D.IDENTITY, "dark", 0.76)
	for s in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.BACK, s * deg_to_rad(1.1)), Vector3(s * 0.055, 0.0, 0.0))
		f.plate([Vector2(-0.080, 0.125), Vector2(0.074, 0.125), Vector2(0.066, 0.24), Vector2(-0.066, 0.24)], 0.010, 0.003, side, "steel", 0.66)
		f.plate([Vector2(-0.047, 0.62), Vector2(0.047, 0.62), Vector2(0.044, 0.72), Vector2(-0.044, 0.72)], 0.010, 0.003, side, "steel", 0.66)
		for e in [-1.0, 1.0]:
			f.plate([Vector2(e * 0.052 - 0.012, 0.24), Vector2(e * 0.052 + 0.012, 0.24), Vector2(e * 0.038 + 0.010, 0.62), Vector2(e * 0.038 - 0.010, 0.62)], 0.010, 0.003, side, "steel", 0.66)
		f.box(Vector3(0.004, 0.37, 0.052), side.translated_local(Vector3(-s * 0.006, 0.43, 0.0)), "rubber", 0.001, 0.6)
	f.loft_y([[0.02, 0.040, 0.010, -0.092], [0.05, 0.046, 0.014, -0.094], [0.19, 0.040, 0.013, -0.080], [0.22, 0.032, 0.008, -0.074]], 0.006, Transform3D.IDENTITY, "paint", 0.95)
	_lug(f, Vector3(0.0, 0.27, -0.072), 0.020)
	_lug(f, Vector3(0.0, 0.50, 0.062), 0.016)
	f.pipe([Vector3(0.036, 0.04, 0.090), Vector3(0.040, 0.18, 0.082), Vector3(0.036, 0.38, 0.062), Vector3(0.032, 0.60, 0.052), Vector3(0.030, 0.72, 0.058), Vector3(0.024, 0.83, 0.052)], 0.007, "rubber", 8)


## The foot from the ankle to the ball, +z along it. Flat on the deck it slopes
## down 28 degrees: its sole and its heel are cut for that.
static func _make_instep(f: Forge) -> void:
	_joint(f, Vector3.ZERO, 0.060, 0.080, 0)
	var flat := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)), Vector3.ZERO)     # (level when the foot stands)
	# A square block with cheeks on either side of the ankle, wider to the ball.
	for s in [-1.0, 1.0]:
		f.plate([Vector2(-0.062, -0.060), Vector2(0.14, -0.066), Vector2(0.16, 0.012), Vector2(0.075, 0.058), Vector2(-0.040, 0.058), Vector2(-0.066, 0.020)], 0.024, 0.006, Transform3D(Basis.IDENTITY, Vector3(s * 0.060, 0.0, 0.0)), "dark", 0.85)
	f.loft_z([[0.045, 0.050, 0.050, -0.020], [0.10, 0.066, 0.054, -0.014], [0.20, 0.074, 0.050, -0.006], [0.32, 0.088, 0.042, 0.0], [INSTEP - 0.02, 0.112, 0.032, 0.0]], 0.012, Transform3D.IDENTITY, "dark", 0.74)
	f.loft_z([[0.13, 0.044, 0.006, 0.046], [0.15, 0.052, 0.010, 0.046], [0.32, 0.062, 0.010, 0.044], [0.39, 0.066, 0.008, 0.036]], 0.005, Transform3D.IDENTITY, "steel", 0.72)
	f.box(Vector3(0.018, 0.010, 0.17), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.058, 0.24)), "rubber", 0.003, 0.8)
	_joint(f, Vector3(0.0, 0.0, INSTEP), 0.050, 0.135, 0)
	# The heel: a short block back and down to a pad on the deck.
	f.loft_y([[-0.268, 0.030, 0.026, -0.118], [-0.20, 0.030, 0.030, -0.108], [-0.09, 0.034, 0.036, -0.060], [-0.02, 0.034, 0.036, -0.012]], 0.008, flat, "dark", 0.75)
	f.loft_z([[-0.200, 0.026, 0.012, 0.0], [-0.18, 0.042, 0.022, 0.006], [-0.10, 0.048, 0.028, 0.010], [-0.055, 0.036, 0.016, -0.002]], 0.008, flat * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.281, 0.0)), "steel", 0.7)
	_lug(f, Vector3(0.0, 0.075, -0.05), 0.016)


## The middle toe is narrow and long.
static func _make_toe(f: Forge) -> void:
	f.loft_z([[-0.030, 0.026, 0.028, 0.0], [0.0, 0.034, 0.046, -0.006], [0.10, 0.032, 0.044, -0.010], [0.17, 0.030, 0.040, -0.008], [TOE, 0.024, 0.028, 0.0]], 0.010, Transform3D.IDENTITY, "dark", 0.74)
	f.loft_z([[0.030, 0.014, 0.006, 0.040], [0.05, 0.018, 0.010, 0.040], [0.150, 0.016, 0.010, 0.036], [0.170, 0.012, 0.005, 0.034]], 0.004, Transform3D.IDENTITY, "steel", 0.8)
	f.turned([[0.026, -0.036], [0.036, -0.032], [0.036, 0.032], [0.026, 0.036]], Transform3D(ACROSS, Vector3(0.0, 0.0, TOE)), "steel", 16, 0.85)


## Its claw: the sole lies flat on the deck when it slopes down 21 degrees.
static func _make_claw(f: Forge) -> void:
	_claw(f, [[-0.030, 0.022, -0.058, 0.018], [0.0, 0.032, -0.0745, 0.038], [0.06, 0.032, -0.0752, 0.032], [0.12, 0.024, -0.0752, 0.000], [0.165, 0.014, -0.0752, -0.036], [0.196, 0.004, -0.0752, -0.068]], 0.008, "steel", 0.74)


## The two beside it are broad, with a plate let into the top.
static func _make_toe_side(f: Forge) -> void:
	f.loft_z([[-0.030, 0.036, 0.026, 0.0], [0.0, 0.056, 0.042, -0.006], [0.09, 0.082, 0.040, -0.010], [0.17, 0.094, 0.036, -0.008], [TOE + 0.004, 0.092, 0.024, 0.0]], 0.010, Transform3D.IDENTITY, "dark", 0.76)
	f.loft_z([[0.022, 0.034, 0.006, 0.034], [0.04, 0.043, 0.009, 0.034], [0.155, 0.071, 0.009, 0.026], [0.178, 0.064, 0.005, 0.024]], 0.005, Transform3D.IDENTITY, "paint", 0.95)
	f.turned([[0.022, -0.092], [0.030, -0.088], [0.030, 0.088], [0.022, 0.092]], Transform3D(ACROSS, Vector3(0.0, 0.0, TOE)), "steel", 14, 0.85)


static func _make_claw_side(f: Forge) -> void:
	_claw(f, [[-0.030, 0.082, -0.058, 0.010], [0.0, 0.092, -0.0745, 0.024], [0.06, 0.092, -0.0752, 0.012], [0.12, 0.074, -0.0752, -0.014], [0.165, 0.050, -0.0752, -0.040], [0.196, 0.026, -0.0752, -0.062]], 0.008, "dark", 0.80)
	var flat := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.95)), Vector3.ZERO)
	f.loft_z([[0.012, 0.066, 0.006, 0.022], [0.03, 0.074, 0.008, 0.018], [0.10, 0.062, 0.008, -0.002], [0.13, 0.048, 0.005, -0.016]], 0.004, flat, "paint", 0.95)


## Rows in the deck's own directions: [ahead, half as wide, sole, top].
static func _claw(f: Forge, rows: Array, cut: float, kind: String, light: float) -> void:
	var rings := []
	for r: Array in rows:
		rings.append([r[0], r[1], (float(r[3]) - float(r[2])) * 0.5, (float(r[3]) + float(r[2])) * 0.5])
	f.loft_z(rings, cut, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20.95)), Vector3.ZERO), kind, light)


static func _lug(f: Forge, where: Vector3, r: float) -> void:
	for s in [-1.0, 1.0]:
		f.turned([[0.0, -0.006], [r * 0.9, -0.006], [r, -0.003], [r, 0.003], [r * 0.9, 0.006], [0.0, 0.006]], Transform3D(ACROSS, where + Vector3(s * r * 1.25, 0.0, 0.0)), "dark", 14, 0.85)
		var root := Vector3(0.0, 0.0, -where.z)
		f.box(Vector3(0.012, r * 1.5, absf(where.z) * 0.75), Transform3D(Basis.IDENTITY, where + Vector3(s * r * 1.25, 0.0, 0.0) + root * 0.40), "dark", 0.003, 0.75)
	f.turned([[r * 0.42, -r * 1.55], [r * 0.42, r * 1.55]], Transform3D(ACROSS, where), "steel", 10, 1.0)


static func _make_ram(f: Forge, r: float, long: float) -> void:
	f.turned([[0.0, -r * 0.8], [r * 0.75, -r * 0.7], [r, -r * 0.2], [r, r * 0.8], [r * 1.12, r], [r * 1.12, r + 0.018], [r, r + 0.026], [r, long - 0.03], [r * 1.16, long - 0.026], [r * 1.16, long - 0.004], [r * 0.8, long], [0.0, long]],
		Transform3D.IDENTITY, "steel", 16, 0.82)


static func _make_rod(f: Forge, r: float, long: float) -> void:
	f.turned([[0.0, -r * 1.2], [r * 1.5, -r * 0.9], [r * 1.5, r * 1.6], [r, r * 2.0], [r, long], [0.0, long]], Transform3D.IDENTITY, "bright", 12, 1.0)


## The waist: a round drum across under the body, ringed and stepped down to
## the disc each leg hangs on.
static func _make_pelvis(f: Forge) -> void:
	f.turned([[0.0, -0.392], [0.082, -0.392], [0.086, -0.386], [0.086, -0.352], [0.100, -0.348], [0.100, -0.318], [0.112, -0.312], [0.112, -0.292], [0.104, -0.288], [0.104, -0.276], [0.138, -0.262], [0.146, -0.250], [0.146, -0.150], [0.138, -0.140], [0.128, -0.136],
		[0.128, 0.136], [0.138, 0.140], [0.146, 0.150], [0.146, 0.250], [0.138, 0.262], [0.104, 0.276], [0.104, 0.288], [0.112, 0.292], [0.112, 0.312], [0.100, 0.318], [0.100, 0.348], [0.086, 0.352], [0.086, 0.386], [0.082, 0.392], [0.0, 0.392]], Transform3D(ACROSS, Vector3.ZERO), "steel", 32, 0.70)
	for x in [-0.09, -0.03, 0.03, 0.09]:
		f.turned([[0.126, -0.010], [0.134, -0.008], [0.134, 0.008], [0.126, 0.010]], Transform3D(ACROSS, Vector3(x, 0.0, 0.0)), "dark", 32, 0.75)
	# (what the body stands on)
	f.loft_y([[0.06, 0.12, 0.11, 0.02], [0.125, 0.10, 0.12, 0.04], [0.17, 0.085, 0.12, 0.07]], 0.02, Transform3D.IDENTITY, "dark", 0.65)
	for s in [-1.0, 1.0]:
		f.slab([Vector3(s * 0.205, 0.150, 0.075), Vector3(s * 0.165, 0.075, 0.146), Vector3(s * 0.185, -0.095, 0.150), Vector3(s * 0.225, -0.030, 0.166), Vector3(s * 0.250, 0.075, 0.146)], 0.012, 0.003, Vector3(0.0, 0.2, 1.0), "paint", 0.92)
		f.pipe([Vector3(s * 0.08, 0.10, -0.12), Vector3(s * 0.15, 0.04, -0.175), Vector3(s * 0.24, -0.05, -0.165), Vector3(s * 0.31, -0.06, -0.115)], 0.011, "rubber", 8)


## The body, no wider than it must be to sit astride: the fairing before him,
## a tank between his knees, the saddle, a frame at his back, the engine under it.
static func _make_cab(f: Forge) -> void:
	_fairing(f)
	# The tank, and the frame under it with a round port in either side.
	f.loft_z([[-0.13, 0.076, 0.085, 0.530], [-0.06, 0.092, 0.100, 0.545], [0.08, 0.108, 0.130, 0.590], [0.26, 0.112, 0.155, 0.650], [0.40, 0.098, 0.160, 0.690], [0.52, 0.076, 0.140, 0.720]], 0.030, Transform3D.IDENTITY, "paint", 0.92)
	f.loft_y([[0.10, 0.086, 0.150, 0.100], [0.17, 0.104, 0.200, 0.110], [0.40, 0.106, 0.260, 0.130], [0.54, 0.080, 0.270, 0.120]], 0.022, Transform3D.IDENTITY, "panel", 0.80)
	f.box(Vector3(0.030, 0.012, 0.34), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-17.0)), Vector3(0.0, 0.782, 0.20)), "stripe", 0.004, 0.95)
	for s in [-1.0, 1.0]:
		var out := ACROSS if s > 0.0 else ACROSS * Basis(Vector3.RIGHT, PI)
		f.turned([[0.076, -0.01], [0.076, 0.010], [0.068, 0.014], [0.058, 0.012], [0.054, 0.002], [0.0, 0.002]], Transform3D(out, Vector3(s * 0.104, 0.345, 0.285)), "dark", 24, 0.8)
		f.box(Vector3(0.010, 0.050, 0.10), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(s * 0.108, 0.54, 0.21)), "steel", 0.003, 0.9)
		f.box(Vector3(0.006, 0.030, 0.07), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(s * 0.113, 0.54, 0.21)), "dial", 0.002, 0.7)
		# The pegs his boots stand on.
		f.rod(Vector3(s * 0.08, 0.175, PEG.z - 0.015), Vector3(s * 0.272, 0.178, PEG.z - 0.015), 0.013, "steel", 10)
		f.box(Vector3(0.10, 0.016, 0.20), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), PEG * Vector3(s, 1.0, 1.0) + Vector3(0.0, -0.011, -0.03)), "dark", 0.004, 0.8)
		for i in 5:
			f.box(Vector3(0.09, 0.008, 0.010), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), PEG * Vector3(s, 1.0, 1.0) + Vector3(0.0, 0.0 - (i - 2) * 0.0055, (i - 2) * 0.038 - 0.03)), "rubber", 0.002, 0.9)
		# The shell down its side, behind his leg.
		var arc := []
		for i in 15:
			var a := deg_to_rad(lerpf(-14.0, 97.0, i / 14.0))
			arc.append(Vector2(sin(a), cos(a)))
		f.strap(arc, 0.435, 0.018, 0.130, Transform3D(Basis.IDENTITY, Vector3(s * 0.170, 0.145, -0.40)), "paint", 0.95)
		f.strap(arc, 0.418, 0.024, 0.020, Transform3D(Basis.IDENTITY, Vector3(s * 0.232, 0.145, -0.40)), "panel", 0.85)
		for e in [Vector2(-0.02, 0.50), Vector2(-0.30, 0.50)]:
			f.box(Vector3(0.10, 0.022, 0.035), Transform3D(Basis.IDENTITY, Vector3(s * 0.11, e.y - 0.04, e.x)), "dark", 0.005, 0.7)
	# The saddle: long, flat and black, up a little at its end.
	f.loft_z([[-0.455, 0.070, 0.022, 0.668], [-0.42, 0.098, 0.034, 0.655], [-0.28, 0.112, 0.036, 0.632], [-0.06, 0.106, 0.036, 0.626], [0.03, 0.082, 0.032, 0.634], [0.075, 0.056, 0.020, 0.642]], 0.018, Transform3D.IDENTITY, "leather", 0.9)
	f.loft_z([[-0.46, 0.085, 0.030, 0.612], [-0.28, 0.104, 0.030, 0.582], [-0.02, 0.092, 0.026, 0.580]], 0.012, Transform3D.IDENTITY, "panel", 0.85)
	# The frame at his back: two posts that lean in to each other, open between
	# them, a lamp at either corner.
	for s in [-1.0, 1.0]:
		f.slab([Vector3(s * 0.118, 0.600, -0.440), Vector3(s * 0.112, 0.600, -0.520), Vector3(s * 0.078, 1.000, -0.585), Vector3(s * 0.082, 1.000, -0.535)], 0.022, 0.004, Vector3(s, 0.0, 0.0), "paint", 0.95)
		f.box(Vector3(0.024, 0.026, 0.030), Transform3D(Basis.IDENTITY, Vector3(s * 0.090, 1.022, -0.560)), "tail", 0.005, 1.0)
	f.box(Vector3(0.200, 0.022, 0.062), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(4.0)), Vector3(0.0, 1.002, -0.560)), "paint", 0.005, 0.98)
	f.box(Vector3(0.180, 0.125, 0.020), Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Vector3(0.0, 0.715, -0.495)), "paint", 0.005, 0.9)
	f.box(Vector3(0.060, 0.030, 0.040), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.022, -0.560)), "dark", 0.006, 0.8)
	# The roll across behind it in its straps, a thin tube over that.
	var roll := Transform3D(ACROSS, Vector3(0.0, 0.560, -0.625))
	f.turned([[0.0, -0.150], [0.060, -0.150], [0.080, -0.140], [0.084, -0.120], [0.084, 0.120], [0.080, 0.140], [0.060, 0.150], [0.0, 0.150]], roll, "rubber", 24, 1.0)
	for x in [-0.095, 0.0, 0.095]:
		f.turned([[0.083, -0.016], [0.090, -0.013], [0.090, 0.013], [0.083, 0.016]], roll.translated_local(Vector3(0.0, x, 0.0)), "dark", 24, 0.95)
	f.turned([[0.0, -0.172], [0.022, -0.170], [0.024, -0.150], [0.019, -0.146], [0.019, 0.146], [0.024, 0.150], [0.022, 0.170], [0.0, 0.172]], Transform3D(ACROSS, Vector3(0.0, 0.676, -0.610)), "steel", 14, 0.85)
	f.box(Vector3(0.10, 0.10, 0.10), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.585, -0.515)), "dark", 0.010, 0.65)
	# The engine: a block with cooling ribs, a round cover on either side.
	f.loft_z([[-0.60, 0.090, 0.075, 0.335], [-0.565, 0.118, 0.105, 0.330], [-0.36, 0.124, 0.125, 0.315], [-0.16, 0.090, 0.110, 0.290]], 0.030, Transform3D.IDENTITY, "dark", 0.72)
	for i in 8:
		f.box(Vector3(0.262, 0.180, 0.010), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, 0.335, -0.575 + i * 0.028)), "steel", 0.003, 0.80 - 0.02 * i)
	for s in [-1.0, 1.0]:
		var out := ACROSS if s > 0.0 else ACROSS * Basis(Vector3.RIGHT, PI)
		f.turned([[0.112, -0.05], [0.112, 0.010], [0.104, 0.018], [0.080, 0.020], [0.076, 0.012], [0.050, 0.012], [0.046, 0.026], [0.0, 0.028]], Transform3D(out, Vector3(s * 0.110, 0.265, -0.250)), "dark", 26, 0.85)
		f.turned([[0.034, 0.0], [0.034, 0.080], [0.040, 0.084], [0.040, 0.108], [0.030, 0.114], [0.0, 0.114]], Transform3D(out, Vector3(s * 0.116, ENGINE.y, ENGINE.z)), "steel", 16, 0.85)
		f.pipe([Vector3(s * 0.09, 0.42, -0.42), Vector3(s * 0.14, 0.46, -0.46), Vector3(s * 0.15, 0.42, -0.53), Vector3(s * 0.12, 0.34, -0.60)], 0.012, "rubber", 8)


## The fairing: one tall narrow piece, its brow up at the bars and leaning
## back, a step in it over the blunt nose, two prongs down with a slot between
## them, and a big plate swept back from it on either side.
static func _fairing(f: Forge) -> void:
	f.loft_y([[0.30, 0.118, 0.060, 0.825], [0.34, 0.124, 0.066, 0.828], [0.64, 0.134, 0.072, 0.848], [0.70, 0.132, 0.082, 0.826], [0.80, 0.126, 0.082, 0.762], [1.18, 0.090, 0.056, 0.446], [1.25, 0.082, 0.046, 0.404], [1.33, 0.074, 0.038, 0.390]], 0.020, Transform3D.IDENTITY, "paint", 0.96)
	for s in [-1.0, 1.0]:
		f.loft_y([[-0.075, 0.020, 0.024, 0.800], [-0.02, 0.036, 0.046, 0.812], [0.33, 0.041, 0.060, 0.826]], 0.010, Transform3D(Basis.IDENTITY, Vector3(s * 0.084, 0.0, 0.0)), "paint", 0.95)
		# (up its edge to the point beside the bars, back to the point beside the seat)
		var front := Vector3(s * 0.146, 0.640, 0.800)
		var inner := Vector3(s * 0.296, 0.676, 0.468)
		f.slab([inner, Vector3(s * 0.432, 0.745, 0.110), Vector3(s * 0.325, 0.290, 0.385), Vector3(s * 0.325, 0.085, 0.385), Vector3(s * 0.135, -0.055, 0.815), Vector3(s * 0.128, 0.310, 0.842), front], 0.020, 0.005, Vector3(s, 0.0, 0.3), "paint", 0.94)
		f.slab([inner, front, Vector3(s * 0.112, 1.080, 0.505)], 0.018, 0.004, Vector3(s, 0.5, 0.3), "paint", 1.0)
		# (thin stays behind them)
		f.rod(Vector3(s * 0.09, 0.62, 0.42), Vector3(s * 0.315, 0.60, 0.40), 0.011, "steel", 8)
		f.rod(Vector3(s * 0.09, 0.24, 0.33), Vector3(s * 0.315, 0.20, 0.42), 0.011, "steel", 8)
	# The dark of the slot, and what runs down in it.
	f.box(Vector3(0.10, 0.30, 0.040), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.19, 0.785)), "rubber", 0.004, 0.6)
	f.turned([[0.0, -0.10], [0.026, -0.10], [0.026, 0.10], [0.034, 0.11], [0.034, 0.20], [0.0, 0.21]], Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, 0.822)), "dark", 14, 0.85)
	# The spine down the middle of it, with the stripe on it.
	f.loft_y([[0.375, 0.050, 0.016, 0.888], [0.64, 0.054, 0.016, 0.924], [0.70, 0.054, 0.016, 0.912], [0.80, 0.052, 0.016, 0.848]], 0.005, Transform3D.IDENTITY, "paint", 0.98)
	f.loft_y([[0.80, 0.056, 0.034, 0.852], [0.835, 0.056, 0.034, 0.826], [1.18, 0.046, 0.026, 0.508], [1.25, 0.042, 0.022, 0.452], [1.325, 0.038, 0.018, 0.432]], 0.006, Transform3D.IDENTITY, "paint", 0.98)
	f.loft_y([[0.395, 0.024, 0.004, 0.9075], [0.64, 0.026, 0.004, 0.9425], [0.70, 0.026, 0.004, 0.9305], [0.785, 0.026, 0.004, 0.8765]], 0.001, Transform3D.IDENTITY, "stripe", 0.95)
	f.loft_y([[0.815, 0.026, 0.004, 0.8775], [0.84, 0.026, 0.004, 0.8585], [1.18, 0.022, 0.004, 0.5365], [1.25, 0.020, 0.004, 0.4765], [1.31, 0.018, 0.004, 0.4545]], 0.001, Transform3D.IDENTITY, "stripe", 0.95)
	# A small square lamp low on it.
	f.box(Vector3(0.108, 0.056, 0.030), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.352, 0.896)), "dark", 0.005, 0.8)
	f.box(Vector3(0.090, 0.040, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.352, 0.910)), "lamp", 0.003, 1.0)
	# Behind the brow: the column his bars turn on, a few dials.
	f.loft_y([[0.72, 0.052, 0.050, 0.480], [0.90, 0.044, 0.044, 0.420], [0.975, 0.040, 0.036, 0.392]], 0.010, Transform3D.IDENTITY, "dark", 0.78)
	var board := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-34.0)), Vector3(0.0, 1.085, 0.452))
	f.box(Vector3(0.150, 0.105, 0.036), board, "dark", 0.008, 0.85)
	for i in 3:
		f.box(Vector3(0.036, 0.026, 0.006), board.translated_local(Vector3(-0.046 + i * 0.046, 0.014, -0.019)), ["dial", "dial", "dial_red"][i], 0.002, 1.0)
	# What the cannon turns on, under the prongs.
	f.turned([[0.0, -0.030], [0.046, -0.028], [0.050, -0.020], [0.050, 0.020], [0.040, 0.030], [0.032, 0.070], [0.0, 0.070]], Transform3D(Basis.IDENTITY, Vector3(0.0, -0.045, 0.790)), "steel", 18, 0.75)


## The bars: a grip for each fist standing out to the side from behind the
## brow, a lever before it, a shorter one under it.
static func _make_bars(f: Forge) -> void:
	f.turned([[0.0, -0.040], [0.034, -0.036], [0.038, 0.0], [0.034, 0.030], [0.0, 0.034]], Transform3D.IDENTITY, "steel", 18, 0.85)
	for s in [-1.0, 1.0]:
		var g := Transform3D(_grip_way(s), _grip_at(s))
		# (+y of a grip runs in to the middle)
		f.pipe([Vector3(0.0, 0.0, 0.0), Vector3(s * 0.045, 0.012, 0.020), Vector3(s * 0.105, 0.030, 0.014), g * Vector3(0.0, 0.105, 0.0), g * Vector3(0.0, 0.070, 0.0)], 0.012, "steel", 10)
		f.turned([[0.0, -0.092], [0.014, -0.092], [0.021, -0.088], [0.021, -0.076], [0.0165, -0.072], [0.0175, -0.036], [0.0165, 0.0], [0.0175, 0.036], [0.0165, 0.064], [0.022, 0.068], [0.022, 0.090], [0.012, 0.094], [0.0, 0.094]], g, "rubber", 14, 0.95)
		f.box(Vector3(0.036, 0.030, 0.036), g.translated_local(Vector3(0.0, 0.088, 0.0)), "dark", 0.005, 0.9)
		f.pipe([g * Vector3(0.0, 0.080, 0.012), g * Vector3(0.0, 0.050, 0.044), g * Vector3(0.0, -0.030, 0.048), g * Vector3(0.0, -0.070, 0.042)], 0.0050, "bright", 8)
		f.pipe([Vector3(s * 0.010, -0.050, 0.010), Vector3(s * 0.050, -0.052, 0.030), Vector3(s * 0.095, -0.040, 0.020), Vector3(s * 0.175, -0.040, 0.004)], 0.0085, "steel", 8)
		f.pipe([Vector3(s * 0.125, -0.040, 0.014), Vector3(s * 0.178, -0.040, 0.003)], 0.0125, "rubber", 10)


## The cannon on its round pivot, +z down the barrel and a little under level:
## long, thin and pointed, a short barrel under it, its rails out behind.
static func _make_gun(f: Forge) -> void:
	var low := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(6.5)), Vector3.ZERO)
	f.turned([[0.0, -0.080], [0.052, -0.080], [0.060, -0.072], [0.060, -0.030], [0.066, -0.026], [0.066, 0.026], [0.060, 0.030], [0.060, 0.072], [0.052, 0.080], [0.0, 0.080]], Transform3D(ACROSS, Vector3.ZERO), "dark", 24, 0.85)
	for s in [-1.0, 1.0]:
		f.turned([[0.034, 0.078], [0.030, 0.090], [0.0, 0.092]], Transform3D(ACROSS if s > 0.0 else ACROSS * Basis(Vector3.RIGHT, PI), Vector3.ZERO), "steel", 16, 0.95)
	f.loft_z([[0.03, 0.034, 0.040, -0.004], [0.11, 0.036, 0.042, -0.006], [0.16, 0.030, 0.034, -0.004]], 0.010, low, "steel", 0.72)
	var x := low * Transform3D(AHEAD, Vector3.ZERO)
	f.turned([[0.030, 0.145], [0.034, 0.150], [0.034, 0.185], [0.027, 0.190], [0.027, 0.205], [0.033, 0.210], [0.033, 0.240], [0.024, 0.250], [0.021, 0.26], [0.0185, 0.60], [0.023, 0.604], [0.023, 0.630], [0.0170, 0.636], [0.0105, 0.86], [0.0125, 0.866], [0.0125, 0.880], [0.0050, 0.955], [0.0, 0.960]], x, "steel", 18, 0.85)
	# (the short one)
	f.rod(low * Vector3(0.0, -0.052, 0.10), low * Vector3(0.0, -0.050, 0.36), 0.012, "dark", 10)
	f.loft_z([[0.34, 0.010, 0.016, -0.050], [0.40, 0.008, 0.018, -0.048], [0.50, 0.003, 0.005, -0.038]], 0.002, low, "steel", 0.7)
	f.box(Vector3(0.024, 0.060, 0.024), low * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.026, 0.225)), "dark", 0.004, 0.8)
	# (behind the pivot)
	for s in [-1.0, 1.0]:
		f.box(Vector3(0.014, 0.018, 0.28), low * Transform3D(Basis.IDENTITY, Vector3(s * 0.030, 0.010, -0.19)), "steel", 0.003, 0.75)
	f.box(Vector3(0.046, 0.050, 0.20), low * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.006, -0.17)), "dark", 0.006, 0.7)
	for i in 5:
		f.box(Vector3(0.056, 0.058, 0.010), low * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.006, -0.10 - i * 0.034)), "steel", 0.002, 0.75)
	f.box(Vector3(0.082, 0.064, 0.050), low * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.002, -0.325)), "dark", 0.008, 0.8)
	f.pipe([low * Vector3(0.0, 0.03, -0.33), low * Vector3(0.0, 0.09, -0.40), low * Vector3(0.0, 0.16, -0.45)], 0.010, "rubber", 8)


## Two whips, side by side.
static func _make_aerial(f: Forge) -> void:
	for one in [[-0.014, 1.06], [0.018, 0.80]]:
		var long: float = one[1]
		f.turned([[0.0, 0.0], [0.011, 0.0], [0.011, 0.045], [0.0065, 0.052], [0.0050, 0.10], [0.0024, long - 0.014], [0.0050, long - 0.010], [0.0050, long], [0.0, long + 0.003]], Transform3D(Basis.IDENTITY, Vector3(one[0], 0.0, 0.0)), "dark", 8, 0.9)


## A soft dark patch under a foot: where no lamp throws a shadow it would hang
## over the deck.
static func _dark_under() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	const RINGS := [[0.0, 0.62], [0.55, 0.50], [0.8, 0.22], [1.0, 0.0]]
	for i in 3:
		for k in 20:
			var c := []
			for e: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var a := TAU * float(e[1]) / 20.0
				var r: Array = RINGS[e[0]]
				c.append([Vector3(cos(a) * 0.27 * float(r[0]), 0.0, sin(a) * 0.58 * float(r[0]) - 0.10), float(r[1])])
			for v: Array in c:
				st.set_color(Color(0, 0, 0, v[1]))
				st.add_vertex(v[0])
	st.set_material(m)
	return st.commit()


# ---------------------------------------------------------------- the tools

## Solid shapes with cut edges. Every one of them is a handful of faces, and
## the light goes softly over the edges that are blunt and breaks on the
## others: a corner's normal is that of the faces round it, the big ones most.
class Forge extends RefCounted:
	const CREASE := 0.62                  # (cosine: edges sharper than this stay sharp)
	var _st := {}                         # kind -> SurfaceTool
	var _faces := []                      # the shape being made: [[points], how light]


	func done() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for kind: String in _st:
			var st: SurfaceTool = _st[kind]
			st.index()
			st.set_material(_coat(kind))
			mesh = st.commit(mesh)
		return mesh


	static func _coat(kind: String) -> Material:
		match kind:
			"paint": return ShipKit.metal(PAINT, 0.12, 0.42, "paint")
			"panel": return ShipKit.metal(PANEL, 0.16, 0.45, "paint")
			"stripe": return ShipKit.metal(STRIPE, 0.1, 0.42, "paint")
			"dark": return ShipKit.metal(Color("34363a"), 0.45, 0.42, "paint")
			"steel": return ShipKit.metal(Color("6d7176"), 0.6, 0.36, "steel")
			"bright": return ShipKit.metal(Color("b9bdc2"), 0.6, 0.2, "steel")
			"rubber": return ShipKit.metal(Color("17181a"), 0.0, 0.62, "satin")
			"leather": return ShipKit.metal(Color("2a2320"), 0.0, 0.55, "satin")
		var m := StandardMaterial3D.new()
		var glows := {"lamp": [Color("e6eef6"), 1.7], "dial": [Color("6fd0c0"), 0.6], "dial_red": [Color("ff7a3a"), 0.6], "tail": [Color(1.0, 0.03, 0.02), 1.3]}
		m.albedo_color = (glows[kind][0] as Color) * 0.6
		m.roughness = 0.15
		m.emission_enabled = true
		m.emission = glows[kind][0]
		m.emission_energy_multiplier = glows[kind][1]
		return m


	func _face(points: Array, light: float) -> void:
		_faces.append([points, light])


	## What has been put down so far becomes one shape of `kind`, at `x`.
	func _solid(x: Transform3D, kind: String) -> void:
		if not _st.has(kind):
			var made := SurfaceTool.new()
			made.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[kind] = made
		var st: SurfaceTool = _st[kind]
		var normals := []                 # every face's own, as long as it is big
		var near := {}                    # corner -> the faces that meet in it
		for i in _faces.size():
			var pts: Array = _faces[i][0]
			var n := Vector3.ZERO
			for k in range(1, pts.size() - 1):
				n += ((pts[k] as Vector3) - (pts[0] as Vector3)).cross((pts[k + 1] as Vector3) - (pts[0] as Vector3))
			normals.append(n)
			for p: Vector3 in pts:
				var key := Vector3i((p * 20000.0).round())
				if not near.has(key):
					near[key] = []
				(near[key] as Array).append(i)
		for i in _faces.size():
			var mine: Vector3 = normals[i]
			if mine.length_squared() < 1e-16:
				continue
			var way := mine.normalized()
			var pts: Array = _faces[i][0]
			var out := []
			for p: Vector3 in pts:
				var sum := Vector3.ZERO
				for j: int in near[Vector3i((p * 20000.0).round())]:
					var other: Vector3 = normals[j]
					if other.length_squared() > 1e-16 and other.normalized().dot(way) > CREASE:
						sum += other
				out.append((x.basis * sum).normalized())
			var light := clampf(float(_faces[i][1]), 0.0, 1.25)
			for k in range(1, pts.size() - 1):
				for c in [0, k + 1, k]:
					st.set_color(Color(light, light, light))
					st.set_normal(out[c])
					st.add_vertex(x * (pts[c] as Vector3))
		_faces.clear()


	## Rings of points one after the other (each goes round to the left as you
	## look back along the way they follow), shut at both ends.
	func _rings(rings: Array, light: float, worn := []) -> void:
		for i in rings.size() - 1:
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			for k in a.size():
				var j := (k + 1) % a.size()
				var edge: bool = (not worn.is_empty() and k in worn) or i == 0 or i == rings.size() - 2
				_face([a[k], a[j], b[j], b[k]], light * (1.13 if edge else 1.0))
		# (a fan from the first corner: an outline with a bay in it begins there)
		_face(rings[-1], light)
		var first: Array = _back_round(rings[0])
		_face(first, light)


	## The same corners the other way round, from the same one on.
	static func _back_round(ring: Array) -> Array:
		var out := ring.slice(1)
		out.reverse()
		return [ring[0]] + out


	## An oblong with its corners cut, half `w` by half `h`, about (0, up).
	static func _oblong(w: float, h: float, up: float, cut: float) -> Array:
		cut = minf(cut, minf(w, h) * 0.75)
		return [Vector2(w, up - h + cut), Vector2(w, up + h - cut), Vector2(w - cut, up + h), Vector2(-w + cut, up + h), Vector2(-w, up + h - cut), Vector2(-w, up - h + cut), Vector2(-w + cut, up - h), Vector2(w - cut, up - h)]


	func _loft(rows: Array, cut: float, light: float, place: Callable) -> void:
		var rings := []
		for r: Array in rows:
			var ring := []
			for p: Vector2 in _oblong(r[1], r[2], r[3], cut):
				ring.append(place.call(p, float(r[0])))
			rings.append(ring)
		# (its ends are cut as well)
		var out := []
		for e in [0, rings.size() - 1]:
			var mid := Vector3.ZERO
			for p: Vector3 in rings[e]:
				mid += p / float((rings[e] as Array).size())
			var next: Vector3 = rings[1 if e == 0 else e - 1][0] - rings[e][0]
			var way: Vector3 = place.call(Vector2.ZERO, float(rows[e][0])) - place.call(Vector2.ZERO, float(rows[1 if e == 0 else e - 1][0]))
			way = way.normalized() * minf(cut * 0.6, next.length() * 0.5)
			var small := []
			for p: Vector3 in rings[e]:
				small.append(mid + (p - mid) * 0.86 + way)
			out.append(small)
		_rings([out[0]] + rings + [out[1]], light, [1, 3, 5, 7])


	## A body along z: rows of [where, half as wide, half as high, its middle's height].
	func loft_z(rows: Array, cut: float, x: Transform3D, kind: String, light: float) -> void:
		_loft(rows, cut, light, func(p: Vector2, at: float) -> Vector3: return Vector3(p.x, p.y, at))
		_solid(x, kind)


	## A body along y: rows of [where, half as wide (x), half as deep (z), its middle's z].
	func loft_y(rows: Array, cut: float, x: Transform3D, kind: String, light: float) -> void:
		_loft(rows, cut, light, func(p: Vector2, at: float) -> Vector3: return Vector3(-p.x, at, p.y))
		_solid(x, kind)


	func box(size: Vector3, x: Transform3D, kind: String, cut: float, light: float) -> void:
		var h := size * 0.5
		var c := minf(cut, minf(h.x, minf(h.y, h.z)) * 0.8)
		var rings := []
		for r: Array in [[-h.z, c], [-h.z + c, 0.0], [h.z - c, 0.0], [h.z, c]]:
			var ring := []
			for p: Vector2 in _oblong(h.x - float(r[1]), h.y - float(r[1]), 0.0, maxf(c - float(r[1]) * 0.5, 0.0005)):
				ring.append(Vector3(p.x, p.y, r[0]))
			rings.append(ring)
		_rings(rings, light, [1, 3, 5, 7])
		_solid(x, kind)


	## Something turned about its own y: `line` is [how far out, how high], from
	## the bottom up on the outside (and down again on the inside of a pipe).
	func turned(line: Array, x: Transform3D, kind: String, sides: int, light: float) -> void:
		for i in line.size() - 1:
			var a: Array = line[i]
			var b: Array = line[i + 1]
			if absf(float(a[0]) - float(b[0])) < 0.00001 and absf(float(a[1]) - float(b[1])) < 0.00001:
				continue
			var long := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).length()
			var l := light * (1.12 if long < 0.012 else 1.0)
			for k in sides:
				var u := TAU * k / sides
				var v := TAU * (k + 1) / sides
				var p := Vector3(cos(u) * float(a[0]), a[1], -sin(u) * float(a[0]))
				var q := Vector3(cos(v) * float(a[0]), a[1], -sin(v) * float(a[0]))
				var r := Vector3(cos(v) * float(b[0]), b[1], -sin(v) * float(b[0]))
				var s := Vector3(cos(u) * float(b[0]), b[1], -sin(u) * float(b[0]))
				if float(a[0]) < 0.00001:
					_face([p, r, s], l)
				elif float(b[0]) < 0.00001:
					_face([p, q, r], l)
				else:
					_face([p, q, r, s], l)
		_solid(x, kind)


	func rod(a: Vector3, b: Vector3, r: float, kind: String, sides: int) -> void:
		var up := (b - a).normalized()
		var x := up.cross(Vector3(0.31, 0.17, 0.93)).normalized()
		turned([[0.0, 0.0], [r, 0.0], [r, a.distance_to(b)], [0.0, a.distance_to(b)]], Transform3D(Basis(x, up, x.cross(up)), a), kind, sides, 0.95)


	## A flat piece cut to an outline (ahead, up), `thick` from side to side.
	func plate(outline: Array, thick: float, cut: float, x: Transform3D, kind: String, light: float) -> void:
		_plate(outline, thick, cut, light)
		_solid(x, kind)


	func _plate(outline: Array, thick: float, cut: float, light: float) -> void:
		var n := outline.size()
		var small := []
		for i in n:
			var p: Vector2 = outline[i]
			var a := (p - (outline[(i + n - 1) % n] as Vector2)).normalized()
			var b := ((outline[(i + 1) % n] as Vector2) - p).normalized()
			var in_a := Vector2(-a.y, a.x)
			var in_b := Vector2(-b.y, b.x)
			var way := (in_a + in_b).normalized()
			small.append(p + way * cut / maxf(way.dot(in_a), 0.5))
		var h := thick * 0.5
		var rings := []
		# (seen from its left side, ahead is to the left: the outline goes round the other way there)
		for r: Array in [[-h, small], [-h + cut, outline], [h - cut, outline], [h, small]]:
			var ring := []
			for p: Vector2 in r[1]:
				ring.append(Vector3(r[0], p.y, p.x))
			rings.append(_back_round(ring))
		_rings(rings, light)


	## A flat piece with its corners where they are given (the first one sees all
	## the others), `thick` inwards from there; `out`: about the way it faces.
	func slab(corners: Array, thick: float, cut: float, out: Vector3, kind: String, light: float) -> void:
		var n := Vector3.ZERO
		for k in range(1, corners.size() - 1):
			n += ((corners[k] as Vector3) - (corners[0] as Vector3)).cross((corners[k + 1] as Vector3) - (corners[0] as Vector3))
		n = n.normalized()
		if n.dot(out) < 0.0:
			corners = _back_round(corners)
			n = -n
		var small := []
		var m := corners.size()
		for i in m:
			var p: Vector3 = corners[i]
			var in_a := n.cross((p - (corners[(i + m - 1) % m] as Vector3)).normalized())
			var in_b := n.cross(((corners[(i + 1) % m] as Vector3) - p).normalized())
			var way := (in_a + in_b).normalized()
			small.append(p + way * cut / maxf(way.dot(in_a), 0.5))
		_rings([small.map(func(p: Vector3) -> Vector3: return p - n * thick), corners.map(func(p: Vector3) -> Vector3: return p - n * (thick - cut)), corners.map(func(p: Vector3) -> Vector3: return p - n * cut), small], light)
		_solid(Transform3D.IDENTITY, kind)


	## A strip bent along directions (z, y) at `r` from the middle, `wide` across.
	func strap(dirs: Array, r: float, thick: float, wide: float, x: Transform3D, kind: String, light: float) -> void:
		var rings := []
		for d: Vector2 in dirs:
			var ring := []
			for p: Vector2 in _oblong(wide * 0.5, thick * 0.5, 0.0, thick * 0.3):
				ring.append(Vector3(p.x, d.y * (r + p.y), d.x * (r + p.y)))
			rings.append(ring)
		var flip: bool = ((rings[1][0] as Vector3) - (rings[0][0] as Vector3)).dot(((rings[0][1] as Vector3) - (rings[0][0] as Vector3)).cross((rings[0][3] as Vector3) - (rings[0][0] as Vector3))) < 0.0
		if flip:
			rings.reverse()
		_rings(rings, light, [1, 3, 5, 7])
		_solid(x, kind)


	## A hose or a bent tube through these places.
	func pipe(way: Array, r: float, kind: String, sides: int) -> void:
		var c := Curve3D.new()
		for i in way.size():
			var d: Vector3 = ((way[mini(i + 1, way.size() - 1)] as Vector3) - (way[maxi(i - 1, 0)] as Vector3)) / 6.0
			c.add_point(way[i], -d, d)
		var all := c.get_baked_length()
		var n := clampi(int(all / 0.035), 4, 28)
		var line := []
		for i in n + 1:
			line.append(c.sample_baked(all * i / n, true))
		var side := Vector3.ZERO
		var rings := []
		for i in n + 1:
			var on: Vector3 = ((line[mini(i + 1, n)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
			side = (side - on * side.dot(on)).normalized() if side != Vector3.ZERO else on.cross(Vector3(0.3, 0.2, 1.0)).normalized()
			var ring := []
			for k in sides:
				ring.append((line[i] as Vector3) + side.rotated(on, TAU * k / sides) * r)
			rings.append(ring)
		_rings(rings, 0.9)
		_solid(Transform3D.IDENTITY, kind)


