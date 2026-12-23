class_name KillLines
extends RefCounted
## What a clone says when he puts a droid down (Casper, Dec 22: "if a clone
## kills a droid i want some text above their head as if theyre talking in the
## hub that just says something like "Yeah! Take that" make it unique per story
## character and generic for everyone else and make quite a few lines").
## KillTalk says them.
##
## One row per man, by his id in Cast; ANY is for everyone without a row. What
## he can say depends on what he did, so each row has its lists by name:
##   any        always true, whoever fell
##   droid      only if it was a machine (the Hutts' and pirates' men aren't)
##   b2, droideka, tactical, commando     one of those
##   turret     a gun turret
##   crit       a critical hit          watch   a shot on overwatch
##   blast      a grenade or a charge   melee   from the next tile, by hand
##   two        exactly two at once     many    two or more at once
##   again      his third or later this fight
##   hurt       he's badly hurt himself
## A line about somebody else needs an "after", as everywhere (SoFar). Keep
## them short: they're read in the middle of a fight. No two men share a line
## (ztest/killtalk.gd checks).

const ANY := {
	"any": ["Yeah! Take that!", "Got him!", "He's down!", "One less!", "Target down!", "And stay down!", "That's a hit!", "Dropped him!", "Too easy!", "Next!",
		"Scratch one!", "Down he goes!", "That's one for the Republic!", "How's that?", "Nice try!", "Not today!", {"after": "lost", "say": "That's for the Bastion!"}, "Keep them coming!",
		"Who's next?", "He's not getting up!", "Told you I could shoot!", "That's how it's done!", "Clear on my side!", "Did anyone see that?", "Got one, sir!",
		"I've still got it!", "Yes! Finally!", "That'll teach him!", "He's out of it!", "Good shot, me!", "Easy does it!", "That one's mine!", "Put it on the tally!"],
	"droid": ["Clanker down!", "Scrap metal!", "So long, tinnie!", "Roger that, clanker!", "Back to the scrapheap!", "That's one for the recycler!", "Bucket of bolts!",
		"Rust in peace!", "They don't build them like they used to!", "Lights out, clanker!", "Somebody sweep that up!", "Not so talkative now!", "Look at the sparks on that!",
		"He's all loose parts!", "Roger, roger, goodbye!", "Send us a better one!"],
	"b2": ["The big one's down!", "Big ones fall harder!", "That's a lot of scrap!", "He took some stopping!", "Super? Didn't look it!", "Timber!"],
	"droideka": ["Roller's down!", "Roll away from that!", "No shield now!", "Droideka down! Droideka down!", "That's one roller fewer!"],
	"tactical": ["There goes their brains!", "Plan for that!", "Their officer's down!", "Who's giving the orders now?", "Calculate that!"],
	"commando": ["Got the commando!", "Not so quick now!", "He was fast. Not fast enough!", "Commando droid's down!", "Thought they were meant to be good!"],
	"turret": ["Turret's down!", "That gun's finished!", "Turret's off! Move up!", "Silenced it!", "Big gun, big bang!"],
	"crit": ["Right in the head!", "Did you SEE that shot?", "Clean through!", "Best shot of my life!", "Right between the eyes!", "Dead centre!", "Bullseye!"],
	"watch": ["Walked right into it!", "Knew he'd try that!", "Where did you think you were going?", "Don't run past me!", "I had that covered!", "Been waiting for you!", "Overwatch pays off!"],
	"blast": ["Fire in the hole!", "Boom!", "Special delivery!", "Catch!", "Ha! Right at his feet!", "Mind your toes!", "That cleared the air!"],
	"melee": ["Get off me!", "Too close, mate!", "Stay DOWN!", "How's that boot taste?", "Personal space!", "No blaster needed!", "Down, boy!"],
	"two": ["Two for one!", "Two down! TWO!", "One each side!"],
	"many": ["Got a whole bunch of them!", "They were standing so close!", "Ha! All of them!", "That's a good day's work!", "Count THOSE!"],
	"again": ["I'm on a roll!", "Another one!", "I've lost count!", "Are you lot even trying?", "Can't stop now!", "And another!", "They keep lining up!"],
	"hurt": ["Still standing!", "Hurts... but I got him!", "Not finished with me yet!", "That's for the hole in my armour!", "I'm fine! He isn't!"],
}

