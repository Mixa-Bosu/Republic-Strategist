class_name RoomWarm
extends CanvasLayer
## Gets the ship ready before you first set foot in her (v0.81, Casper:
## "walking into the medbay for the first time stuttered a ton ... add a
## little loading notification in the bottom somewhere"). The rooms behind
## shut doors aren't drawn, so the graphics card met each one's paint, lamps
## and reflections for the first time as its door opened, and the game stood
## still while it worked them out. This walks a camera through every room once,
## behind the title picture, with a note at the bottom of the screen saying
## which one it's on. It runs once each time the game is started.

const FRAMES := 5      # a view is held this long: a room's reflections take about eight frames

static var done := false

var busy := false
var _back: TextureRect
var _word: Label
var _bar: TextureProgressBar


func _init() -> void:
	layer = 90
	visible = false


func _ready() -> void:
	var under := ColorRect.new()
	under.color = Color("02060b")
	UITheme.fill(under)
	add_child(under)
	_back = TextureRect.new()
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_back.modulate = Color(0.45, 0.5, 0.56)
	UITheme.fill(_back)
	add_child(_back)
	under.mouse_filter = Control.MOUSE_FILTER_STOP
	var pane := PanelContainer.new()
	pane.theme = UITheme.build()
	pane.anchor_left = 0.5
	pane.anchor_right = 0.5
	pane.anchor_top = 1.0
	pane.anchor_bottom = 1.0
	pane.offset_left = -230
	pane.offset_right = 230
	pane.offset_top = -104
	pane.offset_bottom = -36
	pane.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pane.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.LINE, 14))
	add_child(pane)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pane.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	var what := UITheme.label("Getting the ship ready", 17, UITheme.TEXT)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(what)
	_word = UITheme.label("", 17, UITheme.MUTED)
	row.add_child(_word)
	_bar = UITheme.bar("blue", 8.0)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_bar)


## Look into every room of `room` (the command room) once, then call `then`.
func run(room: Node3D, then: Callable) -> void:
	busy = true
	var last := get_viewport().get_texture().get_image()
	if last != null and not last.is_empty():
		_back.texture = ImageTexture.create_from_image(last)
	show()
	var spots: Array = room.warm_spots()
	_bar.max_value = spots.size()
	_bar.value = 0
	_word.text = String(spots[0][0])
	# (one frame first, so the note is up before the work starts)
	await get_tree().process_frame
	await get_tree().process_frame
	var was_visible := room.visible
	room.warm(true)
	var cam := Camera3D.new()
	cam.fov = 100.0
	cam.near = 0.05
	room.add_child(cam)
	cam.make_current()
	for i in spots.size():
		var s: Array = spots[i]
		_word.text = String(s[0])
		cam.global_transform = Transform3D(Basis.looking_at((s[2] as Vector3) - s[1], Vector3.UP), s[1])
		for k in FRAMES:
			await get_tree().process_frame
		_bar.value = i + 1
	cam.queue_free()
	room.warm(false)
	room.visible = was_visible
	done = true
	busy = false
	_back.texture = null
	hide()
	then.call()
