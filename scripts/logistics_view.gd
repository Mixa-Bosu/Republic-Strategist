class_name LogisticsView
extends Control
## Logistics: supplies in and out, branded parts, Hutt loans and how every
## world you hold feels about you. Opened from the supplies counter in the
## command room's top bar.

signal holonet_requested(pid: String)   # a world's mood: Chime's office

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const STEPS := 48      ## incomes a day (Economy.income_step: every 30 min)

var _body: VBoxContainer
var _toast: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.9)
	UITheme.fill(bg)
	add_child(bg)
	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 40
	root.offset_right = -40
	root.offset_top = 24
	root.offset_bottom = -20
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	root.add_child(head)
	head.add_child(UITheme.title("Logistics", 34))
	_toast = UITheme.label("", 15, UITheme.GOLD)
	_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_toast)
	var back := UITheme.key_button("Esc", "Close", close)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 14)
	UITheme.scroll_into(scroll, _body)
	Game.changed.connect(func():
		if visible:
			_rebuild())


func open() -> void:
	show()
	move_to_front()
	_toast.text = ""
	_rebuild()


func close() -> void:
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _say(t: String) -> void:
	Speech.caption(_toast, t)


func _panel(title: String, help: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 16))
	p.set_meta("help", help)
	_body.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	col.add_child(UITheme.title(title, 20))
	return col


