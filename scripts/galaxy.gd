class_name Galaxy
extends RefCounted
## The galaxy during the Clone Wars, loosely after the canon map: Deep Core in
## the middle, rings of Core Worlds, Colonies, Inner Rim, Expansion Region,
## Mid Rim and Outer Rim around it, plus Wild Space, the Unknown Regions,
## Hutt Space, Bothan Space and the Corporate Sector.
##
## Map units: about -1000..1000 each way, (0, 0) is the galactic centre,
## +y is "south" (down on the map).

const CENTER := Vector2.ZERO

## Rings, inside out. r = outer radius in map units.
const RINGS := [
	{"id": "deep", "name": "Deep Core", "r": 95.0, "col": Color("ff9a4a")},
	{"id": "core", "name": "Core Worlds", "r": 190.0, "col": Color("f2b45c")},
	{"id": "colonies", "name": "Colonies", "r": 280.0, "col": Color("d9b26a")},
	{"id": "inner", "name": "Inner Rim", "r": 380.0, "col": Color("9fb4c9")},
	{"id": "expansion", "name": "Expansion Region", "r": 480.0, "col": Color("7f9cc0")},
	{"id": "mid", "name": "Mid Rim", "r": 640.0, "col": Color("6c88b8")},
	{"id": "outer", "name": "Outer Rim", "r": 900.0, "col": Color("8a6fb0")},
]

## Blob regions drawn on top of the rings. Ellipses: center, radii, rotation.
const ZONES := [
	{"id": "unknown", "name": "Unknown Regions", "c": Vector2(-760, -80), "rx": 230.0, "ry": 560.0, "rot": 0.15, "col": Color("3a5a7a")},
	{"id": "wild", "name": "Wild Space", "c": Vector2(-560, 600), "rx": 260.0, "ry": 160.0, "rot": -0.5, "col": Color("3d7a6a")},
	{"id": "hutt", "name": "Hutt Space", "c": Vector2(560, 160), "rx": 170.0, "ry": 150.0, "rot": 0.0, "col": Color("6a4fa8")},
	{"id": "bothan", "name": "Bothan Space", "c": Vector2(400, 400), "rx": 120.0, "ry": 80.0, "rot": 0.3, "col": Color("a85a6a")},
	{"id": "corporate", "name": "Corporate Sector", "c": Vector2(620, -700), "rx": 220.0, "ry": 110.0, "rot": -0.25, "col": Color("a8503a")},
]

## Hyperspace routes: each one links its planets in order and is drawn brighter.
const ROUTES := [
	{"name": "Corellian Run", "stops": ["coruscant", "corellia", "anaxes", "christophsis", "ryloth", "geonosis"]},
	{"name": "Perlemian Trade Route", "stops": ["coruscant", "chandrila", "carida", "cato_neimoidia", "felucia", "mygeeto"]},
	{"name": "Hydian Way", "stops": ["kamino", "lothal", "onderon", "brentaal", "chandrila", "kashyyyk", "muunilinst", "corporate_hub"]},
	{"name": "Rimma Trade Route", "stops": ["alderaan", "naboo", "rodia", "utapau"]},
	{"name": "Corellian Trade Spine", "stops": ["corellia", "bothawui", "saleucami", "mustafar"]},
]

