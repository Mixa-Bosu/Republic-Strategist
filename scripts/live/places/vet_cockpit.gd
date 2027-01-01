extends VetPlace
## The flight deck of the shuttle, you in the second seat.
##
##   [place vet_cockpit blockade]   Scene 7: ninety seconds under a row of Separatist ships
##   [do ships]                     they start to slide over the glass, one after another (until clear)
##   [do lamp red] [do lamp green]  the comms lamp: the droid waits, the droid is happy. [do lamp off]
##   [do clear]                     out from under the last one (done, 11 s)
##   [do planet]                    down through the air, and there's the city (done, 17 s)
##
##   [place vet_cockpit home]       Scene 21: space again, and quiet
##   [do voice]                     the noise on the radio thins out (4 s)
##   [do page]                      he turns to page forty-one (done, 4 s)
##   [do mixoo]                     she comes into view, and grows (done, 14 s)
##   [do land]                      in through her mouth, slowly, and down (done, 26 s)
##
##   [place vet_cockpit flight]     only the deck and the man in the left seat: VetFlight brings the rest
##
## The deck never moves in this place: you sit on a mark. What she does, the
## world outside does the other way round (`_out`).

const SHIP_LAYER := 2                         # what is out in the sun
const SEES := 26000.0
const NEAREST := 0.15                          # and nothing nearer than this: with less, what is kilometres off flickers through itself
const LANE := 58.0                            # metres a second they slide by
const BOOK_AT := 0.62                         # where on his thighs the book lies (0 hip, 1 knee), how high, how far tipped to him
const BOOK_UP := 0.115
const BOOK_TIP := 10.0
## The way home: where she comes to stand (her own origin), how far off she begins,
## how near she is when [do mixoo] is done, and the pace she comes in at.
const HOME := Vector3(0, 0, -6000)
const MIXOO := 330.0
const MIXOO_AT := Vector3(0, 26, -14)
const FAR := 3600.0
const NEAR := 250.0
const SLOW := 17.0
const MIXOO_SECS := 14.0
const LAND_SECS := 26.0
const LAND_IN := 20.0                         # over her place
const TOUCH := 22.6
const FALLS_AT := 11.0
const PAGE_SECS := 3.5
## Down to the city: when the air is white, and how long it all takes.
const AIR := 9.2
const PLANET_SECS := 17.0
const DROPS := 2.8                            # drop_in
const HULLS := "shader_type spatial; render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled; uniform sampler2D g : source_color, repeat_enable, filter_linear_mipmap_anisotropic; uniform mat4 inv; uniform float plate = 24.0; varying vec3 p; varying vec3 n; void vertex() { p = VERTEX * mat3(vec3(length(MODEL_MATRIX[0]), 0.0, 0.0), vec3(0.0, length(MODEL_MATRIX[1]), 0.0), vec3(0.0, 0.0, length(MODEL_MATRIX[2]))); n = NORMAL; } void fragment() { vec3 w = pow(abs(normalize(n)), vec3(8.0)); w /= w.x + w.y + w.z; vec2 q = w.x > 0.5 ? p.zy : (w.y > 0.5 ? p.zx : p.xy); vec2 s = vec2(plate, plate * 0.40); float row = floor(q.y / s.y); q.x += row * s.x * 0.37; vec2 f = abs(fract(q / s) - 0.5) * s; vec2 px = fwidth(q) + 0.02; vec2 l = smoothstep(s * 0.5 - px * 1.0 - 0.06, s * 0.5 - px * 0.2 - 0.03, f); float line = max(l.x, l.y); float id = fract(sin(dot(floor(q / s), vec2(12.98, 78.23))) * 43758.5); vec2 e = s * 0.5 - f; vec2 r = abs(fract(q / 1.5) - 0.5) * 1.5; float near = smoothstep(0.9, 0.25, max(px.x, px.y)); float rv = 0.0; if (e.y < 1.1) rv = smoothstep(0.24, 0.12, length(vec2(r.x, e.y - 0.65))); if (e.x < 1.1) rv = max(rv, smoothstep(0.24, 0.12, length(vec2(r.y, e.x - 0.65)))); float a = dot(texture(g, p.zy / 31.0).rgb * w.x + texture(g, p.xz / 31.0).rgb * w.y + texture(g, p.xy / 31.0).rgb * w.z, vec3(0.333)); float m = dot(textureLod(g, vec2(0.5), 10.0).rgb, vec3(0.333)); vec3 c = vec3(0.90, 0.88, 0.86) * mix(1.0, clamp(a / m, 0.3, 1.1), 0.75) * mix(0.90, 1.0, id); c *= 1.0 - 0.26 * line; c *= 1.0 - 0.55 * rv * near; ALBEDO = c; }"

var mode := "blockade"
var cab: VetCockpitKit
var man: PilotSeat                            # whoever flies
var sun: DirectionalLight3D
var beam: DirectionalLight3D                  # the same sun, in here
var fly := {"pos": Vector3.ZERO, "rot": Vector3.ZERO}     # where she is and how she lies (pitch, yaw, roll in degrees)
var trim := {"roll": 0.0, "pitch": 0.0, "gas": 0.35}      # what his hands do
var _out: Node3D                              # all that is outside
var _t := 0.0
var _row: Array = []                          # the ships of the row: {node, at, half, y, z, go}
var _far: Array = []
var _sliding := 0.0
var _slide := false
var _next := 0
var _shade := 0.0                             # how much of the sun a ship is taking
var _lamp := {"kind": "off", "k": 0.0}
var _bulb: OmniLight3D
var dome: Node3D                              # a sky that is a ball round her (the planet's night)
var _wide := 1.0                              # and how much bigger than it was made
var _run := {}                                # the cue that is running -> seconds
var _planet: PlanetGlobe
var _city: Node3D
var _leans: Array = []
var _leaves: Array = []
var _hands: Hands
var _leaf: Leaf
var _glow: OmniLight3D
var _mixoo: Node3D
var _bay: Node3D
var _leaf_doors: Array = []
var _noise: AudioStreamPlayer
var _told := {}
var _dropped := false
var _carry = null                             # the book in his hand (Transform3D in the deck's space), or null
var bump := 0.0                               # his back, thrown about (degrees)
var lie_over := Vector2.ZERO                  # and leaning over: to his right, forward
var _from := {}                               # how she lay when she went down
var _go := 0.0
var _eye: Camera3D                            # the scene's camera sees 400 m: in here it's asked for more
var _eye_far := 0.0
var _eye_near := 0.0
var _spark_in := 1.8
var _dim := 0.0
var _bit: Node3D
var _hum: AudioStreamPlayer
var _low: AudioStreamPlayer
var _haze: MeshInstance3D
var _shake := 0.0
var book: Node3D                              # on his knees (home, flight)
var bow := 0.0                                # how far he is bent forward (degrees)
var heed := Vector2.ZERO                      # where he looks: degrees to his left, and down
var _heed := Vector3.ZERO                     # (what's come of both of them: they have weight)
var _heed_v := Vector3.ZERO


