class_name HangarBay
extends RefCounted
## The hangar as a building (v0.148). Casper, Dec 23: "The Nu is way too big
## for the hangar, we either need to make the hangar bigger, or make a second
## hangar." So it is one bigger hangar: 36 x 49 m and 17 m to the roof where
## it was 22 x 25 and 12. The walls moved and the pad did not: the crafts, the
## rifle rack and everything the loading scenes are timed to stand where they
## stood (ShipDecks: LAAT_AT, SHUTTLE_AT, RACK_AT).
##
## ShipDecks.build_hangar calls this for the shell and what stands about in
## it. What a scene looks up by name is made there, not here.
##
## The renderer lights a mesh with eight lamps at the most, so nothing here
## is one long piece: walls, rails and pipes are cut at the ribs.

const BAY := 6.125                   ## from one rib to the next
const EAVES := 12.4                  ## the walls stand straight up to here, then lean in
const RIDGE := 13.6                  ## ...and meet the flat roof this far from the middle
const WALK_Y := 4.4                  ## the catwalks
const WALK_W := 1.7
## The ready locker: a block on the open deck that carries the rifle rack on
## its side to the pad. (The rack used to hang on the port wall, which stood
## right behind it.)
const LOCKER_X := Vector2(-13.7, -11.02)
const LOCKER_Z := Vector2(-15.3, -9.0)
const LOCKER_H := 3.1
## The masts that light the pad, and the alarm beacon on each (the shuttle's
## scene lights them: CineShuttle.stage).
const BEACONS := [Vector3(-10.5, 6.3, -9.5), Vector3(10.5, 6.3, -0.95)]
const MASTS := [Vector3(-11.45, LOCKER_H, -9.5), Vector3(11.45, 0.0, -0.95)]      # (the second between the two fighters: FlightDeck)
## Flight control, on the port catwalk.
const BOOTH_Z := Vector2(-3.1, 8.6)
const BOOTH_X := -14.9
## The projector in the deck that the crafts are swapped with (CraftSwap): a
## ring wide enough for the shuttle, its corners cut.
const RING := Rect2(-8.9, -13.3, 17.8, 22.0)
const RING_CUT := 2.6

## What's painted on the back wall (tools/hangar_mark.py): each part's place
## [middle, how wide, from, to on the sheet], how high the sheet is, and how the
## plates under it lie: [height over its middle, depth from ShipDecks.HG_BACK]
## (a hair off).
const MARK_PARTS := [[-1.4, 820.0 / 144.0, 0.0, 820.0 / 2048.0], [9.2, 1224.0 / 144.0, 824.0 / 2048.0, 1.0]]
const MARK_HIGH := 820.0 / 144.0
const MARK_WALL := [[-2.78, -0.28], [-1.6, -0.28], [-1.46, -0.195], [1.8, -0.195], [2.2, -0.28], [2.85, -0.28]]

const HAZARD_SHADER := """
shader_type spatial;
uniform sampler2D wear : source_color, repeat_enable, filter_linear_mipmap;
uniform float wide = 1.1;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float v = (wp.x + wp.y + wp.z) * wide;
	float w = fwidth(v) * 0.75 + 0.01;
	float s = abs(fract(v) - 0.5) * 2.0;
	vec2 uv = abs(wn.y) > 0.5 ? wp.xz : (abs(wn.x) > 0.5 ? wp.zy : wp.xy);
	float worn = texture(wear, uv * 0.6).g;
	vec3 paint = mix(vec3(0.045, 0.05, 0.058), vec3(0.50, 0.335, 0.045), smoothstep(0.5 - w, 0.5 + w, s));
	ALBEDO = paint * (0.55 + 0.6 * worn);
	ROUGHNESS = 0.72;
	METALLIC = 0.1;
}
"""

## The lamps let into the deck from the pad out to the mouth: a light runs
## along them, outward.
const RUNWAY_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float run = fract(wp.z * 0.045 + TIME * 0.42);
	ALBEDO = tint.rgb * (0.35 + 1.5 * exp(-run * 9.0) + 0.5 * smoothstep(0.93, 1.0, run));
}
"""

## The shield across the mouth: next to nothing in the middle, brighter at
## its frame, with a ripple going down it now and then.
const SHIELD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.30, 0.62, 1.0, 1.0);
uniform vec2 size = vec2(28.0, 14.0);
uniform float cut = 3.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = vec2(abs(at.x), at.y);
	float edge = min(min(size.x * 0.5 - p.x, size.y - p.y), p.y);
	edge = min(edge, (size.x * 0.5 + size.y - cut - p.x - p.y) * 0.7071);
	float rim = exp(-max(edge, 0.0) * 1.7) * 0.34 + exp(-max(edge, 0.0) * 7.0) * 0.5;
	float lines = 0.5 + 0.5 * sin(at.y * 26.0);
	float roll = smoothstep(0.10, 0.0, abs(fract(at.y * 0.07 + TIME * 0.05 + 0.015 * sin(at.x * 0.9 + TIME)) - 0.5));
	ALBEDO = tint.rgb * (0.022 + rim + 0.012 * lines + 0.035 * roll);
}
"""

static var _own := {}


