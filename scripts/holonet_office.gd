class_name HolonetOffice
extends Control
## Chime's holonet office: every world's mood, propaganda and reputation, the
## Senate, and requisition trips, in one place. Laid out like Pte Vale's research
## desk: Chime's hologram on the left, the page on the right.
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

const STANCE := [["unarmed_idle", 11.0, 19.0], ["walk/one_hip", 9.0, 15.0]]      # (PoseFlow.ways)
const TIPS := [
	"Holonet desk, sir. How every world feels about us is my job now. Right-click anything in here and I'll explain it.",
	"A liked world pays more, sells cheaper and sends more supplies. A hated one protests, sabotages, and in the end hires droids against us.",
	"Campaigns run for a day on one world. I can handle two at once. Three, if somebody ever promotes me.",
	"A local voice is someone from the world who speaks up for us. Costs a bit once, and the world settles at Friendly instead of Calm.",
	"Unclaimed worlds are the cheap way to grow, sir. Beam the word first: a sympathetic world opens its gates in half the time and remembers what we told them.",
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
var _tabs := {}
var _status: Label
var _body: VBoxContainer
var _who: Label
var _line: RichTextLabel
var _said: Speech           # Chime talking: types it, stops for breath, hums
var _chime: RegimentOffice.Caller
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
		custom_minimum_size = Vector2(200, 38)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := size.x
		var h := 10.0
		var y := 5.0
		var bands := [[-100, -50, UITheme.ACCENT], [-50, -20, UITheme.GOLD], [-20, 10, UITheme.MUTED], [10, 40, Color("b8d36a")], [40, 70, Color("6fd07a")], [70, 100, Color("3fe08a")]]
		if neutral:
			bands = [[-100, 0, UITheme.MUTED], [0, Holonet.SYMPATHETIC, Color("b8d36a")], [Holonet.SYMPATHETIC, 100, Color("6fd07a")]]
		for b in bands:
			var x0 := (float(b[0]) + 100.0) / 200.0 * w
			var x1 := (float(b[1]) + 100.0) / 200.0 * w
			draw_style_box(UITheme.slab(Color(b[2], 0.28)), Rect2(x0, y, x1 - x0 - 2.0, h))
		var zero := w * 0.5
		var vx := (float(value) + 100.0) / 200.0 * w
		var col: Color = LogisticsView._rep_col(value)
		if value != 0:
			draw_style_box(UITheme.slab(col), Rect2(minf(zero, vx), y, absf(vx - zero), h))
		draw_line(Vector2(zero, y - 3), Vector2(zero, y + h + 3), Color(UITheme.TEXT, 0.6), 1.5, true)
		draw_colored_polygon(PackedVector2Array([Vector2(vx - 6, y + h + 11), Vector2(vx + 6, y + h + 11), Vector2(vx, y + h + 3)]), col)
		var f := UITheme.font()
		draw_string(f, Vector2(0, y + h + 18), "-100", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.MUTED)
		draw_string(f, Vector2(w - 40, y + h + 18), "+100", HORIZONTAL_ALIGNMENT_RIGHT, 40, 13, UITheme.MUTED)


## Senate support 0-100 with the standing steps.
class SupportMeter extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(300, 48)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var w := size.x
		var y := 6.0
		var h := 12.0
		draw_style_box(UITheme.slab(Color(UITheme.LINE, 0.2), 4), Rect2(0, y, w, h))
		var v := float(Senate.support()) / Senate.MAX
		if v > 0.0:
			draw_style_box(UITheme.slab(UITheme.LINE, 4), Rect2(0, y, w * v, h))
		var f := UITheme.font()
		for e in Senate.STANDING:
			var x := float(e[0]) / Senate.MAX * w
			if int(e[0]) > 0:
				draw_line(Vector2(x, y - 4), Vector2(x, y + h + 4), Color(UITheme.TEXT, 0.7), 1.5, true)
			var on: bool = Senate.support() >= int(e[0])
			draw_string(f, Vector2(x + (4 if int(e[0]) > 0 else 0), y + h + 19), String(e[1]), HORIZONTAL_ALIGNMENT_LEFT, w * 0.2 - 6, 14, UITheme.TEXT if on else UITheme.MUTED)


## One world in the list on the left of the Worlds page.
class WorldRow extends Button:
	func _init(p: Dictionary, picked: bool) -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(0, 58)
		var idle := UITheme.btn_box()
		idle.bg_color = Color(UITheme.BLUE_DEEP, 0.4)
		idle.border_color = Color(UITheme.BLUE, 0.55)
		for st in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(st, UITheme.hot_box() if picked else (idle if st == "normal" else UITheme.hover_box()))
		var r: int = Game.econ.rep(p)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 0)
		UITheme.fill(col)
		col.offset_left = 12
		col.offset_right = -12
		add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var name := UITheme.label(String(p.name), 16)
		name.add_theme_font_override("font", UITheme.font(600))
		top.add_child(name)
		var mood := UITheme.label("%s %+d" % [HolonetOffice.mood_name(p), r], 14, LogisticsView._rep_col(r))
		top.add_child(mood)
		var low := HBoxContainer.new()
		low.add_theme_constant_override("separation", 10)
		col.add_child(low)
		var tags := _tags(p)
		var sub := UITheme.label("  ·  ".join(tags) if not tags.is_empty() else String(p.get("region", "")), 14, UITheme.LINE if not tags.is_empty() else UITheme.MUTED)
		low.add_child(sub)
		for l: Label in [name, sub]:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(80, 5)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.draw.connect(func():
			bar.draw_style_box(UITheme.slab(Color(UITheme.LINE, 0.2)), Rect2(Vector2.ZERO, bar.size))
			var x := (float(r) + 100.0) / 200.0 * bar.size.x
			if r != 0:
				bar.draw_style_box(UITheme.slab(LogisticsView._rep_col(r)), Rect2(minf(bar.size.x * 0.5, x), 0, absf(x - bar.size.x * 0.5), bar.size.y)))
		low.add_child(bar)
		for c: Control in [col, top, name, mood, low, sub, bar]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	static func _tags(p: Dictionary) -> Array:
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
		return tags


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
	bg.color = Color(UITheme.BG, 0.94)
	UITheme.fill(bg)
	add_child(bg)

	var root := VBoxContainer.new()
	UITheme.fill(root)
	root.offset_left = 36
	root.offset_right = -36
	root.offset_top = 22
	root.offset_bottom = -18
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	root.add_child(head)
	head.add_child(UITheme.title("Holonet", 34))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tabs)
	for k in [["worlds", "Worlds", "Reputation and campaigns per world"],
			["outreach", "Unclaimed", "Neutral worlds. Broadcast first: faster to claim."],
			["senate", "Senate", "Senate support and holonet broadcasts"],
			["requisitions", "Requisitions", "Requisitions: ships, transports, bacta. Chime travels to Coruscant or Kamino."],
			["kamino", "Kamino", "Clone orders from Kamino. Cost: supplies. Pickup: any ship."]]:
		var tb := UITheme.button(k[1], func(): open(k[0]))
		tb.focus_mode = Control.FOCUS_NONE
		tb.set_meta("help", k[2])
		tabs.add_child(tb)
		_tabs[k[0]] = tb
	_status = UITheme.label("", 16, UITheme.MUTED)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	head.add_child(_status)
	var close_b := UITheme.key_button("Esc", "Close", close)
	close_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_b)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)
	_build_chime(cols)

	# ---- right: the page
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	cols.add_child(_body)

	Sfx.wire_buttons(self)
	Game.changed.connect(func():
		if visible:
			_rebuild())
	visibility_changed.connect(func():
		if not visible:
			_chime.wake(false))


