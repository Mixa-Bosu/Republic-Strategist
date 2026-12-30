class_name CraftSwap
extends Node3D
## One craft on the pad for the other, in front of you: the gunship and the Nu
## class shuttle, swapped at the terminal and faded in as holograms.
##
## The ring in the deck lights up, a line of light goes down the craft that
## stands there and leaves a hologram behind it, the hologram breaks up and
## is gone. Then the other one is drawn up from the deck as a hologram, and
## the same line goes up her and leaves her solid. What belongs to the
## gunship's pad goes and comes with her: the fuel cart winds its hose in and
## drives itself to the side, the blocks she stands on sink into the deck.
##
## Two things are drawn on each of her meshes meanwhile: her own paint, cut
## off along the line (SOLID: the same textures as the material it stands in
## for), and over it the hologram above the line (HOLO). Outside a swap her
## own materials are back and none of this costs anything.
##
## Everything comes off one clock (`t`), which waits before the new craft is
## drawn until nobody stands where she will (`clear`). ShipDecks.craft_in is
## the same swap at once, for when nobody can see it, and what this ends on.

signal gone                        ## the pad is empty: the ways round it change now
signal drawn                       ## the next one starts to appear: nobody may stand there any more
signal done

const SOLID := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D tex_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D tex_metal : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D tex_rough : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D tex_normal : repeat_enable, filter_linear_mipmap, hint_normal;
uniform sampler2D tex_glow : source_color, repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec4 metal_from = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 rough_from = vec4(0.0, 1.0, 0.0, 0.0);
uniform float metal = 0.0;
uniform float rough = 1.0;
uniform float specular = 0.5;
uniform float bump = 0.0;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 1.0;
uniform float glow_times = 0.0;
uniform float cut = 1000.0;
uniform float below = 1.0;
uniform vec3 edge : source_color = vec3(0.55, 0.85, 1.0);
varying float wy;
void vertex() { wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	float d = (cut - wy) * below;
	if (d < 0.0) { discard; }
	vec4 a = texture(tex_albedo, UV);
	ALBEDO = albedo.rgb * a.rgb;
	METALLIC = metal * dot(texture(tex_metal, UV), metal_from);
	ROUGHNESS = rough * dot(texture(tex_rough, UV), rough_from);
	SPECULAR = specular;
	NORMAL_MAP = texture(tex_normal, UV).rgb;
	NORMAL_MAP_DEPTH = bump;
	vec3 lit = texture(tex_glow, UV).rgb;
	EMISSION = mix(glow + lit, glow * lit, glow_times) * glow_energy
		+ edge * (exp(-d * 22.0) * 2.6 + exp(-d * 3.2) * 0.22);
}
"""

## The same for the ship's own painted boxes (ShipKit.metal): their paint lies
## on them from three sides, times the colour in their corners.
const PAINTED := """
#define THREE(s) (texture(s, at3.xy) * side3.z + texture(s, at3.xz) * side3.y + texture(s, at3.zy * vec2(-1.0, 1.0)) * side3.x)
"""

static func _painted_code() -> String:
	var code := SOLID.replace("uniform float cut =", "uniform vec3 across = vec3(1.0);\nvarying vec3 at3;\nvarying vec3 side3;\nuniform float cut =")
	code = code.replace("void vertex() {", PAINTED + """void vertex() {
	vec3 a3 = abs(NORMAL);
	TANGENT = normalize(vec3(0.0, 0.0, -1.0) * a3.x + vec3(1.0, 0.0, 0.0) * a3.y + vec3(1.0, 0.0, 0.0) * a3.z);
	BINORMAL = normalize(vec3(0.0, 1.0, 0.0) * a3.x + vec3(0.0, 0.0, -1.0) * a3.y + vec3(0.0, 1.0, 0.0) * a3.z);
	side3 = a3 / dot(a3, vec3(1.0));
	at3 = VERTEX * across * vec3(1.0, -1.0, 1.0);
	""")
	for t in ["tex_albedo", "tex_metal", "tex_rough", "tex_normal", "tex_glow"]:
		code = code.replace("texture(%s, UV)" % t, "THREE(%s)" % t)
	return code.replace("ALBEDO = albedo.rgb * a.rgb;", "ALBEDO = albedo.rgb * a.rgb * COLOR.rgb;")


## The hologram: RoomScreens.HOLO_SHADER for something the size of a ship,
## between the line and `top`, and coming apart by rows as `gone` goes to 1.
const HOLO := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
uniform float strength = 0.6;
uniform float cut = 0.0;
uniform float top = 1000.0;
uniform float gone = 0.0;
varying float wy;
float rnd(float n) { return fract(sin(n * 12.9898 + 4.1414) * 43758.5453); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wy = w.y;
	float row = floor(w.y * 5.0);
	float slip = (rnd(row + floor(TIME * 14.0)) - 0.5) * 1.1 * gone * step(0.55, rnd(row * 1.7 + floor(TIME * 9.0)));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(slip, 0.0, 0.0, 0.0)).xyz;
}
void fragment() {
	if (wy < cut || wy > top || rnd(floor(wy * 11.0)) < gone * 1.02 - 0.01) { discard; }
	float fres = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	float scan = 0.6 + 0.4 * smoothstep(0.25, 0.75, abs(fract(wy * 13.0 - TIME * 0.9) - 0.5) * 2.0);
	float roll = smoothstep(0.06, 0.0, abs(fract(wy * 0.16 - TIME * 0.35) - 0.5));
	float flick = 0.92 + 0.08 * sin(TIME * 41.0) * sin(TIME * 7.3);
	float line = exp(-(top - wy) * 5.0) * 1.6 + exp(-(wy - cut) * 6.0) * 0.8;
	ALBEDO = tint.rgb * ((0.035 + fres * 0.55) * scan + roll * 0.10 + line * 0.5) * flick * strength;
}
"""

## The light standing on the ring while it works, and the sheet of it that
## goes through her with the line.
const CURTAIN := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
uniform float power = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float up = UV.y;
	float along = wp.x + wp.z;
	float streak = 0.72 + 0.28 * sin(along * 9.0 + sin(along * 2.3 - TIME * 0.7) * 2.0);
	float rise = smoothstep(0.12, 0.0, abs(fract(up * 1.4 - TIME * 0.55 + sin(along * 0.8) * 0.08) - 0.5));
	ALBEDO = tint.rgb * (pow(1.0 - up, 2.6) * 0.42 * streak + rise * 0.05 * (1.0 - up)) * power;
}
"""
const SHEET := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.42, 0.74, 1.0, 1.0);
uniform float power = 0.0;
void fragment() {
	vec2 g = abs(fract(UV * vec2(18.0, 22.0)) - 0.5);
	vec2 w = fwidth(UV * vec2(18.0, 22.0));
	float mesh = max(smoothstep(0.5 - w.x * 1.6, 0.5, g.x), smoothstep(0.5 - w.y * 1.6, 0.5, g.y));
	vec2 off = abs(UV - 0.5) * 2.0;
	float fade = smoothstep(1.0, 0.72, off.x) * smoothstep(1.0, 0.78, off.y);
	ALBEDO = tint.rgb * (0.035 + mesh * 0.10) * fade * power;
}
"""

