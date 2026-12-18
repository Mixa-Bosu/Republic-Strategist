class_name TrooperPanel
extends PanelContainer
## One clone, up close (Casper, Dec 17). Slides in from the right of the
## Armoury and stops short of Lt. Rook, who keeps talking you through it.
## Shows: his 3D model (with his LEGO picture in the corner), name, rank and
## the next one, his role, and his story: the battles he's fought, plus
## notes you can write yourself.

signal closed

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const SLIDE := 0.28

var _t := {}
var _view: SubViewport
var _rig: TrooperRig
var _spin := 0.0
var _drag := false
var _info: VBoxContainer
var _lego: TextureRect
var _lego_box: PanelContainer
var _model_box: SubViewportContainer
var _tween: Tween
var _rest_x := 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.985), UITheme.BLUE, 14))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)

	# ---- left: the 3D model, with his LEGO photo in the corner
	_model_box = SubViewportContainer.new()
	_model_box.stretch = true
	_model_box.custom_minimum_size = Vector2(300, 0)
	_model_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_model_box.set_meta("help", "His 3D model. Drag to turn him around. The small picture is the LEGO figure from your tracker.")
	_model_box.gui_input.connect(_model_input)
	row.add_child(_model_box)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_model_box.add_child(_view)
	_build_stage()
	_lego_box = PanelContainer.new()
	_lego_box.add_theme_stylebox_override("panel", UITheme.kpanel(Color(0.14, 0.26, 0.44), 4))
	_lego_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lego_box.position = Vector2(8, 8)
	_model_box.add_child(_lego_box)
	var lcol := VBoxContainer.new()
	lcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_theme_constant_override("separation", 0)
	_lego_box.add_child(lcol)
	_lego = TextureRect.new()
	_lego.custom_minimum_size = Vector2(92, 92)
	_lego.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lego.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_lego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_child(_lego)
	var cap := UITheme.label("LEGO FIG", 10, UITheme.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_child(cap)

	# ---- right: who he is and what he's done
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	scroll.add_child(_info)


func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.025, 0.05)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.7)
	e.ambient_light_energy = 0.65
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
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 0.9
	cm.height = 0.04
	disc.mesh = cm
	disc.material_override = Models.mat(Color(0.05, 0.07, 0.1), 0.2, 0.6)
	disc.position.y = -0.02
	_view.add_child(disc)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.88
	tor.outer_radius = 0.93
	ring.mesh = tor
	ring.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.8)
	_view.add_child(ring)
	var cam := Camera3D.new()
	cam.fov = 32
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.15, 3.7), Vector3(0, 0.92, 0), Vector3.UP)


## Show a clone. e = {"t": trooper, "squad": name, "army": army or {}}.
func show_trooper(e: Dictionary, rect: Rect2) -> void:
	_t = e.t
	if _rig:
		_rig.queue_free()
	_rig = TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(_t), true)
	_rig.anim_set = "loco"   # rifle at ease from Casper's pack (v0.34)
	_spin = deg_to_rad(15)
	_rig.rotation.y = _spin
	_view.add_child(_rig)
	var pic := String(_t.get("pic", ""))
	_lego_box.visible = pic != ""
	_lego.texture = Portraits.of(_t) if pic != "" else null
	_fill(e)
	# Slide in from the right edge of the screen.
	position = Vector2(get_viewport_rect().size.x + 20, rect.position.y)
	size = rect.size
	_rest_x = rect.position.x
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position:x", _rest_x, SLIDE)
	Sfx.play("text_blip")


func close() -> void:
	if not visible:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "position:x", get_viewport_rect().size.x + 20, SLIDE * 0.8)
	_tween.tween_callback(func():
		visible = false
		if _rig:
			_rig.queue_free()
			_rig = null)
	closed.emit()


func _model_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and _drag and _rig:
		_spin += event.relative.x * 0.012
		_rig.rotation.y = _spin