static func hazard() -> Material:
	if not _own.has("hazard"):
		var m := ShaderMaterial.new()
		m.shader = RoomScreens._shader("hazard", HAZARD_SHADER)
		m.set_shader_parameter("wear", load(ShipKit.SKIN + "paint_albedo.jpg"))
		_own.hazard = m
	return _own.hazard


## A long thing down the length of the bay, cut at the ribs.
static func _run(root: Node3D, w: float, h: float, x: float, y: float, z0: float, z1: float, mat: Material) -> void:
	var n := maxi(1, roundi((z1 - z0) / BAY))
	var l := (z1 - z0) / n
	for i in n:
		RoomDressing._box(root, Vector3(w, h, l), Vector3(x, y, z0 + l * (i + 0.5)), mat)


## The ribs' places down the bay.
static func ribs() -> Array:
	return range(1, 8).map(func(k): return ShipDecks.HG_FRONT + BAY * float(k))


## Everything that holds the place up: walls with their ribs and catwalks,
## the leaning eaves, the roof with its girders, and the mouth.
static func shell(root: Node3D, info: Dictionary) -> void:
	var W := ShipDecks.HG_HALF_W
	var F := ShipDecks.HG_FRONT
	var B := ShipDecks.HG_BACK
	var H := ShipDecks.HG_H
	var slab := Models.mat(Color("1b222c"), 0.55, 0.6)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var steel := Models.mat(Color("5d6977"), 0.4, 0.5)
	var blue := RoomDressing._emit(RoomDressing.BLUE, 0.9)
	var amber := RoomDressing._emit(RoomDressing.ORANGE, 0.7)
	var white := RoomDressing._emit(Color("e8f0ff"), 1.4)
	var kit := ShipKit.ready()
	# ---- the slabs behind it all, which are what stops the light
	RoomDressing._box(root, Vector3(W * 2.0 + 0.4, 0.2, B - F + 0.4), Vector3(0, H + 0.1, (B + F) / 2.0), Models.mat(Color("0c1015"), 0.5, 0.6))
	for sx in [-1.0, 1.0]:
		_run(root, 0.3, EAVES + 0.2, sx * (W + 0.15), EAVES / 2.0, F, B, slab)
		var lean := _eaves(root, sx)
		_run(lean, 6.6, 0.2, 0.0, 0.14 if sx < 0.0 else -0.14, F, B, slab)
		if not kit:
			continue
		# ---- the walls' own panels: a band at the deck, cables over the
		# catwalk, plates above those, and the plates of the eaves
		var a := Vector3(sx * W, 0, F + 0.3)
		var b := Vector3(sx * W, 0, B - 0.15)
		var inward := Vector3(-sx, 0, 0)
		ShipKit.wall(root, "WallBand_Straight", a, b, inward, "hangar", 4.3, 4.1)
		ShipKit.tops(root, "TopCables_Straight", a, b, inward, "hangar", 4.5, 8.4, 4.1)
		ShipKit.wall(root, "WallAstra_Straight_Flat", a + Vector3(0, 8.4, 0), b + Vector3(0, 8.4, 0), inward, "hangar", EAVES - 8.4, 6.1)
		ShipKit.deck(lean, "Platform_DarkPlates", Vector2(-3.18, F), Vector2(3.18, B), 0.0, "ceil_dark", 6.2, sx < 0.0)
	# ---- the ribs: a post, a strut up the eaves, a girder over
	for z: float in ribs():
		for sx in [-1.0, 1.0]:
			RoomDressing._box(root, Vector3(0.66, EAVES, 0.8), Vector3(sx * (W - 0.2), EAVES / 2.0, z), trim)
			RoomDressing._box(root, Vector3(0.86, 1.1, 1.06), Vector3(sx * (W - 0.24), 0.55, z), dark)
			RoomDressing._box(root, Vector3(0.05, 1.7, 0.26), Vector3(sx * (W - 0.56), 2.3, z), blue)
			RoomDressing._box(root, Vector3(0.05, 2.6, 0.16), Vector3(sx * (W - 0.56), 8.6, z), white)
			var lean := _eaves(root, sx)
			RoomDressing._box(lean, Vector3(6.5, 0.7, 0.8), Vector3(0, -0.34 if sx < 0.0 else 0.34, z), trim)
			RoomDressing._box(root, Vector3(RIDGE + 0.3, 0.7, 0.7), Vector3(sx * (RIDGE + 0.3) / 2.0, H - 0.35, z), trim)
			for x in [4.4, 10.2]:
				RoomDressing._box(root, Vector3(2.6, 0.05, 1.0), Vector3(sx * x, H - 0.73, z), white)
	if kit:
		ShipKit.deck(root, "Platform_DarkPlates", Vector2(-RIDGE, F), Vector2(RIDGE, B), H - 0.01, "ceil_dark", 6.2, true)
	# ---- the catwalks, a rail and a line of light on each
	for sx in [-1.0, 1.0]:
		var x: float = sx * (W - WALK_W / 2.0)
		var edge: float = sx * (W - WALK_W)
		_run(root, WALK_W, 0.12, x, WALK_Y, F + 0.5, B - 0.5, dark)
		_run(root, 0.03, 0.03, edge, WALK_Y - 0.08, F + 0.6, B - 0.6, amber)
		for e in ([[F + 0.5, BOOTH_Z.x], [BOOTH_Z.y, B - 0.5]] if sx < 0.0 else _between(F + 0.5, B - 0.5)):
			_run(root, 0.06, 0.06, edge + sx * 0.04, WALK_Y + 1.05, e[0], e[1], trim)
			_run(root, 0.04, 0.04, edge + sx * 0.04, WALK_Y + 0.55, e[0], e[1], trim)
			var n := maxi(1, roundi((float(e[1]) - float(e[0])) / 2.04))
			for i in n + 1:
				RoomDressing._box(root, Vector3(0.05, 1.05, 0.05), Vector3(edge + sx * 0.04, WALK_Y + 0.55, lerpf(e[0], e[1], float(i) / n)), trim)
		for z: float in ribs():
			RoomDressing._box(root, Vector3(WALK_W - 0.3, 0.16, 0.3), Vector3(x, WALK_Y - 0.14, z), trim)
		# Ducts along the eaves, a thick one and a thin one.
		for e in [[W - 0.75, 10.9, 0.42, "6d7278"], [W - 0.5, 9.85, 0.2, "7a4430"]]:
			for i in 8:
				var duct := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = float(e[2])
				cm.bottom_radius = float(e[2])
				cm.height = BAY
				cm.radial_segments = 20
				cm.rings = 0
				duct.mesh = cm
				duct.material_override = ShipKit.dressed(Models.mat(Color(String(e[3])), 0.4, 0.5))
				duct.rotation.x = PI / 2.0
				duct.position = Vector3(sx * float(e[0]), float(e[1]), F + BAY * (float(i) + 0.5))
				root.add_child(duct)
	# ---- the crane: two rails down the roof and a bridge across them, parked
	# behind the pad
	for sx in [-1.0, 1.0]:
		_run(root, 0.34, 0.5, sx * 9.4, H - 1.0, F + 1.5, B - 0.8, steel)
	var crane := Node3D.new()
	crane.position = Vector3(0, H - 1.45, 11.9)
	root.add_child(crane)
	for dz in [-0.55, 0.55]:
		RoomDressing._box(crane, Vector3(19.4, 0.5, 0.22), Vector3(0, 0, dz), Models.mat(Color("a8842a"), 0.2, 0.6))
	for sx in [-1.0, 1.0]:
		RoomDressing._box(crane, Vector3(0.7, 0.44, 1.9), Vector3(sx * 9.4, 0.2, 0), dark)
	RoomDressing._box(crane, Vector3(1.5, 0.6, 1.5), Vector3(-5.2, -0.1, 0), dark)
	RoomDressing._box(crane, Vector3(1.54, 0.12, 1.54), Vector3(-5.2, 0.14, 0), hazard())
	for dx in [-0.16, 0.16]:
		RoomDressing._box(crane, Vector3(0.03, 3.2, 0.03), Vector3(-5.2 + dx, -2.0, 0), dark)
	RoomDressing._box(crane, Vector3(0.5, 0.46, 0.3), Vector3(-5.2, -3.7, 0), Models.mat(Color("a8842a"), 0.2, 0.6))
	RoomDressing._box(crane, Vector3(0.09, 0.4, 0.09), Vector3(-5.2, -4.1, 0), steel)
	_mouth(root, slab, trim, dark)


