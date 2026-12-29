class_name RidgeSet
extends VetPart
## Private Rook at the field set, the fourth night. Three listening holes on one
## wire, two men in each, and he keeps them awake with a joke. Hold E and he
## talks; while his key is down nobody else gets through, and all you see of
## them is a lamp. Let go and you hear the men.
##
## begin({"at": n}) goes on from a later line. result: {how: "won", held: the
## longest he kept the key down at the end, let_go: how often you did}

const KEY_DOWN := "switches"
const HISS := -30.0
const CLOSER := 0.96           ## the camera, by the end of the last of it
const LIFTS := 1.0
const OFF_TABLE := 0.42        ## the lantern's light off the table, while none of the lamps is lit
const OFF_TABLE_SGT := 1.6     ## ... and how much of it from where the sergeant stands: that side of his face is the dark one

## The joke, as far as he gets with it before the last time he presses the key.
## say: his words · lamp: which hole wants to say something about it · back:
## what comes when he lets go · mumble: nobody can hear that one.
const JOKE := [
	{"say": "So the alarm goes. And he's in his bunk.", "lamp": 0, "back": [["dibs", "Which bunk?"]]},
	{"say": "Doesn't matter which bunk.", "lamp": 0, "back": [["dibs", "Top or bottom?"]]},
	{"say": "...Bottom.", "lamp": 1, "back": [["bump", "Good. I was worried about him up there."]]},
	{"say": "And he runs out to fight. But he's got no armour on. All he's got is his blanket.", "lamp": 2,
		"back": [["fives", "Is he all right?"], ["lobe", "It's a joke. He's not real."], ["fives", "...Is he going to be all right, though?"], ["mutter", "", "mumble"]]},
	{"say": "Speak up, Mutter.", "lamp": 0, "back": [["dibs", "He wants to know if it's a thin blanket."]]},
	{"say": "...Shut up, Mutter.", "lamp": -1, "back": [], "then": "shots"},
]
## The last of it. He takes his time over it: SPUN is how long, all of it with
## the key down. do: what goes on meanwhile, at that second.
const LAST := ["So he's lying there in the mud.", "Droids everywhere.", "He's got this blanket pulled up to here.", "And the sergeant comes crawling up next to him...", "...and has a look at him...",
	"...and says, \"What's your cover like, trooper?\"", "And he says..."]
const SPUN := 38.0
const GO_ON := [["fives", "GO ON! What does he say?"], ["lobe", "You can't stop there."], ["fives", "Rook? What does he say?"], ["lobe", "Go on. The new man's sat up."]]
## Nobody has said anything for a while: what's said then, one after the other.
const QUIET := [[["lobe", "Keep talking, Rook. Snag's snoring."], ["snag", "I'm not."], ["bump", "Sorry. Was that me?"]], [["dibs", "Rook? We're still up. Mostly."]]]

## Where one sees it from: [from, at (both from where he sits), degrees]. "set"
## is the place's own. It changes only between one line and the next.
const SHOTS := {
	"lamps": [Vector3(1.16, 1.00, 0.62), Vector3(0.02, 1.02, -0.22), 40.0],      # past the lamps: him, and the sergeant behind him
	"sgt": [Vector3(0.51, 1.34, -1.37), Vector3(0.13, 1.00, 0.16), 40.0],        # from where the sergeant stands, the hand with the blanket
}
const SEEN := ["set", "lamps", "sgt", "set", "lamps", "lamps"]     ## by the line of JOKE; all of the last of it from the first place
## What his fist does with the edge of the blanket while he tells it: the line
## (of JOKE, or of LAST), how much of it is out when it begins and ends, and
## metres to his left, up and ahead.
const BEATS := {
	"joke": {0: [[0.10, 0.42, Vector3(0.01, 0.035, 0.03)], [0.60, 0.95, Vector3(0.0, -0.03, 0.04)]], 1: [[0.25, 0.8, Vector3(0.02, -0.02, 0.05)]],
		3: [[0.12, 0.34, Vector3(0.015, 0.02, 0.05)], [0.74, 1.01, Vector3(-0.02, 0.05, 0.085)]], 5: [[0.2, 0.7, Vector3(0.02, 0.03, 0.05)]]},
	"last": {0: [[0.45, 0.95, Vector3(0.0, -0.045, 0.04)]], 1: [[0.15, 0.7, Vector3(0.035, 0.01, 0.06)]], 5: [[0.35, 0.9, Vector3(0.01, 0.025, 0.05)]]},
}
const HOLDS_IT := 0.7          ## seconds his fist stays there once he has said all of it

