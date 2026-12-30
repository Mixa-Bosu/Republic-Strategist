class_name RunPage
extends Control
## What is written on the pages Private Rook finds on his way to command: the
## signal trooper's pad, the chalk on the dugout door, two pages of the watch
## log, a scrap, the typed order and the engineers' list. Every man has a hand
## of his own (HANDS), put together from strokes as BookPages does it.
##
## This draws only what is written; run_page.gdshader lays it on paper that has
## been folded, rained on and held in gloves. The pictures in
## assets/models/run_page_*.webp are those two together, taken once
## (tools/bake_run_pages.tscn): change one and they want taking again.
##
##   RunPage.tex("pad")                                      the picture
##   RunPage.write("Let them in.", "sentry", at, 40.0)       a line in his hand, as strokes
##   RunPage.SHEETS.pad.size                                 the units it is drawn in

const PICTURE := "res://assets/models/run_page_%s.webp"
const KINDS := ["pad", "door", "first", "first_l", "scrap", "order", "last", "last_l", "list", "map"]

const GRAPHITE := Color(0.13, 0.135, 0.16)
const BLUE_BLACK := Color(0.075, 0.09, 0.17)
const COPYING := Color(0.17, 0.10, 0.26)          # a pencil that turns violet where it gets wet
const DRAWN := Color(0.10, 0.105, 0.12)
const RIBBON := Color(0.09, 0.09, 0.11)
const FORM := Color(0.20, 0.27, 0.30)             # what the form came printed with
const RULED := Color(0.36, 0.46, 0.52)
const STAMP := Color(0.55, 0.14, 0.11)
const CHALKS := [Color(0.93, 0.93, 0.90), Color(0.95, 0.90, 0.72), Color(0.80, 0.88, 0.93)]

## How each of them writes. lean: how far his letters lean (sideways for one up),
## wide: how wide they are, mid: how high small letters go (of 9), wild: how
## unsteady, line: how thick (of a capital), joined: he doesn't lift his pen
## between letters, sharp: corners where others go round, gap: between words,
## own: his own letters.
const HANDS := {
	"signal": {"lean": 0.02, "wide": 1.04, "mid": 5.0, "wild": 0.055, "line": 0.088, "own": "plain"},
	"block": {"lean": 0.0, "wide": 1.08, "mid": 5.6, "wild": 0.045, "line": 0.125, "own": "plain"},
	"kind": {"lean": 0.30, "wide": 0.92, "mid": 4.5, "wild": 0.05, "line": 0.105, "joined": true, "own": "loops"},
	"quick": {"lean": -0.10, "wide": 0.90, "mid": 5.0, "wild": 0.10, "line": 0.11, "gap": 1.45, "sharp": true, "own": "none"},
	"sentry": {"lean": 0.26, "wide": 0.94, "mid": 4.6, "wild": 0.045, "line": 0.070, "joined": true, "own": "loops"},
	"hurried": {"lean": 0.42, "wide": 1.10, "mid": 4.4, "wild": 0.12, "line": 0.074, "joined": true, "own": "loops"},
	"epsilon": {"lean": -0.02, "wide": 1.0, "mid": 5.6, "wild": 0.06, "line": 0.082, "own": "round"},
	"engineer": {"lean": 0.0, "wide": 0.90, "mid": 5.4, "wild": 0.018, "line": 0.074, "own": "square"},
}

