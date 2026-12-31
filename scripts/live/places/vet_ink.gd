extends VetPlace
## Scene 22: the command room of the Mixoo-1 that evening. The table is off,
## the lights are down, and Minks has his book open on it under one lamp:
## seven names in pencil on the left, a clean page on the right, and this time
## he has a pen.
##
## Metres, y up. The book lies on the rim of the table at +z, and whoever
## writes stands there and leans over it. You stand at the table's edge to his
## left. (The room is turned a little under all that, so that behind him there
## is something to look at.)
##
## Cues:
##   write NAME|NUMBER|LINE    whoever has the pen writes it, letter by letter: two lines, in ink
##   pen                       Minks gives it to the one who came back, and makes room for him

const TURNED := -45.0                     # the room, under this scene
const DECK := RoomDressing.DAIS_H
const TOP := 0.8945                       # the flat ring of the table
const BOOK_AT := Vector3(0.0, TOP + 0.0105, 0.655)
const BOOK_TIPS := 5.0                    # degrees: its near edge lies up on the rim
const FOOT_BACK := 0.16                   # metres further back his left foot is as he's bent over the page

signal ticked(delta: float)

var crew := {}                            # id -> VetFieldsMan
var writer := "minks"                     # who has the pen
var row := 0                              # how many are in ink already
var _room: Node3D
var _book: NamesBook
var _left: NamesBook.Leaf
var _right: NamesBook.Leaf
var _pen: Node3D
var _scratch: AudioStreamPlayer3D
var _nib := Vector3.ZERO                  # where the point of the pen is to be
var _nib_hand := Vector3.ZERO             # the same as his hand has it: it doesn't follow every loop
var _tip_off := Vector3(-0.07, -0.05, -0.06)   # from his palm to the point of the pen, as he holds it
var _at_it := {"minks": 1.0, "mate": 0.0} # how far each is bent over the page
var _with := {"minks": 1.0, "mate": 0.0}  # in whose hand the pen is
var _grip_w := {"minks": 1.0, "mate": 0.0}
var _on_paper := 0.0                      # how strictly the pen keeps to the line
var _busy := false
var _lamp: SpotLight3D
var _taken := {}
var _t := 0.0
var seen := Callable()                   # a test looks at a man here, once he is posed: seen.call(id)


func build(_args: Array) -> void:
	var t0 := Time.get_ticks_msec()
	for f in [_put_room, _put_book, _light_, _marks, _people]:
		f.call()
		if OS.get_environment("TIMES") != "":
			print("  ", f.get_method(), " ", Time.get_ticks_msec() - t0)
			t0 = Time.get_ticks_msec()
	_cams()
	floor_at = floor_y
	sound = "room_war"
	sound_db = -13.0
	rim = 0.42


# ================================================================ the room, the table, the lamp

