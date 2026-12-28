class_name CineRenn
extends RefCounted
## Two shots for the hunt over Umbara (scripts/cold). The chase: General Renn's
## small shuttle runs for it, the Mixoo-1 comes round the edge of the planet
## right behind him and shoots his engines out, one and then the other, and he
## hangs there and turns while everybody talks. And the crossing: the attack
## shuttle goes over to him and locks on, her nose door to the door at his tail.
##
## Both are built in metres (the space shots otherwise use 1 unit = 10 m),
## because the two shuttles are. The ships stay near the origin, bow to -Z, and
## Umbara lies under and behind them.

const COLD := Color(0.62, 0.84, 1.0)        ## our lamps and engines
const PALE := Color(0.86, 0.93, 1.0)        ## his: cold white
const RED := Color(1.0, 0.16, 0.08)
const SPARK := Color(1.0, 0.72, 0.36)
const GUN := Color(0.42, 0.72, 1.0)         ## the Mixoo-1's guns

## Her plating, drawn from where a point sits on her (metres): plates of
## different lengths in courses, seams between them, a little dirt running aft.
## Her model has flat colours, which look like paper this close.
const PLATES := "
shader_type spatial;
uniform vec3 col : source_color = vec3(0.6);
uniform mat4 on_ship;
uniform float rough = 0.55;
varying vec3 p;
varying vec3 n;
float h2(vec2 v) { v = fract(v * vec2(123.34, 456.21)); v += dot(v, v + 45.32); return fract(v.x * v.y); }
float soft(vec2 v) {
	vec2 i = floor(v), f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	p = (on_ship * vec4(VERTEX, 1.0)).xyz;
	n = normalize(mat3(on_ship) * NORMAL);
}
void fragment() {
	vec3 a = abs(normalize(n));
	// (along the ship first, whichever way the face looks)
	vec2 uv = a.z > max(a.x, a.y) ? p.xy : (a.y > a.x ? vec2(p.z, p.x) : vec2(p.z, p.y));
	// (courses come in pairs, and only some of them have cross seams)
	float row = floor(uv.y / 2.6);
	float wide = 7.0 + 15.0 * h2(vec2(floor(row / 2.0), 3.0));
	float along = uv.x / wide + h2(vec2(floor(row / 2.0), 9.0));
	vec2 cell = vec2(floor(along), row);
	float tone = 0.86 + 0.20 * h2(cell + 0.5);
	vec2 edge = vec2(min(fract(along), 1.0 - fract(along)) * wide, min(fract(uv.y / 2.6), 1.0 - fract(uv.y / 2.6)) * 2.6);
	float px = max(length(fwidth(uv)), 0.0001);
	float seam = 1.0 - smoothstep(0.04, 0.04 + px, edge.y);
	seam = max(seam * step(0.45, h2(vec2(row, 1.0))), 1.0 - smoothstep(0.04, 0.04 + px, edge.x));
	seam *= clamp(0.35 / px, 0.0, 1.0);
	float dirt = soft(vec2(uv.x * 0.09, uv.y * 0.7)) * 0.6 + soft(uv * 0.8) * 0.4;
	float hatch = step(0.86, h2(cell + 7.7)) * step(0.35, fract(uv.y * 2.4)) * clamp(0.25 / px, 0.0, 1.0);
	ALBEDO = col * tone * (1.0 - 0.42 * seam) * mix(0.72, 1.05, dirt) * (1.0 - 0.3 * hatch);
	ROUGHNESS = rough + 0.25 * dirt;
	METALLIC = 0.25;
	SPECULAR = 0.45;
}
"

## The bridge's big windows: panes with frames between them, people's light.
const BRIDGE := "
shader_type spatial;
render_mode unshaded;
uniform mat4 on_ship;
varying vec3 p;
varying vec3 n;
void vertex() { p = (on_ship * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(on_ship) * NORMAL); }
void fragment() {
	vec3 a = abs(normalize(n));
	float x = (a.z > a.x ? p.x : p.z) / 1.05;
	float cell = floor(x);
	float bar = smoothstep(0.0, 0.10, fract(x)) * smoothstep(1.0, 0.90, fract(x));
	float y = clamp((p.y - 5.7) / 3.1, 0.0, 1.0);
	float sill = smoothstep(0.0, 0.10, y) * smoothstep(1.0, 0.92, y) * (1.0 - 0.8 * (smoothstep(0.42, 0.44, y) - smoothstep(0.48, 0.50, y)));
	float who = 0.62 + 0.38 * fract(sin(cell * 12.9898) * 43758.5);
	vec3 col = mix(vec3(0.95, 0.62, 0.34), vec3(1.0, 0.86, 0.66), y);
	ALBEDO = col * who * (0.35 + 0.75 * y) * mix(0.06, 1.0, bar * sill) * 0.95;
}
"

## The light behind his canopy: only the glass of it shines, not the frames
## (they are painted on: glass is what is nearly black).
const PANES := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec3 col : source_color = vec3(0.6, 0.9, 1.0);
uniform vec3 power = vec3(1.0);     // bow, middle, back
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float pane = 1.0 - smoothstep(0.02, 0.06, max(c.r, max(c.g, c.b)));
	float k = clamp((at.z + 6.6) / 4.2, 0.0, 1.0);
	float p = k < 0.36 ? power.x : (k < 0.68 ? power.y : power.z);
	float low = 1.0 - smoothstep(3.9, 6.1, at.y);
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = col * pane * p * (0.16 + 1.05 * low * low) * (0.4 + 0.6 * face);
}
"

## Umbara: how big she is here, and where. Behind (+Z) her edge lies just under
## the line of flight, so whoever comes from there comes round it.
const WORLD_R := 1400.0
const WORLD_AT := Vector3(140.0, -1490.0, 920.0)

const SUN := Vector3(-11, 318, 0)
## Umbara's own light, from below: on their bows where we look back at them, on
## their sterns where we fly after them.
const FROM_AHEAD := Vector3(26, 205, 0)
const FROM_ASTERN := Vector3(28, 20, 0)
## Low over her, looking back along his way: her edge is close from here, and
## whoever comes round it is big at once.
const EDGE := Vector3(140.0, -77.0, 358.0)

## The chase, in seconds: when we cut, and when he's hit.
const CUTS := [0.0, 4.1, 7.1, 9.5]
const HITS := [7.95, 10.4]
const LIGHT_ON := 12.6           ## the Mixoo-1's searchlight finds him


# ================================================================ the ships