## owner: "ally" (Republic), "" (unclaimed) or "cis". income per turn.
## biome picks the battle terrain (see Terrain.BIOMES).
const PLANETS := [
	# Core Worlds and Colonies: the Republic's heart.
	{"id": "coruscant", "name": "Coruscant", "pos": Vector2(-30, 60), "owner": "ally", "income": 60, "biome": "coruscant"},
	{"id": "corellia", "name": "Corellia", "pos": Vector2(90, 120), "owner": "ally", "income": 40, "biome": "coruscant"},
	{"id": "alderaan", "name": "Alderaan", "pos": Vector2(-130, 150), "owner": "ally", "income": 35, "biome": "kashyyyk"},
	{"id": "chandrila", "name": "Chandrila", "pos": Vector2(-70, -90), "owner": "ally", "income": 30, "biome": "kashyyyk"},
	{"id": "kuat", "name": "Kuat", "pos": Vector2(80, -70), "owner": "ally", "income": 45, "biome": "coruscant"},
	{"id": "brentaal", "name": "Brentaal", "pos": Vector2(-220, -60), "owner": "ally", "income": 30, "biome": "utapau"},
	{"id": "carida", "name": "Carida", "pos": Vector2(170, -200), "owner": "ally", "income": 30, "biome": "kamino"},
	{"id": "anaxes", "name": "Anaxes", "pos": Vector2(230, 230), "owner": "ally", "income": 35, "biome": "geonosis"},
	{"id": "kamino", "name": "Kamino", "pos": Vector2(-640, 560), "owner": "ally", "income": 40, "biome": "kamino"},
	# Inner Rim, Expansion Region, Mid Rim: up for grabs.
	{"id": "onderon", "name": "Onderon", "pos": Vector2(-340, 120), "owner": "", "income": 20, "biome": "felucia"},
	{"id": "ord_mantell", "name": "Ord Mantell", "pos": Vector2(-300, -300), "owner": "", "income": 20, "biome": "utapau"},
	{"id": "mandalore", "name": "Mandalore", "pos": Vector2(-520, -120), "owner": "", "income": 25, "biome": "utapau"},
	{"id": "dantooine", "name": "Dantooine", "pos": Vector2(-560, -420), "owner": "", "income": 15, "biome": "kashyyyk"},
	{"id": "ilum", "name": "Ilum", "pos": Vector2(-640, -700), "owner": "", "income": 10, "biome": "mygeeto"},
	{"id": "lothal", "name": "Lothal", "pos": Vector2(-480, 330), "owner": "", "income": 15, "biome": "ryloth"},
	{"id": "naboo", "name": "Naboo", "pos": Vector2(-80, 440), "owner": "", "income": 25, "biome": "felucia"},
	{"id": "rodia", "name": "Rodia", "pos": Vector2(-20, 660), "owner": "", "income": 15, "biome": "felucia"},
	{"id": "kashyyyk", "name": "Kashyyyk", "pos": Vector2(-60, -420), "owner": "", "income": 25, "biome": "kashyyyk"},
	{"id": "dathomir", "name": "Dathomir", "pos": Vector2(140, -560), "owner": "", "income": 10, "biome": "umbara"},
	{"id": "bothawui", "name": "Bothawui", "pos": Vector2(410, 390), "owner": "", "income": 25, "biome": "utapau"},
	# Hutt Space: the Hutt cartels' own worlds. Rich and very well guarded.
	{"id": "nal_hutta", "name": "Nal Hutta", "pos": Vector2(560, 150), "owner": "hutt", "income": 35, "biome": "felucia"},
	{"id": "nar_shaddaa", "name": "Nar Shaddaa", "pos": Vector2(610, 200), "owner": "hutt", "income": 40, "biome": "coruscant"},
	{"id": "ylesia", "name": "Ylesia", "pos": Vector2(640, 95), "owner": "hutt", "income": 20, "biome": "kashyyyk"},
	{"id": "toydaria", "name": "Toydaria", "pos": Vector2(500, 215), "owner": "hutt", "income": 20, "biome": "ryloth"},
	{"id": "tatooine", "name": "Tatooine", "pos": Vector2(340, 700), "owner": "", "income": 15, "biome": "geonosis"},
	{"id": "florrum", "name": "Florrum", "pos": Vector2(620, 420), "owner": "", "income": 10, "biome": "geonosis"},
	# Separatist space: the outer arc from the north-east round to the south.
	{"id": "cato_neimoidia", "name": "Cato Neimoidia", "pos": Vector2(300, -300), "owner": "cis", "income": 35, "biome": "coruscant"},
	{"id": "christophsis", "name": "Christophsis", "pos": Vector2(380, 270), "owner": "cis", "income": 25, "biome": "christophsis"},
	{"id": "felucia", "name": "Felucia", "pos": Vector2(420, -480), "owner": "cis", "income": 25, "biome": "felucia"},
	{"id": "umbara", "name": "Umbara", "pos": Vector2(520, -200), "owner": "cis", "income": 30, "biome": "umbara"},
	{"id": "ryloth", "name": "Ryloth", "pos": Vector2(500, 560), "owner": "cis", "income": 25, "biome": "ryloth"},
	{"id": "saleucami", "name": "Saleucami", "pos": Vector2(700, 280), "owner": "cis", "income": 25, "biome": "ryloth"},
	{"id": "mygeeto", "name": "Mygeeto", "pos": Vector2(620, -560), "owner": "cis", "income": 40, "biome": "mygeeto"},
	{"id": "muunilinst", "name": "Muunilinst", "pos": Vector2(740, -380), "owner": "cis", "income": 45, "biome": "mygeeto"},
	{"id": "corporate_hub", "name": "Etti IV", "pos": Vector2(560, -760), "owner": "cis", "income": 35, "biome": "coruscant"},
	{"id": "utapau", "name": "Utapau", "pos": Vector2(140, 820), "owner": "cis", "income": 25, "biome": "utapau"},
	{"id": "geonosis", "name": "Geonosis", "pos": Vector2(560, 760), "owner": "cis", "income": 45, "biome": "geonosis"},
	{"id": "mustafar", "name": "Mustafar", "pos": Vector2(780, 600), "owner": "cis", "income": 30, "biome": "geonosis"},
	{"id": "serenno", "name": "Serenno", "pos": Vector2(820, -60), "owner": "cis", "income": 40, "biome": "kashyyyk"},
	{"id": "raxus", "name": "Raxus", "pos": Vector2(880, 140), "owner": "cis", "income": 60, "biome": "umbara"},
	{"id": "mimban", "name": "Mimban", "pos": Vector2(400, 10), "owner": "cis", "income": 25, "biome": "mimban"},
]

