class_name StoryPage
extends GlassPane
## The story log, as the first page of the crew records: the chapter of the
## main story you're in, then everybody with something still to come, each with
## the next step and the button that leads there (StoryLog). A click on a row
## opens his own page.

const GROUPS := {"now": "Ready now", "soon": "Coming up", "later": "Later"}
const PIC := Vector2(160, 90)
const FACE := 40

var _records: CrewRecords
var _rows: VBoxContainer
var _roll: ScrollContainer


func _init(records: CrewRecords) -> void:
	super(0.0, false, 16)
	_records = records
	_roll = ScrollContainer.new()
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_roll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 5)
	UITheme.scroll_into(_roll, _rows)


func fill() -> void:
	CrewRecords._clear(_rows)
	_rows.add_child(_main(StoryLog.main_row()))
	var all := StoryLog.rows()
	for g in GROUPS:
		var some := all.filter(func(r): return r.group == g)
		if some.is_empty():
			continue
		var head := UITheme.label(GROUPS[g], 15, UITheme.AMBER_TEXT if g == "now" else UITheme.MUTED)
		head.add_theme_font_override("font", UITheme.font(600))
		_rows.add_child(head)
		for r in some:
			_rows.add_child(_row(r))
	var gone := StoryLog.missing()
	if not gone.is_empty():
		_rows.add_child(UITheme.label("%s: %s" % [CrewFile.GONE, ", ".join(gone.map(Cast.short_of))], 15, UITheme.MUTED, true))
	Sfx.wire_buttons(_rows)


## A row's glass: amber for what waits for you, hardly there for what is far off.
static func _glass(group: String, hover := false) -> StyleBoxFlat:
	var s: StyleBoxFlat
	if group == "now":
		s = UITheme.box(Color(UITheme.AMBER_DEEP, 0.62 if hover else 0.42), Color(UITheme.GOLD, 1.0 if hover else 0.75), 6, 9)
	else:
		var far := group == "later"
		s = UITheme.box(Color(UITheme.BLUE_DEEP, 0.6 if hover else (0.16 if far else 0.36)), Color(UITheme.BLUE, 0.9 if hover else (0.2 if far else 0.4)), 6, 9)
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


## The chapter you're in, and what it still wants from you.
func _main(m: Dictionary) -> Control:
	var p := _pane("main", CrewRecords.MAIN)
	p.add_theme_stylebox_override("panel", _glass("now"))
	var row: HBoxContainer = p.get_child(0)
	row.add_theme_constant_override("separation", 14)
	var pic := TextureRect.new()
	pic.texture = load(CrewRecords.BACKDROPS + String(m.pic))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = PIC
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var col := _column(row)
	col.add_child(UITheme.label("Main story, %s" % StoryLog.low(m.kind), 14, UITheme.MUTED))
	col.add_child(UITheme.title(m.title, 21))
	for g in m.goals:
		col.add_child(_records._goal(g, false))
	if m.goals.is_empty():
		col.add_child(UITheme.label(m.step, 15, UITheme.AMBER_TEXT, true))
	return p


func _row(r: Dictionary) -> Control:
	var p := _pane(r.group, r.who)
	var far: bool = r.group == "later"
	var row: HBoxContainer = p.get_child(0)
	var c := Cast.info(r.who)
	var face := HoloHeads.bust({"cast": r.who, "rank": c.get("rank", "private"), "role": c.get("role", "")}, FACE)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if far or Pods.missing(r.who):
		face.modulate.a = 0.55
	row.add_child(face)

	var who := _column(row)
	who.size_flags_horizontal = Control.SIZE_FILL
	who.custom_minimum_size.x = 104
	var name := UITheme.label(Cast.short_of(r.who), 17, UITheme.MUTED if far else UITheme.TEXT)
	name.add_theme_font_override("font", UITheme.font(600))
	who.add_child(name)
	who.add_child(UITheme.label("Missing" if Pods.missing(r.who) else "%d/%d" % [r.done, r.all], 14, UITheme.MUTED))

	var what := _column(row)
	what.add_child(_cut(UITheme.label(String(r.kind) + (": %s" % r.title if r.title != "" else ""), 14, UITheme.MUTED)))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	what.add_child(line)
	var step := UITheme.label(r.step, 16, UITheme.AMBER_TEXT if r.group == "now" else (UITheme.MUTED if far else UITheme.TEXT), true)
	step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(step)
	if r.need > 0:
		step.autowrap_mode = TextServer.AUTOWRAP_OFF
		step.size_flags_horizontal = Control.SIZE_FILL
		var bar := UITheme.bar("blue", 7)
		bar.max_value = r.need
		bar.value = r.have
		bar.custom_minimum_size.x = 96
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		p.set_meta("help", "%s\n%s" % [Cast.name_of(r.who), CrewFile.friendly()])
	if r.also != "":
		var also := UITheme.label(r.also, 14, UITheme.MUTED, true)
		also.custom_minimum_size.x = 176
		also.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		also.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		also.add_theme_constant_override("line_spacing", -3)
		row.add_child(also)
	if r.act != "":
		row.add_child(_records._act_button(r.act, r.group == "now"))
	return p


## An empty row that lights up under the mouse and opens somebody's page.
func _pane(group: String, id: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_meta("who", id)
	p.set_meta("group", group)
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	p.add_theme_stylebox_override("panel", _glass(group))
	p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", _glass("now" if group == "main" else group, true)))
	p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", _glass("now" if group == "main" else group)))
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			p.accept_event()
			_records._pick(id))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	return p


func _column(row: HBoxContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	return col


## One line, cut short if it has to be.
static func _cut(l: Label) -> Label:
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	return l
