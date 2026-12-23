class_name CastPortrait
extends SubViewportContainer
## A view of a story character's 3D model, rendered into a little viewport.
## live = keeps animating (dialogue, Story menu: breathing, glancing around);
## otherwise it renders once and freezes.
## framing "head" = head and shoulders, "body" = waist up (taller cards),
## "full" = all of him, his boots at the bottom edge (the crew records).

var id := ""
var rig: TrooperRig


static func make(char_id: String, px: int, live: bool) -> CastPortrait:
	return make_sized(char_id, Vector2i(px, px), live, "head")


static func make_sized(char_id: String, px: Vector2i, live: bool, framing := "head") -> CastPortrait:
	var c := CastPortrait.new()
	c.id = char_id
	c.stretch = true
	c.custom_minimum_size = Vector2(px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = px
	c.add_child(vp)
	var info := Cast.info(char_id)
	if info.has("droid"):
		stage_droid(vp, String(info.droid))   # Stew the cook (v0.58.1)
		return c
	# The bunk room's named clones have no "look" entry: their own paint too
	# (v0.54; they showed a plain trooper before), helmet off in the lockers.
	c.rig = stage(vp, Cast.look_of(char_id) if info.has("look") or Cast.BUNK.has(char_id) else String(info.get("look", "")), framing)
	if c.rig != null and Cast.CAST.has(char_id):
		c.rig.stage(char_id)   # Casper's idle clip, not a code pose (v0.36)
	if not live:
		# Render a few frames (the rig settles its pose), then freeze.
		c.ready.connect(func():
			await c.get_tree().create_timer(0.35).timeout
			if is_instance_valid(vp):
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return c


## Any clone's live portrait from his look (v0.54: a clone of yours talking,
## helmet off or on, as he really is).
static func make_look(look: String, px: int) -> CastPortrait:
	var c := CastPortrait.new()
	c.stretch = true
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	c.add_child(vp)
	c.rig = stage(vp, look, "head")
	return c


## Lights, a model and a camera in a viewport. Used for portraits and the
## Armoury's 3D headshots (one viewport per model, shared by every card).
static func stage(vp: SubViewport, look: String, framing := "head") -> TrooperRig:
	_studio(vp)
	var rig := TrooperRig.create(1.8, Color.WHITE, look, false)
	rig.rotation_degrees.y = 12
	vp.add_child(rig)
	var cam := Camera3D.new()
	vp.add_child(cam)
	if framing == "body":
		cam.fov = 30
		cam.look_at_from_position(Vector3(0.2, 1.3, 3.1), Vector3(0, 1.1, 0), Vector3.UP)
	elif framing == "full":
		cam.fov = 30
		cam.look_at_from_position(Vector3(0.2, 1.36, 3.72), Vector3(0, 0.93, 0), Vector3.UP)
	else:
		cam.fov = 26
		cam.look_at_from_position(Vector3(0.12, 1.58, 1.25), Vector3(0, 1.5, 0), Vector3.UP)
	return rig


## A droid's head and shoulders, in his own paint.
static func stage_droid(vp: SubViewport, _paint: String) -> void:
	_studio(vp)
	var cook := MessCook.create(Vector3(-0.1, 0.95, 0.42))
	cook.rotation_degrees.y = 20
	vp.add_child(cook)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 26
	cam.look_at_from_position(Vector3(0.12, 1.7, 1.45), Vector3(0, 1.63, 0.05), Vector3.UP)


## The tactical droid's (the Separatists' droid admirals, v0.98).
static func stage_officer(vp: SubViewport) -> void:
	_studio(vp)
	var d := VnDroid.create()
	if d == null:
		return
	d.still = true
	d.rotation_degrees.y = 14
	vp.add_child(d)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 21
	cam.look_at_from_position(Vector3(0.12, 1.78, 1.35), Vector3(0, 1.74, 0), Vector3.UP)


## The lights a portrait is taken in.
static func _studio(vp: SubViewport) -> void:
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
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
