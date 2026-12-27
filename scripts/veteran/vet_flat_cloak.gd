class_name VetFlatCloak
extends PonchoCloth
## The 83rd's cloak on a man who is going to take it off. It hangs on him as it
## does on everybody (PonchoCloth moves it), until both his hands have it by
## the collar: then the collar is where his hands are, up over his helmet and
## down in front of him, and the rest of the cloth comes after. At last it is
## laid over a chair, and there it stays.
##
##   var c := VetFlatCloak.on(rig)        a rig made with look(role): he has it on, all his kit under it
##   c.collar("l")                        where that hand takes it (world)
##   c.grab()                             the collar goes with his palms from now on
##   c.bare()                             what was under it shows
##   c.bunch(0.3)                         the collar gathered in his hands
##   c.lay(chair, "left", 0.8)            over that chair's back, at its left ("right": beside it)
##   VetFlatCloak.lying(up, chair_at, "left", whose)     one that lies there already

const NET := "shader_type spatial; render_mode cull_disabled;
uniform sampler2D net : filter_nearest, repeat_disable;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weave : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 metres = vec2(2.24, 2.127);
uniform float inside = 1.15;        // (off him the lining is no longer in his shade: you see it by the lamps)
uniform float outside = 1.1;
void vertex() {
	ivec2 size = textureSize(net, 0);
	vec2 g = clamp(UV2, vec2(0.0), vec2(size) - vec2(3.001));
	ivec2 b = ivec2(floor(g));
	vec2 f = g - vec2(b);
	vec2 e = 1.0 - f;
	vec4 wx = vec4(e.x * e.x * e.x, 3.0 * f.x * f.x * f.x - 6.0 * f.x * f.x + 4.0, 3.0 * e.x * e.x * e.x - 6.0 * e.x * e.x + 4.0, f.x * f.x * f.x) / 6.0;
	vec4 wy = vec4(e.y * e.y * e.y, 3.0 * f.y * f.y * f.y - 6.0 * f.y * f.y + 4.0, 3.0 * e.y * e.y * e.y - 6.0 * e.y * e.y + 4.0, f.y * f.y * f.y) / 6.0;
	vec4 dx = vec4(-e.x * e.x, 3.0 * f.x * f.x - 4.0 * f.x, -3.0 * e.x * e.x + 4.0 * e.x, f.x * f.x) * 0.5;
	vec4 dy = vec4(-e.y * e.y, 3.0 * f.y * f.y - 4.0 * f.y, -3.0 * e.y * e.y + 4.0 * e.y, f.y * f.y) * 0.5;
	vec3 at = vec3(0.0); vec3 u = vec3(0.0); vec3 v = vec3(0.0);
	for (int j = 0; j < 4; j++) { for (int i = 0; i < 4; i++) {
		vec3 p = texelFetch(net, min(b + ivec2(i, j), size - ivec2(1)), 0).xyz;
		at += p * wx[i] * wy[j]; u += p * dx[i] * wy[j]; v += p * wx[i] * dy[j];
	} }
	VERTEX = at;
	NORMAL = normalize(cross(u, v) + vec3(0.0, 1e-6, 0.0));
	TANGENT = normalize(u + vec3(1e-6)); BINORMAL = normalize(v + vec3(1e-6));
}
void fragment() {
	vec4 c = texture(paint, UV);
	vec4 w = texture(weave, UV * metres / 0.05);
	c.rgb *= mix(1.0, w.a * 1.56, 0.62);
	vec3 n = texture(bumps, UV).xyz * 2.0 - 1.0;
	n.xy += (w.xy * 2.0 - 1.0) * 0.34;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(UV);
	vec2 uy = dFdy(UV);
	float turned = ux.x * uy.y - uy.x * ux.y;
	vec3 along = normalize((px * uy.y - py * ux.y) * sign(turned) + vec3(0.000001));
	vec3 down = normalize((py * ux.x - px * uy.x) * sign(turned) + vec3(0.000001));
	NORMAL = normalize(along * n.x - down * n.y + NORMAL * max(n.z, 0.2));
	ALBEDO = FRONT_FACING ? c.rgb * outside : c.rgb * inside;
	ROUGHNESS = 0.92; SPECULAR = 0.22; RIM = 0.18; RIM_TINT = 0.6;
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
}"
const SHEET := "res://assets/models/poncho_sheet_bare.res"
const HELMET := 0.155         # how far round the middle of his helmet the cloth stays
const HEAD_AT := Vector3(0, 0.085, 0.02)

