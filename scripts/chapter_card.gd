class_name ChapterCard
extends Control
## A title card. The screen goes black, an old holotable projector somewhere
## below it needs two goes to catch, and the words stand in its light until it
## goes out again. chapter() is for the main story: "Chapter 3" and the
## chapter's name from CrewFile.MAIN. quote() is for one man's story: something
## he says, with his name under it. What comes next is opened behind the black,
## which then clears onto it. A key or a click cuts it short.
##
## Game.flags.cards = {"chapter": the last chapter shown, "v": COUNT, <a key of QUOTES>: true}

const SHUT := 0.4            ## seconds from the last picture to black
const LEAVE := 0.7           ## the light goes out
const HURRY := 0.35          ## ... after a key
const GAP := 0.25            ## black before the next thing is opened
const CLEAR := 0.6           ## the black goes
const TRY := 0.25            ## the projector's first go, which fails; the sound starts here
const ON := TRY + 0.6        ## ... and the one that holds (this 0.6 and the 1.3 below are in tools/title_card_sfx.py too)
const NAME := ON + 1.3       ## the name under a line has a go of its own
const GUARD := ON + 1.2      ## no key counts before the words have stood still for a moment
const BUILD := 1.0           ## the picture climbs up out of the light in this time
const PUSH := 0.035          ## the words grow by this much while they stand there
const WIDE := 1080.0
## How the chapters are numbered. In the first count Anaxes was three of them.
const COUNT := 2

## What a side story opens on: [the line, who says it]. The keys are the first
## scene of each (SideStories), and "ridge" for what Lt. Rook tells you.
const QUOTES := {
	"ridge": ["Cover's a bit thin.", "rook"],
	"ember_fire": ["Everybody laughs by the third day.", "hunker"],
	"soi_ask": ["Four isn't a platoon.", "tessek"],
	"50_tap": ["That's why it's in pencil, sir.", "minks"],
	"91_tracks": ["Nobody's told the guns.", "merrick"],
	"100_call": ["I was winning.", "ante"],
}

## The light of it, over the whole screen: the words as three pictures (red,
## green, blue) that never quite meet, scan lines, rows that slip, the lens
## below the screen and the cone it throws. Added to the black behind it.
const LIGHT := "
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D words : filter_linear, repeat_disable;     // white on nothing
uniform float clock = 0.0;       // seconds
uniform float power = 0.0;       // how bright the words burn
uniform float lamp = 0.0;        // ... and the lens
uniform float rise = 0.0;        // how much of the picture there is, from the bottom up: 0 to 1.3
uniform float jolt = 0.0;        // how badly it holds together
uniform float blur = 0.0;        // out of focus
uniform vec2 px = vec2(0.00078, 0.00139);     // one unit of the 1280x720 layout
uniform vec2 span = vec2(0.40, 0.60);         // the words' top and foot
uniform float wide = 0.25;                    // half their width

