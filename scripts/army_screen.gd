extends Control
## Your detachments, at the management terminal in the hangar. The detachment
## stands on the projector in the middle, its leader in front. On the left the
## others aboard the same ship, on the right the men you can put in it. A click
## on a man on the projector picks him: make him the leader, or send him to the
## reserves. The rules are in Game (new_team, move_man, set_leader, disband);
## whoever goes down in the gunship is picked there (Muster).
##
## A full detachment (TeamSize: four at first, more with research) takes nobody
## else: then the right list is for swapping. Pick a man on the projector, then
## the one who takes his place.
##
## A second page shows every rank and who holds it (RanksPage), with the
## officers up for an open post behind it (OfficerPick). The clones of a LEGO
## tracker have no such limits: there the second page is the list of
## promotions to copy into the tracker.

signal closed(army_id: int, squad_name: String)      ## ... on the detachment that was on show

const LEFT := 292.0
const RIGHT := 306.0
const TOP := 104.0

var _army := -1                       ## the ship (or garrison) looked at
var _sq := {}                         ## the detachment on the projector
var _man := {}                        ## the man picked on it
var _page := "teams"
var _said := ""                       ## why the last thing you tried didn't work

var _head: HBoxContainer
var _name: LineEdit
var _sub: VBoxContainer
var _stage: TeamStage
var _left: GlassPane
var _right: GlassPane
var _list: VBoxContainer
var _teams: VBoxContainer             ## her detachments, in a scroll box: small ones add up
var _teams_scroll: ScrollContainer
var _free_head: Label
var _full: VBoxContainer              ## "Full: 4/4", over the list on the right
var _free: VBoxContainer
var _free_scroll: ScrollContainer
var _bar: HBoxContainer
var _empty: Label
var _note: Label
var _promo: GlassPane
var _promo_col: VBoxContainer
var _promo_btn: Button
var _done_btn: Button                 ## with its Esc cap: on the detachments page, where Esc closes
var _done_plain: Button               ## without: on the pages where Esc goes one back
var _news_btn: Button                 ## the last promotions, from the ranks page
var _ranks: RanksPage
var _pick: OfficerPick
var _filling := false


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	UITheme.fill(dim)
	add_child(dim)

	_stage = TeamStage.new()
	_stage.anchor_right = 1
	_stage.anchor_bottom = 1
	_stage.offset_left = 34 + LEFT + 6
	_stage.offset_right = -34 - RIGHT - 6
	_stage.offset_top = 92
	_stage.offset_bottom = -128
	add_child(_stage)
	_stage.picked.connect(func(t: Dictionary):
		_man = {} if t.is_empty() or is_same(t, _man) else t
		_said = ""
		if not t.is_empty():
			Sfx.play("ui_click")
		if _is_full():
			_fill_free(_here())      # (now they can take his place)
			_fit()
		_fill_bar())

	# ---- over the men: the detachment's name (type over it) and what it is
	_head = HBoxContainer.new()
	_head.anchor_right = 1
	_head.offset_left = 34 + LEFT
	_head.offset_right = -34 - RIGHT
	_head.offset_top = 22
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 6)
	add_child(_head)
	_name = LineEdit.new()
	_name.max_length = Game.TEAM_NAME_MAX
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.expand_to_text_length = true
	_name.context_menu_enabled = false
	_name.custom_minimum_size.x = 60
	_name.add_theme_font_override("font", UITheme.font(700))
	_name.add_theme_font_size_override("font_size", 32)
	_name.add_theme_color_override("font_color", UITheme.TEXT)
	_name.add_theme_color_override("font_uneditable_color", UITheme.TEXT)
	for st in ["normal", "read_only"]:
		_name.add_theme_stylebox_override(st, UITheme.box(Color.TRANSPARENT, Color.TRANSPARENT, 8, 2))
	_name.add_theme_stylebox_override("focus", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5), UITheme.GOLD, 8, 2))
	_name.text_submitted.connect(func(_t: String): _name.release_focus())
	_name.focus_exited.connect(_rename)
	_head.add_child(_name)
	var pen := UITheme.icon_button("pen", "", func():
		_name.grab_focus()
		_name.select_all(), 18)
	pen.name = "Pen"
	pen.flat = true
	pen.tooltip_text = "Rename"
	pen.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(pen)
	_sub = VBoxContainer.new()
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.add_theme_constant_override("separation", -3)
	_sub.anchor_right = 1
	_sub.offset_left = _head.offset_left
	_sub.offset_right = _head.offset_right
	_sub.offset_top = 68
	add_child(_sub)
	_empty = UITheme.label("Empty", 18, UITheme.MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_empty)
	_stage.add_child(_empty)

	# ---- under them: the man you picked, or what you can do with the lot
	_bar = HBoxContainer.new()
	_bar.anchor_right = 1
	_bar.anchor_top = 1
	_bar.anchor_bottom = 1
	_bar.offset_left = 34 + LEFT
	_bar.offset_right = -34 - RIGHT
	_bar.offset_top = -118
	_bar.offset_bottom = -76
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("separation", 10)
	add_child(_bar)

	_left = GlassPane.new(0.05)
	_left.offset_left = 34
	_left.offset_right = 34 + LEFT
	_left.offset_top = TOP - 40
	add_child(_left)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	_left.add_child(_list)
	_right = GlassPane.new(-0.025)            # (it can be tall: more of a lean and the scroll box cuts its first line)
	_right.anchor_left = 1
	_right.anchor_right = 1
	_right.offset_left = -34 - RIGHT
	_right.offset_right = -34
	_right.offset_top = TOP - 40
	add_child(_right)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 6)
	_right.add_child(rcol)
	_free_head = UITheme.title("Add soldiers", 22)
	rcol.add_child(_free_head)
	_full = VBoxContainer.new()
	_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full.add_theme_constant_override("separation", -3)
	rcol.add_child(_full)
	_free_scroll = ScrollContainer.new()
	_free_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rcol.add_child(_free_scroll)
	_free = VBoxContainer.new()
	_free.add_theme_constant_override("separation", 5)
	_free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.scroll_into(_free_scroll, _free)

	# ---- the promotions page
	_promo = GlassPane.new(0.0, true, 20)
	_promo.anchor_left = 0.5
	_promo.anchor_right = 0.5
	_promo.offset_left = -360
	_promo.offset_right = 360
	_promo.offset_top = 60
	_promo.hide()
	add_child(_promo)
	_promo_col = VBoxContainer.new()
	_promo_col.add_theme_constant_override("separation", 10)
	_promo.add_child(_promo_col)

	# ---- the ranks page, and the officers you can pick from
	_ranks = RanksPage.new()
	_ranks.hide()
	add_child(_ranks)
	_ranks.picked.connect(_find)
	_ranks.recruit.connect(func(): _turn("officers"))
	_pick = OfficerPick.new()
	_pick.hide()
	add_child(_pick)
	_pick.done.connect(func(t: Dictionary):
		_turn("ranks")
		if not t.is_empty():
			_find(t))

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_top = -62
	foot.offset_bottom = -20
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	_done_btn = UITheme.key_button("Esc", "Done", close)
	foot.add_child(_done_btn)
	_done_plain = UITheme.button("Done", close)
	_done_plain.focus_mode = Control.FOCUS_NONE
	foot.add_child(_done_plain)
	_promo_btn = UITheme.icon_button("up", "Promotions", func(): _turn(_up()))
	_promo_btn.name = "Second"
	_promo_btn.custom_minimum_size = Vector2(0, 44)
	foot.add_child(_promo_btn)
	_news_btn = UITheme.icon_button("up", "Last promotions", func(): _turn("promos"))
	_news_btn.name = "News"
	_news_btn.custom_minimum_size = Vector2(0, 44)
	foot.add_child(_news_btn)
	Sfx.wire_buttons(foot)
	_note = UITheme.label("", 16, UITheme.ACCENT)
	_note.anchor_right = 1
	_note.anchor_top = 1
	_note.anchor_bottom = 1
	_note.offset_left = _bar.offset_left
	_note.offset_right = _bar.offset_right
	_note.offset_top = -146
	_note.offset_bottom = -122
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_note)
	for c in [_list, _free, _bar, _promo_col]:
		Sfx.wire_buttons(c)            # (and whatever is put in them later)
	resized.connect(_fit)
	Game.changed.connect(func():
		if visible and not _filling and not _name.has_focus():
			refresh())