func build(args: Array) -> void:
	mode = String(args[0]) if args.size() > 0 else "blockade"
	cab = VetCockpitKit.make(self)
	light = cab
	_out = Node3D.new()
	_out.name = "Outside"
	add_child(_out)
	# You are sat down: this mark lies that much under the deck.
	mark("seat_you", VetCockpitKit.EYE - Vector3(0, HubWalk.EYE, 0), 180.0)
	mark("eye_you", VetCockpitKit.EYE, 180.0)             # [view seat eye_you]: where your eyes really are
	marks["start"] = marks["seat_you"]
	start = "start"
	mark("pilot", VetCockpitKit.SEAT + Vector3(-VetCockpitKit.HALF, 0, 0), 180.0)
	mark("mate", (marks["pilot"] as Transform3D).origin, 180.0)
	mark("first", Vector3(-0.02, VetCockpitKit.FLOOR, -6.73), 180.0)
	mark("second", Vector3(-0.72, VetCockpitKit.FLOOR, -6.60), 175.0)
	mark("ahead", VetCockpitKit.EYE + Vector3(-0.3, -0.1, -8.0), 180.0)       # (through the glass, to look at)
	var all := AABB(Vector3(-3, 0, -12), Vector3(6, 8, 14))
	camera("dash", Vector3(0.30, 4.80, -8.52), Vector3(-0.36, 4.36, -6.9), 66.0, all)
	camera("behind", Vector3(0.62, 4.98, -6.16), Vector3(-0.35, 4.42, -8.6), 72.0)
	camera("outside", Vector3(12, 5.5, 25), Vector3(-3, 9.5, -40), 58.0)
	for s in ["l", "r"]:
		for k in ["Over1", "Over2", "Over4", "Dash2", "Dash5", "Side1", "Side4"]:
			cab.of(s).key(k, 1.0)
	_bulb = OmniLight3D.new()
	_bulb.position = Vector3(0.0, 4.62, -8.02)
	_bulb.omni_range = 1.7
	_bulb.light_energy = 0.0
	_bulb.light_specular = 0.1
	cab.add_child(_bulb)
	match mode:
		"home": _home()
		"flight": _flight()
		_: _blockade()
	cab.sit_you()


## Your own body is in the other seat (VetCockpitKit.sit_you): what your own
## eyes see of it, or all of you for a camera in here.
func _your_seat() -> void:
	if cab.yours == null or not is_instance_valid(cab.yours) or not is_instance_valid(cab.yours.rig):
		return
	var on := stage as LiveStage if stage != null and is_instance_valid(stage) else null
	var eyes := on == null or on.view != "room"
	if eyes != cab.through_eyes:
		cab.your_eyes(eyes)
	if on != null and on.me != null and is_instance_valid(on.me.rig):
		on.me.rig.visible = false      # (the one the scene moves would stand up to his belt in the seat)


## Whoever looks out of here has to see a planet.
func _see_far() -> void:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or c == _eye and c.far >= SEES:
		return
	if c != _eye:
		_eye = c
		_eye_far = c.far
		_eye_near = c.near
	c.far = maxf(c.far, SEES)
	c.near = maxf(c.near, NEAREST)


func _exit_tree() -> void:
	if is_instance_valid(_eye) and _eye_far > 0.0:
		_eye.far = _eye_far
		_eye.near = _eye_near
	for p in [_hum, _low, _noise]:
		if is_instance_valid(p):
			p.queue_free()


# ================================================================ scene 7

func _blockade() -> void:
	cab.hull()
	var flier := person("pilot", "pilot", {"flour": 0.25, "bare": true})
	man = cab.sit("l", flier, false, true)
	# One between the seats, one over the pilot's far shoulder.
	var a := person("first", "first", {"flour": 0.4})
	var b := person("second", "second", {"flour": 0.4})
	a.play_anim("gest/idle_neutral", 0.0, 0.1)
	b.play_anim("gest/weight_shift", 0.0, 0.5)
	# Their hands over the shoulders of the seats; the second man leans on his leg with the other.
	var over := Vector3(0, 0.17, -0.985)           # (the heel of it behind, his fingers over the top)
	var down := Vector3(0, -0.985, -0.17)
	_leans = [cab.lean(a, marks["first"].origin, 180.0, 36.0, {"r": [Vector3(0.285, 4.654, -7.222), over, down, Vector3(-0.7, -0.7, -0.3), 0.68], "l": [Vector3(-0.285, 4.654, -7.222), over, down, Vector3(0.7, -0.7, -0.3), 0.68]}),
		cab.lean(b, marks["second"].origin, 175.0, 38.0, {"r": [Vector3(-0.690, 4.654, -7.222), over, down, Vector3(-0.7, -0.7, -0.3), 0.68], "l": "thigh"})]
	# ---- outside
	var sky := SpaceSkies.pick(Veteran.WORLD)
	CineKit.space_sky(env, sky, float(SpaceSkies.SKIES[sky].energy) * 0.55, 205.0)
	env.ambient_light_color = Color("4a5c7c")
	env.ambient_light_energy = 0.75
	var way := Vector3(0.62, 0.62, 0.42).normalized()
	sun = _sun(way, 2.3, SHIP_LAYER)
	beam = _sun(way, 0.85, ShuttleCockpit.CABIN)
	_planet = PlanetGlobe.make(Veteran.WORLD, 5200.0, Vector3(0.05, 0.62, 0.9), way, 4)
	_planet.position = Vector3(600, -5000, -7600)
	_out.add_child(_planet)
	for i in 3:
		_row.append(_hulk("munificent", i))
		(_row[i].node as Node3D).visible = false
	for e in [["munificent", Vector3(-1500, -130, -2600), 74.0], ["munificent", Vector3(900, 40, -3300), 96.0], ["recusant", Vector3(-3300, 330, -5200), 60.0], ["lucrehulk", Vector3(2600, 520, -7800), 20.0]]:
		var s := _ship(e[0], e[1], e[2])
		_far.append([s, e[1], 6.0 + 3.0 * _far.size()])
	_slip(0, -330.0)
	_haze = _sheet()
	_hum = Sfx.loop("room_cockpit", self, -13.0)
	_low = Sfx.loop("engine_deep", self, -19.0)
	trim.gas = 0.3


func _sun(way: Vector3, power: float, layer: int) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	add_child(l)
	l.look_at_from_position(way, Vector3.ZERO)
	l.light_color = Color("fff1dd")
	l.light_energy = power
	l.light_cull_mask = layer
	l.shadow_enabled = layer != SHIP_LAYER
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 6.0
	l.shadow_bias = 0.02
	return l


func _ship(kind: String, at: Vector3, yaw: float) -> Node3D:
	var s := CineKit.ship(kind, CineKit.info(kind).metres, true, true)
	_out.add_child(s)
	s.position = at
	s.rotation_degrees.y = yaw
	if kind in ["lucrehulk"]:
		ShipSkin.dress(s, kind, CineKit.info(kind).metres)
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		m.layers = SHIP_LAYER
		if kind == "munificent" and not m.get_parent().name.begins_with("engine") and not String(m.get_parent().name).begins_with("lamps"):
			m.material_overlay = CineKit.shader_mat(HULLS, {"g": load(VetKit.GRIME)})
	return s


func _hulk(kind: String, i: int) -> Dictionary:
	var s := _ship(kind, Vector3(0, 0, -200000), -90.0)
	return {"node": s, "x": -99999.0, "y": 0.0, "z": 0.0, "yaw": 0.0, "i": i}


