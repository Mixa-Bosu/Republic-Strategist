class_name TrooperPanel
extends Control
## One clone, up close, in the lockers: he stands in the middle in 3D (drag
## to turn him), callouts with lines onto him change his kit, and a pane on
## the right holds his record, perks, full kit and your notes. Part of the
## Armoury, beside its roster.

signal changed                # his kit or perks: the roster redraws his row

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const PANE_W := 372.0
const CALL_W := 208.0
const WIDE_W := 556.0           ## ... on the Class tab
const TABS := [["record", "Record"], ["perks", "Class"], ["kit", "Kit"], ["notes", "Notes"]]

var _e := {}
var _t := {}
var _tab := "record"
var _view: SubViewport
var _cam: Camera3D
var _rig: TrooperRig
var _spin := 0.0
var _drag := false
var _model_box: SharpView
var _calls: VBoxContainer
var _lines: Control
var _pane: GlassPane
var _head: VBoxContainer
var _tab_row: HBoxContainer
var _scroll: ScrollContainer
var _info: VBoxContainer
var _lego: TextureRect
var _lego_box: PanelContainer
var _class_tab: ClassTab        # the Class tab's page (it remembers what you were looking at)
var _top: BoxContainer          # his name over the tabs, or beside them on the wide page
var _in := 0.0                 # the lines draw themselves in after a new clone
var _try := {}                 ## what he's trying on that isn't his (GearShop): part -> value
var _buy: VBoxContainer        # the card that sells it, under the pane's list


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# ---- the middle: the clone himself, over the room
	_model_box = SharpView.new()
	_model_box.set_meta("help", "Drag: turn")
	_model_box.gui_input.connect(_model_input)
	UITheme.fill(_model_box)
	_model_box.offset_left = CALL_W - 30.0
	_model_box.offset_right = -PANE_W + 10.0
	add_child(_model_box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	_model_box.add_child(_view)
	_build_stage()

	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_lines)
	_lines.draw.connect(_draw_lines)
	add_child(_lines)

	# ---- left: callouts for what you change most
	_calls = VBoxContainer.new()
	_calls.add_theme_constant_override("separation", 14)
	_calls.anchor_bottom = 1.0
	_calls.offset_right = CALL_W
	_calls.offset_top = 26
	_calls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_calls)
	_lego_box = PanelContainer.new()
	_lego_box.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 5))
	_lego_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lego_box.anchor_top = 1.0
	_lego_box.anchor_bottom = 1.0
	_lego_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_lego_box)
	_lego = TextureRect.new()
	_lego.custom_minimum_size = Vector2(84, 84)
	_lego.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lego.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_lego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lego_box.add_child(_lego)

	# ---- right: who he is and what he's done
	_pane = GlassPane.new(-0.04, true, 16)
	_pane.anchor_left = 1.0
	_pane.anchor_right = 1.0
	_pane.anchor_bottom = 1.0
	_pane.offset_left = -PANE_W
	_pane.offset_bottom = -34
	add_child(_pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_pane.add_child(col)
	_top = BoxContainer.new()
	_top.vertical = true
	_top.add_theme_constant_override("separation", 10)
	col.add_child(_top)
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 4)
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top.add_child(_head)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 6)
	_top.add_child(_tab_row)
	_class_tab = ClassTab.new()
	_class_tab.changed.connect(func():
		refresh()
		changed.emit())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	UITheme.scroll_into(_scroll, _info)
	_buy = VBoxContainer.new()
	col.add_child(_buy)


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.55, 0.75)
	e.ambient_light_energy = 0.7
	env.environment = e
	_view.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 25, 0)
	key.light_energy = 1.1
	_view.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.8, 2.4, -1.2)
	rim.light_color = Color(0.4, 0.65, 1.0)
	rim.light_energy = 3.0
	rim.omni_range = 5.0
	_view.add_child(rim)
	# The projector he stands on: two rings of light.
	for r in [0.62, 0.4]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.008
		tor.outer_radius = r + 0.008
		ring.mesh = tor
		ring.material_override = Models.glow(Color(0.45, 0.8, 1.0), 0.7)
		_view.add_child(ring)
	_cam = Camera3D.new()
	_cam.fov = 32
	_view.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 1.1, 3.75), Vector3(0, 0.9, 0), Vector3.UP)


