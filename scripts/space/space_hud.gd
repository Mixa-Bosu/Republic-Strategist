class_name SpaceHud
extends Control
## Everything on the screen over a space battle, as blue hologram glass: the
## goals up top, your fleet down the left with the picked ship's orders under
## it, her abilities along the bottom, the flight deck on the right while a
## carrier is picked, a round radar and the war's clock bottom right, and
## whoever is on the comm bottom left.
##
## space_view.gd flies the ships, takes the mouse and draws what floats over
## the ships; this shows the rest and hands every order back to it.

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")
const EDGE := 34.0
const TOP := 20.0
const RADAR := 168.0                  # across
const RADAR_MID := Vector2(1500, 1150)   # the map point in the middle of it
const RADAR_REACH := 1500.0           # map units from there to its rim
const NOTE_SECS := 4.0                 # how long a message stays
const TEST_SPEEDS := [1.0, 10.0, 60.0, 300.0]
const FLANK_TIP := "Circles behind the target. Side hits: +25% damage. Stern hits: +50%. Shortcut: Alt + right-click an enemy."
const SWEEP_TIP := "Moves to a point and fights on the way. Shortcut: Ctrl + right-click."
const FORMATION_ICONS := {"line": "move", "wedge": "formation", "column": "retreat", "wall": "shields", "ring": "station"}

var view: Node3D                      # the space view
var tips: HunkerTips                  # Hunker's lessons (Prologue)
var fleet: FleetPane
var ring: ShipRing
var orbit_btn: IconButton             # circle the picked ship

var _what: Label
var _where: Label
var _tier: Label
var _clock: Label
var _head: PanelContainer
var _goal_box: PanelContainer
var _goals: Control                   # drawn by hand, its rows can be clicked
var _goal_rows := []                  # [{rect, kind, tip}]
var _call: Button                     # Hunker's call, while one waits
var _switches: HBoxContainer
var _speed_btn: Button                # test battles and the lesson only
var _prize_btn: Button                # "take prizes" standing order
var _auto_btn: Button
var _deck_pane: GlassPane             # the flight deck
var _deck_title: Label
var _deck_n: Label
var _deck_types: HBoxContainer
var _deck_btns := []                  # [{btn, kind}]
var _deck_sig := ""
var _deck: Control                    # its bays, drawn by hand
var _deck_slots := []                 # [{rect, it}]
var _budget_btn: Button
var _plan_pane: GlassPane             # the defence planner
var _plan_box: VBoxContainer
var _radar: Control
var _clock_ctl: TimeControls
var _hint: Label
var _hint_t := 0.0                    # how long the controls stay up
var _note := ""                       # a message in the same place, first
var _note_t := 0.0
var _popup: PanelContainer
var _result: BattleReport
var _comm: HoloSpeaker                # who's talking (no log, but the lines stay)
var _comm_line: Speech                # types it, stops for breath, hums
var _comm_t := 0.0
var _comm_last := ""
var _speech := RegEx.create_from_string("([A-Z][A-Za-z.'/ -]{1,40}?): \"([^\"]+)\"")
var _sig := ""
var _click_ms := 0
var _time := 0.0


func _init(v: Node3D) -> void:
	view = v
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	ring = ShipRing.new()
	ring.ability.connect(func(id: String): view._fire_ability(id))
	add_child(ring)
	_build_top()
	_build_switches()
	fleet = FleetPane.new()
	fleet.clicked.connect(_fleet_clicked)
	add_child(fleet)
	fleet.parts.draw.connect(draw_parts)
	_build_deck()
	_build_plan()
	_build_radar()
	_build_words()
	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.96), UITheme.LINE, 12))
	_popup.hide()
	add_child(_popup)
	_result = BattleReport.new()
	add_child(_result)


## A dark plate behind loose words, so they read over a bright planet.
static func smoke(pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.07, 0.13, 0.6)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = 3
	sb.content_margin_bottom = 5
	return sb


# ================================================================ building

func _build_top() -> void:
	_head = PanelContainer.new()
	_head.add_theme_stylebox_override("panel", smoke(12))
	_head.position = Vector2(EDGE - 6.0, TOP)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_head)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(col)
	_what = UITheme.label("", 14, UITheme.MUTED)
	_where = UITheme.title("", 25)
	_tier = UITheme.label("", 14, UITheme.TEXT)
	_tier.mouse_filter = Control.MOUSE_FILTER_PASS
	_clock = UITheme.label("", 14, UITheme.MUTED)
	_clock.mouse_filter = Control.MOUSE_FILTER_PASS
	for l in [_what, _where, _tier, _clock]:
		col.add_child(l)
	var mid := VBoxContainer.new()
	mid.anchor_left = 0.5
	mid.anchor_right = 0.5
	mid.offset_left = -200
	mid.offset_right = 200
	mid.offset_top = TOP
	mid.add_theme_constant_override("separation", 8)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	_goal_box = PanelContainer.new()
	_goal_box.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 12))
	mid.add_child(_goal_box)
	_goals = Control.new()
	_goals.custom_minimum_size = Vector2(374, 60)
	_goals.draw.connect(_draw_goals)
	_goals.gui_input.connect(_goals_input)
	_goal_box.add_child(_goals)
	_call = UITheme.call_to(UITheme.icon_button("comm", "", func(): view.call_requested.emit(view.key), 22))
	_call.custom_minimum_size.y = 44
	_call.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_call.hide()
	mid.add_child(_call)


func _build_switches() -> void:
	var col := VBoxContainer.new()
	col.anchor_left = 1
	col.anchor_right = 1
	col.offset_left = -EDGE - 360
	col.offset_right = -EDGE
	col.offset_top = TOP
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var back := UITheme.key_button("Esc", "Holotable", func(): view.close())
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.add_child(back)
	_switches = HBoxContainer.new()
	_switches.alignment = BoxContainer.ALIGNMENT_END
	_switches.add_theme_constant_override("separation", 6)
	_switches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_switches)
	_speed_btn = _switch("1x speed", _next_speed)
	_speed_btn.tooltip_text = "Test speed (test battles only)"
	_prize_btn = _switch("Prizes", func():
		Game.eco.prize_fire = not Game.eco.get("prize_fire", false)
		_show_prizes()
		view._toast("Prizes: on. Big enemy ships get disabled for boarding. Kills take longer." if Game.eco.prize_fire else "Prizes: off. About 40% of big enemy ships still end up adrift."))
	_prize_btn.tooltip_text = "Applies to every battle, also when away.\nOn: 90% of big enemy ships left adrift, -30% damage to them below 30% hull.\nOff: about 40% left adrift, full damage."
	_auto_btn = _switch("Auto", func():
		var b: Dictionary = Game.battles.get(view.key, {})
		if not b.is_empty():
			b.auto = not b.get("auto", true)
			UITheme.call_to(_auto_btn, b.auto)
			view._toast("Auto: on. Your own orders have priority." if b.auto else "Auto: off. You control moves, targets, abilities."))
	_auto_btn.tooltip_text = "On: captains move, pick targets and use abilities.\nOff: you do. Ships still fire at anything in range.\nAlways on when you're away."


func _switch(text: String, on: Callable) -> Button:
	var b := UITheme.button(text, on)
	b.custom_minimum_size = Vector2(76, 36)
	b.add_theme_font_size_override("font_size", 16)
	_switches.add_child(b)
	return b


## The next step up from the speed it runs at (the lesson's own speed can sit
## between two steps), round to the slowest after the fastest.
func _next_speed() -> void:
	var b: Dictionary = Game.battles.get(view.key, {})
	if b.is_empty():
		return
	var cur := float(b.get("speed", 1.0))
	var nxt: float = TEST_SPEEDS[0]
	for sp in TEST_SPEEDS:
		if sp > cur + 0.5:
			nxt = sp
			break
	b.speed = nxt
	b.speed_set = true   # yours now: the lesson stops adjusting it
	_speed_btn.text = "%dx speed" % int(nxt)


func _show_prizes() -> void:
	UITheme.call_to(_prize_btn, Game.eco.get("prize_fire", false))


## A pane down the right side, between the buttons and the radar.
func _right_pane() -> GlassPane:
	var p := GlassPane.new(-0.05, true, 12)
	p.anchor_left = 1
	p.anchor_right = 1
	p.offset_left = -EDGE - 252
	p.offset_right = -EDGE
	p.offset_top = 118
	p.hide()
	add_child(p)
	return p