## The starboard rail, open where the fighters' deck goes off it.
static func _between(z0: float, z1: float) -> Array:
	var cuts := FlightDeck.GAPS.duplicate()
	cuts.sort_custom(func(a: Vector2, b: Vector2): return a.x < b.x)
	var out := []
	for g: Vector2 in cuts:
		out.append([z0, g.x])
		z0 = g.y
	out.append([z0, z1])
	return out


## A frame lying in the leaning eaves of one side: x up the slope, z down the
## bay. The room is under it on the port side (sx -1), over it to starboard.
static func _eaves(root: Node3D, sx: float) -> Node3D:
	var called := "Eaves%s" % ("Port" if sx < 0.0 else "Starboard")
	var n: Node3D = root.get_node_or_null(called)
	if n == null:
		n = Node3D.new()
		n.name = called
		var up := Vector3(-sx * (ShipDecks.HG_HALF_W - RIDGE), ShipDecks.HG_H - EAVES, 0).normalized()
		n.transform = Transform3D(Basis(up, Vector3.BACK.cross(up), Vector3.BACK), Vector3(sx * (ShipDecks.HG_HALF_W + RIDGE) / 2.0, (ShipDecks.HG_H + EAVES) / 2.0, 0))
		root.add_child(n)
	return n


## The mouth: the front wall round an opening with its top corners cut, a
## striped frame, lamps down its edge, and the shield.
static func _mouth(root: Node3D, slab: Material, trim: Material, dark: Material) -> void:
	var W := ShipDecks.HG_HALF_W
	var F := ShipDecks.HG_FRONT
	var H := ShipDecks.HG_H
	var w := ShipDecks.MOUTH_W / 2.0
	var h := ShipDecks.MOUTH_H
	var c := ShipDecks.MOUTH_CUT
	var line := RoomDressing._emit(RoomDressing.BLUE, 1.6)
	var side := W - w
	var kit := ShipKit.ready()
	RoomDressing._box(root, Vector3(w * 2.0 + 0.6, H - h, 0.6), Vector3(0, (H + h) / 2.0, F), slab)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(side + 0.3, H, 0.6), Vector3(sx * (w + side / 2.0 + 0.15), H / 2.0, F), slab)
		# The cut corner: a wedge, and a beam along its edge.
		var wedge := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(c, c, 0.6)
		pm.left_to_right = 0.0 if sx < 0.0 else 1.0
		wedge.mesh = pm
		wedge.material_override = slab
		wedge.position = Vector3(sx * (w - c / 2.0), h - c / 2.0, F)
		wedge.rotation.x = PI
		root.add_child(wedge)
		var beam := Node3D.new()
		beam.position = Vector3(sx * (w - c / 2.0), h - c / 2.0, F)
		beam.rotation.z = sx * PI / 4.0
		root.add_child(beam)
		RoomDressing._box(beam, Vector3(0.55, c * 1.42 + 0.4, 0.95), Vector3(sx * 0.27, 0, 0.1), hazard())
		RoomDressing._box(beam, Vector3(0.07, c * 1.42 - 0.1, 0.09), Vector3(sx * -0.04, 0, 0.3), line)
		# Its upright, striped at a man's height and up to the cut. (5 mm proud
		# of the wall's own edge, like the beam and the lintel: in one plane
		# with it the stripes would flicker.)
		RoomDressing._box(root, Vector3(0.6, h - c, 0.95), Vector3(sx * (w + 0.295), (h - c) / 2.0, F + 0.1), hazard())
		RoomDressing._box(root, Vector3(0.07, h - c - 0.3, 0.09), Vector3(sx * (w - 0.04), (h - c) / 2.0, F + 0.3), line)
		RoomDressing._box(root, Vector3(1.3, 1.4, 1.5), Vector3(sx * (w + 0.75), 0.7, F + 0.3), dark)
		if kit:
			var a := Vector3(sx * (w + 0.6), 0, F + 0.3)
			var b := Vector3(sx * W, 0, F + 0.3)
			ShipKit.wall(root, "WallBand_Straight", a, b, Vector3.BACK, "hangar", 4.3, 4.1)
			ShipKit.tops(root, "TopCables_Straight", a, b, Vector3.BACK, "hangar", 4.5, 8.4, 4.1)
			ShipKit.wall(root, "WallAstra_Straight_Flat", a + Vector3(0, 8.4, 0), b + Vector3(0, 8.4, 0), Vector3.BACK, "hangar", 4.6, 4.1)
	RoomDressing._box(root, Vector3((w - c) * 2.0, 0.6, 0.95), Vector3(0, h + 0.295, F + 0.1), hazard())
	RoomDressing._box(root, Vector3((w - c) * 2.0 - 0.2, 0.07, 0.09), Vector3(0, h - 0.04, F + 0.3), line)
	if kit:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(-w, h + 0.6, F + 0.3), Vector3(w, h + 0.6, F + 0.3), Vector3.BACK, "hangar", H - h - 0.6, 5.6)
	RoomDressing._box(root, Vector3(w * 2.0, 0.05, 0.9), Vector3(0, 0.0, F + 0.35), hazard())
	# The shield, cut like the mouth it fills.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(w, h - c, 0), Vector3(w - c, h, 0), Vector3(-w + c, h, 0), Vector3(-w, h - c, 0)]
	for i in range(1, rim.size() - 1):
		for p in [rim[0], rim[i + 1], rim[i]]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(p)
	var shield := MeshInstance3D.new()
	shield.name = "Shield"
	shield.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = RoomScreens._shader("hangar_shield", SHIELD_SHADER)
	sm.set_shader_parameter("size", Vector2(w * 2.0, h))
	sm.set_shader_parameter("cut", c)
	shield.material_override = sm
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shield.position = Vector3(0, 0, F + 0.05)
	root.add_child(shield)
	# The deck runs out past it a little, with its edge lights.
	for k in 13:
		RoomDressing._box(root, Vector3(0.3, 0.04, 0.3), Vector3(-w + 1.0 + k * (w * 2.0 - 2.0) / 12.0, 0.02, F - 1.6), RoomDressing._emit(Color("ffcf6a"), 1.4))


