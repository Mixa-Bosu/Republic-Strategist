extends LiveSet
## The Mixoo-1's own hangar, as the hub builds it under the war room
## (ShipDecks.build_hangar), for the story's live scenes.
##
##   [place ship_hangar shuttle]    the attack shuttle on the pad, her ramp down
##   [place ship_hangar gunship]    the gunship (the same as no word at all)
##   quiet     the big lamps are down: late, or nobody about
##   canyon    the mouth looks out on the canyon on Anaxes, by daylight
##   shut      the shuttle's ramp is up when we get here
##   empty     nobody has parked anything
##   fighters  your V-19 and your wing pilot's are on their cradles under the starboard catwalk
##
##   [do ramp open|shut]            the shuttle's hatch       [wait_cue ramp]
##   [do engines on|off]            hers: they light and hum
##   [do mouth open|shut]           the shield across the mouth goes down, or up
##   [do alarm on|off]              the two beacons over the pad go round
##   [do pilot hunker|off]          somebody at her controls, seen through the glass
##   [do leave]                     she lifts and flies out, with whoever is aboard   [wait_cue leave]
##   [do kit on|off]                the table by the ramp with what goes along: two space respirators, the cutter, a flare
##   [do flight ID]                 he's in his flight gear, white and new (VetMen's look with the pilot's helmet)
##   [do sack on]                   a sack of Stew's flour on a crate by the ramp, and Stew beside it (`stew` in the scene)
##   [do flour]                     Chime throws it over First and Second, who stay white       [wait_cue flour]
##   [do crate on]                  something to sit on by the pad, at `perch` (with `empty`: where she stood)
##   [do case on|off]               the long case, stood on the deck by `case`
##   [do stew nod|shake|sigh|look]
##   (and what people do with their hands: ShipActs)
##
## Aft is +z: the lift, the consoles. The mouth is at -z, and the shuttle looks
## at it: her ramp comes down on that side.

const AT := ShipDecks.SHUTTLE_AT
const RED := Color(1.0, 0.10, 0.05)
const RAMP_T := 2.0
## What the lamps do, seen from out here and from inside her hold (her walls
## don't stop the light of a lamp that throws no shadow).
const OUT := {"high": 0.62, "low": 0.8, "key": 1.0, "hold": 0.8}
const IN := {"high": 0.0, "low": 0.0, "key": 0.0, "hold": 1.0}
const DUST_SKY := "
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The sky of the war room's window, without its rocks: these are built.
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 d = normalize(at);
	vec3 col = mix(vec3(0.86, 0.66, 0.48), vec3(0.36, 0.5, 0.66), smoothstep(-0.02, 0.6, d.y));
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), 0.3 * smoothstep(0.35, 0.75, 0.5 + 0.25 * sin(d.x * 9.0 + d.y * 31.0) + 0.25 * sin(d.x * 23.0 - d.y * 47.0)));
}
"

var info := {}
var root: Node3D
var ship: Node3D              # the shuttle, if it's her
var cab: ShuttleCockpit
var calm := 1.0               # how much of the light is on
var _open := 1.0              # her ramp
var _want := 1.0
var _ramp_solid: Array = []   # what you can't walk through with it down, and up
var _shut_solid: Array = []
var _burners: Array = []
var _burn := 0.0
var _burn_to := 0.0
var _glare: OmniLight3D
var _hum: AudioStreamPlayer3D
var _shield: ShaderMaterial
var _up := 1.0
var _up_to := 1.0
var _lights := {"high": [], "low": [], "key": [], "hold": []}     # by what they do: [light, its full strength]
var _inside := -1.0
var _beacons: Array = []
var _red := 0.0
var _red_to := 0.0
var _gone := -1.0             # seconds since she let go of the deck
var _eyes: Array = []         # the cameras that go with her
var shade: CrewShade          # the soft dark under the men
var acts := ShipActs.new(self)
var stew: ShipStew
var flour: VetAboardFlour
var _kit: Node3D              # the table by the ramp
var _case: Node3D


func build(args: Array) -> void:
	sound = "room_hangar"
	sound_db = -6.0
	rim = 0.55
	info = ShipDecks.build_hangar(self)
	shade = CrewShade.new()
	add_child(shade)
	root = info.root
	root.position = Vector3.ZERO
	# (nobody goes in there)
	if info.get("reactor") is Node3D:
		(info.reactor as Node3D).queue_free()
		info.erase("reactor")
		info.pulses = []
	WorksSite.show(info)
	boxes = info.boxes
	solid(Vector3(0, 0, ShipDecks.HG_FRONT), Vector3(40, 2, 2.6))
	env.ambient_light_color = Color("34435c")
	env.ambient_light_energy = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color("1a2433")
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	_outside("canyon" in args)
	calm = 0.42 if "quiet" in args else 1.0
	for n in root.get_children():
		if n is Light3D:
			var l := n as Light3D
			_lights["high" if l.position.y > ShipDecks.LAMP_Y - 1.0 and l is OmniLight3D else "low"].append([l, l.light_energy])
	# (small fittings and the roof throw no shadows: a few hundred things less to draw)
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if g.get_aabb().get_longest_axis_size() < 1.1 or g.position.y > 7.0:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var size := g.get_aabb().size.length()
		if size < 2.2 and g.position.y < 7.0:
			g.visibility_range_end = 17.0 if size < 0.6 else (26.0 if size < 1.3 else 36.0)
	_shield = (root.find_child("Shield", false, false) as MeshInstance3D).material_override
	if "shuttle" in args:
		_shuttle("shut" in args)
	elif "empty" in args:
		_nothing()
	if "fighters" in args:
		FlightDeck.park(info, 2)
	else:
		FlightDeck.dress(info)
	_keys("shuttle" in args)
	if "fighters" in args:
		_under_the_wings()
	_beacon_lamps()
	_marks()
	_cameras()
	start = "lift"
	_light(0.0, true)


