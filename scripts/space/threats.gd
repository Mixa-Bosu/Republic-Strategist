class_name Threats
extends RefCounted
## What the droid admirals say to you before a space battle (Casper, v0.98:
## "say they sent it on an open channel"). No code on it, so your crews hear
## every word, and so does the answer you give. Played by ThreatCall.
##
## "first": threats for a first meeting, one is picked. "again": for one who
## got away from you once ({at} is where, {how} the way you beat them, from
## "how"). "say": your answers, what comes back and what it does to the battle
## (a kind of Parley's): "cut" ends the call in the middle of a word. {planet} and {n} (your ships) are filled in.

const LINES := {
	"abacus": {
		"first": [
			"Republic fleet. This channel is open, so that all of your crews may hear the number. Probability of a Republic victory over {planet}: three point seven percent. Power down your weapons. The number does not improve.",
			"Attention, all Republic crews. I have run this battle forty thousand times. You lose it in thirty-eight thousand, five hundred and twenty of them. I transmit this openly so that you may plan accordingly.",
		],
		"again": "Republic commander. Our meeting at {at} has been reviewed. {how} The error is corrected. This channel is open, because your crews should hear it: it does not work twice.",
		"how": {
			"fighters": "You won it with fighters.",
			"flagship": "You came straight for the flagship.",
			"orbit": "You held the orbit, and I ran out of time.",
			"shield": "You broke the shield before I could use it.",
			"guns": "You had more guns than I had shields.",
		},
		"say": [
			["\"You rounded up.\"", "I do not round. ... Three point six.", "doubt"],
			["\"Run it again. Count the clones this time.\"", "The clones were counted. The clones are the three point seven.", "cheer"],
		],
		"cut": "Ending a transmission does not change the resu-",
	},
	"cinder": {
		"first": [
			"Republic ships. There is no code on this transmission. I want every crew to understand it. I do not take prisoners. I do not accept surrender. I count wreckage.",
			"This is TX-21, to all Republic ships. The last fleet over {planet} also had names painted on its hulls. They burned off on the way down. Yours will burn too.",
		],
		"again": "TX-21, to all Republic crews. Your commander made me leave {at}. {how} I have brought the answer to that, and I have brought it for all of you. Thank your commander.",
		"how": {
			"fighters": "Your fighters did that.",
			"flagship": "You broke my flagship.",
			"orbit": "You sat in my orbit until I had to go.",
			"shield": "You burned down my shield.",
			"guns": "Your guns did that.",
		},
		"say": [
			["\"Want some wreckage to count? Look behind you.\"", "There is nothing behind me. ... Rear sensors. Confirm that there is nothing behind me.", "doubt"],
			["\"We have a droid at home. It makes the stew.\"", "That unit will be recovered. And melted.", "bait"],
		],
		"cut": "I was not finished. All batteries, f-",
	},
	"ledger": {
		"first": [
			"This is TV-88, on an open channel, so that the record is shared. Republic fleet: {n}. Result: total loss. Only the time is still blank.",
			"Republic crews. I keep the accounts of this war. Each of you is already written down. Hold still, and the line will be neat.",
		],
		"again": "Republic commander. One account is still open: {at}. {how} The books have been adjusted. All ships on this channel may witness it. Today the account is closed.",
		"how": {
			"fighters": "Paid for in fighters.",
			"flagship": "One flagship, written off.",
			"orbit": "One orbit, lost by default.",
			"shield": "One planetary shield, not insured.",
			"guns": "Shields, spent. Hull, spent.",
		},
		"say": [
			["\"Put us down as overdue.\"", "Overdue accounts are collected. With interest.", "bait"],
			["\"Leave a page free. You'll need it for your own ships.\"", "Page reserved. It will stay empty.", "cheer"],
		],
		"cut": "Noted. Conduct: poor. Entry e-",
	},
}

## One of yours tells you they are on the air: the first of these who is
## alive says one of his lines. "" is plain fleet comms.
const HEARD := [
	["chime", ["Sir, their flagship is transmitting. They've sent it on an open channel, no code at all. Every ship out here can hear it.",
		"Incoming, sir, and it's not for us alone. Open channel. They want the whole fleet listening."]],
	["rook", ["Their flagship's talking, sir. Open channel. They want our crews to hear it."]],
	["minks", ["Sir, a message from their flagship. It's on an open channel, so every man in the fleet is about to hear it too."]],
	["", ["A transmission from the enemy flagship. Sent on an open channel."]],
]
## ... and has the last word, once it's over: what your answer did (by kind of
## answer, "steady" = you hung up).
const AFTER := {
	"cheer": {
		"hunker": ["You do know the whole fleet heard that, sir? ... Good. They're loading faster.",
			"Went out to everybody, that did. The gun decks are still laughing, sir."],
		"rook": ["Every gunner in the fleet heard that, sir. They'd like a word with it."],
		"minks": ["The crews heard all of it, sir. You as well. That's worth another gun deck."],
		"": ["Channel closed. All ships report ready."],
	},
	"bait": {
		"hunker": ["Its flagship's moving, sir! It's left its escorts behind and it's coming straight for us. Somebody's touchy.",
			"Oh, it did not like that. The flagship's coming out on its own, sir. All guns, get ready."],
		"rook": ["That got to it. Flagship's left its escorts, sir. It's coming for us."],
		"minks": ["It took the bait, sir. The flagship's out in front, with nobody covering it."],
		"": ["Enemy flagship is leaving its escorts."],
	},
	"doubt": {
		"hunker": ["Its guns have gone quiet, sir. I think it's actually checking. Go, go, while it's busy!",
			"You've got a tactical droid second-guessing itself, sir. A minute, I'd say. Let's use it."],
		"rook": ["Flagship isn't firing, sir. It's still checking. We should use that."],
		"minks": ["You've got it doubting, sir. Its guns are quiet. That won't last."],
		"": ["Enemy flagship is holding fire."],
	},
	"steady": {
		"chime": ["Channel's closed, sir. The whole fleet heard you hang up on it. They sound calmer already."],
		"rook": ["Cut off. Good. I'd heard enough, and so had the crews. They're steady, sir."],
		"minks": ["Channel closed, sir. Steady hands on every deck. Let's answer with the guns."],
		"": ["Channel closed. All crews steady."],
	},
}


## Does this admiral call? (The droids do: they have a face to show.)
static func has(id: String) -> bool:
	return LINES.has(id)


## The threat itself. grudge: Game.admiral_grudge's {how, at}, or {}.
static func threat(id: String, place: String, ships: int, grudge := {}) -> String:
	var l: Dictionary = LINES[id]
	var out: String = l.first.pick_random()
	if not grudge.is_empty():
		out = String(l.again).replace("{how}", String(l.how.get(grudge.get("how", "guns"), l.how.guns))).replace("{at}", String(grudge.get("at", "another world")))
	return out.replace("{planet}", place).replace("{n}", "one ship" if ships == 1 else "%d ships" % ships)


## [who, line] for a set of lines by speaker: the first one alive.
static func said_by(lines, order: Array) -> Array:
	for id in order:
		if id == "" or (not Game.cast_dead(id) and Cast.known(id)):
			return [id, (lines[id] as Array).pick_random()]
	return ["", ""]
