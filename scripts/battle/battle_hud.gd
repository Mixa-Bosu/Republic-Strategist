class_name BattleHud
extends Control
## The XCOM-style action bar along the bottom of a ground battle (Casper,
## Dec 18): who's selected, his four actions (1 Shoot, 2 Overwatch,
## 3 Interact, 4 his class utility), the shot panel with every modifier that
## went into the odds, the droids he can target, and the Interact menu.
## battle.gd owns the rules; this only shows them and passes clicks back.

var battle: Node                  # battle.gd (untyped: the two scripts know each other)

var _bottom: CenterContainer
var _card: PanelContainer
var _name: Label
var _sub: Label
var _hp: Label
var _ap: Label
var _status: Label
var _buttons := {}                # id -> {btn, icon, name, uses}
var _upper: VBoxContainer         # shot panel + target heads, above the bar
var _shot: PanelContainer
var _shot_title: Label
var _shot_hit: Label
var _shot_crit: Label
var _shot_parts: RichTextLabel
var _shot_flank: Label
var _fire_btn: Button
var _heads: HBoxContainer
var _tip: Label
var _menu: PanelContainer
var _menu_box: VBoxContainer

const BTN := Vector2(104, 100)
const KEYS := {"shoot": "1", "overwatch": "2", "interact": "3", "util": "4"}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


# ================================================================ building

func _build() -> void:
	# Everything is centred in the space left of the side panel.
	var area := Control.new()
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.anchor_right = 1
	area.anchor_bottom = 1
	area.offset_left = 14
	area.offset_right = -344
	area.offset_bottom = -12
	add_child(area)

	_bottom = CenterContainer.new()
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.anchor_top = 1
	_bottom.anchor_right = 1
	_bottom.anchor_bottom = 1
	_bottom.offset_top = -BTN.y - 4
	area.add_child(_bottom)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.add_child(row)

	# The selected clone.
	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(250, BTN.y)
	_card.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.92), UITheme.LINE, 10))
	row.add_child(_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 1)
	_card.add_child(cv)
	_name = UITheme.label("", 20, UITheme.TEXT)
	_name.clip_text = true
	cv.add_child(_name)
	_sub = UITheme.label("", 13, UITheme.MUTED)
	cv.add_child(_sub)
	var line := HBoxContainer.new()
	cv.add_child(line)
	_hp = UITheme.label("", 15, Color("7dff9a"))
	line.add_child(_hp)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_ap = UITheme.label("", 15, UITheme.GOLD)
	line.add_child(_ap)
	_status = UITheme.label("", 12, Color("8fd0ff"))
	cv.add_child(_status)

	for id in ["shoot", "overwatch", "interact", "util"]:
		row.add_child(_ability_button(id))

	# Above the bar: the shot panel (shoot / aimed utility) and the target heads.
	_upper = VBoxContainer.new()
	_upper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upper.alignment = BoxContainer.ALIGNMENT_END
	_upper.add_theme_constant_override("separation", 6)
	_upper.anchor_right = 1
	_upper.anchor_bottom = 1
	_upper.offset_bottom = -BTN.y - 12
	_upper.offset_top = 0
	area.add_child(_upper)

	var shot_c := CenterContainer.new()
	shot_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upper.add_child(shot_c)
	# One low strip (so it hides as little of the field as it can): the odds
	# on the left, every modifier in the middle, the buttons on the right.
	_shot = PanelContainer.new()
	_shot.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.94), UITheme.ORANGE, 10))
	shot_c.add_child(_shot)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 16)
	_shot.add_child(row2)
	var odds := VBoxContainer.new()
	odds.add_theme_constant_override("separation", 0)
	odds.custom_minimum_size = Vector2(150, 0)
	row2.add_child(odds)
	_shot_title = UITheme.label("", 15, UITheme.GOLD)
	_shot_title.clip_text = true
	_shot_title.custom_minimum_size = Vector2(150, 0)
	odds.add_child(_shot_title)
	_shot_hit = UITheme.label("", 40, UITheme.TEXT)
	odds.add_child(_shot_hit)
	_shot_crit = UITheme.label("", 14, Color("ff9a5a"))
	odds.add_child(_shot_crit)
	_shot_flank = UITheme.label("", 13, Color("ffd166"))
	odds.add_child(_shot_flank)
	_shot_parts = RichTextLabel.new()
	_shot_parts.bbcode_enabled = true
	_shot_parts.fit_content = true
	_shot_parts.scroll_active = false
	_shot_parts.custom_minimum_size = Vector2(250, 0)
	_shot_parts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shot_parts.add_theme_font_size_override("normal_font_size", 13)
	_shot_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(_shot_parts)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	bcol.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_child(bcol)
	_fire_btn = UITheme.button("FIRE", func(): battle.fire())
	_fire_btn.custom_minimum_size = Vector2(176, 46)
	_fire_btn.add_theme_font_size_override("font_size", 21)
	_fire_btn.focus_mode = Control.FOCUS_NONE
	bcol.add_child(_fire_btn)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	bcol.add_child(btns)
	var prev := UITheme.button("◀", func(): battle.next_target(-1))
	prev.tooltip_text = "Previous target (Shift+Tab)"
	prev.focus_mode = Control.FOCUS_NONE
	btns.add_child(prev)
	var nxt := UITheme.button("▶", func(): battle.next_target(1))
	nxt.tooltip_text = "Next target (Tab)"
	nxt.focus_mode = Control.FOCUS_NONE
	btns.add_child(nxt)
	var cancel := UITheme.button("Cancel", func(): battle.cancel_mode())
	cancel.tooltip_text = "Back to moving (right-click or Esc)"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(cancel)

	_tip = UITheme.label("", 15, UITheme.TEXT)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 6)
	_upper.add_child(_tip)

	var heads_c := CenterContainer.new()
	heads_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upper.add_child(heads_c)
	_heads = HBoxContainer.new()
	_heads.add_theme_constant_override("separation", 6)
	heads_c.add_child(_heads)

	# The Interact menu (several things in reach, or a terminal's choices).
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.96), UITheme.ORANGE, 10))
	_menu.visible = false
	var menu_c := CenterContainer.new()
	menu_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upper.add_child(menu_c)
	menu_c.add_child(_menu)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 6)
	_menu.add_child(_menu_box)
	_shot.visible = false


