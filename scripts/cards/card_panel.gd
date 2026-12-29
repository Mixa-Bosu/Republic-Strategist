class_name CardPanel
extends Control
## What's on the screen at the card table: a plate behind everybody's washers,
## your buttons at the bottom right, and the two sheets, the rules and how it
## ended. PlayerCards says what's in them.

signal chose(what: String)     # a button, or its number on the keyboard
signal rules_asked
signal left
signal sheet_done(what: String)

const WIDE := 352.0            # its left edge stays right of your washers

var plates := {}               # id -> Plate
var _head: HBoxContainer
var _count: Label
var _box: PanelContainer
var _prompt: Label
var _hint: Label
var _note: Label
var _buttons: VBoxContainer
var _keys: Array = []          # what the number keys stand for: ["bid", ...]
var _sheet: Control
var _sheet_is := ""
var _row: HBoxContainer


## A man's name, his washers and what he last did.
class Plate:
	extends PanelContainer
	var words: Label
	var purse: Label
	var did: Label
	var turn := false
	var out := false
	var look: StyleBoxFlat
	var off := Vector2.INF     # how far it's moved out of something's way

	func _init(title: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		look = UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.LINE, 8)
		look.set_corner_radius_all(8)
		look.content_margin_top = 1
		look.content_margin_bottom = 2
		add_theme_stylebox_override("panel", look)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		add_child(row)
		words = UITheme.label(title, 16)
		words.add_theme_font_override("font", UITheme.font(700))
		row.add_child(words)
		row.add_child(Ring.new())
		purse = UITheme.label("12", 16, UITheme.MUTED)
		row.add_child(purse)
		did = UITheme.label("", 16, UITheme.BLUE)
		did.add_theme_font_override("font", UITheme.font(600))
		did.visible = false
		row.add_child(did)
		for n in find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	func says(what: String, passed := false, col := UITheme.BLUE) -> void:
		did.text = what
		did.add_theme_color_override("font_color", col)
		did.visible = what != ""
		out = passed
		reset_size()

	func washers(n: int) -> void:
		purse.text = "IOU %d" % -n if n < 0 else str(n)
		reset_size()

	func fade(delta: float, hidden: bool) -> void:
		look.border_color = look.border_color.lerp(UITheme.GOLD if turn and name == "you" else (UITheme.LINE if turn else Color(UITheme.LINE, 0.28)), 1.0 - exp(-12.0 * delta))
		modulate.a = move_toward(modulate.a, 0.0 if hidden else (0.6 if out else 1.0), delta * 5.0)


## A washer, as big as a letter.
class Ring:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(15, 15)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_arc(size / 2.0, 5.0, 0.0, TAU, 24, Color("c9ced0"), 4.6, true)
		draw_arc(size / 2.0, 7.2, 0.0, TAU, 24, Color("83898c"), 1.0, true)


