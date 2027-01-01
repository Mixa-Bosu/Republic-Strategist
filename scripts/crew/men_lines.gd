class_name MenLines
extends RefCounted
## What the men without a name in the story say to you (Aboard): a word as you
## pass or stop (hello), and a few boxes if you have a casual chat (Casual picks
## from could_say). What they say to each other is with the crew's own chats
## (CrewChats, the roles "new" and "mate").
##
## The same rules as everywhere: a line about something that happens in the
## story, or about a man who may be dead or missing, has an "after" (SoFar).
## {place} is where the last fight was, {name} what he's called.

const HELLO_NEW := ["Sir! ...Sir.", "Commander! Nobody said you'd be walking about.", "Sir! Ready for anything, sir. ...Within reason.",
	"Is it this way to the mess, sir? I've been round twice.", "Sir. Still new, sir. You can probably tell.", "Sir! I've been practising my salute. Was that it?", "Commander! I know where I'm going, sir. I'm just not going there yet.", "Commander! I wasn't touching it."]
const HELLO_BLOODED := ["Sir! I ducked. It worked.", "Sir. My ears are still ringing.", "Commander! Still here, sir. All of me."]
const HELLO := ["Sir.", "Commander.", "Evening, sir.", "Sir. All quiet.", "Commander. Boots are clean, sir. Look.", "Sir. Not my turn to sweep. I checked.",
	"Commander. Stew's on, sir. You can smell it from here.",
	"Sir. Need a hand with anything?", "Commander. Just stretching my legs.", "Sir. I'm on my way somewhere, honest.", "All quiet, sir. Bit too quiet. No, it's fine.",
	"Commander. Didn't see you there. Didn't hear you, either.", "Sir. Still here, sir.", "Commander. I've just sat down. ...I've just stood up."]