func _put_room() -> void:
	_room = Node3D.new()
	_room.name = "WarRoom"
	add_child(_room)
	_room.rotation_degrees.y = TURNED
	var info := {"spinners": [], "walls": [], "boxes": [], "circles": []}
	var step := TAU / RoomDressing.SIDES
	var side := 2.0 * RoomDressing.RADIUS * tan(step / 2.0)
	RoomDressing._floor(_room)
	RoomDressing._dais(_room)
	for i in RoomDressing.SIDES:
		var pivot := Node3D.new()
		pivot.rotation.y = i * step + PI
		_room.add_child(pivot)
		match String(RoomDressing.LAYOUT[i]):
			"window":
				RoomDressing._viewport_wall(pivot, side, RoomDressing.RADIUS, info)
			"door":
				RoomDressing._door_wall(pivot, side, RoomDressing.RADIUS, info)
			_:
				RoomDressing._wall(pivot, side, RoomDressing.RADIUS, i, RoomDressing.LAYOUT[i], info)
		# (the doors to the bunks and the mess are shut)
		for d in [[RoomDressing.SIDE_WALL, RoomDressing.SIDE_AT, RoomDressing.SIDE_W, RoomDressing.SIDE_H], [RoomDressing.MESS_WALL, RoomDressing.MESS_AT, RoomDressing.MESS_W, RoomDressing.MESS_H]]:
			if d[0] == i:
				RoomDressing._box(pivot, Vector3(d[2], d[3], 0.08), Vector3(d[1], float(d[3]) / 2.0, RoomDressing.RADIUS + 0.1), Models.mat(RoomDressing.TRIM, 0.5, 0.5))
				RoomDressing._box(pivot, Vector3(0.03, d[3], 0.03), Vector3(d[1], float(d[3]) / 2.0, RoomDressing.RADIUS + 0.05), Models.mat(RoomDressing.DARK, 0.5, 0.6))
	for i in RoomDressing.SIDES:
		var a := i * step + step / 2.0
		var r := RoomDressing.RADIUS / cos(step / 2.0) - 0.3
		var at := Vector3(-sin(a) * r, 0, -cos(a) * r)
		ShipKit.put(_room, "Column_Hollow", at, a, Vector3(0.68, RoomDressing.HEIGHT / 5.0, 0.68), "war")
	RoomDressing._ceiling(_room, RoomDressing.RADIUS)
	(info.window_space as Node3D).visible = false
	(info.window_planet as Node3D).visible = false
	# Night: what is left of her own lamps.
	for l: Light3D in _room.find_children("*", "Light3D", true, false):
		if l == info.get("window_glow"):
			continue
		l.visible = false
	for pivot in _room.get_children():
		VetKit.weld(pivot, [info.window_dome])
	var table: Node3D = Models.load_model(["res://assets/models/holotable.glb"])
	_room.add_child(table)
	for m: MeshInstance3D in table.find_children("*", "MeshInstance3D", true, false):
		var was := m.get_active_material(0) as BaseMaterial3D
		if was != null and was.resource_name in ["Glow", "M_Screens"]:
			var off := was.duplicate() as BaseMaterial3D
			off.emission_enabled = false
			off.albedo_color = Color("1a222e")
			off.roughness = 0.35
			m.set_surface_override_material(0, off)


func _light_() -> void:
	light = Node3D.new()
	add_child(light)
	env.ambient_light_color = Color("2c3b55")
	env.ambient_light_energy = 1.15
	# One lamp on the table, over the book, from the left: his hand is never in its way.
	var at := Vector3(-0.47, TOP, 0.42)
	var to := BOOK_AT + Vector3(0.05, 0.02, 0.02)
	var yaw := rad_to_deg(atan2(to.x - at.x, to.z - at.z))
	VetProps.put(self, "lamp_desk", at, yaw)
	# (its clamp holds on to the lip of a steel weight that stands on the glass)
	var weight := Node3D.new()
	weight.name = "LampWeight"
	add_child(weight)
	weight.position = at
	weight.rotation_degrees.y = yaw
	var steel := VetKit.worn(Color("3c4648"), 0.3, 0.5, 0.45, 0.6, 0.0)
	VetKit.box(weight, Vector3(0.100, 0.050, 0.076), Vector3(0, 0.0250, 0.084), steel)
	VetKit.box(weight, Vector3(0.112, 0.014, 0.122), Vector3(0, 0.0565, 0.064), steel)
	var bulb := at + Basis(Vector3.UP, deg_to_rad(yaw)) * VetProps.bulb_of("lamp_desk")
	_lamp = ShipKit.spot(light, bulb, to, Color("ffdca8"), 1.15, 62, 4.2, true)
	_lamp.spot_attenuation = 0.8
	ShipKit.lamp(light, bulb + Vector3(0.04, 0.05, 0.08), Color("ffcf94"), 0.42, 2.6, false)
	# What the ship leaves on at night, and the stars at the window.
	for e in [[Vector3(0.0, 4.4, -0.4), Color("7f9fd4"), 1.9, 8.5], [Vector3(3.2, 2.6, -4.6), Color("5fa0e0"), 1.1, 6.0], [Vector3(-3.6, 2.6, -4.2), Color("6f8fc8"), 0.9, 6.0], [Vector3(4.6, 2.6, 2.6), Color("ffb070"), 0.6, 5.0], [Vector3(-4.2, 2.6, 3.4), Color("6f93cc"), 0.6, 5.0]]:
		ShipKit.lamp(light, e[0], e[1], e[2], e[3], false)


func floor_y(p: Vector2) -> float:
	return DECK if p.length() < RoomDressing.DAIS_R else 0.0


# ================================================================ the book

