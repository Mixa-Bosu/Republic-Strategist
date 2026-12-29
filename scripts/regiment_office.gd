class_name RegimentOffice
extends Control
## The regiment channels: Chime calls the commanders of five regiments for you,
## to see if they have any work. The terminal behind him opens it. On the left
## the five channels, in the middle the commander you called, as a hologram, and
## what he says; on the right how he feels about you, and the work he has.
##
## The rules (relations, jobs, men lent out) are in contacts.gd, the words in
## contact_lines.gd; this is only the screen.

signal closed
signal focus_requested(pid: String)   ## "Show world": the holotable, at his job's world
signal land_requested(army_id: int)   ## "Land": a ship of yours is there, down you go

const LEFT := 340.0
const RIGHT := 316.0
const TOP := 58.0
const DIAL := 1.15                    ## seconds Chime needs to get him on

var reg := "38"                       ## the channel picked

var _stage: Caller
var _name: Label
var _unit: Label
var _none: Label
var _left: GlassPane
var _list: VBoxContainer
var _rel: GlassPane
var _rel_col: VBoxContainer
var _work: GlassPane
var _work_col: VBoxContainer
var _box: PanelContainer
var _face: Control
var _who: Label
var _line: RichTextLabel
var _said: Speech
var _said_by := ""
var _next := []                       ## lines still to come: [[who, text]]
var _hold := 0.0                      ## a breath between two lines
var _dial := 0.0
var _talk: Button
var _pick := {}                       ## the men picked to lend: uid -> trooper
var _picking := false
var _called := {}                     ## who you have had on since you sat down


## The man on the other end: light in the air over the projector.
class Caller extends Control:
	const HOLO := "
