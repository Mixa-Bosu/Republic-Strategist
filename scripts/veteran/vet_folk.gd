class_name VetFolk
extends RefCounted
## The people of Chaleydonia: poor, tired, dressed in what three years of war
## have left them. Each is a figure of his own (assets/models/town_*.scn) on
## the clones' bones, so all the crew's clips fit him; his bones are as long as
## his own arms and legs are. His clothes take their colours from a list, so
## the same man can come by again in another coat.
##
##   var r := VetFolk.make(self, Vector3(2, 0, 1), 90.0, VetFolk.NEIGHBOUR)
##   VetFolk.make(self, at, yaw, 5, 1)                    the same one in other colours
##   VetFolk.face(r).speak(2.5)                           his mouth moves for that long
##   VetFolk.kind(self, at, yaw, "clerk")                 by the names the street uses

const AT := "res://assets/models/town_%s"

## tall: his size (1 = as he was made). shine: how light his skin is (a colour
## over the picture). looks: top, legs, boots, shirt, gloves, then the pieces he
## wears over them, from the inside out.
const WHO := [
	{"id": "neighbour", "size": 0.93, "dust": 0.3, "looks": [
		["4e444a", "35343a", "2c2622", "77705f", "4e444a", "3f3e46", "6f6753", "5c3c36", "857b66", "2f261f"]]},
	{"id": "hawker", "size": 0.985, "dust": 0.15, "looks": [
		["6f6856", "46443f", "2c241d", "7a7360", "4a3b2c", "6f6856", "776e58", "33271d", "653a30", "4f5354"]]},
	{"id": "woman", "size": 0.965, "dust": 0.3, "looks": [
		["66645f", "2e2e34", "2c221b", "6b6354", "4a3b2c", "4a4a50", "5f352c", "75674e", "2f251c"],
		["4f4a44", "2e2e34", "2c221b", "6b6354", "4a3b2c", "50493c", "3d4644", "5a3f36", "2f251c"]]},
	{"id": "friend", "size": 0.95, "dust": 0.3, "looks": [
		["453f38", "434449", "33271e", "6b6354", "4a3b2c", "5a5648", "694a35", "7d725a", "33271e"],
		["4a4d4e", "3a3733", "33271e", "6b6354", "4a3b2c", "45464a", "565340", "6b4034", "33271e"]]},
	{"id": "step", "size": 0.98, "dust": 0.45, "looks": [
		["5c4e3d", "43403b", "2a231d", "6b6354", "4a3b2c", "50443a", "2b241e", "5b605c"]]},
	{"id": "worker1", "size": 0.985, "dust": 0.8, "looks": [
		["4d3a2e", "45433c", "2b231c", "8d8672", "4a3b2c", "59605f", "2f251c", "454a3f", "2b231c"],
		["44443c", "3b3a38", "2b231c", "8d8672", "4a3b2c", "6b5a42", "2f251c", "5a3a2e", "2b231c"]]},
	{"id": "worker2", "size": 1, "dust": 0.8, "looks": [
		["5c5440", "454238", "2f261d", "77705f", "4a3b2c", "3a3128", "2a221c", "683629", "7a6e54", "2b231c"],
		["4f5250", "3d3b36", "2f261d", "77705f", "4a3b2c", "443529", "2a221c", "4d5040", "5e4a38", "2b231c"]]},
	{"id": "worker3", "size": 0.99, "dust": 0.7, "looks": [
		["525545", "3b3e43", "2c241d", "77705f", "4a3b2c", "525545", "33281d", "5e4833", "474c4e"],
		["5a4c3c", "3f3c37", "2c241d", "77705f", "4a3b2c", "5a4c3c", "33281d", "47483f", "6b5c44"]]},
	{"id": "worker4", "size": 0.98, "dust": 0.8, "looks": [
		["4a3b2e", "5c5648", "2b2520", "6a5f4c", "3a3029", "3a2f24", "2a221b", "6b5238", "4a4e44"],
		["3c3e3c", "4e4a42", "2b2520", "6a5f4c", "3a3029", "33291f", "2a221b", "4f5552", "5f3529"]]},
	{"id": "clerk", "size": 0.965, "dust": 0.2, "looks": [
		["41454c", "303237", "26211d", "77705f", "4a3b2c", "565850", "3c4046", "6b6455", "33271e"],
		["4d443b", "35322f", "26211d", "77705f", "4a3b2c", "6a6251", "463d35", "45494a", "33271e"]]},
	{"id": "old", "size": 0.95, "dust": 0.35, "looks": [
		["544e46", "3a3734", "2c241d", "6b6354", "4a3b2c", "5d564c", "43342e", "4c4d4b"],
		["45474a", "34343a", "2c241d", "6b6354", "4a3b2c", "4a4643", "5d4633", "5a5140"]]},
	{"id": "girl", "size": 0.94, "dust": 0.25, "looks": [
		["776c58", "383a40", "2f251d", "5a4d42", "4a3b2c", "4f5346", "5d342a", "4a5655", "2c231b"],
		["5a5f5c", "3b3733", "2f251d", "5a4d42", "4a3b2c", "5a4a3b", "393d42", "6f5a3f", "2c231b"]]},
	{"id": "youth", "size": 1, "dust": 0.35, "looks": [
		["45484a", "383a3f", "2d241c", "5c4e3d", "4a3b2c", "43474a", "6a5138", "756e5c", "2c231b"],
		["554c3f", "3b3834", "2d241c", "5c4e3d", "4a3b2c", "554c3f", "464a45", "5d3a2e", "2c231b"]]},
	{"id": "docker", "size": 0.97, "dust": 0.6, "looks": [
		["4e4a3f", "404347", "33281e", "77705f", "4a3b2c", "383028", "2a221c", "6b5c40"],
		["45484b", "3f3b35", "33281e", "77705f", "4a3b2c", "443426", "2a221c", "5a3b30"]]},
	{"id": "nurse", "size": 0.95, "dust": 0.2, "looks": [
		["5c6264", "434648", "2f251d", "857e6d", "4a3b2c", "857e6d", "5c6264", "8f8876", "3a2e22"],
		["6a6153", "45413c", "2f251d", "857e6d", "4a3b2c", "6d6758", "5a4438", "7d7766", "3a2e22"]]},
	{"id": "singer", "size": 0.975, "dust": 0.15, "looks": [
		["432d2a", "353134", "2b201b", "5a4d42", "4a3b2c", "502a29", "2a2422", "695c47", "2b201b"],
		["35393b", "353134", "2b201b", "5a4d42", "4a3b2c", "3a4142", "2a2422", "5b4a3c", "2b201b"]]},
	{"id": "sweeper", "size": 0.96, "dust": 0.55, "looks": [
		["4f4d44", "383734", "2c241d", "6b6354", "4a3b2c", "6f6249", "5c382b", "4b5157", "2b231c"]]},
	{"id": "per", "size": 0.71, "dust": 0.4, "looks": [
		["5c4e3d", "40444a", "2f251d", "6b6354", "4a3b2c", "6a5236", "5f352a", "4c5a5e", "2c231b"]]},
	{"id": "hooded", "size": 1, "dust": 0.5, "looks": [
		["4d4942", "323237", "2c241d", "6b6354", "4a3b2c", "43423f", "5e5440", "4d4942", "2b231c"],
		["42403e", "35322f", "2c241d", "6b6354", "4a3b2c", "4b4338", "45484a", "42403e", "2b231c"]]},
]

