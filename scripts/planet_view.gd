extends Control

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## One of your planets up close: the world in the middle, 5 build slots around
## it (only the first is open for now) and your ships slowly orbiting.
## Click a ship to see who's aboard.

signal closed
signal import_requested

const CENTER := Vector2(470, 395)
const PLANET_R := 120.0
const SLOT_ORBIT := Vector2(310, 245)
const SLOT_SIZE := Vector2(210, 100)
## 3D planet models (Theia Prime set by ADITYA 3D) picked by world. Worlds not
## listed here keep the drawn planet in their own colours.
const GLOBE_MODELS := {
	"lava": "res://assets/models/planet_lava.glb",
	"ocean": "res://assets/models/planet_scifi.glb",
	"green": "res://assets/models/planet_habitable.glb",
}
const GLOBE_OF := {
	"mustafar": "lava",
	"kamino": "ocean", "rodia": "ocean", "chandrila": "ocean", "christophsis": "ocean",
	"naboo": "green", "alderaan": "green", "corellia": "green",
	"onderon": "green", "kashyyyk": "green", "felucia": "green", "dantooine": "green",
	"lothal": "green", "anaxes": "green", "carida": "green", "raxus": "green",
	"ord_mantell": "green", "bothawui": "green", "saleucami": "green",
}

var planet_id := ""
var _t := 0.0
var _tick := 0.0
var _selected_ship := -1
var _ship_hits := []          # [{id, pos}] from the last frame, for clicks

var _title: Label
var _sub: Label
var _slots: Array = []        # Buttons
var _side_title: Label
var _side_body: RichTextLabel
var _popup: PanelContainer
var _popup_box: VBoxContainer
var _globe_vp: SubViewport
var _globe_kind := ""
var _globe_spin: Node3D
var _ship_vps := {}           # ship id -> {vp, pivot}: 3D Venators drawn as sprites
const SHIP_VP := Vector2i(260, 170)
const SHIP_PITCH := 28.0


func _ready() -> void:
	UITheme.fill(self)
	var stars := StarField.new()
	UITheme.fill(stars)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stars)
	var drawer := Control.new()
	UITheme.fill(drawer)
	drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.draw.connect(_draw_planet.bind(drawer))
	drawer.name = "Drawer"
	add_child(drawer)

	_title = UITheme.label("", 38, UITheme.ORANGE)
	_title.position = Vector2(32, 18)
	add_child(_title)
	_sub = UITheme.label("", 15, UITheme.MUTED)
	_sub.position = Vector2(34, 70)
	add_child(_sub)

	var back := UITheme.button("◀ Holotable", func():
		hide()
		closed.emit())
	_pin(back, Vector2(1, 0), Rect2(-160, 18, 140, 42))
	add_child(back)
	var sync := UITheme.button("Sync tracker", func(): import_requested.emit())
	_pin(sync, Vector2(1, 0), Rect2(-310, 18, 140, 42))
	add_child(sync)

	for i in Game.SLOT_COUNT:
		var b := Button.new()
		b.custom_minimum_size = SLOT_SIZE
		b.size = SLOT_SIZE
		var ang := -PI / 2 + i * TAU / Game.SLOT_COUNT
		b.position = CENTER + Vector2(cos(ang) * SLOT_ORBIT.x, sin(ang) * SLOT_ORBIT.y) - SLOT_SIZE / 2
		b.pressed.connect(_on_slot.bind(i))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		add_child(b)
		_slots.append(b)

	var side := PanelContainer.new()
	_pin(side, Vector2(1, 0), Rect2(-330, 76, 314, 0))
	side.anchor_bottom = 1
	side.offset_bottom = -16
	add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	side.add_child(col)
	_side_title = UITheme.label("", 20, UITheme.ORANGE)
	col.add_child(_side_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_side_body = RichTextLabel.new()
	_side_body.bbcode_enabled = true
	_side_body.fit_content = true
	_side_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_side_body)

	_popup = PanelContainer.new()
	_popup.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.ORANGE, 12, 16))
	_pin(_popup, Vector2(0.5, 0.5), Rect2(-420, -150, 420, 300))
	_popup.visible = false
	add_child(_popup)
	_popup_box = VBoxContainer.new()
	_popup_box.add_theme_constant_override("separation", 10)
	_popup.add_child(_popup_box)

	Game.changed.connect(func(): if visible: refresh())


