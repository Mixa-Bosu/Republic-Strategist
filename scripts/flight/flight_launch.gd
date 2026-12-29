class_name FlightLaunch
extends Node3D
## From the holotable to your fighter (Casper, Dec 29: "I want an animation of
## the holotable zooming out, and in third person the general's model and
## another clone pilot you nominate beforehand ... the holotable zooms out and
## the pilot is standing behind the general, the general turns around and both
## nod at each other before the pilot pressed the elevator button, the scene
## then cuts to the two of them running out and climbing a ladder to the second
## floor/catwalk area where they climb into the ship, and the ship takes off
## into space (the LAAT and Nu do their despawn animation as you get in so
## nothing blocks)").
##
## It plays in the Mixoo-1's own rooms (command_room.gd): nothing is loaded
## and nothing pops, the view you had of the map is where the camera starts.
## Without a man on your wing you go alone.
##
##   var l := FlightLaunch.begin(room, {"mate": look, "cast": id})
##   l.over.connect(...)          both ships are out of the bay
##   l.skip()                     straight to that

signal over

const TABLE := Vector3(0.10, 0, 1.50)                ## you at the table, and your pilot behind you
const BEHIND := Vector3(-0.28, 0, 3.42)
const RIM_Y := 0.975
## The camera's place in the war room once it's all the way back.
const TWO := Vector3(3.55, 1.60, 1.95)
const TWO_AT := Vector3(-0.10, 1.38, 2.42)
const TWO_FOV := 32.0
const PULL := 3.5                   ## seconds it takes to get there

var room: Node3D
var mate_look := ""
var mate_cast := ""
var mate_id := ""                   ## who he is aboard: the one who walks the ship steps out of the room meanwhile
var place: LivePlace
var you: FlightMan
var mate: FlightMan
var men: Array = []
var part := ""
var t := 0.0                        ## seconds into this part
var clock := 0.0
var ships: Array = []
var seats: Array = []
var away: CraftSwap
var ended := false
var hold := Callable()              ## () -> bool: the flight isn't ready yet, wait on black
var _said := {}
var _from := Transform3D()
var _from_fov := 50.0
var _hidden: Array = []
var _fade := ColorRect.new()
var _layer := CanvasLayer.new()
var _y := 0.0                       ## the deck's height in the world
var _eye := {}
var _rim := DirectionalLight3D.new()    ## what only the two of them get, from behind them: they stand out of the dark
var _key := DirectionalLight3D.new()    ## and a soft one from the camera's side
var _car := OmniLight3D.new()           ## the lamp in the lift
var _over := OmniLight3D.new()          ## and the one over its door: the war room is dark there
var _leaves := -1.0
var _side := 1.0
var _was := {}


static func begin(in_room: Node3D, how := {}) -> FlightLaunch:
	var l := FlightLaunch.new()
	l.name = "FlightLaunch"
	l.room = in_room
	l.mate_look = String(how.get("mate", ""))
	l.mate_cast = String(how.get("cast", ""))
	l.mate_id = String(how.get("who", ""))
	in_room.add_child(l)
	l._begin(String(how.get("from", "table")))
	return l