func _build_deck() -> void:
	_deck_pane = _right_pane()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_deck_pane.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_deck_title = UITheme.title("Flight deck", 20)
	_deck_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_deck_title)
	_deck_n = UITheme.label("", 14, UITheme.MUTED)
	_deck_n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_deck_n)
	_deck_types = HBoxContainer.new()
	_deck_types.add_theme_constant_override("separation", 5)
	col.add_child(_deck_types)
	_deck = Control.new()
	_deck.custom_minimum_size = Vector2(226, 120)
	_deck.draw.connect(_draw_deck)
	_deck.gui_input.connect(_deck_input)
	_deck.mouse_exited.connect(func(): _deck.tooltip_text = "")
	col.add_child(_deck)
	_budget_btn = UITheme.button("", func():
		var i := SC.AUTO_BUDGETS.find(Game.space.auto_budget())
		Game.eco.sq_budget = SC.AUTO_BUDGETS[(i + 1) % SC.AUTO_BUDGETS.size()]
		Game.queue_save()
		view._toast("Squadron budget (auto): %d supplies per battle" % Game.space.auto_budget()))
	_budget_btn.add_theme_font_size_override("font_size", 14)
	_budget_btn.tooltip_text = "Supplies Auto can spend on squadrons per battle. Click: 0, 30, 60, 120. Your own orders don't count."
	col.add_child(_budget_btn)


func _build_plan() -> void:
	_plan_pane = _right_pane()
	_plan_pane.offset_top = 78
	_plan_box = VBoxContainer.new()
	_plan_box.add_theme_constant_override("separation", 7)
	_plan_pane.add_child(_plan_box)


func _build_radar() -> void:
	_radar = Control.new()
	_radar.anchor_left = 1
	_radar.anchor_right = 1
	_radar.anchor_top = 1
	_radar.anchor_bottom = 1
	_radar.offset_left = -EDGE - RADAR
	_radar.offset_right = -EDGE
	_radar.offset_top = -100 - RADAR
	_radar.offset_bottom = -100
	_radar.tooltip_text = "Click: move camera"
	_radar.draw.connect(_draw_radar)
	_radar.gui_input.connect(_radar_input)
	add_child(_radar)
	# The camera, beside it.
	var cams := VBoxContainer.new()
	cams.anchor_left = 1
	cams.anchor_right = 1
	cams.anchor_top = 1
	cams.anchor_bottom = 1
	cams.offset_left = -EDGE - RADAR - 50
	cams.offset_right = -EDGE - RADAR - 12
	cams.offset_top = -100 - RADAR * 0.5 - 63
	cams.offset_bottom = -100 - RADAR * 0.5 + 63
	cams.add_theme_constant_override("separation", 6)
	add_child(cams)
	var film := IconButton.new("film", "Cinematic camera (C)", 38)
	film.pressed.connect(func(): view._toggle_film())
	cams.add_child(film)
	orbit_btn = IconButton.new("follow", "Orbit selected ship (F)", 38)
	orbit_btn.pressed.connect(func(): view._toggle_follow())
	cams.add_child(orbit_btn)
	var start := IconButton.new("overview", "Back to your fleet (Home)", 38)
	start.pressed.connect(func(): view._look_from_start())
	cams.add_child(start)
	# The war's clock: the battle only moves while it runs.
	_clock_ctl = TimeControls.new()
	_clock_ctl.plain = true
	_clock_ctl.brief = true
	_clock_ctl.anchor_left = 1
	_clock_ctl.anchor_right = 1
	_clock_ctl.anchor_top = 1
	_clock_ctl.anchor_bottom = 1
	_clock_ctl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_clock_ctl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_clock_ctl.offset_left = -EDGE
	_clock_ctl.offset_right = -EDGE
	_clock_ctl.offset_top = -22
	_clock_ctl.offset_bottom = -22
	add_child(_clock_ctl)


func _build_words() -> void:
	_hint = UITheme.label("", 15, UITheme.TEXT)
	_hint.add_theme_stylebox_override("normal", smoke())
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1
	_hint.anchor_bottom = 1
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.hide()
	add_child(_hint)
	_comm = HoloSpeaker.new(400.0)
	_comm.hide()
	add_child(_comm)
	tips = HunkerTips.new()
	tips.go.connect(func(): view.leave_requested.emit())
	add_child(tips)
	# (The hub's own line is off the screen while a battle is on.)
	Game.message.connect(func(t: String):
		if view.visible:
			tell(t))


# ================================================================ opening

## A live battle comes on screen.
func open(b: Dictionary) -> void:
	_reset()
	_where.text = String(b.label).replace("Test · ", "")
	var tier := String(b.get("tier", ""))
	_tier.visible = tier != ""
	if tier != "":
		var ti: Dictionary = DefenceTiers.info(tier)
		_tier.text = String(ti.name)
		_tier.add_theme_color_override("font_color", ti.col)
		_tier.tooltip_text = "%s\nBattle length at normal speed: %s" % [ti.about, ti.length]
	_goal_box.show()
	_switches.show()
	_speed_btn.visible = b.get("test", false) or b.get("tutorial", false)
	_speed_btn.text = "%dx speed" % int(b.get("speed", 1.0))
	UITheme.call_to(_auto_btn, b.get("auto", true))
	_show_prizes()
	_plan_pane.hide()
	_hint_t = 0.0 if b.get("tutorial", false) else 14.0
	# A living admiral taunts you on the open channel, once. (The droids get a
	# hologram of their own: ThreatCall.)
	var adm := Admirals.by_id(String(b.get("admiral", "")))
	if not adm.is_empty() and not adm.droid and not b.get("threat_heard", false):
		b.threat_heard = true
		say("%s, open channel" % String(adm.name), String(adm.taunt))


## The defence planner for one of your worlds.
func open_plan(world: String) -> void:
	_reset()
	_what.text = "Defence plan"
	_where.text = world
	_tier.hide()
	_clock.text = "Starting positions"
	_clock.tooltip_text = ""
	_goal_box.hide()
	_switches.hide()
	_deck_pane.hide()
	_plan_pane.show()
	_hint_t = 14.0
	refresh_plan()


func _reset() -> void:
	_comm_last = ""
	_comm_t = 0.0
	_sig = ""
	_deck_sig = ""
	_result.hide()
	_call.hide()
	close_popup()
	ring.track({})
	ring.set_abilities([])


func shut() -> void:
	_comm_t = 0.0
	if _comm_line != null:
		_comm_line.stop()
	close_popup()


## Something about the picked ship changed: build her buttons again.
func again() -> void:
	_sig = ""


# ================================================================ every frame

## Runs even when the last ship is gone (the talk goes on).
func frame(b: Dictionary, delta: float) -> void:
	_time += delta
	_hint_t = maxf(0.0, _hint_t - delta)
	_note_t = maxf(0.0, _note_t - delta)
	_update_call(b)
	_update_tips(b)
	_update_comm(b, delta)


func refresh(b: Dictionary) -> void:
	if view.mode == "battle":
		_update_head(b)
		_goals.queue_redraw()
	var u := primary(b)
	_update_fleet(b, u)
	_update_ring(b, u)
	_update_deck(b, u)
	orbit_btn.active = view._follow != -1
	_radar.queue_redraw()
	_update_hint(b)


## The ship your orders are read from: the first picked one still flying.
func primary(b: Dictionary) -> Dictionary:
	for id in view._sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if not u.is_empty() and u.hull > 0.0 and not u.gone:
			return u
	return {}


func deck_open() -> bool:
	return _deck_pane.visible


func _update_head(b: Dictionary) -> void:
	_what.text = "Space battle, stage 1 of 3" if b.kind == "siege" else "Defending" if b.kind == "defence" else "Pirate raid" if b.kind == "pirate" else "Test battle: nothing is saved" if b.get("test", false) else "Space battle"
	if String(b.get("lesson", "")) == "platform":
		_what.text = "Their gun platform"
	_clock.text = Game.space.left_text(b)
	if Game.space.hurried(b):
		_clock.text += ", speeding up"
	_clock.tooltip_text = "Time limit: 15 minutes. Long battles speed up automatically."
	if b.get("tutorial", false):
		# Hunker's sped-up clock: show what it means on yours.
		var left := Prologue.SPACE_TARGET - float(b.get("tut_real", 0.0))
		_what.text = "Defence" if String(b.get("lesson", "")) == "defence" else "First space battle"
		_clock.text = "Time left: %d min" % int(ceil(left / 60.0)) if left > 45.0 else "Ending soon"
		_speed_btn.text = "%dx speed" % int(round(float(b.speed)))


