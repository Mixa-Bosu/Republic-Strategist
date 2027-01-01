class_name BriefMap
extends Node3D
## The droid at the briefing and the map it throws up in the middle of the
## ring: a cone of light from its projector eye, and hip-high over the deck a
## round, glowing miniature of the place the three detachments go down on.
##
##   make(kind)   "raid"   a walled base, its command tower and landing docks
##                "prison" cell blocks round a tall watch tower
##                "gun"    a great gun under a shield
##                "city"   streets, blocks and a bridge
##                "convoy" no ground at all: a prison transport among warships
##   frame(...)   everything goes by the scene's clock, so it can be jumped into
##
## In every kind something tall stands on the same spot (LANDMARK), the one the
## man in command points at. Space: metres, the middle of the ring at the
## origin, z towards the camera (see CineBrief).

## ---------------------------------------------------------------- when

const CONE_ON := 7.21             ## the eye lights up and the cone comes out of it
const MAP_ON := 7.590             ## the picture catches, and is there in a wink
const MAP_FULL := 7.650
const BLURS := 7.690              ## once more all of it sinks and blurs ...
const RISE_ON := 7.785            ## ... and stands up for good
const RISEN := 7.875
const MAP_OFF := 51.570           ## it falls in on itself
const MAP_GONE := 51.625
const LIGHT_OUT := 51.96          ## the last blue on the people is gone
## The picture tears into flat streaks as it catches and as it goes:
## [from, till, how strong].
const STREAKS := [[7.395, 7.435, 0.30], [7.560, 7.605, 0.45], [51.595, 51.650, 0.7], [51.695, 51.775, 0.6]]
## A white bar runs down through the picture now and then: [second, where it
## comes in (parts of the picture's width under its middle), how fast (widths a
## second), how strong].
const BARS := [
	[9.15, 0.0, 0.31, 0.3], [10.46, 0.0, 0.31, 0.3], [10.60, 0.0, 0.31, 1.0], [11.60, 0.0, 0.31, 1.0], [12.90, 0.0, 0.31, 1.0], [15.0, 0.0, 0.31, 1.0], [17.40, -0.01, 0.31, 1.0],
	[25.94, 0.115, 0.35, 1.0], [26.97, 0.115, 0.35, 1.0], [27.90, 0.115, 0.35, 1.0], [28.70, 0.115, 0.35, 1.0],
	[35.15, 0.095, 0.45, 1.0], [36.20, 0.095, 0.45, 1.0], [37.18, 0.095, 0.45, 1.0], [38.10, 0.095, 0.45, 1.0], [39.15, 0.095, 0.45, 1.0], [40.4, 0.095, 0.45, 1.0],
	[51.245, 0.095, 0.36, 2.0]]
## Rows of it slip sideways for a moment: [from, till, how far in metres].
const TEARS := [[7.59, 7.66, 0.14], [7.70, 7.79, 0.03], [9.60, 9.68, 0.02], [12.20, 12.27, 0.03], [14.1, 14.16, 0.02], [16.46, 16.54, 0.035], [27.4, 27.47, 0.02], [36.7, 36.78, 0.03], [38.6, 38.66, 0.02], [51.5, 51.66, 0.10]]

## ---------------------------------------------------------------- where

const R := 1.46                   ## as far out as the land goes
const LANDMARK := Vector2(-0.05, -0.31)   ## the tall one's foot, from the middle of the disc
const DROID := Vector3(1.15, 0.0, 0.42)
const EYE := Vector3(0.19, 0.905, 0.085)  ## the projector's lens in the dome
const AIM := Vector3(-0.45, 0.80, -0.62)  ## what the middle of the cone is thrown at
const HALF := 36.0                ## degrees from the cone's middle to its edge
const FAR := 3.0                  ## how far the cone is seen ...
const THROW := 4.7                ## ... and how far its light goes on the deck
## Each cut: the disc's middle (y: over the deck), how far the land is turned on
## it, how much of the cone is seen, where the rim is, how bright it all is, how
## much of what is behind it it hides, how thick it grows there, and how violet.
## The droid is only there where it is in the picture.
const CUTS := [
	[Vector3(0.0, 0.76, -0.24), 0.0, 0.0, 1.1, 1.0, 1.0, 1.0, 1.0],
	[Vector3(0.04, 0.73, -0.24), 0.0, 1.6, 1.08, 1.1, 0.35, 0.45, 0.2],
	[Vector3(0.0, 0.69, -0.24), 0.0, 0.08, 1.42, 1.35, 0.55, 0.7, 0.8],
	[Vector3(0.0, 0.74, -0.24), 128.0, 0.0, 1.1, 1.0, 0.7, 0.6, 1.0],
	[Vector3(0.0, 0.71, -0.24), 128.0, 0.05, 1.12, 1.2, 0.6, 0.5, 1.0],
	[Vector3(0.0, 0.76, -0.24), 128.0, 0.0, 1.1, 1.0, 0.7, 0.6, 1.0],
	[Vector3(0.0, 0.76, -0.24), 128.0, 0.0, 1.1, 1.0, 0.7, 0.6, 1.0],
	[Vector3(-0.03, 0.72, -0.24), 128.0, 0.05, 1.14, 1.25, 0.6, 0.5, 1.0],
	[Vector3(0.0, 0.76, -0.24), 128.0, 0.0, 1.1, 1.0, 0.7, 0.6, 1.0],
	[Vector3(0.0, 0.76, -0.24), 128.0, 0.0, 1.1, 1.0, 0.7, 0.6, 1.0],
	[Vector3(-0.02, 0.76, -0.24), 128.0, 0.10, 1.14, 1.05, 0.7, 0.7, 0.5],
]
## Cuts that have only its light in them: the camera looks past it, or stands
## in the middle of it.
const UNSEEN := [3, 5, 6, 8, 9]
const DROID_CUTS := [0, 1, 2, 10]
## Where it stands in the last cut, and the way it leaves: [second, x, z].
const LEAVES := [[51.9, 1.0, 1.42], [52.2, 0.98, 1.44], [52.6, 0.76, 1.33], [53.0, 0.37, 1.09], [53.5, -0.12, 0.82], [54.2, -0.92, 0.62], [55.2, -2.1, 0.5]]

## The blue on the people: the projector's own beam and the picture's glow all
## round, how strong each is in every cut, and how it lights those who stand at
## its edge from below: whom, and how strongly.
const BEAM_COLOR := Color(0.42, 0.68, 1.0)
const GLOW_COLOR := Color(0.36, 0.64, 1.0)
const BEAM := [0.0, 2.4, 0.4, 0.8, 0.7, 0.0, 0.0, 0.6, 0.8, 0.8, 1.0]
const GLOW := [0.0, 2.3, 1.9, 1.3, 2.3, 1.1, 0.35, 1.4, 1.8, 1.7, 2.2]
const BELOW := {2: [["minks"], 1.3], 4: [["minks"], 1.0], 5: [["two"], 1.4], 6: [["one", "two"], 0.8], 7: [["minks"], 1.0]}

const KINDS := ["raid", "prison", "gun", "city", "convoy"]

var kind := "raid"
var _cut := -1
var _droid: Node3D
var _body: MeshInstance3D
var _head: MeshInstance3D
var _paint: Array[StandardMaterial3D] = []
var _other: Node3D
var _plain: ShaderMaterial
var _disc_at: Node3D              ## the disc's middle; everything of the picture hangs on it
var _land: Node3D                 ## what stands on it (turned from cut to cut)
var _fields: Array = []           ## [MultiMesh, its rows, one buffer a plant] of the growths
var _mats: Array[ShaderMaterial] = []
var _disc: MeshInstance3D
var _streak: MeshInstance3D
var _cone: MeshInstance3D
var _pool: MeshInstance3D
var _flare: MeshInstance3D
var _dust: MultiMeshInstance3D
var _beam: SpotLight3D
var _glow: OmniLight3D
var _below: OmniLight3D


static func make(of := "raid") -> BriefMap:
	var m := BriefMap.new()
	m.name = "BriefMap"
	m.kind = of if KINDS.has(of) else "raid"
	m._make_droids()
	m._make_picture()
	m._make_light()
	return m


## ---------------------------------------------------------------- the droids

func _make_droids() -> void:
	_droid = Node3D.new()
	_droid.name = "Droid"
	add_child(_droid)
	_body = VetProps.put(_droid, "astromech_body", Vector3.ZERO) as MeshInstance3D
	_head = VetProps.put(_body, "astromech_head", Vector3.ZERO) as MeshInstance3D
	for mi: MeshInstance3D in [_body, _head]:
		var m := mi.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		# (bare metal has nothing to mirror in this dark: it is painted)
		m.metallic = 0.12
		m.roughness = 0.8
		mi.material_override = m
		_paint.append(m)
	_shoulders()
	_other = Node3D.new()
	_other.name = "Passer"
	add_child(_other)
	var o := VetProps.put(_other, "astromech_b", Vector3.ZERO) as MeshInstance3D
	var was := o.mesh.surface_get_material(0) as StandardMaterial3D
	_plain = CineKit.shader_mat(PLAIN_DROID, {"skin": was.albedo_texture, "bumps": was.normal_texture})
	o.material_override = _plain
	# (a soft dark patch goes along under it)
	var under := PlaneMesh.new()
	under.size = Vector2(1.5, 1.5)
	var shade := MeshInstance3D.new()
	shade.mesh = under
	shade.material_override = CineKit.shader_mat(SHADE, {})
	(shade.material_override as ShaderMaterial).render_priority = -1
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position.y = 0.014
	_other.add_child(shade)
	_other.visible = false


## The round tops of its shoulders are part of the dome's mesh and would turn
## with it: they go over to the body, where the legs are.
func _shoulders() -> void:
	var all := _head.mesh.surface_get_arrays(0)
	var at: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = all[Mesh.ARRAY_INDEX]
	var dome := PackedInt32Array()
	var caps := PackedInt32Array()
	for i in range(0, index.size(), 3):
		var out := maxf(absf(at[index[i]].x), maxf(absf(at[index[i + 1]].x), absf(at[index[i + 2]].x)))
		var part := caps if out > 0.235 else dome
		for k in 3:
			part.append(index[i + k])
	var tops := MeshInstance3D.new()
	for row: Array in [[_head, dome], [tops, caps]]:
		all[Mesh.ARRAY_INDEX] = row[1]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
		(row[0] as MeshInstance3D).mesh = m
	tops.name = "Shoulders"
	tops.material_override = _body.material_override
	_body.add_child(tops)


## The one that rolls past in the first cut: from the right, by the ring and out
## of its light into the dark at the left.
static func _passer_at(t: float) -> Vector3:
	return Vector3(6.92 + t * (-2.024 + t * (0.0635 - t * 0.0022)), 0.0, 1.31 + t * (0.848 + t * (0.1371 - t * 0.0139)))


## The way a droid leaves by: a smooth line through its marks.
static func _leaves_at(t: float) -> Vector3:
	var n := LEAVES.size()
	if t <= float(LEAVES[0][0]):
		return Vector3(LEAVES[0][1], 0.0, LEAVES[0][2])
	for i in n - 1:
		if t < float(LEAVES[i + 1][0]):
			var p: Array = []
			for k in [-1, 0, 1, 2]:
				var row: Array = LEAVES[clampi(i + k, 0, n - 1)]
				p.append([float(row[0]), Vector3(row[1], 0.0, row[2])])
			var a: Vector3 = p[1][1]
			var b: Vector3 = p[2][1]
			var h := float(p[2][0]) - float(p[1][0])
			var m0: Vector3 = (b - (p[0][1] as Vector3)) / maxf(float(p[2][0]) - float(p[0][0]), 0.01) * h if i > 0 else Vector3.ZERO
			var m1: Vector3 = ((p[3][1] as Vector3) - a) / maxf(float(p[3][0]) - float(p[1][0]), 0.01) * h
			var u := (t - float(p[1][0])) / h
			return a * (2.0 * u * u * u - 3.0 * u * u + 1.0) + m0 * (u * u * u - 2.0 * u * u + u) + b * (3.0 * u * u - 2.0 * u * u * u) + m1 * (u * u * u - u * u)
	return Vector3(LEAVES[n - 1][1], 0.0, LEAVES[n - 1][2])


