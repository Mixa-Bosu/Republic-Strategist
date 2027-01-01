extends VetPlace
## The bottom of the lift shaft at 1140 Prism Court (scene 15). The pilot gets a
## bar into the doors, falls through them into the dark, and finds the lift one
## metre above his head.
##
##   [place vet_shaft]
##   [cam fall] [do fall]       the bar, the doors, and he's through; a bolt goes over him
##   [cam breath] [do breath]   his back against the side wall
##   [cam up] [do lookup]       the bottom of the lift
##   [cam knock] [do knock]     three with the bar, and three come back
##   [do kit]                   the respirator off his shoulder, next to the other one
##   [cam cut] [do cutter]      he lights it, and works his way round
##
## One respirator hangs over his left shoulder by its strap. The other one hangs
## on his arm while he has the bar in his hands, and after that he has it by its
## handle until he sets it down.
##
## The doors are at +z, the lobby behind them. The lift's floor plate is UP
## above the ground; where he cuts is VetLiftKit.HOLE, as it is up there.

signal _beat

const Kit := preload("res://scripts/veteran/vet_lift_kit.gd")
const W := 3.0
const TALL := 11.0
const UP := 2.78                       ## the bottom of the lift
const WALL := Vector3(-1.09, 0, 0.74)  ## where he gets his breath
const LIES := 0.07                     ## how far up he is while he lies on it
const UNDER := Vector3(-0.16, 0, 0.20)
const CUT_AT := Vector3(-0.02, 0, 0.12)
const PRIES := Vector3(0.11, 0, 2.58)  ## the other side of the doors, as he puts the bar in
const GIVES := Vector3(0.37, 0, 2.17)  ## and where he has pushed it to when they give
const BAR := 1.26                      ## how long the bar is; its tip is at y = 0 of it
const LANCE := 1.46                    ## how far the cutter's nozzle is from the end he holds
const STAGE := 0.38                    ## the lance comes out in three
const HANDLE := Vector3(0, 0.445, -0.115)      ## the handle on top of a respirator, in its own space
const STRAP := Vector3(0.107, 0.415, 0.10)     ## its left strap, where it goes over an arm
const DOWN_1 := Vector3(-0.66, 0, -0.10)       ## where he sets the one he carries down
const BAR_LIES := Transform3D(Vector3(0.878, 0, -0.479), Vector3(0.479, 0, 0.878), Vector3(0, -1, 0), Vector3(0.36, 0.016, -0.66))
const DOWN_0 := Vector3(-0.74, 0, 0.42)
const STREET := "shader_type spatial; render_mode unshaded, shadows_disabled; uniform sampler2D g : repeat_enable; float some(float n) { return fract(sin(n * 127.1) * 43758.5453); } void fragment() { vec2 p = vec2(UV.x * 9.0, (1.0 - UV.y) * 5.0); vec3 haze = vec3(0.086, 0.178, 0.376); float n = texture(g, p * 0.09).r; vec3 c = haze * mix(1.25, 0.60, smoothstep(0.8, 4.4, p.y)) * (0.82 + 0.36 * n); for (int i = 0; i < 2; i++) { float f = float(i); float w = 0.74 + 0.55 * f; float x = p.x / w + 0.31 + 0.4 * f; float k = floor(x); float top = mix(1.9, 3.4, some(k + 17.0 * f)) - 0.75 * f; float in_ = 1.0 - smoothstep(top - fwidth(p.y), top + fwidth(p.y), p.y); vec3 wall = haze * (0.58 - 0.27 * f) * (0.75 + 0.25 * some(k + 5.0)) * (0.85 + 0.3 * n); vec2 q = vec2(fract(x) * w / 0.19, p.y / 0.27); vec2 e = abs(fract(q) - 0.5); vec2 s = fwidth(q); float pane = (1.0 - smoothstep(0.24 - s.x, 0.24 + s.x, e.x)) * (1.0 - smoothstep(0.30 - s.y, 0.30 + s.y, e.y)) * step(q.x, floor(w / 0.19)); float r = some(dot(floor(q), vec2(3.7, 11.3)) + k * 7.0 + f * 31.0); wall = mix(wall, r > 0.88 ? vec3(0.42, 0.24, 0.10) * (0.6 + 0.5 * some(r)) : wall * 0.55, pane * step(0.55, p.y)); c = mix(c, wall, in_); } c = mix(haze * 0.42 * (0.7 + 0.6 * texture(g, p * vec2(0.05, 0.6)).r), c, smoothstep(0.42, 0.46, p.y)); ALBEDO = c; }"
const ACTS := ["fall", "breath", "lookup", "knock", "kit", "cutter"]

var man := {}
var packs: Array = []
var carries: Array = []
var now := 0.0

var _line: Array = []
var _busy := false
var _ear := false              ## his hand's at his helmet: he talks
var _spare := false            ## his left hand is on the bar still, but his comms can have it
var _told := 0                 ## goes up with every act: what he does on his own in between stops there
var _eases: Array = []
var _doors: Array = []
var _gap := {"x": 0.0, "shake": 0.0}
var _bar: Kit.Thing
var _lever := {"in": -0.30, "turn": 0.0}
var _knock := {"y": -0.30}
var _tool: Kit.Thing
var _long := {"k": 0.0}
var _tool_far: Array = []
var _tip := {"y": -0.35, "sweep": 0.0, "on": 0.0}
var _plate: ShaderMaterial
var _star: MeshInstance3D
var _spark: GPUParticles3D
var _torch: OmniLight3D
var _torch_warm: OmniLight3D
var _flash: OmniLight3D
var _flash_t := 9.0
var _bolts: Array = []
var _hum: AudioStreamPlayer3D
var _seam: Array = []
var _haze: VetHaze
var _view := VetLiftMan.Way.new()
var _view_v := Vector3.ZERO
var _view_k := Vector3.ZERO
var _shaken: Camera3D
var _swing := Vector3.ZERO     ## how far what he carries in his hand hangs out of the straight
var _swing_v := Vector3.ZERO
var _hung := Vector3.INF
var _hung_v := Vector3.ZERO
var _cuts := false


# ================================================================ the place

func build(_args: Array) -> void:
	# (that's where your own body waits: far behind every camera, you aren't in this one)
	mark("start", Vector3(0.0, 0, -40.0), 0.0)
	mark("pilot", PRIES, 143.0)
	mark("doors", Vector3(0, 0, 0.9), 0.0)
	mark("wall", WALL, 90.0)
	mark("under", UNDER, 180.0)
	mark("hole", Kit.HOLE, 180.0)
	start = "start"
	var all := AABB(Vector3(-1.6, -0.5, -1.6), Vector3(3.2, 4.0, 3.4))
	camera("fall", Vector3(-1.12, 0.98, -1.24), Vector3(0.12, 0.74, 1.10), 60.0, all)
	camera("breath", Vector3(0.78, 1.12, -0.50), Vector3(-1.00, 1.12, 0.74), 46.0)
	camera("up", Vector3(0.10, 0.50, -1.32), Vector3(-0.62, 2.02, 0.40), 80.0)
	camera("knock", Vector3(1.22, 0.92, -1.20), Vector3(-0.12, 1.55, 0.10), 74.0)
	camera("cut", Vector3(1.22, 0.46, -1.32), Vector3(-0.20, 1.80, 0.30), 76.0)
	# (no walls for your feet: you'd be fetched in from back there to stand in the picture)
	walls = []
	env.tonemap_exposure = 1.25
	rim = 0.22      # (the light only the men get: the shaft has its own)
	rim_col = Color("9db4dc")
	env.ambient_light_color = Color("39465c")
	env.ambient_light_energy = 1.05
	_shaft()
	_lift_above()
	_lobby_behind()
	_lamps()
	var p := Kit.pilot(self, 0.45)
	p.transform = marks.pilot
	p.play_anim("gest/idle_neutral", 0.0, 0.0)
	men["pilot"] = p
	var m := VetLiftMan.on_rig(p)
	man["pilot"] = m
	for i in 2:
		var k := Kit.pack(self)
		packs.append(k)
		var t := Kit.Thing.new(k.node)
		carries.append(t)
		t.aim = _on_shoulder if i == 0 else _on_arm
		t.place()
		k.show(true)
		k.fold.r = 1.0
	# (the tubes of the one on his shoulder lie over it; the other's are put away down its front)
	packs[0].worn = m
	packs[0].drape = 1.0
	packs[1].tuck = 1.0
	m.after.append(_with_him)
	_bar = Kit.Thing.new(_make_bar())
	_bar.aim = _in_the_crack
	_bar.place()
	_tool = Kit.Thing.new(_make_lance())
	_tool.node.visible = false
	_at_the_doors()
	RenderingServer.frame_pre_draw.connect(_last_look)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and RenderingServer.frame_pre_draw.is_connected(_last_look):
		RenderingServer.frame_pre_draw.disconnect(_last_look)