func _ability_button(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = BTN
	b.focus_mode = Control.FOCUS_NONE
	# Greyed out but still solid (the theme's own is see-through over sand).
	b.add_theme_stylebox_override("disabled", UITheme.box(Color(0.03, 0.05, 0.08, 0.93), Color(UITheme.LINE, 0.35), 0, 6))
	b.clip_contents = true
	b.pressed.connect(func(): _pressed(id))
	var icon := AbilityIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_top = 14
	icon.offset_bottom = -30
	b.add_child(icon)
	var key := UITheme.label(KEYS[id], 13, UITheme.MUTED)
	key.position = Vector2(8, 4)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(key)
	var uses := UITheme.label("", 13, UITheme.GOLD)
	uses.anchor_left = 1
	uses.anchor_right = 1
	uses.offset_left = -40
	uses.offset_right = -8
	uses.offset_top = 4
	uses.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	uses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(uses)
	var nm := UITheme.label("", 13, UITheme.TEXT)
	nm.anchor_top = 1
	nm.anchor_right = 1
	nm.anchor_bottom = 1
	nm.offset_top = -26
	nm.offset_bottom = -6
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	_buttons[id] = {"btn": b, "icon": icon, "name": nm, "uses": uses, "key": key}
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


# ================================================================ refresh

func refresh() -> void:
	if battle == null or _name == null:
		return
	var u: Dictionary = battle.selected
	var act: bool = battle.player_turn and not battle.busy and not u.is_empty() and int(u.get("ap", 0)) > 0 and int(u.get("hp", 0)) > 0
	visible = battle.visible
	_bottom.visible = not u.is_empty() and battle.player_turn
	if u.is_empty() or not battle.player_turn:
		_shot.visible = false
		_heads.visible = false
		_tip.text = "" if battle.player_turn else "The droids are moving…"
		_menu.visible = false
		return
	# The card.
	var r: Dictionary = Game.rank_info(String(u.t.rank))
	_name.text = String(u.t.name)
	var cls: String = "Droid gun turret" if u.get("turret", false) else (Classes.info(Classes.of(u.t)).name if not u.t.get("droid", false) else "")
	_sub.text = "%s%s%s" % [r.n, " · " if cls != "" else "", cls]
	var pips := ""
	for i in int(u.max_hp):
		pips += "▮" if i < int(u.hp) else "▯"
	_hp.text = "HP %s" % pips
	_hp.add_theme_color_override("font_color", Color("7dff9a") if float(u.hp) / float(maxi(1, u.max_hp)) > 0.5 else Color("ffb347"))
	_ap.text = "ACTIONS " + "◆".repeat(int(u.ap)) + "◇".repeat(maxi(0, 2 - int(u.ap)))
	_status.text = battle._status_text(u).trim_prefix(" · ").to_upper()
	# The four buttons.
	var shots: Array = battle.shootable(u) if act else []
	var melee: bool = u.get("melee", false)
	_set_btn("shoot", "Strike" if melee else "Shoot", "shoot" if not melee else "force", act and not shots.is_empty(),
		battle.mode == "shoot", "", "Line up a shot: the panel shows the odds and why. Click the droid again or FIRE to shoot. Ends his turn." if act and not shots.is_empty()
		else ("No droid in range and in sight." if act else "No actions left."))
	var ow_ok: bool = act and battle.can_overwatch(u)
	_set_btn("overwatch", "Overwatch", "overwatch", ow_ok, battle.mode == "overwatch", "",
		"Set a cone: the first enemy that moves inside it gets a reaction shot (−15 aim, no crits). Lasts until his next turn. Ends his turn." if ow_ok
		else ("A blade can't watch a cone." if melee else "No actions left."))
	var opts: Array = battle.interactions(u) if act else []
	var any_ok := opts.any(func(o): return o.ok)
	_set_btn("interact", "Interact", "interact", act and not opts.is_empty(), battle.mode == "interact", "",
		_interact_tip(opts) if not opts.is_empty() else "Nothing in reach: stand next to a door, a terminal, a locker or a prisoner.",
		any_ok)
	var uid := String(u.get("util", ""))
	if uid == "":
		_set_btn("util", "—", "", false, false, "", "")
	else:
		var info := Abilities.info(uid)
		var st: Dictionary = battle.util_state(u)
		var n := int(u.get("uses", -1))
		_set_btn("util", String(info.get("short", info.name)), String(info.icon), act and st.ok, battle.mode == "util", "" if n < 0 else "×%d" % n,
			String(info.desc) + ("" if st.ok or String(st.why) == "" else "\n\n" + String(st.why)))
	# Shot panel, targets, tips.
	_fill_shot(u)
	_fill_heads(u, shots)
	_fill_tip(u)
	if battle.mode != "interact":
		_menu.visible = false


func _set_btn(id: String, label: String, icon: String, enabled: bool, active: bool, uses: String, tip: String, glow := false) -> void:
	var b: Dictionary = _buttons[id]
	var btn: Button = b.btn
	btn.disabled = not enabled
	btn.tooltip_text = tip
	b.name.text = label.to_upper()
	(b.name as Label).add_theme_color_override("font_color", UITheme.GOLD if active else (UITheme.TEXT if enabled else UITheme.MUTED))
	b.uses.text = uses
	var ic: AbilityIcon = b.icon
	ic.id = icon
	ic.col = UITheme.GOLD if active else (UITheme.TEXT if enabled else UITheme.MUTED.darkened(0.3))
	ic.queue_redraw()
	if active:
		# Opaque: the sand would show through a see-through fill.
		btn.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL.lerp(UITheme.GOLD, 0.22), 0.97), UITheme.GOLD, 0, 6))
	elif glow and enabled:
		# Casper: Interact lights up when there's something in reach.
		btn.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL.lerp(UITheme.ORANGE, 0.25), 0.97), UITheme.ORANGE, 0, 6))
	else:
		btn.remove_theme_stylebox_override("normal")


