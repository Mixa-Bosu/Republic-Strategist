class_name RunMap
extends RunPage
## The map from the command dugout, drawn by hand on paper with cloth behind it,
## west on the left: command and its mast, the plain, the trench Rook found with
## its twelve arrows out over the ridge, and the old mine under all of it. What
## he draws on it himself is drawn while the game runs (`drawn`, `here`), over
## the picture of the rest (assets/models/run_page_map.webp, see RunPage).
##
##   RunMap.at(0.5)            halfway along the mine, in the map's units
##   RunMap.long()             how long that is

const SIZE := Vector2(1600, 900)
const BROWN := Color(0.36, 0.25, 0.15)
const INK := Color(0.13, 0.13, 0.17)
const WATER := Color(0.24, 0.36, 0.42)
const RED := Color(0.62, 0.15, 0.10)
const LEAD := Color(0.13, 0.13, 0.15)

## From a short way behind the trench to command's own, about twice as long as the straight way.
const MINE := [Vector2(902, 516), Vector2(888, 576), Vector2(842, 612), Vector2(776, 606), Vector2(742, 556), Vector2(750, 490), Vector2(706, 428), Vector2(624, 406), Vector2(586, 358), Vector2(522, 362),
	Vector2(502, 420), Vector2(536, 476), Vector2(582, 518), Vector2(570, 578), Vector2(510, 600), Vector2(456, 576), Vector2(432, 528), Vector2(384, 524), Vector2(342, 486)]
const TRENCH := [Vector2(1004, 70), Vector2(1016, 116), Vector2(984, 131), Vector2(990, 168), Vector2(1030, 180), Vector2(1036, 226), Vector2(1008, 240), Vector2(996, 292), Vector2(1022, 304), Vector2(1019, 352), Vector2(986, 366), Vector2(978, 412), Vector2(1006, 428),
	Vector2(1012, 478), Vector2(988, 490), Vector2(994, 552), Vector2(1036, 562), Vector2(1044, 604), Vector2(1014, 620), Vector2(1008, 660), Vector2(1038, 676), Vector2(1030, 724), Vector2(1000, 738), Vector2(996, 780), Vector2(1022, 798), Vector2(1026, 838)]
const BEHIND := [[Vector2(996, 292), Vector2(956, 304), Vector2(944, 344), Vector2(906, 352)], [Vector2(1008, 660), Vector2(966, 668), Vector2(952, 700), Vector2(918, 706)]]
const OURS := [[Vector2(300, 210), Vector2(306, 262), Vector2(280, 270), Vector2(284, 326), Vector2(314, 334), Vector2(310, 392), Vector2(284, 400), Vector2(288, 452), Vector2(320, 462), Vector2(316, 520), Vector2(288, 528), Vector2(292, 584), Vector2(318, 594), Vector2(312, 660)],
	[Vector2(284, 326), Vector2(238, 336), Vector2(232, 372), Vector2(190, 380)], [Vector2(288, 528), Vector2(240, 520), Vector2(228, 484), Vector2(186, 476)],
	[Vector2(196, 268), Vector2(190, 318), Vector2(168, 326), Vector2(172, 382), Vector2(196, 392), Vector2(190, 452), Vector2(166, 462), Vector2(172, 520), Vector2(194, 530)]]
const HOLES := [[Vector2(1408, 255), "3"], [Vector2(1430, 374), "4"], [Vector2(1404, 609), "5"]]
const MAST := Vector2(262, 172)

static var _way := PackedVector2Array()

var bare := true                 ## what stood on it before Rook had it (for the picture), or only what he has drawn
var drawn := 0.0:                ## how much of his line is there, 0 to 1
	set(v):
		if v != drawn:
			drawn = v
			queue_redraw()
var here := -1.0:                ## where he is along it, or less than 0: no mark
	set(v):
		if v != here:
			here = v
			queue_redraw()


func _init() -> void:
	kind = "map"


