class_name Cast
extends RefCounted
## The story clones (Casper, Dec 17) and Kaela. Who they are, how they look,
## and where you find them. Their conversations live in talks.gd.

const CAST := {
	"minks": {"name": "Commander Minks", "short": "Cmdr. Minks", "rank": "commander", "role": "327th commander",
		"look": "clone_officer", "col": "e9b824", "start_rel": 20,
		"bio": "Commands the 327th. Cares about every one of his men and keeps an eye on you too. A good bloke."},
	"rook": {"name": "Lieutenant Rook", "short": "Lt. Rook", "rank": "lieutenant", "role": "ARC trooper",
		"look": "clone_arc", "col": "d64545", "start_rel": 0,
		"bio": "ARC. Blunt, brutal, hates the Separatists. Has lost a lot of brothers and has nothing but the war."},
	"hunker": {"name": "Sergeant Hunker", "short": "Sgt Hunker", "rank": "sergeant", "role": "Pilot",
		"look": "clone_pilot", "col": "4f9ae8", "start_rel": 10,
		"bio": "Pilot. Jokes, chaos, and never takes his helmet off. Knows ships better than anyone aboard."},
	"tessek": {"name": "Corporal Tessek", "short": "Cpl Tessek", "rank": "corporal", "role": "Spotter",
		"look": "", "col": "6fd07a", "start_rel": 10,
		"bio": "Never without his macrobinoculars. Sees the droids before they see us."},
	"vale": {"name": "Private Vale", "short": "Pte Vale", "rank": "private", "role": "Command hub",
		"look": "", "col": "9fb4d0", "start_rel": 10,
		"bio": "By the book, every page of it. Runs the hub consoles and keeps Winks on task."},
	"winks": {"name": "Private Winks", "short": "Pte Winks", "rank": "private", "role": "Command hub",
		"look": "", "col": "f08a24", "start_rel": 10,
		"bio": "Wants to be out in the field. Knows he's better at a console. Hates admitting it."},
	"pike": {"name": "Private Pike", "short": "Pte Pike", "rank": "private", "role": "Medic",
		"look": "clone_medic", "col": "ff7070", "start_rel": 15,
		"bio": "Medic. Pulled you out of the stasis pod. Still checks your augments when he thinks you're not looking."},
	"sully": {"name": "Private Sully", "short": "Pte Sully", "rank": "private", "role": "Rifleman",
		"look": "", "col": "b8d36a", "start_rel": 10,
		"bio": "Quiet, steady, and a better shot than he lets on."},
	"torque": {"name": "Private Torque", "short": "Pte Torque", "rank": "private", "role": "Rifleman",
		"look": "", "col": "c8643c", "start_rel": 10,
		"bio": "Fixes anything with a hydrospanner and a bad attitude."},
	"kaela": {"name": "Kaela Venn", "short": "Kaela", "rank": "jedi-commander", "role": "Jedi Knight",
		"look": "jedi", "col": "3fb8a8", "start_rel": 15,
		"bio": "Twi'lek Jedi Knight. Wanted to lead; follows you anyway."},
}

## Where they stand in the command room (hub). Vale and Winks only live here
## after the tutorial.
const HUB := ["minks", "rook", "hunker", "pike", "vale", "winks"]

## The tutorial squad aboard Mixoo-1 (besides you and Kaela).
const TUTORIAL := [
	{"id": "tessek", "num": "CT-5512", "rank": "corporal", "role": "Spotter"},
	{"id": "vale", "num": "CT-2087", "rank": "private", "role": ""},
	{"id": "winks", "num": "CT-3341", "rank": "private", "role": ""},
	{"id": "pike", "num": "CT-8830", "rank": "private", "role": "Medic"},
	{"id": "sully", "num": "CT-6604", "rank": "private", "role": ""},
	{"id": "torque", "num": "CT-7719", "rank": "private", "role": ""},
]
const HUB_ONLY := ["vale", "winks"]   # leave the army after the tutorial

const REL_NAMES := [[0, "Stranger"], [20, "Acquaintance"], [45, "Trusted"], [75, "Brother-in-arms"]]


static func info(id: String) -> Dictionary:
	return CAST.get(id, {})


static func rel_name(v: int) -> String:
	var out: String = REL_NAMES[0][1]
	for e in REL_NAMES:
		if v >= int(e[0]):
			out = e[1]
	return out
