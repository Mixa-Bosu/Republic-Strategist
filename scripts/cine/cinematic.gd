class_name Cinematic
extends Control
## Plays a run of 3D shots full screen, like a cutscene in a film: black
## bars top and bottom, a title in the corner, hard cuts between the shots,
## in from black and out to black. Space battles open with one.
## Holding a key or the mouse skips it (SkipHold). Nothing in 3D is drawn behind it while it plays.

signal finished

const BAR := 0.1           ## each black bar, as a part of the screen's height
const FADE := 0.45
const WARM_MOST := 3.0     ## seconds the pictures of `warm` may take, all of them together
const WARM_SIZE := Vector2i(160, 90)   ## and how large they are drawn

var stage: CineStage
var _curtain: ColorRect
var _back: ColorRect
var _bars: Array = []
var _title: Label
var _sub: Label
var _words_t := 99.0   ## seconds since the words on screen began
var _hint: Label               # LOADING, beside the skip ring
var _hold: SkipHold
var skipped := false           ## you have had enough of this one (until the next begins)
var _shots: Array = []     # [[CineShot, seconds], ...], built before the first frame
var _seq: Array = []
var _i := 0
var _state := ""           # "", "build", "warm", "play", "leave", "out"
var _t := 0.0
var _shot_t := 0.0
var _total := 0.0
var _then := Callable()
var _warm: Array = []      ## seconds of the first shot that are still to be drawn behind the black
var _warm_from := 0        ## when that began (ms)
var _covers := false       ## nothing in 3D is drawn on the screen behind it
var _veil := Color.BLACK   ## what the last shot is lost in (an entry's `veil`: the gunship ride's cloud)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_back = ColorRect.new()
	_back.color = Color.BLACK
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	stage = CineStage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.running = false       # the sequence moves the shots itself
	stage._say.bars = BAR
	add_child(stage)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 1.0 - BAR
		bar.anchor_bottom = BAR if top else 1.0
		add_child(bar)
		_bars.append(bar)
	# The words sit in the bottom bar, clear of the picture (with a whole
	# fleet in the frame there is no quiet corner left for them).
	_title = _label(26, Color.WHITE, 600)
	_title.anchor_top = 1.0
	_title.anchor_bottom = 1.0
	_title.offset_left = 56
	_title.offset_top = -70
	_title.offset_bottom = -36
	_sub = _label(14, Color(0.8, 0.86, 0.95), 500)
	_sub.anchor_top = 1.0
	_sub.anchor_bottom = 1.0
	_sub.offset_left = 57
	_sub.offset_top = -35
	_sub.offset_bottom = -13
	_hint = _label(13, Color(0.7, 0.76, 0.86, 0.8), 500)
	_hint.anchor_left = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -420 - SkipHold.SIZE.x
	_hint.offset_right = -44 - SkipHold.SIZE.x
	_hint.offset_top = -52
	_hint.offset_bottom = -26
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hold = SkipHold.new(true).corner(true, Vector2(40, 14))
	_hold.skipped.connect(skip)
	add_child(_hold)
	_curtain = ColorRect.new()
	_curtain.color = Color(0, 0, 0, 0)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_curtain)