func _update_hint(b: Dictionary) -> void:
	var t := ""
	var fu: Dictionary = Game.space.unit_by_id(b, view._follow) if view._follow != -1 else {}
	if _note_t > 0.0:
		t = _note
	elif view._pick_move:
		t = "%s Shift: add stop. Esc: cancel." % ("Click a destination. Ships fight on the way." if view._pick_sweep else "Click a destination")
	elif not fu.is_empty():
		t = "Orbiting %s. F: stop" % fu.name
	elif view.mode == "battle" and Input.is_key_pressed(KEY_CTRL) and not view._sel.is_empty():
		t = "Right-click: attack move. Ctrl + number: save group."
	elif view.mode == "battle" and Input.is_key_pressed(KEY_SHIFT):
		t = "Right-click: add stop. Shift + number: select group."
	elif _hint_t > 0.0:
		t = "Right-click: move or attack. Hold: look around. Shift: routes and groups." if view.mode == "battle" else "Drag ships into position. Hold right button: look around."
	_hint.visible = t != "" and (not _popup.visible or _note_t > 0.0)
	if t == "":
		return
	Speech.caption(_hint, t)
	var held: bool = view.mode == "battle" and (Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_CTRL))
	_hint.modulate.a = 1.0 if view._pick_move or held or not fu.is_empty() else minf(1.0, maxf(_hint_t, _note_t))
	var low := -24.0 - (ring.reach() if ring.visible else 0.0)
	_hint.offset_top = low
	_hint.offset_bottom = low
	# (Beside an open menu, not half under it.)
	var past := _popup.position.x + _popup.size.x + 12.0 - (size.x - _hint.get_combined_minimum_size().x) * 0.5 if _popup.visible else 0.0
	_hint.offset_left = maxf(0.0, past)
	_hint.offset_right = _hint.offset_left


## Hunker's call: amber under the goals while he waits for an
## answer, with the time left. Click it to open the call.
func _update_call(b: Dictionary) -> void:
	var on: bool = view.mode == "battle" and b.has("call")
	_call.visible = on
	if on:
		var left: float = maxf(0.0, float(b.call.until) - float(b.last)) / maxf(1.0, Game.space.pace_of(b))
		_call.text = "Decision needed   %d:%02d" % [int(left) / 60, int(left) % 60]
		_call.modulate.a = 0.8 + 0.2 * sin(_time * 5.0)


# ================================================================ the comm

## Hunker talks you through the first space battles (Prologue).
func _update_tips(b: Dictionary) -> void:
	if view.mode == "battle" and _slow_going(b):
		tips.offer("platform" if String(b.get("lesson", "")) == "platform" else "lull")
		b.offered = true
		_hint_t = 0.0     # (the line about the mouse makes room for him)
	if view.mode == "battle" and _time_to_teach(b):
		Game.eco.flank_told = true
		tips.note("flank")
		_hint_t = 0.0
	if tips.offering():
		if b.is_empty() or b.has("routed") or view.mode != "battle":
			tips.reset()
		else:
			tips.visible = true
			tips.stand_at(_corner())
		return
	if view._tutorial_key == "" or view._tutorial_key != view.key or view.mode != "battle":
		tips.visible = false
		return
	if b.is_empty():
		tips.visible = false       # (his last word is on the report: show_result)
	else:
		var crippled := false
		for u in b.units:
			if u.side != Game.REPUBLIC and u.get("crippled", false):
				crippled = true
		tips.step({"sel": not view._sel.is_empty(), "deck": deck_open(),
			"prize": Game.eco.get("prize_fire", false), "crippled": crippled})
	if tips.visible:
		tips.stand_at(_corner())


## Is this the moment for Hunker to send you off to see the crew? Once a battle,
## with a while still to go, while your captains run it and you've not touched
## anything for a bit.
func _slow_going(b: Dictionary) -> bool:
	if b.is_empty() or b.get("offered", false) or b.get("test", false) or b.get("tutorial", false) or tips.offering():
		return false
	if not b.get("auto", true) or b.has("call") or b.has("routed") or result_open() or not Game.fights_running():
		return false
	if String(b.get("lesson", "")) == "platform":
		return view._shown > 14.0
	if Game.space.real_left(b) < 75.0:
		return false
	var ships: int = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not Game.space.is_squadron(u) and u.has("army_id")).size()
	return view._idle > (30.0 if ships <= 2 else 60.0)


## The first real battle where it matters: two big ships of yours against at
## least one of theirs. Hunker says, once, that a ship has a weak side.
func _time_to_teach(b: Dictionary) -> bool:
	if Game.eco.get("flank_told", false) or b.is_empty() or b.get("test", false) or b.get("tutorial", false) or b.has("lesson"):
		return false
	if view._shown < 8.0 or b.has("call") or b.has("routed") or result_open() or tips.offering() or Game.cast_dead("hunker"):
		return false
	return Game.space.alive(b, Game.REPUBLIC).filter(func(u): return Flanks.weak(u)).size() > 1 \
		and Game.space.alive(b, "enemy").any(func(u): return Flanks.weak(u))


## Where whoever is talking stands: bottom left.
func _corner() -> Vector2:
	return Vector2(EDGE - 8.0, size.y - 20.0)


## A new line said on the comm ("Sgt Hunker: \"...\"" in the battle's
## record) shows for a few seconds, with the speaker's bust beside it when
## he's one of ours.
func _update_comm(b: Dictionary, delta: float) -> void:
	_comm_t = maxf(0.0, _comm_t - delta)
	_comm.visible = _comm_t > 0.0 and not tips.visible
	if _comm.visible:
		if _comm_line != null:
			_comm_line.tick(delta)
		_comm.stand_at(_corner())
	if b.is_empty() or (b.get("log", []) as Array).is_empty():
		return
	var top: Dictionary = b.log[0]
	var key := "%s|%s" % [str(top.at), String(top.text)]
	if key == _comm_last:
		return
	var said := []
	for e in b.log:
		if "%s|%s" % [str(e.at), String(e.text)] == _comm_last:
			break
		var m := _speech.search(String(e.text))
		if m:
			said.append([m.get_string(1).strip_edges(), m.get_string(2)])
	var first := _comm_last == ""
	_comm_last = key
	if said.is_empty() or first:
		return
	say(said[0][0], said[0][1])


func say(who: String, line: String) -> void:
	_comm.who.text = who
	var cid := ""
	for id in Cast.CAST:
		var n := String(Cast.info(id).get("name", ""))
		if n != "" and (n == who or n.ends_with(" " + who) or who.ends_with(" " + n.get_slice(" ", n.get_slice_count(" ") - 1))):
			cid = String(id)
			break
	var voice := cid if cid != "" else who
	for a in Admirals.LIST:
		if voice == who and (who.contains(String(a.short)) or String(a.name) == who):
			voice = "droid" if a.droid else String(a.short)
			cid = HoloHeads.DROID if a.droid else ""
	_comm.show_face(cid)
	_comm_line = Speech.type_out(_comm.text, voice, line, {"radio": true, "max": 6.0})
	_comm_t = _comm_line.total + 3.0 + line.length() * 0.02
	Sfx.play("call_in", -5.0)


# ================================================================ goals

func _strength_of(list: Array) -> float:
	var hp := 0.0
	var mx := 0.0
	for u in list:
		hp += u.hull + u.shield
		mx += u.max_hull + u.max_shield
	return hp / mx if mx > 0.0 else 0.0


static func _count(list: Array) -> String:
	var n: int = list.filter(func(u): return not SC.is_squadron(u)).size()
	return "%d ship%s" % [n, "" if n == 1 else "s"]


