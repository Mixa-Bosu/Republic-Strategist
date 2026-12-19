class_name BattleHud
extends Control
## The XCOM-style HUD of a ground battle (Casper, Dec 18): a slim bar along
## the bottom (the selected clone's tag and his numbered ability icons:
## 1 Shoot, 2 Overwatch, 3 Interact, 4 his class utility) and, when an action
## is picked, a slightly bigger box sitting on top of the bar: the action's
## name between chevrons, what it does, HIT / DAMAGE / CRIT, and every
## modifier in the side panels. Pointing at an icon previews it in the same
## box. Casper: "its a smaller bar that goes across and when you select an
## action itll bring up a slightly bigger box ... connected to the smaller bar"
## (his reference: XCOM 2's shot HUD).
## v0.42.2 (Casper): "more chunky and fit in with the UI we currently have",
## animations each time an option is picked, the bar at about half its
## original height and the box about 20% smaller: the game's chamfered
## frames and buttons, the box pops up out of the bar, icons bounce, the
## numbers flash when the target changes, Interact's choices slide in.
## battle.gd owns the rules; this only shows them and passes clicks back.

var battle: Node                  # battle.gd (untyped: the two scripts know each other)

# The bar.
var _bar_c: CenterContainer
var _bar: PanelContainer
var _tag_name: Label
var _tag_sub: Label
var _tag_hp: Label
var _tag_ap: Label
var _buttons := {}                # id -> {btn, icon, key, uses}
var _btn_info := {}               # id -> {title, desc, why}: what the hover preview shows
var _hover_id := ""
# The box above it.
var _box_c: CenterContainer
var _box: PanelContainer
var _left: VBoxContainer
var _left_grid: GridContainer
var _right: VBoxContainer
var _right_grid: GridContainer
var _title: Label
var _desc: Label
var _stats: HBoxContainer
var _stat := {}                   # "l" / "m" / "r" -> {cap, val}
var _confirm: Button
var _prev: Button
var _next: Button
var _choices: GridContainer       # Interact's options
var _menu_opts: Array = []
var _menu_ap := 0
var _choice_desc := ""            # what the option under the mouse does
var _chips_c: CenterContainer
var _chips: HFlowContainer
var _chips_sig := ""
var _chip_list: Array = []          # the droids (or clones) the chips stand for, in order
var _chip_on := -1                   # which chip is lit
var _note: Label                  # one outlined line above it all (the droids' turn)
var _tag: VBoxContainer
# What changed since the last refresh (each change plays its animation once).
var _box_key := ""
var _mode_key := ""
var _target_key := ""
var _sel_key := ""
var _box_tw: Tween
var _glow_tw: Tween
var _glowing := false

const ICON := Vector2(42, 42)   # the bar: ~half the height of v0.42's
const SIDE_W := 120             # the box: ~20% smaller than v0.42.1's
const CENTER_W := 240
const KEYS := {"shoot": "1", "overwatch": "2", "interact": "3", "util": "4"}
const HIT_COL := Color("e4e9f0")
const DMG_COL := Color("ffb347")
const BAD := Color("ff8a6a")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


# ================================================================ building

func _build() -> void:
	# Everything is centred in the space left of the side panel, stacked up
	# from the bottom edge: the note, the target chips, the box, the bar.
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.anchor_right = 1
	area.anchor_bottom = 1
	area.offset_left = 14
	area.offset_right = -344
	area.offset_bottom = -10
	add_child(area)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.anchor_top = 1
	stack.anchor_right = 1
	stack.anchor_bottom = 1
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.add_theme_constant_override("separation", 0)
	area.add_child(stack)

	var note_c := CenterContainer.new()
	note_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(note_c)
	_note = UITheme.label("", 15, UITheme.TEXT)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_note.add_theme_constant_override("outline_size", 6)
	note_c.add_child(_note)

	_chips_c = CenterContainer.new()
	_chips_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_chips_c)
	var chips_pad := MarginContainer.new()
	chips_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_pad.add_theme_constant_override("margin_bottom", 5)
	_chips_c.add_child(chips_pad)
	# A flow the width of the box: with six droids in sight the chips wrap to a
	# second row instead of running off the screen.
	_chips = HFlowContainer.new()
	_chips.alignment = FlowContainer.ALIGNMENT_CENTER
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips.custom_minimum_size = Vector2(SIDE_W * 2 + CENTER_W + 60, 0)
	_chips.add_theme_constant_override("h_separation", 4)
	_chips.add_theme_constant_override("v_separation", 3)
	chips_pad.add_child(_chips)

	_box_c = CenterContainer.new()
	_box_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_box_c)
	_build_box()

	_bar_c = CenterContainer.new()
	_bar_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_bar_c)
	_build_bar()