func _droids(t: float, cut: int) -> void:
	_other.visible = cut == 0
	if _other.visible:
		var at := _passer_at(t)
		var go := _passer_at(t + 0.05) - at
		# (it comes by in the light round the ring and sinks into the dark)
		_plain.set_shader_parameter("lit", lerpf(0.22, 1.0, smoothstep(-4.2, 1.4, at.x)))
		_other.position = at + Vector3(0.0, 0.004 * absf(sin(t * 23.0)) * sin(t * 5.1), 0.0)
		_other.rotation = Vector3(deg_to_rad(-3.0 + 0.5 * sin(t * 9.0) + 0.35 * sin(t * 21.0)), atan2(go.x, go.z), deg_to_rad(0.5 * sin(t * 6.3)))
	_droid.visible = DROID_CUTS.has(cut)
	# (its dome turned so that the projector looks at the middle of the ring)
	var way := Vector3(-0.35, 0.0, -0.55) - DROID
	var face := atan2(way.x, way.z)
	var lens := atan2(EYE.x, EYE.z)
	var body := face
	var at := DROID
	var rock := 0.0
	var up := 0.0
	var look := -lens
	if cut <= 2:
		# It looks round at the men, then the dome comes round to the middle, a
		# little too far and back; it rocks back on its heels and throws the map.
		var idle := 0.42 * smoothstep(0.7, 1.3, t) - 0.75 * smoothstep(2.6, 3.4, t) + 0.55 * smoothstep(4.6, 5.3, t) + 0.38
		var turned := smoothstep(6.55, 6.98, t)
		look += lerpf(idle, 0.0, turned) - 0.10 * _bump(t, 6.94, 0.16) * float(t < 7.4) + 0.03 * _bump(t, 7.12, 0.13)
		rock = -3.4 * _bump(t, 7.13, 0.15) + 1.5 * _bump(t, 7.33, 0.15) - 0.5 * _bump(t, 7.5, 0.14)
		up = 0.028 * _bump(t, 7.10, 0.10) + 0.010 * _bump(t, 7.30, 0.07)
		look += 0.02 * sin(t * 0.9) * smoothstep(7.9, 8.6, t)
	elif cut == 10:
		at = _leaves_at(t)
		var next := _leaves_at(t + 0.12) - _leaves_at(t - 0.12)
		var off := smoothstep(51.95, 52.35, t)
		var goes := atan2(next.x, next.z) if next.length() > 0.02 else atan2(-0.8, -0.35)
		body = lerp_angle(face, goes, off)
		look = lerpf(-lens, 0.0, smoothstep(51.85, 52.25, t)) + 0.5 * _bump(t, 52.9, 0.5)
		rock = -1.5 * _bump(t, 52.3, 0.25) + 0.4 * sin(t * 19.0) * off
	rock += 0.10 * sin(t * 1.7)
	_droid.position = at + Vector3(0.0, up, 0.0)
	_droid.rotation.y = body
	_body.rotation.x = deg_to_rad(rock)
	_head.rotation.y = look
	# Its lamps blink, each part to its own count.
	for i in _paint.size():
		var talks := 1.0 if t > 6.6 and t < 7.7 else 0.35
		var on_ := 1.0 if _rand(floorf(t * (7.0 + 3.0 * i)) + 31.0 * i) > 0.45 else 1.0 - 0.7 * talks
		_paint[i].emission_energy_multiplier = 1.5 * on_ + 0.7


## ---------------------------------------------------------------- the picture

func _make_picture() -> void:
	_disc_at = Node3D.new()
	_disc_at.name = "Picture"
	add_child(_disc_at)
	_land = Node3D.new()
	_land.name = "Land"
	_disc_at.add_child(_land)
	var land := Land.new(kind)
	# What was built there: first only how near it is, then its light, so that
	# nothing shines through what stands in front of it.
	var built := _part(land.mesh(), HOLO.replace("//PASS", "#define ONLY_NEAR"))
	(built.material_override as ShaderMaterial).render_priority = 1
	var light := CineKit.shader_mat(HOLO, {})
	light.render_priority = 2
	_mats.append(light)
	(built.material_override as ShaderMaterial).next_pass = light
	_land.add_child(built)
	for ship: Array in land.ships:
		_ship(ship[0], ship[1], ship[2])
	# What grows there, in three sizes.
	for row: Array in land.fields() if land.grows else []:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = row[0]
		var at: Array = row[1]
		mm.instance_count = at.size()
		var one: Array[PackedFloat32Array] = []
		for p: Dictionary in at:
			var x: Transform3D = p.at
			var own: Color = p.own
			one.append(PackedFloat32Array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z, own.r, own.g, own.b, own.a]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = CineKit.shader_mat(HOLO.replace("//PASS", "#define GROWS"), {})
		(mi.material_override as ShaderMaterial).render_priority = 3
		mi.custom_aabb = AABB(Vector3(-1.5, -0.1, -1.5), Vector3(3.0, 1.0, 3.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mats.append(mi.material_override)
		_land.add_child(mi)
		_fields.append([mm, at, one])
	if land.grows:
		_land.add_child(_make_haze())
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * R * 2.04
	_disc = _part(plane, DISC)
	(_disc.material_override as ShaderMaterial).render_priority = 4
	(_disc.material_override as ShaderMaterial).set_shader_parameter("ground", float(land.grows))
	_land.add_child(_disc)
	if land.shield != Vector2.ZERO:
		var over := SphereMesh.new()
		over.is_hemisphere = true
		over.radius = land.shield.x
		over.height = land.shield.y
		over.radial_segments = 48
		over.rings = 14
		var skin := _part(over, SHIELD)
		(skin.material_override as ShaderMaterial).render_priority = 5
		skin.position = Vector3(LANDMARK.x, 0.0, LANDMARK.y)
		_land.add_child(skin)
	_streak = _part(CineKit.quad(), STREAK)
	(_streak.material_override as ShaderMaterial).render_priority = 5
	_disc_at.add_child(_streak)


## One of the game's own ships (CineKit) on the map, `long` metres from bow to
## stern.
func _ship(what: String, at: Transform3D, long: float) -> void:
	var ship := CineKit.ship(what, long, false, false)
	ship.transform = at
	_land.add_child(ship)
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var was := mi.get_active_material(i) as BaseMaterial3D
			var skin: Texture2D = was.albedo_texture if was != null else null
			var near := CineKit.shader_mat(HOLO.replace("//PASS", "#define ONLY_NEAR\n#define SHIP"), {})
			near.render_priority = 1
			var light := CineKit.shader_mat(HOLO.replace("//PASS", "#define SHIP"), {"skin": skin, "skinned": float(skin != null)})
			light.render_priority = 2
			near.next_pass = light
			mi.set_surface_override_material(i, near)
			_mats.append(near)
			_mats.append(light)
		mi.material_override = null
		mi.material_overlay = null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0


## A soft glow in the air over the thickets.
func _make_haze() -> MultiMeshInstance3D:
	var from: Array = (_fields[0][1] as Array) + (_fields[1][1] as Array)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = from.size() / 4
	for i in mm.instance_count:
		var p: Dictionary = from[i * 4]
		var own: Color = p.own
		mm.set_instance_transform(i, Transform3D(Basis(), (p.at as Transform3D).origin))
		mm.set_instance_custom_data(i, Color(own.r, 0.16 + 0.9 * own.a, 0.7 + 0.6 * own.b))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = CineKit.shader_mat(HAZE, {})
	(mi.material_override as ShaderMaterial).render_priority = 5
	mi.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.6), Vector3(3.2, 1.0, 3.2))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mats.append(mi.material_override)
	return mi


