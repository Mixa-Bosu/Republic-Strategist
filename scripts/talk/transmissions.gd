class_name Transmissions
extends RefCounted
## What your team says over the radio (Casper, v0.19, XCOM 2 style).
## Game.radio(kind, info) picks a speaker and one of their lines here, so
## the same event sounds a bit different each time. {ship}, {planet},
## {staging}, {target}, {eta}, {role}, {left}, {general}, {rep}, {hull}, {n}
## are filled in from info.
##
## Speakers: the first one alive in the list talks. If they've all fallen,
## plain fleet comms reads the message out instead.

const SPEAKERS := {
	"arrived": ["minks", "tessek", "rook"],
	"captured": ["minks", "rook", "tessek"],
	"captured_core": ["minks", "rook", "tessek"],
	"lost": ["minks", "rook", "tessek"],
	"freed": ["minks", "pike", "tessek"],
	"hostile": ["minks", "rook", "tessek"],
	"massing": ["rook", "tessek", "minks"],
	"launch": ["rook", "tessek", "minks"],
	"counter": ["rook", "minks", "tessek"],
	"ambush": ["rook", "minks", "tessek"],
	"general": ["rook", "minks", "tessek"],
	"battle": ["hunker", "minks", "rook"],
	"joined": ["hunker", "minks", "rook"],
	"space_won": ["hunker", "minks", "rook"],
	"space_held": ["hunker", "minks", "rook"],
	"space_lost": ["hunker", "minks", "rook"],
	"ship_rep": ["hunker", "minks"],
	"new_ship": ["hunker", "minks"],
	"scouted": ["tessek", "rook", "minks"],
	"spotted": ["tessek", "rook", "minks"],
}

