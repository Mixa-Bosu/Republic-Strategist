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
const POT := Vector3(3.12, COUNTER, 1.22)      ## the teapot on the worktop
const CUP := Vector3(3.10, COUNTER, 0.86)      ## and your cup
const KETTLE := Vector3(3.2, COUNTER + 0.03, 0.42)
const YOUR_CUP := Vector3(1.78, SILL + 0.035, -2.86)     ## where he puts it down for you
const HIS_STOOL := Vector3(-0.52, 0, -1.62)
const CASE := Vector3(-0.35, 0.137, 2.68)
const LAMP := Vector3(0.4, H, -0.95)           ## over the table


## The man who fired it.
static func far_man() -> Vector3:
	return HOLE - SHOT * FAR


static func build(up: Node3D, place: LivePlace, state: String, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	var room := Node3D.new()
	room.name = "Room"
	up.add_child(room)
	_shell(room, rng)
	_hall(room)
	_things(room, place, state, rng, out)
	_no_shadows(room, ["Jar", "Books", "Plate", "Pan", "Pot", "Jug", "Thermos", "Tin", "Kettle", "Radio", "Suitcase"])
	VetKit.weld(room)
	_window(up, out)
	_lights(up, out, state)
	_solids(place, state)
	return out


## Small things cast none: nobody misses them, and each costs as much as a chair.
static func _no_shadows(p: Node3D, names: Array) -> void:
	for m in p.find_children("*", "MeshInstance3D", true, false):
		for n: String in names:
			if String(m.name).begins_with(n):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ================================================================ walls, floor, ceiling

static func _shell(p: Node3D, rng: RandomNumberGenerator) -> void:
	var wall := VetKit.worn(Color("9a7f5e"), 3.0, 0.35, 0.8, 0.0, 0.15)
	var wood := VetKit.worn(Color("5b3a22"), 0.9, 0.7, 0.45, 0.05, 0.1)
	var dark := VetKit.worn(Color("2a221c"), 2.0, 0.6, 0.6, 0.1, 0.1)
	var brass := VetKit.worn(Color("a07a36"), 1.5, 0.5, 0.3, 0.7, 0.0)
	VetKit.box(p, Vector3(W, 0.1, D), Vector3(0, -0.05, 0), wood)
	for i in 17:
		VetKit.box(p, Vector3(0.012, 0.004, D), Vector3(-W / 2 + i * W / 17 + 0.2, 0.002, 0), dark)
		VetKit.box(p, Vector3(W / 17, 0.004, 0.010), Vector3(-W / 2 + (i - 0.5) * W / 17 + 0.2, 0.002, rng.randf_range(-2.4, 2.4)), dark)
	# the rug
	VetKit.box(p, Vector3(3.9, 0.012, 2.9), Vector3(0.45, 0.006, -0.85), VetKit.worn(Color("56251f"), 0.5, 0.8, 0.95, 0.0, 0.0))
	VetKit.box(p, Vector3(3.55, 0.013, 2.55), Vector3(0.45, 0.008, -0.85), VetKit.worn(Color("70482e"), 0.5, 0.8, 0.95, 0.0, 0.0))
	VetKit.box(p, Vector3(3.2, 0.014, 2.2), Vector3(0.45, 0.009, -0.85), VetKit.worn(Color("5a2d25"), 0.5, 0.8, 0.95, 0.0, 0.0))
	# the mat inside the door
	VetKit.box(p, Vector3(1.72, 0.022, 0.62), Vector3(1.3, 0.011, 2.4), VetKit.worn(Color("5c4a33"), 0.25, 1.0, 0.98, 0.0, 0.0))
	VetKit.box(p, Vector3(1.6, 0.024, 0.5), Vector3(1.3, 0.012, 2.4), VetKit.worn(Color("443726"), 0.2, 1.0, 0.98, 0.0, 0.0))
	VetKit.box(p, Vector3(W, 0.1, D), Vector3(0, H + 0.05, 0), VetKit.worn(Color("6f604c"), 3.0, 0.4, 0.9, 0.0, 0.0))
	for z in [-1.6, 0.4, 2.2]:
		VetKit.box(p, Vector3(W, 0.10, 0.14), Vector3(0, H - 0.05, z), wood)
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.12, H, D + 0.3), Vector3(s * (W / 2 + 0.06), H / 2, 0), wall)
		VetKit.box(p, Vector3(0.05, 0.12, D), Vector3(s * (W / 2 - 0.02), 0.06, 0), wood)
		VetKit.box(p, Vector3(0.05, 0.06, D), Vector3(s * (W / 2 - 0.02), 1.05, 0), wood)
	# the wall with the front door in it
	var l := DOOR.x - 0.55
	var r := DOOR.x + 0.55
	for e in [[-W / 2, l], [r, W / 2]]:
		var mid: float = (e[0] + e[1]) / 2
		var wide: float = e[1] - e[0]
		VetKit.box(p, Vector3(wide, H, 0.12), Vector3(mid, H / 2, D / 2 + 0.06), wall)
		VetKit.box(p, Vector3(wide, 0.06, 0.05), Vector3(mid, 1.05, D / 2 - 0.02), wood)
		VetKit.box(p, Vector3(wide, 0.12, 0.05), Vector3(mid, 0.06, D / 2 - 0.02), wood)
	VetKit.box(p, Vector3(1.1, H - 2.14, 0.12), Vector3(DOOR.x, 2.14 + (H - 2.14) / 2, D / 2 + 0.06), wall)
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.09, 2.14, 0.16), Vector3(DOOR.x + s * 0.55, 1.07, D / 2 + 0.03), wood)
	VetKit.box(p, Vector3(1.2, 0.09, 0.16), Vector3(DOOR.x, 2.16, D / 2 + 0.03), wood)
	# under and over the window
	VetKit.box(p, Vector3(W, SILL - 0.02, 0.24), Vector3(0, (SILL - 0.02) / 2, GLASS - 0.02), wood)
	VetKit.box(p, Vector3(W, 0.035, 0.46), Vector3(0, SILL - 0.0175 + 0.018, GLASS + 0.17), wood)
	VetKit.box(p, Vector3(W, H - TOP, 0.2), Vector3(0, (H + TOP) / 2, GLASS), dark)
	for x in POSTS:
		VetKit.box(p, Vector3(0.07, TOP - SILL, 0.09), Vector3(x, (TOP + SILL) / 2, GLASS), brass)
	VetKit.box(p, Vector3(W, 0.03, 0.05), Vector3(0, SILL + 0.03, GLASS), brass)
	VetKit.box(p, Vector3(W, 0.03, 0.05), Vector3(0, TOP - 0.01, GLASS), brass)
	VetKit.rod(p, Vector3(-W / 2, TOP + 0.03, GLASS + 0.17), Vector3(W / 2, TOP + 0.03, GLASS + 0.17), 0.013, brass)