## The mine, point by point, all as far apart.
static func way() -> PackedVector2Array:
	if _way.is_empty():
		var c := Curve2D.new()
		c.bake_interval = 2.0
		for i in MINE.size():
			var d: Vector2 = (MINE[mini(i + 1, MINE.size() - 1)] - MINE[maxi(i - 1, 0)]) * 0.11
			c.add_point(MINE[i], -d, d)
		for i in 321:
			_way.append(c.sample_baked(c.get_baked_length() * i / 320.0, true))
	return _way


static func long() -> float:
	var d := 0.0
	for i in 320:
		d += way()[i].distance_to(way()[i + 1])
	return d


static func at(k: float) -> Vector2:
	var u := clampf(k, 0.0, 1.0) * 320.0
	var i := mini(int(u), 319)
	return way()[i].lerp(way()[i + 1], u - i)


## Where the point of his pencil is, once he has drawn so much of it: he keeps
## near the old line, never quite on it.
static func point(k: float) -> Vector2:
	var side := (at(k + 0.01) - at(k - 0.01)).normalized().orthogonal()
	return at(k) + side * (4.5 * sin(k * 23.0) + 2.6 * sin(k * 57.0 + 1.0) + 1.5)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (size.x / SIZE.x))
	if not bare:
		_his_line()
		return
	_frame()
	_ground()
	_holes_of_shells()
	_mine_shut()
	for l: Array in OURS:
		_dug(l, 4.0)
	for l: Array in BEHIND:
		_dug(l, 3.6)
	_dug(TRENCH, 4.8)
	_command()
	_ladders()
	for e: Array in HOLES:
		var p: Vector2 = e[0]
		var ring := []
		for i in 15:
			ring.append(p + Vector2.from_angle(i * TAU / 13.0) * (12.0 + 1.6 * sin(i * 2.3)))
		_pen(ring, 3.2, INK)
		for i in 5:
			var a := 0.5 + i * 0.52
			_pen([p + Vector2.from_angle(a) * 15.0, p + Vector2.from_angle(a) * 21.0], 1.8, INK)
		_letters(e[1], "engineer", p + Vector2(24, 12), 24.0, INK)
	_words_on_it()


func _pen(pts: Array, w: float, col: Color, wobble := 0.0) -> void:
	var p := PackedVector2Array()
	var hard := PackedFloat32Array()
	for i in pts.size():
		var v: Vector2 = pts[i]
		p.append(v + Vector2(sin(v.y * 0.21 + i), sin(v.x * 0.17 + i * 1.7)) * wobble)
		hard.append(0.92 + 0.14 * sin(v.x * 0.05 + v.y * 0.07))
	stroke(p, hard, w, col)


func _letters(text: String, who: String, where: Vector2, tall: float, col: Color, tilt := 0.0, heavy := 1.0) -> void:
	for s: Array in write(text, who, where, tall, tilt):
		stroke(s[0], s[1], float(HANDS[who].line) * tall * heavy, col)


func _words_on_it() -> void:
	_letters("Command", "engineer", Vector2(70, 146), 32.0, INK)
	_letters("Ridge", "engineer", Vector2(1226, 86), 32.0, INK)
	_letters("Old mine. Closed.", "engineer", Vector2(424, 268), 34.0, INK, -1.5)
	_letters("First light", "block", Vector2(1212, 852), 46.0, RED, -3.0, 0.72)


## The edge of the sheet: two lines, a tick at every square, and which way is north.
func _frame() -> void:
	draw_rect(Rect2(28, 28, 1544, 844), Color(INK, 0.85), false, 3.0)
	draw_rect(Rect2(38, 38, 1524, 824), Color(INK, 0.6), false, 1.4)
	for i in range(1, 12):
		_line(Vector2(38 + i * 127.0, 38), Vector2(38 + i * 127.0, 862), Color(BROWN, 0.22), 1.3)
		_line(Vector2(38 + i * 127.0, 28), Vector2(38 + i * 127.0, 48), Color(INK, 0.8), 2.0)
	for i in range(1, 7):
		_line(Vector2(38, 38 + i * 118.0), Vector2(1562, 38 + i * 118.0), Color(BROWN, 0.22), 1.3)
		_line(Vector2(28, 38 + i * 118.0), Vector2(48, 38 + i * 118.0), Color(INK, 0.8), 2.0)
	var n := Vector2(92, 790)
	_pen([n + Vector2(0, 42), n + Vector2(0, -44)], 3.0, INK)
	_pen([n + Vector2(-13, -20), n + Vector2(0, -46), n + Vector2(13, -20)], 3.0, INK)
	_pen([n + Vector2(-15, 14), n + Vector2(15, 14)], 2.4, INK)
	_letters("N", "engineer", n + Vector2(-9, -56), 26.0, INK)
	# (how far a hundred paces are, in black and white)
	for i in 5:
		var r := Rect2(150 + i * 44, 822, 44, 9)
		draw_rect(r, Color(INK, 0.9), i % 2 == 0, -1.0 if i % 2 == 0 else 1.6)


