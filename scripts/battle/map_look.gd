class_name MapLook
extends RefCounted
## The sky, the light and the haze over a ground battle. Two tables:
## LOOKS is the hour and the weather (the same names as CineWeather.LOOKS, so
## the field stands under the sky the gunship came down through), LAND is what
## the world itself adds. BOTH is for the pairs that want their own numbers.
##
## The skies are Poly Haven photos (CC0), assets/sky/map_*.jpg: the upper half
## only, the sun turned to the middle column. See map_sky.gdshader.

const DIR := "res://assets/sky/map_%s.jpg"

## sky: the photo. tint/sat/gain/curve: its grade. haze: the colour of the
## air at the horizon (and the fog on the field, a shade darker), haze_high:
## how far up it reaches. sun, sun_e, pitch, yaw: the DirectionalLight.
## ambient: energy of the sky's own light on everything, fill: a colour mixed
## into it ("fill_n" = how much). fog: [starts at, full at, how thick] metres.
## glow, sat_all, contrast: the finish on the whole picture. ground_fog: the
## fog that lies on the ground (MireFog.LOOKS). unseen: the colour over ground
## nobody sees (else SightView's own for that weather).
const DAY := {"sky": "cumulus", "tint": "ffffff", "sat": 1.0, "gain": 1.15, "curve": 1.15, "haze": "b4c3cf", "haze_high": 0.13, "haze_most": 0.8,
	"sun": "fff1da", "sun_e": 1.35, "pitch": -48.0, "yaw": 62.0, "ambient": 0.75, "fill": "9fb4cc", "fill_n": 0.35,
	"fog": [30.0, 230.0, 0.7], "glow": 0.35, "sat_all": 1.0, "contrast": 1.04, "exposure": 1.4}
