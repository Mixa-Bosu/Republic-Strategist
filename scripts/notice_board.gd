class_name NoticeBoard
extends Node3D
## The notice board on the mess hall's long wall: felt in a steel frame, and on
## it what the men have put up (tools/notices.py), a sheet of who washes the pots
## and the company's mark painted beside it all (tools/company_mark.py).

const SIZE := Vector2(2.0, 1.1)
const FRAME := 0.05
const FELT := 0.053                 # the cloth's face, from the wall
const PX := 1000.0                  # the sheets' pixels to a metre
const SHEET := Vector2(2048, 1024)

## Each sheet's place in notices.png.
const SHEETS := {
	"roster": Rect2(8, 8, 330, 440),
	"hair": Rect2(350, 8, 300, 330),
	"machine": Rect2(662, 8, 320, 300),
	"doodle": Rect2(994, 8, 300, 290),
	"cards": Rect2(1306, 8, 342, 262),
	"sign": Rect2(8, 456, 506, 250),
	"glove": Rect2(526, 456, 326, 236),
	"tooth": Rect2(864, 456, 338, 214),
	"stool": Rect2(1214, 456, 330, 214),
}
## Where each hangs: its middle, how crooked (degrees), the magnets that hold it
## (from its middle, in halves of its size), when (SoFar).
const PINNED := [
	["sign", Vector2(-0.665, 0.335), 0.3, [Vector2(-0.9, 0.84), Vector2(0.92, 0.84)], ""],
	["glove", Vector2(-0.755, 0.045), -2.4, [Vector2(0.02, 0.86)], ""],
	["cards", Vector2(-0.63, -0.30), 1.6, [Vector2(-0.03, 0.86)], "shuttle alive:halves"],
	["roster", Vector2(-0.215, 0.215), -0.5, [Vector2(-0.88, 0.92), Vector2(0.88, 0.92)], ""],
	["tooth", Vector2(-0.215, -0.265), 3.1, [Vector2(0.80, 0.70)], ""],
	["machine", Vector2(0.185, 0.27), 1.2, [Vector2(-0.84, 0.88), Vector2(0.86, 0.88)], ""],
	["doodle", Vector2(0.18, -0.215), -3.0, [Vector2(0.0, 0.82)], ""],
	["hair", Vector2(0.59, 0.235), -1.4, [Vector2(0.0, 0.91)], ""],
	["stool", Vector2(0.565, -0.245), 2.0, [Vector2(-0.93, 0.90), Vector2(0.92, 0.88)], ""],
]
const MAGNETS := [Color("8e2f26"), Color("2f4a63"), Color("b9bcb8"), Color("a87d2c")]
const SPARE := [Vector2(0.885, 0.40), Vector2(0.90, 0.335), Vector2(0.868, -0.30)]

## Who gets the pots, and for how many turns a name stays up.
const WASHERS := ["crowe", "finch", "looker", "halves", "torque", "sully", "plasma", "starrs", "dumpling", "uro"]
const DAY := 4

## The mark: how big on the wall, and the wall's face at two heights (the plates
## lean back a little).
const MARK := Vector2(1.9, 1.6)
const LEAN := [1.0, 0.0405, 2.9, 0.0253]

var _names: StandardMaterial3D
var _sig := "-"
var _wait := 0.0
var _busy := false
var _gated := []


## On a wall that faces +z before `yaw`; `at` is the board's middle, on the wall.
static func place(parent: Node3D, at: Vector3, yaw: float) -> NoticeBoard:
	var b := NoticeBoard.new()
	b.name = "NoticeBoard"
	b.position = at
	b.rotation.y = yaw
	parent.add_child(b)
	b._build()
	return b


## The company's mark in old paint. `at`: its middle, on the wall's line.
static func mark(parent: Node3D, at: Vector3, yaw: float) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(ShipKit.SKIN + "company_mark.png")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.82
	paint.metallic_specular = 0.25
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deep := func(y: float) -> float: return remap(at.y + y, LEAN[0], LEAN[2], LEAN[1], LEAN[3]) + 0.0025
	for v in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p: Vector2 = v * MARK / 2.0
		st.set_normal(Vector3.BACK)
		st.set_uv(Vector2(v.x * 0.5 + 0.5, 0.5 - v.y * 0.5))
		st.add_vertex(Vector3(p.x, p.y, deep.call(p.y)))
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.name = "CompanyMark"
	m.mesh = st.commit()
	m.material_override = paint
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.position = at
	m.rotation.y = yaw


