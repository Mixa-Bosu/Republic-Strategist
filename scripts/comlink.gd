class_name Comlink
extends Control
## Your wrist comlink (Tab), which saves you the walk to somebody a long way
## off: the ship's real decks in 3D (DeckMap) with everybody where he stands. A
## click on a face and you stand in front of him, a click on a room and you're in
## it. On the right is what waits for you; Enter does the first of it. Calls
## (Hunker, a ship adrift, High Command) are answered right here.

signal go(room: String, who: String)          ## room "" = wherever he is
signal answer(id: String)
signal records(page: String)                  ## a page of the crew records (CrewRecords.open)

const NAMES := {"cockpit": "Cockpit", "bunks": "Bunks", "medbay": "Medbay", "lockers": "Lockers", "war": "War room",
	"reactor": "Reactor room", "range": "Firing range", "brig": "Brig", "memorial": "Memorial hall", "hangar": "Hangar", "mess": "Mess hall", "hall": "Corridor"}
## Every room you can be sent to.
const PLACES := ["cockpit", "bunks", "medbay", "lockers", "war", "reactor", "range", "brig", "memorial", "hangar", "mess"]
const ICONS := {"cockpit": "ship", "bunks": "bed", "medbay": "med", "lockers": "helmet", "war": "map",
	"reactor": "wrench", "range": "target", "brig": "lock", "memorial": "memorial", "hangar": "fighter", "mess": "mess"}
const SIZE := Vector2(1280, 720)
const LIST := Rect2(912, 112, 324, 520)
const FRESH := 0.4           ## seconds between two looks at who is where and what waits

## The ship, asked while this is open (command_room.gd):
var ship := Callable()       ## -> what DeckMap.build wants
var people := Callable()     ## -> [{id, name, known, rank, role, look, crew, wants, star, hurt, topic}]
var again := Callable()      ## look again: calls refresh()
var covered := Callable()    ## is there something over it that wants the keys?
var map: DeckMap

var _stage: Control
var _rows: VBoxContainer
var _total: PanelContainer
var _soon: VBoxContainer
var _needs: Array = []       # what's in the list, in its order
var _pick := 0               # the line Enter is for
var _sig := ""
var _wait := 0.0
var _shut := false


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	sm.set_shader_parameter("deep", Color(0.0, 0.03, 0.065))
	sm.set_shader_parameter("dark", 0.74)
	dim.material = sm
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -SIZE.x * 0.5
	_stage.offset_top = -SIZE.y * 0.5
	_stage.offset_right = SIZE.x * 0.5
	_stage.offset_bottom = SIZE.y * 0.5
	add_child(_stage)
	map = DeckMap.new()
	map.size = SIZE
	_stage.add_child(map)
	map.picked.connect(func(room: String, who: String): go.emit(room, who))
	_words("Comlink", 34, Vector2(44, 26), true)
	_build_list()
	# Under the ship: the crew records, from wherever you are.
	var all := UITheme.icon_button("person", "Crew records", func(): records.emit(CrewRecords.CREW), 20)
	all.name = "Records"
	all.position = Vector2(44, 662)
	all.custom_minimum_size.y = 42
	all.set_meta("help", "Everyone's story, and a tip for what's next")
	_stage.add_child(all)
	var shut := UITheme.key_button("Tab", "Close", close)
	shut.name = "Close"
	_stage.add_child(shut)
	shut.position = Vector2(LIST.end.x - shut.get_combined_minimum_size().x, 662)


func _words(text: String, px: int, at: Vector2, big := false) -> void:
	var l := UITheme.title(text, px) if big else UITheme.label(text, px, UITheme.MUTED)
	l.position = at
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(l)


func _build_list() -> void:
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.LINE, 16))
	pane.position = LIST.position
	pane.custom_minimum_size = LIST.size
	_stage.add_child(pane)
	pane.size = LIST.size
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pane.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	top.add_child(UITheme.title("Waiting for you", 21))
	_total = UITheme.key_cap("0", UITheme.GOLD, 14)
	_total.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_total)
	var roll := ScrollContainer.new()
	roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(roll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 9)
	UITheme.scroll_into(roll, _rows)
	_soon = VBoxContainer.new()
	_soon.add_theme_constant_override("separation", 1)
	col.add_child(_soon)


