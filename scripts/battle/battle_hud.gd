class_name BattleHud
extends Control
## The hologram HUD of a ground battle, in blue glass. Out on the field: what
## you're there to do (top left), your men (left), the action buttons with their
## keys (bottom), the round, fire support and End turn (bottom right). Pick an
## action and all of that makes room for one small leaning card with the odds
## (top left) and the droids you can hit in a row over an amber button that does
## it (bottom). The pause menu and the log have no button here: Esc and L.
## battle.gd owns the rules; this only shows them and passes clicks back.

## The action buttons, in key order: 1, 2, 3...
const ACTIONS := ["shoot", "overwatch", "interact", "util1", "util2", "util3", "util4", "util5", "util6"]
const SLOTS := ["util1", "util2", "util3", "util4", "util5", "util6"]       # what his class and his perks give him, a flare at night, an order if he leads
const UTIL_KEY := 4                              # the first of them
const EDGE := 28.0
const CARD := 168.0                              # the card with the odds: how wide, and how big the number is
const BIG := 46
const ACT := Vector2(92, 68)                     # an action button
const TURN := 152.0                              # the column on the right: how wide
const HINT := 400.0                              # a lesson's lines are no longer than this
const GOOD := UITheme.GREEN
const BAD := UITheme.ACCENT

var battle: Node                  # battle.gd (untyped: the two scripts know each other)
var _only_tags := false
var tags: UnitTags                # what floats over the units
var words: HitWords               # what happens to them, over their heads
var comms: DeckComms             # Vale on the comm, on your first boarding
var loud: ColdSpeaker            # General Renn on his loudspeakers, in Cold Store Nine
var helmets: ColdHelmets        # Commander Bulwark and his man, in the yard behind it
var talk: KillTalk                # what they say when they put a droid down
var squad: SquadPane

var _root: Control
# Top left: the job.
var _goal: PanelContainer
var _goal_text: Label
var _goal_more: RichTextLabel
# Top middle: a lesson, a warning.
var _hint: PanelContainer
var _hint_label: Label
var _warn: PanelContainer
var _warn_label: Label
# Top right: what just happened, and the whole record (L).
var _feed: VBoxContainer
var _log_pane: PanelContainer
var _log: RichTextLabel
# Bottom middle.
var _tip: PanelContainer
var _tip_title: Label
var _tip_text: Label
var _choices_pane: PanelContainer
var _choices: GridContainer
var _choice_says: MarginContainer      ## what each choice does, one over the other
var _chips: HFlowContainer
var _acts: HBoxContainer
var _bottom: VBoxContainer
var _act := {}                    # id -> {btn, icon, name, cap, left}
var _act_info := {}               # id -> {title, desc, why}: what pointing at it shows
var _hover := ""
var _go: Button                   # Fire / Set / Throw
var _go_text: Label
var _go_cap: Label
var _back: Button
var _act_row: HBoxContainer       # Back and that button
var _keys: Label
# The leaning pane.
var _pane: GlassPane
var _cap: Label
var _big: Label
var _desc: Label
var _rows: GridContainer
var _foot: HBoxContainer
# Bottom right (put away while something is lined up).
var _turn: VBoxContainer
var _round: Label
var _sky: Label
var _set: RidgeRadio             # the field radio on the ridge (RidgeFight)
var _strike: Button
var _auto: Button
var told := ""                 # what the lesson box says
var _leave: Button
var _leave_asked := false         # pressed once: it says what that costs
var _end: Button
var _place := ""
# What changed since the last refresh (each change plays its animation once).
var _pane_key := ""
var _target_key := ""
var _mode_key := ""
var _chips_sig := ""
var _chip_list: Array = []
var _glow_tw: Tween
var _glowing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = Control.new()
	UITheme.fill(_root)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	tags = UnitTags.new()
	tags.battle = battle
	_root.add_child(tags)
	# (Beside the root, not in it: they stay through a kill shot.)
	words = HitWords.new()
	words.battle = battle
	words.tags = tags
	add_child(words)
	move_child(words, 0)
	var names := PlaceTags.new()
	names.battle = battle
	names.tags = tags
	_root.add_child(names)
	talk = KillTalk.new()
	talk.battle = battle
	talk.tags = tags
	_root.add_child(talk)
	battle.droid_down.connect(talk.fell)
	_build_top()
	_build_squad()
	_build_pane()
	_build_bottom()
	_build_turn()
	talk.around = [_goal, squad, _hint, comms]


## The kill shot is the picture's: nothing over it.
func _process(_delta: float) -> void:
	if battle != null and battle.view != null:
		var aim: AimCam = battle.view.aim
		_root.visible = not aim.cinematic() or aim.watching()
		_root.modulate.a = aim.panes()
		if aim.watching() != _only_tags:
			# (A droid at its radio: only what it says stays.)
			_only_tags = aim.watching()
			for c: CanvasItem in _root.get_children():
				if c == tags:
					continue
				if _only_tags:
					c.set_meta("alpha", c.modulate.a)
					c.modulate.a = 0.0
				elif c.has_meta("alpha"):
					c.modulate.a = float(c.get_meta("alpha"))
	if _pane.visible:
		tags.from = Vector2(_pane.position.x + _pane.size.x, _pane.position.y + _pane.size.y * 0.34)
	else:
		tags.from = Vector2.ZERO


# ================================================================ building

func _box(parent: Control, pad := 12, edge := UITheme.LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.88), edge, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## A dark breath behind loose words, so they read over sand and snow too.
static func _smoke() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.07, 0.13, 0.62)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	return sb


