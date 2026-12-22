class_name PerkTree
extends BoxContainer
## A class's perk tree, drawn as a chain of nodes (Casper, round 15).
## With a trooper: shows what he has, what he can unlock now (click it),
## and which rank the next one needs. Without one: a plain diagram for the
## Classes tab. detailed = perk descriptions with each node; tall = the
## chain runs downwards with the words beside the nodes (a clone's own pane).

signal unlocked(i: int)

const NODE := 62.0

var cls := "infantry"
var trooper := {}
var detailed := false
var tall := false
var _nodes: Array = []
var _pulse := 0.0


static func make(class_id: String, t: Dictionary, with_desc: bool, downwards := false) -> PerkTree:
	var p := PerkTree.new()
	p.cls = class_id
	p.trooper = t
	p.detailed = with_desc
	p.tall = downwards
	p.vertical = downwards
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 26 if detailed else 18)
	alignment = BoxContainer.ALIGNMENT_CENTER if not detailed else BoxContainer.ALIGNMENT_BEGIN
	var perks: Array = Classes.info(cls).perks
	if perks.is_empty():
		var l := UITheme.label("Perk tree coming in a later update.", 14, UITheme.MUTED, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(l)
		return
	for i in perks.size():
		add_child(_slot(i, perks[i]))
	resized.connect(queue_redraw)


func _state(i: int) -> String:
	if trooper.is_empty():
		return "plain"
	return Classes.state(trooper, i)


func _slot(i: int, perk: Dictionary) -> Control:
	var side := HORIZONTAL_ALIGNMENT_LEFT if tall else HORIZONTAL_ALIGNMENT_CENTER
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4 if not tall else 0)
	col.custom_minimum_size.x = 0 if tall else (200 if detailed else 120)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL if detailed or tall else Control.SIZE_SHRINK_CENTER
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(NODE, NODE)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var st := _state(i)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if st == "open" else Control.CURSOR_ARROW
	b.set_meta("help", "%s: %s\nNeeds %s.%s" % [perk.name, perk.desc, Ranks.info(Classes.PERK_RANKS[i]).n,
		"\nClick to unlock." if st == "open" else ""])
	b.tooltip_text = "%s: %s" % [perk.name, perk.desc]
	b.draw.connect(func(): _draw_node(b, i))
	b.pressed.connect(func():
		if _state(i) == "open" and Classes.unlock(trooper, i):
			Sfx.play("ui_confirm")
			Game.queue_save()
			unlocked.emit(i))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	if not tall:
		col.add_child(b)
	_nodes.append(b)
	var on := st in ["owned", "plain", "open"]
	var nm := UITheme.title(String(perk.name), 17 if tall else 15, UITheme.TEXT if st == "owned" else (UITheme.TEXT if on else UITheme.MUTED))
	nm.horizontal_alignment = side
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nm)
	var need: String = "Unlocked" if st == "owned" else ("Click to unlock" if st == "open" else "At %s" % String(Ranks.info(Classes.PERK_RANKS[i]).n).to_lower())
	var rl := UITheme.label(need, 14 if tall else 13, UITheme.GOLD if st == "open" else UITheme.MUTED)
	rl.horizontal_alignment = side
	col.add_child(rl)
	if detailed:
		var d := UITheme.label(perk.desc, 14, UITheme.TEXT if on else UITheme.MUTED, true)
		d.horizontal_alignment = side
		col.add_child(d)
	if not tall:
		return col
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size.y = NODE + 14
	row.add_child(b)
	row.add_child(col)
	return row


func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()
	for i in _nodes.size():
		if _state(i) == "open":
			_nodes[i].queue_redraw()


## Connectors between the nodes, behind them.
func _draw() -> void:
	for i in range(1, _nodes.size()):
		var a: Control = _nodes[i - 1]
		var b: Control = _nodes[i]
		var pa := a.get_global_rect().get_center() - get_global_position()
		var pb := b.get_global_rect().get_center() - get_global_position()
		var way := Vector2.DOWN if tall else Vector2.RIGHT
		var across := Vector2(way.y, way.x)
		pa += way * NODE * 0.5
		pb -= way * NODE * 0.5
		var lit := _state(i - 1) in ["owned", "plain"]
		draw_line(pa, pb, Color(UITheme.LINE, 0.95) if lit else Color(UITheme.LINE, 0.6), 3.0 if lit else 2.0)
		# Arrow head: the way he progresses.
		var m := pb - way * 4.0
		if pa.distance_to(pb) < 14.0:
			continue
		draw_colored_polygon(PackedVector2Array([m, m - way * 9.0 - across * 6.0, m - way * 9.0 + across * 6.0]),
			Color(UITheme.LINE, 0.95) if lit else Color(UITheme.LINE, 0.6))


func _draw_node(b: Button, i: int) -> void:
	var st := _state(i)
	var c := b.size * 0.5
	var r := NODE * 0.5 - 3
	var tint := Color(Classes.info(cls).col)
	var pts := PackedVector2Array()
	for k in 6:
		var ang := PI / 6 + k * TAU / 6
		pts.append(c + Vector2(cos(ang), sin(ang)) * r)
	var fill := Color(0.03, 0.06, 0.11)
	var ring := Color(UITheme.LINE, 0.7)
	var glyph := UITheme.MUTED
	match st:
		"owned", "plain":
			fill = Color(tint, 0.35)
			ring = UITheme.GREEN if st == "owned" else tint
			glyph = UITheme.TEXT
		"open":
			var p := 0.5 + 0.5 * sin(_pulse * 4.0)
			fill = Color(UITheme.GOLD, 0.12 + 0.12 * p)
			ring = UITheme.GOLD
			glyph = UITheme.GOLD
	if b.is_hovered() and st == "open":
		fill = Color(UITheme.GOLD, 0.35)
	b.draw_colored_polygon(pts, Color(0.02, 0.04, 0.08))
	b.draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	b.draw_polyline(pts, ring, 3.0, true)
	if st == "rank" or st == "locked":
		# A little padlock.
		b.draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 14)), glyph)
		b.draw_arc(c + Vector2(0, -3), 6, PI, TAU, 12, glyph, 2.5)
		return
	if st == "open":
		b.draw_rect(Rect2(c + Vector2(-11, -2.5), Vector2(22, 5)), glyph)
		b.draw_rect(Rect2(c + Vector2(-2.5, -11), Vector2(5, 22)), glyph)
		return
	# Roman numeral I / II / III drawn as centred bars with serifs (Casper's pick).
	var n := i + 1
	var w := 4.0
	var gap := 4.0
	var tot := n * w + (n - 1) * gap
	var x0 := c.x - tot * 0.5
	for k in n:
		b.draw_rect(Rect2(x0 + k * (w + gap), c.y - 9, w, 18), glyph)
	b.draw_rect(Rect2(x0 - 3, c.y - 11, tot + 6, 3), glyph)
	b.draw_rect(Rect2(x0 - 3, c.y + 8, tot + 6, 3), glyph)
