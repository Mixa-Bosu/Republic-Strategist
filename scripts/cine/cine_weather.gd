class_name CineWeather
extends RefCounted
## What the sky is doing when the gunship goes in (v0.55). Casper, Dec 22:
## "Can we make variations of the LAAT scene, I want like depending on the
## planet, weather effects, nighttime and the lights in the LAAT showing or
## lighting effects, make it look cool".
##
## A LOOK is one row of numbers: the sky's colours, the light, the cloud she
## flies through, what falls through the air, and how much of her own
## lighting shows. WORLDS says which world gets which look. To change a
## world's weather, change its row in WORLDS; to make a new look, add a row
## to LOOKS (anything a row leaves out is as on a clear day, or as in the
## look named by its "base").

## A clear day high over the cloud tops: the ride as it was before v0.55.
const DAY := {
	"title": "Clear day",
	# The sky: overhead, half way down, at the horizon.
	"top": Color(0.13, 0.33, 0.72), "mid": Color(0.5, 0.71, 0.95), "low": Color(0.9, 0.94, 0.98),
	# The sun (or the moon) in the sky: its colour, how strong its disc is, 1 = it is a moon.
	"sun_col": Color(1.0, 0.94, 0.82), "disc": 1.0, "moon": 0.0, "stars": 0.0,
	# The sunlight: which way it falls (degrees), how strong, its colour.
	"sun_deg": Vector3(-42, -128, 0), "sun": 1.55, "sun_light": Color(1.0, 0.96, 0.88),
	"ambient": Color(0.78, 0.86, 1.0), "ambient_e": 0.85,
	"fill": Color(0.75, 0.84, 1.0), "fill_e": 0.5,
	# The cloud she flies through: its colour from inside, the colour the
	# screen goes when she is lost in it, and how hazy clear air is.
	"haze": Color(0.9, 0.94, 0.98), "veil": Color(0.93, 0.95, 0.98), "fog": 0.0016,
	# Pieces of cloud (top, underside) and the cloud tops far below.
	"puff_lit": Color(1.0, 1.0, 1.0), "puff_shade": Color(0.62, 0.71, 0.85),
	"deck_lit": Color(0.98, 0.99, 1.0), "deck_shade": Color(0.66, 0.75, 0.88),
	# Light coming up through the cloud from below (a city, lava): colour, how much.
	"deck_glow": Color(0.0, 0.0, 0.0), "deck_glow_n": 0.0,
	# Bloom: how much, and how bright a thing must be to bloom.
	"glow": 0.35, "glow_at": 1.05,
	# Her own lights: night 0-1 = how much they show (strip lights, wingtip
	# lights, cockpit), lamp = the bay lamp, beam = the headlights' beams.
	"night": 0.0, "lamp": 0.3, "beam": 0.0,
	# What falls: "" | "rain" | "snow" | "sand" | "ash", and how much (1 = full).
	"weather": "", "amount": 1.0, "lightning": false,
	# She comes in low over the front line, not over the cloud tops (CineFront).
	"front": false,
}