shader_type canvas_item;
render_mode blend_add;
uniform float jolt = 0.0;             // 1 = nothing but static
uniform float paint = 0.46;           // how much of his own colours is in the blue
uniform float whole = 0.0;            // 1 = his boots are in the picture
void fragment() {
	float t = floor(TIME * 13.0);
	float row = floor(UV.y * 60.0);
	float slip = (fract(sin(row * 12.9898 + t * 4.1) * 43758.5453) - 0.5) * 0.10 * jolt;
	vec3 c = texture(TEXTURE, UV + vec2(slip, 0.0)).rgb;
	float light = dot(c, vec3(0.3, 0.5, 0.2));
	float lines = 0.87 + 0.13 * sin(UV.y * 780.0 - TIME * 5.0);
	vec3 blue = mix(vec3(0.02, 0.15, 0.32), vec3(0.74, 0.95, 1.0), smoothstep(0.03, 0.72, light)) * smoothstep(0.004, 0.05, light);
	// his legs run out into the projector's own light
	float foot = mix(smoothstep(1.0, 0.80, UV.y), 1.0, whole);
	float snow = fract(sin(dot(floor(UV * vec2(150.0, 170.0)) + t, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 hiss = vec3(0.25, 0.6, 0.85) * step(0.86, snow) * jolt * 0.5 * smoothstep(0.42, 0.1, abs(UV.x - 0.5)) * smoothstep(0.0, 0.2, UV.y);
	COLOR = vec4((mix(blue, c * 1.35, paint) * lines * (1.0 - 0.75 * jolt) + hiss) * foot, 1.0);
}
"
	const FOV := 24.0
	const LOW := 0.42                 ## metres up his legs where the picture starts
	const HIGH := 2.02

	const WHOLE := Vector2(-0.16, 1.96)      ## the same for all of him, standing on the disc

	var whole := false                ## set before he's put in: all of him, in his own paint
	var jolt := 1.0                   ## runs down to `calm`
	var calm := 0.0
	var _vp: SubViewport
	var _view: TextureRect
	var _mat: ShaderMaterial
	var _rig: TrooperRig
	var _look := ""
	var _next := ""                   ## the man still to come through
	var _way := []
	var _flow: PoseFlow               ## how he stands and moves
	var _cam: Camera3D
	var talking := false              ## his line is coming in

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view = TextureRect.new()
		_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		UITheme.fill(_view)
		_mat = ShaderMaterial.new()
		_mat.shader = Shader.new()
		_mat.shader.code = HOLO
		_view.material = _mat
		add_child(_view)
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.msaa_3d = Viewport.MSAA_2X
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_vp)
		_view.texture = _vp.get_texture()
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color.BLACK
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.5, 0.6, 0.75)
		e.ambient_light_energy = 0.55
		env.environment = e
		_vp.add_child(env)
		for l in [[Vector3(-32, 28, 0), Color.WHITE, 1.15], [Vector3(-25, 200, 0), Color(0.5, 0.75, 1.0), 0.9]]:
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = l[0]
			sun.light_color = l[1]
			sun.light_energy = l[2]
			_vp.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = FOV
		_vp.add_child(cam)
		_cam = cam
		var from := WHOLE if whole else Vector2(LOW, HIGH)
		var mid := (from.x + from.y) * 0.5
		cam.look_at_from_position(Vector3(0, mid + 0.06, (from.y - from.x) * 0.5 / tan(deg_to_rad(FOV * 0.5))), Vector3(0, mid, 0), Vector3.UP)
		if whole:
			_mat.set_shader_parameter("whole", 1.0)
			_mat.set_shader_parameter("paint", 0.8)
		get_window().size_changed.connect(_measure, CONNECT_DEFERRED)
		resized.connect(_measure)
		_measure()

	func _measure() -> void:
		var k := clampf(get_window().size.y / 720.0, 1.0, 2.0) if is_inside_tree() else 1.0
		_vp.size = Vector2i((size * k).max(Vector2(64, 64)))

	func wake(on: bool) -> void:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if not on:
			show_man("")

	## look "" = nobody there. way = how he stands (ContactLines.STANCE).
	func show_man(look: String, way := []) -> void:
		if look == _look and look != "":
			return
		_look = look
		_next = look
		_way = way
		if _rig != null:
			_rig.queue_free()
			_rig = null
			_flow = null
		jolt = 1.0

	func busy() -> bool:
		return _look != ""

	## He nods, shakes his head, opens his hands: one of the crew's gestures.
	func gesture(clip: String) -> void:
		if _flow != null:
			_flow.gesture(clip)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		if _next != "" and calm < 0.5:
			_rig = TrooperRig.create(1.8, Color.WHITE, _next, false)
			_rig.anim_set = "hub"
			_rig.rotation_degrees.y = 9
			_vp.add_child(_rig)
			_flow = PoseFlow.new()
			_flow.stand(_rig, _way)
			_flow.watch = _cam.global_position
			_next = ""
		if _flow != null:
			_flow.talking = talking
		jolt = move_toward(jolt, calm, delta * 1.9)
		_mat.set_shader_parameter("jolt", jolt)
		queue_redraw()

	func _draw() -> void:
		var at := Vector2(size.x * 0.5, size.y - 26.0)
		GlassPane.draw_disc(self, at, minf(size.x * 0.36, 180.0))


## One channel: his head, whose regiment it is, and how he feels about you.
class Channel extends Button:
	var reg := ""

	func _init(r: String, on: bool) -> void:
		reg = r
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size.y = 76
		UITheme.call_to(self, on)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 11)
		UITheme.fill(row)
		row.offset_left = 8
		row.offset_right = -12
		add_child(row)
		var open := Contacts.open(reg)
		if open:
			var pic := HoloHeads.bust({"cast": Contacts.who(reg)}, 54, HoloHeads.DOWN if Contacts.silent(reg) else HoloHeads.BLUE)
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(pic)
		else:
			var hold := CenterContainer.new()
			hold.custom_minimum_size.x = 54
			hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hold.add_child(UITheme.line_icon("lock", 26, Color(UITheme.MUTED, 0.6)))
			row.add_child(hold)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(col)
		# (The regiment's full name has the whole line.)
		col.add_child(UITheme.title(Contacts.unit(reg), 17, UITheme.AMBER_TEXT if on else (UITheme.TEXT if open else UITheme.MUTED)))
		var under := HBoxContainer.new()
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(under)
		var man := UITheme.label(Contacts.surname(reg) if open else Contacts.SHUT, 14, UITheme.MUTED)
		man.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		under.add_child(man)
		if open and Contacts.has_work(reg):
			under.add_child(UITheme.line_icon("mark", 18, UITheme.GOLD))
		if open:
			var bar := Ladder.new(reg, true)
			bar.custom_minimum_size.y = 12
			col.add_child(bar)


