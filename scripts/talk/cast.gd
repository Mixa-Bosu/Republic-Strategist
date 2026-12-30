class_name Cast
extends RefCounted
## The story clones, all of them Dawnbreaker Company. Who they are, how they
## look, and where you find them. Their conversations live in talks.gd.
##
## They're the 77th Expeditionary Fleet's, in our own paint ("kit" = their 77th
## kit, "paint" = their own textures, "77_<paint>_*.jpg", "body" = the parts on
## it). Some ids are older than the names: Tessek is Cpl Soi, Pike L/Cpl Cider,
## Sully Pte Marker and Torque Pte. Bell (the ids stay, so saves and their talks
## carry over; some old story lines still say the old names).
##
## Everyone has a haircut of his own, for when his helmet comes off in the mess
## hall. Vale's is the regulation one, of course. Hunker never takes his off.
##
## "tag": "C" = lives in the hub, can't be killed, and only comes on the missions
## in ALONG. "CK" = hub and missions; if he dies he leaves the hub and his story
## stays unfinished, and somebody else says what the others' stories need from
## him (Pods.stand_in, Handbooks._from_lockers). "N" = no story of his own, can
## go on missions. tag() is the one to ask: Captain Uro changes his. "safe" = goes
## on missions like a "CK", and still nothing kills him.

const CAST := {
	"minks": {"tag": "C", "name": "Commander Minks", "rank": "commander", "role": "77th Expeditionary Fleet CO",
		"col": "e9b824", "start_rel": 20,
		# His 77th look: blue-grey dome cap, gold fin, kama, sun visor and comms;
		# no chest strap, pauldron or plate.
		"kit": "77_trooper", "paint": "minks",
		"body": {"kama": true, "visor": true, "comms": true, "hair": "hair5_reference", "face": "fhair_beard"},
		"bio": "The 77th Expeditionary Fleet's clone commander: what's left of it. Cares about every one of his men and keeps an eye on you too. A good bloke."},
	"rook": {"tag": "C", "name": "Lieutenant Rook", "rank": "lieutenant", "role": "ARC trooper",
		"col": "d64545", "start_rel": 0,
		# His 77th ARC look: kill tallies on the helmet, the Lt bars on his
		# pauldron, kama, chest plate and holsters, no pack.
		"kit": "77_arc", "paint": "rook",
		"body": {"shoulder": "arc", "kama": true, "chest": true, "holster": true, "hair": "", "face": "fhair3_reference"},
		"bio": "ARC. Blunt, brutal, hates the Separatists. Has lost a lot of brothers and has nothing but the war."},
	"hunker": {"tag": "C", "name": "Sergeant Hunker", "rank": "sergeant", "role": "Pilot",
		"col": "4f9ae8", "start_rel": 10,
		"helmet_locked": true,   # never takes it off (the burn)
		# No pauldron on Hunker, whatever his rank. His 77th pilot helmet has
		# the gold handlebar moustache.
		"kit": "77_pilot", "paint": "hunker",
		"body": {"shoulder": "none"},
		"bio": "Pilot. Jokes, chaos, and never takes his helmet off. Knows ships better than anyone aboard."},
	"tessek": {"tag": "CK", "name": "Corporal Soi", "rank": "corporal", "role": "Rifleman",
		"col": "6fd07a", "start_rel": 10,
		# Soi's look: grey and white helmet with blue and gold panels, the winged
		# dagger on his chest, the soy fish on his left shoulder.
		"kit": "77_trooper", "paint": "soi",
		"body": {"hair": "hair3_reference", "face": "fhair_goatee"},
		"bio": "A transfer from the 212th Attack Battalion: his platoon was disbanded and the Outer Rim needed men. Infantry through and through, and never far from his macrobinoculars."},
	"vale": {"tag": "C", "name": "Private Vale", "rank": "private", "role": "Command hub",
		"col": "9fb4d0", "start_rel": 10,
		"kit": "77_trooper", "paint": "vale", "body": {},   # his V's
		"bio": "By the book, every page of it. Runs the hub consoles and keeps Chime on task."},
	"chime": {"tag": "C", "name": "Private Chime", "rank": "private", "role": "Holonet desk",
		"col": "f08a24", "start_rel": 10,
		# He is the squad's Signaller in battle. His 77th look: his centre stripe
		# in gold round the fin, the bolt on his right shoulder, no sun visor (so
		# no comms either).
		"kit": "77_trooper", "paint": "chime", "body": {"hair": "hair6_reference"},
		"bio": "Wants to be out in the field. Knows he's better at a console. Hates admitting it. Runs the company's holonet desk: how your worlds feel about you is his job. Best mates with Vale since they came out of Kamino together."},
	# (a [C]: he packs the bacta patches, see Pods)
	"pike": {"tag": "C", "name": "Lance Corporal Cider", "rank": "lance", "role": "Medic",
		"col": "ff7070", "start_rel": 15,
		# Pike's mark: the gold visor frame, on the 77th medic's armour.
		"kit": "77_trooper", "paint": "cider", "body": {"hair": "hair4_reference", "face": "fhair1_reference"},
		"bio": "Medic. Pulled you out of the stasis pod. Still checks your augments when he thinks you're not looking."},
	"sully": {"tag": "CK", "name": "Private Marker", "rank": "private", "role": "Rifleman",
		"col": "b8d36a", "start_rel": 10,
		"kit": "77_trooper", "paint": "marker", "body": {"hair": "hair_spike"},
		"bio": "Quiet, steady, and a better shot than he lets on."},
	"torque": {"tag": "CK", "name": "Private Bell", "rank": "private", "role": "Rifleman",
		"col": "c8643c", "start_rel": 10,
		# Both shoulder bells gold, ringed in blue-grey. He is the ordnance man:
		# the RPS-6 where a backpack would be. He takes it off to eat and to
		# sleep, and sits nowhere else. Of our bandolier he has only the vertical
		# strap that holds the RPS-6.
		"kit": "77_trooper", "paint": "bell", "body": {"back": "rocket", "straps": true, "hair": "hair_tail", "face": "fhair_beard"},
		"bio": "Fixes anything with a hydrospanner and a bad attitude."},
}

