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
		# Casper (Dec 18): Minks is a little in shock, and sad at how many
		# troopers were killed when the Bastion went down.
		{"id": "minks_1", "title": "Heads at mess", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["General. Got a minute? I've been meaning to... I don't actually know what I've been meaning to do.",
				"I keep counting heads at mess. Then I count again, like the Bastion's lot might still walk in.",
				"How are you holding up, sir? Honest answer. Rank doesn't come into it in here."],
				"opts": [["\"Honestly? There's a chip in my head.\"", "honest", 6], ["\"Better than you, I think.\"", "you", 5], ["\"Let's talk about the war.\"", "fine", 1]]},
			"honest": {"say": ["That's fair. I'd be the same. I'd be worse.",
				"Here's what I know: you were a month in a Separatist cell with their chip in your head, and you still took that outpost. The lads noticed.",
				"Door's always open, sir."], "opts": [["\"Thank you, Minks.\"", "", 3]]},
			"you": {"say": ["...Probably. Yes.", "The Admiral gave me this company. Then the Bastion went, and I got out the ones I could reach.",
				"*He breathes out, slow.", "Sorry, sir. That's not your weight to carry."],
				"opts": [["\"We carry it together.\"", "", 4], ["\"You got them out. Remember that part.\"", "", 3]]},
			"fine": {"say": ["Right you are. War first.", "But I'll ask again in a few days, and I'll want a better answer."],
				"opts": [["\"Noted, Commander.\"", "", 0]]},
		}},
		{"id": "minks_2", "title": "The men he lost", "turn": 36, "rel": 25, "nodes": {
			"start": {"say": ["Sorry, sir. Just going over the Bastion's crew lists.",
				"I write a line for every one of them. Name, number, what he was good at. Someone ought to remember. I'm on line ninety.",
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
			"fight": {"say": ["...Then I'm glad you're the one in charge, General.", "I mean that."], "opts": [["\"So am I.\"", "", 2]]},
			"honest": {"say": ["No. Nobody can.", "Still. Good to know you're thinking about it."], "opts": [["*Nod.", "", 1]]},
			"shop": {"say": ["He's drawn up plans. On a datapad. In colour.", "Don't tell him I told you."], "opts": [["\"Your secret's safe.\"", "", 2]]},
		}},
	],
	"rook": [
		{"id": "rook_1", "title": "The ARC", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Lieutenant Rook. ARC. You need something, ask. You need hand-holding, ask Minks.",
				"My squad was aboard the Bastion. Eleven men. I was on the lab raid with Minks, so I lived. I've killed a lot of clankers since. Not enough.",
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
			"more": {"say": ["...Maybe.", "They put a chip in your head and you're still you. Maybe I can be more than a rifle too."], "opts": [["\"I'll help.\"", "", 3]]},
			"teach": {"say": ["Teach.", "*He actually smiles. It doesn't suit him yet.", "Shinies would hate me. I'd be good at it."], "opts": [["\"The best.\"", "", 2]]},
			"joke": {"say": ["That's not funny, sir.", "...It's a little funny."], "opts": [["*Grin.", "", 1]]},
		}},
	],
	"hunker": [
		# v0.54 (Casper): up in the cockpit, the co-pilot who didn't make it out
		# of the Bastion, and who flies if Hunker goes down. Only once you're
		# aboard the Mixoo-1 ("after").
		{"id": "hunker_seat", "title": "The empty seat", "turn": 0, "rel": 0, "after": "bastion", "nodes": {
			"start": {"say": ["*Hunker's boots are up on the dash. They come down fast when he sees you.",
				"General! Welcome to my office. Mind the left pedal, it sticks.",
				"*His hand rests on the back of the empty seat beside him.",
				"That's Wick's chair. My co-pilot. Best hands I ever flew with, and he never once laughed at my jokes. Respect, that."],
				"opts": [["\"Where is he?\"", "where", 4], ["\"Do you want to talk about it?\"", "talk", 5], ["\"Who flies if you can't?\"", "who", 2]]},
			"where": {"say": ["He'd gone over to the Bastion to haggle her deck chief for a coolant pump. Ten minutes, he said.",
				"Then the reactor went. I took her out without him. Didn't have a choice. Didn't like it.",
				"*He pats the seat, twice.", "Keeping it warm for him. Just in case."],
				"opts": [["\"Just in case.\"", "who", 3]]},
			"talk": {"say": ["Talk about it? Sir, I'm a pilot. We don't talk about things. We fly away from them, very fast.",
				"...He'd gone over to the Bastion for a coolant pump. Ten minutes, he said. Then the reactor went.",
				"I took her out without him."],
				"opts": [["\"I'm sorry, Hunker.\"", "who", 4]]},
			"who": {"say": ["Right! Practical matters. If I ever go down, someone has to fly her.",
				"Whatever you do, sir, do not ask Soi. Soi flies like he's angry at the sky.",
				"Best shot's Rook. He'll complain the whole way, land her perfectly, and never let me forget it.",
				"So don't let me go down. Simple. And come up when there's a fight in space: I'll show you the ropes."],
				"opts": [["\"Deal.\"", "", 3], ["\"Rook it is.\"", "", 2]]},
		}},
		{"id": "hunker_1", "title": "The helmet", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["General! Welcome aboard the best-flown ship in the sector, by me, the best pilot in the sector, also by me.",
				"You're staring at the helmet. Everyone stares at the helmet. It stays on, sir. Medical reasons. Beauty reasons.",
				"I used to have a moustache, you know. Shaped. Waxed. Six years of work. Gone in one engine fire."],
				"opts": [["\"Sorry about the moustache.\"", "sorry", 6], ["\"What happened?\"", "what", 3], ["\"Tell me about the ship.\"", "ship", 4]]},
			"sorry": {"say": ["Thank you! Finally! Someone who understands loss!", "Rook just said 'it was hair'. Monster."], "opts": [["\"A monster.\"", "", 2]]},
			"what": {"say": ["Reactor vented into the cockpit over Ryloth. I landed it anyway.", "Face didn't come out of it great. Ship did. Priorities, sir."], "opts": [["\"That was brave.\"", "", 3], ["\"That was mad.\"", "", 3]]},
			"ship": {"say": ["Ooh, you asked the right man. Mixoo-1's a Pelta-pattern frigate with a bad attitude and a worse hyperdrive.",
				"Get me a Kessar hyperdrive and I'll get you anywhere in the sector twenty percent faster. Twenty-five if I'm allowed to do the thing.", "You're not allowed to do the thing."],
				"opts": [["\"What's the thing?\"", "", 2]]},
		}},
		{"id": "hunker_2", "title": "Grooming kit", "turn": 30, "rel": 20, "nodes": {
			"start": {"say": ["Sir, sir, sir. Look. Look what I found in the Anaxes market.",
				"*He holds up a tiny, very expensive moustache comb.",
				"Don't say anything. I know. I know! But a man can hope."],
				"opts": [["\"It'll grow back.\"", "hope", 6], ["\"You could paint one on the helmet.\"", "paint", 8], ["\"How much did that cost?\"", "cost", 0]]},
			"hope": {"say": ["Cider says no. Cider is a pessimist.", "I'm keeping the comb."], "opts": [["\"Keep the comb.\"", "", 2]]},
			"paint": {"say": ["...", "General. You are a genius. You are wasted on strategy.", "*By evening, his helmet has a magnificent painted moustache."], "opts": [["\"Looks good.\"", "", 3]]},
			"cost": {"say": ["Less than a hyperdrive, more than my dignity. Fair trade."], "opts": [["*Laugh.", "", 2]]},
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
			"start": {"say": ["Corporal Soi, sir. Spotter. I see them first, you shoot them first. Works every time.",
				"Want a look through the macrobinoculars? Careful, they're calibrated to my eyes."],
				"opts": [["\"Show me.\"", "show", 5], ["\"Maybe later.\"", "", 0]]},
			"show": {"say": ["*Through the lenses, Anaxes' shipyards are close enough to read the hull numbers.", "Beautiful, eh? Range finder, thermal, droid recognition. Saved my squad more times than I can count."],
				"opts": [["\"Impressive.\"", "", 2]]},
		}},
		{"id": "tessek_2", "title": "What he saw", "turn": 50, "rel": 20, "nodes": {
			"start": {"say": ["Sir. When I spot for a fight, I see everything. Including the ones we don't save.",
				"Most days that's fine. Some days it isn't."],
				"opts": [["\"Talk to Cider. Or me.\"", "talk", 6], ["\"You did your job.\"", "job", 3]]},
			"talk": {"say": ["...Yes, sir. Thank you."], "opts": [["*Nod.", "", 2]]},
			"job": {"say": ["I know, sir. I'll keep doing it."], "opts": [["*Nod.", "", 1]]},
		}},
	],
	"pike": [
		{"id": "pike_1", "title": "Check-up", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Sir, head still please. Just a quick check.", "Pupils fine. Reflexes fine. You blinked funny. You always blink funny."],
				"opts": [["\"Is the chip still quiet?\"", "know", 5], ["\"Thanks, Cider.\"", "", 2]]},
			"know": {"say": ["Quiet as a tomb, sir. Which I don't love as a comparison.", "It's wired into the parts of your brain that make decisions. Built to read you, and one day to make you obey.",
				"I can't take it out. Nobody can, not without the schematics.",
				"If you ever feel like you're following orders that aren't yours: tell me. Straight away."],
				"opts": [["\"I will.\"", "", 3], ["\"Could it wake up?\"", "again", 2]]},
			"again": {"say": ["...I don't know, sir. Whoever built it could, I'd guess.", "I check it every day. That's what the blinking is about."],
				"opts": [["\"Thanks, Cider.\"", "", 2]]},
		}},
	],
	"sully": [
		{"id": "sully_1", "title": "Quiet one", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Sir.", "*Marker nods and goes back to cleaning his rifle. Then, after a while:", "Good call at the outpost, sir. For someone a month out of a cell."],
				"opts": [["\"You too.\"", "", 3]]},
		}},
	],
	"torque": [
		{"id": "torque_1", "title": "Fix it", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["General. If it's broken, I fixed it. If it's not broken, give me five minutes.",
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

## A topic with a third entry only comes up once that story flag is set.
## PAINT: the crew's memorial paint. Casper (Dec 21): "lets make those guys
## regular troops and they paint it when the supplies come in to remember the
## 77th". The supply shuttle on Anaxes brings Bastion paint stock (Prologue.
## arrivals sets the flag); Vale, Chime and Cider each paint a mark of
## somebody the 77th lost with the Bastion (the stories are ours).
const PAINT := "fifth_repaint"

const ASK := {
	"minks": [["\"What's the 77th?\"", ["The 77th Expeditionary Fleet. Admiral Jorgensen's regiment. He stood it up barely a month before he came for you: troopers to fight from his ships.",
			"Dawnbreaker was the first company he raised, and the biggest. Now it's what fits aboard the Mixoo-1.", "That's the whole story, sir. For now."]],
		["\"Tell me about Admiral Jorgensen.\"", ["He walked the decks at night. Knew every trooper's name. Asked about our days like the answer mattered to him.",
			"When the reactor went, he didn't run for the hangar. He took a squad down to deck nine to save her, and sent the rest of us to you.", "*Minks is quiet for a moment.", "Nobody's heard from him since. That's who he was, sir. Is. Is, sir."]],
		["\"Where does everybody sleep?\"", ["There aren't many beds aboard, sir. I understand that, and so do the lads. Some of them just find a spot.",
			"The rest rotate shifts. We need three men awake at all times to man everything, so there's always a warm bunk coming free."]],
		["\"Why 'Dawnbreaker'?\"", ["Ask Rook. He was there when it started. I only gave it the name.", "*Minks looks away for a moment.", "He won't like you asking. Ask him anyway, sir. It's good for him."]],
		["\"The crew have been painting.\"", ["The paint came in with the shuttle, sir. Bastion stock: gold and blue-grey, ordered before she went and never delivered.",
			"A month ago the 77th was a fleet. A Venator, a thousand men, the Admiral. Now it's us, and the Mixoo-1.",
			"So they're painting the ones who aren't here onto the ones who are. Ask them, they'll tell you who. I let them. I'd have done it myself if I could hold a brush steady."], PAINT],
		["\"What does my file say?\"", ["Mostly redacted, sir. What's left says you held a line at Kothlis for nine days with a company and a half.",
			"And that the droids had you for a month and got nothing out of you. So they built that chip instead.", "You're stubborn, sir. They couldn't break that, so they had to cheat."]]],
	"rook": [["\"What does an ARC do?\"", ["The jobs regular troopers can't. Infiltration. Demolition. Making clankers regret existing."]],
		["\"Why hate them so much?\"", ["They're machines that kill my brothers and don't even know why.", "I know exactly why I kill them back."]],
		["\"How did Dawnbreaker Company start?\"", ["...Minks put you up to this.", "The Admiral picked us out of the Kamino graduates and the leftovers of broken units. Me. Hunker. Minks.",
			"Our first drop was on a rock nobody remembers. Droids dug in on the ridges, artillery all night. We held till sunrise.",
			"The Admiral came down himself, looked at us and said: \"There. Dawnbreakers.\" It stuck.",
			"*Rook clears his throat.", "He'd have hated how few of us are left. We done, sir?"]],
		["\"Who sabotaged the Bastion?\"", ["Don't know. Yet.", "Reactors don't fail by themselves, and droids don't stroll onto a Venator. Somebody let them in. Somebody aboard.",
			"I'll find him, sir. And when I do, you won't want to be in the room."]]],
	"hunker": [["\"Best ship you've flown?\"", ["Venator, obviously. Turns like a moon, hits like ten.", "Second best: a stolen Hutt yacht. Long story. Different moustache era."]],
		["\"Tips for space battles?\"", ["Put your big ships in front, let the small ones flank, and never, ever park next to a Lucrehulk.", "Oh, and right-click where you want them. Hold Shift and they'll fly you a whole route. Saves so much shouting."]],
		["\"How did the Mixoo-1 get clear?\"", ["Luck, mostly. And me. Mostly me.", "Bastion's reactor was going, the hangar was on fire, and I took her out through the gap sideways.",
			"The Admiral was down on deck nine with the reactor squad. Whatever he did down there bought us the minutes.", "...Next question, sir."]]],
	"vale": [["\"Anything to report?\"", ["Supplies are logged, the dock schedule is posted and Chime has been told twice to stop drawing on the holotable."]],
		["\"What are the V's for?\"", ["On the Bastion's hangar deck, a V chalked on a gunship's nose meant cleared to go. I chalked them, sir. Every launch, for a year.",
			"The night she went, the Mixoo-1 got the last V. Three deck crews stayed at their posts to get her out. None of them came after.",
			"*Vale straightens, very correct.", "So I wear three V's. One for each crew. It's in the regulations somewhere that I'm allowed. I checked."], PAINT]],
	"chime": [["\"Anything on the scopes?\"", ["Separatist chatter's up near the Outer Rim. Nothing I can't decode. Probably. Mostly."]],
		["\"Can we call anyone from here?\"", ["Not far, sir. The Mixoo-1's dish was built for talking to the Bastion, and the Bastion's gone.",
			"Give me salvage and time and I'll rig her a proper long-range array. Then it's Kamino, Coruscant, anyone.", "vale|Through the proper channels."]],
		["\"Why the gold stripe?\"", ["The Bastion's signals crew all wore one, sir. Gold down the middle: the line every message runs along. I was the new boy. Hadn't earned mine yet.",
			"When the reactor went they stayed in the comms room and kept every channel open, so the Admiral could talk the hangar through it.",
			"*Chime runs a thumb down the stripe.", "Somebody has to wear it now. Reckon I've earned it."], PAINT]],
	"tessek": [["\"Spot anything?\"", ["Droid scouts at the edge of the system, sir. Two of them. Now one. Rook's out there."]],
		["\"Why did you leave the 212th?\"", ["Didn't leave, sir. My platoon was disbanded. Too few of us left to call it a platoon.", "Half the lads went to the 496th. The Outer Rim needed people, so I went to the 77th.", "Still talk to them when the comms let me. They're good lads. Cold lads, these days."]]],
	"pike": [["\"How are the wounded?\"", ["Mending. Infirmary beds are full more than I'd like. Another one would help, sir."]],
		["\"Why the gold visor frame?\"", ["Doc Lancet's. The Bastion's chief medic. Taught me everything I know, including how to stitch my own leg.",
			"When the alarms went he stayed in the med bay. There were men in there nobody could move, and he wasn't leaving them.",
			"He wore a gold frame round his visor so the wounded could find him in the smoke.", "Now they'll find me, sir."], PAINT]],
	"sully": [["\"Anything on your mind?\"", ["...No, sir.", "*He thinks about it.", "The food. The food's on my mind."]]],
	"torque": [["\"What needs fixing?\"", ["Everything, sir. Always. Start with whatever's on fire."]]],
}

## Is this ASK topic on offer right now? (see PAINT above)
static func ask_open(q: Array) -> bool:
	return q.size() < 3 or bool(Game.flags.get(String(q[2]), false))


## What they say while wounded (Casper: "they will tell you how it hurts").
const HURT := {
	"tessek": ["*Soi's arm is strapped across his chest.", "Took a bolt through the shoulder, sir. Spotted the droid. Just... a second too late.", "Can't hold the macrobinoculars steady. That's the part that stings."],
	"pike": ["*Cider is stitching his own leg, wincing.", "Don't look at me like that, sir. I've had worse. I've stitched worse. On me.", "Ow. Ow. Okay, that one hurt."],
	"sully": ["...Sir.", "*Marker lifts his bandaged hand an inch and lets it drop.", "Hurts. Food's still bad. Same as always."],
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
	"sully": ["...{name}.", "*Marker just shakes his head."],
	"torque": ["Fixed {name}'s kit this morning before I remembered. Didn't know what to do with it after."],
	"vale": ["I've filed the report on {name}, sir. Every page. It didn't help.", "Chime hasn't drawn on the holotable since {name}. I almost miss it."],
	"chime": ["Wanted the field so bad. Then {name}... Maybe the console's not so bad.", "vale|He means he misses {name}, sir. We all do."],
}
const MOURN_STEW := ["I set out {name}'s tray this morning, sir. Nobody has told me to stop."]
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
		"Refit requests go through me, sir. Form 12-C. I've already filled it in for you.",
		"Chime keeps asking to 'test' the turbolaser coils. The answer is in the manual, sir. The answer is no.",
		"The bench is tidy, the plans are filed, and the paperwork is current. In that order, sir."],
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
		["\"How does research work?\"", ["One project at a time, sir. It costs credits and supplies up front and takes real hours.", "Research Stations on your worlds make it quicker and open the higher levels. One station for level 2, two for level 3. It's all in the manual."]],
		["\"What should I research first?\"", ["Regulations don't say, sir. Personally: workshop tooling. It makes every refit cheaper, and I like cheaper.", "Then a Research Station, sir. Nothing above level 1 moves without one."]],
		["\"Why can't a ship have the best of everything?\"", ["One weapon, one defence, one special, sir. There's only so much hull to bolt things to.", "Decide what the ship is for. Then write it down. I have a form."]],
		["\"Ever break a rule, Vale?\"", ["...Once, sir. I filed the report on myself.", "Chime still has a copy pinned over his bunk."]],
	],
}

