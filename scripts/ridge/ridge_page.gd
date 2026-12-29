class_name RidgePage
extends Control
## A page of paper out of Lieutenant Rook's story, drawn: Vale's copy of the
## report from the ridge, what Private Rook wrote to them about it, and the five
## numbers Vale found. The pictures in assets/models/ridge_page_*.jpg are these
## same pages, taken once (ztest/ridge_bake.gd): change one and they want
## taking again.
##
##   RidgePage.tex("report")            the picture
##   RidgePage.crosses(2)               what Vale writes on it in the end, as strokes

const SIZE := Vector2(600, 830)
const PICTURE := "res://assets/models/ridge_page_%s.jpg"
const KINDS := ["report", "fix_a", "fix_b", "numbers"]
const PAPER := Color("ddd8c8")
const INK := Color("23252b")
const RED := Color("a33425")
const PEN := Color("1d2350")
## On the report: [what, how it was]. Vale has underlined the third.
const ROWS := [["Listening holes", "3"], ["Men in them", "6"], ["When attacked", "Asleep"], ["Alarm raised by", "Pte. Rook"], ["Men lost", "5"]]
const ROW_AT := Vector2(56, 330)
const ROW_STEP := 62.0
const ANSWER := 276.0                 # how far across the second column is
const NUMBERS := [["Mutter", "CT-5504"], ["Dibs", "CT-5506"], ["Bump", "CT-3817"], ["Snag", "CT-3829"], ["Lobe", "CT-1140"]]

var kind := "report"


static func tex(which: String) -> Texture2D:
	var path := PICTURE % which
	return load(path) if ResourceLoader.exists(path) else null


## A line through "Asleep" (row 2) or "Pte. Rook" (row 3), and what goes there:
## [PackedVector2Array, ...].
static func crosses(row: int) -> Array:
	var at := ROW_AT + Vector2(ANSWER, ROW_STEP * row)
	var far := 14.0 * String(ROWS[row][1]).length()
	var out := [PackedVector2Array([at + Vector2(-8, -7), at + Vector2(far * 0.5, -10), at + Vector2(far + 6, -12)])]
	out.append_array(line("On watch" if row == 2 else "Mutter", at + Vector2(far + 24, -3), 24.0, 0.03))
	return out


## Words in somebody's hand, a capital `tall`.
static func line(text: String, at: Vector2, tall: float, wild := 0.06) -> Array:
	var out := []
	for s: PackedVector2Array in BookPages.hand(text, wild).strokes:
		var p := PackedVector2Array()
		for v in s:
			p.append(at + v * tall)
		out.append(p)
	return out


func _draw() -> void:
	var k := size.x / SIZE.x
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	var all := Rect2(Vector2.ZERO, SIZE)
	draw_rect(all, PAPER)
	draw_texture_rect_region(load(VetKit.GRIME), all, Rect2(80 + 90 * KINDS.find(kind), 60, 520, 720), Color(0.72, 0.64, 0.48, 0.20))
	var dark := Color(0.30, 0.22, 0.12, 0.26)
	for e in [[0.0, 26.0], [SIZE.x, SIZE.x - 26.0]]:
		draw_polygon([Vector2(e[0], 0), Vector2(e[1], 0), Vector2(e[1], SIZE.y), Vector2(e[0], SIZE.y)], [dark, Color(dark, 0), Color(dark, 0), dark])
	var mono: Font = BookPages._font("ShareTechMono")
	var big: Font = BookPages._font("Oswald")
	match kind:
		"numbers":
			for i in NUMBERS.size():
				var y := 190.0 + i * 112.0
				_hand(NUMBERS[i][0], Vector2(74, y), 40.0, 0.02, PEN)
				_hand(NUMBERS[i][1], Vector2(318, y), 34.0, 0.02, PEN)
			return
		"report":
			draw_string(big, Vector2(56, 118), "REPORT", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, INK)
			draw_string(mono, Vector2(56, 168), "Mimban. The ridge. Fourth night.", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, INK)
			draw_line(Vector2(56, 196), Vector2(544, 196), INK, 2.0)
			draw_string(big, Vector2(56, 262), "Listening holes", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
			for i in ROWS.size():
				var at := ROW_AT + Vector2(0, ROW_STEP * i)
				draw_string(mono, at, ROWS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
				draw_string(mono, at + Vector2(ANSWER, 0), ROWS[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK)
				draw_line(at + Vector2(0, 18), at + Vector2(488, 18), Color(INK, 0.3), 1.2)
			# (his ruler, his red pen)
			var u := ROW_AT + Vector2(ANSWER, ROW_STEP * 2.0 + 8.0)
			draw_line(u + Vector2(-4, 0), u + Vector2(88, 0), RED, 3.4)
			_hand("Sgt.", Vector2(330, 700), 30.0, 0.12, INK)
			draw_polyline(_scrawl(Vector2(396, 696)), INK, 2.2, true)
		_:
			draw_string(big, Vector2(56, 112), "CORRECTION", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, INK)
			draw_string(mono, Vector2(56, 158), "Report: Mimban, the ridge", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
			draw_string(mono, Vector2(56, 190), "From: Pte. Rook" if kind == "fix_a" else "From: LCpl. Rook", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
			draw_line(Vector2(56, 214), Vector2(544, 214), INK, 2.0)
			for i in 6:
				draw_line(Vector2(56, 290 + i * 66), Vector2(544, 290 + i * 66), Color(INK, 0.22), 1.2)
			_hand("They were not asleep.", Vector2(60, 284), 26.0, 0.09, INK)
			_hand("I was on the set.", Vector2(60, 350), 26.0, 0.09, INK)
			if kind == "fix_b":
				_hand("See my first one.", Vector2(60, 416), 26.0, 0.09, INK)
			_stamp(Vector2(350, 600) if kind == "fix_a" else Vector2(300, 640), -0.16 if kind == "fix_a" else 0.09)


func _hand(text: String, at: Vector2, tall: float, wild: float, col: Color) -> void:
	for s: PackedVector2Array in line(text, at, tall, wild):
		draw_polyline(s, col, maxf(tall * 0.075, 1.6), true)


## A sergeant's name, as far as anybody could ever read it.
func _scrawl(at: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 40:
		p.append(at + Vector2(i * 2.7, sin(i * 0.9) * (13.0 - i * 0.24) - i * 0.1))
	return p


func _stamp(at: Vector2, turn: float) -> void:
	var k := size.x / SIZE.x
	draw_set_transform(at * k, turn, Vector2.ONE * k)
	var c := Color(RED, 0.82)
	draw_rect(Rect2(-128, -52, 256, 96), c, false, 7.0)
	draw_string(BookPages._font("Oswald"), Vector2(-104, 26), "CLOSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 66, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
