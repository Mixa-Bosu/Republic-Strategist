class_name AnswerRow
extends Button
## One answer in a call or a talk: its number, what you say, and under that what
## it costs.

const FONT := 16

const TAG_COL := Color("6fd07a")

var need := 0.0      ## this wide, nothing you say is cut off
var _words: Label
var _row: HBoxContainer


## n = the key that picks it (0 = none); no = why it can't be picked, "" = it can.
static func make(n: int, words: String, cost := "", no := "", icon := "") -> AnswerRow:
	var b := AnswerRow.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 52 if cost != "" or no != "" else 34
	var row := HBoxContainer.new()
	UITheme.fill(row)
	row.offset_left = 12
	row.offset_right = -10
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	b._row = row
	if n > 0:
		var cap := UITheme.key_cap(str(n), Color("d8f3ff"), 14)
		cap.custom_minimum_size.x = 22
		row.add_child(cap)
	if icon != "":
		row.add_child(UITheme.line_icon(icon, 22, UITheme.LINE))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	b._words = UITheme.label(words, FONT)
	b._words.add_theme_font_override("font", UITheme.font(600))
	b.need = row.offset_left - row.offset_right + row.get_combined_minimum_size().x + UITheme.font(600).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x + 1.0
	col.add_child(b._words)
	if cost != "" or no != "":
		col.add_child(UITheme.label(no if no != "" else cost, 14, UITheme.ACCENT.lightened(0.15) if no != "" else UITheme.MUTED))
	for l: Label in col.get_children():
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if no != "":
		b.modulate = Color(1, 1, 1, 0.6)
	b.mark(false)
	return b


## What it brings you, in green at the far end ("+1").
func tag(words: String) -> void:
	var l := UITheme.label(words, 14, TAG_COL)
	l.add_theme_font_override("font", UITheme.font(700))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(l)
	need += l.get_combined_minimum_size().x + _row.get_theme_constant("separation")


## Amber: Enter takes this one.
func mark(on: bool) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(st, UITheme.hot_box() if on else UITheme.btn_box())
	_words.add_theme_color_override("font_color", UITheme.AMBER_TEXT if on else UITheme.TEXT)