## What there is of the landing behind his door: a runner, a lamp, and the door
## of the woman across the hall.
static func _hall(p: Node3D) -> void:
	var wall := VetKit.worn(Color("4d5a6b"), 2.4, 0.6, 0.7, 0.05, 0.3)
	var floor_mat := VetKit.worn(Color("33404f"), 1.8, 0.6, 0.45, 0.1, 0.1)
	var dark := VetKit.worn(Color("20262e"), 1.6, 0.6, 0.5, 0.3, 0.2)
	var z := D / 2 + 0.12
	VetKit.box(p, Vector3(4.4, 0.1, 2.2), Vector3(DOOR.x, -0.05, z + 1.1), floor_mat)
	VetKit.box(p, Vector3(4.4, 0.012, 1.0), Vector3(DOOR.x, 0.006, z + 1.05), VetKit.worn(Color("5c2f2e"), 0.5, 0.8, 0.95, 0.0, 0.0))
	VetKit.box(p, Vector3(4.4, 0.1, 2.2), Vector3(DOOR.x, H + 0.05, z + 1.1), dark)
	VetKit.box(p, Vector3(4.4, H, 0.1), Vector3(DOOR.x, H / 2, z + 2.2), wall)
	VetKit.box(p, Vector3(4.4, 0.10, 0.04), Vector3(DOOR.x, 0.9, z + 2.14), dark)
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.1, H, 2.2), Vector3(DOOR.x + s * 2.2, H / 2, z + 1.1), wall)
	VetKit.box(p, Vector3(1.0, 2.1, 0.06), Vector3(DOOR.x + 0.25, 1.05, z + 2.14), VetKit.worn(Color("5b5148"), 2.0, 0.6, 0.5, 0.1, 0.2))
	for s in [-1.0, 1.0]:
		VetKit.box(p, Vector3(0.08, 2.14, 0.1), Vector3(DOOR.x + 0.25 + s * 0.54, 1.07, z + 2.12), dark)
	VetKit.box(p, Vector3(1.16, 0.08, 0.1), Vector3(DOOR.x + 0.25, 2.15, z + 2.12), dark)
	VetKit.glow_box(p, Vector3(0.5, 0.04, 0.1), Vector3(DOOR.x + 0.25, 2.42, z + 2.1), Color("a9ccff"), 1.6)