const HELLO_LEADER := ["Commander. The squad's behaving.", "Sir. Mine are all accounted for.", "Commander. If they're loud, sir, they're not mine.", "Sir. They've eaten, they've washed, they're plotting something.", "Commander. One of mine's only got one boot on, sir. I've not asked."]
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
	["{name}, sir. I haven't got a proper name yet. They said that comes later.", "Some of the others have been making suggestions. I don't like any of them."],
	["On Kamino everything's white, sir. The floors. The walls. The food.", "Somebody here has a brown mug. I looked at it for a while."],
	["We had a whole exam about living on a ship, sir.", "There was nothing in it about the queue for the stew."],
	["They tell me there's more of us than beds, sir.", "It's all right. I found a crate that's nearly the right length."],
	["It rains the whole time on Kamino. You stop hearing it.", "It's very quiet up here, sir. I don't sleep well."],
	{"after": "alive:dumpling", "say": ["Private Dumpling offered me half his ration bar, sir.", "It was the smaller half. But he'd only known me four minutes."]},
	{"after": "alive:vale", "say": ["Private Vale asked me to sign for my boots, sir. Each boot.", "I've never owned anything before. I signed twice."]},
	["They let us look at the galaxy map on Kamino once, sir. For a whole afternoon.", "It's a lot bigger when you're in it."],
	["I've done four hundred practice landings, sir. In a room.", "The room didn't move."],
	["I said \"permission to speak\" to a man at breakfast, sir.", "He said, \"It's a queue.\""],
	["Somebody sent me to ask for a long weight, sir. I stood there for an hour.", "I've just worked it out."],
	["I'd never seen Kamino from the outside before, sir.", "I had my eyes shut for the first bit. The second bit was very nice."],
	["It's strange, sir, nobody shouting. On Kamino, if nobody was shouting, you'd done something."],
	["I've got my own hook, sir. For my helmet.", "It's just a hook. But there's nobody else's helmet on it."],
	["One of the others asked me where I'm from, sir. I said Kamino.", "He said, \"Small world.\""],
	["I read the whole safety card in the gunship, sir. There's a picture of a man jumping out of it.", "He's smiling. I didn't know you were meant to smile."],
	["I was told to get some sleep, sir. I lay there for six hours, getting ready to."],
	["I know the names of two hundred ships and eleven kinds of droid, sir.", "Nobody ever said how you open the caf machine."],
]
## And after it.
const BLOODED := [
	["That's one done, sir. They said I'd remember it.", "I remember the noise. And that I'd put my gloves on the wrong hands."],
	["I thought they'd aim worse, sir. The droids.", "On Kamino they told us they aim worse."],
	["Not long now and I'm in the regiment, sir.", "I've been thinking about names. I had a good one yesterday and I didn't write it down."],
	["They made room for me at the table today, sir.", "Nobody said anything about it. They just moved up."],
	["I had something all ready to shout when we charged, sir. I'd practised it.", "I shouted \"sorry\"."],
	["They don't tell you how much of it's running, sir.", "And then how much of it's sitting behind a wall with a man you've only just met."],
	["I brought a bit of a droid back, sir. It's a finger.", "Then the man in the next bunk showed me his. He's got the whole hand."],
	["I kept my eyes open the whole time, sir. That's all I'd asked myself for."],
	["I didn't know you could get that thirsty, sir.", "I've had four cups of water since. I'm only doing it for fun now."],
	["I went through my kit after, sir. I'd carried six spare power packs all that way, and I'd fired four shots.", "Two of those were at a door."],
	["Somebody asked me what it was like, sir, and I said loud.", "I've been lying awake thinking of better ones."],
]
## Anybody, even if he came aboard this morning.
const ANYBODY := [
	["Somebody's written \"other side\" on both sides of the hangar door, sir.", "I've been through it six times."],
	["I had a letter, sir. It was from Stores. They want a belt back that I never had.", "I've sent them one. I don't know whose it is."],
	["They've put up a notice about the notices, sir. It's covering one of the notices.", "Nobody's sure if we're allowed to move it."],
	["There's a knack to the washroom tap, sir. Quarter turn, bang it, quarter turn back.", "I've seen officers go without."],
	["I asked Stores for thinner socks, sir. He asked if I was going somewhere nice."],
	["There's one man who laughs at everything, sir, and one who never laughs at all, and they sit together.", "Nobody else gets any eating done."],
	["I dropped a grenade once, sir, in training. It was a dummy. We all got down.", "I was next to it for ages. I felt very close to it by the end."],
	["I found an old field manual, sir. Somebody's drawn a moustache on every trooper in it. Four hundred pages.", "I'd like to shake his hand."],
	{"after": "!lift", "say": ["I got in the lift to have a quiet think, sir, and it went up. So I had it in the cockpit.", "Sergeant Hunker helped."]},
	["There's a draught on this deck, sir, and nobody can find where it's from.", "We've stopped looking. Nobody wants to be the one who finds it."],
	["I had a haircut, sir. It's the same as yesterday's. It's the same as everybody's.", "I feel like a new man."],
	["We were playing catch in the hangar, sir, with a wheel nut. There's a dent in one of the crates.", "We've said it was you. I hope that's all right."],
	["Somebody's teaching a cleaning droid to salute, sir. It's got no arms.", "It's doing its best."],
	["I went round the deck the wrong way this morning, sir, just to see. You meet everybody."],
	["I had something in my boot all day yesterday, sir. I was going to look, and then I thought, no, let's see how it goes.", "It was a nut. It went badly."],
	["There's a queue for the caf machine, sir, and it's been broken since this morning.", "I told them. They know. They like the queue."],
	["I like the bit just after you take your helmet off, sir, when your ears don't know what to do."],
	["They say you can't smell a thing through these filters, sir. You can, though. You can smell lunch."],
	["The new blankets came, sir. They're the old blankets. They've been washed, and now they're all different sizes."],
	["There's somebody's name on my rifle strap, sir. It isn't mine.", "I look for him whenever there's a list."],
	["You can get all the way from the stores to the lift in your socks, sir, in one slide.", "So I've heard."],
	["I cut my thumb opening a field dressing, sir.", "So that was handy."],
	["I do a really good closing door, sir. Just with my mouth. I did it behind two men this morning and they both ran."],
	["There was a crate marked \"urgent\" right at the back of the stores, sir. It's older than the ship. We've just got it open.", "Hats."],
	["I don't mind heights, sir. I don't even mind the edge.", "It's when the man behind you says \"ooh\"."],
	["There's a word puzzle going round the bunk room, sir. We've got one left. Six letters, a kind of boat.", "If you know any boats, sir."],
	["I lent a man my torch, sir, and he lent it to somebody else. I've followed it round the whole ship.", "It's having a better day than I am."],
	["You get the odd hour where nobody's told you to do anything, sir. I never know where to stand."],
	["I've been working on my signature, sir. It's got a loop in it.", "Stores say a tick will do."],
	["There's a picture of a beach up in the bunk room, sir. Nobody knows who put it there.", "We've all picked a spot."],
]
## Anybody who has been here a while and seen a few landings.
const SETTLED := [
	["Somebody snores on three notes, sir. We've worked out it's nearly a march."],
	["The man in the next bunk does push-ups in the dark, sir. He counts under his breath.", "He's skipping some."],
	["I swapped two clean pairs of socks for a night in the top bunk, sir. You can touch the ceiling.", "Somebody's written \"hello\" up there."],
	["We've been arguing for four days about what a speeder bike weighs, sir. We could look it up.", "Nobody wants to look it up."],
	["There's half a game of dejarik on a table in the bunk room, sir. It's been there a week. I moved one of the pieces.", "Next morning somebody'd moved one back."],
	["My bunk's above the air pump, sir. It's a dreadful noise.", "Last night it stopped, and the whole room woke up."],
	["The deck's warm in one place, sir, just by the bunks. I always stop there to do my laces.", "I've got the best laces on the ship."],
	["I won a tin at cards, sir. No label on it. We've had a bet on for a month.", "Nobody'll let me open it."],
	["I used to scratch a line by my bunk for every planet, sir. Somebody painted over it.", "So now I've never been anywhere."],
	["I sat next to a farmer on a transport once, sir. He told me about water for three hours.", "I had no idea about water."],
	["I've got a leaf in my ration tin, sir. It was stuck to me after a landing. I don't know which planet.", "It's still green."],
	["I got told off for smiling in a briefing, sir. I wasn't smiling.", "It's what my face does when I've lost track."],
	["I knew a man who could open any crate without a bar, sir. He'd lean on it and have a chat.", "They posted him to Stores. They've had to move the crates."],
	["I whistle when I reload, sir. I didn't know I did it. They had to tell me.", "The droids must think we're having a lovely time."],
	["I stood guard on a door for a whole night once, sir. Then they came and told me which side I was meant to be on."],
	["One of them's brought a jar of sand back from somewhere, sir. He says it's for scrubbing pans.", "It's next to his bunk. He's put a little flag in it."],
	["A bird got into the gunship on the last landing, sir. It came all the way up with us. Nobody's seen it since.", "We've been leaving crumbs out."],
	["You get issued one spoon, sir, for your whole service. I've seen a man go back into a burning tent."],
	["My locker's got a dent in it the shape of somebody's head, sir. It was there when I got it.", "It fits me, though."],
	["I always say \"right, then\" before a jump, sir. Just to myself. I said it out loud last time.", "The whole row said it back."],
	["I went to sleep in the gunship after the last drop, sir. They shut the doors on me.", "It's very peaceful. I'd do it again."],
	["I've had the same ration bar in my pouch since Kamino, sir. It's for emergencies.", "We've had a few. None of them were bad enough."],
]