func _build_top() -> void:
	_goal = _box(_root, 10)
	_goal.position = Vector2(EDGE, 20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	_goal.add_child(col)
	_goal_text = UITheme.title("", 17)
	col.add_child(_goal_text)
	_goal_more = RichTextLabel.new()
	_goal_more.bbcode_enabled = true
	_goal_more.fit_content = true
	_goal_more.scroll_active = false
	_goal_more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_more.custom_minimum_size.x = 192
	_goal_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_more.add_theme_font_size_override("normal_font_size", 13)
	_goal_more.add_theme_color_override("default_color", UITheme.MUTED)
	col.add_child(_goal_more)

	var mid := VBoxContainer.new()
	mid.anchor_left = 0.5
	mid.anchor_right = 0.5
	mid.offset_left = -270
	mid.offset_right = 270
	mid.offset_top = 20
	mid.add_theme_constant_override("separation", 8)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(mid)
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UITheme.speech_box(11, Color(UITheme.PANEL, 0.88)))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(_hint)
	_hint_label = UITheme.label("", 15, UITheme.TEXT, true)
	_hint_label.add_theme_constant_override("line_spacing", -2)
	_hint.add_child(_hint_label)
	_warn = PanelContainer.new()
	_warn.add_theme_stylebox_override("panel", UITheme.speech_box(9, Color(UITheme.PANEL, 0.88), UITheme.ACCENT))
	_warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(_warn)
	_warn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_warn_label = UITheme.label("", 16)
	_warn.add_child(_warn_label)
	comms = DeckComms.new()
	comms.battle = battle
	mid.add_child(comms)
	loud = ColdSpeaker.new()
	loud.battle = battle
	mid.add_child(loud)
	helmets = ColdHelmets.new()
	helmets.battle = battle
	mid.add_child(helmets)
	_hint.hide()
	_warn.hide()

	var right := VBoxContainer.new()
	right.anchor_left = 1
	right.anchor_right = 1
	right.offset_left = -EDGE - 300
	right.offset_right = -EDGE
	right.offset_top = 20
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(right)
	_log_pane = _box(right)
	_log_pane.mouse_filter = Control.MOUSE_FILTER_STOP
	var record := VBoxContainer.new()
	record.add_theme_constant_override("separation", 6)
	_log_pane.add_child(record)
	var top := HBoxContainer.new()
	record.add_child(top)
	var called := UITheme.title("Battle log", 17)
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(called)
	top.add_child(UITheme.key_button("L", "Close", func(): show_log(false)))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(276, 300)
	_log.add_theme_font_size_override("normal_font_size", 14)
	record.add_child(_log)
	_log_pane.hide()
	_feed = VBoxContainer.new()
	_feed.add_theme_constant_override("separation", 3)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_feed)


func _build_squad() -> void:
	squad = SquadPane.new()
	squad.picked.connect(func(u: Dictionary):
		if battle.player_turn and not battle.busy and int(u.hp) > 0:
			battle.select(u))
	_root.add_child(squad)


func _build_pane() -> void:
	_pane = GlassPane.new(0.05, false, 13)
	_pane.position = Vector2(EDGE, 20)
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_pane)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = CARD
	col.add_theme_constant_override("separation", 2)
	_pane.add_child(col)
	_cap = UITheme.label("", 15, UITheme.MUTED)
	_cap.clip_text = true
	_cap.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_cap)
	_big = UITheme.title("", BIG, UITheme.AMBER_TEXT)
	col.add_child(_big)
	_desc = UITheme.label("", 14, UITheme.TEXT, true)
	_desc.custom_minimum_size.x = CARD
	col.add_child(_desc)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.add_theme_constant_override("v_separation", 1)
	col.add_child(_rows)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.35)
	rule.custom_minimum_size.y = 1
	col.add_child(rule)
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 14)
	col.add_child(_foot)
	_pane.hide()


func _build_bottom() -> void:
	var stack := VBoxContainer.new()
	_bottom = stack
	stack.grow_horizontal = Control.GROW_DIRECTION_BOTH
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.anchor_left = 0.5
	stack.anchor_right = 0.5
	stack.anchor_top = 1
	stack.anchor_bottom = 1
	stack.offset_left = -360
	stack.offset_right = 360
	stack.offset_bottom = -10
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.add_theme_constant_override("separation", 8)
	_root.add_child(stack)
	# What the button under the mouse does.
	_tip = _box(stack)
	_tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tcol := VBoxContainer.new()
	tcol.add_theme_constant_override("separation", 1)
	_tip.add_child(tcol)
	_tip_title = UITheme.title("", 17)
	tcol.add_child(_tip_title)
	_tip_text = UITheme.label("", 15, UITheme.MUTED, true)
	_tip_text.custom_minimum_size.x = 400
	tcol.add_child(_tip_text)
	_tip.hide()
	# Interact's choices.
	_choices_pane = _box(stack)
	_choices_pane.mouse_filter = Control.MOUSE_FILTER_STOP
	_choices_pane.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ccol := VBoxContainer.new()
	ccol.add_theme_constant_override("separation", 7)
	_choices_pane.add_child(ccol)
	_choices = GridContainer.new()
	_choices.add_theme_constant_override("h_separation", 7)
	_choices.add_theme_constant_override("v_separation", 7)
	ccol.add_child(_choices)
	_choice_says = MarginContainer.new()
	ccol.add_child(_choice_says)
	var out := UITheme.key_button("Esc", "Back", func(): battle.cancel_mode())
	out.size_flags_horizontal = Control.SIZE_SHRINK_END
	ccol.add_child(out)
	_choices_pane.hide()
	# Who he can hit.
	_chips = HFlowContainer.new()
	_chips.alignment = FlowContainer.ALIGNMENT_CENTER
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.add_theme_constant_override("h_separation", 8)
	_chips.add_theme_constant_override("v_separation", 6)
	stack.add_child(_chips)
	_acts = HBoxContainer.new()
	_acts.alignment = BoxContainer.ALIGNMENT_CENTER
	_acts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_acts.add_theme_constant_override("separation", 12)
	stack.add_child(_acts)
	for i in ACTIONS.size():
		_acts.add_child(_action_button(String(ACTIONS[i]), str(i + 1)))
	_go = UITheme.call_to(UITheme.button("", _go_pressed))
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size = Vector2(150, 44)
	_go.tooltip_text = "Confirm: click target or Enter. Back: right-click or Esc."
	var grow := HBoxContainer.new()
	grow.alignment = BoxContainer.ALIGNMENT_CENTER
	grow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow.add_theme_constant_override("separation", 12)
	UITheme.fill(grow)
	_go.add_child(grow)
	_go_text = UITheme.title("", 18, UITheme.AMBER_TEXT)
	grow.add_child(_go_text)
	var cap := UITheme.key_cap("1")
	_go_cap = cap.get_child(0)
	grow.add_child(cap)
	_keys = UITheme.label("", 14, UITheme.MUTED)
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_keys.add_theme_stylebox_override("normal", _smoke())
	stack.add_child(_keys)
	_act_row = HBoxContainer.new()
	_act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_act_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_act_row.add_theme_constant_override("separation", 8)
	stack.add_child(_act_row)
	_back = UITheme.key_button("Esc", "Back", func(): battle.cancel_mode())
	_act_row.add_child(_back)
	_act_row.add_child(_go)


