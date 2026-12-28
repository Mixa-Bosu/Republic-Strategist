class_name ColdComms
extends Node3D
## The regiment channels on the crew bank, when the first of the five projectors
## wakes up (story/cold/one.txt, scripts/live/places/ship.gd):
##
##   [place ship command comms]   the projectors nobody is on yet are dark, on
##                        the others their commanders stand
##   [do channels wake]   a hum, a flicker, and there's Commander Bulwark, small
##                        and blue. He doesn't know: he's polishing a gun
##                        barrel.                                 [wait_cue channels]
##   [do channels wave]   he waves somebody over who isn't in the picture
##
## Marks: comm_chime comm_chime_2 comm_in comm_you comm_you_2 comm_you_3, and what one looks
## at: pad_1..pad_5 (over each projector, the first on your left).
## Cameras: comms (along the row, both of you beyond it), comms_close.

const REG := "38"
const SIZE := 0.2                   # a man of 1.8 m is 36 cm high here
const UP := 0.036                   # the glass of a projector over its foot
const FACES := 34.0                 # he stands half turned to the light, behind the barrel
const AT := Vector3(-0.13, 0, -0.16)
const BAR_Y := 1.09                 # the barrel: how high its middle is, how thick
const BAR_R := 0.085
const OUT := 0.47                   # ... and how far before him
const FLICKS := [[0.62, 0.70, 0.5], [0.92, 1.04, 0.7], [1.22, 1.26, 0.35]]     # it catches, and loses him again
const ON := 1.40                    # ... and has him
const WAVES := 3.6                  # so long he waves

var ship: LivePlace
var since := -1.0                   # seconds since the hum began
var _pads: Array = []
var _lids: Array = []               # what makes a dark one dark
var _set: Node3D
var _rig: TrooperRig
var _paint: ShaderMaterial
var _beam: ShaderMaterial
var _rag: Node3D
var _lamp: OmniLight3D
var _told := false
var _clock := 0.0
var _left := 0.0                    # he waves for so much longer
var _off := 0.0                     # how far his right hand is off the barrel


## The one of this ship. Made as she is built (ship.gd), for _make to have a say
## in whether you are there.
static func of(place: LivePlace) -> ColdComms:
	var it := place.get_node_or_null("ColdComms") as ColdComms
	if it == null:
		it = ColdComms.new()
		it.name = "ColdComms"
		it.ship = place
		place.add_child(it)
		it._make()
	return it


func cue(what: String) -> void:
	match what:
		"wake":
			since = 0.0
			Sfx.loop_at("holo_hum", _pads[0], -20.0, 1.6, 12.0)
			Sfx.play_from("charge_beep", self, _set.global_position, -17.0, 0.0, 0.7, -14.0)
		"wave":
			_left = WAVES


# ================================================================ what is there

func _make() -> void:
	process_priority = 60           # (after his clips have run)
	# (Cold's cast has nobody for "you": in here you are yourself.)
	if ship.stage != null and ship.stage.names.has("you") and ship.stage.names["you"] == null:
		ship.stage.names.erase("you")
	_pads = ship.info.channel_pads
	var lit := Contacts.ORDER.filter(func(r): return r != REG and Contacts.open(r) and not Contacts.silent(r))
	for i in _pads.size():
		var pad: Node3D = _pads[i]
		var here := pad.global_position
		ship.marks["pad_%d" % (i + 1)] = Transform3D(Basis.IDENTITY, here + Vector3(0, 0.27, 0))
		if Contacts.ORDER[i] in lit:
			var man := RoomScreens.holo_man(Cast.look_of(Contacts.who(Contacts.ORDER[i])), SIZE)
			man.position.y = UP
			pad.add_child(man)
			_lids.append(null)
			continue
		var lid := _disc(0.088, 0.088, 0.006, _dark())
		lid.position.y = UP + 0.002
		var rim := MeshInstance3D.new()          # (a dark one still shows where it is)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.086
		ring.outer_radius = 0.093
		ring.rings = 28
		ring.ring_segments = 6
		rim.mesh = ring
		rim.material_override = RoomDressing._emit(Color(0.45, 0.62, 0.8), 0.42)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.add_child(rim)
		pad.add_child(lid)
		_lids.append(lid)
	for e in [["comm_chime", Vector3(-7.10, 0, 1.22), 98.0], ["comm_chime_2", Vector3(-7.22, 0, 1.76), -128.0],
			["comm_in", Vector3(-4.3, 0, -0.15), -78.0], ["comm_you", Vector3(-5.55, 0, 0.42), -75.0], ["comm_you_2", Vector3(-6.38, 0, 0.46), -70.0], ["comm_you_3", Vector3(-6.92, 0, 0.70), -72.0]]:
		ship.marks[e[0]] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[2]))), e[1])
	ship.marks["comm_both"] = Transform3D(Basis.IDENTITY, Vector3(-7.75, 1.42, 1.12))       # him and the row, for your eyes
	ship.marks["comm_row"] = Transform3D(Basis.IDENTITY, Vector3(-7.95, 1.30, 0.82))
	ship.camera("comms", Vector3(-6.75, 1.86, -1.05), Vector3(-7.38, 1.22, 1.25), 52.0)
	ship.camera("comms_close", Vector3(-7.0, 1.5, 0.75), Vector3(-8.0, 1.2, 1.12), 34.0)
	_bulwark()
	_show(0.0)
	ship.warm(_set.global_position + Vector3(0.9, 0.35, 0), _set.global_position + Vector3(0, 0.18, 0), func(): _show(_now()))


