extends LiveLand
## The canyon on Anaxes where the Mixoo-1 lies hidden (139 metres of her, on
## her legs, her ramp down), towards evening. People meet at the foot of the
## ramp: a crate with a holoprojector on it, nets, stores, a lamp.
##
## [place canyon]
## [place canyon runner]   the supply shuttle is on her way in ([do shuttle in])
## Cues: map on|off        the droids' outpost over the projector
##       shuttle in        she comes over the ridge and lands       [wait_cue shuttle]
##                         (a number: so many seconds into it; "down": she's there)
##       shuttle out       she lifts and goes the way she came      [wait_cue shuttle_gone]
##       load ID cells|rations|med    what he has in his arms ([carry ID box] first)
##       drop ID           he puts it on the pile ([carry ID off] with it)
##       tins              the last crate, open: paint

const KEY := "outpost"
const BOW := Vector2(0.8, 0.6)             # the way the ship points, and the canyon runs
const OUT := Vector2(-0.6, 0.8)            # from her side to where the people are
const SHIP := Vector2(-22.0, -40.5)
const SHIP_Y := 18.5
const FOOT := Vector2(1.0, -4.5)           # her ramp
const RAMP := 10.0
const RISE := 5.35
const WIDE := 3.6
const TABLE := Vector2(-2.6, 0.2)
const BOAT := Vector2(-25.0, 14.0)         # where the shuttle lands
const BOAT_WAY := Vector2(0.885, -0.466)   # her nose, landed
const BOAT_K := 6.5                        # her size: 26 m, wings that fold up
const UNDER := 2.15                        # how far her belly is off the ground then
const OVER := Vector3(-66.0, 94.0, 48.0)   # where she comes over the ridge, from BOAT
const GANG_AT := 3.4                       # her ramp: from here on out from her middle,
const GANG := 4.6                          # and this far
const HOLD := 5.6                          # how far in behind it her hold goes
const SILL := 0.055                        # her deck in there is that much over the top of the ramp
const LIFTS := 2.1                         # seconds from [do shuttle out] till she's off the ground: her ramp comes up first
const PILE := Vector2(-9.7, 3.3)           # where they put what she brought

var _cn := FastNoiseLite.new()
var _cb := FastNoiseLite.new()
var _ship: Node3D
var _lamps: Array = []
var _map: Node3D
var _map_k := 0.0
var _map_on := false
var _map_light: OmniLight3D
var _boat: Node3D
var _boat_dust: ShaderMaterial
var _boat_y := 0.0
var _boat_t := -1.0                        # seconds into what she's doing
var _boat_does := ""                       # "in", "out", "down" or ""
var _boat_was := Vector3.ZERO
var _wings: Array = []
var _legs: Node3D
var _lids: Array[Node3D] = []           # the doors her legs are behind when she flies
var _well: Node3D                          # the way into her, and her hold
var _hull: Array = []                      # [a piece of her hull, it whole, it with a way in]
var _gang: Node3D                          # her ramp
var _gang_k := 0.0
var _gang_to := 0.0
var _burn: Array = []                      # her engines
var _wash: Array = []                      # the dust she throws up
var _hold_light: OmniLight3D
var _tins: Node3D
var acts := ShipActs.new(self)             # what people do with their hands


## The canyon runs on past her both ways, and bends: a wall 64 metres off
## behind her, the other 88 off on our side of her. Three steps up.
func land(x: float, z: float) -> float:
	var r := Vector2(x, z) - SHIP
	var u := r.dot(BOW)
	var w := r.dot(OUT) - 46.0 * (sin(u * 0.0105 + 0.5) - sin(0.5))
	var near := 1.0 - smoothstep(12.0, 42.0, Vector2(x, z).length())
	var h := _cn.get_noise_2d(x * 0.6, z * 0.6) * lerpf(1.1, 0.25, near)
	var half := (88.0 if w > 0.0 else 64.0) * lerpf(1.0, 0.42, smoothstep(130.0, 250.0, absf(u)))
	var d := absf(w) - half - _cb.get_noise_2d(x * 0.5, z * 0.5) * 24.0 - _cn.get_noise_2d(z * 1.3, x * 1.3) * 6.0
	if d < -26.0:
		return h
	var top := 66.0 + 30.0 * _cb.get_noise_2d(u * 0.7 + 300.0 * signf(w), w * 0.2)
	var k := smoothstep(-26.0, 0.0, d) * 0.06 + smoothstep(0.0, 8.0, d) * 0.40 + smoothstep(14.0, 20.0, d) * 0.27 + smoothstep(29.0, 36.0, d) * 0.27
	return h * (1.0 + 2.0 * k) + k * top + k * _cn.get_noise_2d(x * 2.0, z * 2.0) * 5.0


func lie(x: float, z: float) -> float:
	var h := land(x, z)
	var s := (Vector2(x, z) - FOOT).dot(-OUT)
	if s > -0.05 and s < RAMP + 0.6 and absf((Vector2(x, z) - FOOT).dot(BOW)) < WIDE * 0.5:
		h = maxf(h, _foot_y + RISE * minf(s / RAMP, 1.0))
	# (and the shuttle's, while it's down)
	if _boat_does == "down" or _boat_does == "out" and _boat_t < LIFTS:
		var q := Vector2(x, z) - BOAT
		var a := q.dot(BOAT_WAY)
		if absf(q.dot(BOAT_WAY.orthogonal())) < 1.3 and a > GANG_AT - HOLD and a < GANG_AT + GANG:
			h = maxf(h, _boat_y - 0.45 * BOAT_K - (UNDER + 0.05) * clampf((a - GANG_AT) / GANG, 0.0, 1.0) + SILL * smoothstep(GANG_AT + 0.25, GANG_AT, a))
	return h

var _foot_y := 0.0


func build(args: Array) -> void:
	_cn.seed = 5
	_cn.frequency = 0.035
	_cn.fractal_octaves = 4
	_cb.seed = 21
	_cb.frequency = 0.012
	_cb.fractal_octaves = 3
	_foot_y = land(FOOT.x, FOOT.y)
	wind = Vector3(0.7, 0.0, 0.35)
	sky("geonosis", "dusk", {"sky": "evening", "tint": "ffe6cc", "sat": 0.9, "pitch": -23.0, "yaw": 42.0, "sun_e": 1.75, "ambient": 0.72, "haze": "dcab88", "fog": [60.0, 560.0, 0.5]}, 85.0)
	rim = 0.3
	rim_col = Color("ffd2a4")
	sound = "wind_light"
	sound_db = -11.0
	_land_mesh()
	_mixoo()
	_camp()
	_strewn()
	_projector()
	if "runner" in args:
		_runner()
	_marks()
	_cameras()
	walls = [[Vector2(-1, 0), 34.0], [Vector2(1, 0), 14.0], [Vector2(0, -1), 14.0], [Vector2(0, 1), 16.0]]