func _exit_tree() -> void:
	_steady_view()


func _shaft() -> void:
	var wall := VetKit.worn(Color("4a4c50"), 5.0, 0.7, 0.8, 0.05, 0.5)
	var steel := VetKit.worn(Color("5b6066"), 1.4, 0.8, 0.45, 0.5, 0.2)
	var dark := VetKit.worn(Color("202327"), 1.6, 0.8, 0.6, 0.3, 0.2)
	var n := Node3D.new()
	n.name = "Shaft"
	add_child(n)
	var h := W / 2
	VetKit.box(n, Vector3(W, 0.1, W), Vector3(0, -0.05, 0), wall)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.1, TALL, W), Vector3(s * (h + 0.05), TALL / 2, 0), wall)
		VetKit.rod(n, Vector3(s * 1.38, 0, 0), Vector3(s * 1.38, TALL, 0), 0.045, steel)
		for i in 5:
			VetKit.box(n, Vector3(0.16, 0.1, 0.26), Vector3(s * 1.43, 0.5 + i * 0.95, 0), dark)
		VetKit.box(n, Vector3((W - 1.5) / 2, 2.15, 0.1), Vector3(s * (0.75 + (W - 1.5) / 4), 1.075, h + 0.05), wall)
		VetKit.box(n, Vector3(0.09, 2.15, 0.3), Vector3(s * 0.795, 1.075, h + 0.05), steel)
	VetKit.box(n, Vector3(W, TALL, 0.1), Vector3(0, TALL / 2, -h - 0.05), wall)
	VetKit.box(n, Vector3(W, TALL - 2.15, 0.1), Vector3(0, 2.15 + (TALL - 2.15) / 2, h + 0.05), wall)
	VetKit.box(n, Vector3(1.68, 0.1, 0.3), Vector3(0, 2.18, h + 0.05), steel)
	VetKit.box(n, Vector3(1.6, 0.03, 0.34), Vector3(0, 0.005, h + 0.06), steel)
	for i in 7:
		VetKit.box(n, Vector3(W, 0.1, 0.08), Vector3(0, 0.35 + i * 1.1, -h + 0.03), dark)
	for x in [-1.18, -1.05, 1.1]:
		VetKit.rod(n, Vector3(x, 0, -1.38), Vector3(x, TALL, -1.38), 0.028, dark)
	for i in 33:
		VetKit.rod(n, Vector3(-0.62, 0.4 + i * 0.32, -1.42), Vector3(-0.12, 0.4 + i * 0.32, -1.42), 0.016, steel)
	for x in [-0.62, -0.12]:
		VetKit.rod(n, Vector3(x, 0.2, -1.42), Vector3(x, TALL, -1.42), 0.014, steel)
	# What's at the bottom of a shaft: a buffer, a crate, a coil of old cable, oil.
	VetKit.lathe(n, [[0.2, 0.0], [0.2, 0.022], [0.09, 0.03], [0.08, 0.42], [0.14, 0.44], [0.14, 0.5], [0.0, 0.5]], steel, Vector3(-1.05, 0, -0.95), 24)
	VetKit.box(n, Vector3(0.60, 0.62, 0.60), Vector3(1.12, 0.31, 0.98), dark)
	VetKit.box(n, Vector3(0.64, 0.05, 0.64), Vector3(1.12, 0.62, 0.98), steel)
	for i in 3:
		var ring := []
		for k in 17:
			var a := TAU * k / 16.0 + i
			ring.append(Vector3(1.05 + cos(a) * (0.17 + 0.012 * i), 0.022 + 0.035 * i, 0.18 + sin(a) * (0.17 - 0.01 * i)))
		VetKit.cable(n, ring, 0.018, dark)
	VetKit.weld(n)
	# The doors he comes through.
	for s in [-1.0, 1.0]:
		var d := Node3D.new()
		d.name = "Door"
		add_child(d)
		VetKit.box(d, Vector3(0.75, 2.13, 0.05), Vector3(s * 0.377, 1.075, h + 0.03), VetKit.worn(Color("4e545b"), 2.6, 0.7, 0.5, 0.45, 0.4))
		for y in [0.35, 1.05, 1.75]:
			VetKit.box(d, Vector3(0.70, 0.06, 0.03), Vector3(s * 0.38, y, h - 0.005), dark)
		VetKit.box(d, Vector3(0.05, 2.1, 0.03), Vector3(s * 0.06, 1.07, h - 0.005), dark)
		VetKit.weld(d)
		_doors.append(d)


func _lift_above() -> void:
	var steel := VetKit.worn(Color("5b6066"), 1.4, 0.8, 0.45, 0.5, 0.2)
	var dark := VetKit.worn(Color("202327"), 1.6, 0.8, 0.6, 0.3, 0.2)
	var n := Node3D.new()
	n.name = "Lift"
	add_child(n)
	VetKit.box(n, Vector3(2.56, 0.12, 2.46), Vector3(0, UP + 0.08, 0), dark)
	for z in [-1.0, -0.62, 0.30, 0.95]:
		VetKit.box(n, Vector3(2.5, 0.1, 0.1), Vector3(0, UP - 0.03, z), steel)
	for x in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.12, 0.12, 2.4), Vector3(x, UP - 0.03, 0), steel)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.20, 0.34, 0.24), Vector3(s * 1.30, UP + 0.02, 0), dark)
	VetKit.weld(n)
	# The plate itself, that a line is cut through.
	var q := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.88, 0.01, 1.9)
	q.mesh = bm
	q.position.y = UP + 0.012
	_plate = CineKit.shader_mat(Kit.FLOOR, {"grime": load(VetKit.GRIME), "hole": Vector2(Kit.HOLE.x, Kit.HOLE.z), "col": Vector3(0.12, 0.125, 0.135), "ring": Kit.SMALL, "start": 0.55, "sweep": 0.0, "heat": 1.0}) as ShaderMaterial
	q.material_override = _plate
	add_child(q)
	# Red light all along the seam.
	for e in [[Vector3(2.62, 0.02, 0.03), Vector3(0, UP + 0.15, -1.25)], [Vector3(2.62, 0.02, 0.03), Vector3(0, UP + 0.15, 1.25)],
			[Vector3(0.03, 0.02, 2.5), Vector3(-1.31, UP + 0.15, 0)], [Vector3(0.03, 0.02, 2.5), Vector3(1.31, UP + 0.15, 0)]]:
		VetKit.glow_box(self, e[0], e[1], Kit.RED, 3.2)


## The lobby at night, through the gap: moonlight, a pillar, the broken front.
func _lobby_behind() -> void:
	var n := Node3D.new()
	n.name = "Lobby"
	add_child(n)
	var h := W / 2
	var dark := VetKit.worn(Color("202327"), 1.6, 0.8, 0.6, 0.3, 0.2)
	VetKit.box(n, Vector3(9, 0.1, 9), Vector3(0, -0.055, h + 4.6), VetKit.worn(Color("55606e"), 3.0, 0.5, 0.3, 0.2, 0.0))
	for x in [-1.7, 0.15, 1.6]:
		VetKit.box(n, Vector3(0.10, 5, 0.12), Vector3(x, 2.5, h + 7.8), dark)
	VetKit.box(n, Vector3(0.62, 5, 0.62), Vector3(-1.5, 2.5, h + 4.4), VetKit.worn(Color("39424e"), 3.0, 0.6, 0.5, 0.1, 0.2))
	VetKit.box(n, Vector3(9, 0.1, 9), Vector3(0, 5.0, h + 4.6), dark)
	for s in [-1.0, 1.0]:
		VetKit.box(n, Vector3(0.1, 5, 9), Vector3(s * 4.5, 2.5, h + 4.6), dark)
		VetKit.box(n, Vector3(3.5, 5, 0.05), Vector3(s * 2.56, 2.5, h + 0.14), VetKit.worn(Color("4a515c"), 3.0, 0.5, 0.5, 0.1, 0.2))
	VetKit.weld(n)
	# The street beyond the front: haze, two rows of houses in it, a window lit here and there.
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(9, 5)
	q.mesh = qm
	q.material_override = CineKit.shader_mat(STREET, {"g": load(VetKit.GRIME)})
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.5, h + 7.95))
	add_child(q)


