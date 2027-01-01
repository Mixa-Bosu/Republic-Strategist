class_name MemorialWall
extends Node3D
## Who is in the memorial hall: every man who fell has a niche of his own, the
## first by the window (MemorialRoom.niche), with his own helmet in it, a lamp
## over that and his plate under it. The niches nobody has are shut. With more
## men than niches the next one gets the oldest man's, whose name is cut in the
## steel beside the window instead.
##
## `show_all` fits it to the company's list. A helmet takes a moment to make: one
## a frame (`tick`), unless it has to be there at once.

const PLATE := Vector2(0.46, 0.108)
const PX := Vector2i(512, 120)           # a plate on the sheet
const DOWN := 16                         # plates under each other on it
const BRASS := Color("8d7a58")
const LAMP := 1.5
const HATS := MemorialRoom.LAYER + 1      # the helmets besides: the lamps beside them shine on nothing else
const STAND := 0.045                      # how high his helmet stands
const NEAR := 5                           # niches near you whose lamp is a real one
const SEES := 2.6                         # metres, and gone at that
const SHUT := Color("3a424c")
const BACKLIT := 0.55                     # how pale the helmet on the rifle is, beside the others

var men: Array = []                      # troopers, by niche
var elders: Array = []                   # and those by the window, the first to fall first
var _hats := []                          # the helmets, by niche
var _want := []                          # niches still waiting for theirs
var _doors: Array[MultiMeshInstance3D] = []
var _lamps: Array[MultiMeshInstance3D] = []
var _plates: Array[Node3D] = []
var _bright := PackedFloat32Array()
var _nth := {}                           # niche -> which of its bay's lamps is his
var _top: Node3D
var _steel: Node3D
var _real: Array[OmniLight3D] = []

static var _inner: ArrayMesh

## The inside of a niche, with the light of its lamp on it: how much comes from
## the tube up at the back falls off with the way to it, and his helmet keeps some
## off the sill. COLOR.a = how bright the lamp burns.
## (ALPHA puts it after AoPass, which would have a box this small all black.)
const GLOW := "
shader_type spatial;
render_mode cull_back, unshaded, depth_draw_always;
uniform vec4 room : source_color = vec4(1.0);
uniform vec3 steel : source_color = vec3(0.30, 0.285, 0.26);
uniform vec3 lamp : source_color = vec3(1.0, 0.80, 0.56);
varying vec3 at;
varying vec3 way;
void vertex() { at = VERTEX; way = NORMAL; }
void fragment() {
	vec3 tube = vec3(clamp(at.x, -0.14, 0.14), 0.455, -0.395);
	vec3 d = tube - at;
	float far = length(d);
	float k = max(dot(normalize(way), d / far), 0.0) / (0.05 + far * far * 7.0) + 0.10;
	float under = length(vec2(at.x, (at.z + 0.215) * 0.9));
	k *= mix(1.0, smoothstep(0.03, 0.24, under), step(at.y, 0.004) * 0.85);
	ALPHA = 1.0;
	ALBEDO = (steel * lamp * k * COLOR.a * 0.95 + vec3(0.012, 0.015, 0.022)) * room.rgb;
}
"


func _init() -> void:
	name = "Men"
	_bright.resize(MemorialRoom.places())
	_bright.fill(1.0)
	_hats.resize(MemorialRoom.places())
	for k in MemorialRoom.BAYS:
		_doors.append(_many(LampKit.plate(Vector2.ONE * (MemorialRoom.SIZE - 0.012), {"high": 0.016, "round": 0.05, "screw_in": 0.034, "paint": SHUT})))
		_lamps.append(_many(_lamp()))
		_plates.append(null)
	for i in NEAR:
		var l := OmniLight3D.new()
		l.light_color = MemorialRoom.WARM
		l.omni_range = 0.60
		l.omni_attenuation = 0.8
		l.light_cull_mask = 1 << (HATS - 1)
		l.visible = false
		add_child(l)
		_real.append(l)


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = true
	m.multimesh.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = 1 << (MemorialRoom.LAYER - 1)
	add_child(m)
	return m