func _interact_tip(opts: Array) -> String:
	var lines := []
	for o in opts:
		lines.append("• %s%s" % [o.label, "" if o.ok else " (%s)" % o.why])
	return "In reach:\n" + "\n".join(lines)


func _fill_shot(u: Dictionary) -> void:
	var mode: String = battle.mode
	var t: Dictionary = battle.target
	if not (mode in ["shoot", "util"]) or t.is_empty():
		_shot.visible = false
		return
	var uid := String(u.get("util", ""))
	var info := {}
	var title := ""
	var parts := []
	var fire := "FIRE"
	var flank := ""
	var hit := ""
	var crit := ""
	if mode == "shoot":
		info = battle.shot_info(u, t)
		title = String(t.t.name).to_upper()
	else:
		var a := Abilities.info(uid)
		title = String(t.t.name).to_upper()
		match uid:
			"pistol", "stun":
				info = battle.shot_info(u, t, Vector2i(-99, -99), false, uid)
			"force":
				hit = "100%"
				parts.append("[color=#8796ab]The Force doesn't miss: %d damage, and it skips its next turn.[/color]" % int(a.dmg))
				fire = "PUSH"
			"mark":
				hit = "MARK"
				parts.append("[color=#8796ab]+%d aim and +%d crit for every clone against it, until your next turn.[/color]" % [battle.MARK_AIM, battle.MARK_AIM])
				fire = "MARK"
			"medkit":
				hit = "+%d HP" % int(a.heal)
				parts.append("[color=#8796ab]%s: %d/%d HP%s[/color]" % [t.t.name, int(t.hp), int(t.max_hp),
					"\nField Stim: +3 more on this one, even past full health" if int(u.get("stims", 0)) > 0 else ""])
				fire = "HEAL"
			"rally":
				hit = "+1"
				parts.append("[color=#8796ab]%s gets one more action this turn.[/color]" % t.t.name)
				fire = "RALLY"
	if not info.is_empty():
		hit = "%d%%" % int(info.hit)
		crit = "CRIT %d%%" % int(info.crit) if int(info.crit) > 0 else ""
		for p in info.aim:
			parts.append(_part(p))
		parts.append("[b]= %d%% to hit[/b]" % int(info.hit))
		for p in info.crits:
			parts.append("[color=#ff9a5a]Crit: %s +%d[/color]" % [p[0], int(p[1])])
		if info.flanked:
			flank = "◆ FLANKED" if battle._has_cover_near(t.cell) else "◆ IN THE OPEN"
		if uid == "stun" and mode == "util":
			fire = "STUN"
	_shot.visible = true
	_shot_title.text = title
	_shot_title.tooltip_text = title
	_shot_hit.text = hit
	_shot_crit.text = crit
	_shot_flank.text = flank
	_shot_parts.text = "\n".join(parts)
	_fire_btn.text = fire
	_fire_btn.disabled = battle.busy