## Show a clone. e = {"t": trooper, "squad": name, "army": army or {}}.
func show_trooper(e: Dictionary, tab := "") -> void:
	var same: bool = is_same(_t, e.t) and _rig != null
	_e = e
	_t = e.t
	if tab != "":
		_tab = tab
	if not same:
		_try = {}
		_scroll.scroll_vertical = 0
		_spin = deg_to_rad(15)
		_in = 0.0
		_swap_model(false)
	_lego.texture = Portraits.of(_t)
	refresh()
	show()


## Open on this tab next time somebody is shown.
func turn_to(tab: String) -> void:
	_tab = tab
	_scroll.scroll_vertical = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _class_tab != null and _class_tab.get_parent() == null:
		_class_tab.free()


func _wide() -> bool:
	return _tab == "perks" and not (_t.get("hero", false) or _t.get("droid", false))


## The Class tab takes more room: no callouts, and he moves over.
func _fit() -> void:
	var w := WIDE_W if _wide() else PANE_W
	_pane.offset_left = -w
	_pane.offset_bottom = -6 if _wide() else -34      # (it needs the room his disc has)
	_pane.disc = not _wide()
	_pane.queue_redraw()
	_model_box.offset_left = 0.0 if _wide() else CALL_W - 30.0
	_model_box.offset_right = -w + 10.0
	_top.vertical = not _wide()
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL if _wide() else Control.SIZE_FILL
	_calls.visible = not _wide()
	_lines.visible = not _wide()
	_lego_box.visible = _lego.texture != null and not _wide()
	_top.queue_sort.call_deferred()      # (the first time it's shown, the tabs stayed on top of his name)


## Nobody picked (no clones at all).
func clear() -> void:
	hide()
	_t = {}
	_try = {}
	if _rig:
		_rig.queue_free()
		_rig = null


func refresh() -> void:
	_settle()
	if _rig and _rig.outfit != _code():
		_swap_model(false)      # (his class or rank changed his kit)
	_fill_head()
	_fill_tab()
	_fill_calls()
	_fill_buy()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_in = minf(1.0, _in + delta * 2.2)
		_lines.queue_redraw()


func _model_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and _drag and _rig:
		_spin += event.relative.x * 0.012
		_rig.rotation.y = _spin


## The model he shows as (TrooperRig), with what he's trying on.
func _code() -> String:
	return TrooperRig.look_for(_t) if _try.is_empty() else "clone_unassigned:" + Bodygroups.encode(_look())


## Rebuild the 3D model after a kit change, keeping how he's turned.
func _swap_model(blip := true) -> void:
	if _rig:
		_rig.queue_free()
	_rig = TrooperRig.create(1.8, Color.WHITE, _code(), true)
	_rig.anim_set = "loco"   # rifle at ease
	_rig.on_show = true
	_rig.rotation.y = _spin
	_view.add_child(_rig)
	if blip:
		Sfx.play("armour_swap", 0.0, 0.03)


# ================================================================ callouts

## What you change most, each with a line to the spot on him: helmet, armour,
## paint, pauldron, backpack. Everything else is on the Kit tab.
func _fill_calls() -> void:
	for c in _calls.get_children():
		_calls.remove_child(c)
		c.queue_free()
	if not _can_dress():
		return
	var kit := Bodygroups.kit_of(_t)
	var parts := Bodygroups.parts_for(_t, kit)
	if not Bodygroups.helmet_locked(_t):
		_calls.add_child(_call("helmet", "Helmet", "helmet", [[true, "On"], [false, "Off"]], "head"))
	if parts.has("shoulder") and GearShop.rank_for(_t, "shoulder") == "":
		_calls.add_child(_call("shield", "Pauldron", "shoulder", _values(parts.shoulder), "shoulder"))
	if parts.has("back"):
		_calls.add_child(_call("crate", "Backpack", "back", _values(_backs(parts.back)), "back"))
	if _guns().size() > 1:
		_calls.add_child(_call("battle/shoot", "Blaster", "gun", _guns(), "hand"))
	_calls.add_child(_call("person", "Armour", "armour", _kits(), "hip"))
	if RankRules.unassigned(_t):
		return      # (no paint either till he's in the regiment)
	if not kit.begins_with("hc_"):
		_calls.add_child(_call("paint", "Paint", "marks", Bodygroups.marks_list(kit, _t), "thigh"))


