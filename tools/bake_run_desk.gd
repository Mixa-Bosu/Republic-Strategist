extends Node
## The captain's map and the sergeant's report as they lie in the command room
## (RunDesk), drawn once and kept as pictures: assets/models/run_desk_map.jpg
## and run_desk_report.jpg. It needs a screen:
##
##   xvfb-run godot --path . --rendering-driver opengl3 res://tools/bake_run_desk.tscn

const MANY := 2                  # drawn so many times as large, then made smaller

const INK := Color(0.13, 0.14, 0.18)
const BROWN := Color(0.40, 0.29, 0.18)
const WATER := Color(0.26, 0.38, 0.44)
const LEAD := Color(0.16, 0.16, 0.18)
const RED := Color(0.62, 0.17, 0.12)


func _ready() -> void:
	for e: Array in [["map", Chart.new(), Vector2i(1600, 900)], ["report", Wet.new(), Vector2i(600, 830)]]:
		var v := SubViewport.new()
		v.size = (e[2] as Vector2i) * MANY
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		v.msaa_2d = Viewport.MSAA_4X
		var c := e[1] as Control
		c.size = v.size
		v.add_child(c)
		add_child(v)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize((e[2] as Vector2i).x, (e[2] as Vector2i).y, Image.INTERPOLATE_LANCZOS)
		if e[0] == "report":
			_wetted(img)
		img.save_jpg("res://assets/models/run_desk_%s.jpg" % e[0], 0.92)
		v.queue_free()
	get_tree().quit()


## Water has been through it: the ink has gone down the page in places, and
## into the paper all round.
func _wetted(img: Image) -> void:
	var soft := img.duplicate() as Image
	soft.resize(img.get_width() / 10, img.get_height() / 10, Image.INTERPOLATE_LANCZOS)
	soft.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_CUBIC)
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.011
	n.fractal_octaves = 3
	var was := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			# worst across the middle, where it was folded, and down the right side
			var fold := exp(-pow((y - 440.0) / 70.0, 2.0)) * 0.55 + exp(-pow((x - 300.0) / 34.0, 2.0)) * 0.2
			var k := clampf(smoothstep(-0.12, 0.42, n.get_noise_2d(x, y)) + fold + 0.35 * smoothstep(300.0, 600.0, x) * smoothstep(300.0, 460.0, y) * (1.0 - smoothstep(470.0, 505.0, y)), 0.0, 1.0)
			var up := int(k * 26.0 * (0.6 + 0.4 * n.get_noise_2d(x * 5.0, 7.0)))
			var c := was.get_pixel(x, y)
			for i in 6:
				var o := was.get_pixel(x, maxi(0, y - up * (i + 1) / 6))
				c = Color(minf(c.r, lerpf(c.r, o.r, 0.55 - i * 0.07)), minf(c.g, lerpf(c.g, o.g, 0.55 - i * 0.07)), minf(c.b, lerpf(c.b, o.b, 0.50 - i * 0.07)))
			var s := soft.get_pixel(x, y)
			# (one answer nobody can read any more: a drop has stood on it)
			var drop := 1.0 - smoothstep(0.75, 1.1, Vector2((x - 432.0) / 96.0, (y - 476.0) / 44.0).length() + 0.25 * n.get_noise_2d(x * 2.0, y * 2.0))
			c = c.lerp(s, maxf(k * 0.78, drop))
			if drop > 0.0:
				var ink := exp(-pow((y - 478.0) / 21.0, 2.0)) * exp(-pow((x - 430.0) / 62.0, 4.0)) * (0.30 + 0.5 * n.get_noise_2d(x * 1.6, y * 3.0))
				c = c.lerp(Color(0.33, 0.36, 0.44), clampf(ink, 0.0, 1.0) * drop)
			var ring := exp(-pow((n.get_noise_2d(x * 0.42 + 300.0, y * 0.42) - 0.16) * 34.0, 2.0)) * 0.055
			img.set_pixel(x, y, Color(c.r - ring * 0.9, c.g - ring, c.b - ring * 1.1))


