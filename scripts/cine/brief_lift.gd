class_name BriefLift
extends Node3D
## The gunships of the briefing (CineBrief) once they move: the one behind
## the ring takes the last two men, shuts her doors and goes; a second one
## stands close in front of the camera with her two pilots, lifts and crosses
## the picture; a third rises at the far end of the hall and flies out. That
## one also passes behind the ring in the opening.
##
## Where a gunship is: [second, her middle, heading, nose, roll] in degrees.
## Heading 0 is nose along +x, more of it turns her towards +z. nose: + up.
## roll: + her right side down.

const LAST := 11                ## the cut they leave in

const OURS := [
	[62.75, Vector3(1.75, 0.00, -3.90), 0.0, 0.0, 0.0],
	[63.05, Vector3(2.05, 0.07, -3.62), 0.3, -0.9, -0.4],
	[63.25, Vector3(3.05, 0.30, -2.78), 0.9, -3.4, 0.0],
	[63.45, Vector3(4.75, 0.68, -1.65), 1.8, -7.0, 0.8],
	[63.65, Vector3(6.95, 1.20, -0.45), 2.8, -10.4, 1.6],
	[63.85, Vector3(9.55, 1.86, 0.82), 4.0, -12.8, 2.4],
	[64.05, Vector3(12.55, 2.60, 2.20), 5.4, -13.6, 3.2],
	[64.30, Vector3(17.00, 3.75, 4.25), 7.4, -13.0, 4.0],
	[64.60, Vector3(23.50, 5.70, 7.30), 9.5, -10.0, 4.5],
	[65.20, Vector3(38.00, 9.80, 13.60), 12.0, -4.0, 4.0],
]
const NEAR := [
	[63.30, Vector3(13.55, 0.00, 17.20), 7.4, 0.0, 0.0],
	[63.55, Vector3(13.80, 0.16, 17.32), 7.4, -0.4, 0.3],
	[63.80, Vector3(14.55, 0.52, 17.70), 7.6, -1.5, 0.4],
	[64.00, Vector3(15.40, 0.96, 18.02), 7.8, -2.7, 0.2],
	[64.20, Vector3(16.45, 1.47, 18.26), 8.0, -3.9, -0.6],
	[64.40, Vector3(17.75, 1.95, 18.46), 8.2, -5.0, -1.8],
	[64.60, Vector3(19.45, 2.32, 18.62), 8.4, -6.0, -3.2],
	[64.80, Vector3(21.75, 2.62, 18.80), 8.4, -6.8, -4.4],
	[65.00, Vector3(24.50, 2.86, 19.08), 8.2, -7.6, -5.4],
	[65.20, Vector3(27.45, 2.96, 19.45), 7.9, -8.0, -6.0],
	[65.40, Vector3(30.20, 2.98, 19.85), 7.6, -8.0, -6.4],
	[65.70, Vector3(34.60, 3.25, 20.50), 7.4, -7.0, -6.5],
]
const FAR := [
	[64.70, Vector3(13.40, 0.00, -35.60), 26.0, 0.0, 0.0],
	[65.30, Vector3(13.75, 0.12, -35.40), 26.0, 0.3, 0.3],
	[65.60, Vector3(14.50, 0.42, -35.20), 26.5, -0.6, 1.0],
	[65.90, Vector3(15.95, 1.25, -34.90), 28.5, -3.5, 2.0],
	[66.20, Vector3(18.10, 2.50, -33.70), 32.5, -7.8, 3.2],
	[66.50, Vector3(20.95, 3.88, -30.60), 37.5, -11.8, 4.4],
	[66.80, Vector3(24.60, 5.08, -25.40), 43.5, -14.6, 5.4],
	[67.10, Vector3(29.10, 6.06, -18.70), 50.0, -15.6, 6.0],
	[67.40, Vector3(34.50, 6.98, -11.60), 56.5, -14.8, 6.0],
	[67.70, Vector3(40.90, 8.00, -4.20), 62.0, -12.5, 5.5],
	[68.00, Vector3(48.00, 9.30, 3.60), 66.0, -9.0, 5.0],
	[68.30, Vector3(56.00, 11.00, 11.80), 68.0, -5.0, 4.0],
]
const PASSES := [
	[0.95, Vector3(3.55, 5.95, -48.52), 57.0, 2.0, 0.0],
	[1.25, Vector3(5.57, 6.20, -41.96), 56.3, 2.2, 0.7],
	[1.50, Vector3(7.72, 6.42, -36.66), 55.7, 2.4, 1.2],
	[1.75, Vector3(10.12, 6.66, -31.54), 55.1, 2.6, 1.8],
	[2.00, Vector3(12.59, 7.26, -26.62), 54.6, 2.8, 2.4],
	[2.25, Vector3(14.97, 8.10, -21.94), 54.0, 3.0, 2.9],
	[2.50, Vector3(17.07, 9.03, -17.51), 53.4, 3.2, 3.0],
	[2.80, Vector3(19.00, 10.09, -12.56), 52.7, 3.4, 3.0],
	[3.10, Vector3(20.00, 10.85, -8.08), 52.0, 3.6, 3.0],
]

const DOORS := [61.10, 61.72]   ## they slide shut
const FAR_LAYER := 1 << 16      ## the far gunship, for the lamps over her
const NEAR_LAYER := 1 << 17     ## the near one
const PILOT_LAYER := 1 << 11    ## the men in the near one's cockpits
const DOOR_OPEN := 2.42         ## how far aft of its place a leaf stands open
const FLANK := 0.55              ## how much light her dark side gets while she is the near one
const LAMPS := [61.80, 62.9, 0.0]     ## when each one's headlights come on: ours, near, far

## The light that comes down on our gunship: [place, what it is aimed at, its
## colour, strength, the angle of its cone and how soft that is], cut by cut.
## In the last one it falls on her aft half and her open door, and her nose
## stands in the dark.
const SHAFT := {
	LAST: [Vector3(-1.6, 11.5, 1.2), Vector3(-0.9, 1.4, -3.3), "e4e8f4", 17.0, 25.0, 1.0],
}

