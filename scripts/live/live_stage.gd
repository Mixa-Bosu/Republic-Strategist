class_name LiveStage
extends Control
## A story scene played in real time in a 3D place, with the lines over the men's
## heads, seen through your own eyes or from cameras in the corners that go from
## room to room with whoever they follow.
##
## The story player (VnPlayer) reads the script and hands this the lines and
## the moves; code can do the same with no script running. The place itself is
## a LivePlace: its marks, cameras, walls and lamps. LiveMan walks the men.
##
##   [place bastion]            scripts/live/places/bastion.gd
##   [view room|eyes|free|seat] a camera in the corner / your own eyes, walked
##                              along unless you take over / your own legs only /
##                              sat or held, looking round. `only`: V does nothing.
##                              [view eyes held]: nor do keys and mouse, for something you have to see
##                              [view seat MARK sit]: from where you stood, down
##                              into it (MARK is where your eyes are then)
##   [cam NAME] [cam auto]      this camera, or the one of the room he's in
##   [lead ID]                  who the corner cameras follow (you)
##   [put ID MARK]              [walk ID MARK...]  [run ID MARK...]
##   [follow ID ID]  [stay ID]  [face ID MARK]  [look ID MARK]  [look ID off]
##                              (you, in a seat: your head turns there)
##   [clip ID lib/clip]         once;  [pose ID lib/clip] until [pose ID off]
##   [brace ID]                 the rifle in his hands up before him, heels
##                              together, until you're past
##   [helmet ID arm]            his helmet off and under his left arm, standing or
##                              walking, until [helmet ID on|off] (all at once:
##                              before you see him, or in a cut)
##   [salute ID]                with it there: his hand to his bare brow, until
##                              you're past (anybody else: life/salute)
##                              [brace|salute ID WHO] for somebody else who comes by,
##                              [brace|salute ID stay] until [brace|salute ID off]
##   [charge ID MARK at TARGET] he runs there and fires as he goes: at a mark, a
##                              man, something of the place's (LivePlace.target),
##                              or straight ahead (no "at"). "past MARK" at the end:
##                              he opens fire once he has come by there
##   [chuckle ID]               he laughs to himself, his mouth shut
##   [helmet ID on|off]  [gun ID on|off]  [carry ID bag|off] [carry ID bag up]  [gone ID]
##   [carry ID box]           a box of papers, in both arms
##   [comms ID]               he says his next line over his helmet's comms, two
##                            fingers to it (a "(radio)" line does it by itself)
##   [comms ID tap]           a button on his wrist: another channel, or the end
##   [prop box MARK|off]      the same thing standing somewhere by itself
##   [do WHAT words...]         something the place does (LivePlace.cue)
##   [after SECS command ...]   the same command a little later
##   [wait_for ID...]  [wait_cue WHAT]  [wait_near MARK SECS]
##   [wait_cue WHAT long]       however long it takes (else a minute at most)
##   [cutaway NAME SECS]        that camera for a moment, then back (nothing in your own eyes)
##   [meanwhile]                the next line plays while the story goes on
##   [pace 0.7]                 lines stay up shorter ([pace 1])
##   [as first halves]          "first" is Halves in this scene
##   [as guard trooper arc sergeant 77]   "guard" is nobody by name: a class,
##                              a rank and a regiment, in any order, or none
##   [chat ID line | line]      E: talk to him, while you can walk about
##   [talk ID LABEL]            E: the story goes on from LABEL. It has to stand at a
##                              [wait_talk ELSE] (ELSE: where it goes with nobody to ask)
##   [sneak on|off]             C or Ctrl gets you down low
##   [ease on|off]              no enemy near: who has a rifle lets it hang from one hand
##   [pull ID MARK line]        he takes you by the shoulder, back to there
##   [keep]                     the place stays when the story ends
##   [double SECS 0.6]          a headache: you see everything twice, sliding apart
##                              and back together; how bad, 0 to 1  ([double off])
##
## A mark is one of the place's, a man, or "x,z" (and ",degrees").
##
## A line on the radio ("Soi (radio): ...") runs along the bottom, unless
## [cam NAME] has cut to where that man is: then it hangs over his head.

signal cue(what: String, words: Array)      ## a [do ...], for whoever runs the scene
signal said                                 ## a line is over
signal chosen(index: int)                   ## ask(): which one, -1 when the time ran out
signal viewed(mode: String)                 ## the view changed
signal talked(label: String)                ## you talked to somebody ([talk ID LABEL])

const PLACES := "res://scripts/live/places/%s.gd"
const PREFS := "user://ui.cfg"
const FOV_EYES := 72.0
const COMMANDS := ["view", "cam", "lead", "put", "walk", "run", "charge", "follow", "stay", "face", "look", "clip", "brace", "salute", "chuckle", "pose", "helmet", "gun", "carry", "prop", "comms", "gone",
	"do", "after", "meanwhile", "pace", "as", "keep", "sound", "double", "chat", "talk", "sneak", "ease", "pull"]
const OF_MEN := ["put", "walk", "run", "charge", "follow", "stay", "face", "look", "clip", "brace", "salute", "chuckle", "pose", "helmet", "gun", "carry", "comms", "gone", "chat", "talk", "pull"]      # (his name comes first)
## Orders that one of the same kind takes the place of: where he goes, how he
## stands, what he looks at.
const INSTEAD := {"put": "goes", "walk": "goes", "run": "goes", "charge": "goes", "follow": "goes", "stay": "goes", "pose": "pose", "look": "look"}
const CLONE := 1.8
const MEN_LAYER := 1 << 9            # what the men are drawn on besides the first layer
const TAKES_OVER := 1.1              # seconds after you let go of the keys that the scene walks you again
const RUN_EYES := 3.5
const FARTHEST := 160.0              # metres from one corner to the other that men find their own way over
const HEARS := 9.0                   # metres off he still looks round at whoever talks
## Where a squad stands round one mark: to his right, and behind.
const ROUND := [Vector2(0, 0), Vector2(0.95, -0.25), Vector2(-0.95, -0.3), Vector2(0.5, -1.15), Vector2(-0.5, -1.2), Vector2(1.5, -1.2), Vector2(-1.5, -1.25), Vector2(0, -2.1)]

var place: LivePlace
var place_line := ""                 # the words it was opened with
var kept := false                    # it stays when the story ends
var names := {}                      # "first" -> "halves", or a trooper of yours (his Dictionary)
var men := {}                        # id -> LiveMan
var me: LiveMan                      # you
var you := HubWalk.new()             # and your own eyes
var own: LiveBody                    # and the body under them
var walkabout: LiveTalk              # what you can do while you walk about: talk, crouch
var pad := Callable()                ## a test walks: () -> Vector2 (x right, y forward)
var view := "room"
var locked := false                  # V does nothing here
var cam: Camera3D
var over := Control.new()            # the words: the story player puts it over its black curtain
var motion := true
var paused := false:                 # everything stands still, and nobody fires on
	set(yes):
		paused = yes
		for m: LiveMan in men.values():
			if m.fires != null:
				m.fires.holds = yes
var page_over := false               ## a page of the game's lies over the scene (a name for Minks's book): the mouse is the page's
var asking := false
var options := VBoxContainer.new()   # the buttons of a choice

## Everything twice, as you see it with that thing in your head.
const DOUBLE := "shader_type canvas_item;
uniform vec2 off = vec2(0.0);
uniform float k = 0.0;
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 soft = vec2(float(i % 2) - 0.5, float(i / 2) - 0.5) * 0.004 * k;
		c += texture(TEXTURE, UV + off + soft).rgb * 0.13 + texture(TEXTURE, UV - off + soft).rgb * 0.12;
	}
	vec2 d = UV - 0.5;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.06, 1.0, 0.96), 0.3 * k);
	COLOR = vec4(c * (1.0 - dot(d, d) * 1.5 * k), 1.0);
}"

var _vp: SubViewport
var _rect: TextureRect
var _world: WorldEnvironment
var _rim := DirectionalLight3D.new()   # a light only the men get, from behind them: they stand out of the dark
var _key := DirectionalLight3D.new()   # and a soft one from the camera's side
var _plan: CrewPaths
var _plan_of := 0
var _cam_is := ""
var _cam_forced := ""
var _cut_at := 0.0
var _lit_for := "?"
var _aim := Vector2.ZERO             # the corner camera's yaw and pitch, and how fast they change
var _aim_v := Vector2.ZERO
var _slide := 0.0
var _lead := "you"
var _boxes: Array = []               # LiveBox, one for each man who talks
var _line: Object                    # what's being said: a LiveBox, or the strip
var _strip: PanelContainer
var _strip_name: Label
var _strip_text: RichTextLabel
var _strip_line: Speech
var _strip_t := 0.0
var _strip_on := false
var _strip_fade := 0.0
var _meanwhile := false
var _pace := 1.0
var alert := false:                  # the alarm goes: nobody stands about with his hands on his hips
	set(on):
		if on != alert:
			alert = on
			for m: LiveMan in men.values():
				m.stood = minf(m.stood, randf_range(0.1, 1.4))
var at_ease := false                    # nothing to fear: rifles hang from one hand
var _later: Array = []               # [seconds, command, words, when it was told]
var _bound := {}                     # who's on his way to a mark: [the mark, whether he has made sure it's free]
var _done := {}                      # cues that have run their course
var _t := 0.0
var _shake := [0.0, 1.0, 1.0]        # how much, seconds left, of how many
var _double := [0.0, 0.0, 1.0]       # the same for [double]
var _keys_t := 0.0                   # seconds the scene leaves the walking to you
var led := false                     # [view eyes held]: for a few seconds the scene alone moves your eyes and your feet (there is something you have to see)
var _mouse_t := 0.0                  # and the looking
var _yaw_v := 0.0
var _pitch_v := 0.0
var _free_mouse := false
var flown := {}                      # somebody else has the camera: {"at": where, "fov"} (VetRise)
var _seat := Transform3D.IDENTITY    # where your head is when you can't move it
var _seat_look := Vector2.ZERO
var _seat_wide := Vector2(1.35, 0.8)
var _seat_v := Vector2.ZERO          # how fast your head turns there by itself ([look you X])
const BEHIND: Array[Vector2] = [Vector2(0.5, 1.45), Vector2(-0.55, 2.0), Vector2(0.45, 3.0), Vector2(-0.5, 3.5)]    # to which side of the man you follow, and how far behind him
var _aside := {}                     # who has got out of your way -> seconds
const SIT_SECS := 1.7                # [view seat MARK sit]: down into it from where you stood
var _sit_from := Transform3D.IDENTITY
var _sit_t := 1.0
var held := false                    # your own eyes, on a seat or on your back: your head is where your body has it
var _held_cut := false               # (you were put there, or V has only just let you in: no way down to be seen)
var _held_b := Basis.IDENTITY
var _held_at := Vector3.INF
var _up_from := Transform3D.IDENTITY # up again: from there to your own two feet
var _up_t := 1.0
const UP_SECS := 0.5
var _ask: PanelContainer
var _ask_text: Label
var _ask_bar: ProgressBar
var _ask_left := 0.0
var _ask_all := 0.0
var _hint: HBoxContainer
var _hint_fade := 0.0
var _card: PanelContainer            # the same, large: until you've pressed V once
var _card_v: Control
var _card_says: Label
var _card_rows: GridContainer
var _card_fade := 0.0
var _card_wants := false
var dark := Callable()               # how black the player's curtain is, 0 to 1
const CARD_SECS := 16.0
const CARD_TIMES := 5                # scenes it comes up in, if you never press it
var _spoke: LiveMan                  # who said the last line


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = CineStage.msaa
	_vp.add_to_group(Picture.VIEWS)
	_vp.size = Vector2i(1280, 720)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.audio_listener_enable_3d = true
	_vp.positional_shadow_atlas_size = 4096      # (a man's face stands close to you here: at 2048 his shadow was steps)
	_vp.positional_shadow_atlas_16_bits = false  # (as fine as that, 16 bits ruled large walls with lines)
	add_child(_vp)
	_rect = TextureRect.new()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.texture = _vp.get_texture()
	add_child(_rect)
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = 400.0
	_vp.add_child(cam)
	_world = WorldEnvironment.new()
	_vp.add_child(_world)
	Picture.soften(_vp)
	for l: DirectionalLight3D in [_rim, _key]:
		l.light_cull_mask = MEN_LAYER
		l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		l.light_specular = 0.35
		_vp.add_child(l)
	visible = false
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_over()