class Sheet extends Control:
	var ground := Rect2(80, 60, 1200, 700)
	var rng := RandomNumberGenerator.new()
	var wide := 1600.0

	func laid(size_: Vector2, col: Color) -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (size.x / size_.x))
		draw_rect(Rect2(Vector2.ZERO, size_), col)
		draw_texture_rect_region(load(VetKit.GRIME), Rect2(Vector2.ZERO, size_), ground, Color(0.62, 0.52, 0.36, 0.30))

	func pen(pts: Array, w: float, col: Color) -> void:
		draw_polyline(PackedVector2Array(pts), col, w, true)

	## The same as somebody draws it: no line of his is quite straight.
	func drawn(pts: Array, w: float, col: Color, shaky := 1.6) -> void:
		var c := Curve2D.new()
		for i in pts.size():
			var d: Vector2 = ((pts[mini(i + 1, pts.size() - 1)] as Vector2) - (pts[maxi(i - 1, 0)] as Vector2)) * 0.18
			c.add_point(pts[i], -d, d)
		var out := []
		var n := maxi(3, int(c.get_baked_length() / 7.0))
		for i in n + 1:
			var p := c.sample_baked(c.get_baked_length() * i / n)
			out.append(p + Vector2(sin(p.y * 0.13 + p.x * 0.05), sin(p.x * 0.11 + 1.0)) * shaky)
		pen(out, w, col)

	func hand(text: String, at: Vector2, tall: float, col: Color, w := 0.075, wild := 0.05) -> void:
		for s: PackedVector2Array in RidgePage.line(text, at, tall, wild):
			draw_polyline(s, col, maxf(tall * w, 1.6), true)

	func arrow(pts: Array, w: float, col: Color, head := 20.0) -> void:
		drawn(pts, w, col)
		var b: Vector2 = pts[-1]
		var way := (b - (pts[-2] as Vector2)).normalized()
		drawn([b - way.rotated(0.45) * head, b, b - way.rotated(-0.45) * head], w, col, 0.6)