## Two who aren't from there, by the look TrooperRig makes them for: the man
## in the Separatists' lab (the story's opening), and the one an escort
## mission brings home (the clerk, in a coat nobody on Christophsis can keep
## that clean).
const OTHERS := {
	"doctor": {"id": "scientist", "size": 0.99, "dust": 0.12, "looks": [
		["a0a59c", "34373a", "1f1f1e", "6e736c", "232423", "a0a59c", "2a2f2f", "1c1d1d", "868c84", "1f1f1e"]]},
	"scientist": {"id": "clerk", "size": 0.985, "dust": 0.1, "looks": [
		["9a9a92", "3c4248", "26211d", "8d897c", "4a3b2c", "aaa89c", "565d62", "7c786c", "3f3529"]]},
}

const SKIN := Vector3(1.0, 0.94, 0.87)      ## (everything is lit blue: a little warmth over their pictures)

## What lies over what, in centimetres (the cloth shader's `lift`): his own top,
## legs, boots, shirt and hands, then his other clothes in the order of `looks`,
## and last his face. A skirt covers his knees whatever he does under it, a cape
## covers a coat. The clothes are cut for the poses of the street in
## Christophsis: without this he comes through them in dark patches with his
## arms folded or shaking his fist.
const OWN := [0.0, -4.5, -3.0, 0.0, 0.0]
## ... and what of his top (zone 10) and his shirt (zone 11) lies under a cape or
## closes the gaps under an apron: far enough down that it never comes through.
## (Whoever has more than ten colours wears something of his own as zone 10.)
const UNDER := -3.5
const LIFT := {
	"neighbour": [0.4, 2.6, 3.5, 5.0, -2.5, 0, 0, 1.8], "hawker": [0.0, 0.8, 1.2, 1.8, 1.8, 0, 0, 1.8],
	"woman": [0.8, 1.2, 1.6, -2.5, 0, 0, 0, 0.0], "friend": [0.8, 1.6, 1.8, -2.5, 0, 0, 0, 1.8],
	"step": [0.8, 1.2, 1.8, 0, 0, 0, 0, 1.8], "worker1": [1.8, 1.2, 1.8, -2.5, 0, 0, 0, 1.8],
	"worker2": [0.8, 1.2, 1.8, 1.8, -2.5, 0, 0, 1.8], "worker3": [0.8, 1.7, 1.6, 1.8, 0, 0, 0, 1.8],
	"worker4": [0.8, 1.2, 1.8, 1.8, 0, 0, 0, 1.8], "clerk": [0.8, 1.0, 1.8, 1.8, 0, 0, 0, 1.8],
	"old": [0.8, 1.8, 1.8, 0, 0, 0, 0, 1.8], "girl": [0.8, 1.2, 1.8, -2.5, 0, 0, 0, 1.8],
	"youth": [0.8, 1.6, 1.8, -2.5, 0, 0, 0, 1.8], "docker": [0.8, 1.2, 1.8, 0, 0, 0, 0, 1.8],
	"nurse": [0.8, 1.2, 1.6, 1.7, 0, 0, 0, 0.0], "singer": [0.8, 1.2, 1.6, -2.5, 0, 0, 0, 0.0],
	"sweeper": [1.0, 1.8, 1.8, -2.5, 0, 0, 0, 1.8], "per": [1.6, 1.8, 1.8, -2.5, 0, 0, 0, 1.8],
	"hooded": [0.8, 1.6, 1.8, -2.5, 0, 0, 0, 0.0],
}

