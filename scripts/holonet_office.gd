class_name HolonetOffice
extends Control
## Chime's holonet office (Casper, Dec 18): every world's mood, propaganda and
## reputation, the Senate, and requisition trips, in one place. Laid out like
## Pte Vale's research desk: Chime on the left (a hologram while he's away on
## a trip), the page on the right.
##  WORLDS:        your worlds, how each feels about you and what that does;
##                 visits, holonet campaigns and a local voice.
##  UNCLAIMED:     worlds nobody holds yet: beam the word before you go.
##  SENATE:        Senate support, your standing and its perks, what moves
##                 it, and the holonet broadcasts (after Chime's first trip).
##  REQUISITIONS:  send Chime to Coruscant or Kamino and buy what they'll
##                 release (after the council).
## The rules live in holonet.gd, senate.gd and envoy.gd; this is only the
## screen.

signal talk_requested(id: String)
signal focus_requested(pid: String)

const GS := preload("res://scripts/game_state.gd")   # for its static helpers

const TIPS := [
	"Holonet desk, sir. How every world feels about us is my job now. Right-click anything in here and I'll explain it.",
	"A liked world pays more, sells cheaper and sends more supplies. A hated one protests, sabotages, and in the end hires droids against us.",
	"Campaigns run for a day on one world. I can handle two at once. Three, if somebody ever promotes me.",
	"A local voice is someone from the world who speaks up for us. Costs a bit once, and the world settles at Friendly instead of Calm.",
	"Unclaimed worlds are the cheap way to grow, sir. Beam the word first: a sympathetic world opens its gates in half the time and stays friendly.",
	"Every world we claim, every building and every happy world reaches the Senate. And the Senate decides what Coruscant gives us.",
]
const TIPS_PROMOTED := [
	"Lance Corporal Chime, holonet and requisitions. Still getting used to saying that, sir.",
	"Trusted standing with the Senate and up takes credits off every requisition. Favoured opens the command ship.",
	"Broadcasts reach the whole sector. Campaigns reach one world, but they go deeper.",
]

var mode := "worlds"          # worlds, outreach, senate, requisitions
var _pick := ""               # the world picked on the Worlds page
var _out_pick := ""
var _title: Label
var _tabs := {}
var _status: Label
var _body: VBoxContainer
var _who: Label
var _line: RichTextLabel
var _said: Speech           # Chime talking: types it, stops for breath, hums (v0.56)
var _view: SubViewport
var _chime: Node3D
var _chime_ghost: Node3D      # his hologram, while he's away
var _chime_look := ""
var _chime_holo := false
var _stage_tag: TalkTag
var _stage_note: Label
var _live := []               # callables run once a second (time left)
var _clock := 0.0
var _tip := 0
var _scroll := {}             # page -> scroll position, kept across rebuilds
var _scrolls := {}


# ================================================================ small drawn bits

## A world's reputation from -100 to 100, with the mood bands.
class RepBar extends Control:
	var value := 0
	var neutral := false

	func _init() -> void:
		custom_minimum_size = Vector2(200, 34)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := size.x
		var h := 12.0
		var y := 4.0
		var bands := [[-100, -50, UITheme.ACCENT], [-50, -20, UITheme.GOLD], [-20, 10, UITheme.MUTED], [10, 40, Color("b8d36a")], [40, 70, Color("6fd07a")], [70, 100, Color("3fe08a")]]
		if neutral:
			bands = [[-100, 0, UITheme.MUTED], [0, Holonet.SYMPATHETIC, Color("b8d36a")], [Holonet.SYMPATHETIC, 100, Color("6fd07a")]]
		for b in bands:
			var x0 := (float(b[0]) + 100.0) / 200.0 * w
			var x1 := (float(b[1]) + 100.0) / 200.0 * w
			draw_rect(Rect2(x0, y, x1 - x0 - 1.0, h), Color(b[2], 0.28))
		var zero := w * 0.5
		var vx := (float(value) + 100.0) / 200.0 * w
		var col: Color = LogisticsView._rep_col(value)
		draw_rect(Rect2(minf(zero, vx), y + 3, absf(vx - zero), h - 6), col)
		draw_line(Vector2(zero, y - 2), Vector2(zero, y + h + 2), Color(UITheme.TEXT, 0.5), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(vx - 6, y + h + 10), Vector2(vx + 6, y + h + 10), Vector2(vx, y + h + 2)]), col)
		var f := UITheme.font()
		draw_string(f, Vector2(0, y + h + 16), "-100", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.MUTED)
		draw_string(f, Vector2(w - 24, y + h + 16), "+100", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.MUTED)


## Senate support 0-100 with the standing steps.
class SupportMeter extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(300, 52)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := size.x
		var y := 6.0
		var h := 18.0
		draw_rect(Rect2(0, y, w, h), Color(0.05, 0.08, 0.13))
		var v := float(Senate.support()) / Senate.MAX
		draw_rect(Rect2(0, y, w * v, h), UITheme.GOLD)
		draw_rect(Rect2(0, y, w, h), Color(UITheme.LINE, 0.9), false, 1.0)
		var f := UITheme.font()
		for e in Senate.STANDING:
			var x := float(e[0]) / Senate.MAX * w
			if int(e[0]) > 0:
				draw_line(Vector2(x, y - 4), Vector2(x, y + h + 4), Color(UITheme.TEXT, 0.7), 2.0)
			var on: bool = Senate.support() >= int(e[0])
			draw_string(f, Vector2(x + 4, y + h + 18), String(e[1]), HORIZONTAL_ALIGNMENT_LEFT, w * 0.2 - 6, 11, UITheme.GOLD if on else UITheme.MUTED)