class Chart extends Sheet:
	const COMMAND := [[Vector2(300, 196), Vector2(306, 262), Vector2(280, 270), Vector2(284, 326), Vector2(314, 334), Vector2(310, 392), Vector2(284, 400), Vector2(288, 452), Vector2(320, 462), Vector2(316, 520), Vector2(288, 528), Vector2(292, 584), Vector2(318, 594), Vector2(312, 660)],
		[Vector2(284, 326), Vector2(238, 336), Vector2(232, 372), Vector2(190, 380)], [Vector2(288, 528), Vector2(240, 520), Vector2(228, 484), Vector2(186, 476)]]
	const TRENCH := [Vector2(1012, 74), Vector2(1018, 120), Vector2(990, 128), Vector2(996, 176), Vector2(1030, 184), Vector2(1026, 236), Vector2(994, 246), Vector2(998, 300), Vector2(1034, 306), Vector2(1030, 362), Vector2(1000, 370), Vector2(1002, 424),
		Vector2(1036, 432), Vector2(1034, 488), Vector2(1004, 496), Vector2(1002, 548), Vector2(1036, 558), Vector2(1030, 612), Vector2(998, 620), Vector2(1002, 672), Vector2(1032, 682), Vector2(1026, 736), Vector2(996, 744), Vector2(1002, 794), Vector2(1020, 832)]
	const MINE := [Vector2(902, 516), Vector2(868, 604), Vector2(796, 662), Vector2(732, 628), Vector2(724, 540), Vector2(748, 446), Vector2(712, 354), Vector2(632, 318), Vector2(560, 352), Vector2(536, 436), Vector2(560, 528),
		Vector2(536, 616), Vector2(468, 656), Vector2(404, 624), Vector2(376, 548), Vector2(342, 486)]

	func _draw() -> void:
		rng.seed = 12
		laid(Vector2(1600, 900), Color("d6cdb4"))
		_grid()
		for e: Array in [[Vector2(1290, 452), Vector2(108, 372), 7, 1.4], [Vector2(640, 806), Vector2(150, 62), 3, 3.1], [Vector2(858, 176), Vector2(78, 104), 4, 5.2], [Vector2(452, 128), Vector2(116, 56), 3, 0.6], [Vector2(116, 640), Vector2(54, 96), 3, 2.2]]:
			_hill(e[0], e[1], e[2], e[3])
		_mire()
		for i in 64:
			var p := Vector2(rng.randf_range(380, 1540), rng.randf_range(80, 830))
			var r := rng.randf_range(4.0, 11.0)
			var ring := []
			for k in 13:
				ring.append(p + Vector2.from_angle(k * TAU / 12.0) * r * (1.0 + 0.16 * sin(k * 2.7 + i)))
			pen(ring, 1.6, Color(INK, 0.55))
		_mine()
		for l: Array in COMMAND:
			_dug(l, 4.0)
		_dug(TRENCH, 4.8)
		for e: Array in [[Vector2(1416, 246), "3"], [Vector2(1438, 446), "4"], [Vector2(1408, 650), "5"]]:
			var ring := []
			for k in 15:
				ring.append((e[0] as Vector2) + Vector2.from_angle(k * TAU / 13.0) * (12.0 + 1.4 * sin(k * 2.3)))
			pen(ring, 3.2, INK)
			hand(e[1], (e[0] as Vector2) + Vector2(24, 11), 24.0, INK)
		hand("Command", Vector2(70, 150), 33.0, INK)
		hand("Ridge", Vector2(1226, 118), 34.0, INK)
		hand("Old mine. Closed.", Vector2(586, 262), 28.0, INK)
		_pencil()
		_folds(Vector2(1600, 900))

	func _grid() -> void:
		draw_rect(Rect2(28, 28, 1544, 844), Color(INK, 0.85), false, 3.0)
		draw_rect(Rect2(38, 38, 1524, 824), Color(INK, 0.6), false, 1.4)
		for i in range(1, 12):
			draw_line(Vector2(38 + i * 127.0, 38), Vector2(38 + i * 127.0, 862), Color(BROWN, 0.24), 1.3, true)
		for i in range(1, 7):
			draw_line(Vector2(38, 38 + i * 118.0), Vector2(1562, 38 + i * 118.0), Color(BROWN, 0.24), 1.3, true)
		var n := Vector2(92, 790)
		pen([n + Vector2(0, 42), n + Vector2(0, -44)], 3.0, INK)
		pen([n + Vector2(-13, -20), n + Vector2(0, -46), n + Vector2(13, -20)], 3.0, INK)
		hand("N", n + Vector2(-9, -56), 26.0, INK)
		for i in 5:
			draw_rect(Rect2(150 + i * 44, 822, 44, 9), Color(INK, 0.9), i % 2 == 0, -1.0 if i % 2 == 0 else 1.6)

	func _hill(mid: Vector2, far: Vector2, rings: int, called: float) -> void:
		for l in rings:
			var k := 1.0 - l / float(rings) * 0.86
			var p := []
			for i in 91:
				var a := i * TAU / 90.0
				var bulge := 1.0 + 0.12 * sin(a * 2.0 + called) + 0.08 * sin(a * 3.0 + called * 2.3) + 0.05 * sin(a * 7.0 + called * 5.0)
				p.append(mid + Vector2(cos(a) * far.x, sin(a) * far.y) * k * bulge + Vector2(l * far.x * 0.05, 0))
			pen(p, 2.6 if l % 3 == 0 else 1.6, Color(BROWN, 0.85))

	func _mire() -> void:
		for e: Array in [[Vector2(872, 760), 52.0], [Vector2(430, 800), 44.0], [Vector2(636, 470), 40.0], [Vector2(1500, 780), 46.0], [Vector2(1512, 330), 38.0]]:
			for i in 5:
				var w := float(e[1]) * (1.0 - absf(i - 2) * 0.24)
				var at := (e[0] as Vector2) + Vector2((i % 2) * 7.0, (i - 2) * 11.0)
				drawn([at - Vector2(w, 0), at, at + Vector2(w, 0)], 1.9, Color(WATER, 0.8), 2.0)

	## Two dotted walls, and a bar across it at both ends: closed.
	func _mine() -> void:
		var c := Curve2D.new()
		for i in MINE.size():
			var d: Vector2 = ((MINE[mini(i + 1, MINE.size() - 1)] as Vector2) - (MINE[maxi(i - 1, 0)] as Vector2)) * 0.17
			c.add_point(MINE[i], -d, d)
		var long := c.get_baked_length()
		var s := 0.0
		while s < long - 12.0:
			var a := c.sample_baked(s, true)
			var b := c.sample_baked(s + 11.0, true)
			var o := (b - a).normalized().orthogonal() * 7.0
			for k: float in [-1.0, 1.0]:
				pen([a + o * k, b + o * k], 2.2, Color(INK, 0.8))
			s += 18.0
		for e: float in [3.0, long - 3.0]:
			var a := c.sample_baked(e)
			var o := (c.sample_baked(minf(e + 4.0, long)) - c.sample_baked(maxf(e - 4.0, 0.0))).normalized().orthogonal() * 15.0
			pen([a - o, a + o], 5.0, RED)

	func _dug(pts: Array, w: float) -> void:
		drawn(pts, w, INK, 1.0)
		# (short strokes on the side of it one fires from)
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if absf(b.y - a.y) < absf(b.x - a.x):
				continue
			for k in 3:
				var p := a.lerp(b, (k + 0.5) / 3.0)
				pen([p, p + Vector2(11, 0)], w * 0.5, INK)

	## What he has drawn on it since: where the droids go, his three runners, and
	## what he wants of the trench behind the ridge.
	func _pencil() -> void:
		for x: float in [404.0, 470.0, 548.0]:
			arrow([Vector2(x + 60, 96), Vector2(x + 34, 300), Vector2(x + 12, 560), Vector2(x - 20, 820)], 5.0, Color(RED, 0.72), 28.0)
		for e: Array in [[Vector2(330, 250), Vector2(640, 214), Vector2(966, 208)], [Vector2(334, 430), Vector2(660, 402), Vector2(972, 400)], [Vector2(330, 610), Vector2(640, 596), Vector2(970, 588)]]:
			for k in 2:
				arrow([(e[0] as Vector2) + Vector2(0, k * 1.5), e[1], e[2]], 2.4, Color(LEAD, 0.75), 15.0)
		for y: float in [150.0, 330.0, 520.0, 700.0]:
			for k in 2:
				arrow([Vector2(1046, y), Vector2(1084, y + 26 + k), Vector2(1052, y + 62), Vector2(900, y + 66 + k * 2), Vector2(770, y + 62)], 4.2, Color(LEAD, 0.8), 24.0)
		arrow([Vector2(214, 428), Vector2(290, 430), Vector2(380, 434)], 4.6, Color(LEAD, 0.8), 24.0)
		var ring := []
		for k in 40:
			ring.append(Vector2(1014, 452) + Vector2(cos(k * 0.17), sin(k * 0.17)) * Vector2(66 + k * 0.2, 404 - k * 0.3))
		drawn(ring, 3.4, Color(LEAD, 0.7), 2.5)

	func _folds(all: Vector2) -> void:
		for i in range(1, 4):
			_crease(Vector2(all.x * i / 4.0, 0), Vector2(all.x * i / 4.0, all.y))
		_crease(Vector2(0, all.y * 0.5), Vector2(all.x, all.y * 0.5))
		# where a mug stood, twice
		for e: Array in [[Vector2(1190, 742), 46.0, 0.24], [Vector2(214, 716), 45.0, 0.17]]:
			for k in 3:
				draw_arc(e[0], float(e[1]) - k * 1.6, 0.4 + k * 0.3, TAU + 0.1 - k * 0.7, 60, Color(0.36, 0.22, 0.10, float(e[2])), 3.4, true)
		for i in 26:
			var p := Vector2(rng.randf_range(0, all.x), all.y if i % 2 == 0 else 0.0)
			draw_circle(p, rng.randf_range(20, 70), Color(0.30, 0.22, 0.12, 0.045), true, -1.0, true)

	func _crease(a: Vector2, b: Vector2) -> void:
		var o := (b - a).normalized().orthogonal()
		draw_line(a, b, Color(1, 0.98, 0.9, 0.5), 2.4, true)
		draw_line(a + o * 2.5, b + o * 2.5, Color(0.22, 0.16, 0.1, 0.35), 2.0, true)
		draw_line(a + o * 9.0, b + o * 9.0, Color(0.22, 0.16, 0.1, 0.08), 14.0, true)


