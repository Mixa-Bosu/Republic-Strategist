class_name RunDefuse
extends RefCounted
## You on one knee before one of the engineers' charges, with both hands in it:
## your rifle goes down beside it, the lid comes off, the clock in it runs, and
## with your cutters you set its pins and cut the right wire. The game goes on
## round you all the while: what you see and hear of the mine is only behind you.
##
##   part.defuse.starts(trap)      E has been held on it long enough
##   part.defuse.on()              is he at one now?
##   part.defuse.lets_go()         ... and he's up again; its clock runs on
##
## RunWorks has the rules, RunTin what it looks like, RunTrap the clock once
## nobody holds it any more. Here is where his eyes and his hands are. They lie
## in the space of the tin while they're at it, so that they touch what they
## touch.

const DOWN := 0.55                ## seconds until his eyes are there
const UP := 0.45
const THROWN := 0.22              ## ... and back up, when something hits him
const LENS := 44.0
const NEAR := 0.33                ## metres from his eyes to it
const OVER := 0.44                ## radians: from so much over it he looks in
const OVER_FLAT := 0.10           ## ... and into one he has lifted out of the floor
const TILT := 0.62                ## radians, how he holds that one
const HELD := 0.13                ## metres over the floor, that one (there may be sleepers under it)
const PINCH := Vector3(0.0145, 0.0370, 0.0310)      ## where his thumb and his finger meet, from the middle of his palm
const REACH := 0.62               ## his hands are never farther than that from his eyes
const MOUSE := 0.00027            ## metres his cutters go for a pixel
## How the cutters lie in his hand, in their own space: where his palm is and
## his fingers' joints (his thumb's, the others'), when they're shut and when they're open.
const PALM := [Vector3(0.0174, -0.0080, 0.0775), Vector3(0.0194, -0.0100, 0.0750)]
const BENT := [[Vector3(0.55, 0.30, 0.30), Vector3(0.08, 0.52, 0.25)], [Vector3(0.55, 0.46, 0.46), Vector3(0.20, 0.39, 0.24)]]
const GRIP := [Vector3(-0.941, 0.083, -0.328), Vector3(0.126, 0.985, -0.114)]     ## which way his fingers go, and his palm looks
const ON_GRIP := [0.9, 0.5, 0.95, 0.95, 0.95]       ## his fingers on the rifle's
## Which way his elbow goes, and where his shoulder is, before his eyes ...
const ELBOW := {"l": Vector3(-0.55, -0.83, 0.12), "r": Vector3(0.55, -0.83, 0.12)}
const SHOULDER := {"l": Vector3(-0.185, -0.36, -0.17), "r": Vector3(0.185, -0.36, -0.17)}
## ... and of his right arm when he comes from above.
const RAISED := [Vector3(0.55, 0.80, 0.10), Vector3(0.40, 0.02, 0.02)]
const NOSE := 0.0350              ## their tip, from the hinge
const BITE := 0.0255              ## where they cut
const FACES := [Vector3(-0.45, 0.10, 0.85), Vector3(0.0, 0.90, 0.44)]    ## which way their flat side looks: at the pins (his hand hangs down over them), at the wires
const FROM_RIGHT := Vector3(-0.86, -0.20, -0.47)     ## how they go in at the pins: over the low rim, so that his hand is beside the rings
const ON_HEAD := 0.0040          ## metres: they touch the near half of a pin's head
const PUSHES := 0.14              ## seconds they stay on a pin he has pushed
const OPENS := 0.090              ## radians each half
const LAMP_AT := Vector3(0.250, -0.120, 0.410)      ## where the lamp on his rifle is, beside the tin
const FLOOR := 0.040              ## metres: a rifle on its side

enum {NONE, KNEELS, OPENS_IT, TAKES_TOOL, AT_IT, ENDS}

