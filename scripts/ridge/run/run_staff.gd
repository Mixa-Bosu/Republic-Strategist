class_name RunStaff
extends RefCounted
## The men in the command room (RunCommand) and what they do there: the captain
## over his map with a pencil, a medic asleep on a crate, one signalman at the
## dead sets and one at the line to the guns, and Epsilon if he came along.
## RunReport tells the story and calls what happens here by name; every man is a
## VetFieldsMan, so that he starts, stops and reaches for things softly.
##
##   s.sees("captain", "rook")      whom or what he looks at (_point knows them)
##   s.captain_points(ways)         ... and so on
##   s.tick(dt)

const STAND := "gest/idle_neutral"
const SITS := "sitting_idle"
const AT_MAP := Vector2(0.12, -1.87)          ## where the captain stands over it,
const AT_SLIT := Vector2(0.60, -2.80)         ## where he watches the plain from,
const READS_AT := Vector2(0.40, -1.98)        ## where he reads the paper by the lamp,
const TRAY_AT := Vector2(0.62, -1.88)         ## and where he lays it down
const ON_PHONE := Vector2(-1.02, 0.02)        ## and where he takes the handset
const WAKES_AT := Vector2(2.24, 0.44)         ## the signalman, to shake the medic
const IN_DOOR := Vector2(0.34, 2.40)          ## the medic, in the end
const PACKS_AT := Vector2(2.24, 0.50)         ## ... and where he sees to his bag
const LEAN := 33.0                            ## degrees the captain is bent over the map
const BENDS := 17.0                           ## ... and his head further than his eyes go, over what he holds
const DOWN := ["paper", "tray"]
const BURIED := Vector4(0.95, 0.70, 0.85, 0.30)      ## the mud Epsilon has on him (TrooperMud)
const PENCIL_LIES := Vector3(-0.16, 0.0, -1.34)

## One thing that somebody has in his hand, or that lies somewhere: to.call() is
## where it is (world). It goes from one place to the next in its own time.
class Thing:
	var node: Node3D
	var to: Callable
	var arc := Vector3.ZERO
	var from := Transform3D.IDENTITY
	var k := 1.0
	var secs := 0.3

	func _init(n: Node3D, where: Callable) -> void:
		node = n
		to = where

	func goes(where: Callable, in_secs := 0.3, over := Vector3.ZERO) -> void:
		from = node.global_transform
		to = where
		secs = maxf(in_secs, 0.01)
		arc = over
		k = 0.0

	func tick(dt: float) -> void:
		if not is_instance_valid(node) or not node.is_inside_tree():
			return
		k = minf(1.0, k + dt / secs)
		var at: Transform3D = to.call()
		if k < 1.0:
			var e := TrooperRig.ease(k)
			at = from.interpolate_with(at, e)
			at.origin += arc * sin(PI * e)
		node.global_transform = at


var part: RunPart
var room: RunCommand
var captain: VetFieldsMan
var medic: VetFieldsMan
var sets: VetFieldsMan
var line: VetFieldsMan
var epsilon: VetFieldsMan                ## null: he isn't here
var men := {}                            ## who -> VetFieldsMan
var eyes := {}                           ## who -> what he looks at
var things := {}                         ## what -> Thing
var lids := {}                           ## who -> RunLids
var _t := 0.0
var _jobs: Array = []                    # [when, what]
# the captain's pencil
var _nib := Vector3.ZERO                 # where its point is to be
var _nib_way: Array = []                 # and where it goes from there
var _nib_v := 0.09
var _tip := Vector3(0.0, -0.03, 0.07)    # from the middle of his palm to the point of it
var _pen := 1.0                          # his fingers round it
var _pen_to := 1.0
var _writes := false
var _strokes := 0
var _reads := 0.0                        # his head down over something he holds
# the medic, the sets, Epsilon
var _asleep := 1.0
var _asleep_to := 1.0
var _wakes := false                      # the signalman is on his way to him
var _hand_t := 1.0
var _dozes := 0.0
var _dozes_to := 0.0
var _seat := {}                          # who -> [seat, stands, seconds into it, up or down]
var _strap: MeshInstance3D
var _bag_on := 0.0                       # the strap over his shoulder, 0 to 1
var _cord: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func _init(p: RunPart, with_epsilon: bool) -> void:
	part = p
	room = p.place
	_rng.seed = 21
	captain = _man("captain", "captain", AT_MAP, 0.0, STAND)
	medic = _man("medic", "medic", _flat(room.marks.medic), -90.0, SITS)
	sets = _man("sets", "hand", _flat(room.marks.set), -90.0, SITS)
	line = _man("line", "sentry", _flat(room.marks.line), 0.0, STAND)
	if with_epsilon:
		epsilon = _man("epsilon", "epsilon", Vector2(1.05, 6.6), 180.0, STAND)
		epsilon.gait = "limp"
		epsilon.pace = 0.95
		TrooperMud.level_to(epsilon.rig, BURIED)
	captain.gait = "officer"
	captain.pace = 1.2
	medic.gait = "tired"
	_things()
	_start()


static func _flat(m: Variant) -> Vector2:
	var p: Vector3 = (m as Transform3D).origin if m is Transform3D else m
	return Vector2(p.x, p.z)


func _man(called: String, look: String, at: Vector2, deg: float, clip: String) -> VetFieldsMan:
	var r := RidgeMen.make(room, look, {"helmet": called == "epsilon", "at": Vector3(at.x, room.lie(at.x, at.y), at.y), "yaw": deg, "mud": 0.75})
	var m := VetFieldsMan.new(r, func(p: Vector2) -> float: return room.lie(p.x, p.y))
	m.careful = true
	m.stand = STAND
	r.play_anim(clip, 0.0, _rng.randf() * 3.0)
	m.body.after = _posed.bind(called)
	lids[called] = RunLids.on(r)
	men[called] = m
	return m