## How far out a hill reaches that way: the same bulges on every line of it, so that none crosses the next.
static func _bulge(a: float, k: float, called: float) -> float:
	return 1.0 + 0.13 * sin(a * 2.0 + called) + 0.09 * sin(a * 3.0 + called * 2.3) + (0.05 + 0.02 * k) * sin(a * 7.0 + called * 5.0) + 0.018 * sin(a * 17.0 + called)


func _hill(mid: Vector2, far: Vector2, rings: int, called: float, tilt := 0.0, combed := true) -> void:
	for l in rings:
		var k := 1.0 - l / float(rings) * 0.86
		var p := []
		for i in 91:
			var a := i * TAU / 90.0
			var r := Vector2(cos(a) * far.x, sin(a) * far.y) * k * _bulge(a, 1.0 - k, called)
			p.append(mid + r.rotated(tilt) + Vector2(l * far.x * 0.045, 0))
		_pen(p, 2.6 if l % 3 == 0 else 1.7, Color(BROWN, 0.88))
		if not combed or l == rings - 1:
			continue
		# (short strokes the way the water runs, closer where it is steep)
		var n := int(46 * k * maxf(far.y, far.x) / 260.0) + 10
		for i in n:
			var a := (i + 0.5 * (l % 2)) * TAU / n + 0.10 * sin(i * 3.7)
			var to := Vector2(cos(a) * far.x, sin(a) * far.y) * k * _bulge(a, 1.0 - k, called)
			var from := to * (1.0 - 0.105 / k)
			_pen([mid + from.rotated(tilt) + Vector2(l * far.x * 0.045, 0), mid + to.rotated(tilt) + Vector2(l * far.x * 0.045, 0)], 1.3, Color(BROWN, 0.62))


## The ridge: one long back that bends, its lines close together on the side to
## the west, where it is steep.
func _ridge() -> void:
	for l in 6:
		var k := 1.0 - l / 6.0
		var tall := 352.0 * (0.50 + 0.50 * k)
		var round_ := []
		for i in 121:
			var a := i * TAU / 120.0
			round_.append(_slope(a, k, tall))
		_pen(round_, 2.8 if l % 3 == 0 else 1.8, Color(BROWN, 0.9))
		if l == 5:
			continue
		var n := int(108 * tall / 352.0)
		for i in n:
			var a := (i + 0.5 * (l % 2)) * TAU / n + 0.012 * sin(i * 3.7)
			# (more of them on the long sides than round the ends)
			a += 0.42 * sin(a * 2.0)
			var from := _slope(a, k - 0.105, tall - 18.0)
			_pen([from, _slope(a, k, tall)], 1.35, Color(BROWN, 0.66))


static func _slope(a: float, k: float, tall: float) -> Vector2:
	var y := sin(a) * tall
	var out := cos(a)
	var wide := 78.0 if out < 0.0 else 104.0
	wide *= 1.0 + 0.20 * sin(y * 0.0135 + 0.8) + 0.10 * sin(y * 0.037 + 2.0 + k) + 0.035 * sin(y * 0.11 + k * 3.0)
	# (it runs out in a point, not in a round end)
	return Vector2(1282.0 + 22.0 * sin(y * 0.0085 + 0.6) + signf(out) * pow(absf(out), 1.25) * wide * k, 446.0 + y + 9.0 * sin(out * 3.0 + k * 2.0))