## Letters of their own (as BookPages.LETTERS: strokes split by |, points as x,y, a point said twice is a corner).
const OWN := {
	"none": {},
	"plain": {"e": "0.2,2.6 4.7,3 4.7,3 4.2,4.7 2.2,5 0.2,3 0.5,0.8 2.6,0 4.9,1", "i": "0,5 0.1,0|0,7.3 0.3,7.6", "I": "0,9 0.1,0"},
	"loops": {
		"a": "4.4,4.2 2.8,5 0.8,4 0.1,2 0.9,0 2.6,0.2 4.4,2.4|4.6,5 4.4,1 5.4,0", "b": "0,1.4 2.3,7.2 1.7,9 0.7,8 0.6,1 1.8,0 3.6,0.8 3.9,3 2.6,4.4 1,3",
		"d": "4.4,4.2 2.8,5 0.8,4 0.1,2 0.9,0 2.6,0.2 4.4,2.4|5.2,9 4.6,4 4.5,1 5.5,0", "e": "0.1,1.8 2.2,2.4 3.7,4 2.7,5 1.1,4.2 0.6,2 1.5,0.2 3,0 4.6,1.3",
		"f": "4.8,8 3.4,9 2.2,7.4 1.9,2 1.5,-2 0.4,-3|0.2,4.6 4,5.1", "g": "4.4,4.2 2.8,5 0.8,4 0.1,2 0.9,0 2.6,0.2 4.4,2.4|4.6,5 4.3,-1.4 2.8,-3.2 0.9,-2.4 2.4,-0.6 5.2,0.8",
		"h": "0,1.4 2.3,7.2 1.7,9 0.7,8 0.5,0|0.6,2.4 2.4,4.8 3.8,4.2 3.7,1 4.7,0", "i": "0.3,5 0.1,1 1.1,0|0.7,7.2 1.0,7.6", "k": "0,1.4 2.3,7.2 1.7,9 0.7,8 0.5,0|0.6,2 3,4.6 3.2,3.4 1,2.4 1,2.4 3.4,0 4.4,0.4",
		"l": "0,1.4 2.2,7.2 1.7,9 0.7,8 0.6,1.4 1.5,0 2.6,0.5", "m": "0,4.6 0.5,4.8 0.3,0|0.4,2.8 1.9,5 2.7,4 2.5,0|2.6,2.8 4.2,5 5.1,4.1 4.9,1 5.9,0", "n": "0,4.6 0.6,4.8 0.4,0|0.5,2.6 2.4,4.9 3.8,4.1 3.6,1 4.6,0",
		"p": "0.4,5 0,-3|0.3,3 2.4,5 4.1,3.8 3.8,1 2.2,0 0.4,1", "r": "0,4.2 0.8,5.1 0.6,0|0.7,2.8 2,4.8 3.5,4.6",
		"t": "1.9,7.6 1.3,1.4 2.1,0 3.6,0.6|-0.5,5.3 4.1,5.9", "u": "0.3,5 0,1.2 1.6,0 3.6,2.2|4,5 3.7,1 4.8,0", "v": "0,5 1.7,0 1.7,0 4.2,5.2", "w": "0.2,5 1.1,0 1.1,0 2.9,4 2.9,4 3.9,0 3.9,0 5.8,4.6 6.8,4.4",
		"y": "0.3,5 0.2,2 1.6,0.8 3.8,2.6|4.3,5 3.6,-1.6 2,-3.2 0.4,-2.2", "T": "3.4,9 2.6,0|-0.4,8.4 6.4,9.2", "S": "5.2,7.8 3.6,9 1.4,7.6 2,5.2 4.4,3.8 4.6,1.6 2.6,0 0.2,1.2",
		"F": "6,9.2 0.6,8.8|1.4,8.8 0.6,0|0.8,4.8 4.4,5.2", "N": "0,0 0.8,8.8 0.8,8.8 4.6,0.2 4.6,0.2 5.6,9.2", "K": "0.8,9 0.2,0|5.6,9 0.6,4 0.6,4 5.4,0", "A": "0,0 3.6,9 3.6,9 5.4,0|0.8,3 5.2,3.4", "L": "2.6,8.6 1.8,9 0.8,4 0.2,0.4 0.2,0.4 5,0.6",
		"W": "0,8.8 1.4,0.2 1.4,0.2 3.8,7 3.8,7 5,0.2 5,0.2 8,9.2", "H": "0.8,9 0.2,0|5.8,9 5,0|0.4,4.8 5.4,5"},
	"round": {
		"a": "0.7,4.4 2.4,5 4,3.9 4,0 4,0 4,2.7 1.7,2.7 0.4,1.4 1.6,0 4,1.3", "e": "4.1,4.3 2.2,5 0.7,3.9 2.3,2.7 2.3,2.7 0.3,1.5 1.9,0 4.3,0.9", "I": "0,9 3.2,9|1.6,9 1.6,0|0,0 3.2,0",
		"t": "1.6,8 1.6,0|0,5.6 3.5,5.6", "y": "0,5 0.1,2.4 1.8,1 4,2.4|4,5 4,-1.4 2.4,-3 0.4,-2.2", "g": "4.5,4 2.6,5 0.6,3.7 0.6,1.6 2.4,0.3 4.5,1.8|4.5,5 4.5,-1.4 2.6,-3 0.4,-2.2", "u": "0,5 0,1.4 1.9,0 4,1.6|4,5 4,0",
		"r": "0.2,5 0.2,0|0.2,2.8 1.6,4.8 3.2,4.7", "f": "4.2,8.4 2.8,9 1.7,7.6 1.7,0|0,5 3.6,5"},
	"square": {
		"a": "4.2,5 1,5 0.2,3.6 0.2,1.2 1,0 3,0 4.2,1.4|4.2,5 4.2,0", "e": "0.3,2.7 4.2,2.7 4.2,2.7 4.1,4.2 2.4,5 0.5,4 0.3,1.2 2,0 4,0.5", "l": "0,9 0,0", "f": "3.6,9 1.9,8.7 1.4,7 1.4,0|0,5 3.2,5", "t": "1.3,8 1.3,0.6 2.2,0 3.2,0.1|0,5 3.2,5",
		"7": "0,9 4.8,9 4.8,9 1.6,0|1,4.6 4.4,4.6", "i": "0,5 0,0|0,7.4 0.3,7.7", "g": "4.2,5 1,5 0.2,3.6 0.2,1.2 1,0 3,0 4.2,1.4|4.2,5 4.2,-2 3,-3 0.6,-2.8", "y": "0,5 2.1,0.4|4.2,5 1.2,-3"},
}
const STAYS := "bopqsvwxzfjgyrBDFIJOPSTVWXY.,'!?:-0123456789"      # he lifts his pen after these, joined or not

