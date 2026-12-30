class_name RunReport
extends RunPart
## The report at command, where Rook's run ends. He comes down the steps out of
## the grey light, his helmet comes off, and he tells the captain where he has
## been: as much of it as he found out on the way (RunStory). Because of that
## the captain has the guns fire on the plain. Rook hands over the sergeant's
## paper, and goes back out with the medic.
##
## One can walk about and look at things all the while. The room is RunCommand,
## the men in it are RunStaff, the guns and the droids RunGuns.
##
## begin() needs nothing. result: {how: "won"}

const MUSIC := "hiraeth"
const MUSIC_DB := -21.0
const GAP := 0.16                ## seconds between one line and the next
const START := Vector3(0.85, 0.0, 5.55)
const IN := 1.22                 ## this far down (z) he is in the room
const GIVES_AT := [Vector2(-0.58, -2.06), Vector2(1.36, -1.98)]      ## where he stands to hand the paper over: on the side he comes from
const LEAVES_AT := 1.02          ## and this near the door he goes
const SLOW := 0.40               ## how fast he walks when it isn't you who walks him (of his pace)

enum {OUTSIDE, TALK, GUNS, PAPER, LATER, LEAVES}

## What he tells the captain, in this order, two of them at most.
const FOUND := [
	["last", "The sentry let them in, sir. The ones in our armour."],
	["first", "The sentry heard them under the floor, sir. They told him it was the pumps."],
	["pad", "Somebody kept cutting the wire, sir. They'd mended it twice."],
	["scrap", "One of them had pinned a note to his ladder, sir. He was going up first."],
	["door", "They had beds ready for us, sir. The stove was still on."],
]

var room: RunCommand
var staff: RunStaff
var guns: RunGuns
var helmet: RunHelmet
var doing := OUTSIDE
var _lines: Array = []           # what is still to be said and done, in turn
var _pause := 0.0
var _waits := 0.0                # seconds he has waited for somebody by now
var _led := {}                   # where he goes by himself: {to: Vector2, look: Callable}
var _turn_v := Vector2.ZERO
var _since := 0.0                # seconds since the guns began
var _holds := 0.0                # his hand with the paper: 0 down, 1 held out
var _holds_to := 0.0
var _paper: RunWetSheet
var _opens := 0.0                # how far the captain has it open


func set_up(called := "run_command", w := []) -> void:
	super(called, w)


func _lay() -> void:
	room = place as RunCommand
	guns = RunGuns.new(self)
	helmet = RunHelmet.for_man("rook")
	add_child(helmet)


func _enters(_at: String) -> void:
	rifle = ""
	bombs = 0
	hands.visible = false
	hands.bare = false
	doing = OUTSIDE
	walk.pos = Vector3(START.x, room.lie(START.x, START.z), START.z)
	walk.yaw = 0.0
	walk.pitch = -0.06
	staff = RunStaff.new(self, RunStory.with_epsilon())
	_paper = RunWetSheet.new()
	_paper.visible = false
	room.add_child(_paper)
	staff.things.paper = RunStaff.Thing.new(_paper, _in_his_hand)
	goal("Reach command")
	use(Vector3(RunStaff.AT_SLIT.x, RunCommand.FLOOR + 1.35, RunStaff.AT_SLIT.y), "Hand over the paper", _hands_over, func() -> bool: return doing == GUNS and _since > 7.0, 2.3)


func later() -> Array:
	var out := super()
	for m: MeshInstance3D in room._glares:
		out.append(m.material_override)
	return out


# ================================================================ what goes on