func _ground() -> void:
	_ridge()
	_hill(Vector2(624, 792), Vector2(148, 54), 3, 3.1, -0.06)
	_hill(Vector2(880, 172), Vector2(62, 96), 4, 5.2, 0.35)
	_hill(Vector2(560, 132), Vector2(128, 56), 3, 0.6, 0.10)
	_hill(Vector2(116, 640), Vector2(56, 96), 3, 2.2, 0.1)
	# standing water
	for e: Array in [[Vector2(872, 760), 52.0], [Vector2(430, 800), 44.0], [Vector2(636, 470), 40.0], [Vector2(1500, 780), 46.0], [Vector2(1512, 330), 38.0]]:
		var m: Vector2 = e[0]
		for i in 5:
			var y := (i - 2) * 11.0
			var w: float = float(e[1]) * (1.0 - absf(i - 2) * 0.24)
			var p := []
			for j in 13:
				p.append(m + Vector2(lerpf(-w, w, j / 12.0) + (i % 2) * 7.0, y + 2.2 * sin(j * 1.3 + i)))
			_pen(p, 1.9, Color(WATER, 0.80))


static func _on_mine(p: Vector2) -> bool:
	for i in range(0, 321, 8):
		if way()[i].distance_to(p) < 24.0:
			return true
	return false


func _holes_of_shells() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in 74:
		var p := Vector2(rng.randf_range(360, 1560), rng.randf_range(70, 842))
		var r := rng.randf_range(4.0, 11.0)
		if p.x > 1160 and p.x < 1470 or absf(p.x - 1010) < 48.0 or Rect2(410, 210, 300, 80).has_point(p) or Rect2(1190, 780, 330, 80).has_point(p) or _on_mine(p):
			continue
		var p0 := []
		for j in 9:
			p0.append(p + Vector2.from_angle(j * TAU / 9.5 + i) * r * (1.0 + 0.12 * sin(j * 2.0 + i)))
		_pen(p0, 1.6, Color(INK, 0.58))
		_pen([p + Vector2(-r * 0.4, r * 0.25), p + Vector2(r * 0.45, r * 0.35)], 1.3, Color(INK, 0.45))


## A trench: a heavy line that turns, with the teeth of its front along it.
func _dug(l: Array, w: float) -> void:
	_pen(l, w, INK, 1.4)
	for i in l.size() - 1:
		var a: Vector2 = l[i]
		var b: Vector2 = l[i + 1]
		var side := (b - a).normalized().orthogonal()
		if side.x < 0.0:
			side = -side
		var n := int(a.distance_to(b) / 11.0)
		for j in range(1, n):
			var p := a.lerp(b, j / float(n))
			_pen([p, p + side * 7.0], 1.7, INK)