func _lamps() -> void:
	light = Node3D.new()
	light.name = "Lamps"
	add_child(light)
	for e in [Vector3(-1.38, UP + 0.1, -0.7), Vector3(1.38, UP + 0.1, -0.7), Vector3(-1.38, UP + 0.1, 0.7), Vector3(1.38, UP + 0.1, 0.7)]:
		_seam.append(ShipKit.lamp(light, e, Kit.RED, 1.5, 2.6, false))
	ShipKit.spot(light, Vector3(-0.3, 2.1, 5.4), Vector3(0.12, 0.75, -1.0), Color("86a8d8"), 15.0, 26, 9.0, true)
	ShipKit.spot(light, Vector3(1.2, 0.5, -1.2), Vector3(-0.5, 1.4, 0.3), Color("6f86b0"), 2.0, 52, 4.5, false)
	ShipKit.lamp(light, Vector3(-0.25, 1.35, 1.05), Color("9dbbe6"), 0.85, 1.7, false)
	_flash = ShipKit.lamp(light, Vector3(0, 1.2, -1.2), Color("ff5a3a"), 0.0, 3.2, false)
	_torch = ShipKit.lamp(light, Kit.HOLE + Vector3(0, UP - 0.16, 0), Color("d4e8ff"), 0.0, 4.6, true)
	_torch_warm = ShipKit.lamp(light, Kit.HOLE + Vector3(0, UP - 0.55, -0.4), Color("ffb878"), 0.0, 2.4, false)
	for l: Light3D in [_flash, _torch, _torch_warm]:
		l.visible = false
	_haze = VetHaze.make(self, AABB(Vector3(-1.3, UP - 0.75, -1.3), Vector3(2.6, 0.7, 2.5)), 36, 0.7, Color("a8a49a"), 0.09)
	_haze.flow = Vector3(0.03, -0.02, 0.02)
	_haze.level = 1.0


func _make_bar() -> Node3D:
	var n := Node3D.new()
	n.name = "Bar"
	add_child(n)
	var m := VetKit.worn(Color("8a5a24"), 0.6, 0.8, 0.45, 0.6, 0.0)
	var bare := VetKit.worn(Color("7e858c"), 0.5, 0.6, 0.35, 0.8, 0.0)
	VetKit.rod(n, Vector3(0, 0.10, 0), Vector3(0, BAR, 0), 0.0135, m)
	VetKit.box(n, Vector3(0.034, 0.12, 0.012), Vector3(0, 0.06, 0), bare)
	VetKit.box(n, Vector3(0.034, 0.05, 0.02), Vector3(0, BAR + 0.012, 0.008), bare, Vector3(28, 0, 0))
	return n


## The cutter: a grip, and a lance that slides out of it in three lengths. Its
## nozzle is on the last one; `_long` says how far they're out.
func _make_lance() -> Node3D:
	var n := Node3D.new()
	n.name = "Cutter"
	add_child(n)
	var dark := VetKit.worn(Color("202327"), 0.6, 0.8, 0.5, 0.4, 0.0)
	var steel := VetKit.worn(Color("8a9098"), 0.6, 0.6, 0.35, 0.8, 0.0)
	var brass := VetKit.worn(Color("a07a36"), 0.5, 0.5, 0.35, 0.7, 0.0)
	VetKit.rod(n, Vector3(0, 0, 0), Vector3(0, 0.34, 0), 0.024, dark)
	for i in 5:
		VetKit.rod(n, Vector3(0, 0.05 + i * 0.05, 0), Vector3(0, 0.062 + i * 0.05, 0), 0.0275, VetKit.worn(Color("15171a"), 0.6, 0.6, 0.8, 0.1, 0.0))
	VetKit.rod(n, Vector3(0, -0.05, 0), Vector3(0, 0.0, 0), 0.031, brass)
	_tool_far.clear()
	for i in 3:
		var k := Node3D.new()
		n.add_child(k)
		VetKit.rod(k, Vector3(0, 0, 0), Vector3(0, STAGE, 0), 0.0175 - 0.003 * i, steel)
		VetKit.rod(k, Vector3(0, STAGE - 0.012, 0), Vector3(0, STAGE + 0.006, 0), 0.0205 - 0.003 * i, dark)
		if i == 2:
			VetKit.rod(k, Vector3(0, STAGE - 0.05, 0), Vector3(0, STAGE + 0.006, 0), 0.0185, brass)
		_tool_far.append(k)
	return n


# ================================================================ every frame

func tick(delta: float) -> void:
	super(delta)
	delta = minf(delta, 0.1)
	now += delta
	_beat.emit()
	for e in _eases.duplicate():
		e[4] = minf(e[4] + delta, e[5])
		e[0][e[1]] = lerpf(e[2], e[3], TrooperRig.ease(e[4] / e[5]))
		if e[4] >= e[5]:
			_eases.erase(e)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		(_doors[i] as Node3D).position.x = s * (float(_gap.x) + float(_gap.shake) * sin(now * 47.0 + i))
	if stage != null and stage.men.has("pilot"):
		# (his clip is ours: the scene player would fold his arms, or put his hands on his hips, for a change)
		(stage.men.pilot as LiveMan).left_alone = true
		_tick_ear((stage.men.pilot as LiveMan).comms)
	(man.pilot as VetLiftMan).tick(delta)
	_tick_swing(delta)
	for t: Kit.Thing in carries:
		t.step(delta)
	for p: Kit.Pack in packs:
		p.tick(delta)
	if _bar.aim.is_valid():
		_bar.step(delta)
	if _tool.node.visible:
		_tool.step(delta)
		for i in 3:
			(_tool_far[i] as Node3D).position.y = 0.03 + (LANCE - STAGE - 0.03) / 3.0 * (i + 1) * float(_long.k)
	_tick_bolts(delta)
	_tick_torch(delta)
	var pulse := 0.90 + 0.10 * sin(now * 2.1)
	for l: OmniLight3D in _seam:
		l.light_energy = 1.5 * pulse
	_haze.lamp(0, Vector3(0, UP + 0.1, 0), Color("ff3a22"), 1.9, 0.5 * pulse)
	_haze.lamp(1, _tip_at(), Color("cfe4ff"), 1.6, 1.6 * float(_tip.on))
	_haze.tick(delta)
	_tick_view(delta)


## Two fingers to the side of his helmet for as long as he talks to them up
## there, once that hand has nothing else to hold.
func _tick_ear(set_: LiveComms) -> void:
	var talks := set_ != null and set_.talks
	if talks == _ear:
		return
	_ear = talks
	var m: VetLiftMan = man.pilot
	if talks and (_spare or not m.holds("l")):
		# (off the bar it goes round in front of his chin, not through his face)
		var arc := Vector3(0.14, -0.10, 0.24) if _spare else Vector3(0.06, 0, 0.08)
		var secs := 0.80 if _spare else 0.62
		_spare = false
		# (where his head ended up: his clip's is somewhere else, and the hand would jump there)
		var neck := m.rig.bone_moved("head").affine_inverse() * m.rig.bone_pos("head")
		m.hand("l", func():
			var x := m.moved("head")
			var b := x.basis.orthonormalized()
			var along := (b * LiveComms.ALONG).normalized()
			return [x * neck + b * (LiveComms.EAR + Vector3(0.012, 0, 0)) * m.rig.size() - along * 0.105, along, b * LiveComms.PALM, 0.16, LiveComms.ELBOW], secs, arc)
	elif not talks and not _busy:
		_down_beside("l", 0.80)


## A hand that's up goes down in front of him and beside his hip, and is his clip's again there.
func _down_beside(s: String, secs: float) -> void:
	var m: VetLiftMan = man.pilot
	var o := 1.0 if s == "l" else -1.0
	var aim := func():
		var b := m.rig.global_basis
		return [m.rig.global_transform * Vector3(o * 0.335, 0.87, 0.12), b * Vector3(-o * 0.05, -0.92, 0.32), b * Vector3(-o, -0.1, 0.1), 0.25, Vector3(o * 0.8, -0.3, -0.6)]
	m.hand(s, aim, secs, Vector3(o * 0.15, 0.0, 0.22))
	await _sleep(secs * 0.82)
	if is_inside_tree() and (m._hands[s] as VetLiftMan.Hand).aim == aim:
		m.let_go(s, 0.45)


## Again, now that he's posed: what hangs on him.
func _with_him() -> void:
	for t: Kit.Thing in carries:
		t.place()


func _last_look() -> void:
	if not is_inside_tree():
		return
	for p: Kit.Pack in packs:
		p.lay()


func _tick_view(delta: float) -> void:
	# (in short steps: one long one, on a slow computer, throws the picture away)
	for i in ceili(delta / 0.034):
		var dt := delta / ceili(delta / 0.034)
		_view_v += (_view_k * -190.0 - _view_v * 13.0) * dt
		_view_k += _view_v * dt
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != _shaken:
		_steady_view()
	if cam == null:
		return
	if _view_k.length() < 0.0003 and _view_v.length() < 0.002:
		if _shaken == cam:
			_steady_view()
		return
	_shaken = cam
	cam.v_offset = _view_k.y * 0.5
	cam.h_offset = _view_k.x * 0.5


func _steady_view() -> void:
	if _shaken != null and is_instance_valid(_shaken):
		_shaken.v_offset = 0.0
		_shaken.h_offset = 0.0
	_shaken = null


# ================================================================ what the story says

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	if what in ACTS:
		_act(what)
		return true
	return false