## The way out marked on the deck: lamps either side from the pad to the
## mouth, a broken line between them, arrows, and the ring round the pad.
static func markings(root: Node3D) -> void:
	var F := ShipDecks.HG_FRONT
	var paint := Models.mat(Color("c9a227"), 0.2, 0.7)
	var pale := Models.mat(Color("aeb8c4"), 0.1, 0.8)
	var lamp := ShaderMaterial.new()
	lamp.shader = RoomScreens._shader("hangar_runway", RUNWAY_SHADER)
	var from := RING.position.y - 1.0
	for sx in [-1.0, 1.0]:
		_run(root, 0.14, 0.012, sx * 8.9, 0.006, F + 1.4, from, paint)
		var n := 9
		for i in n:
			var z := lerpf(from - 0.6, F + 2.2, float(i) / (n - 1))
			RoomDressing._box(root, Vector3(0.44, 0.03, 0.7), Vector3(sx * 8.3, 0.008, z), Models.mat(Color("20262e"), 0.4, 0.5))
			var glass := RoomDressing._box(root, Vector3(0.2, 0.02, 0.42), Vector3(sx * 8.3, 0.02, z), lamp)
			glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 5:
		var z := lerpf(from - 1.4, F + 4.0, float(i) / 4.0)
		for sx in [-1.0, 1.0]:
			# (an arrow to the mouth: two strokes)
			var s := RoomDressing._box(root, Vector3(0.24, 0.012, 1.9), Vector3(sx * 0.62, 0.006, z), pale)
			s.rotation.y = -sx * -0.72
	# The ring: a painted line outside, and lit glass let into the deck inside
	# it (CraftSwap turns that up).
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = RoomDressing.BLUE * 0.55
	var ring := Node3D.new()
	ring.name = "SwapRing"
	ring.set_meta("glow", glow)
	root.add_child(ring)
	var pts := ring_points(0.0)
	var outer := ring_points(0.42)
	for i in pts.size():
		_stroke(ring, outer[i], outer[(i + 1) % outer.size()], 0.16, 0.012, paint, 0.0)
		_stroke(ring, pts[i], pts[(i + 1) % pts.size()], 0.24, 0.02, Models.mat(Color("20262e"), 0.4, 0.5), 0.0)
		_stroke(ring, pts[i], pts[(i + 1) % pts.size()], 0.09, 0.03, glow, 0.28)


