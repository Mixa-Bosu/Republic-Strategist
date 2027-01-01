class_name VenatorSet
extends LiveSet
## A place aboard a Venator, out of the parts of tools/venator_kit.py: dark blue
## plate in tall narrow panels, upright slots of white light beside every door,
## eight-sided gates, beams across the roof and a deck the lamps shine back from.
##
## Everything stands on a grid of U metres. A wall is a word, a letter for every
## part of it, as you read it from left to right standing before it:
##   p plain   l two plates   v vents   c a round column   s the slots of light
##   D a doorway (three parts wide)   . nothing

const U := 0.992                 # a wall part's width, and a row of the roof
const HALF := 2.74               # from the middle of a corridor to its walls
const TALL := 3.37               # deck to beams
const DEEP := 0.355              # how far a doorway goes into its wall
const THICK := 0.682             # a gate's frame, front to back
const PARTS := "res://assets/models/venator_kit.glb"
const SHEETS := "res://assets/ship/venator/%s_%s.webp"
const CALLED := {"p": "Panel_Plain", "l": "Panel_Plates", "v": "Panel_Vents", "c": "Panel_Column", "s": "Panel_Slots", "D": "Door_Frame"}

const TINT := Vector3(1.22, 1.12, 1.00)      # the paint as it comes is a little too blue