func _ready() -> void:
	if over.get_parent() == null:
		add_child(over)
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if (what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_EXIT_TREE) and is_inside_tree():
		# (it covers the screen: the star map behind it needn't be drawn)
		get_viewport().disable_3d = what != NOTIFICATION_EXIT_TREE and is_visible_in_tree()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(over) and over.get_parent() == null:
		over.free()


func _fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var k: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var px := size * k * CineStage.quality
	if px.y > 1440.0:
		px *= 1440.0 / px.y
	_vp.size = Vector2i(maxi(int(px.x), 16), maxi(int(px.y), 16))


# ---------------------------------------------------------------- the words' own controls

func _build_over() -> void:
	# Somebody on the radio, or nobody at all: along the bottom.
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", UITheme.speech_box(13))
	_strip.anchor_left = 0.5
	_strip.anchor_right = 0.5
	_strip.anchor_top = 1.0
	_strip.anchor_bottom = 1.0
	_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_strip.offset_bottom = -26
	_strip.offset_top = -26
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_strip)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(col)
	_strip_name = UITheme.title("", 15)
	col.add_child(_strip_name)
	_strip_text = RichTextLabel.new()
	_strip_text.bbcode_enabled = true
	_strip_text.fit_content = true
	_strip_text.scroll_active = false
	_strip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip_text.add_theme_font_size_override("normal_font_size", 20)
	_strip_text.add_theme_font_size_override("italics_font_size", 20)
	_strip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_strip_text)
	_strip.visible = false

	# A choice: the question, and a button with a number for each answer.
	_ask = PanelContainer.new()
	_ask.add_theme_stylebox_override("panel", UITheme.speech_box(14))
	_ask.anchor_left = 0.5
	_ask.anchor_right = 0.5
	_ask.anchor_top = 1.0
	_ask.anchor_bottom = 1.0
	_ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ask.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ask.offset_bottom = -26
	_ask.offset_top = -26
	over.add_child(_ask)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 9)
	_ask.add_child(rows)
	_ask_text = UITheme.label("", 20, UITheme.TEXT, true)
	_ask_text.custom_minimum_size.x = 520
	rows.add_child(_ask_text)
	options.add_theme_constant_override("separation", 7)
	rows.add_child(options)
	_ask_bar = ProgressBar.new()
	_ask_bar.show_percentage = false
	_ask_bar.custom_minimum_size.y = 6
	_ask_bar.max_value = 1.0
	rows.add_child(_ask_bar)
	_ask.visible = false

	walkabout = LiveTalk.new(self)
	_hint = HBoxContainer.new()
	_hint.add_theme_constant_override("separation", 7)
	_hint.position = Vector2(18, 18)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_hint)
	_build_card()


## The card with the V key (switch view), for somebody who has never pressed it.
func _build_card() -> void:
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UITheme.speech_box(14))
	_card.position = Vector2(18, 18)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.visible = false
	over.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 13)
	col.add_child(top)
	_card_v = UITheme.key_cap("V", Color("ffd36b"), 30)
	_card_v.custom_minimum_size = Vector2(46, 46)
	top.add_child(_card_v)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	words.add_child(UITheme.label("Switch view", 14, UITheme.MUTED))
	_card_says = UITheme.label("", 21)
	_card_says.add_theme_font_override("font", UITheme.font(700))
	words.add_child(_card_says)
	_card_rows = GridContainer.new()
	_card_rows.columns = 2
	_card_rows.add_theme_constant_override("h_separation", 10)
	_card_rows.add_theme_constant_override("v_separation", 6)
	col.add_child(_card_rows)


## Has he found out about V? (Then the small row does.)
static func knows_v() -> bool:
	var f := ConfigFile.new()
	return f.load(PREFS) == OK and (bool(f.get_value("story", "v_known", false)) or f.has_section_key("story", "view")
			or int(f.get_value("story", "v_shown", 0)) >= CARD_TIMES)


static func _keep(what: String, value: Variant) -> void:
	var f := ConfigFile.new()
	f.load(PREFS)
	f.set_value("story", what, value)
	f.save(PREFS)


## The place may have its goal in that corner: the keys and the card go under it.
func _under_corner() -> void:
	var plate := place.corner() if place != null else Rect2()
	var at := Vector2(plate.position.x, plate.end.y + 10.0) if plate.has_area() else Vector2(18, 18)
	_hint.position = at
	_card.position = at
	LiveBox.taken[0] = plate.grow(10.0) if plate.has_area() else Rect2()


func _show_card(row: Array) -> void:
	_card_says.text = String(row[0][1])
	for c in _card_rows.get_children():
		_card_rows.remove_child(c)
		c.queue_free()
	for e in row.slice(1):
		var cap := UITheme.key_cap(e[0], Color("d8f3ff"), 14)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_card_rows.add_child(cap)
		_card_rows.add_child(UITheme.label(e[1], 16))
	_card.reset_size()


func _black() -> float:
	return float(dark.call()) if dark.is_valid() else 0.0


## It comes, it breathes on its key, it goes.
func _step_card(delta: float) -> void:
	if locked or paused or page_over or _black() > 0.6:
		_card.visible = false
		if locked:
			_card_fade = 0.0
		return
	_card.visible = _card_fade > 0.0
	if not _card.visible:
		return
	_card_fade -= delta
	_card.modulate.a = clampf(_card_fade / 0.8, 0.0, 1.0) * clampf((CARD_SECS - _card_fade) / 0.5, 0.0, 1.0)
	var beat := 0.5 + 0.5 * sin(_t * 4.2)
	_card_v.modulate = Color.WHITE.lerp(Color(1.25, 1.2, 1.05), beat if motion else 0.0)
	_card_v.pivot_offset = _card_v.size * 0.5
	_card_v.scale = Vector2.ONE * (1.0 + (0.07 * beat if motion else 0.0))
	_hint_fade = 0.0


func _hints() -> void:
	for c in _hint.get_children():
		c.queue_free()
	var row := []
	if not locked:
		row.append(["V", "Corner camera" if view == "eyes" else "First person"])
	if view in ["eyes", "free"] and not held or view == "room" and not locked:
		row.append(["WASD", "Walk"])
		if walkabout.sneak:
			row.append(["C", "Crouch"])
	if view != "room":
		row.append(["Right click", "Mouse"])
	for e in row:
		_hint.add_child(UITheme.key_cap(e[0], Color("d8f3ff"), 13))
		var l := UITheme.label(e[1], 15)
		l.add_theme_font_override("font", UITheme.font(600))
		l.add_theme_color_override("font_outline_color", Color(0, 0.05, 0.1, 0.8))
		l.add_theme_constant_override("outline_size", 7)
		_hint.add_child(l)
	_hint_fade = 9.0
	if locked or row.is_empty():
		_card_fade = 0.0
	elif _card_fade > 0.0:
		_show_card(row)
	elif not knows_v():
		_card_wants = true
		_hint_fade = 0.0


## The first scene you can press it in: once it's light, so that you see it.
func _card_comes() -> void:
	if not _card_wants or locked or place == null or _black() > 0.4:
		return
	_card_wants = false
	if knows_v():
		return
	var f := ConfigFile.new()
	f.load(PREFS)
	_keep("v_shown", int(f.get_value("story", "v_shown", 0)) + 1)
	_card_fade = CARD_SECS
	_hints()


# ---------------------------------------------------------------- the place

func on() -> bool:
	return place != null


## [place name words...]. False if there is no such place.
func open(called: String, words := []) -> bool:
	var line := " ".join(PackedStringArray([called] + Array(words)))
	if place != null and place_line == line:
		visible = true         # (it was kept)
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return true
	var path := PLACES % called
	if not ResourceLoader.exists(path):
		push_warning("No such place: " + path)
		return false
	var p: LivePlace = load(path).new()
	p.name = called.to_pascal_case()
	show_place(p, words)
	place_line = line
	return true


## The same with a place of your own making.
func show_place(p: LivePlace, words := []) -> void:
	_down()
	place = p
	_vp.add_child(p)
	p.stage = self
	p.build(words)
	p.done.connect(_cue_done)
	var e := p.env if p.env != null else Environment.new()
	_world.environment = e
	for id in p.men:
		_take_in(String(id), p.men[id])
	you.walls = p.walls
	you.boxes = p.boxes
	you.circles = p.circles
	you.floor_at = p.floor_at
	me = _man("you")
	if me != null and p.start != "" and p.marks.has(p.start):
		me.put(p.marks[p.start])
	visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam_is = ""
	_lit_for = "?"
	_cam_forced = ""
	_lead = "you"
	set_view("room")
	_hints()
	if is_inside_tree():
		_fit()
		_step_view(0.0)


## Take it down, and forget who was who in it.
## Nobody looks at it any more: it goes on, but isn't drawn.
func unseen() -> void:
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func close() -> void:
	_down()
	names = {}


func _down() -> void:
	flown = {}
	hush()
	_clear_ask()
	for b: LiveBox in _boxes:
		b.queue_free()
	_boxes = []
	_later = []
	_sent = {}
	led = false
	_keys_t = 0.0
	_lead_keys = Vector2.ZERO
	_bound = {}
	_done = {}
	men = {}
	_aside = {}
	walkabout.clear()
	own = null
	me = null
	_spoke = null
	_plan = null
	_pace = 1.0
	at_ease = false
	_meanwhile = false
	_shake = [0.0, 0.0, 1.0]
	_double = [0.0, 0.0, 1.0]
	_rect.material = null
	_strip.visible = false
	_strip_on = false
	# (nothing draws these again until another place is up: what's left of the
	# card's time goes on there)
	_card.visible = false
	_hint.visible = false
	LiveBox.taken.fill(Rect2())
	if place != null:
		_vp.remove_child(place)
		place.queue_free()
	place = null
	place_line = ""
	kept = false
	visible = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if view != "room" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	view = "room"


## The story is over: down with it, unless it's to be kept.
func story_over() -> void:
	hush()
	_clear_ask()
	_later = []
	if place != null and not kept:
		close()


func _cue_done(what: String) -> void:
	_done[what] = true


# ---------------------------------------------------------------- the men