## How far you've come with him: a line with a mark for every step.
class Ladder extends Control:
	var reg := ""
	var small := false

	func _init(r: String, little := false) -> void:
		reg = r
		small = little
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = 12.0 if little else 30.0

	func _draw() -> void:
		var last := Contacts.STEPS.size() - 1
		var r := 3.5 if small else 7.0
		var y := size.y * 0.5
		var from := Vector2(r + 1.0, y)
		var wide := size.x - r * 2.0 - 2.0
		var at := Contacts.along(reg)                 # 0 = New, 1 = Brothers
		var bad := Contacts.rel(reg) < 0
		var tone: Color = UITheme.ACCENT if bad else UITheme.LINE
		draw_line(from, from + Vector2(wide, 0), Color(UITheme.BLUE, 0.35), 2.0 if small else 3.0, true)
		if at > 0.0:
			draw_line(from, from + Vector2(wide * at, 0), tone, 2.0 if small else 3.0, true)
		for i in last + 1:
			var c := from + Vector2(wide * i / last, 0)
			var got: bool = Contacts.step(reg) >= i
			draw_circle(c, r + 1.5, UITheme.BG, true, -1.0, true)
			if got:
				draw_circle(c, r, tone, true, -1.0, true)
			draw_circle(c, r, tone if got else Color(UITheme.BLUE, 0.6), false, 1.5, true)


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(dim)
	add_child(dim)

	_stage = Caller.new()
	_stage.anchor_right = 1
	_stage.anchor_bottom = 1
	_stage.offset_left = 34 + LEFT + 6
	_stage.offset_right = -34 - RIGHT - 6
	_stage.offset_top = 84
	_stage.offset_bottom = -222
	add_child(_stage)
	_none = UITheme.label("", 18, UITheme.MUTED)
	_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_none.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UITheme.fill(_none)
	_stage.add_child(_none)

	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", -4)
	head.anchor_right = 1
	head.offset_left = _stage.offset_left
	head.offset_right = _stage.offset_right
	head.offset_top = 22
	add_child(head)
	_name = UITheme.title("", 32)
	_unit = UITheme.label("", 18, UITheme.MUTED)
	for l in [_name, _unit]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_child(l)

	# ---- what's being said
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UITheme.speech_box(14))
	_box.anchor_right = 1
	_box.anchor_top = 1
	_box.anchor_bottom = 1
	_box.offset_left = 34 + LEFT + 26
	_box.offset_right = -34 - RIGHT - 26
	_box.offset_top = -226
	_box.offset_bottom = -76
	_box.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_box.add_child(row)
	_face = HoloHeads.bust({"cast": Holonet.WHO}, 76)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	_who = UITheme.title("", 17, UITheme.MUTED)
	words.add_child(_who)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.scroll_active = false
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.add_theme_font_size_override("normal_font_size", 19)
	words.add_child(_line)

	_left = GlassPane.new(0.05)
	_left.offset_left = 34
	_left.offset_right = 34 + LEFT
	_left.offset_top = TOP
	add_child(_left)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	_left.add_child(_list)

	_rel = GlassPane.new(-0.04, false)
	_work = GlassPane.new(-0.04)
	for p in [_rel, _work]:
		p.anchor_left = 1
		p.anchor_right = 1
		p.offset_left = -34 - RIGHT
		p.offset_right = -34
		add_child(p)
	_rel.offset_top = TOP
	_rel_col = VBoxContainer.new()
	_rel_col.add_theme_constant_override("separation", 5)
	_rel.add_child(_rel_col)
	_work_col = VBoxContainer.new()
	_work_col.add_theme_constant_override("separation", 7)
	_work.add_child(_work_col)
	_rel.resized.connect(_fit)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_top = -62
	foot.offset_bottom = -20
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	foot.add_child(UITheme.key_button("Esc", "Done", close))
	_talk = UITheme.icon_button("comm", "Talk", _chat)
	_talk.custom_minimum_size.y = 44
	foot.add_child(_talk)
	for c in [foot, _list, _work_col, _rel_col]:
		Sfx.wire_buttons(c)
	Game.changed.connect(func():
		if visible:
			refresh())


# ================================================================ open / close