func _fill(e: Dictionary) -> void:
	for c in _info.get_children():
		c.queue_free()
	var t: Dictionary = e.t
	var r := Ranks.info(t.rank)
	var top := HBoxContainer.new()
	_info.add_child(top)
	var nm := UITheme.label(String(t.name).to_upper(), 34, UITheme.ORANGE)
	nm.add_theme_font_override("font", UITheme.kfont())
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	top.add_child(nm)
	var x := UITheme.button("✕", close)
	x.set_meta("help", "Back to the roster. Esc does the same.")
	top.add_child(x)
	var sub := []
	if String(t.get("num", "")) != "":
		sub.append(String(t.num))
	if e.get("squad", "") != "":
		sub.append(String(e.squad))
	if not e.get("army", {}).is_empty():
		sub.append(String(e.army.name))
	if not sub.is_empty():
		_info.add_child(UITheme.label("  ·  ".join(sub), 13, UITheme.MUTED))
	if t.has("fell"):
		_info.add_child(UITheme.label("KILLED IN ACTION  ·  %s" % t.fell.p, 16, UITheme.ACCENT))
	elif t.get("in_infirmary", false):
		_info.add_child(UITheme.label("In the infirmary, mending", 14, Color("6fd18b")))
	elif t.get("wounded", false):
		_info.add_child(UITheme.label("Wounded: get him to an Infirmary or a med bay", 14, UITheme.ACCENT))

	# Rank now and next.
	var ranks := HBoxContainer.new()
	ranks.add_theme_constant_override("separation", 12)
	_info.add_child(ranks)
	ranks.add_child(_stat("RANK", String(r.n), Color(r.c) if t.rank != "private" else UITheme.TEXT,
		"His rank now. Promotions come from battle experience.", String(t.rank)))
	var nx: Array = Game.next_rank(t) if not t.has("fell") else []
	var nbox := _stat("NEXT RANK", String(Ranks.info(nx[0]).n) if not nx.is_empty() else "Top of the ladder", UITheme.GOLD,
		"Earn XP in ground battles: 1 for fighting, 1 for a win, 1 per droid. Copy promotions into your tracker from the Promotions tab.",
		String(nx[0]) if not nx.is_empty() else "")
	if not nx.is_empty():
		var b := UITheme.bar("gold", 12)
		b.value = 100.0 * float(nx[1]) / maxf(1.0, float(nx[2]))
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nbox.get_child(0).add_child(b)
		nbox.get_child(0).add_child(UITheme.label("XP %d / %d" % [nx[1], nx[2]], 11, UITheme.MUTED))
	ranks.add_child(nbox)
	# Role.
	var role := String(t.get("role", ""))
	var ci := Classes.info(Classes.of(t))
	var rbox := _stat("CLASS", String(ci.name), Color(ci.col),
		"His class, from his role in your tracker (no role = Infantry). See Armoury > Classes for every perk tree.")
	if role != "" and role.to_lower() != String(ci.name).to_lower():
		rbox.get_child(0).add_child(UITheme.label(role, 11, UITheme.MUTED))
	ranks.add_child(rbox)

	# Class and perk tree (Casper, round 15): one perk per rank.
	if not t.get("hero", false) and not t.get("droid", false):
		_info.add_child(_heading("CLASS & PERKS"))
		_info.add_child(_class_section(e))

	# Bodygroups, like inspecting a clone in Garry's Mod (Casper).
	if TrooperRig.look_for(t).begins_with("clone_unassigned") and not t.has("fell"):
		_info.add_child(_heading("ARMOUR & BODYGROUPS"))
		_info.add_child(_bodygroups(t))

	# His story: the battles he's fought, then your notes.
	_info.add_child(_heading("SERVICE RECORD"))
	var hist: Array = t.get("battles", [])
	_info.add_child(UITheme.label(_summary(t, hist), 15, UITheme.TEXT, true))
	for i in range(hist.size() - 1, maxi(-1, hist.size() - 13), -1):
		var h: Dictionary = hist[i]
		var bits := ["Victory" if h.won else "Defeat"]
		if int(h.get("kills", 0)) > 0:
			bits.append("%d droid%s down" % [h.kills, "" if int(h.kills) == 1 else "s"])
		if h.get("kia", false):
			bits.append("[color=#e05a5a]killed in action[/color]")
		elif h.get("hurt", false):
			bits.append("[color=#e9b824]wounded[/color]")
		var line := RichTextLabel.new()
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.add_theme_font_size_override("normal_font_size", 14)
		line.add_theme_font_size_override("bold_font_size", 14)
		line.text = "[color=#4f9ae8]▸[/color] [b]%s[/b]  ·  %s  [color=#8d9bb0]%s[/color]" % [h.p, ", ".join(bits), _ago(float(h.get("at", 0.0)))]
		_info.add_child(line)
	_info.add_child(_heading("YOUR NOTES"))
	var notes := TextEdit.new()
	notes.custom_minimum_size = Vector2(0, 110)
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	notes.placeholder_text = "Write his backstory here: where he came from, what he's like, the nickname the squad gave him..."
	notes.text = String(t.get("notes", ""))
	notes.add_theme_font_size_override("font_size", 14)
	notes.set_meta("help", "Your own backstory for this clone. Saved with your campaign.")
	notes.text_changed.connect(func():
		t.notes = notes.text
		Game.queue_save())
	_info.add_child(notes)


