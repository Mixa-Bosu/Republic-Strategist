class_name FlightHome
extends FlightLaunch
## Home again: both fighters come in through the hangar's mouth, turn about
## over the empty pad with their wings folding, slide over to their cradles and
## settle on them; the canopies go up, and the two of them climb out and meet
## on the catwalk. The launch the other way round (FlightLaunch), in the same
## rooms.
##
##   var h := FlightHome.begin_home(room, {"mate": look, "cast": id, "hurt": 0.4})
##   h.over.connect(...)

const FAR := 62.0                   ## metres out that she comes in from
const IN := 3.9                     ## seconds till she stands over the pad
const TURN_AT := 2.7                ## when she starts to turn about ...
const TURN := 2.5
const SLIDE_AT := 4.5               ## ... goes over to her cradle ...
const SLIDE := 2.5
const DOWN_AT := 6.6                ## ... and goes down on it
const DOWN := 2.1
const AFTER := 1.5                  ## how far the other one is behind her
const DOWN_ON := DOWN_AT + DOWN     ## her weight is on it

var hurt := 0.0
var _puffs: Array = []


static func begin_home(in_room: Node3D, how := {}) -> FlightHome:
	var l := FlightHome.new()
	l.name = "FlightHome"
	l.room = in_room
	l.mate_look = String(how.get("mate", ""))
	l.mate_cast = String(how.get("cast", ""))
	l.mate_id = String(how.get("who", ""))
	l.hurt = float(how.get("hurt", 0.0))
	in_room.add_child(l)
	l._begin("in")
	return l


func _init() -> void:
	name = "FlightHome"


func _into_in() -> void:
	_into_run()
	_car.visible = false
	ShipDecks.set_doors(room._decks.hangar.lift, 0.0)
	for r: Node3D in room._crew.values() + room._bunkers.map(func(b): return b.rig):
		# (nobody stands under a ship that comes down)
		var p := r.position
		if r.visible and absf(p.y - _y) < 3.0 and p.x > -5.0 and p.x < 15.5 and p.z > -16.0 and p.z < 10.0:
			r.visible = false
			_hidden.append(r)
	away = CraftSwap.leave(room._decks.hangar, 30.0)      # (whatever stood on the pad has made room already)
	for m: FlightMan in men:
		(m.rig as Node3D).visible = false
	seats = []
	for i in men.size():
		seats.append(FlightSeat.put(ships[i], LiveLooks.you() if i == 0 else mate_look))
		LiveStage.show_up(seats[i].rig)
	for i in ships.size():
		(ships[i] as StarFighter).set_canopy(0.0)
		(ships[i] as Node3D).visible = true
		FlightDeck.bridge(room._decks.hangar, i, 0.0 if i < men.size() else 1.0)
	_fly_in(0.0)
	_fade.color = Color.BLACK


## Where ship i is at u seconds since she came in sight.
func _way_in(i: int, u: float, p0: Vector3) -> Vector3:
	var over := Vector3(0.6 if i == 0 else -0.8, p0.y + HIGH + 0.85, p0.z - 0.6)
	var s := clampf(u / IN, 0.0, 1.0)
	var out := FAR * pow(1.0 - s, 2.3) + maxf(0.0, -u) * FAR * 2.3 / IN
	var side := _e(SLIDE_AT, SLIDE_AT + SLIDE, u)
	var down := _e(DOWN_AT, DOWN_AT + DOWN, u)
	var sat := maxf(0.0, u - DOWN_AT - DOWN * 0.86)
	var give := -0.035 * sin(sat * 7.5) * exp(-sat * 3.4) if sat > 0.0 else 0.0
	return Vector3(lerpf(over.x + (1.5 if i == 0 else -2.0) * pow(1.0 - s, 2.0), p0.x, side),
		lerpf(over.y - 0.7 * pow(1.0 - s, 1.6), p0.y + HIGH, side) - HIGH * down + give,
		lerpf(over.z, p0.z, side) - out)


