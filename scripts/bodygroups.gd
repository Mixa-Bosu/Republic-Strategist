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
	# Republic High Command (two colours of one model). Not for the regiment.
	"hc_blue": {"label": "High Command (blue)", "file": "clone_high_command", "std": true, "pick": false, "tex": "hc_blue_"},
	"hc_red": {"label": "High Command (red)", "file": "clone_high_command", "std": true, "pick": false, "tex": "hc_red_"},
}

## The kit each class wears unless the player picks another (Casper can change these).
const CLASS_KIT := {
	"arc": "arc", "arf": "arf", "barc": "barc", "pilot": "pilot", "commando": "specops",
	"ordnance": "engineer", "riot": "heavy", "recon": "para",
}

## Which parts each kit's model has. Bool parts are on/off; the rest list their choices.
const KIT_PARTS := {
	"trooper": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "pauldron"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1},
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
	"hc_blue": {"binos": 1, "back": ["none", "pack", "jet", "cody"], "shoulder": ["none", "arc"], "kama": 1, "range": 1,
		"comms": 1, "visor": 1, "pads": 1, "plate": 1, "antenna": 1, "holster": 1},
}

## Armoury labels for the parts.
const LABELS := {
	"binos": "Binoculars", "back": "Back", "shoulder": "Pauldron", "kama": "Kama", "range": "Rangefinder",
	"comms": "Comms", "visor": "Sun visor", "pads": "Helmet pads", "plate": "Rank plate", "antenna": "Arm antenna",
	"holster": "Holsters", "straps": "Chest straps", "chest": "Chest plate", "kilt": "Neck cloth", "pouch": "Ammo pouch",
}
const VALUE_LABELS := {
	"none": "None", "pack": "Pack", "jet": "Jetpack", "cody": "Jump pack", "arc": "ARC",
	"pauldron": "Pauldron", "down": "Down", "up": "Up",
}

## Every key a look can have, with the plain trooper's value.
const DEFAULT := {"armour": "trooper", "helmet": true, "binos": "none", "back": "none", "shoulder": "none",
	"kama": false, "range": "none", "comms": false, "visor": false, "pads": false, "plate": false,
	"antenna": false, "holster": false, "straps": false, "chest": false, "kilt": false, "pouch": false,
	"marks": "none", "hair": "hair", "face": ""}

## Rank markings (Casper's regiment textures, Dec 18): the same colours as the
## tracker's ranks. Texture prefix "unassigned_<value>_" (armor, helmet, pilot).
const MARKS := [["none", "Plain"], ["sgt", "Green (Sgt)"], ["lt", "Blue (Lt)"], ["cpt", "Red (Capt)"], ["com", "Yellow (Cmdr)"]]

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
}


## His kit: the one picked in the Armoury, else from his class.
static func kit_of(t: Dictionary) -> String:
	var picked := String(t.get("body", {}).get("armour", ""))
	if KITS.has(picked):
		return picked
	return CLASS_KIT.get(Classes.of(t), "trooper")


## What the kit's model has (High Command colours share one list).
static func parts(kit: String) -> Dictionary:
	return KIT_PARTS.get("hc_blue" if kit.begins_with("hc_") else kit, KIT_PARTS.trooper)


static func file_of(kit: String) -> String:
	return "res://assets/models/%s.fbx" % String(KITS.get(kit, KITS.trooper).file)


## Texture prefixes to try for a look, most specific first.
static func tex_prefixes(b: Dictionary) -> Array:
	var info: Dictionary = KITS.get(String(b.get("armour", "trooper")), KITS.trooper)
	if info.has("tex"):
		return [String(info.tex), "unassigned_"]
	var marks := String(b.get("marks", "none"))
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
	var std: bool = KITS.get(kit, {}).get("std", false)
	match Classes.of(t):
		"signaller":
			b.back = "pack"; b.antenna = true; b.comms = true
		"spotter":
			b.binos = "down"
		"sniper":
			b.range = "down"; b.visor = true
		"medic", "riot", "ordnance", "commando":
			b.back = "pack"
		"mp":
			b.holster = true
	# Each kit brings its signature gear, whatever his class.
	match kit:
		"arc":
			b.shoulder = "arc"; b.back = "arc"; b.kama = true; b.chest = true; b.holster = true; b.range = "up"
		"arf":
			b.kilt = true; b.holster = true   # pouch waits for its texture
		"barc", "heavy", "para":
			b.straps = true
	# Officer gear by rank (Sergeant and up), heaviest at the top.
	var r := Ranks.order(String(t.get("rank", "private")))
	b.marks = marks_for(String(t.get("rank", "private")))
	if r <= Ranks.order("sergeant"):
		if b.shoulder == "none":
			b.shoulder = "pauldron"
	if r <= Ranks.order("warrant"):
		b.holster = true
	if r <= Ranks.order("2lt") and std:
		b.comms = true
		if b.range == "none":
			b.range = "up"
	if r <= Ranks.order("captain"):
		b.kama = true
	if r <= Ranks.order("major"):
		b.plate = true
		if std:
			b.visor = true
	if r <= Ranks.order("commander"):
		b.antenna = true
		if b.back == "none" or b.back == "pack":
			b.back = "cody"
	# Keep only what the kit's model has (the rest would never show anyway).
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


static func of(t: Dictionary) -> Dictionary:
	var kit := kit_of(t)
	var b := defaults_for(t, kit)
	var have: Dictionary = t.get("body", {})
	var old := String(t.get("kit", ""))   # v0.12 saves: one model per combo
	if have.is_empty() and old != "":
		have = {"helmet": old != "helmetless", "binos": "down" if old.contains("binos_down") else ("up" if old.contains("binos_up") else "none"), "pack": old.contains("pack")}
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


## Shows and hides the model's parts.
static func apply(model: Node, b: Dictionary) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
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