func _act(what: String) -> void:
	_line.append(what)
	if _busy:
		return
	_busy = true
	while not _line.is_empty():
		var w: String = _line.pop_front()
		_told += 1
		await call("_do_" + w)
		if not is_inside_tree():
			return
		done.emit(w)
	_busy = false


## What he does on his own till the next act: [seconds after the one before, what].
func _meanwhile(does: Array) -> void:
	var mine := _told
	for e: Array in does:
		await _sleep(e[0])
		if mine != _told or not is_inside_tree():
			return
		(e[1] as Callable).call()


func _sleep(secs: float) -> void:
	var until := now + secs - 0.0001
	while now < until:
		await _beat


func _to(what: Variant, key: String, value: float, secs: float) -> void:
	for e in _eases.duplicate():
		if is_same(e[0], what) and e[1] == key:
			_eases.erase(e)
	_eases.append([what, key, what[key], value, 0.0, maxf(secs, 0.01)])


# ---------------------------------------------------------------- his bar

## In the crack of the doors, and round as he leans on it.
func _in_the_crack() -> Transform3D:
	var a: float = _lever.turn
	var way := Vector3(sin(a), -0.10 + 0.06 * a, cos(a)).normalized()
	var tip := Vector3(0.0, 1.16, W / 2 + 0.02) - way * float(_lever.in)
	return global_transform * Transform3D(_along(way, Vector3.UP), tip)


## The bar in one hand beside him as he goes forward: where that hand is (his own space).
func _carried(at: Vector3) -> Transform3D:
	var way := Vector3(-0.04, 0.26, -0.96).normalized()
	return Transform3D(_along(way, Vector3.UP), at - way * 1.02)


## A basis whose y goes along `way`.
func _along(way: Vector3, up: Vector3) -> Basis:
	var y := way.normalized()
	var x := y.cross(up)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y))


## A hand round a rod that he carries: t metres up it. flat: his fingers go this
## way, more or less (his own space).
func _round(m: VetLiftMan, thing: Kit.Thing, t: float, fingers: Vector3, palm: Vector3, elbow: Vector3, r := 0.022) -> Callable:
	return func():
		var x := thing.now
		var way := x.basis.y.normalized()
		var b := m.rig.global_basis.orthonormalized()
		var p := b * palm
		p = (p - way * p.dot(way)).normalized()
		var f := b * fingers
		f = (f - way * f.dot(way) * 0.85).normalized()
		return [x * Vector3(0, t, 0) - p * r, f, p, 0.82, elbow]


## The other side of the doors, his bar at the crack: he'll put his weight on
## the far end of it, and walk it round.
func _at_the_doors() -> void:
	var m: VetLiftMan = man.pilot
	_lever.turn = 0.50
	m.take(0.05)
	m.look(to_global(Vector3(0, 1.1, 1.5)), 0.3)
	m.breathe(1.3, 26, 0.5)
	m.hand("r", _round(m, _bar, 1.02, Vector3(0.1, 0.8, 0.5), Vector3(0, -0.25, 1.0), Vector3(-0.65, -0.75, -0.1)), 0.1)
	m.hand("l", _round(m, _bar, 0.66, Vector3(-0.1, 0.8, 0.5), Vector3(0, -0.25, 1.0), Vector3(0.65, -0.75, -0.1)), 0.1)
	m.foot("l", marks.pilot * Vector3(0.13, 0, 0.22), 138.0, 0.1, 0.0)
	m.foot("r", marks.pilot * Vector3(-0.15, 0, -0.24), 120.0, 0.1, 0.0)
	m.sink(Vector3(0, -0.12, 0.04), 0.2)


func _do_fall() -> void:
	var m: VetLiftMan = man.pilot
	# It goes in on the second push.
	await _sleep(0.35)
	for i in 2:
		_to(_lever, "in", -0.03 + 0.07 * i, 0.12)
		m.jolt(Vector3(0, 0, 0.5))
		await _sleep(0.10)
		Sfx.play_from("hit_metal", self, Vector3(0, 1.1, 1.5), -3.0, 0.03, 0.85)
		VetKit.sparks(self, Vector3(0, 1.15, 1.44), Vector3(0, 0.2, -1), 8, 1.4, 0.35)
		_gap.x = 0.012 * (i + 1)
		if i == 0:
			_to(_lever, "in", -0.12, 0.3)
			await _sleep(0.36)
	await _sleep(0.25)
	# He leans on it, and it goes round.
	m.turn("chest", Vector3(14, 0, 0), 0.5)
	m.turn("spine", Vector3(8, 0, 0), 0.5)
	m.sink(Vector3(0, -0.19, 0.10), 0.7)
	m.shiver = 0.004
	Sfx.play_from("ramp_move", self, Vector3(0, 1.1, 1.5), -9.0, 0.0, 1.3)
	_to(_lever, "turn", 0.72, 0.9)
	_to(_gap, "x", 0.07, 0.9)
	_gap.shake = 0.0015
	m.walk(PRIES.lerp(GIVES, 0.45), 138.0, 0.95)
	await _sleep(0.95)
	m.jolt(Vector3(0, -0.5, 0.2))
	_to(_lever, "turn", 1.10, 0.8)
	_to(_gap, "x", 0.15, 0.8)
	m.walk(GIVES, 132.0, 0.80)
	await _sleep(0.72)
	# They give, all at once, and he goes with them.
	m.shiver = 0.0
	_gap.shake = 0.0
	_to(_gap, "x", 0.52, 0.24)
	Sfx.play_from("door_ram", self, Vector3(0, 1.1, 1.5), 0.0, 0.0, 1.0)
	Sfx.play_from("lift_doors", self, Vector3(0, 1.1, 1.5), -6.0, 0.0, 1.3)
	# (the bar still in his right hand, its tip ahead, and close in to him: that hand has to come through the gap as well)
	_bar.go(func(): return m.rig.global_transform * _carried(Vector3(-0.17, 0.90, 0.30)), 0.34, Vector3(-0.15, 0, 0.06))
	m.look_free(0.2)
	m.foot("r", Vector3(0.16, 0, 1.56), 180.0, 0.30, 0.06)
	m.turn("chest", Vector3(24, 0, -6), 0.3)
	m.turn("spine", Vector3(16, 0, 0), 0.3)
	m.shift(Vector3(0.12, 0, 1.36), 178.0, 0.38)
	m.hand("l", func(): return [m.rig.global_transform * Vector3(0.20, 0.98, 0.66), m.rig.global_basis * Vector3(-0.1, 0.35, 0.93), m.rig.global_basis * Vector3(0, -0.93, 0.35), 0.05, Vector3(0.7, -0.7, -0.1)], 0.26, Vector3(0, 0.02, 0.06))
	_drops_one()
	await _sleep(0.28)
	# Flat on his face, but for his hands: they're down before he is.
	m.on_floor = true
	m.hand("l", func(): return [global_transform * Vector3(-0.58, 0.022, -0.24), global_basis * Vector3(-0.45, -0.05, -0.89), global_basis * Vector3(0.1, -0.99, 0), 0.05, Vector3(0.9, 0.25, -0.35)], 0.36)
	m.hand("r", func(): return [global_transform * Vector3(0.45, 0.018, -0.55), global_basis * Vector3(0.12, -0.08, -0.99), global_basis * Vector3(-0.1, -0.99, 0.08), 0.05, Vector3(-0.9, 0.1, -0.4)], 0.38)
	m.let_go("r", 0.35, 0.9)
	m.let_go("l", 0.45, 1.6)
	m.base("rescue/up_from_front", 0.56, 0.0, 0.0)
	m.foot_free("l", 0.52)
	m.foot_free("r", 0.52, 0.04)
	m.sink(Vector3.ZERO, 0.45)
	m.turn("chest", Vector3.ZERO, 0.5)
	m.turn("spine", Vector3.ZERO, 0.5)
	# (a bit up: that clip has his toes and his palms in the floor)
	m.shift(Vector3(0.04, LIES, 0.42), 180.0, 0.60)
	_bar.go(func(): return global_transform * BAR_LIES, 0.48, Vector3(0.14, 0.02, -0.04))
	await _sleep(0.42)
	Sfx.play_from("body_fall", self, Vector3(0, 0, 0.6), 0.0)
	Sfx.play_from("hit_armour", self, Vector3(0, 0, 0.6), -4.0)
	_view_v += Vector3(0.1, -0.8, 0)
	m.breathe(3.4, 46, 0.5)
	_puff_up(Vector3(0, 0.05, 0.5))
	await _sleep(0.17)
	for i in 3:
		Sfx.play_from("hit_metal", self, Vector3(0.44, 0, -0.2), -5.0 - 5.0 * i, 0.05, 1.5 + 0.2 * i)
		await _sleep([0.12, 0.08, 0.05][i])
	await _sleep(0.05)
	# Where he was a second ago.
	_shoot(Vector3(0.9, 3.5, 9.4), Vector3(0.22, 1.32, -W / 2 + 0.01))
	await _sleep(0.12)
	m.turn("head", Vector3(14, 0, 0), 0.15)
	m.jolt(Vector3(0.05, 0.42, 0))
	await _sleep(0.30)
	# (his arms go under him, slowly, while he waits for another one)
	m.rig.clip_speed(0.34)
	await _sleep(0.45)
	m.turn("head", Vector3(-6, 24, 0), 0.5)
	await _sleep(0.35)
	m.rig.clip_speed(1.18)
	await _sleep(0.75)


