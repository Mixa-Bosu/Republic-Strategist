class_name CrewRecords
extends Control
## The crew records. Everybody with a story on the left, whoever you picked
## alive in the middle, and what he has for you on the right, each with what
## gets it going. On top two cards: the story log (StoryPage: every story and
## its next step) and the main story.
## Opened from the board in the corridor and from the comlink, so it isn't tied
## to an NPC.
## What there is to show comes from CrewFile.

signal talk_requested(id: String)
signal go_requested(room: String, id: String)
signal act_requested(act: String)

const LEFT := 412.0
const RIGHT := 404.0
const TOP := 84.0
const COLS := 3
const TILE := Vector2(120, 112)
const LOG := "log"
const MAIN := "main"
const CREW := "crew"                  ## open(): whoever you looked at last, but not the log
const ACTS := {"talk": "Talk", "world": "Show", "ember": "Go", "research": "Open", "prizes": "Prizes", "platform": "Show", "watch": "Watch",
	"open": "Open", "next": "Next turn", "defence": "Plan", "patrol": "Patrol", "office": "Office", "hangar": "Go", "relieve": "Land", "regiment": "Land"}
const BACKDROPS := "res://assets/vn/backgrounds/"

var where_is := Callable()            ## id -> the comlink's name for his room, "" = not aboard
var blocked := Callable()             ## true while a talk is open on top

var _picked := LOG
var _story: TextureProgressBar
var _story_lbl: Label
var _war: TextureProgressBar
var _war_lbl: Label
var _left: GlassPane
var _right: GlassPane
var _log: StoryPage
var _tiles: VBoxContainer
var _mid: Control
var _list: VBoxContainer
var _scroll: ScrollContainer
var _shown := ""                      ## who stands in the middle now


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	UITheme.fill(dim)
	add_child(dim)

	var head := HBoxContainer.new()
	head.anchor_right = 1
	head.offset_left = 36
	head.offset_right = -36
	head.offset_top = 20
	head.add_theme_constant_override("separation", 26)
	add_child(head)
	var t := UITheme.title("Crew records", 32)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var s := _meter(head, "Story", "gold", "Main story and everyone's own, all parts")
	_story = s[0]
	_story_lbl = s[1]
	var w := _meter(head, "War effort", "blue", "Half: share of the galaxy held\nHalf: core worlds captured\n100%: victory")
	_war = w[0]
	_war_lbl = w[1]
	head.add_child(UITheme.key_button("Esc", "Close", close))

	_mid = Control.new()
	UITheme.fill(_mid)
	_mid.offset_left = 34 + LEFT + 14
	_mid.offset_right = -34 - RIGHT - 14
	_mid.offset_top = TOP
	_mid.offset_bottom = -40
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mid)

	_left = GlassPane.new(0.03, false, 14)
	_left.anchor_bottom = 1
	_left.offset_left = 34
	_left.offset_right = 34 + LEFT
	_left.offset_top = TOP
	_left.offset_bottom = -34
	add_child(_left)
	_tiles = VBoxContainer.new()
	_tiles.add_theme_constant_override("separation", 10)
	_left.add_child(_tiles)

	_right = GlassPane.new(-0.03, false, 16)
	_right.anchor_left = 1
	_right.anchor_right = 1
	_right.anchor_bottom = 1
	_right.offset_left = -34 - RIGHT
	_right.offset_right = -34
	_right.offset_top = TOP
	_right.offset_bottom = -34
	add_child(_right)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	var side := MarginContainer.new()        # (clear of the scroll bar)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("margin_right", 9)
	side.add_child(_list)
	_scroll.add_child(side)

	_log = StoryPage.new(self)
	_log.anchor_right = 1
	_log.anchor_bottom = 1
	_log.offset_left = _mid.offset_left
	_log.offset_right = -34
	_log.offset_top = TOP
	_log.offset_bottom = -34
	add_child(_log)


