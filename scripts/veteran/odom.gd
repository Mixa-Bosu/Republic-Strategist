class_name Odom
extends Node
## Ferris Odom, 71, once a lieutenant of customs, now on nights at the freight
## port for the pocket money. Lean, grey, dry and kind; a brown coat with the
## badges picked off, a shirt without a collar, slippers.
##
##   var o := Odom.make(place, Vector3(0, 0, 1), 90.0)
##   Odom.face(o).shut = true        his eyes stay closed
##   Odom.face(o).stare = true       he has forgotten to blink
##   Odom.face(o).worry = 1.0        what his brows do (0: at ease)
##   Odom.face(o).smile = 0.5        what the corners of his mouth do
##   VetFolk.face(o).speak(2.5)      his mouth moves for so long
##
## He is made the way the townspeople are (assets/models/town_odom.scn, see
## VetFolk): on the clones' bones, with his own lengths, in cloth that hangs in
## folds. More of his face moves than of theirs: brows, cheeks, upper lip and
## the corners of his mouth have bones of their own. His moustache sits on the
## bone of that lip.

const TALL := 1.72
const AT := "res://assets/models/town_odom%s"
const SIZE := 0.985                     ## the same length of leg as the clones' at 1.72 m
const DRESS := {"id": "odom", "size": SIZE, "dust": 0.10, "skin": Vector3(1.0, 1.0, 1.0), "looks": [
	["5b4431", "3a3733", "4a2f28", "8f8878", "4a3b2c", "8f8878", "5b4431", "4a2f28"]]}

static var _body: PackedScene
static var _mats := {}

var rig: TrooperRig
var shut := false: set = _set_shut      ## his eyes are closed, and stay so
var stare := false: set = _set_stare    ## he has forgotten to blink
var worry := 0.0: set = _set_worry
var smile := 0.35: set = _set_smile
var live: Mimic


static func make(up: Node3D, at := Vector3.ZERO, yaw := 0.0) -> TrooperRig:
	var r := figure()
	up.add_child(r)
	r.position = at
	r.rotation_degrees.y = yaw
	return r


## Himself, not in the tree yet. tall: smaller for a holotable.
static func figure(tall := TALL) -> TrooperRig:
	if _body == null:
		_body = load(AT % ".scn")
	var body := _body.instantiate() as Node3D
	var sk := body.get_node("Skeleton3D") as Skeleton3D
	sk.transform = Transform3D(Basis.from_scale(Vector3.ONE * SIZE * tall / TALL), Vector3.ZERO) * sk.transform
	var r := TrooperRig.new()
	r.armed = false
	r.outfit = "scientist"
	r._height = tall
	r._model = body
	r.add_child(body)
	r.anim_set = "hub"
	r.anim = "unarmed_idle"
	var m := sk.get_node("town_mesh") as MeshInstance3D
	m.set_surface_override_material(0, VetFolk._paint(DRESS, 0))
	m.set_surface_override_material(1, _mat("skin", {"face": "_h.webp", "face_n": "_hn.webp"}))
	m.set_surface_override_material(2, _mat("hair", {"strands": "_h.webp"}))
	var live_ := Mimic.new()
	live_.name = "TownFace"
	live_.rig = r
	sk.add_child(live_)
	var f := Odom.new()
	f.name = "OdomFace"
	f.rig = r
	f.live = live_
	r.add_child(f)
	return r


## The face of a rig that make() gave you.
static func face(r: TrooperRig) -> Odom:
	return r.get_node_or_null("OdomFace") as Odom


static func _mat(kind: String, pictures: Dictionary) -> ShaderMaterial:
	if not _mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load(AT % ("_" + kind + ".gdshader"))
		for k: String in pictures:
			m.set_shader_parameter(k, load(AT % pictures[k]))
		_mats[kind] = m
	return _mats[kind]


func _set_shut(on: bool) -> void:
	shut = on
	live.shut = on


func _set_stare(on: bool) -> void:
	stare = on
	live.stare = on


func _set_worry(k: float) -> void:
	worry = k
	live.worry = k


func _set_smile(k: float) -> void:
	smile = k
	live.smile = k