float dice(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float ink(vec2 uv) {
	vec4 c = texture(words, uv);
	return max(c.r, max(c.g, c.b));
}

void fragment() {
	float beat = floor(clock * 15.0);
	vec2 at = UV / px;           // in those units
	vec2 uv = UV;
	// Rows slip sideways: a lot while it catches, one now and then after that.
	float row = floor(at.y / 5.0);
	float slip = step(0.55, dice(vec2(row, beat))) * jolt;
	float tear = step(0.975, dice(vec2(floor(at.y / 16.0), floor(clock * 9.0)))) * 0.22;
	uv.x += (dice(vec2(beat, row)) - 0.5) * 70.0 * px.x * max(slip, tear);
	uv.x += sin(at.y * 0.045 + clock * 3.0) * 0.5 * px.x;
	// Three lenses, badly lined up. (Far apart they would be red and green
	// letters: then the outer two are only dim blue ghosts.)
	float off = (0.9 + 7.0 * jolt) * px.x;
	vec3 c = vec3(ink(uv - vec2(off, 0.0)), ink(uv), ink(uv + vec2(off, 0.4 * px.y)));
	c = mix(c, vec3(dot(c, vec3(0.25, 0.5, 0.25))), 0.8 * min(jolt * 3.0, 1.0));
	float ghost = ink(uv + vec2(9.0, 3.0) * px * (0.55 + 1.6 * jolt));
	// The glow round the letters, and all there is of them out of focus.
	// (each pixel looks another way round, or the glow is twelve faint copies)
	float near = 0.0;
	float far = 0.0;
	float spin = dice(floor(at * 1.5) + vec2(beat, 3.0));
	for (int i = 0; i < 12; i++) {
		float a = (float(i) + spin) * 0.5236;
		vec2 d = vec2(cos(a), sin(a)) * px;
		near += ink(uv + d * (3.5 + 5.0 * blur));
		far += ink(uv + d * (6.0 + 22.0 * fract(float(i) * 0.618 + spin)));
	}
	near /= 12.0;
	far /= 12.0;
	c = mix(c, vec3(near), blur);
	vec3 col = c * vec3(0.64, 0.92, 1.0) + ghost * vec3(0.02, 0.10, 0.17) + near * vec3(0.03, 0.14, 0.24) + far * vec3(0.03, 0.17, 0.34);
	// Scan lines, a brighter band that climbs, and snow on the letters.
	col *= 0.80 + 0.20 * sin(at.y * 1.5708 - clock * 2.2);
	float up = (span.y - UV.y) / (span.y - span.x);     // 0 at the words' foot, 1 at their top
	float climb = fract(clock * 0.19) * 3.2 - 1.1;
	float d1 = (up - climb) * 5.0;
	col *= 1.0 + 0.35 * exp(-d1 * d1);
	col *= 1.0 - (0.10 + 0.45 * jolt) * dice(floor(at / 2.0) + vec2(beat, beat * 1.7));
	// It builds itself up in blocks, under a sheet of light.
	float block = dice(floor(at / vec2(18.0, 6.0)) + vec2(0.0, beat));
	float there = step(up * 0.9 + 0.05 + block * 0.16 * step(rise, 1.2), rise);
	float side = (UV.x - 0.5) / wide;
	float d2 = (up * 0.9 + 0.05 - rise) * 22.0;
	float sheet = exp(-d2 * d2) * smoothstep(1.08, 0.92, rise) * smoothstep(0.0, 0.08, rise);
	col = col * there + vec3(0.30, 0.62, 0.90) * sheet * (0.9 * near + 0.18 * exp(-side * side * 2.6));
	col *= power;
	// The lens, and the cone up to the words.
	float foot = 1.03;
	float h = (foot - UV.y) / (foot - span.x);
	float half_ = mix(0.07, wide * 1.12, clamp(h, 0.0, 1.5));
	float x = (UV.x - 0.5) / half_;
	float rays = 0.70 + 0.30 * sin(x * 13.0 + clock * 0.5) * sin(x * 5.0 - clock * 0.33);
	float cone = smoothstep(1.0, 0.55, abs(x)) * rays * smoothstep(1.25, 0.1, h) * (0.35 + 0.65 * smoothstep(0.9, 0.0, h));
	float grain = 0.86 + 0.14 * dice(floor(at / 2.0) + vec2(beat * 1.3, beat));
	vec2 e = (UV - vec2(0.5, foot)) / vec2(0.17, 0.10);
	float lens = exp(-dot(e, e) * 2.2);
	col += vec3(0.16, 0.42, 0.66) * (cone * 0.22 + lens * 0.55) * grain * lamp;
	col += (dice(UV * 913.0 + clock) - 0.5) / 255.0;     // (or the dark blues come in steps)
	COLOR = vec4(col, 1.0);
}
"

var _last: TextureRect       # what was on the screen, on its way to black
var _back: ColorRect
var _light: ColorRect        # the words as the projector shows them ...
var _mat: ShaderMaterial
var _film: SubViewport       # ... and the words themselves
var _mid: Node2D
var _col: VBoxContainer
var _first: Label
var _second: Label
var _times := {}             # when the lower one comes on, how long they stay, how loud the light goes out (dB)
var _sound := ""
var _heard: AudioStreamPlayer
var _state := ""             # "", "shut", "words", "leave", "clear"
var _t := 0.0
var _fade := LEAVE
var _clock := 0.0            # the shader's own time
var _rise := 0.0
var _wide := 0.0             # the longest line
var _then := Callable()


func _init() -> void:
	UITheme.fill(self)
	hide()
	_back = ColorRect.new()
	_back.color = Color.BLACK
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_back)
	add_child(_back)
	_last = TextureRect.new()
	_last.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_last.stretch_mode = TextureRect.STRETCH_SCALE
	_last.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_last)
	add_child(_last)
	_film = SubViewport.new()
	_film.transparent_bg = true
	_film.disable_3d = true
	_film.size_2d_override_stretch = true
	_film.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_film)
	_mat = CineKit.shader_mat(LIGHT, {"words": _film.get_texture()})
	_light = ColorRect.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.material = _mat
	UITheme.fill(_light)
	add_child(_light)
	# (A Node2D, because a Control is moved by whole pixels and the words would shiver.)
	_mid = Node2D.new()
	_film.add_child(_mid)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.custom_minimum_size.x = WIDE
	_mid.add_child(_col)
	_first = _label()
	_second = _label()
	_dark()


