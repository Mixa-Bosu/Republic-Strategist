class_name UnitRing
extends MeshInstance3D
## The ring on the ground round a unit: whose it is, who is under orders, who
## lies bleeding. It follows the ground under him, and it is only there for the
## camera high above (BattleView.marks_in): down among the men it is away.

const SHADER := preload("res://scripts/battle/unit_ring.gdshader")
const MAN := 0.52              # metres
const TANK := 3.3
const LIP := 0.45              # a step higher than this is an edge, not a slope

static var _plane: PlaneMesh

var view: BattleView
var radius := MAN
var over := 0.0                # metres it hangs over the ground (Fighter._keep_ring)
var _mat := ShaderMaterial.new()
var _at := Vector3.INF         # where the ground was last looked at
var _shown := -1.0


func _init(of: BattleView, r := MAN) -> void:
	view = of
	radius = r
	_dress(self, _mat, r)


static func _dress(n: MeshInstance3D, m: ShaderMaterial, r: float) -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2, 2)
		_plane.subdivide_width = 9
		_plane.subdivide_depth = 9
	n.mesh = _plane
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = r + 0.5
	n.material_override = m
	m.shader = SHADER
	m.set_shader_parameter("radius", r)
	m.set_shader_parameter("reach", r + 0.18)


## The same as a mark on a level floor: a place to stand on.
static func on_floor(col: Color, r: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := ShaderMaterial.new()
	_dress(n, m, r)
	m.set_shader_parameter("tint", col)
	m.set_shader_parameter("pulse", 0.5)
	return n


## big: 1.0 as it is, more for the one under orders. pulse: he needs somebody.
func paint(col: Color, power: float, big := 1.0, pulse := false) -> void:
	_mat.set_shader_parameter("tint", col)
	_mat.set_shader_parameter("power", power)
	_mat.set_shader_parameter("pulse", 1.0 if pulse else 0.0)
	_mat.set_shader_parameter("radius", radius * big)
	_mat.set_shader_parameter("reach", radius * big + 0.18)
	_at = Vector3.INF


func _process(_delta: float) -> void:
	if _shown != view.marks_in:
		_shown = view.marks_in
		_mat.set_shader_parameter("shown", _shown)
		layers = 1 if _shown > 0.0 else 0
	if _shown > 0.0 and is_visible_in_tree() and global_position.distance_squared_to(_at) > 0.0004:
		_look()


## The ground on four sides of him.
func _look() -> void:
	_at = global_position
	var r: float = _mat.get_shader_parameter("radius")
	var h := PackedFloat32Array()
	for d: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var up := view.ground_height(_at.x + d.x * r, _at.z + d.y * r) + over - _at.y
		h.append(up if absf(up) < LIP * maxf(1.0, r) else 0.0)
	_mat.set_shader_parameter("mid", h[0])
	_mat.set_shader_parameter("lie", Vector4(h[1], h[2], h[3], h[4]))


## Drawn once too small to see, so that the first one doesn't stutter.
static func warm(of: BattleView, others: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var all := Node3D.new()
	of.camera.add_child(all)
	all.position = Vector3(0, 0, -1.0)
	var ring := ShaderMaterial.new()
	ring.shader = SHADER
	for m: Material in others + [ring]:
		var one := MeshInstance3D.new()
		one.mesh = QuadMesh.new()
		one.material_override = m
		one.scale = Vector3.ONE * 0.0004
		all.add_child(one)
	var tw := all.create_tween()
	tw.tween_interval(0.5)
	tw.tween_callback(all.queue_free)

