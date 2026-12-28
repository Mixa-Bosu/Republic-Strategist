class_name VetAboardRenn
extends RefCounted
## General Renn, who runs Cold Store Nine: an Umbaran, chalk pale, tall and
## thin and bald, in a long black coat without a speck on it, shut to the chin,
## one thin silver line down the edge of it. He never raises his voice. Where
## his left eye was he has a lens, wired to what the chip sees; the wire goes
## back over his ear and into his collar.
##
##   var r := VetAboardRenn.make(self, at)          standing or sitting there
##   VetAboardRenn.face(r).smile = 0.5              ColdRennFace: smile, worry, part, look, speak()
##   VetAboardRenn.lens(r, 0.2)                     how bright the glass is (1 = as always)
##
## He is made the way the townspeople and Ferris Odom are (assets/models/
## town_renn.scn, see VetFolk): on the clones' bones, with his own lengths, his
## coat cut and pressed for him alone. The bridge of his ship and the brig's
## cell both take him from here.

const AT := "res://assets/models/town_renn%s"
const SIZE := 1.045
const COAT := ["1d2027", "15171d", "0d0e11", "15171d", "4a3b2c", "1e2128", "1d2027", "15171d", "15171d", "15171d", "4a505a", "c3cad3"]
## What lies over what (metres nearer to the eye than it is, see town_cloth):
## coat, trousers, shoes, two that he hasn't got, collar's own, what hangs on
## him, three more, his buckle and the silver line.
const LIFT := [0.0, -0.045, -0.03, 0.0, 0.0, 0.003, 0.003, 0.0, 0.0, 0.0, 0.006, 0.005]

static var _body: PackedScene
static var _mats := {}


static func make(up: Node3D, at: Transform3D) -> TrooperRig:
	if _body == null:
		_body = load(AT % ".scn")
	var body := _body.instantiate() as Node3D
	var sk := body.get_node("Skeleton3D") as Skeleton3D
	sk.transform = Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO) * sk.transform
	var r := TrooperRig.new()
	r.armed = false
	r.outfit = "scientist"
	r._height = 1.83 * float(body.get_meta("k")) * SIZE
	r._model = body
	r.add_child(body)
	r.anim_set = "hub"
	r.anim = "unarmed_idle"
	var m := sk.get_node("town_mesh") as MeshInstance3D
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	m.set_surface_override_material(0, _wool())
	m.set_surface_override_material(1, _skin())
	m.set_surface_override_material(2, _glass())
	var f := ColdRennFace.new()
	f.name = "TownFace"
	f.rig = r
	sk.add_child(f)
	up.add_child(r)
	r.transform = at
	var s := Spare.new()
	s.name = "Spare"
	s.r = r
	r.add_child(s)
	spare_bones(r)
	return r


## (before anybody else's turn, wherever he sits: nobody has to think of it)
class Spare:
	extends Node
	var r: TrooperRig

	func _init() -> void:
		process_priority = -200

	func _process(_d: float) -> void:
		VetAboardRenn.spare_bones(r)


## What his face does (none: a rig that isn't him).
static func face(r: TrooperRig) -> ColdRennFace:
	return r.skeleton().get_node_or_null("TownFace") as ColdRennFace


## The lens: 1 as always, 0 out.
static func lens(r: TrooperRig, bright: float) -> void:
	var m := r.skeleton().get_node("town_mesh") as MeshInstance3D
	(m.get_surface_override_material(2) as ShaderMaterial).set_shader_parameter("power", bright)
	(m.get_surface_override_material(1) as ShaderMaterial).set_shader_parameter("power", bright)


## How light his skin is under this lamp (1 = as it is).
static func pale(r: TrooperRig, k: float) -> void:
	var m := r.skeleton().get_node("town_mesh") as MeshInstance3D
	for i in 2:
		(m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("skin", Vector3.ONE * k)


## Where he has his eyes and his glass (world), for a lamp or a camera.
static func head(r: TrooperRig) -> Transform3D:
	var sk := r.skeleton()
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("ValveBiped.Bip01_Head1"))


static func _wool() -> ShaderMaterial:
	if not _mats.has("coat"):
		var m := ShaderMaterial.new()
		m.shader = load(AT % "_coat.gdshader")
		var p := PackedColorArray()
		for c: String in COAT:
			p.append(Color(c))
		m.set_shader_parameter("body", load(AT % "_a.webp"))
		m.set_shader_parameter("body_n", load(AT % "_n.webp"))
		m.set_shader_parameter("weave", load("res://assets/models/town_weave.webp"))
		m.set_shader_parameter("weave_n", load("res://assets/models/town_weave_n.webp"))
		m.set_shader_parameter("pal", p)
		m.set_shader_parameter("lift", PackedFloat32Array(LIFT))
		_mats.coat = m
	return _mats.coat


static func _skin() -> ShaderMaterial:
	if not _mats.has("skin"):
		var m := ShaderMaterial.new()
		m.shader = load(AT % "_skin.gdshader")
		m.set_shader_parameter("face", load(AT % "_h.webp"))
		m.set_shader_parameter("face_n", load(AT % "_hn.webp"))
		_mats.skin = m
	return _mats.skin


static func _glass() -> ShaderMaterial:
	if not _mats.has("glass"):
		var m := ShaderMaterial.new()
		m.shader = load(AT % "_lens.gdshader")
		_mats.glass = m
	return _mats.glass


## A clip a clone has used already is read in for as many bones as he has, and
## he has more (his face, his coat): those stay as they are.
static func spare_bones(r: TrooperRig) -> void:
	var n := r.skeleton().get_bone_count()
	for c: Dictionary in PoseFlow._read.values():
		if (c.turns as Array).size() < n:
			(c.turns as Array).resize(n)