## Lines by kind, then by speaker ("*" = anyone).
const LINES := {
	"arrived": {
		"minks": [
			"Sir, we've arrived at {planet}.",
			"Sir, {ship} has made it to {planet}.",
			"{ship} is in orbit over {planet}, sir. All quiet.",
			"Sir, {ship} just dropped out of hyperspace at {planet}. Everyone's in one piece.",
			"We're at {planet}, sir. The lads are stretching their legs.",
			"Sir, {ship} reports in from {planet}. Standing by for orders.",
			"{planet}, sir. {ship} has arrived safe and sound.",
			"Sir, {ship} has made orbit at {planet}. Smooth jump.",
		],
		"*": [
			"{ship} has arrived at {planet}, sir.",
			"We're in orbit over {planet}.",
		],
	},
	"captured": {
		"minks": [
			"{planet} is ours, sir. Good work. The lads did you proud.",
			"Sir, {planet} is under our command now. I'll get the locals settled.",
			"That's {planet} secured, sir. Another world back for the Republic.",
		],
		"*": ["{planet} is ours, sir."],
	},
	"captured_core": {
		"minks": [
			"Sir... we've taken {planet}. That's their {role} gone. {left} core worlds left, and the droids will feel this one.",
			"{planet} has fallen to us, sir. Without their {role} the Separatists are bleeding. {left} to go.",
		],
		"rook": ["{planet}'s ours. That's their {role} gone. {left} left. Let's finish it."],
		"*": ["{planet} is ours. {left} Separatist core worlds left."],
	},
	"lost": {
		"minks": [
			"Sir... we've lost {planet}. I'm sorry. We'll get it back.",
			"{planet} has fallen, sir. The droids have it. Let's regroup.",
		],
		"*": ["We've lost {planet}."],
	},
	"freed": {
		"minks": ["We got them back, sir. {n} of our lads freed on {planet}. Thank you.", "Sir, {n} captured brothers are free on {planet}. Good to have them home."],
		"pike": ["{n} of ours freed on {planet}. I'll look them over, sir."],
		"*": ["{n} captured troopers freed on {planet}."],
	},
	"hostile": {
		"minks": [
			"Sir, {ship} is holding at the edge of {planet}. Hostile space. Pass through, scout or siege?",
			"{ship} has stopped short of {planet}, sir. Droids everywhere. What are your orders?",
			"Sir, we're at the edge of {planet}. Waiting on your call.",
		],
		"rook": ["{ship}'s at the edge of {planet}. Clankers all over it. Say the word and we hit them."],
		"*": ["{ship} is holding at the edge of {planet}. Awaiting orders."],
	},
	"massing": {
		"rook": [
			"Droids are massing at {staging}. My gut says they hit {target} next.",
			"Clankers piling up at {staging}, sir. {target} looks like the target. Be ready.",
			"Movement at {staging}. They're eyeing {target}. Let's not give it to them.",
		],
		"*": ["Droids are massing at {staging}. They look to be eyeing {target}."],
	},
	"launch": {
		"rook": [
			"Their fleet's moving. {staging} to {target}, ETA {eta}.",
			"Here they come. Separatist fleet out of {staging}, heading for {target}. {eta}.",
		],
		"*": ["Separatist fleet launched from {staging} towards {target}. ETA {eta}."],
	},
	"counter": {
		"rook": ["Droids from {staging} are coming for {planet}. We hold it.", "Counter-attack on {planet} out of {staging}. Dig in."],
		"*": ["Droids from {staging} are counter-attacking {planet}!"],
	},
	"ambush": {
		"rook": ["Holdouts on {planet}! Clankers in the rubble. Keep your heads down.", "Ambush on {planet}. Should've known they'd leave a few behind."],
		"*": ["Droid holdouts ambush our troops on {planet}!"],
	},
	"general": {
		"rook": ["{general} is down. Good riddance.", "That's {general} finished. One less clanker in charge."],
		"*": ["{general} has fallen!"],
	},
	"battle": {
		"hunker": [
			"Contact over {planet}! Droid ships, lots of 'em. {ship}'s guns are hot!",
			"Here we go! Space battle at {planet}, Commander. Try not to scratch the paint.",
			"Bandits over {planet}! Wish I was in a cockpit right now.",
		],
		"*": ["Space battle over {planet}!"],
	},
	"joined": {
		"hunker": ["{ship} just jumped into the fight over {planet}! Love an entrance.", "{ship}'s in the furball over {planet}, sir!"],
		"*": ["{ship} jumped into the battle over {planet}."],
	},
	"space_won": {
		"hunker": ["Skies over {planet} are ours! Time to send the boys down.", "Woo! {planet}'s orbit is clear. Load up the gunships!"],
		"*": ["Space over {planet} is ours. Land the troops."],
	},
	"space_held": {
		"hunker": ["We held {planet}! Not a scratch. Well, a few scratches.", "Droids are running from {planet}. That's how you do it."],
		"*": ["We held the skies over {planet}."],
	},
	"space_lost": {
		"hunker": ["We lost the fight over {planet}... sorry, sir. They had the numbers.", "{planet}'s skies are theirs. We'll be back with more guns."],
		"*": ["We lost the space battle over {planet}."],
	},
	"ship_rep": {
		"hunker": ["Word's out: {ship} is {rep} now. I'd frame that.", "{ship} is {rep} across the sector, sir! Pirates are gonna think twice."],
		"*": ["{ship} is now {rep}."],
	},
	"new_ship": {
		"hunker": ["Oh, she's a beauty! {ship}, fresh off the slipway at {planet}.", "New {hull} at {planet}: {ship}. Can I fly her? Please?"],
		"*": ["{ship} has left the slipway at {planet}."],
	},
	"scouted": {
		"tessek": ["Scouting of {planet}'s done, sir. I've marked their weak spots.", "Got everything we need on {planet}. Their weak spots are logged."],
		"*": ["Scouting of {planet} complete."],
	},
	"spotted": {
		"tessek": ["They spotted {ship} over {planet}! Pulling back!", "We've been made at {planet}, sir. {ship} is exposed!"],
		"*": ["{ship} was spotted scouting {planet}!"],
	},
}

## How the plain fleet-comms speaker shows when nobody on the team is left.
const COMMS := {"name": "FLEET COMMS", "col": "7fd4ff"}


## Who talks for this kind of message, or "" for plain fleet comms.
## dead: Callable(id) -> bool, so this works without the Game autoload.
static func speaker(kind: String, dead: Callable) -> String:
	for id in SPEAKERS.get(kind, ["minks"]):
		if not dead.call(id):
			return id
	return ""


## One line for this speaker, filled in from info. Falls back to info.text.
static func line(kind: String, who: String, info: Dictionary) -> String:
	var pool: Dictionary = LINES.get(kind, {})
	var opts: Array = pool.get(who, pool.get("*", []))
	if opts.is_empty():
		return String(info.get("text", ""))
	var out: String = opts[randi() % opts.size()]
	for k in info:
		out = out.replace("{%s}" % k, str(info[k]))
	return out