## "Battles to go: 2" (an unassigned man's).
func _to_go() -> String:
	var b := RankRules.battles(_t)
	return "Battles to go: %d" % (b[1] - b[0])


func _can_dress() -> bool:
	return TrooperRig.look_for(_t).begins_with("clone_unassigned") and not _t.has("fell")


func _values(list: Array) -> Array:
	return list.map(func(v): return [v, String(Bodygroups.VALUE_LABELS.get(v, v))])


## What he can have on his back: a launcher is for ordnance men, once Vale has
## worked it out (or for whoever has one).
func _backs(list: Array) -> Array:
	return list.filter(func(v): return v != "rocket" or _look().back == "rocket" or Guns.tube_ok(_t) and Guns.open("rps6"))


## [blaster, its name]: what his class can carry and Vale has worked out.
func _guns() -> Array:
	return Guns.choices(_t).filter(func(g): return Guns.open(g)).map(func(g): return [g, String(Guns.SHORT[g])])


## [kit, its name, whose it is] (the regiment's full name has a line of its own).
func _kits() -> Array:
	var all := Bodygroups.kits()
	var auto := Bodygroups.auto_kit(_t)
	if RankRules.unassigned(_t):
		return [["", String(all[auto].label), Bodygroups.outfit(auto)]]      # (nothing else until he joins)
	var out := [["", "Auto: " + String(all[auto].label), Bodygroups.outfit(auto)]]
	for k in all:
		if all[k].get("pick", true) and Regiments.unlocked(Bodygroups.reg_of(k)) and Handbooks.kit_ok(k, _t):
			out.append([k, String(all[k].label), Bodygroups.outfit(k)])
	var has := String(_value_of("armour"))
	if all.has(has) and not all[has].get("pick", true):
		out.append([has, String(all[has].label), Bodygroups.outfit(has)])      # (painted for him alone: it's in his list, in nobody else's)
	return out


func _value_of(key: String):
	if key == "gun":
		return "dc15s" if String(_look().gun) == "" else String(_look().gun)
	if key != "armour":
		return _look()[key]
	var picked := String(_t.get("body", {}).get("armour", ""))
	# Picked before the lock, from a regiment you haven't met: he wears the
	# 77th's version until you do (Regiments), so that's what it says. The same
	# goes for the kit of a class you haven't unlocked (Handbooks).
	if not Regiments.unlocked(Bodygroups.reg_of(picked)) or not Handbooks.kit_ok(picked, _t):
		return "" if String(_t.get("cast", "")) != "" else Bodygroups.kit_of(_t)
	return picked


## The name of what he has now in a [value, name] list.
func _name_in(key: String, list: Array) -> String:
	for v in list:
		if v[0] == _value_of(key):
			return String(v[1])
	return "None"


## The small line under it: whose armour it is ("" = no such line).
func _under(key: String, list: Array) -> String:
	for v in list:
		if v[0] == _value_of(key) and v.size() > 2:
			return String(v[2])
	return ""


func _step(key: String, list: Array, by: int) -> void:
	var cur = _value_of(key)
	var at := 0
	for i in list.size():
		if list[i][0] == cur:
			at = i
	_set_body(key, list[wrapi(at + by, 0, list.size())][0])


func _call(icon: String, title: String, key: String, list: Array, spot: String) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = CALL_W
	p.add_theme_stylebox_override("panel", UITheme.btn_box(8))
	p.set_meta("spot", spot)
	var fixed := key == "armour" and list.size() == 1
	p.set_meta("help", "%s (arrows: change)" % title if not fixed else "Other armour. " + _to_go())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	if not fixed:
		row.add_child(_arrow("left", _step.bind(key, list, -1)))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	top.add_child(UITheme.line_icon(icon, 16, UITheme.BLUE))
	top.add_child(UITheme.label(title, 13, UITheme.MUTED))
	var cost := _cost_of(key, _value_of(key))
	if cost > 0:
		top.add_child(GearCard.cost(cost, 14))
	var v := UITheme.title(_name_in(key, list), 17)
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(v)
	var under := _under(key, list)
	if under != "":
		var u := UITheme.label(under, 13, UITheme.TEXT, true)
		u.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(u)
	if fixed:
		var lock := UITheme.line_icon("lock", 18, UITheme.MUTED)
		lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(lock)
	else:
		row.add_child(_arrow("right", _step.bind(key, list, 1)))
	return p


