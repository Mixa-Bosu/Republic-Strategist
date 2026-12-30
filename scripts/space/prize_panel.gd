extends Control
## Prizes: the crippled Separatist ships left adrift after a battle you won, and
## what to do with each one. The ship herself is a hologram, with her fires
## burning, and there are three cards under her:
##   Board her           you fight your way along her deck
##   Send Hunker's team  the same boarding by the dice, with the odds on it
##   Strip her           quick, safe, and whoever is aboard gets away
## On the first ship of a campaign only that one can be picked (Game.must_board).
## Hunker only comments from the corner. What came of it is a BattleReport.
## Keys: Left/Right pick a card, Enter does it, 1 to 3 do it straight away,
## Up/Down go through the detachments, Tab goes to the next ship, Esc closes.

signal board_requested(id: int, army_id: int, squad_name: String)
signal settled(card: Dictionary)          ## the dice or the cutters are done: the report to show

const WIDE := Vector2(584, 290)           ## how wide the first card is, and the others
const PLAN := Vector2(290, 150)           ## the deck's hologram on it
const GUARD := 400                        ## ms before a key counts (you may still be hammering one)
const HOLO := "
shader_type canvas_item;
render_mode blend_add;
uniform float fade = 1.0;      // (its own: the colour below knows nothing of modulate)
// Light on the air: her hull in blue with scanlines, and what burns stays hot.
void fragment() {
	float t = floor(TIME * 11.0);
	float slip = step(0.965, fract(sin(t * 12.9898) * 43758.5453)) * step(0.5, fract(UV.y * 7.0 + t * 0.37)) * 0.012;
	vec3 c = texture(TEXTURE, UV + vec2(slip, 0.0)).rgb;
	float light = dot(c, vec3(0.35, 0.5, 0.15));
	float hot = smoothstep(0.2, 0.45, c.r - c.b) * smoothstep(0.1, 0.3, c.r);
	float lines = 0.78 + 0.22 * sin(UV.y * 560.0 - TIME * 5.0);
	vec3 blue = mix(vec3(0.02, 0.16, 0.34), vec3(0.72, 0.94, 1.0), smoothstep(0.03, 0.75, light)) * smoothstep(0.004, 0.07, light);
	COLOR = vec4(mix(blue * lines, vec3(1.0, 0.5, 0.15) * (0.5 + light), hot) * fade, 1.0);
}
"

var _id := -1                             ## the ship being looked at
var _party := 0                           ## which detachment would go (Game.prize_parties)
var _pick := 0                            ## the card the keys are on
var _cards: Array = []                    ## [{act, off, button}]
var _line: Speech
var _at := 0
var _spoke := ""
var _shape := -1                          ## the ship the hologram shows
var _t := 0.0

var _class: Label
var _name: Label
var _facts: HBoxContainer
var _clock: Label
var _worth: HBoxContainer
var _view: TextureRect
var _vp: SubViewport
var _rig: ShipRig
var _disc: Control
var _arrows: Array[Button] = []
var _count: Label
var _team: HBoxContainer
var _row: HBoxContainer
var _speaker: HoloSpeaker
var _standing: Button
var _chart: DeckChart                     ## her deck plan on the first card ...
var _big: DeckChart                       ## ... and with every room's name, over the hologram
var _open := 0.0                          ## how far the big one has come up (0 to 1)
var _pinned := false                      ## M keeps it up