const PLATE := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// orm: R the dark in the corners, G rough, B how much of it is a lamp
uniform sampler2D col_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_t : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuffed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec3 glow = vec3(0.85, 0.93, 1.0);
uniform float power = 1.0;
uniform float metal = 0.28;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}
void fragment() {
	vec3 o = texture(orm_t, UV).rgb;
	vec3 w = abs(normalize(wn));
	vec2 at = w.y > 0.7 ? wp.xz : (w.x > 0.7 ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec4 s = texture(scuffed, at / 1.9);
	float big = texture(scuffed, at / 5.3 + 0.31).b - 0.5;
	// (years aboard: soft stains, and the paint worn through along a scratch)
	float k = 1.0 + (s.b - 0.5) * 0.55 + big * 0.9;
	float gone = clamp(s.a * (0.5 + big * 4.0), 0.0, 1.0) * 0.6;
	float lamp = smoothstep(0.15, 0.6, o.b);
	vec3 paint = texture(col_t, UV).rgb * tint * k;
	paint = mix(paint, vec3(0.17, 0.18, 0.20), gone);
	ALBEDO = mix(paint, vec3(0.05), lamp);
	EMISSION = glow * power * lamp * (0.55 + 0.9 * o.b);
	ROUGHNESS = clamp(o.g * 1.05 + 0.06 + (0.5 - s.b) * 0.35, 0.22, 1.0);
	METALLIC = metal * (1.0 - lamp);
	SPECULAR = 0.5;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.5;
}
"

## The deck: plates with their seams, and what shines back from it. The corridor
## is a box as far as that goes: where the line from your eye would meet a wall
## or the roof after the deck has thrown it back, there's a lamp there or not
## (`row`: one dot for a step of the way, R left wall, G right wall, B roof).
const DECK := "
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D col_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_t : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scuffed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D row : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec3 tint = vec3(1.0);
uniform vec3 glow = vec3(0.85, 0.93, 1.0);
uniform float power = 1.0;
uniform float shine = 1.0;
uniform vec2 box = vec2(2.74, 3.3);     // half as wide, and as high
uniform float from = 0.0;               // the row's first dot, along z, and how long it is
uniform float span = 1.0;
uniform float strips = 1.35;            // how far from the middle the long strips are, 0 for none,
uniform float middle = 0.0;             // where that middle is,
uniform vec3 every = vec3(4.96, 4.3, 0.0);      // how often one comes along, how long it is, and where the first gap is
uniform vec3 mouth = vec3(0.0);         // a mouth onto the sky: at this z, half as wide, and as high
uniform vec3 sky = vec3(0.2, 0.35, 0.6);
varying vec3 lp;
varying vec3 eye;
void vertex() {
	lp = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}
void fragment() {
	vec2 uv = vec2(lp.x / (2.0 * 2.755) + 0.5, lp.z / 5.47);
	vec3 o = texture(orm_t, uv).rgb;
	vec4 s = texture(scuffed, lp.xz / 1.7);
	float big = texture(scuffed, lp.xz / 6.1 + 0.17).b - 0.5;
	// (the seams are drawn light in it: grooves are dark)
	float seam = smoothstep(0.05, 0.16, texture(col_t, uv).g);
	ALBEDO = tint * (1.0 - 0.45 * seam) * (1.0 + (s.b - 0.5) * 1.3 + big * 2.2);
	float rough = clamp(o.g * 0.9 + (0.5 - s.b) * 0.5 - big * 0.5, 0.16, 1.0);
	ROUGHNESS = max(rough, 0.3);
	METALLIC = 0.25;
	SPECULAR = 0.5;
	vec3 to = normalize(lp - eye);
	// (no plate is quite flat)
	vec3 r = normalize(vec3(to.x + (s.r - 0.5) * 0.05, max(-to.y, 0.004), to.z + (s.g - 0.5) * 0.05));
	r.x = abs(r.x) < 0.0005 ? 0.0005 : r.x;
	float side = (sign(r.x) * box.x - lp.x) / r.x;
	float up = box.y / r.y;
	float t = min(side, up);
	float z = lp.z + r.z * t;
	float blur = t * (0.10 + 0.55 * rough);
	float dots = float(textureSize(row, 0).x);
	vec3 on = textureLod(row, vec2((z - from) / span, 0.5), log2(max(blur * dots / span, 1.0))).rgb;
	float y = r.y * t;
	float soft = 0.10 + blur * 0.35;
	float wall = (r.x < 0.0 ? on.r : on.g) * smoothstep(0.1 - soft, 0.1 + soft, y) * (1.0 - smoothstep(box.y - 0.1 - soft, box.y - 0.1 + soft, y));
	float roof = on.b;
	float hit = mix(wall, roof, smoothstep(-0.25, 0.25, (side - up) / max(t, 0.1)));
	float graze = 0.16 + 2.1 * pow(1.0 - clamp(-to.y, 0.0, 1.0), 3.0);
	float back = hit * graze * (1.0 - rough * 0.72) * exp(-t / 26.0);
	// the two long strips hidden over the beams: nothing but their shine is seen
	float over = lp.x + r.x * up - middle;
	float along = abs(fract((lp.z + r.z * up - every.z) / every.x) - 0.5) * every.x;
	float w = 0.07 + 0.10 * rough + 0.012 * up + 0.028 * max(box.y - 4.0, 0.0);
	float strip = exp(-pow((abs(over) - strips) / w, 2.0)) * (1.0 - smoothstep(every.y * 0.5 - 0.2, every.y * 0.5 + 0.2, along));
	back += strips > 0.0 ? strip * (0.20 + 0.25 * graze) * (1.15 - rough) * step(up, side + 0.3) * exp(-up / (9.0 * box.y)) * 0.07 / w * 3.2 * max(box.y / 3.3, 1.0) : 0.0;
	EMISSION = glow * power * shine * back * o.r;
	if (mouth.y > 0.0) {
		float far = (mouth.x - lp.z) / r.z;
		vec2 in_ = vec2(abs(lp.x + r.x * far), r.y * far);
		float s2 = 0.15 + abs(far) * 0.06;
		float open = step(0.0, far) * (1.0 - smoothstep(mouth.y - s2, mouth.y + s2, in_.x)) * (1.0 - smoothstep(mouth.z - s2, mouth.z + s2, in_.y));
		EMISSION += sky * open * (0.07 + 1.3 * pow(1.0 - clamp(-to.y, 0.0, 1.0), 4.0)) * (1.0 - rough * 0.7) * o.r;
	}
}
"

static var _meshes := {}
static var _sheet := {}

var _paints: Array = []          # by group (one more than the panes have): {lamp, wall, gate, dark}
var _decks: Array = []           # [material, group]
var columns: Array = []          # where the round ones stand, for the floor plan: [on the wall's line, which way the wall looks]
var _lots := {}                  # what is laid together in the end: lot -> {material -> SurfaceTool}


func _init() -> void:
	super()
	for g in panes.size() + 1:
		_paints.append({"lamp": _plate("lamp"), "wall": _plate("wall"), "gate": _plate("gate", 1.0, 0.82), "dark": _plate("lamp", 0.0)})


static func _plate(called: String, power := 1.0, pale := 1.0) -> ShaderMaterial:
	return CineKit.shader_mat(PLATE, {"col_t": _paint(called, "col"), "orm_t": _paint(called, "orm"), "scuffed": load(SCUFFED), "power": power, "tint": TINT * pale})


static func _paint(called: String, what: String) -> Texture2D:
	var f := SHEETS % [called, what]
	if not _sheet.has(f):
		_sheet[f] = load(f)
	return _sheet[f]


## One part, as it comes.
static func part(called: String) -> ArrayMesh:
	if _meshes.is_empty():
		var root := (load(PARTS) as PackedScene).instantiate()
		for c in root.get_children():
			if c is MeshInstance3D:
				_meshes[String(c.name)] = (c as MeshInstance3D).mesh
		root.free()
	return _meshes[called]


## A part on its own, for what moves.
func loose(called: String, up: Node3D, at := Vector3.ZERO, group := 0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = part(called)
	n.material_override = _paints[group % _paints.size()][_sheet_of(called)]
	n.position = at
	up.add_child(n)
	return n


static func _sheet_of(called: String) -> String:
	return "gate" if called.begins_with("Gate") else ("wall" if called in ["Panel_Plain", "Panel_Plates", "Panel_Vents", "Panel_Column"] else "lamp")


## Laid with the rest of its lot: one mesh for all that shares a paint.
func lay(called: String, x: Transform3D, lot: String, group := 0, dark := false) -> void:
	var mat: ShaderMaterial = _paints[group % _paints.size()]["dark" if dark else _sheet_of(called)]
	if not _lots.has(lot):
		_lots[lot] = {}
	if not _lots[lot].has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lots[lot][mat] = st
	(_lots[lot][mat] as SurfaceTool).append_from(part(called), 0, x)


## All that was laid, made. Call it once everything is.
func laid() -> void:
	for lot in _lots:
		var mesh := ArrayMesh.new()
		for mat in _lots[lot]:
			(_lots[lot][mat] as SurfaceTool).commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		var n := MeshInstance3D.new()
		n.name = String(lot).validate_node_name()
		n.mesh = mesh
		add_child(n)
	_lots.clear()


static func long(word: String) -> int:
	return word.length() + 2 * word.count("D")


## A wall from `a` to `b` on the deck, seen from the side where `a` is on your
## left. Its parts are made to fit, `k` times as tall and as deep as they come.
## Returns where the middle of each doorway is.
func wall(a: Vector3, b: Vector3, word: String, lot: String, group := 0, k := 1.0) -> Array:
	var x := (b - a).normalized()
	var one := a.distance_to(b) / long(word)
	var turn := Basis(x * one / U, Vector3.UP * k, x.cross(Vector3.UP) * k)
	var doors := []
	var i := 0.0
	for c in word:
		var many := 3.0 if c == "D" else 1.0
		var at := a + x * one * (i + many / 2.0)
		if c != ".":
			lay(CALLED[c], Transform3D(turn, at), lot, group)
		if c == "D":
			doors.append(at)
		elif c == "c":
			columns.append([at, x.cross(Vector3.UP)])
		i += many
	return doors


## Round a room, as you see it from inside: a word for the wall at its greatest z,
## its least z, its greatest x and its least x ("" for none).
func room(from: Vector3, to: Vector3, words: Array, lot: String, group := 0) -> void:
	var lo := Vector3(minf(from.x, to.x), from.y, minf(from.z, to.z))
	var hi := Vector3(maxf(from.x, to.x), from.y, maxf(from.z, to.z))
	var lo_hi := Vector3(lo.x, lo.y, hi.z)
	var hi_lo := Vector3(hi.x, lo.y, lo.z)
	for e in [[hi, lo_hi], [lo, hi_lo], [hi_lo, hi], [lo_hi, lo]]:
		var word: String = words.pop_front()
		if word != "":
			wall(e[0], e[1], word, lot, group)


## A roof from `a` to `b`, `wide` across. word: a letter a row, o lit, - dark, . nothing.
func roof(a: Vector3, b: Vector3, word: String, lot: String, group := 0, wide := 2.0 * HALF) -> void:
	var x := (b - a).normalized()
	var one := a.distance_to(b) / word.length()
	var turn := Basis(x * one / U, Vector3.UP, x.cross(Vector3.UP) * wide / (2.0 * HALF))
	for i in word.length():
		if word[i] == ".":
			continue
		lay("Roof", Transform3D(turn, a + x * one * (i + 0.5)), lot, group, word[i] != "o")


## The deck from `a` to `b`, `wide` across, and what's reflected in it: the words
## of the walls on your left and on your right as you go, and of the roof.
func deck(a: Vector3, b: Vector3, left := "", right := "", over := "", group := 0, wide := 2.0 * HALF, tall := TALL) -> MeshInstance3D:
	var z := (b - a).normalized()
	var far := a.distance_to(b)
	var m := CineKit.shader_mat(DECK, {"col_t": _paint("deck", "col"), "orm_t": _paint("deck", "orm"), "scuffed": load(SCUFFED), "box": Vector2(wide / 2.0, tall - 0.06),
			"from": 0.0, "span": far, "row": _row(left, right, over), "tint": Vector3(0.275, 0.272, 0.268)})
	var p := PlaneMesh.new()
	p.size = Vector2(wide, far)
	p.subdivide_depth = int(far / 2.0)
	p.center_offset = Vector3(0, 0, far / 2.0)
	var n := MeshInstance3D.new()
	n.mesh = p
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (its own x is to your left)
	n.transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), a)
	add_child(n)
	_decks.append([m, group])
	return n