## The supply shuttle: she stands nowhere until [do shuttle in].
func _runner() -> void:
	_boat = CineKit.ship("shuttle", BOAT_K * 4.0, true, true)
	add_child(_boat)
	_boat_y = land(BOAT.x, BOAT.y) + UNDER + 0.45 * BOAT_K
	_boat.transform = _boat_pose(1.0)
	_boat_dust = dusty(_boat, 3.2, 0.8)
	_burn = _boat.find_children("engine*", "Node3D", false, false)
	for l in _boat.find_children("lamps", "", true, false):
		_lamps.append(l)
	# Her wings fold up about where they meet the hull.
	for side in ["Left", "Right"]:
		var hinge := Node3D.new()
		_boat.add_child(hinge)
		hinge.position = Vector3(-0.73 if side == "Left" else 0.73, -0.07, 0.4) * BOAT_K
		for m in _boat.find_children(side + "Wing*", "MeshInstance3D", true, false):
			m.reparent(hinge)
		_wings.append(hinge)
	# (the white lamps in her cockpit shone through a gap over the glass: a hole in her)
	for m: MeshInstance3D in _boat.find_children("Interior*", "MeshInstance3D", true, false):
		m.visible = false
	var steel := worn(Color("8d9296"), 1.4, 0.8, 0.5, 0.4, 0.0)
	var dark := worn(Color("34383c"), 1.4, 0.8, 0.55, 0.35, 0.0)
	var paint := worn(Color("7d7a76"), 1.8, 0.9, 0.6, 0.2, 0.0)       # (her own grey)
	var belly := -0.45 * BOAT_K
	# The way into her. Her hull has none, so there's one with and one without,
	# and she wears the whole one in the air. (Uncut, the men who fetch things
	# out of her would go through her hull.)
	for m: MeshInstance3D in _boat.find_children("*", "MeshInstance3D", true, false):
		_hull.append([m, m.mesh])
	cut(_boat, _boat.transform * Transform3D(Basis.IDENTITY, Vector3(0, belly + 0.98, -GANG_AT - GANG * 0.5 + 0.75)), Vector3(2.7, 2.6, GANG + 1.5))
	_hull = _hull.filter(func(e: Array) -> bool: return (e[0] as MeshInstance3D).mesh != e[1])
	for e in _hull:
		e.append((e[0] as MeshInstance3D).mesh)
		(e[0] as MeshInstance3D).mesh = e[1]
	_legs = Node3D.new()
	_legs.position.y = belly + 0.1
	_boat.add_child(_legs)
	for e in [[-1.95, -7.4, 0.62], [1.95, -7.4, 0.62], [-3.4, 4.4, 0.0], [3.4, 4.4, 0.0]]:
		_leg(Vector3(e[0], e[2], e[1]), steel, dark, paint)
	_boat_face(steel, dark, paint)
	# Over the ramp a way up between two walls, and behind it her hold.
	_well = Node3D.new()
	_well.position = Vector3(0, belly, -GANG_AT)
	_boat.add_child(_well)
	var gate := Node3D.new()
	gate.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(0.86, 0.9, 0.82)), Vector3(0, SILL, 0.5))
	_well.add_child(gate)
	hatch_room(gate)
	var up := GANG + 0.35
	lump([[Vector3(2.8, 0.14, 1.65), Vector3(0, SILL - 0.078, 0.8)]], steel, _well)
	for e in [["rations", 1.02, 2.4, 0.0], ["cells", 1.02, 2.95, 0.0], ["med", 1.02, 2.65, 0.27], ["cells", -1.02, 3.4, 0.0], ["cells", -1.02, 3.92, 0.0], ["rations", -1.02, 3.6, 0.27]]:
		var tin := _tin(e[0])
		_well.add_child(tin)
		tin.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.1 * sin(float(e[2]) * 9.0)), Vector3(e[1], SILL + float(e[3]), e[2]))
	for s in [-1.0, 1.0]:              # (her belly is half a metre higher out there)
		lump([[Vector3(0.14, 2.5, 1.2), Vector3(s * 1.42, 1.08, -0.25)], [Vector3(0.14, 1.82, up - 1.2), Vector3(s * 1.42, 1.43, -0.85 - (up - 1.2) * 0.5)]], dark, _well)
	lump([[Vector3(3.0, 0.14, up + 0.5), Vector3(0, 2.34, -up * 0.5 + 0.5)], [Vector3(2.7, 1.75, 0.12), Vector3(0, 1.55, -GANG - 0.02)]], dark, _well)
	for s in [-1.0, 1.0]:
		lump([[Vector3(0.10, 0.12, up - 0.3), Vector3(s * 1.33, 1.05, -up * 0.5 + 0.2)], [Vector3(0.22, 2.4, 0.22), Vector3(s * 1.30, 1.1, 0.42)]], steel, _well)
		shiny(Vector3(0.03, 0.05, up - 0.9), Vector3(s * 1.34, 2.1, -up * 0.5 + 0.2), Vector3(-s, 0, 0), Color("ffe0b4"), 1.7, _well)
	_gang = Node3D.new()
	_gang.position = Vector3(0, belly, -GANG_AT)
	_boat.add_child(_gang)
	var long := Vector2(GANG, UNDER + 0.05).length()
	box(Vector3(2.6, 0.14, long), Vector3(0, -0.07, -long * 0.5), steel, _gang)
	for i in 8:
		box(Vector3(2.2, 0.03, 0.08), Vector3(0, -0.004, -long * (i + 0.6) / 8.4), dark, _gang)
	for s in [-1.0, 1.0]:
		box(Vector3(0.1, 0.2, long), Vector3(s * 1.27, 0.0, -long * 0.5), dark, _gang)
		for i in 4:
			shiny(Vector3(0.03, 0.03, 0.4), Vector3(s * 1.205, 0.05, -long * (i + 0.6) / 4.4), Vector3(-s, 0, 0), Color("ffe0b4"), 1.7, _gang)
	_hold_light = ShipKit.lamp(_boat, Vector3(0, belly - 0.5, -GANG_AT - 0.4), Color("ffd9a4"), 0.0, 6.0, false)
	_hold_light.distance_fade_enabled = false
	# What she blows about.
	for i in 2:
		var w := smoke(Vector3(BOAT.x, _boat_y - 4.6, BOAT.y), [6.5, 4.0][i], Color([0.80, 0.86][i], [0.58, 0.66][i], [0.42, 0.50][i], [0.62, 0.5][i]), [54, 40][i], Vector3(8.0, 0.0, 0.0), Vector3(3.0, 0.2, 3.0), [3.8, 2.4][i])
		w.spread = 180.0
		w.flatness = 0.92
		w.damping_min = 1.2
		w.damping_max = 2.4
		w.preprocess = 0.0
		w.emitting = false
		_wash.append(w)
	_boat.visible = false
	# The sunlit sand throws light up at her, and at nothing else: her belly was
	# a dull purple, the sky's own colour.
	var up_light := DirectionalLight3D.new()
	up_light.top_level = true
	up_light.rotation_degrees = Vector3(68.0, 60.0, 0.0)
	up_light.light_color = Color(1.0, 0.80, 0.56)
	up_light.light_energy = 0.5
	up_light.light_specular = 0.0
	up_light.light_cull_mask = 1 << 17
	_boat.add_child(up_light)
	for m in _boat.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).layers |= 1 << 17
	# (small things in her throw no shadow of their own)
	for n in [_legs, _well, _gang]:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (she's in the way of whoever walks there, down or not)
	var way := func(a: float, b: float) -> Vector2: return BOAT + BOAT_WAY * a + BOAT_WAY.orthogonal() * b
	for s in [-1.0, 1.0]:
		wall_between(way.call(GANG_AT - HOLD, s * 1.45), way.call(GANG_AT + GANG, s * 1.45), 0.2)
	wall_between(way.call(GANG_AT - HOLD, -1.5), way.call(GANG_AT - HOLD, 1.5), 0.2)
	for e in [[7.4, 1.95], [7.4, -1.95], [-4.4, 3.4], [-4.4, -3.4]]:
		var p: Vector2 = way.call(e[0], e[1])
		post(Vector3(p.x, 0, p.y), 0.55)
	_stores()


## One of her legs, from `top` under her down to the sand there: the housing it
## comes out of with its two doors, a sleeve in a sleeve, the bright rod that
## slides in them, the links that keep it from turning, a strut and a broad
## foot. (All but the housing goes up into that when she flies.)
func _leg(top: Vector3, steel: Material, dark: Material, paint: Material) -> void:
	var stands := _boat_pose(1.0) * _legs.transform
	var at := stands * top
	var g := Node3D.new()
	g.position = top
	_legs.add_child(g)
	var foot := Vector3(0, land(at.x, at.z) - stands.origin.y - 0.03 - top.y, 0)
	var ankle := foot + Vector3(0, 0.36, 0)
	var ends := foot + Vector3(0, 0.95, 0)
	var half := foot + Vector3(0, 1.45, 0)
	# (the housing: in her hull above, tapered, its mouth dark)
	var hold := MeshInstance3D.new()
	hold.mesh = _tub(Vector2(0.62, 1.12), Vector2(0.46, 0.92), -0.36, 0.75)
	hold.material_override = paint
	hold.position = _legs.position + top
	_boat.add_child(hold)
	box(Vector3(0.70, 0.02, 1.56), _legs.position + top + Vector3(0, -0.361, 0), dark, _boat)
	_lids.append(box(Vector3(0.74, 0.02, 1.60), _legs.position + top + Vector3(0, -0.372, 0), paint, _boat))
	if top.z < 0.0:       # (and a long fairing behind it, where her nose steps down to her belly)
		var tail := MeshInstance3D.new()
		tail.mesh = _tub(Vector2(0.58, 1.45), Vector2(0.45, 1.36), -0.28, 0.75)
		tail.material_override = paint
		tail.position = _legs.position + top + Vector3(0, 0, 2.2)
		_boat.add_child(tail)
	for s in [-1.0, 1.0]:
		box(Vector3(0.05, 0.62, 1.50), Vector3(s * 0.52, -0.62, 0), paint, g, Vector3(0, 0, s * 17.0))
		box(Vector3(0.03, 0.50, 1.34), Vector3(s * 0.485, -0.62, 0), dark, g, Vector3(0, 0, s * 17.0))
		rod(Vector3(s * 0.14, -0.30, 0.45), Vector3(s * 0.52, -0.66, 0.45), 0.03, _bright(), g)
	lathe([[0.0, 0.0], [0.60, 0.0], [0.66, 0.05], [0.66, 0.12], [0.58, 0.17], [0.30, 0.22], [0.22, 0.30], [0.17, 0.42], [0.0, 0.42]], steel, foot, 0, 360, 28, g)
	for i in 6:           # (ribs on the foot)
		var a := TAU * i / 6.0
		box(Vector3(0.05, 0.12, 0.38), foot + Vector3(sin(a) * 0.38, 0.21, cos(a) * 0.38), dark, g, Vector3(18.0, rad_to_deg(a), 0.0))
	rod(ankle, half, 0.105, _bright(), g)
	rod(ends, half, 0.17, steel, g)
	rod(half, Vector3(0, 0.1, 0), 0.24, paint, g)
	for e in [[ends, 0.17, 0.24], [half, 0.17, 0.31], [half + Vector3(0, 0.5, 0), 0.24, 0.285]]:
		lathe([[e[1], 0.0], [e[2], 0.02], [e[2], 0.11], [e[1], 0.13]], dark, e[0], 0, 360, 20, g)
	# (the links: a knee behind the rod)
	var knee := ankle.lerp(half, 0.45) + Vector3(0, 0.02, 0.46)
	for s in [-0.09, 0.09]:
		rod(half + Vector3(s, 0.06, 0.2), knee + Vector3(s, 0, 0), 0.04, dark, g)
		rod(knee + Vector3(s, 0, 0), ankle + Vector3(s, 0.02, 0.14), 0.04, dark, g)
	rod(knee - Vector3(0.14, 0, 0), knee + Vector3(0.14, 0, 0), 0.05, steel, g)
	rod(half + Vector3(0, 0.12, 0.2), Vector3(0, -0.2, 0.72), 0.085, steel, g)
	rod(half + Vector3(0, 0.12, 0.2).lerp(Vector3(0, -0.2, 0.72) - half, 0.5), Vector3(0, -0.2, 0.72), 0.055, _bright(), g)
	rod(ends + Vector3(0.21, 0.1, 0), Vector3(0.21, 0.0, 0), 0.025, dark, g)


## A tapered tub, its corners cut off: `a` (half its width and length) at `up`,
## `b` at `down`, open above.
static func _tub(a: Vector2, b: Vector2, down: float, up: float) -> ArrayMesh:
	var ring := func(h: Vector2, y: float) -> Array:
		var c := 0.2
		return [Vector2(h.x - c, h.y), Vector2(h.x, h.y - c), Vector2(h.x, c - h.y), Vector2(h.x - c, -h.y), Vector2(c - h.x, -h.y), Vector2(-h.x, c - h.y), Vector2(-h.x, h.y - c), Vector2(c - h.x, h.y)].map(func(p: Vector2) -> Vector3: return Vector3(p.x, y, p.y))
	var hi: Array = ring.call(a, up)
	var lo: Array = ring.call(b, down)
	var tris := []
	for i in 8:
		var k := (i + 1) % 8
		tris.append_array([hi[i], hi[k], lo[i], lo[i], hi[k], lo[k]])
		if i > 0 and i < 7:
			tris.append_array([lo[0], lo[i], lo[k]])
	return _flat(tris)


## Corners by threes, each three with a light of its own.
static func _flat(tris: Array, uvs := []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in tris.size():
		if not uvs.is_empty():
			st.set_uv(uvs[i])
		st.add_vertex(tris[i])
	st.generate_normals()
	return st.commit()


static func _bright() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.76, 0.78)
	m.metallic = 0.7
	m.roughness = 0.24
	return m


## The glass of her nose: nearly black, a slant of sky across it, and low in it a
## few small lights of the desk behind.
const VISOR := "
shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	vec2 p = UV;                          // (metres across her and up)
	vec3 c = mix(vec3(0.006, 0.008, 0.012), vec3(0.030, 0.045, 0.062), smoothstep(0.1, 0.46, p.y));
	float s = p.x * 0.8 - p.y * 0.9;
	c += vec3(0.20, 0.27, 0.34) * (smoothstep(-0.22, -0.20, s) * smoothstep(0.03, 0.0, s) * 0.55 + smoothstep(0.06, 0.07, s) * smoothstep(0.12, 0.11, s) * 0.45) * smoothstep(-0.05, 0.5, p.y);
	vec2 q = vec2(p.x / 0.075, (p.y - 0.045) / 0.05);
	float on = step(abs(q.y - 0.5), 0.5) * step(0.62, fract(sin(floor(q.x) * 91.7) * 437.5));
	c += mix(vec3(1.0, 0.55, 0.22), vec3(0.35, 0.8, 1.0), step(0.6, fract(floor(q.x) * 0.37))) * on * smoothstep(0.30, 0.12, length((fract(q) - 0.5) * vec2(1.0, 0.7))) * 0.6;
	ALBEDO = c;
}
"