# ================================================================ what he has

static func _book_row(p: Node3D, rng: RandomNumberGenerator, at: Vector3, wide: float, tall := 0.26) -> void:
	# (books standing in a row along z, their backs to the room)
	var z := at.z - wide / 2
	while z < at.z + wide / 2 - 0.05:
		var w := rng.randf_range(0.022, 0.055)
		var h := rng.randf_range(0.66, 1.0) * tall
		if rng.randf() < 0.86:
			var col := Color(["6b3b2a", "35506a", "7a6a3a", "4a5a42", "8a7a62", "513040", "2f3f3c"][rng.randi() % 7])
			VetKit.box(p, Vector3(0.17, h, w), Vector3(at.x, at.y + h / 2, z + w / 2), VetKit.worn(col, 0.4, 0.5, 0.8, 0.0, 0.0), Vector3(rng.randf_range(-2.5, 2.5), 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			z += rng.randf_range(0.04, 0.12)
		z += w + 0.003


static func _picture(p: Node3D, which: int, at: Vector3, yaw: float, size: Vector2) -> void:
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	n.rotation_degrees.y = yaw
	VetKit.box(n, Vector3(size.x + 0.06, size.y + 0.06, 0.022), Vector3(0, 0, 0.011), VetKit.worn(Color("5a4120"), 0.6, 0.6, 0.45, 0.3, 0.0))
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/models/vet_flat_frames.jpg")
	mat.uv1_scale = Vector3(0.5, 0.5, 1)
	mat.uv1_offset = Vector3(0.5 * (which % 2), 0.5 * (which / 2), 0)
	mat.roughness = 0.35
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	m.position.z = 0.0235


static func _things(p: Node3D, place: LivePlace, state: String, rng: RandomNumberGenerator, out: Dictionary) -> void:
	var shot := state == "shot"
	var brass := VetKit.worn(Color("a07a36"), 1.5, 0.5, 0.3, 0.7, 0.0)
	var wood := VetKit.worn(Color("5b3a22"), 0.9, 0.7, 0.45, 0.05, 0.1)
	# ---- three chairs, no two the same, and the tea table
	out["good"] = VetProps.put(p.get_parent(), "chair_good", GOOD, GOOD_YAW)
	VetProps.put(p, "chair_wood", HIS, HIS_YAW)
	VetProps.put(p, "chair_arm", THIRD, THIRD_YAW)
	VetProps.put(p, "stool_wood", HIS_STOOL, 20)
	var table := VetProps.put(p.get_parent(), "tea_table", TABLE, 15)
	table.name = "Table"
	out["table"] = table
	# ---- the shelf by the window: books, a jar, and the tin
	VetProps.put(p, "shelf_worn", SHELF, 90)
	var tops := VetProps.tops_of("shelf_worn")
	for e in [[2, 0.02, 1.0], [3, -0.1, 0.8], [4, 0.0, 1.02], [5, 0.17, 0.62], [6, -0.18, 0.66]]:
		_book_row(p, rng, Vector3(SHELF.x + 0.02, tops[e[0]] + 0.003, SHELF.z + e[1]), e[2], 0.22 if int(e[0]) < 5 else 0.27)
	VetProps.put(p, "jar", Vector3(SHELF.x, tops[6], SHELF.z + 0.40), 0, 0.85)
	VetProps.put(p, "books_pile", Vector3(SHELF.x, tops[3], SHELF.z + 0.43), 80, 0.9)
	VetProps.put(p, "suitcase", Vector3(SHELF.x + 0.04, tops[7], SHELF.z + 0.1), 96)
	# ---- his old card cabinet from the customs office, with the radio on it
	VetProps.put(p, "drawers", Vector3(-3.2, 0, 0.55), 90)
	VetProps.put(p, "radio", Vector3(-3.2, 0.932, 0.85), 76)
	VetProps.put(p, "books_few", Vector3(-3.24, 0.932, 0.12), 90)
	_picture(p, 0, Vector3(-3.485, 1.62, 0.36), 90, Vector2(0.34, 0.42))
	_picture(p, 2, Vector3(-3.485, 1.70, 0.92), 90, Vector2(0.42, 0.32))
	# ---- the wall by the door
	out["clock"] = VetProps.put(p.get_parent(), "clock", Vector3(-2.55, 0, 2.76), 180)
	VetProps.put(p, "cabinet_blue", Vector3(-1.55, 0, 2.68), 180)
	_picture(p, 1, Vector3(-0.35, 1.62, 2.99), 180, Vector2(0.62, 0.46))
	# (hooks, and his old cap on one of them)
	VetKit.box(p, Vector3(0.62, 0.07, 0.03), Vector3(2.42, 1.72, 2.97), wood)
	for i in 4:
		VetKit.rod(p, Vector3(2.18 + i * 0.16, 1.70, 2.96), Vector3(2.18 + i * 0.16, 1.73, 2.89), 0.008, brass)
	_cap(p, Vector3(2.34, 1.62, 2.945))
	# ---- the kitchen corner
	for z in [0.62, 1.565]:
		VetProps.put(p, "cabinet_kitchen", Vector3(3.24, 0, z), -90)
	VetKit.box(p, Vector3(0.34, 0.03, 0.32), Vector3(3.2, COUNTER + 0.015, 0.42), VetKit.worn(Color("22262b"), 0.5, 0.6, 0.35, 0.6, 0.0))
	VetKit.lathe(p, [[0.05, 0.0], [0.10, 0.0], [0.10, 0.004], [0.05, 0.004]], VetKit.lit(Color("ff5a20"), 1.6), Vector3(3.2, COUNTER + 0.029, 0.42), 24)
	VetProps.put(p, "kettle", KETTLE + Vector3(0, 0.004, 0), 150)
	VetKit.box(p, Vector3(0.24, 0.03, 1.7), Vector3(3.37, 1.50, 1.1), wood)
	for z in [0.4, 1.8]:
		VetKit.box(p, Vector3(0.2, 0.12, 0.02), Vector3(3.39, 1.43, z), wood)
	for e in [["jar", 0.42, 0.7], ["pot", 0.72, 0.62], ["jug", 0.98, 0.6], ["pot_sugar", 1.18, 1.2], ["tin_oil", 1.36, 0.9], ["jar", 1.6, 0.55], ["thermos", 1.8, 0.7]]:
		VetProps.put(p, e[0], Vector3(3.37, 1.515, e[1]), rng.randf_range(-40, 40), e[2])
	VetProps.put(p, "plate", Vector3(3.3, COUNTER, 1.9), 0)
	VetProps.put(p, "plate", Vector3(3.3, COUNTER + 0.013, 1.9), 40)
	VetProps.put(p, "pan", Vector3(3.24, COUNTER, 1.56), 70)
	VetProps.put(p, "stool_high", Vector3(3.15, 0, 2.6), 200)
	# ---- the lamp in the corner by the window
	VetKit.rod(p, Vector3(-3.05, 0, -2.6), Vector3(-3.05, 1.5, -2.6), 0.014, brass)
	VetKit.lathe(p, [[0.0, 0.02], [0.13, 0.02], [0.13, 0.0]], brass, Vector3(-3.05, 0, -2.6), 24)
	if not shot:
		VetKit.lathe(p, [[0.17, 1.45], [0.11, 1.72]], VetKit.lit(Color("ffc981"), 1.5), Vector3(-3.05, 0, -2.6), 24, true)
	else:
		VetKit.lathe(p, [[0.17, 1.45], [0.11, 1.72]], VetKit.worn(Color("8a7450"), 0.5, 0.6, 0.9, 0.0, 0.0), Vector3(-3.05, 0, -2.6), 24, true)
	# ---- a stool with what he's reading, by the good chair
	VetProps.put(p, "nightstand", Vector3(3.15, 0, -1.35), -110)
	VetProps.put(p, "books_pile", Vector3(3.14, 0.585, -1.38), 24)


## The cap he had when he was an officer. The badge has been picked off it.
static func _cap(p: Node3D, at: Vector3) -> void:
	var cloth := VetKit.worn(Color("2b3a33"), 0.4, 0.7, 0.9, 0.0, 0.0)
	var n := Node3D.new()
	p.add_child(n)
	n.position = at
	n.rotation_degrees = Vector3(-72, 180, 8)
	VetKit.lathe(n, [[0.092, 0.0], [0.094, 0.045], [0.135, 0.075], [0.128, 0.092], [0.0, 0.105]], cloth, Vector3.ZERO, 28, true)
	VetKit.lathe(n, [[0.0955, 0.004], [0.0965, 0.036]], VetKit.worn(Color("15181a"), 0.4, 0.6, 0.5, 0.0, 0.0), Vector3.ZERO, 28, true)
	VetKit.lathe(n, [[0.09, 0.010], [0.135, -0.012]], VetKit.worn(Color("15181a"), 0.4, 0.4, 0.3, 0.1, 0.0), Vector3.ZERO, 20, true, -62.0, 62.0)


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
	if (!FRONT_FACING) NORMAL = -NORMAL;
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
	m.material_override = CineKit.shader_mat(CLOTH, {"col": Vector3(0.40, 0.11, 0.075), "grime": load(VetKit.GRIME), "side": side})
	up.add_child(m)
	m.position = Vector3(side * (W / 2 - 0.05), TOP + 0.03, GLASS + 0.17)
	return m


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
	VetKit.rod(hang, Vector3.ZERO, Vector3(0, -0.52, 0), 0.007, VetKit.worn(Color("2a221c"), 2.0, 0.6, 0.6, 0.1, 0.1))
	VetKit.lathe(hang, [[0.05, -0.50], [0.09, -0.52], [0.24, -0.67]], VetKit.worn(Color("7c3b31"), 0.7, 0.5, 0.7, 0.0, 0.0), Vector3.ZERO, 28, true)
	var bulb := VetKit.ball(hang, Vector3(0, -0.62, 0), 0.05, VetKit.lit(Color("ffe0a8"), 3.0), 12)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		VetKit.box(low, Vector3(0.05, 0.088, 0.282), Vector3(x, 0.041, 0), band) if absf(x) > 0.4 else VetKit.box(low, Vector3(0.05, 0.088, 0.006), Vector3(x, 0.041, -0.139), band)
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
	place.solid(Vector3(3.15, 0, -1.35), Vector3(0.48, 1, 0.48), -110)
	place.solid(Vector3(3.15, 0, 2.6), Vector3(0.46, 1, 0.46), 0)
	place.solid(CASE, Vector3(1.05, 0.3, 0.2), 0)
	place.post(Vector3(-3.05, 0, -2.6), 0.12)
	place.post(HIS_STOOL, 0.16)
	place.floor_at = func(_p): return 0.0
	if state != "shot":
		place.post(TABLE, 0.42)
	else:
		place.post(TIPPED, 0.36)


const TIPPED := Vector3(-0.05, 0, -0.42)       ## the table, after