## page: "teams", "ranks" or "promos". army and team: which detachment to start on.
func open(page := "teams", army := -1, team := "") -> void:
	show()
	_man = {}
	_said = ""
	_stage.wake(true)
	var a := Game.army_by_id(army)
	if a.is_empty() or a.faction != Game.REPUBLIC:
		a = Game.army_by_id(_army)
	if a.is_empty() or not ships().any(func(s): return is_same(s, a)):
		a = ships()[0] if not ships().is_empty() else {}
	_army = int(a.get("id", -1))
	_sq = {}
	for sq in a.get("squads", []):
		if _sq.is_empty() or (team != "" and String(sq.name) == team):
			_sq = sq
	_turn(page if page in ["promos", "ranks"] else "teams")


func close() -> void:
	if not visible:
		return
	if _name.has_focus():
		_name.release_focus()
	hide()
	_stage.wake(false)
	var last := String(_sq.get("name", ""))
	_sq = {}
	_man = {}
	Game.tidy_teams()
	closed.emit(_army, last)


## Put away without a word (a load, or the way back to the title).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _stage != null and not visible:
		_stage.wake(false)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			if _page != "teams":
				_turn(_up())
			elif not _man.is_empty():
				_man = {}
				if _is_full():
					_fill_free(_here())
					_fit()
				_fill_bar()
			else:
				close()
		KEY_E:
			close()
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			if _page != "teams" or _here().is_empty() or _here().squads.is_empty():
				return
			var all: Array = _here().squads
			var at: int = all.find_custom(func(s): return is_same(s, _sq))
			_show_team(all[posmod(at + (-1 if event.keycode in [KEY_UP, KEY_W] else 1), all.size())])
		_:
			return
	get_viewport().set_input_as_handled()