const LOOKS := {
	"day": {},
	# The sun on the horizon: orange light from low on the port side, long
	# purple shadows in the cloud.
	"dusk": {"title": "Sunset",
		"top": Color(0.1, 0.14, 0.4), "mid": Color(0.74, 0.42, 0.44), "low": Color(1.0, 0.66, 0.36),
		"sun_col": Color(1.0, 0.6, 0.28), "stars": 0.12,
		"sun_deg": Vector3(-9, -128, 0), "sun": 1.5, "sun_light": Color(1.0, 0.62, 0.34),
		"ambient": Color(0.62, 0.5, 0.66), "ambient_e": 0.62, "fill": Color(0.46, 0.42, 0.82), "fill_e": 0.42,
		"haze": Color(0.98, 0.7, 0.5), "veil": Color(0.97, 0.72, 0.54), "fog": 0.002,
		"puff_lit": Color(1.0, 0.72, 0.5), "puff_shade": Color(0.42, 0.3, 0.5),
		"deck_lit": Color(1.0, 0.7, 0.48), "deck_shade": Color(0.38, 0.27, 0.46),
		"glow": 0.5, "glow_at": 1.0, "night": 0.4, "lamp": 0.62, "beam": 0.12},
	# Sunset over a city world: its lights show up through the cloud.
	# (The city worlds' battlefields already stand under an evening sky.)
	"city_dusk": {"base": "dusk", "title": "Sunset over the city",
		"deck_glow": Color(1.0, 0.8, 0.45), "deck_glow_n": 0.55},
	# A clear night: stars, a moon, moonlit cloud tops. Her bay is lit red.
	"night": {"title": "Night",
		"top": Color(0.008, 0.016, 0.05), "mid": Color(0.025, 0.05, 0.12), "low": Color(0.06, 0.1, 0.19),
		"sun_col": Color(0.82, 0.89, 1.0), "moon": 1.0, "stars": 1.0,
		"sun_deg": Vector3(-30, -128, 0), "sun": 0.55, "sun_light": Color(0.6, 0.72, 1.0),
		"ambient": Color(0.26, 0.34, 0.58), "ambient_e": 0.24, "fill": Color(0.2, 0.3, 0.6), "fill_e": 0.16,
		"haze": Color(0.05, 0.07, 0.12), "veil": Color(0.04, 0.055, 0.1), "fog": 0.0022,
		"puff_lit": Color(0.34, 0.42, 0.6), "puff_shade": Color(0.035, 0.055, 0.11),
		"deck_lit": Color(0.28, 0.36, 0.54), "deck_shade": Color(0.03, 0.045, 0.1),
		"glow": 0.8, "glow_at": 0.85, "night": 1.0, "lamp": 1.3, "beam": 0.5},
	# Night over a city that never sleeps: its glow comes up through the cloud.
	"city_night": {"base": "night", "title": "Night over the city", "stars": 0.5,
		"haze": Color(0.075, 0.065, 0.1), "veil": Color(0.06, 0.055, 0.09),
		"deck_glow": Color(1.0, 0.72, 0.36), "deck_glow_n": 0.95},
	# Umbara, the shadow world: no stars, no moon, violet mist, and a cold
	# glow from whatever grows down there.
	"umbara": {"base": "night", "title": "Shadow world",
		"top": Color(0.012, 0.008, 0.028), "mid": Color(0.045, 0.028, 0.09), "low": Color(0.11, 0.065, 0.19),
		"disc": 0.0, "stars": 0.0,
		"sun_deg": Vector3(-62, -128, 0), "sun": 0.4, "sun_light": Color(0.62, 0.46, 1.0),
		"ambient": Color(0.4, 0.3, 0.72), "ambient_e": 0.3, "fill": Color(0.4, 0.25, 0.7), "fill_e": 0.16,
		"haze": Color(0.07, 0.045, 0.12), "veil": Color(0.05, 0.035, 0.09), "fog": 0.004,
		"puff_lit": Color(0.3, 0.2, 0.5), "puff_shade": Color(0.035, 0.025, 0.08),
		"deck_lit": Color(0.2, 0.12, 0.36), "deck_shade": Color(0.025, 0.018, 0.06),
		"deck_glow": Color(0.5, 0.3, 1.0), "deck_glow_n": 0.6, "beam": 0.6},
	# Kamino: a thunderstorm. Rain driving past the open bay, lightning.
	"storm": {"title": "Thunderstorm",
		"top": Color(0.06, 0.075, 0.1), "mid": Color(0.15, 0.18, 0.22), "low": Color(0.27, 0.31, 0.36),
		"disc": 0.0,
		"sun_deg": Vector3(-60, -128, 0), "sun": 0.42, "sun_light": Color(0.7, 0.78, 0.9),
		"ambient": Color(0.5, 0.58, 0.72), "ambient_e": 0.36, "fill": Color(0.4, 0.5, 0.66), "fill_e": 0.2,
		"haze": Color(0.21, 0.24, 0.28), "veil": Color(0.19, 0.215, 0.25), "fog": 0.0045,
		"puff_lit": Color(0.4, 0.44, 0.5), "puff_shade": Color(0.09, 0.11, 0.15),
		"deck_lit": Color(0.34, 0.38, 0.44), "deck_shade": Color(0.07, 0.09, 0.13),
		"glow": 0.62, "glow_at": 0.9, "night": 0.75, "lamp": 1.1, "beam": 0.55,
		"weather": "rain", "lightning": true},
	# Mygeeto: a blizzard under a white sky.
	"snow": {"title": "Blizzard",
		"top": Color(0.4, 0.47, 0.58), "mid": Color(0.58, 0.64, 0.73), "low": Color(0.77, 0.81, 0.87),
		"sun_col": Color(1.0, 0.98, 0.95), "disc": 0.25,
		"sun": 0.75, "sun_light": Color(0.92, 0.95, 1.0),
		"ambient": Color(0.8, 0.86, 1.0), "ambient_e": 0.72,
		"haze": Color(0.76, 0.8, 0.86), "veil": Color(0.82, 0.85, 0.9), "fog": 0.0038,
		"puff_lit": Color(0.92, 0.94, 0.97), "puff_shade": Color(0.56, 0.62, 0.72),
		"deck_lit": Color(0.9, 0.92, 0.96), "deck_shade": Color(0.58, 0.64, 0.74),
		"night": 0.3, "lamp": 0.5, "beam": 0.22, "weather": "snow"},
	# Ilum: the same blizzard at night, her headlights two white cones in it.
	"night_snow": {"base": "night", "title": "Night blizzard", "stars": 0.0, "disc": 0.4,
		"top": Color(0.02, 0.03, 0.06), "mid": Color(0.06, 0.085, 0.14), "low": Color(0.12, 0.15, 0.22),
		"ambient_e": 0.3, "haze": Color(0.1, 0.125, 0.18), "veil": Color(0.09, 0.11, 0.16), "fog": 0.005,
		"puff_lit": Color(0.4, 0.47, 0.6), "puff_shade": Color(0.06, 0.08, 0.13),
		"deck_lit": Color(0.34, 0.4, 0.54), "deck_shade": Color(0.05, 0.065, 0.11),
		"beam": 0.7, "weather": "snow"},
	# Geonosis, Tatooine: a sandstorm, the sun a dull orange coin.
	"sand": {"title": "Sandstorm",
		"top": Color(0.52, 0.34, 0.19), "mid": Color(0.79, 0.54, 0.3), "low": Color(0.92, 0.67, 0.39),
		"sun_col": Color(1.0, 0.7, 0.4), "disc": 0.5,
		"sun_deg": Vector3(-35, -128, 0), "sun": 1.05, "sun_light": Color(1.0, 0.76, 0.5),
		"ambient": Color(0.9, 0.68, 0.48), "ambient_e": 0.72, "fill": Color(0.8, 0.55, 0.4), "fill_e": 0.4,
		"haze": Color(0.85, 0.6, 0.36), "veil": Color(0.86, 0.62, 0.38), "fog": 0.007,
		"puff_lit": Color(0.95, 0.72, 0.45), "puff_shade": Color(0.55, 0.36, 0.22),
		"deck_lit": Color(0.9, 0.66, 0.4), "deck_shade": Color(0.5, 0.32, 0.2),
		"night": 0.2, "lamp": 0.5, "beam": 0.28, "weather": "sand"},
	# Ryloth, Utapau: dry golden haze, a little dust on the wind.
	"dust": {"title": "Dust haze",
		"top": Color(0.28, 0.4, 0.62), "mid": Color(0.74, 0.7, 0.62), "low": Color(0.96, 0.86, 0.66),
		"sun_col": Color(1.0, 0.86, 0.6),
		"sun_deg": Vector3(-28, -128, 0), "sun": 1.45, "sun_light": Color(1.0, 0.87, 0.66),
		"ambient": Color(0.86, 0.79, 0.7), "ambient_e": 0.8, "fill": Color(0.8, 0.72, 0.62), "fill_e": 0.45,
		"haze": Color(0.94, 0.84, 0.66), "veil": Color(0.95, 0.86, 0.7), "fog": 0.003,
		"puff_lit": Color(1.0, 0.92, 0.78), "puff_shade": Color(0.66, 0.56, 0.48),
		"deck_lit": Color(0.98, 0.88, 0.7), "deck_shade": Color(0.62, 0.5, 0.4),
		"weather": "sand", "amount": 0.3},
	# Mustafar: black smoke lit from below by the lava, embers on the wind.
	"ash": {"title": "Ash and embers",
		"top": Color(0.03, 0.02, 0.02), "mid": Color(0.12, 0.05, 0.04), "low": Color(0.4, 0.14, 0.06),
		"disc": 0.0,
		"sun_deg": Vector3(38, -128, 0), "sun": 0.85, "sun_light": Color(1.0, 0.45, 0.2),
		"ambient": Color(0.62, 0.32, 0.24), "ambient_e": 0.4, "fill": Color(0.5, 0.42, 0.42), "fill_e": 0.22,
		"haze": Color(0.16, 0.08, 0.06), "veil": Color(0.12, 0.06, 0.05), "fog": 0.005,
		"puff_lit": Color(0.13, 0.1, 0.1), "puff_shade": Color(0.6, 0.2, 0.08),
		"deck_lit": Color(0.24, 0.1, 0.06), "deck_shade": Color(0.045, 0.028, 0.028),
		"deck_glow": Color(1.0, 0.36, 0.08), "deck_glow_n": 1.25,
		"glow": 0.9, "glow_at": 0.82, "night": 0.85, "lamp": 1.3, "beam": 0.5, "weather": "ash"},
	# Felucia, Rodia: warm rain over the jungle, everything a little green.
	"jungle": {"title": "Jungle rain",
		"top": Color(0.24, 0.44, 0.4), "mid": Color(0.54, 0.72, 0.5), "low": Color(0.82, 0.9, 0.66),
		"sun_col": Color(1.0, 0.95, 0.7), "disc": 0.5,
		"sun": 1.2, "sun_light": Color(1.0, 0.96, 0.76),
		"ambient": Color(0.7, 0.86, 0.7), "ambient_e": 0.8, "fill": Color(0.6, 0.8, 0.62), "fill_e": 0.45,
		"haze": Color(0.74, 0.84, 0.62), "veil": Color(0.78, 0.87, 0.68), "fog": 0.004,
		"puff_lit": Color(0.95, 1.0, 0.85), "puff_shade": Color(0.5, 0.66, 0.5),
		"deck_lit": Color(0.85, 0.95, 0.75), "deck_shade": Color(0.42, 0.58, 0.42),
		"night": 0.15, "lamp": 0.4, "weather": "rain", "amount": 0.45},
	# ---- night over a world that has days, and a bad day (FieldAir): the same
	# skies with everything thrown at you. gust = how much harder it blows
	# over the field.
	"dark": {"base": "night"},
	"tempest": {"base": "storm", "title": "Thunderstorm", "amount": 1.5, "fog": 0.006, "gust": 1.5},
	"city_rain": {"base": "city_night", "title": "Rain over the city", "stars": 0.0, "disc": 0.0,
		"fog": 0.005, "weather": "rain", "amount": 1.4, "gust": 1.4, "lightning": true},
	"sandstorm": {"base": "sand", "title": "Sandstorm", "sun": 0.7, "disc": 0.25,
		"top": Color(0.4, 0.24, 0.13), "mid": Color(0.62, 0.4, 0.22), "low": Color(0.74, 0.5, 0.28),
		"haze": Color(0.66, 0.43, 0.24), "veil": Color(0.68, 0.45, 0.26), "fog": 0.012, "night": 0.35, "beam": 0.5,
		"amount": 1.9, "gust": 2.0},
	"blizzard": {"base": "snow", "title": "Blizzard", "sun": 0.5, "disc": 0.0, "fog": 0.008, "night": 0.4, "beam": 0.4,
		"amount": 1.7, "gust": 2.2},
	"night_blizzard": {"base": "night_snow", "title": "Night blizzard", "disc": 0.0, "fog": 0.009, "amount": 1.7, "gust": 2.2},
	"ashstorm": {"base": "ash", "title": "Ash storm", "fog": 0.009, "amount": 2.2, "gust": 2.4},
	# Mimban: cloud and drizzle all the way down. Cold and grey by day, dirty
	# amber when it gets late (LATE), and at night only the guns light it.
	"mire": {"base": "storm", "title": "Fog and drizzle", "front": true, "lightning": false, "amount": 0.3,
		"top": Color(0.33, 0.345, 0.35), "mid": Color(0.45, 0.46, 0.455), "low": Color(0.56, 0.565, 0.545),
		"sun": 0.75, "sun_light": Color(0.93, 0.93, 0.88), "sun_deg": Vector3(-38, -128, 0),
		"ambient": Color(0.76, 0.79, 0.8), "ambient_e": 0.55, "fill": Color(0.62, 0.67, 0.7), "fill_e": 0.3,
		"haze": Color(0.54, 0.545, 0.527), "veil": Color(0.55, 0.555, 0.53), "fog": 0.0075,
		"puff_lit": Color(0.66, 0.665, 0.64), "puff_shade": Color(0.3, 0.31, 0.31),
		"deck_lit": Color(0.56, 0.565, 0.54), "deck_shade": Color(0.27, 0.28, 0.275),
		"night": 0.4, "lamp": 0.7, "beam": 0.45},
	"mire_amber": {"base": "mire", "title": "Smoke and drizzle",
		"top": Color(0.36, 0.29, 0.215), "mid": Color(0.55, 0.43, 0.3), "low": Color(0.65, 0.515, 0.36),
		"sun_col": Color(1.0, 0.8, 0.55), "disc": 0.12, "sun": 1.0, "sun_light": Color(1.0, 0.8, 0.55), "sun_deg": Vector3(-24, -128, 0),
		"ambient": Color(0.84, 0.72, 0.58), "fill": Color(0.56, 0.6, 0.66),
		"haze": Color(0.63, 0.5, 0.35), "veil": Color(0.57, 0.465, 0.34),
		"puff_lit": Color(0.76, 0.61, 0.43), "puff_shade": Color(0.31, 0.25, 0.2),
		"deck_lit": Color(0.62, 0.49, 0.34), "deck_shade": Color(0.27, 0.215, 0.165),
		"deck_glow": Color(1.0, 0.5, 0.18), "deck_glow_n": 0.18},
	"mire_night": {"base": "night", "title": "Night fog", "front": true, "disc": 0.0, "stars": 0.0,
		"top": Color(0.012, 0.016, 0.022), "mid": Color(0.04, 0.05, 0.058), "low": Color(0.09, 0.1, 0.105),
		"sun": 0.45, "sun_light": Color(0.66, 0.76, 0.9), "ambient": Color(0.34, 0.4, 0.5), "ambient_e": 0.3,
		"haze": Color(0.075, 0.088, 0.1), "veil": Color(0.065, 0.077, 0.09), "fog": 0.008,
		"puff_lit": Color(0.27, 0.31, 0.35), "puff_shade": Color(0.045, 0.055, 0.065),
		"deck_lit": Color(0.2, 0.23, 0.26), "deck_shade": Color(0.035, 0.042, 0.05),
		"deck_glow": Color(1.0, 0.42, 0.14), "deck_glow_n": 0.4, "beam": 0.7, "weather": "rain", "amount": 0.3},
	"mire_fog": {"base": "mire", "title": "Thick fog", "fog": 0.013, "amount": 0.22, "sun": 0.5, "beam": 0.6},
	"mire_fog_amber": {"base": "mire_amber", "title": "Thick fog", "fog": 0.013, "amount": 0.22, "sun": 0.65, "disc": 0.0, "beam": 0.6},
	"mist": {"base": "umbara", "title": "Thick fog", "fog": 0.011},
	"night_mist": {"base": "night", "title": "Thick fog", "stars": 0.2, "fog": 0.01,
		"haze": Color(0.12, 0.15, 0.21), "veil": Color(0.11, 0.14, 0.2)},
}