## The 38th's tank crew on the radio, from inside their TX-130 (Casper, Dec
## 23: "all armoured type things to be linked to jobs with the 38th"). Each
## entry is what is said in one go: [[who, words], ...], who = his id in Cast.
##   here    she has just landed with you   kill   a droid      tank   one of theirs
##   low     half her health is gone        lost   knocked out: they get out alive
const TANK := {
	"here": [
		[["hatch", "Sergeant Hatch, 38th Armoured Division. Somebody order a tank?"], ["tread", "She creaks."]],
		[["hatch", "38th Armoured, right beside you. You point, we shoot."]],
		[["hatch", "Morning, lads. Mind the paint."], ["gauge", "It's fresh, Sarge. I did the spanners."]],
	],
	"kill": [
		[["hatch", "Target hit! Next!"]], [["hatch", "Load! Fire! Ha!"]], [["hatch", "That's one less for the infantry."]], [["hatch", "Anybody need that wall? Good."]],
		[["tread", "Flattened."]], [["tread", "He looked up. Big mistake."]], [["tread", "Nobody's sweeping that up."]],
		[["gauge", "Barrel's warm. Lovely."]], [["gauge", "All levels normal. Ours, I mean."]],
	],
	"tank": [
		[["hatch", "Their tank's burning! Put that one on her side, Gauge."]],
		[["tread", "Ours still goes. Theirs doesn't."]],
	],
	"low": [
		[["gauge", "Sarge, the needle's in the red!"], ["hatch", "Then stop looking at it!"]],
		[["hatch", "She can take it! ...I think she can take it!"]],
	],
	"lost": [
		[["hatch", "That's her done! Everybody out!"], ["gauge", "I'd only just fixed her!"]],
		[["hatch", "Out, out, out! We're walking home, lads!"]],
	],
}