var hidden: Array = []        # what he has on under it
var whose := ""
var gone := false             # it isn't his any more
var _grabbed := 0.0           # 0 round his neck .. 1 in his hands
var _grabs := false
var _off := 0.0               # how much light comes at its inside
var _ring := {}               # knot -> [which hand has it, how far from that hand it is as he wears it (his chest's space)]
var _small := 1.0
var _small_to := 1.0
var _small_secs := 0.4
var _laid := {}
var _skull := Vector3.INF
var _hands_now := {}


## The look of one of them with the cloak over all of his kit.
static func look(role: String) -> String:
	var l := VetMen.look(role)
	if not l.begins_with("clone_unassigned:"):
		return l
	# (a backpack with straps would hold the cloth down for good)
	if String(Bodygroups.decode(l.trim_prefix("clone_unassigned:")).back) == "radio":
		l = VetMen.look_with(l, "back", "none")
	return VetMen.look_with(l, "poncho", "true")


## Takes over the cloth that TrooperRig hung on him. null: he has none.
static func on(rig: TrooperRig) -> VetFlatCloak:
	var old: PonchoCloth = null
	for c in rig.get_children():
		if c is PonchoCloth:
			old = c
	if old == null:
		return null
	var c := VetFlatCloak.new()
	c.name = "Cloak"
	c._scarf = old._scarf
	var mi := old._mi
	rig.remove_child(old)
	old.free()
	c.whose = String(Bodygroups.decode(rig.outfit).get("cloth", ""))
	if not c.wear(rig, rig.skeleton(), mi):
		c.free()
		return null
	rig.add_child(c)
	c._under()
	# (you don't see his rifle through the cloth, and it doesn't come through it)
	rig.gun_away = rig.slung > 0.5
	return c


## Nothing sticks out through it while he has it on.
func _under() -> void:
	for m: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		var rule: Array = Bodygroups.MESHES.get(String(m.name), [])
		if rule.is_empty() or not m.visible:
			continue
		if rule[0] in Bodygroups.UNDER_PONCHO or rule[0] == "back":
			hidden.append(m)
			m.visible = false


func bare() -> void:
	for m: MeshInstance3D in hidden:
		m.visible = true
	hidden = []
	(_rig as TrooperRig).gun_away = false


func _is_left(i: int) -> bool:
	return _x[i] > 0.0


## Where that hand has the collar: beside his neck (world).
func collar(s: String) -> Vector3:
	var best := Vector3.ZERO
	var out := -1.0
	for i in _held:
		var x := _x[i] * (1.0 if s == "l" else -1.0)
		if x > out:
			out = x
			best = _to[3] * _lies_home(i)
	return _rig.global_transform * best


var _home := PackedVector3Array()

func _lies_home(i: int) -> Vector3:
	return _home[i] if not _home.is_empty() else _lies[i]


## From now on it goes where his hands go.
func grab() -> void:
	_done()
	_home = _lies.duplicate()
	for s in ["l", "r"]:
		var at := _rig.global_transform.affine_inverse() * collar(s)
		for i in _held:
			if _is_left(i) == (s == "l"):
				_ring[i] = [s, _to[3] * _home[i] - at]
		_hands_now[s] = _rig.global_transform.affine_inverse() * (_rig as TrooperRig).palm_point(s)
	_grabs = true
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = NET
	_dress_up(m, whose)
	m.set_shader_parameter("net", _tex)
	m.set_shader_parameter("inside", 0.42)
	m.set_shader_parameter("outside", 1.0)
	_mat = m
	_mi.material_override = m


static func _dress_up(m: ShaderMaterial, who: String) -> void:
	var his := "" if who == "" else "_" + who
	m.set_shader_parameter("paint", load("res://assets/models/poncho%s_bare.png" % his))
	m.set_shader_parameter("bumps", load("res://assets/models/poncho%s_n.png" % his))
	m.set_shader_parameter("weave", load("res://assets/models/poncho_weave.png"))


## The collar gathered up: that much of its width is left.
func bunch(to: float, secs := 0.4) -> void:
	_small_to = to
	_small_secs = secs


## The scarf goes with it.
func scarf_off() -> void:
	if _scarf != null:
		_scarf.visible = false
	_scarf = null


# ---------------------------------------------------------------- every frame

