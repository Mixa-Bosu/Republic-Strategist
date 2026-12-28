class_name ColdRennActs
extends RefCounted
## What they do with their hands on General Renn's bridge (cold_bridge): how he
## sits and gets up, Chime's shrug, Vale's form on its board, and the signature
## on it, stroke by stroke, with Vale's own pen.
##
## The board lies in Vale's left hand all the time, hanging at his side until
## he holds it out. Whoever has the pen has it between his fingers (PenHand).

const FORM_PIC := "res://assets/models/cold_renn_form.jpg"
const NAME_PIC := "res://assets/models/cold_renn_name.png"     # g: ink. r: when the pen comes by, 0 to 1
const PAGE := Vector2(0.21, 0.28)
const BOARD := Vector3(0.236, 0.007, 0.325)
const NAME_AT := Rect2(565.0 / 1024.0, 1078.0 / 1366.0, 433.0 / 1024.0, 178.0 / 1366.0)      # where he signs, on the page
const RISE := 1.0                 # seconds till he's on his feet (life/stand_up), and how far ahead of the seat
const AHEAD := 0.33
const SITS_UNDER := 0.22          # sitting he looks up at a man from under his lid, not with his chin
const PEN_LONG := 0.128
const UNDER_IT := Vector3(0.18, -0.95, -0.30)      # an elbow with a flat hand up before it hangs by his ribs: out to the side it turned his wrist right round
const SHEET := "
shader_type spatial;
uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D name_ : filter_linear;
uniform vec4 at = vec4(0.55, 0.79, 0.42, 0.13);
uniform float u = 0.0;
void fragment() {
	vec3 c = texture(t, UV).rgb;
	vec2 q = (UV - at.xy) / at.zw;
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
		vec2 n = texture(name_, q).rg;
		c = mix(c, vec3(0.012, 0.018, 0.16), smoothstep(0.35, 0.65, n.g) * step(n.r, u));
	}
	ALBEDO = c * 0.92;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	EMISSION = c * 0.035;
}
"
## Where the point of the pen is as he signs: [when (the picture's own clock), x, y in the picture].
const PATH := [[0.0, 104, 60], [0.006, 104, 80], [0.017, 82, 137], [0.029, 67, 187], [0.041, 60, 240], [0.053, 60, 300], [0.080, 50, 72], [0.100, 56, 79], [0.111, 84, 54], [0.123, 130, 28], [0.135, 182, 29], [0.147, 226, 52], [0.159, 232, 101], [0.170, 198, 140], [0.182, 154, 165], [0.194, 109, 176], [0.206, 127, 214], [0.217, 163, 259], [0.229, 197, 299], [0.241, 242, 307], [0.253, 292, 275], [0.265, 333, 245], [0.276, 367, 209], [0.288, 340, 181], [0.300, 305, 212], [0.312, 292, 250], [0.323, 316, 304], [0.335, 364, 300], [0.347, 410, 261], [0.359, 433, 221], [0.366, 420, 255], [0.382, 414, 291], [0.400, 440, 245], [0.417, 477, 198], [0.429, 513, 206], [0.441, 506, 256], [0.453, 501, 305], [0.465, 543, 293], [0.476, 582, 252], [0.488, 601, 214], [0.498, 590, 262], [0.512, 577, 295], [0.523, 597, 263], [0.535, 618, 221], [0.547, 651, 194], [0.559, 679, 217], [0.570, 666, 270], [0.582, 674, 310], [0.594, 716, 286], [0.606, 763, 283], [0.617, 815, 282], [0.629, 868, 260], [0.800, 2, 342], [0.985, 818, 341]]
const LIFTS := [[0.055, 0.078], [0.632, 0.798]]     # ... and where it's off the paper

var p: LiveSet
var renn: TrooperRig
var m: LiveMan                    # him
var hands: ShipHands              # his
var t := 0.0
var vale: LiveMan
var _vh: ShipHands
var board: Node3D
var pen: Node3D
var _page: ShaderMaterial
var _out := 0.0                   # how far the board is held out, 0 to 1
var _out_to := 0.0
var _rise := -1.0
var _sign := -1.0                 # seconds into it
var _pen_with := "vale"
var _shrugs: Array = []           # [ColdRennShrug, seconds]
var _u := 0.0
var _tip_off := Vector3(-0.07, -0.05, 0.06)
var _there := Transform3D.IDENTITY                 # the pen as Vale holds it out, from where the board is held out
var _slow := Vector3.INF


