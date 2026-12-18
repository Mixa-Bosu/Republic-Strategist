class_name Talks
extends RefCounted
## What the story clones say. Each character has:
##   plot  - chapters of their own storyline, in order. A chapter opens once
##           the war has run `turn` steps (6 an hour) and they like you at
##           least `rel`. Finishing chapters fills their plotline %.
##   ask   - lore questions you can ask any time ([question, [answer lines]]).
##   chat  - small talk, one line picked at random when nothing else is up.
## A conversation is a set of nodes: {"say": [lines], "opts": [[reply, next node, relationship change]]}.
## Lines are spoken by the character unless they start with "<id>|" (someone
## else chiming in) or "*" (narration). A next node of "" ends the talk.

const PLOT := {
	"minks": [
		{"id": "minks_1", "title": "Settling in", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Commander. Got a minute? I like to check on new arrivals, and you're about as new as they come.",
				"You took a lot of hurt in that lab. Pike tells me your arm still locks up in the cold.",
				"How are you holding up? Honest answer, sir. Rank doesn't come into it in here."],
				"opts": [["\"Honestly? I don't know who I am.\"", "honest", 6], ["\"I'm fine. Let's talk about the war.\"", "fine", 1], ["\"The arm's the least of it.\"", "arm", 4]]},
			"honest": {"say": ["That's fair. Most of us were made knowing exactly who we are, and some days it's no easier.",
				"Here's what I know: you pulled my men through a boarding with no memory and a borrowed rifle. That tells me plenty.",
				"Door's always open, sir."], "opts": [["\"Thank you, Minks.\"", "", 3]]},
			"fine": {"say": ["Right you are. War first.", "But I'll ask again in a few days, and I'll want a better answer."],
				"opts": [["\"Noted, Commander.\"", "", 0]]},
			"arm": {"say": ["I thought it might be.", "When the rest of it gets heavy, find me. Or find Pike. Don't carry it alone, that's an order from a lower rank."],
				"opts": [["\"I'll remember that.\"", "", 3]]},
		}},
		{"id": "minks_2", "title": "The men he lost", "turn": 36, "rel": 25, "nodes": {
			"start": {"say": ["Sorry, sir. Just going over the casualty lists from before you arrived.",
				"I write a line for every one of them. Name, number, what he was good at. Someone ought to remember.",
				"Rook thinks it's a waste of time. Rook also reads every word of it when he thinks I'm not looking."],
				"opts": [["\"Can I help you write them?\"", "help", 8], ["\"It's not a waste.\"", "agree", 4], ["\"Does it make it easier?\"", "ask", 3]]},
			"help": {"say": ["...You'd do that?", "Here. Start with Patch. Best medic I ever had, worst singer in the galaxy.", "*You spend an hour with Minks and the lists. He laughs twice."],
				"opts": [["\"Tell me about the next one.\"", "", 2]]},
			"agree": {"say": ["No. It isn't.", "Thanks, sir. It helps to hear it from someone who isn't a clone."], "opts": [["\"Any time.\"", "", 1]]},
			"ask": {"say": ["Easier? No.", "But it makes it right. That's worth more."], "opts": [["*Nod.", "", 1]]},
		}},
		{"id": "minks_3", "title": "What comes after", "turn": 144, "rel": 45, "nodes": {
			"start": {"say": ["Can I ask you something odd, sir? What do you think happens to us, after?",
				"The war ends one day. The Republic won't need half a million clones standing around.",
				"I'd like to think my lads get somewhere quiet. A farm. A beach. Hunker wants a moustache shop, don't ask."],
				"opts": [["\"I'll fight for that future.\"", "fight", 8], ["\"I can't promise anything.\"", "honest", 4], ["\"A moustache shop?\"", "shop", 5]]},
			"fight": {"say": ["...Then I'm glad you're the one in charge, Commander.", "I mean that."], "opts": [["\"So am I.\"", "", 2]]},
			"honest": {"say": ["No. Nobody can.", "Still. Good to know you're thinking about it."], "opts": [["*Nod.", "", 1]]},
			"shop": {"say": ["He's drawn up plans. On a datapad. In colour.", "Don't tell him I told you."], "opts": [["\"Your secret's safe.\"", "", 2]]},
		}},
	],
	"rook": [
		{"id": "rook_1", "title": "The ARC", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Lieutenant Rook. ARC. You need something, ask. You need hand-holding, ask Minks.",
				"The Separatists took eleven of my squad at Umbara's edge. I've killed a lot of clankers since. Not enough.",
				"What's your plan for this sector, sir?"],
				"opts": [["\"Hit them hard, hit them first.\"", "hard", 8], ["\"Hold what we have, then push.\"", "careful", 2], ["\"How are you doing, Rook?\"", "personal", 0]]},
			"hard": {"say": ["Good. That's the right answer.", "I'll be at the front of it."], "opts": [["\"I know you will.\"", "", 1]]},
			"careful": {"say": ["Slow.", "...But it keeps men alive. Fine. I can work with slow."], "opts": [["\"Glad to hear it.\"", "", 0]]},
			"personal": {"say": ["I'm...", "*He looks at the holotable. Then at you. Then at the holotable again.",
				"That's not. Sir, that's not relevant to the briefing.", "...Fine. I'm fine. Can we talk about droids."],
				"opts": [["\"Sure. Droids.\"", "", 3], ["\"It's relevant to me.\"", "push", 2]]},
			"push": {"say": ["*A long silence.", "Nobody's asked me that since my squad.", "...I'll think about it. Sir."], "opts": [["*Leave it there.", "", 3]]},
		}},
		{"id": "rook_2", "title": "Eleven names", "turn": 48, "rel": 20, "nodes": {
			"start": {"say": ["Sir. Minks's list. He put my squad on it. All eleven.",
				"I didn't ask him to. I don't know what to do with it.",
				"This is stupid. Forget I said anything. Droid movements at Christophsis, I have the numbers here."],
				"opts": [["\"Tell me about them.\"", "tell", 8], ["\"Show me the droid numbers.\"", "numbers", 2]]},
			"tell": {"say": ["...Fives-Two was the loud one. Ratchet could fix a gunship with a spoon.",
				"Cog never missed. Not once. Not until the last time.",
				"*He goes through all eleven. His voice only cracks on one of them."],
				"opts": [["\"Thank you for telling me.\"", "", 3], ["\"They'd be proud of you.\"", "proud", 2]]},
			"proud": {"say": ["...Don't.", "*But he doesn't leave."], "opts": [["*Stay quiet with him.", "", 3]]},
			"numbers": {"say": ["Right. Good. Numbers.", "Three Munificents, a ground army staging. They'll move within the day."], "opts": [["\"Good work, Lieutenant.\"", "", 1]]},
		}},
		{"id": "rook_3", "title": "Nothing but this", "turn": 160, "rel": 45, "nodes": {
			"start": {"say": ["Minks asked me what I'll do when the war's over. Everyone keeps asking.",
				"I don't have an answer. I'm a weapon, sir. When they put the weapon away, what's it for?"],
				"opts": [["\"You're more than a weapon.\"", "more", 8], ["\"You'll teach the next ones.\"", "teach", 6], ["\"Then let's not finish it yet.\"", "joke", -2]]},
			"more": {"say": ["...Maybe.", "You remember nothing and you still turned into someone. Maybe I can too."], "opts": [["\"I'll help.\"", "", 3]]},
			"teach": {"say": ["Teach.", "*He actually smiles. It doesn't suit him yet.", "Shinies would hate me. I'd be good at it."], "opts": [["\"The best.\"", "", 2]]},
			"joke": {"say": ["That's not funny, sir.", "...It's a little funny."], "opts": [["*Grin.", "", 1]]},
		}},
	],
	"hunker": [
		{"id": "hunker_1", "title": "The helmet", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Commander! Welcome aboard the best-flown ship in the sector, by me, the best pilot in the sector, also by me.",
				"You're staring at the helmet. Everyone stares at the helmet. It stays on, sir. Medical reasons. Beauty reasons.",
				"I used to have a moustache, you know. Shaped. Waxed. Six years of work. Gone in one engine fire."],
				"opts": [["\"Sorry about the moustache.\"", "sorry", 6], ["\"What happened?\"", "what", 3], ["\"Tell me about the ship.\"", "ship", 4]]},
			"sorry": {"say": ["Thank you! Finally! Someone who understands loss!", "Rook just said 'it was hair'. Monster."], "opts": [["\"A monster.\"", "", 2]]},
			"what": {"say": ["Reactor vented into the cockpit over Ryloth. I landed it anyway.", "Face didn't come out of it great. Ship did. Priorities, sir."], "opts": [["\"That was brave.\"", "", 3], ["\"That was mad.\"", "", 3]]},
			"ship": {"say": ["Ooh, you asked the right man. Mixoo-1's a Pelta-pattern frigate with a bad attitude and a worse hyperdrive.",
				"Get me a Kessar MK1 module and I'll get you anywhere in the sector twenty percent faster. Twenty-five if I'm allowed to do the thing.", "You're not allowed to do the thing."],
				"opts": [["\"What's the thing?\"", "", 2]]},
		}},
		{"id": "hunker_2", "title": "Grooming kit", "turn": 30, "rel": 20, "nodes": {
			"start": {"say": ["Sir, sir, sir. Look. Look what I found in the Anaxes market.",
				"*He holds up a tiny, very expensive moustache comb.",
				"Don't say anything. I know. I know! But a man can hope."],
				"opts": [["\"It'll grow back.\"", "hope", 6], ["\"You could paint one on the helmet.\"", "paint", 8], ["\"How much did that cost?\"", "cost", 0]]},
			"hope": {"say": ["Pike says no. Pike is a pessimist.", "I'm keeping the comb."], "opts": [["\"Keep the comb.\"", "", 2]]},
			"paint": {"say": ["...", "Commander. You are a genius. You are wasted on strategy.", "*By evening, his helmet has a magnificent painted moustache."], "opts": [["\"Looks good.\"", "", 3]]},
			"cost": {"say": ["Less than a hyperdrive module, more than my dignity. Fair trade."], "opts": [["*Laugh.", "", 2]]},
		}},
		{"id": "hunker_3", "title": "The ship he lost", "turn": 150, "rel": 45, "nodes": {
			"start": {"say": ["You know the ship from Ryloth? The one I landed on fire?", "They scrapped her. Twelve men walked off that wreck because she held together.",
				"Sometimes I sit in the cockpit at night and talk to Mixoo like she's that ship. That's weird, right? Tell me that's weird."],
				"opts": [["\"It's not weird.\"", "fine", 6], ["\"It's a bit weird.\"", "weird", 4], ["\"What do you tell her?\"", "tell", 8]]},
			"fine": {"say": ["...Thanks, sir. Don't tell Rook."], "opts": [["\"Never.\"", "", 2]]},
			"weird": {"say": ["Ha! Honest. I like that.", "Still doing it though."], "opts": [["*Grin.", "", 2]]},
			"tell": {"say": ["That she did good. That we're still flying.", "*For once, he doesn't make a joke."], "opts": [["\"You both did good.\"", "", 3]]},
		}},
	],
	"vale": [
		{"id": "vale_1", "title": "By the book", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Private Vale, sir. Hub operations. All consoles nominal, all logs filed, all regulations observed.",
				"chime|He's also alphabetised the caf.", "Regulation 7-12 recommends orderly supply storage, Chime."],
				"opts": [["\"Good work, Vale.\"", "good", 6], ["\"Alphabetised the caf?\"", "caf", 3]]},
			"good": {"say": ["Thank you, sir. If you need anything filed, cross-referenced or colour-coded, I'm here."], "opts": [["\"I'll keep that in mind.\"", "", 1]]},
			"caf": {"say": ["By roast, sir. Then by origin. Then alphabetically.", "chime|Kill me."], "opts": [["*Laugh.", "", 2]]},
		}},
		{"id": "vale_2", "title": "Keeping Chime grounded", "turn": 40, "rel": 20, "nodes": {
			"start": {"say": ["Sir, can I ask a favour? Chime keeps putting in transfer requests to the front.",
				"He's the best signals man I've ever seen. Out there he's one more rifle. In here he saves whole squads.",
				"Could you tell him? He listens to you."],
				"opts": [["\"I'll talk to him.\"", "yes", 6], ["\"Shouldn't that be his choice?\"", "choice", 2]]},
			"yes": {"say": ["Thank you, sir. Don't tell him I asked."], "opts": [["\"I won't.\"", "", 2]]},
			"choice": {"say": ["...By regulation, sir, yes.", "I'd just rather he came home."], "opts": [["\"That's fair.\"", "", 3]]},
		}},
	],
	"chime": [
		{"id": "chime_1", "title": "Stuck inside", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Sir. Chime. Signals. Professional console-watcher. Sometimes I watch two consoles at once.",
				"You've been out there. Proper fighting. What's it like?"],
				"opts": [["\"Loud. Scary. You're better off here.\"", "here", 2], ["\"You'd do well out there.\"", "field", 3], ["\"Your work here matters.\"", "matters", 5]]},
			"here": {"say": ["Everyone says that.", "vale|Because it's true.", "...Yeah, yeah."], "opts": [["*Shrug.", "", 1]]},
			"field": {"say": ["Right? RIGHT? Vale, did you hear that?", "vale|I heard a commander being polite."], "opts": [["*Laugh.", "", 2]]},
			"matters": {"say": ["...Huh. Nobody puts it like that.", "Okay. One more shift."], "opts": [["\"One more shift.\"", "", 2]]},
		}},
		{"id": "chime_2", "title": "The transfer request", "turn": 60, "rel": 20, "nodes": {
			"start": {"say": ["Sir, I put in another transfer. Front-line signals. I want to be where it counts.",
				"Vale's got his face on. He thinks I'm going to get myself killed."],
				"opts": [["\"You count most right here.\"", "stay", 6], ["\"I'll approve it.\"", "go", -3], ["\"Why do you want to go so badly?\"", "why", 4]]},
			"stay": {"say": ["...Every squad you sent out last week, I talked them in. All of them came back.", "Okay. Okay, sir. I'll stay. Don't tell Vale he won."], "opts": [["\"He'll know.\"", "", 2]]},
			"go": {"say": ["Really? ...Huh.", "vale|Sir. With respect. No.", "...Maybe I'll sit on it a bit."], "opts": [["*Nod.", "", 0]]},
			"why": {"say": ["Because my batch went to the front and I got a headset.", "Feels like I'm hiding."], "opts": [["\"You're not hiding. You're holding the line.\"", "", 4]]},
		}},
	],
	"tessek": [
		{"id": "tessek_1", "title": "Eyes up", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Corporal Tessek, sir. Spotter. I see them first, you shoot them first. Works every time.",
				"Want a look through the macrobinoculars? Careful, they're calibrated to my eyes."],
				"opts": [["\"Show me.\"", "show", 5], ["\"Maybe later.\"", "", 0]]},
			"show": {"say": ["*Through the lenses, Anaxes' shipyards are close enough to read the hull numbers.", "Beautiful, eh? Range finder, thermal, droid recognition. Saved my squad more times than I can count."],
				"opts": [["\"Impressive.\"", "", 2]]},
		}},
		{"id": "tessek_2", "title": "What he saw", "turn": 50, "rel": 20, "nodes": {
			"start": {"say": ["Sir. When I spot for a fight, I see everything. Including the ones we don't save.",
				"Most days that's fine. Some days it isn't."],
				"opts": [["\"Talk to Pike. Or me.\"", "talk", 6], ["\"You did your job.\"", "job", 3]]},
			"talk": {"say": ["...Yes, sir. Thank you."], "opts": [["*Nod.", "", 2]]},
			"job": {"say": ["I know, sir. I'll keep doing it."], "opts": [["*Nod.", "", 1]]},
		}},
	],
	"pike": [
		{"id": "pike_1", "title": "Check-up", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Sir, arm out please. Just a quick check on the augments.", "Hm. Servo temperature's normal. Ocular implant's... fine. You blinked funny. You always blink funny."],
				"opts": [["\"Do you know what they did to me?\"", "know", 5], ["\"Thanks, Pike.\"", "", 2]]},
			"know": {"say": ["Some of it. The lab logs were partly wiped.", "Whoever you were before, they wanted something in your head. I'm trying to find out what."],
				"opts": [["\"Tell me when you know.\"", "", 3]]},
		}},
	],
	"sully": [
		{"id": "sully_1", "title": "Quiet one", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Sir.", "*Sully nods and goes back to cleaning his rifle. Then, after a while:", "Good shooting on the Mixoo. For someone who forgot how."],
				"opts": [["\"You too.\"", "", 3]]},
		}},
	],
	"torque": [
		{"id": "torque_1", "title": "Fix it", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Commander. If it's broken, I fixed it. If it's not broken, give me five minutes.",
				"Also your Ship Factory's making a noise. I like the noise. Don't let anyone fix the noise."],
				"opts": [["\"Noted.\"", "", 2], ["\"What noise?\"", "noise", 3]]},
			"noise": {"say": ["A sort of 'whum'. Happy whum. Unhappy whum means a reactor core's going. Buy Tessaro, not the cheap stuff."], "opts": [["\"Happy whum. Got it.\"", "", 1]]},
		}},
	],
}