## Renn's shuttle in flight: her engines, and lamps of his own that can go out
## one at a time. {ship, eng, glow, lamps: [[glow, brightness, off at]], ...}
static func _him(s: CineShot) -> Dictionary:
	var ship := SeparatistShuttle.create()
	ship.name = "renn"
	s.add_child(ship)
	SeparatistShuttle.set_ramp(ship, 0.0)
	SeparatistShuttle.set_legs(ship, 0.0)
	var out := {"ship": ship, "eng": [], "at": [], "lamps": []}
	for i in 2:
		var at := SeparatistShuttle.spot(ship, "Engine%d" % (i + 1)).origin + Vector3(0, 0, 0.25)
		var e := CineKit.engine(at, 0.34, SeparatistShuttle.FIRE, i * 2.0)
		# (Seen from ahead some of it still shows round his wing.)
		((e.get_child(2) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("aft", 0.55)
		ship.add_child(e)
		out.eng.append(e)
		out.at.append(at)
	# The lamps in his paint: one copy of it, so that they can fail with the rest.
	var skin: StandardMaterial3D = null
	for mi in ship.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null or String(mi.name) == "Glow" or (mi as MeshInstance3D).material_override != null:
			continue
		if skin == null:
			skin = m.surface_get_material(0).duplicate()
		(mi as MeshInstance3D).set_surface_override_material(0, skin)
	out["skin"] = skin
	# [where, how big, colour, how bright, white heart]
	var hull := CineBreach._hull(ship)
	for l in [
			["wing", Vector3(9.0, 3.05, 1.2), Vector3.LEFT, 0.9, Color(0.3, 0.8, 1.0), 1.5],
			["wing", Vector3(-9.0, 3.05, 1.2), Vector3.RIGHT, 0.9, RED, 1.5],
			["fin", Vector3(0.0, 13.0, 4.9), Vector3.DOWN, 1.0, PALE, 1.6]]:
		var hit := CineBreach._hit(hull, l[1], l[2])
		if hit.is_empty():
			continue
		var g := CineKit.glow(float(l[3]), l[4], 0.0, 0.8)
		(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.25)
		g.position = (hit[0] as Vector3) + (hit[1] as Vector3) * 0.08
		ship.add_child(g)
		out.lamps.append([g, float(l[5]), INF, String(l[0])])
	# His bow lamp, bright enough to be seen from the other side of a world.
	var bow := CineKit.glow(2.6, PALE, 0.0, 1.0)
	(bow.material_override as ShaderMaterial).set_shader_parameter("min_size", 0.03)
	(bow.material_override as ShaderMaterial).set_shader_parameter("lift", 0.2)
	bow.position = SeparatistShuttle.spot(ship, "Bow").origin + Vector3(0, 0, -0.15)
	ship.add_child(bow)
	out.lamps.append([bow, 0.8, INF, "bow"])
	out["panes"] = _canopy(ship, skin)
	out["panes_off"] = [INF, INF, INF]
	return out


## A second skin over his canopy that shines where it is glass.
static func _canopy(ship: Node3D, skin: StandardMaterial3D) -> ShaderMaterial:
	var hull := ship.find_child("Hull", true, false) as MeshInstance3D
	var xf := CineBreach._to_ship(hull, ship)
	var arr := hull.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, idx.size() - 2, 3):
		var mid: Vector3 = xf * ((vs[idx[i]] + vs[idx[i + 1]] + vs[idx[i + 2]]) / 3.0)
		if mid.z > -2.35 or mid.y < 3.55 or absf(mid.x) > 1.9 or mid.y > 6.6:
			continue
		for k in 3:
			var n := (xf.basis * ns[idx[i + k]]).normalized()
			st.set_normal(n)
			st.set_uv(uv[idx[i + k]])
			st.add_vertex(xf * vs[idx[i + k]] + n * 0.012)
	var node := MeshInstance3D.new()
	node.name = "panes"
	node.mesh = st.commit()
	var m := CineKit.shader_mat(PANES, {"paint": skin.albedo_texture})
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(node)
	return m


## His engines (0 to 1 each) and what is left of his lamps at `t`.
static func _him_frame(him: Dictionary, t: float, left: float, right: float) -> void:
	CineShuttle._engines([him.eng[0]], right)
	CineShuttle._engines([him.eng[1]], left)
	SeparatistShuttle.engines(him.ship, clampf((left + right) * 0.5, 0.0, 1.0))
	var on := 0.0
	for l in him.lamps:
		var p := _dies(t, float(l[2]), float(l[1]) * 3.0)
		on += p
		(l[0] as MeshInstance3D).visible = p > 0.004
		CineKit.set_power(l[0], float(l[1]) * p)
	var off: Array = him.panes_off
	(him.panes as ShaderMaterial).set_shader_parameter("power", Vector3(_dies(t, off[0], 1.7), _dies(t, off[1], 2.9), _dies(t, off[2], 4.4)))
	(him.skin as StandardMaterial3D).emission_energy_multiplier = float(him.get("paint_on", 1.0)) * _dies(t, float(him.get("paint_off", INF)), 1.0)


## A lamp whose power fails at `off`: it stutters for most of a second and is out.
static func _dies(t: float, off: float, seed: float) -> float:
	var u := (t - off) / 0.85
	if u <= 0.0:
		return 1.0
	if u >= 1.0:
		return 0.0
	var n := sin(floorf(t * 14.0) * 12.9898 + seed * 7.1) * 43758.5
	return (1.0 - u * 0.6) if n - floorf(n) > 0.35 + 0.4 * u else 0.06


## The Mixoo-1 at her true size with her lights on: windows down her sides, the
## bridge lit, and a searchlight under her bow.
static func _mixoo(s: CineShot) -> Dictionary:
	var ship := CineKit.ship("mixoo", 139.0)
	ship.name = "mixoo"
	s.add_child(ship)
	var hull := CineBreach._hull(ship)
	for mi in ship.find_children("*", "MeshInstance3D", true, false):
		var node := mi as MeshInstance3D
		if node.mesh == null or node.material_override != null:
			continue
		if String(node.name).contains("Glass"):
			node.material_override = CineKit.shader_mat(BRIDGE, {"on_ship": CineBreach._to_ship(node, ship)})
			continue
		var was := node.mesh.surface_get_material(0) as BaseMaterial3D
		var c := was.albedo_color if was != null else Color(0.6, 0.6, 0.62)
		c = c.lerp(Color(c.get_luminance(), c.get_luminance(), c.get_luminance() * 1.05), 0.22)
		node.material_override = CineKit.shader_mat(PLATES, {"col": Color(c.r * 0.62, c.g * 0.62, c.b * 0.64), "on_ship": CineBreach._to_ship(node, ship)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var spots: Array = []
	for row in [[4.6, -48.0, -6.0, 26], [1.2, -47.0, -6.0, 26], [-3.6, -44.0, -8.0, 20], [2.0, 28.0, 58.0, 14], [-2.6, 28.0, 58.0, 14]]:
		for i in int(row[3]):
			if rng.randf() < 0.3:
				continue           # (somebody's asleep)
			var z := lerpf(float(row[1]), float(row[2]), i / float(int(row[3]) - 1))
			for side in [1.0, -1.0]:
				var hit := CineBreach._hit(hull, Vector3(90.0 * side, float(row[0]), z), Vector3(-side, 0, 0))
				if hit.is_empty() or absf((hit[1] as Vector3).y) > 0.8 or absf((hit[1] as Vector3).x) < 0.4:
					continue
				spots.append(hit)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = CineKit.quad()
	mm.instance_count = spots.size()
	for i in spots.size():
		var n: Vector3 = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(-n, Vector3.UP).scaled_local(Vector3(0.95, 0.42, 1.0)), (spots[i][0] as Vector3) + n * 0.05))
		mm.set_instance_color(i, Color(1.0, 0.84, 0.6).lerp(COLD, rng.randf() * 0.7) * rng.randf_range(0.55, 1.1))
	var win := MultiMeshInstance3D.new()
	win.name = "windows"
	win.multimesh = mm
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.vertex_color_use_as_albedo = true
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	win.material_override = wm
	win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(win)
	# The searchlight: a hard white lamp on her chin, and the light it throws.
	var lamp := CineKit.glow(16.0, PALE, 0.0, 1.0)
	(lamp.material_override as ShaderMaterial).set_shader_parameter("lift", 0.3)
	lamp.position = Vector3(0.0, -11.0, -56.0)
	ship.add_child(lamp)
	var beam := SpotLight3D.new()
	beam.light_color = Color(0.88, 0.95, 1.0)
	beam.spot_range = 700.0
	beam.spot_attenuation = 0.1
	beam.spot_angle = 5.0
	beam.spot_angle_attenuation = 0.6
	beam.light_energy = 0.0
	s.add_child(beam)
	return {"ship": ship, "lamp": lamp, "beam": beam, "guns": [Vector3(-1.2, 15.3, -69.0), Vector3(1.2, 15.3, -69.0), Vector3(-14.0, 1.5, -20.0), Vector3(14.0, 1.5, -20.0)]}


## Her searchlight on `at` (the shot's space), `p` bright.
static func _shine(mix: Dictionary, at: Vector3, p: float) -> void:
	var beam: SpotLight3D = mix.beam
	beam.visible = p > 0.001
	CineKit.set_power(mix.lamp, 1.7 * p)
	(mix.lamp as Node3D).visible = p > 0.001
	if beam.visible:
		var from: Vector3 = (mix.ship as Node3D).transform * (mix.lamp as Node3D).position
		beam.look_at_from_position(from, at, Vector3.UP)
		beam.light_energy = 2.6 * p


# ================================================================ guns and fire

## Her guns' fire: a bright bar with a glow round its head. add() them, then
## frame(t). `hit` = how wide it flashes where it ends (0: it flies on).
class Shots:
	extends Node3D
	var items: Array = []

	func add(from: Vector3, to: Vector3, at: float, speed: float, hit := 0.0) -> float:
		var bar := MeshInstance3D.new()
		bar.mesh = CineKit.bolt_mesh()
		bar.material_override = CineKit.shader_mat(CineKit.BOLT_SHADER, {"col": Color(0.10, 0.36, 1.0), "power": 1.25})
		bar.extra_cull_margin = 30.0
		add_child(bar)
		var halo := CineKit.glow(9.0, GUN, 0.75, 0.25)
		add_child(halo)
		var muzzle := CineKit.glow(20.0, GUN, 0.0)
		muzzle.position = from
		add_child(muzzle)
		var end: MeshInstance3D = null
		if hit > 0.0:
			end = CineKit.glow(hit, GUN.lerp(SPARK, 0.5), 0.0)
			end.position = to
			add_child(end)
		var life := from.distance_to(to) / speed
		items.append([bar, halo, muzzle, end, from, to, at, life])
		return life

	func frame(t: float) -> void:
		for b in items:
			var u := t - float(b[6])
			var life: float = b[7]
			var on := u >= 0.0 and u <= life
			(b[0] as Node3D).visible = on
			(b[1] as Node3D).visible = on
			if on:
				var from: Vector3 = b[4]
				var to: Vector3 = b[5]
				var head := from.lerp(to, u / life)
				var dir := (to - from).normalized()
				(b[0] as Node3D).transform = Transform3D(Basis.looking_at(-dir, Vector3.UP).scaled_local(Vector3(1.15, 1.15, minf(19.0, u * 600.0 + 1.0))), head)
				(b[1] as Node3D).position = head - dir * 3.0
			var p := CineKit.bump(u, -0.02, 0.01, 0.03, 0.24)
			(b[2] as Node3D).visible = p > 0.004
			CineKit.set_power(b[2], p * 1.5)
			if b[3] != null:
				var q := CineKit.bump(u, life - 0.02, life, life + 0.04, life + 0.2)
				(b[3] as Node3D).visible = q > 0.004
				CineKit.set_power(b[3], q * 1.7)


## Something blows up: a short white flash and a handful of fireballs that roll
## out of each other and redden as they cool.
class Bursts:
	extends Node3D
	var items: Array = []
	var rng := RandomNumberGenerator.new()

	func add(at: Vector3, when: float, size: float, way := Vector3.BACK, puffs := 9) -> void:
		var f := CineKit.glow(size * 1.5, Color(1.0, 0.86, 0.66), 0.0)
		f.position = at
		add_child(f)
		items.append([f, when, 0.22, at, Vector3.ZERO, size * 1.5, 2.0, true])
		for i in puffs:
			var g := CineKit.glow(size, Color.WHITE, 0.0, 0.0)
			add_child(g)
			var go := (way * 0.7 + Vector3(rng.randfn(0.0, 0.6), rng.randfn(0.0, 0.6), rng.randfn(0.0, 0.6))) * size * rng.randf_range(0.35, 0.95)
			items.append([g, when + 0.03 * i * rng.randf_range(0.6, 1.4), rng.randf_range(0.55, 1.25), at, go, size * rng.randf_range(0.42, 0.9), rng.randf_range(0.7, 1.2), false])

	func frame(t: float) -> void:
		for b in items:
			var g: MeshInstance3D = b[0]
			var k := (t - float(b[1])) / float(b[2])
			g.visible = k >= 0.0 and k < 1.0
			if not g.visible:
				continue
			if b[7]:
				CineKit.set_power(g, float(b[6]) * (1.0 - k) * (1.0 - k))
				continue
			var out := 1.0 - pow(1.0 - k, 2.4)
			g.position = (b[3] as Vector3) + (b[4] as Vector3) * out
			var s := float(b[5]) * (0.35 + 0.95 * out)
			g.scale = Vector3(s, s, 1.0)
			var hot := Color(1.0, 0.80, 0.50).lerp(Color(1.0, 0.36, 0.10), smoothstep(0.0, 0.45, k)).lerp(Color(0.45, 0.10, 0.10), smoothstep(0.4, 1.0, k))
			(g.material_override as ShaderMaterial).set_shader_parameter("col", hot)
			CineKit.set_power(g, float(b[6]) * smoothstep(0.0, 0.06, k) * pow(1.0 - k, 1.3) * 1.5)


# ================================================================ what flies about

## Streaks going by: the only thing out here that says how fast we are.
## frame.call(how far they have gone, how long they are drawn, how bright)
static func _dust(s: Node3D, n: int, box: Vector3, seed: int) -> Callable:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 1.0)
	mm.mesh = bm
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 1000.0
	s.add_child(node)
	var motes := []
	for i in n:
		var p := Vector3(rng.randf_range(-0.5, 0.5) * box.x, rng.randf_range(-0.5, 0.5) * box.y, rng.randf() * box.z)
		if Vector2(p.x, p.y).length() < 7.0:
			p.x += 9.0 * signf(p.x)       # (not through the men in the middle)
		motes.append([p, rng.randf_range(0.75, 1.3), rng.randf_range(0.6, 1.4)])
	return func(gone: float, long: float, bright: float) -> void:
		node.visible = bright > 0.002
		if not node.visible:
			return
		m.albedo_color = Color(0.72, 0.82, 1.0, bright)
		for i in n:
			var q: Array = motes[i]
			var p: Vector3 = q[0]
			var z := fposmod(p.z + gone * float(q[1]), box.z) - box.z * 0.5
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, maxf(long * float(q[2]), 0.05))), Vector3(p.x, p.y, z)))


