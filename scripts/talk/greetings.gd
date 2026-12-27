class_name Greetings
extends RefCounted
## Meeting the crew (v0.53). Casper, Dec 21: "when you get the hub for the
## first time, all the characters say hi to you and all that, I want it to
## start as it actually would, they know nothing about you just war stories
## that have been told by Minks on the way to the mission", and "make them all
## called Trooper until you talk to them and find out their name, some might
## not even give it immediately, and depending on their personality (chime
## (vale needs to step in and say as hes "shy") chime grills him for it)".
##
## Each clone's first talk is his hello. "!met id" in a line is where you
## learn a name (Cast.meet). Someone who holds his name back ("held") gives
## it the second time you talk to him. Hub ids: Soi is "tessek", Cider
## "pike", Marker "sully", Bell "torque". The war stories are Minks's (we
## made them up: Kothlis, the Tarn bridge, the month the droids had you).

const HELLO := {
	"rook": {
		"say": ["*The ARC doesn't salute. He looks you over like a weapon he hasn't fired yet.",
			"Lieutenant. ARC. That's all you need for now, sir.",
			"Minks talked about you the whole flight. Nine days at Kothlis with a company and a half. The bridge at Tarn.",
			"Stories are cheap, sir. I'll take your name when you've earned mine."],
		"reply": "\"Fair enough, Lieutenant.\"",
		"held": ["*He's waiting for you this time.",
			"Minks says I'm being difficult. Minks is right more than I'd like.",
			"Rook, sir. Lieutenant Rook.",
			"!met rook",
			"You walked out of a month in a droid cell and you still stand up straight. That's worth a name."],
		"held_reply": "\"Good to meet you, Rook.\""},
	"hunker": {
		"say": ["!met hunker",
			"Sir! Sergeant Hunker. Pilot, genius, and the only man in this regiment who's flown a frigate into a convoy's armpit.",
			"Minks told us about you on the way over. The bridge at Tarn. Kothlis. Six times. He does voices.",
			"*He pats the helmet he never takes off.* Don't ask about the helmet, sir. Long story. Bad haircut."],
		"reply": "\"I won't ask. Yet.\""},
	"pike": {
		"say": ["!met pike",
			"Lance Corporal Cider, sir. Medic. I'm the one who pulled you out of stasis.",
			"Minks made you sound about nine feet tall on the flight in. You're shorter. Most people are.",
			"Your vitals are fine. Better than fine, which is the part that worries me. Tell me the moment anything feels odd."],
		"reply": "\"I will, Cider.\""},
	"tessek": {
		"say": ["!met tessek",
			"Corporal Soi, sir. Used to be 212th, till they disbanded my platoon. The 77th needed people, so here I am.",
			"Minks says you held Kothlis nine days. In the 212th we'd have called that a quiet week.",
			"...That was a joke, sir. Nobody calls nine days at Kothlis quiet."],
		"reply": "\"Glad to have you, Corporal.\""},
	"vale": {
		"say": ["!met vale",
			"Private Vale, sir. CT-2087. Command hub.",
			"I have filed the after-action report for your rescue. Four copies.",
			"Commander Minks told your Kothlis story on the way in. I have noted three versions of it. They do not agree."],
		"reply": "\"Carry on, Private.\""},
	"chime": {
		"say": ["Sir! I. Um.",
			"*He looks at your rank plate, then at his boots, then at the ceiling.",
			"vale|His name is Chime, sir. He has been practising what to say to you since Kamino. Well. Since yesterday.",
			"!met chime",
			"VALE. I had it! I had a whole thing, sir. Name, number, a joke about the Admiral's boots.",
			"vale|You had nothing.",
			"...I had a bit. And THAT'S Vale, sir. He files reports nobody reads.",
			"!met vale",
			"Minks told us about the bridge at Tarn the whole way here, sir. Is it true you held it with eight men?"],
		"reply": "\"Six, Chime. Minks likes round numbers.\""},
	"sully": {
		"say": ["*He gives you a nod. Just the nod.",
			"Sir. Rear guard on the way out. Nothing got past me.",
			"*He looks like he'd like the talk to be over now."],
		"reply": "\"Good work back there.\"",
		"held": ["Marker, sir. Sorry. Not much of a talker.",
			"!met sully",
			"Minks said you held a bridge at Tarn. I'd have liked to see that. Bridges are good. One way in."],
		"held_reply": "\"Good to know you, Marker.\""},
	"torque": {
		"say": ["!met torque",
			"Private Bell, sir. I blew the hatch on your transport. Bit more charge than I needed.",
			"Minks says you once called artillery down on your own position. My kind of officer, sir.",
			"Anything needs opening, you know where I am."],
		"reply": "\"I'll remember that, Bell.\""},
	"uro": {
		"say": ["!met uro",
			"Captain Uro, sir. I command Dawnbreaker Company, and I'm Commander Minks's second.",
			"He told the company about you on the way in. Kothlis, the bridge at Tarn. I kept a list of the parts I think are true.",
			"And sir: the intelligence section is closed to you for now. Command's orders, through Minks and through me. Nothing personal. Not until we know what that chip does."],
		"reply": "\"Understood, Captain.\""},
	"looker": {
		"say": ["!met looker",
			"Lieutenant Looker, sir. Yes, really. Kamino had a sense of humour that week.",
			"Minks kept the whole company up telling us about you. I'll be honest, sir: I thought you'd be taller."],
		"reply": "\"Everybody does.\""},
	"crowe": {
		"say": ["*He's halfway through cleaning his rifle and stands up too fast.",
			"Sir. Didn't see you come in.",
			"Minks talks about you like you're half droid-proof. Hope he's right, sir."],
		"reply": "\"What's your name, trooper?\"",
		"held": ["Crowe, sir. Private Crowe. Sorry about last time. Wasn't expecting a general in the locker room.",
			"!met crowe",
			"The wings on my bells? Kamino nickname. Stuck before the paint did."],
		"held_reply": "\"Good to meet you, Crowe.\""},
	"starrs": {
		"say": ["!met starrs",
			"Corporal Starrs, sir! Signals. If it beeps, I talk to it.",
			"Minks says you once called in a whole fleet on a busted comlink at Kothlis. Was it a busted comlink? I've got questions."],
		"reply": "\"Ask me another day, Starrs.\""},
	"finch": {
		"say": ["!met finch",
			"Corporal Finch, sir. Like the bird. The small loud one. ARF trooper: I find them, somebody else shoots them.",
			"Minks says you saw the droids coming at Tarn before anyone. You'd have made a good spotter, sir."],
		"reply": "\"High praise, Finch.\""},
	"plasma": {
		"say": ["!met plasma",
			"Private Plasma, sir. Medic, second to Cider.",
			"Don't ask about the name. It involves a fuel cell and my first week out of Kamino.",
			"Minks says the droids had you a month. If anything hurts that didn't before, come see me. Or Cider. Preferably Cider."],
		"reply": "\"I'll come by.\""},
	"halves": {
		"say": ["!met halves",
			"Sir. Halves. We came down with the shuttle.",
			"Everyone aboard talks about you like they've known you for years. Minks's stories, I'm told."],
		"reply": "\"Welcome back to the 77th.\""},
	"dumpling": {
		"say": ["!met dumpling",
			"Dumpling, sir. Before you ask: no, nobody remembers why.",
			"Halves says you're alright. Halves is usually right. Don't tell him."],
		"reply": "\"Your secret's safe.\""},
	"stew": {
		"say": ["*There is a battle droid in your kitchen. It is wearing a checked bib and holding a ladle.",
			"!met stew",
			"Roger roger! Meal unit 573W. Private Bell removed my combat programming, sir. I am now armed with stew.",
			"starrs|It's 573W on the plate, sir. Read it like letters. S, T, E, W. Best thing about him.",
			"The Corporal is one of my regulars.",
			"starrs|I'm one of your VICTIMS, clanker."],
		"with": "starrs", "alone": 3,
		"runs": ["!run starrs", "*Somebody is coming, fast.", "starrs|Sir! Don't eat it! Nobody's warned you yet."],
		"reply": "\"...Carry on, Stew.\""},
}

