class_name ShipSkin
extends RefCounted
## What a warship's hull needs in a space battle: points on the plating for
## hits, fires and burns (data/ship_points.json, baked by
## tools/bake_ship_points.gd), and plating with lit windows for the models that
## came in plain colours (tools/hull_panels.py).
##
## Everything here is in ship lengths from the middle of the hull, with the
## bow along +Z and the deck up +Y, like SpaceCombat.HP.

const PANELS := "res://assets/space/hull_panels.jpg"
const PANELS_N := "res://assets/space/hull_panels_n.jpg"
## Ship models whose hulls came in bare colours, and how each is dressed (a ship
## that HullPaint has dressed needs none of this):
##   tile      how often the sheet of small plates repeats over her length
##   shape     what her plates follow: "round" (rings round `hub`, her saucer's
##             middle along her length) or "long" (bow to stern)
##   hull, second, trim   her paint, where the model has only one grey: most of her,
##             her edges and undersides, and the colours she flies. Left out: the
##             model's own
##   windows, deck        how bright her windows are, and how high a deck is (in ship lengths)
const PLATED := {
	"frigate": {"tile": 5.0, "windows": 1.0, "deck": 0.021},
	"mixoo": {"tile": 5.0, "windows": 1.0, "deck": 0.021},
	"command": {"tile": 14.0, "shape": "round", "hub": 0.015, "hull": Color("a3a5a8"), "second": Color("4b525d"), "trim": Color("7c2a20"), "windows": 1.4, "deck": 0.0090},
	"lucrehulk": {"tile": 20.0, "shape": "round", "hub": 0.030, "hull": Color("9b968a"), "second": Color("4a4e55"), "trim": Color("2f4a72"), "windows": 1.6, "deck": 0.0070},
	"pirate_frigate": {"tile": 5.0, "windows": 0.9, "deck": 0.020},
	"corsair": {"tile": 5.0, "windows": 0.9, "deck": 0.020},
	"corvette": {"tile": 5.0, "windows": 0.9, "deck": 0.020},
	"dropship": {"tile": 2.6, "shape": "long", "hull": Color("b4b3ae"), "second": Color("4d535c"), "trim": Color("8a2c20"), "windows": 0.0, "deck": 0.05},
}

## Metal by its light, not by its lines: small plates that hardly differ in
## tone but do in shine, joints as thin as hairs, her paint laid on in big areas
## that follow her shape, soot that runs aft. (Squares of light and dark grey
## all over her were a wall.)
const HULL := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 base : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec3 second : source_color = vec3(0.3);
uniform vec3 trim : source_color = vec3(0.4, 0.1, 0.08);
uniform mat4 to_ship;                 // from the mesh's own space to ship lengths, +Z = bow
uniform sampler2D plates : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plates_n : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform float tile = 8.0;
uniform int shape = 0;                // 0 = the model's own colours, 1 = a disc, 2 = a ring round a ball, 3 = a boat
uniform float hub = 0.0;
uniform float windows = 0.0;
uniform float deck = 0.01;
varying vec3 sp;
varying vec3 sn;
varying flat mat3 to_view;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

void vertex() {
	sp = (to_ship * vec4(VERTEX, 1.0)).xyz;
	mat3 m = mat3(to_ship);
	sn = m * NORMAL;
	to_view = mat3(MODELVIEW_MATRIX) * inverse(m);
}

// How much of a stripe is here: `off` from its middle line, `half_` as wide, cut
// off slantwise where `past` the end goes over 0.
float stripe(float off, float half_, float past) {
	float e = fwidth(off) + 0.0002;
	return smoothstep(half_ + e, half_ - e, abs(off)) * smoothstep(e, -e, past + off);
}

// A groove that runs right along her.
float cut(float off) {
	float e = fwidth(off);
	return smoothstep(0.0011 + e, 0.0004, abs(off)) * clamp(0.0016 / (e + 0.0004), 0.25, 1.0);
}