## Any one of the goals wins the space stage, and so does destroying every ship.
## {kind, icon, title, note (short, on the right), tip, bar, col, done}
func _goal_list(b: Dictionary) -> Array:
	var out := []
	var goals: Dictionary = b.get("goals", {})
	if String(b.get("lesson", "")) == "platform":
		for u in b.units:
			if u.kind == "platform" and u.side != Game.REPUBLIC:
				var left: float = maxf(0.0, u.hull + u.shield) / maxf(1.0, u.max_hull + u.max_shield)
				out.append({"kind": "platform", "icon": "flagship", "title": "Destroy gun platform", "done": u.hull <= 0.0, "bar": left,
					"note": "%d%%" % ceili(left * 100.0), "col": UITheme.ACCENT, "tip": "Can't move, no reinforcements"})
	if goals.is_empty():
		return out
	var defending: bool = goals.get("attacker", "") != Game.REPUBLIC
	var fid: int = int(goals.get("flagship", -1))
	if fid != -1:
		var fl: Dictionary = Game.space.unit_by_id(b, fid)
		var row := {"kind": "flag", "icon": "flagship", "title": "Destroy flagship", "done": goals.get("flag_down", false), "bar": 0.0, "note": "", "col": UITheme.ACCENT}
		if row.done:
			row.tip = "%s Enemy fleet retreating." % ("Ship disabled." if fl.has("story") else "Flagship disabled." if fl.get("crippled", false) and fl.hull > 0.0 else "Flagship destroyed.")
		elif fl.is_empty() or fl.gone:
			row.note = "Escaped"
			row.tip = "Flagship escaped"
		else:
			var left: float = fl.hull / maxf(1.0, fl.max_hull)
			for h in fl.get("hps", []):
				if h.k == "bridge":
					left = h.hp / maxf(1.0, h.max)
			row.bar = left
			row.note = "Bridge %d%%" % int(ceil(left * 100))
			row.tip = "%s." % SC.stats(fl.kind).name
			if fl.has("admiral"):
				row.title = "Destroy flagship: %s" % String(Admirals.by_id(fl.admiral).short)
				var adm: Dictionary = Admirals.by_id(fl.admiral)
				row.tip = "%s, Admiral: %s." % [SC.stats(fl.kind).name, adm.name]
			if fl.shield > 1.0:
				row.note = "Shields up"
				row.tip += " Shields: up."
			var scr: float = Game.space.screen(b, fl)
			if scr > 0.0:
				row.tip += " Escort protection: %d%%." % int(scr * 100)
		if fl.has("story"):
			row.title = "Disable the %s" % fl.name      # (Hunker's: she stays in one piece whatever hits her)
		out.append(row)
	if goals.has("orbit"):
		var st: Dictionary = view._orbit_state(b)
		var need: float = float(goals.orbit_need)
		var have: float = float(goals.orbit)
		var row := {"kind": "orbit", "icon": "orbit", "bar": clampf(have / maxf(1.0, need), 0.0, 1.0), "done": false, "col": view.OURS}
		row.note = "%d%%" % int(100.0 * have / maxf(1.0, need))
		if not defending:
			row.title = "Take orbit"
			row.done = goals.get("orbit_won", false)
			if row.done:
				row.tip = "Orbit: secured"
			elif st.a_in and st.d_in:
				row.title = "Orbit: contested"
				row.tip = "Both sides in the zone. Timer paused."
			elif st.a_in:
				row.title = "Taking orbit"
				row.tip = "Zone: ours. Keep enemies out."
			elif st.d_in:
				row.tip = "Zone: enemy. Move ships in."
			else:
				row.tip = "Hold the zone for %s" % Game.space.real_text(b, need)
		else:
			row.title = "Defend orbit"
			row.col = UITheme.ACCENT
			row.bad = st.a_in
			if st.a_in and not st.d_in:
				row.title = "Orbit: enemy control"
				row.tip = "Zone: enemy only. Move ships in."
			elif st.a_in:
				row.title = "Orbit: contested"
				row.tip = "Enemy landing: blocked"
			else:
				row.tip = "Enemy landing in %s (zone uncontested)" % Game.space.real_text(b, need)
		out.append(row)
	var sid: int = int(goals.get("shield", -1))
	if sid != -1:
		var sg: Dictionary = Game.space.unit_by_id(b, sid)
		var left: float = 0.0 if sg.is_empty() else maxf(0.0, sg.hull) / maxf(1.0, sg.max_hull)
		out.append({"kind": "shield", "icon": "planet_shield", "title": "Disable planetary shield", "done": goals.get("shield_down", false), "bar": left, "note": "%d%%" % int(ceil(left * 100)), "col": UITheme.ACCENT,
			"tip": "Shield down. Landing: open." if goals.get("shield_down", false) else "Target: shield projector"})
	return out


func _draw_goals() -> void:
	var b: Dictionary = view._data()
	_goal_rows.clear()
	if b.is_empty() or view.mode != "battle":
		return
	var list := _goal_list(b)
	var w := _goals.size.x
	var f := UITheme.font(600)
	var want := 22.0 + list.size() * 34.0
	if absf(_goals.custom_minimum_size.y - want) > 0.5:
		_goals.custom_minimum_size.y = want
		_goal_box.reset_size()
	# Who is winning: your side fills from the middle to the left, theirs to
	# the right.
	if b.has("routed"):
		var won: bool = b.routed != Game.REPUBLIC
		_goals.draw_string(f, Vector2(0, 15), "Enemy fleet retreating" if won else "Our fleet retreating", HORIZONTAL_ALIGNMENT_CENTER, w, 17, UITheme.GREEN if won else UITheme.ACCENT)
	else:
		var mine: Array = Game.space.alive(b, Game.REPUBLIC)
		var theirs: Array = Game.space.alive(b, "enemy")
		_goals.draw_string(f, Vector2(0, 13), _count(mine), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, view.OURS)
		_goals.draw_string(f, Vector2(0, 13), _count(theirs), HORIZONTAL_ALIGNMENT_RIGHT, w, 14, UITheme.ACCENT)
		var half := w * 0.5 - 62.0
		var a := _strength_of(mine) * half
		var c := _strength_of(theirs) * half
		for r in [[Rect2(w * 0.5 - 2 - half, 5, half, 7), Color(UITheme.LINE, 0.16)], [Rect2(w * 0.5 + 2, 5, half, 7), Color(UITheme.LINE, 0.16)],
				[Rect2(w * 0.5 - 2 - a, 5, a, 7), view.OURS], [Rect2(w * 0.5 + 2, 5, c, 7), UITheme.ACCENT]]:
			_goals.draw_style_box(UITheme.slab(r[1]), r[0])
	var mouse := _goals.get_local_mouse_position()
	var y := 24.0
	for row in list:
		var rr := Rect2(-4, y, w + 8, 32)
		if rr.has_point(mouse):
			_goals.draw_style_box(UITheme.box(Color(UITheme.BLUE_DEEP, 0.6), Color(UITheme.BLUE, 0.0), 6), rr)
		var ink: Color = UITheme.GREEN if row.done else UITheme.ACCENT if row.get("bad", false) else UITheme.TEXT
		SpaceIcons.draw(_goals, row.icon, Rect2(0, y + 5, 22, 22), UITheme.GREEN if row.done else UITheme.GOLD, 1.5)
		_goals.draw_string(f, Vector2(32, y + 17), row.title, HORIZONTAL_ALIGNMENT_LEFT, w - 120, 17, ink)
		_goals.draw_string(UITheme.font(500), Vector2(32, y + 16), "Done" if row.done else row.note, HORIZONTAL_ALIGNMENT_RIGHT, w - 32, 14, UITheme.GREEN if row.done else UITheme.MUTED)
		if not row.done:
			_goals.draw_style_box(UITheme.slab(Color(UITheme.LINE, 0.16)), Rect2(32, y + 23, w - 32, 5))
			if float(row.bar) > 0.0:
				_goals.draw_style_box(UITheme.slab(row.col), Rect2(32, y + 23, maxf(3.0, (w - 32) * float(row.bar)), 5))
		_goal_rows.append({"rect": rr, "kind": row.kind, "tip": row.tip})
		y += 34.0


func _goals_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var tip := "Or: destroy every enemy ship"
		for r in _goal_rows:
			if r.rect.has_point(event.position):
				tip = r.tip + "\nClick: show"
		_goals.tooltip_text = tip
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var b: Dictionary = view._data()
	if b.is_empty():
		return
	var goals: Dictionary = b.get("goals", {})
	for r in _goal_rows:
		if not r.rect.has_point(event.position):
			continue
		var at := Vector2(-1, -1)
		match r.kind:
			"flag":
				var fl: Dictionary = Game.space.unit_by_id(b, int(goals.get("flagship", -1)))
				if not fl.is_empty() and not fl.gone:
					at = fl.pos
			"orbit":
				at = SC.ORBIT_POS
			"platform":
				for u in b.units:
					if u.kind == "platform" and u.side != Game.REPUBLIC:
						at = u.pos
			"shield":
				var sg: Dictionary = Game.space.unit_by_id(b, int(goals.get("shield", -1)))
				if not sg.is_empty():
					at = sg.pos
		if at.x >= 0.0:
			_look(at)
			Sfx.play("ui_click")
		return