## Extra links so every world can be reached (on top of the routes).
const EXTRA_LINKS := [
	["coruscant", "kuat"], ["coruscant", "alderaan"], ["coruscant", "brentaal"],
	["kuat", "carida"], ["kuat", "chandrila"], ["alderaan", "onderon"], ["alderaan", "naboo"],
	["brentaal", "ord_mantell"], ["brentaal", "mandalore"], ["ord_mantell", "dantooine"],
	["ord_mantell", "kashyyyk"], ["dantooine", "ilum"], ["mandalore", "dantooine"], ["mandalore", "onderon"],
	["lothal", "naboo"], ["kashyyyk", "dathomir"], ["dathomir", "cato_neimoidia"], ["dathomir", "felucia"],
	["carida", "cato_neimoidia"], ["cato_neimoidia", "umbara"], ["umbara", "serenno"], ["umbara", "muunilinst"],
	["felucia", "corporate_hub"], ["mygeeto", "muunilinst"], ["serenno", "raxus"], ["raxus", "saleucami"],
	["anaxes", "bothawui"], ["anaxes", "corellia"], ["nal_hutta", "christophsis"], ["nal_hutta", "saleucami"],
	["nal_hutta", "umbara"], ["bothawui", "florrum"], ["florrum", "ryloth"], ["florrum", "saleucami"],
	["ryloth", "tatooine"], ["tatooine", "rodia"], ["tatooine", "geonosis"], ["utapau", "geonosis"],
	["mustafar", "geonosis"], ["mustafar", "ryloth"], ["naboo", "anaxes"], ["kamino", "rodia"],
	["nal_hutta", "nar_shaddaa"], ["nal_hutta", "ylesia"], ["nal_hutta", "toydaria"], ["toydaria", "christophsis"],
	["ylesia", "saleucami"], ["nar_shaddaa", "saleucami"],
	["mimban", "carida"], ["mimban", "umbara"], ["mimban", "christophsis"],
]

## Space stations along some lanes. Only small ships (like Mixoo-1) can dock;
## they're shops. "a"/"b" = the lane they sit on.
const STATIONS := [
	{"id": "st_bothan", "name": "Bothan Relay", "a": "anaxes", "b": "bothawui"},
	{"id": "st_naboo", "name": "Theed Waystation", "a": "naboo", "b": "anaxes"},
	{"id": "st_mantell", "name": "Mantell Exchange", "a": "ord_mantell", "b": "kashyyyk"},
	{"id": "st_rodia", "name": "Rodian Trade Post", "a": "tatooine", "b": "rodia"},
	{"id": "st_florrum", "name": "Florrum Market", "a": "bothawui", "b": "florrum"},
	{"id": "st_alderaan", "name": "Core Supply Depot", "a": "coruscant", "b": "alderaan"},
]

## What the stations sell. kind: what happens when you buy it.
const SHOP := [
	{"id": "bacta", "name": "Bacta crate", "cost": 80, "about": "Heals all wounded aboard"},
	{"id": "slicer", "name": "Slicer intel", "cost": 100, "about": "Reveals the next Separatist target"},
	{"id": "hyperdrive", "name": "Hyperdrive tune-up", "cost": 220, "standing": 1, "about": "Travel speed: +25%, all ships, one time"},
	{"id": "turbolaser", "name": "Turbolaser battery", "cost": 260, "standing": 1, "about": "Nearest world: +1 defence"},
	{"id": "shield", "name": "Shield generator", "cost": 420, "standing": 2, "about": "Nearest world: +2 defence"},
	{"id": "armour", "name": "Prototype armour", "cost": 350, "standing": 3, "about": "All clones aboard: +1 health, permanent"},
]

