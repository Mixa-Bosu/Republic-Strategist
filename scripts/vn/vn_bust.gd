class_name VnBust
extends TextureRect
## A story character from the waist up, alive (v0.46; Casper, Dec 20: "body
## up shots instead of their full model on display"). It is the game's own
## 3D model in his current armour, playing his idle clip in a little world
## of his own, so the story always shows the clone you have in the hub.
##
## The story player stands one on a mark like any other sprite. Characters
## with no model (the Admiral, the droid) keep their drawn stand-in.

const HALF_WIDTH := 260.0      ## half its width on the 1280-wide stage
const TOP := 0.04              ## its top edge, as a part of the screen's height
const FROM := 0.66             ## metres up the model at the bottom edge
const TO := 1.96               ## ... and at the top edge
const DISTANCE := 3.3          ## how far back the camera stands
## Story ids that aren't the hub's ids. (The four who took 77th names keep
## their old ids in the game's data: Soi was Tessek, Cider was Pike, Marker
## was Sully and Bell was Torque.)
const ALIAS := {"tallis": "hc_navy", "cross": "hc_army", "soi": "tessek", "cider": "pike", "marker": "sully", "bell": "torque"}

var rig: TrooperRig
var _vp: SubViewport


## The look of a story character's model, or "" when he has none.
static func look_of(id: String) -> String:
	var cid: String = ALIAS.get(id, id)
	if not Cast.info(cid).is_empty():
		return Cast.look_of(cid)
	# The two who come down with the Steadfast, as the army has them.
	for n in Prologue.NEWCOMERS:
		if String(n.name).to_lower() == id:
			return TrooperRig.look_for(n)
	return ""


## A bust of `id` for a mark at `x` (0 to 1 across the screen): he turns a
## little towards the middle. Null when he has no model.
static func make(id: String, x: float) -> VnBust:
	var look := look_of(id)
	if look == "":
		return null
	var b := VnBust.new()
	b._build(ALIAS.get(id, id), look, x)
	return b


func _build(cid: String, look: String, x: float) -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(520, 692)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	texture = _vp.get_texture()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.58, 0.75)
	e.ambient_light_energy = 0.75
	env.environment = e
	_vp.add_child(env)
	# Lit from the front and above, towards the middle of the screen, with a
	# cold light on the far shoulder to lift him off the background.
	var side := 1.0 if x < 0.5 else -1.0
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24, 30.0 * side, 0)
	key.light_energy = 1.15
	_vp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.9 * side, 1.9, -0.9)
	rim.light_color = Color(0.4, 0.65, 1.0)
	rim.light_energy = 2.6
	rim.omni_range = 3.2
	_vp.add_child(rim)
	rig = TrooperRig.create(1.8, Color.WHITE, look, false)
	rig.rotation_degrees.y = (0.5 - x) * 60.0 if absf(x - 0.5) > 0.05 else 6.0
	_vp.add_child(rig)
	rig.stage(cid)     # Casper's idle clips, as everywhere off the hub floor
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.0
	var cam := Camera3D.new()
	var span := TO - FROM
	cam.fov = rad_to_deg(2.0 * atan(span * 0.5 / DISTANCE))
	_vp.add_child(cam)
	var mid := (FROM + TO) * 0.5
	cam.look_at_from_position(Vector3(0, mid - 0.1, DISTANCE), Vector3(0, mid + 0.012, 0), Vector3.UP)
	resized.connect(_fit)


func _ready() -> void:
	_fit()


## The picture is drawn at the real pixels it covers on screen.
func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0 or not is_inside_tree():
		return
	var k: float = get_viewport().get_final_transform().get_scale().x
	var px := size * k
	if px.y > 1200.0:
		px *= 1200.0 / px.y
	_vp.size = Vector2i(maxi(int(px.x), 16), maxi(int(px.y), 16))