## Minks checks in on you every so often (Casper: "checks in on you to see if you're doing okay").
const CHECKIN := {"every": 6.0 * 3600.0, "nodes": {
	"start": {"say": ["Just doing the rounds, sir. How are you keeping?"],
		"opts": [["\"Tired, but managing.\"", "tired", 3], ["\"Good, thanks Minks.\"", "good", 2], ["\"The memories... some are coming back.\"", "mem", 4]]},
	"tired": {"say": ["Get some rack time. The war will still be here when you wake up. Sadly."], "opts": [["\"I will.\"", "", 1]]},
	"good": {"say": ["Glad to hear it. Shout if that changes."], "opts": [["\"Will do.\"", "", 1]]},
	"mem": {"say": ["Are they? That's... good. I think. Go easy on yourself if they're bad ones."], "opts": [["\"Thanks, Minks.\"", "", 2]]},
}}

const ASK := {
	"minks": [["\"What's the 327th like?\"", ["The 327th Star Corps. Gold markings, good men, bad luck with weather.", "We're one company of it: Dawnbreaker Company. Small, stubborn, and still here. That's the whole story."]],
		["\"Why 'Dawnbreaker'?\"", ["Ask Rook. He was there when it started. I only gave it the name.", "*Minks looks away for a moment.", "He won't like you asking. Ask him anyway, sir. It's good for him."]],
		["\"Who was I, before?\"", ["Your file's mostly redacted. What's left says you held a line at Kothlis for nine days with a company and a half.", "Whoever you were, you were stubborn."]]],
	"rook": [["\"What does an ARC do?\"", ["The jobs regular troopers can't. Infiltration. Demolition. Making clankers regret existing."]],
		["\"Why hate them so much?\"", ["They're machines that kill my brothers and don't even know why.", "I know exactly why I kill them back."]],
		["\"How did Dawnbreaker Company start?\"", ["...Minks put you up to this.", "Kerrow Reach. Three companies of the 327th went down on that rock. Droids dug in on the ridges, artillery all night.",
			"By morning there were thirty-one of us left out of three hundred. Mixed up, no officers, half of us didn't know each other's names.",
			"Minks was a captain then. He walked the line at first light and said we were one company now. Dawnbreaker, because we'd lived to see one.",
			"Command made it official a month later. They never sent the other two hundred and sixty-nine anything.", "*Rook clears his throat.", "We done, sir?"]]],
	"hunker": [["\"Best ship you've flown?\"", ["Venator, obviously. Turns like a moon, hits like ten.", "Second best: a stolen Hutt yacht. Long story. Different moustache era."]],
		["\"Tips for space battles?\"", ["Put your big ships in front, let the small ones flank, and never, ever park next to a Lucrehulk.", "Oh, and click a ship to open the command wheel. Saves so much shouting."]]],
	"vale": [["\"Anything to report?\"", ["Supplies are logged, the dock schedule is posted and Chime has been told twice to stop drawing on the holotable."]]],
	"chime": [["\"Anything on the scopes?\"", ["Separatist chatter's up near the Outer Rim. Nothing I can't decode. Probably. Mostly."]]],
	"tessek": [["\"Spot anything?\"", ["Droid scouts at the edge of the system, sir. Two of them. Now one. Rook's out there."]],
		["\"What's the company badge mean?\"", ["The gold sun on the pauldron? Sunrise over Kerrow Reach, sir. Dawnbreaker Company.", "I joined after. The old hands don't talk about that night much. Rook never does."]]],
	"pike": [["\"How are the wounded?\"", ["Mending. Infirmary beds are full more than I'd like. Another one would help, sir."]]],
	"sully": [["\"Anything on your mind?\"", ["...No, sir.", "*He thinks about it.", "The food. The food's on my mind."]]],
	"torque": [["\"What needs fixing?\"", ["Everything, sir. Always. Start with whatever's on fire."]]],
}

