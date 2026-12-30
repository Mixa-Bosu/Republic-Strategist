class_name RangeHands
extends Node3D
## What you see of yourself in a lane of the firing range: your arms and the gun
## in them. This node is your eye, looking along its -z (PlayerRange puts it
## there every frame); all else hangs in front of it. The arms are your own
## figure's (LiveLooks.you) with the rest of him left out, and his hands are laid
## on the gun wherever it goes.
##
## Nothing here is a clip: the gun hangs in springs. Turn, and it comes after
## you; fire, and it's thrown back; load it, and it goes over on its side for
## your other hand to get at it.

signal loaded                    ## there's a full cell in it again
signal swapped                   ## the other gun is up

const LAYER := 9
## His feet from your eyes: a hand further on than a man stands, so his arms reach.
const NECK := Vector3(0.0, -1.50, -0.05)

## Every gun you can shoot here. In its own space (barrel along -z, top +y,
## your right +x): `grip` and `r`, the hand on that; `l`, the hand under it;
## `muzzle`; `pack`, the box its power pack lies in and `out`, the way that
## comes off. Before your eyes: `at`, where the grip is, and `turn` (degrees: nose up,
## nose to the left, rolled to the left); `near` and `near_turn` the same while you look closer.
## `kick`: how far a shot throws it (metres back, degrees up). `heft`: how
## slowly it comes after you. `last`: how far your little finger curls, where
## the grip is too thick to go round. `flash`: how much bigger its light is, to
## show round thick barrels.
const GUNS := {
	"dc15s": {"at": Vector3(0.156, -0.238, -0.45), "turn": Vector3(3, 6, 7), "near": Vector3(0.012, -0.215, -0.47), "near_turn": Vector3(1.0, 0.4, 0),
		"kick": Vector2(0.034, 3.4), "heft": 1.0, "muzzle": Vector3(0.0, 0.047, -0.35),
		"pack": AABB(Vector3(0.031, 0.0, -0.01), Vector3(0.10, 0.09, 0.09)), "out": Vector3(1, 0, 0),
		"r": {"fingers": Vector3(0.0, -0.3, -0.954), "palm": Vector3(-1, 0, 0), "elbow": Vector3(0.75, -0.62, 0.35), "curl": 0.95},
		"l": {"at": Vector3(0.0, -0.012, -0.168), "fingers": Vector3(0.80, 0.05, -0.60), "palm": Vector3(0.25, 0.97, 0), "elbow": Vector3(-0.30, -0.95, 0.25), "curl": 0.8}},
	"dc15a": {"at": Vector3(0.150, -0.225, -0.36), "turn": Vector3(2.5, 5, 6), "near": Vector3(0.010, -0.185, -0.38), "near_turn": Vector3(0.6, 0.3, 0),
		"kick": Vector2(0.050, 4.6), "heft": 1.35, "muzzle": Vector3(0.0, 0.038, -0.88),
		"pack": AABB(Vector3(0.031, 0.0, -0.12), Vector3(0.12, 0.09, 0.14)), "out": Vector3(1, 0, 0),
		"r": {"fingers": Vector3(0.0, -0.3, -0.954), "palm": Vector3(-1, 0, 0), "elbow": Vector3(0.75, -0.62, 0.35), "curl": 1.0},
		"l": {"at": Vector3(0.0, 0.002, -0.150), "fingers": Vector3(0.80, 0.05, -0.60), "palm": Vector3(0.10, 0.99, 0), "elbow": Vector3(-0.30, -0.95, 0.25), "curl": 0.75}},
	"e5": {"at": Vector3(0.165, -0.275, -0.47), "turn": Vector3(5, 7, 4), "near": Vector3(0.010, -0.245, -0.46), "near_turn": Vector3(1.0, 0.3, 0),
		"kick": Vector2(0.040, 4.8), "heft": 1.0, "muzzle": Vector3(0.0, 0.002, -0.42),
		"pack": AABB(Vector3(-0.12, -0.05, -0.05), Vector3(0.068, 0.14, 0.13)), "out": Vector3(-1, 0, 0),
		"r": {"fingers": Vector3(0.0, -0.26, -0.966), "palm": Vector3(-1, 0, 0), "elbow": Vector3(0.75, -0.62, 0.35), "curl": 0.95, "last": 0.2},
		"l": {"at": Vector3(0.0, -0.066, -0.275), "fingers": Vector3(0.78, 0.10, -0.62), "palm": Vector3(0.05, 1.0, 0), "elbow": Vector3(-0.30, -0.95, 0.25), "curl": 0.55}},
	"dc17": {"at": Vector3(0.095, -0.185, -0.50), "turn": Vector3(2, 3, 2), "near": Vector3(0.0, -0.135, -0.52), "near_turn": Vector3(0.5, 0, 0),
		"kick": Vector2(0.026, 6.5), "heft": 0.7, "muzzle": Vector3(0.0, 0.022, -0.166),
		"pack": AABB(Vector3(-0.03, -0.12, 0.03), Vector3(0.06, 0.036, 0.09)), "out": Vector3(0, -0.94, 0.34),
		"r": {"fingers": Vector3(0.0, -0.36, -0.93), "palm": Vector3(-1, 0, 0), "elbow": Vector3(0.65, -0.75, 0.1), "curl": 1.0},
		"l": {"at": Vector3(-0.024, -0.056, 0.034), "fingers": Vector3(0.42, -0.2, -0.88), "palm": Vector3(0.9, 0.15, 0.42), "elbow": Vector3(-0.6, -0.85, 0.05), "curl": 0.72}},
	"z6": {"at": Vector3(0.200, -0.360, -0.10), "turn": Vector3(5, 5, 0), "near": Vector3(0.14, -0.33, -0.12), "near_turn": Vector3(3.5, 3, 0),
		"kick": Vector2(0.016, 0.7), "heft": 1.9, "muzzle": Vector3(0.0, 0.0, -0.80), "flash": 1.75,
		"r": {"fingers": Vector3(0.08, 0.06, -1.0), "palm": Vector3(-1.0, 0.06, -0.08), "elbow": Vector3(0.6, -0.4, 0.7), "curl": 1.0},
		"l": {"at": Vector3(-0.05, 0.166, -0.012), "fingers": Vector3(0.41, -0.32, -0.86), "palm": Vector3(0.0, -0.94, 0.35), "elbow": Vector3(-0.8, -0.55, 0.1), "curl": 1.0}},
}
## Your left shoulder before your eyes: lower than it is, or you'd see the end of your sleeve.
const SHOULDER := Vector3(-0.16, -0.40, -0.25)
const CUFF := 0.004              # where a cuff starts, from the wrist
const DOWN := Vector3(-0.06, -0.55, 0.10)            # a gun that's put away, from where you hold it
## How you have it while you walk about in there: before your eyes as `at` and
## `turn` are, muzzle down and across you. (The view is wider then than in a
## lane, so it lies further down than it looks.)
const CARRY := {
	"dc15s": [Vector3(0.150, -0.270, -0.405), Vector3(-27.0, 30.0, 16.0)],
	"dc15a": [Vector3(0.165, -0.284, -0.345), Vector3(-27.0, 32.0, 16.0)],
	"e5": [Vector3(0.150, -0.322, -0.405), Vector3(-25.0, 30.0, 13.0)],
	"dc17": [Vector3(0.080, -0.244, -0.435), Vector3(-34.0, 16.0, 6.0)],
	"z6": [Vector3(0.200, -0.370, -0.125), Vector3(-10.0, 16.0, 4.0)],
}
const TUCK := Vector3(0.02, -0.15, 0.13)             # ... and with something right before you: down and in
const TAKES := 0.6                                   # seconds from the rack to there
const HUNG := Vector3(62.0, 0.0, 0.0)                # how it's turned on the rack: muzzle up
const RELOAD := 1.75
const COOL := 2.9                # the Z-6 has nothing to load: it has to cool
const SWAP := 0.62
const FLASH := 0.065             # seconds the light at its muzzle lasts
## Your first finger, joint by joint (TrooperRig.curl_finger), knuckle first: on
## the trigger, and with it pulled. The knuckle stays nearly straight, or the
## finger lies across under the gun instead of along it.
const FINGER := [[0.15, 0.50, 0.45], [0.18, 0.72, 0.66]]
## The same on a rifle: you look down on its guard from the right, and a bent
## finger comes out of that on the left.
const FINGER_RIFLE := [[-0.30, 0.0, 0.0], [-0.30, 0.08, 0.12]]
## How far it's turned up to a trigger that sits high (degrees), and how much
## higher your hand sits on the grip (metres).
const LIFT := {"dc15s": 44.0, "dc15a": 44.0, "e5": 9.0, "dc17": 18.0, "z6": 0.0}
const RAISE := {"dc15s": 0.008, "dc15a": 0.008, "e5": 0.003, "dc17": 0.004, "z6": 0.0}