## Visitors in the hub who aren't Dawnbreaker Company (not in the story menu):
## the High Command liaison officers.
## Their armour is our own paint, a High Command dress uniform: cap-coloured dome
## with the Republic's cog, tunic with a white front and buttons, rank rings on
## the cuffs, a stripe down the thighs, riding boots. Tallis has the sun visor
## and no antenna: it's one or the other, not both.
const GUESTS := {
	"hc_army": {"name": "General Cross", "rank": "marshal", "role": "High Command · Army",
		"kit": "hc_army", "col": "d64545", "start_rel": 0,
		"body": {"shoulder": "arc", "kama": true, "holster": true},
		"bio": "High Command's Army liaison. Sets ground directives. Blunt, measures everything in worlds taken."},
	"hc_navy": {"name": "Commodore Tallis", "rank": "commander", "role": "High Command · Navy",
		"kit": "hc_navy", "col": "4f9ae8", "start_rel": 0,
		"body": {"kama": true, "visor": true},
		"bio": "The Admiralty's liaison. Sets space directives. Dry, precise, counts every ship."},
	# The Admiral of the Bastion, whose regiment the 77th is: plain 77th clone
	# armour and no helmet. His own sheets (77_jorgensen_*) are only grey hair
	# and an older face with grey brows. He only stands in the story scenes.
	"jorgensen": {"name": "Admiral Jorgensen", "rank": "marshal", "role": "The Bastion · 77th Expeditionary Fleet",
		"kit": "77_trooper", "paint": "jorgensen", "col": "d9b25a", "start_rel": 0,
		"body": {"helmet": false, "face": "fhair_beard"},
		"bio": "He raised the 77th and commanded the Bastion. Walked her decks at night and knew every trooper's name."},
	# You, before the capture, when you could still wear armour. No rank in
	# words, badge or paint: it is vague on purpose. No scene shows him yet.
	"hc_you": {"name": "You", "short": "You", "rank": "", "role": "High Command, before the capture",
		"kit": "hc_you", "col": "e9b824", "start_rel": 0,
		"body": {"shoulder": "pauldron", "kama": true, "holster": true, "plate": true},
		"bio": "You, as you were, in your own armour."},
}