## Swing the camera over to a spot on the map.
func _look(at: Vector2) -> void:
	view._follow = -1
	view._cam.go(view.to_world(at))


# ================================================================ the fleet and the picked ship

func _update_fleet(b: Dictionary, u: Dictionary) -> void:
	var all: Array = Game.space.alive(b, Game.REPUBLIC)
	if view.mode == "battle":
		view._orders.sort_groups(b)
	var ships: Array = all.filter(func(x): return not SC.stats(x.kind).get("fighter", false))
	var wings: Array = all.filter(func(x): return SC.is_squadron(x))
	var sig := "%s|%s|%d|%s" % [view.mode, str(u.get("id", -1)), view._sel.size(), u.get("doctrine", "")]
	if sig != _sig:
		_sig = sig
		_build_orders(b, u)
	_describe(b, u)
	fleet.position = Vector2(EDGE, _head.position.y + _head.size.y + 12.0)
	var talk := 60.0
	for s in [tips, _comm]:
		if s.visible:
			talk = maxf(talk, s.size.y + 4.0)
	fleet.flanked.clear()
	for s in ships:
		if view.mode == "battle" and Flanks.hit_part(b, s) != Flanks.BOW:
			fleet.flanked[s.id] = true
	fleet.refresh(ships, wings, view._sel, size.y - fleet.position.y - talk - 44.0)


func _fleet_clicked(id: int) -> void:
	var u: Dictionary = Game.space.unit_by_id(view._data(), id)
	if u.is_empty():
		return
	close_popup()
	Sfx.play("ui_click")
	var now := Time.get_ticks_msec()
	var again_quick := now - _click_ms < 400
	_click_ms = now
	if Input.is_key_pressed(KEY_SHIFT):
		if view._sel.has(id):
			view._sel.erase(id)
		else:
			view._sel[id] = true
		return
	var already: bool = view._sel.has(id) and view._sel.size() == 1
	view._sel.clear()
	view._sel[id] = true
	if already and again_quick:
		_look(u.pos)


## Her orders, under her name.
func _build_orders(_b: Dictionary, u: Dictionary) -> void:
	# (Out at once: old and new buttons in one grid made the panel jump.)
	for c in fleet.orders.get_children():
		fleet.orders.remove_child(c)
		c.queue_free()
	if u.is_empty():
		return
	if view.mode == "battle" and SC.is_squadron(u):
		_order("attack", "Engage", "Attack freely", _tell.bind("attack"), "attack")
		_order("sweep", "Fight there", SWEEP_TIP, func(): view.pick_spot(true), "sweep")
		_order("hold", "Hold", "Hold position, fire at anything in range", _tell.bind("hold"), "hold")
		if u.has("carrier"):
			_order("escort", "Escort", "Escort the carrier. Another ship: right-click it.", _tell.bind("escort"), "escort")
		_order("dock", "Hangar", "Land: repair and rearm. Replacing lost craft costs supplies.", func(): view._dock_selected(), "dock")
	elif view.mode == "battle" and u.speed > 0.0:
		_order("attack", "Engage", "Attack freely", _tell.bind("attack"), "attack")
		_order("sweep", "Fight there", SWEEP_TIP, func(): view.pick_spot(true), "sweep")
		if Flanks.turns(u):
			_order("flank", "Get behind", FLANK_TIP, func(): view.go_round(), "flank")
		_order("hold", "Hold", "Hold position, fire at anything in range", _tell.bind("hold"), "hold")
		if u.get("rescue", false):
			_order("pods", "Pods", "Collect escape pods", _tell.bind("rescue"), "rescue")
		_order("retreat", "Retreat", "Leave the battle. Can't return.", _tell.bind("retreat"), "retreat")
	var doc: Dictionary = Galaxy.DOCTRINES.get(u.get("doctrine", "nearest"), Galaxy.DOCTRINES.nearest)
	_order("coordinate", "Targets", "Target priority: %s" % String(doc.name).to_lower(), open_doctrines)
	if SC.stats(u.kind).speed > 0.0 and not SC.stats(u.kind).get("fighter", false):
		_order("formation", "Formation", "Formation of selected ships", open_formations)


func _tell(type: String) -> void:
	view._order_selected({"type": type})


func _order(icon: String, word: String, tip: String, fn: Callable, type := "-") -> void:
	var bt := IconButton.new(icon, tip, 28)
	bt.word = word
	bt.custom_minimum_size = Vector2(0, 28)
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bt.set_meta("order", type)
	bt.pressed.connect(fn)
	fleet.orders.add_child(bt)


func _describe(b: Dictionary, u: Dictionary) -> void:
	var parts: Control = fleet.parts
	if u.is_empty():
		fleet.who.text = ""
		return
	var n: int = view._sel.size()
	fleet.who.text = String(u.name) + (" and %d more" % (n - 1) if n > 1 else "")
	var what := ""
	if SC.is_squadron(u):
		what = String(SC.SQUADRONS.get(u.kind, {}).get("role", "Squadron"))
		if u.has("wing"):
			# The carrier's own squadron: its rank, and your clones in the cockpits.
			var np: int = int(u.get("wing_pilots", 0))
			what = "%s %s" % [SC.WING_RANKS[int(u.get("wing_lvl", 0))][1], what.to_lower()]
			if u.has("callsign"):
				what += ", \"%s\"" % u.callsign
			if np > 0:
				what += ", %d of your pilots" % np
		var home: Dictionary = Game.space.unit_by_id(b, int(u.get("carrier", -1)))
		if not home.is_empty():
			what += ". Carrier: %s" % home.name
	elif u.has("ally"):
		what = Regiments.title(String(u.ally))
	elif u.has("army_id"):
		var a: Dictionary = Game.army_by_id(u.army_id)
		if not a.is_empty():
			var lvl := int(Game.ship_rep_level(a))
			what = "" if lvl == 0 else "%s ship" % Game.ship_rep_name(a)
	fleet.what.text = what
	fleet.kind.text = "" if SC.is_squadron(u) else String(SC.stats(u.kind).name)
	# (What she was told to do is the amber button.)
	var prey: Dictionary = Game.space.unit_by_id(b, int(u.order.get("target", -1))) if u.order.get("flank", false) else {}
	var o: String = ("Behind target" if Flanks.weak(prey) and Flanks.behind(u.pos, prey, Game.space.reach(u)) else "Flanking") if not prey.is_empty() else {"focus": "Focus fire", "move": "Moving", "sweep": "Attack move", "dock": "Returning to hangar"}.get(u.order.type, "")
	var more: int = u.order.get("then", []).size()
	if more > 0:
		o += ", %d more stop%s" % [more, "" if more == 1 else "s"]
	var fx := [o] if o != "" and view.mode == "battle" else []
	for k in u.get("fx", {}):
		if float(u.fx[k]) > float(b.get("last", 0.0)) and Galaxy.AB.has(k):
			fx.append(String(Galaxy.AB[k].name))
	if SC.is_cluster(u):
		fx.append("%d/%d left" % [SC.pieces_left(u), int(u.pieces_max)])
	if view.mode == "battle":
		var mods: Dictionary = u.get("fx", {})
		if float(u.get("ion_until", 0.0)) > float(b.get("last", 0.0)):
			fx.append("Disabled (ion)")
		if u.get("no_shield", false):
			fx.append("Shield generator down")
		var part := Flanks.hit_part(b, u)
		if part != Flanks.BOW:
			var by: Dictionary = Game.space.unit_by_id(b, int(u.flanked.by))
			fx.append("%s by a %s" % ["Hit from behind" if part == Flanks.ASTERN else "Flanked: side", String(SC.stats(by.kind).name).to_lower() if not by.is_empty() else "droid ship"])
		if u.get("in_rock", false) and SC.is_big(u.kind):
			fx.append("Asteroids: no damage (deflectors)" if mods.has("rock_safe") else "Asteroids: slow, hull damage")
		if u.get("in_neb", false):
			fx.append("Nebula: no penalty (sensors)" if mods.has("neb_safe") else "Nebula: short range, no shield recharge")
	if u.get("relay", false):
		fx.append("Fleet bonus while alive: +%d%% damage" % int(Orbitals.RELAY_BONUS * 100))
	fleet.doing.text = ". ".join(fx)
	for l in [fleet.what, fleet.doing]:
		l.visible = l.text != ""
	for bt in fleet.orders.get_children():
		bt.active = view.mode == "battle" and bt.get_meta("order", "-") == ("sweep" if view._pick_move and view._pick_sweep else "flank" if u.order.get("flank", false) else String(u.order.type))
	parts.visible = not (u.get("hps", []) as Array).is_empty()
	parts.queue_redraw()


