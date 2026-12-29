class_name VetPlace
extends LivePlace
## A place of the Christophsis chapter: a LivePlace with what they all share.
## A sky to start from, the two men and the pilot by their roles, and the cues
## every one of them knows:
##   [do double 4]                 the headache: everything twice for 4 seconds
##   [do double 8 bad]             ... and worse than it has been
##   [do filter 100 97 91 3]       the filters of you, the first and the second man, running to those numbers in 3 seconds
##   [do filter men 12 14 3]       ... of the two men (you have a respirator on)
##   [do filter own 6 1]           ... of the one who stays, and nobody else's
##   [do filter off]
##   [do goal Reach the lift]      the goal at the top of the screen, [do goal] takes it down
##   [do chose first]              the respirator is his (Veteran.chose): first, second or cant

var hud: VetHud
var rng := RandomNumberGenerator.new()
var _air := [100.0, 100.0, 100.0]
var _air_from := [100.0, 100.0, 100.0]
var _air_to := [100.0, 100.0, 100.0]
var _air_t := 0.0
var _air_secs := 0.0
var _air_on := false
var _who := [true, true, true]     # whose filter is on the screen


func _init() -> void:
	rng.seed = 1140
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("34435c")
	env.ambient_light_energy = 0.9
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.05
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35


## Stand one of the chapter's men on a mark: person("first", "door", {"pack": true}).
func person(role: String, on: String, more := {}) -> TrooperRig:
	var r := VetMen.make(self, role, more)
	if marks.has(on):
		r.transform = marks[on]
	men[role] = r
	return r


func tick(delta: float) -> void:
	if _air_on and _air_t < _air_secs:
		_air_t = minf(_air_secs, _air_t + delta)
		for i in 3:
			_air[i] = lerpf(_air_from[i], _air_to[i], _air_t / maxf(_air_secs, 0.01))
		_show_air()


func corner() -> Rect2:
	return hud.goal_rect() if hud != null else Rect2()


func cue(what: String, args := []) -> bool:
	match what:
		"double":
			var bad: bool = args.size() > 1 and String(args[1]) == "bad"
			DoubleVision.over(self, float(args[0]) if args.size() > 0 else 4.0, 1.7 if bad else (float(args[1]) if args.size() > 1 else 1.0))
			return true
		"filter":
			_filter(args)
			return true
		"goal":
			_need_hud()
			var said := " ".join(PackedStringArray(args)).split("|")          # ([do goal Find it | Required: all three alive])
			hud.goal(said[0].strip_edges(), said[1].strip_edges() if said.size() > 1 else "")
			return true
		"chose":
			Veteran.chose(String(args[0]) if not args.is_empty() else "cant")
			return true
	return false


## The filters now: you, the first man, the second.
func air() -> Array:
	return _air


func _filter(args: Array) -> void:
	if args.is_empty() or String(args[0]) == "off":
		_air_on = false
		if hud != null:
			hud.filters([])
		return
	var to := _air_to.duplicate()
	var rest := args
	match String(args[0]):
		"men":
			_who = [false, true, true]
			rest = args.slice(1)
			to[1] = float(rest[0])
			to[2] = float(rest[1])
			rest = rest.slice(2)
		"own":
			var i := 2 if Veteran.role_of("lost") == "second" else 1
			_who = [false, i == 1, i == 2]
			to[i] = float(args[1])
			rest = args.slice(2)
		_:
			_who = [true, true, true]
			to = [float(args[0]), float(args[1]), float(args[2])]
			rest = args.slice(3)
	_air_on = true
	_air_from = _air.duplicate()
	_air_to = to
	_air_secs = float(rest[0]) if not rest.is_empty() else 0.0
	_air_t = 0.0
	if _air_secs <= 0.0:
		_air = _air_to.duplicate()
	_show_air()


func _need_hud() -> void:
	if hud == null:
		hud = VetHud.new()
		add_child(hud)


func _show_air() -> void:
	_need_hud()
	var rows := []
	for i in 3:
		if _who[i]:
			rows.append(["You" if i == 0 else Veteran.name_of("first" if i == 1 else "second"), _air[i]])
	hud.filters(rows)