## The left side: Chime over his projector, and what he has to say.
func _build_chime(into: Control) -> void:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 318
	left.add_theme_constant_override("separation", 18)
	into.add_child(left)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.set_meta("help", "Chime, holonet desk. Click: talk")
	stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage.gui_input.connect(_stage_input)
	stage.mouse_exited.connect(func(): _stage_tag.hide())
	left.add_child(stage)
	_chime = RegimentOffice.Caller.new()
	_chime.whole = true
	UITheme.fill(_chime)
	stage.add_child(_chime)
	_stage_note = UITheme.label("", 14, UITheme.LINE, true)
	_stage_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_note.set_anchors_preset(Control.PRESET_TOP_WIDE)
	stage.add_child(_stage_note)
	_stage_tag = TalkTag.new()
	_stage_tag.hide()
	_stage_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_stage_tag)

	var box := PanelContainer.new()
	var look := UITheme.speech_box(14, UITheme.PANEL)
	box.add_theme_stylebox_override("panel", look)
	box.resized.connect(func(): look.point_at(SpeechShape.UP, Vector2(box.size.x * 0.5, -99.0), box))
	box.custom_minimum_size.y = 204
	left.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	_who = UITheme.label("", 15, UITheme.MUTED)
	_who.add_theme_font_override("font", UITheme.font(600))
	col.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = false
	_line.scroll_active = true
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 16)
	_line.add_theme_font_size_override("bold_font_size", 16)
	col.add_child(_line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UITheme.icon_button("right", "Next tip", _next_tip, 16))
	row.add_child(UITheme.icon_button("comm", "Talk to Chime", func(): talk_requested.emit(Holonet.WHO), 18))