var ours: Node3D
var near: Node3D
var far: Node3D
var _tops := {}                 ## the lamps that are on one gunship alone
var _lamps := {}                ## ship -> {beam, lens, flare}
var _leaves: Node3D
var _inside: Node3D             ## the bay as they go aboard
var _hooks: Array[MeshInstance3D] = []
var _seats: Array = []          ## the near one's pilots
var _crew: Array = []           ## ours
var _coats: Array[ShaderMaterial] = []   ## the paint on our gunship
var _seen := -1                 ## the cut that was drawn last


static func make(ship: Node3D) -> BriefLift:
	var out := BriefLift.new()
	out.name = "Lift"
	out.ours = ship
	CineBreach.shut_doors(ship)
	out._leaves = ship.get_node("BayDoors")
	# (the door on her other side is shut all along, so the bay is dark)
	var other := Node3D.new()
	other.name = "FarDoor"
	ship.add_child(other)
	for part: MeshInstance3D in out._leaves.get_children():
		if (part.transform * part.mesh.get_aabb()).get_center().x < 0.0:
			part.reparent(other, false)
	out._inside = out._bay()
	out.add_child(out._inside)
	out.near = out._ship()
	out.far = out._ship()
	var known := {}
	for s in [ship, out.near, out.far]:
		# (the ball turrets beside the doors would stand in front of them)
		for part: Node in apart(s, _of_turret, "Turret", known):
			part.free()
		var coats := wear(s, 1.0 if s == out.near else 1.5)
		if s == ship:
			out._coats = coats
		elif s == out.near:
			for coat in coats:
				coat.set_shader_parameter("glint", 0.35)
		_lined(s, s == out.far)
		out._lamps[s] = _headlights(s)
		_red_glass(s, 0.75 if s == out.far else 0.40)
	for l: Array in [[out.near, NEAR_LAYER], [out.far, FAR_LAYER]]:
		for mi: MeshInstance3D in (l[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			mi.layers = l[1]
	out._tops = {
		"near": out._top(NEAR_LAYER, "f3eee6", 40.0), "edge": out._top(NEAR_LAYER, "fdf3ee", 17.0), "pilots": out._top(PILOT_LAYER, "f4f2ee", 30.0), "flank": out._top(NEAR_LAYER, "dcdad2", 75.0),
		"ours": out._top(CineBrief.SHIP_LAYER, "dfe4ee", 38.0), "frame": out._top(CineBrief.SHIP_LAYER, "f7ead6", 38.0), "far": out._top(FAR_LAYER, "dde2ea", 34.0), "beam": out._top(FAR_LAYER, "fff6ea", 10.0),
	}
	out._seats = [out._pilot(out.near, FRONT_SEAT, 0, PILOT_LAYER), out._pilot(out.near, REAR_SEAT, 1, PILOT_LAYER)]
	out._crew = [out._pilot(ship, FRONT_SEAT, 0), out._pilot(ship, REAR_SEAT, 1)]
	out.far.add_child(_shapes())
	return out


## A lamp for whatever is on one layer alone.
func _top(layer: int, color: String, cone: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_cull_mask = layer
	l.light_color = Color(color)
	l.spot_angle = cone
	l.spot_range = 40.0
	l.spot_attenuation = 0.5
	l.light_specular = 0.4
	l.visible = false
	add_child(l)
	return l


## Puts one of them where it is wanted.
func _shine(called: String, from: Vector3, at: Vector3, power: float) -> void:
	var l: SpotLight3D = _tops[called]
	l.visible = power > 0.01
	l.light_energy = power
	if l.visible:
		l.look_at_from_position(from, at)


## Parts of a gunship's hull as meshes of their own: every triangle that `is`
## says belongs to them (its three corners in ship space: x across her, y up, z
## towards her tail). `known`: what has been cut so far, for the next ship of
## the same model.
static func apart(ship: Node3D, is_part: Callable, called: String, known := {}) -> Array:
	var out := []
	for mi: MeshInstance3D in ship.find_children("LAAT*", "MeshInstance3D", true, false):
		if not known.has(mi.mesh):
			var to := Transform3D.IDENTITY
			var n: Node = mi
			while n != ship:
				to = (n as Node3D).transform * to
				n = n.get_parent()
			var arrays := (mi.mesh as ArrayMesh).surface_get_arrays(0)
			var at: PackedVector3Array = to * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var body := PackedInt32Array()
			var apart_from_it := PackedInt32Array()
			for i in range(0, index.size(), 3):
				var list := apart_from_it if is_part.call(at[index[i]], at[index[i + 1]], at[index[i + 2]]) else body
				list.append(index[i])
				list.append(index[i + 1])
				list.append(index[i + 2])
			var both := []
			if not body.is_empty() and not apart_from_it.is_empty():
				for k in 2:
					arrays[Mesh.ARRAY_INDEX] = body if k == 0 else apart_from_it
					var mesh := ArrayMesh.new()
					mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
					mesh.surface_set_material(0, mi.get_active_material(0))
					both.append(mesh)
			known[mi.mesh] = both
		var cut: Array = known[mi.mesh]
		if cut.is_empty():
			continue
		var part := MeshInstance3D.new()
		mi.mesh = cut[0]
		part.mesh = cut[1]
		part.transform = mi.transform
		part.name = "%s%s%d" % [called, "Glass" if String(mi.name).contains("Glass") else "", out.size()]
		part.material_override = mi.material_override
		mi.get_parent().add_child(part)
		out.append(part)
	return out


## Is it in a ball turret beside the bay, or in the arm that holds it? (Or one
## of the few white specks that lie on her floor.)
static func _of_turret(p: Vector3, q: Vector3, r: Vector3) -> bool:
	var a := Vector3(minf(absf(p.x), minf(absf(q.x), absf(r.x))), minf(p.y, minf(q.y, r.y)), minf(p.z, minf(q.z, r.z)))
	var b := Vector3(maxf(absf(p.x), maxf(absf(q.x), absf(r.x))), maxf(p.y, maxf(q.y, r.y)), maxf(p.z, maxf(q.z, r.z)))
	var ball := a.x > 1.60 and b.x < 3.90 and a.y > -1.56 and b.y < 0.0 and a.z > -2.01 and b.z < -0.45
	var arm := a.x > 1.03 and b.x > 1.20 and b.x < 2.09 and a.y > -1.005 and b.y < -0.80 and a.z > -1.215 and b.z < -0.48
	var speck := a.y > -1.5472 and b.y < -1.5445
	return ball or arm or speck


## A dark sheet inside her far side, so that nobody sees the hall through the
## slots of her two sides: [how far out, how high] from its top edge down, and
## from where to where it runs (z). SET_IN: how much further in it lies at which z
## (her side is thicker towards her nose).
const SET_IN := [Vector2(-2.6, 0.095), Vector2(-0.55, 0.035), Vector2(1.95, 0.0), Vector2(5.0, 0.0), Vector2(5.7, 0.0)]
const LINING := [[Vector2(0.70, 1.0), Vector2(0.725, 0.62), Vector2(1.405, -0.70), 5.0], [Vector2(1.405, -0.70), Vector2(1.535, -0.78), Vector2(1.655, -1.05), Vector2(1.685, -1.56), Vector2(1.20, -1.565), 2.9],
	[Vector2(0.70, 1.0), Vector2(0.725, 0.62), Vector2(1.085, -0.08), 5.7]]


## `both`: another one inside her near side, for the ship that flies through
## the light far away: the haze in her bay would shine out of the slots.
static func _lined(ship: Node3D, both := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in LINING:
		for k in SET_IN.size() - 1:
			var z0: float = SET_IN[k].x
			var z1 := minf(SET_IN[k + 1].x, part[-1])
			if z1 <= z0:
				continue
			var n0 := CineBreach.TAPER * (z0 - CineBreach.LEAF_AT) - float(SET_IN[k].y)
			var n1 := CineBreach.TAPER * (z1 - CineBreach.LEAF_AT) - float(SET_IN[k + 1].y)
			for i in part.size() - 2:
				var a: Vector2 = part[i]
				var b: Vector2 = part[i + 1]
				var c := [Vector3(-a.x - n0, a.y, z0), Vector3(-a.x - n1, a.y, z1), Vector3(-b.x - n1, b.y, z1), Vector3(-b.x - n0, b.y, z0)]
				for m: int in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(c[m])
				if both:
					for m: int in [0, 1, 2, 0, 2, 3]:
						st.add_vertex(c[m] * Vector3(-1.0, 1.0, 1.0))
	var mi := MeshInstance3D.new()
	mi.name = "Lining"
	mi.mesh = st.commit()
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_DISABLED
	black.albedo_color = Color(0.010, 0.010, 0.012)
	mi.material_override = black
	ship.add_child(mi)


func _ship() -> Node3D:
	var s := CineLaat.gunship([])
	CineBreach.shut_doors(s)
	(s.get_meta("lamp") as OmniLight3D).visible = false
	CineKit.throttle(s, 0.0)
	s.visible = false
	add_child(s)
	return s


## Years of service on a gunship's paint: it goes dull and dark. Streaks run
## down her sides, and the lower a part sits the dirtier it is.
const DIRT := "
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform mat4 to_ship;
uniform float much = 1.0;
uniform float deck = 1.0;                   // how dark the bay's floor is
varying vec3 at;
varying vec3 up;
float blots(vec3 w, float k) {
	return texture(grime, at.zy * k).g * w.x + texture(grime, at.xz * k + 0.3).g * w.y + texture(grime, at.xy * k + 0.6).g * w.z;
}
vec3 worn() {
	vec3 w = pow(abs(up), vec3(3.0));
	w /= w.x + w.y + w.z;
	float blot = blots(w, 0.09);
	float fine = blots(w, 0.37);
	float runs = texture(grime, vec2(at.z * 0.30, at.y * 0.030 + 0.4)).g * w.x + texture(grime, vec2(at.x * 0.30 + 0.5, at.y * 0.030)).g * w.z + 0.5 * w.y;
	float clean = smoothstep(0.26, 0.60, blot * 0.6 + fine * 0.4);
	float low = smoothstep(-1.2, 1.2, at.y);
	vec3 coat = mix(vec3(0.44, 0.415, 0.37), vec3(0.90, 0.88, 0.83), clean);
	coat *= mix(0.80, 1.0, low) * mix(0.66, 1.0, smoothstep(0.32, 0.55, runs));
	float tread = step(0.7, up.y) * step(-1.62, at.y) * step(at.y, -1.45) * step(abs(at.x), 1.6);
	return max(mix(vec3(1.0), coat, much), vec3(0.12)) * mix(1.0, deck, tread);
}
"
## The ship's own skin with it. The red is a deep one here.
const PAINT := "
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
" + DIRT + "
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lamps : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 shines = vec3(0.0);
uniform float tinted = 0.0;                 // the mesh's own colours count
uniform float glint = 0.0;                  // the light on the post at the tip of her nose
uniform float shade = 1.0;                  // what is left of the paint on her nose where it stands in the dark
void vertex() {
	at = (to_ship * vec4(VERTEX, 1.0)).xyz;
	up = normalize(mat3(to_ship) * NORMAL);
	if (tinted < 0.5) { COLOR = vec4(1.0); }
}
void fragment() {
	vec3 c = texture(skin, UV).rgb * COLOR.rgb;
	float red = smoothstep(0.03, 0.12, c.r - max(c.g, c.b) * 1.15) * step(c.g, c.b * 1.6 + 0.02);
	c = mix(c, vec3(c.r * 1.05, c.g * 0.18, c.b * 0.52), red);
	vec3 m = texture(orm, UV).rgb;
	vec3 coat = worn();
	// (her wings and the red are kept cleaner; the ends of the wings are red)
	coat = mix(coat, vec3(1.0), max(0.7 * red, 0.8 * smoothstep(2.2, 3.4, abs(at.x))));
	float tip = smoothstep(7.66, 7.68, abs(at.x));
	c = mix(c, vec3(0.42, 0.045, 0.09), tip);
	// (what is slung under them is dark)
	float slung = step(abs(at.y - 3.175 + 0.5 * abs(at.x)), 0.16) * step(abs(abs(at.x) - 4.85), 0.45) * step(abs(at.z - 3.7), 0.9);
	c *= mix(1.0, 0.28, slung);
	c *= mix(1.0, shade, smoothstep(1.9, 3.4, -at.z) * (1.0 - red));
	// (the post at the tip of her nose is white)
	float soft = fwidth(at.x) + fwidth(at.y) + 0.002;
	float post = step(at.z, -4.15) * (1.0 - smoothstep(-soft, soft, abs(at.x) - 0.34)) * smoothstep(-soft, soft, at.y + 0.36) * (1.0 - smoothstep(-soft, soft, at.y - 0.66)) * smoothstep(0.45, 0.75, abs(up.z));
	c = mix(c, vec3(0.74, 0.73, 0.69) * (0.6 + 0.8 * dot(c, vec3(0.333))), post);
	coat = mix(coat, vec3(1.0), 0.8 * post);
	ALBEDO = c * coat;
	NORMAL_MAP = texture(bumps, UV).xyz;
	METALLIC = m.b * 0.5 * (1.0 - red);
	ROUGHNESS = mix(clamp(m.g + 0.25 * (1.0 - coat.g), 0.2, 1.0), 0.38, red);
	SPECULAR = 0.4;
	EMISSION = texture(lamps, UV).rgb * shines + c * (glint * post);
}
"
const SHINES := 0.08             ## what is left of the small lamps in her doorways
const GRIME := "res://assets/ground/dirty_concrete_albedo.jpg"


## Gives back the paints it made.
static func wear(ship: Node3D, much := 1.0) -> Array[ShaderMaterial]:
	var coats: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).contains("Glass") or mi.mesh == null:
			continue
		var to := Transform3D.IDENTITY
		var up: Node = mi
		while up != ship:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		var was := mi.get_active_material(0) as BaseMaterial3D
		if was == null or was.albedo_texture == null or was.normal_texture == null or was.roughness_texture == null:
			continue
		var given := {"grime": load(GRIME), "to_ship": to, "much": much, "skin": was.albedo_texture, "bumps": was.normal_texture,
			"orm": was.roughness_texture, "tinted": 1.0 if was.vertex_color_use_as_albedo else 0.0}
		if was.emission_enabled and was.emission_texture != null:
			given["lamps"] = was.emission_texture
			given["shines"] = Vector3(was.emission.r, was.emission.g, was.emission.b) * was.emission_energy_multiplier * SHINES
		var paint := CineKit.shader_mat(PAINT, given)
		mi.material_override = paint
		coats.append(paint)
	return coats


## Red glass in the two canopies, with light lying across it in streaks; the
## turrets' stays clear. (x is across the ship and z up in the model's own
## space.)
const GLASS := "
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float thick = 0.40;
varying vec3 at;
void vertex() { at = VERTEX; }
float streak(float u, float mid, float wide) { return 1.0 - smoothstep(0.0, wide, abs(u - mid)); }
void fragment() {
	float cabin = step(abs(at.x), 1.0) * step(0.55, at.z);
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	ALBEDO = mix(vec3(0.19), vec3(0.40, 0.11, 0.13), cabin);
	ROUGHNESS = 0.16;
	SPECULAR = 0.5;
	float lean = fract((at.y + at.z * 0.55 + at.x * 0.9) * 0.62);
	float light = streak(lean, 0.34, 0.09) + 0.6 * streak(lean, 0.56, 0.035);
	EMISSION = vec3(0.085, 0.036, 0.040) * cabin * (0.5 + 1.6 * edge + 1.0 * light);
	ALPHA = mix(0.22, clamp(thick + 0.10 * light + 0.5 * edge, 0.0, 0.92), cabin);
}
"


static func _red_glass(ship: Node3D, thick: float) -> void:
	for mi: MeshInstance3D in ship.find_children("*Glass*", "MeshInstance3D", true, false):
		mi.material_override = CineKit.shader_mat(GLASS, {"thick": thick})


## ---------------------------------------------------------------- the pilots

const FRONT_SEAT := Vector3(0.0, 0.02, -3.56)
const REAR_SEAT := Vector3(0.0, 0.62, -1.62)
const PILOT := {"name": "Pilot", "rank": "corporal", "role": "Pilot", "cls": "pilot"}


func _pilot(ship: Node3D, at: Vector3, i: int, layer := 0) -> PilotSeat:
	var rig := TrooperRig.create(1.8, Color.WHITE, TrooperRig.look_for(PILOT), false)
	rig.transform = Transform3D(Basis(Vector3.UP, PI), at)
	ship.add_child(rig)
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		if layer != 0:
			(mi as MeshInstance3D).layers = layer
	var seat := PilotSeat.on_rig(rig, ship)
	for side: String in ["l", "r"]:
		var x := -0.17 if side == "l" else 0.17
		seat.hold(side, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(12.0)), at + Vector3(x, 0.66, -0.40)))
		seat.press(side, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(38.0)), at + Vector3(x * 0.8, 0.02, -0.80)))
	seat.elbows = {"l": 0.4 + 0.1 * i, "r": 0.35}
	return seat