func _bodygroups(t: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.set_meta("help", "Change his kit, like the bodygroups in Garry's Mod. Armour picks the model (Auto follows his class); the parts after it are what that model has. Sergeants and up get officer gear by rank. Saved with your campaign; he wears it in battle too.")
	_fill_bodygroups(col, t)
	return col


## One row: a label, then whatever goes after it.
func _body_row(col: Control, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	var l := UITheme.label(text, 13, UITheme.MUTED)
	l.custom_minimum_size.x = 92
	row.add_child(l)
	return row


## A "◀ value ▶" cycler through a list of [value, label].
func _body_cycler(col: Control, t: Dictionary, text: String, key: String, list: Array) -> void:
	var row := _body_row(col, text)
	var cyc := func(step: int):
		var cur = Bodygroups.of(t)[key] if key != "armour" else String(t.get("body", {}).get("armour", ""))
		var i := 0
		for k in list.size():
			if list[k][0] == cur:
				i = k
		_set_body(t, key, list[(i + step + list.size()) % list.size()][0], col)
	row.add_child(UITheme.button("◀", cyc.bind(-1)))
	var v := UITheme.label("", 14, UITheme.TEXT)
	v.custom_minimum_size.x = 150 if key == "armour" else 110
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.set_meta("list", [key, list])
	row.add_child(v)
	row.add_child(UITheme.button("▶", cyc.bind(1)))


func _fill_bodygroups(col: Control, t: Dictionary) -> void:
	for c in col.get_children():
		c.queue_free()
	var kit := Bodygroups.kit_of(t)
	var parts := Bodygroups.parts(kit)
	# Armour: the kit's model (Auto = the one his class wears).
	var auto_kit := Bodygroups.auto_kit(t)
	var all := Bodygroups.kits()
	var kits := [["", "Auto: " + String(all[auto_kit].label)]]
	for k in all:
		if all[k].get("pick", true):
			kits.append([k, String(all[k].label)])
	_body_cycler(col, t, "Armour", "armour", kits)
	if not kit.begins_with("hc_"):
		_body_cycler(col, t, "Markings" if not Bodygroups.has_paints(kit) else "Paint", "marks", Bodygroups.marks_list(kit, t))
	# Choice rows: buttons for each value.
	# Hunker never takes his helmet off (the burn), so no helmet row for him.
	var locked: bool = Cast.info(String(t.get("cast", ""))).get("helmet_locked", false)
	var rows := [] if locked else [["Helmet", "helmet", [["On", true], ["Off", false]]]]
	if parts.has("binos"):
		rows.append(["Binoculars", "binos", [["None", "none"], ["Down", "down"], ["Up", "up"]]])
	if parts.has("range"):
		rows.append(["Rangefinder", "range", [["None", "none"], ["Up", "up"], ["Down", "down"]]])
	for key in ["shoulder", "back"]:
		if parts.has(key):
			var opts := []
			for v in parts[key]:
				opts.append([String(Bodygroups.VALUE_LABELS.get(v, v)), v])
			rows.append([String(Bodygroups.LABELS[key]), key, opts])
	for r in rows:
		var row := _body_row(col, String(r[0]))
		for opt in r[2]:
			var b := UITheme.button(String(opt[0]), func(): _set_body(t, String(r[1]), opt[1], col))
			b.set_meta("opt", [r[1], opt[1]])
			row.add_child(b)
	# On/off parts, three to a line.
	var toggles := []
	for key in ["kama", "comms", "visor", "pads", "plate", "antenna", "holster", "straps", "chest", "kilt", "pouch", "clip", "sash"]:
		if parts.has(key):
			toggles.append(key)
	if not toggles.is_empty():
		var row := _body_row(col, "Gear")
		row.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.get_child(0).custom_minimum_size.y = 34
		row.get_child(0).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		row.add_child(grid)
		for key in toggles:
			var b := UITheme.button(String(Bodygroups.LABELS[key]), func(): _set_body(t, key, not Bodygroups.of(t)[key], col))
			b.set_meta("opt", [key, true])
			grid.add_child(b)
	# Haircut and facial hair: arrows through the list (helmet off to see them).
	# The ARC kit only has the regulation cut and no facial hair.
	var arc := Bodygroups.base_kit(kit) == "arc"
	var hair: Array = Bodygroups.HAIR if not arc else [["hair", "Regulation"], ["", "Bald"]]
	if not locked:
		_body_cycler(col, t, "Hair", "hair", hair)
		if not arc:
			_body_cycler(col, t, "Facial hair", "face", Bodygroups.FACE)
	var reset := UITheme.button("RESET TO HIS RANK'S KIT", func():
		var keep := {}
		for k in ["hair", "face"]:
			if t.get("body", {}).has(k):
				keep[k] = t.body[k]
		t.body = keep
		t.erase("kit")
		Game.queue_save()
		_swap_model()
		_fill_bodygroups(col, t))
	reset.set_meta("help", "Back to the parts his class and rank give him (keeps his haircut). Promotions add officer gear automatically.")
	col.add_child(reset)
	_refresh_bodygroups(col, t)


func _set_body(t: Dictionary, key: String, value, col: Control) -> void:
	# Only the parts he changed are saved; the rest follow his class and rank.
	var body: Dictionary = t.get("body", {}).duplicate()
	body.erase("pack")   # older saves: backpack yes/no (now "back")
	if t.get("body", {}).has("pack") and not body.has("back"):
		body.back = "pack" if t.body.pack else "none"
	if key == "armour" and String(value) == "":
		body.erase("armour")
	else:
		body[key] = value
	if key in ["binos", "range", "comms", "visor", "pads"] and not value in ["none", false]:
		body.helmet = true      # these sit on the helmet
	if key == "comms" and value == true:
		body.visor = true       # the comms piece hangs off the sun visor (Casper)
	if key == "visor" and value == false and Bodygroups.of(t).comms:
		body.comms = false      # no visor, no comms
	if key == "pouch" and value == true and String(body.get("shoulder", Bodygroups.of(t).shoulder)) == "none":
		var opts: Array = Bodygroups.parts(Bodygroups.kit_of(t)).get("shoulder", [])
		if opts.size() > 1:
			body.shoulder = opts[1]   # the ammo pouch hangs off the pauldron (Casper)
	if key in ["hair", "face"] and not Cast.info(String(t.get("cast", ""))).get("helmet_locked", false):
		body.helmet = false     # take it off so you can see the haircut
	t.body = body
	t.erase("kit")
	Game.queue_save()
	_swap_model()
	if key == "armour":
		_fill_bodygroups(col, t)
	else:
		_refresh_bodygroups(col, t)


func _refresh_bodygroups(col: Control, t: Dictionary) -> void:
	var cur := Bodygroups.of(t)
	for b in col.find_children("*", "Button", true, false):
		if not b.has_meta("opt"):
			continue
		var o: Array = b.get_meta("opt")
		var on: bool = cur[o[0]] == o[1]
		b.add_theme_color_override("font_color", UITheme.ORANGE if on else UITheme.TEXT)
		b.add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.12), 8) if on else UITheme.btn_box(8))
	for l in col.find_children("*", "Label", true, false):
		if not l.has_meta("list"):
			continue
		var m: Array = l.get_meta("list")
		var v = cur[m[0]] if m[0] != "armour" else String(t.get("body", {}).get("armour", ""))
		for e in m[1]:
			if e[0] == v:
				l.text = String(e[1])


