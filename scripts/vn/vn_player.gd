extends Control
## Plays a story: background, character sprites, dialogue box and choices.
## Art is looked up by name, and a placeholder is drawn when a file is missing,
## so dropping a PNG with the right name into assets/ is all it takes.
##
## Motion: the pictures stay still pictures and the stage moves around them.
## Sprites slide in and out, backgrounds cross-fade and drift, whoever speaks
## steps forward a touch, and a script can shake the screen, flash it, fade to
## black, push the camera in, wash the scene in a colour, raise an alarm and add
## drifting particles (the commands are listed in scripts/vn/story.gd). The
## MOTION button beside Skip turns the moving parts off for anyone they bother.

signal finished
## [holocall hc_army hc_navy]: the scene goes see-through to the command room,
## where main.gd stands these people on the holotable as holograms.
## [holocall off] (or the story ending) sends an empty list.
signal holocall(ids: Array)
## Esc in a scene that plays in real time: the game's menu, please.
signal menu_wanted
## [film brief ...]: main.gd plays this cutscene over the story (Cinematic), and
## calls `then` once it is over or skipped.
signal film(seq: Array, then: Callable)

const BG_DIR := "res://assets/vn/backgrounds/"
const CHAR_DIR := "res://assets/vn/characters/"
const CHARACTERS_FILE := "res://data/characters.json"
const SLOTS := {"left": 0.22, "center": 0.5, "right": 0.78}
## Voices that come in over the comm even when nobody is on the holotable
## (and the men of the other regiments: Cast.ALLIES).
const ON_THE_RADIO := ["greystar"]
const PREFS := "user://ui.cfg"
## The backdrop is this much bigger than the screen on every side, so a shake
## never shows an edge.
const OVERSCAN := 48.0
const SLIDE := 150.0            # pixels a sprite travels on its way in or out
const BG_FADE := 0.6            # seconds a background takes to cross-fade
const DIM := Color(0.6, 0.6, 0.68)
const TINTS := {
	"white": Color(1, 1, 1), "black": Color(0, 0, 0), "red": Color(0.95, 0.16, 0.12),
	"blue": Color(0.35, 0.62, 1.0), "orange": Color(1.0, 0.62, 0.2), "green": Color(0.4, 0.95, 0.5),
	"gold": Color(1.0, 0.82, 0.35), "cold": Color(0.45, 0.7, 0.95),
}
## Where the camera pushes in to, as a part of the screen.
const FOCUS := {
	"center": Vector2(0.5, 0.45), "left": Vector2(0.22, 0.4), "right": Vector2(0.78, 0.4),
	"top": Vector2(0.5, 0.2), "bottom": Vector2(0.5, 0.8),
}


## A scene with no picture yet still gets a mood: a pool of light in the scene's
## colour, a floor, a slow haze and dark corners. The colour comes in as the
## rectangle's own, so the cross-fade still works.
const MOOD_SHADER := "
shader_type canvas_item;
uniform float room = 1.0;       // 1 = indoors (wall seams, a floor), 0 = open air
void fragment() {
	vec3 tint = COLOR.rgb;
	float horizon = 0.63;
	float pool = exp(-pow((UV.y - horizon) * 3.0, 2.0)) * exp(-pow((UV.x - 0.5) * 1.5, 2.0));
	vec3 c = tint * (0.08 + 0.5 * pool);
	if (UV.y > horizon) {
		c *= mix(1.0, 0.3, smoothstep(horizon, 1.0, UV.y));
	} else {
		c += tint * room * smoothstep(0.01, 0.0, abs(fract(UV.x * 7.0 + 0.5) - 0.5)) * 0.05 * pool;
	}
	c += tint * (sin(UV.x * 9.0 + TIME * 0.11) * sin(UV.y * 7.0 - TIME * 0.07) * 0.5 + 0.5) * 0.03;
	float corners = smoothstep(0.95, 0.3, length((UV - 0.5) * vec2(1.25, 1.0)));
	COLOR = vec4(c * mix(0.3, 1.0, corners), 1.0);
}
"
## The colour of a scene with no picture, by what its name says it is.
const MOODS := [
	["lab", Color(0.35, 0.75, 0.7)], ["medbay", Color(0.6, 0.78, 0.9)], ["hangar", Color(0.5, 0.62, 0.8)],
	["cockpit", Color(0.3, 0.45, 0.8)], ["comms", Color(0.35, 0.7, 0.75)], ["canyon", Color(0.95, 0.62, 0.38)],
	["outpost", Color(0.9, 0.66, 0.42)], ["orbit", Color(0.3, 0.4, 0.75)], ["space", Color(0.3, 0.4, 0.75)],
	["corvette", Color(0.75, 0.4, 0.35)], ["bridge", Color(0.4, 0.55, 0.85)],
]
const OUTDOORS := ["canyon", "outpost", "orbit", "space", "plain", "field"]


## One sprite on the stage. The numbers are what moves; the picture never does.
class Actor:
	extends RefCounted
	var node: Control
	var x := 0.5        # its mark, 0 to 1 across the screen
	var dx := 0.0       # pixels off its mark (slides)
	var dy := 0.0       # pixels off the floor (hops, rising in)
	var alpha := 1.0
	var lit := true     # speaking, or nobody has spoken yet
	var glow := 1.0     # 0 dimmed, 1 lit; follows lit a little behind
	var phase := 0.0    # so no two sprites breathe in step
	var half := 200.0   # half its width on the stage, in pixels
	var tween: Tween


var _steps: Array = []
var _labels := {}
var _i := 0
var _typing := false
var _says := ""              # who has the words in the box, "" for nobody
var _line: Speech           # what is being said: types it, stops for breath, hums
var _holo: Array = []       # who is on the holotable ([holocall]): they sound like a comlink
var _waiting := false
var _ahead := {}                 # mark -> label: where the story catches up with you ([ahead])
var _characters := {}
var _sprites := {}  # character id -> Actor
var _leaving: Array = []  # Actors on their way out

var _motion := true
var _clock := 0.0
var _filming := false       # a [film] is on: the story waits behind it
var _film_low := false      # ...and somebody in it is talking: the music stays down
var _hold := 0.0            # a [wait] or a fade to black still running
var _goes_dark := false     # (it is the fade)
var _zoom := 1.0
var _focus := Vector2(0.5, 0.45)
var _zoom_tween: Tween
var _shake_amp := 0.0
var _shake_len := 1.0
var _shake_left := 0.0
var _shake_off := Vector2.ZERO
var _bg_age := 0.0          # seconds this background has been up (its drift)
var _wash_col := Color(0, 0, 0)
var _wash_want := 0.0       # how strong the colour wash should be
var _wash_a := 0.0
var _wash_pulse := false    # true for an alarm

## What you hear of a place, under the words and the music: [background, sound,
## dB] (the first one its name begins with). The rooms of a ship are the ones
## you walk through (RoomSound).
const PLACES := [["mixoo_command", "room_war", -12.0], ["mixoo_medbay", "room_hall", -14.0], ["chip_scan", "room_hall", -14.0], ["mixoo_hangar", "room_hangar", -11.0], ["mixoo", "room_hall", -12.0],
	["bastion_hangar", "room_hangar", -9.0], ["bastion", "room_hall", -10.0], ["convoy_hold", "room_hangar", -9.0], ["separatist_lab", "room_reactor", -7.0],
	["stasis_pod", "bacta_tank", 0.0], ["venator_bridge_damaged", "fire_loop", -12.0], ["venator_bridge", "room_war", -11.0], ["outpost_comms", "console_work", 0.0],
	["anaxes_orbit", "room_war", -13.0], ["anaxes", "wind_light", -15.0], ["memory_street", "street_rain", -11.0], ["memory_steps", "crowd_riot", 0.0]]
const PLACE_FADE := 1.2
var _place_loop: AudioStreamPlayer
var _place_is := ""
var _alarm_loop: AudioStreamPlayer

