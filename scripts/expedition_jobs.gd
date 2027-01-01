class_name ExpeditionJobs
extends RefCounted
## The small jobs the other regiments have for a few of your men
## (expeditions.gd), and what their commanders say about them.
##
## JOBS goes by the regiment's key. One that isn't in there gets ANYBODY: add a
## regiment and its expeditions work, give it a row and they are its own. The same
## goes for what its commander says: WORDS, or PLAIN.
##
## A job: "men" and "turns"; "best" = the classes that do it well (better odds,
## half the risk); "need" = a class there has to be one of; "odds" = percent, the
## start of Expeditions.chance(); "risk" = the odds that a man is hurt; "train" =
## {skill: points} for every man (skills.gd), "loot" = what they bring back and
## "find" = what else they may come across (intel, part, scrap), if it goes well;
## "from" = the step of Contacts.STEPS it takes; "on" = the kinds of world it can
## be on (Terrain.biome_key), else ContactJobs.LIKES; "say" = how he puts it.

const JOBS := {
	"38": [
		{"id": "repair", "title": "Repair crew", "icon": "wrench", "men": 2, "turns": 3, "best": ["ordnance", "pilot"], "odds": 75, "risk": 0.05,
			"train": {"salvage": 2}, "loot": {"supplies": 15}, "find": "scrap",
			"say": "Two of the ladies have blown a repulsor, sir. Could you spare me two men who know which end of a spanner to hold?"},
		{"id": "loading", "title": "Loading crew", "icon": "crate", "men": 2, "turns": 3, "best": ["infantry", "heavy"], "odds": 85, "risk": 0.05,
			"train": {"endurance": 2}, "loot": {"supplies": 20}, "find": "",
			"say": "Four hundred crates, sir, and every one of them goes up a ramp. Two strong backs would do. I'd carry some myself, but I've been asked not to."},
		{"id": "mortar", "title": "Mortar line", "icon": "bomb", "men": 2, "turns": 4, "best": ["ordnance", "heavy"], "odds": 65, "risk": 0.1,
			"train": {"aim": 3}, "loot": {"credits": 55}, "find": "scrap",
			"say": "My mortar crews could do with two more pairs of hands, sir. And two more pairs of ears. They've worn out the ones they had."},
		{"id": "outrider", "title": "Outrider", "icon": "arrow", "men": 1, "turns": 4, "best": ["barc", "arf"], "odds": 60, "risk": 0.15,
			"train": {"awareness": 2, "reflexes": 1}, "loot": {"credits": 45}, "find": "intel",
			"say": "I need somebody quick to ride ahead of the tanks and see what's behind the hill, sir. They don't like surprises, the dears."},
		{"id": "convoy", "title": "Convoy guard", "icon": "shield", "men": 3, "turns": 5, "best": ["infantry", "mp"], "odds": 65, "risk": 0.15,
			"train": {"awareness": 2, "aim": 1}, "loot": {"supplies": 30}, "find": "part",
			"say": "A convoy of ours goes out every morning and comes back a crate or two short. I'd like three of yours to sit on top of it and look unfriendly."},
		{"id": "guard", "title": "Tank guard", "icon": "tank", "men": 3, "turns": 6, "best": ["infantry", "mp"], "odds": 60, "risk": 0.2,
			"train": {"reflexes": 2, "awareness": 2}, "loot": {"supplies": 30}, "find": "scrap",
			"say": "I'm short of men to walk beside the tanks, sir. They will wander off. The men, I mean. Could I borrow three of yours?"},
		{"id": "recovery", "title": "Tank recovery", "icon": "lift", "men": 3, "turns": 5, "best": ["ordnance", "signaller"], "need": "ordnance", "odds": 60, "risk": 0.15, "from": 1,
			"train": {"salvage": 3, "endurance": 1}, "loot": {"supplies": 35}, "find": "part",
			"say": "One of the ladies has sat down in a field, sir, and she won't get up. I'd like three of yours to go and fetch her. Do ask them to be polite."},
		{"id": "sweep", "title": "City sweep", "icon": "city", "men": 4, "turns": 8, "best": ["mp", "infantry"], "odds": 50, "risk": 0.25, "from": 2,
			"train": {"reflexes": 3, "aim": 3}, "loot": {"credits": 100, "supplies": 20}, "find": "intel",
			"say": "We've taken a city, sir, and my crews won't go indoors. Can't see the tanks from there. Might I have four of yours for the houses?"},
	],
	"496": [
		{"id": "relay", "title": "Frozen relay", "icon": "comm", "men": 2, "turns": 3, "best": ["signaller", "ordnance"], "on": ["mygeeto"], "odds": 70, "risk": 0.1,
			"train": {"endurance": 1, "salvage": 1}, "loot": {"credits": 40}, "find": "intel",
			"say": "Our relay has frozen solid. It does that. My signaller has too, slightly. Could you lend me two men?"},
		{"id": "gloves", "title": "Kit trials", "icon": "fist", "men": 1, "turns": 3, "best": ["infantry", "medic"], "odds": 85, "risk": 0.05,
			"train": {"endurance": 2}, "loot": {"supplies": 10}, "find": "part",
			"say": "We've some new gloves to try out, General. I'll need a man with the usual number of fingers. For comparison."},
		{"id": "depot", "title": "Buried depot", "icon": "crate", "men": 2, "turns": 4, "best": ["ordnance", "heavy"], "need": "ordnance", "on": ["mygeeto"], "odds": 65, "risk": 0.1,
			"train": {"salvage": 2, "endurance": 1}, "loot": {"supplies": 30}, "find": "part",
			"say": "There's a depot of ours under that snow somewhere. I'd like two men and two shovels, sir. The shovels I have."},
		{"id": "rope", "title": "Lava crossing", "icon": "fire", "men": 2, "turns": 4, "best": ["arf", "infantry"], "on": ["mustafar"], "odds": 60, "risk": 0.2,
			"train": {"reflexes": 2, "endurance": 1}, "loot": {"credits": 60}, "find": "",
			"say": "We've a rope over a river, General, and somebody ought to stand at each end of it. The river's on fire. One gets used to it."},
		{"id": "watch", "title": "Ridge watch", "icon": "eye", "men": 2, "turns": 5, "best": ["sniper", "arf"], "need": "sniper", "odds": 65, "risk": 0.15,
			"train": {"awareness": 3}, "loot": {"credits": 55}, "find": "intel",
			"say": "I need two pairs of eyes on a ridge, General. It's a little fresh up there. Nothing a brisk walk won't cure."},
		{"id": "search", "title": "Storm search", "icon": "med", "men": 3, "turns": 6, "best": ["medic", "arf"], "need": "medic", "odds": 60, "risk": 0.2,
			"train": {"awareness": 2, "endurance": 2}, "loot": {"supplies": 30}, "find": "part",
			"say": "I've men to find in a storm, and not enough men to look. I'd like three of yours. They may complain about the wind. Mine used to."},
		{"id": "night", "title": "Night in the storm", "icon": "cloud", "men": 3, "turns": 5, "best": ["sniper", "commando"], "odds": 50, "risk": 0.2, "from": 1,
			"train": {"stealth": 3, "aim": 1}, "loot": {"credits": 90}, "find": "scrap",
			"say": "The droids only move when they're sure nobody could be out in it. I'd like three men out in it, sir."},
		{"id": "winter", "title": "Winter quarters", "icon": "bed", "men": 4, "turns": 8, "best": ["ordnance", "infantry"], "need": "ordnance", "on": ["mygeeto"], "odds": 60, "risk": 0.15, "from": 2,
			"train": {"endurance": 4, "salvage": 2}, "loot": {"supplies": 50}, "find": "part",
			"say": "I'm building a hut, General. It'll take four men and rather a lot of nails. We've tried it without the nails."},
	],
	"91": [
		{"id": "scout", "title": "Scouting", "icon": "eye", "men": 1, "turns": 3, "best": ["arf", "barc"], "odds": 65, "risk": 0.15,
			"train": {"stealth": 2}, "loot": {"credits": 30}, "find": "intel",
			"say": "I need one man. Quiet. ...You'll have him back."},
		{"id": "wires", "title": "Wire cutting", "icon": "cutter", "men": 2, "turns": 3, "best": ["signaller", "ordnance"], "odds": 70, "risk": 0.1,
			"train": {"stealth": 1, "salvage": 1}, "loot": {"credits": 50}, "find": "scrap",
			"say": "Two men. Two cutters. Nobody will know it was us."},
		{"id": "hide", "title": "Under a bush", "icon": "ghost", "men": 1, "turns": 5, "best": ["sniper", "arf"], "on": ["felucia", "kashyyyk"], "odds": 65, "risk": 0.1,
			"train": {"stealth": 2, "awareness": 2}, "loot": {"credits": 45}, "find": "intel",
			"say": "One man. One bush. He'll need to lie still for a while. ...Send one who doesn't hum."},
		{"id": "bridge", "title": "Bridge job", "icon": "bomb", "men": 3, "turns": 4, "best": ["ordnance", "arc"], "need": "ordnance", "odds": 55, "risk": 0.2,
			"train": {"reflexes": 2, "stealth": 1}, "loot": {"credits": 80}, "find": "scrap",
			"say": "There's a bridge. By the end of the week it should be two halves of a bridge. Three men."},
		{"id": "stores", "title": "Stores raid", "icon": "crate", "men": 4, "turns": 4, "best": ["infantry", "barc"], "odds": 55, "risk": 0.25, "from": 1,
			"train": {"salvage": 2, "reflexes": 1}, "loot": {"supplies": 35}, "find": "part",
			"say": "Their stores. Our crates. I need four who can run with something heavy."},
		{"id": "ambush", "title": "Ambush", "icon": "bolt", "men": 3, "turns": 5, "best": ["sniper", "ordnance"], "odds": 50, "risk": 0.25,
			"train": {"aim": 3, "stealth": 1}, "loot": {"credits": 90}, "find": "scrap",
			"say": "Three men. One road. You'll have them back."},
		{"id": "track", "title": "Manhunt", "icon": "target", "men": 2, "turns": 6, "best": ["sniper", "arf"], "need": "sniper", "odds": 50, "risk": 0.2, "from": 1,
			"train": {"aim": 2, "awareness": 2}, "loot": {"credits": 100}, "find": "intel",
			"say": "A tactical droid. It moves at night. I'd like two of yours."},
		{"id": "deep", "title": "Behind the lines", "icon": "map", "men": 2, "turns": 8, "best": ["arf", "commando"], "need": "arf", "odds": 50, "risk": 0.25, "from": 2,
			"train": {"stealth": 4, "awareness": 2}, "loot": {"credits": 130}, "find": "intel",
			"say": "Two men. A long way out. You won't hear from them. ...That's how you'll know it's going well."},
	],
	"50": [
		{"id": "dig", "title": "Digging in", "icon": "shield", "men": 2, "turns": 3, "best": ["ordnance", "mp"], "odds": 80, "risk": 0.05,
			"train": {"endurance": 2}, "loot": {"supplies": 15}, "find": "",
			"say": "I've a trench to dig and it keeps filling up. Two men would do."},
		{"id": "jungle", "title": "Jungle sweep", "icon": "patrol", "men": 3, "turns": 5, "best": ["medic", "arf"], "need": "medic", "on": ["felucia", "kashyyyk", "mimban"], "odds": 60, "risk": 0.2,
			"train": {"awareness": 2, "stealth": 1}, "loot": {"supplies": 30}, "find": "part",
			"say": "Three men for a jungle, if you can spare them. I'll put them next to mine. They'll learn something."},
		{"id": "foot", "title": "Long patrol", "icon": "arrow", "men": 4, "turns": 8, "best": ["infantry", "sniper"], "odds": 60, "risk": 0.2, "from": 1,
			"train": {"endurance": 3, "aim": 2}, "loot": {"supplies": 40}, "find": "intel",
			"say": "Long patrol. I'm four men short. Tell them to bring dry socks, sir. It won't help, but they'll feel better."},
	],
}