## The sheets: size: the units, paper: its colour, tool: what it is written with
## (0 pencil, 1 pen, 2 typewriter, 3 chalk), folds: where it was folded
## (across, down), wet: the corner that lay in it and how far that goes, muddy,
## crumpled, torn: how ragged its left, top, right and bottom edge are, thumbs:
## [x, y, degrees, how strong], fold_in: which side goes into a book's fold (-1 left, 1 right),
## washed: rain has had the words, nail: where one went through it (0 to 1),
## cloth: there is linen behind it, and it shows where it was folded, clear: no
## mud there, seed.
const SHEETS := {
	"pad": {"size": Vector2(900, 620), "paper": Color("cfc9b2"), "tool": 0, "folds": [], "wet": Vector3(0.98, 1.05, 0.46), "muddy": 0.62, "crumpled": 0.25, "torn": Vector4(0.6, 0.4, 0.8, 1.4),
		"thumbs": [[92, 548, 24, 0.85], [846, 336, -70, 0.42]], "seed": 3.0},
	"first": {"size": Vector2(760, 900), "paper": Color("d3c8ac"), "tool": 1, "folds": [], "wet": Vector3(1.04, 0.0, 0.26), "muddy": 0.40, "crumpled": 0.12, "torn": Vector4(0.0, 0.5, 1.0, 0.6),
		"thumbs": [[704, 806, -28, 0.75], [560, 850, 8, 0.32]], "fold_in": -1.0, "seed": 11.0},
	"first_l": {"size": Vector2(760, 900), "paper": Color("cfc4a8"), "tool": 1, "folds": [], "wet": Vector3(-0.06, 0.9, 0.7), "muddy": 0.62, "crumpled": 0.15, "torn": Vector4(1.2, 0.5, 0.0, 0.8),
		"thumbs": [[66, 770, 30, 0.6]], "fold_in": 1.0, "washed": 1.0, "seed": 14.0},
	"last": {"size": Vector2(760, 900), "paper": Color("d0c5a8"), "tool": 1, "folds": [], "wet": Vector3(0.96, 1.06, 0.50), "muddy": 0.58, "crumpled": 0.20, "torn": Vector4(0.0, 0.5, 1.6, 1.0),
		"thumbs": [[90, 800, 12, 0.5], [694, 540, -55, 0.7]], "fold_in": -1.0, "seed": 21.0},
	"last_l": {"size": Vector2(760, 900), "paper": Color("cdc2a5"), "tool": 1, "folds": [], "wet": Vector3(0.1, 1.08, 0.55), "muddy": 0.66, "crumpled": 0.18, "torn": Vector4(1.4, 0.5, 0.0, 0.8),
		"thumbs": [[70, 180, 60, 0.5]], "fold_in": 1.0, "washed": 1.0, "seed": 27.0},
	"scrap": {"size": Vector2(900, 560), "paper": Color("b59a6e"), "tool": 0, "folds": [[0.52, 0.0]], "wet": Vector3(0.0, 1.08, 0.40), "muddy": 0.42, "crumpled": 0.75, "torn": Vector4(1.0, 0.8, 9.0, 13.0), "nail": Vector2(0.5, 0.10),
		"thumbs": [[806, 474, -34, 0.6]], "seed": 35.0},
	"order": {"size": Vector2(900, 620), "paper": Color("d3d1c4"), "tool": 2, "folds": [[0.5, 0.0], [0.0, 0.5]], "wet": Vector3(1.05, 1.04, 0.36), "muddy": 0.48, "crumpled": 0.30, "torn": Vector4(0.8, 0.4, 0.8, 1.2), "nail": Vector2(0.5, 0.030),
		"thumbs": [[70, 560, 30, 0.7], [842, 120, 200, 0.36]], "seed": 42.0},
	"list": {"size": Vector2(700, 900), "paper": Color("cfd0c2"), "tool": 1, "folds": [[0.0, 0.34], [0.0, 0.67]], "wet": Vector3(-0.02, 0.0, 0.24), "muddy": 0.44, "crumpled": 0.22, "torn": Vector4(4.0, 0.5, 0.6, 0.6),
		"thumbs": [[632, 806, -24, 0.8], [80, 846, 16, 0.4]], "seed": 65.0},
	"map": {"size": Vector2(1600, 900), "paper": Color("cdbf9b"), "tool": 1, "folds": [[0.25, 0.5], [0.5, 0.0], [0.75, 0.0]], "wet": Vector3(0.02, 1.1, 0.26), "muddy": 0.17, "crumpled": 0.16, "torn": Vector4(1.6, 1.0, 1.4, 1.8),
		"thumbs": [[1508, 836, -20, 0.6], [70, 470, 30, 0.45], [640, 720, 40, 0.3]], "cloth": 1.0, "seed": 80.0,
		"clear": [Rect2(60, 90, 250, 100), Rect2(410, 220, 320, 60), Rect2(360, 300, 560, 380), Rect2(960, 60, 110, 790), Rect2(1190, 50, 160, 50), Rect2(1190, 790, 340, 70), Rect2(1070, 100, 440, 680), Rect2(160, 230, 180, 440)]},
	"door": {"size": Vector2(1000, 1180), "paper": Color(0, 0, 0, 0), "tool": 3, "seed": 71.0},
}