func _put_book() -> void:
	_book = NamesBook.new()
	add_child(_book)
	_book.position = BOOK_AT
	_book.rotation_degrees = Vector3(BOOK_TIPS, 4.0, 0)
	_left = _book.left
	_right = _book.right
	_book.names()
	# The pen: dark, a brass point. Its own y runs from the point to the end.
	_pen = Node3D.new()
	_pen.name = "Pen"
	add_child(_pen)
	var body := VetKit.worn(Color("20242c"), 0.2, 0.3, 0.3, 0.5, 0.0)
	var brass := VetKit.worn(Color("b98f3a"), 0.2, 0.4, 0.3, 0.8, 0.0)
	VetKit.lathe(_pen, [[0.0002, 0.0], [0.0016, 0.007], [0.0022, 0.013]], brass, Vector3.ZERO, 12)
	VetKit.lathe(_pen, [[0.0024, 0.013], [0.0042, 0.024], [0.0046, 0.060], [0.0047, 0.132], [0.0034, 0.138], [0.0, 0.139]], body, Vector3.ZERO, 14)
	VetKit.lathe(_pen, [[0.0050, 0.084], [0.0051, 0.087], [0.0050, 0.090]], brass, Vector3.ZERO, 14)
	_scratch = AudioStreamPlayer3D.new()
	_scratch.unit_size = 1.6
	_scratch.max_distance = 9.0
	_book.add_child(_scratch)


## Where a spot on the right-hand page is, in the place.
func _spot(p: Vector2, up := 0.0) -> Vector3:
	return _book.transform * _book.spot(p, up)


# ================================================================ where, and who

func _marks() -> void:
	start = "start"
	mark("start", Vector3(-1.22, DECK, 0.78), 96.0)
	mark("book", Vector3(0.25, DECK, 1.30), 186.0)       # whoever writes
	mark("mate", Vector3(1.13, DECK, 1.13), 236.0)
	mark("beside", Vector3(-0.52, DECK, 1.74), 158.0)    # where Minks goes to make room
	mark("vale", Vector3(0.62, DECK, -1.38), -20.0)
	mark("door", _room.transform * Vector3(0, 0, 6.4), 180.0 + TURNED)
	# To sit and look from: over the page, and from where you stand.
	marks["page"] = _seen_from(Vector3(-0.022, 1.24, 0.80), Vector3(-0.012, TOP, 0.655))
	marks["table"] = _seen_from(Vector3(-1.08, 1.64, 0.86), Vector3(0.30, 1.02, 0.52))
	circles.append([Vector2.ZERO, 1.12])
	for i in RoomDressing.SIDES:
		var out := _room.basis * RoomDressing.wall_out(i)
		walls.append([Vector2(out.x, out.z), RoomDressing.RADIUS - 1.6])


static func _seen_from(eye: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(to - eye, Vector3.UP, true), eye)


func _people() -> void:
	for id in ["minks", "vale"]:
		var r := TrooperRig.create(VetMen.TALL, Color.WHITE, Cast.look_of(id), false)
		r.anim_set = "hub"
		r.anim = "gest/idle_neutral"
		add_child(r)
		r.transform = marks["book" if id == "minks" else "vale"]
		men[id] = r
	var mate := person("mate", "mate", {"flour": 0.0})
	mate.anim = "gest/idle_neutral"
	for id in ["minks", "vale", "mate"]:
		var m := VetFieldsMan.new(men[id], floor_y)
		m.gait = {"minks": "plain", "vale": "plain", "mate": "easy"}[id]
		m.pace = {"minks": 0.95, "vale": 1.0, "mate": 0.85}[id]
		m.stand = {"minks": "gest/idle_neutral", "vale": "walk/folded", "mate": "gest/idle_neutral"}[id]
		m.step_db = -14.0
		m.careful = true
		crew[id] = m
		m.play(m.stand, 0.0)
	_nib = _spot(Vector2(300, 240), 0.045)
	_nib_hand = _nib
	_lean_in("minks", 0.02)


func _cams() -> void:
	var all := AABB(Vector3(-9, -1, -9), Vector3(18, 7, 18))
	camera("corner", Vector3(-3.15, 2.45, -1.55), Vector3(0.12, 1.02, 0.62), 38, all)
	camera("far", Vector3(2.9, 2.5, 3.5), Vector3(-0.05, 1.0, 0.1), 46, null)
	camera("page", Vector3(-0.022, 1.37, 0.865), Vector3(-0.012, TOP, 0.650), 42, null)
	camera("across", Vector3(0.02, 1.62, -1.12), Vector3(0.50, 1.12, 1.0), 44, null)


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	if delta <= 0.0:
		return
	_t += delta
	_hold_them(delta)
	_wait_well(delta)
	for m: VetFieldsMan in crew.values():
		m.tick(delta)
	ticked.emit(delta)
	_nib_hand = _nib_hand.lerp(_nib, 1.0 - exp(-17.0 * delta))
	if _t > 0.3 and not _busy:
		_left.rest()
		_right.rest()