## How long each part takes, seconds.
const WARN := 1.3              ## the ring comes up
const SHUT := 1.9              ## ... longer when the shuttle has her ramp to draw up first
const DOWN := 2.6              ## the line goes down her
const BREAK := 0.95            ## the hologram comes apart
const DRAW := 1.5              ## the next one is drawn from the deck up
const FILL := 2.6              ## and the line goes up her
const REST := 2.1              ## the shuttle lets her ramp down; the gunship gets her hose back
const PATIENCE := 14.0         ## nobody is waited for longer than this
const CART_T := 4.0            ## the cart, from its place to the side
const CART_ROOM := 1.1         ## nobody nearer than this to the middle of its way
const CART_WAITS := 7.0        ## and how long it stands for one of the crew at the most (for you, as long as it takes)
const HOSE_T := 1.1
## A little over the crafts' tops, and under the deck: where the line begins
## and ends.
const OVER := 0.35
const UNDER := -0.25

var info: Dictionary               ## ShipDecks.build_hangar's
var to_shuttle := true
var clear := Callable()            ## () -> bool: nobody is where she is about to stand
var clears_in := Callable()        ## () -> float: about how long till that is so
var t := 0.0
var waited := 0.0
var rate := 1.0                    ## (a test may hurry it)
var over := false
var only_goes := false             ## nothing comes after it: the pad stays empty (leave)
var quiet := false                 ## it went while nobody was looking
var along := Callable()            ## () -> Array: crates in the way, that the projector takes along and sets down on `gone`
var road := Callable()             ## (points, how near, seconds ahead) -> int: who is in the cart's way there (CrewWalk.road_taken)
var kept := Callable()             ## -> bool: you're talking to somebody who stands on the pad

