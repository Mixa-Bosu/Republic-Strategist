class_name ShipThumbs
extends Node
## Little stills of each ship class for the command room's side panel
## (Casper, v0.19). Each class is rendered once in a hidden viewport and kept
## as a texture; until then the panel shows the line-art ship glyph.
## Also builds the spinning 3D ship view for the ship drop-down.

signal rendered(kind: String)

const THUMB := Vector2i(160, 90)

static var cache := {}          # ship kind -> Texture2D
static var _holo := {}         # the same, grey, for the hologram panes
var _busy := {}


## The still for this ship kind, or null while it's still being drawn.
func thumb(kind: String) -> Texture2D:
	if cache.has(kind):
		return cache[kind]
	if not _busy.has(kind) and is_inside_tree():
		_busy[kind] = true
		_render(kind)
	return null


func _render(kind: String) -> void:
	var vp := SubViewport.new()
	vp.size = THUMB
	add_child(vp)
	stage(vp, kind, "")
	for i in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	if img != null and not img.is_empty():
		cache[kind] = ImageTexture.create_from_image(img)
	vp.queue_free()
	_busy.erase(kind)
	if cache.has(kind):
		rendered.emit(kind)


## The same still as a blue hologram: grey and bright, tinted by whoever
## shows it (HoloHeads.BLUE, or red for a ship in trouble).
func holo(kind: String) -> Texture2D:
	if _holo.has(kind):
		return _holo[kind]
	var t := thumb(kind)
	if t == null:
		return null
	var img := t.get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.adjust_bcs(1.7, 1.05, 0.0)
	_holo[kind] = ImageTexture.create_from_image(img)
	return _holo[kind]


static func model_paths(kind: String) -> Array:
	return HoloMap.SHIP_MODELS.get(kind if kind != "frigate" else "mixoo", [])


## Lights, camera and the ship's model in a viewport. spin = turns slowly.
## paint = a ship's paint job id ("" for none). Returns the node holding the
## ship, so callers can turn it themselves.
static func stage(vp: SubViewport, kind: String, paint: String, spin := false) -> Node3D:
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.6, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.5
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_color = Color(0.45, 0.7, 1.0)
	rim.light_energy = 0.8
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 34
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.7, 1.0, 2.3), Vector3.ZERO)
	var holder: Node3D = _Spinner.new() if spin else Node3D.new()
	vp.add_child(holder)
	var m := Models.load_model(model_paths(kind))
	if m == null:
		var glyph := HoloMap.make_ship(kind)   # holo placeholder shape
		glyph.scale = Vector3.ONE * (2.4 / maxf(0.01, HoloMap.SHIP_LENGTH.get(kind, 0.035)))
		holder.add_child(glyph)
		return holder
	var bx := Models.bounds(m, Transform3D.IDENTITY)
	var longest: float = maxf(bx.size.x, maxf(bx.size.y, bx.size.z))
	if longest > 0.0:
		m.scale = Vector3.ONE * (2.4 / longest)
		m.position = -bx.get_center() * m.scale.x
	if paint != "" and Game.PAINTS.has(paint):
		var over := StandardMaterial3D.new()
		over.albedo_color = Game.PAINTS[paint].col
		over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = over
	holder.add_child(m)
	return holder


## A live, slowly turning view of one of your ships.
static func spinning(a: Dictionary, px: Vector2i) -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(px)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = px
	svc.add_child(vp)
	stage(vp, String(a.get("ship", "")), String(a.get("paint", "")), true)
	return svc


## Turns with the clock, so a rebuilt panel carries on where it was.
class _Spinner extends Node3D:
	func _process(_d: float) -> void:
		rotation.y = Time.get_ticks_msec() / 1000.0 * 0.6
