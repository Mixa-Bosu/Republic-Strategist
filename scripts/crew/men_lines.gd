class_name MenLines
extends RefCounted
## What the men without a name in the story say to you (Aboard): a word as you
## pass (hello), and a few boxes if you stop and talk (talk). What they say to
## each other is with the crew's own chats (CrewChats, the roles "new" and
## "mate").
##
## The same rules as everywhere: a line about something that happens in the
## story, or about a man who may be dead or missing, has an "after" (SoFar).
## {place} is where the last fight was, {name} what he's called.

const HELLO_NEW := ["Sir! ...Sir.", "Commander! Nobody said you'd be walking about.", "Sir! Ready for anything, sir. ...Within reason.",
	"Is it this way to the mess, sir? I've been round twice.", "Sir. Still new, sir. You can probably tell.", "Commander! I wasn't touching it."]
const HELLO_BLOODED := ["Sir! I ducked. It worked.", "Sir. My ears are still ringing.", "Commander! Still here, sir. All of me."]
const HELLO := ["Sir.", "Commander.", "Evening, sir.", "Sir. All quiet.", "Commander. Boots are clean, sir. Look.", "Sir. Not my turn to sweep. I checked.",
	"Commander. Stew's on, sir. You can smell it from here."]
const HELLO_LEADER := ["Commander. The lads are behaving.", "Sir. Mine are all accounted for.", "Commander. If they're loud, sir, they're not mine."]
const HELLO_AS := {
	"mp": ["Sir. Nothing to report.", "Commander. Move along. ...Not you, sir."],
	"medic": ["Sir. Both knees working, I see.", "Commander. If you've got a headache, I've got a queue."],
	"pilot": ["Commander! He still won't let me touch the levers.", "Sir. I've been polishing her. She's not even mine."],
	"sniper": ["Sir. Saw you coming since the lift."],
	"heavy": ["Sir. It's as heavy as it looks, sir."],
	"ordnance": ["Sir. None of this is live, sir. ...That bit's live."],
	"arf": ["Sir! Been round the ship four times. It's round."],
	"signaller": ["Sir. I'm getting music on channel nine. Is that us?"],
	"arc": ["Commander.", "Sir. All ten fingers."],
	"barc": ["Sir. Any chance of a speeder, sir? ...Worth asking."],
	"commando": ["Sir.", "Commander. Quiet ship. I like it."],
}
const HELLO_HURT := ["Ngh. Sir.", "Only hurts when I stand, sir. And after.", "Sir. Mending, sir."]
const HELLO_SAD := ["Sir.", "...Commander.", "...Sir."]

## A new man, before his first fight.
const NEW := [
	["{name}, sir. I haven't got a proper name yet. They said that comes later.", "Some of the lads have been making suggestions. I don't like any of them."],
	["On Kamino everything's white, sir. The floors. The walls. The food.", "Somebody here has a brown mug. I looked at it for a while."],
	["We had a whole exam about living on a ship, sir.", "There was nothing in it about the queue for the stew."],
	["They tell me there's more of us than beds, sir.", "It's all right. I found a crate that's nearly the right length."],
	["It rains the whole time on Kamino. You stop hearing it.", "It's very quiet up here, sir. I don't sleep well."],
	{"after": "alive:dumpling", "say": ["Private Dumpling offered me half his ration bar, sir.", "It was the smaller half. But he'd only known me four minutes."]},
	{"after": "alive:vale", "say": ["Private Vale asked me to sign for my boots, sir. Each boot.", "I've never owned anything before. I signed twice."]},
]
## And after it.
const BLOODED := [
	["That's one done, sir. They said I'd remember it.", "I remember the noise. And that I'd put my gloves on the wrong hands."],
	["I thought they'd aim worse, sir. The droids.", "On Kamino they told us they aim worse."],
	["Not long now and I'm in the regiment, sir.", "I've been thinking about names. I had a good one yesterday and I didn't write it down."],
	["The lads made room for me at the table today, sir.", "Nobody said anything about it. They just moved up."],
]
## A private or lance corporal who has settled in.
const MAN := [
	["Kit's clean, sir. Rifle's clean.", "I've started on other people's."],
	["I've worked out the shifts, sir. If you swap with the right two lads you never have to sweep.", "I've swept every day since. I don't know what went wrong."],
	["Do you ever count the lights in the corridor, sir?", "...No. Me neither, sir."],
	["Quiet today. I don't mind quiet.", "I'll complain about it tomorrow."],
	["I'm showing the new ones where to sit in the mess, sir.", "It's mostly \"not there\"."],
	["I had a dream about droids, sir. They were very polite.", "It was the worst one yet."],
]
## Those who came from Kamino with a number and have a name now.
const NAMED := [
	["{name}, sir. I'm still getting used to hearing it.", "Somebody shouted it in the mess and I didn't turn round. Twice."],
	["I wrote my name inside my helmet, sir.", "In case one of us forgets."],
]
## A corporal and up.
const LEADER := [
	["Mine are fed, sir, and most of them have slept.", "The ones who haven't are the ones who said they would."],
	["I tell them the same three things every time, sir. Stay low. Stay together. Drink something.", "One day one of them will listen and I won't know what to do."],
	["Under fire they do exactly what I tell them, sir.", "It's getting them to wash a bowl. That's leadership."],
]
const AS := {
	"medic": [["I've counted the bacta twice, sir. Same number both times.", "It's the most relaxing thing that's happened all week."]],
	"mp": [["Somebody's been drawing on the duty roster, sir. A small tooka.", "I've opened an investigation. I have one suspect. He waved at me."]],
	"pilot": [["Sergeant Hunker let me hold the stick, sir. We were parked.", "He said I did very well."]],
	"sniper": [["People think it's about the shooting, sir. It's about lying still.", "I'm very good at lying still. Ask anyone who's had the bunk below me."]],
	"heavy": [["It's heavy, sir. That's not a complaint.", "It says so in the name."]],
	"ordnance": [["Nothing of mine is allowed near the kitchen, sir.", "I asked about the reactor as well. That was a short talk."]],
	"signaller": [["If you stand by the lift and hold still, sir, you can hear somebody's radio play.", "I've not told anyone. ...I've told everyone."]],
	"arf": [["I've scouted the whole ship, sir. Eleven good places to sit.", "Nine of them are somebody's."]],
	"arc": [["They told me ARCs don't do small talk, sir.", "...So. How's the ship?"]],
	"barc": [["Nobody will let me ride anything in the corridor, sir.", "I measured it. It'd fit."]],
	"commando": [["I was raised with three brothers and one door, sir.", "This is a lot of doors."]],
}
const HURT := [
	["It looks worse than it is, sir. I was told to say that.", "...It feels about how it looks."],
	["I'm to walk about a bit, sir. Not far. Not fast.", "I've been to the lift and back. It was quite a day out."],
]
const SAD := [
	["Not much talking today, sir.", "That's all right. We know what about."],
]
const WON := [
	["They're telling the one about {place} in the mess again, sir.", "I'm in it this time. I fall over."],
]

