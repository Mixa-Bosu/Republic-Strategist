class_name HunkerCalls
extends RefCounted
## Hunker's calls (Casper, space overhaul part 5): every 30 to 60 minutes of
## a space battle Sgt Hunker radios a situation with two or three choices.
## You have ten minutes to answer, from the battle map or from the hub. If
## you don't (you're away, or the game is closed), Hunker takes the safe
## option himself. The safe option is never the best one.
##
## This file is only the words: what he says, what each choice is called and
## what it promises. Whether a call can come up, and what a choice does, is
## in space_combat.gd (the "Hunker's calls" section). {ship}, {foe}, {sq},
## {part} and {planet} are filled in from the battle.
##
## Static data only (no Game autoload here).

const GAP := [1800.0, 3600.0]   # seconds of battle between calls
const ANSWER := 600.0           # seconds you have to answer

## The order they are tried in is shuffled; each comes up once a battle.
const ORDER := ["breach", "gap", "wake", "tender", "reactor", "hail", "rocks", "ion", "ground", "wreck"]

const CALLS := {
	"breach": {
		"title": "Hull breach on {ship}",
		"line": "Commander, {ship} just took one under the waterline. She's venting from three decks and her captain wants to know what you want. I'd make it quick, the hole isn't getting smaller.",
		"def": 2,
		"opts": [
			{"label": "\"All hands to damage control.\"", "sub": "+15% hull back now. Her guns run at half for 6 minutes.",
				"say": "Copy. Every hand with a welder is heading aft."},
			{"label": "\"Keep her guns hot.\"", "sub": "+25% firepower for 6 minutes. One time in three, something important blows.",
				"say": "Ha! Knew you'd say that. Telling them to hold their breath."},
			{"label": "\"Pull her out of the line.\"", "sub": "She backs off for 5 minutes and her shields recharge twice as fast. Safe, but she isn't shooting.",
				"say": "Pulling her back. She'll sulk, but she'll float."},
		]},
	"gap": {
		"title": "A gap in their fighter screen",
		"line": "{sq} just called a gap in the droid screen around {foe}. It'll close in a minute and they want to go through it. Say the word.",
		"def": 2,
		"opts": [
			{"label": "\"Go for the bridge.\"", "sub": "A quarter of her bridge gone. Expect to lose a third of the squadron.",
				"say": "Bridge it is. Somebody over there is about to have a very bad day."},
			{"label": "\"Hit the {part}.\"", "sub": "40% of her {part} gone. Lighter losses.",
				"say": "Smart. Hard to fight with that on fire."},
			{"label": "\"Too hot. Stay on escort.\"", "sub": "Your squadrons take 30% less damage for 6 minutes.",
				"say": "Staying tight. Boring keeps you breathing."},
		]},
	"wake": {
		"title": "Hyperspace wake inbound",
		"line": "Picking up a hyperspace wake, Commander. Somebody's coming to their party, about eight minutes out. I can make it awkward for them if you want.",
		"def": 2,
		"opts": [
			{"label": "\"Jam their beacon.\"", "sub": "15 supplies. They arrive 25 minutes late with their shields at half.", "supplies": 15,
				"say": "Jamming. They'll come out of hyperspace facing the wrong sun."},
			{"label": "\"Mine the exit point.\"", "sub": "They arrive on time, but every ship drops out with a third of its hull gone.",
				"say": "Mines away. Surprise parties are my favourite."},
			{"label": "\"Brace for them.\"", "sub": "They arrive as they are. Your crews get ready: +10% firepower for 10 minutes.",
				"say": "Bracing. Tell the gunners to pick their favourites."},
		]},
	"tender": {
		"title": "A droid supply tender, unguarded",
		"line": "There's a droid supply tender sitting fat and alone behind their line. Nobody's watching it. I'm just saying.",
		"def": 2,
		"opts": [
			{"label": "\"Board her.\"", "sub": "+25 supplies. {ship} is out of the fight for 5 minutes.",
				"say": "{ship} is going shopping. Back in five."},
			{"label": "\"Blow her up.\"", "sub": "Their carriers ready fighters half as fast for the rest of the battle.",
				"say": "Boom it is. Their deck crews can whistle for spare parts."},
			{"label": "\"Leave her.\"", "sub": "Nothing gained, nothing risked.",
				"say": "Leaving her. Shame. She looked delicious."},
		]},
	"reactor": {
		"title": "{ship}'s engineer wants to push the reactor",
		"line": "{ship}'s chief engineer is on the line. Says he can push the reactor past the red if you sign for it. He sounds a bit too happy about it.",
		"def": 2,
		"opts": [
			{"label": "\"Overcharge the guns.\"", "sub": "+35% firepower for 8 minutes, then her guns run at half for 4.",
				"say": "He says thank you. I say stand back."},
			{"label": "\"Everything to the shields.\"", "sub": "Shields back to 70% now. 25% less firepower for 5 minutes.",
				"say": "Shields it is. She'll glow like a festival."},
			{"label": "\"By the book.\"", "sub": "+10% shields now. No risk.",
				"say": "By the book. He's disappointed. The reactor isn't."},
		]},
	"hail": {
		"title": "Their flagship is hailing us",
		"line": "{foe} is hailing us on the open channel, Commander. They want to talk terms. Never thought I'd hear that lot sound nervous.",
		"def": 2,
		"opts": [
			{"label": "\"Let them run.\"", "sub": "They jump out now and the orbit is yours. Every ship that leaves fights another day.",
				"say": "Letting them go. Wave nicely, boys."},
			{"label": "\"Demand their surrender.\"", "sub": "Even odds: the flagship strikes her colours and is left adrift, or they fight on harder (+20% firepower for 10 minutes).",
				"say": "Asking. Give them a second to think about it.",
				"good": "They struck! The flagship is powering down. I didn't think that would work.",
				"bad": "They said no. Loudly. With turbolasers."},
			{"label": "\"No reply. Keep firing.\"", "sub": "The battle goes on as it is.",
				"say": "No reply. Let the guns do the talking."},
		]},
	"rocks": {
		"title": "A way through the asteroid field",
		"line": "See that asteroid field? I flew worse at Kerrow Reach with half a wing. {sq} could thread it and come out right behind {foe}.",
		"def": 1,
		"opts": [
			{"label": "\"Thread the rocks.\"", "sub": "{foe} takes 30% more damage from everything for 6 minutes. One time in four the rocks take two craft.",
				"say": "They're in. Nobody sneeze.",
				"bad": "They're through, but the rocks took two of them. Told you it was pretty. Never said it was safe."},
			{"label": "\"Negative. Go around.\"", "sub": "No risk, no gain.",
				"say": "Going around. My way was prettier."},
		]},
	"ion": {
		"title": "The ion cannon has a rhythm",
		"line": "That ion cannon has a rhythm, Commander. Charge, hum, fire, sulk. I've been counting. We can dance to it, or we can break it.",
		"def": 2,
		"opts": [
			{"label": "\"Ride the cycle.\"", "sub": "Its next three shots miss. Your ships deal 15% less damage for 12 minutes while they dodge.",
				"say": "Calling the beat now. Everybody jink on four."},
			{"label": "\"Bombers on the cannon.\"", "sub": "The cannon loses 35% of its hull. The squadron loses a quarter of its craft.", "squadron": true,
				"say": "{sq} is going downstairs. Hold on to something."},
			{"label": "\"Rotate the line.\"", "sub": "Its next shot stuns for half as long.",
				"say": "Rotating. Whoever's next in the barrel, brace up."},
		]},
	"ground": {
		"title": "Minks is calling from the surface",
		"line": "Minks is on the horn from the surface of {planet}. The droids have his men pinned and he's asking, very politely for Minks, for one shot from orbit.",
		"def": 2,
		"opts": [
			{"label": "\"Give him his shot.\"", "sub": "One orbital strike for the next ground fight here, even with this battle overhead. {ship} holds fire for 4 minutes.",
				"say": "{ship} is rolling to point her belly at the dirt. Tell Minks to duck."},
			{"label": "\"Send a squadron down.\"", "sub": "The next ground fight opens with a strafing run (2 hits). {sq} is gone for 8 minutes.", "squadron": true,
				"say": "{sq} is going low. They'll be back with mud on the wings."},
			{"label": "\"Every gun stays up here.\"", "sub": "The troops manage on their own.",
				"say": "I'll tell him. He'll understand. He always does."},
		]},
	"wreck": {
		"title": "A drifting wreck with warm computers",
		"line": "{foe} is drifting dead over there, but her computers are still warm. I can get slicers aboard, or we just take the furniture.",
		"def": 2,
		"opts": [
			{"label": "\"Send slicers aboard.\"", "sub": "+30% intel on the nearest Separatist world.",
				"say": "Slicers are aboard. They love a quiet ship."},
			{"label": "\"Strip her.\"", "sub": "+60 credits and +10 supplies now.",
				"say": "Stripping her. I've already called dibs on the chairs."},
			{"label": "\"Leave her for the salvage crews.\"", "sub": "Normal salvage after the battle.",
				"say": "Leaving her. She's not going anywhere."},
		]},
}


## Fills {ship}, {foe}, {sq}, {part} and {planet} in a line.
static func fill(text: String, data: Dictionary) -> String:
	var out := text
	for k in ["ship", "foe", "sq", "part", "planet"]:
		if out.contains("{" + k + "}"):
			out = out.replace("{" + k + "}", String(data.get(k, "the fleet")))
	# A name can open the sentence ("their flagship is hailing us").
	if out.length() > 0 and out[0] != out[0].to_upper():
		out = out[0].to_upper() + out.substr(1)
	return out


## The call as it is shown: title, line and options with the names filled
## in. `call` is what the battle keeps: {id, data, until, ...}.
static func shown(call: Dictionary) -> Dictionary:
	var c: Dictionary = CALLS.get(String(call.get("id", "")), {})
	if c.is_empty():
		return {}
	var data: Dictionary = call.get("data", {})
	var opts := []
	for i in c.opts.size():
		var o: Dictionary = c.opts[i]
		opts.append({"label": fill(o.label, data), "sub": fill(o.sub, data), "def": i == int(c.def)})
	return {"title": fill(c.title, data), "line": fill(c.line, data), "opts": opts, "def": int(c.def)}