const LINES := {
	# ---------------------------------------------------------------- the crew
	"minks": {
		"any": ["Got him. Everyone all right?", "That one won't bother you, lads.", "Eyes open. There's always one more.", "Good. Stay together.", "Nobody hurts my boys.",
			"He should have stayed home.", "Down. Heads low, keep moving.", "I'm too old for this. Lovely shot, though.", "One less between us and supper."],
		"droid": ["You can order a thousand more. I can't.", "Never did like the sound of them."],
	},
	"rook": {
		"any": ["Next.", "One less.", "Stay down.", "Too slow.", "Not even close.", "That's for my brothers.", "He had his chance.", "I've got all day.", "Come on. Who else?",
			"Another tally for the helmet.", "Weak.", "Is that all they sent?", "He hesitated.", "I didn't."],
		"droid": ["Scrap.", "I'll run out of bolts before I run out of hate.", "It doesn't bleed. Pity.", "Count me, tinnie. I'm the last thing you'll count."],
		"b2": ["Bigger target.", "Big. Stupid. Down."],
		"droideka": ["Hide behind that.", "Shields. Cowards."],
		"tactical": ["You didn't plan for me."],
		"commando": ["They sent their best. I sent mine."],
		"turret": ["Quiet now."],
		"crit": ["Exactly where I put it."],
		"watch": ["I saw you ten steps ago.", "Wrong corner."],
		"blast": ["Keep the change.", "Dig that out."],
		"melee": ["Look at me when you fall.", "I prefer it this way."],
		"many": ["Good. Saves time.", "Stand closer. Go on."],
		"again": ["Still counting.", "I'm only warming up."],
		"hurt": ["You'll have to hit me harder."],
	},
	"hunker": {
		"any": ["And I'm not even in a ship!", "Splash one! Do we say that on the ground?", "Ha! Did I hit that? I hit that!", "Strafing run! On foot!", "Bandit down!", "Easier when I've got wings, this!",
			"Moustache one, bad guys nil!", "Barrel roll! ...No? Just me?", "I'd have done that upside down if you'd asked!"],
		"droid": ["Eject! Eject! ...Oh. You can't.", "He's gone into a flat spin!"],
	},
	"tessek": {
		"any": ["Marked, and down.", "Saw him coming.", "Been watching that one a while.", "He moved. They always move.", "Never left my sight.", "Told you I saw something.",
			"Target down. Eyes up.", "Third from the left. Was.", "One less to count.", "Clear in front of me. For now.", "He looked the wrong way.", "Good light for it.", "That's the one I pointed out."],
		"droid": ["Its eyes went out before it fell.", "Better optics than mine, those. Didn't help."],
		"b2": ["Hard to miss one that wide."],
		"droideka": ["Watch it when it unfolds. That's when."],
		"commando": ["Nearly didn't see that one. Nearly."],
		"crit": ["Found the gap in the plate.", "I'd been saving that spot."],
		"watch": ["Right where I said he'd be.", "Same path as the last one. They never learn."],
		"blast": ["Range was good."],
		"melee": ["Too close to focus. Didn't matter."],
		"two": ["Two off the count."],
		"many": ["I'll need to start my count again."],
		"again": ["I've got the number, if anyone wants it.", "That's my lot. No, wait. There's more."],
		"hurt": ["Seeing double. Shot the right one."],
	},
	"vale": {
		"any": ["Target neutralised. Logging it.", "Regulation shot. Regulation result.", "One confirmed. I shall need a witness signature.", "By the book. Page forty.",
			"Kill recorded. Time noted.", "Please remain neutralised.", "Textbook. I HAVE the textbook.", "Within accepted tolerances.", "Weapon discharged. Correctly.",
			"I'd like that on my record, please.", "There's a form for that.", "Stance, breath, trigger. In that order.", "I practise that every morning. For eleven minutes."],
		"droid": ["One unit, Separatist, written off.", "It was standing in a restricted area."],
		"b2": ["Oversized. That's a separate form."],
		"crit": ["Ninety-eight out of a hundred. I moved."],
		"watch": ["You were not authorised to cross that.", "Overwatch, section two. It works!"],
		"blast": ["Grenade expended. One. Logged."],
		"melee": ["That is NOT in the manual. I'll add it."],
		"many": ["I'll have to attach a second page."],
		"again": ["I'm ahead of my quota, sir."],
		"hurt": ["Injury noted. So is his."],
	},
	"chime": {
		"any": ["I GOT one! Sir, I got one!", "Did anybody see that? Tell me somebody saw that!", "That was me! That was actually me!", "This beats the console!", "Somebody write that down!",
			"Control to all units: ha HAAA!", "Over and OUT!", "I could do this every day!", "Okay. Okay! Breathe. GOT him!", "I meant to do that! All of it!", "Put THAT on the holonet!",
			{"after": "alive:vale", "say": "Wait till Vale hears about this!"}, {"after": "alive:vale", "say": "Vale! VALE! Did you log that?!"}],
		"droid": ["Signal lost, tinnie!", "You've been disconnected!", "End of transmission!", "Please hang up and try again!"],
		"b2": ["I got a BIG one! Sir! A big one!"],
		"droideka": ["It rolled at me and I didn't even run! Much!"],
		"tactical": ["I just hung up on their officer!"],
		"crit": ["I wasn't even aiming there! That's even better!"],
		"watch": ["I waited and I waited and THERE he was!"],
		"blast": ["Testing, testing... BOOM!"],
		"melee": ["Aah! AAH! ...Got him."],
		"two": ["Two! TWO! Did you see TWO?!"],
		"many": ["More than one! At ONCE! Is that allowed?"],
		"again": ["I'm on a streak! Is this what a streak is?"],
		"hurt": ["Ow! Ow. Worth it. Ow."],
	},
	"pike": {
		"any": ["I'm meant to be the one who fixes people.", "He's beyond my help. Shame.", "Diagnosis: shot.", "I prescribe lying down.", "Take two of those and don't call me.",
			"Time of death: now.", "Don't get up. Medical advice.", "That'll need more than a bandage.", "Nobody else hurt? Good. Keep it that way.", "Prevention. Better than cure.",
			"I'd say I'm sorry, but I've seen your work.", "That's one who won't be sending me patients."],
		"droid": ["No pulse. Never had one.", "Do no harm. Droids don't count.", "I don't do droids."],
		"b2": ["Heavy lad. Bad for the joints."],
		"crit": ["Straight through the... whatever they have there."],
		"watch": ["Walk-ins only."],
		"blast": ["That's going to leave a mark."],
		"melee": ["Hold still. This'll only hurt once."],
		"many": ["The waiting room's getting full."],
		"again": ["I should really be holding a medkit."],
		"hurt": ["Physician, heal... later."],
	},
	"sully": {
		"any": ["Got him.", "Hm. Good.", "Steady... there.", "Breathe out. Squeeze.", "He didn't know I was here.", "That's that, then.", "Didn't need the second one.", "Two clicks left. There.",
			"There we are.", "Sorry. ...Not really.", "I wasn't sure about that one.", "Quiet again. That's nice."],
		"droid": ["Fact: they mostly fall backwards.", "Fact: there's a gap under the arm.", "Fact: he's off.", "They're lighter than you'd think. When they're down."],
		"b2": ["Fact: the knees. It's always the knees."],
		"droideka": ["Fact: it can't roll and shoot. Can't do either now."],
		"tactical": ["He'd worked out the odds. So had I."],
		"commando": ["Fact: they can jump four metres. Not that one."],
		"crit": ["Oh. That was a good one.", "I'll remember that shot."],
		"watch": ["I just waited. That's all it is."],
		"blast": ["Loud. Sorry."],
		"melee": ["He came to me. I didn't ask him to."],
		"two": ["Two. That's my fact for today."],
		"many": ["Oh. That's more than I meant to."],
		"again": ["I'm not counting. ...Four? It might be four."],
		"hurt": ["I'm all right. Don't fuss."],
	},
	"torque": {
		"any": ["Off. And nobody turn him back on.", "I can't fix that. Wouldn't if I could.", "That's coming out of somebody's budget.", "There's your problem. There's a hole in it.",
			"Percussive maintenance.", "And I've still got a door to fix.", "Shoddy. Fell right apart.", "I've had caf machines put up more of a fight.", "Right. What's broken next?",
			"Bang. That one WAS me.", "That needed doing."],
		"droid": ["Bad wiring.", "Cheap parts. It's always cheap parts.", "The whum's gone right out of him.", "Somebody grab his power cell. I need one.", "Warranty's void.",
			"One loose screw. Well. All of them, now."],
		"b2": ["Now THAT'S good plating. Was."],
		"droideka": ["Lovely shield. I'm having the generator."],
		"tactical": ["More processor than sense."],
		"turret": ["I could've used that gun, you know."],
		"crit": ["Clean through the coupling. Lovely."],
		"watch": ["Mind the step."],
		"blast": ["If you heard a bang, that was me.", "Controlled demolition. Mostly."],
		"melee": ["Hit it until it stops. Works on everything."],
		"many": ["Job lot."],
		"again": ["I should charge by the droid."],
		"hurt": ["I've dropped heavier things on my foot."],
	},
	# ------------------------------------------------------------ the bunk room
	"uro": {
		"any": ["That's how we do it in this company.", "Down. Next one, lads.", "Boots, lads. Mind the bits.", "Good. Keep it tidy.", "One more for the company.", "Not on my watch.",
			"Dawnbreaker sends its regards.", "That's inspection failed.", "Keep moving. He isn't going to.", "Eyes front. That's one.", "Steady shooting. That's all it takes.",
			"I'll have that written up. As a good example."],
		"droid": ["Fall in. Not you, tinnie.", "Terrible drill. All of them. Terrible.", "They march nicely. That's about it."],
		"b2": ["Takes up two spaces on parade, that one."],
		"tactical": ["Outranked. Outshot."],
		"crit": ["That's the standard. Everyone see it?"],
		"watch": ["Nobody told you to advance."],
		"blast": ["Clear the area. ...Area's clear."],
		"melee": ["Boots, sir. It's always boots."],
		"many": ["Dismissed. All of you."],
		"again": ["Captain's leading. Catch up."],
		"hurt": ["It's a scratch. Hold the line."],
	},
	"looker": {
		"any": ["Down. And not a scuff on me.", "One should always finish properly.", "Standards, gentlemen.", "Crisp. Very crisp.", "I trust somebody saw that.", "Composed. Always composed.",
			"That'll polish out.", "Chin up, lads. That's how it's done.", "No need to run. I didn't.", "Elegant, if I say so myself. I do.", "Mind the kama."],
		"droid": ["Dreadful posture, that droid.", "Shoddy turnout. I've seen better dressed crates.", "No paint, no pride, no chance.", {"after": "alive:crowe", "say": "They all look the same. ...Don't say it, Crowe."}],
		"b2": ["Big shoulders. No poise whatsoever."],
		"tactical": ["One officer to another: poor show."],
		"crit": ["Now THAT belongs on a poster."],
		"watch": ["One waits. One does not chase."],
		"blast": ["Vulgar, but effective."],
		"melee": ["He touched the armour. He TOUCHED it."],
		"two": ["A matching pair. How nice."],
		"many": ["The whole set. How nice."],
		"again": ["I'm making this look easy. It is."],
		"hurt": ["There's a dent. He's paid for it."],
	},
	"crowe": {
		"any": ["Good. Can I sit down now?", "That's me done for the day.", "Lucky him. He gets to lie down.", "Didn't even have to stand up.", "Wake me when there's more.", "He looked tired. I helped.",
			"That's my share. Somebody else go.", "Ugh. That's paperwork, that is.", {"after": "alive:uro", "say": "I was aiming at the other one. Don't tell Uro."}, "Night night.", "Well, now I'm awake.", "Do I get a nap for that?"],
		"droid": ["Shh. He's sleeping.", "They don't sleep, you know. He does now.", "Powered down. The dream."],
		"b2": ["Something to lean on. Finally."],
		"crit": ["Shot that with one eye shut. The other one's resting."],
		"watch": ["See? Waiting IS working."],
		"blast": ["Well, nobody's sleeping through that."],
		"melee": ["Too much effort. Far too much effort."],
		"many": ["All at once. That's tomorrow done as well."],
		"again": ["This is turning into a shift."],
		"hurt": ["If I lie down now, it's medical."],
	},
	"finch": {
		"any": ["Got him! Got him got him got him!", "Sir! Sir! Did you see?", "Bye, Steve!", "He waved! I waved back! With the gun!", "Found you!", "That's a personal best!",
			"Down he goes! Wheee!", "I saw him from miles away!", "Ooh! Do another one! I'll do another one!", "Sorry, mister!", "I spy with my little eye... oh. He's gone.",
			"High five! ...Anyone? Later, then!"],
		"droid": ["Ooh, that one had sparks!", "That one's called Clank. WAS called Clank.", "His head came off! It's still talking! ...It's stopped!"],
		"b2": ["That was Big Clank!"],
		"droideka": ["Rolly's down! I got Rolly!"],
		"turret": ["Pew pew yourself!"],
		"crit": ["I closed my eyes! I wasn't meant to say that!"],
		"watch": ["Peekaboo!"],
		"blast": ["It went BOOM! I love it when it goes boom!"],
		"melee": ["Tag! You're it!"],
		"many": ["They went over like skittles!"],
		"again": ["I'm running out of names for them!"],
		"hurt": ["I'm okay! I'm a bit leaky, but I'm okay!"],
	},
	"starrs": {
		"any": ["Call ended.", "House wins.", "Read them and weep.", "Should've folded.", "He was bluffing.", "Bad hand, that.", "Dead air. Lovely.", "I'll see that, and raise him nothing.",
			"Never play against a man in a helmet.", "That's the pot, thank you.", "Wrong number."],
		"droid": ["Is anyone receiving? ...No.", "Full house. Empty droid.", "I've stopped his reception for good.", "He kept saying \"roger\". Now he doesn't."],
		"tactical": ["He was counting cards. I hate that."],
		"droideka": ["Ball's in my court."],
		"crit": ["Ace."],
		"watch": ["I can wait. I'm good at waiting for idiots."],
		"blast": ["All in."],
		"melee": ["Hit it just there. Works on comlinks as well."],
		"two": ["A pair. I'll take it."],
		"many": ["That's the whole table out."],
		"again": ["On a hot streak. Nobody talk to me."],
		"hurt": ["I've lost worse than this at sabacc."],
	},
	"plasma": {
		"any": ["Did I do that? I did that!", "I think he's dead. Should I check?", "I know how to UN-fix things!", "I only meant to scare him!", "Oh! It works if you point it at them!",
			"I'm a medic! I'm helping!", "That's going to need a LOT of bandages.", "My hands are shaking. Still got him, though!", "Was that good? That was good, wasn't it?",
			"Nobody's bleeding on our side! That's my favourite kind!", {"after": "alive:pike", "say": "Somebody tell Cider I got one!"}],
		"droid": ["He had a loose wire. He's ALL loose wires now.", "I could bandage him? No. No, I won't."],
		"b2": ["He was SO big! How did that work?"],
		"droideka": ["It stopped rolling! It stopped! Thank you!"],
		"crit": ["I was aiming for his leg!"],
		"watch": ["He jumped out and I jumped and it went off!"],
		"blast": ["Was I meant to throw it that far?"],
		"melee": ["Sorry! Sorry! Sorry! ...Is he down?"],
		"two": ["That's two, and I only pressed it once!"],
		"many": ["How many was that? I only threw the one!"],
		"again": ["I'm better at this than at bandages!"],
		"hurt": ["I'll patch myself up in a minute. Which end is the front?"],
	},
	"halves": {
		"any": ["Got him! ...Which one was I meant to get?", "Was that mine? I think that was mine.", "Awake! I'm awake! Got him!", "I had a line for this. It's gone.",
			"Where was I? Oh. Him.", "I'll put that in the letter.", "Somebody remind me I did that.", "What were we... Oh, yeah. Take that!", "Half a second later and I'd have forgotten.",
			"Did we win? No? Still going? Right.", "I was miles away. So was he. Not now."],
		"droid": ["Half of him went that way.", "Now there's two of him. Sort of."],
		"b2": ["That's a big one halved."],
		"crit": ["I don't remember being this good."],
		"watch": ["Oh! Him! Yes! I was watching for him!"],
		"blast": ["So THAT'S where I left that grenade."],
		"melee": ["He was right there! How long was he there?"],
		"two": ["Two halves. That's a whole."],
		"many": ["All of them? Did I know about all of them?"],
		"again": ["Have I said that one already?"],
		"hurt": ["I'm hit! ...I think. When was that?"],
	},
	"dumpling": {
		"any": ["Order up!", "Cooked!", "Well done. Crispy, even.", "Chew on that!", "He's toast.", "Stick a fork in him, he's done.", "Is it lunch yet?", "Mmf. Got him.",
			"Didn't even drop my ration bar.", "That's for making me miss breakfast.", "One portion of that, coming up.", "I'd trade that for a second bowl.", "That's given me an appetite."],
		"droid": ["Tin's open!", "Best thing out of a tin all week."],
		"b2": ["That's a family size, that."],
		"droideka": ["Rolled him like a dumpling."],
		"crit": ["Mwah. Perfect."],
		"watch": ["Come and get it!"],
		"blast": ["Popped like corn!"],
		"melee": ["Tenderised."],
		"many": ["Second helpings!"],
		"again": ["Leave room for pudding."],
		"hurt": ["He got my snack pocket! He got my SNACK POCKET!"],
	},
	# ------------------------------------------- the men of the other regiments
	"piton": {
		"any": ["Off the wall he goes.", "No rope on that one.", "Long way down for him.", "That's a firm grip.", "Lost his footing.", "One step at a time. That was his last."],
		"droid": ["Dropped like loose rock.", "Metal's no good in the cold. Told them."],
	},
	"drift": {
		"any": ["He never heard it.", "Wind agreed with me.", "One breath. One bolt.", "Far enough? Not for me.", "Just drifting through.", "Snow's quieter. This'll do."],
		"droid": ["Its sensors were looking for heat. I'm cold."],
	},
	"ash": {
		"any": ["That one I'm not treating.", "I carry bandages. And this.", "Burned out.", "That's one stretcher I won't need.", "Next patient."],
		"droid": ["Ashes and tin."],
	},
	"hatch": {
		"any": ["Target hit! Driver, advance! ...Habit.", "In the tank that's just one button.", "And I did that without a tank.", "Load! Fire! ...I did both. Fine.", "Hatch closed."],
		"droid": ["Thin armour. I'd know."],
	},
	"tread": {
		"any": ["Flattened.", "Rolled right over him.", "That's a track mark.", "Didn't even change gear.", "Speed bump."],
		"droid": ["Heard him crunch. Nice sound."],
	},
	"gauge": {
		"any": ["Needle's dropped to nothing.", "Pressure's off.", "Reading zero.", "That's him in the red.", "All levels normal. Mine, I mean."],
		"droid": ["Dented! Lovely."],
	},
	"merrick": {
		"any": ["Blink and you missed it.", "Road's clear.", "Never even left the saddle. ...Where's my saddle?", "Left him in the dust.", "Headhunters. It's in the name."],
		"droid": ["Too slow, tinnie. Always too slow."],
	},
	"mellow": {
		"any": ["Easy now. He's resting.", "No rush. Got him.", "Peace and quiet.", "Breathe in. Breathe out. Next.", "There we go. No need to shout."],
		"droid": ["Let it go, tin man."],
	},
	"crash": {
		"any": ["Boom! ...That was me!", "He went down harder than I do!", "Meant to do that!", "And I didn't even fall over this time!", "WAHOO!"],
		"droid": ["Ha! Total write-off!"],
	},
	"deuce": {
		"any": ["That's one. I only count in twos.", "Snake eyes.", "Nothing on me but zeros.", "Double or nothing?", "Second to none."],
		"droid": ["Zero Company, one. Tinnies, zero."],
	},
	"ante": {
		"any": ["He's out of the game.", "Stakes just went up.", "Cost him everything, that.", "I'm in. He's out.", "Pay up."],
		"droid": ["Cash him in for parts."],
	},
	"mixa": {
		"any": ["That's one for the 50th!", "Turn it UP!", "Loud and clear!", "Drop the beat. Drop him.", "All channels: he's down!"],
		"droid": ["You're breaking up, tinnie. Literally."],
	},
	"whisk": {
		"any": ["Beaten.", "Whipped him.", "Stirred that right up.", "Smooth. No lumps.", "I've got a rocket for the next one."],
		"droid": ["Scrambled."],
	},
	"bell50": {
		"any": ["Ding!", "Does that ring one?", "Spotted. Dropped.", "The other Bell can't do that!", "Clear as a bell, sir!"],
		"droid": ["Heard that one ring from here."],
	},
}