## The rest of the 77th's named clones. They rest in the bunk room behind the
## side door; they're not in the story menu and have no chapters of their own
## (Talks.PLOT). Crowe, Plasma, Starrs, Finch and Looker are [CK]: once Anaxes is
## free they're a team you can send (LOOKERS_TEAM), and whoever falls is gone from
## the ship. "joins" = the number of the trooper who is him: he only shows once
## that trooper has arrived (Halves and Dumpling come with the Steadfast, still
## under their old names Vulpes and Husk in the army) and is gone if that trooper
## falls.
## Looks: the 77th's own sheets ("77_<paint>_*.jpg"). Each one's own haircut,
## seen when his helmet is off in the locker room: Crowe a mohawk like a crow's
## crest and stubble, Finch a loud quiff, Looker an officer's slick and a goatee.
const BUNK := {
	# Pte Crowe: crow-black folded wings on both bells, crow-black lower legs
	# and mouth plate.
	"crowe": {"tag": "CK", "name": "Private Crowe", "rank": "private", "role": "Rifleman",
		"col": "8a94a6", "kit": "77_trooper", "paint": "crowe", "body": {"hair": "clone_hair_irok", "face": "fhair1_reference"}},
	# Medic Plasma (xVelken's sheet): blue-grey and gold split helmet with
	# drips, 77TH and the medic roundel on his bells.
	"plasma": {"tag": "CK", "name": "Private Plasma", "rank": "private", "role": "Medic",
		"col": "ff7070", "kit": "77_trooper", "paint": "plasma", "body": {"hair": "hair_long2"}},
	# Cpl Starrs (the 505th's Mel): white glyphs on his stripe, the red brow
	# triangle, and the comm box with Gree's aerial on his back.
	"starrs": {"tag": "CK", "name": "Corporal Starrs", "rank": "corporal", "role": "Signaller",
		"col": "6fd07a", "kit": "77_trooper", "paint": "starrs", "body": {"gear": true, "hair": "hair_gree", "face": "fhair2_reference"}},
	# Cpl Finch: the finch on his temple and bell, painted binoculars up.
	"finch": {"tag": "CK", "name": "Corporal Finch", "rank": "corporal", "role": "ARF Trooper",
		"col": "e9b824", "kit": "77_trooper", "paint": "finch", "body": {"binos": "up", "hair": "clone_hair_elvis"}},
	# Lt Looker: Hagen's officer look with his kama, no pauldron or strap. He
	# has the antenna, Uro the sun visor and helmet comms.
	"looker": {"tag": "CK", "name": "Lieutenant Looker", "rank": "lieutenant", "role": "Officer",
		"col": "4f9ae8", "kit": "77_trooper", "paint": "looker", "body": {"kama": true, "range": "up", "hair": "hair_slick", "face": "fhair_goatee"}},
	# Captain Uro: his sheet in gold and blue-grey, kama, rank plate, sun
	# visor and helmet comms, so no antenna on the helmet (never both), but
	# one on his arm. He is Minks's 2IC and Dawnbreaker Company's commander;
	# Minks commands the 77th. He introduces you to the other regiments. Until
	# you've met them all he is a [C] and only comes on the missions in ALONG;
	# from then on he's a [CK] on your roster (Beside.uro_joins).
	"uro": {"tag": "CK", "safe": true, "name": "Captain Uro", "rank": "captain", "role": "Dawnbreaker Company CO, 2IC",
		"col": "d64545", "kit": "77_trooper", "paint": "uro",
		"body": {"kama": true, "visor": true, "comms": true, "plate": true, "antenna": true, "hair": "hair2_reference", "face": "fhair_stache"}},
	# Later joiners: Vulpes is Pte Halves, Husk Pte Dumpling.
	"halves": {"tag": "CK", "name": "Private Halves", "rank": "private", "role": "Rifleman",
		"col": "c8643c", "kit": "77_trooper", "paint": "halves", "body": {"hair": "hair7_reference"}, "joins": "CT-4417"},
	"dumpling": {"tag": "CK", "name": "Private Dumpling", "rank": "private", "role": "Rifleman",
		"col": "b8d36a", "kit": "77_trooper", "paint": "dumpling", "body": {"hair": "clone_hair_party"}, "joins": "CT-6250"},
}