## How much of a long coat's back is left when he sits on it (as far as his knees).
## 0: his robe is cut to fall over seat and knees as it is.
const TAIL := {"vessimo": 0.0, "neighbour": 0.54, "woman": 0.62, "step": 0.8, "clerk": 0.7, "old": 0.65, "nurse": 0.6, "singer": 0.64, "scientist": 0.6}

## A wide hem stands out from his shins: how far it falls back to them when he sits (radians).
const HANG := {"woman": 0.50, "nurse": 0.50, "singer": 0.50, "old": 0.40, "neighbour": 0.35, "clerk": 0.30, "step": 0.25}

const NEIGHBOUR := 0
const HAWKER := 1

## What the street calls them, where that isn't their own name.
const KINDS := {"miner": "worker1", "miner2": "worker2", "miner3": "worker3", "miner4": "worker4"}

static var _scenes := {}
static var _mats := {}
static var _cloth: Shader
static var _skin_: Shader


static func count() -> int:
	return WHO.size()


## Where somebody is in the list, by his own name or the street's (-1: nobody).
static func find(called: String) -> int:
	called = KINDS.get(called, called)
	for i in WHO.size():
		if WHO[i].id == called:
			return i
	return -1


## The same by name, for a street full of them: they throw no shadows (there
## VetPortKit.blots lies under everybody).
static func kind(up: Node3D, at: Vector3, yaw: float, called: String, look := 0) -> TrooperRig:
	var r := make(up, at, yaw, maxi(0, find(called)), look)
	(r.skeleton().get_node("town_mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


static func looks(which: int) -> int:
	return (WHO[posmod(which, WHO.size())].looks as Array).size()


## One of them. which: his place in WHO (see the names above); look: which of
## his sets of clothes. The same two numbers always give the same person.
static func make(up: Node3D, at: Vector3, yaw := 0.0, which := 0, look := 0) -> TrooperRig:
	return person(up, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), WHO[posmod(which, WHO.size())], look)


## Somebody who isn't on that list, from a row like the ones there. More that
## it can say: "cloth" (whose own clothes he has on underneath), "hands" (a
## colour over their skin), "lift" (see LIFT).
static func person(up: Node3D, at: Transform3D, w: Dictionary, look := 0) -> TrooperRig:
	var r := TrooperRig.new()
	r.armed = false
	r.outfit = "scientist"
	r._model = figure(r, w, look)
	r.add_child(r._model)
	r.anim_set = "hub"
	r.anim = "unarmed_idle"
	up.add_child(r)
	r.transform = at
	if r.is_inside_tree():
		snug(r)
	return r


## His model is made in centimetres, and the margin round it that Godot looks
## in counts in the model's own measure: 0.7 of a metre came out as 85, so
## everybody was drawn in full, behind you and a street away. This is 0.7.
static func snug(r: TrooperRig) -> void:
	for g: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		g.extra_cull_margin = TrooperRig.BENDS / maxf(1.0, g.global_basis.get_scale().x)


## His body, dressed, for this rig. It's as tall as he is.
static func figure(r: TrooperRig, w: Dictionary, look := 0) -> Node3D:
	if not _scenes.has(w.id):
		_scenes[w.id] = load(AT % w.id + ".scn")
	var body: Node3D = (_scenes[w.id] as PackedScene).instantiate()
	var k := float(w.get("size", 1.0))
	# (his size goes into the skeleton's own place: the model itself has to stand
	# straight and unscaled, the hands and feet that are put somewhere count on it)
	var sk: Node3D = body.get_node("Skeleton3D")
	sk.transform = Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO) * sk.transform
	# (as tall as a clone with legs as long as his: that is what a clip and a seat go by)
	r._height = 1.83 * float(body.get_meta("k")) * k
	var m: MeshInstance3D = body.get_node("Skeleton3D/town_mesh")
	m.set_surface_override_material(0, _paint(w, posmod(look, (w.looks as Array).size())))
	m.set_surface_override_material(1, _face(w))
	var f := Face.new()
	f.name = "TownFace"
	f.rig = r
	f.tail = TAIL.get(w.id, 1.0)
	f.hang = HANG.get(w.id, 0.0)
	sk.add_child(f)
	return body