## What stands on them: [words, whose hand, x, y (the line they stand on), how tall a capital is, degrees].
const LINES := {
	"pad": [["Ridge line dead. Mended it.", "signal", 84, 220, 47, -0.5], ["Ridge line dead. Mended it.", "signal", 80, 346, 47, -0.3], ["Ridge line dead.", "signal", 86, 472, 47, 0.2]],
	"door": [["Ridge party. 8 bunks.", "block", 62, 176, 66, -0.8], ["Hands off.", "block", 66, 294, 66, 0.6],
		["They haven't slept for four days.", "kind", 66, 512, 47, -2.0], ["Leave the stove on.", "kind", 78, 602, 47, -1.6],
		["The new one saw us digging.", "quick", 70, 846, 56, 1.4], ["Told him it's a drain.", "quick", 94, 954, 56, 2.0]],
	"first": [["First watch.", "sentry", 36, 170, 36, -0.5], ["Nothing.", "sentry", 336, 170, 36, 0.0],
		["Second watch.", "sentry", 22, 324, 36, -0.4], ["Knocking under the", "sentry", 334, 323, 36, -0.3], ["floor. Told the", "sentry", 338, 400, 36, 0.2], ["lieutenant. He says", "sentry", 336, 476, 36, -0.2], ["it's the pumps.", "sentry", 340, 553, 36, 0.0],
		["Third watch.", "sentry", 36, 706, 36, -0.5], ["We haven't got any", "sentry", 334, 706, 36, 0.0], ["pumps.", "sentry", 338, 783, 36, -0.2]],
	"last": [["Six in, by the old", "hurried", 46, 206, 50, -1.6], ["mine. New kit.", "hurried", 56, 304, 50, -1.0], ["Asked for numbers.", "hurried", 40, 462, 50, -2.0], ["They waved.", "hurried", 70, 566, 52, -1.0], ["Let them in.", "hurried", 52, 738, 57, -2.6]],
	"scrap": [["Ladder four. I'm going up first.", "epsilon", 66, 176, 44, -1.4], ["I've told everybody now,", "epsilon", 76, 328, 44, -1.0], ["so I can't get out of it.", "epsilon", 80, 424, 44, -0.6]],
	"list": [["Old mine, closed.", "engineer", 62, 150, 46, 0.0], ["Charges: 7.", "engineer", 62, 240, 46, 0.0], ["White rag on the roof", "engineer", 62, 370, 46, 0.0], ["over each.", "engineer", 62, 456, 46, 0.0], ["Cans: noise only.", "engineer", 62, 586, 46, 0.0]],
}
const ORDER := ["First light: ridge party comes in.", "Last man in: the whole line attacks.", "Do not tell the ridge. Wire not safe."]

## An officer's name, as he puts it under a hundred of them.
const SIGNED := ["618,503 611,524 601,547 617,546 641,533 652,515 639,502 616,500 598,509", "656,541 664,527 670,540 680,527 685,541 699,519 704,499 696,519 698,540 711,532 720,540 738,531 768,535 822,526",
	"628,570 700,561 782,554 838,551"]
const TYPED := Vector2(66, 234)
const TYPED_STEP := 92.0

var kind := "pad"


static func tex(which: String) -> Texture2D:
	var path := PICTURE % which
	return load(path) if ResourceLoader.exists(path) else null