## Whoever only stands there shifts his weight now and then, and looks from
## the book to whoever stands across it.
func _wait_well(delta: float) -> void:
	for id: String in crew:
		var m: VetFieldsMan = crew[id]
		_idle[id] = float(_idle.get(id, {"minks": 7.0, "vale": 3.5, "mate": 2.0}[id])) - delta
		if _idle[id] > 0.0:
			continue
		_idle[id] = rng.randf_range(5.0, 8.5)
		if m.busy() or float(_at_it.get(id, 0.0)) > 0.0 or (_busy and id == "mate") or m.rig.is_gesturing():
			continue
		m.rig.gesture("gest/weight_shift", 0.5, 0.9)
		if get_parent() == null or not get_parent().get_parent() is LiveStage:
			var at: Array = [_book.position, (men["vale" if id != "vale" else "mate"] as Node3D).position + Vector3(0, 1.6, 0), (marks.start as Transform3D).origin + Vector3(0, 1.6, 0)]
			m.look(at[rng.randi() % 3])


var _idle := {}


## The scene player leaves the three of them to this place: it only says where
## they look.
func _hold_them(delta: float) -> void:
	var stage := get_parent().get_parent() as LiveStage if get_parent() != null else null
	for id: String in crew:
		var w: VetFieldsMan = crew[id]
		if stage != null and stage.men.has(id):
			var lm: LiveMan = stage.men[id]
			if not _taken.has(id):
				_taken[id] = true
				lm.free = true
				if lm.body != null:
					w.body = lm.body
					w.body.bow = w._bow[0]
					w.body.upright = true
					w.body.loose = true
			if lm.free:
				lm._mind(delta)
				if not _eyes.has(id):
					w.look(lm.looks)
		if w.body != null and is_instance_valid(w.body):
			w.body.after = _posed.bind(id)


var _eyes := {}                           # id -> what this place has him look at

func _look(id: String, at: Variant) -> void:
	if at is Vector3:
		_eyes[id] = at
		(crew[id] as VetFieldsMan).look(at)
	else:
		_eyes.erase(id)
		(crew[id] as VetFieldsMan).look(Vector3.INF)


## He is posed for this frame: his fingers close on the pen, and the pen goes
## where his hand is.
func _posed(delta: float, id: String) -> void:
	_pose(delta, id)
	if seen.is_valid():
		seen.call(id)


func _pose(delta: float, id: String) -> void:
	var m: VetFieldsMan = crew[id]
	m._after(delta)
	# (else his thigh would stand in the table's edge)
	var at_it := float(_at_it.get(id, 0.0))
	if at_it > 0.0:
		var back := minf(at_it * 2.0, 1.0)      # (the foot goes first, then his back)
		m.rig.put_foot("l", m.rig.bone_pos("l_foot") + Vector3(0, 0.03 * sin(PI * back), FOOT_BACK * TrooperRig.ease(back)))
	var w := float(_with.get(id, 0.0))
	var g := float(_grip_w.get(id, 0.0))
	PenHand.hold(m.rig, g)
	if w <= 0.0:
		return
	var at := PenHand.lies(m.rig)
	if id != writer:
		return
	if _offer > 0.0 and id == "minks":
		at = _held_out(at, m.rig)
	if _given != Transform3D.IDENTITY and _passed < 1.0:
		at = _given.interpolate_with(at, TrooperRig.ease(_passed))
	var k := _on_paper
	if float(_at_it[id]) > 0.98:
		_tip_off = at.origin - m.rig.palm_point("r")
	if k > 0.0:
		# (the point is on the line, whatever his hand does: he moves it with his fingers)
		var web := at * Vector3(0, 0.10, 0)
		var tip := at.origin.lerp(_nib, k)
		at = PenHand.along(tip, web - tip)
	_pen.transform = at


var _given := Transform3D.IDENTITY
var _passed := 1.0
var _offer := 0.0                         # how far Minks has turned the pen to hold it out
var _across := Vector3.RIGHT              # from him to the one who takes it