## Where the second button goes from here.
func _up() -> String:
	if Game.json_led:
		return "promos" if _page == "teams" else "teams"
	return {"teams": "ranks", "ranks": "teams"}.get(_page, "ranks")


func _turn(page: String) -> void:
	_page = page
	var teams := page == "teams"
	for c in [_head, _sub, _stage, _bar, _left, _right, _note]:
		c.visible = teams
	_promo.visible = page == "promos"
	_ranks.visible = page == "ranks"
	_pick.visible = page == "officers"
	_stage.wake(teams)
	_done_btn.visible = teams
	_done_plain.visible = not teams
	var to: Array = {"promos": ["Promotions", "up"], "ranks": ["Ranks", "star"], "teams": ["Detachments", "person"]}[_up()]
	_promo_btn.text = to[0]
	_promo_btn.icon = UITheme.line_tex(to[1])
	UITheme.call_to(_promo_btn, teams and Officers.open_posts() > 0)
	_news_btn.visible = page == "ranks" and not Game.promotions.is_empty()
	if page == "officers":
		_pick.open(_here())
	else:
		refresh()


## Show this man, in his detachment.
func _find(t: Dictionary) -> void:
	for a in ships():
		for sq in a.squads:
			if sq.troopers.any(func(m): return is_same(m, t)):
				_army = int(a.id)
				_sq = sq
				_man = t
				_said = ""
				_turn("teams")
				return


# ================================================================ data

## Your ships, and the garrisons with men in them. The Mixoo-1 first.
static func ships() -> Array:
	var out := Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and (a.get("ship", "") != "" or a.squads.any(func(s): return not s.troopers.is_empty())))
	out.sort_custom(func(x, y): return x.get("ship", "") == "mixoo" and y.get("ship", "") != "mixoo")
	return out


## The detachment's leader: the man you picked, or the highest rank in it.
static func commanding_officer(sq: Dictionary) -> Dictionary:
	return Game.leader_of(sq)


func _here() -> Dictionary:
	return Game.army_by_id(_army)


## Your other ships and garrisons whose men can come across right now.
func _near(a: Dictionary) -> Array:
	return ships().filter(func(o): return not is_same(o, a) and Game.ferry_problem(o, a) == "")


func _where(a: Dictionary) -> String:
	if Game.in_transit(a):
		return "In transit to %s" % Game.planets[a.path[a.path.size() - 1]].name
	if Game.planets.has(a.get("planet", "")):
		return "At %s" % Game.planets[a.planet].name
	return "In deep space"


static func _men(n: int) -> String:
	return "%d %s" % [n, "man" if n == 1 else "men"]


