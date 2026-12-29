class_name ShipThumbs
extends Node
## Little stills of each ship class for lists: every ship as a hologram. Each
## class is drawn once in a hidden viewport and kept as a texture; until then
## a list shows the line-art ship glyph, or nothing.
## Also builds the spinning 3D ship view for the ship drop-down.

signal rendered(kind: String)

const SHOT := Vector2i(480, 270)      # the ship as she is lit
const THUMB := Vector2i(320, 180)     # the hologram made of that
## Grey, for whoever shows it to tint: her light and dark sides pulled apart
## (lo..hi is what the picture has, some hulls are one plain grey), the seams of
## her plates, and a bright line round her.
const HOLO := "
shader_type canvas_item;
uniform sampler2D ship : source_color, filter_linear_mipmap;
uniform float lo = 0.1;
uniform float hi = 0.9;
float grey(vec2 at) {
	return dot(textureLod(ship, at, 0.6).rgb, vec3(0.3, 0.59, 0.11));
}
void fragment() {
	vec2 px = 1.0 / vec2(textureSize(ship, 0));
	float hull = texture(ship, UV).a;
	float gap = 0.0;
	for (int i = 0; i < 12; i++) {
		vec2 way = vec2(cos(float(i) * 0.5236), sin(float(i) * 0.5236));
		gap += 1.0 - textureLod(ship, UV + way * px * 4.5, 0.0).a;
	}
	float rim = smoothstep(0.5, 4.0, gap);
	float seam = abs(grey(UV + px * vec2(2.0, 0.0)) - grey(UV - px * vec2(2.0, 0.0))) + abs(grey(UV + px * vec2(0.0, 2.0)) - grey(UV - px * vec2(0.0, 2.0)));
	float lit = clamp((grey(UV) - lo) / (hi - lo), 0.0, 1.0);
	float v = mix(0.3, 0.92, lit) + min(seam * 0.6, 0.22);
	COLOR = vec4(vec3(mix(v, 1.0, rim * 0.85)), hull);
}
"

static var _holo := {}          # ship kind -> Texture2D
static var _dye: Shader
var _busy := {}


## A picture of this ship kind as a hologram, grey and bright: tint it
## (HoloHeads.BLUE, or HURT for a ship in trouble). Null while it's being drawn.
func holo(kind: String) -> Texture2D:
	if _holo.has(kind):
		return _holo[kind]
	if not _busy.has(kind) and is_inside_tree():
		_busy[kind] = true
		_render(kind)
	return null


## The same in a frame of its own for a row in a list.
func row_pic(kind: String, px: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = holo(kind)
	tr.modulate = HoloHeads.BLUE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.custom_minimum_size = px
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _render(kind: String) -> void:
	var vp := SubViewport.new()
	vp.size = SHOT
	add_child(vp)
	stage(vp, kind, "")
	var img := await _taken(vp)
	if img != null:
		img = await _dyed(img)
	_busy.erase(kind)
	if img != null:
		img.generate_mipmaps()
		_holo[kind] = ImageTexture.create_from_image(img)
		rendered.emit(kind)


## What a viewport shows after a few frames. It goes with it.
func _taken(vp: SubViewport) -> Image:
	for i in 3:
		await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return null
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img if img != null and not img.is_empty() else null


func _dyed(img: Image) -> Image:
	if _dye == null:
		_dye = Shader.new()
		_dye.code = HOLO
	var span := _span(img)
	img.generate_mipmaps()
	var vp := SubViewport.new()
	vp.size = THUMB
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var pic := ColorRect.new()
	pic.size = Vector2(THUMB)
	var m := ShaderMaterial.new()
	m.shader = _dye
	m.set_shader_parameter("ship", ImageTexture.create_from_image(img))
	m.set_shader_parameter("lo", span.x)
	m.set_shader_parameter("hi", span.y)
	pic.material = m
	vp.add_child(pic)
	return await _taken(vp)


## How dark and how bright the drawn part of a picture gets, 0..1, without the
## few darkest and brightest spots.
static func _span(img: Image) -> Vector2:
	var small := img.duplicate() as Image
	small.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var all := PackedFloat32Array()
	for y in 36:
		for x in 64:
			var c := small.get_pixel(x, y)
			if c.a > 0.6:
				all.append(c.get_luminance())
	if all.is_empty():
		return Vector2(0.0, 1.0)
	all.sort()
	var lo := all[int(all.size() * 0.06)]
	return Vector2(lo, maxf(all[int(all.size() * 0.9)], lo + 0.12))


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
static func spinning(a: Dictionary, px: Vector2i) -> SharpView:
	var svc := SharpView.new()
	svc.custom_minimum_size = Vector2(px)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	svc.add_child(vp)
	stage(vp, String(a.get("ship", "")), String(a.get("paint", "")), true)
	if px.x < px.y * 1.3:            # (a square frame: from further off, or her nose turns out of it)
		var cam: Camera3D = vp.find_children("*", "Camera3D", false, false)[0]
		cam.fov = 22
		cam.position *= 2.4
	return svc


## Turns with the clock, so a rebuilt panel carries on where it was.
class _Spinner extends Node3D:
	func _process(_d: float) -> void:
		rotation.y = Time.get_ticks_msec() / 1000.0 * 0.6