func open(which := "") -> void:
	if not visible:
		_dial = 0.0
	show()
	move_to_front()
	_stage.wake(true)
	if which == "":
		which = Contacts.first()
	call_up(which)


func close() -> void:
	if not visible:
		return
	hide()
	_called.clear()
	closed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _stage != null and not visible:
		_stage.wake(false)
		_next.clear()
		if _said != null:
			_said.stop()


## A click beside the panes, or on what is being said: get on with it.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hurry()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			if _picking:
				_stop_picking()
			else:
				close()
		KEY_E:
			close()
		KEY_SPACE, KEY_ENTER:
			_hurry()
		KEY_UP, KEY_W, KEY_DOWN, KEY_S:
			var by := -1 if event.keycode in [KEY_UP, KEY_W] else 1
			call_up(Contacts.ORDER[posmod(Contacts.ORDER.find(reg) + by, Contacts.ORDER.size())])
		_:
			return
	get_viewport().set_input_as_handled()


## Chime calls him; a moment later he stands on the projector and greets you.
func call_up(which: String) -> void:
	reg = which
	_picking = false
	_pick.clear()
	_next.clear()
	_dial = 0.0
	refresh()
	if not Contacts.open(reg):
		_stage.show_man("")
		_stage.calm = 0.12
		_say(Holonet.WHO, ContactLines.no_contact(reg))
		return
	_stage.calm = 1.0
	_dial = DIAL
	if Contacts.silent(reg):
		# The line is open, and it isn't him who answers.
		_stage.show_man("")
		_say(Holonet.WHO, ContactLines.dialling(reg, true))
		return
	_stage.show_man(Cast.look_of(Contacts.who(reg)), ContactLines.stance(reg))
	_say(Holonet.WHO, ContactLines.dialling(reg, _called.has(reg)))


## He's on. What he says first, and then what he wants.
func _answered() -> void:
	Sfx.play("call_in", 2.0)
	_hold = 0.3
	if Contacts.silent(reg):
		_stage.calm = 0.3
		for line in ContactLines.silent(reg):
			_next.append([Holonet.WHO, line])
		Contacts.seen(reg)
		return
	_stage.calm = 0.0
	var him := Contacts.who(reg)
	var again: bool = _called.has(reg)
	_called[reg] = true
	if not again:
		_next.append([him, ContactLines.greeting(reg)])
	if Contacts.has_work(reg):
		_next.append([him, ContactLines.offer(reg)])
	elif Contacts.offer(reg).is_empty() and Contacts.lent_to(reg).is_empty():
		_next.append([him, ContactLines.idle(reg)])
	Contacts.seen(reg)


func _chat() -> void:
	if not Contacts.open(reg) or _dial > 0.0:
		return
	_next.clear()
	if Contacts.silent(reg):
		_say(Holonet.WHO, ContactLines.silent(reg)[0])
	else:
		_say(Contacts.who(reg), ContactLines.chat(reg))


func _say(who: String, text: String) -> void:
	var him := who != Holonet.WHO
	if not him and Contacts.silent(reg) and _stage.busy():
		_stage.show_man("")      # (that was the last he had to say to you)
		refresh()
	_face.visible = not him
	_who.text = Cast.short_of(who)
	_said_by = who
	_said = Speech.type_out(_line, who, text, {"radio": him, "max": 9.0})
	if him:
		_stage.gesture(GesturePick.for_line(text))


func _hurry() -> void:
	if _said != null and _said.typing():
		_said.finish()
	elif not _next.is_empty():
		_hold = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	if _dial > 0.0:
		_dial -= delta
		if _dial <= 0.0:
			_answered()
	var on: bool = _said != null and _said.tick(delta)
	_stage.talking = on and _said_by == Contacts.who(reg)
	if on:
		return
	if not _next.is_empty():
		_hold -= delta
		if _hold <= 0.0:
			var n: Array = _next.pop_front()
			_hold = 0.8
			_say(n[0], n[1])


# ================================================================ the panes