func _runs(dt: float) -> void:
	room.eye = cam.global_position
	guns.tick(dt)
	staff.tick(dt)
	_carries_on(dt)
	_leads(dt)
	_hand_out(dt)
	_paper_opens(dt)
	var round_: Array = []
	for who: String in staff.men:
		round_.append([RunStaff._flat((staff.men[who] as VetFieldsMan).at()), 0.20 if (staff.men[who] as VetFieldsMan).body.upright else 0.08])
	if doing != OUTSIDE and doing != LEAVES:
		round_.append([Vector2(0.85, 2.05), 0.42])       # (he has come to say something)
	walk.circles = round_
	match doing:
		OUTSIDE:
			if walk.pos.z < 3.5 and once("follows") and staff.epsilon != null:
				staff.epsilon_comes()
			if walk.pos.z < IN:
				_comes_in()
		GUNS:
			_since += dt
			if _since > 6.0 and once("music"):
				Sfx.music(MUSIC, MUSIC_DB, 9.0)
			if _since > 9.0 and once("paper"):
				goal("Give the report")
		LATER:
			var by_door := Vector2(walk.pos.x, walk.pos.z).distance_to(Vector2(0.85, 1.55))
			if staff.at_door() and (by_door < 2.7 or _since > 9.0) and once("after you"):
				staff.sees("medic", "rook")
				talk([["medic", "After you."]])
			elif _said.has("after you") and not talking() and by_door < 1.0 and walk.pos.z > 0.55:
				_goes()
			_since += dt


func _comes_in() -> void:
	doing = TALK
	goal("Report in")
	staff.sees("captain", "rook")
	staff.sees("line", "rook")
	helmet.plays(false)
	after(1.9, func() -> void: talk(_tells()))


# ================================================================ who says what

## Lines and what happens with them, in turn: [who, words]; a number (seconds of
## nothing); something to do; or ["wait", for what] (it goes on when that is so).
func talk(lines: Array) -> void:
	_lines.append_array(lines)


func talking() -> bool:
	return not _lines.is_empty() or hud.talking() or _pause > 0.0


func _carries_on(dt: float) -> void:
	if hud.talking():
		_pause = GAP
		return
	_pause -= dt
	while _pause <= 0.0 and not _lines.is_empty():
		var e: Variant = _lines[0]
		if e is Array and e[0] is String and e[0] == "wait":
			_waits += dt
			if not (e[1] as Callable).call() and _waits < 9.0:
				return
			_waits = 0.0
		_lines.pop_front()
		if e is Callable:
			(e as Callable).call()
		elif e is float:
			_pause = e
		elif e is Array and e[0] != "wait":
			_says(e[0], e[1])
			return


func _says(who: String, text: String) -> void:
	say(who, text)
	_note("%s: %s" % [who, text])
	if staff.men.has(who):
		(staff.men[who] as VetFieldsMan).body.nod()


