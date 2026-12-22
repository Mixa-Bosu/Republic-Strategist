class_name LaatLoader
extends Control
## The loading scene before a ground battle (Casper, Dec 20): the screen
## fades to white cloud, the gunship flies out of it with the detachment
## hanging on in her bay, and she sinks back into the cloud. The battle is
## built behind the white, and the white clears onto the field.
##
## The ride always runs its full length, and a click or a key skips it.
##
## v0.104.5 (Casper: "Lots of stuttering before the troops land, remember you
## can use the idle time at the end of the gunship animation ... to load
## things to make it smoother"): the battle's files are read in the
## background while she flies (BattleLoads), so the build behind the white is
## short, and the landing is held behind the white for a few frames in which
## every part of it is drawn once (DropOff.rehearse), so nothing is drawn for
## the first time where it can be seen.

signal finished

const WHITE := Color(0.93, 0.95, 0.98)
const FADE_IN := 0.5       ## the screen going white before the ride
const FADE_OUT := 0.8      ## the white clearing onto the battlefield
const SKIP_AFTER := 0.7    ## seconds of ride before a click skips it
const LISTEN := 40.0       ## seconds from the build that BattleLoads goes on listening (the landing, the first moves)

var stage: CineStage
var _white: ColorRect
var _text: Control
var _where: Label
var _line: Label
var _load: Label
var _state := ""           # "", "in", "build", "ride", "leave", "warm", "out"
var _t := 0.0
var _party: Array = []
var _begin := Callable()
var _wind: AudioStreamPlayer
var _beds: Array = []          # [player, dB]: the weather outside (rain, wind) on this ride
var _look := "day"         # CineWeather's look for this ride (the world's weather)
var _world := ""           # the planet she is bound for (BattleLoads' list)
var _drop: DropOff         # the landing, held behind the white while it is rehearsed
var _warm := 0
var _rides := 0

