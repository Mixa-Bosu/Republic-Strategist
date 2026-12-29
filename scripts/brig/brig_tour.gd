class_name BrigTour
extends RefCounted
## The highest-ranking policeman on guard shows you round the brig: he walks ahead
## from stop to stop and has something to say at each (STOPS). He waits for you on
## the way and goes on when he has said it. E on him: the next stop. F on him, or
## you walk off: that's the end of it. He does it again whenever you ask.
##
## `weave` puts your answers into his talk (DialoguePanel); BrigDesk starts it
## (`begin`) and runs `tick`.

enum {GO, WAIT, SAY}

const HELLO := "Sir. I'll show you round. It won't take long, it's a circle."
const STOPS := [
	["cells", "Seven cells. The shield stops a blaster bolt, a boot and most kinds of begging."],
	["shield", "Walk into one and you feel it in your teeth. I've tested it twice. Once was on purpose."],
	["evidence", "What they had on them goes in here. Droid admirals too. There's only the memory core left to lock up."],
	["platform", "One man runs every door from up here. Seven consoles, one for each cell."],
	["guards", "Never fewer than two of us on watch. With one, the doors stay shut. Even for you, sir."],
	["console", "And this one's yours. Who's on guard, who's inside, and what the place could do with."],
]

## What he has for you once the second floor is drawn up (Brig.plans_due).
const PLANS := "The plans for the second floor came through, sir. Eight more cells. Say the word and we'll start cutting."

const EAR := 3.5            # metres: near enough for him to begin
const BEHIND := 5.0         # he goes slower when you're further behind than that
const LOST := 9.0           # and that far off you aren't with him any more
const GONE := 12.0          # seconds of that, and he goes back to his post
const AFTER := 1.3          # seconds he waits when he has said it
const COMING := 20.0        # seconds he has to get to a stop, or as many as it is metres if it's far
const ZAP := [0.40, 0.63]   # how far into his words he touches the shield

var desk: BrigDesk
var him: CrewWalk.Man
var k := 0                  # which stop
var state := GO
var _t := 0.0
var _coming := COMING
var _alone := 0.0
var _sent := false
var _cell := -1             # the one he shows it on
var _zaps := 0
var _box: OverheadBox
var _heard := 0.0           # how much of it he has said


# ---------------------------------------------------------------- who, and when

## The highest-ranking policeman fit for duty ("" = nobody). `there`: id -> bool,
## is he in the brig?
static func guide(there := Callable()) -> String:
	var best := {}
	for t in Brig.police(Brig.squad()):
		if not t.get("wounded", false) and (not there.is_valid() or there.call(Aboard.id_of(t))) and (best.is_empty() or Brig.above(t, best)):
			best = t
	return Aboard.id_of(best) if not best.is_empty() else ""


## Can he show you round?
static func open() -> bool:
	return Game.phase == "campaign" and not Prologue.active() and not Brig.lent() and Brig.working()


## Has he, at least as far as you wanted to go? (The two who stand in don't.)
static func done() -> bool:
	return bool(Game.flags.get("brig_tour", false)) or Brig.lent()


## He's waiting to.
static func due() -> bool:
	return open() and not done() and Game.mourning() == ""


## His talk with you while you're both in there: he offers it the first time, and
## later you can ask him for it.
static func weave(talk: Dictionary) -> Dictionary:
	var out := talk.duplicate(true)
	var hello := {"say": [HELLO], "opts": [["\"Lead the way.\"", "!brig_tour>", 0], ["\"Not now.\"", "", 0]]}
	var first := {}
	if due():
		first = hello
	elif Brig.plans_due():
		first = {"say": [PLANS], "opts": [["\"Start cutting.\"", "!brig_plans>", 0], ["\"Not now.\"", "", 0]]}
	if not first.is_empty():
		# (what he'd have said to you otherwise is an answer away)
		for n in out.nodes:
			for o in out.nodes[n].get("opts", []):
				if String(o[1]) == "start":
					o[1] = "usual"
		out.nodes["usual"] = out.nodes.start
		out.nodes["start"] = first
		(first.opts as Array).insert(1, ["\"Something else...\"", "usual", 0])
	if is_same(first, hello):
		return out
	out.nodes["tour"] = hello
	for n in ["usual" if out.nodes.has("usual") else "start", "more"]:
		var opts: Array = out.nodes.get(n, {}).get("opts", [])
		if not opts.is_empty():
			opts.insert(opts.size() - 1, ["\"Show me round.\"", "tour", 0])
	return out


