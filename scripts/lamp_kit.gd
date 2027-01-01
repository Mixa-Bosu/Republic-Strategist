class_name LampKit
extends RefCounted
## The ship's lamps: a housing screwed to a wall, a roof or the deck, frosted
## glass in it with the tube showing through, and the light it throws on the
## plate round it. Each is one mesh, for a node of its own (put) or for a heap
## (RangeKit): the housing's paint, the glass and the light are shared by all.
##
## Local axes: +z out of the wall, y up it. Sizes in metres.

const STEEL := Color("4a5564")
const DARK := Color("242b34")

## The glass. UV = where on it from its middle, UV2 = half its size, both in
## metres; COLOR = the light's colour, its strength in alpha (an eighth).
## `flat_glass`: a wide pane with tubes side by side behind it.
const GLASS := "
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform vec4 room : source_color = vec4(1.0);
uniform bool flat_glass = false;
uniform vec2 run = vec2(0.0);
uniform sampler2D grime : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
varying float strong;
WAVE
ALARM
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	strong = COLOR.a * 8.0 * wave(at.z);
	red = alarm_at(at);
}
void fragment() {
	vec2 p = UV;
	vec2 h = UV2;
	bool lies = h.x > h.y;
	float along = lies ? p.x : p.y;
	float across = lies ? p.y : p.x;
	float lng = max(h.x, h.y);
	float m = min(h.x, h.y);
	vec3 col = alarmed(pow(COLOR.rgb, vec3(2.2)) * tint.rgb);
	vec3 hot = mix(vec3(1.0), ALARM_HOT, red);
	float dirt = texture(grime, p * 1.3 + h * 7.0).r;
	float fine = 1.0 - smoothstep(0.0012, 0.0034, max(fwidth(p.x), fwidth(p.y)));
	vec3 light;
	if (flat_glass) {
		float n = max(2.0, floor(m * 2.0 / 0.20 + 0.46));
		float cell = (across + m) / (m * 2.0) * n;
		float off = (fract(cell) - 0.5) * 2.0;
		float ends = smoothstep(0.0, 0.16, lng - abs(along));
		float tube = exp(-off * off * 2.2) * mix(0.35, 1.0, ends);
		vec2 q = fract(p / 0.016) - 0.5;
		float cut = abs(q.x) > abs(q.y) ? sign(q.x) : 0.35 * sign(q.y);
		vec2 rim = h - abs(p);
		float shade = smoothstep(-0.01, 0.045, min(rim.x, rim.y));
		light = col * mix(0.42, 1.0, tube) + hot * tube * tube * 0.12;
		light *= mix(0.5, 1.0, shade) * (1.0 + cut * 0.10 * fine);
		light *= mix(1.0, 0.55 + 0.6 * dirt, 0.12);
	} else {
		vec2 seg = h - m;
		float d = length(p - clamp(p, -seg, seg)) / m;
		float ends = smoothstep(0.0, max(m * 3.0, 0.05), lng - abs(along));
		float core = exp(-d * d * 7.0) * mix(0.25, 1.0, ends);
		float body = exp(-d * d * 1.5) * mix(0.62, 1.0, ends);
		float rib = sin(along * 6.2831 / 0.012) * fine;
		light = mix(col * mix(col, hot, 0.6), col, body) * body;
		light += mix(col, hot, 0.72) * core * 0.62;
		light *= 1.0 + rib * 0.07 * (1.0 - core);
		light *= mix(1.0, 0.5 + 0.7 * dirt, smoothstep(0.35, 1.0, d) * 0.6);
	}
	ALBEDO = light * strong * power * room.rgb * alarm_burns();
}
"

## Lamps that light one after the other along z (`runner`): `run` = waves a
## metre and a second, 0 where they just burn.
const WAVE := "
float wave(float z) {
	if (run.x == 0.0) return 1.0;
	float r = fract(z * run.x + TIME * run.y);
	return 0.30 + 1.1 * exp(-r * 9.0) + 0.5 * smoothstep(0.93, 1.0, r);
}
"

## The ship's alarm (ShipAlert): the lamps go out, those in the war room first and
## the rest by how far they are from it, and come on again red. `alarm` = how far
## that has come, `alarm_low` = how much of their strength they have left then,
## `alarm_spares` = the corner of a room that has no part in it.
const ALARM := "
uniform float alarm = 0.0;
uniform float alarm_low = 1.0;
uniform vec4 alarm_col : source_color = vec4(1.0, 0.16, 0.10, 1.0);
uniform vec3 alarm_spares = vec3(-1e6);
const vec3 ALARM_HOT = vec3(1.0, 0.21, 0.12);
varying float red;
float alarm_at(vec3 p) {
	if (p.x < alarm_spares.x && p.y < alarm_spares.y && p.z > alarm_spares.z) return 0.0;
	float late = (1.0 - exp(-length(p.xz) / 14.0)) * 0.62;
	return smoothstep(0.0, 1.0, (alarm - late) / 0.38);
}
vec3 alarmed(vec3 col) { return mix(col, alarm_col.rgb * max(col.r, max(col.g, col.b)), red); }
float alarm_burns() { return mix(1.0, alarm_low, red) * (1.0 - 3.4 * red * (1.0 - red)); }
"

