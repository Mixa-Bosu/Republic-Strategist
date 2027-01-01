class_name HoloSpeaker
extends HBoxContainer
## Someone on the comm: his blue hologram bust and what he says in a glass
## box beside it (space battles: the crew, the enemy, Hunker's lessons). Put
## it anywhere; it grows upwards from its bottom left corner.

const FACE := 84

var who: Label
var text: Label
var extra: HBoxContainer      # room for a button next to the name
var _bust: Control
var _box: PanelContainer
var _shape: SpeechShape
var _face := "-"


func _init(width := 330.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 18)
	_bust = Control.new()
	_bust.custom_minimum_size = Vector2(FACE, FACE)
	_bust.size_flags_vertical = Control.SIZE_SHRINK_END
	_bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bust.draw.connect(func(): GlassPane.draw_disc(_bust, Vector2(FACE * 0.5, FACE - 2.0), FACE * 0.52))
	add_child(_bust)
	_box = PanelContainer.new()
	_shape = UITheme.speech_box(12)
	_box.add_theme_stylebox_override("panel", _shape)
	_box.resized.connect(_point)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.size_flags_vertical = Control.SIZE_SHRINK_END
	add_child(_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	_box.add_child(col)
	extra = HBoxContainer.new()
	extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(extra)
	who = UITheme.label("", 14, UITheme.MUTED)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extra.add_child(who)
	text = UITheme.label("", 16, UITheme.TEXT, true)
	text.custom_minimum_size.x = width - FACE - 42.0
	col.add_child(text)


## Whose bust it is: a story clone's id, HoloHeads.DROID for a droid admiral
## (a red edge), or "" for someone without a face here (an enemy captain): no
## bust, a red edge. him: a man who isn't in the story, as HoloHeads.bust()
## takes one.
func show_face(cid: String, him := {}) -> void:
	if cid == _face:
		return
	_face = cid
	for c in _bust.get_children():
		c.queue_free()
	_bust.visible = cid != ""
	_shape.border_color = UITheme.ACCENT if cid in ["", HoloHeads.DROID] else UITheme.LINE
	if cid != "":
		var b := HoloHeads.bust(him if not him.is_empty() else {"cast": cid}, FACE)
		b.size = Vector2(FACE, FACE)
		_bust.add_child(b)
	_box.queue_redraw()
	_point()


## The box points at his face. (Both stand on the same line, whatever he says.)
func _point() -> void:
	if _bust.visible:
		_shape.point_at(SpeechShape.LEFT, Vector2(-99.0, _box.size.y - FACE * 0.55), _box)
	else:
		_shape.blunt(_box)


## Its bottom left corner, on the screen.
func stand_at(bottom_left: Vector2) -> void:
	size = Vector2.ZERO      # as tall as the words need, no taller
	position = bottom_left - Vector2(0, size.y)