## What the next ride is told on top of who is aboard: how many gunships fly
## (`ships`, `others`), and whether it starts at the leader shutting his
## comlink off (`from`, `heard`, `heard_from`, `says`). CineLaat.drop() has
## the list. Whoever starts the ride sets it just before play(); it is
## forgotten when that ride is over.
var handover := {}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	stage = CineStage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.ended.connect(_on_ride_over)
	add_child(stage)
	_white = ColorRect.new()
	_white.color = Color(WHITE, 0.0)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_white)

	# The small print: where she's bound, bottom left, and the loading tick.
	_text = Control.new()
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.modulate.a = 0.0
	add_child(_text)
	# A soft shadow along the bottom, so the words read over cloud and hull alike.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.04, 0.08, 0.0))
	grad.set_color(1, Color(0.02, 0.04, 0.08, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_top = 1.0
	shade.anchor_bottom = 1.0
	shade.anchor_right = 1.0
	shade.offset_top = -190
	_text.add_child(shade)
	var bar := ColorRect.new()
	bar.color = UITheme.ORANGE
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 44
	bar.offset_right = 48
	bar.offset_top = -112
	bar.offset_bottom = -46
	_text.add_child(bar)
	_line = _label("GUNSHIP INBOUND", 15, Color(0.86, 0.9, 0.96))
	_line.anchor_top = 1.0
	_line.anchor_bottom = 1.0
	_line.offset_left = 60
	_line.offset_top = -116
	_line.offset_bottom = -94
	_where = _label("", 40, Color.WHITE)
	_where.anchor_top = 1.0
	_where.anchor_bottom = 1.0
	_where.offset_left = 60
	_where.offset_top = -98
	_where.offset_bottom = -44
	_load = _label("", 14, Color(0.86, 0.9, 0.96, 0.9))
	_load.anchor_left = 1.0
	_load.anchor_right = 1.0
	_load.anchor_top = 1.0
	_load.anchor_bottom = 1.0
	_load.offset_left = -330
	_load.offset_right = -44
	_load.offset_top = -70
	_load.offset_bottom = -46
	_load.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(text: String, px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.font(600 if px > 20 else 500))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.08, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_child(l)
	return l


## Fly `party` (troopers, most senior first) down to `where`; `begin` starts
## the battle once the gunship is back in the cloud. look: the weather she
## flies through (CineWeather.look_for(planet)); the classic ride is always
## a clear day. world: the planet's id, for the files its battle reads.
## whited: the screen is in the cloud's white already (the loading scene in
## the hangar ended in it), so the ride starts behind it at once.
func play(party: Array, where: String, begin: Callable, look := "day", world := "", whited := false) -> void:
	_party = party
	_begin = begin
	_world = world
	_look = look if CineLaat.style() == "full" else "day"
	# The cloud the screen is lost in has this world's colour (dark at night).
	var veil: Color = CineWeather.look(_look).veil
	_white.color = Color(veil.r, veil.g, veil.b, 0.0)
	_where.text = where.to_upper()
	var ships := clampi(int(handover.get("ships", 1)), 1, 1 + CineLaat.WING_A.size())
	var aboard := mini(party.size(), CineLaat.SPOTS.size())
	for k in ships - 1:
		var others: Array = handover.get("others", [])
		aboard += mini((others[k] as Array).size(), CineLaat.SPOTS.size()) if k < others.size() else 0
	_line.text = ("GUNSHIP INBOUND  //  %d ABOARD" % aboard) if ships == 1 else ("%d GUNSHIPS INBOUND  //  %d ABOARD" % [ships, aboard])
	_text.modulate.a = 0.0
	_white.color.a = 1.0 if whited else 0.0
	_state = "build" if whited else "in"
	_t = 0.0
	show()


func is_playing() -> bool:
	return _state != ""


func _process(delta: float) -> void:
	if _state == "":
		return
	_t += minf(delta, 0.05)     # (a long frame, like the build, mustn't eat a fade)
	match _state:
		"in":
			_white.color.a = clampf(_t / FADE_IN, 0.0, 1.0)
			if _t >= FADE_IN:
				# One frame of pure white on screen, then build behind it.
				_state = "build"
				_t = 0.0
		"build":
			if _t > 0.0:
				stage.play("drop", {"party": _party, "look": _look, "handover": handover})
				_wind = Sfx.loop("gunship_ride", self, -7.0)
				for bed in CineWeather.beds(CineWeather.look(_look)):
					_beds.append([Sfx.loop(String(bed[0]), self, -40.0), float(bed[1])])
				_white.color.a = 0.0      # the shot starts in the white itself
				_state = "ride"
				_t = 0.0
				BattleLoads.ahead(_world)
		"ride":
			var left := stage.shot.length - stage.time if stage.shot != null else 0.0
			_text.modulate.a = CineKit.ramp(_t, 1.3, 2.0) * CineKit.ramp(left, 0.9, 1.6)
			# The battle's files, read behind the ride.
			BattleLoads.tick()
			_load.text = ("LOADING" + ".".repeat(1 + int(_t * 2.0) % 3) + "    " if BattleLoads.left() > 0 else "") + "CLICK TO SKIP"
			if _wind != null:
				_wind.volume_db = lerpf(-30.0, -7.0, CineKit.ramp(_t, 0.0, 1.5) * CineKit.ramp(left, 0.0, 1.2)) + Sfx.duck()
			# The weather outside: her rain or her wind (CineWeather.beds).
			for bed in _beds:
				if bed[0] != null:
					(bed[0] as AudioStreamPlayer).volume_db = lerpf(-40.0, CineWeather.RIDE_BED_DB + float(bed[1]),
						CineKit.ramp(_t, 0.0, 1.5) * CineKit.ramp(left, 0.0, 1.2)) + Sfx.duck(false, true)
		"leave":
			# Skipped: straight into the cloud.
			_white.color.a = clampf(_t / 0.25, 0.0, 1.0)
			_text.modulate.a = minf(_text.modulate.a, 1.0 - _white.color.a)
			if _t >= 0.25:
				_land()
		"warm":
			# The landing waits behind the white while it is drawn once through.
			if _drop != null and is_instance_valid(_drop) and _drop.rehearse(_warm):
				_warm += 1
			else:
				if _drop != null and is_instance_valid(_drop):
					_drop.release()
				_drop = null
				_state = "out"
				_t = 0.0
		"out":
			_white.color.a = 1.0 - CineKit.ramp(_t, 0.1, 0.1 + FADE_OUT)
			if _t >= 0.1 + FADE_OUT:
				_state = ""
				hide()
				finished.emit()


func _on_ride_over() -> void:
	if _state == "ride":
		_land()


## She's in the cloud: build the battle behind the white, then clear it.
func _land() -> void:
	_white.color.a = 1.0
	_text.modulate.a = 0.0
	if _wind != null:
		_wind.queue_free()
		_wind = null
	for bed in _beds:
		if bed[0] != null:
			(bed[0] as AudioStreamPlayer).queue_free()
	_beds = []
	_state = "warm"
	_t = 0.0
	_warm = 0
	var begin := _begin
	_begin = Callable()
	_party = []
	handover = {}
	BattleLoads.stop()
	BattleLoads.listen()
	if begin.is_valid():
		begin.call()
	# (The ride goes only now: the landing has the same gunship, and reading
	# her off the disk a second time was a fifth of the wait.)
	stage.clear()
	BattleLoads.drop()
	_drop = DropOff.current if DropOff.current != null and is_instance_valid(DropOff.current) and DropOff.current.playing else null
	if _drop != null:
		_drop.hold()
	# What its landing and first moments read is worth knowing too.
	_rides += 1
	var ride := _rides
	get_tree().create_timer(LISTEN).timeout.connect(func():
		if ride == _rides:
			BattleLoads.learn())
	_t = 0.0


func _input(event: InputEvent) -> void:
	if _state == "" or not visible:
		return
	var pressed := false
	if event is InputEventMouseButton or event is InputEventJoypadButton:
		pressed = event.pressed
	elif event is InputEventKey:
		pressed = event.pressed and not event.echo
	if pressed:
		get_viewport().set_input_as_handled()
		if _state == "ride" and _t >= SKIP_AFTER:
			_state = "leave"
			_t = 0.0
	elif event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
