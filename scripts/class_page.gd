class_name ClassPage
extends Control
## The Armoury's Classes tab, one class at a time. One big clone of the class
## with his numbers and his buttons in a fight on the left, every perk with its
## words on the right, and all the classes along the bottom. Arrows (or left and
## right) flip through them. "Train a clone" lists who can learn it, in the
## place of the perks. "5/6" is how many of the class you have, and the most
## you can have (Training.LIMITS).
##
## No class is named in here: whatever Classes.ORDER, Perks.tree and Handbooks
## say is what it shows. The last tile is no class: OFFICER, what a man gets on
## top of his class once he's an officer (his ranks, his order, three perks).

signal closed
signal clone_requested(e: Dictionary)      ## one of the clones in this class was clicked

const OFFICER := "officer"
const LEFT := 370.0
const RIGHT := 424.0
const STATS := [["Health", "hp", "%d"], ["Aim", "aim", ""], ["Move", "move", "%d tiles"], ["Range", "range", "%d tiles"], ["Damage", "dmg", "%d"]]

var clones := Callable()              ## the Armoury's list: [{t, squad, army}, ...]
var cls := "infantry"                 ## or OFFICER
var _picking := false                 ## the right side lists who could train as this
var _sig := ""
var _job: Label
var _stats: GridContainer             ## his numbers in a fight
var _bars := {}                       ## stat -> [bar, number]
var _ranks: VBoxContainer             ## on the officers' page: a line for each of their ranks
var _kit_head: Label
var _kit: GridContainer               ## his buttons in a fight
var _mine_head: Label
var _mine: HFlowContainer             ## the clones who are one
var _side_head: Label
var _side: VBoxContainer
var _side_scroll: ScrollContainer
var _name: Label
var _foot: VBoxContainer              ## under the name: the button, or how it opens
var _tiles: HBoxContainer
var _view: SubViewport
var _stage: SharpView
var _rig: TrooperRig
var _shown := ""                      ## the look on the stage
var _spin := deg_to_rad(12)
var _drag := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_stage()
	_build_left()
	_build_right()
	_build_strip()


func _build_stage() -> void:
	var disc := Control.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(disc)
	disc.draw.connect(func(): GlassPane.draw_disc(disc, Vector2(_mid(), disc.size.y - 225.0), 140.0, 0.3))     # (as steep as his camera looks: both boots on it)
	disc.resized.connect(disc.queue_redraw)
	add_child(disc)
	_stage = SharpView.new()
	_stage.set_meta("help", "Drag: turn")
	_stage.anchor_left = 0.5
	_stage.anchor_right = 0.5
	_stage.anchor_bottom = 1.0
	_stage.offset_left = -170.0 + (LEFT - RIGHT) * 0.5
	_stage.offset_right = 170.0 + (LEFT - RIGHT) * 0.5
	_stage.offset_top = 70
	_stage.offset_bottom = -180
	_stage.gui_input.connect(_turn)
	add_child(_stage)
	_view = SubViewport.new()
	_stage.add_child(_view)
	for s in [["left", -1], ["right", 1]]:
		var b := UITheme.icon_button(s[0], "", flip.bind(s[1]), 24)
		b.name = "Flip_" + String(s[0])
		b.focus_mode = Control.FOCUS_NONE
		b.anchor_left = 0.0 if s[1] < 0 else 1.0
		b.anchor_right = b.anchor_left
		b.anchor_top = 0.42
		b.anchor_bottom = 0.42
		b.offset_left = 34 + LEFT + 14 if s[1] < 0 else -34.0 - RIGHT - 14 - 46
		b.offset_right = b.offset_left + 46
		b.offset_top = -30
		b.offset_bottom = 30
		b.set_meta("help", "Previous class" if s[1] < 0 else "Next class")
		add_child(b)
	var under := VBoxContainer.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.anchor_left = 0.5
	under.anchor_right = 0.5
	under.anchor_top = 1.0
	under.anchor_bottom = 1.0
	under.offset_left = -180.0 + (LEFT - RIGHT) * 0.5
	under.offset_right = 180.0 + (LEFT - RIGHT) * 0.5
	under.offset_top = -186
	under.offset_bottom = -98
	under.add_theme_constant_override("separation", 2)
	add_child(under)
	_name = UITheme.title("", 32)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	under.add_child(_name)
	_foot = VBoxContainer.new()
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(_foot)