# ================================================================ how it is as he comes in

func _things() -> void:
	var pencil := VetLiftKit.pencil(room)
	pencil.visible = true
	things.pencil = Thing.new(pencil, _pencil_held)
	things.handset = Thing.new(room.phone.phone, _at_ear.bind("line"))
	(room.phone.phone as Node3D).top_level = true
	var bag := RunDesk.bag(room, room)
	things.bag = Thing.new(bag.node, func() -> Transform3D: return BAG_LIES)
	_strap = _ribbon(bag.cloth)
	_cord = _ribbon(LiveSet.worn(Color("17181a"), 0.5, 0.4, 0.7, 0.0, 0.0, true))
	medic.rig.wear(false, false)


func _ribbon(mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = ImmediateMesh.new()
	var m := mat.duplicate() as Material
	if m is BaseMaterial3D:
		(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	n.material_override = m
	room.add_child(n)
	return n


const BAG_LIES := Transform3D(Basis(Vector3(-0.2588, 0, 0.9659), Vector3(0, 1, 0), Vector3(-0.9659, 0, -0.2588)), Vector3(2.98, RunCommand.FLOOR + 0.442 + 0.125, 0.50))

func _start() -> void:
	# the captain: bent over it, his left hand on the table, writing
	captain._bow = [LEAN, LEAN, 1.0, LEAN, 1.0]
	captain.body.bow = LEAN
	captain.hand("l", _left_on_map, 0.01)
	captain.hand("r", _writing, 0.01)
	_nib = chart_at(0.31, 0.70)
	_writes = true
	eyes.captain = "map"
	# the medic: asleep, sitting up
	medic.body.still = true
	medic.body.upright = false
	medic.rig.position.y += SEAT.crate
	medic._bow = [-9.0, -9.0, 1.0, -9.0, 1.0]
	medic.body.bow = -9.0
	medic.hand("l", _in_lap.bind("medic", "l"), 0.01)
	medic.hand("r", _in_lap.bind("medic", "r"), 0.01)
	eyes.medic = ""
	# the one at the sets: a knob, a wire
	sets.body.still = true
	sets.body.upright = false
	sets.rig.position.y += SEAT.stool
	sets.bow(13.0, 0.01)
	sets.hand("l", _set_side, 0.01)
	sets.hand("r", _set_knob, 0.01)
	eyes.sets = "set"
	# the one at the line
	line.hand("r", _holds_handset.bind("line"), 0.01)
	line.hand("l", _on_cases, 0.01)
	line.bow(6.0, 0.01)
	eyes.line = "phone"
	eyes.epsilon = ""


const SEAT := {"crate": -0.075, "stool": -0.02, "chair": 0.02}     ## metres his seat is higher than the clip has it


# ================================================================ where things are

## A place on the map, u from its left edge and v from its top.
func chart_at(u: float, v: float) -> Vector3:
	return room.chart.global_transform * Vector3((u - 0.5) * RunDesk.MAP_SIZE.x, 0.004, (v - 0.5) * RunDesk.MAP_SIZE.y)


func head(who: String) -> Vector3:
	return (men[who] as VetFieldsMan).rig.bone_pos("head") + Vector3.UP * 0.08


func _point(what: String) -> Vector3:
	match what:
		"":
			return Vector3.INF
		"rook":
			return room.eye
		"map":
			return _nib + Vector3(0.02, 0, 0.02)
		"set":
			return (room.sets[1].node as Node3D).to_global(Vector3(0.0, 0.13, 0.1))
		"phone":
			return (room.phone.node as Node3D).global_position + Vector3(0.12, 0.35, 0.3)
		"slit":
			return Vector3(-1.5 + 1.2 * sin(_t * 0.27), RunCommand.LEVEL + 0.6, -14.0)
		"door":
			return Vector3(0.85, RunCommand.FLOOR + 1.6, 1.9)
		"chair":
			return Vector3(1.90, RunCommand.FLOOR + 0.6, -0.85)
		"pencil":
			return room.on_table(PENCIL_LIES.x, PENCIL_LIES.z)
		"tray":
			return room.tray.global_position
		"bag":
			return (things.bag as Thing).node.global_position + Vector3(0, 0.1, 0)
		"paper":
			# (further from him than it is: what's right under his chin he wouldn't bend to)
			return (things.paper as Thing).node.global_position + _way(captain, Vector3(0, 0, 0.20)) if things.has("paper") else Vector3.INF
	return head(what) if men.has(what) else Vector3.INF


func sees(who: String, what: String) -> void:
	if men.has(who):
		eyes[who] = what


func after(secs: float, what: Callable) -> void:
	_jobs.append([_t + secs, what])


func _own(m: VetFieldsMan, p: Vector3) -> Vector3:
	return m.rig.global_transform.orthonormalized() * p


func _way(m: VetFieldsMan, v: Vector3) -> Vector3:
	return m.rig.global_basis.orthonormalized() * v


# ================================================================ every frame

func tick(dt: float) -> void:
	_t += dt
	for j: Array in _jobs.duplicate():
		if _t >= float(j[0]):
			_jobs.erase(j)
			(j[1] as Callable).call()
	for who: String in men:
		var m: VetFieldsMan = men[who]
		m.look(_point(eyes.get(who, "")))
		if _seat.has(who):
			_up_or_down(who, dt)
		m.tick(dt)
	if _phone_for_him and not captain.busy():
		_phone_for_him = false
		captain_takes_phone()
	if _wakes and not line.busy() and _flat(line.at()).distance_to(WAKES_AT) < 0.3:
		_wakes = false
		_shakes_medic()
	_reads = move_toward(_reads, 1.0 if String(eyes.captain) in DOWN else 0.0, dt / 0.8)
	captain.turn_bone("head", Vector3(BENDS * TrooperRig.ease(_reads), 0, 0), 0.01)
	_nibbles(dt)
	_pen = move_toward(_pen, _pen_to, dt / 0.3)
	_asleep = move_toward(_asleep, _asleep_to, dt / 1.5)
	_dozes = move_toward(_dozes, _dozes_to, dt / 3.2)
	_hand_t -= dt
	if _hand_t <= 0.0:
		_hand_t = _rng.randf_range(2.4, 5.2)
		_knob = _rng.randi() % KNOBS.size()
		sets.hand("r", _set_knob, 0.7, _way(sets, Vector3(0, 0.02, -0.05)))
	_sleepers()


## Whoever sleeps breathes slowly, and his head hangs.
func _sleepers() -> void:
	var k := TrooperRig.ease(_asleep)
	(lids.medic as RunLids).shut = 1.0 if _asleep_to > 0.5 else 1.0 - smoothstep(0.0, 0.35, 1.0 - _asleep)
	var breath := 1.6 * sin(_t * 1.25)
	if k > 0.001 or _asleep_to > 0.0:
		medic.turn_bone("head", Vector3(33.0 + 0.9 * breath, 4.0, 11.0) * k, 0.01)
		medic.turn_bone("chest", Vector3(6.0 + breath, 0.0, 2.0) * k, 0.01)
	if epsilon != null and (_dozes > 0.0 or _dozes_to > 0.0):
		var e := TrooperRig.ease(_dozes)
		(lids.epsilon as RunLids).shut = smoothstep(0.35, 0.8, _dozes)
		epsilon.turn_bone("head", Vector3(24.0 + 0.9 * sin(_t * 1.1), -6.0, 17.0) * e, 0.01)
		epsilon.turn_bone("chest", Vector3(5.0 + 1.5 * sin(_t * 1.1), 0.0, 4.0) * e, 0.01)


## One of them is posed for this frame: his hands are where they belong, and
## what he has in them goes along.
func _posed(dt: float, who: String) -> void:
	(men[who] as VetFieldsMan)._after(dt)
	match who:
		"captain":
			PenHand.hold(captain.rig, _pen)
			if _writes and captain.hand_there("r"):
				_tip = _tip.lerp(PenHand.lies(captain.rig).origin - captain.rig.palm_point("r"), 0.25)
			for what: String in ["pencil", "paper"]:
				if things.has(what):
					(things[what] as Thing).tick(dt)
		"line":
			(things.handset as Thing).tick(dt)
			_cord_hangs()
		"medic":
			(things.bag as Thing).tick(dt)
			_strap_lies()
		"epsilon":
			if things.has("helmet"):
				(things.helmet as Thing).tick(dt)


# ================================================================ the captain

func _left_on_map() -> Array:
	return [room.on_table(0.40, -1.33) + Vector3.UP * 0.014, _way(captain, Vector3(-0.22, 0, 1)), Vector3.DOWN, Vector3(0.85, 0.0, -0.5), 0.10]


## His hand, so that the pencil in it has its point where it should be.
func _writing() -> Array:
	return [_nib - _tip, _way(captain, Vector3(0.42, -0.40, 0.82)).normalized(), _way(captain, Vector3(0.62, -0.72, -0.10)).normalized(), Vector3(-0.85, -0.25, -0.35), 0.6]


## The pencil in his fingers, its point on the paper when that's near.
func _pencil_held() -> Transform3D:
	var at := PenHand.lies(captain.rig)
	if _writes:
		var on := 1.0 - smoothstep(0.015, 0.06, at.origin.distance_to(_nib))
		var tip := at.origin.lerp(_nib, on)
		return PenHand.along(tip, at * Vector3(0, 0.085, 0) - tip)
	return at


## The point goes on, at its own pace; with nothing to do it makes small notes.
func _nibbles(dt: float) -> void:
	if not _writes:
		return
	if _nib_way.is_empty():
		if eyes.captain != "map":
			return
		_strokes += 1
		var home := chart_at(0.315, 0.71)
		var row := (_strokes / 9) % 4
		var x := (_strokes % 9) * 0.011
		_nib_way = [[home + Vector3(-x, 0.0, -row * 0.018 + (0.005 if _strokes % 2 == 0 else -0.004)), 0.045]]
		if _strokes % 9 == 0:
			_nib_way.append([home + Vector3(0, 0.02, -row * 0.018), 0.03])
	var e: Array = _nib_way[0]
	_nib = _nib.move_toward(e[0], float(e[1]) * dt)
	if _nib.distance_to(e[0]) < 0.0005:
		_nib_way.pop_front()


## Up from the map, the pencil still in his hand.
func captain_up(secs := 0.9) -> void:
	_writes = false
	captain.bow(4.0, secs)
	captain.let_go("l", secs * 0.9)
	captain.hand("r", _pencil_ready, secs * 0.8)


func _pencil_ready() -> Array:
	return [_own(captain, Vector3(-0.13, 1.10, 0.27)), _way(captain, Vector3(0.72, 0.10, 0.66)).normalized(), _way(captain, Vector3(0.40, -0.80, -0.35)).normalized(), Vector3(-0.8, -0.6, -0.15), 0.6]


## Down over it again, the point of his pencil on one place and then the next:
## [[u, v, metres a second], ...] on the map.
func captain_points(ways: Array, secs := 0.9) -> void:
	_nib_way = []
	for e: Array in ways:
		var at := chart_at(e[0], e[1])
		if _nib_way.is_empty() and not _writes:
			_nib = at + Vector3.UP * 0.012
		_nib_way.append([at + Vector3.UP * 0.0015, e[2]])
	if _writes:
		return
	_writes = true
	captain.bow(LEAN, secs)
	captain.hand("l", _left_on_map, secs, Vector3(0, 0.05, 0))
	captain.hand("r", _writing, secs, Vector3(0, 0.05, 0))


## He puts it down, and leaves his hand where it is.
func captain_lays_pencil() -> void:
	var lies := room.on_table(PENCIL_LIES.x, PENCIL_LIES.z)
	_writes = false
	_nib_way = []
	captain.bow(LEAN, 0.6)
	captain.hand("l", _left_on_map, 0.7, Vector3(0, 0.04, 0))
	captain.hand("r", func() -> Array: return [lies + Vector3(0.0, 0.055, -0.045), _way(captain, Vector3(0.45, -0.45, 0.78)).normalized(), _way(captain, Vector3(0.45, -0.85, -0.1)).normalized(), Vector3(-0.85, -0.25, -0.35), 0.6], 0.7)
	after(0.72, func() -> void:
		(things.pencil as Thing).goes(func() -> Transform3D: return PenHand.along(lies + Vector3(-0.03, 0.0062, 0.02), Vector3(0.93, 0.0, -0.36)), 0.18)
		_pen_to = 0.0
		Sfx.play_from("switches", room, lies, -20.0, 0.05, 1.9))
	after(1.05, func() -> void:
		captain.hand("r", func() -> Array: return [room.on_table(-0.27, -1.36) + Vector3.UP * 0.014, _way(captain, Vector3(0.20, 0, 1)), Vector3.DOWN, Vector3(-0.85, 0.0, -0.5), 0.10], 0.8, Vector3(0, 0.035, 0)))


## Straight, his hands off the table.
func captain_straight(secs := 1.0) -> void:
	_writes = false
	captain.bow(0.0, secs)
	captain.let_go("l", secs * 0.8)
	captain.let_go("r", secs * 0.9)


func captain_to_slit() -> void:
	captain_straight(0.9)
	after(0.45, func() -> void: captain.go([Vector2(0.42, -2.30), AT_SLIT], PI))


## To the lamp, his face to whoever stands at `to`.
func captain_to_lamp(to: Vector3) -> void:
	captain.go([READS_AT], atan2(to.x - READS_AT.x, to.z - READS_AT.y))


# ---------------------------------------------------------------- the paper

var files := false                       ## it is on its way into the tray

## His hand for it, at the far edge.
func captain_reaches(paper: RunWetSheet) -> void:
	captain.bow(5.0, 0.5)
	captain.hand("r", func() -> Array:
		var mid := paper.global_transform * Vector3(-RunDesk.PAGE.x * 0.25, -RunDesk.PAGE.y * 0.25, 0.0)
		var way := ((mid - captain.rig.bone_pos("r_upper")) * Vector3(1, 0.5, 1)).normalized()
		return [mid - way * 0.105 + Vector3.DOWN * 0.012, way, (_way(captain, Vector3(0.75, 0.62, 0.0))).normalized(), Vector3(-0.75, -0.65, -0.10), 0.40], 0.7)


## Folded, in his right hand before his chest; then up where he can read it.
func captain_has_paper() -> Transform3D:
	return captain.rig.global_transform.orthonormalized() * _page_lies(0.0)


func _page_lies(up: float) -> Transform3D:
	var tip := lerpf(0.55, 0.42, up)
	var x := Vector3(-1, 0, 0)
	var y := Vector3(0, cos(tip), sin(tip))
	return Transform3D(Basis(x, y, x.cross(y)), Vector3(-0.02, lerpf(1.17, 1.27, up), lerpf(0.39, 0.37, up)) + Vector3(0, 0.004 * sin(_t * 1.7), 0))


func captain_reads(paper: RunWetSheet) -> void:
	captain.bow(9.0, 1.0)
	(things.paper as Thing).goes(func() -> Transform3D: return captain.rig.global_transform.orthonormalized() * _page_lies(1.0), 1.0)
	captain.hand("r", _on_page.bind(paper, "r"), 0.55)
	captain.hand("l", _on_page.bind(paper, "l"), 0.8)


## By its side, his fingers behind it.
func _on_page(paper: RunWetSheet, s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	var edge := paper.global_transform * paper.at(0.0 if s == "l" else 1.0, 0.72)
	var b := paper.global_basis.orthonormalized()
	return [edge - b.x * k * 0.034 - b.z * 0.018, (b.x * k * 0.80 + b.y * 0.55 - b.z * 0.12).normalized(), (b.z + b.x * k * 0.35).normalized(), Vector3(k * 0.80, -0.60, -0.15), 0.36]


## He has read it: it comes down a little, and he looks up.
func captain_lowers() -> void:
	captain.bow(3.0, 0.8)
	(things.paper as Thing).goes(func() -> Transform3D: return captain.rig.global_transform.orthonormalized() * _page_lies(0.15), 0.9)


## Into the tray with it, on top of the others, its blank side up.
func captain_files(paper: RunWetSheet) -> void:
	files = true
	captain.let_go("l", 0.6)
	sees("captain", "tray")
	captain.go([TRAY_AT], 0.10)
	var tw := paper.create_tween()
	tw.tween_method(func(k: float) -> void:
		paper.fold = 0.5 * k
		paper.limp = 1.0 - k, 0.0, 1.0, 0.7)
	after(1.05, func() -> void:
		captain.bow(27.0, 0.7)
		(things.paper as Thing).goes(_in_tray, 0.75, Vector3(0, 0.08, 0)))
	after(1.95, func() -> void:
		captain.let_go("r", 0.6)
		captain.bow(0.0, 0.7)
		Sfx.play_from("cart_paper_3", room, room.tray.global_position, -8.0, 0.05, 0.8))
	after(2.5, func() -> void: _filed = true)


var _filed := false

func filed() -> bool:
	return _filed


func _in_tray() -> Transform3D:
	var t := room.tray.global_transform.orthonormalized()
	# (lying down: what one reads of it upwards, and folded over that)
	var lie := Basis(Vector3.RIGHT, -PI * 0.5)
	return t * Transform3D(Basis(Vector3.UP, 0.13) * lie, Vector3(0.0, float(room.tray.get_meta("pile")) + 0.004, -0.045))


## Round the end of the table to the handset that is held out to him.
func captain_to_phone() -> void:
	sees("captain", "line")
	captain.go([Vector2(0.05, -2.62), Vector2(-1.10, -2.45), Vector2(-1.42, -1.55), Vector2(-1.22, -0.55), ON_PHONE], atan2(-0.62, 0.78))
	_phone_for_him = true


var _phone_for_him := false


# ================================================================ the ones who sit down and get up

const FORWARD := 0.30            ## metres further on, he stands
const DOWN_TAKES := 1.55
const UP_TAKES := 1.30

func _up_or_down(who: String, dt: float) -> void:
	var e: Dictionary = _seat[who]
	var m: VetFieldsMan = men[who]
	e.t = float(e.t) + dt
	var up: bool = e.up
	var k := clampf(float(e.t) / (UP_TAKES if up else DOWN_TAKES), 0.0, 1.0)
	var at: Vector3 = e.at
	var on := smoothstep(0.10, 0.75, k) if up else 1.0 - smoothstep(0.35, 1.0, k)
	var ahead := Vector3(sin(m.yaw), 0, cos(m.yaw)) * FORWARD
	m.rig.position = at + ahead * on + Vector3.UP * float(e.high) * (1.0 - on)
	m._last = m.rig.transform
	if not up and k > 0.94 and m.rig.anim != SITS:
		m.play(SITS, 0.45, 0.0)
	m.body.still = k < 0.75 if up else k > 0.02
	if k >= 1.0:
		_seat.erase(who)
		m.body.upright = up
		if up:
			m.play(STAND, 0.5)


func _sits_down(who: String, at: Vector2, high: float) -> void:
	var m: VetFieldsMan = men[who]
	_seat[who] = {"at": Vector3(at.x, RunCommand.FLOOR, at.y), "high": high, "t": 0.0, "up": false}
	m.body.upright = false
	m.rig.play_part("life/sit_down", 0.0, 1.55, 0.35, 1.0, 0.0)
	Sfx.play_from("cloth_sit", room, m.rig.global_position, -10.0, 0.1)


func _gets_up(who: String, high: float) -> void:
	var m: VetFieldsMan = men[who]
	_seat[who] = {"at": Vector3(m.rig.position.x, RunCommand.FLOOR, m.rig.position.z), "high": high, "t": 0.0, "up": true}
	m.rig.play_anim("life/stand_up", 0.35, 0.0)
	Sfx.play_from("armour_move", room, m.rig.global_position, -12.0, 0.1)


# ================================================================ the medic

## One hand in his lap, the other on it.
func _in_lap(who: String, s: String) -> Array:
	var m: VetFieldsMan = men[who]
	var k := 1.0 if s == "l" else -1.0
	return [_own(m, Vector3(k * 0.050, 0.655 + (0.030 if s == "r" else 0.0), 0.235)), _way(m, Vector3(-k * 0.80, -0.10, 0.58)).normalized(), _way(m, Vector3(-k * 0.10, -0.95, -0.30)).normalized(), Vector3(k * 0.75, -0.55, -0.35), 0.35]


## The signalman puts down the handset and goes over to him.
func wake_medic() -> void:
	hang_up()
	after(0.7, func() -> void:
		_wakes = true
		line.bow(0.0, 0.5)
		sees("line", "medic")
		line.go(_past_rook(line.at(), WAKES_AT), atan2(0.75, -0.30)))


func medic_awake() -> bool:
	return _asleep < 0.4


## Round the end of the table on the side where you aren't.
func _past_rook(from: Vector3, to: Vector2) -> Array:
	var you := Vector2(room.eye.x, room.eye.z)
	var z := 0.12 if you.y > 0.62 else 1.02
	if absf(you.y - 0.12) > 0.75 and you.y < 0.62:
		z = 0.12
	var a := from.x
	var b := to.x
	var k := signf(b - a)
	if k < 0.0:
		# (back to where he stood, the last step straight towards it)
		return [Vector2(a - 0.75, z), Vector2(b + 0.40, minf(z, 0.05)), Vector2(b, 0.05), to]
	return [Vector2(a + 0.75, z), Vector2(b - 0.85, z), to]


## His hand on the medic's shoulder, twice.
func _shakes_medic() -> void:
	line.bow(17.0, 0.6)
	line.hand("l", _on_shoulder, 0.6, Vector3(0, 0.08, 0))
	after(0.65, func() -> void:
		Sfx.play_from("armour_move", room, head("medic"), -10.0, 0.1)
		medic_wakes())
	after(1.55, func() -> void:
		line.let_go("l", 0.7)
		line.bow(0.0, 0.7))
	after(2.0, func() -> void:
		sees("line", "")
		line.go(_past_rook(line.at(), _flat(room.marks.line)), 0.0))


func _on_shoulder() -> Array:
	var at := medic.rig.bone_pos("r_upper") if medic.rig.bone_pos("r_upper").distance_to(line.at()) < medic.rig.bone_pos("l_upper").distance_to(line.at()) else medic.rig.bone_pos("l_upper")
	var push := 0.016 * sin(_t * 15.0) * smoothstep(0.0, 0.1, 1.0 - _asleep + 0.1)
	var way := (at - line.at()) * Vector3(1, 0, 1)
	return [at + Vector3(0, 0.085, 0) + way.normalized() * push, (way.normalized() + Vector3(0, -0.15, 0)).normalized(), Vector3(0, -1, 0.05).normalized(), Vector3(0.8, -0.5, -0.2), 0.42]


func medic_wakes() -> void:
	_asleep_to = 0.0
	sees("medic", "line")
	medic.bow(9.0, 1.3)
	after(0.9, func() -> void:
		# (over his eyes with one hand)
		medic.hand("r", _wipes, 0.6)
		medic.hand("l", _on_knee.bind("l"), 0.8))
	after(2.3, func() -> void:
		medic.hand("r", _on_knee.bind("r"), 0.7)
		sees("medic", "rook"))


func _wipes() -> Array:
	var h := medic.body.head
	var at := h * Vector3(-0.012 + 0.018 * sin(_t * 7.0), 1.630, 0.130)
	return [at, (h.basis * Vector3(0.82, 0.55, 0.10)).normalized(), (h.basis * Vector3(0.05, -0.10, -1.0)).normalized(), Vector3(-0.75, -0.60, 0.25), 0.30]


func _on_knee(s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	return [_own(medic, Vector3(k * 0.155, 0.615, 0.400)), _way(medic, Vector3(-k * 0.25, -0.22, 0.95)).normalized(), Vector3.DOWN, Vector3(k * 0.80, -0.30, -0.45), 0.25]


## He gets up, and sees to his bag for as long as the talk goes on.
func medic_gets_up() -> void:
	medic.bow(0.0, 1.0)
	medic.let_go("l", 0.6)
	medic.let_go("r", 0.6)
	_gets_up("medic", SEAT.crate)
	after(1.7, func() -> void:
		sees("medic", "bag")
		medic.go([PACKS_AT], deg_to_rad(90.0)))
	after(3.6, _packs)


## Both hands at the bag on the crate.
func _packs() -> void:
	medic.bow(30.0, 0.9)
	medic.hand("l", _in_bag.bind("l"), 0.9)
	medic.hand("r", _in_bag.bind("r"), 0.9)
	sees("medic", "bag")


func _in_bag(s: String) -> Array:
	var b := (things.bag as Thing).node.global_transform.orthonormalized()
	var k := 1.0 if s == "l" else -1.0
	# (its flap is towards him: his left is its right)
	var at := b * Vector3(k * 0.105 * -1.0, 0.135 + 0.010 * sin(_t * 2.3 + k), 0.030 + 0.016 * sin(_t * 1.7 + k * 1.3))
	return [at, _way(medic, Vector3(-k * 0.25, -0.55, 0.80)).normalized(), _way(medic, Vector3(-k * 0.55, -0.75, -0.30)).normalized(), Vector3(k * 0.85, -0.25, -0.40), 0.45]


## His bag onto his shoulder, and to the door.
func medic_to_door() -> void:
	medic.hand("r", _bag_strap, 0.5)
	medic.let_go("l", 0.6)
	after(0.55, func() -> void:
		(things.bag as Thing).goes(_bag_worn, 1.1, Vector3(0, 0.12, 0))
		medic.bow(0.0, 1.0)
		medic.hand("r", _strap_top, 0.9, Vector3(0, 0.1, 0))
		Sfx.play_from("cloth_sit", room, medic.at(), -8.0, 0.1, 1.2))
	after(0.75, func() -> void: _bag_on = 0.001)
	after(1.35, func() -> void: medic.hand("l", _on_bag, 0.6, Vector3(0.06, 0.10, 0)))
	after(1.7, func() -> void:
		sees("medic", "door")
		medic.go([Vector2(1.55, 0.62), Vector2(0.86, 1.25), IN_DOOR], deg_to_rad(155.0)))


func at_door() -> bool:
	return _bag_on > 0.99 and not medic.busy() and medic.at().z > 1.9


## Where the strap meets the bag, on its two ends.
func _bag_ends() -> Array:
	var b := (things.bag as Thing).node.global_transform
	return [b * Vector3(-0.168, 0.085, 0.0), b * Vector3(0.168, 0.085, 0.0)]


func _bag_strap() -> Array:
	var b := (things.bag as Thing).node.global_transform
	return [b * Vector3(0, 0.175, 0.0), _way(medic, Vector3(0.75, -0.25, 0.60)).normalized(), _way(medic, Vector3(0.10, -0.95, 0.25)).normalized(), Vector3(-0.85, -0.25, -0.40), 0.85]


## At his left hip, a little behind it, its flap out from him.
func _bag_worn() -> Transform3D:
	var hip := medic.rig.bone_pos("pelvis")
	var b := medic.rig.global_basis.orthonormalized()
	var out := (b * Vector3(1.0, 0, -0.30)).normalized()
	var lie := Basis(Vector3.UP.cross(out), Vector3.UP, out).orthonormalized()
	return Transform3D(lie * Basis(Vector3.RIGHT, 0.10), hip + b * Vector3(0.262, -0.140, -0.080))


## His left hand on top of it as it hangs there.
func _on_bag() -> Array:
	var b := (things.bag as Thing).node.global_transform.orthonormalized()
	return [b * Vector3(-0.035, 0.146, 0.004), _way(medic, Vector3(0.16, -0.10, 0.98)).normalized(), (b.basis * Vector3(0.0, -1.0, -0.10)).normalized(), Vector3(0.50, -0.30, -0.80), 0.25]


## His right hand on the strap, on his chest.
func _strap_top() -> Array:
	var c := medic.body.back
	return [c * Vector3(-0.012, 1.352, 0.252), (c.basis * Vector3(0.66, 0.74, 0.02)).normalized(), (c.basis * Vector3(0.02, 0.0, -1.0)).normalized(), Vector3(-0.70, -0.70, 0.10), 0.62]


## The strap: loose over the bag, up in his hand, or over his right shoulder.
func _strap_lies() -> void:
	if _bag_on > 0.0:
		_bag_on = minf(1.0, _bag_on + 0.02)
	var e := _bag_ends()
	var b := (things.bag as Thing).node.global_transform
	var c := medic.body.back
	var over: Array = []
	# (round his chest and his back: points on his armour as he stands in the model,
	# and a little off it where he holds it)
	for p: Array in [[Vector3(0.142, 1.170, 0.183), Vector3(0.5, 0.0, 0.87)], [Vector3(0.068, 1.262, 0.222), Vector3(0.2, 0.05, 1.0)], [Vector3(-0.012, 1.352, 0.238), Vector3(0.0, 0.2, 1.0)], [Vector3(-0.072, 1.432, 0.168), Vector3(-0.1, 0.6, 0.8)], [Vector3(-0.108, 1.532, 0.030), Vector3(-0.1, 1.0, 0.0)],
			[Vector3(-0.112, 1.490, -0.062), Vector3(-0.1, 0.8, -0.6)], [Vector3(-0.090, 1.432, -0.112), Vector3(0.0, 0.4, -0.9)], [Vector3(-0.030, 1.362, -0.114), Vector3(0.0, 0.1, -1.0)], [Vector3(0.045, 1.282, -0.108), Vector3(0.1, 0.0, -1.0)], [Vector3(0.114, 1.168, -0.142), Vector3(0.35, 0.15, -0.92)]]:
		over.append([c * (p[0] as Vector3), (c.basis * (p[1] as Vector3)).normalized()])
	var n := over.size()
	var loose: Array = []
	for i in n:
		var u := (i + 1) / (n + 1.0)
		var k := sin(PI * u)
		loose.append([b * Vector3(lerpf(-0.168, 0.168, u) * (1.0 + 0.10 * k), 0.085 + 0.060 * k, -0.075 * k), (b.basis * Vector3(0, 0.8, -0.6)).normalized()])
	var w := TrooperRig.ease(_bag_on)
	var pts := PackedVector3Array([e[0]])
	var faces := PackedVector3Array([(b.basis * Vector3(-1, 0, 0)).normalized()])
	# (worn, its near end goes up his front)
	if _front_last(e, over):
		over.reverse()
	for i in n:
		pts.append((loose[i][0] as Vector3).lerp(over[i][0], w))
		faces.append((loose[i][1] as Vector3).lerp(over[i][1], w).normalized())
	pts.append(e[1])
	faces.append((b.basis * Vector3(1, 0, 0)).normalized())
	RunDesk.strap(_strap, _smooth(pts), _smooth(faces), 0.034)


## Is it the other end of the bag that is nearer his front?
func _front_last(e: Array, over: Array) -> bool:
	return (e[1] as Vector3).distance_to(over[0][0]) < (e[0] as Vector3).distance_to(over[0][0])


static func _smooth(p: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in p.size() - 1:
		for k in 4:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], k / 4.0))
	out.append(p[-1])
	return out


# ================================================================ the one at the sets

const KNOBS := [Vector3(-0.125, 0.085, 0.17), Vector3(0.0, 0.085, 0.17), Vector3(0.125, 0.085, 0.17), Vector3(0.05, 0.20, 0.13)]
var _knob := 0

func _set_knob() -> Array:
	var n := room.sets[1].node as Node3D
	var way := (n.global_basis * Vector3(0.10, 0.10, -1.0)).normalized()
	return [n.to_global(KNOBS[_knob]) - way * 0.085, way, _way(sets, Vector3(0.35, -0.90, 0.10)).normalized(), Vector3(-0.8, -0.5, -0.3), 0.45]


func _set_side() -> Array:
	var n := room.sets[1].node as Node3D
	return [n.to_global(Vector3(-0.245, 0.17, 0.06)), (n.global_basis * Vector3(0.15, 0.25, -0.95)).normalized(), (n.global_basis * Vector3(1.0, 0.0, 0.1)).normalized(), Vector3(0.8, -0.5, -0.3), 0.25]


# ================================================================ the one at the line

## The handset at his right ear.
func _at_ear(who: String) -> Transform3D:
	var h := (men[who] as VetFieldsMan).body.head
	var ear := h * RidgeRadioMan.EAR
	var mouth := h * RidgeRadioMan.MOUTH
	var y := (ear - mouth).normalized()
	var z := h.basis * Vector3(-0.86, -0.12, 0.42)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), (ear + mouth) * 0.5)


