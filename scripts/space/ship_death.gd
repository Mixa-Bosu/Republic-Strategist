class_name ShipDeath
extends Node3D
## A big ship going down (v0.60): blasts run along her hull while her lights
## stutter out, then the reactor goes and she breaks in two. The halves drift
## apart with their torn edges glowing, and burn away.
##
## The halves are her own meshes, cut by a shader: everything on the wrong
## side of a ragged line is left out.

const HALF_SHADER := "
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 paint : source_color = vec4(1.0);
uniform float tri = 0.0;          // plating laid on from three sides (ShipSkin)
uniform float bump = 0.0;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_off = vec3(0.0);
uniform mat4 to_ship;             // the mesh's own space -> ship lengths
uniform float cut = 0.0;
uniform float keep = 1.0;         // which side of the cut this half is
uniform float heat = 1.0;
uniform float melt = 0.0;         // 0 whole .. 1 burned away
varying vec3 sp;
varying vec3 mp;
varying vec3 mn;

// After 'Noise - value - 3D' (shadertoy.com/view/4sfGzS), Copyright (c) 2013
// Inigo Quilez, MIT licence: the text is in licence_texts.gd.
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	sp = (to_ship * vec4(VERTEX, 1.0)).xyz;
	mp = VERTEX;
	mn = NORMAL;
}

void fragment() {
	float n = noise(sp * 26.0) * 0.6 + noise(sp * 70.0) * 0.4;
	float slab = noise(vec3(sp.xy * 9.0, 3.0));
	float e = (sp.z - cut) * keep + (slab - 0.5) * 0.13 + (n - 0.5) * 0.05;
	if (e < 0.0) { discard; }
	float m = noise(sp * 15.0) * 0.65 + noise(sp * 48.0) * 0.35;
	// She burns away from the wound outwards.
	float gone = melt * 1.35 - clamp(e, 0.0, 0.6) * 0.5;
	if (m < gone) { discard; }
	vec3 col;
	if (tri > 0.5) {
		vec3 a = abs(mn);
		vec3 p = mp * uv_scale;
		col = (a.y > a.x && a.y > a.z ? texture(tex, p.xz) : (a.x > a.z ? texture(tex, p.zy) : texture(tex, p.xy))).rgb;
	} else {
		vec2 uv = UV * uv_scale.xy + uv_off.xy;
		col = texture(tex, uv).rgb;
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(bumps, uv).rgb, bump);
	}
	col *= paint.rgb;
	float wound = exp(-e * 26.0);
	float edge = smoothstep(gone + 0.07, gone, m) * step(0.001, melt);
	vec3 fire = mix(vec3(0.9, 0.12, 0.01), vec3(1.9, 0.85, 0.25), clamp(wound * n * 2.0, 0.0, 1.0));
	if (FRONT_FACING) {
		ALBEDO = col * mix(0.12, 1.0, smoothstep(0.0, 0.11, e)) * (1.0 - melt * 0.6);
		EMISSION = fire * (wound * wound * n * 1.8 * heat + edge * 1.6);
	} else {
		// Looking into her: dark decks with fires on them.
		float deck = step(0.72, fract(sp.y * 60.0)) * 0.6 + 0.4;
		ALBEDO = vec3(0.045, 0.042, 0.04) * deck;
		NORMAL = -NORMAL;
		EMISSION = fire * (exp(-e * 9.0) * smoothstep(0.38, 0.8, n) * 1.5 * heat + edge);
	}
	ROUGHNESS = 0.75;
	METALLIC = 0.1;
}
"

const LONG := 8.5       ## seconds after she breaks until nothing is left

var rig: ShipRig
var fx: SpaceFx
var cam: BattleCam
var drift := Vector3.ZERO
var size := 1.0
var _t := 0.0
var _break_at := 1.8
var _broke := false
var _next := 0.0
var _halves: Array = []   ## {node, mats, vel, axis, rate, mid}
var _cut := 0.0
var _roll := 1.0


## Takes the rig over (it must already be in the tree) and plays her death.
static func begin(of: ShipRig, with: SpaceFx, view: BattleCam, going: Vector3) -> ShipDeath:
	var d := ShipDeath.new()
	d.rig = of
	d.fx = with
	d.cam = view
	d.drift = going.limit_length(0.8)
	d.size = of.size
	of.add_sibling(d)
	var at := of.global_transform
	of.get_parent().remove_child(of)
	d.add_child(of)
	of.global_transform = at
	d._break_at = clampf(0.9 + of.size * 0.22, 1.2, 2.6)
	d._roll = [-1.0, 1.0].pick_random()
	d._cut = randf_range(-0.1, 0.14)
	of.engines(false, 0.0)
	if of.lamps:
		of.lamps.off_at = fx_time(with)
	return d


static func fx_time(with: SpaceFx) -> float:
	return with.now


## Where a camera should look (she keeps drifting).
func middle() -> Node3D:
	return rig


