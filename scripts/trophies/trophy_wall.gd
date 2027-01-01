class_name TrophyWall
extends Node3D
## The tool board on the hangar's back wall, between the reactor's door and the
## memorial's: three steel plates, hooks, a shelf under them and a lamp over each.
## What you've won in the war hangs on it (Trophies says what). Where something
## is still missing its outline is painted on the steel.
##
## A piece is one mesh (tools/bake_trophies.gd). A plate's face is put together
## here when what hangs on it changes: the bare plate, the outlines, and the soft
## shadow of every piece that's there (tools/trophy_paint.py paints them).
##
## Local axes: x to your right along the board, y up, z out of it. Metres.

const AT_WALL := Vector3(-9.95, 0.0, 14.72)
const SPAN := Vector2(-2.60, 2.38)          ## with the switch beside it
const DIR := "res://assets/trophies/"
## The middle of every piece.
const AT := {
	"nameplate": Vector2(-1.63, 2.585), "photo": Vector2(-1.925, 2.115), "form": Vector2(-1.25, 2.035),
	"badge_77": Vector2(-2.150, 1.585), "badge_496": Vector2(-1.974, 1.598), "badge_38": Vector2(-1.798, 1.583), "badge_91": Vector2(-1.622, 1.594),
	"badge_100": Vector2(-1.446, 1.581), "badge_50": Vector2(-1.270, 1.597), "badge_83": Vector2(-1.094, 1.586),
	"e5s": Vector2(0.03, 2.755), "b2": Vector2(-0.475, 2.115), "commander": Vector2(0.565, 2.33), "b1": Vector2(0.285, 1.885),
	"e5": Vector2(-0.49, 1.44), "key": Vector2(0.79, 1.80), "b1_arm": Vector2(0.44, 1.465),
	"droideka": Vector2(1.55, 2.36), "commando": Vector2(1.235, 1.80), "tactical": Vector2(1.72, 1.80), "droideka_leg": Vector2(1.62, 1.42), "blade": Vector2(2.165, 1.90),
}
const PANELS := {
	"a": [Vector2(-2.35, 1.14), Vector2(-0.93, 1.14), Vector2(-0.93, 2.88), Vector2(-2.20, 2.88), Vector2(-2.35, 2.73)],
	"b": [Vector2(-0.93, 1.14), Vector2(0.97, 1.14), Vector2(0.97, 3.10), Vector2(-0.60, 3.10), Vector2(-0.71, 3.05), Vector2(-0.93, 3.05)],
	"c": [Vector2(0.97, 1.14), Vector2(2.23, 1.14), Vector2(2.35, 1.26), Vector2(2.35, 2.76), Vector2(1.36, 2.76), Vector2(1.30, 2.70), Vector2(0.97, 2.70)],
}
## Emberwake's name, cut out of her side: one end is torn.
const NAMEPLATE := [Vector2(-0.55, -0.108), Vector2(0.30, -0.108), Vector2(0.375, -0.100), Vector2(0.44, -0.108), Vector2(0.525, -0.104), Vector2(0.548, -0.060),
	Vector2(0.530, -0.028), Vector2(0.552, 0.012), Vector2(0.538, 0.052), Vector2(0.556, 0.108), Vector2(-0.525, 0.108), Vector2(-0.55, 0.083)]
const SHELF := {"u0": -2.33, "u1": 2.33, "v": 1.115, "deep": 0.215}
const ON_SHELF := {"mug": -2.09, "dice": -1.955, "tin": -1.80, "note": -1.62, "thermos": 1.02, "spanner": 1.46, "rag": 1.718, "toolbox": 1.98}
## Where a figure stands once it's found: [along the shelf, off its middle, which way, how].
const FIGURES := {"9th": [-0.50, 0.012, 0.42, "walk/at_ease"], "sharp": [-0.345, -0.016, 0.12, "walk/folded"], "341st": [-0.18, 0.018, -0.16, "walk/hips"],
	"contagion": [-0.02, -0.006, -0.5, "walk/one_hip"]}
