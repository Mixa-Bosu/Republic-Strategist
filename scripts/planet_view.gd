extends Control

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## One of your planets up close, redone in Casper's glass look (Dec 22: "When
## you open a planet it still looks a bit old compared to everything else,
## lets redo that screen"): the real globe with your ships round it (see
## PlanetStage), what's there in the pane on the left, and everything about
## the thing you picked in the pane on the right. No pop-ups: building,
## patients, hulls and patrols are all cards in that pane.

signal closed
signal import_requested

const TABS := [["surface", "Surface", "planet"], ["orbit", "Orbit", "shield"], ["patrol", "Patrol", "patrol"], ["ships", "Ships", "ship"]]
const TAB_HELP := {
	"surface": "What's built on the ground: docks, infirmaries, factories, research.",
	"orbit": "What guards the sky: satellites, mines and gun platforms that fight in the space battle when this world is attacked.",
	"patrol": "One detachment can patrol a world you hold: it keeps order, wins the people over and is first to fight if the droids land. Military Police are best at it.",
	"ships": "Your ships over this world, and who's aboard.",
}
const ICON := {"dock": "helmet", "infirmary": "med", "factory": "wrench", "ioncannon": "bolt", "lab": "flask",
	"sat": "comm", "mines": "bomb", "ionmines": "jam", "platform": "target", "comsat": "broad"}
## What each thing does, in one line. (The long version is its tooltip.)
const SHORT := {
	"dock": "Clones from your tracker land here, one every 3 turns.",
	"infirmary": "Heals 3 wounded men at a time.",
	"factory": "Builds bigger ships, and ARC-170s once you've unlocked them.",
	"ioncannon": "Stuns an attacking warship every four minutes.",
	"lab": "Vale's research runs 25% faster.",
	"sat": "Three satellites that shoot down fighters.",
	"mines": "Six laser mines across the approach.",
	"ionmines": "Four mines that strip shields.",
	"platform": "Heavy guns that hold off frigates and up.",
	"comsat": "Your ships here do 15% more damage.",
	"shuttle": "Small, fast and hard to spot. Good for scouting.",
	"dropship": "Carries 16. Picks up escape pods in battle.",
	"venator": "Carries 40, heavy guns, room for three fighter squadrons.",
	"command": "The toughest hull. Sharpens the whole fleet's aim.",
}
const LEFT := 300.0
const RIGHT := 330.0
const TOP := 118.0

var planet_id := ""
var _tab := "surface"
var _slot := 0                     # the pad picked on the Surface tab
var _orbit := 0                    # ... and the slot on the Orbit tab
var _ship := -1                    # ... and the ship on the Ships tab
var _tick := 0.0
var _sig := ""

var _stage: PlanetStage
var _tags: Control                 # draws the names and pads over the globe
var _hits: Array = []              # [{rect, tab, i}] from the last frame, for clicks
var _over := {}                    # the one under the mouse
var _title: Label
var _facts: HBoxContainer
var _purse: HBoxContainer
var _left: GlassPane
var _right: GlassPane
var _tab_btns := {}
var _list: VBoxContainer
var _more: VBoxContainer
var _more_scroll: ScrollContainer
var _more_pad: MarginContainer
var _pics := {}                    # the tags' icons, held here or they're gone before they're painted
var _sync: Button


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dark := ColorRect.new()
	dark.color = Color(0.004, 0.006, 0.014)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dark)
	add_child(dark)
	_tags = Control.new()
	UITheme.fill(_tags)
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.draw.connect(_draw_tags)
	add_child(_tags)

	_title = UITheme.title("", 40)
	_title.position = Vector2(34, 18)
	add_child(_title)
	_facts = HBoxContainer.new()
	_facts.position = Vector2(36, 72)
	_facts.add_theme_constant_override("separation", 20)
	add_child(_facts)
	_purse = HBoxContainer.new()
	_purse.anchor_left = 1
	_purse.anchor_right = 1
	_purse.offset_right = -36
	_purse.offset_top = 34
	_purse.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_purse.add_theme_constant_override("separation", 20)
	add_child(_purse)

	_left = GlassPane.new(0.05)
	_left.offset_left = 34
	_left.offset_right = 34 + LEFT
	_left.offset_top = TOP
	_left.custom_minimum_size.x = LEFT
	add_child(_left)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 9)
	_left.add_child(lcol)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	lcol.add_child(tabs)
	for t in TABS:
		tabs.add_child(_make_tab(t[0], t[1], t[2]))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	lcol.add_child(_list)

	_right = GlassPane.new(-0.05)
	_right.anchor_left = 1
	_right.anchor_right = 1
	_right.offset_left = -34 - RIGHT
	_right.offset_right = -34
	_right.offset_top = TOP - 34.0
	_right.custom_minimum_size.x = RIGHT
	add_child(_right)
	_more_scroll = ScrollContainer.new()
	_more_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right.add_child(_more_scroll)
	_more = VBoxContainer.new()
	_more.add_theme_constant_override("separation", 9)
	_more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_pad = MarginContainer.new()      # (room for the scroll bar)
	_more_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_scroll.add_child(_more_pad)
	_more_pad.add_child(_more)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_top = -66
	foot.offset_bottom = -22
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	foot.add_child(UITheme.key_button("Esc", "Back to the holotable", close))
	_sync = UITheme.icon_button("person", "Sync tracker", func(): import_requested.emit())
	_sync.custom_minimum_size = Vector2(0, 44)
	foot.add_child(_sync)
	Sfx.wire_buttons(self)
	Game.changed.connect(func(): if visible: refresh())