## What comes off an engine that is hit: hot sparks that fly out and cool, and
## pieces of plate that tumble away and stay about. Both drawn in one go each.
## frame.call(seconds since the hit)
static func _wreck(ship: Node3D, at: Vector3, way: Vector3, seed: int, sparks := 70, bits := 16) -> Callable:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var one := func(n: int, mesh: Mesh, mat: Material) -> MultiMesh:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = n
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.position = at
		node.extra_cull_margin = 60.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(node)
		return mm
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hot.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hot.vertex_color_use_as_albedo = true
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bar := BoxMesh.new()
	bar.size = Vector3(0.032, 0.032, 1.0)
	var chip := BoxMesh.new()
	chip.size = Vector3(1.0, 0.12, 0.7)
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color("8d939c")
	plate.metallic = 0.3
	plate.roughness = 0.6
	var fire: MultiMesh = one.call(sparks, bar, hot)
	var junk: MultiMesh = one.call(bits, chip, plate)
	var a := []
	for i in sparks:
		var d := (way * 0.9 + Vector3(rng.randfn(0.0, 0.7), rng.randfn(0.0, 0.7), rng.randfn(0.0, 0.7))).normalized()
		a.append([d, rng.randf_range(6.0, 34.0), rng.randf_range(0.5, 2.2), rng.randf_range(0.0, 0.18)])
	var b := []
	for i in bits:
		var d := (way * 0.8 + Vector3(rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.8))).normalized()
		b.append([d, rng.randf_range(2.5, 9.0), Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0.6, 3.4), rng.randf_range(0.09, 0.42)])
	return func(t: float) -> void:
		for i in sparks:
			var q: Array = a[i]
			var u := t - float(q[3])
			var k := u / float(q[2])
			if k <= 0.0 or k >= 1.0:
				fire.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
				continue
			var d: Vector3 = q[0]
			var far := float(q[1]) * (1.0 - exp(-u * 1.1)) / 1.1
			var fast := float(q[1]) * exp(-u * 1.1)
			var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
			fire.set_instance_transform(i, Transform3D(Basis.looking_at(d, up).scaled_local(Vector3(1, 1, maxf(fast * 0.05, 0.06))), d * far))
			fire.set_instance_color(i, SPARK.lerp(Color(1.0, 0.25, 0.08), k) * (1.0 - k) * 2.2)
		for i in bits:
			var q: Array = b[i]
			if t <= 0.0:
				junk.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
				continue
			var far := float(q[1]) * 1.4 * (1.0 - exp(-t / 1.4)) + 0.05 * t * float(q[1])
			junk.set_instance_transform(i, Transform3D(Basis(q[2] as Vector3, t * float(q[3]) * (0.35 + 0.65 * exp(-t / 3.0))).scaled_local(Vector3.ONE * float(q[4])), (q[0] as Vector3) * far))
			junk.set_instance_color(i, Color.WHITE)


