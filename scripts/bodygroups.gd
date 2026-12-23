class_name Bodygroups
extends RefCounted
## Garry's Mod style bodygroups for the unassigned regiment (Casper, Dec 17-18).
## Every kit is one FBX that holds all its attachments as separate meshes; we
## show the ones a clone has picked and hide the rest.
## A clone's own choices live in trooper["body"] (only the keys he changed) and
## are saved with the campaign. Everything else comes from his class and rank,
## so a promotion shows up on his armour straight away.

## The kits (Casper's unassigned regiment, Dec 18). "file" = assets/models/<file>.fbx.
## "std" = wears the standard Phase II helmet, so helmet add-ons (comms, visor,
## rangefinder) fit it. "pick" = false keeps it out of the Armoury's list.
const KITS := {
	"trooper": {"label": "Standard", "file": "clone_unassigned_officer", "std": true},
	"arc": {"label": "ARC", "file": "clone_unassigned_arc", "std": true},
	"arf": {"label": "ARF", "file": "clone_unassigned_arf"},
	"barc": {"label": "BARC", "file": "clone_unassigned_barc"},
	"engineer": {"label": "Engineer", "file": "clone_unassigned_engineer"},
	"heavy": {"label": "Heavy", "file": "clone_unassigned_heavy"},
	"para": {"label": "Paratrooper", "file": "clone_unassigned_para"},
	"pilot": {"label": "Pilot", "file": "clone_unassigned_pilot"},
	"specops": {"label": "Spec Ops", "file": "clone_unassigned_specops"},
	# The 327th Star Corps (Casper, Dec 18): the story cast's company and any
	# 327th clones from the tracker. Textures are the plain names (the 327th's gold).
	"327_trooper": {"label": "327th", "file": "clone_327_trooper", "std": true, "reg": "327"},
	"327_arc": {"label": "327th ARC", "file": "clone_327_arc", "std": true, "reg": "327"},
	"327_arf": {"label": "327th ARF", "file": "clone_327_arf", "reg": "327"},
	"327_barc": {"label": "327th BARC", "file": "clone_327_barc", "reg": "327"},
	"327_pilot": {"label": "327th Pilot", "file": "clone_327_pilot", "reg": "327"},
	"327_kco": {"label": "327th K Company", "file": "clone_327_kco", "std": true, "reg": "327"},
	"327_bly": {"label": "327th Commander", "file": "clone_327_bly", "std": true, "reg": "327"},
	# The 212th Attack Battalion (Casper, Dec 18, v0.35). Its trooper, ARC, ARF
	# and pilot models are the 327th's meshes, so those kits reuse the 327th
	# files with the 212th's textures ("212_" names). The 212th's BARC file was
	# a copy of its ARF, so the BARC kit uses the 327th BARC body too. The 2nd
	# Airborne Company's paratrooper model is the 212th's own.
	"212_trooper": {"label": "212th", "file": "clone_327_trooper", "std": true, "reg": "212"},
	"212_arc": {"label": "212th ARC", "file": "clone_327_arc", "std": true, "reg": "212"},
	"212_arf": {"label": "212th ARF", "file": "clone_327_arf", "reg": "212"},
	"212_barc": {"label": "212th BARC", "file": "clone_327_barc", "reg": "212"},
	"212_pilot": {"label": "212th Pilot", "file": "clone_327_pilot", "reg": "212"},
	"212_para": {"label": "212th 2nd Airborne", "file": "clone_212_para", "reg": "212"},
	# The 5th Fleet Regiment (Casper, Dec 18, v0.37): Dawnbreaker Company and
	# the story cast. Navy blue ("5_" textures). Its ARC and pilot are the
	# 327th's meshes; its trooper (also the officer and medic), ARF, BARC and
	# commander are its own files, with Commander Gree's back gear on them.
	"5_trooper": {"label": "5th Fleet", "file": "clone_5_trooper", "std": true, "reg": "5"},
	"5_arc": {"label": "5th ARC", "file": "clone_327_arc", "std": true, "reg": "5"},
	"5_arf": {"label": "5th ARF", "file": "clone_5_arf", "reg": "5"},
	"5_barc": {"label": "5th BARC", "file": "clone_5_barc", "reg": "5"},
	"5_pilot": {"label": "5th Pilot", "file": "clone_327_pilot", "reg": "5"},
	"5_commander": {"label": "5th Commander", "file": "clone_5_commander", "std": true, "reg": "5"},
	# The 77th Expeditionary Fleet (our own paint, Dec 19-20): the story cast's
	# regiment since Casper's recast (Dec 20). No models of its own: the
	# unassigned files in the 77th's textures ("77_" names); the other classes
	# come from REGS as fill-ins.
	"77_trooper": {"label": "77th", "file": "clone_unassigned_officer", "std": true, "reg": "77"},
	# The 496th Special Environment Battalion (our own paint, Dec 19), in the
	# lockers once you've met them on Mygeeto. Like the 77th it is our sheets
	# on the unassigned files; the other classes come from REGS as fill-ins.
	"496_trooper": {"label": "496th", "file": "clone_unassigned_officer", "std": true, "reg": "496"},
	# Soi's old squad (Casper, Dec 22). "tex" = the kit's own sheets, "like" =
	# the unassigned model it is painted on. These kits come bare: what a man
	# carries is in his "body", not from his class or rank.
	"496_brothers": {"label": "496th (Soi's old squad)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "496_", "like": "trooper"},
	# The 38th Armoured Division (our own paint, Dec 19), in the lockers once
	# you've fought beside them on Christophsis. Its tank crew are painted one
	# by one: "marks" in a man's body is his own sheets ("38_hatch_...").
	"38_trooper": {"label": "38th", "file": "clone_unassigned_officer", "std": true, "reg": "38"},
	"38_crew": {"label": "38th (tank crew)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "38_", "like": "trooper"},
	# The other three regiments you fight beside (v0.94), all our own paint
	# from Dec 19-20, each with men painted one by one. The 91st Headhunters
	# (Saleucami), the 100th Clone Company (Umbara) and the 50th Saberjowl
	# (Utapau). Whisk needs Bly's file for its bandolier.
	"91_trooper": {"label": "91st", "file": "clone_unassigned_officer", "std": true, "reg": "91"},
	"91_man": {"label": "91st (named)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "91_", "like": "trooper"},
	"91_rider": {"label": "91st (Merrick)", "file": "clone_unassigned_barc", "std": true, "pick": false, "tex": "91_", "like": "barc"},
	"91_ace": {"label": "91st (Mellow)", "file": "clone_unassigned_arc", "std": true, "pick": false, "tex": "91_", "like": "arc"},
	"100_trooper": {"label": "100th", "file": "clone_unassigned_officer", "std": true, "reg": "100"},
	"100_man": {"label": "100th (named)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "100_", "like": "trooper"},
	"50_trooper": {"label": "50th", "file": "clone_unassigned_officer", "std": true, "reg": "50"},
	"50_man": {"label": "50th (named)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "50_", "like": "77_trooper"},
	"50_whisk": {"label": "50th (Whisk)", "file": "clone_327_bly", "std": true, "pick": false, "tex": "50_", "like": "327_bly", "launcher": true},
	# The 9th GICC skin, a secret of the ship's (Finds): the General Infantry
	# Combat Corps, our paint after inksans_fan2166's concept art. A trooper
	# and an ARF, no more (Casper, Dec 23).
	"9_trooper": {"label": "9th GICC", "file": "clone_unassigned_officer", "std": true, "reg": "9"},
	# Two more of them, after @SmacksArt's drawings (Casper: "lets just add
	# those as easter eggs too"): a sharpshooter, for the sniper class, and a
	# trooper of the 341st.
	"sharp_trooper": {"label": "Sharpshooter", "file": "clone_unassigned_officer", "std": true, "reg": "sharp"},
	"341_trooper": {"label": "341st", "file": "clone_unassigned_officer", "std": true, "reg": "341"},
	# The Coruscant Guard you were one of: red, and only in your memories
	# (Casper, Dec 22: "use a red coruscant guard that we make").
	"cg_man": {"label": "Coruscant Guard", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "cg_", "like": "77_trooper"},
	# Republic High Command in our own paint (Casper, Dec 22), a dress
	# uniform in three colours: the Army's crimson on the ARC model, the
	# Navy's blue, and the black and gold you wore before you were captured.
	"hc_army": {"label": "High Command (Army)", "file": "clone_unassigned_arc", "std": true, "pick": false, "tex": "hcarmy_", "like": "arc"},
	"hc_navy": {"label": "High Command (Navy)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "hcnavy_", "like": "trooper"},
	"hc_you": {"label": "High Command (you)", "file": "clone_unassigned_officer", "std": true, "pick": false, "tex": "hcyou_", "like": "trooper"},
}

## The kit each class wears unless the player picks another (Casper can change these).
const CLASS_KIT := {
	"arc": "arc", "arf": "arf", "barc": "barc", "pilot": "pilot", "commando": "specops",
	"ordnance": "engineer", "riot": "heavy", "recon": "arf",   # Casper: recon wears the ARF
}

## Regiments with their own kits (v0.36). "short" names the kits, "tex" is
## the regiment's own texture prefixes after its paint ("" = plain names).
## Casper's standing rule (Dec 18): every regiment gets every class. Where a
## regiment has no model for a class, kits() makes one from the unassigned
## model with the regiment's textures on it: its armour sheet always (every
## class shares the trooper's armour UVs), and its helmet paint baked across
## onto that helmet where we've made one ("<prefix><helmet material>.jpg",
## e.g. 212_spec_helmet.jpg); otherwise the unassigned helmet. A new
## regiment only needs a line here and its kits/textures.
## "bare": no backpack unless he's a medic (Casper's call, regiment by
## regiment). "adds": parts its officers wear that not every model has
## (add_parts puts them on). "officer": what a 2nd Lt and up wears.
## "strict": nothing from his rank but what stands here and the pauldron, the
## way Casper approved each model; "pack": the trooper and engineer models
## carry one; "commander": what a commander wears on top.
## "only": the borrowed models it comes in (left out: all of FILL_KITS); every
## other class wears the 77th's. "painted": worn as it was painted, whatever
## his rank and class (base kit -> its parts). "find": a secret aboard the ship
## (Finds), not a regiment you meet. "class": the classes any one of which
## opens its trooper (Handbooks), for a skin that is one class's.
const REGS := {
	"327": {"short": "327th", "tex": ["327_", ""]},
	"212": {"short": "212th", "tex": ["212_"]},
	"5": {"short": "5th", "tex": ["5_"]},
	"77": {"short": "77th", "tex": ["77_", "unassigned_"]},
	"496": {"short": "496th", "tex": ["496_", "unassigned_"]},
	"38": {"short": "38th", "tex": ["38_", "unassigned_"], "bare": true, "adds": ["straps"], "officer": ["kama", "straps"]},
	"91": {"short": "91st", "tex": ["91_", "unassigned_"], "bare": true, "strict": true, "pack": true, "officer": ["kama", "visor"]},
	"100": {"short": "100th", "tex": ["100_", "unassigned_"], "bare": true, "strict": true, "adds": ["straps"], "officer": ["kama", "straps"],
		"commander": {"range": "up", "plate": true}},
	"50": {"short": "50th", "tex": ["50_", "unassigned_"], "bare": true, "strict": true, "pack": true, "officer": ["kama"],
		"commander": {"visor": true, "comms": true, "pads": true}},
	"9": {"short": "9th GICC", "tex": ["9_", "unassigned_"], "only": ["arf"], "painted": {"arf": {"antenna": true}}, "find": "9th"},
	"sharp": {"short": "Sharpshooter", "tex": ["sharp_", "unassigned_"], "only": [], "painted": {"trooper": {"binos": "down", "antenna": true}},
		"class": ["sniper"], "find": "sharp"},
	"341": {"short": "341st", "tex": ["341_", "unassigned_"], "only": [], "painted": {}, "find": "341st"},
}
## Unassigned kits every regiment gets, borrowed when it has no model of its own.
const FILL_KITS := ["arc", "arf", "barc", "pilot", "engineer", "heavy", "para", "specops"]
static var _kits := {}

## Which parts each kit's model has. Bool parts are on/off; the rest list their choices.
const KIT_PARTS := {
	"trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1},
	# The trooper's parts and the back gear (Casper, Dec 22: "lets give Starrs
	# the gree antenna on his back"), which add_parts puts on the model.
	"77_trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "gear": 1},
	"arc": {"binos": 1, "back": ["none", "pack", "jet", "cody", "arc"], "shoulder": ["none", "arc"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "chest": 1},
	"arf": {"back": ["none", "pack", "jet"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1, "antenna": 1,
		"holster": 1, "kilt": 1, "pouch": 1},
	"barc": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "straps": 1},
	"engineer": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1},
	"heavy": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1},
	"para": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1, "straps": 1},
	"pilot": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1,
		"antenna": 1, "holster": 1},
	"specops": {"binos": 1, "back": ["none", "pack"]},
	"327_trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1},
	"327_arc": {"binos": 1, "back": ["none", "pack", "jet", "cody", "arc"], "shoulder": ["none", "arc"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "chest": 1},
	"327_arf": {"back": ["none", "pack", "jet"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1, "antenna": 1,
		"holster": 1, "kilt": 1, "pouch": 1},
	"327_barc": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "clip": 1},
	"327_pilot": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "antenna": 1,
		"holster": 1, "pouch": 1},
	"327_kco": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "straps": 1},
	"327_bly": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "sash": 1},
	"212_para": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"visor": 1, "plate": 1, "antenna": 1, "holster": 1, "straps": 1, "pouch": 1, "clip": 1},
	# The 5th Fleet's own files (v0.37). "gear" = Commander Gree's back gear.
	"5_trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "gear": 1},
	"5_arc": {"binos": 1, "back": ["none", "pack", "jet", "cody", "arc"], "shoulder": ["none", "arc"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "chest": 1},
	"5_arf": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "plate": 1, "antenna": 1,
		"holster": 1, "kilt": 1, "pouch": 1, "gear": 1},
	"5_barc": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "gear": 1},
	"5_pilot": {"back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "antenna": 1,
		"holster": 1, "pouch": 1},
	"5_commander": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "comms2": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1, "pouch": 1, "gear": 1},
}