func _outside(canyon: bool) -> void:
	if canyon:
		var dome := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 360.0
		sph.height = 720.0
		sph.radial_segments = 48
		sph.rings = 24
		dome.mesh = sph
		dome.material_override = CineKit.shader_mat(DUST_SKY, {})
		dome.extra_cull_margin = 800.0
		dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dome)
		_canyon()
		# daylight on the deck by the mouth
		for x in [-7.0, 7.0]:
			var d := ShipKit.spot(self, Vector3(x * 1.4, 13.0, ShipDecks.HG_FRONT - 6.0), Vector3(x * 0.6, 0, ShipDecks.HG_FRONT + 14.0), Color("ffdcb4"), 9.0, 34.0, 46.0, false)
			d.distance_fade_begin = 90.0
	else:
		var was := env.ambient_light_color
		CineKit.space_sky(env, "galaxy", 0.85, 0.0)
		env.ambient_light_color = was


## The other side of the canyon, as far off as it is where she lies hidden: its
## wall in three steps, spires before it, a sun of its own.
func _canyon() -> void:
	const OUTSIDE := 1 << 7
	var fine := FastNoiseLite.new()
	fine.seed = 5
	fine.frequency = 0.035
	fine.fractal_octaves = 4
	var slow := FastNoiseLite.new()
	slow.seed = 21
	slow.frequency = 0.012
	slow.fractal_octaves = 3
	var high := func(x: float, w: float) -> float:
		var half := 74.0 * lerpf(1.0, 0.5, smoothstep(90.0, 200.0, absf(x + 20.0)))
		var d := w - half - slow.get_noise_2d(x * 0.6, 7.0) * 30.0 - slow.get_noise_2d(x * 2.4, w) * 12.0 - fine.get_noise_2d(x * 1.3, w * 1.3) * 5.0
		var k := smoothstep(-24.0, 0.0, d) * 0.06 + smoothstep(0.0, 8.0, d) * 0.40 + smoothstep(14.0, 20.0, d) * 0.27 + smoothstep(29.0, 36.0, d) * 0.27
		return -9.0 + fine.get_noise_2d(x * 0.6, w * 0.6) * 1.4 + k * (56.0 + 34.0 * slow.get_noise_2d(x * 0.8 + 300.0, w * 0.2) + 5.0 * fine.get_noise_2d(x * 2.0, w * 2.0))
	var vs := PackedVector3Array()
	var idx := PackedInt32Array()
	const NX := 92
	const NW := 40
	for i in NW:
		var w := i * 4.0 + maxf(0.0, i - 32.0) * 2.0
		for j in NX:
			var x := (j - (NX - 1) * 0.5) * 5.0
			vs.append(Vector3(x, high.call(x, w), ShipDecks.HG_FRONT - 5.0 - w))
	for i in NW - 1:
		for j in NX - 1:
			var p := i * NX + j
			idx.append_array([p, p + NX, p + 1, p + 1, p + NX, p + NX + 1])
	var cliff := MapLand.rock_mat("geonosis").duplicate() as ShaderMaterial
	cliff.set_shader_parameter("rock_tint", Vector3(0.98, 0.64, 0.44))
	cliff.set_shader_parameter("rock_desat", 0.1)
	cliff.set_shader_parameter("top_tint", Vector3(1.0, 0.86, 0.72))
	var land := MeshInstance3D.new()
	land.mesh = MapLand._commit(vs, idx)
	var there: Array[MeshInstance3D] = [land]
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for e in [[-46.0, 40.0, 26.0], [38.0, 34.0, 18.0], [61.0, 52.0, 34.0], [-12.0, 58.0, 20.0]]:
		var s := MapLand.spire("geonosis", "hoodoo", e[2], r)
		s.position = Vector3(e[0], high.call(e[0], e[1]) - 1.0, ShipDecks.HG_FRONT - 5.0 - float(e[1]))
		there.append(s)
	for m in there:
		m.material_override = cliff
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = OUTSIDE
		add_child(m)
	for e in [[Vector3(-0.78, -0.5, -0.4), Color("ffd6a6"), 2.1], [Vector3(0.6, -0.5, -0.6), Color("a9a6c4"), 0.55]]:
		var sun := DirectionalLight3D.new()
		sun.light_color = e[1]
		sun.light_energy = e[2]
		sun.light_cull_mask = OUTSIDE
		sun.shadow_enabled = false
		add_child(sun)
		sun.look_at_from_position(Vector3.ZERO, e[0])
	env.fog_light_color = Color("a8816a")
	env.fog_density = 0.0022