static func _pin(c: Control, anchor: Vector2, r: Rect2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


func open(pid: String) -> void:
	planet_id = pid
	_set_globe(GLOBE_OF.get(pid, ""))
	_selected_ship = -1
	_popup.visible = false
	show()
	refresh()


func refresh() -> void:
	if planet_id == "":
		return
	var p: Dictionary = Game.planets[planet_id]
	_title.text = p.name.to_upper()
	_sub.text = "%s  ·  +%d credits every 30 min  ·  %d credits  ·  %d supplies  ·  People: %s (%+d)" % [p.get("region", ""), Game.income_of_world(p), Game.credits[Game.REPUBLIC], Game.econ.supplies(), Game.econ.rep_name(p), Game.econ.rep(p)]
	var slots: Array = p.get("slots", [])
	for i in _slots.size():
		var b: Button = _slots[i]
		var s: Dictionary = slots[i] if i < slots.size() else {"unlocked": false, "kind": ""}
		b.disabled = not s.unlocked
		b.text = _slot_text(s)
		var col := UITheme.ORANGE if s.kind != "" else (UITheme.LINE if s.unlocked else UITheme.PANEL_LIGHT)
		b.add_theme_stylebox_override("normal", UITheme.box(Color(UITheme.PANEL, 0.92), col, 0, 10))
		b.add_theme_stylebox_override("hover", UITheme.hot_box())
		b.add_theme_stylebox_override("disabled", UITheme.box(Color(UITheme.BG, 0.85), UITheme.PANEL_LIGHT, 10, 10))
	_refresh_side()


func _slot_text(s: Dictionary) -> String:
	if not s.unlocked:
		return "🔒 Locked"
	match s.kind:
		"dock":
			if s.has("current"):
				return "REPUBLIC DOCK\n%s arriving in %s\n%d more in the queue" % [s.current.name, _clock(Game.seconds_left(s)), Game.arrivals.size()]
			return "REPUBLIC DOCK\nWaiting for troopers.\nAdd figures in your tracker!"
		"factory":
			var built := int(s.get("built", 0))
			if built >= Game.FACTORY_MAX and not s.has("job"):
				return "SHIP FACTORY\n%d ARC-170s built\nHangar full · click for hulls" % built
			var jb: Dictionary = s.get("job", {})
			if not jb.is_empty():
				return "SHIP FACTORY\nBuilding %s\n%s left" % [Game.HULLS[jb.hull].name, GS.duration_text(float(jb.ready_at) - GS._now())]
			return "SHIP FACTORY\n%d ARC-170s built\nnext in %s · click for hulls" % [built, GS.duration_text((Game.FACTORY_TURNS - int(s.get("progress", 0))) * Game.INCOME_SECONDS)]
		"lab":
			var act: Dictionary = Game.lab.active()
			if act.is_empty():
				return "RESEARCH STATION
No project running
Research +%d%% faster" % int(round((Game.lab.speed() - 1.0) * 100.0))
			return "RESEARCH STATION
%s
%s left" % [Research.NODES[act.id].name, GS.duration_text(Game.lab.research_left())]
		"infirmary":
			var pts := Game.infirmary_patients(s)
			var beds := Game.infirmary_beds(s)
			var lines := ["INFIRMARY  %d/%d beds" % [pts.size(), beds]]
			for pt in pts.slice(0, 3):
				var t := Game.trooper_by_uid(pt.uid)
				lines.append("%s · %s" % [t.get("name", "?"), _clock(maxi(0, int(float(pt.ready_at) - GS._now())))])
			var n := Game.wounded_at(planet_id).size()
			if pts.size() < beds:
				lines.append("%d wounded waiting, click" % n if n > 0 else "No wounded here")
			return "\n".join(lines)
	return "+ Build"


static func _clock(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


func _refresh_side() -> void:
	var ship := Game.army_by_id(_selected_ship)
	if ship.is_empty():
		_side_title.text = "In orbit"
		var lines := []
		for a in Game.armies_at(planet_id, Game.REPUBLIC):
			lines.append("[b]%s[/b]  %d aboard" % [a.name, Game.army_size(a)])
		lines.append("")
		lines.append("[color=#8796ab]Click a ship to see who's aboard.[/color]")
		if not Game.arrivals.is_empty() or Game.dock_count() > 0:
			lines.append("")
			lines.append("[b]From your tracker[/b]: %d troopers waiting to ship" % Game.arrivals.size())
		if Game.tracker_path == "":
			lines.append("")
			lines.append("[color=#8796ab]Link your tracker export with Sync tracker so your real figures join the fight.[/color]")
		_side_body.text = "\n".join(lines)
		return
	_side_title.text = ship.name
	var lines := []
	for s in ship.squads:
		var head := "[b]%s[/b]" % s.name
		if s.get("phase", "") != "":
			head += " [color=#8796ab]Phase %s[/color]" % ("I" if s.phase == "p1" else "II")
		lines.append(head)
		for t in s.troopers:
			var r := Game.rank_info(t.rank)
			var tag := "[color=#%s]%s[/color] " % [r.c, r.short] if r.short != "" else ""
			var state := ""
			if t.get("in_infirmary", false):
				state = " [color=#6fd36f](infirmary)[/color]"
			elif t.get("wounded", false):
				state = " [color=#ff6060](wounded)[/color]"
			var role := " [color=#8796ab](%s)[/color]" % t.role if t.get("role", "") != "" else ""
			lines.append("   %s%s%s%s" % [tag, t.name, role, state])
	_side_body.text = "\n".join(lines)


# ================================================================ slots

func _on_slot(i: int) -> void:
	var s: Dictionary = Game.planets[planet_id].slots[i]
	for c in _popup_box.get_children():
		c.queue_free()
	if s.kind != "" and Game.econ.UPKEEP.has(s.kind):
		# Condition: buildings wear down when their upkeep isn't paid.
		var cond := float(s.get("cond", 100.0))
		if s.get("broken", false):
			_popup_box.add_child(UITheme.label("⚠ BROKEN: no supplies for its upkeep. It does nothing until rebuilt.", 15, UITheme.ACCENT, true))
			var rc: Array = Game.econ.repair_cost(s.kind, Game.planets[planet_id])
			_popup_box.add_child(UITheme.button("Rebuild  ·  %d cr · %d supplies" % rc, func():
				Game.message.emit(Game.econ.repair(planet_id, i))
				refresh()
				_on_slot(i)))
			_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
			_popup.visible = true
			return
		elif cond < 100.0:
			_popup_box.add_child(UITheme.label("Condition %d%%: upkeep was missed." % int(cond), 14, UITheme.GOLD))
			_popup_box.add_child(UITheme.button("Patch it up  ·  %d supplies" % int(ceil((100.0 - cond) / 10.0)), func():
				Game.message.emit(Game.econ.repair(planet_id, i))
				refresh()
				_on_slot(i)))
	match s.kind:
		"":
			_popup_box.add_child(UITheme.label("BUILD", 22, UITheme.ORANGE))
			for kind in Game.BUILDINGS:
				var info: Dictionary = Game.BUILDINGS[kind]
				var need := "%d cr · %d supplies" % [Game.build_cost(planet_id, kind), Game.econ.BUILD_SUPPLIES.get(kind, 0)]
				var part: String = Game.econ.BUILDING_PARTS.get(kind, "")
				if part != "":
					need += " · 1 %s" % Game.econ.PARTS[part].name
				var b := UITheme.button("%s  ·  %s" % [info.name, need], func():
					if Game.build(planet_id, i, kind):
						_popup.visible = false
					refresh())
				var why := Game.build_problem(planet_id, kind)
				b.disabled = why != ""
				_popup_box.add_child(b)
				_popup_box.add_child(UITheme.label(info.about + ("  Upkeep: %d supplies a day." % Game.econ.UPKEEP.get(kind, 0)) + (("  [%s]" % why) if why != "" else ""), 13, UITheme.MUTED, true))
		"infirmary":
			var beds := Game.infirmary_beds(s)
			var used := Game.infirmary_patients(s).size()
			_popup_box.add_child(UITheme.label("INFIRMARY  ·  %d/%d BEDS" % [used, beds], 20, UITheme.ORANGE))
			var wounded := Game.wounded_at(planet_id)
			if wounded.is_empty():
				_popup_box.add_child(UITheme.label("Nobody here is hurt right now. 👍", 15, UITheme.TEXT))
			for t in wounded:
				var wb := UITheme.button("Admit %s" % t.name, func():
					Game.admit(planet_id, i, t.uid)
					refresh()
					_on_slot(i))
				wb.disabled = used >= beds
				_popup_box.add_child(wb)
			if beds < 5:
				var ub := UITheme.button("Upgrade to 5 beds  ·  %d cr · 1 %s" % [Game.INFIRMARY_UPGRADE, Game.econ.PARTS.medical_suite.name], func():
					Game.upgrade_infirmary(planet_id, i)
					refresh()
					_on_slot(i))
				ub.disabled = Game.credits[Game.REPUBLIC] < Game.INFIRMARY_UPGRADE or Game.econ.parts_of("medical_suite") <= 0
				_popup_box.add_child(ub)
		"lab":
			var st: int = Game.lab.stations()
			_popup_box.add_child(UITheme.label("RESEARCH STATION", 20, UITheme.ORANGE))
			_popup_box.add_child(UITheme.label("Pte Vale's teams work here. You have %d working station%s: research runs %d%% faster. One station unlocks the Mk II projects, two unlock Mk III (up to four count for speed)." % [
				st, "" if st == 1 else "s", int(round((Game.lab.speed() - 1.0) * 100.0))], 13, UITheme.MUTED, true))
			var act: Dictionary = Game.lab.active()
			_popup_box.add_child(UITheme.label("Working on: %s, %s left." % [Research.NODES[act.id].name, GS.duration_text(Game.lab.research_left())] if not act.is_empty()
				else "No project running. Pick one in Research (top bar of the command room).", 15, UITheme.GOLD if not act.is_empty() else UITheme.TEXT, true))
		"factory":
			_popup_box.add_child(UITheme.label("SHIP FACTORY · SLIPWAY", 20, UITheme.ORANGE))
			_popup_box.add_child(UITheme.label("ARC-170s roll out on their own. Lay down one bigger hull at a time here.", 13, UITheme.MUTED, true))
			var job: Dictionary = s.get("job", {})
			if not job.is_empty():
				_popup_box.add_child(UITheme.label("Building %s · ready in %s" % [Game.HULLS[job.hull].name, GS.duration_text(float(job.ready_at) - GS._now())], 15, UITheme.GOLD, true))
			for h in Game.HULLS:
				var info: Dictionary = Game.HULLS[h]
				var hb := UITheme.button("%s  ·  %d credits  ·  %s" % [info.name, info.cost, GS.duration_text(info.hours * 3600.0)], func():
					Game.message.emit(Game.order_hull(planet_id, i, h))
					refresh()
					_on_slot(i))
				hb.disabled = not job.is_empty() or Game.credits[Game.REPUBLIC] < info.cost
				_popup_box.add_child(hb)
				_popup_box.add_child(UITheme.label(info.about, 12, UITheme.MUTED, true))
		_:
			return
	_popup_box.add_child(UITheme.button("Close", func(): _popup.visible = false))
	_popup.visible = true


# ================================================================ drawing

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_tick += delta
	if _globe_spin:
		_globe_spin.rotation.y += delta * 0.02
	if _tick >= 1.0:
		_tick = 0.0
		refresh()
	get_node("Drawer").queue_redraw()


func _ship_pos(i: int, count: int) -> Vector3:
	# x, y on screen and z = depth (negative = behind the planet)
	var ang := _t * 0.18 + i * TAU / maxi(1, count)
	return Vector3(CENTER.x + cos(ang) * 205.0, CENTER.y + sin(ang) * 62.0 - 10.0, sin(ang))


func _draw_planet(c: Control) -> void:
	var ships := Game.armies_at(planet_id, Game.REPUBLIC)
	_ship_hits.clear()
	for i in ships.size():
		var p := _ship_pos(i, ships.size())
		if p.z < 0:
			_draw_ship(c, ships[i], Vector2(p.x, p.y), 0.8)
	_draw_fighters(c, false)
	# Planet: glow, body, bands, terminator shade.
	var b := Terrain.biome(planet_id)
	var base := Color(b.ground[0])
	c.draw_circle(CENTER, PLANET_R + 22, Color(Color(b.horizon), 0.06))
	c.draw_circle(CENTER, PLANET_R + 10, Color(Color(b.horizon), 0.12))
	if _globe_vp and _globe_kind != "":
		var half := PLANET_R * GLOBE_VIEW
		c.draw_texture_rect(_globe_vp.get_texture(), Rect2(CENTER - Vector2(half, half), Vector2(half, half) * 2), false)
		_draw_front_ships(c, ships)
		return
	c.draw_circle(CENTER, PLANET_R, base)
	for k in 7:
		var y := -PLANET_R + (k + 0.5) * PLANET_R * 2 / 7.0
		var w := sqrt(maxf(0.0, PLANET_R * PLANET_R - y * y))
		var off := fmod(_t * 6.0 + k * 37.0, w * 2.0) - w
		var col := Color(b.ground[k % 3]).lerp(base, 0.4)
		c.draw_line(CENTER + Vector2(-w, y), CENTER + Vector2(w, y), Color(col, 0.55), 10.0)
		c.draw_circle(CENTER + Vector2(off, y), 12.0 + k % 3 * 5, Color(Color(b.ground[2]), 0.5))
	# Night side
	for k in 14:
		c.draw_circle(CENTER + Vector2(28 + k * 3, 0), PLANET_R - k * 2, Color(0, 0, 0, 0.045))
	c.draw_arc(CENTER, PLANET_R, 0, TAU, 96, Color(Color(b.horizon), 0.6), 2.5, true)
	_draw_front_ships(c, ships)


## ARC-170s from this world's factories fly a tighter, quicker loop.
func _draw_fighters(c: Control, front: bool) -> void:
	var n := Game.fighters_at(planet_id)
	if n == 0:
		return
	var shown := mini(n, 3)
	for i in shown:
		var ang := _t * 0.45 + i * 0.22
		var z := sin(ang)
		if (z >= 0) != front:
			continue
		var pos := CENTER + Vector2(cos(ang) * 168.0, sin(ang) * 44.0 + 18.0)
		var heading := Vector2(-sin(ang) * 168.0, cos(ang) * 44.0)
		_draw_ship3d(c, "arc%d" % i, "arc170", pos, heading, 1.0 if front else 0.75, 0.3)
	if front:
		var font := UITheme.font(400)
		c.draw_string(font, CENTER + Vector2(-60, PLANET_R + 48), "ARC-170 × %d" % n, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(UITheme.TEXT, 0.7))


func _draw_front_ships(c: Control, ships: Array) -> void:
	_draw_fighters(c, true)
	for i in ships.size():
		var p := _ship_pos(i, ships.size())
		if p.z >= 0:
			_draw_ship(c, ships[i], Vector2(p.x, p.y), 1.0)


const GLOBE_VIEW := 1.6   # the globe texture covers this many planet radii each way


## Renders the planet model into a small transparent viewport that the
## drawing code paints in the middle of the screen.
func _set_globe(kind: String) -> void:
	if kind == _globe_kind:
		return
	if _globe_vp:
		_globe_vp.queue_free()
		_globe_vp = null
	_globe_kind = ""
	if kind == "" or not ResourceLoader.exists(GLOBE_MODELS[kind]):
		return
	var model := Models.load_model([GLOBE_MODELS[kind]])
	if model == null:
		return
	_globe_kind = kind
	_globe_vp = SubViewport.new()
	var px := int(PLANET_R * GLOBE_VIEW * 2)
	_globe_vp.size = Vector2i(px, px)
	_globe_vp.transparent_bg = true
	_globe_vp.own_world_3d = true
	_globe_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_globe_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("26324a")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	_globe_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-15, -55, 0)
	sun.light_energy = 1.4
	_globe_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = GLOBE_VIEW * 2.0
	cam.position = Vector3(0, 0, 10)
	_globe_vp.add_child(cam)
	_globe_spin = Node3D.new()
	_globe_vp.add_child(_globe_spin)
	_globe_spin.add_child(model)
	# Fit the planet itself to radius 1: the mesh closest to the centre
	# (moons off to the side don't count; clouds around it are fine).
	var box := AABB()
	var best := INF
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var xf := mi.transform
		var node := mi.get_parent()
		while node != null and node != _globe_spin and node is Node3D:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		var d := b.get_center().length() / maxf(0.001, b.size.y)
		if d < best - 0.01 or (absf(d - best) <= 0.01 and b.size.y < box.size.y):
			best = d
			box = b
	if box.size == Vector3.ZERO:
		box = Models.bounds(model, Transform3D.IDENTITY)
	var k := 2.0 / maxf(0.001, minf(box.size.y, box.size.x))
	model.scale = Vector3.ONE * k
	model.position = -box.get_center() * k
	Models.play_loop(model, 0.1)


## Draws a ship as a little 3D render (Venator, the frigate Mixoo-1, ARC-170s),
## turned to face the way it's flying. Returns false if there's no model.
func _draw_ship3d(c: Control, key: String, kind: String, pos: Vector2, heading: Vector2, shade: float, scale: float = 1.0) -> bool:
	var e: Dictionary = _ship_vps.get(key, {})
	if e.is_empty():
		var model := Models.load_model(HoloMap.SHIP_MODELS.get(kind, []))
		if model == null and kind == "venator":
			model = Models.make_venator(1.6)
		elif model != null:
			var bb := Models.bounds(model, Transform3D.IDENTITY)
			var k := 1.6 / maxf(0.001, maxf(bb.size.x, bb.size.z))
			model.scale = Vector3.ONE * k
			model.position = -bb.get_center() * k
		if model == null:
			_ship_vps[key] = {"none": true}
			return false
		var vp := SubViewport.new()
		vp.size = SHIP_VP
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("8090a8")
		env.ambient_light_energy = 0.7
		var we := WorldEnvironment.new()
		we.environment = env
		vp.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, -55, 0)
		sun.light_energy = 1.3
		vp.add_child(sun)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.35
		cam.rotation_degrees.x = -SHIP_PITCH
		cam.position = Vector3(0, sin(deg_to_rad(SHIP_PITCH)), cos(deg_to_rad(SHIP_PITCH))) * 5.0
		vp.add_child(cam)
		var pivot := Node3D.new()
		vp.add_child(pivot)
		pivot.add_child(model)
		e = {"vp": vp, "pivot": pivot}
		_ship_vps[key] = e
	if e.has("none"):
		return false
	(e.pivot as Node3D).rotation.y = atan2(heading.x, heading.y / sin(deg_to_rad(SHIP_PITCH)))
	var tex: Texture2D = (e.vp as SubViewport).get_texture()
	var size := Vector2(SHIP_VP) * (0.75 + 0.25 * shade) * scale
	c.draw_texture_rect(tex, Rect2(pos - size / 2.0, size), false, Color(shade, shade, shade))
	return true