# ================================================================ open / close

func open(which := "") -> void:
	if which != "":
		mode = which
	if not _page_open(mode):
		mode = "worlds"
	var first := not visible
	show()
	move_to_front()
	_chime.wake(true)
	_chime.show_man(Cast.look_of(Holonet.WHO), STANCE)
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
		_chime.talking = _said.typing()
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
		_body.remove_child(c)
		c.queue_free()
	_chime.calm = 0.16 if Envoy.away(Holonet.WHO) else 0.0      # (a long way for the picture)
	var info := Cast.info(Holonet.WHO)
	_who.text = "%s · %s" % [String(info.get("short", "Chime")), String(info.get("role", "Holonet desk")).to_lower()]
	_stage_note.text = ("Away: %s" % _where_text()) if Envoy.away(Holonet.WHO) else ""
	for k in _tabs:
		var tb: Button = _tabs[k]
		tb.visible = _page_open(k)
		UITheme.tab_style(tb, k == mode)
		UITheme.badge(tb, k != mode and _waits(k))
	_status.text = ("Senate support %d · %s" % [Senate.support(), Senate.standing()]) if Envoy.unlocked() else ""
	_status.set_meta("help", Senate.summary())
	if is_visible_in_tree():
		Sfx.visit_music("kamino" if mode == "kamino" else "", self)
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


## Is there something for you on this page?
func _waits(page: String) -> bool:
	match page:
		"requisitions":
			return Envoy.there() or not Envoy.state().get("orders", []).is_empty()
		"senate":
			return Envoy.has_news(Holonet.WHO)
		"kamino":
			return Kamino.waiting() > 0 or Kamino.array() == "offered"
	return false


func _scroller(key: String, into: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	into.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	UITheme.scroll_into(sc, col)
	_scrolls[key] = sc
	var keep: int = int(_scroll.get(key, 0))
	if keep > 0:
		sc.ready.connect(func(): sc.set_deferred("scroll_vertical", keep))
		sc.call_deferred("set", "scroll_vertical", keep)
	return col


func _section(into: Control, title: String, help := "") -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 14))
	if help != "":
		p.set_meta("help", help)
	into.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	p.add_child(col)
	col.add_child(UITheme.title(title, 18))
	return col


func _key_value(grid: GridContainer, key: String, value: String, col: Color) -> void:
	var k := UITheme.label(key, 15, UITheme.MUTED)
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(k)
	var v := UITheme.label(value, 15, col, true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(v)


func _price(credits: int, supplies: int) -> String:
	var bits := []
	if credits > 0:
		bits.append("%d cr" % credits)
	if supplies > 0:
		bits.append("%d supplies" % supplies)
	return ", ".join(bits) if not bits.is_empty() else "free"


## "Reputation: +4. Time: 24 hours." with a line for each fact.
func _lines(facts: String) -> String:
	return facts.trim_suffix(".").replace(". ", "\n")


## A button on its own: as wide as its words, not as the page.
func _alone(b: Button) -> Button:
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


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
			_line.text = chime)
	return b