const LOOKS := {
	"day": {},
	"dusk": {"sky": "sunset", "sat": 1.05, "gain": 1.1, "curve": 1.2, "haze": "c98f78", "haze_high": 0.09, "haze_most": 0.6,
		"sun": "ffb877", "sun_e": 1.5, "pitch": -24.0, "yaw": 78.0, "ambient": 0.62, "fill": "7d86b8", "fill_n": 0.5, "glow": 0.5},
	"city_dusk": {"sky": "pinkclouds", "tint": "ffe6d0", "sat": 1.05, "gain": 1.15, "curve": 1.25, "haze": "8f7f8c", "haze_high": 0.2, "haze_most": 0.75,
		"sun": "ffc089", "sun_e": 1.45, "pitch": -28.0, "yaw": 74.0, "ambient": 0.65, "fill": "8a94b8", "fill_n": 0.6, "glow": 0.5, "fog": [40.0, 260.0, 0.72]},
	"night": {"sky": "stars", "tint": "a9b9e0", "sat": 0.35, "gain": 0.55, "curve": 2.0, "haze": "26324a", "haze_high": 0.22, "haze_most": 0.8,
		"sun": "b9cdff", "sun_e": 1.25, "pitch": -38.0, "yaw": 118.0, "ambient": 1.5, "fill": "5f78ac", "fill_n": 0.75,
		"fog": [26.0, 210.0, 0.75], "glow": 0.6},
	"city_night": {"sky": "broken", "tint": "6f7fc0", "sat": 0.5, "gain": 0.5, "curve": 1.7, "haze": "4a3a3a", "haze_high": 0.2, "haze_most": 0.9,
		"sun": "b4c2ff", "sun_e": 1.1, "pitch": -46.0, "yaw": 70.0, "ambient": 1.4, "fill": "746f92", "fill_n": 0.7, "glow": 0.65, "fog": [40.0, 240.0, 0.75]},
	"umbara": {"sky": "storm", "tint": "8078c0", "sat": 0.35, "gain": 0.62, "curve": 1.5, "haze": "2c2742", "haze_high": 0.2, "haze_most": 0.85,
		"sun": "c0b8ff", "sun_e": 1.2, "pitch": -50.0, "yaw": 120.0, "ambient": 1.35, "fill": "6a6690", "fill_n": 0.75,
		"fog": [24.0, 190.0, 0.8], "glow": 0.7, "sat_all": 0.85},
	"storm": {"sky": "storm", "tint": "c4d6ea", "sat": 0.7, "gain": 0.8, "curve": 1.4, "haze": "6c7c8a", "haze_high": 0.13, "haze_most": 0.8,
		"sun": "d2e0f0", "sun_e": 0.8, "pitch": -56.0, "yaw": 60.0, "ambient": 0.85, "fill": "7f94ab", "fill_n": 0.5,
		"fog": [24.0, 200.0, 0.75], "glow": 0.5},
	"snow": {"sky": "snowcloud", "tint": "eef4ff", "sat": 0.9, "gain": 1.15, "curve": 1.15, "haze": "b4c0ce", "haze_high": 0.14, "haze_most": 0.85,
		"sun": "fff0dc", "sun_e": 0.95, "pitch": -30.0, "yaw": 84.0, "ambient": 0.62, "fill": "8fa6c8", "fill_n": 0.55,
		"fog": [22.0, 190.0, 0.78], "glow": 0.3, "exposure": 1.38},
	"night_snow": {"sky": "stars", "tint": "8fb0ff", "sat": 0.6, "gain": 0.6, "curve": 1.9, "haze": "3c4a66", "haze_high": 0.13, "haze_most": 0.8,
		"sun": "c4d4ff", "sun_e": 1.0, "pitch": -40.0, "yaw": 118.0, "ambient": 0.85, "fill": "5470a8", "fill_n": 0.6,
		"fog": [22.0, 190.0, 0.78], "glow": 0.5},
	"sand": {"sky": "streaks", "tint": "ffd2a4", "sat": 0.75, "gain": 1.15, "curve": 1.25, "haze": "c08a5e", "haze_high": 0.18, "haze_most": 0.85,
		"sun": "ffdcae", "sun_e": 1.45, "pitch": -36.0, "yaw": 74.0, "ambient": 0.7, "fill": "a59a9c", "fill_n": 0.45,
		"fog": [26.0, 215.0, 0.72], "glow": 0.45, "sat_all": 0.92},
	"dust": {"sky": "evening", "tint": "fff0da", "sat": 0.8, "gain": 1.15, "curve": 1.15, "haze": "c8b492", "haze_high": 0.15, "haze_most": 0.8,
		"sun": "ffe6bc", "sun_e": 1.45, "pitch": -34.0, "yaw": 70.0, "ambient": 0.7, "fill": "9aa6b4", "fill_n": 0.4,
		"fog": [28.0, 230.0, 0.7], "glow": 0.4},
	"ash": {"sky": "storm", "tint": "c0705a", "sat": 0.5, "gain": 0.6, "curve": 1.5, "haze": "5a2c1e", "haze_high": 0.3, "haze_most": 0.9,
		"sun": "ffc09c", "sun_e": 1.5, "pitch": -44.0, "yaw": 110.0, "ambient": 1.5, "fill": "94766c", "fill_n": 0.75,
		"fog": [24.0, 190.0, 0.8], "glow": 0.7},
	# Mimban: a low sky that never opens, the light coming in from behind it.
	"mire": {"sky": "mire", "tint": "d4d6d2", "sat": 0.6, "gain": 0.8, "curve": 1.3, "haze": "a3a6a1", "haze_high": 0.22, "haze_most": 0.95,
		"sun": "e8e6dc", "sun_e": 0.85, "pitch": -34.0, "yaw": 128.0, "ambient": 1.3, "fill": "98a0a2", "fill_n": 0.45,
		"fog": [30.0, 120.0, 0.85], "glow": 0.45, "sat_all": 1.05, "contrast": 1.02, "exposure": 1.35, "ground_fog": "grey", "unseen": "6a6f6f"},
	"mire_amber": {"sky": "mire", "tint": "d6bc98", "sat": 0.7, "gain": 0.78, "curve": 1.35, "haze": "a8927a", "haze_high": 0.26, "haze_most": 0.95,
		"sun": "ffd6a0", "sun_e": 1.2, "pitch": -26.0, "yaw": 128.0, "ambient": 1.25, "fill": "84909a", "fill_n": 0.5,
		"fog": [30.0, 120.0, 0.85], "glow": 0.5, "sat_all": 1.0, "contrast": 1.02, "exposure": 1.35, "ground_fog": "amber", "unseen": "6e5c48"},
	"mire_night": {"sky": "mire", "tint": "8496ac", "sat": 0.4, "gain": 0.34, "curve": 1.35, "haze": "28313b", "haze_high": 0.3, "haze_most": 0.95,
		"sun": "b0c2e0", "sun_e": 1.1, "pitch": -48.0, "yaw": 128.0, "ambient": 2.1, "fill": "647aa2", "fill_n": 0.9,
		"fog": [22.0, 115.0, 0.88], "glow": 0.75, "sat_all": 0.85, "contrast": 1.0, "ground_fog": "night", "unseen": "10161e"},
	"mire_fog": {"sky": "mire", "tint": "d0d3d0", "sat": 0.5, "gain": 0.74, "curve": 1.2, "haze": "9b9f9b", "haze_high": 0.6, "haze_most": 0.98,
		"sun": "e4e4de", "sun_e": 0.55, "pitch": -44.0, "yaw": 128.0, "ambient": 1.1, "fill": "98a0a2", "fill_n": 0.55,
		"fog": [14.0, 72.0, 0.94], "glow": 0.4, "sat_all": 0.9, "contrast": 1.04, "exposure": 1.32, "ground_fog": "thick", "unseen": "7f8483"},
	"mire_fog_amber": {"sky": "mire", "tint": "d6bc98", "sat": 0.6, "gain": 0.72, "curve": 1.25, "haze": "9c8870", "haze_high": 0.6, "haze_most": 0.98,
		"sun": "ffd6a0", "sun_e": 0.75, "pitch": -36.0, "yaw": 128.0, "ambient": 1.05, "fill": "8c8f90", "fill_n": 0.55,
		"fog": [14.0, 72.0, 0.94], "glow": 0.45, "sat_all": 0.9, "contrast": 1.04, "exposure": 1.32, "ground_fog": "thick_amber", "unseen": "7f6c56"},
	"jungle": {"sky": "towering", "tint": "f4ffe0", "sat": 0.8, "gain": 1.15, "curve": 1.4, "haze": "9fae84", "haze_high": 0.11, "haze_most": 0.8,
		"sun": "fff0c4", "sun_e": 1.35, "pitch": -42.0, "yaw": 66.0, "ambient": 0.72, "fill": "8fa894", "fill_n": 0.45,
		"fog": [24.0, 190.0, 0.75], "glow": 0.45},
	# ---- night over a world that has days, and storms (FieldAir)
	"dark": {"sky": "stars", "tint": "9fb4e8", "sat": 0.35, "gain": 0.4, "curve": 2.2, "haze": "141c2c", "haze_high": 0.2, "haze_most": 0.85,
		"sun": "9db9ff", "sun_e": 0.9, "pitch": -44.0, "yaw": 118.0, "ambient": 1.05, "fill": "5470b0", "fill_n": 0.8,
		"fog": [24.0, 170.0, 0.85], "glow": 0.75, "sat_all": 0.95, "contrast": 1.06},
	"tempest": {"sky": "storm", "tint": "a8bcd4", "sat": 0.55, "gain": 0.6, "curve": 1.5, "haze": "4c5966", "haze_high": 0.2, "haze_most": 0.9,
		"sun": "c4d6ee", "sun_e": 0.6, "pitch": -56.0, "yaw": 60.0, "ambient": 0.72, "fill": "6f86a4", "fill_n": 0.6,
		"fog": [16.0, 110.0, 0.85], "glow": 0.55, "sat_all": 0.9},
	"city_rain": {"sky": "broken", "tint": "5f6fb0", "sat": 0.45, "gain": 0.4, "curve": 1.7, "haze": "3a3036", "haze_high": 0.25, "haze_most": 0.95,
		"sun": "a8b8f4", "sun_e": 0.8, "pitch": -46.0, "yaw": 70.0, "ambient": 1.1, "fill": "6c6a92", "fill_n": 0.75, "glow": 0.75, "fog": [18.0, 120.0, 0.88]},
	"sandstorm": {"sky": "streaks", "tint": "e8b078", "sat": 0.7, "gain": 0.85, "curve": 1.2, "haze": "a87248", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "ffc88c", "sun_e": 0.85, "pitch": -40.0, "yaw": 74.0, "ambient": 0.8, "fill": "b48a68", "fill_n": 0.65,
		"fog": [12.0, 78.0, 0.92], "glow": 0.5, "sat_all": 0.85, "contrast": 0.98},
	"blizzard": {"sky": "snowcloud", "tint": "dfe8f6", "sat": 0.7, "gain": 1.0, "curve": 1.1, "haze": "a9b6c6", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "e6ecf6", "sun_e": 0.55, "pitch": -44.0, "yaw": 84.0, "ambient": 0.72, "fill": "93a8c6", "fill_n": 0.65,
		"fog": [12.0, 74.0, 0.92], "glow": 0.3, "exposure": 1.3, "sat_all": 0.85, "contrast": 0.98},
	"night_blizzard": {"sky": "stars", "tint": "6f8fd8", "sat": 0.5, "gain": 0.4, "curve": 1.9, "haze": "2c384e", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "b4c8ff", "sun_e": 0.7, "pitch": -44.0, "yaw": 118.0, "ambient": 0.7, "fill": "4c68a0", "fill_n": 0.7,
		"fog": [12.0, 78.0, 0.92], "glow": 0.55},
	"ashstorm": {"sky": "storm", "tint": "9a5444", "sat": 0.45, "gain": 0.42, "curve": 1.5, "haze": "3c211a", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "ffa87c", "sun_e": 1.0, "pitch": -48.0, "yaw": 110.0, "ambient": 1.15, "fill": "80645c", "fill_n": 0.8,
		"fog": [13.0, 84.0, 0.92], "glow": 0.8},
	"mist": {"sky": "storm", "tint": "8078c0", "sat": 0.3, "gain": 0.5, "curve": 1.4, "haze": "39345a", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "b4acf4", "sun_e": 0.7, "pitch": -54.0, "yaw": 120.0, "ambient": 1.2, "fill": "6a6696", "fill_n": 0.8,
		"fog": [10.0, 62.0, 0.93], "glow": 0.75, "sat_all": 0.8},
	"night_mist": {"sky": "stars", "tint": "93a7d6", "sat": 0.3, "gain": 0.4, "curve": 1.8, "haze": "2d3b54", "haze_high": 0.6, "haze_most": 0.97,
		"sun": "b4c8ff", "sun_e": 0.7, "pitch": -44.0, "yaw": 118.0, "ambient": 1.2, "fill": "5c76aa", "fill_n": 0.8,
		"fog": [10.0, 62.0, 0.93], "glow": 0.65},
}

