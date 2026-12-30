extends LiveSet
## The bridge of the flagship, and of a ship like her that has been through it.
## The drawn pictures gave the room its shape (assets/vn/backgrounds/
## venator_bridge.jpg and _damaged.jpg): a raised deck down the middle, stations
## along both walls. The window under its brow, the arches and the plotting
## table are this place's own.
##
##   [place venator_bridge]                 a good day   (story/victory.txt)
##   [place venator_bridge damaged]         hit: red light, a beam down, fire   (story/defeat.txt)
##   [place venator_bridge damaged taken]   the morning after, by work lamps    (story/side/emberwake_won.txt)
##
##   [do sector won|lost|off]   the lights on the plotting table: every world
##                              turns blue one after the other, or red
##   [do quake 0.7]             she's hit: lamps, dust, sparks
##   [do fall]                  the brow's left rib comes down   [wait_cue fall]
##   [do push NAME x,y,z 9]     the camera of that name moves there, in 9 seconds
##
## The bow is -z. The middle deck lies UP over the side ones; two steps go down
## on each side.

const UP := 0.36                       # the middle deck
const WIDE := 2.15                     # half as wide as it is
const FORE := -11.0                    # where it ends, under the window
const AFT := 2.2
const SILL := 1.12
const BROW := 3.86
const TABLE := Vector3(0, UP, -4.1)    # the plotting table

const HOLO := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float turned = 0.0;       // how many of them have changed hands, 0 to 1
uniform vec3 was = vec3(1.0, 0.10, 0.05);
uniform vec3 now = vec3(0.10, 0.46, 1.0);
uniform float power = 1.0;
varying float v_id;
varying float v_kind;
void vertex() { v_id = UV2.x; v_kind = UV2.y; }
void fragment() {
	float k = smoothstep(v_id - 0.03, v_id + 0.03, turned * 1.06);
	float flash_ = exp(-abs(turned * 1.06 - v_id) * 40.0) * step(0.001, turned) * step(turned, 0.999);
	vec3 c = v_kind > 0.5 ? mix(was, now, k) * (1.25 + 3.0 * flash_) : vec3(0.06, 0.26, 0.62) * 0.62;
	if (v_kind > 1.5) c = mix(vec3(0.42, 0.10, 0.10), vec3(0.05, 0.20, 0.50), clamp(turned, 0.0, 1.0)) * 0.30 * pow(1.0 - v_id, 1.6);      // the light it stands in
	float scan = 0.86 + 0.14 * sin(FRAGCOORD.y * 1.3 - TIME * 9.0);
	ALBEDO = c * scan * power * (0.94 + 0.06 * sin(TIME * 31.0));
}
"