static func _there(crew: Array, yes: bool) -> void:
	for seat: PilotSeat in crew:
		seat.rig.visible = yes
		seat.rig.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


## The two in the far one, who is never near enough to see more of them than
## a helmet and shoulders in a dark seat.
static func _shapes() -> MeshInstance3D:
	var st := SurfaceTool.new()
	for at: Vector3 in [FRONT_SEAT, REAR_SEAT]:
		var back := BoxMesh.new()
		back.size = Vector3(0.62, 1.15, 0.16)
		var helmet := SphereMesh.new()
		helmet.radius = 0.155
		helmet.height = 0.34
		helmet.radial_segments = 12
		helmet.rings = 6
		var chest := CapsuleMesh.new()
		chest.radius = 0.17
		chest.height = 0.56
		chest.radial_segments = 12
		for part: Array in [[back, Vector3(0.0, 0.85, 0.26), Basis.IDENTITY, Color(0.02, 0.02, 0.022)], [helmet, Vector3(0.0, 1.30, -0.04), Basis.IDENTITY, Color(0.34, 0.34, 0.35)],
				[chest, Vector3(0.0, 0.88, 0.0), Basis(Vector3.BACK, PI * 0.5), Color(0.24, 0.24, 0.25)]]:
			var arrays := (part[0] as PrimitiveMesh).get_mesh_arrays()
			var paint := PackedColorArray()
			paint.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			paint.fill(part[3])
			arrays[Mesh.ARRAY_COLOR] = paint
			var one := ArrayMesh.new()
			one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			st.append_from(one, 0, Transform3D(part[2], at + part[1]))
	var mi := MeshInstance3D.new()
	mi.name = "Shapes"
	mi.mesh = st.commit()
	var dull := Models.mat(Color.WHITE, 0.0, 0.8)
	dull.vertex_color_use_as_albedo = true
	mi.material_override = dull
	mi.layers = FAR_LAYER
	return mi


