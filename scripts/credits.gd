class_name Credits
extends RefCounted
## Everybody whose work is in the game: what the Credits page on the title
## screen shows (scripts/credits_view.gd). README.md holds the long version.
##
## Adding something by somebody else? One line here and one in the README;
## `python3 tools/check_credits.py` tells you when either is missing.
##
## A person: {who, url, note, works}. A work: [what it is in the game, its own
## title, link, licence], the last three may be left out.

const BY4 := "CC BY 4.0"
const BY3 := "CC BY 3.0"
const SA3 := "CC BY-SA 3.0"
const CC0 := "CC0"
const OFL := "OFL 1.1"
const MIT := "MIT"

## Where each licence can be read.
const LICENCES := {
	BY4: "https://creativecommons.org/licenses/by/4.0/",
	BY3: "https://creativecommons.org/licenses/by/3.0/",
	SA3: "https://creativecommons.org/licenses/by-sa/3.0/",
	CC0: "https://creativecommons.org/publicdomain/zero/1.0/",
	OFL: "https://openfontlicense.org",
	MIT: "https://opensource.org/license/mit",
}

const SK := "https://sketchfab.com/"
const SKM := "https://sketchfab.com/3d-models/"

const SECTIONS := [
	{"id": "game", "icon": "star", "name": "The game", "sub": "Thank you, everybody", "people": [
		{"who": "Mixa", "works": [["Game, story and clone paint"]]},
		{"who": "Claude (Anthropic's AI)", "works": [["Icons and home-made sounds"]]},
		{"who": "Godot Engine", "url": "https://godotengine.org", "works": [["Game engine", "Juan Linietsky, Ariel Manzur and contributors", "https://godotengine.org/license", MIT]]},
		{"who": "Mark Jarzynski and Marc Olano", "works": [["Planets' surface patterns", "pcg3d", "https://github.com/markjarzynski/PCG3D", MIT]]},
		{"who": "Inigo Quilez", "url": "https://iquilezles.org", "works": [["Stars and burning wrecks", "Noise - value - 3D", "https://www.shadertoy.com/view/4sfGzS", MIT]]},
		{"who": "Jorge Jimenez", "works": [["Gas clouds and see-through trees", "Interleaved gradient noise"]]},
	], "note": "Free, unofficial fan game. Not approved or sponsored by Lucasfilm or Disney, who own Star Wars."},

	{"id": "music", "icon": "play", "name": "Music", "sub": "Used with credit, as the composer asks", "people": [
		{"who": "Luis Humanoide", "url": "https://www.youtube.com/channel/UCp7r4PJY4f81hQPAu_ghbjQ", "works": [
			["Dawnbreaker Company", "Star Wars: Special Operations Theme"],
			["Title screen", "Secrets of the Jedi"],
			["Title screen", "Trust Only in the Force"],
			["Ground battles", "Battlefront"],
			["Ground battles", "Troopers March"],
			["Ground battles", "Pursuit and Escape"],
			["Space battles", "The Chase"],
			["Space battles", "Chase Scherzo"],
			["Space battles", "Escape from the Empire"],
			["Space battles", "Millenium Falcon Chase"],
			["Boarding", "Dark Ruins Exploration"],
			["Boarding", "The Ancient Sith Temple"],
			["Battle won", "Space Adventures"],
		]},
	], "note": "The music belongs to Luis Humanoide. Ask before using it anywhere else."},

	{"id": "art", "icon": "paint", "name": "Concept art", "sub": "Their designs, painted on our clones", "people": [
		{"who": "inksans_fan2166", "works": [["9th GICC", "Trooper and ARF"]]},
		{"who": "@SmacksArt", "works": [["Sharpshooter", "Clone sniper"], ["341st", "Clone trooper"]]},
		{"who": "xVelken", "url": "https://www.deviantart.com/xvelken", "works": [["77th Expeditionary Fleet", "Clone drawing for Cpl. Soi and Medic Plasma"]]},
		{"who": "Republic Customs", "url": "https://republiccustomsstore.com", "works": [
			["50th", "50th Saberjowl figures", "https://republiccustomsstore.com/products/50th-saberjowl-2020-style"],
			["91st", "91st Headhunters figures", "https://republiccustomsstore.com/products/91st-headhunters-2020-style"],
		], "note": "From the shop's 2026 Design Invitational. Designers: not known yet."},
		{"who": "Bit Reactor", "works": [["100th", "Clones of Star Wars Zero Company", "https://www.ea.com/games/starwars/zero-company/news/introducing-star-wars-zero-company"]]},
		{"who": "Artist not known yet", "works": [["Cpl. Soi", "Soy fish, claw marks and helmet pattern"]]},
	]},

	{"id": "clones", "icon": "helmet", "name": "Clones and droids", "sub": "Adapted for the game, many repainted", "people": [
		{"who": "AussiWozzi", "works": [
			["Clones", "Unassigned, with Gateway Gaming"],
			["Shoulder clip", "327th Star Corps, with Budds and Linguine"],
			["Comm box and one-aerial comms", "5th Fleet Security"],
			["Droids", "CIS B1 & B2 Battle Droids"],
		]},
		{"who": "Linguine and AussiWozzi", "works": [["Republic blasters and launcher", "CGI Weapons"]]},
		{"who": "Helios", "works": [["What the clones are built on", "TC-13u model base"]]},
		{"who": "Garith and Budds", "works": [["Clones' extra gear"]]},
		{"who": "Stooge / TFA", "works": [["B1 and B2, first version"]]},
		{"who": "Pedro Valim", "works": [["Tactical droid", "ST Series Super Tactical Droid", SKM + "st-series-super-tactical-droid-a138edbf833248ccade9f5c885b437a4", BY4]]},
		{"who": "DimitriDev", "works": [["Commando droid and droid blaster", "Commando Droid BX Series", SKM + "commando-droid-bx-series-a81e788ebf864caa87a678cb49f97744", BY4]]},
		{"who": "Marcus Olsen", "works": [["Droideka", "Droideka", SKM + "droideka-9a1f91e4c4934386820542a7260776d4", BY4]]},
		{"who": "honky", "url": SK + "smartinius", "works": [["Scientist", "Scientist character", SKM + "scientist-character-c08ffddf36ea435e898f6493583aad59", BY4]]},
		{"who": "ztrztr", "url": SK + "ztrztr3", "works": [["Older B1", "Star Wars B-1 droid", "https://skfb.ly/pGxED", BY4]]},
	], "note": "Plain armour is in AussiWozzi's and Gateway Gaming's own paint. The other regiments' paint and the bandolier: our own."},

	{"id": "ships", "icon": "ship", "name": "Ships", "sub": "Simplified for the game", "people": [
		{"who": "Daniel", "url": SK + "DanielAndersson", "works": [
			["Command ship", "Star Wars: Inexpugnable Tactical Command Ship", "https://skfb.ly/or9GH", BY4],
			["Dropship", "Star Wars: Republic Dropship", "https://skfb.ly/o7WrW", BY4],
			["Shuttle", "Star Wars: Ministry-class Shuttle", "https://skfb.ly/o7VNs", BY4],
			["Gun platform, satellites and mines", "Star Wars: Package 1", "https://skfb.ly/6wKrX", BY4],
			["Station", "Star Wars: XQ6 Platform", SKM + "dae270745494469c9f52eedc5f080f0d", BY4],
		]},
		{"who": "A308 Digital", "url": SK + "A308", "works": [
			["V-19", "V-19 Torrent Starfighter", "https://skfb.ly/oDJsy", BY4],
			["Munificent frigate", "Munificent-Class Star Frigate", "https://skfb.ly/oFuBJ", BY4],
			["Vulture droid", "Vulture Droid", "https://skfb.ly/oEWHB", BY4],
		]},
		{"who": "DrEgguin", "url": SK + "DrEgguin", "works": [
			["Lucrehulk", "Lucrehulk-class Battleship (Unfinished/WIP)", "https://skfb.ly/oHM8t", BY4],
			["V-wing", "Republic V-wing Starfighter", "https://skfb.ly/oIEI7", BY4],
		]},
		{"who": "ForkyForklift", "url": SK + "ForkyForklift", "works": [["Venator", "Venator Class Star Destroyer", "https://skfb.ly/6VUKX", BY4]]},
		{"who": "iedalton", "url": SK + "iedalton", "works": [["Mixoo-1", "Star Wars Republic Frigate", "https://skfb.ly/6RNL6", BY4]]},
		{"who": "smithson17", "url": SK + "smithson17", "works": [["LAAT/i", "Star Wars LAAT/i Gunship", "https://skfb.ly/oZKTN", BY4]]},
		{"who": "bennyboi", "url": SK + "bennyboiyt", "works": [["Attack shuttle", "Imperial Nu Class Attack Shuttle", SKM + "imperial-nu-class-attack-shuttle-ada616832fe74f68a1e1a452d0af542c", BY4]]},
		{"who": "Mark Bai", "url": SK + "bcfbox", "works": [["ARC-170", "Star wars ship", "https://skfb.ly/6yxIo", BY4]]},
		{"who": "Silvia Nanni", "url": SK + "aiv", "works": [["Y-wing, published by AIV", "Y-Wing - by Silvia Nanni", "https://skfb.ly/QAUB", BY4]]},
		{"who": "lolqeeeeeeeeee", "url": SK + "lolqeeeeeeeeee", "works": [["Providence carrier's paint", "CW- Providence \"Invisible Hand\" (not available)", "https://skfb.ly/oLAZH", BY4]]},
		{"who": "scarlequin", "url": SK + "scarlequin", "works": [["Tri-fighter", "Trade Federation Droid Tri-Fighter", "https://skfb.ly/6CtNJ", BY4]]},
		{"who": "Dakata_123", "url": SK + "Dakata_123", "works": [["Hyena bomber", "Hyena Bomber", "https://skfb.ly/pJOJH", BY4]]},
		{"who": "nestor_d", "url": SK + "nestor_d", "works": [["Pirate ships", "CR120 Assault Corvette", "https://skfb.ly/oytIG", BY4]]},
		{"who": "Gwyvern", "url": SK + "Gwyvern", "works": [["Cartel gunship", "Rylek's Raiders: Predator class galleon", SKM + "ryleks-raiders-predator-class-galleon-82108cf3ea684fd789d4e579633103f1", BY4]]},
	], "note": "Subjugator, Recusant, droid gunboat, Separatist shuttle, Hutt cruiser, orbital battery, ion cannon and shield generator: our own."},

	{"id": "space", "icon": "planet", "name": "Planets and stations", "sub": "Made smaller and simplified", "people": [
		{"who": "Shady Tex", "url": SK + "ShadyTex4u", "works": [
			["Gas giant over Mustafar and Ylesia", "Realistic Jupiter", SKM + "993ba62a539e4c308e9e3137df454ed6", BY4],
			["Ringed planet over Mygeeto", "Realistic Saturn 8K", SKM + "e7a4eecf7c114d06828a044c1c4f15ae", BY4],
			["Geonosis", "Mars Realistic 12K", SKM + "5ff4fbee7e20495190c3c538a1922bff", BY4],
			["Tatooine", "Venus Realistic 8K", SKM + "2aa7e3beae7841299376808bcf3306b8", BY4],
		]},
		{"who": "Solar System Scope", "url": "https://www.solarsystemscope.com", "works": [
			["Tatooine, Mygeeto's ringed planet, clouds", "Solar Textures", "https://www.solarsystemscope.com/textures/", BY4],
		]},
		{"who": "re1monsen", "url": SK + "re1monsen", "works": [
			["Disc station", "Space Station", SKM + "0da4a24e7edd49159737675ffcc06228", BY4],
			["Ring station", "Space Station 3", SKM + "a7a6ad10261149cab31aa394bfcf8940", BY4],
			["Wheel station", "Space Station 4", SKM + "cf80075368174bf9895f4fd266cf17e3", BY4],
			["Shipyard", "1300 Followers Celebration - Space Station", SKM + "d25d7b7a20b9462791fdacc4972c60a9", BY4],
		]},
		{"who": "ADITYA 3D", "url": SK + "aditya299792", "works": [
			["Planet outside the war room", "Theia Prime D - Habitable Earth-like World", "https://skfb.ly/pPMMW", BY4],
			["Older lava world", "Theia Prime A - Molten lava planet", "https://skfb.ly/pPMrp", BY4],
			["Older ringed world", "Theia Prime C: Custom Sci-Fi Planet system", "https://skfb.ly/pPADJ", BY4],
		]},
		{"who": "SebastianSosnowski", "url": SK + "SebastianSosnowski", "works": [
			["Moon", "Ganymede (moon)", SKM + "7021e376ecb04b89b11fcbe017e48e8c", BY4],
			["Moon", "Callisto (moon)", SKM + "459125fd885f4539ac423b6c3795a297", BY4],
		]},
		{"who": "Ahadun", "works": [["Moon", "IO Moon", SKM + "94b3150692b841c8aa0ca533b403070e", BY4]]},
		{"who": "Cybertron B-127", "url": SK + "robo-reboot", "works": [["Moon", "Europa", SKM + "d9df3835893143818d96625efc167beb", BY4]]},
		{"who": "Akshat", "url": SK + "shooter24994", "works": [["Moon", "Pluto", SKM + "a30ff3a5f4f3477d87fc534e0d1df7e2", BY4]]},
		{"who": "VM-Models", "works": [["Ringed planet over Muunilinst", "Gas Giant", SKM + "aa328c29ddb94b6db32e44a1c2bf6993", BY4]]},
		{"who": "Duael", "works": [["Ryloth", "Planet Beta Hydri : Free Sample", SKM + "8430b71ced264065bcb3d2afb7086470", BY4]]},
		{"who": "Digital3dWorld", "url": SK + "zisisbad", "works": [["Saleucami", "Planet Afroditi", SKM + "64e2d191987d44bfb4ee87b56e6e61f8", BY4]]},
		{"who": "northlogic", "url": SK + "northlogicvfx", "works": [["Mygeeto", "PBR Tundra Planet 3 - 8K Textures", SKM + "8e7ce124be63417aa4f62faf8538bb08", BY4]]},
		{"who": "Inditrion Dradnon", "url": SK + "dradnon", "works": [["Fuel station", "Civil Fuel and Assembly Space Station", SKM + "dd9af80080064de8b16379c329d595cb", BY4]]},
	]},

	{"id": "skies", "icon": "cloud", "name": "Skies", "sub": "Resized and toned down", "people": [
		{"who": "Jungle Jim", "url": SK + "jungle_jim", "works": [
			["Gold and violet cloud", "Alien Space Nebula 1 (Skybox)", SKM + "alien-space-nebula-1-skybox-4a4e7aec37c04320a09ac4c7434b8810", BY4],
			["Teal and violet webs", "Alien Space Nebula 2 (Skybox)", SKM + "alien-space-nebula-2-skybox-a1c688c6e8164fd4ad5a7e56047e8b50", BY4],
			["Red storm clouds", "Nebula skybox 16k", SKM + "nebula-skybox-16k-0d1e380993a842e6a0111f09c5cb6bdc", BY4],
		]},
		{"who": "Aliaksandr.melas", "url": SK + "alexandr.melas", "works": [
			["Violet galaxies", "Space nebula HDRI panorama 360 skydome", SKM + "space-nebula-hdri-panorama-360-skydome-99bbafab741e406593796cc77b357b2a", BY4],
			["Orange and violet stars", "Starry galaxy sky HDRi background photosphere", SKM + "starry-galaxy-sky-hdri-background-photosphere-e85426f6c246446a87c01e3f8357d98d", BY4],
			["Blue haze", "Nebula space HDRi background photosphere", SKM + "nebula-space-hdri-background-photosphere-38e96b59f24345d9a757030eadc92bac", BY4],
		]},
		{"who": "Ulukai", "works": [
			["Older space skies", "Corona and Red eclipse", "https://opengameart.org/content/ulukais-space-skyboxes", SA3],
		], "note": "Red eclipse: based on a photo by Luc Viatour (lucnix.be, CC BY-SA 3.0), changed by Dratz-C. Both made with Spacescape by Alex Peterson."},
		{"who": "hc", "url": "https://hackcraft.de", "works": [["Cutscenes", "Galaxy Skybox", "https://opengameart.org/content/galaxy-skybox", SA3]]},
		{"who": "Pieter \"Spiney\" Verhoeven", "url": "http://www.spiney.me/", "works": [["Older storm sky", "Gloomy Skybox", "https://opengameart.org/content/gloomy-skybox", BY3]]},
		{"who": "Poly Haven", "url": "https://polyhaven.com", "works": [["Battlefield skies", "Ten sky photos", "https://polyhaven.com", CC0]]},
	], "note": "Corona, Red eclipse, Galaxy and Gloomy: joined into panoramas by us, the first three shared under CC BY-SA 3.0."},

	{"id": "land", "icon": "flag", "name": "Battlefields", "sub": "Cut down for the game, some repainted", "people": [
		{"who": "Mehdi Shahsavan", "works": [
			["Landing pad", "Heliport Helipad air base helicopter", SKM + "heliport-helipad-air-base-helicopter-5bc89e02a58b4ebca7404e5e35da2481", BY4],
			["Watchtower", "Watchtower - 11MB", SKM + "watchtower-11mb-3b32a0bd560743c38f27882fa94575c3", BY4],
		]},
		{"who": "honky", "url": SK + "smartinius", "works": [["Buildings, walls and fences", "Star Wars Outlaws Fort Sunfire (Ext) Assets", "https://skfb.ly/pKwr7", BY4]]},
		{"who": "chuckcg", "works": [["Tatooine's houses", "Tattoine Buildings Kitbash", SKM + "tattoine-buildings-kitbash-b5a2140fa2264bac8a4b6de3693272b6", BY4]]},
		{"who": "ARKON MAREK", "works": [["Droid tank", "-Star Wars- AAT", SKM + "star-wars-aat-9ed126f4616a482fabee52b0e0d46e52", BY4]]},
		{"who": "LarsH.", "works": [["38th's tank, repainted", "TX-130 Saber-class Fighter Tank", SKM + "tx-130-saber-class-fighter-tank-a4a9c952131b486797a0545740b89110", BY4]]},
		{"who": "judpro", "works": [["Droid gun turret", "Star Wars - DF.9 Turret Battle of Hoth", "https://skfb.ly/puAH9", BY4]]},
		{"who": "Yudha Mfr", "works": [["Cannons and siege gun", "Railgun Turret", SKM + "railgun-turret-1b079166156d406d87ee710bbc6a0233", BY4]]},
		{"who": "rivetech (Harri Snellman)", "works": [["Relay and generators", "Sci-Fi Shield Generator", SKM + "sci-fi-shield-generator-e69f4eeaf4034cd2aee03b89396d1882", BY4]]},
		{"who": "Just Another Josh", "works": [["Prisoner's cage", "Lazer Cage", SKM + "lazer-cage-b88eed5d744f4e8a8f6a047e0a81478a", BY4]]},
		{"who": "Desant_Art", "works": [["Terminals, doors, cloning tanks", "Sci Fi Science Lab", "https://skfb.ly/pArrF", BY4]]},
		{"who": "Léonard_Doye / Leoskateman", "works": [["Cafe tables and cookers", "Star Wars Genesis - kitchen_assets_kit", "https://skfb.ly/pQLx7", BY4]]},
		{"who": "Lassi Kaukonen", "url": SK + "thesidekick", "works": [["Older snowy cliffs", "Rock terrain with melting snow", "https://skfb.ly/oEBFn", BY4]]},
		{"who": "Quaternius", "url": "https://quaternius.com", "works": [["Sci-fi cover and ship walls", "Modular Sci-Fi MegaKit", "https://quaternius.com", CC0]]},
		{"who": "ThisisBranden", "url": "https://thisisbranden.itch.io", "works": [["Enemy ships' decks", "Spaceship modules, used with permission", "https://thisisbranden.itch.io/spaceship-modules"]]},
		{"who": "ambientCG (Lennart Demes)", "url": "https://ambientcg.com", "works": [["Ground, metal and scuffed paint", "Photo textures", "https://ambientcg.com", CC0]]},
		{"who": "Poly Haven", "url": "https://polyhaven.com", "works": [["Rocks, plants, crates, ground", "Scans and photos", "https://polyhaven.com", CC0]], "names": POLY},
	]},

	{"id": "ship", "icon": "bed", "name": "Aboard the Mixoo-1", "sub": "Cut down, some repainted", "people": [
		{"who": "eemil", "url": SK + "EmilSc", "works": [["Holotable", "ISD Bridge Holotable | Starwars", SKM + "isd-bridge-holotable-starwars-02f07fc213d04accaafc1146af6911b3", BY4]]},
		{"who": "Igor_K.", "url": SK + "Igor_K.", "works": [["Lockers", "Sci-Fi Locker", SKM + "sci-fi-locker-d094c872f8724aa3aba90d04b3bd73cf", BY4]]},
		{"who": "Ragnarrokk", "url": SK + "Ragnarrokk", "works": [["Bunks", "SCI-FI Bed", SKM + "sci-fi-bed-9f94c0a097814596aa3f1f8ecae73fc7", BY4]]},
		{"who": "CobbleGames", "url": SK + "cobblegames", "works": [["Medbay bed", "Hospital Bed", SKM + "hospital-bed-02ab679ff3f24018a8bcaf30b3b2cd47", BY4]]},
		{"who": "monkeypunk.studio", "url": SK + "monkeypunk.studio", "works": [["Operating table", "Sci-fi Operation table", SKM + "sci-fi-operation-table-091fe81b15a9439996dee0ac9f19fed9", BY4]]},
		{"who": "NicolasVB", "url": SK + "NicolasVB", "works": [["Medical cart", "Medical Cart", SKM + "medical-cart-2a0a574f9e374702af8c415fce296f45", BY4]]},
		{"who": "Ethan Cragun", "url": SK + "EDIIIC", "works": [["Curtains and heart monitor", "Bed Curtain and Vital Signs Monitor", SKM + "bed-curtain-and-vital-signs-monitor-295ed50eeaa249e8bbeed7b305d3da71", BY4]]},
		{"who": "Brian Trepanier", "url": SK + "CMBC", "works": [["Scan screen", "VitaCore-X - medical equipment", SKM + "vitacore-x-medical-equipment-137fab1732d04990b896aca769cd39fe", BY4]]},
		{"who": "DonaldCareme", "url": SK + "DonaldCareme", "works": [["Pilot seats, from a design by Branford Meentzen", "SF Chair", SKM + "sf-chair-75900f98ba744dffb02af763189d029b", BY4]]},
		{"who": "19vitali99", "url": SK + "19vitali99", "works": [["Reactor core, from a design by Orest Tsypiashchuk", "Draft Sci-fi Nuclear Reactor", SKM + "draft-sci-fi-nuclear-reactor-f5de4be4ca7948e998e01d9d40d6d28e", BY4]]},
		{"who": "Jacob Smith", "url": SK + "ChampComputings", "works": [["Reactor desk", "Nuclear Reactor Control Panel", SKM + "nuclear-reactor-control-panel-277cb52b569c4e3598b3a948ddd6e75c", BY4]]},
		{"who": "somni", "url": SK + "3d.somni", "works": [["Pipes", "Sci-Fi Machinery: Pipes Modular Asset Pack", SKM + "sci-fi-machinery-pipes-modular-asset-pack-0b8188107ef040149f2f71eb08e9ce16", BY4]]},
		{"who": "aksinia0987", "url": SK + "aksinia0987", "works": [["Generators", "Sci-fi generator", SKM + "sci-fi-generator-32c5436e8e9c459eac7471dce7c3878f", BY4]]},
		{"who": "Michael V", "url": SK + "bossdeff", "works": [["Server cabinets", "Sci-Fi Servers", SKM + "sci-fi-servers-37fd7c8ef38d4e5290cf6597394909c8", BY4]]},
		{"who": "Carson", "url": SK + "drone86c", "works": [["Mess hall tables", "Sci-fi-ish Cafeteria Table", SKM + "sci-fi-ish-cafeteria-table-2b73653b6feb41f88f251251d39f8316", BY4]]},
		{"who": "louis-muir", "url": SK + "louir-muir", "works": [["Drinks machine", "Sci-Fi Vending Machine", SKM + "sci-fi-vending-machine-68037eecca30497b92cd6087ca2e3a43", BY4]]},
		{"who": "Kami Rapacz", "url": SK + "kuroderuta", "works": [["Food trays", "Metal Food Tray", SKM + "metal-food-tray-8981052059c1482786b34240115d5c35", BY4]]},
		{"who": "andreas9343", "url": SK + "andreas9343", "works": [["Cargo crates", "Sci-fi cargo crate", SKM + "sci-fi-cargo-crate-ac36898521304e51a8e305aa602f1f5b", BY4]]},
		{"who": "ul1tka", "url": SK + "ul1tka", "works": [["Ammunition boxes, from a design by pengzhen zhang", "Sci-Fi crate / ammunition box (2)", SKM + "sci-fi-crate-ammunition-box-2-342efe4d70f94d37a4edd66a15c39502", BY4]]},
		{"who": "Ioana Oprisan", "url": SK + "ioanaoprisan", "works": [["Equipment cases", "Star Wars Imperial Crate", SKM + "star-wars-imperial-crate-c148bb00b7ba4c838fb2697aae9c009f", BY4]]},
	]},

	{"id": "sound", "icon": "comm", "name": "Sounds", "sub": "Cut and faded for the game", "people": [
		{"who": "harveyjnz", "works": [
			["Blaster bolt", "Electrical Tape Pull - Fast", "https://freesound.org/s/361645/", BY4],
			["Ships' guns", "Electrical Tape Pull - Slow", "https://freesound.org/s/361643/", BY4],
		]},
		{"who": "humanoide9000", "works": [["Gunship and fighter fly-bys", "Spaceship flyby", "https://freesound.org/s/703913/", BY4]]},
		{"who": "Bird_man", "works": [["Lighter blaster", "Sci Fi Gun Shot", "https://freesound.org/s/317136/", CC0]]},
		{"who": "Snipperbes", "works": [["Big ship going by", "This_is_explosive", "https://freesound.org/s/73538/", CC0]]},
		# (from here: tools of the sound overhaul; one line for each maker)
		{"who": "2887679652", "works": [["Planet's shield falls", "EMP Blast", "https://freesound.org/s/110564/", CC0]]},
		{"who": "alex36917", "works": [["Detonator bouncing", "metal hits concrete", "https://freesound.org/s/521270/", BY4]]},
		{"who": "alexo400", "works": [["Lift doors", "SCI_FI_DOOR", "https://freesound.org/s/543404/", CC0]]},
		{"who": "Arctura", "works": [["Jungle rain", "AMBIENT - Rain on Forest Canopy - Light", "https://freesound.org/s/34073/", BY3]]},
		{"who": "Audionautics", "works": [["Bolt flying past", "Bullet passbys", "https://freesound.org/s/134024/", BY3]]},
		{"who": "Autobot8299", "works": [["Lift", "Hydraulic Door", "https://freesound.org/s/841192/", CC0]]},
		{"who": "azraelecho", "works": [["Shields up", "Sci Fi Shield Noise", "https://freesound.org/s/450185/", BY3]]},
		{"who": "bbrocer", "works": [["Spoon and bowl", "Ceramic Plate Sounds", "https://freesound.org/s/382648/", CC0]]},
		{"who": "BeeProductive", "works": [["Crowd", "Angry crowd", "https://freesound.org/s/395583/", CC0]]},
		{"who": "BeezleFM", "works": [["Riot shield", "Unlock Sound", "https://freesound.org/s/512139/", BY4]]},
		{"who": "Benboncan", "works": [["Gunship engines", "Military Helicopter", "https://freesound.org/s/74242/", BY4]]},
		{"who": "bevibeldesign", "works": [["Stun zap", "electric zap", "https://freesound.org/s/315918/", BY4]]},
		{"who": "blouhond", "works": [["Supply locker", "SFX - various briefcase latch sounds", "https://freesound.org/s/440710/", BY4]]},
		{"who": "bolkmar", "works": [["City far below", "Future City ambience", "https://freesound.org/s/502896/", BY4]]},
		{"who": "brunoboselli", "works": [["Mess hall", "Kitchen Ambience", "https://freesound.org/s/512511/", CC0], ["Stasis pod", "Air (or steam) pressure release", "https://freesound.org/s/457294/", CC0]]},
		{"who": "CapsLok", "works": [["Ship repairs", "Tools Ratchet", "https://freesound.org/s/181634/", CC0]]},
		{"who": "ceberation", "works": [["Landing boots", "Landing on ground", "https://freesound.org/s/235521/", BY3]]},
		{"who": "CGEffex", "works": [["Medkit, medbay", "Sci Fi Beep 01", "https://freesound.org/s/96639/", BY4]]},
		{"who": "CheatinSloth", "works": [["Compound doors, door shuts", "Sci-Fi Mechanical Door", "https://freesound.org/s/739197/", CC0]]},
		{"who": "chemicalcrux", "works": [["Rifle check", "Nerf Sledgefire reload", "https://freesound.org/s/531036/", BY4]]},
		{"who": "CogFireStudios", "works": [["Vibrosword swing", "Hit Swing Sword", "https://freesound.org/s/547038/", CC0]]},
		{"who": "cognito perceptu", "works": [["Thunder close by", "thunder crack", "https://freesound.org/s/347853/", CC0]]},
		{"who": "Corruptinator", "works": [["Ion crackle", "Electric Sparks 1", "https://freesound.org/s/456311/", BY4]]},
		{"who": "crashoverride6", "works": [["Wounded man dragged", "Sand on Paper, Dragged - Long", "https://freesound.org/s/146408/", CC0]]},
		{"who": "danhelbling", "works": [["Reload, charge set", "Gun Handling", "https://freesound.org/s/272394/", CC0]]},
		{"who": "daveincamas", "works": [["Fighters launch", "F-15TakeoffBinaural", "https://freesound.org/s/199272/", BY4]]},
		{"who": "DBlover", "works": [["Blizzard", "Howling Wind Ambience", "https://freesound.org/s/405601/", CC0]]},
		{"who": "DDT197", "works": [["Supply crate, ramp thud", "Metal thud", "https://freesound.org/s/445775/", CC0]]},
		{"who": "dhallcomposer", "works": [["Light wind", "Looping Gentle Wind Ambience on an Open...", "https://freesound.org/s/697217/", CC0]]},
		{"who": "dotY21", "works": [["The chip", "Short glitch 4", "https://freesound.org/s/317486/", CC0]]},
		{"who": "dpren", "works": [["Gunship's guns", "SciFi Gun - Laser Automatic Fast", "https://freesound.org/s/440143/", CC0]]},
		{"who": "draftcraft", "works": [["Hammering", "Hammer hitting an anvil", "https://freesound.org/s/434339/", CC0]]},
		{"who": "DudeAwesome", "works": [["Bacta tank", "Fish Tank Aquarium Water Filter Natural...", "https://freesound.org/s/386023/", BY4]]},
		{"who": "dynamique", "works": [["Your boots", "Quiet footsteps indoors rubber shoes", "https://freesound.org/s/613723/", CC0]]},
		{"who": "dystronaya", "works": [["Shuttle leaves", "spaceship flight", "https://freesound.org/s/324044/", BY4]]},
		{"who": "edwardszakal", "works": [["Fighters' guns", "Space Shooter SFX", "https://freesound.org/s/592752/", BY4]]},
		{"who": "EminYILDIRIM", "works": [["Stun zap", "Magic Lighting Spell Impact & Punch", "https://freesound.org/s/541480/", BY4], ["Bolt hits armour", "Magic Fire Spell Impact & Punch", "https://freesound.org/s/541478/", BY4], ["Bolt hits armour", "Fire Sizzle", "https://freesound.org/s/544634/", BY4]]},
		{"who": "Eneasz", "works": [["Charge set", "magnets clicking together", "https://freesound.org/s/176918/", CC0]]},
		{"who": "ErikH2000", "works": [["B1 steps", "spogey robot walk", "https://freesound.org/s/177938/", BY4], ["B2 steps", "stomps robot walk", "https://freesound.org/s/178345/", BY4]]},
		{"who": "fastson", "works": [["Rifle rack", "Magazine_01", "https://freesound.org/s/399121/", BY3]]},
		{"who": "felix.blume", "works": [["Sandstorm", "Dry grass rustling in the wind", "https://freesound.org/s/146436/", CC0], ["Ash wind", "Wind is blowing and howling in the salt...", "https://freesound.org/s/142335/", CC0]]},
		{"who": "Fission9", "works": [["Far thunder", "Distant Thunder 3", "https://freesound.org/s/581124/", CC0], ["Big ship's engines, gunship starts", "Drone Loop (Fixed)", "https://freesound.org/s/567220/", CC0]]},
		{"who": "florianreichelt", "works": [["Fire", "Fire Auto - car on fire", "https://freesound.org/s/563765/", CC0]]},
		{"who": "frankelmedico", "works": [["Flares", "road flare ignite burns", "https://freesound.org/s/348767/", CC0]]},
		{"who": "FreqMan", "works": [["Sweeping", "broom-sweep", "https://freesound.org/s/20286/", BY4]]},
		{"who": "goose_bumps", "works": [["Door kicked in", "Door kick", "https://freesound.org/s/175679/", BY4]]},
		{"who": "greyfeather", "works": [["Bridge comes down", "building collapse / demolition", "https://freesound.org/s/712918/", CC0]]},
		{"who": "guitarduane", "works": [["Gunship starts", "SDL Jet Engine Spool Up", "https://freesound.org/s/788132/", BY4]]},
		{"who": "Headphaze", "works": [["Fighters passing", "Fighter Jet Aircraft Fly by (synthesised)", "https://freesound.org/s/347795/", CC0]]},
		{"who": "Hybrid_V", "works": [["Shuttle lands", "Starship Landing Sequence", "https://freesound.org/s/381679/", BY4]]},
		{"who": "InspectorJ", "works": [["Rain", "Ambience, Rain, Heavy, C", "https://freesound.org/s/321171/", BY4], ["Thunder close by", "Thunder, Very Close, No Rain, C", "https://freesound.org/s/321654/", BY4], ["Shuttle ride", "Ambience, Airbus Plane, Interior, Loop, A", "https://freesound.org/s/321169/", BY4]]},
		{"who": "jaredi", "works": [["Crew's boots", "Footsteps_Metal", "https://freesound.org/s/215308/", BY3]]},
		{"who": "JarredGibb", "works": [["Droideka unfolding", "Transformer 1", "https://freesound.org/s/217616/", CC0]]},
		{"who": "jasonLON", "works": [["Consoles", "Digital Data Beeps", "https://freesound.org/s/125400/", CC0]]},
		{"who": "jjhouse4", "works": [["Clone falls", "Dropping Body on Hard Ground", "https://freesound.org/s/203039/", BY4]]},
		{"who": "jobro", "works": [["Torpedo", "Torpedo launch", "https://freesound.org/s/35531/", BY3]]},
		{"who": "Johnnyfarmer", "works": [["Torpedo hit, hull hit, ship shaking", "Metal Boom", "https://freesound.org/s/209772/", CC0]]},
		{"who": "jorickhoofd", "works": [["Lamp shot out", "Exploding lightbulb 1", "https://freesound.org/s/179265/", BY4]]},
		{"who": "joshuaH628", "works": [["Clones' boots", "Soldier running", "https://freesound.org/s/618542/", BY3]]},
		{"who": "juskiddink", "works": [["Orbital strike", "Nearby explosion with debris", "https://freesound.org/s/108641/", BY4], ["Green light", "Cinematic boom", "https://freesound.org/s/130890/", BY4]]},
		{"who": "kantouth", "works": [["Flak", "Flak_Exp", "https://freesound.org/s/104398/", BY4]]},
		{"who": "kev_durr", "works": [["Shield breaks", "Electric Sparks", "https://freesound.org/s/396470/", CC0]]},
		{"who": "Kinoton", "works": [["Slicing, slicing done, cockpit screens", "Computer Beeps and Signals", "https://freesound.org/s/351257/", CC0], ["War room", "Room Tone, Sci Fi, Large Hall", "https://freesound.org/s/353159/", CC0]]},
		{"who": "klangfabrik", "works": [["Sniper rifle", "Laser Cannon 03", "https://freesound.org/s/232936/", CC0]]},
		{"who": "klankbeeld", "works": [["Quiet night", "night farmfields 958PM 210811_0307", "https://freesound.org/s/625115/", BY4]]},
		{"who": "Kostrava", "works": [["Far battle", "distant explosions", "https://freesound.org/s/320788/", CC0]]},
		{"who": "kwago", "works": [["Dark fog", "Creepy Ambience", "https://freesound.org/s/575568/", CC0]]},
		{"who": "lewis100011", "works": [["Out of hyperspace", "Interior Spaceship Ambience", "https://freesound.org/s/241264/", BY3]]},
		{"who": "martinimeniscus", "works": [["Rattling bay", "Truck Rattle FF657", "https://freesound.org/s/199455/", CC0]]},
		{"who": "MattJ99", "works": [["Boiling pot", "bubbling01", "https://freesound.org/s/66786/", BY3]]},
		{"who": "michael_grinnell", "works": [["Bolt hits a droid", "Electric zap", "https://freesound.org/s/512471/", CC0]]},
		{"who": "Mixedupmoviestuff", "works": [["Vibrosword cut", "Knife Stab", "https://freesound.org/s/179222/", CC0]]},
		{"who": "Moulaythami", "works": [["Mess hall", "Ventilation Ambience, A", "https://freesound.org/s/541684/", BY4]]},
		{"who": "Mozfoo", "works": [["Low alarm", "Emergency Alarm", "https://freesound.org/s/699248/", CC0]]},
		{"who": "mrickey13", "works": [["Helmet on", "Item Equip", "https://freesound.org/s/518850/", CC0]]},
		{"who": "newlocknew", "works": [["Tank cannon, fighters' guns", "Plasma cannon shot_1-1(3lrs,mltprcssng)", "https://freesound.org/s/565450/", BY4]]},
		{"who": "nick121087", "works": [["Corridor", "Spaceship Ambience", "https://freesound.org/s/234316/", CC0]]},
		{"who": "nooly", "works": [["Ramp", "Large hydraulic door", "https://freesound.org/s/331357/", BY3]]},
		{"who": "OGsoundFX", "works": [["Fighters' guns", "Guns & Explosions Album - Autocannon -...", "https://freesound.org/s/423108/", BY4]]},
		{"who": "orb1t", "works": [["Heavy rain", "rain sound loop no thunder", "https://freesound.org/s/723703/", CC0]]},
		{"who": "original_sound", "works": [["Charge counting down", "Timer", "https://freesound.org/s/493570/", BY3], ["Ship's shield breaks", "Impact", "https://freesound.org/s/376816/", BY3]]},
		{"who": "OwlStorm", "works": [["A drink", "Gulp (1)", "https://freesound.org/s/151234/", CC0]]},
		{"who": "peridactyloptrix", "works": [["Hover tank", "Hover engine 2", "https://freesound.org/s/213528/", CC0]]},
		{"who": "pfranzen", "works": [["Smoke and bacta grenades", "Dropping a smoke bomb on the ground", "https://freesound.org/s/583262/", BY4]]},
		{"who": "phantastonia", "works": [["Torpedo hit", "spaceship explosion9", "https://freesound.org/s/270616/", BY4]]},
		{"who": "ProfMegavolt", "works": [["Shuttle starts", "Hyperdrive Sound Effect 1", "https://freesound.org/s/273357/", CC0]]},
		{"who": "qubodup", "works": [["Water", "Big Water Splash", "https://freesound.org/s/442773/", CC0], ["Turret turning", "Tank or Tower Turret Moving and Turning", "https://freesound.org/s/171657/", CC0], ["Dying ship", "Sci-Fi Generator Shutdown", "https://freesound.org/s/172406/", BY4]]},
		{"who": "randbsoundbites", "works": [["Tow cable", "Grappling hook/gun extending & retracting", "https://freesound.org/s/792318/", CC0]]},
		{"who": "rhapsodize", "works": [["Into hyperspace", "Cinematic_Boom_Rhapsodize", "https://freesound.org/s/255111/", CC0]]},
		{"who": "rhodesmas", "works": [["Quiet of space", "Deep Space Vibrations Ambience Loop", "https://freesound.org/s/321723/", BY4]]},
		{"who": "ryanconway", "works": [["Detonator armed", "Grenade Throw", "https://freesound.org/s/161622/", BY4]]},
		{"who": "RyanKingArt", "works": [["Street in the rain", "Raining In the City Ambience", "https://freesound.org/s/607228/", CC0], ["Door opens", "Sci-Fi Doors-Airlock Sound Effect", "https://freesound.org/s/607265/", CC0]]},
		{"who": "SamsterBirdies", "works": [["Fighters' guns", "Auto Cannon 1", "https://freesound.org/s/581600/", CC0], ["Warship blows up", "Astronomical Explosion", "https://freesound.org/s/760509/", CC0], ["Shuttle starts", "Jet engine startup", "https://freesound.org/s/491407/", CC0]]},
		{"who": "Samulis", "works": [["Wounded man dragged", "Plate Armor- Rustle 5", "https://freesound.org/s/209404/", BY4]]},
		{"who": "sgossner", "works": [["Riot shield", "leather rustle 3", "https://freesound.org/s/209397/", BY4]]},
		{"who": "SilverIllusionist", "works": [["Shield breaks", "Energy Pulse 2", "https://freesound.org/s/673555/", BY4], ["Ion cannon", "Energy Burst", "https://freesound.org/s/668645/", BY4], ["Reactor room", "Warp Core 1", "https://freesound.org/s/669566/", BY4]]},
		{"who": "smcameron", "works": [["Rocket launcher, escape pods", "missile_launch_2", "https://freesound.org/s/51468/", BY4]]},
		{"who": "SnowblindSoundDepot", "works": [["Crates", "Loud Thud", "https://freesound.org/s/464896/", CC0]]},
		{"who": "SolarPhasing", "works": [["Hangar", "Industrial Noises Ambient Sound 1", "https://freesound.org/s/427504/", BY4]]},
		{"who": "SoshJam", "works": [["Memories", "Long Flashback Transition", "https://freesound.org/s/582412/", CC0]]},
		{"who": "SpaceJoe", "works": [["Green light, cockpit switches", "Switch - 1", "https://freesound.org/s/484066/", CC0]]},
		{"who": "SquirmTheVerm", "works": [["Droideka rolling", "Rolling Ball Loop", "https://freesound.org/s/260778/", CC0]]},
		{"who": "Srehpog", "works": [["Cover smashed", "heavy_crate_smash", "https://freesound.org/s/31625/", BY3]]},
		{"who": "steaq", "works": [["Ship's shield hit", "Sci Fi Shield Hit (WAV)", "https://freesound.org/s/465540/", BY4]]},
		{"who": "Stereo Surgeon", "works": [["Bolt hits a droid", "Metal Sheet Hit", "https://freesound.org/s/262516/", CC0]]},
		{"who": "steshystesh", "works": [["Into hyperspace, fighters launch", "Spaceship whoosh 2", "https://freesound.org/s/336741/", BY4]]},
		{"who": "synthy95", "works": [["Pistols, B2 wrist guns, droideka guns, fighters' guns", "Plasma Rifle Gun Shots - Various", "https://freesound.org/s/331240/", CC0]]},
		{"who": "Taylor_Pro_Sounds", "works": [["Power down, power up", "Machine Start Up:Power Down", "https://freesound.org/s/210333/", CC0]]},
		{"who": "TheDonkey", "works": [["Out of hyperspace", "Ship into hyperspace", "https://freesound.org/s/322882/", CC0]]},
		{"who": "TheGeekRanger", "works": [["Gun turrets", "Laser Gun Shot", "https://freesound.org/s/273497/", BY4]]},
		{"who": "Tim_Verberne", "works": [["Cockpit", "Spaceship Cockpit Ambience 03", "https://freesound.org/s/487414/", CC0]]},
		{"who": "unfa", "works": [["Stun round", "unfa's Laser Weapon Sounds", "https://freesound.org/s/187119/", CC0], ["Bolt hits a droid, bolt hits the ground", "Projectile Hit", "https://freesound.org/s/193429/", CC0], ["Shield hit", "Landing Forcefield", "https://freesound.org/s/584173/", CC0], ["Detonator blast", "Grenade Explosion SFX", "https://freesound.org/s/609587/", CC0], ["Tank blows up", "Tank Explosion", "https://freesound.org/s/231765/", CC0], ["Far explosion", "Big Far Explosion", "https://freesound.org/s/156500/", CC0], ["Generator hum, holotable hum", "PADsynth Forcefield Loop 03", "https://freesound.org/s/242108/", CC0], ["Ship lost", "Braam", "https://freesound.org/s/647712/", CC0], ["Welding", "MIG Welding", "https://freesound.org/s/264827/", CC0]]},
		{"who": "viznoman", "works": [["Shuttle starts", "Spaceship starup and shutdown", "https://freesound.org/s/267308/", BY3]]},
		{"who": "Vortex4", "works": [["Medbay", "Kaiju Lab Interior Ambience #1", "https://freesound.org/s/191852/", CC0]]},
		{"who": "waxsocks", "works": [["Fighters' guns", "Heavy Laser Cannon", "https://freesound.org/s/500546/", CC0]]},
		{"who": "Werra", "works": [["Fighter blows up", "Bang/Explosion Metallic", "https://freesound.org/s/244394/", CC0]]},
		{"who": "wubitog", "works": [["Escape pods, helmet on", "Steam/hiss", "https://freesound.org/s/234782/", CC0]]},
		{"who": "xkeril", "works": [["Vibrosword blocked", "Sword hit (low metal)", "https://freesound.org/s/815763/", CC0], ["Clothes and armour", "Clothes movements (walking foley)", "https://freesound.org/s/788342/", CC0]]},
		{"who": "YleArkisto", "works": [["Bolt hits the ground", "Sähköisiä räsähdyksiä", "https://freesound.org/s/367700/", BY4]]},
		{"who": "Zagge28", "works": [["Shell coming in", "Incoming mortar 4", "https://freesound.org/s/241837/", CC0]]},
		{"who": "zerolagtime", "works": [["Medkit, medbay", "Hiss/Spray Burst", "https://freesound.org/s/231550/", BY4]]},
		# (to here)
		{"who": "Neil Thapen", "url": "https://dood.al/pinktrombone", "works": [["Clones' and droids' hums and grunts", "Pink Trombone", "https://dood.al/pinktrombone", MIT]]},
	], "note": "Every other sound: made for this game from scratch."},

	{"id": "moves", "icon": "person", "name": "Animations", "sub": "Fitted to our clones and droids", "people": [
		{"who": "Mixamo (Adobe)", "url": "https://www.mixamo.com", "works": [["Standing, rifles, gestures, wounds, melee"]]},
		{"who": "Mesh2Motion", "url": "https://mesh2motion.org", "works": [["Reloads, hits, crawling, ship life", "Mesh2Motion", "https://github.com/Mesh2Motion/mesh2motion-app", CC0]]},
		{"who": "Carnegie Mellon University", "url": "http://mocap.cs.cmu.edu", "works": [["Real people's movements", "Graphics Lab Motion Capture Database", "http://mocap.cs.cmu.edu"], ["File conversion", "Bruce Hahne"]],
			"note": "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."},
	]},

	{"id": "screens", "icon": "pen", "name": "Fonts and effects", "sub": "Letters, flashes and the mouse pointer", "people": [
		{"who": "The Saira Project Authors (Omnibus-Type)", "works": [["Menus and text", "Saira Condensed", "https://fonts.google.com/specimen/Saira+Condensed", OFL]]},
		{"who": "Carrois Type Design, Ralph du Carrois", "works": [["War room console", "Share Tech Mono", "https://fonts.google.com/specimen/Share+Tech+Mono", OFL]]},
		{"who": "The Oswald Project Authors", "works": [["Older menu font", "Oswald", "https://github.com/googlefonts/OswaldFont", OFL]]},
		{"who": "Kenney", "url": "https://kenney.nl", "works": [
			["Muzzle flashes, smoke, sparks", "Particle Pack", "https://kenney.nl/assets/particle-pack", CC0],
			["Mouse pointer", "UI Pack: Sci-fi", "https://kenney.nl/assets/ui-pack-sci-fi", CC0],
		]},
	]},
]

## Everybody at Poly Haven whose scans and photos are in the game.
const POLY := [
	"Amal Kumar", "Brian Speight", "Charlotte Baglioni", "colormass", "Dario Barresi", "Derek Wight",
	"Dimitrios Savva", "eye-candy.xyz", "Georgii Gorbunov", "Greg Zaal", "Jack Mavar", "James Ray Cock",
	"Jarod Guest", "Jenelle van Heerden", "John Hutcheson", "Jorge Camacho", "Jule Bielitz", "Kless Gyzen",
	"Kuutti Siitonen", "Mateusz Sadek", "Maximilian Schuster", "Monsta3D", "Mutanzom3D", "PeterM",
	"Prabhjinder Singh", "Rico Cilliers", "Rob Tuytel", "Savva Zakharov", "Sergej Majboroda",
	"Serhii Khromov", "Timothy3D", "Ulan Cabanilla",
]

## What the letters mean, in a few words (the Licences page).
const MEANS := {
	BY4: "Free to use, name the maker",
	BY3: "Free to use, name the maker",
	SA3: "Name the maker, same licence for changes",
	CC0: "Free for anything, no credit needed",
	OFL: "Free fonts, keep the licence text",
	MIT: "Free code, keep the licence text",
}