## A lot of boxes as one mesh for each material: a whole house is a few draws.
class Heap:
	var by := {}

	func box(size: Vector3, at: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		if not by.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by[mat] = st
		var s: SurfaceTool = by[mat]
		var b := Basis.from_euler(rot * PI / 180.0) if rot != Vector3.ZERO else Basis.IDENTITY
		var h := size * 0.5
		for a in 3:
			for k: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[a] = k
				var u := Vector3.ZERO
				var v := Vector3.ZERO
				u[(a + 1) % 3] = 1.0
				v[(a + 2) % 3] = 1.0
				if k < 0.0:
					u = -u
				var c := [n - u - v, n + u - v, n + u + v, n - u + v]
				var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
				for i in [0, 2, 1, 0, 3, 2]:
					s.set_normal(b * n)
					s.set_uv(uv[i])
					s.add_vertex(at + b * ((c[i] as Vector3) * h))

	func pipe(a: Vector3, c: Vector3, r: float, mat: Material, seg := 7) -> void:
		if not by.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by[mat] = st
		var s: SurfaceTool = by[mat]
		var y := (c - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		for i in seg:
			var p := x * cos(TAU * i / seg) + z * sin(TAU * i / seg)
			var q := x * cos(TAU * (i + 1) / seg) + z * sin(TAU * (i + 1) / seg)
			for e in [[a, p], [c, q], [c, p], [a, p], [a, q], [c, q]]:
				s.set_normal(e[1])
				s.set_uv(Vector2.ZERO)
				s.add_vertex((e[0] as Vector3) + (e[1] as Vector3) * r)

	func lay(up: Node3D, shadow := false) -> void:
		for mat in by:
			var n := MeshInstance3D.new()
			n.mesh = (by[mat] as SurfaceTool).commit()
			n.material_override = mat
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			up.add_child(n)


var hit := false
var taken := false
var _crew: Array = []
var _holo: ShaderMaterial
var _map: Node3D
var _turned := 0.0
var _want_turned := 0.0
var _table_lamp: OmniLight3D
var _fleet: Array = []            # [ship, how fast]
var _globe: Node3D
var _jolt := 0.0
var _pushes := {}                 # a camera on its way: name -> [from, to, t, seconds]
var _rib: Node3D                  # the one that comes down
var _fall := -1.0
var _rib_from := Transform3D.IDENTITY
var _rib_to := Transform3D.IDENTITY
var _shots_in := 1.0
var _far_flash: Array = []


func build(args: Array) -> void:
	hit = "damaged" in args
	taken = "taken" in args
	rng.seed = 5
	env.tonemap_exposure = 1.3
	env.glow_intensity = 0.9
	_outside()
	env.ambient_light_color = Color("4f6b8c") if not hit else (Color("5a5450") if taken else Color("5c3a38"))
	env.ambient_light_energy = 0.95 if not hit else (0.8 if taken else 0.62)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("0c1420") if not hit else (Color("2a221c") if taken else Color("2a100c"))
	env.fog_density = 0.006 if not hit else 0.022
	env.fog_sky_affect = 0.0
	rim = 0.75 if not hit else 0.5
	rim_col = Color("a9cdff") if not hit else (Color("ffd9b0") if taken else Color("ff8a6a"))
	sound = "room_war"
	sound_db = -9.0 if not hit else -13.0
	_shell()
	_deck()
	_window()
	_arches()
	_stations()
	_plot()
	_lights()
	if hit:
		_wreck()
	else:
		_at_work()
	_plan()


# ---------------------------------------------------------------- the room

## The room itself, from the kit, with its forward wall open. In four pieces:
## each may have eight lamps.
func _shell() -> void:
	var hole := [AABB(Vector3(-11.0, SILL / K - 0.1, -22.5), Vector3(22.0, (BROW - SILL) / K + 0.2, 5.0))]
	var whole := hall("Room_Big_Square", Vector3.ZERO, 0.0, Color("8894a2") if not hit else Color("7c7c80"), 0, hole)
	var parts := []
	for q in 4:
		parts.append(ArrayMesh.new())
	var mats := []
	for i in whole.mesh.get_surface_count():
		mats.append(whole.get_surface_override_material(i))
	var own := [[], [], [], []]
	for i in whole.mesh.get_surface_count():
		var a := whole.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var sets := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for k in range(0, idx.size() - 2, 3):
			var mid := (v[idx[k]] + v[idx[k + 1]] + v[idx[k + 2]]) / 3.0
			var q := (1 if mid.x > 0.0 else 0) + (2 if mid.z > -7.6 else 0)
			for e in 3:
				sets[q].append(idx[k + e])
		for q in 4:
			if (sets[q] as PackedInt32Array).is_empty():
				continue
			a[Mesh.ARRAY_INDEX] = sets[q]
			(parts[q] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			(own[q] as Array).append(mats[i])
	for q in 4:
		var n := MeshInstance3D.new()
		n.mesh = parts[q]
		n.scale = Vector3.ONE * K
		for i in (own[q] as Array).size():
			n.set_surface_override_material(i, own[q][i])
		add_child(n)
	whole.queue_free()
	# the door you came in by, shut
	for e in ["Door_Small_Top", "Door_Small_Bottom"]:
		hall(e, Vector3(0, 0, 4.5 * K), 180.0, Color("8f98a4"))


func _deck() -> void:
	var dark := worn(Color("1d232b"), 1.8, 0.7, 0.5, 0.4, 0.0)
	var plate := worn(Color("343d48"), 1.5, 0.8, 0.42, 0.45, 0.0)
	var pale := worn(Color("4a5562"), 1.2, 0.7, 0.42, 0.45, 0.0)
	var strip := _strip_light()
	# in lengths, so that the lamps reach
	var z := AFT
	var i := 0
	while z > FORE + 0.1:
		var h := Heap.new()
		var lit := RangeKit.Heap.new([])
		var long := minf(2.2, z - FORE)
		var mid := z - long * 0.5
		h.box(Vector3(WIDE * 2.0, UP, long), Vector3(0, UP * 0.5 - 0.012, mid), dark)
		for x: float in [-1.0, 1.0]:
			h.box(Vector3(1.28, 0.02, long - 0.05), Vector3(x * 1.33, UP, mid), plate)
			h.box(Vector3(0.13, 0.05, long), Vector3(x * (WIDE - 0.02), UP - 0.005, mid), pale)
			LampKit.edge(lit, Transform3D.IDENTITY, Vector3(x * WIDE, UP - 0.12, mid - long * 0.5), Vector3(x * WIDE, UP - 0.12, mid + long * 0.5), Vector3(x, 0, 0), strip, _strip_power(), {"each": 1.1, "wide": 0.026, "throw": 0.3})
		h.box(Vector3(1.18, 0.026, long - 0.05), Vector3(0, UP, mid), pale)
		h.box(Vector3(0.05, 0.03, long), Vector3(0, UP, mid), dark)
		for x: float in [-1.0, 1.0]:
			h.box(Vector3(0.06, 0.034, 0.4), Vector3(x * 1.33, UP, mid), dark)
			# the side deck
			h.box(Vector3(5.2, 0.06, long - 0.04), Vector3(x * (WIDE + 2.6), -0.015, mid), plate if i % 2 == 0 else dark)
		h.lay(self)
		lit.done(self)
		z -= long
		i += 1
	# two steps down on each side, by the table, and a rail where there are none
	var s := Heap.new()
	for x: float in [-1.0, 1.0]:
		s.box(Vector3(0.36, UP * 0.5, 1.5), Vector3(x * (WIDE + 0.2), UP * 0.25, -1.2), pale)
		shiny(Vector3(0.02, 0.026, 1.44), Vector3(x * (WIDE + 0.385), UP * 0.5 - 0.04, -1.2), Vector3(x, 0, 0), strip, _strip_power(), null, {"each": 0.72})
		for e in [[-2.3, -4.9], [-5.9, -8.6]]:
			var a := float(e[0])
			var b := float(e[1])
			for k in 4:
				var pz := lerpf(a, b, k / 3.0)
				s.box(Vector3(0.045, 0.95, 0.07), Vector3(x * (WIDE - 0.1), UP + 0.47, pz), pale)
			s.box(Vector3(0.09, 0.05, absf(b - a) + 0.1), Vector3(x * (WIDE - 0.1), UP + 0.96, (a + b) * 0.5), pale)
			s.box(Vector3(0.03, 0.3, absf(b - a)), Vector3(x * (WIDE - 0.1), UP + 0.62, (a + b) * 0.5), dark)
	s.lay(self)


func _strip_light() -> Color:
	return Color("b4e4ff") if not hit else (Color("f2c48a") if taken else Color("ff755a"))


func _strip_power() -> float:
	return 1.5 if not hit else 0.8


## Seven panes under a heavy brow, leaning out over the bow, the middle one
## furthest: she looks where she's going.
func _window() -> void:
	var steel := worn(Color("465260") if not hit else Color("4a4644"), 1.3, 0.8, 0.45, 0.45, 0.0)
	var dark := worn(Color("1a2028"), 1.5, 0.7, 0.5, 0.4, 0.0)
	var strip := _strip_light()
	var h := Heap.new()
	var lit := RangeKit.Heap.new([])
	var at := func(i: float, top: float) -> Vector3:
		var u := i / 3.5
		return Vector3(u * 6.75, lerpf(SILL, BROW, top), -11.75 - 0.95 * (1.0 - u * u) - 0.55 * top)
	for i in 8:
		var a: Vector3 = at.call(i - 3.5, 0.0)
		var b: Vector3 = at.call(i - 3.5, 1.0)
		var mid := (a + b) * 0.5
		var lean := rad_to_deg(atan2(-(b.z - a.z), b.y - a.y))
		h.box(Vector3(0.17, a.distance_to(b) + 0.2, 0.34), mid, steel, Vector3(-lean, 0, 0))
		h.box(Vector3(0.05, a.distance_to(b), 0.05), mid + Vector3(0, 0, 0.2), dark, Vector3(-lean, 0, 0))
	for i in 7:
		var a: Vector3 = at.call(i - 3.5, 0.0)
		var b: Vector3 = at.call(i - 2.5, 0.0)
		var turn := rad_to_deg(-atan2(b.z - a.z, b.x - a.x))
		var long := a.distance_to(b) + 0.06
		h.box(Vector3(long, 0.2, 0.75), (a + b) * 0.5 + Vector3(0, -0.1, 0.12), steel, Vector3(0, turn, 0))
		LampKit.strip(lit, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), (a + b) * 0.5 + Vector3(0, 0.0, 0.44)), Vector3(long - 0.1, 0.03, 0.035), Vector3.ZERO, strip, _strip_power(), {"out": Vector3.UP, "each": 1.0})
		h.box(Vector3(long, 1.1, 0.12), (a + b) * 0.5 + Vector3(0, -0.72, 0.3), dark, Vector3(0, turn, 0))
		var c: Vector3 = at.call(i - 3.5, 1.0)
		var d: Vector3 = at.call(i - 2.5, 1.0)
		h.box(Vector3(long, 0.5, 1.5), (c + d) * 0.5 + Vector3(0, 0.2, 0.55), steel, Vector3(9, turn, 0))
		h.box(Vector3(long * 0.7, 0.05, 0.16), (c + d) * 0.5 + Vector3(0, -0.07, 0.92), dark, Vector3(9, turn, 0))
	h.lay(self)
	lit.done(self)
	if hit:
		return
	# (the glass: you only see it where the room lies in it)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.4, 0.6, 0.8, 0.05)
	glass.roughness = 0.05
	for i in 7:
		var a: Vector3 = at.call(i - 3.0, 0.0)
		var b: Vector3 = at.call(i - 3.0, 1.0)
		var n := box(Vector3(1.9, a.distance_to(b), 0.01), (a + b) * 0.5, glass, null, Vector3(-rad_to_deg(atan2(-(b.z - a.z), b.y - a.y)), 0, 0))
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Three arches over the deck, each a rib with a light along its inside.
func _arches() -> void:
	var steel := worn(Color("5a6672") if not hit else Color("57504c"), 1.5, 0.8, 0.45, 0.45, 0.1)
	var dark := worn(Color("20262e"), 1.5, 0.7, 0.5, 0.4, 0.0)
	var gone := [1] if hit else []
	for j in 3:
		var z: float = [0.2, -3.9, -8.0][j]
		var hold := Node3D.new()
		hold.position = Vector3(0, 0, z)
		add_child(hold)
		var h := Heap.new()
		var pts := [Vector3(6.7, 0.0, 0), Vector3(6.1, 2.5, 0), Vector3(4.4, 4.02, 0), Vector3(1.6, 4.52, 0), Vector3(-1.6, 4.52, 0), Vector3(-4.4, 4.02, 0), Vector3(-6.1, 2.5, 0), Vector3(-6.7, 0.0, 0)]
		for i in pts.size() - 1:
			if j in gone and i in [3, 4]:
				continue
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var turn := rad_to_deg(atan2(b.y - a.y, b.x - a.x))
			h.box(Vector3(a.distance_to(b) + 0.1, 0.34, 0.42), (a + b) * 0.5, steel, Vector3(0, 0, turn))
			h.box(Vector3(a.distance_to(b) * 0.92, 0.1, 0.52), (a + b) * 0.5 + Vector3(0, 0.02, 0), dark, Vector3(0, 0, turn))
			var inward := Vector3(-(b.y - a.y), b.x - a.x, 0).normalized()
			if i != 0 and i != 6:
				grid_lamp(Vector3(a.distance_to(b) * 0.62, 0.03, 0.11), (a + b) * 0.5 + inward * 0.185, Vector3.UP, j, 1.5, hold, {"throw": 0.0, "each": 0.9}).rotation_degrees.z = turn
		h.lay(hold)
		if j in gone:
			# the piece that's missing, before it goes
			_rib = Node3D.new()
			add_child(_rib)
			var r := Heap.new()
			r.box(Vector3(5.6, 0.34, 0.42), Vector3.ZERO, steel)
			r.box(Vector3(5.2, 0.1, 0.52), Vector3(0, 0.02, 0), dark)
			r.box(Vector3(3.4, 0.05, 0.13), Vector3(0, -0.19, 0), worn(Color("6b6f74"), 0.6, 0.5, 0.3, 0.1, 0.0))
			for k in 5:
				r.box(Vector3(0.05, 0.62, 0.05), Vector3(-2.2 + k * 1.1, 0.34, 0.12 * (k % 2)), steel, Vector3(0, 0, 38.0 if k % 2 else -38.0))
			r.lay(_rib, true)
			_rib_from = Transform3D(Basis.from_euler(Vector3(0, 0, 0.06)), Vector3(-1.4, 4.45, z))
			_rib_to = Transform3D(Basis.from_euler(Vector3(0.10, 0.42, -0.70)), Vector3(-2.75, 1.92, z - 0.5))
			_rib.transform = _rib_from


## A place to work: a slanted desk that turns round whoever sits at it, two
## screens on an arm, rows of lit keys. dead: its light has gone out.
func _station(at: Vector3, yaw: float, wide := 1.7, dead := false, tint := Vector3(0.35, 0.78, 1.0), chair := true) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	var body := worn(Color("28303a"), 1.3, 0.8, 0.5, 0.4, 0.0)
	var top := worn(Color("424d5a"), 0.9, 0.7, 0.42, 0.45, 0.0)
	var dark := worn(Color("14181e"), 0.9, 0.5, 0.5, 0.4, 0.0)
	var h := Heap.new()
	h.box(Vector3(wide * 0.86, 0.72, 0.42), Vector3(0, 0.36, -0.06), body)
	h.box(Vector3(wide * 0.7, 0.1, 0.5), Vector3(0, 0.05, 0.0), dark)
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(0.09, 0.82, 0.66), Vector3(s * wide * 0.5, 0.41, 0.04), top)
		h.box(Vector3(0.52, 0.06, 0.36), Vector3(s * (wide * 0.5 - 0.02), 0.80, 0.42), top, Vector3(10, s * 34.0, 0))
	h.box(Vector3(wide, 0.07, 0.60), Vector3(0, 0.80, 0.05), top, Vector3(12, 0, 0))
	h.box(Vector3(wide * 0.9, 0.035, 0.05), Vector3(0, 0.765, 0.36), dark, Vector3(12, 0, 0))
	h.pipe(Vector3(0, 0.75, -0.24), Vector3(0, 1.2, -0.3), 0.035, dark)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(12))
	var trays := maxi(2, roundi(wide / 0.6))
	for i in trays:
		var one := wide * 0.92 / trays
		key_rows(n, Transform3D(tilt * LampKit.FLAT, Vector3(0, 0.80, 0.05) + tilt * Vector3((i - (trays - 1) / 2.0) * one, 0.032, 0.055)), Vector2(one - 0.05, 0.27), Vector2i(roundi(one / 0.088), 4), [Color("a8dcff"), Color("ffbe6e"), Color("ff7a5e"), Color("eef6ff")], 0.05 if dead else 0.62)
	for s: float in [-1.0, 1.0]:
		var w := wide * 0.46
		h.box(Vector3(w + 0.06, 0.42, 0.045), Vector3(s * wide * 0.245, 1.22, -0.26), dark, Vector3(-11, -s * 9.0, 0))
	h.lay(n)
	for s: float in [-1.0, 1.0]:
		var w := wide * 0.46
		var q := box(Vector3(w, 0.36, 0.006), Vector3(s * wide * 0.245, 1.222, -0.232), Models.mat(Color("0a0c0f"), 0.2, 0.15) if dead else CineKit.shader_mat(SCREEN, {"seed": rng.randf() * 60.0, "col": tint}), n, Vector3(-11, -s * 9.0, 0))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not dead:
		var l := ShipKit.lamp(n, Vector3(0, 1.25, 0.35), Color(tint.x, tint.y, tint.z).lightened(0.2), 0.85, 2.1, false)
		l.light_specular = 0.1
	if chair:
		ShipKit.prop(n, "seat", "Seat", Vector3(0, 0, 1.02), PI, Color("6f7a86"), 0.95)
	return n