## What they do. In the near one the front man goes over his switches, looks
## across at our gunship as she lifts and then ahead; the one behind checks to
## his sides and settles. The two in ours only move their heads.
func _fly(t: float) -> void:
	var front: TrooperRig = _seats[0].rig
	var rear: TrooperRig = _seats[1].rig
	front.head_turn = CineMoves._line([[60.6, 4.0], [61.3, 4.0], [61.75, -9.0], [62.2, -7.0], [62.75, 22.0], [63.5, 26.0], [63.95, 2.0], [66.0, 0.0]], t)
	front.head_nod = CineMoves._line([[60.6, 10.0], [61.3, 12.0], [61.75, 5.0], [62.4, 3.0], [63.4, 0.0], [63.95, 6.0], [64.4, -2.0]], t)
	front.chest_turn = CineMoves._line([[62.5, 0.0], [63.0, 7.0], [63.6, 7.0], [64.1, 0.0]], t)
	(_seats[0] as PilotSeat).sway = Vector2(0.6 * sin(t * 1.3), CineMoves._line([[63.7, 0.0], [64.1, 3.0], [64.6, -2.0], [65.2, 0.0]], t))
	rear.head_turn = CineMoves._line([[61.0, -14.0], [61.9, -12.0], [62.35, 16.0], [63.1, 18.0], [63.6, 0.0]], t)
	rear.head_nod = CineMoves._line([[61.0, 6.0], [61.9, 8.0], [62.35, 2.0], [63.2, 9.0], [63.8, 2.0]], t)
	(_seats[1] as PilotSeat).sway = Vector2(0.7 * sin(t * 1.1 + 2.0), CineMoves._line([[63.8, 0.0], [64.2, 2.5], [64.7, -1.5], [65.2, 0.0]], t))
	front = _crew[0].rig
	rear = _crew[1].rig
	front.head_turn = CineMoves._line([[59.4, -20.0], [60.6, -24.0], [61.2, -6.0], [62.0, 4.0], [62.6, -10.0], [63.1, 0.0]], t)
	front.head_nod = CineMoves._line([[60.6, 6.0], [61.3, 12.0], [62.1, 8.0], [62.7, 0.0]], t)
	rear.head_turn = CineMoves._line([[60.0, 8.0], [60.9, 14.0], [61.6, -18.0], [62.5, -14.0], [63.0, 0.0]], t)
	rear.head_nod = CineMoves._line([[60.0, 10.0], [61.4, 6.0], [62.3, 8.0], [63.0, 2.0]], t)