## Icon, name, and the key in the corner.
func _action_button(id: String, key: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = ACT
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): _pressed(id))
	b.mouse_entered.connect(func():
		_hover = id
		refresh())
	b.mouse_exited.connect(func():
		if _hover == id:
			_hover = ""
			refresh())
	var icon := AbilityIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(28, 6)
	icon.size = Vector2(36, 36)
	b.add_child(icon)
	var nm := UITheme.label("", 15)
	nm.add_theme_font_override("font", UITheme.font(600))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.position = Vector2(2, 42)
	nm.size = Vector2(ACT.x - 4.0, 22)
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var cap := UITheme.key_cap(key, Color("d8f3ff"), 13)
	cap.position = Vector2(-5, -8)
	b.add_child(cap)
	# How many he has left, or the turns until it's ready again.
	var left := UITheme.label("", 14, UITheme.MUTED)
	left.add_theme_font_override("font", UITheme.font(600))
	left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	left.position = Vector2(ACT.x - 47.0, 2)
	left.size = Vector2(41, 20)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(left)
	_act[id] = {"btn": b, "icon": icon, "name": nm, "cap": cap, "left": left}
	return b


func _build_turn() -> void:
	var col := VBoxContainer.new()
	_turn = col
	col.anchor_left = 1
	col.anchor_right = 1
	col.anchor_top = 1
	col.anchor_bottom = 1
	col.offset_left = -EDGE - TURN
	col.offset_right = -EDGE
	col.offset_bottom = -26
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(col)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _smoke())
	plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(plate)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(words)
	_round = UITheme.title("", 16)
	_sky = UITheme.label("", 13, UITheme.MUTED)
	for l in [_round, _sky]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		words.add_child(l)
	_set = RidgeRadio.new(battle)
	_set.hide()
	col.add_child(_set)
	_strike = UITheme.icon_button("battle/strike", "Fire support", func(): battle._on_strike())
	_strike.custom_minimum_size.y = 38
	_strike.tooltip_text = "Orbital strike\nDamage: %d (edge %d)\nArea: 3x3, hits allies\nDestroys cover\nUses: 1 per round" % [battle.STRIKE_CENTRE, battle.STRIKE_EDGE]
	col.add_child(_strike)
	_leave = UITheme.icon_button("left", "Fall back", _fall_back)
	_leave.mouse_exited.connect(func():
		_leave_asked = false
		_leave.text = "Fall back")
	col.add_child(_leave)
	_auto = UITheme.button("Auto-resolve", func():
		if not battle.busy:
			battle.auto_resolve())
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.tooltip_text = "Finish the battle automatically"
	col.add_child(_auto)
	_end = UITheme.call_to(UITheme.button("End turn", func():
		if battle.player_turn and not battle.busy:
			battle._enemy_turn()))
	_end.focus_mode = Control.FOCUS_NONE
	_end.custom_minimum_size.y = 46
	_end.add_theme_font_size_override("font_size", 18)
	col.add_child(_end)


# ================================================================ what battle.gd tells it

## A new fight: where it is.
func begin(place: String) -> void:
	_place = place.trim_suffix("!")
	_pane_key = ""
	_chips_sig = ""
	show_log(false)
	words.clear()
	talk.clear()
	for c in _feed.get_children():
		c.queue_free()


func place() -> String:
	return _place


## For the auto-resolve button: who would be killed if he went down.
func _risk() -> String:
	if Downed.medic(battle):
		return ""
	var who: Array = battle.alive(Game.REPUBLIC).filter(func(u): return battle._bleeds(u) and Downed.kills(u.t, false, u.get("fell", false))).map(func(u): return String(u.t.name))
	return "" if who.is_empty() else "\nMedic: None\nKilled If Down: " + ", ".join(who)


## A lesson in the box at the top ("" = none).
func lesson(text: String) -> void:
	told = text
	_hint.visible = text != ""
	# (as wide as its longest line, up to a point)
	var f := _hint_label.get_theme_font("font")
	_hint_label.custom_minimum_size.x = minf(HINT, f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 4.0)
	Speech.caption(_hint_label, text)


## Something happened: a line top right for a few seconds, and in the log.
func say(line: String, all: Array) -> void:
	_log.text = "\n".join(all)
	if _log_pane.visible or not is_inside_tree():
		return
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", 14)
	l.add_theme_font_size_override("bold_font_size", 14)
	l.add_theme_stylebox_override("normal", _smoke())
	l.text = "[right]%s[/right]" % line
	_feed.add_child(l)
	while _feed.get_child_count() > 4:
		var old := _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func show_log(on: bool) -> void:
	if _log.text == "":
		_log.text = "No shots yet."
	_log_pane.visible = on
	_feed.visible = not on


func log_up() -> bool:
	return _log_pane.visible


# ================================================================ clicks

func _pressed(id: String) -> void:
	if battle.mode == id or _armed() == id:
		battle.cancel_mode()
		return
	match id:
		"shoot":
			battle.begin_shoot()
		"overwatch":
			battle.begin_overwatch()
		"interact":
			battle.begin_interact()
		_:
			battle.begin_util(SLOTS.find(id))


func _go_pressed() -> void:
	match String(battle.mode):
		"shoot":
			battle.fire()
		"overwatch":
			battle.begin_overwatch()   # a second press sets the cone
		"util":
			match _util_kind(battle.selected):
				"zone", "line", "tile":
					if battle.util_cell_ok(battle.selected, battle.hover_cell):
						battle._do(battle.use_util(battle.selected, battle.hover_cell))
				"cone":
					if battle.perks.cone_ok(battle.selected, String(battle.selected.util), battle.ow_angle):
						battle._do(battle.use_util(battle.selected, battle.ow_angle))
				"all":
					battle._do(battle.use_util(battle.selected))
				_:
					battle.fire()
		_:
			battle.cancel_mode()


static func _util_kind(u: Dictionary) -> String:
	return String(Abilities.info(String(u.get("util", ""))).get("target", ""))


## The button of the ability he is aiming, or "".
func _armed() -> String:
	if battle.mode != "util" or battle.selected.is_empty():
		return ""
	var i: int = battle.perks.abils(battle.selected).find(String(battle.selected.util))
	return SLOTS[i] if i >= 0 and i < SLOTS.size() else ""


# ================================================================ refresh

func refresh() -> void:
	if battle == null or _pane == null or battle.view == null:
		return
	var u: Dictionary = battle.selected
	var mine: bool = battle.player_turn
	var act: bool = mine and not battle.busy and not u.is_empty() and battle.can_act(u)
	var mode := String(battle.mode) if act else "move"
	var aimed := mode in ["shoot", "overwatch", "util"]
	_fill_goal()
	_fill_turn(act)
	var men: Array = battle.units.filter(func(w): return w.side == Game.REPUBLIC and not w.get("holding", false))      # (nobody you can't give orders to)
	squad.position = Vector2(EDGE, _goal.position.y + _goal.size.y + 20.0)
	squad.refresh(men, u, _man_status, battle.chain.boss, Downed.medic(battle))
	squad.visible = not aimed
	tags.work_out(act)
	_acts.visible = not aimed and mine and not u.is_empty()
	_goal.visible = not aimed
	_act_row.visible = aimed
	_turn.visible = not aimed
	_choices_pane.visible = mode == "interact" and _choices.get_child_count() > 0
	_tip.hide()
	if act or (mine and not u.is_empty()):
		_fill_actions(u, act)
	if aimed:
		_fill_pane(u, mode)
	else:
		_pane.hide()
		_pane_key = ""
	_fill_chips(u, mode)
	_keys.text = _key_help(mode, mine, u)
	_keys.visible = _keys.text != ""
	_animate(mode)