var _old: Dictionary               ## {node, tall, mats: [solid...], holo, was: [[mesh, surface, material, overlay]...]}
var _new: Dictionary
var _blocks: Array = []            ## [node, its height standing]
var _lines: Array = []
var _hose: MeshInstance3D
var _cart: Node3D
var _cart_k := 0.0                 ## how far along its way it is, 0..1
var _cart_was := -1.0
var _cart_v := 0.0                 ## how fast it's going, against its own pace: 0..1
var _cart_held := 0.0              ## seconds it has stood for one of the crew
var _cart_yours := false           ## it's you it stands for
var _cart_box: Array = []          ## the cart as something you can't walk into, wherever it is
var _held := 0.0                   ## seconds the clock has stood on the empty pad
var _crates := {}                  ## what `along` gave, wrapped like the crafts
var _curtain: ShaderMaterial
var _sheet: MeshInstance3D
var _sheet_mat: ShaderMaterial
var _motes: CPUParticles3D
var _glow := []                    ## the paints of the lamps in the ring (LampKit.own)
var _lamp: OmniLight3D
var _lamp_was := []
var _hum: AudioStreamPlayer3D
var _said := {}
var _shows := {}                   ## the little ships over the terminal
var _base := 0.0                   ## the deck's height in the world
var _emptied := false
var _began := false
var _beat := 0                     ## how many times the ring has pulsed


## Begin one on a hangar whose room is in the tree. shuttle: the craft wanted.
static func begin(hangar: Dictionary, shuttle: bool, crates := Callable()) -> CraftSwap:
	var s := CraftSwap.new()
	s.name = "CraftSwap"
	s.info = hangar
	s.to_shuttle = shuttle
	s.along = crates
	(hangar.root as Node3D).add_child(s)
	s._set_up()
	return s


## Only the first half: whatever stands on the pad goes, and nothing comes for
## it (your fighter is on its way out over it, FlightLaunch). back() has it
## there again, at once.
static func leave(hangar: Dictionary, pace := 1.35) -> CraftSwap:
	var s := CraftSwap.new()
	s.name = "CraftSwap"
	s.info = hangar
	s.to_shuttle = not bool(hangar.get("shuttle_in", false))
	s.only_goes = true
	s.rate = pace
	s.quiet = pace > 10.0
	(hangar.root as Node3D).add_child(s)
	s._set_up()
	return s


func back() -> void:
	var here := not to_shuttle
	if _old.node != null:
		(_old.node as Node3D).visible = true
	to_shuttle = here
	finish()
	if _hose != null:
		_hose.visible = not here
	for e in _blocks:
		(e[0] as Node3D).visible = not here
	for n: Node3D in _lines:
		n.visible = not here
	ShipDecks.craft_boxes(info, here)


## The seconds from its start to the moment the pad is empty, and to the end
## (with nobody to wait for).
static func empty_at(shuttle: bool) -> float:
	return (WARN if shuttle else SHUT) + DOWN + BREAK


static func length(shuttle: bool) -> float:
	return empty_at(shuttle) + DRAW + FILL + REST


func _set_up() -> void:
	var root: Node3D = info.root
	_base = root.global_position.y
	var ship := ShipDecks.shuttle_of(info)
	var laat := root.find_child("ParkedGunship", false, false) as Node3D
	_old = _wrap(laat if to_shuttle else ship)
	_new = _wrap(ship if to_shuttle else laat)
	_shows = info.get("craft_shows", {})
	for n in root.get_children():
		var called := String(n.name)
		if called.begins_with("PadBlock"):
			_blocks.append([n, float(n.get_meta("stands", (n as Node3D).position.y))])
			n.set_meta("stands", _blocks[-1][1])
		elif called.begins_with("PadLine"):
			_lines.append(n)
	_hose = root.find_child("FuelHose", false, false) as MeshInstance3D
	_cart = root.find_child("FuelCart", false, false) as Node3D
	if _cart != null and not _cart.has_meta("home"):
		_cart.set_meta("home", _cart.transform)
	var ring := root.find_child("SwapRing", false, false)
	_glow = ring.get_meta("glow")
	_lamp = info.get("pad_lamp")
	if _lamp != null:
		_lamp_was = [_lamp.position, _lamp.light_color, _lamp.light_energy, _lamp.omni_range]
	if _cart != null:
		_cart_box = ((info.gunship_boxes if to_shuttle else info.shuttle_boxes) as Array)[-1].duplicate()
		_cart_solid(not to_shuttle)
		_cart_k = 0.0 if to_shuttle else 1.0
	_make_light()
	_hum = Sfx.loop_at("holo_hum", self, -80.0, 9.0, 45.0)
	if _hum != null:
		_hum.position = Vector3(0, 2.0, -2.3)
	_frame(0.0)