## ---------------------------------------------------------------- the lamps

const LAMP := Vector3(1.50, -1.20, -2.86)      ## the middle of the glass, on her right cheek behind the gun
const LAMP_LEFT := Vector3(-1.66, -0.72, -3.70)   ## the other one: further ahead, so that it shows past her nose
const LAMP_OUT := Vector3(0.22, -0.05, -1.0)   ## the way it faces
const LAMP_SIZE := Vector2(0.33, 0.44)         ## half of it across and up
const LAMP_LIGHT := Color(0.96, 0.97, 1.0)


## Six-sided, taller than wide: a ring of corners `k` times as large as the
## glass, `back` behind it (z towards her tail).
static func _corners(k: float, back: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c: Vector2 in [Vector2(1, 0), Vector2(0.56, 1), Vector2(-0.56, 1), Vector2(-1, 0), Vector2(-0.56, -1), Vector2(0.56, -1)]:
		out.append(Vector3(c.x * LAMP_SIZE.x * k, c.y * LAMP_SIZE.y * k, back))
	return out


## The skin between rings of corners, one after the other.
static func _skin(rings: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in rings.size() - 1:
		for k in 6:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % 6]
			var c: Vector3 = rings[i + 1][(k + 1) % 6]
			var d: Vector3 = rings[i + 1][k]
			for p: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _headlights(ship: Node3D) -> Dictionary:
	var out := {"lens": [], "flare": []}
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.vertex_color_use_as_albedo = true
	glass.albedo_color = Color.BLACK
	out["glass"] = glass
	var shell := Models.mat(Color(0.055, 0.055, 0.060), 0.3, 0.7)
	shell.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rim := Models.mat(Color(0.50, 0.50, 0.48), 0.3, 0.45)
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (brightest in the middle of the glass)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round_it := _corners(0.95, -0.005)
	var inner := _corners(0.70, -0.035)
	for k in 6:
		var n := (k + 1) % 6
		for e: Array in [[Vector3(0, 0, -0.05), 1.0], [inner[k], 0.96], [inner[n], 0.96], [inner[k], 0.96], [round_it[k], 0.50], [round_it[n], 0.50], [inner[k], 0.96], [round_it[n], 0.50], [inner[n], 0.96]]:
			st.set_color(Color(e[1], e[1], e[1]))
			st.add_vertex(e[0])
	var pane := st.commit()
	for side: float in [1.0, -1.0]:
		var lamp := Node3D.new()
		lamp.name = "Headlight"
		var way := Vector3(LAMP_OUT.x * side, LAMP_OUT.y, LAMP_OUT.z).normalized()
		lamp.transform = Transform3D(Basis.looking_at(way), LAMP if side > 0.0 else LAMP_LEFT)
		ship.add_child(lamp)
		lamp.add_child(_skin([_corners(0.95, 0.0), _corners(0.98, -0.03), _corners(1.06, -0.03), _corners(1.08, 0.03)], rim))
		lamp.add_child(_skin([_corners(1.07, 0.02), _corners(1.12, 0.10), _corners(1.08, 0.34), _corners(0.62, 0.72)], shell))
		var lens := MeshInstance3D.new()
		lens.mesh = pane
		lens.material_override = glass
		lamp.add_child(lens)
		out.lens.append(lamp)
		var flare := CineKit.glow(1.05, LAMP_LIGHT, 0.0, 0.2)
		flare.position = Vector3(0.0, 0.0, -0.12)
		lamp.add_child(flare)
		out.flare.append(flare)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0.0, -1.0, -5.0)
	beam.rotation_degrees = Vector3(-9.0, 0.0, 0.0)
	beam.spot_range = 45.0
	beam.spot_angle = 30.0
	beam.spot_attenuation = 0.8
	beam.light_color = LAMP_LIGHT
	beam.light_energy = 0.0
	ship.add_child(beam)
	out["beam"] = beam
	return out