static func face(r: TrooperRig) -> Face:
	return r.skeleton().get_node_or_null("TownFace") as Face


static func _paint(w: Dictionary, look: int) -> ShaderMaterial:
	var key := "%s/%d" % [w.id, look]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(AT % "cloth.gdshader")
		paint_on(m, w, look)
		_mats[key] = m
	return _mats[key]


## His clothes on a material (look -1: every set he has, one after another, as
## FolkCrowd wants them).
static func paint_on(m: ShaderMaterial, w: Dictionary, look: int) -> void:
	var p := PackedColorArray()
	var sets: Array = [w.looks[look]] if look >= 0 else w.looks
	for i in sets.size():
		for c: String in sets[i]:
			p.append(Color(c))
		while p.size() < 12 * (i + 1):
			p.append(Color("50504c"))
		if (sets[i] as Array).size() <= 10:
			p[12 * i + 10] = p[12 * i]
			p[12 * i + 11] = p[12 * i + 3]
	while look < 0 and p.size() < 24:
		p.append(p[p.size() - 12])
	var own: String = AT % w.get("cloth", w.id)
	m.set_shader_parameter("body", load(own + "_a.webp"))
	m.set_shader_parameter("body_n", load(own + "_n.webp"))
	m.set_shader_parameter("weave", load(AT % "weave.webp"))
	m.set_shader_parameter("weave_n", load(AT % "weave_n.webp"))
	m.set_shader_parameter("grime", load(VetKit.GRIME))
	m.set_shader_parameter("pal", p)
	m.set_shader_parameter("skin", w.get("hands", w.get("skin", SKIN)))
	m.set_shader_parameter("dust", float(w.get("dust", 0.4)))
	var over: Array = w.get("lift", LIFT.get(w.id, []))
	if not over.is_empty():
		var lift := PackedFloat32Array()
		for i in 12:
			lift.append(0.01 * float(UNDER if i > 9 and (sets[0] as Array).size() <= 10 else (over[i - 5] if i > 4 else (0.0 if w.id == "worker4" else OWN[i]))))     # (his trousers go up to his chest)
		m.set_shader_parameter("lift", lift)


