class_name ThanksScreen
extends Control
## The page at the end of the story as far as it is written: thank you, what
## you did, what there is still to do aboard, and on with the game (Casper: "add
## a screen that says like thanks for playing this far"). main.gd shows it once,
## after General Renn has talked in the brig. The Mixoo-1 flies on behind it.

signal closed        ## back to the ship
signal to_title

const LEFT := 84.0           ## from the edge of the screen
const WIDE := 440.0
const GUARD := 900           ## ms before a key shuts it (you may still be skipping the scene)

var _stage: CineStage
var _shade: TextureRect
var _dark: ColorRect
var _col: VBoxContainer
var _at := 0


func _init() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_dark)
	add_child(_dark)


## The numbers of this campaign so far: [[what, value], ...]
static func numbers() -> Array:
	var men := 0
	var kills := 0
	for t in RankRules.men() + RankRules.away() + Game.fallen:
		kills += int(Game.record_of(t).kills)
	for a in Game.armies:
		if a.faction == Game.REPUBLIC:
			for sq in a.squads:
				men += sq.troopers.size()
	var held := Game.planets.values().filter(func(p): return p.owner == Game.REPUBLIC).size()
	return [["Turn", str(Game.turn)], ["Worlds held", str(held)], ["Soldiers", str(men)], ["Kills", str(kills)], ["Killed in action", str(Game.fallen.size())]]


## What is still open on the ship and in the war: [[what, value, all of it done], ...]
static func open_still() -> Array:
	var out := []
	var done := 0
	var all := 0
	for id in CrewFile.people():
		var c := CrewFile.count(id)
		done += int(c.done)
		all += int(c.all)
	out.append(["Crew stories", "%d/%d" % [done, all], done >= all])
	var missing := Pods.all_missing().size()
	if missing > 0:
		out.append(["Missing crew", str(missing), false])
	var cores := Game.core_left()
	out.append(["Core worlds left", str(cores), cores <= 0])
	return out


## The names of those who fell, newest last ("" = nobody did).
static func in_memory(most := 6) -> String:
	var names := Game.fallen.map(func(t): return Ranks.called(t))
	names = names.filter(func(n): return n != "")
	if names.size() > most:
		return ", ".join(names.slice(0, most)) + " +%d" % (names.size() - most)
	return ", ".join(names)


func open() -> void:
	_clear()
	_at = Time.get_ticks_msec()
	_stage = CineStage.new()
	UITheme.fill(_stage)
	add_child(_stage)
	_shade = TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.0, 0.012, 0.035, 0.90), Color(0.0, 0.012, 0.035, 0.74), Color(0.0, 0.012, 0.035, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.32, 0.62])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 512
	gt.height = 4
	_shade.texture = gt
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_shade)
	add_child(_shade)
	_words()
	show()
	move_to_front()
	_stage.play("renn_onward")
	Sfx.music(Sfx.story_song_for("won"), -10.0, 3.0)
	# Out of the dark: first the ship, then the words, one after another.
	_stage.modulate.a = 0.0
	_shade.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_stage, "modulate:a", 1.0, 2.4)
	tw.tween_property(_shade, "modulate:a", 1.0, 1.6).set_delay(1.4)
	var i := 0
	for c in _col.get_children():
		c.modulate.a = 0.0
		tw.tween_property(c, "modulate:a", 1.0, 0.7).set_delay(1.8 + 0.22 * i)
		i += 1


func _clear() -> void:
	for c in [_stage, _shade, _col]:
		if is_instance_valid(c):
			c.queue_free()
	_stage = null
	_shade = null
	_col = null


func _words() -> void:
	_col = VBoxContainer.new()
	_col.anchor_top = 0.5
	_col.anchor_bottom = 0.5
	_col.offset_left = LEFT
	_col.offset_right = LEFT + WIDE
	_col.grow_vertical = Control.GROW_DIRECTION_BOTH
	_col.add_theme_constant_override("separation", 12)
	add_child(_col)
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	_col.add_child(top)
	top.add_child(UITheme.title("Thanks for playing this far", 40))
	top.add_child(UITheme.label("Main story: more in a later update", 18, UITheme.MUTED))
	_col.add_child(_gap(4))
	_col.add_child(_table("Your campaign", numbers()))
	var fell := in_memory()
	if fell != "":
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var pic := UITheme.line_icon("helmet", 20, UITheme.MUTED)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(pic)
		var l := UITheme.label("In memory: " + fell, 17, UITheme.MUTED, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		_col.add_child(row)
	_col.add_child(_gap(2))
	_col.add_child(_table("Still open", open_still()))
	_col.add_child(_gap(8))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_col.add_child(foot)
	var on := UITheme.call_to(UITheme.button("Keep playing", close))
	on.custom_minimum_size = Vector2(0, 50)
	on.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	on.size_flags_stretch_ratio = 1.6
	foot.add_child(on)
	var out := UITheme.button("Title screen", func(): _leave(to_title))
	out.custom_minimum_size = Vector2(0, 50)
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(out)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A head with a thin line under it, and a row for each: what on the left, its
## number on the right.
func _table(head: String, rows: Array) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.add_child(UITheme.title(head, 21))
	var line := ColorRect.new()
	line.color = Color(UITheme.LINE, 0.55)
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	for r in rows:
		var h := HBoxContainer.new()
		var what := UITheme.label(String(r[0]), 18, UITheme.MUTED)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(what)
		h.add_child(UITheme.label(String(r[1]), 18, UITheme.GREEN if r.size() > 2 and r[2] else UITheme.TEXT))
		box.add_child(h)
	return box


func close() -> void:
	_leave(closed)


func _leave(to: Signal) -> void:
	if not visible or Time.get_ticks_msec() - _at < GUARD:
		return
	hide()
	_clear()
	to.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