const SIDES := [-9.1, -6.4, -3.2, 0.7]       # the stations along each wall

## Somebody kneels or stands at that one with his tools (_wreck): its chair is gone.
func _busy(side: float, i: int) -> bool:
	return hit and side > 0.0 and i == 3 or taken and side < 0.0 and i == 2


func _stations() -> void:
	var blue := Vector3(0.35, 0.78, 1.0)
	var green := Vector3(0.35, 0.95, 0.55)
	var amber := Vector3(1.0, 0.62, 0.25)
	var red := Vector3(1.0, 0.24, 0.12)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			var tint: Vector3 = [blue, green, blue, amber][(i + (1 if s > 0.0 else 0)) % 4]
			var dead := hit and (rng.randf() < 0.55 or taken and i == 2)
			_station(Vector3(s * 5.45, 0, SIDES[i]), -s * 90.0, 1.7, dead, tint if not hit else (red if not taken else amber), not (hit and i == 1 and s < 0.0 or _busy(s, i)))
			if hit:
				rng.randf()
	# under the window: two at the wings, and hers in the middle, where the deck ends
	for x: float in [-3.4, 3.4]:
		_station(Vector3(x, 0, -10.5), 0.0, 1.9, hit and x > 0.0, blue if not hit else red, not (taken and x > 0.0))
	var helm := _station(Vector3(0, UP, -10.55), 0.0, 2.6, hit and not taken, blue if not hit else amber, false)
	if taken:
		_crest(helm)