## foot: where it's bolted on. to: what it's turned at. rise: how high its head is over the foot.
const LAMPS := {
	"a": {"foot": Vector3(-1.62, 2.80, 0), "to": Vector3(-1.64, 1.92, 0), "rise": 0.32, "power": 1.12},
	"b": {"foot": Vector3(-0.22, 3.055, 0), "to": Vector3(0.02, 1.90, 0), "rise": 0.26, "power": 1.0},
	"c": {"foot": Vector3(1.66, 2.70, 0), "to": Vector3(1.66, 1.80, 0), "rise": 0.34, "power": 1.12},
}
const LAMP_OUT := 0.70
const GLOW := Color("ffcb92")
const SMALL_TO := 18.0            ## metres off, past which you don't see what's on the shelf

const BULB := "
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec4 room = vec4(1.0);
void fragment() {
	ALBEDO = (COLOR.r > 0.75 ? vec3(1.35, 0.96, 0.50) : vec3(0.95, 0.54, 0.21)) * room.rgb;
}"
const HALO := "
shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 room = vec4(1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = 0.27 * exp(-d * d * 9.0) + 0.05 * exp(-d * d * 2.6);
	ALBEDO = vec3(1.0, 0.60, 0.25) * a * smoothstep(1.0, 0.7, d) * room.rgb;
}"

## A plate's face being put together, off to the side of the game.
class Painting:
	extends RefCounted
	var panel := ""
	var key := ""
	var here := {}
	var task := -1
	var img: Image

	func run() -> void:
		img = TrophyWall._paint(panel, here)


static var _mats := {}
static var _done := {}            # plate -> [what hangs on it, its picture]: another hangar (a scene) has the same
var things := {}                  ## what's up there: {id: its MeshInstance3D}
var _faces := {}                  # plate -> its paint
var _keys := {}                   # plate -> what its face shows, or will
var _jobs: Array[Painting] = []
var _posing := []                 # figures taking up their pose: [id, rig, frames]


# ================================================================ where things are

## A tin, a flask or a box of tools out of the room's own things.
static func prop(n: Node3D, id: String) -> void:
	match id:
		"tin":
			VetProps.put(n, "tin", Vector3(0, 0, -0.01), 35.0)
		"thermos":
			VetProps.put(n, "thermos", Vector3(0, 0, -0.03), -38.0, 0.92)
		"toolbox":
			VetProps.put(n, "toolbox", Vector3(0, 0, -0.012), 5.0, 0.80)


static func shelf_at(id: String) -> Vector3:
	return Vector3(ON_SHELF[id], SHELF.v, float(SHELF.deep) * 0.5)


static func rect_of(panel: String) -> Rect2:
	var r := Rect2(PANELS[panel][0], Vector2.ZERO)
	for p: Vector2 in PANELS[panel]:
		r = r.expand(p)
	return r


static func lamp_way(d: Dictionary) -> Vector3:
	return (Vector3(0, -1, -0.34).normalized() + Vector3((float(d.to.x) - float(d.foot.x)) * 0.35, 0, 0)).normalized()


# ================================================================ putting it up

## The board and its lamps, and what hangs there now.
static func build(root: Node3D, info: Dictionary) -> void:
	var w := TrophyWall.new()
	w.name = "TrophyWall"
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	w.transform = Transform3D(Basis(Vector3.UP, PI), AT_WALL)
	w._stand()
	root.add_child(w)
	info.trophies = w
	var mid := Vector3(AT_WALL.x - (SPAN.x + SPAN.y) / 2.0, 1.65, AT_WALL.z - 0.235)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, mid), Vector3(SPAN.y - SPAN.x, 3.3, 0.53))
	w.refresh()