## The line of keys over Back and Fire: what the mouse does while you aim at the
## ground. Moving and Tab are taught in the lesson box, on the first turn ever.
func _key_help(mode: String, mine: bool, u: Dictionary) -> String:
	if not mine:
		return ""
	match mode:
		"shoot":
			return ""
		"overwatch":
			return "Aim the cone, click to confirm"
		"util":
			return {"zone": "Click the tile", "line": "Click the tile", "tile": "Click the tile", "cone": "Aim the cone, click to confirm",
				"all": ""}.get(_util_kind(u), "")
		"interact":
			return ""
	if battle.aiming:
		return "Click the target area"
	var out := PackedStringArray()
	if not battle.deck.is_empty() and not battle.leader.is_empty() and int(battle.leader.hp) > 0:
		out.append("F: find their leader")
	return "    ".join(out)


func _man_status(u: Dictionary) -> String:
	if int(u.hp) <= 0:
		var d: Dictionary = u.get("down", {})
		if d.is_empty():
			return "Out"
		if String(d.out) == "dead":
			return "Killed"
		if String(d.out) == "wounded":
			return "Wounded"
		if String(d.out) == "lifted":
			return "Evacuated"
		return "Stable" if d.stable else ("Bleeding, last turn" if int(d.turns) <= 1 else "Bleeding, %d turns" % int(d.turns))
	var st := String(battle._status_text(u)).trim_prefix(" · ")
	if st == "" and u.get("low", false):
		return "Staying down"
	return st.left(1).to_upper() + st.substr(1)


## The box at the top left: the mission's name, its steps with a tick box each,
## then "Label: value" lines. "Remaining hostiles" is there until the fight is
## over: a number with intel, else "Unknown".
func _fill_goal() -> void:
	var g := goals()
	_goal_text.text = String(g.title)
	_goal_more.clear()
	write_goals(_goal_more, g, 13)
	_goal.reset_size()
	# A warning over everything else.
	var bad := ""
	if battle.aiming:
		bad = "Orbital strike: pick a target. Area: 3x3, hits allies."
	elif battle.incoming.x >= 0 and battle.player_turn:
		bad = "Enemy strike: red zone, end of this turn"
	elif String(g.warn) != "":
		bad = String(g.warn)
	_warn.visible = bad != ""
	_warn_label.text = bad


## What the box says: {title, steps: [{text, done, now, of}], stats, warn}.
func goals() -> Dictionary:
	var title := "Boarding action" if not battle.deck.is_empty() else ("Repel boarders" if not battle.boarding.is_empty() else "Capture outpost")
	var steps: Array = []
	var stats: Array = []
	# A fight with a mission of its own says what to do and how far along it is:
	# {title, lines: [{text, done, now, of}], stats, rounds_left (-1: no limit), warn}
	var job: Dictionary = battle.goal_state() if battle.has_method("goal_state") else {}
	if not job.is_empty():
		title = String(job.title)
		steps = job.lines
		if int(job.rounds_left) >= 0:
			stats.append("[color=#%s]Rounds left: %d[/color]" % [UITheme.GOLD.to_html(false), maxi(1, int(job.rounds_left))])
		stats.append_array(job.get("stats", []))
	else:
		steps = [{"text": "Neutralise all hostiles", "done": battle.fighters(Game.CIS).is_empty()}]
		steps.append_array(battle.compound_steps() if battle.deck.is_empty() else battle.prize_steps())
		stats = battle._compound_lines() if battle.deck.is_empty() else battle._prize_lines()
	if not battle._ending:
		stats.push_front("Remaining hostiles: %s" % (str(battle.fighters(Game.CIS).size()) if battle.foes_known() else "Unknown"))
	if battle.air.line() != "":
		stats.append(battle.air.line())
	return {"title": title, "steps": steps, "stats": stats, "warn": String(job.get("warn", ""))}


static func write_goals(into: RichTextLabel, g: Dictionary, box: int) -> void:
	for l in g.steps:
		var tint: Color = UITheme.GREEN if l.done else (BAD if l.get("lost", false) else (UITheme.MUTED if l.get("extra", false) else UITheme.TEXT))
		var count := ": %d/%d" % [int(l.now), int(l.of)] if int(l.get("of", 0)) > 1 and not l.done else ""
		into.add_image(UITheme.line_tex("done" if l.done else "todo"), box, box, tint, INLINE_ALIGNMENT_CENTER)
		into.append_text(" [color=#%s]%s%s[/color]\n" % [tint.to_html(false), l.text, count])
	into.append_text("\n".join(g.stats))


## Off the field. Leaving somebody in a cell loses the mission: asked twice.
func _fall_back() -> void:
	if battle.mission != null and battle.mission.can_leave() and not _leave_asked:
		_leave_asked = true
		_leave.text = String(battle.mission.leave_words()[1])
		return
	battle._on_withdraw()


func _fill_turn(_act_now: bool) -> void:
	var free: bool = battle.player_turn and not battle.busy
	_set.fill()
	_round.text = "Round %d" % battle.round_no if battle.player_turn else "Droid turn"
	var orbit: Dictionary = battle.orbit
	var state := String(orbit.get("state", "none"))
	var shut: bool = state == "ours" and orbit.get("shield", false) and battle.strikes <= 0
	match state:
		"ours":
			_sky.text = "Orbit: ours" if not shut else "Orbit: ours (planetary shield up)"
			_sky.add_theme_color_override("font_color", UITheme.LINE)
		"theirs":
			_sky.text = "Orbit: enemy. Strikes left: %d" % (battle.foe_strikes + (1 if battle.incoming.x >= 0 else 0))
			_sky.add_theme_color_override("font_color", BAD)
		"contested":
			_sky.text = "Orbit: contested"
			_sky.add_theme_color_override("font_color", UITheme.GOLD)
	_sky.visible = state in ["ours", "theirs", "contested"]
	_strike.visible = battle.strikes > 0
	_strike.disabled = not free or battle.strike_used and not battle.aiming
	_strike.text = "Cancel strike" if battle.aiming else ("Fire support  %d" % battle.strikes if not battle.strike_used else "Next round  %d" % battle.strikes)
	var stay: bool = battle.mission != null and battle.mission.can_leave()      # (only the prisoner is left to get out)
	_leave.visible = stay or not battle.deck.is_empty() and not ColdFight.on(battle)
	_leave_asked = _leave_asked and stay and free
	var words: Array = battle.mission.leave_words() if stay else ["Fall back", "", "Leave the ship. Squad and captives get out. Ship: lost."]
	_leave.text = String(words[1 if _leave_asked else 0])
	_leave.tooltip_text = String(words[2])
	_leave.disabled = not free
	_auto.disabled = battle.busy or battle.by_hand() or VetLanding.by_hand(battle)
	_auto.tooltip_text = "Not on your first boarding" if battle.by_hand() else ("Not in this fight" if VetLanding.by_hand(battle) else "Finish the battle automatically" + _risk())
	_end.disabled = not free


