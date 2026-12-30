class_name EmptyBeds
extends RefCounted
## What the seven left behind on the Mixoo-1 (Pods; script scenes B and D):
## their names on the upper bunks, a folded blanket on each, Crowe's boots
## drying on the warm pipe, a hand of cards nobody turns over, a mirror with a
## lieutenant's name on it, a bandage on Hunker's coolant pipe. The rooms put
## the things out as they're built (RoomDressing, ReactorRoom) and refresh()
## shows whose are still there: they go when he's back to pick them up.

const GROUP := "left_behind"
## Who sleeps where, [upper, lower], in the order of the bunks in
## RoomDressing._annex: two along the far wall, four along the back (the last
## one by the door), one by the lockers. Cider's has room for somebody beside
## him, which the one in the corner hasn't. "The two by the door. Not
## those": the upper ones all belong to somebody.
const BUNKS := [["starrs", "rook"], ["looker", "hunker"], ["crowe", "tessek"], ["plasma", "pike"], ["finch", "dumpling"], ["sully", "halves"], ["uro", "torque"]]
const PIPE_Y := 2.76
const PIPE_Z := 14.12
const BOOTS_X := -1.72

static var _boots := {}      # a look -> [left, right] as {mesh, mats}


## Something of his: it's only there while he isn't ("missing"), or from the
## day the Bastion was lost ("names").
static func leave(n: Node3D, who: String, how := "missing") -> void:
	n.set_meta("whose", who)
	n.set_meta("how", how)
	n.visible = false
	n.add_to_group(GROUP)


static var _cloths := {}        # colour -> material

## Woven cloth in any colour, the same weave as the bedding's.
static func _cloth(col: Color) -> StandardMaterial3D:
	if not _cloths.has(col):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = load(ShipKit.SKIN + "bed_linen.jpg")
		m.normal_enabled = true
		m.normal_texture = load(ShipKit.SKIN + "bed_linen_n.jpg")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 3.0
		m.roughness = 1.0
		m.metallic_specular = 0.15
		_cloths[col] = m
	return _cloths[col]


## A bunk's name plates and the folded blankets (b: the bunk, its front to z+).
static func bunk(b: Node3D, k: int) -> void:
	for row in 2:
		var id: String = BUNKS[k][row]
		var y := 1.42 if row == 0 else 0.14
		var plate := Node3D.new()
		b.add_child(plate)
		# (the lower one on the drawer under the pillow, clear of the blanket that hangs over the edge)
		plate.position = Vector3(0.24, y + 0.075, 0.475) if row == 0 else Vector3(-0.145 if k == RoomDressing.BUNK_CORNER else 0.56, 0.192, RoomDressing.BUNK_DRAWER + 0.002)
		RoomDressing._box(plate, Vector3(0.5, 0.1, 0.012), Vector3.ZERO, Models.mat(Color("141a22"), 0.4, 0.5))
		var word := Label3D.new()
		word.text = Cast.surname(id).to_upper()
		word.font = UITheme.font(600)
		word.font_size = 64
		word.pixel_size = 0.0012
		word.shaded = true
		word.outline_size = 0
		word.modulate = Color("ffcf8a")
		word.position.z = 0.0085
		plate.add_child(word)
		leave(plate, id, "names")
		if row == 1:
			continue
		var fold := Node3D.new()
		b.add_child(fold)
		fold.position = Vector3(-0.42, y + 0.305, 0.03)
		var wool := _cloth(Color("66778f"))
		for i in 3:
			RoomDressing._box(fold, Vector3(0.42 - i * 0.012, 0.034, 0.52 - i * 0.02), Vector3(0.003 * i, 0.02 + i * 0.036, 0.004 * i), wool)
		RoomDressing._box(fold, Vector3(0.055, 0.118, 0.535), Vector3(0.0, 0.058, 0.002), _cloth(Color("b98a2e")))
		leave(fold, id)
		if id == "sully":
			# The tray Cider brought him, its near rim out over the edge, as he can reach.
			var meal := MessHall._meal(b, Vector3(0.22, y + 0.307, 0.31), 0.0, 0.8)
			meal.name = "LeftTray"
			leave(meal, id)
		elif id == "finch":
			# Half a ration bar, from whoever sleeps underneath.
			var bar := Node3D.new()
			bar.name = "LeftBar"
			b.add_child(bar)
			bar.position = Vector3(0.3, y + 0.30, 0.24)
			bar.rotation.y = 0.5
			RoomDressing._box(bar, Vector3(0.075, 0.018, 0.04), Vector3.ZERO, Models.mat(Color("8a6238"), 0.0, 0.85))
			RoomDressing._box(bar, Vector3(0.07, 0.021, 0.043), Vector3(-0.055, 0, 0), Models.mat(Color("c3c9cf"), 0.5, 0.35))
			leave(bar, id)