## Ship fittings (three per ship since v0.64: see fittings.gd for the rules).
##   slot:  "off" = weapon, "def" = defence, "util" = special
##   tier:  its level; levels 2 and 3 need research
##   cost:  what one ship pays for it (credits)
##   fx:    what it does in a space battle (read by space_combat.gd):
##     dmg +x firepower · hull +x hull · shield +x shields (can be negative)
##     regen xN shield recharge · vs_shield xN damage done to shields
##     vs_big +x against frigates, capital ships and stations · bypass = share
##     of the damage that skips their shields · anti_fighter xN against fighters
##     hp_dmg +x against an aimed hardpoint · pierce = share of a flagship's
##     escort screen ignored · repair = hull share repaired per minute
##     hp_guard = less damage to own hardpoints · pd = less damage from
##     fighters and bombers · ecm = less damage from everything
##   start: anyone can fit it from the first day
##   dark:  dark-market gear (Florrum Market, Rodian Trade Post, pirates)
##   carrier: only ships with a flight deck
const MODULES := {
	# ---- offence
	"turbolaser_1": {"name": "Level 1 turbolasers", "slot": "off", "tier": 1, "cost": 220, "icon": "guns", "start": true,
		"fx": {"dmg": 0.15}, "about": "+15% firepower."},
	"turbolaser_2": {"name": "Level 2 turbolasers", "slot": "off", "tier": 2, "cost": 380, "icon": "guns",
		"fx": {"dmg": 0.27}, "about": "+27% firepower."},
	"turbolaser_3": {"name": "Level 3 turbolasers", "slot": "off", "tier": 3, "cost": 640, "icon": "guns",
		"fx": {"dmg": 0.42}, "about": "+42% firepower."},
	"ion_1": {"name": "Level 1 ion cannons", "slot": "off", "tier": 1, "cost": 300, "start": true, "icon": "ion",
		"fx": {"vs_shield": 1.6, "dmg": 0.05}, "about": "Shield damage: +60%. Firepower: +5%."},
	"ion_2": {"name": "Level 2 ion cannons", "slot": "off", "tier": 2, "cost": 520, "icon": "ion",
		"fx": {"vs_shield": 2.2, "dmg": 0.1}, "about": "Shield damage: over x2. Firepower: +10%."},
	"torpedo_1": {"name": "Level 1 torpedoes", "slot": "off", "tier": 1, "cost": 340, "start": true, "icon": "torpedo",
		"fx": {"vs_big": 0.3, "bypass": 0.15}, "about": "Vs big ships and stations: +30%. Ignores shields: 15%."},
	"torpedo_2": {"name": "Level 2 torpedoes", "slot": "off", "tier": 2, "cost": 580, "icon": "torpedo",
		"fx": {"vs_big": 0.5, "bypass": 0.25}, "about": "Vs big ships and stations: +50%. Ignores shields: 25%."},
	"flak_1": {"name": "Level 1 flak guns", "slot": "off", "tier": 1, "cost": 240, "start": true, "icon": "flak",
		"fx": {"anti_fighter": 2.5}, "about": "Vs squadrons: x2.5 damage"},
	"flak_2": {"name": "Level 2 flak guns", "slot": "off", "tier": 2, "cost": 400, "icon": "flak",
		"fx": {"anti_fighter": 4.0}, "about": "4x damage to squadrons."},
	"bomber_bay": {"name": "Bomber bay", "slot": "off", "tier": 1, "cost": 320, "carrier": true,
		"fx": {}, "about": "Unlocks: Y-wing bombers on this ship"},
	"flight_deck": {"name": "Bigger flight deck", "slot": "off", "tier": 2, "cost": 380, "carrier": true,
		"fx": {}, "about": "Active squadrons: +1. Prep time: -25%."},
	"slicer_suite": {"name": "Slicer suite", "slot": "off", "tier": 2, "cost": 520, "dark": true, "icon": "scan",
		"fx": {"hp_dmg": 0.6, "pierce": 0.5}, "about": "Vs weak spots: +60%. Flagship escort protection: halved."},
	"overcharger": {"name": "Overcharger", "slot": "off", "tier": 3, "cost": 600, "dark": true, "icon": "broadside",
		"fx": {"dmg": 0.55, "shield": -0.25}, "about": "Illegal. Firepower: +55%. Shields: -25%."},
	# ---- defence
	"plating_1": {"name": "Level 1 hull plating", "slot": "def", "tier": 1, "cost": 200, "icon": "plating", "start": true,
		"fx": {"hull": 0.15}, "about": "+15% hull."},
	"plating_2": {"name": "Level 2 hull plating", "slot": "def", "tier": 2, "cost": 340, "icon": "plating",
		"fx": {"hull": 0.3}, "about": "+30% hull."},
	"plating_3": {"name": "Level 3 hull plating", "slot": "def", "tier": 3, "cost": 580, "icon": "plating",
		"fx": {"hull": 0.48}, "about": "+48% hull."},
	"shield_1": {"name": "Level 1 shields", "slot": "def", "tier": 1, "cost": 240, "start": true, "icon": "shields",
		"fx": {"shield": 0.25}, "about": "+25% shields."},
	"shield_2": {"name": "Level 2 shields", "slot": "def", "tier": 2, "cost": 400, "icon": "shields",
		"fx": {"shield": 0.45}, "about": "+45% shields."},
	"shield_3": {"name": "Level 3 shields", "slot": "def", "tier": 3, "cost": 660, "icon": "shields",
		"fx": {"shield": 0.7}, "about": "+70% shields."},
	"regen_1": {"name": "Level 1 shield chargers", "slot": "def", "tier": 1, "cost": 300, "start": true, "icon": "regen",
		"fx": {"regen": 1.7}, "about": "Shields recharge 70% faster."},
	"regen_2": {"name": "Level 2 shield chargers", "slot": "def", "tier": 2, "cost": 540, "icon": "regen",
		"fx": {"regen": 2.5}, "about": "Shield recharge: x2.5"},
	"dc_1": {"name": "Level 1 repair crews", "slot": "def", "tier": 1, "cost": 260, "start": true, "icon": "repairs",
		"fx": {"repair": 0.004, "hp_guard": 0.25}, "about": "Hull repair: 0.4% per minute. Weak spot damage taken: -25%."},
	"dc_2": {"name": "Level 2 repair crews", "slot": "def", "tier": 2, "cost": 440, "icon": "repairs",
		"fx": {"repair": 0.007, "hp_guard": 0.4}, "about": "Hull repair: 0.7% per minute. Weak spot damage taken: -40%."},
	"pd_1": {"name": "Level 1 point defence", "slot": "def", "tier": 1, "cost": 240, "start": true, "icon": "pd",
		"fx": {"pd": 0.35}, "about": "Fighter and bomber damage taken: -35%"},
	"pd_2": {"name": "Level 2 point defence", "slot": "def", "tier": 2, "cost": 400, "icon": "pd",
		"fx": {"pd": 0.55}, "about": "Fighter and bomber damage taken: -55%"},
	"ecm": {"name": "Jammer", "slot": "def", "tier": 2, "cost": 500, "dark": true, "icon": "jam",
		"fx": {"ecm": 0.18}, "about": "Damage taken: -18%"},
	# ---- specials
	"medbay": {"name": "Med bay", "slot": "util", "tier": 1, "cost": 250, "start": true, "about": "Heals wounded: 1 at a time, 1 hour each"},
	"troop_bay": {"name": "Troop bay", "slot": "util", "tier": 1, "cost": 200, "start": true, "about": "Berths: +8"},
	"sensors": {"name": "Long-range sensors", "slot": "util", "tier": 1, "cost": 220, "start": true, "about": "Pirate attacks: half"},
	"hyperdrive": {"name": "Hyperdrive", "slot": "util", "tier": 1, "cost": 250, "start": true, "about": "25% faster in hyperspace."},
	"recovery": {"name": "Recovery bay", "slot": "util", "tier": 1, "cost": 260, "start": true, "about": "Collects escape pods in battle"},
	# Rough space (part 4): each one answers one kind of terrain.
	"deflectors": {"name": "Rock deflectors", "slot": "util", "tier": 1, "cost": 260, "start": true, "icon": "deflectors",
		"fx": {"rock_safe": 1.0}, "about": "Asteroid fields: no damage, 85% speed"},
	"nebsensors": {"name": "Nebula sensors", "slot": "util", "tier": 1, "cost": 240, "start": true, "icon": "nebsensors",
		"fx": {"neb_safe": 1.0}, "about": "Nebulae: full range, x2 sight, half shield recharge"},
	"hardening": {"name": "Ion shielding", "slot": "util", "tier": 2, "cost": 340, "icon": "hardening",
		"fx": {"ion_hard": 1.0}, "about": "Ion attacks: half shield loss, half stun time"},
	"baffles": {"name": "Sensor baffles", "slot": "util", "tier": 1, "cost": 300, "dark": true, "about": "Stealth: much harder to detect"},
	"ghost": {"name": "Ghost cloak", "slot": "util", "tier": 2, "cost": 600, "dark": true, "about": "Invisible: 1 hour, once a day"},
	"smuggler_hold": {"name": "Smuggler's hold", "slot": "util", "tier": 1, "cost": 250, "dark": true, "about": "Customs searches: find nothing"},
}
const SLOT_NAMES := {"off": "Weapon", "def": "Defence", "util": "Special"}
## Modules from before part 3 and what they became.
const OLD_MODULES := {"guns": "turbolaser_2", "plating": "plating_2"}