## Plasma on reactor duty (v0.58.1; Casper: a clone we already have, and "he
## can mention how when we expand hed like to be replaced by an engineer who
## knows more about this"). FIRST: the first time you find him down there,
## if you'd met him before.
const REACTOR_FIRST := ["Sir. Yes, it's me. Yes, I'm a medic.",
	"Somebody read my name off a list and gave me the reactor. My name is from the time I blew UP a fuel cell.",
	"When we expand, sir, get a proper engineer down here. Someone who knows what half of this does. Until then I'm watching the green lights and hoping."]
const REACTOR_CHAT := ["Still humming, sir. I think it's meant to hum.",
	"All green. I gave it a pat. It seemed to help.",
	"If this goes wrong I'm the medic and the first casualty, sir. Saves time.",
	"Any word on that engineer, sir? No? No. That's fine. I'm fine.",
	"There's a gauge over there marked DO NOT. Just that. DO NOT what, sir?"]
const REACTOR_ASK := [
	["\"How's the reactor?\"", ["Warm. Bright. Louder than yesterday.", "The manual says that's normal. The manual also says to ask the ship's engineer, sir, and I've got news for the manual."]],
	["\"You'd rather be in the medbay.\"", ["Every minute, sir. People tell you where it hurts. This thing just gets warmer.", "Put an engineer on the list for when we expand. One who reads the big words. I'll teach him first aid, he'll need it."]],
]

