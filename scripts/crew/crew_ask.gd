class_name CrewAsk
extends RefCounted
## You stand in somebody's way (v0.205). Casper: "if you stand still for too
## long blocking someone they will start asking stuff like "Sir, sorry to be a
## pain but could you move?" "Sir, excuse me."" He stops before you, waits a
## moment, and asks; asks again if you're still there; and after that he goes
## the long way round, or somewhere else, if there is one. Out of his way in
## time, you get a thank you.
##
## CrewWalk says who's held up by you (`held_up`), CrewTalk has the box over
## his head. Like everything they say, a line that names a man or something
## that happened has an "after" (SoFar).

const FIRST := 2.4            # seconds he stands there before he asks
const AGAIN := [3.0, 4.5, 8.0, 15.0, 25.0]      # and again so long after he's said it
const PATIENT := 3            # times he asks before he looks for a long way round
const SHORT := 2.0            # metres further that he goes round you without a word
const THANKS := 0.75          # how often you get one

const ASK := [
	"Sir, excuse me.",
	"Sir, sorry to be a pain, but could you move?",
	"Excuse me, sir.",
	"Sorry, sir. Could I get past?",
	"Mind if I get by, sir?",
	"Sir? I just need to get through there.",
	"Sorry, sir. Just squeezing by. ...Not quite.",
	"Could you shift over a touch, sir?",
]
const STILL := [
	"Sir. You're still in the way, sir.",
	"One step to the left, sir. Either left.",
	"I can't get round you, sir. I've had a look.",
	"I can wait, sir. ...I can't wait long, sir.",
	"Are we guarding this bit, sir?",
	"It's just that you're standing where I'm going, sir.",
	"Sir? Sir. ...Sir.",
]
const LAST := [
	"Is this a test, sir?",
	"I'll just stand here too, then, sir.",
	"Sir. With respect. Shift.",
	"You've gone very quiet, sir. Do you need a medic?",
	"I'm going to be late, sir. I'm going to say it was you.",
	"I've started to like it here, sir.",
]
const ROUND := ["Not to worry, sir. I'll go round.", "Right. The long way it is.", "I'll find another way, sir. You stay there."]
const NEVER_MIND := ["Never mind, sir. It wasn't important.", "I've forgotten what I went for, sir. It's fine."]
const THANK := ["Thank you, sir.", "Much obliged, sir.", "Cheers, sir.", "There we go. Thank you, sir.", "Appreciate it, sir."]
const SAD := ["Excuse me, sir.", "Sorry, sir. Could I get by?"]
const HURT := ["Sir, if I stop now I won't get going again.", "Could I get past, sir? Slowly."]

## With something in his hands, or at the lift.
const CARRIES := {
	"tray": ["Hot stew, sir. Full bowl.", "Sir, this is hot, and I've only got the two hands.", "Could I get by, sir? It's going cold."],
	"haul": ["Heavy crate, sir. Very heavy crate.", "Sir. My arms are going, sir.", "Crate, sir. Could you...? Crate."],
	"sweep": ["Sir, you're standing in the pile.", "Could you lift your feet, sir? Both. And put them over there.", "I'm coming through here with a broom, sir. Slowly. But I'm coming."],
	"lift": ["Are you getting in or out, sir?", "Is this your floor, sir?"],
}

## [the first time, after that], in his own way (and the third time, for those
## who'd never say what the others do).
const OWN := {
	"minks": [["Sir. Could I get by? Thank you."], ["Sir, I've a headcount to do. You're one. Could you be one over there?"], ["I'll count you twice, then, sir."]],
	"rook": [["Sir. Move. ...Please."], ["I walk through droids, sir. I'd sooner walk round you."]],
	"tessek": [["Sir. You're in my line."], ["I can wait, sir. It's most of what I do."]],
	"vale": [["Commander. You are standing in my route."], ["Commander. I am now forty seconds behind. I have made a note of it."], ["Commander. I have had to start a new page."]],
	"chime": [["Oh! Sorry, sir! Could I just... sorry."], ["Sorry, sir. Me again. Same place. Sorry."]],
	"pike": [["Excuse me, sir. Medic coming through."], ["Can you move your legs, sir? ...That's not a medical question."]],
	"sully": [["Sir! Did you know you make a very good door?"], ["I'll just keep talking till you move, sir. I can do hours."], ["That's everything I know about doors, sir."]],
	"torque": [["'Scuse me, sir. Wide load."], ["I'm not built for squeezing, sir."]],
	"uro": [["Commander. If I may."], ["Sir. You're holding up the company. ...The company is me."], ["I can stand here all day, sir. I've done it for less."]],
	"crowe": [["Sir. I've only got the one walk in me today."], ["No rush, sir. I'm standing still. I like standing still."]],
	"finch": [["Morning, sir! Can I get by?"], ["I can see round you, sir! I just can't get round you!"]],
	"looker": [["Mind the paint, sir. Could you move a touch?"], ["I only just polished this side, sir. Please don't make me squeeze."]],
	"starrs": [["Sir, could you clear the channel? The one you're standing in."], ["Your move, sir. ...No, really."]],
	"plasma": [["Can I get by, sir? Something's beeping."], ["It was a small leak when I set off, sir."]],
	"halves": [["Half a step, sir. That's all I need."], ["And the other half, sir."]],
	"dumpling": [["Mmf. 'Scuse me, sir."], ["Sir, I can smell food, and you're in front of it."]],
}