func _look() -> void:
	super()
	var r := _rig as TrooperRig
	var inv := r.global_transform.affine_inverse()
	_skull = inv * (r.bone_pos("head")) + (inv.basis * (r.bone_basis("head") * Vector3.ZERO)) + HEAD_AT * _k
	if not _grabs:
		return
	var dt := maxf(_dt, 1.0 / 60.0)
	_grabbed = minf(1.0, _grabbed + dt / 0.18)
	_small = move_toward(_small, _small_to, dt / _small_secs)
	_off = minf(1.0, _off + dt / 2.2)
	_mat.set_shader_parameter("inside", lerpf(0.42, 1.15, _off))
	_mat.set_shader_parameter("outside", lerpf(1.0, 1.1, _off))
	var pack := _to[3].affine_inverse()
	for s in ["l", "r"]:
		_hands_now[s] = inv * r.palm_point(s)
	if not _laid.is_empty():
		return
	for i: int in _ring:
		var e: Array = _ring[i]
		var by: Vector3 = _hands_now[e[0]] + (e[1] as Vector3) * _small
		var neck := _to[3] * _home[i]
		_lies[i] = pack * neck.lerp(by, TrooperRig.ease(_grabbed))


## (and it doesn't go through his helmet)
func _keep_off() -> void:
	super()
	if not _grabs or _skull == Vector3.INF:
		return
	var wide := HELMET * _k
	for i in _n:
		if _is_held[i] == 1:
			continue
		var o := _p[i] - _skull
		var l := o.length_squared()
		if l < wide * wide and l > 0.0001:
			_p[i] = _skull + o * (wide / sqrt(l))
			_near[i] = 2


# ---------------------------------------------------------------- down it goes

## Over a chair, and there it stays. `chair`: where that stands. secs: how long
## it takes from his hands.
func lay(chair: Transform3D, how: String, secs := 0.8) -> void:
	_done()
	var to := _drape(how)
	var world := _rig.global_transform
	var from := PackedVector3Array()
	var goal := PackedVector3Array()
	for i in _n:
		from.append(world * _p[i])
		goal.append(chair * (to[i] as Vector3))
	gone = true
	# it's a thing of its own now
	_sk.skeleton_updated.disconnect(_hang)
	set_process(false)
	var up := _rig.get_parent()
	_mi.reparent(up, false)
	_mi.transform = Transform3D.IDENTITY
	_mi.visible = true
	_mi.custom_aabb = AABB(chair.origin - Vector3(1.6, 0.1, 1.6), Vector3(3.2, 2.4, 3.2))
	_laid = {"from": from, "goal": goal, "t": 0.0, "secs": secs}
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t = minf(1.0, t + minf(get_process_delta_time(), 0.1) / secs)
		for i in _n:
			# (what he holds is there first, the ends of it last)
			var late := clampf(_far[i] / _k * 0.28, 0.0, 0.35)
			var u := TrooperRig.ease(clampf((t - late) / (1.0 - 0.35), 0.0, 1.0))
			var a := from[i]
			var b := goal[i]
			_p[i] = a.lerp(b, u) + Vector3(0, 0.16 * sin(PI * u) * (1.0 - late), 0)
			_v[i] = Vector3.ZERO
		_owed = 0.0
		_lay_out()
		_new = true
	_laid = {}
	_show_last()


func _show_last() -> void:
	_new = true
	_show()
	RenderingServer.frame_pre_draw.disconnect(_show)


static var _known := {}

## Every knot of a cloak that lies over the third chair's back (the chair's own
## space).
static func _drape(how: String) -> PackedVector3Array:
	if not _known.has(how):
		var raw := Marshalls.base64_to_raw(VetFlatDrapes.OVER[how])
		var out := PackedVector3Array()
		for i in raw.size() / 6:
			out.append(Vector3(raw.decode_s16(i * 6), raw.decode_s16(i * 6 + 2), raw.decode_s16(i * 6 + 4)) / 10000.0)
		_known[how] = out
	return _known[how]


## One that has been lying there since he came in.
static func lying(up: Node3D, chair: Transform3D, how: String, who := "") -> MeshInstance3D:
	var mesh: Mesh = load(SHEET)
	var c := VetFlatCloak.new()
	var net: Dictionary = mesh.get_meta("net")
	c._cols = net.cols
	c._rows = net.rows
	c._n = c._cols * c._rows
	for p in _drape(how):
		c._p.append(chair * p)
	c._v.resize(c._n)
	c._data.resize((c._cols + 2) * (c._rows + 2) * 4)
	c._lay_out()
	var img := Image.create_from_data(c._cols + 2, c._rows + 2, false, Image.FORMAT_RGBAF, c._bytes)
	c.free()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = NET
	_dress_up(m, who)
	m.set_shader_parameter("net", ImageTexture.create_from_image(img))
	var mi := MeshInstance3D.new()
	mi.name = "Cloak_" + how
	mi.mesh = mesh
	mi.material_override = m
	mi.custom_aabb = AABB(chair.origin - Vector3(1.0, 0.1, 1.0), Vector3(2.0, 1.3, 2.0))
	up.add_child(mi)
	return mi
