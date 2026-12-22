class_name ThreatCall
extends Control
## A droid admiral calls you before the shooting starts (Casper, v0.98), on an
## open channel. One of yours says who is on the air, the droid stands there as
## a blue hologram and threatens the whole fleet, you answer or cut it off, and
## one of yours has the last word. The war waits meanwhile. Once for each
## battle; the words are in Threats, what an answer does to the battle in Parley.
## Keys: Up/Down (or W/S) pick, Enter/Space goes on, 1-3 answer, Esc skips it.

const WAIT := 0.9            # after the battle's opening has faded
const TALL := 540.0          # the hologram, on the 720 high screen
const WIDE := 545.0
const BOX := 560.0

const HOLO := """
shader_type canvas_item;
uniform vec3 tint = vec3(0.34, 0.7, 1.0);
uniform float show = 1.0;      // 0 = not there, 1 = all of it
uniform float torn = 0.0;      // how badly the picture tears
float noise(float x) { return fract(sin(x * 91.17) * 43758.5453); }
void fragment() {
	float beat = floor(TIME * 14.0);
	float row = floor(UV.y * 46.0);
	float tear = step(1.0 - torn * 0.55 - 0.006, noise(row + beat * 7.0)) * (noise(row * 3.1 + beat) - 0.5) * (0.05 + torn * 0.3);
	vec2 uv = vec2(UV.x + tear, UV.y);
	vec4 c = texture(TEXTURE, uv);
	float r = texture(TEXTURE, uv + vec2(0.004, 0.0)).a;
	float l = texture(TEXTURE, uv - vec2(0.004, 0.0)).a;
	float edge = clamp(abs(r - l) * 1.2, 0.0, 1.0);
	float lum = dot(c.rgb, vec3(0.35, 0.45, 0.2));
	float eyes = smoothstep(0.55, 0.9, max(c.r, c.g)) * smoothstep(0.25, 0.5, max(c.r, c.g) - c.b);
	float scan = 0.72 + 0.28 * sin((UV.y * 330.0 - TIME * 5.0));
	float roll = smoothstep(0.06, 0.0, abs(fract(UV.y - TIME * 0.22) - 0.5)) * 0.35;
	float flick = 0.94 + 0.06 * sin(TIME * 39.0) * sin(TIME * 7.7);
	vec3 col = tint * (0.16 + pow(lum, 0.75) * 1.55 + roll) + vec3(0.62, 0.86, 1.0) * edge * 0.8;
	col = mix(col, vec3(0.93, 0.99, 1.0), eyes);
	// It builds up from the disc, and it is thin at its feet.
	float up = smoothstep(1.0 - show * 1.1, 1.0 - show * 1.1 + 0.08, UV.y);
	float a = c.a * (0.62 + 0.3 * lum + edge * 0.3 + eyes) * scan * flick * up * smoothstep(1.0, 0.72, UV.y);
	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}
"""

var key := ""
var map: Node = null         # the battle map (SpaceView): its panels step aside for the call
var _stage := ""             # "heard", "threat", "back" (it answers you), "after"
var _id := ""                # the admiral
var _t := 0.0                # seconds into this stage
var _show := 0.0             # how much of the hologram is there
var _torn := 0.0
var _line: Speech            # what is being said
var _cut := false
var _kind := ""              # what your answer does (Parley)
var _opts: Array = []
var _pick := 0

