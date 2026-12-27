class_name ArmourPick
extends HBoxContainer
## His name and his first own armour: a man who has just joined the regiment
## (RankRules, Casper, Dec 24: "you get to change them to wear different armour
## (the regiment armour for example)", and on his name: "you are forced to name
## them or you can pick randomly generated"). He stands on the left in whatever
## you point at. On the right you type him a name or roll one (CloneNames), and
## under it are the regiments whose armour you have. A page of the
## PromotionView, after the battle that made him one of the 77th.

signal chosen(reg: String, all: bool, called: String)
signal called(text: String)       ## what's in the name field now ("" = no name yet)

const STAGE := Vector2(300, 416)
const LIST_W := 372.0
const ROW := 40.0

var trooper := {}
var more := 0                   ## how many others are waiting for theirs too
var reg := ""                   ## the one he's standing in
var all := false                ## the others get the same, and names off the list

var _view: SubViewport
var _rig: TrooperRig
var _turn := 0.35
var _drag := false
var _rows := {}
var _go: Button
var _name: LineEdit
var _why: Label                 # what's wrong with the name
var _same: Button
var _std: Label                 # "Default:"


static func make(t: Dictionary, others := 0) -> ArmourPick:
	var p := ArmourPick.new()
	p.trooper = t
	p.more = others
	return p


func _ready() -> void:
	add_theme_constant_override("separation", 22)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.35), Color(UITheme.LINE, 0.35), 10, 0))
	add_child(frame)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = STAGE
	box.set_meta("help", "Drag: turn")
	box.gui_input.connect(_on_him)
	frame.add_child(box)
	_view = SubViewport.new()
	box.add_child(_view)
	CastPortrait.light(_view)
	for r in [0.62, 0.4]:            # (the same disc of light as in the lockers)
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.008
		tor.outer_radius = r + 0.008
		ring.mesh = tor
		ring.material_override = Models.glow(Color(0.45, 0.8, 1.0), 0.7)
		_view.add_child(ring)
	var cam := Camera3D.new()
	cam.fov = 30
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.12, 4.25), Vector3(0, 0.88, 0), Vector3.UP)

	var col := VBoxContainer.new()
	col.custom_minimum_size.x = LIST_W
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_name_row(col)
	col.add_child(UITheme.label("Armour: choose one", 16, UITheme.GOLD))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for id in Regiments.choices(trooper):
		var b := UITheme.button(Regiments.title(id), show_in.bind(String(id)))
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = ROW
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		list.add_child(b)
		_rows[String(id)] = b
		if id == Regiments.HOME:
			_default(b)
	if more > 0:
		_same = UITheme.icon_button("todo", "Other %d: same armour, random names" % more if more > 1 else "The other one: same armour, random name", func():
			all = not all
			_tick())
		_same.custom_minimum_size.y = 38
		_same.alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(_same)
		_tick()
	_go = UITheme.call_to(UITheme.button("Confirm", take))
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size.y = 48
	col.add_child(_go)
	# What his company wears comes first, if you've set it to something.
	var first := Bodygroups.regiment_of(trooper)
	show_in(first if first != "unassigned" and _rows.has(first) else Regiments.HOME, false)
	_check()


## A small "Default:" in front of the regiment's own (Casper, Dec 24: "a little
## default: next to the 77th armour option").
func _default(b: Button) -> void:
	_std = UITheme.label("Default:", 14, UITheme.MUTED)
	_std.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_std.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(_std)
	_std.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_std.offset_left = 12            # (where the names start: UITheme.tab_style)


## The field, the dice, and what's wrong with it.
func _name_row(col: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	col.add_child(head)
	var l := UITheme.label("Name", 16, UITheme.GOLD)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	_why = UITheme.label("", 15, UITheme.MUTED)
	head.add_child(_why)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	_name = LineEdit.new()
	_name.text = String(trooper.name) if CloneNames.has_name(trooper) else ""
	_name.placeholder_text = String(trooper.get("num", ""))
	_name.max_length = CloneNames.MAX
	_name.context_menu_enabled = false
	_name.keep_editing_on_text_submit = true
	_name.custom_minimum_size.y = ROW
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override("font_size", 18)
	_name.text_changed.connect(_typed)
	row.add_child(_name)
	var dice := UITheme.icon_button("dice", "Random", roll)
	dice.custom_minimum_size.y = ROW
	row.add_child(dice)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	col.add_child(gap)


func _typed(text: String) -> void:
	var ok := CloneNames.clean(text)
	if ok != text:
		var at := _name.caret_column - (text.length() - ok.length())
		_name.text = ok
		_name.caret_column = maxi(0, at)
	_check()


## A name off the list, another one every time.
func roll() -> void:
	_name.text = CloneNames.roll(_name.text)
	_name.caret_column = _name.text.length()
	Sfx.play("ui_tab")
	_check()
	write()


## The keys go into the name field.
func write() -> void:
	if not _name.has_focus() or not _name.is_editing():
		_name.edit()


## No name, no armour: the button waits.
func _check() -> void:
	var why := CloneNames.problem(trooper, _name.text)
	_why.text = why
	_why.add_theme_color_override("font_color", UITheme.ACCENT if why == "Taken" else UITheme.MUTED)
	_go.disabled = why != ""
	_go.modulate.a = 1.0 if why == "" else 0.55
	called.emit(CloneNames.clean(_name.text).strip_edges())


func _tick() -> void:
	_same.icon = UITheme.line_tex("done" if all else "todo")


## He puts it on, to look at.
func show_in(id: String, blip := true) -> void:
	if id == reg:
		return
	reg = id
	for k in _rows:
		UITheme.tab_style(_rows[k], k == id)
		(_rows[k] as Button).add_theme_color_override("font_color", UITheme.AMBER_TEXT if k == id else UITheme.TEXT)
		if k == Regiments.HOME:      # (the name moves over for the "Default:")
			for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
				_rows[k].get_theme_stylebox(st).content_margin_left = 12 + _std.get_minimum_size().x + 6
			_std.add_theme_color_override("font_color", Color(UITheme.AMBER_TEXT, 0.75) if k == id else UITheme.MUTED)
	if _rig != null:
		_rig.queue_free()
	_rig = TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(Regiments.dressed(trooper, id)), true)
	_rig.on_show = true
	_rig.anim_set = "loco"
	_rig.rotation.y = _turn
	_view.add_child(_rig)
	if blip:
		Sfx.play("armour_swap", 0.0, 0.03)


## The arrow keys go through the list.
func step(by: int) -> void:
	var ids := _rows.keys()
	show_in(String(ids[wrapi(ids.find(reg) + by, 0, ids.size())]))


func take() -> void:
	if CloneNames.problem(trooper, _name.text) != "":
		Sfx.play("ui_click")
		write()
		return
	chosen.emit(reg, all, CloneNames.clean(_name.text).strip_edges())


func _on_him(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
	elif event is InputEventMouseMotion and _drag:
		_turn += event.relative.x * 0.012
		_rig.rotation.y = _turn
