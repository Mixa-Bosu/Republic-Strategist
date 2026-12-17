class_name CastPortrait
extends SubViewportContainer
## A head-and-shoulders view of a story character's 3D model, rendered into a
## little viewport. live = keeps animating (dialogue); otherwise it renders
## once (cards in the Story menu).

var id := ""


static func make(char_id: String, px: int, live: bool) -> CastPortrait:
	var c := CastPortrait.new()
	c.id = char_id
	c.stretch = true
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.55, 0.75)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-20, 35, 0)
	key.light_energy = 1.1
	vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.6, 2.0, -0.8)
	rim.light_color = Color(0.4, 0.65, 1.0)
	rim.light_energy = 2.5
	rim.omni_range = 3.0
	vp.add_child(rim)
	var info := Cast.info(char_id)
	var rig := TrooperRig.create(1.8, Color("3fb8a8") if info.get("look", "") == "jedi" else Color.WHITE, String(info.get("look", "")), false)
	rig.rotation_degrees.y = 12
	vp.add_child(rig)
	var cam := Camera3D.new()
	cam.fov = 26
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.12, 1.58, 1.25), Vector3(0, 1.5, 0), Vector3.UP)
	if not live:
		# Render a few frames (the rig settles its pose), then freeze.
		c.ready.connect(func():
			await c.get_tree().create_timer(0.35).timeout
			if is_instance_valid(vp):
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return c
