class_name VetFlatKit
extends RefCounted
## Ferris Odom's flat, forty floors up: what stands where, how big it is, and
## the line the shot comes in on. The window is the wall at -z, his front door
## is in the wall at +z, the kitchen is on the right and the shelf with the tin
## on the left. vet_flat.gd plays in it, vet_floor.gd crawls through it.
##
## Everything here is put up once and welded. What moves (the lamp over the
## table, the curtains, cups, the tin, the front door) stays by itself and
## comes back in the Dictionary build() returns.

const W := 7.0                        ## x: -3.5 to 3.5
const D := 6.0                        ## z: -3 (the window) to 3 (the door)
const H := 2.75
const SILL := 0.5                     ## the glass begins here ...
const TOP := 2.6                      ## ... and ends here
const GLASS := -3.06
const POSTS := [-3.44, -1.75, 0.55, 3.44]      ## the brass posts: three panes
const DOOR := Vector3(1.3, 0, 3.0)
const UP40 := 122.0                   ## how far down the street is

const HOLE := Vector3(1.51, 1.56, GLASS)       ## where the shot comes through the glass
const SHOT := Vector3(-0.4068, -0.2644, 0.8745)     ## and which way it goes
const FAR := 92.0                     ## metres from the hole to the man who fired it

const GOOD := Vector3(2.08, 0, -1.68)          ## the good chair, and which way it looks
const GOOD_YAW := -141.5
const HIS := Vector3(-0.72, 0, -2.15)          ## his own chair
const HIS_YAW := 76.0
const THIRD := Vector3(-0.8, 0, 0.35)
const THIRD_YAW := 137.0
const TABLE := Vector3(0.4, 0, -0.95)
const TABLE_TOP := 0.529
const SHELF := Vector3(-3.3, 0, -1.45)
const TIN := Vector3(-3.24, 1.238, -1.78)      ## on the shelf by the window
const COUNTER := 0.934
const KITCHEN := Vector2(0.14, 2.04)           ## the worktop: from this z to that
const BOILER := Vector3(3.28, COUNTER, 1.06)   ## the tea machine; its spout is over the cup
const CUP := Vector3(3.044, COUNTER + 0.0125, 1.06)
const TRAY := Vector3(0.498, 0.655, 0.165)     ## on the good chair's left arm (its own space): where he puts your cup
const HIS_STOOL := Vector3(-0.52, 0, -1.60)    ## the little table at his right hand, and how high it is
const HIS_TOP := 0.56
const PANEL := Vector3(2.20, 1.18, 3.0)        ## the switch of his front door
const PEGS := Vector3(2.86, 1.72, 2.95)
const HOLO := Vector3(-3.20, 0.932, 0.20)      ## his wife
const HELPER := Vector3(-3.06, 0, 1.86)
const CASE := Vector3(-0.35, 0.137, 2.68)
const LAMP := Vector3(0.4, H, -0.95)           ## over the table


## The man who fired it.
static func far_man() -> Vector3:
	return HOLE - SHOT * FAR


## Where your cup stands.
static func your_cup() -> Vector3:
	return GOOD + Basis(Vector3.UP, deg_to_rad(GOOD_YAW)) * TRAY


## hall: what little of the landing his doorway shows (not when the landing itself is there).
static func build(up: Node3D, place: LivePlace, state: String, rng: RandomNumberGenerator, hall := true) -> Dictionary:
	var out := {}
	var room := Node3D.new()
	room.name = "Room"
	up.add_child(room)
	VetFlatRoom.shell(room, rng, out, state == "shot")
	if hall:
		VetFlatRoom.hall(room)
	_things(room, state, rng, out)
	VetKit.weld(room)
	_window(up, out)
	_lights(up, out, state)
	_solids(place, state)
	return out


# ================================================================ what he has

static func _things(p: Node3D, state: String, rng: RandomNumberGenerator, out: Dictionary) -> void:
	var T := VetFlatThings
	var shot := state == "shot"
	var up := p.get_parent() as Node3D
	# ---- three chairs, no two the same, and the tea table
	out["good"] = T.chair_good(up, GOOD, GOOD_YAW)
	VetKit.weld(out.good)
	T.chair_his(p, HIS, HIS_YAW)
	T.chair_third(p, THIRD, THIRD_YAW)
	T.side_table(p, HIS_STOOL, HIS_TOP)
	out["table"] = T.tea_table(up, TABLE, 15)
	VetKit.weld(out.table)
	# ---- along the left wall: the rack with the tin, his cards from the customs office
	T.rack(p, SHELF, 90, VetProps.tops_of("shelf_worn"), rng)
	T.cards(p, Vector3(-3.2, 0, 0.55), 90)
	T.radio(p, Vector3(-3.2, 0.932, 0.86), 76)
	out["holo"] = T.holo(up, HOLO, not shot)
	# ---- the wall by the door
	out["chrono"] = T.chrono(up, Vector3(-2.55, 0, 2.77), 180)
	T.locker(p, Vector3(-1.55, 0, 2.68), 180)
	T.pegs(p)
	T.tank(p, Vector3(3.16, 0, 2.60))
	# ---- the kitchen corner
	T.kitchen(p, out)
	# ---- the lamp by the window, and what he's reading
	T.lamp(p, Vector3(-3.05, 0, -2.6), not shot)
	T.drum(p, Vector3(3.14, 0, -1.36))
	out["helper"] = VetFlatHelper.make(up, HELPER, 112.0, shot)