## Who else you can talk to aboard. Stew is the mess hall's cook, a B1 Pte. Bell
## rewired, and the clones are rude to him. "droid" = his paint
## (assets/models/droid_<droid>_*.jpg).
const STAFF := {
	"stew": {"name": "Stew", "short": "Stew", "rank": "", "role": "Galley droid", "col": "e8cf8a", "start_rel": 10,
		"droid": "cook", "unmet": "Battle droid?!",
		"bio": "Meal unit 573W. A B1 that Bell stripped of its combat programming. The troopers read the number as STEW, and stew is all he makes."},
}


## How a story clone looks right now: his 77th kit and anything you changed in
## the Armoury. Before he's in your army (or after he falls) it's the look from
## his cast sheet. Helmet off if he's in `bare`, unless helmet_on (his helmet
## lying about).
static func look_of(id: String, helmet_on := false) -> String:
	var t: Dictionary = Game.cast_trooper(id)
	if t.is_empty():
		var ci := info(id)
		t = {"cast": id, "rank": String(ci.get("rank", "private")), "role": String(ci.get("role", ""))}
	if bare.has(id) and not helmet_on:
		t = t.duplicate()
		var body: Dictionary = (t.get("body", {}) as Dictionary).duplicate()
		body.helmet = false
		t.body = body
	return TrooperRig.look_for(t)


## Who has his helmet off where you find him (the locker room): his dialogue
## portrait shows him as he stands. Set by the command room.
static var bare := {}

## Who has it off to eat, in the mess hall. Set by CrewMeal.
static var eating := {}

## Who is on duty away from his usual place (id -> where), and talks about
## that: Plasma in the reactor room. Set by the command room.
static var posted := {}


## Where they stand in the command room (hub). Vale and Chime only live here
## after the tutorial. Anyone killed in battle is gone from the hub for good.
const HUB := ["minks", "rook", "hunker", "pike", "vale", "chime", "tessek", "sully", "torque"]

## The tutorial squad aboard Mixoo-1 (besides you). Soi, Bell, Halves and
## Dumpling are the only survivors with you who fight.
const TUTORIAL := [
	{"id": "tessek", "num": "CT-5512", "rank": "corporal", "role": ""},     # infantry, not the ARF trooper class
	{"id": "vale", "num": "CT-2087", "rank": "private", "role": ""},
	{"id": "chime", "num": "CT-3341", "rank": "private", "role": "Signaller"},
	{"id": "torque", "num": "CT-7719", "rank": "private", "role": ""},
	{"id": "halves", "num": "CT-4417", "rank": "private", "role": ""},
	{"id": "dumpling", "num": "CT-6250", "rank": "private", "role": ""},
]
const HUB_ONLY := ["vale", "chime"]   # leave the army after the tutorial
## A detachment takes four (TeamSize): these two wait aboard while the others
## take the outpost. (Chime has to go: the storeroom's lock is his lesson. Vale
## and he leave after it, and Dumpling steps in: Prologue.outpost_won.)
const ABOARD := ["vale", "dumpling"]

## The second team, the [CK]s of the bunk room. They were in the other escape
## pods (Pods) and join you when another regiment has found them; in a campaign
## from before the pods they're ready once Anaxes is free (Prologue.second_team).
## Looker's class is "barc" because he rode speeder bikes before he was an
## officer.
const LOOKERS_TEAM := [
	{"id": "looker", "num": "CT-3058", "rank": "lieutenant", "role": "", "cls": "barc"},
	{"id": "starrs", "num": "CT-5051", "rank": "corporal", "role": "Signaller"},
	{"id": "finch", "num": "CT-7135", "rank": "corporal", "role": "ARF Trooper"},
	{"id": "plasma", "num": "CT-9042", "rank": "private", "role": "Medic"},
	{"id": "crowe", "num": "CT-1183", "rank": "private", "role": ""},
]

## The company they all belong to, part of the 5th Fleet Regiment.
const COMPANY := "Dawnbreaker Company"