## Ship abilities in space battles. Your captains use them on their own when
## you're away (if it makes sense); you can fire them by hand from the map.
## cd = cooldown, dur = how long the effect lasts (seconds), lvl = the ship
## reputation level that unlocks it (0 Unknown, 1 Known, 2 Respected,
## 3 Feared, 4 Legendary), icon = the picture on its button.
const AB := {
	"scramble": {"name": "Scramble!", "icon": "launch", "cd": 5400.0, "about": "Launches the next squadron now"},
	"shields": {"name": "Double front shields", "icon": "shields", "cd": 3600.0, "dur": 1800.0, "about": "Shield recharge: x4. Firepower: 70%. Time: 30 min."},
	"broadside": {"name": "Full broadside", "icon": "broadside", "cd": 5400.0, "dur": 1200.0, "about": "Damage vs 1 target: +60%. Time: 20 min."},
	"ion": {"name": "Ion volley", "icon": "ion", "cd": 7200.0, "about": "Target's shields: -60%"},
	"rally": {"name": "Rally the fleet", "icon": "rally", "cd": 14400.0, "about": "All ships: +30% shields"},
	"coordinate": {"name": "Coordinate fire", "icon": "coordinate", "cd": 7200.0, "dur": 1800.0, "about": "All ships: +25% damage. Time: 30 min."},
	"jam": {"name": "Jam their targeting", "icon": "jam", "cd": 7200.0, "dur": 1800.0, "about": "Enemy damage: -30%. Time: 30 min."},
	"scan": {"name": "Tactical scan", "icon": "scan", "cd": 5400.0, "dur": 2400.0, "about": "Target takes +40% damage. Time: 40 min."},
	"repairs": {"name": "Fleet repair teams", "icon": "repairs", "cd": 14400.0, "about": "All ships: +12% hull"},
	"evade": {"name": "Evasive manoeuvres", "icon": "evade", "cd": 5400.0, "dur": 1200.0, "about": "Damage taken: half. Time: 20 min."},
	"repair": {"name": "Damage control", "icon": "repair", "cd": 7200.0, "about": "This ship: +20% hull"},
	"flak": {"name": "Point defence", "icon": "flak", "cd": 5400.0, "dur": 1800.0, "about": "Vs fighters: x2 damage. Time: 30 min."},
	"ghost": {"name": "Run silent", "icon": "ghost", "cd": 7200.0, "dur": 900.0, "about": "Can't be targeted. Time: 15 min."},
	"spot": {"name": "Spot for the fleet", "icon": "spot", "cd": 5400.0, "dur": 1800.0, "about": "All ships: +15% damage. Time: 30 min."},
	"tractor": {"name": "Tractor sweep", "icon": "tractor", "cd": 3600.0, "about": "Collects all escape pods in long range"},
}
## Enemy veterancy names, by level.
const ENEMY_RANKS := ["Green", "Blooded", "Veteran", "Elite", "Ace"]
const ENEMY_XP_LEVELS := [0, 6, 15, 30, 50]