## k: 0 off, 1 on. The haze round a lamp is only there for who it shines at.
func _lit(ship: Node3D, k: float, eye: Vector3) -> void:
	var l: Dictionary = _lamps[ship]
	(l.glass as StandardMaterial3D).albedo_color = Color(0.05, 0.055, 0.06).lerp(Color(2.3, 2.3, 2.2), k)
	for i in 2:
		var lamp: Node3D = l.lens[i]
		var f: MeshInstance3D = l.flare[i]
		var seen := (eye - lamp.global_position).normalized().dot(-lamp.global_basis.z.normalized())
		var power := 0.06 * k * TrooperRig.ease(seen, 0.05, 0.75)
		f.visible = power > 0.004
		CineKit.set_power(f, power)
	(l.beam as SpotLight3D).light_energy = 5.0 * k
	(l.beam as SpotLight3D).visible = k > 0.01


## ---------------------------------------------------------------- the flying

static func _along(keys: Array, t: float) -> Array:
	var n := keys.size()
	var i := 0
	while i + 2 < n and t > float(keys[i + 1][0]):
		i += 1
	if t <= float(keys[0][0]):
		return keys[0].slice(1)
	var out := []
	var t0 := float(keys[i][0])
	var h := float(keys[i + 1][0]) - t0
	var u := minf((t - t0) / h, 1.0)
	for k in range(1, 5):
		var a: Variant = keys[i][k]
		var b: Variant = keys[i + 1][k]
		var ma: Variant = (b - a) / h if i == 0 else (b - keys[i - 1][k]) / (float(keys[i + 1][0]) - float(keys[i - 1][0]))
		var mb: Variant = (b - a) / h if i + 2 >= n else (keys[i + 2][k] - a) / (float(keys[i + 2][0]) - t0)
		if i == 0:
			ma = ma * 0.0
		out.append(a * (2.0 * u * u * u - 3.0 * u * u + 1.0) + ma * h * (u * u * u - 2.0 * u * u + u) + b * (3.0 * u * u - 2.0 * u * u * u) + mb * h * (u * u * u - u * u))
	if t > t0 + h:
		out[0] = out[0] + (keys[n - 1][1] - keys[n - 2][1]) / h * (t - t0 - h)
	return out


## A gunship on her way: along her keys, rocking a little on her engines from
## the moment she is off the deck.
static func _put(ship: Node3D, keys: Array, t: float, own: float) -> void:
	var at := _along(keys, t)
	var off := TrooperRig.ease(t, float(keys[0][0]), float(keys[0][0]) + 0.5)
	var pos: Vector3 = at[0] + Vector3(0.03 * sin(t * 1.9 + own), 0.05 * sin(t * 2.6 + own * 2.0), 0.03 * sin(t * 2.2 + own)) * off
	var turn := Basis(Vector3.UP, -PI * 0.5 - deg_to_rad(float(at[1])))
	turn = turn * Basis(Vector3.RIGHT, deg_to_rad(float(at[2]) + 0.5 * sin(t * 2.2 + own) * off)) * Basis(Vector3.BACK, -deg_to_rad(float(at[3]) + 0.7 * sin(t * 1.7 + own) * off))
	ship.transform = Transform3D(turn, pos + Vector3(0.0, CineBrief.SHIP_UP, 0.0))


## ---------------------------------------------------------------- her bay

const WALL_FOOT := Vector2(1.32, -6.52)   ## the slanted face of her far door in the cut where she is large: [up from the bay's floor, z]
const WALL_TOP := Vector2(3.36, -5.46)
const RIBS := [[-2.7, -26.0], [-2.15, -26.0], [-1.6, -26.0], [-1.05, -26.0], [-0.5, -26.0], [0.05, -26.0], [0.6, -26.0], [1.75, 20.0], [2.3, 20.0], [2.85, 20.0], [3.4, 20.0], [3.95, 20.0], [4.5, 20.0]]   ## [x, how far it leans]
const HOSE := [Vector2(3.05, 1.9), Vector2(3.0, 1.1), Vector2(2.74, 0.78), Vector2(2.76, 0.55), Vector2(3.12, -0.1), Vector2(3.08, -1.4)]   ## a pipe along that wall (x, up it)
## The handles: two rows of them, [z, how high their lower end is, how high the
## rail is they hang from], where nobody's head comes.
const ROWS := [[-4.42, 2.10, 2.56], [-5.05, 1.98, 2.52]]
const LOOP := Vector2(0.070, 0.22)        ## a handle across, and how tall it is
const BAY_LAYER := 1 << 10                ## her walls, for the lamp at their foot


static func _box(st: SurfaceTool, size: Vector3, at: Transform3D) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	st.append_from(bm, 0, at)


## A round bar from `a` to `b`.
static func _bar(st: SurfaceTool, a: Vector3, b: Vector3, r: float) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b) + r
	cm.radial_segments = 6
	cm.rings = 0
	st.append_from(cm, 0, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5))


