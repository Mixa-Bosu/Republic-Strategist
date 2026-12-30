class_name RidgeCover
extends MeshInstance3D
## The army blanket off its peg: how it hangs there, and how it goes over a man
## who lies on the boards, drawn up to his chest by its top edge. It was moved as
## cloth beforehand (tools/bake_medic_blanket.py); this goes through its shapes.
##
##   var c := RidgeCover.make(place)
##   c.hangs(peg)               peg: where it's thrown over, +z out of the wall
##   c.lies(where, 0.0)         over his legs, where: his hips there, his head at +z
##   c.at = 2.0                 seconds of it: 0 to c.takes()
##   c.edge("l")                where a hand has hold of it then, in the space he lies in

const FILE := "res://assets/models/medic_blanket.res"
const A_SECOND := 12.0           ## shapes
const LETS_GO := 2.05            ## seconds till his hands are off it

const MOVES := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 wool = vec3(0.245, 0.215, 0.175);
uniform vec3 band = vec3(0.17, 0.10, 0.085);
// All the shapes of it one after the other, and which way it looks in each.
uniform sampler2D places : filter_nearest;
uniform sampler2D ways : filter_nearest;
uniform int points = 1;
uniform float shape = 0.0;
void vertex() {
	int wide = textureSize(places, 0).x;
	int a = VERTEX_ID + int(floor(shape)) * points;
	int b = VERTEX_ID + int(ceil(shape)) * points;
	ivec2 pa = ivec2(a % wide, a / wide);
	ivec2 pb = ivec2(b % wide, b / wide);
	float k = fract(shape);
	VERTEX = mix(texelFetch(places, pa, 0).xyz, texelFetch(places, pb, 0).xyz, k);
	NORMAL = normalize(mix(texelFetch(ways, pa, 0).xyz, texelFetch(ways, pb, 0).xyz, k) * 2.0 - 1.0);
}
"

var at := 0.0:
	set(v):
		at = clampf(v, 0.0, takes())
		_shape(at * A_SECOND)
var _shapes := 1                 # the last one is on the peg
var _grips := PackedVector3Array()


static func make(up: Node3D) -> RidgeCover:
	var c := RidgeCover.new()
	c.name = "Blanket"
	c.mesh = load(FILE)
	c._shapes = c.mesh.get_meta("shapes")
	c._grips = c.mesh.get_meta("grips")
	# (what it looks like is the other one's: RidgeKit.WOOL. The engine has turned the normals of its back already)
	var wool := RidgeKit.WOOL.substr(RidgeKit.WOOL.find("void fragment()")).replace("NORMAL = FRONT_FACING ? NORMAL : -NORMAL;", "")
	c.material_override = CineKit.shader_mat(MOVES + wool, {"weave": load("res://assets/models/poncho_weave.png"), "grime": load(LiveSet.GRIME),
		"places": c.mesh.get_meta("places"), "ways": c.mesh.get_meta("ways"), "points": c.mesh.get_meta("points")})
	c.custom_aabb = AABB(Vector3(-0.9, -1.3, -1.5), Vector3(1.8, 2.0, 2.4))
	up.add_child(c)
	return c


func takes() -> float:
	return (_shapes - 2) / A_SECOND


func hangs(peg: Transform3D) -> void:
	global_transform = peg
	_shape(_shapes - 1)


func lies(where: Transform3D, secs := INF) -> void:
	global_transform = where
	at = minf(secs, takes())


func _shape(n: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("shape", n)


func edge(s: String) -> Vector3:
	var f := clampf(at * A_SECOND, 0.0, _shapes - 2.001)
	var i := int(f) * 2 + (0 if s == "l" else 1)
	return _grips[i].lerp(_grips[mini(i + 2, _grips.size() - 1)], f - floorf(f))