func _stand() -> void:
	for panel: String in PANELS:
		var m := _mesh(load(DIR + "plate_%s.res" % panel))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in m.mesh.get_surface_count():
			if m.mesh.surface_get_name(s) == "pic:face_" + panel:
				_faces[panel] = m.get_active_material(s)
		add_child(m)
	var backs := _mesh(load(DIR + "backs.res"))
	backs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(backs)
	for id: String in LAMPS:
		var d: Dictionary = LAMPS[id]
		var m := _mesh(load(DIR + "lamp_%s.res" % id))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var head: Vector3 = d.foot + Vector3(0, d.rise, LAMP_OUT)
		var way := lamp_way(d)
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.42)
		halo.mesh = q
		halo.set_surface_override_material(0, _glow("halo", HALO))
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = head + way * 0.075
		add_child(halo)
		var l := ShipKit.spot(self, head + way * 0.085, d.to, GLOW, 5.6 * float(d.power), 78.0, 3.6, id == "b")
		l.spot_angle_attenuation = 6.0
		l.spot_attenuation = 0.7
		l.shadow_opacity = 0.75
		l.shadow_blur = 2.4
		l.light_cull_mask = 1
		l.light_specular = 0.28
		_far(l)
	# What the lit board throws back: on undersides, the shelf, whoever stands there.
	var back := ShipKit.lamp(self, Vector3(0.45, 1.42, 1.0), Color("ffcf9e"), 0.52, 3.2, false)
	back.omni_attenuation = 1.0
	back.light_specular = 0.1
	back.light_cull_mask = 1
	_far(back)


func _far(l: Light3D) -> void:
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 6.0


## What belongs up there now. Pieces come and go at once, the plates' faces a
## moment later; `now`: wait for them.
func refresh(now := false) -> void:
	var all := Trophies.all()
	for id: String in things.keys():
		if not id in all:
			(things[id] as Node).queue_free()
			things.erase(id)
	for id: String in all:
		if things.has(id):
			continue
		if id.begins_with("fig_"):
			_figure(id)
			continue
		var n: Node3D
		if AT.has(id):
			var m := _mesh(load(DIR + id + ".res"))
			m.position = Vector3(AT[id].x, AT[id].y, 0)
			if m.get_aabb().end.z < 0.05:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n = m
		elif VetProps.PROPS.has(id):
			n = Node3D.new()
			prop(n, id)
			(n.get_child(0) as MeshInstance3D).visibility_range_end = SMALL_TO
			n.position = shelf_at(id)
		else:
			n = _mesh(load(DIR + id + ".res"))
			(n as MeshInstance3D).visibility_range_end = SMALL_TO
			n.position = shelf_at(id)
		things[id] = n
		add_child(n)
	for panel: String in PANELS:
		_face(panel, all)
	if now:
		for j in _jobs:
			WorkerThreadPool.wait_for_task_completion(j.task)
			j.task = -1
		_hang_up()
	set_process(not _jobs.is_empty() or not _posing.is_empty())


func _process(_delta: float) -> void:
	var ready := _jobs.filter(func(j: Painting) -> bool: return WorkerThreadPool.is_task_completed(j.task))
	for j: Painting in ready:
		WorkerThreadPool.wait_for_task_completion(j.task)
		j.task = -1
	if not ready.is_empty():
		_hang_up()
	_pose()
	set_process(not _jobs.is_empty() or not _posing.is_empty())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for j in _jobs:
			if j.task >= 0:
				WorkerThreadPool.wait_for_task_completion(j.task)


## Where a piece is, hooks left out: for whoever looks at it.
func box_of(id: String) -> AABB:
	var n: Node3D = things.get(id)
	if n == null:
		return AABB()
	if id.begins_with("fig_"):
		return AABB(n.position - Vector3(0.07, 0, 0.07), Vector3(0.14, 0.20, 0.14))
	if n is MeshInstance3D:
		return n.transform * (n as MeshInstance3D).get_aabb()
	var m := n.get_child(0) as MeshInstance3D
	return n.transform * m.transform * m.get_aabb()


## What you look at from there, in the board's own space: a piece with a name.
func under(from: Vector3, way: Vector3, reach: float) -> String:
	var out := ""
	var best := INF
	for id: String in things:
		if Trophies.words(id).is_empty():
			continue
		var b := box_of(id).grow(0.008)
		var hit: Variant = b.intersects_ray(from, way)
		if hit == null or from.distance_to(hit) > reach:
			continue
		# (where two are in line the one you look at more squarely)
		var mid := b.get_center() - from
		var off := (mid - way * mid.dot(way)).length() / (b.size.x + b.size.y)
		if off < best:
			best = off
			out = id
	return out


## One of every paint there is, up there for as long as the room is made ready.
func warm(on: bool) -> void:
	for id: String in ["b1", "photo"]:
		var key := "warm_" + id
		if on and not things.has(id) and not has_node(key):
			var m := _mesh(load(DIR + id + ".res"))
			m.name = key
			m.position = Vector3(AT[id].x, AT[id].y, 0)
			add_child(m)
		elif not on and has_node(key):
			get_node(key).queue_free()