void fragment() {
	vec3 n = normalize(sn);
	vec3 p = sp;
	// ---- which way her plates run
	vec3 c = vec3(p.x, p.y, p.z - hub);
	float r = length(c.xz * vec2(1.0, shape == 1 ? 1.07 : 1.0));   // (her disc is a little wider than long)
	float a = atan(c.x, -c.z);            // (its seam is at her bow)
	bool rings = (shape == 1 && r > 0.20 && r < 0.485 && p.y > 0.03 && p.y < 0.205) || (shape == 2 && p.z > -0.29);
	vec2 uv;
	vec3 along;                           // the way u goes over her, for the bumps
	vec3 across;
	float flat_ = abs(n.y);
	if (rings) {
		float hoop = max(floor(tile * 2.4), 1.0) / 6.28318;
		float ball = shape == 2 && r < 0.2 ? 1.0 : 0.0;
		uv = vec2(a * hoop * mix(1.0, 0.25, ball), (flat_ > 0.55 && ball < 0.5 ? r : p.y) * tile);
		along = normalize(vec3(-c.z, 0.0, c.x));
		across = flat_ > 0.55 ? normalize(vec3(c.x, 0.0, c.z)) : vec3(0.0, 1.0, 0.0);
	} else if (abs(n.x) > max(flat_, abs(n.z))) {
		uv = vec2(p.z, -p.y) * tile;
		along = vec3(0.0, 0.0, 1.0);
		across = vec3(0.0, -1.0, 0.0);
	} else if (flat_ > abs(n.z)) {
		uv = vec2(p.z, p.x) * tile + 0.37;
		along = vec3(0.0, 0.0, 1.0);
		across = vec3(1.0, 0.0, 0.0);
	} else {
		uv = vec2(p.x, -p.y) * tile + 0.71;
		along = vec3(1.0, 0.0, 0.0);
		across = vec3(0.0, -1.0, 0.0);
	}
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	if (rings) {                          // (no line where the way round begins again)
		float whole = max(floor(tile * 2.4), 1.0);
		ux.x -= round(ux.x / whole * 4.0) * whole * 0.25;
		uy.x -= round(uy.x / whole * 4.0) * whole * 0.25;
	}
	vec3 d = textureGrad(plates, uv, ux, uy).rgb;
	vec2 nn = textureGrad(plates_n, uv, ux, uy).xy * 2.0 - 1.0;
	// (and the big sections she is built of, across the small ones)
	vec3 big = textureGrad(plates, uv.yx * 0.27 + 0.4, ux.yx * 0.27, uy.yx * 0.27).rgb;
	float grime = textureGrad(plates, uv * vec2(0.13, 0.37), ux * vec2(0.13, 0.37), uy * vec2(0.13, 0.37)).b;
	NORMAL = normalize(to_view * normalize(n + (along * nn.x + across * nn.y) * (shape == 3 ? 0.14 : 0.30)));
	// ---- her paint
	vec3 col = base.rgb;
	float dark = 0.0;                     // her edges, in the second shade
	float flies = 0.0;                    // and her colours
	float line = 0.0;
	float side = abs(p.x);
	if (shape == 1) {
		if (rings) {
			float turn = a * 0.954930;    // (six parts of a circle)
			float in_part = (abs(fract(turn) - 0.5) - 0.32) * r / 0.954930;
			flies = (stripe(r - 0.392, 0.013, in_part) + stripe(r - 0.418, 0.0035, in_part)) * step(0.7, flat_);
			dark = step(0.43, r) * step(flat_, 0.7) + smoothstep(0.262, 0.260, r) * step(0.7, flat_);
			line = cut(r - 0.300) + cut(r - 0.345) + cut(r - 0.440);
		} else {
			dark = step(p.y, -0.075) * step(-0.30, p.z) + step(0.42, p.z);
			flies = stripe(abs(p.z + 0.30) - 0.055, 0.010, side - 0.40) * step(0.05, abs(p.y));
		}
	} else if (shape == 2) {
		if (r < 0.2) {
			dark = smoothstep(0.052, 0.054, abs(p.y));
			flies = stripe(abs(p.y) - 0.030, 0.006, -1.0);
			line = cut(p.y) + cut(abs(p.y) - 0.044);
		} else if (rings) {
			float turn = a * 1.273240;    // (eight)
			float in_part = (abs(fract(turn) - 0.5) - 0.36) * r / 1.273240;
			flies = stripe(r - 0.378, 0.012, in_part) + stripe(r - 0.355, 0.003, in_part);
			dark = smoothstep(0.421, 0.423, r) * step(abs(p.y), 0.045) + smoothstep(0.268, 0.266, r);
			line = cut(r - 0.300) + cut(r - 0.335) + cut(r - 0.400);
		} else {
			dark = step(p.z, -0.40);
			flies = stripe(p.z + 0.325, 0.009, side - 0.13);
		}
	} else if (shape == 3) {
		if (side < 0.135) {
			// (a broad band down her flank from the nose, that steps up over her hold)
			float up = p.y + 0.040 - 0.052 * smoothstep(-0.02, -0.08, p.z + p.y * 0.0);
			flies = stripe(up, 0.020, -(p.z + 0.36)) * step(p.z, 0.40) * step(0.35, abs(n.x)) + stripe(up + 0.034, 0.0045, -(p.z + 0.36)) * step(0.35, abs(n.x));
			dark = smoothstep(-0.118, -0.121, p.y) + step(0.445, p.z);
			line = cut(p.z - 0.155);
		} else {
			flies = stripe(side - 0.325, 0.017, -1.0) + stripe(side - 0.356, 0.004, -1.0);
			dark = step(0.44, side) + step(p.z, -0.325);
			line = cut(side - 0.24);
		}
	}
	dark = clamp(dark, 0.0, 1.0);
	flies = clamp(flies, 0.0, 1.0);
	if (shape > 0) {
		col = mix(col, second, dark);
		// (paint that has gone from the edges of its plates, and thin where it was hit by the dust)
		float worn = smoothstep(0.62, 0.95, clamp((d.g - 0.53) * 4.0, 0.0, 1.0) * 0.5 + (d.b - 0.5) * 1.2 + (grime - 0.5) * 0.7);
		col = mix(col, trim, flies * (1.0 - 0.75 * worn));
	}
	// ---- plates: a breath apart in tone, more so in the dark parts
	float tone = (d.r - 0.5) * mix(0.16, 0.50, dark) + (big.r - 0.5) * 0.42;
	col *= 1.0 + tone;
	float groove = clamp((0.5 - d.g) * 2.4, 0.0, 1.0) * (shape == 3 ? 0.4 : 1.0);
	float seam = smoothstep(0.24, 0.02, big.g);
	col *= 1.0 - max(groove * 0.20, seam * 0.36);
	col *= 1.0 + 0.16 * clamp((d.g - 0.53) * 4.0, 0.0, 1.0);
	col *= 1.0 - 0.62 * clamp(line, 0.0, 1.0);
	float soot = smoothstep(0.50, 0.92, grime);
	col *= mix(vec3(1.0), vec3(0.66, 0.64, 0.62), soot * 0.75);
	// (what looks down is dirtier, and in her own shadow)
	col *= mix(1.0, 0.74, smoothstep(0.2, -0.9, n.y));
	ALBEDO = col;
	float gloss = clamp(0.62 + (d.r - 0.5) * 1.0 + (big.r - 0.5) * 1.2 + (d.b - 0.5) * 0.5 - soot * 0.35 - flies * 0.25, 0.05, 1.0);
	ROUGHNESS = mix(0.68, 0.30, gloss);
	METALLIC = 0.42 * (1.0 - flies * 0.7);
	SPECULAR = 0.6;
	// What bare metal shows of the light out there: a broad soft band of it, that
	// slides over her as she turns. (There is nothing in this sky to mirror.)
	vec3 view = normalize(VIEW);
	vec3 mir = (INV_VIEW_MATRIX * vec4(reflect(-view, NORMAL), 0.0)).xyz;
	float band = exp(-pow((mir.y - 0.38 + 0.25 * mir.x) * 3.2, 2.0));
	float rim = pow(1.0 - clamp(dot(NORMAL, view), 0.0, 1.0), 3.0);
	EMISSION = col * mix(vec3(0.62, 0.74, 1.0), vec3(1.0, 0.95, 0.86), band) * (band * 0.30 + 0.05) * gloss * (0.55 + rim) * (1.0 - groove);
	// ---- her windows: short rows along the decks of her sides
	if (windows > 0.0 && flat_ < 0.62) {
		float way = rings ? a * r : (abs(n.x) > abs(n.z) ? p.z : p.x);
		vec2 q = vec2(way / (deck * 0.55), (p.y + 4.0) / deck);
		vec2 cell = floor(q);
		vec2 f = fract(q);
		vec2 grp = vec2(floor(cell.x / 9.0), cell.y);
		float on = step(0.70, hash(grp)) * step(0.25, hash(cell + 3.7));
		vec2 px = min(fwidth(q), vec2(1.0));
		float far = clamp(max(px.x, px.y) * 1.3, 0.0, 1.0);
		vec2 e = max(px, vec2(0.02));
		float box = smoothstep(0.28 - e.x, 0.28 + e.x, f.x) * smoothstep(0.72 + e.x, 0.72 - e.x, f.x) * smoothstep(0.40 - e.y, 0.40 + e.y, f.y) * smoothstep(0.58 + e.y, 0.58 - e.y, f.y);
		float lit = mix(box, 0.12, far) * on * (1.0 - flies);
		ALBEDO = mix(ALBEDO, vec3(0.02), min(lit * 1.5, 1.0));
		EMISSION = mix(EMISSION, mix(vec3(1.0, 0.76, 0.46), vec3(0.75, 0.88, 1.0), step(0.75, hash(grp + 9.0))) * windows, lit);
	}
}
"