func _build_bar() -> void:
	_bar = PanelContainer.new()
	var st := UITheme.frame(Color(UITheme.PANEL, 0.93), UITheme.LINE, 5)
	st.content_margin_left = 8
	st.content_margin_right = 6
	st.content_margin_top = 3
	st.content_margin_bottom = 4
	_bar.add_theme_stylebox_override("panel", st)
	_bar_c.add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_bar.add_child(row)
	# The selected clone, in two short lines.
	_tag = VBoxContainer.new()
	_tag.add_theme_constant_override("separation", -2)
	_tag.custom_minimum_size = Vector2(136, 0)
	_tag.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_tag)
	var top := HBoxContainer.new()
	_tag.add_child(top)
	_tag_name = UITheme.label("", 15, UITheme.TEXT)
	_tag_name.add_theme_font_override("font", UITheme.font(600))
	_tag_name.clip_text = true
	_tag_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_tag_name)
	_tag_ap = UITheme.label("", 13, UITheme.GOLD)
	top.add_child(_tag_ap)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 6)
	_tag.add_child(low)
	_tag_sub = UITheme.label("", 10, UITheme.MUTED)
	_tag_sub.clip_text = true
	_tag_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(_tag_sub)
	_tag_hp = UITheme.label("", 10, Color("7dff9a"))
	low.add_child(_tag_hp)
	var sep := VSeparator.new()
	sep.add_theme_stylebox_override("separator", _line_style())
	row.add_child(sep)
	for id in ["shoot", "overwatch", "interact", "util"]:
		row.add_child(_ability_button(id))


func _line_style() -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = Color(UITheme.LINE, 0.4)
	l.vertical = true
	l.thickness = 1
	return l