func _part(mesh: Mesh, code: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = CineKit.shader_mat(code, {})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	_mats.append(mi.material_override)
	return mi


## The growths are drawn from the front to the back, so that none shines
## through another: put in order for where the camera is (once a cut). Only
## that part of them is drawn (`thick`, 0-1), and fewer still close to `man`,
## whose legs stand in it (world, x and z).
func _in_order(eye: Vector3, rim: float, thick: float, man: Vector2) -> void:
	var here := _land.global_transform.affine_inverse() * eye
	var him := _land.global_transform.affine_inverse() * Vector3(man.x, 0.0, man.y)
	for f: Array in _fields:
		var at: Array = f[1]
		var far := PackedInt64Array()
		for i in at.size():
			var o := (at[i].at as Transform3D).origin
			var own: Color = at[i].own
			var off := Vector2(o.x - him.x, o.z - him.z).length()
			var room := thick * lerpf(0.25, 1.0, smoothstep(0.18, 0.45, off))
			# (what stands beyond the rim comes last, and is not drawn)
			var out := o.length() > rim or fposmod(own.b * 7.77, 1.0) > room
			far.append((int(o.distance_to(here) * 2000.0) + (100000 if out else 0)) * 10000 + i)
		far.sort()
		var all := PackedFloat32Array()
		var n := 0
		for k in far:
			all.append_array((f[2] as Array)[k % 10000])
			n += int(k < 1000000000)
		(f[0] as MultiMesh).buffer = all
		(f[0] as MultiMesh).visible_instance_count = n


## ---------------------------------------------------------------- the light

func _make_light() -> void:
	var hull := CylinderMesh.new()
	hull.top_radius = 0.0
	hull.bottom_radius = FAR * tan(deg_to_rad(HALF + 5.0))
	hull.height = FAR
	hull.radial_segments = 20
	hull.rings = 1
	_cone = _part(hull, CONE)
	(_cone.material_override as ShaderMaterial).render_priority = 6
	add_child(_cone)
	# (the deck is dark and shows little of a lamp: some of the blue on it is laid over it)
	var floor_ := PlaneMesh.new()
	floor_.size = Vector2.ONE * 7.0
	_pool = _part(floor_, POOL)
	(_pool.material_override as ShaderMaterial).render_priority = -2
	_pool.position = Vector3(-0.2, 0.012, -0.1)
	add_child(_pool)
	_flare = _part(CineKit.quad(), FLARE)
	(_flare.material_override as ShaderMaterial).render_priority = 7
	add_child(_flare)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = CineKit.quad()
	mm.instance_count = 150
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for mi: MeshInstance3D in [_cone, _pool]:
		(mi.material_override as ShaderMaterial).set_shader_parameter("HALF", deg_to_rad(HALF))
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	_dust = MultiMeshInstance3D.new()
	_dust.multimesh = mm
	_dust.material_override = CineKit.shader_mat(DUST, {})
	(_dust.material_override as ShaderMaterial).render_priority = 7
	(_dust.material_override as ShaderMaterial).set_shader_parameter("HALF", deg_to_rad(HALF))
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.custom_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	_mats.append(_dust.material_override)
	add_child(_dust)
	_beam = SpotLight3D.new()
	_beam.name = "MapBeam"
	_beam.light_color = BEAM_COLOR
	_beam.spot_range = 5.5
	_beam.light_cull_mask = 0xFFFFFFFF & ~CineBrief.SHIP_LAYER
	_beam.spot_angle = HALF + 2.0
	_beam.spot_angle_attenuation = 0.45
	_beam.spot_attenuation = 2.0
	_beam.light_specular = 0.35
	_beam.shadow_enabled = true
	_beam.shadow_bias = 0.03
	_beam.shadow_blur = 1.6
	add_child(_beam)
	_glow = OmniLight3D.new()
	_glow.name = "MapGlow"
	_glow.light_color = GLOW_COLOR
	_glow.omni_range = 2.7
	_glow.omni_attenuation = 1.25
	_glow.light_specular = 0.3
	add_child(_glow)
	_below = OmniLight3D.new()
	_below.name = "MapBelow"
	_below.light_color = GLOW_COLOR
	_below.omni_range = 1.4
	_below.omni_attenuation = 1.6
	_below.light_specular = 0.2
	add_child(_below)


## ---------------------------------------------------------------- the clock

func frame(t: float, cut: int, dt: float, s: CineShot) -> void:
	_droids(t, cut)
	var how: Array = CUTS[mini(cut, CUTS.size() - 1)]
	var there := cut >= 1 and cut <= 10 and t > CONE_ON and t < LIGHT_OUT
	_disc_at.visible = there
	_cone.visible = there
	_flare.visible = there
	_dust.visible = there
	_pool.visible = there
	_beam.visible = there
	_glow.visible = there
	_below.visible = there and BELOW.has(cut)
	if not there:
		_cut = -1
		return
	_disc_at.position = how[0]
	_land.rotation.y = deg_to_rad(float(how[1]))
	var rim := float(how[3])
	if cut != _cut:
		_cut = cut
		_in_order(s.cam.global_position, rim, float(how[6]), _stands(cut, "minks"))
		if BELOW.has(cut):
			# (before their legs, a little towards the middle, close over the disc)
			var all := Vector2.ZERO
			for role: String in BELOW[cut][0]:
				all += _stands(cut, role) / float((BELOW[cut][0] as Array).size())
			var off := all - Vector2(how[0].x, how[0].z)
			var at := all - off.normalized() * minf(0.62, off.length())
			_below.position = Vector3(at.x, float(how[0].y) + 0.09, at.y)

	# How far out from the middle it is drawn, and how high it has risen.
	var u := clampf((t - MAP_ON) / (MAP_FULL - MAP_ON), 0.0, 1.0)
	var front := (rim + 0.3) * (1.0 - pow(1.0 - u, 2.4))
	var sunk := smoothstep(BLURS, BLURS + 0.025, t) * (1.0 - smoothstep(RISE_ON, RISEN, t))
	var high := (0.4 + 0.6 * u) * (1.0 - 0.70 * sunk) + 0.09 * _bump(t, RISEN + 0.02, 0.07)
	var out := clampf((t - MAP_OFF) / (MAP_GONE - MAP_OFF), 0.0, 1.0)
	front *= 1.0 - out * out
	high *= 1.0 - smoothstep(0.0, 0.7, out)
	# Its light is never quite still, and shakes while it catches and as it goes.
	var power := 1.0 + 0.035 * sin(t * 37.0) * sin(t * 5.3) + 0.05 * (_noise(t * 9.0) - 0.5)
	power *= 1.0 - 0.25 * sunk + 0.12 * _bump(t, 7.64, 0.05) + 0.25 * out
	if _noise(floorf(t * 2.0) + 0.5) > 0.86:
		power *= 1.0 - 0.18 * _bump(fposmod(t, 0.5), 0.2, 0.05)
	var tear := 0.0
	for row: Array in TEARS:
		if t >= float(row[0]) and t < float(row[1]):
			var k := (t - float(row[0])) / (float(row[1]) - float(row[0]))
			tear = float(row[2]) * (1.0 - k if t < 8.0 else 1.0 - absf(2.0 * k - 1.0) if t < 51.0 else k)
	var bar := Vector2(9.0, 0.0)
	for row: Array in BARS:
		var y := float(row[1]) + float(row[2]) * (t - float(row[0]))
		if t >= float(row[0]) and y < 0.36:
			bar = Vector2(y, float(row[3]))
	for m in _mats:
		m.set_shader_parameter("clock", t)
		m.set_shader_parameter("mid", how[0])
		m.set_shader_parameter("rim", rim)
		m.set_shader_parameter("front", front)
		m.set_shader_parameter("high", high)
		m.set_shader_parameter("power", power * float(how[4]))
		m.set_shader_parameter("solid", how[5])
		m.set_shader_parameter("violet_", how[7])
		m.set_shader_parameter("tear", Vector2(tear, floorf(t * 24.0)))
		m.set_shader_parameter("bar", bar)
	var on := t > MAP_ON and out < 1.0 and not UNSEEN.has(cut)
	_land.visible = on
	var streak := 0.0
	for row: Array in STREAKS:
		if t >= float(row[0]) and t < float(row[1]):
			streak = float(row[2]) * minf(1.0, 4.0 * (1.0 - absf(2.0 * (t - float(row[0])) / (float(row[1]) - float(row[0])) - 1.0)))
	_streak.visible = streak > 0.01
	(_streak.material_override as ShaderMaterial).set_shader_parameter("strong", streak)

	# The cone: out of the eye, over the ring, and gone in two blinks.
	var reach := pow(clampf((t - CONE_ON) / 0.17, 0.0, 1.0), 1.3)
	var throws := 1.0 if t < MAP_OFF + 0.03 else maxf(0.0, 0.8 * _bump(t, 51.62, 0.035) + 0.6 * _bump(t, 51.73, 0.045))
	var eye := _head.global_transform * EYE
	if not DROID_CUTS.has(cut):
		eye = DROID + Vector3(-0.17, 0.905, -0.11)
	var way := (AIM - Vector3(0.98, 0.905, 0.31)).normalized()
	_cone.global_transform = Transform3D(_along(-way), eye + way * FAR * 0.5)
	for mi: GeometryInstance3D in [_cone, _dust, _pool]:
		var m := mi.material_override as ShaderMaterial
		m.set_shader_parameter("eye", eye)
		m.set_shader_parameter("way", way)
		m.set_shader_parameter("reach", reach * (THROW if mi == _pool else FAR))
		m.set_shader_parameter("strong", float(how[2]) * throws * (0.92 + 0.16 * _noise(t * 13.0)))
	_cone.visible = float(how[2]) * throws > 0.01
	_dust.visible = _cone.visible
	_flare.global_position = eye + way * 0.03
	(_flare.material_override as ShaderMaterial).set_shader_parameter("strong", reach * throws * (0.85 + 0.3 * _noise(t * 17.0)))
	_flare.visible = throws > 0.01 and _droid.visible

	# The lamps: the beam as the cone comes, the glow with the picture.
	var dies := 1.0 - smoothstep(MAP_OFF + 0.05, LIGHT_OUT, t)
	var shiver := 1.0 + 0.10 * (_noise(t * 12.0) - 0.5) + 0.05 * bar.y * float(bar.x < 0.3)
	# (a lamp shines along its -z)
	_beam.global_transform = Transform3D(_along(way) * Basis(Vector3.RIGHT, PI * 0.5), eye + way * 0.12)
	_beam.light_energy = float(BEAM[cut]) * reach * dies * shiver
	_beam.visible = _beam.light_energy > 0.01
	# (later nobody stands in its way)
	_beam.shadow_enabled = cut <= 2
	(_pool.material_override as ShaderMaterial).set_shader_parameter("strong", reach * dies * shiver * (0.5 + 0.5 * throws))
	(_pool.material_override as ShaderMaterial).set_shader_parameter("under", dies * smoothstep(MAP_ON, MAP_FULL, t))
	var glows := dies * shiver * (0.5 * reach + 0.5 * smoothstep(MAP_ON, MAP_FULL, t))
	_glow.position = (how[0] as Vector3) + Vector3(0.0, 0.16, 0.05)
	_glow.light_energy = float(GLOW[cut]) * glows
	_glow.light_cull_mask = 0xFFFFFFFF & ~CineBrief.YOU_LAYER if cut == 1 else 0xFFFFFFFF
	if _below.visible:
		_below.light_energy = float(BELOW[cut][1]) * glows


## Where a man stands in a cut (x and z), far off if he isn't there.
static func _stands(cut: int, role: String) -> Vector2:
	var part: Array = (CineBrief.SCENE[cut] as Dictionary).get(role, [])
	return Vector2((part[1] as Vector3).x, (part[1] as Vector3).y) if part.size() > 1 else Vector2(9.0, 9.0)


## A turn that lays y along `way`.
static func _along(way: Vector3) -> Basis:
	var side := way.cross(Vector3.UP).normalized()
	return Basis(side, way, side.cross(way))


## 0 to 1 and back, round `at`, `wide` to either side.
static func _bump(t: float, at: float, wide: float) -> float:
	var k := absf(t - at) / wide
	return 0.0 if k >= 1.0 else 0.5 + 0.5 * cos(PI * k)


static func _rand(k: float) -> float:
	return fposmod(sin(k * 127.1) * 43758.5453, 1.0)


static func _noise(k: float) -> float:
	var i := floorf(k)
	return lerpf(_rand(i), _rand(i + 1.0), smoothstep(0.0, 1.0, k - i))


## ================================================================ the land

## What stands on the map: boxes, towers, walls and domes in one mesh, and the
## growths round them. Metres, y 0 on the disc. A corner's colour says how
## bright it is (r), how violet (g), whether it has lit windows (b); alpha under
## a half: a sign that is all light.
class Land extends RefCounted:
	var _v := PackedVector3Array()
	var _n := PackedVector3Array()
	var _c := PackedColorArray()
	var _uv := PackedVector2Array()
	var _uv2 := PackedVector2Array()
	var ships: Array = []             ## the game's own ships on it: [kind (CineKit), where, how long]
	var grows := true                 ## is it a piece of land, with plants on it?
	var shield := Vector2.ZERO        ## a dome over what stands on the LANDMARK: how wide, how high
	var _bare: Array = []             ## where nothing grows: [from, to, how far round it]
	var _wood := 1.0                  ## how thick it grows
	var _lot := 0                     ## which growths it has
	var _rng := RandomNumberGenerator.new()

	const PALE := Color(1.0, 0.0, 0.0)
	const GREY := Color(0.62, 0.0, 0.0)
	const DIM := Color(0.34, 0.0, 0.0)
	const LIT := Color(0.42, 0.0, 1.0)
	const SIGN := Color(1.0, 0.0, 0.0, 0.0)

	func _init(kind: String) -> void:
		_rng.seed = hash(kind)
		_lot = BriefMap.KINDS.find(kind) * 100
		match kind:
			"prison": _prison()
			"gun": _gun()
			"city": _city()
			"convoy": _convoy()
			_: _raid()

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v
		a[Mesh.ARRAY_NORMAL] = _n
		a[Mesh.ARRAY_COLOR] = _c
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_TEX_UV2] = _uv2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	# -------------------------------------------------------------- shapes

	func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, n := Vector3.ZERO) -> void:
		if n == Vector3.ZERO:
			n = (b - a).cross(d - a).normalized()
		var w := a.distance_to(b)
		var h := a.distance_to(d)
		var at := [a, b, c, a, c, d]
		var uv := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, 0), Vector2(w, h), Vector2(0, h)]
		for i in 6:
			_v.append(at[i])
			_n.append(n)
			_c.append(col)
			_uv.append(uv[i])
			_uv2.append(Vector2(w, h))

	func _box(at: Vector3, size: Vector3, yaw: float, col: Color, top := Color(0, 0, 0, 2)) -> void:
		var b := Basis(Vector3.UP, yaw)
		var x := b.x * size.x * 0.5
		var z := b.z * size.z * 0.5
		var y := Vector3(0, size.y, 0)
		var p := [at - x + z, at + x + z, at + x - z, at - x - z]
		for i in 4:
			_quad(p[i], p[(i + 1) % 4], p[(i + 1) % 4] + y, p[i] + y, col)
		var t := top if top.a <= 1.0 else Color(minf(1.0, col.r * 1.3), col.g, 0.0)
		_quad(p[0] + y, p[1] + y, p[2] + y, p[3] + y, t)

	## Turned on a lathe: rows of [radius, height] or [radius, height, colour].
	func _lathe(at: Vector3, rows: Array, sides: int, col: Color, yaw := 0.0, tilt := Basis()) -> void:
		for i in rows.size() - 1:
			var lo: Array = rows[i]
			var hi: Array = rows[i + 1]
			var c: Color = lo[2] if lo.size() > 2 else col
			for k in sides:
				var a0 := yaw + TAU * k / sides
				var a1 := yaw + TAU * (k + 1) / sides
				var d0 := Vector3(sin(a0), 0, cos(a0))
				var d1 := Vector3(sin(a1), 0, cos(a1))
				var up0 := Vector3(0, lo[1], 0)
				var up1 := Vector3(0, hi[1], 0)
				var n := ((d1 - d0) * maxf(float(lo[0]), float(hi[0]))).cross((d0 * float(hi[0]) + up1) - (d0 * float(lo[0]) + up0)).normalized()
				if sides > 10:
					n = (n + (d0 + d1).normalized() * 0.2).normalized()
				_quad(at + tilt * (d0 * float(lo[0]) + up0), at + tilt * (d1 * float(lo[0]) + up0), at + tilt * (d1 * float(hi[0]) + up1), at + tilt * (d0 * float(hi[0]) + up1), c, tilt * n)

	func _dome(at: Vector3, r: float, h: float, col: Color, sides := 14) -> void:
		var rows := []
		for i in 6:
			var a := PI * 0.5 * i / 5.0
			rows.append([r * cos(a), h * sin(a)])
		_lathe(at, rows, sides, col)

	## A shed with a round roof.
	func _shed(at: Vector3, long: float, r: float, yaw: float, col: Color) -> void:
		var b := Basis(Vector3.UP, yaw)
		var e := b.z * long * 0.5
		var last := Vector3.ZERO
		for i in 8:
			var a := PI * i / 7.0
			var p := at + b.x * cos(a) * r + Vector3(0, sin(a) * r * 0.9, 0)
			if i > 0:
				var n := (b.x * cos(a - 0.22) + Vector3(0, sin(a - 0.22), 0)).normalized()
				_quad(last + e, last - e, p - e, p + e, col, n)
				for s: float in [1.0, -1.0]:
					_quad(at + e * s, last + e * s, p + e * s, at + e * s, Color(col.r * 0.6, col.g, 1.0), b.z * s)
			last = p

	## A flat strip on the ground through some places.
	func _strip(at: Array, wide: float, y: float, col: Color) -> void:
		for i in at.size() - 1:
			var side: Array = []
			for k in [i, i + 1]:
				var d := ((at[mini(k + 1, at.size() - 1)] as Vector2) - (at[maxi(k - 1, 0)] as Vector2)).normalized()
				side.append(Vector2(-d.y, d.x) * wide * 0.5)
			var a: Vector2 = at[i]
			var b: Vector2 = at[i + 1]
			_quad(_up(a - side[0], y), _up(b - side[1], y), _up(b + side[1], y), _up(a + side[0], y), col, Vector3.UP)

	func _wall(at: Array, high: float, thick: float, col: Color, posts := 0.0) -> void:
		for i in at.size() - 1:
			var a: Vector2 = at[i]
			var b: Vector2 = at[i + 1]
			var d := b - a
			_box(_up((a + b) * 0.5, 0.0), Vector3(d.length() + thick * 0.6, high, thick), -d.angle(), col)
			_bare_line(a, b, 0.05)
		if posts > 0.0:
			for p: Vector2 in at:
				_lathe(_up(p, 0), [[posts, 0.0], [posts * 0.85, high * 1.5, LIT], [posts * 1.15, high * 1.55], [posts * 1.15, high * 1.75], [0.0, high * 2.0]], 8, GREY)

	## A thin bar from one place to another.
	func _bar(a: Vector3, b: Vector3, thick: float, col: Color) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * thick * 0.5
		var z := d.cross(x.normalized()) * thick * 0.5
		var p := [x + z, z - x, -x - z, x - z]
		for i in 4:
			_quad(a + p[i], a + p[(i + 1) % 4], b + p[(i + 1) % 4], b + p[i], col)

	func _ring(at: Vector3, r: float, wide: float, col: Color, sides := 28) -> void:
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(sin(a0), 0, cos(a0))
			var d1 := Vector3(sin(a1), 0, cos(a1))
			_quad(at + d0 * r, at + d1 * r, at + d1 * (r + wide), at + d0 * (r + wide), col, Vector3.UP)

	## Ground a man could stand behind: a low knoll.
	func _knoll(at: Vector2, r: float, h: float) -> void:
		var rows := []
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			rows.append([r * cos(a) * (1.0 + 0.10 * sin(i * 2.6 + r * 40.0)), h * sin(a)])
		_lathe(_up(at, 0), rows, 11, Color(0.16, 0.12, 0.0), r * 9.0)
		_bare_line(at, at, r * 0.86)

	func _up(p: Vector2, y: float) -> Vector3:
		return Vector3(p.x, y, p.y)

	func _bare_line(a: Vector2, b: Vector2, r: float) -> void:
		_bare.append([a, b, r])

	func _road(at: Array, wide: float) -> void:
		_strip(at, wide, 0.006, PALE)
		for s: float in [-0.5, 0.5]:
			var edge := []
			for i in at.size():
				var d := ((at[mini(i + 1, at.size() - 1)] as Vector2) - (at[maxi(i - 1, 0)] as Vector2)).normalized()
				edge.append((at[i] as Vector2) + Vector2(-d.y, d.x) * wide * s)
			for i in edge.size() - 1:
				var a: Vector2 = edge[i]
				var b: Vector2 = edge[i + 1]
				_box(_up((a + b) * 0.5, 0.0), Vector3((b - a).length(), 0.014, 0.010), -(b - a).angle(), DIM)
		for i in at.size() - 1:
			_bare_line(at[i], at[i + 1], wide * 0.5 + 0.02)

	## Where one of the detachments goes down: rings on the ground, a thin line
	## up from it and an arrow over it.
	func _landing(at: Vector2) -> void:
		var p := _up(at, 0.008)
		_ring(p, 0.052, 0.007, SIGN)
		_ring(p, 0.030, 0.004, SIGN, 18)
		_bar(p, p + Vector3(0, 0.10, 0), 0.0026, SIGN)
		var y := p + Vector3(0, 0.100, 0)
		_lathe(y, [[0.0, 0.0], [0.013, 0.026], [0.0, 0.030]], 4, SIGN)
		_bare_line(at, at, 0.075)

	## A gunship's landing dock on legs, with a bridge to the wall.
	func _dock(at: Vector2, r: float, h: float, to: Vector2) -> void:
		var p := _up(at, 0)
		_lathe(p, [[r * 0.30, 0.0, GREY], [r * 0.22, h * 0.8, LIT], [r * 0.92, h - 0.004, GREY], [r, h, GREY], [r, h + 0.010, PALE], [0.0, h + 0.010]], 16, PALE)
		_ring(p + Vector3(0, h + 0.012, 0), r * 0.58, 0.007, SIGN, 24)
		for i in 6:
			var a := TAU * i / 6.0
			_box(p + Vector3(sin(a) * r * 0.97, h + 0.010, cos(a) * r * 0.97), Vector3(0.012, 0.014, 0.012), a, PALE)
		var d := (to - at).normalized()
		var from := at + d * r * 0.95
		_box(_up((from + to) * 0.5, h - 0.002), Vector3((to - from).length(), 0.010, 0.030), -(to - from).angle(), PALE)
		_bare_line(at, to, 0.05)
		_bare_line(at, at, r * 0.8)

	# --------------------------------------------------------------- kinds

	const L := BriefMap.LANDMARK

	## A command tower: a ribbed shaft that swells to a deck of windows, a
	## sloping roof and masts.
	func _tower(at: Vector2, h: float) -> void:
		var p := _up(at, 0)
		_lathe(p, [[0.085, 0.0, GREY], [0.070, 0.035, LIT], [0.052, 0.045, PALE], [0.034, 0.12, PALE], [0.028, h * 0.40, PALE], [0.030, h * 0.52, LIT], [0.040, h * 0.60, PALE], [0.070, h * 0.71, GREY], [0.076, h * 0.73, LIT], [0.074, h * 0.80, PALE], [0.060, h * 0.83, PALE], [0.024, h * 0.90, GREY], [0.0, h * 0.905]], 12, PALE, 0.26)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			_bar(p + d * 0.080, p + d * 0.034 + Vector3(0, h * 0.34, 0), 0.010, GREY)
			_bar(p + d * 0.034 + Vector3(0, h * 0.50, 0), p + d * 0.070 + Vector3(0, h * 0.70, 0), 0.007, GREY)
		_bar(p + Vector3(0.010, h * 0.88, 0), p + Vector3(0.010, h * 1.04, 0), 0.006, PALE)
		_bar(p + Vector3(-0.030, h * 0.84, 0.02), p + Vector3(-0.030, h * 0.97, 0.02), 0.004, PALE)
		_bar(p + Vector3(0.036, h * 0.83, -0.02), p + Vector3(0.036, h * 0.93, -0.02), 0.004, PALE)
		_box(p + Vector3(0.085, h * 0.725, 0), Vector3(0.05, 0.012, 0.045), 0.0, PALE)
		_bare_line(at, at, 0.10)

	func _raid() -> void:
		_tower(L, 0.55)
		# the wall round it, with a gate where the road comes in
		var gate := L + Vector2(-0.055, 0.30)
		var w := [gate + Vector2(0.075, 0.0), L + Vector2(0.23, 0.26), L + Vector2(0.38, 0.06), L + Vector2(0.33, -0.22), L + Vector2(0.08, -0.36), L + Vector2(-0.22, -0.31), L + Vector2(-0.40, -0.06), L + Vector2(-0.30, 0.22), gate - Vector2(0.075, 0.0)]
		_wall(w, 0.052, 0.018, GREY, 0.022)
		for s: float in [-1.0, 1.0]:
			_box(_up(gate + Vector2(0.075 * s, 0.0), 0), Vector3(0.040, 0.105, 0.050), 0.0, LIT, PALE)
		_box(_up(gate, 0.070), Vector3(0.13, 0.022, 0.030), 0.0, GREY)
		_road([L + Vector2(-0.005, 0.07), gate, L + Vector2(-0.10, 0.55), L + Vector2(-0.19, 0.86), L + Vector2(-0.33, 1.14), L + Vector2(-0.43, 1.32)], 0.135)
		# inside it
		_dome(_up(L + Vector2(0.16, 0.10), 0), 0.070, 0.062, GREY)
		_dome(_up(L + Vector2(-0.19, 0.05), 0), 0.052, 0.050, GREY)
		_shed(_up(L + Vector2(0.21, -0.12), 0), 0.17, 0.052, 0.5, GREY)
		_shed(_up(L + Vector2(-0.22, -0.13), 0), 0.15, 0.045, -0.35, GREY)
		_box(_up(L + Vector2(-0.06, -0.22), 0), Vector3(0.17, 0.062, 0.075), 0.1, LIT, PALE)
		_box(_up(L + Vector2(-0.10, -0.21), 0.062), Vector3(0.05, 0.030, 0.04), 0.1, LIT, PALE)
		_box(_up(L + Vector2(0.12, -0.05), 0), Vector3(0.06, 0.042, 0.05), 0.3, LIT, PALE)
		_box(_up(L + Vector2(-0.13, 0.16), 0), Vector3(0.05, 0.030, 0.07), 0.0, LIT, PALE)
		for i in 5:
			_lathe(_up(L + Vector2(0.09 + 0.032 * i, 0.205 - 0.012 * i), 0), [[0.013, 0.0], [0.013, 0.036], [0.006, 0.044], [0.0, 0.044]], 8, PALE)
		_bare_line(L, L, 0.33)
		# the docks outside, and two more of its works
		_dock(L + Vector2(0.62, 0.17), 0.100, 0.075, L + Vector2(0.37, 0.07))
		_dock(L + Vector2(0.60, -0.15), 0.085, 0.055, L + Vector2(0.35, -0.12))
		_dock(L + Vector2(-0.66, -0.02), 0.090, 0.065, L + Vector2(-0.39, -0.05))
		_dome(_up(L + Vector2(0.30, 0.60), 0), 0.105, 0.082, GREY, 18)
		_ring(_up(L + Vector2(0.30, 0.60), 0.006), 0.125, 0.012, PALE)
		_box(_up(L + Vector2(0.17, 0.72), 0), Vector3(0.08, 0.05, 0.10), 0.35, LIT, PALE)
		_bare_line(L + Vector2(0.30, 0.60), L + Vector2(0.30, 0.60), 0.14)
		_bare_line(L + Vector2(0.17, 0.72), L + Vector2(0.17, 0.72), 0.07)
		_strip([L + Vector2(0.20, 0.57), L + Vector2(0.05, 0.52), L + Vector2(-0.08, 0.50)], 0.05, 0.004, GREY)
		_knoll(L + Vector2(-0.33, 0.45), 0.13, 0.085)
		_knoll(L + Vector2(-0.52, 0.62), 0.10, 0.055)
		_knoll(L + Vector2(0.60, 0.72), 0.13, 0.075)
		_knoll(L + Vector2(-0.62, -0.38), 0.12, 0.080)
		_knoll(L + Vector2(0.38, -0.52), 0.14, 0.070)
		_landing(L + Vector2(0.10, 1.06))
		_landing(L + Vector2(-0.60, 0.95))
		_landing(L + Vector2(0.86, 0.42))

	func _prison() -> void:
		# the watch tower: a square shaft with a gallery hung out round it
		var p := _up(L, 0)
		_lathe(p, [[0.090, 0.0, GREY], [0.082, 0.05, LIT], [0.050, 0.06, PALE], [0.036, 0.36, PALE], [0.036, 0.37, GREY], [0.086, 0.405, LIT], [0.090, 0.45, PALE], [0.050, 0.46, LIT], [0.046, 0.50, PALE], [0.0, 0.53]], 4, PALE, 0.35)
		for i in 4:
			var a := 0.35 + TAU * (i + 0.5) / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			_bar(p + d * 0.03 + Vector3(0, 0.30, 0), p + d * 0.062 + Vector3(0, 0.402, 0), 0.008, GREY)
			_box(p + d * 0.060 + Vector3(0, 0.45, 0), Vector3(0.018, 0.020, 0.018), a, PALE)
		_bar(p + Vector3(0, 0.52, 0), p + Vector3(0, 0.60, 0), 0.005, PALE)
		_bare_line(L, L, 0.11)
		# five long cell blocks round its back like the spokes of a wheel
		for i in 5:
			var a := 0.74 + 0.885 * i
			var d := Vector2(sin(a), cos(a))
			var mid := L + d * 0.28
			for k in 3:
				_box(_up(mid, 0.030 * k), Vector3(0.082 - 0.016 * k, 0.028, 0.29 - 0.03 * k), a, LIT, PALE)
			_box(_up(L + d * 0.44, 0), Vector3(0.10, 0.10, 0.05), a, GREY, PALE)
			_strip([L + d * 0.06, L + d * 0.15], 0.03, 0.05, GREY)
			_bare_line(L, L + d * 0.45, 0.075)
		# the power house between them and the road: a low hall and three
		# generators in a row before it, their lines strung over to the tower
		var hall := L + Vector2(-0.285, 0.125)
		var along := Vector2(0.94, 0.34).normalized()
		var ahead := Vector2(-along.y, along.x)
		_box(_up(hall, 0), Vector3(0.25, 0.052, 0.070), -along.angle(), LIT, PALE)
		_box(_up(hall + along * 0.075, 0.052), Vector3(0.050, 0.030, 0.044), -along.angle(), LIT, PALE)
		for i in 3:
			var at := hall + ahead * 0.100 + along * 0.094 * (i - 1)
			var foot := _up(at, 0)
			_lathe(foot, [[0.043, 0.0, GREY], [0.043, 0.014, DIM], [0.034, 0.016, PALE], [0.034, 0.040, DIM], [0.038, 0.042, PALE], [0.038, 0.058, DIM], [0.034, 0.060, PALE], [0.034, 0.086, GREY], [0.024, 0.104, GREY], [0.010, 0.112, PALE], [0.010, 0.130, PALE], [0.0, 0.132]], 14, PALE)
			_ring(foot + Vector3(0, 0.008, 0), 0.044, 0.006, SIGN, 20)
			_ring(foot + Vector3(0, 0.050, 0), 0.0385, 0.005, SIGN, 20)
			_bar(foot + Vector3(0, 0.126, 0), _up(hall + along * 0.094 * (i - 1), 0.052), 0.004, PALE)
		var mast := hall + along * 0.155 - ahead * 0.02
		_bar(_up(mast, 0), _up(mast, 0.135), 0.008, PALE)
		_bar(_up(mast - ahead * 0.026, 0.122), _up(mast + ahead * 0.026, 0.122), 0.005, PALE)
		for k: float in [-0.024, 0.024]:
			_bar(_up(hall + along * 0.10 + ahead * k, 0.080), _up(mast + ahead * k, 0.122), 0.003, PALE)
			_bar(_up(mast + ahead * k, 0.122), _up(L + Vector2(-0.030, k), 0.200), 0.003, PALE)
		_bare_line(hall - along * 0.14, hall + along * 0.14, 0.17)
		# two walls, a yard between them, and the gate
		for r: float in [0.52, 0.60]:
			var w := []
			for i in 15:
				var a := -0.23 + 0.18 + (TAU - 0.36) * i / 14.0
				w.append(L * 0.75 + Vector2(sin(a), cos(a)) * r * Vector2(1.0, 0.94))
			_wall(w, 0.060 if r > 0.55 else 0.038, 0.014, GREY, 0.016 if r > 0.55 else 0.0)
		for at: Array in [[L + Vector2(-0.108, 0.545), 0.085, 0.010], [L + Vector2(-0.128, 0.622), 0.115, 0.022]]:
			# (a post to each side of the road and a beam over it)
			var across := Vector2(0.97, 0.24).normalized()
			for side: float in [-1.0, 1.0]:
				_box(_up((at[0] as Vector2) + across * 0.088 * side, 0), Vector3(0.030, float(at[1]), 0.034), -across.angle(), LIT, PALE)
			_box(_up(at[0], float(at[1]) - 0.026), Vector3(0.16, float(at[2]), 0.018), -across.angle(), GREY)
		_bare_line(L * 0.75, L * 0.75, 0.46)
		_road([L + Vector2(-0.02, 0.10), L + Vector2(-0.08, 0.42), L + Vector2(-0.15, 0.70), L + Vector2(-0.30, 1.05), L + Vector2(-0.42, 1.32)], 0.120)
		_dock(L + Vector2(0.72, 0.42), 0.105, 0.06, L + Vector2(0.52, 0.34))
		_knoll(L + Vector2(-0.62, 0.62), 0.12, 0.08)
		_knoll(L + Vector2(0.46, 0.82), 0.13, 0.07)
		_knoll(L + Vector2(-0.82, 0.02), 0.11, 0.08)
		_landing(L + Vector2(0.18, 1.02))
		_landing(L + Vector2(-0.72, 0.88))
		_landing(L + Vector2(0.88, 0.10))

	func _gun() -> void:
		# the gun: a turret on a ring, the barrel up over the ground before it
		var p := _up(L, 0)
		_lathe(p, [[0.200, 0.0, GREY], [0.190, 0.030, LIT], [0.170, 0.045, PALE], [0.130, 0.050, GREY], [0.120, 0.100, LIT], [0.095, 0.150, PALE], [0.050, 0.170, GREY], [0.0, 0.175]], 16, PALE)
		var tilt := Basis(Vector3(0.45, 0.0, -0.9).normalized(), deg_to_rad(20.0))
		var from := p + Vector3(0, 0.12, 0)
		_lathe(from, [[0.055, -0.06, GREY], [0.058, 0.05, PALE], [0.042, 0.07, GREY], [0.038, 0.20, PALE], [0.046, 0.205, LIT], [0.046, 0.235, PALE], [0.030, 0.24, PALE], [0.026, 0.40, GREY], [0.040, 0.405, PALE], [0.044, 0.45, PALE], [0.020, 0.455, DIM], [0.0, 0.42]], 12, PALE, 0.0, tilt)
		for s: float in [-1.0, 1.0]:
			_bar(p + Vector3(0.09 * s, 0.06, 0.05), from + tilt * Vector3(0.05 * s, 0.17, 0.0), 0.014, GREY)
			_box(p + Vector3(0.088 * s, 0.05, -0.02), Vector3(0.05, 0.12, 0.10), 0.2, LIT, PALE)
		# the shield: a dome (SHIELD draws it), and what throws it, round its foot
		shield = Vector2(0.40, 0.40)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			_box(p + Vector3(sin(a), 0, cos(a)) * 0.42, Vector3(0.05, 0.055, 0.05), a, LIT, PALE)
		_bare_line(L, L, 0.46)
		_road([L + Vector2(-0.01, 0.20), L + Vector2(-0.06, 0.44), L + Vector2(-0.16, 0.76), L + Vector2(-0.32, 1.10), L + Vector2(-0.42, 1.32)], 0.120)
		# its power house and stores
		for i in 3:
			_lathe(_up(L + Vector2(0.52 + 0.10 * i, 0.16 + 0.06 * i), 0), [[0.045, 0.0], [0.030, 0.08], [0.036, 0.13], [0.0, 0.13]], 12, GREY)
		_box(_up(L + Vector2(0.58, 0.02), 0), Vector3(0.24, 0.06, 0.09), -0.5, LIT, PALE)
		_shed(_up(L + Vector2(-0.52, 0.10), 0), 0.22, 0.06, 0.3, GREY)
		_shed(_up(L + Vector2(-0.62, -0.06), 0), 0.22, 0.05, 0.3, GREY)
		_bare_line(L + Vector2(0.52, 0.08), L + Vector2(0.74, 0.28), 0.10)
		_bare_line(L + Vector2(-0.52, 0.10), L + Vector2(-0.62, -0.06), 0.12)
		_knoll(L + Vector2(-0.44, 0.52), 0.13, 0.085)
		_knoll(L + Vector2(0.40, 0.62), 0.14, 0.08)
		_knoll(L + Vector2(-0.64, -0.40), 0.12, 0.08)
		_landing(L + Vector2(0.14, 0.98))
		_landing(L + Vector2(-0.72, 0.84))
		_landing(L + Vector2(0.88, 0.44))

	func _city() -> void:
		_wood = 0.55
		_tower(L, 0.55)
		_ring(_up(L, 0.006), 0.13, 0.02, PALE)
		_bare_line(L, L, 0.16)
		# a river through it, dark between its quays, and the bridge its main
		# street goes over
		var over := L + Vector2(-0.21, 0.27)
		var goes := Vector2(-0.80, 0.60)
		var flows := Vector2(goes.y, -goes.x)
		var bank := [L + Vector2(-1.30, -0.30), L + Vector2(-0.98, -0.34), L + Vector2(-0.60, -0.15), over - flows * 0.20, over, over + flows * 0.20, L + Vector2(0.10, 0.66), L + Vector2(0.42, 0.88), L + Vector2(0.86, 1.16)]
		_strip(bank, 0.19, 0.003, Color(0.02, 0.0, 0.0))
		for i in bank.size() - 1:
			var a: Vector2 = bank[i]
			var b: Vector2 = bank[i + 1]
			_bare_line(a, b, 0.13)
			for s: float in [-1.0, 1.0]:
				var out := []
				for k in [i, i + 1]:
					var d := ((bank[mini(k + 1, bank.size() - 1)] as Vector2) - (bank[maxi(k - 1, 0)] as Vector2)).normalized()
					out.append((bank[k] as Vector2) + Vector2(-d.y, d.x) * 0.10 * s)
				_bar(_up(out[0], 0.008), _up(out[1], 0.008), 0.014, PALE)
		_road([L + Vector2(-0.075, 0.14), over - goes * 0.15], 0.100)
		_road([over + goes * 0.15, L + Vector2(-0.46, 0.50), L + Vector2(-0.52, 0.74), L + Vector2(-0.50, 1.02), L + Vector2(-0.46, 1.34)], 0.100)
		var main := [L + Vector2(0.15, 0.03), L + Vector2(0.48, 0.12), L + Vector2(0.92, 0.18), L + Vector2(1.30, 0.32)]
		_road(main, 0.120)
		# (the two that drive up and down it)
		_tank(L + Vector2(0.69, 0.150), Vector2(0.44, 0.06))
		_tank(L + Vector2(0.96, 0.190), Vector2(-0.44, -0.10))
		var side := Vector3(flows.x, 0.0, flows.y) * 0.052
		for i in 12:
			var u0 := i / 12.0
			var u1 := (i + 1) / 12.0
			var a := _up(over + goes * lerpf(-0.19, 0.19, u0), 0.012 + 0.040 * sin(PI * u0))
			var b := _up(over + goes * lerpf(-0.19, 0.19, u1), 0.012 + 0.040 * sin(PI * u1))
			_quad(a - side, a + side, b + side, b - side, PALE, Vector3.UP)
			for s: float in [-1.0, 1.0]:
				_bar(a + side * s, b + side * s, 0.014, PALE)
				# (the cables from the pylons' heads, and what hangs from them)
				var h0 := 0.050 + 0.160 * _hangs(u0)
				var h1 := 0.050 + 0.160 * _hangs(u1)
				_bar(Vector3(a.x, h0, a.z) + side * s, Vector3(b.x, h1, b.z) + side * s, 0.0065, SIGN)
				if i > 0:
					_bar(a + side * s, Vector3(a.x, h0, a.z) + side * s, 0.003, PALE)
		for u: float in [-0.095, 0.095]:
			var foot := over + goes * u
			for s: float in [-1.0, 1.0]:
				_box(_up(foot + flows * 0.054 * s, 0), Vector3(0.020, 0.225, 0.020), -flows.angle(), PALE)
			for y: float in [0.120, 0.195]:
				_box(_up(foot, y), Vector3(0.115, 0.014, 0.012), -flows.angle(), PALE)
		_bare_line(over - goes * 0.20, over + goes * 0.20, 0.17)
		# blocks along its streets, higher towards the middle
		var turned := 0.24
		for ix in range(-8, 9):
			for iz in range(-8, 9):
				var q := (Vector2(ix, iz) * 0.125).rotated(turned)
				if ix % 4 == 0 or iz % 5 == 0 or q.length() > 0.98 or _free(q) < 0.045:
					continue
				var near := 1.0 - clampf(q.distance_to(L) / 0.95, 0.0, 1.0)
				var h := 0.03 + _rng.randf() * 0.05 + 0.20 * near * near * _rng.randf_range(0.5, 1.1)
				# (low round the bridge, so that it is seen over them)
				if q.y > over.y - 0.40 and absf(q.x - over.x) < 0.42:
					h = minf(h, 0.055 if q.y < over.y else 0.040)
				# (and along the main street)
				if q.x > main[0].x and absf(q.y - L.y - 0.14) < 0.24:
					h = minf(h, 0.050)
				var w := Vector3(_rng.randf_range(0.065, 0.10), h, _rng.randf_range(0.065, 0.10))
				_box(_up(q, 0), w, -turned, LIT, PALE)
				if h > 0.09:
					_box(_up(q, h), Vector3(w.x * 0.6, h * 0.3, w.z * 0.6), -turned, LIT, PALE)
					if _rng.randf() < 0.5:
						_bar(_up(q, h * 1.3), _up(q, h * 1.3 + 0.05), 0.004, PALE)
				_bare_line(q, q, 0.075)
		_dock(L + Vector2(0.66, 0.72), 0.09, 0.07, L + Vector2(0.50, 0.62))
		_landing(L + Vector2(0.20, 1.02))
		_landing(L + Vector2(-0.66, 0.96))
		_landing(L + Vector2(0.90, 0.20))

	## The transport you are aboard, in the middle of the warships that guard
	## her, and the way the Mixoo-1 slips in to her hatch. Ships hang over the
	## disc, each with a thin line down to her mark on it.
	func _convoy() -> void:
		grows = false
		var goes := Basis(Vector3.UP, deg_to_rad(-104.0))    # (the way they are all headed)
		var her := Transform3D(goes, _up(L, 0.36))
		var from := _v.size()
		_transport()
		_move(from, her)
		_plot(her.origin, 0.20)
		for row: Array in [["munificent", Vector3(-0.74, 0.27, 0.16), 0.52, 4.0], ["munificent", Vector3(0.70, 0.30, 0.02), 0.52, -3.0], ["recusant", Vector3(0.30, 0.55, -0.82), 0.60, 2.0]]:
			ships.append([row[0], Transform3D(goes * Basis(Vector3.UP, deg_to_rad(row[3])), row[1]), row[2]])
			_plot(row[1], 0.085)
		# the frigate's way in: under the bow of the near warship and up to the hatch
		var hatch := her * Vector3(0.0, -0.075, 0.06)
		var way := [Vector3(0.52, 0.13, 1.06), Vector3(0.30, 0.13, 0.76), Vector3(0.10, 0.15, 0.40), Vector3(0.0, 0.19, 0.05), hatch]
		var last: Vector3 = way[0]
		var n := 44
		for i in range(1, n + 1):
			var u := float(i) / n * (way.size() - 1)
			var k := mini(int(u), way.size() - 2)
			var at: Vector3 = (way[k] as Vector3).cubic_interpolate(way[k + 1], way[maxi(k - 1, 0)], way[mini(k + 2, way.size() - 1)], u - k)
			if i % 2 == 0 and i > 6:
				_bar(last, at, 0.006, SIGN)
			last = at
		ships.append(["mixoo", Transform3D(Basis.looking_at((way[1] as Vector3) - (way[0] as Vector3)), way[0]), 0.13])
		_plot(way[0], 0.040)
		_lathe(hatch, [[0.020, 0.0], [0.020, 0.004], [0.030, 0.004], [0.030, 0.0]], 20, SIGN)
		# stars, at every height
		for i in 150:
			var p := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * BriefMap.R
			if p.distance_to(Vector2(-0.45, -1.10)) < 0.35:
				continue
			_star(_up(p, _rng.randf_range(0.02, 0.62)), _rng.randf_range(0.0022, 0.0048))

	## Where a ship is over the disc: a line down to it and a ring round its foot.
	func _plot(at: Vector3, r: float) -> void:
		var foot := Vector3(at.x, 0.006, at.z)
		_bar(foot, at - Vector3(0, 0.03, 0), 0.0024, SIGN)
		_ring(foot, r, 0.005, SIGN, 32)
		_ring(foot, 0.010, 0.004, SIGN, 12)

	func _star(at: Vector3, r: float) -> void:
		_lathe(at, [[0.0, -r], [r, 0.0], [0.0, r]], 4, SIGN)

	## Everything since corner `from` is put somewhere else.
	func _move(from: int, to: Transform3D) -> void:
		for i in range(from, _v.size()):
			_v[i] = to * _v[i]
			_n[i] = to.basis * _n[i]

	## A prison transport, her bow along -z, her middle at the origin, 0.66 long:
	## a wedge of a bridge, a spine with cell blocks slung on both sides of it
	## and a drum of engines.
	func _transport() -> void:
		var along := Basis(Vector3.RIGHT, -PI * 0.5)        # (the lathe's up is her bow)
		# the spine, a beam over it and a keel under it
		_box(Vector3(0, -0.018, 0.02), Vector3(0.040, 0.036, 0.50), 0.0, GREY)
		_box(Vector3(0, 0.022, 0.03), Vector3(0.018, 0.016, 0.44), 0.0, PALE)
		_box(Vector3(0, -0.040, 0.05), Vector3(0.026, 0.020, 0.36), 0.0, LIT)
		# four blocks of cells a side, each in two decks with a rib between them
		for i in 4:
			var z := -0.115 + 0.094 * i
			for s: float in [-1.0, 1.0]:
				_box(Vector3(0.062 * s, -0.040, z), Vector3(0.070, 0.040, 0.076), 0.0, LIT, PALE)
				_box(Vector3(0.058 * s, 0.002, z), Vector3(0.058, 0.032, 0.070), 0.0, LIT, PALE)
				_box(Vector3(0.060 * s, -0.050, z), Vector3(0.050, 0.010, 0.060), 0.0, GREY)
				_box(Vector3(0.056 * s, 0.034, z), Vector3(0.026, 0.008, 0.040), 0.0, PALE)
			_box(Vector3(0, -0.046, z + 0.047), Vector3(0.170, 0.088, 0.008), 0.0, PALE)
		# the neck, and the bridge: a flat wedge with a tower of windows on it
		_lathe(Vector3(0, 0.0, -0.165), [[0.034, 0.0, GREY], [0.030, 0.045, PALE], [0.046, 0.055, GREY]], 8, PALE, 0.39, along)
		var bow := [Vector3(-0.062, -0.022, -0.215), Vector3(0.062, -0.022, -0.215), Vector3(0.020, -0.014, -0.335), Vector3(-0.020, -0.014, -0.335),
			Vector3(-0.056, 0.026, -0.215), Vector3(0.056, 0.026, -0.215), Vector3(0.016, 0.004, -0.335), Vector3(-0.016, 0.004, -0.335)]
		_quad(bow[0], bow[3], bow[2], bow[1], GREY)
		_quad(bow[4], bow[5], bow[6], bow[7], PALE)
		_quad(bow[1], bow[2], bow[6], bow[5], LIT)
		_quad(bow[3], bow[0], bow[4], bow[7], LIT)
		_quad(bow[2], bow[3], bow[7], bow[6], PALE)
		_quad(bow[0], bow[1], bow[5], bow[4], GREY)
		_box(Vector3(0, 0.018, -0.228), Vector3(0.054, 0.034, 0.030), 0.0, LIT, PALE)
		_box(Vector3(0, 0.052, -0.230), Vector3(0.084, 0.012, 0.022), 0.0, LIT, PALE)
		_bar(Vector3(0.018, 0.062, -0.226), Vector3(0.018, 0.110, -0.222), 0.003, PALE)
		_bar(Vector3(-0.022, 0.062, -0.226), Vector3(-0.022, 0.092, -0.222), 0.003, PALE)
		# the engines: a drum, and four nozzles on struts round it
		_lathe(Vector3(0, -0.002, 0.330), [[0.030, 0.0, DIM], [0.052, 0.010, GREY], [0.056, 0.050, PALE], [0.044, 0.062, GREY], [0.040, 0.078, PALE]], 14, PALE, 0.0, along)
		for i in 4:
			var a := PI * 0.25 + PI * 0.5 * i
			var at := Vector3(sin(a) * 0.082, cos(a) * 0.060, 0.345)
			_lathe(at, [[0.014, -0.006, SIGN], [0.024, -0.008, GREY], [0.027, 0.020, PALE], [0.020, 0.070, GREY], [0.0, 0.088, PALE]], 12, PALE, 0.0, along)
			_bar(at + Vector3(0, 0, -0.030), Vector3(at.x * 0.45, at.y * 0.45, 0.300), 0.012, GREY)

	func _tank(at: Vector2, goes: Vector2) -> void:
		var way := goes.normalized()
		var yaw := -way.angle()
		for side: float in [-1.0, 1.0]:
			_box(_up(at + way.orthogonal() * 0.040 * side, 0.008), Vector3(0.150, 0.032, 0.022), yaw, SIGN)
		_box(_up(at, 0.026), Vector3(0.130, 0.026, 0.066), yaw, PALE, SIGN)
		_box(_up(at - way * 0.012, 0.052), Vector3(0.062, 0.030, 0.050), yaw, SIGN)
		_bar(_up(at + way * 0.018, 0.068), _up(at + way * 0.125, 0.076), 0.012, SIGN)
		_bare_line(at, at, 0.11)

	## How high a hanging bridge's cable is along it (0-1): up to one pylon at a
	## quarter of the way, down to the middle and up to the other.
	static func _hangs(u: float) -> float:
		var k := absf(u - 0.5) * 2.0
		return pow(k / 0.5, 1.6) if k <= 0.5 else pow((1.0 - k) / 0.5, 1.25)

	## How far a place is from what was built (below 0: in the middle of it).
	func _free(p: Vector2) -> float:
		var d := 9.0
		for b: Array in _bare:
			var a: Vector2 = b[0]
			var ab := (b[1] as Vector2) - a
			var u := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
			d = minf(d, p.distance_to(a + ab * u) - float(b[2]))
		return d

	# --------------------------------------------------------------- growths

	## One plant, a unit high: thin arms out of one foot, bent outwards and up
	## again, each of its own length.
	func _plant(arms: int, steps: int, lean: float, thick: float, r: RandomNumberGenerator) -> ArrayMesh:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in arms:
			var a := TAU * (i + r.randf_range(-0.3, 0.3)) / arms
			var out := Vector3(sin(a), 0, cos(a))
			var high := r.randf_range(0.55, 1.0) if i > 0 else 1.0
			var lean_ := lean * r.randf_range(0.5, 1.15) * (0.35 if i == 0 else 1.0)
			var twist := r.randf_range(-0.10, 0.10)
			var side := out.cross(Vector3.UP)
			var id := r.randf()
			var last: Array = []
			for k in steps + 1:
				var u := float(k) / steps
				# (out first, then up, the tip a little back in)
				var at := out * (0.04 + lean_ * (sin(u * PI * 0.60) - 0.22 * u * u) + 0.035 * sin(u * 9.0 + a * 3.0) * u) + side * (twist * sin(u * PI) + 0.04 * sin(u * 8.0 + a * 5.0) * u) + Vector3(0, high * (0.25 * u + 0.75 * pow(u, 1.45)), 0)
				var w := thick * lerpf(1.0, 0.13, pow(u, 0.62)) * (0.0 if k == steps else 1.0)
				var ring: Array = []
				for q in 3:
					var b := TAU * q / 3.0 + a
					var d := out * cos(b) + side * sin(b)
					ring.append([at + d * w, d, Vector2(id, u * high)])
				if k > 0:
					for q in 3:
						var p0: Array = last[q]
						var p1: Array = last[(q + 1) % 3]
						var p2: Array = ring[(q + 1) % 3]
						var p3: Array = ring[q]
						for c: Array in ([p0, p1, p2, p0, p2, p3] if k < steps else [p0, p1, p3]):
							v.append(c[0])
							n.append(c[1])
							uv.append(c[2])
				last = ring
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m

	## [mesh, places] for each of the three sizes. A plant's own four numbers:
	## how violet, how bright, its own count, how high it is.
	func fields() -> Array:
		var r := RandomNumberGenerator.new()
		r.seed = 4112 + _lot
		var clumps := FastNoiseLite.new()
		clumps.seed = 11 + _lot
		clumps.frequency = 2.2
		clumps.fractal_octaves = 2
		var tint := FastNoiseLite.new()
		tint.seed = 5 + _lot
		tint.frequency = 1.7
		var stands := FastNoiseLite.new()
		stands.seed = 23 + _lot
		stands.frequency = 1.3
		var tall: Array = []
		var bush: Array = []
		var low: Array = []
		var step := 0.040
		var n := int(BriefMap.R / step)
		for ix in range(-n, n + 1):
			for iz in range(-n, n + 1):
				var p := (Vector2(ix, iz) + Vector2(r.randf_range(-0.48, 0.48), r.randf_range(-0.48, 0.48))) * step
				var rim := BriefMap.R - 0.02 - p.length()
				var free := _free(p)
				var here := clumps.get_noise_2d(p.x, p.y) * 1.45 + 0.07
				var luck := r.randf()
				var big := r.randf()
				if rim < 0.0 or free < 0.0 or here < 0.0 or luck > _wood * (0.14 + here * 1.25):
					continue
				var violet := clampf(0.34 + tint.get_noise_2d(p.x, p.y) * 1.4 + r.randf_range(-0.2, 0.2), 0.0, 1.0)
				var h := 0.0
				var into: Array
				if big > 0.90 - 0.3 * smoothstep(0.35, 0.1, here) and free > 0.03:
					h = r.randf_range(0.090, 0.200)
					into = tall
				elif big > 0.50:
					h = r.randf_range(0.045, 0.090) * (1.0 + here * 0.6)
					into = bush
				else:
					h = r.randf_range(0.018, 0.034)
					into = low
				h *= (smoothstep(-0.01, 0.05, free) * 0.4 + 0.6) * clampf(1.0 + stands.get_noise_2d(p.x, p.y) * 1.1, 0.6, 1.4)
				var wide := h * r.randf_range(0.85, 1.25) if into != low else h * r.randf_range(1.2, 1.8)
				var at := Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.14, 0.14)) * Basis.from_scale(Vector3(wide, h, wide)), Vector3(p.x, 0.0, p.y))
				into.append({"at": at, "own": Color(violet, r.randf_range(0.65, 1.15), r.randf(), h)})
		return [[_plant(6, 7, 0.80, 0.092, r), tall], [_plant(6, 5, 0.80, 0.115, r), bush], [_plant(4, 2, 0.70, 0.260, r), low]]