## One world in the list on the left of the Worlds page.
class WorldRow extends Button:
	var pid := ""
	var picked := false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(0, 58)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var p: Dictionary = Game.planets.get(pid, {})
		if p.is_empty():
			return
		var r: int = Game.econ.rep(p)
		var col: Color = LogisticsView._rep_col(r)
		var bg := Color(0.03, 0.06, 0.11, 0.96)
		if picked or is_hovered():
			bg = bg.lightened(0.08)
		draw_rect(Rect2(Vector2.ZERO, size), bg)
		draw_rect(Rect2(Vector2.ZERO, size), UITheme.ORANGE if picked else Color(UITheme.LINE, 0.6), false, 2.0 if picked else 1.0)
		draw_rect(Rect2(0, 0, 4, size.y), col)
		var f := UITheme.font()
		draw_string(f, Vector2(14, 23), String(p.name), HORIZONTAL_ALIGNMENT_LEFT, size.x - 120, 15, UITheme.TEXT)
		var mood := _mood(p)
		draw_string(f, Vector2(size.x - 110, 23), mood, HORIZONTAL_ALIGNMENT_RIGHT, 100, 13, col)
		var tags := []
		var c: Dictionary = p.get("campaign", {})
		if not c.is_empty():
			tags.append("Campaign: " + String(Holonet.CAMPAIGNS[c.id].name))
		if p.get("voice", false):
			tags.append("Local voice")
		if Holonet.sympathetic(p):
			tags.append("Sympathetic")
		if p.owner == Game.REPUBLIC and Holonet.calm(p) and c.is_empty():
			tags.append("Calm")
		draw_string(f, Vector2(14, 44), "  ·  ".join(tags) if not tags.is_empty() else String(p.get("region", "")), HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 11,
			UITheme.GOLD if not tags.is_empty() else UITheme.MUTED)
		# a small bar on the right
		var bw := 90.0
		var bx := size.x - bw - 10.0
		draw_rect(Rect2(bx, 38, bw, 5), Color(0.1, 0.13, 0.2))
		var mid := bx + bw * 0.5
		var vx := bx + (float(r) + 100.0) / 200.0 * bw
		draw_rect(Rect2(minf(mid, vx), 38, absf(vx - mid), 5), col)

	static func _mood(p: Dictionary) -> String:
		return "%s %+d" % [HolonetOffice.mood_name(p), Game.econ.rep(p)]


## Neutral worlds have opinions of the Republic, not moods.
static func mood_name(p: Dictionary) -> String:
	if p.owner == Game.NEUTRAL:
		var r: int = Game.econ.rep(p)
		if r >= Holonet.SYMPATHETIC:
			return "Sympathetic"
		if r > 0:
			return "Curious"
		if r < 0:
			return "Wary"
		return "Unaware"
	return Game.econ.rep_name(p)


# ================================================================ building

func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.9)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 36
	root.offset_right = -36
	root.offset_top = 24
	root.offset_bottom = -16
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	root.add_child(head)
	_title = UITheme.label("Holonet", 34, UITheme.ORANGE)
	_title.custom_minimum_size.x = 190
	head.add_child(_title)
	for k in [["worlds", "Worlds", "Your worlds: how each one feels about you, and what Chime can do about it."],
			["outreach", "Unclaimed", "Worlds nobody holds yet. Beam the word before you go and they open their gates faster."],
			["senate", "Senate", "Senate support: your standing on Coruscant, what moves it, and holonet broadcasts."],
			["requisitions", "Requisitions", "Send Chime to Coruscant or Kamino for ships, transports and bacta."],
			["kamino", "Kamino", "The long-range array: order fresh clones from Kamino with supplies, then send a ship to fetch them."]]:
		var tb := UITheme.button(k[1], func(): open(k[0]))
		tb.flat = true
		tb.set_meta("help", k[2])
		head.add_child(tb)
		_tabs[k[0]] = tb
	_status = UITheme.label("", 14, UITheme.GOLD)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_status)
	var close_b := UITheme.button("✕ Close", close)
	close_b.set_meta("help", "Back to the command room. Esc does the same.")
	head.add_child(close_b)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)

	# ---- left: Chime and what he has to say
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 318
	left.add_theme_constant_override("separation", 10)
	cols.add_child(left)
	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vpc.set_meta("help", "Chime runs the holonet desk. Click him to talk. While he's away on a trip he's here by hologram.")
	vpc.gui_input.connect(_stage_input)
	vpc.mouse_exited.connect(func(): _stage_tag.hide())
	left.add_child(vpc)
	_stage_tag = TalkTag.new()
	_stage_tag.hide()
	_stage_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vpc.add_child(_stage_tag)
	_stage_note = UITheme.label("", 13, Color(0.55, 0.8, 1.0), true)
	_stage_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_note.position = Vector2(12, 10)
	_stage_note.custom_minimum_size.x = 290
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	vpc.add_child(_view)
	vpc.add_child(_stage_note)
	_build_stage()
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), Color(UITheme.BLUE, 0.8), 14))
	box.custom_minimum_size.y = 214
	left.add_child(box)
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 6)
	box.add_child(bcol)
	_who = UITheme.label("", 17, UITheme.ORANGE)
	bcol.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = false
	_line.scroll_active = true
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 15)
	_line.add_theme_font_size_override("bold_font_size", 15)
	bcol.add_child(_line)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	bcol.add_child(brow)
	var nb := UITheme.button("Next tip ▸", _next_tip)
	nb.set_meta("help", "Hear the next tip.")
	brow.add_child(nb)
	var tk := UITheme.button("Talk to Chime", func(): talk_requested.emit(Holonet.WHO))
	tk.set_meta("help", "A proper conversation: his story, and whatever you want to ask.")
	brow.add_child(tk)

	# ---- right: the page
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	cols.add_child(_body)

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())