## The attack shuttle in the gunship's place, wings up, and what of her you
## can walk into: not a block, as in the hub, but her walls with the hold
## between them.
func _shuttle(shut: bool) -> void:
	ShipDecks.craft_in(info, true)
	ship = info.shuttle
	for g: GeometryInstance3D in ship.find_children("*", "GeometryInstance3D", true, false):
		if g.get_aabb().get_longest_axis_size() < 1.25:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for b in (info.shuttle_boxes as Array).slice(0, 4):
		boxes.erase(b)
	solid(AT + Vector3(0, 1, 3.1), Vector3(11.6, 2, 11.3))                  # her hull behind the hold
	solid(AT + Vector3(0, 1, 3.45), Vector3(14.0, 2, 7.1))                  # her wing roots and legs
	for s in [-1.0, 1.0]:
		solid(AT + Vector3(s * 3.25, 1, -4.3), Vector3(5.1, 2, 3.5))        # ... and to both sides of it: the seats are part of that
		solid(AT + Vector3(s * 1.62, 1, -7.95), Vector3(1.76, 2, 3.9))      # her nose
	var was := boxes.size()
	for s in [-1.0, 1.0]:
		solid(AT + Vector3(s * 0.88, 1, -10.95), Vector3(0.2, 2, 2.3))      # the ramp's edges
	_ramp_solid = boxes.slice(was)
	was = boxes.size()
	solid(AT + Vector3(0, 1, -9.75), Vector3(2.4, 2, 0.5))
	_shut_solid = boxes.slice(was)
	_open = 0.0 if shut else 1.0
	_want = _open
	AttackShuttle.hatch(ship, _open)
	for b in (_ramp_solid if shut else _shut_solid):
		boxes.erase(b)
	floor_at = _floor
	for i in 4:
		var o := ShipKit.lamp(ship, AttackShuttle.spot(ship, "Lamp%d" % (i + 1)).origin, Color(1.0, 0.93, 0.82), 0.75, 3.2, false)
		_lights.hold.append([o, 0.75])
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(ship, "Engine%d" % (i + 1)).origin, 0.2, Color(0.62, 0.84, 1.0), float(i) * 2.3)
		e.visible = false
		ship.add_child(e)
		_burners.append(e)
	_glare = ShipKit.lamp(ship, Vector3(0, 2.0, 11.0), Color(0.6, 0.82, 1.0), 0.0, 9.0, false)
	_glare.visible = false


## Below the two fighters, where Hunker shows them to you (story/side/wings_gift.txt).
func _under_the_wings() -> void:
	var b: Vector3 = FlightDeck.BERTHS[0]
	mark("wing_h", Vector3(8.15, 0, 1.15), 62.0)
	mark("wing_you", Vector3(6.55, 0, 2.55), 128.0)
	mark("wing_in", Vector3(5.6, 0, 8.2), 180.0)
	mark("her", b + Vector3(-0.6, 0.2, -1.6), 0.0)                 # yours, and the other one: what he points at
	mark("her_2", FlightDeck.BERTHS[1] + Vector3(-0.6, 0.2, -1.6), 0.0)
	mark("ladder", Vector3(FlightDeck.LADDER.x - 0.95, 0, FlightDeck.LADDER.z), 90.0)
	mark("ladder_2", Vector3(FlightDeck.LADDER.x - 2.0, 0, FlightDeck.LADDER.z + 0.3), 90.0)
	camera("wings", Vector3(7.9, 1.2, 7.4), Vector3(8.9, 2.75, 0.4), 60.0)
	camera("wings_2", Vector3(9.55, 1.62, 3.55), Vector3(7.35, 1.5, 1.35), 46.0)
	camera("wings_you", Vector3(8.9, 1.7, -0.4), Vector3(6.7, 1.45, 2.3), 46.0)
	camera("wings_ship", Vector3(8.6, 1.4, -2.6), Vector3(12.1, 4.6, 4.2), 50.0)
	cams["wings_ship"].thing = true
	camera("wings_both", Vector3(16.5, 6.7, 11.4), Vector3(12.1, 4.2, -1.0), 54.0)
	cams["wings_both"].thing = true
	camera("wings_go", Vector3(10.6, 1.45, 11.5), "hunker", 50.0)
	for e in [[Vector3(4.4, 8.2, -2.4), Vector3(8.4, 1.2, 2.0), Color("ffe3bf"), 9.0, 40.0, 14.0]]:
		var l := ShipKit.spot(self, e[0], e[1], e[2], e[3], e[4], e[5], true)
		l.distance_fade_enabled = false
		l.set_meta("on", e[1])
		_lights.key.append([l, float(e[3])])


func _nothing() -> void:
	for n in root.get_children():
		var called := String(n.name)
		if called in ["ParkedGunship", "FuelHose"] or called.begins_with("PadLine") or called.begins_with("PadBlock"):
			(n as Node3D).visible = false
	for b in info.gunship_boxes:
		boxes.erase(b)


## The floor: the deck, her ramp with its foot rounded off, her hold.
func _floor(p: Vector2) -> float:
	var x := p.x - AT.x
	var z := p.y - AT.z
	if ship == null or _gone >= 0.0 or absf(x) > 1.2 or z > -2.2 or z < -13.3 or (_open < 0.5 and z < -9.6):
		return 0.0
	return CineShuttle.rise(x, z)


# ---------------------------------------------------------------- light