var key := ""
var near := 0.0                  ## how close you look (0 to 1)
var turn := Vector2.ZERO         ## how fast you turn: left and up, radians a second
var shown := false
var carry := 0.0                 ## 1: held low, for walking about
var tuck := 0.0                  ## 1: there's no room for it before you
var away := false                ## out of sight for a moment, whatever else you do with it
var step := Vector2.ZERO         ## where you are in your stride (radians), and how long that is
var _taken := 0.0                # 1: still on the rack, 0: it's down where you carry it
var _rack := Vector3.ZERO        # ... from there, before your eyes
var _rig: TrooperRig
var _guns := {}                  # key -> {node, pack, spins}
var _cuffs := {}
var _at := Spring.new(17.0, 0.82)
var _turn := Spring.new(15.0, 0.78)
var _kick := Spring.new(26.0, 0.62)       # x: metres back, y: degrees up, z: degrees over
var _drag := Spring.new(9.5, 0.72)        # what turning does to it
var _up := 0.0                   # 1 = held up, 0 = out of sight
var _want_up := 0.0
var _breath := randf() * 10.0
var _load := -1.0                # seconds into loading it (or cooling), or -1
var _next := ""
var _heat := 0.0                 # the Z-6's barrels
var _spin := 0.0
var _hand := Spring.new(15.0, 0.92)       # your left hand while it's off the gun
var _hand_q := Quaternion.IDENTITY
var _on := 1.0                   # and how much it is on it
var _holds := false              # there's a pack in it
var _steps := {}
var _drops: Array = []           # packs that fall
var _squeeze := 0.0              # your finger on the trigger
var _blaze := {}                 # the light at its muzzle: {node, star, halo, lamp}
var _burns := 0.0                # how much of that is left (1 = it has just gone off)
var _fresh := false
var _gun_x := Transform3D.IDENTITY        # where all that puts the gun, before your eyes


## A thing on a spring: `rate` how quick, `damp` how soon it's still (1 = at once).
class Spring:
	var x := Vector3.ZERO
	var v := Vector3.ZERO
	var rate: float
	var damp: float

	func _init(r: float, d: float) -> void:
		rate = r
		damp = d

	func go(to: Vector3, delta: float, soft := 1.0) -> Vector3:
		var left := delta
		var w := rate / soft
		while left > 0.00001:
			var dt := minf(left, 1.0 / 120.0)
			left -= dt
			v += ((to - x) * w * w - v * 2.0 * damp * w) * dt
			x += v * dt
		return x


static func make(parent: Node3D) -> RangeHands:
	var h := RangeHands.new()
	h.name = "Hands"
	parent.add_child(h)
	h._arms()
	h._lamps()
	h._light_up()
	h.visible = false
	return h


# ================================================================ what they're made of