## The lamp behind his helmet, up under the roof of the niche, and its light on
## the plate behind him.
static func _lamp() -> ArrayMesh:
	if _inner != null:
		return _inner
	var half := MemorialRoom.SIZE / 2.0
	var deep := MemorialRoom.DEEP - 0.005
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	var ring := LampKit._outline(Vector2.ONE * (half - 0.001), 0.05, 5)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var na := -LampKit._out(i, ring.size())
		var nb := -LampKit._out((i + 1) % ring.size(), ring.size())
		for e in [[a, 0.0, na], [a, -deep, na], [b, -deep, nb], [a, 0.0, na], [b, -deep, nb], [b, 0.0, nb]]:
			st.set_normal(Vector3(e[2].x, e[2].y, 0))
			st.add_vertex(Vector3(e[0].x, e[0].y + half, e[1]))
		for p: Vector2 in [Vector2.ZERO, b, a]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(p.x, p.y + half, -deep))
	st.index()
	_inner = st.commit()
	_inner.surface_set_material(0, _late(LampKit.know(CineKit.shader_mat(GLOW, {}))))
	var tube := LampKit.tube(Vector2(0.28, 0.018), MemorialRoom.WARM, LAMP, {"bars": 0.0, "throw": 0.0, "high": 0.026, "screws": false})
	for s in tube.get_surface_count():
		var t := SurfaceTool.new()
		t.append_from(tube, s, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, MemorialRoom.SIZE - 0.040, -deep + 0.010)))
		t.commit(_inner)
		var m := tube.surface_get_material(s)
		if m is ShaderMaterial and (m as ShaderMaterial).shader.code.contains("ALBEDO = light"):
			var was := m as ShaderMaterial
			m = CineKit.shader_mat(was.shader.code.replace("shadows_disabled;", "shadows_disabled, depth_draw_always;").replace("ALBEDO = light", "ALPHA = 1.0;\n\tALBEDO = light"), {})
			for u in was.shader.get_shader_uniform_list():
				if was.get_shader_parameter(u.name) != null:
					(m as ShaderMaterial).set_shader_parameter(u.name, was.get_shader_parameter(u.name))
			_late(LampKit.know(m))
		_inner.surface_set_material(s + 1, m)
	return _inner


static func _late(m: ShaderMaterial) -> ShaderMaterial:
	m.render_priority = -100
	return m


## How his plate reads: [his rank and name, his number and where he fell].
static func words(t: Dictionary) -> Array:
	var num := String(t.get("num", ""))
	var named := CloneNames.has_name(t)
	var where := String(t.get("fell", {}).get("p", ""))
	return [Ranks.called(t).to_upper(), ", ".join([num if named else "", where].filter(func(s: String) -> bool: return s != "")).to_upper()]


## Everybody, the first to fall first.
func show_all(all: Array, now := false) -> void:
	var n := MemorialRoom.places()
	var over := maxi(0, all.size() - n)
	var list := all
	if over > 0:
		list = []
		list.resize(n)
		for i in range(over, all.size()):
			list[i % n] = all[i]
	show_men(list, now)
	_cut_names(all.slice(0, over))


## By niche.
func show_men(list: Array, now := false) -> void:
	var was := men
	men = list.duplicate()
	var fresh := {}
	for n in maxi(was.size(), men.size()):
		var same: bool = n < was.size() and n < men.size() and is_same(was[n], men[n])
		if same:
			continue
		fresh[MemorialRoom.bay_of(n)] = true
		if _hats[n] != null:
			(_hats[n] as Node3D).queue_free()
			_hats[n] = null
		_want.erase(n)
		if n < men.size():
			_want.append(n)
	if was.is_empty() and men.is_empty():
		fresh = {0: true, 1: true, 2: true, 3: true, 4: true}
	for k in MemorialRoom.BAYS:
		if fresh.has(k) or _doors[k].multimesh.instance_count == 0:
			_bay(k)
	while now and not _want.is_empty():
		_next()
	if now:
		crown()


## Which niche is the nth man's (the first to fall: 0), -1 for a name by the window.
func niche_of(n: int) -> int:
	return -1 if n < elders.size() else n % MemorialRoom.places()


## How bright the lamp over a niche burns, 0 to 1.
func lamp(n: int, k: float) -> void:
	if n < 0 or n >= men.size() or is_equal_approx(_bright[n], k):
		return
	_bright[n] = k
	_lamps[MemorialRoom.bay_of(n)].multimesh.set_instance_color(_nth[n], Color(1, 1, 1, k))