## below: the ground's colour as it shows under the horizon; "sea" = open water.
const LAND := {
	"geonosis": {"below": "8a4a2c"},
	"mustafar": {"below": "2a1a16"},
	"tatooine": {"below": "b89c6c"},
	"ryloth": {"below": "a08a5c"},
	"utapau": {"below": "95846a"},
	"outpost": {"below": "7d6c5a"},
	"kashyyyk": {"below": "3a4426"},
	"felucia": {"below": "3a5a2a"},
	"christophsis": {"below": "2c3644"},
	"mygeeto": {"below": "c8d4e0"},
	"umbara": {"below": "1c1828"},
	"mimban": {"below": "3a332a"},
	"kamino": {"far": "sea", "below": "2a3a46"},
	"coruscant": {"below": "3a3a40"},
}
## What a pair of world and look changes further ("biome:look").
const BOTH := {
	"geonosis:sand": {"tint": "ffc090", "fill": "8c98b4", "fill_n": 0.55, "ambient": 0.8, "sat_all": 0.86},
	"tatooine:sand": {"sky": "evening", "tint": "fff4e0", "sat": 0.85, "haze": "dcc49c", "fill": "a4b0c0"},
	"kashyyyk:dusk": {"haze": "b08a74", "sun": "ffc894", "ambient": 0.95, "fill": "8a9ac0"},
	"christophsis:night": {"sat_all": 0.78, "fill": "7a90b4", "ambient": 1.85},
	"mustafar:ash": {"sun": "ffd2b8", "fill": "8c8284", "sat_all": 0.95},
	"umbara:umbara": {"sat_all": 0.78},
}