# ================================================================ the window and what is out there

static func _window(up: Node3D, out: Dictionary) -> void:
	var c := []
	for s in [-1.0, 1.0]:
		c.append(curtain(up, s))
	out["curtains"] = c


const CLOTH := "shader_type spatial; render_mode cull_disabled; uniform vec3 col; uniform sampler2D grime : source_color, filter_linear_mipmap; uniform float wind = 0.0; uniform float t = 0.0; uniform float side = 1.0; varying vec2 q;
vec3 bent(vec2 p) {
	float down = 1.0 - p.y;
	float fold = cos(p.x * 37.7 + side * 1.3) * 0.036 * (0.75 + 0.35 * down);
	float gust = wind * down * down;
	float w = sin(t * 3.1 + p.x * 5.0 + p.y * 4.0) * 0.5 + sin(t * 5.3 + p.x * 9.0 - p.y * 6.0) * 0.28 + sin(t * 1.3) * 0.35;
	float out_ = gust * (0.95 + 0.42 * w) + wind * down * 0.10 * sin(t * 7.7 + p.y * 9.0 + p.x * 3.0);
	float drop = out_ * out_ * 0.34;
	float in_ = p.x * 0.40 * (1.0 + 0.55 * gust);
	return vec3(-side * in_, (p.y - 1.0) * 2.12 + drop, fold * (1.0 - 0.4 * wind) + out_);
}
void vertex() {
	vec2 p = UV; q = p; vec3 a = bent(p); vec3 b = bent(p + vec2(0.01, 0.0)); vec3 c = bent(p + vec2(0.0, 0.01));
	VERTEX = a; NORMAL = normalize(cross(b - a, c - a)) * side * -1.0;
}
void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	float g = texture(grime, q * vec2(0.5, 2.0)).r;
	ALBEDO = col * (0.75 + 0.5 * g); ROUGHNESS = 0.95; SPECULAR = 0.1;
}"

## One curtain, drawn back to its end of the window. side: -1 left, 1 right.
static func curtain(up: Node3D, side: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 30
	var ny := 18
	for y in ny:
		for x in nx:
			for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2(float(x + e[0]) / nx, float(y + e[1]) / ny))
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3.ZERO)
	st.index()
	var m := MeshInstance3D.new()
	m.name = "Curtain"
	m.mesh = st.commit()
	m.custom_aabb = AABB(Vector3(-1.2, -2.3, -0.5), Vector3(2.4, 2.6, 2.4))
	m.material_override = CineKit.shader_mat(CLOTH, {"col": Vector3(0.17, 0.095, 0.055), "grime": load(VetKit.GRIME), "side": side})
	up.add_child(m)
	m.position = Vector3(side * (W / 2 - 0.05), TOP + 0.03, GLASS + 0.17)
	return m


const STREETS := "shader_type spatial; render_mode unshaded, blend_add, fog_disabled, depth_draw_never, shadows_disabled; varying vec3 w; void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { vec2 cell = vec2(58.0, 71.0); vec2 p = w.xz + vec2(9.0, 23.0); vec2 d = (0.5 - abs(fract(p / cell) - 0.5)) * cell; vec2 b = 13.0 + fwidth(p) * fwidth(p); vec2 s = exp(-d * d / b) * sqrt(13.0 / b); vec2 k = (fract(p.yx / 14.5) - 0.5) * 14.5; vec2 dots = exp(-k * k / (5.0 + fwidth(p.yx) * fwidth(p.yx))); vec2 run = smoothstep(0.75, 1.0, sin(p.yx * 0.05 + TIME * vec2(0.45, -0.38) + floor(p / cell + 0.5) * 2.4)); float on = dot(s, 0.30 + 0.70 * dots + 0.45 * run) * (0.75 + 0.35 * sin(p.x * 0.013) * sin(p.y * 0.017 + 1.0)); ALBEDO = vec3(1.0, 0.56, 0.27) * on * 0.34 * exp(-length(w - CAMERA_POSITION_WORLD) * 0.0036); }"
const HAZE := "shader_type spatial; render_mode unshaded, blend_mix, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled; uniform vec3 low = vec3(0.20, 0.36, 0.60); uniform vec3 band = vec3(0.42, 0.26, 0.20); varying vec3 d; void vertex() { d = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { float y = normalize(d).y; ALBEDO = low + band * exp(-pow((y - 0.005) * 16.0, 2.0)); ALPHA = smoothstep(-0.155, -0.052, y); }"