func refresh() -> void:
	var open := Contacts.open(reg)
	_name.text = String(Cast.info(Contacts.who(reg)).name) if open else "No contact"
	_unit.text = Contacts.unit(reg)
	_none.text = Contacts.SHUT if not open else ("No answer" if Contacts.silent(reg) and not _stage.busy() else "")
	_talk.disabled = not open
	if _picking and String(Contacts.offer(reg).get("kind", "")) != "borrow":
		_picking = false
	_clear(_list)
	_list.add_child(UITheme.title("Regiments", 22))
	for r in Contacts.ORDER:
		var b := Channel.new(r, r == reg)
		b.name = "Reg" + r
		b.pressed.connect(func(): call_up(r))
		_list.add_child(b)
	_rel.visible = open and not _picking
	_work.visible = open
	if open and _picking:
		_fill_pick()
	elif open:
		_fill_rel()
		_fill_work()
	_left.size.y = 0
	_fit()


func _fit() -> void:
	_rel.size.y = 0
	_work.offset_top = TOP + (_rel.size.y + 12.0 if _rel.visible else 0.0)
	_work.size.y = 0


static func _clear(c: Node) -> void:
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()


func _fill_rel() -> void:
	_clear(_rel_col)
	var top := HBoxContainer.new()
	_rel_col.add_child(top)
	var h := UITheme.title("Relations", 22)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(h)
	top.add_child(UITheme.title(Contacts.word(reg), 20, UITheme.ACCENT if Contacts.rel(reg) < 0 else UITheme.LINE))
	_rel_col.add_child(Ladder.new(reg))
	for i in range(1, Contacts.STEPS.size()):
		var got: bool = Contacts.step(reg) >= i
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 7)
		line.add_child(UITheme.line_icon("done" if got else "todo", 17, UITheme.LINE if got else Color(UITheme.MUTED, 0.7)))
		var a := UITheme.label(String(Contacts.STEPS[i][1]) + ":", 16, UITheme.TEXT if got else UITheme.MUTED)
		a.custom_minimum_size.x = 66
		line.add_child(a)
		line.add_child(UITheme.label(Contacts.gives(reg, i), 16, UITheme.TEXT if got else UITheme.MUTED))
		_rel_col.add_child(line)
	if Contacts.step(reg) >= Contacts.ALLIED and not Contacts.silent(reg):
		var on := Contacts.aid() == reg
		var b := UITheme.icon_button("tank" if reg == "38" else "person", "Support: " + Contacts.aid_text(reg), _act.bind("aid"))
		b.name = "aid"
		b.custom_minimum_size.y = 38
		b.disabled = not Contacts.aid_ready(reg)
		UITheme.call_to(b, on)
		_rel_col.add_child(b)