# ================================================================ the plates' faces

func _face(panel: String, all: Array) -> void:
	var r := rect_of(panel)
	var on := all.filter(func(id: String) -> bool: return (AT.has(id) and r.has_point(AT[id])) or (ON_SHELF.has(id) and r.position.x <= float(ON_SHELF[id]) and float(ON_SHELF[id]) < r.end.x))
	on.sort()
	var key := ",".join(on)
	if _keys.get(panel, "-") == key:
		return
	_keys[panel] = key
	if _done.has(panel) and _done[panel][0] == key:
		_wear(panel, _done[panel][1])
		return
	_layers()
	var j := Painting.new()
	j.panel = panel
	j.key = key
	for id in on:
		j.here[id] = true
	j.task = WorkerThreadPool.add_task(j.run)
	_jobs.append(j)


## The faces that are ready, onto their plates.
func _hang_up() -> void:
	for j in _jobs:
		if j.task < 0 and _keys[j.panel] == j.key:
			var t := ImageTexture.create_from_image(j.img)
			_done[j.panel] = [j.key, t]
			_wear(j.panel, t)
	_jobs = _jobs.filter(func(j: Painting) -> bool: return j.task >= 0)


func _wear(panel: String, t: Texture2D) -> void:
	var m: StandardMaterial3D = _faces[panel]
	m.albedo_texture = t
	m.albedo_color = Color.WHITE


static func _layers() -> Dictionary:
	if not _mats.has("layers"):
		_mats.layers = (load(DIR + "layers.json") as JSON).data
	return _mats.layers


## The bare plate; then for every place the outline of what belongs there, or what's
## left of it round the thing itself; then the shadows. (Runs beside the game.)
static func _paint(panel: String, here: Dictionary) -> Image:
	var img: Image = (load(DIR + "face_%s.webp" % panel) as Image).duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var marks: Image = load(DIR + "marks_%s.webp" % panel)
	var shade: Image = load(DIR + "shade_%s.webp" % panel)
	var all: Dictionary = _mats.layers[panel]
	for id: String in all.marks:
		var e: Array = all.marks[id]["worn" if here.has(id) else "full"]
		if not e.is_empty():
			img.blend_rect(marks, Rect2i(e[0], e[1], e[2], e[3]), Vector2i(e[4], e[5]))
	var k := int(all.coarse)
	for id: String in all.shade:
		if id == "iron" or here.has(id):
			var e: Array = all.shade[id]
			var soft := shade.get_region(Rect2i(e[0], e[1], e[2], e[3]))
			soft.resize(int(e[2]) * k, int(e[3]) * k, Image.INTERPOLATE_BILINEAR)
			img.blend_rect(soft, Rect2i(Vector2i.ZERO, soft.get_size()), Vector2i(e[4], e[5]))
	img.convert(Image.FORMAT_RGB8)
	img.generate_mipmaps()
	return img


# ================================================================ paint