func _fill_actions(u: Dictionary, act: bool) -> void:
	var shots: Array = battle.shootable(u) if act else []
	_set_act("shoot", "shoot", "Shoot", act and not shots.is_empty(),
		_weapon(u, ""), "Shows hit chance. Cost: full turn.",
		"No target in range" if act else "Actions left: 0")
	var ow_ok: bool = act and battle.can_overwatch(u)
	var cone: Dictionary = battle.cone_for(u, 0.0)
	_set_act("overwatch", "overwatch", "Overwatch", ow_ok, "Overwatch",
		"Target: first droid that moves in the cone. Cone: %d°. Cost: full turn." % roundi(rad_to_deg(float(cone.get("half", 0.7))) * 2.0),
		"Actions left: 0")
	var opts: Array = battle.interactions(u) if act else []
	_set_act("interact", _reach_icon(opts), "Interact", act and not opts.is_empty(), "Interact",
		("In range: " + ", ".join(opts.map(func(o): return String(o.label))) + ".") if not opts.is_empty() else "",
		"Nothing in reach. Works on: doors, terminals, lockers, downed clones." if act else "Actions left: 0")
	_glow(_act.interact.btn, opts.any(func(o): return o.ok))
	var ids: Array = battle.perks.abils(u)
	# (An officer in a class with two buttons, at night, has nine: closer
	# together, and to the left, clear of End turn.)
	var n_all := ACTIONS.size() - SLOTS.size() + mini(ids.size(), SLOTS.size())
	var gap := 12 if n_all < 8 else 5
	_acts.add_theme_constant_override("separation", gap)
	var aside := minf(0.0, size.x * 0.5 - EDGE - TURN - 12.0 - (n_all * ACT.x + (n_all - 1) * gap) * 0.5)
	_bottom.offset_left = -360.0 + aside
	_bottom.offset_right = 360.0 + aside
	for i in SLOTS.size():
		var slot: String = SLOTS[i]
		(_act[slot].btn as Button).visible = i < ids.size()
		if i >= ids.size():
			_act_info.erase(slot)
			continue
		var info := Abilities.info(ids[i])
		var st: Dictionary = battle.util_state(u, ids[i])
		_set_act(slot, String(info.icon), String(info.get("short", info.name)), act and st.ok, String(info.name), String(info.desc), String(st.why))
		var n: int = battle.perks.left(u, ids[i])
		var wait: int = battle.perks.wait(u, ids[i])
		(_act[slot].left as Label).text = "in %d" % wait if wait > 0 else ("" if n < 0 else "x%d" % n)
	if _hover != "" and _act_info.has(_hover) and battle.mode == "move" and _acts.visible:
		var h: Dictionary = _act_info[_hover]
		_tip_title.text = h.title
		_tip_text.text = h.desc if h.why == "" else (h.why if h.desc == "" else "%s\n%s" % [h.desc, h.why])
		_tip.show()


## What he can reach: the door, the locker, the man down. A hand when there's
## nothing, or more than one kind of thing.
func _reach_icon(opts: Array) -> String:
	var out := ""
	for o in opts:
		var pic: String = {"door": "door", "term": "terminal", "down": "patch", "poi": "crate"}.get(o.kind, "interact")
		if o.act == "loot":
			pic = "crate"
		elif o.act in ["console", "drain", "records", "track", "helm"]:
			pic = "terminal"
		elif o.act in ["plant", "breach", "charge"]:
			pic = "charge"
		elif o.act == "sticky":
			pic = "sticky"
		if out != "" and out != pic:
			return "interact"
		out = pic
	return out if out != "" else "interact"


func _set_act(id: String, icon: String, short: String, enabled: bool, title: String, desc: String, why: String) -> void:
	var a: Dictionary = _act[id]
	var on: bool = battle.mode == id or _armed() == id
	(a.btn as Button).disabled = not enabled
	(a.icon as AbilityIcon).set_look(icon, 1 if on else (0 if enabled else 2))
	(a.name as Label).text = short
	(a.name as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if on else (UITheme.TEXT if enabled else Color(UITheme.MUTED, 0.6)))
	(a.cap as Control).modulate.a = 1.0 if enabled else 0.45
	UITheme.call_to(a.btn, on)
	_act_info[id] = {"title": title, "desc": desc, "why": "" if enabled else why}


# ================================================================ the leaning pane

func _weapon(u: Dictionary, wpn: String) -> String:
	if wpn != "":
		return String(Abilities.info(wpn).name)
	if u.get("turret", false):
		return "Tank cannons" if u.get("tank", false) else "Gun turret"
	return {"sniper": "Sniper rifle", "pistol": "Pistol", "dc15a": "DC-15A", "twin": "Two DC-17s", "z6": "Z-6"}.get(String(u.get("weapon", "rifle")), "DC-15S")


static func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else ("-%d" % absi(n))


## cap over the big number, words under it, rows of [text, value, colour],
## and up to three [value, word] along the bottom.
func _show(cap: String, big: String, words: String, rows: Array, foot: Array, go: String, ok: bool, key: String) -> void:
	_pane.show()
	_cap.text = cap
	_big.text = big
	_big.add_theme_font_size_override("font_size", BIG if big.length() <= 4 else 30)
	_desc.text = words
	_desc.visible = words != ""
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for r in rows:
		var a := UITheme.label(String(r[0]), 14)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_rows.add_child(a)
		var b := UITheme.label(String(r[1]), 14, r[2])
		b.add_theme_font_override("font", UITheme.font(600))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(b)
	_rows.visible = not rows.is_empty()
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	for f in foot:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var v := UITheme.title(String(f[0]), 17)
		h.add_child(v)
		var w := UITheme.label(String(f[1]), 13, UITheme.MUTED)
		w.size_flags_vertical = Control.SIZE_SHRINK_END
		h.add_child(w)
		_foot.add_child(h)
	_pane.reset_size()
	_go_text.text = go
	_go_cap.text = key
	_go.disabled = not ok or battle.busy