## What the shader wants to know of a sheet.
static func looks(which: String) -> Dictionary:
	var s: Dictionary = SHEETS[which]
	var c: Color = s.paper
	var out := {"size": s.size, "paper": Vector3(c.r, c.g, c.b), "tool": s.tool, "seed": s.seed, "bare": which == "door"}
	for k in ["wet", "muddy", "crumpled", "torn", "fold_in", "washed", "nail", "cloth"]:
		if s.has(k):
			out[k] = s[k]
	var folds := []
	for i in 4:
		var f: Array = s.folds[i] if i < s.get("folds", []).size() else [0.0, 0.0]
		folds.append(Vector2(f[0], f[1]))
	out["folds"] = folds
	var thumbs := []
	for i in 4:
		var t: Array = s.thumbs[i] if i < s.get("thumbs", []).size() else [0, 0, 0, 0]
		thumbs.append(Vector4(t[0], t[1], deg_to_rad(t[2]), t[3]))
	out["thumbs"] = thumbs
	out["holes"] = which == "pad"
	var words := []
	var there := _words(which)
	for i in 12:
		var r: Rect2 = there[i] if i < there.size() else Rect2(-900, -900, 0, 0)
		var m := r.get_center()
		words.append(Vector4(m.x, m.y, r.size.x * 0.5, r.size.y * 0.5))
	out["words"] = words
	return out


## Where the lines on a sheet are: no mud lies on those.
static func _words(which: String) -> Array:
	var out: Array = SHEETS[which].get("clear", []).duplicate()
	if which == "order":
		for i in ORDER.size():
			out.append(Rect2(TYPED + Vector2(0, i * TYPED_STEP - 28.0), Vector2(780, 34)))
	for e: Array in LINES.get(which, []):
		var r := Rect2(e[2], e[3], 0, 0)
		for s: Array in write(e[0], e[1], Vector2(e[2], e[3]), e[4], e[5]):
			for p: Vector2 in s[0]:
				r = r.expand(p)
		out.append(r)
	return out


# ================================================================ handwriting

## A line in somebody's hand: [[points, how hard he presses at each], ...], a
## capital `tall`. again: the same words, not the same strokes.
static func write(text: String, who: String, at: Vector2, tall: float, tilt := 0.0, again := 0) -> Array:
	var h: Dictionary = HANDS[who]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(text) + again * 977
	var wild: float = h.wild
	var turn := deg_to_rad(tilt)
	var way := rng.randf() * TAU
	var out := []
	var x := 0.0
	var last := Vector2.INF            # where his pen left the letter before this one
	for c in text:
		if c == " ":
			x += BookPages.SPACE * float(h.wide) * float(h.get("gap", 1.0)) * rng.randf_range(0.92, 1.18)
			last = Vector2.INF
			continue
		var grow := 1.0 + rng.randf_range(-wild, wild)
		var drop := rng.randf_range(-wild, wild) * 3.4 + sin(way + x * 0.055) * wild * 5.0
		var lean: float = h.lean + rng.randf_range(-wild, wild) * 0.7
		var fat: float = float(h.wide) * (1.0 + rng.randf_range(-wild, wild))
		var wide := 0.0
		var ends := Vector2.INF
		if ".,'".contains(c):
			x += 1.1 if h.get("joined", false) else 0.3
		for line: PackedVector2Array in _letter(c, h):
			var pts := PackedVector2Array()
			for p in line:
				var y := p.y * float(h.mid) / 5.0 if p.y <= 5.0 else lerpf(float(h.mid), 9.0, (p.y - 5.0) / 4.0)
				if p.y > 0.0 and c == c.to_upper() and c != c.to_lower():
					y = p.y
				wide = maxf(wide, p.x * fat)
				pts.append(Vector2(x + p.x * fat + y * lean, y * grow + drop))
			if last != Vector2.INF and ends == Vector2.INF and h.get("joined", false) and not ".,'".contains(c) and pts[0].x - last.x < 4.5:
				_joins(out, last, pts[0], at, tall, turn)
			if ends == Vector2.INF or line.size() > 8:
				ends = pts[-1]
			_put(out, pts, rng, wild, at, tall, turn)
			if ".,:'".contains(c):
				# (a point is where he puts his pen down hardest)
				for i in (out[-1][1] as PackedFloat32Array).size():
					out[-1][1][i] *= 1.45
		last = ends if h.get("joined", false) and not STAYS.contains(c) else Vector2.INF
		x += wide + BookPages.GAP * (0.62 if h.get("joined", false) else 0.92) * (1.0 + rng.randf_range(-0.16, 0.16))
	return out


