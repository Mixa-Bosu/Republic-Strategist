class_name VetLines
extends RefCounted
## What each man says on the way to 1140 and back, by who he is. Bell, Halves
## and Dumpling have their own; a man from Kamino gets one of three sets, and
## two of them never the same one. Halves and Dumpling together are in the
## scenes themselves.
##
##   VetLines.of(role, "street")     Veteran.line() is the same thing
##
## The moments: pick (you pick him) · street · lift (on the way up) · given (you
## give him the respirator) · speaks (you can't choose, so he gives it to the
## other one) · worn (it's being put on him) · does and stays (he stays behind:
## what he does, what he says) · flies (he flies you home) · book (what he
## writes in Minks's book) · evening (what he does that night). With _gone behind
## it: the same moment without the man he'd have shared it with.

const LINES := {
	"bell": {
		"pick": "Does something need fixing? No? I'll bring the tools anyway.",
		"street": "Every lamp in this street's buzzing. Somebody wants to see to that.",
		"lift": "Hear that? Bearing's gone. Eleven minutes with a spanner, that is.",
		"given": "Give it to him. I can get this floor up from my side. ...I can't. I know I can't. Give it to him anyway.",
		"speaks": "He has it, sir. I've had a look at that floor, and I've had a look at him. He's the one that's still going to work.",
		"worn": "That's on wrong. ...No. It isn't. That's on right, that is. Oh, you idiot.",
		"does": "He's holding the edge of the plate up, so that the pilot can cut it faster.",
		"stays": "Go on. Walk through it. And don't think about me after. That's the dream, that.",
		"flies": "It's only a machine. It WANTS to work. ...Which way's up?",
		"book": "Easy to work next to.",
		"evening": "Bell mends the Mixoo-1's lift. It wasn't broken.",
	},
	"halves": {
		"pick": "Me? Really me? Right. I'll get my... Where did I put my...",
		"street": "What are we looking for? ...You're not allowed to tell me. I knew that. I did know that.",
		"lift": "I'm on the last page, sir. Of the letter. I don't know how you do an end.",
		"given": "Me? No. He's quicker than me, sir. Everybody's quicker than me.",
		"speaks": "Him, sir. I'd only lose it.",
		"worn": "No. No, wait, I haven't finished! Sir, tell him I haven't finished!",
		"does": "He finds a pencil and writes something at the bottom of the letter. It doesn't take long.",
		"stays": "This is for Dumpling. Tell him he can read it now.",
		"stays_gone": "Put this with Dumpling's things, sir. He can read it now.",
		"flies": "I've read half of it! I've read half of the book, sir!",
		"book": "Waited for me.",
		"evening": "Halves eats all of his dinner. Every bit. Dumpling watches him do it.",
		"evening_gone": "Halves eats all of his dinner. Every bit. There's nobody to save the other half for.",
	},
	"dumpling": {
		"pick": "How long are we out for, sir? ...Is that with lunch or without?",
		"street": "Sir. There's a man with a cart.",
		"lift": "If you don't eat on the way up, your ears pop. That's true, that. That's why I'm eating.",
		"given": "Him, sir. I had a big breakfast.",
		"speaks": "He has it, sir. I've eaten.",
		"worn": "Oi. Who said you could... Take that off me. TAKE it off.",
		"does": "He pats his left pocket, twice.",
		"stays": "There's a ration bar in my left pocket. Half of it's for Halves. ...Give him all of it.",
		"stays_gone": "There's a ration bar in my left pocket. I kept saving Halves his half. ...Give it to somebody hungry.",
		"flies": "Chapter one, chapter one... There's gravy on chapter one.",
		"book": "Never left any on his plate.",
		"evening": "Dumpling cooks for the whole ship, and doesn't sit down.",
	},
	"new": {
		"pick": "Yes, sir! ...Sorry. That was loud.",
		"street": "I've never seen a city. Not from the inside.",
		"lift": "What do I call you if they stop us, sir?",
		"given": "But he's been here longer than me!",
		"speaks": "He has it, sir. I've decided. ...I've never decided anything before.",
		"worn": "I didn't say yes! Sir, I didn't say yes!",
		"does": "He holds his rifle out to you, by the strap.",
		"stays": "Do I sign my rifle back in, sir? ...Somebody should. It's brand new.",
		"flies": "They showed us this for one afternoon on Kamino. I was looking out of the window.",
		"book": "Looked after me.",
		"evening": "He asks Vale which form it is. Vale fills it in with him.",
	},
	"old": {
		"pick": "About what I expected, sir. I'm packed.",
		"street": "Slow down, sir. Nobody going home walks that fast.",
		"lift": "I've done eleven of these. The ones that start quietly are the ones I remember.",
		"given": "Give it to the young one, sir. I've had my turn.",
		"speaks": "Put it on him, sir. He's got more of it left than I have.",
		"worn": "You great idiot. Come here.",
		"does": "He sits down the way you'd sit down after a long day.",
		"stays": "I've had more days than most of my batch, sir. Some of them were even good.",
		"flies": "I've been a passenger in about forty of these. It can't be that different.",
		"book": "Good company.",
		"evening": "He cleans two rifles.",
	},
	"joker": {
		"pick": "Is it dangerous? Don't tell me. Surprise me.",
		"street": "I could live here. Bit quiet. Bit full of droids.",
		"lift": "Up is fine. It's always the down you want to worry about.",
		"given": "Is that it? I was hoping for a medal. ...Sir, no. Really. No.",
		"speaks": "Give it to him. He'd only sulk. ...Go on, mate. Arms up.",
		"worn": "That's not funny. ...Take it back. That's not funny.",
		"does": "He looks for something to say. It takes him a moment.",
		"stays": "Tell them I said something clever. You'll think of one.",
		"flies": "Ladies and gentlemen, this is your captain. He's never done this before.",
		"book": "Funnier than me.",
		"evening": "Nobody hears a joke out of him. Dumpling tries one. He gets the end wrong.",
		"evening_gone": "Nobody hears a joke out of him. Stew tries one. It hasn't got an end.",
	},
}
const KAMINO := ["new", "old", "joker"]
const IDS := {"torque": "bell", "halves": "halves", "dumpling": "dumpling"}