var part: RunPart
var trap: RunTrap
var k := 0.0                      ## how far his eyes are down there, 0 to 1
var _stage := NONE
var _t := 0.0                     # seconds he has been at it
var _s := 0.0                     # ... and in this stage
var _up := -1.0                   # seconds since he let go, or -1
var _secs := UP
var _there := Transform3D.IDENTITY      # where the tin is, while he's at it
var _from := Transform3D.IDENTITY       # and where it was
var _side := 1.0                  # which side of it he kneels on
var _low := false                 # he was crouched before
var _spot := Vector3.ZERO
var _hits := 0
var _still := false               # he has let go of the keys he came with
var _x := 0.0                     # where his cutters are over the wires
var _wire := 0                    # the one they are at
var _moved := Vector2.ZERO        # what the mouse does, dying away
var _gun := {}                    # {from, to, k}: his rifle on its way to the floor
var _tool: Node3D
var _tip := RangeHands.Spring.new(25.0, 0.86)
var _axis := RangeHands.Spring.new(19.0, 0.90)
var _face := FACES[1]             # which way their flat side is turned
var _bite := OPENS
var _snap := 9.0                  # seconds since they shut
var _push := 9.0                  # ... since he pushed
var _pushed := 0                  # that pin
var _touch := NOSE                # what touches, from the hinge: their tip or where they cut
var _cuts := -1                   # the wire he has said yes to, until they are round it
var _cuts_t := 0.0
var _in_hand := false
var _lid_from := Transform3D.IDENTITY
var _hand := {"l": Hand.new(), "r": Hand.new()}
var _gaze := 0.5                  # 0: he looks at the clock, 1: at the wires
var _dark := -1.0                 # how much of the visor's light is on it
var _tool_x := Transform3D.IDENTITY     # the cutters, in the space of the tin
var _into := Transform3D.IDENTITY       # from the world to before his eyes
var _bump := RangeHands.Spring.new(16.0, 0.55)


