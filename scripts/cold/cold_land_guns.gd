class_name ColdLandGuns
extends Node3D
## The 38th's tanks, side by side in the mud with every gun on the black wall.
## They stand on their skids with the engines ticking over, or hang a hand
## above the ground when they're about to be used. One of them has been polished.
##
##   ColdLandGuns.make(place, polished)       eight of them along z = ROW
##   fire(i, at, from_left)                   one shell: flash, kick, dust from under her, the shell on its way
##   tick(dt)

const ROW := -9.4
const AT := [-31.8, -23.2, -14.6, -5.9, 5.9, 14.6, 23.2, 31.8]      ## the gap in the middle is the widest
const YAW := [3.0, -2.0, 1.5, -1.0, 2.0, -2.5, 1.0, -3.5]            ## degrees off straight ahead: parked by hand
const SHINE := 4                                                    ## which one has been polished
const MOUTH := Vector3(1.15, 1.28, 2.0)                             ## where a shell leaves her, left and right (hull space, front +z)
const FLOAT := 0.24
const SHELL := 150.0                                                ## metres a second

const TRACER := "
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void vertex() {
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec3 w = (VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz, 0.0)).xyz;
	vec2 on = length(w.xy) > 0.02 ? normalize(w.xy) : vec2(0.0, 1.0);
	float thin = max(0.30, -v.z * 0.008);
	float long_ = thin + length(w.xy) * 5.0;
	v.xy += on * VERTEX.y * long_ * 2.0 + vec2(-on.y, on.x) * VERTEX.x * thin * 2.0;
	VERTEX = v.xyz;
	POSITION = PROJECTION_MATRIX * v;
	MODELVIEW_MATRIX = mat4(1.0);
}
void fragment() {
	float d = max(0.0, 1.0 - length(UV - 0.5) * 2.0);
	ALBEDO = vec3(1.0, 0.62, 0.28) * pow(d, 2.0) * 1.3 + vec3(1.0, 0.92, 0.8) * smoothstep(0.55, 0.9, d) * 1.4;
}
"

signal fired(i: int)

var place: LiveLand
var _mm: MultiMesh
var hulls: Array[Node3D] = []
var up: Array = []                     ## how far off the ground each floats now, 0 to 1
var _kick: Array = []
var _kick_v: Array = []
var _side: Array = []
var _t := 0.0
var _flash: Array = []                 # [light, star, seconds]
var _shells: Array = []                # [node, from, to, seconds, whole, then]
var floats := false                    ## the engines are up
var shine: MeshInstance3D


static func make(p: LiveLand, warm: bool) -> ColdLandGuns:
	var g := ColdLandGuns.new()
	g.name = "Guns"
	g.place = p
	g.floats = warm
	p.add_child(g)
	for i in AT.size():
		var hull := Node3D.new()
		hull.position = p.on(AT[i], ROW)
		hull.rotation.y = PI + deg_to_rad(YAW[i])
		g.add_child(hull)
		var m := EnvProps.scene_part("field/tx130.glb", "tx130")
		hull.add_child(m)
		if i == SHINE:
			g._polish(m)
		g.hulls.append(hull)
		g.up.append(1.0 if warm else 0.0)
		g._kick.append(0.0)
		g._kick_v.append(0.0)
		g._side.append(1.0)
		p.solid(hull.position, Vector3(4.7, 2.4, 6.7), rad_to_deg(hull.rotation.y))
	g._stand(0.0)
	for k in 8:
		var l: OmniLight3D = null
		if k in [2, 3, 4, 5] and warm:
			l = ShipKit.lamp(g, Vector3.ZERO, Color("ffcf9a"), 0.0, 15.0, false)
			l.visible = false
		var s := CineKit.glow(4.6, Color("ffc27a"), 1.0)
		s.visible = false
		g.add_child(s)
		g._flash.append([l, s, 9.0])
	if warm:
		g._tracers()
	return g


## What a shell looks like on its way: a short hot streak.
func _tracers() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = CineKit.quad()
	_mm.instance_count = 16
	_mm.visible_instance_count = 0
	_mm.custom_aabb = AABB(Vector3(-160, -10, -140), Vector3(320, 40, 150))
	var m := MultiMeshInstance3D.new()
	m.multimesh = _mm
	m.material_override = CineKit.shader_mat(TRACER, {})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Tank `i` fires at `to`; the shell takes `secs`.
