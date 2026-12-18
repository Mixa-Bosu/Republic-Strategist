class_name SpaceSkies
## Painted space backdrops behind the space battle map (v0.34).
## Skyboxes from OpenGameArt (see README credits): galaxy by hc
## (hackcraft.de), corona and red eclipse by Ulukai. Each one was turned
## from six cube faces into one panorama for Godot's PanoramaSkyMaterial.

const DIR := "res://assets/sky/"

## energy: how bright the painting shows; rot: turns the sky so its best
## part sits under the camera (the map camera looks down 30-58 degrees,
## towards +z). Godot turns the sky Z first, then X, then Y: tilt with Z,
## then swing it round with Y (the eclipse sits at 110 degrees, 11 up).
const SKIES := {
	"galaxy": {"name": "Galaxy", "energy": 1.0, "rot": Vector3(0, 0, 0)},
	"corona": {"name": "Corona", "energy": 1.1, "rot": Vector3(0, 95, 0)},
	"redeclipse": {"name": "Red eclipse", "energy": 0.7, "rot": Vector3(0, 110, 55)},
}

## Dev menu override: "" = each world keeps its own sky.
static var force := ""
static var _tex := {}


## Which sky a battle at this world (or deep-space key) gets. Stable per
## world, so going back to a world shows the same sky.
static func pick(where: String) -> String:
	if force != "" and SKIES.has(force):
		return force
	var names := SKIES.keys()
	if where == "":
		return names[0]
	return names[absi(hash(where)) % names.size()]


static func texture(sky: String) -> Texture2D:
	if _tex.has(sky):
		return _tex[sky]
	var path := DIR + sky + ".jpg"
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex[sky] = t
	return t


## The environment for the map camera: a copy of the one the scene already
## shows (so ships keep exactly the light they had) with the sky behind.
## The hub's WorldEnvironment is the one Godot uses for the whole window,
## so the map's own WorldEnvironment is only the fallback.
static func backdrop(node: Node3D, where: String, fallback: Environment) -> Environment:
	var base: Environment = fallback
	var w := node.get_world_3d()
	if w and w.environment:
		base = w.environment
	var e: Environment = base.duplicate() if base else Environment.new()
	apply(e, where)
	return e


## Puts the sky on the environment, or goes back to the plain black one
## when the image is missing.
static func apply(e: Environment, where: String) -> String:
	var sky := pick(where)
	var t := texture(sky)
	if t == null:
		e.background_mode = Environment.BG_COLOR
		return ""
	var mat := PanoramaSkyMaterial.new()
	mat.panorama = t
	mat.energy_multiplier = float(SKIES[sky].energy)
	var s := Sky.new()
	s.sky_material = mat
	e.sky = s
	var r: Vector3 = SKIES[sky].rot
	e.sky_rotation = Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))
	e.background_mode = Environment.BG_SKY
	# The light stays the scene's own: the sky is only a backdrop and must
	# not tint the ships (a red eclipse would turn every hull red).
	if e.ambient_light_source == Environment.AMBIENT_SOURCE_BG:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	return sky
