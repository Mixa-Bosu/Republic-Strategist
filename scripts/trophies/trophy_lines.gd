class_name TrophyLines
extends RefCounted
## What a man says in front of the tool board when something new hangs on it: a
## line for that very piece if he has one, else for its kind (KIND). "words|joke":
## somebody else there may chuckle at it.

const KIND := {"b1": "head", "commander": "head", "commando": "head", "tactical": "head", "droideka": "head",
	"b2": "part", "b1_arm": "part", "droideka_leg": "part", "e5": "gun", "e5s": "gun", "blade": "gun",
	"tin": "small", "dice": "small", "note": "small"}

const OF := {
	"sully": {
		"head": ["It keeps looking at me.", "He had a better view from up there than I do."],
		"part": ["One of those holes is mine.", "That's as close as I like them."],
		"gun": ["Mine's better. Not by much.", "Dirty barrel. No wonder they miss."],
		"e5s": ["Nice scope he had.", "He saw me second."],
		"badge": ["We're going to need a bigger wall."],
		"photo": ["Everybody's smiling. You just can't tell.|joke"],
		"note": ["I'd have hung up a better one, sir."],
		"small": ["Well, it's not nothing."],
	},
	"crowe": {
		"head": ["First one I've seen hold still.", "Suits the wall, that."],
		"part": ["Took two of us to carry that in.", "Heavier than it looks."],
		"gun": ["I like it better from this end.", "Seen plenty of those. Never the back of one."],
		"badge": ["Good lot, those."],
		"nameplate": ["Her old plate. Hunker wouldn't let anybody throw it out."],
		"form": ["At least he signs for things."],
		"small": ["Everything counts."],
	},
	"halves": {
		"head": ["Half a droid. I can live with that.|joke", "I've dusted him. Somebody had to."],
		"part": ["Somebody else gets the other half.|joke", "You should've seen what it dripped on my deck."],
		"gun": ["Safety's on. I checked. Twice."],
		"badge": ["That's another one for the row."],
		"key": ["They'll want that back, you know."],
		"form": ["\"One item.\" That's him, all right."],
		"small": ["Don't move it. I've just wiped that shelf."],
	},
	"dumpling": {
		"head": ["It's off, isn't it, sir? Somebody checked?", "I said hello to it. Just in case."],
		"part": ["Where's the rest of it, sir?", "Is that real?"],
		"b1_arm": ["Is that a hundred, sir? A whole hundred?"],
		"gun": ["Is that one loaded?", "Can I hold it? ...No?"],
		"badge": ["Do they have ours on their wall, sir?"],
		"photo": ["Which one's the tank driver, sir?"],
		"small": ["Did we win that?"],
	},
	"finch": {
		"head": ["Next time we bring the whole droid!", "I'd have got two of them."],
		"part": ["That was still twitching when we picked it up!", "Look at the size of that!"],
		"gun": ["Can I have a go with it? One shot.", "I ran right at one of those. Well. Past one."],
		"badge": ["I wanted to keep that one!"],
		"note": ["I've done that faster, sir!"],
		"small": ["That's going up? Brilliant."],
	},
	"looker": {
		"head": ["Not much of a face, is it?", "I look good next to him."],
		"part": ["Could do with a polish.", "I'd have picked a cleaner one."],
		"blade": ["Close shave, that.|joke"],
		"gun": ["Ugly thing. Ours are ugly too, mind."],
		"badge": ["Nice. Ours has the better colours."],
		"photo": ["Somebody's got an eye. The one at the back's slouching."],
		"small": ["It's a start, sir."],
	},
	"pike": {
		"head": ["Nothing more I can do for him.|joke", "Clean cut. I've seen worse."],
		"part": ["I've set legs in a worse state than that.", "That one I'm not patching up."],
		"gun": ["I know what those do. Better up there.", "One less for me to clean up after."],
		"badge": ["I hope they've got a decent medic over there."],
		"small": ["Nobody got hurt for that one. I like it."],
	},
	"rook": {
		"head": ["One less.", "Good place for it."],
		"part": ["It stopped.", "Hm. Good."],
		"gun": ["Right way round, for once."],
		"badge": ["They earned that."],
		"key": ["That has to go back."],
		"form": ["Renn. Hm."],
		"small": ["Fine."],
	},
}


static func kind(id: String) -> String:
	return "badge" if id.begins_with("badge_") else String(KIND.get(id, id))


## One of his about the newest thing up there he has any words for, not the one
## said last. "" if he has none.
static func of(who: String, fresh: Array, last := "") -> String:
	var his: Dictionary = OF.get(who, {})
	for i in range(fresh.size() - 1, -1, -1):
		var id := String(fresh[i])
		var some: Array = his.get(id, his.get(kind(id), []))
		some = some.filter(func(l: String) -> bool: return l != last)
		if not some.is_empty():
			return some.pick_random()
	return ""