var _stage: Control
var _bg_rect: TextureRect
var _place_name := ""        # the picture behind the scene, "" when there is none
var _bg_old: TextureRect
var _bg_tween: Tween
var _bg_placeholder: ColorRect
var _bg_label: Label
var _cine: CineStage
var _fx_back: Control
var _fx_front: Control
var _sprite_layer: Control
var _wash: ColorRect
var _flash: ColorRect
var _flash_tween: Tween
var _curtain: ColorRect
var _curtain_tween: Tween
var _box: PanelContainer
var _box_tween: Tween
var _box_look: SpeechShape
var _name: Label
var _text: RichTextLabel
var _next_hint: Label
var _choices: VBoxContainer
var _motion_btn: Button
var _music: StoryMusic
var _back: ColorRect
var _holocall := false       # the room shows through (a [holocall])

## From [place ...] on, a story isn't told in pictures but played, in 3D and in
## real time (its commands are in live_stage.gd).
var live: LiveStage
var paused := false:         # the game's menu is over it
	set(yes):
		paused = yes
		if live != null:
			live.paused = yes
var _live_line := false      # what's being said is said in there
var _wait := {}              # {what, words, t}: [wait_for] and the like
var _opening: Array = []     # the [place ...] about to be built
var _settle := 0             # frames a new place stays behind the black
var _lift := false           # and it's ours to lift, not the script's
var _timer := []             # [seconds, label] of the choice to come
var _picks: Array = []       # the labels of the live choice's answers
var _choice_rows: VBoxContainer
var _skip_btn: SkipHold
var _skip_to := ""           # the label Skip goes to ([skip label]); "": the end of the story, "no": nowhere


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var data = JSON.parse_string(FileAccess.get_file_as_string(CHARACTERS_FILE))
	if typeof(data) == TYPE_DICTIONARY:
		_characters = data
	var prefs := ConfigFile.new()
	if prefs.load(PREFS) == OK:
		_motion = bool(prefs.get_value("story", "motion", true))
	_build()


func _build() -> void:
	var back := ColorRect.new()
	UITheme.fill(back)
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_back = back

	# Everything in the picture sits on the stage, so one shake or one push
	# of the camera moves background, particles and sprites together.
	_stage = Control.new()
	UITheme.fill(_stage)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	_bg_placeholder = ColorRect.new()
	_oversize(_bg_placeholder)
	_bg_placeholder.color = Color("101826")
	var mood := ShaderMaterial.new()
	mood.shader = CineKit.shader(MOOD_SHADER)
	_bg_placeholder.material = mood
	_stage.add_child(_bg_placeholder)

	# Which picture is missing, in small print (only when run from the editor).
	_bg_label = UITheme.label("", 12, Color(UITheme.MUTED, 0.3))
	_place(_bg_label, Vector2(0, 0), Rect2(14 + OVERSCAN, 10 + OVERSCAN, 400, 20))
	_bg_label.visible = OS.is_debug_build()
	_bg_placeholder.add_child(_bg_label)

	_bg_old = _picture()
	_stage.add_child(_bg_old)
	_bg_rect = _picture()
	_stage.add_child(_bg_rect)
	# A living background: a 3D shot ([cine name]) over the picture.
	_cine = CineStage.new()
	_oversize(_cine)
	_stage.add_child(_cine)

	_fx_back = _layer()
	_stage.add_child(_fx_back)
	_sprite_layer = _layer()
	_stage.add_child(_sprite_layer)
	_fx_front = _layer()
	_stage.add_child(_fx_front)

	live = LiveStage.new()
	UITheme.fill(live)
	add_child(live.over)
	add_child(live)
	live.said.connect(_on_live_said)
	live.chosen.connect(_on_live_chosen)
	live.talked.connect(_on_live_talked)
	live.motion = _motion
	live.dark = func() -> float: return _curtain.color.a

	# Over the stage, under the words: colour wash, flash, the black curtain.
	_wash = _sheet(Color(0, 0, 0, 0))
	_flash = _sheet(Color(1, 1, 1, 0))
	_curtain = _sheet(Color(0, 0, 0, 0))
	move_child(live.over, -1)

	# Dialogue box along the bottom.
	_box = PanelContainer.new()
	_box.anchor_top = 1
	_box.anchor_bottom = 1
	_box.anchor_right = 1
	_box.offset_left = 60
	_box.offset_right = -60
	_box.offset_top = -190
	_box.offset_bottom = -24
	_box_look = UITheme.speech_box(20)
	_box.add_theme_stylebox_override("panel", _box_look)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(words)
	_name = UITheme.title("", 20)
	words.add_child(_name)

	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_font_size_override("italics_font_size", 21)
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_text)

	_next_hint = UITheme.label("▼", 16, UITheme.GOLD)
	_place(_next_hint, Vector2(1, 1), Rect2(-100, -60, 24, 24))
	add_child(_next_hint)

	_choices = VBoxContainer.new()
	_place(_choices, Vector2(0.5, 0.4), Rect2(-260, -100, 520, 10))
	_choices.add_theme_constant_override("separation", 10)
	add_child(_choices)
	_choice_rows = _choices

	_skip_btn = SkipHold.new().corner(false, Vector2(16, 16))
	_skip_btn.skipped.connect(skip)
	add_child(_skip_btn)

	_motion_btn = UITheme.button("", _toggle_motion)
	_place(_motion_btn, Vector2(1, 0), Rect2(-16 - SkipHold.SIZE.x - 10 - 124, 16, 124, SkipHold.SIZE.y))
	_motion_btn.tooltip_text = "Slides, screen shake, flashes and camera moves in story scenes."
	_motion_btn.focus_mode = Control.FOCUS_NONE
	add_child(_motion_btn)
	_motion_label()

	_music = StoryMusic.new()
	add_child(_music)
	# However the scene ends (played out, or left for the title screen or a
	# save), its song ends with it and the game's own comes back.
	visibility_changed.connect(func():
		Game.in_scene = visible
		if not visible:
			live.kept = false
			live.close()
			_end_live()
			_music.stop()
			Sfx.hold_music(false))


## A full-screen sheet of colour over the stage.
func _sheet(c: Color) -> ColorRect:
	var r := ColorRect.new()
	UITheme.fill(r)
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