static func _job(t: Dictionary) -> String:
	var n := String(Classes.info(Classes.of(t)).name)
	if RankRules.unassigned(t):
		n += ", unassigned"
	if RankRules.limited(t) and Officers.style(t) != "":
		n += ", %s officer" % String(Officers.info(Officers.style(t)).name).to_lower()
	if t.get("wounded", false):
		return "%s, wounded" % n
	if Works.busy(t):
		return "%s, %s" % [n, Works.words(t).to_lower()]
	if t.has("learn"):
		return "%s, in training" % n
	return n


# ================================================================ the screen

func refresh() -> void:
	match _page:
		"promos":
			_fill_promos()
			return
		"ranks":
			_ranks.refresh()
			return
		"officers":
			_pick.refresh()
			return
	_filling = true
	var a := _here()
	if a.is_empty():
		var all := ships()
		a = all[0] if not all.is_empty() else {}
		_army = int(a.get("id", -1))
	if not a.is_empty() and not a.squads.any(func(s): return is_same(s, _sq)):
		_sq = a.squads[0] if not a.squads.is_empty() else {}
	if not _man.is_empty() and not _sq.get("troopers", []).any(func(t): return is_same(t, _man)):
		_man = {}
	_fill_list(a)
	_fill_free(a)
	var men: Array = _sq.get("troopers", []).duplicate()
	men.sort_custom(TeamSize.before)
	var boss := Game.leader_of(_sq)
	if not boss.is_empty():
		men.erase(boss)
		men.push_front(boss)
	var spare: bool = _sq.get("spare", false)
	var go := TeamSize.landing(men.filter(Works.fit))
	_stage.show_men(men, not spare, men.filter(Works.busy) if spare or TeamStats.waiting(_sq) == 0 else men.filter(func(t): return not t.get("wounded", false) and not go.any(func(o): return is_same(o, t))))
	_empty.visible = men.is_empty()
	_empty.text = "No one aboard" if _sq.is_empty() else "Empty"
	_head.visible = not _sq.is_empty()
	if not _name.has_focus():
		_name.text = String(_sq.get("name", ""))
	_name.editable = not spare
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE if spare else Control.MOUSE_FILTER_STOP
	_head.get_node("Pen").visible = not spare
	for c in _sub.get_children():
		_sub.remove_child(c)
		c.queue_free()
	if not men.is_empty():
		_sub.add_child(TeamStats.block(_sq, 17, true, true))
	_fill_bar()
	_fit()
	_filling = false


## The left pane: the ship, her detachments, and a new one.
func _fill_list(a: Dictionary) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if a.is_empty():
		_list.add_child(UITheme.title("No ships yet", 22))
		return
	var all := ships()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	_list.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	var nm := UITheme.title(String(a.name), 22)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	names.add_child(nm)
	names.add_child(UITheme.label("%s, %s" % [_where(a), "%d of %d berths" % [Game.army_size(a), Game.ship_capacity(a)] if a.has("ship") else _men(Game.army_size(a))], 15, UITheme.MUTED))
	if all.size() > 1:
		for step in [-1, 1]:
			var b := UITheme.icon_button("left" if step < 0 else "right", "", func():
				var at: int = all.find_custom(func(s): return is_same(s, a))
				_army = int(all[posmod(at + step, all.size())].id)
				_sq = {}
				_said = ""
				refresh())
			b.tooltip_text = "Your other ships"
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(b)
	var was := _teams_scroll.scroll_vertical if is_instance_valid(_teams_scroll) else 0
	_teams_scroll = ScrollContainer.new()
	_teams_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(_teams_scroll)
	_teams = VBoxContainer.new()
	_teams.add_theme_constant_override("separation", 7)
	_teams.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.scroll_into(_teams_scroll, _teams)
	for sq in a.squads:
		if not sq.get("spare", false) or not sq.troopers.is_empty():
			_teams.add_child(_team_row(sq))
	_teams_scroll.set_deferred("scroll_vertical", was)
	var add := UITheme.icon_button("plus", "New detachment", func():
		_said = ""
		_show_team(Game.new_team(a)))
	add.name = "New"
	add.custom_minimum_size.y = 42
	add.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list.add_child(add)
	var how := VBoxContainer.new()
	how.name = "Limits"
	how.add_theme_constant_override("separation", -3)
	for l in TeamStats.limits():
		how.add_child(UITheme.label(l, 14, UITheme.MUTED))
	_list.add_child(how)


