class_name Talks
extends RefCounted
## What the story clones say. Each character has:
##   plot  - chapters of their own storyline, in order. A chapter opens once
##           the war has run `turn` steps (6 an hour) and they like you at
##           least `rel`. Finishing chapters fills their plotline %.
##   ask   - lore questions you can ask any time ([question, [answer lines]]).
##   chat  - small talk, one entry picked at random when nothing else is up:
##           a line, or a list of lines he says one box after the other.
## Anything about something that happens in the story waits for it (v0.98):
## "after" in a chapter, a third entry in a question, and {"after", "say"} for
## a line of small talk. The names are SoFar's.
## What he does ("*He nods.") has to fit wherever he is: they walk about.
## A conversation is a set of nodes: {"say": [lines], "opts": [[reply, next node, relationship change]]}.
## Lines are spoken by the character unless they start with "<id>|" (someone
## else chiming in) or "*" (narration). A next node of "" ends the talk.

const PLOT := {
	"minks": [
		# Casper (Dec 18): Minks is a little in shock, and sad at how many
		# troopers were killed when the Bastion went down.
		{"id": "minks_1", "title": "Heads at mess", "turn": 0, "rel": 0, "after": "outpost", "nodes": {
			"start": {"say": ["General. Got a minute? I've been meaning to... I don't actually know what I've been meaning to do.",
				"I keep counting heads at mess. Then I count again, like the Bastion's lot might still walk in.",
				"How are you holding up, sir? Honest answer. Rank doesn't come into it in here."],
				"opts": [["\"Honestly? There's a chip in my head.\"", "honest", 6], ["\"Better than you, I think.\"", "you", 5], ["\"Let's talk about the war.\"", "fine", 1]]},
			"honest": {"say": ["That's fair. I'd be the same. I'd be worse.",
				"Here's what I know: you were a month in a Separatist cell with their chip in your head, and you still took that outpost. The whole company noticed.",
				"Door's always open, sir."], "opts": [["\"Thank you, Minks.\"", "", 3]]},
			"you": {"say": ["...Probably. Yes.", "The Admiral gave me this company. Then the Bastion went, and I got out the ones I could reach.",
				"*He breathes out, slow.", "Sorry, sir. That's not your weight to carry."],
				"opts": [["\"We carry it together.\"", "", 4], ["\"You got them out. Remember that part.\"", "", 3]]},
			"fine": {"say": ["Right you are. War first.", "But I'll ask again in a few days, and I'll want a better answer."],
				"opts": [["\"Noted, Commander.\"", "", 0]]},
		}},
		{"id": "minks_2", "title": "The men he lost", "turn": 36, "rel": 25, "after": "lost", "nodes": {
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
				"I'd like to think my boys get somewhere quiet. A farm. A beach. Hunker wants a moustache shop, don't ask."],
				"opts": [["\"I'll fight for that future.\"", "fight", 8], ["\"I can't promise anything.\"", "honest", 4], ["\"A moustache shop?\"", "shop", 5]]},
			"fight": {"say": ["...Then I'm glad you're the one in charge, General.", "I mean that."], "opts": [["\"So am I.\"", "", 2]]},
			"honest": {"say": ["No. Nobody can.", "Still. Good to know you're thinking about it."], "opts": [["*Nod.", "", 1]]},
			"shop": {"say": ["He's drawn up plans. On a datapad. In colour.", "Don't tell him I told you."], "opts": [["\"Your secret's safe.\"", "", 2]]},
		}},
	],
	"rook": [
		{"id": "rook_1", "title": "The ARC", "turn": 0, "rel": 0, "after": "lost", "nodes": {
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
		{"id": "rook_2", "title": "Eleven names", "turn": 48, "rel": 20, "after": "lost", "nodes": {
			"start": {"say": ["Sir. Minks's list. He put my squad on it. All eleven.",
				"I didn't ask him to. I don't know what to do with it.",
				"This is stupid. Forget I said anything. Droid movements. I have the numbers here."],
				"opts": [["\"Tell me about them.\"", "tell", 8], ["\"Show me the droid numbers.\"", "numbers", 2]]},
			"tell": {"say": ["...Fives-Two was the loud one. Ratchet could fix a gunship with a spoon.",
				"Cog never missed. Not once. Not until the last time.",
				"*He goes through all eleven. His voice only cracks on one of them."],
				"opts": [["\"Thank you for telling me.\"", "", 3], ["\"They'd be proud of you.\"", "proud", 2]]},
			"proud": {"say": ["...Don't.", "*But he doesn't leave."], "opts": [["*Stay quiet with him.", "", 3]]},
			"numbers": {"say": ["Right. Good. Numbers.", "More of them than there were yesterday. Fewer than there'll be tomorrow. I'd hit them today."], "opts": [["\"Good work, Lieutenant.\"", "", 1]]},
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
		{"id": "hunker_seat", "title": "The empty seat", "turn": 0, "rel": 0, "after": "lost", "nodes": {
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
		{"id": "hunker_1", "title": "The helmet", "turn": 0, "rel": 0, "after": "lost", "nodes": {
			"start": {"say": ["General! Welcome aboard the best-flown ship in the sector, by me, the best pilot in the sector, also by me.",
				"You're staring at the helmet. Everyone stares at the helmet. It stays on, sir. Medical reasons. Beauty reasons.",
				"I used to have a moustache, you know. A handlebar. Waxed. Six years of work. Gone in one afternoon."],
				"opts": [["\"Sorry about the moustache.\"", "sorry", 6], ["\"What happened?\"", "what", 3], ["\"Tell me about the ship.\"", "ship", 4]]},
			"sorry": {"say": ["Thank you! Finally! Someone who understands loss!", "Rook just said 'it was hair'. Monster."], "opts": [["\"A monster.\"", "", 2]]},
			"what": {"say": ["Reactor vented into the cockpit over Ryloth. Or was it Rodia? I landed it on one engine. Everybody clapped.",
				"*He turns back to a panel that doesn't need him.*"], "opts": [["\"That was brave.\"", "", 3], ["\"That's not what happened, is it?\"", "dodge", 4]]},
			"dodge": {"say": ["It's what I tell people, sir.", "Ask me again when we know each other better. Bring caf."], "opts": [["\"I'll bring caf.\"", "", 3]]},
			"ship": {"say": ["Ooh, you asked the right man. Mixoo-1's a Pelta-pattern frigate with a bad attitude and a worse hyperdrive.",
				"Get me a Kessar hyperdrive and I'll get you anywhere in the sector twenty percent faster. Twenty-five if I'm allowed to do the thing.", "You're not allowed to do the thing."],
				"opts": [["\"What's the thing?\"", "", 2]]},
		}},
		{"id": "hunker_2", "title": "Grooming kit", "turn": 30, "rel": 20, "after": "outpost", "nodes": {
			"start": {"say": ["Sir, sir, sir. Look. Look what I found in the Anaxes market.",
				"*He holds up a tiny, very expensive moustache comb.",
				"Don't say anything. I know. I know! But a man can hope."],
				"opts": [["\"It'll grow back.\"", "hope", 6], ["\"You could paint one on the helmet.\"", "paint", 8], ["\"How much did that cost?\"", "cost", 0]]},
			"hope": {"say": ["Cider says no. Cider is a pessimist.", "I'm keeping the comb."], "opts": [["\"Keep the comb.\"", "", 2]]},
			"paint": {"say": ["...", "General. You are a genius. You are wasted on strategy.", "*By evening, his helmet has a magnificent painted moustache."], "opts": [["\"Looks good.\"", "", 3]]},
			"cost": {"say": ["Less than a hyperdrive, more than my dignity. Fair trade."], "opts": [["*Laugh.", "", 2]]},
		}},
		# His own story (Casper, Dec 26): the days of the handlebar, the gun deck
		# (its last line goes on into story/side/hunker_fire.txt: Emberwake.told),
		# the bombing run, and the ship he can't forgive. Emberwake has the rest.
		{"id": "hunker_days", "title": "The handlebar", "turn": 36, "rel": 20, "after": "outpost", "nodes": {
			"start": {"say": ["You want to see something, sir? Promise not to laugh. No. Promise you will.",
				"*He holds up a small dented tin. Moustache wax. It has been empty for a long time.*",
				"Corporal Hunker, number four gun, port side battery. Twelve men, one very big cannon, and the finest handlebar in the fleet."],
				"opts": [["\"You weren't a pilot?\"", "gun", 4], ["\"A handlebar?\"", "bar", 5], ["\"They let you keep it?\"", "brass", 5]]},
			"gun": {"say": ["Not then. I loaded fuel cells for the side guns on a Venator. Carry one, drop one on your foot, carry the next.",
				"People ask what a side gun does. It goes boom, sir. We were the men behind the boom."],
				"opts": [["\"And the moustache?\"", "bar", 2]]},
			"bar": {"say": ["Out to here, sir. Curled. You could hang a helmet on each end. I did, once, for a bet.", "Twenty credits. Worth every one."],
				"opts": [["\"What did your officers say?\"", "brass", 3]]},
			"brass": {"say": ["Lieutenant Starch wrote me up at every inspection. Eleven written warnings. Number six only says 'why'. I kept that one.",
				"He'd shout, I'd salute, and behind me there'd be eleven men biting their gloves. Long shifts on a gun deck, sir. They needed something to laugh at.",
				"I was happy to be it."],
				"opts": [["\"You were good for them.\"", "good", 5], ["\"What happened to it?\"", "later", 3]]},
			"good": {"say": ["*He turns the tin over in his hand.*", "They were good for me, sir. Best crew I ever had."], "opts": [["\"What happened?\"", "later", 2], ["*Leave him the tin.", "", 3]]},
			"later": {"say": ["That's a longer one. And I'm not funny in it."], "opts": [["\"Another time, then.\"", "", 3]]},
		}},
		{"id": "hunker_fire", "title": "Number four gun", "turn": 48, "rel": 22, "after": "outpost", "nodes": {
			"start": {"say": ["*There's no music in the cockpit today. Hunker doesn't look round.*",
				"I tell people it was an engine fire, sir. Over Ryloth. I land on one engine and everybody claps. It's a good story.",
				"It wasn't Ryloth. There weren't any engines."],
				"opts": [["\"You don't have to tell me.\"", "have", 4], ["*Sit down in the other seat.", "seat", 5]]},
			"have": {"say": ["I know, sir. That's why it's you."], "opts": [["*Sit down in the other seat.", "seat", 3]]},
			"seat": {"say": ["That's Wick's chair.", "...No, stay there. He'd want you to hear this one."], "opts": [["\"I'm listening.\"", "", 3]]},
		}},
		{"id": "hunker_run", "title": "The bombing run", "turn": 60, "rel": 25, "after": "fire", "nodes": {
			"start": {"say": ["They split us up after the fire, sir. What was left of number four. Freight haulers, gunships, fighters. Anything small, anywhere far away.",
				"Me and Wick drew a Y-wing. He read the manual. I read the good bits."],
				"opts": [["\"You and Wick?\"", "wick", 4], ["\"What about the ship that hit you?\"", "ship", 4]]},
			"wick": {"say": ["Six weeks in the same medbay, beds next to each other. He had one good hand and I had no eyebrows.",
				"You'd be surprised how quickly that makes a crew."], "opts": [["\"And the ship that hit you?\"", "ship", 3]]},
			"ship": {"say": ["It took me months. I got good because I was angry, and somebody noticed the first part and made me squadron leader.",
				"Then one morning the board lights up, and there she is. Same hull. Same scorch mark down the bow. Eight bombers, one destroyer."],
				"opts": [["\"What did you do?\"", "run", 4]]},
			"run": {"say": ["Lined her up. Held it steady. Wick's reading out the range like it's a shopping list.",
				"I'd been saving a line for months, sir. Something clever. I pressed the button and said, 'That's for the moustache.'",
				"*He laughs. It doesn't last.*",
				"She broke in half. Everybody cheered. I flew home, and I was still angry."],
				"opts": [["\"Angry at who?\"", "who", 5], ["\"It doesn't always help.\"", "who", 5]]},
			"who": {"say": ["That's just it, sir. The ship that hit us was gone. I had nobody left to be angry at.",
				"So I started looking at the one we'd been standing in."], "opts": [["\"And?\"", "and", 2]]},
			"and": {"say": ["And I wish I hadn't. Next time, sir. I need to find the paperwork."], "opts": [["\"Next time.\"", "", 3]]},
		}},
		{"id": "hunker_ship", "title": "The cursed ship", "turn": 72, "rel": 30, "after": "fire unfound", "nodes": {
			"start": {"say": ["Shut the hatch, sir. This one isn't for the corridor.",
				"Our Venator. She's cursed, sir. Her port shields went out before we were hit. Think about that. Before.",
				"I heard it from a dock hand first. 'Oh, that one', he says. 'She blinks.' So I went digging."],
				"opts": [["\"What did you find?\"", "found", 4], ["\"Who did you tell?\"", "told", 4]]},
			"found": {"say": ["The front was screaming for ships, so the yards rushed her out early. She failed her shield test. Twice. The third time they didn't run it.",
				"Somebody signed for it, and off she went. With us on her."], "opts": [["\"Did you report it?\"", "told", 3]]},
			"told": {"say": ["She went in for repairs after the battle. New guns, new plating, new paint where my crew used to stand. I sent in a form. 'Please look at the port shields while she's open.'",
				"It came back the next day. 'Too expensive.' And under that, by hand, 'Mind your own business.'",
				"*He has it with him. It's been folded so often it's coming apart.*"],
				"opts": [["\"That isn't a curse. That's Command being slack.\"", "curse", 5], ["\"Where is she now?\"", "now", 4]]},
			"curse": {"say": ["I know, sir. But I can't be angry at a whole department. I tried. They're never in.",
				"I can be angry at a ship."], "opts": [["\"Where is she now?\"", "now", 3]]},
			"now": {"say": ["Still flying. Some other crew at number four gun, and nobody's told them. I look her up every month or so.",
				"*He lowers his voice, as if she might hear.*",
				"The Emberwake, sir. That's her name. She's cursed, and nobody believes me."],
				"opts": [["\"I believe you.\"", "", 8], ["\"I'll remember the name.\"", "", 5]]},
		}},
		{"id": "hunker_mended", "title": "Port side", "turn": 0, "rel": 30, "after": "mended", "nodes": {
			"start": {"say": ["Go on, sir. Hit her. Port side. Anything you like.",
				"I had Vale throw a wrench at her this morning. It bounced, and he said sorry to her. Best sound I've heard in years."],
				"opts": [["\"Good work, Sergeant.\"", "work", 5], ["\"What did it cost?\"", "cost", 5]]},
			"cost": {"say": ["Four hundred credits, sir. A coupling and some wire. That's what was too expensive.",
				"I sent them the bill. It came back approved. I don't think anybody read it."], "opts": [["\"And the gun deck?\"", "work", 3]]},
			"work": {"say": ["I put a plate up by number four gun. Seven names. Six from that day, and Wick. He wasn't lost there, but it's where he started.",
				"The new gun crew asked me who they were. So I told them about the moustache."],
				"opts": [["\"Did they laugh?\"", "laugh", 6], ["\"Is she still cursed?\"", "still", 6]]},
			"laugh": {"say": ["All of them, sir. Except one. New lad, right at the back.", "...I'll get him one day."], "opts": [["*Smile.", "", 4]]},
			"still": {"say": ["No, sir. She only needed somebody to mind her business."], "opts": [["*Smile.", "", 4]]},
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
		{"id": "chime_2", "title": "The transfer request", "turn": 60, "rel": 20, "after": "outpost", "nodes": {
			"start": {"say": ["Sir, I put in another transfer. Front-line signals. I want to be where it counts.",
				"Vale's got his face on. He thinks I'm going to get myself killed."],
				"opts": [["\"You count most right here.\"", "stay", 6], ["\"I'll approve it.\"", "go", -3], ["\"Why do you want to go so badly?\"", "why", 4]]},
			"stay": {"say": ["...Every squad you've sent out, I talked them in.", "They ask for me, you know. By name. One of them said it's the voice. He said you can hear I'm more scared than he is, and it cheers him up.", "Okay. Okay, sir. I'll stay. Don't tell Vale he won."], "opts": [["\"He'll know.\"", "", 2]]},
			"go": {"say": ["Really? ...Huh.", "vale|Sir. With respect. No.", "...Maybe I'll sit on it a bit."], "opts": [["*Nod.", "", 0]]},
			"why": {"say": ["Because my batch went to the front and I got a headset.", "Feels like I'm hiding."], "opts": [["\"You're not hiding. You're holding the line.\"", "", 4]]},
		}},
	],
	"tessek": [
		{"id": "tessek_1", "title": "Eyes up", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["Corporal Soi, sir. Infantry. I see them first, we all shoot them first. Works every time.",
				"Want a look through the macrobinoculars? Careful, they're calibrated to my eyes."],
				"opts": [["\"Show me.\"", "show", 5], ["\"Maybe later.\"", "", 0]]},
			"show": {"say": ["*Through the lenses, the bolts on the far wall are close enough to count.", "Beautiful, eh? Range finder, thermal, droid recognition. Saved my squad more times than I can count."],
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
			"start": {"say": ["Sir.", "*Marker nods. Then he stands there, working up to something.",
				"...Did you know an eopie can smell rain two days before it comes?",
				"They live on Tatooine, sir. It's never once been any use to them.",
				"I've got more of those. I just don't normally start."],
				"opts": [["\"Give me another one.\"", "another", 4], ["\"That can't be right.\"", "right", 3], ["\"Quiet's fine too, Marker.\"", "quiet", 3]]},
			"another": {"say": ["Right. A mynock's got no idea which way up it is. Doesn't matter to it. It just holds on.",
				"I think about that one in the gunship, sir. Quite a lot.", "That's two. I normally stop at one."], "opts": [["\"Same time tomorrow?\"", "", 2]]},
			"right": {"say": ["It was on the back of a ration box, sir.", "...I suppose they had the space to fill."], "opts": [["*Laugh.", "", 2]]},
			"quiet": {"say": ["Thank you, sir.", "*The two of you stand there for a while. It's oddly nice."], "opts": [["*Nod.", "", 2]]},
		}},
		# (Casper heard this one at the start of a campaign, before there was
		# an outpost, and from a man in the medbay cleaning his rifle)
		{"id": "sully_2", "title": "Good call", "turn": 0, "rel": 20, "after": "outpost", "pods": false, "nodes": {
			"start": {"say": ["Sir. Been meaning to say something.", "Good call at the outpost. For someone a month out of a cell.",
				"I had the ramp and the comm, see. That's my spot. You notice things from there.",
				"Most days everybody goes quiet when it gets loud. Waiting for whoever's going to tell them what to do.",
				"They didn't, sir. They were already listening for you."],
				"opts": [["\"You had the ship covered.\"", "back", 4], ["\"I was making it up as I went.\"", "up", 3]]},
			"back": {"say": ["Somebody has to, sir.", "It was mostly looking at a ramp. Nobody touched it."], "opts": [["\"Thank you, Marker.\"", "", 2]]},
			"up": {"say": ["...Don't tell Finch that. He sleeps better thinking there's a plan.", "I do too. I'll forget you said it."], "opts": [["\"Said what?\"", "", 3]]},
		}},
		# (With the pods he was never at the outpost. What he said behind the
		# bulkhead: story/chip/sabotage.txt, story/pods/night.txt)
		{"id": "sully_glass", "title": "Through the glass", "turn": 0, "rel": 0, "after": "back:sully", "pods": true, "nodes": {
			"start": {"say": ["Sir. Been meaning to ask somebody.", "On the Bastion, when that door came down. I said something to Cider, through the glass. It's thick, that glass.",
				"*He looks at his boots.", "Did he get it?"],
				"opts": [["\"You asked him if he'd eaten.\"", "eaten", 4], ["\"He got it, Marker.\"", "got", 3]]},
			"eaten": {"say": ["...That's it, sir. The ship was coming apart, and he'd skipped breakfast. It's all I could think of.", "Did he? Eat?"],
				"opts": [["\"Dumpling saw to it.\"", "tray", 3]]},
			"tray": {"say": ["Good man, that one.", "He says there was a tray out for me every day. Cider's never mentioned it.", "I've had three since I got back, sir. I'm catching up."],
				"opts": [["\"Go and have a fourth.\"", "", 2]]},
			"got": {"say": ["Good. He won't say so. He just put a tray in front of me and went off to count something.", "It was still warm, sir."],
				"opts": [["\"Then eat up.\"", "", 2]]},
		}},
	],
	"torque": [
		{"id": "torque_1", "title": "Fix it", "turn": 0, "rel": 0, "nodes": {
			"start": {"say": ["General. If it's broken, I fixed it. If it's not broken, give me five minutes.",
				"Also this ship's making a noise. I like the noise. Don't let anyone fix the noise."],
				"opts": [["\"Noted.\"", "", 2], ["\"What noise?\"", "noise", 3]]},
			"noise": {"say": ["A sort of 'whum'. Happy whum. Unhappy whum means a reactor core's going. Buy Tessaro, not the cheap stuff."], "opts": [["\"Happy whum. Got it.\"", "", 1]]},
		}},
	],
}


## His chapters in this campaign. ("pods": one that only happens with, or
## without, the escape pods.)
static func plot(id: String) -> Array:
	var all: Array = PLOT.get(id, []).filter(func(c): return bool(c.get("pods", Pods.used())) == Pods.used())
	if id == "hunker" and Emberwake.old():
		# (an older save: you'd found her before he ever told you her name)
		return all.map(func(c): return _known_ship(c) if c.id == Emberwake.NAMED else c)
	return all


static func _known_ship(c: Dictionary) -> Dictionary:
	var out := c.duplicate(true)
	out.nodes.now = {"say": ["You know where, sir. You found her.", "*He lowers his voice, as if she might hear.*",
		"The Emberwake. She's the one. I should have told you the day her name came up."],
		"opts": [["\"I'm glad you told me.\"", "", 8], ["\"Then you'd better fix her.\"", "", 5]]}
	return out


## Minks checks in on you every so often (Casper: "checks in on you to see if you're doing okay").
const CHECKIN := {"every": 6.0 * 3600.0, "nodes": {
	"start": {"say": ["Just doing the rounds, sir. How are you keeping?"],
		"opts": [["\"Tired, but managing.\"", "tired", 3], ["\"Good, thanks Minks.\"", "good", 2], ["\"The memories... some are coming back.\"", "mem", 4]]},
	"tired": {"say": ["Get some rack time. The war will still be here when you wake up. Sadly."], "opts": [["\"I will.\"", "", 1]]},
	"good": {"say": ["Glad to hear it. Shout if that changes."], "opts": [["\"Will do.\"", "", 1]]},
	"mem": {"say": ["Are they? That's... good. I think. Go easy on yourself if they're bad ones."], "opts": [["\"Thanks, Minks.\"", "", 2]]},
}}

## A topic with a third entry only comes up once that's so (SoFar).
## PAINT: the crew's memorial paint. Casper (Dec 21): "lets make those guys
## regular troops and they paint it when the supplies come in to remember the
## 77th". The supply shuttle on Anaxes brings Bastion paint stock (Prologue.
## arrivals sets the flag); Vale, Chime and Cider each paint a mark of
## somebody the 77th lost with the Bastion (the stories are ours).
const PAINT := "shuttle"

const ASK := {
	"minks": [["\"What's the 77th?\"", ["The 77th Expeditionary Fleet. Admiral Jorgensen's regiment. He stood it up barely a month before he came for you: troopers to fight from his ships.",
			"Dawnbreaker was the first company he raised, and the biggest. Now it's what fits aboard the Mixoo-1.", "That's the whole story, sir. For now."], "lost"],
		["\"What's the 77th?\"", ["The 77th Expeditionary Fleet. Admiral Jorgensen's regiment. He stood it up barely a month before he came for you: troopers to fight from his ships.",
			"Everybody told him ships have crews and armies have troopers, and you can't have one do both.", "He said he'd like to see it written down where it says that. Vale found it for him. He had it framed.",
			"Dawnbreaker's the first company he raised, and the biggest. We don't mention the second part to the others, sir."], "!lost"],
		["\"Tell me about Admiral Jorgensen.\"", ["He walked the decks at night. Knew every trooper's name. Asked about our days like the answer mattered to him.",
			"When the reactor went, he didn't run for the hangar. He took a squad down to deck nine to save her, and sent the rest of us to you.", "*Minks is quiet for a moment.", "Nobody's heard from him since. That's who he was, sir. Is. Is, sir."], "lost"],
		["\"Tell me about Admiral Jorgensen.\"", ["He walks the decks at night, sir. Every deck. He knows every trooper's name, and there's a thousand of us, and we've all got the same face.",
			"First week, he stopped me outside the mess and asked how my day was. I gave him the readiness report. He let me finish.",
			"Then he said, \"And how was your day, Commander?\"", "Nobody'd asked me that before. I didn't have an answer ready. I do now. I keep one, just in case."], "!lost"],
		["\"Where does everybody sleep?\"", ["There aren't many beds aboard, sir. I understand that, and so do the men. Some of them just find a spot.",
			"The rest rotate shifts. We need three men awake at all times to man everything, so there's always a warm bunk coming free.",
			"Finch sleeps behind the lockers. Halves sleeps anywhere, standing up if he has to. I found Bell under the gunship once and nearly called it in."], "shuttle alive:halves"],
		["\"Where does everybody sleep?\"", ["There aren't many beds aboard, sir. I understand that, and so do the men. Some of them just find a spot.",
			"The rest rotate shifts. We need three men awake at all times to man everything, so there's always a warm bunk coming free."], "lost !shuttle"],
		["\"Where does everybody sleep?\"", ["There aren't many beds aboard, sir. I understand that, and so do the men. Some of them just find a spot.",
			"The rest rotate shifts. I found Bell under the gunship once and nearly called it in.", "There's one bunk nobody'll take, sir. It's made up every morning. I don't ask who does it."], "shuttle !alive:halves"],
		["\"Why 'Dawnbreaker'?\"", ["Ask Rook. He was there when it started. I only gave it the name.", "*Minks looks away for a moment.", "He won't like you asking. Ask him anyway, sir. It's good for him."]],
		["\"The crew have been painting.\"", ["The paint came in with the shuttle, sir. Bastion stock: gold and blue-grey, ordered before she went and never delivered.",
			"A month ago the 77th was a fleet. A Venator, a thousand men, the Admiral. Now it's us, and the Mixoo-1.",
			"So they're painting the ones who aren't here onto the ones who are. Ask them, they'll tell you who. I let them. I'd have done it myself if I could hold a brush steady."], PAINT],
		["\"What does my file say?\"", ["Mostly redacted, sir. What's left says you held a line at Kothlis for nine days with a company and a half.",
			"And that the droids had you for a month and got nothing out of you. So they built that chip instead.", "You're stubborn, sir. They couldn't break that, so they had to cheat."]],
		["\"What's in the book, Minks?\"", ["Names, sir. The ones we've lost. Name, number, what he was good at.",
			"I started it when I was a sergeant. I thought, I'll never forget any of them. Then one morning I couldn't remember what Tack's laugh sounded like.",
			"So now I write it down the same day. What they were good at. What made them laugh. Who they owed credits to.",
			"It sounded like a door, sir. Tack's laugh. A big old door that wants oiling. It came back to me in the end.", "...It's first on his line."]]],
	"rook": [["\"What does an ARC do?\"", ["The jobs regular troopers can't. Infiltration. Demolition. Making clankers regret existing."]],
		["\"Why hate them so much?\"", ["They're machines that kill my brothers and don't even know why.", "I know exactly why I kill them back."]],
		["\"How did Dawnbreaker Company start?\"", ["...Minks put you up to this.", "The Admiral picked us out of the Kamino graduates and the leftovers of broken units. Me. Hunker. Minks.",
			"Our first drop was on a rock nobody remembers. Droids dug in on the ridges, artillery all night. We held till sunrise.",
			"The Admiral came down himself, looked at us and said: \"There. Dawnbreakers.\" It stuck.",
			"*Rook clears his throat.", "He'd have hated how few of us are left. We done, sir?"], "lost"],
		["\"How did Dawnbreaker Company start?\"", ["...Minks put you up to this.", "The Admiral picked us out of the Kamino graduates and the leftovers of broken units. Me. Hunker. Minks.",
			"Our first drop was on a rock nobody remembers. Droids dug in on the ridges, artillery all night. We held till sunrise.",
			"The Admiral came down himself, looked at us and said: \"There. Dawnbreakers.\" It stuck.",
			"*Rook clears his throat.", "It was a good sunrise. That stays between us. We done, sir?"], "!lost"],
		["\"Who sabotaged the Bastion?\"", ["Don't know. Yet.", "Reactors don't fail by themselves, and droids don't stroll onto a Venator. Somebody let them in. Somebody aboard.",
			"I'll find him, sir. And when I do, you won't want to be in the room."], "lost"],
		["\"Do you ever relax?\"", ["I sat down once. Last month.", "...", "Finch had put a cushion there. I don't know where he got it. I didn't ask.",
			"It was comfortable. I got up again.", "Don't tell him it was comfortable, sir."]]],
	"hunker": [["\"Best ship you've flown?\"", ["Venator, obviously. Turns like a moon, hits like ten.", "Second best: a stolen Hutt yacht. Long story. Different moustache era."]],
		["\"Tell me about the Hutt yacht.\"", ["HA! I knew you'd ask. Sit down. No, not there, that's Wick's. There.",
			"So. There's this Hutt, and he's got a yacht, and he's got us locked in the hold of it. Me and four infantry lads.",
			"And I say to them: lads, I can fly this. And they say: have you flown one before? And I say: how different can it be?",
			"It had one lever, sir. ONE. The size of my leg. You had to hug it.",
			"I hugged that lever for six hours. We went through an ice ring. We went through a wedding. There was cake on the viewport till the next system.",
			"Best landing of my life. The yacht never flew again, mind. But it was the best landing."], "lost"],
		["\"Tips for space battles?\"", ["Put your big ships in front, let the small ones flank, and never, ever park next to a Lucrehulk.", "Oh, and right-click where you want them. Hold Shift and they'll fly you a whole route. Saves so much shouting."]],
		["\"How did the Mixoo-1 get clear?\"", ["Luck, mostly. And me. Mostly me.", "Bastion's reactor was going, the hangar was on fire, and I took her out through the gap sideways.",
			"The Admiral was down on deck nine with the reactor squad. Whatever he did down there bought us the minutes.", "...Next question, sir."], "lost"]],
	"vale": [["\"Anything to report?\"", ["Supplies are logged, the watch schedule is posted and Chime has been told twice to stop drawing on the holotable."]],
		["\"Do you like it, Vale? The filing?\"", ["*He looks at you as if nobody has ever asked. Nobody has.", "Yes, sir. Very much.",
			"On Kamino there were nine of us to a pod and everything was the same. The bunks, the food, us.",
			"Then somebody gave me a form with a space on it for my name. It was the first thing I ever had that was only about me.",
			"So I like to see that they're filled in properly, sir. That's all."]],
		["\"What are the V's for?\"", ["On the Bastion's hangar deck, a V chalked on a gunship's nose meant cleared to go. I chalked them, sir. Every launch, for a year.",
			"The night she went, the Mixoo-1 got the last V. Three deck crews stayed at their posts to get her out. None of them came after.",
			"*Vale straightens, very correct.", "So I wear three V's. One for each crew. It's in the regulations somewhere that I'm allowed. I checked."], PAINT]],
	"chime": [["\"Anything on the scopes?\"", ["Separatist chatter's up near the Outer Rim. Nothing I can't decode. Probably. Mostly."]],
		["\"Can we call anyone from here?\"", ["Not far, sir. The Mixoo-1's dish was built for talking to the Bastion, and the Bastion's gone.",
			"Give me salvage and time and I'll rig her a proper long-range array. Then it's Kamino, Coruscant, anyone.", "vale|Through the proper channels."], "lost !array"],
		["\"Can we call anyone from here?\"", ["Anyone, sir! Kamino, Coruscant. I got a caf shop on Corellia by accident. Nice lady. Very confused.",
			"vale|He ordered two.", "They don't deliver this far out, sir. I asked."], "array"],
		["\"What's with the tooka?\"", ["What tooka? I don't... Okay. The one on the holotable.",
			"There was one in the hangar on Kamino, sir. A real one. It must've come in on a freighter. It lived behind the fuel drums, and we weren't supposed to know.",
			"We all knew. Our whole batch fed it. It got really fat.", "Then one day it wasn't there. Somebody said it got on another freighter.",
			"So I put it on the map. That way it's always somewhere, you know?", "vale|...I did not know that. I have been rubbing it out."]],
		["\"Why the gold stripe?\"", ["The Bastion's signals crew all wore one, sir. Gold down the middle: the line every message runs along. I was the new boy. Hadn't earned mine yet.",
			"When the reactor went they stayed in the comms room and kept every channel open, so the Admiral could talk the hangar through it.",
			"*Chime runs a thumb down the stripe.", "Somebody has to wear it now. Reckon I've earned it."], PAINT]],
	"tessek": [["\"Spot anything?\"", ["Droid scouts at the edge of the system, sir. Two of them. They look, we look back.", "Rook wants to go out there and say hello."], "lost"],
		["\"Spot anything?\"", ["Stars, sir. Lots of them.", "One of them's moving. ...No. That's a shuttle.", "Big ship like this, there's nothing for a spotter to do. I've started on the crew. Vale's left boot is new."], "!lost"],
		["\"Why did you leave the 212th?\"", ["Didn't leave, sir. My platoon was disbanded. Too few of us left to call it a platoon.", "Half of them went to the 496th Special Environment Battalion. The Outer Rim needed people, so I went to the 77th.", "Still talk to them when the comms let me. They're good men. Cold men, these days."]],
		["\"What's the furthest you've ever seen?\"", ["Fourteen klicks. Ryloth, on a clear morning, from the top of a water tower.",
			"I was meant to be looking for armour. I found it. Six tanks. I called it in.",
			"Behind the tanks there was a farm, sir. A woman hanging out her washing. Tanks going past the end of her garden and she's hanging out sheets.",
			"I watched her do the whole line. I should've been looking at the tanks.", "She folded them after. The next day. I checked."]]],
	"pike": [["\"How are the wounded?\"", ["Mending, sir. They complain, they eat, they ask when they can get up. That's three good signs.", "I'll shout if that changes. You'll hear them shout first."], "hurt"],
		["\"How are the wounded?\"", ["There aren't any, sir. I've counted the bandages twice. I'd like to keep on being bored.", "If you want to help: bring them all back like that every time."], "!hurt"],
		["\"How do you put up with Marker?\"", ["He counts the ceiling tiles out loud, sir. He's named the bacta tank. He told me a fact about eels while I was stitching a man up.",
			"Our second week out, we lost a trooper on my table. I'd done everything right. I'd done everything twice.",
			"I sat down on the floor and I couldn't get up. And Marker sat down next to me and said, \"Did you know a Gungan can hold its breath for an hour?\"",
			"I said I did know. He said, \"All right. Did you know about their ears?\"", "He did forty minutes on ears, sir. Then I got up.",
			"So that's how."], "alive:sully"],
		["\"Why the gold visor frame?\"", ["Doc Lancet's. The Bastion's chief medic. Taught me everything I know, including how to stitch my own leg.",
			"When the alarms went he stayed in the med bay. There were men in there nobody could move, and he wasn't leaving them.",
			"He wore a gold frame round his visor so the wounded could find him in the smoke.", "Now they'll find me, sir."], PAINT]],
	"sully": [["\"Anything on your mind?\"", ["...No, sir.", "*He thinks about it.", "The food. The food's on my mind."]],
		["\"Why do you follow Cider about?\"", ["He looks after everybody, sir. Somebody ought to be looking after him.",
			"He doesn't eat if you don't put it in his hand. He'll say he has. He hasn't. I count the trays.",
			"So I walk behind him and I talk, and he gets annoyed, and when he's annoyed he forgets to be worried.",
			"It's a system. Don't tell him it's a system."], "alive:pike"]],
	"torque": [["\"What needs fixing?\"", ["Everything, sir. Always. Start with whatever's on fire."]],
		["\"Who taught you to fix things?\"", ["Nobody. That's how you can tell, sir.",
			"I was assault. My job was to break doors. Then one day we needed a door to shut, quick, and I was the only one who knew how they came apart.",
			"Turns out it's the same job backwards.", "I like backwards better. You break a door and that's it, it's broken. You fix one and somebody walks through it tomorrow and never thinks about you once.",
			"That's the dream, that, sir. Nobody thinking about it."]]],
	# The rest of the 77th (v0.98: they only had lines to share till then).
	"uro": [["\"What does a captain do all day?\"", ["Walks round, sir. That's the secret. They think I'm checking on things.",
			"I look in on every room, and I say something about boots. Then they know somebody's about, and they stand up straighter, and they talk to each other about how I went on about boots.",
			"Nothing brings men together like a captain and his boots."]],
		["\"You keep a list on me.\"", ["Parts of the Commander's stories I think are true, sir. It's got longer since I met you.",
			"The bridge at Tarn is on it. Nine days at Kothlis is on it. The speeder through the banquet is not.", "...It isn't true, is it, sir?"]]],
	"looker": [["\"How do you keep your armour so clean?\"", ["Effort, sir. I get up twenty minutes before the others. I do the plates, then the kama, then the plates again, because the kama sheds.",
			"The men laugh about it. I let them. But I've seen what a scared trooper does when it all goes wrong: he looks for somebody who looks like it isn't.",
			"So I look like it isn't.", "And I do have very good shoulders, sir. It'd be a waste."]],
		["\"Kamino really named you Looker?\"", ["A trainer did, sir. I spent a whole combat drill watching my own reflection in a puddle.",
			"I was checking my form.", "...I passed the drill. Nobody ever mentions that I passed the drill."]]],
	"crowe": [["\"What's the story with the wings?\"", ["I fell off a landing pad, sir. On Kamino. Four storeys into the sea.",
			"And I flapped. I'm told I flapped the whole way down.", "They fished me out and somebody had already painted the wings on my bunk. So. Crowe.",
			"I could've got angry. But I thought about it, and there were nine brothers leaning over that rail, and every one of them had gone for a rope before he started laughing.", "That's a good batch, that is."]],
		["\"You're always sitting down.\"", ["Conserving energy, sir. It's tactical.", "A trooper's got about four hours of running in him a day. I'd hate to waste any on corridors."]]],
	"finch": [["\"Are you always this cheerful?\"", ["Pretty much, sir! I tried being grim once. Rook gave me lessons. I did a whole morning.",
			"You have to stare at things. I stared at a wall, and there was a little bit of paint on it that looked like a nuna.",
			"I laughed. Rook said I'd failed.", "But he went and looked at the wall, sir. After. He thought I'd gone. He looked at it for ages."]],
		["\"What do you spot first?\"", ["Movement, sir. Then colour. Then whether it's got a gun.", "Soi does it the other way round. That's why he's better at it and I'm better at birds."]]],
	"starrs": [["\"What happened at Kothlis?\"", ["That's MY question, sir! You called in a fleet on a busted comlink.",
			"I've worked it out. I've thought about nothing else. You'd need a power cell, a spoon and somebody very stupid to stand outside and hold the wire.",
			"So what I want to know, sir, is who held the wire?", "...It was you, wasn't it?", "Don't tell me. It's better if I don't know for sure."]],
		["\"Who's winning at cards?\"", ["Me, sir. Finch owes me sixty credits. Crowe owes me his boots. Bell owes me a favour, and he won't say what sort.",
			"I'm not even good at it. You just wait until Finch goes quiet. Finch only goes quiet when he's got something."]]],
	"plasma": [["\"What happened with the fuel cell?\"", ["First week out of Kamino, sir. A sergeant points at a crate and says, \"Plasma, that wants cooling.\"",
			"I'm a medic. I thought he meant blood plasma. So I put it in the cold store, with the blood.",
			"It was a fuel cell. They don't like the cold. They don't like it a LOT.", "Nobody was hurt. There was a door I felt bad about.",
			"And the sergeant looked at where the door had been, and he said, \"Well done, Plasma.\" And I thought, oh no. That's my name now."]]],
	"halves": [["\"Why 'Halves'?\"", ["I never finish anything, sir. Meals. Push-ups. My first haircut.",
			"They split our batch for the 77th, and I was half asleep, and I only heard half the orders.",
			"I'm trying to be better about it. I've nearly..."]],
		["\"You weren't on the Bastion.\"", ["No, sir. Me and Dumpling were on Coruscant, waiting on a transport. It was late.",
			"We sat on our kit bags for nine hours, moaning about it. We'd have been aboard her that night.",
			"Dumpling worked it out first. He stopped eating. I'd never seen him do that.", "So we got the next thing going your way, sir. It seemed like the least we could do."], "shuttle !pods"],
		["\"How long were you on the Bastion?\"", ["Six hours, sir. It should've been fifteen. Our transport was nine hours late.",
			"I'd unpacked half my kit. I keep thinking about the other half. There was a really good sock in it.",
			"Dumpling did the sums, that first night. If we'd been on time, they'd have put us in with Captain Uro's lot. Right at the back.",
			"He stopped eating. I'd never seen him do that.", "Then he looked at Cider's tray, and he got up."], "missing:uro"],
		["\"What was that you were writing?\"", ["Nothing, sir. A letter. It's nearly...", "...I've got a good start. And I know how it ends.", "It's the bit in between."], "pods !lift"]],
	"dumpling": [["\"What's the best thing you've ever eaten?\"", ["Coruscant, sir. Lower levels. There's a man with a cart.",
			"He does a dumpling. It's about this big. You bite it, and there's soup in it. IN it. The soup's on the inside.",
			"I asked him how he gets it in there. He said nobody had ever asked him nicely before. He showed me.",
			"I had eleven. I missed a transport.", "...I think about that man quite a lot, sir. I never got his name."]]],
}

## Is this ASK topic on offer right now?
static func ask_open(q: Array) -> bool:
	var after := String(q[2]) if q.size() > 2 else ""
	return SoFar.has(after) and (SoFar.about_missing(after) or SoFar.fits([q[0]] + q[1]))


## What they say while wounded (Casper: "they will tell you how it hurts").
const HURT := {
	"tessek": ["*Soi goes to salute, and thinks better of it.", "Took a bolt through the shoulder, sir. Spotted the droid. Just... a second too late.", "Can't hold the macrobinoculars steady. That's the part that stings."],
	"pike": ["*Cider is trying to read his own chart upside down.", "Don't look at me like that, sir. I've had worse. I've stitched worse. On me.", "Ow. Ow. Okay, that one hurt."],
	"sully": ["...Sir.", "*Marker lifts his bandaged hand an inch and lets it drop.", "Hurts. Food's still bad. Same as always."],
	"torque": ["Blast singed half my kit and most of my eyebrows, sir.", "Ribs feel like someone used them as a hydrospanner. Don't make me laugh. Seriously. It hurts."],
}
const HURT_ANY := ["*He shifts his weight and grimaces.", "Got clipped out there, sir. It hurts like nothing else.", "Give me a few days. I'll be back on the line."]

## For a while after a story clone dies, the others mourn him. {name} = who.
const MOURN := {
	"minks": ["I've written {name}'s line in the book, sir. Name, number, what he was good at.", "It's quiet aboard today. {name}'s bunk is still made."],
	"rook": ["...{name}. Yeah.", "*Rook doesn't turn his head. He's been looking at the same spot for a while.", "Don't. Not about {name}. Give me a target instead."],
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
			"I've told the others. Wrote his line in the book. Name, number, what he was good at."],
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
		{"after": "venator", "say": "Mind the wet paint, I gave the Venator racing stripes. Kidding. Mostly."},
		"Every ship in here has a name and a mood. Learn both, sir."],
	"vale": ["Research desk, sir. Everything is logged in triplicate. Regulations say one project at a time, so one project at a time it is.",
		"Refit requests go through me, sir. Form 12-C. I've already filled it in for you.",
		"Chime keeps asking to 'test' the turbolaser coils. The answer is in the manual, sir. The answer is no.",
		"The bench is tidy, the plans are filed, and the paperwork is current. In that order, sir."],
}
const WORK_ASK := {
	"rook": [
		["\"Who's the best shot in here?\"", ["Depends who's asking.", "In the field? Whoever's still standing. Snipers get the long rifles. The rest get me shouting at them."]],
		["\"How do perks work?\"", ["Two on offer for every rank, up to warrant officer. You pick one. He lives with it.", "Earned in the field, picked in here. Click a man, click the gold node. Don't overthink it."]],
		["\"What happens to a fallen trooper's kit?\"", ["Cleaned. Racked. Nobody touches it for a week.", "Not a regulation. My rule."]],
	],
	"hunker": [
		["\"Which ship's your favourite?\"", ["Whichever one I'm flying!", "...Fine. Mixoo-1. She's held together with tape and spite. Like me."]],
		["\"How do I keep my ships alive?\"", ["Shields up, don't park next to a Munificent, and fit a med bay.", "And a recovery bay. Escape pods don't pick themselves up, sir."]],
		["\"Ever take the helmet off in here?\"", ["In here? With all this shiny hull plating to see myself in?", "Ha. No, sir. Next question."]],
	],
	"vale": [
		["\"How does research work?\"", ["One project at a time, sir. It costs credits and supplies up front, and it carries on while you're busy elsewhere.", "Research Stations on your worlds make it quicker and open the higher levels. One station for level 2, two for level 3. It's all in the manual."]],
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
	# (While Starrs is missing. Stew came aboard after the Bastion, so he only
	# knows him from what the others say.)
	{"after": "missing:starrs", "say": ["There is an empty chair at that table, sir.", "I am told it insults the cook. I have given it the big bowl."]},
	{"after": "missing:starrs", "say": ["Everybody tells me the stew is good, sir.", "Private Bell says there is a Corporal Starrs who will be honest with me. I am looking forward to it."]},
	{"after": "missing:starrs", "say": ["Nobody has been sick today, sir. Nobody has complained either.", "I was told there would be complaints."]},
	{"after": "pods alive:dumpling", "say": ["Private Dumpling came back for more, sir.", "I asked him what was wrong. He said nothing was wrong. I have written it down. It is my first one."]},
	{"after": "lift", "say": ["Two men did not come to dinner, sir.", "I kept it warm. I was told I could stop. I have not stopped."]},
]
const STEW_ASK := [
	["\"What's on the menu?\"", ["Ration stew, sir. Tomorrow we have ration stew.", "It is tomorrow's stew. I have already made it.", "starrs|It's the same pot, sir. It's been the same pot since the day he got here."]],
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

## Small talk. Lines about the ship they're on now, the Bastion or a fight wait
## for them (SoFar).
const CHAT := {
	"minks": ["Keep your chin up, sir.", "Rook's been eating standing up again. I'll have words.", {"after": "won", "say": "Good work out there, sir. They're still talking about it at mess."},
		{"after": "lost", "say": "Counted heads at mess again. Still short of the Bastion's crew. ...Sorry, sir. Habit now, the counting."},
		{"after": "lost", "say": "Not many beds aboard, sir. The men find a spot or rotate shifts, and three of us stay awake to man everything."},
		["Found a sock in the war room this morning, sir. One sock.", "I held it up at roll call. Nobody claimed it. The whole company, all looking at the ceiling.",
			"Then Finch says, very quietly: \"What colour is it?\"", "It's grey, sir. They're all grey. We've all got the same socks."],
		["Sit down a minute, sir. You've been on your feet since I got up, and I got up yesterday.", "That's better.", "...You're going to stand up again as soon as I turn round, aren't you?"],
		{"after": "lift", "say": ["Wrote two more in ink, sir.", "I keep the pen in a different pocket now. So I don't reach for it by accident."]},
		{"after": "ridge_named", "say": ["Five new lines in the book, sir. Name, number, what he was good at. Rook knew all of that last bit.", "Lobe's says: \"Hears soup.\""]}],
	"rook": ["Sir.", "Droids don't sleep. Neither do I.", "If this is small talk, I'm busy.",
		["Finch asked me what my favourite colour is.", "I told him I don't have one.", "He's asked me every day since. He's going through them one at a time. He's on greens.", "...It's green. Don't tell him. He's enjoying himself."],
		["Heard a noise in the vents last night. Went in after it.", "Two hours. On my elbows.", "It was a loose bolt, sir.", "I've kept the bolt. It knows what it did."],
		{"after": "lift alive:torque", "say": ["I've timed our lift, sir. How long it takes to get out of it.", "Nine seconds. Bell's got it down to four."]},
		{"after": "renn !renn_caught", "say": ["Cell's ready, sir.", "I took the blanket out.", "...I put it back. Minks made me."]},
		{"after": "ridge_named !ridge_over", "say": ["Vale made me a copy, sir. Five numbers.", "I'm on the third one. Ask me tomorrow."]},
		{"after": "ridge_over", "say": ["I got all five numbers right this morning, sir.", "Said them to the lockers. The lockers didn't mind."]}],
	"hunker": [{"after": "venator", "say": "Is it me or does the Venator smell like a moustache shop today?"}, "Want to hear about the time I flew through an asteroid? Twice?", "Sir! Lovely day for a hyperspace jump.",
		["Sir! Ask me how close I got us to that last rock.", "Go on. Ask me.", "...You're not going to like it, so maybe don't ask me.", "But if you DID ask me, I'd say I could've leaned out and signed it."],
		["You know what nobody tells you about hyperspace, sir?", "It's boring! It's blue! It's just blue for hours!", "Wick used to read out loud to pass the time. Engine manuals. He did all the parts in different voices.", "The coolant valve was a very posh lady."],
		{"after": "lift", "say": ["Two names on that seat now, sir. Wick's, and the lad's.", "It's getting so I have to introduce them."]}],
	"vale": ["All logs current, sir.", "Regulation 3-4 suggests a ten-minute break every four hours. I've scheduled yours.",
		["Sir, I have a complaint on file. It's from me. It's about Chime.", "It says he hums while he works. I've attached the tune.", "...It has been in my head for four days, sir. That is the second complaint."],
		["I have been asked to round my reports down, sir. For readability.", "I tried it. I got one to a single page.", "I didn't sleep. I've put the other eleven back."],
		# (Casper, Dec 24: "lets make this mentioned beforehand that this was
		# taken but we didnt have enough time to analyse it")
		{"after": "free !lift", "say": ["I have a box of papers to read, sir. It is from the transport we found you on.", "There are four hundred pages. I have read nine of them.", "It is not that they are dull, sir. It is that there is a war."]},
		{"after": "renn", "say": ["I filed you under furniture, sir.", "I have written a correction. It is eleven pages long. It says sorry on most of them."]},
		{"after": "ridge_named", "say": ["Somebody has changed a report in pencil, sir. There is no form for it.", "...I know who it was, sir. I would rather not say."]}],
	"chime": ["Another day, another console.", "Vale caught me drawing a tooka on the holotable again.",
		["Sir! You know how I practise what to say on the comm, so I sound official?", "I've been doing it in the mirror. \"Control to all units.\" Like that. Really deep.",
			"Rook was behind me.", "He didn't say anything. He just nodded, sir. ROOK nodded. I think it was a good one!"],
		["I picked up a song last night, sir. On an open channel, right at the edge. Somebody's radio, light years away.", "It'd been travelling for ages just to get here. And it was terrible.", "I listened to the whole thing."],
		{"after": "lift", "say": ["Kamino sent a form, sir. It asks how the new ones are getting on. It's got two boxes. \"Well\", and \"Very well\".", "I haven't sent it back yet."]}],
	"tessek": ["Eyes up, sir.", "Clear skies so far.",
		["Been counting how often people look at the window, sir. When they think nobody's watching.", "Minks, eleven times a day. Chime, forty. Rook, never.", "Rook looks at the reflection. Checks who's behind him.", "You're on nineteen."],
		["The trick with watching is not to look for things, sir.", "You look at everything the same, and wait for the bit that's wrong.", "It's Finch, mostly. Finch is the bit that's wrong."],
		{"after": "lift", "say": ["I still like windows, sir. I just stand to one side of them now.", "So does everybody. It's got very crowded at the side."]}],
	"pike": ["Drink some water, sir. Augments run hot.", "Stop scratching the arm.",
		["I put a sign up in the medbay, sir. \"Do not touch the bacta tank.\"", "By lunch somebody had touched it.", "I put up a second sign. \"I know who you are.\"", "I don't, sir. But six men have come in and apologised."],
		["Everyone in here has the same blood type, sir. You'd think that'd make it easy.", "It does. It's the only thing about them that does."],
		{"after": "lift", "say": ["I've put in for two more of those breathers, sir. Then two more. Then two more.", "Vale says I've sent him the same form nine times. I said it's a good form."]}],
	"sully": ["Sir.", "*Marker nods.",
		["Sir. A Hutt's got three hearts.", "...That's all. I just think about it sometimes. Three.", "You'd never know which one was upset."],
		["Did you know there's a fish on Naboo that eats a bigger fish, that eats a bigger fish?", "I asked where it stops.", "Nobody knows, sir. They stopped going down there."],
		["Cider told me I could tell you one fact a day.", "I've been saving up. I've got a really good one for tomorrow.", "Don't be ill tomorrow, sir."]],
	"torque": ["Happy whum today, sir.", "If you hear a bang, it wasn't me.",
		["Fixed the door by the mess, sir. It sticks now.", "It didn't stick before. It didn't close before, either. So it's one problem swapped for a better one.", "That's all engineering is, sir. Swapping up."],
		{"after": "shuttle", "say": ["Somebody's been using my good spanner to stir something.", "I'm not angry. I just want to know what needed stirring that badly.", "...It smells of stew, sir."]},
		{"after": "lift", "say": ["I've put a hatch in the roof of our lift, sir. And one in the floor. And one in each wall.", "It's mostly hatch now."]}],
	"uro": ["Commander. Company's in order.", "Boots, sir. It's always boots.",
		["Inspection this morning, sir. Everything in its place. Every bunk made, every locker shut.", "So I looked under the bunks.", "There's a whole second barracks under there, sir. It's got a rug.", "I've decided I didn't see it."],
		["The Commander writes them all down when they're gone, sir. I'd rather tell them now.", "I told Crowe this morning that he's a good soldier.", "He asked if he was dying."]],
	"looker": ["Commander. Standards, sir. Somebody has to.", "I've had this kama pressed, sir. You can tell.",
		["Crowe asked me what I see when I look in the mirror.", "I said, the same as you, Crowe. Exactly the same as you. We're clones.", "He said, \"Then why's it take you so long?\"", "...I've been thinking about it all morning, sir."],
		["A lieutenant should never run, sir. It alarms the men.", "You walk quickly. With purpose. Chin up.", "I did it under mortar fire once. I was so composed I got there last."]],
	"crowe": ["Just resting my eyes, sir. One at a time.", "Sir. If Uro asks, I've been standing up.",
		["I've worked it out, sir. If I volunteer for the night watch, I miss drill.", "If I miss drill, I do extra drill. But that's at noon, and I'm asleep at noon because of the watch.", "So they can't have me. I'm a ghost.",
			"...Captain Uro says he's worked it out as well."],
		["Found a spot behind the pipes where it's warm, sir. Nobody knows about it.", "Finch was in it.", "He'd already labelled it \"Crowe's spot\". He'd been keeping it warm for me.", "How am I meant to be angry about that?"]],
	"finch": ["Morning, sir! It's always morning somewhere.", "Sir! I can see your boots from here!",
		["Sir, sir. I've been naming the stars out of the mess hall window.", "There's Big Steve. There's Small Steve. There's The Other One.", "Crowe says they've got real names. I said so has Steve.", "I've done forty. I'm running out of Steves."],
		["I asked Rook to teach me how to walk quietly, sir.", "He said, \"Take your left boot off the pan, Finch.\"", "And I looked down, and I was standing in a pan!", "He's SO good, sir."]],
	"starrs": ["Comms are clear, sir. Too clear. It's boring.", "You play cards, sir? You've got the face for it. Can't tell a thing.",
		["I got a transmission from a battle droid last night, sir. Wrong channel.", "It says: \"Is anyone receiving?\" I said: \"No.\"", "It says: \"Roger roger,\" and rings off.", "I've never been so happy in my life."],
		["People have been making comlinks for a thousand years, sir. A thousand. And you still have to hit them.", "There's a spot. Just here. I tell the shinies it's a reset switch."]],
	"plasma": ["All fine, sir. I haven't touched anything.", "If you see Cider, sir, I did wash my hands.",
		["I bandaged a pipe this morning, sir.", "It was leaking! I had bandages! It's what I know!", "It's holding, though. I check on it every hour. I think it's looking better."]],
	"halves": ["Sir. I was just about to... Something. It's gone.", "Awake, sir. Definitely awake.",
		{"after": "!lift alive:dumpling", "say": ["I started writing a letter, sir. Then I thought, who to?", "Everyone I know's in this room.", "So I'm writing it to Dumpling. He's sitting next to me. He keeps trying to read it before it's done."]},
		{"after": "lift !alive:dumpling", "say": ["I finished my dinner, sir. All of it.", "Well. Somebody's got to."]}],
	"dumpling": ["Mmf. Sorry, sir. Mmf.", "Is that the lunch bell, sir? No? Just checking.",
		["Did you know you can tell what day it is by the stew, sir?", "It's thicker at the end of the week.", "On the last day you can stand a spoon up in it. I look forward to that all week."],
		{"after": "pods !alive:halves", "say": ["I've got his letter, sir. I read a bit of it every night.", "I'm being slow on purpose."]}],
}
