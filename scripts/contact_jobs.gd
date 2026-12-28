class_name ContactJobs
extends RefCounted
## The work the four commanders have for you (contacts.gd). Casper, Dec 23:
## "I want there to literally be two types of missions that are given, the
## commanders could give you a mission where they want you to command it, and
## they could give you another one where they just need to borrow some men for
## a few days". And which regiment does what: "I'd like all armoured type
## things to be linked to jobs with the 38th", the 496th where the weather is
## at its worst, the 91st scouting, ambushes and "droid commanders and high
## profile targets", the 50th jungles, swamps and "long dismounted tasks".
##
## COMMAND: a ground fight you lead, with two of their men along. "mission" is
## its Mission.KINDS row and "own" what it says and does differently; "men" who
## comes (Cast.ALLIES), "captive" who has to be freed; "tank" = a TX-130 of
## theirs stands with you; "storm" = the weather is the enemy too; "quiet" =
## the droids don't know you're coming; "boss" = a droid commander; "wet" =
## only on a jungle or swamp world. "foes" goes on top of what any fight has.
##
## BORROW: they take some of your men for some turns. "best" = the classes that
## do it well (less risk), "risk" = the odds that a man comes home hurt.

const COMMAND := {
	"38": [
		{"id": "column", "title": "Column escort", "icon": "tank", "mission": "clear", "tank": true, "men": ["hatch", "tread"], "foes": 1,
			"own": {"title": "Column escort", "cols": 24, "rows": 13, "brief": "Objective: Neutralise all hostiles", "won": "Road open, column through", "lost": "Column stopped", "pay": {"credits": 90, "supplies": 20}},
			"say": "I've a column that wants to go through {world}, sir, and droids sat on the road. Would you take the front? You'll have one of my TX-130s. Her name's Duchess. Do bring her back."},
		{"id": "crew", "title": "Crew rescue", "icon": "med", "mission": "rescue", "men": ["hatch", "gauge"], "captive": "tread", "foes": 0,
			"own": {"title": "Crew rescue", "prisoner_name": "Tread", "brief": "Objective: Free Tread, extract detachment", "won": "Tank crew aboard", "lost": "Tank crew lost", "pay": {"credits": 60, "supplies": 30}},
			"say": "We've a crew stuck on {world}, sir. The tank's fine, thank goodness. The droids have only got the corporal. I'd still like him back, if you'd lead it."},
		{"id": "city", "title": "City assault", "icon": "city", "mission": "streets", "tank": true, "men": ["hatch", "gauge"], "foes": -3,
			"own": {"title": "City assault", "brief": "Objective: Destroy droid tanks", "won": "Streets taken", "lost": "Droid tanks hold the streets", "pay": {"credits": 120, "supplies": 30}},
			"say": "Droid tanks in the streets on {world}, sir. Ugly things. No lines at all. I'll give you a proper one to park next to them. Will you command?"},
	],
	"496": [
		{"id": "patrol", "title": "Lost patrol", "icon": "med", "mission": "rescue", "storm": true, "men": ["piton", "drift"], "captive": "ash", "foes": 0,
			"own": {"title": "Lost patrol", "prisoner_name": "Ash", "brief": "Objective: Free Ash, extract detachment", "won": "Patrol found", "lost": "Patrol lost", "pay": {"credits": 60, "supplies": 30}},
			"say": "A patrol of mine is missing on {world}, General. There's a storm on. A light one. The droids found my medic first. I'd be obliged if you led the search."},
		{"id": "ridge", "title": "Ridge defence", "icon": "shield", "mission": "hold", "storm": true, "men": ["piton", "drift"], "foes": 0,
			"own": {"title": "Ridge defence", "rounds": 7, "zone_name": "Ridge", "goal": "Hold ridge", "brief": "Objective: Hold ridge", "won": "Ridge held", "lost": "Ridge lost", "pay": {"credits": 80, "supplies": 30}},
			"say": "We hold a ridge on {world}. The droids would like it. The weather is on nobody's side. Would you take command up there, sir? Bring a scarf, if you must."},
		{"id": "guns", "title": "Guns in the storm", "icon": "target", "mission": "cannon", "storm": true, "men": ["ash", "drift"], "foes": 0,
			"own": {"title": "Guns in the storm", "brief": "Objective: Destroy both cannons with charges", "won": "Cannons destroyed", "lost": "Cannons still firing", "pay": {"credits": 130}},
			"say": "Two cannons on {world}, General. They only stop firing when their barrels freeze, and it's never that cold. I'd like you to lead the charge party."},
	],
	"91": [
		{"id": "target", "title": "Assassination", "icon": "target", "mission": "general", "quiet": true, "boss": true, "men": ["mellow", "merrick"], "foes": -1,
			"own": {"title": "Assassination", "brief": "Objective: Eliminate {boss}", "won": "{boss} destroyed", "lost": "{boss} got away", "pay": {"credits": 140}},
			"say": "{boss}. {world}."},
		{"id": "post", "title": "Listening post", "icon": "eye", "mission": "power", "quiet": true, "men": ["mellow", "crash"], "foes": -1,
			"own": {"title": "Listening post", "brief": "Objective: Shut down 3 generators unseen", "won": "Listening post dark", "lost": "Listening post still on", "pay": {"credits": 90}},
			"say": "Listening post. {world}. ...It should stop listening."},
		{"id": "ambush", "title": "Ambush", "icon": "bolt", "mission": "clear", "quiet": true, "men": ["merrick", "crash"], "foes": 1,
			"own": {"title": "Ambush", "brief": "Objective: Neutralise all hostiles", "won": "Patrol destroyed", "lost": "Patrol got through", "pay": {"credits": 100}},
			"say": "Droid patrol. {world}. They take the same road every day."},
	],
	"50": [
		{"id": "march", "title": "Long march", "icon": "arrow", "mission": "clear", "men": ["mixa", "bell50"], "foes": 2,
			"own": {"title": "Long march", "cols": 26, "rows": 15, "sites": [{"x": [0.25, 0.6]}, {"x": [0.55, 1.0]}], "hills": 3, "posts": 6,
				"brief": "Objective: Neutralise all hostiles", "won": "Route clear", "lost": "Route still held", "pay": {"credits": 100, "supplies": 20}},
			"say": "Route on {world} needs clearing. No road, no lift. You walk in and you walk out. I'd sooner you led it than anyone, sir."},
		{"id": "swamp", "title": "Guns in the mud", "icon": "target", "mission": "cannon", "wet": true, "men": ["whisk", "mixa"], "foes": 0,
			"own": {"title": "Guns in the mud", "brief": "Objective: Destroy both cannons with charges", "won": "Cannons sunk", "lost": "Cannons still firing", "pay": {"credits": 130}},
			"say": "Two guns in a swamp on {world}. Nothing on wheels gets near them. We've done this one before. Would you take it, sir?"},
		{"id": "crossing", "title": "Hold the crossing", "icon": "shield", "mission": "hold", "men": ["whisk", "bell50"], "foes": 1,
			"own": {"title": "Hold the crossing", "rounds": 8, "zone_name": "Crossing", "goal": "Hold crossing", "brief": "Objective: Hold crossing", "won": "Crossing held", "lost": "Crossing lost", "pay": {"credits": 90, "supplies": 30}},
			"say": "There's a crossing on {world}. My lot are two days out, walking. Somebody has to sit on it until then. It'll be wet."},
		{"id": "squad", "title": "Lost squad", "icon": "med", "mission": "rescue", "men": ["mixa", "bell50"], "captive": "whisk", "foes": 0,
			"own": {"title": "Lost squad", "prisoner_name": "Whisk", "brief": "Objective: Free Whisk, extract detachment", "won": "Squad found", "lost": "Squad lost", "pay": {"credits": 70, "supplies": 20}},
			"say": "The droids have one of mine on {world}. He'll be all right, he's had worse. I'd like him back before he gets bored."},
	],
}