## Lamps that throw the men's shadows, one where each scene is likely to be.
func _keys(shuttle: bool) -> void:
	var at := [
		[Vector3(1.6, 6.2, 9.4), Vector3(2.4, 0, 12.8), Color("ffe3bf"), 6.5, 46.0, 9.5],        # the consoles and the lift
		[Vector3(-7.4, 6.6, -10.6), Vector3(-9.9, 0, -12.6), Color("dfe9ff"), 6.0, 42.0, 9.0]]    # the lockers
	if shuttle:
		at.append([AT + Vector3(-4.6, 7.4, -16.2), AT + Vector3(0.2, 0.2, -12.4), Color("ffe6c4"), 11.0, 44.0, 13.0])     # the ramp
		at.append([AT + Vector3(7.5, 8.6, 14.0), AT + Vector3(1.5, 0, 9.8), Color("cfe0ff"), 7.0, 42.0, 13.0])       # her engines
	else:
		at.append([Vector3(6.4, 7.0, -3.0), Vector3(2.0, 0, -3.6), Color("ffe6c4"), 8.0, 44.0, 11.0])       # the gunship's door
	at.append([Vector3(-3.0, 8.4, -31.0), Vector3(0.5, 0, -27.0), Color("a8ccff"), 8.0, 46.0, 13.0])      # the mouth
	for e in at:
		var l := ShipKit.spot(self, e[0], e[1], e[2], e[3], e[4], e[5], true)
		l.distance_fade_enabled = false
		l.set_meta("on", e[1])
		# (her walls stop these two: from inside her you see the deck they light)
		l.set_meta("deck", shuttle and (e[1] as Vector3).z < AT.z - 12.0)
		_lights.key.append([l, float(e[3])])


func _beacon_lamps() -> void:
	for i in 2:
		var hub := Node3D.new()
		hub.position = HangarBay.BEACONS[i]
		hub.visible = false
		add_child(hub)
		var beam := SpotLight3D.new()
		beam.light_color = RED
		beam.spot_range = 30.0
		beam.spot_angle = 36.0
		beam.spot_angle_attenuation = 0.8
		beam.spot_attenuation = 0.6
		beam.rotation_degrees.x = -18.0
		hub.add_child(beam)
		var lens := CineKit.glow(0.9, RED, 1.0, 1.0)
		lens.position.z = -0.25
		hub.add_child(lens)
		_beacons.append([hub, beam, 2.4 * i])


func _light(delta: float, now := false) -> void:
	# Is the picture taken from inside her?
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var want := 0.0
	if ship != null and cam != null:
		var q := cam.global_position - ship.global_position
		want = 1.0 if absf(q.x) < 1.15 and q.y > 0.9 and q.y < 3.6 and q.z > -9.6 and q.z < -2.2 else 0.0
	if now or want != _inside or _red != _red_to:
		_inside = want
		_red = _red_to if now else move_toward(_red, _red_to, delta / 0.7)
		for k in _lights:
			var part := lerpf(float(OUT[k]), float(IN[k]), _inside)
			if k == "high" or k == "low":
				part *= calm * (1.0 - 0.62 * _red)
			elif k == "key":
				part *= lerpf(1.0, 0.72, 1.0 - calm) * (1.0 - 0.45 * _red)
			for e in _lights[k]:
				var l: Light3D = e[0]
				var mine := part if _inside < 0.5 or not l.get_meta("deck", false) else calm * (1.0 - 0.45 * _red)
				l.light_energy = float(e[1]) * mine
				l.visible = mine > 0.001
				l.set_meta("part", mine)
	# A shadow costs a second drawing of all the lamp lights: only the one
	# nearest to the picture's middle throws any, and what else is close to it.
	if cam != null:
		var mid := cam.global_position - cam.global_basis.z * 5.0
		var least := 12.5
		for e in _lights.key:
			if (e[0] as Light3D).visible:
				least = minf(least, ((e[0] as Light3D).get_meta("on") as Vector3).distance_to(mid))
		for e in _lights.key:
			var l: Light3D = e[0]
			var d := (l.get_meta("on") as Vector3).distance_to(mid)
			LampShadows.want(l, l.visible and (_inside > 0.5 or d <= least or d < 7.0))
	for b in _beacons:
		var hub: Node3D = b[0]
		hub.visible = _red > 0.01 and _inside < 0.5
		if hub.visible:
			hub.rotation.y = TAU * t / 1.5 + float(b[2])
			(b[1] as Light3D).light_energy = 11.0 * _red


# ---------------------------------------------------------------- where they stand