## A right hand round the handset, wherever that is. along: metres up its bar.
func _holds_handset(who: String, along := 0.0) -> Array:
	var at := (things.handset as Thing).node.global_transform.orthonormalized()
	var m: VetFieldsMan = men[who]
	return [at * Vector3(0, along - 0.012, 0.027), RidgeRadioMan.round_it(at.basis, at.origin - _own(m, RidgeRadioMan.ELBOW)), -at.basis.z, Vector3(-0.22, -1.0, 0.12), 0.64]


func _on_cases() -> Array:
	return [Vector3(line.at().x + 0.20, RunCommand.FLOOR + RunCommand.CASES + 0.012, RunCommand.LINE.z - 0.24), _way(line, Vector3(-0.25, 0, 1)), Vector3.DOWN, Vector3(0.85, -0.2, -0.4), 0.12]


## Where it lies across the box.
func _cradle() -> Transform3D:
	return (room.phone.node as Node3D).global_transform * Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, PI), Vector3(0, 0.178, 0))


func hang_up() -> void:
	(things.handset as Thing).goes(_cradle, 0.55, Vector3(0, 0.05, 0))
	line.bow(12.0, 0.5)
	after(0.6, func() -> void:
		line.let_go("r", 0.5)
		line.let_go("l", 0.5)
		Sfx.play_from("switches", room, RunCommand.LINE + Vector3(0, 0.2, 0), -14.0, 0.05, 0.9))