## The ring's corners, `out` metres outside it.
static func ring_points(out: float) -> Array:
	var r := RING.grow(out)
	var c := RING_CUT + out * 0.586
	return [Vector2(r.position.x + c, r.position.y), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y - c),
		Vector2(r.end.x - c, r.end.y), Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), Vector2(r.position.x, r.position.y + c)]


## A line on the deck from a to b, in lengths no longer than a bay.
static func _stroke(root: Node3D, a: Vector2, b: Vector2, wide: float, high: float, mat: Material, short: float) -> void:
	var l := a.distance_to(b) - short
	var d := a.direction_to(b)
	var n := maxi(1, ceili(l / 7.0))
	for i in n:
		var at := a + d * (short / 2.0 + l * (i + 0.5) / n)
		var m := RoomDressing._box(root, Vector3(wide, high, l / n), Vector3(at.x, high / 2.0, at.y), mat)
		m.rotation.y = atan2(d.x, d.y)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The ready locker behind the rifle rack, and the masts that light the pad.
static func locker(root: Node3D, info: Dictionary) -> void:
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var body := Models.mat(Color("46525f"), 0.35, 0.55)
	var mid := Vector3((LOCKER_X.x + LOCKER_X.y) / 2.0, 0, (LOCKER_Z.x + LOCKER_Z.y) / 2.0)
	var size := Vector3(LOCKER_X.y - LOCKER_X.x, LOCKER_H, LOCKER_Z.y - LOCKER_Z.x)
	RoomDressing._box(root, size, mid + Vector3(0, LOCKER_H / 2.0, 0), body)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, mid), Vector3(size.x + 0.1, 0, size.z + 0.1))
	# (The rifles on its front stick out of it.)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(ShipDecks.RACK_AT.x - 0.06, 0, ShipDecks.RACK_AT.z)), Vector3(0.4, 0, 3.6))
	RoomDressing._box(root, Vector3(size.x + 0.16, 0.2, size.z + 0.16), mid + Vector3(0, LOCKER_H + 0.05, 0), trim)
	RoomDressing._box(root, Vector3(size.x + 0.1, 0.16, size.z + 0.1), mid + Vector3(0, 0.08, 0), dark)
	# Plates on the three sides without the rack, striped posts at the ends of
	# the one with it.
	if ShipKit.ready():
		for e in [[Vector3(LOCKER_X.x, 0.1, LOCKER_Z.x), Vector3(LOCKER_X.x, 0.1, LOCKER_Z.y), Vector3.LEFT],
				[Vector3(LOCKER_X.x, 0.1, LOCKER_Z.x), Vector3(LOCKER_X.y, 0.1, LOCKER_Z.x), Vector3.FORWARD],
				[Vector3(LOCKER_X.x, 0.1, LOCKER_Z.y), Vector3(LOCKER_X.y, 0.1, LOCKER_Z.y), Vector3.BACK]]:
			ShipKit.wall(root, "WallAstra_Straight_Flat", e[0], e[1], e[2], "hangar", LOCKER_H - 0.15, 3.2)
	for z in [LOCKER_Z.x + 0.14, LOCKER_Z.y - 0.14]:
		RoomDressing._box(root, Vector3(0.12, LOCKER_H - 0.2, 0.28), Vector3(LOCKER_X.y + 0.02, LOCKER_H / 2.0, z), hazard())
	# On top: the air plant, and a rail of lamps over the rack.
	if ShipKit.ready():
		# (Made for a ceiling: turned over, it stands on the roof.)
		ShipKit.put(root, "Prop_Vent_Big", Vector3(mid.x - 0.2, LOCKER_H + 0.15, mid.z - 1.3), PI / 2.0, Vector3.ONE, "hangar").rotate_object_local(Vector3.RIGHT, PI)
	RoomDressing._box(root, Vector3(1.3, 0.55, 1.7), Vector3(mid.x - 0.25, LOCKER_H + 0.42, mid.z + 0.8), Models.mat(Color("6d7783"), 0.35, 0.5))
	for i in MASTS.size():
		_mast(root, info, MASTS[i], BEACONS[i])