## A dark room with holonet-blue screens behind Chime's console.
func _build_stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.4, 0.5, 0.7)
	e.ambient_light_energy = 0.6
	env.environment = e
	_view.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.0
	_view.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0, 2.4, -1.6)
	rim.light_color = Color(0.35, 0.65, 1.0)
	rim.light_energy = 2.4
	rim.omni_range = 5.0
	_view.add_child(rim)
	var spot := SpotLight3D.new()
	spot.light_color = Color(0.75, 0.85, 1.0)
	spot.light_energy = 3.0
	spot.spot_range = 6.0
	spot.spot_angle = 22.0
	_view.add_child(spot)
	spot.position = Vector3(0, 3.2, 1.2)
	spot.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	# Holonet screens: flat blue panels with scan lines.
	for k in 3:
		var x: float = [-1.15, 0.0, 1.15][k]
		var scr := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.95, 0.6)
		scr.mesh = qm
		scr.material_override = Models.glow(Color(0.25, 0.55, 1.0) if k != 1 else Color(1.0, 0.6, 0.2), 0.35)
		scr.position = Vector3(x, 2.05 if k == 1 else 1.85, -1.7 - absf(x) * 0.15)
		_view.add_child(scr)
		for j in 4:
			var ln := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.7 - 0.12 * j, 0.018, 0.01)
			ln.mesh = lm
			ln.material_override = Models.glow(Color(0.7, 0.9, 1.0), 0.8)
			ln.position = scr.position + Vector3(-0.05 * j, 0.18 - 0.11 * j, 0.01)
			_view.add_child(ln)
	var sill := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(5.0, 0.025, 0.02)
	sill.mesh = sm
	sill.material_override = Models.glow(Color(0.3, 0.6, 1.0), 0.6)
	sill.position = Vector3(0, 0.35, -1.7)
	_view.add_child(sill)
	var cam := Camera3D.new()
	cam.fov = 40
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 1.3), Vector3(0, 1.48, 0), Vector3.UP)
	_place_chime()


## Chime himself: in the room, or a hologram while he's away on a trip.
## Two rigs, swapped by visibility (rebuilt only when his look changes).
func _place_chime() -> void:
	var look := Cast.look_of(Holonet.WHO)
	var holo := Envoy.away(Holonet.WHO)
	if look != _chime_look:
		for r in [_chime, _chime_ghost]:
			if r != null:
				r.queue_free()
		_chime = TrooperRig.create(1.8, Color.WHITE, look, false)
		_chime.stage(Holonet.WHO)   # Casper's idle clip (v0.34), hologram too
		_view.add_child(_chime)
		_chime_ghost = TrooperRig.create(1.8, Color.WHITE, look, false)
		_chime_ghost.stage(Holonet.WHO)
		_view.add_child(_chime_ghost)
		var m := Models.glow(Color(0.45, 0.75, 1.0), 0.55)
		for mi in _chime_ghost.find_children("*", "MeshInstance3D", true, false):
			var g := mi as MeshInstance3D
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g.mesh != null:
				for i in g.mesh.get_surface_count():
					g.set_surface_override_material(i, m)
		_chime_look = look
	_chime.visible = not holo
	_chime_ghost.visible = holo
	_chime_holo = holo


# ================================================================ open / close

func open(which := "") -> void:
	if which != "":
		mode = which
	if not _page_open(mode):
		mode = "worlds"
	var first := not visible
	show()
	move_to_front()
	_rebuild()
	if first:
		say(_tips()[_tip % _tips().size()])


## Straight to one world (planet panel, Logistics).
func open_world(pid: String) -> void:
	var p: Dictionary = Game.planets.get(pid, {})
	if p.is_empty():
		open()
		return
	if p.owner == Game.NEUTRAL:
		_out_pick = pid
		open("outreach")
		say(Holonet.opener(p))
	else:
		_pick = pid
		open("worlds")
		say("%s, sir. %s" % [p.name, Holonet.opener(p)])


func close() -> void:
	hide()
	if _said != null:
		_said.stop()


func _page_open(m: String) -> bool:
	if m in ["senate", "requisitions"]:
		return Envoy.unlocked()
	if m == "kamino":
		return Kamino.page_open()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	if _said != null:
		_said.tick(delta)
	if _chime != null:
		var yaw := 6.0 + sin(Time.get_ticks_msec() * 0.0004) * 4.0
		_chime.rotation_degrees.y = yaw
		_chime_ghost.rotation_degrees.y = yaw
	_clock += delta
	if _clock >= 1.0:
		_clock = 0.0
		for f in _live:
			if (f as Callable).is_valid():
				f.call()


func say(text: String) -> void:
	_said = Speech.type_out(_line, Holonet.WHO, text)
	Sfx.play("text_blip")