## Rebuild the 3D model after a bodygroup change, keeping how he's turned.
func _swap_model() -> void:
	if _rig:
		_rig.queue_free()
	_rig = TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(_t), true)
	_rig.rotation.y = _spin
	_view.add_child(_rig)
	Sfx.play("text_blip")


## The story his record tells, in a sentence or two.
func _summary(t: Dictionary, hist: Array) -> String:
	if hist.is_empty():
		return "No battles yet. His story starts with his first fight."
	var wins := 0
	var kills := 0
	var hurt := 0
	for h in hist:
		wins += 1 if h.won else 0
		kills += int(h.get("kills", 0))
		hurt += 1 if h.get("hurt", false) else 0
	var first: Dictionary = hist[0]
	var out := "First saw action at %s. " % first.p
	if hist.size() == 1:
		out += "One battle so far"
	else:
		var since := hist.size() - 1
		out += "%d battle%s since, %d of them won" % [since, "" if since == 1 else "s", wins - (1 if first.won else 0)]
	out += ", %d droid%s down." % [kills, "" if kills == 1 else "s"]
	if hurt == 1:
		out += " Wounded once and came back."
	elif hurt > 1:
		out += " Wounded %d times and came back every time." % hurt
	if t.has("fell"):
		out += " Fell at %s. Remembered." % t.fell.p
	elif kills >= 15:
		out += " The droids know his name by now."
	return out