## Her nose: a visor that leans back over the two square holes her model has
## there, and each side of it, where there was a bare disc, three landing lamps
## deep in a dark ring with a hood over it.
func _boat_face(steel: Material, dark: Material, paint: Material) -> void:
	var beam := GradientTexture2D.new()        # (a lamp from in front: the hot bulb, the dish round it, its lip)
	beam.fill = GradientTexture2D.FILL_RADIAL
	beam.fill_from = Vector2(0.5, 0.5)
	beam.fill_to = Vector2(1.0, 0.5)
	beam.gradient = Gradient.new()
	beam.gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.46, 0.72, 0.84, 0.95, 1.0])
	beam.gradient.colors = PackedColorArray([Color(1, 1, 1), Color(1, 0.95, 0.84), Color(0.60, 0.44, 0.26), Color(0.16, 0.13, 0.11), Color(0.42, 0.40, 0.38), Color(0.12, 0.11, 0.11), Color(0.12, 0.11, 0.11, 0.0)])
	var lens := StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	lens.albedo_texture = beam
	lens.albedo_color = Color(1.5, 1.45, 1.35)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.02, 0.021, 0.024)
	black.roughness = 0.5
	for s in [-1.0, 1.0]:
		var face := Node3D.new()                 # (its +Y is ahead of her)
		face.position = Vector3(s * 1.2365, -0.434, -12.98)
		face.rotation_degrees.x = -90.0
		_boat.add_child(face)
		lathe([[0.235, 0.0], [0.235, 0.07], [0.215, 0.10], [0.192, 0.10], [0.184, 0.0]], steel, Vector3.ZERO, 0, 360, 28, face)
		lathe([[0.19, 0.045], [0.0, 0.045]], black, Vector3.ZERO, 0, 360, 20, face)
		lathe([[0.247, 0.06], [0.247, 0.21], [0.222, 0.21], [0.222, 0.06]], paint, Vector3.ZERO, -88, 88, 20, face)
		for i in 3:
			var glass := MeshInstance3D.new()
			glass.mesh = QuadMesh.new()
			glass.mesh.size = Vector2(0.155, 0.155)
			glass.material_override = lens
			glass.position = Vector3(s * 1.2365, -0.434, -13.034) + Vector3(sin(TAU * i / 3.0), cos(TAU * i / 3.0), 0.0) * 0.095
			glass.rotation.y = PI
			_boat.add_child(glass)
		var halo := CineKit.glow(0.9, Color(1.0, 0.86, 0.66), 0.22, 0.0)
		halo.position = Vector3(s * 1.2365, -0.434, -13.12)
		_boat.add_child(halo)
	# ---- the visor: its top edge on her face, its foot out ahead of that
	var top := func(x: float) -> Vector3: return Vector3(x, -0.165, -13.0)
	var low := func(x: float) -> Vector3: return Vector3(x * 0.80, -0.665, -13.24)
	var sill := func(x: float) -> Vector3: return Vector3(x * 0.74, -0.80, -12.98)
	var w := 0.985
	var glass_ := MeshInstance3D.new()
	glass_.mesh = _flat([top.call(-w), low.call(-w), top.call(w), top.call(w), low.call(-w), low.call(w)], [Vector2(-w, 0.5), Vector2(-w * 0.8, 0), Vector2(w, 0.5), Vector2(w, 0.5), Vector2(-w * 0.8, 0), Vector2(w * 0.8, 0)])
	glass_.material_override = CineKit.shader_mat(VISOR, {})
	_boat.add_child(glass_)
	var cheeks := MeshInstance3D.new()
	var tris := [low.call(-w), sill.call(-w), low.call(w), low.call(w), sill.call(-w), sill.call(w)]
	tris.append_array([top.call(w), low.call(w), Vector3(w * 0.8, -0.665, -12.98), low.call(w), sill.call(w), Vector3(w * 0.8, -0.665, -12.98)])
	tris.append_array([top.call(-w), Vector3(-w * 0.8, -0.665, -12.98), low.call(-w), low.call(-w), Vector3(-w * 0.8, -0.665, -12.98), sill.call(-w)])
	cheeks.mesh = _flat(tris)
	cheeks.material_override = paint
	_boat.add_child(cheeks)
	# (its frame, and the four posts, leaning out from the middle)
	rod(top.call(-w - 0.02), top.call(w + 0.02), 0.034, paint, _boat)
	rod(low.call(-w - 0.02), low.call(w + 0.02), 0.030, paint, _boat)
	for x in [-w, -0.36, 0.36, w]:
		rod(top.call(x), low.call(x), 0.028 if absf(x) > 0.5 else 0.021, paint, _boat)