func _do(what: Callable) -> void:
	say(String(Game.deal(what, "ui_confirm")))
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
		_body.add_child(UITheme.label("Worlds held: none", 16, UITheme.MUTED, true))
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
	left.add_child(UITheme.label("Worlds: %d · Campaigns: %d/%d" % [ids.size(), Holonet.running().size(), Holonet.slots()], 15, UITheme.MUTED))
	var list := _scroller("world_list", left)
	list.add_theme_constant_override("separation", 6)
	for pid in ids:
		var row := WorldRow.new(Game.planets[pid], pid == _pick)
		row.set_meta("help", "%s: %s. Click: options" % [Game.planets[pid].name, mood_name(Game.planets[pid])])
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
	var nm := UITheme.title(String(p.name), 26)
	head.add_child(nm)
	var md := UITheme.label("%s (%+d)" % [E.rep_name(p), r], 20, LogisticsView._rep_col(r))
	head.add_child(md)
	var nx: Array = E.rep_next(p)
	var nl := UITheme.label("" if nx.is_empty() else "Next: %s at %d" % [nx[1], nx[0]], 14, UITheme.MUTED)
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nl)
	var fb := UITheme.button("Show on map", func(): focus_requested.emit(pid))
	fb.set_meta("help", "Show this world on the holotable")
	head.add_child(fb)
	var bar := RepBar.new()
	bar.value = r
	bar.set_meta("help", "Reputation: -100 to +100. Rebellious: under -50. Hostile: under -20. Uneasy: under 10. Calm: 10+. Friendly: 40+. Loyal: 70+.")
	into.add_child(bar)

	# what it does
	var fx := _section(into, "Reputation effects", "High: more income, lower prices, more supplies. Low: protests, sabotage, droid attacks.")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx.add_child(grid)
	for e in Holonet.effects(p):
		_key_value(grid, e[0], e[1], e[2])

	# campaigns
	var cs := _section(into, "Holonet campaign", "Length: 1 day. Target: 1 world. At once: %d (+1 when Chime is Lance Corporal)." % Holonet.SLOTS)
	var c := Holonet.campaign_of(p)
	if not c.is_empty():
		var info: Dictionary = Holonet.CAMPAIGNS[c.id]
		cs.add_child(UITheme.title(String(info.name), 17))
		cs.add_child(UITheme.label(_lines(info.about), 15, UITheme.MUTED, true))
		var pb := UITheme.bar("blue", 8)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cs.add_child(pb)
		var tl := UITheme.label("", 15, UITheme.TEXT)
		cs.add_child(tl)
		var upd := func() -> void:
			if not is_instance_valid(pb) or Holonet.campaign_of(p).is_empty():
				return
			var total := float(info.hours) * 3600.0
			var left := maxf(0.0, float(c.until) - GS._now())
			pb.value = 100.0 * (1.0 - left / total)
			tl.text = "Reputation: +%d so far  ·  %s left" % [int(c.get("got", 0)), GS.duration_text(left)]
		upd.call()
		_live.append(upd)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		cs.add_child(row)
		for id in Holonet.CAMPAIGNS:
			var info: Dictionary = Holonet.CAMPAIGNS[id]
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UITheme.inset(12))
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(card)
			var cc := VBoxContainer.new()
			cc.add_theme_constant_override("separation", 4)
			card.add_child(cc)
			cc.add_child(UITheme.title(String(info.name), 16))
			var ab := UITheme.label(_lines(info.about), 14, UITheme.MUTED, true)
			ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cc.add_child(ab)
			var why := Holonet.campaign_problem(pid, id)
			var b := _act_button("Start · %d cr" % E.price(int(info.credits), p), why, String(info.chime), func(): _do(func(): return Holonet.start_campaign(pid, id)))
			cc.add_child(b)

	# visits
	var vs := _section(into, "Visits", "Next visit to the same world: %d hours later. Each visit also has its own cooldown." % int(Holonet.VISIT_GAP))
	for id in Holonet.ACTIONS:
		var t: Dictionary = Holonet.ACTIONS[id]
		var why := Holonet.action_problem(pid, id)
		var text := "%s  ·  %s  ·  reputation %s" % [t.name, _price(E.price(int(t.credits), p), int(t.supplies)),
			"+%d" % int(t.rep) if not t.get("risky", false) else "%d to +%d" % [Holonet.HECKLED, Holonet.CHEERED]]
		vs.add_child(_act_button(text, why, String(t.chime), func(): _do(func(): return Holonet.act(pid, id))))

	# local voice
	var lv := _section(into, "Local voice", "Local voice. Resting mood: Friendly, not Calm. Limit: 1 per world.")
	if p.get("voice", false):
		lv.add_child(UITheme.label("Local voice: %s. Resting mood: Friendly." % Holonet.voice_name(pid), 15, Color("6fd07a"), true))
	else:
		lv.add_child(_act_button("Hire local voice: %s · %d cr · reputation +%d" % [Holonet.voice_name(pid), int(Holonet.VOICE.credits), int(Holonet.VOICE.rep)], Holonet.voice_problem(pid),
			"%s runs a cantina on %s and everybody listens to her. Or him. The file's smudged. Either way, people listen." % [Holonet.voice_name(pid), p.name],
			func(): _do(func(): return Holonet.hire_voice(pid))))

	# recent
	var log: Array = p.get("rep_log", [])
	if not log.is_empty():
		var rs := _section(into, "Recently", "Latest reputation changes")
		for e in log:
			var n := int(e.n)
			rs.add_child(UITheme.label("%+d  %s  ·  %s" % [n, String(e.why), _ago(float(e.at))], 15, Color("6fd07a") if n > 0 else UITheme.ACCENT))