## ================================================================ the shaders

## What all of the picture has in common: lines across the screen that crawl
## up, the white bar, the rows that slip, and how far out it is drawn.
const COMMON := "
uniform float clock = 0.0;
uniform vec3 mid = vec3(0.0);          // the disc's middle in the world
uniform float front = 2.0;             // how far out from it the picture is drawn
uniform float high = 1.0;              // how far it has risen
uniform float power = 1.0;
uniform vec2 tear = vec2(0.0);         // how far rows slip (metres), and which
uniform vec2 bar = vec2(9.0, 0.0);     // the white bar: where (widths under the middle), how strong
uniform float rim = 1.1;               // where it ends
uniform float solid = 1.0;             // how much of what is behind it it hides
uniform float violet_ = 1.0;
float hash1(float k) { return fract(sin(k * 91.17) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise2(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y); }
// how far a row at height y slips
float slip(float y) {
	float row = floor(y * 46.0);
	return (hash2(vec2(row, tear.y)) - 0.5) * 2.0 * tear.x * step(0.45, hash2(vec2(tear.y, row + 3.0)));
}
// the lines across the screen: 0 between them, 1 on them
float lines(float y, float wide) {
	float n = 196.0;
	float w = smoothstep(2.2, 4.2, wide / n);
	float s = 0.5 + 0.5 * cos(6.28318 * (y * n + clock * 1.6));
	return mix(0.5, smoothstep(0.16, 0.80, s), w);
}
float bar_at(float y) {
	float d = abs(y - bar.x) / (0.0044 * max(1.0, bar.y));
	float b = bar.y * (1.0 - smoothstep(0.70, 1.25, d)) + min(bar.y, 1.0) * 0.20 * exp(-d * 0.55);
	// a strong one trails a thinner one over it
	float up = abs(y - bar.x + 0.0205) / 0.0024;
	return b + step(1.01, bar.y) * (1.0 - smoothstep(0.6, 1.4, up)) * 0.85;
}
"

## What was built there, and (GROWS) what grows there.
const HOLO := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_always, skip_vertex_transform, shadows_disabled, fog_disabled;
//PASS
" + COMMON + "
varying vec3 at;             // from the disc's middle
varying vec3 way;            // the surface's own way, in the world
varying vec4 own;
#ifdef SHIP
uniform sampler2D skin : source_color, hint_default_white, repeat_enable;
uniform float skinned = 0.0;
#endif

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w - mid;
	float r = length(at.xz);
	at.y *= high * smoothstep(front, front - 0.30, r);
#ifdef GROWS
	own = INSTANCE_CUSTOM;
	float sway = UV.y * UV.y * own.w * 0.10;
	at.x += sway * sin(clock * 1.1 + own.z * 6.28 + UV.x * 3.0);
	at.z += sway * cos(clock * 0.9 + own.z * 9.1 + UV.x * 5.0);
#elif defined(SHIP)
	own = vec4(0.72, 0.0, 0.0, 1.0);
#else
	own = COLOR;
#endif
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = (VIEW_MATRIX * vec4(at + mid, 1.0)).xyz;
	if (tear.x > 0.0) { v.x += slip(at.y + at.z * 0.4); }
	VERTEX = v;
	NORMAL = mat3(VIEW_MATRIX) * way;
}