static var _points := {}
static var _read := false
static var _mats := {}


## Every baked point of a ship: [position, normal].
static func points(kind: String) -> Array:
	if not _read:
		_read = true
		var f := FileAccess.open("res://data/ship_points.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f else null
		if d is Dictionary:
			for k in d:
				var list := []
				for p in d[k]:
					list.append([Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]).normalized()])
				_points[k] = list
	return _points.get(kind, [])


## A point on the plating that faces `toward` (a direction in the ship's own
## space), picked at random; ZERO direction = anywhere. [position, normal].
static func pick(kind: String, toward := Vector3.ZERO, min_up := -2.0) -> Array:
	var list := points(kind)
	if list.is_empty():
		var d := toward.normalized() if toward != Vector3.ZERO else Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
		return [d * Vector3(0.14, 0.08, 0.45), d]
	var best: Array = list[randi() % list.size()]
	if toward == Vector3.ZERO and min_up < -1.0:
		return best
	var bs := -9.0
	for i in 10:
		var p: Array = list[randi() % list.size()]
		if (p[1] as Vector3).y < min_up:
			continue
		var s: float = (p[1] as Vector3).dot(toward) + randf() * 0.5
		if s > bs:
			bs = s
			best = p
		if s > 0.75:
			break
	return best


## Gives a plain-coloured ship model plating, seams and lit windows. Models
## with textures of their own keep them; bare metal that would turn black in
## this renderer is toned down.
static func dress(model: Node, kind: String, length: float) -> void:
	var plate: Dictionary = PLATED.get(kind, {})
	# (a whole ship of CineKit's: her hull is in there with the bow ahead of it)
	var top := model.get_child(0) if model.has_meta("kind") and model.get_child_count() > 0 else model
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			if (mi as MeshInstance3D).get_surface_override_material(i) is ShaderMaterial:
				continue      # (HullPaint has been here)
			var own := (mi as MeshInstance3D).material_override
			var m := (own if own != null else mesh.surface_get_material(i)) as BaseMaterial3D
			if m == null:
				continue
			(mi as MeshInstance3D).material_override = null
			if own != null:
				(mi as MeshInstance3D).set_surface_override_material(i, m)
			var tag := (m.resource_name + " " + mi.name).to_lower()
			if m.emission_enabled and m.emission_texture == null and (tag.contains("engine") or tag.contains("thrust")):
				# A lit plate where the engine should be: the nozzle's own fire
				# (ShipRig) does that better, over a dark bell.
				(mi as MeshInstance3D).set_surface_override_material(i, _bell(m))
				continue
			var plain: bool = m.albedo_texture == null and not m.emission_enabled and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			if plate.is_empty() or not plain:
				if m.metallic > 0.35 and m.metallic_texture == null:
					(mi as MeshInstance3D).set_surface_override_material(i, _toned(m))
				continue
			(mi as MeshInstance3D).set_surface_override_material(i, _plated(m, kind, plate, _to_ship(mi, top, length)))