func _meter(row: HBoxContainer, title: String, colour: String, help: String) -> Array:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.custom_minimum_size.x = 170
	col.mouse_filter = Control.MOUSE_FILTER_STOP
	col.set_meta("help", help)
	row.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var t := UITheme.label(title, 16, UITheme.MUTED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var n := UITheme.label("", 18)
	n.add_theme_font_override("font", UITheme.font(700))
	top.add_child(n)
	var b := UITheme.bar(colour, 7)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(b)
	return [b, n]


# ================================================================ open, close, keys

## Opens on whoever you ask for, or on the one you looked at last.
func open(who := "") -> void:
	if who == CREW:
		_picked = MAIN if _picked == LOG else _picked
	elif who != "":
		_picked = who
	if not _picked in [LOG, MAIN] and not _picked in CrewFile.people():
		_picked = LOG
	show()
	move_to_front()
	refresh()


func refresh() -> void:
	var war := Game.war_pct() * 100.0
	_war.value = war
	_war_lbl.text = "%d%%" % int(war)
	_story.value = CrewFile.total() * 100.0
	_story_lbl.text = "%d%%" % int(CrewFile.total() * 100.0)
	_fill_tiles()
	_shown = ""
	_fill_person()


func close() -> void:
	if not visible:
		return
	hide()
	_shown = ""
	_clear(_mid)       # (his viewport stops drawing)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or (blocked.is_valid() and blocked.call()):
		return
	match event.keycode:
		KEY_ESCAPE:
			close()
		KEY_LEFT, KEY_A:
			_step(-1, 0)
		KEY_RIGHT, KEY_D:
			_step(1, 0)
		KEY_UP, KEY_W:
			_step(0, -1)
		KEY_DOWN, KEY_S:
			_step(0, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_E:
			if not _picked in [LOG, MAIN] and not Cast.gone(_picked):
				talk_requested.emit(_picked)
		_:
			return
	get_viewport().set_input_as_handled()


## The arrow keys: over the faces, with the two cards as the row on top.
func _step(x: int, y: int) -> void:
	var who := CrewFile.people()
	var at := who.find(_picked)
	if at < 0:
		if x < 0 or y < 0 or who.is_empty():
			_pick(LOG if x < 0 else _picked)
		else:
			_pick(MAIN if x > 0 and _picked == LOG else String(who[0]))
	elif y < 0 and at < COLS:
		_pick(LOG if at == 0 else MAIN)
	else:
		_pick(String(who[clampi(at + x + y * COLS, 0, who.size() - 1)]))


func _pick(id: String) -> void:
	if id == _picked:
		return
	_picked = id
	Sfx.play("ui_click")
	_fill_tiles()
	_fill_person()


static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


# ================================================================ left: everybody

func _fill_tiles() -> void:
	_clear(_tiles)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_tiles.add_child(top)
	var ready := StoryLog.rows().filter(func(r): return r.group == "now").size()
	top.add_child(_card(LOG, "list", "Stories", "Ready: %d" % ready if ready > 0 else "What's next"))
	top.add_child(_card(MAIN, "star", "Main story", "Chapter %d of %d" % [CrewFile.main_step() + 1, CrewFile.MAIN.size()]))
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 9)
	_tiles.add_child(grid)
	for id in CrewFile.people():
		grid.add_child(_tile(String(id)))


func _tile_button(id: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("who", id)
	UITheme.tab_style(b, id == _picked)
	b.pressed.connect(_pick.bind(id))
	return b


## One of the two on top: an icon, its name and a line under it.
func _card(id: String, icon: String, title: String, under: String) -> Button:
	var b := _tile_button(id)
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 11)
	UITheme.fill(row)
	row.offset_left = 12
	row.offset_right = -8
	b.add_child(row)
	row.add_child(UITheme.line_icon(icon, 28, UITheme.AMBER_TEXT if _picked == id else UITheme.TEXT))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	col.add_child(UITheme.title(title, 19))
	col.add_child(UITheme.label(under, 15, UITheme.MUTED))
	return b


func _tile(id: String) -> Button:
	var b := _tile_button(id)
	b.custom_minimum_size = TILE
	var st := CrewFile.status(id)
	b.set_meta("help", "%s\n%s" % [Cast.name_of(id), st[0]])
	var dead: bool = st[1] == "dead"
	var face := HoloHeads.bust({"cast": id, "rank": Cast.info(id).get("rank", "private"), "role": Cast.info(id).get("role", "")}, 72, HoloHeads.DOWN if dead else HoloHeads.BLUE)
	face.set_anchors_preset(Control.PRESET_CENTER_TOP)
	face.offset_left = -36
	face.offset_right = 36
	face.offset_top = 6
	face.offset_bottom = 78
	b.add_child(face)
	var nm := UITheme.label(Cast.short_of(id), 15, UITheme.MUTED if dead else (UITheme.AMBER_TEXT if id == _picked else UITheme.TEXT))
	nm.add_theme_font_override("font", UITheme.font(600))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.anchor_right = 1
	nm.offset_top = 77
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nm)
	var n := CrewFile.count(id)
	var bar := UITheme.bar("green" if st[1] == "done" else ("red" if dead else "blue"), 5)
	bar.max_value = maxi(1, int(n.all))
	bar.value = int(n.done)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_right = 1
	bar.offset_left = 14
	bar.offset_right = -14
	bar.offset_top = 101
	bar.offset_bottom = 106
	b.add_child(bar)
	var mark: Control = null
	match st[1]:
		"now":
			mark = UITheme.key_cap("!", UITheme.GOLD, 13)
		"new":
			mark = UITheme.key_cap("?", UITheme.MUTED, 13)
		"done":
			mark = UITheme.line_icon("check", 20, UITheme.GREEN)
		"dead":
			mark = UITheme.line_icon("x", 18, UITheme.ACCENT)
	if mark != null:
		mark.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		mark.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		mark.offset_right = -7
		mark.offset_left = -7
		mark.offset_top = 6
		b.add_child(mark)
	return b