## The next ship of the row comes in from the left, its bow at `x`. (She herself
## creeps some 110 m on while it goes by, and its bridge hangs low: it has to pass well ahead.)
func _slip(i: int, x: float) -> void:
	var how: Array = [[142.0, -190.0, 5.0], [168.0, -235.0, -6.0], [134.0, -205.0, 9.0], [156.0, -210.0, -2.0], [176.0, -180.0, 6.0]][_next % 5]
	_next += 1
	var r: Dictionary = _row[i]
	r.x = x - 412.0
	r.y = how[0]
	r.z = how[1] + (fly.pos as Vector3).z
	r.yaw = how[2]
	(r.node as Node3D).visible = true
	(r.node as Node3D).rotation_degrees = Vector3(0, -90.0 + r.yaw, 0)


## White over the glass: the air she comes down through.
func _sheet() -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.80, 1.0, 0.0)
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 40.0
	s.height = 80.0
	n.mesh = s
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(0, 4.6, -8)
	n.visible = false
	add_child(n)
	return n


# ================================================================ scene 21, and the flight

## Space, quiet; he has the stick in one hand and the other on the book.
func _home() -> void:
	_mate("engine_l", "engine")
	_hands = Hands.new()
	_hands.place = self
	man.rig.add_child(_hands)
	var keep := VetCockpitKit.Keep.of(man.rig)
	if keep != null:
		keep.again.append(_hands.lay)
	var sky := SpaceSkies.pick(Veteran.WORLD)
	CineKit.space_sky(env, sky, float(SpaceSkies.SKIES[sky].energy) * 0.55, 200.0)
	env.ambient_light_color = Color("3d4d6a")
	env.ambient_light_energy = 0.55
	var way := Vector3(-0.55, 0.5, 0.62).normalized()
	sun = _sun(way, 1.7, SHIP_LAYER)
	beam = _sun(way, 0.5, ShuttleCockpit.CABIN)
	# what is left of her engines burns on his side
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.48, 0.16)
	_glow.omni_range = 8.0
	_glow.light_cull_mask = ShuttleCockpit.CABIN
	_glow.position = Vector3(-3.4, 5.0, -4.9)
	add_child(_glow)
	# ---- the Mixoo-1, broadside on, and her hangar behind the door in her flank
	_mixoo = CineKit.ship("mixoo", MIXOO, true, true)
	ShipSkin.dress(_mixoo, "mixoo", MIXOO)
	_out.add_child(_mixoo)
	for m: MeshInstance3D in _mixoo.find_children("*", "MeshInstance3D", true, false):
		m.layers = SHIP_LAYER
	_mixoo.position = HOME + MIXOO_AT
	_mixoo.rotation_degrees.y = 90.0
	var info := ShipDecks.build_hangar(_out)
	WorksSite.fit(info, "brig", Works.closed("brig"))
	WorksSite.fit(info, "memorial", Works.closed("memorial"))
	_bay = info.root
	FlightDeck.dress(info)
	_bay.transform = Transform3D(Basis(Vector3.UP, PI), HOME) * Transform3D(Basis.IDENTITY, -Vector3(0, 0, ShipDecks.SHUTTLE_AT.z))
	for n in _bay.get_children():
		if n.name in ["ParkedGunship", "FuelHose"] or String(n.name).begins_with("PadLine") or String(n.name).begins_with("PadBlock"):
			n.queue_free()
	var cart: Node3D = _bay.find_child("FuelCart", false, false)
	if cart != null:
		cart.position = ShipDecks.CART_ASIDE
		cart.rotation.y = ShipDecks.CART_TURN
	_doors()
	_housing()
	_put_home(-1.0, -1.0)
	_noise = Sfx.loop("radio_static", self, -17.0)
	_hum = Sfx.loop("room_cockpit", self, -12.0)
	_low = Sfx.loop("engine_deep", self, -17.0)
	_lamp.kind = "red"


## Two leaves over the hangar's mouth, that slide apart.
func _doors() -> void:
	var plate := ShipKit.dressed(Models.mat(Color("4a545f"), 0.5, 0.55)) if ShipKit.ready() else Models.mat(Color("4a545f"), 0.5, 0.55)
	var red := Models.mat(Color("7a2a24"), 0.3, 0.6)
	var hw := ShipDecks.MOUTH_W * 0.5
	for sx in [-1.0, 1.0]:
		var leaf := Node3D.new()
		_bay.add_child(leaf)
		leaf.position = Vector3(sx * hw * 0.5, ShipDecks.MOUTH_H * 0.5, ShipDecks.HG_FRONT - 0.9)
		leaf.set_meta("shut", leaf.position.x)
		VetKit.box(leaf, Vector3(hw + 0.2, ShipDecks.MOUTH_H + 0.4, 0.5), Vector3.ZERO, plate)
		VetKit.box(leaf, Vector3(1.4, ShipDecks.MOUTH_H + 0.4, 0.54), Vector3(-sx * (hw * 0.5 - 1.6), 0, 0), red)
		for y in [-4.6, 0.0, 4.6]:
			VetKit.box(leaf, Vector3(hw - 1.0, 0.5, 0.8), Vector3(0, y, 0), plate)
		for m: MeshInstance3D in leaf.find_children("*", "MeshInstance3D", true, false):
			m.layers = SHIP_LAYER
		_leaf_doors.append(leaf)


## What she looks like round her hangar from out there: a housing on her flank,
## plated like the rest of her, with a red frame round the mouth and room at both
## sides for the doors to slide into. Her model knows nothing of a hangar: what of
## its hull would stand in there is left out.
const HOUSE := AABB(Vector3(-31, -3, -36.3), Vector3(62, 23.5, 52.3))     # in the hangar's own space