## The pen turned over between his fingertips, up past the side of his first
## finger, so that its other end points at whoever takes it.
func _held_out(at: Transform3D, r: TrooperRig) -> Transform3D:
	var pads := at.origin + at.basis.y * PenHand.POINT
	var up := (r.global_basis.orthonormalized() * Vector3(0.35, 0.9, 0.0)).normalized()
	var out := (_across + Vector3(0, 0.22, 0)).normalized()
	var u := TrooperRig.ease(_offer)
	var way := at.basis.y.slerp(up, u * 2.0) if u < 0.5 else up.slerp(out, u * 2.0 - 1.0)
	return PenHand.along(pads - way * lerpf(PenHand.POINT, 0.020, u), way)


## A hand that takes the pen by that end.
func _takes(id: String) -> Array:
	var fingers := (-_across + Vector3(0, -0.10, 0)).normalized()
	var palm := _across.cross(Vector3.UP) * 0.75 + Vector3(0, -0.65, 0)
	palm = (palm - fingers * palm.dot(fingers)).normalized()
	var pads := Basis(fingers, palm, fingers.cross(palm)) * PenHand.pads(men[id])
	return [_pen.transform * Vector3(0, 0.112, 0) - pads, fingers, palm, Vector3(-0.6, -0.8, -0.2), 0.6]


# ================================================================ hands

## Where a hand that writes goes: so that the pen in it is on the line.
func _writes(id: String) -> Array:
	var b := (men[id] as TrooperRig).global_basis.orthonormalized()
	return [_nib_hand - _tip_off, (b * Vector3(0.42, -0.40, 0.82)).normalized(), (b * Vector3(0.62, -0.72, -0.10)).normalized(), Vector3(-0.8, -0.35, -0.35), 0.6]


## The other hand holds the book open, low on the left-hand page.
func _holds(id: String) -> Array:
	var b := (men[id] as TrooperRig).global_basis.orthonormalized()
	var at := _book.transform * Vector3(-0.150 * NamesBook.BIG, NamesBook.lies(1.0) + 0.006, 0.066 * NamesBook.BIG)
	return [at, (b * Vector3(-0.30, -0.10, 0.95)).normalized(), Vector3.DOWN, Vector3(0.8, -0.2, -0.35), 0.12]


func _lean_in(id: String, secs: float) -> void:
	var m: VetFieldsMan = crew[id]
	if secs < 0.1:                       # (he has been at it before you see him)
		m._bow = [42.0, 42.0, 1.0, 42.0, 1.0]
		m.body.bow = 42.0
	m.bow(42.0 if id == "minks" else 38.0, secs * 1.15)
	m.turn_bone("chest", Vector3(0, 13, 0), secs * 1.15)
	m.hand("l", _holds.bind(id), secs, Vector3(0, 0.05, 0))
	m.hand("r", _writes.bind(id), secs * 1.1, Vector3(0, 0.06, 0))
	_look(id, _book.transform * Vector3(0.09, 0, 0))


func _stand_up(id: String, secs: float) -> void:
	var m: VetFieldsMan = crew[id]
	m.bow(0.0, secs * 1.2)
	m.turn_bone("chest", Vector3.ZERO, secs * 1.2)
	m.let_go("l", secs)
	m.hand("r", _before_him.bind(id), secs, Vector3(0, 0.03, 0))
	_look(id, null)


## His left hand out of the table's way while he turns beside it. (The long hint has
## his elbow down from the start: it went up to his shoulder on the way there.)
func _by_belt(id: String) -> Array:
	var r: TrooperRig = men[id]
	var b := r.global_basis.orthonormalized()
	# (his belt goes ahead of his boots or stays behind them as he walks)
	var belt := r.bone_moved("pelvis") * Vector3(0, 0.97 * r.size(), 0) - r.global_position
	return [r.global_position + Vector3(belt.x, 0, belt.z) + b * Vector3(0.13, 1.04, 0.31), (b * Vector3(-0.62, 0.12, 0.76)).normalized(), (b * Vector3(-0.60, -0.45, -0.62)).normalized(), Vector3(2.2, -4.5, -1.5), 0.35]


## The pen in front of his chest.
func _before_him(id: String) -> Array:
	var r: TrooperRig = men[id]
	var b := r.global_basis.orthonormalized()
	return [r.global_position + b * Vector3(-0.10, 1.08, 0.30), (b * Vector3(0.62, 0.30, 0.72)).normalized(), (b * Vector3(0.55, -0.35, -0.75)).normalized(), Vector3(-0.8, -0.6, -0.2), 0.6]