## The streets far down in the mist, and the haze in which the plains go over
## into the sky (VetKit.NIGHT has its colours).
## foot: how far down they are; sky: the colours of a night that has its own;
## all_round: streets on every side of the house.
static func streets(up: Node3D, foot := UP40, sky := {}, all_round := false) -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(1500, 1200) if not all_round else Vector2(2000, 2000)
	var round_ := CylinderMesh.new()
	round_.top_radius = 720.0
	round_.bottom_radius = 720.0
	round_.height = foot - 32.0
	round_.radial_segments = 72
	round_.rings = 1
	round_.cap_top = false
	round_.cap_bottom = false
	for e in [[flat, Vector3(0, -foot + 2.0, -550 if not all_round else 0), STREETS, 0], [round_, Vector3(0, -(foot + 32.0) / 2.0, 0), HAZE, -1]]:
		var m := MeshInstance3D.new()
		m.mesh = e[0]
		m.material_override = CineKit.shader_mat(e[2], sky if e[2] == HAZE else {})
		m.material_override.render_priority = e[3]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		up.add_child(m)
		m.position = e[1]


## The city out there, blue to the edge of the world. Returns what moves in it.
static func city(up: Node3D, env: Environment, rng: RandomNumberGenerator) -> Dictionary:
	var out := {"guns": [], "cars": []}
	var n := Node3D.new()
	n.name = "City"
	up.add_child(n)
	VetKit.night(n, env, -UP40)
	var rows := []
	var his := atan2(far_man().x, -far_man().z)
	for i in 84:
		var a := rng.randf_range(-1.25, 1.25)
		var d := lerpf(85.0, 640.0, pow(rng.randf(), 1.1))
		if d < 150.0 and absf(a) < 0.20:
			continue
		if d < 190.0 and absf(a - his) < 0.16:
			continue
		rows.append([sin(a) * d, -cos(a) * d, rng.randf_range(5.5, 10.5) * (1.0 + d / 800.0), rng.randf_range(55, 116) if rng.randf() < 0.62 else rng.randf_range(128, 215), 1.7 if d < 170.0 else 2.7])
	VetKit.towers(n, rng, -UP40, rows)
	# the one across the street, where he is
	var f := far_man()
	var away := Vector3(-SHOT.x, 0, -SHOT.z).normalized()
	VetKit.tower(n, rng, Vector3(f.x, -UP40, f.z) + away * 9.6, 8.6, UP40 + f.y + 12.0, 6, 0.0, 1.0, true)
	VetKit.weld(n)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the port: pads and floodlights, a long way down on the left
	for e in [[-150, -330], [-196, -352], [-120, -372], [-172, -300]]:
		VetKit.star(n, Vector3(e[0], -UP40 + 9.0, e[1]), 26.0, Color("ffd9a0"), false)
	for i in 5:
		VetKit.star(n, Vector3(-215 + i * 28, -UP40 + 6.0, -318 - (i % 2) * 34), 9.0, Color("ff8a4a") if i % 2 else Color("9fd0ff"), false)
	# the tanks, out on the plains
	for e in [[-260, -1180, 1.0], [-120, -1240, 0.6], [-330, -1210, 0.45], [40, -1260, 0.5]]:
		var s := VetKit.star(n, Vector3(e[0], -92, e[1]), 230.0 * e[2], Color("ffc27a"), false)
		(s.material_override as ShaderMaterial).set_shader_parameter("power", 0.0)
		out.guns.append(s)
	# and what flies between the towers at night
	for i in 7:
		var c := VetKit.star(n, Vector3.ZERO, 2.4 + rng.randf() * 1.6, Color("ffcf90") if i % 3 else Color("8fd0ff"), false)
		out.cars.append({"node": c, "a": Vector3(rng.randf_range(-330, -160), rng.randf_range(-70, 8), rng.randf_range(-330, -120)), "b": Vector3(rng.randf_range(160, 330), rng.randf_range(-70, 8), rng.randf_range(-330, -120)), "t": rng.randf(), "secs": rng.randf_range(34.0, 70.0), "back": i % 2 == 1})
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("37609a")
	env.fog_density = 0.0019
	env.fog_sky_affect = 0.0
	# (it's misty down between the towers: their feet stand in that)
	env.fog_height = -UP40 + 34.0
	env.fog_height_density = 0.05
	streets(n)
	env.ambient_light_color = Color("7a6248")
	env.ambient_light_energy = 0.6
	env.tonemap_exposure = 1.2
	return out