func _init(place: LiveSet) -> void:
	p = place
	var at := Transform3D(Basis.IDENTITY, ColdRennShip.CHAIR)
	renn = VetAboardRenn.make(p, at)
	if p.stage != null:
		m = ShipCaller.take_in(p.stage, "renn", renn, 1.24)
		(m as ShipCaller).under = SITS_UNDER
		m.pose = "sitting_idle"
		m._stand(0.0)
	else:
		renn.play_anim("sitting_idle", 0.0, 0.5)
	# (after the scene has taken him in: his hands come last, or his back moves them off the pen again)
	hands = ShipHands.on_rig(renn)
	fold(hands, 0.01)


## His hands on his lap, one over the other.
static func fold(h: ShipHands, takes: float) -> void:
	h.to("l", "lap", func() -> Array: return [Vector3(0.035, 0.605, 0.305), Vector3(-0.92, -0.10, 0.38), Vector3(-0.05, -1.0, 0.12), 0.22], takes, Vector3(0.9, -0.35, -0.35))
	h.to("r", "lap", func() -> Array: return [Vector3(-0.015, 0.640, 0.322), Vector3(0.90, -0.12, 0.40), Vector3(0.05, -1.0, 0.15), 0.26], takes, Vector3(0.9, -0.35, -0.35))


## ... and before him, low, while he stands: he doesn't talk with them.
static func fold_standing(h: ShipHands, takes: float) -> void:
	h.to("l", "low", func() -> Array: return [Vector3(0.045, 0.985, 0.205), Vector3(-0.78, -0.60, 0.16), Vector3(-0.10, -0.15, -1.0), 0.30], takes, Vector3(0.9, -0.45, -0.35))
	h.to("r", "low", func() -> Array: return [Vector3(-0.030, 1.005, 0.240), Vector3(0.80, -0.55, 0.14), Vector3(0.12, -0.10, -1.0), 0.32], takes, Vector3(0.9, -0.45, -0.35))


## He gets up from where he sits ...
static func get_up(who: LiveMan, r: TrooperRig) -> void:
	who.pose = "life/stand_up"
	who.clip = "life/stand_up"
	r.play_anim("life/stand_up", 0.35, 0.0)
	r.clip_speed(0.86)


## ... `t` seconds ago. True: he stands, a step before it.
static func rises(who: LiveMan, _r: TrooperRig, seat: Transform3D, t: float) -> bool:
	var secs := RISE / 0.86
	var k := clampf((t - secs) / 0.35, 0.0, 1.0)
	(who as ShipCaller).high = lerpf(1.24, 1.74, smoothstep(0.2, secs, t))
	# (the clip lifts his face already while his back bends: with whoever he looks at on top, his chin went up to the ceiling)
	(who as ShipCaller).under = lerpf(SITS_UNDER, 0.0, smoothstep(secs, secs + 0.5, t)) + 0.75 * smoothstep(0.05, 0.5, t) * (1.0 - smoothstep(secs - 0.15, secs + 0.45, t))
	who.rig.position = seat * Vector3(0, 0, AHEAD * smoothstep(0.0, 1.0, k))
	if who.pose != "unarmed_idle" and t >= secs:
		who.pose = "unarmed_idle"
		who._play("unarmed_idle", 0.4)
	return k >= 1.0


## What his chin doesn't do his eye does.
static func eye_up(who: LiveMan, r: TrooperRig) -> void:
	if who is ShipCaller:
		VetAboardRenn.face(r).look.y = -minf(12.0, (who as ShipCaller).under * 36.0)


func cue(what: String, args: Array) -> bool:
	var a0 := String(args[0]) if not args.is_empty() else ""
	match what:
		"mouth":
			VetAboardRenn.face(renn).part = 0.0 if a0 == "off" else 1.0
		"shrug":
			var who := _man(a0 if a0 != "" else "chime")
			if who == null or who.man == null:
				p.done.emit.call_deferred("shrug")
			else:
				_shrugs.append([ColdRennShrug.on_rig(who.man), 0.0, who])
		"rise":
			if m != null and _rise < 0.0:
				_rise = 0.0
				get_up(m, renn)
				hands.free_up()
		"board":
			_give_board(_man(a0 if a0 != "" else "vale"))
		"form":
			_out_to = 1.0
			if _vh != null:
				_vh.grips("l", "under", BOARD.y)
				_vh.pen["r"] = 1.0
		"sign":
			_sign = 0.0
			_pen_with = "vale"
		_:
			return false
	return true


func _man(id: String) -> LiveMan:
	if p.stage == null or p.stage.out(id) or not p.stage.has_man(id):
		return null
	return p.stage.men[p.stage.key(id)]