# ---------------------------------------------------------------- unclaimed worlds

func _outreach_page() -> void:
	var col := _scroller("outreach", _body)
	var intro := _section(col, "Expansion", "How to claim: park a ship, set it to siege. Enemy fleets: none. Every building: more Senate support. Opinion is kept after the claim.")
	intro.add_child(UITheme.label("Senate support: +%d per world  ·  Claim time: half at opinion %d" % [Senate.CLAIM, Holonet.SYMPATHETIC], 15, UITheme.TEXT, true))
	if Senate.sympathy():
		var left := float(Senate.state().get("sympathy_until", 0.0)) - GS._now()
		intro.add_child(UITheme.label("Call to the Outer Rim: active. All neutral worlds sympathetic. Time left: %s." % GS.duration_text(left), 15, UITheme.LINE, true))
	var ids: Array = Holonet.unclaimed()
	if ids.is_empty():
		col.add_child(UITheme.label("Neutral worlds in reach: none", 15, UITheme.MUTED, true))
		return
	var lanes := {}
	for pid in ids:
		var rt: Dictionary = Game.find_route(Game.HOME, pid, true)
		lanes[pid] = rt.get("path", []).size() if not rt.is_empty() else 99
	ids.sort_custom(func(a, b): return int(lanes[a]) < int(lanes[b]))
	var list := _section(col, "Worlds nobody holds (%d)" % ids.size(), "Sorted by distance. Opinion: Unaware, Wary, Curious, Sympathetic.")
	for pid in ids:
		var p: Dictionary = Game.planets[pid]
		var r: int = Game.econ.rep(p)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		list.add_child(row)
		var nm := UITheme.label(String(p.name), 16, UITheme.ORANGE if pid == _out_pick else UITheme.TEXT)
		nm.custom_minimum_size.x = 150
		row.add_child(nm)
		var far := UITheme.label(("%d lane%s" % [int(lanes[pid]), "" if int(lanes[pid]) == 1 else "s"]) if int(lanes[pid]) < 99 else "no route", 14, UITheme.MUTED)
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
		var b := _act_button("%s · %d cr · opinion +%d" % [Holonet.OUTREACH.name, int(Holonet.OUTREACH.credits), Holonet.outreach_gain(p)], why, String(Holonet.OUTREACH.chime), func():
			_out_pick = pid
			_do(func(): return Holonet.outreach(pid)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var fb := UITheme.button("Map", func(): focus_requested.emit(pid))
		fb.set_meta("help", "Show %s on the holotable" % p.name)
		row.add_child(fb)


# ---------------------------------------------------------------- the Senate

func _senate_page() -> void:
	var col := _scroller("senate", _body)
	var top := _section(col, "Senate support", "Senate support. Pays for requisitions. High standing: lower prices.")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top.add_child(row)
	var big := UITheme.title("%d" % Senate.support(), 46)
	row.add_child(big)
	var sc := VBoxContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sc)
	sc.add_child(UITheme.title(Senate.standing(), 22))
	sc.add_child(UITheme.label(Senate.standing_about(), 15, UITheme.TEXT, true))
	var nxt := Senate.next_standing()
	if not nxt.is_empty():
		sc.add_child(UITheme.label("%d more for %s." % [int(nxt[0]) - Senate.support(), String(nxt[1])], 14, UITheme.MUTED))
	var meter := SupportMeter.new()
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(meter)

	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 12)
	col.add_child(two)
	var how := _section(two, "What moves it", "What changes Senate support")
	how.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 2)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.add_child(g)
	var rows := [["+%d" % Senate.CLAIM, "Claim a neutral world"]]
	for k in Senate.EVENTS:
		var e: Array = Senate.EVENTS[k]
		rows.append(["%+d" % int(e[0]), String(e[1]).replace("{planet}", "a world").replace("{general}", "a Separatist general").replace("{admiral}", "an admiral")])
	rows.append(["±1", "Every 6 hours: Loyal +1, Friendly +½, Hostile −½, Rebellious −1"])
	rows.append(["−5", "Lose a Venator"])
	rows.append(["−1", "Every 6 hours above %d: slow decay" % int(Senate.COOL_ABOVE)])
	for rr in rows:
		g.add_child(UITheme.label(rr[0], 15, Color("6fd07a") if not String(rr[0]).begins_with("-") and not String(rr[0]).begins_with("−") else UITheme.ACCENT))
		var wl := UITheme.label(rr[1], 15, UITheme.TEXT, true)
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(wl)
	var rec := _section(two, "Recently", "Latest Senate support changes")
	rec.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var log: Array = Senate.state().get("log", [])
	if log.is_empty():
		rec.add_child(UITheme.label("Nothing yet.", 14, UITheme.MUTED))
	for e in log:
		var n := float(e.n)
		rec.add_child(UITheme.label("%s%s  %s  ·  %s" % ["+" if n >= 0.0 else "", ("%d" % int(round(n))) if absf(n) >= 1.0 else ("%.1f" % n), String(e.why), _ago(float(e.at))], 15,
			Color("6fd07a") if n >= 0.0 else UITheme.ACCENT, true))

	var bc := _section(col, "Holonet broadcasts", "Broadcasts. Range: whole sector.")
	if not Envoy.propaganda():
		bc.add_child(UITheme.label("Locked: needs Chime's first trip to Coruscant or Kamino", 14, UITheme.MUTED, true))
		return
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	bc.add_child(cards)
	for id in Senate.BROADCASTS:
		var b: Dictionary = Senate.BROADCASTS[id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.inset(12))
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		var cc := VBoxContainer.new()
		cc.add_theme_constant_override("separation", 4)
		card.add_child(cc)
		cc.add_child(UITheme.title(String(b.name), 16))
		var ab := UITheme.label(_lines(b.about), 14, UITheme.MUTED, true)
		ab.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cc.add_child(ab)
		cc.add_child(_act_button("Broadcast · %s" % _price(int(b.credits), int(b.supplies)), Senate.broadcast_problem(id), String(b.chime), func(): _do(func(): return Senate.broadcast(id))))


