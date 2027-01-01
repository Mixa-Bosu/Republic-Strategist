class_name AlarmLines
extends RefCounted
## What one of them says as the lights go red (CrewAlarm): by what has happened
## ("space", "ship", "ground", "pirates"), or "any" of the first three.

const BY := {
	"minks": {"any": ["Stations. You all know where you stand.", "Here we go, sir. Everybody's where they should be. Nearly."],
		"ground": ["Boots on the ground, sir. Theirs, this time."], "ship": ["One of ours has company, sir."], "pirates": ["Pirates, sir. They're being very polite about it."]},
	"chime": {"any": ["Oh, that's a lot of red.", "Sir! That wasn't me. I didn't touch anything."],
		"space": ["Contacts, sir. I've stopped counting."], "ground": ["They're landing, sir. I can see the little dots."],
		"ship": ["They've found one of ours, sir."], "pirates": ["Somebody's hailing one of our ships, sir. He sounds very cheerful."]},
	"uro": {"any": ["Walk, don't run. Walk faster.", "Where I can count you, gentlemen. Thank you."], "pirates": ["Pirates. I've had worse neighbours, sir."]},
	"rook": {"any": ["About time.", "Finally. Something to shoot at."], "pirates": ["Pirates. Give me one corridor, sir."]},
	"tessek": {"any": ["Saw that coming.", "And it was such a nice, quiet watch."], "pirates": ["Pirates, sir. They never knock."]},
	"vale": {"any": ["This is not on the schedule, sir.", "Noted, sir. To the minute."], "pirates": ["There is a form for pirates, sir. I have several."]},
	"starrs": {"any": ["Every channel's talking at once, sir.", "I've got comms. Nobody breathe on it."], "pirates": ["I've got a pirate on two, sir. Sounds like he's eating."]},
	"pike": {"any": ["Clear the corridor. I'll want it.", "I'll get the beds ready. I'd like them back empty."], "ground": ["I'll want stretchers. Hope I won't."]},
	"sully": {"any": ["Did anyone else know the lights did that?", "I was in the middle of a story."]},
	"torque": {"any": ["Hangar's ready, sir. It's always ready.", "Mind the wet paint. All of you. Mind it."]},
	"plasma": {"any": ["Power's holding. Keep talking to it.", "Nobody switch anything on. Or off."]},
	"crowe": {"any": ["I'd only just sat down.", "I'm up, I'm up."]},
	"finch": {"any": ["Coming through, sir. Sorry. Coming through.", "That's us. That's us, isn't it?"]},
	"looker": {"any": ["Red. Of all the colours.", "How's the armour? Never mind. Later."]},
	"halves": {"any": ["I'm awake. I'm awake.", "Which shift is this?"]},
	"dumpling": {"any": ["Mmf. Now?", "I'll finish it on the way."]},
	"hunker": {"any": ["Engines are warm, sir. Just say where.", "Hold on to something, sir. Not that."], "pirates": ["Pirates, sir. I've outrun fatter ones."]},
}
const MEN := {
	"any": ["Coming past, sir.", "Is it a drill, sir? It's not a drill.", "Left at the lockers. Left. Got it.", "Excuse me, sir. Station.", "On my way, sir."],
	"ground": ["They've landed, sir. Heard it in the queue."],
	"pirates": ["Is it true, sir? Pirates?"]}
const SAD := ["On my way, sir.", "Stations, sir.", "Coming, sir."]

static var _said := {}         # id -> the last of them he said


static func pick(id: String, kind: String) -> String:
	if Game.mourning() != "":
		return SAD.pick_random()
	var own: Dictionary = MEN if Aboard.is_man(id) else BY.get(id, {})
	var some: Array = own.get(kind, []).duplicate()
	if kind != "pirates":
		some.append_array(own.get("any", []))
	some = some.filter(func(l): return l != _said.get(id, ""))
	if some.is_empty():
		return ""
	_said[id] = some.pick_random()
	return _said[id]