func _arms() -> void:
	var r := LiveStage.dressed("you", LiveLooks.you(), true)
	r.anim_set = "loco"
	r.state = TrooperRig.AIM
	r.gun_away = true
	r.transform = Transform3D(Basis(Vector3.UP, PI), NECK)
	add_child(r)
	_rig = r
	# (his boots would stay where they stood while you walk, and pull his arms down)
	r.body.active = false
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		var called := String(m.name)
		if called.begins_with("hands"):
			m.material_override = _skin("glove", 0.9)
		elif called.begins_with("suit") or called.begins_with("gear"):
			_arms_only(m)
			_cloth(m)
		elif not r._gun.is_ancestor_of(m):
			m.visible = false
	for side in ["l", "r"]:
		_cuffs[side] = _cuff()
	r._player.mixer_applied.connect(_pose)
	_mine(self)


## Lit by your own lamps alone, and no shadow of it on the deck.
static func _mine(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 1 << (LAYER - 1)
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_mine(c)


func _lamps() -> void:
	for e in [[Vector3(-0.9, 1.5, -1.3), RangeRoom.COOL, 2.1, 4.0, 0.5], [Vector3(1.3, 0.9, 0.6), Color("f2ead8"), 0.9, 3.0, 0.2], [Vector3(-0.1, 0.0, -1.35), Color("7cc8ff"), 0.22, 1.1, 0.2],
			[Vector3(-0.4, 0.25, 0.7), RangeRoom.COOL, 0.8, 3.0, 0.12]]:      # (from behind you, for the near side of the gun)
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.light_specular = e[4]
		l.light_cull_mask = 1 << (LAYER - 1)
		l.layers = 1 << (LAYER - 1)   # (a lamp on a layer the camera leaves out doesn't shine at all)
		add_child(l)


## The light at the muzzle when it goes off: tongues all round it that stick out
## past the barrel (you look along that, and it hides whatever is in front of
## it), a glow over all of it, and a lamp on the gun and your gloves.
func _light_up() -> void:
	var n := Node3D.new()
	add_child(n)
	var star := MeshInstance3D.new()
	var shapes := []
	for k in STARS:
		shapes.append(_tongues(k))
	star.mesh = shapes[0]
	var fire := BattleFx.paint("dot", Color.WHITE, true, false)
	fire.albedo_texture = null
	fire.vertex_color_use_as_albedo = true
	star.material_override = fire
	n.add_child(star)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	halo.mesh = q
	var glow := BattleFx.paint("dot", Color.WHITE, true)
	glow.no_depth_test = true
	halo.material_override = glow
	n.add_child(halo)
	var l := OmniLight3D.new()
	l.position = Vector3(-0.03, 0.13, 0.16)
	l.omni_range = 0.95
	l.light_specular = 0.1       # (bare steel this near would be a white glare)
	l.light_cull_mask = 1 << (LAYER - 1)
	n.add_child(l)
	_mine(n)
	n.visible = false
	_blaze = {"node": n, "star": star, "shapes": shapes, "halo": halo, "lamp": l}


const STARS := 3                 # how many shapes of it there are

## Tongues in the plane across the barrel, no two as long, and one along it
## (-z) from two sides. Every one is brightest down its middle and fades out to
## its edges and its tip.
static func _tongues(n: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(foot: Vector3, way: Vector3, side: Vector3, long: float, wide: float, k: float) -> void:
		var at := [foot, foot + way * long * 0.22 - side * wide * 0.5, foot + way * long * 0.22 + side * wide * 0.5, foot + way * long * 0.45, foot + way * long]
		var lit := [k, 0.0, 0.0, k * 0.55, 0.0]
		for i in [0, 1, 3, 0, 3, 2, 1, 4, 3, 3, 4, 2]:
			st.set_color(Color(1, 1, 1, lit[i]))
			st.add_vertex(at[i])
	for k in 9:
		var a := TAU * (k + rng.randf_range(-0.38, 0.38)) / 9.0
		var way := Vector3(sin(a), cos(a), rng.randf_range(-0.6, 0.05)).normalized()
		var long := lerpf(0.055, 0.21, pow(rng.randf(), 1.6))
		put.call(Vector3(0, 0, -0.012), way, Vector3(cos(a), -sin(a), 0), long, rng.randf_range(0.030, 0.050), rng.randf_range(0.7, 1.0))
	for side: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		put.call(Vector3(0, 0, 0.01), Vector3.FORWARD, side, 0.30, 0.10, 1.0)
	return st.commit()


## The hide is brown: the gloves you wear aboard are dark grey.
const TINTS := {"glove": Color(1.10, 1.22, 1.60), "cuff": Color(0.86, 0.98, 1.32)}

static var _skins := {}
static func _skin(file: String, bumps: float) -> StandardMaterial3D:
	if not _skins.has(file):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(RangeKit.AT + file + ".jpg")
		m.normal_enabled = true
		m.normal_texture = load(RangeKit.AT + file + "_n.jpg")
		m.normal_scale = bumps
		m.roughness = 0.62
		m.metallic_specular = 0.35
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.albedo_color = TINTS[file]
		_skins[file] = m
	return _skins[file]


## His sleeves: the overalls' own picture with a weave on it, or they are a
## blur this close.
static func _cloth(mi: MeshInstance3D) -> void:
	for s in mi.mesh.get_surface_count():
		var m := (mi.mesh.surface_get_material(s) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.detail_enabled = true
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
		m.uv2_scale = Vector3(26, 26, 26)
		m.detail_albedo = load(RangeKit.AT + "cloth.jpg")
		m.detail_normal = load(RangeKit.AT + "cloth_n.jpg")
		m.albedo_color = Color(1.65, 1.95, 2.30)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		(mi.mesh as ArrayMesh).surface_set_material(s, m)


## The clone has a few corners of his palm hanging on a finger's second joint:
## they stand out in a spike when the hand shuts. They belong to its first.
static func _sewn(a: Array, skin: Skin, per: int) -> void:
	var binds := {}
	for b in skin.get_bind_count():
		binds[String(skin.get_bind_name(b))] = b
	var first := {}
	var palms := []
	for b: String in binds:
		for f in ["1", "2", "3", "4"]:
			if b.ends_with("Finger" + f + "1") and binds.has(b.trim_suffix("1")):
				first[binds[b]] = binds[b.trim_suffix("1")]
		if b.ends_with("_Hand"):
			palms.append(binds[b])
	if first.is_empty():
		return
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var palm := PackedByteArray()
	palm.resize(at.size())
	for i in bs.size():
		if ws[i] > 0.98 and bs[i] in palms:
			palm[i / per] = 1
	var wrong := {}
	for i in idx.size():
		var v := idx[i]
		var next := idx[i + 1 if i % 3 < 2 else i - 2]
		if palm[v] == 1:
			wrong[at[next]] = true
		elif palm[next] == 1:
			wrong[at[v]] = true
	for v in at.size():
		if wrong.has(at[v]):
			for k in per:
				bs[v * per + k] = first.get(bs[v * per + k], bs[v * per + k])
	a[Mesh.ARRAY_BONES] = bs


## Only the triangles that ride on his arms.
static func _arms_only(mi: MeshInstance3D) -> void:
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var per := bs.size() / n
		_sewn(a, mi.skin, per)
		bs = a[Mesh.ARRAY_BONES]
		var arm := {}
		for b in mi.skin.get_bind_count():
			for w in ["Forearm", "Hand", "Finger", "Ulna", "Wrist", "UpperArm", "Elbow", "Bicep"]:
				if String(mi.skin.get_bind_name(b)).contains(w):
					arm[b] = true
		var ours := PackedByteArray()
		ours.resize(n)
		for v in n:
			var top := 0.0
			var bone := 0
			for k in per:
				if ws[v * per + k] > top:
					top = ws[v * per + k]
					bone = bs[v * per + k]
			ours[v] = 1 if arm.has(bone) else 0
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if ours[idx[i]] and ours[idx[i + 1]] and ours[idx[i + 2]]:
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		var m := mi.get_active_material(s)
		if keep.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = keep
		a[Mesh.ARRAY_TEX_UV2] = a[Mesh.ARRAY_TEX_UV]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mi.mesh.surface_get_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | 0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
		out.surface_set_material(out.get_surface_count() - 1, m)
	for s in mi.mesh.get_surface_count():
		mi.set_surface_override_material(s, null)
	mi.mesh = out


## A cuff: a flared band of hide with a strap round it. It runs up +y, from the
## wrist towards the elbow.
func _cuff() -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var hide := _skin("cuff", 0.8)
	hide.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lathe(h, [[0.000, 0.0370], [0.004, 0.0395], [0.012, 0.0400], [0.030, 0.0415], [0.055, 0.0440], [0.078, 0.0470], [0.083, 0.0482], [0.086, 0.0472], [0.083, 0.0450]], hide)
	_lathe(h, [[0.020, 0.0405], [0.0205, 0.0436], [0.022, 0.0444], [0.036, 0.0457], [0.0375, 0.0450], [0.038, 0.0425]], ShipKit.metal(Color("17181a"), 0.0, 0.6))
	var b := MeshInstance3D.new()
	b.mesh = _buckle()
	b.material_override = ShipKit.metal(Color("4a4d51"), 0.5, 0.45)
	b.position = Vector3(0, 0.029, 0.0378)
	b.rotation.x = -0.1
	h.add_child(b)
	return h


## Its buckle: a frame with a pin across it, the strap behind.
static func _buckle() -> ArrayMesh:
	var h := RangeKit.Heap.new([])
	var m := RangeRoom.m(RangeRoom.STEEL)
	for s in [-1.0, 1.0]:
		h.add(ShipKit.box(Vector3(0.0032, 0.0205, 0.0036)), Transform3D(Basis.IDENTITY, Vector3(s * 0.0085, 0, 0)), m)
		h.add(ShipKit.box(Vector3(0.0170, 0.0032, 0.0036)), Transform3D(Basis.IDENTITY, Vector3(0, s * 0.0087, 0)), m)
	h.add(ShipKit.box(Vector3(0.0024, 0.0170, 0.0024)), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0006)), m)
	return h.one()


static func _lathe(p: Node3D, line: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in line.size():
		for k in n + 1:
			var a := TAU * k / n
			st.set_uv(Vector2(float(k) / n, float(i) / (line.size() - 1)))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(sin(a) * line[i][1], line[i][0], cos(a) * line[i][1] * 0.84))
	for i in line.size() - 1:
		for k in n:
			var a := i * (n + 1) + k
			for j in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(j)
	st.generate_normals()
	st.generate_tangents()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	p.add_child(m)


# ================================================================ the guns

static func grip_of(k: String) -> Vector3:
	match k:
		"dc15s":
			return TrooperRig.BLASTER_GRIP * (1.8 / TrooperRig.CLONE_NATIVE)
		"e5":
			return DroidRig.E5_GRIP
	return Guns.LIST[k].grip


## The gun, made once; its power pack comes off by itself.
func _gun(k: String) -> Dictionary:
	if _guns.has(k):
		return _guns[k]
	var node: Node3D
	match k:
		"dc15s":
			node = TrooperRig.blaster_model(1.8)
		"e5":
			node = RangeRoom.gun("e5")
		_:
			node = Guns.model(k)
	if node == null:
		node = Node3D.new()
	if k == "dc15s":
		_finish(node)
	if k == "dc15a":
		_shade(node, "*bipod*", 0.5, 0.0)      # (so near the flash it would be a white glare)
	var pack: Node3D = null
	if GUNS[k].has("pack"):
		pack = _part(node, GUNS[k].pack)
		add_child(pack)
		if k == "e5":
			for e in [[pack, "*"], [node, "Pack*"]]:
				_shade(e[0], e[1], 1.6)       # (or it's black on your black glove)
	add_child(node)
	_mine(node)
	if pack != null:
		_mine(pack)
		pack.visible = false
	node.visible = false
	_guns[k] = {"node": node, "pack": pack, "spins": node.find_child(String(Guns.LIST.get(k, {}).get("spins", "-")), true, false)}
	return _guns[k]


## The carbine's own picture, and the ship's scuffs over it.
static func _finish(node: Node3D) -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var m := (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_texture = load(RangeKit.AT + "carbine.jpg")
		m.albedo_color = Color.WHITE
		m.metallic = 0.4
		m.roughness = 1.0
		m.roughness_texture = load(RangeKit.AT + "carbine_r.jpg")
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mi.material_override = m


## The meshes with such a name so many times as bright, and how much they shine.
static func _shade(of: Node3D, named: String, k: float, shine := 0.5) -> void:
	for mi: MeshInstance3D in of.find_children(named, "MeshInstance3D", true, false):
		var m := (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = Color(m.albedo_color.r * k, m.albedo_color.g * k, m.albedo_color.b * k)
		m.metallic_specular = shine
		if shine == 0.0:
			m.metallic = 0.0
		mi.material_override = m


## What of a gun lies in that box, cut out of it and handed over by itself (in
## the gun's own space). It's whole pieces of the model: whatever hangs
## together with something outside of the box stays on.
static func _part(gun: Node3D, box: AABB) -> Node3D:
	var out := Node3D.new()
	for mi: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		var x := RangeRoom._down(gun, mi)
		var rest := ArrayMesh.new()
		var cut := ArrayMesh.new()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var stays := PackedInt32Array()
			var goes := PackedInt32Array()
			for i in range(0, idx.size(), 3):
				var mid := x * ((v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0)
				(goes if box.has_point(mid) else stays).append_array([idx[i], idx[i + 1], idx[i + 2]])
			for e in [[rest, stays], [cut, goes]]:
				if (e[1] as PackedInt32Array).is_empty():
					continue
				a[Mesh.ARRAY_INDEX] = e[1]
				(e[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				(e[0] as ArrayMesh).surface_set_material((e[0] as ArrayMesh).get_surface_count() - 1, mi.mesh.surface_get_material(s))
		if cut.get_surface_count() == 0:
			continue
		var one := MeshInstance3D.new()
		one.mesh = cut
		one.material_override = mi.material_override
		one.transform = x
		out.add_child(one)
		mi.mesh = rest
		var there := one.duplicate() as MeshInstance3D
		there.name = "Pack"
		there.transform = mi.transform
		mi.get_parent().add_child(there)
	return out


func _pack_on(yes: bool) -> void:
	for n in (_guns[key].node as Node3D).find_children("Pack*", "MeshInstance3D", true, false):
		(n as Node3D).visible = yes


# ================================================================ what you do with it

## Up into sight with that one: from below, or off the rack from `from` (a
## place before your eyes, as far off as your arm goes).
func show_gun(k: String, from := Vector3.ZERO) -> void:
	shown = true
	visible = true
	_rig.process_mode = Node.PROCESS_MODE_INHERIT
	_take(k)
	_up = 0.0
	_want_up = 1.0
	_at.x = GUNS[k].at + DOWN
	_at.v = Vector3.ZERO
	_turn.x = Vector3(-24.0, 12.0, 0.0) + (GUNS[k].turn as Vector3)
	if from != Vector3.ZERO:
		_up = 1.0
		_at.x = from
		_turn.x = HUNG
		_rack = from
		_taken = 1.0
	_turn.v = Vector3.ZERO
	_kick.x = Vector3.ZERO
	_kick.v = Vector3.ZERO
	_drag.x = Vector3.ZERO
	_drag.v = Vector3.ZERO


func _take(k: String) -> void:
	for o in _guns:
		(_guns[o].node as Node3D).visible = false
	_gun(k)
	key = k
	_taken = 0.0
	(_guns[k].node as Node3D).visible = true
	_load = -1.0
	_on = 1.0
	_hold(false)
	if GUNS[k].has("pack"):
		_pack_on(true)


## Every one of them made, and there to be drawn once (PlayerRange.warm).
func warm(at: Transform3D) -> void:
	global_transform = at
	visible = true
	(_blaze.node as Node3D).visible = true
	(_blaze.node as Node3D).position = Vector3(0.0, 0.0, -1.0)
	for k in GUNS:
		_gun(k)
		(_guns[k].node as Node3D).visible = true
		(_guns[k].node as Node3D).position = Vector3(0.0, -0.2, -0.6)


## Whatever you were doing to it, you let be: both hands on it.
func let_be() -> void:
	if _load >= 0.0:
		_load = -1.0
		_hold(false)
		_pack_on(true)


## Down out of sight.
func put_away() -> void:
	shown = false
	_next = ""                   # (in the middle of a change: the other one never gets there)
	_want_up = 0.0
	_drop_all()


func clear() -> void:
	shown = false
	visible = false
	carry = 0.0
	away = false
	_want_up = 0.0
	_up = 0.0
	_load = -1.0
	_next = ""
	_burns = 0.0
	(_blaze.node as Node3D).visible = false
	_drop_all()
	if _rig != null:
		_rig.process_mode = Node.PROCESS_MODE_DISABLED


func swap(k: String) -> void:
	_next = k
	_load = -1.0
	_want_up = 0.0
	Sfx.play("rifle_check", -5.0, 0.05)


## Is it up, and are both hands on it?
func ready_to_fire() -> bool:
	return shown and _load < 0.0 and _next == "" and _up > 0.82


func busy() -> bool:
	return _load >= 0.0 or _next != ""


func fire(col := RangeHall.BLUE, size := 1.0) -> void:
	var g: Dictionary = GUNS[key]
	_kick.x += Vector3(g.kick.x * 0.70, g.kick.y * 0.50, randf_range(-0.8, 0.8))
	_kick.v += Vector3(g.kick.x * 22.0, g.kick.y * 29.0, randf_range(-26.0, 26.0))
	_squeeze = 1.0
	_burns = 1.0
	_fresh = true
	(_blaze.star as MeshInstance3D).mesh = _blaze.shapes[randi() % STARS]
	(_blaze.star as Node3D).rotation.z = randf() * TAU
	(_blaze.node as Node3D).scale = Vector3.ONE * size * float(g.get("flash", 1.0)) * randf_range(0.85, 1.15)
	(_blaze.lamp as Light3D).light_color = col
	for m in [_blaze.star, _blaze.halo]:
		var hot := col.lerp(Color.WHITE, 0.55 if m == _blaze.star else 0.15)
		((m as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(hot.r, hot.g, hot.b, 1.0)
	_heat = minf(1.0, _heat + (0.011 if key == "z6" else 0.0))


func reload() -> void:
	if busy() or not shown:
		return
	_load = 0.0
	_steps = {}


## Where its muzzle is, in the world.
func muzzle() -> Vector3:
	return global_transform * (_gun_x * (GUNS[key].muzzle as Vector3))


func way() -> Vector3:
	return (global_basis * _gun_x.basis * Vector3.FORWARD).normalized()


# ================================================================ a frame of it

func tick(delta: float) -> void:
	if not visible or key == "":
		return
	var g: Dictionary = GUNS[key]
	_breath += delta
	_squeeze = maxf(0.0, _squeeze - delta * 7.0)
	_up = move_toward(_up, _want_up if not away or _next != "" else 0.0, delta / (SWAP * 0.5))
	if _up <= 0.0:
		if _next != "":
			_take(_next)
			_next = ""
			_want_up = 1.0
			swapped.emit()
		elif not shown:
			visible = false
			_rig.process_mode = Node.PROCESS_MODE_DISABLED
			return
	var over := _loads(delta)
	# Where you mean to have it...
	var at: Vector3 = (g.at as Vector3).lerp(g.near, near) + (over[0] as Vector3)
	var to: Vector3 = (g.turn as Vector3).lerp(g.near_turn, near) + (over[1] as Vector3)
	if carry > 0.0:
		var low := _carried()
		var k := smoothstep(0.0, 1.0, carry)
		at = at.lerp((low[0] as Vector3) + TUCK * tuck, k)
		to = to.lerp((low[1] as Vector3) + Vector3(-16.0 * tuck, 0.0, 0.0), k)
	if _taken > 0.0:
		_taken = maxf(0.0, _taken - delta / TAKES)
		var k := smoothstep(0.0, 1.0, _taken)
		at = at.lerp(_rack, k)
		to = to.lerp(HUNG, k)
	var down := 1.0 - smoothstep(0.0, 1.0, _up)
	at += DOWN * down
	to += Vector3(-26.0, 10.0, 0.0) * down
	# (looking down: higher, or the roll along the counter goes through your other hand)
	at.y += 0.06 * smoothstep(0.15, 0.36, global_basis.z.y) * (1.0 - carry)
	# ... and where it is.
	_at.go(at, delta, g.heft)
	_turn.go(to, delta, g.heft)
	_kick.go(Vector3.ZERO, delta, sqrt(g.heft))
	var calm := 1.0 - 0.65 * near
	_drag.go(Vector3(clampf(-turn.y, -2.6, 2.6), clampf(-turn.x, -3.2, 3.2), 0.0) * calm, delta, g.heft)
	var b := _breath
	var air := Vector3(sin(b * 0.93) * 0.0016, sin(b * 1.71 + 0.6) * 0.0026, 0.0) * (1.0 - 0.55 * near)
	var pull := _drag.x
	var steps := _strides()
	var euler := _turn.x + (steps[1] as Vector3) + Vector3(_kick.x.y + pull.x * 1.5 + sin(b * 1.71 + 1.3) * 0.22, pull.y * 2.0 + sin(b * 0.93 + 0.8) * 0.20, _kick.x.z - pull.y * 1.6)
	var basis_ := Basis.from_euler(Vector3(deg_to_rad(euler.x), deg_to_rad(euler.y), deg_to_rad(euler.z)))
	var grip := _at.x + (steps[0] as Vector3) + air + Vector3(pull.y * 0.012, -pull.x * 0.009, _kick.x.x)
	_gun_x = _tipped(Transform3D(basis_, grip - basis_ * grip_of(key)))
	(_guns[key].node as Node3D).transform = _gun_x
	_spins(delta)
	_falls(delta)
	_burn(delta)


## Where you have it while you walk about: [at, turn], with your stride in it. It
## swings once from side to side in two steps, and dips in each.
func _carried() -> Array:
	var low: Array = CARRY[key]
	var swing := Vector3(sin(step.x) * 0.011, -absf(cos(step.x)) * 0.013, 0.0) * step.y
	return [(low[0] as Vector3) + swing, (low[1] as Vector3) + Vector3(0.0, 0.0, sin(step.x) * 1.6 * step.y)]


## What your steps do to it on top of that, too quick for the springs:
## [metres, degrees].
func _strides() -> Array:
	return [Vector3.ZERO, Vector3.ZERO]


## The whole of it tipped over, if you lean.
func _tipped(x: Transform3D) -> Transform3D:
	return x


## The light at its muzzle goes where that goes, and out.
func _burn(delta: float) -> void:
	if not _fresh:
		_burns = maxf(0.0, _burns - delta / FLASH)
	_fresh = false
	var n: Node3D = _blaze.node
	n.visible = _burns > 0.0
	if not n.visible:
		return
	n.position = _gun_x * (GUNS[key].muzzle as Vector3)
	n.quaternion = _gun_x.basis.get_rotation_quaternion()
	(_blaze.star as Node3D).scale = Vector3.ONE * lerpf(1.25, 0.9, _burns) * lerpf(1.0, 0.8, near)
	(_blaze.halo as Node3D).scale = Vector3.ONE * lerpf(0.30, 0.44, _burns) * lerpf(1.0, 0.7, near)
	((_blaze.star as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = _burns
	((_blaze.halo as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.75 * _burns
	(_blaze.lamp as Light3D).light_energy = 2.6 * _burns


## The Z-6's barrels go round while it fires, and glow when it's had too much.
func _spins(delta: float) -> void:
	var s: Node3D = _guns[key].spins
	if s == null:
		return
	_spin = move_toward(_spin, 26.0 if _squeeze > 0.0 else 0.0, delta * (60.0 if _squeeze > 0.0 else 17.0))
	s.rotate_object_local(Vector3.UP, -_spin * delta)      # (the file has them along its Y)
	_heat = move_toward(_heat, 0.0, delta * (0.36 if _load >= 0.0 else 0.05))


# ---------------------------------------------------------------- loading it

## Once in a load, as its clock goes past `t`.
func _once(t: float) -> bool:
	if _load < t or _steps.has(t):
		return false
	_steps[t] = true
	return true


## How far that takes the gun off its place: [metres, degrees].
func _loads(delta: float) -> Array:
	if _load < 0.0:
		_on = minf(1.0, _on + delta / 0.16)
		return [Vector3.ZERO, Vector3.ZERO]
	_load += delta
	var g: Dictionary = GUNS[key]
	if not g.has("pack"):
		return _cools(g)
	var way: Vector3 = g.out
	var side := signf(way.x)
	# (a pack on its right side goes down, for your left hand to come up under it)
	var at := Vector3(-0.045, 0.115, -0.02) if side > 0.0 else (Vector3(-0.02, 0.06, 0.0) if side < 0.0 else Vector3(-0.05, 0.075, 0.03))
	var to := Vector3(13.0, 9.0, -64.0) if side > 0.0 else (Vector3(8.0, -13.0, -16.0) if side < 0.0 else Vector3(26.0, 14.0, 12.0))
	var port: Transform3D = _gun_x * Transform3D(Basis.IDENTITY, _pack_mid())
	# (your hand on the pack, where it goes in, and the way that goes)
	var push: Vector3 = _gun_x.basis * -way
	var hold := _pack_hold()
	var seat: Vector3 = _gun_x * (hold.at as Vector3)
	var lies := _lying(_gun_x.basis * (hold.fingers as Vector3), _gun_x.basis * (hold.palm as Vector3))
	if _once(0.06):
		Sfx.play("rifle_check", -7.0, 0.05)
	if _once(0.26):
		# The old one drops out.
		_pack_on(false)
		_let_fall(port, _gun_x.basis * way)
		Sfx.play("ui_click", -9.0, 0.1)
		_kick.v += Vector3(0.05, 6.0, -30.0 * side)
	if _load < 0.68:
		_on = maxf(0.0, _on - delta / 0.13)
		_reaches(Vector3(-0.30, -0.52, -0.16), _lying(Vector3(0.45, 0.45, -0.77), Vector3(0.75, 0.2, 0.5)), delta)
		if _once(0.55):
			_hold(true)
	elif _load < 1.02:
		_reaches(seat - push * 0.073, lies, delta)
	elif _load < 1.20:
		_reaches(seat + push * 0.006, lies, delta, 0.62)
		if _once(1.10):
			_hold(false)
			_pack_on(true)
			_kick.v += Vector3(0.0, 30.0 if side >= 0.0 else -30.0, 46.0 * side)
			_at.v += push * 0.35
			Sfx.play("gun_reload", -1.0, 0.04)
	else:
		var l: Dictionary = g.l
		if _load < 1.27:
			_reaches(seat + push * 0.008, lies, delta)
		elif _load < 1.40 and side >= 0.0:
			# (down from under it first, or your hand goes through the gun)
			_reaches(_gun_x * (l.at as Vector3) + Vector3(-0.07, -0.20, 0.04), _lying(_gun_x.basis * (l.fingers as Vector3), _gun_x.basis * (l.palm as Vector3)), delta, 0.7)
		else:
			_reaches(_gun_x * (l.at as Vector3), _lying(_gun_x.basis * (l.fingers as Vector3), _gun_x.basis * (l.palm as Vector3)), delta)
			_on = minf(1.0, _on + delta / 0.34)
		if _load > 1.30 or side < 0.0:
			at = Vector3.ZERO
			to = Vector3.ZERO
	# (nobody holds it dead still meanwhile)
	at += Vector3(0.007 * sin(_load * 5.6), 0.009 * sin(_load * 4.1), 0.0)
	to += Vector3(2.4 * sin(_load * 4.7), 2.8 * sin(_load * 3.4), 3.2 * sin(_load * 4.0))
	if _load >= RELOAD:
		_load = -1.0
		loaded.emit()
	return [at, to]


## The Z-6 is only too hot: down with its nose, and it steams.
func _cools(_g: Dictionary) -> Array:
	if _once(0.10):
		Sfx.play("gun_vent", -3.0, 0.04)
	if _load >= COOL:
		_load = -1.0
		loaded.emit()
	var k := smoothstep(0.0, 0.3, _load) * (1.0 - smoothstep(COOL - 0.55, COOL - 0.1, _load))
	return [Vector3(-0.03, 0.0, 0.03) * k, Vector3(-9.0, 9.0, 5.0) * k]


func _pack_mid() -> Vector3:
	var b: AABB = GUNS[key].pack
	return {"dc15s": Vector3(0.082, 0.045, 0.043), "dc15a": Vector3(0.100, 0.045, -0.045), "e5": Vector3(-0.108, 0.020, 0.018), "dc17": Vector3(0.0, -0.108, 0.083)}.get(key, b.get_center())


## How your hand holds a pack: where on it your palm lies, and which way that
## and your fingers point (the gun's space). Behind it and pushing, but for the
## E-5's: that is a block as big as your fist, and it lies on your palm.
func _pack_hold() -> Dictionary:
	if key == "e5":
		return {"at": Vector3(-0.086, -0.060, 0.010), "fingers": Vector3(0.22, 0.0, -0.975), "palm": Vector3(0.18, 0.98, 0.0)}
	var palm: Vector3 = -(GUNS[key].out as Vector3)
	return {"at": _pack_mid() - palm * 0.012, "fingers": Vector3(0.35, 0.25, -0.90) if key == "dc17" else Vector3(0.0, 0.42, -0.91), "palm": palm}


## A hand's turn: z along its fingers, y out of its palm.
static func _lying(fingers: Vector3, palm: Vector3) -> Quaternion:
	var z := fingers.normalized()
	var y := (palm - z * palm.dot(z)).normalized()
	return Basis(y.cross(z), y, z).get_rotation_quaternion()


## Your left hand on its way there.
func _reaches(at: Vector3, lies: Quaternion, delta: float, soft := 1.0) -> void:
	if _on >= 1.0 or _hand.x == Vector3.ZERO:
		var l: Dictionary = GUNS[key].l
		_hand.x = _gun_x * (l.at as Vector3)
		_hand.v = _at.v
		_hand_q = _lying(_gun_x.basis * (l.fingers as Vector3), _gun_x.basis * (l.palm as Vector3))
	_hand.go(at, delta, soft)
	_hand_q = _hand_q.slerp(lies, 1.0 - exp(-13.0 * delta))


## A fresh pack in it, or not.
func _hold(yes: bool) -> void:
	_holds = yes
	for k in _guns:
		if _guns[k].pack != null:
			(_guns[k].pack as Node3D).visible = yes and k == key


func _let_fall(port: Transform3D, out: Vector3) -> void:
	var n := (_guns[key].pack as Node3D).duplicate() as Node3D
	add_child(n)
	n.visible = true
	n.transform = Transform3D(port.basis, _gun_x.origin)
	_drops.append({"node": n, "v": out * 0.75 + Vector3(randf_range(-0.1, 0.1), 0.35, 0.1), "spin": Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(4, 9)), "t": 0.0, "mid": _pack_mid()})


func _falls(delta: float) -> void:
	for d in _drops.duplicate():
		d.t += delta
		var n: Node3D = d.node
		d.v += Vector3.DOWN * 9.0 * delta
		var mid: Vector3 = n.transform * (d.mid as Vector3) + (d.v as Vector3) * delta
		n.basis = Basis.from_euler((d.spin as Vector3) * delta) * n.basis
		n.position = mid - n.basis * (d.mid as Vector3)
		if d.t > 0.9:
			n.queue_free()
			_drops.erase(d)
			Sfx.play("hit_metal", -17.0, 0.12)


func _drop_all() -> void:
	for d in _drops:
		(d.node as Node3D).queue_free()
	_drops.clear()


# ---------------------------------------------------------------- your hands on it

## Your first finger spread from the others, up to the trigger: turned at its
## knuckle by so many degrees round `across` (out of the back of that hand).
func _lifts_finger(across: Vector3, by: float) -> void:
	var sk := _rig.skeleton()
	var i: int = (_rig._finger_chains["r"][1] as Array)[0]
	var hand := (sk.global_basis * sk.get_bone_global_pose(sk.get_bone_parent(i)).basis).orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (hand.inverse() * Quaternion(across, deg_to_rad(by)) * hand * sk.get_bone_pose_rotation(i)).normalized())


## After his clip has put him somewhere: his hands where they belong.
func _pose() -> void:
	if not visible or key == "":
		return
	var g: Dictionary = GUNS[key]
	var me := global_transform
	var x := me * _gun_x
	var b := x.basis.orthonormalized()
	var in_rig := _rig.global_basis.orthonormalized().inverse()
	var r: Dictionary = g.r
	_rig.lay_hand("r", x * grip_of(key) + b * Vector3(0, RAISE[key], 0.012), b * (r.fingers as Vector3), b * (r.palm as Vector3), in_rig * me.basis * (r.elbow as Vector3), r.curl)
	var pull := FINGER_RIFLE if key.begins_with("dc15") else FINGER
	for j in 3:
		_rig.curl_finger("r", 1, lerpf(pull[0][j], pull[1][j], _squeeze), j)
	_lifts_finger(b.x, LIFT[key])
	if r.has("last"):
		_rig.curl_finger("r", 4, r.last)
	var sk := _rig.skeleton()
	var arm: int = _rig._bone["l_upper"]
	var up_to := sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(arm))
	sk.set_bone_pose_position(arm, up_to.affine_inverse() * (me * SHOULDER))
	var l: Dictionary = g.l
	var at := x * (l.at as Vector3)
	var lies := _lying(b * (l.fingers as Vector3), b * (l.palm as Vector3))
	var curl: float = l.curl
	if _on < 1.0:
		var k := smoothstep(0.0, 1.0, _on)
		at = (me * _hand.x).lerp(at, k)
		lies = (me.basis.get_rotation_quaternion() * _hand_q).slerp(lies, k)
		curl = lerpf(0.50 if _holds or _load > 1.0 else 0.35, curl, k)
	var lb := Basis(lies)
	_rig.lay_hand("l", at, lb.z, lb.y, in_rig * me.basis * (l.elbow as Vector3), curl)
	if _holds:
		var p: Node3D = _guns[key].pack
		var hold := _pack_hold()
		var pb := Basis(me.basis.get_rotation_quaternion() * _hand_q * _lying(hold.fingers, hold.palm).inverse())
		p.global_transform = Transform3D(pb, _rig.palm_point("l") - pb * (hold.at as Vector3))
	for side in ["l", "r"]:
		var hand := _rig.bone_pos(side + "_hand")
		var up := (_rig.bone_pos(side + "_fore") - hand).normalized()
		var flat := _rig.bone_basis(side + "_hand").z.normalized()
		flat = (flat - up * flat.dot(up)).normalized()
		(_cuffs[side] as Node3D).global_transform = Transform3D(Basis(up.cross(flat), up, flat).scaled_local(Vector3(1.04, 1.0, 1.10)), hand + up * CUFF)