## A regiment that has stopped calling is in trouble and hasn't asked. You go
## anyway, and it's settled.
const FAVOUR := {
	"38": {"id": "favour", "title": "Uninvited help", "icon": "tank", "mission": "hold", "men": ["hatch", "gauge"], "foes": 2,
		"own": {"title": "Uninvited help", "landmark": "dead_tank", "rounds": 8, "zone_name": "Tank position", "goal": "Hold tank position", "brief": "Objective: Hold tank position", "won": "Crew and tank safe", "lost": "Tank lost", "pay": {}}},
	"496": {"id": "favour", "title": "Uninvited help", "icon": "shield", "mission": "hold", "storm": true, "men": ["piton", "ash"], "foes": 2,
		"own": {"title": "Uninvited help", "rounds": 8, "zone_name": "Ridge", "goal": "Hold ridge", "brief": "Objective: Hold ridge", "won": "Ridge held", "lost": "Ridge lost", "pay": {}}},
	"91": {"id": "favour", "title": "Uninvited help", "icon": "med", "mission": "rescue", "men": ["merrick", "mellow"], "captive": "crash", "foes": 2,
		"own": {"title": "Uninvited help", "prisoner_name": "Crash", "brief": "Objective: Free Crash, extract detachment", "won": "Scout free", "lost": "Scout lost", "pay": {}}},
	"50": {"id": "favour", "title": "Uninvited help", "icon": "med", "mission": "rescue", "men": ["whisk", "bell50"], "captive": "mixa", "foes": 2,
		"own": {"title": "Uninvited help", "prisoner_name": "Mixa", "brief": "Objective: Free Mixa, extract detachment", "won": "Squad free", "lost": "Squad lost", "pay": {}}},
}