## Which world gets which look. A world that is not here goes by its
## battlefield's kind (BIOMES), and anything else is a clear day.
## (Anaxes stays the clear day of the opening, which Casper signed off.)
const WORLDS := {
	"anaxes": "day",
	"kamino": "storm", "carida": "storm",
	"mygeeto": "snow", "muunilinst": "snow", "ilum": "night_snow",
	"geonosis": "sand", "tatooine": "sand", "florrum": "sand",
	"mustafar": "ash",
	"kashyyyk": "dusk", "serenno": "dusk",
	"coruscant": "city_dusk", "corellia": "city_dusk", "kuat": "city_dusk", "cato_neimoidia": "city_dusk",
	"nar_shaddaa": "city_night", "corporate_hub": "city_night",
	"christophsis": "night",
	"umbara": "umbara", "raxus": "umbara", "dathomir": "umbara",
	"mimban": "mire",
}
const BIOMES := {
	"geonosis": "sand", "ryloth": "dust", "utapau": "dust", "kashyyyk": "day", "felucia": "jungle",
	"christophsis": "night", "mygeeto": "snow", "umbara": "umbara", "kamino": "storm",
	"coruscant": "city_dusk", "outpost": "day", "mimban": "mire",
}

## A world's own sky when it is late there: about every other turn
## (FieldAir.late).
const LATE := {"mire": "mire_amber"}