func _marks() -> void:
	mark("lift", Vector3(ShipDecks.HG_LIFT_X, 0, 13.1), 180.0)
	mark("lift2", Vector3(ShipDecks.HG_LIFT_X + 1.1, 0, 12.7), 190.0)
	mark("lift3", Vector3(ShipDecks.HG_LIFT_X - 1.0, 0, 12.5), 170.0)
	mark("console", ShipDecks.CONSOLE_AT + Vector3(0, 0, -0.98), 0.0)            # at it, his back to the pad
	mark("console_by", ShipDecks.CONSOLE_AT + Vector3(-1.15, 0, -1.25), 40.0)
	mark("squads", ShipDecks.TEAMS_AT + Vector3(0.1, 0, -1.35), 0.0)
	mark("squads2", ShipDecks.TEAMS_AT + Vector3(-1.25, 0, -0.9), 60.0)
	mark("squads3", ShipDecks.TEAMS_AT + Vector3(1.3, 0, -0.8), -65.0)
	mark("craft", ShipDecks.CRAFT_AT + Vector3(0.28, 0, 0.98), 196.0)
	mark("rack", ShipDecks.RACK_AT + Vector3(0.8, 0, 0.4), -90.0)
	mark("rack2", ShipDecks.RACK_AT + Vector3(0.8, 0, -0.45), -90.0)
	mark("rack3", ShipDecks.RACK_AT + Vector3(0.85, 0, 1.3), -90.0)
	mark("lockers", ShipDecks.RACK_AT + Vector3(2.0, 0, 2.2), 110.0)
	mark("workshop", Vector3(-13.6, 0, 3.4), -90.0)
	mark("cargo", Vector3(14.6, 0, 6.2), 90.0)
	mark("aft", Vector3(1.6, 0, 11.0), 180.0)
	mark("aft2", Vector3(3.4, 0, 10.6), 200.0)
	mark("port", Vector3(-9.4, 0, 1.0), 180.0)
	mark("starboard", Vector3(9.2, 0, 1.0), 180.0)
	mark("starboard2", Vector3(6.2, 0, -12.5), 230.0)
	mark("mouth", Vector3(0.6, 0, -29.6), 180.0)
	mark("mouth2", Vector3(-1.0, 0, -29.0), 170.0)
	mark("mouth_in", Vector3(0, 0, -26.0), 0.0)
	# a few of you before the lift, the shuttle's tail behind them (story/veteran/hangar.txt)
	mark("perch", AT + Vector3(-4.7, 0, -1.2), 100.0)
	mark("talk_you", Vector3(4.65, 0, 11.75), 182.0)
	mark("talk_hunker", Vector3(3.45, 0, 10.30), 62.0)
	mark("talk_minks", Vector3(5.95, 0, 10.35), -52.0)
	mark("talk_vale", Vector3(4.55, 0, 9.35), 2.0)
	mark("talk_take", Vector3(4.32, 0, 9.72), -54.0)                            # a step nearer to Hunker
	mark("talk_by", Vector3(2.75, 0, 11.35), 130.0)                             # who comes in later, by Hunker's side
	# before her ramp (ready.txt, flour.txt)
	mark("go_you", Vector3(0.95, 0, -19.45), -10.0)
	mark("go_pilot", Vector3(0.15, 0, -17.35), 165.0)
	mark("go_hunker", Vector3(-0.98, 0, -17.05), 130.0)
	mark("go_minks", Vector3(-1.45, 0, -18.95), 40.0)
	mark("go_close", Vector3(-0.32, 0, -17.90), 40.0)                           # in front of the pilot, near enough for a hand on his shoulder
	mark("go_lunch", Vector3(1.22, 0, -17.72), -70.0)
	mark("go_vale", Vector3(2.95, 0, -16.10), 190.0)
	mark("kit", Vector3(2.90, 0, -16.98), 186.0)
	mark("kit_masks", Vector3(3.35, 0.95, -17.0), 0.0)                          # what Vale points at
	mark("kit_cutter", Vector3(2.55, 0.85, -17.0), 0.0)
	mark("kit_flare", Vector3(2.10, 0.80, -17.1), 0.0)
	mark("dust_first", Vector3(0.52, 0, -17.05), 176.0)
	mark("dust_second", Vector3(-0.62, 0, -17.12), 170.0)
	mark("dusted", Vector3(-0.05, 0, -17.2), 0.0)
	mark("dust_chime", Vector3(0.05, 0, -19.25), 0.0)
	mark("sack", Vector3(-0.53, 0, -18.93), 97.0)
	mark("stew", Vector3(-1.55, 0, -18.78), 62.0)
	mark("dust_you", Vector3(2.15, 0, -18.95), -52.0)
	mark("dust_minks", Vector3(2.75, 0, -17.55), -78.0)
	mark("dust_vale", Vector3(-2.35, 0, -17.25), 122.0)
	mark("dust_by", Vector3(-1.45, 0, -20.05), 35.0)
	mark("case", Vector3(-1.98, 0, -17.95), 30.0)
	if ship == null:
		mark("door", Vector3(1.9, 0, -3.0), -90.0)
		mark("door2", Vector3(3.0, 0, -1.6), -120.0)
		mark("tail", Vector3(0.8, 0, 6.6), 200.0)
		return
	var on := func(called: String, x: float, z: float, yaw: float, y := 0.0) -> void:
		mark(called, AT + Vector3(x, y, z), yaw)
	on.call("ramp", 0.0, -13.7, 0.0)                    # at its foot, about to go up
	on.call("ramp2", -1.1, -14.2, 10.0)
	on.call("ramp3", 1.1, -14.5, -10.0)
	on.call("ramp4", 0.1, -15.1, 0.0)
	on.call("ramp_side", 1.75, -12.7, -84.0)            # beside it, waving them up
	on.call("ramp_side2", -1.85, -12.3, 80.0)
	on.call("ramp_out", 0.0, -14.6, 180.0)              # down it, his back to her
	on.call("ramp_mid", 0.0, -10.9, 0.0, AttackShuttle.floor_at(-10.9))
	on.call("ramp_off", 0.0, -10.9, 180.0, AttackShuttle.floor_at(-10.9))      # ... on his way out of her
	on.call("ramp_top", 0.0, -8.7, 180.0, AttackShuttle.FLOOR)
	on.call("engine", 6.9, 8.6, -80.0)
	on.call("engine2", -6.9, 8.4, 80.0)
	on.call("behind", 0.0, 11.6, 180.0)
	on.call("nose", 3.3, -10.2, -65.0)
	on.call("hold", 0.0, -5.0, 180.0, AttackShuttle.FLOOR)
	on.call("hold2", 0.0, -3.4, 180.0, AttackShuttle.FLOOR)
	on.call("hold3", 0.0, -7.2, 0.0, AttackShuttle.FLOOR)
	for i in 12:
		var p := AttackShuttle.spot(ship, "Place%d" % (i + 1))
		on.call("place%d" % (i + 1), p.origin.x, p.origin.z, rad_to_deg(atan2(p.basis.z.x, p.basis.z.z)), AttackShuttle.FLOOR)
	for i in 6:
		var p := AttackShuttle.spot(ship, "Seat%d" % (i + 1))
		on.call("seat%d" % (i + 1), p.origin.x, p.origin.z, rad_to_deg(atan2(p.basis.z.x, p.basis.z.z)), AttackShuttle.FLOOR)
	# the first two from Kamino, and the private they take for the General (pods/plain_white)
	mark("white_1", Vector3(-4.0, 0, -17.75), 268.0)
	mark("white_2", Vector3(-3.85, 0, -18.95), 272.0)
	mark("white_by", Vector3(-5.75, 0, -18.25), 88.0)
	mark("white_near", Vector3(-5.35, 0, -18.25), 88.0)
	mark("white_back", Vector3(-10.5, 1.5, -17.6), 0.0)             # what is behind him: nothing much
	mark("white_sgt", Vector3(-4.75, 0, -20.35), 22.0)
	var press := AttackShuttle.hatch_place(ship)
	mark("hatch", AT + press.origin, 90.0)              # at the button that shuts it