func _tips() -> Array:
	return TIPS + TIPS_PROMOTED if Envoy.promoted(Holonet.WHO) else TIPS


func _next_tip() -> void:
	_tip += 1
	say(_tips()[_tip % _tips().size()])


func _stage_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_stage_tag.show_for(Holonet.WHO, Game.has_new_talk(Holonet.WHO))
		_stage_tag.reset_size()
		_stage_tag.position = (event as InputEventMouseMotion).position + Vector2(14, -_stage_tag.size.y - 6)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Envoy.away(Holonet.WHO):
			say("[i]The hologram flickers.[/i] I'm a bit busy on %s, sir. Talk properly when I'm back?" % _dest_name())
		else:
			talk_requested.emit(Holonet.WHO)


func _dest_name() -> String:
	var d := Envoy.dest()
	return String(Game.planets[d].name) if Game.planets.has(d) else "the trip"


# ================================================================ pages

func _rebuild() -> void:
	for k in _scrolls:
		if is_instance_valid(_scrolls[k]):
			_scroll[k] = (_scrolls[k] as ScrollContainer).scroll_vertical
	_scrolls.clear()
	_live.clear()
	for c in _body.get_children():
		c.queue_free()
	_place_chime()
	var info := Cast.info(Holonet.WHO)
	_who.text = "%s · %s" % [String(info.get("short", "Chime")), String(info.get("role", "Holonet desk")).to_lower()]
	_stage_note.text = ("Away: %s. Here by hologram." % _where_text()) if Envoy.away(Holonet.WHO) else ""
	_title.text = {"worlds": "Worlds", "outreach": "Unclaimed", "senate": "Senate", "requisitions": "Requisitions", "kamino": "Kamino"}[mode]
	for k in _tabs:
		var tb: Button = _tabs[k]
		tb.visible = _page_open(k)
		UITheme.tab_style(tb, k == mode)
		if k == "requisitions" and k != mode and (Envoy.there() or not Envoy.state().get("orders", []).is_empty()):
			tb.add_theme_color_override("font_color", UITheme.GOLD)
		if k == "senate" and k != mode and Envoy.has_news(Holonet.WHO):
			tb.add_theme_color_override("font_color", UITheme.GOLD)
		if k == "kamino" and k != mode and (Kamino.waiting() > 0 or Kamino.array() == "offered"):
			tb.add_theme_color_override("font_color", UITheme.GOLD)
	_status.text = ("Senate support %d · %s" % [Senate.support(), Senate.standing()]) if Envoy.unlocked() else ""
	_status.set_meta("help", Senate.summary())
	match mode:
		"worlds":
			_worlds_page()
		"outreach":
			_outreach_page()
		"senate":
			_senate_page()
		"requisitions":
			_requisitions_page()
		"kamino":
			_kamino_page()
	Sfx.wire_buttons(_body)


func _scroller(key: String, into: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	into.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	sc.add_child(col)
	_scrolls[key] = sc
	var keep: int = int(_scroll.get(key, 0))
	if keep > 0:
		sc.ready.connect(func(): sc.set_deferred("scroll_vertical", keep))
		sc.call_deferred("set", "scroll_vertical", keep)
	return col


func _section(into: Control, title: String, help := "") -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), Color(UITheme.LINE, 0.7), 12))
	if help != "":
		p.set_meta("help", help)
	into.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	p.add_child(col)
	var t := UITheme.label(title, 12, UITheme.BLUE)
	t.add_theme_font_override("font", UITheme.kfont())
	col.add_child(t)
	return col


