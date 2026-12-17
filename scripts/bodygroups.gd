class_name Bodygroups
extends RefCounted
## Garry's Mod style bodygroups for the unassigned trooper (Casper, Dec 17).
## His one model (clone_unassigned_all.fbx) holds every attachment as its own
## mesh; we show the ones a clone has picked and hide the rest.
## A clone's choice lives in trooper["body"] and is saved with the campaign.

const DEFAULT := {"helmet": true, "binos": "none", "pack": false, "hair": "hair", "face": ""}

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


static func of(t: Dictionary) -> Dictionary:
	var b := DEFAULT.duplicate()
	var have: Dictionary = t.get("body", {})
	var kit := String(t.get("kit", ""))   # v0.12 saves: one model per combo
	if have.is_empty() and kit != "":
		have = {"helmet": kit != "helmetless", "binos": "down" if kit.contains("binos_down") else ("up" if kit.contains("binos_up") else "none"), "pack": kit.contains("pack")}
	for k in have:
		b[k] = have[k]
	return b


## A short text key for a set of choices (also keys the Armoury's headshot cache).
static func encode(b: Dictionary) -> String:
	return "h%d|b%s|p%d|r%s|f%s" % [1 if b.helmet else 0, b.binos, 1 if b.pack else 0, b.hair, b.face]


static func decode(code: String) -> Dictionary:
	var b := DEFAULT.duplicate()
	for part in code.split("|"):
		if part.length() < 1:
			continue
		var v := part.substr(1)
		match part[0]:
			"h": b.helmet = v == "1"
			"b": b.binos = v
			"p": b.pack = v == "1"
			"r": b.hair = v
			"f": b.face = v
	return b


## Shows and hides the model's parts.
static func apply(model: Node, b: Dictionary) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name).to_lower().trim_suffix("_smd")
		var show := true
		if n == "helmet":
			show = b.helmet
		elif n == "helmet_binos_down":
			show = b.helmet and b.binos == "down"
		elif n == "helmet_binos_up":
			show = b.helmet and b.binos == "up"
		elif n == "backpack":
			show = b.pack
		elif n == "new_head":
			show = not b.helmet
		elif n.begins_with("fhair"):
			show = not b.helmet and n == b.face
		elif n.contains("hair"):
			show = not b.helmet and n == b.hair
		mi.visible = show