## A mast with two work lamps turned on the pad and the alarm's beacon on an
## arm (dark until the alarm: the shuttle's scene lights its own there).
static func _mast(root: Node3D, info: Dictionary, foot: Vector3, beacon: Vector3) -> void:
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var steel := Models.mat(Color("5d6977"), 0.4, 0.5)
	var top := 9.2
	RoomDressing._box(root, Vector3(0.7, 0.3, 0.7), foot + Vector3(0, 0.15, 0), dark)
	RoomDressing._box(root, Vector3(0.26, top - foot.y, 0.26), Vector3(foot.x, (top + foot.y) / 2.0, foot.z), steel)
	if foot.y < 0.1:
		RoomDressing._box(root, Vector3(0.5, 1.3, 0.5), foot + Vector3(0, 0.65, 0), hazard())
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, foot), Vector3(0.75, 0, 0.75))
	var side := signf(foot.x)
	# The arm, and the beacon's red glass at the end of it.
	var reach := absf(foot.x - beacon.x)
	RoomDressing._box(root, Vector3(reach, 0.08, 0.1), Vector3((foot.x + beacon.x) / 2.0, beacon.y - 0.17, foot.z), trim)
	RoomDressing._box(root, Vector3(0.34, 0.08, 0.34), Vector3(beacon.x, beacon.y - 0.16, beacon.z), dark)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 0.15
	cm.height = 0.23
	cm.radial_segments = 20
	cap.mesh = cm
	cap.material_override = ShipKit.dressed(Models.mat(Color("7a1a12"), 0.1, 0.35))
	cap.position = beacon
	root.add_child(cap)
	# Two lamps on a crossbar, tipped down at the pad.
	RoomDressing._box(root, Vector3(0.12, 0.12, 2.0), Vector3(foot.x - side * 0.16, top - 0.2, foot.z), trim)
	for dz in [-0.66, 0.66]:
		var h := Node3D.new()
		h.position = Vector3(foot.x - side * 0.4, top - 0.15, foot.z + dz)
		h.basis = Basis.looking_at(Vector3(-side, -0.75, 0.0), Vector3.UP)
		root.add_child(h)
		RoomDressing._box(h, Vector3(0.86, 0.6, 0.3), Vector3.ZERO, dark)
		RoomDressing._box(h, Vector3(0.74, 0.48, 0.03), Vector3(0, 0, -0.16), RoomDressing._emit(Color("fff1d8"), 1.7))


## Flight control: a glazed room hung on the port catwalk, over the pad.
static func booth(root: Node3D) -> void:
	var W := ShipDecks.HG_HALF_W
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var pale := Models.mat(Color("56636f"), 0.35, 0.55)
	var z0 := BOOTH_Z.x
	var z1 := BOOTH_Z.y
	var mz := (z0 + z1) / 2.0
	var y0 := WALK_Y - 0.1
	var y1 := WALK_Y + 3.1
	var deep := W + BOOTH_X         # from the wall to its glass
	var mx := (-W + BOOTH_X) / 2.0
	for y in [y0, y1]:
		_run(root, deep, 0.24, mx, y, z0, z1, dark)
	_run(root, deep + 0.2, 0.1, mx + 0.1, y1 + 0.17, z0 - 0.1, z1 + 0.1, trim)
	_run(root, 0.05, 0.05, BOOTH_X + 0.02, y0 - 0.02, z0, z1, RoomDressing._emit(RoomDressing.ORANGE, 0.9))
	# The sill all round, plates under the glass.
	_run(root, 0.18, 0.95, BOOTH_X - 0.09, y0 + 0.58, z0, z1, pale)
	for z in [z0, z1]:
		RoomDressing._box(root, Vector3(deep, 3.0, 0.16), Vector3(mx, y0 + 1.6, z), pale)
	# Mullions, and the glass between them, leaning out at the top.
	var n := 5
	for i in n + 1:
		RoomDressing._box(root, Vector3(0.14, 2.1, 0.14), Vector3(BOOTH_X - 0.07, y0 + 2.05, lerpf(z0 + 0.08, z1 - 0.08, float(i) / n)), trim)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.45, 0.68, 0.85, 0.10)
	glass.metallic = 0.5
	glass.roughness = 0.08
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pane := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(z1 - z0, 2.1)
	pane.mesh = qm
	pane.material_override = glass
	pane.position = Vector3(BOOTH_X - 0.05, y0 + 2.05, mz)
	pane.rotation.y = PI / 2.0
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)
	# Inside: a desk along the glass, readouts on the wall behind, a lit
	# ceiling.
	_run(root, 0.62, 0.08, BOOTH_X - 0.6, y0 + 1.06, z0 + 0.4, z1 - 0.4, dark)
	for i in 4:
		var z := lerpf(z0 + 1.5, z1 - 1.5, float(i) / 3.0)
		var scr := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.1, 1.15)
		scr.mesh = q
		scr.material_override = RoomScreens.screen_material([1, 4, 3, 1][i], [RoomDressing.BLUE, RoomDressing.ORANGE, RoomDressing.BLUE, Color("6fe39a")][i], 51.0 + i * 3.0, 1.83)
		scr.position = Vector3(-W + 0.55, y0 + 2.0, z)
		scr.rotation.y = PI / 2.0
		root.add_child(scr)
		RoomDressing._box(root, Vector3(0.06, 1.27, 2.22), Vector3(-W + 0.5, y0 + 2.0, z), dark)
		RoomDressing._box(root, Vector3(0.5, 0.05, 1.9), Vector3(mx, y1 - 0.15, z), RoomDressing._emit(Color("ffe6c4"), 1.3))
		# (the monitor on the desk has its back to the bay)
		RoomDressing._box(root, Vector3(0.05, 0.34, 0.5), Vector3(BOOTH_X - 0.62, y0 + 1.3, z), dark)
	ShipKit.lamp(root, Vector3(mx, y0 + 2.6, mz), Color("ffe0b8"), 1.5, 7.0, false)
	# Its name, on the lip over the glass.
	var word := Label3D.new()
	word.text = "FLIGHT CONTROL"
	word.font_size = 96
	word.pixel_size = 0.0046
	word.outline_size = 0
	word.modulate = Color("ffdca0")
	word.position = Vector3(BOOTH_X + 0.24, y1 + 0.02, mz)
	word.rotation.y = PI / 2.0
	root.add_child(word)
	# Brackets down to the wall.
	for z in [z0 + 1.2, mz, z1 - 1.2]:
		var b := RoomDressing._box(root, Vector3(3.4, 0.22, 0.24), Vector3(-W + 1.35, y0 - 1.05, z), trim)
		b.rotation.z = 0.72