## Where an engine of his was: a black hole in the plating with its edges bent out.
static func _hole(ship: Node3D, at: Vector3, seed: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var root := Node3D.new()
	root.position = at
	ship.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := []
	for i in 11:
		var a := TAU * i / 11.0
		var r := rng.randf_range(0.34, 0.60)
		rim.append(Vector3(cos(a) * r * 1.35, sin(a) * r * 0.72, 0.0))
	st.set_normal(Vector3.BACK)
	for i in 11:
		for v in [Vector3(0, 0, 0.0), rim[(i + 1) % 11], rim[i]]:
			st.add_vertex(v)
	var hole := MeshInstance3D.new()
	hole.mesh = st.commit()
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.006, 0.006, 0.008)
	black.roughness = 1.0
	black.metallic_specular = 0.0
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	hole.material_override = black
	root.add_child(hole)
	var bent := SurfaceTool.new()
	bent.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 11:
		if rng.randf() < 0.25:
			continue
		var a: Vector3 = rim[i]
		var b: Vector3 = rim[(i + 1) % 11]
		var tip := (a + b) * 0.5 * rng.randf_range(0.75, 1.25) + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(0.16, 0.42))
		bent.set_normal((b - a).cross(tip - a).normalized())
		for v in [a, b, tip]:
			bent.add_vertex(v)
	var petals := MeshInstance3D.new()
	petals.mesh = bent.commit()
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.16, 0.15, 0.16)
	burnt.metallic = 0.6
	burnt.roughness = 0.5
	burnt.cull_mode = BaseMaterial3D.CULL_DISABLED
	petals.material_override = burnt
	root.add_child(petals)
	return root


## Gas and smoke out of a dead engine: soft puffs that start small and hot and
## stream away. frame.call(clock, since when, how much of it, which way and fast)
static func _smoke(s: Node3D, n: int, col: Color, seed: int) -> Callable:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var puffs := []
	for i in n:
		var g := CineKit.glow(1.0, col, 0.0, 0.0)
		s.add_child(g)
		puffs.append([g, i / float(n), Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.5, rng.randf_range(0.8, 1.3)])
	return func(t: float, since: float, much: float, from: Vector3, flow: Vector3, long: float, big: float) -> void:
		for p in puffs:
			var g: MeshInstance3D = p[0]
			var u := (t - since) / long - float(p[1])
			var k := fposmod(u, 1.0)
			g.visible = u >= 0.0 and much > 0.003
			if not g.visible:
				continue
			var size := big * float(p[3]) * (0.22 + 0.78 * k)
			g.position = from + flow * long * k + (p[2] as Vector3) * big * 0.35 * k
			g.scale = Vector3(size, size, 1.0)
			CineKit.set_power(g, much * smoothstep(0.0, 0.08, k) * pow(1.0 - k, 1.6))


# ================================================================ the chase

## The light out here: the sun low behind the edge of the world, so that both
## ships have a bright rim, and Umbara's own violet from below.
static func _light(s: CineShot, sun_deg: Vector3) -> void:
	s.sun.rotation_degrees = sun_deg
	s.sun.light_energy = 1.7
	s.sun.light_color = Color(0.88, 0.93, 1.0)
	s.fill.light_color = Color(0.60, 0.60, 1.0)
	s.fill.light_energy = 0.62
	s.fill.rotation_degrees = FROM_AHEAD
	s.env.ambient_light_color = Color(0.40, 0.46, 0.66)
	s.env.ambient_light_energy = 0.62
	s.cam.near = 0.3


static func _heaven(s: CineShot, turn: float, energy: float) -> void:
	var m := s.env.sky.sky_material as ShaderMaterial
	m.set_shader_parameter("turn", deg_to_rad(turn))
	m.set_shader_parameter("energy", energy)