## The dev menu's switch: a look to use for every ride ("" = by the world).
static var force := ""


static func names() -> Array:
	return LOOKS.keys()


## The look for a ride down to this world, and for the fight there: its own
## sky, or tonight's, or the storm over it (FieldAir).
static func look_for(planet_id: String) -> String:
	if force != "" and LOOKS.has(force):
		return force
	return FieldAir.look(planet_id, FieldAir.at(planet_id))


## The sky it has on any other day.
static func own_look(planet_id: String) -> String:
	var own := String(WORLDS.get(planet_id, BIOMES.get(Galaxy.biome_of(planet_id), "day")))
	return String(LATE[own]) if LATE.has(own) and FieldAir.late(planet_id) else own


## A look's whole row: a clear day, with the look's own numbers over it.
static func look(name: String) -> Dictionary:
	var out := DAY.duplicate()
	var chain := []
	var n := name
	while LOOKS.has(n) and not chain.has(n):
		chain.push_front(n)
		n = String((LOOKS[n] as Dictionary).get("base", ""))
	for k in chain:
		out.merge(LOOKS[k], true)
	out["name"] = name if LOOKS.has(name) else "day"
	return out


# ---------------------------------------------------------------- what falls

const FALL_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Rain, snow, sand or embers. Every drop has a place of its own in a box of
// air that follows the camera, and is moved by the shot's clock alone, so
// the weather can be held, replayed or jumped into like the rest of a shot.
uniform float clock = 0.0;
uniform vec3 vel = vec3(-3.0, -11.0, 58.0);   // metres a second (the gunship stands still, the air goes by)
uniform vec3 box = vec3(40.0, 24.0, 70.0);    // the air that is filled, in metres
uniform float streak = 0.03;                  // a drop is drawn as long as it goes in this many seconds
uniform float width = 0.012;
uniform float far_w = 0.0012;                 // never thinner than this at a metre (about a pixel)
uniform float flutter = 0.0;                  // metres of wander (snow, ash)
uniform float soft = 0.0;                     // 0 = a streak, 1 = a round flake
uniform vec4 tint : source_color = vec4(0.8, 0.88, 1.0, 0.4);
uniform float amount = 1.0;
uniform float flash = 0.0;
uniform mat4 hull = mat4(1.0);                // world to gunship: nothing falls inside her
varying float a;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float r2 = fract(r.w * 7.31 + r.x * 3.7);
	float r3 = fract(r.w * 13.7 + r.y * 5.1);
	vec3 v = vel * (0.8 + 0.4 * r.w);
	vec3 p = r.xyz * box + v * clock;
	p.x += sin(clock * (1.3 + r2 * 2.0) + r3 * 6.283) * flutter;
	p.y += cos(clock * (1.1 + r3 * 2.0) + r2 * 6.283) * flutter * 0.6;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 rel = mod(p - eye, box) - box * 0.5;
	vec3 wp = eye + rel;
	vec3 c = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	vec3 d = (VIEW_MATRIX * vec4(v, 0.0)).xyz * streak;
	float dist = length(c);
	// (never thinner than a pixel or so, or far rain is lost)
	float w = max(width * (0.6 + 0.8 * r2), dist * far_w);
	float l = max(length(d), w);
	vec3 dir = length(d) > 0.0001 ? normalize(d) : vec3(0.0, 1.0, 0.0);
	vec3 side = cross(dir, normalize(c));
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	VERTEX = c + dir * (VERTEX.y * l) + side * (VERTEX.x * w);
	NORMAL = vec3(0.0, 0.0, 1.0);
	vec3 e = abs(rel) / (box * 0.5);
	float edge = (1.0 - smoothstep(0.7, 1.0, e.x)) * (1.0 - smoothstep(0.7, 1.0, e.y)) * (1.0 - smoothstep(0.7, 1.0, e.z));
	vec3 sp = (hull * vec4(wp, 1.0)).xyz;
	float inside = step(abs(sp.x), 1.85) * step(-1.9, sp.y) * step(sp.y, 2.4) * step(-5.2, sp.z) * step(sp.z, 6.2);
	a = edge * smoothstep(0.3, 1.5, dist) * (0.45 + 0.55 * r3) * (1.0 - inside) * amount;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float line = (1.0 - abs(q.x)) * smoothstep(0.0, 0.35, 1.0 - abs(q.y));
	float blob = max(0.0, 1.0 - length(q));
	float shape = mix(line, blob * blob, soft);
	ALBEDO = tint.rgb * (1.0 + flash * 1.5);
	ALPHA = clamp(shape * tint.a * a, 0.0, 1.0);
}
"