## Everything until the captain has given his order.
func _tells() -> Array:
	var with := RunStory.with_epsilon()
	var heard := RunStory.epsilon() == "heard"
	var dead := RunStory.epsilon() == "dead"
	var none := RunStory.charges() >= RunStory.CHARGES
	var out: Array = [["captain", "Where from?"], 0.35,
		["rook", "The ridge, sir. They came over our back wall. There's three of us left."], 0.5,
		staff.captain_up.bind(0.9), staff.sees.bind("captain", "chair"), 0.45,
		["captain", "Sit down, Private."]]
	if with:
		out += [["wait", func() -> bool: return staff.epsilon.at().z < 1.0], staff.sees.bind("epsilon", "captain"),
			["epsilon", "I'll have his chair, sir."], staff.epsilon_sits, staff.sees.bind("captain", "epsilon"), 0.7]
	else:
		out += [0.9]
	out += [staff.sees.bind("captain", "rook"), 0.5,
		["rook", "I need a medic on the ridge, sir. One man. He's got till noon." if not RunStory.sergeant_hurt() else "I need a medic on the ridge, sir. Two men. One of them says he can wait."],
		staff.sees.bind("captain", "line"), 0.35,
		["captain", "Wake the medic."], staff.wake_medic, 0.5, staff.sees.bind("captain", "rook"), 0.35,
		["captain", "How did you get through that?"], 0.2,
		["rook", "The old mine, sir."], 0.4,
		["captain", "That's closed. It's full of our charges."],
		["wait", staff.medic_awake]]
	if none:
		out += [["rook", "I took them out, sir."], 0.3, staff.sees.bind("captain", "medic"), ["medic", "Then I can run it."]]
	else:
		out += [["rook", "There's some left, sir. I know where they are."], 0.3, staff.sees.bind("captain", "medic"), ["medic", "Then he walks in front."]]
	out += [staff.medic_gets_up, 0.5, staff.sees.bind("captain", "rook"),
		["rook", "There's droids out there in our armour, sir. They wave."], 0.7,
		["captain", "We had some of those."], 0.2,
		staff.sees.bind("captain", "map"), staff.captain_points.bind([[0.635, 0.52, 0.5], [0.635, 0.90, 0.16]]), 0.9,
		["captain", "There's a whole trench of ours behind your ridge. I've sent them three runners."],
		staff.captain_points.bind([[0.60, 0.66, 0.3], [0.30, 0.70, 0.16]]), 0.2,
		["captain", "They've only got to turn round and hit the droids from behind. Then we come out."], 0.6,
		["rook", "They're not coming, sir."], staff.sees.bind("captain", "rook"), 0.8,
		["captain", "Who isn't?"], 0.5]
	if with:
		out += [["rook", "Any of them, sir. There's him."], staff.sees.bind("captain", "epsilon"), 1.0]
	else:
		out += [["rook", "Any of them, sir."], 0.7]
	out += [staff.sees.bind("captain", "pencil"), staff.captain_lays_pencil, 1.5, staff.sees.bind("captain", "rook"), 0.4]
	out += _what_he_found(with)
	out += [["captain", "You're sure?"]]
	if heard:
		out += [2.8, ["rook", "There was somebody tapping, sir. I didn't stop."], 0.9, staff.sees.bind("captain", "map"), 0.6, ["captain", "...Right."], 0.8]
	else:
		out += [0.3, ["rook", "I looked at all of them."], staff.sees.bind("captain", "map"), 1.1]
	out += [["captain", "Then there's nobody of ours out on that plain."], 0.4,
		["rook", "No, sir."], staff.picks_up, staff.captain_straight.bind(1.2), staff.sees.bind("captain", "rook"), 0.8,
		["captain", "How many droids?"]]
	if with:
		out += [staff.sees.bind("epsilon", "captain"), 0.3, ["epsilon", "Two hundred and eleven, sir. And six tanks."], staff.sees.bind("captain", "epsilon"), 0.9]
	elif dead:
		out += [0.4, ["rook", "Two hundred and eleven, sir. And six tanks."], 0.3, ["captain", "Who counted?"], 0.4, ["rook", "Epsilon, sir. 6612."], 1.0]
	else:
		out += [0.3, ["rook", "A lot, sir."], 0.8]
	out += [staff.sees.bind("captain", "line"), staff.sees.bind("line", "captain"), 0.5,
		["captain", "Tell the guns to fire on the plain. All of it."]]
	if heard:
		out += [0.6, ["captain", "Not the trench."]]
	return out + [_guns_begin]


## The first two of those he has seen.
func _what_he_found(with: bool) -> Array:
	var out: Array = []
	var told := 0
	for e: Array in FOUND:
		if told == 2 or not RunStory.has(e[0]):
			continue
		if told > 0:
			out.append(0.5)
		told += 1
		if e[0] == "scrap" and with:
			out += [staff.sees.bind("captain", "epsilon"), ["epsilon", "I was going up first, sir."], 0.3, staff.sees.bind("captain", "rook")]
			continue
		out.append(["rook", e[1]])
		if e[0] == "door":
			out += [0.8, ["captain", "...Yes."]]
	if told == 0:
		out.append(["rook", "They never got up the ladders, sir."])
	if RunStory.PAPERS.all(func(p: String) -> bool: return RunStory.has(p)):
		out += [0.7, ["captain", "Who told you to look at all this?"], 0.3, ["rook", "Nobody, sir."]]
	return out + [0.7]


func _guns_begin() -> void:
	doing = GUNS
	_since = 0.0
	staff.sees("line", "phone")
	staff.gives_order()
	staff.sees("captain", "slit")
	staff.captain_to_slit()
	guns.fires()
	after(4.5, func() -> void:
		staff.sees("sets", "slit")
		staff.sees("medic", "slit"))
	after(11.0, func() -> void:
		staff.sees("sets", "set")
		staff.sees("medic", "captain"))
	if staff.epsilon != null:
		staff.sees("epsilon", "slit")
		after(8.0, staff.epsilon_sleeps)


# ================================================================ the paper