func _key_value(grid: GridContainer, key: String, value: String, col: Color) -> void:
	var k := UITheme.label(key, 11, UITheme.MUTED)
	k.add_theme_font_override("font", UITheme.kfont())
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(k)
	var v := UITheme.label(value, 14, col, true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(v)


func _price(credits: int, supplies: int) -> String:
	var bits := []
	if credits > 0:
		bits.append("%d cr" % credits)
	if supplies > 0:
		bits.append("%d supplies" % supplies)
	return ", ".join(bits) if not bits.is_empty() else "free"


## A button that says why it's off, and makes Chime say his piece on hover.
func _act_button(text: String, why: String, chime: String, on_press: Callable) -> Button:
	var b := UITheme.button(text if why == "" else "%s  ·  %s" % [text, why], on_press)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = why != ""
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if chime != "":
		b.set_meta("help", "Chime: \"%s\"" % chime)
		b.mouse_entered.connect(func():
			if _said != null:
				_said.finish()      # (a look over the buttons is quiet)
			_line.text = "[color=#f08a24]Chime:[/color] %s" % chime)
	return b


func _do(result: String) -> void:
	say(result)
	Sfx.play("ui_confirm")
	_rebuild()


func _ago(at: float) -> String:
	var d := GS._now() - at
	if d < 120.0:
		return "just now"
	return "%s ago" % GS.duration_text(d)


# ---------------------------------------------------------------- worlds

func _worlds_page() -> void:
	var ids: Array = Holonet.mine()
	if ids.is_empty():
		_body.add_child(UITheme.label("You hold no worlds right now. Claim one and Chime gets to work.", 16, UITheme.MUTED, true))
		return
	ids.sort_custom(func(a, b): return Game.econ.rep(Game.planets[a]) < Game.econ.rep(Game.planets[b]))
	if _pick == "" or not _pick in ids:
		_pick = ids[0]   # the unhappiest world first: that's where Chime is needed
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	_body.add_child(cols)
	# the list
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 330
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	left.add_child(UITheme.label("%d worlds · campaigns %d / %d" % [ids.size(), Holonet.running().size(), Holonet.slots()], 13, UITheme.MUTED))
	var list := _scroller("world_list", left)
	list.add_theme_constant_override("separation", 6)
	for pid in ids:
		var row := WorldRow.new()
		row.pid = pid
		row.picked = pid == _pick
		row.set_meta("help", "%s: %s. Click for what Chime can do here." % [Game.planets[pid].name, mood_name(Game.planets[pid])])
		row.pressed.connect(func():
			_pick = pid
			say("%s, sir. %s" % [Game.planets[pid].name, Holonet.opener(Game.planets[pid])])
			_rebuild())
		list.add_child(row)
	# the world
	var right := _scroller("world_detail", cols)
	_world_detail(right, _pick)


func _world_detail(into: VBoxContainer, pid: String) -> void:
	var p: Dictionary = Game.planets[pid]
	var E = Game.econ
	var r: int = E.rep(p)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	into.add_child(head)
	var nm := UITheme.label(String(p.name), 26, UITheme.ORANGE)
	head.add_child(nm)
	var md := UITheme.label("%s (%+d)" % [E.rep_name(p), r], 20, LogisticsView._rep_col(r))
	md.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(md)
	var fb := UITheme.button("Show on map", func(): focus_requested.emit(pid))
	fb.set_meta("help", "Close the office and fly the holotable camera to this world.")
	head.add_child(fb)
	var bar := RepBar.new()
	bar.value = r
	bar.set_meta("help", "Reputation from -100 to +100. Rebellious below -50, Hostile below -20, Uneasy, Calm from 10, Friendly from 40, Loyal from 70.")
	into.add_child(bar)

	# what it does
	var fx := _section(into, "What their mood does", "Liked worlds pay more, sell cheaper and send more supplies. Hated ones protest, sabotage and hire droids.")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx.add_child(grid)
	for e in Holonet.effects(p):
		_key_value(grid, e[0], e[1], e[2])

	# campaigns
	var cs := _section(into, "Holonet campaign", "A day of work on one world. Chime runs %d at once (one more once he's a Lance Corporal)." % Holonet.SLOTS)
	var c := Holonet.campaign_of(p)
	if not c.is_empty():
		var info: Dictionary = Holonet.CAMPAIGNS[c.id]
		cs.add_child(UITheme.label(String(info.name), 18, UITheme.GOLD))
		cs.add_child(UITheme.label(String(info.about), 13, UITheme.MUTED, true))
		var pb := UITheme.bar("gold", 16)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cs.add_child(pb)
		var tl := UITheme.label("", 13, UITheme.TEXT)
		cs.add_child(tl)
		var upd := func() -> void:
			if not is_instance_valid(pb) or Holonet.campaign_of(p).is_empty():
				return
			var total := float(info.hours) * 3600.0
			var left := maxf(0.0, float(c.until) - GS._now())
			pb.value = 100.0 * (1.0 - left / total)
			tl.text = "Reputation +%d so far  ·  %s left" % [int(c.get("got", 0)), GS.duration_text(left)]
		upd.call()
		_live.append(upd)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		cs.add_child(row)
		for id in Holonet.CAMPAIGNS:
			var info: Dictionary = Holonet.CAMPAIGNS[id]
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UITheme.box(UITheme.BLUE_DEEP, Color(UITheme.BLUE, 0.5), 6, 10))
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(card)
			var cc := VBoxContainer.new()
			cc.add_theme_constant_override("separation", 4)
			card.add_child(cc)
			cc.add_child(UITheme.label(String(info.name), 16, UITheme.TEXT))
			var ab := UITheme.label(String(info.about), 12, UITheme.MUTED, true)
			ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cc.add_child(ab)
			var why := Holonet.campaign_problem(pid, id)
			var b := _act_button("Start · %d cr" % E.price(int(info.credits), p), why, String(info.chime), func(): _do(Holonet.start_campaign(pid, id)))
			cc.add_child(b)

	# visits
	var vs := _section(into, "Visits", "One-off things to do on this world. Each has its own wait before you can do it again.")
	for id in Holonet.ACTIONS:
		var t: Dictionary = Holonet.ACTIONS[id]
		var why := Holonet.action_problem(pid, id)
		var text := "%s  ·  %s  ·  reputation +%d" % [t.name, _price(E.price(int(t.credits), p), int(t.supplies)), int(t.rep)]
		vs.add_child(_act_button(text, why, String(t.chime), func(): _do(Holonet.act(pid, id))))

	# local voice
	var lv := _section(into, "Local voice", "Someone from the world who speaks up for you. Once per world: its mood settles at Friendly instead of Calm.")
	if p.get("voice", false):
		lv.add_child(UITheme.label("%s speaks for the Republic here. The mood settles at Friendly." % Holonet.voice_name(pid), 15, Color("6fd07a"), true))
	else:
		lv.add_child(_act_button("Hire %s as a local voice · %d cr" % [Holonet.voice_name(pid), int(Holonet.VOICE.credits)], Holonet.voice_problem(pid),
			"%s runs a cantina on %s and everybody listens to her. Or him. The file's smudged. Either way, people listen." % [Holonet.voice_name(pid), p.name],
			func(): _do(Holonet.hire_voice(pid))))

	# recent
	var log: Array = p.get("rep_log", [])
	if not log.is_empty():
		var rs := _section(into, "Recently", "What changed this world's mood lately.")
		for e in log:
			var n := int(e.n)
			rs.add_child(UITheme.label("%+d  %s  ·  %s" % [n, String(e.why), _ago(float(e.at))], 14, Color("6fd07a") if n > 0 else UITheme.ACCENT))