## Plasma, if you first meet him down in the reactor room (v0.58.1).
const REACTOR_HELLO := {
	"say": ["!met plasma",
		"Private Plasma, sir. Medic. Somebody read my name off a list and gave me the reactor.",
		"The name's from a fuel cell, my first week out of Kamino. I blew it up. So you see the problem.",
		"Green lights are good, red lights are bad. That's all I've got.",
		"When we expand, sir, get a proper engineer down here. Someone who knows what half of this does. I'll carry his bags in."],
	"reply": "\"You're top of the list, Plasma.\""}


## Halves and Dumpling in a campaign where the pods go (Pods): they came aboard
## the Bastion on the day she was lost.
const POD_HELLO := {
	"halves": {
		"say": ["!met halves",
			"Sir! Private Halves. We came aboard this morning, on the transport from Coruscant. It was nine hours late.",
			"I've unpacked half my kit. I'll do the rest tomorrow."],
		"reply": "\"Welcome aboard, Halves.\""},
	"dumpling": {
		"say": ["!met dumpling",
			"Dumpling, sir. I came in with Halves, this morning. I've found the galley already.",
			"Have you eaten?",
			"*He's holding out half a ration bar before you can answer."],
		"reply": "\"...Thank you, Dumpling.\""},
	# (While Starrs, who has the words for him, is missing.)
	"stew": {
		"say": ["*There is a battle droid in your kitchen. It is wearing a checked bib and holding a ladle.",
			"!met stew",
			"Roger roger! Meal unit 573W. Private Bell removed my combat programming, sir. I am now armed with stew.",
			"dumpling|It's 573W on the plate, sir. Read it like letters. S, T, E, W.",
			"dumpling|I've had it four times today. It's never the same twice.",
			"It is always the same, Private.",
			"dumpling|...Is it?"],
		"with": "dumpling", "alone": 3,
		"runs": ["!run dumpling", "*Boots, coming this way at a run. Heavy ones.", "dumpling|Didn't know the food was ready! Should've said something, sir!"],
		"reply": "\"...Carry on, Stew.\""},
}


