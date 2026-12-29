class_name RangeLines
extends RefCounted
## What the men say at the firing range (v0.237): about your round of twenty
## ("all", "high", "middle", "low", and "beat" when it's better than their own
## best), and about theirs ("full" for all twenty, "done", "bad", "better"). "words|joke": somebody else
## there may chuckle at it.

const OF := {
	"sully": {
		"all": ["Twenty. That makes two of us, sir.", "Told you it could be done."],
		"high": ["Nice shooting, sir.", "Clean. Really clean, sir."],
		"middle": ["You're pulling left, sir. A little.", "Breathe out first, sir. Then squeeze."],
		"low": ["The droids are the ones with the long faces, sir.|joke", "Try holding it still, sir. ...Stiller."],
		"full": ["All of them. Again.", "That's twenty. Somebody tell Cider."],
		"done": ["Close. I had a hair on my visor.", "Not my best. Nobody saw that."],
		"bad": ["The sight's off. It is.", "I sneezed."],
		"better": ["New best!"],
	},
	"rook": {
		"all": ["All twenty. Good.", "...Twenty. Sir."],
		"high": ["Good.", "That'll do, sir."],
		"middle": ["Again.", "Slower, sir. They're on rails."],
		"low": ["Again, sir. All twenty.", "You're thinking about it. Don't."],
		"beat": ["...Again. Both of us.", "Enjoy it, sir."],
		"full": ["Clear.", "Twenty."],
		"done": ["Done.", "I know which ones."],
		"bad": ["No.", "Load it again."],
		"better": ["Hm. Good."],
	},
	"pike": {
		"all": ["Not one left standing, sir. Drink some water."],
		"high": ["Steady hands, sir. I could use you in the medbay.", "Very neat, sir."],
		"middle": ["Shoulders down, sir. You'll feel it tomorrow.", "Nobody's hurt. That's a good round, sir."],
		"low": ["Are your eyes all right, sir? I'll have a look later.", "I've seen worse, sir. I've treated worse."],
		"beat": ["Better than mine, sir. I'll stick to bandages."],
		"done": ["I only shoot so I can stay near them.", "Not bad for a medic."],
		"bad": ["I patch holes. I don't make them.|joke"],
		"better": ["Did somebody write that down?"],
	},
	"dumpling": {
		"all": ["You got all of them, sir!", "I counted twenty! Is that all of them?"],
		"high": ["How do you do that, sir?", "I stopped counting, sir. I ran out of fingers."],
		"middle": ["That's more than I get, sir. In a week.", "I like it when the heads come off, sir."],
		"low": ["That was my score, sir!|joke", "It's hard, isn't it, sir?"],
		"beat": ["Everybody beats me, sir. It's fine."],
		"done": ["I hit one! Which one was it?", "Do they give you lunch after this?"],
		"bad": ["They moved, sir.", "I hit the wall every time."],
		"better": ["That's more than last time! Did anybody count?"],
	},
	"crowe": {
		"all": ["All right, that's showing off, sir."],
		"high": ["Hardly a scratch on the walls, sir.", "I'd follow that, sir."],
		"middle": ["Good enough for a real one, sir.", "Half of them would've run by then."],
		"low": ["Walls are down, sir. Well done.|joke", "My first one looked like that, sir."],
		"beat": ["There goes my spot, sir."],
		"done": ["My knees did most of that.", "Not bad. Not good."],
		"bad": ["Blame the gun. I do."],
		"better": ["Still got it."],
	},
	"finch": {
		"all": ["Twenty! Did you see that? That was twenty!"],
		"high": ["Did you see that? Did you see that, sir?", "Do it left-handed, sir!"],
		"middle": ["Faster, sir! Don't aim so much!", "I shoot twice as many, sir. Shots, I mean."],
		"low": ["More shots, sir. That's what I do.", "Can't miss if you never stop, sir."],
		"beat": ["What? No. Again. Again, sir!"],
		"done": ["Fastest round today. Somebody time me.", "I hit so many things."],
		"bad": ["They're too slow. It puts me off."],
		"better": ["Best one ever!"],
	},
	"looker": {
		"all": ["Twenty. Even I'd clap, sir."],
		"high": ["Now that's shooting, sir.", "You make it look good, sir."],
		"middle": ["Chin up, sir. It helps.", "Decent, sir. Decent."],
		"low": ["We'll say the lights were off, sir.", "Nobody saw that, sir. Except us.|joke"],
		"beat": ["I was holding back, sir."],
		"done": ["And that's how it's done.", "Not even warm."],
		"bad": ["The visor's dirty."],
		"better": ["Write my name bigger."],
	},
	"halves": {
		"all": ["Twenty droids, one sir."],
		"high": ["I'm sweeping that up, am I, sir?", "Not many got away, sir."],
		"middle": ["Half and half, sir. My kind of score.|joke", "That's a fair round, sir."],
		"low": ["Less to sweep up, sir.", "The other half got away, sir."],
		"beat": ["That's my whole week, sir."],
		"done": ["About half.", "Close to half. I'll take it."],
		"bad": ["Under half. That's just embarrassing."],
		"better": ["More than half! Look at that."],
	},
}


static func has(id: String, what: String) -> bool:
	return (OF.get(id, {}) as Dictionary).has(what)


## One of his for that, not the one he said last. "" if he has none.
static func of(id: String, what: String, last := "") -> String:
	var some: Array = (OF.get(id, {}) as Dictionary).get(what, [])
	var others := some.filter(func(l): return l != last)
	return "" if some.is_empty() else (others if not others.is_empty() else some).pick_random()