## A private or lance corporal who has settled in.
const MAN := [
	["Kit's clean, sir. Rifle's clean.", "I've started on other people's."],
	["I've worked out the shifts, sir. If you swap with the right two people you never have to sweep.", "I've swept every day since. I don't know what went wrong."],
	["Do you ever count the lights in the corridor, sir?", "...No. Me neither, sir."],
	["Quiet today. I don't mind quiet.", "I'll complain about it tomorrow."],
	["I'm showing the new ones where to sit in the mess, sir.", "It's mostly \"not there\"."],
	["I had a dream about droids, sir. They were very polite.", "It was the worst one yet."],
	["I know which deck plate squeaks, sir. I know which officer it squeaks for, as well."],
	["I caught myself saying \"back when I joined\" this morning, sir. Nobody stopped me.", "I did another ten minutes."],
	["I used to fold my kit like the picture in the book, sir. Now I fold it like the man in the next bunk.", "His fits in."],
	["I got to the good brush before anybody else was up, sir. I didn't need it for anything.", "I just walked about with it."],
	["One of the new ones asked me if it gets easier. I said, which bit? He said the boots.", "I said no, sir."],
	["I mended a buckle yesterday, sir. First go. It was the best thing I did all week, and there was nobody there."],
	["I've got two jokes, sir. I do one on the way down and one on the way back.", "They laugh a lot more at the second one."],
	["Somebody had my blanket away, sir, so I had somebody else's, and he had somebody else's.", "It should get back to me by about tomorrow."],
	["There was a form that said \"describe yourself\", sir. I wrote \"see attached\".", "I attached the next man's form."],
	["Somebody asked me for advice, sir. Me. I've never been asked before.", "I said, \"Always bring a spoon.\" I don't know where it came from."],
]
## Those who came from Kamino with a number and have a name now.
const NAMED := [
	["{name}, sir. I'm still getting used to hearing it.", "Somebody shouted it in the mess and I didn't turn round. Twice."],
	["I wrote my name inside my helmet, sir.", "In case one of us forgets."],
	["I said my name over the radio for the first time, sir. \"This is {name}.\" There was a gap.", "Then somebody said, \"Hello, {name}.\""],
	["I asked if anybody else has ever been called {name}, sir. Vale went and looked.", "There's two. One of them's a cook."],
]
## A corporal and up.
const LEADER := [
	["Mine are fed, sir, and most of them have slept.", "The ones who haven't are the ones who said they would."],
	["I tell them the same three things every time, sir. Stay low. Stay together. Drink something.", "One day one of them will listen and I won't know what to do."],
	["Under fire they do exactly what I tell them, sir.", "It's getting them to wash a bowl. That's leadership."],
	["I go through the plan twice, sir, and then I get one of them to tell it back to me.", "His is usually better. We go with his."],
	["I don't do speeches, sir. Last time I said \"all right\".", "It seemed to cover it."],
	["I've written a duty roster so fair that nobody can follow it, sir.", "They've stopped arguing. I think they're frightened of it."],
	["They went quiet when I walked in, sir. So I went out again and came back louder."],
	["I've got one man who always packs too much, sir, and one who always forgets something.", "I put them side by side. I've never said why."],
	["You get a stripe, sir, and from then on everybody asks you where things are."],
	["I bawled a man out for a dirty rifle this morning, sir. It was mine. He'd picked up the wrong one.", "He let me finish."],
	["I walk round last thing at night, sir. I tell them I'm checking the hatches.", "There's one hatch."],
	["Mine made me a cake, sir. It was ration bars stuck together with something.", "I ate it in front of them. All of it. I don't know what the something was."],
	["I gave them the evening off, sir. They didn't know what to do with it.", "They had a competition to see who could stand still the longest. It's still going."],
]
const AS := {
	"medic": [["I've counted the bacta twice, sir. Same number both times.", "It's the most relaxing thing that's happened all week."],
		["They always want to know if it'll scar, sir. I say no, and their faces drop.", "So now I say, a bit."],
		["I've got a little light for looking in ears, sir. It's the most popular thing I own."],
		["I bandage everything the same way round. One of them came back and asked me to do the other arm, so it'd match."]],
	"mp": [["Somebody's been drawing on the duty roster, sir. A small tooka.", "I've opened an investigation. I have one suspect. He waved at me."],
		["I stopped a man for running in the corridor, sir. He was on fire.", "I've since been told there's some leeway."],
		["I asked a man to pass the salt, sir.", "He gave me his number and where he'd been all morning."],
		["I've got every rule written down in one notebook, sir. Somebody's added one at the back.", "\"Lighten up.\" It's numbered and everything."]],
	"pilot": [["Sergeant Hunker let me hold the stick, sir. We were parked.", "He said I did very well."],
		["I fly with my boots off, sir. You feel more.", "The man behind me says so does he."],
		["I did a perfect landing once, sir. In the rain, at night. Nobody saw it.", "I've told everybody aboard. Some of them twice."],
		["Somebody asked what I see when I shut my eyes, sir. I said, \"Mostly dials.\""]],
	"sniper": [["People think it's about the shooting, sir. It's about lying still.", "I'm very good at lying still. Ask anyone who's had the bunk below me."],
		["I spent two days up a tree once, sir. Nobody came.", "I left it a ration bar."],
		["I can hold my breath for three minutes, sir. It comes up more than you'd think.", "The washroom, for one."],
		["A beetle walked across my scope once, sir, just as I was squeezing. I waited for him.", "He stopped halfway for a look round."]],
	"heavy": [["It's heavy, sir. That's not a complaint.", "It says so in the name."],
		["It gets through a power pack in nine seconds, sir, and I carry thirty of them.", "That's four and a half minutes. I've never been so tired for four and a half minutes."],
		["They tell you to fire in short bursts, sir. I thought that was the short one."],
		["I turned round too quick in the stores yesterday, sir. We're still picking things up."]],
	"ordnance": [["Nothing of mine is allowed near the kitchen, sir.", "I asked about the reactor as well. That was a short talk."],
		["These are all my own eyebrows, sir. People like to check."],
		["I label everything twice, sir. One's for me. The other one's for whoever finds it."],
		["I made a fuse so slow that we went and had lunch, sir.", "It was a very quiet lunch."]],
	"signaller": [["If you stand by the lift and hold still, sir, you can hear somebody's radio play.", "I've not told anyone. ...I've told everyone."],
		["I've got the whole squad on one channel, sir. We all say \"go ahead\" at the same time.", "Then we all wait."],
		["I said \"over\" at the end of a sentence at breakfast, sir. Somebody answered me."],
		["The pack weighs nineteen kilos, sir. The bit that does the talking's as big as my thumb.", "I've asked what the rest is for. They said it's heavy so you don't lose it."]],
	"arf": [["I've scouted the whole ship, sir. Eleven good places to sit.", "Ten of them are somebody's."],
		["I go on ahead, sir, I find the way, I come back and tell them, and then we go a different way.", "I don't take it personally. I know where all the nice spots are."],
		["I can cross dry leaves without a sound, sir. There aren't any on a ship.", "I'd just like somebody to know."],
		["I came over a ridge at first light once, sir, and there was a herd of something. Hundreds.", "I'd only got time to send one word back. I sent \"lovely\"."]],
	"arc": [["They told me ARCs don't do small talk, sir.", "...So. How's the ship?"],
		["There's forty pages in the ARC handbook on going in through windows, sir. I know them by heart.", "It's been all doors."],
		["People get out of my way in the corridor, sir. I've started going the long way round, so they can get on."],
		["They gave us a talk on fear, sir. There was a form after. \"Do you feel any?\"", "I put \"no, thank you\"."]],
	"barc": [["Nobody will let me ride anything in the corridor, sir.", "I measured it. It'd fit."],
		["You get flies in the filter at that speed, sir. You can taste which planet it is."],
		["I took a corner with one foot down once, sir. I've still got the boot.", "It's flat on one side."],
		["I've been walking everywhere this week, sir. It takes ages. How do people stand it?"]],
	"commando": [["Four men, one door, sir. That's how they teach it.", "This is a lot of doors."],
		["In my old squad we finished each other's sentences, sir. You'd just start one, and", "*He waits.", "It's been an odd few weeks."],
		["I still sleep in the armour, sir. The heating's better than the bunk room's."],
		["I was told to go round and introduce myself, sir. I've done everybody but one.", "I'm working up to it."]],
}
const HURT := [
	["It looks worse than it is, sir. I was told to say that.", "...It feels about how it looks."],
	["I'm to walk about a bit, sir. Not far. Not fast.", "I've been to the lift and back. It was quite a day out."],
	["They've given me a stick, sir. I've been told not to point with it."],
	["They asked how much it hurts, sir, one to ten. I said, what's ten?", "They wouldn't say."],
	["It went in here and it came out there, sir.", "I'm told that's the good way round."],
	["I'm fine lying down, sir. It's just a shame about the rest of the day."],
]
const SAD := [
	["Not much talking today, sir.", "That's all right. We know what about."],
	["I didn't know him well, sir. He held a door for me once.", "I keep thinking about the door."],
	["We've left his mug where it was, sir."],
	["I've swept the corridor twice today, sir.", "I couldn't think what else to do."],
]
const WON := [
	["They're telling the one about {place} in the mess again, sir.", "I'm in it this time. I fall over."],
	["We're all very good at {place}, sir, now that it's over.", "I've heard four men explain it and it was a different battle every time."],
	["Somebody's drawn {place} on the back of a crate, sir, with arrows.", "I'm the arrow that goes round twice."],
]

