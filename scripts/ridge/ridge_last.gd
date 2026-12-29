class_name RidgeLast
extends RidgeSet
## The last of it: the same ridge years later, first light, six new men in the
## three holes and the lieutenant at the set. One of them is dropping off. He
## hasn't sat down at one of these since. He tells the joke again, one sentence
## at a time, and lets go after each. This time he gets to the end.
##
## begin() -> result: {how: "won", let_go: how often you did}

const AGAIN := [
	{"say": "There's a trooper asleep in his bunk.", "lamp": 0, "back": [["new", "Still here, sir."]]},
	{"say": "The alarm goes.", "lamp": 0, "back": [["new", "Which bunk, sir?"]]},
	{"say": "Bottom.", "lamp": 0, "back": [["new", "That's lucky, sir."]]},
	{"say": "He runs out to fight, and all he's got is his blanket.", "lamp": 2, "back": [["new5", "Is he all right, sir?"]]},
	{"say": "...He's all right.", "lamp": 2, "back": [["new5", "Good."]]},
	{"say": "The sergeant crawls over and says, \"What's your cover like, trooper?\"", "lamp": 0, "back": [["new", "What does he say, sir?"]]},
	{"say": "He says, \"Cover's a bit thin.\"", "lamp": -1, "back": []},
]
const STILL := [[["new", "Sir?"]], [["new", "Still awake, sir. Just."]], [["new4", "Is it a long one, sir?"]]]

## Before he sits down: he stands between the crate and the table.
const STANDS := 0.25                   # so much further forward than he sits
const SITS := "life/sit_down"
const HAT := Vector3(-0.425, 0.0, 0.0)          # where his helmet stands (on the table)
const SAT := 1.45                      # seconds into it he's down, and then he
const OVER := 0.45                     # settles into the other clip, his boots where they are

enum {OUT = 20, HEARS, SITTING, TAKES, NOTHING, LAMP, DONE}

var _seat := Transform3D.IDENTITY
var _s := 0.0                          # seconds in this state
var _down := 0.0                       # how far down the camera has come with him
var _high := Transform3D.IDENTITY
var _low := Transform3D.IDENTITY
var _all := [false, false, false]


func set_up(called := "ridge", w := ["dawn"]) -> void:
	super(called, w)
	joke = AGAIN
	quiets = STILL
	place.guns = false
	var f: Vector3 = place.marks["set"].origin
	_low = _eye
	_high = Transform3D(Basis.IDENTITY, f + Vector3(1.80, 1.66, 0.20)).looking_at(f + Vector3(0, 1.12, -0.10))
	_eye = _high


func _men() -> void:
	var r := TrooperRig.create(RidgeMen.TALL, Color.WHITE, Cast.look_of("rook"), false)
	r.anim_set = "hub"
	place.add_child(r)
	# (his helmet's off: it stands beside the set)
	var hat := r.take_off("helmet")
	r.wear(false)
	if hat != null:
		place.add_child(hat)
		hat.global_transform = (place.radio.table as Node3D).global_transform * Transform3D(Basis(Vector3.UP, PI - 0.45), HAT)
	TrooperMud.wear(r, Vector4(0.42, 0.10, 0.10, 0.0), 0.7)
	_seat = place.marks["set"]
	var table: Node3D = place.radio.table
	rook = RidgeRadioMan.new(place, r, _seat, table.to_global(place.radio.jack), false)
	rook.puts_down(_cradle())
	rook.bow = 0.0
	rook.body.bow = 0.0
	rook.body.still = false
	r.set_meta("ridge", "rook")
	r.position = _seat.origin + _seat.basis.z * STANDS
	r.play_anim("gest/idle_neutral", 0.0, 0.0)


## (It's getting light: he doesn't need more.)
func _light_him() -> void:
	pass


## The handset's place on top of the set, the ear of it to his left: that's how
## his right hand takes it.
func _cradle() -> Transform3D:
	var n: Node3D = place.radio.node
	return n.global_transform * Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(0, RidgeKit.SET.y + 0.052, 0.095))


func begin(what := {}) -> void:
	super(what)
	if step > 0:
		# (further on: he sits there already)
		_is_down()
		rook.picks_up(true)
	else:
		hud.goal("")           # (nobody has asked for anything yet)


func later() -> Array:
	return []


func _opens() -> void:
	_to(OUT)


func _to(what: int) -> void:
	state = what
	_s = 0.0


func _is_down() -> void:
	_down = 1.0
	rook.rig.transform = _seat
	rook.rig.play_anim("sitting_idle", 0.0, 0.0)
	rook.body.still = true
	rook.bow = 9.0