func _hands_over() -> void:
	doing = PAPER
	walk.low = false
	goal("")
	_said.erase("open")
	var to: Vector2 = GIVES_AT[1 if walk.pos.x > staff.captain.at().x else 0]
	_led = {"to": to, "look": func() -> Vector3: return staff.head("captain") + Vector3(0, -0.12, 0)}
	staff.sees("captain", "rook")
	staff.captain_to_lamp(Vector3(to.x, 0, to.y))
	after(0.7, func() -> void:
		_paper.visible = true
		hands.bare = true
		_holds_to = 1.0
		Sfx.play("cart_paper_1", -12.0, 0.05, 0.8))
	talk([["wait", func() -> bool: return _holds > 0.98 and not staff.captain.busy() and _there()], 0.35, staff.captain_reaches.bind(_paper), 0.75, _lets_go, 0.35,
		func() -> void: _holds_to = 0.0,
		staff.captain_reads.bind(_paper), staff.sees.bind("captain", "paper"), 0.35, func() -> void: _said.open = true, 3.7,
		staff.captain_lowers, staff.sees.bind("captain", "rook"), 1.5,
		["captain", "You're Rook?"], 0.3,
		["rook", "Yes, sir."], 0.6,
		staff.sees.bind("captain", "paper"), 0.5,
		["captain", "It says here you raised the alarm."], staff.sees.bind("captain", "rook"), 0.6,
		["rook", "What does it say about the holes, sir?"],
		_somebody_calls, 1.1, staff.sees.bind("captain", "line"), 0.9,
		staff.captain_files.bind(_paper), ["wait", staff.filed],
		staff.sees.bind("captain", "rook"), 0.35,
		["captain", "Later, Private."], _later])


func _lets_go() -> void:
	(staff.things.paper as RunStaff.Thing).goes(staff.captain_has_paper, 0.45)


func _somebody_calls() -> void:
	staff.calls_captain()
	Sfx.play_from("radio_open", room, Vector3(-1.2, RunCommand.FLOOR + 1.3, 0.5), -6.0, 0.05)
	Voice.grunt("sentry", "alert", {"at": staff.line.rig, "db": -6.0})


func _later() -> void:
	doing = LATER
	_since = 0.0
	_led = {}
	goal("Head back")
	staff.captain_to_phone()
	staff.medic_to_door()


## His right hand, before his eyes: down at his side, or with the paper on it.
const DOWN := [Vector3(0.30, -0.66, -0.12), Vector3(0.05, -0.80, -0.60), Vector3(-0.9, 0.0, 0.1)]
const OUT := [Vector3(0.105, -0.235, -0.440), Vector3(-0.20, 0.10, -0.97), Vector3(-0.30, 0.95, 0.10)]
const LEFT := [Vector3(-0.32, -0.76, -0.10), Vector3(-0.05, -0.80, -0.60), Vector3(0.9, 0.0, 0.1)]

const THICK := 0.005             ## of the paper, folded and wet

func _hand_out(dt: float) -> void:
	_holds = move_toward(_holds, _holds_to, dt / 0.85)
	if not hands.bare or papers.on != "":
		return
	if _holds <= 0.0 and _holds_to <= 0.0:
		hands.bare = false
		hands.visible = false
		return
	var e := TrooperRig.ease(_holds)
	var sway := Vector3(sin(clock * 0.9) * 0.003, sin(clock * 1.3) * 0.004, 0)
	var at := (DOWN[0] as Vector3).lerp(OUT[0], e) + Vector3(0, 0, -0.03) * sin(PI * e) + sway
	var lies := RangeHands._lying(DOWN[1], DOWN[2]).slerp(RangeHands._lying(OUT[1], OUT[2]), e)
	hands.bare_at = {"r": [at, lies, 0.2, "under", THICK + 0.014], "l": [LEFT[0], RangeHands._lying(LEFT[1], LEFT[2]), 0.4]}