const BOLT_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(0.82, 0.9, 1.0, 1.0);
uniform float power = 0.0;

void fragment() {
	ALBEDO = col.rgb * power;
}
"

const BEAM_SHADER := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// A headlight's beam in the haze: a cone of light, brightest down its
// middle and at the lamp, gone by its far end.
uniform vec4 col : source_color = vec4(0.85, 0.92, 1.0, 1.0);
uniform float power = 0.0;
uniform float reach = 40.0;
varying float along;

void vertex() {
	along = 0.5 - VERTEX.y / reach;
}

void fragment() {
	float side = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	float fall = pow(1.0 - clamp(along, 0.0, 1.0), 1.8) * smoothstep(0.0, 0.1, along);
	ALBEDO = col.rgb * side * fall * power;
}
"

## One kind of thing falling: `count` drops in a box of air round the camera.
class Fall extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var gain := 1.0

	func _init(count: int, box: Vector3, params: Dictionary, add := false, seed := 1) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = CineKit.quad()
		mm.instance_count = count
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for i in count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		multimesh = mm
		mat = CineKit.shader_mat(CineWeather.FALL_SHADER.replace("blend_mix", "blend_add") if add else CineWeather.FALL_SHADER, params)
		mat.set_shader_parameter("box", box)
		material_override = mat
		# (the shader puts every drop round the camera: it is never out of sight)
		custom_aabb = AABB(Vector3.ONE * -20000.0, Vector3.ONE * 40000.0)
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## When the lightning strikes on the gunship ride's own clock, and which way
## it is from her (starboard +X, nose -Z). Placed so each of the ride's shots
## gets one where its camera can see the sky light up.
const STRIKES := [
	[2.5, Vector3(-0.2, 0.0, 1.0)], [6.0, Vector3(-1.0, 0.0, 0.3)], [8.9, Vector3(0.6, 0.0, -1.0)],
	[13.0, Vector3(-0.85, 0.0, -0.5)], [18.3, Vector3(-0.93, 0.0, -0.36)], [22.0, Vector3(-0.97, 0.0, 0.25)],
	[24.6, Vector3(-0.15, 0.0, -1.0)],
]
const THUNDER_AFTER := 0.45       ## seconds from the flash to its thunder
const THUNDER_DB := [-9.0, -16.0, -12.0, -9.0, -16.0, -10.0, -14.0]   ## how loud each one is on the ride
const BOLT_FAR := 900.0           ## how far off the bolts come down, metres
const FLASH_COL := Color(0.78, 0.87, 1.0)


## How bright a strike is `x` seconds after it starts: a flash, and two
## weaker flickers after it.
static func flash_shape(x: float) -> float:
	if x < 0.0:
		return 0.0
	var f := exp(-x * 11.0)
	if x > 0.16:
		f += 0.75 * exp(-(x - 0.16) * 9.0)
	if x > 0.42:
		f += 0.4 * exp(-(x - 0.42) * 6.0)
	return minf(f, 1.0)