## While it drives, the cart's own box is where it is, and neither of the two
## it stands in otherwise is there.
func _cart_solid(shuttle: bool) -> void:
	var boxes: Array = info.boxes
	boxes.erase((info.shuttle_boxes if shuttle else info.gunship_boxes)[-1])
	boxes.erase(_cart_box)
	boxes.append(_cart_box)
	info["ring_boxes"] = (info.get("ring_boxes", []) as Array).filter(func(b): return b != _cart_box) + [_cart_box]


## A craft's meshes with the two shaders ready to put on.
func _wrap(node: Node3D, more := []) -> Dictionary:
	var w := {"node": node, "was": [], "mats": [], "tall": 8.0, "on": false}
	if node == null and more.is_empty():
		return w
	var hidden := node != null and not node.visible
	if hidden:
		node.visible = true
	var holo := ShaderMaterial.new()
	holo.shader = RoomScreens._shader("swap_holo", HOLO)
	w["holo"] = holo
	var made := {}
	var high := 0.0
	var up := (info.root as Node3D).global_transform.affine_inverse()
	var all := []
	for x: Node3D in ([node] if node != null else []) + more:
		all.append_array(x.find_children("*", "MeshInstance3D", true, false))
		if x is MeshInstance3D:
			all.append(x)
	for m: MeshInstance3D in all:
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		high = maxf(high, (up * m.global_transform * m.get_aabb()).end.y)
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i)
			if not made.has(src):
				made[src] = _solid_of(src)
				w.mats.append(made[src])
			w.was.append([m, i, m.get_surface_override_material(i), m.material_overlay, made[src], m.material_override])
	w["tall"] = high
	if hidden:
		node.visible = false
	return w


## The cut version of one of her materials.
static func _solid_of(src: Material) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	var b := src as BaseMaterial3D
	# (Her turrets and her canopy come out of the file as the second kind.)
	var glass := b != null and b.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
	if glass:
		out.shader = RoomScreens._shader("swap_glass", SOLID.replace("render_mode cull_disabled;", "render_mode cull_disabled, blend_mix, depth_draw_opaque;").replace("\tMETALLIC =", "\tALPHA = albedo.a * a.a;\n\tMETALLIC ="))
	elif b != null and b.uv1_triplanar:
		out.shader = RoomScreens._shader("swap_painted", _painted_code())
		out.set_shader_parameter("across", b.uv1_scale)
	else:
		out.shader = RoomScreens._shader("swap_solid", SOLID)
	if b == null:
		return out
	out.set_shader_parameter("albedo", b.albedo_color)
	out.set_shader_parameter("metal", b.metallic)
	out.set_shader_parameter("rough", b.roughness)
	out.set_shader_parameter("specular", b.metallic_specular)
	for e in [["tex_albedo", BaseMaterial3D.TEXTURE_ALBEDO], ["tex_metal", BaseMaterial3D.TEXTURE_METALLIC], ["tex_rough", BaseMaterial3D.TEXTURE_ROUGHNESS]]:
		if b.get_texture(e[1]) != null:
			out.set_shader_parameter(e[0], b.get_texture(e[1]))
	var from := [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.333, 0.333, 0.333, 0)]
	out.set_shader_parameter("metal_from", from[b.metallic_texture_channel])
	out.set_shader_parameter("rough_from", from[b.roughness_texture_channel])
	if b.normal_enabled and b.normal_texture != null:
		out.set_shader_parameter("tex_normal", b.normal_texture)
		out.set_shader_parameter("bump", b.normal_scale)
	if b.emission_enabled:
		out.set_shader_parameter("glow", b.emission)
		out.set_shader_parameter("glow_energy", b.emission_energy_multiplier)
		out.set_shader_parameter("glow_times", 1.0 if b.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY else 0.0)
		if b.emission_texture != null:
			out.set_shader_parameter("tex_glow", b.emission_texture)
	else:
		out.set_shader_parameter("glow_energy", 0.0)
	return out


## Put them on her, or her own paint back.
static func _wear(w: Dictionary, on: bool) -> void:
	if w.on == on:
		return
	w.on = on
	for e in w.was:
		var m: MeshInstance3D = e[0]
		if is_instance_valid(m):
			m.set_surface_override_material(e[1], e[4] if on else e[2])
			m.material_overlay = w.holo if on else e[3]
			m.material_override = null if on else e[5]      # (it would go before either of them)