# ================================================================ the middle: the man himself

func _fill_person() -> void:
	if _shown != _picked:
		_shown = _picked
		_clear(_mid)
		if _picked == MAIN:
			_middle_story()
		elif _picked != LOG:
			_middle_man(_picked)
	_clear(_list)
	_scroll.scroll_vertical = 0
	_right.visible = _picked != LOG
	_log.visible = _picked == LOG
	if _picked == LOG:
		_log.fill()
		return
	if _picked == MAIN:
		_story_list()
	else:
		_man_list(_picked)
	Sfx.wire_buttons(_list)


func _bottom_box() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.anchor_top = 1
	col.anchor_right = 1
	col.anchor_bottom = 1
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	_mid.add_child(col)
	return col


func _centred(text: String, size: int, col := UITheme.TEXT) -> Label:
	var l := UITheme.title(text, size, col) if size >= 20 else UITheme.label(text, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _middle_man(id: String) -> void:
	var dead := Game.cast_dead(id)
	var lost := Pods.missing(id)
	var known := Cast.known(id)
	var info := Cast.info(id)
	var col := _bottom_box()
	col.add_child(_centred(Cast.name_of(id), 30))
	if known:
		col.add_child(_centred(String(info.get("role", "")), 16, UITheme.MUTED))
	var room := "" if dead or lost or not where_is.is_valid() else String(where_is.call(id))
	if dead:
		var gone := Game.fallen.filter(func(t): return String(t.get("cast", "")) == id)
		col.add_child(_centred("Killed in action" if gone.is_empty() else "Killed in action: %s" % gone[0].fell.p, 18, UITheme.ACCENT))
	elif lost:
		col.add_child(_centred(CrewFile.GONE, 18, UITheme.GOLD))
	else:
		var bits := ["Location: %s" % (String(Comlink.NAMES.get(room, "Aboard")) if room != "" else "Away")]
		if Aboard.off(id):
			bits = [Aboard.where(id)]
		if Game.cast_wounded(id):
			bits.append("Wounded")
		col.add_child(_centred("   ".join(bits), 16))
		_friendship(col, id)
		var gap := Control.new()
		gap.custom_minimum_size.y = 8
		col.add_child(gap)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var talk := UITheme.icon_button("comm", "Talk", func(): talk_requested.emit(id), 20)
		talk.name = "Talk"
		talk.custom_minimum_size.y = 42
		row.add_child(talk)
		if room != "":
			var go := UITheme.icon_button("door", "Go to: %s" % String(Comlink.NAMES.get(room, "his room")).to_lower(), func(): go_requested.emit(room, id), 20)
			go.name = "Go"
			go.custom_minimum_size.y = 42
			row.add_child(go)
		Sfx.wire_buttons(row)
	_man_view.call_deferred(id, col, dead or lost)


## Him, breathing and looking about, in the room that's left over his name.
func _man_view(id: String, under: Control, dead: bool) -> void:
	if _shown != id or not is_instance_valid(under) or not visible:
		return
	var room := Vector2(_mid.size.x, _mid.size.y - under.get_combined_minimum_size().y - 6.0)
	var disc := Control.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.draw.connect(func(): GlassPane.draw_disc(disc, Vector2(room.x * 0.5, room.y - 27.0), minf(room.x * 0.4, 140.0)))
	_mid.add_child(disc)
	var p := CastPortrait.make_sized(id, Vector2i(room), not dead, "full")
	p.size = room
	p.name = "Man"
	if dead:
		p.modulate = Color(0.45, 0.52, 0.62)
	_mid.add_child(p)
	_mid.move_child(disc, 0)
	_mid.move_child(p, 1)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.18)