func _cameras() -> void:
	var span := func(x0: float, x1: float, z0: float, z1: float) -> AABB:
		return AABB(Vector3(x0, -1, z0), Vector3(x1 - x0, 1.9 if ship == null else 1.7, z1 - z0))
	var nose := AT.z - 9.0
	if ship != null:
		# her hold is a room of its own (its floor is a metre up)
		var hold := AABB(AT + Vector3(-1.2, 0.95, -9.3), Vector3(2.4, 3, 7.2))
		camera("hold", AT + Vector3(0.0, 2.72, -2.95), AT + Vector3(0, 1.85, -8.0), 52.0, hold)
		camera("hold_in", AT + Vector3(0.42, 2.72, -8.05), AT + Vector3(-0.1, 1.9, -3.5), 60.0)
		camera("hatch", AT + Vector3(-0.5, 2.66, -6.2), AT + Vector3(0.36, 1.95, -9.1), 58.0)
		camera("cockpit", AT + Vector3(1.9, 4.75, -10.6), AT + Vector3(0, 4.6, -7.6), 38.0)
		_eyes = ["hold", "hold_in", "hatch", "cockpit"]
		camera("ramp", AT + Vector3(4.3, 2.9, -16.6), AT + Vector3(-0.1, 1.35, -11.6), 50.0, AABB(Vector3(-8, -1, -24), Vector3(16, 4, 24.0 + nose + 1.4)))
		camera("ramp_low", AT + Vector3(-2.5, 1.45, -16.2), AT + Vector3(0.1, 1.5, -11.4), 46.0)
		camera("white", Vector3(-1.45, 1.85, -22.3), Vector3(-4.15, 1.2, -18.4), 46.0)
		camera("white_2", Vector3(-7.6, 1.85, -21.2), Vector3(-4.1, 1.3, -17.9), 50.0)
		camera("white_3", Vector3(-5.75, 1.72, -15.5), Vector3(-2.75, 1.32, -16.95), 50.0)
		camera("engine", Vector3(10.6, 3.0, 11.6), "lead", 50.0, span.call(2.0, 15.0, 1.0, 9.5))
		camera("leaves", Vector3(-8.0, 1.7, -25.0), AT + Vector3(0, 4.0, -4.0), 56.0)
	else:
		camera("door", Vector3(4.3, 1.9, 2.1), Vector3(1.75, 1.15, -3.2), 54.0, span.call(0.5, 9.0, -9.0, 3.4))      # (from under her wing)
		camera("ramp", Vector3(5.4, 2.9, -19.5), "lead", 52.0, span.call(-9.0, 9.0, -24.0, -9.0))
		camera("engine", Vector3(8.6, 3.0, 9.4), "lead", 50.0, span.call(-6.0, 8.0, 3.4, 9.5))
	camera("talk", Vector3(7.75, 1.95, 13.0), Vector3(3.9, 1.22, 9.9), 50.0)
	camera("talk_2", Vector3(1.35, 1.75, 9.0), Vector3(4.2, 1.38, 11.6), 52.0)
	camera("talk_book", Vector3(5.1, 1.64, 11.15), Vector3(3.15, 1.46, 10.2), 46.0)
	camera("talk_minks", Vector3(3.3, 1.66, 11.5), Vector3(5.9, 1.32, 10.6), 48.0)
	camera("talk_vale", Vector3(5.65, 1.66, 11.8), Vector3(3.95, 1.46, 9.85), 48.0)
	camera("go", Vector3(4.9, 2.05, -21.3), Vector3(0.75, 1.2, -16.9), 50.0)
	camera("go_2", Vector3(-0.12, 1.68, -19.45), Vector3(-0.38, 1.40, -17.2), 46.0)
	camera("go_close", Vector3(1.75, 1.64, -19.25), Vector3(-0.15, 1.46, -17.35), 44.0)
	camera("go_face", Vector3(0.95, 1.62, -18.85), Vector3(0.05, 1.5, -17.35), 42.0)
	camera("go_kit", Vector3(1.5, 1.85, -19.6), Vector3(2.82, 1.2, -16.3), 50.0)
	camera("dust", Vector3(2.0, 1.62, -21.5), Vector3(0.12, 1.3, -17.4), 50.0)
	camera("dust_2", Vector3(1.38, 1.55, -19.15), Vector3(-0.12, 1.36, -17.0), 52.0)
	camera("dust_low", Vector3(0.42, 1.62, -17.5), Vector3(-1.12, 1.45, -19.2), 52.0)
	camera("dust_you", Vector3(0.55, 1.6, -17.55), Vector3(2.75, 1.45, -18.2), 50.0)
	camera("dust_long", Vector3(0.9, 1.5, -18.75), Vector3(-2.35, 1.32, -17.32), 44.0)
	camera("dust_case", Vector3(-0.28, 1.52, -18.42), Vector3(-2.2, 1.17, -17.42), 56.0)
	camera("perch", AT + Vector3(-8.1, 1.75, 1.9), AT + Vector3(-1.2, 0.95, -3.4), 50.0)
	camera("perch_face", AT + Vector3(-2.75, 1.32, -2.35), AT + Vector3(-4.7, 1.02, -1.15), 40.0)
	var perch: Transform3D = marks["perch"]
	camera("perch_page", perch * Vector3(-0.085, 1.00, 0.335), perch * Vector3(-0.085, 0.665, 0.365), 38.0)
	cams["perch_page"].thing = true
	camera("lift", Vector3(9.4, 2.9, 8.2), "lead", 50.0, span.call(3.6, 12.0, 9.5, 15.5))
	camera("aft", Vector3(-4.6, 2.9, 8.6), "lead", 52.0, span.call(-6.0, 3.6, 9.5, 15.5))
	camera("console", ShipDecks.CONSOLE_AT + Vector3(-1.75, 1.75, -2.9), ShipDecks.CONSOLE_AT + Vector3(0.1, 1.45, -0.7), 46.0)
	camera("squads", ShipDecks.TEAMS_AT + Vector3(2.3, 1.95, -2.9), ShipDecks.TEAMS_AT + Vector3(0, 1.2, -0.5), 46.0)
	camera("lockers", Vector3(-6.7, 2.9, -8.4), "lead", 52.0, span.call(-12.0, -6.2 if ship != null else -4.5, -18.0, -7.0))
	camera("port", Vector3(-13.2, 3.0, 7.6), "lead", 52.0, span.call(-17.0, -5.5, -7.0, 15.5))
	camera("starboard", Vector3(13.6, 3.0, -9.6), "lead", 52.0, span.call(5.0, 17.0, -24.0, 9.5))
	camera("mouth", Vector3(5.4, 2.7, -23.2), "lead", 52.0, span.call(-17.0, 17.0, -34.0, -21.0))