## What a man with a character of his own says instead of the rest, {} for
## everybody else: the 83rd's six (MiasmaLines has the words, and what each list
## is for).
static func own(id: String) -> Dictionary:
	return MiasmaLines.MEN.get(Cast.id_in(Aboard.trooper(id)), {})


static func hello(id: String) -> String:
	var t := Aboard.trooper(id)
	var his := own(id)
	if t.get("wounded", false):
		return his.get("hello_hurt", HELLO_HURT).pick_random()
	if Game.mourning() != "":
		return his.get("hello_sad", HELLO_SAD).pick_random()
	if his.has("hello"):
		return SoFar.open(his.hello).filter(func(l): return CrewTalk._names_known({"say": [l]})).pick_random()
	if RankRules.unassigned(t):
		return SoFar.open(HELLO_BLOODED if int(RankRules.battles(t)[0]) > 0 and randf() < 0.6 else HELLO_NEW).pick_random()
	var cls := Classes.of(t)
	if HELLO_AS.has(cls) and randf() < 0.5:
		return HELLO_AS[cls].pick_random()
	return SoFar.open(HELLO_LEADER if _leads(t) and randf() < 0.6 else HELLO).pick_random()


static func _leads(t: Dictionary) -> bool:
	return Ranks.order(String(t.get("rank", "private"))) <= Ranks.order("corporal")