func _label() -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(l)
	return l


# ================================================================ which ones are due

static func _shown() -> Dictionary:
	return Game.flags.get_or_add("cards", {})


## The chapter you have just got to, from 1. Once: after that it is 0.
static func take_chapter() -> int:
	var n := CrewFile.main_step() + 1
	if n <= int(_shown().get("chapter", 0)):
		return 0
	_shown().chapter = n
	_shown().v = COUNT
	Game.queue_save()
	return n


## Has this side story a line that hasn't been shown yet? Once, too.
static func take_quote(key: String) -> bool:
	if not QUOTES.has(key) or _shown().has(key) or Cast.gone(QUOTES[key][1]):
		return false
	_shown()[key] = true
	Game.queue_save()
	return true


## A save from before there were cards: the chapter it is in has begun already.
## One with the old numbers gets the new ones.
static func catch_up() -> void:
	if not Game.flags.has("cards"):
		_shown().chapter = CrewFile.main_step() + 1
	elif int(_shown().get("v", 1)) < COUNT:
		var n := int(_shown().get("chapter", 0))
		_shown().chapter = n if n <= 2 else maxi(2, n - 2)
	_shown().v = COUNT


## None of them comes any more (a campaign set to the end of its story).
static func all_shown() -> void:
	_shown().chapter = CrewFile.MAIN.size()
	_shown().v = COUNT
	for key: String in QUOTES:
		_shown()[key] = true


# ================================================================ the cards

func chapter(n: int, then: Callable) -> void:
	_wide = 0.0
	_write(_first, "Chapter %d" % n, 30, 500, 0.80)
	_write(_second, String(CrewFile.MAIN[n - 1].title), 96, 600, 1.0)
	_col.add_theme_constant_override("separation", -6)
	_times = {"second": 0.0, "stay": 4.4, "off": 0.0}
	_sound = "chapter_card"
	_begin(then)


func quote(key: String, then: Callable) -> void:
	var who := Cast.info(String(QUOTES[key][1]))
	_wide = 0.0
	_write(_first, "\u201c%s\u201d" % String(QUOTES[key][0]).replace("'", "\u2019"), 58, 500, 1.0)
	_write(_second, "- %s" % who.short, 28, 500, 0.80)
	_col.add_theme_constant_override("separation", 14)
	_times = {"second": NAME, "stay": 5.1, "off": -6.0}
	_sound = "quote_card"
	_begin(then)


## grey: how much light there is in it (the colour is the projector's).
func _write(l: Label, text: String, px: int, weight: int, grey: float) -> void:
	var font := UITheme.font(weight)
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color(grey, grey, grey))
	_wide = clampf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, _wide, WIDE)


func _begin(then: Callable) -> void:
	_then = then
	_hush(0.15)
	_col.reset_size()        # (it only grows by itself)
	_last.texture = _picture()
	_last.modulate = Color.WHITE
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_go("shut")
	Sfx.hold_music(true, "card")
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_film.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_light.show()
	_burn(0.0, 0.0, 0.0)
	show()
	move_to_front()


## The last picture on the screen (null = none).
func _picture() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var img := get_viewport().get_texture().get_image()
	return null if img == null or img.is_empty() else ImageTexture.create_from_image(img)


## Is it all there is to see? (Not any more once the black has begun to clear.)
func covers() -> bool:
	return not _state in ["", "clear"]


## Gone at once, and `then` with it (a load, or the title screen).
func cancel() -> void:
	_then = Callable()
	_close()


func _close() -> void:
	_go("")
	_hush(0.15)
	_dark()
	_last.texture = null
	_free_mouse()
	Sfx.hold_music(false, "card")
	hide()


func _free_mouse() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _go(state: String) -> void:
	_state = state
	_t = 0.0


func _hush(secs: float) -> void:
	if is_instance_valid(_heard):
		Sfx.fade_out(_heard, secs)
	_heard = null