## Armoury labels for the parts.
const LABELS := {
	"binos": "Binoculars", "back": "Back", "shoulder": "Pauldron", "kama": "Kama", "range": "Rangefinder",
	"comms": "Comms", "visor": "Sun visor", "pads": "Helmet pads", "plate": "Rank plate", "antenna": "Arm antenna",
	"holster": "Holsters", "straps": "Chest straps", "chest": "Chest plate", "kilt": "Neck cloth", "pouch": "Ammo pouch",
	"clip": "Shoulder clip", "sash": "Bandolier", "gear": "Back gear", "comms2": "Big comms",
}
const VALUE_LABELS := {
	"none": "None", "pack": "Pack", "jet": "Jetpack", "cody": "Jump pack", "arc": "ARC",
	"pauldron": "Pauldron", "down": "Down", "up": "Up",
}

## Every key a look can have, with the plain trooper's value.
const DEFAULT := {"armour": "trooper", "helmet": true, "binos": "none", "back": "none", "shoulder": "none",
	"kama": false, "range": "none", "comms": false, "visor": false, "pads": false, "plate": false,
	"antenna": false, "holster": false, "straps": false, "chest": false, "kilt": false, "pouch": false,
	"clip": false, "sash": false, "gear": false, "comms2": false, "marks": "none", "hair": "hair", "face": ""}