## Where she is: k = 0 over the ridge, 1 on the ground.
func _boat_pose(k: float) -> Transform3D:
	var stand_ := Vector3(BOAT.x, _boat_y, BOAT.y)
	var hover := stand_ + Vector3(0, 9.0, 0)
	var u := clampf(k / 0.74, 0.0, 1.0)
	var a := stand_ + OVER
	var b := stand_ + OVER * Vector3(0.62, 0.72, 0.62)
	var c := hover - Vector3(BOAT_WAY.x, -0.4, BOAT_WAY.y) * 24.0
	var at := a.bezier_interpolate(b, c, hover, u)
	var way := a.bezier_derivative(b, c, hover, clampf(u, 0.0, 0.96))
	var down := smoothstep(0.0, 1.0, clampf((k - 0.72) / 0.28, 0.0, 1.0))
	at.y -= 9.0 * down
	var turn := smoothstep(0.5, 0.95, u)
	var yaw := lerp_angle(atan2(-way.x, -way.z), atan2(-BOAT_WAY.x, -BOAT_WAY.y), turn)
	var tip := lerpf(-0.16, 0.0, smoothstep(0.0, 0.35, u)) + 0.15 * smoothstep(0.45, 0.8, u) * (1.0 - smoothstep(0.86, 1.0, k))
	var lean := 0.16 * sin(PI * clampf((u - 0.3) / 0.7, 0.0, 1.0))
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tip) * Basis(Vector3.BACK, lean), at)


const IN := 8.6
const AWAY := 8.0

func _boat_frame(delta: float) -> void:
	if _boat == null or _boat_does == "":
		return
	var k := 1.0
	if _boat_does != "down":
		_boat_t += delta
	match _boat_does:
		"in":
			# (she comes fast and brakes)
			k = 1.0 - pow(1.0 - clampf(_boat_t / IN, 0.0, 1.0), 1.7)
			if _boat_t >= IN:
				_boat_does = "down"
				_gang_to = 1.0
				_ramp_marks()
				Sfx.play_at("ramp_move", _gang, -6.0)
				done.emit("shuttle")
		"out":
			var u := clampf((_boat_t - LIFTS) / AWAY, 0.0, 1.0)
			k = 1.0 - pow(u, 1.9)
			if u >= 1.0:
				_boat_does = ""
				_boat.visible = false
				done.emit("shuttle_gone")
	var high := 9.0 * (1.0 - smoothstep(0.0, 1.0, clampf((k - 0.72) / 0.28, 0.0, 1.0))) + (60.0 if k < 0.7 else 0.0)
	_boat.transform = _boat_pose(k)
	if _boat_does != "down":
		_boat.position += Vector3(sin(t * 1.9), sin(t * 2.7), cos(t * 1.6)) * 0.12 * minf(high, 1.0)
	_boat_dust.set_shader_parameter("inv", Projection(_boat.global_transform.affine_inverse()))
	var fold := smoothstep(0.70, 0.93, k)
	_wings[0].rotation.z = -2.2 * fold
	_wings[1].rotation.z = 2.2 * fold
	for g: Node3D in _legs.get_children():       # (up, and then what is left of it into its housing)
		var slim := lerpf(0.4, 1.0, smoothstep(0.71, 0.76, k))
		g.scale = Vector3(slim, maxf(smoothstep(0.71, 0.86, k), 0.02), slim)
	for l: Node3D in _lids:
		l.visible = k < 0.72
	var heat := 0.35 if _boat_does == "down" else 1.0
	for e: Node3D in _burn:
		e.scale.z = move_toward(e.scale.z, heat, delta * 0.6)
	for w: CPUParticles3D in _wash:
		w.emitting = _boat_does != "down" and high < 8.5
	_gang_k = move_toward(_gang_k, _gang_to, delta / 1.5)
	# (shut it lies along her belly, which rises towards her nose)
	_gang.rotation.x = lerpf(0.15, -atan2(UNDER + 0.05, GANG), smoothstep(0.0, 1.0, _gang_k))
	if _well.visible != (_gang_k > 0.005):
		_well.visible = not _well.visible
		_gang.visible = _well.visible
		for e in _hull:
			(e[0] as MeshInstance3D).mesh = e[2 if _well.visible else 1]
	_hold_light.light_energy = 2.2 * _gang_k