## Halfway between the two panes.
func _mid() -> float:
	return size.x * 0.5 + (LEFT - RIGHT) * 0.5


func _pane(left: bool) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.LINE, 16))
	p.anchor_bottom = 1.0
	p.anchor_left = 0.0 if left else 1.0
	p.anchor_right = p.anchor_left
	p.offset_left = 34.0 if left else -34.0 - RIGHT
	p.offset_right = p.offset_left + (LEFT if left else RIGHT)
	p.offset_top = 80
	p.offset_bottom = -98
	add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	return col


func _build_left() -> void:
	var col := _pane(true)
	_job = UITheme.title("", 22)
	col.add_child(_job)
	_stats = GridContainer.new()
	_stats.columns = 3
	_stats.add_theme_constant_override("h_separation", 14)
	_stats.add_theme_constant_override("v_separation", 3)
	col.add_child(_stats)
	for s in STATS:
		var l := UITheme.label(s[0], 16, UITheme.MUTED)
		l.custom_minimum_size.x = 66
		_stats.add_child(l)
		var b := UITheme.bar("blue", 8)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.step = 0.0
		b.max_value = 1.0
		_stats.add_child(b)
		var n := UITheme.label("", 16)
		n.custom_minimum_size.x = 64
		_stats.add_child(n)
		_bars[s[1]] = [b, n]
	_ranks = VBoxContainer.new()
	_ranks.add_theme_constant_override("separation", 1)
	col.add_child(_ranks)
	_kit_head = UITheme.label("", 16, UITheme.MUTED)
	col.add_child(_kit_head)
	_kit = GridContainer.new()
	_kit.add_theme_constant_override("h_separation", 6)
	_kit.add_theme_constant_override("v_separation", 6)
	col.add_child(_kit)
	_mine_head = UITheme.label("", 16, UITheme.MUTED)
	col.add_child(_mine_head)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sc)
	_mine = HFlowContainer.new()
	_mine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mine.add_theme_constant_override("h_separation", 8)
	_mine.add_theme_constant_override("v_separation", 8)
	UITheme.scroll_into(sc, _mine)


func _build_right() -> void:
	var col := _pane(false)
	_side_head = UITheme.title("", 18)
	col.add_child(_side_head)
	_side_scroll = ScrollContainer.new()
	_side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_side_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	UITheme.scroll_into(_side_scroll, _side)


func _build_strip() -> void:
	var row := HBoxContainer.new()
	row.anchor_top = 1.0
	row.anchor_right = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 34
	row.offset_right = -34
	row.offset_top = -84
	row.offset_bottom = -18
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	_tiles = HBoxContainer.new()
	_tiles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tiles.add_theme_constant_override("separation", 5)
	row.add_child(_tiles)
	var out := UITheme.key_button("Esc", "Close", func(): closed.emit())
	out.name = "Close"
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.custom_minimum_size.y = 44
	row.add_child(out)


# ================================================================ flipping

## Every page there is, in the order of the tiles.
static func pages() -> Array:
	return Classes.ORDER + [OFFICER]


func show_class(id := "") -> void:
	if not pages().has(id):
		id = cls if pages().has(cls) else String(pages()[0])
	if id != cls:
		_picking = false
	cls = id
	_side_scroll.scroll_vertical = 0
	refresh()


func flip(by: int) -> void:
	var all := pages()
	show_class(String(all[posmod(all.find(cls) + by, all.size())]))
	Sfx.play("ui_tab")
	_stage.modulate.a = 0.0
	var home := -170.0 + (LEFT - RIGHT) * 0.5
	_stage.offset_left = home + 46.0 * by
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_stage, "modulate:a", 1.0, 0.22)
	tw.tween_property(_stage, "offset_left", home, 0.26)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	match event.keycode:
		KEY_LEFT, KEY_A:
			flip(-1)
		KEY_RIGHT, KEY_D:
			flip(1)
		KEY_ESCAPE:
			if not _picking:
				return
			_pick_mode(false)
		_:
			return
	get_viewport().set_input_as_handled()