func _begin(from: String) -> void:
	if room._swap != null:
		room._swap.finish()             # (a craft half gone from the pad: get on with it)
	room.staged = self
	if room._feet.own != null:
		room._feet.own.show(false)      # (what you see of yourself from inside)
	_was = {"deck": room._deck, "layer": room._layer.visible, "mouse": Input.mouse_mode, "walking": room.walking}
	room._layer.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	add_child(_layer)
	_layer.layer = 40
	UITheme.fill(_fade)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_from = room._camera.global_transform
	_from_fov = room._camera.fov
	place = LivePlace.new()
	add_child(place)
	for l: DirectionalLight3D in [_rim, _key]:
		l.light_cull_mask = LiveStage.MEN_LAYER
		l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		l.light_specular = 0.35
		add_child(l)
	_lit(1.1, Color("b8d4ff"), 0.55, Color("ffe9d2"))
	_car.omni_range = 4.6
	_car.omni_attenuation = 0.8
	_car.light_energy = 1.7
	_car.light_color = Color("ffe6c4")
	_car.light_specular = 0.3
	_car.visible = false
	add_child(_car)
	_over.omni_range = 4.2
	_over.omni_attenuation = 0.7
	_over.light_energy = 1.5
	_over.light_color = Color("ffe9d2")
	_over.light_specular = 0.25
	_over.light_cull_mask = 0xFFFFF & ~LiveStage.MEN_LAYER
	_over.visible = false
	add_child(_over)
	var looks := [LiveLooks.you()] + ([mate_look] if mate_look != "" else [])
	for i in looks.size():
		var r := FlightMan.rig_of_look(looks[i])
		place.add_child(r)
		LiveStage.show_up(r)
		var m := FlightMan.new()
		m.setup(r, place, null, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
		m.runs_as(mate_cast if i == 1 else "", "mate" if i == 1 else "you", "drive" if i == 1 else "")
		if i == 0:
			m.style = "drive"
			m.pace = 1.0
		m.on_step = _step.bind(m)
		m.on_rung = func(at: Vector3) -> void: Sfx.play_from("step_deck", place, at, -13.0 if m == you else -17.0, 0.12, 1.35)
		men.append(m)
	you = men[0]
	mate = men[1] if men.size() > 1 else null
	_no_double()
	_go(from if has_method("_into_" + from) else "run")


## Your pilot isn't in two places: the one who sits in the mess right now, or
## stands at a console, is the one who goes with you.
func _no_double() -> void:
	if mate_id == "":
		return
	var all: Array = room._bunkers.filter(func(b): return String(b.id) == mate_id).map(func(b): return b.rig)
	if room._crew.has(mate_id):
		all.append(room._crew[mate_id])
	for r: Node3D in all:
		if r.visible:
			r.visible = false
			_hidden.append(r)


func _step(at: Vector3, _hard: float, m: FlightMan) -> void:
	Sfx.play_from("step_deck", place, at, -7.0 if m == you else -10.0, 0.08)


func _go(p: String) -> void:
	part = p
	t = 0.0
	_said.clear()
	_eye = {}
	call("_into_" + p)


func _once(what: String, at: float, does: Callable) -> void:
	if t >= at and not _said.has(what):
		_said[what] = true
		does.call()


## A click or a key skips it, like every scene on its way to somewhere.
func _input(event: InputEvent) -> void:
	if ended or _leaves >= 0.0 or clock < 0.6:
		return
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_leaves = 0.0


func _process(delta: float) -> void:
	if ended:
		return
	var dt := minf(delta, 0.05)
	clock += dt
	t += dt
	var was := part
	call("_play_" + part, dt)
	if part != was and not ended:
		call("_play_" + part, 0.0001)       # (a cut: the camera is there with them, not a frame later)
	if ended:
		return
	for m in men:
		if (m.rig as Node3D).visible:
			m.tick(dt)
	if _leaves >= 0.0:
		_leaves += delta
		_fade.color = Color(0, 0, 0, maxf(_fade.color.a, minf(_leaves / 0.3, 1.0)))
		if _leaves > 0.34 and (not hold.is_valid() or not hold.call()):
			_finish()


## The camera: from, to, how wide, and a hand that is never quite still.
func _look(at: Vector3, to: Vector3, fov: float, sway := 1.0) -> void:
	var k := clock
	var by := Vector3(sin(k * 0.83) + 0.5 * sin(k * 1.9 + 1.0), 0.7 * sin(k * 1.07 + 2.0) + 0.3 * sin(k * 2.3), 0.0) * 0.006 * sway
	var c: Camera3D = room._camera
	c.global_transform = Transform3D(Basis.looking_at(to - at, Vector3.UP), at)
	c.global_transform = c.global_transform.translated_local(by)
	c.fov = fov
	room._walk.pos = Vector3(at.x, room._deck_y(), at.z)
	room._apply_view()
	var back := Vector3(at.x - to.x, 0, at.z - to.z).normalized()
	var side := back.cross(Vector3.UP) * _side
	_rim.basis = Basis.looking_at((back * 0.8 + side * 0.55 + Vector3.DOWN * 0.75).normalized())
	_key.basis = Basis.looking_at((-back * 0.8 + side * 0.5 + Vector3.DOWN * 0.45).normalized())


func _lit(rim: float, rim_col: Color, key: float, key_col: Color) -> void:
	_rim.light_energy = rim
	_rim.light_color = rim_col
	_key.light_energy = key
	_key.light_color = key_col


static func _e(a: float, b: float, x: float) -> float:
	var k := clampf((x - a) / (b - a), 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)


func _follow(key: String, to: Vector3, rate: float, dt: float) -> Vector3:
	if not _eye.has(key):
		_eye[key] = [to, Vector3.ZERO]
	# (a spring that doesn't overshoot: no jerk as it sets off)
	var s: Array = _eye[key]
	var acc := (to - (s[0] as Vector3)) * rate * rate - (s[1] as Vector3) * 2.0 * rate
	s[1] = (s[1] as Vector3) + acc * dt
	s[0] = (s[0] as Vector3) + (s[1] as Vector3) * dt
	return s[0]


# ================================================================ at the holotable

func _into_table() -> void:
	room._set_deck("hub")
	place.floor_at = RoomDressing.floor_at
	place.boxes = room._dressing.boxes
	place.walls = []
	_clear_room()
	for m: FlightMan in men:
		m.walk.boxes = place.boxes
		m.walk.walls = []
		m.level = null
		m.sprint = false
	you.put(Transform3D(Basis(Vector3.UP, PI), TABLE))
	you.reach("l", _on_table.bind(-1.0), 0.02)
	you.reach("r", _on_table.bind(1.0), 0.02)
	you.look = Vector3(0.0, 1.25, -0.2)
	if mate != null:
		mate.put(Transform3D(Basis(Vector3.UP, PI), BEHIND))
		mate.stands = "walk/parade"
		mate.settles = 0.6
		mate.look = you.head_at()
	for i in 20:
		for m: FlightMan in men:
			m.tick(1.0 / 30.0)


## A palm flat on the table's rim.
func _on_table(k: float) -> Array:
	var out := Vector3(TABLE.x, 0, TABLE.z).normalized()
	var across := Vector3.UP.cross(out)
	var ray := (out + across * 0.25 * k).normalized()
	return [ray * 1.02 + Vector3(0, RIM_Y, 0), (-ray + Vector3(0, -0.12, 0) + across * -0.25 * k).normalized(), Vector3.DOWN, 0.12, (across * k * 0.8 + Vector3.DOWN * 0.4 + out * 0.5).normalized()]


func _play_table(dt: float) -> void:
	_table_eye(dt)
	var solo := mate == null
	_once("hands", 1.55, func():
		you.let_hand("l", 0.5)
		you.let_hand("r", 0.42))
	_once("turn", 1.85, func():
		you.turn_to = BEHIND if not solo else Vector3(-2.6, 0, 8.0)
		you.look = mate.head_at() if not solo else null)
	if not solo:
		if t > 1.9 and t < 4.95:
			you.look = mate.head_at()
			mate.look = you.head_at()
		_once("nod", 3.30, you.nod)
		_once("nods", 3.95, func():
			mate.stands = "gest/idle_neutral"
			mate.nod())
		_once("go", 5.05, func():
			mate.look = null
			mate.go([Vector3(-1.5, 0, 5.4), _by_button()], Callable()))
		_once("goes", 5.45, func():
			you.look = null
			you.turn_to = null
			you.go([Vector3(-0.25, 0, 5.2), Vector3(0.15, 0, 7.15)]))
	else:
		_once("go", 2.9, func():
			you.look = null
			you.turn_to = null
			you.go([Vector3(-1.2, 0, 5.0), _by_button()]))
	var who := you if solo else mate
	if t > 3.0 and who.pos.distance_to(_by_button()) < 1.35:
		_go("button")


func _by_button() -> Vector3:
	var at: Vector3 = _button().at
	return Vector3(at.x - 0.14, 0, at.z - 0.60)


func _button() -> Dictionary:
	for p in room._dressing.lift.panels:
		if p.to == "hangar":
			return p
	return room._dressing.lift.panels[0]


## Back from the map and round to your side, all in one.
func _table_eye(dt: float) -> void:
	var a := _from.origin
	var ahead := -_from.basis.z
	var look0 := a + ahead * clampf((a.y - 1.27) / maxf(-ahead.y, 0.05), 0.3, 4.0)
	var k := _e(0.0, PULL, t)
	var turn := _e(0.0, PULL * 0.86, t)
	var drop := _e(PULL * 0.12, PULL, t)
	var ya := atan2(a.x, a.z)
	var yb := atan2(TWO.x, TWO.z)
	var yaw := lerp_angle(ya, yb, turn)
	var r := lerpf(Vector2(a.x, a.z).length(), Vector2(TWO.x, TWO.z).length(), k)
	var h := lerpf(a.y, TWO.y, drop) + 0.55 * sin(PI * k)
	var at := Vector3(sin(yaw) * r, h, cos(yaw) * r)
	# ... and then a slow step in while they look at each other
	var near := _e(PULL - 0.6, PULL + 3.2, t) * 0.32
	var to := look0.lerp(TWO_AT, _e(0.0, PULL * 0.92, t))
	at = at.lerp(TWO_AT, near * 0.32)
	if t > 5.0:
		# (off to the lift: it goes after them)
		var go := _e(5.0, 7.4, t)
		var who := you if mate == null else mate
		to = to.lerp(who.pos + Vector3(0.6, 1.25, 0.2), go)
		at += Vector3(-0.5, 0.0, 0.5) * go
	_look(at, to, lerpf(_from_fov, TWO_FOV, _e(0.3, PULL, t)), smoothstep(PULL - 1.0, PULL + 0.5, t))


## Whoever walks, sits or stands where they'll go steps out for the scene;
## everybody else stays at what he does.
func _clear_room() -> void:
	for id in room._crew:
		var rig: Node3D = room._crew[id]
		var p := rig.global_position
		var m = room._roam.men.get(id)
		var walks: bool = m != null and m.doing == CrewWalk.WALK and Vector2(p.x, p.z).length() < RoomDressing.RADIUS and absf(p.y) < 2.0
		var in_way := absf(p.y) < 2.0 and p.x > -4.0 and p.x < 4.3 and p.z > 0.2 and p.z < 8.4
		if rig.visible and (walks or in_way):
			rig.visible = false
			_hidden.append(rig)


# ---------------------------------------------------------------- the lift's button

func _into_button() -> void:
	var who := you if mate == null else mate
	var at := _by_button()
	_car.position = Vector3(0, 2.05, 9.7)
	_car.visible = true
	_over.position = _button().at + Vector3(-0.25, 1.15, -1.25)
	_over.visible = true
	who.put(Transform3D(Basis(Vector3.UP, 0.10), at + Vector3(0.12, 0, -0.42)))
	who.go([at])
	who.turn_to = Vector3(at.x + 0.10, 0, at.z + 2.0)
	who.look = _button().at
	if mate != null:
		you.put(Transform3D(Basis(Vector3.UP, 0.0), Vector3(0.42, 0, 6.25)))
		you.go([Vector3(0.45, 0, 7.05)])
		you.turn_to = Vector3(0.0, 0, 9.0)
		you.look = Vector3(0, 1.5, 9.0)
	for i in 6:
		for m: FlightMan in men:
			m.tick(1.0 / 30.0)


func _play_button(dt: float) -> void:
	var who := you if mate == null else mate
	var b: Vector3 = _button().at
	var pan := _e(1.25, 2.4, t)
	_look(b + Vector3(1.50, 0.40, -1.70), (b + Vector3(0.24, 0.12, 0.0)).lerp(who.pos + Vector3(0.12, 1.32, 0.0), pan), lerpf(42.0, 50.0, pan))
	_once("press", 0.10, func():
		who.press(b + Vector3(0.02, 0.075, 0), Vector3.FORWARD, func():
			_said["pressed"] = true
			Sfx.play("ui_confirm", 1.0)
			Sfx.play("lift_doors", 0.0, 0.03), "l"))
	var l: Dictionary = room._dressing.lift
	if _said.has("pressed"):
		ShipDecks.set_doors(l, move_toward(float(l.open), 1.0, dt / 0.7))
	if mate != null:
		_once("in", 1.15, func():
			you.turn_to = null
			you.go([Vector3(0.35, 0, 9.9)]))
	_once("follows", 1.45, func():
		who.look = null
		who.turn_to = null
		who.go([Vector3(-0.75, 0, 7.55), Vector3(-0.35, 0, 9.9)]))
	if t > 2.55:
		ShipDecks.set_doors(l, 0.0)
		_go("run")


# ================================================================ down in the hangar

const LIFT_IN := [Vector3(5.86, 0, 15.75), Vector3(5.16, 0, 16.05)]
const TO_LADDER := [Vector3(6.6, 0, 13.5), Vector3(8.8, 0, 12.55), Vector3(13.2, 0, 12.0), Vector3(15.5, 0, 10.98)]

func _into_run() -> void:
	_over.visible = false
	room._set_deck("hangar")
	_y = room._deck_y()
	for id in room._crew:
		_out_of_the_way(room._crew[id])
	for b in room._bunkers:
		_out_of_the_way(b.rig)
	var info: Dictionary = room._decks.hangar
	ships = FlightDeck.park(info, 2)
	place.floor_at = func(_p: Vector2) -> float: return _y
	# (the wall the lift is in is one long box, its door and all)
	place.boxes = (info.boxes as Array).filter(func(b): return not (absf(b[0].origin.y - 14.95) < 0.2 and b[1].x > 8.0))
	var first := 0
	for m: FlightMan in ([mate, you] if mate != null else [you]):
		m.walk.boxes = place.boxes
		m.ground = _floor
		m.sprint = true
		m.catches = 1.0
		m.stands = "gest/idle_neutral"
		m.look = null
		m.turn_to = null
		m.job = {}
		m.let_hand("l", 0.02)
		m.let_hand("r", 0.02)
		m.put(Transform3D(Basis(Vector3.UP, PI), _up(LIFT_IN[first])))
		first += 1
	ShipDecks.set_doors(info.lift, 0.35)
	_car.position = _up(Vector3(5.5, 2.05, 15.9))
	_car.visible = true
	Sfx.play("lift_doors", 0.0, 0.03)
	for i in 3:
		for m: FlightMan in men:
			m.tick(1.0 / 30.0)


## The deck, or the catwalk once he is up on it.
func _floor(p: Vector3) -> float:
	return _y + (FlightDeck.floor_at(Vector2(p.x, p.z)) if p.y > _y + 2.5 else 0.0)


func _up(p: Vector3) -> Vector3:
	return p + Vector3.UP * _y


func _out_of_the_way(rig: Node3D) -> void:
	var p := rig.position
	if rig.visible and absf(p.y - _y) < 3.0 and p.x > 3.2 and p.z > 0.5:
		rig.visible = false
		_hidden.append(rig)


func _play_run(dt: float) -> void:
	var l: Dictionary = room._decks.hangar.lift
	ShipDecks.set_doors(l, move_toward(float(l.open), 1.0, dt / 0.55))
	var lead := you if mate == null else mate
	_once("go", 0.16, func(): lead.go(TO_LADDER.map(_up), _at_ladder.bind(lead)))
	if mate != null:
		_once("goes", 0.34, func(): you.go([_up(Vector3(5.7, 0, 13.6)), _up(Vector3(8.0, 0, 12.1)), _up(Vector3(12.4, 0, 11.45)), _up(Vector3(14.55, 0, 11.25))]))
	var mid := lead.pos if mate == null else lead.pos.lerp(you.pos, 0.45)
	var goes := lead.vel if mate == null else lead.vel.lerp(you.vel, 0.45)
	var to := _follow("to", mid + goes * 0.22 + Vector3(0, 1.12, 0), 11.0, dt)
	_look(_up(Vector3(12.25, 0.85, 8.45)), to, lerpf(33.0, 54.0, _e(0.2, 1.9, t)), 1.6)
	if lead.mode == SoiMan.CLIMB and lead.climbed() > 0.25:
		_go("ladder")


func _at_ladder(m: FlightMan) -> void:
	m.rise = 1.0
	m.climb({"at": _up(FlightDeck.LADDER), "out": Vector3(-1, 0, 0), "top": FlightDeck.RUNGS, "done": _off_ladder.bind(m)})


func _off_ladder(m: FlightMan) -> void:
	m.level = null
	m.walk.boxes = []
	var i := 0 if m == you else 1
	var b: Vector3 = FlightDeck.BERTHS[i]
	var z := b.z + 1.3
	m.go([_up(Vector3(16.86, FlightDeck.FLOOR, z + 0.75)), _up(Vector3(16.1, FlightDeck.FLOOR, z)), _up(Vector3(b.x + 2.05, FlightDeck.FLOOR, z)), _up(Vector3(b.x + 1.2, FlightDeck.FLOOR, z - 0.25)), _up(Vector3(b.x + 1.0, FlightDeck.FLOOR, b.z + 0.25))], _at_ship.bind(m, i), false)


func _at_ship(m: FlightMan, i: int) -> void:
	m.boards(ships[i], func(): _said["in%d" % i] = true)


func _into_ladder() -> void:
	pass


func _play_ladder(dt: float) -> void:
	var lead := you if mate == null else mate
	if mate != null and you.mode != SoiMan.CLIMB and not you.on_his_way() and lead.climbed() > 1.55:
		_once("up", 0.0, func(): you.go([_up(Vector3(15.5, 0, 10.92))], _at_ladder.bind(you)))
	var high := lead.climbed() if lead.mode == SoiMan.CLIMB else 5.0
	if high < 2.35:
		# from the foot of it, up after him
		var to := _follow("up", lead.pos + Vector3(0, 1.25, 0), 7.0, dt)
		_look(_up(Vector3(13.55, 0.95, 12.35)), to, 50.0, 1.4)
		return
	# and from the catwalk, as he comes over the edge
	# (you are out of sight on the way up then: nobody waits for the half of it)
	you.rise = 2.1 if you != lead and you.mode == SoiMan.CLIMB and you.climbed() < 3.5 else 1.0
	var who := lead if mate == null or lead.mode == SoiMan.CLIMB or lead.pos.z > 8.0 else you
	var to := _follow("top", who.pos + Vector3(0.1, 1.05, 0), 6.0, dt)
	to.y = maxf(to.y, _y + FlightDeck.FLOOR + 0.45)
	_look(_up(Vector3(15.55, 6.05, 7.75)), to, 50.0, 1.4)
	if you.mode != SoiMan.CLIMB and you.level == null and you.pos.y > _y + 4.0 and you.pos.z < 8.5:
		_go("board")


## From up here: you stand beside her already, and so does he by his.
func _into_deck() -> void:
	_into_run()
	_car.visible = false
	ShipDecks.set_doors(room._decks.hangar.lift, 0.0)
	for i in men.size():
		var m: FlightMan = men[i]
		var z: float = FlightDeck.BERTHS[i].z + 1.3
		m.put(Transform3D(Basis(Vector3.UP, PI if i == 0 else 0.0), _up(Vector3(16.72, FlightDeck.FLOOR, z + (1.9 if i == 0 else -1.7)))))
		m.sprint = false
		_off_ladder(m)
	for i in 3:
		for m: FlightMan in men:
			m.tick(1.0 / 30.0)
	_go.call_deferred("board")


func _play_deck(_dt: float) -> void:
	pass


# ---------------------------------------------------------------- aboard

func _into_board() -> void:
	away = CraftSwap.leave(room._decks.hangar)


func _play_board(dt: float) -> void:
	for m: FlightMan in men:
		# (nobody runs on a wing)
		if m.pos.x < FlightDeck.BERTHS[0].x + 2.35 and m.sprint:
			m.sprint = false
			m.catches = 1.25
	# from behind her and high up: the pad beyond her empties as he gets in
	var s: Vector3 = _up(FlightDeck.BERTHS[0])
	var to := _follow("to", you.pos.lerp(s + Vector3(-3.6, -0.6, -1.6), 0.42) + Vector3(0, 0.75, 0), 4.0, dt)
	var near := _e(0.0, 4.5, t)
	_look(s + Vector3(lerpf(0.9, 0.55, near), lerpf(3.7, 3.2, near), lerpf(5.4, 4.7, near)), to, 50.0, 1.2)
	if you.boarding() >= 0.02:
		# ... and over the rim, from the other side of her
		var x := (ships[0] as Node3D).global_transform
		var c := you.boarding()
		_look(x * Vector3(-2.15 + 0.12 * c, 1.72, -0.62), x * Vector3(0.40 - 0.22 * _e(0.4, 1.8, c), 1.05 - 0.45 * _e(0.5, 1.9, c), -0.10), 48.0, 1.0)
	if you.boarding() > 1.95:
		_go("seat")


func _into_seat() -> void:
	seats = []
	for i in men.size():
		(men[i].rig as Node3D).visible = false
		seats.append(FlightSeat.put(ships[i], LiveLooks.you() if i == 0 else mate_look))
		LiveStage.show_up(seats[i].rig)
	Sfx.play("cockpit_on", -4.0)


func _play_seat(dt: float) -> void:
	var ship: StarFighter = ships[0]
	for i in seats.size():
		var s: StarFighter = ships[i]
		var k := t - 0.35 - 0.2 * i
		s.set_canopy(1.0 - _swing_shut(k / 1.25))
		var f: FlightSeat = seats[i]
		f.looks(lerpf(10.0, -4.0, _e(0.3, 0.9, k)) + 16.0 * _e(1.1, 1.7, k), lerpf(22.0, 2.0, _e(0.5, 1.2, k)))
		s.hands(0.35 * sin(maxf(0.0, k - 1.1) * 5.0) * _e(1.0, 1.3, k) * (1.0 - _e(1.7, 2.1, k)), 0.4 * sin(maxf(0.0, k - 1.0) * 6.2) * _e(1.0, 1.3, k) * (1.0 - _e(1.7, 2.1, k)), 0.0)
	_once("can", 0.35, func(): Sfx.play("servo_turn", -4.0, 0.0, 0.9))
	_once("shut", 1.55, func(): Sfx.play("door_close", -8.0, 0.0, 1.3))
	var x := ship.global_transform
	var k := _e(0.0, 2.6, t)
	_look(x * Vector3(lerpf(-1.36, -1.22, k), lerpf(1.86, 1.66, k), lerpf(-1.42, -1.62, k)), x * Vector3(0.02, 0.50, -0.30), 46.0, 0.8)
	if t > 2.7:
		_go("lift")


## Shut, and it sits down on its seal.
static func _swing_shut(k: float) -> float:
	if k <= 0.0:
		return 0.0
	if k < 1.0:
		return _e(0.0, 1.0, k)
	return 1.0 - 0.006 * exp(-(k - 1.0) * 9.0) * sin((k - 1.0) * 30.0)


# ---------------------------------------------------------------- and off

const UP_AT := 0.95                 ## seconds into "lift" that she leaves her cradle
const RISE := 1.9
const HIGH := 1.35

func _into_lift() -> void:
	Sfx.play("shuttle_start", -3.0, 0.0, 1.25)


func _play_lift(dt: float) -> void:
	_fly_out(t)
	var s: Vector3 = _up(FlightDeck.BERTHS[0])
	var up: float = (ships[0] as Node3D).position.y - FlightDeck.BERTHS[0].y
	_look(s + Vector3(-4.6, -1.9, 6.3), s + Vector3(0.2, 0.35 + up * 0.8, 0.1), 52.0, 1.0)
	if t > UP_AT + RISE * 0.92:
		_said_t = t
		_go("out")


var _said_t := 0.0

func _into_out() -> void:
	pass


func _play_out(dt: float) -> void:
	var at := t + _said_t
	_fly_out(at)
	var a: Vector3 = (ships[0] as Node3D).global_position
	var to := a
	if mate != null:
		to = a.lerp((ships[1] as Node3D).global_position, 0.35 * (1.0 - _e(0.4, 1.8, t)))
	var eye := _up(Vector3(-5.2, 2.3, -15.0))
	_look(eye, _follow("to", to + Vector3(0, 0.3, 0), 16.0, dt), lerpf(58.0, 40.0, _e(1.2, 3.4, t)), 1.4)
	_once("go", 0.9, func(): Sfx.play("v19_pass", -2.0, 0.0, 1.0))
	_once("fold", maxf(0.05, UP_AT + RISE * 0.80 + 0.75 - _said_t), func(): Sfx.play("servo_turn", -7.0, 0.0, 0.85))
	_fade.color = Color(0, 0, 0, _e(3.0, 3.5, t))
	if t > 3.6 and (not hold.is_valid() or not hold.call()):
		_finish()


## Both ships at `at` seconds since the engines caught.
func _fly_out(at: float) -> void:
	var info: Dictionary = room._decks.hangar
	for i in seats.size():
		var s: StarFighter = ships[i]
		var u := at - (0.0 if i == 1 or mate == null else 0.35)
		FlightDeck.bridge(info, i, 1.0 - _e(0.05, 0.85, u))
		var p0: Vector3 = FlightDeck.BERTHS[i]
		var here := _course(i, u, p0)
		var next := _course(i, u + 0.12, p0)
		var last := _course(i, u - 0.12, p0)
		var v := (next - last) / 0.24
		var acc := (next + last - here * 2.0) / 0.0144
		var on := _e(UP_AT, UP_AT + 0.8, u)
		var bob := Vector3(sin(u * 1.7 + i) * 0.03, sin(u * 2.3 + i * 2.0) * 0.035, 0.0) * on
		s.position = here + bob
		var yaw := atan2(-v.x * smoothstep(0.0, 4.0, -v.z), maxf(-v.z, 0.0) + 2.0)
		s.rotation = Vector3(0.05 * _e(UP_AT, UP_AT + 1.0, u) - clampf(-acc.z * 0.008, -0.05, 0.12) , yaw * 0.7, clampf(-acc.x * 0.055, -0.38, 0.38) + sin(u * 1.4 + i) * 0.008 * on)
		s.burn(0.14 * _e(0.15, 0.7, u) + 0.45 * _e(0.6, 1.5, u) + 0.9 * _e(UP_AT + RISE + 0.4, UP_AT + RISE + 1.6, u))
		# (her wings come down once she's off the cradle with room on both sides)
		var free := UP_AT + RISE * 0.80 + (1.1 if i == 0 else 0.75)
		s.set_fold(1.0 - _e(free, free + 1.65, u))
		var f: FlightSeat = seats[i]
		f.looks(-14.0 * _e(0.2, 0.6, u) * (1.0 - _e(1.3, 1.8, u)) + 22.0 * _e(1.6, 2.2, u) * (1.0 - _e(3.0, 3.6, u)), 2.0)
		s.hands(-0.5 * _e(UP_AT, UP_AT + 0.6, u) * (1.0 - _e(UP_AT + 1.4, UP_AT + 2.0, u)), clampf(-acc.x * 0.08, -1.0, 1.0), clampf(u * 0.4 - 0.4, -0.2, 1.0))


## Straight up off the cradle, in over the empty pad, and out.
func _course(i: int, u: float, p0: Vector3) -> Vector3:
	var up := _e(UP_AT, UP_AT + RISE, u) * HIGH
	var from := UP_AT + RISE * 0.80
	var side := _e(from, from + 2.3, u)
	var go := maxf(0.0, u - from - (0.75 if i == 0 else 0.25))
	return Vector3(lerpf(p0.x, 1.2 if i == 0 else -0.6, side), p0.y + up + 0.9 * side, p0.z - 1.9 * go * go - 1.75 * go * go * go)


func _finish() -> void:
	ended = true
	over.emit()


## Straight to the end of it.
func skip() -> void:
	if ended:
		return
	_fade.color = Color.BLACK
	_finish()


## The rooms as they were: call it once they're out of sight, or as you are to
## be back in them.
func put_back() -> void:
	ended = true
	for r in _hidden:
		if is_instance_valid(r):
			(r as Node3D).visible = true
	for f: FlightSeat in seats:
		if is_instance_valid(f.rig):
			f.rig.queue_free()
	var info: Dictionary = room._decks.hangar
	for i in ships.size():
		var s: StarFighter = ships[i]
		s.position = FlightDeck.BERTHS[i]
		s.rotation = Vector3.ZERO
		s.burn(0.0)
		s.set_canopy(1.0)
		s.set_fold(1.0)
		s.hands(0, 0, 0)
		FlightDeck.bridge(info, i, 1.0)
	if away != null and is_instance_valid(away):
		away.back()
	ShipDecks.set_doors(info.lift, 0.0)
	ShipDecks.set_doors(room._dressing.lift, 0.0)
	room.staged = null
	room._layer.visible = _was.layer and room.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_free()