static var _back := {}

## The id a word in the script means here: "soi" is Tessek in the game's data.
func key(word: String) -> String:
	var w := word.to_lower()
	if men.has(w):
		return w
	var a: String = VnBust.ALIAS.get(w, w)
	if men.has(a):
		return a
	if _back.is_empty():
		for k in VnBust.ALIAS:
			_back[VnBust.ALIAS[k]] = k
	if _back.has(w) and men.has(_back[w]):
		return _back[w]
	return a


## Whose face and voice a figure has: Halves, if he's "first" here. A trooper
## who is nobody of the story is himself (trooper_of).
func cast_of(id: String) -> String:
	var n: Variant = names.get(id, id)
	if n == null:
		return ""
	if n is Dictionary:
		var c := String(n.get("cast", ""))
		return c if c != "" else Voice.of(n)
	var w := String(n).to_lower()
	return "" if w.begins_with("look:") else VnBust.ALIAS.get(w, w)


## A man with no name in the story: [as guard trooper arc sergeant 77], the
## words after "trooper" in any order (a class, a rank, a regiment).
static func nobody(id: String, words: Array) -> Dictionary:
	var t := {"name": "Trooper", "rank": "private", "role": "", "cls": "infantry", "reg": "77", "uid": 5000 + absi(hash(id)) % 4000}
	for w in words:
		var x := String(w).to_lower()
		if Classes.CLASSES.has(x):
			t.cls = x
			t.role = String(Classes.info(x).role)
		elif x in ["private", "corporal", "sergeant", "lieutenant", "captain"]:
			t.rank = x
		else:
			t.reg = x
	return t


func trooper_of(id: String) -> Dictionary:
	var n: Variant = names.get(id)
	return n if n is Dictionary else {}


## Somebody the story has lines for who isn't in it this time (names["soi"] =
## null): whatever he would do or say is left out.
func out(word: String) -> bool:
	var w := word.to_lower()
	return names.has(w) and names[w] == null


func has_man(word: String) -> bool:
	return men.has(key(word))


## The man of that name, made and dressed if he isn't here yet.
func _man(word: String, armed := false) -> LiveMan:
	var id := key(word)
	if out(word):
		return null
	if men.has(id):
		var m: LiveMan = men[id]
		if m.free:
			m.take_over()
		return m
	var look := look_of(id)
	# (nobody who has fallen stands there again: whoever says his lines is somebody else)
	if look == "" or trooper_of(id).is_empty() and Game.cast_dead(cast_of(id)):
		return null
	var rig := dressed(cast_of(id), look, armed)
	place.add_child(rig)
	if place.start != "" and place.marks.has(place.start):
		rig.transform = place.marks[place.start]
	return _take_in(id, rig)


func look_of(id: String) -> String:
	if not trooper_of(id).is_empty():
		return TrooperRig.look_for(names[id])
	if String(names.get(id, "")).begins_with("look:"):
		return String(names[id]).trim_prefix("look:")
	var who := cast_of(id)
	if who == "you":
		return LiveLooks.you()
	return VnBust.look_of(who)


## A clone for a scene, standing at ease.
static func dressed(who: String, look: String, armed := false) -> TrooperRig:
	var rig := TrooperRig.create(CLONE, Color.WHITE, Guns.plain(look) if look.begins_with("clone_unassigned") else look, armed)
	rig.anim_set = "hub"
	rig.anim = "gest/idle_neutral"
	rig.libs = ["title"]
	rig.set_meta("who", who)
	return rig


func _take_in(id: String, r: Node3D) -> LiveMan:
	var m := LiveMan.make(self, id, r)
	men[id] = m
	show_up(r)
	return m


## The men's own light falls on this too (a rig, a gun, a bag he carries).
static func show_up(n: Node) -> void:
	if n is VisualInstance3D and not n is Light3D:
		(n as VisualInstance3D).layers |= MEN_LAYER
	for c in n.get_children():
		show_up(c)


## A figure your own code moves: hands off until a command names him again.
func let_go(id: String) -> void:
	if men.has(key(id)):
		(men[key(id)] as LiveMan).free = true


## The same for somebody who turns to it: a man before the mark of his name
## (aboard, every man's own post is called after him).
func _of_him(word: String, who: LiveMan) -> Transform3D:
	var o: LiveMan = men.get(key(word))
	if o != null and o != who and (o.rig.visible or o == me or not place.marks.has(word)):
		return o.rig.transform
	return spot(word)


## Where a word in the script is: a mark, a man, or "x,z,degrees".
func spot(word: String) -> Transform3D:
	if place.marks.has(word):
		var at: Transform3D = place.marks[word]
		# (a mark lies on the floor plan: he stands on what's really there)
		var y := floor_y(Vector2(at.origin.x, at.origin.z))
		if is_zero_approx(at.origin.y) or at.origin.y < y and y - at.origin.y < 0.3:
			at.origin.y = y
		return at
	if word.contains(","):
		var n := word.split_floats(",")
		return Transform3D(Basis(Vector3.UP, deg_to_rad(n[2] if n.size() > 2 else 0.0)), Vector3(n[0], floor_y(Vector2(n[0], n[1])), n[1]))
	if men.has(key(word)):
		return (men[key(word)] as LiveMan).rig.transform
	push_warning("Live scene: no such mark: " + word)
	return Transform3D.IDENTITY


# ---------------------------------------------------------------- what the walkers ask

func _paths() -> CrewPaths:
	var now := hash([place.boxes, place.walls, place.circles])
	if (_plan == null or now != _plan_of) and not place.boxes.is_empty():
		_plan = CrewPaths.new(place.boxes + _corners(), place.walls, place.circles)
	_plan_of = now
	return _plan


## The plan only reaches as far as what stands there: two posts further out than
## any mark, so that whoever comes from there or goes there walks round things too.
func _corners() -> Array:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for m: Transform3D in place.marks.values():
		lo = lo.min(Vector2(m.origin.x, m.origin.z))
		hi = hi.max(Vector2(m.origin.x, m.origin.z))
	if lo.x > hi.x or (hi - lo).length() > FARTHEST:
		return []
	return [[Transform2D(0.0, lo - Vector2(2, 2)), Vector2(0.01, 0.01)], [Transform2D(0.0, hi + Vector2(2, 2)), Vector2(0.01, 0.01)]]


func way(a: Vector2, b: Vector2, who: LiveMan) -> PackedVector2Array:
	var plan := _paths()
	if plan == null:
		return PackedVector2Array([a, b])
	var crowd := []
	for m: LiveMan in men.values():
		if m == who or not m.rig.visible or m == me and view != "room":
			continue
		# (one who's on his way somewhere: round where he'll be standing)
		var at := m.pos()
		if m.doing != LiveMan.STAND:
			if not m.to.has("at"):
				continue
			at = Vector2((m.to.at as Vector3).x, (m.to.at as Vector3).z)
		if at.distance_to(b) > 0.7 and at.distance_to(a) > 0.6:
			crowd.append([at, 0.5])
	for c in place.movers:
		if (c[0] as Vector2).distance_to(b) > 0.7 and (c[0] as Vector2).distance_to(a) > 0.6:
			crowd.append([c[0], 0.5])
	var w := plan.way(a, b, crowd)
	if w.size() > 0 and a.distance_to(w[0]) > 0.05:
		w.insert(0, a)
	return w


func beside(p: Vector2, by: Vector2) -> float:
	return _plan.room_beside(p, by) if _plan != null else 1.0


func floor_y(p: Vector2) -> float:
	return float(place.floor_at.call(p)) if place.floor_at.is_valid() else 0.0


## The same under a boot: the edges of kerbs and steps as they're built.
func tread_y(p: Vector2) -> float:
	return float(place.tread_at.call(p)) if place.tread_at.is_valid() else floor_y(p)


func ear() -> Vector3:
	return cam.global_position


## How many men near him are in which clip.
func clips_near(m: LiveMan) -> Dictionary:
	var out := {}
	for o: LiveMan in men.values():
		var off := o.pos().distance_to(m.pos())
		if o != m and off < 6.0:
			# (in a crowd every way of standing is somebody's: the men right beside
			# him count for the most then)
			out[o.clip] = out.get(o.clip, 0) + (6 if off < 2.4 else 1)
	return out


## How fast he can go with somebody in front of him who goes the same way.
func room_ahead(m: LiveMan, dir: Vector2, want: float) -> float:
	for o: LiveMan in men.values():
		if o == m or not o.rig.visible or o.doing != LiveMan.GO:
			continue
		var by := o.pos() - m.pos()
		var ahead := by.dot(dir)
		if ahead < 0.05 or ahead > 1.2 + 0.4 * m.speed or absf(by.dot(Vector2(-dir.y, dir.x))) > 0.42:
			continue
		var along := Vector2(sin(o.yaw), cos(o.yaw)).dot(dir) * o.speed
		if along > 0.2:
			var keep := 0.45 + 0.13 * m.speed
			want = minf(want, along * clampf((ahead - keep * 0.6) / keep, 0.25, 1.15))
	return want


# ---------------------------------------------------------------- the script's commands

func knows(what: String) -> bool:
	return what in COMMANDS


## "{lead_world}" in a script is what Game.flags has under that name.
static func filled(text: String) -> String:
	if text.contains("{"):
		for k in Game.flags:
			text = text.replace("{%s}" % k, str(Game.flags[k]))
	return text