const ANYBODY := [
	{"id": "run", "title": "Supply run", "icon": "crate", "men": 2, "turns": 3, "best": ["pilot", "infantry"], "odds": 80, "risk": 0.05,
		"train": {"salvage": 1, "reflexes": 1}, "loot": {"supplies": 15}, "find": "part",
		"say": "We've a supply run going out with two empty seats, sir. Could you fill them?"},
	{"id": "range", "title": "Range days", "icon": "aim", "men": 2, "turns": 3, "best": ["sniper", "infantry"], "odds": 90, "risk": 0.02,
		"train": {"aim": 2}, "loot": {"credits": 20}, "find": "",
		"say": "We've a range set up and more power packs than we know what to do with, sir. Send me two who'd like the practice."},
	{"id": "gate", "title": "Gate watch", "icon": "door", "men": 2, "turns": 4, "best": ["mp", "infantry"], "odds": 75, "risk": 0.1,
		"train": {"awareness": 3}, "loot": {"credits": 45}, "find": "intel",
		"say": "There's a gate down here with nobody standing at it, sir. Two of yours would do nicely."},
	{"id": "aid", "title": "Aid station", "icon": "med", "men": 1, "turns": 4, "best": ["medic"], "need": "medic", "odds": 80, "risk": 0.05,
		"train": {"endurance": 2, "reflexes": 1}, "loot": {"supplies": 15}, "find": "",
		"say": "Our aid station could use one more pair of steady hands, sir. He'll be kept busy."},
	{"id": "wreck", "title": "Wreck salvage", "icon": "wrench", "men": 3, "turns": 5, "best": ["ordnance", "pilot"], "need": "ordnance", "odds": 65, "risk": 0.1,
		"train": {"salvage": 3}, "loot": {"supplies": 30}, "find": "scrap",
		"say": "A droid lander came down in one piece, sir. We'd like it in a lot more. Three men with tools?"},
	{"id": "listen", "title": "Forward post", "icon": "ghost", "men": 2, "turns": 5, "best": ["arf", "signaller"], "odds": 55, "risk": 0.2,
		"train": {"stealth": 3}, "loot": {"credits": 70}, "find": "intel",
		"say": "I want two men close enough to hear the droids talk, sir. They never say much. It's where they say it that helps."},
	{"id": "walk", "title": "Long patrol", "icon": "arrow", "men": 4, "turns": 7, "best": ["infantry", "barc"], "odds": 60, "risk": 0.2, "from": 1,
		"train": {"endurance": 2, "awareness": 2}, "loot": {"supplies": 35}, "find": "part",
		"say": "It's a long patrol and I'm four short, sir. They'll be walking most of it."},
]