func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.17, 0.24)
	m.metallic = 0.3
	m.roughness = 0.18
	return m


func _disc(top: float, foot: float, high: float, mat: Material, capped := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = foot
	c.height = high
	c.radial_segments = 28
	c.cap_top = capped
	c.cap_bottom = capped
	m.mesh = c
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The hologram's own paint, with an edge: what is farther from the middle than
## the light reaches fades out, and it can grow up out of the glass.
static func _holo() -> ShaderMaterial:
	var code := RoomScreens.HOLO_SHADER
	code = code.replace("uniform float strength = 0.7;", "uniform float strength = 0.7;\nuniform vec3 mid;\nuniform float wide = 0.11;\nuniform float top = 1.0;")
	code = code.replace("* flick * drop * strength;", "* flick * drop * strength * smoothstep(wide, wide * 0.72, length(wp.xz - mid.xz)) * smoothstep(top, top - 0.015, wp.y);\n\tALBEDO += tint.rgb * 0.8 * strength * smoothstep(0.012, 0.0, abs(wp.y - top));")
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m


## He, the barrel he is at and his rag, a man's size inside a frame that makes
## them small. +z of it looks out at the room.
func _bulwark() -> void:
	var pad: Node3D = _pads[0]
	_paint = _holo()
	_paint.set_shader_parameter("mid", pad.global_position)
	_paint.set_shader_parameter("wide", 0.18)
	_beam = ShaderMaterial.new()
	_beam.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
	_set = Node3D.new()
	_set.name = "Bulwark"
	pad.add_child(_set)
	_set.position.y = UP
	_set.rotation.y = PI
	var cone := _disc(0.145, 0.086, 0.085, _beam, false)
	cone.position.y = UP + 0.045
	pad.add_child(cone)
	var small := Node3D.new()
	small.scale = Vector3.ONE * SIZE
	_set.add_child(small)
	_rig = TrooperRig.create(1.8, Color.WHITE, Cast.look_of("bulwark"), false)
	_rig.anim_set = "hub"
	_rig.anim = "gest/idle_neutral"
	_rig.position = AT
	_rig.rotation.y = deg_to_rad(FACES)
	_rig.hinged = {"l": true, "r": true}
	small.add_child(_rig)
	# The barrel comes in from the side, out of a tank nobody sees: its muzzle is
	# on this side of him.
	var fwd := Vector3(sin(deg_to_rad(FACES)), 0, cos(deg_to_rad(FACES)))
	var bar := Node3D.new()
	bar.name = "Barrel"
	bar.position = AT + fwd * OUT + Vector3(0, BAR_Y, 0)
	bar.rotation.y = deg_to_rad(FACES)
	small.add_child(bar)
	for e in [[1.5, BAR_R, 0.34], [0.30, BAR_R * 1.42, -0.52], [0.035, BAR_R * 1.6, -0.36], [0.035, BAR_R * 1.6, -0.68]]:
		var m := _disc(e[1], e[1], e[0], _paint)
		m.rotation.z = PI / 2.0
		m.position.x = e[2]
		bar.add_child(m)
	_rag = Node3D.new()
	bar.add_child(_rag)
	var cloth := _cloth()
	cloth.material_override = _paint
	_rag.add_child(cloth)
	for g: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.extra_cull_margin = 2.0
		if g.mesh != null:
			for k in g.mesh.get_surface_count():
				g.set_surface_override_material(k, _paint)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(0.42, 0.72, 1.0)
	_lamp.omni_range = 1.7
	_lamp.position = Vector3(0, 0.34, -0.16)
	pad.add_child(_lamp)
	LiveStage.show_up(pad)


## His rag, laid over the barrel, its two ends hanging.
func _cloth() -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round := 9
	var along := 5
	var at := func(i: int, j: int) -> Vector3:
		var a := lerpf(-1.9, 1.9, float(i) / round)
		var x := (float(j) / along - 0.5) * (0.21 + 0.03 * sin(i * 1.7))
		var r := BAR_R + 0.012 + 0.008 * sin(i * 2.3 + j * 1.9) + 0.03 * maxf(0.0, absf(a) - 1.3)
		return Vector3(x, cos(a) * r, sin(a) * r)
	for i in round:
		for j in along:
			for q in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
				s.add_vertex(at.call(i + q[0], j + q[1]))
	s.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = s.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


# ================================================================ and what happens

## How well he is there, 0 to 1.
func _now() -> float:
	if since < 0.0:
		return 0.0
	for f in FLICKS:
		if since >= f[0] and since < f[1]:
			return f[2]
	if since < ON:
		return 0.0
	var t := since - ON
	return smoothstep(0.0, 0.5, t) * (1.0 - 0.35 * exp(-t * 2.2) * absf(sin(t * 31.0)))


func _show(k: float) -> void:
	_set.visible = k > 0.01
	_paint.set_shader_parameter("strength", 0.98 * k)
	_beam.set_shader_parameter("strength", 0.5 * k + (0.06 if since >= 0.0 else 0.0))
	var foot := _set.global_position.y
	_paint.set_shader_parameter("top", foot + lerpf(0.02, 0.44, smoothstep(0.0, 0.8, since - ON) if since >= ON else k))
	_lamp.light_energy = 0.85 * k
	if _lids[0] != null:
		(_lids[0] as Node3D).visible = k < 0.3


func _process(delta: float) -> void:
	if _rig == null or not is_visible_in_tree():
		return
	_clock += delta
	if since >= 0.0:
		since += delta
		if since >= ON and not _told:
			_told = true
			Sfx.play_from("holo_on", self, _set.global_position, -13.0, 0.0, 1.12, -10.0)
			ship.done.emit("channels")
		_show(_now())
	if _set.visible:
		_works(delta)


## He rubs the barrel in long strokes, leaning into it, or takes his hand off it
## and waves.
func _works(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_off = move_toward(_off, 1.0 if _left > 0.0 else 0.0, delta / 0.75)
	var w := smoothstep(0.0, 1.0, _off)
	var on := 1.0 - w
	var bar := _rag.get_parent() as Node3D
	var u := bar.global_basis.orthonormalized()
	var t := _clock * 4.3
	# (no further to his left than his right arm goes with a bend in it)
	var there := -0.05 + (0.15 * sin(t) + 0.04 * sin(_clock * 1.1)) * on
	_rag.position.x = lerpf(_rag.position.x, there, 1.0 - exp(-12.0 * delta))
	_rag.rotation.x = 0.16 * sin(t + 0.6) * on
	# (whom he waves at stands off to his right)
	_rig.nudge("spine", 9.0 * on, 5.0 * sin(t) * on - 8.0 * w)
	_rig.nudge("chest", 8.0 * on, 5.0 * sin(t - 0.3) * on - 10.0 * w)
	_rig.nudge("head", 16.0 * on - 4.0 * w, 6.0 * sin(t - 0.5) * on - 34.0 * w)
	var rubs := _rag.global_position + u.y * (BAR_R + 0.03) * SIZE
	var swing := sin(_clock * 7.4) * smoothstep(0.6, 1.0, _off)
	var up := bar.to_global(Vector3(-0.43 + 0.12 * swing, 0.48 - 0.03 * swing * swing, -0.31))
	var at := rubs.lerp(up, w) + (u.z * 0.05 - u.x * 0.05) * SIZE * sin(w * PI)
	var tips := (u.z + u.x * 0.35).normalized().slerp((u.y + u.x * 0.5 * swing - u.x * 0.1).normalized(), w)
	var palm := (-u.y).slerp((u.z - u.x * 0.55).normalized(), w)
	_rig.lay_hand("r", at, tips, palm, Vector3(-0.9 + 0.5 * w, 0.1 - 1.1 * w, -0.55 + 0.40 * w), lerpf(0.22, 0.05, w))     # (waving, his elbow hangs under his hand)
	var l := bar.global_position + u.x * 0.40 * SIZE + u.y * (BAR_R + 0.018) * SIZE
	_rig.lay_hand("l", l, (u.z - u.x * 0.25).normalized(), -u.y, Vector3.ZERO, 0.3)