func _fill_work() -> void:
	_clear(_work_col)
	var o := Contacts.offer(reg)
	if o.is_empty():
		_work_col.add_child(UITheme.title("Work", 22))
		_work_col.add_child(UITheme.label(Contacts.idle_line(reg), 16, UITheme.MUTED, true))
		return
	var card := Contacts.card(reg)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 9)
	_work_col.add_child(top)
	top.add_child(UITheme.line_icon(String(card.icon), 26, UITheme.LINE))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", -4)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	t.add_child(UITheme.title(String(card.title), 22))
	t.add_child(UITheme.label(String(card.type), 15, UITheme.MUTED))
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", -2)
	_work_col.add_child(facts)
	for f in card.facts:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UITheme.label(String(f[0]) + ":", 16, UITheme.MUTED))
		line.add_child(UITheme.label(String(f[1]), 16, f[2] if f.size() > 2 else UITheme.TEXT))
		facts.add_child(line)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_work_col.add_child(bar)
	for a in card.acts:
		var b := UITheme.icon_button(String(a.icon), String(a.text), _act.bind(String(a.id)))
		b.name = String(a.id)
		b.custom_minimum_size.y = 42
		b.disabled = a.get("off", false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.call_to(b, a.get("hot", false) and not b.disabled)
		bar.add_child(b)


func _act(id: String) -> void:
	match id:
		"pick":
			_picking = true
			_pick.clear()
			var j := Contacts.job(reg)
			for e in Contacts.lendable(j).slice(0, int(j.men)):
				_pick[int(e.t.uid)] = e
			refresh()
		"back":
			_stop_picking()
		"land":
			var a := Contacts.ship_there(reg)
			if not a.is_empty():
				land_requested.emit(int(a.id))
		"world":
			focus_requested.emit(String(Contacts.offer(reg).get("pid", "")))
		"send":
			_hear(func():
				Contacts.lend(reg, _pick.values())
				_picking = false
				_pick.clear())
		"aid":
			_hear(func(): Contacts.act(reg, id), true)
		_:
			_hear(func(): Contacts.act(reg, id))


## What you just told him: he answers here, not on the radio. more = he still
## gets round to whatever he was going to say.
func _hear(what: Callable, more := false) -> void:
	var quiet := Contacts.silent(reg)
	Contacts.hear = []
	what.call()
	var said: Array = Contacts.hear
	Contacts.hear = null
	if Contacts.silent(reg) and not quiet:
		said.append([Holonet.WHO, ContactLines.hung_up()])
	refresh()
	if said.is_empty():
		return
	if more and _dial > 0.0:
		_answered()                 # (he had only just picked up)
		_next.append_array(said)
	else:
		_next = said + (_next if more else [])
	_dial = 0.0
	if not Contacts.silent(reg) or _stage.busy():
		_stage.calm = 0.0
	_hold = 0.0


func _stop_picking() -> void:
	_picking = false
	_pick.clear()
	refresh()


# ================================================================ men to borrow

## The list to pick from takes the whole right side. The best for the job are
## picked for you; one more click than he needs drops the first you picked.
func _fill_pick() -> void:
	_clear(_work_col)
	var j := Contacts.job(reg)
	var need := int(j.men)
	var top := HBoxContainer.new()
	_work_col.add_child(top)
	var h := UITheme.title(String(j.title), 22)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(h)
	top.add_child(UITheme.title("%d of %d" % [_pick.size(), need], 20, UITheme.LINE if _pick.size() == need else UITheme.AMBER_TEXT))
	_work_col.add_child(UITheme.label("Away: %s. Experience: +%d each." % [Contacts.turns(int(j.turns)), ContactJobs.lesson(j)], 15, UITheme.MUTED))
	var scroll := ScrollContainer.new()
	scroll.name = "Men"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = clampf(size.y - 270.0, 200.0, 560.0)
	_work_col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	UITheme.scroll_into(scroll, list)
	var all := Contacts.lendable(j)
	for e in all:
		list.add_child(_man(j, e))
	if all.is_empty():
		list.add_child(UITheme.label("Men free: 0", 16, UITheme.MUTED))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_work_col.add_child(bar)
	for a in [["send", "check", "Send men"], ["back", "left", "Back"]]:
		var b := UITheme.icon_button(a[1], a[2], _act.bind(a[0]))
		b.name = a[0]
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if a[0] == "send":
			b.disabled = _pick.size() != need
			UITheme.call_to(b, not b.disabled)
		bar.add_child(b)
	Sfx.wire_buttons(_work_col)


func _man(j: Dictionary, e: Dictionary) -> Button:
	var t: Dictionary = e.t
	var on: bool = _pick.has(int(t.uid))
	var b := Button.new()
	b.name = "Man%d" % int(t.uid)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	UITheme.call_to(b, on)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	UITheme.fill(row)
	row.offset_left = 10
	row.offset_right = -10
	b.add_child(row)
	row.add_child(UITheme.line_icon("done" if on else "todo", 18, UITheme.GOLD if on else UITheme.MUTED))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -5)
	row.add_child(col)
	var who := HBoxContainer.new()
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_theme_constant_override("separation", 5)
	who.add_child(UITheme.title(String(t.name), 17, UITheme.AMBER_TEXT if on else UITheme.TEXT))
	who.add_child(Ranks.badge(String(t.rank), 18))
	col.add_child(who)
	var good := Contacts.good(j, t)
	col.add_child(UITheme.label("%s, %s" % [String(Classes.info(Classes.of(t)).name), String(e.army.name)], 14, UITheme.MUTED))
	row.add_child(UITheme.label("Risk %d%%" % roundi(Contacts.risk(j, t) * 100), 15, UITheme.GREEN if good else UITheme.MUTED))
	b.pressed.connect(func():
		if on:
			_pick.erase(int(t.uid))
		else:
			if _pick.size() >= int(j.men):
				_pick.erase(_pick.keys()[0])
			_pick[int(t.uid)] = e
		var at: int = (_work_col.get_node("Men") as ScrollContainer).scroll_vertical
		refresh()
		(_work_col.get_node("Men") as ScrollContainer).set_deferred("scroll_vertical", at))
	return b
