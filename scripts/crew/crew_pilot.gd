class_name CrewPilot
extends RefCounted
## Hunker, while you sit beside him (PlayerCopilot). He comes round to the dash,
## his boots drawn in past the pedestal, and lays a hand on his yoke. He watches
## the way ahead, the scope and the stars, and turns in to you a little to talk.
## When you've gone he swings back to the cabin.

const AHEAD := 0.4            # radians he's turned in to you from straight ahead
const TALKS := 0.68           # and while you talk (any further and his boot is in the pedestal)
const TURNS := 2.9            # how quickly he comes round (a spring's pull)
const TUCK := Vector2(0.16, 0.06)     # metres his boots come back onto the chair's footrest, and up, as he does
const TUCKS := 0.5            # seconds that takes
const ROLLS := 0.07           # metres his chair stands back from the dash while he faces the cabin (its back clears the yoke)
const HAND_ON := 0.9          # seconds his hand takes to the yoke
const GRIP := Vector3(-0.195, 0.055, 0.02)     # where his left palm lies on it, from its hub
const IDLE := [["sitting_idle", 30.0, 60.0]]
const CABIN := [["sitting_idle", 14.0, 26.0], ["sitting_talking", 8.0, 14.0]]
## Where he looks, in the cockpit's own space, for how long, and how often.
const SIGHTS := [[Vector3(-2.2, 2.4, -30.0), Vector2(8.0, 18.0), 6.0], [Vector3(6.0, 7.0, -30.0), Vector2(4.0, 9.0), 2.5], [Vector3(-16.0, 5.0, -26.0), Vector2(4.0, 9.0), 2.0],
	[Vector3(0.0, 0.88, -2.36), Vector2(1.6, 3.2), 2.0], [Vector3(-0.85, 0.88, -2.36), Vector2(1.6, 3.0), 1.5], [Vector3(-0.3, 2.3, -1.9), Vector2(1.2, 2.2), 0.7]]

var room: Node3D
var seat: Node3D
var yoke: Node3D
var beside := false           # you're in the other seat
var talks := false            # and you're talking
var eyes_on_you := 0.0        # seconds he still looks at you over something he said
var yaw := 0.0
var _rest := 0.0              # the way he faces when you aren't there
var _v := 0.0
var _pull := 0.0
var _away := false            # he isn't as he was without you
var _hand := 0.0
var _tucked := 0.0
var _sight: Array = SIGHTS[0]
var _sight_left := 4.0


func _init(r: Node3D) -> void:
	room = r
	seat = (r._decks.cockpit as Dictionary).pilot_seat
	yoke = (r._decks.cockpit as Dictionary).yokes[0]
	CockpitFit.push(yoke, 0.0)
	_rest = seat.rotation.y
	yaw = _rest
	_pull = _rest
	_roll(null)


func rig() -> TrooperRig:
	var it := _body()
	return it if it != null and it.visible else null


## Also when he isn't aboard: it only doesn't show.
func _body() -> TrooperRig:
	var it: Variant = room._crew.get("hunker")
	return it if is_instance_valid(it) and bool((it as Node).get_meta("seated", false)) else null


func tick(delta: float) -> void:
	if not beside and not _away:
		return
	var him := rig()
	if him == null:
		if _away:
			_settle(_body())      # (an empty chair doesn't turn by itself)
		return
	if beside and not _away:
		_away = true
		him.play_cycle(IDLE.duplicate(true), 0.8)
		him.talk_turn = 0.0
	delta = minf(delta, 0.05)
	_tucked = move_toward(_tucked, 1.0 if beside or yaw > _rest + 0.3 else 0.0, delta / TUCKS)
	# (his boots first, then the chair)
	var to := PI - (TALKS if talks else AHEAD) if beside and _tucked > 0.6 else (yaw if beside else _rest)
	_pull = lerpf(_pull, to, 1.0 - exp(-4.5 * delta))
	var short := yaw - _pull
	var goes := (_v + short * TURNS) * delta
	var left := exp(-TURNS * delta)
	yaw = _pull + (short + goes) * left
	_v = (_v - goes * TURNS) * left
	_hand = move_toward(_hand, 1.0 if beside and absf(yaw - PI + AHEAD) < 0.5 else 0.0, delta / HAND_ON)
	if not beside and absf(yaw - _rest) < 0.002 and absf(_v) < 0.004 and _hand <= 0.0 and _tucked <= 0.0:
		_settle(him)
		return
	face(him)
	_looks(delta)