var crew: CrewWalk
var _by := {}                 # id -> {t: seconds, n: how often he's asked, next, last: when, off: seconds since you last were, kind}
var _said := []               # the lines you've had lately, the last one at the end
var _you := Vector3.ZERO      # where you are, and how fast you get on
var _pace := 0.0


func _init(w: CrewWalk) -> void:
	crew = w


## This frame it's you he can't get past. what: what he's at ("lift", or "").
func held_up(m: CrewWalk.Man, delta: float, what := "") -> void:
	if not crew.room.walking or crew.room._ui_busy():
		return
	var d: Dictionary = _by.get_or_add(m.id, {"t": 0.0, "n": 0, "next": FIRST + randf_range(-0.3, 0.6), "off": 0.0, "last": 0.0, "kind": ""})
	d.off = 0.0
	d.kind = what
	# (if you're on the move he gives you a moment)
	if _pace < 0.5 and not crew.room._chat.speaking(m.id):
		d.t += delta
	if float(d.t) >= float(d.next):
		if crew.room._chat.ask_you(m.id, _line(m, d)):
			d.n += 1
			d.last = d.t
			d.next = float(d.t) + AGAIN[mini(d.n - 1, AGAIN.size() - 1)] * randf_range(0.9, 1.15)
		else:
			d.next = float(d.t) + 0.6      # (somebody's talking)


## Every frame, for those who can go on.
func tick(delta: float) -> void:
	# (how fast you get on, not how fast you'd like to: you may be walking on the spot against him)
	var you: Vector3 = crew.room._walk.pos
	_pace = lerpf(_pace, minf(3.0, you.distance_to(_you) / maxf(delta, 0.001)), 1.0 - exp(-8.0 * delta))
	_you = you
	for id in _by.keys():
		var d: Dictionary = _by[id]
		d.off += delta
		var m: CrewWalk.Man = crew.men.get(id)
		if m == null or m.rig == null or float(d.off) > 6.0:
			_by.erase(id)
		elif float(d.off) > 0.35 and (m.speed > 0.35 or m.job != null and not m.job.on_the_way):
			if int(d.n) > 0 and randf() < THANKS and Game.mourning() == "":
				crew.room._chat.ask_you(id, _pick(THANK))
			_by.erase(id)


## Is he still asking, and not yet looking for a long way round?
func patient(m: CrewWalk.Man) -> bool:
	return waits_for_you(m) and (int(_by[m.id].n) < PATIENT or float(_by[m.id].t) - float(_by[m.id].last) < 2.5)


func waits_for_you(m: CrewWalk.Man) -> bool:
	return _by.has(m.id) and float(_by[m.id].off) < 0.2


## He's had enough of it: he goes round, or somewhere else.
func gives_up(m: CrewWalk.Man, elsewhere := false) -> void:
	if waits_for_you(m) and int(_by[m.id].n) > 0 and Game.mourning() == "":
		crew.room._chat.ask_you(m.id, _pick(NEVER_MIND if elsewhere else ROUND))
	_by.erase(m.id)


func _line(m: CrewWalk.Man, d: Dictionary) -> String:
	var n := int(d.n)
	if Game.mourning() != "":
		return _pick(SAD)
	if crew.hurt(m.id) and n == 0:
		return _pick(HURT)
	var kind: String = d.kind
	if kind == "" and m.meal != null and m.meal.packed() and m.place.kind == "eat" and m.via.is_empty():
		kind = "tray"
	elif kind == "" and m.job != null:
		kind = m.job.kind
	if CARRIES.has(kind) and (n == 0 or randf() < 0.5):
		return _pick(CARRIES[kind])
	var lines: Array = ASK if n == 0 else (STILL if n < PATIENT - 1 else LAST)
	var own: Array = OWN.get(m.id, [])
	if own.size() == 3:
		lines = own[n] if n < 3 and (n > 0 or randf() < 0.7) else ASK.slice(0, 3)
	elif n < own.size() and randf() < 0.55:
		lines = own[n]
	return _pick(lines)


## One you haven't had lately.
func _pick(lines: Array) -> String:
	var fresh := lines.filter(func(l): return not l in _said)
	var it: String = fresh.pick_random() if not fresh.is_empty() else _said.filter(func(l): return l in lines)[0]
	_said.erase(it)
	_said.append(it)
	return it
