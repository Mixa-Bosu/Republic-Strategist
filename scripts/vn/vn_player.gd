extends Control
## Plays a story: background, character sprites, dialogue box and choices.
## Art is looked up by name, and a placeholder is drawn when a file is missing,
## so dropping a PNG with the right name into assets/ is all it takes.

signal finished

const BG_DIR := "res://assets/vn/backgrounds/"
const CHAR_DIR := "res://assets/vn/characters/"
const AUDIO_DIR := "res://assets/audio/"
const CHARACTERS_FILE := "res://data/characters.json"
const SLOTS := {"left": 0.22, "center": 0.5, "right": 0.78}
const CHARS_PER_SEC := 55.0

var _steps: Array = []
var _labels := {}
var _i := 0
var _typing := false
var _waiting := false
var _characters := {}
var _sprites := {}  # character id -> Control

var _bg_rect: TextureRect
var _bg_placeholder: ColorRect
var _bg_label: Label
var _sprite_layer: Control
var _box: PanelContainer
var _name_plate: PanelContainer
var _name_label: Label
var _text: RichTextLabel
var _next_hint: Label
var _choices: VBoxContainer
var _music: AudioStreamPlayer


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var data = JSON.parse_string(FileAccess.get_file_as_string(CHARACTERS_FILE))
	if typeof(data) == TYPE_DICTIONARY:
		_characters = data
	_build()


func _build() -> void:
	_bg_placeholder = ColorRect.new()
	UITheme.fill(_bg_placeholder)
	_bg_placeholder.color = Color("101826")
	_bg_placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_placeholder)

	_bg_label = UITheme.label("", 28, Color(UITheme.MUTED, 0.35))
	_place(_bg_label, Vector2(0.5, 0), Rect2(-300, 60, 600, 40))
	_bg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bg_placeholder.add_child(_bg_label)

	_bg_rect = TextureRect.new()
	UITheme.fill(_bg_rect)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	_sprite_layer = Control.new()
	UITheme.fill(_sprite_layer)
	_sprite_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite_layer)

	# Dialogue box along the bottom.
	_box = PanelContainer.new()
	_box.anchor_top = 1
	_box.anchor_bottom = 1
	_box.anchor_right = 1
	_box.offset_left = 60
	_box.offset_right = -60
	_box.offset_top = -190
	_box.offset_bottom = -24
	var style := UITheme.box(Color(UITheme.PANEL, 0.92), UITheme.LINE, 12, 22)
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_font_size_override("italics_font_size", 21)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_text)

	_next_hint = UITheme.label("▼", 16, UITheme.GOLD)
	_place(_next_hint, Vector2(1, 1), Rect2(-100, -60, 24, 24))
	add_child(_next_hint)

	_name_plate = PanelContainer.new()
	_place(_name_plate, Vector2(0, 1), Rect2(90, -214, 10, 40))
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_plate)
	_name_label = UITheme.label("", 18)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_name_plate.add_child(_name_label)

	_choices = VBoxContainer.new()
	_place(_choices, Vector2(0.5, 0.4), Rect2(-260, -100, 520, 10))
	_choices.add_theme_constant_override("separation", 10)
	add_child(_choices)

	var skip := UITheme.button("Skip ⏭", func(): _finish())
	_place(skip, Vector2(1, 0), Rect2(-110, 16, 94, 36))
	add_child(skip)

	_music = AudioStreamPlayer.new()
	add_child(_music)