enum {OPENS, YOURS, THEIRS, ASIDE, LASTS, GONE}

var pad := Callable()          ## for a test: is the key held?
var rook: RidgeRadioMan
var sgt: TrooperRig
var sgt_body: CrewBody
var words: RidgeWords          ## Rook's, and what the others say
var backs: RidgeWords
var state := OPENS
var joke: Array = JOKE
var quiets: Array = QUIET
var step := 0                  ## which line of `joke`
var held := false
var held_for := 0.0            ## the key's been down this long
var most_held := 0.0
var let_go := 0
var last_t := 0.0              ## seconds into the last of it
var _queue: Array = []         # what's still to come by itself: [who, text, seconds before it, (how)]
var _wait := 0.0
var _stay := 0.0               # how long the line that's said stays up
var _quiet := 0.0
var _nudge := 0
var _t := 0.0
var _said := false             # his line's all out
var _bit := 0                  # which bit of LAST
var _bits := PackedFloat32Array()
var _cps := 0.0
var _hiss: AudioStreamPlayer
var _eye := Transform3D.IDENTITY
var _fov := 50.0
var _mouse := Vector2.ZERO
var _done_at := {}             # what has happened in the last of it
var _shapes: Array = []        # the droids going by behind him: [rig, from, to, seconds, t]
var _over_t := 0.0
var _hole_said := -1           # whose lamp is lit because he's talking to us
var _want := [false, false, false]
var _to_himself := 9.0         # seconds since the sergeant was done with him
var _shot := "set"
var _after_word := 0.0         # seconds since his line was all out
var _lit := [false, false, false]
var _glance := -1              # the lamp that has just come on, and how long he goes on looking at it
var _glance_t := 0.0
var _sgt_t := 3.0              # seconds till the sergeant does something else,
var _sgt_at := 0               # and what he looks at
var _off_table: OmniLight3D


## (Two men and a table, and it hardly moves.)
func smooth_edges() -> bool:
	return true


func set_up(called := "ridge", w := ["night"]) -> void:
	super(called, w)
	words = RidgeWords.new()
	backs = RidgeWords.new()
	hud.add_child(backs)
	hud.add_child(words)
	var c: Dictionary = place.cams["set"]
	_eye = Transform3D(Basis.IDENTITY, c.at).looking_at(c.look)
	_fov = c.fov
	cam.transform = _eye
	cam.fov = _fov
	# (what the key does stands beside the set, not in front of it)
	hud._prompt.anchor_left = 0.86
	hud._prompt.anchor_right = 0.86
	hud._prompt.offset_top = -92
	hud._prompt.offset_bottom = -54
	_men()
	_light_him()
	_hiss = AudioStreamPlayer.new()
	_hiss.stream = Sfx.looped("radio_static")
	_hiss.volume_db = -60.0
	_hiss.autoplay = true
	add_child(_hiss)


## Who is there: Rook at the set, his sergeant behind him.
func _men() -> void:
	var r := RidgeMen.make(place, "rook", {"helmet": false})
	var table: Node3D = place.radio.table
	rook = RidgeRadioMan.new(place, r, place.marks["set"], table.to_global(place.radio.jack))
	rook._rest = 1.0
	rook.body.sat = true
	r.set_meta("ridge", "rook")
	sgt = RidgeMen.make(place, "sgt", {"helmet": false})
	sgt.transform = place.marks["sergeant"]
	sgt.play_anim("walk/folded", 0.0, 0.0)
	sgt_body = CrewBody.on_rig(sgt)
	sgt_body.upright = true


## The lantern hangs at one side of him: some of its light comes back off the
## table, or half his face is black while no lamp is lit.
func _light_him() -> void:
	(place.lantern.light as OmniLight3D).shadow_opacity = 0.62
	_off_table = ShipKit.lamp(place, (place.radio.table as Node3D).to_global(Vector3(0.0, 0.20, 0.32)), Color("ffb469"), OFF_TABLE, 1.6, false)
	_off_table.light_specular = 0.2