func _make_tab(id: String, text: String, icon: String) -> Button:
	var b := UITheme.button("", func(): _pick_tab(id))
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = TAB_HELP[id]
	b.set_meta("help", TAB_HELP[id])
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(v)
	b.add_child(v)
	var i := UITheme.line_icon(icon, 20)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(i)
	var l := UITheme.label(text, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	_tab_btns[id] = {"button": b, "icon": i, "label": l}
	return b


func open(pid: String, tab := "surface") -> void:
	planet_id = pid
	_tab = tab
	_ship = -1
	_slot = 0
	_orbit = 0
	# The first free pad is picked, so what you can build is right there.
	var slots: Array = Game.planets[pid].get("slots", [])
	for i in slots.size():
		if slots[i].unlocked and slots[i].kind == "":
			_slot = i
			break
	var orbs := _orbitals()
	for i in orbs.size():
		if orbs[i].is_empty():
			_orbit = i
			break
	if _stage != null:
		_stage.queue_free()
	_stage = PlanetStage.new()
	add_child(_stage)
	move_child(_stage, 1)
	_stage.dress(pid)
	_sig = ""
	show()
	refresh()
	_stage.frame(0.0)


func close() -> void:
	if not visible:
		return
	hide()
	_drop_stage()
	closed.emit()


func _drop_stage() -> void:
	if _stage != null:
		_stage.queue_free()   # nothing of it is kept: the globe is big
		_stage = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_drop_stage()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if not visible or _stage == null:
		return
	_stage.frame(minf(delta, 0.1))
	_tags.queue_redraw()
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		refresh()


func _mine() -> bool:
	return Game.planets[planet_id].owner == Game.REPUBLIC


func _orbitals() -> Array:
	return Game.orbitals(planet_id) if _mine() else []


func _pick_tab(id: String) -> void:
	_tab = id
	if id == "ships" and _ship == -1:
		var here := Game.armies_at(planet_id, Game.REPUBLIC)
		_ship = int(here[0].id) if not here.is_empty() else -1
	refresh()


# ================================================================ keeping it up to date

## Cheap to call: the panes are only built again when something on them changed.
func refresh() -> void:
	if planet_id == "" or _stage == null:
		return
	var here := Game.armies_at(planet_id, Game.REPUBLIC)
	_stage.set_ships(here, Game.fighters_at(planet_id))
	_stage.set_orbit(_orbitals().map(func(o): return {} if o.is_empty() else {"kind": o.kind, "ready": Game.orbital_ready(o)}))
	var rows := _rows()
	var sig := str([planet_id, _tab, _slot, _orbit, _ship, rows, _facts_list(), Game.credits[Game.REPUBLIC], Game.econ.supplies(), _more_sig()])
	if sig == _sig:
		return
	_sig = sig
	_title.text = Game.planets[planet_id].name
	_sync.visible = Game.json_led
	_fill_facts()
	for id in _tab_btns:
		var t: Dictionary = _tab_btns[id]
		var on: bool = id == _tab
		UITheme.tab_style(t.button, on)
		(t.icon as TextureRect).modulate = UITheme.AMBER_TEXT if on else UITheme.LINE
		(t.label as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if on else UITheme.TEXT)
	_clear(_list)
	for r in rows:
		_list.add_child(_note(r.icon, r.name) if r.get("note", false) else _row(r))
	var at := _more_scroll.scroll_vertical
	_clear(_more)
	match _tab:
		"surface":
			_more_surface()
		"orbit":
			_more_orbit()
		"patrol":
			_more_patrol()
		"ships":
			_more_ships()
	Sfx.wire_buttons(_list)
	Sfx.wire_buttons(_more)
	_fit(at)


## The right pane is as tall as what's in it, down to the bottom row at most.
func _fit(at := 0) -> void:
	for i in 3:
		_left.reset_size()
		var h := clampf(_more.get_combined_minimum_size().y, 60.0, size.y - _right.offset_top - 124.0)
		_more_scroll.custom_minimum_size = Vector2(0, h)
		_more_pad.add_theme_constant_override("margin_right", 12 if _more.get_combined_minimum_size().y > h else 0)
		_right.reset_size()
		_more_scroll.scroll_vertical = at
		if not is_inside_tree():
			return
		await get_tree().process_frame   # wrapped lines know their height now
		if not is_instance_valid(self) or not visible:
			return


## What the right pane shows besides what's in the rows.
func _more_sig() -> String:
	var p: Dictionary = Game.planets[planet_id]
	match _tab:
		"surface":
			return str(_pad(_slot)) + str(Game.wounded_at(planet_id).size()) + str(_build_why())
		"orbit":
			return str(Game.orbital_guard(planet_id)) + str(Game.battles.has(planet_id))
		"patrol":
			return str(Game.armies_at(planet_id, Game.REPUBLIC).map(func(a): return a.squads.map(func(sq): return [sq.name, sq.troopers.map(func(t): return [t.uid, t.get("wounded", false)])]))) + str(p.get("patrol_turns", 0))
		"ships":
			var a := Game.army_by_id(_ship)
			return "" if a.is_empty() else str(a.squads.map(func(sq): return [sq.name, sq.troopers.map(func(t): return [t.name, t.rank, t.get("wounded", false), t.get("in_infirmary", false)])]))
	return ""


func _build_why() -> Array:
	return Game.BUILDINGS.keys().map(func(k): return Game.build_problem(planet_id, k))


func _facts_list() -> Array:
	var p: Dictionary = Game.planets[planet_id]
	return [["map", String(p.get("region", ""))], ["credit", "+%d every 3 turns" % Game.income_of_world(p)], ["person", String(Game.econ.rep_name(p))]]


func _fill_facts() -> void:
	_clear(_facts)
	for f in _facts_list():
		if f[1] != "":
			_facts.add_child(_chip(f[0], f[1], UITheme.MUTED))
	_clear(_purse)
	_purse.add_child(_chip("credit", SystemMenu._thousands(int(Game.credits[Game.REPUBLIC])), UITheme.TEXT, 19))
	_purse.add_child(_chip("crate", SystemMenu._thousands(int(Game.econ.supplies())), UITheme.TEXT, 19))


# ================================================================ the left pane

func _pad(i: int) -> Dictionary:
	var slots: Array = Game.planets[planet_id].get("slots", [])
	return slots[i] if i < slots.size() else {"unlocked": false, "kind": ""}


## What's listed for this tab: [{icon, name, sub, on, i, bar, warn, note}].
func _rows() -> Array:
	var out := []
	var p: Dictionary = Game.planets[planet_id]
	match _tab:
		"surface":
			var shut := 0
			for i in Game.SLOT_COUNT:
				var s := _pad(i)
				if not s.unlocked:
					shut += 1
					continue
				out.append(_pad_row(s, i))
			if shut > 0:
				out.append({"icon": "lock", "name": "%d more pad%s, still locked" % [shut, "" if shut == 1 else "s"], "note": true})
		"orbit":
			var orbs := _orbitals()
			for i in orbs.size():
				var o: Dictionary = orbs[i]
				if o.is_empty():
					out.append({"icon": "plus", "name": "Free slot", "sub": "Pick what guards it", "on": i == _orbit, "i": i, "free": true})
					continue
				var ready: bool = Game.orbital_ready(o)
				var hull := roundi(float(o.get("hull", 1.0)) * 100.0)
				out.append({"icon": ICON.get(o.kind, "target"), "name": String(Orbitals.info(o.kind).name), "on": i == _orbit, "i": i,
					"sub": "Ready, hull %d%%" % hull if ready else "In service in %s" % _turns(Game.orbital_seconds_left(o)),
					"bar": hull if ready and hull < 100 else -1, "warn": false})
			for k in _sky():
				out.append({"icon": "rock" if k.kind == "asteroids" else "cloud", "name": k.name, "note": true})
			if orbs.is_empty():
				out.append({"icon": "lock", "name": "Only a world you hold has orbit slots", "note": true})
		"patrol":
			var pat := Game.patrol_of(planet_id)
			if pat.is_empty():
				out.append({"icon": "patrol", "name": "No patrol", "sub": "Pick who goes" if _can_patrol() else "Only a world you hold", "on": true, "i": 0, "free": true})
			else:
				out.append({"icon": "patrol", "name": String(pat.squad.name), "sub": "%d fit, %d turns out" % [_fit_men(pat.squad), int(p.get("patrol_turns", 0))], "on": true, "i": 0})
				out.append({"icon": "eye", "name": "Stops trouble %d%% of the time" % roundi(Game.patrol_catch(pat.squad) * 100.0), "note": true})
				out.append({"icon": "person", "name": "People like us more every %d turns" % maxi(2, Game.PATROL_REP_EVERY - 2 * Game.patrol_mps(pat.squad)), "note": true})
		"ships":
			for a in Game.armies_at(planet_id, Game.REPUBLIC):
				var cap := Game.ship_capacity(a)
				out.append({"icon": "ship" if a.has("ship") else "helmet", "name": String(a.name), "on": int(a.id) == _ship, "i": int(a.id),
					"sub": ("%d of %d aboard" % [Game.army_size(a), cap]) if cap < 999 else "%d men" % Game.army_size(a)})
			var n := Game.fighters_at(planet_id)
			if n > 0:
				out.append({"icon": "fighter", "name": "%d ARC-170%s from the factory" % [n, "" if n == 1 else "s"], "note": true})
			if out.is_empty():
				out.append({"icon": "ship", "name": "No ship of yours is here", "note": true})
	return out


func _pad_row(s: Dictionary, i: int) -> Dictionary:
	var row := {"i": i, "on": i == _slot, "icon": ICON.get(s.kind, "plus"), "name": "Free pad", "sub": "Pick what to build", "free": s.kind == ""}
	if s.kind == "":
		return row
	row.name = String(Game.BUILDINGS[s.kind].name)
	if s.get("broken", false):
		row.sub = "Broken, needs a rebuild"
		row["warn"] = true
		return row
	var cond := float(s.get("cond", 100.0))
	if cond < 100.0:
		row["bar"] = roundi(cond)
	match s.kind:
		"dock":
			row.sub = "%s lands in %s" % [s.current.name, _turns(Game.seconds_left(s))] if s.has("current") else "Waiting for men"
		"infirmary":
			row.sub = "%d of %d beds taken" % [Game.infirmary_patients(s).size(), Game.infirmary_beds(s)]
			var n := Game.wounded_at(planet_id).size()
			if n > 0 and Game.infirmary_patients(s).size() < Game.infirmary_beds(s):
				row.sub = "%d wounded waiting" % n
				row["warn"] = true
		"factory":
			var job: Dictionary = s.get("job", {})
			row.sub = "%s in %s" % [Game.HULLS[job.hull].name, _turns(float(job.ready_at) - GS._now())] if not job.is_empty() \
				else ("%d of %d ARC-170s built" % [int(s.get("built", 0)), Game.FACTORY_MAX] if Game.lab.flies("arc170") else "No ARC-170 plans yet")
		"lab":
			var act: Dictionary = Game.lab.active()
			row.sub = "No project running" if act.is_empty() else String(Research.NODES[act.id].name)
		"ioncannon":
			row.sub = "Covers the whole sky"
	return row


## Everything here is counted in turns, like the rest of the war.
static func _turns(sec: float) -> String:
	var n := maxi(1, ceili(sec / Game.TICK_SECONDS - 0.01))
	return "1 turn" if n == 1 else "%d turns" % n


static func _fit_men(sq: Dictionary) -> int:
	return sq.troopers.filter(func(t): return not t.get("wounded", false)).size()


func _can_patrol() -> bool:
	return _mine() and not Game.is_station(planet_id)


## What's in the space round here: [{kind, name, about, counter}], each once.
func _sky() -> Array:
	var out := []
	var terr: Array = SpaceTerrain.for_world(planet_id)
	for kind in SpaceTerrain.KINDS:
		var n: int = terr.filter(func(z): return z.kind == kind).size()
		if n == 0:
			continue
		var k: Dictionary = SpaceTerrain.KINDS[kind]
		out.append({"kind": kind, "name": String(k.name) if n == 1 else "%d %ss" % [n, String(k.name).to_lower()], "about": k.about, "counter": String(Galaxy.MODULES[k.counter].name)})
	return out


func _row(r: Dictionary) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 58
	var on: bool = r.on
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	if not on:
		sb.bg_color = Color(UITheme.BLUE_DEEP, 0.4)
		sb.border_color = Color(UITheme.BLUE, 0.5)
		sb.set_border_width_all(1)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, sb if st == "normal" or on else UITheme.hover_box())
	b.pressed.connect(func(): _choose(_tab, int(r.i)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	UITheme.fill(h)
	h.offset_left = 13
	h.offset_right = -12
	b.add_child(h)
	var col: Color = UITheme.AMBER_TEXT if on else UITheme.TEXT
	h.add_child(UITheme.line_icon(r.icon, 26, UITheme.AMBER_TEXT if on else UITheme.LINE))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var nm := UITheme.label(r.name, 17, col)
	nm.add_theme_font_override("font", UITheme.font(600))
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(nm)
	var warn: bool = r.get("warn", false)
	var sub := UITheme.label(r.sub, 14, UITheme.GOLD if warn else (Color(UITheme.AMBER_TEXT, 0.75) if on else UITheme.MUTED))
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(sub)
	if int(r.get("bar", -1)) >= 0:
		var bar := UITheme.bar("green" if int(r.bar) > 60 else "red", 5)
		bar.value = int(r.bar)
		v.add_child(bar)
	if warn:
		h.add_child(UITheme.line_icon("mark", 20, UITheme.GOLD))
	_quiet(h)
	return b


## A line that isn't a choice.
func _note(icon: String, text: String) -> Control:
	var c := _chip(icon, text, UITheme.MUTED, 15)
	(c.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(c.get_child(1) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## A click on a row, or on the thing itself out there.
func _choose(tab: String, i: int) -> void:
	_tab = tab
	match tab:
		"surface":
			_slot = i
		"orbit":
			_orbit = i
		"ships":
			_ship = i
	refresh()


# ================================================================ the right pane

func _more_surface() -> void:
	var s := _pad(_slot)
	if not s.unlocked or not _mine():
		_head("lock", "Nothing here", "Build here once the world is yours.")
		return
	if s.kind == "":
		_head("plus", "Build on this pad", "")
		for kind in Game.BUILDINGS:
			if kind == "dock" and not Game.json_led:
				continue   # this campaign's clones come from Kamino
			var part: String = Game.econ.BUILDING_PARTS.get(kind, "")
			var costs := [["credit", str(Game.build_cost(planet_id, kind))], ["crate", str(Game.econ.BUILD_SUPPLIES.get(kind, 0))]]
			if part != "":
				costs.append(["core", String(Game.econ.PARTS[part].name).get_slice(" ", 1).capitalize() + " core"])
			_card(ICON[kind], Game.BUILDINGS[kind].name, SHORT[kind], costs, Game.build_problem(planet_id, kind), func():
				Game.build(planet_id, _slot, kind)
				refresh(), String(Game.BUILDINGS[kind].about) + " Upkeep: %d supplies a day." % Game.econ.UPKEEP.get(kind, 0))
		return
	_head(ICON[s.kind], Game.BUILDINGS[s.kind].name, SHORT[s.kind])
	var cond := float(s.get("cond", 100.0))
	if s.get("broken", false):
		var rc: Array = Game.econ.repair_cost(s.kind, Game.planets[planet_id])
		_line("mark", "No supplies for its upkeep, so it broke down. It does nothing until it's rebuilt.", UITheme.GOLD)
		_card("wrench", "Rebuild it", "", [["credit", str(rc[0])], ["crate", str(rc[1])]], "", _repair)
		return
	if cond < 100.0:
		_card("wrench", "Patch it up", "At %d%%: its upkeep was missed." % roundi(cond), [["crate", str(ceili((100.0 - cond) / 10.0))]], "", _repair)
	match s.kind:
		"dock":
			_line("helmet", "%s lands in %s" % [s.current.name, _turns(Game.seconds_left(s))] if s.has("current") else "Nobody on the way. Add figures in your tracker!")
			if not Game.arrivals.is_empty():
				_line("person", "%d more waiting to ship" % Game.arrivals.size())
		"infirmary":
			_more_infirmary(s)
		"factory":
			_more_factory(s)
		"lab":
			var st: int = Game.lab.stations()
			var act: Dictionary = Game.lab.active()
			_line("ff", "Research runs %d%% faster" % roundi((Game.lab.speed() - 1.0) * 100.0))
			_line("flask", "%d station%s: level %d projects open" % [st, "" if st == 1 else "s", 3 if st >= 2 else 2])
			_line("play", "%s, %s left" % [Research.NODES[act.id].name, _turns(Game.lab.research_left())] if not act.is_empty() else "No project running. Vale has the list, in the war room.")
		"ioncannon":
			_line("bolt", "Fires every %d minutes at the biggest ship in reach" % int(Orbitals.ION_EVERY / 60.0))
			_line("shield", "Her shields drop and she's dead in space for %d seconds" % int(Orbitals.ION_STUN))
			_line("target", "It does no damage itself. Give it guns to work with!")
	_line("crate", "Upkeep: %d supplies a day" % Game.econ.UPKEEP.get(s.kind, 0), UITheme.MUTED)


func _repair() -> void:
	Game.message.emit(Game.econ.repair(planet_id, _slot))
	refresh()


func _more_infirmary(s: Dictionary) -> void:
	var beds := Game.infirmary_beds(s)
	var used := Game.infirmary_patients(s)
	for pt in used:
		var t := Game.trooper_by_uid(pt.uid)
		_line("bed", "%s, back in %s" % [t.get("name", "?"), _turns(float(pt.ready_at) - GS._now())])
	for i in beds - used.size():
		_line("bed", "Free bed", UITheme.MUTED)
	var hurt := Game.wounded_at(planet_id)
	if hurt.is_empty():
		_line("check", "Nobody here is hurt", UITheme.GREEN)
	for t in hurt:
		_card("med", "Admit %s" % t.name, "", [], "No bed free" if used.size() >= beds else "", func():
			Game.admit(planet_id, _slot, t.uid)
			refresh())
	if beds < 5:
		var why := "Not enough credits." if Game.credits[Game.REPUBLIC] < Game.INFIRMARY_UPGRADE else ("Needs a %s." % Game.econ.PARTS.medical_suite.name if Game.econ.parts_of("medical_suite") <= 0 else "")
		_card("up", "Upgrade to 5 beds", "", [["credit", str(Game.INFIRMARY_UPGRADE)], ["core", "Bacta suite"]], why, func():
			Game.upgrade_infirmary(planet_id, _slot)
			refresh())


func _more_factory(s: Dictionary) -> void:
	var built := int(s.get("built", 0))
	if not Game.lab.flies("arc170"):
		_line("flask", "No ARC-170 plans yet: ask Pte. Vale", UITheme.MUTED)
	else:
		_line("fighter", "%d of %d ARC-170s" % [built, Game.FACTORY_MAX] + ("" if built >= Game.FACTORY_MAX else ", next in %s" % _turns((Game.FACTORY_TURNS - int(s.get("progress", 0))) * Game.INCOME_SECONDS)))
	var job: Dictionary = s.get("job", {})
	if not job.is_empty():
		_line("wrench", "%s, ready in %s" % [Game.HULLS[job.hull].name, _turns(float(job.ready_at) - GS._now())], UITheme.GOLD)
	for h in Game.HULLS:
		var info: Dictionary = Game.HULLS[h]
		_card("ship", info.name, SHORT[h], [["credit", str(info.cost)], ["ff", _turns(info.hours * 3600.0)]],
			"The slipway is busy." if not job.is_empty() else ("Not enough credits." if Game.credits[Game.REPUBLIC] < info.cost else ""), func():
				Game.message.emit(Game.order_hull(planet_id, _slot, h))
				refresh(), info.about)


func _more_orbit() -> void:
	var list := _orbitals()
	if _orbit >= list.size():
		_head("lock", "Nothing in orbit", "Take the world first.")
		return
	var o: Dictionary = list[_orbit]
	if o.is_empty():
		_head("plus", "Build in orbit", "")
		for kind in Orbitals.ORDER:
			var t: Dictionary = Orbitals.info(kind)
			_card(ICON.get(kind, "target"), t.name, SHORT[kind], [["credit", str(Game.orbital_cost(planet_id, kind))], ["crate", str(int(t.supplies))], ["ff", _turns(Game.orbital_minutes(kind) * 60.0)]],
				Game.orbital_problem(planet_id, kind), func():
					Game.build_orbital(planet_id, _orbit, kind)
					refresh(), "%s Upkeep: %d supplies a day." % [t.about, int(t.upkeep)])
	else:
		var t: Dictionary = Orbitals.info(o.kind)
		_head(ICON.get(o.kind, "target"), t.name, SHORT[o.kind])
		if Game.orbital_ready(o):
			_line("hull", "Hull at %d%%" % roundi(float(o.get("hull", 1.0)) * 100.0))
		else:
			_line("wrench", "Crews are on it: in service in %s" % _turns(Game.orbital_seconds_left(o)), UITheme.GOLD)
		_line("crate", "Upkeep: %d supplies a day" % int(t.upkeep), UITheme.MUTED)
		var back := roundi(int(t.supplies) * Orbitals.SCRAP_BACK * clampf(float(o.get("hull", 1.0)), 0.0, 1.0))
		_card("x", "Take it down", "%d supplies back." % back, [], "Not while there's a battle overhead." if Game.battles.has(planet_id) else "", func():
			var got: int = Game.scrap_orbital(planet_id, _orbit)
			if got >= 0:
				Game.message.emit("%s over %s taken down: %d supplies recovered." % [t.name, Game.planets[planet_id].name, got])
			refresh())
	if Game.orbital_guard(planet_id):
		_line("check", "This world fights off raiders on its own", UITheme.GREEN)
	else:
		_line("shield", "With guns up here, this world fights off raiders without a fleet", UITheme.MUTED)
	for k in _sky():
		var l := _line("rock" if k.kind == "asteroids" else "cloud", "%s. Ships with %s are safe in it" % [k.name, k.counter.to_lower()], UITheme.MUTED)
		l.tooltip_text = k.about


func _more_patrol() -> void:
	var p: Dictionary = Game.planets[planet_id]
	if not _can_patrol():
		_head("patrol", "No patrol", "Only a world you hold can be patrolled.")
		return
	var pat := Game.patrol_of(planet_id)
	if pat.is_empty():
		_head("patrol", "Send a patrol", "They keep order, win the people over and fight first if the droids land.")
	else:
		_head("patrol", pat.squad.name, "On the streets of %s." % p.name)
		_men(pat.squad)
		_card("bed", "Stand down", "They stay in the garrison.", [], "", func():
			Game.message.emit(Game.end_patrol(planet_id))
			refresh())
		for a in Game.armies_at(planet_id, Game.REPUBLIC):
			if not a.has("ship") or Game.in_transit(a):
				continue
			_card("ship", "Back aboard %s" % a.name, "", [], "No room aboard." if Game.ship_capacity(a) - Game.army_size(a) < pat.squad.troopers.size() else "", func():
				Game.message.emit(Game.end_patrol(planet_id, a))
				refresh())
	if ChipStory.step() == "hunt":
		_line("eye", "They also ask everyone about the logo on your chip", UITheme.GOLD)
	var any := false
	for a in Game.armies_at(planet_id, Game.REPUBLIC):
		if Game.in_transit(a):
			continue
		for sq in a.squads:
			if not pat.is_empty() and sq == pat.squad:
				continue
			any = true
			var mps := Game.patrol_mps(sq)
			var why := Game.patrol_problem(planet_id, a, sq, not pat.is_empty())
			_card("person", ("Send %s" if pat.is_empty() else "Swap in %s") % sq.name, "%d fit%s, from %s" % [_fit_men(sq), (", %d Military Police" % mps) if mps > 0 else "", a.name],
				[], why, func():
					if not Game.patrol_of(planet_id).is_empty():
						Game.end_patrol(planet_id)
					Game.message.emit(Game.set_patrol(planet_id, a, sq))
					refresh())
	if not any and pat.is_empty():
		_line("ship", "Nobody is here to send. Bring a ship with men aboard.")
	_line("star", "Military Police are best at it", UITheme.MUTED)


func _more_ships() -> void:
	var a := Game.army_by_id(_ship)
	if a.is_empty() or a.planet != planet_id:
		_head("ship", "Ships in orbit", "Pick one to see who's aboard.")
		if Game.json_led and not Game.arrivals.is_empty():
			_line("person", "%d men from your tracker are waiting to ship" % Game.arrivals.size())
		return
	_head("ship", a.name, "%d aboard" % Game.army_size(a) if not a.squads.is_empty() else "Only her crew aboard")
	if a.has("ship") and not HoloMap.SHIP_MODELS.get(a.ship, []).is_empty():
		var view := ShipThumbs.spinning(a, Vector2i(int(RIGHT) - 48, 130))
		_more.add_child(view)
	for sq in a.squads:
		_more.add_child(UITheme.title(sq.name, 18))
		_men(sq)


## Who's in a detachment: rank, name, what he does, and if he's hurt.
func _men(sq: Dictionary) -> void:
	for t in sq.troopers:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		_more.add_child(h)
		var seat := CenterContainer.new()
		seat.custom_minimum_size = Vector2(24, 24)
		h.add_child(seat)
		if Ranks.icon(String(t.rank)) != null:
			seat.add_child(Ranks.badge(String(t.rank), 22))
		var nm := UITheme.label(t.name, 16)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var hurt: bool = t.get("wounded", false)
		var text := "In the infirmary" if t.get("in_infirmary", false) else ("Wounded" if hurt else String(Classes.info(Classes.of(t)).get("name", "")))
		h.add_child(UITheme.label(text, 14, UITheme.GREEN if t.get("in_infirmary", false) else (UITheme.ACCENT if hurt else UITheme.MUTED)))


# ---------------------------------------------------------------- its pieces

func _head(icon: String, text: String, sub: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_more.add_child(h)
	h.add_child(UITheme.line_icon(icon, 34, UITheme.LINE))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -2)
	h.add_child(v)
	var t := UITheme.title(text, 23)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if sub != "":
		v.add_child(UITheme.label(sub, 15, UITheme.MUTED, true))


func _line(icon: String, text: String, col := UITheme.TEXT) -> Control:
	var c := _note(icon, text)
	(c.get_child(0) as TextureRect).modulate = col if col != UITheme.TEXT else UITheme.LINE
	(c.get_child(1) as Label).add_theme_color_override("font_color", col)
	_more.add_child(c)
	return c


func _chip(icon: String, text: String, col: Color, px := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	var i := UITheme.line_icon(icon, px + 4, UITheme.LINE)
	h.add_child(i)
	h.add_child(UITheme.label(text, px, col))
	return h


## One thing you can do: what it is, one line about it, what it costs, and
## what's in the way when you can't.
func _card(icon: String, text: String, about: String, costs: Array, why: String, on: Callable, help := "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = why != ""
	b.tooltip_text = help
	if help != "":
		b.set_meta("help", help)
	b.pressed.connect(on)
	var idle := UITheme.btn_box()
	idle.bg_color = Color(UITheme.BLUE_DEEP, 0.55)
	idle.set_border_width_all(1)
	var shut := UITheme.box(Color(UITheme.BLUE_DEEP, 0.22), Color(UITheme.BLUE, 0.28), 11)
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", UITheme.hover_box())
	b.add_theme_stylebox_override("pressed", UITheme.hot_box())
	b.add_theme_stylebox_override("disabled", shut)
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	for k in [["left", 12], ["right", 10], ["top", 8], ["bottom", 9]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pad.add_child(h)
	var pic := UITheme.line_icon(icon, 26, UITheme.LINE)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	var nm := UITheme.label(text, 17, UITheme.TEXT, true)
	nm.add_theme_font_override("font", UITheme.font(600))
	v.add_child(nm)
	if about != "":
		v.add_child(UITheme.label(about, 14, UITheme.MUTED, true))
	if not costs.is_empty():
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 14)
		v.add_child(row)
		for c in costs:
			row.add_child(_chip(c[0], c[1], UITheme.TEXT, 15))
	if why != "":
		pic.modulate = Color(UITheme.LINE, 0.45)
		nm.add_theme_color_override("font_color", Color(UITheme.TEXT, 0.6))
		var w := _note("lock", why.get_slice(" (", 0).trim_suffix("."))
		(w.get_child(0) as TextureRect).modulate = UITheme.ACCENT
		(w.get_child(1) as Label).add_theme_color_override("font_color", UITheme.ACCENT.lightened(0.25))
		(w.get_child(1) as Label).add_theme_font_size_override("font_size", 14)
		v.add_child(w)
	_quiet(pad)
	# A button doesn't grow with what's in it by itself.
	var grow := func(): b.custom_minimum_size.y = pad.get_combined_minimum_size().y
	pad.minimum_size_changed.connect(grow)
	grow.call()
	_more.add_child(b)
	return b


static func _quiet(top: Control) -> void:
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in top.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


# ================================================================ the tags out there

func _draw_tags() -> void:
	_hits.clear()
	if _stage == null or planet_id == "":
		return
	var here := Game.armies_at(planet_id, Game.REPUBLIC)
	for a in here:
		var at := _stage.spot(_stage.ship_at(a.id))
		if at != Vector2.INF:
			_name(at + Vector2(0, 30), at, String(a.name), "%d aboard" % Game.army_size(a) if Game.army_size(a) > 0 else "Only her crew", _tab == "ships" and int(a.id) == _ship, "ships", int(a.id))
	if not _mine():
		return
	for i in Game.SLOT_COUNT:
		var s := _pad(i)
		if s.unlocked and (_tab == "surface" or s.kind != ""):
			_flag(_stage.spot(_stage.pad_at(i)), ICON.get(s.kind, "plus"), _tab == "surface" and i == _slot, "surface", i, s.get("broken", false))
	var orbs := _orbitals()
	for i in orbs.size():
		var at := _stage.spot(_stage.orbit_at(i))
		if at == Vector2.INF:
			continue
		var on := _tab == "orbit" and i == _orbit
		if orbs[i].is_empty():
			if _tab == "orbit":
				_free_spot(at, on, i)
		else:
			_name(at + Vector2(0, 40), at, String(Orbitals.info(orbs[i].kind).name), "" if Game.orbital_ready(orbs[i]) else "Going up", on, "orbit", i)


func _col(on: bool, tab: String, i: int) -> Color:
	return UITheme.GOLD if on else (Color.WHITE if _over.get("tab", "") == tab and int(_over.get("i", -1)) == i else UITheme.LINE)


func _pic(icon: String) -> Texture2D:
	if not _pics.has(icon):
		_pics[icon] = UITheme.line_tex(icon)
	return _pics[icon]


## A name under something in space.
func _name(at: Vector2, middle: Vector2, text: String, sub: String, on: bool, tab: String, i: int) -> void:
	var f := UITheme.font(600)
	var w := maxf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 40.0)
	var col := _col(on, tab, i)
	var x := at.x - w * 0.5
	for pass_ in 2:
		var c := Color(0, 0.02, 0.05, 0.85) if pass_ == 0 else (UITheme.AMBER_TEXT if on else Color(UITheme.TEXT, 0.95))
		if pass_ == 0:
			_tags.draw_string_outline(f, Vector2(x, at.y + 14), text, HORIZONTAL_ALIGNMENT_CENTER, w, 16, 5, c)
			if sub != "":
				_tags.draw_string_outline(UITheme.font(500), Vector2(at.x - 60, at.y + 31), sub, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, 5, c)
		else:
			_tags.draw_string(f, Vector2(x, at.y + 14), text, HORIZONTAL_ALIGNMENT_CENTER, w, 16, c)
			if sub != "":
				_tags.draw_string(UITheme.font(500), Vector2(at.x - 60, at.y + 31), sub, HORIZONTAL_ALIGNMENT_CENTER, 120, 14, UITheme.MUTED)
	_tags.draw_line(Vector2(x, at.y - 3), Vector2(x + w, at.y - 3), Color(col, 0.8), 1.5, true)
	_hits.append({"rect": Rect2(middle - Vector2(46, 32), Vector2(92, 64)).merge(Rect2(x, at.y - 6, w, 40)), "tab": tab, "i": i})


## A pad on the ground: a pin with what stands there.
func _flag(at: Vector2, icon: String, on: bool, tab: String, i: int, broken: bool) -> void:
	if at == Vector2.INF:
		return
	var col := UITheme.ACCENT if broken else _col(on, tab, i)
	var t := Time.get_ticks_msec() * 0.001
	var top := at + Vector2(0, -52)
	_ring(at, 7.0, Color(col, 0.9))
	if on:
		_ring(at, 7.0 + 20.0 * fposmod(t * 0.7, 1.0), Color(col, 0.7 * (1.0 - fposmod(t * 0.7, 1.0))))
	_tags.draw_line(at, top + Vector2(0, 17), Color(col, 0.9), 1.5, true)
	var r := Rect2(top - Vector2(19, 19), Vector2(38, 38))
	var sb := UITheme.box(Color(UITheme.AMBER_DEEP, 0.9) if on else Color(UITheme.BLUE_DEEP, 0.85), col, 9)
	sb.set_border_width_all(2)
	_tags.draw_style_box(sb, r)
	_tags.draw_texture_rect(_pic(icon), r.grow(-8.0), false, UITheme.AMBER_TEXT if on else col)
	_hits.append({"rect": r.grow(6).merge(Rect2(at - Vector2(8, 8), Vector2(16, 16))), "tab": tab, "i": i})


## An empty orbit slot: a dashed ring with a plus.
func _free_spot(at: Vector2, on: bool, i: int) -> void:
	var col := _col(on, "orbit", i)
	var turn := Time.get_ticks_msec() * 0.0002
	for k in 12:
		_tags.draw_arc(at, 24, turn + k * TAU / 12.0, turn + (k + 0.55) * TAU / 12.0, 6, Color(col, 0.9), 2.0, true)
	_tags.draw_texture_rect(_pic("plus"), Rect2(at - Vector2(10, 10), Vector2(20, 20)), false, col)
	_hits.append({"rect": Rect2(at - Vector2(28, 28), Vector2(56, 56)), "tab": "orbit", "i": i})


## A ring lying on the ground.
func _ring(at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(at + Vector2(cos(a), sin(a) * 0.62) * r)
	_tags.draw_polyline(pts, col, 1.8, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_over = {}
		for h in _hits:
			if (h.rect as Rect2).has_point(event.position):
				_over = h
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not _over.is_empty() else Control.CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _over.is_empty():
		Sfx.play("ui_click")
		_choose(_over.tab, int(_over.i))