# ---------------------------------------------------------------- what she brought

func _tin(kind: String) -> Node3D:
	var n := Node3D.new()
	var shell: Color = {"cells": Color("5c6a58"), "rations": Color("a08a62"), "med": Color("c9ccc8")}.get(kind, Color("5c6a58"))
	var side := worn(shell, 0.5, 0.8, 0.7, 0.1, 0.0)
	var rim := worn(Color("34383b"), 0.4, 0.8, 0.5, 0.4, 0.0)
	var s := Vector3(0.4, 0.27, 0.3)
	LiveThings._box(n, Vector3(s.x - 0.02, s.y - 0.02, s.z - 0.02), Vector3(0, s.y * 0.5, 0), side)
	for y in [0.015, s.y * 0.68, s.y - 0.012]:
		LiveThings._box(n, Vector3(s.x + 0.004, 0.022, s.z + 0.004), Vector3(0, y, 0), rim)
	for i in 4:
		LiveThings._box(n, Vector3(0.035, s.y, 0.035), Vector3((0.5 - i % 2) * (s.x - 0.028), s.y * 0.5, (0.5 - int(i / 2.0)) * (s.z - 0.028)), rim)
	match kind:
		"med":
			var blue := Models.mat(Color("4f9fd8"), 0.0, 0.7)
			for f in [-1.0, 1.0]:
				LiveThings._box(n, Vector3(0.11, 0.036, 0.004), Vector3(0, 0.1, f * (s.z * 0.5 - 0.008)), blue)
				LiveThings._box(n, Vector3(0.036, 0.11, 0.004), Vector3(0, 0.1, f * (s.z * 0.5 - 0.008)), blue)
		"cells":
			for f in [-1.0, 1.0]:
				LampKit.on(n, Vector3(0.21, 0.012, 0.004), Vector3(0, 0.215, f * (s.z * 0.5 + 0.002)), Color("7fd6ff"), 1.2, {"out": Vector3(0, 0, f), "each": 0.07, "throw": 0.04})
	return n


## The big crates that are off already, and the one with the paint in it.
func _stores() -> void:
	var d := Color("ecd2b8")
	thing("half_supply_cases", PILE.x - 0.9, PILE.y + 0.7, 62.0, 0.9, 1.0, d)
	thing("camp/FuelCans", PILE.x - 2.3, PILE.y + 2.6, 20.0, 1.0, 0.6, d)
	_tins = Node3D.new()
	_tins.position = on(PILE.x + 0.5, PILE.y - 1.15)
	_tins.rotation_degrees.y = 24.0
	add_child(_tins)
	solid(_tins.position, Vector3(1.0, 1, 0.7), 24.0)
	var side := worn(Color("66705f"), 0.9, 0.8, 0.7, 0.1, 0.1)
	var rim := worn(Color("34383b"), 0.7, 0.8, 0.5, 0.4, 0.0)
	var s := Vector3(0.96, 0.5, 0.62)
	box(Vector3(s.x, 0.04, s.z), Vector3(0, 0.03, 0), rim, _tins)
	for k in [-1.0, 1.0]:
		box(Vector3(s.x, s.y, 0.03), Vector3(0, s.y * 0.5, k * (s.z * 0.5 - 0.015)), side, _tins)
		box(Vector3(0.03, s.y, s.z), Vector3(k * (s.x * 0.5 - 0.015), s.y * 0.5, 0), side, _tins)
		box(Vector3(s.x + 0.03, 0.04, 0.05), Vector3(0, s.y, k * (s.z * 0.5 - 0.012)), rim, _tins)
		box(Vector3(0.05, 0.04, s.z + 0.03), Vector3(k * (s.x * 0.5 - 0.012), s.y, 0), rim, _tins)
		for j in [-1.0, 1.0]:
			box(Vector3(0.05, s.y, 0.05), Vector3(k * (s.x * 0.5 - 0.02), s.y * 0.5, j * (s.z * 0.5 - 0.02)), rim, _tins)
	# Its lid leans on it, and in it: gold and blue-grey.
	box(Vector3(s.x, 0.04, s.z), Vector3(0.0, 0.3, -s.z * 0.5 - 0.17), side, _tins, Vector3(68, 0, 0))
	var metal := worn(Color("a9adb0"), 0.3, 0.6, 0.45, 0.6, 0.0)
	for i in 8:
		var at := Vector3(-0.33 + (i % 4) * 0.215, 0.24, -0.13 + int(i / 4.0) * 0.25)
		var paint := worn(Color("c99a2e") if (i * 5) % 8 < 4 else Color("5f7688"), 0.3, 0.4, 0.6, 0.0, 0.0)
		lathe([[0.0, 0.0], [0.09, 0.0], [0.09, 0.2], [0.095, 0.205], [0.095, 0.225], [0.075, 0.225], [0.07, 0.212], [0.0, 0.212]], metal, at, 0, 360, 18, _tins)
		lathe([[0.0915, 0.03], [0.0915, 0.17]], paint, at, 0, 360, 18, _tins)
		lathe([[0.034, 0.2145], [0.0, 0.2145]], paint, at, 0, 360, 12, _tins)
	_tins.visible = false


## What `who` has in his arms looks like this from now on.
func _load(who: String, kind: String) -> void:
	var man := figure(who)
	for th in man.get_children() if man != null else []:
		if String(th.name).begins_with("Papers"):
			for m in th.get_children():
				m.queue_free()
			var n := _tin(kind)
			n.name = "Tin"
			n.set_meta("kind", kind)
			th.add_child(n)
			LiveStage.show_up(th)


## He puts it down with the rest, right before him.
func _drop(who: String) -> void:
	var m := acts.man(who)
	var th := m.rig.find_child("Tin", true, false) if m != null and m.thing != null else null
	if th == null:
		return
	var n := _tin(String(th.get_meta("kind")))
	var way := Vector2(sin(m.rig.rotation.y), cos(m.rig.rotation.y))
	var p := m.pos() + way * 0.56
	var yaw := m.rig.rotation.y + 0.12
	solid(on(p.x, p.y), Vector3(0.42, 1.0, 0.32), rad_to_deg(yaw))
	await acts.set_down(m, n, global_transform * Transform3D(Basis(Vector3.UP, yaw), on(p.x, p.y, -0.01)))
	done.emit("drop")


# ---------------------------------------------------------------- the land