func _process(delta: float) -> void:
	_s += delta
	super(delta)
	if ended or rook == null:
		return
	match state:
		OUT:
			# Nobody says anything. It's getting light.
			if _s > 3.6:
				_to(HEARS)
				_hole_said = 0
				Sfx.play("radio_open", -8.0, 0.08)
				_queue = [["new", "Hole Three, sir. I'm dropping off a bit. Could somebody say something?", 0.5]]
				_next()
		HEARS:
			if _run(delta):
				_s = 0.0
			elif _s > 2.9:
				# (he has looked at it, and at you, and there's nobody else)
				_to(SITTING)
				rook.body.still = true
				rook.rig.play_part(SITS, 0.0, SAT + 0.4, 0.35, 0.92, 0.0)
				Sfx.play_from("cloth_sit", place, rook.rig.global_position, -8.0, 0.1)
		SITTING:
			_sits_down(delta)
		TAKES:
			if _s > RidgeRadioMan.TAKES_IT + 0.1:
				state = YOURS
				_quiet = 0.0
		NOTHING:
			_nothing(delta)
		LAMP:
			if not _run(delta):
				_to(DONE)
		DONE:
			_all = [true, _s > 0.9, _s > 1.5]
			if not _done_at.has("laugh") and _s > 2.0:
				_done_at["laugh"] = true
				rook.body.chuckle(3)
				Voice.grunt("rook", "chuckle", {"db": -2.0})
			if not _done_at.has("end") and _s > 5.2:
				_done_at["end"] = true
				_leaves()


func _leaves() -> void:
	await hud.fade_out(1.8)
	if is_inside_tree():
		finish({"how": "won", "let_go": let_go})


## Down onto the crate, his boots where they are.
func _sits_down(delta: float) -> void:
	var on: float = _done_at.get("settles", 0.0)
	if _s * 0.92 >= SAT:
		if not _done_at.has("settles"):
			rook.rig.play_anim("sitting_idle", OVER, 0.0)
		on = minf(1.0, on + delta / OVER)
		_done_at["settles"] = on
	rook.rig.position = _seat.origin + _seat.basis.z * STANDS * (1.0 - on)
	if _s > 0.35:
		rook.bow = 9.0
	if on >= 1.0 and _s > SAT + 1.1:
		rook.picks_up()
		hud.goal("Keep them awake")
		_to(TAKES)


## The end of the joke, and nothing.
func _after() -> void:
	pass


func _answers(of: Dictionary) -> void:
	if (of.back as Array).is_empty():
		hud.prompt()
		hud.goal("")
		_to(NOTHING)
		return
	super(of)


func _nothing(delta: float) -> void:
	if _s > 1.5:
		words.away()
	if _s > 4.2:
		_to(LAMP)
		_queue = [["new", "...I'd have stayed in bed, sir.", 0.7]]
		_hole_said = 0
		_next()


# ================================================================ how it looks

func _lamps() -> void:
	super()
	if state in [HEARS, SITTING, TAKES] or state == LAMP:
		(place.radio.lamps[0] as RidgeKit.Lamp).want = 1.0
	elif state == DONE:
		for i in 3:
			(place.radio.lamps[i] as RidgeKit.Lamp).want = 1.0 if _all[i] else 0.0


func _figures(delta: float) -> void:
	rook.talks = held
	rook.tells = held
	var far: Vector3 = _seat.origin + Vector3(9.0, 1.75 + 0.2 * sin(_t * 0.31), 2.2 * sin(_t * 0.23) - 1.0)
	var at := far
	match state:
		HEARS:
			at = _lamp_at(0)
			if words.line == null and backs.line == null and _queue.is_empty():
				at = cam.global_position if _s > 0.9 and _s < 2.2 else _lamp_at(0)
		SITTING, TAKES:
			at = _lamp_at(0)
		NOTHING, LAMP:
			at = _lamp_at(0)
		DONE:
			at = _lamp_at(0) if _s < 0.9 else (_lamp_at(1) if _s < 1.5 else (_lamp_at(2) if _s < 2.6 else far))
		_:
			at = _lamp_at(_hole_said) if _hole_said >= 0 else _lamp_at(0).lerp(far, 0.25 + 0.2 * sin(_t * 0.4))
	rook.looks_at = at
	rook.tick(delta)


func _look(delta: float) -> void:
	if state in [SITTING, TAKES, YOURS, THEIRS]:
		_down = move_toward(_down, 1.0, delta / 2.8)
	var u := smoothstep(0.0, 1.0, _down)
	_eye = Transform3D(Basis(_high.basis.get_rotation_quaternion().slerp(_low.basis.get_rotation_quaternion(), u)), _high.origin.lerp(_low.origin, u))
	super(delta)
	# (closer all the while he tells it)
	cam.fov = lerpf(_fov + 4.0 * (1.0 - u), _fov * 0.90, smoothstep(0.0, 1.0, clampf((step + 0.0) / joke.size(), 0.0, 1.0)) if state != OUT else 0.0)