func frame(dt: float) -> void:
	_t += dt
	rig.position += drift * dt
	if not _broke:
		rig.tilt.rotation.z += 0.05 * _roll * dt * (0.4 + _t)
		rig.tilt.rotation.x -= 0.025 * dt * (0.4 + _t)
		rig.frame(fx.now, dt)
		_next -= dt
		if _next <= 0.0:
			# Quicker and quicker, and closing in on where she will break.
			var u := clampf(_t / _break_at, 0.0, 1.0)
			_next = lerpf(0.26, 0.07, u)
			var p := ShipSkin.pick(rig.kind)
			for i in 4:
				var q := ShipSkin.pick(rig.kind)
				if absf((q[0] as Vector3).z - _cut) < absf((p[0] as Vector3).z - _cut) and randf() < u + 0.2:
					p = q
			var at := rig.to_world(rig.on_hull(p[0]))
			var out := (rig.tilt.global_basis * (p[1] as Vector3)).normalized()
			fx.pop(at, size * randf_range(0.05, 0.11), out * size * 0.12 + drift)
			Sfx.play("hull_hit", -2.0, 0.12)
			rig.burn(p)
		if _t >= _break_at:
			_break()
		return
	var u := (_t - _break_at) / LONG
	for h in _halves:
		var n: Node3D = h.node
		n.position += h.vel * dt
		n.rotate(h.axis, float(h.rate) * dt)
		h.vel *= 1.0 - 0.06 * dt
		for m in h.mats:
			m.set_shader_parameter("heat", maxf(0.0, 1.25 - u * 1.3))
			m.set_shader_parameter("melt", smoothstep(0.42, 1.0, u))
		if randf() < dt * lerpf(9.0, 1.0, u):
			# Fires on the torn end.
			var at: Vector3 = n.global_transform * (Vector3(randfn(0, 0.05), randfn(0, 0.03), _cut + randf_range(0.0, 0.12) * float(h.keep)) * size - (h.mid as Vector3))
			if randf() < 0.22:
				fx.pop(at, size * randf_range(0.03, 0.07), h.vel)
			else:
				fx.fire(at, size * randf_range(0.06, 0.14), randf_range(0.7, 1.3), h.vel * 0.7)
	if u >= 1.0:
		queue_free()


func done() -> bool:
	return _broke and (_t - _break_at) >= LONG


func _break() -> void:
	_broke = true
	var core := rig.to_world(Vector3(0, 0, _cut) * size)
	fx.blast(core, size * 0.42, drift)
	fx.flash(core, size * 1.6, Color(0.75, 0.86, 1.0), 0.45, 0.8)
	fx.shards(core, 44, size * 0.032, size * 0.55, 7.0, drift)
	for i in 5:
		fx.pop(rig.to_world(Vector3(0, 0, _cut + randf_range(-0.28, 0.28)) * size), size * randf_range(0.08, 0.16), drift, 0.12 + i * 0.13)
	if cam:
		cam.shake(0.75 + size * 0.05, core)
	Sfx.play("boom_ship", 0.0 if cam and cam.global_position.distance_to(core) < 30.0 else -5.0, 0.04)
	var lie := rig.tilt.global_transform
	for keep in [1.0, -1.0]:
		var made := _half(keep)
		add_child(made.node)
		made.node.global_transform = lie * Transform3D(Basis.IDENTITY, made.mid)
		var away: Vector3 = lie.basis.z.normalized() * keep
		made.vel = drift + (away + Vector3(randfn(0, 0.2), randfn(0, 0.22), randfn(0, 0.2))) * size * 0.075
		made.axis = (lie.basis.x.normalized() * keep + Vector3(randfn(0, 0.3), randfn(0, 0.3), randfn(0, 0.3))).normalized()
		made.rate = -randf_range(0.09, 0.2)
		_halves.append(made)
	rig.visible = false


## One half of her: copies of her meshes, turning about the half's own middle.
func _half(keep: float) -> Dictionary:
	var node := Node3D.new()
	var mid := Vector3(0, 0, _cut + keep * 0.24) * size
	var mats: Array = []
	var inv := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / size), Vector3.ZERO)
	for mi in rig.model.find_children("*", "MeshInstance3D", true, false):
		var src := mi as MeshInstance3D
		if src.mesh == null or not src.visible:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = src
		while n != rig.tilt:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var piece := MeshInstance3D.new()
		piece.mesh = src.mesh
		piece.transform = Transform3D(Basis.IDENTITY, -mid) * xf
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in src.mesh.get_surface_count():
			var m := src.get_active_material(i) as BaseMaterial3D
			var sm := CineKit.shader_mat(HALF_SHADER, {"to_ship": inv * xf, "cut": _cut, "keep": keep})
			if m:
				sm.set_shader_parameter("paint", m.albedo_color)
				if m.albedo_texture:
					sm.set_shader_parameter("tex", m.albedo_texture)
				if m.normal_enabled and m.normal_texture:
					sm.set_shader_parameter("bumps", m.normal_texture)
					sm.set_shader_parameter("bump", 1.0)
				sm.set_shader_parameter("tri", 1.0 if m.uv1_triplanar else 0.0)
				sm.set_shader_parameter("uv_scale", m.uv1_scale)
				sm.set_shader_parameter("uv_off", m.uv1_offset)
			elif src.get_active_material(i) is ShaderMaterial:       # (HullPaint's plating or ShipSkin's: its colour, and plain plates)
				var base = (src.get_active_material(i) as ShaderMaterial).get_shader_parameter("base")
				if base is Color:
					sm.set_shader_parameter("paint", base)
					sm.set_shader_parameter("tex", load(ShipSkin.PANELS))
					sm.set_shader_parameter("tri", 1.0)
					sm.set_shader_parameter("uv_scale", (inv * xf).basis.get_scale() * 4.0)
			piece.set_surface_override_material(i, sm)
			mats.append(sm)
		node.add_child(piece)
	return {"node": node, "mats": mats, "keep": keep, "mid": mid, "vel": Vector3.ZERO, "axis": Vector3.RIGHT, "rate": 0.1}