## The whole row for a world under a look.
static func row(biome: String, look: String) -> Dictionary:
	var out := DAY.duplicate()
	out.merge(LOOKS.get(look, {}), true)
	out.merge(LAND.get(biome, {}), true)
	out.merge(BOTH.get(biome + ":" + look, {}), true)
	return out


## (The Compatibility renderer shades in display values: a colour goes into a
## shader as it is written, not turned linear first.)
static func _rgb(html: String) -> Vector3:
	var c := Color(html)
	return Vector3(c.r, c.g, c.b)


## The picture of the sky over this world as it is now (a night or a storm has
## another one than the world's own).
static func sky_of(pid: String) -> String:
	var r := row(Terrain.biome_key(pid), CineWeather.look_for(pid))
	return DIR % String(r.sky) if r.has("sky") else ""


## What a cloud of dust or smoke is lit with here, by the air at the horizon:
## white on a clear day, dark and blue at night. (Clouds are drawn unshaded.)
static func on_dust(r: Dictionary) -> Color:
	var air := Color(String(r.get("haze", DAY.haze)))
	var clear := Color(String(DAY.haze))
	var much := lerpf(0.3, 1.0, pow(clampf(air.get_luminance() / clear.get_luminance(), 0.0, 1.0), 0.7))      # (a cloud stands out a little against the dark)
	var own := Color(air.r / clear.r, air.g / clear.g, air.b / clear.b)
	return Color(much, much, much).lerp(own * (much / own.get_luminance()), 0.45)