## The main console of a ship that has flown for both sides: what stood on it
## has been scratched off, and painted on again, badly.
func _crest(on: Node3D) -> void:
	var h := Heap.new()
	var bare := worn(Color("9aa2aa"), 0.4, 0.5, 0.3, 0.7, 0.0)
	var paint := worn(Color("b5261d"), 0.5, 0.6, 0.85, 0.0, 0.0)
	h.box(Vector3(0.86, 0.60, 0.012), Vector3(0, 0.38, 0.165), worn(Color("39434e"), 0.7, 0.8, 0.5, 0.4, 0.0))
	for i in 34:
		h.box(Vector3(rng.randf_range(0.12, 0.42), 0.006, 0.004), Vector3(rng.randf_range(-0.2, 0.2), 0.38 + rng.randf_range(-0.2, 0.2), 0.173), bare, Vector3(0, 0, rng.randf_range(-40, 40)))
	for i in 26:
		var a := TAU * i / 26.0
		if i in [7, 8]:
			continue
		h.box(Vector3(0.055 + 0.012 * sin(i * 2.7), 0.034 + 0.012 * sin(i * 5.1), 0.004), Vector3(sin(a) * (0.19 + 0.008 * sin(i * 3.3)), 0.38 + cos(a) * 0.185, 0.178), paint, Vector3(0, 0, -rad_to_deg(a)))
	for i in 7:
		h.box(Vector3(rng.randf_range(0.08, 0.2), 0.022, 0.004), Vector3(rng.randf_range(-0.05, 0.05), 0.34 + i * 0.014, 0.178), paint, Vector3(0, 0, rng.randf_range(-14, 14)))
	for e in [[-0.1, 0.12], [0.14, 0.09], [0.02, 0.15]]:
		h.box(Vector3(0.008, float(e[1]), 0.003), Vector3(e[0], 0.2 - float(e[1]) * 0.5, 0.178), paint)     # (it ran)
	h.lay(on)