static func enemy_level(xp: int) -> int:
	var lvl := 0
	for i in ENEMY_XP_LEVELS.size():
		if xp >= ENEMY_XP_LEVELS[i]:
			lvl = i
	return lvl


const SHIP_ABILITIES := {
	"venator": [["scramble", 0], ["shields", 0], ["broadside", 2], ["ion", 3], ["rally", 4]],
	"command": [["coordinate", 0], ["shields", 0], ["jam", 1], ["scan", 2], ["repairs", 4]],
	"mixoo": [["evade", 0], ["repair", 1], ["flak", 2], ["spot", 3]],
	"frigate": [["evade", 0], ["flak", 1], ["repair", 2], ["broadside", 3]],
	"shuttle": [["evade", 0], ["ghost", 1], ["spot", 2], ["jam", 3]],
	"dropship": [["evade", 0], ["tractor", 1], ["repair", 2], ["ghost", 3]],
	# Enemy hulls: veteran crews unlock more (enemy ships level up too).
	"providence": [["scramble", 1], ["shields", 0], ["jam", 2], ["broadside", 3], ["repairs", 4]],
	"lucrehulk": [["scramble", 1], ["shields", 0], ["jam", 0], ["scan", 2], ["rally", 3], ["broadside", 4]],
	"munificent": [["ion", 0], ["shields", 1], ["repair", 2], ["broadside", 3], ["jam", 4]],
	"hutt_cruiser": [["shields", 0], ["flak", 1], ["broadside", 2], ["repair", 3]],
	"pirate_frigate": [["evade", 0], ["flak", 1], ["ghost", 2], ["repair", 3]],
}