## Her parts: one small mark each, coloured by how much is left of it.
func draw_parts() -> void:
	var b: Dictionary = view._data()
	var u := primary(b) if not b.is_empty() else {}
	var hps: Array = u.get("hps", [])
	var tip := ""
	for i in hps.size():
		var r := Rect2(Vector2(i * 28, 1), Vector2(22, 22))
		view._hp_icon(fleet.parts, r, hps[i], false, false)
		if r.grow(3).has_point(fleet.parts.get_local_mouse_position()):
			tip = "%s, %d%%" % [SC.HP[hps[i].k].name, int(100.0 * hps[i].hp / maxf(1.0, hps[i].max))]
	fleet.parts.tooltip_text = tip


func _update_ring(b: Dictionary, u: Dictionary) -> void:
	var at: Vector2 = view._screen(u) if not u.is_empty() else Vector2(-9999, -9999)
	ring.visible = view.mode == "battle"
	if u.is_empty() or at.x < -900.0 or view._units[u.id].out:
		ring.track({})
	else:
		ring.track({"id": u.id, "foe": false, "hull": u.hull / maxf(1.0, u.max_hull),
			"shield": u.shield / u.max_shield if u.max_shield > 0.0 else -1.0}, at, view._radius(u))
	ring.set_abilities([] if view.mode != "battle" else _abilities(b))


## Every ability among the picked ships. One ship: her locked ones too, so
## you can see what her reputation will unlock.
func _abilities(b: Dictionary) -> Array:
	var groups := {}
	var picked := 0
	for id in view._sel:
		var u: Dictionary = Game.space.unit_by_id(b, id)
		if u.is_empty() or u.hull <= 0.0 or u.side != Game.REPUBLIC:
			continue
		picked += 1
		for ab in Galaxy.abilities_of(u.kind):
			if not groups.has(ab.id):
				groups[ab.id] = {"ab": ab, "ready": 0, "wait": INF, "unlocked": false, "active": false, "why": ""}
			var gp: Dictionary = groups[ab.id]
			if ab.lvl <= int(u.get("rep_level", 0)):
				gp.unlocked = true
				var wait: float = Game.space.ability_wait(b, u, ab)
				if wait <= 0.0:
					var why: String = Game.space.ability_problem(b, u, ab.id)
					if why == "":
						gp.ready += 1
					else:
						gp.why = why
				gp.wait = minf(gp.wait, wait)
				if float(u.get("fx", {}).get(ab.id, 0.0)) > float(b.get("last", 0.0)):
					gp.active = true
	var out := []
	for gp in groups.values():
		if picked > 1 and not gp.unlocked or out.size() >= 9:
			continue
		var ab: Dictionary = gp.ab
		var cool: float = 0.0 if gp.ready > 0 or not gp.unlocked else clampf(gp.wait / float(ab.cd), 0.0, 1.0)
		out.append({"id": ab.id, "icon": ab.icon, "locked": not gp.unlocked, "count": gp.ready, "active": gp.active,
			"disabled": not gp.unlocked or gp.ready == 0, "cooldown": cool, "cooldown_text": view._short_time(gp.wait) if cool > 0.0 else "",
			"why": "" if gp.ready > 0 else ability_why(b, gp),
			"tip": "%s\n%s\n%s" % [ab.name, ab.about, String(gp.why) if gp.ready == 0 and gp.why != "" else ("Cooldown: %s" % Game.space.real_text(b, float(ab.cd))) if gp.unlocked else ability_why(b, gp)]})
	return out


## Why a button does nothing now: "Ready in 40 s", "No fighters aboard".
func ability_why(b: Dictionary, gp: Dictionary) -> String:
	if not gp.unlocked:
		return "Unlocks at: %s" % String(Game.REP_NAMES[gp.ab.lvl]).to_lower()
	return String(gp.why) if gp.why != "" else "Ready in %s" % Game.space.real_text(b, float(gp.wait))


## Number key i (0 = the 1 key).
func fire_key(i: int) -> void:
	var id := ring.ability_at(i)
	if id == "":
		return
	for a in _abilities(view._data()):
		if a.id == id and a.disabled:
			# The key has to answer too when the button is grey.
			Sfx.play("ui_refused")
			tell("%s: %s" % [String(Galaxy.AB[id].name).trim_suffix("!"), String(a.why)])
			return
	view._fire_ability(id)


## A short message at the bottom of the screen.
func tell(text: String) -> void:
	_note = text
	_note_t = NOTE_SECS


## The part of the screen no pane covers.
func clear_space() -> Rect2:
	var a := Vector2(12, _goal_box.get_global_rect().end.y + 8.0)
	var b := size - Vector2(12, 12.0 + (ring.reach() if ring.visible else 0.0))
	if fleet.is_visible_in_tree():
		a.x = fleet.get_global_rect().end.x + 10.0
	if _deck_pane.is_visible_in_tree():
		b.x = _deck_pane.get_global_rect().position.x - 10.0
	return Rect2(a, (b - a).max(Vector2.ZERO))


# ================================================================ small menus

func popup_open() -> bool:
	return _popup.visible


func close_popup() -> void:
	if _popup:
		_popup.hide()