## He has other armour on, and sits there as if you weren't.
func placed(him: TrooperRig) -> void:
	_roll(him)
	if _away:
		him.play_cycle(IDLE.duplicate(true), 0.0)
		him.talk_turn = 0.0
		face(him)


## His chair and he himself, turned as far as they are.
func face(him: TrooperRig) -> void:
	seat.rotation.y = yaw
	him.rotation.y = yaw
	_roll(him)
	# (his yoke comes out to him as his knees come under it: the back of the chair was there)
	CockpitFit.push(yoke, smoothstep(1.35, 2.45, yaw))
	var chat: CrewTalk = room._chat
	if chat._pilot == null or not is_instance_valid(chat._pilot) or chat._pilot.rig != him:
		chat._look_over("hunker", Vector3.INF)
	if chat._pilot != null and not chat._pilot.after.is_valid():
		chat._pilot.after = _posed.bind(him)


func _roll(him: TrooperRig) -> void:
	var back := Vector3(0, 0, ROLLS * (1.0 - smoothstep(0.72, 1.5, yaw)))
	seat.position = ShipDecks.PILOT + back
	if him != null:
		him.position = (room._hunker_spots.cockpit[0] as Vector3) + back


## As he was before you came.
func _settle(him: TrooperRig) -> void:
	_away = false
	yaw = _rest
	_pull = _rest
	_v = 0.0
	_hand = 0.0
	_tucked = 0.0
	eyes_on_you = 0.0
	seat.rotation.y = _rest
	_roll(him)
	CockpitFit.push(yoke, 0.0)
	var chat: CrewTalk = room._chat
	if chat._pilot != null and is_instance_valid(chat._pilot):
		chat._pilot.after = Callable()
	if him != null:
		him.rotation.y = _rest
		him.play_cycle(CABIN.duplicate(true), 0.6)
		him.talk_turn = 15.0
		if not chat._yours and chat.chat.is_empty():
			chat._look_over("hunker", Vector3.INF)


## Back as he was at once (nobody's looking).
func put_back() -> void:
	beside = false
	talks = false
	if _away:
		_settle(_body())


func _looks(delta: float) -> void:
	var chat: CrewTalk = room._chat
	if chat._pilot == null or chat._yours or (not chat.chat.is_empty() and "hunker" in CrewTalk.speakers(chat.chat)):
		return      # (he's looking at whoever he talks to)
	if eyes_on_you > 0.0:
		eyes_on_you -= delta
		chat._look_over("hunker", (room._walk as HubWalk).eye().origin)
		if eyes_on_you <= 0.0:
			chat._look_over("hunker", Vector3.INF)
		return
	_sight_left -= delta
	if _sight_left <= 0.0:
		var left := 0.0
		for s in SIGHTS:
			left += float(s[2]) if s != _sight else 0.0
		left *= randf()
		for s in SIGHTS:
			if s == _sight:
				continue
			left -= float(s[2])
			if left <= 0.0:
				_sight = s
				break
		_sight_left = randf_range(_sight[1].x, _sight[1].y)
	chat._pilot.gaze = (seat.get_parent() as Node3D).global_transform * (_sight[0] as Vector3) if beside else Vector3.INF


## After his clip: his boots and his hand.
func _posed(_delta: float, him: TrooperRig) -> void:
	if not is_instance_valid(him) or him.skeleton() == null:
		return
	var tuck := smoothstep(0.0, 1.0, _tucked) * (1.0 - smoothstep(2.28, 2.46, yaw))
	if tuck > 0.001:
		var back := -him.global_basis.z.normalized() * TUCK.x * tuck + Vector3.UP * TUCK.y * tuck
		for s in ["l", "r"]:
			him.put_foot(s, him.bone_pos(s + "_foot") + back, 1.0, him.bone_basis(s + "_foot"))
	if _hand > 0.0:
		var deck := (seat.get_parent() as Node3D).global_transform
		var at := deck * (yoke.position + GRIP)
		him.lay_hand("l", at, deck.basis * Vector3(0.1, 0.3, -1.0).normalized(), deck.basis * Vector3(1.0, 0.0, 0.1).normalized(), Vector3(0.55, -0.8, -0.35), 0.85, -1.0, smoothstep(0.0, 1.0, _hand))
