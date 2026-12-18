class_name Ranks
extends RefCounted
## Rank table shared by the whole game.

## Same ranks as the clone army tracker, top to bottom.
## short = label drawn on the battle map, bonus = aim bonus in battle.
const LIST := [
	{"k": "jedi-general", "n": "Jedi General", "short": "JG", "c": "5fb3ff", "bonus": 20, "hp": 4},
	{"k": "jedi-commander", "n": "Jedi Commander", "short": "JC", "c": "6fd36f", "bonus": 15, "hp": 3},
	{"k": "marshal", "n": "Marshal Commander", "short": "MC", "c": "e9b824", "bonus": 15, "hp": 2},
	{"k": "commander", "n": "Commander", "short": "CDR", "c": "e9b824", "bonus": 12, "hp": 2},
	{"k": "major", "n": "Major", "short": "MAJ", "c": "e0772e", "bonus": 10, "hp": 1},
	{"k": "captain", "n": "Captain", "short": "CPT", "c": "d64545", "bonus": 10, "hp": 1},
	{"k": "lieutenant", "n": "Lieutenant", "short": "LT", "c": "3d82dc", "bonus": 8, "hp": 1},
	{"k": "2lt", "n": "Second Lieutenant", "short": "2LT", "c": "3d82dc", "bonus": 6, "hp": 1},
	{"k": "warrant", "n": "Warrant Officer", "short": "WO", "c": "a58bdc", "bonus": 6, "hp": 1},
	{"k": "sergeant", "n": "Sergeant", "short": "SGT", "c": "43b05c", "bonus": 5, "hp": 1},
	{"k": "corporal", "n": "Corporal", "short": "CPL", "c": "43b05c", "bonus": 3, "hp": 0},
	{"k": "lance", "n": "Lance Corporal", "short": "LCPL", "c": "43b05c", "bonus": 2, "hp": 0},
	{"k": "private", "n": "Private", "short": "", "c": "93a3b5", "bonus": 0, "hp": 0},
	{"k": "cadet", "n": "Cadet", "short": "CDT", "c": "93a3b5", "bonus": -5, "hp": 0},
]


static func order(key: String) -> int:
	for i in LIST.size():
		if LIST[i].k == key:
			return i
	return order("private") if key != "private" else 12


static func info(key: String) -> Dictionary:
	return LIST[order(key)]


# ---------------------------------------------------------------- insignia (v0.21)
# The same rank insignia as the clone army tracker (Casper): built as the
# tracker's SVG and rasterised once per rank and size. Privates have none.

static var _icons := {}


## The rank's insignia as a texture, px wide (null for privates).
static func icon(key: String, px: int = 24) -> Texture2D:
	var id := "%s@%d" % [key, px]
	if _icons.has(id):
		return _icons[id]
	var svg := insignia_svg(key)
	var tex: Texture2D = null
	if svg != "":
		var img := Image.new()
		if img.load_svg_from_string(svg, px / 24.0) == OK:
			tex = ImageTexture.create_from_image(img)
	_icons[id] = tex
	return tex


## A TextureRect with the insignia (an empty spacer for privates).
static func badge(key: String, px: int = 24) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = icon(key, px * 2)   # drawn at 2x, shown at px: crisp on big screens
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func _chev(n: int, col: String, y0: float, hollow := false) -> String:
	var s := ""
	for i in n:
		var y := y0 + i * 5
		s += '<path d="M6 %s L12 %s L18 %s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % [y + 4, y, y + 4, col, 1.6 if hollow else 2.6]
	return s


static func _bars(n: int, col: String) -> String:
	var s := ""
	var y0 := 12.0 - (n * 4 - 1.5) / 2.0
	for i in n:
		s += '<rect x="6" y="%s" width="12" height="2.6" rx=".6" fill="%s"/>' % [y0 + i * 4, col]
	return s


static func _squares(rows: Array, col: String, col2: String) -> String:
	var s := ""
	var R := rows.size()
	for r in R:
		var n: int = rows[r]
		var w := n * 4.4 - 1.2
		var x0 := 12.0 - w / 2.0
		var y := 12.0 - (R * 4.4 - 1.2) / 2.0 + r * 4.4
		for i in n:
			s += '<rect x="%s" y="%s" width="3.2" height="3.2" rx=".5" fill="%s"/>' % [x0 + i * 4.4, y, col2 if r > 0 else col]
	return s


## The tracker's insignia() as an SVG string ("" for privates).
static func insignia_svg(key: String) -> String:
	if order(key) == order("private"):
		return ""   # privates (and unknown ranks) wear no insignia
	var c := "#" + String(info(key).c)
	var g := ""
	match key:
		"cadet": g = _chev(1, c, 9.5, true)
		"lance": g = _chev(1, c, 9.5)
		"corporal": g = _chev(2, c, 7)
		"sergeant": g = _chev(3, c, 4.5)
		"warrant": g = '<path d="M12 6 L17 12 L12 18 L7 12Z" fill="none" stroke="%s" stroke-width="2"/><circle cx="12" cy="12" r="1.6" fill="%s"/>' % [c, c]
		"2lt": g = _bars(1, c)
		"lieutenant": g = _bars(2, c)
		"captain": g = _bars(3, c)
		"major": g = _squares([2, 2], c, c)
		"commander": g = _squares([3, 3], c, "#d64545")
		"jedi-general": g = '<rect x="7" y="14.5" width="4" height="3" rx=".6" fill="#c9d2dc" transform="rotate(-45 12 12)"/><path d="M9.5 14.5 L18 6" stroke="%s" stroke-width="2.4" stroke-linecap="round"/><path d="M9.5 14.5 L18 6" stroke="#fff" stroke-width=".8" stroke-linecap="round"/>' % c
		"jedi-commander": g = '<path d="M8 16 L15.5 8.5" stroke="%s" stroke-width="2.4" stroke-linecap="round"/><path d="M8 16 L15.5 8.5" stroke="#fff" stroke-width=".8" stroke-linecap="round"/><circle cx="7.2" cy="16.8" r="1.6" fill="#c9d2dc"/>' % c
		"marshal": g = '<path d="M12 4.6l2.1 4.6 5 .5-3.8 3.4 1.1 4.9L12 15.5 7.6 18l1.1-4.9L4.9 9.7l5-.5z" fill="%s"/>' % c
	var dash := ' stroke-dasharray="2 1.2"' if key == "marshal" else ""
	return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><circle cx="12" cy="12" r="11" fill="#0b1017" stroke="%s" stroke-width="1.4"%s/>%s</svg>' % [c, dash, g]
