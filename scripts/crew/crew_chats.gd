class_name CrewChats
extends RefCounted
## What the hub's clones say to each other, and to you as you walk past
## (v0.63). Casper, Dec 22: "you can overhear conversation", "if you interact
## with them as theyre talking, their conversation shifts a little", and
## "when you walk by the clones, the above head textbox will say something
## like Commander. / Sir! Good to see you". CrewTalk plays them.
##
## A chat:
##   id, room      where they have it ("any" = wherever they happen to be)
##   say           "who|words", one box at a time
##   cut           what they say when you walk in on it, in the dialogue box
##   you           your answers: [reply, what they say to that, friendship]
##   again         the second time you cut in on it
##   when          "mourn" only after a death, "win" only after a won battle
##   walk          true: they have it on the way somewhere
## Nobody says a name you haven't learned yet: CrewTalk checks that itself.

const CHATS := [
	{"id": "tooka", "room": "war", "say": ["vale|There is a tooka on sector nine.", "chime|That's a nebula.", "vale|It has whiskers, Chime.", "chime|...It's a rare nebula."],
		"cut": ["chime|Sir! We were just, uh... looking at a nebula.", "vale|It is a tooka, sir. I have asked him to remove it."],
		"you": [["\"It's a good tooka.\"", ["chime|THANK you, sir.", "vale|I will have to file that, sir. Under what, I do not know."], 1],
			["\"Get it off my map.\"", ["chime|Yes, sir. Sorry, Captain Whiskers.", "vale|It has a rank?"], 0]],
		"again": "vale|Still the tooka, sir."},
	{"id": "timing", "room": "war", "say": ["vale|Captain. You came through here at fourteen past.", "uro|I did.", "vale|Yesterday it was twelve past.", "uro|Are you timing me, Private?", "vale|...Only since Kamino, sir."],
		"cut": ["vale|Commander. I was updating the log.", "uro|He's got a log on me, sir. Ask him if he's got one on you."],
		"you": [["\"Do you have one on me?\"", ["vale|You are in the appendix, sir.", "uro|There's an appendix."], 1],
			["\"Good work, Vale.\"", ["vale|Thank you, sir. Fifteen seconds. That was a short one."], 0]],
		"again": "uro|Still being timed, sir."},
	{"id": "field", "room": "war", "say": ["chime|What's it like out there? In the field?", "tessek|Dusty.", "chime|That's it?", "tessek|Loud. Then dusty."],
		"cut": ["chime|Sir! I was asking about the field. For... map reasons.", "tessek|He asks every day, sir."],
		"you": [["\"It's mostly walking.\"", ["chime|I could walk. I'm good at walking.", "tessek|He is, sir. He walks round that table all day."], 1],
			["\"We need you in here.\"", ["chime|Yeah. I know, sir. Somebody has to draw the... do the map."], 0]],
		"again": "chime|Just more map reasons, sir."},
	{"id": "smudge", "room": "war", "say": ["finch|What's that one? Big, bright, off to the left.", "tessek|Smudge.", "finch|Smudge system. Never heard of it.", "tessek|On the window, Finch."],
		"cut": ["finch|Commander! We've found a new system, sir.", "tessek|We've found a dirty window, sir."],
		"you": [["\"Name it after me.\"", ["finch|Smudge Commander. It's official.", "tessek|I'll put it on the chart, sir. Next to the tooka."], 1],
			["\"Then clean it.\"", ["finch|Sir, yes, sir. Goodbye, little system."], 0]],
		"again": "tessek|It's still a smudge, sir."},
	{"id": "count", "room": "war", "say": ["minks|How many at mess?", "uro|All of them, sir. Marker twice.", "minks|Good.", "uro|You can stop counting, sir.", "minks|No, I can't."],
		"cut": ["minks|Sir. Just the evening count.", "uro|All here, sir. He checked it himself. Then he checked me."],
		"you": [["\"Everyone accounted for?\"", ["minks|Every one. That's a good day, sir. I'll take it."], 1],
			["\"As you were.\"", ["minks|Sir."], 0]],
		"again": "minks|Same number, sir. Best kind of number."},
	{"id": "gundark", "room": "any", "say": ["sully|Commander, did you know a gundark's got four ears?", "minks|I did, Marker.", "sully|Did you know it can only hear out of two?", "minks|...No.", "sully|Me neither. I made that one up."],
		"cut": ["sully|Sir! Did you know a gundark's got four ears?", "minks|Don't say no, sir. It only makes him stronger."],
		"you": [["\"Four? Go on.\"", ["sully|Two for hearing, two for show. Probably.", "minks|You've done it now, sir."], 1],
			["\"I did, actually.\"", ["sully|Oh. ...Did you know about the feet?"], 0]],
		"again": "sully|I've got more, sir. I've got so many more."},
	{"id": "dreams", "room": "med", "say": ["sully|You think droids dream?", "pike|Hold still.", "sully|I reckon they dream about ledges.", "pike|Breathe in. And stop talking."],
		"cut": ["sully|Oh. Hi, Commander. We were just talking about droid dreams... You, uh. Interested?", "pike|I'm sorry, sir. What did you need?"],
		"you": [["\"Do they dream, though?\"", ["sully|See, Cider? The Commander gets it.", "pike|Please don't feed him, sir."], 1],
			["\"Just checking on you both.\"", ["pike|We're fine, sir. One of us is quiet.", "sully|It's him. He's the quiet one."], 0]],
		"again": "pike|Still on the droids, sir. Send help."},
	{"id": "dreams_walk", "room": "any", "walk": true, "say": ["sully|You think droids dream?", "pike|Walk faster, Marker.", "sully|I reckon they dream about ledges.", "pike|Walk a lot faster."],
		"cut": ["sully|Commander! Quick question. Droids. Dreams. Yes or no?", "pike|You can say no, sir. I'd take it as a kindness."],
		"you": [["\"Yes.\"", ["sully|HA! I mean. Ha, sir.", "pike|He'll be like this all week now."], 1], ["\"Keep walking.\"", ["pike|Thank you, sir."], 0]],
		"again": "sully|Still working on it, sir."},
	{"id": "steps", "room": "any", "walk": true, "say": ["sully|Two hundred and six steps to the mess.", "pike|Don't.", "sully|Two hundred and nine if you go round the table.", "pike|Marker, I carry sedatives."],
		"cut": ["sully|Sir! How many steps d'you think it is to the mess?", "pike|He knows, sir. He always knows."],
		"you": [["\"Two hundred?\"", ["sully|Two hundred and SIX. That's really close, sir.", "pike|You've made his month."], 1], ["\"Carry on.\"", ["sully|Two hundred and seven, now we've stopped."], 0]],
		"again": "pike|He's started again from one, sir."},
	{"id": "hurts", "room": "med", "say": ["crowe|It only hurts when I do this.", "pike|Then don't do that.", "crowe|That's it? That's the medicine?", "pike|That's the medicine."],
		"cut": ["crowe|Sir! He won't treat me.", "pike|I've treated him twice, sir. He keeps doing it."],
		"you": [["\"Doing what?\"", ["crowe|This. Ow.", "pike|Three times."], 1], ["\"Listen to your medic.\"", ["crowe|Yes, sir. ...Ow."], 0]],
		"again": "crowe|Still hurts, sir. I checked."},
	{"id": "straw", "room": "mess", "say": ["crowe|Anyone ever seen Hunker eat?", "tessek|Once. He turned round first.", "crowe|And?", "tessek|Heard a straw."],
		"cut": ["crowe|Commander! We were just talking about, uh... Hunker. Eating.", "tessek|Did you need something, sir? Please say yes."],
		"you": [["\"What kind of straw?\"", ["tessek|Bendy, by the sound of it.", "crowe|That's worse. Why's that worse?"], 1], ["\"I'll leave you to it.\"", ["tessek|Appreciated, sir."], 0]],
		"again": "tessek|He's on to soup now, sir."},
	{"id": "chewing", "room": "mess", "say": ["finch|What's in this?", "starrs|Don't ask. Chew.", "finch|It's chewing back.", "starrs|That's how you know it's fresh."],
		"cut": ["finch|Sir! Don't have the grey one.", "starrs|They're all the grey one, sir."],
		"you": [["\"Which grey one?\"", ["finch|The one that's looking at you, sir."], 1], ["\"Eat up. That's an order.\"", ["finch|Yes, sir. Down it goes. ...It's coming back up, sir."], 0]],
		"again": "finch|It's winning, sir."},
	{"id": "gossip", "room": "lock", "say": ["finch|Is he still looking at us?", "crowe|He's always looking at us.", "rook|Your barrel's dirty, Finch.", "finch|How does he DO that?"],
		"cut": ["finch|Sir! We were just, um... cleaning. Really hard.", "rook|They were gossiping, sir. What do you need?"],
		"you": [["\"Gossiping about what?\"", ["finch|Nothing!", "rook|Me."], 1], ["\"Nothing. As you were.\"", ["rook|You heard him. Barrels."], 0]],
		"again": "rook|Still gossiping, sir."},
	{"id": "hair", "room": "lock", "say": ["finch|Regs say short hair, sir.", "looker|Mine is short.", "finch|It's got a shine on it.", "looker|That's leadership, Finch."],
		"cut": ["looker|Commander. We were discussing... uniform standards.", "finch|His hair, sir. We were discussing his hair."],
		"you": [["\"What do you put in it?\"", ["looker|Discipline, sir.", "finch|It's bacta gel. I've seen the jar."], 1], ["\"Looks sharp, Lieutenant.\"", ["looker|Thank you, sir. FINCH. Write that down."], 1]],
		"again": "looker|Still sharp, sir. Thank you for asking."},
	{"id": "kama", "room": "any", "say": ["looker|Is my kama straight?", "crowe|It's a skirt, sir. It hangs.", "looker|It is a KAMA, Crowe.", "crowe|It's a nice one, sir."],
		"cut": ["looker|Sir. Tell him what this is called.", "crowe|Careful, sir. He's sensitive about his skirt."],
		"you": [["\"It's a nice skirt.\"", ["looker|...Thank you, sir.", "crowe|See? You just had to own it."], 1], ["\"It's a kama, Crowe.\"", ["looker|HA.", "crowe|Yes, sir. A lovely flowing kama, sir."], 0]],
		"again": "looker|KAMA, sir. Before you start."},
	{"id": "debt", "room": "bunk", "say": ["starrs|Pay up, Finch.", "finch|I'll pay you after the war.", "starrs|We don't even get paid.", "finch|Then you see my problem."],
		"cut": ["finch|Commander! It's a, uh... charity game. For me.", "starrs|He owes me forty credits, sir. Nobody's ever seen a credit."],
		"you": [["\"Deal me in.\"", ["starrs|Forty-credit buy-in, sir. Imaginary's fine.", "finch|Sir, I'd like to borrow some imaginary credits."], 1], ["\"Carry on.\"", ["starrs|Sir. Finch, sit. Your deal."], 0]],
		"again": "starrs|He owes me sixty now, sir."},
	{"id": "tidy", "room": "bunk", "say": ["uro|Whose boots are these?", "crowe|Mine, sir.", "uro|Why are they on the ceiling?", "crowe|...They dry faster, sir."],
		"cut": ["crowe|Sir! Mind the, uh... mind your head.", "uro|Don't look up, Commander. I'm dealing with it."],
		"you": [["*Look up.", ["crowe|It's warm air, sir. It rises. It's science.", "uro|It's a boot, Crowe."], 1], ["\"I saw nothing.\"", ["uro|Good. Crowe. Ladder."], 0]],
		"again": "uro|There's a third boot, sir. Nobody can explain it."},
	{"id": "tallies", "room": "lock", "say": ["looker|You've missed a bit there, Lieutenant.", "rook|That's a tally.", "looker|It's very... thorough.", "rook|Ran out of helmet."],
		"cut": ["looker|Commander. I was admiring the paintwork.", "rook|He was dusting me, sir."],
		"you": [["\"How many is that?\"", ["rook|I stopped counting. Then I started again. It's better counted."], 1], ["\"As you were.\"", ["rook|Sir."], 0]],
		"again": "rook|He's still dusting, sir."},
	{"id": "cards", "room": "bunk", "say": ["starrs|That's four hands in a row, Plasma.", "plasma|Luck, Corporal.", "torque|Luck's got a card up its sleeve.", "plasma|That's a bandage."],
		"cut": ["torque|Commander! We were just... counting the cards. For the inventory.", "plasma|All present, sir. Mostly."],
		"you": [["\"Deal me in.\"", ["starrs|Sit where I can see your hands, sir.", "plasma|He means me, sir. I think he means me."], 1], ["\"Carry on.\"", ["torque|Yes, sir. Inventory's nearly done, sir."], 0]],
		"again": "torque|Still counting, sir."},
	# Below decks and up in the cockpit (v0.66).
	{"id": "noise", "room": "reactor", "say": ["starrs|Should it be making that noise?", "plasma|That's the good noise.", "starrs|What's the bad noise?", "plasma|You won't have time to ask."],
		"cut": ["plasma|Everything's fine, sir.", "starrs|He didn't ask yet, Plasma."],
		"you": [["\"What's that noise?\"", ["plasma|The good one, sir. I've got a list.", "starrs|The list has one thing on it."], 1], ["\"Keep it that way.\"", ["plasma|That's the whole plan, sir."], 0]],
		"again": "plasma|Still the good noise, sir."},
	{"id": "hot_bits", "room": "reactor", "say": ["torque|You know how this thing works?", "plasma|I know which bits are hot.", "torque|That's it?", "plasma|I found out one bit at a time."],
		"cut": ["plasma|Sir! Good timing. Any engineers on the next shuttle?", "torque|He's asking for all of us, sir."],
		"you": [["\"I'll ask Kamino.\"", ["plasma|Thank you, sir. Tell them it's a warm posting.", "torque|Parts of it."], 1], ["\"You're doing fine, Plasma.\"", ["plasma|That's what worries me, sir."], 1]],
		"again": "plasma|Found another hot bit, sir."},
	{"id": "scratch", "room": "hangar", "say": ["looker|There's a scratch on her.", "torque|That's a blaster hole, Lieutenant.", "looker|Can you buff it out?", "torque|It goes all the way through, sir."],
		"cut": ["looker|Commander. Bell says there's a hole in our gunship.", "torque|Eleven, sir. I said eleven."],
		"you": [["\"Eleven?\"", ["torque|Twelve if you count the door, sir. The door's meant to be there.", "looker|...Is it?"], 1], ["\"Will she fly?\"", ["torque|She always flies, sir. She just whistles now."], 0]],
		"again": "looker|We're discussing the paintwork, sir."},
	{"id": "heights", "room": "hangar", "say": ["finch|You ever look down when the doors open?", "crowe|Once.", "finch|And?", "crowe|There was a lot of it."],
		"cut": ["finch|Sir! When the gunship's doors open. Do you look down?", "crowe|Don't tell him, sir. He's only just stopped asking me."],
		"you": [["\"Never look down.\"", ["crowe|See? That's officer's advice, that.", "finch|So what do you look AT?"], 1], ["\"There's nothing to it.\"", ["finch|That's my problem with it, sir. There's nothing UNDER it."], 0]],
		"again": "finch|Not looking, sir."},
	{"id": "twice", "room": "hangar", "say": ["torque|That's twice today, Captain.", "uro|It's a big hangar.", "torque|It's one room, sir.", "uro|It's a big room."],
		"cut": ["uro|Commander. Just checking the hangar.", "torque|He's checking I'm still in it, sir."],
		"you": [["\"And is he?\"", ["uro|He is, sir.", "torque|Where would I go, sir? It's space."], 1], ["\"Carry on, Captain.\"", ["uro|Sir."], 0]],
		"again": "torque|Third time, sir. Still in it."},
	{"id": "buttons", "room": "cockpit", "say": ["finch|What does this one do?", "hunker|Nothing, if you don't press it.", "finch|And if I press it?", "hunker|Then we all find out together."],
		"cut": ["hunker|Commander! Tell him he's not allowed to touch anything!", "finch|I haven't touched anything, sir. ...Since you came in."],
		"you": [["\"Let him press one.\"", ["hunker|ONE. The small one.", "finch|It's a cup holder! ...I love it up here."], 1], ["\"Hands in your pockets, Finch.\"", ["finch|We don't have pockets, sir.", "hunker|He's right, you know. Who do we see about that?"], 0]],
		"again": "finch|Not touching, sir."},
	{"id": "loud", "room": "cockpit", "say": ["tessek|Quiet up here.", "hunker|Space is always quiet.", "tessek|Not the way you fly through it.", "hunker|...I'm taking that as a compliment."],
		"cut": ["hunker|Sir! Soi was just saying how much he loves my flying!", "tessek|I was saying it's loud, sir."],
		"you": [["\"It is loud.\"", ["hunker|It's ENGINES, sir! They come with noise!", "tessek|I meant the singing."], 1], ["\"He gets us there.\"", ["tessek|He does, sir. I'll give him that.", "hunker|Write that down, somebody!"], 1]],
		"again": "tessek|Still loud, sir."},
	{"id": "wicks_seat", "room": "cockpit", "say": ["minks|You never filled that seat.", "hunker|It's not empty, sir. It's Wick's.", "minks|Take your time.", "hunker|...I still tell it jokes. It doesn't laugh either."],
		"cut": ["hunker|Commander. Just... keeping the seat warm.", "minks|It can wait, sir. What do you need?"],
		"you": [["\"Tell me about him.\"", ["hunker|Best hands I ever flew with. He'd sit there, not laughing, and we'd both be home for dinner.", "minks|He laughed, Hunker. He went outside to do it.", "hunker|...Did he?"], 2], ["\"As you were.\"", ["minks|Sir."], 0]],
		"again": "minks|Give him a minute, sir."},
	# After a death: nobody jokes.
	{"id": "bunk_made", "room": "bunk", "when": "mourn", "say": ["looker|His bunk's still made.", "uro|Leave it made.", "looker|How long?", "uro|Until somebody needs it."],
		"cut": ["looker|Sir. We were just... It's his bunk.", "uro|It can wait, sir. What do you need?"],
		"you": [["\"Leave it made.\"", ["uro|Yes, sir.", "looker|...Thank you, sir."], 2], ["\"Nothing. Take your time.\"", ["uro|Sir."], 1]],
		"again": "uro|Still made, sir."},
	{"id": "tray", "room": "mess", "when": "mourn", "say": ["starrs|I set out his tray.", "crowe|I saw.", "starrs|Didn't know what else to do with it.", "crowe|Leave it there. I'll sit next to it."],
		"cut": ["starrs|Sir. It's just a tray, sir.", "crowe|It's his tray."],
		"you": [["*Sit down with them a while.", ["starrs|...Thanks, sir.", "crowe|He'd have pinched your bread by now, sir."], 2], ["\"Leave it there.\"", ["starrs|Yes, sir."], 1]],
		"again": "crowe|Still here, sir. All of us."},
	{"id": "could_do", "room": "med", "when": "mourn", "say": ["sully|You did what you could.", "pike|I know.", "sully|Do you?", "pike|Ask me tomorrow."],
		"cut": ["pike|Commander. Are you hurt?", "sully|He's all right, sir. I've got him."],
		"you": [["\"Marker's right, Cider.\"", ["pike|...Sir. Thank you, sir.", "sully|I'm never right. He must be."], 2], ["\"I'll come back later.\"", ["sully|I'll stay with him, sir."], 0]],
		"again": "sully|Still with him, sir."},
]