func _fill_pane(u: Dictionary, mode: String) -> void:
	match mode:
		"shoot":
			_pane_shot(u, battle.target, "", "1")
		"overwatch":
			var c: Dictionary = battle.cone_for(u, battle.ow_angle)
			_show("Overwatch", "%d°" % roundi(rad_to_deg(float(c.half)) * 2.0), "Target: first droid that moves in the cone", [],
				[["%d" % roundi(float(c.range)), "tiles"], [_signed(int(battle.REACTION_AIM)), "aim"]], "Confirm", true, "2")
		"util":
			_pane_util(u)


func _pane_shot(u: Dictionary, t: Dictionary, wpn: String, key: String) -> void:
	if t.is_empty():
		_show(_weapon(u, wpn), "-", "No target in range", [], [], "Fire", false, key)
		return
	var info: Dictionary = battle.shot_info(u, t, Vector2i(-99, -99), false, wpn)
	var where := ""
	if info.ok and info.flanked:
		where = ", flanked" if battle._has_cover_near(t.cell) else ", in the open"
	var rows := []
	for p in info.aim:
		var n := int(p[1])
		if String(p[0]) == "Aim":
			rows.append(["Aim", str(n), UITheme.TEXT])
		else:
			rows.append([String(p[0]), _signed(n), GOOD if n > 0 else (BAD if n < 0 else UITheme.MUTED)])
	if DroidKinds.shielded(t) and info.ok:
		var near := maxi(absi(u.cell.x - t.cell.x), absi(u.cell.y - t.cell.y)) <= 1
		rows.append(["Inside shield", "", GOOD] if near else ["Shield absorbs", "%d damage" % int(t.bubble), BAD])
	var base: int = (int(battle.perks.ability(u, "pistol").dmg) if wpn == "pistol" else int(u.get("dmg", 3))) + (battle.perks.more_damage(u, t, int(info.cover)) if info.ok else 0)
	if info.ok:
		var other: Dictionary = battle.perks.second_target(u, t, false, wpn)
		if not other.is_empty():
			rows.append(["Second: %s" % other.t.name, "%d%%" % int(battle.shot_info(u, other, Vector2i(-99, -99), false, "second").hit), GOOD])
		var mate: Dictionary = battle.perks.fires_along(u, t)
		if not mate.is_empty() and wpn != "stun":
			rows.append(["%s fires too" % mate.t.name, "%d%%" % int(battle.shot_info(mate, t, Vector2i(-99, -99), true).hit), GOOD])
	var foot := [["%d-%d" % [base, base + 1], "damage"]]
	match wpn:
		"stun":
			foot = [["1" if battle.perks.stun_turns(u) == 1 else "2", "turn stunned" if battle.perks.stun_turns(u) == 1 else "turns stunned"]]
		"double":
			foot = [["2 x %d-%d" % [base, base + 1], "damage"]]
		"headshot":
			base += int(Abilities.info(wpn).more) + int(battle.CRIT_DMG)
			foot = [["%d-%d" % [base, base + 1], "damage"]]
	if info.ok:
		foot.append(["%d%%" % int(info.crit), "crit"])
	var go := "Stun" if wpn == "stun" else String(Abilities.info(wpn).get("go", "Fire"))
	var who := String(t.t.name) + where
	if wpn in ["double", "headshot"]:
		who = "%s, %s" % [Abilities.info(wpn).name, who]
	_show(who, "%d%%" % int(info.hit) if info.ok else "-", "" if info.ok else String(info.why), rows, foot, go, info.ok, key)
	_foot.tooltip_text = "On a crit: +%d damage" % int(battle.CRIT_DMG)
	for p in info.crits:
		_foot.tooltip_text += "\n%s %s" % [p[0], _signed(int(p[1]))]