func _label(px: int, col: Color, weight: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UITheme.font(weight))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Play a sequence: a list of {shot, opts, secs} (secs = how long to stay on
## it; left out, the shot's own length). An entry can carry a `title` and
## `sub` of its own, shown as it starts, and `dip` to come up from black
## (the start of a new scene). `title` and `sub` here are for the first
## entry, if it has none. `then` runs behind black at the end, and the black
## then clears onto whatever it has put on screen. The last entry can carry
## a `veil` (a colour): the end is lost in that instead of black (the white
## of the cloud the gunship ride starts in). An entry's `tick` is called
## every frame it is on screen, and while its `hold` answers true it stays
## on past its seconds (the attack shuttle's crossing, behind which the
## fight is read; the corner says LOADING meanwhile). The first entry's `warm`
## is a list of seconds: a small picture of each is drawn while the screen is
## still black, so that nothing in it is drawn for the first time (which is a
## stop) once it plays.
func play(seq: Array, title: String, sub: String, then: Callable) -> void:
	_then = then
	if seq.is_empty():
		_then = Callable()
		if then.is_valid():
			then.call()
		return
	_seq = seq.duplicate(true)
	_warm = (_seq[0].get("warm", []) as Array).duplicate()
	_veil = _seq[-1].get("veil", Color.BLACK)
	if title != "" and String(_seq[0].get("title", "")) == "":
		_seq[0]["title"] = title
		_seq[0]["sub"] = sub
	_title.text = ""
	_sub.text = ""
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_hint.modulate.a = 0.0
	_hold.modulate.a = 0.0
	_hold.reset()
	skipped = false
	_curtain.color = Color(0, 0, 0, 1.0)
	_back.color = Color.BLACK
	_hint.z_index = 0
	_bars_to(0.0)
	_state = "build"
	_t = 0.0
	show()


func is_playing() -> bool:
	return _state != ""


## Stops at once with nothing after it (a load, or the title screen): the
## shots go and `then` is dropped, since what it would open is gone.
func cancel() -> void:
	if _state == "" and not visible:
		return
	stage.clear()
	for e in _shots:
		if is_instance_valid(e[0]) and not (e[0] as Node).is_queued_for_deletion():
			(e[0] as Node).queue_free()
	_shots.clear()
	_seq = []
	_then = Callable()
	_state = ""
	modulate.a = 1.0
	_cover(false)
	hide()


## It fills the screen, so the hub behind it needn't be drawn: from the moment
## a shot is up until what follows is put there.
func _cover(yes: bool) -> void:
	if yes == _covers or not is_inside_tree():
		return
	_covers = yes
	get_viewport().disable_3d = yes


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_cover(false)
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_cover(is_visible_in_tree() and _state in ["warm", "play", "leave"])


func _process(delta: float) -> void:
	if _state == "":
		return
	var dt := minf(delta, 0.1)
	_t += dt
	match _state:
		"build":
			# A black frame is on screen: build every shot now, so the cuts
			# between them cost nothing.
			_shots.clear()
			_total = 0.0
			for item in _seq:
				var s := CineShots.make(String(item.shot), item.get("opts", {}))
				if s != null:
					var secs := float(item.get("secs", s.length))
					_shots.append([s, secs, String(item.get("title", "")), String(item.get("sub", "")), bool(item.get("dip", false)),
						item.get("tick", Callable()), item.get("hold", Callable())])
					_total += secs
			_seq = []
			if _shots.is_empty():
				_end()
				return
			_i = 0
			_shot_t = 0.0
			stage.show_shot(_shots[0][0])
			_words(0)
			_t = 0.0
			_cover(true)
			if _warm.is_empty():
				_state = "play"
			else:
				_state = "warm"
				_warm_from = 0
				# (Back to the beginning in the end, twice: what goes by the time
				# that has passed since the last picture is at rest there then.)
				_warm += [0.0, 0.0]
				stage._vp.size = WARM_SIZE
		"warm":
			if _warm_from == 0:
				_warm_from = Time.get_ticks_msec()
			var took := (Time.get_ticks_msec() - _warm_from) / 1000.0
			if took > WARM_MOST:
				_warm = _warm.slice(-2)
			(_shots[0][0] as CineShot).frame(float(_warm.pop_front()), 0.0)
			_hint.text = "LOADING" + ".".repeat(1 + int(took * 2.0) % 3)
			_hint.modulate.a = CineKit.ramp(took, 0.7, 1.0) * 0.9
			_hint.z_index = 1       # (over the black)
			if _warm.is_empty():
				stage._fit()
				_hint.modulate.a = 0.0
				_hint.z_index = 0
				_state = "play"
				_t = 0.0
		"play":
			_shot_t += dt
			stage.advance(dt)
			var tick: Callable = _shots[_i][5]
			if tick.is_valid():
				tick.call()
			# (Held: its end, and the sequence's, move off by as much.)
			var hold: Callable = _shots[_i][6]
			var held := hold.is_valid() and bool(hold.call())
			if held and _shot_t > float(_shots[_i][1]) - FADE - 0.2:
				_shots[_i][1] = float(_shots[_i][1]) + dt
				_total += dt
			_hint.text = ("LOADING" + ".".repeat(1 + int(_t * 2.0) % 3) if held else "")
			if _shot_t >= float(_shots[_i][1]):
				if _i + 1 >= _shots.size():
					# (The curtain is closed, in the last shot's veil: it stays so.)
					_state = "leave"
					_t = 0.0
					_curtain.color = Color(_veil.r, _veil.g, _veil.b, 1.0)
					_bars_to(1.0)
					return
				else:
					_i += 1
					_shot_t = 0.0
					stage.show_shot(_shots[_i][0])
					_words(_i)
			var left := _total - _t
			var up := 1.0 - CineKit.ramp(_t, 0.05, 0.05 + FADE)
			var out := CineKit.ramp(left, FADE, 0.0)
			var black := maxf(up, out)
			var tint := _veil if out > up else Color.BLACK
			_curtain.color = Color(tint.r, tint.g, tint.b, _curtain.color.a)
			_bars_to(out)
			# A new scene in the sequence: down to black and up again round the cut.
			if bool(_shots[_i][4]) and _i > 0:
				black = maxf(black, 1.0 - CineKit.ramp(_shot_t, 0.1, 0.5))
			if _i + 1 < _shots.size() and bool(_shots[_i + 1][4]):
				black = maxf(black, CineKit.ramp(float(_shots[_i][1]) - _shot_t, 0.35, 0.0))
			_curtain.color.a = black
			_words_t += dt
			var words_t: float = _words_t - (_shots[_i][0] as CineShot).words_wait
			var words := CineKit.ramp(words_t, 0.9, 1.5) * (1.0 - CineKit.ramp(words_t, 2.7, 3.3))
			_title.modulate.a = words
			_sub.modulate.a = words
			_hint.modulate.a = CineKit.ramp(_t, 1.2, 1.8) * 0.9
			_hold.modulate.a = _hint.modulate.a
		"leave":
			if _curtain.color.a < 0.02:
				_curtain.color = Color(_veil.r, _veil.g, _veil.b, _curtain.color.a)
			_curtain.color.a = maxf(_curtain.color.a, clampf(_t / 0.25, 0.0, 1.0))
			if _curtain.color.r == _veil.r and _curtain.color.g == _veil.g and _curtain.color.b == _veil.b:
				_bars_to(_curtain.color.a)
			if _curtain.color.a >= 0.999:
				_end()
		"out":
			# Black clears onto the battle.
			modulate.a = 1.0 - CineKit.ramp(_t, 0.1, 0.1 + FADE)
			if _t >= 0.1 + FADE:
				_state = ""
				modulate.a = 1.0
				hide()
				finished.emit()


## The black bars go with the last shot into its veil (0 = black, 1 = lost in it).
func _bars_to(k: float) -> void:
	var c := Color.BLACK.lerp(_veil, clampf(k, 0.0, 1.0))
	for bar in _bars:
		(bar as ColorRect).color = Color(c.r, c.g, c.b, 1.0)


## The words of a shot that has some: they fade in and out again from here.
func _words(i: int) -> void:
	if String(_shots[i][2]) == "":
		return
	_title.text = String(_shots[i][2]).to_upper()
	_sub.text = String(_shots[i][3]).to_upper()
	_words_t = 0.0


## Behind black: the shots go, the next thing is put on screen.
func _end() -> void:
	_cover(false)
	_curtain.color.a = 1.0
	# (All of it is the veil now, so that the fade out of it has no darker middle.)
	_back.color = _veil
	_title.modulate.a = 0.0
	_sub.modulate.a = 0.0
	_hint.modulate.a = 0.0
	_hold.modulate.a = 0.0
	stage.clear()
	for e in _shots:
		if is_instance_valid(e[0]) and not (e[0] as Node).is_queued_for_deletion():
			(e[0] as Node).queue_free()
	_shots.clear()
	var then := _then
	_then = Callable()
	if then.is_valid():
		then.call()
	_state = "out"
	_t = 0.0


func _input(event: InputEvent) -> void:
	if _state == "" or not visible:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if _state == "play" and _t > 0.5 or not event.is_pressed():
			_hold.feed(event)


## To the end of it, whatever shot it is at.
func skip() -> void:
	if _state == "play":
		skipped = true
		_state = "leave"
		stage.hush()
		_t = 0.0