## Which way ship number i is moving along its on-screen orbit.
func _ship_heading(i: int, count: int) -> Vector2:
	var ang := _t * 0.18 + i * TAU / maxi(1, count)
	return Vector2(-sin(ang) * 205.0, cos(ang) * 62.0)


func _draw_ship(c: Control, a: Dictionary, pos: Vector2, shade: float) -> void:
	var col := Color("c8ccd4").darkened(1.0 - shade)
	var sel: bool = a.id == _selected_ship
	var ships := Game.armies_at(planet_id, Game.REPUBLIC)
	var kind: String = a.get("ship", "")
	var k3 := kind if kind == "venator" else "mixoo"
	var sc := 1.0 if kind == "venator" else 0.55
	if _draw_ship3d(c, "army%d" % a.id, k3, pos, _ship_heading(maxi(0, ships.find(a)), ships.size()), shade, sc):
		pass
	elif kind == "venator":
		# Wedge-shaped Star Destroyer, pointing right.
		var pts := PackedVector2Array([pos + Vector2(46, 0), pos + Vector2(-30, -18), pos + Vector2(-38, 0), pos + Vector2(-30, 18)])
		c.draw_colored_polygon(pts, col)
		c.draw_line(pos + Vector2(-30, 0), pos + Vector2(40, 0), Color("d64545").darkened(1.0 - shade), 2.0)
		c.draw_rect(Rect2(pos + Vector2(-26, -6), Vector2(10, 12)), col.darkened(0.3))
	else:
		var pts := PackedVector2Array([pos + Vector2(16, 0), pos + Vector2(-10, -7), pos + Vector2(-6, 0), pos + Vector2(-10, 7)])
		c.draw_colored_polygon(pts, Color("e9b824").darkened(1.0 - shade))
		c.draw_circle(pos + Vector2(-11, 0), 3, Color("7fd4ff"))
	if sel:
		c.draw_arc(pos, 52 if a.get("ship", "") == "venator" else 22, 0, TAU, 32, UITheme.GOLD, 2.0)
	var font := UITheme.font(400)
	c.draw_string(font, pos + Vector2(-30, 34), a.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(UITheme.TEXT, 0.8 * shade))
	_ship_hits.append({"id": a.id, "pos": pos, "r": 44.0 if a.get("ship", "") == "venator" else 20.0})


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for h in _ship_hits:
			if event.position.distance_to(h.pos) < h.r:
				_selected_ship = h.id if _selected_ship != h.id else -1
				_refresh_side()
				return
		_selected_ship = -1
		_refresh_side()