## The deck of a big hall, in cells that no more than eight lamps reach. what: how
## it shines back (DECK's own words).
func deck_hall(from: Vector3, to: Vector3, cells_: Vector2i, what: Dictionary) -> void:
	var m := CineKit.shader_mat(DECK, {"col_t": _paint("deck", "col"), "orm_t": _paint("deck", "orm"), "scuffed": load(SCUFFED), "tint": Vector3(0.175, 0.176, 0.180), "shine": 1.6})
	for k in what:
		m.set_shader_parameter(k, what[k])
	var one := Vector2(absf(to.x - from.x) / cells_.x, absf(to.z - from.z) / cells_.y)
	var lo := Vector3(minf(from.x, to.x), from.y, minf(from.z, to.z))
	for i in cells_.x:
		for j in cells_.y:
			var p := PlaneMesh.new()
			p.size = one
			p.subdivide_depth = int(one.y / 4.0)
			p.subdivide_width = int(one.x / 4.0)
			p.center_offset = lo + Vector3((i + 0.5) * one.x, 0, (j + 0.5) * one.y)
			var n := MeshInstance3D.new()
			n.mesh = p
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
	_decks.append([m, 0])


const DOTS := 8
static func _row(left: String, right: String, over: String) -> Texture2D:
	var n := maxi(1, maxi(long(left), maxi(long(right), over.length())))
	var img := Image.create(n * DOTS, 1, false, Image.FORMAT_RGB8)
	# (the deck's own x runs to the left, so the left wall is where x is over 0: G)
	var put := func(word: String, ch: int) -> void:
		var i := 0
		var whole := maxi(1, long(word) if ch < 2 else word.length())
		for c in word:
			var many := 3 if c == "D" else 1
			for d in many * DOTS:
				var k := 0.0
				if c == "s":
					k = 0.55 if d >= 1 and d < DOTS - 1 else 0.0
				elif c == "D":
					k = 0.55 if d in [3, 4, many * DOTS - 5, many * DOTS - 4] else 0.0
				elif c == "o":
					k = 0.5 if d >= 2 and d < DOTS - 2 else 0.0
				var px := int((i * DOTS + d + 0.5) * n / whole)
				if k > 0.0 and px < n * DOTS:
					var was := img.get_pixel(px, 0)
					was[ch] = k
					img.set_pixel(px, 0, was)
			i += many
	put.call(right, 0)
	put.call(left, 1)
	put.call(over, 2)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A gate across a corridor: its frame, flush with the deck. It looks along z