func _turn(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and _drag and _rig != null:
		_spin += event.relative.x * 0.012
		_rig.rotation.y = _spin


## Gone from the screen: nothing left to draw.
func rest() -> void:
	_sig = ""
	_shown = ""
	_picking = false
	if _rig != null:
		_rig.queue_free()
		_rig = null


# ================================================================ what's on it

func _men() -> Array:
	return (clones.call() as Array).filter(func(e): return not e.t.has("fell") and not e.t.get("droid", false)) if clones.is_valid() else []


## Who could be one: [{e, can: "switch" (learned it before) | "train"}].
func _pupils() -> Array:
	var out := []
	var full := Training.full(cls)
	for e in _men():
		var t: Dictionary = e.t
		if not Classes.can_pick(t) or Classes.of(t) == cls or Training.learning(t) != "" or (full and RankRules.limited(t)):
			continue
		if cls in Training.ready(t):
			out.append({"e": e, "can": "switch"})
		elif cls in Training.open_to(t):
			out.append({"e": e, "can": "train"})
	out.sort_custom(func(a, b): return a.can == "switch" and b.can != "switch")
	return out


func refresh() -> void:
	var brass := cls == OFFICER
	var sig := str([cls, _picking, Classes.ORDER.map(func(c): return Handbooks.known(c)), Handbooks.hint(cls) if not brass else _post_words(), Training.counts(),
		_men().map(func(e): return [e.t.get("uid"), e.t.name, e.t.rank, Classes.of(e.t), e.t.get("knows"), Training.learning(e.t), Training.turns_left(e.t), Perks.waiting(e.t),
			RankRules.battles(e.t) if RankRules.unassigned(e.t) else []])])
	if sig == _sig:
		return
	_sig = sig
	var open := brass or Handbooks.known(cls)
	_name.text = "Officer" if brass else String(Classes.info(cls).name)
	_job.text = "Leads the detachment" if brass else String(Classes.info(cls).job)
	_stats.visible = not brass
	_ranks.visible = brass
	_fill_stage(open)
	if brass:
		_fill_ranks()
		_fill_orders()
		_fill_posts()
	else:
		_fill_stats()
		_fill_kit()
		_fill_foot(open)
	_fill_mine()
	_fill_tiles()
	if _picking:
		_fill_pupils()
	else:
		_fill_perks()


func _fill_stage(open: bool) -> void:
	var look := TrooperRig.look_for({"rank": "private", "role": String(Classes.info(cls).role), "cls": cls, "reg": "77"} if cls != OFFICER \
		else {"rank": String(RankRules.OFFICERS[-1]), "role": "", "cls": String(Classes.ORDER[0]), "reg": "77"})
	if look != _shown:
		_shown = look
		if _rig != null:
			_rig.queue_free()
		else:
			_clear(_view)      # (the last visit's camera too)
			CastPortrait.light(_view)
			var cam := Camera3D.new()
			_view.add_child(cam)
			cam.fov = 30
			cam.look_at_from_position(Vector3(0.2, 1.35, 4.05), Vector3(0, 0.85, 0), Vector3.UP)     # (his front boot too)
		_rig = TrooperRig.create(1.8, Color.WHITE, look, true)
		_rig.anim_set = "loco"      # (before he's in: or he flashes up with his arms out)
		_rig.on_show = true
		_view.add_child(_rig)
		_rig.rotation.y = _spin
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_stage.self_modulate = Color.WHITE if open else Color(0.34, 0.44, 0.58)      # (not yours yet: in the dark)


func _fill_stats() -> void:
	var mine := Classes.stats(cls)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for s in STATS:
		var k: String = s[1]
		var over := 12.0 if k == "aim" else 0.0       # (aim is counted from an ordinary clone's: no bar would start at nothing)
		var most := 0.0
		for c in Classes.ORDER:
			most = maxf(most, float(Classes.stats(c)[k]) + over)
		tw.tween_property(_bars[k][0], "value", (float(mine[k]) + over) / most, 0.3)
		var better: int = int(mine[k]) - int(Classes.PLAIN[k])
		var n: Label = _bars[k][1]
		n.text = (("%+d" % better) if better != 0 else "Normal") if k == "aim" else String(s[2]) % int(mine[k])
		n.add_theme_color_override("font_color", UITheme.GREEN if better > 0 else UITheme.TEXT)


## The buttons this class has in a fight before any perk.
static func buttons_of(id: String) -> Array:
	return Abilities.class_buttons(id)


func _fill_kit() -> void:
	_clear(_kit)
	var ids := buttons_of(cls)
	_kit.columns = ids.size()
	_kit_head.text = "Button in a fight" if ids.size() == 1 else "Buttons in a fight"
	for id in ids:
		var a := Abilities.info(String(id))
		var words := {"icon": "battle/" + String(a.icon), "name": String(a.name), "desc": String(a.desc)}
		_kit.add_child(_card(words.icon, words.name, words.desc) if ids.size() == 1 else _perk(words))     # (two: side by side)


func _fill_mine() -> void:
	_clear(_mine)
	var brass := cls == OFFICER
	var men := _men().filter(func(e): return RankRules.is_officer(e.t) if brass else cls in [Classes.of(e.t), Training.learning(e.t)])
	_mine_head.text = "Your %s: %s" % ["officers" if brass else "clones", str(men.size()) if not men.is_empty() else "none yet"]
	if not brass and Training.limit(cls) < RankRules.NO_LIMIT:
		var all := Training.held(cls)
		var gone := all - men.filter(func(e): return RankRules.limited(e.t)).size()
		_mine_head.text = "Your clones: %d/%d" % [all, Training.limit(cls)] + (" (%d away)" % gone if gone > 0 else "")
	_mine_head.add_theme_color_override("font_color", UITheme.GOLD if not brass and Training.full(cls) else UITheme.MUTED)
	for e in men:
		var t: Dictionary = e.t
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(104, 92)
		b.set_meta("help", "%s. Click: open his page" % String(Ranks.info(t.rank).n))
		_glass(b, false)
		b.pressed.connect(func(): clone_requested.emit(e))
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", -4)
		UITheme.fill(col)
		col.offset_top = 4
		b.add_child(col)
		var face := HoloHeads.bust(t, 50)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(face)
		var nm := UITheme.title(String(t.name), 15)
		var sub := UITheme.label("", 13, UITheme.MUTED)
		if not brass and Training.learning(t) == cls:
			sub.text = Training.left_words(t)
		elif not brass and Training.learning(t) != "":
			sub.text = "Next: %s" % Classes.info(Training.learning(t)).short
		elif Perks.waiting(t) > 0:
			sub.text = "Perk ready"
			sub.add_theme_color_override("font_color", UITheme.GOLD)
		else:
			sub.text = Ranks.shorten(String(Ranks.info(t.rank).n))
		for l: Label in [nm, sub]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			col.add_child(l)
		_mine.add_child(b)


## Those who can't train for it yet, by name or how many: ". Unassigned: 2".
func _not_yet(short: bool) -> String:
	var men := _men().filter(func(e): return Classes.can_pick(e.t) and Training.learning(e.t) == "" and cls in Training.too_junior(e.t)).map(func(e): return e.t)
	var rank := Handbooks.rank_for(cls)
	if men.is_empty():
		return ""
	if rank != "":
		return ". Rank needed: %s" % Ranks.info(rank).n if short else "Rank needed: %s. Not yet: %s" % [Ranks.info(rank).n, ", ".join(men.map(func(t): return String(t.name)))]
	return ". Unassigned: %d" % men.size() if short else "Unassigned, not yet: %s" % ", ".join(men.map(func(t): return "%s (%d/%d battles)" % ([t.name] + RankRules.battles(t))))


func _fill_foot(open: bool) -> void:
	_clear(_foot)
	if not open:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(UITheme.line_icon("lock", 18, UITheme.MUTED))
		var why := UITheme.label(Handbooks.hint(cls), 15, UITheme.MUTED, true)
		why.custom_minimum_size.x = minf(300.0, UITheme.font().get_string_size(why.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8.0)
		h.add_child(why)
		_foot.add_child(h)
		return
	var can := _pupils()
	if can.is_empty():
		var full := Training.full(cls)
		var l := UITheme.label(Training.full_words(cls) if full else "Training: nobody free" + _not_yet(true), 15, UITheme.GOLD if full else UITheme.MUTED, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_foot.add_child(l)
		return
	var b := UITheme.button("Back to perks" if _picking else ("Train a clone" if can.any(func(p): return p.can == "train") else "Switch a clone"), func(): _pick_mode(not _picking))
	b.name = "Train"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(180, 40)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UITheme.call_to(b, not _picking)
	_foot.add_child(b)


# ---------------------------------------------------------------- the officers' page

## What each of their ranks brings, on top of the class he has.
func _fill_ranks() -> void:
	_clear(_ranks)
	for rank in RankRules.OFFICERS:
		var info := Ranks.info(String(rank))
		var man := {"rank": rank}
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 11)
		_ranks.add_child(row)
		var badge := Ranks.badge(String(rank), 30)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -5)
		row.add_child(col)
		col.add_child(UITheme.title(String(info.n), 16))
		var bits := ["Aim: +%d" % int(info.bonus), "Health: +%d" % int(info.hp), "Orders: %d" % BattleCommand.uses(man)]
		if Officers.weight(man) > 1:
			bits.append("Ship bonus: x%d" % Officers.weight(man))
		col.add_child(UITheme.label("    ".join(bits), 14, UITheme.MUTED))


## The order he can shout goes by his style.
func _fill_orders() -> void:
	_clear(_kit)
	_kit.columns = 2
	_kit_head.text = "Order in a fight"
	for id in Officers.STYLES:
		var s: Dictionary = Officers.STYLES[id]
		var shout := String(s.shout).trim_prefix("Order: ")
		var card := _perk({"icon": String(s.icon), "name": String(s.name), "desc": shout.left(1).to_upper() + shout.substr(1)})
		card.set_meta("help", "Also: " + String(s.ship) % int(Officers.AMOUNT[id]))
		_kit.add_child(card)


## How you get one.
static func _post_words() -> String:
	if not Officers.used():
		return "Officers: set by the tracker"
	if Officers.open_posts() > 0:
		return "Posts open: %d" % Officers.open_posts()
	return "Next officer: %d more soldiers" % Officers.short_of_next()


func _fill_posts() -> void:
	_clear(_foot)
	var l := UITheme.label(_post_words(), 15, UITheme.GOLD if Officers.open_posts() > 0 else UITheme.MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Officers.used():
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.set_meta("help", "1 officer per %d soldiers" % RankRules.MEN_PER_OFFICER)
	_foot.add_child(l)


func _pick_mode(on: bool) -> void:
	_picking = on
	_side_scroll.scroll_vertical = 0
	Sfx.play("ui_tab")
	refresh()


func _fill_tiles() -> void:
	_clear(_tiles)
	var had := Training.counts()
	for c in pages():
		var brass: bool = c == OFFICER
		var info: Dictionary = Classes.info(c) if not brass else {"name": "Officer: on top of a class", "short": "Officer", "icon": "star"}
		var open := brass or Handbooks.known(c)
		var on: bool = c == cls
		var most: int = Training.limit(c) if not brass else RankRules.NO_LIMIT
		var has := int(had.get(c, 0))
		if brass:
			_tiles.add_child(line(40))      # (no class: a line between it and them)
		var b := Button.new()
		b.name = "Tile_" + String(c)
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("help", String(info.name) + (": locked" if not open else ""))
		_glass(b, on, not open)
		b.pressed.connect(func():
			Sfx.play("ui_tab")
			show_class(String(c)))
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		UITheme.fill(col)
		b.add_child(col)
		var tone := UITheme.AMBER_TEXT if on else (UITheme.TEXT if open else UITheme.MUTED)
		var ic := UITheme.line_icon(String(info.icon) if open else "lock", 26, tone)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		var l := UITheme.label(String(info.short), 14, tone)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		col.add_child(l)
		if open and most < RankRules.NO_LIMIT:
			var n := UITheme.label("%d/%d" % [has, most], 13, UITheme.AMBER_TEXT if on else (UITheme.GOLD if has >= most else UITheme.MUTED))
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			n.anchor_left = 1.0
			n.anchor_right = 1.0
			n.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			n.offset_left = -4
			n.offset_right = -4
			n.offset_top = 1
			b.add_child(n)
		_tiles.add_child(b)


# ---------------------------------------------------------------- the right side

func _fill_perks() -> void:
	_clear(_side)
	var brass := cls == OFFICER
	_side_head.text = "Perks" if not brass else "Officer perks"
	var steps := Perks.tree(cls) if not brass else Perks.officer_tree()
	for i in steps.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_side.add_child(row)
		var rank: String = Perks.RANKS[i + (Perks.CLASS_STEPS if brass else 0)]
		var side := VBoxContainer.new()
		side.custom_minimum_size.x = 38
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 0)
		side.mouse_filter = Control.MOUSE_FILTER_PASS
		side.set_meta("help", "From: %s" % String(Ranks.info(rank).n).to_lower())
		row.add_child(side)
		var badge := Ranks.badge(rank, 30)
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		side.add_child(badge)
		var rl := UITheme.label(String(Ranks.info(rank).short), 12, UITheme.MUTED)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		side.add_child(rl)
		for p in steps[i]:
			row.add_child(_perk(Perks.info(String(p.id))))


func _perk(p: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5), Color(UITheme.BLUE, 0.45), 8, 9))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = 1.0
	box.custom_minimum_size.x = 10
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	col.add_child(head)
	var ic := UITheme.line_icon(String(p.icon), 24)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(ic)
	var nm := UITheme.title(String(p.name), 15)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nm.add_theme_constant_override("line_spacing", -7)
	head.add_child(nm)
	col.add_child(_words(String(p.desc), 13))
	if p.has("gives"):
		box.set_meta("help", "A new button in a fight")
	return box