## opts: planet, sky.
static func chase(opts := {}) -> CineShot:
	var o := {"planet": "umbara", "sky": "webs", "sky_energy": 0.75, "sky_turn": -82.0}
	o.merge(opts, true)
	var s := CineShots._space(o, SUN)
	s.length = 13.0
	_light(s, SUN)
	var world := CineShots._planet(s, o, WORLD_AT, WORLD_R)
	var mix := _mixoo(s)
	var him := _him(s)
	var ship: Node3D = him.ship
	var big: Node3D = mix.ship
	var shots := Shots.new()
	s.add_child(shots)
	var blasts := Bursts.new()
	blasts.rng.seed = 12
	ship.add_child(blasts)
	var dust := _dust(s, 110, Vector3(110.0, 70.0, 300.0), 26)
	var hurt := [_wreck(ship, him.at[0], Vector3(0.5, 0.2, 1.0), 5), _wreck(ship, him.at[1], Vector3(-0.5, 0.4, 0.8), 6, 110, 22)]
	var smoke := [_smoke(s, 14, Color(1.0, 0.55, 0.3), 3), _smoke(s, 14, Color(0.7, 0.72, 0.95), 4)]
	var holes := [_hole(ship, him.at[0], 8), _hole(ship, him.at[1], 9)]
	var ember := []
	for i in 2:
		var g := CineKit.glow(1.7, Color(1.0, 0.42, 0.14), 0.0, 0.5)
		(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.3)
		g.position = him.at[i]
		ship.add_child(g)
		ember.append(g)
	var flash := OmniLight3D.new()        # what the guns and the hits throw on him
	flash.omni_range = 60.0
	flash.omni_attenuation = 1.2
	flash.light_energy = 0.0
	s.add_child(flash)
	# His lamps, one after another once the second engine has gone: the paint's
	# own, the two on the wings, the fin, the bow, and last the cabin, from the back.
	var when := [13.6, 15.0, 16.2, 17.6]
	for i in him.lamps.size():
		him.lamps[i][2] = when[i % when.size()]
	him["paint_off"] = 11.7
	him["panes_off"] = [23.4, 21.2, 19.2]
	# How he flies: weaving, and thrown about when he's hit.
	var weave := func(t: float) -> Vector3:
		var k := 1.0 - CineKit.ramp(t, HITS[1] - 0.8, HITS[1])
		return Vector3(3.4 * sin(t * 1.9 + 0.6) + 1.3 * sin(t * 3.3), 1.5 * sin(t * 1.5 + 2.0), 0.0) * k
	var him_at := func(t: float) -> Transform3D:
		if t < CUTS[1]:
			var u := clampf(t / 2.15, 0.0, 1.35)
			var a := EDGE + Vector3(-60, -3, 400)
			var b := EDGE + Vector3(-34, 26, 210)
			var c := EDGE + Vector3(11, 4.5, -4)
			var p := _bend(a, b, c, u)
			return Transform3D(Basis.looking_at(_bend(a, b, c, u + 0.01) - p, Vector3.UP) * Basis(Vector3.FORWARD, 0.45 * sin(t * 2.6 + 0.6)), p)
		# Hit, he skids round and comes back to it; hit again, he only turns.
		var w: Vector3 = weave.call(t)
		var bank: float = (weave.call(t + 0.15) as Vector3).x - w.x
		var kick := CineKit.bump(t, HITS[0], HITS[0] + 0.12, HITS[0] + 0.3, HITS[0] + 1.6)
		var off := maxf(t - HITS[1], 0.0)
		var turn := Basis.from_euler(Vector3(0.05 * kick, -bank * 0.12 - 0.22 * kick, -bank * 0.35 + 0.42 * kick))
		if off > 0.0:
			turn = Basis(Vector3(0.10, 0.98, 0.16).normalized(), 0.062 * off + 0.30 * (1.0 - exp(-off / 0.9))) * Basis.from_euler(Vector3(0.10 * sin(off * 0.11), 0.0, 0.16 * (1.0 - exp(-off / 1.4)) + 0.10 * sin(off * 0.16))) * turn
		return Transform3D(turn, w + Vector3(0.6 * (1.0 - exp(-off / 2.0)), -0.02 * minf(off, 60.0), 0))
	# ---- her
	var mix_at := func(t: float) -> Transform3D:
		if t < CUTS[1]:
			# Round the edge of the world and at us.
			var a := EDGE + Vector3(-250, -190, 1420)
			var b := EDGE + Vector3(-150, 34, 640)
			var c := EDGE + Vector3(-13, 20, 118)
			var u := clampf(t / CUTS[1], 0.0, 1.1)
			var p := _bend(a, b, c, u)
			return Transform3D(Basis.looking_at(_bend(a, b, c, u + 0.02) - p, Vector3.UP) * Basis(Vector3.FORWARD, deg_to_rad(20.0 * (1.0 - u))), p)
		if t < CUTS[2]:
			return Transform3D(Basis.from_euler(Vector3(-0.03, 0.10, 0.04 + 0.02 * sin(t * 0.8))), Vector3(-33.0 + 3.0 * sin(t * 0.5), 25.0, 148.0 - 11.0 * (t - CUTS[1])))
		if t < CUTS[3]:
			return Transform3D(Basis.IDENTITY, Vector3(-20, 24, 170))
		var off := maxf(t - HITS[1], 0.0)
		return Transform3D(Basis.from_euler(Vector3(-0.02, 0.16, 0.02 * sin(t * 0.2))), Vector3(52.0 - 6.0 * (1.0 - exp(-off / 7.0)), 20.0 - 10.0 * (1.0 - exp(-off / 7.0)), 232.0 - 70.0 * (1.0 - exp(-off / 7.0)) - 14.0 * minf(t - CUTS[3], 1.0)))
	var passes := []                      # [when a shot goes by him, how bright]
	var fire := func(at: float, gun: int, to: Vector3, hit := 0.0) -> void:
		var from: Vector3 = (mix_at.call(at) as Transform3D) * (mix.guns[gun] as Vector3)
		var life := shots.add(from, to, at, 620.0, hit)
		if hit <= 0.0:
			passes.append([at + life * 0.62, 0.6])
	# Past us, as she comes round.
	fire.call(2.7, 0, EDGE + Vector3(15, 9, -120))
	fire.call(2.86, 1, EDGE + Vector3(18, 10, -120))
	fire.call(3.5, 0, EDGE + Vector3(-22, 17, -120))
	# Past him, seen from ahead of him.
	for k in [[4.45, 0, Vector3(9, 8, -90)], [4.62, 1, Vector3(11, 8, -90)], [5.2, 2, Vector3(-17, 0, -90)], [5.7, 0, Vector3(2, 15, -90)], [5.85, 1, Vector3(4, 15, -90)], [6.35, 3, Vector3(15, -3, -90)], [6.7, 0, Vector3(-9, 9, -90)]]:
		fire.call(k[0], k[1], k[2])
	# The one that counts, twice, with two that go by before each.
	for i in 2:
		var hit: float = HITS[i]
		var there: Vector3 = (him_at.call(hit) as Transform3D) * (him.at[i] as Vector3)
		for k in 2:
			fire.call(hit - 0.95 + 0.18 * k, k, there + Vector3(4.5 - 9.0 * i, 3.0 + 1.5 * k, -160.0))
			var way: float = ((mix_at.call(hit - 0.4) as Transform3D) * (mix.guns[k] as Vector3)).distance_to(there) / 620.0
			fire.call(hit - way + 0.02 * k, k, there, 7.0 if k == 0 else 0.01)
		blasts.add(him.at[i], hit, 5.5 + 3.5 * i, Vector3(0.4 - 0.8 * i, 0.3 + 0.3 * i, 1.0), 9 + 6 * i)
		blasts.add((him.at[i] as Vector3) + Vector3(0.4 - 1.4 * i, 0.2 + 0.6 * i, 0.9), hit + 0.28, 3.4 + 2.0 * i, Vector3(0.2 - 0.5 * i, 0.5, 1.0), 6 + 3 * i)
		s.sounds.append_array([[hit - 0.95, "turbolaser", -11.0], [hit - 0.35, "turbolaser", -9.0], [hit, "boom_fighter", -5.0], [hit + 0.05, "hull_hit", -8.0]])
	blasts.add(him.at[1], HITS[1] + 1.15, 2.6, Vector3(-0.4, 0.6, 0.6), 5)
	blasts.add(him.at[0], HITS[1] + 2.5, 2.0, Vector3(0.5, 0.4, 0.6), 4)
	s.sounds.append_array([[1.0, "v19_pass", -10.0], [2.7, "turbolaser", -10.0], [3.5, "turbolaser", -10.0], [2.5, "cruiser_pass", -8.0], [4.45, "turbolaser", -11.0], [5.2, "turbolaser", -12.0],
		[5.7, "turbolaser", -11.0], [6.35, "turbolaser", -12.0], [HITS[1] + 0.5, "power_down", -8.0]])
	s.beds = [[0.0, HITS[1] + 0.8, "shuttle_in", -5.0, 0.5, 1.2], [HITS[1] + 0.6, -1.0, "space_bed", -8.0, 2.5]]
	s.step(func(t: float, _dt: float):
		shots.frame(t)
		blasts.frame(t)
		big.transform = mix_at.call(t)
		var off := maxf(t - HITS[1], 0.0)
		# ---- him
		var right := 1.25 * _dies(t, HITS[0], 1.0)
		var left := (1.25 + 0.5 * CineKit.bump(t, HITS[0] + 0.5, HITS[0] + 1.0, HITS[1] - 0.2, HITS[1])) * _dies(t, HITS[1], 2.0)
		_him_frame(him, t, left, right)
		var w: Vector3 = weave.call(t)
		ship.transform = him_at.call(t)
		for i in 2:
			(hurt[i] as Callable).call(t - float(HITS[i]))
			(holes[i] as Node3D).visible = t >= float(HITS[i])
			var since := t - float(HITS[i])
			CineKit.set_power(ember[i], 0.0 if since < 0.0 else (0.35 + 0.9 * exp(-since / 3.0)) * (0.8 + 0.2 * sin(t * 17.0 + i) * sin(t * 5.1)) * (1.0 - CineKit.ramp(since, 9.0, 22.0)))
			var flow := Vector3(0.0, 1.5, 34.0).lerp(Vector3(0.3 - 0.6 * i, 0.9, 1.5), CineKit.ramp(t, HITS[1], HITS[1] + 1.2))
			(smoke[i] as Callable).call(t, float(HITS[i]), 0.34 * (1.0 - 0.8 * CineKit.ramp(since, 3.0, 16.0)), ship.transform * (him.at[i] as Vector3), flow, 1.5 + 2.5 * CineKit.ramp(t, HITS[1], HITS[1] + 1.2), 5.0)
		# ---- the light of it on his hull
		var lit := 0.0
		for p in passes:
			lit += float(p[1]) * CineKit.bump(t, float(p[0]) - 0.1, float(p[0]), float(p[0]) + 0.02, float(p[0]) + 0.16)
		var bang := CineKit.bump(t, HITS[0] - 0.01, HITS[0] + 0.03, HITS[0] + 0.1, HITS[0] + 0.7) + CineKit.bump(t, HITS[1] - 0.01, HITS[1] + 0.03, HITS[1] + 0.1, HITS[1] + 0.7)
		flash.visible = lit + bang > 0.004
		flash.light_color = GUN.lerp(SPARK, clampf(bang * 2.0, 0.0, 1.0))
		flash.light_energy = 3.0 * lit + 5.0 * bang
		flash.position = ship.position + Vector3(4.0, 8.0, 9.0)
		CineKit.throttle(big, 1.2 - 0.75 * CineKit.ramp(t, HITS[1], HITS[1] + 5.0))
		_shine(mix, ship.position + Vector3(0, 3, 0), CineKit.ramp(t, LIGHT_ON, LIGHT_ON + 0.7) * (0.93 + 0.07 * sin(t * 1.3)))
		# ---- how fast it all goes by
		var slow := 1.0 - CineKit.ramp(t, HITS[1], HITS[1] + 2.6)
		dust.call(240.0 * minf(t, HITS[1]) + 240.0 * 1.3 * (1.0 - exp(-off / 1.3)) + 0.6 * off, 0.1 + 6.5 * slow, (0.16 + 0.2 * slow) if t >= CUTS[1] else 0.0)
		if world != null:
			world.rotation = Vector3(-0.011 * minf(t, HITS[1]) - 0.011 * 2.5 * (1.0 - exp(-off / 2.5)) - 0.0006 * off, 0, 0)
		# (Seen from astern the sun would be behind us, and he'd be flat.)
		var after_him := t >= CUTS[2] and t < CUTS[3]
		s.sun.rotation_degrees = Vector3(-14, 226, 0) if after_him else SUN
		s.fill.rotation_degrees = FROM_ASTERN if after_him else FROM_AHEAD
		_heaven(s, float(o.sky_turn), 0.55 if after_him else float(o.sky_energy))
		# ---- where we see it from
		s.shake = 0.8 * CineKit.bump(t, 1.85, 2.1, 2.16, 2.7) + 0.7 * bang + 0.05
		if t < CUTS[1]:
			s.cam.fov = 27.0
			var k := smoothstep(0.0, 1.0, t / CUTS[1])
			s.look(EDGE, EDGE + Vector3(lerpf(-165, -110, k), lerpf(8, 78, k), 1000.0), 5.0 - 3.0 * k)
		elif t < CUTS[2]:
			s.cam.fov = 47.0
			var k := (t - CUTS[1]) / (CUTS[2] - CUTS[1])
			s.look(Vector3(-8.5 + 1.5 * k, 3.2 + 0.8 * k, -21.0 + 2.5 * k) + w * 0.35, Vector3(-3.5, 5.2, 20.0) + w * 0.35, -5.0 + 3.0 * k)
		elif t < CUTS[3]:
			s.cam.fov = 42.0
			var k := (t - CUTS[2]) / (CUTS[3] - CUTS[2])
			s.look(Vector3(11.0 + 1.0 * k, 7.5 - 0.5 * k, 22.0 + 2.0 * k) + w * 0.4, Vector3(0.0, 4.6, -4.0) + w * 0.6, 5.0 - 2.0 * k)
		else:
			# ... and here we stay, for as long as they talk.
			# (High in the picture: the words lie along the bottom of it.)
			s.cam.fov = 41.0
			var k := 1.0 - exp(-(t - CUTS[3]) / 16.0)
			var eye := Vector3(-22.0 + 2.5 * k, 7.6 - 0.8 * k, -23.0 + 2.5 * k)
			s.look(eye, eye + Vector3(0.505, -0.152, 0.86) * 40.0, 2.0 * sin(t * 0.07)))
	return s