func _land_mesh() -> void:
	var cliff := MapLand.rock_mat(KEY).duplicate() as ShaderMaterial
	cliff.set_shader_parameter("rock_tint", Vector3(0.98, 0.64, 0.44))
	cliff.set_shader_parameter("rock_desat", 0.1)
	cliff.set_shader_parameter("top_tint", Vector3(1.0, 0.86, 0.72))
	var near := Rect2(-38, -38, 76, 76)
	sheet(lines(-250.0, 170.0, 0.0, 1.9, 1.035, 46.0), lines(-230.0, 150.0, 0.0, 1.9, 1.035, 46.0), cliff, near.grow(-15.0))
	var g := Terrain.ground_material(Terrain.ground_spec(KEY)).duplicate() as ShaderMaterial
	g.set_shader_parameter("base_tint", Vector3(1.0, 0.80, 0.62))
	g.set_shader_parameter("patch_tint", Vector3(1.0, 0.78, 0.60))
	g.set_shader_parameter("path_wide", 0.0)
	near_ground(Vector2.ZERO, 38.0, 0.95, g)


func _strewn() -> void:
	var clear := func(r: float) -> Callable:
		return func() -> Vector2:
			var a := rng.randf() * TAU
			var p := Vector2(sin(a), cos(a)) * (3.0 + 44.0 * sqrt(rng.randf()))
			var s := (p - FOOT).dot(-OUT)
			if s > -1.0 and s < RAMP + 2.0 and absf((p - FOOT).dot(BOW)) < 3.4:
				return Vector2.INF
			return p if p.length() > r and p.distance_to(TABLE) > r * 0.6 else Vector2.INF
	strew("stones", 800, "d8bc9c", 0.7, 3.0, clear.call(2.5))
	strew("bush", 46, "b8b088", 0.8, 1.7, clear.call(9.0), true)
	strew("branch", 26, "c8b090", 0.7, 1.2, clear.call(6.0))
	for e in [["rock_c", -17.5, 1.0, 1.7], ["boulder_a", -7.4, 9.6, 0.9], ["boulder_b", 10.8, 8.6, 1.3], ["rock_c", 16.5, 4.0, 2.4], ["boulder_a", 9.6, 10.0, 0.6], ["rock_c", -33.5, 2.5, 2.6],
			["boulder_b", -20.0, -6.0, 1.6], ["rock_c", -34.0, -10.0, 3.6], ["boulder_a", -14.6, 17.0, 1.0], ["outcrop_a", -40.0, 27.0, 3.0], ["outcrop_b", 24.0, 20.0, 3.2]]:
		boulder(e[0], e[1], e[2], e[3], Color("e8a478"))
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for e in [[-62.0, 6.0, 26.0], [-88.0, -2.0, 34.0], [-52.0, 34.0, 18.0], [52.0, -18.0, 30.0], [40.0, 34.0, 22.0], [-120.0, -58.0, 40.0]]:
		var s := MapLand.spire("geonosis", "hoodoo", e[2], r)
		# (as deep as the lowest ground round its foot: one stood half over a
		# ledge, with nothing under it)
		var low := land(e[0], e[1])
		for i in 16:
			var o := Vector2.from_angle(TAU * i / 16.0) * float(e[2]) * 0.3
			low = minf(low, land(e[0] + o.x, e[1] + o.y))
		s.position = Vector3(e[0], low - 1.0, e[1])
		s.material_override = (get_child(1) as MeshInstance3D).material_override
		add_child(s)
	blown_dust(Vector3(-2, 0.5, 2), Vector3(20, 0.3, 14), Color(0.86, 0.62, 0.44, 0.12), 14, 5.0)


# ---------------------------------------------------------------- the Mixoo-1

func _at_ship(p: Vector3) -> Vector3:
	return _ship.transform * p


func _mixoo() -> void:
	_ship = CineKit.ship("mixoo", 139.0, false, true)
	add_child(_ship)
	# (her bow is -z; BOW is where it has to point)
	_ship.transform = Transform3D(Basis(Vector3.UP, atan2(-BOW.x, -BOW.y)), Vector3(SHIP.x, SHIP_Y, SHIP.y))
	dusty(_ship, 7.0)
	_lamps = _ship.find_children("lamps", "", true, false)
	var steel := worn(Color("8a8c8a"), 3.0, 0.9, 0.55, 0.3, 0.2)
	var dark := worn(Color("3a3c3e"), 3.0, 0.8, 0.55, 0.3, 0.2)
	# Her legs: a pad on the sand, a strut up into the belly, a brace.
	for e in [[4.2, -54.0, -12.2], [-4.2, -54.0, -12.2], [6.0, -6.0, -12.5], [-6.0, -6.0, -12.5], [28.0, 48.0, -16.0], [-28.0, 48.0, -16.0], [4.0, 52.0, -15.8], [-4.0, 52.0, -15.8]]:
		var top := _at_ship(Vector3(e[0], e[2] + 1.0, e[1]))
		var y := land(top.x, top.z)
		var foot := Vector3(top.x, y, top.z)
		rod(foot + Vector3(0, 0.3, 0), top, 0.42, steel)
		rod(foot + Vector3(0, 0.3, 0), foot.lerp(top, 0.55), 0.58, dark)
		rod(foot + Vector3(1.5, 0.45, 0.7), foot.lerp(top, 0.75), 0.2, dark)
		lathe([[0, 0.95], [0.75, 0.85], [1.7, 0.35], [1.9, 0.18], [1.9, -0.5]], dark, foot, 0, 360, 12)
		post(foot, 1.9)
	_ramp(steel, dark)


## Down from her belly to where they stand: ribs across it, a lip each side
## with lights in it, two rams, and what you see of the hold.
func _ramp(steel: Material, dark: Material) -> void:
	var n := Node3D.new()
	add_child(n)
	# (here -z is up the ramp)
	n.transform = Transform3D(Basis(Vector3.UP, atan2(OUT.x, OUT.y)), Vector3(FOOT.x, _foot_y, FOOT.y))
	var long := Vector2(RAMP, RISE).length()
	var tilt := rad_to_deg(atan2(RISE, RAMP))
	var plate := worn(Color("6e7274"), 1.6, 1.0, 0.6, 0.35, 0.1)
	var mid := Vector3(0, RISE * 0.5, -RAMP * 0.5)
	box(Vector3(WIDE, 0.2, long), mid + Vector3(0, -0.1, 0), plate, n, Vector3(tilt, 0, 0))
	for s in [-1.0, 1.0]:
		box(Vector3(0.16, 0.34, long), mid + Vector3(s * (WIDE * 0.5 + 0.02), 0.02, 0), steel, n, Vector3(tilt, 0, 0))
		for i in 6:
			var k := (i + 0.6) / 6.6
			shiny(Vector3(0.03, 0.05, 0.5), Vector3(s * (WIDE * 0.5 - 0.075), RISE * k + 0.12, -RAMP * k), Vector3(-s, 0, 0), Color("ffd9a8"), 1.6, n).rotation_degrees.x = tilt
		rod(Vector3(s * (WIDE * 0.5 + 0.35), RISE * 0.42, -RAMP * 0.44), Vector3(s * (WIDE * 0.5 + 0.35), RISE + 2.6, -RAMP + 0.85), 0.09, steel, n)
		rod(Vector3(s * (WIDE * 0.5 + 0.35), RISE * 0.42, -RAMP * 0.44), Vector3(s * (WIDE * 0.5 + 0.35), RISE * 0.42, -RAMP * 0.44).lerp(Vector3(s * (WIDE * 0.5 + 0.35), RISE + 2.6, -RAMP + 0.85), 0.45), 0.14, dark, n)
	for i in 17:
		var k := (i + 0.7) / 17.4
		box(Vector3(WIDE - 0.4, 0.05, 0.1), Vector3(0, RISE * k + 0.02, -RAMP * k), dark, n, Vector3(tilt, 0, 0))
	# Her hull has no way in there and the ramp would lead to nothing, so one is
	# cut, and behind it is the room behind her hatch.
	cut(_ship, n.transform * Transform3D(Basis.IDENTITY, Vector3(0, RISE + 1.42, -RAMP - 3.0)), Vector3(4.2, 3.2, 12.4))
	var gate := Node3D.new()
	n.add_child(gate)
	gate.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.1, 1.18)), Vector3(0, RISE, -RAMP + 0.12))
	hatch_room(gate)
	lump([[Vector3(0.36, 3.5, 9.4), Vector3(2.22, RISE + 1.4, -RAMP - 3.7)], [Vector3(0.36, 3.5, 9.4), Vector3(-2.22, RISE + 1.4, -RAMP - 3.7)],
			[Vector3(4.8, 0.36, 9.4), Vector3(0, RISE + 3.04, -RAMP - 3.7)], [Vector3(4.8, 0.3, 9.0), Vector3(0, RISE - 0.38, -RAMP - 4.1)]], dark, n)
	for s in [-1.0, 1.0]:
		shiny(Vector3(0.05, 2.3, 0.12), Vector3(s * 2.02, RISE + 1.4, -RAMP + 0.75), Vector3(-s, 0, 0), Color("ffd9a8"), 1.6, n)
	var l := ShipKit.lamp(n, Vector3(0, RISE + 2.3, -RAMP + 0.4), Color("ffd2a0"), 3.0, 7.0, false)
	l.distance_fade_enabled = false
	# (nobody walks off the side of it)
	for s in [-1.0, 1.0]:
		var a: Vector2 = FOOT - OUT * 0.3 + BOW * float(s) * (WIDE * 0.5 + 0.15)
		wall_between(a, a - OUT * (RAMP + 2.3), 0.2)
	var e := FOOT - OUT * (RAMP + 0.5)
	wall_between(e - BOW * 2.2, e + BOW * 2.2, 0.3)