void fragment() {
	float r = length(at.xz);
	float shown = (1.0 - smoothstep(front - 0.10, front, r)) * (1.0 - smoothstep(rim - 0.06, rim + 0.02, r));
	if (shown < 0.01) { discard; }
#ifdef ONLY_NEAR
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
#else
	float y = (SCREEN_UV.y - 0.5) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	float ln = lines(y, VIEWPORT_SIZE.x);
	vec3 n = normalize(way);
	vec3 to = normalize(CAMERA_POSITION_WORLD - (at + mid));
	if (dot(n, to) < 0.0) { n = -n; }
	float lit = clamp(dot(n, normalize(vec3(-0.80, 0.42, 0.36))) * 0.62 + 0.38, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(n, to), 0.0, 1.0), 3.0);
	vec3 deep = vec3(0.006, 0.030, 0.150);
	vec3 blue = vec3(0.100, 0.290, 0.520);
	vec3 pale = vec3(0.600, 0.840, 0.920);
	vec3 violet = vec3(0.190, 0.140, 0.440);
	vec3 col;
	float hold;
#ifdef GROWS
	float u = UV.y;
	float tip = smoothstep(0.30, 1.0, u);
	float v = own.x * violet_;
	vec3 root = mix(blue * 0.55, violet, v);
	root = mix(root, vec3(0.42, 0.07, 0.34), step(0.88, fract(own.z * 7.3)) * 0.7 * violet_);
	col = mix(root, blue * 1.45, smoothstep(0.15, 0.85, u)) * (0.36 + 0.78 * lit);
	col += pale * tip * tip * (0.34 + 0.50 * lit);
	col = mix(col, col * vec3(1.25, 0.86, 1.12), v);
	col += mix(blue, violet, v) * edge * 0.35;
	col *= own.y * (0.86 + 0.14 * sin(clock * 2.1 + own.z * 40.0));
	hold = 0.62 - 0.22 * tip;