static func _face(w: Dictionary) -> ShaderMaterial:
	if not _mats.has(w.id):
		var m := ShaderMaterial.new()
		m.shader = load(AT % "face.gdshader")
		face_on(m, w)
		_mats[w.id] = m
	return _mats[w.id]


static func face_on(m: ShaderMaterial, w: Dictionary) -> void:
	m.set_shader_parameter("face", load(AT % w.id + "_h.webp"))
	m.set_shader_parameter("face_n", load(AT % w.id + "_hn.webp"))
	m.set_shader_parameter("skin", w.get("skin", SKIN))
	m.set_shader_parameter("hair", w.get("hair", Vector3.ONE))
	var over: Array = w.get("lift", LIFT.get(w.id, []))
	if not over.is_empty():
		m.set_shader_parameter("lift", 0.01 * float(over[7]))


## His figure and nothing else, as big as he is (free it when you're done).
static func body_of(called: String) -> Node3D:
	var w: Dictionary = WHO[maxi(0, find(called))]
	if not _scenes.has(w.id):
		_scenes[w.id] = load(AT % w.id + ".scn")
	var body: Node3D = (_scenes[w.id] as PackedScene).instantiate()
	var sk: Node3D = body.get_node("Skeleton3D")
	sk.transform = Transform3D(Basis.from_scale(Vector3.ONE * float(w.get("size", 1.0))), Vector3.ZERO) * sk.transform
	return body