func _line(w: Dictionary, cut: float, top: float, apart: float) -> void:
	for m: ShaderMaterial in w.mats:
		m.set_shader_parameter("cut", _base + cut)
	(w.holo as ShaderMaterial).set_shader_parameter("cut", _base + cut)
	(w.holo as ShaderMaterial).set_shader_parameter("top", _base + top)
	(w.holo as ShaderMaterial).set_shader_parameter("gone", apart)


## The ring's curtain, the sheet, and the motes that rise in it.
func _make_light() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := HangarBay.ring_points(0.0)
	var high := 2.3
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		for e in [[a, 0.0], [b, 0.0], [b, 1.0], [a, 0.0], [b, 1.0], [a, 1.0]]:
			st.set_uv(Vector2(0.0, e[1]))
			st.add_vertex(Vector3((e[0] as Vector2).x, 0.03 + high * float(e[1]), (e[0] as Vector2).y))
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	_curtain = ShaderMaterial.new()
	_curtain.shader = RoomScreens._shader("swap_curtain", CURTAIN)
	wall.material_override = _curtain
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)
	var ring := HangarBay.RING
	_sheet = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = ring.size - Vector2(1.6, 1.6)
	_sheet.mesh = pm
	_sheet_mat = ShaderMaterial.new()
	_sheet_mat.shader = RoomScreens._shader("swap_sheet", SHEET)
	_sheet.material_override = _sheet_mat
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.position = Vector3(ring.get_center().x, 0.0, ring.get_center().y)
	_sheet.visible = false
	add_child(_sheet)
	_motes = CPUParticles3D.new()
	_motes.amount = 90
	_motes.lifetime = 3.2
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(ring.size.x / 2.0 - 1.2, 0.05, ring.size.y / 2.0 - 1.2)
	_motes.position = Vector3(ring.get_center().x, 0.1, ring.get_center().y)
	_motes.direction = Vector3.UP
	_motes.spread = 4.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.7
	_motes.initial_velocity_max = 2.4
	_motes.scale_amount_min = 0.5
	_motes.scale_amount_max = 1.2
	var fade := Curve.new()
	for p in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.7, 0.8), Vector2(1, 0)]:
		fade.add_point(p)
	_motes.scale_amount_curve = fade
	var dot := QuadMesh.new()
	dot.size = Vector2(0.022, 0.09)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	dm.billboard_keep_scale = true
	dm.albedo_color = Color(0.5, 0.8, 1.0, 0.8)
	dot.material = dm
	_motes.mesh = dot
	_motes.emitting = false
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)


func _process(delta: float) -> void:
	if not over:
		advance(delta * rate)


## On by `delta` seconds. The clock stands twice while the pad is cleared:
## with the ring lit and the old craft still there, till the last man will be
## out of it by the time she has gone, and, should he have dawdled (or the
## cart), on the empty pad before the next one is drawn.
func advance(delta: float) -> void:
	var empty := empty_at(to_shuttle)
	var warn := WARN if to_shuttle else SHUT
	var was := t
	t += delta
	if was <= warn and t > warn and (waited < PATIENCE or _is_kept()) and clears_in.is_valid() and clears_in.call() > DOWN + BREAK - 0.2:
		waited += delta
		t = warn
	if only_goes and t > empty:
		if not _emptied:
			_emptied = true
		t = minf(t, empty + 1.2)
		_frame(delta)
		if t >= empty + 1.2 and (_cart_k >= 1.0 or not to_shuttle):
			_hum.stream_paused = true
			set_process(false)
		return
	if t >= empty:
		if not _emptied:
			_empty()
		if was <= empty + 0.001 and (_held < PATIENCE or _cart_yours or _is_kept()) and ((clear.is_valid() and not clear.call()) or (to_shuttle and _cart_k < 1.0)):
			waited += delta
			_held += delta
			t = empty
		elif not _began:
			_began = true
			drawn.emit()
	# (and the hose waits for the cart to be back)
	var hose := length(false) - HOSE_T - 0.25
	if not to_shuttle and t > hose and was <= hose + 0.001 and _cart_k > 0.0 and (_held < PATIENCE or _cart_yours):
		waited += delta
		_held += delta
		t = hose
	_frame(delta)
	if t >= length(to_shuttle):
		finish()


func _is_kept() -> bool:
	return kept.is_valid() and kept.call()


func _empty() -> void:
	_emptied = true
	gone.emit()
	if _cart != null:
		_cart_solid(to_shuttle)