static func _mesh(mesh: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	for s in mesh.get_surface_count():
		m.set_surface_override_material(s, _mat(mesh, mesh.surface_get_name(s)))
	return m


static func _mat(mesh: ArrayMesh, what: String) -> Material:
	if what.begins_with("skin:"):
		return _skin(mesh.resource_path, mesh.get_meta("skins")[int(what.get_slice(":", 1))], what)
	if what.begins_with("pic:face_"):
		return _plate(what.trim_prefix("pic:"))
	if _mats.has(what):
		return _mats[what]
	var m: Material
	match what:
		"steel":
			m = _ship(preload("res://scripts/trophies/steel.gdshader"))
		"worn":
			m = ShaderMaterial.new()
			(m as ShaderMaterial).shader = preload("res://scripts/trophies/edge.gdshader")
		"thin":
			# (an arm as thin as that stays out of the picture of depths: the soft
			# creases drew a hairy edge round it)
			var t := Models.mat(Color("54616d"), 0.35, 0.5).duplicate() as StandardMaterial3D
			t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			t.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m = t
		"bulb":
			m = _glow(what, BULB)
		_:
			m = _picture(what.trim_prefix("pic:"))
	_mats[what] = m
	return m


static func _ship(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("skin", load(ShipKit.SKIN + "paint_albedo.jpg"))
	m.set_shader_parameter("skin_r", load(ShipKit.SKIN + "paint_rough.jpg"))
	return m


static func _glow(what: String, code: String) -> ShaderMaterial:
	if not _mats.has(what):
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = code
		_mats[what] = LampKit.know(m, true, false)
	return _mats[what]


static func _skin(from: String, set: Dictionary, what: String) -> ShaderMaterial:
	var key := from + what
	if not _mats.has(key):
		var m := _ship(preload("res://scripts/trophies/trophy.gdshader"))
		for k: String in set:
			if k == "tex":
				if String(set.tex) != "":
					m.set_shader_parameter("tex", load(set.tex))
			elif k == "hits":
				var at := PackedVector4Array(set.hits)
				at.resize(6)
				m.set_shader_parameter("hits", at)
			else:
				m.set_shader_parameter(k, set[k])
		_mats[key] = m
	return _mats[key]


static func _painted(metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.metallic = metal
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func _maps(m: StandardMaterial3D, what: String) -> void:
	m.normal_enabled = true
	m.normal_texture = load(DIR + what + "_n.webp")
	m.roughness = 1.0
	m.roughness_texture = load(DIR + what + "_r.webp")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN


## A plate's own: no two hangars share one. The shadows on it are painted.
static func _plate(what: String) -> StandardMaterial3D:
	var m := _painted(0.28, 1.0)
	m.albedo_color = Color("2b333b")
	m.disable_receive_shadows = true
	_maps(m, what)
	return m


static func _picture(what: String) -> StandardMaterial3D:
	var m := _painted(0.0, 0.55)
	m.albedo_texture = load(DIR + what + ".webp")
	match what:
		"nameplate", "shelf":
			m.metallic = 0.25
			_maps(m, what)
		"lip":
			m.metallic = 0.25
		"rag":
			m.roughness = 0.95
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"note":
			m.roughness = 0.85
		_:
			if what.begins_with("badge_"):
				m.metallic = 0.15
				m.roughness = 0.38
	return m


# ================================================================ the figures you've found

## A man as big as your hand: he takes up his pose out of sight, and then he's
## a thing like the others.
func _figure(id: String) -> void:
	var which := id.trim_prefix("fig_")
	if not FIGURES.has(which) or not Finds.LIST.has(which) or _posing.any(func(e: Array) -> bool: return e[0] == id):
		return
	_posing.append([id, null, 0])


func _pose() -> void:
	if _posing.is_empty() or not is_inside_tree():
		return
	var e: Array = _posing[0]
	var how: Array = FIGURES[String(e[0]).trim_prefix("fig_")]
	if e[1] == null:
		var look := Finds.look(String(Finds.LIST[String(e[0]).trim_prefix("fig_")].kits[0][0]))
		var r := TrooperRig.create(FindProp.TALL, Color.WHITE, look, false)
		r.anim_set = "hub"
		r.anim = how[3]
		r.position = Vector3(0, -6, 0)
		add_child(r)
		e[1] = r
		return
	e[2] += 1
	if e[2] < 4:
		return
	_posing.pop_front()
	var rig: TrooperRig = e[1]
	var n := Node3D.new()
	n.position = Vector3(how[0], SHELF.v, float(SHELF.deep) * 0.5 + float(how[1]))
	n.rotation.y = how[2]
	n.scale = Vector3.ONE * 1.12
	add_child(n)
	for s in FindProp.stand():
		n.add_child(s)
	var back := rig.global_transform.affine_inverse()
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null:
			continue
		var still := MeshInstance3D.new()
		still.mesh = m.bake_mesh_from_current_skeleton_pose() if m.skin != null else m.mesh
		if still.mesh == null:
			still.free()
			continue
		still.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.017, 0)) * back * m.global_transform
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is StandardMaterial3D:
				mat = mat.duplicate()
				(mat as StandardMaterial3D).emission_enabled = false
				(mat as StandardMaterial3D).albedo_color *= Color(0.60, 0.58, 0.56)
			still.set_surface_override_material(i, mat)
		n.add_child(still)
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = SMALL_TO
	rig.queue_free()
	things[e[0]] = n
