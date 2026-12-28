class_name SpaceSkies
## The skies behind the space battles and the space cutscenes. One panorama
## each (assets/sky, credits in its README), drawn by CineKit's sky shader,
## which adds its own sharp stars on top.

const DIR := "res://assets/sky/"

## energy: how bright the painting shows in a battle, low enough that hulls,
## bolts and name tags stand out (the cutscenes set their own); rot.y: swings it round.
## at: the best spot of the painting (0-1 across and down). The whole sky is
## turned so that spot hangs at SHOW, left of the planet when a battle opens,
## or at `to` (the same kind of angles).
## worlds: the worlds that always stand under it.
const SKIES := {
	"goldcloud": {"name": "Gold and violet cloud", "energy": 0.6, "rot": Vector3.ZERO, "at": Vector2(0.50, 0.50), "to": Vector2(30, 0),
		"worlds": ["coruscant", "anaxes", "naboo", "corellia", "alderaan", "kuat", "dantooine", "bothawui"]},
	"webs": {"name": "Teal and violet webs", "energy": 0.55, "rot": Vector3.ZERO, "at": Vector2(0.55, 0.50), "to": Vector2(36, -2),
		"worlds": ["umbara", "felucia", "kashyyyk", "rodia", "ilum", "onderon", "toydaria", "ylesia", "mimban"]},
	"storm": {"name": "Red storm clouds", "energy": 0.5, "rot": Vector3.ZERO, "at": Vector2(0.44, 0.42), "to": Vector2(36, 0),
		"worlds": ["mustafar", "geonosis", "dathomir", "serenno", "raxus", "nar_shaddaa", "ord_mantell"]},
	"spiral": {"name": "Violet spiral galaxies", "energy": 1.0, "rot": Vector3.ZERO, "at": Vector2(0.082, 0.60),
		"worlds": ["kamino", "christophsis", "mygeeto", "muunilinst", "cato_neimoidia", "lothal"]},
	"embers": {"name": "Orange and violet stars", "energy": 1.0, "rot": Vector3.ZERO, "at": Vector2(0.62, 0.40),
		"worlds": ["tatooine", "ryloth", "florrum", "utapau", "nal_hutta", "saleucami", "brentaal"]},
	"bluehaze": {"name": "Blue haze", "energy": 0.8, "rot": Vector3.ZERO, "at": Vector2(0.05, 0.61), "to": SUN,
		"worlds": ["mandalore", "carida", "chandrila", "corporate_hub"]},
	# The first three (v0.34), half as sharp: the story's shots still use the galaxy, the dev menu all.
	"galaxy": {"name": "Galaxy", "energy": 1.0, "rot": Vector3(0, 0, 0), "old": true},
	"corona": {"name": "Corona", "energy": 1.1, "rot": Vector3(0, 95, 0), "old": true},
	"redeclipse": {"name": "Red eclipse", "energy": 0.7, "rot": Vector3(0, 110, 55), "old": true},
}

## Where a painting's best spot goes: degrees left of straight ahead (+z, the
## way a battle opens) and above the horizon. The planet is low on the right.
const SHOW := Vector2(22, -19)
## Where SpaceStage's sun stands, in the same angles: a sky with a big glow of
## its own keeps it round the sun, so the light seems to come from there.
const SUN := Vector2(152, 30)

## Dev menu override: "" = each world keeps its own sky.
static var force := ""
static var _tex := {}


## Which sky a battle at this world (or deep-space key) gets. Stable per
## world, so going back to a world shows the same sky.
static func pick(where: String) -> String:
	if force != "" and SKIES.has(force):
		return force
	if where == "":
		return "galaxy"
	var names := []
	for n in SKIES:
		if where in SKIES[n].get("worlds", []):
			return n
		if not SKIES[n].has("old"):
			names.append(n)
	return names[absi(hash(where)) % names.size()]


## Turns a sky's best spot to where a battle opens, on CineKit's sky material,
## `by` degrees off it where the planet would hide it (WorldSights.SEATS).
static func fit(m: ShaderMaterial, sky: String, by := Vector2.ZERO) -> void:
	var s: Dictionary = SKIES.get(sky, {})
	var b := Basis.IDENTITY
	if s.has("at"):
		var lon: float = (s.at.x - 0.5) * TAU
		var down: float = s.at.y * PI
		var from := Vector3(sin(lon) * sin(down), cos(down), -cos(lon) * sin(down))
		var show: Vector2 = s.get("to", SHOW)
		if show != SUN:
			show += by
		var left := deg_to_rad(show.x)
		var up := deg_to_rad(show.y)
		var to := Vector3(sin(left) * cos(up), sin(up), cos(left) * cos(up))
		b = Basis.looking_at(from) * Basis.looking_at(to).transposed()
	m.set_shader_parameter("tilt", b)


static func texture(sky: String) -> Texture2D:
	if _tex.has(sky):
		return _tex[sky]
	var path := DIR + sky + ".jpg"
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_tex[sky] = t
	return t