## One command of a script. The waiting ones are the story player's (waits).
func run(what: String, words: Array) -> void:
	words = words.map(func(w): return filled(String(w)))
	var a0 := String(words[0]) if words.size() > 0 else ""
	var a1 := String(words[1]) if words.size() > 1 else ""
	if what in ["put", "walk", "run", "charge", "stay", "clip", "pose", "gone"]:
		for id in a0.split(","):
			_aside.erase(men.get(key(id)))      # (sent somewhere: he doesn't fall in behind you again)
	match what:
		"view":
			set_view(a0, "only" in words or "held" in words, a1 if not a1 in ["only", "held"] else "", "sit" in words)
			led = "held" in words
			if led:
				_mouse_t = 0.0
				_keys_t = 0.0
		"cam":
			camera("" if a0 == "auto" else a0)
		"lead":
			_lead = key(a0)
		"put":
			put(a0, a1, "gun" in words)
		"walk", "run":
			walk(a0, words.slice(1), what == "run")
		"charge":
			charge(a0, words.slice(1))
		"follow":
			follow(a0, a1 if a1 != "" else "you")
		"stay":
			for id in a0.split(","):
				var m := _man(id)
				if m != null:
					m.stay()
		"face":
			for id in a0.split(","):
				var m := _man(id)
				if m != null:
					var x := _of_him(a1, m)
					# (the place he's standing at: the way you stand there)
					m.face(x.origin if x.origin.distance_to(m.rig.position) > 0.35 else m.rig.position + x.basis.z.normalized() * 3.0)
		"look":
			for id in a0.split(","):
				look(id, a1)
		"clip":
			var m := _man(a0)
			# (thrown about in first person: it's your picture that shakes. Your own chest
			# and knees would only fold up into it)
			var thrown: bool = a1.begins_with("hurt/") or a1.begins_with("rescue/")
			if m != null and not (thrown and m == me and view in ["eyes", "free"]):
				m.once(a1, float(words[2]) if words.size() > 2 else 1.0)
		"brace", "salute":
			var late := 0.0
			for id in a0.split(","):
				var m := _man(id)
				if m == null:
					continue
				if a1 == "off":
					m.at_ease(late)
					late += randf_range(0.14, 0.34)
					continue
				m.for_whom = men.get(key(a1)) if a1 != "" and a1 != "stay" else null
				if m.for_whom == null and a1 != "" and a1 != "stay":
					push_warning("Live scene: %s isn't here for %s to %s for" % [a1, id, what])
				if what == "brace":
					if not m.braces(INF if a1 == "stay" else ParadeMoves.BRACES, late):
						push_warning("Live scene: %s can't brace up, he hasn't both hands on a DC-15S" % id)
				elif not m.salutes(INF if a1 == "stay" else ParadeMoves.SALUTES, late):
					m.once("life/salute")
					if m.has_hat():
						push_warning("Live scene: %s has no hand left to salute with" % id)
				late += randf_range(0.14, 0.34)
		"chuckle":
			for id in a0.split(","):
				var m := _man(id)
				if m != null:
					m.chuckle(cast_of(id))
		"pose":
			for id in a0.split(","):
				var m := _man(id)
				if m != null:
					m.holds("" if a1 == "off" else a1)
		"helmet":
			for id in a0.split(","):
				var m := _man(id)
				if m != null and m.man != null:
					if a1 == "arm":
						m.under_arm()
					else:
						m.wears(a1 != "off")
		"gun":
			for id in a0.split(","):
				_gun(id, a1 != "off")
		"carry":
			var m := _man(a0)
			if m != null:
				m.carry(a1, "up" in words)
		"comms":
			for id in a0.split(","):
				var m := _man(id)
				if m != null:
					m.on_comms(a1 if a1 != "" else "on")
		"prop":
			var old := place.get_node_or_null("Prop_" + a0)
			if old != null:
				old.name = "gone"
				old.queue_free()
			var it := LiveThings.make(a0) if a1 != "off" else null
			if it != null:
				it.name = "Prop_" + a0
				place.add_child(it)
				it.transform = spot(a1)
		"gone":
			for id in a0.split(","):
				if men.has(key(id)):
					(men[key(id)] as LiveMan).rig.visible = false
		"do":
			place.cue(a0, words.slice(1))
			cue.emit(a0, words.slice(1))
		"after":
			_later.append([float(a0), a1, words.slice(2), _t])
		"meanwhile":
			_meanwhile = true
		"pace":
			_pace = float(a0)
		"as":
			names[a0.to_lower()] = nobody(a0, words.slice(2)) if a1 == "trooper" else a1.to_lower()
		"keep":
			kept = true
		"chat":
			for id in a0.split(","):
				walkabout.chat(id, " ".join(words.slice(1)))
		"talk":
			for id in a0.split(","):
				walkabout.ask(id, a1)
		"sneak":
			walkabout.sneak = a0 != "off"
			_hints()
		"ease":
			at_ease = a0 != "off"
			for m: LiveMan in men.values():
				if m.armed():
					m.stood = minf(m.stood, randf_range(0.2, 3.0))
		"pull":
			pulled(a0, a1, " ".join(words.slice(2)))
		"double":
			var secs := float(a0)
			_double = [float(a1) if a1 != "" else 0.6, secs, maxf(secs, 0.05)]
		"sound":
			var m: LiveMan = men.get(key(a1)) if a1 != "" else null
			if m != null:
				Sfx.play_at(a0, m.rig, float(words[2]) if words.size() > 2 else 0.0)
			else:
				Sfx.play(a0, float(a1) if a1.is_valid_float() else 0.0)
		"shake":
			shake(float(a0), float(a1) if a1 != "" else 0.5)
		_:
			push_warning("Live scene: [after] can't do this: " + what)


## A command straight from the script. Whoever is put somewhere by it, or sent
## away, has nothing left to do from the [after]s before it: somebody who clicks
## fast is there before they are.
func told(what: String, words: Array) -> void:
	if what in ["put", "gone"] and not words.is_empty():
		_drops(filled(String(words[0])))
	else:
		_instead(what, words, _t)
	run(what, words)


## What he was told before `at` and hasn't begun yet he leaves, if this is
## something else of the same kind. (What the script says in one go keeps its
## own times: [after 3 walk ...], [walk ...].)
func _instead(what: String, words: Array, at: float) -> void:
	if INSTEAD.has(what) and not words.is_empty():
		_drops(filled(String(words[0])), INSTEAD[what], at)


## These men's orders that are still to come: of this kind ("": all of them),
## told before `at`.
func _drops(ids: String, kind := "", at := INF) -> void:
	var who := Array(ids.split(",")).map(func(w): return key(String(w)))
	for e in _later.duplicate():
		if not (e[1] in OF_MEN) or (e[2] as Array).is_empty() or float(e[3]) >= at or kind != "" and INSTEAD.get(e[1], "") != kind:
			continue
		var all := String(e[2][0]).split(",")
		var left := Array(all).filter(func(w): return not (key(filled(String(w))) in who))
		if left.size() == all.size():
			continue
		if left.is_empty() or kind != "" and e[1] == "put":
			_later.erase(e)
			if kind != "" and e[1] == "put":
				run(e[1], e[2])      # (that's where he goes from)
		else:
			e[2] = [",".join(left)] + (e[2] as Array).slice(1)


## The dark comes down: what was still to come in that scene doesn't any more.
func cut_short() -> void:
	_later.clear()


func put(id: String, mark: String, armed := false) -> void:
	var who := id.split(",")
	for i in who.size():
		var m := _man(who[i], armed)
		if m == null:
			continue
		# (in your own eyes it's your own legs you see)
		m.rig.visible = m != me or view == "room" or own != null and own.on
		m.put(_round(spot(mark), i))
		if m.look is Vector3:
			m.look = null      # (what he was looking at is in the room he comes from)
		if m == me:
			you.pos = m.rig.position
			you.yaw = m.yaw + PI
			you.pitch = 0.0
			you.vel = Vector3.ZERO
			_held_cut = true


## The i-th man's place round a mark.
func _round(at: Transform3D, i: int) -> Transform3D:
	if i == 0:
		return at
	var o: Vector2 = ROUND[i % ROUND.size()]
	var p := at * Vector3(-o.x, 0, o.y)
	var plan := _paths()
	if plan != null:
		var q := plan.nearest(Vector2(p.x, p.z), Vector2(at.origin.x, at.origin.z))
		if q != Vector2.INF:
			p = Vector3(q.x, p.y, q.y)
	return Transform3D(at.basis, p)


## The same place, or one beside it if somebody stands there by the time he
## comes (or is just ahead of him): two men sent to one mark don't stand in
## each other.
func _free(at: Transform3D, who: LiveMan) -> Transform3D:
	var taken := PackedVector2Array()
	for m: LiveMan in men.values():
		if m == who or not m.rig.visible or m.boss != null:
			continue
		if m.doing != LiveMan.STAND and m.to.has("at"):
			if _bound.has(m) and not bool(_bound[m][1]):
				continue
			taken.append(Vector2(m.to.at.x, m.to.at.z))
		else:
			taken.append(m.pos())
	for i in ROUND.size():
		var t := _round(at, i)
		var clear := true
		for p in taken:
			clear = clear and p.distance_to(Vector2(t.origin.x, t.origin.z)) > 0.55
		if clear:
			return t
	return at


func _settle() -> void:
	for m: LiveMan in _bound.keys():
		if m.doing == LiveMan.STAND:
			_bound.erase(m)
		elif not bool(_bound[m][1]) and m.doing == LiveMan.GO and m.total - m.gone < 2.4:
			_bound[m][1] = true
			var end: Transform3D = _bound[m][0]
			var t := _free(end, m)
			if t.origin.distance_to(end.origin) > 0.1:
				m.go([t.origin], CrewBody._yaw(t.basis), m.runs)


## Off to a mark, past the ones before it. Several men go as a squad: not in
## step, not in one line, and each to a spot of his own round it.
func walk(id: String, marks: Array, fast := false) -> void:
	if marks.is_empty():
		return
	var who := id.split(",")
	for i in who.size():
		var m := _man(who[i])
		if m == null:
			continue
		var end := _round(spot(String(marks[-1])), i)
		if place != null and who.size() == 1:
			end = place.up_to(m, String(marks[-1]), end)
		var points := []
		for k in marks.size() - 1:
			points.append(spot(String(marks[k])).origin)
		points.append(end.origin)
		m.look = null
		m.side = 0.0 if who.size() == 1 else [0.0, 0.42, -0.42, 0.2, -0.3, 0.5][i % 6]
		m.wait = 0.0 if i == 0 else 0.22 * i + randf() * 0.25
		var yaw: Variant = CrewBody._yaw(end.basis)
		m.go(points, yaw, fast)
		_bound[m] = [end, false]


## How many fire as they run just now.
func firing() -> int:
	return men.values().reduce(func(n: int, m: LiveMan) -> int: return n + int(m.fires != null and m.fires.on), 0)


## [charge ID MARK at TARGET]: he runs there and fires as he goes (RunFire), at a
## mark, a man, or straight ahead of him. ID may be a list. With "past MARK" at
## the end he only opens fire once he's by there.
func charge(id: String, words: Array) -> void:
	var by := words.find("past")
	var past := spot(String(words[by + 1])).origin if by >= 0 and by + 1 < words.size() else Vector3.INF
	if by >= 0:
		words = words.slice(0, by)
	var at := words.find("at")
	var what := String(words[at + 1]) if at >= 0 and at + 1 < words.size() else ""
	walk(id, words.slice(0, at) if at >= 0 else words, true)
	var goal: Variant = null
	if what != "" and place != null:
		goal = place.target(what)
		if goal == null and men.has(key(what)):
			goal = (men[key(what)] as LiveMan).rig
		if goal == null:
			goal = place.to_global(spot(what).origin + Vector3(0, 1.1, 0))
	for i in id.split(","):
		var m := _man(i)
		if m != null and not m.charge(goal, past):
			push_warning("Live scene: %s can't fire as he runs, he hasn't both hands on a DC-15S" % i)


func follow(id: String, boss: String) -> void:
	var b := _man(boss)
	var who := id.split(",")
	for i in who.size():
		var m := _man(who[i])
		if m == null or b == null or m == b:
			continue
		m.look = null
		_aside.erase(m)
		# (each his own place behind him, also when they're told one by one)
		var taken := []
		for o: LiveMan in men.values():
			if o != m and (o.boss == b or _aside.has(o)):
				taken.append(int(o.get_meta("place_behind", 0)))
		var at := 0
		while at in taken:
			at += 1
		m.set_meta("place_behind", at)
		m.follow(b, BEHIND[at % BEHIND.size()].x, BEHIND[at % BEHIND.size()].y)