# ---------------------------------------------------------------- unclaimed worlds

func _outreach_page() -> void:
	var col := _scroller("outreach", _body)
	var intro := _section(col, "Why bother", "Unclaimed worlds: the cheap way to grow.")
	intro.add_child(UITheme.label("Unclaimed worlds have no fleets to beat. Park a ship there and set it to siege, and it's yours: +%d Senate support for every world you claim, more for every building you put on it. Beam the word first and a sympathetic world (%d or more) opens its gates in half the time, and remembers you kindly." % [Senate.CLAIM, Holonet.SYMPATHETIC], 14, UITheme.TEXT, true))
	if Senate.sympathy():
		var left := float(Senate.state().get("sympathy_until", 0.0)) - GS._now()
		intro.add_child(UITheme.label("Call to the Outer Rim is on the air: every unclaimed world is sympathetic for %s more." % GS.duration_text(left), 14, UITheme.GOLD, true))
	var ids: Array = Holonet.unclaimed()
	if ids.is_empty():
		col.add_child(UITheme.label("No unclaimed worlds left in reach. Everything out there belongs to someone.", 15, UITheme.MUTED, true))
		return
	var lanes := {}
	for pid in ids:
		var rt: Dictionary = Game.find_route(Game.HOME, pid, true)
		lanes[pid] = rt.get("path", []).size() if not rt.is_empty() else 99
	ids.sort_custom(func(a, b): return int(lanes[a]) < int(lanes[b]))
	var list := _section(col, "Worlds nobody holds (%d)" % ids.size(), "Nearest first. Opinion is what they think of the Republic: Unaware, Wary, Curious, Sympathetic.")
	for pid in ids:
		var p: Dictionary = Game.planets[pid]
		var r: int = Game.econ.rep(p)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var nm := UITheme.label(String(p.name), 16, UITheme.ORANGE if pid == _out_pick else UITheme.TEXT)
		nm.custom_minimum_size.x = 150
		row.add_child(nm)
		var far := UITheme.label(("%d lane%s" % [int(lanes[pid]), "" if int(lanes[pid]) == 1 else "s"]) if int(lanes[pid]) < 99 else "no route", 13, UITheme.MUTED)
		far.custom_minimum_size.x = 70
		far.set_meta("help", "Hyperspace lanes from %s." % Game.planets[Game.HOME].name)
		row.add_child(far)
		var op := UITheme.label("%s %+d" % [mood_name(p), r], 14, Color("6fd07a") if Holonet.sympathetic(p) or Senate.sympathy() else (Color("b8d36a") if r > 0 else UITheme.MUTED))
		op.custom_minimum_size.x = 130
		row.add_child(op)
		var bar := RepBar.new()
		bar.neutral = true
		bar.value = r
		bar.custom_minimum_size = Vector2(150, 30)
		row.add_child(bar)
		var why := Holonet.outreach_problem(pid)
		var b := _act_button("%s · %d cr" % [Holonet.OUTREACH.name, int(Holonet.OUTREACH.credits)], why, String(Holonet.OUTREACH.chime), func():
			_out_pick = pid
			_do(Holonet.outreach(pid)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var fb := UITheme.button("Map", func(): focus_requested.emit(pid))
		fb.set_meta("help", "Close the office and fly the holotable camera to %s." % p.name)
		row.add_child(fb)


# ---------------------------------------------------------------- the Senate

func _senate_page() -> void:
	var col := _scroller("senate", _body)
	var top := _section(col, "Senate support", "What the Senate thinks of your command. Chime spends it on requisitions; your standing takes credits off them.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top.add_child(row)
	var big := UITheme.label("%d" % Senate.support(), 46, UITheme.GOLD)
	row.add_child(big)
	var sc := VBoxContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sc)
	sc.add_child(UITheme.label(Senate.standing(), 22, UITheme.ORANGE))
	sc.add_child(UITheme.label(Senate.standing_about(), 14, UITheme.TEXT, true))
	var nxt := Senate.next_standing()
	if not nxt.is_empty():
		sc.add_child(UITheme.label("%d more for %s." % [int(nxt[0]) - Senate.support(), String(nxt[1])], 13, UITheme.MUTED))
	var meter := SupportMeter.new()
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(meter)

	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 12)
	col.add_child(two)
	var how := _section(two, "What moves it", "Events that change Senate support.")
	how.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 2)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.add_child(g)
	var rows := [["+%d" % Senate.CLAIM, "Claim an unclaimed world"]]
	for k in Senate.EVENTS:
		var e: Array = Senate.EVENTS[k]
		rows.append(["%+d" % int(e[0]), String(e[1]).replace("{planet}", "a world").replace("{general}", "a Separatist general").replace("{admiral}", "an admiral")])
	rows.append(["±1", "Every 6 hours: Loyal worlds +1, Friendly +½, Hostile −½, Rebellious −1"])
	rows.append(["−5", "Lose a Venator"])
	rows.append(["−1", "Every 6 hours above %d: the Senate has a short memory" % int(Senate.COOL_ABOVE)])
	for rr in rows:
		g.add_child(UITheme.label(rr[0], 14, Color("6fd07a") if not String(rr[0]).begins_with("-") and not String(rr[0]).begins_with("−") else UITheme.ACCENT))
		var wl := UITheme.label(rr[1], 13, UITheme.TEXT, true)
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(wl)
	var rec := _section(two, "Recently", "The last changes to your Senate support.")
	rec.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var log: Array = Senate.state().get("log", [])
	if log.is_empty():
		rec.add_child(UITheme.label("Nothing yet.", 14, UITheme.MUTED))
	for e in log:
		var n := float(e.n)
		rec.add_child(UITheme.label("%s%s  %s  ·  %s" % ["+" if n >= 0.0 else "", ("%d" % int(round(n))) if absf(n) >= 1.0 else ("%.1f" % n), String(e.why), _ago(float(e.at))], 13,
			Color("6fd07a") if n >= 0.0 else UITheme.ACCENT, true))

	var bc := _section(col, "Holonet broadcasts", "Sector-wide broadcasts Chime puts on the air for the Senate's Information Office.")
	if not Envoy.propaganda():
		bc.add_child(UITheme.label("The Senate's Information Office hasn't heard of Dawnbreaker Company yet. Chime will sort that out on his first trip to Coruscant or Kamino.", 14, UITheme.MUTED, true))
		return
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	bc.add_child(cards)
	for id in Senate.BROADCASTS:
		var b: Dictionary = Senate.BROADCASTS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.box(UITheme.BLUE_DEEP, Color(UITheme.BLUE, 0.5), 6, 10))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 4)
		card.add_child(cc)
		cc.add_child(UITheme.label(String(b.name), 16, UITheme.TEXT))
		var ab := UITheme.label(String(b.about), 12, UITheme.MUTED, true)
		ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(ab)
		cc.add_child(_act_button("Broadcast · %s" % _price(int(b.credits), int(b.supplies)), Senate.broadcast_problem(id), String(b.chime), func(): _do(Senate.broadcast(id))))