func _dark() -> void:
	_light.hide()
	_film.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if _state == "":
		return
	_t += minf(delta, 0.1)
	match _state:
		"shut":
			_last.modulate = Color.WHITE.lerp(Color.BLACK, CineKit.ramp(_t, 0.0, SHUT))
			if _t >= SHUT:
				_last.texture = null
				_go("words")
		"words":
			if _sound != "" and _t >= TRY:
				_heard = Sfx.play(_sound)
				_sound = ""
			_shine(_t)
			_grow(_t)
			if _t >= float(_times.stay):
				_end(LEAVE)
		"leave":
			_sink(_t / _fade)
			_grow(float(_times.at) + _t)
			if _t >= _fade + GAP:
				_dark()
				_open()
		"clear":
			modulate.a = 1.0 - CineKit.ramp(_t, 0.1, 0.1 + CLEAR)
			if _t >= 0.1 + CLEAR:
				_close()


## The light t seconds in: dark, a try that gives a blurred glimpse of the words
## and falls over, dark, and then it catches and climbs. (The first try is
## faint, so that there are never more than three flashes in a second.)
func _shine(t: float) -> void:
	_second.modulate.a = 1.0
	if t < ON:
		var u := t - TRY
		var glimpse := CineKit.ramp(u, 0.0, 0.04) * (1.0 - CineKit.ramp(u, 0.10, 0.26))
		_burn(0.30 * glimpse, 1.3, 1.0, 1.0, 0.45 * glimpse + 0.10 * CineKit.ramp(u, 0.05, 0.3))
		return
	var u := t - ON
	var power := TitleHolo.flicker(u)
	var jolt := 1.0 - CineKit.ramp(u, 0.25, BUILD + 0.1)
	var late: float = t - float(_times.second)
	if _times.second > 0.0:
		_second.modulate.a = 0.0 if late < 0.0 else TitleHolo.flicker(late)
		jolt = maxf(jolt, 0.0 if late < 0.0 else 0.07 * (1.0 - CineKit.ramp(late, 0.1, 0.6)))
	_burn(power, 1.3 * clampf((u - 0.1) / BUILD, 0.0, 1.0), jolt, 1.0 - CineKit.ramp(u, 0.1, 0.8), lerpf(power, 1.0, 0.5) * CineKit.ramp(u, -0.1, 0.25))


## Out again, u from 0 to 1 and a little on: the words sink back into the lens,
## which glows for a moment longer.
func _sink(u: float) -> void:
	var gone := clampf(u, 0.0, 1.0)
	_burn((0.7 if u < 0.12 else 1.0) * (1.0 - CineKit.ramp(u, 0.75, 1.0)), minf(float(_times.rise), 1.12 * (1.0 - pow(gone, 1.7))),
		CineKit.ramp(u, 0.0, 0.3) * 0.8, 0.0, 1.0 - CineKit.ramp(u, 0.45, 1.25))


func _burn(power: float, rise: float, jolt: float, blur := 0.0, lamp := 0.0) -> void:
	_rise = rise
	for k: Array in [["clock", _clock], ["power", power], ["rise", rise], ["jolt", jolt], ["blur", blur], ["lamp", lamp]]:
		_mat.set_shader_parameter(k[0], k[1])


func _grow(t: float) -> void:
	_clock += get_process_delta_time()
	var full := Vector2i(size)
	if full.x < 2 or full.y < 2:
		return
	_film.size = get_window().size.clamp(Vector2i(320, 180), Vector2i(3840, 2160))
	_film.size_2d_override = full
	_mid.position = size / 2.0
	_mid.scale = Vector2.ONE * (1.0 + PUSH * t / float(_times.stay))
	_col.position = -_col.size / 2.0
	var tall := _col.size.y * 0.5 * _mid.scale.y / size.y
	_mat.set_shader_parameter("px", Vector2.ONE / size)
	_mat.set_shader_parameter("span", Vector2(0.5 - tall, 0.5 + tall))
	_mat.set_shader_parameter("wide", (_wide * 0.5 * _mid.scale.x + 40.0) / size.x)


func _end(secs: float) -> void:
	_times.at = _t
	_times.rise = _rise
	_fade = secs
	_hush(secs)
	Sfx.play("chapter_off", float(_times.off))
	_go("leave")


## Behind the black: the next thing is put on the screen.
func _open() -> void:
	var then := _then
	_then = Callable()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_free_mouse()
	_go("clear")
	if then.is_valid():
		then.call()


func _input(event: InputEvent) -> void:
	if not covers() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or event is InputEventMouseButton and event.button_index > MOUSE_BUTTON_MIDDLE:
		return
	if _state == "words" and _t >= GUARD:
		_end(HURRY)
