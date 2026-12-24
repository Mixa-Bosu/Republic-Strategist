class_name VnBust
extends TextureRect
## A story character from the waist up, alive (v0.46; Casper, Dec 20: "body
## up shots instead of their full model on display"). It is the game's own
## 3D model in his current armour, playing his idle clip in a little world
## of his own, so the story always shows the clone you have in the hub.
##
## The story player stands one on a mark like any other sprite. The droid is
## the tactical droid of the battles (VnDroid). A character with no model
## keeps a drawn stand-in.

const HALF_WIDTH := 260.0      ## half its width on the 1280-wide stage
const TOP := 0.04              ## its top edge, as a part of the screen's height
const FROM := 0.66             ## metres up the model at the bottom edge
const TO := 1.96               ## ... and at the top edge
const DISTANCE := 3.3          ## how far back the camera stands
const DROID := "droid"         ## the story id of the tactical droid
const DROID_HALF := 350.0      ## his arms are long: half his picture's width
const DROID_UP := 0.13         ## he is a head taller: how much higher the camera looks
## Story ids that aren't the hub's ids. (The four who took 77th names keep
## their old ids in the game's data: Soi was Tessek, Cider was Pike, Marker
## was Sully and Bell was Torque.)
const ALIAS := {"tallis": "hc_navy", "cross": "hc_army", "soi": "tessek", "cider": "pike", "marker": "sully", "bell": "torque"}

## The light of each story picture on the men in front of it: [the lamp in
## front, its strength, the light on the far shoulder, its strength, the light
## all round, its strength]. Any other place gets HOUSE.
const HOUSE := [Color(1, 1, 1), 1.15, Color(0.4, 0.65, 1.0), 2.6, Color(0.5, 0.58, 0.75), 0.75]
const PLACES := {
	"separatist_lab": [Color(0.82, 1.0, 0.86), 0.85, Color(1.0, 0.34, 0.2), 3.0, Color(0.42, 0.54, 0.44), 0.7],
	"stasis_pod": [Color(0.8, 0.95, 1.0), 0.85, Color(0.35, 0.8, 1.0), 2.8, Color(0.38, 0.52, 0.66), 0.7],
	"convoy_hold": [Color(0.92, 0.94, 1.0), 0.85, Color(1.0, 0.58, 0.32), 3.6, Color(0.56, 0.5, 0.52), 0.65],
	"bastion_hangar": [Color(0.86, 0.93, 1.0), 1.1, Color(0.45, 0.68, 1.0), 2.8, Color(0.46, 0.56, 0.76), 0.72],
	"bastion_corridor": [Color(1.0, 0.74, 0.62), 0.9, Color(1.0, 0.2, 0.1), 4.0, Color(0.64, 0.38, 0.36), 0.7],
	"mixoo_command": [Color(0.78, 0.89, 1.0), 0.95, Color(0.3, 0.62, 1.0), 3.0, Color(0.38, 0.5, 0.74), 0.7],
	"bastion_bulkhead": [Color(1.0, 0.78, 0.66), 0.9, Color(1.0, 0.26, 0.12), 3.8, Color(0.6, 0.4, 0.38), 0.7],
	"bastion_bulkhead_bag": [Color(1.0, 0.78, 0.66), 0.9, Color(1.0, 0.26, 0.12), 3.8, Color(0.6, 0.4, 0.38), 0.7],
	"mixoo_bunks": [Color(1.0, 0.93, 0.84), 0.95, Color(1.0, 0.72, 0.42), 2.4, Color(0.44, 0.46, 0.56), 0.7],
	"mixoo_hangar": [Color(0.88, 0.94, 1.0), 1.1, Color(0.5, 0.72, 1.0), 2.6, Color(0.46, 0.54, 0.7), 0.75],
	"mixoo_medbay": [Color(0.95, 1.0, 1.0), 1.15, Color(0.6, 0.9, 1.0), 2.2, Color(0.54, 0.62, 0.7), 0.8],
	"venator_bridge": [Color(0.76, 0.87, 1.0), 0.9, Color(0.4, 0.65, 1.0), 3.0, Color(0.38, 0.48, 0.72), 0.7],
	"venator_bridge_damaged": [Color(1.0, 0.8, 0.66), 0.75, Color(1.0, 0.42, 0.14), 3.8, Color(0.5, 0.4, 0.46), 0.65],
	"anaxes_canyon": [Color(1.0, 0.95, 0.86), 1.4, Color(1.0, 0.76, 0.54), 2.2, Color(0.62, 0.62, 0.66), 0.85],
	"anaxes_outpost": [Color(1.0, 0.95, 0.86), 1.4, Color(1.0, 0.8, 0.6), 2.2, Color(0.62, 0.62, 0.66), 0.85],
	"memory_street": [Color(0.72, 0.82, 1.0), 0.8, Color(1.0, 0.32, 0.4), 3.6, Color(0.34, 0.42, 0.66), 0.6],
	"memory_steps": [Color(1.0, 0.8, 0.66), 0.85, Color(1.0, 0.5, 0.2), 4.0, Color(0.46, 0.4, 0.6), 0.65],
	"outpost_comms": [Color(1.0, 0.92, 0.82), 0.95, Color(1.0, 0.76, 0.5), 3.0, Color(0.54, 0.49, 0.45), 0.7],
}

