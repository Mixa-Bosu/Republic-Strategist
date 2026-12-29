class_name FlightHelp
extends RefCounted
## Your wing pilot in trouble. With more droids about than the two of you can
## watch, there is a chance every few seconds that one gets behind him. He
## calls you, flies circles till you have shot it off him, and has to go home
## if nobody comes. FlightPart asks it for a frame, FlightWorld flies it
## (chase_mate, mate_flees).

const MANY := 3                      ## droids awake: from here on it can happen
const EVERY := 4.0                   ## seconds between two throws of the dice
const CHANCE := 0.022                ## ... and the chance for each droid over one
const REST := 25.0                   ## seconds he has to himself after one
const MOST := 2                      ## times in one sortie
const REMINDS := 14.0                ## seconds after his call he says it again, if he isn't half shot up before
const COMES := 9.0                   ## seconds a droid has to get behind him

const CALLS := ["One on my tail, sir! I'm %s!", "I can't shake this one, sir! I'm %s!", "Get him off me, sir! I'm %s!", "This one won't let go, sir! I'm %s!", "Sir, I need a hand! I'm %s!"]
const STILL := ["Still on me, sir!", "I can't hold him off much longer, sir!", "She's taking a beating, sir!", "Any time now, sir!"]
const FREE := ["He's gone! Thank you, sir.", "Clear! I owe you one, sir.", "That did it! Back with you, sir.", "I can breathe again. Nice shooting, sir."]
const LOST := ["Couldn't shake him, sir. I'm hit. Going home.", "She's had it, sir. I'm heading home."]

var part: FlightPart
var w: FlightWorld
var lines := {"call": CALLS, "still": STILL, "free": FREE, "lost": LOST}
var by_chance := true                ## false: only when somebody asks for it with call_him()
var times := 0
var saved := 0
var called := false                  ## he has called and it isn't over
var _dice := 6.0
var _t := 0.0
var _warned := false
var _asked := false                  ## our prompt is up


func _init(p: FlightPart) -> void:
	part = p
	w = p.w
	w.mate_freed.connect(_free)


func frame(dt: float) -> void:
	if w.tail == null:
		_dice -= dt
		if _dice < 0.0:
			_dice = EVERY
			if by_chance and times < MOST and w.awake() >= MANY and randf() < CHANCE * (w.awake() - 1):
				call_him()
		return
	_t += dt
	if not called:
		if w.behind_mate():
			_calls()
		elif _t > COMES:
			w.call_off()
		return
	if not _warned and (w.mate.hp < w.tail.bite * FlightWorld.TAIL_HITS * 0.5 or _t > REMINDS):
		_warned = true
		part.mate_says(part._fresh("still", lines.still), true)
	_shows(w.target != w.tail and not part.near_bay())


## A droid goes for him, if there is one that can.
func call_him() -> bool:
	_t = 0.0
	return w.chase_mate()


func _calls() -> void:
	called = true
	_asked = true                        # (whatever prompt was up before goes)
	_t = 0.0
	_warned = false
	times += 1
	w.mate_flees()
	var s: String = part._fresh("call", lines.call)
	part.mate_says(s % part.side_of(w.mate.pos) if s.contains("%s") else s, true)
	part.hud.aside("Optional: Help %s" % w.mate.tag)


func _shows(on: bool) -> void:
	if on:
		part.hud.prompt("F", "Help %s" % w.mate.tag)
	elif _asked and not part.near_bay():
		part.hud.prompt()
	_asked = on


func _free() -> void:
	saved += 1
	_over()
	part.mate_says(part._fresh("free", lines.free), true)


## He was hit too often: he goes home. What he says about it.
func lost() -> String:
	_over()
	return part._fresh("lost", lines.lost)


func _over() -> void:
	called = false
	_dice = REST
	_shows(false)
	part.hud.aside()