## A place on the bend from a to c by way of b.
static func _bend(a: Vector3, b: Vector3, c: Vector3, u: float) -> Vector3:
	return a * (1.0 - u) * (1.0 - u) + b * 2.0 * u * (1.0 - u) + c * u * u


# ================================================================ over Umbara

const JUMPS := 1.15            ## she is out of hyperspace
const O_AT := Vector3(4.0, 13.0, 70.0)     ## ... here, along the edge of the dark world


## The Mixoo-1 comes out of hyperspace over Umbara: she goes by us as a streak
## and stands there, the whole dark world before her. opts: planet, sky.
static func over(opts := {}) -> CineShot:
	var o := {"planet": "umbara", "sky": "webs", "sky_energy": 0.75, "sky_turn": -82.0}
	o.merge(opts, true)
	var s := CineShots._space(o, SUN)
	s.length = 5.0
	_light(s, SUN)
	CineShots._planet(s, o, WORLD_AT, WORLD_R)
	# (The sun is behind the world. What falls on her is the starlight.)
	s.sun.rotation_degrees = Vector3(-24, 138, 0)
	s.sun.light_energy = 0.85
	s.sun.light_color = Color(0.72, 0.82, 1.0)
	var mix := _mixoo(s)
	var ship: Node3D = mix.ship
	var lamps := ship.get_node_or_null("lamps") as CineKit.Lamps
	if lamps != null:
		lamps.on_at = JUMPS + 0.4
	var way := Basis(Vector3.UP, 0.72)
	var fwd := way * Vector3.FORWARD
	var flash := CineKit.glow(190.0, Color(0.72, 0.86, 1.0), 0.0, 0.7)
	flash.position = O_AT - fwd * 60.0
	s.add_child(flash)
	var streak := CineKit.glow(60.0, Color(0.8, 0.9, 1.0), 0.0)
	streak.position = O_AT - fwd * 900.0
	s.add_child(streak)
	s.sounds = [[JUMPS - CineShots.JUMP_BOOM, "hyper_in", -4.0], [JUMPS + 0.8, "cruiser_pass", -9.0]]
	s.beds = [[0.0, -1.0, "space_bed", -8.0, 1.0]]
	s.step(func(t: float, _dt: float):
		var u := (t - (JUMPS - CineShots.JUMP)) / CineShots.JUMP
		ship.visible = u > 0.0
		var left := pow(1.0 - clampf(u, 0.0, 1.0), 3.0)
		var after := maxf(t - JUMPS, 0.0)
		var pos := O_AT - fwd * left * 6000.0 + fwd * (9.0 * after + 9.0 * (1.0 - exp(-after * 2.6))) + Vector3(0.0, -1.1 * after * after * 0.4, 0.0)
		# (She noses down for the world as she comes to rest.)
		var nod := Basis(Vector3.RIGHT, -0.05 * smoothstep(0.4, 4.0, after)) * Basis(Vector3.BACK, 0.10 * smoothstep(0.2, 4.0, after))
		ship.transform = Transform3D((way * nod).scaled_local(Vector3(1.0, 1.0, 1.0 + left * 40.0)), pos)
		CineKit.throttle(ship, 0.75 + 1.7 * CineKit.bump(t, JUMPS - CineShots.JUMP, JUMPS - 0.05, JUMPS, JUMPS + 1.1))
		CineKit.set_power(flash, 0.9 * CineKit.bump(t, JUMPS - 0.14, JUMPS - 0.02, JUMPS, JUMPS + 0.6))
		CineKit.set_power(streak, 1.0 * CineKit.bump(t, JUMPS - 0.8, JUMPS - 0.45, JUMPS - 0.4, JUMPS - 0.1))
		_shine(mix, Vector3.ZERO, 0.0)
		s.shake = 0.45 * CineKit.bump(t, JUMPS - 0.1, JUMPS + 0.02, JUMPS + 0.1, JUMPS + 1.0) + 0.02
		var k := smoothstep(0.0, 1.0, t / 6.0)
		s.cam.fov = 40.0
		var eye := Vector3(-62.0 + 5.0 * k, 3.0 + 3.0 * k, -112.0 + 6.0 * k)
		s.look(eye, eye + Vector3(0.27 - 0.02 * k, 0.0 - 0.02 * k, 1.0) * 100.0, 3.0 - 4.0 * k))
	return s


# ================================================================ the crossing

const B_CUT := 4.7             ## from beside his bow to beside the two doors
const B_STOPS := 6.5           ## she has come to rest astern of him
const B_REACH := 1.05          ## her collar takes this long to reach his door
const B_LOCKS := 7.5
## Where her nose ends up: her floor level with his, just clear of his tail.
const B_AT := Vector3(0.0, -0.11, 17.5)


