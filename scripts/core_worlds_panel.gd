class_name CoreWorldsPanel
extends PanelContainer
## The fold-out under the core-world counter in the war strip (Casper, v0.19):
## which Separatist core worlds are still standing, what each one does for
## them, and what taking it costs them. Click a world to find it on the map.

signal focus_requested(pid: String)

var _col: VBoxContainer
var _tween: Tween


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.frame(Color(0.012, 0.03, 0.06, 0.97), UITheme.BLUE, 12))
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size.x = 380
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	add_child(_col)
	visible = false


func fold_out() -> void:
	if visible:
		return
	_build()
	visible = true
	reset_size()
	pivot_offset = Vector2(size.x * 0.5, 0)
	scale = Vector2(1, 0.02)
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale:y", 1.0, 0.26)
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)


func fold_in() -> void:
	if not visible:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "scale:y", 0.02, 0.16)
	_tween.tween_property(self, "modulate:a", 0.0, 0.16)
	_tween.chain().tween_callback(func(): visible = false)


func _build() -> void:
	for c in _col.get_children():
		c.queue_free()
	var t := UITheme.label("SEPARATIST CORE WORLDS REMAINING", 15, UITheme.ORANGE)
	t.add_theme_font_override("font", UITheme.kfont())
	_col.add_child(t)
	_col.add_child(UITheme.label("The worlds that keep the droid war machine running, like Kamino and Coruscant keep ours. Take them all to win the war.", 12, UITheme.MUTED, true))
	for c in Galaxy.CIS_CORE:
		var pid: String = c.id
		if not Game.planets.has(pid):
			continue
		var held: bool = Game.core_held(pid)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 52
		b.add_theme_stylebox_override("hover", UITheme.box(Color(UITheme.ORANGE, 0.08), Color(UITheme.ORANGE, 0.6), 0, 4))
		b.pressed.connect(func(): focus_requested.emit(pid))
		b.tooltip_text = "Find %s on the holotable." % Game.planets[pid].name
		_col.add_child(b)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UITheme.fill(row)
		row.offset_left = 4
		row.offset_right = -4
		b.add_child(row)
		var ic := CoreIcon.new()
		ic.col = Game.FACTION_COLOR[Game.CIS].lightened(0.25) if held else Color("6fd18b")
		ic.custom_minimum_size = Vector2(28, 28)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(txt)
		var nm := UITheme.label("%s  ·  %s" % [Game.planets[pid].name.to_upper(), c.role], 14, UITheme.TEXT if held else UITheme.MUTED)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt.add_child(nm)
		var sub := UITheme.label(String(c.about) if held else "Taken: %s" % c.effect, 11, UITheme.MUTED if held else Color("6fd18b"), true)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt.add_child(sub)
		var tag := UITheme.label("HELD" if held else "TAKEN", 12, Game.FACTION_COLOR[Game.CIS].lightened(0.3) if held else Color("6fd18b"))
		tag.add_theme_font_override("font", UITheme.kfont())
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(tag)
	if Game.core_left() == 0:
		_col.add_child(UITheme.label("All of them are ours. The Separatists are finished.", 13, UITheme.GOLD, true))


## The hexagon core-world icon (SpaceIcons "core").
class CoreIcon extends Control:
	var col := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		SpaceIcons.draw(self, "core", Rect2(Vector2.ZERO, size), col, maxf(1.2, size.x / 14.0))