## Under what waits: the next things to open by themselves, and the way to the
## whole story log (StoryLog).
func _fill_soon() -> void:
	for c in _soon.get_children():
		_soon.remove_child(c)
		c.queue_free()
	var lines := StoryLog.coming(3) if not Prologue.active() else []
	_soon.visible = not lines.is_empty()
	if lines.is_empty():
		return
	_soon.add_child(UITheme.rule(Color(UITheme.BLUE, 0.35), 1.0))
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 50
	_soon.add_child(row)
	var t := UITheme.title("Coming up", 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var b := UITheme.icon_button("list", "Stories", func(): records.emit(CrewRecords.LOG), 18)
	b.name = "Stories"
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("help", "Every story and its next step")
	row.add_child(b)
	for l in lines:
		_soon.add_child(UITheme.label(l, 15, UITheme.MUTED))


## rooms: id -> {sub, open: bool, here: bool, count: how many alerts}.
## alerts: HubAlerts.list(). shut: the lift is locked.
func open(rooms: Dictionary, alerts: Array, shut := false) -> void:
	_sig = ""
	_pick = 0
	_wait = 0.0
	show()
	_fill_soon()
	map.build(ship.call())
	refresh(rooms, alerts, shut)
	map.unfold()
	Sfx.play("ui_panel")


func close() -> void:
	if visible:
		hide()
		Sfx.play("ui_back")


func refresh(rooms: Dictionary, alerts: Array, shut := false) -> void:
	_shut = shut
	map.show_all(rooms, people.call() if people.is_valid() else [], shut)
	_needs = in_order(alerts)
	var sig := str(_needs.map(func(a): return [a.id, a.text, a.who, a.room, bool((rooms.get(a.room, {}) as Dictionary).get("open", true))]))
	if sig != _sig:
		_sig = sig
		_pick = clampi(_pick, 0, maxi(0, _needs.size() - 1))
		_fill(rooms)
	for i in _needs.size():
		var l: Label = _rows.get_child(i).get_meta("line")
		l.text = _under(_needs[i])


## What comes first: a clock that runs out, a mission by the gunship, the main
## story, then calls that can wait, other talks, and the rest.
static func in_order(alerts: Array) -> Array:
	var rank := func(a: Dictionary) -> int:
		if a.direct and String(a.clock).contains(":"):
			return 0
		if String(a.id) in ["muster", "ground"]:
			return 1
		if HubAlerts.leads(a):
			return 2 if HubAlerts.story_of(a.who) == "Main story" else 4
		return 3 if a.direct else 5
	var out := []
	for i in alerts.size():
		out.append([rank.call(alerts[i]), i, alerts[i]])
	out.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	return out.map(func(e): return e[2])


## The line under a thing's name: which story, where, how long still.
func _under(a: Dictionary) -> String:
	var room := String(NAMES.get(a.room, ""))
	if a.direct:
		return "Time left: %s" % a.clock if a.clock != "" else "Call: answer from here"
	if _shut and a.room in ["cockpit", "hangar", "reactor", "range", "brig", "memorial"]:
		return "%s: lift locked" % room
	if String(a.id).begins_with("talk:"):
		var story := HubAlerts.story_of(a.who)
		return room if story == "" else "%s, %s" % [story, room.to_lower()]
	return room


func _fill(rooms: Dictionary) -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	map.hint()
	_total.visible = not _needs.is_empty()
	(_total.get_child(0) as Label).text = str(_needs.size())
	if _needs.is_empty():
		_rows.add_child(UITheme.label("Nothing right now", 16, UITheme.MUTED))
	for i in _needs.size():
		var a: Dictionary = _needs[i]
		var hot: bool = HubAlerts.leads(a) or a.direct
		var talk := String(a.id).begins_with("talk:")
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 68 if hot else 54
		ClassPage._glass(b, hot)
		b.disabled = not a.direct and not bool((rooms.get(a.room, {}) as Dictionary).get("open", true))
		b.set_meta("need", a.id)
		b.pressed.connect(_do.bind(String(a.id)))
		b.mouse_entered.connect(func(): map.hint(a.room, a.who))
		b.mouse_exited.connect(func(): map.hint())
		_rows.add_child(b)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 11)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.fill(row)
		row.offset_left = 9
		row.offset_right = -12
		b.add_child(row)
		var px := 54 if hot else 42
		var pic: Control = HoloHeads.bust(face(a.who), px) if a.who != "" else UITheme.line_icon("comm" if a.direct else String(ICONS.get(a.room, "target")), 28, UITheme.AMBER_TEXT if hot else UITheme.TEXT)
		pic.custom_minimum_size.x = px
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", -4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var nm := UITheme.title(Cast.short_of(a.who) if talk else String(a.text).trim_suffix(": " + String(NAMES.get(a.room, "")).to_lower()), 18 if hot else 16, UITheme.AMBER_TEXT if hot else UITheme.TEXT)
		var line := UITheme.label("", 14, Color(UITheme.AMBER_TEXT, 0.8) if hot else UITheme.MUTED)
		for l in [nm, line]:
			(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
			(l as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			(l as Label).clip_text = true
			col.add_child(l)
		b.set_meta("line", line)
		var cap := UITheme.key_cap("Enter", UITheme.GOLD if hot else Color("d8f3ff"), 13)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for c in [cap, cap.get_child(0)]:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(cap)
		b.set_meta("cap", cap)
	_show_pick()


## What HoloHeads needs to draw somebody.
static func face(id: String) -> Dictionary:
	if Aboard.is_man(id):
		return Aboard.trooper(id)
	var c := Cast.info(id)
	return {"cast": id, "rank": c.get("rank", "private"), "role": c.get("role", "")}


func _show_pick() -> void:
	for i in _needs.size():
		(_rows.get_child(i).get_meta("cap") as Control).visible = i == _pick


## A line in the list: answer the call, or go there.
func _do(id: String) -> void:
	for a in _needs:
		if a.id == id:
			if a.direct:
				answer.emit(id)
			else:
				go.emit(a.room, a.who)
			return


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or _needs.is_empty() or (covered.is_valid() and covered.call()):
		return
	match (event as InputEventKey).keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if not event.echo:
				var b: Button = _rows.get_child(_pick)
				if b.disabled:
					Sfx.play("ui_refused")
				else:
					b.pressed.emit()
		KEY_UP, KEY_DOWN:
			_pick = posmod(_pick + (1 if event.keycode == KEY_DOWN else -1), _needs.size())
			_show_pick()
			map.hint(_needs[_pick].room, _needs[_pick].who)
			(_rows.get_parent().get_parent() as ScrollContainer).ensure_control_visible(_rows.get_child(_pick))
			Sfx.play("ui_hover")
		_:
			return
	get_viewport().set_input_as_handled()


## The ship goes on while you look: who walks where, a clock, a new call.
func _process(delta: float) -> void:
	if not visible:
		return
	_wait += delta
	if _wait >= FRESH and again.is_valid():
		_wait = 0.0
		again.call()