## A point and two ways of the place's, as a man's own body has them.
func _his(r: Node3D, at: Transform3D, shut: float) -> Array:
	var x := (r.global_transform.orthonormalized().affine_inverse()) * at
	return [x.origin, x.basis.z.normalized(), x.basis.y.normalized(), shut]


# ================================================================ Vale's board

func _give_board(v: LiveMan) -> void:
	if v == null or v.man == null or board != null:
		return
	vale = v
	_vh = ShipHands.of(v)
	board = Node3D.new()
	board.name = "Board"
	p.add_child(board)
	var dark := VetKit.worn(Color("2a3038"), 1.0, 0.2, 0.55, 0.1, 0.0)
	var silver := VetKit.worn(Color("a9b4c2"), 1.0, 0.1, 0.25, 0.8, 0.0)
	VetKit.box(board, Vector3(BOARD.x, BOARD.y - 0.002, BOARD.z), Vector3(0, -0.001, 0), dark)
	VetKit.box(board, Vector3(0.10, 0.007, 0.024), Vector3(0, 0.005, -BOARD.z * 0.5 + 0.018), silver)
	VetKit.rod(board, Vector3(-0.045, 0.010, -BOARD.z * 0.5 + 0.010), Vector3(0.045, 0.010, -BOARD.z * 0.5 + 0.010), 0.0035, silver)
	var s := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = PAGE
	s.mesh = q
	_page = CineKit.shader_mat(SHEET, {"t": load(FORM_PIC), "name_": load(NAME_PIC), "at": Vector4(NAME_AT.position.x, NAME_AT.position.y, NAME_AT.size.x, NAME_AT.size.y), "u": -0.01})
	s.material_override = _page
	s.position = Vector3(0, BOARD.y * 0.5 + 0.0008, 0.012)
	board.add_child(s)
	pen = _make_pen()
	p.add_child(pen)
	for n in [board, pen]:
		LiveStage.show_up(n)
	_vh.fist("l")
	_vh.closed.erase("l")
	_vh.grips("l", "hang", BOARD.y)
	_vh.keep(board, func() -> Transform3D:
		var lies := HoldHand.lies("hang", BOARD, "l").lerp(HoldHand.lies("under", BOARD, "l") + Vector3(0, 0, 0.045), TrooperRig.ease(_out))
		return _vh.palm("l") * Transform3D(Basis.IDENTITY, lies))
	_vh.pen["r"] = 1.0
	_vh.keep(pen, func() -> Transform3D: return _offered(vale.man))


## Its own y runs up it from the point.
func _make_pen() -> Node3D:
	var n := Node3D.new()
	n.name = "Pen"
	var body := VetKit.worn(Color("27303a"), 1.0, 0.1, 0.25, 0.2, 0.0)
	var silver := VetKit.worn(Color("c4cdd8"), 1.0, 0.1, 0.22, 0.8, 0.0)
	VetKit.lathe(n, [[0.0002, 0.0], [0.0015, 0.006], [0.0024, 0.013]], silver, Vector3.ZERO, 12)
	VetKit.lathe(n, [[0.0026, 0.013], [0.0042, 0.024], [0.0046, 0.060], [0.0046, PEN_LONG - 0.008], [0.0034, PEN_LONG - 0.002], [0.0, PEN_LONG]], body, Vector3.ZERO, 14)
	VetKit.lathe(n, [[0.0050, 0.074], [0.0051, 0.077], [0.0050, 0.080]], silver, Vector3.ZERO, 14)
	VetKit.box(n, Vector3(0.0026, 0.036, 0.0018), Vector3(0, PEN_LONG - 0.026, 0.0062), silver)
	return n


## Held out to somebody: turned round, so that he gets the end of it.
func _offered(r: TrooperRig) -> Transform3D:
	var x := PenHand.lies(r)
	return x * Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, PEN_LONG * 0.5 + 0.034, 0))


## Where the board is when it's held out: half way between the two, its near
## edge to him a little lower.
func _held_out() -> Transform3D:
	var a := vale.rig.global_position
	var b := Vector3(ColdRennShip.CHAIR.x, 0, ColdRennShip.CHAIR.z + AHEAD)
	b = p.global_transform * b
	var d := (b - a) * Vector3(1, 0, 1)
	var far := d.length()
	d = d.normalized()
	var x := Vector3.UP.cross(d)
	var tilt := Basis(x, deg_to_rad(15.0))
	return Transform3D(tilt * Basis(x, Vector3.UP, d), a + d * minf(far * 0.52, 0.46) + Vector3.UP * (1.145 + 0.004 * sin(t * 1.3)) + x * 0.02)