func _arrow(icon: String, on_press: Callable) -> Button:
	var b := UITheme.icon_button(icon, "", on_press, 16)
	b.flat = true
	b.custom_minimum_size = Vector2(26, 38)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Where each callout points on him: a bone, how far off it, and where that
## is on a clone whose model hasn't got the bone.
const SPOTS := {
	"head": ["head", Vector3(0, 0.12, 0.1), Vector3(0, 1.62, 0)],
	"shoulder": ["r_upper", Vector3(-0.05, 0.02, 0.04), Vector3(-0.24, 1.42, 0)],
	"back": ["chest", Vector3(-0.14, -0.08, -0.16), Vector3(0, 1.3, 0)],
	"hand": ["r_hand", Vector3(-0.02, 0.0, 0.06), Vector3(-0.2, 1.05, 0.2)],
	"hip": ["pelvis", Vector3(-0.1, 0.02, 0.1), Vector3(0, 1.0, 0)],
	"thigh": ["r_calf", Vector3(-0.03, 0.12, 0.08), Vector3(-0.12, 0.55, 0)],
}


## Where a callout points, in this control's own space.
func _spot(id: String) -> Vector2:
	var s: Array = SPOTS[id]
	var turn := Basis(Vector3.UP, _spin)
	var p := _rig.bone_at(s[0])
	if p == Vector3.INF:
		p = turn * (s[2] as Vector3)
	return _model_box.position + _model_box.on_picture(_cam.unproject_position(p + turn * (s[1] as Vector3)))


func _draw_lines() -> void:
	if _rig == null or not _rig.is_inside_tree():
		return
	for c in _calls.get_children():
		var from := _calls.position + (c as Control).position + Vector2((c as Control).size.x, (c as Control).size.y * 0.5)
		var to := from.lerp(_spot(String(c.get_meta("spot"))), smoothstep(0.0, 1.0, _in))
		_lines.draw_line(from, to, Color(UITheme.LINE, 0.9), 1.6, true)
		_lines.draw_circle(to, 4.5, UITheme.LINE)


# ================================================================ the pane

func _fill_head() -> void:
	for c in _head.get_children():
		_head.remove_child(c)
		c.queue_free()
	_fit()
	var t := _t
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_head.add_child(top)
	var nm := UITheme.title(String(t.name), 32)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(nm)
	if Ranks.icon(String(t.rank)) != null:
		top.add_child(Ranks.badge(String(t.rank), 32))
	if _wide():
		nm.text = Ranks.called(t)
		nm.add_theme_font_size_override("font_size", 24)
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_fill_tab_row()
		return
	_head.add_child(UITheme.label("%s, %s" % [Ranks.named(RankRules.step(t)), _plain(Classes.of(t))], 16, UITheme.MUTED))
	if t.has("fell"):
		_head.add_child(UITheme.label("Killed in action: %s" % t.fell.p, 16, UITheme.ACCENT))
	else:
		var hp := HBoxContainer.new()
		hp.add_theme_constant_override("separation", 9)
		_head.add_child(hp)
		var most := health_of(t)
		var hurt: bool = t.get("wounded", false)
		var now := floori(most * 0.4) if hurt else most
		var tone := HealthBar.tone(now, most)
		hp.add_child(UITheme.line_icon("med", 20, tone))
		hp.add_child(HealthBar.make(now, most))
		var n := UITheme.title("%d / %d" % [now, most], 16, tone.lightened(0.45))
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hp.add_child(n)
		if Expeditions.back_in(t) > 0:
			var g := Expeditions.team_of(t)
			_head.add_child(UITheme.label(Expeditions.status(g), 14, UITheme.ACCENT if g.has("trap") else UITheme.MUTED))
		elif t.get("in_infirmary", false):
			_head.add_child(UITheme.label("Status: in the infirmary", 14, UITheme.GREEN))
		elif hurt:
			_head.add_child(UITheme.label("Status: wounded. Needs an infirmary or med bay", 14, UITheme.ACCENT))
		if Downed.before(t):
			var scar := HBoxContainer.new()
			scar.add_theme_constant_override("separation", 7)
			scar.set_meta("help", TeamStats.scar_help(t))
			scar.add_child(UITheme.line_icon("scar", 19, UITheme.GOLD))
			scar.add_child(UITheme.label(TeamStats.scar_words(t), 15, UITheme.GOLD))
			_head.add_child(scar)
	var ready := _fill_tab_row()
	if ready > 0 and _tab == "record":
		var go := UITheme.call_to(UITheme.icon_button("star", "Pick a perk", func():
			_tab = "perks"
			_fill_head()
			_fill_tab()))
		go.custom_minimum_size.y = 44
		go.set_meta("help", "Perk ready to pick")
		_head.add_child(go)


## The tabs. Returns how many perks he has to pick.
func _fill_tab_row() -> int:
	var t := _t
	for c in _tab_row.get_children():
		_tab_row.remove_child(c)
		c.queue_free()
	var ready := Perks.waiting(t) if not t.has("fell") else 0
	for tb in TABS:
		if tb[0] == "kit" and not _can_dress():
			continue
		if tb[0] == "perks" and (t.get("hero", false) or t.get("droid", false)):
			continue
		var text := String(tb[1])
		var b := UITheme.button(text, func():
			_tab = tb[0]
			_scroll.scroll_vertical = 0
			_fill_head()
			_fill_tab())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.tab_style(b, _tab == tb[0])
		if tb[0] == "perks" and ready > 0 and _tab != "perks":
			b.add_theme_color_override("font_color", UITheme.GOLD)
			b.set_meta("help", "Perks to pick: %d" % ready)
		_tab_row.add_child(b)
	return ready


## How much he can take in a ground battle (as Battle._make_unit counts it).
static func health_of(t: Dictionary) -> int:
	var hp := int(Classes.stats(Classes.of(t)).hp) + int(Game.rank_info(t.rank).hp) + int(t.get("armour", 0))
	for id in Perks.owned(t):
		hp += int(Perks.HEALTH.get(id, 0))
	return hp + Skills.health(t)


func _fill_tab() -> void:
	for c in _info.get_children():
		_info.remove_child(c)
		if c != _class_tab:
			c.queue_free()
	if (_tab == "kit" and not _can_dress()) or (_tab == "perks" and (_t.get("hero", false) or _t.get("droid", false))):
		_tab = "record"
	match _tab:
		"perks":
			_fill_perks()
		"kit":
			_fill_kit()
		"notes":
			_fill_notes()
		_:
			_fill_record()


