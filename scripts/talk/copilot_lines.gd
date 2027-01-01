class_name CopilotLines
extends RefCounted
## What Hunker says while you sit in the seat beside him (PlayerCopilot). Most of
## it is a word over his shoulder that wants no answer. Now and then he brings
## something up, and if you turn to him he tells you the rest.
##
## {"after": ...} as in SoFar. {"now": ...} is how things are this minute, more
## than one with spaces between, "!" for "not":
##   space    the ship's in space, not down in the canyon
##   way      she's under way
##   fight    a battle's going on somewhere
##   told     he has told you about the seat

const FIRST := "That's Wick's. ...No, sir. Stay there."
const FIRST_KNOWN := "Knew you'd end up there, sir. Go on."      # (you've sat there already, in "Number four gun")
const SAD := "...Stay as long as you like, sir."
const HELLO := ["There you are, sir.", "Co-pilot's aboard. That's us official.", "Mind the armrest. It bites.", "Long day, sir? ...Sit. It's allowed.",
	{"now": "told", "say": "Budge up, Wick. We've got company."}]
const BYE := ["I'll keep it warm, sir.", "Any time, sir. It's not going anywhere. ...Well. It is. You know what I mean."]
const BYE_QUIET := "Good talk, sir."

const REMARKS := [
	"That amber one's been lit for a month, sir. I've grown fond of it.",
	"Put your feet up if you want, sir. Everyone does. It's why that panel's bent.",
	"She's holding herself steady. I'm only here for the look of it.",
	"People pay good money for a view like this. They don't get shot at, mind.",
	"Quietest seat on the ship, that. I talk, of course. But round that, it's quiet.",
	"If you nod off, sir, I won't tell anyone. I'll tell one person.",
	"Flying's mostly sitting down, sir. You're a natural.",
	"Hear that? ...No. Me neither. Lovely.",
	"There's half a biscuit down the side of that seat somewhere. I'd leave it.",
	"The seat suits you, sir.",
	"I had a list of things to check. I sat down, and it passed.",
	"You can dry socks on that panel, sir. Vale doesn't know.",
	"Can't smell a thing in this helmet. People think I'm being polite.",
	"I've got a joke, sir, but it's a long one. I'm saving it for a day you can't get up.",
	"I fly better with somebody sat there. It's having a witness.",
	"You don't have to say anything, sir. That's the best thing about it up here.",
	"She's a good ship. Don't tell her I said so, she'll want paint.",
	"I keep checking the mirrors. We haven't got mirrors.",
	{"now": "space !fight", "say": "Nothing on the scope. I like it when there's nothing on the scope."},
	{"now": "space told", "say": "I used to count them. The stars. Got to four hundred once, and Wick coughed."},
	{"now": "space", "say": "She drifts left when nobody's looking. I've stopped taking it personally."},
	{"now": "space", "say": "Every one of those is somebody's morning, sir. Somebody out there's late for work."},
	{"now": "way", "say": "We're on our way, sir. Nothing to do now but get there."},
	{"now": "!space", "say": "She doesn't like being on the ground. Look at her. Sulking."},
	{"now": "!space", "say": "It's a good canyon, this. I only scraped it the once."},
	{"now": "space fight", "say": "There's a fight on, sir. I'm not rushing you. She's warmed up, that's all."},
	{"after": "won", "now": "space !fight", "say": "I had the last one on the radio, sir. I cheered. There's nobody up here, so I did it twice."},
	{"after": "hurt", "now": "space", "say": "We've got men hurt, sir. I'm taking the corners slowly."},
	{"after": "mended", "say": "The Emberwake called in, sir. All shields up. I made them say it twice."},
]