## A man with a character of his own, by his id in Cast: what he says instead of
## the rest (hello, talk, hurt), and on top of it after a fight he was in and
## you won (won).
##   flamsley  Casper, Dec 27: "a very capable and very kind person, he does
##             most of the guys paintjobs as he is a pretty good artist and did
##             the LAAT himself, hes super proud of it"
const OWN := {
	"flamsley": {
		"hello": ["Evening, sir. Don't lean on anything green.", "Hello, sir. Have you eaten?", "Commander! You look well, sir.",
			"Sir. You've got a scuff there. Bring it by, it'll take me a minute.", "Sir! It's only paint. It washes off. Mostly."],
		"talk": [
			["You've seen our gunship, sir? The teeth are mine. And the bird.", "Four nights. I'd have done it in three, but I kept standing back to look at it."],
			["I do most of the lads' armour, sir. They tell me what they want and that's what they get.", "And one small thing they didn't ask for. Nobody's ever told me to take it off."],
			["Hex wants his triangle done again before every drop, sir. Same place, same green.", "It never needs it. But he sleeps better, and it's only a small triangle."],
			["The strokes on the Lieutenant's armour are mine, sir. One for each man.", "He told me their names while I did it. I took my time."],
			["One of your lads asked me what he should have on his armour, sir. I said there's no hurry.", "You get to know a man first. After that it's easy. I've mixed some gold for him, for when it's time."],
			["Somebody left his helmet by my paints last night, sir. No name on it.", "There's only one man aboard who dents them on that side. It was back on his bunk by breakfast."],
		],
		"hurt": [["It's only my left, sir. I paint with the other one.", "...I did try it with this one, to see. It wasn't awful."]],
		"won": [["Quite a few scratches this time, sir. I've had a look round.", "That's all right. Scratches I can do something about."]],
	},
}

static var _last := {}        # id -> what he told you last time (so it's something else today)


static func hello(id: String) -> String:
	var t := Aboard.trooper(id)
	if t.get("wounded", false):
		return HELLO_HURT.pick_random()
	if Game.mourning() != "":
		return HELLO_SAD.pick_random()
	var own: Dictionary = OWN.get(Cast.id_in(t), {})
	if own.has("hello"):
		return (own.hello as Array).pick_random()
	if RankRules.unassigned(t):
		return (HELLO_BLOODED if int(RankRules.battles(t)[0]) > 0 and randf() < 0.6 else HELLO_NEW).pick_random()
	var cls := Classes.of(t)
	if HELLO_AS.has(cls) and randf() < 0.5:
		return HELLO_AS[cls].pick_random()
	return (HELLO_LEADER if _leads(t) and randf() < 0.6 else HELLO).pick_random()


static func _leads(t: Dictionary) -> bool:
	return Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("corporal")


## A few boxes for DialoguePanel.say_trooper.
static func talk(id: String) -> Array:
	var some := could_say(id)
	var fresh := some.filter(func(l): return str(l) != str(_last.get(id)))
	var it: Array = (fresh if not fresh.is_empty() else some).pick_random()
	_last[id] = it
	return it


## Everything he might tell you today.
static func could_say(id: String) -> Array:
	var t := Aboard.trooper(id)
	var f := Game.last_fight()
	var out := []
	var own: Dictionary = OWN.get(Cast.id_in(t), {})
	if t.get("wounded", false):
		out = own.get("hurt", HURT)
	elif Game.mourning() != "":
		out = SAD
	elif own.has("talk"):
		out = own.talk + (own.get("won", []) if not f.is_empty() and bool(f.won) and (f.men as Dictionary).has(id) else [])
	elif RankRules.unassigned(t):
		out = BLOODED if int(RankRules.battles(t)[0]) > 0 else NEW
	else:
		out = (LEADER if _leads(t) else MAN) + AS.get(Classes.of(t), [])
		if t.get("kamino", false) and CloneNames.has_name(t):
			out += NAMED
		if not f.is_empty() and bool(f.won) and (f.men as Dictionary).has(id):
			out += WON
	return SoFar.open(out).filter(func(l): return CrewTalk._names_known({"say": l})).map(func(l): return (l as Array).map(func(w): return String(w).replace("{name}", String(t.get("name", ""))).replace("{place}", String(f.get("place", "")))))