# ================================================================ cues

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"write": _write(" ".join(PackedStringArray(args)))
		"pen": _give()
		_: return false
	return true


func _secs(t: float) -> void:
	while t > 0.0:
		t -= await ticked


## fn.call(0 to 1) over so many seconds.
func _during(secs: float, fn: Callable) -> void:
	var t := 0.0
	while t < secs:
		t += await ticked
		fn.call(clampf(t / secs, 0.0, 1.0))


func _write(what: String) -> void:
	while _busy:
		await ticked
	_busy = true
	var p := what.split("|")
	var called := p[0].strip_edges()
	var number := p[1].strip_edges() if p.size() > 1 else ""
	var words := p[2].strip_edges() if p.size() > 2 else ""
	if row == 0 and String(Game.flags.get("v_unnamed", "no")) == "yes":
		called += ", 77th"                # (he never had a name before)
	var who := writer
	var h: Dictionary = NamesBook.HANDS[who]
	var y := 200.0 + row * 262.0
	row += 1
	var strokes := NamesBook.strokes(called, who, Vector2(104, y), 74.0 * float(h.big))
	var end := 104.0
	for s: PackedVector2Array in strokes:
		for q in s:
			end = maxf(end, q.x)
	if number != "" and number != called and not called.contains(number):
		var x := maxf(end + 60.0, 480.0)
		strokes.append_array(NamesBook.strokes(number, who, Vector2(minf(x, 600.0), y - 4.0), 38.0 * float(h.big)))
	for l in _fits(words, who, 47.0 * float(h.big), 700.0):
		y += 84.0
		strokes.append_array(NamesBook.strokes(l, who, Vector2(136, y), 47.0 * float(h.big)))
	# To the paper.
	if float(_at_it[who]) < 0.98:
		_lean_in(who, 1.1)
		_nib = _spot(strokes[0][0], 0.03)
		await _during(1.2, func(u: float) -> void: _at_it[who] = u)
	var speed := 0.0
	for s: PackedVector2Array in strokes:
		speed += CrewPaths.length(s)
	speed = maxf(speed / (float(called.length() + number.length() + words.length()) / float(h.pace)), 300.0) * 1.35
	var here := _nib
	var was_x: float = strokes[0][0].x
	var letters := 0
	for s: PackedVector2Array in strokes:
		# Over to where the next one begins ...
		var to: Vector2 = s[0]
		var gap := here.distance_to(_spot(to))
		var high := clampf(gap * 0.28, 0.0016, 0.012)
		var from := here
		var lift := clampf(gap / 0.30, 0.045, 0.55)
		if gap > 0.0012:
			if gap > 0.05:
				await _secs(0.12)
			await _during(lift, func(u: float) -> void:
				var e := u * u * (3.0 - 2.0 * u)
				_nib = from.lerp(_spot(to), e) + Vector3.UP * high * 4.0 * e * (1.0 - e)
				_on_paper = move_toward(_on_paper, 1.0, 0.12))
		if letters % 4 == 0:
			_scratches()
		letters += 1
		# ... and along it.
		var long := CrewPaths.length(s)
		var secs := maxf(long / speed, 0.045)
		await _during(secs, func(u: float) -> void:
			var e := lerpf(u, u * u * (3.0 - 2.0 * u), 0.55) * long
			var cut := ShipNames.part_of(s, e)
			_nib = _spot(cut[-1])
			_right.now = [cut, NamesBook.INK, 6.6]
			_right.changed())
		_right.done.append([s, NamesBook.INK, 6.6])
		_right.now = []
		here = _nib
		was_x = s[-1].x
	_right.changed()
	# The pen comes up, and he looks at it.
	var off := here
	await _during(0.7, func(u: float) -> void:
		var e := TrooperRig.ease(u)
		_nib = off + (Vector3(0.012, 0.035, 0.012)) * e
		_on_paper = 1.0 - e)
	_busy = false
	done.emit("write")


## Words on as many lines as they need.
func _fits(words: String, who: String, tall: float, wide: float) -> Array:
	var out := []
	var line := ""
	for w in words.split(" ", false):
		var more := (line + " " + w).strip_edges()
		if line != "" and float(BookPages.hand(more, NamesBook.HANDS[who].wild).wide) * float(NamesBook.HANDS[who].wide) * tall > wide:
			out.append(line)
			line = w
		else:
			line = more
	if line != "":
		out.append(line)
	return out