static func _joins(out: Array, a: Vector2, b: Vector2, at: Vector2, tall: float, turn: float) -> void:
	var p := PackedVector2Array()
	var hard := PackedFloat32Array()
	for i in 7:
		var k := i / 6.0
		p.append(at + (Vector2(lerpf(a.x, b.x, k), -lerpf(a.y, b.y, k * k * (1.6 - 0.6 * k))) / 9.0).rotated(turn) * tall)
		hard.append(0.5)
	out.append([p, hard])


static func _put(out: Array, pts: PackedVector2Array, rng: RandomNumberGenerator, wild: float, at: Vector2, tall: float, turn: float) -> void:
	var p := PackedVector2Array()
	var hard := PackedFloat32Array()
	var a := rng.randf() * TAU
	var b := rng.randf() * TAU
	var firm := rng.randf_range(0.86, 1.08)
	for i in pts.size():
		var v := pts[i]
		# (no line of his is quite straight)
		v += Vector2(sin(a + v.y * 0.9), sin(b + v.x * 1.1)) * wild * 1.6
		p.append(at + (Vector2(v.x, -v.y) / 9.0).rotated(turn) * tall)
		var down := 0.0 if i == 0 else clampf((pts[i - 1].y - pts[i].y) / maxf(pts[i - 1].distance_to(pts[i]), 0.001), -1.0, 1.0)
		hard.append(firm * (0.86 + 0.20 * down))
	out.append([p, hard])


static func _letter(c: String, h: Dictionary) -> Array:
	var own: Dictionary = OWN[h.own]
	if not own.has(c) and not BookPages.LETTERS.has(c):
		return []
	if h.get("sharp", false):
		var lines := []
		for s: PackedVector2Array in _points(BookPages.LETTERS[c]):
			lines.append(_hasty(s))
		return lines
	if not own.has(c):
		return BookPages._letter(c)
	var out := []
	for s: PackedVector2Array in _points(own[c]):
		out.append(BookPages._round(s))
	return out


static func _points(said: String) -> Array:
	var out := []
	for s in said.split("|"):
		var p := PackedVector2Array()
		for q in s.split(" "):
			var e := q.split_floats(",")
			p.append(Vector2(e[0], e[1]))
		out.append(p)
	return out


## Straight from point to point, only the corners a little worn.
static func _hasty(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size()):
		if p[i] == p[i - 1]:
			continue
		out.append(p[i - 1].lerp(p[i], 0.22))
		out.append(p[i - 1].lerp(p[i], 0.80))
	out.append(p[-1])
	return out


# ================================================================ drawing it

func _draw() -> void:
	var k := size.x / (SHEETS[kind].size as Vector2).x
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
	match kind:
		"pad":
			_ruled(96.0, 63.0, 9, 0.30)
			_wire_holes()
		"first", "last":
			_ledger(kind == "first")
		"first_l", "last_l":
			_ledger(true)
			_washed_out()
		"order":
			_form()
		"list":
			_squared()
			_sketches()
	var many := {}
	for e: Array in LINES.get(kind, []):
		many[e[0]] = int(many.get(e[0], -1)) + 1
		_say(e, int(many[e[0]]))
	if kind == "order":
		_typed()
	if kind == "last":
		_blots()


func _col(who: String) -> Color:
	match who:
		"signal":
			return GRAPHITE
		"epsilon":
			return COPYING
		"block":
			return CHALKS[0]
		"kind":
			return CHALKS[1]
		"quick":
			return CHALKS[2]
		"engineer":
			return DRAWN
	return BLUE_BLACK


func _say(e: Array, again: int) -> void:
	var w := float(HANDS[e[1]].line) * float(e[4])
	for s: Array in write(e[0], e[1], Vector2(e[2], e[3]), e[4], e[5], again):
		stroke(s[0], s[1], w, _col(e[1]))


## One stroke of a pen: thinner where it goes lightly, round at both ends.
func stroke(p: PackedVector2Array, hard: PackedFloat32Array, w: float, col: Color) -> void:
	var q := PackedVector2Array()
	var wide := PackedFloat32Array()
	for i in p.size():
		if i > 0 and p[i].distance_to(p[i - 1]) < 0.05:
			continue
		q.append(p[i])
		wide.append(w * hard[i] * 0.5)
	if q.size() < 2:
		draw_circle(p[0], w * 0.7, col)
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var ix := PackedInt32Array()
	for i in q.size():
		var d := (q[mini(i + 1, q.size() - 1)] - q[maxi(i - 1, 0)]).normalized().orthogonal()
		pts.append(q[i] + d * wide[i])
		pts.append(q[i] - d * wide[i])
		cols.append(col)
		cols.append(col)
		if i > 0:
			var a := i * 2
			ix.append_array([a - 2, a - 1, a, a - 1, a + 1, a])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ix, pts, cols)
	for i in q.size():
		draw_circle(q[i], wide[i] * (1.12 if i == 0 or i == q.size() - 1 else 1.0), col)