static func _made(st: SurfaceTool, mat: Material, on: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.layers = 1 | BAY_LAYER
	on.add_child(mi)
	return mi


## What is seen of the bay as they go aboard: ribs and a pipe on its far wall,
## a low panel along the foot of that, seams on the floor, handles that hang in
## two rows, and some light on the men in it.
func _bay() -> Node3D:
	var bay := Node3D.new()
	bay.name = "Bay"
	var floor_up := CineBrief.SHIP_UP + CineLaat.FLOOR - SUNK
	var up := Vector3(0.0, WALL_TOP.x - WALL_FOOT.x, WALL_TOP.y - WALL_FOOT.y).normalized()
	var wall := Node3D.new()
	wall.transform = Transform3D(Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), Vector3(0.0, floor_up + (WALL_FOOT.x + WALL_TOP.x) * 0.5, (WALL_FOOT.y + WALL_TOP.y) * 0.5))
	bay.add_child(wall)
	var plates := Models.mat(Color(0.130, 0.131, 0.133), 0.2, 0.8)
	var dull := Models.mat(Color(0.200, 0.202, 0.205), 0.2, 0.7)
	var pale := Models.mat(Color(0.40, 0.39, 0.375), 0.2, 0.55)
	for m: StandardMaterial3D in [plates, dull]:
		m.albedo_color = m.albedo_color * 2.0
		m.albedo_texture = load(GRIME)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.45, 0.18, 0.45)
	var back := SurfaceTool.new()
	_box(back, Vector3(9.0, 3.9, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.8, 0.0, -0.06)))
	_made(back, plates, wall)
	var ribs := SurfaceTool.new()
	var lips := SurfaceTool.new()
	for row: Array in RIBS:
		var on := Transform3D(Basis(Vector3.BACK, deg_to_rad(float(row[1]))), Vector3(row[0], 0.0, 0.0))
		_box(ribs, Vector3(0.24, 4.3, 0.12), on)
		_box(lips, Vector3(0.026, 4.3, 0.17), on.translated_local(Vector3(0.125 if float(row[1]) < 0.0 else -0.125, 0.0, 0.0)))
	for i in HOSE.size() - 1:
		_bar(lips, Vector3(HOSE[i].x, HOSE[i].y, 0.13), Vector3(HOSE[i + 1].x, HOSE[i + 1].y, 0.13), 0.026)
	_made(ribs, dull, wall)
	_made(lips, pale, wall)
	# The panel at the foot, in three pieces, and the seams of the floor.
	var low := SurfaceTool.new()
	var edge := SurfaceTool.new()
	for x: Array in [[-1.75, 1.7], [0.15, 1.9], [2.35, 2.1]]:
		var on := Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(float(x[0]), floor_up + 0.36, -6.02))
		_box(low, Vector3(float(x[1]) - 0.06, 0.74, 0.10), on)
		_box(edge, Vector3(float(x[1]) - 0.06, 0.030, 0.13), on.translated_local(Vector3(0.0, 0.38, 0.0)))
		_box(edge, Vector3(0.026, 0.72, 0.12), on.translated_local(Vector3(float(x[1]) * 0.5 - 0.05, 0.0, 0.004)))
	for i in 11:
		_box(low, Vector3(0.016, 0.004, 3.5), Transform3D(Basis.IDENTITY, Vector3(-1.35 + 0.46 * i, floor_up + 0.001, -4.45)))
	for i in 8:
		_box(low, Vector3(5.0, 0.004, 0.016), Transform3D(Basis.IDENTITY, Vector3(0.95, floor_up + 0.001, -2.75 - 0.46 * i)))
	_made(low, dull, bay)
	_made(edge, pale, bay)
	# The rails and the handles.
	var steel := Models.mat(Color(0.56, 0.56, 0.55), 0.0, 0.5)
	var black := Models.mat(Color(0.045, 0.045, 0.047), 0.2, 0.8)
	var rails := SurfaceTool.new()
	for row: Array in ROWS:
		var z: float = row[0]
		var high: float = row[2]
		_box(rails, Vector3(6.6, 0.045, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.9, high, z)))
		for i in 6:
			_box(rails, Vector3(0.05, 1.6, 0.05), Transform3D(Basis.IDENTITY, Vector3(-2.0 + 1.15 * i, high + 0.8, z)))
		var loop := SurfaceTool.new()
		var foot := float(row[1]) - high
		var top := foot + LOOP.y
		# (its bar runs straight down one side of the grip)
		for part: Array in [[Vector3.ZERO, Vector3(0, top, 0), 0.0065], [Vector3(0, top, 0), Vector3(0, foot, 0), 0.0095], [Vector3(0, top, 0), Vector3(LOOP.x, top - 0.055, 0), 0.0095],
				[Vector3(LOOP.x, top - 0.055, 0), Vector3(LOOP.x, foot, 0), 0.0095], [Vector3(LOOP.x, foot, 0), Vector3(0, foot, 0), 0.0095]]:
			_bar(loop, part[0], part[1], part[2])
		var handle := loop.commit()
		for i in 11:
			var mi := MeshInstance3D.new()
			mi.mesh = handle
			mi.material_override = steel
			mi.position = Vector3(-1.62 + 0.46 * i + 0.07 * sin(float(i) * 4.1 + z) + (0.21 if z < -4.8 else 0.0), high, z)
			mi.rotation.y = 0.75 * sin(float(i) * 2.7 + z) + (PI if (i * 7 + int(z < -4.8)) % 5 < 2 else 0.0)
			bay.add_child(mi)
			_hooks.append(mi)
	_made(rails, black, bay)
	for at: Vector3 in [Vector3(-0.2, 3.05, -4.1), Vector3(1.9, 3.05, -4.1)]:
		var l := OmniLight3D.new()
		l.position = at
		l.omni_range = 4.4
		l.light_energy = 0.45
		l.light_color = Color("d5dae2")
		l.light_specular = 0.3
		bay.add_child(l)
	var wash := OmniLight3D.new()
	wash.position = Vector3(0.9, floor_up + 1.0, -4.3)
	wash.omni_range = 5.5
	wash.light_energy = 0.9
	wash.light_color = Color("e2ddd4")
	wash.light_specular = 0.1
	wash.light_cull_mask = BAY_LAYER
	bay.add_child(wash)
	return bay


## The handles swing a little, and more as the men come aboard.
func _swing(t: float) -> void:
	var stir := 0.02 + 0.05 * TrooperRig.ease(t, 56.0, 57.0) * (1.0 - 0.6 * TrooperRig.ease(t, 58.0, 59.0))
	for i in _hooks.size():
		_hooks[i].rotation.z = 1.6 * stir * sin(t * (3.1 + 0.13 * float(i % 5)) + float(i) * 1.9)
		_hooks[i].rotation.x = stir * sin(t * (2.7 + 0.11 * float(i % 4)) + float(i) * 0.8)


## Our gunship behind the people. In the cut where they go aboard her bay fills
## the picture: she stands there larger, sunk into the deck, with her sill where
## it always is.
const LARGE := 1.55
const LARGE_X := 0.80           ## the middle of her door then
const SUNK := 0.25              ## how much lower her bay's floor is then: a step, no climb


