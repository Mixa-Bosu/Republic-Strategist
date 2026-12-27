class_name VetFlightReads
extends RefCounted
## The handbook, read out loud on the way home by a man who is flying for the
## first time: its own words in quotes, and what he has to say to them, by who
## he is (VetLines has the same four sorts of men).
##
##   VetFlightReads.of("shoot")      a list of lines, one after the other
##
## The moments: hands (you asked what the book says) · stick (a drawing) ·
## breathe · better (he's breathing) · shoot (the guns are next) · guns (the
## first light) · dodged · seven (nothing to do yet) · one · two · three (the
## engine that stopped) · lost_one (all three done)

const BOOK := {
	"hands": ["\"If you are reading this in the air, well done. Now stop reading.\""],
	"stick": ["\"Figure four. This much.\" ...\"NOT this much.\""],
	"breathe": ["He's put something here in pencil. \"Breathe.\" ...That's all he's put."],
	"better": [],
	"shoot": ["Chapter six! \"When they shoot at you. They will. Don't take it personally.\""],
	"guns": ["\"The light always comes first.\" Away from the light! WHICH WAY, SIR?"],
	"dodged": ["\"So go somewhere else. Then go somewhere else again.\""],
	"seven": ["Chapter seven's the radio. I'll leave out seven."],
	"one": ["Chapter eight, chapter EIGHT! \"One. Fuel off!\""],
	"two": ["\"Two. Nose up!\""],
	"three": ["\"Three. Lean on the good one!\" That's RIGHT, sir!"],
	"lost_one": ["\"You've got two sides of engines. That's so that you can lose one.\""],
}

const HIS := {
	"bell": {
		"hands": "...He'd have been no good at labels.",
		"stick": "It's loose, this stick. ...No. That's me.",
		"better": "Oh. That's better. That's like a valve, that is.",
		"shoot": "I'll take it a BIT personally.",
		"dodged": "He's written it three times. He means it.",
		"lost_one": "I could mend that. If somebody'd hold her still.",
	},
	"halves": {
		"hands": "But I've got to read it to KNOW that!",
		"stick": "There's a drawing! ...I was doing the second one.",
		"better": "It works! It's in the book and it WORKS!",
		"shoot": "How does he know?",
		"dodged": "He says it three times, sir. I thought it was a mistake.",
		"lost_one": "So we've got half! I'm good with half!",
	},
	"dumpling": {
		"hands": "...He could have put that on the front.",
		"stick": "I'm a \"not this much\" man, sir. Ask anybody I've served.",
		"better": "Oh. That's nice. I should do that at work.",
		"shoot": "I would. I'd take it very personally.",
		"dodged": "I can't read the next bit. That's me, that's gravy.",
		"lost_one": "That's a kind way to put it.",
	},
	"new": {
		"hands": "...It says stop reading, sir.",
		"stick": "There's a drawing. I'm the second drawing.",
		"better": "...Oh. That's better.",
		"shoot": "Bit late for that.",
		"dodged": "He's put it in three times.",
		"lost_one": "...Well. That's one way to look at it.",
	},
}


static func of(moment: String) -> Array:
	var out: Array = (BOOK.get(moment, []) as Array).duplicate()
	var cast := String(Veteran.man("mate").get("cast", ""))
	var his := String((HIS.get(cast, HIS.new) as Dictionary).get(moment, ""))
	if his != "":
		out.append(his)
	return out