## What he says at a stop. With the second floor in there are more of them.
static func says(stop_: int) -> String:
	return String(STOPS[stop_][1]).replace("Seven", "Fifteen") if Brig.has("floor") else String(STOPS[stop_][1])


# ---------------------------------------------------------------- round he goes

static func begin(d: BrigDesk, m: CrewWalk.Man) -> BrigTour:
	var w := BrigTour.new()
	w.desk = d
	w.him = m
	m.busy = true
	if not bool(Game.flags.get("brig_tour", false)):
		Game.flags["brig_tour"] = true
		Game.queue_save()
		Game.changed.emit()
	return w


## False once it's over.
func tick(delta: float) -> bool:
	var room := desk.room
	if him.rig == null or not is_same(room._roam.men.get(him.id), him) or him.deck != "hangar" or room._deck != "hangar" or not room.walking \
			or room._roam.hurt(him.id) or desk.walked != null:
		stop()
		return false
	him.busy = true
	if room._ui_busy() or him.held:
		return true
	var you := Vector2(room._walk.pos.x, room._walk.pos.z)
	var far := him.pos().distance_to(you)
	_alone = 0.0 if desk.here() and far < LOST else _alone + delta
	if _alone > GONE:
		stop()
		return false
	if state != GO or far < BEHIND:
		_t += delta
	match state:
		GO:
			him.most = INF if far < BEHIND else clampf((BEHIND + 1.0 - far) * 1.6, 0.0, 1.6)
			if not _sent:
				_sent = _t > 0.4 and _set_off()
			elif _there():
				_next(WAIT)
			if _t > _coming and far > 1.5 and far < BEHIND:
				_next(WAIT)      # (he can't get there, and it isn't you: he says it from here)
		WAIT:
			_looks()
			if far < EAR and _t > 0.35 or _t > 25.0 and far < BEHIND:
				_box = room._chat.tell(him.id, says(k))
				_heard = 0.0
				_shows(true)
				_next(SAY)
		SAY:
			_looks()
			if _box.rig != him.rig or _box.over:
				if _heard < 0.9:
					_zaps = 0
					_next(WAIT)      # (cut short: he says it again)
				else:
					return on()
			elif _box.t > _box.line.total + AFTER:
				return on()
			else:
				_heard = _box.t / _box.line.total
				_zap()
	return true


## On to the next stop. False if that was the last.
func on() -> bool:
	_shows(false)
	k += 1
	if k >= STOPS.size():
		stop()
		return false
	_sent = false
	_coming = COMING
	_next(GO)
	return true


func _there() -> bool:
	return him.doing == CrewWalk.STAY or him.doing == CrewWalk.TURN and him.pos().distance_to(Vector2(him.place.at.x, him.place.at.z)) < 0.3


func _next(s: int) -> void:
	state = s
	_t = 0.0
	him.most = INF


## He has seen you off, or he's needed elsewhere.
func stop() -> void:
	if k < STOPS.size():
		_shows(false)
	him.busy = false
	him.most = INF
	if him.rig != null:
		desk.room._roam.turn_to(him, Vector3.INF, 1.0)
		desk.home.append([him, 3.0])


## He looks at you while he talks.
func _looks() -> void:
	him.look = Vector3(desk.room._walk.pos.x, him.rig.position.y, desk.room._walk.pos.z)


func _set_off() -> bool:
	var plan: CrewPaths = desk.room._roam._plans.get("hangar")
	var to := _spot(String(STOPS[k][0]))
	if not to.get("up", false):
		var p := plan.nearest(Vector2(to.at.x, to.at.z))
		if p == Vector2.INF:
			return false
		to.at = Vector3(p.x, desk._base().y, p.y)
	to.erase("up")
	if him.pos().distance_to(Vector2(to.at.x, to.at.z)) < 0.25:
		return true
	him.look = Vector3.INF
	to.merge({"name": "the tour's stop %d" % k, "room": "brig", "deck": "hangar", "kind": "stand", "guard": true})
	if not desk.room._roam.go(him, to.merged(BrigWalk._with_rifle(him))):
		return false
	_coming = maxf(COMING, him.total + 5.0)
	return true