# ================================================================ light

static func _lights(up: Node3D, out: Dictionary, state: String) -> void:
	var shot := state == "shot"
	# the lamp over the table hangs on its wire and can swing
	var hang := Node3D.new()
	hang.name = "Lamp"
	up.add_child(hang)
	hang.position = LAMP
	var bulb := VetFlatThings.hanging(hang)
	for m in hang.get_children():
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (its shade sends most of it down, and that part throws the shadows: one
	# picture of the room where a bare bulb would need six)
	var on := ShipKit.spot(hang, Vector3(0, -0.60, 0), Vector3(0, -2.0, 0), Color("ffd296"), 1.1 if not shot else 0.95, 77.0, 6.6, true)
	on.spot_attenuation = 0.6
	on.spot_angle_attenuation = 0.55
	on.light_specular = 0.3
	on.shadow_bias = 0.03
	var up_too := ShipKit.lamp(hang, Vector3(0, -0.80, 0), Color("ffce90"), 1.2 if not shot else 0.8, 6.6, false)
	up_too.omni_attenuation = 0.7
	up_too.light_specular = 0.1
	out["hang"] = hang
	out["bulb"] = bulb
	out["lamp"] = on
	out["lamp_too"] = up_too
	out["corner_lamp"] = ShipKit.lamp(up, Vector3(-2.95, 1.56, -2.5), Color("ffc27a"), 1.7 if not shot else 1.4, 3.6, false)
	out["kitchen_lamp"] = ShipKit.lamp(up, Vector3(2.7, 2.15, 1.35), Color("ffd296"), 1.15 if not shot else 0.75, 3.6, false)
	out["hall_lamp"] = ShipKit.lamp(up, Vector3(DOOR.x + 0.2, 2.2, D / 2 + 1.5), Color("a9ccff"), 1.2, 3.4, false)
	# the city's blue on the floor and on whoever stands at the glass
	out["moon"] = ShipKit.spot(up, Vector3(1.9, 4.2, -7.4), Vector3(0.6, 0.2, -1.2), Color("7fb0ff"), 5.0 if not shot else 5.2, 40, 12.0, true)


# ================================================================ the long case, one that opens

## Drill bits, it says. Closed it's VetKit's; this one has a lid, and what is in
## it. Its long side lies along x. Shut it stands on its edge: tip() lays it on
## its back and open() swings the lid (0 to 1, both).
static func case_that_opens(up: Node3D) -> Dictionary:
	var out := {}
	var n := Node3D.new()
	n.name = "Case"
	up.add_child(n)
	n.position = Vector3(CASE.x, 0, CASE.z)
	var skin := VetKit.worn(Color("3b4148"), 0.5, 0.6, 0.5, 0.4, 0.0)
	var band := VetKit.worn(Color("20242a"), 0.5, 0.6, 0.4, 0.5, 0.0)
	var brass := VetKit.worn(Color("a07a36"), 0.5, 0.5, 0.3, 0.7, 0.0)
	var foam := VetKit.worn(Color("15171a"), 0.3, 0.8, 1.0, 0.0, 0.0)
	# (flat on its back: x along, y up, z across; the hinge is at the back, +z)
	var turn := Node3D.new()
	n.add_child(turn)
	var low := Node3D.new()
	turn.add_child(low)
	VetKit.box(low, Vector3(1.05, 0.012, 0.27), Vector3(0, 0.006, 0), skin)
	VetKit.box(low, Vector3(1.03, 0.03, 0.25), Vector3(0, 0.024, 0), foam)
	for s in [-1.0, 1.0]:
		VetKit.box(low, Vector3(1.05, 0.085, 0.012), Vector3(0, 0.0425, s * 0.129), skin)
		VetKit.box(low, Vector3(0.012, 0.085, 0.27), Vector3(s * 0.519, 0.0425, 0), skin)
	var lid := Node3D.new()
	turn.add_child(lid)
	lid.position = Vector3(0, 0.086, 0.135)
	VetKit.box(lid, Vector3(1.05, 0.012, 0.27), Vector3(0, 0.079, -0.135), skin)
	VetKit.box(lid, Vector3(1.03, 0.02, 0.25), Vector3(0, 0.066, -0.135), foam)
	for s in [-1.0, 1.0]:
		VetKit.box(lid, Vector3(1.05, 0.085, 0.012), Vector3(0, 0.0425, -0.135 + s * 0.129), skin)
		VetKit.box(lid, Vector3(0.012, 0.085, 0.27), Vector3(s * 0.519, 0.0425, -0.135), skin)
	for x in [-0.50, -0.30, 0.30, 0.50]:
		VetKit.box(low, Vector3(0.056, 0.088, 0.282), Vector3(x, 0.041, 0), band) if absf(x) > 0.4 else VetKit.box(low, Vector3(0.05, 0.088, 0.006), Vector3(x, 0.041, -0.139), band)
		VetKit.box(lid, Vector3(0.05, 0.088, 0.006), Vector3(x, 0.043, -0.274), band)
		VetKit.box(lid, Vector3(0.05, 0.006, 0.282), Vector3(x, 0.088, -0.135), band)
	for x in [-0.18, 0.18]:
		VetKit.box(lid, Vector3(0.06, 0.05, 0.008), Vector3(x, 0.012, -0.275), brass)
	VetKit.words(lid, "DRILL BITS", Vector3(0, 0.093, -0.135), 0, 0.0009, Color("b9ae92"), 48, 0.8).rotation_degrees = Vector3(-90, 180, 0)
	VetKit.weld(low)
	VetKit.weld(lid)
	out["node"] = n
	out["turn"] = turn
	out["lid"] = lid
	out["guns"] = []
	for i in 2:
		var g := TrooperRig.blaster_model(1.83)
		if g == null:
			continue
		low.add_child(g)
		g.rotation_degrees = Vector3(0, 90, 90)
		g.position = Vector3(-0.05 + i * 0.12, 0.062, -0.06 + i * 0.12)
		out.guns.append(g)
	# (and between them, a pistol)
	var pistol := Guns.model("dc17")
	if pistol != null:
		low.add_child(pistol)
		pistol.rotation_degrees = Vector3(0, 100, 90)
		pistol.position = Vector3(0.36, 0.058, -0.03)
		out.guns.append(pistol)
	case_set(out, 0.0, 0.0)
	return out


## tip: 0 it stands on its edge, 1 it lies on its back. lid: 0 shut, 1 open.
static func case_set(c: Dictionary, tip: float, lid: float) -> void:
	var turn: Node3D = c.turn
	# (it turns over its lower back edge)
	var a := deg_to_rad(90.0 * (1.0 - tip))
	turn.transform = Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, 0.137 * (1.0 - tip) , 0.085 * (1.0 - tip)))
	turn.position.y = 0.137 * sin(a)
	turn.position.z = 0.0
	(c.lid as Node3D).rotation.x = deg_to_rad(118.0 * lid)