## The friendship bar with its levels marked on it.
func _friendship(col: VBoxContainer, id: String) -> void:
	var v := Game.rel(id)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.custom_minimum_size.x = 300
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var levels := []
	for r in Cast.REL_NAMES:
		levels.append("%s: %d" % [r[1], r[0]])
	box.set_meta("help", "Friendship\n%s\nNew questions: +1 each\n%s" % ["\n".join(levels), CrewFile.friendly()])
	col.add_child(box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var a := UITheme.label("Friendship: %s" % Cast.rel_name(v), 15)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	row.add_child(UITheme.label("%d/100" % v, 15, UITheme.MUTED))
	var bar := UITheme.bar("blue", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.value = v
	box.add_child(bar)
	bar.draw.connect(func():
		for r in Cast.REL_NAMES.slice(1):
			var x := bar.size.x * float(r[0]) / 100.0
			bar.draw_line(Vector2(x, -2), Vector2(x, bar.size.y + 2), UITheme.TEXT if v >= int(r[0]) else Color(UITheme.LINE, 0.6), 2.0))
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	col.add_child(gap)


## The main story: the picture of the chapter you're in, and the war in numbers.
func _middle_story() -> void:
	var at := CrewFile.main_step()
	var ch: Dictionary = CrewFile.MAIN[at]
	var col := VBoxContainer.new()
	UITheme.fill(col)
	col.add_theme_constant_override("separation", 8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.add_child(col)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 4))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(frame)
	var pic := TextureRect.new()
	pic.texture = load(BACKDROPS + CrewFile.main_pic())
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(0, 226)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	col.add_child(_centred("Chapter %d of %d" % [at + 1, CrewFile.MAIN.size()], 16, UITheme.MUTED))
	col.add_child(_centred(String(ch.title), 28))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 2)
	col.add_child(grid)
	var men := 0
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				men += sq.troopers.size()
	var held := Game.planets.values().filter(func(p): return p.owner == Game.REPUBLIC).size()
	for row in [["Turn", str(Game.turn)], ["Worlds held", str(held)], ["Core worlds left", str(Game.core_left())], ["Soldiers", str(men)], ["Killed in action", str(Game.fallen.size())]]:
		grid.add_child(UITheme.label(row[0], 17, UITheme.MUTED))
		var n := UITheme.label(row[1], 17)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(n)


# ================================================================ right: what he has for you

func _list_head(title: String, done: int, all: int) -> void:
	var top := HBoxContainer.new()
	_list.add_child(top)
	var t := UITheme.title(title, 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UITheme.label("%d/%d" % [done, all], 18, UITheme.GREEN if done >= all else UITheme.MUTED))
	var bar := UITheme.bar("green" if done >= all else "blue", 6)
	bar.max_value = maxi(1, all)
	bar.value = done
	_list.add_child(bar)


func _story_list() -> void:
	var entries := CrewFile.main_list()
	_list_head("Main story", entries.filter(func(e): return e.state == "done").size(), entries.size())
	for e in entries:
		_list.add_child(_entry(e, false))


func _man_list(id: String) -> void:
	var dead := Cast.gone(id)      # (or missing: Pods)
	var entries := CrewFile.list(id)
	var n := CrewFile.count(id)
	_list_head("Story", int(n.done), int(n.all))
	var first := CrewFile.headline(id)
	if not first.is_empty():
		_list.add_child(_entry(first, false))
	for e in entries:
		_list.add_child(_entry(e, Game.cast_dead(id) and not StoryLog.goes_on(id, e)))      # (what a missing man has to tell can still come)
	if not dead and Cast.known(id):
		var left := CrewFile.questions(id)
		if left > 0:
			_list.add_child(UITheme.label("New questions to ask: %d (friendship +1 each)" % left, 15, UITheme.MUTED))
	_service(id)