## The back wall: a freight lift's door to the right, the Republic's mark and
## the bay's number over it all.
static func back_wall(root: Node3D, info: Dictionary) -> void:
	var W := ShipDecks.HG_HALF_W
	var z := ShipDecks.HG_BACK - 0.16
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var leaf := Models.mat(Color("5a6673"), 0.35, 0.5)
	# The freight lift: two leaves that never open, in a striped frame.
	var dx := 12.6
	var dw := 6.0
	var dh := 5.6
	RoomDressing._box(root, Vector3(dw + 1.2, dh + 0.6, 0.3), Vector3(dx, (dh + 0.6) / 2.0, z - 0.12), dark)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.42, dh + 0.4, 0.5), Vector3(dx + sx * (dw / 2.0 + 0.3), (dh + 0.4) / 2.0, z - 0.2), hazard())
		RoomDressing._box(root, Vector3(dw / 2.0 - 0.03, dh, 0.2), Vector3(dx + sx * dw / 4.0, dh / 2.0, z - 0.24), leaf)
		for k in 4:
			RoomDressing._box(root, Vector3(dw / 2.0 - 0.5, 0.2, 0.1), Vector3(dx + sx * dw / 4.0, 0.8 + k * 1.3, z - 0.37), trim)
		RoomDressing._box(root, Vector3(0.12, dh - 0.2, 0.06), Vector3(dx + sx * 0.12, dh / 2.0, z - 0.36), hazard())
	RoomDressing._box(root, Vector3(dw + 1.2, 0.5, 0.56), Vector3(dx, dh + 0.55, z - 0.22), trim)
	RoomDressing._box(root, Vector3(dw * 0.6, 0.06, 0.06), Vector3(dx, dh + 0.36, z - 0.52), RoomDressing._emit(RoomDressing.ORANGE, 1.1))
	ShipKit.board(root, "Board12", "FREIGHT LIFT", Vector3(dx, dh + 1.2, z - 0.14), 0.0, Color("ffc85a"), 2.0)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(dx, 0, z - 0.2)), Vector3(dw + 1.4, 0, 0.7))
	# The mark and the ship's name, in old paint on the plates high over the doors.
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/ship/hangar_mark.png")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.85
	var mark := MeshInstance3D.new()
	mark.mesh = _painted(MARK_PARTS, MARK_HIGH, MARK_WALL)
	mark.material_override = paint
	mark.position = Vector3(0, 10.2, ShipDecks.HG_BACK)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mark)