## A list to pick from, beside the fleet pane: [{id, icon, name, about}].
func _open_popup(title: String, items: Array, on_pick: Callable, current: String) -> void:
	for c in _popup.get_children():
		_popup.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_popup.add_child(col)
	col.add_child(UITheme.title(title, 19))
	for it in items:
		var on: bool = it.id == current
		var bt := Button.new()
		bt.focus_mode = Control.FOCUS_NONE
		bt.custom_minimum_size = Vector2(330, 48)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			bt.add_theme_stylebox_override(st, UITheme.hot_box() if on else UITheme.hover_box() if st != "normal" else UITheme.btn_box())
		bt.pressed.connect(func():
			on_pick.call(it.id)
			close_popup())
		bt.draw.connect(func():
			var ink := UITheme.AMBER_TEXT if on else UITheme.TEXT
			SpaceIcons.draw(bt, it.icon, Rect2(10, 11, 26, 26), ink, 1.6)
			bt.draw_string(UITheme.font(600), Vector2(46, 21), it.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
			bt.draw_string(UITheme.font(500), Vector2(46, 38), it.about, HORIZONTAL_ALIGNMENT_LEFT, bt.size.x - 54, 13, UITheme.MUTED))
		var need := UITheme.font(500).get_string_size(it.about, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 60.0
		bt.custom_minimum_size.x = clampf(need, 330.0, 470.0)
		col.add_child(bt)
	_popup.reset_size()
	_popup.show()
	var r := fleet.get_global_rect()
	var sz := _popup.get_combined_minimum_size()
	# (above her abilities)
	var low := size.y - 8.0 - (ring.reach() + 16.0 if ring.visible else 0.0)
	_popup.position = Vector2(r.end.x + 14, minf(r.end.y, low) - sz.y).clamp(Vector2(8, 8), size - sz - Vector2(8, 8))


func open_doctrines() -> void:
	var u := primary(view._data())
	var items := []
	for k in Galaxy.DOCTRINES:
		var d: Dictionary = Galaxy.DOCTRINES[k]
		items.append({"id": k, "icon": d.icon, "name": d.name, "about": d.about})
	_open_popup("Target priority", items, func(d: String): view._set_doctrine(d), u.get("doctrine", "nearest"))


func open_formations() -> void:
	var items := []
	for k in Galaxy.FORMATIONS:
		var f: Dictionary = Galaxy.FORMATIONS[k]
		items.append({"id": k, "icon": FORMATION_ICONS.get(k, "formation"), "name": f.name, "about": f.about})
	var cur: String = Game.defence_plan(view.key).get("formation", "line") if view.mode == "defence" else ""
	_open_popup("Formation", items, func(f: String): view._apply_formation(f), cur)


# ================================================================ the flight deck

func _update_deck(b: Dictionary, u: Dictionary) -> void:
	var on: bool = view.mode == "battle" and not u.is_empty() and u.side == Game.REPUBLIC and u.has("hangar") and u.hull > 0.0 and not u.gone
	if on and u.hangar.has("types") and u.hangar.types.is_empty() and Game.space.squadrons_out(b, u).is_empty():
		on = false   # no fighters unlocked yet: nothing to show
	_deck_pane.visible = on
	if not on:
		_deck_sig = ""
		return
	var h: Dictionary = u.hangar
	var types: Array = SC.CARRIERS.get(u.kind, {}).get("types", [])
	var free: bool = b.get("test", false) or b.get("loan", false)
	var sig := "%d|%s|%s" % [u.id, str(h.get("bomber", false)), str(free)]
	if sig != _deck_sig:
		_deck_sig = sig
		for c in _deck_types.get_children():
			c.queue_free()
		_deck_btns.clear()
		for k in types:
			var bt := ShipButton.new(String(k), "", 53)
			bt.pressed.connect(_ready_squadron.bind(String(k)))
			_deck_types.add_child(bt)
			_deck_btns.append({"btn": bt, "kind": k})
	var out: int = Game.space.squadrons_out(b, u).size()
	var works: bool = Game.space.can_launch(u)
	_deck_n.text = "%d of %d bays" % [out + h.queue.size(), int(h.bays)] if works else "Hangar wrecked"
	_deck_n.add_theme_color_override("font_color", UITheme.MUTED if works else UITheme.ACCENT)
	for e in _deck_btns:
		var kind: String = e.kind
		var sq: Dictionary = SC.SQUADRONS[kind]
		var st: Dictionary = SC.stats(kind)
		var why: String = Game.space.squadron_problem(b, u, kind)
		var locked: bool = not Game.space.unlocked(u, kind) or (sq.has("needs") and not h.get("bomber", false))
		var bt: ShipButton = e.btn
		bt.disabled = why != ""
		bt.modulate = Color(1, 1, 1, 0.75) if why != "" else Color.WHITE
		bt.caption = "Locked" if locked else "Free" if free else str(int(sq.supplies))
		var tip := "%s, %s\n%s\nCraft: %d. Cost: %s. Ready in: %s" % [st.name, String(sq.role).to_lower(), sq.about, int(st.craft),
			"free (this battle)" if b.get("loan", false) else "free (test battle)" if free else "%d supplies" % int(sq.supplies), Game.space.real_text(b, float(sq.prep) / float(h.get("rate", 1.0)))]
		if why != "":
			tip += "\n" + why
		bt.tooltip_text = tip
	_budget_btn.text = "Auto budget: %d supplies" % Game.space.auto_budget()
	_deck.queue_redraw()
	_deck_pane.reset_size()


func _ready_squadron(kind: String) -> void:
	var b: Dictionary = view._data()
	var u := primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	var why: String = Game.space.order_squadron(b, u, kind)
	if why != "":
		view._toast(why)
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	var prep: float = float(u.hangar.queue[-1].prep)
	view._toast("%s: preparing %s, ready in %s" % [u.name, SC._a(SC.stats(kind).name), Game.space.real_text(b, prep)])


## The carrier's bays, one row each: a squadron that's out (with its craft),
## one being readied (with a progress bar), one waiting on the deck, or empty.
func _deck_list(b: Dictionary, u: Dictionary) -> Array:
	var out := []
	for sq in Game.space.squadrons_out(b, u):
		out.append({"type": "out", "uid": sq.id, "u": sq})
	var q: Array = u.hangar.queue
	for i in q.size():
		out.append({"type": "deck", "i": i, "e": q[i]})
	while out.size() < int(u.hangar.bays):
		out.append({"type": "empty"})
	return out


func _draw_deck() -> void:
	_deck_slots.clear()
	var b: Dictionary = view._data()
	var u := primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	var list := _deck_list(b, u)
	var f := UITheme.font(600)
	var thin := UITheme.font(500)
	var w := _deck.size.x
	const ROW := 40.0
	var want := list.size() * ROW - 4.0
	if absf(_deck.custom_minimum_size.y - want) > 0.5:
		_deck.custom_minimum_size.y = want
	var mouse := _deck.get_local_mouse_position()
	var tip := ""
	for i in list.size():
		var it: Dictionary = list[i]
		var r := Rect2(0, i * ROW, w, ROW - 4.0)
		var hot: bool = r.has_point(mouse) and it.type != "empty"
		var head := "Empty bay"
		var sub := ""
		var col := UITheme.MUTED
		var frac := -1.0
		var marks := [0, 0]
		var amber := false
		var say_tip := ""
		match it.type:
			"out":
				var sq: Dictionary = it.u
				col = UITheme.TEXT
				head = String(sq.name).get_slice(" ", 0)
				sub = {"dock": "Returning", "escort": "Escorting", "move": "Moving", "hold": "Holding", "focus": "Attack run"}.get(sq.order.get("type", ""), "Engaging")
				marks = [SC.craft_left(sq), int(sq.craft_max)]
				say_tip = "%s: %d of %d craft. Click: select. Right-click: recall." % [sq.name, marks[0], marks[1]]
			"deck":
				var e: Dictionary = it.e
				var nm := String(e.get("name", "")).get_slice(" ", 0)
				head = nm if nm != "" else String(SC.SQUADRONS[e.kind].short)
				col = UITheme.TEXT
				if float(e.left) <= 0.0:
					amber = true
					sub = "Click to launch"
					say_tip = "Ready. Launches on contact or on click."
				elif int(it.i) == 0:
					frac = 1.0 - float(e.left) / maxf(1.0, float(e.prep))
					sub = "%s %s" % ["Rearming," if e.get("rearm", false) else "Ready in", view._short_time(float(e.left))]
					say_tip = "In preparation. Right-click: cancel (refund)."
				else:
					sub = "Waiting"
					say_tip = "Queued. Right-click: cancel (refund)."
		if hot:
			tip = say_tip
		if amber:
			_deck.draw_style_box(UITheme.hot_box(), r)
			col = UITheme.AMBER_TEXT
		elif it.type != "empty":
			_deck.draw_style_box(UITheme.hover_box() if hot else UITheme.btn_box(), r)
		else:
			_deck.draw_style_box(UITheme.box(Color(UITheme.PANEL, 0.25), Color(UITheme.BLUE, 0.3), 8), r)
			col = Color(UITheme.MUTED, 0.6)
		_deck.draw_string(f, r.position + Vector2(10, 23), head, HORIZONTAL_ALIGNMENT_LEFT, 100, 16, col)
		_deck.draw_string(thin, r.position + Vector2(10, 22 if int(marks[1]) == 0 and frac < 0.0 else 16), sub, HORIZONTAL_ALIGNMENT_RIGHT, w - 20, 14, col if amber else UITheme.MUTED)
		if frac >= 0.0:
			_deck.draw_style_box(UITheme.slab(Color(UITheme.LINE, 0.18)), Rect2(r.position + Vector2(w - 110, 24), Vector2(100, 5)))
			_deck.draw_style_box(UITheme.slab(UITheme.LINE), Rect2(r.position + Vector2(w - 110, 24), Vector2(maxf(3.0, 100 * frac), 5)))
		for k in int(marks[1]):
			_deck.draw_style_box(UITheme.slab(UITheme.GREEN if k < int(marks[0]) else Color(UITheme.LINE, 0.2), 1), Rect2(r.position + Vector2(w - 10 - (int(marks[1]) - k) * 11 + 3, 23), Vector2(8, 7)))
		_deck_slots.append({"rect": r, "it": it})
	_deck.tooltip_text = tip


func _deck_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var b: Dictionary = view._data()
	var u := primary(b) if not b.is_empty() else {}
	if u.is_empty() or not u.has("hangar"):
		return
	for sl in _deck_slots:
		if not sl.rect.has_point(event.position):
			continue
		var it: Dictionary = sl.it
		if it.type == "out":
			var sq: Dictionary = it.u
			if event.button_index == MOUSE_BUTTON_LEFT:
				view._sel.clear()
				view._sel[sq.id] = true
				_look(sq.pos)
				Sfx.play("ui_click")
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				sq.order = {"type": "dock", "player": true}
				view._toast("Recalled: %s" % sq.name)
				Sfx.play("ui_confirm")
		elif it.type == "deck":
			var e: Dictionary = it.e
			if event.button_index == MOUSE_BUTTON_LEFT and float(e.left) <= 0.0:
				e.erase("free")
				Sfx.play("ui_confirm")
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				var back: int = Game.space.cancel_squadron(b, u, int(it.i))
				view._toast("Cancelled.%s" % ((" Refund: %d supplies." % back) if back > 0 else ""))
				Sfx.play("ui_back")
		return


# ================================================================ the defence planner

func refresh_plan() -> void:
	for c in _plan_box.get_children():
		_plan_box.remove_child(c)
		c.queue_free()
	var pid: String = view.key
	var units: Array = view._preview.units
	var plan: Dictionary = Game.defence_plan(pid)
	var batteries: int = units.filter(func(u): return u.kind == "battery").size()
	var f: Dictionary = Galaxy.FORMATIONS.get(plan.get("formation", "line"), Galaxy.FORMATIONS.line)
	_plan_box.add_child(UITheme.title("Formation", 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_plan_box.add_child(row)
	for k in Galaxy.FORMATIONS:
		var fb := IconButton.new(FORMATION_ICONS[k], "%s\n%s" % [Galaxy.FORMATIONS[k].name, Galaxy.FORMATIONS[k].about], 41)
		fb.active = plan.get("formation", "line") == k
		fb.pressed.connect(func():
			view._sel.clear()
			view._apply_formation(k)
			refresh_plan())
		row.add_child(fb)
	_plan_text("%s. %s" % [f.name, f.about], UITheme.TEXT)
	if not units.any(func(u): return u.has("army_id")):
		_plan_text("Defenders: none. Ships parked in orbit defend the world.", UITheme.GOLD)
	if batteries > 0:
		_plan_text("Orbital batteries: %d" % batteries)
	var ready: Array = Game.orbitals(pid).filter(func(o): return Game.orbital_ready(o))
	if not ready.is_empty():
		_plan_text("In orbit: %s. Automatic." % Orbitals.describe(ready, {}))
	var terr: Array = view._preview.get("terrain", [])
	if not terr.is_empty():
		_plan_text("%s. %s" % [SpaceTerrain.describe(terr), "Big ships: avoid without deflectors" if terr.any(func(z): return z.kind == "asteroids")
			else "Ships inside: hidden, shorter range, no shield recharge"])
	_plan_text("Select a ship to set its target priority")
	_plan_pane.reset_size()


func _plan_text(text: String, col := UITheme.MUTED) -> void:
	var l := UITheme.label(text, 14, col, true)
	l.custom_minimum_size.x = 226
	_plan_box.add_child(l)


# ================================================================ the radar

## A map point on the radar. Ahead is up: the planet sits at the top, as you
## see it from the start.
func _rad(p: Vector2) -> Vector2:
	var d := Vector2(p.x - RADAR_MID.x, RADAR_MID.y - p.y) / RADAR_REACH * (RADAR * 0.5)
	return Vector2(RADAR, RADAR) * 0.5 + d


func _on_rim(at: Vector2, inset := 7.0) -> Vector2:
	var mid := Vector2(RADAR, RADAR) * 0.5
	return mid + (at - mid).limit_length(RADAR * 0.5 - inset)


static func _round(at: Vector2, r: float, n := 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(at + Vector2.from_angle(TAU * i / n) * r)
	return pts


func _draw_radar() -> void:
	var mid := Vector2(RADAR, RADAR) * 0.5
	var r := RADAR * 0.5
	GlassPane.draw_disc(_radar, Vector2(mid.x, RADAR + 16.0), r * 0.86)
	_radar.draw_circle(mid, r, Color(0.02, 0.12, 0.21, 0.9), true, -1.0, true)
	for k in [0.36, 0.68]:
		_radar.draw_arc(mid, r * k, 0, TAU, 48, Color(UITheme.LINE, 0.2), 1.0, true)
	_radar.draw_line(mid - Vector2(r, 0), mid + Vector2(r, 0), Color(UITheme.LINE, 0.16), 1.0)
	_radar.draw_line(mid - Vector2(0, r), mid + Vector2(0, r), Color(UITheme.LINE, 0.16), 1.0)
	var rim := _round(mid, r - 1.0, 64)
	var b: Dictionary = view._data()
	if not b.is_empty():
		_radar_map(b, rim)
	_radar.draw_arc(mid, r, 0, TAU, 72, UITheme.LINE, 2.0, true)


func _radar_map(b: Dictionary, rim: PackedVector2Array) -> void:
	var px := RADAR * 0.5 / RADAR_REACH      # pixels to a map unit
	if b.get("planet", false):
		for piece in Geometry2D.intersect_polygons(_round(_rad(SC.PLANET_POS), 560.0 * px, 48), rim):
			_radar.draw_colored_polygon(piece, Color(0.45, 0.65, 0.8, 0.28))
	if b.get("goals", {}).has("orbit"):
		_radar.draw_arc(_rad(SC.ORBIT_POS), SC.ORBIT_R * px, 0, TAU, 32, Color(UITheme.GOLD, 0.5), 1.0, true)
	for z in b.get("terrain", []):
		var zcol: Color = SpaceTerrain.KINDS[z.kind].col
		for piece in Geometry2D.intersect_polygons(_round(_rad(z.pos), float(z.r) * px, 24), rim):
			_radar.draw_colored_polygon(piece, Color(zcol, 0.25))
	# Which way you're looking.
	var eye := _rad(view.to_map(view._cam.global_position))
	var fwd: Vector3 = -view._cam.global_basis.z
	var way := (_rad(view.to_map(view._cam.global_position + Vector3(fwd.x, 0, fwd.z) * 10.0)) - eye).normalized()
	if way != Vector2.ZERO:
		var half: float = deg_to_rad(view._cam.fov * 0.5) * 1.5
		var wedge := PackedVector2Array([eye, eye + way.rotated(-half) * 320.0, eye + way.rotated(half) * 320.0])
		for piece in Geometry2D.intersect_polygons(wedge, rim):
			_radar.draw_colored_polygon(piece, Color(view.OURS, 0.1))
	for w in Game.space.wrecks(b):
		_radar.draw_rect(Rect2(_on_rim(_rad(w.pos)) - Vector2(2, 2), Vector2(4, 4)), Color(0.6, 0.65, 0.7, 0.8))
	for pod in b.pods:
		_radar.draw_circle(_on_rim(_rad(pod.pos)), 1.5, Color(1, 0.95, 0.7))
	for u in Game.space.alive(b):
		var mine: bool = u.side == Game.REPUBLIC
		var at := _on_rim(_rad(u.pos))
		var sz: float = clampf(2.6 + SC.stats(u.kind).size * 2.6, 2.6, 6.5)
		var col: Color = UITheme.GOLD if view._sel.has(u.id) else view.OURS if mine else UITheme.ACCENT
		# Yours point up, theirs down, so colour isn't all that tells them apart.
		var up := -1.0 if mine else 1.0
		_radar.draw_colored_polygon(PackedVector2Array([at + Vector2(0, sz * 1.2 * up), at + Vector2(sz, -sz * 0.8 * up), at + Vector2(-sz, -sz * 0.8 * up)]), col)
		if not mine and (u.get("flag", false) or u.get("objective", false)):
			_radar.draw_arc(at, sz + 4.0, 0, TAU, 20, UITheme.GOLD, 1.5, true)


func _radar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			or event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_look(_off_radar(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and view.mode == "battle":
		view._orders.send(_off_radar(event.position), event.shift_pressed, event.ctrl_pressed)


## The spot on the battle map under a spot on the radar.
func _off_radar(at: Vector2) -> Vector2:
	var d: Vector2 = (at - Vector2(RADAR, RADAR) * 0.5).limit_length(RADAR * 0.5) / (RADAR * 0.5) * RADAR_REACH
	return Vector2(RADAR_MID.x + d.x, RADAR_MID.y - d.y)


# ================================================================ the end of it

func result_open() -> bool:
	return _result.visible


## card: BattleReport.space(), made the moment the fight ended.
func show_result(card: Dictionary) -> void:
	if _result.visible:
		return
	close_popup()
	ring.track({})
	ring.set_abilities([])
	_hint.hide()
	_deck_pane.hide()
	# In his lessons Hunker's last word is what comes next.
	if card.won and view._tutorial_key != "" and view._tutorial_key == view.key and not Game.cast_dead("hunker"):
		card = card.merged({"say": tips.last_word(), "who": "hunker"}, true)
	tips.hide()
	_result.open(card, "Back to holotable", func(): view.close())
