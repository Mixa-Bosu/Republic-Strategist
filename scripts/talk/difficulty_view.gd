extends Control
## Pick a difficulty before a new campaign: Acolyte, Warrior, Master or Lord.
## Master is the recommended one. Hover (or arrow to) a card to read exactly what it changes, then confirm.

signal chosen(id: String)
signal cancelled

const ORDER := ["acolyte", "warrior", "master", "lord"]
const BEST := "master"          # the one the game is made for: picked when you come in, and marked
const WIDE := 1176.0

var _pick := ORDER.find(BEST)
var _star := UITheme.line_tex("star")      # (held here, or it's gone before it is painted)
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
	add_child(TitleScreen.still())
	var shade := ColorRect.new()
	shade.color = Color(0, 0.01, 0.03, 0.66)
	UITheme.fill(shade)
	add_child(shade)

	# The heading, the four cards and the pane: one block in the middle.
	var page := VBoxContainer.new()
	page.anchor_left = 0.5
	page.anchor_right = 0.5
	page.offset_left = -WIDE * 0.5
	page.offset_right = WIDE * 0.5
	page.offset_top = 48
	page.add_theme_constant_override("separation", 40)
	add_child(page)
	page.add_child(UITheme.title("Choose your difficulty", 40))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	for i in ORDER.size():
		var card := _card(i)
		row.add_child(card)
		_cards.append(card)

	# Details panel on the right.
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 440
	panel.add_theme_stylebox_override("panel", UITheme.frame(Color(UITheme.PANEL, 0.9), UITheme.LINE, 18))
	row.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	_title = UITheme.title("", 28)
	col.add_child(_title)
	_tag = UITheme.label("", 15, UITheme.MUTED)
	col.add_child(_tag)
	_about = UITheme.label("", 16, UITheme.TEXT, true)
	col.add_child(_about)
	col.add_child(UITheme.rule())
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 6)
	col.add_child(_details)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size.y = 6
	col.add_child(spacer)
	# XCOM-style option checkbox at the bottom of the panel.
	_sync = _option("Sync ranks & KIA to tracker?")
	col.add_child(_sync)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	col.add_child(brow)
	brow.add_child(UITheme.key_button("Esc", "Back", _leave))
	_go = UITheme.call_to(UITheme.button("Begin", _confirm))
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(_go)

	Sfx.wire_buttons(self)
	_select(_pick)


func open() -> void:
	show()
	move_to_front()
	_sync_on = Game.sync_promotions and Game.tracker_path != ""
	_sync.disabled = Game.tracker_path == ""
	_sync.set_meta("help", _sync_help())
	_sync.queue_redraw()
	_select(ORDER.find(BEST))


## One option row: text on the left, a square tick box on the right.
func _option(text: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(0, 48)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		_sync_on = not _sync_on
		b.queue_redraw())
	b.draw.connect(func():
		var off := b.disabled
		var hot := b.is_hovered() and not off
		var col := UITheme.MUTED if off else (UITheme.GOLD if hot else UITheme.TEXT)
		b.draw_string(UITheme.font(), Vector2(4, 20 if off else 30), text, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 50, 18, col)
		if off:
			b.draw_string(UITheme.font(), Vector2(4, 40), "Needs a linked tracker (title screen)", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.MUTED)
		var r := Rect2(b.size.x - 28, 12, 24, 24)
		b.draw_rect(r, Color(0, 0.02, 0.05, 0.9))
		b.draw_rect(r, col, false, 2.0)
		if _sync_on:
			b.draw_rect(r.grow(-6), UITheme.ORANGE))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	return b


func _sync_help() -> String:
	if Game.tracker_path == "":
		return "Needs a linked tracker (title screen)"
	return "Promotions and deaths get saved to %s.\nTracker: Barracks > Backup and restore > Import from game." % Game.promo_file_path()


func _card(i: int) -> Button:
	var id: String = ORDER[i]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(186, 0)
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
	var col := UITheme.GOLD if on else UITheme.TEXT
	var sz := b.size
	# Rank emblem: one to four chevrons in a ring.
	var c := Vector2(sz.x * 0.5, sz.y * 0.55)
	b.draw_arc(c, 54, 0, TAU, 48, Color(col, 0.8), 3.0)
	b.draw_arc(c, 62, 0, TAU, 48, Color(UITheme.BLUE, 0.4), 1.5)
	for k in i + 1:
		var y := c.y + 24 - k * 16
		b.draw_polyline(PackedVector2Array([Vector2(c.x - 26, y), Vector2(c.x, y - 14), Vector2(c.x + 26, y)]), col, 5.0, true)
	var f := UITheme.kfont()
	b.draw_string(f, Vector2(0, 52), String(d.name), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 26, col)
	b.draw_string(UITheme.font(), Vector2(0, 80), String(d.tag), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 14, UITheme.MUTED)
	if ORDER[i] == BEST:
		var words := "Recommended"
		var wide := UITheme.font(600).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var left := (sz.x - wide - 22.0) * 0.5
		b.draw_texture_rect(_star, Rect2(left, sz.y - 46.0, 16, 16), false, UITheme.LINE)
		b.draw_string(UITheme.font(600), Vector2(left + 22.0, sz.y - 32.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.TEXT)


func _select(i: int) -> void:
	_pick = clampi(i, 0, ORDER.size() - 1)
	var id: String = ORDER[_pick]
	var d: Dictionary = Game.DIFFICULTY[id]
	_title.text = String(d.name)
	_tag.text = "%s difficulty" % d.tag + (", recommended" if id == BEST else "")
	_about.text = d.about
	for c in _details.get_children():
		_details.remove_child(c)
		c.queue_free()
	for line: String in Game.difficulty_details(id):
		var fact := HBoxContainer.new()
		var what := UITheme.label(line.get_slice(": ", 0), 15, UITheme.MUTED)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fact.add_child(what)
		var much := line.get_slice(": ", 1)
		fact.add_child(UITheme.label(much.left(1).to_upper() + much.substr(1), 15))
		_details.add_child(fact)
	_go.text = "Begin as %s" % String(d.name)
	for k in _cards.size():
		var on: bool = k == _pick
		_cards[k].add_theme_stylebox_override("normal", UITheme.hot_box(Color(UITheme.ORANGE, 0.1), 10) if on else UITheme.btn_box())
		_cards[k].queue_redraw()


func _confirm() -> void:
	Sfx.play("new_campaign")
	Game.sync_promotions = _sync_on and Game.tracker_path != ""
	hide()
	chosen.emit(ORDER[_pick])


func _leave() -> void:
	hide()
	cancelled.emit()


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
			_leave()
		_:
			return
	get_viewport().set_input_as_handled()