func begin(what := {}) -> void:
	super(what)
	step = int(what.get("at", 0))
	_measure()
	if step >= joke.size():
		_after()               # (all of it said but the end)
	elif step > 0:
		state = YOURS
	else:
		_opens()
	_sees_from(_seen(step) if state == YOURS else "set")
	hud.goal("Keep them awake")
	hud.fade_in(1.4)


func _opens() -> void:
	_queue = [["sgt", "You've still got a voice. Keep them awake.", 1.6], ["rook", "What do I talk about?", 0.4], ["sgt", "I don't care, Rook. Weather.", 0.5]]
	state = OPENS
	_next()


## How long each bit of the last of it takes, so that it comes to SPUN.
func _measure() -> void:
	var all := 0.0
	for s in LAST:
		all += Speech.new("", s, {"cps": 15.0}).total + 0.55
	_cps = 15.0 * all / SPUN if all > SPUN else 15.0
	var k := SPUN / all
	for s in LAST:
		_bits.append((Speech.new("", s, {"cps": 15.0}).total + 0.55) * k)


## The droids that go by behind him are only made while he talks.
func later() -> Array:
	return super() + [DroidRig.create(false, false, false, "blade")]


# ================================================================ every frame

func _process(delta: float) -> void:
	if ended or rook == null:
		return
	_t += delta
	place.tick(delta)
	var down := _key()
	var may := state in [YOURS, THEIRS, LASTS]
	if down and may and not held:
		_presses()
	elif held and not (down and may):
		_releases()
	held = down and may
	match state:
		OPENS, ASIDE: _by_itself(delta)
		YOURS: _yours(delta)
		THEIRS: _theirs(delta)
		LASTS: _lasts(delta)
		GONE: _gone(delta)
	_lamps()
	_figures(delta)
	_look(delta)
	_place_words(delta)
	_hiss.volume_db = lerpf(_hiss.volume_db, -60.0 if held or state in [OPENS, GONE] else HISS, 1.0 - exp(-14.0 * delta))


func _key() -> bool:
	if pad.is_valid():
		return pad.call()
	return Input.is_physical_key_pressed(KEY_E) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _presses() -> void:
	held_for = 0.0
	Sfx.play("ui_click", -6.0, 0.05, 0.7)
	if state == THEIRS:
		# (his key's down: whatever they were saying, nobody hears it now)
		backs.cut()
		_queue.clear()
		_begin_next()
	elif state == LASTS:
		backs.cut()
		_queue.clear()
		if last_t <= 0.0:
			_nudge = 0
	backs.away()
	_hole_said = -1            # (nor is his lamp lit any more)
	_quiet = 0.0
	if state == YOURS and not words.shows():
		_say_step()


func _releases() -> void:
	Sfx.play("radio_open", -8.0, 0.08)
	words.holds()
	let_go += 1
	most_held = maxf(most_held, held_for)
	if state == YOURS and _said:
		_answers(joke[step])
	elif state == LASTS:
		_quiet = 0.0
		if last_t >= SPUN:
			_goes_quiet()
		else:
			var e: Array = GO_ON[mini(_nudge, GO_ON.size() - 1)] if _nudge < GO_ON.size() else GO_ON[_nudge % GO_ON.size()]
			_nudge += 1
			_queue = [[e[0], e[1], 0.35]]
			_next()


# ================================================================ what comes by itself

func _next() -> void:
	if _queue.is_empty():
		return
	_wait = float(_queue[0][2])


## One of a list of lines that need nobody's key: true while there are any.
func _run(delta: float) -> bool:
	if backs.line != null or words.line != null and state in [OPENS, ASIDE]:
		var b := backs if backs.line != null else words
		b.go(delta)
		if b.said():
			_stay -= delta
			if _stay <= 0.0:
				b.hush()
				b.away()
				_hole_said = -1
				_next()
				return not _queue.is_empty()
		return true
	if _queue.is_empty():
		return false
	_wait -= delta
	if _wait > 0.0:
		return true
	var e: Array = _queue.pop_front()
	if e.size() > 3 and e[3] == "mumble":
		_hole_said = 0
		backs.say(e[0], voice("mutter"), "[i](He says something. Nobody gets it.)[/i]", true)
		Voice.grunt(voice("mutter"), "think", {"radio": true})
	elif e.size() > 3 and e[3] is Callable:
		(e[3] as Callable).call()
		_next()
		return true
	else:
		var hole: int = RidgeMen.HOLE.get(e[0], -1)
		_hole_said = hole
		(words if e[0] == "rook" else backs).say(e[0], voice(e[0]), e[1], hole >= 0)
	_stay = 0.55 + String(e[1]).length() * 0.018
	return true


