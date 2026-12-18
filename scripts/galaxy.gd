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
	{"id": "bacta", "name": "Bacta crate", "cost": 80, "about": "Heals every wounded trooper aboard your ship."},
	{"id": "slicer", "name": "Slicer intel", "cost": 100, "about": "A slicer digs up the Separatists' next target."},
	{"id": "hyperdrive", "name": "Hyperdrive tune-up", "cost": 220, "standing": 1, "about": "All your ships fly 25% faster. One-off."},
	{"id": "turbolaser", "name": "Turbolaser battery", "cost": 260, "standing": 1, "about": "+1 defence at your closest world: it fires on attackers before the fight."},
	{"id": "shield", "name": "Shield generator", "cost": 420, "standing": 2, "about": "+2 defence at your closest world."},
	{"id": "armour", "name": "Prototype armour", "cost": 350, "standing": 3, "about": "Every clone aboard gets +1 health for good."},
]

## Ship modules (reworked in the space overhaul's part 3).
## Every ship has ONE offence slot, ONE defence slot and a few utility slots.
## Offence and defence modules draw reactor power (`power`), and a hull's
## reactor can't feed the best of both: fit a big gun and there's less left
## for shields, so ships end up brawlers, tanks or something in between.
##   slot:  "off" / "def" / "util"
##   tier:  1-3 (Mk I-III); higher tiers need research stations to research
##   fx:    what it does in a space battle (read by space_combat.gd):
##     dmg +x firepower · hull +x hull · shield +x shields (can be negative)
##     regen xN shield recharge · vs_shield xN damage done to shields
##     vs_big +x against frigates, capital ships and stations · bypass = share
##     of the damage that skips their shields · anti_fighter xN against fighters
##     hp_dmg +x against an aimed hardpoint · pierce = share of a flagship's
##     escort screen ignored · repair = hull share repaired per minute
##     hp_guard = less damage to own hardpoints · pd = less damage from
##     fighters and bombers · ecm = less damage from everything
##   start: the schematic is known from the first day
##   dark:  dark-market gear (Florrum Market, Rodian Trade Post, pirates)
##   carrier: only ships with a flight deck
## Modules are things you OWN (Game.lab_state.stores): build them in Pte
## Vale's workshop from a schematic, or buy them finished from traders.
const MODULES := {
	# ---- offence
	"turbolaser_1": {"name": "Turbolaser battery Mk I", "slot": "off", "tier": 1, "power": 2, "cost": 220, "icon": "guns", "start": true,
		"fx": {"dmg": 0.15}, "about": "+15% firepower."},
	"turbolaser_2": {"name": "Turbolaser battery Mk II", "slot": "off", "tier": 2, "power": 4, "cost": 380, "icon": "guns",
		"fx": {"dmg": 0.27}, "about": "+27% firepower."},
	"turbolaser_3": {"name": "Turbolaser battery Mk III", "slot": "off", "tier": 3, "power": 7, "cost": 640, "icon": "guns",
		"fx": {"dmg": 0.42}, "about": "+42% firepower."},
	"ion_1": {"name": "Ion cannon array Mk I", "slot": "off", "tier": 1, "power": 3, "cost": 300, "icon": "ion",
		"fx": {"vs_shield": 1.6, "dmg": 0.05}, "about": "Strips shields 60% faster, +5% firepower."},
	"ion_2": {"name": "Ion cannon array Mk II", "slot": "off", "tier": 2, "power": 5, "cost": 520, "icon": "ion",
		"fx": {"vs_shield": 2.2, "dmg": 0.1}, "about": "Strips shields more than twice as fast, +10% firepower."},
	"torpedo_1": {"name": "Proton torpedo tubes Mk I", "slot": "off", "tier": 2, "power": 3, "cost": 340, "icon": "torpedo",
		"fx": {"vs_big": 0.3, "bypass": 0.15}, "about": "+30% against frigates, capital ships and stations; 15% of it goes straight through their shields."},
	"torpedo_2": {"name": "Proton torpedo tubes Mk II", "slot": "off", "tier": 3, "power": 5, "cost": 580, "icon": "torpedo",
		"fx": {"vs_big": 0.5, "bypass": 0.25}, "about": "+50% against frigates, capital ships and stations; a quarter of it goes straight through their shields."},
	"flak_1": {"name": "Flak battery Mk I", "slot": "off", "tier": 1, "power": 2, "cost": 240, "icon": "flak",
		"fx": {"anti_fighter": 2.5}, "about": "Guns that can track fighters: 2.5x damage to squadrons."},
	"flak_2": {"name": "Flak battery Mk II", "slot": "off", "tier": 2, "power": 3, "cost": 400, "icon": "flak",
		"fx": {"anti_fighter": 4.0}, "about": "4x damage to squadrons."},
	"bomber_bay": {"name": "Ordnance bay", "slot": "off", "tier": 1, "power": 3, "cost": 320, "carrier": true,
		"fx": {}, "about": "Torpedo magazines and loading crews: this carrier can ready Y-wing bomber squadrons."},
	"flight_deck": {"name": "Expanded flight deck", "slot": "off", "tier": 2, "power": 4, "cost": 380, "carrier": true,
		"fx": {}, "about": "One more squadron in space at a time, and squadrons are readied 25% faster."},
	"slicer_suite": {"name": "Slicer targeting suite", "slot": "off", "tier": 2, "power": 3, "cost": 520, "dark": true, "icon": "scan",
		"fx": {"hp_dmg": 0.6, "pierce": 0.5}, "about": "Stolen fire-control codes: +60% against a hardpoint you aim at, and a flagship's escorts soak only half as much of this ship's fire."},
	"overcharger": {"name": "Reactor overcharger", "slot": "off", "tier": 3, "power": 5, "cost": 600, "dark": true, "icon": "broadside",
		"fx": {"dmg": 0.55, "shield": -0.25}, "about": "Illegal and it shows: +55% firepower, but 25% weaker shields."},
	# ---- defence
	"plating_1": {"name": "Hull plating Mk I", "slot": "def", "tier": 1, "power": 2, "cost": 200, "icon": "plating", "start": true,
		"fx": {"hull": 0.15}, "about": "+15% hull."},
	"plating_2": {"name": "Hull plating Mk II", "slot": "def", "tier": 2, "power": 4, "cost": 340, "icon": "plating",
		"fx": {"hull": 0.3}, "about": "+30% hull."},
	"plating_3": {"name": "Hull plating Mk III", "slot": "def", "tier": 3, "power": 7, "cost": 580, "icon": "plating",
		"fx": {"hull": 0.48}, "about": "+48% hull."},
	"shield_1": {"name": "Shield booster Mk I", "slot": "def", "tier": 1, "power": 2, "cost": 240, "icon": "shields",
		"fx": {"shield": 0.25}, "about": "+25% shields."},
	"shield_2": {"name": "Shield booster Mk II", "slot": "def", "tier": 2, "power": 4, "cost": 400, "icon": "shields",
		"fx": {"shield": 0.45}, "about": "+45% shields."},
	"shield_3": {"name": "Shield booster Mk III", "slot": "def", "tier": 3, "power": 7, "cost": 660, "icon": "shields",
		"fx": {"shield": 0.7}, "about": "+70% shields."},
	"regen_1": {"name": "Shield regenerator Mk I", "slot": "def", "tier": 2, "power": 3, "cost": 300, "icon": "regen",
		"fx": {"regen": 1.7}, "about": "Shields recharge 70% faster."},
	"regen_2": {"name": "Shield regenerator Mk II", "slot": "def", "tier": 3, "power": 5, "cost": 540, "icon": "regen",
		"fx": {"regen": 2.5}, "about": "Shields recharge two and a half times as fast."},
	"dc_1": {"name": "Damage control teams Mk I", "slot": "def", "tier": 1, "power": 2, "cost": 260, "icon": "repairs",
		"fx": {"repair": 0.004, "hp_guard": 0.25}, "about": "Repairs 0.4% of the hull a minute in battle, and hardpoints take 25% less damage."},
	"dc_2": {"name": "Damage control teams Mk II", "slot": "def", "tier": 2, "power": 4, "cost": 440, "icon": "repairs",
		"fx": {"repair": 0.007, "hp_guard": 0.4}, "about": "Repairs 0.7% of the hull a minute in battle, and hardpoints take 40% less damage."},
	"pd_1": {"name": "Point-defence screen Mk I", "slot": "def", "tier": 1, "power": 2, "cost": 240, "icon": "pd",
		"fx": {"pd": 0.35}, "about": "35% less damage from fighters and bombers."},
	"pd_2": {"name": "Point-defence screen Mk II", "slot": "def", "tier": 2, "power": 3, "cost": 400, "icon": "pd",
		"fx": {"pd": 0.55}, "about": "55% less damage from fighters and bombers."},
	"ecm": {"name": "ECM jammer", "slot": "def", "tier": 2, "power": 3, "cost": 500, "dark": true, "icon": "jam",
		"fx": {"ecm": 0.18}, "about": "Scrambles their targeting: everything that fires at this ship does 18% less."},
	# ---- utility (no reactor power)
	"medbay": {"name": "Med bay", "slot": "util", "tier": 1, "power": 0, "cost": 250, "start": true, "about": "Heals the wounded aboard, one at a time (1 hour each)."},
	"troop_bay": {"name": "Troop bay", "slot": "util", "tier": 1, "power": 0, "cost": 200, "start": true, "about": "Room for 8 more troopers aboard."},
	"sensors": {"name": "Long-range sensors", "slot": "util", "tier": 1, "power": 0, "cost": 220, "start": true, "about": "Pirates find you half as often."},
	"hyperdrive": {"name": "Hyperdrive upgrade", "slot": "util", "tier": 1, "power": 0, "cost": 250, "start": true, "about": "25% faster in hyperspace."},
	"recovery": {"name": "Recovery bay", "slot": "util", "tier": 1, "power": 0, "cost": 260, "start": true, "about": "Lets this ship scoop up escape pods in battle."},
	# Rough space (part 4): each one answers one kind of terrain.
	"deflectors": {"name": "Particle deflectors", "slot": "util", "tier": 1, "power": 0, "cost": 260, "icon": "deflectors",
		"fx": {"rock_safe": 1.0}, "about": "Asteroid fields: no hull damage, and she keeps 85% of her speed instead of half."},
	"nebsensors": {"name": "Hardened sensors", "slot": "util", "tier": 1, "power": 0, "cost": 240, "icon": "nebsensors",
		"fx": {"neb_safe": 1.0}, "about": "Nebulae: full gun range, twice the sight, and shields still recharge at half speed."},
	"hardening": {"name": "Ion-hardened circuits", "slot": "util", "tier": 2, "power": 0, "cost": 340, "icon": "hardening",
		"fx": {"ion_hard": 1.0}, "about": "Ion mines and planetary ion cannons: half the shield loss, and half the time dead in space."},
	"baffles": {"name": "Sensor baffles", "slot": "util", "tier": 1, "power": 0, "cost": 300, "dark": true, "about": "Much harder to spot when scouting or slipping through."},
	"ghost": {"name": "Ghost cloak", "slot": "util", "tier": 2, "power": 0, "cost": 600, "dark": true, "about": "Once a day: completely invisible for 1 hour."},
	"smuggler_hold": {"name": "Smuggler's hold", "slot": "util", "tier": 1, "power": 0, "cost": 250, "dark": true, "about": "Customs searches never find your upgrades."},
}
## Utility slots per hull (on top of the one offence and one defence slot).
const UTILITY_SLOTS := {"mixoo": 2, "frigate": 2, "venator": 3, "shuttle": 1, "dropship": 2, "command": 3}
## Reactor power per hull, shared by the offence and defence module.
const REACTOR := {"mixoo": 5, "frigate": 7, "venator": 10, "shuttle": 4, "dropship": 4, "command": 12}
const SLOT_NAMES := {"off": "Offence", "def": "Defence", "util": "Utility"}
## Modules from before part 3 and what they became.
const OLD_MODULES := {"guns": "turbolaser_2", "plating": "plating_2"}