# ================================================================ what you bump into

static func _solids(place: LivePlace, state: String) -> void:
	place.walls = [[Vector2(1, 0), W / 2 - 0.02], [Vector2(-1, 0), W / 2 - 0.02], [Vector2(0, 1), D / 2 - 0.02], [Vector2(0, -1), 2.70]]
	place.solid(GOOD, Vector3(0.86, 1, 0.92), GOOD_YAW)
	place.solid(HIS, Vector3(0.46, 1, 0.46), HIS_YAW)
	place.solid(THIRD, Vector3(0.74, 1, 0.84), THIRD_YAW)
	place.solid(SHELF, Vector3(1.22, 2, 0.40), 90)
	place.solid(Vector3(-3.2, 0, 0.55), Vector3(1.34, 1, 0.56), 90)
	place.solid(Vector3(-2.55, 0, 2.76), Vector3(0.62, 2, 0.44), 0)
	place.solid(Vector3(-1.55, 0, 2.68), Vector3(0.84, 2, 0.62), 0)
	place.solid(Vector3(3.24, 0, 1.09), Vector3(0.5, 1, 1.94), 0)
	place.post(Vector3(3.14, 0, -1.36), 0.22)
	place.post(Vector3(3.16, 0, 2.60), 0.24)
	place.solid(CASE, Vector3(1.05, 0.3, 0.2), 0)
	place.post(Vector3(-3.05, 0, -2.6), 0.12)
	place.post(HIS_STOOL, 0.18)
	place.post(HELPER, 0.27)
	place.floor_at = func(_p): return 0.0
	if state != "shot":
		place.post(TABLE, 0.42)
	else:
		place.post(TIPPED, 0.36)


const TIPPED := Vector3(-0.05, 0, -0.42)       ## the table, after