const BORROW := {
	"38": [
		{"id": "guard", "title": "Tank guard", "icon": "tank", "men": 3, "turns": 6, "best": ["infantry", "mp"], "risk": 0.25,
			"say": "I'm short of men to walk beside the tanks, sir. They will wander off. The men, I mean. Could I borrow three of yours?"},
		{"id": "repair", "title": "Repair crew", "icon": "wrench", "men": 2, "turns": 5, "best": ["ordnance"], "risk": 0.1,
			"say": "Two of the ladies have blown a repulsor, sir. Could you spare me two men who know which end of a spanner to hold?"},
		{"id": "sweep", "title": "City sweep", "icon": "city", "men": 4, "turns": 8, "best": ["mp", "infantry"], "risk": 0.3,
			"say": "We've taken a city, sir, and my crews won't go indoors. Can't see the tanks from there. Might I have four of yours for the houses?"},
	],
	"496": [
		{"id": "watch", "title": "Ridge watch", "icon": "eye", "men": 2, "turns": 7, "best": ["sniper", "arf"], "risk": 0.2,
			"say": "I need two pairs of eyes on a ridge, General. It's a little fresh up there. Nothing a brisk walk won't cure."},
		{"id": "relay", "title": "Frozen relay", "icon": "comm", "men": 2, "turns": 5, "best": ["signaller", "ordnance"], "risk": 0.1,
			"say": "Our relay has frozen solid. It does that. My signaller has too, slightly. Could you lend me two men?"},
		{"id": "search", "title": "Storm search", "icon": "med", "men": 3, "turns": 6, "best": ["medic", "arf"], "risk": 0.3,
			"say": "I've men to find in a storm, and not enough men to look. I'd like three of yours. They may complain about the wind. Mine used to."},
	],
	"91": [
		{"id": "scout", "title": "Scouting", "icon": "eye", "men": 1, "turns": 5, "best": ["arf", "barc"], "risk": 0.2,
			"say": "I need one man. Quiet. ...You'll have him back."},
		{"id": "ambush", "title": "Ambush", "icon": "bolt", "men": 3, "turns": 6, "best": ["sniper", "ordnance"], "risk": 0.3,
			"say": "Three men. One road. You'll have them back."},
		{"id": "track", "title": "Manhunt", "icon": "target", "men": 2, "turns": 8, "best": ["sniper", "arf"], "risk": 0.25,
			"say": "A tactical droid. It moves at night. I'd like two of yours."},
	],
	"50": [
		{"id": "foot", "title": "Long patrol", "icon": "arrow", "men": 4, "turns": 9, "best": ["infantry", "sniper"], "risk": 0.2,
			"say": "Long patrol. I'm four men short. Tell them to bring dry socks, sir. It won't help, but they'll feel better."},
		{"id": "jungle", "title": "Jungle sweep", "icon": "patrol", "men": 3, "turns": 7, "best": ["medic", "arf"], "risk": 0.25,
			"say": "Three men for a jungle, if you can spare them. I'll put them next to mine. They'll learn something."},
		{"id": "dig", "title": "Digging in", "icon": "shield", "men": 2, "turns": 5, "best": ["ordnance", "mp"], "risk": 0.1,
			"say": "I've a trench to dig and it keeps filling up. Two men would do."},
	],
}

## Droid commanders for Talon's list.
const BOSSES := ["TX-31", "TX-08", "TX-62", "TX-17", "TA-175", "TX-90", "TA-44"]

## Which worlds suit a regiment (battle/terrain.gd biomes). None of them near:
## then any world the droids are on.
const LIKES := {
	"38": ["christophsis", "geonosis", "coruscant", "ryloth", "tatooine", "utapau"],
	"496": ["mygeeto", "mustafar", "kamino", "tatooine", "umbara", "christophsis", "geonosis"],
	"50": ["mimban", "felucia", "kashyyyk", "umbara", "utapau"],
}
const WET := ["felucia", "kashyyyk", "umbara", "mimban"]


static func command(reg: String, id: String) -> Dictionary:
	if id == "favour":
		return FAVOUR[reg]
	for j in COMMAND.get(reg, []):
		if String(j.id) == id:
			return j
	return {}


static func borrow(reg: String, id: String) -> Dictionary:
	for j in BORROW.get(reg, []):
		if String(j.id) == id:
			return j
	return {}


## What they earn: the longer they're gone, the more.
static func lesson(j: Dictionary) -> int:
	return 1 + roundi(int(j.turns) / 2.0)
