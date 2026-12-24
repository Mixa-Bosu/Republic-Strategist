class_name BookPages
extends RefCounted
## The pages of Hunker's handbook, "How to Fly, and Mostly Land": what he had
## printed, his drawings, and what the pilot wrote between the lines in pencil,
## in neat small letters.
##
##   BookPages.tex("breathe")            a page as a picture, for the book on somebody's knee
##   BookPages.sheet("breathe")          the same page as a Control, sharp at any size, whose
##                                       pencil writes itself: sheet.pencil 0 to 1
##   BookPages.book(up, at, "p40", "p41")   the whole book, open there
##   BookPages.hand("Breathe.")          a line in his handwriting, as strokes to draw
##
## The pictures (assets/models/vet_book_*.jpg) are these same sheets, taken once
## by ztest/vet_cockpit_bake.gd. Change a page here and they want taking again.

const SIZE := Vector2(600, 828)              ## a page, in its own units
const PICTURE := "res://assets/models/vet_book_%s.jpg"
const PAPER := Color("e7ddc5")
const INK := Color("26272c")
const GRAPHITE := Color(0.20, 0.21, 0.25, 0.86)
const RED := Color("a33425")

## What is on each. print: [what, words or numbers, x, y, size]; pencil: [words, x, y, size (of a capital), degrees].
const PAGES := {
	"title": {"no": "", "chapter": "", "print": [["big", "HOW TO FLY,", 70, 260, 66], ["big", "AND MOSTLY LAND", 70, 330, 66], ["text", "by a Sergeant who has done both", 72, 388, 21],
		["draw", "shuttle", 300, 560, 1.5], ["text", "Chapter one is flying.", 72, 716, 21], ["text", "Chapters two to nine are landing.", 72, 744, 21]],
		"pencil": [["Borrowed. Will bring it back.", 74, 440, 19, -1.5]]},
	"stick": {"no": "12", "chapter": "CHAPTER TWO", "print": [["big", "THE STICK", 60, 150, 46],
		["text", "She wants to fly level.\nYou are the one who's stopping her.\n\nWhatever you do to her, she does it\ntwice as much and half a second late.\nSo do half of it, and wait.", 60, 196, 21],
		["draw", "wave", 300, 500, 1.0], ["text", "FIG. 3   What you did. What she did.", 60, 640, 17], ["text", "If it gets worse, that's you again.", 60, 712, 21]],
		"pencil": [["half!", 474, 240, 26, -6], ["and WAIT", 400, 684, 22, -4]]},
	"breathe": {"no": "13", "chapter": "CHAPTER TWO", "print": [["big", "IN THE AIR", 60, 150, 46],
		["huge", "If you are reading\nthis in the air,\nwell done.", 60, 236, 36], ["huge", "Now stop reading.", 60, 400, 36],
		["draw", "stick", 300, 640, 1.0], ["text", "FIG. 4   This much.  NOT this much.", 60, 772, 17]],
		"pencil": [["Breathe.", 66, 486, 40, -2.5]]},
	"flak": {"no": "28", "chapter": "CHAPTER SIX", "print": [["big", "WHEN THEY SHOOT", 60, 150, 46], ["big", "AT YOU", 60, 202, 46],
		["text", "They will. Don't take it personally.\n\nA gun on the ground aims at where\nyou're going to be. So go somewhere\nelse. Then go somewhere else again.", 60, 250, 21],
		["draw", "flak", 300, 540, 1.0], ["text", "FIG. 11   Him. You. Somewhere else.", 60, 712, 17]],
		"pencil": [["he said it three times", 330, 404, 17, -4]]},
	"guns": {"no": "29", "chapter": "CHAPTER SIX", "print": [["big", "WHICH WAY?", 60, 150, 46],
		["huge", "The light always\ncomes first.", 60, 226, 36], ["text", "You have about as long as it takes to\nsay one word. Pick a short one.", 60, 330, 21],
		["draw", "ways", 300, 610, 1.0], ["text", "FIG. 12   Light. Word. Turn.", 60, 762, 17]],
		"pencil": [["Away from the light.", 64, 440, 32, -2]]},
	"engine": {"no": "37", "chapter": "CHAPTER EIGHT", "print": [["big", "WHEN ONE OF", 60, 150, 46], ["big", "THEM STOPS", 60, 202, 46],
		["text", "You've got two sides of engines.\nThat's so that you can lose one.", 60, 248, 21],
		["draw", "engine", 300, 430, 1.0], ["text", "FIG. 16   That side isn't yours any more.", 60, 556, 17]],
		"pencil": [["1.  Fuel off", 66, 628, 30, -1.5], ["2.  Nose up", 66, 688, 30, -1.5], ["3.  Lean on the good one", 66, 748, 30, -1.5]]},
	"engine_l": {"no": "36", "chapter": "CHAPTER EIGHT", "print": [["big", "THE THREE THINGS", 60, 150, 46],
		["text", "Everybody remembers there are three.\nNobody remembers the order.\n\nThe order's on the next page.", 60, 200, 21], ["draw", "levers", 300, 500, 1.0],
		["text", "FIG. 15   The three things.", 60, 660, 17]], "pencil": [["I do now", 366, 278, 22, -3]]},
	"p40": {"no": "40", "chapter": "CHAPTER NINE", "print": [["big", "LANDING, AGAIN", 60, 150, 46],
		["text", "You've read eight chapters by now, and\nyou think there's a trick to it that I\nhaven't told you.\n\nThere isn't. I'd have put it in\nchapter two.\n\nThe ground knows where it is. You're\nthe one who's got to find it. Go slow.\nThen go slower. When you think that\nyou've stopped, you haven't.", 60, 200, 21],
		["draw", "glide", 300, 590, 1.0], ["text", "FIG. 19   Most of them.", 60, 742, 17]], "pencil": [["?", 24, 252, 34, 4]]},
	"p41": {"no": "41", "chapter": "CHAPTER NINE", "print": [["huge", "You don't have to\nland well.", 60, 250, 42], ["huge", "You just have to land.", 60, 382, 42],
		["draw", "skid", 300, 620, 1.0]], "pencil": []},
}