## Which set is his: "bell", "halves", "dumpling", or one of KAMINO.
static func kind(role: String) -> String:
	role = Veteran.role_of(role)
	var t := Veteran.man(role)
	var own := String(IDS.get(String(t.get("cast", "")), ""))
	if own != "":
		return own
	if role == "pilot":
		return ""
	return String(Veteran.state().get("sets", {}).get(role, KAMINO[int(t.get("uid", 0)) % 3]))


static func of(role: String, moment: String, gone := false) -> String:
	var his: Dictionary = LINES.get(kind(role), {})
	return String(his.get(moment + "_gone" if gone and his.has(moment + "_gone") else moment, ""))


## The two of them as one word, for the scenes: "halves_dumpling", "halves_bell",
## "bell_dumpling", "halves_kamino", "kamino_bell", "kamino_dumpling",
## "kamino_kamino".
static func pair() -> String:
	var a := kind("first")
	var b := kind("second")
	return "%s_%s" % ["kamino" if a in KAMINO else a, "kamino" if b in KAMINO else b]


## Who is "first" and who is "second". In every scene the first is the one who
## asks, and the second the one who answers: Halves always asks, Dumpling
## always answers.
const ORDER := ["halves", "new", "joker", "old", "bell", "dumpling"]

static func order(what: String) -> int:
	return ORDER.find(what)


## The two you picked, in that order, and which set of lines each has.
## (Two men from Kamino never get the same one.)
static func sort_out(a: Dictionary, b: Dictionary) -> Dictionary:
	var kinds := []
	for t in [a, b]:
		var k := String(IDS.get(String(t.get("cast", "")), ""))
		if k == "":
			k = KAMINO[int(t.get("uid", 0)) % 3]
			if k in kinds:
				k = KAMINO[(KAMINO.find(k) + 1) % 3]
		kinds.append(k)
	if order(kinds[0]) > order(kinds[1]):
		return {"first": b, "second": a, "sets": {"first": kinds[1], "second": kinds[0]}}
	return {"first": a, "second": b, "sets": {"first": kinds[0], "second": kinds[1]}}