## What he says when you send them, and how it went: home, home with somebody
## hurt, for nothing ("fail"), or without one of them ("dead"; "lost" = more than
## one). A 1 after it: there was only the one man.
const WORDS := {
	"38": {
		"send": ["Much obliged, sir. I'll have them back with clean hands. No. I'll have them back.", "Splendid. I'll introduce them to the tanks first. It's only manners.",
			"Oh, they look sturdy! Thank you, sir.", "Marvellous. They can have the seats by the engine. It's warm, and it hums.", "You're very good to us, sir. I'll send them home with a story."],
		"home": ["Your men are on their way home, sir. Splendid fellows. One of them hugged a tank.", "All done, sir! They can have a lift home. She insisted.",
			"They're coming back to you, sir. A bit of grease on them. I think it suits them.", "Every man present and polished, sir. Well. Present.", "Lovely work, all of them. The tank crews have asked if we can keep them. I said I'd ask."],
		"hurt": ["They're coming home, sir, with a few dents. The good kind. They'll mend.", "It got a little lively, sir. They're patched up and on their way. I gave them the good shuttle."],
		"fail": ["They're coming home, sir. It didn't come off, I'm afraid. They did try. So did the tank.", "No luck this time, sir. Nobody's fault. Well. The droids'."],
		"dead": ["I've bad news, sir. One of your men isn't coming home. I've had the engines switched off for him.", "I'm so sorry, sir. We lost one of yours. My crews are carrying him to the shuttle. They asked to."],
		"send1": ["Much obliged, sir. I'll have him back with clean hands. No. I'll have him back.", "Splendid. I'll introduce him to the tanks first. It's only manners."],
		"home1": ["Your man's on his way home, sir. Splendid fellow. He waved at the tanks.", "All done, sir! He's asked if he may come again. I said I'd ask."],
		"hurt1": ["He's coming home, sir, with a few dents. The good kind. He'll mend."],
		"fail1": ["He's coming home, sir. It didn't come off, I'm afraid. He did try."],
		"trap": ["Your men never came back to the column, sir. There's shooting on {world}, and it isn't us. Their signal's jammed, so we can't say where. My gunship will put you down as near as she dares. Bring two men. I'll lend you one of mine."],
		"saved": ["All of them, sir? Oh, well done. Well done indeed. I've told the ladies. One of them blew her horn."],
		"some": ["You brought back who you could, sir. Nobody could have asked for more. We'll find out where they took the rest."],
		"taken": ["The shooting's stopped on {world}, sir. Your men were seen being marched off. Alive. I am so very sorry."]},
	"496": {
		"send": ["Thank you, sir. I'll see they get gloves.", "Good. I've told the cook. There'll be something hot, for a minute or so.",
			"Much obliged, General. They'll want a second pair of socks. And a third.", "I'll meet them at the ramp, sir. It's easy to miss the ground in this.", "Kind of you, sir. We've kept them a place out of the wind. Nearly out of it."],
		"home": ["Your men are on their way back, General. They've stopped complaining. It took a few days.", "They're coming home, sir. You may have to chip one of them out of his boots.",
			"All done, General. They were quite good. One of them took his hood off to say so.", "On their way, sir. They'll find your ship rather stuffy.", "Good men, sir. They've learned to sleep standing up. I'd let them lie down for a bit."],
		"hurt": ["They're coming back, sir. A little frostbite, and one of the droids could aim. My medic's seen to them.", "They're on their way, General. Not all of it was the weather. They'll mend in the warm."],
		"fail": ["It didn't work, General. The weather was against it. So were the droids.", "They're coming back empty-handed, sir. Cold hands, too. I'd give them something warm."],
		"dead": ["I'm sorry, General. One of yours isn't coming back. My men stood out in it with him until the shuttle came.", "You've lost a man down here, sir. He did everything I asked. I wish I'd asked for less."],
		"send1": ["Thank you, sir. I'll see he gets a hat.", "Much obliged, General. He'll want a second pair of socks. And a third."],
		"home1": ["Your man's on his way back, General. He's stopped complaining. It took a few days.", "On his way, sir. He'll find your ship rather stuffy."],
		"hurt1": ["He's on his way, General. A little frostbite, and a little blaster. He'll mend in the warm."],
		"fail1": ["It didn't work, General. He's coming back empty-handed. Cold hands, too."],
		"trap": ["Bad news, General. Your men have walked into an ambush on {world}. We had a signal, and then we had snow on every channel. My pilot can put you down near them. Near is the best he can do. Bring two men. I'll lend you my medic. They'll want him."],
		"saved": ["All of them back. I'm in your debt, General. I don't say that often. One's lips stick."],
		"some": ["You got some of them out, General. I've sent men up a ridge to see where the others were taken."],
		"taken": ["It's gone quiet on {world}, General. The droids took them prisoner. On their feet, my lookout says. I'm sorry."]},
	"91": {
		"send": ["Thank you. ...You'll get back what you lent.", "Good.", "I'll watch them. They won't know.", "They'll do."],
		"home": ["On the way back. Good work. ...I said so. Out loud.", "It's done. They're on their way.", "Home by tonight. Nobody saw them. ...I did.", "They were quiet. I liked that."],
		"hurt": ["On the way back. Hurt. Kept quiet about it, too. ...I liked that.", "It went loud. They got out. See to them first."],
		"fail": ["It didn't work. ...They're on the way back.", "Too many droids. I called it off. They wanted to stay."],
		"dead": ["We lost one of yours. ...I was there. He wasn't alone.", "One of them isn't coming back. I'm sorry. ...I don't say that much."],
		"send1": ["Good.", "I'll watch him. He won't know.", "He'll do."],
		"home1": ["He's on the way back. Good work. ...I said so. Out loud.", "Home by tonight. Nobody saw him. ...I did."],
		"hurt1": ["On the way back. Hurt. Kept quiet about it, too. ...I liked that."],
		"fail1": ["It didn't work. ...He's on the way back."],
		"trap": ["Ambush, on {world}. Your men are pinned. Signal's jammed. ...I know roughly where. Not where. Bring two. One of mine is at the gunship already."],
		"saved": ["You went back for them. All of them. ...We don't forget that."],
		"some": ["Some of them. ...We'll find the others. We're good at that."],
		"taken": ["They took them. Alive. ...I saw the tracks on {world}. I know where they're held."]},
	"50": {
		"send": ["Thank you, sir. I'll put them in the middle of the line.", "Right. We'll show them where not to step.", "Good of you, sir. They'll be tired. They'll be all right."],
		"home": ["Your men are coming home, sir. Wetter than you gave them to me. They did all right.", "They're on their way, sir. They walked every step of it.", "Done, sir. They can take their boots off now. I'd open a door first."],
		"hurt": ["They're coming home, sir. Knocked about a bit. Not one of them dropped his pack."],
		"fail": ["It didn't come off, sir. They're walking back. We'll give it another go."],
		"dead": ["I've lost one of yours, sir. I'm sorry. We carried him out. Nobody gets left in there."],
		"trap": ["Your men have been jumped on {world}, sir. I can hear the shooting. With the jamming I can't tell you where it is. Bring two men, and I'll give you one of mine. He's good at finding people."],
		"saved": ["You got every one of them out, sir. On foot. My lot have talked about nothing else. Thank you."],
		"some": ["You got some of them back, sir. It's more than most would have tried. We'll keep looking for the rest."],
		"taken": ["They've been marched off, sir. Alive, all of them. We followed as far as we could, on {world}. I'm sorry."]},
}
const PLAIN := {
	"send": ["Thank you, sir. We'll look after them.", "Much appreciated, sir. They'll be busy.", "Good of you, sir. We'll meet them when they land."],
	"home": ["All done, sir. Your men are on their way home.", "They did well, sir. They're on the shuttle now.", "You can have them back, sir. I'd have kept them if I could."],
	"hurt": ["They're on their way home, sir. It got rough. They'll need your medic.", "It's done, sir, but not everybody got out without a scratch. I'm sorry."],
	"fail": ["It didn't work out, sir. They're on their way home.", "Too many droids, sir. We had to pull them out. They gave it a good go."],
	"dead": ["One of yours isn't coming back, sir. I'm sorry. I'd hoped to send you better news.", "We lost one of yours, sir. He was a good man to have beside us. I'm sorry."],
	"send1": ["Thank you, sir. We'll look after him.", "Much appreciated, sir. He'll be busy."],
	"home1": ["All done, sir. Your man's on his way home.", "You can have him back, sir. I'd have kept him if I could."],
	"hurt1": ["He's on his way home, sir. It got rough. He'll need your medic."],
	"fail1": ["It didn't work out, sir. He's on his way home."],
	"lost": ["More than one of yours isn't coming back, sir. I'm sorry. I should have pulled them out sooner."],
	# (an ambush, and how it ended: Ambush)
	"trap": ["Your men have been ambushed on {world}, sir. They're holding, but their signal's jammed and we can't tell where they are. Our gunship can put you down close by. Bring two men. One of ours goes with you."],
	"saved": ["You got them all out, sir. I don't know many who'd have gone themselves. Thank you."],
	"some": ["You got out who you could, sir. We'll find out where they've taken the rest."],
	"taken": ["The droids have taken them, sir. Alive, as far as we know. They're being held on {world}."],
	"trap1": ["Your man's been ambushed on {world}, sir. He's holding, but his signal's jammed and we can't tell where he is. Our gunship can put you down close by. Bring two men. One of ours goes with you."],
	"saved1": ["You got him out, sir. I don't know many who'd have gone themselves. Thank you."],
	"taken1": ["The droids have taken him, sir. Alive, as far as we know. He's being held on {world}."],
}

## One a save knows and this list doesn't.
const GONE := {"id": "", "title": "Expedition", "icon": "patrol", "men": 1, "turns": 3, "best": [], "odds": 75, "risk": 0.1, "train": {}, "loot": {}, "find": "", "say": ""}


static func all(reg: String) -> Array:
	return JOBS.get(reg, ANYBODY)


static func find(reg: String, id: String) -> Dictionary:
	for j in all(reg) + ANYBODY:
		if String(j.id) == id:
			return j
	return GONE


static func words(reg: String, what: String, men := 2) -> Array:
	var his: Dictionary = WORDS.get(reg, PLAIN)
	if men == 1 and PLAIN.has(what + "1"):
		what += "1"
	return his.get(what, PLAIN[what])