func _build() -> void:
	var steel := ShipKit.metal(Color("59626b"), 0.35, 0.5, "satin")
	var dark := ShipKit.metal(Color("2a3036"), 0.35, 0.5, "satin")
	RoomDressing._box(self, Vector3(SIZE.x - 0.02, SIZE.y - 0.02, FELT - 0.02), Vector3(0, 0, 0.01 + FELT / 2.0), EmptyBeds._cloth(Color("3d4f4c")))
	for s in [-1.0, 1.0]:
		RoomDressing._box(self, Vector3(SIZE.x, FRAME, 0.05), Vector3(0, s * (SIZE.y - FRAME) / 2.0, 0.045), steel)
		RoomDressing._box(self, Vector3(FRAME, SIZE.y - FRAME * 2.0, 0.05), Vector3(s * (SIZE.x - FRAME) / 2.0, 0, 0.045), steel)
	var bits := []
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var at := Vector3(x * (SIZE.x / 2.0 - 0.055), y * (SIZE.y / 2.0 - 0.025), 0.0705)
			bits.append([ShipKit.box(Vector3(0.11, FRAME + 0.004, 0.005)), Transform3D(Basis.IDENTITY, at)])
			for k in [-1.0, 1.0]:
				bits.append(RunMineKit.rivet(at + Vector3(k * 0.036, 0, 0.002), Vector3.BACK, 0.006))
	RunMineKit.join(self, bits, dark)
	LampKit.on(self, Vector3(1.5, 0.018, 0.03), Vector3(0, SIZE.y / 2.0 + 0.035, 0.085), Color("ffe2b8"), 1.1, {"out": Vector3.DOWN})

	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(ShipKit.SKIN + "notices.png")
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paper.alpha_scissor_threshold = 0.5
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.95
	paper.metallic_specular = 0.15
	_names = paper.duplicate()
	var under := StandardMaterial3D.new()
	under.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	under.vertex_color_use_as_albedo = true
	under.roughness = 1.0
	under.metallic_specular = 0.0
	# What always hangs there in one piece, and each of the others by itself.
	var heaps := {"": []}
	for i in PINNED.size():
		var key := String(PINNED[i][4]) if PINNED[i][0] != "roster" else "roster"
		if not heaps.has(key):
			heaps[key] = []
		heaps[key].append(i)
	for key: String in heaps:
		var n := Node3D.new()
		add_child(n)
		var sheets := _begun()
		var shade := _begun()
		var pins := {}
		for i: int in heaps[key]:
			_sheet(sheets, shade, pins, i)
		sheets.generate_normals()
		sheets.generate_tangents()
		_mesh(n, sheets, _names if key == "roster" else paper, true)
		_mesh(n, shade, under, false)
		if key == "":
			for k in SPARE.size():
				_magnet(pins, Vector3(SPARE[k].x, SPARE[k].y, FELT), k + 1)
		for c: Color in pins:
			RunMineKit.join(n, pins[c], ShipKit.metal(c, 0.1, 0.45, "satin"))
		if key != "" and key != "roster":
			_gated.append([n, key])


func _begun() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _mesh(n: Node3D, st: SurfaceTool, mat: Material, shadow: bool) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)