func _rebuild() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var E = Game.econ
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_body.add_child(top)

	# ---- supplies
	var sup := _panel("Supplies", "Supplies: used by buildings every day. Income: every 3 turns.")
	_body.remove_child(sup.get_parent())
	top.add_child(sup.get_parent())
	sup.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var in_day: int = E.supply_income() * STEPS
	var out_day: int = E.daily_upkeep()
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	srow.add_child(UITheme.line_icon("crate", 28))
	srow.add_child(UITheme.label("%d supplies" % E.supplies(), 26, UITheme.TEXT))
	sup.add_child(srow)
	sup.add_child(UITheme.label("Income: +%d per day  ·  Upkeep: %s per day" % [in_day, "−%d" % out_day if out_day > 0 else "0"], 16, UITheme.MUTED))
	var next_up: float = float(Game.eco.get("next_upkeep_at", 0.0)) - GS._now()
	if next_up > 0.0:
		sup.add_child(UITheme.label("Next upkeep in %s" % GS.duration_text(next_up), 14, UITheme.MUTED))
	if int(Game.eco.get("arrears", 0)) > 0:
		sup.add_child(UITheme.label("⚠ Upkeep short by %d. Buildings are losing condition." % Game.eco.arrears, 15, UITheme.ACCENT, true))
	var rq := UITheme.button("Requisition %d supplies · %d credits" % E.REQUISITION, func(): _say(Game.deal(E.requisition)))
	rq.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rq.set_meta("help", "Buy supplies with credits")
	rq.disabled = Game.credits[Game.REPUBLIC] < E.REQUISITION[1]
	sup.add_child(rq)

	# ---- debt
	var dp := _panel("Debt", "Hutt loans. Miss the deadline: collectors attack ships and depots.")
	_body.remove_child(dp.get_parent())
	top.add_child(dp.get_parent())
	dp.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Game.eco.loans.is_empty():
		dp.add_child(UITheme.label("Debt: none", 15, UITheme.MUTED, true))
	for l in Game.eco.loans:
		var left: float = float(l.due) - GS._now()
		var txt := "Debt: %s, %d credits · due in %s" % [E.LENDER, int(l.owed), GS.duration_text(left)] if left > 0.0 else "⚠ Overdue: %d credits to %s. Collectors are out." % [int(l.owed), E.LENDER]
		dp.add_child(UITheme.label(txt, 15, UITheme.TEXT if left > 0.0 else UITheme.ACCENT, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	dp.add_child(row)
	var lb := UITheme.button("Borrow %d cr + %d supplies" % [E.LOAN.credits, E.LOAN.supplies], func(): _say(Game.deal(E.take_loan)))
	lb.set_meta("help", "Interest: %d%%. Deadline: %d days." % [int(E.LOAN.interest * 100), int(E.LOAN.days)])
	row.add_child(lb)
	var pb := UITheme.button("Pay back", func(): _say(Game.deal(E.repay)))
	pb.disabled = Game.eco.loans.is_empty()
	pb.set_meta("help", "Pays off the oldest loan first")
	row.add_child(pb)

	# ---- parts market
	var pm := _panel("Parts market", "Building parts. Some buildings need one.")
	var grid := GridContainer.new()
	grid.columns = clampi(E.PARTS.size(), 1, 3)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	pm.add_child(grid)
	for id in E.PARTS:
		var pt: Dictionary = E.PARTS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.inset(12))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("help", "%s by %s. %s" % [pt.name, pt.brand, pt.about])
		grid.add_child(card)
		var cc := VBoxContainer.new()
		card.add_child(cc)
		cc.add_theme_constant_override("separation", 2)
		cc.add_child(UITheme.title(pt.name, 17))
		cc.add_child(UITheme.label(pt.brand, 14, UITheme.TEXT))
		cc.add_child(UITheme.label(pt.about, 14, UITheme.MUTED, true))
		var br := HBoxContainer.new()
		cc.add_child(br)
		var own := UITheme.label("In stock: %d" % E.parts_of(id), 15, UITheme.TEXT if E.parts_of(id) > 0 else UITheme.MUTED)
		own.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		br.add_child(own)
		var bb := UITheme.button("Buy · %d" % pt.cost, func(): _say(Game.deal(E.buy_part.bind(id))))
		bb.disabled = Game.credits[Game.REPUBLIC] < int(pt.cost)
		br.add_child(bb)

	# ---- worlds
	var wp := _panel("Your worlds", "Reputation, upkeep and condition per world. Click: holonet office.")
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.owner != Game.REPUBLIC or p.get("kind", "") == "station":
			continue
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 14)
		wp.add_child(r)
		var n := UITheme.label(p.name, 16, UITheme.TEXT)
		n.custom_minimum_size.x = 150
		r.add_child(n)
		var rv: int = E.rep(p)
		var mood := UITheme.button("%s (%+d)" % [E.rep_name(p), rv], func(): holonet_requested.emit(pid))
		mood.add_theme_stylebox_override("normal", _mood_box(false))
		mood.add_theme_stylebox_override("hover", _mood_box(true))
		mood.add_theme_color_override("font_color", _rep_col(rv))
		mood.custom_minimum_size.x = 150
		mood.set_meta("help", "Reputation. High: lower prices, more income. Low: higher prices, unrest, rebels. Click: holonet office.")
		r.add_child(mood)
		var up := UITheme.label("Income: +%d supplies per day  ·  Upkeep: %s per day" % [E.supply_of(p) * STEPS, "−%d" % E.upkeep_of(p) if E.upkeep_of(p) > 0 else "0"], 15, UITheme.MUTED)
		up.custom_minimum_size.x = 340
		r.add_child(up)
		var bits := []
		for s in p.get("slots", []):
			if E.UPKEEP.has(s.kind):
				bits.append("%s %s" % [Game.BUILDINGS[s.kind].name, "Broken" if s.get("broken", false) else "%d%%" % int(s.get("cond", 100.0))])
		r.add_child(UITheme.label(", ".join(bits) if not bits.is_empty() else "No buildings", 15, UITheme.MUTED))


static func _mood_box(hot: bool) -> StyleBoxFlat:
	var s := UITheme.hover_box(8) if hot else UITheme.btn_box(8)
	if not hot:
		s.bg_color = Color(UITheme.BLUE_DEEP, 0.35)
		s.border_color = Color(UITheme.BLUE, 0.45)
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func _rep_col(r: int) -> Color:
	if r >= 40:
		return Color("6fd07a")
	if r >= 10:
		return Color("b8d36a")
	if r > -20:
		return UITheme.TEXT
	if r > -50:
		return UITheme.GOLD
	return UITheme.ACCENT