## What he says as you stop for a talk. Hurt, or with somebody to miss, he says
## what there is to say; any other day it's a word, and the rest is a casual chat.
static func opener(id: String) -> Array:
	return filled(id, could_say(id).pick_random()) if grim(id) else [hello(id)]


## No day for a chat: he's hurt, or the ship has somebody to miss.
static func grim(id: String) -> bool:
	return Aboard.trooper(id).get("wounded", false) or Game.mourning() != ""


## Everything he might tell you today.
static func could_say(id: String) -> Array:
	var t := Aboard.trooper(id)
	var f := Game.last_fight()
	var out := []
	var his := own(id)
	var fought: bool = not f.is_empty() and (f.men as Dictionary).has(id)
	if t.get("wounded", false):
		out = his.get("hurt", HURT)
	elif Game.mourning() != "":
		out = his.get("sad", SAD)
	elif his.has("talk"):
		out = his.talk + (his.get("won" if bool(f.won) else "lost", []) if fought else [])
	elif RankRules.unassigned(t):
		out = ANYBODY + (BLOODED if int(RankRules.battles(t)[0]) > 0 else NEW)
	else:
		out = ANYBODY + SETTLED + (LEADER if _leads(t) else MAN) + AS.get(Classes.of(t), [])
		if t.get("kamino", false) and CloneNames.has_name(t):
			out += NAMED
		if fought and bool(f.won):
			out += WON
	return SoFar.open(out).filter(func(l): return CrewTalk._names_known({"say": l}))


## The same words with his name and the place of the last fight in them.
static func filled(id: String, say: Array) -> Array:
	return say.map(func(w): return String(w).replace("{name}", String(Aboard.trooper(id).get("name", ""))).replace("{place}", String(Game.last_fight().get("place", ""))))


## What you may ask him, as in Talks.ASK. Nothing while he's hurt, or while the
## ship has somebody to miss.
static func asks(id: String) -> Array:
	if grim(id):
		return []
	return own(id).get("ask", []).filter(func(q): return Talks.ask_open(q) and CrewTalk._names_known({"say": [q[0]] + q[1]}))
