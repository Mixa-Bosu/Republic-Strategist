class_name Ranks
extends RefCounted
## Rank table shared by the whole game.

## Same ranks as the clone army tracker (without its Jedi), top to bottom.
## bonus = aim bonus in battle. short = how the rank is written before a name,
## always with its full stop ("Capt. Uro"). This is the only place that spells
## them: everybody else asks shorten() or called(), and Cast's short names come
## from here too.
const LIST := [
	{"k": "marshal", "n": "Marshal Commander", "short": "M/Cmdr.", "c": "e9b824", "bonus": 15, "hp": 2},
	{"k": "commander", "n": "Commander", "short": "Cmdr.", "c": "e9b824", "bonus": 12, "hp": 2},
	{"k": "major", "n": "Major", "short": "Maj.", "c": "e0772e", "bonus": 10, "hp": 1},
	{"k": "captain", "n": "Captain", "short": "Capt.", "c": "d64545", "bonus": 10, "hp": 1},
	{"k": "lieutenant", "n": "Lieutenant", "short": "Lt.", "c": "3d82dc", "bonus": 8, "hp": 1},
	{"k": "2lt", "n": "Second Lieutenant", "short": "2nd Lt.", "c": "3d82dc", "bonus": 6, "hp": 1},
	{"k": "warrant", "n": "Warrant Officer", "short": "WO.", "c": "a58bdc", "bonus": 6, "hp": 1},
	{"k": "sergeant", "n": "Sergeant", "short": "Sgt.", "c": "43b05c", "bonus": 5, "hp": 1},
	{"k": "corporal", "n": "Corporal", "short": "Cpl.", "c": "43b05c", "bonus": 3, "hp": 0},
	{"k": "lance", "n": "Lance Corporal", "short": "L/Cpl.", "c": "43b05c", "bonus": 2, "hp": 0},
	{"k": "private", "n": "Private", "short": "Pte.", "c": "93a3b5", "bonus": 0, "hp": 0},
	{"k": "cadet", "n": "Cadet", "short": "Cdt.", "c": "93a3b5", "bonus": -5, "hp": 0},
]


## The step under a private of a regiment: a private too, without one yet
## (RankRules.unassigned). It isn't a rank of its own: everything else here
## takes it for a private's.
const UNASSIGNED := "unassigned"


## A rank as a word on a screen: "Private", "Unassigned private".
static func named(key: String) -> String:
	return "Unassigned private" if key == UNASSIGNED else String(info(key).n)


## Ranks of High Command, who have no place in the list.
const OTHERS := {"General": "Gen.", "Admiral": "Adm.", "Commodore": "Cmdre."}


## "Captain Uro" is "Capt. Uro".
static func shorten(full: String) -> String:
	for r in LIST:
		if full.begins_with(r.n + " "):
			return String(r.short) + full.substr(String(r.n).length())
	for word in OTHERS:
		if full.begins_with(word + " "):
			return String(OTHERS[word]) + full.substr(word.length())
	return full


## A trooper's rank and name as they're written over his head: "Cpl. Soi".
static func called(t: Dictionary) -> String:
	if t.get("droid", false):
		return String(t.get("name", ""))      # (the rank a droid has is only how tough it is)
	if OTHERS.has(String(t.get("name", ""))):
		return String(t.name)         # (you: nothing else is written before "General")
	return "%s %s" % [info(String(t.get("rank", "private"))).short, t.get("name", "")]


static func order(key: String) -> int:
	for i in LIST.size():
		if LIST[i].k == key:
			return i
	return order("private") if key != "private" else 10


## One rank down (a cadet stays a cadet).
static func below(key: String) -> String:
	return String(LIST[mini(order(key) + 1, LIST.size() - 1)].k)


static func info(key: String) -> Dictionary:
	return LIST[order(key)]


# ---------------------------------------------------------------- insignia
# The same rank insignia as the clone army tracker: built as the tracker's
# SVG and rasterised once per rank and size. Privates have none.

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
		"marshal": g = '<path d="M12 4.6l2.1 4.6 5 .5-3.8 3.4 1.1 4.9L12 15.5 7.6 18l1.1-4.9L4.9 9.7l5-.5z" fill="%s"/>' % c
	var dash := ' stroke-dasharray="2 1.2"' if key == "marshal" else ""
	return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><circle cx="12" cy="12" r="11" fill="#0b1017" stroke="%s" stroke-width="1.4"%s/>%s</svg>' % [c, dash, g]