func _ready() -> void:
	UITheme.fill(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SystemMenu.BLUR
	dim.material = sm
	UITheme.fill(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_disc = Control.new()
	UITheme.fill(_disc)
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.draw.connect(func():
		var c := Vector2(_disc.size.x * 0.5, 306)
		GlassPane.draw_disc(_disc, c, 230.0)
		_disc.draw_colored_polygon([c + Vector2(-150, 0), c + Vector2(150, 0), c + Vector2(290, -165), c + Vector2(-290, -165)], Color(UITheme.BLUE, 0.06)))
	add_child(_disc)
	_view = TextureRect.new()
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.anchor_left = 0.5
	_view.anchor_right = 0.5
	_view.offset_left = -330
	_view.offset_right = 330
	_view.offset_top = 104
	_view.offset_bottom = 332
	var hm := ShaderMaterial.new()                        # (dressed before it goes on, or it never shows)
	hm.shader = Shader.new()
	hm.shader.code = HOLO
	_view.material = hm
	add_child(_view)
	_build_stage()
	_big = DeckChart.new(true)
	_big.anchor_left = 0.5
	_big.anchor_right = 0.5
	_big.offset_left = -480
	_big.offset_right = 480
	_big.offset_top = 134
	_big.offset_bottom = 340
	_big.modulate.a = 0.0
	_big.hide()
	add_child(_big)

	var head := VBoxContainer.new()
	head.anchor_right = 1
	head.offset_top = 26
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", -3)
	add_child(head)
	_class = UITheme.label("", 16, UITheme.MUTED)
	_class.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_class)
	_name = UITheme.title("", 36)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(_name)
	_facts = _strip(24)
	head.add_child(_facts)
	for i in 2:
		var by := -1 if i == 0 else 1
		var b := UITheme.icon_button("left" if i == 0 else "right", "", func(): _next(by), 24)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.anchor_left = 0.5
		b.anchor_right = 0.5
		b.offset_left = -430 if i == 0 else 378
		b.offset_right = b.offset_left + 52
		b.offset_top = 192
		b.offset_bottom = 244
		b.tooltip_text = "Other ships adrift (Tab)"
		add_child(b)
		_arrows.append(b)
	_count = UITheme.label("", 15, UITheme.MUTED)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.anchor_left = 0.5
	_count.anchor_right = 0.5
	_count.offset_left = 354
	_count.offset_right = 454
	_count.offset_top = 248
	add_child(_count)

	var low := VBoxContainer.new()
	low.anchor_right = 1
	low.offset_top = 340
	low.offset_left = 40
	low.offset_right = -40
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_theme_constant_override("separation", 9)
	add_child(low)
	_worth = _strip(18)
	low.add_child(_worth)
	_row = _strip(16)
	low.add_child(_row)

	_speaker = HoloSpeaker.new(520.0)
	add_child(_speaker)
	var foot := HBoxContainer.new()
	foot.anchor_left = 1
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.offset_right = -46
	foot.offset_top = -66
	foot.offset_bottom = -22
	foot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	foot.add_theme_constant_override("separation", 12)
	add_child(foot)
	_team = _strip(10)
	foot.add_child(_team)
	_standing = UITheme.icon_button("check", "", func():
		Game.eco.prize_board = not Game.eco.get("prize_board", false)
		_show_standing())
	_standing.tooltip_text = "Hunker boards ships automatically at %d%% odds or better, also when you're away" % int(Game.PRIZE_AUTO_ODDS * 100.0)
	_standing.custom_minimum_size.y = 44
	foot.add_child(_standing)
	foot.add_child(UITheme.key_button("Esc", "Not yet", close))
	Sfx.wire_buttons(self)


static func _strip(gap: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", gap)
	return h


func _build_stage() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(1320, 456)
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_view.add_child(_vp)
	_view.texture = _vp.get_texture()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK        # (black adds nothing: see HOLO)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.6, 0.8)
	we.environment.ambient_light_energy = 0.5
	_vp.add_child(we)
	for l in [[Vector3(-42, 30, 0), 1.7], [Vector3(-10, 200, 0), 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		_vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.95, 3.6), Vector3(0, -0.02, 0))


# ================================================================ open, close, next

## Opens on the ship with this id, or on the one that drifts off soonest.
## False if nothing is adrift.
func open(id := -1) -> bool:
	var all: Array = Game.derelicts()
	if all.is_empty():
		close()
		return false
	if not visible:
		_at = Time.get_ticks_msec()
	show()                 # (first: her deck is only taken for somebody who's looking)
	_show(id if not Game.derelict_by_id(id).is_empty() else int(all[0].id))
	move_to_front()
	return true


func close() -> void:
	hide()
	if _line != null:
		_line.stop()
		_line = null
	_id = -1
	_spoke = ""
	DeckStage.let_go()


func _next(by: int) -> void:
	var all: Array = Game.derelicts()
	for i in all.size():
		if int(all[i].id) == _id:
			_show(int(all[posmod(i + by, all.size())].id))
			return


func _show(id: int) -> void:
	_id = id
	_party = 0
	_pick = 0
	_pinned = false
	_fill()
	_scan(Game.derelict_by_id(id))


func _fill() -> void:
	var d: Dictionary = Game.derelict_by_id(_id)
	if d.is_empty():
		return
	var all: Array = Game.derelicts()
	for b in _arrows:
		b.visible = all.size() > 1
	_count.visible = all.size() > 1
	_count.text = "%d of %d" % [all.find(d) + 1, all.size()]
	_class.text = String(d.get("class", "Ship"))
	_name.text = String(d.name)
	_clear(_facts)
	_facts.add_child(_chip("planet", "Over %s" % Game.planets[d.pid].name))
	var left := _chip("ff", "")
	_clock = left.get_child(1)
	_facts.add_child(left)
	_facts.add_child(_chip("droid", "Droids aboard: %d" % roundi(Game.prize_crew(d))))
	if _leader(d) != "":
		_facts.add_child(_chip("star", _leader(d), UITheme.GOLD))
	_facts.add_child(_chip("map", "Tactics: %s" % String(DeckPlans.HABITS[DeckPlans.habit(d)].shown)))
	var w: Dictionary = Game.prize_worth(d)
	_clear(_worth)
	_worth.add_child(UITheme.label("Rewards for capture", 16, UITheme.MUTED))
	_worth.add_child(_chip("credit", str(w.credits)))
	_worth.add_child(_chip("crate", str(w.supplies)))
	if int(w.senate) > 0:
		_worth.add_child(_chip("star", "%d Senate support" % int(w.senate)))
	_worth.add_child(_chip("map", "Star maps"))
	_show_ship(d)
	_fill_cards(d)
	_show_standing()
	_speak(d)
	_tick()


static func _leader(d: Dictionary) -> String:
	return String(d.leader.name) if d.has("leader") and not d.get("leader_gone", false) else ""


## Her hologram: dead in space, tipped over and on fire.
func _show_ship(d: Dictionary) -> void:
	if _shape == int(d.id) and _rig != null:
		return
	_shape = int(d.id)
	if _rig != null:
		_rig.queue_free()
	_rig = ShipRig.make(String(d.kind), 2.3, "cis")
	_rig.engines(false, 0.0)
	_vp.add_child(_rig)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.id) * 77 + 5
	_rig.rotation = Vector3(rng.randf_range(-0.12, 0.05), rng.randf_range(0.7, 1.15) * (1 if rng.randf() < 0.5 else -1), rng.randf_range(0.14, 0.26) * (1 if rng.randf() < 0.5 else -1))
	for i in 9:
		_rig.burn(ShipSkin.pick(_rig.kind))


func _speak(d: Dictionary) -> void:
	var who := Debrief.flier()
	var line := "She's dead in space and full of droids, sir. Say the word and I'll put a shuttle in her hangar."
	if d.has("story"):
		line = "There she is, sir. Number four gun's on the port side. Please don't let anybody shoot it."
	elif Game.must_board(d) and int(d.get("tried", 0)) > 0:
		line = "She's not going anywhere, sir, and the medics have patched %s up. Have another go." % ("the lads" if who == "hunker" else "everyone")
	elif Game.must_board(d) and Game.prize_problem(d) == "":
		line = "Pick your team, sir. You call the moves, they clear her deck by deck."
	elif Brig.catch_on(d) and not Brig.working():
		line = "There's an admiral on her, sir, and %s. I'm not having one in my cockpit." % ("nobody guarding our brig" if Brig.built() else "we haven't got a brig")
	elif int(d.get("tried", 0)) > 0:
		line = "Second go at her, sir. They know we're coming this time."
	elif Game.prize_problem(d) != "":
		line = "She's ours for the taking, sir, but I've got nobody to take over there."
	elif _leader(d) != "":
		line = "%s is on her bridge, sir, and will run for a pod the moment we're aboard. So we'll be quick." % _leader(d)
	if who == "minks" and not Game.must_board(d):
		line = "She's dead in space, sir. Your call what we do with her."
	_speaker.visible = who != ""
	if who == "" or line == _spoke:
		return
	_spoke = line
	_speaker.who.text = String(Cast.info(who).name)
	_speaker.show_face(who)
	if _line != null:
		_line.stop()
	_line = Speech.type_out(_speaker.text, who, line, {"radio": true})


func _show_standing() -> void:
	var on: bool = Game.eco.get("prize_board", false)
	_standing.text = "Auto-boarding: on" if on else "Auto-boarding: off"
	_standing.icon = UITheme.line_tex("check" if on else "pause")
	UITheme.tab_style(_standing, on)
	_standing.visible = not Game.must_board(Game.derelict_by_id(_id))


# ================================================================ the three cards

func _fill_cards(d: Dictionary) -> void:
	if _chart != null and _chart.get_parent() != null:
		_chart.get_parent().remove_child(_chart)
	_clear(_row)
	_cards.clear()
	var problem: String = Game.prize_problem(d)
	var parties: Array = Game.prize_parties(String(d.pid))
	_party = posmod(_party, maxi(1, parties.size()))
	var p: Dictionary = parties[_party] if not parties.is_empty() else {}
	var odds: Dictionary = Game.prize_odds(d, p.squad) if not p.is_empty() else {}
	var care := TeamStats.care_line(Game.prize_men(d, p.squad)) if not p.is_empty() else ["", false]
	var crew := roundi(Game.prize_crew(d))
	var name := _leader(d)
	_fill_team(parties)

	var c := _card("board", "door", "Board", "You command the squad", problem)
	if not odds.is_empty():
		c.add_child(_versus(int(odds.men), crew))
		c.add_child(_chip("person", String(p.squad.name), UITheme.MUTED, 15))
		c.add_child(_chip("med", care[0], UITheme.ACCENT if care[1] else UITheme.MUTED, 15))
		var along := Cast.along_line(String(d.get("story", "")))
		if name != "" and along == "":
			c.add_child(_chip("star", "Can be captured: %s" % name, UITheme.MUTED, 15))
		if along != "":
			c.add_child(_chip("plus", along.trim_suffix("."), UITheme.MUTED, 15))

	_add_plan()

	# (The first one is yours to fight.)
	var yours := "Not on your first boarding" if Game.must_board(d) else ""
	c = _card("dice", "fighter", "Send Hunker", "Automatic", yours if yours != "" else problem)
	if not odds.is_empty() and yours == "":
		var take := roundi(float(odds.take) * 100.0)
		var good := UITheme.GREEN if take >= 65 else (UITheme.TEXT if take >= 40 else UITheme.ACCENT)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		c.add_child(h)
		h.add_child(UITheme.title("%d%%" % take, 32, good))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_theme_constant_override("separation", 2)
		h.add_child(v)
		v.add_child(UITheme.label("success chance", 15, UITheme.MUTED))
		var bar := UITheme.bar("green" if take >= 65 else ("blue" if take >= 40 else "red"), 6)
		bar.value = take
		v.add_child(bar)
		if float(odds.catch) > 0.0:
			c.add_child(_chip("star", "%d%%: capture %s" % [roundi(float(odds.take) * float(odds.catch) * 100.0), "commander" if not bool(d.leader.get("droid", false)) else "tactical droid"], UITheme.MUTED, 15))
		c.add_child(_chip("med", "Expected casualties: %d of %d" % [roundi(float(odds.down) * int(odds.men)), int(odds.men)], UITheme.MUTED, 15))
		if care[1]:
			c.add_child(_chip("x", care[0], UITheme.ACCENT, 15))

	var v2: Dictionary = Game.strip_value(d)
	c = _card("strip", "wrench", "Strip for parts", "Salvaged from outside", "Not available: story ship" if d.has("story") else yours)
	if yours == "":
		var gets := HBoxContainer.new()
		gets.add_theme_constant_override("separation", 18)
		c.add_child(gets)
		for g in [["credit", int(v2.credits)], ["crate", int(v2.supplies)]]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			h.add_child(UITheme.line_icon(g[0], 24, UITheme.LINE))
			h.add_child(UITheme.title("+%d" % int(g[1]), 28))
			gets.add_child(h)
		c.add_child(_chip("check", "Risk: none", UITheme.MUTED, 15))
		if name != "":
			c.add_child(_chip("x", "%s escapes" % name, UITheme.MUTED, 15))
	for k in _cards:
		_quiet(k.button.get_child(0))
	Sfx.wire_buttons(_row)
	while _pick < 2 and _cards[_pick].off != "":
		_pick += 1
	_mark()


## Her deck as light on the right half of the first card, over a small disc.
func _add_plan() -> void:
	if _chart == null:
		_chart = DeckChart.new()
	var b: Button = _cards[0].button
	var side := Control.new()
	side.anchor_left = 1
	side.anchor_right = 1
	side.offset_left = -PLAN.x - 14
	side.offset_right = -14
	side.offset_top = 40
	side.offset_bottom = 40 + PLAN.y
	side.draw.connect(func(): DeckChart.floor_disc(side, _chart.warm))
	b.add_child(side)
	side.add_child(_chart)
	UITheme.fill(_chart)
	_chart.offset_bottom = -22
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.anchor_left = 1
	foot.anchor_right = 1
	foot.anchor_top = 1
	foot.anchor_bottom = 1
	foot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	side.add_child(foot)
	foot.add_child(UITheme.label("Room names", 15, UITheme.MUTED))
	foot.add_child(UITheme.key_cap("M", Color("d8f3ff"), 13))
	_quiet(side)


## Her deck comes up when its picture has been taken (DeckStage).
func _scan(d: Dictionary) -> void:
	if d.is_empty():
		return
	_chart.put(DeckStage.ready_of(d))
	_big.put(DeckStage.ready_of(d))
	_chart.again()
	var looking := func() -> bool: return is_visible_in_tree() and int(d.id) == _id
	var shot: Dictionary = await DeckStage.shoot(d, self, looking)
	if not shot.is_empty() and looking.call():
		_chart.put(shot)
		_big.put(shot)


## Men against droids, in big numbers.
func _versus(men: int, droids: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(UITheme.line_icon("helmet", 26, UITheme.LINE))
	h.add_child(UITheme.title(str(men), 32))
	h.add_child(UITheme.label("against", 15, UITheme.MUTED))
	h.add_child(UITheme.title(str(droids), 32, UITheme.ACCENT if droids > men * 2 else UITheme.TEXT))
	h.add_child(UITheme.line_icon("droid", 26, UITheme.ACCENT if droids > men * 2 else UITheme.LINE))
	return h


## Returns the box its lines go in.
func _card(act: String, icon: String, text: String, sub: String, off: String) -> VBoxContainer:
	var i := _cards.size()
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(WIDE.x if i == 0 else WIDE.y, 210)
	b.disabled = off != ""
	b.mouse_entered.connect(func():
		if off == "":
			_pick = i
			_mark())
	b.pressed.connect(func(): _do(i))
	_row.add_child(b)
	var pad := MarginContainer.new()
	UITheme.fill(pad)
	for k in [["left", 18], ["right", 16], ["top", 11], ["bottom", 10]]:
		pad.add_theme_constant_override("margin_" + k[0], k[1])
	b.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	pad.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var pic := UITheme.line_icon(icon, 36, UITheme.LINE)
	h.add_child(pic)
	var t := UITheme.title(text, 24)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(UITheme.key_cap(str(i + 1), Color("d8f3ff"), 14))
	v.add_child(UITheme.label(sub, 15, UITheme.MUTED))
	var more := VBoxContainer.new()
	more.add_theme_constant_override("separation", -3)
	more.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(more)
	var gap := Control.new()
	gap.custom_minimum_size.y = 1
	more.add_child(gap)
	if off != "":
		h.modulate.a = 0.55
		more.modulate.a = 0.6
		var why := UITheme.label(off, 15, UITheme.ACCENT.lightened(0.2), true)
		v.add_child(why)
	_cards.append({"act": act, "off": off, "button": b, "icon": pic, "title": t})
	return more


## Which detachment would go: only worth asking with more than one here.
func _fill_team(parties: Array) -> void:
	_clear(_team)
	_team.visible = parties.size() > 1
	if parties.size() < 2:
		return
	var p: Dictionary = parties[_party]
	_team.add_child(UITheme.icon_button("left", "", func(): _swap(-1), 18))
	var l := UITheme.label("%s: %s" % [String(p.squad.name), TeamStats.soldiers(p.squad, Game.prize_room(String(Game.derelict_by_id(_id).get("deck", "frigate"))))], 16)
	l.custom_minimum_size.x = 170
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.tooltip_text = "Ship: %s" % String(p.army.name)
	_team.add_child(l)
	_team.add_child(UITheme.icon_button("right", "", func(): _swap(1), 18))


func _swap(by: int) -> void:
	var d: Dictionary = Game.derelict_by_id(_id)
	if d.is_empty():
		return
	_party += by
	_fill_cards(d)


func _mark() -> void:
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var on: bool = i == _pick and c.off == ""
		var sb: StyleBoxFlat = UITheme.hot_box() if on else UITheme.btn_box()
		sb.corner_radius_top_right = 18
		sb.corner_radius_bottom_left = 18
		if not on:
			sb.bg_color = Color(UITheme.PANEL, 0.72 if c.off == "" else 0.4)
			sb.border_color = Color(UITheme.LINE, 0.75 if c.off == "" else 0.3)
		for st in ["normal", "hover", "pressed", "disabled"]:
			(c.button as Button).add_theme_stylebox_override(st, sb)
		(c.icon as TextureRect).modulate = UITheme.AMBER_TEXT if on else UITheme.LINE
		(c.title as Label).add_theme_color_override("font_color", UITheme.AMBER_TEXT if on else UITheme.TEXT)
	_chart.warm = 1.0 if _pick == 0 and _cards[0].off == "" else 0.0
	_chart.power = 1.0 if _cards[0].off == "" else 0.55
	(_chart.get_parent() as Control).queue_redraw()


func _do(i: int) -> void:
	if i < 0 or i >= _cards.size() or _cards[i].off != "":
		Sfx.play("ui_hover", -4.0)
		return
	var d: Dictionary = Game.derelict_by_id(_id)
	if d.is_empty():
		return
	var parties: Array = Game.prize_parties(String(d.pid))
	var p: Dictionary = parties[clampi(_party, 0, parties.size() - 1)] if not parties.is_empty() else {}
	match String(_cards[i].act):
		"board":
			if p.is_empty():
				return
			var id := _id
			close()
			board_requested.emit(id, int(p.army.id), String(p.squad.name))
		"dice":
			if p.is_empty():
				return
			var men: Array = Game.prize_men(d, p.squad).map(func(t): return {"t": t, "kills": 0, "rank": RankRules.step(t), "down": false})
			var team := String(p.squad.name)
			var lines: Array = Game.board_prize_dice(d, p.army, p.squad)
			var taken: bool = Game.derelict_by_id(int(d.id)).is_empty()
			close()
			settled.emit(BattleReport.prize({"men": men}, d, taken, team, lines))
		"strip":
			var got: Dictionary = Game.strip_value(d)
			var card := BattleReport.stripped(d, got, "")      # (before she's gone, and her leader with her)
			var text: String = Game.strip_prize(d)
			if text.contains("Plans found: "):
				card.gains.append(["flask", "Plans recovered: %s" % text.get_slice("Plans found: ", 1).trim_suffix(".")])
			close()
			settled.emit(card)


# ================================================================ every frame

## Her time runs out while you look, and somebody else may deal with her.
func _tick() -> void:
	var d: Dictionary = Game.derelict_by_id(_id)
	if d.is_empty():
		if visible and not open():
			close()
		return
	var left: float = Game.prize_left(d)
	var stays: bool = d.has("story") or Game.must_board(d)
	_clock.text = "No time limit" if stays else "Time left: %s" % Prologue.turns_until(float(d.until))
	_clock.add_theme_color_override("font_color", UITheme.ACCENT if left < 900.0 and not stays else UITheme.TEXT)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _line != null:
		_line.tick(delta)
	_speaker.stand_at(Vector2(34, size.y - 20.0))
	if _rig != null:
		_rig.rotate_y(delta * 0.16)
		_rig.frame(_t, delta)
	_turn_plan(delta)
	_tick()


## Point at the plan (or press M) and the big one takes the hologram's place, as
## soon as there is one.
func _turn_plan(delta: float) -> void:
	var on := not _big.empty() and (_pinned or _chart != null and _chart.is_visible_in_tree() and _chart.get_global_rect().has_point(get_global_mouse_position()))
	_open = move_toward(_open, 1.0 if on else 0.0, delta * 4.5)
	var u := _open * _open * (3.0 - 2.0 * _open)
	_big.visible = _open > 0.0
	_big.modulate.a = u
	(_view.material as ShaderMaterial).set_shader_parameter("fade", 1.0 - u)
	_disc.modulate.a = 1.0 - u


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	if not event.keycode in [KEY_ESCAPE, KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D, KEY_UP, KEY_W, KEY_DOWN, KEY_S, KEY_TAB, KEY_M, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_1, KEY_2, KEY_3]:
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		close()
		return
	if event.echo or Time.get_ticks_msec() - _at < GUARD:
		return
	match event.keycode:
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			var by := -1 if event.keycode in [KEY_LEFT, KEY_A] else 1
			for k in 3:
				_pick = posmod(_pick + by, _cards.size())
				if _cards[_pick].off == "":
					break
			_mark()
		KEY_UP, KEY_W:
			_swap(-1)
		KEY_DOWN, KEY_S:
			_swap(1)
		KEY_TAB:
			_next(1)
		KEY_M:
			_pinned = not _pinned
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_do(_pick)
		KEY_1, KEY_2, KEY_3:
			_do(event.keycode - KEY_1)


# ================================================================ small things

func _chip(icon: String, text: String, col := UITheme.TEXT, px := 17) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.add_child(UITheme.line_icon(icon, px + 3, col if col == UITheme.GOLD else UITheme.LINE))
	h.add_child(UITheme.label(text, px, col if col != UITheme.GOLD else UITheme.AMBER_TEXT))
	return h


static func _quiet(top: Control) -> void:
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in top.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