func _fly_in(at: float) -> void:
	var info: Dictionary = room._decks.hangar
	(ships[0] as StarFighter).set_hurt(hurt * 0.8, 1.0 - _e(1.0, 10.0, at))      # (it goes cold)
	for i in seats.size():
		var s: StarFighter = ships[i]
		var u := at - (AFTER if i == 1 else 0.0)
		var p0: Vector3 = FlightDeck.BERTHS[i]
		var here := _way_in(i, u, p0)
		var next := _way_in(i, u + 0.12, p0)
		var last := _way_in(i, u - 0.12, p0)
		var v := (next - last) / 0.24
		var acc := (next + last - here * 2.0) / 0.0144
		var float_ := 1.0 - _e(DOWN_AT + DOWN * 0.5, DOWN_ON, u)
		s.position = here + Vector3(sin(u * 1.7 + i) * 0.03, sin(u * 2.3 + i * 2.0) * 0.035, 0.0) * float_ * _e(1.0, IN, u)
		var spin := _e(TURN_AT, TURN_AT + TURN, u)
		var yaw := PI * (1.0 - spin) * (1.0 if i == 0 else -1.0)
		var turns := PI * (_e(TURN_AT, TURN_AT + TURN, u + 0.1) - _e(TURN_AT, TURN_AT + TURN, u - 0.1)) / 0.2 * (-1.0 if i == 0 else 1.0)
		# (her nose comes up as she brakes, she leans into the slide and the turn)
		var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
		var right_ := Vector3(cos(yaw), 0, -sin(yaw))
		var pitch := clampf(-acc.dot(ahead) * 0.016, -0.12, 0.20) + 0.04 * float_ * spin
		var bank := clampf(-acc.dot(right_) * 0.055, -0.30, 0.30) + clampf(turns * 0.10, -0.16, 0.16) + sin(u * 1.4 + i) * 0.008 * float_
		s.rotation = Vector3(pitch, yaw, bank)
		s.set_fold(_e(1.9, 4.3, u))
		var off := 1.0 - _e(DOWN_ON - 0.2, DOWN_ON + 0.9, u)
		s.burn((0.32 + 0.35 * (1.0 - _e(0.0, IN * 0.8, u)) + 0.25 * _e(DOWN_AT, DOWN_AT + 0.6, u) * (1.0 - _e(DOWN_AT + 1.0, DOWN_ON, u))) * off)
		var f: FlightSeat = seats[i]
		f.looks((26.0 if i == 0 else -20.0) * _e(TURN_AT - 0.4, TURN_AT + 0.4, u) * (1.0 - _e(TURN_AT + 1.6, TURN_AT + 2.4, u)) - 30.0 * _e(SLIDE_AT, SLIDE_AT + 0.6, u) * (1.0 - _e(DOWN_AT + 1.4, DOWN_ON, u)), 3.0 + 14.0 * _e(DOWN_AT, DOWN_AT + 0.6, u) * (1.0 - _e(DOWN_AT + 1.4, DOWN_ON, u)))
		s.hands(clampf(pitch * 2.0, -0.6, 0.6), clampf(-bank * 2.4, -1.0, 1.0), clampf(1.0 - u * 0.3, -0.4, 1.0))
		FlightDeck.bridge(info, i, _e(DOWN_ON + 0.35, DOWN_ON + 1.45, u))


func _play_in(dt: float) -> void:
	_fly_in(t)
	_fade.color = Color(0, 0, 0, 1.0 - _e(0.0, 0.5, t))
	_once("pass", 0.55, func(): Sfx.play("v19_pass", -5.0, 0.0, 0.92))
	_once("hum", 0.1, func(): Sfx.play("shuttle_land", -4.0, 0.0, 1.15))
	_once("fold", 1.9, func(): Sfx.play("servo_turn", -7.0, 0.0, 0.8))
	var a: Vector3 = (ships[0] as Node3D).global_position
	# From the deck: she comes in out of the stars, stops over the pad and turns.
	var eye := _up(Vector3(-6.4, 1.75, 11.2))
	_look(eye, _follow("to", a + Vector3(0, 0.1, 0), 15.0, dt), lerpf(34.0, 60.0, _e(0.6, 3.4, t)), 1.4)
	if t > SLIDE_AT + 1.25:
		_said_t = t
		_go("down")


func _into_down() -> void:
	pass