static func tex(page: String) -> Texture2D:
	var path := PICTURE % page
	return load(path) if ResourceLoader.exists(path) else null


## The book, open at two of its pages. k: how big (1 = 31 cm across).
static func book(up: Node3D, at: Vector3, left: String, right: String, k := 1.0) -> Node3D:
	return VetKit.book(up, at, 0.0, k, tex(left), tex(right))


static func sheet(page: String) -> Sheet:
	var s := Sheet.new()
	s.page = page
	s.custom_minimum_size = SIZE
	s.size = SIZE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


# ================================================================ his hand

## Letters as a pencil goes: strokes split by |, points as x,y (a point said
## twice is a corner). The line they stand on is 0, small letters reach 5,
## capitals 9, tails -3.
const LETTERS := {
	"a": "5,4 3,5 1,4 0,2 1,0 3,0 5,2|5,5 5,1 6,0", "b": "0,9 0,0|0,3 2,5 4,4 5,2 4,0 2,0 0,1", "c": "5,4 3,5 1,4 0,2 1,0 3,0 5,1",
	"d": "5,4 3,5 1,4 0,2 1,0 3,0 5,2|5,9 5,0", "e": "0,3 5,3 5,3 4,5 2,5 0,3 0,1 2,0 5,1", "f": "5,8 3,9 2,7 2,0|0,5 4,5",
	"g": "5,4 3,5 1,4 0,2 1,0 3,0 5,2|5,5 5,-1 3,-3 0,-2", "h": "0,9 0,0|0,3 2,5 4,4 4,0", "i": "0,5 0,0|0,7.2 0.2,7.6",
	"j": "2,5 2,-2 0,-3|2,7.2 2.2,7.6", "k": "0,9 0,0|4,5 0,2 0,2 4,0", "l": "0,9 0,1 1,0", "m": "0,5 0,0|0,3 2,5 3,4 3,0|3,3 5,5 6,4 6,0",
	"n": "0,5 0,0|0,3 2,5 4,4 4,0", "o": "2.5,5 0.4,3.6 0.4,1.2 2.5,0 4.6,1.2 4.6,3.6 2.5,5", "p": "0,5 0,-3|0,3 2,5 4,4 5,2 4,0 2,0 0,1",
	"q": "5,4 3,5 1,4 0,2 1,0 3,0 5,2|5,5 5,-3", "r": "0,5 0,0|0,3 2,5 3.4,4.8", "s": "4,4.2 2,5 0.3,4 2,2.6 4,1.2 2,0 0,0.8",
	"t": "2,8 2,1 3,0 4,0.2|0,5 4,5", "u": "0,5 0,1 2,0 4,2|4,5 4,0", "v": "0,5 2,0 2,0 4,5", "w": "0,5 1.5,0 1.5,0 3,4 3,4 4.5,0 4.5,0 6,5",
	"x": "0,5 4,0|4,5 0,0", "y": "0,5 2,0.6|4,5 1,-3", "z": "0,5 4,5 4,5 0,0 0,0 4,0",
	"A": "0,0 3,9 3,9 6,0|1,3 5,3", "B": "0,9 0,0|0,9 3,9 4.4,7 3,5 0,5|3,5 5,3.4 4.4,0.6 0,0", "C": "6,7.4 4,9 1.4,8 0,4.5 1.4,1 4,0 6,1.4",
	"D": "0,9 0,0|0,9 3,8.6 5.4,4.5 3,0.4 0,0", "E": "5,9 0,9 0,9 0,0 0,0 5,0|0,5 4,5", "F": "5,9 0,9 0,9 0,0|0,5 4,5",
	"G": "6,7.4 4,9 1.4,8 0,4.5 1.4,1 4,0 6,1.4 6,1.4 6,4 6,4 3.6,4", "H": "0,9 0,0|5,9 5,0|0,5 5,5", "I": "0,9 0,0", "J": "4,9 4,2 2,0 0,1.6",
	"K": "0,9 0,0|5,9 0,4 0,4 5,0", "L": "0,9 0,0 0,0 4.6,0", "M": "0,0 0.6,9 0.6,9 3.4,3 3.4,3 6.2,9 6.2,9 6.8,0", "N": "0,0 0,9 0,9 5,0 5,0 5,9",
	"O": "3,9 0.6,7 0.6,2 3,0 5.4,2 5.4,7 3,9", "P": "0,9 0,0|0,9 3.4,9 5,7 3.4,4.6 0,4.6", "Q": "3,9 0.6,7 0.6,2 3,0 5.4,2 5.4,7 3,9|3.6,2 6,-1",
	"R": "0,9 0,0|0,9 3.4,9 5,7 3.4,4.6 0,4.6|2.6,4.6 5,0", "S": "5,8 3,9 0.8,7.6 1.4,5.4 4,4 5,2 3,0 0.4,1", "T": "3,9 3,0|0,9 6,9",
	"U": "0,9 0,2 2.5,0 5,2 5,9", "V": "0,9 3,0 3,0 6,9", "W": "0,9 1.8,0 1.8,0 3.8,7 3.8,7 5.8,0 5.8,0 7.6,9", "X": "0,9 5,0|5,9 0,0", "Y": "0,9 2.6,4.6|5.2,9 2.6,4.6 2.6,0", "Z": "0,9 5,9 5,9 0,0 0,0 5,0",
	"0": "2.5,9 0.4,7 0.4,2 2.5,0 4.6,2 4.6,7 2.5,9", "1": "0,7 2,9 2,9 2,0", "2": "0,7 2,9 4.4,7.4 3,4 0,0 0,0 5,0", "3": "0.2,8 2.4,9 4.2,7.2 2,5 2,5 4.6,3 3,0.2 0,0.8",
	"4": "3.6,0 3.6,9 3.6,9 0,3 0,3 5,3", "5": "4.6,9 0.8,9 0.8,9 0.4,5 2.6,5.6 4.8,3.4 3,0.2 0,0.8", "6": "4,9 1,6 0.3,2.4 2.4,0 4.6,2.2 2.8,4.8 0.6,3.4",
	"7": "0,9 5,9 5,9 1.6,0", "8": "2.5,5 0.4,7 2.5,9 4.6,7 2.5,5 0.2,2.4 2.5,0 4.8,2.4 2.5,5", "9": "4.4,6 2.6,4.2 0.4,6.4 2.4,9 4.4,7 4.4,6 4,2 2.4,0",
	".": "0,0 0.4,0.3", ",": "0.6,0.4 0,-1.6", "!": "0.4,9 0.2,2.6|0,0 0.4,0.3", "?": "0,7.4 2,9 4.4,7.4 2.4,4.4 2.2,2.6|2,0 2.4,0.3", "'": "0.4,9 0,7", "-": "0,3 3,3", ":": "0,4 0.3,4.3|0,0.4 0.3,0.7",
	"\"": "0,9 0,7|1.6,9 1.6,7", "(": "2,10 0,6 0,3 2,-1", ")": "0,10 2,6 2,3 0,-1", "/": "0,-1 4,10", "&": "5,0 0.8,7 2.2,9 3.6,7 0.6,3 0.6,1 2.4,0 5,3.4",
}
const GAP := 1.9                 # between two letters
const SPACE := 3.6

