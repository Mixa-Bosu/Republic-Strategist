class_name ContactJobs
extends RefCounted
## The missions the commanders want you to lead (contacts.gd). What they have for
## your men alone is in expedition_jobs.gd. Each regiment has its own sort: the 38th anything armoured, the
## 496th where the weather is at its worst, the 91st scouting, ambushes, droid
## commanders and high-profile targets, the 50th jungles, swamps and long tasks
## on foot.
##
## COMMAND: a ground fight you lead, with two of their men along. "mission" is
## its Mission.KINDS row and "own" what it says and does differently; "men" who
## comes (Cast.ALLIES), "captive" who has to be freed; "tank" = a TX-130 of
## theirs stands with you; "storm" = the weather is the enemy too; "quiet" =
## the droids don't know you're coming; "boss" = a droid commander; "wet" =
## only on a jungle or swamp world. "foes" goes on top of what any fight has.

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