## What it does to the plate round it: strongest at the glass, gone at the edge
## of the quad. UV and UV2 as above, but in lengths of its reach; UV2.y = -1: a
## round lamp, x its radius.
const WASH := "
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform vec4 room : source_color = vec4(1.0);
uniform vec2 run = vec2(0.0);
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
varying float strong;
WAVE
ALARM
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	strong = COLOR.a * wave(at.z);
	red = alarm_at(at);
}
void fragment() {
	float d = UV2.y < 0.0 ? max(0.0, length(UV) - UV2.x) : length(max(abs(UV) - UV2, vec2(0.0)));
	float k = max(0.0, 1.0 - d);
	k = k * k * (0.35 + 0.65 * k);
	float g = texture(grain, UV * 0.3).r;
	ALBEDO = alarmed(pow(COLOR.rgb, vec3(2.2)) * tint.rgb) * power * strong * k * mix(0.55, 1.25, g) * room.rgb * alarm_burns();
}
"

## A key's cap: coloured plastic with a lamp under it, its sign the brightest.
## UV and UV2 as above; COLOR = its colour, which sign in alpha (of 40; 60 is none,
## and 100 on top: it blinks).
const KEY := "
shader_type spatial;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;
uniform vec4 room : source_color = vec4(1.0);
uniform sampler2D letters : filter_linear_mipmap_anisotropic;
uniform sampler2D grime : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
varying float which;
void vertex() { which = COLOR.a * 255.0; }
void fragment() {
	vec2 h = UV2;
	vec2 q = UV / h;
	vec3 col = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;
	float m = min(h.x, h.y);
	float side = 1.0 - smoothstep(0.0, m * 0.35, min(h.x - abs(UV.x), h.y - abs(UV.y)));
	float sign_ = 0.0;
	float n = floor(which + 0.5);
	float beat = 1.0;
	if (n >= 100.0) {
		n -= 100.0;
		float s = fract(sin(n * 12.9898) * 43758.5);
		beat = 0.30 + 0.70 * smoothstep(-0.25, 0.25, sin(TIME * (0.7 + s * 2.2) + s * 40.0));
	}
	vec2 g = UV / (m * 1.15) * 0.5 + 0.5;
	if (n < 40.0 && g.x > 0.0 && g.x < 1.0 && g.y > 0.0 && g.y < 1.0) {
		vec2 cell = vec2(mod(n, 8.0), floor(n / 8.0));
		sign_ = texture(letters, (cell + vec2(g.x, 1.0 - g.y)) / vec2(8.0, 5.0)).r;
	}
	float dirt = texture(grime, UV * 5.0 + h * 9.0).r;
	float glow = 0.30 + 0.42 * exp(-dot(q, q) * 1.6);
	ALBEDO = col * 0.32 * mix(0.65, 1.0, dirt);
	ROUGHNESS = mix(0.32, 0.6, dirt);
	SPECULAR = 0.5;
	EMISSION = (col * glow * mix(1.0, 0.45, side) * mix(0.8, 1.0, dirt) + mix(col, vec3(1.0), 0.6) * sign_ * 1.15) * power * beat * room.rgb;
}
"

static var _mats := {}
static var _made := {}
static var _known := {}        # shader -> [gives light, may be melted]
static var _shared := {}


static func key_paint() -> ShaderMaterial:
	return _mat("key", KEY, {"letters": load(ShipKit.SKIN + "letters.png"), "grime": load(ShipKit.SKIN + "satin_rough.jpg")})


static func glass(wide := false) -> ShaderMaterial:
	return _mat("pane" if wide else "glass", GLASS.replace("WAVE", WAVE).replace("ALARM\n", ALARM), {"flat_glass": wide, "grime": load(ShipKit.SKIN + "satin_rough.jpg")})


static func wash() -> ShaderMaterial:
	return _mat("wash", WASH.replace("WAVE", WAVE).replace("ALARM\n", ALARM), {"grain": load(ShipKit.SKIN + "paint_albedo.jpg")})


static func _mat(key: String, code: String, params: Dictionary) -> ShaderMaterial:
	if not _mats.has(key):
		_mats[key] = know(CineKit.shader_mat(code, params))
	return _mats[key]


## Every lamp aboard, and the ones in `more` with paints of their own (own), on
## its way to the alarm's red: how far (0 = as they always burn), and how strong.
static func alarm(k: float, low := 1.0, more := []) -> void:
	for m: ShaderMaterial in ["glass", "pane", "wash"].filter(func(n): return _mats.has(n)).map(func(n): return _mats[n]) + more:
		m.set_shader_parameter("alarm", k)
		m.set_shader_parameter("alarm_low", low)
		m.set_shader_parameter("alarm_spares", SPARES)