## when `yaw` is 0. shut: both its leaves are closed in it.
func gate(at: Vector3, yaw: float, lot: String, shut := false, group := 0) -> void:
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	lay("Gate_Frame", x, lot, group)
	if shut:
		for e in ["Gate_Leaf_L", "Gate_Leaf_R"]:
			lay(e, x.translated_local(Vector3(0, -0.085, 0)), lot, group)


## The end of a corridor: a shut gate, seen from where its +z points.
func end(at: Vector3, yaw: float, lot: String, group := 0) -> void:
	lay("Gate_Shut", Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at), lot, group)


## Both walls, the roof and the deck of a corridor from `a` to `b`. left, right:
## what you have on your left and on your right as you go. A long one is laid in
## stretches, each with lamps of its own (its group): "pls|vcp".
func corridor(a: Vector3, b: Vector3, left: String, right: String, over: String, lot: String, groups: Array) -> void:
	var z := (b - a).normalized()
	var out := Vector3.UP.cross(z) * HALF            # (to your left)
	var one := a.distance_to(b) / over.replace("|", "").length()
	var from := a
	for i in groups.size():
		var row := over.get_slice("|", i)
		var to := from + z * one * row.length()
		var called := "%s%d" % [lot, i]
		wall(from + out, to + out, left.get_slice("|", i), called + "_l", groups[i])
		wall(to - out, from - out, right.get_slice("|", i).reverse(), called + "_r", groups[i])
		roof(from, to, row, called + "_o", groups[i])
		from = to
	deck(a, b, left.replace("|", ""), right.replace("|", ""), over.replace("|", ""), groups[0])


## (the roof is low: a narrow cone would draw its edge across the walls)
func lamp_pair(at: Vector3, cold: float, red: float, group := 0, red_col := Color("ff2614"), reach := 6.2, shadow := true) -> void:
	super(at, cold * 0.62, red * 0.72, group, red_col, reach, shadow)
	var s: SpotLight3D = lamps[-2].light
	s.spot_angle = 82.0
	s.spot_angle_attenuation = 0.42
	s.shadow_bias = 0.16
	s.shadow_normal_bias = 5.0


func light_up(day: float, red: float) -> void:
	super(day, red)
	var glow := Vector3(0.85, 0.93, 1.0).lerp(Vector3(1.0, 0.16, 0.10), clampf(red, 0.0, 1.0))
	for i in _paints.size():
		var power := maxf(day, red * 0.9) * _flick(i)
		var m: ShaderMaterial = _paints[i]["lamp"]
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("power", power * 1.15)
	for e in _decks:
		var m: ShaderMaterial = e[0]
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("power", maxf(day, red * 0.9) * _flick(int(e[1]) % _paints.size()))