func picks_up() -> void:
	sees("line", "phone")
	line.bow(12.0, 0.4)
	line.hand("r", _holds_handset.bind("line"), 0.5)
	line.hand("l", _on_cases, 0.6)
	after(0.55, func() -> void:
		(things.handset as Thing).goes(_at_ear.bind("line"), 0.6, Vector3(0, 0.03, 0))
		line.bow(6.0, 0.6)
		Sfx.play_from("radio_open", room, RunCommand.LINE + Vector3(0, 0.2, 0), -16.0, 0.05))


## He passes the order on: a word into it, a nod to the captain, and he listens.
func gives_order() -> void:
	line.bow(10.0, 0.5)
	after(0.5, line.body.nod)
	after(1.6, line.body.nod)
	after(2.4, func() -> void:
		sees("line", "captain")
		line.bow(5.0, 0.6))
	after(3.6, func() -> void: sees("line", "phone"))


## He turns round with it and holds it out: somebody wants the captain.
func calls_captain() -> void:
	sees("line", "captain")
	line.bow(3.0, 0.5)
	line.let_go("l", 0.5)
	line.face(atan2(0.62, -0.78))
	(things.handset as Thing).goes(_held_out, 0.8)


func _held_out() -> Transform3D:
	var b := line.rig.global_basis.orthonormalized()
	var y := (b * Vector3(0.80, 0.42, 0.42)).normalized()
	var z := b * Vector3(-0.30, -0.45, 0.85)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), _own(line, Vector3(-0.10, 1.22, 0.46)))


