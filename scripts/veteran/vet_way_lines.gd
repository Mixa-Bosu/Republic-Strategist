class_name VetWayLines
extends RefCounted
## What each of them says when you go up to him and talk to him, on the way
## from the ramp to 1140, by who he is (VetLines.kind). The place puts them on:
##
##   [do chat pad|low|lane|street|court]      (vet_port.gd, through LiveTalk.chat)
##
## The pilot's are here too; he stays with the shuttle.

const PILOT := ["Go on, sir. I'll be here. I'm always here.", "If it goes wrong I'm coming down that street. I've told her already.", "She's listening. Mind what you say about the landing."]

const LINES := {
	"bell": {
		"pad": ["That's the wrong hose on that tank. ...Not our tank. I know.", "Somebody's cut that fence and never come back to mend it. Shocking."],
		"low": ["One of them squeaks. The one by the tanks. It wants oil.", "Shh. ...Left knee. Hear it?"],
		"lane": ["Whole city's comms go through that box back there. One spanner, sir. One.", "I'm not touching anything. Look. Hands."],
		"street": ["Water's off, lamps are buzzing, that drain's blocked. They don't need liberating, they need a plumber.", "I could have that tap running before curfew."],
		"court": ["Good doors, these. Somebody still oils the hinges."],
	},
	"halves": {
		"pad": ["This cloak's got a name in it. ...I'm not going to read it. Is that all right, if I don't read it?", "I'm behind you. I'll say if I'm not."],
		"low": ["Now? ...Not now. Right.", "I'm being quiet. Is this quiet?"],
		"lane": ["We did it. Did we do it? ...Was that all of it?", "I counted my steps. I got to forty and lost it."],
		"street": ["They're all looking at the ground. I thought it was me.", "Is it rude, walking past? It feels rude."],
		"court": ["Is it odd ones on that side? It's always odd ones on one side."],
	},
	"dumpling": {
		"pad": ["This cloak smells of soup, sir. I'm not complaining.", "Quiet's fine. My stomach's not been told."],
		"low": ["When I wave, sir. I'll wave big.", "Shh. ...That was my stomach."],
		"lane": ["Somebody's frying onions. Second floor. I'm only mentioning it."],
		"street": ["It's ginger, that. And something with a shell.", "People are thin here. You notice that."],
		"court": ["Smell that? Every one of these is having their tea."],
	},
	"new": {
		"pad": ["Do I crouch the whole time, sir? Or just when they're looking?", "They're a lot taller than on the range."],
		"low": ["My heart's louder than my boots, sir.", "I'm watching it. It isn't watching me."],
		"lane": ["That was the best thing I've ever done. Sorry. Quietly."],
		"street": ["Everybody's got a different face, sir.", "That lady looked at me. I looked at the wall. Was that right?"],
		"court": ["People live in all of these? All the way up?"],
	},
	"old": {
		"pad": ["Slow is quick, sir. You know that.", "They look where they're walking. Remember that and you'll get old."],
		"low": ["Wait. Let it turn.", "No hurry. They never look up."],
		"lane": ["I came in like this on Jabiim. It rained."],
		"street": ["Wear it like it's cold, and look at your boots.", "It used to be a loud place, this. I've seen a picture."],
		"court": ["If it was me, I'd live at the far end. By the way out."],
	},
	"joker": {
		"pad": ["If anybody asks, I'm a small tent.", "Three droids, one torch, no plan. I feel at home."],
		"low": ["If it comes over here I'm selling it a cloak.", "Shh. I'm a small tent."],
		"lane": ["Best street so far. No droids, no lights, smells of cabbage."],
		"street": ["Nobody's laughing. I'm not even trying yet.", "I waved at a child. He waved back. That's our cover gone."],
		"court": ["I bet there's a lift. I bet it's broken."],
	},
}


static func of(role: String, moment: String) -> String:
	if role == "pilot":
		return " | ".join(PILOT)
	return " | ".join((LINES.get(VetLines.kind(role), {}) as Dictionary).get(moment, []))