static func voice(who: String) -> String:
	return {"new": "clone2", "new4": "clone5", "new5": "clone1"}.get(who, who)


func _by_itself(delta: float) -> void:
	if not _run(delta):
		if state == ASIDE:
			state = LASTS
			last_t = 0.0
			_nudge = 0
			words.away()
		else:
			state = YOURS
		_quiet = 0.0


# ================================================================ the joke, line by line

func _say_step() -> void:
	_said = false
	words.say("rook", "rook", joke[step].say, false, 24.0)


func _yours(delta: float) -> void:
	if held and not _said:
		hud.prompt()
	else:
		hud.prompt("E", "Let go to listen" if held else "Hold to talk")
	if held:
		held_for += delta
		if not words.shows():
			_say_step()
		words.go(delta)
		_said = _said or words.said()
		return
	_quiet += delta
	if words.shows() and not _said:
		pass                                # (he's stopped in the middle of it: it goes on when he presses again)
	if _run(delta):
		_quiet = 0.0
	elif _quiet > 5.5:
		_quiet = 0.0
		_prods()


## They want to hear something.
func _prods() -> void:
	_queue = []
	for e: Array in quiets[_nudge % quiets.size()]:
		_queue.append([e[0], e[1], 0.45 if not _queue.is_empty() else 0.0])
	_nudge += 1


func _answers(of: Dictionary) -> void:
	words.away()
	if String(of.get("then", "")) == "shots":
		_shots()
		return
	_queue = []
	for e: Array in of.back:
		_queue.append([e[0], e[1], 0.45] + (e.slice(2) if e.size() > 2 else []))
	state = THEIRS
	hud.prompt()
	_next()


func _theirs(delta: float) -> void:
	hud.prompt()
	if not _run(delta):
		_begin_next()


func _begin_next() -> void:
	step += 1
	reached.emit({"at": step})
	_said = false
	_quiet = 0.0
	words.away()
	if step >= joke.size():
		_after()
	else:
		state = YOURS
	_sees_from(_seen(step) if state == YOURS else "set")


## The last line of `joke` has had its answer.
func _after() -> void:
	state = LASTS
	last_t = 0.0
	_nudge = 0


## Two shots, out in the fog.
func _shots() -> void:
	state = ASIDE
	_sees_from("set")
	hud.prompt()
	_fires(2, 0.42)
	_queue = [["sgt", "That's Snag.", 1.3], ["snag", "Thought I saw something.", 0.5], ["bump", "He thought he saw something last night. It was me.", 0.45]]
	_next()
	step = joke.size()
	reached.emit({"at": step})


func _fires(n: int, gap: float, loud := -13.0) -> void:
	for i in n:
		var tw := create_tween()
		tw.tween_interval(i * gap + randf_range(0.0, 0.08))
		tw.tween_callback(func() -> void:
			Sfx.play("blaster_clone", loud, 0.05, 0.72)
			place.mist.flash(Vector3(6.0 + randf_range(-3, 3), 0.8, randf_range(-6, 6)), 0.5, 0.3, Color(0.45, 0.65, 1.0)))


# ================================================================ thirty-eight seconds

func _lasts(delta: float) -> void:
	var over := last_t >= SPUN
	if held:
		if over:
			hud.prompt("E", "Let go")
		else:
			hud.prompt()
		held_for += delta
		most_held = maxf(most_held, held_for)
		_talks_on(delta)
		_meanwhile()
		if over and held_for > 0.0 and last_t > SPUN + 6.0:
			# (nobody holds it for ever: he lets go himself)
			held = false
			_releases()
		return
	hud.prompt("E", "Hold to talk")
	if _run(delta):
		_quiet = 0.0
		return
	_quiet += delta
	if last_t <= 0.0:
		# (he hasn't begun with it: nobody can want to know how it goes on)
		if _quiet > 5.5:
			_quiet = 0.0
			_prods()
	elif _quiet > 4.0:
		_quiet = 0.0
		var e: Array = GO_ON[_nudge % GO_ON.size()]
		_nudge += 1
		_queue = [[e[0], e[1], 0.0]]


