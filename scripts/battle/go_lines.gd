class_name GoLines
extends RefCounted
## What a leader says to his men in the gunship once he's heard how the job
## before went (Casper, Dec 23: ""Got that lads?" lets get some dynamic voice
## lines, not all the same please"). Operation.handover puts it together: how
## he starts, and then what the news means for the job in front of them (the
## job's own `says` in Operation.JOBS). A man with a story talks his own way,
## and some of the time he says a line of his own instead.
##
##   open     how he starts, whatever he heard
##   clean    a whole line: it went well     (true for every job! One of them
##   messy    ... it went, but not quietly    ends with droids on their way, one
##   lost     ... it went wrong               with the prisoners on theirs)
##   again    how he starts when it was Command, sending him on to one more
##
## No two men share a line (ztest/golines.gd checks). Nobody he names may be
## dead, so he names nobody.

const ANY := {
	"open": ["Got that, lads?", "You heard them.", "Everyone catch that?", "Right, that's us.", "There's our call.", "Listen up.", "That's our cue, lads.", "Hear that, boys?", "Comms off. Eyes up.",
		"Well, you all heard.", "On your feet.", "Here we go, then."],
	"clean": ["Good work from them.", "They've done their part.", "Couldn't ask for better."],
	"messy": ["So much for easy.", "It'll do.", "Not pretty, but it's done."],
	"lost": ["Shake it off.", "Right. It's down to us.", "Bad luck. Not ours."],
	"again": ["That was Command.", "New orders, lads.", "Command on the line.", "Don't sit down yet.", "We're not done."],
}

