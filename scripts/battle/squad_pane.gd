class_name SquadPane
extends GlassPane
## The detachment down the left side of a ground battle: a blue hologram bust,
## his name, his health and the actions he has left. Amber = the one you
## command, red = hurt or bleeding, grey = out of the fight, a star = the man
## who leads them, a plaster = he has been down before (red: the next time kills
## him, there is no medic). Click a man to take him over.

signal picked(u: Dictionary)

const WIDE := 172.0

var _col: VBoxContainer
var _rows: Array[_Man] = []
var _sig := ""


func _init() -> void:
	super(0.06, false, 9)


func _ready() -> void:
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 3)
	add_child(_col)


## medic: is there one with them (Downed)?
func refresh(men: Array, selected: Dictionary, status: Callable, boss := {}, medic := true) -> void:
	var sig := ",".join(men.map(func(u): return str(u.t.get("uid", ""))))
	if sig != _sig:
		_sig = sig
		for c in _col.get_children():
			_col.remove_child(c)
			c.queue_free()
		_rows.clear()
		# Six men get tall rows; a bigger detachment packs closer.
		var h := clampf(400.0 / maxf(1.0, men.size()) - 3.0, 34.0, 56.0)
		for u in men:
			var m := _Man.new(u, h)
			m.pressed.connect(func(): picked.emit(m.u))
			_col.add_child(m)
			_rows.append(m)
		size = Vector2(WIDE, 0)
	for i in _rows.size():
		# (The same men in the next fight are new entries: he shows this
		# fight's health, not what he had left in the last one.)
		_rows[i].u = men[i]
		_rows[i].show_state(is_same(men[i], selected), String(status.call(men[i])), not boss.is_empty() and is_same(men[i], boss), medic)


class _Man extends Button:
	var u: Dictionary
	var _bust: TextureRect
	var _on := false
	var _status := ""
	var _lead := false
	var _star := UITheme.line_tex("star")      # (held here, or it's gone before it is painted)
	var _plaster := UITheme.line_tex("scar")
	var _mark: Control
	var _scar := 0             # 1: down before. 2: and the next time kills him

	func _init(who: Dictionary, h: float) -> void:
		u = who
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(WIDE - 18.0, h)
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var px := minf(h - 4.0, 46.0)
		if u.get("turret", false) or u.t.get("droid", false):
			_bust = UITheme.line_icon("tank" if u.get("tank", false) else "droid", int(px - 10), UITheme.LINE)
		else:
			_bust = HoloHeads.bust(u.t, int(px))
		_bust.position = Vector2(5, (h - px) * 0.5)
		_bust.size = Vector2(px, px)
		add_child(_bust)
		_mark = Control.new()      # (a child after the bust, or his shoulder covers it)
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mark.position = _bust.position + _bust.size - Vector2(8.0, 7.0)
		_mark.draw.connect(_draw_mark)
		add_child(_mark)

	func _draw_mark() -> void:
		if _scar > 0:
			_mark.draw_circle(Vector2.ZERO, 9.0, Color(0.02, 0.1, 0.18, 0.92))
			_mark.draw_texture_rect(_plaster, Rect2(-7, -7, 14, 14), false, UITheme.ACCENT if _scar == 2 else UITheme.GOLD)

	func show_state(on: bool, status: String, lead := false, medic := true) -> void:
		_on = on
		_lead = lead
		var again: bool = Downed.before(u.t) or u.get("fell", false)
		_scar = 0 if not again or int(u.hp) <= 0 else (2 if Downed.kills(u.t, medic, true) else 1)
		var tips := PackedStringArray()
		if lead:
			tips.append("%s leads" % u.t.name)
		if _scar > 0:
			tips.append("Down before. Next time: %s" % ("killed, no medic" if _scar == 2 else ("%d turns to stabilise" % Downed.TURNS if Downed.can_die(u.t) else "knocked out")))
		tooltip_text = "\n".join(tips)
		_status = status
		disabled = int(u.hp) <= 0
		_bust.modulate = HoloHeads.DOWN if disabled and _status == "" else (HoloHeads.HURT if int(u.hp) * 5 <= int(u.max_hp) * 2 else HoloHeads.BLUE)
		queue_redraw()
		_mark.queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if _on:
			draw_style_box(UITheme.box(UITheme.AMBER_DEEP, Color(UITheme.GOLD, 0.9), 10), r)
		elif is_hovered() and not disabled:
			draw_style_box(UITheme.box(Color(UITheme.BLUE_DEEP, 0.75), Color(UITheme.BLUE, 0.8), 10), r)
		var x := _bust.position.x + _bust.size.x + 9.0
		var w := size.x - x - 6.0
		var tall := size.y >= 46.0
		var ink := UITheme.AMBER_TEXT if _on else (Color(UITheme.MUTED, 0.7) if disabled else UITheme.TEXT)
		var y := size.y * 0.5 - (8.0 if tall else 4.0)
		var legs := mini(1, int(u.get("legs", 0))) if not disabled else 0
		var pips := maxi(2, int(u.ap))
		draw_string(UITheme.font(600), Vector2(x, y + 2.0), String(u.t.name), HORIZONTAL_ALIGNMENT_LEFT, w - 2.0 - 11.0 * (pips + legs), 15 if tall else 14, ink)
		if _lead:
			# (On the corner of his picture, so that a long name keeps its room.)
			var at := Vector2(_bust.position.x + _bust.size.x - 9.0, _bust.position.y + 7.0)
			draw_circle(at, 9.0, Color(0.02, 0.1, 0.18, 0.92))
			draw_texture_rect(_star, Rect2(at - Vector2(7, 7), Vector2(14, 14)), false, UITheme.TEXT)
		# Actions left: small diamonds by his name, and an arrow for a move he has to spare.
		if not disabled:
			var left := size.x + 2.0 - 11.0 * (pips + legs)
			if legs > 0:
				var a := Vector2(left + pips * 11.0, y - 3.0)
				draw_polyline(PackedVector2Array([a + Vector2(-3, -4.5), a + Vector2(2.5, 0), a + Vector2(-3, 4.5)]), UITheme.GOLD, 2.0, true)
			for i in pips:
				var c := Vector2(left + i * 11.0, y - 3.0)
				var d := PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(4.5, 0), c + Vector2(0, 4.5), c + Vector2(-4.5, 0)])
				draw_colored_polygon(d, UITheme.GOLD if i < int(u.ap) else Color(UITheme.LINE, 0.22))
		var most := int(u.max_hp)
		var py := y + (9.0 if tall else 6.0)
		var tone := HealthBar.tone(int(u.hp), most)
		HealthBar.paint(self, Rect2(x, py, w, 11.0 if tall else 8.0), int(u.hp), most, Color(tone, 0.4) if disabled else tone)
		if _status != "" and tall:
			draw_string(UITheme.font(500), Vector2(x, py + 23.0), _status, HORIZONTAL_ALIGNMENT_LEFT, w, 12, UITheme.ACCENT if disabled else UITheme.MUTED)
