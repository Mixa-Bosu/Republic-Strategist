class_name PerkTree
extends VBoxContainer
## A class's perk tree (Casper, round 15; the pairs Dec 22). Four steps down a
## line of rank badges: two perks to choose from at each of the first three,
## the class's mastery at the end. With a trooper it shows what he has, what
## he can take now (amber) and what he passed on; without one it is a plain
## picture of the class for the Classes page.
##
## roomy: every perk is a card with its words (the Classes page, side by side
## with rank columns). Otherwise: hexagons with names, and whoever shows the
## tree puts the words of the one under the mouse in a PerkCard (pointed).

signal pointed(id: String)      # the mouse is on this perk ("" = left)
signal picked(id: String)       # clicked

const HEX := 54.0
const BADGE := 30.0

var cls := "infantry"
var trooper := {}
var roomy := false
var chosen := ""                # the one whose card is open
var _hexes: Array[PerkHex] = []
var _badges: Array[Control] = []


static func make(class_id: String, t := {}, with_words := false) -> PerkTree:
	var p := PerkTree.new()
	p.cls = class_id
	p.trooper = t
	p.roomy = with_words
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 10 if roomy else 6)
	var steps := Perks.tree(cls)
	for i in steps.size():
		add_child(_step(i, steps[i]))


func _step(i: int, pair: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var reached: bool = trooper.is_empty() or i < Perks.steps(trooper)
	# The rank it takes.
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 74.0 if roomy else BADGE
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 1)
	var rank := Perks.rank_for(trooper, i)
	var badge := Ranks.badge(rank, int(BADGE))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.modulate.a = 1.0 if reached else 0.45
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.set_meta("help", "%s and above" % String(Ranks.info(rank).n))
	side.add_child(badge)
	_badges.append(badge)
	if roomy:
		var l := UITheme.label(String(Ranks.info(rank).n), 13, UITheme.MUTED, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(l)
	row.add_child(side)
	for k in pair.size():
		if k == 1:
			var o := UITheme.label("or", 14, UITheme.MUTED)
			o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(o)
		var p := Perks.info(String(pair[k].id))
		var one: Control = _card(p) if roomy else _hex(p, pair.size() == 1)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(one)
	return row


## A hexagon with its name under it.
func _hex(p: Dictionary, mastery: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	var h := _node(p, HEX + (8.0 if mastery else 0.0))
	col.add_child(h)
	var st := h.state
	var nm := UITheme.label(String(p.name), 14, UITheme.TEXT if st in ["owned", "plain"] else (UITheme.AMBER_TEXT if st == "open" else Color(UITheme.MUTED, 0.45 if st == "passed" else 0.8)))
	nm.add_theme_font_override("font", UITheme.font(600))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.custom_minimum_size.x = 128
	col.add_child(nm)
	return col


## A card with the hexagon, the name and what it does.
func _card(p: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), Color(UITheme.BLUE, 0.55), 12, 10))
	box.size_flags_vertical = Control.SIZE_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var h := _node(p, 60.0)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(h)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(UITheme.title(String(p.name), 18))
	if p.has("gives"):
		head.add_child(button_tag())
	col.add_child(UITheme.label(String(p.desc), 14, UITheme.MUTED, true))
	return box


## "Button": this perk adds one to his action bar.
static func button_tag() -> Control:
	var tag := PanelContainer.new()
	var sb := UITheme.box(Color(UITheme.BLUE, 0.22), Color(UITheme.BLUE, 0.8), 5, 0)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	tag.add_theme_stylebox_override("panel", sb)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(UITheme.label("Button", 12, UITheme.TEXT))
	return tag


func _node(p: Dictionary, size_px: float) -> PerkHex:
	var h := PerkHex.new()
	h.perk = p
	h.state = "plain" if trooper.is_empty() else Perks.state(trooper, String(p.id))
	h.custom_minimum_size = Vector2(size_px, size_px)
	h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.on = chosen == String(p.id)
	h.mouse_entered.connect(func(): pointed.emit(String(p.id)))
	h.mouse_exited.connect(func(): pointed.emit(""))
	h.pressed.connect(func(): picked.emit(String(p.id)))
	_hexes.append(h)
	return h


func choose(id: String) -> void:
	chosen = id
	for h in _hexes:
		h.on = String(h.perk.id) == id
		h.queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


## The line from badge to badge: bright as far as his rank goes.
func _draw() -> void:
	for i in range(1, _badges.size()):
		var a := _badges[i - 1].get_global_rect()
		var b := _badges[i].get_global_rect()
		var from := a.get_center() + Vector2(0, a.size.y * 0.5 + 3.0) - global_position
		var to := b.get_center() - Vector2(0, b.size.y * 0.5 + 3.0) - global_position
		if roomy:
			from.y += 20.0
		if to.y - from.y < 6.0:
			continue
		var lit: bool = trooper.is_empty() or i < Perks.steps(trooper)
		draw_line(from, to, Color(UITheme.LINE, 0.9 if lit else 0.3), 2.0)


## One perk as a hexagon in the class's colour with its icon.
##   plain    no trooper: just a picture
##   owned    his: filled, bright edge
##   open     he can take it now: amber, breathing
##   passed   he took the other one: nearly gone
##   rank     needs a higher rank: dim, but you can see what's coming
class PerkHex extends Button:
	var perk := {}
	var state := "plain"
	var on := false
	var _t := 0.0
	var _pic := TextureRect.new()

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pic)
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _ready() -> void:
		_pic.texture = UITheme.line_tex(String(perk.get("icon", "")))

	func _process(delta: float) -> void:
		if state == "open":
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 2.0
		var tint := Color(Classes.info(String(perk.get("cls", ""))).col)
		var back := Color(0.02, 0.09, 0.16, 0.92)
		var fill := Color(tint, 0.0)
		var ring := Color(UITheme.LINE, 0.35)
		var pic := Color(UITheme.MUTED, 0.55)
		match state:
			"plain":
				fill = Color(tint, 0.3)
				ring = Color(tint.lightened(0.25), 0.95)
				pic = UITheme.TEXT
			"owned":
				fill = Color(tint, 0.6)
				ring = tint.lightened(0.55)
				pic = Color.WHITE
			"open":
				var p := 0.5 + 0.5 * sin(_t * 3.6)
				fill = Color(UITheme.AMBER_DEEP, 0.55 + 0.4 * p)
				ring = UITheme.GOLD
				pic = UITheme.AMBER_TEXT
			"passed":
				back = Color(back, 0.5)
				ring = Color(UITheme.LINE, 0.16)
				pic = Color(UITheme.MUTED, 0.34)
		if is_hovered() or on:
			ring = Color(ring, 1.0).lightened(0.35)
			pic = Color(pic, maxf(pic.a, 0.85))
			fill.a = maxf(fill.a, 0.28)
		var pts := _hexagon(c, r)
		draw_colored_polygon(pts, back)
		if fill.a > 0.0:
			draw_colored_polygon(pts, fill)
		var line := pts.duplicate()
		line.append(pts[0])
		line.append(pts[1])
		draw_polyline(line, ring, 3.0 if state in ["owned", "open"] or on else 2.0, true)
		if on:
			var out := _hexagon(c, r + 4.0)
			out.append(out[0])
			draw_polyline(out, Color(ring, 0.6), 1.5, true)
		# (A node of its own, which holds on to the picture until it's painted.)
		var s := r * 1.18
		_pic.position = c - Vector2(s, s) * 0.5
		_pic.size = Vector2(s, s)
		_pic.modulate = pic

	static func _hexagon(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 6:
			var a := PI / 6.0 + k * TAU / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts
