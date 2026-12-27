extends Control
## One of your ships up close (v0.64, Casper's pick "Three fittings, bought on
## the spot"). Everything about her is on one page:
##   left    her health (one button repairs her), her crew, her fighters
##   middle  the hull, turning slowly over a projector (drag to turn her)
##   right   her weapon, defence and special: click one to open it, pick what
##           it should do, pay, done (the rules are in fittings.gd)
## Her name folds open for the rest: rename, paint, record, how she fights.
## The arrows (or Q / E) go to your other ships.

## "Ask Vale": his desk, open at the project a fitting needs.
signal research_requested(project: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const SC := preload("res://scripts/space_combat.gd")
const TOP := 108.0            # where the panes start
const EDGE := 36.0
const LEFT_W := 250.0
const RIGHT_W := 330.0
const HULL := 6.0             # her length on this stage
const TURN := -38.0           # the angle she shows herself from, in degrees
const SHUT := 66.0            # how tall a fitting is while it isn't open
## Where each fitting sits on a hull, as shares of her size (x to her left,
## z towards the bow); the leader lines end on the plating nearest to it.
const FOLD := 0.27            # seconds a fitting takes to open or shut
const ROW_GAP := 0.03         # its choices come in this far apart
const ROW_IN := 0.2
const NUDGE := {"off": 8.0, "def": -2.0, "util": -13.0}
const PLACES := {"off": Vector3(0.12, 0.3, -0.12), "def": Vector3(0.3, 0.05, 0.12), "util": Vector3(0.34, -0.2, -0.26)}

var _id := -1
var _open := "off"            # which fitting's pane is open
var _sheet := ""              # what lies over the page: "", "her", "crew" or "fighters"
var _stage: SubViewportContainer
var _cam: Camera3D
var _rig: ShipRig
var _rig_key := ""
var _yaw := TURN
var _sway := 0.0
var _dist := 11.2
var _zoom := 1.0
var _pad: Node3D              # the projector under her
var _drag := false
var _clock := 0.0
var _tick := 0.0
# The fittings fold out and shut (Casper, Dec 23: "theres no fold out animation
# for the menus, lets spice it up there a little"). Everything is laid out at
# once and only drawn on its way there, so a click never has to wait: the next
# fold starts from wherever this one has got to (_fold_to, _fold_step).
var _fold := 99.0             # seconds since the last one started
var _tall := {}               # slot -> how tall its pane is now
var _from := {}               # slot -> how tall it was when the fold began
var _full := {}               # slot -> how tall it ends up
var _rows: Array = []         # the open one's choices, sliding in one by one
var _ghost: Control           # what the shutting one had in it, fading
var _ghost_in := ""           # ...and whose it was
var _edge: Control            # the light along the edge that's moving
var _nudge := 0.0             # she turns a little to show the part it's about
var _rung := true             # the ring on her hull has gone off
var _spots := {}              # slot -> the point on her hull its line ends on
var _pulse := {}              # slot -> 1..0 after something was fitted
var _lines: Control
var _name: Button
var _where: Label
var _credits: Label
var _arrows: Array = []
var _left: VBoxContainer
var _right: VBoxContainer
var _panes := {}              # slot -> its pane on the right
var _health: Control
var _list: ScrollContainer
var _keep := 0
var _veil: ColorRect
var _paper: PanelContainer
var _page: VBoxContainer
var _page_scroll: ScrollContainer
var _thumbs: ShipThumbs
var _lesson: ShipLesson       # Sgt. Hunker talks you through it, once


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_thumbs = ShipThumbs.new()
	add_child(_thumbs)
	_thumbs.rendered.connect(func(_k):
		if visible:
			_rebuild())
	_build_stage()

	_lines = Control.new()
	UITheme.fill(_lines)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	add_child(_lines)

	# ---- who she is, and the way out
	var who := VBoxContainer.new()
	who.position = Vector2(EDGE - 8, 12)
	who.add_theme_constant_override("separation", -5)
	add_child(who)
	_name = UITheme.icon_button("down", "", func(): _show_sheet("her"), 20)
	_name.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.add_theme_font_override("font", UITheme.font(700))
	_name.add_theme_font_size_override("font_size", 38)
	_name.tooltip_text = "Name, paint, record, tactics"
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = UITheme.box(Color(UITheme.BLUE_DEEP, 0.0 if st == "normal" else 0.5), Color.TRANSPARENT, 8, 2)
		sb.content_margin_left = 8
		sb.content_margin_right = 10
		_name.add_theme_stylebox_override(st, sb)
	_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	who.add_child(_name)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 9)
	_where = UITheme.label("", 17, UITheme.MUTED)
	pad.add_child(_where)
	who.add_child(pad)

	var head := HBoxContainer.new()
	head.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	head.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	head.offset_right = -EDGE
	head.offset_left = -EDGE
	head.offset_top = 26
	head.add_theme_constant_override("separation", 10)
	add_child(head)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 6)
	purse.tooltip_text = "Credits"
	_credits = UITheme.title("", 22)
	purse.add_child(_credits)
	purse.add_child(UITheme.line_icon("credit", 22, UITheme.LINE))
	head.add_child(purse)
	head.add_child(_gap(8))
	for d in [["left", -1, "Previous ship (Q)"], ["right", 1, "Next ship (E)"]]:
		var b := UITheme.icon_button(d[0], "", func(): _flip(d[1]), 20)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(46, 44)
		b.tooltip_text = d[2]
		head.add_child(b)
		_arrows.append(b)
	head.add_child(UITheme.key_button("Esc", "Back", hide))

	# ---- the panes
	_left = VBoxContainer.new()
	_left.position = Vector2(EDGE, TOP)
	_left.custom_minimum_size.x = LEFT_W
	_left.add_theme_constant_override("separation", 20)
	add_child(_left)
	_right = VBoxContainer.new()
	_right.anchor_left = 1
	_right.anchor_right = 1
	_right.offset_left = -EDGE - RIGHT_W
	_right.offset_right = -EDGE
	_right.offset_top = TOP
	_right.add_theme_constant_override("separation", 12)
	add_child(_right)

	# ---- what lies over the page (her record, the crew, the fighters)
	_veil = ColorRect.new()
	_veil.color = Color(0.004, 0.015, 0.03, 0.72)
	UITheme.fill(_veil)
	_veil.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			_show_sheet(""))
	_veil.hide()
	add_child(_veil)
	_paper = PanelContainer.new()
	_paper.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.97), UITheme.LINE, 18))
	_paper.set_anchors_preset(Control.PRESET_CENTER)
	_paper.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_paper.grow_vertical = Control.GROW_DIRECTION_BOTH
	_paper.hide()
	add_child(_paper)

	# Sgt. Hunker, the first time (ShipLesson).
	_lesson = ShipLesson.new()
	add_child(_lesson)
	research_requested.connect(func(_p): _lesson.went_to_vale())

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())


func _build_stage() -> void:
	_stage = SubViewportContainer.new()
	UITheme.fill(_stage)
	_stage.stretch = true
	_stage.gui_input.connect(_stage_input)
	add_child(_stage)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	_stage.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.008, 0.026, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.55, 0.75)
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 40, 0)
	sun.light_energy = 2.1
	sun.light_color = Color(1.0, 0.96, 0.9)
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(10, -120, 0)
	fill.light_energy = 0.6
	fill.light_color = Color(0.4, 0.7, 1.0)
	vp.add_child(fill)
	# The projector she floats over.
	_pad = Node3D.new()
	vp.add_child(_pad)
	for r in [[3.1, 0.02, 0.55], [2.1, 0.013, 0.3]]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = r[0] - r[1]
		tor.outer_radius = r[0]
		tor.rings = 96
		ring.mesh = tor
		ring.material_override = Models.glow(UITheme.LINE, r[2])
		_pad.add_child(ring)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 3.1
	dm.bottom_radius = 3.1
	dm.height = 0.004
	dm.radial_segments = 96
	disc.mesh = dm
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.25, 0.62, 0.9, 0.13)
	disc.material_override = glass
	disc.position.y = -0.02
	_pad.add_child(disc)
	_cam = Camera3D.new()
	_cam.fov = 34
	vp.add_child(_cam)
	# The hangar behind her, out of focus.
	var back := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.4, 1.35) * 40.0
	back.mesh = qm
	var pic := StandardMaterial3D.new()
	pic.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pic.albedo_texture = preload("res://assets/ui/hangar_blur.jpg")
	pic.albedo_color = Color(0.8, 0.9, 1.0)
	back.material_override = pic
	back.position.z = -60.0
	_cam.add_child(back)


func open(id: int) -> void:
	if id != _id:
		_open = "off"
		_keep = 0
	_id = id
	_sheet = ""
	_yaw = TURN
	_sway = 0.0
	_drop_ghost()
	_tall.clear()
	_from.clear()        # (all three shut: the first one folds out as you come in)
	_fold = 0.0
	_rung = false
	show()
	move_to_front()
	_rebuild()


func _ship() -> Dictionary:
	return Game.army_by_id(_id)


func _my_ships() -> Array:
	return Game.armies.filter(func(a): return a.faction == Game.REPUBLIC and a.get("ship", "") != "")


func _flip(d: int) -> void:
	var list := _my_ships()
	if list.size() < 2:
		return
	var i := list.find(_ship())
	open(int(list[(i + d + list.size()) % list.size()].id))


func _say(text: String) -> void:
	if text != "":
		Game.message.emit(text)


func _gap(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c


# ================================================================ keys, mouse, every frame

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if _sheet != "":
			_show_sheet("")
		else:
			hide()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and not (get_viewport().gui_get_focus_owner() is LineEdit):
		if event.keycode == KEY_Q:
			_flip(-1)
		elif event.keycode == KEY_E:
			_flip(1)


func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				_drag = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				_zoom = maxf(0.72, _zoom - 0.05)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom = minf(1.25, _zoom + 0.05)
	elif event is InputEventMouseMotion and _drag:
		_yaw += event.relative.x * 0.45


func _process(delta: float) -> void:
	if not visible or _rig == null:
		return
	_clock += delta
	if not _drag:
		_sway += delta
	# She shows her good side and leans a little to and fro; drag for the rest.
	_nudge = lerpf(_nudge, float(NUDGE.get(_open, 0.0)), 1.0 - exp(-delta * 5.0))
	_rig.rotation_degrees.y = _yaw + _nudge + sin(_sway * 0.22) * 9.0
	_fold_step(delta)
	_rig.position.y = sin(_clock * 0.5) * 0.035
	_rig.frame(_clock, delta)
	var p := deg_to_rad(21.0)
	var from := Vector3(0, sin(p), cos(p)) * _dist * _zoom
	_cam.position = from if _cam.position == Vector3.ZERO else _cam.position.lerp(from, 1.0 - exp(-delta * 8.0))
	_cam.look_at(Vector3(0, -0.1, 0))
	for k in _pulse.keys():
		_pulse[k] = float(_pulse[k]) - delta * 0.8
		if _pulse[k] <= 0.0:
			_pulse.erase(k)
	_lines.queue_redraw()
	_lesson.step(delta, self)
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		_fill_health(_ship())      # (the time left on her repairs)


## From each pane on the right to the part of the hull it is about.
func _draw_lines() -> void:
	if _rig == null or _sheet != "":
		return
	for slot in _panes:
		var pane: Control = _panes[slot]
		if not is_instance_valid(pane) or not _spots.has(slot):
			continue
		var at := _cam.unproject_position(_rig.to_world(_spots[slot]))
		var from := Vector2(pane.global_position.x, pane.global_position.y + minf(pane.size.y * 0.5, 74.0))
		var bend := Vector2(from.x - 92.0, from.y)
		var col := UITheme.GOLD if slot == _open else UITheme.LINE
		var pulse := float(_pulse.get(slot, 0.0))
		# (The one you just opened reaches out to her again.)
		var out := smoothstep(0.0, 1.0, _fold / (FOLD * 1.2)) if slot == _open else 1.0
		var pts := PackedVector2Array([from, from.lerp(bend, minf(1.0, out * 3.0))])
		if out > 0.34:
			pts.append(bend.lerp(at, (out - 0.33) / 0.67))
		_lines.draw_polyline(pts, Color(col, 0.9), 1.5, true)
		if out >= 1.0:
			_lines.draw_circle(at, 4.5, col, true, -1.0, true)
		if pulse > 0.0:
			_lines.draw_arc(at, 6.0 + (1.0 - pulse) * 46.0, 0, TAU, 48, Color(UITheme.GOLD, pulse), 2.0, true)


# ================================================================ the page

func _rebuild() -> void:
	var a := _ship()
	if a.is_empty():
		hide()
		return
	_name.text = String(a.name)
	_where.text = "%s, %s" % [ShipCard.hull_name(a), _place(a)]
	_credits.text = str(int(Game.credits[Game.REPUBLIC]))
	for b in _arrows:
		b.visible = _my_ships().size() > 1
	_dress(a)
	for c in _left.get_children():
		_left.remove_child(c)
		c.queue_free()
	_health = null
	_fill_health(a)
	_crew_pane(a)
	if SC.is_carrier(a.ship):
		_fighter_pane(a)
	if is_instance_valid(_list):
		_keep = _list.scroll_vertical
	if is_instance_valid(_ghost) and _ghost.get_parent() != null:
		_ghost.get_parent().remove_child(_ghost)
	for c in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	_panes.clear()
	_full.clear()
	_rows.clear()
	_edge = null
	_list = null
	if Game.fittings.takes(a):
		for slot in Fittings.SLOTS:
			if slot == _open:
				_open_pane(a, slot)
			else:
				_shut_pane(a, slot)
		for b in _right.find_children("*", "BaseButton", true, false):
			Sfx._wire(b)
	_fold_step(0.0)
	# (Not while you're typing her new name.)
	if _sheet != "" and not (get_viewport().gui_get_focus_owner() is LineEdit):
		_fill_sheet(a)


func _place(a: Dictionary) -> String:
	if Game.in_transit(a):
		var to: String = a.path[a.path.size() - 1]
		return "in transit to %s" % Game.planets[to].name
	return "at %s" % Game.planets[a.planet].name if Game.planets.has(a.planet) else "in deep space"


## The hull in the middle.
func _dress(a: Dictionary) -> void:
	var key := "%s|%s" % [a.ship, a.get("paint", "")]
	if key == _rig_key and _rig != null:
		return
	_rig_key = key
	if _rig != null:
		_rig.queue_free()
	_rig = ShipRig.make(String(a.ship) if a.ship != "frigate" else "mixoo", HULL, "republic")
	_cam.get_parent().add_child(_rig)
	_rig.engines(true, 0.0)
	_rig.power = 0.34
	_rig.rotation_degrees.y = _yaw
	# Close enough to fill the middle, whatever her shape.
	var b := _rig.box.size
	var t := deg_to_rad(TURN)
	var wide := (absf(b.x * cos(t)) + absf(b.z * sin(t))) / 5.3
	_dist = 9.6 * clampf(maxf(wide, b.y / 2.7), 0.9, 1.7)
	_pad.position.y = _rig.box.position.y - 0.25
	_pad.scale = Vector3.ONE * _dist / 10.6
	var paint := String(a.get("paint", ""))
	if paint != "":
		var coat := StandardMaterial3D.new()
		coat.albedo_color = Game.PAINTS[paint].col
		coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for mi in _rig.model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = coat
	_spots.clear()
	for slot in PLACES:
		var want: Vector3 = _rig.box.get_center() + _rig.box.size * (PLACES[slot] as Vector3)
		_spots[slot] = _rig.on_hull(_rig.near(_rig.to_world(want))[0]) if not ShipSkin.points(_rig.kind).is_empty() else want


# ---------------------------------------------------------------- left

func _pane(into: Container, heading: String, right := "") -> VBoxContainer:
	var g := GlassPane.new(0.05, false, 14)
	into.add_child(g)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	g.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var t := UITheme.title(heading, 21)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	if right != "":
		top.add_child(UITheme.label(right, 18, UITheme.TEXT))
	return col


## Her health: how much is left, and one button that puts it right.
func _fill_health(a: Dictionary) -> void:
	if a.is_empty():
		return
	if _health == null or not is_instance_valid(_health):
		var g := _pane(_left, "Health", " ")
		_health = g
	elif not a.has("repair") and not Game.has_dry_dock(a.get("planet", "")):
		return            # (nothing here changes by the second)
	var pct := int(round(100.0 * (1.0 - Game.hull_missing(a))))
	(_health.get_child(0).get_child(1) as Label).text = "%d%%" % pct
	while _health.get_child_count() > 1:
		var old := _health.get_child(1)
		_health.remove_child(old)
		old.queue_free()
	_health.add_child(HealthBar.make(ceili(pct / 5.0), 20, 16))
	if pct >= 100 and not a.has("repair"):
		_health.add_child(UITheme.label("Hull: no damage", 15, UITheme.MUTED))
		return
	if a.has("repair"):
		_health.add_child(UITheme.label("Repairs: %s left" % GS.duration_text(maxf(0.0, float(a.repair.until) - GS._now())), 15, UITheme.TEXT, true))
		return
	if not Game.in_transit(a) and Game.has_dry_dock(a.planet) and not Game.battles.has(a.planet):
		_health.add_child(UITheme.label(Game.repair_line(a), 15, UITheme.TEXT, true))
		return
	var q: Dictionary = Game.repair_quote(a)
	var why: String = Game.repair_problem(a)
	if why != "" and Game.credits[Game.REPUBLIC] >= int(q.cost):
		_health.add_child(UITheme.label(Game.repair_line(a).trim_prefix("Damaged. "), 15, UITheme.MUTED, true))
		return
	var b := _price_button("wrench", "Repair", int(q.cost), func():
		_say(Game.deal(func(): return Game.buy_repair(a))))
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "Repair time: %s. The ship can't leave until done." % GS.duration_text(float(q.seconds))
	if why == "":
		UITheme.call_to(b)
	_health.add_child(b)


## A wide button with its price on the right.
func _price_button(icon: String, text: String, cost: int, on: Callable) -> Button:
	var b := UITheme.icon_button(icon, text, on, 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size", 18)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	UITheme.fill(row)
	row.offset_right = -14
	b.add_child(row)
	var n := UITheme.label(str(cost), 18)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(n)
	row.add_child(UITheme.line_icon("credit", 19))
	return b


func _crew_pane(a: Dictionary) -> void:
	var men := []
	for sq in a.squads:
		men.append_array(sq.troopers)
	var col := _pane(_left, "Crew", "%d of %d" % [men.size(), Game.ship_capacity(a)])
	if men.is_empty():
		col.add_child(UITheme.label("No one aboard", 15, UITheme.MUTED))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		col.add_child(row)
		for t in men.slice(0, 3):
			row.add_child(_seat(t, 46))
		if men.size() > 3:
			row.add_child(UITheme.label("and %d more" % (men.size() - 3), 16, UITheme.TEXT))
	var bay := _bay_line(a)
	if bay != "":
		col.add_child(UITheme.label(bay, 15, UITheme.TEXT, true))
	var b := UITheme.icon_button("person", "Move men", func(): _show_sheet("crew"))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size", 18)
	col.add_child(b)


## Who's in her med bay ("" if nobody is, or she has none).
func _bay_line(a: Dictionary) -> String:
	var bay: Dictionary = a.get("medbay", {})
	if bay.is_empty() or not Game.ship_has(a, "medbay"):
		return ""
	var t: Dictionary = Game.trooper_by_uid(bay.uid)
	return "" if t.is_empty() else "Med bay: %s, %s left" % [t.name, GS.duration_text(maxf(0.0, float(bay.ready_at) - GS._now()))]


func _seat(t: Dictionary, px: int) -> Control:
	var hurt: bool = t.get("wounded", false)
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.ACCENT if hurt else UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.tooltip_text = String(t.name) + (", wounded" if hurt else "")
	seat.add_child(HoloHeads.bust(t, px, HoloHeads.HURT if hurt else HoloHeads.BLUE))
	return seat


func _fighter_pane(a: Dictionary) -> void:
	var w: Dictionary = Game.wing_of(a)
	if w.is_empty() and SC.is_carrier(String(a.get("ship", ""))):
		# Nothing to fly yet: every type is a project of Vale's.
		var none := _pane(_left, "Fighters")
		none.add_child(UITheme.label("Hangar: empty. Unlock fighters: Pte. Vale", 15, UITheme.MUTED, true))
		var go := UITheme.icon_button("fighter", "Unlock fighters", func(): research_requested.emit("f_v19"))
		go.alignment = HORIZONTAL_ALIGNMENT_LEFT
		go.custom_minimum_size.y = 42
		go.add_theme_font_size_override("font_size", 18)
		none.add_child(go)
	if w.is_empty():
		return
	var col := _pane(_left, "Fighters")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	row.add_child(_craft(w.kind, Vector2(84, 48)))
	var txt := VBoxContainer.new()
	txt.add_theme_constant_override("separation", -2)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(txt)
	var nm := UITheme.title(SC.wing_title(w), 18)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.tooltip_text = nm.text
	nm.mouse_filter = Control.MOUSE_FILTER_PASS
	txt.add_child(nm)
	txt.add_child(UITheme.label("%ss" % SC.SQUADRONS[w.kind].short, 15, UITheme.MUTED))
	var b := UITheme.icon_button("fighter", "Change", func(): _show_sheet("fighters"))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size", 18)
	col.add_child(b)


## A ship or fighter as a blue hologram.
func _craft(kind: String, px: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _thumbs.thumb(kind)
	tr.modulate = Color(0.62, 0.95, 1.35)
	tr.custom_minimum_size = px
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


# ---------------------------------------------------------------- right: the three fittings

## Open this one; the one that was open folds shut.
func _fold_to(slot: String) -> void:
	if slot == _open:
		return
	_drop_ghost()
	var old: Control = _panes.get(_open)
	if is_instance_valid(old) and old.has_meta("inside"):
		_ghost = old.get_meta("inside")
		_ghost.get_parent().remove_child(_ghost)
		_ghost.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		_ghost_in = _open
	_from = _tall.duplicate()
	_open = slot
	_keep = 0
	_fold = 0.0
	_rung = false
	Sfx.play("ui_panel", -3.0)
	_rebuild()


func _drop_ghost() -> void:
	if is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	_ghost_in = ""


## Where the fold has got to: the panes' heights (with a little spring), the
## choices sliding in one after the other, the old ones fading.
func _fold_step(delta: float) -> void:
	_fold += delta
	var t := clampf(_fold / FOLD, 0.0, 1.0)
	var k := 1.0 + 2.1 * pow(t - 1.0, 3.0) + 1.1 * pow(t - 1.0, 2.0)
	for slot in _panes:
		var pane: Control = _panes[slot]
		if not is_instance_valid(pane):
			continue
		_tall[slot] = lerpf(float(_from.get(slot, SHUT)), float(_full[slot]), k)
		if not is_equal_approx(pane.custom_minimum_size.y, _tall[slot]):
			pane.custom_minimum_size.y = _tall[slot]
		if slot == _ghost_in and pane.has_meta("row"):
			(pane.get_meta("row") as Control).modulate.a = clampf((_fold - 0.06) / 0.14, 0.0, 1.0)
	if is_instance_valid(_ghost):
		_ghost.modulate.a = 1.0 - clampf(_fold / 0.13, 0.0, 1.0)
		if _ghost.modulate.a <= 0.0:
			var whose := _ghost_in
			_drop_ghost()
			_ghost_in = whose       # (his row is still coming up)
	for i in _rows.size():
		var row: Control = _rows[i]
		if not is_instance_valid(row):
			continue
		var r := clampf((_fold - 0.05 - i * ROW_GAP) / ROW_IN, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - r, 3.0)
		row.offset_transform_enabled = r < 1.0
		row.offset_transform_position = Vector2((1.0 - e) * 46.0, 0)
		row.modulate.a = e
		var coin: Control = row.get_meta("coin")
		coin.offset_transform_enabled = r < 1.0
		coin.offset_transform_scale = Vector2.ONE * maxf(0.0, 1.0 + 2.7 * pow(r - 1.0, 3.0) + 1.7 * pow(r - 1.0, 2.0))
	if is_instance_valid(_edge):
		_edge.visible = t < 1.0
		_edge.queue_redraw()
	if not _rung and _fold > FOLD * 1.2:
		_rung = true
		_pulse[_open] = 1.0

## A round button face with a line icon in it.
func _coin(icon: String, px: float, col: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := UITheme.line_tex(icon)
	c.draw.connect(func():
		var m := c.size * 0.5
		c.draw_circle(m, px * 0.5 - 1.0, Color(0.02, 0.1, 0.18, 0.55), true, -1.0, true)
		c.draw_arc(m, px * 0.5 - 1.0, 0, TAU, 40, col, 1.6, true)
		var s := Vector2.ONE * px * 0.5
		if tex:
			c.draw_texture_rect(tex, Rect2(m - s * 0.5, s), false, col))
	return c


## Level marks: how many of how many.
func _marks(now: int, most: int, col: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in most:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(11, 13)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.color = col if i < now else Color(UITheme.LINE, 0.22)
		h.add_child(c)
	return h


## A fitting that isn't open: what's in it, and how good it is.
func _shut_pane(a: Dictionary, slot: String) -> void:
	var mid: String = Game.fittings.fitted(a, slot)
	var fam := Fittings.family_of(mid)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = SHUT
	b.clip_contents = true
	b.pressed.connect(_fold_to.bind(slot))
	_right.add_child(b)
	_panes[slot] = b
	_full[slot] = SHUT
	if slot == _ghost_in and is_instance_valid(_ghost):
		b.add_child(_ghost)
		_ghost.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_ghost.position = Vector2(12, 12)
		_ghost.size.x = RIGHT_W - 24.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 13)
	UITheme.fill(row)
	row.anchor_bottom = 0      # (its line stays at the top while the pane folds)
	row.offset_left = 14
	row.offset_right = -14
	row.offset_bottom = SHUT
	b.add_child(row)
	b.set_meta("row", row)
	row.add_child(_coin(Fittings.icon_of(mid) if fam != "" else "plus", 48, UITheme.LINE))
	var txt := _two(Fittings.SLOT_TITLES[slot] if fam == "" else "%s: %s" % [Fittings.SLOT_TITLES[slot], Fittings.gives(fam, Fittings.level_of(mid)).to_lower()],
		Fittings.FAMILIES[fam].name if fam != "" else "Empty", 14, 21, true)
	row.add_child(txt)
	if fam != "":
		row.add_child(_marks(Fittings.level_of(mid), Fittings.levels(fam), UITheme.LINE))


func _two(small: String, big: String, s1: int, s2: int, small_first: bool) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -8 if s2 < 17 else -4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var a := UITheme.label(small, s1, UITheme.MUTED)
	var b := UITheme.title(big, s2)
	for l in ([a, b] if small_first else [b, a]):
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	return v


## The open one: everything that could go there, by what it does.
func _open_pane(a: Dictionary, slot: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 12))
	_right.add_child(p)
	_panes[slot] = p
	# A window on what's in it: the pane can be any height on its way open.
	var win := Control.new()
	win.clip_contents = true
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(win)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	col.anchor_right = 1
	win.add_child(col)
	p.set_meta("inside", col)
	col.add_child(UITheme.title(Fittings.SLOT_TITLES[slot], 21))
	var fams: Array = Game.fittings.choices(a, slot)
	var small := fams.size() > 5
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4 if small else 8)
	_list = ScrollContainer.new()
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.add_child(rows)
	col.add_child(_list)
	for f in fams:
		var one := _choice(a, f, small)
		rows.add_child(one)
		_rows.append(one)
	# As tall as it needs to be, up to what the other two leave over.
	var tall: float = fams.size() * (44.0 if small else 60.0) + (fams.size() - 1) * (4.0 if small else 8.0)
	var room := size.y - TOP - 14.0 - 2.0 * (SHUT + 12.0) - 24.0 - 38.0
	_list.custom_minimum_size.y = minf(tall, room)
	_full[slot] = col.get_combined_minimum_size().y + 24.0
	_edge = Control.new()
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_edge)
	var edge := _edge
	_edge.draw.connect(func():
		var glow := 1.0 - clampf(_fold / FOLD, 0.0, 1.0)
		var y := edge.size.y + 11.0
		for i in 8:
			edge.draw_rect(Rect2(-11, y - 4.0 * (i + 1), edge.size.x + 22, 4), Color(UITheme.LINE, glow * 0.32 * (1.0 - i / 8.0)))
		edge.draw_line(Vector2(-11, y), Vector2(edge.size.x + 11, y), Color(UITheme.TEXT, minf(1.0, glow * 1.6)), 2.5))
	if _keep > 0:
		var keep := _keep
		var sc := _list
		get_tree().process_frame.connect(func():
			if is_instance_valid(sc):
				sc.scroll_vertical = keep, CONNECT_ONE_SHOT)


## One thing that could go there: what it does, its name, and the button that
## buys it, makes it better, or puts it back on.
func _choice(a: Dictionary, fam: String, small: bool) -> Control:
	var d: Dictionary = Fittings.FAMILIES[fam]
	var on: bool = Game.fittings.in_use(a, fam)
	var have: int = Game.fittings.level(a, fam)
	var row := PanelContainer.new()
	var sb := UITheme.hot_box() if on else UITheme.btn_box()
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	row.add_theme_stylebox_override("panel", sb)
	row.custom_minimum_size.y = 44 if small else 60
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	row.add_child(h)
	var coin := _coin(d.icon, 32 if small else 42, UITheme.GOLD if on else UITheme.LINE)
	coin.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	h.add_child(coin)
	row.set_meta("coin", coin)
	h.add_child(_two(d.name, d.does, 13 if small else 15, 16 if small else 19, false))
	var o: Dictionary = Game.fittings.offer(a, fam)
	var tip := "%s. %s." % [d.name, Fittings.gives(fam, maxi(1, have))]
	if o.act == "done":
		if Fittings.levels(fam) > 1:
			h.add_child(_marks(have, Fittings.levels(fam), UITheme.GOLD))
		h.add_child(UITheme.line_icon("check", 22, UITheme.GOLD))
		h.add_child(_gap(2))
	else:
		h.add_child(_offer_button(a, fam, o, on))
		if o.act != "use" and int(o.level) > 1:
			tip = "Level %d: %s." % [int(o.level), Fittings.gives(fam, int(o.level)).to_lower()]
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	return row


func _offer_button(a: Dictionary, fam: String, o: Dictionary, on: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_constant_override("icon_max_width", 17)
	b.add_theme_constant_override("h_separation", 6)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.custom_minimum_size = Vector2(70, 32)
	var gives := Fittings.gives(fam, int(o.level))
	match o.act:
		"use":
			b.text = "Fit"
			b.tooltip_text = "Owned. Swap: free"
		"ask":
			var pid: String = Game.fittings.project(a, fam)
			b.text = "Level %d" % int(o.level) if Fittings.levels(fam) > 1 else "Research"
			b.icon = UITheme.line_tex("lock")
			b.tooltip_text = "%s. Needs research (click: open)" % gives
			if pid != "" and Game.lab.active().get("id", "") == pid:
				b.icon = UITheme.line_tex("flask")
				b.tooltip_text = "%s. Research: %s left" % [gives, GS.duration_text(Game.lab.research_left())]
			b.pressed.connect(func(): research_requested.emit(pid))
			b.set_meta("lock", fam)
			_slim(b, false)
			return b
		_:
			b.text = ("Level %d  " % int(o.level) if int(o.level) > 1 else "") + str(int(o.price))
			b.icon = UITheme.line_tex("credit")
			b.tooltip_text = "%s." % gives
	var why: String = Game.fittings.problem(a, fam)
	if why != "":
		b.disabled = true
		b.tooltip_text = why
	_slim(b, on and why == "")
	b.pressed.connect(func():
		var said: String = Game.fittings.press(a, fam)
		_pulse[Fittings.FAMILIES[fam].slot] = 1.0
		Sfx.play("module_fit")
		_say(said))
	return b


## A button low enough to sit in a row. hot = amber.
func _slim(b: Button, hot: bool) -> void:
	if hot:
		UITheme.call_to(b)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = {"normal": UITheme.btn_box(), "hover": UITheme.hover_box(), "pressed": UITheme.hot_box(), "disabled": UITheme.btn_box()}[st]
		if hot:
			sb = UITheme.hot_box()
			if st == "hover":
				sb.bg_color = Color(0.6, 0.41, 0.07, 0.92)
		if st == "disabled":
			sb.bg_color = Color(UITheme.PANEL, 0.5)
			sb.border_color = Color(UITheme.BLUE, 0.3)
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, sb)


# ================================================================ over the page

func _show_sheet(which: String) -> void:
	_sheet = which
	_veil.visible = which != ""
	_paper.visible = which != ""
	_page_scroll = null
	if which != "":
		_fill_sheet(_ship())


func _fill_sheet(a: Dictionary) -> void:
	var at := _page_scroll.scroll_vertical if is_instance_valid(_page_scroll) else 0
	for c in _paper.get_children():
		_paper.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_paper.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var t := UITheme.title({"her": "Name, paint and record", "crew": "Move men", "fighters": "Fighters"}[_sheet], 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var x := UITheme.icon_button("x", "", func(): _show_sheet(""), 18)
	x.custom_minimum_size = Vector2(40, 38)
	top.add_child(x)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_page_scroll = sc
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 12)
	sc.add_child(_page)
	match _sheet:
		"her":
			_her_sheet(a)
		"crew":
			_crew_sheet(a)
		"fighters":
			_fighter_sheet(a)
	var wide := {"her": 660.0, "crew": 620.0, "fighters": 620.0}[_sheet] as float
	sc.custom_minimum_size.x = wide
	# As tall as what's on it, once the wrapped lines know their width.
	await get_tree().process_frame
	if not is_instance_valid(sc) or not is_instance_valid(_page):
		return
	sc.custom_minimum_size.y = minf(_page.get_combined_minimum_size().y, size.y - 170.0)
	_paper.reset_size()
	_paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = at


func _head(text: String, extra := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_page.add_child(row)
	row.add_child(UITheme.title(text, 19))
	if extra != "":
		var e := UITheme.label(extra, 15, UITheme.MUTED)
		e.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(e)


func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	_page.add_child(f)
	return f


## A name you can type over. on(text) saves it.
func _type_in(text: String, on: Callable) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_page.add_child(row)
	var e := LineEdit.new()
	e.text = text
	e.max_length = 28
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(e)
	var save := func(_t = ""):
		e.release_focus()
		on.call(e.text)
	e.text_submitted.connect(save)
	var b := UITheme.icon_button("check", "Save name", save, 18)
	row.add_child(b)
	return e


# ---------------------------------------------------------------- behind her name

func _her_sheet(a: Dictionary) -> void:
	_type_in(a.name, func(text: String): Game.rename_ship(a, text))

	_head("Paint", String(Game.PAINTS[a.get("paint", "")].name))
	var paints := _flow()
	for k in Game.PAINTS:
		var sw := Color(Game.PAINTS[k].col, 1.0) if k != "" else Color("9aa0a8")
		var on: bool = a.get("paint", "") == k
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(44, 34)
		b.tooltip_text = Game.PAINTS[k].name
		for st in ["normal", "hover", "pressed"]:
			var sb := UITheme.box(sw.lightened(0.15) if st == "hover" else sw, UITheme.GOLD if on else UITheme.BLUE, 8, 2)
			sb.set_border_width_all(3 if on else 1)
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): Game.paint_ship(a, k))
		paints.add_child(b)

	# ---- her record
	var lvl: int = Game.ship_rep_level(a)
	var rep := int(a.get("rep", 0))
	_head("Record", Game.ship_rep_name(a))
	if lvl < Game.REP_LEVELS.size() - 1:
		var bar := UITheme.bar("blue", 7)
		bar.max_value = float(Game.REP_LEVELS[lvl + 1] - Game.REP_LEVELS[lvl])
		bar.value = float(rep - Game.REP_LEVELS[lvl])
		_page.add_child(bar)
	var line := "Reputation bonus: +%d%% firepower." % (15 * lvl) if lvl > 0 else "Reputation bonus: none. Win space battles for +15% firepower per level."
	if lvl < Game.REP_LEVELS.size() - 1:
		line += " Next level: %s, %d/%d. Victory: +%d." % [Game.REP_NAMES[lvl + 1], rep, int(Game.REP_LEVELS[lvl + 1]), Game.SHIP_REP_WIN]
	if int(a.get("awards", 0)) > 0:
		line += " Ship of the battle: %s." % ("once" if int(a.awards) == 1 else "%d times" % int(a.awards))
	_page.add_child(UITheme.label(line, 15, UITheme.TEXT, true))

	# ---- how she fights
	if not Galaxy.abilities_of(a.ship).is_empty():
		_head("Battle abilities")
		var abs := _flow()
		for ab in Galaxy.abilities_of(a.ship):
			var got: bool = ab.lvl <= lvl
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5 if got else 0.2), Color(UITheme.BLUE, 0.7 if got else 0.3), 8, 7))
			chip.tooltip_text = "%s%s" % [ab.about, "" if got else "\nUnlocks at: %s" % Game.REP_NAMES[ab.lvl]]
			var cr := HBoxContainer.new()
			cr.add_theme_constant_override("separation", 6)
			chip.add_child(cr)
			if not got:
				cr.add_child(UITheme.line_icon("lock", 15, UITheme.MUTED))
			cr.add_child(UITheme.label(ab.name, 15, UITheme.TEXT if got else UITheme.MUTED))
			abs.add_child(chip)
	var cur: String = a.get("doctrine", "nearest")
	_head("Target priority (auto)")
	var doc := _flow()
	for k in Galaxy.DOCTRINES:
		var tb := UITheme.button(Galaxy.DOCTRINES[k].name, func(): Game.set_doctrine(a, k))
		tb.focus_mode = Control.FOCUS_NONE
		tb.tooltip_text = Galaxy.DOCTRINES[k].about
		UITheme.tab_style(tb, k == cur)
		doc.add_child(tb)
	if a.get("fleet", -1) != -1 and Game.fleets.has(str(a.fleet)):
		_head("Fleet formation", Game.fleet_name(a))
		var form: String = Game.fleets[str(a.fleet)].get("formation", "line")
		var frow := _flow()
		for k in Galaxy.FORMATIONS:
			var fb := UITheme.button(Galaxy.FORMATIONS[k].name, func():
				Game.set_fleet_formation(a, k)
				_rebuild())
			fb.focus_mode = Control.FOCUS_NONE
			fb.tooltip_text = Galaxy.FORMATIONS[k].about
			UITheme.tab_style(fb, k == form)
			frow.add_child(fb)


# ---------------------------------------------------------------- crew

func _crew_sheet(a: Dictionary) -> void:
	var others := []
	if not Game.in_transit(a) and Game.planets.has(a.planet):
		others = Game.armies_at(a.planet, Game.REPUBLIC).filter(func(o): return o != a and not Game.in_transit(o))
	_head("Aboard", "%d of %d berths" % [Game.army_size(a), Game.ship_capacity(a)])
	if a.squads.is_empty():
		_page.add_child(UITheme.label("Nobody.", 15, UITheme.MUTED))
	for sq in a.squads:
		_squad(a, sq, others, true)
	if others.is_empty():
		_page.add_child(UITheme.label("Needs another ship or garrison at the same world.", 15, UITheme.MUTED, true))
		return
	var any := false
	for o in others:
		for sq in o.squads:
			if not any:
				_head("At %s" % Game.planets[a.planet].name)
				any = true
			_squad(o, sq, [a], false)


func _squad(owner: Dictionary, sq: Dictionary, targets: Array, aboard: bool) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.4), Color(UITheme.BLUE, 0.7), 12, 10))
	_page.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	p.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var nm := UITheme.title(String(sq.name), 18)
	top.add_child(nm)
	var hurt: int = sq.troopers.filter(func(t): return t.get("wounded", false)).size()
	var extra := "" if aboard else "on %s" % owner.name if owner.has("ship") else "in the garrison"
	if hurt > 0:
		extra += ("%s%d wounded" % [", " if extra != "" else "", hurt])
	var e := UITheme.label(extra, 15, UITheme.ACCENT if hurt > 0 else UITheme.MUTED)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(e)
	var men := HFlowContainer.new()
	men.add_theme_constant_override("h_separation", 5)
	men.add_theme_constant_override("v_separation", 5)
	col.add_child(men)
	for t in sq.troopers:
		men.add_child(_seat(t, 40))
	if targets.is_empty():
		return
	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 6)
	acts.add_theme_constant_override("v_separation", 6)
	col.add_child(acts)
	for o in targets:
		var b := UITheme.icon_button("right" if aboard else "left", ("To %s" % (o.name if o.has("ship") else "the garrison")) if aboard else "Bring aboard", func(): _say(Game.move_squad(owner, sq, o)), 16)
		if Game.army_size(o) + sq.troopers.size() > Game.ship_capacity(o):
			b.disabled = true
			b.tooltip_text = "Not enough berths."
		acts.add_child(b)


# ---------------------------------------------------------------- fighters

## The ship's own squadron (Casper, v0.23.1): it launches free at the start
## of every battle, keeps its name and rank, and can be flown by your own
## Pilot clones. Others are launched during a battle, for supplies.
func _fighter_sheet(a: Dictionary) -> void:
	var w: Dictionary = Game.wing_of(a)
	if w.is_empty():
		return
	var car: Dictionary = SC.CARRIERS[a.ship]
	var xp := int(w.get("xp", 0))
	var lvl: int = SC.wing_level(xp)
	_type_in(w.name, func(text: String):
		Game.rename_wing(a, text)
		_rebuild())
	if w.has("callsign"):
		var row := _type_in(w.callsign, func(text: String):
			Game.rename_wing(a, w.name, text)
			_rebuild())
		row.tooltip_text = "Callsign"
	_page.add_child(UITheme.label("Rank: %s\nBattles: %d\nKills: %d\nLaunch cost: free" % [
		SC.WING_RANKS[lvl][1], int(w.get("battles", 0)), int(w.get("kills", 0))], 15, UITheme.TEXT, true))
	if lvl < SC.WING_RANKS.size() - 1:
		var bar := UITheme.bar("blue", 7)
		bar.max_value = float(int(SC.WING_RANKS[lvl + 1][0]) - int(SC.WING_RANKS[lvl][0]))
		bar.value = float(xp - int(SC.WING_RANKS[lvl][0]))
		bar.tooltip_text = "Next rank: %d XP to %s" % [int(SC.WING_RANKS[lvl + 1][0]) - xp, SC.WING_RANKS[lvl + 1][1]]
		_page.add_child(bar)

	_head("Aircraft")
	var row := _flow()
	for k in car.types:
		var sq: Dictionary = SC.SQUADRONS[k]
		var plans: bool = Game.lab.flies(k)
		var locked: bool = plans and sq.has("needs") and not Game.ship_has(a, sq.needs)
		var b := UITheme.button("", func():
			if plans:
				_say(Game.set_wing_kind(a, String(k)))
				Sfx.play("module_fit")
			else:
				research_requested.emit(Research.fighter_project(String(k))))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(142, 92)
		b.disabled = locked
		b.tooltip_text = String(sq.about) + ("\nNeeds a bomber bay" if locked else "" if plans else "\nNeeds research (click: open)")
		if k == w.kind:
			UITheme.call_to(b)
		row.add_child(b)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", -2)
		UITheme.fill(v)
		b.add_child(v)
		var pic := _craft(String(k), Vector2(90, 48))
		pic.modulate.a = 0.4 if locked or not plans else 1.0
		v.add_child(pic)
		for l in [UITheme.title(sq.short, 16, UITheme.AMBER_TEXT if k == w.kind else UITheme.TEXT), UITheme.label("Needs a bomber bay" if locked else sq.role if plans else "Unlock", 13, UITheme.MUTED)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)

	var seats: int = Game.wing_seats(a)
	var assigned: Array = Game.wing_pilots(a)
	var spare: Array = Game.pilot_candidates(a)
	_head("Pilots", "Clone pilots: %d of %d" % [assigned.size(), seats])
	var flow: HFlowContainer = null if assigned.is_empty() and (spare.is_empty() or seats == 0) else _flow()
	for t in assigned:
		var s := _seat(t, 44)
		s.mouse_filter = Control.MOUSE_FILTER_STOP
		s.tooltip_text = "%s. Click: remove" % t.name
		s.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				Game.unassign_pilot(a, int(t.uid)))
		flow.add_child(s)
	if assigned.size() < seats:
		for t in spare:
			flow.add_child(UITheme.icon_button("plus", String(t.name), func(): _say(Game.assign_pilot(a, int(t.uid))), 16))
	if assigned.is_empty() and spare.is_empty():
		_page.add_child(UITheme.label("Pilots aboard: none", 15, UITheme.MUTED, true))
	else:
		_page.add_child(UITheme.label("Pilot bonus: up to +%d%% damage with full cockpits" % int(SC.WING_PILOTS * 100.0), 15, UITheme.MUTED, true))

	_head("Extra squadrons", "launched for supplies")
	var brow := _flow()
	var cur: int = Game.space.auto_budget()
	for n in SC.AUTO_BUDGETS:
		var tb := UITheme.button("None" if n == 0 else "Up to %d" % n, func():
			Game.eco.sq_budget = n
			Game.queue_save()
			_rebuild())
		tb.focus_mode = Control.FOCUS_NONE
		tb.tooltip_text = "Captains' spending limit per battle, whole fleet"
		UITheme.tab_style(tb, n == cur)
		brow.add_child(tb)