## Ship abilities in space battles. Your captains use them on their own when
## you're away (if it makes sense); you can fire them by hand from the map.
## cd = cooldown, dur = how long the effect lasts (seconds), lvl = the ship
## reputation level that unlocks it (0 Unknown, 1 Known, 2 Respected,
## 3 Feared, 4 Legendary), icon = the picture on its button.
const AB := {
	"scramble": {"name": "Scramble!", "icon": "launch", "cd": 5400.0, "about": "Every pilot to the deck: the squadron being readied launches at once."},
	"shields": {"name": "Double front shields", "icon": "shields", "cd": 3600.0, "dur": 1800.0, "about": "Shields recharge 4x as fast for 30 min, guns at 70%."},
	"broadside": {"name": "Full broadside", "icon": "broadside", "cd": 5400.0, "dur": 1200.0, "about": "Every turbolaser on one target: +60% damage for 20 min."},
	"ion": {"name": "Ion volley", "icon": "ion", "cd": 7200.0, "about": "Knocks out 60% of the current target's shields at once."},
	"rally": {"name": "Rally the fleet", "icon": "rally", "cd": 14400.0, "about": "Every ship of yours gets 30% of its shields back."},
	"coordinate": {"name": "Coordinate fire", "icon": "coordinate", "cd": 7200.0, "dur": 1800.0, "about": "Every ship of yours deals +25% for 30 min."},
	"jam": {"name": "Jam their targeting", "icon": "jam", "cd": 7200.0, "dur": 1800.0, "about": "Enemy ships deal 30% less damage for 30 min."},
	"scan": {"name": "Tactical scan", "icon": "scan", "cd": 5400.0, "dur": 2400.0, "about": "Marks the current target: it takes +40% damage from everyone for 40 min."},
	"repairs": {"name": "Fleet repair teams", "icon": "repairs", "cd": 14400.0, "about": "Every ship of yours patches up 12% of its hull."},
	"evade": {"name": "Evasive manoeuvres", "icon": "evade", "cd": 5400.0, "dur": 1200.0, "about": "Takes half damage for 20 min."},
	"repair": {"name": "Damage control", "icon": "repair", "cd": 7200.0, "about": "Repairs 20% of this ship's hull."},
	"flak": {"name": "Point defence", "icon": "flak", "cd": 5400.0, "dur": 1800.0, "about": "Shreds fighters: double damage against them for 30 min."},
	"ghost": {"name": "Run silent", "icon": "ghost", "cd": 7200.0, "dur": 900.0, "about": "Goes dark: the enemy can't target this ship for 15 min."},
	"spot": {"name": "Spot for the fleet", "icon": "spot", "cd": 5400.0, "dur": 1800.0, "about": "Feeds targeting data: your fleet deals +15% for 30 min."},
	"tractor": {"name": "Tractor sweep", "icon": "tractor", "cd": 3600.0, "about": "Pulls in every escape pod within long range."},
}
## Enemy veterancy names, by level (same xp steps as your ship reputation).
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
	"nearest": {"name": "Engage nearest", "icon": "attack", "about": "Fight whatever is closest. Solid all-round choice."},
	"strongest": {"name": "Biggest threat first", "icon": "threat", "about": "Go after the enemy with the most hull left."},
	"weakest": {"name": "Finish the wounded", "icon": "weak", "about": "Pick off the most damaged enemy to thin their numbers fast."},
	"capitals": {"name": "Capital ships first", "icon": "capital", "about": "Ignore fighters, hunt their cruisers and carriers."},
	"fighters": {"name": "Screen fighters", "icon": "flak", "about": "Clear vulture swarms and gunboats before anything else."},
	"guard": {"name": "Guard position", "icon": "hold", "about": "Hold the line and only shoot what comes into range."},
}

