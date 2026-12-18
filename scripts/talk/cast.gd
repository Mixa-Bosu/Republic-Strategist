class_name Cast
extends RefCounted
## The story clones (Casper, Dec 17): all of them Dawnbreaker Company, 5th Fleet Regiment (Casper, Dec 18: rebranded from the 327th Star Corps). Who they are, how they look,
## and where you find them. Their conversations live in talks.gd.

const CAST := {
	"minks": {"name": "Commander Minks", "short": "Cmdr. Minks", "rank": "commander", "role": "Dawnbreaker Company CO",
		"look": "clone_officer", "col": "e9b824", "start_rel": 20,
		# His known look: sun visor and kama (no jump pack or antenna). Casper
		# (Dec 18, v0.40.1): no pauldron and no commander's chest plate either.
		"body": {"range": "none", "comms": false, "antenna": false, "back": "none", "shoulder": "none", "plate": false},
		"bio": "Commands Dawnbreaker Company, 5th Fleet Regiment: what's left of it. Cares about every one of his men and keeps an eye on you too. A good bloke."},
	"rook": {"name": "Lieutenant Rook", "short": "Lt. Rook", "rank": "lieutenant", "role": "ARC trooper",
		"look": "clone_arc", "col": "d64545", "start_rel": 0,
		# Casper (Dec 18, v0.34): the ARC helmet paint.
		"body": {"marks": "arc"},
		"bio": "ARC. Blunt, brutal, hates the Separatists. Has lost a lot of brothers and has nothing but the war."},
	"hunker": {"name": "Sergeant Hunker", "short": "Sgt Hunker", "rank": "sergeant", "role": "Pilot",
		"look": "clone_pilot", "col": "4f9ae8", "start_rel": 10,
		"helmet_locked": true,   # never takes it off (the burn)
		# Casper (Dec 18): no pauldron on Hunker, whatever his rank.
		"body": {"shoulder": "none"},
		"bio": "Pilot. Jokes, chaos, and never takes his helmet off. Knows ships better than anyone aboard."},
	"tessek": {"name": "Corporal Tessek", "short": "Cpl Tessek", "rank": "corporal", "role": "Spotter",
		"look": "clone_arf", "col": "6fd07a", "start_rel": 10,
		# Casper (Dec 18, v0.40.1): no pistol holsters on Tessek.
		"body": {"holster": false},
		"bio": "Never without his macrobinoculars. Sees the droids before they see us."},
	"vale": {"name": "Private Vale", "short": "Pte Vale", "rank": "private", "role": "Command hub",
		"look": "", "col": "9fb4d0", "start_rel": 10,
		"body": {"marks": "markfive"},   # Casper (Dec 18, v0.39.2-3): the Roman V helmet
		"bio": "By the book, every page of it. Runs the hub consoles and keeps Chime on task."},
	"chime": {"name": "Private Chime", "short": "Pte Chime", "rank": "private", "role": "Holonet desk",
		"look": "", "col": "f08a24", "start_rel": 10,
		# Casper (Dec 18): the dome stripe helmet (v0.39.3), and Commander Gree's
		# back gear with its aerial, "since hes a signaller" (v0.40.1). He is the
		# squad's Signaller in battle now (v0.42): the Gree gear is his kit, so
		# the class's usual pack, arm aerial and visor stay off.
		"body": {"marks": "markstripe", "gear": true, "back": "none", "antenna": false, "comms": false, "visor": false},
		"bio": "Wants to be out in the field. Knows he's better at a console. Hates admitting it. Runs the company's holonet desk: how your worlds feel about you is his job."},
	"pike": {"name": "Private Pike", "short": "Pte Pike", "rank": "private", "role": "Medic",
		"look": "clone_medic", "col": "ff7070", "start_rel": 15,
		"body": {"marks": "medicvisor"},   # Casper (Dec 18, v0.39.3): the visor frame, over his medic paint
		"bio": "Medic. Pulled you out of the stasis pod. Still checks your augments when he thinks you're not looking."},
	"sully": {"name": "Private Sully", "short": "Pte Sully", "rank": "private", "role": "Rifleman",
		"look": "", "col": "b8d36a", "start_rel": 10,
		"bio": "Quiet, steady, and a better shot than he lets on."},
	"torque": {"name": "Private Torque", "short": "Pte Torque", "rank": "private", "role": "Rifleman",
		"look": "", "col": "c8643c", "start_rel": 10,
		"bio": "Fixes anything with a hydrospanner and a bad attitude."},
}