## The man whose niche (or plate) that ray meets, in this node's space:
## [which niche, how far off], [] for none.
func under(o: Vector3, d: Vector3, reach: float) -> Array:
	var s := 1.0 if d.x > 0.0 else -1.0
	if absf(d.x) < 0.001:
		return []
	var t := (MemorialRoom.DOOR_X + s * MemorialRoom.HALF - o.x) / d.x
	if t < 0.0 or t > reach:
		return []
	var p := o + d * t
	for n in men.size():
		var at := MemorialRoom.niche(n).affine_inverse() * p
		if absf(at.z) < 0.01 and absf(at.x) < 0.30 and at.y > -0.15 and at.y < MemorialRoom.SIZE + 0.02:
			return [n, t]
	return []


## A helmet a frame. Is there more to come?
func tick() -> bool:
	if not _want.is_empty():
		_next()
	return not _want.is_empty()


## A plain trooper's, on the rifle before the window.
func crown() -> void:
	if _top == null:
		_top = helmet("clone_unassigned:" + Bodygroups.encode(Bodygroups.defaults_for({"rank": "private", "role": "", "reg": "unassigned"}, "trooper")))
		if _top != null:
			add_child(_top)
			RoomDressing._set_layer(_top, MemorialRoom.LAYER)
			_darker(_top, BACKLIT)
			_top.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.10), MemorialRoom.CROSS + Vector3(0, MemorialRoom.HAT_Y, 0))


## (The stars shine on the back of that one from close by.)
static func _darker(hat: Node3D, k: float) -> void:
	for g: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
		for i in g.mesh.get_surface_count():
			var m := g.get_active_material(i) as BaseMaterial3D
			if m != null:
				m = m.duplicate()
				m.albedo_color = Color(m.albedo_color.r * k, m.albedo_color.g * k, m.albedo_color.b * k, m.albedo_color.a)
				g.set_surface_override_material(i, m)


func _bay(k: int) -> void:
	var shut := []
	var lit := []
	for n in MemorialRoom.places():
		if MemorialRoom.bay_of(n) == k:
			(lit if n < men.size() else shut).append(n)
	var d := _doors[k].multimesh
	d.instance_count = shut.size()
	for i in shut.size():
		d.set_instance_transform(i, MemorialRoom.niche(shut[i]) * Transform3D(Basis.IDENTITY, Vector3(0, MemorialRoom.SIZE / 2.0, -0.030)))
		d.set_instance_color(i, Color.WHITE)
	var l := _lamps[k].multimesh
	l.instance_count = lit.size()
	for i in lit.size():
		_nth[lit[i]] = i
		l.set_instance_transform(i, MemorialRoom.niche(lit[i]))
		l.set_instance_color(i, Color(1, 1, 1, _bright[lit[i]]))
	_name_plates(k, lit)


func _name_plates(k: int, lit: Array) -> void:
	if _plates[k] != null:
		_plates[k].queue_free()
		_plates[k] = null
	if lit.is_empty():
		return
	var wide := ceili(lit.size() / float(DOWN))
	var sheet := Image.create_empty(PX.x * wide, PX.y * DOWN, false, Image.FORMAT_LA8)
	sheet.fill(Color(0, 0, 0, 1))
	var h := RangeKit.Heap.new([])
	var quads := []
	var full := Vector2(sheet.get_size())
	for i in lit.size():
		var n: int = lit[i]
		var at := Vector2(i / DOWN, i % DOWN) * Vector2(PX)
		var w := words(men[n])
		Engraving.line(sheet, w[0], at + Vector2(PX.x / 2.0, PX.y * 0.35), 36.0, PX.x - 64.0, 700, 0.05)
		Engraving.line(sheet, w[1], at + Vector2(PX.x / 2.0, PX.y * 0.73), 23.0, PX.x - 64.0, 600, 0.07)
		var x := MemorialRoom.niche(n) * Transform3D(Basis.IDENTITY, Vector3(0, -0.070, 0.0))
		MemorialRoom._panel(h, x, PLATE, BRASS, {"high": 0.009, "round": 0.012, "screw_in": 0.014})
		h.add(RangeKit.round_bar(0.085, 0.014, 24), MemorialRoom.niche(n) * Transform3D(Basis.IDENTITY, Vector3(0, 0.007, -0.215)), BrigKit.m(MemorialRoom.DARK))
		h.add(RangeKit.round_bar(0.050, 0.14, 20), MemorialRoom.niche(n) * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, -0.215)), BrigKit.m(MemorialRoom.DARK))
		quads.append([RangeKit.quad(Vector2(PLATE.x, PLATE.x * PX.y / PX.x), Rect2(at / full, Vector2(PX) / full)), x * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0100))])
	sheet.convert(Image.FORMAT_L8)
	sheet.generate_mipmaps()
	var paint := Engraving.paint(ImageTexture.create_from_image(sheet))
	for q in quads:
		h.add(q[0], q[1], paint, false)
	var root := Node3D.new()
	root.name = "Plates%d" % k
	add_child(root)
	h.done(root)
	RoomDressing._set_layer(root, MemorialRoom.LAYER)
	_plates[k] = root