const OWN := {
	"rook": {
		"open": ["You heard it.", "Good. Our turn.", "Enough talk.", "Comms off. Safeties off."],
		"clean": ["Clean work. Let's not waste it.", "They did their half. Now watch us do ours."],
		"messy": ["Loud's fine. Loud's faster.", "They're ready for us. They only think they are."],
		"lost": ["Then we do it without them.", "They hurt our brothers. Go and hurt them back."],
		"again": ["Command wants more. So do I.", "Not finished. Good."],
	},
	"uro": {
		"open": ["You heard them, lads.", "Right. By the numbers.", "Listen in, Dawnbreaker.", "That's us, lads. Check your kit."],
		"clean": ["That's the standard. Same from us, please.", "Good, tidy work. Keep it that way."],
		"messy": ["Bit untidy, that. We'll straighten it out.", "Heads down, boots steady. We've done worse."],
		"lost": ["It's gone wrong. It happens. We put it right.", "The company's counting on us now, lads."],
		"again": ["Fall in again, lads.", "No rest for good soldiers."],
	},
	"looker": {
		"open": ["Gentlemen, that's our entrance.", "Everyone hear that? Splendid.", "Straighten up. We're on.", "Visors clean? Good."],
		"clean": ["Beautifully done. We'll simply have to be better.", "Flawless. Do try to match it."],
		"messy": ["A touch noisy. We'll call it style.", "They're expecting us, so look your best."],
		"lost": ["Well. Then we'll have to be the good news.", "That's a dent in the day. We'll polish it out."],
		"again": ["An encore, gentlemen.", "Command's asked for us. Naturally."],
	},
	"tessek": {
		"open": ["Everyone hear that?", "That's us. Eyes up.", "Heard it. Watch your sides.", "Stay where I can see you."],
		"clean": ["That went well. Keep looking anyway.", "One less thing to watch. Plenty left."],
		"messy": ["They'll be watching for us. I'll be watching back.", "Stay low. They know where to look now."],
		"lost": ["I didn't see that coming. Won't happen twice.", "Count your brothers first. Then count droids."],
		"again": ["Not home yet. Eyes up.", "One more look round, then."],
	},
	"starrs": {
		"open": ["Message received.", "That's our call.", "Cards are dealt, lads.", "Right, channel's closed."],
		"clean": ["Good hand, that. Let's play it.", "They've won their round. We're all in."],
		"messy": ["They've seen our cards. So play fast.", "No more bluffing, then."],
		"lost": ["Bad hand. We play it anyway.", "That's one round. It isn't the game."],
		"again": ["Another hand, then.", "Command's dealt us in again."],
	},
	"finch": {
		"open": ["Ooh! That's us!", "Did you hear? Did you hear that?", "Okay! Okay okay okay!", "Everybody ready? I'm ready!"],
		"clean": ["They did it! Now we get to do it!", "That went SO well! Nobody trip!"],
		"messy": ["Uh oh. They sound cross!", "It got loud! And it wasn't even me!"],
		"lost": ["Oh. Oh no. Right! We'll fix it!", "That's bad, isn't it? Stay close, everyone!"],
		"again": ["Again? Again! Yes!", "Ooh, we get another go!"],
	},
	"pike": {
		"open": ["You all heard. Nobody bleed.", "Helmets on. All of you.", "Anyone hurt? No? Then we go.", "Stay behind something. Medical advice."],
		"clean": ["No patients from that one. Keep it that way.", "Healthy start. Don't spoil it."],
		"messy": ["That got messy. I packed extra bandages.", "Heads down. Medic's orders."],
		"lost": ["I'll see to them after. This first.", "It hurts. We walk it off."],
		"again": ["No lying down yet. Sorry.", "One more round, lads. Then I check all of you."],
	},
	"vale": {
		"open": ["Message logged.", "Orders received and understood.", "Please confirm you heard that. Good.", "Noted. Proceeding."],
		"clean": ["We're on schedule. Let us remain on schedule.", "Their report will be short. I like that."],
		"messy": ["There were irregularities. We'll correct them.", "The procedure for this is on page nine. It says duck."],
		"lost": ["Objective not met. We'll file that once we've fixed it.", "I had hoped not to need that form. Forward."],
		"again": ["Additional orders. I brought a second form.", "Amendment to the plan."],
	},
	"chime": {
		"open": ["Copy! Copy that! We copy!", "That's us! I mean... that's us, men.", "Did everyone hear? I can play it back!", "Channel's closed. Oh, we're ON!"],
		"clean": ["It worked! It actually worked! Right, us now!", "Best call I've had all day! Come on!"],
		"messy": ["Bit of noise on that line. It's fine! It's fine.", "So it's not going to be easy. I can do not easy."],
		"lost": ["That's not the call I wanted. Okay. Okay! Go!", "We can still do this. I've decided we can."],
		"again": ["Command again! They like us!", "Incoming orders! For US!"],
	},
	"sully": {
		"open": ["That's us, then.", "Mm. You heard.", "Right. Slow breath.", "Ready when you are."],
		"clean": ["Fact: good starts help.", "That went nicely. No need to talk about it."],
		"messy": ["Doesn't change much.", "Fact: they still miss a lot."],
		"lost": ["It's all right. We've got this bit.", "Fact: somebody has to do it. It's us."],
		"again": ["One more, then. That's fine.", "Oh. There's more."],
	},
	"torque": {
		"open": ["Heard it. Tools away.", "Right. What needs breaking?", "Mind your fingers, that's us.", "Up you get. Job's on."],
		"clean": ["That's one thing today that works.", "Good job, that. Nobody touch it."],
		"messy": ["Rattles a bit, but it runs.", "Rough work. It'll hold if we're quick."],
		"lost": ["It's broken. So we fix it.", "Typical. Bring the big hammer."],
		"again": ["Another job. Nobody ever calls when it works.", "And that's the caf cold again."],
	},
	"crowe": {
		"open": ["Suppose that's us, then.", "I'm up. I'm up.", "Heard it. Wish I hadn't.", "Sooner it's done, sooner we sit."],
		"clean": ["They did the hard half. Lovely.", "Easy so far. Don't ruin it."],
		"messy": ["Everyone's awake. Even me.", "So much for a quiet one."],
		"lost": ["Of course it's us. It's always us.", "That's my lie-down gone, then."],
		"again": ["I'd JUST sat down.", "They always wait till I've shut my eyes."],
	},
	"plasma": {
		"open": ["That's us! Is that us?", "Everyone heard that? Good! What did it mean?", "I've got bandages! Let's go!", "Right! Which way's the front?"],
		"clean": ["Nobody's hurt! That's my favourite sort!", "They made it look easy! Is it easy?"],
		"messy": ["Stay near me! Or I'll stay near you!", "It's fine! I've got LOTS of bandages!"],
		"lost": ["They'll be all right, won't they? We'll make it all right.", "That's not good. Even I know that. Go!"],
		"again": ["Another one? I've only just found my boots!", "We're not going home? No? Okay!"],
	},
	"halves": {
		"open": ["That's us. Isn't it? That's us.", "What did they say? No, I've got it.", "Heard every word. Most of them.", "Where were we? Right. That."],
		"clean": ["It's going well. Don't let me forget that.", "Good first half. Now ours."],
		"messy": ["It's got loud. Even I noticed.", "Something about trouble. Stay sharp."],
		"lost": ["That's one I'd like to forget.", "Then we do the whole thing. Not half."],
		"again": ["Didn't we just do this? No? Right.", "There's more? There's more."],
	},
	"dumpling": {
		"open": ["Mmf. Heard them.", "Eat up, that's us.", "Lunch is over, lads.", "Right. Snacks away."],
		"clean": ["That's the starter done. On to the main.", "Lovely work. Somebody save them some stew."],
		"messy": ["Somebody's stirred the pot.", "It's hot in there. Good. I like it hot."],
		"lost": ["That's gone off. We'll cook a fresh one.", "Half rations, double work. Come on."],
		"again": ["Seconds? Go on, then.", "No pudding till this one's done."],
	},
	"hunker": {
		"open": ["That's our clearance, lads!", "Roger that! Always wanted to say that on foot.", "Seat belts off!", "Moustache team, that's us!"],
		"clean": ["Smooth so far! And I'm not even flying!", "Clear skies! Sort of!"],
		"messy": ["Bit of turbulence, lads!", "They've got us on their scopes. Evasive... walking!"],
		"lost": ["That was the mayday. We're the rescue.", "I've crashed harder than that. Up you get!"],
		"again": ["Another sortie! Nobody gets off!", "Refuelled! Well. I had a ration bar."],
	},
	# The 83rd's Miasma Company (Cast.MIASMA)
	"creed": {
		"open": ["Right. Who's with who?", "Well. That's what they tell us.", "Check the man next to you.", "Questions now, please. Not on the ramp.", "Count off. I want to hear all of you."],
		"clean": ["They're on time. Let's not be the ones who aren't.", "That's good news. I'll still have a look myself."],
		"messy": ["This sounds good. Stay in your pairs.", "It's loud in there. Get hold of somebody's strap."],
		"lost": ["Nobody gets brave. Stay with your man.", "I heard. Ours first. Then I'll want to know how."],
		"again": ["One more from Command. I did ask.", "Change of plan. I asked whose."],
	},
	"hex": {
		"open": ["I've got a good feeling, lads.", "Right, who've I not knocked on yet?", "There it is! That's our sign!", "Triangle's clean. Off we go, lads."],
		"clean": ["Smooth as you like. I never even crossed my fingers.", "All that luck and they've hardly used any. Come on!"],
		"messy": ["Bit of noise! That's good luck, noise.", "Well, that woke them up. Saves me knocking."],
		"lost": ["That's the bad luck out of the way. Our go.", "Heads in, lads. I'm doing everybody twice."],
		"again": ["Again! They know who's lucky!", "Another one! I said it was our day!"],
	},
	"litmus": {
		"open": ["Lids on, lads. Tighter than that.", "Everyone breathing? Good.", "Mind the jars, we're up.", "Quick sniff, lads, and then we're off."],
		"clean": ["Oh, that's come out nice and clear. Our turn.", "That's the good colour, that. On we go."],
		"messy": ["It bubbled over a bit. That's all right.", "So it went off early. They do that."],
		"lost": ["Jars away, lads. Masks where you can reach.", "Wrong colour, that. Fresh jar, start again."],
		"again": ["Don't breathe out yet, lads. One more.", "Another one? Good. I've got two empties left."],
	},
	"acrid": {
		"open": ["I'm first out. You know the rest.", "Right. I'm on the door.", "Behind me. Don't bunch up.", "If your seal's loose, say so now."],
		"clean": ["That was done properly. I'll tell them so after.", "Nobody rushed it. You can tell."],
		"messy": ["They made a mess of that. It still worked.", "So they know we're coming. They were going to."],
		"lost": ["I won't dress it up, they've lost that one. We go anyway.", "It's gone wrong. I'm still first, if that helps."],
		"again": ["One more. I'm tired as well.", "Command. They've found us another door."],
	},
	"moth": {
		"open": ["Right. Everybody got everything?", "Who's got cold hands? ...Just me, then.", "Wrap up, lads. It's draughty out.", "Don't leave anything on the seats."],
		"clean": ["Good lads. I'll find them something nice for that.", "Sounds like they packed properly. Did you?"],
		"messy": ["They got there. We'll pick up what they dropped.", "Bit of a racket. Somebody's left a door open."],
		"lost": ["Cold news, that. Come on, lads. Keep moving.", "Here. Everybody take a spare. We'll need them."],
		"again": ["Gloves back on, lads.", "No, keep it all on. We're off again."],
	},
	"flamsley": {
		"open": ["Anybody need a hand with a strap?", "Right, all together then.", "Visors down. Mind each other.", "Here we go. Nobody go quiet on me."],
		"clean": ["Lovely work, that. Let's not smudge it.", "They've left us a clean edge. Go and thank them after."],
		"messy": ["Bit of a splash, that. We'll tidy up.", "Nobody's cross with anybody. In we go."],
		"lost": ["They'll need a hand. Good thing it's us.", "Well, they tried. Be nice when we get there."],
		"again": ["One more coat, lads.", "Oh, they've got another for us."],
	},
}