## The collar round her nose hatch that reaches over to another ship's door: a
## bellows with hoops in it and a clamp at its end. In her own space.
## frame.call(how far it reaches (m), how green its lamps are (0 to 1), clock)
static func _collar(nu: Node3D) -> Callable:
	const N := 13
	const BACK := -9.42          # (where it sits on her nose)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.17, 0.18, 0.21)
	cloth.roughness = 0.9
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.57, 0.62)
	steel.metallic = 0.7
	steel.roughness = 0.38
	# One hoop, a rounded square; the cloth is skinned between them each frame.
	var ring := PackedVector2Array()
	for c in [[1, 1, 0.0], [-1, 1, 90.0], [-1, -1, 180.0], [1, -1, 270.0]]:
		for k in 5:
			var a := deg_to_rad(float(c[2]) + 22.5 * k)
			ring.append(Vector2(float(c[0]) * 0.68 + cos(a) * 0.32, float(c[1]) * 0.68 + sin(a) * 0.32))
	var mesh := ImmediateMesh.new()
	var tube := MeshInstance3D.new()
	tube.mesh = mesh
	tube.material_override = cloth
	tube.extra_cull_margin = 6.0
	nu.add_child(tube)
	var hoop := func(wide: float, thick: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in ring.size():
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[(i + 1) % ring.size()]
			for q in [[1.0, 1.0 + wide, thick, thick], [1.0 + wide, 1.0 + wide, thick, -thick], [1.0 + wide, 1.0, -thick, -thick], [1.0, 1.0, -thick, thick]]:
				var p := [Vector3(a.x * q[0], a.y * q[0], q[2]), Vector3(b.x * q[0], b.y * q[0], q[2]), Vector3(b.x * q[1], b.y * q[1], q[3]), Vector3(a.x * q[1], a.y * q[1], q[3])]
				var n: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				st.set_normal(n)
				for v in [p[0], p[1], p[2], p[0], p[2], p[3]]:
					st.add_vertex(v)
		return st.commit()
	var thin: ArrayMesh = hoop.call(0.035, 0.022)
	var fat: ArrayMesh = hoop.call(0.13, 0.10)
	var hoops := []
	for i in N:
		var h := MeshInstance3D.new()
		h.mesh = fat if i == 0 or i == N - 1 else thin
		var m := steel.duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		h.material_override = m
		nu.add_child(h)
		hoops.append(h)
	var lamps := []
	for c in [Vector2(1.17, 0.45), Vector2(-1.17, 0.45), Vector2(1.17, -0.45), Vector2(-1.17, -0.45), Vector2(0.4, -1.17), Vector2(-0.4, -1.17)]:
		var g := CineKit.glow(0.55, Color(1.0, 0.62, 0.2), 0.0, 0.9)
		g.position = Vector3(c.x, c.y, -0.02)
		(hoops[N - 1] as Node3D).add_child(g)
		lamps.append(g)
	return func(reach: float, green: float, t: float) -> void:
		# (Half width and height, and the middle, at her nose and at his door.)
		var at := func(u: float) -> Array:
			return [Vector2(lerpf(1.13, 1.0, u), lerpf(1.12, 1.04, u)), Vector3(0.0, lerpf(1.96, 1.92, u), BACK - reach * u)]
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := []
		for i in N * 2 - 1:
			var a: Array = at.call(i / float(N * 2 - 2))
			var pinch := 1.0 if i % 2 == 0 else lerpf(0.86, 0.945, clampf(reach / 3.4, 0.0, 1.0))
			var row := PackedVector3Array()
			for r in ring:
				row.append((a[1] as Vector3) + Vector3(r.x * (a[0] as Vector2).x * pinch, r.y * (a[0] as Vector2).y * pinch, 0.0))
			rows.append(row)
		for i in rows.size() - 1:
			for k in ring.size():
				var a: Vector3 = rows[i][k]
				var b: Vector3 = rows[i][(k + 1) % ring.size()]
				var c: Vector3 = rows[i + 1][(k + 1) % ring.size()]
				var d: Vector3 = rows[i + 1][k]
				var n := (b - a).cross(d - a).normalized()
				if n.dot(Vector3(ring[k].x, ring[k].y, 0.0)) < 0.0:
					n = -n
				for v in [a, b, c, a, c, d]:
					mesh.surface_set_normal(n)
					mesh.surface_add_vertex(v)
		mesh.surface_end()
		for i in N:
			var a: Array = at.call(i / float(N - 1))
			(hoops[i] as Node3D).transform = Transform3D(Basis.IDENTITY.scaled(Vector3((a[0] as Vector2).x, (a[0] as Vector2).y, 1.0)), a[1])
		for i in lamps.size():
			var on := 0.55 + 0.45 * sin(t * 9.0 - i * 0.9) if green < 0.5 else 1.0
			((lamps[i] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("col", Color(1.0, 0.56, 0.16).lerp(Color(0.3, 1.0, 0.5), green))
			CineKit.set_power(lamps[i], on * 1.3)


## Rook goes over to him: past his dark bow we see the Mixoo-1 far off with all
## her lights on and the attack shuttle coming from her; then the two doors,
## and her collar going out from the one to the other. opts: planet, sky.
static func board(opts := {}) -> CineShot:
	var o := {"planet": "umbara", "sky": "webs", "sky_energy": 0.75, "sky_turn": -82.0}
	o.merge(opts, true)
	var s := CineShots._space(o, SUN)
	s.length = 8.8
	_light(s, SUN)
	var world := CineShots._planet(s, o, WORLD_AT, WORLD_R)
	var mix := _mixoo(s)
	(mix.ship as Node3D).transform = Transform3D(Basis.from_euler(Vector3(-0.02, 0.22, 0.0)), Vector3(-34.0, 42.0, 330.0))
	CineKit.throttle(mix.ship, 0.35)
	# ---- him, dead
	var him := _him(s)
	var ship: Node3D = him.ship
	for l in him.lamps:
		l[2] = -10.0
	him["paint_off"] = -10.0
	him["panes_off"] = [-10.0, -10.0, -10.0]
	var ember := []
	for i in 2:
		_hole(ship, him.at[i], 8 + i)
		var g := CineKit.glow(1.1, Color(1.0, 0.40, 0.14), 0.0, 0.3)
		(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.3)
		g.position = him.at[i]
		ship.add_child(g)
		ember.append(g)
	var bits := _wreck(ship, Vector3(0.0, 3.4, 6.5), Vector3(0.0, 0.2, 0.6), 21, 1, 34)
	var fizz := _wreck(ship, him.at[1], Vector3(-0.4, 0.5, 0.7), 14, 26, 1)
	# ---- her
	var nu := AttackShuttle.create()
	nu.name = "shuttle"
	s.add_child(nu)
	AttackShuttle.hatch(nu, 0.0)
	AttackShuttle.legs(nu, 0.0)
	AttackShuttle.wings(nu, 0.0)
	var engines := []
	for i in 6:
		var e := CineKit.engine(AttackShuttle.spot(nu, "Engine%d" % (i + 1)).origin, 0.2, COLD, float(i) * 2.3)
		nu.add_child(e)
		engines.append(e)
	var lamps := []
	for l in [[Vector3(1.38, 0.95, -9.5), 1.4, PALE, 1.5], [Vector3(-1.38, 0.95, -9.5), 1.4, PALE, 1.5],
			[Vector3(15.9, -6.3, 5.0), 1.3, Color(0.2, 1.0, 0.42), 1.0], [Vector3(-15.9, -6.3, 5.0), 1.3, RED, 1.0]]:
		var g := CineKit.glow(float(l[1]), l[2], float(l[3]), 1.0)
		(g.material_override as ShaderMaterial).set_shader_parameter("lift", 0.2)
		(g.material_override as ShaderMaterial).set_shader_parameter("min_size", 0.02)
		g.position = l[0]
		nu.add_child(g)
		lamps.append([g, float(l[3])])
	var nose := SpotLight3D.new()       # her landing lights, on his tail
	nose.position = Vector3(0.0, 0.9, -9.6)
	nose.light_color = Color(0.92, 0.96, 1.0)
	nose.light_energy = 3.2
	nose.spot_range = 60.0
	nose.spot_angle = 24.0
	nose.spot_attenuation = 0.4
	nu.add_child(nose)
	var glow := OmniLight3D.new()       # the clamp's own lamps on the plating round it
	glow.omni_range = 4.5
	glow.light_energy = 0.0
	s.add_child(glow)
	var collar := _collar(nu)
	var jets := []                      # [from (hers), way, when, how long]
	for j in [[Vector3(1.9, 1.3, -8.9), Vector3(0.5, -0.2, -1.0), 4.95, 0.5], [Vector3(-1.9, 1.3, -8.9), Vector3(-0.5, -0.2, -1.0), 5.0, 0.45],
			[Vector3(1.9, 1.3, -8.9), Vector3(0.4, -0.3, -1.0), 5.85, 0.35], [Vector3(-1.9, 1.3, -8.9), Vector3(-0.4, -0.3, -1.0), 5.8, 0.4], [Vector3(-3.4, 1.0, -4.0), Vector3(-0.2, -1.0, 0.0), 6.15, 0.25],
			[Vector3(1.9, 1.3, -8.9), Vector3(0.5, -0.2, -1.0), 2.4, 0.9], [Vector3(-1.9, 1.3, -8.9), Vector3(-0.5, -0.2, -1.0), 2.5, 0.8]]:
		jets.append([_smoke(s, 7, Color(0.80, 0.88, 1.0), jets.size() + 40), j])
	s.sounds = [[4.9, "ramp_move", -16.0], [B_STOPS - 0.15, "servo_turn", -7.0], [B_LOCKS, "ramp_thud", -3.0], [B_LOCKS + 0.05, "door_close", -8.0], [B_LOCKS + 0.35, "hull_whine", -14.0], [B_LOCKS + 0.55, "hack_done", -14.0]]
	s.beds = [[0.0, B_STOPS + 0.4, "shuttle_in", -2.0, 0.6, 1.4], [0.0, -1.0, "space_bed", -10.0, 1.0]]
	s.step(func(t: float, _dt: float):
		_him_frame(him, t, 0.0, 0.0)
		var knock := CineKit.bump(t, B_LOCKS - 0.02, B_LOCKS + 0.08, B_LOCKS + 0.12, B_LOCKS + 1.3)
		# What is left of his turning dies away; by the time she is there he lies still.
		var turn := 1.0 - CineKit.ramp(t, 0.0, B_CUT)
		ship.transform = Transform3D(Basis.from_euler(Vector3(0.02 * turn - 0.004 * knock, -0.10 * turn, 0.12 * turn + 0.006 * knock)), Vector3(0.0, 0.0, -0.05 * knock))
		for i in 2:
			CineKit.set_power(ember[i], 0.34 + 0.16 * sin(t * 3.1 + i * 2.0) * sin(t * 1.3))
		bits.call(26.0 + t)
		fizz.call(fposmod(t - 1.1, 3.1) if t > 1.1 else -1.0)
		# ---- her way over: fast, then slower and slower, then a hand's breadth at a time
		var pos := B_AT
		var tip := 0.0
		if t < B_CUT:
			var u := t / B_CUT
			var k := 1.0 - (1.0 - u) * (1.0 - u) * 0.96 - 0.04 * (1.0 - u)
			pos = _bend(Vector3(-20.0, 15.0, 190.0), Vector3(-15.0, 9.0, 100.0), Vector3(-2.2, 1.0, 34.0), k)
			tip = 0.05 * (1.0 - k)
		else:
			var u := clampf((t - B_CUT) / (B_STOPS - B_CUT), 0.0, 1.0)
			var k := 1.0 - pow(1.0 - u, 2.2)
			pos = B_AT + Vector3(0.35 * (1.0 - smoothstep(0.0, 0.8, u)), 0.22 * (1.0 - smoothstep(0.1, 0.95, u)), 6.2 * (1.0 - k))
			tip = 0.012 * (1.0 - k)
		var still := 1.0 - CineKit.ramp(t, B_STOPS, B_LOCKS)
		nu.transform = Transform3D(Basis.from_euler(Vector3(tip, 0.0, (0.10 * (1.0 - CineKit.ramp(t, 0.0, 3.8)) + 0.012 * sin(t * 1.1)) * still)), pos + Vector3(0.03 * sin(t * 1.3), 0.04 * sin(t * 1.7), 0.0) * still + Vector3(0, 0, 0.03 * knock))
		var push := 1.1 - 0.75 * CineKit.ramp(t, 1.6, B_CUT) - 0.33 * CineKit.ramp(t, B_CUT, B_STOPS)
		CineShuttle._engines(engines, push)
		for i in lamps.size():
			CineKit.set_power(lamps[i][0], float(lamps[i][1]) * ((0.45 if t > B_CUT else 1.0) if i < 2 else 0.35 + 0.65 * CineKit.blink("strobe", t + i)))
		for j in jets:
			var q: Array = j[1]
			var u := t - float(q[2])
			var on := CineKit.bump(u, 0.0, 0.06, float(q[3]), float(q[3]) + 0.35)
			(j[0] as Callable).call(t, float(q[2]) - 0.5, on * 1.1, nu.transform * (q[0] as Vector3), (nu.transform.basis * (q[1] as Vector3)).normalized() * 9.0, 0.5, 1.5)
		# ---- the collar
		var out := CineKit.ramp(t, B_STOPS - 0.05, B_STOPS - 0.05 + B_REACH)
		var far := (nu.position.z - 9.42) - 4.24
		var green := CineKit.ramp(t, B_LOCKS + 0.35, B_LOCKS + 0.45)
		collar.call(lerpf(0.12, far, out), green, t)
		glow.position = Vector3(0.0, 1.9, lerpf(8.0, 4.7, out))
		glow.light_color = Color(1.0, 0.6, 0.25).lerp(Color(0.35, 1.0, 0.55), green)
		glow.light_energy = 0.5 * CineKit.ramp(t, B_CUT, B_CUT + 0.1) * (0.7 + 0.3 * sin(t * 9.0) * (1.0 - green))
		_shine(mix, Vector3(0, 4, 3), 0.55)
		if world != null:
			world.rotation.x = -0.09 - 0.0008 * t
		# (That side of the sky is the bright one: turned and dimmed, or it drowns the two doors.)
		_heaven(s, float(o.sky_turn) if t < B_CUT else 12.0, float(o.sky_energy) if t < B_CUT else 0.36)
		# ---- where we see it from
		s.shake = 0.03 + 0.45 * CineKit.bump(t, B_LOCKS - 0.02, B_LOCKS + 0.02, B_LOCKS + 0.06, B_LOCKS + 0.5)
		if t < B_CUT:
			s.cam.fov = 37.0
			var k := smoothstep(0.0, 1.0, t / B_CUT)
			var eye := Vector3(-17.5 + 2.5 * k, 8.8 - 1.2 * k, -21.0 + 1.5 * k)
			s.look(eye, eye + Vector3(0.33 + 0.04 * k, -0.06 - 0.02 * k, 1.0) * 40.0, -3.0 + 1.5 * k)
		else:
			s.cam.fov = 41.0
			var k := 1.0 - exp(-(t - B_CUT) / 2.6)
			s.look(Vector3(-12.4 + 1.8 * k, -1.9 + 0.5 * k, 5.4 + 0.5 * k), Vector3(0.0, 2.1, 8.9 - 1.3 * k), -4.0 + 1.0 * k))
	return s


# ================================================================ flying on

const ON_WAY := 45.0            ## the way we look (degrees round from astern)
const ON_EYE := Vector3(-110.0, -12.0, -208.0)


## The Mixoo-1 comes on over the dark world and the sun comes up behind her:
## what the page that says thank you has behind it (ThanksScreen). It never
## ends. She is right of the middle, the page has the left.
## opts: planet, sky, rise (seconds the sun takes).
static func onward(opts := {}) -> CineShot:
	var o := {"planet": "umbara", "sky": "webs", "sky_energy": 0.62, "sky_turn": 74.0, "rise": 22.0}
	o.merge(opts, true)
	var s := CineShots._space(o, Vector3(1.0, ON_WAY, 0.0))
	s.length = 30.0
	_light(s, Vector3(1.0, ON_WAY, 0.0))
	s.sun.light_color = Color(1.0, 0.82, 0.62)
	s.fill.rotation_degrees = Vector3(-26, ON_WAY - 205.0, 0)       # (starlight over our shoulder: her bow isn't black)
	s.fill.light_color = Color(0.66, 0.76, 1.0)
	s.fill.light_energy = 0.95
	var world := CineShots._planet(s, o, Vector3(1040.0, -1462.0, 1040.0), WORLD_R)
	# (Her thin air catches the light first, along the edge where the sun comes up.)
	var air := (world.get_child(1) as MeshInstance3D).material_override as ShaderMaterial if world != null else null
	var mix := _mixoo(s)
	var ship: Node3D = mix.ship
	_shine(mix, Vector3.ZERO, 0.0)
	var disc := CineKit.glow(900.0, Color(1.0, 0.90, 0.76), 0.0, 1.0)
	var halo := CineKit.glow(5200.0, Color(1.0, 0.56, 0.30), 0.0, 0.0)
	s.add_child(halo)
	s.add_child(disc)
	var dust := _dust(s, 70, Vector3(170.0, 80.0, 420.0), 61)
	s.beds = [[0.0, -1.0, "space_bed", -13.0, 3.0]]
	var rise := float(o.rise)
	s.step(func(t: float, _dt: float):
		var up := smoothstep(0.0, 1.0, t / rise)
		var way := ON_WAY - 1.5
		s.sun.rotation_degrees = Vector3(lerpf(4.6, 0.6, up), way, 0.0)
		s.sun.light_energy = 3.0 * smoothstep(0.2, 0.95, up)
		var far := s.sun.transform.basis.z * 9000.0
		disc.position = ON_EYE + far
		halo.position = ON_EYE + far * 0.6
		CineKit.set_power(disc, 1.4 * smoothstep(0.25, 0.8, up))
		CineKit.set_power(halo, 0.10 + 0.34 * smoothstep(0.0, 0.9, up))
		if air != null:
			air.set_shader_parameter("sun", (s.sun.transform.basis.z * 0.35 + Vector3.UP * lerpf(0.2, 1.0, up)).normalized())
			air.set_shader_parameter("col", Color(0.42, 0.54, 0.88).lerp(Color(1.35, 0.98, 0.86), up) * lerpf(0.35, 1.5, up))
		# (A big ship is never quite still.)
		var sway := Basis(Vector3.BACK, 0.020 * sin(t * 0.17)) * Basis(Vector3.RIGHT, 0.010 * sin(t * 0.13 + 1.0))
		ship.transform = Transform3D(sway, Vector3(0.0, 1.4 * sin(t * 0.11), 0.0))
		CineKit.throttle(ship, 0.95 + 0.05 * sin(t * 0.9))
		dust.call(t * 62.0, 3.2, 0.10)
		s.cam.fov = 38.0
		var eye := ON_EYE + Vector3(7.0 * sin(t * 0.05), 3.0 * sin(t * 0.071), 5.0 * sin(t * 0.043 + 0.6))
		s.look(eye, eye + Vector3(sin(deg_to_rad(ON_WAY)), 0.03, cos(deg_to_rad(ON_WAY))) * 100.0, 0.0))
	return s