## Men of the other regiments you fight beside (beside.gd): who answers the
## call when you land, and who stands on the holotable to thank you. "cls" =
## his class in the fight. Soi's brothers are in the 496th's own paint: the
## corporal has his macrobinoculars up and a backpack, the privates are the
## plain trooper. Hatch, Tread and Gauge are the 38th's tank crew; "marks" = the
## sheets of his own ("38_hatch_*.jpg").
const ALLIES := {
	"piton": {"name": "Corporal Piton", "rank": "corporal", "role": "496th Special Environment Battalion", "col": "c9d2dc", "kit": "496_brothers",
		"body": {"binos": "up", "back": "pack"}},
	"drift": {"name": "Private Drift", "rank": "private", "role": "496th Special Environment Battalion", "cls": "sniper", "col": "c9d2dc", "kit": "496_brothers"},
	"ash": {"name": "Private Ash", "rank": "private", "role": "496th Special Environment Battalion", "cls": "medic", "col": "c9d2dc", "kit": "496_brothers"},
	"hatch": {"name": "Sergeant Hatch", "rank": "sergeant", "role": "38th Armoured Division", "cls": "infantry", "col": "c79a78", "kit": "38_crew", "body": {"marks": "hatch"}},
	"tread": {"name": "Corporal Tread", "rank": "corporal", "role": "38th Armoured Division", "cls": "ordnance", "col": "c79a78", "kit": "38_crew", "body": {"marks": "tread"}},
	"gauge": {"name": "Private Gauge", "rank": "private", "role": "38th Armoured Division", "cls": "mp", "col": "c79a78", "kit": "38_crew", "body": {"marks": "gauge"}},
	# The 91st's, 100th's and 50th's, each with a paint of his own.
	"merrick": {"name": "Sergeant Merrick", "rank": "sergeant", "role": "91st Headhunters Company", "cls": "barc", "col": "d6544f", "kit": "91_rider", "body": {"marks": "merrick", "cross": true}},
	"mellow": {"name": "Sergeant Mellow", "rank": "sergeant", "role": "91st Headhunters Company", "cls": "arc", "col": "d6544f", "kit": "91_ace",
		"body": {"marks": "mellow", "shoulder": "arc", "back": "arc", "kama": true, "chest": true, "holster": true}},
	"crash": {"name": "Private Crash", "rank": "private", "role": "91st Headhunters Company", "cls": "ordnance", "col": "d6544f", "kit": "91_man", "body": {"marks": "crash", "back": "pack"}},
	"deuce": {"name": "Sergeant Deuce", "rank": "sergeant", "role": "100th Clone Company", "cls": "infantry", "col": "c9ced6", "kit": "100_man", "body": {"marks": "deuce", "antenna": true}},
	"ante": {"name": "Private Ante", "rank": "private", "role": "100th Clone Company", "cls": "infantry", "col": "c9ced6", "kit": "100_man", "body": {"marks": "ante"}},
	"mixa": {"name": "Sergeant Mixa", "rank": "sergeant", "role": "50th Saberjowl Regiment", "cls": "signaller", "col": "a9b45c", "kit": "50_man", "body": {"marks": "mixa", "gear": true}},
	"whisk": {"name": "Corporal Whisk", "rank": "corporal", "role": "50th Saberjowl Regiment", "cls": "ordnance", "col": "a9b45c", "kit": "50_man", "body": {"marks": "whisk", "straps": true, "back": "rocket"}},
	# (the 50th have a Bell of their own)
	"bell50": {"name": "Private Bell", "rank": "private", "role": "50th Saberjowl Regiment", "cls": "arf", "col": "a9b45c", "kit": "50_man",
		"body": {"marks": "bell", "binos": "up", "back": "pack"}},
	# Miasma Company of the 83rd, the regiment most involved with the 77th.
	# Creed's split armour is one stroke for every man he lost, Hex's
	# triangles one for every gas leak he walked out of.
	"creed": {"name": "Lieutenant Creed", "rank": "lieutenant", "role": "83rd Chemical Warfare Regiment", "cls": "infantry", "col": "c8f52a", "kit": "83_man",
		"body": {"marks": "creed", "back": "radio", "visor": true, "antenna": true}},
	"hex": {"name": "Sergeant Hex", "rank": "sergeant", "role": "83rd Chemical Warfare Regiment", "cls": "arc", "col": "c8f52a", "kit": "83_ace",
		"body": {"marks": "hex", "back": "radio", "shoulder": "arc", "kama": true, "chest": true, "holster": true}},
	"litmus": {"name": "Corporal Litmus", "rank": "corporal", "role": "83rd Chemical Warfare Regiment", "cls": "infantry", "col": "c8f52a", "kit": "83_man",
		"body": {"marks": "litmus", "back": "radio"}},
	"acrid": {"name": "Lance Corporal Acrid", "rank": "lance", "role": "83rd Chemical Warfare Regiment", "cls": "infantry", "col": "c8f52a", "kit": "83_man",
		"body": {"marks": "acrid", "back": "radio"}},
	# The fifth of them. He never takes the cloth off. Nothing he wears came
	# as a set, and every patch on his poncho is off somebody else's.
	"moth": {"name": "Lance Corporal Moth", "rank": "lance", "role": "83rd Chemical Warfare Regiment", "cls": "infantry", "col": "c8f52a", "kit": "83_man",
		"poncho_locked": true,   # never takes it off
		"body": {"marks": "moth", "back": "radio", "poncho": true, "cloth": "moth"}},
	# The scar over his eye is Soi's kind. Very capable, very kind and a good
	# artist: he does most of the men's paintjobs, and LaatSkins.miasma is his
	# work too, signed. He's proud of it.
	"flamsley": {"name": "Private Flamsley", "rank": "private", "role": "83rd Chemical Warfare Regiment", "cls": "infantry", "col": "c8f52a", "kit": "83_man",
		"body": {"marks": "flamsley", "back": "radio"}},
}