## The plotting table: a low drum with a well of light in it, and the sector
## hanging over it, every world a point.
func _plot() -> void:
	var dark := worn(Color("1c222a"), 1.0, 0.7, 0.45, 0.45, 0.0)
	var steel := worn(Color("4c5866"), 1.0, 0.7, 0.42, 0.45, 0.0)
	var dead := hit and not taken
	lathe([[0.0, 0.0], [0.62, 0.0], [0.62, 0.06], [0.5, 0.1], [0.46, 0.5], [0.66, 0.7], [0.92, 0.78], [0.96, 0.84], [0.93, 0.88], [0.74, 0.88], [0.7, 0.82], [0.0, 0.82]], dark, TABLE, 0, 360, 48)
	lathe([[0.935, 0.885], [0.95, 0.9], [0.83, 0.9], [0.82, 0.885]], steel, TABLE, 0, 360, 48)
	ring_lamp(0.782, TABLE + Vector3(0, 0.872, 0), _strip_light(), _strip_power(), null, {"each": 0.30, "wide": 0.028, "high": 0.016})
	var h := Heap.new()
	for i in 6:
		var a := TAU * i / 6.0
		h.box(Vector3(0.09, 0.5, 0.14), TABLE + Vector3(sin(a) * 0.56, 0.32, cos(a) * 0.56), steel, Vector3(0, rad_to_deg(a), 0))
		key_rows(self, Transform3D(Basis(Vector3.UP, a) * LampKit.FLAT, TABLE + Vector3(sin(a) * 0.885, 0.896, cos(a) * 0.885)), Vector2(0.26, 0.046), Vector2i(5, 1), [Color("a8dcff"), Color("ffbe6e")], 0.0 if dead else 0.75)
	h.lay(self)
	_map = Node3D.new()
	_map.position = TABLE + Vector3(0, 1.42, 0)
	add_child(_map)
	_holo = CineKit.shader_mat(HOLO, {"power": 1.0 if not dead else 0.0})
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var worlds := []
	for i in 13:
		var p := Vector3.ZERO
		for k in 40:
			var a := rng.randf() * TAU
			p = Vector3(sin(a) * sqrt(rng.randf()) * 0.82, rng.randf_range(-0.2, 0.26), cos(a) * sqrt(rng.randf()) * 0.82)
			if not worlds.any(func(q): return (q as Vector3).distance_to(p) < 0.27):
				break
		worlds.append(p)
	for i in worlds.size():
		var id := 0.04 + 0.92 * float(i) / (worlds.size() - 1)
		_ball(st, worlds[i], rng.randf_range(0.028, 0.052), id)
		_hoop(st, worlds[i], 0.078, 0.0040, id, 1.0)
		_stroke(st, worlds[i], Vector3(worlds[i].x, -0.42, worlds[i].z), 0.0026, id, 0.0)
		var near: Array = worlds.duplicate()
		near.sort_custom(func(a, b): return (a as Vector3).distance_to(worlds[i]) < (b as Vector3).distance_to(worlds[i]))
		for k in [1, 2]:
			_stroke(st, worlds[i], near[k], 0.0034, id, 0.0)
	for r in [0.32, 0.6, 0.88]:
		_hoop(st, Vector3(0, -0.42, 0), r, 0.0046, 0.0, 0.0)
	for i in 12:
		var a := TAU * i / 12.0
		_stroke(st, Vector3(sin(a) * 0.32, -0.42, cos(a) * 0.32), Vector3(sin(a) * 0.88, -0.42, cos(a) * 0.88), 0.0028, 0.0, 0.0)
	for i in 30:
		var u := Vector3(sin(TAU * i / 30.0), 0, cos(TAU * i / 30.0))
		var v := Vector3(sin(TAU * (i + 1) / 30.0), 0, cos(TAU * (i + 1) / 30.0))
		var low := Vector3(0, -0.52, 0)
		var top := Vector3(0, 0.36, 0)
		for e in [[u * 0.7 + low, 0.0], [u + top, 1.0], [v * 0.7 + low, 0.0], [v * 0.7 + low, 0.0], [u + top, 1.0], [v + top, 1.0]]:
			st.set_uv2(Vector2(e[1], 2.0))
			st.add_vertex(e[0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _holo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(m)
	_map.visible = not dead
	_table_lamp = ShipKit.lamp(self, TABLE + Vector3(0, 1.25, 0), Color("ff7a5a"), 0.0 if dead else 1.5, 3.4, false)
	_table_lamp.light_specular = 0.2


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, id: float, kind: float) -> void:
	for v in [a, b, c]:
		st.set_uv2(Vector2(id, kind))
		st.add_vertex(v)


static func _ball(st: SurfaceTool, at: Vector3, r: float, id: float) -> void:
	for i in 6:
		for j in 10:
			var p := []
			for e in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var a := PI * float(e[0]) / 6.0
				var b := TAU * float(e[1]) / 10.0
				p.append(at + Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * r)
			_tri(st, p[0], p[1], p[2], id, 1.0)
			_tri(st, p[2], p[1], p[3], id, 1.0)


static func _hoop(st: SurfaceTool, at: Vector3, r: float, thick: float, id: float, kind: float) -> void:
	for i in 40:
		var a := TAU * i / 40.0
		var b := TAU * (i + 1) / 40.0
		var p := [Vector3(sin(a), 0, cos(a)), Vector3(sin(b), 0, cos(b))]
		_tri(st, at + p[0] * (r - thick), at + p[0] * (r + thick), at + p[1] * (r - thick), id, kind)
		_tri(st, at + p[1] * (r - thick), at + p[0] * (r + thick), at + p[1] * (r + thick), id, kind)


static func _stroke(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, id: float, kind: float) -> void:
	var d := (b - a).normalized()
	for side in [d.cross(Vector3.UP), d.cross(Vector3.RIGHT)]:
		var s: Vector3 = side
		if s.length() < 0.1:
			continue
		s = s.normalized() * thick
		_tri(st, a - s, a + s, b - s, id, kind)
		_tri(st, b - s, a + s, b + s, id, kind)


func _lights() -> void:
	if taken:
		# two work lamps on stands, and what comes in at the window
		for e in [[Vector3(-4.0, 0, -1.6), Vector3(0.6, 1.1, -6.5), true], [Vector3(4.3, 0, -7.6), Vector3(-1.2, 1.0, -3.0), false]]:
			var at: Vector3 = e[0]
			var h := Heap.new()
			var steel := worn(Color("8a7a4a"), 0.6, 0.8, 0.5, 0.4, 0.0)
			h.pipe(at, at + Vector3(0, 2.1, 0), 0.028, steel)
			for i in 3:
				var a := TAU * i / 3.0
				h.pipe(at + Vector3(0, 0.55, 0), at + Vector3(sin(a) * 0.42, 0.01, cos(a) * 0.42), 0.018, steel)
			h.lay(self)
			var head := Node3D.new()
			add_child(head)
			head.position = at + Vector3(0, 2.15, 0)
			head.look_at(e[1])
			box(Vector3(0.44, 0.28, 0.12), Vector3.ZERO, steel, head)
			shiny(Vector3(0.38, 0.22, 0.02), Vector3(0, 0, -0.065), Vector3.FORWARD, Color("fff0cf"), 2.6, head, {"throw": 0.0})
			var l := ShipKit.spot(self, head.position + (e[1] - head.position).normalized() * 0.2, e[1], Color("ffdca4"), 5.4, 46.0, 13.0, e[2])
			l.spot_attenuation = 0.25         # (the rail beside it isn't white)
			l.distance_fade_shadow = 30.0
		var from := ShipKit.spot(self, Vector3(3.0, 6.0, -19.0), Vector3(-1.0, 0.6, -6.0), Color("9fc0ff"), 6.0, 34.0, 22.0, false)
		from.spot_attenuation = 0.3
		light_up(0.10, 0.0)
		return
	lamp_pair(Vector3(0, 4.35, -8.6), 4.2, 2.6, 0, Color("ff3a20"), 7.6, false)
	lamp_pair(Vector3(0, 4.35, -4.4), 4.6, 3.0, 1, Color("ff3018"), 7.6, true)
	lamp_pair(Vector3(0, 4.35, 0.2), 4.0, 2.2, 2, Color("ff5a34"), 7.6, false)
	for e in lamps:
		(e.light as Light3D).distance_fade_shadow = 30.0
	# from outside: the sun on the world below
	var sun := ShipKit.spot(self, Vector3(7.0, 5.0, -20.0), Vector3(-1.4, 0.6, -5.0), Color("ffe6c2") if not hit else Color("ffb48a"), 7.0 if not hit else 4.0, 34.0, 25.0, false)
	sun.spot_attenuation = 0.3
	light_up(1.0 if not hit else 0.0, 0.0 if not hit else 1.0)


# ---------------------------------------------------------------- outside

## The world she's over, the fleet, the stars. (All of it closer and smaller
## than it is: the picture only reaches so far.)
func _outside() -> void:
	var sky := SpaceSkies.pick("anaxes")
	CineKit.space_sky(env, sky, float(SpaceSkies.SKIES[sky].energy) * (0.9 if not hit else 0.65), float(SpaceSkies.SKIES[sky].rot.y))
	var sun := Vector3(-0.6, 0.35, 0.75)
	var at := Vector3(128, -132, -290) if not hit else Vector3(-66, -205, -285)
	var r := 158.0
	var g := PlanetGlobe.make("anaxes", r, (Vector3(0, 2, 0) - at).normalized() * r, sun, 2, 1024)
	g.position = at
	add_child(g)
	_globe = g
	var l := DirectionalLight3D.new()
	l.light_cull_mask = 2
	l.light_energy = 2.2
	l.light_color = Color("fff0dc")
	l.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(l)
	l.look_at_from_position(sun, Vector3.ZERO)
	var rows := [["venator", 92.0, Vector3(-86, 6, -245), 58.0, 0.0, 0.5], ["venator", 60.0, Vector3(44, 26, -330), 40.0, 0.0, 0.3],
			["mixoo", 11.0, Vector3(-16, 13, -120), 74.0, 0.0, 1.1], ["mixoo", 11.0, Vector3(-27, 9, -138), 74.0, 0.0, 1.1]]
	if hit:
		rows = [["venator", 95.0, Vector3(62, 14, -205), 118.0, -13.0, 0.25], ["mixoo", 10.0, Vector3(-24, 15, -125), 200.0, 0.0, 1.4]]
	if taken:
		rows = [["venator", 95.0, Vector3(70, 10, -220), 250.0, 0.0, 0.3], ["mixoo", 10.0, Vector3(-22, 11, -118), 96.0, 0.0, 0.8]]
	for e in rows:
		var s := CineKit.ship(e[0], e[1], true, true)
		add_child(s)
		s.position = e[2]
		s.rotation_degrees = Vector3(e[4], e[3], 0.0)
		for m: GeometryInstance3D in s.find_children("*", "GeometryInstance3D", true, false):
			m.layers = 2
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fleet.append([s, e[5]])
	if hit and not taken:
		# it isn't over out there
		for i in 5:
			var m := CineKit.glow(26.0, Color("ffb070"), 0.0)
			m.position = Vector3(rng.randf_range(-70, 95), rng.randf_range(-6, 52), rng.randf_range(-300, -200))
			m.layers = 2
			add_child(m)
			_far_flash.append([m, 0.0])


# ---------------------------------------------------------------- who works here

func _man(words: Array, at: Vector3, yaw: float, clip: String) -> TrooperRig:
	var r := LiveStage.dressed("", TrooperRig.look_for(LiveStage.nobody("crew%d" % _crew.size(), words)))
	r.anim = clip
	r.position = at
	r.rotation_degrees.y = yaw
	add_child(r)
	LiveStage.show_up(r)
	_crew.append(r)
	return r


## The watch: they sit at their stations and have no time for you.
func _at_work() -> void:
	var clips := ["shuttle/pilot_switches", "sitting_idle", "shuttle/pilot_idle", "shuttle/seat_watch"]
	var i := 0
	for e in [[-1.0, 0], [1.0, 0], [-1.0, 1], [1.0, 2], [-1.0, 3]]:
		var s := float(e[0])
		_man([["infantry"], ["corporal", "infantry"], ["engineer"], ["infantry"], ["arf"]][i], Vector3(s * 4.43, 0, SIDES[e[1]]), s * 90.0, clips[i % 4])
		i += 1
	_man(["infantry", "corporal"], Vector3(3.4, 0, -9.48), 180.0, "sitting_idle")


# ---------------------------------------------------------------- what's left of her

func _wreck() -> void:
	var steel := worn(Color("5a5f66"), 1.6, 0.9, 0.55, 0.4, 0.0)
	var dark := worn(Color("20252b"), 1.4, 0.8, 0.55, 0.35, 0.0)
	var h := Heap.new()
	for i in 80:
		var x := rng.randf_range(-6.0, 6.0)
		var z := rng.randf_range(-10.0, 1.4)
		h.box(Vector3(rng.randf_range(0.05, 0.32), rng.randf_range(0.02, 0.07), rng.randf_range(0.05, 0.24)), Vector3(x, (UP if absf(x) < WIDE else 0.0) + 0.03, z), dark if i % 2 else steel, Vector3(rng.randf_range(-18, 18), rng.randf() * 180.0, rng.randf_range(-18, 18)))
	# plates out of the ceiling, and one hanging by a corner
	for e in [[Vector3(-3.4, 0.35, -6.9), Vector3(2.0, 0.07, 1.4), Vector3(8, 30, 21)], [Vector3(3.3, 0.18, -4.6), Vector3(1.5, 0.07, 1.2), Vector3(-6, 52, -9)], [Vector3(1.55, 0.52, -7.9), Vector3(1.1, 0.06, 0.9), Vector3(4, 20, 10)], [Vector3(2.3, 3.55, -6.2), Vector3(1.9, 0.07, 1.5), Vector3(24, 12, -38)]]:
		h.box(e[1], e[0], steel, e[2])
	h.lay(self, true)
	for i in 11:
		var x := rng.randf_range(-4.4, 4.4)
		var z := rng.randf_range(-9.5, 0.6)
		var d := rng.randf_range(0.7, 1.9) * (1.0 if absf(x) > 1.4 else 0.55)
		var a := rng.randf() * TAU
		cable([Vector3(x, 4.6, z), Vector3(x + 0.1 * cos(a), 4.6 - d * 0.55, z + 0.12 * sin(a)), Vector3(x + 0.4 * cos(a), 4.6 - d, z + 0.4 * sin(a)), Vector3(x + 0.7 * cos(a + 0.6), 4.6 - d * 0.8, z + 0.6 * sin(a + 0.6))], rng.randf_range(0.016, 0.032))
	cable([Vector3(-2.6, 4.6, -7.4), Vector3(-1.2, 3.5, -7.0), Vector3(0.9, 3.4, -6.5), Vector3(2.4, 4.6, -6.2)], 0.03)
	if taken:
		_fall = 9.0
		_rib.transform = _rib_to
		smoke(Vector3(1.0, 2.7, -7.0), 2.6, Color(0.62, 0.56, 0.48, 0.13), 10, Vector3(0.10, 0.03, 0.04), Vector3(3.4, 0.7, 2.6), 11.0)
		smoke(Vector3(3.4, 1.3, -10.2), 0.9, Color(0.4, 0.38, 0.36, 0.3), 8, Vector3(0.03, 0.4, 0.05), Vector3(0.2, 0.1, 0.2), 4.0)
		sparks(Vector3(-5.1, 1.2, -3.2), Vector3(0.6, 0.5, 0.2), 2.2)
		# the welders are at it already
		_man(["engineer"], Vector3(-4.34, 0, -3.0), -90.0, "life/fixing")
		_man(["infantry"], Vector3(4.6, 0, 0.55), 80.0, "life/screwdriver")
		_man(["engineer", "corporal"], Vector3(3.3, 0, -9.3), 170.0, "walk/console")
		return
	fire(Vector3(3.5, 0.85, -10.45), 1.0, 6.0, 4.0)
	fire(Vector3(5.3, 0.8, -3.3), 0.8, 4.6, 2.6)
	fire(Vector3(-5.2, 0.1, -7.7), 1.1, 5.5, 3.2)
	smoke(Vector3(3.4, 2.7, -9.8), 2.2, Color(0.16, 0.12, 0.11, 0.45), 11, Vector3(-0.16, 0.24, 0.16), Vector3(0.7, 0.5, 0.6), 5.5)
	smoke(Vector3(0, 3.7, -5.0), 2.6, Color(0.30, 0.18, 0.15, 0.24), 12, Vector3(0.10, 0.02, 0.12), Vector3(4.0, 0.4, 3.6), 9.0)
	sparks(Vector3(-2.1, 3.3, -6.6), Vector3(0.2, -0.5, 0.3), 2.3)
	sparks(Vector3(1.7, 3.5, -2.2), Vector3(-0.3, -0.5, 0.2), 3.1)
	sparks(Vector3(-5.0, 1.2, 0.7), Vector3(0.7, 0.6, 0.0), 3.6)
	# one of them down against the rail, one with him, one still at his post
	_man(["infantry"], Vector3(1.72, UP, -6.35), -78.0, "life/sad_floor")
	_man(["medic"], Vector3(1.16, UP, -7.1), 32.0, "life/fixing")
	_man(["corporal", "infantry"], Vector3(-3.4, 0, -9.42), 180.0, "shuttle/pilot_switches")
	_man(["engineer"], Vector3(4.4, 0, 0.55), 90.0, "life/fixing")


func _plan() -> void:
	start = "door"
	mark("door", Vector3(0, UP, 1.5), 180.0)
	mark("door2", Vector3(0.75, UP, 1.7), 180.0)
	mark("aft", Vector3(0.0, UP, -0.6), 180.0)                 # halfway up the deck
	mark("aft_left", Vector3(-1.2, UP, -0.9), 160.0)
	mark("aft_right", Vector3(1.25, UP, -0.8), 200.0)
	mark("table_l", Vector3(-1.42, UP, -4.0), 90.0)            # round the plotting table
	mark("table_r", Vector3(1.42, UP, -4.2), -90.0)
	mark("table_a", Vector3(0.1, UP, -2.65), 180.0)
	mark("table_f", Vector3(-0.1, UP, -5.6), 0.0)
	mark("fore", Vector3(0.65, UP, -8.3), 180.0)               # before the window
	mark("fore2", Vector3(-0.75, UP, -8.4), 180.0)
	mark("fore3", Vector3(-1.5, UP, -7.4), 150.0)
	mark("helm", Vector3(0.35, UP, -9.55), 180.0)              # at the main console
	mark("helm2", Vector3(-0.75, UP, -9.5), 160.0)
	mark("left_1", Vector3(-3.4, 0, -4.9), 90.0)               # down on the side decks
	mark("left_2", Vector3(-3.5, 0, 0.9), 40.0)
	mark("right_1", Vector3(3.4, 0, -5.4), -90.0)
	mark("right_2", Vector3(3.6, 0, -1.1), 200.0)
	mark("steps_l", Vector3(-3.0, 0, -1.2), 90.0)
	mark("steps_r", Vector3(3.0, 0, -1.2), -90.0)
	# the corner cameras, two for the length of her
	camera("corner", Vector3(4.6, 3.1, 0.9), Vector3(-0.5, 1.0, -5.6), 56.0, AABB(Vector3(-7, -1, -6.2), Vector3(14, 5, 10)))
	camera("fore", Vector3(-4.7, 3.0, -4.6), Vector3(0.9, 1.05, -9.6), 54.0, AABB(Vector3(-7, -1, -12), Vector3(14, 5, 5.8)))
	camera("wide", Vector3(0.0, 2.75, 2.0), Vector3(0, 1.45, -9.0), 58.0)              # all of it, as it was drawn
	camera("window", Vector3(1.9, 1.75, -5.2), Vector3(-0.2, 1.62, -9.6), 46.0)        # those at the window, and what's outside
	camera("close", Vector3(-0.55, 2.0, -6.55), Vector3(0.75, 1.9, -8.6), 40.0)
	camera("table", Vector3(2.35, 2.2, -1.5), Vector3(-0.35, 1.35, -4.4), 48.0)
	camera("console", Vector3(-1.75, 1.55, -7.55), Vector3(0.25, 1.15, -10.0), 50.0)   # the main console and who stands at it
	# what you can't walk through
	solid(Vector3(0, 1, 2.75), Vector3(15, 2, 0.6))
	solid(Vector3(0, 1, -11.2), Vector3(15, 2, 1.0))
	for s: float in [-1.0, 1.0]:
		solid(Vector3(s * 6.6, 1, -4.5), Vector3(1.2, 2, 16))
		for z in SIDES:
			solid(Vector3(s * 5.45, 1, z), Vector3(0.9, 2, 1.8))
			solid(Vector3(s * 4.43, 1, z), Vector3(0.6, 2, 0.6))
		solid(Vector3(s * (WIDE + 0.02), 1, -5.4), Vector3(0.14, 2, 6.5))
		solid(Vector3(s * (WIDE + 0.02), 1, -9.8), Vector3(0.14, 2, 2.3))
		solid(Vector3(s * (WIDE + 0.02), 1, 0.9), Vector3(0.14, 2, 2.6))
		solid(Vector3(s * 3.4, 1, -10.4), Vector3(1.9, 2, 0.8))
		solid(Vector3(s * 3.4, 1, -9.45), Vector3(0.6, 2, 0.6))
	solid(Vector3(0, 1, -10.5), Vector3(2.6, 2, 0.7))
	post(TABLE, 0.97)
	if hit:
		solid(Vector3(-2.1, 1, -4.78), Vector3(2.9, 2, 0.5), 27.0)      # the rib, as far as it hangs lower than a man
		if not taken:
			post(Vector3(1.5, 0, -6.4), 0.5)
			post(Vector3(1.16, 0, -7.1), 0.35)
	floor_at = _floor


func _floor(p: Vector2) -> float:
	if absf(p.x) < WIDE + 0.03:
		return UP
	if absf(p.x) < WIDE + 0.42 and p.y > -2.0 and p.y < -0.4:
		return UP * 0.5
	return 0.0


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	match what:
		"sector":
			var how := String(args[0]) if args.size() > 0 else "won"
			_map.visible = how != "off"
			_want_turned = 1.0 if how == "won" else 0.0
			if how == "lost":
				_turned = 1.0
		"quake":
			_jolt = maxf(_jolt, float(args[0]) if args.size() > 0 else 0.7)
			jolt_wires(0.5)
		"fall":
			if _rib != null and _fall < 0.0:
				_fall = 0.0
		"push":
			var c: Dictionary = cams.get(String(args[0]) if args.size() > 0 else "", {})
			if not c.is_empty() and args.size() > 1:
				var n := String(args[1]).split_floats(",")
				_pushes[args[0]] = [c.at, Vector3(n[0], n[1], n[2]), 0.0, maxf(0.1, float(args[2]) if args.size() > 2 else 8.0)]
		"alarm":
			pass
		_:
			return false
	return true


func _flick(g: int) -> float:
	var k := 1.0
	if hit and not taken:
		k = 0.8 + 0.2 * sin(t * 3.4 + g * 1.7)
		if fposmod(sin(floorf(t * 11.0 + g * 5.0) * 12.9898) * 43758.5, 1.0) < 0.10:
			k *= 0.45
	return k * (1.0 - 0.6 * clampf(_jolt, 0.0, 1.0) * absf(sin(t * 37.0 + g)))


func tick(delta: float) -> void:
	super(delta)
	_jolt = move_toward(_jolt, 0.0, delta / 0.9)
	if not taken:
		light_up(1.0 if not hit else 0.0, 0.0 if not hit else 1.0)
	_map.rotation.y += delta * 0.16
	_turned = move_toward(_turned, _want_turned, delta / 3.2)
	_holo.set_shader_parameter("turned", _turned)
	if _map.visible:
		_table_lamp.light_color = Color("ff7a5a").lerp(Color("7cc4ff"), _turned)
	for e in _fleet:
		(e[0] as Node3D).position += -(e[0] as Node3D).basis.z * float(e[1]) * delta
	if _globe != null and _globe.has_method("drift"):
		_globe.call("drift", delta)
	for n in _pushes:
		var p: Array = _pushes[n]
		p[2] = float(p[2]) + delta
		cams[n].at = (p[0] as Vector3).lerp(p[1], smoothstep(0.0, 1.0, clampf(float(p[2]) / float(p[3]), 0.0, 1.0)))
	if _fall >= 0.0 and _fall < 5.0 and _rib != null:
		var before := _fall
		_fall += delta
		var u := clampf(_fall / 0.75, 0.0, 1.0)
		_rib.transform = _rib_from.interpolate_with(_rib_to, u * u)
		var after := maxf(0.0, _fall - 0.75)
		_rib.position.y += 0.10 * exp(-after * 7.0) * absf(sin(after * 19.0))
		if before < 0.75 and _fall >= 0.75:
			_jolt = 1.0
			Sfx.play("bridge_fall", -8.0)
			jolt_wires(0.3)
			done.emit("fall")
	if not _far_flash.is_empty():
		_shots_in -= delta
		if _shots_in <= 0.0:
			_shots_in = rng.randf_range(0.5, 2.2)
			_far_flash[rng.randi() % _far_flash.size()][1] = rng.randf_range(0.5, 1.0)
		for e in _far_flash:
			e[1] = move_toward(float(e[1]), 0.0, delta / 0.5)
			CineKit.set_power(e[0], float(e[1]) * float(e[1]) * 2.2)