## Formation layouts: offsets (map units) for ship N in a group. The first
## ship sits at the anchor, facing the enemy (+y is towards their side).
const FORMATIONS := {
	"line": {"name": "Battle line", "about": "Side by side. Every gun can fire."},
	"wedge": {"name": "Wedge", "about": "Spearhead: the lead ship takes the heat, the wings flank."},
	"column": {"name": "Column", "about": "Nose to tail. A narrow target that punches through."},
	"wall": {"name": "Shield wall", "about": "Two staggered rows: big ships in front, small ones behind."},
	"ring": {"name": "Defensive ring", "about": "Circle around the middle, covering every side."},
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


## Reactor power a list of fitted modules draws.
static func power_used(mods: Array) -> int:
	var n := 0
	for id in mods:
		n += int(MODULES.get(id, {}).get("power", 0))
	return n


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
	{"id": "geonosis", "role": "Droid foundries", "short": "droid foundries", "about": "Where the droid armies are built.",
		"effect": "Droid squads cost them half as much again."},
	{"id": "raxus", "role": "Separatist Parliament", "short": "Parliament", "about": "The Confederacy's capital. It rallies their worlds and plans their offensives.",
		"effect": "Their offensives come a third less often."},
	{"id": "muunilinst", "role": "Banking Clan vaults", "short": "Banking Clan vaults", "about": "The InterGalactic Banking Clan bankrolls the war.",
		"effect": "Their income drops by a quarter."},
]

## The Republic's own core worlds (shown on the planet panel).
const REPUBLIC_CORE := [
	{"id": "kamino", "role": "Clone production", "about": "Every clone in your army started out here."},
	{"id": "coruscant", "role": "The Senate", "about": "Diplomacy, and the Republic's capital."},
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