var rig: TrooperRig            ## the clone, or ...
var droid: VnDroid             ## ... the droid
var _vp: SubViewport
var _env: Environment
var _key: DirectionalLight3D
var _rim: OmniLight3D


## The look of a story character's model, or "" when he has none.
static func look_of(id: String) -> String:
	var cid: String = ALIAS.get(id, id)
	if not Cast.info(cid).is_empty():
		return Cast.look_of(cid)
	if id.begins_with("lad"):
		return TrooperRig.look_for(Pods.lad(id))     # (the first two from Kamino)
	# The two who come down with the Steadfast, as the army has them.
	for n in Prologue.NEWCOMERS:
		if String(n.name).to_lower() == id:
			return TrooperRig.look_for(n)
	return ""


## A bust of `id` for a mark at `x` (0 to 1 across the screen): he turns a
## little towards the middle. Null when he has no model.
static func make(id: String, x: float) -> VnBust:
	var machine: VnDroid = VnDroid.create() if id == DROID else null
	var look := look_of(id) if machine == null else ""
	if look == "" and machine == null:
		return null
	var b := VnBust.new()
	b.droid = machine
	b._build(ALIAS.get(id, id), look, x)
	return b


## Half its width on the stage.
func half() -> float:
	return HALF_WIDTH if droid == null else DROID_HALF


## [show id sad]: his mood's idle, from GesturePick.mood_idle ("" = his own).
func mood(clip: String) -> void:
	if clip != "" and rig != null:
		rig.anim = clip
		rig.anim_cycle = []


## He talks with his hands.
func say(text: String) -> void:
	if droid != null:
		droid.say(text)
		return
	var g := GesturePick.for_line(text)
	if g != "":
		rig.gesture(g, 0.35)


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
	env.environment = e
	_vp.add_child(env)
	_env = e
	# Lit from the front and above, towards the middle of the screen, with a
	# light on the far shoulder to lift him off the background (see stand_in).
	var side := 1.0 if x < 0.5 else -1.0
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24, 30.0 * side, 0)
	_vp.add_child(key)
	_key = key
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.9 * side, 1.9, -0.9)
	rim.omni_range = 3.2
	_vp.add_child(rim)
	_rim = rim
	stand_in("")
	var who: Node3D = droid
	if droid == null:
		rig = TrooperRig.create(1.8, Color.WHITE, look, false)
		who = rig
	who.rotation_degrees.y = (0.5 - x) * 60.0 if absf(x - 0.5) > 0.05 else 6.0
	_vp.add_child(who)
	if rig != null:
		rig.stage(cid)     # Casper's idle clips, as everywhere off the hub floor
	for mi in who.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.0
	var cam := Camera3D.new()
	var span := TO - FROM
	cam.fov = rad_to_deg(2.0 * atan(span * 0.5 / DISTANCE))
	_vp.add_child(cam)
	var mid := (FROM + TO) * 0.5 + (DROID_UP if droid != null else 0.0)
	cam.look_at_from_position(Vector3(0, mid - 0.1, DISTANCE), Vector3(0, mid + 0.012, 0), Vector3.UP)
	resized.connect(_fit)


## Lights him the way the place behind him is lit, by the picture's name.
func stand_in(place: String) -> void:
	var l: Array = PLACES.get(place, HOUSE)
	_key.light_color = l[0]
	_key.light_energy = l[1]
	_rim.light_color = l[2]
	_rim.light_energy = l[3]
	_env.ambient_light_color = l[4]
	_env.ambient_light_energy = l[5]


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