## Stew the cook, and what he puts up with (v0.58.1). Each entry is one
## exchange; Starrs is always at his table.
const STEW_CHAT := [
	["starrs|Oi, clanker! There's a bolt in my stew!", "That is garnish, Corporal.", "starrs|It's from your NECK."],
	["starrs|I've had better meals out of a boot.", "Noted. Tomorrow: boot."],
	["starrs|Do you even know what food tastes like, you walking coat rack?", "No, Corporal.", "This is why I am the only one here who is happy."],
	["*A bread roll bounces off his head with a clang.", "The bread is also ready, sir."],
	["starrs|Sir, he burned water. WATER.", "The water has been disciplined."],
	["Good news, sir. Nobody has been sick today.", "starrs|It's early.", "It is early, sir."],
	["starrs|Bucket of bolts. Rust bucket. Bolt bucket.", "The Corporal is saying grace, sir."],
]
const STEW_ASK := [
	["\"What's on the menu?\"", ["Ration stew, sir. Tomorrow we have ration stew.", "It is tomorrow's stew. I have already made it.", "starrs|It's the same pot, sir. It's been the same pot since Kamino."]],
	["\"What's that written on your back?\"", ["I do not know, sir. I cannot see it. Troopers keep reading it and then doing it.", "*It says KICK ME.", "starrs|Regulation marking, sir. Old droid tradition."]],
	["\"Do you miss the Separatists?\"", ["They did not let me have a ladle, sir.", "Also they left me on Anaxes. In a ditch. With the ditch's other droids."]],
	["\"Are the men treating you well?\"", ["Roger roger. They call me clanker, tin can, coat rack and Chef Boil-Everything.", "I have filed these under nicknames. I have nineteen. My records say you give nicknames to your friends.",
		"starrs|That's... huh.", "starrs|Don't you DARE make me feel bad, clanker.", "Twenty."]],
]