static func _behind(cut: int) -> Transform3D:
	var at := CineBrief.SHIP_AT + Vector3(0.0, CineBrief.SHIP_UP, 0.0)
	var turn := Basis(Vector3.UP, -PI * 0.5)
	if cut == 3:
		var q := Basis(Vector3.UP, deg_to_rad(-28.0))
		return Transform3D(q * turn, q * (at - Vector3(0.9, 0.0, -2.56)) + Vector3(1.0, 0.0, -2.6))
	if cut != 10:
		return Transform3D(turn, at)
	at.x = LARGE_X + 0.705 * LARGE
	at.y += CineLaat.FLOOR * (1.0 - LARGE) - SUNK
	at.z = CineBrief.SILL_Z - CineHangar.DOOR_X * LARGE
	return Transform3D(turn.scaled(Vector3.ONE * LARGE), at)


func frame(t: float, cut: int, _dt: float, s: CineShot) -> void:
	var last := cut == LAST
	var eye := s.cam.global_position
	near.visible = last and t < 65.7
	far.visible = last and t > 64.6 or cut == 0 and t > 0.9 and t < 3.3
	ours.visible = not (last and t > 65.2)
	_leaves.visible = last or cut in [1, 2, 3]
	if not last:
		_leaves.position = Vector3(0.0, 0.0, -0.4 if cut == 3 else -1.1)
		_leaves.scale = Vector3(1.085, 1.0, 1.0)
	_inside.visible = cut == 10
	(ours.get_meta("lamp") as OmniLight3D).visible = cut < 10
	_there(_seats, last and t < 65.0)
	_there(_crew, last and t < 64.6 or cut == 0)
	if cut == 10:
		_swing(t)
	# (as large as she is then, the streaks in her paint would be too coarse)
	if cut != _seen:
		_seen = cut
		for coat in _coats:
			coat.set_shader_parameter("much", 0.6 if cut == 10 or cut == 0 else 0.9 if last else 0.45)
			coat.set_shader_parameter("deck", 0.25 if cut == 10 else 1.0)
			coat.set_shader_parameter("glint", 0.2 if last else 0.0)
			coat.set_shader_parameter("shade", 0.75 if last else 1.0)
		# (dark, the housings of her lamps are black lumps behind the men who stand by her)
		for lamp: Node3D in _lamps[ours].lens:
			lamp.visible = last or cut == 0
		# (from the side nobody would see her engines burn)
		for burn: Node in far.find_children("engine*", "", false, false):
			(burn as Node3D).visible = not last
	if not last:
		s.shake = 0.0
		for l: SpotLight3D in _tops.values():
			l.visible = false
		_lit(ours, 0.0, eye)
		CineKit.throttle(ours, 0.0)
		ours.transform = _behind(cut)
		if cut == 10:
			# (the frame of her door is the pale thing the men go in by)
			_shine("frame", Vector3(1.6, 5.5, 7.0), Vector3(1.6, 0.9, -2.6), 1.8)
		if cut == 0 and far.visible:
			_put(far, PASSES, t, 4.0)
			CineKit.throttle(far, 0.4)
			_lit(far, 0.0, eye)
			# (she comes out of the haze into the light, and leaves it again)
			_shine("far", far.position + Vector3(-3.5, 15.0, 1.0), far.position, 8.0 * TrooperRig.ease(t, 1.1, 1.8) * (1.0 - 0.6 * TrooperRig.ease(t, 1.9, 2.4)))
		return
	_put(ours, OURS, t, 0.0)
	_put(near, NEAR, t, 1.7)
	_put(far, FAR, t, 3.1)
	var shut := TrooperRig.ease(t, float(DOORS[0]), float(DOORS[1]))
	# (open, a leaf stands outside the hull aft of the bay, which is wider there)
	_leaves.position = Vector3(0.0, 0.0, DOOR_OPEN * (1.0 - shut))
	_leaves.scale = Vector3(1.0 + 0.085 * (1.0 - shut), 1.0, 1.0)
	# The near one is lit from ahead and from her far side: her nose, her wing
	# and the edges of her canopies stand out of a dark flank, which has a dim
	# lamp of its own. She leaves that light as she lifts.
	var out_of_it := TrooperRig.ease(t, 63.7, 64.5)
	_shine("near", near.position + Vector3(8.0, 9.0, -4.0), near.position + Vector3(2.0, 1.5, 0.5), lerpf(6.0, 5.0, out_of_it))
	_shine("flank", eye + Vector3(0.0, 1.0, 3.0), near.position, FLANK * lerpf(1.0, 0.6, TrooperRig.ease(t, 64.1, 64.6)))
	if t < 63.7:
		_shine("edge", Vector3(20.0, 6.0, 12.0), Vector3(12.6, 2.0, 11.6), 13.0 * (1.0 - TrooperRig.ease(t, 62.6, 63.4)))
	else:
		# (and her nose comes into another one as she goes by)
		_shine("edge", near.position + Vector3(7.5, 6.5, 8.5), near.position + Vector3(4.6, -0.2, 1.0), 0.35 * TrooperRig.ease(t, 63.95, 64.5))
	_shine("pilots", near.position + Vector3(6.0, 9.0, 3.0), near.position + Vector3(3.0, 2.6, 0.4), lerpf(1.8, 1.1, out_of_it))
	# (off the deck, her flank has to stand out of the haze)
	var up := TrooperRig.ease(t, 63.2, 63.8)
	_shine("ours", ours.position + Vector3(4.0, 14.0, lerpf(3.0, 12.0, up)), ours.position + Vector3(1.5, 0.0, 0.0), lerpf(0.8, 2.5, up))
	# The far one stands under a light that she flies out of.
	_shine("far", far.position + Vector3(8.0, 11.0, 14.0), far.position, lerpf(1.0, 4.0, TrooperRig.ease(t, 65.4, 66.3)))
	_shine("beam", Vector3(11.2, 16.0, -34.0), Vector3(11.8, 2.5, -33.1), 14.0)
	_lit(ours, TrooperRig.ease(t, float(LAMPS[0]), float(LAMPS[0]) + 0.12), eye)
	_lit(near, TrooperRig.ease(t, float(LAMPS[1]), float(LAMPS[1]) + 0.12), eye)
	_lit(far, 1.0, eye)
	CineKit.throttle(ours, 0.08 * TrooperRig.ease(t, 62.2, 63.2))
	CineKit.throttle(near, 0.08 * TrooperRig.ease(t, 63.0, 63.9))
	_fly(t)
	s.shake = 0.06 * TrooperRig.ease(t, 63.6, 64.6) * (1.0 - TrooperRig.ease(t, 65.2, 66.0))