## What he brings up. `open` is the word over his shoulder, `say` the rest of it,
## and `you` your answers, with what he says to each.
const TALKS := [
	{"id": "first_cockpit", "open": "You know what I did, the first time they let me sit in one of these?",
		"say": ["I broke it, sir.", "They said, \"Touch nothing.\" So I sat on my hands. And I leaned back, and there went the canopy. Clean off. Across the hangar.",
			"It was only the trainer. It had cost more than my whole class."],
		"you": [["\"What did they do?\"", ["Put me on mops for a month, sir. Then they ran short of pilots."]],
			["\"And the canopy?\"", ["Still up in the roof, last I heard. They painted round it."]]]},
	{"id": "pick_a_star", "now": "space", "open": "Pick a star, sir. Any one.",
		"say": ["Don't tell me which. Got it? Good. Now look at the panel. And look back.", "You've lost it, haven't you? That's navigation, sir. That's the whole job."],
		"you": [["\"I've still got it.\"", ["Which one? ...There?", "That's a thumbprint, sir. I think it's mine."]],
			["\"How do you do it, then?\"", ["The computer does it. I sit here and look like I'm checking.", "That's between us, sir. I've got a name to keep up."]]]},
	{"id": "steady_hands", "open": "Look at that. Steady as a rock.",
		"say": ["*He holds one hand out flat over the dash. It doesn't move.", "They're always like that up here. Then I go down and pick up a cup of caf, and half of it's on my knees.",
			"A medic told me it's only your body reading the report late."],
		"you": [["\"Does it pass?\"", ["Takes an hour or so, sir. I tell the lads it's the engines.", "They all say, \"Oh, yes. I get that. The engines.\""]],
			["\"Mine do that.\"", ["I know they do, sir. I've seen you hold a cup.", "Nobody's ever going to mention it. ...I just did. Sorry."]]]},
	{"id": "worst_passenger", "open": "I've been working out who's the worst passenger I ever had.",
		"say": ["It's a general, sir. Not you. He sat behind me with a stopwatch.", "He'd say, \"That was late.\" I'd say, \"That was a mountain, sir.\""],
		"you": [["\"What happened to him?\"", ["He got off, sir. We all waved.", "He timed it."]],
			["\"And the best?\"", ["Forty men, all asleep. Straight off the line, still in the mud. Not one of them strapped in right.", "I flew like I was carrying a full cup. Two hours, sir, and I didn't wake one."]],
			["\"Am I on the list?\"", ["You don't press things, sir. That puts you in the top three."]]]},
	{"id": "after_the_war", "open": "What'll you do, sir? After.",
		"say": ["After the war. Nobody ever asks that. I thought somebody ought to.", "I'm getting a freighter. Small one. Fruit, mostly. Nobody shoots at fruit."],
		"you": [["\"You'd be bored.\"", ["I'd be bored out of my mind, sir. Every day. I'd get up, and nothing would happen.", "...That's the dream, that is."]],
			["\"Need a co-pilot?\"", ["You? You can't cook, you can't sing, and you sit there saying nothing.", "...You'd do, sir."]],
			["\"I don't know.\"", ["No. Nor did I, till I thought of the fruit.", "It'll come to you, sir."]]]},
	{"id": "heights", "open": "I'm scared of heights, you know.",
		"say": ["Ladders, mostly. There was a tooka up on the wing of a gunship once, and I went up to get it. Twelve rungs.", "It got bored and came down by itself. I was still up there."],
		"you": [["\"You fly a frigate.\"", ["That's different, sir. There's a floor."]],
			["\"How did you get down?\"", ["Two lads came with a cargo lift. They saluted, sir. All the way down."]]]},
	{"id": "sleeps_here", "open": "I sleep better up here than in my bunk. Don't tell Minks.",
		"say": ["It's a good bunk. It doesn't hum, that's all.", "Half the ship comes up, sooner or later. They look out of the window, they ask me if that light's meant to be on, and they go down again.",
			"You're the first one who sat down."],
		"you": [["\"What do you tell them?\"", ["I say the light's fine, sir. It isn't the light they came about."]],
			["\"I came for the view.\"", ["It's a good one, isn't it? I have it changed every week."]]]},
	{"id": "two_notes", "open": "Listen to the engines, sir. There's two notes in it.",
		"say": ["Left one's flat. Hear it? Once it goes sharp, I know about it before the panel does.", "I woke up one night because they were both in tune. One of them had stopped."],
		"you": [["\"Can't Bell fix it?\"", ["He offered. I said, leave it. I wouldn't know her."]],
			["\"I can't hear it.\"", ["Give it a month, sir. Then you'll never stop."]]]},
	{"id": "four_words", "now": "told", "open": "Quietest week I ever had up here, Wick had a sore throat.",
		"say": ["Six days, sir, and four words. Two of them were \"left\".", "The other two were \"nice flying\". He'd been saving his voice the whole way, and that's what he spent it on."],
		"you": [["\"High praise.\"", ["I didn't know what to do with it. I hit a lamp, sir. In the hangar. At walking pace."]],
			["\"You miss him.\"", ["Every time I say something funny, sir.", "...So, most of the day."]]]},
	{"id": "his_mug", "now": "told", "open": "That's his mug in the holder, sir. You can move it.",
		"say": ["It's clean. I wash it. He never did. He said it's bad luck to wash a pilot's mug.", "So now there's two of us who don't listen."],
		"you": [["\"It can stay there.\"", ["Yes, sir.", "...I was hoping you'd say that."]],
			["\"Would he mind me sitting here?\"", ["He'd get up for you, sir. And then he'd stand behind you the whole way, and breathe."]]]},
	{"id": "short_joke", "now": "told", "open": "I've got a new joke, sir. It's only the one line.",
		"say": ["Two battle droids walk into a bulkhead.", "...", "That's it. They just walk into it."],
		"you": [["*Laugh.", ["HA! There it is! Thank you, sir!", "I've told that to the whole ship. You're the first one who didn't ask if I was all right."]],
			["*Say nothing.", ["*He waits. He waits a bit longer.", "That's just what he did. Same face and everything.", "You do suit that seat, sir."]]]},
	{"id": "still_here", "after": "fire", "open": "There's five of us left, you know. Off number four gun.",
		"say": ["Four, and me. They split us up, so they're all over the place. One of them's a cook.", "Every so often a message comes round. It just says, \"Still here.\""],
		"you": [["\"What do you write back?\"", ["\"Still here.\"", "I was late with it once. I had four messages by supper."]],
			["\"Only five?\"", ["Five's a lot, sir. You ask round this ship. There's men on it with nobody to write to."]]]},
	{"id": "the_lad", "after": "lift", "open": "He sat there once, sir. Your pilot. The lad.",
		"say": ["He had my book on his knees. He asked whose seat it was, and I said it was nobody's. I was busy.", "He said, \"It's somebody's seat, Sergeant.\" And he moved the mug over, so he wouldn't knock it."],
		"you": [["\"He was right.\"", ["He was, sir. He was right about most things. It was very annoying."]],
			["*Look at the stars for a while.", ["*He looks at them too.", "...Yeah."]]]},
	{"id": "port_green", "after": "mended", "open": "I looked her up again last night. The Emberwake.",
		"say": ["I don't have to. I know where she is. I only like the bit where it says \"Port shields: green\".", "It's one word, sir. But it's a good word."],
		"you": [["\"She's lucky to have you.\"", ["She did the hard part, sir. I only brought the wire."]],
			["\"Show me.\"", ["*He turns the little screen round for you. It says green.", "See that? ...I'll leave it on a minute."]]]},
]

