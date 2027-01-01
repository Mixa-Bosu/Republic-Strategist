class_name FindProp
extends Node3D
## A secret, waiting somewhere aboard (Finds): a little figure of the clone
## whose armour it opens, on a stand. It glints every few seconds, which is
## all the help you get.

const TALL := 0.16            # metres: he'd fit in your hand
const EVERY := 3.4            # seconds between glints
const GLINT := 0.55           # how long one lasts

var id := ""
var _rig: TrooperRig
var _glint: MeshInstance3D
var _t := 0.0
static var _star: ImageTexture


static func make(find: String) -> FindProp:
	var p := FindProp.new()
	p.id = find
	p.name = "Find_" + find
	return p


func _ready() -> void:
	var info: Dictionary = Finds.LIST[id]
	for m in stand():
		add_child(m)
	_rig = TrooperRig.create(TALL, Color.WHITE, Finds.look(String(info.kits[0][0])), false)
	_rig.anim_set = "hub"
	_rig.anim = "unarmed_idle"
	_rig.position.y = 0.017
	add_child(_rig)
	_rig.hold_still()
	# A little light of his own: he stands where the lamps don't.
	for m: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.get_surface_override_material_count():
			var tm := m.get_surface_override_material(i) as StandardMaterial3D
			if tm != null and tm.albedo_texture != null:
				tm.emission_enabled = true
				tm.emission_texture = tm.albedo_texture
				tm.emission_energy_multiplier = 0.3
	_glint = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	_glint.mesh = q
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.billboard_keep_scale = true
	gm.albedo_texture = star()
	gm.albedo_color = Color(String(info.tint)).lerp(Color.WHITE, 0.55)
	_glint.material_override = gm
	_glint.position = Vector3(0.012, 0.017 + TALL * 0.93, 0.03)
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glint)
	_set_glint(0.0)
	# (he's a toy: one frame in his pose is all the thinking he does)
	await get_tree().process_frame
	await get_tree().process_frame
	_rig.process_mode = Node.PROCESS_MODE_DISABLED


## What he stands on: a dark disc, a brighter one let into it.
static func stand() -> Array:
	var out := []
	for e in [[0.052, 0.058, 0.014, 0.007, Models.mat(Color("20262e"), 0.6, 0.4)], [0.048, 0.048, 0.003, 0.0155, Models.mat(Color("8f9aa6"), 0.7, 0.35)]]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = e[0]
		cm.bottom_radius = e[1]
		cm.height = e[2]
		cm.radial_segments = 32
		m.mesh = cm
		m.position.y = e[3]
		m.material_override = e[4]
		out.append(m)
	return out


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t = fmod(_t + delta, EVERY)
	_set_glint(sin(PI * _t / GLINT) if _t < GLINT else 0.0)


## As big on your screen from across the room as from over him.
func _set_glint(k: float) -> void:
	_glint.visible = k > 0.01
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var far := cam.global_position.distance_to(global_position) if cam != null else 1.0
	_glint.scale = Vector3.ONE * maxf(k * clampf(far * 0.42, 0.4, 2.4), 0.01)


## A four-pointed glint, drawn once.
static func star() -> ImageTexture:
	if _star == null:
		var n := 96
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := Vector2(absf(x - n * 0.5 + 0.5), absf(y - n * 0.5 + 0.5)) / (n * 0.5)
				var edge := clampf(1.0 - p.length(), 0.0, 1.0)
				var a := exp(-p.y * 24.0) * exp(-p.x * 3.0) + exp(-p.x * 24.0) * exp(-p.y * 3.0) + exp(-p.length_squared() * 70.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0) * edge))
		img.generate_mipmaps()
		_star = ImageTexture.create_from_image(img)
	return _star