## You walk at a man who follows you: he gets out of your way, and falls in
## again once you're past. He never holds you up himself.
func _make_way(keys: Vector2, delta: float) -> void:
	var here := Vector2(you.pos.x, you.pos.z)
	var f := you.forward()
	var push := Vector2(f.x, f.z) * keys.y + Vector2(cos(you.yaw), -sin(you.yaw)) * keys.x
	for m: LiveMan in men.values():
		if m == me or not m.rig.visible:
			continue
		var by := m.pos() - here
		if _aside.has(m):
			_aside[m] += delta
			if (m.arrived and by.length() > 1.5 and (_aside[m] > 1.6 or by.length() > 2.6)) or _aside[m] > 9.0:
				_aside.erase(m)
				var b: Vector2 = BEHIND[int(m.get_meta("place_behind", 0)) % BEHIND.size()]
				m.follow(me, b.x, b.y)
				continue
			if not m.arrived:
				continue
		elif m.boss != me:
			continue
		if push == Vector2.ZERO or by.length() > 0.95 or by.normalized().dot(push.normalized()) < 0.35:
			continue
		var to := _out_of_way(m, here, push.normalized())
		if to != Vector2.INF:
			var place_ := int(m.get_meta("place_behind", 0))
			m.go([Vector3(to.x, m.rig.position.y, to.y)], atan2(here.x - to.x, here.y - to.y))
			m.set_meta("place_behind", place_)
			_aside[m] = 0.0


func _out_of_way(m: LiveMan, here: Vector2, push: Vector2) -> Vector2:
	var plan := _paths()
	var side := Vector2(-push.y, push.x)
	if side.dot(m.pos() - here) < 0.0:
		side = -side
	for p: Vector2 in [m.pos() + side * 0.9, m.pos() + side * 0.8 - push * 0.5, here + side * 1.15 - push * 0.4, here + side * 1.0 - push * 1.0,
			here - side * 1.1 - push * 0.7, here - push * 1.5, m.pos() + push * 1.6 + side * 0.5]:
		var q := p
		if plan != null:
			q = plan.nearest(p, m.pos())
			if q == Vector2.INF or q.distance_to(p) > 0.3:
				continue
			var w := way(m.pos(), q, m)
			if w.size() > 1 and CrewPaths.length(w) > 3.4:
				continue
		if q.distance_to(here) < 0.75:
			continue
		var free := true
		for o: LiveMan in men.values():
			if o != m and o != me and o.rig.visible and o.pos().distance_to(q) < 0.6:
				free = false
		if free:
			return q
	return Vector2.INF


func look(id: String, at: String) -> void:
	var m := _man(id)
	if m == null:
		return
	if at == "off" or at == "":
		m.look = null
		m.next_look = Vector3.INF
		m.looks = Vector3.INF
		return
	var o: LiveMan = men.get(key(at))
	if o != null and o != m and (o.rig.visible or o == me or not place.marks.has(at)):
		m.look = o
	else:
		var t := spot(at).origin
		m.look = t + Vector3(0, 1.4, 0) if t.y - floor_y(Vector2(t.x, t.z)) < 0.3 else t


func _gun(id: String, yes: bool) -> void:
	var m := _man(id)
	if m == null or m.man == null:
		return
	if yes and not m.man.armed:
		var rig := dressed(cast_of(m.id), look_of(m.id), true)
		rig.transform = m.rig.transform
		place.add_child(rig)
		m.rig.queue_free()
		m.foot = null
		show_up(rig)
		m.wear(rig)
		m._stand(0.0)
	elif m.man.gun_node() != null:
		m.man.gun_node().visible = yes
		m.man.gun_away = not yes       # (his rig would have it back a frame later)
		if m.doing == LiveMan.STAND and m.pose == "" and (m.clip in LiveMan.AT_ARMS) != yes:
			m._stand(0.5)


# ---------------------------------------------------------------- waiting

## He hasn't set off yet ([after 2 walk him there]), and now they wait for him:
## he goes at once, and whatever else he was going to do comes as much sooner.
func _sets_off(id: String) -> bool:
	var his := _later.filter(func(e): return e[1] in OF_MEN and not (e[2] as Array).is_empty() and id in Array(String(e[2][0]).split(",")).map(func(w): return key(filled(String(w)))))
	var goes := INF
	for e in his:
		if e[1] in ["walk", "run", "charge"]:
			goes = minf(goes, float(e[0]))
	if goes == INF:
		return false
	for e in his:
		e[0] = maxf(0.0, float(e[0]) - maxf(0.0, goes - 0.25))
	return true


## Is what the story waits for done? wait_for: these men are where they were
## sent. wait_cue: the place has done it. wait_near: you're there.
func waits(what: String, words: Array, t: float) -> bool:
	match what:
		"wait_for":
			var who := words.map(func(w): return key(String(w)))
			if who.is_empty() or "all" in who:
				who = men.keys()
			for id in who:
				if not men.has(id):
					continue
				var m: LiveMan = men[id]
				if _sets_off(id):
					return t < 40.0
				if not m.arrived and (m.rig.visible or m == me and view == "eyes"):
					return t < 40.0      # (whatever keeps him: the story doesn't end here)
			return false
		"wait_cue":
			if _done.has(String(words[0])):
				_done.erase(String(words[0]))
				return false
			return t < 60.0 or "long" in words
		"wait_near":
			var at := spot(String(words[0])).origin
			if you_at().distance_to(Vector2(at.x, at.z)) < 2.0:
				return false
			return words.size() < 2 or t < float(words[1])
		"cutaway":
			if view == "room" and t < (float(words[1]) if words.size() > 1 else 3.0):
				return true
			camera("")
	return false


## Everybody is where he was off to, now (a test with no time to walk).
func be_there() -> void:
	for m: LiveMan in men.values():
		if m.free or m.to.is_empty() or not m.to.has("at"):
			continue
		var y: Variant = m.to.get("yaw")
		if m.to.has("see"):
			y = m._yaw_to(m.to.see)
		var at: Vector3 = m.to.at
		m.put(Transform3D(Basis(Vector3.UP, float(y) if y != null else m.yaw), Vector3(at.x, floor_y(Vector2(at.x, at.z)), at.z)))
		if m == me:
			you.pos = m.rig.position
			you.yaw = m.yaw + PI


func you_at() -> Vector2:
	return me.pos() if view == "room" or me == null else Vector2(you.pos.x, you.pos.z)


func your_eyes() -> Vector3:
	return me.eyes() if view == "room" and me != null else you.pos + Vector3(0.0, LiveMan.EYES, 0.0)


# ---------------------------------------------------------------- lines

func _display(id: String) -> Array:
	var w := id.to_lower()
	var t := trooper_of(w)
	if not t.is_empty() and String(t.get("cast", "")) == "":
		return [String(t.get("name", "")), Color("eefaff")]
	var cid := cast_of(w)
	var info := Cast.info(cid)
	if info.is_empty():
		return [id.capitalize(), Color("e9b824")]
	return [Cast.short_of(cid), Color(String(info.get("col", "eefaff")))]


## Somebody says a line. `shown` is his name on the box ("" = by himself), and
## `far` that he's on the radio.
func say(id: String, text: String, far := false, shown := "", colour := Color.WHITE) -> void:
	var wait_for_it := not _meanwhile
	var told: Control = _line
	_meanwhile = false
	if wait_for_it:
		_hush_line()
	if text.contains("{"):
		for k in names:
			text = text.replace("{%s}" % k, String(_display(String(k))[0]))
	var who := key(id) if id != "" else ""
	var m: LiveMan = men.get(who)
	if shown == "" and id != "":
		var d := _display(who)
		shown = d[0]
		colour = d[1]
	for o: LiveMan in men.values():
		if o != m and o.comms != null and not o.comms.listens:
			o.comms.talk(false)
	if far and m != null and m.rig.visible:
		m.on_comms("on")
	# (on the comlink, but the picture has cut to him: over his own head then)
	if far and m != null and view == "room" and place.cams.has(_cam_forced) and (place.cams[_cam_forced].at as Vector3).distance_to(m.rig.position) < 9.0:
		far = false
	# (a close look at a thing, with nobody in the picture: his words don't cover it)
	var thing: bool = (view == "room" or held) and place.cams.has(_cam_forced) and place.cams[_cam_forced].get("thing", false)
	if m == null or far or not m.rig.visible or thing or (m == me and view != "room"):
		_strip_say(id, text, far or m == null and id != "" and who != "everybody", shown, colour)
		_line = _strip
		if thing and m != null and not far:
			_talks(m, text)
	else:
		var b := _box_of(m)
		for o: LiveBox in _boxes:
			if o.over:
				o.visible = false       # (the one before it is still fading: two on top of each other can't be read)
		b.hold = _pace
		b.on_air = key(id) in place.on_air
		b.say(m, cast_of(who), shown, colour, text, 2.0 if m.pose == "" else _head_high(m))
		_line = b
		_talks(m, text)
	_heard(m)
	_spoke = m
	if not wait_for_it:
		_line = told          # (the story's own line goes on under it: with nobody left to say it was over the story stood still)


## A line from a place's own code, over his head: the story goes on under it.
func aside(id: String, text: String) -> void:
	_meanwhile = true
	say(id, text)


## Somebody takes you by the shoulder and brings you back (LiveTalk).
func pulled(id: String, mark: String, text := "") -> void:
	walkabout.pulled(id, mark, text)


## How far over the deck his words hang: he may be sat down, or on his knees.
func _head_high(m: LiveMan) -> float:
	return m.head().y - m.rig.global_position.y + 0.24 if m.man != null and m.man.skeleton() != null else 2.0


func _box_of(m: LiveMan) -> LiveBox:
	for b: LiveBox in _boxes:
		if b.man == m or b.over and not b.visible:
			return b
	var b := LiveBox.new()
	over.add_child(b)
	over.move_child(b, 0)
	_boxes.append(b)
	return b


## Is somebody as near as that, right in front of him?
func _before(m: LiveMan, near: float) -> bool:
	for o: LiveMan in men.values():
		if o == m or o.rig == null or not o.rig.is_visible_in_tree():
			continue
		var d := m.rig.global_transform.affine_inverse() * o.rig.global_position
		if d.z > 0.0 and Vector2(d.x, d.z).length() < near and absf(d.x) < d.z:
			return true
	return false


## He talks with his hands, and his head goes with it.
func _talks(m: LiveMan, text: String) -> void:
	if m.man == null:
		return
	m.talk = 0.9 + text.length() / 26.0
	var f := VetFolk.face(m.man)          # (townspeople have a mouth)
	if f != null:
		f.speak(m.talk - 0.6)
	if m.man.flow != null:
		m.man.flow.talking = true
	var g := GesturePick.for_line(text)
	if m is ShipCaller:
		g = (m as ShipCaller).hands(g)
	elif g == "gest/hands_forward" and _before(m, 0.95):
		g = "gest/acknowledging"          # (both hands out would be in the other one's face)
	if m.comms != null and m.comms.busy():
		# (one hand at his helmet: he doesn't wave the other one about, his head has to do)
		if m.body != null:
			if "nod" in g:
				m.body.nod()
			else:
				m.body.shake(g)
	elif g != "" and m.doing != LiveMan.GO and not m.man.is_gesturing() and not (m.moves != null and (m.moves.busy() or m.moves.raised())):
		m.man.gesture(g, 0.35)
		if m.body != null:
			m.body.shake(g)


## Whoever stands near looks round at him, one after the other; he looks at
## you, or at the man who spoke before him.
func _heard(m: LiveMan) -> void:
	if m == null:
		return
	for o: LiveMan in men.values():
		if o != m and o.pos().distance_to(m.pos()) < HEARS:
			o.hears(m.eyes(), randf_range(0.12, 0.75))
	var at := _spoke if _spoke != null and _spoke != m and _spoke.pos().distance_to(m.pos()) < HEARS else me
	if at == m or at == null:
		at = _spoke
	if at != null and at != m:
		m.hears(at.eyes() if at != me or view == "room" else you.eye().origin, 0.05)