## Miasma Company, the six of the 83rd you deal with.
const MIASMA := ["creed", "hex", "litmus", "acrid", "moth", "flamsley"]

## The regiments' commanders, on the channel Chime opens for you
## (contacts.gd, regiment_office.gd). Bulwark is cheerful and loves the tanks
## more than the men, nothing is ever cold enough for Greystar, Talon only ever
## gives a name and a place, and Myre has done it all and won't talk about it.
## The paints: the 38th's and 50th's commander, the 91st's BARC commander, and
## Greystar's own ("496_greystar_*.jpg").
const COMMANDERS := {
	"bulwark": {"name": "Commander Bulwark", "rank": "commander", "role": "38th Armoured Division", "look": "", "col": "c79a78", "kit": "38_trooper",
		"body": {"marks": "cmd", "shoulder": "pauldron", "kama": true, "plate": true, "straps": false, "cross": true, "range": "up",
			"visor": false, "comms": false, "antenna": false, "holster": false}},
	"greystar": {"name": "Commander Greystar", "rank": "commander", "role": "496th Special Environment Battalion", "look": "", "col": "c9d2dc", "kit": "496_brothers",
		"body": {"marks": "greystar", "back": "cody", "shoulder": "pauldron", "kama": true, "plate": true, "holster": true}},
	"talon": {"name": "Commander Talon", "rank": "commander", "role": "91st Headhunters Company", "look": "", "col": "d6544f", "kit": "91_rider",
		"body": {"marks": "cmd", "shoulder": "pauldron", "kama": true, "plate": true, "cross": true}},
	"myre": {"name": "Commander Myre", "rank": "commander", "role": "50th Saberjowl Regiment", "look": "", "col": "a9b45c", "kit": "50_man",
		"body": {"marks": "cmd", "back": "pack", "shoulder": "pauldron", "kama": true, "visor": true, "comms": true, "pads": true, "plate": true}},
}

