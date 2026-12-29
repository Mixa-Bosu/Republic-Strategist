class_name CardLines
extends RefCounted
## What the men say over their cards in the mess (v0.235). "{n}" is the number
## he calls. "words|joke": somebody at the other tables may chuckle at it.

const WORD := ["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"]

const OF := {
	"torque": {
		"hello": ["Those washers are from my good drawer. I want them back."],
		"back": ["My washers missed you, sir.", "I counted the drawer last time. It was short."],
		"call": {1: ["One.", "One. Easy."], 2: ["Two. I've checked them.", "Two."], 3: ["Three. What could break?"], "more": ["{n}. Hold my spanner."]},
		"pass": ["Not me.", "Leave me out of it.", "No. I know that look."],
		"trap": ["Wasn't me. ...It was me.", "Mind the droid, sir.", "That one's mine."],
		"own": ["I forgot I put that there.", "Right. That's my fault."],
		"clear": ["Works every time.", "Told you. Solid."],
		"hit": ["Who put that there?", "Walked right into it."],
		"paid": ["Take them. I've got a drawer full.", "There goes the mess door."],
		"yours": ["That's one way to find it, sir.", "I've done that. With a door."],
		"bye": ["Leave the washers, sir.", "Good game. I'll count them after."],
	},
	"rook": {
		"hello": ["Helmets stay on."],
		"back": ["Sit. Deal.", "Six hands, sir."],
		"call": {1: ["One."], 2: ["Two."], 3: ["Three."], "more": ["{n}."]},
		"pass": ["No.", "Pass.", "Not worth it."],
		"trap": ["Mine.", "That's a droid.", "You didn't look."],
		"own": ["...", "Say nothing."],
		"clear": ["Clear.", "Room's clear."],
		"hit": ["Noted.", "I'll remember that."],
		"paid": ["Good read, sir.", "Fine."],
		"yours": ["Your own, sir.", "Thanks for the washer."],
		"bye": ["Sir.", "Another time."],
	},
	"dumpling": {
		"hello": ["Is this before dinner or after?"],
		"back": ["I saved you the seat, sir.", "Same washers? They still taste of soup."],
		"call": {1: ["One, sir.", "One?"], 2: ["Two. Is that the stew?", "Two, please."], 3: ["Three helpings. I mean three."], "more": ["{n}? {n}."]},
		"pass": ["I'm out. Is it ready yet?", "Not for me.", "I'll just watch, sir."],
		"trap": ["Oh. That's mine. Sorry, sir.", "Sorry. Do I still get paid?"],
		"own": ["I thought that was the other one.", "Oh no. That's my droid."],
		"clear": ["I won? I won!", "Can I swap these for dinner?"],
		"hit": ["That's not a trooper.", "Aw."],
		"paid": ["Well played, sir.", "I was saving those."],
		"yours": ["Was that meant to happen, sir?", "Is that one for me? Thank you, sir."],
		"bye": ["That was fun, sir. I'm hungry.", "Same time tomorrow, sir?"],
	},
	"tessek": {
		"hello": ["I'll sit where I can see the door."],
		"back": ["Your deal, sir. I'm watching.", "Same table. Same door."],
		"call": {1: ["One.", "I see one."], 2: ["Two.", "Two. Clear line."], 3: ["Three. I've had time to look."], "more": ["{n}."]},
		"pass": ["Not from here.", "No shot.", "Pass."],
		"trap": ["Been there the whole time.", "Watch your step, sir."],
		"own": ["Should have seen that.", "...Mine."],
		"clear": ["All clear.", "Nothing moved."],
		"hit": ["Didn't see it.", "Well hidden."],
		"paid": ["Good eyes, sir.", "You saw that coming."],
		"yours": ["Behind you, sir.", "That one was yours, sir."],
		"bye": ["Sir. Eyes up.", "Good watching you, sir."],
	},
	"halves": {
		"hello": ["If I lose, can I pay you half?"],
		"back": ["Half my pay's still on this table.", "In again. All of me this time."],
		"call": {1: ["One.", "One. Or a half."], 2: ["Two.", "Two halves. Four. No, two."], 3: ["Three.", "Three. Feeling lucky."], "more": ["{n}. Why not."]},
		"pass": ["Not for me.", "I'll sit this one out.", "Pass, sir."],
		"trap": ["Surprise.", "That's my better half."],
		"own": ["I did that. To myself.", "I only looked at half of it."],
		"clear": ["The whole lot!", "Not bad for a half."],
		"hit": ["Ouch.", "Half right."],
		"paid": ["There goes my half.", "You read me, sir."],
		"yours": ["Sir. That was yours.", "Happens to all of us, sir."],
		"bye": ["Sir. Half an hour well spent.", "I'll win it back, sir."],
	},
	"pike": {
		"hello": ["Nobody shoots anybody. I'm off duty."],
		"back": ["Same rules. No bleeding on the cards.", "Sit down, sir. Medic's orders."],
		"call": {1: ["One.", "One. No risk."], 2: ["Two.", "Two. Steady."], 3: ["Three. This may sting."], "more": ["{n}. Deep breath."]},
		"pass": ["No. I'd advise against it.", "Not worth the stitches.", "Pass."],
		"trap": ["You'll live, sir.", "That's going to bruise."],
		"own": ["Medic down. My own fault.", "Self inflicted."],
		"clear": ["Clean. No infection.", "Clean bill of health."],
		"hit": ["I felt that.", "That one hurt."],
		"paid": ["Take two and call me tomorrow.", "Well played, sir."],
		"yours": ["Does it hurt, sir?", "Walk it off, sir."],
		"bye": ["Drink some water, sir.", "Go and sleep, sir. After that."],
	},
}


## One of his lines for that, never the one he said last.
static func of(id: String, what: String, not_this := "") -> String:
	var some: Array = OF[id][what]
	var other := some.filter(func(l): return l != not_this)
	return String((other if not other.is_empty() else some).pick_random())


static func call_of(id: String, n: int) -> String:
	var by: Dictionary = OF[id].call
	return String((by[n] if by.has(n) else by.more).pick_random()).replace("{n}", WORD[clampi(n, 0, 9)])
