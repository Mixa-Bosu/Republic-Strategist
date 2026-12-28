class_name VetPick
extends Control
## "Two men, sir. That was the deal. Your choice." Who goes to Christophsis
## (scene 5 of Casper's script): everybody aboard, by what keeps them here, and
## two of the free ones. Each of them says something about it when you pick
## him, and Rook and Soi do when you try. The look is the gunship's pick
## (MusterPanel).

signal picked(a: Dictionary, b: Dictionary)
signal closed

const LEFT := 34.0
const WIDE := 700.0
const ROW_H := 74.0
const FACES := 11              # of the ones who stay, before it says "+4"

## Try one of these anyway, and there's a word about it.
const SAYS := {
	"rook": [["rook", "Say the word and I'm on that shuttle."], ["minks", "You're not."], ["rook", "...I'm not."]],
	"tessek": [["tessek", "I'm on the scopes for this one, sir. If anything moves over that planet, I want to be the first to see it."]],
}
const SHORT := [["minks", "We're short, sir. Bring a patrol home, or ask Kamino. I'm not sending you down there with one man."]]

var chosen: Array = []         ## the troopers, in the order you picked them
var _pane: PanelContainer
var _list: VBoxContainer
var _foot: HBoxContainer
var _go: Button
var _count: Label
var _box: PanelContainer
var _who: Label
var _said: Label
var _line: Speech
var _queue: Array = []         # [who (a cast id or a trooper), line] still to come
var _wait := 0.0
var _free: Array = []


func _init() -> void:
	UITheme.fill(self)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_pane = PanelContainer.new()
	_pane.offset_left = LEFT
	_pane.offset_right = LEFT + WIDE
	_pane.offset_top = 26
	_pane.anchor_bottom = 1.0
	_pane.offset_bottom = -196
	add_child(_pane)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(14))
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = LEFT
	_box.offset_right = LEFT + WIDE
	_box.offset_top = -184
	_box.offset_bottom = -84
	add_child(_box)
	var say := VBoxContainer.new()
	say.add_theme_constant_override("separation", 0)
	_box.add_child(say)
	_who = UITheme.title("", 18, UITheme.GOLD)
	say.add_child(_who)
	_said = UITheme.label("", 18, UITheme.TEXT, true)
	_said.size_flags_vertical = Control.SIZE_EXPAND_FILL
	say.add_child(_said)
	_foot = HBoxContainer.new()
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 12)
	_foot.anchor_top = 1.0
	_foot.anchor_bottom = 1.0
	_foot.offset_left = LEFT
	_foot.offset_right = LEFT + WIDE
	_foot.offset_top = -70
	_foot.offset_bottom = -26
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	var back := UITheme.icon_button("left", "Not yet", close)
	back.custom_minimum_size = Vector2(0, 44)
	_foot.add_child(back)
	_count = UITheme.label("", 16, UITheme.MUTED)
	_foot.add_child(_count)
	_go = UITheme.call_to(UITheme.icon_button("up", "Go", _leave))
	_go.custom_minimum_size = Vector2(150, 44)
	_foot.add_child(_go)
	Sfx.wire_buttons(_foot)


func open() -> void:
	chosen.clear()
	_queue.clear()
	_say_nothing()
	_fill()
	show()
	if _free.size() < 2:
		_tell(SHORT)
	else:
		_tell([["minks", "Two men, sir. That was the deal. Your choice."]])


func close() -> void:
	if visible:
		_say_nothing()
		hide()
		closed.emit()


func _leave() -> void:
	if Veteran.pick_problem(chosen) != "":
		Sfx.play("ui_refused")
		return
	Sfx.play("ui_confirm")
	_say_nothing()
	hide()
	picked.emit(chosen[0], chosen[1])


# ================================================================ the list

func _fill() -> void:
	for c in _pane.get_children():
		_pane.remove_child(c)
		c.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_pane.add_child(col)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	col.add_child(names)
	names.add_child(UITheme.title("Two men", 24))
	names.add_child(UITheme.label("Christophsis, Nu-class shuttle", 15, UITheme.GOLD))
	names.add_child(UITheme.label("Required: General and both men alive", 15, UITheme.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	for g in Veteran.groups():
		var men: Array = g.men
		if g.id == "free":
			_free = men
		if men.is_empty() and g.id != "free":
			continue
		_list.add_child(UITheme.label("%s: %d" % [g.title, men.size()], 14, UITheme.MUTED))
		match String(g.id):
			"free":
				for i in men.size():
					_list.add_child(_row(men[i], i, men[i] in chosen))
			"flying":
				_flying(men)
			_:
				_list.add_child(_faces(men, String(g.id)))
	Sfx.wire_buttons(_pane)
	_tally()


func _tally() -> void:
	var why := Veteran.pick_problem(chosen)
	_count.text = why if why != "" else "Picked: 2 of 2"
	_go.disabled = why != ""


## One of the free men: his face, his name and what he has done.
func _row(t: Dictionary, i: int, on: bool) -> Button:
	var b := _slab(on)
	b.pressed.connect(_toggle.bind(t))
	var row := _inside(b)
	if i < 9:
		var cap := UITheme.key_cap(str(i + 1), UITheme.AMBER_TEXT if on else Color("d8f3ff"), 14)
		cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cap)
	_about(row, t, on)
	if on:
		var tick := UITheme.line_icon("done", 22, UITheme.AMBER_TEXT)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tick)
	return b