## The captain has it now, and talks to somebody who isn't here.
func captain_takes_phone() -> void:
	captain.hand("r", _holds_handset.bind("captain", 0.045), 0.6)
	after(0.65, func() -> void:
		line.let_go("r", 0.6)
		(things.handset as Thing).goes(_at_ear.bind("captain"), 0.8)
		captain.hand("r", _holds_handset.bind("captain"), 0.4)
		captain.face(atan2(-0.85, 0.35))
		sees("captain", "phone")
		sees("line", "phone"))


## Down in a bow from the handset to the box.
func _cord_hangs() -> void:
	var from: Vector3 = (things.handset as Thing).node.global_transform * Vector3(0, -0.10, 0.012)
	var to: Vector3 = (room.phone.node as Node3D).to_global(Vector3(-0.11, 0.05, 0.078))
	var low := (from + to) * 0.5 + Vector3(0, -0.22 - 0.15 * from.distance_to(to), 0)
	var pts := PackedVector3Array()
	for i in 19:
		var u := i / 18.0
		pts.append(from * (1.0 - u) * (1.0 - u) + low * 2.0 * u * (1.0 - u) + to * u * u)
	RunDesk.cord(_cord, pts, 0.0042)


# ================================================================ Epsilon

## In behind you, and over to the captain's chair.
func epsilon_comes() -> void:
	sees("epsilon", "door")
	var m: Transform3D = room.marks.chair
	var seat := _in_chair()
	var ahead := Vector2(m.basis.z.x, m.basis.z.z) * FORWARD
	epsilon.go([Vector2(0.95, 5.0), Vector2(0.88, 2.4), Vector2(0.95, 1.2), Vector2(1.18, 0.30), seat + ahead], atan2(ahead.x, ahead.y))