#else
	vec4 mine = own;
#ifdef SHIP
	float paint = dot(texture(skin, UV).rgb, vec3(0.34));
	mine.r = mix(0.72, 0.35 + 0.85 * smoothstep(0.02, 0.55, paint), skinned);
#endif
	col = mix(deep, blue, smoothstep(0.05, 0.62, lit)) + pale * smoothstep(0.45, 1.0, lit) * 0.95;
	col = mix(col * 0.55, col, smoothstep(0.1, 1.0, mine.r)) * (0.35 + 0.75 * mine.r);
	col = mix(col, col * vec3(0.9, 0.7, 1.5), mine.g);
	// its edges are drawn
	vec2 e = min(UV, UV2 - UV);          // (a ship has no second pair: below 0, and no edges)
	float near = 1.0 - smoothstep(0.0, max(0.0022, fwidth(UV.x) + fwidth(UV.y)), min(e.x, e.y));
	col += mix(blue, pale, 0.35) * near * 0.42 * step(0.02, min(UV2.x, UV2.y));
	col += blue * edge * 0.9;
	// rows of lit windows
	vec2 q = UV * vec2(95.0, 80.0);
	float w = step(0.30, fract(q.x)) * step(0.42, fract(q.y)) * step(0.52, hash2(floor(q) + floor(UV2 * 700.0)));
	w *= mine.b * (1.0 - smoothstep(0.5, 1.4, fwidth(q.y))) * step(0.004, e.y);
	col += mix(vec3(0.20, 0.95, 0.85), pale, 0.45) * w * 0.95;
	hold = 0.66;
	if (mine.a < 0.5) {
		float beat = 0.55 + 0.45 * sin(clock * 5.2 - at.y * 16.0 - r * 3.0);
		col = mix(pale, vec3(0.7, 0.9, 1.0), 0.3) * (0.30 + 0.70 * beat);
		hold = 0.25;
	}