## The old gallery: two thin lines, dashed, and somebody's strokes through it.
func _mine_shut() -> void:
	var col := Color(INK, 0.72)
	for i in range(0, 316, 7):
		for s: float in [-4.6, 4.6]:
			var p := []
			for j in 5:
				var k := (i + j) / 320.0
				var side := (at(k + 0.004) - at(k - 0.004)).normalized().orthogonal()
				p.append(at(k) + side * s)
			_pen(p, 1.9, col)
	for k: float in [0.0, 1.0]:
		var side := (at(minf(k + 0.01, 1.0)) - at(maxf(k - 0.01, 0.0))).normalized().orthogonal()
		_pen([at(k) - side * 11.0, at(k) + side * 11.0], 3.4, INK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 11:
		var p := at((i + 0.55) / 11.4)
		var a := rng.randf_range(0.5, 1.0)
		var r := rng.randf_range(15.0, 21.0)
		_pen([p + Vector2.from_angle(a) * -r, p + Vector2.from_angle(a + 0.05) * r], 3.0, INK)
		_pen([p + Vector2.from_angle(a + PI * 0.5) * -r, p + Vector2.from_angle(a + PI * 0.53) * r], 3.0, INK)


## Dugouts, and the mast with its lamp.
func _command() -> void:
	for r: Rect2 in [Rect2(116, 356, 40, 30), Rect2(112, 474, 44, 32), Rect2(218, 414, 34, 34), Rect2(330, 246, 26, 24)]:
		_pen([r.position, r.position + Vector2(r.size.x, 1), r.end, r.position + Vector2(1, r.size.y), r.position + Vector2(0, -2)], 3.0, INK)
		for i in 4:
			var x := r.position.x + (i + 0.6) * r.size.x / 4.4
			_pen([Vector2(x, r.end.y - 2), Vector2(minf(x + 9.0, r.end.x), r.position.y + 3)], 1.4, INK)
	var m := MAST
	_pen([m, m + Vector2(0, -62)], 3.4, INK)
	_pen([m + Vector2(-17, 2), m + Vector2(0, -34), m + Vector2(17, 2)], 2.0, INK)
	_pen([m + Vector2(-22, 3), m + Vector2(22, 3)], 2.6, INK)
	draw_circle(m + Vector2(0, -68), 6.6, INK)
	for i in 8:
		var a := i * TAU / 8.0
		_pen([m + Vector2(0, -68) + Vector2.from_angle(a) * 12.0, m + Vector2(0, -68) + Vector2.from_angle(a) * 20.0], 2.0, INK)


## Twelve ladders, and from each an arrow over the ridge.
func _ladders() -> void:
	for i in 12:
		var y := 108.0 + i * 59.0
		var x := 1024.0
		for j in TRENCH.size() - 1:
			if y >= TRENCH[j].y and y < TRENCH[j + 1].y:
				x = lerpf(TRENCH[j].x, TRENCH[j + 1].x, (y - TRENCH[j].y) / (TRENCH[j + 1].y - TRENCH[j].y))
		var from := Vector2(x + 14.0, y)
		for s: float in [-4.0, 4.0]:
			_pen([Vector2(x - 6.0, y + s), Vector2(x + 16.0, y + s)], 1.8, INK)
		for j in 3:
			_pen([Vector2(x - 2.0 + j * 7.0, y - 4.0), Vector2(x - 2.0 + j * 7.0, y + 4.0)], 1.5, INK)
		var to := Vector2(1486.0 + 12.0 * sin(i * 2.1), y + 7.0 * sin(i * 1.3 + 0.7))
		var p := []
		for j in 25:
			var k := j / 24.0
			p.append(from.lerp(to, k) + Vector2(0, sin(k * PI) * 5.0 * sin(i * 1.9) + 0.9 * sin(k * 31.0 + i)))
		_pen(p, 4.0, Color(RED, 0.92))
		_pen([to + Vector2(-24, -11), to + Vector2(1, 0), to + Vector2(-22, 12)], 4.0, Color(RED, 0.92))


# ================================================================ Rook's own

## His pencil along the old line: soft lead, pressed hard where he slows down.
func _his_line() -> void:
	if drawn > 0.0:
		var last := int(drawn * 320.0)
		var before := point(0.0)
		for i in range(1, last + 1):
			var p := point(i / 320.0)
			_lead(before, p, i)
			before = p
		_lead(before, point(drawn), last + 1)
	if here >= 0.0 and drawn >= 1.0:
		var m := at(here)
		var ring := []
		for i in 24:
			ring.append(m + Vector2.from_angle(i * TAU / 21.0 - 0.6) * Vector2(17.0, 15.0) * (1.0 + 0.004 * i))
		for i in 23:
			_lead(ring[i], ring[i + 1], i * 3)
		draw_circle(m, 4.6, Color(LEAD, 0.92))


func _lead(a: Vector2, b: Vector2, i: int) -> void:
	if a.distance_to(b) < 0.01:
		return
	# (his point wanders, and the paper's grain breaks what it leaves)
	var grain := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
	var off := Vector2(1.3 * sin(i * 0.23) + 0.8 * sin(i * 0.61), 1.2 * cos(i * 0.19))
	draw_line(a, b, Color(LEAD, 0.14), 7.4, true)
	draw_line(a, b, Color(LEAD, 0.34 + 0.14 * sin(i * 0.11) + 0.26 * grain), 3.9, true)
	draw_line(a + off, b + off, Color(LEAD, 0.22 + 0.34 * fposmod(grain * 7.0, 1.0)), 2.2, true)