## What they say while wounded (Casper: "they will tell you how it hurts").
const HURT := {
	"tessek": ["*Tessek's arm is strapped across his chest.", "Took a bolt through the shoulder, sir. Spotted the droid. Just... a second too late.", "Can't hold the macrobinoculars steady. That's the part that stings."],
	"pike": ["*Pike is stitching his own leg, wincing.", "Don't look at me like that, sir. I've had worse. I've stitched worse. On me.", "Ow. Ow. Okay, that one hurt."],
	"sully": ["...Sir.", "*Sully lifts his bandaged hand an inch and lets it drop.", "Hurts. Food's still bad. Same as always."],
	"torque": ["Blast singed half my kit and most of my eyebrows, sir.", "Ribs feel like someone used them as a hydrospanner. Don't make me laugh. Seriously. It hurts."],
}
const HURT_ANY := ["*He shifts in the bunk and grimaces.", "Got clipped out there, sir. It hurts like nothing else.", "Give me a few days. I'll be back on the line."]

## For a while after a story clone dies, the others mourn him. {name} = who.
const MOURN := {
	"minks": ["I've written {name}'s line in the book, sir. Name, number, what he was good at.", "The lads are quiet today. {name}'s bunk is still made."],
	"rook": ["...{name}. Yeah.", "*Rook is cleaning a rifle that's already clean.", "Don't. Not about {name}. Give me a target instead."],
	"hunker": ["No jokes today, sir. Not even me. {name} laughed at all of them.", "Flew past {name}'s old post on the way in. Habit. Stupid habit."],
	"tessek": ["I keep scanning for {name}, sir. Through the lenses. Old habit."],
	"pike": ["I couldn't get to {name} in time, sir. I keep running it back.", "Don't ask me if I'm alright. Ask me tomorrow."],
	"sully": ["...{name}.", "*Sully just shakes his head."],
	"torque": ["Fixed {name}'s kit this morning before I remembered. Didn't know what to do with it after."],
	"vale": ["I've filed the report on {name}, sir. Every page. It didn't help.", "Chime hasn't drawn on the holotable since {name}. I almost miss it."],
	"chime": ["Wanted the field so bad. Then {name}... Maybe the console's not so bad.", "vale|He means he misses {name}, sir. We all do."],
}
const MOURN_ANY := ["We lost {name}, sir. Feels wrong, carrying on like normal."]