# ---------------------------------------------------------------- requisitions

func _where_text() -> String:
	var s := Envoy.state()
	var w := _dest_name()
	match String(s.state):
		"out":
			if int(s.get("ship_id", -1)) >= 0:
				return "on Mixoo-1, heading for %s" % w
			return "on a freighter to %s, %s to go" % [w, GS.duration_text(maxf(0.0, float(s.get("arrive_at", 0.0)) - GS._now()))]
		"there":
			return "at the requisition office on %s" % w
		"back":
			if int(s.get("ship_id", -1)) >= 0:
				return "on Mixoo-1, coming home from %s" % w
			return "on a freighter home from %s, %s to go" % [w, GS.duration_text(maxf(0.0, float(s.get("back_at", 0.0)) - GS._now()))]
	return "in the hub"


func _requisitions_page() -> void:
	var col := _scroller("requisitions", _body)
	var s := Envoy.state()
	var st := _section(col, "Where's Chime", "Chime goes in person: a private can't speak for you, a lance corporal can.")
	var wl := UITheme.label("L/Cpl Chime is %s." % _where_text(), 18, UITheme.GOLD if Envoy.there() else UITheme.TEXT, true)
	st.add_child(wl)
	if String(s.state) in ["out", "back"]:
		_live.append(func():
			if is_instance_valid(wl):
				wl.text = "L/Cpl Chime is %s." % _where_text())
	match String(s.state):
		"home":
			st.add_child(UITheme.label("Send him to Coruscant for warships or to Kamino for transports and bacta. Mixoo-1 is quick but leaves the front while he's away; a supply freighter is slower.", 14, UITheme.MUTED, true))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			st.add_child(row)
			for w in Envoy.WORLDS:
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", UITheme.box(UITheme.BLUE_DEEP, Color(UITheme.BLUE, 0.5), 6, 10))
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(card)
				var cc := VBoxContainer.new()
				cc.add_theme_constant_override("separation", 5)
				card.add_child(cc)
				cc.add_child(UITheme.label(String(Game.planets[w].name), 18, UITheme.ORANGE))
				var names := []
				for o in Envoy.offers(w):
					names.append(String(o.name))
				cc.add_child(UITheme.label(", ".join(names), 13, UITheme.MUTED, true))
				var m := Game.mixoo_ship()
				var mb := _act_button("Send on Mixoo-1", "" if not m.is_empty() else "Mixoo-1 isn't free", "", func(): _do(Envoy.send(w, "ship")))
				cc.add_child(mb)
				cc.add_child(_act_button("Send by freighter · about %s" % GS.duration_text(Envoy.freighter_secs(w)), "", "", func(): _do(Envoy.send(w, "freighter"))))
		"there":
			var dest := Envoy.dest()
			var offs := _section(col, "The %s requisition office" % String(Game.planets[dest].name),
				"Credits and supplies pay for it; Senate support decides whether they'll say yes (need) and some of it gets used up (uses).")
			if Senate.discount() > 0.0:
				offs.add_child(UITheme.label("Your standing (%s) takes %d%% off the credits." % [Senate.standing(), int(round(Senate.discount() * 100.0))], 13, UITheme.GOLD))
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 8)
			offs.add_child(grid)
			for o in Envoy.offers(dest):
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", UITheme.box(UITheme.BLUE_DEEP, Color(UITheme.GOLD if o.get("replacement", false) else UITheme.BLUE, 0.5), 6, 10))
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(card)
				var cc := VBoxContainer.new()
				cc.add_theme_constant_override("separation", 4)
				card.add_child(cc)
				cc.add_child(UITheme.label(String(o.name) + ("  ·  Replacement" if o.get("replacement", false) else ""), 16, UITheme.GOLD if o.get("replacement", false) else UITheme.TEXT))
				cc.add_child(UITheme.label(String(o.about), 12, UITheme.MUTED, true))
				var price := _price(int(o.credits), int(o.supplies))
				if int(o.get("full", o.credits)) > int(o.credits):
					price += " (was %d cr)" % int(o.full)
				var terms := "%s  ·  needs %d support%s%s" % [price, int(o.need), (", uses %d" % int(o.cost)) if int(o.cost) > 0 else "",
					("  ·  ready in %s" % GS.duration_text(float(o.hours) * 3600.0)) if float(o.get("hours", 0.0)) > 0.0 else "  ·  right away"]
				cc.add_child(UITheme.label(terms, 13, UITheme.TEXT, true))
				var oid := String(o.id)
				cc.add_child(_act_button("Requisition", Envoy.problem(o), "", func(): _do(Envoy.buy(oid))))
			var hb := _act_button("Done here: bring Chime home", "", "", func(): _do(Envoy.come_home()))
			col.add_child(hb)
		_:
			pass
	var orders: Array = s.get("orders", [])
	if not orders.is_empty():
		var os := _section(col, "On order", "What you've requisitioned and when it's ready. Ships wait at the world they came from; troops go to your home garrison.")
		for o in orders:
			var l := UITheme.label("", 14, UITheme.TEXT)
			os.add_child(l)
			var upd := func() -> void:
				if is_instance_valid(l):
					l.text = "%s  ·  at %s  ·  ready in %s" % [String(o.name), String(Game.planets[String(o.at)].name), GS.duration_text(maxf(0.0, float(o.ready_at) - GS._now()))]
			upd.call()
			_live.append(upd)