## The memorial hall, low x and high z under the hub: its light stays as it is.
const SPARES := Vector3(MemorialRoom.DOOR_X + MemorialRoom.HALF + 0.6, ShipDecks.HANGAR_Y / 2.0, ShipDecks.HG_BACK + 0.2)


## Where a lamp at `at` is in that, 0 to 1, for a light that isn't one of this kit's.
static func alarm_at(at: Vector3, k: float) -> float:
	if at.x < SPARES.x and at.y < SPARES.y and at.z > SPARES.z:
		return 0.0
	var late := (1.0 - exp(-Vector2(at.x, at.z).length() / 14.0)) * 0.62
	return smoothstep(0.0, 1.0, (k - late) / 0.38)


## Enters a paint here: what is lit with it goes up and down with the light in its
## room ("room", burns), its mesh may be laid together with others (melts), and all
## that is painted with it has the same one (shared).
static func know(m: ShaderMaterial, gives_light := true, may_melt := true, for_all := true) -> ShaderMaterial:
	_known[m.shader] = [gives_light, may_melt]
	if for_all:
		_shared[m] = true
	return m


static func burns(m: Material) -> bool:
	return m is ShaderMaterial and _known.has((m as ShaderMaterial).shader) and _known[(m as ShaderMaterial).shader][0]


static func melts(m: Material) -> bool:
	return m is ShaderMaterial and _known.has((m as ShaderMaterial).shader) and _known[(m as ShaderMaterial).shader][1]


static func shared(m: Material) -> bool:
	return _shared.has(m)


# ================================================================ the lamps