## A fork of lightning as a flat ribbon, `height` metres tall, its foot at
## the node's origin. (It stands far off, turned to face the gunship.)
static func bolt_mesh(seed: int, height: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribbon := func(pts: Array, w0: float, w1: float):
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var wa := Vector3(lerpf(w0, w1, float(i) / float(pts.size() - 1)), 0, 0)
			var wb := Vector3(lerpf(w0, w1, float(i + 1) / float(pts.size() - 1)), 0, 0)
			for v in [a - wa, a + wa, b + wb, a - wa, b + wb, b - wb]:
				st.add_vertex(v)
	var main := []
	var x := 0.0
	var n := 16
	for i in n + 1:
		main.append(Vector3(x, height * (1.0 - float(i) / float(n)), 0))
		x += rng.randf_range(-1.0, 1.0) * height * 0.06
	ribbon.call(main, height * 0.007, height * 0.003)
	for b in 2:
		var p: Vector3 = main[rng.randi_range(4, 10)]
		var limb := [p]
		var way := 1.0 if rng.randf() < 0.5 else -1.0
		for j in 5:
			p += Vector3(way * rng.randf_range(0.02, 0.07) * height, -rng.randf_range(0.03, 0.06) * height, 0)
			limb.append(p)
		ribbon.call(limb, height * 0.0035, height * 0.001)
	return st.commit()


## The air round the gunship on a ride: what falls through it, and the
## lightning. Add it to the shot and call frame() last in the shot's step.
class Air extends Node3D:
	var look: Dictionary
	var ship: Node3D
	var falls: Array = []
	var bolts: Array = []          # [node, material, cloud glow]
	var flash_light: DirectionalLight3D
	var flash := 0.0

	func _init(the_look: Dictionary, the_ship: Node3D) -> void:
		look = the_look
		ship = the_ship
		var amount := float(look.amount)
		match String(look.weather):
			"rain":
				# Driving rain: fine streaks close by, and a grey slant of it further off.
				_fall(int(1500 * amount), Vector3(12, 9, 16), {"vel": Vector3(-3.0, -11.0, 58.0), "streak": 0.013, "width": 0.004,
					"tint": Color(0.82, 0.89, 1.0, 0.32)}, false, 3)
				_fall(int(3200 * amount), Vector3(56, 32, 90), {"vel": Vector3(-3.0, -11.0, 58.0), "streak": 0.02, "width": 0.02,
					"tint": Color(0.74, 0.82, 0.95, 0.17)}, false, 4)
			"snow":
				_fall(int(2200 * amount), Vector3(12, 9, 16), {"vel": Vector3(-4.0, -2.5, 52.0), "streak": 0.0022, "width": 0.024,
					"flutter": 0.16, "soft": 0.8, "tint": Color(1.0, 1.0, 1.0, 0.95)}, false, 5)
				_fall(int(4400 * amount), Vector3(56, 32, 90), {"vel": Vector3(-4.0, -2.5, 52.0), "streak": 0.004, "width": 0.085,
					"flutter": 0.35, "soft": 0.75, "tint": Color(0.97, 0.98, 1.0, 0.7)}, false, 6)
			"sand":
				_fall(int(1800 * amount), Vector3(12, 9, 16), {"vel": Vector3(-6.0, -1.0, 60.0), "streak": 0.006, "width": 0.006,
					"flutter": 0.05, "tint": Color(0.98, 0.84, 0.6, 0.5)}, false, 7)
				_fall(int(3400 * amount), Vector3(56, 32, 90), {"vel": Vector3(-6.0, -1.0, 60.0), "streak": 0.011, "width": 0.05,
					"flutter": 0.2, "tint": Color(0.9, 0.7, 0.45, 0.26)}, false, 8)
			"ash":
				# Embers that glow, and flakes of ash that don't.
				_fall(int(420 * amount), Vector3(14, 10, 18), {"vel": Vector3(-2.0, 1.5, 50.0), "streak": 0.008, "width": 0.018,
					"flutter": 0.2, "tint": Color(1.0, 0.5, 0.14, 1.0)}, true, 9)
				_fall(int(1100 * amount), Vector3(56, 32, 90), {"vel": Vector3(-2.0, 2.0, 50.0), "streak": 0.011, "width": 0.07,
					"flutter": 0.5, "tint": Color(1.0, 0.42, 0.1, 0.8)}, true, 10)
				_fall(int(900 * amount), Vector3(14, 10, 18), {"vel": Vector3(-2.0, -0.5, 52.0), "streak": 0.006, "width": 0.03,
					"flutter": 0.25, "soft": 0.7, "tint": Color(0.1, 0.09, 0.09, 0.75)}, false, 11)
		if bool(look.lightning):
			flash_light = DirectionalLight3D.new()
			flash_light.light_color = CineWeather.FLASH_COL
			flash_light.light_energy = 0.0
			flash_light.shadow_enabled = false
			add_child(flash_light)
			for i in CineWeather.STRIKES.size():
				var way: Vector3 = (CineWeather.STRIKES[i][1] as Vector3).normalized()
				var b := MeshInstance3D.new()
				b.mesh = CineWeather.bolt_mesh(40 + i, 420.0)
				var m := CineKit.shader_mat(CineWeather.BOLT_SHADER, {"col": CineWeather.FLASH_COL})
				b.material_override = m
				b.position = way * CineWeather.BOLT_FAR + Vector3(0, -130.0, 0)
				b.rotation.y = atan2(way.x, way.z)
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b.extra_cull_margin = 500.0
				b.visible = false
				add_child(b)
				# The cloud it comes out of, lit from inside.
				var g := CineKit.glow(520.0, CineWeather.FLASH_COL, 0.0, 0.25)
				g.position = b.position + Vector3(0, 400.0, 0)
				g.visible = false
				add_child(g)
				bolts.append([b, m, g])

	func _fall(count: int, box: Vector3, params: Dictionary, add: bool, seed: int) -> void:
		if count <= 0:
			return
		var f := Fall.new(count, box, params, add, seed)
		add_child(f)
		falls.append(f)

	## Run the weather for this frame of the ride (`t` = the ride's clock).
	## After the shot has set its own light and cloud: the flash goes on top.
	func frame(t: float, s: CineShot, sky_mat: ShaderMaterial, clouds: CineLaat.Clouds) -> void:
		var cloud := float(sky_mat.get_shader_parameter("cloud"))
		flash = 0.0
		var way := Vector3(0, 0, 1)
		if flash_light != null:
			for i in CineWeather.STRIKES.size():
				var f := CineWeather.flash_shape(t - float(CineWeather.STRIKES[i][0]))
				var row: Array = bolts[i]
				# The fork itself only shows for the first crack; the glow in the cloud lasts.
				var crack := f if t - float(CineWeather.STRIKES[i][0]) < 0.34 else 0.0
				(row[0] as MeshInstance3D).visible = crack > 0.05
				(row[1] as ShaderMaterial).set_shader_parameter("power", crack * 3.0)
				(row[2] as MeshInstance3D).visible = f > 0.02
				CineKit.set_power(row[2], f * 0.55)
				if f > flash:
					flash = f
					way = (CineWeather.STRIKES[i][1] as Vector3).normalized()
			# The light of it falls from where the bolt is, a little from above.
			var from := (way + Vector3(0, 0.45, 0)).normalized()
			flash_light.look_at_from_position(Vector3.ZERO, -from, Vector3.UP)
			flash_light.light_energy = flash * 2.6
			sky_mat.set_shader_parameter("flash", flash)
			sky_mat.set_shader_parameter("flash_to", way + Vector3(0, 0.25, 0))
			clouds.flash(flash)
			s.env.ambient_light_energy += flash * 0.55
			s.env.fog_light_energy = 1.0 + flash * 1.3
		var hull := ship.global_transform.affine_inverse() if ship.is_inside_tree() else ship.transform.affine_inverse()
		for f in falls:
			var m: ShaderMaterial = (f as Fall).mat
			m.set_shader_parameter("clock", t)
			m.set_shader_parameter("hull", hull)
			m.set_shader_parameter("amount", 1.0 - smoothstep(0.35, 0.9, cloud))
			m.set_shader_parameter("flash", flash)


# ---------------------------------------------------------------- the battlefield

## The same weather on the battlefield, once she has set them down. It
## falls as it does for someone standing in it (no gunship's speed), round
## whichever camera is looking: the tactical view high up, the landing's
## cameras and the aim view close to the ground.
class Field extends Node3D:
	var look: Dictionary
	var falls: Array = []
	var clock := 0.0
	var flash := 0.0
	var sun: DirectionalLight3D
	var env: Environment
	var _sun_e := 0.9
	var _amb_e := 0.45
	var _next := 0.0
	var _struck := -10.0
	var _gust := 1.0
	var told_when := false     # lightning only on strike(): the rules go by it (FieldAir). In between it thunders far off.
	var _now := false
	func _init(the_look: Dictionary, the_sun: DirectionalLight3D, the_env: Environment) -> void:
		look = the_look
		sun = the_sun
		env = the_env
		_sun_e = sun.light_energy
		_amb_e = env.ambient_light_energy
		var amount := float(look.amount)
		_gust = float(look.get("gust", 1.0))
		var near := Vector3(18, 12, 18)
		var far := Vector3(64, 44, 64)
		match String(look.weather):
			"rain":
				_fall(int(1300 * amount), near, {"vel": Vector3(-2.6, -17.0, 1.2), "streak": 0.022, "width": 0.005,
					"tint": Color(0.82, 0.89, 1.0, 0.3)}, false, 21)
				_fall(int(4200 * amount), far, {"vel": Vector3(-2.6, -17.0, 1.2), "streak": 0.04, "width": 0.02,
					"tint": Color(0.76, 0.84, 0.96, 0.2)}, false, 22)
			"snow":
				# (a little grey-blue in them, more further off: white flakes are
				# lost against a white field)
				# From the tactical camera a flake is a pixel, so far ones are
				# drawn a few pixels wide whatever their distance.
				_fall(int(3000 * amount), Vector3(14, 10, 14), {"vel": Vector3(-4.5, -2.2, 1.2), "streak": 0.004, "width": 0.05,
					"flutter": 0.25, "soft": 0.7, "tint": Color(0.9, 0.93, 0.98, 0.95)}, false, 23)
				_fall(int(9000 * amount), far, {"vel": Vector3(-4.5, -2.2, 1.2), "streak": 0.006, "width": 0.14,
					"flutter": 0.5, "soft": 0.55, "far_w": 0.0042, "tint": Color(0.62, 0.7, 0.85, 0.85)}, false, 24)
			"sand":
				_fall(int(1200 * amount), near, {"vel": Vector3(-9.0, -0.4, 2.6), "streak": 0.03, "width": 0.006,
					"flutter": 0.12, "tint": Color(0.98, 0.84, 0.6, 0.5)}, false, 25)
				_fall(int(3600 * amount), far, {"vel": Vector3(-9.0, -0.4, 2.6), "streak": 0.07, "width": 0.04,
					"flutter": 0.4, "tint": Color(0.92, 0.72, 0.46, 0.3)}, false, 26)
			"ash":
				_fall(int(260 * amount), near, {"vel": Vector3(0.7, 1.3, 0.3), "streak": 0.03, "width": 0.014,
					"flutter": 0.3, "tint": Color(1.0, 0.5, 0.14, 1.0)}, true, 27)
				_fall(int(900 * amount), far, {"vel": Vector3(0.7, 1.5, 0.3), "streak": 0.05, "width": 0.05,
					"flutter": 0.8, "tint": Color(1.0, 0.42, 0.1, 0.8)}, true, 28)
				_fall(int(1500 * amount), far, {"vel": Vector3(0.5, -0.9, 0.2), "streak": 0.0, "width": 0.06,
					"flutter": 0.6, "soft": 0.75, "tint": Color(0.1, 0.09, 0.09, 0.7)}, false, 29)
		_next = randf_range(5.0, 11.0)

	func _ready() -> void:
		for bed in CineWeather.beds(look):
			Sfx.loop(String(bed[0]), self, CineWeather.FIELD_BED_DB + float(bed[1]))

	func _fall(count: int, box: Vector3, params: Dictionary, add: bool, seed: int) -> void:
		if count <= 0:
			return
		var v: Vector3 = params.vel
		params.vel = Vector3(v.x * _gust, v.y, v.z * _gust)
		var f := Fall.new(count, box, params, add, seed)
		# (no gunship to keep dry here: her box is put a long way off)
		f.mat.set_shader_parameter("hull", Transform3D(Basis.IDENTITY, Vector3(0, 100000.0, 0)))
		add_child(f)
		falls.append(f)

	## Lightning now, and not just when it likes.
	func strike() -> void:
		_next = clock
		_now = true

	func _process(dt: float) -> void:
		clock += dt
		if bool(look.lightning):
			if clock >= _next:
				var near := _now or not told_when
				if near:
					_struck = clock
				_now = false
				_next = clock + randf_range(CineWeather.FIELD_STRIKE_EVERY[0], CineWeather.FIELD_STRIKE_EVERY[1])
				Sfx.play("thunder_near" if near and told_when else "thunder_far", CineWeather.FIELD_THUNDER_DB + (4.0 if near and told_when else 0.0) + Sfx.duck(true, true))
			flash = CineWeather.flash_shape(clock - _struck)
			sun.light_energy = _sun_e + flash * 1.1
			env.ambient_light_energy = _amb_e + flash * 0.5
		for f in falls:
			var m: ShaderMaterial = (f as Fall).mat
			m.set_shader_parameter("clock", clock)
			m.set_shader_parameter("flash", flash)

## On a stormy battlefield: seconds between strikes, and how loud the
## thunder is under the battle's own sounds (dB).
const FIELD_STRIKE_EVERY := [14.0, 30.0]
const FIELD_THUNDER_DB := -12.0

## The sound of a look's weather: [[loop, dB against the others], ...].
## Free recordings, all of them (the Credits page has who made them).
static func beds(L: Dictionary) -> Array:
	var hard := 0.0 if float(L.amount) >= 0.8 else -7.0
	match String(L.weather):
		"rain":
			if String(L.name) == "jungle":
				return [["rain_jungle", -2.0]]
			if String(L.name).begins_with("mire"):      # (a drizzle: you hear the guns through it)
				return [["rain_loop", -9.0], [calm(L), -1.0]]
			return [["rain_loop", 0.0], ["rain_heavy", -3.0]] if bool(L.lightning) else [["rain_loop", -4.0]]
		"snow":
			return [["wind_snow", hard]]
		"sand":
			return [["wind_light", -4.0]] if String(L.name) == "dust" else [["wind_sand", hard]]
		"ash":
			return [["wind_ash", hard - 2.0]]
	return []

## What you hear over a field when nothing falls from the sky: the war a long
## way off, the night, the city under you.
static func calm(L: Dictionary) -> String:
	var n := String(L.name)
	if n in ["umbara", "mist", "night_mist", "dark"]:
		return "fog_dark"
	if n.begins_with("city"):
		return "city_far"
	if n.begins_with("mire"):
		return "war_far"            # (the guns never stop there: MireFog's flashes)
	return "night_field" if float(L.night) > 0.5 else "war_far"

## How loud those are: on the ride (at its height, before the music's
## share is taken off) and over a battle.
const RIDE_BED_DB := -8.0
const FIELD_BED_DB := -21.0


# ---------------------------------------------------------------- her own lights

## The gunship's own lighting (measured off the model, metres: nose -Z,
## starboard +X): strip lights along the bay roof, a red light on the port
## wingtip and a green one to starboard, a white strobe on the tail, a red
## beacon on her back, the glow of the cockpits, and two headlights under
## the chin with beams that show in haze. All of it comes up with the
## look's "night"; on a clear day none of it shows.
const WINGTIP := Vector3(7.95, -0.24, 3.6)
const TAIL := Vector3(0.0, 0.68, 9.25)
const BACK := Vector3(0.0, 2.22, -2.2)
const CHIN := Vector3(0.7, -1.05, -4.55)
const COCKPITS := [Vector3(0.0, 0.85, -4.0), Vector3(0.0, 1.7, -2.75)]
const STRIPS := [Vector3(0.58, 1.15, 1.2), Vector3(-0.58, 1.15, 1.2)]
const STRIP_LONG := 2.7
const BEAM_REACH := 42.0


static func lights(ship: Node3D, L: Dictionary) -> void:
	var night := float(L.night)
	var set := {"glows": [], "beams": [], "omni": []}
	if night <= 0.01 and float(L.beam) <= 0.01:
		ship.set_meta("lights", set)
		return
	# Strip lights in the bay: two cold bars under the roof, and the light they give.
	var strip_mat := CineLaat.glow_mat(Color(0.74, 0.88, 1.0), 0.4 + 1.9 * night)
	for at in STRIPS:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.025, STRIP_LONG)
		bar.mesh = bm
		bar.position = at
		bar.material_override = strip_mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(bar)
	var strip := OmniLight3D.new()
	strip.position = Vector3(0, CineLaat.ROOF - 0.35, 0.4)
	strip.omni_range = 3.2
	strip.light_color = Color(0.7, 0.85, 1.0)
	strip.light_energy = 0.4 * night
	strip.shadow_enabled = false
	ship.add_child(strip)
	(set.omni as Array).append([strip, 0.4 * night])
	# The cockpits: the green of the instruments on the canopy glass.
	for at in COCKPITS:
		var c := OmniLight3D.new()
		c.position = at
		c.omni_range = 1.5
		c.light_color = Color(0.45, 1.0, 0.8)
		c.light_energy = 0.7 * night
		c.shadow_enabled = false
		ship.add_child(c)
	# Running lights. [node, power, kind]: "" steady, "strobe", "beacon".
	for row in [[Vector3(-WINGTIP.x, WINGTIP.y, WINGTIP.z), Color(1.0, 0.12, 0.08), 0.9, ""],
			[WINGTIP, Color(0.15, 1.0, 0.35), 0.9, ""],
			[TAIL, Color(1.0, 1.0, 1.0), 1.3, "strobe"], [BACK, Color(1.0, 0.1, 0.06), 0.9, "beacon"]]:
		var g := CineKit.glow(float(row[2]), row[1], 0.0, 1.0)
		(g.material_override as ShaderMaterial).set_shader_parameter("min_size", 0.005)
		(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.3)
		g.position = row[0]
		ship.add_child(g)
		(set.glows as Array).append([g, 1.5 * night, String(row[3])])
	# Headlights under the chin, each with its beam.
	var beam := float(L.beam)
	if beam > 0.01:
		for side in [-1.0, 1.0]:
			var head := Node3D.new()
			head.position = Vector3(CHIN.x * side, CHIN.y, CHIN.z)
			head.rotation_degrees = Vector3(-4.0, -3.0 * side, 0.0)
			ship.add_child(head)
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.1
			cm.bottom_radius = 2.7
			cm.height = BEAM_REACH
			cm.cap_top = false
			cm.cap_bottom = false
			cm.radial_segments = 24
			cm.rings = 8
			cone.mesh = cm
			cone.rotation_degrees.x = 90.0          # its wide end forward
			cone.position.z = -BEAM_REACH * 0.5
			var mat := CineKit.shader_mat(BEAM_SHADER, {"col": Color(0.85, 0.92, 1.0), "reach": BEAM_REACH, "power": beam * 0.55})
			cone.material_override = mat
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cone.extra_cull_margin = BEAM_REACH
			head.add_child(cone)
			(set.beams as Array).append([mat, beam * 0.55])
			# The lamp itself: a hard white light when she is coming at you.
			var lamp := CineKit.glow(1.5, Color(0.86, 0.93, 1.0), beam * 2.2, 1.0)
			(lamp.material_override as ShaderMaterial).set_shader_parameter("aft", 1.0)
			(lamp.material_override as ShaderMaterial).set_shader_parameter("min_size", 0.006)
			lamp.rotation_degrees.y = 180.0
			head.add_child(lamp)
	ship.set_meta("lights", set)


## Blink her running lights for this frame (`t` = the ride's clock).
static func lights_frame(ship: Node3D, t: float) -> void:
	var set: Dictionary = ship.get_meta("lights", {})
	for row in set.get("glows", []):
		var p := float(row[1])
		match String(row[2]):
			"strobe":
				var u := fposmod(t, 1.5)
				p *= maxf(CineKit.bump(u, 0.0, 0.02, 0.06, 0.1), CineKit.bump(u, 0.16, 0.18, 0.22, 0.26)) * 1.6
			"beacon":
				p *= pow(0.5 + 0.5 * sin(t * 2.4), 3.0)
		CineKit.set_power(row[0], p)