## Where he stands for it, in the world: {at, face, up: on the platform}.
func _spot(id: String) -> Dictionary:
	var base := desk._base()
	var spot := func(x: Transform3D, face: Vector3) -> Dictionary:
		return {"at": base + x.origin, "face": base + face}
	match id:
		"cells":
			return spot.call(BrigRoom.out(112.5, 3.7), BrigRoom.MID)
		"shield":
			_cell = _empty([2, 3, 1, 4, 5, 0, 6], 2)
			var x: Transform3D = desk.cells.rows[_cell].x
			return spot.call(x * Transform3D(Basis.IDENTITY, Vector3(0.62, 0, -0.5)), x * Vector3(0, 0, 1.0))
		"evidence":
			var z := (desk.info.brig_cores[0] as Node3D).position.z
			return spot.call(Transform3D(Basis.IDENTITY, Vector3(BrigRoom.DOOR_X + 0.85, 0, z - 1.05)), Vector3(BrigRoom.DOOR_X + BrigRoom.HALF, 0, z))
		"platform":
			# At the console of an empty cell, if nobody stands there.
			var free: Array = desk.info.brig_stops.filter(func(s): return s.kind == "console" and not _stood(s.at))
			free.sort_custom(func(a, b): return _taken(a) < _taken(b))
			if not free.is_empty():
				_cell = _cell_of(free[0]) if _taken(free[0]) == 0 else -1
				return {"at": free[0].at, "face": free[0].face, "up": true}
			return spot.call(BrigRoom.out(180.0, 3.4), BrigRoom.MID)
		"guards":
			return spot.call(BrigRoom.out(196.0, 3.4), BrigRoom.out(180.0, 6.0).origin)
	return spot.call(BrigRoom.out(141.0, 3.65), BrigRoom.command() * Vector3(0, 1.0, 0))


## The first of those cells with nobody in it.
func _empty(some: Array, or_else: int) -> int:
	for i in some:
		if not desk.cells.wide[i] and (desk.cells.who[i] as Dictionary).is_empty():
			return i
	return or_else


## Which cell a stop on the platform has its console for.
func _cell_of(s: Dictionary) -> int:
	var d := (s.face as Vector3) - (s.at as Vector3)
	return BrigRoom.ANGLES.find(roundf(rad_to_deg(atan2(d.x, d.z)) / 45.0) * 45.0)


func _taken(s: Dictionary) -> int:
	var i := _cell_of(s)
	return 0 if i >= 0 and not desk.cells.wide[i] and (desk.cells.who[i] as Dictionary).is_empty() else 1


## Is somebody else standing there, or on his way?
func _stood(at: Vector3) -> bool:
	return (desk.room._roam.men as Dictionary).values().any(func(m) -> bool:
		return m != him and m.rig != null and m.deck == "hangar" and (m.rig.position.distance_to(at) < 0.5 or (m.place.at as Vector3).distance_to(at) < 0.3))


## He shows it to you: on the platform he opens a door, and shuts it afterwards.
func _shows(yes: bool) -> void:
	if STOPS[k][0] != "platform" or _cell < 0 or yes == bool(desk.cells.wide[_cell]):
		return
	Sfx.play_near("cell_key", desk.cells.rows[_cell].screen, 0.0, 1.0, 6.0)
	if yes:
		desk.cells.open(_cell, true)
	else:
		desk.close(_cell)


## And at the shield he puts his arm to it.
func _zap() -> void:
	if STOPS[k][0] != "shield" or _zaps >= ZAP.size() or _box.t < _box.line.total * float(ZAP[_zaps]):
		return
	_zaps += 1
	var row: Dictionary = desk.cells.rows[_cell]
	desk.cells.touch(_cell, desk._base() + (row.x as Transform3D) * Vector3(0.45, 1.25, 0))
	Sfx.play_near("cell_touch", row.shield, -3.0, 1.5, 8.0)


## What's on his tag.
func keys() -> Array:
	return [["E", "Next"], ["F", "Stop"]] if k < STOPS.size() - 1 else [["E", "Done"]]