## When they start again after you've gone: whoever was talking says one.
const ANYWAY := ["Anyway...", "So. Anyway.", "Where were we?", "...As I was saying."]

## In the middle of a chat, one of them has seen you: a word, and on they go.
const NOD := ["Commander.", "Sir.", "Evening, sir."]

## As you walk by: what he says to a commander he hardly knows, to one he's
## used to, and to one he'd follow anywhere.
const GREET := {
	"minks": [["Commander.", "Sir."], ["Sir. Good to see you up.", "Commander. All heads counted."], ["There he is.", "Sir. You're looking better every day."]],
	"rook": [["Sir."], ["Sir.", "Commander."], ["Sir. Watching your back.", "Commander. Any droids? ...Pity."]],
	"hunker": [["Sir!", "Mind the levers, sir."], ["There's my favourite passenger!", "Commander! Touch nothing."], ["There's my favourite passenger!", "Sir! I saved you the good seat."]],
	"tessek": [["Sir."], ["Commander.", "Clear skies, sir."], ["Commander. Saw you coming.", "Eyes up, sir. You're doing fine."]],
	"vale": [["Commander."], ["Commander. You are four minutes early.", "Good day, sir. It is on schedule."], ["Commander. You are exactly on time.", "Sir. I have left your entry blank. It seemed polite."]],
	"chime": [["Oh! Sir!"], ["Oh! Commander! Hi! Sir.", "Sir! Nothing on the map. Definitely nothing."], ["Commander! Hi! It's a tooka. I'm not hiding it any more.", "Hey, sir! ...Sir. Hello, sir."]],
	"pike": [["Sir. How's the arm?"], ["Let the man walk, Marker.", "Drink some water, sir."], ["Sir. You slept. I can tell.", "Looking good, sir. Medically."]],
	"sully": [["Sir!"], ["Commander! Did you know...", "Sir! Got a minute? No? Fine."], ["Commander! Best part of my day, this.", "Sir! I've got a new one for you. Later."]],
	"torque": [["Sir."], ["Sir! Good to see you.", "Don't lean on that, sir."], ["Sir! Good to see you.", "There he is. Nothing's on fire, sir. Checked."]],
	"uro": [["Commander."], ["Commander. All quiet.", "Sir. Company's in order."], ["Commander. All quiet. Go and sit down.", "Sir. They're good lads. Don't tell them."]],
	"crowe": [["Sir."], ["Sir. Lovely day in here.", "Commander."], ["Sir. If anyone asks, I'm busy.", "Commander! Didn't see me sit down."]],
	"finch": [["Morning, sir!"], ["Morning, Commander! Is it morning?", "Sir! Spotted you."], ["Commander! Knew it was you. It's the boots.", "Morning, sir! Or night! Good one of those!"]],
	"looker": [["Commander."], ["Sir. You do look taller today.", "Commander. Sharp as ever."], ["Sir. We match today. I'm honoured.", "Commander. Who does your armour?"]],
	"starrs": [["Sir."], ["Sir. Comms are clear.", "Commander. You play cards?"], ["Sir. I'll deal you in next time.", "Commander. Finch still owes me."]],
	"plasma": [["Sir."], ["Sir. Still humming.", "Commander. All green. I think."], ["Sir! Got an engineer on you? No? Fine.", "Commander. I named one of the gauges after you."]],
	"halves": [["Sir."], ["Sir. Reporting for... walking about.", "Commander."], ["Sir. Good to be aboard. Still.", "Commander! Half awake, sir."]],
	"dumpling": [["Mmf. Sir."], ["Mmf. Sir.", "Sir. You going to eat that?"], ["Mmf! Commander!", "Sir. Saved you half. ...A third."]],
}
const GREET_HURT := ["Ngh. Sir.", "Still standing, sir. Mostly.", "Only hurts when I salute, sir."]
const GREET_SAD := ["Sir.", "...Commander.", "...Sir."]