## Rank markings (Casper's regiment textures, Dec 18): the same colours as the
## tracker's ranks. Texture prefix "unassigned_<value>_" (armor, helmet, pilot).
const MARKS := [["none", "Plain"], ["sgt", "Green (Sgt.)"], ["lt", "Blue (Lt.)"], ["cpt", "Red (Capt.)"], ["com", "Yellow (Cmdr.)"]]
## The 327th's paint jobs (Casper's 327th textures): prefix "327_<value>_".
const PAINTS_327 := [["none", "327th gold"], ["medic", "Medic"], ["bacta", "Bacta (orange)"], ["kco", "K Company (red)"],
	["tyto", "Tyto (orange)"], ["bly", "Bly"], ["arc", "ARC helmet"]]
## The 212th's paint jobs (Casper's 212th textures, v0.35): prefix "212_<value>_",
## then the 212th's own orange ("212_"). Boil, Waxer and Cody are the named
## clones' own paint, for anyone who wants to look the part.
const PAINTS_212 := [["none", "212th orange"], ["ghost", "Ghost Company"], ["medic", "Ghost Company medic"],
	["2ndac", "2nd Airborne"], ["2ndacmedic", "2nd Airborne medic"], ["arc", "ARC helmet"],
	["boil", "Boil"], ["waxer", "Waxer"], ["cody", "Cody"]]