static var _smooth := {}
static var _fonts := {}          # (kept: a font nobody holds is gone before it is drawn)


static func _font(called: String) -> Font:
	if not _fonts.has(called):
		_fonts[called] = load("res://assets/fonts/%s.ttf" % called)
	return _fonts[called]


## A line of his: {"strokes": [PackedVector2Array, ...], "wide": float}, a
## capital 1 tall, y going down the page from the line it stands on.
static func hand(text: String, wild := 0.05) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text)
	var out := []
	var x := 0.0
	for c in text:
		if c == " " or not LETTERS.has(c):
			x += SPACE
			continue
		var tall := 1.0 + rng.randf_range(-wild, wild)
		var drop := rng.randf_range(-wild, wild) * 4.0
		var slant := 0.10 + rng.randf_range(-wild, wild) * 0.8
		var wide := 0.0
		for line: PackedVector2Array in _letter(c):
			var pts := PackedVector2Array()
			for p in line:
				wide = maxf(wide, p.x)
				pts.append(Vector2(x + p.x + p.y * slant, -(p.y * tall + drop)) / 9.0)
			out.append(pts)
		x += wide + GAP * (1.0 + rng.randf_range(-0.12, 0.12))
	return {"strokes": out, "wide": x / 9.0}


## The strokes of one letter, rounded where a hand rounds them.
static func _letter(c: String) -> Array:
	if not _smooth.has(c):
		var lines := []
		for s in String(LETTERS[c]).split("|"):
			var p := PackedVector2Array()
			for q in s.split(" "):
				var e := q.split_floats(",")
				p.append(Vector2(e[0], e[1]))
			lines.append(_round(p))
		_smooth[c] = lines
	return _smooth[c]