# ---------------------------------------------------------------- what happens

func cue(what: String, args := []) -> bool:
	var a := String(args[0]) if args.size() > 0 else ""
	match what:
		"ramp":
			if ship == null:
				return false
			_want = 0.0 if a == "shut" else 1.0
			if _want != _open:
				Sfx.play_at("ramp_move", ship, 0.0)
				for b in _shut_solid + _ramp_solid:
					boxes.erase(b)
				boxes.append_array(_shut_solid if _want == 0.0 else _ramp_solid)
			else:
				done.emit("ramp")
		"engines":
			if ship == null:
				return false
			_burn_to = 0.0 if a == "off" else 1.0
			if _burn_to > _burn:
				Sfx.play_at("shuttle_start", ship, -2.0)
				if _hum == null:
					_hum = Sfx.loop_at("shuttle_in", ship, -6.0, 8.0)
		"mouth":
			_up_to = 0.0 if a == "open" else 1.0
			Sfx.play_at("shield_down" if a == "open" else "shield_raise", root, 0.0)
		"alarm":
			_red_to = 0.0 if a == "off" else 1.0
		"quiet":
			calm = 1.0 if a == "off" else 0.42
			_inside = -1.0
		"pilot":
			_seat(a)
		"leave":
			_leave()
		"kit", "sack", "case", "crate":
			_set_out(what, a != "off")
		"flight":
			_flight_gear(a)
		"flour":
			_flour_over_them()
		"stew":
			if stew != null:
				stew.gesture(a)
		_:
			return acts.cue(what, args)
	return true


# ---------------------------------------------------------------- before Christophsis

func _enter_tree() -> void:
	acts.stage = get_parent().get_parent() as LiveStage if get_parent() != null else null


## What a scene wants to have standing by the ramp.
func _set_out(what: String, on: bool) -> void:
	match what:
		"kit":
			if _kit != null:
				_kit.queue_free()
				_kit = null
			if on:
				_kit = VetAboardKit.table(self, marks["kit"])
		"case":
			if _case != null:
				_case.queue_free()
				_case = null
			if on:
				_case = VetKit.long_case(self, Vector3.ZERO)
				_case.transform = (marks["case"] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0.135, 0))
		"crate":
			var on_: Transform3D = marks["perch"]
			VetProps.put_solid(self, self, "crate_wood", on_ * Vector3(0, 0, -0.06), rad_to_deg(on_.basis.get_euler().y), 1.24)
		"sack":
			if flour != null or not on:
				return
			var at: Transform3D = marks["sack"]
			VetProps.put_solid(self, self, "crate_wood", at.origin, rad_to_deg(at.basis.get_euler().y), 1.0)
			flour = VetAboardFlour.make(self, acts, at * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0, 0.334, 0)), marks["dusted"].origin)
			flour.over.connect(func(): done.emit("flour"))
			stew = ShipStew.create()
			stew.transform = marks["stew"]
			add_child(stew)
			if acts.stage != null:
				acts.stage._take_in("stew", stew)
			else:
				men["stew"] = stew