func _ability_button(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = ICON
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	# The game's own chunky button (navy plate, blue frame, a lip along the
	# bottom, orange glow under the mouse) with the padding taken out.
	b.add_theme_stylebox_override("normal", _slim(UITheme.btn_box(0)))
	b.add_theme_stylebox_override("hover", _slim(UITheme.hot_box(Color(UITheme.ORANGE, 0.12), 0)))
	b.add_theme_stylebox_override("pressed", _slim(UITheme.hot_box(Color(UITheme.ORANGE, 0.25), 0)))
	b.pressed.connect(func(): _pressed(id))
	b.mouse_entered.connect(func():
		_hover_id = id
		refresh())
	b.mouse_exited.connect(func():
		if _hover_id == id:
			_hover_id = ""
			refresh())
	var icon := AbilityIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 6
	icon.offset_right = -6
	icon.offset_top = 6
	icon.offset_bottom = -5
	b.add_child(icon)
	# The key in the corner, like XCOM's numbers.
	var key := UITheme.label(KEYS[id], 9, UITheme.MUTED)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.position = Vector2(5, 1)
	b.add_child(key)
	var uses := UITheme.label("", 9, UITheme.GOLD)
	uses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uses.position = Vector2(27, 1)
	b.add_child(uses)
	_buttons[id] = {"btn": b, "icon": icon, "key": key, "uses": uses}
	return b


## A theme box with no padding (the icon fills the button).
func _slim(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.set_content_margin_all(0)
	return sb


func _build_box() -> void:
	_box = PanelContainer.new()
	var bs := UITheme.frame(Color(UITheme.PANEL, 0.95), UITheme.ORANGE, 8)
	bs.shadow_color = Color(UITheme.ORANGE, 0.16)
	bs.content_margin_top = 5
	bs.content_margin_bottom = 6
	_box.add_theme_stylebox_override("panel", bs)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box_c.add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_box.add_child(row)
	# Left: what went into the odds.
	_left = VBoxContainer.new()
	_left.custom_minimum_size = Vector2(SIDE_W, 0)
	row.add_child(_left)
	_left_grid = _grid()
	_left.add_child(_left_grid)
	var s1 := VSeparator.new()
	s1.add_theme_stylebox_override("separator", _line_style())
	row.add_child(s1)
	# Centre: the action.
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 2)
	mid.custom_minimum_size = Vector2(CENTER_W, 0)
	row.add_child(mid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	mid.add_child(head)
	_prev = _small_btn("◀", func(): battle.next_target(-1), "Previous target (Shift+Tab)")
	head.add_child(_prev)
	_title = UITheme.label("", 15, UITheme.GOLD)
	_title.add_theme_font_override("font", UITheme.font(600))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	head.add_child(_title)
	_next = _small_btn("▶", func(): battle.next_target(1), "Next target (Tab)")
	head.add_child(_next)
	_desc = UITheme.label("", 11, UITheme.MUTED, true)
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc.custom_minimum_size = Vector2(CENTER_W, 0)
	mid.add_child(_desc)
	_stats = HBoxContainer.new()
	_stats.add_theme_constant_override("separation", 6)
	mid.add_child(_stats)
	for k in ["l", "m", "r"]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats.add_child(v)
		var cap := UITheme.label("", 9, UITheme.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(cap)
		var val := UITheme.label("", 18, HIT_COL)
		val.add_theme_font_override("font", UITheme.font(600))
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(val)
		_stat[k] = {"cap": cap, "val": val}
	# The confirm button sits at the end of the numbers (XCOM's ">|").
	_confirm = UITheme.button("FIRE", func(): _confirm_pressed())
	_confirm.focus_mode = Control.FOCUS_NONE
	_confirm.custom_minimum_size = Vector2(62, 26)
	_confirm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_confirm.add_theme_font_size_override("font_size", 13)
	_confirm.add_theme_stylebox_override("normal", _pad(UITheme.hot_box(Color(UITheme.ORANGE, 0.16)), 6, 2))
	_confirm.add_theme_stylebox_override("hover", _pad(UITheme.hot_box(Color(UITheme.ORANGE, 0.32)), 6, 2))
	_confirm.add_theme_stylebox_override("pressed", _pad(UITheme.hot_box(Color(UITheme.ORANGE, 0.45)), 6, 2))
	_confirm.add_theme_stylebox_override("disabled", _pad(UITheme.btn_box(), 6, 2))
	_confirm.tooltip_text = "Or click the target again / press Enter. Right-click or Esc cancels."
	_stats.add_child(_confirm)
	_choices = GridContainer.new()
	_choices.add_theme_constant_override("h_separation", 4)
	_choices.add_theme_constant_override("v_separation", 4)
	mid.add_child(_choices)
	var s2 := VSeparator.new()
	s2.add_theme_stylebox_override("separator", _line_style())
	row.add_child(s2)
	# Right: damage and crit.
	_right = VBoxContainer.new()
	_right.custom_minimum_size = Vector2(SIDE_W, 0)
	row.add_child(_right)
	_right_grid = _grid()
	_right.add_child(_right_grid)
	_box_c.visible = false


func _pad(sb: StyleBoxFlat, x: int, y: int) -> StyleBoxFlat:
	sb.content_margin_left = x
	sb.content_margin_right = x
	sb.content_margin_top = y
	sb.content_margin_bottom = y
	return sb


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 0)
	return g


func _small_btn(text: String, f: Callable, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", UITheme.GOLD)
	b.custom_minimum_size = Vector2(24, 22)
	b.pressed.connect(f)
	return b


func _pressed(id: String) -> void:
	match id:
		"shoot":
			if battle.mode == "shoot":
				battle.cancel_mode()
			else:
				battle.begin_shoot()
		"overwatch":
			battle.begin_overwatch()
		"interact":
			if battle.mode == "interact":
				battle.cancel_mode()
			else:
				battle.begin_interact()
		"util":
			if battle.mode == "util":
				battle.cancel_mode()
			else:
				battle.begin_util()


func _confirm_pressed() -> void:
	match String(battle.mode):
		"shoot":
			battle.fire()
		"overwatch":
			battle.begin_overwatch()   # a second press sets the cone
		"util":
			var kind := String(Abilities.info(String(battle.selected.get("util", ""))).get("target", ""))
			if kind in ["zone", "line"]:
				if battle.util_cell_ok(battle.selected, battle.hover_cell):
					battle._do(battle.use_util(battle.selected, battle.hover_cell))
			else:
				battle.fire()
		_:
			battle.cancel_mode()


# ================================================================ refresh

func refresh() -> void:
	if battle == null or _bar == null:
		return
	var u: Dictionary = battle.selected
	var act: bool = battle.player_turn and not battle.busy and not u.is_empty() and int(u.get("ap", 0)) > 0 and int(u.get("hp", 0)) > 0
	visible = battle.visible
	_note.text = "" if battle.player_turn else "The droids are moving…"
	_bar_c.visible = not u.is_empty() and battle.player_turn
	if u.is_empty() or not battle.player_turn:
		_box_c.visible = false
		_chips_c.visible = false
		return
	_fill_tag(u)
	# The four icons.
	var shots: Array = battle.shootable(u) if act else []
	var melee: bool = u.get("melee", false)
	_set_btn("shoot", "shoot" if not melee else "force", act and not shots.is_empty(), battle.mode == "shoot", "",
		_weapon_title(u, ""), "Line up a shot on a droid: the box shows the odds and why. Click him again or FIRE. Ends his turn.",
		"" if act and not shots.is_empty() else ("No droid in range and in sight." if act else "No actions left."))
	var ow_ok: bool = act and battle.can_overwatch(u)
	var cone: Dictionary = battle.cone_for(u, 0.0)
	_set_btn("overwatch", "overwatch", ow_ok, battle.mode == "overwatch", "", "Overwatch",
		"Sets a %d° cone: the first droid that moves inside it draws a shot (-15 aim, no crits). Ends his turn." % roundi(rad_to_deg(float(cone.get("half", 0.7))) * 2.0),
		"" if ow_ok else ("A blade can't watch a cone." if melee else "No actions left."))
	var opts: Array = battle.interactions(u) if act else []
	var any_ok := opts.any(func(o): return o.ok)
	var in_reach := []
	for o in opts:
		in_reach.append(String(o.label))
	_set_btn("interact", "interact", act and not opts.is_empty(), battle.mode == "interact", "", "Interact",
		("In reach: " + ", ".join(in_reach) + ".") if not opts.is_empty() else "Doors, terminals, lockers and prisoners: stand next to one.",
		"" if not opts.is_empty() else ("Nothing in reach." if act else "No actions left."), any_ok)
	var uid := String(u.get("util", ""))
	if uid == "":
		_set_btn("util", "", false, false, "", "No utility", "This one carries nothing extra.", "")
	else:
		var info := Abilities.info(uid)
		var st: Dictionary = battle.util_state(u)
		var n := int(u.get("uses", -1))
		_set_btn("util", String(info.icon), act and st.ok, battle.mode == "util", "" if n < 0 else "×%d" % n,
			String(info.name), String(info.desc), "" if st.ok else String(st.why))
	_fill_box(u)
	_fill_chips(u, shots)
	_animate(u)


func _fill_tag(u: Dictionary) -> void:
	var r: Dictionary = Game.rank_info(String(u.t.rank))
	_tag_name.text = String(u.t.name)
	var cls: String = "Gun turret" if u.get("turret", false) else (Classes.info(Classes.of(u.t)).name if not u.t.get("droid", false) else "")
	_tag_sub.text = "%s%s%s" % [r.n, " · " if cls != "" else "", cls]
	var pips := ""
	for i in int(u.max_hp):
		pips += "▮" if i < int(u.hp) else "▯"
	var st := String(battle._status_text(u)).trim_prefix(" · ")
	_tag_hp.text = pips + ("   " + st.to_upper() if st != "" else "")
	_tag_hp.add_theme_color_override("font_color", Color("7dff9a") if float(u.hp) / float(maxi(1, u.max_hp)) > 0.5 else DMG_COL)
	_tag_ap.text = "◆".repeat(int(u.ap)) + "◇".repeat(maxi(0, 2 - int(u.ap)))
	_tag_ap.tooltip_text = "Actions left"


func _set_btn(id: String, icon: String, enabled: bool, active: bool, uses: String, title: String, desc: String, why: String, glow := false) -> void:
	var b: Dictionary = _buttons[id]
	var btn: Button = b.btn
	btn.disabled = not enabled
	b.uses.text = uses
	var ic: AbilityIcon = b.icon
	ic.id = icon
	ic.col = UITheme.GOLD if active else (UITheme.TEXT if enabled else UITheme.MUTED.darkened(0.35))
	ic.queue_redraw()
	(b.key as Label).add_theme_color_override("font_color", UITheme.GOLD if active else UITheme.MUTED)
	if active:
		btn.add_theme_stylebox_override("normal", _slim(UITheme.hot_box(Color(UITheme.GOLD, 0.22), 0)))
	elif glow and enabled:
		# Casper: Interact lights up when there's something in reach (and
		# pulses, see _glow).
		var g := _slim(UITheme.btn_box(0))
		g.border_color = UITheme.ORANGE
		g.bg_color = Color(0.16, 0.08, 0.02, 0.9)
		btn.add_theme_stylebox_override("normal", g)
	else:
		btn.add_theme_stylebox_override("normal", _slim(UITheme.btn_box(0)))
	if id == "interact":
		_glow(btn, glow and enabled and not active)
	_btn_info[id] = {"title": title, "desc": desc, "why": why, "key": KEYS[id]}


# ================================================================ the box

func _fill_box(u: Dictionary) -> void:
	var mode := String(battle.mode)
	_choices.visible = mode == "interact"
	match mode:
		"shoot":
			_box_shot(u, battle.target, "")
		"util":
			_box_util(u)
		"overwatch":
			_box_overwatch(u)
		"interact":
			_box_interact()
		"strike":
			_box_simple("Fire support", "Pick the centre of the 3x3 on the field: their bolts land on all nine tiles. Right-click cancels.", "")
		_:
			if _hover_id != "" and _btn_info.has(_hover_id):
				var h: Dictionary = _btn_info[_hover_id]
				_box_simple(String(h.title), String(h.desc), String(h.why), "[%s]" % h.key)
			else:
				_box_c.visible = false


## Shared: shows the box with only a title and a line (previews, fire support).
func _box_simple(title: String, desc: String, why: String, key := "") -> void:
	_box_c.visible = true
	_side(false)
	_title.text = _chev(title) + ("  " + key if key != "" else "")
	_desc.text = desc if why == "" else desc + "\n" + why
	_desc.add_theme_color_override("font_color", UITheme.MUTED if why == "" else BAD.lerp(UITheme.MUTED, 0.4))
	_stats.visible = false
	_confirm.visible = false
	_prev.visible = false
	_next.visible = false


func _chev(t: String) -> String:
	return "»  %s  «" % t.to_upper()


func _side(on: bool) -> void:
	_left.visible = on
	_right.visible = on
	for c in _box.get_child(0).get_children():
		if c is VSeparator:
			c.visible = on


func _set_stat(k: String, cap: String, val: String, col := HIT_COL, size := 18) -> void:
	var s: Dictionary = _stat[k]
	(s.cap as Label).text = cap
	var v: Label = s.val
	v.text = val
	v.add_theme_color_override("font_color", col)
	v.add_theme_font_size_override("font_size", size)


## A side panel's rows: [text, value, colour, header?].
func _rows(g: GridContainer, rows: Array) -> void:
	for c in g.get_children():
		g.remove_child(c)
		c.queue_free()
	for r in rows:
		var head: bool = r.size() > 3 and r[3]
		var a := UITheme.label(String(r[0]).to_upper() if head else String(r[0]), 11 if head else 10, UITheme.GOLD if head else UITheme.TEXT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.clip_text = true
		a.custom_minimum_size = Vector2(SIDE_W - 38, 0)
		g.add_child(a)
		var b := UITheme.label(String(r[1]), 11 if head else 10, r[2] if r[2] is Color else UITheme.TEXT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(b)


func _weapon_title(u: Dictionary, wpn: String) -> String:
	if wpn == "pistol":
		return "Fire sidearm"
	if wpn == "stun":
		return "Stun shot"
	if u.get("turret", false):
		return "Fire turret"
	match String(u.get("weapon", "rifle")):
		"sniper":
			return "Fire sniper rifle"
		"blade":
			return "Lightsaber strike"
		"pistol":
			return "Fire pistol"
	return "Fire DC-15S"


func _signed(n: int) -> String:
	return ("+%d" % n) if n >= 0 else ("−%d" % absi(n))


## Shoot (and the aimed sidearm / stun shot): HIT, DAMAGE, CRIT, and why.
func _box_shot(u: Dictionary, t: Dictionary, wpn: String) -> void:
	if t.is_empty():
		_box_simple(_weapon_title(u, wpn), "No droid in range and in sight.", "")
		return
	var info: Dictionary = battle.shot_info(u, t, Vector2i(-99, -99), false, wpn)
	_box_c.visible = true
	_side(true)
	_stats.visible = true
	_prev.visible = true
	_next.visible = true
	_confirm.visible = true
	_confirm.disabled = battle.busy or not info.ok
	_confirm.text = "STRIKE" if String(u.get("weapon", "")) == "blade" and wpn == "" else ("STUN" if wpn == "stun" else "FIRE")
	_title.text = _chev(_weapon_title(u, wpn))
	var flank := ""
	if info.flanked:
		flank = "  ◆ FLANKED" if battle._has_cover_near(t.cell) else "  ◆ IN THE OPEN"
	_desc.text = "%s%s" % [String(t.t.name), flank]
	_desc.add_theme_color_override("font_color", UITheme.MUTED)
	var base := int(Abilities.info("pistol").dmg) if wpn == "pistol" else int(u.get("dmg", 3))
	var dmg := "%d–%d" % [base, base + 1] if wpn != "stun" else "STUN"
	_set_stat("l", "HIT", "%d%%" % int(info.hit) if info.ok else "—")
	_set_stat("m", "DAMAGE", dmg, DMG_COL, 16)
	_set_stat("r", "CRIT", "%d%%" % int(info.crit) if info.ok else "—")
	if not info.ok:
		_desc.text = "%s: %s" % [String(t.t.name), String(info.why)]
	var left := [["Hit", "%d%%" % int(info.hit), HIT_COL, true]]
	for p in info.aim:
		var n := int(p[1])
		if String(p[0]) == "Aim":
			left.append(["Aim", str(n), UITheme.TEXT])
		else:
			left.append([String(p[0]), _signed(n), Color("7dff9a") if n > 0 else (BAD if n < 0 else UITheme.MUTED)])
	_rows(_left_grid, left)
	var right := [["Damage", dmg, DMG_COL, true]]
	if wpn == "stun":
		right.append(["Skips its next turn", "", UITheme.TEXT])
	else:
		right.append(["Weapon", "%d–%d" % [base, base + 1], UITheme.TEXT])
		right.append(["On a crit", "+%d" % int(battle.CRIT_DMG), DMG_COL])
	right.append(["Crit", "%d%%" % int(info.crit), HIT_COL, true])
	for p in info.crits:
		right.append([String(p[0]), _signed(int(p[1])), Color("ff9a5a")])
	if info.crits.is_empty():
		right.append(["(cover protects him)", "", UITheme.MUTED])
	_rows(_right_grid, right)


func _box_overwatch(u: Dictionary) -> void:
	var c: Dictionary = battle.cone_for(u, battle.ow_angle)
	_box_c.visible = true
	_side(false)
	_stats.visible = true
	_prev.visible = false
	_next.visible = false
	_confirm.visible = true
	_confirm.disabled = battle.busy
	_confirm.text = "SET"
	_title.text = _chev("Overwatch")
	_desc.text = "Point the cone and click. The first droid to move inside it draws a shot."
	_desc.add_theme_color_override("font_color", UITheme.MUTED)
	_set_stat("l", "CONE", "%d°" % roundi(rad_to_deg(float(c.half)) * 2.0))
	_set_stat("m", "RANGE", "%d tiles" % roundi(float(c.range)), DMG_COL, 16)
	_set_stat("r", "AIM", _signed(int(battle.REACTION_AIM)))


func _box_util(u: Dictionary) -> void:
	var uid := String(u.get("util", ""))
	var a := Abilities.info(uid)
	var t: Dictionary = battle.target
	match uid:
		"pistol", "stun":
			_box_shot(u, t, uid)
			_title.text = _chev(String(a.name))
			return
	_box_c.visible = true
	_side(false)
	_stats.visible = true
	_prev.visible = false
	_next.visible = false
	_confirm.visible = true
	_confirm.disabled = battle.busy
	_title.text = _chev(String(a.name))
	_desc.add_theme_color_override("font_color", UITheme.MUTED)
	var n := int(u.get("uses", -1))
	var uses := "∞" if n < 0 else str(n)
	match String(a.get("target", "")):
		"zone":
			var ok: bool = battle.util_cell_ok(u, battle.hover_cell)
			var hit := 0
			if ok:
				for c in battle.util_cells(u, battle.hover_cell):
					var w: Dictionary = battle.unit_at(c)
					if not w.is_empty() and w.hp > 0:
						hit += 1
			_desc.text = ("%d caught in the 3x3 blast (your own men too)" % hit) if ok else "Click a tile up to %d away: a 3x3 blast that wrecks cover." % int(a.range)
			_set_stat("l", "DAMAGE", str(int(a.dmg)), DMG_COL)
			_set_stat("m", "EDGE", str(int(a.edge)), DMG_COL, 16)
			_set_stat("r", "LEFT", uses)
			_confirm.text = "THROW"
			_confirm.disabled = battle.busy or not ok
		"line":
			var ok2: bool = battle.util_cell_ok(u, battle.hover_cell)
			_desc.text = "Click the row for the gunship's run: 5 tiles, everyone on it."
			_set_stat("l", "DAMAGE", str(int(a.dmg)), DMG_COL)
			_set_stat("m", "LENGTH", "5 tiles", DMG_COL, 16)
			_set_stat("r", "LEFT", uses)
			_confirm.text = "CALL IT"
			_confirm.disabled = battle.busy or not ok2
		_:
			_prev.visible = true
			_next.visible = true
			var who := String(t.t.name) if not t.is_empty() else "no one in reach"
			_desc.text = "On %s" % who
			_confirm.disabled = battle.busy or t.is_empty()
			match uid:
				"medkit":
					_set_stat("l", "HEAL", "+%d" % int(a.heal), Color("7dff9a"))
					_set_stat("m", "HIS HP", "%d/%d" % [int(t.hp), int(t.max_hp)] if not t.is_empty() else "—", DMG_COL, 16)
					_set_stat("r", "LEFT", uses)
					_confirm.text = "HEAL"
				"mark":
					_set_stat("l", "AIM", "+%d" % int(battle.MARK_AIM), Color("7dff9a"))
					_set_stat("m", "CRIT", "+%d" % int(battle.MARK_AIM), DMG_COL, 16)
					_set_stat("r", "UNTIL", "next turn", HIT_COL, 13)
					_confirm.text = "MARK"
				"rally":
					_set_stat("l", "ACTIONS", "+1", Color("7dff9a"))
					_set_stat("m", "HIS", "◆".repeat(int(t.get("ap", 0))) if not t.is_empty() else "—", UITheme.GOLD, 16)
					_set_stat("r", "LEFT", uses)
					_confirm.text = "RALLY"
				"force":
					_set_stat("l", "HIT", "100%")
					_set_stat("m", "DAMAGE", str(int(a.dmg)), DMG_COL, 16)
					_set_stat("r", "STUN", "1 turn", HIT_COL, 13)
					_confirm.text = "PUSH"
				_:
					_set_stat("l", "", "")
					_set_stat("m", "", "")
					_set_stat("r", "", "")
					_confirm.text = "USE"


func _box_interact() -> void:
	_box_c.visible = true
	_side(false)
	_stats.visible = false
	_prev.visible = false
	_next.visible = false
	_confirm.visible = false
	_title.text = _chev("Interact")
	_desc.text = _choice_desc if _choice_desc != "" else "Point at a choice to see what it does. ◆ = one action."
	_desc.add_theme_color_override("font_color", UITheme.MUTED)


# ================================================================ interact menu

## Several things in reach (or a terminal's choices): they go in the box.
## Built once when it opens (a refresh must not rebuild buttons under the mouse).
func open_menu(opts: Array, ap: int) -> void:
	_menu_opts = opts
	_menu_ap = ap
	_choice_desc = ""
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	_choices.columns = 2 if opts.size() > 2 else 1
	# Two to a row, wide enough for "Turn the turret on the droids ◆◆" (the
	# side panels are hidden in this mode, so the box stays small).
	var w := 196 if _choices.columns == 2 else CENTER_W
	for o in opts:
		var cost := "◆".repeat(int(o.cost))
		var b := Button.new()
		b.text = "%s  %s" % [o.label, cost]
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 11)
		b.custom_minimum_size = Vector2(w, 24)
		b.add_theme_stylebox_override("normal", _pad(UITheme.btn_box(), 8, 2))
		b.add_theme_stylebox_override("hover", _pad(UITheme.hot_box(), 8, 2))
		b.add_theme_stylebox_override("pressed", _pad(UITheme.hot_box(Color(UITheme.ORANGE, 0.3)), 8, 2))
		b.add_theme_stylebox_override("disabled", _pad(UITheme.btn_box(), 8, 2))
		b.disabled = not o.ok or ap < int(o.cost)
		b.tooltip_text = String(o.label)
		var says := String(o.desc) if o.ok else String(o.why)
		b.pressed.connect(func(): battle.do_interact(o))
		b.mouse_entered.connect(func():
			_choice_desc = says
			_desc.text = says)
		_choices.add_child(b)
		# Each choice drops in a beat after the one before.
		b.modulate.a = 0.0
		var k := _choices.get_child_count() - 1
		var tw := b.create_tween()
		tw.tween_interval(0.06 + 0.045 * k)
		tw.tween_callback(func(): b.pivot_offset = b.size * 0.5)
		tw.set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# from(): a container resets its children's scale when it lays them out,
		# so a tween that reads the start value would run from 1 to 1.
		tw.chain().tween_property(b, "scale", Vector2.ONE, 0.16).from(Vector2(0.86, 0.86))
		tw.tween_property(b, "modulate:a", 1.0, 0.12).from(0.0)


func close_menu() -> void:
	_menu_opts = []
	_choice_desc = ""
	if _choices:
		_choices.visible = false


# ================================================================ animations

## Plays what changed since the last refresh, once: the box popping up out of
## the bar (or swapping to another action), the picked icon bouncing, the
## numbers flashing on a new target, the tag when another clone is picked.
func _animate(u: Dictionary) -> void:
	var mode := String(battle.mode)
	var sel := str(u.t.get("uid", "")) if not u.is_empty() else ""
	if sel != _sel_key:
		_sel_key = sel
		_tag.modulate.a = 0.0
		var tw := _tag.create_tween()
		tw.tween_property(_tag, "modulate:a", 1.0, 0.18).from(0.0)
		_bounce(_tag_name, 1.15)
	if mode != _mode_key:
		var was := _mode_key
		_mode_key = mode
		var id: String = {"shoot": "shoot", "overwatch": "overwatch", "interact": "interact", "util": "util"}.get(mode, "")
		if id != "":
			_bounce(_buttons[id].btn, 0.8)
		elif was in ["shoot", "overwatch", "interact", "util"]:
			_bounce(_buttons[was].btn, 1.1)
	var key := "" if not _box_c.visible else mode + "|" + _title.text
	if key != _box_key:
		var opened := _box_key == "" and key != ""
		_box_key = key
		if key != "":
			_pop_box(not opened and mode == "move")
	var t: Dictionary = battle.target
	var tk := str(t.t.get("uid", "")) if not t.is_empty() else ""
	if tk != _target_key:
		_target_key = tk
		if tk != "" and _stats.visible:
			_flash_stats()


## The box grows up out of the bar (a hover preview only fades in).
func _pop_box(soft: bool) -> void:
	if _box_tw and _box_tw.is_valid():
		_box_tw.kill()
	_box.modulate.a = 0.0
	_start_pop.call_deferred(soft)


func _start_pop(soft: bool) -> void:
	if not is_instance_valid(_box):
		return
	var from := Vector2(1.0, 0.94) if soft else Vector2(0.9, 0.55)
	_box_scale(from)
	_box_tw = _box.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_box_tw.tween_method(_box_scale, from, Vector2.ONE, 0.14 if soft else 0.22)
	_box_tw.tween_property(_box, "modulate:a", 1.0, 0.12).from(0.0).set_trans(Tween.TRANS_QUAD)


## Scales the box from the middle of its bottom edge (where it meets the bar).
## The pivot is set every step, as the box can still be resizing while it pops.
func _box_scale(sc: Vector2) -> void:
	_box.pivot_offset = Vector2(_box.size.x * 0.5, _box.size.y)
	_box.scale = sc


## A quick squash and spring back (from = the scale it starts at).
func _bounce(c: Control, from: float) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(from, from)
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.24).from(Vector2(from, from))


## A new target: HIT, DAMAGE and CRIT punch in, bright, then settle.
func _flash_stats() -> void:
	var i := 0
	for k in ["l", "m", "r"]:
		var v: Label = _stat[k].val
		v.pivot_offset = v.size * 0.5
		v.scale = Vector2(1.35, 1.35)
		v.modulate = Color(1.8, 1.6, 1.2)
		var tw := v.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(v, "scale", Vector2.ONE, 0.2).from(Vector2(1.35, 1.35)).set_delay(0.03 * i)
		tw.tween_property(v, "modulate", Color.WHITE, 0.3).from(Color(1.8, 1.6, 1.2)).set_delay(0.03 * i)
		i += 1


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
		_glow_tw.tween_property(btn, "modulate", Color(1.45, 1.2, 0.95), 0.55)
		_glow_tw.tween_property(btn, "modulate", Color.WHITE, 0.55)


# ================================================================ target chips

## The droids he can target, small, above the box: name and odds (◆ = flanked).
func _fill_chips(u: Dictionary, shots: Array) -> void:
	var mode: String = battle.mode
	var list: Array = shots
	if mode == "util":
		var kind := String(Abilities.info(String(u.get("util", ""))).get("target", ""))
		list = battle.util_targets(u) if kind in ["ally", "near", "enemy"] else []
	elif mode != "shoot" and mode != "move":
		list = []
	_chips_c.visible = not list.is_empty()
	var rows := []
	for f in list:
		var txt := String(f.t.name)
		if f.side != u.side:
			var wpn := String(u.get("util", "")) if mode == "util" and String(u.get("util", "")) in ["pistol", "stun"] else ""
			var inf: Dictionary = battle.shot_info(u, f, Vector2i(-99, -99), false, wpn)
			if inf.ok and not (mode == "util" and String(u.get("util", "")) in ["mark", "force"]):
				txt += "  %d%%" % int(inf.hit)
				if inf.flanked:
					txt += " ◆"
		rows.append(txt)
	# Only a new list rebuilds the chips; a new pick just relights them.
	var sig := str(rows) + mode
	if sig != _chips_sig:
		_chips_sig = sig
		_build_chips(u, list, rows)
	_light_chips()


func _build_chips(u: Dictionary, list: Array, rows: Array) -> void:
	_chip_list = list
	_chip_on = -1
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	for i in list.size():
		var f: Dictionary = list[i]
		var b := Button.new()
		b.text = String(rows[i])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		b.custom_minimum_size = Vector2(0, 22)
		b.add_theme_stylebox_override("hover", _chip_style(true))
		b.tooltip_text = "◆ = flanked or in the open: no cover, +%d crit." % int(battle.FLANK_CRIT) if f.side != u.side else ""
		b.pressed.connect(func():
			if battle.mode == "move":
				battle.begin_shoot(f)
			else:
				battle.target = f
				battle._refresh_ui())
		_chips.add_child(b)
		# They fade in one after another.
		b.modulate.a = 0.0
		var tw := b.create_tween()
		tw.tween_interval(0.03 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.12).from(0.0)


## Lights the chip of the current target; a swap gives the new one a little hop.
func _light_chips() -> void:
	var on := -1
	for i in _chip_list.size():
		if is_same(_chip_list[i], battle.target):
			on = i
	if on == _chip_on and _chips.get_child_count() > 0 and _chips.get_child(0).has_theme_stylebox_override("normal"):
		return
	var swap := _chip_on >= 0 and on >= 0
	_chip_on = on
	for i in _chips.get_child_count():
		var b: Button = _chips.get_child(i)
		b.add_theme_stylebox_override("normal", _chip_style(i == on))
		if i == on:
			b.add_theme_color_override("font_color", UITheme.GOLD)
		else:
			b.remove_theme_color_override("font_color")
	if swap:
		_bounce(_chips.get_child(on), 1.18)


func _chip_style(on: bool) -> StyleBoxFlat:
	var sb := UITheme.btn_box()
	if on:
		# Picked: a dark plate with an orange frame (a bright fill would wash
		# out the gold text).
		sb.bg_color = Color(0.17, 0.09, 0.02, 0.95)
		sb.border_color = UITheme.ORANGE
		sb.shadow_color = Color(UITheme.ORANGE, 0.3)
		sb.shadow_size = 4
	return _pad(sb, 8, 1)


# ================================================================ icons

## Ability icons, drawn (no image files): crosshair, eye, hand, grenade...
class AbilityIcon extends Control:
	var id := ""
	var col := Color.WHITE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.36
		var w := 3.0
		match id:
			"shoot":
				draw_arc(c, r, 0, TAU, 40, col, w, true)
				draw_arc(c, r * 0.45, 0, TAU, 24, col, 2.0, true)
				for a in [0.0, PI / 2, PI, PI * 1.5]:
					var d := Vector2(cos(a), sin(a))
					draw_line(c + d * r * 0.6, c + d * r * 1.25, col, w, true)
				draw_circle(c, 2.5, col)
			"overwatch":
				var pts := PackedVector2Array()
				for i in 21:
					var t := float(i) / 20.0
					pts.append(c + Vector2(lerpf(-r * 1.25, r * 1.25, t), -sin(t * PI) * r * 0.7))
				for i in range(20, -1, -1):
					var t := float(i) / 20.0
					pts.append(c + Vector2(lerpf(-r * 1.25, r * 1.25, t), sin(t * PI) * r * 0.7))
				draw_polyline(pts, col, w, true)
				draw_circle(c, r * 0.36, col)
				draw_circle(c, r * 0.14, Color(0, 0, 0, 0.8))
			"interact":
				# A hand on a panel switch.
				draw_rect(Rect2(c + Vector2(-r, -r), Vector2(r * 2, r * 2)), col, false, 2.0)
				draw_rect(Rect2(c + Vector2(-r * 0.25, -r * 0.7), Vector2(r * 0.5, r * 1.4)), col, true)
				draw_circle(c + Vector2(0, -r * 0.35), r * 0.22, Color(0, 0, 0, 0.85))
			"grenade":
				draw_circle(c + Vector2(0, r * 0.15), r * 0.72, col)
				draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.85), Vector2(r * 0.44, r * 0.35)), col, true)
				draw_line(c + Vector2(r * 0.2, -r * 0.7), c + Vector2(r * 0.7, -r * 1.1), col, 2.0, true)
				draw_circle(c + Vector2(0, r * 0.15), r * 0.3, Color(0, 0, 0, 0.6))
			"medkit":
				draw_rect(Rect2(c + Vector2(-r, -r * 0.8), Vector2(r * 2, r * 1.6)), col, false, 2.5)
				draw_rect(Rect2(c + Vector2(-r * 0.18, -r * 0.55), Vector2(r * 0.36, r * 1.1)), Color("ff6060") if col != UITheme.MUTED.darkened(0.3) else col, true)
				draw_rect(Rect2(c + Vector2(-r * 0.55, -r * 0.18), Vector2(r * 1.1, r * 0.36)), Color("ff6060") if col != UITheme.MUTED.darkened(0.3) else col, true)
			"mark":
				var dia := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)])
				draw_polyline(dia, col, w, true)
				draw_circle(c, r * 0.22, col)
			"pistol":
				var p := PackedVector2Array([c + Vector2(-r, -r * 0.4), c + Vector2(r, -r * 0.4), c + Vector2(r, 0), c + Vector2(-r * 0.2, 0),
					c + Vector2(-r * 0.35, r * 0.9), c + Vector2(-r * 0.85, r * 0.9), c + Vector2(-r * 0.6, 0), c + Vector2(-r, 0)])
				draw_colored_polygon(p, col)
			"rally":
				for k in 3:
					var y := r * 0.7 - k * r * 0.6
					draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, y + r * 0.35), c + Vector2(0, y - r * 0.2), c + Vector2(r * 0.8, y + r * 0.35)]), col, w, true)
			"stun":
				draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.55, r * 0.1), c + Vector2(-r * 0.05, r * 0.1),
					c + Vector2(-r * 0.25, r), c + Vector2(r * 0.6, -r * 0.15), c + Vector2(r * 0.08, -r * 0.15)]), col)
			"shield":
				var sh := PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, -r * 0.8), c + Vector2(r * 0.8, 0),
					c + Vector2(0, r), c + Vector2(-r * 0.8, 0), c + Vector2(-r * 0.8, -r * 0.8)])
				draw_polyline(sh, col, w, true)
				draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), col, 2.0, true)
			"sprint":
				for k in 2:
					var x := -r * 0.5 + k * r * 0.7
					draw_polyline(PackedVector2Array([c + Vector2(x - r * 0.3, -r * 0.7), c + Vector2(x + r * 0.3, 0), c + Vector2(x - r * 0.3, r * 0.7)]), col, w, true)
			"strafe":
				draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0), c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(-r * 0.3, 0), c + Vector2(-r * 0.6, r * 0.8)]), col)
				for k in 3:
					draw_line(c + Vector2(-r * 1.1, -r * 0.5 + k * r * 0.5), c + Vector2(-r * 0.6, -r * 0.5 + k * r * 0.5), col, 2.0, true)
			"force":
				for k in 3:
					draw_arc(c + Vector2(-r * 0.6, 0), r * (0.45 + k * 0.4), -0.7, 0.7, 12, col, 2.5, true)
				draw_circle(c + Vector2(-r * 0.6, 0), r * 0.18, col)
