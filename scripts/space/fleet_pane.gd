class_name FleetPane
extends GlassPane
## Your fleet down the left side of a space battle: every ship as a small
## blue hologram with her shields and hull, amber when she's picked, the
## squadrons that are out under them, one mark a craft. Below that, the ship
## you picked: what she is, what she's doing, her parts and her orders.
## Click to pick (Shift adds), double click to go to her.

signal clicked(id: int)

const WIDE := 236.0
const ROW := 46.0
const WING_ROW := 26.0

var who: Label          # the picked ship: her name, her class, what is going on
var kind: Label
var what: Label
var doing: Label
var parts: Control      # her hardpoints, or a squadron's marks (the space view draws them)
var orders: GridContainer
var thumbs := ShipThumbs.new()
var flanked := {}       # unit id -> true: being hit in the side or from behind
var _title: Label
var _n: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
var _detail: VBoxContainer
var _rows := {}         # unit id -> _Row
var _sig := ""


func _init() -> void:
	super(0.05, true, 12)


func _ready() -> void:
	custom_minimum_size.x = WIDE
	add_child(thumbs)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title = UITheme.title("Fleet", 20)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_n = UITheme.label("", 15, UITheme.MUTED)
	head.add_child(_n)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.scroll_into(_scroll, _list, false, 5)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 3)
	col.add_child(_detail)
	_detail.add_child(UITheme.rule(Color(UITheme.LINE, 0.35), 1.0))
	var top := HBoxContainer.new()
	_detail.add_child(top)
	who = UITheme.title("", 18)
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	kind = UITheme.label("", 14, UITheme.MUTED)
	kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(kind)
	what = UITheme.label("", 13, UITheme.MUTED, true)
	doing = UITheme.label("", 14, UITheme.TEXT, true)
	for l in [what, doing]:
		l.custom_minimum_size.x = WIDE - 28.0
		_detail.add_child(l)
	parts = Control.new()
	parts.custom_minimum_size = Vector2(WIDE - 28.0, 32)
	_detail.add_child(parts)
	orders = GridContainer.new()
	orders.columns = 2
	orders.custom_minimum_size.x = WIDE - 28.0
	orders.add_theme_constant_override("h_separation", 5)
	orders.add_theme_constant_override("v_separation", 5)
	_detail.add_child(orders)


## ships and wings: unit dictionaries; picked: unit id -> true; room = how
## tall the pane may get.
func refresh(ships: Array, wings: Array, picked: Dictionary, room: float) -> void:
	var sig := ""
	for u in ships + wings:
		sig += "%d," % u.id
	if sig != _sig:
		_sig = sig
		for c in _list.get_children():
			c.queue_free()
		_rows.clear()
		for u in ships + wings:
			var r := _Row.new()
			r.wing = u in wings
			r.pane = self
			r.custom_minimum_size.y = WING_ROW if r.wing else ROW
			var id: int = u.id
			r.pressed.connect(func(): clicked.emit(id))
			_list.add_child(r)
			_rows[id] = r
		_n.text = str(ships.size()) if wings.is_empty() else "%d  +%d" % [ships.size(), wings.size()]
		_n.tooltip_text = "Ships and active squadrons"
	for u in ships + wings:
		var r: _Row = _rows[int(u.id)]
		r.u = u
		r.picked = picked.has(u.id)
		r.tooltip_text = "%s: hull %d%%" % [u.name, int(100.0 * u.hull / maxf(1.0, u.max_hull))] + (". Flanked" if flanked.has(u.id) else "")
		r.queue_redraw()
	_detail.visible = who.text != ""
	var want := ships.size() * (ROW + 4.0) + wings.size() * (WING_ROW + 4.0)
	var used := 24.0 + 34.0 + (_detail.get_combined_minimum_size().y + 6.0 if _detail.visible else 0.0)
	_scroll.custom_minimum_size = Vector2(WIDE - 24.0, clampf(want, 30.0, maxf(ROW + 4.0, room - used)))
	size = Vector2(WIDE, 0)


## One ship (or squadron) in the list.
class _Row extends Button:
	const NONE := Color(UITheme.LINE, 0.2)      ## what is gone: the empty part of a bar
	var u := {}
	var wing := false
	var picked := false
	var pane: FleetPane

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _draw() -> void:
		if u.is_empty():
			return
		var r := Rect2(Vector2.ZERO, size)
		if picked:
			draw_style_box(UITheme.box(UITheme.AMBER_DEEP, Color(UITheme.GOLD, 0.9), 9), r)
		elif is_hovered():
			draw_style_box(UITheme.box(Color(UITheme.BLUE_DEEP, 0.7), Color(UITheme.BLUE, 0.8), 9), r)
		var f := UITheme.font(600)
		var ink := UITheme.AMBER_TEXT if picked else UITheme.TEXT
		if wing:
			SpaceIcons.draw(self, "fighter", Rect2(8, 4, 18, 18), Color(ink, 0.85), 1.3)
			_group(Vector2(size.x - 18, 5))
			draw_string(f, Vector2(32, 18), String(u.name).get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, 78, 14, ink)
			var full := int(u.get("craft_max", 1))
			var left := int(ceil(full * float(u.hull) / maxf(1.0, float(u.max_hull))))
			var gap := minf(9.0, (size.x - 122.0) / maxf(1.0, full))
			for i in full:
				draw_style_box(UITheme.slab(UITheme.GREEN if i < left else NONE, 1), Rect2(114 + i * gap, 9, gap - 2.5, 8))
			return
		var tex := pane.thumbs.holo(String(u.kind))
		var hull: float = float(u.hull) / maxf(1.0, float(u.max_hull))
		var hurt := hull < 0.35
		if tex:
			var th := 62.0 * tex.get_height() / tex.get_width()
			draw_texture_rect(tex, Rect2(6, (size.y - th) * 0.5, 62, th), false, HoloHeads.HURT if hurt else HoloHeads.BLUE)
		else:
			SpaceIcons.draw(self, SpaceIcons.ship_glyph(u.kind), Rect2(22, 9, 28, 28), UITheme.LINE, 1.4)
		_group(Vector2(5, 4))
		var x := 76.0
		var w := size.x - x - 10.0
		var hit: bool = pane.flanked.has(u.id)
		draw_string(f, Vector2(x, 17), String(u.name), HORIZONTAL_ALIGNMENT_LEFT, w - (20.0 if hit else 0.0), 15, ink)
		if hit:
			SpaceIcons.draw(self, "flank", Rect2(size.x - 27, 3, 17, 17), UITheme.ACCENT, 1.4)
		var y := 24.0
		if float(u.max_shield) > 0.0:
			_bar(x, y, w, float(u.shield) / float(u.max_shield), ShipRing.SHIELD)
		_bar(x, y + 9.0, w, hull, UITheme.ACCENT if hurt else UITheme.GREEN)

	## The number key that picks her group (0 = she's in none).
	func _group(at: Vector2) -> void:
		var g := int(u.get("group", 0))
		if g <= 0:
			return
		draw_style_box(UITheme.box(Color("d8f3ff"), Color.TRANSPARENT, 3), Rect2(at, Vector2(15, 16)))
		draw_string(UITheme.font(700), at + Vector2(0, 13), str(g), HORIZONTAL_ALIGNMENT_CENTER, 15, 13, Color("06263c"))

	func _bar(x: float, y: float, w: float, k: float, col: Color) -> void:
		draw_style_box(UITheme.slab(NONE), Rect2(x, y, w, 5))
		if k > 0.0:
			draw_style_box(UITheme.slab(col), Rect2(x, y, maxf(3.0, w * minf(k, 1.0)), 5))