func _show_team(sq: Dictionary) -> void:
	_sq = sq
	_man = {}
	refresh()


func _team_row(sq: Dictionary) -> Button:
	var on := is_same(sq, _sq)
	var spare: bool = sq.get("spare", false)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 56
	b.pressed.connect(func():
		_said = ""
		_show_team(sq))
	UITheme.call_to(b, on)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	UITheme.fill(row)
	row.offset_left = 7
	row.offset_right = -10
	b.add_child(row)
	var boss := Game.leader_of(sq)
	if boss.is_empty() or spare:
		var hold := CenterContainer.new()
		hold.custom_minimum_size.x = 44
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.add_child(UITheme.line_icon("person", 28, UITheme.MUTED))
		row.add_child(hold)
	else:
		var pic := HoloHeads.bust(boss, 44, HoloHeads.HURT if boss.get("wounded", false) else HoloHeads.BLUE)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var who := "Commander: %s" % TeamStats.commander(sq)
	if Brig.guards(sq):
		who = "On guard: brig"
	elif who.length() > 29:              # (a long rank needs the whole line)
		who = TeamStats.commander(sq)
	for e in [UITheme.title(String(sq.name), 18, UITheme.AMBER_TEXT if on else UITheme.TEXT),
			UITheme.label("Empty" if boss.is_empty() else ("Not in a detachment" if spare else who), 14, UITheme.MUTED)]:
		e.clip_text = true
		e.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(e)
	if not boss.is_empty():
		row.add_child(UITheme.label(TeamStats.strength(sq), 17, UITheme.ACCENT if TeamStats.short(sq) else UITheme.TEXT))
	return b


## A wounded man keeps his place in the squad, though its size counts only men
## who are fit.
func _full_text() -> String:
	var hurt: int = _sq.troopers.filter(func(t): return t.get("wounded", false)).size()
	return "Squad full: %d/%d" % [_sq.troopers.size(), TeamSize.limit()] + (", wounded: %d" % hurt if hurt > 0 else "")


## The right pane: everyone aboard who isn't in this detachment, by the one
## they're in, then the men of your other ships at the same world.
func _fill_free(a: Dictionary) -> void:
	var at := _free_scroll.scroll_vertical
	for c in _free.get_children():
		_free.remove_child(c)
		c.queue_free()
	for c in _full.get_children():
		_full.remove_child(c)
		c.queue_free()
	var full := _is_full()
	_free_head.text = "Add soldiers" if not full else ("Swap soldiers" if _man.is_empty() else "Swap for %s" % _man.name)
	_full.visible = full
	if full:
		_full.add_child(UITheme.label(_full_text(), 15, UITheme.MUTED))
	if a.is_empty():
		return
	_gap(6)
	var n := 0
	for o in [a] + _near(a):
		var groups: Array = o.squads.filter(func(s): return not is_same(s, _sq) and not s.troopers.is_empty())
		groups.sort_custom(func(x, y): return x.get("spare", false) and not y.get("spare", false))
		for sq in groups:
			var where := String(sq.name) if is_same(o, a) else "%s, %s" % [sq.name, o.name]
			var h := UITheme.label(where, 15, UITheme.MUTED)
			h.clip_text = true
			h.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_free.add_child(h)
			var men: Array = sq.troopers.duplicate()
			men.sort_custom(TeamSize.before)
			for t in men:
				_free.add_child(_man_row(t, a))
				n += 1
	if n == 0:
		_free.add_child(UITheme.label("No one left to add" if not _sq.is_empty() else "No one aboard", 16, UITheme.MUTED))
	# Out on an expedition: off this ship, and back in some turns.
	for g in Expeditions.out():
		var gone: Array = g.men.filter(func(m): return int(m.army) == int(a.id))
		if gone.is_empty():
			continue
		_free.add_child(UITheme.label("%s: %s, %s" % ["Ambushed" if g.has("trap") else "Expedition", Contacts.unit(String(g.reg)), Contacts.turns(Expeditions.turns_left(g))], 15, UITheme.ACCENT if g.has("trap") else UITheme.MUTED))
		for m in gone:
			_free.add_child(UITheme.label(Ranks.called(m.t), 17, Color(UITheme.TEXT, 0.6)))
	_gap(6)
	_free_scroll.set_deferred("scroll_vertical", at)