## Pins a control to an anchor point (0-1 of the screen) with a pixel rect around it.
static func _place(c: Control, anchor: Vector2, r: Rect2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


# ---------------------------------------------------------------- playback

func play(path: String) -> void:
	var story := Story.load_story(path)
	_steps = story.steps
	_labels = story.labels
	_i = 0
	for c in _sprites.values():
		c.queue_free()
	_sprites.clear()
	_set_bg("")
	show()
	_advance()


func _advance() -> void:
	_waiting = false
	_clear_choices()
	while _i < _steps.size():
		var step: Dictionary = _steps[_i]
		_i += 1
		match step.type:
			"say":
				_say(step.who, step.text)
				return
			"choice":
				_show_choice(step)
				return
			"bg":
				_set_bg(_arg(step, 0))
			"show":
				_show_sprite(_arg(step, 0), _arg(step, 1, "neutral"), _arg(step, 2, "center"))
			"hide":
				var id := _arg(step, 0)
				if _sprites.has(id):
					_sprites[id].queue_free()
					_sprites.erase(id)
			"music":
				_play_music(_arg(step, 0))
			"jump":
				_goto(_arg(step, 0))
			"jump_if":
				# [jump_if flag value label]: jump only when Game.flags[flag] == value.
				if str(Game.flags.get(_arg(step, 0), "")) == _arg(step, 1):
					_goto(_arg(step, 2))
			"set":
				Game.flags[_arg(step, 0)] = _arg(step, 1, "true")
			"credits":
				Game.credits[Game.REPUBLIC] += int(_arg(step, 0, "0"))
			"end":
				break
			_:
				push_warning("Unknown story command: " + step.type)
	_finish()


func _finish() -> void:
	_music.stop()
	hide()
	finished.emit()


func _goto(label: String) -> void:
	if _labels.has(label):
		_i = _labels[label]
	else:
		push_warning("Story label not found: " + label)


func _arg(step: Dictionary, n: int, fallback: String = "") -> String:
	return step.args[n] if step.args.size() > n else fallback


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_next()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed and (event.is_action("ui_accept") or (event is InputEventKey and event.keycode == KEY_SPACE)):
		_on_next()
		get_viewport().set_input_as_handled()


func _on_next() -> void:
	if not visible or _choices.get_child_count() > 0:
		return
	if _typing:
		_text.visible_ratio = 1.0
		_typing = false
	elif _waiting:
		_advance()


func _process(delta: float) -> void:
	_next_hint.visible = _waiting and not _typing
	if _typing:
		var total := _text.get_total_character_count()
		if total == 0:
			_typing = false
			return
		var before := _text.visible_characters
		_text.visible_characters += max(1, int(CHARS_PER_SEC * delta + 0.5))
		if before / 3 != _text.visible_characters / 3:
			Sfx.play("text_blip", 0.0, 0.1)
		if _text.visible_characters >= total:
			_text.visible_ratio = 1.0
			_typing = false
	_next_hint.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)


# ---------------------------------------------------------------- pieces

func _say(who: String, text: String) -> void:
	var info: Dictionary = _characters.get(who.to_lower(), {})
	var display: String = info.get("name", who)
	_name_plate.visible = display != ""
	_name_label.text = display
	var col := Color(info.get("color", "#e9b824"))
	_name_plate.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_LIGHT, col, 8, 10))
	_name_label.add_theme_color_override("font_color", col.lightened(0.25))
	_text.text = text if display != "" else "[i]%s[/i]" % text
	_text.visible_characters = 0
	_typing = true
	_waiting = true
	# Whoever speaks is lit, everyone else dims a little.
	for id in _sprites:
		_sprites[id].modulate = Color.WHITE if id == who.to_lower() else Color(0.6, 0.6, 0.68)


func _show_choice(step: Dictionary) -> void:
	_name_plate.visible = false
	_text.text = step.text
	_text.visible_ratio = 1.0
	_typing = false
	for opt in step.options:
		var b := UITheme.button(opt.text, _pick.bind(opt.goto))
		b.custom_minimum_size = Vector2(520, 48)
		b.add_theme_font_size_override("font_size", 19)
		_choices.add_child(b)


func _pick(label: String) -> void:
	_clear_choices()
	if label != "":
		_goto(label)
	_advance()


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()
		_choices.remove_child(c)


func _set_bg(name: String) -> void:
	var tex := _find_texture(BG_DIR + name)
	_bg_rect.texture = tex
	_bg_label.text = "" if tex or name == "" else "[ background: %s ]" % name
	# Each missing background gets its own tint so scenes still feel different.
	_bg_placeholder.color = Color.from_hsv(float(hash(name) % 360) / 360.0, 0.35, 0.13) if name != "" else Color("101826")


func _show_sprite(id: String, expression: String, slot: String) -> void:
	id = id.to_lower()
	if _sprites.has(id):
		_sprites[id].queue_free()
	var tex := _find_texture(CHAR_DIR + "%s_%s" % [id, expression])
	if tex == null:
		tex = _find_texture(CHAR_DIR + id)
	var info: Dictionary = _characters.get(id, {})
	var node: Control
	if tex:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		node = r
	else:
		node = PlaceholderSprite.new()
		node.tint = Color(info.get("color", "#93a3b5"))
		node.caption = "%s (%s)" % [info.get("name", id), expression]
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sprites stand on the bottom edge and are 90% of the screen tall.
	var x: float = SLOTS.get(slot, 0.5)
	node.anchor_left = x
	node.anchor_right = x
	node.anchor_top = 0.1
	node.anchor_bottom = 1.0
	node.offset_left = -200
	node.offset_right = 200
	_sprite_layer.add_child(node)
	_sprites[id] = node


func _play_music(name: String) -> void:
	if name == "stop":
		_music.stop()
		return
	for ext in [".ogg", ".mp3", ".wav"]:
		if ResourceLoader.exists(AUDIO_DIR + name + ext):
			_music.stream = load(AUDIO_DIR + name + ext)
			_music.play()
			return


static func _find_texture(base: String) -> Texture2D:
	for ext in [".png", ".jpg", ".jpeg", ".webp"]:
		if ResourceLoader.exists(base + ext):
			return load(base + ext)
	return null