func _part(p: Array) -> String:
	var n := int(p[1])
	var col := "7dff9a" if n > 0 else ("ff8080" if n < 0 else "8796ab")
	if String(p[0]) == "Aim":
		return "Aim %d" % n
	return "%s [color=#%s]%s%d[/color]" % [p[0], col, "+" if n >= 0 else "−", absi(n)]


## The droids he can shoot, as buttons with the odds (XCOM's enemy heads).
func _fill_heads(u: Dictionary, shots: Array) -> void:
	for c in _heads.get_children():
		c.queue_free()
	var mode: String = battle.mode
	var list: Array = shots
	if mode == "util":
		var kind := String(Abilities.info(String(u.get("util", ""))).get("target", ""))
		list = battle.util_targets(u) if kind in ["ally", "near", "enemy"] else []
	elif mode != "shoot" and mode != "move":
		list = []
	_heads.visible = not list.is_empty()
	for f in list:
		var txt := String(f.t.name)
		if f.side != u.side:
			var wpn := String(u.get("util", "")) if mode == "util" and String(u.get("util", "")) in ["pistol", "stun"] else ""
			var inf: Dictionary = battle.shot_info(u, f, Vector2i(-99, -99), false, wpn)
			if inf.ok and not (mode == "util" and String(u.get("util", "")) in ["mark", "force"]):
				txt += "  %d%%" % int(inf.hit)
				if inf.flanked:
					txt += " ◆"
		var b := UITheme.button(txt, func():
			if battle.mode == "move":
				battle.begin_shoot(f)
			else:
				battle.target = f
				battle._refresh_ui())
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		if is_same(f, battle.target):
			b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL.lerp(UITheme.GOLD, 0.3), 0.97), UITheme.GOLD, 0, 6))
			b.add_theme_color_override("font_color", UITheme.GOLD)
		b.tooltip_text = "◆ = flanked or in the open: no cover, +%d crit." % battle.FLANK_CRIT if f.side != u.side else ""
		_heads.add_child(b)