# ---------------------------------------------------------------- kamino

## The long-range array on the Mixoo-1 (Casper, Dec 18): order fresh clones
## from Kamino with supplies; any ship of yours at Kamino picks them up.
func _kamino_page() -> void:
	var col := _scroller("kamino", _body)
	var arr := _section(col, "Long-range array", "Chime's array on the Mixoo-1: the only way to reach Kamino from the front.")
	match Kamino.array():
		"offered":
			arr.add_child(UITheme.label("Chime has the salvage for it. The rest is %s, and about %s of work." % [_price(Kamino.ARRAY_CREDITS, Kamino.ARRAY_SUPPLIES), GS.duration_text(Kamino.ARRAY_HOURS * 3600.0)], 14, UITheme.TEXT, true))
			arr.add_child(_act_button("Build the array", Kamino.build_problem(), "Up a ladder with a hydrospanner. My favourite.", func(): _do(Kamino.build_array())))
		"building":
			var l := UITheme.label("", 14, UITheme.GOLD, true)
			arr.add_child(l)
			var upd := func() -> void:
				if is_instance_valid(l):
					l.text = "Chime is rigging it now: online in %s." % GS.duration_text(maxf(0.0, float(Kamino.state().ready_at) - GS._now()))
			upd.call()
			_live.append(upd)
		"online":
			arr.add_child(UITheme.label("Online. Kamino is listening.", 14, Color("6fd07a")))
	if not Kamino.online():
		return
	var od := _section(col, "Order clones", "Each clone costs supplies. They're ready on Kamino an hour later, and they all come aboard as infantry.")
	od.add_child(UITheme.label("%d supplies a trooper, ready on Kamino %s after you order. They all arrive as infantry in the 77th's armour." % [Kamino.CLONE_SUPPLIES, GS.duration_text(Kamino.READY_HOURS * 3600.0)], 14, UITheme.TEXT, true))
	od.add_child(UITheme.label("Once they're aboard, the crew can train them in any class you've unlocked: the Perks tab in the lockers." if Training.any_open() else "The crew can train them in other classes once you've unlocked some. Ask around for handbooks.", 14, UITheme.MUTED, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	od.add_child(row)
	for n in [1, 2, 4, Kamino.MAX_ORDER]:
		var k: int = n
		var b := _act_button("Order %d  ·  %d supplies" % [k, k * Kamino.CLONE_SUPPLIES], Kamino.order_problem(k), "", func(): _do(Kamino.order(k)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	var wait := _section(col, "At Kamino", "Fresh troopers wait at Kamino until one of your ships comes for them. Any ship will do; she takes as many as she has room for.")
	for o in Kamino.state().orders:
		var l := UITheme.label("", 14, UITheme.TEXT)
		wait.add_child(l)
		var upd := func() -> void:
			if is_instance_valid(l):
				l.text = "%d on order  ·  ready in %s" % [int(o.n), GS.duration_text(maxf(0.0, float(o.ready_at) - GS._now()))]
		upd.call()
		_live.append(upd)
	if Kamino.waiting() > 0:
		wait.add_child(UITheme.label("%d ready and waiting for a ship." % Kamino.waiting(), 15, UITheme.GOLD))
		wait.add_child(_act_button("Show Kamino on the holotable", "", "", func(): focus_requested.emit(Kamino.WORLD)))
	elif Kamino.state().orders.is_empty():
		wait.add_child(UITheme.label("Nobody waiting.", 14, UITheme.MUTED))