func _housing() -> void:
	var w := ShipDecks.MOUTH_W * 0.5
	var h := ShipDecks.MOUTH_H
	var c := ShipDecks.MOUTH_CUT
	var lo := HOUSE.position
	var hi := HOUSE.end
	var mouth := func(out_: float) -> PackedVector2Array:
		var k := c + out_ * 0.41
		return [Vector2(-w - out_, -out_), Vector2(w + out_, -out_), Vector2(w + out_, h + out_ - k), Vector2(w + out_ - k, h + out_), Vector2(-w - out_ + k, h + out_), Vector2(-w - out_, h + out_ - k)]
	var round_ := func(in_: float) -> PackedVector2Array:
		var a := Vector2(lo.x + in_, lo.y + in_)
		var b := Vector2(hi.x - in_, hi.y - in_)
		return [a + Vector2(2.5, 0), Vector2(b.x - 2.5, a.y), Vector2(b.x, a.y + 2.5), b - Vector2(0, 5), b - Vector2(5, 0), Vector2(a.x + 5, b.y), Vector2(a.x, b.y - 5), a + Vector2(0, 2.5)]
	var white := SurfaceTool.new()
	var grey := SurfaceTool.new()
	var red := SurfaceTool.new()
	for st: SurfaceTool in [white, grey, red]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_belt(white, mouth.call(1.3), lo.z, round_.call(1.6), lo.z)
	_belt(grey, round_.call(1.6), lo.z, round_.call(0.0), lo.z + 1.6)
	_belt(white, round_.call(0.0), lo.z + 1.6, round_.call(0.0), hi.z)
	_belt(red, mouth.call(0.0), lo.z - 0.35, mouth.call(1.3), lo.z - 0.35)
	_belt(red, mouth.call(1.3), lo.z - 0.35, mouth.call(1.3), lo.z)
	_belt(grey, mouth.call(0.0), ShipDecks.HG_FRONT - 0.35, mouth.call(0.0), lo.z - 0.35)
	var k := 139.0 / MIXOO                   # (her plates are laid on by her real metres)
	var lies := Projection(Transform3D(Basis(Vector3(0, 0, k), Vector3(0, k, 0), Vector3(k, 0, 0)), Vector3.ZERO))
	for e in [[white, Color(0.70, 0.70, 0.695), 0.0, 1.0], [grey, Color(0.34, 0.345, 0.36), 0.0, 0.0], [red, Color(0.62, 0.125, 0.085), 1.0, 0.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (e[0] as SurfaceTool).commit()
		mi.material_override = CineKit.shader_mat(HullPaint.SHADER, {"base": e[1], "to_ship": lies, "plates": load(HullPaint.PLATES), "plates_n": load(HullPaint.PLATES_N), "painted": e[2], "windows": e[3]})
		mi.layers = SHIP_LAYER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bay.add_child(mi)
	var in_ := HOUSE.grow(-0.7)
	for m: MeshInstance3D in _mixoo.find_children("*", "MeshInstance3D", true, false):
		var x := _bay.transform.affine_inverse() * HullPaint._to_root(m, _mixoo)
		if not (x * m.get_aabb()).intersects(in_):
			continue
		for i in m.mesh.get_surface_count():
			var was := m.get_active_material(i) as ShaderMaterial
			if was == null or not was.shader.code.contains("void fragment() {") or not was.shader.code.contains("void vertex() {"):
				continue
			var mat := was.duplicate() as ShaderMaterial
			mat.shader = CineKit.shader(was.shader.code \
				.replace("void vertex() {", "uniform mat4 to_bay; uniform vec3 bay_mid; uniform vec3 bay_half; varying vec3 in_bay;\nvoid vertex() {\n\tin_bay = (to_bay * vec4(VERTEX, 1.0)).xyz - bay_mid;") \
				.replace("void fragment() {", "void fragment() {\n\tif (all(lessThan(abs(in_bay), bay_half))) { discard; }"))
			mat.set_shader_parameter("to_bay", Projection(x))
			mat.set_shader_parameter("bay_mid", in_.get_center())
			mat.set_shader_parameter("bay_half", in_.size * 0.5)
			m.set_surface_override_material(i, mat)


## Flat faces from one outline to the next one round it, further out or further
## back (both once round the mouth's middle, the way the hands of a clock don't go).
static func _belt(st: SurfaceTool, a: PackedVector2Array, az: float, b: PackedVector2Array, bz: float) -> void:
	var mid := Vector2(0, ShipDecks.MOUTH_H * 0.5)
	var turn := func(p: Vector2) -> float: return fposmod((p - mid).angle() + PI * 0.75, TAU)
	var sides := []
	for e in [[a, az], [b, bz]]:
		var l: Array = Array(e[0] as PackedVector2Array)
		l.sort_custom(func(p: Vector2, q: Vector2) -> bool: return turn.call(p) < turn.call(q))
		sides.append([l.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, e[1])), l.map(func(p: Vector2) -> float: return turn.call(p))])
	var i := 0
	var j := 0
	var na: int = sides[0][0].size()
	var nb: int = sides[1][0].size()
	while i < na or j < nb:
		var pa: Vector3 = sides[0][0][i % na]
		var pb: Vector3 = sides[1][0][j % nb]
		var ta: float = sides[0][1][(i + 1) % na] + (TAU if i + 1 >= na else 0.0) if i < na else INF
		var tb: float = sides[1][1][(j + 1) % nb] + (TAU if j + 1 >= nb else 0.0) if j < nb else INF
		var c: Vector3
		if ta <= tb:
			i += 1
			c = sides[0][0][i % na]
		else:
			j += 1
			c = sides[1][0][j % nb]
		var n := (pb - pa).cross(c - pa).normalized()
		if n.is_zero_approx():
			continue
		var out_ := Vector3((pa.x + pb.x + c.x) / 3.0, (pa.y + pb.y + c.y) / 3.0 - mid.y, 0.0)
		# (outside is towards you, or away from the middle; in the mouth's own edge, towards it)
		var want := n.z < 0.0 if absf(n.z) > 0.5 else (n.dot(out_) > 0.0) == (a != b or a.size() == 8 or az < bz)
		if not want:
			n = -n
		for p: Vector3 in ([pa, c, pb] if want else [pa, pb, c]):
			st.set_normal(n)
			st.add_vertex(p)


func _flight() -> void:
	_mate("title", "stick")
	night_out()
	env.ambient_light_color = Color("33486e")
	env.ambient_light_energy = 0.75


## He's got round the seat already, one hand on the stick and the book in the
## other: he drops into it, puts the book on his knees and takes the stick with
## both: t seconds since the picture came up (DROPS in all).
func drop_in(t: float) -> void:
	if man == null or _dropped:
		return
	var st := cab.of("l").ship
	var back := st.global_transform.affine_inverse()
	var seat := AttackShuttle.spot(st, "Pilot").orthonormalized()
	# down, quicker and quicker, and the cushion gives a little
	var u := clampf((t - 0.25) / 0.75, 0.0, 1.0)
	var fall := u * u * (2.6 - 1.6 * u) if u < 1.0 else 1.0
	var after := maxf(t - 1.0, 0.0)
	var way := Vector3(0.15, 0.17, 0.03) * (1.0 - fall) + Vector3(0, -0.016 * exp(-after * 6.0) * sin(after * 15.0), 0)
	man.rig.transform = Transform3D(seat.basis, seat.origin + way)
	lie_over = Vector2(-7.0, 13.0) * (1.0 - TrooperRig.ease(t, 0.25, 1.3))
	for e in [["l", "PedalL", 0.35, 0.10], ["r", "PedalR", 0.95, 0.22]]:
		var pedal := AttackShuttle.part(st, e[1])
		var k := TrooperRig.ease(t, float(e[2]), float(e[2]) + 0.6)
		if k >= 1.0:
			man.press(e[0], pedal)
		else:
			var on := (back * pedal.global_transform).orthonormalized()
			var from := Transform3D(on.basis, on.origin + Vector3(0.02, -0.01, float(e[3])))
			var m := from.interpolate_with(on, k)
			m.origin.y += 0.05 * sin(PI * k)
			man.press(e[0], m)
	var gr := AttackShuttle.part(st, "GripR")
	# the book, in his right hand until it lies there
	var put := TrooperRig.ease(t, 1.25, 1.95)
	var kr := TrooperRig.ease(t, 2.0, 2.75)
	var chest := Transform3D(Basis(Vector3.RIGHT, 0.75), way * 0.8 + Vector3(0.02, 4.42, -7.72))
	var lap := (back * (cab.global_transform * _lap())).orthonormalized()
	var held := chest.interpolate_with(lap, put)
	held.origin.y += 0.03 * sin(PI * put)
	_carry = (cab.global_transform.affine_inverse() * st.global_transform * held) if put < 1.0 else null
	var at := held * Transform3D(Basis(Vector3.BACK, -0.95) * Basis(Vector3.UP, 0.25), Vector3(0.150, 0.012, 0.03))
	if kr >= 1.0:
		man.hold("r", gr)
	else:
		var m := at.interpolate_with((back * gr.global_transform).orthonormalized(), kr)
		m.origin += Vector3(0.05, 0.10, 0.0) * sin(PI * kr)
		man.hold("r", m)
	man.loosen.r = maxf(0.55 * (1.0 - kr), 0.6 * sin(PI * kr))
	bump = 5.0 * exp(-after * 4.0) * sin(after * 9.0)
	_lay_book()
	if t >= DROPS:
		_dropped = true
		man.loosen = {"l": 0.0, "r": 0.0}
		man.rig.transform = seat
		lie_over = Vector2.ZERO
		bump = 0.0