## The report from the ridge in the sergeant's hand, on a page of his pad.
class Wet extends Sheet:
	func _draw() -> void:
		ground = Rect2(170, 60, 520, 720)
		laid(Vector2(600, 830), Color("c9c0a4"))
		var blue := Color(0.14, 0.17, 0.30)
		for i in 13:
			draw_line(Vector2(0, 118 + i * 54), Vector2(600, 118 + i * 54), Color(0.25, 0.35, 0.45, 0.28), 1.6, true)
		hand("REPORT", Vector2(60, 92), 40.0, blue, 0.085)
		hand("The ridge. Fourth night.", Vector2(60, 160), 25.0, blue, 0.085)
		for i in RidgePage.ROWS.size():
			var y := 268.0 + i * 108.0
			hand(RidgePage.ROWS[i][0], Vector2(60, y), 27.0, blue, 0.085)
			hand(RidgePage.ROWS[i][1], Vector2(372, y), 29.0, blue, 0.09, 0.08)
		var name_ := []
		for i in 40:
			name_.append(Vector2(380 + i * 3.2, 716 + sin(i * 0.9) * (15.0 - i * 0.26)))
		hand("Sgt.", Vector2(300, 722), 30.0, blue, 0.085, 0.1)
		pen(name_, 2.6, blue)
		for e: Array in [[Vector2(300, 0), Vector2(300, 830)], [Vector2(0, 415), Vector2(600, 415)]]:
			var o := ((e[1] as Vector2) - (e[0] as Vector2)).normalized().orthogonal()
			draw_line(e[0], e[1], Color(0.30, 0.25, 0.16, 0.5), 3.0, true)
			draw_line((e[0] as Vector2) + o * 6.0, (e[1] as Vector2) + o * 6.0, Color(1, 1, 0.92, 0.35), 3.0, true)