static func _layer() -> Control:
	var c := Control.new()
	UITheme.fill(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A story picture that comes with a "<name>_depth" picture beside it (white =
## close, black = far away) has depth: as the camera slides, what stands close
## slides past what is far away.
const DEPTH_SHADER := "
shader_type canvas_item;
uniform sampler2D depth : hint_default_black, filter_linear;
uniform vec2 slide = vec2(0.0);
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	// Whatever stands closest wins: look from close to far for the first thing
	// that slides onto this spot, then halve the last step until it is exact.
	float near = 1.0;
	for (int i = 0; i < 16 && texture(depth, UV - slide * near).r < near; i++) {
		near -= 0.0625;
	}
	float over = near + 0.0625;
	for (int i = 0; i < 4; i++) {
		float mid = (near + over) * 0.5;
		if (texture(depth, UV - slide * mid).r < mid) {
			over = mid;
		} else {
			near = mid;
		}
	}
	COLOR = texture(TEXTURE, UV - slide * clamp(near, 0.0, 1.0)) * tint;
}
"
## How far the closest things slide, as a part of the picture's width and height.
const DEPTH_SLIDE := Vector2(0.01, 0.004)


static func _picture() -> TextureRect:
	var r := TextureRect.new()
	_oversize(r)
	var deep := ShaderMaterial.new()
	deep.shader = CineKit.shader(DEPTH_SHADER)
	r.material = deep
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return r


## Fills the screen and a margin beyond it (see OVERSCAN).
static func _oversize(c: Control) -> void:
	UITheme.fill(c)
	c.offset_left = -OVERSCAN
	c.offset_top = -OVERSCAN
	c.offset_right = OVERSCAN
	c.offset_bottom = OVERSCAN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Pins a control to an anchor point (0-1 of the screen) with a pixel rect around it.
static func _place(c: Control, anchor: Vector2, r: Rect2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y


# ---------------------------------------------------------------- playback

## stand_in: {who: who says and stands in for him}, for a man who has fallen.
func play(path: String, stand_in := {}) -> void:
	Works.before_scene(path)
	Cast.set_flags()
	var story := Story.load_story(path)
	_steps = story.steps
	for st in _steps if not stand_in.is_empty() else []:
		if st.type == "say" and stand_in.has(Voice.id_of(String(st.who))):
			st.who = String(stand_in[Voice.id_of(String(st.who))]).capitalize()
		elif st.type in ["show", "hide", "move"] and not (st.args as Array).is_empty() and stand_in.has(Voice.id_of(String(st.args[0]))):
			st.args[0] = stand_in[Voice.id_of(String(st.args[0]))]
		elif st.type == "wait_for" or live.knows(st.type) and st.type != "cam":      # (a camera keeps its name)
			st.args = Array(st.args).map(func(a): return ",".join(Array(String(a).split(",")).map(
					func(w): return String(stand_in.get(Voice.id_of(w), w)))))
	_labels = story.labels
	_i = 0
	_skips_to("on")
	_clear_stage()
	_set_bg("")
	# (A story that begins in a live place begins in the black: no empty box there
	# for the second the place takes to build.)
	if _box_tween:
		_box_tween.kill()
	var first := _steps.find_custom(func(st): return st.type in ["place", "bg", "cine", "say", "choice"])
	_box.modulate.a = 0.0 if first >= 0 and _steps[first].type == "place" else 1.0
	show()
	_advance()


func _advance() -> void:
	_waiting = false
	_clear_choices()
	while _i < _steps.size():
		var step: Dictionary = _steps[_i]
		_i += 1
		match step.type:
			"say" when live.on() and live.out(step.who):
				live._meanwhile = false
			"say":
				var goes_on := live.on() and live._meanwhile       # ([meanwhile]: he says it as the story goes on)
				_say(step.who, step.text, step.get("radio", false))
				if not goes_on:
					return
			"choice":
				_show_choice(step)
				return
			"bg":
				# A new background is a new scene: the camera, the colour
				# wash, any alarm and the particles all start again.
				var how := _arg(step, 1)
				_new_scene()
				live.close()
				_cine.clear()
				_set_bg(_arg(step, 0), 0.0 if how == "cut" else (float(how) if how.is_valid_float() else BG_FADE))
				_place_sound(_arg(step, 0))
			"cine":
				# A 3D shot as the scene's background. Like [bg] it is a new
				# scene; with the word `wait` the story holds until the shot
				# has made its move (a click moves on).
				_new_scene()
				live.close()
				_place_sound("")
				if _set_cine(step.args) and is_visible_in_tree():
					_hold_for(_cine.shot.length)
					return
			"film":
				if not film.get_connections().is_empty() and is_visible_in_tree():
					_play_film(step.args)
					return
			"show":
				_show_sprite(_arg(step, 0), _arg(step, 1, "neutral"), _arg(step, 2, "center"), _arg(step, 3))
			"hide":
				_hide_sprite(_arg(step, 0), _arg(step, 1))
			"move":
				_move_sprite(_arg(step, 0), _arg(step, 1, "center"))
			"bump":
				_bump(_arg(step, 0))
			"shake":
				_shake(_num(step, 0, 14.0), _num(step, 1, 0.5))
			"flash":
				_flash_now(_tint(_arg(step, 0, "white")), _num(step, 1, 0.5))
				# (over a [cine ...] the picture is told: guns that open up as the line says so)
				if _cine != null and _cine.shot != null:
					_cine.shot.cue("flash")
			"fade":
				# [fade out 0.8] waits for the dark, so the next [bg] is a
				# clean cut behind it; [fade in 1.2] carries on at once.
				var out := _arg(step, 0, "out") != "in"
				_fade(out, _num(step, 1, 0.8))
				if out and is_visible_in_tree():
					_hold_for(_num(step, 1, 0.8))
					_goes_dark = true
					return
			"wait":
				if is_visible_in_tree():
					_hold_for(_num(step, 0, 0.8))
					return
			"zoom":
				_zoom_to(_num(step, 0, 1.1), _num(step, 1, 6.0), _arg(step, 2, "center"))
			"tint":
				_set_wash(_arg(step, 0, "off"), _num(step, 1, 0.14), false)
			"alarm":
				_set_wash("red" if _arg(step, 0, "on") != "off" else "off", 0.16, true)
				if live.on():
					live.place.cue("alarm", step.args)
				_alarm_sound(_arg(step, 0, "on") != "off")
			"fx":
				_set_fx(_arg(step, 0, "off"), _arg(step, 1), _arg(step, 2))
			"sfx":
				Sfx.play(_arg(step, 0), _num(step, 1, 0.0))
			"music":
				_play_music(_arg(step, 0), _num(step, 1, -1.0))
			"jump":
				_goto(_arg(step, 0))
			"jump_if":
				# [jump_if flag value label]: jump only when Game.flags[flag] == value.
				if str(Game.flags.get(_arg(step, 0), "")) == _arg(step, 1):
					_goto(_arg(step, 2))
			"set":
				Game.flags[_arg(step, 0)] = _arg(step, 1, "true")
			"meet":
				# [meet halves dumpling]: they've told you their names.
				var ids := []
				for a in step.args:
					ids.append(String(VnBust.ALIAS.get(String(a), String(a))))
				Cast.meet(ids)
			"credits":
				Game.credits[Game.REPUBLIC] += int(_arg(step, 0, "0"))
			"holocall":
				var ids: Array = Array(step.args).filter(func(w): return w != "off")
				_holo = ids.map(func(w): return Voice.id_of(String(w)))
				_music.mood("picture" if ids.is_empty() else "call")
				_see_through(not ids.is_empty())
				holocall.emit(ids)
			"end":
				break
			"place":
				# [place name words...]: played in real time from here on. [place off]
				# goes back to pictures.
				_new_scene()
				if _arg(step, 0, "off") == "off":
					live.close()
					_place_sound("")
				elif is_visible_in_tree() and DisplayServer.get_name() != "headless":
					# (behind the black: it takes a moment to build)
					_opening = step.args
					_lift = _curtain.color.a < 0.98
					if _curtain_tween:
						_curtain_tween.kill()
					_curtain.color.a = 1.0
					_box_on(false)
					_settle = 2
					return
				else:
					_go_live(step.args)
			"ahead":
				# [ahead cart guns]: whenever you're at that mark the story goes on from
				# that label, whatever it was waiting for (a street you walk faster than
				# it is told). Those named before it have been passed then too. [ahead off]
				if _arg(step, 0, "off") == "off":
					_ahead.clear()
				else:
					_ahead[_arg(step, 0)] = _arg(step, 1)
			"skip":
				_skips_to(_arg(step, 0, "on"))
			"timer":
				# [timer 25 label] before a choice: no answer in 25 seconds is one too.
				_timer = [_num(step, 0, 20.0), _arg(step, 1)]
			"wait_talk":
				if live.on() and is_visible_in_tree():
					_wait = {"what": "wait_talk", "words": step.args, "t": 0.0}
					live.walkabout.waits = true
					return
				_goto(_arg(step, 0))
			"wait_for", "wait_cue", "wait_near", "cutaway":
				if step.type == "cutaway" and live.on() and live.view == "room":
					live.camera(_arg(step, 0))
				if live.on() and is_visible_in_tree():
					_wait = {"what": step.type, "words": step.args, "t": 0.0}
					return
			_:
				if not live.knows(step.type):
					push_warning("Unknown story command: " + step.type)
				elif live.on():
					live.told(step.type, step.args)
	_finish()


## Skip: to the end of the story, or to the label it has to stop at ([skip label]).
func skip() -> void:
	if _skip_to == "no":
		return
	if _skip_to == "":
		_finish()
		return
	var to := _skip_to
	_skips_to("no")
	_hush()
	_typing = false
	_holo = []
	var cast := live.names       # (a place that closes forgets who plays whom)
	_clear_stage()
	live.names = cast
	_goto(to)
	_advance()


## "on": Skip ends the story. "no": there is no Skip for now. Else the label it goes to.
func _skips_to(what: String) -> void:
	_skip_to = "" if what == "on" else what
	_skip_btn.visible = what != "no"


func _finish() -> void:
	_hush()
	_holo = []
	_clear_stage()
	if not live.kept:         # ([keep]: whoever asked for that takes it from here, and ends it with leave())
		hide()
	Game.in_scene = false
	finished.emit()


## The place a story left standing ([keep]) goes too.
func leave() -> void:
	live.kept = false
	live.close()
	hide()


# ------------------------------------------------------- played in real time

## The place itself, for the pictures. False if there's no such place.
func _go_live(args: Array) -> bool:
	_cine.clear()
	_set_bg("")
	_bg_placeholder.color = Color.BLACK
	for a in _sprites.values():
		_leave(a, "now")
	_sprites.clear()
	_box_on(false)
	if live.on():
		Sfx.leaving()
	if not live.open(String(args[0]), args.slice(1)):
		return false
	# (what this scene will ask of the place, told to it while it's still black)
	for k in range(_i, mini(_i + 200, _steps.size())):
		var st: Dictionary = _steps[k]
		if st.type in ["place", "cine"]:
			break
		if st.type == "do" and not (st.args as Array).is_empty():
			live.place.get_ready(String(st.args[0]), (st.args as Array).slice(1))
	live.motion = _motion
	live.paused = paused
	_music.mood("talk")
	if live.place.sound != "":
		_sound_on(live.place.sound, live.place.sound_db)
	else:
		_place_sound(String(args[0]))
	return true


func _end_live() -> void:
	_ahead.clear()
	_live_line = false
	_wait = {}
	_settle = 0
	_opening = []
	_timer = []
	_picks = []
	_choices = _choice_rows


## He's said his line, and it stood there long enough.
func _on_live_said() -> void:
	if _live_line and _waiting:
		_live_line = false
		if not _overtaken():
			_advance()


## You are further on than the story ([ahead mark label]): it goes on from there.
## Nobody is cut short in the middle of his line, and what you were asked stays asked.
func _overtaken() -> bool:
	if _ahead.is_empty() or not live.on() or _live_line or not _picks.is_empty() or _goes_dark:
		return false
	for mark: String in _ahead.keys():
		var to: String = _ahead[mark]
		if int(_labels.get(to, -1)) < _i:
			_ahead.erase(mark)          # (the story was there before you)
		elif not live.waits("wait_near", [mark], 0.0):
			for k: String in _ahead.keys():
				_ahead.erase(k)
				if k == mark:
					break
			_wait = {}
			_hold = 0.0
			_goto(to)
			_advance()
			return true
	return false


## You talked to one of those the story waits for ([talk ID LABEL]).
func _on_live_talked(label: String) -> void:
	if String(_wait.get("what", "")) != "wait_talk":
		return
	_wait = {}
	_goto(label)
	_advance()


func _on_live_chosen(i: int) -> void:
	if _picks.is_empty():
		return                # (code asked, not the story)
	var to := String(_timer[1]) if i < 0 and _timer.size() > 1 else String(_picks[maxi(i, 0)][1])
	var words := String(_picks[i][0]) if i >= 0 else ""
	_choices = _choice_rows
	_picks = []
	_timer = []
	if to != "":
		_goto(to)
	# What you picked, you say.
	if words.begins_with("\"") and is_visible_in_tree():
		_say("You", words.trim_prefix("\"").trim_suffix("\""))
	else:
		_advance()


## The place is built behind the black, which lifts when it has been drawn a
## few times over (the first ones take long).
func _live_frame(delta: float) -> void:
	if _settle > 0:
		_settle -= 1
		if _settle > 0:
			return
		if not _opening.is_empty():
			_go_live(_opening)
			_opening = []
			_settle = 4
			return
		if _lift and not _fades_in():
			_fade(false, 0.5)
		_advance()
	elif _overtaken():
		return
	elif not _wait.is_empty():
		_wait.t += delta
		if _wait.what != "wait_talk" and not live.waits(_wait.what, _wait.words, _wait.t):
			_wait = {}
			_advance()


## The script fades in by itself after its [place]: leave that to it.
func _fades_in() -> bool:
	for k in range(_i, mini(_i + 30, _steps.size())):
		var st: Dictionary = _steps[k]
		if st.type == "fade":
			return true
		if st.type in ["say", "choice", "wait", "wait_for", "wait_cue", "wait_near", "cutaway"]:
			return false
	return false


func _goto(label: String) -> void:
	if _labels.has(label):
		_i = _labels[label]
	else:
		push_warning("Story label not found: " + label)


func _arg(step: Dictionary, n: int, fallback: String = "") -> String:
	return step.args[n] if step.args.size() > n else fallback


func _num(step: Dictionary, n: int, fallback: float) -> float:
	var a := _arg(step, n)
	return float(a) if a.is_valid_float() else fallback


## A live scene gets the mouse and the keys first (V, Esc, looking round).
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or paused:
		return
	_skip_btn.feed(event)
	if not live.on():
		if live.answered(event):
			get_viewport().set_input_as_handled()
		return
	var mine := live.key_pressed(event)
	if not mine and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		menu_wanted.emit()
		mine = true
	if not mine and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_on_next()
		mine = true
	if mine:
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_next()
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and not paused and event.pressed and not event.is_echo() and (event.is_action("ui_accept") or (event is InputEventKey and event.keycode == KEY_SPACE)):
		_on_next()
		get_viewport().set_input_as_handled()


func _on_next() -> void:
	if not visible or paused or _filming or _choices.get_child_count() > 0:
		return
	if not _wait.is_empty() or _settle != 0:
		# (nobody walks faster for a click; only a test without a screen does)
		if DisplayServer.get_name() == "headless":
			live.be_there()
			if _wait.get("what", "") == "wait_talk":
				_goto(String(_wait.words[0]))
			_wait = {}
			_advance()
	elif _live_line:
		if live.typing():
			live.hurry()
		else:
			_live_line = false
			_advance()
	elif _hold > 0.0:
		_end_hold()
	elif _typing:
		_line.finish()
		_typing = false
	elif _waiting:
		_advance()


func _process(delta: float) -> void:
	_next_hint.visible = _waiting and not _typing and not _live_line
	if _typing:
		var before := _text.visible_characters
		_typing = _line.tick(delta)
		# Nobody says the narration: it keeps its soft typing.
		if _line.who == "" and _typing and before / 3 != _text.visible_characters / 3:
			Sfx.play("text_blip", 0.0, 0.1)
	_music.talking(_typing or _film_low or _live_line and live.typing(), minf(delta, 0.05))
	_next_hint.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
	if not visible or paused:
		return
	if live.on() or _settle > 0:
		_next_hint.visible = false
		_live_frame(delta)
	else:
		live.words(delta)
	_clock += delta
	_move_stage(delta)
	_place_actors(delta)
	_point()
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			_end_hold()


# ---------------------------------------------------------------- pieces

## over: his line comes in on the radio ("Finch (radio): ...").
func _say(who: String, text: String, over := false) -> void:
	# {flag} in a line is that story flag's value ("{retaliate_from}").
	text = LiveStage.filled(text)
	var info: Dictionary = _characters.get(who.to_lower(), {})
	# A clone whose name you haven't learned yet is just "Trooper".
	var cid: String = VnBust.ALIAS.get(who.to_lower(), who.to_lower())
	var display: String = info.get("name", Cast.info(cid).get("short", who))
	if display != "" and (not Cast.info(cid).is_empty() and not Cast.known(cid) or cid.begins_with("lad")):
		display = "Trooper"      # (nor has a man who only has a number: the first two from Kamino)
	if live.on():
		# Over his head, or along the bottom if he isn't here.
		_hush()
		_box_on(false)
		_live_line = not live._meanwhile
		_waiting = _live_line
		if live.names.has(who.to_lower()):
			var d := live._display(who)
			live.say(who, text, over, d[0], d[1])
		else:
			live.say(who, text, over or who.to_lower() in ON_THE_RADIO, display, Color(info.get("color", Cast.info(cid).get("col", "#e9b824"))))
		return
	if _in_space():
		_hush()
		_box_on(false)
		_live_line = true
		_waiting = true
		live.say_over(who, text, who != "" and (over or who.to_lower() in ON_THE_RADIO), display, Color(info.get("color", Cast.info(cid).get("col", "#e9b824"))))
		return
	_name.visible = display != ""
	_name.text = display
	var col := Color(info.get("color", "#e9b824"))
	_name.add_theme_color_override("font_color", col.lerp(UITheme.TEXT, 0.25))
	_says = who.to_lower() if display != "" else ""
	_hush()
	if display == "":
		_line = Speech.type_out(_text, "", "[i]%s[/i]" % text)
	else:
		_line = Speech.type_out(_text, who, text, {"radio": over or Voice.id_of(who) in _holo or who.to_lower() in ON_THE_RADIO or Cast.ALLIES.has(who.to_lower())})
		# (From here to the next scene the music stays down, or it would swell
		# up in every line of narration in between.)
		_music.mood("talk" if _holo.is_empty() else "call")
	_typing = true
	_waiting = true
	_box_on(true)
	# Whoever speaks is lit and a step forward, everyone else dims a little.
	for id in _sprites:
		_sprites[id].lit = id == who.to_lower()
	# ... and talks with his hands (the Gestures Pack).
	var speaker: Actor = _sprites.get(who.to_lower())
	if speaker != null and speaker.node is VnBust and _motion:
		(speaker.node as VnBust).say(text)


## The box points up at whoever is talking, as long as he stands on the stage.
func _point() -> void:
	var a: Actor = _sprites.get(_says)
	if a == null or not is_instance_valid(a.node):
		_box_look.blunt(_box)
		return
	_box_look.point_at(SpeechShape.UP, Vector2(a.x * size.x + a.dx - _box.position.x, -99.0), _box)


func _hush() -> void:
	if _line != null:
		_line.stop()


## A shot of ships is what you see: the words sit small along the bottom, as they
## do in the scenes played in real time, and go on by themselves.
func _in_space() -> bool:
	return not live.on() and _cine.shot != null and _cine.visible and not _holocall


func _show_choice(step: Dictionary) -> void:
	if live.on() or _in_space():
		_hush()
		_box_on(false)
		_picks = step.options.map(func(o): return [o.text, o.goto])
		live.ask(LiveStage.filled(step.text), step.options.map(func(o): return LiveStage.filled(o.text)), float(_timer[0]) if not _timer.is_empty() else 0.0)
		_choices = live.options
		return
	_box_on(true)
	_name.visible = false
	_says = ""
	_text.text = step.text
	_text.visible_ratio = 1.0
	_typing = false
	for opt in step.options:
		var b := UITheme.button(opt.text, _pick.bind(opt.goto))
		b.custom_minimum_size = Vector2(520, 48)
		b.add_theme_font_size_override("font_size", 19)
		_choices.add_child(b)


func _pick(label: String) -> void:
	_clear_choices()
	if label != "":
		_goto(label)
	_advance()


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()
		_choices.remove_child(c)


func _set_bg(name: String, time: float = 0.0) -> void:
	var tex := _find_texture(BG_DIR + name)
	var deep: Texture2D = _find_texture(BG_DIR + name + "_depth") if tex != null else null
	# Each missing background gets its own colour so scenes still feel different.
	var tint := Color.from_hsv(float(hash(name) % 360) / 360.0, 0.4, 0.7) if name != "" else Color("2a3c5c")
	for m in MOODS:
		if name.contains(String(m[0])):
			tint = m[1]
			break
	(_bg_placeholder.material as ShaderMaterial).set_shader_parameter("room", 0.0 if OUTDOORS.any(func(w): return name.contains(w)) else 1.0)
	_bg_label.text = "" if tex or name == "" else "background: %s" % name
	_place_name = name if tex != null else ""
	for a in _sprites.values():
		if (a as Actor).node is VnBust:
			((a as Actor).node as VnBust).stand_in(_place_name)
	if name == "black" and tex == null:
		# Plain darkness needs no picture.
		tint = Color.BLACK
		_bg_label.text = ""
	if _bg_tween:
		_bg_tween.kill()
	# Behind a black curtain, or with nothing on screen, there is nothing to fade.
	if time <= 0.0 or not is_visible_in_tree() or _curtain.color.a > 0.98:
		_bg_rect.texture = tex
		_bg_rect.material.set_shader_parameter("depth", deep)
		_bg_rect.modulate.a = 1.0
		_bg_old.texture = null
		_bg_placeholder.color = tint
	else:
		# The old picture stays underneath while the new one comes up over it.
		_bg_old.texture = _bg_rect.texture
		_bg_old.scale = _bg_rect.scale
		_bg_old.pivot_offset = _bg_rect.pivot_offset
		_bg_old.modulate.a = 1.0
		for key in ["depth", "slide"]:
			_bg_old.material.set_shader_parameter(key, _bg_rect.material.get_shader_parameter(key))
		_bg_rect.texture = tex
		_bg_rect.material.set_shader_parameter("depth", deep)
		_bg_rect.modulate.a = 0.0
		_bg_tween = create_tween().set_parallel()
		_bg_tween.tween_property(_bg_rect, "modulate:a", 1.0, time)
		_bg_tween.tween_property(_bg_placeholder, "color", tint, time)
		if tex == null:
			_bg_tween.tween_property(_bg_old, "modulate:a", 0.0, time)
		_bg_tween.chain().tween_callback(func(): _bg_old.texture = null)
	_bg_age = 0.0


## [cine name key=value ...]: play a 3D shot (CineShots) behind the scene.
## Values: a number, a word, or a list with commas (ships=venator,arc170).
## [cine off] takes it away. Returns true when the story should wait for it.
func _set_cine(args: Array) -> bool:
	var shot_name := String(args[0]) if args.size() > 0 else "off"
	if shot_name == "off":
		_cine.clear()
		return false
	var opts := _shot_opts(args)
	var shot := _cine.play(shot_name, opts)
	if shot == null:
		return false
	_place_name = ""
	_bg_rect.texture = null
	_bg_old.texture = null
	_bg_label.text = ""
	_bg_placeholder.color = Color.BLACK
	_bg_age = 0.0
	if not _motion:
		# Motion off: the shot's last frame, as a still picture.
		_cine.advance(shot.length)
		_cine.running = false
		return false
	_cine.running = true
	return args.slice(1).has("wait")


## [film NAME opts]: a cutscene of its own over the whole screen, with its bars,
## in from black and out to black. One click skips it.
## title= and sub= are the words in its corner (a _ stands for a space).
func _play_film(args: Array) -> void:
	var opts := _shot_opts(args)
	var one := {"shot": String(args[0]), "opts": opts}
	for word: String in ["title", "sub"]:
		one[word] = String(opts.get(word, "")).replace("_", " ")
		opts.erase(word)
	var talk := INF
	if one.shot == "brief":
		one["warm"] = CineBrief.WARM
		talk = BriefSound.THEME
	var t := [0.0]
	one["tick"] = func() -> void:
		t[0] += minf(get_process_delta_time(), 0.1)
		_film_low = t[0] < talk
		_music.mood("call" if _film_low else "picture")
	_new_scene()
	live.close()
	_place_sound("")
	_box_on(false)
	_filming = true
	_film_low = true
	_music.mood("call")
	film.emit([one], func() -> void:
		if _filming:
			_filming = false
			_film_low = false
			_cine.clear()
			_music.mood("picture")
			_advance())


## The options of a [cine] or [film] line: "key=value" each, a list with commas.
func _shot_opts(args: Array) -> Dictionary:
	var opts := {}
	for i in range(1, args.size()):
		var word := String(args[i])
		var eq := word.find("=")
		if eq < 1:
			continue
		var key := word.substr(0, eq)
		var value := word.substr(eq + 1)
		if value.contains(","):
			opts[key] = Array(value.split(",", false))
		elif value.is_valid_float():
			opts[key] = float(value)
		else:
			opts[key] = value
	# The player's own ships, when the script asks for them.
	for key in opts:
		if opts[key] is String and opts[key] == "fleet":
			opts[key] = CineShots.fleet_kinds(Game.HOME)
	# One ship is still a list of ships.
	for key in ["ships", "foes", "with"]:
		if opts.has(key) and not (opts[key] is Array):
			opts[key] = [String(opts[key])]
	return opts


func _show_sprite(id: String, expression: String, slot: String, how: String = "") -> void:
	id = id.to_lower()
	# Already on stage (a new expression, a new mark): the two cross-fade.
	if _sprites.has(id):
		_leave(_sprites[id], "fade")
		_sprites.erase(id)
		if how == "":
			how = "fade"
	var tex := _find_texture(CHAR_DIR + "%s_%s" % [id, expression])
	if tex == null:
		tex = _find_texture(CHAR_DIR + id)
	var info: Dictionary = _characters.get(id, {})
	var node: Control
	var at: float = SLOTS.get(slot, 0.5)
	# Whoever stands on that mark already steps off it.
	for other in _sprites.keys():
		if absf((_sprites[other] as Actor).x - at) < 0.05:
			_leave(_sprites[other], "fade")
			_sprites.erase(other)
	var half := 200.0
	var top := 0.1
	# From the waist up. Whoever has a model in the game stands here as that
	# model, alive; a picture is cut to the same framing; the rest keep the drawn
	# stand-in, which is a bust already.
	var bust := VnBust.make(id, at)
	if bust != null:
		node = bust
		bust.mood(GesturePick.mood_idle(expression))   # [show id sad]
		bust.stand_in(_place_name)
		half = bust.half()
		top = VnBust.TOP
	elif tex:
		half = VnBust.HALF_WIDTH
		top = VnBust.TOP
		var crop := AtlasTexture.new()
		crop.atlas = tex
		var tall := tex.get_width() * (1.0 - top) * 720.0 / (half * 2.0)
		crop.region = Rect2(0, 0, tex.get_width(), minf(tex.get_height(), tall))
		var r := TextureRect.new()
		r.texture = crop
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		node = r
	else:
		node = PlaceholderSprite.new()
		node.tint = Color(info.get("color", "#93a3b5"))
		node.caption = "%s (%s)" % [info.get("name", Cast.info(id).get("short", id)), expression]
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sprites stand on the bottom edge of the screen.
	var a := Actor.new()
	a.node = node
	a.x = at
	a.half = half
	a.phase = randf() * TAU
	node.anchor_top = top
	node.anchor_bottom = 1.0
	_stand(a)
	_sprite_layer.add_child(node)
	_sprites[id] = a
	_enter(a, how)


func _hide_sprite(id: String, how: String = "") -> void:
	id = id.to_lower()
	if _sprites.has(id):
		_leave(_sprites[id], how)
		_sprites.erase(id)


## [move id slot]: a sprite walks to another mark.
func _move_sprite(id: String, slot: String) -> void:
	var a: Actor = _sprites.get(id.to_lower())
	if a == null:
		return
	var to: float = SLOTS.get(slot, 0.5)
	for other in _sprites.keys():
		if _sprites[other] != a and absf((_sprites[other] as Actor).x - to) < 0.05:
			_leave(_sprites[other], "fade")   # no two on one mark
			_sprites.erase(other)
	if not _motion or not is_visible_in_tree():
		a.x = to
		return
	create_tween().tween_property(a, "x", to, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## [bump id]: a short hop, for a shout or a jolt.
func _bump(id: String) -> void:
	var a: Actor = _sprites.get(id.to_lower())
	if a == null or not _motion or not is_visible_in_tree():
		return
	var t := create_tween()
	t.tween_property(a, "dy", -20.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(a, "dy", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- motion

## Sprites come on from the nearest side of the screen; one in the middle
## rises into place. `how` can force it: left, right, up, fade or now.
func _enter(a: Actor, how: String) -> void:
	if how == "now" or not is_visible_in_tree():
		return
	if how == "":
		how = "left" if a.x < 0.4 else ("right" if a.x > 0.6 else "up")
	if not _motion:
		how = "fade"
	a.alpha = 0.0
	match how:
		"left":
			a.dx = -SLIDE
		"right":
			a.dx = SLIDE
		"up":
			a.dy = SLIDE * 0.3
	_stand(a)
	var t := create_tween().set_parallel()
	t.tween_property(a, "alpha", 1.0, 0.3)
	t.tween_property(a, "dx", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(a, "dy", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	a.tween = t


func _leave(a: Actor, how: String = "") -> void:
	if a.tween:
		a.tween.kill()
	if how == "now" or not is_visible_in_tree():
		a.node.queue_free()
		return
	if how == "":
		how = "left" if a.x < 0.4 else ("right" if a.x > 0.6 else "fade")
	if not _motion:
		how = "fade"
	_leaving.append(a)
	var t := create_tween().set_parallel()
	t.tween_property(a, "alpha", 0.0, 0.25)
	if how == "left" or how == "right":
		t.tween_property(a, "dx", -SLIDE if how == "left" else SLIDE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(_gone.bind(a))
	a.tween = t


func _gone(a: Actor) -> void:
	_leaving.erase(a)
	if is_instance_valid(a.node):
		a.node.queue_free()


## Puts a sprite where its numbers say it is.
func _stand(a: Actor) -> void:
	var n := a.node
	if not is_equal_approx(n.anchor_left, a.x) or not is_equal_approx(n.anchor_right, a.x):
		n.anchor_left = a.x
		n.anchor_right = a.x
	n.offset_left = -a.half + a.dx
	n.offset_right = a.half + a.dx
	n.offset_top = a.dy
	n.offset_bottom = a.dy
	n.modulate.a = a.alpha
	n.self_modulate = DIM.lerp(Color.WHITE, a.glow)
	# Scaling from the feet: the speaker comes a step forward, and every
	# sprite breathes very slightly so the scene never freezes solid.
	n.pivot_offset = Vector2(n.size.x * 0.5, n.size.y)
	var s := 1.0 + 0.03 * a.glow
	var breath := 0.004 * sin(_clock * 1.4 + a.phase) if _motion else 0.0
	n.scale = Vector2(s, s * (1.0 + breath))


func _place_actors(delta: float) -> void:
	for a in _sprites.values() + _leaving:
		if not is_instance_valid(a.node):
			continue
		a.glow = move_toward(a.glow, 1.0 if a.lit else 0.0, delta * 6.0)
		_stand(a)


## Shake, camera push, the background's slow drift and the colour wash.
func _move_stage(delta: float) -> void:
	var off := Vector2.ZERO
	if _shake_left > 0.0:
		_shake_left -= delta
		var k := clampf(_shake_left / _shake_len, 0.0, 1.0)
		off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_amp * k
	_shake_off = _shake_off.lerp(off, 0.7)
	_stage.pivot_offset = _stage.size * _focus
	_stage.scale = Vector2(_zoom, _zoom)
	# (Offsets, not position: the stage stays anchored to the screen's edges.)
	var o := _shake_off.round()
	_stage.offset_left = o.x
	_stage.offset_right = o.x
	_stage.offset_top = o.y
	_stage.offset_bottom = o.y
	# The background breathes in and out over a minute, and wanders a little.
	_bg_age += delta
	var drift := 0.0
	var wander := Vector2(0.5, 0.5)
	if _motion:
		drift = 0.045 * (1.0 - cos(_bg_age * 0.1)) * 0.5
		wander += Vector2(0.12 * sin(_bg_age * 0.045), 0.08 * sin(_bg_age * 0.031))
	_bg_rect.pivot_offset = _bg_rect.size * wander
	_bg_rect.scale = Vector2.ONE * (1.0 + drift)
	var slide := Vector2.ZERO
	if _motion:
		slide = DEPTH_SLIDE * Vector2(sin(_bg_age * 0.16), sin(_bg_age * 0.11))
	_bg_rect.material.set_shader_parameter("slide", slide)
	# An alarm pulses slowly (well under one beat a second); a tint is steady.
	var want := _wash_want
	if live.on() and _wash_pulse:
		want = 0.0            # (a real place has red lamps of its own)
	elif _wash_pulse and _wash_want > 0.0 and _motion:
		want = _wash_want * (0.55 + 0.45 * sin(_clock * TAU * 0.7))
	_wash_a = move_toward(_wash_a, want, delta * 0.9)
	_wash.color = Color(_wash_col, _wash_a)


## [shake strength seconds]
func _shake(amp: float, time: float) -> void:
	if not _motion:
		return
	if live.on():
		live.shake(amp, time)
		return
	_shake_amp = clampf(amp, 0.0, OVERSCAN - 8.0)
	_shake_len = maxf(time, 0.05)
	_shake_left = _shake_len


## [flash colour seconds]: one flash that dies away, never a flicker.
func _flash_now(colour: Color, time: float) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash.color = Color(colour, 0.7 if _motion else 0.22)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, maxf(time, 0.25)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## [fade out seconds] to black, [fade in seconds] back.
func _fade(out: bool, time: float) -> void:
	if _curtain_tween:
		_curtain_tween.kill()
	var to := 1.0 if out else 0.0
	if time <= 0.0 or not is_visible_in_tree():
		_curtain.color.a = to
		return
	_curtain_tween = create_tween()
	_curtain_tween.tween_property(_curtain, "color:a", to, time)


## [zoom amount seconds where]: a slow push of the camera. [zoom 1 0.5] pulls back.
func _zoom_to(amount: float, time: float, where: String) -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	if not _motion:
		_zoom = 1.0
		return
	amount = clampf(amount, 1.0, 1.6)
	var at: Vector2 = FOCUS.get(where, FOCUS.center)
	if time <= 0.0 or not is_visible_in_tree():
		_zoom = amount
		_focus = at
		return
	_zoom_tween = create_tween().set_parallel()
	_zoom_tween.tween_property(self, "_zoom", amount, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if amount > 1.0:
		# Aim first, while the push is still too small to notice the turn.
		_zoom_tween.tween_property(self, "_focus", at, minf(time, 0.8)).set_trans(Tween.TRANS_SINE)


## [tint colour strength], [tint off], and [alarm on|off] (a slow red pulse).
func _set_wash(colour: String, strength: float, pulse: bool) -> void:
	if colour == "off":
		_wash_want = 0.0
		return
	_wash_col = _tint(colour)
	_wash_want = clampf(strength, 0.0, 0.5)
	_wash_pulse = pulse


static func _tint(name: String) -> Color:
	if TINTS.has(name):
		return TINTS[name]
	return Color.from_string(name, Color.WHITE)


## [wait seconds], and the wait under a fade to black. The words step aside
## so the picture has the screen; a click ends it early.
func _hold_for(time: float) -> void:
	_hold = maxf(time, 0.01)
	if live.on():
		return
	_box_on(false)


func _end_hold() -> void:
	_hold = 0.0
	if _goes_dark:
		_goes_dark = false
		live.cut_short()
	if _curtain_tween and _curtain_tween.is_running():
		_curtain_tween.custom_step(60.0)
	_advance()


func _box_on(on: bool) -> void:
	var to := 1.0 if on else 0.0
	if is_equal_approx(_box.modulate.a, to) and not (_box_tween and _box_tween.is_running()):
		return
	if _box_tween:
		_box_tween.kill()
	if not is_visible_in_tree():
		_box.modulate.a = to
		return
	_box_tween = create_tween()
	_box_tween.tween_property(_box, "modulate:a", to, 0.18)


## The sound of the place a scene is in ("" = none: a 3D shot has its own).
func _place_sound(bg: String) -> void:
	var here: Array = []
	for p in PLACES:
		if bg.begins_with(String(p[0])):
			here = p
			break
	var is_now := String(here[1]) if not here.is_empty() else ""
	_sound_on(is_now, float(here[2]) if not here.is_empty() else 0.0)


func _sound_on(is_now: String, db: float) -> void:
	if is_now == _place_is:
		return
	_place_is = is_now
	Sfx.fade_out(_place_loop, PLACE_FADE)
	_place_loop = _loop_in(is_now, db, PLACE_FADE) if is_now != "" else null


## [alarm on]: an alarm somewhere else in the ship, for as long as the red light pulses.
func _alarm_sound(on: bool) -> void:
	live.alert = on               # (and nobody there stands about)
	if on == (_alarm_loop != null and is_instance_valid(_alarm_loop)):
		return
	if on:
		_alarm_loop = _loop_in("alarm_low", 0.0, 0.4)
	else:
		Sfx.fade_out(_alarm_loop, 0.8)
		_alarm_loop = null


func _loop_in(sound: String, volume_db: float, seconds: float) -> AudioStreamPlayer:
	var p := Sfx.loop(sound, self, volume_db)
	if p == null:
		return null
	var to := p.volume_db
	p.volume_db = to - 40.0
	p.create_tween().tween_property(p, "volume_db", to, seconds)
	if p.is_inside_tree() and p.stream != null:
		p.seek(randf() * p.stream.get_length())
	return p


## What [bg] resets: camera, colour wash, alarm and particles.
func _new_scene() -> void:
	_music.mood("picture")
	_zoom_to(1.0, BG_FADE, "center")
	_wash_want = 0.0
	_alarm_sound(false)
	_set_fx("off")


## Back to an empty, still stage (a new story, the end, Skip).
func _clear_stage() -> void:
	if live.on() and not live.kept:
		Sfx.leaving()
	live.story_over()
	_end_live()
	for t in [_zoom_tween, _flash_tween, _curtain_tween, _bg_tween, _box_tween]:
		if t:
			t.kill()
	for a in _sprites.values() + _leaving:
		if a.tween:
			a.tween.kill()
		if is_instance_valid(a.node):
			a.node.queue_free()
	_sprites.clear()
	_leaving.clear()
	_set_fx("off")
	_hold = 0.0
	_filming = false
	_film_low = false
	_goes_dark = false
	_zoom = 1.0
	_focus = FOCUS.center
	_shake_left = 0.0
	_shake_off = Vector2.ZERO
	_stage.scale = Vector2.ONE
	UITheme.fill(_stage)
	_wash_want = 0.0
	_wash_a = 0.0
	_wash.color.a = 0.0
	_flash.color.a = 0.0
	_curtain.color.a = 0.0
	_bg_old.texture = null
	_bg_rect.modulate.a = 1.0
	_place_sound("")
	_alarm_sound(false)
	if _cine != null:
		_cine.hush()
		_cine.clear()
	if _holocall:
		_see_through(false)
		holocall.emit([])


## A holocall: the black backing, the picture and any 3D shot step aside so
## the command room behind the story shows through.
func _see_through(on: bool) -> void:
	_holocall = on
	backdrop(not on)


## The black behind the pictures, and they themselves. Off while a scene goes
## out over something that is there already (VetRise).
func backdrop(on: bool) -> void:
	for c in [_back, _bg_placeholder, _bg_old, _bg_rect, _cine]:
		if c != null:
			c.visible = on


func _toggle_motion() -> void:
	_motion = not _motion
	live.motion = _motion
	_motion_label()
	var prefs := ConfigFile.new()
	prefs.load(PREFS)
	prefs.set_value("story", "motion", _motion)
	prefs.save(PREFS)
	if _cine != null and _cine.is_playing():
		_cine.running = _motion
	if not _motion:
		if _zoom_tween:
			_zoom_tween.kill()
		_zoom = 1.0
		_shake_left = 0.0
		_set_fx("off")


func _motion_label() -> void:
	_motion_btn.text = "Motion: on" if _motion else "Motion: off"


# ---------------------------------------------------------------- particles

## [fx name]: drifting particles for the scene. Behind the sprites: stars,
## debris, dust, bolts (blaster fire across the screen: [fx bolts blue], or
## [fx bolts red left] to fly right to left). In front: embers, sparks.
## [fx off] clears them, and so does the next [bg].
func _set_fx(kind: String, colour: String = "", way: String = "") -> void:
	if kind == "off" or not _motion:
		for layer in [_fx_back, _fx_front]:
			for c in layer.get_children():
				c.queue_free()
		return
	if not is_visible_in_tree():
		return
	var front := kind in ["embers", "sparks"]
	var layer := _fx_front if front else _fx_back
	for c in layer.get_children():
		c.queue_free()
	var p := _particles(kind, colour, way)
	if p:
		layer.add_child(p)
		if kind == "sparks":
			_crackle(p)


## One spark is heard every few seconds while they fall, never two on top of
## each other.
func _crackle(sparks: Node) -> void:
	var next := Timer.new()
	next.one_shot = true
	sparks.add_child(next)
	next.timeout.connect(func():
		if is_visible_in_tree():
			Sfx.play("sparks", 0.0, 0.14)
		next.start(randf_range(2.4, 5.5)))
	next.start(0.5)


func _particles(kind: String, colour: String, way: String) -> CPUParticles2D:
	var s := size if size.x > 64.0 else get_viewport_rect().size
	var p := CPUParticles2D.new()
	p.texture = _dot()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.position = s * 0.5
	p.emission_rect_extents = s * 0.5 + Vector2(OVERSCAN, OVERSCAN)
	p.gravity = Vector2.ZERO
	match kind:
		"stars":
			p.amount = 110
			p.lifetime = 14.0
			p.direction = Vector2(-1, 0)
			p.spread = 3.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 24.0
			p.scale_amount_min = 0.08
			p.scale_amount_max = 0.28
			p.color = Color(0.86, 0.92, 1.0, 0.9)
			p.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		"debris":
			p.amount = 60
			p.lifetime = 12.0
			p.direction = Vector2(-1, 0.25)
			p.spread = 35.0
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 60.0
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.8
			p.color_initial_ramp = _ramp([Color(0.5, 0.52, 0.56), Color(0.75, 0.72, 0.68), Color(1.0, 0.6, 0.25)])
			p.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0)])
		"dust":
			p.amount = 55
			p.lifetime = 9.0
			p.direction = Vector2(1, 0.15)
			p.spread = 12.0
			p.initial_velocity_min = 25.0
			p.initial_velocity_max = 75.0
			p.scale_amount_min = 0.1
			p.scale_amount_max = 0.36
			p.color = Color(0.92, 0.82, 0.66, 0.3)
			p.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		"embers":
			p.amount = 50
			p.lifetime = 5.0
			p.position = Vector2(s.x * 0.5, s.y + 12.0)
			p.emission_rect_extents = Vector2(s.x * 0.5, 6.0)
			p.direction = Vector2(0, -1)
			p.spread = 26.0
			p.gravity = Vector2(0, -22)
			p.initial_velocity_min = 50.0
			p.initial_velocity_max = 150.0
			p.scale_amount_min = 0.08
			p.scale_amount_max = 0.22
			p.color_ramp = _ramp([Color(1.0, 0.85, 0.45, 1), Color(1.0, 0.5, 0.15, 0.9), Color(0.8, 0.15, 0.05, 0)])
		"sparks":
			p.amount = 26
			p.lifetime = 1.4
			p.explosiveness = 0.7
			p.randomness = 0.8
			p.position = Vector2(s.x * 0.5, -10.0)
			p.emission_rect_extents = Vector2(s.x * 0.5, 4.0)
			p.direction = Vector2(0, 1)
			p.spread = 40.0
			p.gravity = Vector2(0, 520)
			p.initial_velocity_min = 80.0
			p.initial_velocity_max = 260.0
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.16
			p.color_ramp = _ramp([Color(1, 1, 0.9, 1), Color(1.0, 0.8, 0.35, 1), Color(1.0, 0.5, 0.1, 0)])
		"bolts":
			# Streaks across the scene. Built flying left to right, mirrored
			# for the other way.
			p.texture = _streak()
			p.amount = 5
			p.lifetime = 1.5
			p.randomness = 1.0
			p.position = Vector2(-140.0, s.y * 0.42)
			p.emission_rect_extents = Vector2(10.0, s.y * 0.28)
			p.direction = Vector2(1, 0)
			p.spread = 2.5
			p.initial_velocity_min = 1500.0
			p.initial_velocity_max = 2300.0
			p.scale_amount_min = 0.8
			p.scale_amount_max = 1.3
			p.color = _tint(colour if colour != "" else "blue").lerp(Color.WHITE, 0.25)
			if way == "left":
				p.position.x = s.x + 140.0
				p.scale = Vector2(-1, 1)
		_:
			push_warning("Unknown story fx: " + kind)
			p.free()
			return null
	# Slow drifts start already spread over the screen, not as a first wave.
	if kind in ["stars", "debris", "dust", "embers"]:
		p.preprocess = p.lifetime
	return p


static var _dot_tex: GradientTexture2D
static var _streak_tex: GradientTexture2D


static func _ramp(cols: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cs := PackedColorArray()
	for i in cols.size():
		offs.append(float(i) / maxf(cols.size() - 1, 1.0))
		cs.append(cols[i])
	g.offsets = offs
	g.colors = cs
	return g


## A soft round speck.
static func _dot() -> Texture2D:
	if _dot_tex == null:
		_dot_tex = GradientTexture2D.new()
		_dot_tex.width = 32
		_dot_tex.height = 32
		_dot_tex.fill = GradientTexture2D.FILL_RADIAL
		_dot_tex.fill_from = Vector2(0.5, 0.5)
		_dot_tex.fill_to = Vector2(1.0, 0.5)
		_dot_tex.gradient = _ramp([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	return _dot_tex


## A blaster bolt: a tail that fades in to a bright head.
static func _streak() -> Texture2D:
	if _streak_tex == null:
		_streak_tex = GradientTexture2D.new()
		_streak_tex.width = 160
		_streak_tex.height = 6
		_streak_tex.fill = GradientTexture2D.FILL_LINEAR
		_streak_tex.fill_from = Vector2(0, 0.5)
		_streak_tex.fill_to = Vector2(1, 0.5)
		_streak_tex.gradient = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 1)])
	return _streak_tex


## A scene's [music ...]: one song at a time, so the title's or the hub's
## steps out until the scene is over. [music stop] is silence. A number after
## it: the seconds it takes (StoryMusic).
func _play_music(name: String, seconds: float) -> void:
	if name == "stop":
		_music.stop(StoryMusic.OUT if seconds < 0.0 else seconds)
	elif not _music.play(name, StoryMusic.IN if seconds < 0.0 else seconds):
		return
	Sfx.victory_over()      # (a battle just won: its fanfare doesn't come back after the scene)
	Sfx.hold_music(true)


static func _find_texture(base: String) -> Texture2D:
	for ext in [".png", ".jpg", ".jpeg", ".webp"]:
		if ResourceLoader.exists(base + ext):
			return load(base + ext)
	return null