## From under the catwalk as she goes down on her cradle.
func _play_down(dt: float) -> void:
	var at := t + _said_t
	_fly_in(at)
	var s := _up(FlightDeck.BERTHS[0])
	var p: Vector3 = (ships[0] as Node3D).global_position
	_look(s + Vector3(-5.2, -2.1, -5.4), s.lerp(p, 0.72) + Vector3(0.1, 0.25, 0.2), 52.0, 1.0)
	_said_once(at, "sat", DOWN_ON - 0.26, func():
		Sfx.play("door_close", -5.0, 0.0, 0.7)
		Sfx.play("power_down", -9.0, 0.0, 1.0)
		Sfx.play("cart_steam", -12.0, 0.0, 1.2)
		_steam(0))
	_said_once(at, "bridge", DOWN_ON + 0.35, func(): Sfx.play("servo_turn", -9.0, 0.0, 1.1))
	if mate != null:
		_said_once(at, "sat2", DOWN_ON - 0.26 + AFTER, func():
			Sfx.play("door_close", -10.0, 0.0, 0.72)
			_steam(1))
	if at > DOWN_ON + 0.95:
		_said_t = at
		_go("open")


func _said_once(at: float, what: String, when: float, does: Callable) -> void:
	if at >= when and not _said.has("%s!" % what) and not _done.has(what):
		_done[what] = true
		does.call()

var _done := {}


## What the rams let go of as they take her weight.
func _steam(i: int) -> void:
	for sx in [-1.0, 1.0]:
		for q in [FlightDeck.FORE, FlightDeck.AFT]:
			var at: Vector3 = FlightDeck.BERTHS[i] + Vector3(sx * q.x, q.y - 0.3, q.z)
			var p := CPUParticles3D.new()
			p.amount = 14
			p.one_shot = true
			p.explosiveness = 0.55
			p.lifetime = 1.3
			p.direction = Vector3(sx, -0.25, 0)
			p.spread = 26.0
			p.initial_velocity_min = 0.7
			p.initial_velocity_max = 1.9
			p.damping_min = 1.6
			p.damping_max = 2.2
			p.gravity = Vector3(0, 0.12, 0)
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.0
			var grow := Curve.new()
			grow.add_point(Vector2(0, 0.25))
			grow.add_point(Vector2(1, 1.0))
			p.scale_amount_curve = grow
			var ramp := Gradient.new()
			ramp.colors = PackedColorArray([Color(0.86, 0.9, 0.94, 0.0), Color(0.86, 0.9, 0.94, 0.22), Color(0.86, 0.9, 0.94, 0.0)])
			ramp.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
			p.color_ramp = ramp
			var quad := QuadMesh.new()
			quad.size = Vector2(0.7, 0.7)
			quad.material = _puff()
			p.mesh = quad
			(room._decks.hangar.flight.root as Node3D).add_child(p)
			p.position = at
			p.emitting = true
			_puffs.append(p)


static var _puff_mat: StandardMaterial3D

static func _puff() -> StandardMaterial3D:
	if _puff_mat == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_puff_mat = StandardMaterial3D.new()
		_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_puff_mat.vertex_color_use_as_albedo = true
		_puff_mat.albedo_texture = tex
		_puff_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _puff_mat


# ---------------------------------------------------------------- and out

func _into_open() -> void:
	Sfx.play("servo_turn", -4.0, 0.0, 0.9)


func _play_open(dt: float) -> void:
	_fly_in(t + _said_t)
	var ship: StarFighter = ships[0]
	for i in seats.size():
		var k := t - 0.30 - 0.5 * i
		(ships[i] as StarFighter).set_canopy(_e(0.0, 1.35, k) + 0.01 * exp(-maxf(0.0, k - 1.35) * 6.0) * sin(maxf(0.0, k - 1.35) * 24.0))
		var f: FlightSeat = seats[i]
		f.looks(lerpf(0.0, 14.0, _e(0.2, 0.9, k)) - 22.0 * _e(1.2, 1.9, k), lerpf(16.0, -6.0, _e(0.4, 1.3, k)))
		(ships[i] as StarFighter).hands(0.3 * sin(maxf(0.0, k) * 5.0) * _e(0.0, 0.3, k) * (1.0 - _e(0.6, 1.0, k)), 0.0, -0.2 - 0.4 * _e(0.2, 0.8, k))
	var x := ship.global_transform
	var k := _e(0.0, 2.6, t)
	_look(x * Vector3(lerpf(-1.22, -1.40, k), lerpf(1.62, 1.92, k), lerpf(-1.70, -1.42, k)), x * Vector3(0.02, 0.52, -0.28), 46.0, 0.8)
	if t > 2.15:
		_go("out_of")