func _strip_say(id: String, text: String, radio: bool, shown: String, colour: Color) -> void:
	_strip_name.text = shown + ("  ·  on the comm" if radio and id.to_lower() not in ["computer", "you"] else "")
	_strip_name.visible = shown != ""
	_strip_name.add_theme_color_override("font_color", colour.lerp(UITheme.TEXT, 0.25))
	var wide := clampf(text.length() * 8.6, 260.0, 700.0)
	_strip_text.custom_minimum_size.x = wide
	_strip_text.size = Vector2(wide, 0.0)       # (or its first frame is one letter wide and a mile high)
	if id == "":
		_strip_line = Speech.type_out(_strip_text, "", "[i]%s[/i]" % text)
	else:
		_strip_line = Speech.type_out(_strip_text, cast_of(key(id)), text, {"radio": radio and key(id) != "you", "cps": LiveBox.CPS})
	_strip_t = 0.0
	_strip_on = true
	_strip.visible = true
	_strip.reset_size()


## Words over a shot of ships ([cine]), where nobody stands: along the bottom,
## the same as somebody on the radio in here. words() moves them on.
func say_over(id: String, text: String, radio: bool, shown: String, colour: Color) -> void:
	_hush_line()
	_strip_say(id, text, radio, shown, colour)
	_line = _strip


func words(delta: float) -> void:
	_step_lines(delta)
	if asking and _ask_all > 0.0:
		_ask_left -= delta
		_ask_bar.value = _ask_left / _ask_all
		if _ask_left <= 0.0:
			_pick(-1)


func typing() -> bool:
	if _line == _strip:
		return _strip_line != null and _strip_line.typing()
	return _line != null and (_line as LiveBox).typing()


func talking() -> bool:
	return _line != null


## A click: his words at once, or on to the next line.
func hurry() -> void:
	if _line == null:
		return
	if _line == _strip:
		if _strip_line.typing():
			_strip_line.finish()
		else:
			_strip_t = 99.0
	else:
		(_line as LiveBox).hurry()


func _hush_line() -> void:
	if _line == _strip:
		if _strip_line != null:
			_strip_line.stop()
		_strip_on = false
	elif _line != null:
		(_line as LiveBox).hush()
	_line = null


func hush() -> void:
	_hush_line()
	for b: LiveBox in _boxes:
		b.hush()
	_strip_on = false


## Everybody's head in the picture but his: where, and how many pixels from the
## middle of it to its edge.
func _heads(but: LiveMan) -> PackedVector3Array:
	var all := PackedVector3Array()
	var into := cam.global_transform.affine_inverse()
	for m: LiveMan in men.values():
		if m == but or m.man == null or m.man.skeleton() == null or not m.rig.is_visible_in_tree():
			continue
		var h := m.head()
		var on := into * h
		if on.z < -0.3:
			var p := cam.unproject_position(h) * over.size / Vector2(_vp.size)
			all.append(Vector3(p.x, p.y, 0.14 * over.size.y / 2.0 / tan(deg_to_rad(cam.fov * 0.5)) / -on.z))
	return all


func _step_lines(delta: float) -> void:
	LiveBox.taken[1] = Rect2(_card.position, _card.size).grow(10.0) if _card.visible else Rect2()
	for b: LiveBox in _boxes:
		b.tick(delta, cam, over.size, Vector2(_vp.size), PackedVector3Array() if b.over else _heads(b.man))
		if b != _line and not b.over and b.done():
			b.hush()
	if _strip_line != null and _strip_on:
		if _strip_line.typing():
			_strip_line.tick(delta)
		else:
			_strip_t += delta
	_strip_fade = move_toward(_strip_fade, 1.0 if _strip_on else 0.0, delta / 0.16)
	_strip.modulate.a = _strip_fade
	_strip.visible = _strip_fade > 0.0 and not _ask.visible
	if _strip.visible and _strip_t < 0.4:
		_strip.reset_size()
	if _line == null:
		if _strip_on and _strip_t > 1.6:
			_strip_on = false
		return
	var is_over := false
	if _line == _strip:
		is_over = not _strip_line.typing() and _strip_t >= (LiveBox.HOLD + _strip_line.plain.length() * LiveBox.HOLD_LETTER) * _pace
		if is_over:
			_strip_on = false
	else:
		is_over = (_line as LiveBox).done()
		if is_over:
			(_line as LiveBox).over = true      # (it fades by itself)
	if is_over:
		_line = null
		for m: LiveMan in men.values():
			if m.comms != null:
				m.comms.talk(false)
		said.emit()


# ---------------------------------------------------------------- a choice

## Ask you something: a button and a number for each answer. chosen(index)
## comes when you've picked, or -1 after `seconds` (0 = take your time).
func ask(text: String, answers: Array, seconds := 0.0) -> void:
	_clear_ask()
	_ask_text.text = text
	_ask_text.visible = text != ""
	for i in answers.size():
		var b := UITheme.key_button(str(i + 1), String(answers[i]), _pick.bind(i))
		b.custom_minimum_size.x = 520
		options.add_child(b)
	_ask_all = seconds
	_ask_left = seconds
	_ask_bar.visible = seconds > 0.0
	_ask_bar.value = 1.0
	asking = true
	_ask.visible = true
	_ask.reset_size()
	Sfx.wire_buttons(options)


func _pick(i: int) -> void:
	if not asking:
		return
	_clear_ask()
	chosen.emit(i)


func _clear_ask() -> void:
	asking = false
	_ask.visible = false
	for c in options.get_children():
		options.remove_child(c)
		c.queue_free()


# ---------------------------------------------------------------- how you see it

## The view the script asks for. The one you picked with V goes before it,
## where V does something.
func set_view(mode: String, only := false, at := "", sits := false) -> void:
	_sit_from = cam.transform
	_sit_t = 0.0 if sits and view in ["eyes", "free"] else 1.0
	locked = only or mode in ["free", "seat"]
	if not locked and mode in ["room", "eyes"]:
		var mine := _pref()
		if mine != "":
			mode = mine
	_go_view(mode)
	if mode == "seat" and me != null:
		_seat = spot(at) if at != "" else Transform3D(Basis(Vector3.UP, me.yaw), me.rig.position + Vector3(0, 1.24, 0))
		_seat_look = Vector2.ZERO


func _go_view(mode: String) -> void:
	var was := view
	if was == "room" and mode != "room":
		_give_back()
	view = mode
	if me != null:
		if was == "room" and mode in ["eyes", "free"]:
			you.pos = me.rig.position
			you.yaw = me.yaw + PI
			you.pitch = 0.0
			you.vel = Vector3.ZERO
			_held_cut = true
		elif was in ["eyes", "free"] and mode == "room" and not held:
			# You go on on your own two feet, from where you are now.
			var to := me.to
			var fast := me.runs
			var there := me.arrived
			me.put(Transform3D(Basis(Vector3.UP, you.yaw + PI), you.pos))
			if not there and to.has("at"):
				me.go([to.at], to.get("yaw"), fast)
		me.rig.visible = mode == "room"
		_own_body()
		if mode == "room":
			me.rig.visible = true      # (LiveBody lets go of a body by hiding it: V left you invisible in the corner's picture)
	_free_mouse = false
	_yaw_v = 0.0
	_pitch_v = 0.0
	_cam_is = ""
	_hints()
	viewed.emit(mode)


## Your legs under your own eyes: always on your feet, in a seat when you sit
## there for the others too.
func _own_body() -> void:
	if me.man == null or me.man.skeleton() == null:
		return
	if own == null or own.rig != me.man:
		own = LiveBody.new(me.man, me.body)
	own.show(view in ["eyes", "free"] or view == "seat" and (me.seated or me.pose.contains("sit")))


## V: the corner of the room, or your own eyes.
func swap_view() -> void:
	if locked or place == null:
		return
	_keep("v_known", true)      # (first: so the small row of keys comes, and not the card)
	_go_view("eyes" if view == "room" else "room")
	_keep("view", view)
	_card_fade = minf(_card_fade, 4.0)      # (it says what V does now, and goes)
	Sfx.play("ui_tab")


static func _pref() -> String:
	var f := ConfigFile.new()
	return String(f.get_value("story", "view", "")) if f.load(PREFS) == OK else ""


## A camera by name, or "" for the one of whichever room he's in.
func camera(called: String) -> void:
	_cam_forced = called


func shake(amount: float, seconds: float) -> void:
	if motion:
		_shake = [amount, seconds, maxf(seconds, 0.05)]


# ---------------------------------------------------------------- a frame

func _process(delta: float) -> void:
	if place == null or not is_visible_in_tree():
		return
	_mouse()
	if paused:
		return
	step(minf(delta, 0.1))


## Move it all on (a test does this by hand).
func step(delta: float) -> void:
	_t += delta
	for e in _later.duplicate():
		e[0] = float(e[0]) - delta
		if float(e[0]) <= 0.0 and _later.has(e):
			_later.erase(e)
			_instead(e[1], e[2], e[3])
			run(e[1], e[2])
	place.tick(delta)
	_settle()
	_hold(delta)
	if me != null and view == "room":
		_lead_you(delta)
	for m: LiveMan in men.values():
		if m == me and view in ["eyes", "free"] and not held:
			continue
		m.tick(delta)
	if me != null and view in ["eyes", "free"] and not held:
		_walk_you(delta)
	walkabout.tick(delta)
	_step_view(delta)
	words(delta)
	_hint_fade -= delta
	_hint.modulate.a = clampf(_hint_fade / 1.5, 0.0, 1.0) * 0.9 * (1.0 - _black())
	_hint.visible = _hint_fade > 0.0
	_under_corner()
	_card_comes()
	_step_card(delta)


func _mouse() -> void:
	var want := Input.MOUSE_MODE_VISIBLE
	if view != "room" and not _free_mouse and not asking and not paused and not page_over and get_window().has_focus():
		want = Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode != want:
		Input.mouse_mode = want


## Which way you're pressing: x to the right, y ahead. (`arrows`: those too,
## when there's no answer to pick with them.)
func _pressed(arrows := true) -> Vector2:
	if led:
		return Vector2.ZERO
	if pad.is_valid():
		return pad.call()
	if get_viewport().gui_get_focus_owner() is LineEdit or not get_window().has_focus():
		return Vector2.ZERO
	return Vector2(float(Input.is_key_pressed(KEY_D) or (arrows and Input.is_key_pressed(KEY_RIGHT))) - float(Input.is_key_pressed(KEY_A) or (arrows and Input.is_key_pressed(KEY_LEFT))),
			float(Input.is_key_pressed(KEY_W) or (arrows and Input.is_key_pressed(KEY_UP))) - float(Input.is_key_pressed(KEY_S) or (arrows and Input.is_key_pressed(KEY_DOWN))))


var _lead_by := Transform2D()        # what "ahead" and "right" are on the floor while you hold a key
var _lead_keys := Vector2.ZERO
var _sent := {}                      # where the scene had sent you when you took over: {at, yaw or see, runs}