func _talks_on(delta: float) -> void:
	last_t += delta
	if _bit < LAST.size() and (not words.shows() or words.line == null):
		words.say("rook", "rook", LAST[_bit], false, 0.0)
		# (said as slowly as it takes)
		var l := words.line
		var k := (_bits[_bit] - 0.5) / l.total
		for i in l._times.size():
			l._times[i] *= k
		for b in l._beats:
			b.t = float(b.t) * k
		l.total *= k
	words.go(delta)
	var till := 0.0
	for i in _bit + 1:
		till += _bits[i]
	if last_t >= till and _bit < LAST.size() - 1:
		_bit += 1
		_after_word = 0.0
		words.hush()
	rook.up_to_here = 1.0 if _bit == 2 and words.part() > 0.55 or _bit == 3 and words.part() < 0.4 else 0.0


func _once(key: String, at: float) -> bool:
	if last_t < at or _done_at.has(key):
		return false
	_done_at[key] = true
	return true


## What goes on in the fog while he has the key down.
func _meanwhile() -> void:
	if _once("three", 2.4):
		_want[0] = true
	if _once("five", 4.2):
		_want[2] = true
	if _once("shots", 9.0):
		_fires(3, 0.31)
	if _once("snag", 10.6):
		_mutters("sgt", "That's Snag.")
	if _once("shots2", 15.4):
		_fires(5, 0.17, -15.0)
	if _once("dark", 21.0):
		_want[2] = false
	if _once("a", 23.0):
		_goes_by(0.0, 4.6, 1.0)
	if _once("b", 24.6):
		_goes_by(1.0, 5.6, 1.0)
	if _once("flash", 25.4):
		place.mist.flash(Vector3(-46, 2, 3), 1.6, 1.3)
	if _once("c", 27.5):
		_goes_by(0.6, 5.0, -1.0)
	if _once("d", 31.0):
		_goes_by(0.0, 4.8, 1.0, true)


## Somebody in the trench says something while he goes on talking.
func _mutters(who: String, text: String) -> void:
	backs.say(who, voice(who), text)
	_stay = 1.4


## A droid goes past behind him, on the wrong side of the trench.
func _goes_by(late: float, far: float, way: float, stops := false) -> void:
	var d := DroidRig.create(false, false, false, "blade")
	place.add_child(d)
	var m: Vector3 = place.marks["set"].origin
	var x := m.x - 2.2 - far * 1.12          # (far enough that their heads are in the picture)
	_shapes.append({"rig": d, "x": x, "from": m.z - way * 6.5, "way": way, "t": -late, "stops": stops, "pace": randf_range(2.3, 2.8)})
	d.visible = false


func _goes_quiet() -> void:
	state = GONE
	_over_t = 0.0
	_want = [true, false, false]
	words.away()
	backs.away()
	hud.prompt()
	hud.goal("")
	_queue = [["mutter", "...OFF THE KEY! Rook! They've gone past us, they're behind the...", 0.95]]
	_next()


func _gone(delta: float) -> void:
	_over_t += delta
	if _queue.is_empty() and backs.line == null and _done_at.has("cut"):
		if _over_t > float(_done_at.cut) + 3.4 and not _done_at.has("end"):
			_done_at["end"] = true
			Sfx.play("blade_swing", 0.0)
			hud.black()
			finish({"how": "won", "held": most_held, "let_go": let_go})
		return
	if backs.line != null:
		backs.go(delta)
		if backs.said():
			# in the middle of a word
			backs.cut()
			_done_at["cut"] = _over_t
			Sfx.play("radio_open", -4.0, 0.0, 0.7)
		return
	_wait -= delta
	if _wait <= 0.0 and not _queue.is_empty():
		var e: Array = _queue.pop_front()
		backs.say(e[0], voice(e[0]), e[1], true, 20.0)


# ================================================================ how it looks