## Straight to its end: you've left the deck, or something else is over it.
func finish() -> void:
	if over:
		return
	over = true
	if not _emptied:
		_empty()
	if not _began:
		_began = true
		drawn.emit()
	_wear(_old, false)
	_wear(_new, false)
	if not _crates.is_empty():
		_wear(_crates, false)
	for k in _shows:
		(_shows[k] as Node3D).scale = Vector3.ONE
	for e in _blocks:
		(e[0] as Node3D).position.y = e[1]
	for n: Node3D in _lines:
		n.scale = Vector3.ONE
	if _hose != null:
		_wind(1.0)
	_ring_light(0.0, 0.0)
	if _lamp != null:
		_lamp.position = _lamp_was[0]
		_lamp.light_color = _lamp_was[1]
		_lamp.light_energy = _lamp_was[2]
		_lamp.omni_range = _lamp_was[3]
	(info.boxes as Array).erase(_cart_box)
	info["ring_boxes"] = (info.get("ring_boxes", []) as Array).filter(func(b): return b != _cart_box)
	ShipDecks.craft_in(info, to_shuttle)
	done.emit()
	queue_free()


static func _e(x: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, clampf((x - a) / (b - a), 0.0, 1.0))


## The lamps in the ring: how far up they are, and where in its beat.
func _ring_light(on: float, beat: float) -> void:
	for m: ShaderMaterial in _glow:
		m.set_shader_parameter("tint", RoomDressing.BLUE.lerp(RoomScreens.HOLO, on))
		m.set_shader_parameter("power", lerpf(0.8, 1.7 + 0.8 * beat, on))


func _once(what: String, sound: String, db := 0.0, pitch := 1.0) -> void:
	if not quiet and not _said.has(what):
		_said[what] = true
		Sfx.play_from(sound, self, Vector3(0, 1.5, -2.3), db, 0.0, pitch)