## The night over Chaleydonia round her, and its haze.
func night_out(far := 1150.0) -> void:
	dome = VetKit.night(self, env, 0.0, Color("16294a"), false)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.13, 0.25, 0.45)
	env.fog_light_energy = 1.0
	env.fog_density = 0.93
	env.fog_depth_begin = far * 0.10
	env.fog_depth_end = far
	env.fog_depth_curve = 0.9
	env.fog_sky_affect = 0.0


## The man you have left, in the left seat, the book open on his knees.
func _mate(left: String, right: String) -> void:
	man = cab.sit("l", person("mate", "mate", {"flour": 0.4, "bare": true}), false, true)
	book = BookPages.book(cab, Vector3.ZERO, left, right, 0.92)
	for n: GeometryInstance3D in book.find_children("*", "GeometryInstance3D", true, false):
		n.layers |= ShuttleCockpit.CABIN | ShuttleCockpit.SPILLED
		if n is MeshInstance3D and n.material_override is StandardMaterial3D and (n.material_override as StandardMaterial3D).albedo_texture != null:
			_leaves.append([n.material_override, 0 if (n as Node3D).position.x < 0.0 else 1])
	_lay_book()


## Two other pages.
func open_at(left: String, right: String) -> void:
	for e in _leaves:
		(e[0] as StandardMaterial3D).albedo_texture = BookPages.tex([left, right][e[1]])


## Where it lies: on both his thighs, near his knees, tipped to him a little.
func _lap() -> Transform3D:
	var back := cab.global_transform.affine_inverse()
	var hip := back * (man.rig.bone_pos("l_thigh") + man.rig.bone_pos("r_thigh")) * 0.5
	var knee := back * (man.rig.bone_pos("l_calf") + man.rig.bone_pos("r_calf")) * 0.5
	var along := (knee - hip).normalized()
	var up := along.cross(Vector3.LEFT).normalized()
	if up.y < 0.0:
		up = -up
	return Transform3D(Basis(Vector3.RIGHT, atan2(along.y, -along.z) + deg_to_rad(BOOK_TIP)), hip.lerp(knee, BOOK_AT) + up * BOOK_UP)


func _lay_book() -> void:
	if book == null or man == null or not man.rig._ready_done:
		return
	var x: Transform3D = _carry if _carry != null else _lap()
	book.transform = Transform3D(x.basis.scaled(Vector3.ONE * 0.92), x.origin)
	# (to look at: over the book, so his face is in the picture too)
	marks["book"] = book.global_transform.orthonormalized().translated(Vector3(0, 0.30, 0))



# ================================================================ what it does

func cue(what: String, args := []) -> bool:
	if super(what, args):
		return true
	match what:
		"ships":
			_slide = true
			return true
		"lamp":
			_lamp.kind = String(args[0]) if args.size() > 0 else "off"
			if _lamp.kind == "green":
				Sfx.play("lamp_green", -8.0)
			elif _lamp.kind == "red":
				Sfx.play("contact", -12.0)
			return true
		"clear", "planet", "voice", "page", "mixoo", "land":
			_run[what] = 0.0
			return true
	return false


func tick(delta: float) -> void:
	super(delta)
	_t += delta
	_see_far()
	_your_seat()
	for k in _run:
		_run[k] += delta
	match mode:
		"blockade": _blockade_tick(delta)
		"home": _home_tick(delta)
	_her(delta)
	_lamp_tick(delta)


## All that is outside of her. VetFlight builds the city in here, in its own space.
func outside() -> Node3D:
	return _out


## Shake the deck (0 to 1, it goes away by itself).
func rattle(k: float) -> void:
	_shake = maxf(_shake, k)


func _ends(what: String) -> void:
	_run.erase(what)
	done.emit(what)


## Everything that follows from how she lies: the world outside, his hands, the men's knees.
func _her(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	var rot: Vector3 = fly.rot
	var b := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	var mid := Vector3(0, 4.6, -7.5)
	_out.transform = Transform3D(b, fly.pos + mid - b * mid).affine_inverse()
	env.sky_rotation = b.inverse().get_euler()
	if dome != null:
		dome.basis = b.inverse().scaled(Vector3.ONE * _wide)
	for l in [sun, beam]:
		if l != null:
			l.global_basis = (b.inverse() * (l.get_meta("way") as Basis)) if l.has_meta("way") else l.global_basis
	cab.position = Vector3(sin(_t * 41.0), sin(_t * 47.0 + 1.0), 0.0) * 0.004 * _shake
	if man == null:
		return
	cab.stick(trim.roll, trim.pitch)
	cab.throttle(trim.gas)
	var d := func(k: float, f: float) -> float: return CineLaat._drift(_t * f, k)
	var dt := minf(delta, 0.05)
	_heed_v += ((Vector3(heed.x, heed.y, bow) - _heed) * 36.0 - _heed_v * 12.0) * dt
	_heed += _heed_v * dt
	man.sway = lie_over + Vector2(0.9 * d.call(1.0, 0.4) - 0.25 * clampf(rot.z, -40.0, 40.0), 0.8 * d.call(2.0, 0.35) + _heed.z + bump)
	var r := man.rig
	r.head_turn = 3.0 * d.call(5.0, 0.3) + _heed.x
	r.head_nod = 3.0 + 2.0 * d.call(7.0, 0.3) + _heed.y
	_lay_book()
	for i in _leans.size():
		var l: VetCockpitKit.Lean = _leans[i]
		l.sway = Vector2(1.4 * d.call(11.0 + i, 0.35) - 0.4 * rot.z, 1.2 * d.call(14.0 + i, 0.3))
		l.look = Vector2(6.0 * d.call(17.0 + i * 3.0, 0.16) + [2.0, -8.0][i], -9.0 + 5.0 * d.call(19.0 + i, 0.13))


func _lamp_tick(delta: float) -> void:
	var on: String = _lamp.kind
	var k := 0.0
	if on == "red":
		k = 0.35 + 0.65 * smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(_t * 5.2))
	elif on == "green":
		k = 1.0
	_lamp.k = lerpf(_lamp.k, k, 1.0 - exp(-14.0 * delta))
	var col := ShuttleCockpit.GREEN if on == "green" else Color(1.0, 0.16, 0.08)
	for s in ["l", "r"]:
		cab.of(s).key("Dash4", _lamp.k, col)
	_bulb.light_color = col
	_bulb.light_energy = (0.5 if on == "red" else 0.16) * _lamp.k


# ---------------------------------------------------------------- under the row