func fire(i: int, to: Vector3, secs := 0.65) -> void:
	_side[i] = -float(_side[i])
	var from := mouth(i)
	_kick_v[i] = float(_kick_v[i]) + 6.4
	_flash[i][2] = 0.0
	for k in 2:
		if _flash[i][k] != null:
			(_flash[i][k] as Node3D).position = from + Vector3(0, 0.0, -0.5)
	_shells.append([from, to, 0.0, secs])
	var near := absf(float(AT[i])) < 10.0
	Sfx.play_at("tank_cannon", hulls[i], -5.0 if near else -9.0, 0.06, 0.92, 0.0, -4.0)
	fired.emit(i)


func _fly(dt: float) -> void:
	for i in _flash.size():
		var f: Array = _flash[i]
		if f[2] > 1.2:
			continue
		f[2] = float(f[2]) + dt
		var k := exp(-float(f[2]) * 9.0)
		var s: Node3D = f[1]
		s.visible = k > 0.01
		s.scale = Vector3.ONE * (2.2 + 3.4 * k)
		CineKit.set_power(s, 1.5 * k)
		if f[0] != null:
			(f[0] as Light3D).visible = k > 0.01
			(f[0] as Light3D).light_energy = 5.5 * exp(-float(f[2]) * 6.5)
	if _mm == null:
		return
	var n := 0
	for e in _shells.duplicate():
		e[2] = float(e[2]) + dt
		var u := float(e[2]) / float(e[3])
		if u >= 1.0:
			_shells.erase(e)
			continue
		if n >= _mm.instance_count:
			break
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var way := (b - a).normalized()
		var at := a.lerp(b, u) + Vector3(0, 4.0 * 1.6 * u * (1.0 - u), 0)
		_mm.set_instance_transform(n, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), way), at))
		n += 1
	_mm.visible_instance_count = n


## Bulwark has been at her with a cloth: the same paint, and it gleams.
func _polish(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		shine = m
		for s in m.mesh.get_surface_count():
			var was := m.get_active_material(s) as BaseMaterial3D
			var mat := was.duplicate() as BaseMaterial3D
			mat.roughness = 0.10
			mat.roughness_texture = null
			mat.metallic = 0.42
			mat.metallic_texture = null
			mat.metallic_specular = 0.75
			mat.clearcoat_enabled = true
			mat.clearcoat = 1.0
			mat.clearcoat_roughness = 0.05
			mat.albedo_color = Color(1.16, 1.14, 1.10)
			m.set_surface_override_material(s, mat)


func _stand(dt: float) -> void:
	for i in hulls.size():
		var h := hulls[i]
		up[i] = move_toward(float(up[i]), 1.0 if floats else 0.0, dt / 2.2)
		var u := smoothstep(0.0, 1.0, float(up[i]))
		# A spring she sits on: a shell pushes her back and her nose up.
		_kick_v[i] = float(_kick_v[i]) + (-90.0 * float(_kick[i]) - 9.0 * float(_kick_v[i])) * dt
		_kick[i] = float(_kick[i]) + float(_kick_v[i]) * dt
		var k := float(_kick[i])
		var at: Vector3 = place.on(AT[i], ROW)
		var b := Basis(Vector3.UP, PI + deg_to_rad(YAW[i]))
		h.position = at + Vector3(0, lerpf(-0.05, FLOAT + 0.03 * sin(_t * 1.6 + i * 2.1), u), 0) - b.z * k * 0.55
		h.basis = b * Basis(Vector3.RIGHT, -k * 0.075 + 0.006 * u * sin(_t * 1.1 + i)) * Basis(Vector3.BACK, 0.006 * u * sin(_t * 0.9 + i * 1.7))


func mouth(i: int) -> Vector3:
	return hulls[i].transform * Vector3(MOUTH.x * float(_side[i]), MOUTH.y, MOUTH.z)


func tick(dt: float) -> void:
	_t += dt
	_stand(dt)
	_fly(dt)