## Aboard the Mixoo-1, till you've been up to the cockpit (v0.54, Casper:
## "the guys tell you to go up to the cockpit as Hunker will show you the
## ropes for space battles").
const COCKPIT_NUDGE := {
	"minks": "Hunker's asking for you up in the cockpit, sir. Lift's at the back of the room. He'll show you the ropes for space battles.",
	"rook": "Hunker won't stop calling down for you. Lift's at the back. Go, before he starts singing.",
	"vale": "Sergeant Hunker has requested you in the cockpit, sir. Three times. I logged all three. The lift is at the back.",
	"chime": "Hunker keeps pinging the war room for you, sir. He wants to show you how the Mixoo-1 fights. Lift's behind you.",
	"tessek": "Hunker's up top, sir. Says he'll teach you space fighting. Take the lift.",
}
const COCKPIT_NUDGE_ANY := "Hunker's up in the cockpit asking for you, sir. Lift's at the back of the war room."

## Marker once Cider's gone (v0.54, Casper: "if cider dies i want marker to
## not talk as much").
const MARKER_QUIET := ["...", "*Marker nods. That's all you get.", "Sir.", "*He's turning a gold visor frame over in his hands. He doesn't look up."]

## The medic who runs the medbay once Cider's gone (v0.54). Short and plain.
const MEDIC_LINES := [
	["Medbay's mine now, sir.", "Doc Cider left it tidy. I'm trying to keep it that way."],
	["*He checks a scanner reading, then looks up.", "Headache any better, sir? Come see me if it isn't."],
	["Marker doesn't say much these days.", "I let him sit there. He's no trouble."],
	["Bacta's stocked. Beds are clean.", "That's all I can promise, sir."],
]

