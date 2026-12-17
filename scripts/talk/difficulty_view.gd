extends Control
## Pick a difficulty before a new campaign: Acolyte, Warrior, Master or Lord.
## Hover (or arrow to) a card to read exactly what it changes, then confirm.

signal chosen(id: String)
signal cancelled

const ORDER := ["acolyte", "warrior", "master", "lord"]

var _pick := 1
var _cards: Array = []
var _title: Label
var _tag: Label
var _about: Label
var _details: VBoxContainer
var _go: Button
var _sync: Button
var _sync_on := false


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StarField.new()
	UITheme.fill(bg)
	add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0, 0.01, 0.03, 0.55)
	UITheme.fill(shade)
	add_child(shade)

	var t := UITheme.label("CHOOSE YOUR DIFFICULTY", 40, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.font(500))
	t.position = Vector2(64, 40)
	add_child(t)
	var sub := UITheme.label("HOW HARD WILL THE SEPARATISTS PUSH BACK?", 15, UITheme.MUTED)
	sub.position = Vector2(66, 98)
	add_child(sub)

	var row := HBoxContainer.new()
	row.position = Vector2(64, 150)
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	for i in ORDER.size():
		var card := _card(i)
		row.add_child(card)
		_cards.append(card)

	# Details panel on the right.
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -400
	panel.offset_right = -40
	panel.offset_top = 150
	panel.offset_bottom = 600
	panel.add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.065, 0.95), UITheme.BLUE, 18))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	_title = UITheme.label("", 30, UITheme.ORANGE)
	_title.add_theme_font_override("font", UITheme.kfont())
	col.add_child(_title)
	_tag = UITheme.label("", 14, UITheme.MUTED)
	col.add_child(_tag)
	_about = UITheme.label("", 15, UITheme.TEXT, true)
	col.add_child(_about)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.BLUE, 0.45)
	rule.custom_minimum_size.y = 2
	col.add_child(rule)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 4)
	col.add_child(_details)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	# XCOM-style option checkbox at the bottom of the panel.
	_sync = _option("Sync ranks & KIA to tracker?")
	col.add_child(_sync)
	var rule2 := ColorRect.new()
	rule2.color = Color(UITheme.BLUE, 0.3)
	rule2.custom_minimum_size.y = 1
	col.add_child(rule2)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	col.add_child(brow)
	brow.add_child(UITheme.button("◀ Back", func():
		hide()
		cancelled.emit()))
	_go = UITheme.button("Begin", _confirm)
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(_go)

	var hint := UITheme.label("◀ ▶  CHOOSE   ·   ENTER  BEGIN   ·   S  SYNC   ·   ESC  BACK", 14, UITheme.MUTED)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 64
	hint.offset_top = -60
	add_child(hint)
	Sfx.wire_buttons(self)
	_select(_pick)


func open() -> void:
	show()
	move_to_front()
	_sync_on = Game.sync_promotions and Game.tracker_path != ""
	_sync.disabled = Game.tracker_path == ""
	_sync.set_meta("help", _sync_help())
	_sync.queue_redraw()
	_select(ORDER.find(Game.difficulty) if ORDER.has(Game.difficulty) else 1)


## One option row: text on the left, a square tick box on the right.
func _option(text: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(0, 40)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		_sync_on = not _sync_on
		b.queue_redraw())
	b.draw.connect(func():
		var off := b.disabled
		var hot := b.is_hovered() and not off
		var col := UITheme.MUTED if off else (UITheme.ORANGE if hot else UITheme.TEXT)
		b.draw_string(UITheme.font(), Vector2(4, 26), text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 50, 18, col)
		if off:
			b.draw_string(UITheme.font(), Vector2(4, 40), "Link your tracker on the title screen first", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.MUTED)
		var r := Rect2(b.size.x - 34, 8, 24, 24)
		b.draw_rect(r, Color(0, 0.02, 0.05, 0.9))
		b.draw_rect(r, col, false, 2.0)
		if _sync_on:
			b.draw_rect(r.grow(-6), UITheme.ORANGE))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	return b


func _sync_help() -> String:
	if Game.tracker_path == "":
		return "Link your clone army tracker first (Link tracker on the title screen)."
	return "Every time one of your tracker clones is promoted or killed in action, the game writes it to %s.\nIn the tracker: Barracks > Backup and restore > Import from game, and pick that file." % Game.promo_file_path()


func _card(i: int) -> Button:
	var id: String = ORDER[i]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(186, 410)
	b.mouse_entered.connect(func(): _select(i))
	b.pressed.connect(func():
		if _pick == i:
			_confirm()
		else:
			_select(i))
	b.draw.connect(func(): _draw_card(b, i))
	b.set_meta("help", Game.DIFFICULTY[id].about)
	return b


func _draw_card(b: Button, i: int) -> void:
	var d: Dictionary = Game.DIFFICULTY[ORDER[i]]
	var on := i == _pick
	var col := UITheme.ORANGE if on else UITheme.TEXT
	var sz := b.size
	# Rank emblem: one to four chevrons in a ring.
	var c := Vector2(sz.x * 0.5, sz.y * 0.48)
	b.draw_arc(c, 54, 0, TAU, 48, Color(col, 0.8), 3.0)
	b.draw_arc(c, 62, 0, TAU, 48, Color(UITheme.BLUE, 0.4), 1.5)
	for k in i + 1:
		var y := c.y + 24 - k * 16
		b.draw_polyline(PackedVector2Array([Vector2(c.x - 26, y), Vector2(c.x, y - 14), Vector2(c.x + 26, y)]), col, 5.0, true)
	var f := UITheme.kfont()
	b.draw_string(f, Vector2(0, 52), String(d.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 26, col)
	b.draw_string(UITheme.font(), Vector2(0, 80), String(d.tag).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 14, UITheme.MUTED)
	if on:
		b.draw_rect(Rect2(20, 0, sz.x - 40, 5), UITheme.ORANGE)


func _select(i: int) -> void:
	_pick = clampi(i, 0, ORDER.size() - 1)
	var id: String = ORDER[_pick]
	var d: Dictionary = Game.DIFFICULTY[id]
	_title.text = String(d.name).to_upper()
	_tag.text = "%s difficulty" % d.tag
	_about.text = d.about
	for c in _details.get_children():
		c.queue_free()
	for line in Game.difficulty_details(id):
		_details.add_child(UITheme.label("▸ " + line, 14, UITheme.TEXT, true))
	_go.text = "BEGIN AS %s" % String(d.name).to_upper()
	for k in _cards.size():
		var on: bool = k == _pick
		_cards[k].add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.1), 10) if on else UITheme.btn_box())
		_cards[k].queue_redraw()


func _confirm() -> void:
	Sfx.play("ui_confirm")
	Game.sync_promotions = _sync_on and Game.tracker_path != ""
	hide()
	chosen.emit(ORDER[_pick])


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	match event.keycode:
		KEY_S:
			if not _sync.disabled:
				_sync.pressed.emit()
		KEY_LEFT, KEY_A:
			_select(_pick - 1)
		KEY_RIGHT, KEY_D:
			_select(_pick + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm()
		KEY_ESCAPE:
			hide()
			cancelled.emit()
		_:
			return
	get_viewport().set_input_as_handled()