## The rest: what it does, in one number and one line, and who it reaches.
func _pane_util(u: Dictionary) -> void:
	var uid := String(u.get("util", ""))
	var perks: BattlePerks = battle.perks
	var a := perks.ability(u, uid)
	var t: Dictionary = battle.target
	var key := str(UTIL_KEY + maxi(0, perks.abils(u).find(uid)))
	if uid in ["pistol", "stun", "double", "headshot"]:
		_pane_shot(u, t, uid, key)
		return
	var n := perks.left(u, uid)
	var foot := [] if n < 0 else [[str(n), "left"]]
	if int(a.get("cool", 0)) > 0:
		foot.append([str(int(a.cool)), "turns between uses"])
	var name_of := String(a.name)
	var go := String(a.get("go", {"zone": "Throw", "line": "Call strike"}.get(a.target, "Use")))
	var dmg := int(a.get("dmg", 0))
	match String(a.get("target", "")):
		"zone", "line", "tile":
			var cell: Vector2i = battle.hover_cell
			var ok: bool = battle.util_cell_ok(u, cell)
			var foes := 0
			var ours := 0
			for c in (battle.util_cells(u, cell) if ok else []):
				var w: Dictionary = battle.unit_at(c)
				if not w.is_empty() and int(w.hp) > 0:
					foes += 1 if w.side == Game.CIS else 0
					ours += 1 if w.side == Game.REPUBLIC else 0
			var droids := ["Droids in area", str(foes), UITheme.GOLD if foes > 0 else UITheme.MUTED]
			var men := ["Clones in area", str(ours), BAD if ours > 0 else UITheme.MUTED]
			var helped := ["Clones in area", str(ours), GOOD if ours > 0 else UITheme.MUTED]
			var rows := []
			var big := str(dmg)
			var words := ""
			match uid:
				"strafe":
					words = "damage, line of %d tiles" % (7 if perks.has(u, "pil_long") else 5)
					rows = [droids, men]
				"popper":
					big = str(foes)
					words = "%s next turn. Clones: no effect." % ("droid skips its" if foes == 1 else "droids skip their")
				"bacta":
					big = "+%d" % int(a.heal)
					words = "health, everyone in the area"
					rows = [helped]
				"flare":
					big = "No cover"
					words = "Droids in the light, 1 turn"
					rows = [droids]
				"torch":
					big = "Light"
					words = "5x5, 2 turns. Units inside: easier to spot and hit."
					rows = [droids, men]
				"smoke":
					big = str(BattlePerks.SMOKE)
					words = "aim against anyone inside, 2 turns"
					rows = [helped]
				"dart":
					big = "+%d" % int(battle.MARK_AIM)
					words = "aim and crit vs marked droids, 1 turn"
					rows = [droids]
				"supply":
					big = "+%d" % int(a.heal)
					words = "health and 1 of each item, adjacent clones"
				"mine":
					words = "damage, first droid within 1 tile. Stops it."
				_:
					words = "damage (edge %d). Destroys cover." % int(a.edge)
					if ok and battle.trench != null and battle.trench.has(cell) and uid != "firemission":
						words = "damage, inside the trench only"
					elif uid in ["rocket", "rps6"] and battle.in_bounds(cell) and not battle.flies_into(u.cell, cell):
						words = "Not into a trench from here: only along it or from its edge."
					if perks.has(u, "ord_safe"):
						men = ["Clones in area", "safe" if ours > 0 else "0", GOOD if ours > 0 else UITheme.MUTED]
					rows = [droids, men]
			if a.has("range") and float(a.range) < 30.0:
				rows.append(["Range", "%d tiles" % int(a.range), UITheme.TEXT])
			_show(name_of, big, words, rows, foot, go, ok, key)
		"cone" when uid == "sweep":
			var list: Array = perks.swept(u, battle.ow_angle)
			var rows := []
			for f in list.slice(0, 5):
				var h := int(battle.shot_info(u, f, Vector2i(-99, -99), false, "sweep").hit)
				rows.append([String(f.t.name), "%d%%" % h, GOOD if h >= 60 else UITheme.TEXT])
			_show(name_of, str(list.size()), "Droids in the cone" if list.size() != 1 else "Droid in the cone", rows, foot, go, not list.is_empty(), key)
		"cone":
			var c: Dictionary = perks.cone_of(u, uid, battle.ow_angle)
			_show(name_of, "%d°" % roundi(rad_to_deg(float(c.half)) * 2.0), "Shots: up to %d, at droids moving in the cone" % int(c.shots), [],
				[["%d" % roundi(float(c.range)), "tiles"], [_signed(perks.reaction_aim(u, uid)), "aim"]], go, true, key)
		"all":
			var list: Array = battle.util_targets(u)
			var rows := []
			for f in list.slice(0, 5):
				if uid == "fan":
					rows.append([String(f.t.name), "%d%%" % int(battle.shot_info(u, f, Vector2i(-99, -99), false, "fan").hit), UITheme.TEXT])
				elif uid == "probe":
					rows.append([String(f.t.name), "%d tiles off" % roundi(Vector2(f.cell).distance_to(Vector2(u.cell))), UITheme.TEXT])
				elif uid == "blackout":
					rows.append([String(f.t.name), "" if (f.get("ow", {}) as Dictionary).is_empty() else "on overwatch", GOOD])
				else:
					rows.append([String(f.t.name), "", UITheme.TEXT])
			if list.size() > 5:
				rows.append(["and %d more" % (list.size() - 5), "", UITheme.MUTED])
			var big := str(list.size())
			var words: String = {"fan": "shot%s, %d damage each." % ["" if list.size() == 1 else "s", dmg],
				"probe": "droid%s marked: +%d aim and crit, 1 turn" % ["" if list.size() == 1 else "s", int(battle.MARK_AIM)],
				"blackout": "%s overwatch and 1 action next turn" % ("enemy loses its" if list.size() == 1 else "enemies lose their"),
				"fallin": "clone%s: +1 move this turn" % ("" if list.size() == 1 else "s"),
				"order_charge": "%s +1 move and +%d aim this turn" % ["man gets" if list.size() == 1 else "men get", BattleCommand.CHARGE_AIM],
				"order_dig": "%s: enemies get %d aim, 1 turn" % ["man digs in" if list.size() == 1 else "men dig in", BattleCommand.DUG_IN],
				"order_kit": "%s +1 of each item" % ("man gets" if list.size() == 1 else "men each get"),
				"order_watch": "%s on overwatch at end of turn, even after firing" % ("man goes" if list.size() == 1 else "men go")}.get(uid, String(a.desc))
			if uid == "order_up":
				var fallen: Array = battle.chain.fallen()
				big = str(fallen.size()) if not fallen.is_empty() else "+%d" % BattleCommand.PATCH
				words = "Back on %s feet: %d health. Others: +%d." % ["his" if fallen.size() == 1 else "their", int(a.heal), BattleCommand.PATCH] if not fallen.is_empty() \
					else "health for the wounded. No one is down yet."
				rows = fallen.slice(0, 4).map(func(m): return [String(m.t.name), "down", BAD])
			elif uid.begins_with("order_"):
				rows = []      # (everybody: no need to name them)
			_show(name_of, big, words, rows, foot, go, not list.is_empty(), key)
		_:
			var got := not t.is_empty()
			var cap := "%s on %s" % [String(a.get("short", name_of)), t.t.name] if got else name_of
			var rows := []
			if got and t.side == Game.CIS:
				rows = [["Target health", "%d of %d" % [int(t.hp), int(t.max_hp)], UITheme.TEXT]]
			var big := str(dmg)
			var words := ""
			var turns := "1 turn" if perks.stun_turns(u) == 1 else "2 turns"
			match uid:
				"medkit", "patch":
					big = "+%d" % (int(a.heal) + (3 if int(u.get("stims", 0)) > 0 else 0))
					words = "health"
					go = "Heal"
					if got:
						rows = [["Health", "%d of %d" % [int(t.hp), int(t.max_hp)], BAD if int(t.hp) * 5 <= int(t.max_hp) * 3 else GOOD]]
						if perks.has(u, "medic_adrenaline"):
							rows.append(["Adrenaline", "+1 action", GOOD])
				"mark":
					big = "+%d" % int(battle.MARK_AIM)
					words = "aim and crit for the squad, 1 turn"
					go = "Mark"
				"rally", "order_move":
					big = "+1"
					words = "action, this turn"
					if uid == "rally":
						go = "Rally"
					if got:
						rows = [["Actions left", str(int(t.get("ap", 0))), UITheme.GOLD]]
				"suppress":
					big = str(BattlePerks.PIN)
					words = "aim for the target, 1 turn. Shot at if it moves."
				"baton":
					words = "damage, skips %s. Always hits." % turns
				"blade":
					words = "damage, always hits. Kill: +1 action."
				"bash":
					words = "damage, pushed %d tiles. Double on impact." % int(a.push)
				"cable":
					big = str(perks._drag_path(t, u.cell, int(a.pull)).size()) if got else str(int(a.pull))
					words = "tiles closer, out of cover"
				"sticky":
					words = "damage at end of turn. Adjacent: %d." % int(a.edge)
					if got and battle.trench != null and battle.trench.has(t.cell):
						words = "damage at end of turn, all in this trench within 1 tile"
				"antiarmour":
					words = "damage, ignores shields. Adjacent: %d." % int(a.edge)
				"slice":
					var foe: Dictionary = perks._nearest_to(t) if got else {}
					big = "%d%%" % int(battle.shot_info(t, foe, Vector2i(-99, -99), false, "slice").hit) if not foe.is_empty() else "-"
					words = "to hit %s. Effect: skips %s." % [foe.t.name, turns] if not foe.is_empty() else ""
				"again":
					big = "All"
					words = "abilities ready again"
					if got:
						rows = [["Ready again", str(perks.spent(t).size()), UITheme.GOLD]]
				"reserves":
					big = "+%d" % int(a.men)
					words = "clones at the landing zone. They act next turn."
				"revive":
					big = "+%d" % int(a.heal)
					words = "health, back in the fight"
				"dustoff":
					big = "Safe"
					words = "Evacuated, no wound"
				_:
					words = String(a.desc)
			_show(cap, big if got else "-", words if got else "No one in range", rows, foot, go, got, key)