## The face of a card.
class Face:
	extends Control
	var droid := false

	func _init(d: bool, high: float) -> void:
		droid = d
		custom_minimum_size = Vector2(high * CardTable.WIDE / CardTable.LONG, high).round()
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var line := CardTable._outline(size.x, size.y, size.y * CardTable.ROUND / CardTable.LONG)
		var at := PackedVector2Array()
		var uv := PackedVector2Array()
		for p in line:
			# (the outline has x along the long side)
			var q := Vector2(p.y, p.x) + size / 2.0
			at.append(q)
			uv.append(Vector2(0.5 + 0.5 * q.x / size.x, q.y / size.y))
		draw_colored_polygon(at, Color.WHITE, uv, CardTable.FACE[droid])


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	# (all in one line at the very top: under it is the first man's helmet)
	_head = HBoxContainer.new()
	_head.position = Vector2(34, 16)
	_head.add_theme_constant_override("separation", 20)
	add_child(_head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	_head.add_child(names)
	var title := UITheme.title("All Clear", 26)
	names.add_child(title)
	_count = UITheme.label("", 16, UITheme.MUTED)
	names.add_child(_count)
	for l in [title, _count]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.05, 0.8))
		l.add_theme_constant_override("shadow_outline_size", 5)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_row)
	for e in [["Rules", func(): rules_asked.emit()], ["Leave table", func(): left.emit()]]:
		var b := UITheme.button(e[0], e[1])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 15)
		_row.add_child(b)

	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 10))
	var side := VBoxContainer.new()      # (it keeps to the bottom, however much is in it)
	side.alignment = BoxContainer.ALIGNMENT_END
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.anchor_left = 1
	side.anchor_right = 1
	side.anchor_bottom = 1
	side.offset_right = -26
	side.offset_left = -26 - WIDE
	side.offset_bottom = -16
	add_child(side)
	side.add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_box.add_child(col)
	_prompt = UITheme.label("", 20, UITheme.TEXT, true)
	col.add_child(_prompt)
	var under := HBoxContainer.new()
	col.add_child(under)
	_hint = UITheme.label("", 15, UITheme.MUTED, true)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	under.add_child(_hint)
	_note = UITheme.label("", 15, UITheme.MUTED)
	under.add_child(_note)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 5)
	col.add_child(_buttons)
	_box.visible = false
	_box.size_flags_horizontal = Control.SIZE_SHRINK_END


# ---------------------------------------------------------------- what's in it

## Who's at the table: [id, his name].
func seat(who: Array) -> void:
	for id in plates:
		plates[id].queue_free()
	plates.clear()
	for e in who:
		var p := Plate.new(e[1])
		p.name = e[0]
		p.modulate.a = 0.0
		add_child(p)
		move_child(p, 0)
		plates[e[0]] = p


func count(text: String) -> void:
	_count.text = text


func turn_of(id: String) -> void:
	for k in plates:
		plates[k].turn = k == id


## `note` stands on the same line as `hint`, at its other end.
func prompt(text: String, hint := "", note := "") -> void:
	_prompt.text = text
	_hint.text = hint
	_note.text = note
	_prompt.visible = text != ""
	(_hint.get_parent() as Control).visible = hint != "" or note != ""
	_box.visible = text != "" or not _keys.is_empty()
	_fit()


## With one thing to press, or nothing, it's only as wide as its words: your
## washers and cards come under it when you look to the left.
func _fit() -> void:
	var wide := WIDE
	if _keys.size() < 2:
		var long := func(l: Label) -> float: return l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		wide = minf(WIDE, ceilf(maxf(long.call(_prompt), long.call(_hint) + long.call(_note) + 12.0) + _box.get_theme_stylebox("panel").get_minimum_size().x) + 4.0)
	_box.custom_minimum_size.x = wide


## list: [[what `chose` gives, words, what it means, is it the main one], ...]
## (Two to a row; what it means goes under the words.)
func buttons(list: Array) -> void:
	for c in _buttons.get_children():
		_buttons.remove_child(c)
		c.queue_free()
	_keys = []
	var row: HBoxContainer
	for e in list:
		_keys.append(e[0])
		var b := UITheme.key_button(str(_keys.size()), e[1], chose.emit.bind(e[0]))
		b.custom_minimum_size.y = 44.0 if String(e[2]) != "" else 40.0
		if String(e[2]) != "":
			_under(b, e[2])
		if e[3]:
			UITheme.call_to(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if row == null or row.get_child_count() == 2 or list.size() == 3 and _keys.size() == 2:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			_buttons.add_child(row)
		row.add_child(b)
	_buttons.visible = not list.is_empty()
	_box.visible = _prompt.visible or not list.is_empty()
	_fit()


## A second, smaller line under a button's words.
func _under(b: Button, text: String) -> void:
	var row: HBoxContainer = b.get_child(0)
	var words: Label = row.get_child(1)
	row.remove_child(words)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -5)
	row.add_child(col)
	col.add_child(words)
	var small := UITheme.label(text, 14, UITheme.MUTED)
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(small)
	b.custom_minimum_size.x = row.get_combined_minimum_size().x + 24.0