## All of it as it is at `t`.
func _frame(delta: float) -> void:
	var warn := WARN if to_shuttle else SHUT
	var empty := empty_at(to_shuttle)
	var end := length(to_shuttle) if not only_goes else empty + 1.2
	var on := _e(t, 0.0, 0.8) * (1.0 - _e(t, end - 1.2, end))
	var clock := t + waited
	# ---- the ring, its curtain and the hum
	var beat := 0.5 + 0.5 * sin(clock * TAU / 1.1 - PI / 2.0)
	if floori(clock / 1.1) > _beat and not _emptied:
		# (it ticks while the pad is being cleared)
		_beat = floori(clock / 1.1)
		Sfx.play_from("target_ping", self, Vector3(0, 1.0, -2.3), -10.0, 0.0, 0.8)
	_ring_light(on, beat)
	_curtain.set_shader_parameter("power", on * (0.8 + 0.2 * beat))
	_motes.emitting = t > 0.5 and t < end - REST - 1.0
	if _hum != null:
		_hum.volume_db = linear_to_db(maxf(0.0 if quiet else on * 0.8, 0.0001))
	_once("up", "power_up", -4.0)
	# ---- the little ship on the terminal goes out to the pad, and the one
	# that was out there is on it at the end
	if not _shows.is_empty() and not only_goes:
		var shut := 1.0 - _e(t, 0.0, 0.5)
		var up := _e(t, end - 1.0, end - 0.2)
		for e in [[_shows["shuttle" if to_shuttle else "gunship"], shut], [_shows["gunship" if to_shuttle else "shuttle"], up]]:
			(e[0] as Node3D).visible = float(e[1]) > 0.01
			(e[0] as Node3D).scale = Vector3.ONE * maxf(float(e[1]), 0.01)
	# ---- the craft that goes
	var line := 0.0
	var sheet := 0.0
	var high := float(_old.tall) + OVER
	if t < empty:
		if not to_shuttle and _old.node != null:
			AttackShuttle.hatch(_old.node, 1.0 - _e(t, 0.15, warn - 0.1))
			_once("ramp up", "ramp_move", -3.0)
		_wear(_old, t >= warn - 0.35)      # (a breath early: the shaders are made while nothing moves)
		var u := _e(t, warn, warn + DOWN)
		var apart := clampf((t - warn - DOWN + 0.15) / BREAK, 0.0, 1.0)
		line = lerpf(high, UNDER, u)
		sheet = _e(t, warn - 0.2, warn + 0.3) * (1.0 - _e(t, warn + DOWN - 0.4, warn + DOWN + 0.1))
		_line(_old, line, 1000.0, apart * apart)
		ShipDecks.shade_of(_old.node, 1.0 - u)
		_take_along(warn)
		if not _crates.is_empty():
			_line(_crates, line, 1000.0, apart * apart)
		if t >= warn:
			_once("down", "shield_down", -2.0, 0.8)
		if apart > 0.0:
			_once("apart", "field_door", -5.0, 0.9)
	elif _old.node != null:
		(_old.node as Node3D).visible = false
		_wear(_old, false)
	if t >= empty and not _crates.is_empty():
		_line(_crates, UNDER, UNDER, 0.0)      # (they're by the wall by now, and drawn with her)
	# ---- the one that comes
	if _new.node != null and not only_goes:
		var ship: Node3D = _new.node
		var u := t - empty
		if u > 0.0:
			ship.visible = true
			var tall := float(_new.tall) + OVER
			var top := lerpf(UNDER, tall, _e(u, 0.05, DRAW + 0.25))
			var cut := lerpf(UNDER, tall, _e(u, DRAW, DRAW + FILL))
			_wear(_new, u < DRAW + FILL + 0.05)
			_line(_new, cut, top if u < DRAW + 0.3 else 1000.0, 0.0)
			ShipDecks.shade_of(ship, _e(u, DRAW, DRAW + FILL))
			if not _crates.is_empty():
				_wear(_crates, u < DRAW + FILL + 0.05)
				_line(_crates, cut, top if u < DRAW + 0.3 else 1000.0, 0.0)
			line = cut if u > DRAW else top
			sheet = _e(u, 0.0, 0.3) * (1.0 - _e(u, DRAW + FILL - 0.5, DRAW + FILL))
			_once("draw", "shield_raise", -3.0, 0.8)
			if u > DRAW:
				_once("fill", "shields_up", -6.0, 0.7)
			if to_shuttle:
				var open := _e(u, DRAW + FILL + 0.1, DRAW + FILL + 1.75)
				AttackShuttle.hatch(ship, open)
				if u > DRAW + FILL + 0.1:
					_once("ramp", "ramp_move", -2.0)
				if open >= 1.0:
					_once("thud", "ramp_thud", -2.0)
		else:
			ship.visible = false
	_sheet.visible = sheet > 0.001
	_sheet.position.y = line
	_sheet_mat.set_shader_parameter("power", sheet)
	# ---- the lamp over the pad takes the line's colour and goes with it
	if _lamp != null:
		var k := _e(t, warn - 0.4, warn + 0.2) * (1.0 - _e(t, end - REST - 0.3, end - REST + 0.9))
		_lamp.light_color = (_lamp_was[1] as Color).lerp(RoomScreens.HOLO, k)
		_lamp.light_energy = lerpf(_lamp_was[2], 3.4, k)
		_lamp.position = (_lamp_was[0] as Vector3).lerp(Vector3((_lamp_was[0] as Vector3).x, clampf(line + 1.0, 1.2, 9.0), (_lamp_was[0] as Vector3).z), k)
	# ---- the gunship's pad: her hose, her cart, her blocks and lines
	var away := t - warn - DOWN + 0.2 if to_shuttle else -(t - empty - 0.1)
	var down := 1.0 if only_goes and not to_shuttle else (_e(away, 0.0, 0.7) if to_shuttle else _e(away, -0.7, 0.0))
	for e in _blocks:
		(e[0] as Node3D).position.y = lerpf(e[1], -0.4, down)
		(e[0] as Node3D).visible = down < 1.0
	for n: Node3D in _lines:
		var along := maxf(1.0 - down, 0.001)
		n.scale = Vector3(1, 1, along) if String(n.name) in ["PadLine1", "PadLine3"] else Vector3(along, 1, 1)
		n.visible = down < 1.0
	if to_shuttle:
		_wind(1.0 - _e(t, 0.25, 0.25 + HOSE_T))
		if t > 0.25:
			_once("hose", "tow_cable", -10.0, 1.3)
		if t > 0.3 + HOSE_T:
			_roll(delta, 1.0)
	elif not only_goes:
		if t > empty + 0.1:
			_roll(delta, 0.0)
		_wind(_e(t, end - HOSE_T - 0.2, end - 0.2))
		if t > end - HOSE_T - 0.2:
			_once("hose", "tow_cable", -10.0, 1.3)
	_drive()


## The crates on the pile by her door go with her. (Looked at again when the
## line sets off: somebody may just have put one down.)
func _take_along(warn: float) -> void:
	if not to_shuttle or not along.is_valid() or t < warn - 0.35 or _said.has("crates"):
		return
	# (one more may be put down just now: the line is up at her roof still)
	if t >= warn + 1.0:
		_said["crates"] = true
	var now: Array = along.call()
	if now.size() == int(_crates.get("count", 0)):
		return
	if not _crates.is_empty():
		_wear(_crates, false)
	_crates = _wrap(null, now)
	_crates["count"] = now.size()
	_wear(_crates, true)