# ---------------------------------------------------------------- the camp

func _camp() -> void:
	var d := Color("ecd2b8")
	thing("camo_net/NetSand", -8.2, -5.8, 24.0, 1.12, 0.0, Color("ead0b0"))
	thing("full_crate_stack", -10.6, -5.8, 20.0, 0.95, 1.0, d)
	thing("half_cargo_crate", -7.6, -5.9, 30.0, 0.95, 1.0, d)
	thing("camp/MapDesk", -8.4, -3.4, 200.0, 1.0, 1.0, d)
	thing("camp/Stool", -9.8, -2.5, 30.0, 1.0, 1.0, d)
	thing("camo_net/NetSand", 9.0, 1.6, -58.0, 1.1, 0.0, Color("ead0b0"))
	thing("workshop/Generator", 9.8, 2.6, 30.0, 1.2, 1.0, d)
	thing("half_drums", 8.0, 0.4, -60.0, 0.95, 1.0, d)
	thing("camp/FuelCans", 7.0, 3.0, 40.0, 1.0, 0.0, d)
	thing("half_supply_cases", 4.9, -2.7, -38.0, 0.95, 1.0, d)
	thing("camp/AidCart", 5.6, 0.9, -70.0, 1.0, 1.0, d)
	thing("half_cargo_crate", -4.9, -6.6, -36.0, 0.95, 1.0, d)
	thing("floodlights/StandDouble", 3.2, 2.3, 235.0, 1.15, 0.5, d)
	thing("half_sandbags_2t", 6.6, 7.6, 30.0, 1.0, 1.0, Color("f0ccaa"))
	thing("half_sandbags_2t", -14.6, -1.4, -70.0, 1.0, 1.0, Color("f0ccaa"))
	thing("workshop/HandTruck", -5.0, -4.6, 60.0, 1.0, 0.0, d)
	# A cable from the generator to the lamp and the projector, through the sand.
	var c := worn(Color("1c1a18"), 0.8, 0.5, 0.7, 0.1, 0.0)
	cable([on(9.2, 2.6, 0.12), on(6.4, 4.6, 0.02), on(2.4, 3.6, 0.02), on(-1.0, 2.2, 0.02), on(TABLE.x + 0.4, TABLE.y + 0.5, 0.06)], 0.022, c)
	cable([on(4.6, 4.2, 0.02), on(4.0, 3.2, 0.02), on(3.3, 2.5, 0.05)], 0.022, c)
	# Her tanks are empty: a hose down from her flank, for when there is something to fill them with.
	var hose := _at_ship(Vector3(6.2, -11.4, -28.0))
	cable([hose, on(hose.x + 0.8, hose.z + 1.4, 2.4), on(-8.6, -8.6, 0.08), on(-7.0, -7.4, 0.07)], 0.06, worn(Color("5a4a34"), 1.0, 0.7, 0.7, 0.1, 0.0))


## The projector on its crate, and the outpost two klicks north in light.
func _projector() -> void:
	var y := lie(TABLE.x, TABLE.y)
	var crate := ShipKit.prop(self, "crate", "Crate", Vector3(TABLE.x, y - 0.02, TABLE.y), 0.35, Color("d8c4ac"), 1.0)
	var top := 0.8
	if crate != null:
		var s := EnvProps.size_of(crate)
		var k := 1.25 / maxf(s.x, s.z)
		crate.scale = Vector3(k, 0.78 / s.y, k)
		top = 0.76
	solid(Vector3(TABLE.x, 0, TABLE.y), Vector3(1.25, 1, 1.25), 20.0)
	var dark := worn(Color("2e3236"), 0.8, 0.7, 0.5, 0.3, 0.0)
	lathe([[0.36, 0.0], [0.36, 0.05], [0.31, 0.09], [0.25, 0.1], [0.24, 0.085], [0.0, 0.085]], dark, Vector3(TABLE.x, y + top, TABLE.y), 0, 360, 32)
	var ring := RangeKit.Heap.new([])
	LampKit.hoop(ring, Transform3D(LampKit.FLAT, Vector3(TABLE.x, y + top + 0.080, TABLE.y)), 0.222, Color("7fd0ff"), 1.8, {"each": 0.105, "wide": 0.020, "throw": 0.0, "high": 0.016})
	ring.done(self)
	_map = Node3D.new()
	_map.position = Vector3(TABLE.x, y + top + 0.3, TABLE.y)
	add_child(_map)
	var blue := _holo(Color(0.35, 0.72, 1.0), 1.0)
	var red := _holo(Color(1.0, 0.34, 0.2), 1.5)
	var amber := _holo(Color(1.0, 0.7, 0.3), 1.2)
	# (1 to 60)
	for e in [[0.0, -0.13, 0.19, 0.046, 0.09, blue], [-0.14, -0.11, 0.02, 0.3, 0.02, amber], [-0.14, -0.11, 0.045, 0.08, 0.045, blue], [0.14, -0.085, 0.052, 0.036, 0.03, amber], [0.2, -0.085, 0.052, 0.036, 0.03, amber],
			[-0.24, -0.0, 0.008, 0.02, 0.16, blue], [0.24, -0.06, 0.008, 0.02, 0.11, blue], [-0.15, 0.17, 0.18, 0.02, 0.008, blue], [0.16, 0.155, 0.15, 0.02, 0.008, blue], [0.0, -0.17, 0.48, 0.036, 0.008, blue]]:
		var b := box(Vector3(e[2], e[3], e[4]), Vector3(e[0], float(e[3]) * 0.5, e[1]) * Vector3(1.6, 1.0, 1.6), e[5], _map)
		b.scale = Vector3(1.6, 1.6, 1.6)
		b.position.y *= 1.6
	for i in 9:
		var a := i * 2.4
		var r := 0.12 + 0.028 * i
		box(Vector3(0.014, 0.05, 0.014), Vector3(sin(a) * r, 0.03, cos(a) * r * 0.7), red, _map)
	for r in [0.46, 0.3]:
		lathe([[r, 0.0], [r - 0.006, 0.0]], blue, Vector3(0, -0.005, 0), 0, 360, 48, _map)
	for m in _map.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map_light = ShipKit.lamp(self, _map.position + Vector3(0, 0.25, 0), Color("6fc2ff"), 0.0, 2.6, false)
	_map.visible = false