## What each man did with his hands, once his cards lie open: [[id, what, was
## it his habit], ...]. It stands on his plate, his cards are right beside it.
func recap(rows: Array) -> void:
	for r in rows:
		(plates[r[0]] as Plate).says(r[1], false, UITheme.GOLD if r[2] else UITheme.MUTED)


## The plates stand behind the washers on the table: `at` has where that is on
## the screen (the middle of a plate's foot), `edge` where the cards beside it end
## (x, for the ones who have any), `busy` what may cover them (somebody's words),
## `keep` what else is on the screen.
func hang(at: Dictionary, edge: Dictionary, busy: Array, keep: Array, delta: float) -> void:
	var fixed := keep.duplicate()
	fixed.append(corner())
	var pane := _box.get_global_rect() if _box.visible else Rect2()
	for id in plates:
		var p: Plate = plates[id]
		var hidden := not at.has(id)
		if not hidden:
			var to: Vector2 = at[id]
			var left := to.x - p.size.x * 0.5
			if edge.has(id):
				left = maxf(left, edge[id]) if to.x > edge[id] else minf(left, edge[id] - p.size.x)
			var by := Vector2(left, to.y - p.size.y).clamp(Vector2(12, 12), Vector2(maxf(12.0, size.x - p.size.x - 12.0), maxf(12.0, size.y - p.size.y - 12.0)))
			var no_room: bool = edge.has(id) and absf(by.x - left) > 8.0      # (it would lie on his cards)
			var r := Rect2(by, p.size)
			var off := Vector2.ZERO
			if pane.has_area() and pane.grow(6.0).intersects(r):
				off.y = pane.position.y - 6.0 - r.end.y
			for o: Rect2 in fixed:
				if o.grow(8.0).intersects(r):
					# (beside it, on the side nearest the middle)
					off.x = (o.end.x + 10.0 if o.get_center().x < size.x / 2.0 else o.position.x - p.size.x - 10.0) - by.x
			p.off = off if p.off == Vector2.INF or p.modulate.a < 0.01 else p.off.lerp(off, 1.0 - exp(-14.0 * delta))
			p.position = by + p.off
			r = Rect2(p.position, p.size)
			hidden = no_room or busy.any(func(o: Rect2): return o.has_area() and o.grow(4.0).intersects(r))   # (his words come first)
		p.fade(delta, hidden)


## Where its title is, and the two buttons beside it.
func corner() -> Rect2:
	return Rect2(_head.position, _head.size)


## 1, 2, 3 ... and Enter for the only one there is.
func key(code: int) -> bool:
	if sheet_open():
		if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_1]:
			_shut("" if _sheet_is == "rules" else ("leave" if code == KEY_ESCAPE else "again"))
			return true
		return false
	var k := code - KEY_1
	if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] and _keys.size() == 1:
		k = 0
	if k < 0 or k >= _keys.size():
		return false
	chose.emit(_keys[k])
	return true


## Is the mouse over something to press (so a click isn't for the cards)? A pane
## that only says something is in nobody's way.
func over_pane(at: Vector2) -> bool:
	return sheet_open() or (_box.visible and not _keys.is_empty() and _box.get_global_rect().has_point(at)) or _row.get_global_rect().has_point(at)


# ---------------------------------------------------------------- the sheets

func sheet_open() -> bool:
	return _sheet != null


func _shut(what: String) -> void:
	if _sheet == null:
		return
	_sheet.queue_free()
	_sheet = null
	sheet_done.emit(what)


## Nothing more to ask or to tell.
func wipe() -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	buttons([])
	prompt("")