func _line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	draw_line(a, b, col, w, true)


func _ruled(y0: float, step: float, n: int, faint: float) -> void:
	var far: Vector2 = SHEETS[kind].size
	for i in n:
		_line(Vector2(0, y0 + i * step), Vector2(far.x, y0 + i * step + 0.6), Color(RULED, faint), 1.5)


## Where the wire goes through the head of a pad.
func _wire_holes() -> void:
	for i in 23:
		var at := Vector2(37 + i * 37.5, 25)
		draw_circle(at, 7.4, Color(0.03, 0.03, 0.03))
	_line(Vector2(0, 52), Vector2(900, 52), Color(RULED, 0.5), 2.0)


## The log: lines across it came with the paper, the columns he ruled himself.
func _ledger(columns: bool) -> void:
	_ruled(98.0, 76.5, 11, 0.36)
	if not columns and kind != "last":
		return
	var ink := Color(BLUE_BLACK, 0.80)
	if kind.ends_with("_l"):
		_line(Vector2(300, 60), Vector2(303, 900), Color(ink, 0.5), 2.2)
		return
	_line(Vector2(313, 58), Vector2(310, 900), ink, 2.4)
	_line(Vector2(22, 97), Vector2(742, 94), ink, 2.6)
	_line(Vector2(22, 104), Vector2(740, 102), Color(ink, 0.55), 1.6)


## The page before: the shader lets the rain have what stands on it.
func _washed_out() -> void:
	var lines: Array = LINES.first
	for i in lines.size():
		_say([lines[(i * 3 + 1) % lines.size()][0], "sentry", 44 + 292 * (i % 2), 170 + floori(i / 2.0) * 153.0, 40, 0.0], i)


## His pen caught, and went down hard after the last word.
func _blots() -> void:
	var ink := Color(BLUE_BLACK, 1.0)
	for e: Array in [[598, 716, 7.0], [612, 724, 3.2], [588, 730, 2.0], [700, 246, 4.4], [708, 254, 2.0], [436, 500, 2.4]]:
		draw_circle(Vector2(e[0], e[1]), e[2], ink)


func _squared() -> void:
	var far: Vector2 = SHEETS[kind].size
	for i in range(1, int(far.x / 28.0) + 1):
		_line(Vector2(i * 28.0, 0), Vector2(i * 28.0, far.y), Color(RULED, 0.24 if i % 5 else 0.42), 1.3)
	for i in range(1, int(far.y / 28.0) + 1):
		_line(Vector2(0, i * 28.0), Vector2(far.x, i * 28.0), Color(RULED, 0.24 if i % 5 else 0.42), 1.3)


## What he drew under it: a pit prop with a rag on its beam and the charge in the
## floor below, and a can on a wire that is only for the noise.
func _sketches() -> void:
	var ink := Color(DRAWN, 0.95)
	var pen := func(pts: Array, w := 3.0) -> void:
		var p := PackedVector2Array()
		var hard := PackedFloat32Array()
		for i in range(0, pts.size(), 2):
			p.append(Vector2(pts[i], pts[i + 1]))
			hard.append(1.0)
		stroke(p, hard, w, ink)
	# the frame
	pen.call([92, 854, 96, 660])
	pen.call([108, 854, 111, 662])
	pen.call([298, 854, 295, 660])
	pen.call([314, 853, 310, 662])
	pen.call([76, 660, 330, 656])
	pen.call([78, 638, 332, 634])
	pen.call([76, 660, 78, 638])
	pen.call([330, 656, 332, 634])
	pen.call([60, 856, 348, 853], 3.6)
	# the rag: left white
	pen.call([192, 658, 188, 690, 196, 724, 190, 742, 204, 734, 212, 746, 220, 730, 218, 690, 222, 657], 3.0)
	pen.call([204, 662, 202, 700], 1.6)
	# what lies under it
	pen.call([172, 853, 174, 830, 236, 829, 238, 852], 3.6)
	pen.call([184, 829, 190, 820, 220, 819, 226, 829], 3.0)
	for i in 5:
		pen.call([180 + i * 11, 850, 188 + i * 11, 834], 1.6)
	pen.call([206, 752, 206, 806], 1.8)
	pen.call([199, 794, 206, 808, 213, 794], 1.8)
	# the can
	pen.call([410, 706, 470, 722, 540, 728, 600, 722, 652, 704], 2.2)
	pen.call([524, 730, 522, 768], 2.0)
	pen.call([500, 770, 546, 768], 3.0)
	pen.call([500, 770, 503, 826, 545, 824, 546, 768], 3.0)
	pen.call([501, 782, 546, 780], 1.6)
	pen.call([503, 814, 545, 812], 1.6)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var r := 40.0 + i * 13.0
			var p := []
			for j in 6:
				var a := (j / 5.0 - 0.5) * 1.1
				p.append_array([523.0 + s * cos(a) * r, 798.0 + sin(a) * r])
			pen.call(p, 1.8)