## Parts of a sheet this high side by side on a wall that faces -z, following its
## bends: `wall` has [height over the sheet's middle, depth] from the bottom up.
static func _painted(parts: Array, high: float, wall: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var x := float(part[1]) / 2.0
		for i in wall.size() - 1:
			var a: Array = wall[i]
			var b: Array = wall[i + 1]
			st.set_normal(Vector3(0, float(b[1]) - float(a[1]), float(a[0]) - float(b[0])).normalized())
			for c in [[x, a], [x, b], [-x, b], [x, a], [-x, b], [-x, a]]:
				var at := Vector3(float(part[0]) + float(c[0]), float(c[1][0]), float(c[1][1]))
				# (seen from in front, left is +x)
				st.set_uv(Vector2(lerpf(part[2], part[3], 0.5 - float(c[0]) / float(part[1])), 0.5 - at.y / high))
				st.add_vertex(at)
	return st.commit()


## What stands about: cargo down the sides, a workshop aft on the port side,
## fuel to starboard. [file, or file/piece; where, turn, scale, tint]
static func stores(root: Node3D, info: Dictionary) -> void:
	var put := func(called: String, at: Vector3, yaw: float, scale: float, tint: Color) -> void:
		var n := FieldProps.model(called.get_slice("/", 0), called.get_slice("/", 1) if called.contains("/") else "", tint)
		if n == null:
			return
		root.add_child(n)
		n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * scale), at)
		if at.y < 0.1:
			var s := EnvProps.size_of(n) * scale
			RoomDressing._solid(info, Transform3D(Basis(Vector3.UP, yaw), at), Vector3(s.x + 0.1, 0, s.z + 0.1))
	var grey := Color(0.78, 0.84, 0.92)
	var rust := Color(0.95, 0.62, 0.5)
	for e in [["full_container", Vector3(-15.0, 0, -29.6), PI / 2.0, 1.25, grey], ["full_container", Vector3(-15.0, 0, -23.4), PI / 2.0 + 0.04, 1.25, rust],
			["full_container_short", Vector3(15.2, 0, -30.2), -PI / 2.0, 1.25, grey],
			["full_fuel_tank", Vector3(15.2, 0, -18.6), PI / 2.0, 1.2, grey], ["full_generator", Vector3(15.6, 0, -13.4), -PI / 2.0, 1.1, grey],
			["half_drums", Vector3(15.8, 0, -23.2), -PI / 2.0, 1.0, grey], ["half_cargo_crate", Vector3(13.0, 0, -26.6), 0.3, 1.1, grey],
			# (the workshop, under flight control)
			["workshop/StoreCart", Vector3(-16.4, 0, -0.9), PI / 2.0, 1.15, grey], ["workshop/StoreCart", Vector3(-16.4, 0, 0.95), PI / 2.0 + 0.06, 1.15, rust],
			["camp/MapDesk", Vector3(-16.2, 0, 3.4), PI / 2.0, 1.0, grey], ["workshop/ToolCart", Vector3(-13.9, 0, 5.1), 0.5, 1.0, grey],
			["workshop/Compressor", Vector3(-16.4, 0, 5.6), 0.1, 1.2, rust], ["workshop/GasCart", Vector3(-16.3, 0, 7.4), PI / 2.0 - 0.2, 1.1, grey],
			["workshop/HandTruck", Vector3(-14.6, 0, 13.6), PI + 0.3, 1.1, grey], ["full_crate_stack", Vector3(-16.1, 0, 11.4), PI / 2.0, 1.0, grey],
			["half_ammo_crates", Vector3(16.7, 0, 4.4), -PI / 2.0, 1.0, grey], ["half_supply_cases", Vector3(16.6, 0, 8.0), -PI / 2.0 + 0.05, 1.05, grey]]:
		put.call(e[0], e[1], e[2], e[3], e[4])


## Pieces made since child `from` of the room, of one paint and in one bay of
## it, made into one mesh: a few hundred less for the renderer to draw. (Not
## the whole length: a mesh is lit by eight lamps at the most.) Leaves alone
## whatever has a name of its own, or is see-through.
static func batch(root: Node3D, from: int) -> void:
	var heaps := {}
	var gone := []
	for i in range(from, root.get_child_count()):
		var top := root.get_child(i) as Node3D
		if top == null or not (String(top.name).begins_with("@") or String(top.name).begins_with("Eaves") or String(top.name).begins_with("Platform")):
			continue
		_gather(top, top.transform, heaps, gone)
	for key in heaps:
		var h: Array = heaps[key]
		if h.size() == 1 and (h[0][0] as MeshInstance3D).mesh.get_surface_count() == 1:
			gone.erase(h[0][0])
			continue
		var st := SurfaceTool.new()
		for e in h:
			st.append_from((e[0] as MeshInstance3D).mesh, e[1], e[2])
		var m := MeshInstance3D.new()
		m.name = "Batch"
		m.mesh = st.commit()
		m.mesh.surface_set_material(0, h[0][3])
		m.cast_shadow = (h[0][0] as MeshInstance3D).cast_shadow
		root.add_child(m)
	for n: MeshInstance3D in gone:
		n.get_parent().remove_child(n)
		n.free()


## The meshes under n that can be put in a heap, by paint and place.
static func _gather(n: Node3D, at: Transform3D, heaps: Dictionary, gone: Array) -> void:
	for c in n.get_children():
		if c is Node3D and not c is Light3D:
			_gather(c, at * (c as Node3D).transform, heaps, gone)
	var mi := n as MeshInstance3D
	if mi == null or mi.mesh == null or not mi.visible or mi.get_child_count() > 0 or at.basis.determinant() < 0.0:
		return
	var mid := at * mi.mesh.get_aabb().get_center()
	var cell := "%d/%d/%d" % [floori((mid.z - ShipDecks.HG_FRONT) / BAY), clampi(floori((mid.x + 6.0) / 12.0), -1, 1), 0 if mid.y < 8.4 else 1]
	var all := []
	for s in mi.mesh.get_surface_count():
		var mat: Material = mi.material_override
		if mat == null:
			mat = mi.get_surface_override_material(s)
		if mat == null:
			mat = mi.mesh.surface_get_material(s)
		if mat == null:
			return
		var paint := str(mat.get_instance_id())
		var std := mat as StandardMaterial3D
		if std != null:
			if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				return
			if std.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and std.albedo_texture == null:
				paint = "lit" + str(std.albedo_color)
		var tinted: bool = mi.mesh is ArrayMesh and ((mi.mesh as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0
		all.append(["%s|%s|%s|%d" % [cell, paint, tinted, mi.cast_shadow], [mi, s, at, mat]])
	for e in all:
		if not heaps.has(e[0]):
			heaps[e[0]] = []
		(heaps[e[0]] as Array).append(e[1])
	gone.append(mi)