static func _round(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	for i in p.size() - 1:
		var a := p[i]
		var b := p[i + 1]
		if a == b:
			continue
		var before := p[i - 1] if i > 0 else a
		var after := p[i + 2] if i + 2 < p.size() else b
		for k in range(1, 6):
			out.append(a.cubic_interpolate(b, before if before != a else a, after if after != b else b, k / 5.0))
	return out


# ================================================================ a page

class Sheet:
	extends Control
	## One page, drawn. pencil: how much of what the pilot wrote is there yet.
	var page := "breathe"
	var note := -1.0           ## how much of the LAST thing he wrote is there (-1: like the rest)
	var pencil := 1.0:
		set(v):
			if absf(v - pencil) > 0.0005:
				pencil = v
				queue_redraw()
	var _grain: Texture2D

	func _init() -> void:
		_grain = load(VetKit.GRIME)

	func _draw() -> void:
		var what: Dictionary = BookPages.PAGES[page]
		var k := size.x / BookPages.SIZE.x
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
		var all := Rect2(Vector2.ZERO, BookPages.SIZE)
		draw_rect(all, BookPages.PAPER)
		var odd := int(String(what.no).to_int()) % 2 == 1
		draw_texture_rect_region(_grain, all, Rect2(100 + 60 * (hash(page) % 7), 40, 520, 720), Color(0.86, 0.78, 0.62, 0.16))
		_edges(odd)
		_stains()
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		if String(what.chapter) != "":
			draw_string(UITheme.font(600), Vector2(60, 72), what.chapter, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(BookPages.INK, 0.75))
			draw_string(UITheme.font(500), Vector2(60, 72), "HOW TO FLY, AND MOSTLY LAND", HORIZONTAL_ALIGNMENT_RIGHT, 480, 15, Color(BookPages.INK, 0.5))
			draw_line(Vector2(60, 86), Vector2(540, 86), Color(BookPages.INK, 0.55), 1.4)
		for e in what.print:
			var at := Vector2(e[2], e[3])
			match String(e[0]):
				"big":
					draw_string(BookPages._font("Oswald"), at, e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, e[4], BookPages.INK)
				"huge", "text":
					var f: Font = BookPages._font("ShareTechMono")
					var step := float(e[4]) * (1.18 if e[0] == "huge" else 1.32)
					for l: String in String(e[1]).split("\n"):
						draw_string(f, at, l, HORIZONTAL_ALIGNMENT_LEFT, -1, e[4], Color(BookPages.INK, 0.94))
						at.y += step
				"draw":
					_figure(e[1], at)
		if String(what.no) != "":
			draw_string(UITheme.font(600), Vector2(60, 800), what.no, HORIZONTAL_ALIGNMENT_RIGHT if odd else HORIZONTAL_ALIGNMENT_LEFT, 480, 20, BookPages.INK)
		_pencil(what.pencil, k)

	## Darker where thumbs have been, and at the fold.
	func _edges(odd: bool) -> void:
		var w := BookPages.SIZE.x
		var h := BookPages.SIZE.y
		var dark := Color(0.36, 0.24, 0.10, 0.34)
		var none := Color(dark, 0.0)
		var fold := Color(0.10, 0.07, 0.04, 0.42)
		var a := 0.0 if odd else w
		var b := 74.0 if odd else w - 74.0
		draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, h), Vector2(a, h)], [fold, Color(fold, 0), Color(fold, 0), fold])
		a = w - a
		b = w - 46.0 if odd else 46.0
		draw_polygon([Vector2(a, 0), Vector2(b, 0), Vector2(b, h), Vector2(a, h)], [dark, none, none, dark])
		draw_polygon([Vector2(0, h), Vector2(0, h - 40), Vector2(w, h - 40), Vector2(w, h)], [dark, none, none, dark])
		draw_polygon([Vector2(0, 0), Vector2(0, 30), Vector2(w, 30), Vector2(w, 0)], [dark, none, none, dark])

	func _stains() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(page)
		for i in 26:
			draw_circle(Vector2(rng.randf() * 600, rng.randf() * 828), rng.randf_range(0.8, 3.0), Color(0.42, 0.28, 0.12, rng.randf_range(0.08, 0.26)))
		if hash(page) % 2 == 0 or page == "p41":
			var at := Vector2(rng.randf_range(380, 520), rng.randf_range(90, 200)) if page != "p41" else Vector2(438, 112)
			for i in 3:
				draw_arc(at + Vector2(i, i), 58 - i * 1.6, 0.4 + i, 5.6 + i * 0.4, 50, Color(0.40, 0.24, 0.08, 0.16), 4.0 - i, true)

	func _pencil(notes: Array, k: float) -> void:
		var last := notes.size() - 1
		for i in notes.size():
			var e: Array = notes[i]
			var line := BookPages.hand(e[0])
			var show := clampf(pencil * notes.size() - i, 0.0, 1.0)
			if note >= 0.0 and i == last:
				show = note
			var all := 0.0
			for s: PackedVector2Array in line.strokes:
				all += _long(s) + 0.12
			var left := all * show
			draw_set_transform(Vector2(e[1], e[2]) * k, deg_to_rad(e[4]), Vector2.ONE * k * float(e[3]))
			for s: PackedVector2Array in line.strokes:
				if left <= 0.0:
					break
				var pts := s
				var l := _long(s)
				if l > left:
					pts = _part(s, left)
				left -= l + 0.12
				if pts.size() > 1:
					draw_polyline(pts, Color(BookPages.GRAPHITE, 0.30), 0.13, true)
					draw_polyline(pts, BookPages.GRAPHITE, 0.068, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)

	static func _long(p: PackedVector2Array) -> float:
		var d := 0.0
		for i in p.size() - 1:
			d += p[i].distance_to(p[i + 1])
		return d

	static func _part(p: PackedVector2Array, far: float) -> PackedVector2Array:
		var out := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			var d := p[i].distance_to(p[i + 1])
			if d >= far:
				out.append(p[i].lerp(p[i + 1], far / maxf(d, 0.0001)))
				break
			out.append(p[i + 1])
			far -= d
		return out

	# ---- Hunker's drawings: a ruler, a pen and not much patience

	func _l(at: Vector2, pts: Array, w := 2.6, col := BookPages.INK) -> void:
		var p := PackedVector2Array()
		for i in range(0, pts.size(), 2):
			p.append(at + Vector2(pts[i], pts[i + 1]))
		draw_polyline(p, col, w, true)

	func _arrow(a: Vector2, b: Vector2, w := 3.0, col := BookPages.INK) -> void:
		draw_line(a, b, col, w, true)
		var d := (b - a).normalized()
		for s in [-1.0, 1.0]:
			draw_line(b, b - d.rotated(s * 0.5) * (9.0 + w * 2.0), col, w, true)

	func _ship(at: Vector2, k: float, roll := 0.0, w := 2.6) -> void:      # her, from behind
		var p := func(x: float, y: float) -> Vector2: return at + Vector2(x, y).rotated(roll) * k
		for s in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([p.call(0, -26), p.call(s * 14, -22), p.call(s * 17, -2), p.call(s * 30, 0), p.call(s * 74, 30), p.call(s * 98, 27), p.call(s * 72, 36), p.call(s * 26, 12), p.call(s * 10, 14), p.call(0, 14)]), BookPages.INK, w, true)
			for i in 3:
				draw_arc(p.call(s * (17 + i * 5), 5 + i * 2.0), 3.4 * k, 0, TAU, 14, BookPages.INK, w * 0.7, true)
		draw_polyline(PackedVector2Array([p.call(-7, -24), p.call(-5, -38), p.call(5, -38), p.call(7, -24)]), BookPages.INK, w, true)

	func _figure(what: String, at: Vector2) -> void:
		var ink := BookPages.INK
		var red := BookPages.RED
		match what:
			"shuttle":
				_ship(at, 2.1)
				_l(at, [-230, 96, 230, 96], 2.0)
				for i in 12:
					_l(at, [-220 + i * 40, 96, -232 + i * 40, 110], 1.6)
			"wave":
				draw_rect(Rect2(at + Vector2(-240, -110), Vector2(480, 220)), Color(ink, 0.7), false, 1.6)
				_l(at, [-240, 0, 240, 0], 1.0, Color(ink, 0.5))
				var a := []
				var b := []
				for i in 97:
					var x := -236.0 + i * 4.9
					a.append_array([x, -22.0 * sin(i * 0.19)])
					b.append_array([x, (8.0 + i * 0.95) * -sin(i * 0.19 - 0.7)])
				_l(at, a, 3.0)
				_l(at, b, 3.0, red)
				draw_string(UITheme.font(500), at + Vector2(-226, -84), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
				draw_string(UITheme.font(500), at + Vector2(-176, -84), "HER", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, red)
			"stick":
				for s in [-1.0, 1.0]:
					var o := at + Vector2(s * 135, 0)
					_l(o, [-34, 84, 34, 84, 24, 62, -24, 62, -34, 84])
					_l(o, [0, 62, 0, 6])
					_l(o, [-46, -34, -38, 4, 0, 10, 38, 4, 46, -34], 5.0)
					if s < 0:
						_arrow(o + Vector2(-10, -62), o + Vector2(-30, -62), 3.0)
						_arrow(o + Vector2(10, -62), o + Vector2(30, -62), 3.0)
					else:
						_arrow(o + Vector2(-14, -62), o + Vector2(-104, -46), 6.0)
						_arrow(o + Vector2(14, -62), o + Vector2(104, -46), 6.0)
						draw_line(o + Vector2(-86, -84), o + Vector2(86, 88), red, 5.0, true)
						draw_line(o + Vector2(86, -84), o + Vector2(-86, 88), red, 5.0, true)
			"flak":
				_ship(at + Vector2(-20, -40), 0.9)
				for i in 5:
					draw_line(at + Vector2(208 - i * 40, 128 - i * 30), at + Vector2(190 - i * 40, 114 - i * 30), red, 5.0, true)
				_l(at, [188, 132, 232, 132, 226, 118, 196, 118, 188, 132])
				_arrow(at + Vector2(-60, -10), at + Vector2(-190, 40), 5.0)
				_l(at, [-240, 140, 240, 140], 1.6)
			"ways":
				for s in [-1.0, 1.0]:
					var o := at + Vector2(s * 130, 20)
					_ship(o, 0.72, s * -0.42)
					_arrow(o + Vector2(s * -20, -66), o + Vector2(s * -96, -52), 5.0)
					for i in 4:
						draw_line(o + Vector2(s * (106 - i * 16), 100 - i * 22), o + Vector2(s * (99 - i * 16), 90 - i * 22), red, 5.0, true)
				draw_line(at + Vector2(0, -90), at + Vector2(0, 120), Color(ink, 0.4), 1.4)
			"engine":
				_ship(at, 1.9)
				for i in 9:
					var o := at + Vector2(-52 - (i % 3) * 12, 14 - i * 9)
					draw_arc(o, 9.0 + i * 1.6, 0.6 * i, 0.6 * i + 4.4, 16, Color(ink, 0.7), 2.2, true)
				draw_line(at + Vector2(-86, -26), at + Vector2(-26, 46), red, 6.0, true)
				draw_line(at + Vector2(-26, -26), at + Vector2(-86, 46), red, 6.0, true)
				_arrow(at + Vector2(130, -60), at + Vector2(72, -14), 3.0)
				draw_string(UITheme.font(600), at + Vector2(134, -64), "THE GOOD ONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
			"levers":
				for i in 3:
					var o := at + Vector2(-150 + i * 150, 0)
					draw_rect(Rect2(o + Vector2(-44, -96), Vector2(88, 192)), ink, false, 2.4)
					_l(o, [0, -70, 0, 70], 6.0, Color(ink, 0.35))
					var y: float = [-40.0, 44.0, 6.0][i]
					draw_rect(Rect2(o + Vector2(-24, y - 12), Vector2(48, 24)), ink)
			"glide":
				_l(at, [-240, 104, 240, 104], 2.0)
				var p := []
				for i in 40:
					var x := -230.0 + i * 9.4
					p.append_array([x, 92.0 - 170.0 * pow(1.0 - i / 39.0, 1.6) - absf(sin(i * 0.55)) * 26.0 * float(i > 22) * (1.0 - (i - 22) / 18.0)])
				_l(at, p, 2.2, red)
				_ship(at + Vector2(-150, -70), 0.62, 0.12)
				_ship(at + Vector2(196, 78), 0.52, -0.2)
			"skid":
				_l(at, [-240, 70, 240, 70], 2.0)
				_ship(at + Vector2(96, 28), 1.0, 0.22)
				for i in 3:
					_l(at, [-236, 82 + i * 9, 20 + i * 12, 82 + i * 9], 2.0, Color(ink, 0.6))
				draw_arc(at + Vector2(-120, 40), 13, 0, TAU, 20, ink, 2.4, true)
				_l(at, [-108, 34, -92, 22, -84, 28], 2.4)
				_arrow(at + Vector2(-100, -40), at + Vector2(-118, 16), 2.4)
				draw_string(UITheme.font(500), at + Vector2(-150, -50), "you won't need that", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink)