## Minks's talk after a death.
static func memorial(name: String, short: String) -> Dictionary:
	return {
		"start": {"say": ["Sir. A moment, if you have one.", "It's %s. He didn't make it back." % name,
			"I've told the lads. Wrote his line in the book. Name, number, what he was good at."],
			"opts": [["\"What was he good at?\"", "good", 4], ["\"It was my call. It's on me.\"", "me", 3], ["\"We keep going.\"", "go", 0]]},
		"good": {"say": ["Being there. Every fight, every watch. You never had to look for %s." % short, "The company will feel the gap for a while. Let them, sir. Don't rush it."],
			"opts": [["\"Give them the time they need.\"", "", 3]]},
		"me": {"say": ["It's war, sir. The droids did this, not you.", "Carry him if you have to. Just don't carry him alone."], "opts": [["\"Thank you, Minks.\"", "", 2]]},
		"go": {"say": ["We do. We always do.", "*He doesn't say anything else for a while."], "opts": [["*Nod.", "", 0]]},
	}


## What Rook and Hunker say when you talk to them in their own rooms (the
## Armoury and the Hangar). Casper, round 18: unique dialogue there.
const WORK := {
	"rook": ["Armoury. Every rifle in here's been cleaned twice. Once by them, once by me.",
		"You looking at the roster or at me? Roster's more interesting.",
		"Kit check's at 0600. Nobody's late. Nobody.",
		"Pick a man. I'll tell you if he's ready."],
	"hunker": ["Welcome to the best-smelling room on the ship. That's fuel. And me.",
		"Mind the wet paint, I gave the Venator racing stripes. Kidding. Mostly.",
		"Every ship in here has a name and a mood. Learn both, sir."],
	"vale": ["Research desk, sir. Everything is logged in triplicate. Regulations say one project at a time, so one project at a time it is.",
		"Workshop requisitions go through me, sir. Form 12-C. I've already filled it in for you.",
		"Chime keeps asking to 'test' the turbolaser coils. The answer is in the manual, sir. The answer is no.",
		"The bench is tidy, the stores are counted, and the paperwork is current. In that order, sir."],
}
const WORK_ASK := {
	"rook": [
		["\"Who's the best shot in here?\"", ["Depends who's asking.", "In the field? Whoever's still standing. Snipers get the long rifles. The rest get me shouting at them."]],
		["\"How do perks work?\"", ["One per rank. Lance corporal, corporal, sergeant.", "Earned in the field, picked in here. Click a man, click the gold node. Don't overthink it."]],
		["\"What happens to a fallen trooper's kit?\"", ["Cleaned. Racked. Nobody touches it for a week.", "Not a regulation. My rule."]],
	],
	"hunker": [
		["\"Which ship's your favourite?\"", ["Whichever one I'm flying!", "...Fine. Mixoo-1. She's held together with tape and spite. Like me."]],
		["\"How do I keep my ships alive?\"", ["Shields up, don't park next to a Munificent, and fit a med bay.", "And a recovery bay. Escape pods don't pick themselves up, sir."]],
		["\"Ever take the helmet off in here?\"", ["In here? With all this shiny hull plating to see myself in?", "Ha. No, sir. Next question."]],
	],
	"vale": [
		["\"How does research work?\"", ["One project at a time, sir. It costs credits and supplies up front and takes real hours.", "Research Stations on your worlds make it quicker and unlock the higher marks. One station for Mk II, two for Mk III. It's all in the manual."]],
		["\"What should I research first?\"", ["Regulations don't say, sir. Personally: shield boosters or flak batteries. They're quick.", "Then power routing. A reactor with power to spare is waste, and waste is against regulations."]],
		["\"Why can't a ship have the best of everything?\"", ["The reactor, sir. One offence module and one defence module share it.", "A Mk III battery leaves room for light plating at most. Decide what the ship is for. Then write it down. I have a form."]],
		["\"Ever break a rule, Vale?\"", ["...Once, sir. I filed the report on myself.", "Chime still has a copy pinned over his bunk."]],
	],
}

const CHAT := {
	"minks": ["Keep your chin up, sir.", "Rook's been eating standing up again. I'll have words.", "Good work today."],
	"rook": ["Sir.", "Droids don't sleep. Neither do I.", "If this is small talk, I'm busy."],
	"hunker": ["Is it me or does the Venator smell like a moustache shop today?", "Want to hear about the time I flew through an asteroid? Twice?", "Sir! Lovely day for a hyperspace jump."],
	"vale": ["All logs current, sir.", "Regulation 3-4 suggests a ten-minute break every four hours. I've scheduled yours."],
	"chime": ["Another day, another console.", "Vale caught me drawing a tooka on the holotable again."],
	"tessek": ["Eyes up, sir.", "Clear skies so far."],
	"pike": ["Drink some water, sir. Augments run hot.", "Stop scratching the arm."],
	"sully": ["Sir.", "*Sully nods."],
	"torque": ["Happy whum today, sir.", "If you hear a bang, it wasn't me."],
}
