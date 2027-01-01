class_name MiasmaLines
extends RefCounted
## The words of the 83rd's six (Cast.MIASMA) while they're aboard. MenLines picks
## from these instead of the lines any trooper has. What they say to each other
## and to the crew is in MiasmaChats, in a fight in KillLines, in the gunship in
## GoLines.
##
##   hello         a word as you pass; hello_hurt in bed, hello_sad after a death
##   talk          a few boxes if you have a casual chat with him (Casual)
##   ask           what you may ask him: [question, his boxes, gate]
##   hurt          instead of talk while he's in the medbay
##   won, lost     with talk, if he was in the last fight ({place} = where)
##   sad           instead of talk while the ship has somebody to miss
##   meal          as you sit down next to him in the mess
##
## A line that needs something to have happened is {"after": gate, "say": it}
## (SoFar; "lift" = they've met you in the crystal fields). A line that names
## another of the six is held back by itself while he isn't aboard; one that says
## "the Lieutenant" or "your Sergeant" as if he were here needs "aboard:creed".
##
## NOT here: how they came aboard, for how long, what for, and their ship.

const MEN := {
	## the Lieutenant. Calm, quiet, stubborn. One rule: nobody goes in alone. Lost
	## half of Miasma to a gas attack he was ordered to walk into, so he questions
	## every order, including yours. The forty strokes on his chest are those men.
	"creed": {
		"hello": [
			"On your own, sir?", "You're early, sir. Good.", "Don't let me keep you, sir. Where are you going?",
			"If it's Litmus you want, sir, give it ten minutes.", "Commander. I had a question. It'll keep.", "Sir. Is this a walk, or an order?",
			"After you, sir. I go last.", "Air's better down this end, sir.",
		],
		"hello_hurt": [
			"They've given me a man to walk with, sir. My own rule.", "I'm all right, sir. Are you?", "Told to sit down, sir. I've asked how long for.",
		],
		"hello_sad": [
			"Stay with somebody today, sir.", "I'm sorry, Commander.",
		],
		"talk": [
			["Lieutenant Rook asked how many droids that was, sir. On my chest plate.", "I told him it wasn't droids.", "He's stood next to me at breakfast ever since. We've not said a word."],
			["When a street's clear, sir, we go down it and open the windows. Two men to a house.", "They've always shut them. First thing anybody does.", "It isn't in the orders."],
			["Sergeant Hunker wants a go of our gunship, sir. Upside down, he says. Only the once.", "I said, \"This sounds good.\"", "He thinks that was a yes."],
			["My first week as a lieutenant, I told Acrid we'd go in on the left. He said, \"No we won't.\"", "We went in on the right.", "I had him moved to my section that night."],
			["I was told to cross a field once. I said, in an hour. They sent a colonel to shout at me.", "He was still shouting when the wind came round. We watched what it did to the grass.", "He said, \"How long would you like, Lieutenant?\""],
			["Commander Minks asked me to move my men down a deck, sir. I asked what was wrong with the one they're on.", "He said nothing was. I asked who'd looked.", "He's been up there with a lamp since breakfast."],
			{"after": "alive:uro", "say": ["Captain Uro inspected my lot by mistake this morning, sir. Boots and all.", "He got as far as Moth."]},
			["Litmus asked to leave a jar under my bunk overnight, sir.", "I said, is it dangerous? He said, \"To who?\"", "I slept in the corridor."],
			["When my plate chips, sir, Flamsley does the grey again. He paints round every stroke.", "I told him to go straight over them. I know where they go.", "He said he'd got all evening."],
			["Moth swapped me a spare filter for two ration bars this morning, sir. Good filter.", "It had my name on it.", "He'd cleaned it, mind."],
			["Lance Corporal Cider's listened to everybody's chest. He's left me out.", "I asked him why.", "He said, \"That's why, sir.\""],
			{"after": "alive:halves alive:dumpling", "say": ["I don't often see Halves without Dumpling. I wanted to know who taught them that.", "Halves said, \"Nobody, sir. He's got the food.\""]},
			{"after": "lift", "say": ["Commander Minks showed me his book, sir. The line for the man I carried out to you.", "He asked if I'd anything to add.", "I said he was no weight. He wrote it down."]},
			{"after": "lift", "say": ["I told you to get them home. Out there, by your ship. That wasn't my order to give.", "You didn't ask me one question. You just went and did it.", "I'd have liked one."]},
			["I asked for a map of this ship, sir. Vale gave me two. They don't agree.", "I've got two men walking each one."],
			["Somebody knocked last night and asked if I was asleep, sir. I said, who wants to know?", "He said never mind. I was up till four."],
			["They tell me the stores are out of bounds after lights out, sir. I asked what's in there after lights out.", "Nobody knew. I've been given permission to look."],
			["Captain Uro wants a signature for every blanket, sir. I asked him what happens if one goes missing.", "He'd never thought about it. We were there an hour."],
			["I don't play cards, sir. I sat down once and asked about the rules.", "They'd all gone to bed by the time I'd finished."],
			["A general told me once that there's no such thing as a stupid question, sir. That was about nine.", "He'd taken it back by noon."],
			["I send mine to the washroom in twos, sir. They used to grumble.", "Now they book."],
			["I got a one-word order once, sir. \"Proceed.\" I sent back, \"Where?\" It went on like that all morning.", "They'd had the wrong man. They only wanted somebody to move a speeder."],
			["I've read the sign by the airlock, sir. \"Do not open.\" It doesn't say why.", "I've had a word with Captain Uro. It says why now."],
		],
		"ask": [
			["\"What happened to Miasma?\"", ["We were sent up a valley, sir. The order said the air was clear. I asked who'd checked.", "They told me to get on with it.", "Eighty of us went up. Forty came down.", "I'd only asked the once."]],
			["\"Who are the strokes for?\"", ["Rudge. Pell. Both the Harks. Cobb.", "That's the first five, sir. Top left.", "How long have you got?"]],
			["\"What's the grease pencil for?\"", ["Names, sir. A man goes in, I write him on my arm. He comes out, I rub him off.", "You do it with your thumb. Look at it.", "There's an old pair of arm plates in my locker. They've still got writing on."]],
			["\"Would you follow my orders?\"", ["What are they, sir?", "I've read some of yours. You put in how they get out again. Not everybody does.", "I'd still ask. Twice, probably. It's normally five."]],
			["\"Can I borrow one of your men?\"", ["No, sir.", "You can borrow two."]],
			["\"What's it like, in the gas?\"", ["Quiet. You hear yourself breathing. Then you listen for the other man.", "You can't see your feet, so you hold on to his strap. That's most of the job, sir. Straps.", "Litmus says hello to the gas."]],
			["\"What do you do with an evening off?\"", ["I read old orders, sir. Other people's.", "There's one that tells three hundred men to hold the north wall. There wasn't a wall.", "They built one."]],
		],
		"hurt": [
			["Somebody had me by the strap before I knew I was down, sir. I never saw who.", "I've been round them all. They each say it was one of the others."],
			["Cider told me how many days it'd be, sir. I asked where he got the number.", "He's added one."],
			["They tell me I kept asking who was still in. Flat on my back.", "I don't remember if anybody said.", "Did they all get out?"],
		],
		"won": [
			["We got to {place} early, sir. Six minutes.", "I'd forgotten what you do with six minutes."],
			["That went how you said it would, sir. All of it.", "I've been back over the plan to see what was wrong with it.", "I'll let you know."],
			["I took one of mine back for a last look before we lifted, sir. I always do.", "There was nobody there."],
		],
		"lost": [
			["Have you written up that last fight yet, sir?", "Put my name on it. Next to yours will do."],
			["I saw what they were up to out there, sir. About a minute after they'd done it.", "I'm working on the minute."],
		],
		"sad": [
			["There's a man sitting by his bunk, sir. He's been there a while.", "I've sent another one to sit with him."],
			["Check the spelling, sir, when his form comes back.", "I had one with a letter missing once. It took a month to get it put right."],
		],
		"meal": ["I ate mine ten minutes ago, sir. Nothing yet.", "Sit down, sir. I don't start till there's two of us."],
	},
	## the ARC. Superstitious and cocky. Walked out of three gas leaks that should
	## have killed him, swears it's the green triangle. Taps your crew's helmets for
	## luck, like it or not. Thinks everything will work out.
	"hex": {
		"hello": [
			"Commander! Hold still. ...There.", "Seals checked, sir. Triangle checked.", "Left foot first through that door, sir. Good man.",
			"There's a low light by your lift, sir. It does half my job for me.", "Nothing's fallen on me all day, sir!", "Three sneezes, sir. We're going to be fine.",
			"Don't say it's quiet, sir. You were about to.", "Ask me how I am, sir. ...Never better.",
		],
		"hello_hurt": [
			"Straight in and straight out, sir. Tidy.", "Ow. Evening, sir. It's a lucky limp.",
		],
		"hello_sad": [
			"Mind how you go, sir.", "Keep your helmet on today, sir.",
		],
		"talk": [
			["First gas leak, sir, I'd bent down to do my boot up. It went clean over my head.", "I've kept the boot. The other one's just a boot."],
			["Second leak, I slept through it. I'd nodded off in an empty tank with the lid down.", "I come out and they're all stood there in their hoods, heads down. So I put mine down.", "After a bit I asked who it was for."],
			["Third leak came down the corridor at me. Got as far as the triangle and went back.", "They'll tell you somebody switched a fan on. I've never seen this fan."],
			["Your Private Vale's put my triangle on the kit list, sir. One, green.", "He wouldn't write \"lucky\". He wrote \"in working order\"."],
			["I knocked on your cook's head this morning. For luck.", "He said, \"Come in.\""],
			["I went to do your Lieutenant Rook's helmet. He just looked at the hand.", "So I did the locker he was leaning on. It'll get through to him."],
			["I've offered Lieutenant Rook a race, sir. Up the lift shaft. Ropes only.", "He said, \"I've seen you climb.\"", "He's nervous."],
			["I can open any door on this ship with two bits of wire, sir. I've done them all. Eleven seconds.", "The armoury took a bit longer. Lieutenant Rook was behind it."],
			["There's a pipe drips right by my bunk, sir. It's missed me every night so far.", "I've started moving about a bit. To make it fair."],
			["Acrid says there's no such thing as luck. He tells me before every door.", "Every single door. Same words."],
			["Moth always wants the seat next to mine in the gunship, sir. I thought it was the luck.", "He says I'm warm."],
			["It used to take me the whole way down to do every helmet in the gunship.", "Now I'm done before the doors shut. There's a lot of seats."],
			["When the alarm goes you walk out, sir. You try getting twelve men to walk.", "So I go in front and I sing. On the open channel. I'm terrible.", "They're right behind me the whole way, telling me to stop."],
			["I put a new filter in before every drop, sir. Even if the old one's only done a day.", "It's not right, leaving it all to the triangle."],
			{"after": "lift aboard:creed", "say": ["I put you in my report, sir. The crystal fields. \"Knocked on his head, once.\"", "The Lieutenant's crossed out \"once\". He's put \"so far\"."]},
			["I got my right boot on first this morning, sir. So I took it off, went back to bed and got up again.", "Lovely morning, second time round."],
			["I spilled the salt last night, so I threw a bit over my shoulder. It got Lieutenant Rook.", "He never moved, sir. He's ever so lucky, that man. He won't be told."],
			["There was a credit on the floor, sir, right way up. You leave those. Somebody's going to need it.", "Moth's had it."],
			["Third bunk from the door, bottom one. That's the lucky one, sir. There was a man in it.", "I explained it to him. He went and got his blanket."],
			["You never count them getting into the gunship, sir. You count them getting out.", "Your Commander does both. I've got to follow him round knocking on things."],
			["I've never lost a toss, sir. Go on. Call it.", "*He flips a credit, looks at it, and puts it straight back in his pocket.", "Best of three."],
			["A mirror went in the washroom, sir. I was only stood near it.", "I've got all the bits, though. It isn't broken if you've got all the bits."],
		],
		"ask": [
			["\"Why do you knock on helmets?\"", ["Luck, sir. Top of the head, nice and loud. Everybody gets one.", "You get an ear for it. If the seal's on right it goes tock. I had a bloke once who went tonk.", "I said that's a shocking bad sign, that is. You'd better take it off and start again.", "He did, too. Very superstitious, that one."]],
			["\"Why a triangle?\"", ["It was going to be an arrow, sir. \"This end down.\" I'd had my filter in upside down.", "Flamsley had only done the point when the alarm went. That was the first leak.", "I came out, and he's stood there with the brush. I said, don't you touch that."]],
			["\"Did those leaks really happen?\"", ["All three, sir. I tell them a bit better than they were.", "I wasn't on my own in the second one.", "The others know that. They let me tell it with just me in it."]],
			["\"How did an ARC end up in the 83rd?\"", ["I was lent, sir. Two weeks, to show them a few things with ropes.", "First time in a hood, all I can hear is twelve men breathing. Nobody's saying a word.", "So I said it was a lovely day for it. One of them laughed so hard his visor fogged up.", "I've still got the slip, sir. It says two weeks."]],
			["\"What's Creed like to serve under?\"", ["He tells everybody the truth, sir. What's in there and how bad it is. All of it.", "Then I tell them we'll be fine.", "We tried it the other way round once."]],
			["\"Are your feelings ever wrong?\"", ["Never, sir. I had a bad one about a staircase once. I made everybody go down on a rope.", "Nine floors. Acrid made me stand and watch him jump on every step after. Not a creak.", "But nobody fell down it, sir. Did they?"]],
			["\"Do you think I'm lucky?\"", ["The clankers had you, and you got out. Then the Bastion. Then that gas on Christophsis.", "That's three, sir. That's the same as me.", "We shouldn't really stand this close together. It's a waste."], "lost lift"],
		],
		"hurt": [
			["They've all been in, sir. Every one of them gave my helmet a knock, for luck.", "I've got a terrible headache. Not a word to them."],
			["An inch to the left and that was me finished, sir. Your medic showed me with his fingers.", "A whole INCH."],
			["It got me right down here, sir. The triangle's all the way up there.", "You can't blame it for that."],
		],
		"won": [
			["First thing I did after {place}, sir, I looked at the triangle. Still there.", "The rest of the helmet's a write-off."],
			["I told them we'd be fine, sir. Didn't I tell them?", "I tell them every time. I'm on a very good run."],
			["There was one bolt went right between me and the next man, sir. We both felt it.", "He won't stand next to me now. I said, it missed you, didn't it?"],
		],
		"lost": [
			["I had a good feeling about that one, sir.", "...Everyone's been very nice about it."],
			["I knocked on everybody, sir. Left boot first, the lot.", "Somebody must have said it was going well."],
		],
		"sad": [
			["I'd done his helmet, sir.", "...I'd done it twice."],
			["I did every helmet on the ship this morning, sir.", "Nobody moaned."],
		],
		"meal": ["You've got the lucky bowl, sir. I had it yesterday.", "Sit on my left, sir. Nothing's ever happened to anybody on my left."],
	},
	## the curious one. Tests everything, collects samples in jars, talks about
	## deadly toxins like pets, far too excited when something bubbles.
	"litmus": {
		"hello": [
			"Was that a sneeze, sir? It was nearly a sneeze.", "Say hello, Doris. I mean, hello, sir.", "Commander! It did a bubble.",
			"Mind the jar, sir. No, the other jar.", "Oh, what's that on your boot? Don't wipe it!", "It wasn't this colour at breakfast, sir. Look!",
			"You look healthy, sir. Can't be helped.", "It's shut, sir. ...NOW it's shut.", "You're not allergic to anything, are you, sir?",
			"Evening, sir. Smell anything? No? Good.",
		],
		"hello_hurt": [
			"Ow. It's very interesting, sir. Ow.", "Cider won't let me keep the bandage, sir.", "I can walk, sir. It makes a noise, though. Listen!",
		],
		"hello_sad": [
			"Hello, sir. ...Just hello.", "Nothing to show you today, sir.",
		],
		"talk": [
			["Acrid's first in, sir, and I'm right behind him with a strip. To see if the air's good.", "He's asked me to just say \"safe\" or \"not safe\".", "I'm not to say \"Ooh\"."],
			["Hex taps all my jars before we go in. Once each, for luck.", "The brown one fizzes when it hears him coming.", "It's never once done that for me."],
			["The jar at the back sulks, sir. If you move him he goes flat for a day.", "So he lives next to the yellow one. They don't touch. He just likes to know it's there."],
			{"after": "aboard:creed", "say": ["When I say the air's good, sir, the Lieutenant's mask comes off first. Then everybody else's.", "He never asks to see the strip.", "So I always do three."]},
			["We used to carry a bird. If it's off its perch, you get out. That's the drill.", "Ours just liked the floor.", "Nine times in one night. The Lieutenant carried it out every time."],
			["I put one of my strips in the stew, sir. Red's bad, blue's good.", "Then I couldn't find it. I went all through the pot.", "Stew says it has been served. He says there were no complaints."],
			["We were in a cellar once and the roof was coming in. Everybody was shouting at me to get out.", "But there was a drip, sir, and it was going UP.", "Acrid carried me. I'd only got half of it drawn."],
			{"after": "alive:crowe", "say": ["Have you looked inside Private Crowe's left boot, sir? Something's growing in it. It's got a STALK.", "I asked him not to clean it till I'm done.", "He said he'd force himself."]},
			{"after": "alive:torque", "say": ["There's a puddle in your hangar, sir. Four colours. It's different at the edges.", "Private Bell came to mop it up. I said, just look at it first.", "He went off for a bucket. He came back with two stools."]},
			{"after": "alive:finch", "say": ["Corporal Finch came to see the jars. He put his nose right on the glass.", "Nobody does that. They all like to look from the door. I don't know why.", "I've left the nose mark on."]},
			{"after": "alive:uro !hurt", "say": ["That's your whole crew swabbed, sir. Every one of them's in perfect health.", "Captain Uro had a sniffle. It'd gone by the time I got the lid off.", "...I'm very happy for him."]},
			["People don't like the green ones. But green's polite. You can see it coming.", "The bad ones have no colour and no smell. And the table's still laid for dinner."],
			["We did a village where everyone had a headache. It was the well. Gorgeous stuff. Violet.", "They still write to me. It's all about their children.", "Nobody ever mentions the well."],
			{"after": "lift", "say": ["That dust I scraped off you, sir. In the crystal fields. I was so pleased with it.", "Then the Lieutenant came across with your man, and I'd still got the lid in my hand.", "...I'm sorry, sir."]},
			{"after": "lift", "say": ["That old lady with the sore throat, sir. On the top floor. She's much better!", "She gave me a jar of pickles. I put it on the shelf with the rest.", "Then Hex fancied a pickle."]},
			["I licked the wall by the air pump, sir. It's fine! It's only metal.", "I'd keep off the one by the stores."],
			["Your shower drain's got a skin on it, sir. I've asked everybody to wash a bit less, just till it's settled in.", "Captain Uro took it very hard."],
			["I've got a new one, sir! He came off the bottom of Private Halves's mug. He's got little legs!", "...I think they're legs."],
			["One of the jars went off in the night, sir. Only a pop. The whole corridor was out in forty seconds, in their socks.", "I was so proud of him."],
			["There are two kinds of rust, sir. Most people only ever get to see the one."],
			["I've been feeding the fuzzy one on ration bars. He likes the green, and he likes the brown.", "He won't go near the grey one, sir. None of them will. I've started to wonder about the grey one."],
			["Private Vale wanted to know what's in the jars, for his list. So I told him. He put his pen down, sir.", "He's written \"misc\"."],
			["I sneezed near the blue one this morning, sir, and it went pink! I've been trying to do it again all day.", "I've had pepper. I've looked at the lamp. Hex has been tickling me."],
		],
		"ask": [
			["\"Why's it called Doris?\"", ["It isn't, sir. I'm not to name them. The label said DO NOT RISK IT, and I got caf on it.", "When it dried you could only read DO, and RIS.", "So nobody named it, sir. It's just what was left.", "...Maureen was me."]],
			["\"Why can't they have names?\"", ["Bernard, sir. He went off. I should've thrown him out that night, and I gave him one more day.", "He went through his lid, and then through Acrid's bunk. Acrid was at breakfast.", "The Lieutenant had a look at the hole. He said he had enough names already."]],
			["\"How did you get into gas?\"", ["It was the gas drill, sir. On Kamino. You smell something, your mask goes on, you walk out.", "Everybody walked out. I went to see where it was coming from.", "The trainer had to come in and get me. He was furious. Then he said, \"What colour was it?\"", "Yellow, going brown at the edges. I was in the 83rd by supper."]],
			["\"What's in the one with no label?\"", ["That's from the day we lost the others, sir.", "I filled it on the way out. I don't remember doing it.", "I don't talk to that one."]],
			["\"Do you have to swab everybody?\"", ["I don't HAVE to, sir. I get to!", "I used to ask people how they were. They all say \"fine\". What am I meant to do with \"fine\"?", "Say aah."]],
			["\"Am I interesting?\"", ["I've got a list, sir. You're fourth.", "The Separatists had you for a month, and you still ask people how they slept.", "I'd love to know how that works.", "Third's a damp patch."]],
			["\"What do the others make of the jars?\"", ["Oh, they're very fond of them, sir.", "The Lieutenant asks after them every night. \"Are they shut, Litmus?\"", "And Acrid's got six spare lids in his pouch."], "aboard:creed"],
		],
		"hurt": [
			["They got it out of me, sir. I asked to keep it.", "It's in here. It doesn't do anything. I'd hoped for more."],
			["Have you ever watched a bruise properly, sir? It was blue. Then it was green.", "I stayed up all night for the yellow."],
			["Cider says I'm the first one who's asked to watch the stitches go in, sir.", "I asked if he could do one again, slower."],
		],
		"won": [
			["I brought some dust back from {place}, sir. It was grey when I put it in.", "It's a different grey now. Look!"],
			["Everybody was cheering at the end. Did you see the smoke, though?", "It went purple. Just for a second. I looked round and nobody'd noticed.", "You saw it. Didn't you, sir?"],
			["They're all saying how many they got, sir. I got four.", "Two powders and a slime. The other one's still in my glove."],
		],
		"lost": [
			["I dropped a jar when we pulled out, sir. It was only dirt.", "I did turn round for it. I got shouted at."],
			["I've washed all the empties, sir. Since we got back.", "They weren't dirty."],
		],
		"sad": [
			["I've put socks round the jars today, sir.", "They clink when I walk. It didn't seem right."],
			["He let me swab him, sir. He wanted to know what all the colours meant.", "I've still got it. I don't know what you do with one of those."],
		],
		"meal": ["Don't stir it, sir. Watch the middle. There! It did it again.", "Can I have your last spoonful, sir? Not to eat.", "It's a different colour at your end, sir."],
	},
	## not the youngest, with the sharpest tongue. Complains about how scared these
	## people are, and is always the point man, first through the door, sure of his
	## skills. Brutally honest, but not in a mean way. He never fibs, not even to
	## be kind.
	"acrid": {
		"hello": [
			"You can breathe, Commander. It's only me.", "Keep out of the doorways, sir.", "I heard you coming, sir. So would they.",
			"Any doors want opening, sir?", "I made a list of what's wrong here, sir. It's short.", "You were right yesterday, sir. I've told people.",
			"I said good morning to one of yours, sir. He jumped.", "Somebody just saluted me with a spoon, sir.", {"after": "lift", "say": "You look rough, sir. Less than you did."},
		],
		"hello_hurt": [
			"It hurts, sir. Before you ask.", "Slower than usual, sir. Go round me.", "Sir. I can stand. Don't ask for more.",
		],
		"hello_sad": [
			"Not today, sir.", "I've nothing to say, sir.",
		],
		"talk": [
			["They hear the word gas and they're off, sir. Boots, bowls, all of it left where it was.", "Last town, I crawled in to find the leak. It was a pair of socks.", "I stood in the street and held them up. Nobody came back till dark."],
			["There's a private aboard who holds his breath when I go past, sir.", "He can't do the whole corridor. He goes a funny colour.", "I've started walking faster."],
			["I sat on a bench in your mess, sir. When I got up, they wiped it.", "I wash more than any of them. I told them so.", "They wiped it again."],
			["When the air's clear we go round and tell people, sir. They never believe us. Not once.", "So I've got to take my helmet off and stand in the street like an idiot.", "I've had caf brought out to me. I've had a pan thrown at me as well."],
			["I went to draw new filters once. The quartermaster passed them to me with tongs.", "New ones. Nobody had breathed through them yet."],
			["Hex asked me what I thought of his singing, sir. I said it's the worst I've ever heard.", "He said, \"Ever?\"", "I had a proper think. I said yes."],
			{"after": "alive:torque", "say": ["Every door on this ship shuts a second late, sir. I've stood and counted.", "I told Bell. He said nobody ever tells him anything, and went to get his tools.", "He's put four of them right. I've counted those as well."]},
			["I spent an hour in your armoury looking for something wrong.", "There isn't anything. I went and told Lieutenant Rook.", "He said, \"I know.\""],
			["One of yours came and asked me if he's a good shot. I said no.", "He's been at it every night since. He asked me again this morning.", "I said nearly. He shook my hand."],
			["Your medic's had a listen to my chest, sir. I asked him not to be nice about it.", "He said it sounds like a wet boot.", "Four medics have told me it's fine. I'm going back to this one."],
			["If there's ever gas aboard, sir, don't let anybody run. You breathe twice as much.", "Shut the door behind you and walk. I've told your men that.", "One of them asked if he could run a bit."],
			{"after": "aboard:creed", "say": ["The Lieutenant asks why, sir. Every order, every time.", "Have an answer ready. It saves ten minutes."]},
			["I'm half a second slower through a door than I was, sir. I time it.", "When one of the others is quicker, he goes first. Hex is close. I've told him.", "He says it's the triangle."],
			["A man asked me how his brother died. The others had all told him it was quick.", "I told him how long it took. I'd had hold of his hand, so I knew."],
			{"after": "lift", "say": ["Your cook holds a ladle like a rifle.", "I'm used to seeing it the other way round."]},
			{"after": "lift", "say": ["I told your man in the fields he was holding his rifle wrong, sir. He was.", "He'd just walked out of all that gas, and he still had hold of it.", "I left that part out."]},
			["One of yours asked me if the stew's safe, sir. I said yes.", "He asked me if it's good. I said it's safe."],
			["Corporal Starrs told them he'd lost that hand on purpose. I'd seen his cards, sir. I said so.", "I'm not asked to play now."],
			["Corporal Finch asked me what's the worst thing that ever happened to me. So I told him.", "It took an hour, sir. He gave me his ration bar."],
			["I don't like it when they say \"probably\" on the radio, sir."],
			["There was a sign in your corridor that said \"wet floor\", sir. It'd been dry for three days.", "I've taken it down. It wasn't true."],
			["Lieutenant Looker asked me how he looked, sir. I said tired.", "He's been in the washroom since."],
			["You sign your orders very neatly, sir. I've had some where the man's hand was shaking.", "I kept one of those."],
		],
		"ask": [
			["\"Who named you Acrid?\"", ["On Kamino they put ten of us in a room with the training gas. Masks on. You're not to lift it.", "After, the trainer asked who'd lifted his. Nobody had. I said I had, and it was acrid.", "The other nine were all coughing, sir."]],
			["\"What's the white paint for?\"", ["So they can see me. In thick gas you can't see your own hand, but you can see white.", "If they can see my face, I've turned round. Then they turn round as well.", "The knees are in case I'm lying down."]],
			["\"What's it like, going first?\"", ["There's usually a step. Nobody ever tells you about the step.", "Then I say \"in\". It means I'm on my feet and the next man can come.", "If I say any more than that, they're to stay out.", "I said more than that once. Hex came in anyway."]],
			["\"Are you ever scared?\"", ["Yes. Every door. It stops about a second after I'm through it.", "Hex never is. I've stood next to him and looked. He hums."]],
			["\"Have you always been this honest?\"", ["No. One of ours asked me once if his seal looked right. We were late, and he was nervous. I said it was fine.", "It wasn't fine, and I'd seen it wasn't.", "He lived. He works in stores now. He can't do stairs."]],
			["\"Why's everybody scared of you?\"", ["They think it comes off on them, sir. It doesn't. I've told them.", "A man asked me to stand downwind of his lunch once.", "I ate it in front of him."]],
			["\"How am I doing, Acrid?\"", ["You don't say much. The men fill it in for themselves, and they guess badly. Tell them more.", "Your salute's bad. Somebody should have told you by now.", "You let a man finish talking. I've had seven commanders. One other did that.", "The salute's easy. I'll show you."]],
		],
		"hurt": [
			["That one was mine, sir. I looked right, and he was on the left.", "Nobody else did anything wrong. If you write these down, write that."],
			["Who's going first while I'm like this, sir?", "...Tell him to look low. Everybody looks high."],
			["Everybody keeps telling me it's only a scratch, sir.", "I've had scratches."],
		],
		"won": [
			["On {place} I'd have gone in from the other side, sir.", "I'd have been wrong."],
			["Your squad was good out there. I've told them so.", "They stood there. They thought there was more coming."],
			["I missed an easy one out there, sir. Somebody behind me got him.", "I went round and found out who. I've cleaned his rifle."],
		],
		"lost": [
			["It wasn't close, sir. Somebody's going to tell you it was.", "I've got four things we did wrong. One of them's mine.", "Come and find me when you've eaten."],
			["I've been over it, sir. I'd have lost that one as well.", "Quicker, I think."],
			["I told everybody how it'd go, sir, before we went in. I was wrong.", "I've been round and said so. They were very quick to agree."],
		],
		"sad": [
			["I told him his elbow stuck out, sir. When he was shooting.", "He was good. I never got round to that one."],
			["People keep saying it'll be all right, sir. I've asked them to stop.", "Sit down, if you want. I won't say anything."],
		],
		"meal": ["It's bad, sir. I told him. He wrote it down and gave me more.", "I usually get the whole bench, sir. This is better."],
	},
	## the warm, funny scrounger. Always cold, always patching his cloth, pulls
	## anything out from under it. Where the patches come from isn't told: here they
	## "keep the wind out" and nobody asks twice.
	"moth": {
		"hello": [
			"Mind the door, sir. You're letting the warm out.", "Is this yours, sir? ...It is now.", "Is it cold in here, sir? Everybody says no.",
			"Sir. Dry socks. They were going spare.", "Stay there a second, sir. You're blocking the draught.", "Boiled sweet, Commander? That's only fluff.",
			"There's a biscuit, sir. It's been sat on.", "Sir. Is that blanket spoken for?",
		],
		"hello_hurt": [
			"Got a blanket out of it, sir.", "Only the one hole, sir. I've got the thread.", "They had to make me leave the medbay, sir. It's warm.",
		],
		"hello_sad": [
			"Sir. Put this round you.", "Cold today, sir.",
		],
		"talk": [
			["Hex loses his torch most nights. Every morning it's in his left boot, sir.", "He thinks it's a lucky boot."],
			["Here, sir. A spoon.", "You've been stirring your caf with a stylus since yesterday. I didn't like to say.", "It's Vale's stylus. I'd give it a wipe."],
			["Your cook's got a coat, sir. Quilted. It goes over the big pot.", "I've offered him two blankets, a lamp and a left boot. He says the pot gets cold.", "I said, HOW cold?"],
			["Somebody's been in my left pocket, sir. There was half a biscuit in there.", "I'm not cross. I'd just like to know who.", "...It was the good half."],
			["Acrid says I sew like a man in mittens.", "I was in mittens.", "He threads the needle for me now. He says it's that or watch."],
			["Somebody's got a shelf by his bunk, sir, with nothing on it. He dusts it.", "I put a stone there. Nothing special. A round one.", "He's had it on the left and he's had it on the right. It's in the middle today."],
			["Litmus borrowed my cup. Just for the one night.", "It's got a lid on it now, and a label. He says it's doing very well."],
			{"after": "alive:plasma", "say": ["The warmest spot on your ship's down by the reactor, sir. I've been sitting there.", "Young Plasma's decided I'm the new engineer.", "He asks me things and I say \"good\". He looks so pleased, sir. I can't tell him now."]},
			["Your cook's warm. Round the back, by his power cell.", "I stand there at breakfast. This morning he asked me if it was an ambush."],
			{"after": "alive:finch", "say": ["Finch showed me his button, sir. He keeps it in his glove, so he knows where it is.", "I offered him a compass for it. A good one. He held it for ages.", "He kept the button."]},
			["People leave quick when there's gas. You go in after, and there's always one shoe.", "I put it on the step. That's where I'd look first."],
			["A lady taught me to knit. We couldn't let her home till the air cleared.", "She said if I was only going to stand there, I could hold the wool.", "It took nine hours. That's how long the scarf is."],
			{"after": "lift", "say": ["Two seats, two breathers. That's how they pack a cockpit, sir.", "I've had a walk round your hangar. There's three in all of them now.", "They were going spare."]},
			{"after": "lift", "say": ["How's your head, sir? I heard about Hex.", "Here. Bit of felt. It goes in the top of your helmet. Half your company's got one.", "He says people are taking it much better lately."]},
			["I've made you a bed warmer, sir. It's a canteen in a sock. I've done nine of them.", "Lieutenant Rook sent his back. Then he sent somebody to get it."],
			["I've started wearing tomorrow's socks over today's, sir.", "It's warmer, and I'm always a day ahead."],
			["I picked up forty-one washers in your hangar, sir. Bell says they're off the gunship.", "So I've put them back where I found them. That was the floor, mostly."],
			["I went in a shop once, sir. A real one. Nobody'd told me you have to pick something.", "I came out with a candle. I've still got it. It smells of soap."],
			["Captain Uro's a bootlace short, sir, and I've got a bootlace.", "I'm not saying it's his. I'm saying he can have it."],
			["I had two pairs of gloves on this morning, sir, one over the other, and I went to salute.", "I got Hex in the eye. He says that was lucky."],
			["You have this, sir. I don't know what it is.", "It came out the back of something that's still going."],
			["I've got a pocket for string, sir, and a pocket for bits of string. They're not the same thing.", "I've tried to explain it to Acrid."],
			["I slept in a laundry on Coruscant once, sir. Three nights. They thought I was a pile.", "I've never been so happy. Somebody folded me."],
		],
		"ask": [
			["\"Are you ever warm?\"", ["Not since a leak we had, sir. My hood had a bad seal. I only got a breath or two.", "Three days on my back. I got up cold and I've stayed cold.", "Cider's had a look. He says I'm as warm as anybody. Here, feel my hand.", "...You're freezing, sir. How long have you been like that?"]],
			["\"What have you got under there?\"", ["Filters, sir. String. Two spoons. A lamp. That's a biscuit.", "...That's another biscuit.", "I don't know what that is. It's warm, though."]],
			["\"What's with the patches?\"", ["They keep the wind out, sir.", "Your cuff's coming undone, did you know? Give it here. Won't take a minute."]],
			["\"What was the first thing you found?\"", ["This washer, sir. It came off a door on Kamino.", "You weren't to keep things there. So I had it under my tongue for every inspection. Two years.", "It says on my record I was a quiet cadet."]],
			["\"Which of them do you worry about?\"", ["Acrid, sir. He's always first in. So I go over his seals the night before.", "He's already done them. He does them properly. I've never found a thing.", "He knows I do it. He's started leaving them out for me."]],
			["\"Found anything of mine?\"", ["I've had a look round, sir. There's a mug, but Vale says that's the ship's.", "I've kept you a tin. There's nothing in it yet."]],
			["\"Is it always 'going spare'?\"", ["Near enough, sir.", "The good blanket wasn't. The one Flamsley's got. That was mine.", "If I'd said so he'd have given it back. You won't tell him, sir?"]],
		],
		"hurt": [
			["It went through the cloth first, sir, and then me.", "I've done the cloth."],
			["Cider put four stitches in me, sir. Lovely work. Tiny.", "I asked him what thread he uses. He took my temperature again."],
			["The medic says I'm to sit still and keep warm, sir.", "I made him write it down."],
		],
		"won": [
			["Here, sir. That's from {place}.", "It's a hinge. It was going spare."],
			["Two rifles and somebody's lunch, sir. That's what I picked up on the way out.", "The rifles have gone home. Nobody's owned up to the lunch."],
			["I was warm out there, sir. Properly warm. All that running.", "It's gone off again now."],
		],
		"lost": [
			["I had to leave my bag behind, sir. It had everybody's spare socks in it.", "I've been round and told them. Nobody minded. I'd sooner they had."],
			["Everybody's got a blanket, sir. I've seen to it.", "You're the last. Here, it's warm."],
		],
		"sad": [
			["I'd found his other glove, sir. He'd been asking about it.", "I put it on his bunk anyway."],
			["Nobody's asked me for a thing today, sir. Not even a bootlace.", "I've been up and down three times, in case."],
		],
		"meal": ["Both hands round the bowl, sir. Never mind the stew.", "Salt, sir? Keep it under the table. He's proud."],
	},
	## a very capable and very kind man, and a pretty good artist: he does most of
	## the men's paint jobs, painted the LAAT himself, and is super proud of it.
	"flamsley": {
		"hello": [
			"Evening, sir. Don't lean on anything green.", "Hello, sir. Have you eaten?", "Commander! You look well, sir.",
			"Sir. You've got a scuff there. Bring it round, it'll take me a minute.", "Sir! It's only paint. It washes off. Mostly.",
		],
		"hello_hurt": [
			"Only my left, sir. The good one's fine.", "Sir. It looks worse than it is. So did the armour.", "Don't you worry about me, sir.",
		],
		"hello_sad": [
			"Sir. Sit down a minute, if you like.", "...Sir. There's caf.",
		],
		"talk": [
			["You've seen our gunship, sir? The teeth are mine. And the bird.", "Four nights. I'd have done it in three, but I kept standing back to look at it."],
			["I do the armour for most of us, sir. They tell me what they want and that's what they get.", "And one small thing they didn't ask for. Nobody's ever told me to take it off."],
			["Hex wants his triangle done again before every drop, sir. Same place, same green.", "It never needs it. But he sleeps better, and it's only a small triangle."],
			{"after": "aboard:creed", "say": ["The strokes on the Lieutenant's armour are mine, sir. One for each man.", "He told me their names while I did it. I took my time."]},
			["One of your men asked me what he should have on his armour, sir. I said there's no hurry.", "You get to know a man first. After that it's easy. I've mixed some gold for him, for when it's time."],
			["Somebody left his helmet by my paints last night, sir. No name on it.", "There's only one man aboard who dents them on that side. It was back on his bunk by breakfast."],
			["Would anybody mind if I touched up the numbers in the hangar, sir? Only the four. It's been bothering me.", "...I've already done the four."],
			["Litmus wanted to know what's in the green, sir.", "I told him. He went very quiet, and then he asked if he could have the tin."],
			["Somebody wanted a rancor on his shoulder, sir. A really fierce one. I did my best.", "It came out smiling. He's asked me not to touch it."],
			["I've got eleven whites, sir. They all look the same to everybody else.", "I've stopped bringing it up."],
			["I asked Lieutenant Rook if he'd like anything on his plate, sir. He said no.", "Then he said, \"How small?\""],
			["I drew your cook, sir. He asked me if that's what he looks like, and he's put it up by the pot.", "I gave him a hat. I hope that was all right."],
			["There's a bit of blue in the grey up by your lift, sir. It's only there. I don't think anybody meant it.", "I go round that way on purpose."],
			["I had paint on my nose all day yesterday, sir. I must've talked to thirty people. One of them told me.", "It was Acrid."],
			["I touch up the corridor when I can't sleep, sir. Only the scuffs.", "Captain Uro thinks the men have started picking their feet up. I've not liked to say."],
			["There was a little girl who wanted her front door doing, sir. We were only there to clear the street. She wanted it yellow.", "We only carry green. She had a think, and she said green would do."],
			["I make my own brushes, sir. You want something with a bit of spring in it.", "Corporal Finch let me have some off the back. It does a very good cloud."],
			["One of them asked me to paint over a name on his plate, sir. So I did.", "I didn't rub it down first. You can still find it with your thumb."],
			["I don't sign them, sir. It isn't my armour.", "There's one tooth on our gunship that's a little bit like an F."],
			["I did thin stripes for a man who wanted to look taller, sir.", "He's been ducking through doors ever since."],
			["I asked your cook if I could give him a hand, sir. He gave me the small spoon.", "I think that means something."],
		],
		"ask": [
			["\"Did you paint that gunship?\"", ["Every bit, sir. The teeth, the bird, all of it.", "The Lieutenant said green would do. He never said how much.", "I go and say goodnight to her. Don't tell Acrid."]],
			["\"Why a canary?\"", ["Miners on some worlds take a bird down with them, sir. If the bird was all right, you were all right.", "I gave ours a mask. It seemed only fair."]],
			["\"Whose armour did you like doing best?\"", ["Moth's. Nothing on him matches, so nothing I did could go wrong.", "There was a pair of gloves in my paint box after. New ones. He says he knows nothing about it."]],
			["\"Would you paint mine?\"", ["I've been hoping you'd ask, sir.", "I wouldn't do much. You've got a good scratch there already, on the left. I'd leave that.", "Think about a colour. No hurry."]],
			["\"Where did you learn to paint?\"", ["On Kamino, sir. With boot polish. On the underside of my bunk.", "There was a fish. They made me scrub it off.", "I did it again smaller. I expect it's still there."]],
		],
		"hurt": [
			["It's only my left, sir. I paint with the other one.", "...I did try it with this one, to see. It wasn't awful."],
			["They say I'm to sit still, sir. So I've been doing everybody's kneepads.", "They just leave them by the bed. It's very kind of them."],
			["Would you mind passing me that brush, sir? The thin one.", "Thank you. No, I'm quite all right. It's only a hole."],
		],
		"won": [
			["Quite a few scratches this time, sir. I've had a look round.", "That's all right. Scratches I can do something about."],
			["I went round and had a look at each of them after, sir.", "I said it was for the paint."],
			["Hex's helmet is scorched all round the triangle, sir.", "He wants it left. He says that's it working."],
		],
		"lost": [
			["I've put some caf on for everyone, sir. Nobody's asked for it yet.", "They will."],
			["I'd only just finished two of those shoulders, sir.", "Doesn't matter. They can have them again."],
		],
		"sad": [
			["I could do his helmet, sir. Tidy it up, before it goes anywhere.", "Only if nobody else wants to. I'd ask them first."],
			["I never got to do anything for him. He always said there was no rush."],
		],
		"meal": ["Have my bread, sir. I've got paint on it. ...This side's fine.", "Sir! Sit, sit. I've warmed the bench."],
	},
}