func _blockade_tick(delta: float) -> void:
	_sliding = move_toward(_sliding, 1.0 if _slide else 0.12, delta * 0.35)
	var clear := float(_run.get("clear", -1.0))
	var down := float(_run.get("planet", -1.0))
	# ---- the row slides
	var cover := 0.0
	for r in _row:
		var n: Node3D = r.node
		if not n.visible:
			continue
		r.x += LANE * _sliding * delta
		n.position = Vector3(r.x, r.y, r.z)
		var gap: float = maxf(absf(r.x) - 400.0, 0.0)
		cover = maxf(cover, 1.0 - smoothstep(-40.0, 60.0, gap))
		if r.x > 1700.0:
			n.visible = false
	if _slide and clear < 0.0 and down < 0.0:
		var last: float = 1e9
		for r in _row:
			if (r.node as Node3D).visible:
				last = minf(last, r.x)
		if last > -40.0:
			for i in _row.size():
				if not (_row[i].node as Node3D).visible:
					_slip(i, last - 412.0 - 1250.0)
					break
	for f in _far:
		var n: Node3D = f[0]
		n.position = (f[1] as Vector3) + Vector3(float(f[2]) * _t * 0.6, 0, 0)
	# ---- her own way: slow, and never quite still
	var go := 3.2 * _sliding
	var out := 0.0
	if clear >= 0.0:
		out = TrooperRig.ease(clear, 0.0, 4.0) - TrooperRig.ease(clear, 7.5, 12.0)
		go += 62.0 * out
		if clear > 11.0:
			_ends("clear")
	fly.pos += Vector3(0, -0.10 * go * smoothstep(0.0, 2.0, clear) if clear >= 0.0 else 0.0, -go) * delta
	var sway := Vector3(0.35 * sin(_t * 0.31), 0.5 * sin(_t * 0.23 + 1.0), 1.1 * sin(_t * 0.37 + 0.6))
	var want := sway + Vector3(-3.0 * out, 0, 2.4 * out)
	trim.roll = -0.07 * sin(_t * 0.37 + 1.9) - 0.12 * out + 0.03 * sin(_t * 1.7)
	trim.pitch = 0.08 * sin(_t * 0.29) - 0.25 * out
	trim.gas = 0.3 + 0.5 * out
	if down >= 0.0:
		_fall(down, delta)
	else:
		fly.rot = (fly.rot as Vector3).lerp(want, 1.0 - exp(-1.6 * delta))
	# ---- the sun goes out each time one of them is over you
	_shade = lerpf(_shade, cover * (1.0 - TrooperRig.ease(clear, 2.0, 6.0) if clear >= 0.0 else 1.0), 1.0 - exp(-2.2 * delta))
	if beam != null:
		beam.light_energy = 0.85 * (1.0 - 0.96 * _shade)
	env.ambient_light_energy = 0.75 - 0.28 * _shade


## Down through the air to the city: she tips over, the planet turns under her
## and comes up, white air over the glass, and out of it into the evening.
func _fall(t: float, delta: float) -> void:
	if _from.is_empty():
		_from = {"rot": fly.rot, "pos": fly.pos}
		Sfx.play("shuttle_leave", -14.0)
	if t < AIR:
		var tip := TrooperRig.ease(t, 0.2, 5.4)
		var to := _planet.position - (fly.pos as Vector3)
		var want := Vector3(rad_to_deg(asin(to.normalized().y)) + 4.0, -rad_to_deg(atan2(to.x, -to.z)), 0.0)
		fly.rot = (_from.rot as Vector3).lerp(want, tip) + Vector3(0, 0, 13.0 * _bell(t, 0.2, 5.6))
		_go = lerpf(_go, 560.0, 1.0 - exp(-0.55 * delta)) if t > 1.2 else _go
		var left := to.length() - 5200.0 - 260.0
		fly.pos += to.normalized() * minf(_go * delta, maxf(left, 0.0) * 0.5)
		_planet.rotate_y(0.022 * delta)
		_haze.visible = t > 5.6
		(_haze.material_override as StandardMaterial3D).albedo_color.a = pow(smoothstep(5.6, AIR - 0.15, t), 1.4)
		_shake = maxf(_shake, 0.75 * smoothstep(5.4, 7.6, t))
		trim.pitch = -0.55 * _bell(t, 0.0, 4.0) + 0.10 * sin(t * 2.1)
		trim.roll = -0.35 * _bell(t, 0.0, 3.0) + 0.3 * _bell(t, 2.6, 5.6)
		trim.gas = 0.35 + 0.35 * smoothstep(0.5, 3.0, t)
	else:
		var u := t - AIR
		if _city == null:
			_into_the_evening()
		var out := smoothstep(0.25, 3.6, u)
		(_haze.material_override as StandardMaterial3D).albedo_color.a = 1.0 - out
		_haze.visible = out < 1.0
		_shake = maxf(_shake, 0.7 * (1.0 - smoothstep(0.0, 2.6, u)))
		# (slower and slower: however long they talk, the city is still ahead of them)
		fly.pos += Vector3(0, -26.0, -240.0) * delta * (1.0 - 0.5 * smoothstep(1.0, 8.0, u) - 0.36 * smoothstep(8.0, 20.0, u) - 0.13 * smoothstep(26.0, 60.0, u))
		fly.rot = Vector3(lerpf(-22.0, -13.5, TrooperRig.ease(u, 0.0, 5.0)), 3.5 * sin(u * 0.35), 7.0 * _bell(u, 0.6, 5.2) + 0.8 * sin(_t * 0.4))
		trim.pitch = 0.45 * _bell(u, 0.0, 4.2)
		trim.roll = -0.25 * _bell(u, 0.4, 3.4) + 0.2 * _bell(u, 2.8, 5.8)
		trim.gas = 0.55 - 0.2 * smoothstep(0.0, 4.0, u)
	if t > PLANET_SECS and not _told.has("planet"):
		_told.planet = true
		done.emit("planet")