## Every ability a ship class has: [{id, name, icon, cd, dur?, about, lvl}].
static func abilities_of(kind: String) -> Array:
	var out := []
	for e in SHIP_ABILITIES.get(kind, []):
		var ab: Dictionary = AB[e[0]].duplicate()
		ab.id = e[0]
		ab.lvl = e[1]
		out.append(ab)
	return out


## Space battle doctrines: how a ship picks its targets on its own.
const DOCTRINES := {
	"nearest": {"name": "Engage nearest", "icon": "attack", "about": "Target: closest enemy"},
	"strongest": {"name": "Biggest threat first", "icon": "threat", "about": "Target: most hull left"},
	"weakest": {"name": "Finish the wounded", "icon": "weak", "about": "Target: most damaged"},
	"capitals": {"name": "Capital ships first", "icon": "capital", "about": "Target: cruisers and carriers"},
	"fighters": {"name": "Screen fighters", "icon": "flak", "about": "Target: fighters and gunboats"},
	"guard": {"name": "Guard position", "icon": "hold", "about": "Holds position. Target: anything in range"},
}

## Formation layouts: offsets (map units) for ship N in a group. The first
## ship sits at the anchor, facing the enemy (+y is towards their side).
const FORMATIONS := {
	"line": {"name": "Battle line", "about": "Side by side. All guns can fire."},
	"wedge": {"name": "Wedge", "about": "Lead ship in front, wings behind"},
	"column": {"name": "Column", "about": "Single file. Small target."},
	"wall": {"name": "Shield wall", "about": "Two rows: big ships front, small ones back"},
	"ring": {"name": "Defensive ring", "about": "Ring. Covers all sides."},
}


## Where each ship of a formation sits, biggest first (offsets from its
## middle, -y = further back). Roomy on purpose (Casper, v0.30: "I want the
## ships to stay further apart, sometimes it's too close and it becomes way
## too cluttered"): a Venator is about 390 long on this scale.
static func formation_slots(kind: String, n: int, spacing: float = 380.0) -> Array:
	var out := []
	# A battle line longer than seven ships forms two staggered rows, so it
	# still fits on the map.
	var per := n if n <= 7 else int(ceil(n / 2.0))
	for i in n:
		match kind:
			"wedge":
				var row := (i + 1) / 2
				var side := -1.0 if i % 2 == 1 else 1.0
				out.append(Vector2(side * row * spacing * 0.8 if i > 0 else 0.0, -row * spacing * 0.75))
			"column":
				out.append(Vector2(0, -i * spacing * 1.15))
			"wall":
				var r := i % 2
				var k := i / 2
				var w := (n + 1) / 2
				out.append(Vector2((k - (w - 1) * 0.5) * spacing + r * spacing * 0.5, -r * spacing * 0.9))
			"ring":
				if n == 1:
					out.append(Vector2.ZERO)
				else:
					var a := TAU * i / n
					var rad := spacing * maxf(0.8, n / 5.0)
					out.append(Vector2(sin(a), -cos(a)) * rad)
			_:
				var line := i / per
				var in_line := per if line == 0 else n - per
				out.append(Vector2((i % per - (in_line - 1) * 0.5) * spacing, -line * spacing * 0.95))
	return out