## The one on his arm goes ahead of him, slides to the wall and stays there.
func _drops_one() -> void:
	var t: Kit.Thing = carries[1]
	var mid := Transform3D(Basis(Vector3.UP, 3.9) * Basis(Vector3.RIGHT, 0.45), Vector3(-0.62, 0.05, 0.92))
	t.go(func(): return global_transform * mid, 0.42, Vector3(0, 0.10, 0))
	_to(packs[1].fold, "l", 1.0, 0.6)
	await _sleep(0.41)
	Sfx.play_from("crate_land", self, mid.origin, -4.0, 0.03, 1.25)
	Sfx.play_from("ramp_move", self, mid.origin, -14.0, 0.0, 1.8)
	var last := _by_the_wall()
	var rocks := last * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.02, 0))
	t.go(func(): return global_transform * rocks, 0.40)
	await _sleep(0.37)
	Sfx.play_from("hit_metal", self, last.origin, -10.0, 0.0, 0.9)
	t.go(func(): return global_transform * last, 0.26)


func _by_the_wall() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI + 0.12), Vector3(-0.99, 0, 0.26))


## A round from the walkway on the second storey.
func _shoot(from: Vector3, to: Vector3) -> void:
	var way := (to - from).normalized()
	var n := VetKit.bolt(self, Vector3.ZERO, way * 1.3, Color("ff3a20"), 0.024)
	_bolts.append({"n": n, "a": from, "b": to, "t": 0.0, "secs": 0.085, "way": way})
	n.position = from
	Sfx.play_from("blaster_sniper", self, from, 2.0)
	Sfx.play_from("bolt_past", self, Vector3(0, 1.4, 0.4), 2.0)


func _tick_bolts(delta: float) -> void:
	for b in _bolts.duplicate():
		b.t += delta
		var u := clampf(b.t / b.secs, 0.0, 1.0)
		(b.n as Node3D).position = (b.a as Vector3).lerp(b.b, u) - (b.way as Vector3) * 1.3
		if u >= 1.0:
			(b.n as Node3D).queue_free()
			_bolts.erase(b)
			_strike(b.b)
	_flash_t += delta
	_flash.light_energy = 7.0 * exp(-_flash_t * 7.0)
	_flash.visible = _flash.light_energy > 0.02


func _strike(at: Vector3) -> void:
	_flash.position = at + Vector3(0, 0, 0.25)
	_flash_t = 0.0
	VetKit.sparks(self, at, Vector3(0, 0.25, 1), 46, 3.4, 0.7)
	_puff_up(at + Vector3(0, 0, 0.1), 0.5)
	Sfx.play_from("hit_ground", self, at, 0.0, 0.05, 0.9)
	Sfx.play_from("cover_smash", self, at, -7.0)
	_view_v += Vector3(-0.2, 0.5, 0)
	# The place it hit, that glows a while.
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * 0.44
	q.mesh = qm
	var mat := CineKit.shader_mat("shader_type spatial; render_mode blend_mix, unshaded, shadows_disabled, depth_draw_never; uniform float hot = 1.0; uniform sampler2D g : repeat_enable; void fragment() { vec2 d = UV - 0.5; float n = texture(g, UV * 0.6).r; float r = length(d) * 2.0 + (n - 0.5) * 0.7; float s = smoothstep(1.0, 0.25, r); vec3 h = mix(vec3(1.0, 0.18, 0.03), vec3(1.0, 0.8, 0.5), hot) * smoothstep(0.42, 0.0, r) * hot * 3.0; ALBEDO = vec3(0.012) + h; ALPHA = clamp(s * 0.85, 0.0, 1.0); }", {"g": load(VetKit.GRIME)}) as ShaderMaterial
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	q.position = at + Vector3(0, 0, 0.012)
	var tw := q.create_tween()
	tw.tween_method(func(x: float): mat.set_shader_parameter("hot", x), 1.0, 0.0, 3.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Dust that goes up where something came down.
func _puff_up(at: Vector3, wide := 0.9) -> void:
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 1.8
	p.one_shot = true
	p.explosiveness = 0.95
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(wide * 0.4, 0.02, wide * 0.4)
	m.direction = Vector3(0, 0.6, 0.4)
	m.spread = 70.0
	m.initial_velocity_min = 0.15
	m.initial_velocity_max = 0.9
	m.gravity = Vector3(0, -0.12, 0)
	m.damping_min = 0.8
	m.damping_max = 1.6
	m.scale_min = 0.6
	m.scale_max = 1.8
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.30
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = VetKit.puff_tex()
	sm.albedo_color = Color(0.30, 0.33, 0.40, 0.22)
	q.material = sm
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.finished.connect(p.queue_free)
	add_child(p)
	p.position = at
	p.restart()


# ---------------------------------------------------------------- his breath

func _do_breath() -> void:
	var m: VetLiftMan = man.pilot
	# Up off the floor and out of the line of the doors, low.
	if m.rig.position.distance_to(marks.pilot.origin) < 0.3:
		m.take(0.01)
		m.shift(Vector3(0.04, LIES, 0.42), 180.0, 0.01)
	m.rig.clip_speed(1.3)
	await _sleep(0.30)
	# (his toes take hold first, or they'd go along with the change of clip)
	for s in ["l", "r"]:
		var at: Vector3 = (m.seen[s + "_foot"] as Transform3D).origin
		m.foot(s, Vector3(at.x, 0, at.z), 186.0 if s == "l" else 174.0, 0.18, 0.0, 52.0)
	await _sleep(0.15)
	# He never gets up all the way: that clip would stand him in the light of the doors.
	m.base("gest/idle_neutral", 0.5)
	# (one boot comes up under him, he's on the other knee, and goes from there)
	m.foot("l", Vector3(-0.17, 0, 0.30), 188.0, 0.34, 0.10)
	m.foot("r", Vector3(0.17, 0, 0.88), 176.0, 0.30, 0.0, 52.0)
	m.sink(Vector3(0, -0.42, 0.03), 0.42)
	m.turn("chest", Vector3(24, 0, 0), 0.45)
	m.turn("spine", Vector3(18, 0, 0), 0.45)
	m.turn("head", Vector3(-22, 0, 0), 0.45)
	await _sleep(0.32)
	m.sink(Vector3(0, -0.32, 0.03), 0.40)
	# (the boot he left behind goes first)
	m._next = "r"
	m.walk(Vector3(-0.50, 0, 0.44), 232.0, 0.72)
	await _sleep(0.35)
	_shoot(Vector3(0.7, 3.5, 9.4), Vector3(-0.30, 0.92, -W / 2 + 0.01))
	m.on_floor = false
	m.walk(WALL, 90.0, 0.95)
	# (the other one's there: he has it by its handle before he's right round)
	m.look(func(): return _handle(), 0.3)
	m.sink(Vector3(0, -0.25, 0.02), 0.45, 0.15)
	m.hand("l", _on_handle(false), 0.62, Vector3(0.04, 0, 0.04))
	_to(_gap, "x", 0.12, 2.6)
	Sfx.play_from("ramp_move", self, Vector3(0, 1.1, 1.5), -13.0, 0.0, 0.9)
	await _sleep(0.74)
	Sfx.play_from("rack_grab", self, WALL + Vector3(0, 0.5, -0.3), -9.0, 0.0, 1.0)
	_picks_up(0.55)
	m.turn("chest", Vector3(10, 0, 5), 0.5)
	await _sleep(0.16)
	# Back against it.
	Sfx.play_from("hit_armour", self, WALL + Vector3(-0.3, 1.2, 0), -5.0, 0.0, 0.85)
	m.jolt(Vector3(0, -0.35, -0.4))
	m.sink(Vector3(0, -0.13, -0.03), 0.5)
	m.turn("spine", Vector3(-3, 0, 2), 0.5)
	m.turn("chest", Vector3(4, 0, 4), 0.6)
	m.turn("head", Vector3(-4, 0, 0), 0.5)
	m.breathe(3.2, 38, 0.3)
	# (his boots a bit out from it, flat)
	m.foot("l", WALL + Vector3(0.20, 0, -0.14), 80.0, 0.34, 0.03)
	m.foot("r", WALL + Vector3(0.27, 0, 0.14), 102.0, 0.36, 0.03)
	m.hand("r", _on_strap, 0.7, Vector3(0, 0, 0.08))
	m.look(to_global(Vector3(0.0, 1.45, 1.5)), 0.4)
	Sfx.play_from("armour_move", self, WALL + Vector3(0, 1, 0), -7.0)
	await _sleep(1.5)
	m.look_free(0.7)
	m.turn("head", Vector3(16, 0, 0), 0.9)
	m.turn("chest", Vector3(11, 0, 0), 1.0)
	m.breathe(2.6, 30, 1.5)
	await _sleep(1.0)
	Sfx.play_from("door_close", self, Vector3(0, 1.1, 1.5), -8.0, 0.0, 0.8)
	await _sleep(0.5)


func _do_lookup() -> void:
	var m: VetLiftMan = man.pilot
	m.take()
	m.restless = 0.8
	m.turn("chest", Vector3(0, 0, 0), 1.0)
	m.turn("head", Vector3(-4, 0, 0), 1.0)
	m.look(to_global(Vector3(-0.55, UP, 0.35)), 1.1)
	m.breathe(1.6, 24, 2.0)
	if not m.holds("l") and (carries[1] as Kit.Thing).now.origin.y < 0.3:
		# (if nobody asked for his breath first)
		_picks_up(0.3)
		m.hand("r", _on_strap, 0.5)
	await _sleep(1.2)
	# (a bit in front of him, not straight over his head: his neck can't do that)
	m.look(to_global(Kit.HOLE + Vector3(0, UP, -0.35)), 1.0)
	await _sleep(0.35)
	m.sink(Vector3.ZERO, 1.0)
	m.turn("spine", Vector3(-11, 0, 0), 1.0)
	m.turn("chest", Vector3(-14, 0, 0), 1.0)
	m.walk(UNDER, 176.0, 1.7)
	await _sleep(1.7)
	_cant_believe_it()


## His head from side to side, down to the floor he stands on, and up along the
## bottom of it once more.
func _cant_believe_it() -> void:
	var m: VetLiftMan = man.pilot
	var up := Kit.HOLE + Vector3(0, UP, -0.35)
	var from := now + 0.7
	_meanwhile([
		[0.7, func():
			m.look(func():
				var t := now - from
				return to_global(up + Vector3(0.62 * sin(t * 8.5) * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.9, 1.5, t)), 0, 0)), 0.3)],
		[1.8, func():
			m.look(to_global(Vector3(-0.30, 0.55, -1.30)), 0.7)
			m.turn("spine", Vector3(-1, 0, 0), 0.9)
			m.turn("chest", Vector3(5, 0, 2), 0.9)
			m.sink(Vector3(0.035, -0.035, -0.01), 0.9)],
		[1.6, func():
			m.look(to_global(Vector3(0.75, UP, 0.10)), 0.8)
			m.turn("spine", Vector3(-10, 0, 0), 0.9)
			m.turn("chest", Vector3(-12, -4, 0), 0.9)
			m.sink(Vector3(-0.03, -0.01, 0), 1.0)
			m.foot("l", UNDER + Vector3(-0.10, 0, -0.07), 190.0, 0.42, 0.035)],
		[1.3, func():
			m.look(to_global(up + Vector3(-0.35, 0, 0.1)), 1.0)
			m.turn("chest", Vector3(-13, 5, 0), 1.1)]])