const LONG := 88            # letters: he has to get it out before the picture moves on
const KEEPS := 40           # how many of the last things said nobody says again
const OWN_LINE := 0.4       # how often he says a whole line of his own

static var _said := []


## boss: the trooper who leads them. went: "clean", "messy", "lost", or
## "again" (Command sends the same men on). about: what it means for this job.
static func pick(boss: Dictionary, went: String, about: Array) -> String:
	var id := Cast.id_in(boss)
	var own: Dictionary = OWN.get(id if id != "" else String(boss.get("id", "")), {})
	if went != "again" and own.has(went) and randf() < OWN_LINE:
		return _fresh(own[went])
	var starts: Array = own.get(went if went == "again" else "open", [])
	if starts.is_empty():
		starts = ANY.again if went == "again" else ANY.open + ANY.get(went, [])
	if about.is_empty():
		return _fresh(starts)
	var rest := _fresh(about)
	var fit := starts.filter(func(l): return String(l).length() + 1 + rest.length() <= LONG)
	return "%s %s" % [_fresh(fit), rest] if not fit.is_empty() else rest


## One of these that hasn't been said lately (or the one said longest ago).
static func _fresh(from: Array) -> String:
	var left := from.filter(func(l): return not l in _said)
	var l: String = left.pick_random() if not left.is_empty() else from.reduce(func(a, b): return a if _said.find(a) < _said.find(b) else b)
	_said.erase(l)
	_said.append(l)
	if _said.size() > KEEPS:
		_said.pop_front()
	return l
