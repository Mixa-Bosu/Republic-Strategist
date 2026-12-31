class_name ClassTab
extends VBoxContainer
## One clone's class and perks on one page (the Class tab beside him in the
## lockers). 1: every class as an icon, with a tick on what he can switch to, the
## turns it takes to learn the others, or "6/6" on one with no place left. Click
## one: what it is, and the button that does it. 2: the perks, a step at a time,
## the two he can pick from side by side. An officer has three more steps after
## his class's four, behind a line.

signal changed                     ## his class or perks: redraw the rest of him

var t := {}
var _look := ""                    ## the class that's shown ("" = his own)
var _step := -1                    ## the step that's shown (-1 = where he is)
var _sure := ""                    ## the perk he'd swap to: one more click


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 5)


func show_man(who: Dictionary) -> void:
	if not is_same(who, t):
		t = who
		_look = ""
		_step = -1
	_sure = ""
	_fill()


## His own class, or the one he clicked.
func _cls() -> String:
	return _look if Classes.ORDER.has(_look) and Classes.can_pick(t) else Classes.of(t)


func _mine() -> bool:
	return _cls() == Classes.of(t)


func _fill() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var pick := Classes.can_pick(t)
	add_child(_heading("1", "Class", "" if pick else ("" if t.has("fell") else ("Set by the tracker" if Game.json_led else "Fixed for this clone"))))
	if pick:
		add_child(_grid())
	add_child(_about())
	_perks()


func _heading(no: String, text: String, note: String, tone := UITheme.MUTED) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UITheme.title(no, 18, UITheme.MUTED))
	row.add_child(UITheme.title(text, 18))
	var n := UITheme.label(note, 14, tone)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(n)
	return row


# ================================================================ 1: his class

func _grid() -> Control:
	var grid := GridContainer.new()
	var n := Classes.ORDER.size()
	grid.columns = n if n <= 7 else ceili(n / 2.0)
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	var knows := Training.ready(t)
	var open := Training.open_to(t)
	var busy := Training.learning(t)
	for c in Classes.ORDER:
		var info := Classes.info(c)
		var his: bool = c == Classes.of(t)
		var shut: bool = not his and c != busy and (c in knows or c in open) and Training.shut(t, c)
		var can: bool = (c in knows or c in open) and not shut
		var b := Button.new()
		b.name = "Class_" + String(c)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 46
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("help", String(info.name) + (": full" if shut else ": learned" if c in knows and not his else ": %d turns" % Training.turns(c) if c in open else ""))
		ClassPage._glass(b, his, not can)
		if c == _cls() and not his:
			b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.BLUE, 0.3), UITheme.LINE, 8, 0))
		b.pressed.connect(func():
			_look = String(c)
			_step = -1
			_sure = ""
			Sfx.play("ui_tab")
			_fill())
		var tone := UITheme.AMBER_TEXT if his else (UITheme.TEXT if can else UITheme.MUTED)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		UITheme.fill(col)
		col.modulate.a = 1.0 if can else 0.6
		b.add_child(col)
		var ic := UITheme.line_icon(String(info.icon), 22, tone)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		var l := UITheme.label(String(info.short), 13, tone)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		col.add_child(l)
		# ---- the corner: can he be one?
		var mark: Control = null
		if c == busy:
			mark = UITheme.title(str(Training.turns_left(t)), 13, UITheme.GOLD)
		elif his:
			pass
		elif shut:
			mark = UITheme.label("%d/%d" % [Training.held(c), Training.limit(c)], 13, UITheme.GOLD)
		elif c in knows:
			mark = UITheme.line_icon("check", 14, UITheme.GREEN)
		elif c in open:
			mark = UITheme.label(str(Training.turns(c)), 13, UITheme.TEXT)
		else:
			mark = UITheme.line_icon("lock", 13, UITheme.MUTED)
		if mark != null:
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.anchor_left = 1.0
			mark.anchor_right = 1.0
			mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			mark.offset_right = -5
			mark.offset_left = -5
			mark.offset_top = 3 if mark is TextureRect else -1
			b.add_child(mark)
		grid.add_child(b)
	return grid