func _lamps() -> void:
	var on := [false, false, false]
	match state:
		YOURS:
			var l: int = joke[step].lamp
			if held and l >= 0 and (_said or words.part() > 0.9):
				on[l] = true
			# (he goes on holding it: now they all want to say something)
			if held and _said and held_for > words.clock + 2.0:
				on = [true, true, true]
		THEIRS:
			pass
		LASTS, GONE:
			on = _want.duplicate()
	if _hole_said >= 0 and not held:
		on[_hole_said] = true
	var lit := 0.0
	for i in 3:
		var l: RidgeKit.Lamp = place.radio.lamps[i]
		l.want = 1.0 if on[i] else 0.0
		lit += l.k
	if _off_table != null:
		_off_table.light_energy = OFF_TABLE * (1.0 - 0.3 * lit) * (OFF_TABLE_SGT if _shot == "sgt" else 1.0)


func _lamp_at(i: int) -> Vector3:
	return (place.radio.lamps[i] as Node3D).global_position + Vector3(0, 0.09, 0)


func _figures(delta: float) -> void:
	rook.talks = held
	# (while somebody here is talking to him it's down in front of him, and he has
	# looked away from him again before it comes up)
	_to_himself = 0.0 if _here() else _to_himself + delta
	rook.rests = _to_himself < 0.35
	# His eyes: on the lamp that's lit, else out over the set at nothing much.
	var at: Vector3 = place.marks["set"].origin + Vector3(3.0, 0.9 + 0.12 * sin(_t * 0.31), 0.9 * sin(_t * 0.23))
	if backs.who == "sgt" and backs.shows() and _here():
		at = sgt.global_position + Vector3(0, 1.6, 0)
	elif state == ASIDE and _here():
		at = place.marks["set"].origin + Vector3(9.0, 1.9, 0.8)      # (where that came from)
	elif _hole_said >= 0:
		at = _lamp_at(_hole_said)
	rook.looks_at = _tells(at, delta)
	rook.tick(delta)
	_sergeant(delta)
	for s: Dictionary in _shapes:
		_shape(s, delta)
	_shapes = _shapes.filter(func(s): return not s.has("over"))


func _seen(i: int) -> String:
	return SEEN[i] if joke == JOKE and i < SEEN.size() else "set"


func _sees_from(what: String) -> void:
	if what == _shot or joke != JOKE:
		return
	_shot = what
	var c: Dictionary = place.cams["set"]
	var f: Vector3 = place.marks["set"].origin
	var from: Vector3 = c.at if what == "set" else f + (SHOTS[what][0] as Vector3)
	_eye = Transform3D(Basis.IDENTITY, from).looking_at(c.look if what == "set" else f + (SHOTS[what][1] as Vector3))
	_fov = c.fov if what == "set" else SHOTS[what][2]


## What he does with himself while he tells it: he leans in, his fist goes along
## with some of the words, and he looks at a lamp when it comes on. Gives back
## where he looks (`at`: else).
func _tells(at: Vector3, delta: float) -> Vector3:
	rook.tells = held and words.shows()
	rook.stoops = 0.0
	rook.beat = Vector3.ZERO
	if joke != JOKE:
		return at
	for i in 3:
		var on: bool = (place.radio.lamps[i] as RidgeKit.Lamp).want > 0.5
		if on and not _lit[i]:
			_glance = i
			_glance_t = 1.3
		_lit[i] = on
	_glance_t -= delta
	var last := state == LASTS
	var n := _bit if last else step
	var said := words.part() if words.shows() else 0.0
	_after_word = _after_word + delta if said >= 0.999 else 0.0
	if held:
		for b: Array in BEATS["last" if last else "joke"].get(n, []):
			if said > float(b[0]) and (said < float(b[1]) or float(b[1]) > 1.0 and _after_word < HOLDS_IT):
				rook.beat = b[2]
	if last and held and last_t < SPUN:
		var f: Vector3 = place.marks["set"].origin
		match n:
			1:                   # (all round him)
				return f + Vector3(4.0, 1.3, lerpf(-3.2, 3.4, smoothstep(0.1, 0.9, said)))
			4:                   # (as the sergeant in it has a look at him)
				rook.stoops = 4.0 * smoothstep(0.1, 0.4, said)
				return f + Vector3(0.62, 0.70, 0.02)
	return _lamp_at(_glance) if _glance_t > 0.0 and _hole_said < 0 and not _here() else at


const SGT_LOOKS := [Vector3(9.0, 1.4, 1.2), Vector3(8.0, 1.6, -3.4), Vector3(9.0, 1.2, 4.0)]    ## over the wall, from where he stands