## Folded twice, on his fingers, his thumb over it; the captain has it the right
## way round.
func _in_his_hand() -> Transform3D:
	if hands.bare_at.is_empty():
		return Transform3D(Basis.IDENTITY, Vector3(0, -6, 0))
	var e: Array = hands.bare_at.r
	var b := Basis(e[1] as Quaternion)       # (x: across his hand, y: out of the palm, z: along his fingers)
	# (it leans on his fingers, and they rise a little)
	var lie := Basis(b.x, -b.z, b.y) * Basis(Vector3.RIGHT, -0.13)
	var mid := (e[0] as Vector3) + b * (HoldHand.lies("under", Vector3(RunDesk.PAGE.x * 0.5, THICK, RunDesk.PAGE.y * 0.5)) + Vector3(-0.012, 0.008, 0))
	return hands.global_transform * Transform3D(lie, mid - lie * Vector3(-RunDesk.PAGE.x * 0.25, -RunDesk.PAGE.y * 0.25, THICK * 0.5))


func _paper_opens(dt: float) -> void:
	if _said.has("open") and _paper.fold > 0.0 and not staff.files:
		_opens = minf(1.0, _opens + dt / 2.1)
		_paper.fold = 1.0 - smoothstep(0.0, 1.0, _opens)
		_paper.limp = _opens
		if _opens > 0.05 and once("unfolds"):
			Sfx.play_from("cart_paper_2", room, _paper.global_position, -8.0, 0.05, 0.75)
	_paper.shape()


# ================================================================ out again

func _goes() -> void:
	if papers.on != "":
		papers.close()
		return
	doing = LEAVES
	walk.low = false
	goal("")
	Sfx.music_level(MUSIC_DB - 4.0, 4.0)
	var door := func() -> Vector3: return Vector3(0.95, room.eye.y + 0.10, 6.0)
	var steps: Array = []
	if staff.epsilon != null:
		_led = {"to": Vector2(walk.pos.x, minf(walk.pos.z, LEAVES_AT)), "look": func() -> Vector3: return staff.head("epsilon") + Vector3(0, -0.10, 0)}
		steps = [3.1]
	else:
		_led = {"to": Vector2(0.95, 1.05), "look": door}
		steps = [0.5]
	talk(steps + [
		func() -> void: _led = {"to": Vector2(1.10, 1.30), "look": door},
		0.9, helmet.plays.bind(true), CineHelmet.LENGTH + 0.75,
		staff.sees.bind("medic", "rook"),
		["rook", "Mind your feet."],
		func() -> void:
			_led = {"to": Vector2(1.12, 4.9), "look": func() -> Vector3: return Vector3(0.80, walk.eye().origin.y + 0.35, 9.0)}
			staff.sees("medic", "door"),
		2.5, _ends_here])


func _ends_here() -> void:
	Sfx.music("", MUSIC_DB, 3.0)
	await hud.fade_out(2.2)
	finish({"how": "won"})


# ---------------------------------------------------------------- when it isn't you who walks

func _there() -> bool:
	return _led.is_empty() or Vector2(walk.pos.x, walk.pos.z).distance_to(_led.to) < 0.10


func _hand() -> Dictionary:
	var h := super()
	if _led.is_empty():
		return h
	var to := (_led.to as Vector2) - Vector2(walk.pos.x, walk.pos.z)
	var far := to.length()
	if far < 0.04:
		return {}
	var f := walk.forward()
	var way := to / far * SLOW * clampf(far / 0.45, 0.22, 1.0)
	return {"move": Vector2(way.dot(Vector2(-f.z, f.x)), way.dot(Vector2(f.x, f.z)))}


func _look(rel: Vector2) -> void:
	if _led.is_empty():
		super(rel)


func _presses(now: bool, down := false, dt := 0.0) -> void:
	if _led.is_empty():
		super(now, down, dt)
	else:
		_near = {}


## His eyes go where they're led, softly.
func _leads(dt: float) -> void:
	if _led.is_empty():
		_turn_v = Vector2.ZERO
		return
	var to: Vector3 = (_led.look as Callable).call() - walk.eye().origin
	var want := Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	var off := Vector2(angle_difference(walk.yaw, want.x), want.y - walk.pitch)
	_turn_v += (off * 14.0 - _turn_v * 7.4) * dt
	_turn_v = _turn_v.limit_length(2.4)
	walk.yaw += _turn_v.x * dt
	walk.pitch += _turn_v.y * dt