const MORE := ["\"Something else...\"", "!talk>", 0]

## Lines of his other talks that go by the seat being empty, and how they go
## with you in it.
const SAT := {
	"*Hunker's boots are up on the dash. They come down fast when he sees you.": "*Hunker takes his eyes off the glass and looks across at you.",
	"*His hand rests on the back of the empty seat beside him.": "*He nods at the seat you're in.",
	"*He pats the seat, twice.": "*He leans over and pats the arm of your seat, twice.",
	"Keeping it warm for him. Just in case.": "Somebody's got to keep it warm for him. Just in case.",
	"*Sit down in the other seat.": "*Stay where you are.",
	"That's Wick's chair.": "*He looks at Wick's chair, and at you in it.",
	"...No, stay there. He'd want you to hear this one.": "He'd want you to hear this one.",
	"HA! I knew you'd ask. Sit down. No, not there, that's Wick's. There.": "HA! I knew you'd ask. Get comfortable, sir.",
}
## And once you've sat there, and stand before him again.
const SAT_ONCE := {
	"That's Wick's chair.": "You know whose chair that is.",
	"...No, stay there. He'd want you to hear this one.": "He'd want you to hear this one.",
	"HA! I knew you'd ask. Sit down. No, not there, that's Wick's. There.": "HA! I knew you'd ask. Sit down. You know where.",
}


