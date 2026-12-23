class_name RecordsBoard
extends Node3D
## The crew records' board on the corridor's wall, by the bunk room (Casper,
## Dec 23: "somewhere else to access, not tied to an NPC"): everybody with a
## story, how far along he is, and an amber mark on whoever has something for
## you. E in front of it opens CrewRecords.
## From afar the picture is soft and lined, an old hologram screen; it comes
## into focus when you stand in front of it and look (Casper, same day: "a bit
## too high definition on the wall ... until you interact or get closer").
## It is drawn once, off screen, and again only when something on it changed
## (looked at twice a second, and only while the corridor can be seen).

const SIZE := Vector2(1.16, 0.78)
const PX := Vector2i(1024, 688)
const COLS := 4
const CLEAR := Vector2(1.2, 2.0)        # metres: in focus up to here, all soft from there
const PASSING := 0.35                   # as clear as it gets while you only walk by

## The one looking about sets this: his eyes are on it.
var looked := false

var _face: ShaderMaterial
var _focus := 0.0
var _sig := ""
var _wait := 0.0
var _busy := false


## On a wall that faces +z before `yaw`; `at` is on the wall.
static func place(parent: Node3D, at: Vector3, yaw: float) -> RecordsBoard:
	var b := RecordsBoard.new()
	b.name = "RecordsBoard"
	b.position = at
	b.rotation.y = yaw + PI
	parent.add_child(b)
	var bezel := ShipKit.fitting("BezelTall", Color("5b6878"), UITheme.BLUE)
	bezel.rotation.z = PI / 2.0
	bezel.scale = Vector3(SIZE.y / 0.54, SIZE.x / 0.72, 1.0)
	b.add_child(bezel)
	var m := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = SIZE
	m.mesh = qm
	m.position.z = -0.014
	m.rotation.y = PI
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b._face = ShaderMaterial.new()
	b._face.shader = preload("res://scripts/records_board.gdshader")
	m.material_override = b._face
	b.add_child(m)
	return b


func _process(delta: float) -> void:
	_tune(delta)
	_wait -= delta
	if _wait > 0.0 or _busy or not is_visible_in_tree():
		return
	_wait = 0.5
	var sig := str([CrewFile.main_step(), int(CrewFile.total() * 100.0)] + CrewFile.people().map(func(id): return [Cast.short_of(id), CrewFile.status(id)[1], CrewFile.count(id)]))
	if sig != _sig:
		_sig = sig
		_draw_board()


## Into focus as you come up to it, out of it again as you leave.
func _tune(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var off := Vector2(cam.global_position.x, cam.global_position.z).distance_to(Vector2(global_position.x, global_position.z))
	var want := (1.0 - smoothstep(CLEAR.x, CLEAR.y, off)) * (1.0 if looked else PASSING)
	if is_equal_approx(want, _focus):
		return
	_focus = move_toward(_focus, want, delta * 2.6)
	_face.set_shader_parameter("focus", _focus)


## The picture: laid out in a viewport of its own, photographed, put away.
func _draw_board() -> void:
	_busy = true
	var vp := SubViewport.new()
	vp.size = PX
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var root := _layout()
	vp.add_child(root)
	# (His bust may still be on its way: HoloHeads.)
	var faces := root.find_children("Face", "TextureRect", true, false)
	for i in 120:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if i > 1 and faces.all(func(f): return f.texture != null):
			break
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_busy = false
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	_face.set_shader_parameter("picture", ImageTexture.create_from_image(img))


func _layout() -> Control:
	var back := ColorRect.new()
	back.theme = UITheme.build()
	back.color = Color("06263c")
	back.size = Vector2(PX)
	var col := VBoxContainer.new()
	UITheme.fill(col)
	col.offset_left = 34
	col.offset_right = -34
	col.offset_top = 18
	col.offset_bottom = -20
	col.add_theme_constant_override("separation", 12)
	back.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	col.add_child(top)
	var t := UITheme.title("Crew records", 52)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UITheme.title("Story %d%%" % int(CrewFile.total() * 100.0), 40, UITheme.GOLD))
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	for id in CrewFile.people():
		grid.add_child(_man(String(id)))
	return back


func _man(id: String) -> Control:
	var st := CrewFile.status(id)
	var n := CrewFile.count(id)
	var dead: bool = st[1] == "dead"
	var hot: bool = st[1] == "now"
	var p := Panel.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BLUE_DEEP, 0.5), UITheme.GOLD if hot else Color(UITheme.BLUE, 0.45), 8, 0))
	var face := HoloHeads.bust({"cast": id, "rank": Cast.info(id).get("rank", "private"), "role": Cast.info(id).get("role", "")}, 124, HoloHeads.DOWN if dead else HoloHeads.BLUE)
	face.name = "Face"
	face.set_anchors_preset(Control.PRESET_CENTER_TOP)
	face.offset_left = -62
	face.offset_right = 62
	face.offset_top = 4
	face.offset_bottom = 128
	p.add_child(face)
	var nm := UITheme.title(Cast.short_of(id), 25, UITheme.MUTED if dead else UITheme.TEXT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.anchor_right = 1
	nm.offset_top = 124
	p.add_child(nm)
	var bar := UITheme.bar("green" if st[1] == "done" else ("red" if dead else "blue"), 10)
	bar.max_value = maxi(1, int(n.all))
	bar.value = int(n.done)
	bar.anchor_right = 1
	bar.offset_left = 24
	bar.offset_right = -24
	bar.offset_top = 164
	bar.offset_bottom = 174
	p.add_child(bar)
	return p