func _gap(h: float) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = h
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_free.add_child(g)


func _man_row(t: Dictionary, a: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	b.disabled = _sq.is_empty()
	b.set_meta("uid", int(t.get("uid", 0)))
	var full := _is_full()
	var swap := full and not _man.is_empty()
	b.tooltip_text = "Swap: %s for %s" % [_man.name, t.name] if swap else (_full_text() if full else "Add %s to %s" % [t.name, _sq.get("name", "")])
	b.pressed.connect(func(): _add(t, a))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	UITheme.fill(row)
	row.offset_left = 6
	row.offset_right = -10
	b.add_child(row)
	var hurt: bool = t.get("wounded", false)
	var pic := HoloHeads.bust(t, 36, HoloHeads.HURT if hurt else HoloHeads.BLUE)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", -8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	for e in [UITheme.title(String(t.name), 17), UITheme.label(_job(t), 14, UITheme.ACCENT if hurt else UITheme.MUTED)]:
		e.clip_text = true
		e.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(e)
	if TeamStats.scar(t) != null and not hurt:
		var scar := TeamStats.scar(t, 17)
		scar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(scar)
	if Ranks.icon(String(t.get("rank", "private"))) != null:
		row.add_child(Ranks.badge(String(t.rank), 22))
	row.add_child(UITheme.line_icon("swap" if swap else ("lock" if full else "plus"), 18, UITheme.GOLD if swap else (UITheme.MUTED if full else UITheme.BLUE)))
	return b


## No room for anybody else in the one on the projector.
func _is_full() -> bool:
	return not _sq.is_empty() and TeamSize.room(_sq) <= 0


func _add(t: Dictionary, a: Dictionary) -> void:
	if _is_full() and not _man.is_empty():
		_said = Game.swap_men(_man, t, a, _sq)
		if _said == "":
			_man = {}
	else:
		_said = Game.move_man(t, a, _sq)
	Sfx.play("ui_confirm" if _said == "" else "ui_refused")
	refresh()


## Under the men: whoever you picked and what you can do with him, or what
## you can do with the whole detachment.
func _fill_bar() -> void:
	_stage.chosen = _man
	_note.text = _said
	_note.add_theme_color_override("font_color", UITheme.ACCENT)
	if _said == "" and not _man.is_empty() and RankRules.waits(_man):
		_note.text = "Promotion: %s, %s" % [String(Ranks.info(RankRules.next(_man)).n).to_lower(), RankRules.wait_words(_man)]
		_note.add_theme_color_override("font_color", UITheme.TEXT)
	for c in _bar.get_children():
		_bar.remove_child(c)
		c.queue_free()
	var spare: bool = _sq.get("spare", false)
	if _man.is_empty():
		if Brig.guards(_sq):
			var stay := Brig.close_problem()
			var off := _btn("Off guard", "lock", "Close the brig", func():
				_said = Brig.close()
				Sfx.play("ui_confirm" if _said == "" else "ui_refused")
				refresh())
			off.disabled = stay != ""
			off.tooltip_text = stay if stay != "" else "Brig closed, detachment free for missions"
			if stay != "" and _said == "":
				_note.text = stay
				_note.add_theme_color_override("font_color", UITheme.TEXT)
			return
		if Handbooks.known("mp") and not _sq.is_empty() and not spare and is_same(_here(), Game.mixoo_ship()):
			var why := Brig.post_problem(_here(), _sq)
			var on := _btn("Guard", "lock", "Guard the brig", func():
				_said = Brig.post(_here(), _sq)
				Sfx.play("ui_confirm" if _said == "" else "ui_refused")
				refresh())
			on.disabled = why != ""
			on.tooltip_text = why if why != "" else "Stays aboard, not available for missions"
		if not _sq.is_empty() and not spare:
			_btn("Disband", "x", "Disband" if not _sq.troopers.is_empty() else "Cancel", func():
				Game.disband(_here(), _sq)
				_sq = {}
				refresh()).tooltip_text = "Reserves: not in a detachment"
		return
	var t := _man
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -3)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	col.add_child(top)
	if Ranks.icon(String(t.rank)) != null:
		top.add_child(Ranks.badge(String(t.rank), 22))
	top.add_child(UITheme.title(String(t.name), 20))
	if Downed.before(t):
		var mark := TeamStats.scar(t, 17)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(mark)
		var words := UITheme.label(TeamStats.scar_words(t), 15, UITheme.GOLD)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_STOP
		words.set_meta("help", TeamStats.scar_help(t))
		top.add_child(words)
	var rec := Game.record_of(t)
	var did := _job(t)
	if int(rec.fought) > 0:
		did += ", %d %s, %d %s" % [rec.fought, "fight" if int(rec.fought) == 1 else "fights", rec.kills, "kill" if int(rec.kills) == 1 else "kills"]
	col.add_child(UITheme.label(did, 15, UITheme.MUTED))
	if spare:
		return
	if not is_same(Game.leader_of(_sq), t):
		UITheme.call_to(_btn("Lead", "star", "Make commander", func():
			Game.set_leader(_sq, t)
			_man = {}
			Sfx.play("ui_confirm")
			refresh()))
	_btn("Out", "down", "To the reserves", func():
		var a := _here()
		_said = Game.move_man(t, a, Game.reserves_of(a))
		_man = {}
		refresh())