## The sergeant listens with half an ear: he looks out over the wall, down at
## Rook, takes his weight onto his other leg, and at the shots he's round at once.
func _sergeant(delta: float) -> void:
	_sgt_t -= delta
	if _sgt_t <= 0.0:
		_sgt_t = randf_range(3.6, 7.0)
		_sgt_at = (_sgt_at + randi_range(1, 3)) % 4
		if randf() < 0.55:
			sgt_body.shift()
	var to: Vector3 = sgt.global_position + (SGT_LOOKS[_sgt_at % 3] as Vector3)
	if _sgt_at == 3 or state == OPENS and _queue.size() > 0:
		to = rook.rig.global_position + Vector3(0, 1.2, 0)
	if state == ASIDE and _here():
		to = sgt.global_position + Vector3(9.0, 1.5, 3.4)
	sgt_body.gaze = to


## Is it the sergeant he has to do with, and not whoever is on the wire?
func _here() -> bool:
	var sgt_said := backs.who == "sgt" and backs.said()
	match state:
		OPENS:
			return not (_queue.is_empty() and sgt_said)
		ASIDE:
			return not _queue.is_empty() and _queue[0][0] == "sgt" or backs.who == "sgt" and backs.shows() and not sgt_said
	return false


func _shape(s: Dictionary, delta: float) -> void:
	s.t += delta
	if s.t < 0.0:
		return
	var d: DroidRig = s.rig
	d.visible = true
	var gone: float = s.pace * s.t
	var stop := 5.6
	if s.stops and gone > stop:
		d.drive("idle_crouching", 1.0, 0.3)
		gone = stop
		d.rotation.y = lerp_angle(d.rotation.y, PI * 0.5, 1.0 - exp(-3.0 * delta))
	else:
		d.drive("blade/run" if d is BladeRig else "run_forward", 0.62, 0.0)
		d.rotation.y = 0.0 if s.way > 0.0 else PI
	var z: float = s.from + s.way * gone
	d.position = place.on(s.x, z)
	if gone > 14.0:
		s["over"] = true
		d.queue_free()


func _look(delta: float) -> void:
	var push := smoothstep(0.0, SPUN, last_t) if state in [LASTS, GONE] else 0.0
	var m := Vector2.ZERO
	if not pad.is_valid() and is_inside_tree():
		var v := get_viewport()
		m = (v.get_mouse_position() / v.get_visible_rect().size - Vector2(0.5, 0.5)).limit_length(0.7)
	_mouse = _mouse.lerp(m, 1.0 - exp(-3.0 * delta))
	var t := _eye.translated_local(Vector3(_mouse.x * 0.10, -_mouse.y * 0.05, 0))
	t = t.rotated_local(Vector3.UP, -_mouse.x * 0.05 + 0.004 * sin(_t * 0.7)).rotated_local(Vector3.RIGHT, -_mouse.y * 0.035 + 0.003 * sin(_t * 0.9 + 1.0))
	cam.transform = t
	# (closer, but the lamps stay in it, and so do the heads of whoever goes by)
	cam.fov = lerpf(_fov, _fov * CLOSER, push)
	cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(LIFTS * push))


func _place_words(delta: float) -> void:
	var k := maxf(hud.scale.x, 0.01)
	var head := rook.rig.global_position + Vector3(0, 1.40, 0)
	if rook.body != null:
		head = rook.body.head * Vector3(0, 1.84, 0)
	# (by the side of his head at the end, or it'd be in front of what goes on behind him)
	words.side = -1 if state == LASTS else 0
	if state == LASTS:
		head = rook.body.head * Vector3(-0.17, 1.66, 0)
	words.at(cam.unproject_position(head) / k, delta)
	var p := head
	var h: int = RidgeMen.HOLE.get(backs.who, -1)
	if h >= 0:
		p = _lamp_at(h)
	elif backs.who == "sgt" and sgt_body != null:
		p = sgt_body.head * Vector3(0.0, 1.70, 0) + cam.global_basis.x * -0.15
	backs.side = -1 if h < 0 and backs.who == "sgt" else 0
	if held and backs.line != null and h < 0:
		backs.go(delta)
		if backs.said():
			_stay -= delta
			if _stay <= 0.0:
				backs.hush()
				backs.away()
	backs.at(cam.unproject_position(p) / k, delta)