func _tick_board(dt: float) -> void:
	if board == null:
		return
	_out = move_toward(_out, _out_to, dt / 0.85)
	if _out_to > 0.0 and _vh.does("l") != "board":
		_vh.to("l", "board", func() -> Array:
			var lies := HoldHand.lies("under", BOARD, "l") + Vector3(0, 0, 0.045)
			return _his(vale.rig, _held_out() * Transform3D(Basis.IDENTITY, -lies), 0.0), 0.95, UNDER_IT)
		_vh.to("r", "offers", _offers, 1.05, Vector3(0.8, -0.7, -0.3))
		_vh.lean = 3.0
	if _out_to > 0.0 and _out >= 1.0 and _sign < 0.0 and not _told:
		_told = true
		p.done.emit("form")

var _told := false


## Vale's right hand with the pen, held out over the near corner of the board, on his right.
func _offers() -> Array:
	var x := _held_out()
	var at := x.origin + x.basis.z * 0.02 - x.basis.x * 0.20 + Vector3.UP * 0.075
	var f := (x.basis.z * 0.80 + x.basis.x * 0.45 + Vector3.UP * 0.05).normalized()
	return _his(vale.rig, Transform3D(Basis(Vector3.RIGHT, f + Vector3(0, 0.0, 0), f).orthonormalized() if false else _hand(f, x.basis.x * 0.75 - Vector3.UP * 0.65), at), 0.3)


## A hand's axes: z along the fingers, y the way its palm looks.
static func _hand(fingers: Vector3, palm: Vector3) -> Basis:
	var z := fingers.normalized()
	var y := (palm - z * palm.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


# ================================================================ his signature

## Where on the page the pen is at `u` (place's own space of the board), and how high over it.
func _nib(u: float) -> Vector3:
	var a: Array = PATH[0]
	var b: Array = PATH[-1]
	for i in PATH.size() - 1:
		if u <= float(PATH[i + 1][0]):
			a = PATH[i]
			b = PATH[i + 1]
			break
	var k := clampf((u - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0)
	var q := Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), k) / Vector2(904, 372)
	var on := NAME_AT.position + q * NAME_AT.size
	var up := 0.0
	for l in LIFTS:
		if u > l[0] and u < l[1]:
			up = 0.012 * sin(PI * (u - l[0]) / (l[1] - l[0]))
	return Vector3((on.x - 0.5) * PAGE.x, BOARD.y * 0.5 + 0.0015 + up, (on.y - 0.5) * PAGE.y + 0.012)


const TAKES := 0.85                # he has the pen
const DOWN := 1.75                 # it's on the paper
const WRITES := 2.9                # seconds for the whole of it
const GIVES := 0.35 + DOWN + WRITES + 0.55
const GIVEN := GIVES + 0.55

func _tick_sign(dt: float) -> void:
	if _sign < 0.0 or board == null:
		return
	var was := _sign
	_sign += dt
	var past := func(at: float) -> bool: return was < at and _sign >= at
	if was <= 0.0:
		hands.to("l", "edge", _edge, 0.9, UNDER_IT)
		hands.to("r", "takes", _takes, 0.75, Vector3(0.8, -0.6, -0.35))
		hands.lean = 5.0
		hands.grips("l", "under", BOARD.y)
	if past.call(0.45):
		hands.pen["r"] = 1.0
	if past.call(TAKES):
		_vh.drop(pen)
		hands.keep(pen, _pen_now, Transform3D.IDENTITY, 0.32)
		_pen_with = "renn"
	if past.call(TAKES + 0.2):
		hands.to("r", "writes", _writes, 0.7, Vector3(0.8, -0.55, -0.35))
		_vh.to("r", "waits", _waits, 0.7, Vector3(0.8, -0.7, -0.3))
	var w := (_sign - DOWN) / WRITES
	if w >= 0.0 and w <= 1.0:
		# (his name, up to there; then his hand goes back, and the line under it)
		_u = 0.632 * clampf(w / 0.68, 0.0, 1.0) if w < 0.68 else (lerpf(0.632, 0.80, (w - 0.68) / 0.12) if w < 0.80 else lerpf(0.80, 0.985, smoothstep(0.0, 1.0, (w - 0.80) / 0.20)))
		_page.set_shader_parameter("u", _u)
	elif w > 1.0:
		_u = 0.985
		_page.set_shader_parameter("u", 1.0)
	if past.call(GIVES - 0.35):
		hands.to("r", "gives", _takes, 0.75, Vector3(0.8, -0.6, -0.35))
		hands.lean = 1.5
		_vh.to("r", "offers", _offers, 0.75, Vector3(0.8, -0.7, -0.3))
	if past.call(GIVEN):
		hands.drop(pen)
		_vh.keep(pen, func() -> Transform3D: return _offered(vale.man), Transform3D.IDENTITY, 0.30)
		_pen_with = "vale"
	# (back over the page the way it came, and then both down before him: let go, it
	# whipped out of the picture, and straight down it went through the board)
	if past.call(GIVEN + 0.30):
		hands.pen.erase("r")
		hands.to("r", "leaves", _leaves, 0.85, Vector3(0.8, -0.55, -0.35))
		hands.lean = 0.0
	if past.call(GIVEN + 1.05):
		hands.grips("l", "")
		fold_standing(hands, 0.9)
	if past.call(GIVEN + 0.20):
		_vh.to("r", "waits", _waits, 0.7, Vector3(0.8, -0.7, -0.3))
	if past.call(GIVEN + 1.05):
		p.done.emit("sign")