# ---------------------------------------------------------------- requisitions

func _where_text() -> String:
	var s := Envoy.state()
	var w := _dest_name()
	match String(s.state):
		"out":
			if int(s.get("ship_id", -1)) >= 0:
				return "on Mixoo-1, on the way to %s" % w
			return "on a freighter to %s, %s left" % [w, GS.duration_text(maxf(0.0, float(s.get("arrive_at", 0.0)) - GS._now()))]
		"there":
			return "at the requisition office on %s" % w
		"back":
			if int(s.get("ship_id", -1)) >= 0:
				return "on Mixoo-1, on the way back from %s" % w
			return "on a freighter from %s, %s left" % [w, GS.duration_text(maxf(0.0, float(s.get("back_at", 0.0)) - GS._now()))]
	return "in the hub"


## Something Chime could get there, and its price.
func _offer_row(o: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var what := UITheme.label(String(o.name), 16)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.clip_text = true
	what.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(what)
	row.add_child(UITheme.label(_price(int(o.credits), int(o.supplies)), 14, UITheme.MUTED))
	return row


func _requisitions_page() -> void:
	var col := _scroller("requisitions", _body)
	var s := Envoy.state()
	var st := _section(col, "Where's Chime", "Locked: needs Chime as Lance Corporal")
	var wl := UITheme.label("L/Cpl. Chime is %s." % _where_text(), 16, UITheme.TEXT, true)
	st.add_child(wl)
	if String(s.state) in ["out", "back"]:
		_live.append(func():
			if is_instance_valid(wl):
				wl.text = "L/Cpl. Chime is %s." % _where_text())
	match String(s.state):
		"home":
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			st.add_child(row)
			for w in Envoy.WORLDS:
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", UITheme.inset(12))
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(card)
				var cc := VBoxContainer.new()
				cc.add_theme_constant_override("separation", 5)
				card.add_child(cc)
				cc.add_child(UITheme.title(String(Game.planets[w].name), 20))
				for o in Envoy.offers(w):
					cc.add_child(_offer_row(o))
				var push := Control.new()
				push.custom_minimum_size.y = 6
				push.size_flags_vertical = Control.SIZE_EXPAND_FILL
				cc.add_child(push)
				var m := Game.mixoo_ship()
				var mb := _act_button("Send on Mixoo-1", "" if not m.is_empty() else "Mixoo-1 isn't free", "", func(): _do(func(): return Envoy.send(w, "ship")))
				cc.add_child(mb)
				cc.add_child(_act_button("Send by freighter · %s" % GS.duration_text(Envoy.freighter_secs(w)), "", "", func(): _do(func(): return Envoy.send(w, "freighter"))))
		"there":
			var dest := Envoy.dest()
			var offs := _section(col, "The %s requisition office" % String(Game.planets[dest].name),
				"Cost: credits, supplies. Need: Senate support to unlock. Uses: Senate support spent.")
			if Senate.discount() > 0.0:
				offs.add_child(UITheme.label("Standing: %s. Discount: %d%% credits." % [Senate.standing(), int(round(Senate.discount() * 100.0))], 15, UITheme.LINE))
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 8)
			grid.add_theme_constant_override("v_separation", 8)
			offs.add_child(grid)
			for o in Envoy.offers(dest):
				var card := PanelContainer.new()
				card.add_theme_stylebox_override("panel", UITheme.inset(12))
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(card)
				var cc := VBoxContainer.new()
				cc.add_theme_constant_override("separation", 4)
				card.add_child(cc)
				cc.add_child(UITheme.title(String(o.name) + ("  ·  Replacement" if o.get("replacement", false) else ""), 16))
				cc.add_child(UITheme.label(String(o.about), 14, UITheme.MUTED, true))
				var price := _price(int(o.credits), int(o.supplies))
				if int(o.get("full", o.credits)) > int(o.credits):
					price += " (was %d cr)" % int(o.full)
				var terms := "%s  ·  needs %d support%s%s" % [price, int(o.need), (", uses %d" % int(o.cost)) if int(o.cost) > 0 else "",
					("  ·  ready in %s" % GS.duration_text(float(o.hours) * 3600.0)) if float(o.get("hours", 0.0)) > 0.0 else "  ·  right away"]
				cc.add_child(UITheme.label(terms, 15, UITheme.TEXT, true))
				var oid := String(o.id)
				cc.add_child(_act_button("Requisition", Envoy.problem(o), "", func(): _do(func(): return Envoy.buy(oid))))
			st.add_child(_alone(_act_button("Bring Chime home", "", "", func(): _do(func(): return Envoy.come_home()))))
		_:
			pass
	var orders: Array = s.get("orders", [])
	if not orders.is_empty():
		var os := _section(col, "On order", "Orders. Ships: pick up where they were built. Troops: sent to your home garrison.")
		for o in orders:
			var l := UITheme.label("", 14, UITheme.TEXT)
			os.add_child(l)
			var upd := func() -> void:
				if is_instance_valid(l):
					l.text = "%s  ·  at %s  ·  ready in %s" % [String(o.name), String(Game.planets[String(o.at)].name), GS.duration_text(maxf(0.0, float(o.ready_at) - GS._now()))]
			upd.call()
			_live.append(upd)