## A lamp as a node.
static func put(parent: Node3D, x: Transform3D, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Lamp"
	m.mesh = mesh
	m.transform = x
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Any lamp. `plate`: its housing's size; `lenses`: [middle, size] each. `o`: high (how far the housing stands out), round (its corners),
## screws, bars (clamps over the glass, a metre between two), wide (a pane, not
## a tube), paint, throw (how far its light reaches on the plate), edge (as far
## as there is a plate: x to either side, y up and down, from the middle),
## strong (the thrown light), disc (it goes round), on (one length of many).
static func lamp(plate: Vector2, lenses: Array, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var key := str([plate, lenses, col.to_html(), energy, o])
	if _made.has(key):
		return _made[key]
	var high: float = o.get("high", 0.028)
	var wide: bool = o.get("wide", false)
	var paint: Color = o.get("paint", STEEL)
	var h := plate / 2.0
	var r := minf(float(o.get("round", 0.022)), minf(h.x, h.y))
	var steel := SurfaceTool.new()
	var lit := SurfaceTool.new()
	for st: SurfaceTool in [steel, lit]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := minf(0.007, high * 0.4)
	var base := high * 0.5
	# the housing: a plate with its edge cut, a collar round each glass
	_loft(steel, Vector2.ZERO, h, r, [[0.0, -0.004], [0.0, base - lip * 0.6], [lip * 0.6, base], [minf(h.x, h.y), base]], 5 if r > 0.012 else 3)
	var all := Rect2()
	for i in lenses.size():
		var c: Vector2 = lenses[i][0]
		var s: Vector2 = (lenses[i][1] as Vector2) / 2.0
		var m := minf(s.x, s.y)
		var lr := minf(float(o.get("lens_round", 9.0)), m)
		var collar: float = o.get("collar", 0.012)
		var seg := 5 if m > 0.03 else 3          # (a thin one shows no corners)
		_loft(steel, c, s + Vector2.ONE * collar, lr + collar, [[0.0, base - 0.002], [0.0, high - lip], [lip, high], [collar - 0.002, high], [collar, high - 0.002]], seg)
		# the glass, set in below the collar's edge
		var dome := minf(m * 0.55, high * 0.42) if not wide else 0.0
		var z := high - 0.009 if not wide else high - 0.012
		z = maxf(z - dome * 0.4, base * 0.6)
		_lens(lit, c, s, lr, z, dome, high - 0.002, col, energy, seg)
		var box := Rect2(c - s, s * 2.0)
		all = box if i == 0 else all.merge(box)
	steel.index()          # (what is laid on from here comes with corners of its own)
	if o.get("bars", 0.0) > 0.0 and lenses.size() == 1:
		var s: Vector2 = lenses[0][1]
		var up := s.y >= s.x
		var long := maxf(s.x, s.y)
		var n := maxi(1, roundi(long / float(o.bars)))
		for k in n - 1:
			var t := -long / 2.0 + long * (k + 1) / n
			var at := Vector3(0, t, high + 0.004) if up else Vector3(t, 0, high + 0.004)
			var size := Vector3(minf(s.x + 0.05, plate.x), 0.022, 0.014) if up else Vector3(0.022, minf(s.y + 0.05, plate.y), 0.014)
			steel.append_from(ShipKit.box(size), 0, Transform3D(Basis.IDENTITY, at + Vector3((lenses[0][0] as Vector2).x, (lenses[0][0] as Vector2).y, 0)))
	if o.get("screws", true):
		var e: float = o.get("screw_in", 0.017)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				_screw(steel, Vector3(sx * (h.x - e), sy * (h.y - e), base))
	var mesh := ArrayMesh.new()
	steel.commit(mesh)
	mesh.surface_set_material(0, ShipKit.metal(paint, 0.35, 0.5, "satin"))
	if lenses.is_empty():
		_made[key] = mesh
		return mesh
	lit.index()
	lit.commit(mesh)
	mesh.surface_set_material(1, glass(wide))
	var reach: float = o.get("throw", 0.35)
	if reach > 0.0:
		var edge: Vector2 = o.get("edge", Vector2(99, 99))
		if o.get("on", false):          # (one length of many: no gap in the light where they meet)
			all = Rect2(-h.x - 0.004, all.position.y, plate.x + 0.008, all.size.y)
			edge.x = h.x + 0.004
		var hb := all.size / 2.0
		var mid := all.get_center()
		var lo := Vector2(maxf(-edge.x, mid.x - hb.x - reach), maxf(-edge.y, mid.y - hb.y - reach))
		var hi := Vector2(minf(edge.x, mid.x + hb.x + reach), minf(edge.y, mid.y + hb.y + reach))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.BACK)
		st.set_color(Color(col.r, col.g, col.b, clampf(float(o.get("strong", 0.16)) * energy, 0.0, 1.0)))
		st.set_uv2(Vector2(hb.x, -reach if o.get("disc", false) else hb.y) / reach)
		for p in [lo, Vector2(lo.x, hi.y), hi, lo, hi, Vector2(hi.x, lo.y)]:
			st.set_uv((p - mid) / reach)
			st.add_vertex(Vector3(p.x, p.y, 0.005))
		st.index()
		st.commit(mesh)
		mesh.surface_set_material(2, wash())
	_made[key] = mesh
	return mesh


## A tube in a long housing, clamped down every so often.
static func tube(size: Vector2, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var d := {"bars": 0.62, "high": 0.034, "throw": 0.4, "lens_round": 0.012}
	d.merge(o, true)
	var up := size.y >= size.x
	return lamp(size + (Vector2(0.075, 0.13) if up else Vector2(0.13, 0.075)), [[Vector2.ZERO, size]], col, energy, d)


## A slot with round ends in a plate.
static func slot(size: Vector2, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var d := {"high": 0.030, "throw": 0.4, "round": 0.05}
	d.merge(o, true)
	return lamp(size + Vector2(0.11, 0.13), [[Vector2.ZERO, size]], col, energy, d)


## Short bars one over the other.
static func stack(n: int, bar: Vector2, step: float, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var d := {"high": 0.030, "throw": 0.4, "round": 0.03, "paint": DARK}
	d.merge(o, true)
	var list := []
	for i in n:
		list.append([Vector2(0, (i - (n - 1) / 2.0) * step), bar])
	return lamp(Vector2(bar.x + 0.10, n * step + 0.07), list, col, energy, d)


## The ship's own lamp for a post or a wall, `long` metres high: every upright
## lamp aboard is this one. `bar`: a bar's length, less for a narrow post.
static func upright(long: float, col: Color, energy := 1.5, o := {}) -> ArrayMesh:
	var d := o.duplicate()
	var bar: float = d.get("bar", 0.34)
	d.erase("bar")
	var step := 0.165 * clampf(bar / 0.34, 0.42, 1.0)
	return stack(maxi(2, floori((long - 0.07) / step)), Vector2(bar, step * 0.42), step, col, energy, d)


## A lamp the size of a box: `size` and `at` are the glass, in the frame `x`. It
## looks along `out`; without one, along the box's smallest side, away from the
## frame's middle (up and down) or towards -z. Long and thin: lengths of a tube.
## Wide: a pane. Small: a stud. `col`: a colour, or the two paints of `own`.
static func strip(h: RangeKit.Heap, x: Transform3D, size: Vector3, at: Vector3, col: Variant, energy := 1.2, o := {}) -> void:
	var d := o.duplicate()
	var out: Vector3 = d.get("out", Vector3.ZERO)
	d.erase("out")
	if out == Vector3.ZERO:
		out = _way(size, at)
	var ax := out.abs().max_axis_index()
	var a1 := (ax + 1) % 3
	var a2 := (ax + 2) % 3
	if size[a1] < size[a2]:
		a1 = (ax + 2) % 3
		a2 = (ax + 1) % 3
	var long := size[a1]
	var wide := size[a2]
	var along := Vector3.ZERO
	along[a1] = 1.0
	var turn := Basis(along, out.cross(along), out)
	var paint := Color.WHITE if col is Array else col as Color
	var front := at + out * size[ax] / 2.0
	if long < 0.075:
		var r := (long + wide) / 4.0
		var m := stud(r, paint, energy, d)
		_lay(h, x * Transform3D(turn, front - out * r * 0.6), m, col)
		return
	if wide > 0.15:
		d.merge({"high": 0.05, "throw": 0.45})
		_lay(h, x * Transform3D(turn, front - out * (float(d.high) - 0.012)), pane(Vector2(long, wide), paint, energy, d), col)
		return
	var n := maxi(1, roundi(long / float(d.get("each", 1.5))))
	d.erase("each")
	var one := long / n
	var rim := clampf(wide * 0.28, 0.0035, 0.010)
	var tip := minf(0.045, one * 0.12)
	var d2 := {"on": n > 1, "bars": 0.0, "throw": clampf(wide * 6.0, 0.05, 0.30), "high": clampf(wide * 0.85, 0.010, 0.034), "collar": rim, "screws": wide > 0.05, "screw_in": 0.010, "round": 0.006, "strong": 0.14}
	d2.merge(d, true)
	var m := lamp(Vector2(one - (0.010 if n > 1 else -0.02), wide + rim * 4.0), [[Vector2.ZERO, Vector2(one - tip * 2.0, wide)]], paint, energy, d2)
	for i in n:
		_lay(h, x * Transform3D(turn, front - out * (float(d2.high) - 0.006) + along * one * (i - (n - 1) / 2.0)), m, col)


static func _way(size: Vector3, at: Vector3) -> Vector3:
	var out := Vector3.ZERO
	var ax := size.min_axis_index()
	out[ax] = -1.0 if ax == 2 or at[ax] > (1.4 if ax == 1 else 0.0) else 1.0
	return out


## The same as a node of its own at `at`, for a room that isn't laid in a heap.
static func on(parent: Node3D, size: Vector3, at: Vector3, col: Variant, energy := 1.2, o := {}) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var d := o.duplicate()
	if not d.has("out"):
		d.out = _way(size, at)
	var h := RangeKit.Heap.new([])
	strip(h, Transform3D.IDENTITY, size, Vector3.ZERO, col, energy, d)
	h.done(n)
	return n


static func _lay(h: RangeKit.Heap, x: Transform3D, mesh: ArrayMesh, col: Variant) -> void:
	if col is Array:
		add_own(h, x, mesh, col)
	else:
		h.add(mesh, x, null, false)


## A ring of short lamps `r` out from the origin, lying in the plane of x and y,
## facing +z (or outward: `out`).
static func hoop(h: RangeKit.Heap, x: Transform3D, r: float, col: Variant, energy := 1.2, o := {}) -> void:
	var n := maxi(8, roundi(TAU * r / float(o.get("each", 0.62))))
	var one := 2.0 * r * tan(PI / n)
	var wide: float = o.get("wide", 0.024)
	var out: bool = o.get("out", false)
	var d := {"on": true, "bars": 0.0, "throw": 0.16, "high": 0.022, "collar": 0.006, "screws": false, "round": 0.006, "strong": 0.14}
	d.merge(o, true)
	for k in ["each", "wide", "out"]:
		d.erase(k)
	var m := lamp(Vector2(one - 0.006, wide + 0.024), [[Vector2.ZERO, Vector2(one - minf(0.06, one * 0.14), wide)]], Color.WHITE if col is Array else col as Color, energy, d)
	for i in n:
		var a := i * TAU / n
		var way := Vector3(cos(a), sin(a), 0)
		var along := Vector3(-sin(a), cos(a), 0)
		_lay(h, x * Transform3D(Basis(along, Vector3.BACK, way) if out else Basis(along, -way, Vector3.BACK), way * r), m, col)


## A small round lamp in a ring of steel, for a panel or a console.
static func stud(r: float, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var d := {"high": r * 0.9, "collar": r * 0.28, "screws": false, "round": 9.0, "throw": r * 2.2, "strong": 0.12, "disc": true}
	d.merge(o, true)
	return lamp(Vector2.ONE * r * 3.0, [[Vector2.ZERO, Vector2.ONE * r * 2.0]], col, energy, d)


## Glass and thrown light of its own, for a lamp that changes colour: set "tint"
## and "power" on both. Make the lamp in white and lay it down with add_own.
static func own(tint: Color, power := 1.0, wide := false) -> Array:
	var g := glass(wide).duplicate() as ShaderMaterial
	var w := wash().duplicate() as ShaderMaterial
	for m: ShaderMaterial in [g, w]:
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("power", power)
	return [g, w]


## The same for a row of lamps along z that light one after the other.
static func runner(tint: Color, waves: Vector2, power := 1.0) -> Array:
	var mats := own(tint, power)
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("run", waves)
	return mats


static func add_own(h: RangeKit.Heap, x: Transform3D, mesh: ArrayMesh, mats: Array) -> void:
	for i in mesh.get_surface_count():
		h.add(RangeKit.part(mesh, i), x, mesh.surface_get_material(0) if i == 0 else mats[i - 1], false)


## A thin tube along an edge from a to b, facing `out`, in lengths of a metre and
## a half with their holders between them.
static func edge(h: RangeKit.Heap, x: Transform3D, a: Vector3, b: Vector3, out: Vector3, col: Variant, energy := 1.2, o := {}) -> void:
	var d := (b - a).normalized()
	var long := a.distance_to(b)
	var n := maxi(1, roundi(long / float(o.get("each", 1.5))))
	var one := long / n
	var wide: float = o.get("wide", 0.022)
	var d2 := {"on": true, "bars": 0.0, "throw": 0.16, "high": 0.026, "collar": 0.006, "screws": false, "round": 0.008, "strong": 0.14}
	d2.merge(o, true)
	d2.erase("each")
	d2.erase("wide")
	var m := lamp(Vector2(one - 0.012, wide + 0.026), [[Vector2.ZERO, Vector2(one - 0.10, wide)]], Color.WHITE if col is Array else col as Color, energy, d2)
	var turn := Basis(d, out.cross(d), out)
	for i in n:
		_lay(h, x * Transform3D(turn, a + d * one * (i + 0.5)), m, col)


## Lamps let into the deck from a to b, one every so often.
static func path(h: RangeKit.Heap, x: Transform3D, a: Vector3, b: Vector3, col: Variant, energy := 1.2, o := {}) -> void:
	var d := (b - a).normalized()
	var long := a.distance_to(b)
	var step: float = o.get("step", 0.55)
	var bar: Vector2 = o.get("bar", Vector2(0.30, 0.030))
	var per := maxi(1, roundi(1.65 / step))
	var n := maxi(1, floori(long / (step * per)))
	var one := long / n
	var list := []
	for k in per:
		list.append([Vector2((k - (per - 1) / 2.0) * one / per, 0), bar])
	var m := lamp(Vector2(one - 0.008, bar.y + 0.062), list, Color.WHITE if col is Array else col as Color, energy, {"on": true, "high": 0.012, "collar": 0.007, "throw": o.get("throw", 0.28), "strong": o.get("strong", 0.15), "round": 0.006, "paint": Color("39424d"), "screw_in": 0.012})
	var turn := Basis(d, Vector3.UP.cross(d), Vector3.UP)
	for i in n:
		_lay(h, x * Transform3D(turn, a + d * one * (i + 0.5)), m, col)


## A mesh made elsewhere whose surface `s` is lamps: each separate piece of it gets
## this kit's glass, bars as tubes, half rings as tubes bent round.
static func relit(mesh: Mesh, s: int, col: Color, energy: float) -> ArrayMesh:
	var key := "relit%d/%d/%s/%.2f" % [mesh.get_instance_id(), s, col.to_html(), energy]
	if _made.has(key):
		return _made[key]
	var made := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		if i == s:
			_glaze(a, col, energy)
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		made.surface_set_material(i, glass() if i == s else mesh.surface_get_material(i))
	_made[key] = made
	return made


static func _glaze(a: Array, col: Color, energy: float) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	# Which corners hang together.
	var top := PackedInt32Array(range(v.size()))
	var root := func(i: int) -> int:
		while top[i] != i:
			i = top[i]
		return i
	var seen := {}
	for i in v.size():
		var k := Vector3i((v[i] * 2000.0).round())
		if seen.has(k):
			top[root.call(i)] = root.call(seen[k])
		seen[k] = i
	for t in range(0, ix.size(), 3):
		top[root.call(ix[t])] = root.call(ix[t + 1])
		top[root.call(ix[t + 1])] = root.call(ix[t + 2])
	var bits := {}
	for i in v.size():
		var r: int = root.call(i)
		if not bits.has(r):
			bits[r] = PackedInt32Array()
		bits[r].append(i)
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var paint := PackedColorArray()
	uv.resize(v.size())
	uv2.resize(v.size())
	paint.resize(v.size())
	paint.fill(Color(col.r, col.g, col.b, energy / 8.0))
	for r in bits:
		var box := AABB(v[r], Vector3.ZERO)
		for i in bits[r]:
			box = box.expand(v[i])
		var c := box.get_center()
		var o := box.size.min_axis_index()
		var u := (o + 1) % 3
		var w := (o + 2) % 3
		var h := Vector2(box.size[u], box.size[w]) / 2.0
		# (a bend is twice as tall as it is wide, and has nothing where its own middle is)
		var hub := Vector2.ZERO
		var near := INF
		if absf(h.y - h.x * 2.0) < h.x * 0.06 or absf(h.x - h.y * 2.0) < h.y * 0.06:
			var way := Vector2(h.x, 0) if h.y > h.x else Vector2(0, h.y)
			for sgn: float in [-1.0, 1.0]:
				var least := INF
				var most := 0.0
				for i in bits[r]:
					var d := (Vector2(v[i][u] - c[u], v[i][w] - c[w]) - way * sgn).length()
					least = minf(least, d)
					most = maxf(most, d)
				if absf(most - maxf(h.x, h.y)) < 0.02 * most and least > most * 0.5:
					hub = way * sgn
					near = least
		for i in bits[r]:
			var p := Vector2(v[i][u] - c[u], v[i][w] - c[w])
			if near < INF:
				var far := maxf(h.x, h.y)
				var mid := (near + far) / 2.0
				uv[i] = Vector2((-hub).angle_to(p - hub) * mid, (p - hub).length() - mid)
				uv2[i] = Vector2(mid * PI / 2.0, (far - near) / 2.0)
			else:
				uv[i] = p
				uv2[i] = h
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = paint


## A pane in the roof, tubes behind cut glass.
static func pane(size: Vector2, col: Color, energy := 1.3, o := {}) -> ArrayMesh:
	var d := {"wide": true, "high": 0.05, "lens_round": 0.02, "round": 0.03, "collar": 0.03, "throw": 0.5, "strong": 0.10}
	d.merge(o, true)
	return lamp(size + Vector2.ONE * 0.16, [[Vector2.ZERO, size]], col, energy, d)


## Keys on a tray, each in a well of its own: [middle, size, colour, its sign
## (a letter of the sheet, -1: none), whether it blinks].
static func keys(tray: Vector2, list: Array, o := {}) -> ArrayMesh:
	var key := str([tray, list, o])
	if _made.has(key):
		return _made[key]
	var base := lamp(tray, [], Color.WHITE, 1.0, {"high": 0.016, "round": 0.010, "paint": o.get("paint", DARK), "screw_in": 0.009})
	var steel := SurfaceTool.new()
	var caps := SurfaceTool.new()
	for st: SurfaceTool in [steel, caps]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in list:
		var c: Vector2 = k[0]
		var h: Vector2 = (k[1] as Vector2) / 2.0
		var m := minf(h.x, h.y)
		var seg := 4 if m > 0.028 else 2
		var well := minf(0.006, m * 0.35)
		_loft(steel, c, h + Vector2.ONE * well, m * 0.22 + well, [[0.0, 0.007], [well * 0.25, 0.014], [well * 0.75, 0.014], [well * 0.75, 0.004]], seg)
		caps.set_uv2(h)
		var col: Color = k[2]
		col.a = (float(k[3] if int(k[3]) >= 0 else 60) + (100.0 if k.size() > 4 and k[4] else 0.0)) / 255.0
		caps.set_color(col)
		var rows := [[0.0, 0.004], [m * 0.02, 0.017], [m * 0.14, 0.0205], [m, 0.0190]]
		for i in rows.size() - 1:
			var pa := _outline(h - Vector2.ONE * float(rows[i][0]), m * 0.22 - float(rows[i][0]), seg)
			var pb := _outline(h - Vector2.ONE * float(rows[i + 1][0]), m * 0.22 - float(rows[i + 1][0]), seg)
			var di := float(rows[i + 1][0]) - float(rows[i][0])
			var dz := float(rows[i + 1][1]) - float(rows[i][1])
			for e in pa.size():
				var e1 := (e + 1) % pa.size()
				var na := _out(e, pa.size())
				var nb := _out(e1, pa.size())
				var va := Vector3(na.x * dz, na.y * dz, di).normalized()
				var vb := Vector3(nb.x * dz, nb.y * dz, di).normalized()
				for v in [[pa[e], rows[i][1], va], [pb[e], rows[i + 1][1], va], [pb[e1], rows[i + 1][1], vb], [pa[e], rows[i][1], va], [pb[e1], rows[i + 1][1], vb], [pa[e1], rows[i][1], vb]]:
					var p: Vector2 = v[0]
					caps.set_normal(v[2])
					caps.set_uv(p)
					caps.add_vertex(Vector3(p.x + c.x, p.y + c.y, v[1]))
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, base.surface_get_arrays(0))
	mesh.surface_set_material(0, base.surface_get_material(0))
	steel.index()
	steel.commit(mesh)
	mesh.surface_set_material(1, ShipKit.metal(o.get("rim", STEEL), 0.45, 0.4, "satin"))
	caps.index()
	caps.commit(mesh)
	mesh.surface_set_material(2, key_paint())
	_made[key] = mesh
	return mesh


## Keys on a tray laid down with paint of its own for the caps (own_keys).
static func add_keys(h: RangeKit.Heap, x: Transform3D, mesh: ArrayMesh, caps: Material = null) -> void:
	for i in mesh.get_surface_count():
		h.add(RangeKit.part(mesh, i), x, caps if i == 2 and caps != null else mesh.surface_get_material(i), false)


static func own_keys(tint: Color, power := 1.0) -> ShaderMaterial:
	var m := key_paint().duplicate() as ShaderMaterial
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("power", power)
	return m


## On a desk whose +y is up and +z towards you: what is drawn upright lies there.
const FLAT := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)


## A plate with its edge cut and a screw in each corner.
static func plate(size: Vector2, o := {}) -> ArrayMesh:
	var d := {"high": 0.03, "throw": 0.0, "round": 0.03, "screw_in": 0.035}
	d.merge(o, true)
	d.high = float(d.high) * 2.0
	return lamp(size, [], Color.WHITE, 1.0, d)


# ================================================================ making them

## The outline of a box with round corners, h half its size.
static func _outline(h: Vector2, r: float, seg := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	r = clampf(r, 0.0, minf(h.x, h.y))
	var c := h - Vector2.ONE * r
	for q in 4:
		var s := Vector2(1 if q in [0, 3] else -1, 1 if q < 2 else -1)
		for k in seg:
			var a := (q + k / (seg - 1.0)) * PI / 2.0
			out.append(c * s + Vector2(cos(a), sin(a)) * r)
	return out


## A strip round such an outline for every step of `rows`: [how far in, height].
static func _loft(st: SurfaceTool, at: Vector2, h: Vector2, r: float, rows: Array, seg := 5) -> void:
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		var pa := _outline(h - Vector2.ONE * float(a[0]), r - float(a[0]), seg)
		var pb := _outline(h - Vector2.ONE * float(b[0]), r - float(b[0]), seg)
		var di := float(b[0]) - float(a[0])
		var dz := float(b[1]) - float(a[1])
		var flat := absf(di) > absf(dz) * 3.0 or absf(dz) > absf(di) * 3.0
		st.set_color(Color(0.8, 0.8, 0.8) if flat else Color.WHITE)
		var n := pa.size()
		for k in n:
			var k1 := (k + 1) % n
			var na := _out(k, n)
			var nb := _out(k1, n)
			var va := Vector3(na.x * dz, na.y * dz, di).normalized()
			var vb := Vector3(nb.x * dz, nb.y * dz, di).normalized()
			for e in [[pa[k], a[1], va], [pb[k], b[1], va], [pb[k1], b[1], vb], [pa[k], a[1], va], [pb[k1], b[1], vb], [pa[k1], a[1], vb]]:
				st.set_normal(e[2])
				st.add_vertex(Vector3((e[0] as Vector2).x + at.x, (e[0] as Vector2).y + at.y, e[1]))


static func _out(k: int, n: int) -> Vector2:
	var seg := n / 4
	var a := (k / seg + (k % seg) / (seg - 1.0)) * PI / 2.0
	return Vector2(cos(a), sin(a))


static func _lens(st: SurfaceTool, at: Vector2, h: Vector2, r: float, z: float, dome: float, top: float, col: Color, energy: float, seg := 5) -> void:
	var m := minf(h.x, h.y)
	# the collar's inside, which catches it
	var ring := _outline(h, r, seg)
	st.set_uv2(h)
	for k in ring.size():
		var k1 := (k + 1) % ring.size()
		for e in [[ring[k], top, 0.10], [ring[k], z, 0.34], [ring[k1], z, 0.34], [ring[k], top, 0.10], [ring[k1], z, 0.34], [ring[k1], top, 0.10]]:
			var p: Vector2 = e[0]
			st.set_color(Color(col.r, col.g, col.b, clampf(energy * float(e[2]) / 8.0, 0.0, 1.0)))
			st.set_normal(Vector3.BACK)
			st.set_uv(p * 0.8)
			st.add_vertex(Vector3(p.x + at.x, p.y + at.y, e[1]))
	st.set_color(Color(col.r, col.g, col.b, clampf(energy / 8.0, 0.0, 1.0)))
	st.set_uv2(h)
	var steps := 1 if dome <= 0.0 else 4 if seg > 3 else 2
	for i in steps:
		var a0 := i * PI / 2.0 / steps
		var a1 := (i + 1) * PI / 2.0 / steps
		var i0 := m * (1.0 - cos(a0)) if dome > 0.0 else 0.0
		var i1 := m * (1.0 - cos(a1)) if dome > 0.0 else m
		var pa := _outline(h - Vector2.ONE * i0, r - i0, seg)
		var pb := _outline(h - Vector2.ONE * i1, r - i1, seg)
		var n := pa.size()
		for k in n:
			var k1 := (k + 1) % n
			for e in [[pa[k], a0], [pb[k], a1], [pb[k1], a1], [pa[k], a0], [pb[k1], a1], [pa[k1], a0]]:
				var p: Vector2 = e[0]
				st.set_normal(Vector3.BACK)
				st.set_uv(p)
				st.add_vertex(Vector3(p.x + at.x, p.y + at.y, z + dome * sin(float(e[1]))))


static func _screw(st: SurfaceTool, at: Vector3) -> void:
	st.append_from(RangeKit.round_bar(0.0055, 0.006, 8), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0, 0.002)))