static func has(row: Dictionary) -> bool:
	return ResourceLoader.exists(DIR % String(row.sky))


## Set the sun and give back the environment for the field.
static func apply(r: Dictionary, sun: DirectionalLight3D) -> Environment:
	sun.light_color = Color(String(r.sun))
	sun.light_energy = float(r.sun_e)
	sun.rotation_degrees = Vector3(float(r.pitch), float(r.yaw), 0)
	sun.shadow_blur = 1.3
	sun.shadow_opacity = 0.94
	sun.directional_shadow_max_distance = 90.0
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/battle/map_sky.gdshader")
	m.set_shader_parameter("pano", load(DIR % String(r.sky)))
	m.set_shader_parameter("sun_yaw", deg_to_rad(float(r.yaw)))
	m.set_shader_parameter("tint", _rgb(String(r.tint)))
	for k in ["sat", "gain", "curve", "haze_high", "haze_most"]:
		m.set_shader_parameter(k, float(r[k]))
	m.set_shader_parameter("haze", _rgb(String(r.haze)))
	m.set_shader_parameter("below", _rgb(String(r.get("below", "505050"))) * 0.8)
	m.set_shader_parameter("sea", 1.0 if String(r.get("far", "")) == "sea" else 0.0)
	var sky := Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_color = Color(String(r.fill))
	e.ambient_light_sky_contribution = 1.0 - float(r.fill_n)
	e.ambient_light_energy = float(r.ambient)
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = float(r.exposure)
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	var hc := Color(String(r.haze))
	e.fog_light_color = hc
	e.fog_depth_begin = float(r.fog[0])
	e.fog_depth_end = float(r.fog[1])
	e.fog_density = float(r.fog[2])
	e.fog_depth_curve = 0.9
	e.fog_sun_scatter = 0.12
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = float(r.glow)
	e.glow_hdr_threshold = 1.05
	e.glow_bloom = 0.02
	# (it is laid over the finished picture: on a field with fog on the ground it would draw round everything the fog hides)
	e.ssao_enabled = not r.has("ground_fog")
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.adjustment_enabled = true
	e.adjustment_saturation = float(r.sat_all)
	e.adjustment_contrast = float(r.contrast)
	return e