## Crowe, Finch and Looker in the locker room, helmets off (v0.54).
const LOCKER_CHAT := ["Don't mind the hair, sir. Regs say short. I say it's short enough.",
	"Feels good to breathe air that isn't my own, sir.", "Kit's checked and stowed, sir. Ready when you are.",
	"Rook's had us clean everything twice today, sir. I think he likes it.", "Five minutes with the bucket off, sir. Then it's back on."]

## The rest of the 77th in the bunk room (v0.53: a real talk, not a toast).
const BUNK_CHAT := ["Evening, sir.", "Sir. Anything you need?", "Don't mind the cards, sir. Strictly for practice.",
	"Ready when you are, sir.", "Quiet shift, sir. I'll take it.", "Five minutes off my feet, sir. Then I'm all yours."]

const CHAT := {
	"minks": ["Keep your chin up, sir.", "Rook's been eating standing up again. I'll have words.", "Good work today.",
		"Counted heads at mess again. Still short of the Bastion's crew. ...Sorry, sir. Habit now, the counting.",
		"Not many beds aboard, sir. The lads find a spot or rotate shifts, and three of us stay awake to man everything."],
	"rook": ["Sir.", "Droids don't sleep. Neither do I.", "If this is small talk, I'm busy."],
	"hunker": ["Is it me or does the Venator smell like a moustache shop today?", "Want to hear about the time I flew through an asteroid? Twice?", "Sir! Lovely day for a hyperspace jump."],
	"vale": ["All logs current, sir.", "Regulation 3-4 suggests a ten-minute break every four hours. I've scheduled yours."],
	"chime": ["Another day, another console.", "Vale caught me drawing a tooka on the holotable again."],
	"tessek": ["Eyes up, sir.", "Clear skies so far."],
	"pike": ["Drink some water, sir. Augments run hot.", "Stop scratching the arm."],
	"sully": ["Sir.", "*Marker nods."],
	"torque": ["Happy whum today, sir.", "If you hear a bang, it wasn't me."],
}