const ROWS := 42                # names on one of the plates by the window

func _cut_names(list: Array) -> void:
	if list.size() == elders.size():
		return
	elders = list
	if _steel != null:
		_steel.queue_free()
		_steel = null
	if list.is_empty():
		return
	var plates := MemorialRoom.by_window()
	var many := mini(ceili(list.size() / float(ROWS)), plates.size())
	const WIDE := 480
	var tall := roundi(WIDE * MemorialRoom.SLAB.y / MemorialRoom.SLAB.x)
	var sheet := Image.create_empty(WIDE * many, tall, false, Image.FORMAT_LA8)
	sheet.fill(Color(0, 0, 0, 1))
	for i in mini(list.size(), ROWS * many):
		var t: Dictionary = list[i]
		var text := Ranks.called(t) + ("  " + String(t.num).trim_prefix("CT-") if CloneNames.has_name(t) and String(t.get("num", "")) != "" else "")
		Engraving.line(sheet, text.to_upper(), Vector2((i / ROWS + 0.5) * WIDE, lerpf(64.0, tall - 64.0, (i % ROWS) / float(ROWS - 1))), 22.0, WIDE - 60.0, 600, 0.06)
	sheet.convert(Image.FORMAT_L8)
	sheet.generate_mipmaps()
	var paint := Engraving.bright(ImageTexture.create_from_image(sheet))
	var h := RangeKit.Heap.new([])
	for k in many:
		h.add(RangeKit.quad(MemorialRoom.SLAB, Rect2(k / float(many), 0, 1.0 / many, 1)), (plates[k] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0315)), paint, false)
	_steel = Node3D.new()
	_steel.name = "Names"
	add_child(_steel)
	h.done(_steel)
	RoomDressing._set_layer(_steel, MemorialRoom.LAYER)


## The helmet of a man who looks like that. null: it doesn't come off.
static func helmet(look: String) -> Node3D:
	return TrooperRig.off_him(1.8, look, "helmet")


func _next() -> void:
	var n: int = _want.pop_front()
	var hat := helmet(TrooperRig.look_for(men[n]))
	if hat == null:
		return
	add_child(hat)
	for g: GeometryInstance3D in hat.find_children("*", "GeometryInstance3D", true, false):
		g.layers = 1 << (MemorialRoom.LAYER - 1) | 1 << (HATS - 1)
	hat.transform = MemorialRoom.niche(n) * Transform3D(Basis.IDENTITY, Vector3(0, STAND, -0.215))
	_hats[n] = hat


## The lamps of the niches nearest to your eye (in this node's space) shine on the
## helmets in them: on all of them at once it would be more than the renderer has.
## (Brighter with soft shadows on: those take some of it away again.)
func shine(eye: Vector3) -> void:
	var near := []
	for n in men.size():
		var d := (MemorialRoom.niche(n).origin + Vector3(0, 0.25, 0)).distance_to(eye)
		if d < SEES:
			near.append([d, n])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var edge: float = near[NEAR][0] if near.size() > NEAR else SEES
	for i in NEAR:
		var l := _real[i]
		l.visible = i < near.size()
		if l.visible:
			l.position = MemorialRoom.niche(near[i][1]) * Vector3(0, 0.42, -0.36)
			l.light_energy = (1.3 if Picture.level() == 2 else 0.9) * clampf((edge - float(near[i][0])) / 0.35, 0.0, 1.0) * _bright[near[i][1]]