## Dark bells instead of the lit plates of the material called `plate`.
static func put_out(model: Node, plate: String) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m != null and m.resource_name == plate:
				mi.set_surface_override_material(i, _bell(m))


## From a mesh's own space to ship lengths, her bow ahead (+Z).
static func _to_ship(mi: Node, top: Node, length: float) -> Transform3D:
	var x := Transform3D.IDENTITY
	var n: Node = mi
	while n != null and n != top:
		if n is Node3D:
			x = (n as Node3D).transform * x
		n = n.get_parent()
	return Transform3D(Basis.from_scale(Vector3.ONE / length), Vector3.ZERO) * x


static func _bell(m: BaseMaterial3D) -> BaseMaterial3D:
	var key := "e%d" % m.get_instance_id()
	if not _mats.has(key):
		var c := StandardMaterial3D.new()
		c.albedo_color = Color(0.05, 0.06, 0.08)
		c.roughness = 0.6
		c.emission_enabled = true
		c.emission = Color(0.03, 0.07, 0.16)
		_mats[key] = c
	return _mats[key]


static func _toned(m: BaseMaterial3D) -> BaseMaterial3D:
	var key := "t%d" % m.get_instance_id()
	if not _mats.has(key):
		var c: BaseMaterial3D = m.duplicate()
		c.metallic = 0.25
		c.roughness = maxf(c.roughness, 0.5)
		_mats[key] = c
	return _mats[key]