# ---------------------------------------------------------------- three knocks

func _do_knock() -> void:
	var m: VetLiftMan = man.pilot
	m.take()
	if m.rig.position.distance_to(UNDER) > 0.1:
		m.walk(UNDER, 176.0, 0.9)
		await _sleep(0.8)
	if _bar.now.origin.z > 0.6:
		_bar.put(global_transform * BAR_LIES)
	# Down on one side: that one stands on the floor, and the bar's still there.
	m.look(to_global(DOWN_1 + Vector3(0.1, 0.5, 0)), 0.3)
	m.walk(UNDER + Vector3(0.10, 0, -0.02), 164.0, 0.6)
	await _sleep(0.25)
	# (his other arm goes down in front of him with the rest of him, on its way to the bar)
	m.hand("r", func(): return [m.rig.global_transform * Vector3(-0.24, 0.62, 0.50), m.rig.global_basis * Vector3(0.15, -0.55, 0.8), m.rig.global_basis * Vector3(0.45, -0.8, -0.4), 0.35, Vector3(-0.9, -0.1, -0.3)], 0.5, Vector3(-0.06, 0, 0.05))
	m.sink(Vector3(0.03, -0.44, -0.06), 0.62)
	m.turn("pelvis", Vector3(8, 0, 0), 0.6)
	m.turn("spine", Vector3(16, 0, 0), 0.6)
	m.turn("chest", Vector3(14, 0, 9), 0.6)
	var down := Transform3D(Basis(Vector3.UP, deg_to_rad(244.0)), DOWN_1)
	(carries[1] as Kit.Thing).go(func(): return global_transform * down, 0.60)
	m.hand("l", _on_handle(false), 0.30)
	await _sleep(0.50)
	m.look(func(): return _bar.now * Vector3(0, 0.55, 0), 0.4)
	m.hand("r", func():
		var x := _bar.now
		return [x * Vector3(0, 0.70, 0) + Vector3(0, 0.024, 0), m.rig.global_basis * Vector3(0.35, -0.45, 0.8), Vector3(0, -1, 0), 0.75, Vector3(-0.9, -0.2, -0.2)], 0.55)
	await _sleep(0.12)
	Sfx.play_from("crate_land", self, DOWN_1, -10.0, 0.03, 1.3)
	# (his left hand stays on it: he leans on it as he reaches)
	m.turn("spine", Vector3(22, 0, 0), 0.5)
	m.turn("chest", Vector3(17, -8, -2), 0.5)
	await _sleep(0.46)
	Sfx.play_from("rack_grab", self, _bar.now.origin, -10.0, 0.0, 1.2)
	# Up over his head with it, and against the plate: both hands, his boots wide.
	var up := func() -> Transform3D:
		var tip := Kit.HOLE + Vector3(0.08, UP + 0.004 + float(_knock.y), 0.0)
		var to := to_local(m.rig.global_transform * Vector3(-0.21, 0, 0.36))
		to.y = UP - BAR + float(_knock.y)
		return global_transform * Transform3D(_along(to - tip, Vector3.BACK), tip)
	_knock.y = -0.22
	_bar.go(up, 0.95, Vector3(0.16, 0, -0.25))
	m.foot("l", UNDER + Vector3(-0.17, 0, -0.10), 186.0, 0.45, 0.04)
	m.sink(Vector3(0, -0.10, 0), 0.8)
	m.turn("pelvis", Vector3.ZERO, 0.8)
	m.turn("spine", Vector3(-7, 0, 0), 0.8)
	m.turn("chest", Vector3(-10, 0, 0), 0.8)
	m.hand("r", _round(m, _bar, 1.17, Vector3(0.2, 0.7, 0.65), Vector3(1.0, 0.0, 0.2), Vector3(-0.55, -0.95, -0.1)), 0.95, Vector3(-0.08, 0, 0.05))
	m.look(to_global(Kit.HOLE + Vector3(0.08, UP, -0.30)), 0.7)
	await _sleep(0.30)
	m.hand("l", _round(m, _bar, 0.88, Vector3(-0.75, 0.3, 0.4), Vector3(-0.35, 0.0, 0.9), Vector3(0.8, -0.5, 0.2)), 0.62, Vector3(-0.13, 0.02, 0.16))
	await _sleep(0.74)
	for i in 3:
		# (from his knees)
		m.sink(Vector3(0, -0.02, 0), 0.12)
		_to(_knock, "y", 0.0, 0.12)
		await _sleep(0.12)
		Sfx.play_from("hammer_metal", self, Kit.HOLE + Vector3(0, UP, 0), 2.0, 0.02, 0.78)
		_view_v += Vector3(0, 0.12, 0)
		m.jolt(Vector3(0, -0.22, 0))
		_grit(Kit.HOLE + Vector3(0.1, UP - 0.02, 0), 8)
		_to(_knock, "y", -0.13, 0.20)
		m.sink(Vector3(0, -0.13, 0), 0.22)
		await _sleep(0.30)
	# He listens, with his mouth open for all anybody knows.
	_to(_knock, "y", -0.26, 0.7)
	m.sink(Vector3(0, -0.06, 0), 0.7)
	await _sleep(0.95)
	for i in 3:
		Sfx.play_from("hammer_metal", self, Kit.HOLE + Vector3(0.1, UP + 0.2, 0.2), -3.0, 0.02, 1.05)
		_grit(Kit.HOLE + Vector3(0.12 * i - 0.1, UP - 0.02, 0.3 - 0.2 * i), 12)
		_view_v += Vector3(0, -0.08, 0)
		if i == 0:
			m.jolt(Vector3(0, -0.3, -0.15))
			m.turn("head", Vector3(-5, 0, 6), 0.25)
		await _sleep(0.42)
	m.turn("head", Vector3.ZERO, 0.5)
	await _sleep(0.35)
	# (the bar comes down in one hand: the other's for his comms)
	_spare = true
	_meanwhile([
		[0.1, func():
			_to(_knock, "y", -0.40, 0.9)
			m.hand("l", _round(m, _bar, 0.88, Vector3(-0.2, 0.7, 0.65), Vector3(-1.0, 0.0, 0.2), Vector3(0.55, -0.95, -0.1)), 0.9)
			m.sink(Vector3(0.03, -0.04, 0), 0.9)
			m.turn("chest", Vector3(-8, 0, 3), 0.9)],
		[1.1, func():
			if _spare:
				_spare = false
				_down_beside("l", 0.5)],
		[0.6, func():
			m.look(to_global(Vector3(-0.45, UP, 0.05)), 0.7)
			m.sink(Vector3(-0.03, -0.07, 0.01), 0.9)
			m.turn("chest", Vector3(-8, 6, -2), 0.9)],
		[1.5, func():
			m.look(to_global(Kit.HOLE + Vector3(0.08, UP, -0.30)), 0.7)
			m.turn("chest", Vector3(-9, 0, 0), 0.8)]])