## Who could learn it: click one and he starts.
func _fill_pupils() -> void:
	_clear(_side)
	var info := Classes.info(cls)
	_side_head.text = "Who becomes %s?" % (("a " if not String(info.name).left(1) in ["A", "E", "I", "O", "U"] else "an ") + TrooperPanel._plain(cls))
	var can := _pupils()
	if can.is_empty():
		_picking = false
		_sig = ""
		refresh.call_deferred()
		return
	if can.any(func(p): return p.can == "train"):
		_side.add_child(_words("Training: %s" % Training.terms(cls) + (". Places left: %d" % (Training.limit(cls) - Training.held(cls)) if Training.limit(cls) < RankRules.NO_LIMIT else ""), 14))
	for p in can:
		var t: Dictionary = p.e.t
		var b := Button.new()
		b.name = "Pupil_%d" % int(t.get("uid", 0))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 56
		b.set_meta("help", "Click: " + ("switch now" if p.can == "switch" else "start training"))
		_glass(b, false)
		b.pressed.connect(_enrol.bind(t, String(p.can)))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		UITheme.fill(row)
		row.offset_left = 8
		row.offset_right = -12
		b.add_child(row)
		var face := HoloHeads.bust(t, 46, HoloHeads.HURT if t.get("wounded", false) else HoloHeads.BLUE)
		face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(face)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", -3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UITheme.title(Ranks.called(t), 17))
		col.add_child(UITheme.label("Now: %s" % TrooperPanel._plain(Classes.of(t)) + Training.last_chance(t), 14, UITheme.MUTED))
		var no := Brig.leave_problem(t)
		if no == "" and p.can != "switch":
			no = Works.words(t)
		b.disabled = no != ""
		var how := UITheme.label(no, 14, UITheme.GOLD) if no != "" else UITheme.label("Switch now" if p.can == "switch" else "%d turns" % Training.turns(cls), 15, UITheme.GREEN if p.can == "switch" else UITheme.TEXT)
		how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(how)
		_side.add_child(b)
	var young := _not_yet(false)
	if young != "":
		_side.add_child(_words(young, 14))