func _fill_record() -> void:
	var t := _t
	var nx: Array = Game.next_rank(t) if not t.has("fell") else []
	if not nx.is_empty():
		var row := HBoxContainer.new()
		row.set_meta("help", "XP: 1 per battle, 1 per win, 1 per droid")
		_info.add_child(row)
		var first := RankRules.unassigned(t)
		var l := UITheme.label("Next: %s" % (Regiments.title(Regiments.HOME) if first else String(Ranks.info(nx[0]).n)), 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UITheme.label(("%d of %d XP" if not first else "%d of %d battles") % [nx[1], nx[2]], 15, UITheme.MUTED))
		if first:
			row.set_meta("help", "Battles: %d. With one without a kill: %d. Unlocks: %sarmour, paint, class training" % [RankRules.BATTLES, RankRules.BATTLES_QUIET, "" if CloneNames.has_name(t) else "a name, "])
		var b := UITheme.bar("blue", 8)
		b.value = 100.0 * float(nx[1]) / maxf(1.0, float(nx[2]))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_info.add_child(b)
		if RankRules.waits(t):
			l.text = "Earned: %s" % String(Ranks.info(nx[0]).n)
			var words := RankRules.wait_words(t)
			_info.add_child(UITheme.label("%s%s." % [words.left(1).to_upper(), words.substr(1)], 15, UITheme.MUTED, true))
		var won := RankRules.first_steps(t)
		if not won.is_empty():
			row.set_meta("help", "XP: 1 per battle, 1 per win, 1 per droid. First rank: %d battles won too" % RankRules.FIRST_RANK)
			var both := HBoxContainer.new()
			_info.add_child(both)
			var wl := UITheme.label("Battles won", 15, UITheme.MUTED)
			wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			both.add_child(wl)
			both.add_child(UITheme.label("%d of %d" % won, 15, UITheme.MUTED))
		if first and int(nx[2]) > RankRules.BATTLES:
			_info.add_child(UITheme.label("A battle without a kill: +%d battle" % (RankRules.BATTLES_QUIET - RankRules.BATTLES), 15, UITheme.MUTED))
	if not t.get("hero", false) and not t.get("droid", false):
		_fill_skills()
	var how := Officers.style(t)
	if how != "" and not t.has("fell") and not t.get("hero", false):
		_info.add_child(UITheme.label("%s officer. %s." % [Officers.info(how).name, Officers.ship_words(t)], 15, UITheme.TEXT, true))
	if RankRules.limited(t):
		var in_it := HBoxContainer.new()
		in_it.add_child(UITheme.label("Regiment", 15, UITheme.MUTED))
		var nm := UITheme.label(Regiments.his(t), 15, UITheme.TEXT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		in_it.add_child(nm)
		_info.add_child(in_it)
	var where := []
	if String(t.get("num", "")) != "" and CloneNames.has_name(t):
		where.append(String(t.num))
	if String(_e.get("squad", "")) != "":
		where.append(String(_e.squad))
	if not _e.get("army", {}).is_empty():
		where.append(String(_e.army.name))
	if not where.is_empty():
		_info.add_child(UITheme.label("  ·  ".join(where), 14, UITheme.MUTED, true))
	_fill_stats(Game.record_of(t))


func _fill_skills() -> void:
	var head := HBoxContainer.new()
	_info.add_child(head)
	var h := UITheme.title("Skills", 18)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	if int(_t.get("trips", 0)) > 0:
		head.add_child(UITheme.label("Expeditions: %d" % int(_t.trips), 15, UITheme.MUTED))
	_info.add_child(SkillBlock.new(_t))


## His service as numbers: where it began, then battles fought, battles won and
## kills.
func _fill_stats(rec: Dictionary) -> void:
	var first := HBoxContainer.new()
	first.add_child(UITheme.label("First battle", 15, UITheme.MUTED))
	var where := UITheme.title(String(rec.first) if rec.first != "" else "None yet", 17)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	where.clip_text = true
	where.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	first.add_child(where)
	_info.add_child(first)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	_info.add_child(row)
	for s in [[rec.fought, "Battles fought"], [rec.won, "Battles won"], [rec.kills, "Kills"]]:
		var tile := PanelContainer.new()
		tile.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), Color(UITheme.BLUE, 0.7), 8, 7))
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_stretch_ratio = 1.0
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -3)
		tile.add_child(col)
		var n := UITheme.title(str(int(s[0])), 30)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(n)
		var l := UITheme.label(String(s[1]), 14, UITheme.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		row.add_child(tile)


## A class in the middle of a sentence: "medic", but "ARC".
static func _plain(cls: String) -> String:
	var n := String(Classes.info(cls).name)
	return n if n == n.to_upper() else n.to_lower()


## His class and his perks, on a page as wide as it needs (ClassTab).
func _fill_perks() -> void:
	_info.add_child(_class_tab)
	_class_tab.show_man(_t)


func _fill_notes() -> void:
	_info.add_child(UITheme.label("Backstory: saved with your campaign", 14, UITheme.MUTED, true))
	var notes := TextEdit.new()
	notes.custom_minimum_size = Vector2(0, 280)
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	notes.placeholder_text = "Backstory, personality, nickname..."
	notes.text = String(_t.get("notes", ""))
	notes.add_theme_font_size_override("font_size", 16)
	var t := _t
	notes.text_changed.connect(func():
		t.notes = notes.text
		Game.queue_save())
	_info.add_child(notes)


# ================================================================ the kit

## Every part his armour has, like the bodygroups in Garry's Mod.
func _fill_kit() -> void:
	var t := _t
	var kit := Bodygroups.kit_of(t)
	var parts := Bodygroups.parts_for(t, kit)
	var cur := _look()
	var new_man := RankRules.unassigned(t)
	_cycler("Armour", "armour", _kits())
	if new_man:
		_lock_note("Other armour, paint. " + _to_go())
	elif Regiments.any_locked():
		_lock_note("Locked: %d more" % Regiments.still_locked())
	if not kit.begins_with("hc_") and not new_man:
		_cycler("Paint", "marks", Bodygroups.marks_list(kit, t))
	# Hunker never takes his helmet off (the burn), so no helmet row for him.
	var locked := Bodygroups.helmet_locked(t)
	var rows := [] if locked else [["Helmet", "helmet", [[true, "On"], [false, "Off"]]]]
	if parts.has("binos"):
		rows.append(["Binoculars", "binos", [["none", "None"], ["down", "Down"], ["up", "Up"]]])
	if parts.has("range"):
		rows.append(["Rangefinder", "range", [["none", "None"], ["up", "Up"], ["down", "Down"]]])
	for key in ["shoulder", "back"]:
		if parts.has(key) and GearShop.rank_for(t, key) == "":
			rows.append(["Pauldron" if key == "shoulder" else "Backpack", key, _values(_backs(parts[key]) if key == "back" else parts[key])])
	if _guns().size() > 1:
		rows.append(["Blaster", "gun", _guns()])
	for r in rows:
		var flow := _flow(String(r[0]))
		for opt in r[2]:
			flow.add_child(_part(String(opt[1]), r[1], opt[0], _value_of(r[1]) == opt[0], opt[0]))
	# What Vale could still work out for him.
	var shut := Guns.choices(t).filter(func(g): return not Guns.open(g))
	if Guns.tube_ok(t) and not Guns.open("rps6") and _look().back != "rocket" and parts.has("back") and "rocket" in parts.back:
		shut.append("rps6")
	if not shut.is_empty():
		_lock_note("Research: %s" % ", ".join(shut.map(func(g): return String(Guns.SHORT[g]))))
	var toggles := []
	var later := ["shoulder"].filter(func(key): return parts.has(key) and GearShop.rank_for(t, key) != "")
	for key in ["kama", "visor", "comms", "comms2", "pads", "plate", "antenna", "holster", "straps", "cross", "clip", "gear", "chest", "kilt", "pouch", "poncho"]:
		if parts.has(key):
			(toggles if GearShop.rank_for(t, key) == "" else later).append(key)
	if not toggles.is_empty():
		var flow := _flow("Gear")
		for key in toggles:
			flow.add_child(_part(String(Bodygroups.LABELS[key]), key, true, bool(cur[key]), not bool(cur[key])))
	if not later.is_empty():
		_lock_note("%s. Rank: %s" % [", ".join(later.map(func(key): return String(Bodygroups.LABELS[key]))), String(Ranks.info(GearShop.rank_for(t, later[0])).n)])
	# Haircut and facial hair (helmet off to see them). The ARC kit only has
	# the regulation cut and no facial hair.
	if not locked:
		var arc := Bodygroups.base_kit(kit) == "arc"
		_cycler("Hair", "hair", Bodygroups.HAIR if not arc else [["hair", "Regulation"], ["", "Bald"]])
		if not arc:
			_cycler("Facial hair", "face", Bodygroups.FACE)
	var reset := UITheme.button("Class and rank kit", func():
		_try = GearShop.rank_kit(t)
		_settle()
		_dressed())
	reset.set_meta("help", "Usual armour, paint and parts of his class and rank. Parts he hasn't got: tried on" if GearShop.pays(t) else "Resets parts to class and rank. Haircut stays")
	_info.add_child(reset)


## A small line under a row: a padlock and what opens it.
func _lock_note(text: String) -> void:
	var row := _row("")
	row.get_child(0).custom_minimum_size.y = 0
	row.add_child(UITheme.line_icon("lock", 14, UITheme.MUTED))
	row.add_child(UITheme.label(text, 13, UITheme.MUTED))


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_info.add_child(row)
	var l := UITheme.label(text, 15, UITheme.MUTED)
	l.custom_minimum_size = Vector2(88, 34)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(l)
	return row


func _flow(text: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 5)
	_row(text).add_child(flow)
	return flow


func _choice(text: String, on: bool, on_press: Callable) -> Button:
	var b := UITheme.button(text, on_press)
	b.add_theme_font_size_override("font_size", 14)
	UITheme.tab_style(b, on)
	if not on:
		b.add_theme_color_override("font_color", UITheme.TEXT)
	return b


## One attachment on the kit list: lit when it's on, with its price for as long
## as it isn't his. pick = what a click sets it to.
func _part(text: String, key: String, value, on: bool, pick) -> Button:
	var b := _choice(text, on, _set_body.bind(key, pick))
	var cost := _cost_of(key, value)
	if cost > 0:
		b.text = "%s  %d" % [text, cost]
		b.icon = UITheme.line_tex("credit")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_theme_constant_override("icon_max_width", 14)
		b.add_theme_constant_override("h_separation", 4)
		for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			b.add_theme_color_override(c, UITheme.GOLD)
		if not on:
			b.add_theme_color_override("font_color", UITheme.MUTED)
	return b


## What he'd have to pay for this part (0 = it's his).
func _cost_of(key: String, value) -> int:
	var id := GearShop.item(key, value)
	if id == "" or not GearShop.pays(_t) or id in GearShop.owned(_t) + GearShop.own(_t, Bodygroups.kit_of(_t)):
		return 0
	return GearShop.price(id)


func _cycler(text: String, key: String, list: Array) -> void:
	var row := _row(text)
	var fixed := key == "armour" and list.size() == 1
	if not fixed:
		row.add_child(UITheme.icon_button("left", "", _step.bind(key, list, -1), 14))
	var v := UITheme.title(_name_in(key, list), 16)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(v)
	var under := _under(key, list)
	if under != "":
		var u := UITheme.label(under, 13, UITheme.TEXT, true)
		u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(u)
	row.add_child(col)
	if not fixed:
		row.add_child(UITheme.icon_button("right", "", _step.bind(key, list, 1), 14))


## his = something he really has on changed, so the roster shows it too.
func _dressed(his := true) -> void:
	_swap_model()
	_fill_calls()
	if _tab == "kit":
		_fill_tab()
	_fill_buy()
	if his:
		changed.emit()


## A part goes on or comes off. What's his is done at once and kept;
## the rest he only tries on, until you buy it.
func _set_body(key: String, value) -> void:
	var t := _t
	var his := true
	GearShop.issue(t)
	if key == "armour":
		GearShop.change_armour(t, String(value))
	else:
		_try.erase(key)
		var was := GearShop.picks(t)
		var body := GearShop.change(t, was, key, value)
		if GearShop.wear(t, body):
			# What he's trying on that doesn't go with it comes off again.
			# (A blaster goes with everything.)
			var sets := GearShop.change(t, {}, key, value)
			for k in (_try.keys() if key != "gun" else []):
				var now := _look()
				if body.keys().any(func(b): return (sets.has(b) or body[b] != was.get(b)) and now[b] != body[b]):
					_try.erase(k)
		else:
			_try[key] = value
			his = false
	_settle()
	_dressed(his)


## What he's trying on that is his after all, or doesn't show any more (a part
## this armour hasn't got, or something else took its place), isn't tried on.
func _settle() -> void:
	var need := _need()
	for k in _try.keys():
		if not GearShop.item(k, _try[k]) in need:
			_try.erase(k)


## What was picked for him, with what he's trying on over it.
func _picks() -> Dictionary:
	var body := GearShop.picks(_t)
	for k in _try:
		body = GearShop.change(_t, body, k, _try[k])
	return body


## How he stands there.
func _look() -> Dictionary:
	return Bodygroups.of(_t) if _try.is_empty() else GearShop.look_in(_t, _picks())


## The pieces he has on that aren't his.
func _need() -> Array:
	return [] if _try.is_empty() else GearShop.missing(_t, _look())


## The card under the pane: what he's trying on, and what it costs.
func _fill_buy() -> void:
	for c in _buy.get_children():
		_buy.remove_child(c)
		c.queue_free()
	var need := _need()
	if need.is_empty():
		return
	var card := GearCard.make(_t, need)
	_buy.add_child(card)
	card.bought.connect(func():
		if not GearShop.buy(_t, _picks()):
			return
		_try = {}
		Sfx.play("credits_spent")
		Game.changed.emit()
		_dressed())
	card.dropped.connect(func():
		_try = {}
		_dressed(false))