## Men who are only in your memories (story/chip/memory_*.txt): never on the
## roster, no name of their own.
const REMEMBERED := {
	"guardsman": {"name": "Coruscant Guard", "short": "Guard", "rank": "private", "role": "Coruscant Guard", "cls": "mp", "col": "d64545", "kit": "cg_man", "body": {"holster": true}},
	# Sergeant Hunker's memory of the gun deck (story/side/hunker_fire.txt): he
	# was a corporal, and had a moustache you could hang a helmet on (Handlebar).
	"young_hunker": {"name": "Corporal Hunker", "rank": "corporal", "role": "Gunner", "col": "4f9ae8", "kit": "trooper",
		"body": {"helmet": false, "hair": "hair4_reference", "face": ""}},
	"young_wick": {"name": "Private Wick", "short": "Wick", "rank": "private", "role": "Gunner", "col": "8fd3c8", "kit": "trooper",
		"body": {"helmet": false, "hair": "hair3_reference", "face": ""}},
	"starch": {"name": "Lieutenant Starch", "rank": "lieutenant", "role": "Gunnery officer", "col": "d9c07a", "kit": "trooper",
		"body": {"helmet": false, "hair": "hair_slick", "face": "", "shoulder": "pauldron", "kama": true}},
}

## The men who aren't on your roster but come along on a mission, and which ones:
## "beside_<regiment>" (the calls for help) and "emberwake" (boarding her). He takes one of the
## places on the field and fights under your orders, but no XP, no record,
## and if he goes down he is only knocked out. Once Uro is on your roster you
## bring him yourself. While he is missing (Pods) Lt. Rook goes on those in
## COVERS for him.
const COVERS := ["beside_38", "emberwake", "ember_relay"]
const ALONG := {"uro": ["beside_38", "beside_50", "emberwake", "ember_relay"], "rook": ["beside_100"]}
const ALONG_PERKS := {"uro": ["inf_drilled", "inf_fire_move", "inf_suppress", "inf_hold"],   # (a captain has all four steps, and so has a lieutenant)
	"rook": ["arc_lead", "arc_ready", "arc_run", "arc_untouch"]}
const ALONG_CLASS := {"rook": "arc"}   # everyone else fights as infantry

const REL_NAMES := [[0, "Stranger"], [20, "Acquaintance"], [45, "Trusted"], [75, "Brother-in-arms"]]
## How well you have to know one of the crew before he tells you his story.
## STORY_REL: the first chapter after his hello. MISSION_REL: the mission that is
## his own.
const STORY_REL := 20
const MISSION_REL := 30


## Does he know you well enough for that? A man who isn't here any more can't
## get to know you better: whoever speaks for him doesn't wait.
static func close_enough(id: String, need: int) -> bool:
	return gone(id) or Game.rel(id) >= need


## Who comes along on this mission, as troopers for the battle.
static func along(mission: String) -> Array:
	var out := []
	for id in ALONG:
		var on: Array = ALONG[id] + (COVERS if id == "rook" and Pods.missing("uro") else [])
		if mission in on and tag(id) == "C" and not Pods.missing(id):
			out.append(guest(id))
	return out


## What a story can ask: [jump_if alive_soi no ...], for every "CK", and
## [jump_if brig no ...]: is there one aboard?
static func set_flags() -> void:
	Game.flags.brig = "yes" if Brig.built() else "no"
	for id in CAST.keys() + BUNK.keys():
		if info(id).get("tag", "") == "CK":
			Game.flags["alive_" + surname(id).to_lower()] = "no" if Game.cast_dead(id) else "yes"


## Not here any more: he has fallen, or nobody knows where he is (Pods).
static func gone(id: String) -> bool:
	if Aboard.is_man(id):
		return Aboard.trooper(id).is_empty()
	return Game.cast_dead(id) or Pods.missing(id)


## Off the ship for now: on an errand (Envoy), on a world's defence or aboard
## another ship (Aboard).
static func away(id: String) -> bool:
	return Envoy.away(id) or Aboard.off(id)


## His name without the rank, as it stands on a roster ("Lance Corporal
## Cider" is "Cider").
static func surname(id: String) -> String:
	return _last(String(info(id).get("name", id)))


static func _last(full: String) -> String:
	return full.get_slice(" ", full.get_slice_count(" ") - 1)


## A [C] as a trooper for one battle.
static func guest(id: String) -> Dictionary:
	var ci := info(id)
	return {"cast": id, "name": surname(id), "rank": String(ci.rank), "role": "", "cls": String(ALONG_CLASS.get(id, "infantry")),
		"perks": ALONG_PERKS.get(id, []).duplicate(), "uid": -3200 - BUNK.keys().find(id), "ally": true, "unit": COMPANY}