## The warm pipe along the bunk room's ceiling, and where Crowe's boots hang.
static func pipe(root: Node3D) -> void:
	var from := RoomDressing.BUNK_X.x + 0.05
	var to := RoomDressing.BUNK_X.y - 0.05
	var metal := Models.mat(Color("7a5238"), 0.55, 0.42)
	_tube(root, Vector3(from, PIPE_Y, PIPE_Z), Vector3(to, PIPE_Y, PIPE_Z), 0.055, metal)
	var ring := Models.mat(Color("2b323b"), 0.6, 0.45)
	var x := from + 0.45
	while x < to:
		_tube(root, Vector3(x - 0.035, PIPE_Y, PIPE_Z), Vector3(x + 0.035, PIPE_Y, PIPE_Z), 0.073, ring)
		RoomDressing._box(root, Vector3(0.045, RoomDressing.ANNEX_H - PIPE_Y - 0.04, 0.03), Vector3(x, (RoomDressing.ANNEX_H + PIPE_Y + 0.04) / 2.0, PIPE_Z), ring)
		x += 1.42
	var hook := Node3D.new()
	hook.name = "CrowesBoots"
	root.add_child(hook)
	hook.position = Vector3(BOOTS_X, PIPE_Y, PIPE_Z)
	leave(hook, "crowe")


## Five cards face down in front of an empty stool: Starrs's go. (`top`: the
## table's top, `to` the stool he isn't on.)
static func cards(root: Node3D, top: Vector3, to: Vector3) -> void:
	var hand := Node3D.new()
	root.add_child(hand)
	var way := Vector3(to.x - top.x, 0, to.z - top.z).normalized()
	hand.position = top + way * 0.3
	hand.rotation.y = atan2(way.x, way.z)
	lay(hand, fan(5, 0.2))
	leave(hand, "starrs")


## Where the cards of a hand lie, spread `apart` (radians) from one to the next, for
## whoever sits towards z+.
static func fan(n: int, apart: float) -> Array:
	var out := []
	for k in n:
		var turn := Basis(Vector3.UP, ((n - 1) / 2.0 - k) * apart)
		out.append(Transform3D(turn * Basis(Vector3.UP, PI / 2.0), Vector3(0, k * CardTable.STEP, 0.07) + turn * Vector3(0, 0, -0.10)))
	return out


## Cards of the 77th's own pack (CardTable), face down: a Transform3D for each, its
## long side along x. The ones on the table itself have their soft dark under them.
static func lay(root: Node3D, at: Array) -> void:
	var down := at.filter(func(x: Transform3D) -> bool: return x.origin.y < CardTable.STEP * 0.5)
	for e in [[CardTable._sheet(), CardTable._shade(false), down, 0.0003], [CardTable._card(), CardTable._paper(false), at, CardTable.THICK]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = e[0]
		mm.instance_count = (e[2] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, (e[2][i] as Transform3D).translated(Vector3(0, e[3], 0)))
			mm.set_instance_color(i, Color.WHITE if e[3] > 0.0005 else Color(0, 0, 0, 0.5))
		var n := MultiMeshInstance3D.new()
		n.name = "Cards"
		n.multimesh = mm
		n.material_override = e[1]
		root.add_child(n)


## A shaving mirror with the lieutenant's name on it, and the number Vale has
## given it. (x+ to the right as you look at it, its face to z+.)
static func mirror(root: Node3D, at: Vector3, yaw: float) -> void:
	var m := Node3D.new()
	root.add_child(m)
	m.position = at
	m.rotation.y = yaw
	RoomDressing._box(m, Vector3(0.34, 0.46, 0.02), Vector3.ZERO, Models.mat(Color("c9a045"), 0.8, 0.3))
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.42)
	glass.mesh = quad
	glass.position.z = 0.0145
	glass.material_override = _mirror()
	m.add_child(glass)
	_tag(m, "LT. LOOKER", Vector3(0, -0.262, 0.012), Vector2(0.24, 0.052), Color("141a22"), Color("ffcf8a"))
	_tag(m, "ITEM 4,417-B", Vector3(0.066, 0.186, 0.018), Vector2(0.15, 0.03), Color("e8e2d2"), Color("20262e"), 0.05)
	leave(m, "looker")