## One of his hands: it goes from where it is to where `to` says, which may
## itself move, and once it's there it stays on it.
class Hand:
	var at := Vector3(0.0, -0.6, -0.2)
	var lies := Quaternion.IDENTITY
	var curls: Array = RunDefuse._shut([0.4, 0.4, 0.4, 0.4, 0.4])      # from the thumb: how far each joint is bent
	var elbow := Vector3.DOWN
	var shoulder := Vector3.ZERO
	var to := Callable()             # () -> [where, fingers, palm, curls], before his eyes
	var t := 0.0
	var secs := 0.3
	var arc := Vector3.ZERO          # it doesn't go straight there
	var _was: Array = []

	func goes(where: Callable, long: float, over := Vector3.ZERO) -> void:
		to = where
		t = 0.0
		secs = maxf(long, 0.001)
		arc = over
		_was = [at, lies, curls.duplicate()]

	func tick(dt: float) -> void:
		if not to.is_valid():
			return
		t += dt
		var u := clampf(t / secs, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		var p: Array = to.call()
		at = (_was[0] as Vector3).lerp(p[0], u) + arc * sin(u * PI)
		lies = (_was[1] as Quaternion).slerp(RangeHands._lying(p[1], p[2]), u)
		for i in 5:
			curls[i] = (_was[2][i] as Vector3).lerp(p[3][i], u)


func _init(p: RunPart) -> void:
	part = p


## Five fingers, each shut so far. rest, ends: the same for what is past their knuckles, if that's another.
static func _shut(knuckles: Array, rest := [], ends := []) -> Array:
	var out := []
	for i in 5:
		var r: float = knuckles[i] if rest.is_empty() else rest[i]
		out.append(Vector3(knuckles[i], r, r if ends.is_empty() else ends[i]))
	return out


## Is he at one, with his hands in it?
func on() -> bool:
	return _stage != NONE and _up < 0.0


func at(t: RunTrap) -> bool:
	return on() and trap == t


## As if nothing had been: the place is set up anew.
func reset() -> void:
	_puts_away()
	_stage = NONE
	_up = -1.0
	k = 0.0
	trap = null
	part.lamp.at_work = 0.0
	RunTin.seen(0.0)


# ================================================================ down to it, and up again

func starts(t: RunTrap) -> void:
	if on() or part.busy() or t.mode != RunTrap.SET:
		return
	reset()
	trap = t
	_t = 0.0
	_s = 0.0
	_stage = KNEELS
	_hits = part.hits
	for s: String in _hand:
		(_hand[s] as Hand).shoulder = Vector3.ZERO
	_still = false
	_moved = Vector2.ZERO
	_snap = 9.0
	_push = 9.0
	_cuts = -1
	var w := part.walk
	_low = w.low
	w.held = true
	w._climb = {}
	w.vel = Vector3.ZERO
	w.aims = false
	w.runs = false
	part._throw = -1.0
	part.hands.away = false
	part.hands.let_be()
	t.moves_to(t._case.global_transform)
	_places()
	t.opened_up()
	_x = 0.5 * (t.tin.slot(0) + t.tin.slot(maxi(0, t.works.wires - 1)))
	_wire = t.works.wires / 2
	_takes_hold()
	Sfx.play("armour_move", -9.0, 0.1, 0.85)
	part._note("at a charge: %s %d" % [t.kind, t.hard])
	_mate_watches(true)


## Where the tin will be, and on which side of it he kneels.
func _places() -> void:
	var c := trap._case.global_transform.orthonormalized()
	var you := part.walk.pos
	_from = c
	_there = c
	if trap.kind == "board":
		var away := (c.basis.y * Vector3(1, 0, 1)).normalized()
		if (you - c.origin).dot(away) > 0.0:
			away = -away
			if not trap._aside:
				# (nobody has seen yet which way round it lies)
				_from.basis = c.basis * Basis(Vector3.BACK, PI)
				trap.moves_to(_from)
		var up_ := away * cos(TILT) + Vector3.UP * sin(TILT)
		var out := Vector3.UP * cos(TILT) - away * sin(TILT)
		_there = Transform3D(Basis(up_.cross(out), up_, out), Vector3(c.origin.x, part.place.lie(c.origin.x, c.origin.z) + 0.068 * sin(TILT) + HELD, c.origin.z) - away * (0.02 if not trap._aside else 0.0))
		_side = 0.0
		_spot = c.origin - away * 0.47
	else:
		var to := (you - c.origin).dot(c.basis.x)
		_side = signf(to)
		_spot = c.origin + c.basis.z * 0.42 + c.basis.x * _side * 0.36
	var p := part.walk.resolve(Vector2(_spot.x, _spot.z))
	_spot = Vector3(p.x, you.y, p.y)


## Something hit him, the time was up, or he has let go of it himself.
func lets_go(fast := false) -> void:
	if not on():
		return
	_up = 0.0
	_secs = (THROWN if fast else UP) * clampf(k * 1.2, 0.35, 1.0)
	_mate_watches(false)
	var w := part.walk
	w.held = false
	w.low = _low
	w.yaw = _yaw_to(w.pos)
	w.pitch = clampf(_looks_down(), -1.2, 0.3) * (0.35 if fast else 0.6)
	part._gap = maxf(part._gap, 0.35)
	_hand.l.goes(_below.bind(-1.0), 0.14 if fast else 0.2)
	_hand.r.goes(_below.bind(1.0), 0.14 if fast else 0.2)
	if trap.works.done:
		trap.make_safe()
	if trap.tin.open:
		trap.tin.drops_lid(_there.basis * Vector3(0.25, 0.10, 0.25))
	if trap.kind == "board" and trap._aside and trap.mode in [RunTrap.SET, RunTrap.CLICKED]:
		trap.lies_down(_there.basis.x)
	Sfx.play("armour_move", -9.0 if not fast else -4.0, 0.1, 1.0 if not fast else 1.2)
	if fast:
		part._punch_v += Vector2(0.4, 1.2)


func _yaw_to(from: Vector3) -> float:
	var d := _there.origin - from
	return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else part.walk.yaw


func _looks_down() -> float:
	var d := _there.origin - (part.walk.pos + Vector3.UP * HubWalk.EYE)
	return atan2(d.y, Vector2(d.x, d.z).length())


func _mate_watches(yes: bool) -> void:
	if part.mate != null and part.mate.has_method("keeps_watch"):
		part.mate.call("keeps_watch", yes)


## You go down: whatever he had in his hands falls out of them.
func falls() -> void:
	if _stage == NONE:
		return
	if on():
		_mate_watches(false)
	if trap.kind == "board" and trap._aside and trap.mode == RunTrap.SET:
		trap.lies_down(_there.basis.x)
	part.walk.held = false
	if not _gun.is_empty():
		part.hands._up = 0.0
	reset()


## Everything out of his hands, at once.
func _puts_away() -> void:
	if _tool != null:
		_tool.visible = false
	_in_hand = false
	var h := part.hands
	if _stage != NONE:
		h.bare = part.fists.up
	if not _gun.is_empty() and part.rifle != _gun.key:
		(_gun.node as Node3D).visible = false
	_gun = {}
	part.lamp.look_to = Vector3.INF


# ================================================================ what he presses

## The mouse, while he's at it.
func turns(rel: Vector2) -> void:
	_moved += rel
	if _stage != AT_IT or trap.works.step() != "wires" or _cuts >= 0:
		return
	var tin := trap.tin
	var most := trap.works.wires - 1
	_x = clampf(_x + rel.x * MOUSE, tin.slot(0) - 0.006, tin.slot(most) + 0.006)
	var best := _wire
	for i in most + 1:
		if i not in trap.works.gone and absf(tin.slot(i) - _x) < absf(tin.slot(best) - _x) - 0.0012:
			best = i
	if best != _wire:
		_wire = best
		Sfx.play("armour_move", -27.0, 0.1, 1.6)


func acts(h: Dictionary, dt: float) -> void:
	part.walk.step(Vector2.ZERO, dt)
	if part._fresh(h, "lamp") and part.lamp.there:
		part.lamp.on = not part.lamp.on
		Sfx.play("switches", -10.0, 0.05, 1.3)
	var move: Vector2 = h.get("move", Vector2.ZERO)
	if move.length() < 0.3:
		_still = true
	var buzzes := trap.mode == RunTrap.CLICKED
	if part._fresh(h, "aim") or part._fresh(h, "down") or (_still or buzzes) and move.length() > 0.5 or buzzes and part._fresh(h, "run"):
		lets_go(buzzes)
		return
	if _stage != AT_IT or not part._fresh(h, "fire"):
		return
	match trap.works.step():
		"pins":
			if trap.works.rest <= 0.0 and trap.works.pressed < 0.0:
				_push = 0.0
				_pushed = trap.works.ring
			trap.works.press()
		"wires":
			if _snap > 0.25 and _cuts < 0:
				_cuts = _wire
				_cuts_t = 0.0


## What stands at the bottom of the glass: [key, words].
func prompt() -> Array:
	if _stage == AT_IT:
		match trap.works.step():
			"pins":
				return ["Click", "Set the pin"]
			"wires":
				return ["Click", "Cut"]
	return ["", ""]


# ================================================================ a frame of it

func tick(dt: float, e: Transform3D) -> void:
	if _stage == NONE:
		return
	_t += dt
	_s += dt
	_snap += dt
	_push += dt
	_moved *= exp(-9.0 * dt)
	_looks(dt)
	if on():
		k = minf(1.0, k + dt / DOWN)
		_kneels(dt)
		if part.hits != _hits:
			lets_go(true)
		elif trap.mode == RunTrap.GONE:
			# (right before his face)
			if not part.busy():
				part._hit((e.origin - _there.origin).normalized(), 2.0)
			lets_go(true)
	if on():
		_goes_on(dt)
	elif _up >= 0.0:
		_up += dt
		k = maxf(0.0, 1.0 - _up / _secs)
		if _up > _secs * 0.45 and not _gun.is_empty():
			_picks_up(e)
	_cutters(dt)
	if _stage != NONE and part.hands.bare:
		_hands_go(dt, e)
	part.lamp.at_work = smoothstep(0.35, 1.0, k) if not _gun.is_empty() else move_toward(part.lamp.at_work, 0.0, dt * 6.0)
	if _up >= 0.0 and k <= 0.0:
		_puts_away()
		_stage = NONE
		_up = -1.0
		trap = null
		part.lamp.at_work = 0.0
		RunTin.seen(0.0)


func _looks(dt: float) -> void:
	var w := trap.works
	var to := 1.0 if w.pins == 0 else 0.0 if w.wires == 0 else float(w.ring >= w.pins)
	_gaze = lerpf(_gaze, to, 1.0 - exp(-3.6 * dt))
	var dark := (1.0 - part.lamp.k) * _soft(k)
	if _dark != dark:
		_dark = dark
		RunTin.seen(dark)


func _kneels(dt: float) -> void:
	var w := part.walk
	var s := 1.0 - exp(-9.0 * dt)
	w.pos.x = lerpf(w.pos.x, _spot.x, s)
	w.pos.z = lerpf(w.pos.z, _spot.z, s)
	w.pos.y = lerpf(w.pos.y, part.place.lie(w.pos.x, w.pos.z), s)
	w.tall = lerpf(w.tall, clampf(_there.origin.y - w.pos.y + 0.25, RunWalk.LOW * 0.8, HubWalk.EYE), s)
	w.yaw = lerp_angle(w.yaw, _yaw_to(w.pos), s)
	w.pitch = lerpf(w.pitch, 0.0, s)


## From one thing to the next.
func _goes_on(dt: float) -> void:
	var tr := trap
	if tr.kind == "board" and _t > 0.16 and _stage != ENDS:
		tr.board_off(_away())
		tr.moves_to(_from.interpolate_with(_there, _soft((_t - 0.24) / 0.40)))
	match _stage:
		KNEELS:
			if _s >= (0.58 if tr.kind == "board" else 0.42):
				if tr.tin.open:
					_next(TAKES_TOOL)
					_hand.r.goes(_belt, 0.16)
				else:
					_next(OPENS_IT)
					_hand.r.goes(_on_lid, 0.17)
		OPENS_IT:
			if _s >= 0.15 and not tr.tin.open:
				tr.unlocks()
				_lid_from = tr.tin.lid.transform
			if tr.tin.open:
				_carries_lid(clampf((_s - 0.17) / 0.30, 0.0, 1.0))
			if _s >= 0.47:
				_next(TAKES_TOOL)
				_hand.r.goes(_belt, 0.14)
		TAKES_TOOL:
			if _s >= 0.16 and not _in_hand:
				_takes_tool()
			if _s >= 0.36:
				_next(AT_IT)
		AT_IT:
			if _cuts >= 0:
				_cuts_t += dt
				if _cuts_t > 0.20 or _tip.x.distance_to(tr.tin.cut_at(_cuts)) < 0.008:
					_snap = 0.0
					tr.works.cut(_cuts)
					_cuts = -1
			if tr.works.done:
				_next(ENDS)
		ENDS:
			if _s >= 0.40 and _in_hand:
				_in_hand = false
				_tool.visible = false
				_hand.r.goes(_below.bind(1.0), 0.12)
			if _s >= 0.18 and _s - dt < 0.18:
				Voice.grunt("rook", "sigh", {"db": -11.0})
			if _s >= 0.34 and tr.mode == RunTrap.SET:
				_hand.l.goes(_on_tin, 0.09)
				tr.make_safe()
			if tr.mode == RunTrap.SAFE:
				var u := _soft((_s - 0.38) / 0.22)
				tr.moves_to(_there * Transform3D(Basis(Vector3.RIGHT, 0.5 * u), Vector3(-0.10, -0.26, 0.10) * u))
			if _s >= 0.62:
				lets_go()
	_moved = _moved.limit_length(400.0)


func _next(stage: int) -> void:
	_stage = stage
	_s = 0.0


static func _soft(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## What happened in there: RunTrap says so.
func feels(what: String) -> void:
	match what:
		"sets":
			_bump.v += Vector3(0.0, -0.10, 0.0)
			part.bits.shake = maxf(part.bits.shake, 0.03)
		"slips":
			_bump.v += Vector3(0.10, 0.22, 0.05)
			part.bits.shake = maxf(part.bits.shake, 0.10)
		"right":
			_bump.v += Vector3(0.03, -0.12, 0.06)
		"wrong":
			_bump.v += Vector3(0.30, -0.30, 0.45)
			part.bits.shake = maxf(part.bits.shake, 0.16)


# ================================================================ where his eyes are

func eye(e: Transform3D) -> Transform3D:
	if k <= 0.0 or trap == null and _up < 0.0:
		return e
	var u := _soft(k)
	var to := _looks_in()
	var from := e.origin.lerp(to.origin, u)
	# (he looks at it before he's there)
	var way := to.origin - to.basis.z * NEAR - from
	var q := Basis.looking_at(way, Vector3.UP.slerp(to.basis.y, u)).get_rotation_quaternion()
	return Transform3D(Basis(e.basis.get_rotation_quaternion().slerp(q, _soft(minf(1.0, k * 1.9)))), from)


func _looks_in() -> Transform3D:
	var at_ := Vector3(lerpf(-0.012, 0.014, _gaze) + clampf(_moved.x, -300, 300) * 0.000006, 0.002, 0.045)
	var over := OVER_FLAT if _flat() else OVER
	var by := 0.10 * _side
	var way := Vector3(sin(by) * cos(over), sin(over), cos(by) * cos(over))
	var breath := Vector3(sin(_t * 1.1) * 0.0008, sin(_t * 1.9) * 0.0014, 0.0)
	var from := _there * (at_ + way * (NEAR + 0.03 * float(_stage == ENDS) * _soft(_s / 0.4)) + breath)
	return Transform3D(Basis.looking_at(_there * at_ - from, _there.basis.y), from)


func _flat() -> bool:
	return absf(_there.basis.z.y) > 0.5


func lens(now: float) -> float:
	return lerpf(now, LENS, _soft(k)) if k > 0.0 else now


# ================================================================ his rifle

## Out of his hands and down beside it, so that its lamp lights the tin.
func _takes_hold() -> void:
	var h := part.hands
	var key := part.rifle
	if key == "" or not h.shown or h.key != key:
		_from_fists()
	else:
		var g: Dictionary = RangeHands.GUNS[key]
		_gun = {"node": h._guns[key].node, "from": h.global_transform * h._gun_x, "to": _laid(), "k": 0.0, "key": key}
		var r: Dictionary = g.r
		var b := h._gun_x.basis.orthonormalized()
		var hr: Hand = _hand.r
		hr.at = h._gun_x * RangeHands.grip_of(key) + b * Vector3(0, RangeHands.RAISE[key], 0.012)
		hr.lies = RangeHands._lying(b * (r.fingers as Vector3), b * (r.palm as Vector3))
		hr.curls = _shut(ON_GRIP)
		var l: Dictionary = g.l
		var hl: Hand = _hand.l
		hl.at = h._gun_x * (l.at as Vector3)
		hl.lies = RangeHands._lying(b * (l.fingers as Vector3), b * (l.palm as Vector3))
		hl.curls = _shut([l.curl, l.curl, l.curl, l.curl, l.curl])
		hr.goes(_on_grip, 0.001)
	h.bare = true
	h.visible = true
	_hand.l.goes(_pushes_plank if trap.kind == "board" else _holds_thread if trap.kind == "wire" else _on_tin, 0.40, Vector3(-0.03, -0.04, 0.0))


func _from_fists() -> void:
	var h := part.hands
	if h._guns.has(h.key):
		(h._guns[h.key].node as Node3D).visible = false
	for s: String in ["l", "r"]:
		var was: Array = part.hands.bare_at.get(s, [])
		var hd: Hand = _hand[s]
		if part.fists.up and not was.is_empty():
			hd.at = was[0]
			hd.lies = was[1]
			hd.curls = _shut([was[2], was[2], was[2], was[2], was[2]])
		else:
			hd.at = Vector3(0.16 if s == "r" else -0.16, -0.55, -0.25)
			hd.lies = RangeHands._lying(Vector3(0, 0.4, -1), Vector3(-1 if s == "r" else 1, 0, 0))
	_hand.r.goes(_below.bind(1.0), 0.25)


## Where it lies: on its side on the floor, or, where the tin is too high up for that, under his arm.
func _laid() -> Transform3D:
	var lamp := _there * LAMP_AT
	var ground: float = part.place.lie(lamp.x, lamp.z)
	var up_ := Vector3.UP
	if _flat():
		lamp = _there * Vector3(0.235, -0.150, 0.360)
	elif lamp.y - ground < 0.24 and not _wet(lamp):
		lamp.y = ground + FLOOR + RunLamp.AT.x
		up_ = Vector3.UP.cross(_there.origin - lamp).normalized()
	var way := _there * Vector3(0.0, 0.0, 0.03) - lamp
	if up_ != Vector3.UP:
		way.y = 0.0
	var b := Basis.looking_at(way.normalized(), up_)
	return Transform3D(b, lamp - b * RunLamp.AT)


func _wet(p: Vector3) -> bool:
	var m := part.place as RunMine
	return m != null and m.pool != null and m.pool.deep(p) > 0.02


## Back into his hands, from where it lies.
func _picks_up(e: Transform3D) -> void:
	var h := part.hands
	var key: String = _gun.key
	var n: Node3D = _gun.node
	_gun = {}
	part.lamp.look_to = Vector3.INF
	h.bare = part.fists.up
	if h.bare or part.rifle != key:
		n.visible = part.rifle == key
		return
	var x := e.affine_inverse() * n.global_transform.orthonormalized()
	var at_ := x * RangeHands.grip_of(key)
	at_ = Vector3(clampf(at_.x, 0.05, 0.30), clampf(at_.y, -0.50, -0.20), clampf(at_.z, -0.50, -0.25))
	h._at.x = at_
	h._at.v = Vector3.ZERO
	h._turn.x = Vector3(-24.0, 16.0, 18.0)
	h._turn.v = Vector3.ZERO
	h._up = 0.45
	h._taken = 0.0
	h.carry = 0.0
	for s: Variant in [h._kick, h._drag]:
		(s as RangeHands.Spring).x = Vector3.ZERO
		(s as RangeHands.Spring).v = Vector3.ZERO
	Sfx.play("rack_grab", -14.0, 0.08, 1.05)


# ================================================================ the lid

## Off to the right with it, out of his way.
func _carries_lid(u: float) -> void:
	if trap.tin.lid.top_level:
		return
	var out := _soft(minf(1.0, u * 2.6))
	var away := _soft((u - 0.22) / 0.78)
	var x := _lid_from
	x.origin += Vector3(0.0, 0.0, 0.024) * out + Vector3(0.200, -0.075, 0.050) * away
	x.basis = Basis(Vector3.UP, 0.75 * away) * Basis(Vector3.BACK, -0.22 * away)
	trap.tin.lid.transform = x
	if u >= 1.0:
		trap.tin.drops_lid(_there.basis * Vector3(0.35, -0.10, 0.18))


# ================================================================ the cutters

func _takes_tool() -> void:
	if _tool == null or not is_instance_valid(_tool):
		_tool = RunTin.cutters()
		part.hands.add_child(_tool)
		RunHands._shows(_tool)
	_in_hand = true
	_tool.visible = true
	_bite = 0.02
	# from below on the right, and round the tin if he has to go in over its rim
	var over := trap.works.ring < trap.works.pins
	_tip.x = Vector3(0.320, -0.190, 0.170) if over else Vector3(0.130, -0.150, 0.150)
	_tip.v = Vector3.ZERO
	_axis.x = Vector3(-0.75, 0.30, -0.55) if over else Vector3(-0.35, 0.75, -0.45)
	_face = FACES[0 if over else 1]
	_touch = NOSE if over else BITE
	_axis.v = Vector3.ZERO
	# (all of it out of his sight)
	_hand.r.goes(_with_tool, 0.001)
	Sfx.play("wire", -20.0, 0.08, 1.7)


## Where they should be: [the point that touches, the way they look, how far open].
func _means_to() -> Array:
	var w := trap.works
	var tin := trap.tin
	if _at_pins():
		var i := _pushed if _push < PUSHES else w.ring
		var gap := 0.0004 if _push < PUSHES else 0.0062
		return [tin.head_at(i) - tin.pin_way(i) * gap + Vector3(0.0, 0.0, ON_HEAD), FROM_RIGHT, 0.0]
	if w.wrong or w.done:
		if _stage != ENDS or _s < 0.14:
			return [_tip.x, _axis.x, OPENS if w.wires > 0 and _snap > 0.18 else 0.0]
		return [Vector3(0.170, -0.210, 0.130), Vector3(-0.40, 0.60, -0.70), 0.02]
	var at_ := tin.cut_at(_wire)
	at_.x = lerpf(at_.x, _x, 0.16)
	var off := absf(_tip.x.x - at_.x)
	at_.z += 0.0155 * smoothstep(0.0025, 0.0085, off)
	return [at_, Vector3(-0.22 + (at_.x - 0.055) * 1.5, 0.52, -0.82), OPENS]


## (a pin that is in: they stay on it for a moment, too)
func _at_pins() -> bool:
	return trap.works.ring < trap.works.pins or _push < PUSHES


func _cutters(dt: float) -> void:
	_bump.go(Vector3.ZERO, dt)
	if not _in_hand or trap == null or trap.works == null:
		return
	var to := _means_to()
	var pins := _at_pins()
	var quick := 0.42 if _push < PUSHES else 1.35 if _push < 0.50 else 1.8 if _stage == TAKES_TOOL or _stage == AT_IT and _s < 0.12 else 1.0 if pins else 0.80
	_tip.go(to[0], dt, quick)
	_axis.go(to[1], dt)
	if pins and _stage == AT_IT:
		# (the pin stops them, they don't go through it)
		var i := _pushed if _push < PUSHES else trap.works.ring
		var way := trap.tin.pin_way(i)
		var deep := (_tip.x - trap.tin.head_at(i)).dot(way) + 0.0003
		if deep > 0.0 and absf(_tip.x.x - trap.tin.head_at(i).x) < 0.006:
			_tip.x -= way * deep
	var shuts := _snap < 0.16
	_bite = move_toward(_bite, 0.0 if shuts else float(to[2]), dt * (4.2 if shuts else 1.5))
	var z := -_axis.x.normalized()
	_face = _face.lerp(FACES[0 if pins else 1], 1.0 - exp(-14.0 * dt))
	_touch = lerpf(_touch, NOSE if pins else BITE, 1.0 - exp(-16.0 * dt))
	var y := (_face - z * z.dot(_face)).normalized()
	var b := Basis(y.cross(z).normalized(), y, z)
	var far := _tip.x + _bump.x * 0.05
	_tool_x = Transform3D(b, far + z * _touch)
	RunTin.bites(_tool, _bite)


# ================================================================ his hands

## From the tin's space to before his eyes.
func _seen(at_: Vector3, fingers: Vector3, palm: Vector3, curls: Array) -> Array:
	var x := _into * _tin_now()
	return [x * at_, x.basis * fingers, x.basis * palm, curls]


func _tin_now() -> Transform3D:
	return trap._case.global_transform.orthonormalized() if trap != null and is_instance_valid(trap) else _there


## Along its left side, the thumb over the rim.
func _on_tin() -> Array:
	return _seen(Vector3(-0.1115, -0.024, 0.014), Vector3(0.10, 0.90, -0.42), Vector3(1.0, -0.10, 0.0), _shut([0.35, -0.07, -0.07, -0.28, -0.30], [0.35, 0.10, 0.10, 0.0, 0.0]))


## The thread between his thumb and his finger, so that it doesn't move.
func _holds_thread() -> Array:
	var fingers := Vector3(0.10, 0.25, -0.95).normalized()
	var palm := Vector3(0.95, -0.20, 0.05).normalized()
	var b := Basis(RangeHands._lying(fingers, palm))
	return _seen(RunTin.TIED + Vector3(0.0, 0.0, 0.045) - b * PINCH, fingers, palm, _shut([0.55, 0.50, 0.62, 0.70, 0.78], [0.17, 0.60, 0.55, 0.50, 0.45]))


func _pushes_plank() -> Array:
	if _t > 0.42:
		return _on_tin()
	var p := _into * (trap._plank.global_position - _away() * 0.10 + Vector3.UP * 0.02)
	return [p, _into.basis * (_away() * 0.8 + Vector3.UP * 0.4), _into.basis * (_away() * 0.7 + Vector3.DOWN * 0.6), _shut([0.2, 0.2, 0.2, 0.2, 0.2])]


func _away() -> Vector3:
	return (_there.basis.y * Vector3(1, 0, 1)).normalized()


## On the grip of the rifle until it lies there.
func _on_grip() -> Array:
	if _gun.is_empty():
		return _below(1.0)
	var key: String = _gun.key
	var r: Dictionary = RangeHands.GUNS[key].r
	var x := _into * (_gun.node as Node3D).global_transform.orthonormalized()
	return [x * RangeHands.grip_of(key) + x.basis * Vector3(0, RangeHands.RAISE[key], 0.012), x.basis * (r.fingers as Vector3), x.basis * (r.palm as Vector3), _shut(ON_GRIP)]


## Round the right end of the lid.
func _on_lid() -> Array:
	var x := _into * _tin_now()
	if trap.tin.lid.top_level:
		return _belt()
	x = x * trap.tin.lid.transform
	return [x * Vector3(0.1125, -0.004, 0.058), x.basis * Vector3(-0.10, 0.93, -0.34), x.basis * Vector3(-1.0, 0.0, -0.06), _shut([0.34, -0.10, -0.12, -0.12, -0.10], [0.34, 0.12, 0.12, 0.12, 0.12])]


func _belt() -> Array:
	return [Vector3(0.17, -0.34, -0.20), Vector3(-0.30, -0.40, -0.86), Vector3(-0.9, 0.1, 0.2), _shut([0.4, 0.5, 0.5, 0.5, 0.5])]


func _with_tool() -> Array:
	var x := _into * _there * _tool_x
	var wide := clampf(_bite / OPENS, 0.0, 1.0)
	var curls := []
	for i in 5:
		curls.append((BENT[0][mini(i, 1)] as Vector3).lerp(BENT[1][mini(i, 1)], wide))
	return [x * (PALM[0] as Vector3).lerp(PALM[1], wide), x.basis * (GRIP[0] as Vector3), x.basis * (GRIP[1] as Vector3), curls]


func _below(s: float) -> Array:
	return [Vector3(0.17 * s, -0.46, -0.24), Vector3(0.0, 0.35, -0.94), Vector3(-s, 0.1, 0.1), _shut([0.4, 0.45, 0.45, 0.45, 0.45])]


func _hands_go(dt: float, e: Transform3D) -> void:
	_into = e.affine_inverse()
	if not _gun.is_empty():
		_gun_goes(dt)
	var over := 1.0 if _in_hand and on() and trap.works.ring < trap.works.pins else 0.0
	for s: String in ["l", "r"]:
		var h: Hand = _hand[s]
		h.tick(dt)
		var u := 1.0 - exp(-9.0 * dt) if h.shoulder != Vector3.ZERO else 1.0
		h.elbow = h.elbow.lerp(RAISED[0] if s == "r" and over > 0.0 else ELBOW[s], u)
		h.shoulder = h.shoulder.lerp(RAISED[1] if s == "r" and over > 0.0 else SHOULDER[s], u)
		var at_ := h.at + _into.basis * (_there.basis * _bump.x) * (0.02 if s == "l" else 0.0)
		part.hands.bare_at[s] = [at_.limit_length(REACH), h.lies, (h.curls[2] as Vector3).x, h.curls, h.elbow, h.shoulder]
	if _in_hand:
		_tool.transform = _into * _there * _tool_x
	if _up >= 0.0 and _in_hand:
		# (back in his belt)
		_tool.position += Vector3(0.08, -0.55, 0.05) * _soft(_up / (_secs * 0.5))
	if part.fists.up and _up >= 0.0:
		for s: String in ["l", "r"]:
			part.fists._at[s].x = (_hand[s] as Hand).at
			part.fists._lies[s] = (_hand[s] as Hand).lies


func _gun_goes(dt: float) -> void:
	_gun.k = minf(1.0, float(_gun.k) + dt / 0.40)
	var u := _soft(_gun.k)
	var a: Transform3D = _gun.from
	var b: Transform3D = _gun.to
	var x := Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u) + Vector3.UP * 0.05 * sin(u * PI))
	var h := part.hands
	h._gun_x = _into * x
	(_gun.node as Node3D).transform = h._gun_x
	part.lamp.look_to = _there * Vector3(0.0, 0.0, 0.03)
	if _gun.k >= 1.0 and not _gun.has("lies"):
		_gun.lies = true
		Sfx.play("hit_ground", -20.0, 0.08, 1.3)
		if _hand.r.to == Callable(_on_grip):
			_hand.r.goes(_below.bind(1.0), 0.2)