## His face at work: what every townsman's does, and brows, cheeks, lip and the
## corners of his mouth with it.
class Mimic extends VetFolk.Face:
	const SOFT := {"T_BrowL": 1.0, "T_BrowR": -1.0, "T_BrowM": 0.0, "T_Lip": 0.0, "T_CornL": 1.0, "T_CornR": -1.0, "T_CheekL": 1.0, "T_CheekR": -1.0}

	var stare := false
	var worry := 0.0
	var smile := 0.35
	var _soft := {}
	var _at := {}
	var _unit := 1.0
	var _w := 0.0
	var _s := 0.35
	var _flick := 0.0
	var _flick_to := 0.0
	var _next := 1.0
	var _wide := 0.0

	func _ready() -> void:
		super()
		var sk := get_skeleton()
		for n: String in SOFT:
			_soft[n] = sk.find_bone(n)
			_at[n] = sk.get_bone_rest(_soft[n])
		_unit = 1.0 / sk.transform.basis.get_scale().x

	## So far (metres, to his left, up, ahead) from where it lies at rest.
	func _shift(n: String, by: Vector3) -> void:
		var r: Transform3D = _at[n]
		get_skeleton().set_bone_pose_position(_soft[n], r.origin + r.basis * (by * _unit))

	func _process_modification_with_delta(delta: float) -> void:
		super(delta)
		_tail()

	## His coat behind. When he bends it falls from his seat, not from the
	## middle of his hips (it would creep in between his legs).
	func _tail() -> void:
		var i := get_skeleton().find_bone("T_SkB")
		var r := get_skeleton().get_bone_rest(i)
		var q := (_rest.T_SkB as Quaternion).inverse() * get_skeleton().get_bone_pose_rotation(i)
		var g := (_rest.T_SkF as Quaternion).inverse() * get_skeleton().get_bone_pose_rotation(_b.T_SkF)
		var b := clampf(-2.0 * atan2(q.x, q.w), 0.0, 1.2)
		var f := -2.0 * atan2(g.x, g.w)
		var seat := Vector3(0, -0.07, -0.135)
		var by := (seat - Quaternion(Vector3.RIGHT, -b) * seat) * (1.0 - smoothstep(1.0, 1.4, f))
		get_skeleton().set_bone_pose_position(i, r.origin + r.basis * (by * _unit))

	func _look(delta: float) -> void:
		if stare:
			_wait = maxf(_wait, 1.0)
			_blink = 0.0
			_hop = maxf(_hop, 0.5)
			_eye_to = Vector2.ZERO
		super(delta)
		var says := talk > 0.0
		_w = lerpf(_w, worry, 1.0 - exp(-3.0 * delta))
		_s = lerpf(_s, 0.0 if shut else smile, 1.0 - exp(-2.5 * delta))
		# his brows go up at a word now and then, and by themselves when he thinks
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(0.35, 1.1) if says else randf_range(1.8, 5.0)
			_flick_to = randf_range(0.0, 1.0) * (1.0 if says else 0.45) if randf() > 0.35 and not shut else 0.0
		_flick = lerpf(_flick, _flick_to, 1.0 - exp(-9.0 * delta))
		_wide = lerpf(_wide, (sin(_t * 9.1) + 0.6 * sin(_t * 14.7 + 2.0)) * 0.6 if says else 0.0, 1.0 - exp(-18.0 * delta))
		var up := _flick * 0.0032
		_shift("T_BrowM", Vector3(0, up * 0.8 + _w * 0.0042 + 0.0004, _w * 0.0006))
		for n: String in ["T_BrowL", "T_BrowR"]:
			_shift(n, Vector3(0, up + _w * 0.0006 - _s * 0.0004, 0))
		var drop := _mouth
		_shift("T_Lip", Vector3(0, drop * 0.0012 + _s * 0.0004, drop * 0.0006))
		for n: String in ["T_CornL", "T_CornR"]:
			var sd: float = SOFT[n]
			_shift(n, Vector3(sd * (_wide * 0.0022 + _s * 0.0020), -drop * 0.0046 + _s * 0.0030 - _w * 0.0012, -_s * 0.0006 - drop * 0.0008))
		for n: String in ["T_CheekL", "T_CheekR"]:
			var sd: float = SOFT[n]
			_shift(n, Vector3(sd * _s * 0.0008, _s * 0.0026 - drop * 0.0010, _s * 0.0012))