#endif
	col *= mix(0.64, 1.20, ln) * power;
	hold *= mix(0.72, 1.0, ln) * solid;
#ifndef GROWS
	hold = mix(hold, min(1.0, hold * 2.2), step(0.5, mine.a) * smoothstep(0.2, 0.55, mine.r));
#endif
	col *= 0.92 + 0.16 * hash2(floor(FRAGCOORD.xy * 0.5) + floor(clock * 24.0));
	float b = bar_at(y);
	col = mix(col, vec3(0.86, 0.95, 1.06) * mix(1.0, 2.6, clamp(bar.y - 1.0, 0.0, 1.0)), min(b, 1.0) * 0.92);
	hold = max(hold, min(1.0, b * 0.85));
	// the rim of what is drawn so far burns brighter
	col += pale * smoothstep(front - 0.22, front - 0.05, r) * step(front, rim + 0.25) * 0.45;
	ALBEDO = col * shown;
	ALPHA = clamp(hold * shown, 0.0, 1.0);
#endif
}
"

## The disc it stands on: ground with lines of height on it, dark water, range
## rings and marks round the rim.
const DISC := "
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
" + COMMON + "
varying vec3 at;
varying vec2 own;
uniform float ground = 1.0;            // 0: open space, only the rings and the marks
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - mid;
	own = VERTEX.xz;
}
void fragment() {
	float r = length(at.xz);
	float y = (SCREEN_UV.y - 0.5) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 p = own;
	p.x += slip(at.z * 0.7) * 0.6;
	float aa = fwidth(r) + 0.0005;
	float shown = (1.0 - smoothstep(front - 0.12, front, r)) * (1.0 - smoothstep(rim - aa, rim + aa, r));
	if (shown < 0.005) { discard; }
	float ln = lines(y, VIEWPORT_SIZE.x);
	float land = noise2(p * 3.1 + 7.0) * 0.62 + noise2(p * 7.3 + 2.0) * 0.27 + noise2(p * 17.0) * 0.11;
	vec3 deep = vec3(0.008, 0.060, 0.160);
	vec3 blue = vec3(0.085, 0.260, 0.440);
	vec3 pale = vec3(0.320, 0.690, 0.880);
	vec3 col = mix(deep, blue, smoothstep(0.34, 0.66, land));
	col = mix(col, vec3(0.110, 0.080, 0.360), 0.45 * violet_ * smoothstep(0.55, 0.75, noise2(p * 2.3 + 31.0)));
	// (without its colours it is an even veil)
	col = mix(mix(vec3(0.020, 0.130, 0.270), vec3(0.030, 0.330, 0.430), smoothstep(0.50, 1.0, r / rim)), col, (0.20 + 0.80 * violet_) * ground);
	// lines of height
	float k = land * 13.0;
	float kk = fwidth(k);
	float c = 1.0 - smoothstep(kk * 0.6, kk * 1.7, abs(fract(k) - 0.5));
	col += blue * c * 0.55 * ground * (1.0 - smoothstep(0.25, 0.7, kk));
	// range rings, a cross, and marks round the rim
	float q = r / 0.275;
	float ring = 1.0 - smoothstep(aa * 0.7, aa * 1.6 + 0.0012, abs(fract(q + 0.5) - 0.5) * 0.275);
	vec2 ax = abs(own);
	float cross_ = 1.0 - smoothstep(0.0008, 0.0026 + aa * 0.5, min(ax.x, ax.y));
	col += pale * (ring * 0.20 * step(0.1, r) + cross_ * 0.10);
	float turn = atan(own.y, own.x) / 6.28318;
	float tick = step(0.86, fract(turn * 72.0 + 0.07)) * smoothstep(rim - 0.050, rim - 0.046, r);
	float bigt = step(0.94, fract(turn * 12.0 + 0.03)) * smoothstep(rim - 0.085, rim - 0.081, r);
	col += pale * max(tick, bigt) * 0.45;
	col += pale * smoothstep(rim - 0.014, rim - 0.006, r) * mix(0.75, 0.32, violet_);
	col *= mix(0.55, 1.30, ln) * power * mix(0.35, 0.95, solid);
	col *= 0.90 + 0.20 * hash2(floor(FRAGCOORD.xy * 0.5) + floor(clock * 24.0));
	float hold = mix(0.34, 0.62, ln) * solid;
	float b = bar_at(y);
	col = mix(col, vec3(0.80, 0.92, 1.05) * mix(1.0, 2.6, clamp(bar.y - 1.0, 0.0, 1.0)), min(b, 1.0) * 0.9);
	hold = max(hold, min(1.0, b * 0.8));
	col += pale * smoothstep(front - 0.30, front - 0.06, r) * step(front, rim + 0.25) * 0.55;
	ALBEDO = col * shown;
	ALPHA = hold * shown;
}
"