## The cart on towards one end of its way (0: by the gunship, 1: the side). It
## lets everybody by who will cross while it drives, and it brakes for whoever
## steps in front of it. It has only so much patience with the crew, once
## before it sets off and once on the way. With you it has no end.
func _roll(delta: float, end: float) -> void:
	_cart_yours = false
	if is_equal_approx(_cart_k, end):
		return
	var go := true
	if road.is_valid():
		var still := is_equal_approx(_cart_k, 1.0 - end)
		var who: int = road.call(_road_on(end, still), CART_ROOM, CART_T + 1.0 if still else 0.0)
		_cart_yours = who == 2
		go = who == 0 or (who == 1 and _cart_held >= CART_WAITS)
		if who == 1 and not go:
			_cart_held += delta
		elif go and still:
			_cart_held = 0.0
	_cart_v = move_toward(_cart_v, 1.0 if go else 0.0, delta / 0.4)
	_cart_k = move_toward(_cart_k, end, delta / CART_T * _cart_v)


## Where it goes next, a point every 0.3 m or so (from its front end to two
## metres on, or all of its way).
func _road_on(end: float, whole: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _cart == null or not _cart.has_meta("home"):
		return out
	var home: Transform3D = _cart.get_meta("home")
	var step := 0.3 / ShipDecks.CART_WAY_LONG * (1.0 if end > 0.5 else -1.0)
	var k := _along(_cart_k)
	for i in 40 if whole else 11:
		k += step
		if k > 1.0 or k < 0.0:
			break
		var at := cart_way(home, k).origin
		if whole or i >= 2:
			out.append(Vector2(at.x, at.z))
	return out


## Where it stands and the rest of its way, for those who are about to walk
## somewhere: [where, how wide], as CrewWalk's own people are.
func road_left() -> Array:
	var end := 1.0 if to_shuttle else 0.0
	if _cart == null or is_equal_approx(_cart_k, end):
		return []
	var out := [[Vector2(_cart.position.x, _cart.position.z), 1.35]]
	for p in _road_on(end, true):
		out.append([p, 0.95])
	return out


## The hose, wound in to the cart (0) or run out to her (1).
func _wind(k: float) -> void:
	if _hose == null:
		return
	if not _hose.has_meta("home"):
		_hose.set_meta("home", _hose.transform)
	var home: Transform3D = _hose.get_meta("home")
	var cart_end: Vector3 = info.hose_from
	_hose.visible = k > 0.01
	_hose.transform = Transform3D(home.basis * Basis.from_scale(Vector3(1, maxf(k, 0.01), 1)), cart_end.lerp(home.origin, k))


## The cart along its way, its wheels turning as far as it has gone.
func _drive() -> void:
	if _cart == null or is_equal_approx(_cart_k, _cart_was):
		return
	var home: Transform3D = _cart.get_meta("home")
	var k := _along(_cart_k)
	_cart.transform = cart_way(home, k)
	_cart_box[0] = HubWalk.box_from(_cart.transform, Vector3.ONE)[0]
	var roll := k * ShipDecks.CART_WAY_LONG / 0.15
	for w in _cart.get_children():
		if String(w.name).begins_with("Wheel"):
			(w as Node3D).rotation.x = -roll
	if _cart_was >= 0.0:
		_once("cart", "servo_turn", -6.0, 0.7)
	_cart_was = _cart_k


## (off gently, and to a stop the same way)
static func _along(k: float) -> float:
	return k * k * (3.0 - 2.0 * k)


## Where the cart is, `k` of the way from its place by the gunship to the
## side: out past her nose turret and round to the right, one even bend.
static func cart_way(home: Transform3D, k: float) -> Transform3D:
	if k <= 0.0:
		return home
	var last := Transform3D(Basis(Vector3.UP, ShipDecks.CART_TURN), ShipDecks.CART_ASIDE)
	if k >= 1.0:
		return last
	var p0 := home.origin
	var p1 := p0 - home.basis.z * ShipDecks.CART_BENDS.x
	var p2 := last.origin + last.basis.z * ShipDecks.CART_BENDS.y
	var p3 := last.origin
	var u := 1.0 - k
	var at := p0 * u * u * u + p1 * 3.0 * u * u * k + p2 * 3.0 * u * k * k + p3 * k * k * k
	var d := (p1 - p0) * 3.0 * u * u + (p2 - p1) * 6.0 * u * k + (p3 - p2) * 3.0 * k * k
	return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), at)