## Your pilot, or all of them when there are more (click: he flies).
func _flying(men: Array) -> void:
	var all := ChipStory.pilots()
	for t in all if all.size() > 1 else men:
		var on: bool = t in men
		var b := _slab(on)
		b.disabled = all.size() < 2
		b.pressed.connect(func():
			Veteran.fly_with(t)
			chosen = chosen.filter(func(c): return not is_same(c, t))
			_fill())
		var row := _inside(b)
		_about(row, t, on)
		_list.add_child(b)


func _slab(on: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, ROW_H)
	var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
	if not on:
		sb.bg_color = Color(UITheme.PANEL, 0.6)
		sb.border_color = Color(UITheme.LINE, 0.55)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb if st != "hover" or on else UITheme.hover_box())
	return b


func _inside(b: Button) -> HBoxContainer:
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in [["left", 10], ["right", 14], ["top", 6], ["bottom", 6]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	return row


func _about(row: HBoxContainer, t: Dictionary, on: bool) -> void:
	row.add_child(_seat(t, 52))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(who)
	who.add_child(UITheme.title("%s %s" % [String(Ranks.info(String(t.rank)).n), t.name] if CloneNames.has_name(t) else String(t.name), 19, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	var rec := Game.record_of(t)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 6)
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(facts)
	for e in [["Class", String(Classes.info(Classes.of(t)).get("name", "Infantry"))], ["Fights", str(int(rec.fought))], ["Kills", str(int(rec.kills))]]:
		facts.add_child(UITheme.label("%s:" % e[0], 14, UITheme.MUTED))
		facts.add_child(UITheme.label(e[1] + "  ", 14))


## The ones who stay, as a row of faces.
func _faces(men: Array, why: String) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	for t in men.slice(0, FACES):
		var b := _seat(t, 46)
		b.modulate = Color(1, 1, 1, 0.55)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_refuse(String(t.get("cast", "")), why))
		row.add_child(b)
	if men.size() > FACES:
		var more := UITheme.label("+%d" % (men.size() - FACES), 16, UITheme.MUTED)
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(more)
	return row


func _seat(t: Dictionary, px: int) -> Control:
	var seat := PanelContainer.new()
	seat.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.45), UITheme.BLUE, 8, 2))
	seat.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seat.tooltip_text = String(t.get("name", ""))
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(HoloHeads.bust(t, px, HoloHeads.BLUE))
	return seat


# ================================================================ picking

func _toggle(t: Dictionary) -> void:
	for i in chosen.size():
		if is_same(chosen[i], t):
			chosen.remove_at(i)
			_queue.clear()
			_fill()
			return
	if chosen.size() >= 2:
		chosen.pop_back()        # (a third one takes the second one's place)
	chosen.append(t)
	_fill()
	_tell(_answer(t))


## What he says about it.
func _answer(t: Dictionary) -> Array:
	var id := String(t.get("cast", ""))
	var other: Dictionary = chosen[0] if chosen.size() == 2 else {}
	var with := String(other.get("cast", ""))
	var row := VetLines.sort_out(other, t) if chosen.size() == 2 else {}
	var kind := String(VetLines.IDS.get(id, ""))
	if kind == "":
		kind = String(row.sets.first if is_same(row.first, t) else row.sets.second) if not row.is_empty() else String(VetLines.KAMINO[int(t.get("uid", 0)) % 3])
	var own: Array = [[t, String(VetLines.LINES[kind].pick)]]
	if id == "dumpling" and with == "halves":
		return [["dumpling", "It's on your head."], ["halves", "Got it."], ["dumpling", "If Halves is going, I'm going, sir. He'd forget to come back."]]
	if id == "halves" and with == "dumpling":
		return own + [["dumpling", "It's on your head."], ["halves", "Got it."]]
	return own


func _refuse(id: String, why: String) -> void:
	Sfx.play("ui_refused")
	if why == "aboard" and SAYS.has(id):
		_tell(SAYS[id])


# ================================================================ saying it

func _tell(lines: Array) -> void:
	_queue = lines.duplicate()
	_next_line()


func _next_line() -> void:
	if _line != null:
		_line.stop()
		_line = null
	if _queue.is_empty():
		return
	var e: Array = _queue.pop_front()
	var who: Variant = e[0]
	var voice := String(who) if who is String else Voice.of(who)
	_box.show()
	_who.text = Cast.short_of(who) if who is String else (Cast.short_of(String(who.cast)) if String(who.get("cast", "")) != "" else String(who.name))
	_line = Speech.type_out(_said, voice, String(e[1]))
	_wait = 1.2


func _say_nothing() -> void:
	_queue.clear()
	if _line != null:
		_line.stop()
		_line = null
	if _box != null:
		_box.hide()


func _process(delta: float) -> void:
	if not visible or _line == null:
		return
	_line.tick(delta)
	if not _line.typing() and not _queue.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_next_line()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := (event as InputEventKey).keycode
	if k == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_leave()
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < _free.size():
		get_viewport().set_input_as_handled()
		Sfx.play("ui_tab")
		_toggle(_free[k - KEY_1])