## Rust and dust off the bottom of the lift.
func _grit(at: Vector3, n: int) -> void:
	var g := VetKit.sparks(self, at, Vector3.DOWN, n, 0.4, 0.8, Color(0.30, 0.20, 0.15))
	(g.process_material as ParticleProcessMaterial).emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	(g.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(0.18, 0.005, 0.18)


# ---------------------------------------------------------------- the two respirators

## One hangs over his left shoulder, by its strap.
func _on_shoulder() -> Transform3D:
	var m: VetLiftMan = man.pilot
	var k: Kit.Pack = packs[0] if not packs.is_empty() else null
	var off := k.off if k != null else Vector3(-0.003, 1.078, -0.06)
	return m.moved("chest") * Transform3D(Basis(Vector3.BACK, -0.06), off + Vector3(0.05, 0.02, 0.0))


## His other hand on that strap, where it comes down his chest.
func _on_strap() -> Array:
	var m: VetLiftMan = man.pilot
	var b: Basis = m.moved("chest").basis
	return [(carries[0] as Kit.Thing).now * Vector3(0.112, 0.31, 0.215) + b.z * 0.012, b * Vector3(0.80, 0.55, -0.12), b * Vector3(0.25, -0.1, -1), 0.62, Vector3(-0.7, -0.75, 0.25)]


## The other one hangs on his left arm while he has both hands on the bar.
func _on_arm() -> Transform3D:
	var m: VetLiftMan = man.pilot
	var e := m.rig.bone_pos("l_fore")
	var h := m.rig.bone_pos("l_hand")
	var way := h - e
	way.y = 0.0
	way = way.normalized() if way.length() > 0.02 else m.rig.global_basis.z.normalized()
	var b := Basis(Vector3.UP, atan2(way.x, way.z) - PI / 2) * Basis(Vector3.RIGHT, -0.40)
	return Transform3D(b, e.lerp(h, 0.45) + Vector3(0, 0.035, 0) - b * STRAP)


## Or in his hand, by its handle, and it hangs there.
func _in_left() -> Transform3D:
	var m: VetLiftMan = man.pilot
	var b := Basis(Quaternion(Vector3.DOWN, (Vector3.DOWN + _swing).normalized())) * Basis(Vector3.UP, m.rig.global_rotation.y + PI / 2)
	return Transform3D(b, m.palm("l") + Vector3(0, -0.030, 0) - b * HANDLE)


func _handle() -> Vector3:
	return (carries[1] as Kit.Thing).now * HANDLE


## His palm over that handle, his fingers round it: on the floor, or as it hangs.
func _on_handle(hangs: bool) -> Callable:
	var m: VetLiftMan = man.pilot
	return func():
		var b := m.rig.global_basis.orthonormalized()
		if hangs:
			return [m.on_him("pelvis", Vector3(0.335, 0.80, 0.03)), b * Vector3(-0.12, -1, 0.05), b * Vector3(-1, 0.1, 0), 0.95, Vector3(0.45, -0.2, -0.8)]
		return [_handle() + Vector3(0, 0.030, 0) + b.x * 0.012, b * Vector3(-0.45, -0.85, 0.1), b * Vector3(-0.8, -0.5, 0), 0.9, Vector3(0.6, 0.1, -0.7)]


## Up off the floor with it.
func _picks_up(secs: float) -> void:
	var m: VetLiftMan = man.pilot
	_hung = Vector3.INF
	m.hand("l", _on_handle(true), secs)
	(carries[1] as Kit.Thing).go(_in_left, secs * 0.6)


## What hangs in his hand swings after it.
func _tick_swing(dt: float) -> void:
	if dt <= 0.0:
		return
	var at: Vector3 = (man.pilot as VetLiftMan).palm("l")
	if _hung == Vector3.INF:
		_hung = at
		_hung_v = Vector3.ZERO
	var v := ((at - _hung) / dt).limit_length(3.0)
	var pull := v - _hung_v
	_hung = at
	_hung_v = v
	pull.y = 0.0
	_swing_v += (_swing * -26.0 - _swing_v * 3.2) * dt - pull * 0.8
	_swing = (_swing + _swing_v * dt).limit_length(0.30)
	_swing.y = 0.0


## A palm on the side of a pack, as he has it before him.
func _on_pack(i: int, s: String, high := 0.36) -> Callable:
	var m: VetLiftMan = man.pilot
	var t: Kit.Thing = carries[i]
	return func():
		var out := m.rig.global_basis.x.normalized() * (1.0 if s == "l" else -1.0)
		var x := t.now
		var wide := absf(out.dot(x.basis.x.normalized())) * 0.158 + absf(out.dot(x.basis.z.normalized())) * 0.108
		var ahead := m.rig.global_basis.z.normalized()
		return [x * Vector3(0, high, -0.115) + out * wide, (ahead * 0.85 + Vector3(0, -0.15, 0) - out * 0.2).normalized(), -out, 0.30, Vector3(0.75 if s == "l" else -0.75, -0.65, -0.25)]


func _do_kit() -> void:
	var m: VetLiftMan = man.pilot
	m.take()
	# The bar goes; he won't need it.
	if m.holds("r") and _bar.now.origin.y > 1.0:
		var lies := Transform3D(Basis(Vector3.UP, PI + 0.12) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.76, 0.016, 0.30))
		if m.holds("l"):
			_spare = false
			_down_beside("l", 0.68)
		m.sink(Vector3(0, -0.10, 0), 0.4)
		_bar.go(func(): return global_transform * lies, 0.62, Vector3(0.10, 0.10, 0))
		m.let_go("r", 0.5, 0.18)
		var noise := func():
			await _sleep(0.58)
			for i in 3:
				Sfx.play_from("hit_metal", self, lies.origin, -6.0 - 5.0 * i, 0.05, 1.5 + 0.2 * i)
				await _sleep(0.10)
		noise.call()
	if (carries[1] as Kit.Thing).now.origin.y > 0.1:
		# (if nobody asked for the knocks first)
		var down := Transform3D(Basis(Vector3.UP, deg_to_rad(244.0)), DOWN_1)
		(carries[1] as Kit.Thing).go(func(): return global_transform * down, 0.6)
		m.let_go("l", 0.5, 0.3)
	m.turn("chest", Vector3.ZERO, 0.5)
	m.look(to_global(DOWN_0 + Vector3(0, 0.3, 0)), 0.5)
	m.walk(Vector3(-0.12, 0, 0.24), 268.0, 0.85)
	await _sleep(0.40)
	var t: Kit.Thing = carries[0]
	# His hand under the strap, the shoulder down and out of it, and round with it.
	m.hand("r", _on_strap, 0.45, Vector3(0, 0, 0.06))
	await _sleep(0.46)
	m.turn("chest", Vector3(10, 14, 14), 0.5)
	m.sink(Vector3(0, -0.07, 0), 0.5)
	await _sleep(0.30)
	Sfx.play_from("job_cloth", self, m.rig.position + Vector3(0, 1.4, 0), -6.0)
	var held := func(): return m.rig.global_transform * Transform3D(Basis(Vector3.UP, 0.20) * Basis(Vector3.RIGHT, -0.08), Vector3(0.02, 0.76, 0.46))
	t.go(held, 1.05, Vector3(0.36, 0.02, 0.0))
	_to(packs[0], "drape", 0.0, 0.7)
	_to(packs[0], "tuck", 1.0, 0.9)
	_to(packs[0].fold, "l", 1.0, 0.9)
	m.hand("l", _on_pack(0, "l"), 0.90, Vector3(0.08, 0, 0))
	m.hand("r", _on_pack(0, "r"), 1.10, Vector3(0, 0.02, 0.06))
	m.turn("chest", Vector3(12, -6, 0), 0.95)
	await _sleep(1.04)
	var rest := Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)), DOWN_0)
	t.go(func(): return global_transform * rest, 0.78, Vector3(0, 0.05, 0))
	m.sink(Vector3(0, -0.40, -0.10), 0.78)
	m.turn("chest", Vector3(24, 6, 0), 0.75)
	m.turn("spine", Vector3(20, 0, 0), 0.75)
	m.turn("pelvis", Vector3(8, 0, 0), 0.75)
	await _sleep(0.78)
	Sfx.play_from("crate_land", self, rest.origin, -11.0, 0.03, 1.3)
	await _sleep(0.12)
	m.sink(Vector3.ZERO, 0.65)
	for k in ["chest", "spine", "pelvis"]:
		m.turn(k, Vector3.ZERO, 0.65)
	for s in ["l", "r"]:
		m.let_go(s, 0.85, 0.0 if s == "l" else 0.08)
	m.look(to_global(Kit.HOLE + Vector3(0, UP, 0)), 0.6)
	await _sleep(0.5)