## The same evening they walk out into (vet_port), from up here: a city grown
## out of crystal, lit from inside, on a dark plain.
func _into_the_evening() -> void:
	_planet.visible = false
	for r in _row:
		(r.node as Node3D).visible = false
	for f in _far:
		(f[0] as Node3D).visible = false
	sun.visible = false
	beam.visible = false
	night_out(9500.0)
	_wide = 8.0
	dome.scale = Vector3.ONE * _wide
	for n in [dome]:
		((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("low", Vector3(0.22, 0.34, 0.56))
		((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("band", Vector3(0.40, 0.17, 0.07))
		((n as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("high", Vector3(0.05, 0.08, 0.20))
	env.fog_light_color = Color(0.24, 0.34, 0.52)
	env.fog_density = 0.85
	env.ambient_light_color = Color("5d6f96")
	env.ambient_light_energy = 0.8
	_city = Node3D.new()
	_out.add_child(_city)
	_city.position = (fly.pos as Vector3) + Vector3(-300, -780, -3500)
	VetFlightCity.skyline(_city, 1250.0, 300)
	var g := VetKit.ground(_city, "rock058", Color("2a3d5c"), 22000.0, 170.0, 0.8, 0.0)
	var gm := g.material_override as StandardMaterial3D
	gm.uv1_world_triplanar = false       # (it moves under her)
	gm.emission_enabled = true
	gm.emission_texture = gm.albedo_texture
	gm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	gm.emission = Color(0.22, 0.32, 0.55)
	gm.emission_energy_multiplier = 0.5
	g.position = Vector3(0, -7, 0)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = SHIP_LAYER


# ---------------------------------------------------------------- the way home

func _home_tick(delta: float) -> void:
	var voice := float(_run.get("voice", -1.0))
	var page := float(_run.get("page", -1.0))
	var mixoo := float(_run.get("mixoo", -1.0))
	var land := float(_run.get("land", -1.0))
	# ---- the noise thins out, and there's somebody in it
	if _noise != null and is_instance_valid(_noise):
		_noise.volume_db = (-17.0 if voice < 0.0 else lerpf(-17.0, -44.0, smoothstep(0.0, 4.0, voice))) + 2.5 * sin(_t * 2.3) * sin(_t * 5.1)
	if voice >= 0.0 and _lamp.kind == "red" and voice > 2.2:
		_lamp.kind = "green"
	if voice > 4.0 and not _told.has("voice"):
		_told.voice = true
		done.emit("voice")
	# ---- the page
	if page >= 0.0:
		_turn_page(page)
		if page > PAGE_SECS:
			_ends("page")
	else:
		_hands.rest = 1.0
	heed = Vector2(-2.0, 24.0) if (page >= 0.0 or _told.has("page") and mixoo < 0.0 and land < 0.0) else (Vector2(0.0, 1.0) if land < 24.5 else Vector2(-30.0, 4.0))
	bow = 5.0 if page >= 0.0 else 2.0
	# ---- the engine that burns, and what sparks
	_glow.light_energy = (1.5 + 0.55 * sin(_t * 15.0) * sin(_t * 3.7) + 0.35 * sin(_t * 27.0)) * (1.0 - 0.9 * smoothstep(21.0, 25.0, land))
	_spark_in -= delta
	if _spark_in <= 0.0:
		_spark_in = rng.randf_range(2.4, 6.5)
		var at: Vector3 = [Vector3(-1.02, 5.0, -8.05), Vector3(0.05, 4.36, -8.05), Vector3(1.0, 4.98, -7.9)][rng.randi() % 3]
		VetCockpitKit.sparks(self, at, Vector3(-signf(at.x) * 0.4, -0.5, 0.6), 34, 2.2, 0.7)
		Sfx.play("sparks", -15.0, 0.15)
		_dim = 1.0
	_dim = move_toward(_dim, 0.0, delta * 2.6)
	cab.lamp.light_energy = 0.5 * (1.0 - 0.75 * _dim * (0.5 + 0.5 * sin(_t * 71.0)))
	# ---- the way there
	if mixoo > MIXOO_SECS and not _told.has("mixoo"):
		_told.mixoo = true
		done.emit("mixoo")
	if land > LAND_SECS:
		_ends("land")
		_told.land = true
	if not _told.has("land"):
		_put_home(mixoo, land)
	else:
		trim = {"roll": 0.0, "pitch": 0.0, "gas": 0.0}


## Where she is on the way home. HOME is where she comes to stand.
func _put_home(mixoo: float, land: float) -> void:
	var gone := 0.0                    # metres to go
	var side := 1.0                    # how far off to the side of it she still is
	if land >= 0.0:
		gone = maxf(0.0, _hermite(NEAR, -SLOW, 0.0, 0.0, LAND_IN, land)) if land < LAND_IN else 0.0
		side = 0.0
	elif mixoo >= 0.0:
		gone = _hermite(FAR, -30.0, NEAR, -SLOW, MIXOO_SECS, mixoo) if mixoo < MIXOO_SECS else NEAR - SLOW * (mixoo - MIXOO_SECS)
		side = 1.0 - TrooperRig.ease(mixoo, 0.0, MIXOO_SECS)
	else:
		gone = FAR + 30.0 * maxf(0.0, 40.0 - _t)
	# ---- crooked, and never quite on the line
	var near := 1.0 - smoothstep(0.0, 120.0, gone)
	var off := Vector3(1.6 * sin(_t * 0.43) + 0.8 * sin(_t * 0.9 + 2.0), 1.1 * sin(_t * 0.52 + 1.0) - 0.5, 0.0) * (1.0 - 0.55 * near) * (0.0 if land >= LAND_IN + 1.0 else 1.0 - smoothstep(LAND_IN - 5.0, LAND_IN + 1.0, land))
	var over := lerpf(6.0, 3.4, smoothstep(90.0, 20.0, gone))
	var floor_ := 0.0
	if land > LAND_IN - 1.5:
		# down: she sinks, touches, dips on one leg, and stands
		var u := land - (LAND_IN - 1.5)
		over = 3.4 * (1.0 - TrooperRig.ease(u, 0.0, TOUCH - LAND_IN + 1.5))
		if land > TOUCH:
			var b := land - TOUCH
			floor_ = -0.16 * exp(-b * 3.4) * sin(b * 9.0)
			if not _told.has("touch"):
				_told.touch = true
				_shake = 1.0
				_dim = 1.0
				Sfx.play("shuttle_land", -4.0)
				Sfx.play("ramp_thud_1", -2.0)
	fly.pos = HOME + Vector3(side * 900.0, side * -140.0 + over + floor_, gone) + off
	var yaw := side * 13.0 - 62.0 * (1.0 - smoothstep(0.0, 6.5, mixoo) if mixoo >= 0.0 else (0.0 if land >= 0.0 else 1.0))
	var settle := smoothstep(TOUCH - 1.5, TOUCH + 0.4, land)
	var lean := (5.0 + 3.0 * sin(_t * 0.61)) * (1.0 - settle) - 2.2 * settle - 13.0 * (_bell(mixoo, 0.0, 6.5) if mixoo >= 0.0 else 0.0)
	fly.rot = Vector3(1.2 * sin(_t * 0.47) * (1.0 - settle) + 2.0 * _bell(land, LAND_IN - 6.0, LAND_IN + 1.0), yaw + 0.9 * sin(_t * 0.38 + 0.5) * (1.0 - settle), lean)
	trim.roll = (0.16 * sin(_t * 0.61 + 1.2) + 0.08 * sin(_t * 1.9) + (0.5 * _bell(mixoo, 0.0, 3.5) - 0.4 * _bell(mixoo, 3.5, 7.0) if mixoo >= 0.0 else 0.0)) * (1.0 - settle)
	trim.pitch = (0.12 * sin(_t * 0.52 + 2.0) + 0.3 * _bell(land, LAND_IN - 6.0, LAND_IN + 1.0)) * (1.0 - settle)
	trim.gas = lerpf(0.42 - 0.2 * smoothstep(0.0, LAND_IN, land), 0.0, settle)
	_shake = maxf(_shake, 0.12 * (1.0 - settle))
	# ---- her hangar opens
	var open := TrooperRig.ease(mixoo, 6.0, 12.5) if land < 0.0 else 1.0
	if open > 0.0 and not _told.has("doors"):
		_told.doors = true
		Sfx.play("ramp_move", -16.0)
	for l in _leaf_doors:
		l.position.x = float(l.get_meta("shut")) * (1.0 + 2.06 * open)
	_bay.visible = gone < 2600.0
	_mixoo.visible = gone > 34.0
	# ---- the light in there
	var inside := smoothstep(44.0, 26.0, gone)
	if beam != null:
		beam.light_energy = 0.5 * (1.0 - inside)
	env.ambient_light_energy = lerpf(0.55, 0.85, inside)
	if inside > 0.5 and not _told.has("in"):
		_told["in"] = true
		Sfx.play("field_door", -8.0)
	if is_instance_valid(_low):
		_low.volume_db = lerpf(-17.0, -50.0, smoothstep(TOUCH + 0.6, TOUCH + 3.0, land))
	_falls_off(land)


## Something comes off over the glass, and goes.
func _falls_off(land: float) -> void:
	var t := land - FALLS_AT
	if t < 0.0 or t > 2.4:
		if _bit != null:
			_bit.visible = false
		return
	if _bit == null:
		_bit = Node3D.new()
		add_child(_bit)
		var paint := VetKit.worn(Color("5b646e"), 1.2, 1.0, 0.6, 0.4)
		VetKit.box(_bit, Vector3(0.95, 0.05, 0.62), Vector3.ZERO, paint)
		VetKit.box(_bit, Vector3(0.95, 0.06, 0.12), Vector3(0, 0.03, 0.2), VetKit.worn(Color("a8842a")))
		VetKit.rod(_bit, Vector3(0.3, 0.02, -0.3), Vector3(0.62, 0.05, -0.75), 0.02, paint)
		Sfx.play("hull_hit_2", -6.0)
		_shake = maxf(_shake, 0.5)
	if t > 0.42 and not _told.has("clank"):
		_told.clank = true
		Sfx.play("hit_metal_2", -5.0, 0.0, 0.7)
	if t > 1.9 and not _told.has("gone"):
		_told["gone"] = true
		Sfx.play("crate_land", -14.0, 0.0, 1.1)
	_bit.visible = true
	# it slides down the canopy, catches on its lip, turns over and drops past the nose
	var slide := TrooperRig.ease(t, 0.0, 0.9)
	var drop := maxf(0.0, t - 0.9)
	_bit.position = Vector3(0.25, 5.72, -7.7).lerp(Vector3(0.46, 4.86, -9.35), slide) + Vector3(0.35 * drop, -0.7 * drop - 4.2 * drop * drop, -0.8 * drop)
	_bit.rotation = Vector3(-0.5 * slide - 5.0 * drop, 0.5 + 0.5 * t, 0.16 + 1.2 * drop)


static func _hermite(a: float, va: float, b: float, vb: float, secs: float, t: float) -> float:
	var u := clampf(t / secs, 0.0, 1.0)
	return a * (2.0 * u * u * u - 3.0 * u * u + 1.0) + va * secs * (u * u * u - 2.0 * u * u + u) + b * (3.0 * u * u - 2.0 * u * u * u) + vb * secs * (u * u * u - u * u)


static func _bell(t: float, from: float, to: float) -> float:
	var u := clampf((t - from) / (to - from), 0.0, 1.0)
	return sin(PI * u) * sin(PI * u)


# ---------------------------------------------------------------- page forty-one

## His right hand takes the page by its edge, turns it over and smooths it down.
func _turn_page(t: float) -> void:
	if _leaf == null:
		_leaf = Leaf.new()
		book.add_child(_leaf)
		_leaf.set_up(BookPages.tex("engine"), BookPages.tex("p40"))
		open_at("engine_l", "p41")
		Sfx.play("job_cloth", -9.0, 0.0, 1.3, 0.95)
	var turn := TrooperRig.ease(t, 1.0, 2.7)
	_leaf.lay(turn)
	if t > 2.75 and not _told.has("page"):
		_told.page = true
		open_at("p40", "p41")
		_leaf.visible = false
	# the hand: from where it rests to the page's edge, over with it, and back to lie under the words
	_hands.edge = _leaf.edge(turn)
	_hands.edge.x = maxf(_hands.edge.x, 0.0)            # (he lets it go once it is over the middle)
	_hands.rest = 1.0 - smoothstep(0.25, 0.95, t) + smoothstep(1.85, 3.1, t)
	_hands.pinch = smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(1.75, 2.15, t))


## The page that is being turned: a strip of paper that bends as it goes over.
class Leaf:
	extends Node3D
	const W := 0.145
	const H := 0.2
	const N := 12
	var _a: MeshInstance3D
	var _b: MeshInstance3D
	var _line := PackedVector3Array()

	func set_up(front: Texture2D, back: Texture2D) -> void:
		for i in 2:
			var n := MeshInstance3D.new()
			var m := StandardMaterial3D.new()
			m.albedo_texture = [front, back][i]
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_BACK
			n.material_override = m
			n.layers |= ShuttleCockpit.CABIN | ShuttleCockpit.SPILLED
			add_child(n)
			if i == 0: _a = n
			else: _b = n
		lay(0.0)

	## turn 0 (on the right) to 1 (over on the left).
	func lay(turn: float) -> void:
		var bend := sin(PI * turn)
		_line.clear()
		var p := Vector3(0.0015, lerpf(0.0170, 0.0170, turn) + 0.0006, 0)
		_line.append(p)
		for i in N:
			var u := (i + 0.5) / N
			# the outer edge leads, the middle comes after it
			var a := lerpf(deg_to_rad(4.0), PI - deg_to_rad(4.0), clampf(turn + bend * (u - 0.55) * 0.42, 0.0, 1.0))
			p += Vector3(cos(a), sin(a), 0) * W / N
			_line.append(p)
		_a.mesh = _strip(1.0)
		_b.mesh = _strip(-1.0)

	func _strip(up: float) -> ArrayMesh:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in N + 1:
			var a := _line[maxi(i - 1, 0)]
			var b := _line[mini(i + 1, N)]
			var out := Vector3(-(b.y - a.y), b.x - a.x, 0).normalized() * up
			for z in [-0.5, 0.5]:
				v.append(_line[i] + out * 0.0004 + Vector3(0, 0, z * H))
				n.append(out)
				uv.append(Vector2(float(i) / N if up > 0.0 else 1.0 - float(i) / N, z + 0.5))
		for i in N:
			var k := i * 2
			ix.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3] if up > 0.0 else [k, k + 1, k + 2, k + 1, k + 3, k + 2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	## The outer edge, a little below its middle, in the book's own space.
	func edge(_turn: float) -> Vector3:
		return _line[N] + Vector3(0, 0, 0.035)


## His right hand, off the stick: on the book, or on the edge of a page. After the seat has posed him.
class Hands:
	extends Node
	var place: Node
	var rest := 1.0                ## 1 lying on the right-hand page, 0 at the edge of the leaf
	var edge := Vector3.ZERO       ## in the book's space
	var pinch := 0.0
	var on := 1.0                  ## 0 = back on the stick

	func _init() -> void:
		process_priority = 12

	func _process(_delta: float) -> void:
		lay()

	func lay() -> void:
		var book_: Node3D = place.book
		var rig: TrooperRig = place.man.rig
		if book_ == null or on <= 0.0 or not rig._ready_done:
			return
		var x := book_.global_transform
		var b := x.basis.orthonormalized()
		# lying flat, low on the right-hand page; or at the edge, thumb on top
		var flat := Vector3(0.118, 0.034, 0.085)
		var at := edge.lerp(flat, rest) + Vector3(0, 0.012 * sin(PI * clampf(rest, 0.0, 1.0)), 0)
		var fingers := Vector3(-0.35, 0.0, -1.0).lerp(Vector3(-0.75, -0.1, -0.65), 1.0 - rest).normalized()
		var palm := Vector3(0, -1, 0).lerp(Vector3(-0.7, -0.7, 0), pinch * (1.0 - rest)).normalized()
		VetCockpitKit.hand_on(rig, "r", x * at, b * fingers, b * palm, Vector3(-1.0, -0.55, -0.2), lerpf(0.12, 0.42, pinch), smoothstep(0.0, 1.0, on))