func _fill_tip(u: Dictionary) -> void:
	match String(battle.mode):
		"shoot":
			_tip.text = "Click the droid again or FIRE to shoot · click another droid or Tab to swap · right-click to cancel"
		"overwatch":
			var c: Dictionary = battle.cone_for(u, battle.ow_angle)
			_tip.text = "Overwatch: point the cone (%d° wide, %d tiles) and click, or press 2 again · right-click to cancel" % [roundi(rad_to_deg(float(c.half)) * 2.0), roundi(float(c.range))]
		"util":
			var a := Abilities.info(String(u.get("util", "")))
			match String(a.get("target", "")):
				"zone":
					_tip.text = "%s: pick where it lands (up to %d tiles away) · right-click to cancel" % [a.name, int(a.range)]
				"line":
					_tip.text = "%s: pick the row for the gunship's run (5 tiles) · right-click to cancel" % a.name
				_:
					_tip.text = "%s: pick who (the marked ones) · click again or press the button to confirm · right-click to cancel" % a.name
		"interact":
			_tip.text = "Pick what to use · right-click to cancel"
		"strike":
			_tip.text = "Fire support: pick the centre of the 3x3 · right-click to cancel"
		_:
			_tip.text = ""


# ================================================================ interact menu

func open_menu(opts: Array, ap: int) -> void:
	for c in _menu_box.get_children():
		c.queue_free()
	var head := UITheme.label("INTERACT   ◆ = one action", 14, UITheme.GOLD)
	_menu_box.add_child(head)
	# Compact: one button a choice, two to a row; what the one under the
	# mouse does shows in the line at the bottom.
	var grid := GridContainer.new()
	grid.columns = 2 if opts.size() > 3 else 1
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_menu_box.add_child(grid)
	var desc := UITheme.label("", 13, UITheme.MUTED, true)
	desc.custom_minimum_size = Vector2(560 if grid.columns == 2 else 380, 36)
	for o in opts:
		var cost := "◆".repeat(int(o.cost))
		var b := UITheme.button("%s  %s" % [o.label, cost], func(): battle.do_interact(o))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not o.ok or ap < int(o.cost)
		var says := String(o.desc) if o.ok else String(o.why)
		b.tooltip_text = String(o.desc) + ("" if o.ok else "\n\n" + String(o.why))
		b.custom_minimum_size = Vector2(277 if grid.columns == 2 else 380, 36)
		b.mouse_entered.connect(func():
			desc.text = says
			desc.add_theme_color_override("font_color", UITheme.MUTED if o.ok else Color("ff8a6a")))
		grid.add_child(b)
	desc.text = "Point at a choice to see what it does."
	_menu_box.add_child(desc)
	_menu.visible = true


func close_menu() -> void:
	if _menu:
		_menu.visible = false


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
