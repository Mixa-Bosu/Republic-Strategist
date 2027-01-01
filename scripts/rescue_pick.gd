class_name RescuePick
extends VBoxContainer
## The pick at the gunship for a rescue (Ambush, in MusterPanel): two men out of
## everybody who can go, and the one their regiment sends along.

signal changed

const ROW_H := 46.0
const SHOWN := 6          ## rows before it scrolls

var _pick := {}           ## uid -> entry of Ambush.free_men()
var _list: VBoxContainer
var _scroll: ScrollContainer
var _head: HBoxContainer


func _init() -> void:
	add_theme_constant_override("separation", 7)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 14)
	add_child(_head)
	_scroll = ScrollContainer.new()
	_scroll.name = "Men"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	UITheme.scroll_into(_scroll, _list)
	for e in Ambush.best():
		_pick[int(e.t.uid)] = e


func chosen() -> Array:
	return _pick.values()


func ready_to_go() -> bool:
	return _pick.size() == mini(Ambush.SEATS, Ambush.free_men().size()) and not _pick.is_empty()


func fill() -> void:
	var g := Ambush.live()
	for c in [_head, _list]:
		for x in c.get_children():
			c.remove_child(x)
			x.queue_free()
	var was := get_node_or_null("Theirs")
	if was != null:
		remove_child(was)
		was.queue_free()
	if g.is_empty():
		return
	var all := Ambush.free_men()
	for uid in _pick.keys():
		if not all.any(func(e): return int(e.t.uid) == uid):
			_pick.erase(uid)
	var men := chosen().map(func(e): return e.t)
	var their := Ambush.ally(String(g.reg))
	var full: bool = ready_to_go()
	var h := UITheme.title("Your men: %d of %d" % [men.size(), Ambush.SEATS], 18, UITheme.TEXT if full else UITheme.AMBER_TEXT)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(h)
	var team: Array = men + [their]
	var risky := men.filter(func(t): return Downed.kills(t, Downed.medic_in(team))).size()
	if risky > 0:
		var r := UITheme.label("No medic. Can be killed: %d" % risky, 15, UITheme.ACCENT)
		r.name = "Risky"
		_head.add_child(r)
	for e in all:
		_list.add_child(_man(e, men, their))
	if all.is_empty():
		_list.add_child(UITheme.label("No one fit for duty", 15, UITheme.MUTED))
	_scroll.custom_minimum_size.y = mini(SHOWN, maxi(1, all.size())) * (ROW_H + 5.0)
	_theirs(String(g.reg), their)
	Sfx.wire_buttons(_list)
	changed.emit()


func _man(e: Dictionary, men: Array, their: Dictionary) -> Button:
	var t: Dictionary = e.t
	var uid := int(t.uid)
	var on := _pick.has(uid)
	var b := Button.new()
	b.name = "Man%d" % uid
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = ROW_H
	UITheme.call_to(b, on)
	var row := _row(b)
	row.add_child(UITheme.line_icon("done" if on else "todo", 18, UITheme.GOLD if on else UITheme.MUTED))
	row.add_child(HoloHeads.bust(t, 36))
	var col := _names(row, Ranks.called(t), "%s, %s" % [String(Classes.info(Classes.of(t)).name), String(e.army.name)], on)
	if Downed.before(t):
		col.add_child(UITheme.line_icon("scar", 17, UITheme.GOLD))
	# (What helps in a search: sharp eyes, soft feet and a steady hand.)
	for id in ["awareness", "stealth", "aim"]:
		if Skills.level(t, id) > 0:
			row.add_child(UITheme.line_icon(String(Skills.INFO[id].icon), 15, UITheme.LINE))
			row.add_child(UITheme.label(str(Skills.level(t, id)), 14, UITheme.LINE))
	if Downed.kills(t, Downed.medic_in((men if on else men + [t]) + [their])):
		row.add_child(UITheme.label("Can be killed", 14, UITheme.ACCENT))
	b.pressed.connect(func():
		if on:
			_pick.erase(uid)
		else:
			if _pick.size() >= Ambush.SEATS:
				_pick.erase(_pick.keys()[0])
			_pick[uid] = e
		var at := _scroll.scroll_vertical
		fill()
		_scroll.set_deferred("scroll_vertical", at))
	return b


func _row(into: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	UITheme.fill(row)
	row.offset_left = 10
	row.offset_right = -12
	into.add_child(row)
	return row


## His name over what he does. Returns the line his name is on.
func _names(row: HBoxContainer, who: String, under: String, on := false) -> HBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -5)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 5)
	top.add_child(UITheme.title(who, 17, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	col.add_child(top)
	var l := UITheme.label(under, 14, UITheme.MUTED)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(l)
	return top


## The man of theirs: he comes whoever you pick.
func _theirs(reg: String, t: Dictionary) -> void:
	var box := VBoxContainer.new()
	box.name = "Theirs"
	box.add_theme_constant_override("separation", 3)
	add_child(box)
	box.add_child(UITheme.title(Contacts.unit(reg), 16, UITheme.MUTED))
	var c := Control.new()
	c.custom_minimum_size.y = ROW_H
	box.add_child(c)
	var row := _row(c)
	row.add_child(UITheme.line_icon("lock", 18, UITheme.MUTED))
	row.add_child(HoloHeads.bust(t, 36))
	_names(row, Ranks.called(t), String(Classes.info(Classes.of(t)).name))
