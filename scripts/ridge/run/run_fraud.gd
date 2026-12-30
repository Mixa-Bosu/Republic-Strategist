class_name RunFraud
extends RefCounted
## The trooper round the second corner: no mud on him, and he waves. What he is
## and how he moves is RunDisguise's; this is what goes on between him and Rook,
## up to the rifle that is Rook's from there on.

const TILE := Vector2i(54, 30)
const NEAR := 8.5                 ## metres: Rook speaks to him from here
const CLOSE := 1.75               ## ... and so near it doesn't go on with the act

var part: RunPart
var it: RunDisguise
var step := 0                     ## how far the talk has got
var _t := 0.0
var _taken := true


static func new_one(p: RunPart) -> RunFraud:
	var f := RunFraud.new()
	f.part = p
	return f


## there: he hasn't been met yet.
func enters(there: bool) -> void:
	it = null
	step = 0
	_t = 0.0
	_taken = not there
	if not there:
		part.fists.lower()
		part.fists.takes_spade(false)
		return
	part.fists.takes_spade()
	part.fists.raise()
	# (he's there again with that rifle, even if Rook had shot him)
	part._shot.erase("fraud")
	var s := part.squad("fraud", [])
	it = part.put(s, "fraud", part.place.mid(TILE), -90.0) as RunDisguise
	s.done.connect(_is_down)
	part.use(it.pos, "Take the rifle", _takes, func() -> bool: return not _taken and step >= 20 and it != null and it.rifle != null, 1.8)


func tick(dt: float) -> void:
	_t += dt
	if it == null:
		return
	if it.rifle != null:
		for u: Dictionary in part.uses:
			if u.text == "Take the rifle":
				u.at = it.rifle.global_position + Vector3.UP * 0.05
	if not it.acts():
		return
	var d := it.far()
	if step > 0 and step < 8 and d < CLOSE:
		_next(8)
	match step:
		0:
			if d < NEAR and part.place.sees(it.pos + Vector3.UP * 1.6, part.you.head()):
				part.say("rook", "Friendly.")
				_next(1)
		1:
			if _t > 1.0:
				it.turns_to(it._to_foe())
				_next(2)
		2:
			if it.mode == RunDisguise.FACES and _t > RunDisguise.TURN + 0.35:
				it.waves()
				_next(3)
		3:
			if _t > RunDisguise.WAVE + 0.3:
				part.say("rook", "Is command still there?")
				_next(4)
		4:
			if _t > 1.9:
				it.waves()
				_next(5)
		5:
			if _t > RunDisguise.WAVE + 0.5:
				part.say("rook", "Where's your mud?")
				_next(6)
		6:
			if _t > 1.7:
				_next(8)
		8:
			it.looks_away()
			Sfx.play_from("servo_turn", part.place, it.pos + Vector3.UP * 1.7, 0.0, 0.03, 0.9)
			part.after(1.15, func() -> void:
				if it != null and it.acts():
					Sfx.play_from("servo_turn", part.place, it.pos + Vector3.UP * 1.7, 2.0, 0.03, 0.8))
			_next(9)
		9:
			if _t > 3.0 or _t > 1.4 and d < CLOSE * 0.8:
				it.bares()
				_next(10)


func _next(n: int) -> void:
	step = n
	_t = 0.0


func _is_down() -> void:
	_next(20)
	part.after(1.9, func() -> void: part.say("rook", "That's our armour."))


func _takes() -> void:
	_taken = true
	it.rifle.visible = false
	Sfx.play("rifle_check", -4.0, 0.05)
	part.fists.lower()
	part.fists.takes_spade(false)
	part.rifle = "dc15s"
	part.left = 30
	part.packs = maxi(part.packs, 3)
	part.hands.show_gun("dc15s")
	RunStory.put("rifle", true)
	if part.mate != null:
		part.mate.fires = RunMate.FREE
	part.mark("rifle")
	part.after(1.3, func() -> void:
		part.say("rook", "...Why's it wearing our armour?")
		if part.mate != null and part.mate.here():
			part.say("epsilon", "So that's where it went."))
	part.after(5.0, func() -> void: part.goal("Clear the trench"))