# ---------------------------------------------------------------- the cutter

func _tip_at() -> Vector3:
	var a: float = 0.55 + float(_tip.sweep)
	return Kit.HOLE + Vector3(cos(a) * Kit.SMALL, UP + 0.006 + float(_tip.y), sin(a) * Kit.SMALL)


## The cutter under the plate: its nozzle at the cut, the end of it before his
## chest, and that goes round too, a smaller round.
func _at_work() -> Transform3D:
	var m: VetLiftMan = man.pilot
	var tip := _tip_at()
	var to := to_local(m.rig.global_transform * Vector3(-0.10, 0, 0.37))
	to += (Vector3(tip.x, 0, tip.z) - Kit.HOLE) * 0.35
	to.y = 1.37 + float(_tip.y) * 0.8
	var y := (tip - to).normalized()
	return global_transform * Transform3D(_along(y, Vector3.BACK), tip - y * LANCE)


func _do_cutter() -> void:
	var m: VetLiftMan = man.pilot
	m.take()
	# (if nobody asked for the kit first)
	if (carries[0] as Kit.Thing).now.origin.y > 0.4:
		await _do_kit()
	m.walk(CUT_AT, 178.0, 0.8)
	m.look(func(): return m.on_him("pelvis", Vector3(-0.18, 1.0, 0.2)), 0.4)
	m.hand("r", func(): return [m.on_him("pelvis", Vector3(-0.185, 0.985, 0.03)), m.way_on_him("pelvis", Vector3(0.1, -0.8, 0.5)), m.way_on_him("pelvis", Vector3(1, 0, 0.1)), 0.5, Vector3(-0.8, -0.1, -0.5)], 0.6, Vector3(-0.06, 0.03, 0.03))
	await _sleep(0.65)
	Sfx.play_from("rack_grab", self, m.rig.position + Vector3(0, 1, 0), -9.0, 0.0, 1.3)
	_tool.now = _in_hand()
	_tool.aim = _in_hand
	_tool._t = 1.0
	_tool.node.visible = true
	_long.k = 0.0
	# Out in front of him; the lance slides out of the grip.
	m.hand("r", func(): return [m.on_him("chest", Vector3(-0.08, 1.12, 0.36)), m.rig.global_basis * Vector3(0.75, 0.1, 0.6), m.rig.global_basis * Vector3(0.5, 0, -0.8), 0.8, Vector3(-0.9, -0.5, 0)], 0.5, Vector3(-0.03, 0.02, 0.05))
	m.look(func(): return _tool.now * Vector3(0, 0.3, 0), 0.4)
	await _sleep(0.5)
	_to(_long, "k", 1.0, 0.22)
	Sfx.play_from("shell_in", self, m.rig.position + Vector3(0, 1.2, 0), -3.0, 0.0, 1.2)
	await _sleep(0.32)
	# Up with it, both hands, his boots apart and his elbows in under it.
	_tip.y = -0.22
	_tool.go(_at_work, 0.85, Vector3(0, 0, -0.10))
	m.hand("r", _round(m, _tool, 0.05, Vector3(0.2, 0.7, 0.65), Vector3(1.0, 0.0, 0.2), Vector3(-0.55, -0.95, -0.1), 0.030), 0.85)
	m.hand("l", _round(m, _tool, 0.31, Vector3(-0.2, 0.7, 0.65), Vector3(-1.0, 0.0, 0.2), Vector3(0.55, -0.95, -0.1), 0.030), 0.85, Vector3(0.03, 0, 0.05))
	m.look(func(): return to_global(_tip_at()), 0.6)
	m.turn("chest", Vector3(-8, 0, 0), 0.8)
	m.sink(Vector3(0, -0.11, 0), 0.8)
	m.foot("l", CUT_AT + Vector3(-0.20, 0, -0.12), 190.0, 0.45, 0.04)
	await _sleep(0.46)
	m.foot("r", CUT_AT + Vector3(0.18, 0, 0.12), 158.0, 0.35, 0.04)
	await _sleep(0.36)
	_to(_tip, "y", -0.035, 0.30)
	await _sleep(0.32)
	# A spark. A spark. There.
	for i in 2:
		_tip.on = 0.6
		VetKit.sparks(self, _tip_at(), Vector3(0, -1, 0), 14, 1.8, 0.4)
		Sfx.play_from("ion_crackle", self, _tip_at(), -10.0, 0.05, 1.6)
		_to(_tip, "on", 0.0, 0.09)
		await _sleep(0.22)
	_light_it()
	m.restless = 0.0
	m.shiver = 0.0016
	m.jolt(Vector3(0, -0.22, -0.1))
	# He leans up into it.
	m.sink(Vector3(0, -0.07, 0.02), 0.5)
	_works_round()
	await _sleep(1.1)


## His face out of the sparks, a step round with the cut, and down on his knees
## a bit and up again as he shifts his grip.
func _works_round() -> void:
	var m: VetLiftMan = man.pilot
	await _sleep(1.0)
	m.turn("head", Vector3(5, 9, 5), 0.5)
	m.look(func(): return to_global(_tip_at() + Vector3(0.12, -0.10, -0.10)), 0.6)
	var round := 0
	while is_inside_tree() and float(_tip.on) > 0.5:
		await _sleep(0.55)
		round = mini(round + 1, 5)
		m.walk(CUT_AT + Vector3(0.05 * round, 0, -0.045 * round), 178.0 + 13.0 * round, 0.9)
		m.sink(Vector3(0.02, -0.12, 0.0), 0.45)
		m.turn("chest", Vector3(-6, 0, -4), 0.6)
		await _sleep(0.75)
		m.sink(Vector3(0, -0.07, 0.02), 0.6)
		m.turn("chest", Vector3(-9, 0, 3), 0.7)
		await _sleep(0.5)
		if round >= 5:
			return


func _in_hand() -> Transform3D:
	var m: VetLiftMan = man.pilot
	var l: Basis = m.seen.get("r_lie", Basis.IDENTITY)
	# (across his palm, the nozzle's end at his thumb)
	return Transform3D(Basis(l.z, l.x, l.y), m.palm("r") - l.y * 0.028 - l.x * 0.12)


func _light_it() -> void:
	_to(_tip, "on", 1.0, 0.10)
	_cuts = true
	_spark = VetKit.spark_jet(self, _tip_at(), Vector3(-0.15, -1, 0.1), 130, 2.1, 0.85)
	(_spark.process_material as ParticleProcessMaterial).spread = 62.0
	_star = VetKit.star(self, _tip_at(), 0.95, Color("cfe4ff"))
	_hum = Sfx.loop_at("torch_open", _spark, -5.0, 3.0, 20.0)
	Sfx.play_from("torch_strike", self, _tip_at(), 0.0, 0.04, 1.1, -3.0)


func _tick_torch(delta: float) -> void:
	var on: float = _tip.on
	if _cuts:
		# (steel doesn't cut evenly)
		_tip.sweep = minf(float(_tip.sweep) + delta * (0.30 + 0.10 * sin(now * 1.7) + 0.06 * sin(now * 4.3)), 5.6)
	_torch.visible = on > 0.01
	_torch_warm.visible = on > 0.01
	if not _torch.visible:
		return
	var spit := 0.80 + 0.20 * sin(now * 61.0) * sin(now * 37.0 + 1.0)
	var at := _tip_at()
	_torch.position = at + Vector3(-0.05, -0.15, -0.05)
	_torch.light_energy = 6.0 * on * spit
	_torch_warm.position = at + Vector3(0, -0.5, -0.4)
	_torch_warm.light_energy = 0.7 * on * spit
	if _star != null:
		_star.position = at - Vector3(0, 0.02, 0)
		(_star.material_override as ShaderMaterial).set_shader_parameter("power", on * spit)
		_spark.position = at
		_plate.set_shader_parameter("sweep", maxf(0.02, _tip.sweep))