## The first time you sit down there.
static func first() -> String:
	return FIRST_KNOWN if SoFar.has("fire") else FIRST


static func hello() -> String:
	return String(Casual.pick("seat_hello", [], _open(HELLO))[0])


## You get up. talked: was there a talk?
static func bye(talked: bool) -> String:
	return BYE_QUIET if not talked and randf() < 0.5 else String(Casual.pick("seat_bye", [], _open(BYE))[0])


## A word he wants no answer to, none of them twice till you've had them all.
static func remark() -> String:
	var lines := _open(REMARKS)
	var news := _open(REMARKS.filter(func(l): return l is Dictionary and l.has("after") or l is Dictionary and l.now in ["way", "space fight"]))
	return String(Casual.pick("seat", news, lines.filter(func(l): return not l in news))[0])


static func _open(lines: Array) -> Array:
	return lines.filter(_can).map(func(l): return [l.say if l is Dictionary else l])


## May this line, or this talk, be said now?
static func _can(l: Variant) -> bool:
	var words := []
	if l is Dictionary:
		if not SoFar.has(String(l.get("after", ""))) or not now(String(l.get("now", ""))):
			return false
		words = said(l)
	else:
		words = [l]
	return SoFar.fits(words) and CrewTalk._names_known({"say": words, "after": String(l.get("after", "")) if l is Dictionary else ""})


## All the words of it.
static func said(l: Dictionary) -> Array:
	var out := [l.open] if l.has("open") else []
	out.append_array(l.say if l.say is Array else [l.say])
	for y in l.get("you", []):
		out.append(y[0])
		out.append_array(y[1])
	return out


static func now(what: String) -> bool:
	for w in what.split(" ", false):
		if _is(w.trim_prefix("!")) == w.begins_with("!"):
			return false
	return true


static func _is(what: String) -> bool:
	match what:
		"space":
			return not Prologue.step() in ["outpost", "foothold", "runner", "skies"]
		"way":
			var ship := Game.mixoo_ship()
			return not ship.is_empty() and Game.in_transit(ship)
		"fight":
			return not Game.battles.is_empty()
		"told":
			return (Game.story.get("done", {}) as Dictionary).has("hunker_seat")
	push_error("CopilotLines: nothing is called \"%s\"" % what)
	return true


# ---------------------------------------------------------------- what he brings up

## One you haven't heard, {} if there's none. state: what you've heard, and what
## he has brought up already (those come last).
static func next_talk(state: Dictionary) -> Dictionary:
	var heard: Array = state.get_or_add("heard", [])
	var tried: Array = state.get_or_add("tried", [])
	var left := TALKS.filter(func(x): return not heard.has(x.id) and _can(x))
	if left.is_empty():
		return {}
	var fresh := left.filter(func(x): return not tried.has(x.id))
	if fresh.is_empty():
		for x in left:
			tried.erase(x.id)
		fresh = left
	return fresh.pick_random()


## As the text box plays it. brought_up: you've heard how it begins. (A chat
## like any other: Casual's +1, and no more.)
static func nodes(it: Dictionary, brought_up: bool) -> Dictionary:
	var out := ["*Watch the stars." if now("space") else "*Sit back.", "", 0]
	var opts := []
	var all := {"start": {"say": ([] if brought_up else [it.open]) + it.say, "casual": true, "opts": opts}}
	for i in it.you.size():
		opts.append([it.you[i][0], "a%d" % i, 0])
		all["a%d" % i] = {"say": it.you[i][1], "opts": [out, MORE]}
	return {"id": "chat", "title": "", "nodes": all}


## Another talk of his, if the seat he talks about has you in it (or had).
static func swapped(talk: Dictionary) -> Dictionary:
	var by: Dictionary = SAT if PlayerCopilot.taken else (SAT_ONCE if Game.story.get("copilot", {}).has("sat") else {})
	if by.is_empty():
		return talk
	var out := talk.duplicate(true)
	for n: Dictionary in out.get("nodes", {}).values():
		n.say = (n.get("say", []) as Array).map(func(l): return by.get(l, l))
		for o in n.get("opts", []):
			o[0] = by.get(o[0], o[0])
	return out
