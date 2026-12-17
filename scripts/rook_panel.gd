extends PanelContainer
## Talk with Commander Rook about winning a world over: propaganda, walking
## the markets yourself, or meeting the officials. Opened from the planet
## panel of a world you hold (Economy.TALKS).

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
const PORTRAIT := "res://assets/vn/characters/rook_neutral.png"

var _pid := ""
var _mood: Label
var _line: RichTextLabel
var _opts: VBoxContainer


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -330
	offset_right = 330
	offset_top = -230
	offset_bottom = 230
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.97), UITheme.BLUE, 16))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var pic := TextureRect.new()
	if ResourceLoader.exists(PORTRAIT):
		pic.texture = load(PORTRAIT)
	pic.custom_minimum_size = Vector2(170, 0)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	row.add_child(col)
	col.add_child(UITheme.label("CMDR. ROOK", 14, UITheme.ORANGE))
	_mood = UITheme.label("", 18, UITheme.TEXT)
	col.add_child(_mood)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = true
	_line.scroll_active = false
	_line.add_theme_font_size_override("normal_font_size", 15)
	col.add_child(_line)
	_opts = VBoxContainer.new()
	_opts.add_theme_constant_override("separation", 6)
	col.add_child(_opts)
	var close_b := UITheme.button("That's all, Rook", close)
	col.add_child(close_b)


func open(pid: String) -> void:
	_pid = pid
	var p: Dictionary = Game.planets[pid]
	_line.text = "%s, Commander. %s" % [p.name, _opener(p)]
	show()
	move_to_front()
	_refresh()


func close() -> void:
	hide()


func _opener(p: Dictionary) -> String:
	var r: int = Game.econ.rep(p)
	if r >= 70:
		return "They love us down there. Let's keep it that way."
	if r >= 40:
		return "People are friendly. A little effort and they'll be loyal."
	if r >= 10:
		return "Calm enough. Nobody's cheering yet."
	if r > -20:
		return "Uneasy. They don't know what we want from them."
	if r > -50:
		return "They don't trust us. Prices are creeping up and there's talk of trouble."
	return "This world is close to rebellion. Someone's been paying droid mercs. We need to fix this, fast."


func _refresh() -> void:
	var p: Dictionary = Game.planets[_pid]
	var E = Game.econ
	_mood.text = "%s: %s (%+d)" % [p.name.to_upper(), E.rep_name(p), E.rep(p)]
	for c in _opts.get_children():
		c.queue_free()
	for id in E.TALKS:
		var t: Dictionary = E.TALKS[id]
		var cost := []
		if int(t.credits) > 0:
			cost.append("%d cr" % E.price(int(t.credits), p))
		if int(t.supplies) > 0:
			cost.append("%d supplies" % int(t.supplies))
		var wait: float = E.talk_wait(p, id)
		var label := "%s  ·  %s" % [t.name, ", ".join(cost) if not cost.is_empty() else "free"]
		if wait > 0.0:
			label = "%s  ·  again in %s" % [t.name, GS.duration_text(wait)]
		var b := UITheme.button(label, func(): _pick(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = wait > 0.0
		b.set_meta("help", "Rook: \"%s\"  (+%d reputation)" % [t.rook, int(t.rep)])
		b.mouse_entered.connect(func():
			if wait <= 0.0:
				_line.text = "[color=#9fb4d0]Rook:[/color] %s" % t.rook)
		_opts.add_child(b)


func _pick(id: String) -> void:
	var t: Dictionary = Game.econ.TALKS[id]
	var res: String = Game.econ.talk(_pid, id)
	_line.text = "[color=#f08a24]You:[/color] %s\n\n%s" % [t.you, res]
	Sfx.play("ui_confirm")
	_refresh()
