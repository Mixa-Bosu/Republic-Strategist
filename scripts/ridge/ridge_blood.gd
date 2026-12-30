class_name RidgeBlood
extends RefCounted
## Blood on a man, over his paint and the mud on it: on a glove, or on a plate
## and down it. It lies where it is on him as he stands at rest (TrooperMud
## gives every point of him that), so it goes wherever he goes.
##
##   var b := RidgeBlood.on_glove(rig, "r")
##   b.wet = 1.0            how much of it there is, 0 to 1
##   b.wiped = 1.0          wiped off: streaks of it are left

const SHADER := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
#include \"res://scripts/battle/mud.gdshaderinc\"
uniform vec3 from = vec3(0.0);        // the line it lies round, and how far from it
uniform vec3 to = vec3(0.0, 1.0, 0.0);
uniform vec3 wide = vec3(0.05, 0.05, 0.02);      // at the one end, at the other, and how ragged it is
uniform vec3 out_of = vec3(0.0);      // (the side of him it is on)
uniform float wet = 0.0;
uniform float wiped = 0.0;
varying vec3 p;
void vertex() { p = CUSTOM0.xyz; }
void fragment() {
	vec3 ab = to - from;
	float s = clamp(dot(p - from, ab) / dot(ab, ab), 0.0, 1.0);
	float d = distance(p, from + ab * s) + (mud_noise(p * 95.0) - 0.5) * wide.z * 2.0 + (mud_noise(p * 310.0) - 0.5) * wide.z;
	float r = mix(wide.x, wide.y, s) * smoothstep(0.0, 0.35, wet) * mix(0.72, 1.0, wet);
	float k = 1.0 - smoothstep(r - 0.010, r, d);
	// (wiped, what is left of it lies along his fingers)
	vec3 q = p - normalize(ab) * dot(p, normalize(ab)) * 0.88;
	float streak = smoothstep(0.42, 0.72, mud_noise(q * 230.0) * 0.6 + mud_noise(q * 90.0) * 0.4);
	k *= mix(1.0, 0.16 + 0.62 * streak, wiped);
	if (dot(out_of, out_of) > 0.0) {
		vec3 side = normalize(cross(dFdx(p), dFdy(p)));
		k *= smoothstep(-0.05, 0.30, abs(dot(side, out_of)));
	}
	float deep = smoothstep(r, r * 0.35, d);
	ALBEDO = mix(vec3(0.21, 0.014, 0.010), vec3(0.105, 0.004, 0.004), deep * (1.0 - 0.6 * wiped));
	ROUGHNESS = mix(0.20, 0.62, wiped);
	SPECULAR = mix(0.55, 0.20, wiped);
	ALPHA = k * mix(0.96, 0.80, wiped) * step(1e-8, dot(p, p));
}
"

var mat: ShaderMaterial
var wet := 0.0:
	set(v):
		wet = v
		mat.set_shader_parameter("wet", v)
var wiped := 0.0:
	set(v):
		wiped = v
		mat.set_shader_parameter("wiped", v)


## Round the line from a to b (on him at rest, his own space).
static func along(rig: TrooperRig, a: Vector3, b: Vector3, wide: Vector3, side := Vector3.ZERO) -> RidgeBlood:
	var o := RidgeBlood.new()
	o.mat = CineKit.shader_mat(SHADER, {"from": a, "to": b, "wide": wide, "out_of": side})
	o.mat.render_priority = -105       # over the mud
	var near := AABB(a, Vector3.ZERO).expand(b).grow(maxf(wide.x, wide.y) + 0.03)
	for mi: MeshInstance3D in rig.get_meta("mud_on", []):
		if is_instance_valid(mi) and _is_there(mi, near):
			o._over(mi)
	return o


## (a second one goes over the first)
func _over(mi: MeshInstance3D) -> void:
	if mi.material_overlay == null:
		mi.material_overlay = mat
		return
	var m := mi.material_overlay
	while m.next_pass != null and m != mat:
		m = m.next_pass
	if m != mat:
		m.next_pass = mat


static func _is_there(mi: MeshInstance3D, near: AABB) -> bool:
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_CUSTOM0] == null:
			continue
		var at: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		for i in range(0, at.size() - 2, 9):
			if near.has_point(Vector3(at[i], at[i + 1], at[i + 2])):
				return true
	return false


## His palm and his fingers.
static func on_glove(rig: TrooperRig, s: String) -> RidgeBlood:
	var sk := rig.skeleton()
	var to := rig._to_model
	var hand := to * sk.get_bone_global_rest(rig._bone[s + "_hand"]).origin
	var mid := to * sk.get_bone_global_rest(rig._fingers[s + "_mid1"]).origin
	var way := (mid - hand).normalized()
	return along(rig, hand + way * 0.045, mid + way * 0.075, Vector3(0.050, 0.052, 0.012))