## What the mirror shows: the locker room as seen from where it hangs, looked up
## along the reflected line of sight, so it turns as you walk past.
static func _mirror() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode unshaded;
uniform sampler2D room : source_color, repeat_disable, filter_linear_mipmap;
varying vec3 at;
varying vec3 eye;
void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec3 v = normalize(at - eye);
	vec2 p = vec2(-v.x, -v.y) / max(-v.z, 0.05) / (2.0 * tan(radians(50.0))) + 0.5;
	vec3 c = texture(room, clamp(p, vec2(0.01), vec2(0.99))).rgb;
	vec2 e = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.86, 1.0, max(e.x, e.y));
	float streak = smoothstep(0.03, 0.0, abs(fract(UV.x * 0.8 + UV.y * 0.55) - 0.5) - 0.05) * 0.05;
	ALBEDO = c * vec3(0.78, 0.84, 0.86) * (1.0 - 0.45 * edge) + streak;
}"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("room", load("res://assets/fx/looker_mirror.jpg"))
	return mat


static func _tag(up: Node3D, text: String, at: Vector3, size: Vector2, back: Color, ink: Color, tilt := 0.0) -> void:
	var t := Node3D.new()
	up.add_child(t)
	t.position = at
	t.rotation.z = tilt
	RoomDressing._box(t, Vector3(size.x, size.y, 0.006), Vector3.ZERO, Models.mat(back, 0.1, 0.8))
	var word := Label3D.new()
	word.text = text
	word.font = UITheme.font(600)
	word.font_size = 64
	word.pixel_size = size.y * 0.82 / 64.0
	word.shaded = true
	word.outline_size = 0
	word.modulate = ink
	word.position.z = 0.0045
	t.add_child(word)