## His left hand steadies it at its edge.
func _edge() -> Array:
	var lies := HoldHand.lies("under", BOARD, "l") + Vector3(0, 0, 0.055)
	return _his(renn, board.global_transform.orthonormalized() * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -lies), 0.0)


const PADS := Vector3(-0.0352, 0.0404, 0.0318)   ## from his palm to between his thumb and his first finger as he holds a pen (his hand's own frame)

## His right hand to the end of the pen that's held out to him, and there again as
## he gives it back: they both have it for a moment.
func _takes() -> Array:
	var x := _held_out()
	if _pen_with == "vale" and _sign < GIVEN:
		_there = x.affine_inverse() * pen.global_transform
	var f := (-x.basis.z * 0.80 - x.basis.x * 0.45 - Vector3.UP * 0.10).normalized()
	var hand := _hand(f, -x.basis.x * 0.8 - Vector3.UP * 0.6)
	return _his(renn, Transform3D(hand, x * _there * Vector3(0, PEN_LONG - 0.024, 0) - hand * PADS), 0.3)


## ... so that the pen in it is on the line.
func _writes() -> Array:
	var x := board.global_transform.orthonormalized()
	var nib := x * (_nib(_u) + Vector3(0, 0.03 * (1.0 - _touch()), 0))
	_slow = nib if _slow == Vector3.INF else _slow.lerp(nib, 0.18)
	var back := renn.global_transform.orthonormalized().affine_inverse()
	return [back * _slow - _tip_off, Vector3(0.40, -0.42, 0.82).normalized(), Vector3(0.62, -0.72, -0.10).normalized(), 0.3]


func _leaves() -> Array:
	var at := _writes()
	at[0] += Vector3(-0.07, 0.035, -0.05)
	return at


## How far the point is down on the paper, 0 to 1.
func _touch() -> float:
	return smoothstep(DOWN - 0.30, DOWN, _sign) * (1.0 - smoothstep(GIVES - 0.45, GIVES - 0.25, _sign))


func _pen_now() -> Transform3D:
	var held := PenHand.lies(renn)
	_tip_off = _tip_off.lerp(renn.global_basis.orthonormalized().inverse() * (held.origin - renn.palm_point("r")), 0.25)
	var k := _touch()
	if k <= 0.0:
		return held
	var nib := board.global_transform.orthonormalized() * _nib(_u)
	var tip := held.origin.lerp(nib, k * (1.0 - smoothstep(0.04, 0.10, nib.distance_to(held.origin))))
	return PenHand.along(tip, held * Vector3(0, 0.075, 0) - tip)


## Vale's right hand meanwhile, low before his belt.
func _waits() -> Array:
	return [Vector3(-0.17, 1.02, 0.24), Vector3(0.45, 0.10, 0.88), Vector3(0.80, -0.45, -0.35), 0.35]


# ================================================================

func tick(dt: float) -> void:
	t += dt
	VetAboardRenn.spare_bones(renn)
	eye_up(m, renn)
	if _rise >= 0.0 and _rise < 9.0:
		_rise += dt
		if rises(m, renn, Transform3D(Basis.IDENTITY, ColdRennShip.CHAIR), _rise):
			_rise = 9.0
			p.done.emit("rise")
	for s in _shrugs.duplicate():
		s[1] += dt
		if (s[0] as ColdRennShrug).at(s[1], s[2]):
			_shrugs.erase(s)
			p.done.emit("shrug")
	_tick_board(dt)
	_tick_sign(dt)