## Visitors in the hub who aren't Dawnbreaker Company (not in the story menu):
## the High Command liaison officers (Casper picked directives, Dec 18).
## Names are placeholders until Casper renames them.
const GUESTS := {
	"hc_army": {"name": "Marshal Commander Cross", "short": "Mshl Cmdr Cross", "rank": "marshal", "role": "High Command · Army",
		"look": "hc_red", "col": "d64545", "start_rel": 0,
		"body": {"shoulder": "arc", "kama": true, "holster": true, "back": "none", "range": "none", "visor": false, "antenna": false},
		"bio": "High Command's Army liaison. Sets ground directives. Blunt, measures everything in worlds taken."},
	"hc_navy": {"name": "Commodore Tallis", "short": "Cmdre Tallis", "rank": "commander", "role": "High Command · Navy",
		"look": "hc_blue", "col": "4f9ae8", "start_rel": 0,
		"body": {"shoulder": "arc", "kama": true, "holster": true, "back": "none", "comms": true, "visor": true, "range": "up", "antenna": false},
		"bio": "The Admiralty's liaison. Sets space directives. Dry, precise, counts every ship."},
}


## How a story clone looks right now (v0.25): his 5th Fleet kit (v0.37), his rank's gear and
## anything you changed in the Armoury. Before he's in your army (or after he
## falls) it's the look from his cast sheet.
static func look_of(id: String) -> String:
	var t: Dictionary = Game.cast_trooper(id)
	if t.is_empty():
		var ci := info(id)
		t = {"cast": id, "rank": String(ci.get("rank", "private")), "role": String(ci.get("role", ""))}
	return TrooperRig.look_for(t)


## Where they stand in the command room (hub). Vale and Chime only live here
## after the tutorial. Anyone killed in battle is gone from the hub for good.
const HUB := ["minks", "rook", "hunker", "pike", "vale", "chime", "tessek", "sully", "torque"]

## The tutorial squad aboard Mixoo-1 (besides you).
const TUTORIAL := [
	{"id": "tessek", "num": "CT-5512", "rank": "corporal", "role": "Spotter"},
	{"id": "vale", "num": "CT-2087", "rank": "private", "role": ""},
	{"id": "chime", "num": "CT-3341", "rank": "private", "role": "Signaller"},   # Casper (Dec 18): "hes a signaller"
	{"id": "pike", "num": "CT-8830", "rank": "private", "role": "Medic"},
	{"id": "sully", "num": "CT-6604", "rank": "private", "role": ""},
	{"id": "torque", "num": "CT-7719", "rank": "private", "role": ""},
]
const HUB_ONLY := ["vale", "chime"]   # leave the army after the tutorial

## The company they all belong to (we named it; Casper, Dec 18: it's the 5th Fleet Regiment's).
const COMPANY := "Dawnbreaker Company"

const REL_NAMES := [[0, "Stranger"], [20, "Acquaintance"], [45, "Trusted"], [75, "Brother-in-arms"]]


static func info(id: String) -> Dictionary:
	if Envoy.promoted(id):
		return _promoted(id)
	return CAST.get(id, GUESTS.get(id, {}))


## Chime after Minks's field promotion (Casper, Dec 18): Lance Corporal,
## holonet and requisitions.
static func _promoted(id: String) -> Dictionary:
	var d: Dictionary = CAST[id].duplicate()
	var surname := String(d.name).get_slice(" ", String(d.name).get_slice_count(" ") - 1)
	d.rank = "lance"
	d.name = "Lance Corporal " + surname
	d.short = "L/Cpl " + surname
	d.role = "Holonet & requisitions"
	d.bio = String(d.bio) + " Field-promoted by Commander Minks to go and ask Coruscant for ships. Came back running the company's holonet broadcasts."
	return d


static func rel_name(v: int) -> String:
	var out: String = REL_NAMES[0][1]
	for e in REL_NAMES:
		if v >= int(e[0]):
			out = e[1]
	return out