## A form of the Republic's: its wheel in the corner, boxes and rules, two holes.
func _form() -> void:
	var c := Color(FORM, 0.88)
	draw_rect(Rect2(34, 34, 832, 552), c, false, 3.0)
	draw_rect(Rect2(41, 41, 818, 538), Color(c, 0.6), false, 1.3)
	_line(Vector2(41, 146), Vector2(859, 146), c, 2.6)
	_line(Vector2(158, 41), Vector2(158, 146), c, 1.6)
	_wheel(Vector2(99, 94), 38.0, c)
	for x: float in [410, 640]:
		_line(Vector2(x, 41), Vector2(x, 146), c, 1.4)
	_line(Vector2(158, 92), Vector2(859, 92), Color(c, 0.7), 1.3)
	for i in 9:
		draw_rect(Rect2(660 + i * 21.0, 106, 15, 26), Color(c, 0.75), false, 1.3)
	for i in 5:
		draw_rect(Rect2(176 + i * 44.0, 108, 20, 20), Color(c, 0.8), false, 1.4)
	for i in 34:
		var w: float = [2.0, 4.0, 2.0, 6.0, 3.0, 2.0, 5.0][(i * 5 + i / 3) % 7]
		draw_rect(Rect2(428 + i * 5.8, 54, w * 0.72, 27), c)
	for i in 3:
		_line(Vector2(60, 246 + i * TYPED_STEP), Vector2(840, 246 + i * TYPED_STEP), Color(c, 0.42), 1.4)
	_line(Vector2(41, 482), Vector2(859, 482), c, 2.0)
	_line(Vector2(560, 482), Vector2(560, 579), c, 1.4)
	_line(Vector2(590, 556), Vector2(836, 556), Color(c, 0.7), 1.4)
	# signed, and stamped
	for l: String in SIGNED:
		var p := BookPages._round(_points(l)[0])
		var hard := PackedFloat32Array()
		for i in p.size():
			hard.append(1.12 - 0.5 * i / p.size() + (0.22 if i > 0 and p[i].y > p[i - 1].y + 1.0 else 0.0))
		stroke(p, hard, 3.4, Color(0.10, 0.12, 0.26))
	var at := Vector2(470, 530)
	var red := Color(STAMP, 0.80)
	for r: Array in [[62.0, 5.0], [52.0, 2.0]]:
		draw_arc(at, r[0], 0.0, TAU, 60, red, r[1], true)
	_wheel(at, 40.0, red)


## The Republic's wheel: a ring, and eight spokes that widen to the rim.
func _wheel(at: Vector2, r: float, col: Color) -> void:
	draw_arc(at, r * 0.94, 0.0, TAU, 60, col, r * 0.11, true)
	draw_circle(at, r * 0.24, col)
	for i in 8:
		var a := i * TAU / 8.0
		var d := Vector2(cos(a), sin(a))
		var s := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([at + d * r * 0.18 + s * r * 0.055, at + d * r * 0.60 + s * r * 0.10, at + d * r * 0.80 + s * r * 0.22, at + d * r * 0.92 + s * r * 0.22,
			at + d * r * 0.92 - s * r * 0.22, at + d * r * 0.80 - s * r * 0.22, at + d * r * 0.60 - s * r * 0.10, at + d * r * 0.18 - s * r * 0.055]), col)


## Typed: no letter quite on the line, or as black as the one before it.
func _typed() -> void:
	var mono: Font = BookPages._font("ShareTechMono")
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var k := size.x / (SHEETS[kind].size as Vector2).x
	var px := 36
	var step := mono.get_string_size("m", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 1.035
	for i in ORDER.size():
		var at := TYPED + Vector2(0, i * TYPED_STEP)
		for c: String in ORDER[i]:
			var d := Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-1.5, 1.5))
			# (the arm of the e hangs a little)
			if c == "e":
				d.y += 1.6
			draw_set_transform((at + d) * k, rng.randf_range(-0.018, 0.018), Vector2.ONE * k)
			var col := Color(RIBBON, rng.randf_range(0.78, 1.0))
			draw_string(mono, Vector2.ZERO, c, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
			draw_string(mono, Vector2(0.9, 0.3), c, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(col, 0.6))
			at.x += step
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * k)