## Has he still got a hello for you?
static func pending(id: String) -> bool:
	return HELLO.has(id) and not Cast.known(id)


static func _pod_hello(id: String) -> bool:
	return POD_HELLO.has(id) and (Pods.missing("starrs") if id == "stew" else Pods.used())


## Who has a part in his hello, "" if it's his alone. ("alone": how many of its
## lines are his own when that one isn't about. "runs": what comes before the
## rest when he wasn't there and comes running: Casper, Dec 25, on Dumpling in
## the cook's hello, "make him run over or something".)
static func with(id: String) -> String:
	return String(_hello(id).get("with", ""))


static func _hello(id: String) -> Dictionary:
	return REACTOR_HELLO if id == "plasma" and Cast.posted.has(id) else (POD_HELLO[id] if _pod_hello(id) else HELLO[id])


## His hello: the first time, or the second for one who held his name back.
## joins: how whoever has a part in it is there, "here", "runs" or "" (not).
static func talk(id: String, joins := "here") -> Dictionary:
	var e := _hello(id)
	if e == REACTOR_HELLO:
		Game.flags["plasma_reactor"] = true
	var again: bool = e.has("held") and Game.met.has("~" + id)
	var say: Array = (e.held if again else e.say).duplicate()
	if e.has("with"):
		if joins == "" or Cast.gone(String(e.with)):
			say = say.slice(0, int(e.alone))      # (the rest is the two of them)
		elif joins == "runs":
			say = say.slice(0, int(e.alone)) + (e.runs as Array) + say.slice(int(e.alone))
	# (Nobody joins in who has fallen.)
	say = say.filter(func(l): return not String(l).contains("|") or not Cast.gone(String(l).get_slice("|", 0)))
	var reply: String = e.get("held_reply", e.reply) if again else e.reply
	if e.has("held") and not again:
		# Next time he gives you his name.
		say.push_front("!met ~" + id)
	return {"id": "chat", "title": "Introductions", "nodes": {"start": {"say": say, "opts": [[reply, "", 2]]}}}
