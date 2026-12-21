class_name LogisticsView
extends Control
## Logistics: supplies in and out, branded parts, Hutt loans and how every
## world you hold feels about you. Opened from the supplies counter in the
## command room's top bar.

signal holonet_requested(pid: String)   # a world's mood: Chime's office

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

var _body: VBoxContainer
var _toast: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.985)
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
	head.add_child(UITheme.label("LOGISTICS", 34, UITheme.ORANGE))
	_toast = UITheme.label("", 15, UITheme.GOLD)
	_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_toast)
	head.add_child(UITheme.button("✕ Close", close))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 14)
	scroll.add_child(_body)
	root.add_child(UITheme.label("RIGHT-CLICK ANYTHING: HELP   ·   ESC  BACK", 13, UITheme.MUTED))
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
	_toast.text = t
	Sfx.play("ui_confirm")


func _panel(title: String, help: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame())
	p.set_meta("help", help)
	_body.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	col.add_child(UITheme.label(title, 20, UITheme.ORANGE))
	return col


func _rebuild() -> void:
	for c in _body.get_children():
		c.queue_free()
	var E = Game.econ
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_body.add_child(top)

	# ---- supplies
	var sup := _panel("SUPPLIES", "Supplies run your worlds. They come in every 3 turns; buildings eat some every day.")
	_body.remove_child(sup.get_parent())
	top.add_child(sup.get_parent())
	sup.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var in_day: int = E.supply_income() * 48
	var out_day: int = E.daily_upkeep()
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	srow.add_child(UITheme.icon("supplies", 34))
	srow.add_child(UITheme.label("%d supplies" % E.supplies(), 26, UITheme.TEXT))
	sup.add_child(srow)
	sup.add_child(UITheme.label("+%d a day from your worlds  ·  −%d a day upkeep" % [in_day, out_day], 15, UITheme.MUTED))
	var next_up: float = float(Game.eco.get("next_upkeep_at", 0.0)) - GS._now()
	if next_up > 0.0:
		sup.add_child(UITheme.label("Next upkeep in %s" % GS.duration_text(next_up), 14, UITheme.MUTED))
	if int(Game.eco.get("arrears", 0)) > 0:
		sup.add_child(UITheme.label("⚠ Upkeep unpaid: %d short. Your buildings are wearing down." % Game.eco.arrears, 15, UITheme.ACCENT, true))
	var rq := UITheme.button("Requisition %d supplies · %d credits" % E.REQUISITION, func(): _say(E.requisition()))
	rq.set_meta("help", "Buy supplies from the Republic quartermasters with credits.")
	rq.disabled = Game.credits[Game.REPUBLIC] < E.REQUISITION[1]
	sup.add_child(rq)

	# ---- debt
	var dp := _panel("DEBT", "Loans from the Hutt Cartels. Quick help, but miss the deadline and they send collectors after your ships and depots.")
	_body.remove_child(dp.get_parent())
	top.add_child(dp.get_parent())
	dp.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Game.eco.loans.is_empty():
		dp.add_child(UITheme.label("You owe nobody. Keep it that way.", 15, UITheme.MUTED, true))
	for l in Game.eco.loans:
		var left: float = float(l.due) - GS._now()
		var txt := "Owe %s %d credits · due in %s" % [E.LENDER, int(l.owed), GS.duration_text(left)] if left > 0.0 else "⚠ OVERDUE: %d credits to %s. Collectors are hunting you." % [int(l.owed), E.LENDER]
		dp.add_child(UITheme.label(txt, 15, UITheme.TEXT if left > 0.0 else UITheme.ACCENT, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	dp.add_child(row)
	var lb := UITheme.button("Borrow %d cr + %d supplies" % [E.LOAN.credits, E.LOAN.supplies], func(): _say(E.take_loan()))
	lb.set_meta("help", "The Hutts lend you credits and supplies. You pay back %d%% more within %d days." % [int(E.LOAN.interest * 100), int(E.LOAN.days)])
	row.add_child(lb)
	var pb := UITheme.button("Pay back", func(): _say(E.repay()))
	pb.disabled = Game.eco.loans.is_empty()
	pb.set_meta("help", "Pay off as much of your oldest loan as your credits allow.")
	row.add_child(pb)

	# ---- parts market
	var pm := _panel("PARTS MARKET", "Branded parts, bought with credits. Some buildings and ship modules can't be built without one.")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	pm.add_child(grid)
	for id in E.PARTS:
		var pt: Dictionary = E.PARTS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.box(UITheme.BLUE_DEEP, Color(UITheme.BLUE, 0.5), 6, 10))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.set_meta("help", "%s by %s. %s" % [pt.name, pt.brand, pt.about])
		grid.add_child(card)
		var cc := VBoxContainer.new()
		card.add_child(cc)
		cc.add_child(UITheme.label(pt.name, 16, UITheme.TEXT))
		cc.add_child(UITheme.label(pt.brand.to_upper(), 12, UITheme.ORANGE))
		cc.add_child(UITheme.label(pt.about, 12, UITheme.MUTED, true))
		var br := HBoxContainer.new()
		cc.add_child(br)
		var own := UITheme.label("In stock: %d" % E.parts_of(id), 13, UITheme.GOLD if E.parts_of(id) > 0 else UITheme.MUTED)
		own.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		br.add_child(own)
		var bb := UITheme.button("Buy · %d" % pt.cost, func(): _say(E.buy_part(id)))
		bb.disabled = Game.credits[Game.REPUBLIC] < int(pt.cost)
		br.add_child(bb)

	# ---- worlds
	var wp := _panel("YOUR WORLDS", "How each world feels about you (click it for Chime's holonet office), what its buildings cost to run and how they're holding up.")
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
		mood.flat = true
		mood.add_theme_color_override("font_color", _rep_col(rv))
		mood.custom_minimum_size.x = 150
		mood.set_meta("help", "World reputation. Liked: cheaper and bonus income. Hated: higher prices, trouble and rebels. Click: Chime's holonet office, where you win worlds over.")
		r.add_child(mood)
		var up := UITheme.label("Upkeep %d/day  ·  +%d supplies / 3 turns" % [E.upkeep_of(p), E.supply_of(p)], 14, UITheme.MUTED)
		up.custom_minimum_size.x = 300
		r.add_child(up)
		var bits := []
		for s in p.get("slots", []):
			if E.UPKEEP.has(s.kind):
				bits.append("%s %s" % [Game.BUILDINGS[s.kind].name, "BROKEN" if s.get("broken", false) else "%d%%" % int(s.get("cond", 100.0))])
		r.add_child(UITheme.label(", ".join(bits) if not bits.is_empty() else "No buildings", 14, UITheme.MUTED))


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