# ================================================================ interact's choices

## Several things in reach (or a terminal's choices). Built once when it
## opens: a refresh must not rebuild buttons under the mouse. What each choice
## does lies one over the other below them, only one of them to be seen, so the
## box is as tall as the longest from the start. If it grew and shrank with the
## words, the buttons would move, another one would come under the mouse, and the
## two would flicker in turns.
func open_menu(opts: Array, ap: int) -> void:
	close_menu()
	_choices.columns = 2 if opts.size() > 2 else 1
	for o in opts:
		var b := UITheme.button("%s   %s" % [o.label, "◆".repeat(int(o.cost))], func(): battle.do_interact(o))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(300, 38)
		b.disabled = not o.ok or ap < int(o.cost)
		var says := String(o.desc) if o.ok else String(o.why)
		b.tooltip_text = "" if o.ok else says
		var words := UITheme.label(says, 15, UITheme.MUTED, true)
		words.custom_minimum_size.x = 300 * _choices.columns
		words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_choice_says.add_child(words)
		b.mouse_entered.connect(_say_choice.bind(_choices.get_child_count()))
		_choices.add_child(b)
		b.modulate.a = 0.0
		var tw := b.create_tween()
		tw.tween_interval(0.04 * (_choices.get_child_count() - 1))
		tw.tween_property(b, "modulate:a", 1.0, 0.12)
	_say_choice(0)


func _say_choice(i: int) -> void:
	for k in _choice_says.get_child_count():
		(_choice_says.get_child(k) as Label).modulate.a = 1.0 if k == i else 0.0


func close_menu() -> void:
	for box in [_choices, _choice_says]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_choices_pane.hide()


# ================================================================ the row of targets

func _fill_chips(u: Dictionary, mode: String) -> void:
	var list: Array = []
	if mode == "shoot":
		list = battle.shootable(u)
	elif mode == "util" and _util_kind(u) in ["ally", "near", "enemy", "down"]:
		list = battle.util_targets(u)
	_chips.visible = not list.is_empty()
	var words := []
	for f in list:
		if tags.odds.has(f.t.uid):
			words.append(tags.odds[f.t.uid])
		else:
			words.append(String(f.t.name))
	var sig := mode + str(words)
	if sig != _chips_sig:
		_chips_sig = sig
		_chip_list = list
		for c in _chips.get_children():
			_chips.remove_child(c)
			c.queue_free()
		for i in list.size():
			var f: Dictionary = list[i]
			var b := UITheme.icon_button("droid" if f.side != u.side else "helmet", String(words[i]), func():
				battle.target = f
				battle._refresh_ui(), 20)
			b.custom_minimum_size = Vector2(76, 34)
			b.tooltip_text = String(f.t.name)
			_chips.add_child(b)
		if list.size() > 1:
			_chips.add_child(UITheme.key_cap("Tab", Color("d8f3ff"), 13))
	for i in _chip_list.size() if _chips.get_child_count() > 0 else 0:
		UITheme.call_to(_chips.get_child(i), is_same(_chip_list[i], battle.target))


# ================================================================ animations

## Plays what changed since the last refresh, once: the pane sliding in, the
## picked button springing, the big number punching in on a new target.
func _animate(mode: String) -> void:
	if mode != _mode_key:
		_mode_key = mode
		var btn := _armed() if mode == "util" else mode
		if _act.has(btn) and _acts.visible:
			_bounce(_act[btn].btn, 0.88)
		if _act_row.visible:
			_bounce(_go, 0.8)
	var key := mode if _pane.visible else ""
	if key != _pane_key:
		_pane_key = key
		if key != "":
			_pane.modulate.a = 0.0
			var tw := _pane.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(_pane, "modulate:a", 1.0, 0.18)
			tw.tween_property(_pane, "position:x", EDGE, 0.22).from(EDGE - 24.0)
	var t: Dictionary = battle.target
	var tk := str(t.t.get("uid", "")) if not t.is_empty() else ""
	if tk != _target_key:
		_target_key = tk
		if tk != "" and _pane.visible:
			_big.pivot_offset = Vector2(0, _big.size.y * 0.5)
			var tw2 := _big.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw2.tween_property(_big, "scale", Vector2.ONE, 0.2).from(Vector2(1.25, 1.25))
			tw2.tween_property(_big, "modulate", Color.WHITE, 0.3).from(Color(1.6, 1.5, 1.2))


func _bounce(c: Control, start: float) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.24).from(Vector2(start, start))


## Interact pulses while something is in reach.
func _glow(btn: Button, on: bool) -> void:
	if on == _glowing:
		return
	_glowing = on
	if _glow_tw and _glow_tw.is_valid():
		_glow_tw.kill()
	btn.modulate = Color.WHITE
	if on:
		_glow_tw = btn.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_glow_tw.tween_property(btn, "modulate", Color(1.4, 1.3, 1.05), 0.55)
		_glow_tw.tween_property(btn, "modulate", Color.WHITE, 0.55)
# ================================================================ icons

## The action icons (assets/ui/glass/battle, drawn by tools/battle_icons.py):
## white lines with a faint fill, tinted here. Pale when he can do it, amber
## when it's picked, grey when he can't.
class AbilityIcon extends Control:
	var id := ""
	var state := 0                       # 0 ready, 1 picked, 2 can't be used
	static var _tex := {}

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	static func tex(icon_id: String) -> Texture2D:
		if not _tex.has(icon_id):
			var path := "res://assets/ui/glass/battle/%s.svg" % icon_id
			_tex[icon_id] = load(path) if icon_id != "" and ResourceLoader.exists(path) else null
		return _tex[icon_id]

	func set_look(icon_id: String, st: int) -> void:
		if icon_id == id and st == state:
			return
		id = icon_id
		state = st
		queue_redraw()

	func _draw() -> void:
		var t := tex(id)
		if t == null:
			return
		var side := minf(size.x, size.y)
		var col: Color = [Color("dff4ff"), UITheme.GOLD, Color(UITheme.MUTED, 0.5)][state]
		draw_texture_rect(t, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), false, col)