func epsilon_sits() -> void:
	if epsilon.busy():
		after(0.2, epsilon_sits)
		return
	_sits_down("epsilon", _in_chair(), SEAT.chair)
	after(3.4, epsilon_hat_off)


## It is a deep chair: he sits on the front half of it.
func _in_chair() -> Vector2:
	var m: Transform3D = room.marks.chair
	return _flat(m) + Vector2(m.basis.z.x, m.basis.z.z) * 0.17


## His helmet off, and into his lap.
func epsilon_hat_off() -> void:
	epsilon.hand("l", _on_helmet.bind("l"), 0.7, Vector3(0, 0, 0))
	epsilon.hand("r", _on_helmet.bind("r"), 0.75, Vector3(0, 0, 0))
	after(0.95, func() -> void:
		var hat := epsilon.rig.take_off("helmet")
		if hat == null:
			return
		epsilon.rig.wear(false)
		room.add_child(hat)
		for m: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
			m.set_instance_shader_parameter("mud", BURIED)
		things.helmet = Thing.new(hat, func() -> Transform3D: return Transform3D.IDENTITY)
		hat.global_transform = epsilon.body.head * Transform3D(Basis.IDENTITY, hat.get_meta("off", Vector3(0, 1.5, 0)))
		(things.helmet as Thing).goes(_in_his_lap, 1.5, _way(epsilon, Vector3(0, 0.12, 0.10)))
		Sfx.play_from("helmet_on", room, head("epsilon"), -14.0, 0.05))


## Upright on his legs, its face away from him.
func _in_his_lap() -> Transform3D:
	var b := epsilon.rig.global_basis.orthonormalized()
	return Transform3D(b * Basis(Vector3.RIGHT, 0.12), _own(epsilon, Vector3(0.0, 0.640, 0.330)))


func _on_helmet(s: String) -> Array:
	var k := 1.0 if s == "l" else -1.0
	var at: Transform3D
	if things.has("helmet"):
		at = (things.helmet as Thing).node.global_transform
	else:
		at = epsilon.body.head * Transform3D(Basis.IDENTITY, Vector3(0, 1.492, 0.01))
	return [at * Vector3(k * 0.128, 0.115, 0.01), (at.basis * Vector3(-k * 0.12, 0.35, 0.93)).normalized(), (at.basis * Vector3(-k, 0, 0.05)).normalized(), Vector3(k * 0.80, -0.55, -0.10), 0.22]


func epsilon_sleeps() -> void:
	_dozes_to = 1.0
	sees("epsilon", "")
	epsilon.bow(-6.0, 3.0)