## One sheet: flat where a magnet holds it, its loose corners lifting off the
## felt, and the shade it throws there.
func _sheet(sheets: SurfaceTool, shade: SurfaceTool, pins: Dictionary, i: int) -> void:
	var e: Array = PINNED[i]
	var r: Rect2 = SHEETS[e[0]]
	var size := r.size / PX
	var turn := Transform3D(Basis(Vector3.BACK, deg_to_rad(float(e[2]))), Vector3(e[1].x, e[1].y, FELT))
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + i
	var l := rng.randf_range(0.5, 1.3)
	var q := rng.randf_range(0.5, 1.3)
	var bow := rng.randf_range(0.002, 0.005)
	var one: bool = (e[3] as Array).size() == 1
	# how far off the felt at u, v (-1 to 1)
	var off := func(u: float, v: float) -> float:
		var low := maxf(0.0, 0.5 - v * 0.5)
		var side := l if u < 0.0 else q
		var up := 0.0016 + 0.021 * side * pow(low, 2.2) * pow(absf(u), 1.6) + bow * low
		if one:
			up += 0.009 * (1.3 - side * 0.5) * pow(absf(u), 2.4) * smoothstep(-0.6, 1.0, v)
		return up
	const N := 10
	for a in N:
		for b in N:
			for c in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var u: float = (a + c[0]) * 2.0 / N - 1.0
				var v: float = (b + c[1]) * 2.0 / N - 1.0
				sheets.set_uv(Vector2(r.position.x + (u * 0.5 + 0.5) * r.size.x, r.position.y + (0.5 - v * 0.5) * r.size.y) / SHEET)
				sheets.set_smooth_group(0)
				sheets.add_vertex(turn * Vector3(u * size.x / 2.0, v * size.y / 2.0, off.call(u, v)))
	# The shade: dark under it, gone a finger's breadth past its edge.
	const SOFT := 0.016
	var us := [-size.x / 2.0 - SOFT, -size.x / 2.0 + SOFT * 0.4, size.x / 2.0 - SOFT * 0.4, size.x / 2.0 + SOFT]
	var vs := [-size.y / 2.0 - SOFT, -size.y / 2.0 + SOFT * 0.4, size.y / 2.0 - SOFT * 0.4, size.y / 2.0 + SOFT]
	for a in 3:
		for b in 3:
			# (corner squares are cut from their dark corner outward)
			for c in ([[0, 0], [0, 1], [1, 0], [1, 0], [0, 1], [1, 1]] if (a == 0 and b == 0) or (a == 2 and b == 2) else [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]):
				var ia: int = a + c[0]
				var ib: int = b + c[1]
				var inside := ia in [1, 2] and ib in [1, 2]
				shade.set_color(Color(0, 0, 0, 0.62 if inside else 0.0))
				shade.set_normal(Vector3.BACK)
				shade.add_vertex(turn * Vector3(us[ia], vs[ib] - 0.007, 0.0007))
	for k in (e[3] as Array).size():
		var at: Vector2 = e[3][k]
		_magnet(pins, turn * Vector3(at.x * size.x / 2.0, at.y * size.y / 2.0, float(off.call(at.x, at.y))), i + k * 3)


func _magnet(pins: Dictionary, at: Vector3, k: int) -> void:
	var c: Color = MAGNETS[k % MAGNETS.size()]
	if not pins.has(c):
		pins[c] = []
	pins[c].append(RunMineKit.turned([[0.0112, 0.0], [0.0118, 0.002], [0.0118, 0.0052], [0.0104, 0.0068], [0.0, 0.0072]], Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), 20))


# ---------------------------------------------------------------- what changes on it

func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _busy or not is_visible_in_tree():
		return
	_wait = 1.5
	for g: Array in _gated:
		(g[0] as Node3D).visible = SoFar.has(g[1])
	var who := washers()
	if str(who) != _sig:
		_sig = str(who)
		_print_names(who)


## Whose turn it is at the pots, today and the next two days.
static func washers() -> Array:
	var all := WASHERS.filter(func(id): return Cast.known(id) and not Cast.gone(id) and not Cast.away(id) and not Game.cast_wounded(id))
	@warning_ignore("integer_division")
	var day: int = Game.turn / DAY
	var out := []
	for k in 3:
		out.append("Stew" if all.is_empty() else Cast.surname(all[(day + k) % all.size()]))
	return out


func _print_names(who: Array) -> void:
	_busy = true
	var vp := SubViewport.new()
	vp.size = Vector2i(660, 880)
	vp.disable_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var p := Roster.new()
	p.who = who
	p.size = Vector2(vp.size)
	vp.add_child(p)
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	_busy = false
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	_names.albedo_texture = ImageTexture.create_from_image(img)
	# (its sheet is the whole picture now)
	var r: Rect2 = SHEETS.roster
	_names.uv1_scale = Vector3(SHEET.x / r.size.x, SHEET.y / r.size.y, 1)
	_names.uv1_offset = Vector3(-r.position.x / r.size.x, -r.position.y / r.size.y, 0)


class Roster extends Control:
	const INK := Color("1d1e22")
	const FADED := Color(0.16, 0.16, 0.18, 0.62)
	var who := []

	func _draw() -> void:
		draw_texture_rect_region(load(ShipKit.SKIN + "notices.png"), Rect2(Vector2.ZERO, size), SHEETS.roster)
		var big := UITheme.font(700)
		var mid := UITheme.font(600)
		draw_string(big, Vector2(44, 148), "POT DUTY", HORIZONTAL_ALIGNMENT_LEFT, -1, 118, INK)
		draw_rect(Rect2(44, 176, size.x - 88, 7), INK)
		for i in who.size():
			var y := 250.0 + i * 190.0
			draw_string(mid, Vector2(46, y), ["Today", "Tomorrow", "Day after"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 54, FADED)
			draw_string(big, Vector2(46, y + 92), String(who[i]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 92, 92, INK)
			if i < who.size() - 1:
				draw_rect(Rect2(46, y + 118, size.x - 92, 3), Color(INK, 0.35))
		draw_string(mid, Vector2(46, size.y - 40), "No swaps.", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, FADED)