## "Capt Uro goes with them." for a mission's orders ("" = nobody does).
static func along_line(mission: String) -> String:
	var names := along(mission).map(func(t): return String(info(String(t.cast)).short))
	return "" if names.is_empty() else "%s %s with them." % [" and ".join(names), "goes" if names.size() == 1 else "go"]


## His letter for today: "C", "CK", "N" or "" (not one of the 77th's). A "CK"
## who still has to introduce you to somebody is a "C" until he has.
static func tag(id: String) -> String:
	var t := String(info(id).get("tag", ""))
	return "C" if t == "CK" and Beside.needs(id) else t


## Is he one of those nothing in the game may kill? (every [C], and Captain Uro)
static func safe(t: Dictionary) -> bool:
	return stays(t) or bool(info(String(t.get("cast", ""))).get("safe", false))


## Is he a [C], who stays aboard but for the missions in ALONG?
static func stays(t: Dictionary) -> bool:
	return tag(String(t.get("cast", ""))) == "C"


## Whose card a trooper of yours has: one of the crew, or one of the other
## regiments' men who is only aboard to try out (the dev menu: "tries").
## "" = nobody the story knows.
static func id_in(t: Dictionary) -> String:
	var id := String(t.get("cast", ""))
	return id if id != "" else String(t.get("tries", ""))


## His card. "short" (how he's named over his head and in the lists: "Capt.
## Uro") is written here from his full name, so every rank is spelled the same
## way (Ranks.shorten); only a man with an odd one has it on his card.
static func info(id: String) -> Dictionary:
	if Aboard.is_man(id):
		return Aboard.card(id)
	if Envoy.promoted(id):
		return _promoted(id)
	if _cards.has(id):
		return _cards[id]
	var card: Dictionary = CAST.get(id, GUESTS.get(id, BUNK.get(id, STAFF.get(id, ALLIES.get(id, COMMANDERS.get(id, REMEMBERED.get(id, {})))))))
	if card.is_empty():
		return card
	if not card.has("short"):
		card = card.duplicate()
		card.short = Ranks.shorten(String(card.name))
		card.make_read_only()
	_cards[id] = card
	return card


static var _cards := {}


## Do you know his name? Everybody is called Trooper until you've talked to him
## and found it out. Minks gave his in the opening; High Command call in by name.
static func known(id: String) -> bool:
	return id == "minks" or Aboard.is_man(id) or GUESTS.has(id) or ALLIES.has(id) and (not id in MIASMA or miasma_met()) or COMMANDERS.has(id) or REMEMBERED.has(id) or Game.met.has("_all") or Game.met.has(id)


## The 83rd are strangers until Creed says who they are, by the wreck on
## Christophsis (a save from after that: he has).
static func miasma_met() -> bool:
	return String((Game.sides.get("veteran", {}) as Dictionary).get("step", "")) in ["docket", "stamp", "general"]


## His name as you know it: "Trooper" until he (or a mate) has told you.
static func name_of(id: String) -> String:
	return String(info(id).get("name", id)) if known(id) else String(info(id).get("unmet", "Trooper"))


static func short_of(id: String) -> String:
	return String(info(id).get("short", id)) if known(id) else String(info(id).get("unmet", "Trooper"))


## Now you know their names.
static func meet(ids: Array) -> void:
	for id in ids:
		Game.met[String(id)] = true
	Game.queue_save()


## Chime after Minks's field promotion: Lance Corporal, holonet and requisitions.
static func _promoted(id: String) -> Dictionary:
	var d: Dictionary = CAST[id].duplicate()
	d.rank = "lance"
	d.name = "Lance Corporal " + _last(String(d.name))
	d.short = Ranks.shorten(String(d.name))
	d.role = "Holonet & requisitions"
	d.bio = String(d.bio) + " Field-promoted by Commander Minks to go and ask Coruscant for ships. Came back running the company's holonet broadcasts."
	return d


static func rel_name(v: int) -> String:
	var out: String = REL_NAMES[0][1]
	for e in REL_NAMES:
		if v >= int(e[0]):
			out = e[1]
	return out