func _enrol(t: Dictionary, how: String) -> void:
	if (Training.switch_to(t, cls) if how == "switch" else Training.start(t, cls)) != "":
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	Game.changed.emit()
	refresh()


# ---------------------------------------------------------------- small parts

func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _words(text: String, px: int) -> Label:
	var l := UITheme.label(text, px, UITheme.MUTED, true)
	l.add_theme_constant_override("line_spacing", -4)
	return l


func _card(icon: String, title: String, words: String) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5), Color(UITheme.BLUE, 0.5), 8, 9))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var ic := UITheme.line_icon(icon, 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UITheme.title(title, 17))
	col.add_child(_words(words, 14))
	return box


## A thin upright line between two kinds of thing in a row.
static func line(high: float) -> Control:
	var l := ColorRect.new()
	l.color = Color(UITheme.LINE, 0.4)
	l.custom_minimum_size = Vector2(1, high)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_right", 4)
	pad.add_child(l)
	return pad


## A tile: amber when it's the one, faint when it's locked.
static func _glass(b: Button, on: bool, faint := false) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb: StyleBoxFlat = UITheme.hot_box(UITheme.AMBER_DEEP, 0) if on else UITheme.box(Color(UITheme.BLUE_DEEP, 0.35 if faint else 0.6), Color(UITheme.BLUE, 0.28 if faint else 0.75), 8, 0)
		if not on and st != "normal" and st != "disabled":
			sb.bg_color = Color(UITheme.BLUE, 0.3)
			sb.border_color = UITheme.LINE
		b.add_theme_stylebox_override(st, sb)