## What moves by itself on every one of them: he blinks, his eyes wander, his
## mouth moves while he talks, the turn of a hand runs up his forearm, and a
## skirt or a coat goes with his legs (in front with the foremost one, behind
## with the one that is furthest back; when he sits he sits on it). It works on
## top of his clip and leaves that alone.
class Face extends SkeletonModifier3D:
	const FAR := 26.0                 ## further away than this nobody sees it
	const NEAR := 9.0                 ## and eyes and mouth only from here

	var rig: TrooperRig
	var shut := false                 ## his eyes are closed, and stay so
	var talk := 0.0                   ## he is talking for so many seconds more
	var look := Vector2.ZERO          ## where his eyes are turned: to his left, down (degrees)
	var tail := 1.0                   ## see TAIL
	var hang := 0.0                   ## see HANG
	var _b := {}
	var _rest := {}
	var _hip := Vector3.ZERO
	var _shin := {}
	var _wait := randf_range(0.5, 4.0)
	var _blink := 0.0
	var _hop := randf_range(0.3, 2.0)
	var _eye := Vector2.ZERO
	var _eye_to := Vector2.ZERO
	var _mouth := 0.0
	var _t := randf() * 50.0
	var _off := false

	## His mouth moves for so many seconds (0: he stops).
	func speak(seconds: float) -> void:
		talk = seconds

	func _ready() -> void:
		var sk := get_skeleton()
		for n: String in ["T_Jaw", "T_EyeL", "T_EyeR", "T_LidTL", "T_LidTR", "T_LidBL", "T_LidBR", "T_L_Fore", "T_R_Fore", "T_SkF", "T_SkB", "T_SkF2"]:
			_b[n] = sk.find_bone(n)
			_rest[n] = sk.get_bone_rest(_b[n]).basis.get_rotation_quaternion()
		for n: String in ["Pelvis", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot", "L_Hand", "R_Hand"]:
			_b[n] = sk.find_bone("ValveBiped.Bip01_" + n)

	func _put(n: String, axis: Vector3, angle: float) -> void:
		get_skeleton().set_bone_pose_rotation(_b[n], (_rest[n] as Quaternion) * Quaternion(axis, angle))

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or _b.is_empty():
			return
		var cam := get_viewport().get_camera_3d()
		var far := cam.global_position.distance_to(sk.global_position) if cam != null else 5.0
		if far > FAR:
			return
		_limbs(sk)
		if far < NEAR * (1.0 if cam == null else clampf(60.0 / cam.fov, 1.0, 4.0)):
			_look(delta)

	func _limbs(sk: Skeleton3D) -> void:
		# half of a hand's turn sits in the forearm
		for s: String in ["L", "R"]:
			var h: int = _b[s + "_Hand"]
			var ax := sk.get_bone_rest(h).origin.normalized()
			var q := sk.get_bone_pose_rotation(h) * sk.get_bone_rest(h).basis.get_rotation_quaternion().inverse()
			var a := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w)
			a = wrapf(a, -PI, PI)
			sk.set_bone_pose_rotation(_b["T_" + s + "_Fore"], Quaternion(ax, a * 0.92))
		# the skirt: angles of thighs and shins against his hips, ahead is +
		var pel := sk.get_bone_global_pose(_b.Pelvis)
		var back := (sk.get_bone_global_rest(_b.Pelvis).basis.orthonormalized() * pel.basis.orthonormalized().inverse())
		var up := (sk.get_bone_global_rest(_b.T_SkF).basis.y).normalized()          # (the extra bones stand as he does: y up, z ahead)
		var fwd := (sk.get_bone_global_rest(_b.T_SkF).basis.z).normalized()
		var f := -9.0
		var b := 9.0
		var l := -9.0
		var low := 9.0
		for s: String in ["L", "R"]:
			var hip := sk.get_bone_global_pose(_b[s + "_Thigh"]).origin
			var knee := sk.get_bone_global_pose(_b[s + "_Calf"]).origin
			var ankle := sk.get_bone_global_pose(_b[s + "_Foot"]).origin
			var k := back * (knee - hip)
			var n := back * (ankle - hip)
			var c := back * (ankle - knee)
			var th := atan2(k.dot(fwd), -k.dot(up))
			f = maxf(f, th)
			b = minf(b, th)
			low = minf(low, th)
			if n.dot(up) < -0.28 * n.length():
				b = minf(b, atan2(n.dot(fwd), -n.dot(up)))
			l = maxf(l, atan2(c.dot(fwd), -c.dot(up)))
		# (sitting: its back lies flat under his thighs, not through the seat)
		var sits := smoothstep(0.7, 1.05, low) if tail > 0.0 else 0.0
		b = lerpf(b, low, sits)
		sk.set_bone_pose_scale(_b.T_SkB, Vector3(1.0, lerpf(1.0, tail, sits), lerpf(1.0, 0.45, sits)))
		_put("T_SkF", Vector3.RIGHT, -f)
		_put("T_SkB", Vector3.RIGHT, -b)
		_put("T_SkF2", Vector3.RIGHT, f - minf(l, f) + hang * sits)

	func _look(delta: float) -> void:
		_t += delta
		_wait -= delta
		if _wait <= 0.0:
			_blink = 0.26
			_wait = randf_range(2.0, 6.0) if randf() > 0.15 else 0.4       # (sometimes twice)
		_blink = maxf(0.0, _blink - delta)
		var u := 1.0 - _blink / 0.26
		var lid := smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.45, 1.0, u)) if _blink > 0.0 else 0.0
		if shut:
			lid = 1.0
		_hop -= delta
		if _hop <= 0.0:
			_hop = randf_range(0.5, 2.6)
			_eye_to = Vector2(randf_range(-7.0, 7.0), randf_range(-3.0, 4.0)) if randf() > 0.4 else Vector2.ZERO
		_eye = _eye.lerp(_eye_to + look, 1.0 - exp(-28.0 * delta))
		var down := clampf(_eye.y, -8.0, 14.0)
		for s: String in ["L", "R"]:
			var q := Quaternion(Vector3.UP, deg_to_rad(_eye.x)) * Quaternion(Vector3.RIGHT, deg_to_rad(_eye.y))
			get_skeleton().set_bone_pose_rotation(_b["T_Eye" + s], (_rest["T_Eye" + s] as Quaternion) * q)
			_put("T_LidT" + s, Vector3.RIGHT, deg_to_rad(lerpf(maxf(0.0, down) * 0.7 + LID_REST, LID_SHUT, lid)))
			_put("T_LidB" + s, Vector3.RIGHT, deg_to_rad(-5.0 * lid))
		# he opens his mouth in words of a fifth of a second, and breathes between them
		talk = maxf(0.0, talk - delta)
		var says := talk > 0.0
		var open := 0.0
		if says:
			open = maxf(0.0, 0.55 + 0.45 * sin(_t * 17.0) + 0.35 * sin(_t * 27.3 + 1.0)) * (0.35 + 0.65 * smoothstep(-0.5, 0.3, sin(_t * 2.3) + 0.5 * sin(_t * 3.7)))
		_mouth = lerpf(_mouth, open, 1.0 - exp(-22.0 * delta))
		_put("T_Jaw", Vector3.RIGHT, deg_to_rad(6.5 * _mouth))

	const LID_REST := 3.0             # (tired: they never open quite)
	const LID_SHUT := 30.0