## What he did in your fights, once he has been in one.
func _service(id: String) -> void:
	var t := Game.cast_trooper(id)
	if t.is_empty():
		for f in Game.fallen:
			if String(f.get("cast", "")) == id:
				t = f
	var rec := Game.record_of(t)
	if int(rec.fought) == 0:
		return
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_list.add_child(gap)
	_list.add_child(UITheme.title("Service", 20))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 0)
	_list.add_child(grid)
	var rows := [["Fights", str(int(rec.fought))], ["Won", str(int(rec.won))], ["Kills", str(int(rec.kills))], ["First fight", String(rec.first)]]
	if Downed.before(t):
		var words := TeamStats.scar_words(t)
		rows.append(["Wounded before", words.get_slice(": ", 1) if ": " in words else "Yes"])
	for row in rows:
		grid.add_child(UITheme.label(row[0], 16, UITheme.MUTED))
		grid.add_child(UITheme.label(row[1], 16))


## One thing he has for you: a tick, a lock or an open box, what it is, and
## the tip under it with its button. What's done or still locked takes one line.
func _entry(e: Dictionary, missed: bool) -> Control:
	var state := String(e.state)
	var open := state == "now" and not missed
	var slim := state in ["done", "locked"] or missed
	var p := PanelContainer.new()
	p.set_meta("state", state)
	var sb := UITheme.box(Color(UITheme.AMBER_DEEP, 0.45) if open else Color(UITheme.BLUE_DEEP, 0.35 if state != "locked" else 0.16),
		Color(UITheme.GOLD, 0.8) if open else Color(UITheme.BLUE, 0.35 if state != "locked" else 0.18), 6, 10)
	sb.content_margin_top = 3 if slim else 7
	sb.content_margin_bottom = 3 if slim else 7
	p.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var look: Array = {"done": ["done", UITheme.GREEN], "now": ["todo", UITheme.GOLD], "open": ["todo", UITheme.TEXT], "wait": ["todo", UITheme.MUTED]}.get(state, ["lock", Color(UITheme.MUTED, 0.7)])
	if missed and state != "done":
		look = ["x", UITheme.ACCENT]
	var ic := UITheme.line_icon(look[0], 20, look[1])
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER if slim else Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	if slim:
		var kind := UITheme.label(String(e.kind), 14, UITheme.MUTED)
		kind.custom_minimum_size.x = 66
		row.add_child(kind)
		# (On two lines if it has a regiment's full name in it.)
		var name := UITheme.label(String(e.title), 16, UITheme.TEXT if state == "done" else UITheme.MUTED, true)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.add_theme_constant_override("line_spacing", -4)
		name.tooltip_text = String(e.title)
		name.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(name)
		if missed and state != "done":
			row.add_child(UITheme.label("Missed", 14, UITheme.ACCENT))
		return p
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UITheme.label(String(e.kind), 14, UITheme.MUTED))
	var t := UITheme.label(String(e.title), 18, UITheme.TEXT if state != "locked" else UITheme.MUTED, true)
	t.add_theme_font_override("font", UITheme.font(600))
	col.add_child(t)
	if String(e.tip) != "":
		col.add_child(UITheme.label(String(e.tip), 15, UITheme.AMBER_TEXT if open else (UITheme.TEXT if state == "open" else UITheme.MUTED), true))
	for g in e.get("goals", []):
		col.add_child(_goal(g))
	if String(e.act) != "":
		row.add_child(_act_button(String(e.act), open))
	return p


## A line of the main story's checklist, with its tip under it or without.
func _goal(g: Dictionary, tips := true) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	var ic := UITheme.line_icon("done" if g.done else "todo", 15, UITheme.GREEN if g.done else UITheme.GOLD)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ic.custom_minimum_size.y = 21
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not tips:      # one line: level with its button
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	# (What's in brackets is the tip.)
	var text := String(g.text)
	if text.get_slice(" (", 1).left(1).is_valid_int():      # ("Meet the crew (3/14)" is a number, no tip)
		text = text.replace(" (", ": ").trim_suffix(")")
	col.add_child(UITheme.label(text.get_slice(" (", 0), 15, UITheme.MUTED if g.done else UITheme.AMBER_TEXT, true))
	if tips and not g.done and text.contains(" ("):
		var tip := text.get_slice(" (", 1).trim_suffix(")")
		col.add_child(UITheme.label(tip.substr(0, 1).to_upper() + tip.substr(1), 14, UITheme.MUTED, true))
	if not g.done and String(g.get("act", "")) != "":
		row.add_child(_act_button(String(g.act)))
	return row


func _act_button(act: String, hot := true) -> Button:
	var b := UITheme.call_to(UITheme.button(String(ACTS.get(act.get_slice("_", 0), "Go")), func():
		if act.begins_with("talk_"):
			talk_requested.emit(act.trim_prefix("talk_"))
		else:
			act_requested.emit(act)), hot)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("act", act)
	return b