## Seen from the corner of the room you walk yourself as well: ahead is into the
## picture. Let go, and the scene takes you on to where it wants you.
func _lead_you(delta: float) -> void:
	var keys := Vector2.ZERO if locked or me.free or me.seated or me.hidden or not me.rig.visible else _pressed(not asking)
	if keys == Vector2.ZERO:
		_lead_keys = keys
		if me.led > 0.0:
			me.stay()
			_keys_t = TAKES_OVER
		elif _keys_t > 0.0:
			_keys_t -= delta
			if _keys_t <= 0.0 and not _sent.is_empty():
				if me.arrived or me.to.has("halt"):       # (else the scene has sent you somewhere since)
					me.go([_sent.at], _sent.get("yaw"), _sent.runs)
					if _sent.has("see"):
						me.to["see"] = _sent.see
				_sent = {}
		return
	if not me.to.has("led"):
		# (sent somewhere just now, or on his way there when you took over)
		if me.to.has("at") and not me.arrived and not me.to.has("halt"):
			_sent = {"at": me.to.at, "yaw": me.to.get("yaw"), "runs": me.runs}
			if me.to.has("see"):
				_sent["see"] = me.to.see
		elif me.led <= 0.0 and _keys_t <= 0.0:
			_sent = {}
	# (a cut to another camera doesn't turn you round: not until you press something else)
	if keys != _lead_keys:
		_lead_keys = keys
		var b := cam.global_basis
		var right := Vector2(b.x.x, b.x.z).normalized()
		_lead_by = Transform2D(right, Vector2(right.y, -right.x), Vector2.ZERO)
	var dir := (_lead_by.x * keys.x + _lead_by.y * keys.y).normalized()
	var circles := []
	for m: LiveMan in men.values():
		if m != me and m.rig.visible and m.boss != me and not _aside.has(m):
			circles.append([m.pos(), 0.27])
	you.circles = place.circles + place.movers + circles
	you.pos = me.rig.position
	you.yaw = atan2(-dir.x, -dir.y)
	_make_way(Vector2(0, 1), delta)
	# along a wall he goes beside it, and before one he stands
	var here := me.pos()
	var fast := Input.is_key_pressed(KEY_SHIFT) or (not _sent.is_empty() and bool(_sent.runs))
	var probe := 0.8 if fast else 0.42
	var free_ := you.resolve(here + dir * probe) - here
	# (between a man and the table there may be no room for you at all)
	you.circles = place.circles
	var tight := you.resolve(here + free_).distance_to(here + free_) > 0.05
	if tight or free_.length() < probe * 0.35 or free_.normalized().dot(dir) < 0.1:
		if me.led > 0.0:
			var most := 0.0
			while most < probe and you.resolve(here + dir * (most + 0.03)).distance_to(here + dir * (most + 0.03)) < 0.01:
				most += 0.03
			me.stay(most)
		_keys_t = TAKES_OVER
		return
	me.leads(free_.normalized(), RUN_LED if fast else WALK_LED, fast)
	# (out of a picture that was made for the talk at the table: the room's own camera has you again)
	if _cam_forced != "" and not cam.is_position_in_frustum(me.rig.position + Vector3(0, 1.2, 0)):
		_cam_forced = ""
	me.arrived = _sent.is_empty() or here.distance_to(Vector2(_sent.at.x, _sent.at.z)) < 1.2


## The scene has you again as it had you before you took over.
func _give_back() -> void:
	if me == null or not (me.led > 0.0 or me.to.has("halt") or not _sent.is_empty()):
		return
	var sent := _sent
	_sent = {}
	_keys_t = 0.0
	_lead_keys = Vector2.ZERO
	me.put(Transform3D(Basis(Vector3.UP, me.yaw), me.rig.position))
	me.led = 0.0
	if not sent.is_empty():
		me.go([sent.at], sent.get("yaw"), sent.runs)
		if sent.has("see"):
			me.to["see"] = sent.see


const WALK_LED := 1.75
const RUN_LED := 3.4


## In your own eyes: the scene walks you along, until you walk yourself.
func _walk_you(delta: float) -> void:
	var keys := _pressed()
	_mouse_t -= delta
	var going := not me.arrived and view == "eyes"
	if keys != Vector2.ZERO:
		me.placed = false
		_keys_t = TAKES_OVER
	elif _keys_t > 0.0:
		_keys_t -= delta
		if _keys_t <= 0.0 and going:
			me.go([me.to.at], me.to.get("yaw"), me.runs)      # (from where you are now)
			me.doing = LiveMan.GO
	you.fast = 1.0
	keys = walkabout.keys(keys, delta)
	_make_way(keys, delta)
	var circles := []
	for m: LiveMan in men.values():
		if m != me and m.rig.visible and m.boss != me and not _aside.has(m):
			circles.append([m.pos(), 0.27])
	var input := keys
	if _keys_t > 0.0 or view == "free":
		you.circles = place.circles + place.movers + circles
		you.fast = RUN_EYES / HubWalk.SPEED if (me.runs and going) or Input.is_key_pressed(KEY_SHIFT) else 1.0
	elif going:
		you.circles = place.circles
		input = _along(delta)
	else:
		you.circles = place.circles + place.movers + circles
	if walkabout.low:
		you.fast = minf(you.fast, 1.0) * 0.5
	if walkabout.held.is_empty() and you.step(input, delta):
		Sfx.play("step_deck", 2.0 if you.vel.length() > 2.8 else 0.0, 0.05)
	if you.floor_at.is_valid() == false:
		you.pos.y = 0.0
	# The body you don't see: the others follow it, and look at it.
	me.rig.position = you.pos
	me.yaw = wrapf(you.yaw + PI, -PI, PI)
	me.rig.rotation.y = me.yaw
	me.speed = Vector2(you.vel.x, you.vel.z).length()
	me.doing = LiveMan.GO if me.speed > 0.15 else LiveMan.STAND
	if own != null and own.on:
		if me.body != null:
			me.body.floor_at = tread_y if place.floor_at.is_valid() else Callable()
		own.crew = me.body
		own.walks(delta, you)
	if going and me.to.has("at"):
		var left := Vector2(me.to.at.x - you.pos.x, me.to.at.z - you.pos.z).length()
		if left < (1.2 if _keys_t > 0.0 else 0.25) or (_keys_t <= 0.0 and me.gone >= me.total - 0.05):
			me.arrived = true
	_turn_you(delta, going)


## The keys the scene presses for you.
func _along(delta: float) -> Vector2:
	if me.wait > 0.0:
		me.wait -= delta
		return Vector2.ZERO
	var fast := me.runs
	var most := RUN_EYES if fast else (me.pace if me.pace > 0.0 else 1.55)
	var left := me.total - me.gone
	var want := minf(most, sqrt(2.0 * (2.6 if fast else 1.4) * maxf(0.0, left)) + 0.06)
	me.on_run = fast
	var dir := (me._on(minf(me.gone + 0.5, me.total)) - Vector2(you.pos.x, you.pos.z))
	var ahead := dir.normalized() if dir.length() > 0.02 else Vector2.ZERO
	want = room_ahead(me, ahead, want)
	me.was = move_toward(me.was, want, (4.0 if fast else 2.4) * delta)
	me.gone = minf(me.total, me.gone + me.was * delta)
	you.fast = me.was / HubWalk.SPEED
	return Vector2(ahead.dot(Vector2(cos(you.yaw), -sin(you.yaw))), ahead.dot(Vector2(-sin(you.yaw), -cos(you.yaw))))


## The poses that take your own eyes down with them, wherever you are.
const DOWN := ["rescue/on_one_knee"]

## Sat down or lying, in your own eyes: your body does what the scene has it do,
## as the others see it, and your eyes are in its head. (Or you'd stand next to
## the bed you lie on, without a head.)
func _hold(delta: float) -> void:
	var on: bool = me != null and view == "eyes" and me.man != null and me.man.skeleton() != null and (place.holds(me.id) or me.pose in DOWN and me.doing == LiveMan.STAND)
	if on:
		_held_seat(delta, not held or _held_cut)
		if own != null:
			own.tidy()
		if held and _held_cut:
			# (from one place he's held in to another at once)
			_seat_look = Vector2.ZERO
			_seat_v = Vector2.ZERO
	if on != held:
		held = on
		if own != null:
			own.clip = ""
		if on:
			_sit_from = cam.transform
			_sit_t = 1.0 if _held_cut else 0.0
			_seat_look = Vector2.ZERO
			_seat_v = Vector2.ZERO
			_seat_wide = Vector2(1.25, 0.85)
			if me.pose in DOWN and me.clip != me.pose:
				me._play(me.pose, 0.0 if _held_cut else 0.6)      # (you were still walking as it came)
		elif me != null and view == "eyes":
			var f := -cam.basis.z
			you.pos = Vector3(me.rig.position.x, floor_y(me.pos()), me.rig.position.z)
			you.vel = Vector3.ZERO
			# (put somewhere else at once, you look where you were put)
			you.yaw = atan2(-f.x, -f.z) if Vector2(f.x, f.z).length() > 0.2 and not _held_cut else me.yaw + PI
			you.pitch = 0.0
			_up_from = cam.transform
			_up_t = 1.0 if _held_cut else 0.0
		_hints()
	_held_cut = false


func _held_seat(delta: float, at_once: bool) -> void:
	var up := me.man.chest_up()
	var f := me.man.chest_faces()
	if me.pose in DOWN:
		f = Vector3(sin(me.yaw), 0.0, cos(me.yaw))           # (bent double on one knee: your head's up all the same)
		up = Vector3.UP
	elif f.y > 0.5:
		f = (f - up * 0.42).normalized()                          # (a pillow under your head)
	else:
		f = Vector3(f.x, f.y * 0.25, f.z).normalized()       # (a bent back doesn't have you look at the floor)
		up = Vector3.UP
	var side := up.cross(f).normalized()
	var b := Basis(side, f.cross(side).normalized(), f)
	var head := me.man.bone_at("head")
	if head == Vector3.INF:
		return
	head += b.y * 0.07 + b.z * (0.16 if f.y > 0.5 else 0.11)
	if at_once or _held_at == Vector3.INF:
		_held_b = b
		_held_at = head
	else:
		_held_b = _held_b.slerp(b, 1.0 - exp(-6.0 * delta))
		_held_at = _held_at.lerp(head, 1.0 - exp(-13.0 * delta))
	_seat = Transform3D(_held_b.orthonormalized(), _held_at)
	you.pos = Vector3(me.rig.position.x, floor_y(me.pos()), me.rig.position.z)
	you.vel = Vector3.ZERO