## What the class is, and what he can do about it.
func _about() -> Control:
	var c := _cls()
	var info := Classes.info(c)
	var busy := Training.learning(t)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5), Color(UITheme.BLUE, 0.5), 8, 9))
	(box.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 4
	(box.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 5
	box.custom_minimum_size.y = 54
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var ic := UITheme.line_icon(String(info.icon), 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", -1)
	row.add_child(col)
	var job := String(info.job)
	col.add_child(UITheme.title("%s: %s" % [info.name, job.left(1).to_lower() + job.substr(1)], 17))
	var line := UITheme.label("", 14, UITheme.MUTED, true)
	col.add_child(line)
	var act: Button = null
	if busy != "" and (_mine() or c == busy):
		line.text = "Training as %s %s: %s" % [TrooperPanel._plain(busy), Training.with_whom(busy), Training.left_words(t)]
		var bar := UITheme.bar("blue", 6)
		bar.value = Training.frac(t) * 100.0
		col.add_child(bar)
		act = UITheme.button("Stop", func():
			Training.stop(t)
			_done())
		act.set_meta("help", "Training is lost. Class stays the same")
	elif _mine():
		var names := ClassPage.buttons_of(c).map(func(id): return String(Abilities.info(String(id)).name))
		line.text = "%s in a fight: %s" % ["Button" if names.size() == 1 else "Buttons", ", ".join(names)]
	elif c in Training.ready(t):
		line.text = "Learned" + Training.last_chance(t)
		if Brig.leave_problem(t) != "":
			line.text = Brig.leave_problem(t)
		elif Training.shut(t, c):
			line.text = "Learned. " + Training.full_words(c)
		elif busy == "":
			act = UITheme.call_to(UITheme.button("Switch", func():
				if Training.switch_to(t, c) == "":
					Sfx.play("ui_confirm")
					_done()))
	elif c in Training.open_to(t):
		line.text = "Training: %s" % Training.terms(c) + Training.last_chance(t)
		if Training.shut(t, c):
			line.text = Training.full_words(c)
		elif Brig.leave_problem(t) != "":
			line.text = Brig.leave_problem(t)
		elif Works.busy(t):
			line.text = Works.words(t)
		elif busy == "":
			act = UITheme.call_to(UITheme.button("Train", func():
				if Training.start(t, c) == "":
					Sfx.play("ui_confirm")
					_done()))
	elif c in Training.too_junior(t):
		line.text = Handbooks.rank_words(c, t)
	else:
		line.text = "Locked. " + Handbooks.hint(c)
	if act != null:
		act.name = "Act"
		act.focus_mode = Control.FOCUS_NONE
		act.custom_minimum_size = Vector2(92, 40)
		act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(act)
	return box


func _done() -> void:
	_look = ""
	_step = -1
	_sure = ""
	changed.emit()


# ================================================================ 2: his perks

func _perks() -> void:
	var steps := Perks.steps_of(t) if _mine() else Perks.tree(_cls())      # (an officer has three of his own after these)
	var at := _step
	if at < 0 or at >= steps.size():
		at = 0
		if _mine():
			# (the first one he can pick, else the one that's coming, else the last)
			at = mini(Perks.steps(t), steps.size() - 1)
			for i in range(Perks.steps(t) - 1, -1, -1):
				if i < steps.size() and Perks.taken(t, i) == "":
					at = i
	var tight := steps.size() > Perks.CLASS_STEPS      # (an officer's seven badges: smaller ones, and fewer words beside them)
	var rank := String(Ranks.info(Perks.RANKS[at]).n)
	var short := String(Ranks.info(Perks.RANKS[at]).short)
	var pair: Array = steps[at]
	var note := "From: %s" % (rank.to_lower() if not tight else short)
	var tone := UITheme.MUTED
	if _mine() and not t.has("fell") and at < Perks.steps(t) and Perks.taken(t, at) == "":
		note = "%s: pick 1 of %d" % [rank if not tight else ("Officer" if at >= Perks.CLASS_STEPS else short), pair.size()] if pair.size() > 1 else "%s: ready to pick" % rank
		tone = UITheme.GOLD
	var head := _heading("2", "Perks", note, tone)
	add_child(head)
	var dots := HBoxContainer.new()
	dots.add_theme_constant_override("separation", 6 if not tight else 1)
	head.add_child(dots)
	head.move_child(dots, 2)
	for i in steps.size():
		if i == Perks.CLASS_STEPS:
			dots.add_child(ClassPage.line(26))
		dots.add_child(_dot(i, i == at, tight))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	for p in pair:
		row.add_child(_card(Perks.info(String(p.id))))


## One step: its rank, ticked once he has picked.
func _dot(i: int, on: bool, tight: bool) -> Button:
	var rank: String = Perks.RANKS[i]
	var got := _mine() and Perks.taken(t, i) != ""
	var open := _mine() and i < Perks.steps(t) and not got and not t.has("fell")
	var b := Button.new()
	b.name = "Step_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(54 if not tight else 43, 34)
	b.set_meta("help", "From: %s" % String(Ranks.info(rank).n).to_lower())
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, UITheme.box(Color(UITheme.AMBER_DEEP, 0.55), UITheme.GOLD, 6, 0) if on \
			else UITheme.box(Color(UITheme.BLUE, 0.0 if st == "normal" else 0.25), Color(UITheme.LINE, 0.0), 6, 0))
	b.pressed.connect(func():
		_step = i
		_sure = ""
		Sfx.play("ui_tab")
		_fill())
	var badge := Ranks.badge(rank, 26)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2((5 if not tight else 2) if got or open else (14 if not tight else 8), 4)
	badge.modulate.a = 1.0 if got or open or on else 0.5
	b.add_child(badge)
	if got or open:
		var m := UITheme.line_icon("check" if got else "star", 15, UITheme.GREEN if got else UITheme.GOLD)
		m.position = Vector2(34 if not tight else 27, 9)
		b.add_child(m)
	return b


func _card(p: Dictionary) -> Control:
	var id := String(p.id)
	var st := Perks.state(t, id) if _mine() else "plain"
	var box := PanelContainer.new()
	box.name = "Perk_" + id
	var edge: Color = {"open": UITheme.GOLD, "owned": UITheme.LINE, "passed": Color(UITheme.BLUE, 0.25)}.get(st, Color(UITheme.BLUE, 0.5))
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.25 if st == "passed" else 0.55), edge, 8, 8))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.custom_minimum_size = Vector2(10, 186)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	box.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var hex := PerkHex.new()
	hex.perk = p
	hex.state = "plain" if st == "rank" else st
	hex.custom_minimum_size = Vector2(44, 44)
	hex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hex)
	var nm := UITheme.title(String(p.name), 17, UITheme.MUTED if st == "passed" else UITheme.TEXT)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.add_theme_constant_override("line_spacing", -7)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nm)
	var d := UITheme.label(String(p.desc) if _sure != id else PerkCard.swap_words(t, id), 14, UITheme.MUTED if _sure != id else UITheme.TEXT, true)
	d.add_theme_constant_override("line_spacing", -6)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(d)
	match st:
		"open":
			_act(col, "Pick", true, func():
				if Perks.take(t, id):
					Sfx.play("perk_pick")
					Game.queue_save()
					_step = -1
					changed.emit())
		"owned":
			var r := HBoxContainer.new()
			r.alignment = BoxContainer.ALIGNMENT_CENTER
			r.add_theme_constant_override("separation", 6)
			r.add_child(UITheme.line_icon("check", 18, UITheme.GREEN))
			r.add_child(UITheme.label("Picked", 16, UITheme.GREEN))
			col.add_child(r)
		"passed":
			if not t.has("fell"):
				_swap(col, id)
	return box


## The way back: the other one of the pair, for credits and a rank. The first
## click says what he loses, the second does it.
func _swap(col: VBoxContainer, id: String) -> void:
	if _sure != id:
		_act(col, "Swap: %d credits, 1 rank" % Perks.swap_cost(t), false, func():
			_sure = id
			Sfx.play("ui_click")
			_fill())
		return
	var why := Perks.swap_shut(t, id)
	if why != "":
		col.add_child(UITheme.label(why, 14, UITheme.ACCENT, true))
		return
	_act(col, "Confirm: %d credits" % Perks.swap_cost(t), true, func():
		if Perks.swap(t, id):
			Sfx.play("ui_confirm")
			Game.queue_save()
			Game.changed.emit()
			_sure = ""
			changed.emit())


func _act(col: VBoxContainer, text: String, hot: bool, on_press: Callable) -> void:
	var b := UITheme.button(text, on_press)
	b.name = "Do"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110, 32)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.call_to(b, hot)
	col.add_child(b)