func _scratches() -> void:
	if Sfx.muted:
		return
	_scratch.stream = Sfx.stream("broom_sweep_%d" % (1 + randi() % 3))
	_scratch.volume_db = -27.0
	_scratch.pitch_scale = randf_range(2.3, 3.1)
	if _scratch.stream != null and _scratch.is_inside_tree():
		_scratch.play()


## Minks straightens up and holds it out; the other one takes it. Then he
## makes room, and the other one goes to the book.
func _give() -> void:
	while _busy:
		await ticked
	_busy = true
	var a: VetFieldsMan = crew.minks
	var b: VetFieldsMan = crew.mate
	_stand_up("minks", 1.0)
	a.hand("l", _by_belt.bind("minks"), 1.0, Vector3(-0.10, 0.10, -0.06))
	_during(0.8, func(u: float) -> void: _at_it.minks = 1.0 - u)
	# (a step back first: turning where he is he'd have his left leg in the table)
	var clear := a.at() + Vector3(0, 0, 0.34)
	a.back_first = true
	a.go([clear], atan2(b.at().x - clear.x, b.at().z - clear.z))
	a.play(a._backwards(), 0.4, 0.6)      # (the left one first)
	await _secs(0.65)
	_look("minks", b.at() + Vector3(0, 1.55, 0))
	await _secs(0.35)
	b.face_at(clear)
	_look("mate", clear + Vector3(0, 1.55, 0))
	while a.busy():
		await ticked
	a.back_first = false
	var mid := (a.at() + b.at()) * 0.5
	var across := (b.at() - a.at()).normalized()
	var between := Vector3(mid.x, DECK + 1.13, mid.z)
	_across = across
	a.hand("r", func() -> Array: return [between - across * 0.10 + Vector3(0, 0.0, 0), (across + Vector3(0, 0.12, 0)).normalized(), (across.cross(Vector3.UP) * -0.8 + Vector3(0, 0.55, 0)).normalized(), Vector3(-0.6, -0.8, -0.2), 0.6], 0.95, Vector3(0, 0.02, 0))
	_during(0.75, func(u: float) -> void: _offer = u)
	await _secs(0.6)
	b.hand("r", _takes.bind("mate"), 0.9, Vector3(0, 0.03, 0))
	await _secs(0.5)
	await _during(0.45, func(u: float) -> void: _grip_w.mate = TrooperRig.ease(u))
	await _secs(0.15)
	Sfx.play_at("job_cloth", b.rig, -20.0)
	_given = _pen.transform
	_passed = 0.0
	_offer = 0.0
	writer = "mate"
	_with = {"minks": 0.0, "mate": 1.0}
	_during(0.45, func(u: float) -> void: _passed = u)
	await _during(0.3, func(u: float) -> void: _grip_w.minks = 1.0 - TrooperRig.ease(u))
	a.let_go("r", 0.9)
	b.hand("r", _before_him.bind("mate"), 1.0, Vector3(0, 0.02, 0))
	await _secs(0.55)
	# Out of his way.
	_look("minks", null)
	var side: Transform3D = marks.beside
	var book: Vector3 = marks.book.origin
	a.go([book + Vector3(-0.12, 0, 0.32), side.origin], side.basis.get_euler().y)
	await _secs(0.8)
	while a.busy() and a.at().distance_to(book) < 0.80:
		await ticked
	_look("mate", _book.transform * Vector3(0.09, 0, 0))
	var at: Transform3D = marks.book
	# (he turns to it a step short of the table, for the same reason)
	b.go([at * Vector3(0, 0, -0.18)], at.basis.get_euler().y)
	b.hand("l", _by_belt.bind("mate"), 0.9)
	a.let_go("l", 0.9)
	while b.busy() or a.busy():
		await ticked
	var short := b.rig.position
	_during(1.2, func(u: float) -> void: b.rig.position = short.lerp(Vector3(at.origin.x, short.y, at.origin.z), u - 0.05 * sin(TAU * u)))
	await _secs(0.35)
	_nib = _spot(Vector2(110, 420), 0.03)
	_nib_hand = _nib
	_look("minks", _book.transform * Vector3(0.09, 0, 0))
	_lean_in("mate", 1.2)
	await _during(1.35, func(u: float) -> void: _at_it.mate = u)
	_busy = false
	done.emit("pen")