## Where you look when you leave it to the scene: the way you're going, or at
## what it wants you to see. Your own mouse goes first.
func _turn_you(delta: float, going: bool) -> void:
	if _mouse_t > 0.0 or view == "free":
		_yaw_v = 0.0
		_pitch_v = 0.0
		return
	var want := Vector2(you.yaw, 0.0)
	var eye := you.eye().origin
	var at := Vector3.INF
	if me.look is LiveMan:
		at = (me.look as LiveMan).eyes()
	elif me.look is Vector3:
		at = me.look
	elif going and _keys_t <= 0.0:
		var on := me._on(minf(me.gone + (2.6 if me.runs else 1.8), me.total))
		if on.distance_to(Vector2(eye.x, eye.z)) > 0.5:
			at = Vector3(on.x, eye.y - 0.12, on.y)
		elif me.to.get("yaw") != null:
			want.x = float(me.to.yaw) + PI
	elif _line is LiveBox and _spoke != null and _spoke != me and _spoke.rig.visible and _off_to_side(_spoke.eyes(), eye):
		at = _spoke.eyes()       # (whoever is talking to you)
	elif me.to.has("see"):
		at = (me.to.see as Vector3) + Vector3(0, 1.45, 0)
	elif me.arrived and me.to.get("yaw") != null:
		want.x = float(me.to.yaw) + PI
	if at != Vector3.INF:
		var d := at - eye
		if Vector2(d.x, d.z).length() > 0.2:
			want = Vector2(atan2(-d.x, -d.z), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5))
	var off := angle_difference(you.yaw, want.x)
	var dt := minf(delta, 0.05)
	var q := 3.6
	_yaw_v += (off * q * q - _yaw_v * 2.0 * q) * dt
	_yaw_v = clampf(_yaw_v, -2.6, 2.6)
	_pitch_v += ((want.y - you.pitch) * q * q - _pitch_v * 2.0 * q) * dt
	you.yaw = wrapf(you.yaw + _yaw_v * delta, -PI, PI)
	you.pitch = clampf(you.pitch + _pitch_v * delta, -HubWalk.PITCH_MAX, HubWalk.PITCH_MAX)


## [look you X] where you can't walk: your head turns to it, unless you look
## about yourself.
func _seat_turns(delta: float) -> void:
	_mouse_t -= delta
	if me == null or me.look == null and not (held and me.looks != Vector3.INF) or _mouse_t > 0.0:
		_seat_v = Vector2.ZERO
		return
	# (a man in a seat of his own: where his head really is)
	var at: Vector3 = (me.look as LiveMan).rig.bone_pos("head") + Vector3(0, 0.08, 0) if me.look is LiveMan else (me.look if me.look is Vector3 else me.looks)
	var d := (_seat.affine_inverse() * at).normalized()
	var want := Vector2(clampf(atan2(d.x, d.z), -_seat_wide.x, _seat_wide.x), clampf(asin(clampf(d.y, -1.0, 1.0)), -_seat_wide.y, _seat_wide.y))
	var q := 3.2
	var dt := minf(delta, 0.05)
	_seat_v += ((want - _seat_look) * q * q - _seat_v * 2.0 * q) * dt
	_seat_v = _seat_v.limit_length(1.8)
	_seat_look += _seat_v * dt


## Is that out of the middle of what you see when you look where you were told
## to? (While they stand together you don't look from one to the other.)
func _off_to_side(what: Vector3, eye: Vector3) -> bool:
	if not me.to.has("see"):
		return true
	var there: Vector3 = (me.to.see as Vector3) - eye
	var on := what - eye
	return absf(angle_difference(atan2(there.x, there.z), atan2(on.x, on.z))) > 0.35


func _step_view(delta: float) -> void:
	if not flown.is_empty():
		cam.global_transform = flown.at
		cam.fov = flown.fov
		_light_men()
		return
	var how := "seat" if held else view
	if held and place.cams.has(_cam_forced) and place.cams[_cam_forced].get("thing", false):
		how = "room"             # (what they hold up for everybody to see you see from your bed as well)
	elif held:
		_cam_is = ""
	match how:
		"eyes", "free":
			cam.transform = you.eye()
			cam.fov = FOV_EYES
			if _up_t < 1.0:
				_up_t = minf(1.0, _up_t + delta / UP_SECS)
				cam.transform = _up_from.interpolate_with(cam.transform, smoothstep(0.0, 1.0, _up_t))
		"seat":
			_seat_turns(delta)
			cam.transform = _seat * Transform3D(Basis.from_euler(Vector3(_seat_look.y, _seat_look.x + PI, 0.0)), Vector3.ZERO)
			if _sit_t < 1.0:
				_sit_t = minf(1.0, _sit_t + delta / SIT_SECS)
				cam.transform = _sit_from.interpolate_with(cam.transform, _sit_t * _sit_t * _sit_t * (_sit_t * (_sit_t * 6.0 - 15.0) + 10.0))
			cam.fov = FOV_EYES
		_:
			_corner(delta)
	_light_men()
	_see_double(delta)
	if float(_shake[1]) > 0.0:
		_shake[1] = float(_shake[1]) - delta
		var k := pow(clampf(float(_shake[1]) / float(_shake[2]), 0.0, 1.0), 1.4) * float(_shake[0]) / 14.0
		var t := _t * TAU
		cam.transform *= Transform3D(Basis.from_euler(Vector3(sin(t * 6.3) + 0.6 * sin(t * 9.7 + 1.0), 0.6 * sin(t * 5.1 + 2.0), 0.9 * sin(t * 7.1 + 0.5)) * 0.011 * k),
			Vector3(sin(t * 5.7), sin(t * 8.9 + 0.7), 0.0) * 0.014 * k)


## It comes in a second, throbs, and lets go again.
func _see_double(delta: float) -> void:
	if float(_double[1]) <= 0.0:
		_rect.material = null
		return
	_double[1] = float(_double[1]) - delta
	if _rect.material == null:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = DOUBLE
		_rect.material = m
	var gone := float(_double[2]) - float(_double[1])
	var k := smoothstep(0.0, 0.7, gone) * smoothstep(0.0, 0.9, float(_double[1])) * float(_double[0])
	var apart := k * (0.35 + 0.65 * (0.5 - 0.5 * cos(gone * 2.4))) * (1.0 if motion else 0.4)
	var mat := _rect.material as ShaderMaterial
	mat.set_shader_parameter("k", clampf(k, 0.0, 1.0))
	mat.set_shader_parameter("off", Vector2(0.034, 0.007 * sin(gone * 1.7)) * apart)


## Their light comes round with every cut, and holds still in between.
func _light_men() -> void:
	var from := _cam_is if view == "room" else view
	_rim.light_energy = place.rim
	_rim.light_color = place.rim_col
	_key.light_energy = place.rim * 0.4
	_key.light_color = place.rim_col.lerp(Color.WHITE, 0.6)
	_rim.visible = place.rim > 0.0
	_key.visible = _rim.visible
	if from == _lit_for:
		return
	_lit_for = from
	var b := cam.basis
	var back := Vector3(b.z.x, 0, b.z.z).normalized() if view == "room" else Vector3(0.3, 0, 0.7)
	var side := back.cross(Vector3.UP)
	_rim.basis = Basis.looking_at((back * 0.8 + side * 0.55 + Vector3.DOWN * 0.75).normalized())
	_key.basis = Basis.looking_at((-back * 0.8 + side * 0.5 + Vector3.DOWN * 0.45).normalized())


## The camera in the corner: it hangs where it hangs, turns after whoever it
## follows, and when he's through the door the next room's takes over.
func _corner(delta: float) -> void:
	var who: LiveMan = men.get(_lead, me)
	if who == null and not men.is_empty():
		who = men.values()[0]      # (you aren't in this one)
	if who == null or place.cams.is_empty():
		return
	var p := who.rig.position + Vector3(0, 0.4, 0)
	var next := _cam_forced
	if next == "" or not place.cams.has(next):
		next = _room_cam(p)
	var c: Dictionary = place.cams[next]
	var cut := next != _cam_is
	if cut:
		_cam_is = next
		_cut_at = _t
	var at: Vector3 = c.at
	# (one on a rail along a corridor keeps abreast of him)
	if c.has("to"):
		var rail: Vector3 = (c.to as Vector3) - at
		var u := clampf((p + (c.get("ahead", Vector3.ZERO) as Vector3) - at).dot(rail) / rail.length_squared(), 0.0, 1.0)
		_slide = u if cut else lerpf(_slide, u, 1.0 - exp(-1.8 * delta))
		at += rail * _slide
	var see := p + Vector3(0, 0.75, 0)
	var turns := true
	if c.look is Vector3:
		see = c.look
		turns = float(c.get("turns", 0.0)) > 0.0
		if turns:
			see = see.lerp(p + Vector3(0, 0.75, 0), float(c.turns))
	else:
		var l := key(String(c.look))
		if l != "you" and l != "lead" and men.has(l):
			see = (men[l] as LiveMan).rig.position + Vector3(0, 1.15, 0)
		elif who.doing == LiveMan.GO:
			see += Vector3(sin(who.yaw), 0, cos(who.yaw)) * who.speed * 0.3       # (a little ahead of him)
	var d := see - at
	var want := Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	if cut or not turns:
		_aim = want
		_aim_v = Vector2.ZERO
	else:
		# It has weight, and doesn't follow every step he takes.
		var off := Vector2(angle_difference(_aim.x, want.x), want.y - _aim.y)
		var slack := deg_to_rad(3.0)
		off = Vector2(signf(off.x) * maxf(0.0, absf(off.x) - slack), signf(off.y) * maxf(0.0, absf(off.y) - slack))
		var dt := minf(delta, 0.05)
		var q := 2.7
		_aim_v += (off * q * q - _aim_v * 2.0 * q) * dt
		_aim += _aim_v * delta
	cam.transform = Transform3D(Basis.from_euler(Vector3(_aim.y, _aim.x, 0.0)), at)
	cam.fov = float(c.get("fov", 60.0))


static func _in(c: Dictionary, p: Vector3, more := 0.0) -> bool:
	var r: Variant = c.get("room")
	if r == null:
		return false
	for b: AABB in (r if r is Array else [r]):
		if b.grow(more).has_point(p):
			return true
	return false


func _room_cam(p: Vector3) -> String:
	# (he has to be well out of a room before its camera gives him up)
	if _cam_is != "" and place.cams.has(_cam_is) and _in(place.cams[_cam_is], p, 0.0 if _t - _cut_at > 1.2 else 0.5):
		return _cam_is
	for n in place.cams:
		if _in(place.cams[n], p):
			return n
	return _cam_is if place.cams.has(_cam_is) else String(place.cams.keys()[0])


# ---------------------------------------------------------------- keys and mouse

## True if it was for the scene. The story player passes on what it gets.
func key_pressed(e: InputEvent) -> bool:
	if place == null or not visible or paused or page_over:
		return false
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if led:
			return true
		_mouse_t = 2.2
		if view == "seat" or held:
			_seat_look.x = clampf(_seat_look.x - e.relative.x * HubWalk.SENS, -_seat_wide.x, _seat_wide.x)
			_seat_look.y = clampf(_seat_look.y - e.relative.y * HubWalk.SENS, -_seat_wide.y, _seat_wide.y)
		else:
			you.look(e.relative)
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and view != "room":
		_free_mouse = not _free_mouse
		return true
	if e is InputEventKey and e.pressed and not e.echo:
		if walkabout.key_pressed(e):
			return true
		if e.keycode == KEY_V and not locked:
			swap_view()
			return true
		return answered(e)
	return false


## The number of an answer.
func answered(e: InputEvent) -> bool:
	if not asking or not e is InputEventKey or not e.pressed or e.echo:
		return false
	var n: int = e.keycode - KEY_1 if e.keycode >= KEY_1 and e.keycode <= KEY_9 else e.keycode - KEY_KP_1
	if n < 0 or n >= options.get_child_count():
		return false
	(options.get_child(n) as Button).pressed.emit()
	return true