func _open(kind: String, wide: float) -> VBoxContainer:
	if _sheet != null:
		_sheet.queue_free()
	_sheet_is = kind
	_sheet = Control.new()
	UITheme.fill(_sheet)
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_sheet)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.05, 0.5)
	UITheme.fill(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(dim)
	var mid := CenterContainer.new()
	UITheme.fill(mid)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(mid)
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.95), UITheme.LINE, 26))
	pane.custom_minimum_size.x = wide
	mid.add_child(pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	pane.add_child(col)
	return col


## How it's played. `go`: what's on the button.
func rules(go: String) -> void:
	var col := _open("rules", 760.0)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	col.add_child(top)
	top.add_child(UITheme.title("All Clear", 30))
	top.add_child(UITheme.label("Card game. Players: 4. Hands: 6. Stake: 12 washers each.", 17, UITheme.MUTED))
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 26)
	col.add_child(mid)
	var fan := Control.new()
	fan.custom_minimum_size = Vector2(196, 176)
	mid.add_child(fan)
	for i in 3:
		var f := Face.new(i == 2, 148.0)
		f.size = f.custom_minimum_size
		f.pivot_offset = f.size * Vector2(0.5, 1.0)
		f.position = Vector2(8 + 38 * i, 16 if i != 1 else 10)
		f.rotation = (i - 1) * 0.15
		fan.add_child(f)
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 12)
	list.add_theme_constant_override("v_separation", 9)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(list)
	var n := 0
	for text in ["Everyone holds the same three cards: two troopers and a droid.",
			"Everyone lays one face down. Then, in turn: lay one more, or call.",
			"A call: how many of the other men's cards you'd turn over without finding a droid. After that, one higher or pass.",
			"The highest call turns over his own cards first, then that many of the others'."]:
		n += 1
		var num := UITheme.title(str(n), 19, UITheme.BLUE)
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		list.add_child(num)
		var l := UITheme.label(text, 18, UITheme.TEXT, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(l)
	var pay := HBoxContainer.new()
	pay.add_theme_constant_override("separation", 10)
	col.add_child(pay)
	for e in [["All troopers", "Every man pays you 2"], ["Another man's droid", "You pay him 3"], ["Your own droid", "You pay every man 1"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.btn_box(12))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pay.add_child(p)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 0)
		p.add_child(c)
		var h := UITheme.label(e[0], 18)
		h.add_theme_font_override("font", UITheme.font(700))
		c.add_child(h)
		c.add_child(UITheme.label(e[1], 16, UITheme.MUTED))
	col.add_child(UITheme.label("Helmets stay on, so watch what they do. Each man has a habit when his droid is down. Now and then it slips out without one, too.", 17, UITheme.MUTED, true))
	col.add_child(_foot([["", go, true]]))


## Who took it home. rows: [[name, washers, note, is it you], ...]
func ended(title: String, sub: String, rows: Array) -> void:
	var col := _open("end", 600.0)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 0)
	col.add_child(top)
	top.add_child(UITheme.title(title, 30))
	top.add_child(UITheme.label(sub, 17, UITheme.MUTED))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	col.add_child(list)
	for r in rows:
		var p := PanelContainer.new()
		var look := UITheme.btn_box(12)
		if r[3]:
			look.border_color = UITheme.GOLD
		p.add_theme_stylebox_override("panel", look)
		list.add_child(p)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		p.add_child(row)
		var who := UITheme.label(r[0], 18)
		who.add_theme_font_override("font", UITheme.font(700))
		who.custom_minimum_size.x = 110
		row.add_child(who)
		row.add_child(Ring.new())
		var purse := UITheme.label("IOU %d" % -int(r[1]) if int(r[1]) < 0 else str(r[1]), 18)
		purse.custom_minimum_size.x = 64
		row.add_child(purse)
		var note := UITheme.label(r[2], 16, UITheme.MUTED)
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(note)
	col.add_child(_foot([["again", "Play again", true], ["leave", "Leave table", false]]))


func _foot(list: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for e in list:
		var b := UITheme.button(e[1], _shut.bind(e[0]))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 44)
		if e[2]:
			UITheme.call_to(b)
		row.add_child(b)
	return row