## The glow over the thickets: soft round puffs that face the camera.
const HAZE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
" + COMMON + "
varying vec3 tint;
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float r = length(w.xz - mid.xz);
	float shown = (1.0 - smoothstep(front - 0.10, front, r)) * (1.0 - smoothstep(rim - 0.16, rim - 0.05, r));
	vec3 v = (VIEW_MATRIX * vec4(w + vec3(0.0, 0.055 * high, 0.0), 1.0)).xyz;
	v += normalize(-v) * 0.05 + vec3(VERTEX.xy * INSTANCE_CUSTOM.y * vec2(1.5, 1.0), 0.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	tint = mix(vec3(0.050, 0.190, 0.340), vec3(0.150, 0.120, 0.320), INSTANCE_CUSTOM.x * 0.8 * violet_) * INSTANCE_CUSTOM.z * shown * power;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = max(0.0, 1.0 - dot(p, p));
	float y = (SCREEN_UV.y - 0.5) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	ALBEDO = tint * a * a * (0.17 + 0.55 * clamp(1.0 - high, 0.0, 1.0)) * mix(0.75, 1.2, lines(y, VIEWPORT_SIZE.x));
}
"

## The shield over the gun: a skin of light, thin where it is looked through and
## bright round its outline, with a net on it.
const SHIELD := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
" + COMMON + "
varying vec3 at;
varying vec3 way;
varying vec3 own;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w - mid;
	own = VERTEX;
	at.y *= high * smoothstep(front, front - 0.30, length(at.xz));
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = (VIEW_MATRIX * vec4(at + mid, 1.0)).xyz;
	if (tear.x > 0.0) { v.x += slip(at.y + at.z * 0.4); }
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
float line(float k, float wide) {
	float f = fwidth(k);
	float d = abs(fract(k + 0.5) - 0.5);
	return (1.0 - smoothstep(wide, wide + f * 1.2, d)) * (1.0 - smoothstep(0.20, 0.55, f));
}
void fragment() {
	float r = length(at.xz);
	float shown = (1.0 - smoothstep(front - 0.10, front, r)) * (1.0 - smoothstep(rim - 0.06, rim + 0.02, r));
	float y = (SCREEN_UV.y - 0.5) * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec3 to = normalize(CAMERA_POSITION_WORLD - (at + mid));
	float faces = abs(dot(normalize(way), to));
	float outline = pow(1.0 - faces, 3.0);
	float up = clamp(own.y / 0.40, 0.0, 1.0);
	float turn = atan(own.z, own.x) / 6.28318;
	float a = asin(clamp(up, 0.0, 1.0)) / 1.5708;
	float net = max(line(turn * 24.0, 0.030) * smoothstep(0.98, 0.80, a), line(a * 6.0, 0.035));
	// a slow wave goes up over it
	float wave = pow(0.5 + 0.5 * sin(clock * 2.2 - a * 9.0), 4.0);
	vec3 col = vec3(0.030, 0.120, 0.230) * (0.55 + 0.6 * wave) + vec3(0.100, 0.420, 0.620) * net * (0.45 + 0.75 * wave) + vec3(0.150, 0.520, 0.720) * outline;
	col += vec3(0.20, 0.60, 0.78) * smoothstep(0.045, 0.0, a) * 0.8;
	col *= mix(0.55, 1.25, lines(y, VIEWPORT_SIZE.x)) * power * (FRONT_FACING ? 1.0 : 0.55);
	ALBEDO = col * shown;
}
"

## The picture torn into flat streaks, for the blink in which it comes or goes.
const STREAK := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strong = 0.0;
" + COMMON + "
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz + vec3(0.0, 0.02, 0.0);
	vec3 v = (VIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(VERTEX.x * 3.6, VERTEX.y * 0.95, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float k = tear.y;
	float s = noise2(vec2(p.x * 0.7 + k * 3.7, p.y * 5.0 + k)) * 0.62 + noise2(vec2(p.x * 1.4 - k, p.y * 27.0 - k * 2.3)) * 0.38;
	s = smoothstep(0.34, 0.85, s);
	float a = pow(max(0.0, 1.0 - p.x * p.x), 1.4) * pow(max(0.0, 1.0 - p.y * p.y), 1.6);
	ALBEDO = mix(vec3(0.03, 0.16, 0.46), vec3(0.30, 0.62, 0.92), s) * (0.18 + s) * a * strong * 1.15;
}
"

## The light in the air between the eye and the map. How much of a ray lies in
## the cone is worked out, not stepped through: the angle at the eye runs evenly
## along it, so the cone cuts a plain stretch out of that angle.
const CONE_COMMON := "
uniform vec3 eye = vec3(0.0);
uniform vec3 way = vec3(0.0, 0.0, -1.0);
uniform float reach = 4.7;
uniform float strong = 1.0;
uniform float HALF = 0.6283;            // from its middle to its edge
"

const CONE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
" + COMMON + CONE_COMMON + "
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float asinh_(float x) { return log(x + sqrt(x * x + 1.0)); }
float streaks(vec3 d, vec3 a, vec3 b) {
	// (which way from the eye, seen along the cone)
	float c = dot(d, way);
	vec2 q = vec2(dot(d, a), dot(d, b)) / max(c, 0.2);
	float turn = atan(q.y, q.x);
	float f = noise2(vec2(turn * 9.0, 3.0 + clock * 0.35)) * 0.5 + noise2(vec2(turn * 31.0, length(q) * 4.0 - clock * 0.6)) * 0.5;
	return f;
}
void fragment() {
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 d = normalize(wp - o);
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, z) * 2.0 - 1.0, 1.0);
	float seen = length(v.xyz / v.w);
	// the ray's nearest place to the eye, and the stretch of it within reach
	float tc = dot(eye - o, d);
	vec3 near = o + d * tc - eye;
	float h = max(length(near), 0.004);
	float len = reach;
	if (h >= len) { discard; }
	float w = sqrt(len * len - h * h);
	float ta = max(-tc, -w);
	float tb = min(seen - tc, w);
	if (tb <= ta) { discard; }
	float a0 = atan(ta / h);
	float a1 = atan(tb / h);
	vec3 up = near / h;
	float A = dot(up, way);
	float B = dot(d, way);
	float M = sqrt(A * A + B * B);
	float phi = atan(B, A);
	vec3 sx = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	vec3 sy = cross(sx, way);
	float sum = 0.0;
	float mid_ = 0.0;
	for (int i = 0; i < 5; i++) {
		// (five cones one in the other, for a soft edge)
		float c = cos(HALF * (0.90 + 0.045 * float(i))) / M;
		if (c >= 1.0) { continue; }
		float wide = acos(max(c, -1.0));
		float f = max(a0, phi - wide);
		float g = min(a1, phi + wide);
		if (g <= f) { continue; }
		float tf = tan(f) * h;
		float tg = tan(g) * h;
		// thick at the eye, thinner and thinner, and nothing at the end of its reach
		sum += (g - f) / h * 0.030 + (asinh_(tg / h) - asinh_(tf / h)) - (tg - tf) / len;
		mid_ = (f + g) * 0.5;
	}
	if (sum <= 0.0) { discard; }
	sum /= 5.0;
	vec3 to = up * cos(mid_) + d * sin(mid_);
	float s = 0.72 + 0.56 * streaks(to, sx, sy);
	// where the picture catches the light the cone is a little brighter
	vec3 col = mix(vec3(0.078, 0.118, 0.158), vec3(0.300, 0.420, 0.450), smoothstep(0.8, 6.0, sum));
	col *= sum * s * strong * 1.6;
	float grain = 0.94 + 0.12 * hash2(floor(FRAGCOORD.xy) + floor(clock * 24.0));
	ALBEDO = min(col * grain, vec3(0.75, 1.15, 1.35));
}
"

## The blue on the deck: inside the cone, and under the disc.
const POOL := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float under = 1.0;
" + COMMON + CONE_COMMON + "
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = wp - eye;
	float far = length(d);
	float in_ = smoothstep(cos(HALF * 1.10), cos(HALF * 0.93), dot(d / far, way));
	float a = in_ * strong * 3.0 / (0.6 + far * far * 0.36);
	float r = length(wp.xz - mid.xz) / rim;
	a += under * 0.10 * exp(-r * r * 1.6);
	a *= smoothstep(3.4, 2.0, length(wp.xz)) * step(far, reach);
	ALBEDO = vec3(0.055, 0.180, 0.430) * a * (0.96 + 0.08 * hash2(floor(FRAGCOORD.xy)));
}
"

## Dust that drifts through the cone.
const DUST := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
" + COMMON + CONE_COMMON + "
varying float glow_;
void vertex() {
	vec4 k = INSTANCE_CUSTOM;
	vec3 sx = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	vec3 sy = cross(sx, way);
	float far = 0.25 + 2.6 * fract(k.x + clock * 0.006 * (k.w - 0.3));
	float turn = k.y * 6.28318 + clock * 0.05 * (k.z - 0.5);
	float off = sqrt(k.z) * 0.86 * tan(HALF) * far;
	vec3 p = eye + way * far + sx * cos(turn) * off + sy * sin(turn) * off;
	p += vec3(sin(clock * 0.5 + k.w * 20.0), sin(clock * 0.37 + k.x * 30.0) - 0.4 * fract(clock * 0.03 + k.y), cos(clock * 0.43 + k.z * 25.0)) * 0.05;
	float size = mix(0.0030, 0.0075, k.w * k.w);
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	v.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	glow_ = strong * step(far, reach) * (0.35 + 0.65 * sin(clock * (0.8 + k.x) + k.y * 40.0) * sin(clock * 0.31 + k.z * 9.0)) / (0.6 + far);
	UV = UV * 2.0 - 1.0;
}
void fragment() {
	ALBEDO = vec3(0.45, 0.75, 0.95) * max(glow_, 0.0) * (1.0 - smoothstep(0.1, 1.0, length(UV)));
}
"

## The projector's eye: a hot spot with a soft glow and a flat streak.
const FLARE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strong = 1.0;
void vertex() {
	vec3 v = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	v += normalize(-v) * 0.05;
	v.xy += VERTEX.xy * 0.62;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float edge = smoothstep(1.0, 0.4, r);
	float g = 0.0018 / (r * r + 0.0014) + 0.050 / (r + 0.10) * 0.55 + 0.0016 / (abs(p.y) + 0.010) * pow(max(0.0, 1.0 - abs(p.x)), 4.0);
	ALBEDO = (vec3(0.28, 0.62, 0.95) * g + vec3(0.6, 0.8, 0.9) * smoothstep(0.055, 0.0, r)) * edge * strong;
}
"

## The droid that rolls past: a grey one with a dark dome, whatever its paint.
## Little reaches it: some light from ahead of it, where the hall is lit, and a
## touch from above.
const PLAIN_DROID := "
shader_type spatial;
render_mode ambient_light_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform float lit = 1.0;
varying float up;
void vertex() { up = VERTEX.y * 0.966 - VERTEX.z * 0.259; }
void fragment() {
	vec3 c = texture(skin, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	float trim = smoothstep(0.25, 0.5, l);
	vec3 body = mix(vec3(0.34, 0.35, 0.37) * (0.7 + l), vec3(0.16, 0.19, 0.24), trim);
	vec3 dome = mix(vec3(0.060, 0.064, 0.076), vec3(0.30, 0.32, 0.34), trim);
	vec3 all = mix(body, dome, step(0.71, up));
	ALBEDO = all * 0.55;
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float ahead = max(0.0, dot(n, normalize(vec3(-0.88, 0.38, 0.28))));
	float top = max(0.0, n.y);
	EMISSION = all * (vec3(0.020, 0.021, 0.024) + (vec3(1.060, 1.050, 1.020) * ahead * ahead + vec3(0.200, 0.207, 0.220) * top) * lit);
	NORMAL_MAP = texture(bumps, UV).rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	METALLIC = 0.0;
}
"

## The dark patch on the deck under it.
const SHADE := "
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	float r = length(at * vec2(1.25, 0.95));
	ALBEDO = vec3(0.0);
	ALPHA = 0.80 * smoothstep(0.62, 0.12, r);
}
"