const DARK_MARKETS := ["st_florrum", "st_rodia"]
## Outposts whose docks take any ship, capitals too: they repair hulls for credits.
const BIG_DOCKS := ["st_mantell", "st_alderaan", "st_rodia"]


static func module_name(id: String) -> String:
	return MODULES.get(id, {}).get("name", id)


static func module_slot(id: String) -> String:
	return MODULES.get(id, {}).get("slot", "util")


## The picture for a module (the tiers of one family share theirs).
static func module_icon(id: String) -> String:
	return MODULES.get(id, {}).get("icon", id)


## Everything a list of fitted modules does in a space battle, added up.
static func module_fx(mods: Array) -> Dictionary:
	var out := {}
	for id in mods:
		var fx: Dictionary = MODULES.get(id, {}).get("fx", {})
		for k in fx:
			if k in ["regen", "vs_shield", "anti_fighter"]:
				out[k] = float(out.get(k, 1.0)) * float(fx[k])
			else:
				out[k] = float(out.get(k, 0.0)) + float(fx[k])
	return out


## Separatist core worlds (Casper, v0.19): the worlds that keep the droid war
## machine running, the way Kamino (clones) and Coruscant (the Senate) keep the
## Republic's. Take all of them to win the war. Each one you take hurts them.
const CIS_CORE := [
	{"id": "geonosis", "role": "Droid foundries", "short": "droid foundries", "about": "Role: droid production",
		"effect": "If captured: droid squads cost +50%"},
	{"id": "raxus", "role": "Separatist Parliament", "short": "Parliament", "about": "Role: Separatist capital",
		"effect": "If captured: 33% fewer offensives"},
	{"id": "muunilinst", "role": "Banking Clan vaults", "short": "Banking Clan vaults", "about": "Role: Banking Clan funding",
		"effect": "If captured: enemy income -25%"},
]

## The Republic's own core worlds (shown on the planet panel).
const REPUBLIC_CORE := [
	{"id": "kamino", "role": "Clone production", "about": "Role: clone production"},
	{"id": "coruscant", "role": "The Senate", "about": "Role: Republic capital, diplomacy"},
]

## Worlds the Separatists guard hardest: bigger garrisons and a flagship in
## orbit. The core worlds plus Dooku's Serenno and Mustafar.
const STRONGHOLDS := ["raxus", "geonosis", "muunilinst", "serenno", "mustafar"]


static func cis_core_ids() -> Array:
	return CIS_CORE.map(func(c): return c.id)


## The core-world entry for a planet (Separatist or Republic), or {}.
static func core_info(pid: String) -> Dictionary:
	for c in CIS_CORE + REPUBLIC_CORE:
		if c.id == pid:
			return c
	return {}


static func region_of(pos: Vector2) -> String:
	for z in ZONES:
		if _in_zone(pos, z):
			return z.name
	var d := pos.distance_to(CENTER)
	for r in RINGS:
		if d <= r.r:
			return r.name
	return "Outer Rim"


static func _in_zone(pos: Vector2, z: Dictionary) -> bool:
	var p: Vector2 = (pos - z.c).rotated(-z.rot)
	return pow(p.x / z.rx, 2) + pow(p.y / z.ry, 2) <= 1.0


static func biome_of(planet_id: String) -> String:
	for p in PLANETS:
		if p.id == planet_id:
			return p.get("biome", "")
	return ""


## All lanes as [a, b] pairs (no duplicates).
static func lanes() -> Array:
	var seen := {}
	var out := []
	var add := func(a: String, b: String):
		var key := a + "|" + b if a < b else b + "|" + a
		if not seen.has(key):
			seen[key] = true
			out.append([a, b])
	for r in ROUTES:
		for i in r.stops.size() - 1:
			add.call(r.stops[i], r.stops[i + 1])
	for l in EXTRA_LINKS:
		add.call(l[0], l[1])
	return out


## Which named route a lane belongs to, or "".
static func route_of(a: String, b: String) -> String:
	for r in ROUTES:
		var i: int = r.stops.find(a)
		var j: int = r.stops.find(b)
		if i != -1 and j != -1 and abs(i - j) == 1:
			return r.name
	return ""
