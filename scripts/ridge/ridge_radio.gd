class_name RidgeRadio
extends PanelContainer
## The set in the trench, in the corner of the battle's screen (RidgeFight):
## a lamp for each hole, lit when something is close to it, and the one thing to
## pick each turn, Listen or Talk.

var battle: Node
var _lamps: Array = []
var _listen: Button
var _talk: Button
var _caps := {}                # button -> its key cap and words
var _t := 0.0


## One round lamp in a steel ring.
class Lamp extends Control:
	var lit := false:
		set(v):
			lit = v
			queue_redraw()
	var out := false               # (nobody left in there to press the button)
	var beat := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(44, 34)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _process(d: float) -> void:
		if lit:
			beat += d
			queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 17)
		var on := 0.0 if not lit else 0.82 + 0.18 * sin(beat * 7.0)
		if lit:
			for i in 5:
				draw_circle(c, 17.0 - i * 1.6, Color(1.0, 0.62, 0.16, 0.07 * on), true, -1, true)
		draw_circle(c, 10.5, Color("24333d"), true, -1, true)
		draw_arc(c, 10.5, 0, TAU, 28, Color("8fb4c6") if not out else Color("4d6470"), 1.6, true)
		draw_circle(c, 7.2, Color("3a2408").lerp(Color("ffb23c"), on), true, -1, true)
		if lit:
			draw_circle(c, 4.0, Color(1.0, 0.93, 0.7, on), true, -1, true)
		draw_circle(c + Vector2(-2.6, -2.8), 1.5, Color(1, 1, 1, 0.55 if lit else 0.2), true, -1, true)


func _init(b: Node) -> void:
	battle = b
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", BattleHud._smoke())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var head := UITheme.title("Field radio", 17)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	for i in 3:
		var one := VBoxContainer.new()
		one.add_theme_constant_override("separation", -1)
		one.mouse_filter = Control.MOUSE_FILTER_PASS
		var lamp := Lamp.new()
		one.add_child(lamp)
		var l := UITheme.label(String(RidgeFight.HOLES[i]).trim_prefix("Hole "), 14, UITheme.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		one.add_child(l)
		row.add_child(one)
		_lamps.append({"box": one, "lamp": lamp, "word": l})
	_listen = _button("L", "Listen", "listen", "Holes: stay down, hard to find\nDroids near the holes: shown\nHearing: %d tiles\nLasts: until your next turn" % int(RidgeFight.HEAR))
	_talk = _button("T", "Talk", "talk", "Holes: can move and shoot\nRange: %d tiles from the hole, until the recall\nDroids near the holes: not heard\nSight from a hole: %d tiles\nLasts: until your next turn" % [RidgeFight.LEASH, int(RidgeFight.EYES)])
	for b2 in [_listen, _talk]:
		col.add_child(b2)


func _button(key: String, words: String, what: String, tip: String) -> Button:
	var b := UITheme.key_button(key, words, func(): battle.radio_pick(what))
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(150, 42)
	return b


func fill() -> void:
	var m = battle.mission
	if not m is RidgeFight:
		hide()
		return
	show()
	var free: bool = battle.player_turn and not battle.busy
	var ask: bool = m.asks()
	for i in _lamps.size():
		var e: Dictionary = _lamps[i]
		var there: Array = (m.holes[i].men as Array).filter(func(u): return int(u.hp) > 0 and not m.is_back(u)) if i < m.holes.size() else []
		e.lamp.lit = m.lamp(i)
		e.lamp.out = there.is_empty()
		(e.word as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if e.lamp.lit else (UITheme.MUTED if not there.is_empty() else Color(UITheme.MUTED, 0.45)))
		e.box.tooltip_text = "%s\nMen: %d\nDroids: %s" % [RidgeFight.HOLES[i], there.size(), "close" if e.lamp.lit else "none close"]
	for e in [[_listen, "listen"], [_talk, "talk"]]:
		var b: Button = e[0]
		b.disabled = not ask or not free
		var picked: bool = m.choice == e[1]
		UITheme.call_to(b, picked or ask and free)
		if picked:
			b.add_theme_stylebox_override("disabled", UITheme.hot_box())
		else:
			b.remove_theme_stylebox_override("disabled")
		b.modulate = Color(1, 1, 1, 1.0 if ask or picked else 0.4)


## While it still has to be picked, the two buttons breathe.
func _process(delta: float) -> void:
	_t += delta
	if battle.mission is RidgeFight and battle.player_turn and not battle.busy and battle.mission.asks():
		var k := 0.82 + 0.18 * sin(_t * 4.0)
		_listen.modulate.a = k
		_talk.modulate.a = k