func _flour_over_them() -> void:
	if flour == null:
		_set_out("sack", true)
	flour.throw("chime", "first", "second")


## The new pilot in what Hunker found him.
func _flight_gear(id: String) -> void:
	var m := acts.man(id)
	if m == null or m.man == null:
		return
	var look := VetMen.look(id)
	if look == "" or look == m.man.outfit:
		return
	var rig := LiveStage.dressed(acts.stage.cast_of(m.id), look, false)
	rig.transform = m.rig.transform
	add_child(rig)
	m.rig.queue_free()
	m.foot = null
	LiveStage.show_up(rig)
	m.wear(rig)
	m._stand(0.0)


## Somebody at her controls: the cockpit is behind dark glass until then.
func _seat(id: String) -> void:
	if ship == null:
		return
	if id == "off":
		if cab != null:
			cab.shut()
			cab = null
		return
	if cab == null:
		cab = ShuttleCockpit.on(ship)
	var rig := TrooperRig.create(LiveStage.CLONE, Color.WHITE, Guns.plain(VnBust.look_of(id if id != "" else "hunker")), false)
	cab.seat(rig)
	cab.power(1.0)
	LiveStage.show_up(rig)


func _leave() -> void:
	if ship == null or _gone >= 0.0:
		return
	_gone = 0.0
	_want = 0.0
	if _burn_to < 1.0:
		cue("engines", ["on"])
	cue("mouth", ["open"])
	Sfx.play_at("shuttle_leave", ship, 0.0)


func tick(delta: float) -> void:
	super(delta)
	acts.tick(delta)
	if flour != null:
		flour.tick(delta)
	if stew != null and acts.stage != null:
		var s: LiveMan = acts.stage._spoke
		stew.sees = s.eyes() if s != null and s.rig != stew and is_instance_valid(s.rig) else Vector3.INF
	RoomDressing.animate(info, t)
	for c in get_children():
		# (none on her ramp or in her hold: that floor isn't level)
		if c is TrooperRig and c.visible and not c.has_meta("holo") and _floor(Vector2(c.position.x, c.position.z)) < 0.01:
			shade.keep(c, 0.0)
	if _open != _want:
		_open = move_toward(_open, _want, delta / RAMP_T)
		AttackShuttle.hatch(ship, _open)
		if _open == _want:
			if _gone < 0.0:
				Sfx.play_at("ramp_thud", ship, 0.0)
			done.emit("ramp")
	if _burn != _burn_to:
		_burn = move_toward(_burn, _burn_to, delta / 2.4)
		for e: Node3D in _burners:
			e.visible = _burn > 0.01
			for part in e.get_children():
				((part as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 0.7 * _burn)
		_glare.visible = _burn > 0.01
		_glare.light_energy = 2.6 * _burn
		if _hum != null:
			_hum.volume_db = lerpf(-40.0, 0.0, sqrt(_burn))
	if _up != _up_to:
		_up = move_toward(_up, _up_to, delta / 0.8)
		_shield.set_shader_parameter("tint", Color(0.30, 0.62, 1.0) * _up)
	_light(delta)
	if _gone >= 0.0:
		_fly(delta)


func _is_aboard(n: Node) -> bool:
	if not n is TrooperRig:
		return false
	var p := (n as Node3D).position - ship.position
	return absf(p.x) < 1.3 and p.y > 0.7 and p.z > -9.8 and p.z < -2.0


## Up off her legs, a moment of hanging there, and out.
func _fly(delta: float) -> void:
	_gone += delta
	var up := 1.5 * smoothstep(0.6, 3.2, _gone)
	var out := maxf(0.0, _gone - 2.8)
	var to := AT + Vector3(0.05 * sin(_gone * 1.3) * up, up + 0.04 * sin(_gone * 2.1) * up, -1.9 * out * out - 0.25 * pow(out, 3.0))
	ShipDecks.shade_of(ship, 1.0 - clampf(up / 1.2, 0.0, 1.0))
	var aboard := get_children().filter(_is_aboard)
	# (you, looking out of your own eyes: her hatch is shut, you only hear it)
	if aboard.any(func(n: Node) -> bool: return not (n as Node3D).visible):
		to = ship.position
	var by := to - ship.position
	ship.position = to
	ship.rotation = Vector3(-0.035 * smoothstep(2.8, 4.2, _gone), 0, 0.012 * sin(_gone * 1.7) * minf(up, 1.0))
	AttackShuttle.legs(ship, 1.0 - smoothstep(2.2, 3.8, _gone))
	for n in aboard:
		(n as Node3D).position += by
	for c in _eyes:
		cams[c].at += by
		if cams[c].room is AABB:
			cams[c].room = AABB((cams[c].room as AABB).position + by, (cams[c].room as AABB).size)
		if cams[c].look is Vector3:
			cams[c].look += by
	if _gone - delta < 9.0 and _gone >= 9.0:
		done.emit("leave")
		ship.visible = _inside > 0.5