func _into_out_of() -> void:
	for f: FlightSeat in seats:
		f.rig.queue_free()
	seats = []
	for i in men.size():
		var m: FlightMan = men[i]
		(m.rig as Node3D).visible = true
		m.sprint = false
		m.catches = 1.0
		m.stands = "gest/idle_neutral"
		m.level = null
		m.walk.boxes = []
		m.leaves(ships[i], _is_out.bind(m, i))
	for i in 2:
		for m: FlightMan in men:
			m.tick(1.0 / 60.0)


func _is_out(m: FlightMan, i: int) -> void:
	var b: Vector3 = FlightDeck.BERTHS[i]
	var z := b.z + 1.3
	var way := [Vector3(b.x + 1.1, FlightDeck.FLOOR, z - 0.25), Vector3(b.x + 2.05, FlightDeck.FLOOR, z), Vector3(16.0, FlightDeck.FLOOR, z)]
	way += [Vector3(16.62, FlightDeck.FLOOR, z - 1.1), MEET_YOU] if i == 0 else [Vector3(16.62, FlightDeck.FLOOR, z + 1.1), MEET_HIM]
	m.go(way.map(_up))


const MEET_YOU := Vector3(16.66, FlightDeck.FLOOR, 2.35)
const MEET_HIM := Vector3(16.62, FlightDeck.FLOOR, 0.72)


func _play_out_of(dt: float) -> void:
	var c := you.boarding()
	var x := (ships[0] as Node3D).global_transform
	if c >= 0.0:
		_look(x * Vector3(-2.15 + 0.12 * c, 1.72, -0.62), x * Vector3(0.40 - 0.22 * _e(0.4, 1.8, c), 1.05 - 0.45 * _e(0.5, 1.9, c), -0.10), 48.0, 1.0)
		_eye.erase("walk")
		return
	# Off her wing towards you, and then from over the pad: he comes up the
	# catwalk to meet you.
	if not _said.has("near") and (you.pos.x > 15.35 and you.pos.z < 4.75 or _said.has("met")):
		_said["near"] = t
		_eye.erase("walk")
	if not _said.has("near"):
		_look(_up(Vector3(15.72, 5.95, 8.35)), _follow("walk", you.pos + Vector3(0, 1.2, 0), 5.0, dt), 48.0, 1.3)
	else:
		var k := _e(0.0, 3.2, t - float(_said.near))
		var mid := MEET_YOU.lerp(MEET_HIM, 0.5) if mate != null else MEET_YOU
		_look(_up(Vector3(lerpf(14.25, 13.75, k), 6.18, mid.z + lerpf(-0.25, 0.0, k))), _up(mid + Vector3(0, 1.36, lerpf(0.55, 0.12, k))), lerpf(49.0, 40.0, k), 1.3)
	var there: bool = not you.on_his_way() and (mate == null or not mate.on_his_way())
	if there and not _said.has("met"):
		_said["met"] = true
		_said["when"] = t
		if mate != null:
			you.turn_to = mate.pos
			you.look = mate.head_at()
			mate.turn_to = you.pos
			mate.look = you.head_at()
	if _said.has("met"):
		var u := t - float(_said.when)
		if mate != null:
			_once("nod", float(_said.when) + 0.55, mate.nod)
			_once("nods", float(_said.when) + 0.95, you.nod)
		var end := 2.4 if mate != null else 0.3
		_fade.color = Color(0, 0, 0, _e(end, end + 0.45, u))
		if u > end + 0.5:
			_finish()


func put_back() -> void:
	for p in _puffs:
		if is_instance_valid(p):
			p.queue_free()
	for s: StarFighter in ships:
		s.set_fold(1.0)
	super()
