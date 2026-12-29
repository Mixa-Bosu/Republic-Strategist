class_name ChapterCard
extends Control
## A title card. The screen goes black, the words come up, and it goes black
## again. chapter() is for the main story: "Chapter 3" and the chapter's name
## from CrewFile.MAIN. quote() is for one man's story: something he says, with
## his name under it. What comes next is opened behind the black, which then
## clears onto it. A key or a click cuts it short.
##
## Game.flags.cards = {"chapter": the last chapter shown, <a key of QUOTES>: true}

const SHUT := 0.4            ## seconds from the last picture to black
const LEAVE := 0.55          ## the words go
const HURRY := 0.25          ## ... after a key
const GAP := 0.25            ## black before the next thing is opened
const CLEAR := 0.6           ## the black goes
const GUARD := 1.0           ## no key counts before the words have been up this long
const FLASH := Color(0.15, 0.22, 0.28)     ## behind a chapter's name, as it lands
const PUSH := 0.035          ## the words grow by this much while they stand there
const WIDE := 1080.0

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

var _last: TextureRect       # what was on the screen, on its way to black
var _back: ColorRect
var _mid: Node2D
var _col: VBoxContainer
var _first: Label
var _second: Label
var _times := {}             # when the two come up, when it is heard, how long they stay
var _sound := ""
var _state := ""             # "", "shut", "words", "leave", "clear"
var _t := 0.0
var _fade := LEAVE
var _from := 1.0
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
	# (A Node2D, because a Control is moved by whole pixels and the words would shiver.)
	_mid = Node2D.new()
	add_child(_mid)
	_col = VBoxContainer.new()
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.custom_minimum_size.x = WIDE
	_mid.add_child(_col)
	_first = _label()
	_second = _label()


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
static func catch_up() -> void:
	if not Game.flags.has("cards"):
		_shown().chapter = CrewFile.main_step() + 1


## None of them comes any more (a campaign set to the end of its story).
static func all_shown() -> void:
	_shown().chapter = CrewFile.MAIN.size()
	for key: String in QUOTES:
		_shown()[key] = true


# ================================================================ the cards

func chapter(n: int, then: Callable) -> void:
	_write(_first, "Chapter %d" % n, 30, 500, UITheme.MUTED)
	_write(_second, String(CrewFile.MAIN[n - 1].title), 96, 600, UITheme.TEXT)
	_col.add_theme_constant_override("separation", -6)
	_times = {"first": [0.25, 0.75], "second": [0.95, 0.95], "sound": 0.95, "flash": 0.95, "stay": 3.9}
	_sound = "chapter_card"
	_begin(then)


func quote(key: String, then: Callable) -> void:
	var who := Cast.info(String(QUOTES[key][1]))
	_write(_first, "\u201c%s\u201d" % String(QUOTES[key][0]).replace("'", "\u2019"), 58, 500, UITheme.TEXT)
	_write(_second, "- %s" % who.short, 28, 500, UITheme.MUTED)
	_col.add_theme_constant_override("separation", 14)
	_times = {"first": [0.3, 1.1], "second": [1.7, 2.3], "sound": 0.3, "stay": 4.6}
	_sound = "quote_card"
	_begin(then)


func _write(l: Label, text: String, px: int, weight: int, col: Color) -> void:
	l.text = text
	l.add_theme_font_override("font", UITheme.font(weight))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.modulate.a = 0.0


func _begin(then: Callable) -> void:
	_then = then
	_col.reset_size()        # (it only grows by itself)
	_last.texture = _picture()
	_last.modulate = Color.WHITE
	_mid.modulate.a = 1.0
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_go("shut")
	Sfx.hold_music(true, "card")
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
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
			_first.modulate.a = CineKit.ramp(_t, _times.first[0], _times.first[1])
			_second.modulate.a = CineKit.ramp(_t, _times.second[0], _times.second[1])
			var lit: float = _t - _times.get("flash", INF)
			_back.color = Color.BLACK if lit < 0.0 else Color.BLACK.lerp(FLASH, exp(-lit / 0.16))
			if _sound != "" and _t >= float(_times.sound):
				Sfx.play(_sound)
				_sound = ""
			_grow(_t)
			if _t >= float(_times.stay):
				_end(LEAVE)
		"leave":
			_mid.modulate.a = _from * (1.0 - CineKit.ramp(_t, 0.0, _fade))
			_grow(float(_times.at) + _t)
			if _t >= _fade + GAP:
				_open()
		"clear":
			modulate.a = 1.0 - CineKit.ramp(_t, 0.1, 0.1 + CLEAR)
			if _t >= 0.1 + CLEAR:
				_close()


func _grow(t: float) -> void:
	_mid.position = size / 2.0
	_mid.scale = Vector2.ONE * (1.0 + PUSH * t / float(_times.stay))
	_col.position = -_col.size / 2.0


func _end(secs: float) -> void:
	_back.color = Color.BLACK
	_times.at = _t
	_fade = secs
	_from = _mid.modulate.a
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