func _btn(id: String, icon: String, text: String, on: Callable) -> Button:
	var b := UITheme.icon_button(icon, text, on)
	b.name = id
	b.custom_minimum_size.y = 40
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(b)
	return b


func _rename() -> void:
	if _sq.is_empty() or not visible:
		return
	_said = Game.rename_team(_here(), _sq, _name.text)
	_name.text = String(_sq.name)
	refresh()


## The panes are as tall as what's in them, up to the footer.
func _fit() -> void:
	var most := size.y - _right.offset_top - 150.0
	_free_scroll.custom_minimum_size.y = clampf(_free.get_combined_minimum_size().y, 40.0, most - (_full.get_combined_minimum_size().y if _full.visible else 0.0))
	if is_instance_valid(_teams_scroll):
		_teams_scroll.custom_minimum_size.y = clampf(_teams.get_combined_minimum_size().y, 0.0, most - 118.0)
	_left.size.y = 0
	_right.size.y = 0


# ================================================================ promotions

## Who got promoted in the field, newest first, with a button that copies the
## list so you can update the clone army tracker.
func _fill_promos() -> void:
	for c in _promo_col.get_children():
		_promo_col.remove_child(c)
		c.queue_free()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_promo_col.add_child(top)
	var h := UITheme.title("Promotions", 28)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(h)
	if not Game.promotions.is_empty():
		if Game.json_led:
			var copy := UITheme.icon_button("book", "Copy for tracker", Callable())
			copy.pressed.connect(func():
				DisplayServer.clipboard_set(Game.promotions_text())
				copy.text = "Copied")
			top.add_child(copy)
		top.add_child(UITheme.icon_button("x", "Clear", func():
			Game.promotions.clear()
			Game.queue_save()
			_fill_promos()))
	if Game.sync_promotions:
		var sync := HBoxContainer.new()
		sync.add_theme_constant_override("separation", 10)
		_promo_col.add_child(sync)
		var l := UITheme.label("Tracker file:", 16, UITheme.MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.set_meta("help", "Tracker > Barracks > Backup and restore > Import from game. Old promotions are skipped.")
		sync.add_child(l)
		sync.add_child(UITheme.icon_button("map", "Show file", func():
			Game.write_promo_file()
			OS.shell_show_in_file_manager(Game.promo_file_path())))
	if Game.promotions.is_empty():
		_promo_col.add_child(UITheme.label("No promotions yet", 18))
	else:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = clampf(Game.promotions.size() * 42.0, 42.0, 380.0)
		_promo_col.add_child(scroll)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		UITheme.scroll_into(scroll, col)
		for p in Game.promotions:
			var line := HBoxContainer.new()
			line.custom_minimum_size.y = 36
			line.add_theme_constant_override("separation", 12)
			col.add_child(line)
			var who := UITheme.title(String(p.name), 19)
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(who)
			for k in [p.from, "", p.to]:
				if String(k) == "":
					line.add_child(UITheme.line_icon("right", 16, UITheme.MUTED))
					continue
				if Ranks.icon(String(k)) != null:
					line.add_child(Ranks.badge(String(k), 26))
				line.add_child(UITheme.label(Ranks.named(String(k)), 17, UITheme.TEXT if is_same(k, p.to) else UITheme.MUTED))
	_promo.size.y = 0
