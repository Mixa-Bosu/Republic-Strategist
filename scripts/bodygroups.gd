class_name Bodygroups
extends RefCounted
## Garry's Mod style bodygroups (Casper, Dec 17-18). The only clone models in
## the game are the unassigned regiment's; every regiment is our own paint on
## them (Casper, Dec 23). Every kit is one FBX that holds all its attachments as separate meshes; we
## show the ones a clone has picked and hide the rest.
## A clone's own choices live in trooper["body"] (only the keys he changed) and
## are saved with the campaign. Everything else comes from his class and rank,
## so a promotion shows up on his armour straight away.

## The kits (Casper's unassigned regiment, Dec 18). "file" = assets/models/<file>.fbx.
## "std" = wears the standard Phase II helmet, so helmet add-ons (comms, visor,
## rangefinder) fit it. "pick" = false keeps it out of the Armoury's list.
const KITS := {
	"trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true},
	"arc": {"label": "ARC", "file": "clone_unassigned_arc", "std": true},
	"arf": {"label": "ARF", "file": "clone_unassigned_arf"},
	"barc": {"label": "BARC", "file": "clone_unassigned_barc"},
	"engineer": {"label": "Engineer", "file": "clone_unassigned_engineer"},
	"heavy": {"label": "Heavy", "file": "clone_unassigned_heavy"},
	"para": {"label": "Paratrooper", "file": "clone_unassigned_para"},
	"pilot": {"label": "Pilot", "file": "clone_unassigned_pilot"},
	"specops": {"label": "Spec Ops", "file": "clone_unassigned_specops"},
	# A Republic commando's own armour (Casper's model of Dec 19), unpainted:
	# another suit altogether, so no regiment has a version of it and nothing
	# off the clones' armour goes on it but the backpack it came with.
	"commando": {"label": "Commando", "file": "commando_unassigned"},
	# The 77th Expeditionary Fleet (our own paint, Dec 19-20): the story cast's
	# regiment since Casper's recast (Dec 20). No models of its own: the
	# unassigned files in the 77th's textures ("77_" names); the other classes
	# come from REGS as fill-ins.
	"77_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "77"},
	# The 496th Special Environment Battalion (our own paint, Dec 19), in the
	# lockers once you've met them on Mygeeto. Like the 77th it is our sheets
	# on the unassigned files; the other classes come from REGS as fill-ins.
	"496_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "496"},
	# Soi's old squad (Casper, Dec 22). "tex" = the kit's own sheets, "like" =
	# the unassigned model it is painted on. These kits come bare: what a man
	# carries is in his "body", not from his class or rank.
	"496_brothers": {"label": "Soi's old squad", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "496_", "like": "trooper"},
	# The 38th Armoured Division (our own paint, Dec 19), in the lockers once
	# you've fought beside them on Christophsis. Its tank crew are painted one
	# by one: "marks" in a man's body is his own sheets ("38_hatch_...").
	"38_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "38"},
	"38_crew": {"label": "Tank crew", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "38_", "like": "trooper"},
	# The other three regiments you fight beside (v0.94), all our own paint
	# from Dec 19-20, each with men painted one by one. The 91st Headhunters
	# (Saleucami), the 100th Clone Company (Umbara) and the 50th Saberjowl
	# (Utapau).
	"91_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "91"},
	"91_man": {"label": "His own", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "91_", "like": "trooper"},
	"91_rider": {"label": "BARC, his own", "file": "clone_unassigned_barc", "std": true, "pick": false, "tex": "91_", "like": "barc"},
	"91_ace": {"label": "ARC, his own", "file": "clone_unassigned_arc", "std": true, "pick": false, "tex": "91_", "like": "arc"},
	"100_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "100"},
	"100_man": {"label": "His own", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "100_", "like": "trooper"},
	"50_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "50"},
	"50_man": {"label": "His own", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "50_", "like": "trooper"},
	# The 9th GICC skin, a secret of the ship's (Finds): the General Infantry
	# Combat Corps, our paint after inksans_fan2166's concept art. A trooper
	# and an ARF, no more (Casper, Dec 23).
	"9_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "9"},
	# Two more of them, after @SmacksArt's drawings (Casper: "lets just add
	# those as easter eggs too"): a sharpshooter, for the sniper class, and a
	# trooper of the 341st.
	"sharp_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "sharp"},
	"341_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "341"},
	# And one of our own design, the first to wear our radio backpack with the
	# respirator tubes (Casper, Dec 24: "make him a rare find and just rename
	# him to the 83rd Contagion Company skin").
	"contagion_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "contagion"},
	# The 83rd Chemical Warfare Regiment (Casper's own, Dec 24), charcoal and
	# acid green, all with the radio backpack and its tubes. Miasma Company's
	# men are painted one by one.
	"83_trooper": {"label": "Trooper", "file": "clone_unassigned_officer", "std": true, "reg": "83"},
	"83_man": {"label": "His own", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "83_", "like": "trooper"},
	"83_ace": {"label": "ARC, his own", "file": "clone_unassigned_arc", "std": true, "pick": false, "tex": "83_", "like": "arc"},
	# The Coruscant Guard you were one of: red, and only in your memories
	# (Casper, Dec 22: "use a red coruscant guard that we make").
	"cg_man": {"label": "Coruscant Guard", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "cg_", "like": "trooper"},
	# Republic High Command in our own paint (Casper, Dec 22), a dress
	# uniform in three colours: the Army's crimson on the ARC model, the
	# Navy's blue, and the black and gold you wore before you were captured.
	"hc_army": {"label": "High Command (Army)", "file": "clone_unassigned_arc", "std": true, "pick": false, "tex": "hcarmy_", "like": "arc"},
	"hc_navy": {"label": "High Command (Navy)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "hcnavy_", "like": "trooper"},
	"hc_you": {"label": "High Command (you)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "hcyou_", "like": "trooper"},
}

## The kit each class wears unless the player picks another (Casper can change these).
const CLASS_KIT := {
	"arc": "arc", "arf": "arf", "barc": "barc", "pilot": "pilot", "commando": "commando",
	"ordnance": "engineer",
	# (Classes.look: men from before riot control and recon went into others)
	"heavy": "heavy", "riot": "heavy", "recon": "arf",   # Casper: recon wears the ARF
}

## Regiments with their own kits (v0.36). "name" is what every screen calls it,
## in full (Casper, Dec 23: "make sure their full regiment names are
## displayed"), "said" what a man calls it out loud (Regiments.title, said).
## "tex" is the regiment's own texture prefixes after its paint.
## Casper's standing rule (Dec 18): every regiment gets every class. Where a
## regiment has no model for a class, kits() makes one from the unassigned
## model with the regiment's textures on it: its armour sheet always (every
## class shares the trooper's armour UVs), and its helmet paint baked across
## onto that helmet where we've made one ("<prefix><helmet material>.jpg",
## e.g. 77_spec_helmet.jpg); otherwise the unassigned helmet. A new
## regiment only needs a line here and its kits/textures.
## "bare": no backpack unless he's a medic (Casper's call, regiment by
## regiment). "officer": what a 2nd Lt and up wears.
## "strict": nothing from his rank but what stands here and the pauldron, the
## way Casper approved each model; "pack": the trooper and engineer models
## carry one; "commander": what a commander wears on top.
## "only": the borrowed models it comes in (left out: all of FILL_KITS); every
## other class wears the 77th's. "painted": worn as it was painted, whatever
## his rank and class (base kit -> its parts). "find": a secret aboard the ship
## (Finds), not a regiment you meet. "class": the classes any one of which
## opens its trooper (Handbooks), for a skin that is one class's. "backs": what
## they carry on their backs instead of the model's list (a pack picked for his
## other armour stays with that). "poncho": they have the poncho (PonchoCloth).
const REGS := {
	"77": {"name": "77th Expeditionary Fleet", "said": "77th", "tex": ["77_", "unassigned_"]},
	"496": {"name": "496th Special Environment Battalion", "said": "496th", "tex": ["496_", "unassigned_"]},
	"38": {"name": "38th Armoured Division", "said": "38th", "tex": ["38_", "unassigned_"], "bare": true, "officer": ["kama", "straps", "cross"]},
	"91": {"name": "91st Headhunters Company", "said": "91st", "tex": ["91_", "unassigned_"], "bare": true, "strict": true, "pack": true, "officer": ["kama", "visor"]},
	"100": {"name": "100th Clone Company", "said": "100th", "tex": ["100_", "unassigned_"], "bare": true, "strict": true, "officer": ["kama", "straps", "cross"],
		"commander": {"range": "up", "plate": true}},
	"50": {"name": "50th Saberjowl Regiment", "said": "50th", "tex": ["50_", "unassigned_"], "bare": true, "strict": true, "pack": true, "officer": ["kama"],
		"commander": {"visor": true, "comms": true, "pads": true}},
	"83": {"name": "83rd Chemical Warfare Regiment", "said": "83rd", "tex": ["83_", "unassigned_"], "backs": ["none", "pack", "radio", "rocket"], "poncho": true},
	"9": {"name": "9th General Infantry Combat Corps", "said": "9th GICC", "tex": ["9_", "unassigned_"], "only": ["arf"], "painted": {"arf": {"antenna": true}}, "find": "9th"},
	"sharp": {"name": "Sharpshooter", "said": "Sharpshooter", "tex": ["sharp_", "unassigned_"], "only": [], "painted": {"trooper": {"binos": "down", "antenna": true}},
		"class": ["sniper"], "find": "sharp"},
	"341": {"name": "341st Motorised Vehicle Battalion", "said": "341st", "tex": ["341_", "unassigned_"], "only": [], "painted": {}, "find": "341st"},
	"contagion": {"name": "83rd Contagion Company", "said": "Contagion Company", "tex": ["contagion_", "unassigned_"], "only": [], "painted": {"trooper": {"back": "radio"}},
		"backs": ["none", "radio", "rocket"], "find": "contagion"},
}
## Unassigned kits every regiment gets, borrowed when it has no model of its own.
const FILL_KITS := ["arc", "arf", "barc", "pilot", "engineer", "heavy", "para", "specops"]
static var _kits := {}

## Which parts each kit has. Bool parts are on/off; the rest list their choices.
## The bandolier ("straps"), the strap across the chest ("cross"), the comm
## box ("gear"), the shoulder clip, the comms with one aerial ("comms2") and
## the rocket launcher are in no model's file: add_parts puts them on. Not
## under an ARC's chest plate. (The radio backpack is another of those, and
## only for who has it in REGS "backs": its tubes fit the trooper's helmet.)
const KIT_PARTS := {
	"trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody", "rocket"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "comms2": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"arc": {"binos": 1, "back": ["none", "pack", "jet", "cody", "arc"], "shoulder": ["none", "arc"], "kama": 1, "range": 1,
		"comms": 1, "comms2": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "chest": 1},
	"arf": {"back": ["none", "pack", "jet"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1, "antenna": 1,
		"holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1, "kilt": 1, "pouch": 1},
	"barc": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"engineer": {"back": ["none", "pack", "jet", "cody", "rocket"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"heavy": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"para": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"pilot": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1, "cross": 1, "clip": 1, "gear": 1},
	"specops": {"binos": 1, "back": ["none", "pack"], "straps": 1, "cross": 1},
	"commando": {"back": ["none", "pack"]},
}

## Armoury labels for the parts.
const LABELS := {
	"binos": "Binoculars", "back": "Back", "shoulder": "Pauldron", "kama": "Kama", "range": "Rangefinder",
	"comms": "Comms", "visor": "Sun visor", "pads": "Helmet pads", "plate": "Rank plate", "antenna": "Arm antenna",
	"holster": "Holsters", "straps": "Bandolier", "cross": "Chest strap", "chest": "Chest plate", "kilt": "Neck cloth", "pouch": "Ammo pouch",
	"clip": "Shoulder clip", "gear": "Comm box", "comms2": "Comms, one aerial", "poncho": "Poncho",
}
const VALUE_LABELS := {
	"none": "None", "pack": "Pack", "jet": "Jetpack", "cody": "Jump pack", "arc": "ARC", "rocket": "RPS-6", "radio": "Radio pack",
	"pauldron": "Pauldron", "down": "Down", "up": "Up",
}

## Every key a look can have, with the plain trooper's value. "cloth": whose
## poncho it is (LCpl Moth's is his own: PonchoCloth.paint).
const DEFAULT := {"armour": "trooper", "helmet": true, "binos": "none", "back": "none", "shoulder": "none",
	"kama": false, "range": "none", "comms": false, "visor": false, "pads": false, "plate": false,
	"antenna": false, "holster": false, "straps": false, "cross": false, "chest": false, "kilt": false, "pouch": false,
	"clip": false, "gear": false, "comms2": false, "poncho": false, "cloth": "", "marks": "none", "hair": "hair", "face": "", "gun": ""}

## Rank markings (Casper's regiment textures, Dec 18): the same colours as the
## tracker's ranks. Texture prefix "unassigned_<value>_" (armor, helmet, pilot).
const MARKS := [["none", "Plain"], ["sgt", "Green (Sgt.)"], ["lt", "Blue (Lt.)"], ["cpt", "Red (Capt.)"], ["com", "Yellow (Cmdr.)"]]
## The 77th's (Dec 20): prefix "77_<value>_", then the 77th's own gold and
## blue-grey ("77_"). Each story clone also has his own paint, named after
## him ("77_minks_helmet.jpg" ...): Cast "paint".
const PAINTS_77 := [["none", "Gold and blue-grey"], ["medic", "Medic"], ["arc", "ARC helmet"]]
## The 496th's: prefix "496_<value>_", then the 496th's own light grey ("496_").
## Novastone Company is the 496th's climbers, charcoal: its ARF, BARC and
## heavy troopers are all Novastone's (Casper's list, Dec 19).
const PAINTS_496 := [["none", "Grey"], ["arc", "ARC helmet"], ["nova", "Novastone Company"]]
## The 38th's: prefix "38_<value>_", then the 38th's own tan and black ("38_").
const PAINTS_38 := [["none", "Tan"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 91st's: prefix "91_<value>_", then dark red and grey. Recon and Veteran
## are the two extra troopers Casper asked for (Dec 19).
const PAINTS_91 := [["none", "Red"], ["vet", "Veteran"], ["recon", "Recon"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "BARC commander"]]
## The 100th's: black on white.
const PAINTS_100 := [["none", "Black"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 50th's: olive and brown, a sabre-toothed skull on the shoulder.
const PAINTS_50 := [["none", "Olive"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 9th's: one paint.
const PAINTS_9 := [["none", "Regular"]]
const PAINTS_SHARP := [["none", "Regular"]]
const PAINTS_341 := [["none", "Regular"]]
const PAINTS_CONTAGION := [["none", "Regular"]]
## The 83rd's: charcoal, green knees on an officer. An ARC officer's sheets lie
## over the ARC's and the officer's.
const PAINTS_83 := [["none", "Charcoal"], ["medic", "Medic"], ["off", "Officer"], ["arc", "ARC helmet"], ["arcoff", "ARC officer"]]
const PAINT_83_BASE := {"arcoff": ["83_off_", "83_arc_"], "hex": ["83_arc_"]}
## Our own regiments' lists. Paint from any other list doesn't fit them.
const OUR_PAINTS := {"77": PAINTS_77, "496": PAINTS_496, "38": PAINTS_38, "91": PAINTS_91, "100": PAINTS_100, "50": PAINTS_50, "9": PAINTS_9,
	"sharp": PAINTS_SHARP, "341": PAINTS_341, "contagion": PAINTS_CONTAGION, "83": PAINTS_83}
## A personal paint that only covers part of the kit borrows the rest from
## these (Cider wears the medic's armour under his own helmet).
const PAINT_77_BASE := {"cider": ["77_medic_"], "mpoff": ["77_mp_"]}
## The Military Police's (Casper, Dec 22): the Coruscant Guard's pattern in
## the 77th's blue-grey with the Guard's red where the gold was (his pick of
## three), and an MP badge in the middle of the right shoulder. Open once your first memory is back (Memories), on the 77th's
## standard armour. The 77th's MPs change into it by themselves; anyone else
## may pick it. An officer's belt is blue-grey.
const POLICE_77 := [["mp", "Military Police"], ["mpoff", "MP officer"]]
## Casper (Dec 21): "lets make those guys regular troops and they paint it
## when the supplies come in to remember the 77th". Vale's V's, Chime's
## stripe and Cider's visor frame wait for the supply shuttle on Anaxes
## (painted()); until then each wears this regular 77th paint instead.
const MEMORIAL_77 := {"vale": "none", "chime": "none", "cider": "medic"}

## Haircuts: mesh name (without "_smd") -> label. Only seen with the helmet off.
const HAIR := [
	["hair", "Regulation"], ["hair2_reference", "Short"], ["hair3_reference", "Crop"],
	["hair4_reference", "Swept"], ["hair5_reference", "Thick"], ["hair6_reference", "Fringe"],
	["hair7_reference", "Strip"], ["hair_gree", "Topknot"], ["hair_slick", "Slick"],
	["hair_spike", "Spikes"], ["clone_hair_irok", "Mohawk"], ["hair_tail", "Tail"],
	["hair_long2", "Long"], ["clone_hair_elvis", "Quiff"], ["clone_hair_party", "Party"], ["", "Bald"],
]
## Facial hair.
const FACE := [
	["", "None"], ["fhair1_reference", "Stubble"], ["fhair2_reference", "Stubble 2"],
	["fhair3_reference", "Chin strip"], ["fhair_stache", "Moustache"], ["fhair_goatee", "Goatee"],
	["fhair_beard", "Beard"],
]

## Kit helmets: any of these meshes is "the helmet".
const HELMETS := ["helmet", "arfhelmet", "barc_helmet", "bacara_helmet", "helmet_engineer", "helmet_para",
	"pilot_helmet", "helmet_spec", "rc_unmarked_body2_model0"]
## Mesh -> [key, value that shows it]. Meshes marked "*" also need the helmet on.
const MESHES := {
	"helmet_binos_down": ["binos", "down", "*"], "helmet_binos_up": ["binos", "up", "*"],
	"helmet_comms": ["comms", true, "*"], "helmet_pads": ["pads", true, "*"], "helmet_sunvisor": ["visor", true, "*"],
	"rangefinder": ["range", "up", "*"], "rangefinder_down": ["range", "down", "*"],
	"backpack": ["back", "pack"], "jetpack": ["back", "jet"], "cody_jetpack": ["back", "cody"], "arc_backpack": ["back", "arc"],
	"rc_unmarked_body1_model0": ["back", "pack"],
	"pauldron": ["shoulder", "pauldron"], "arc_pauldron": ["shoulder", "arc"],
	"kama": ["kama", true], "clone_kama_gear": ["kama", true],
	"commander_rankplate": ["plate", true], "arm_antenna_right": ["antenna", true],
	"holsters": ["holster", true], "single_holster": ["holster", true],
	"holster_open_l": ["holster", true], "holster_open_r": ["holster", true], "holster_pistol_l": ["holster", true], "holster_pistol_r": ["holster", true],
	"chest_strap": ["old_strap", true], "chest_pad_strap": ["old_strap", true], "bandolier": ["straps", true], "cross_strap": ["cross", true], "arc_chestplate": ["chest", true],
	"arf_kilt": ["kilt", true, "*"], "ammo_pouch": ["pouch", true],
	"shoulder_clip": ["clip", true], "comm_box": ["gear", true], "one_aerial": ["comms2", true, "*"], "rps6_launcher": ["back", "rocket"],
	"radio_pack": ["back", "radio"], "radio_hoses": ["back", "radio", "*"], "poncho_scarf": ["poncho", true], "poncho": ["poncho", true],
}
## What a poncho lies over: none of it goes under one.
const UNDER_PONCHO := ["shoulder", "chest", "straps", "cross", "clip", "gear", "kilt", "pouch", "kama", "plate", "antenna", "holster"]
## What he can carry over one: nothing, or the radio backpack.
const OVER_PONCHO := ["none", "radio"]
## The old chest strap in the BARC, heavy and para files never shows: our own
## bandolier is the standard one for everybody (Casper, Dec 23: "make sure
## that bandoiler model is standard for our bodygroups from now on"), and so
## is our own strap across the chest under it ("the strap going across them
## should also be present as well as the single strap that we made ourselves").


## The regiments a company can be set to in the Armoury (v0.27). Another
## legion only needs its kits (KITS "reg"), textures and a line in REGS, plus
## a line here.
const REGIMENTS := ["", "unassigned", "77", "496", "38", "91", "100", "50", "83", "9", "341", "contagion"]
## Auto: a unit name with one of these in it puts its clones in that regiment.
## The 327th, 212th and 5th Fleet have no armour in the game (Casper, Dec 23):
## those figures from the tracker wear the 77th's.
const REGIMENT_TAGS := {"327": "77", "212": "77", "5th Fleet": "77", "77th": "77", "496": "496", "38th": "38", "91st": "91",
	"100th": "100", "50th": "50", "83rd": "83"}


## His regiment: "77" for the story cast (Casper's recast, Dec 20: they're
## the 77th Expeditionary Fleet's now, in our own paint). Otherwise his
## company's Armoury setting, else the one he came with (t.reg: Kamino's
## clones for Dawnbreaker are the 77th's), else what a unit above him has in
## its name (REGIMENT_TAGS), else "unassigned". One
## you haven't met yet gives way to the 77th (Regiments).
static func regiment_of(t: Dictionary) -> String:
	if String(t.get("cast", "")) != "":
		return "77"
	if RankRules.unassigned(t):
		return "unassigned"      # (plain, whatever his company is set to)
	return Regiments.worn(_own_regiment(t))


static func _own_regiment(t: Dictionary) -> String:
	var set_to := company_setting(t)
	if set_to != "":
		return set_to
	if String(t.get("reg", "")) != "":
		return String(t.reg)
	for k in ["unit_path", "unit_name"]:
		for tag in REGIMENT_TAGS:
			if String(t.get(k, "")).contains(tag):
				return String(REGIMENT_TAGS[tag])
	return "unassigned"


## The regiment his company was set to in the Armoury ("" = Auto).
static func company_setting(t: Dictionary) -> String:
	var regs: Dictionary = Game.regiments
	if regs.is_empty():
		return ""
	if String(t.get("tracker_id", "")) == "" and String(t.get("unit_path", "")) == "":
		return String(regs.get("_untracked", ""))
	for nm in String(t.get("unit_path", t.get("unit_name", ""))).split(" / "):
		if regs.has(nm):
			return String(regs[nm])
	return ""


## His kit: the one picked in the Armoury, else from his class and regiment.
## Armour from a regiment you haven't met becomes the 77th's (Regiments), and
## a class kit you haven't unlocked the trooper's (Handbooks).
static func kit_of(t: Dictionary) -> String:
	var picked := String(t.get("body", {}).get("armour", ""))
	if not kits().has(picked) or RankRules.unassigned(t):
		return auto_kit(t)
	if String(t.get("cast", "")) != "" and not Regiments.unlocked(reg_of(picked)):
		return auto_kit(t)   # (a story clone goes back to his own)
	if String(t.get("cast", "")) != "" and not Handbooks.kit_ok(picked, t):
		return auto_kit(t)
	return Handbooks.kit(Regiments.kit(picked), t)


## Every kit: KITS plus each regiment's fill-ins (see REGS). Use this, not KITS.
static func kits() -> Dictionary:
	if _kits.is_empty():
		_kits = KITS.duplicate(true)
		for reg in REGS:
			for base in REGS[reg].get("only", FILL_KITS):
				var id := "%s_%s" % [reg, base]
				if _kits.has(id):
					continue
				var donor: Dictionary = KITS[base]
				_kits[id] = {"label": donor.label, "file": donor.file,
					"std": donor.get("std", false), "reg": reg, "fill": base}
	return _kits


## The kit he wears when nobody has picked one.
static func auto_kit(t: Dictionary) -> String:
	if String(t.get("cast", "")) != "":
		return String(Cast.info(String(t.cast)).get("kit", "77_trooper"))
	var reg := regiment_of(t)
	var base: String = CLASS_KIT.get(Classes.look(t), "trooper")
	if not REGS.has(reg) or base == "commando":
		return base
	var id := "%s_%s" % [reg, base]
	if not kits().has(id) and REGS[reg].has("only"):
		id = "%s_%s" % [Regiments.STAND_IN, base]
	return id if kits().has(id) else "%s_trooper" % reg


## What kind of kit it is under the paint: "arc" for 77_arc, "specops" for
## a regiment's borrowed spec ops model, "trooper" for unassigned "trooper".
static func base_kit(kit: String) -> String:
	var info: Dictionary = kits().get(kit, {})
	if info.has("fill"):
		return String(info.fill)
	var reg := String(info.get("reg", ""))
	return kit.trim_prefix(reg + "_") if reg != "" else kit


## "77", "496" ... or "" (unassigned and High Command).
static func reg_of(kit: String) -> String:
	return String(kits().get(kit, {}).get("reg", ""))


## Whose armour it is, for the line under its name: "38th Armoured Division".
static func outfit(kit: String) -> String:
	var info: Dictionary = kits().get(kit, {})
	var reg := String(info.get("reg", String(info.get("tex", "")).trim_suffix("_")))
	return Regiments.title(reg if reg != "" else "unassigned") if reg == "" or REGS.has(reg) else ""


## Regiments that show jobs in paint rather than rank colours.
static func has_paints(kit: String) -> bool:
	return REGS.has(reg_of(kit))


## Have the story cast painted their personal markings yet? The campaign sets
## the flag when the resupply reaches Anaxes after the first mission (and for
## saves already past the opening). Both names are set there; either counts.
static func painted() -> bool:
	return Game.flags.get("fifth_repaint", false) == true or String(Game.flags.get("memorial_paint", "")) == "yes"


## The markings list for a kit (rank colours, or a regiment's paint jobs).
static func marks_list(kit: String, t: Dictionary = {}) -> Array:
	var cast := String(t.get("cast", ""))
	if reg_of(kit) == "77":
		# A story clone's own 77th paint (Casper approved each one, Dec 20).
		var paint := String(Cast.info(cast).get("paint", "")) if cast != "" else ""
		if MEMORIAL_77.has(paint) and not painted():
			paint = ""   # (not painted yet: the supplies haven't come in)
		var police := []
		if kit == "77_trooper" and Memories.had("guard"):
			police = POLICE_77 if Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("2lt") else [POLICE_77[0]]
		return _open_paints(PAINTS_77, t) + police + ([[paint, "%s's own" % String(Cast.info(cast).get("short", cast))]] if paint != "" else [])
	if OUR_PAINTS.has(reg_of(kit)):
		return _open_paints(OUR_PAINTS[reg_of(kit)], t)
	if kits().get(kit, {}).has("like") and String(picked(t).get("marks", "none")) != "none":
		return [[String(picked(t).marks), "His own"]]      # (painted man by man)
	if kit == "commando":
		return [MARKS[0]]                                  # (no sheets in the rank colours)
	return MARKS


## Without the paints of a class he hasn't got (Handbooks).
static func _open_paints(list: Array, t: Dictionary) -> Array:
	return list.filter(func(m): return Handbooks.paint_ok(String(m[0]), t))


## What the kit's model has.
static func parts(kit: String) -> Dictionary:
	var info: Dictionary = kits().get(kit, {})
	var reg := reg_of(kit)
	if info.has("like"):
		kit = String(info.like)   # our own paint on an unassigned model
	elif info.has("fill"):
		kit = String(info.fill)   # the unassigned model it borrows
	elif reg != "":
		kit = kit.trim_prefix(reg + "_")
	var have: Dictionary = KIT_PARTS.get(kit, KIT_PARTS.trooper)
	if reg == "" and String(info.get("tex", "")).trim_suffix("_") in REGS:
		reg = String(info.tex).trim_suffix("_")      # (one of theirs with a paint of his own)
	var own: Dictionary = REGS.get(reg, {})
	if own.has("backs") or own.get("poncho", false):
		have = have.duplicate()
		have.back = own.get("backs", have.back)
		if own.get("poncho", false):
			have.poncho = 1
	return have


static func file_of(kit: String) -> String:
	return "res://assets/models/%s.fbx" % String(kits().get(kit, KITS.trooper).file)


## Texture prefixes to try for a look, most specific first. Under the bandolier
## and the chest strap a sheet with "strap_" in its name comes first
## ("77_strap_armor.jpg": the chest's chevrons lower down the stripe, where
## they don't hide them; "91_strap_armor.jpg": without the small 91).
static func tex_prefixes(b: Dictionary) -> Array:
	var out := []
	for p in _prefixes(b):
		if b.get("straps", false) or b.get("cross", false):
			out.append(p + "strap_")
		out.append(p)
	return out


static func _prefixes(b: Dictionary) -> Array:
	var info: Dictionary = kits().get(String(b.get("armour", "trooper")), KITS.trooper)
	var marks := String(b.get("marks", "none"))
	if info.has("tex"):
		return ([] if marks == "none" else [String(info.tex) + marks + "_"]) + [String(info.tex), "unassigned_"]
	var reg := String(info.get("reg", ""))
	if REGS.has(reg):
		var out := []
		if marks != "none":
			out.append("%s_%s_" % [reg, marks])
			if reg == "77":
				out.append_array(PAINT_77_BASE.get(marks, []))
			elif reg == "83":
				out.append_array(PAINT_83_BASE.get(marks, []))
		out.append_array(REGS[reg].tex)
		# A borrowed model: what the regiment has no sheet for stays unassigned.
		if info.has("fill"):
			out.append("unassigned_")
		return out
	return ["unassigned_%s_" % marks, "unassigned_"] if marks != "none" else ["unassigned_"]


## The markings a rank wears.
static func marks_for(rank: String) -> String:
	var r := Ranks.order(rank)
	if r <= Ranks.order("commander"):
		return "com"
	if r <= Ranks.order("captain"):   # Major too (no orange set yet)
		return "cpt"
	if r <= Ranks.order("2lt"):
		return "lt"
	if r <= Ranks.order("sergeant"):
		return "sgt"
	return "none"


## The look his class and rank give him before he changes anything.
static func defaults_for(t: Dictionary, kit: String) -> Dictionary:
	var b := DEFAULT.duplicate()
	b.armour = kit
	# The 496th and High Command: a bare kit and what his "body" says.
	if kits().get(kit, {}).has("tex"):
		var own_tex: Dictionary = Cast.info(String(t.get("cast", ""))).get("body", {})
		for k in own_tex:
			b[k] = own_tex[k]
		return comms_rule(_fit_kit(b, kit))
	# A skin that is worn as it was painted: only his own face under it.
	if REGS.get(reg_of(kit), {}).has("painted"):
		b.merge(REGS[reg_of(kit)].painted.get(base_kit(kit), {}), true)
		var head: Dictionary = Cast.info(String(t.get("cast", ""))).get("body", {})
		for k in ["hair", "face"]:
			b[k] = head.get(k, b[k])
		return comms_rule(_fit_kit(b, kit))
	# The story cast in the 77th (Dec 20): each wears exactly the look Casper
	# approved (Cast "body" over a bare kit, his own "paint"), not his class's
	# or rank's gear. The 77th keeps its backpacks off.
	if String(t.get("cast", "")) != "" and reg_of(kit) == "77":
		var ci := Cast.info(String(t.cast))
		b.marks = String(ci.get("paint", "none"))
		if MEMORIAL_77.has(b.marks) and not painted():
			b.marks = String(MEMORIAL_77[b.marks])
		var own77: Dictionary = ci.get("body", {})
		for k in own77:
			if b.has(k):
				b[k] = own77[k]
		return comms_rule(_fit_kit(b, kit))
	var std: bool = kits().get(kit, {}).get("std", false)
	match Classes.look(t):
		"signaller":
			b.back = "pack"; b.antenna = true; b.comms = true; b.visor = true   # comms only work with the visor
		"spotter":
			b.binos = "down"
		"sniper":
			b.range = "down"
		"medic", "riot", "heavy", "ordnance", "commando":
			b.back = "pack"
		"mp":
			b.holster = true
	# Each kit brings its signature gear, whatever his class.
	match base_kit(kit):
		"arc":
			b.shoulder = "arc"; b.back = "arc"; b.kama = true; b.chest = true; b.holster = true; b.range = "up"
		"arf":
			b.kilt = true; b.holster = true; b.pouch = true
		"barc":
			b.cross = true      # (Casper, Dec 25: "The BARC only needs the strap that goes across")
		"heavy", "para":
			b.straps = true; b.cross = true
	# Officer gear by rank (Sergeant and up), heaviest at the top.
	var r := Ranks.order(String(t.get("rank", "private")))
	if reg_of(kit) == "77":
		# Our own regiments show jobs in paint too, and keep their packs off
		# (Casper, Dec 19).
		b.back = "none"
		b.marks = "arc" if kit == "77_arc" else ("medic" if Classes.of(t) == "medic" else "none")
		if Classes.of(t) == "mp" and kit == "77_trooper" and Memories.had("guard"):
			b.marks = "mpoff" if r <= Ranks.order("2lt") else "mp"
	elif reg_of(kit) == "496":
		b.back = "none"
		b.marks = {"496_arc": "arc", "496_arf": "nova", "496_barc": "nova", "496_heavy": "nova"}.get(kit, "none")
	elif reg_of(kit) == "38":
		# Backpacks for the medics only; the commander has a paint of his own.
		b.marks = "arc" if kit == "38_arc" else ("medic" if Classes.of(t) == "medic" else ("cmd" if r <= Ranks.order("commander") else "none"))
	elif reg_of(kit) in ["91", "100", "50"]:
		b.marks = "arc" if base_kit(kit) == "arc" else ("medic" if Classes.of(t) == "medic" else ("cmd" if r <= Ranks.order("commander") else "none"))
		if kit == "91_trooper" and b.marks == "none" and r > Ranks.order("2lt") and r <= Ranks.order("sergeant"):
			b.marks = "vet"   # the 91st's sergeants are its veterans
	elif reg_of(kit) == "83":
		b.marks = ("arc" if base_kit(kit) == "arc" else "") + ("off" if r <= Ranks.order("2lt") else "")
		if b.marks == "":
			b.marks = "medic" if Classes.of(t) == "medic" else "none"
		b.back = "radio" if "radio" in parts(kit).back else b.back
	else:
		b.marks = "none" if kit == "commando" else marks_for(String(t.get("rank", "private")))
	var our: Dictionary = REGS.get(reg_of(kit), {})
	if our.get("bare", false) and Classes.of(t) != "medic":
		b.back = "pack" if our.get("pack", false) and base_kit(kit) in ["trooper", "engineer"] else "none"
		if our.get("strict", false) and base_kit(kit) == "arc":
			b.back = "arc"
	if r <= Ranks.order("2lt"):
		for k in our.get("officer", []):
			if not (k == "straps" and base_kit(kit) == "barc"):
				b[k] = true
	if r <= Ranks.order("sergeant"):
		if b.shoulder == "none":
			b.shoulder = "pauldron"
	if r <= Ranks.order("warrant"):
		b.holster = true
	if r <= Ranks.order("2lt") and std:
		if b.range == "none":
			b.range = "up"
	if r <= Ranks.order("captain"):
		b.kama = true
	if r <= Ranks.order("major"):
		b.plate = true
		if std:
			b.visor = true
			b.comms = true   # comms hang off the sun visor (Casper: never one without it)
	if r <= Ranks.order("commander"):
		b.antenna = true
		if reg_of(kit) != "77" and not our.get("bare", false) and b.back in ["none", "pack"]:
			b.back = "cody"
	if our.get("strict", false):
		_strict(b, our, Classes.of(t), base_kit(kit), r)
	if b.visor:
		b.range = "none"   # the sun visor or the antenna, never both (Casper, Dec 22)
	# Story clones keep the look they're known by (Cast "body"), on top of rank.
	if String(t.get("cast", "")) != "":
		b.merge(Cast.info(String(t.cast)).get("body", {}), true)
	return comms_rule(_fit_kit(b, kit))   # (Bell has a pack where the armour takes no launcher)


## Our own regiments as Casper approved them (REGS "strict"): of what rank
## and class put on him, his tools and an ARC's holsters stay; the rest is the
## regiment's own list.
static func _strict(b: Dictionary, our: Dictionary, cls: String, base: String, r: int) -> void:
	if base != "arc" and cls != "mp":
		b.holster = false
	if cls != "sniper":
		b.range = "none"
	if cls != "signaller":
		b.visor = false
		b.comms = false
		b.antenna = false
	if r <= Ranks.order("2lt"):
		for k in our.get("officer", []):
			if not (k in ["visor", "straps"] and base == "barc"):   # (a rider's officer has neither)
				b[k] = true
	if r <= Ranks.order("commander"):
		b.merge(our.get("commander", {}), true)


## Keep only what the kit's model has (the rest would never show anyway).
static func _fit_kit(b: Dictionary, kit: String) -> Dictionary:
	var have := parts(kit)
	for k in DEFAULT:
		if k in ["armour", "helmet", "marks", "hair", "face"] or have.has(k):
			continue
		b[k] = DEFAULT[k]
	if have.has("shoulder") and not b.shoulder in have.shoulder:
		b.shoulder = have.shoulder[1] if b.shoulder != "none" else "none"
	if have.has("back") and not b.back in have.back:
		b.back = "pack" if "pack" in have.back and b.back != "none" else "none"
	return b


## Casper (Dec 18): the comms piece only fits on the sun visor, so it never
## shows on its own.
## Casper (Dec 18, on Tessek): the ammo pouch hangs off the pauldron, so
## without one it would float: no pouch on a bare shoulder either.
## The comms with one aerial are the other kind of the same thing: one or the
## other, and never without the visor.
static func comms_rule(b: Dictionary) -> Dictionary:
	if not b.get("visor", false):
		b.comms = false
		b.comms2 = false
	if b.get("comms2", false):
		b.comms = false
	if b.get("pouch", false) and String(b.get("shoulder", "none")) == "none":
		b.pouch = false
	if b.get("poncho", false):
		for k in UNDER_PONCHO:
			b[k] = DEFAULT[k]
		if not b.get("back", "none") in OVER_PONCHO:
			b.back = "none"
	return b


## What a promotion added to his kit, in words ("a pauldron", "green markings").
## Only parts he hadn't set himself in the Armoury (of() already honours those).
static func gained(before: Dictionary, after: Dictionary) -> Array:
	var out := []
	if after.shoulder != before.shoulder and after.shoulder != "none":
		out.append("an ARC pauldron" if after.shoulder == "arc" else "a pauldron")
	for e in [["kama", "a kama"], ["holster", "holsters"], ["comms", "a comms unit"], ["visor", "a sun visor"],
			["plate", "a rank plate"], ["antenna", "an arm antenna"]]:
		if after[e[0]] and not before[e[0]]:
			out.append(e[1])
	if after.range != before.range and after.range != "none":
		out.append("a rangefinder")
	if after.back != before.back and after.back == "cody":
		out.append("a jump pack")
	if after.marks != before.marks and after.marks != "none" and not has_paints(String(after.armour)):
		var colour: String = {"sgt": "green", "lt": "blue", "cpt": "red", "com": "yellow"}.get(after.marks, "")
		if colour != "":
			out.append("%s markings" % colour)
	return out


## "a, b and c"
static func list_words(items: Array) -> String:
	if items.size() <= 1:
		return "".join(items)
	return ", ".join(items.slice(0, items.size() - 1)) + " and " + String(items[-1])


## Can this clone take his helmet off? (Hunker never does.)
static func helmet_locked(t: Dictionary) -> bool:
	return Cast.info(String(t.get("cast", ""))).get("helmet_locked", false)


## Does he ever take his poncho off? (Moth never does: Casper, Dec 24, "lets
## make him permanantly wear the cloth".) Whatever armour he's in, it's over it.
## (Also when he's only aboard to try out, by the dev menu: "tries".)
static func poncho_locked(t: Dictionary) -> bool:
	return his_poncho(t) != ""


static func his_poncho(t: Dictionary) -> String:
	var ci := Cast.info(str(t.get("cast", t.get("tries", ""))))
	return String(ci.body.cloth) if ci.get("poncho_locked", false) else ""


## What there is to pick for him in this armour: parts(), and for a man who
## never takes his poncho off without what doesn't go under one.
static func parts_for(t: Dictionary, kit: String) -> Dictionary:
	var have := parts(kit)
	if not poncho_locked(t):
		return have
	have = have.duplicate()
	for k in UNDER_PONCHO + ["poncho"]:
		have.erase(k)
	if have.has("back"):
		have.back = have.back.filter(func(v): return v in OVER_PONCHO)
		if have.back.size() < 2:
			have.erase("back")
	return have


## What he has on: his kit, and the parts that were picked for him. Until
## something about him changes he also has what his rank and class usually wear
## (GearShop: from then on he has what's in his locker).
static func of(t: Dictionary) -> Dictionary:
	var man := GearShop.settled(t)
	return fit_rules(man, GearShop.strip(man, raw(man)))


## What goes with what on a man (Casper): the sun visor or the antenna, never
## both (what was picked for him wins from what his class or rank brought), and
## the rest of comms_rule().
static func fit_rules(t: Dictionary, b: Dictionary) -> Dictionary:
	if b.visor and b.range != "none":
		var have := parts(String(b.armour))
		if have.has("visor") and have.has("range"):
			if picked(t).get("visor", false):
				b.range = "none"
			else:
				b.visor = false
	var his := his_poncho(t)
	if his != "":
		b.poncho = true
		b.cloth = his
	return comms_rule(b)


## What was picked for him in the lockers, part by part.
static func picked(t: Dictionary) -> Dictionary:
	var have: Dictionary = t.get("body", {})
	var old := String(t.get("kit", ""))   # v0.12 saves: one model per combo
	if have.is_empty() and old != "":
		have = {"helmet": old != "helmetless", "binos": "down" if old.contains("binos_down") else ("up" if old.contains("binos_up") else "none"), "pack": old.contains("pack")}
	return have


## of() before anyone asks whether the attachments are his (GearShop). What was
## picked for another set of armour and this one can't take isn't shown; the
## pick is kept for when he's back in the other. The armour itself is kit_of's
## word: a set that's still locked, or not for his class, isn't shown either.
static func raw(t: Dictionary) -> Dictionary:
	var kit := kit_of(t)
	var b := defaults_for(t, kit)
	if t.has("locker"):
		b = GearShop.plain(t, b)
	var have := picked(t)
	if helmet_locked(t):
		have = have.duplicate()
		have.erase("helmet")
	# A paint picked for another regiment's kit doesn't fit the 77th's (a
	# regiment that's locked again).
	if have.has("marks") and OUR_PAINTS.has(reg_of(kit)):
		var ok := false
		for m in marks_list(kit, t):
			ok = ok or String(m[0]) == String(have.marks)
		if not ok:
			have = have.duplicate()
			have.erase("marks")
	var fits := parts(kit)
	for k in have:
		if k == "pack":   # older saves: backpack yes/no
			if not have.has("back"):
				b.back = "pack" if have.pack else "none"
		elif k in ["helmet", "marks", "hair", "face"] or (b.has(k) and fits.has(k) and not (fits[k] is Array and not have[k] in fits[k])):
			b[k] = have[k]
		elif k == "shoulder" and t.has("locker") and fits.has(k) and String(have[k]) != "none":
			b[k] = fits[k][1]        # (his pauldron, in this armour's own shape)
	b.gun = Guns.carried(t)
	if b.back == "rocket" and not Guns.tube_ok(t):
		b.back = "none"              # (only an ordnance man carries one)
	return b


## A short text key for a set of choices (also keys the Armoury's headshot cache).
static func encode(b: Dictionary) -> String:
	var bits := []
	for k in DEFAULT:
		var v = b.get(k, DEFAULT[k])
		if typeof(v) == TYPE_BOOL:
			v = 1 if v else 0
		bits.append("%s=%s" % [k, v])
	return "|".join(bits)


static func decode(code: String) -> Dictionary:
	var b := DEFAULT.duplicate()
	for part in code.split("|"):
		var kv := part.split("=")
		if kv.size() != 2 or not b.has(kv[0]):
			continue
		if typeof(DEFAULT[kv[0]]) == TYPE_BOOL:
			b[kv[0]] = kv[1] == "1"
		else:
			b[kv[0]] = kv[1]
	return b


## The pieces that are in no kit's file, in assets/models/, painted per
## regiment ("77_bandolier.jpg" ...): our own bandolier and chest strap (Dec
## 23), and out of AussiWozzi's packs only the shapes of the comm box with its
## aerial, the shoulder clip and the comms with one aerial (Casper: "we can
## use the bodygroups from the packs ... just have to texture it to be our
## own").
## tools/bake_pieces.gd makes them. The launcher is Casper's RPS-6, up the
## right side of the back (tools/bake_rps6.gd). The radio backpack and the
## tubes from it to the holes in the helmet are our own model (Dec 24), two
## meshes on one sheet ("contagion_radio_pack.jpg"). All the files have the
## same skeleton, so they sit and bend the same.
const ADD_ONS := {"bandolier": "bandolier.scn", "cross_strap": "cross_strap.scn", "comm_box": "comm_box.scn", "shoulder_clip": "shoulder_clip.scn",
	"one_aerial": "one_aerial.scn", "rps6_launcher": "rps6_back.scn", "radio_pack": "radio_pack.scn", "radio_hoses": "radio_hoses.scn", "poncho_scarf": "poncho_scarf_bare.scn"}
## The same bandolier and chest strap, lying over what is under them: "p" an
## officer's pauldron, "c" the chest strap (for the bandolier), "g" the
## canister on the comm box (for the chest strap). "o": the radio backpack over
## a poncho, "a" with its straps over an ARC's chest plate and collar, "c", "s"
## and "cs" over the chest strap, the bandolier and both (Casper, Dec 25:
## "make sure they dont clip over each others things"), "p" with them under an officer's pauldron; "r": the poncho's scarf over that backpack's straps.
## "k" (and "ck" ...): the bandolier's end on his shoulder blade goes in under
## a pack, "j": the chest strap lies flat under a jetpack
## (tools/tuck_bandolier.gd; Casper, Dec 28).
const FITS := {"bandolier": {"p": "bandolier_pauldron.scn", "c": "bandolier_cross.scn", "cp": "bandolier_both.scn",
		"k": "bandolier_k.scn", "pk": "bandolier_pk.scn", "ck": "bandolier_ck.scn", "cpk": "bandolier_cpk.scn"},
	"cross_strap": {"p": "cross_strap_pauldron.scn", "g": "cross_strap_comm.scn", "gp": "cross_strap_comm_pauldron.scn",
		"j": "cross_strap_j.scn", "pj": "cross_strap_pj.scn", "gj": "cross_strap_gj.scn", "gpj": "cross_strap_gpj.scn"},
	"radio_pack": {"o": "radio_pack_over.scn", "a": "radio_pack_arc.scn", "p": "radio_pack_pauldron.scn", "s": "radio_pack_sling.scn", "c": "radio_pack_cross.scn", "cs": "radio_pack_straps.scn"}, "poncho_scarf": {"r": "poncho_scarf.scn"}}

## The packs that reach out over the bandolier's end.
const TUCKS := ["radio", "pack", "jet"]

## The holsters of a man whose DC-17s are real guns (tools/bake_holsters.gd):
## the leather, and a pistol of the right size home in each, on their own so
## that GunHold can take them out (Casper, Dec 24: "have the holsters but no
## pistols in them ... swap ... once he puts them away"). Everybody else keeps
## the ones in his armour's file, pistols and all.
const HOLSTERS := "res://assets/models/holsters_dc17.scn"

## A commando's file has one haircut and no beards: his own comes off here.
const HAIR_FROM := "res://assets/models/clone_unassigned_specops.fbx"

static func add_parts(model: Node, b: Dictionary) -> void:
	if b.get("armour", "") == "commando":
		_add(model, HAIR_FROM, [b.hair, b.face])
	if b.get("holster", false) and Guns.LIST.get(b.get("gun", ""), {}).get("small", false):
		_add(model, HOLSTERS)
	for mesh in ADD_ONS:
		if mesh == "radio_hoses" and model.find_children("helmet_smd", "MeshInstance3D", true, false).is_empty():
			continue   # (no other helmet has the holes for them)
		if b.get(MESHES[mesh][0]) == MESHES[mesh][1]:
			var under := ("c" if mesh == "bandolier" and b.cross else "g" if mesh == "cross_strap" and b.gear else "") + ("p" if b.shoulder != "none" else "") \
				+ ("k" if mesh == "bandolier" and b.back in TUCKS else "j" if mesh == "cross_strap" and b.back == "jet" else "")
			if mesh == "radio_pack":
				under = "o" if b.poncho else ("a" if b.chest or b.shoulder == "arc" else ("p" if b.shoulder != "none" else ("c" if b.cross else "") + ("s" if b.straps else "")))
			elif mesh == "poncho_scarf":
				under = "r" if b.back == "radio" else ""
			for part in _add(model, "res://assets/models/" + String(FITS.get(mesh, {}).get(under, ADD_ONS[mesh]))):
				if mesh == "poncho_scarf":
					part.material_override = PonchoCloth.paint(b.back == "radio", false, String(b.get("cloth", "")))


## The same for a man who is handed his pistol later (an officer in a battle).
static func open_holsters(model: Node, b: Dictionary) -> void:
	if not b.get("holster", false) or model.find_child("holster_open_r", true, false) != null:
		return
	_add(model, HOLSTERS)
	var open := model.find_children("holster_open_*", "MeshInstance3D", true, false)
	if open.is_empty():      # (no such file, or nothing to hang them on: he keeps his old ones)
		return
	for it in open:
		Models.fix_materials(it, tex_prefixes(b))
	for old in ["holsters_smd", "single_holster_smd"]:
		var it := model.find_child(old, true, false) as MeshInstance3D
		if it != null:
			it.visible = false


## only: just the meshes of these names, of a file that has more.
static func _add(model: Node, path: String, only := []) -> Array:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or not ResourceLoader.exists(path):
		return []
	var part: Node = (load(path) as PackedScene).instantiate()
	var meshes: Array = [part] if part is MeshInstance3D else part.get_children()
	if not only.is_empty():
		meshes = part.find_children("*", "MeshInstance3D", true, false).filter(func(m): return String(m.name).to_lower().trim_suffix("_smd") in only \
			and model.find_child(String(m.name), true, false) == null)
	for mi: MeshInstance3D in meshes:
		if mi != part:
			mi.get_parent().remove_child(mi)
			mi.owner = null
		found[0].add_child(mi)
		mi.skeleton = NodePath("..")
	if not part in meshes:
		part.free()
	return meshes


## Is this mesh part of his helmet ("helmet": the bucket and what sits on it)
## or of what's on his back ("back"), in the look b? The tubes between the two
## are neither: they are only there while he wears both.
static func comes_off(mi: MeshInstance3D, b: Dictionary, part: String) -> bool:
	var n := String(mi.name).to_lower().trim_suffix("_smd")
	if n in HELMETS:
		return part == "helmet"
	if not MESHES.has(n) or n == "radio_hoses":
		return false
	var rule: Array = MESHES[n]
	if b.get(rule[0]) != rule[1]:
		return false
	return rule.size() > 2 if part == "helmet" else rule[0] in ["back", "gear"]


## Shows and hides the model's parts.
static func apply(model: Node, b: Dictionary) -> void:
	var open := model.find_child("holster_open_r", true, false) != null      # (somebody with one pistol has only that)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() is BoneAttachment3D:
			continue   # (what he has in his hand isn't his armour)
		var n := String(mi.name).to_lower().trim_suffix("_smd")
		var show := true
		if n in HELMETS:
			show = b.helmet
		elif MESHES.has(n):
			var rule: Array = MESHES[n]
			show = b.get(rule[0]) == rule[1] and (rule.size() < 3 or b.helmet)
			if open and n in ["holsters", "single_holster"]:
				show = false
		elif n == "new_head":
			show = not b.helmet
		elif n.begins_with("fhair"):
			show = not b.helmet and n == b.face
		elif n.contains("hair"):
			show = not b.helmet and n == b.hair
		mi.visible = show