## Plasma's bandage round a pipe: from a to b, r wide. One long strip, every
## turn half over the last one, and an end he never tucked in.
static func bandage(root: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	const TURNS := 8.3
	const SEGS := 28
	# Across the strip: where, how far off the pipe, how it leans, how dark (its
	# upper edge lies on the turn before, and leaves a shadow under it).
	const ACROSS := [[-0.5, 0.0, -0.7, 0.42], [-0.38, 0.003, -0.35, 0.8], [0.0, 0.008, 0.0, 1.0], [0.4, 0.012, 0.35, 0.96], [0.5, 0.012, 0.9, 0.7]]
	var h := Node3D.new()
	root.add_child(h)
	h.position = a
	h.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	var long := a.distance_to(b)
	var wide := long / TURNS * 1.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(TURNS * SEGS)
	var row := ACROSS.size()
	for k in n + 1:
		var ang := TAU * k / SEGS
		var dir := Vector3(cos(ang), 0, sin(ang))
		# (Wound by hand: no turn sits quite like the last one.)
		var at := (long - wide) * k / n + wide * 0.5 + 0.008 * sin(ang * 0.37 + 1.0) + 0.006 * sin(ang + 0.6)
		var fat := 0.009 * sin(PI * k / n) + 0.0012 * sin(ang * 5.0)
		for e in ACROSS:
			st.set_color(Color.WHITE * float(e[3]))
			st.set_normal((dir + Vector3(0, float(e[2]), 0)).normalized())
			st.add_vertex(dir * (r + 0.003 + float(e[1]) + fat) + Vector3(0, at + wide * float(e[0]), 0))
	for k in n:
		for j in row - 1:
			for i in [0, row, 1, 1, row, row + 1]:
				st.add_index(k * row + j + int(i))
	# The end hangs straight down off the pipe, a little curled.
	var last := TAU * n / SEGS
	var down := (h.basis.inverse() * Vector3.DOWN).normalized()
	var off := Vector3(cos(last), 0, sin(last)) * (r + 0.014) + Vector3(0, long - wide * 0.5, 0)
	var first := (n + 1) * row
	for k in 7:
		var t := k / 6.0
		var mid := off + down * 0.17 * t + Vector3(0, 0.022 * t * t, 0) + Vector3(cos(last), 0, sin(last)) * 0.016 * sin(t * 4.0)
		for side in [-0.5, 0.5]:
			st.set_color(Color.WHITE * (0.95 - 0.2 * t))
			st.set_normal((Vector3(cos(last), 0, sin(last)) + down * 0.6 * cos(t * 4.0)).normalized())
			st.add_vertex(mid + Vector3(0, wide * side * (0.96 - 0.12 * t), 0) + down * (0.02 * t if side > 0.0 else 0.0))
	for k in 6:
		for i in [0, 2, 1, 1, 2, 3]:
			st.add_index(first + k * 2 + int(i))
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("b3aa95")
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 1.0
	cloth.metallic_specular = 0.1
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := MeshInstance3D.new()
	strip.mesh = st.commit()
	strip.material_override = cloth
	h.add_child(strip)
	leave(h, "plasma")


static func _tube(root: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 20
	c.rings = 1
	m.mesh = c
	m.material_override = mat
	m.position = (a + b) / 2.0
	m.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	root.add_child(m)
	return m


# ---------------------------------------------------------------- the hub

## Whose things are still there (CommandRoom._refresh_crew).
static func refresh(room: Node3D) -> void:
	if not room.is_inside_tree():
		return
	for n in room.get_tree().get_nodes_in_group(GROUP):
		if not room.is_ancestor_of(n):
			continue
		var who := String(n.get_meta("whose"))
		var there := Pods.missing(who)
		if String(n.get_meta("how")) == "names":
			there = Pods.used() and String(Game.pods.get("starrs", "aboard")) != "aboard" and not Game.cast_dead(who)
		(n as Node3D).visible = there
		if there and n.name == "CrowesBoots" and n.get_child_count() == 0:
			_hang(n as Node3D)
			for v in n.find_children("*", "VisualInstance3D", true, false):
				(v as VisualInstance3D).layers = 1 << (RoomDressing.ANNEX_LAYER - 1)


## His own boots, off his own model, tied together over the pipe.
static func _hang(hook: Node3D) -> void:
	var pair := boots(Cast.look_of("crowe"))
	var cord := Models.mat(Color("23282f"), 0.0, 0.9)
	for k in pair.size():
		var side := -1.0 if k == 0 else 1.0
		var drop := 0.34 if k == 0 else 0.42       # (one hangs lower: he tied it in a hurry)
		var b := MeshInstance3D.new()
		b.mesh = pair[k].mesh
		for i in b.mesh.get_surface_count():
			b.set_surface_override_material(i, pair[k].mats[i])
		var h := Node3D.new()
		hook.add_child(h)
		h.position = Vector3(0.075 * side, -drop, 0.06 * side)
		h.rotation_degrees = Vector3(24.0 + 5.0 * side, 14.0 * side + 20.0, 5.0 * side)
		h.add_child(b)
		b.position = -(pair[k].top as Vector3)
		_tube(hook, h.position, Vector3(0.03 * side, 0.02, 0.058 * side), 0.006, cord)
	_tube(hook, Vector3(-0.03, 0.055, -0.058), Vector3(0.03, 0.055, 0.058), 0.007, cord)


## The boots of a trooper's model: everything below the ankle cut off its legs,
## as he stands at rest. [{mesh, mats, top (the middle of the opening)}] for the
## left and the right one.
static func boots(look: String) -> Array:
	if _boots.has(look):
		return _boots[look]
	const CUT := 0.225
	var rig := TrooperRig.create(1.8, Color.WHITE, look, false)
	var out := []
	for side in [-1.0, 1.0]:
		var mesh := ArrayMesh.new()
		var mats := []
		var lip: Array[Vector3] = []
		for n in rig.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.visible:
				continue
			var xf := Transform3D.IDENTITY
			var p: Node = mi
			while p != null and p != rig:
				if p is Node3D:
					xf = (p as Node3D).transform * xf
				p = p.get_parent()
			if (xf * mi.get_aabb()).position.y > CUT:
				continue
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				if ix.is_empty():
					ix = PackedInt32Array(range(v.size()))
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var any := false
				for t in range(0, ix.size() - 2, 3):
					var q := [xf * v[ix[t]], xf * v[ix[t + 1]], xf * v[ix[t + 2]]]
					if maxf(q[0].y, maxf(q[1].y, q[2].y)) > CUT or signf((q[0].x + q[1].x + q[2].x)) != side:
						continue
					any = true
					for c in 3:
						st.set_normal((xf.basis * nor[ix[t + c]]).normalized())
						st.set_uv(uv[ix[t + c]])
						st.add_vertex(q[c])
						if q[c].y > CUT - 0.035:
							lip.append(q[c])
				if any:
					st.index()
					st.commit(mesh)
					var m := mi.get_active_material(s)
					mats.append(m)
		if mesh.get_surface_count() == 0:
			continue
		# The opening: dark inside.
		var top := Vector3.ZERO
		for q in lip:
			top += q
		top /= maxf(lip.size(), 1.0)
		var wide := Vector2.ZERO
		for q in lip:
			wide = Vector2(maxf(wide.x, absf(q.x - top.x)), maxf(wide.y, absf(q.z - top.z)))
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 18:
			for e in [Vector3.ZERO, Vector3(sin(TAU * k / 18.0) * wide.x, 0, cos(TAU * k / 18.0) * wide.y) * 0.93, Vector3(sin(TAU * (k + 1) / 18.0) * wide.x, 0, cos(TAU * (k + 1) / 18.0) * wide.y) * 0.93]:
				st2.set_normal(Vector3.UP)
				st2.add_vertex(Vector3(top.x, minf(top.y, CUT - 0.03), top.z) + e)
		st2.commit(mesh)
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color("0c0e12")
		dark.roughness = 1.0
		dark.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats.append(dark)
		out.append({"mesh": mesh, "mats": mats, "top": Vector3(top.x, CUT - 0.01, top.z)})
	rig.queue_free()
	_boots[look] = out
	return out