func _holo(col: Color, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = RoomScreens._shader("holo", RoomScreens.HOLO_SHADER)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("strength", power * 1.6)
	return m


# ---------------------------------------------------------------- where men stand, and what sees them

func _marks() -> void:
	start = "you"
	for e in [["you", -1.1, 1.72, 225.0], ["ring1", -4.2, 0.6, 105.0], ["ring2", -3.3, -1.2, 25.0], ["ring3", -1.4, -1.0, 315.0], ["ring4", -2.9, 1.8, 170.0], ["ring5", -0.9, 0.3, 270.0],
			["foot", 0.6, -3.6, 330.0], ["foot2", 2.82, -3.0, 340.0], ["cart", 4.5, 1.39, 110.0], ["desk", -7.7, -2.7, 200.0], ["stack", -7.4, -5.0, 210.0], ["gen", 9.0, 3.2, 40.0],
			["off", -14.0, 8.0, 300.0], ["off2", -15.2, 7.2, 300.0], ["off3", -13.2, 9.2, 300.0], ["off4", -14.4, 8.9, 300.0], ["out", -20.0, 11.0, 300.0],
			["projector", TABLE.x, TABLE.y, 0.0], ["beside", 0.6, 0.9, 262.0], ["guard", 3.6, -2.6, 330.0], ["guard2", -1.5, -5.3, 330.0],
			["watch1", -6.6, 3.4, 300.0], ["watch2", -5.6, 4.7, 300.0], ["watch3", -7.6, 1.7, 300.0], ["watch4", -4.4, 3.4, 300.0], ["watch5", -7.9, 5.2, 300.0], ["watch6", -6.6, 6.2, 300.0],
			["pile1", -8.6, 4.6, 215.0], ["pile2", -9.6, 4.8, 180.0], ["pile3", -7.0, 4.5, 278.0], ["pile4", -12.2, 4.9, 120.0], ["pile5", -7.5, 4.3, 270.0],
			["tins", -8.55, 1.14, 330.0], ["tins2", -10.3, 1.0, 44.0], ["tins_at", -9.2, 2.15, 0.0], ["meet1", -12.0, 2.3, 122.0], ["meet2", -13.2, 2.0, 105.0], ["meet3", 0.2, -0.6, 325.0]]:
		mark(e[0], on(e[1], e[2]), e[3])
	var yaw := rad_to_deg(atan2(OUT.x, OUT.y))
	for e in [["ramp1", 2.0], ["ramp2", 5.0], ["ramp3", 9.4]]:
		var p: Vector2 = FOOT - OUT * float(e[1])
		mark(e[0], on(p.x, p.y), yaw)


	_ramp_marks()


## Her ramp: up in her, half way, at its foot, and beside that. As high as it is
## when it's down (nobody stands on the sand under it).
func _ramp_marks() -> void:
	for e in [["hold", 0.2, -0.35], ["hold2", 1.2, 0.40], ["hold3", -0.9, 0.3], ["gang", 6.0, 0.0], ["gang_foot", GANG_AT + GANG + 1.0, 0.0], ["gang_foot2", GANG_AT + GANG + 1.7, 1.1], ["gang_foot3", GANG_AT + GANG + 1.6, -2.5]]:
		var p: Vector2 = BOAT + BOAT_WAY * float(e[1]) + BOAT_WAY.orthogonal() * float(e[2])
		mark(e[0], on(p.x, p.y), rad_to_deg(atan2(BOAT_WAY.x, BOAT_WAY.y)))


func _cameras() -> void:
	camera("camp", Vector3(-7.4, 2.9, 6.6), Vector3(0.4, 1.7, -3.4), 54.0, AABB(Vector3(-9, -3, -8), Vector3(17, 9, 14)))
	camera("wide", Vector3(-40.0, 11.0, 40.0), Vector3(4.0, 9.0, -24.0), 54.0)
	camera("close", Vector3(-5.2, 1.75, 3.7), Vector3(-2.0, 1.3, -0.8), 46.0)
	camera("close2", Vector3(-2.2, 1.7, -3.4), Vector3(-2.6, 1.35, 1.2), 50.0)
	camera("ramp", Vector3(-3.4, 1.7, -0.2), Vector3(2.6, 2.4, -8.0), 54.0)
	camera("pad", Vector3(-3.2, 2.5, 1.2), Vector3(-19.0, 5.2, 10.6), 56.0)
	camera("unload", Vector3(-12.4, 2.6, 13.2), Vector3(-12.6, 1.2, 4.0), 52.0)
	camera("meet", Vector3(-11.5, 1.7, -1.3), Vector3(-11.8, 1.35, 2.4), 50.0)
	camera("gang", Vector3(-7.4, 2.3, 0.2), Vector3(-18.6, 1.7, 10.2), 40.0)
	camera("gang_near", Vector3(-13.6, 1.75, 5.6), Vector3(-16.4, 1.15, 10.0), 46.0)
	# (from the open side of the crate: they're behind it, one on each side, and neither hides the other)
	camera("tins", Vector3(-8.86, 1.98, 4.55), Vector3(-9.36, 0.64, 1.6), 49.0)
	camera("out", Vector3(4.0, 2.9, -2.6), Vector3(-6.0, 1.2, 4.0), 54.0, AABB(Vector3(-30, -3, 6), Vector3(26, 9, 16)))


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	var a0 := String(args[0]) if args.size() > 0 else ""
	match what:
		"map":
			_map_on = a0 != "off"
			Sfx.play_at("holo_on" if _map_on else "holo_off", _map, -6.0)
			return true
		"shuttle":
			if _boat == null:
				return false
			if a0 == "out":
				_gang_to = 0.0
				Sfx.play_at("ramp_move", _gang, -8.0)
			elif a0 == "down":
				_gang_to = 1.0
				_gang_k = 1.0
			_boat_does = a0
			_ramp_marks()
			_boat_t = 0.0 if a0 == "out" or args.size() < 2 else float(args[1])
			_boat.visible = true
			return true
		"load":
			_load(a0, String(args[1]) if args.size() > 1 else "cells")
			return true
		"drop":
			_drop(a0)
			return true
		"tins":
			if _tins != null:
				_tins.visible = true
			return true
	return false


func _enter_tree() -> void:
	acts.stage = get_parent().get_parent() as LiveStage if get_parent() != null else null


func tick(delta: float) -> void:
	super(delta)
	acts.tick(delta)
	for l in _lamps:
		l.frame(t)
	_boat_frame(delta)
	_map_k = move_toward(_map_k, 1.0 if _map_on else 0.0, delta / 0.45)
	if _map != null:
		_map.visible = _map_k > 0.01
		_map.scale = Vector3(1.3, 1.3 * maxf(_map_k, 0.01), 1.3)
		_map.rotation.y = 0.35 + 0.25 * sin(t * 0.2)
		_map_light.light_energy = 1.3 * _map_k * (0.92 + 0.08 * sin(t * 31.0))
		_map_light.visible = _map_k > 0.01
