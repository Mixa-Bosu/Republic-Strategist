class_name RunLids
extends Node3D
## Eyelids for a clone without his helmet: he blinks, and he can sleep. (The
## faces in the game have eyes, but nothing to shut them with.) Each lid is a
## cap of skin that turns down over its eye from under the brow.
##
##   var l := RunLids.on(rig)
##   l.shut = 1.0          asleep; 0.0: awake, and he blinks by himself

## The middle of each eye (his left one first), for a man of size 1, as his model
## stands at rest. They aren't quite as far from his nose, one as the other.
const EYES := [Vector3(0.0371, 1.6188, 0.1166), Vector3(-0.0277, 1.6188, 0.1166)]
const ROUND := 0.0229
const LOW := -48.0            # degrees: how far down a shut lid comes (behind the skin under his eye),
const LASHES := [-19.0, -13.5]      # where the line of his lashes is on it,
const TOP := 88.0             # and up to where it goes on
const OPENS := 84.0           # degrees it turns up out of the way
const FACE := "res://assets/models/face_clone.jpg"

static var _cap: ArrayMesh

var shut := 0.0
var rig: TrooperRig
var _lids: Array[Node3D] = []
var _now := 0.0
var _blink := 1.0             # seconds to the next, or under 0 while it lasts
var _head := -1


static func on(r: TrooperRig) -> RunLids:
	var l := RunLids.new()
	l.name = "Lids"
	l.rig = r
	r.add_child(l)
	l._head = int(r._bone.get("head", -1))
	for e: Vector3 in EYES:
		var n := Node3D.new()
		n.top_level = true
		l.add_child(n)
		var m := MeshInstance3D.new()
		m.mesh = _shape()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
		l._lids.append(n)
	l._blink = randf_range(0.5, 4.0)
	r.skeleton().skeleton_updated.connect(l._follow)
	return l


## The cap: a piece of a ball, skin all over but for the line of his lashes.
static func _shape() -> ArrayMesh:
	if _cap != null:
		return _cap
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(FACE)
	skin.albedo_color = Color(0.87, 0.80, 0.75)
	skin.roughness = 0.75
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lash := StandardMaterial3D.new()
	lash.albedo_color = Color("1a120c")
	lash.roughness = 0.9
	lash.cull_mode = BaseMaterial3D.CULL_DISABLED
	var at := func(round_: float, high: float, r: float) -> Vector3:
		return Vector3(sin(round_) * cos(high), sin(high), cos(round_) * cos(high)) * r
	var part := func(from: float, to: float, r: float, mat: Material, rows: int, bent: float) -> ArrayMesh:
		return RunDesk.grid(18, rows, func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.45, 1.45, u)
			# (its edge is bent, and so are the lashes: lowest in the middle)
			var y := lerpf(deg_to_rad(from), deg_to_rad(to), v) + 0.16 * pow(sin(a), 2.0) * lerpf(1.0, bent, v)
			return at.call(a, y, r + 0.0006 * sin(v * PI)), mat, Rect2(0.285, 0.335, 0.05, -0.03))
	var lid: ArrayMesh = part.call(LOW, TOP, ROUND, skin, 14, 0.0)
	var edge: ArrayMesh = part.call(LASHES[0], LASHES[1], ROUND + 0.0008, lash, 2, 1.0)
	_cap = lid
	_cap.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, edge.surface_get_arrays(0))
	_cap.surface_set_material(1, lash)
	return _cap


func _process(delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(1.8, 5.5)
	var to := maxf(shut, 1.0 if _blink < 0.0 else 0.0)
	_now = move_toward(_now, to, delta / (0.09 if shut < 0.5 else 0.5))


func _follow() -> void:
	var seen := _now > 0.03
	for l in _lids:
		l.visible = seen
	if not seen or _head < 0:
		return
	var sk := rig.skeleton()
	var rest := rig._to_model * sk.get_bone_global_rest(_head)
	var move := sk.global_transform * sk.get_bone_global_pose(_head) * rest.affine_inverse()
	for i in _lids.size():
		var k := rig.size()
		var b := Basis(Vector3.RIGHT, -deg_to_rad(OPENS) * (1.0 - TrooperRig.ease(_now)))
		_lids[i].global_transform = move * Transform3D(b.scaled(Vector3.ONE * k), (EYES[i] as Vector3) * k)