# ---------------------------------------------------------------- kamino

## The long-range array on the Mixoo-1: order fresh clones from Kamino with
## supplies; any ship of yours at Kamino picks them up.
func _kamino_page() -> void:
	var col := _scroller("kamino", _body)
	var arr := _section(col, "Long-range array", "Long-range array: opens clone orders from Kamino")
	match Kamino.array():
		"offered":
			arr.add_child(UITheme.label("Cost: %s. Build time: %s." % [_price(Kamino.ARRAY_CREDITS, Kamino.ARRAY_SUPPLIES), GS.turns_text(Kamino.ARRAY_HOURS * 3600.0)], 14, UITheme.TEXT, true))
			var build := _alone(_act_button("Build the array", Kamino.build_problem(), "Up a ladder with a hydrospanner. My favourite.", func():
				_do(func(): return Kamino.build_array())
				if Kamino.array() == "building":
					Sfx.play("build_start")))
			arr.add_child(UITheme.call_to(build, not build.disabled))
		"building":
			var l := UITheme.label("", 15, UITheme.TEXT, true)
			arr.add_child(l)
			var upd := func() -> void:
				if is_instance_valid(l):
					l.text = "Under construction. Ready in %s." % GS.turns_text(maxf(0.0, float(Kamino.state().ready_at) - GS._now()))
			upd.call()
			_live.append(upd)
		"online":
			arr.add_child(UITheme.label("Status: online", 14, Color("6fd07a")))
	if not Kamino.online():
		return
	var od := _section(col, "Order clones", "New clones: private, unassigned, a number, plain armour. After %d battles (%d without a kill): private, %s. Unlocks: a name, armour, paint, class training." % [RankRules.BATTLES, RankRules.BATTLES_QUIET, Regiments.title(Regiments.HOME)])
	od.add_child(UITheme.label("Per clone: %s. Time: %s. Class: infantry. Rank: private, unassigned." % [_price(Kamino.CLONE_CREDITS, Kamino.price()), GS.turns_text(Kamino.READY_HOURS * 3600.0)], 15, UITheme.TEXT, true))
	var left := Kamino.orders_left()
	od.add_child(UITheme.label("Orders left: %d/%d. Limit: %d clones in %d turns.%s" % [left, Kamino.MAX_ORDER, Kamino.MAX_ORDER, Kamino.ORDER_TURNS,
		" More in: %s." % ("1 turn" if Kamino.orders_back_in() == 1 else "%d turns" % Kamino.orders_back_in()) if left < Kamino.MAX_ORDER else ""],
		15, UITheme.TEXT, true))
	if not Game.fallen.is_empty():
		var last: Dictionary = Game.fallen[0]
		od.add_child(UITheme.label("Killed in action: %d. Last: %s, %s." % [Game.fallen.size(), last.name, last.get("fell", {}).get("p", "")], 15, UITheme.GOLD, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	od.add_child(row)
	for k in range(1, Kamino.MAX_ORDER + 1):
		# (No orders left: the line over them says so.)
		var why := Kamino.order_problem(k) if k <= left else ""
		var b := _act_button("Order %d  ·  %s" % [k, _price(k * Kamino.CLONE_CREDITS, k * Kamino.price())], why, "", func(): _do(func(): return Kamino.order(k)))
		b.disabled = Kamino.order_problem(k) != ""
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	var wait := _section(col, "At Kamino", "Pickup: any ship with free berths")
	for o in Kamino.state().orders:
		var men := _drafts(wait, o.get("nums", []))
		var l := UITheme.label("", 15, UITheme.TEXT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		men.add_child(l)
		var upd := func() -> void:
			if is_instance_valid(l):
				l.text = "On order: %d  ·  ready in %s" % [int(o.n), GS.turns_text(maxf(0.0, float(o.ready_at) - GS._now()))]
		upd.call()
		_live.append(upd)
	if Kamino.waiting() > 0:
		var men := _drafts(wait, Kamino.state().get("due", []))
		var l := UITheme.label("Waiting for pickup: %d" % Kamino.waiting(), 15, UITheme.GOLD)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		men.add_child(l)
		wait.add_child(_alone(_act_button("Show Kamino on the holotable", "", "", func(): focus_requested.emit(Kamino.WORLD))))
	elif Kamino.state().orders.is_empty():
		wait.add_child(UITheme.label("Nobody waiting.", 14, UITheme.MUTED))


## The men of one order, side by side: a face in plain armour and his number.
func _drafts(into: Control, nums: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	into.add_child(row)
	for num in nums:
		var man := VBoxContainer.new()
		man.add_theme_constant_override("separation", 0)
		row.add_child(man)
		var face := HoloHeads.bust(Kamino.fresh_clone(String(num)), 54, HoloHeads.BLUE)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		man.add_child(face)
		man.add_child(UITheme.label(String(num), 13, UITheme.MUTED))
	return row