static func _plated(m: BaseMaterial3D, kind: String, plate: Dictionary, at: Transform3D) -> Material:
	var key := "p%d %s %s" % [m.get_instance_id(), kind, at]
	if not _mats.has(key):
		var own := m.albedo_color
		var c := CineKit.shader_mat(HULL, {"to_ship": Projection(at), "plates": load(HullPaint.PLATES), "plates_n": load(HullPaint.PLATES_N), "tile": plate.tile, "windows": plate.windows, "deck": plate.deck})
		# White hulls glare under this sun: a touch of grey keeps the seams.
		c.set_shader_parameter("base", Color(own.r * 0.90, own.g * 0.90, own.b * 0.92))
		# (only the plain grey of her: her dark and bright parts are as they were made)
		if plate.has("hull") and own.s < 0.2 and own.get_luminance() > 0.42 and own.get_luminance() < 0.75:
			c.set_shader_parameter("base", plate.hull)
			c.set_shader_parameter("second", plate.second)
			c.set_shader_parameter("trim", plate.trim)
			c.set_shader_parameter("hub", plate.get("hub", 0.0))
			c.set_shader_parameter("shape", 3 if plate.shape == "long" else (2 if kind == "lucrehulk" else 1))
		_mats[key] = c
	return _mats[key]