func _ago(at: float) -> String:
	if at <= 0.0:
		return ""
	var d := GS._now() - at
	if d < 3600.0:
		return "just now" if d < 120.0 else "%d min ago" % int(d / 60.0)
	if d < 86400.0:
		return "%d h ago" % int(d / 3600.0)
	return "%d days ago" % int(d / 86400.0)


func _class_section(e: Dictionary) -> Control:
	var t: Dictionary = e.t
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var cls := Classes.of(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	if Classes.can_pick(t):
		# Clones without a tracker role: choose their class here.
		var pick := func(step: int):
			var i := Classes.READY.find(Classes.of(t))
			t.cls = Classes.READY[wrapi(i + step, 0, Classes.READY.size())]
			Sfx.play("ui_click")
			Game.queue_save()
			_fill(e)
		var l := UITheme.button("◀", func(): pick.call(-1))
		l.set_meta("help", "Change his class. Perks belong to a class: switching keeps them for if he switches back.")
		row.add_child(l)
		var nm := UITheme.label(String(Classes.info(cls).name).to_upper(), 17, Color(Classes.info(cls).col))
		nm.custom_minimum_size.x = 170
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(nm)
		var r := UITheme.button("▶", func(): pick.call(1))
		r.set_meta("help", l.get_meta("help"))
		row.add_child(r)
	else:
		row.add_child(UITheme.label(String(Classes.info(cls).name).to_upper(), 17, Color(Classes.info(cls).col)))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var n := Classes.unspent(t)
	var note := "%d perk%s ready to unlock" % [n, "" if n == 1 else "s"] if n > 0 \
		else ("Next perk at %s" % Ranks.info(Classes.PERK_RANKS[Classes.owned(t).size()]).n if Classes.is_ready(cls) and Classes.owned(t).size() < 3 and not t.has("fell") else "")
	row.add_child(UITheme.label(note, 13, UITheme.GOLD if n > 0 else UITheme.MUTED))
	var tree := PerkTree.make(cls, t, false)
	tree.unlocked.connect(func(_i): _fill(e))
	col.add_child(tree)
	return col


func _heading(text: String) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var l := UITheme.label(text, 15, UITheme.BLUE)
	l.add_theme_font_override("font", UITheme.kfont())
	col.add_child(l)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.LINE, 0.5)
	rule.custom_minimum_size = Vector2(0, 1)
	col.add_child(rule)
	return col


## The biggest font size (max..min) at which the label's text fits its
## width. Still too long at min (Warrant Officer on a small screen): split
## onto two lines. Only the text and font size change, never the width
## (clip_text), so this can't feed back into another resize.
static func _fit_font(l: Label, max_px: int, min_px: int) -> void:
	if l.size.x <= 0.0:
		return
	var full := String(l.get_meta("full", l.text))
	l.set_meta("full", full)
	var f := l.get_theme_font("font")
	var widest := func(text: String, px: int) -> float:
		var w := 0.0
		for line in text.split("\n"):
			w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
		return w
	var text := full
	var fs := max_px
	while fs > min_px and widest.call(text, fs) > l.size.x:
		fs -= 1
	if widest.call(text, fs) > l.size.x and full.contains(" "):
		# Two lines, split at the space nearest the middle.
		var best := -1
		for i in full.length():
			if full[i] == " " and (best < 0 or absi(i - full.length() / 2) < absi(best - full.length() / 2)):
				best = i
		text = full.substr(0, best) + "\n" + full.substr(best + 1)
		fs = max_px
		while fs > min_px and widest.call(text, fs) > l.size.x:
			fs -= 1
	if l.text != text:
		l.text = text
	if l.get_theme_font_size("font_size") != fs:
		l.add_theme_font_size_override("font_size", fs)


func _stat(title: String, value: String, col: Color, help: String, rank := "") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.07, 0.13, 0.9), Color(UITheme.LINE, 0.5), 5, 10))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("help", help)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	p.add_child(c)
	c.add_child(UITheme.label(title, 11, UITheme.MUTED))
	var v := UITheme.label(value, 19, col)
	v.add_theme_font_override("font", UITheme.kfont())
	v.clip_text = true
	v.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.tooltip_text = value
	# Long names shrink to fit their card instead of getting cut off (v0.21).
	v.resized.connect(func(): _fit_font(v, 19, 13))
	# Rank cards get the tracker's insignia beside the name (Casper, v0.21).
	if rank != "" and Ranks.icon(rank) != null:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		c.add_child(row)
		row.add_child(Ranks.badge(rank, 26))
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(v)
	else:
		c.add_child(v)
	return p