## The 5th Fleet's (v0.37): prefix "5_<value>_", then the 5th's own blue ("5_").
const PAINTS_5 := [["none", "5th Fleet blue"], ["com", "Commander"], ["medic", "Medic"], ["arc", "ARC helmet"]]
## The 77th's (Dec 20): prefix "77_<value>_", then the 77th's own gold and
## blue-grey ("77_"). Each story clone also has his own paint, named after
## him ("77_minks_helmet.jpg" ...): Cast "paint".
const PAINTS_77 := [["none", "77th gold and blue-grey"], ["medic", "Medic"], ["arc", "ARC helmet"]]
## The 496th's: prefix "496_<value>_", then the 496th's own light grey ("496_").
## Novastone Company is the 496th's climbers, charcoal: its ARF, BARC and
## heavy troopers are all Novastone's (Casper's list, Dec 19).
const PAINTS_496 := [["none", "496th grey"], ["arc", "ARC helmet"], ["nova", "Novastone Company"]]
## The 38th's: prefix "38_<value>_", then the 38th's own tan and black ("38_").
const PAINTS_38 := [["none", "38th tan"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 91st's: prefix "91_<value>_", then dark red and grey. Recon and Veteran
## are the two extra troopers Casper asked for (Dec 19).
const PAINTS_91 := [["none", "91st red"], ["vet", "Veteran"], ["recon", "Recon"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "BARC commander"]]
## The 100th's: black on white.
const PAINTS_100 := [["none", "100th black"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 50th's: olive and brown, a sabre-toothed skull on the shoulder.
const PAINTS_50 := [["none", "50th olive"], ["medic", "Medic"], ["arc", "ARC helmet"], ["cmd", "Commander"]]
## The 9th's: one paint.
const PAINTS_9 := [["none", "9th GICC"]]
const PAINTS_SHARP := [["none", "Sharpshooter"]]
const PAINTS_341 := [["none", "341st"]]
## Our own regiments' lists. Paint from any other list doesn't fit them.
const OUR_PAINTS := {"77": PAINTS_77, "496": PAINTS_496, "38": PAINTS_38, "91": PAINTS_91, "100": PAINTS_100, "50": PAINTS_50, "9": PAINTS_9,
	"sharp": PAINTS_SHARP, "341": PAINTS_341}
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
## Personal markings (v0.39.2, Casper: "slight variants ... like how Fives,
## Jesse, Echo, Rex all had different 501st helmets"). He picked three and
## they belong to their owners only (v0.39.3: "these are unique to these guys
## only"): the Roman V is Pte Vale's (helmet, and his right shoulder), the dome
## stripe Pte Chime's, the visor frame the medic's (Pte Pike, over his medic
## paint). Set in Cast "body"; the Armoury offers one only to the clone who
## wears it. "5_mark<name>_helmet.jpg" (and _armor.jpg), navy paint; the stripe
## and the visor frame drop the 5th's forehead lines (Casper).
## Casper (v0.39.3): nobody wears them until after the first mission, when
## the crew paint their armour with the resupply to commemorate the 5th Fleet
## (the story sets the flag, see painted()).
const MARKINGS_5 := {"markfive": "Roman V", "markstripe": "Dome stripe", "markvisor": "Visor frame",
	"medicvisor": "Medic, visor frame"}
## A paint that only repaints part of the armour borrows the rest from these.
const PAINT_212_BASE := {"medic": ["212_ghost_"], "2ndacmedic": ["212_2ndac_"]}
const PAINT_5_BASE := {"medicvisor": ["5_markvisor_", "5_medic_"]}
## The story cast's kits (from the model each one wore before v0.25).
## Since v0.37 (Casper: Dawnbreaker Company is the 5th Fleet's) they wear the
## 5th Fleet: Minks the commander, Rook the ARC, Hunker the pilot.
const CAST_KIT := {"clone_officer": "5_commander", "clone_arc": "5_arc", "clone_pilot": "5_pilot", "clone_arf": "5_arf"}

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
	"pilot_helmet", "helmet_spec"]
## Mesh -> [key, value that shows it]. Meshes marked "*" also need the helmet on.
const MESHES := {
	"helmet_binos_down": ["binos", "down", "*"], "helmet_binos_up": ["binos", "up", "*"],
	"helmet_comms": ["comms", true, "*"], "helmet_pads": ["pads", true, "*"], "helmet_sunvisor": ["visor", true, "*"],
	"rangefinder": ["range", "up", "*"], "rangefinder_down": ["range", "down", "*"],
	"backpack": ["back", "pack"], "jetpack": ["back", "jet"], "cody_jetpack": ["back", "cody"], "arc_backpack": ["back", "arc"],
	"pauldron": ["shoulder", "pauldron"], "arc_pauldron": ["shoulder", "arc"],
	"kama": ["kama", true], "clone_kama_gear": ["kama", true],
	"commander_rankplate": ["plate", true], "arm_antenna_right": ["antenna", true],
	"holsters": ["holster", true], "single_holster": ["holster", true],
	"chest_strap": ["straps", true], "chest_pad_strap": ["straps", true], "arc_chestplate": ["chest", true],
	"arf_kilt": ["kilt", true, "*"], "ammo_pouch": ["pouch", true],
	"shoulderclip": ["clip", true], "bly_strap": ["sash", true],
	"gree_back_gear": ["gear", true], "helmet_comms2": ["comms2", true, "*"],
}


## The regiments a company can be set to in the Armoury (v0.27). Another
## legion only needs its kits (KITS "reg"), textures and a line in REGS, plus
## a line here.
const REGIMENTS := [["", "Auto"], ["unassigned", "Plain armour"], ["327", "327th Star Corps"], ["212", "212th Attack Battalion"],
	["5", "5th Fleet Regiment"], ["77", "77th Expeditionary Fleet"], ["496", "496th Special Environment Battalion"],
	["38", "38th Armoured Division"], ["91", "91st Headhunters"], ["100", "100th Clone Company"], ["50", "50th Saberjowl Regiment"],
	["9", "9th GICC"], ["341", "341st"]]
## Auto: a unit name with one of these in it puts its clones in that regiment.
const REGIMENT_TAGS := {"327": "327", "212": "212", "5th Fleet": "5", "77th": "77", "496": "496", "38th": "38", "91st": "91",
	"100th": "100", "50th": "50"}


## His regiment: "77" for the story cast (Casper's recast, Dec 20: they're
## the 77th Expeditionary Fleet's now, in our own paint). Otherwise his
## company's Armoury setting, else the one he came with (t.reg: Kamino's
## clones for Dawnbreaker are the 77th's), else "327", "212", "5", "77" or
## "496" when a unit above him has that in its name, else "unassigned". One
## you haven't met yet gives way to the 77th (Regiments).
static func regiment_of(t: Dictionary) -> String:
	if String(t.get("cast", "")) != "":
		return "77"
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


## The 212th company he's in, from the unit names: "2ndac" for the 2nd
## Airborne Company, "ghost" for Ghost Company, else "".
static func company_212(t: Dictionary) -> String:
	var path := (String(t.get("unit_path", "")) + " / " + String(t.get("unit_name", ""))).to_lower()
	if path.contains("airborne"):
		return "2ndac"
	if path.contains("ghost"):
		return "ghost"
	return ""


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
	# A story clone's old 5th Fleet / 327th pick from the Armoury gives way
	# to his 77th kit (the recast).
	if String(t.get("cast", "")) != "" and reg_of(picked) in ["5", "327"]:
		picked = ""
	if not kits().has(picked):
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
				_kits[id] = {"label": "%s %s" % [REGS[reg].short, donor.label], "file": donor.file,
					"std": donor.get("std", false), "reg": reg, "fill": base}
	return _kits


## The kit he wears when nobody has picked one.
static func auto_kit(t: Dictionary) -> String:
	if String(t.get("cast", "")) != "":
		var ci := Cast.info(String(t.cast))
		return String(ci.get("kit", CAST_KIT.get(String(ci.get("look", "")), "77_trooper")))
	var reg := regiment_of(t)
	var base: String = CLASS_KIT.get(Classes.of(t), "trooper")
	if not REGS.has(reg):
		return base
	# The 212th's 2nd Airborne Company: paratroopers unless he's a specialist.
	if reg == "212" and base == "trooper" and company_212(t) == "2ndac":
		base = "para"
	var id := "%s_%s" % [reg, base]
	if not kits().has(id) and REGS[reg].has("only"):
		id = "%s_%s" % [Regiments.STAND_IN, base]
	return id if kits().has(id) else "%s_trooper" % reg


## What kind of kit it is under the paint: "arc" for 212_arc, "specops" for
## a regiment's borrowed spec ops model, "trooper" for unassigned "trooper".
static func base_kit(kit: String) -> String:
	var info: Dictionary = kits().get(kit, {})
	if info.has("fill"):
		return String(info.fill)
	var reg := String(info.get("reg", ""))
	return kit.trim_prefix(reg + "_") if reg != "" else kit


static func is_327(kit: String) -> bool:
	return reg_of(kit) == "327"


## "327", "212", "5", "77", "496" or "" (unassigned and High Command).
static func reg_of(kit: String) -> String:
	return String(kits().get(kit, {}).get("reg", ""))


## Regiments that show jobs in paint rather than rank colours.
static func has_paints(kit: String) -> bool:
	return REGS.has(reg_of(kit))


## Have the story cast painted their personal markings yet? The campaign sets
## the flag when the resupply reaches Anaxes after the first mission (and for
## saves already past the opening). Both names are set there; either counts.
static func painted() -> bool:
	return Game.flags.get("fifth_repaint", false) == true or String(Game.flags.get("memorial_paint", "")) == "yes"


## The markings list for a kit (rank colours, or a regiment's paint jobs).
## A story clone with a personal marking (MARKINGS_5) also gets his own, once
## the crew has painted them.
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
	var own := String(Cast.info(cast).get("body", {}).get("marks", "")) if cast != "" else ""
	if reg_of(kit) == "5" and MARKINGS_5.has(own) and painted():
		return PAINTS_5 + [[own, MARKINGS_5[own]]]
	match reg_of(kit):
		"327":
			return PAINTS_327
		"212":
			return PAINTS_212
		"5":
			return PAINTS_5
	if OUR_PAINTS.has(reg_of(kit)):
		return _open_paints(OUR_PAINTS[reg_of(kit)], t)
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
	elif reg_of(kit) == "212" and not KIT_PARTS.has(kit):
		kit = "327_" + kit.trim_prefix("212_")   # the same meshes as the 327th's
	var have: Dictionary = KIT_PARTS.get(kit, KIT_PARTS.trooper)
	# What add_parts can put on this regiment's models (not under an ARC's
	# chest plate).
	for k in REGS.get(reg, {}).get("adds", []):
		if not have.has(k) and not have.has("chest"):
			have = have.duplicate()
			have[k] = 1
	return have


static func file_of(kit: String) -> String:
	return "res://assets/models/%s.fbx" % String(kits().get(kit, KITS.trooper).file)


## Texture prefixes to try for a look, most specific first.
static func tex_prefixes(b: Dictionary) -> Array:
	var info: Dictionary = kits().get(String(b.get("armour", "trooper")), KITS.trooper)
	var marks := String(b.get("marks", "none"))
	if info.has("tex"):
		return ([] if marks == "none" else [String(info.tex) + marks + "_"]) + [String(info.tex), "unassigned_"]
	var reg := String(info.get("reg", ""))
	if REGS.has(reg):
		var out := []
		if marks != "none":
			out.append("%s_%s_" % [reg, marks])
			if reg == "212":
				out.append_array(PAINT_212_BASE.get(marks, []))
			elif reg == "5":
				out.append_array(PAINT_5_BASE.get(marks, []))
			elif reg == "77":
				out.append_array(PAINT_77_BASE.get(marks, []))
		out.append_array(REGS[reg].tex)
		# The paratrooper's helmet and straps only come in the 2nd Airborne's paint.
		if String(b.get("armour", "")) == "212_para" and not "212_2ndac_" in out:
			out.append("212_2ndac_")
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
	match Classes.of(t):
		"signaller":
			b.back = "pack"; b.antenna = true; b.comms = true; b.visor = true   # comms only work with the visor
			b.gear = reg_of(kit) == "5"   # the 5th Fleet's back gear has its own aerial (only on kits that have it)
		"spotter":
			b.binos = "down"
		"sniper":
			b.range = "down"
		"medic", "riot", "ordnance", "commando":
			b.back = "pack"
		"mp":
			b.holster = true
	# Each kit brings its signature gear, whatever his class (327th kits too).
	match base_kit(kit):
		"arc":
			b.shoulder = "arc"; b.back = "arc"; b.kama = true; b.chest = true; b.holster = true; b.range = "up"
		"arf":
			b.kilt = true; b.holster = true; b.pouch = true
		"barc", "heavy", "para":
			b.straps = true
	# Officer gear by rank (Sergeant and up), heaviest at the top.
	var r := Ranks.order(String(t.get("rank", "private")))
	if is_327(kit):
		# The 327th has no rank colours: paint by job instead.
		b.marks = {"327_kco": "kco", "327_bly": "bly"}.get(kit, "none")
		if Classes.of(t) == "medic":
			b.marks = "bacta" if kit == "327_barc" else "medic"
	elif reg_of(kit) == "212":
		# Nor has the 212th: its companies and jobs show in the paint.
		var coy := company_212(t)
		b.marks = coy if coy != "" else ("arc" if kit == "212_arc" else "none")
		if kit == "212_para":
			b.marks = "2ndac"
		if Classes.of(t) == "medic":
			b.marks = "2ndacmedic" if b.marks == "2ndac" else "medic"
	elif reg_of(kit) == "5":
		# The 5th Fleet paints its commanders, ARC helmets and medics.
		b.marks = {"5_commander": "com", "5_arc": "arc"}.get(kit, "none")
		if Classes.of(t) == "medic":
			b.marks = "medic"
	elif reg_of(kit) == "77":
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
	else:
		b.marks = marks_for(String(t.get("rank", "private")))
	var our: Dictionary = REGS.get(reg_of(kit), {})
	if our.get("bare", false) and Classes.of(t) != "medic":
		b.back = "pack" if our.get("pack", false) and base_kit(kit) in ["trooper", "engineer"] else "none"
		if our.get("strict", false) and base_kit(kit) == "arc":
			b.back = "arc"
	if r <= Ranks.order("2lt"):
		for k in our.get("officer", []):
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
	b = _fit_kit(b, kit)
	# Story clones keep the look they're known by (Cast "body"), on top of rank.
	if String(t.get("cast", "")) != "":
		var own: Dictionary = Cast.info(String(t.cast)).get("body", {})
		for k in own:
			if k == "marks" and MARKINGS_5.has(String(own[k])) and not painted():
				continue   # not painted yet (Casper: after the first mission)
			b[k] = own[k]
	return comms_rule(b)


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
			if not (k == "visor" and base == "barc"):   # (a rider's officer has none)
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
static func comms_rule(b: Dictionary) -> Dictionary:
	if b.get("comms", false) and not b.get("visor", false):
		b.comms = false
	if b.get("pouch", false) and String(b.get("shoulder", "none")) == "none":
		b.pouch = false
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


## What he has on: his kit with his rank's and class's gear, and what you
## picked for him on top.
static func of(t: Dictionary) -> Dictionary:
	return fit_rules(t, GearShop.strip(t, raw(t)))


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
	return comms_rule(b)


## What was picked for him in the lockers, part by part.
static func picked(t: Dictionary) -> Dictionary:
	var have: Dictionary = t.get("body", {})
	var old := String(t.get("kit", ""))   # v0.12 saves: one model per combo
	if have.is_empty() and old != "":
		have = {"helmet": old != "helmetless", "binos": "down" if old.contains("binos_down") else ("up" if old.contains("binos_up") else "none"), "pack": old.contains("pack")}
	return have


## of() before anyone asks whether the attachments are his (GearShop).
static func raw(t: Dictionary) -> Dictionary:
	var kit := kit_of(t)
	var b := defaults_for(t, kit)
	var have := picked(t)
	if helmet_locked(t):
		have = have.duplicate()
		have.erase("helmet")
	# A paint picked for another regiment's kit doesn't fit the 77th's (the
	# story cast's old 5th Fleet ones, or a regiment that's locked again).
	if have.has("marks") and OUR_PAINTS.has(reg_of(kit)):
		var ok := false
		for m in marks_list(kit, t):
			ok = ok or String(m[0]) == String(have.marks)
		if not ok:
			have = have.duplicate()
			have.erase("marks")
	for k in have:
		if k == "pack":   # older saves: backpack yes/no
			if not have.has("back"):
				b.back = "pack" if have.pack else "none"
		elif b.has(k):
			b[k] = have[k]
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


## Parts his kit's file doesn't have but he wears: the comm box with the aerial
## (tools/bake_back_gear.gd takes it out of the 5th Fleet's file) and the chest
## straps (tools/bake_chest_straps.gd, out of the BARC's). All these files
## have the same skeleton, so they sit and bend the same.
const BACK_GEAR := "res://assets/models/back_gear.scn"
const CHEST_STRAPS := "res://assets/models/chest_straps.scn"
const LAUNCHER := "res://assets/models/rps6_back.scn"   # Whisk's RPS-6, up the right side of his back

static func add_parts(model: Node, b: Dictionary) -> void:
	if b.get("gear", false) and model.find_children("gree_back_gear*", "MeshInstance3D", true, false).is_empty():
		_add(model, BACK_GEAR)
	if b.get("straps", false) and model.find_children("chest_strap*", "MeshInstance3D", true, false).is_empty():
		_add(model, CHEST_STRAPS)
	if kits().get(String(b.get("armour", "")), {}).get("launcher", false):
		_add(model, LAUNCHER)


static func _add(model: Node, path: String) -> void:
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty() or not ResourceLoader.exists(path):
		return
	var part: Node = (load(path) as PackedScene).instantiate()
	var meshes: Array = [part] if part is MeshInstance3D else part.get_children()
	for mi: MeshInstance3D in meshes:
		if mi != part:
			part.remove_child(mi)
			mi.owner = null
		found[0].add_child(mi)
		mi.skeleton = NodePath("..")
	if not part in meshes:
		part.free()


## Is this mesh part of his helmet ("helmet": the bucket and what sits on it)
## or of what's on his back ("back"), in the look b?
static func comes_off(mi: MeshInstance3D, b: Dictionary, part: String) -> bool:
	var n := String(mi.name).to_lower().trim_suffix("_smd")
	if n in HELMETS:
		return part == "helmet"
	if not MESHES.has(n):
		return false
	var rule: Array = MESHES[n]
	if b.get(rule[0]) != rule[1]:
		return false
	return rule.size() > 2 if part == "helmet" else rule[0] in ["back", "gear"]


## Shows and hides the model's parts.
static func apply(model: Node, b: Dictionary) -> void:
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
		elif n == "new_head":
			show = not b.helmet
		elif n.begins_with("fhair"):
			show = not b.helmet and n == b.face
		elif n.contains("hair"):
			show = not b.helmet and n == b.hair
		mi.visible = show
