class_name VetName
extends Control
## A man who never got a name gets one before Minks writes him down (the end
## of the Christophsis chapter; Casper: "you are forced to name them or you
## can pick randomly generated"). The same box and the same rules as when a man
## joins the regiment (ArmourPick, CloneNames), by itself over the room: his
## number, a line to write on, and the dice.

signal done

const ROW := 46.0

var trooper := {}
var _edit: LineEdit
var _why: Label
var _go: Button


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.build()


func open(t: Dictionary) -> void:
	trooper = t
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)
	var mid := CenterContainer.new()
	UITheme.fill(mid)
	add_child(mid)
	var pane := PanelContainer.new()
	pane.custom_minimum_size.x = 520
	mid.add_child(pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pane.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	head.add_child(HoloHeads.bust(t, 84, HoloHeads.BLUE))
	var who := VBoxContainer.new()
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_theme_constant_override("separation", 0)
	head.add_child(who)
	who.add_child(UITheme.title(String(t.get("num", t.get("name", ""))), 28))
	who.add_child(UITheme.label("%s, %s" % [String(Ranks.info(String(t.get("rank", "private"))).n), String(Classes.info(Classes.of(t)).get("name", "Infantry"))], 16, UITheme.MUTED))
	who.add_child(UITheme.label("Name: none", 16, UITheme.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_edit = LineEdit.new()
	_edit.placeholder_text = String(t.get("num", ""))
	_edit.max_length = CloneNames.MAX
	_edit.context_menu_enabled = false
	_edit.keep_editing_on_text_submit = true
	_edit.custom_minimum_size.y = ROW
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.add_theme_font_size_override("font_size", 20)
	_edit.text_changed.connect(_typed)
	_edit.text_submitted.connect(func(_t): _confirm())
	row.add_child(_edit)
	var dice := UITheme.icon_button("dice", "Random", _roll)
	dice.custom_minimum_size.y = ROW
	row.add_child(dice)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	col.add_child(foot)
	_why = UITheme.label("", 15, UITheme.MUTED)
	_why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_why)
	_go = UITheme.call_to(UITheme.icon_button("done", "Write it down", _confirm))
	_go.custom_minimum_size = Vector2(190, ROW)
	foot.add_child(_go)
	Sfx.wire_buttons(self)
	_check()
	_edit.grab_focus()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.6)


func _typed(text: String) -> void:
	var ok := CloneNames.clean(text)
	if ok != text:
		var at := _edit.caret_column - (text.length() - ok.length())
		_edit.text = ok
		_edit.caret_column = maxi(0, at)
	_check()


func _roll() -> void:
	_edit.text = CloneNames.roll(_edit.text)
	_edit.caret_column = _edit.text.length()
	_check()


func _check() -> void:
	var why := CloneNames.problem(trooper, _edit.text)
	_why.text = why
	_go.disabled = why != ""


func _confirm() -> void:
	if CloneNames.problem(trooper, _edit.text) != "":
		Sfx.play("ui_refused")
		return
	CloneNames.give(trooper, _edit.text)
	Sfx.play("ui_confirm")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func(): done.emit())