var _dim: ColorRect
var _crew: HoloSpeaker
var _fig: Control            # the disc and the beam; the droid stands in it
var _bust: VnBust
var _mat: ShaderMaterial
var _box: PanelContainer
var _head: Label
var _name: Label
var _text: Label
var _list: VBoxContainer
var _keys: Label


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0, 0.01, 0.03, 0.5)
	UITheme.fill(_dim)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_fig = Control.new()
	_fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fig.draw.connect(_draw_beam)
	add_child(_fig)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UITheme.frame(UITheme.PANEL, UITheme.ACCENT, 18))
	add_child(_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_box.add_child(col)
	_head = UITheme.label("", 15, UITheme.ACCENT)
	col.add_child(_head)
	_name = UITheme.title("", 26)
	col.add_child(_name)
	_text = UITheme.label("", 19, UITheme.TEXT, true)
	_text.custom_minimum_size = Vector2(BOX - 40.0, 112.0)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(_text)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	col.add_child(_list)
	_keys = UITheme.label("", 13, Color(UITheme.MUTED, 0.85))
	col.add_child(_keys)
	_crew = HoloSpeaker.new(460.0)
	add_child(_crew)
	visibility_changed.connect(func():
		if not visible:
			_over())


## Has this battle a threat you haven't heard?
static func waits(k: String) -> bool:
	var b: Dictionary = Game.battles.get(k, {})
	if b.is_empty() or b.get("tutorial", false) or b.get("threat_heard", false) or b.get("over", "") != "" or b.has("routed"):
		return false
	return Threats.has(String(b.get("admiral", ""))) and _aboard(b)


static func _aboard(b: Dictionary) -> bool:
	return b.units.any(func(u): return u.has("admiral") and u.hull > 0.0 and not u.get("gone", false) and not u.get("crippled", false))


## False when there is nobody on the air.
func open(k: String) -> bool:
	if not waits(k):
		return false
	key = k
	var b: Dictionary = Game.battles[k]
	b.threat_heard = true
	_id = String(b.admiral)
	_cut = false
	_show = 0.0
	_torn = 0.0
	_box.hide()
	_fig.hide()
	_crew.hide()
	_stage = "wait"
	_t = 0.0
	_dim.color.a = 0.0
	show()
	move_to_front()
	return true


func close() -> void:
	hide()


func _over() -> void:
	_stage = ""
	if map != null and map.is_open():
		map._ui.visible = true
	if _line != null:
		_line.stop()
	_line = null
	if _bust != null:
		_bust.queue_free()
		_bust = null


func _place() -> String:
	return String(Game.battles.get(key, {}).get("label", "")).replace("Test · ", "")


# ---------------------------------------------------------------- its parts

## One of yours on the comm: "They've sent it on an open channel."
func _crew_says(said: Array) -> void:
	_crew.show_face(String(said[0]))
	_crew.who.text = Cast.name_of(said[0]) if said[0] != "" else String(Transmissions.COMMS.name)
	_line = Speech.type_out(_crew.text, String(said[0]) if said[0] != "" else "comms", String(said[1]), {"radio": true})
	_crew.show()
	Sfx.play("radio_b", -10.0)


func _heard() -> void:
	_go("heard")
	var by := {}
	for h in Threats.HEARD:
		by[h[0]] = h[1]
	_crew_says(Threats.said_by(by, by.keys()))


func _threat() -> void:
	_go("threat")
	var b: Dictionary = Game.battles.get(key, {})
	var adm := Admirals.by_id(_id)
	_crew.hide()
	_bust = VnBust.make(VnBust.DROID, 0.36)
	if _bust != null:
		_mat = CineKit.shader_mat(HOLO)
		_bust.material = _mat
		_fig.add_child(_bust)
	_fig.show()
	_head.add_theme_color_override("font_color", UITheme.ACCENT)
	_head.text = "◉ Open channel  ·  no code  ·  every ship over %s can hear this" % _place()
	_name.text = String(adm.name)
	_opts = []
	_build([], "Enter  go on   ·   Esc  skip")
	_box.show()
	var mine: int = Game.space.alive(b, Game.REPUBLIC).filter(func(u): return not Game.space.is_squadron(u) and not Game.space.is_station(u.kind)).size()
	_droid_says(Threats.threat(_id, _place(), maxi(1, mine), Game.admiral_grudge.get(_id, {})))
	Sfx.play("radio_b", -6.0)
	_torn = 1.0


func _droid_says(line: String) -> void:
	_line = Speech.type_out(_text, "droid", line, {"radio": true, "cps": 34.0})
	if _bust != null and _bust.droid != null:
		_bust.droid.say(line)


func _ask() -> void:
	_opts = []
	var hints := []
	for s in Threats.LINES[_id].say:
		_opts.append(String(s[0]))
		hints.append(String(Parley.KINDS[s[2]].hint))
	_opts.append("Cut the channel.")
	hints.append(String(Parley.KINDS.steady.hint))
	_build(_opts, "↑ ↓  choose   ·   Enter  answer, on the open channel   ·   Esc  skip", hints)


func _choose(i: int) -> void:
	if _stage == "threat":
		if _line != null and _line.typing():
			_line.finish()
		elif i >= 0 and i < _opts.size():
			Sfx.play("ui_click")
			_reply(i)
	elif _stage in ["wait", "heard", "back", "after"]:
		_skip()


func _reply(i: int) -> void:
	_go("back")
	var said: Array = Threats.LINES[_id].say
	_cut = i >= said.size()
	_kind = "steady" if _cut else String(said[i][2])
	Game.space.answer(Game.battles.get(key, {}), _kind)
	_opts = []
	_build([], "Enter  go on")
	_head.add_theme_color_override("font_color", UITheme.LINE)
	_head.text = "You:  %s" % (String(said[i][0]) if not _cut else "you reach for the switch")
	_droid_says(Threats.LINES[_id].cut if _cut else String(said[i][1]))


func _after() -> void:
	_go("after")
	_box.hide()
	_torn = 1.0
	var lines: Dictionary = Threats.AFTER[_kind]
	_crew_says(Threats.said_by(lines, lines.keys()))


func _go(stage: String) -> void:
	_stage = stage
	_t = 0.0
	if _line != null:
		_line.stop()


## On to the next thing: the whole line first, then what comes after it.
func _skip() -> void:
	if _line != null and _line.typing():
		_line.finish()
		return
	match _stage:
		"heard":
			_threat()
		"back":
			_after()
		"after":
			close()


## hints: what each answer may do, small, under it.
func _build(opts: Array, keys: String, hints := []) -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for i in opts.size():
		var b := UITheme.button("%d   %s" % [i + 1, opts[i]], _choose.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		if i < hints.size():
			b.text = ""
			b.custom_minimum_size.y = 58
			var said := UITheme.label("%d   %s" % [i + 1, opts[i]], 17, UITheme.TEXT)
			said.position = Vector2(14, 6)
			var h := UITheme.label(hints[i], 14, UITheme.LINE)
			h.position = Vector2(38, 31)
			for l in [said, h]:
				l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(l)
		b.mouse_entered.connect(func():
			_pick = i
			_mark())
		_list.add_child(b)
	_pick = 0
	_keys.text = keys
	_mark()


func _mark() -> void:
	for i in _list.get_child_count():
		var box: StyleBox = UITheme.hot_box() if i == _pick else UITheme.btn_box()
		for st in ["normal", "hover", "pressed"]:
			(_list.get_child(i) as Button).add_theme_stylebox_override(st, box)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if not visible or _stage == "":
		return
	if not Game.battles.has(key):
		close()
		return
	if map != null:
		map._ui.visible = false
	_t += delta
	if _line != null:
		_line.tick(delta)
	var on := _stage in ["threat", "back"]
	_dim.color.a = move_toward(_dim.color.a, 0.5 if on else 0.18, delta * 0.8)
	_show = move_toward(_show, 1.0 if on else 0.0, delta * (1.6 if on else 3.2))
	_torn = move_toward(_torn, 1.0 if _cut and _stage == "back" else 0.0, delta * (4.0 if _cut else 1.3))
	_lay_out()
	var typing := _line != null and _line.typing()
	match _stage:
		"wait":
			if _t > WAIT:
				_heard()
		"heard":
			if not typing and _t > (_line.total if _line != null else 0.0) + 1.4:
				_threat()
		"threat":
			if not typing and _opts.is_empty() and _t > 0.5:
				_ask()
		"back":
			# You hung up: it is gone in the middle of a word.
			if not typing and _t > (_line.total if _line != null else 0.0) + (0.12 if _cut else 1.9):
				_after()
		"after":
			if _show <= 0.0 and _bust != null:
				_bust.queue_free()
				_bust = null
				_fig.hide()
			if not typing and _t > (_line.total if _line != null else 0.0) + 2.2:
				close()


## The hologram left of the middle, its words beside it, your crew's bottom left.
func _lay_out() -> void:
	var left := maxf(20.0, size.x * 0.5 - 590.0)
	_fig.position = Vector2(left, size.y - TALL - 74.0)
	_fig.size = Vector2(WIDE, TALL)
	if _bust != null:
		_bust.position = Vector2.ZERO
		_bust.size = _fig.size
		_mat.set_shader_parameter("show", _show)
		_mat.set_shader_parameter("torn", _torn)
	_fig.modulate.a = 1.0
	_fig.queue_redraw()
	_box.size = Vector2(BOX, 0)
	_box.position = Vector2(left + WIDE + 24.0, size.y * 0.5 - 172.0)
	_crew.stand_at(Vector2(16.0, size.y - 20.0))


## The projector: a disc of light and the beam that carries it.
func _draw_beam() -> void:
	var at := Vector2(WIDE * 0.5, TALL + 6.0)
	var k := _show * (0.9 + 0.1 * sin(_t * 31.0))
	if k <= 0.01:
		return
	var wide := WIDE * 0.42
	var top := TALL * 0.12
	var low := Color(UITheme.BLUE, 0.2 * k)
	var none := Color(UITheme.BLUE, 0.0)
	_fig.draw_polygon(PackedVector2Array([at + Vector2(-wide * 0.62, 0), Vector2(at.x - wide, top), Vector2(at.x + wide, top), at + Vector2(wide * 0.62, 0)]),
		PackedColorArray([low, none, none, low]))
	GlassPane.draw_disc(_fig, at, wide * 0.72 * _show)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_choose(-1)
		accept_event()


## (Before the battle map under it hears the key.)
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_UP, KEY_W:
			if not _opts.is_empty():
				_pick = (_pick - 1 + _opts.size()) % _opts.size()
				_mark()
		KEY_DOWN, KEY_S:
			if not _opts.is_empty():
				_pick = (_pick + 1) % _opts.size()
				_mark()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_choose(_pick)
		KEY_1, KEY_2, KEY_3:
			if event.keycode - KEY_1 < _opts.size():
				_choose(event.keycode - KEY_1)
		KEY_ESCAPE:
			Sfx.play("ui_click")
			close()
	get_viewport().set_input_as_handled()
