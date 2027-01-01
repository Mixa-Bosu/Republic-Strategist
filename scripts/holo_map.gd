class_name HoloMap
extends Node3D

const GS := preload("res://scripts/game_state.gd")   # for its static helpers
## The holographic galaxy that floats over a holotable. Its origin is the
## middle of the map, at the height of the projection. Regions (Core Worlds,
## Mid Rim, Hutt Space...) are drawn like the Clone Wars star maps, with each
## world tinting the space around it in its owner's colour.

const RADIUS := 1.25                      # metres from centre to the Outer Rim edge
const SCALE := RADIUS / 900.0             # metres per map unit
const MINI_HEIGHT := 0.045
const PLANET_REACH := 22.0             # pixels round a world that still count as a click on it
const SHIP_LENGTH := {"venator": 0.075, "mixoo": 0.028, "frigate": 0.03, "shuttle": 0.02, "dropship": 0.03, "command": 0.085, "droid": 0.04, "transport": 0.03}
const SHIP_ORBIT := {"venator": 0.05, "mixoo": 0.035, "transport": 0.04, "frigate": 0.04, "shuttle": 0.03, "dropship": 0.035, "command": 0.055}
const SHIP_MODELS := {
	"venator": ["res://assets/models/venator.glb", "res://assets/models/venator.gltf"],
	"mixoo": ["res://assets/models/mixoo.glb", "res://assets/models/republic_frigate.glb"],
	"arc170": ["res://assets/models/arc170.glb"],
	"frigate": ["res://assets/models/republic_frigate.glb"],
	"shuttle": ["res://assets/models/ministry_shuttle.glb"],
	"dropship": ["res://assets/models/republic_dropship.glb"],
	"command": ["res://assets/models/inexpugnable.glb"],
	"lucrehulk": ["res://assets/models/lucrehulk.glb"],
	"munificent": ["res://assets/models/munificent.glb"],
	"providence": ["res://assets/models/providence.glb"],
	"vulture": ["res://assets/models/vulture.glb"],
	"recusant": ["res://assets/models/recusant.glb"],
	"trifighter": ["res://assets/models/trifighter.glb"],
	"hyena": ["res://assets/models/hyena.glb"],
	"gunboat": ["res://assets/models/gunboat.glb"],
	"subjugator": ["res://assets/models/subjugator.glb"],
	"gunship": ["res://assets/models/predator.glb"],
	"hutt_cruiser": ["res://assets/models/hutt_cruiser.glb"],
	"ywing": ["res://assets/models/ywing.glb"],
	"vwing": ["res://assets/models/vwing.glb"],
	"v19": ["res://assets/models/v19_torrent.glb"],
	"pirate_frigate": ["res://assets/models/cr120.glb"],
	"corsair": ["res://assets/models/cr120.glb"],
	# Orbital defences ("Star Wars: Package 1" by Daniel, CC BY).
	"platform": ["res://assets/models/platform.glb"],
	"sat": ["res://assets/models/ld12.glb"],
	"mines": ["res://assets/models/mine_laser.glb"],
	"ionmines": ["res://assets/models/mine_ion.glb"],
	"comsat": ["res://assets/models/comsat.glb"],
	"battery": ["res://assets/models/orbital_battery.glb"],
	"ioncannon": ["res://assets/models/ion_cannon.glb"],
	"shieldgen": ["res://assets/models/shield_generator.glb"],
}
const HOLO_BLUE := Color(0.35, 0.75, 1.0)
const TERRITORY_RADIUS := 150.0           # map units each world tints around it

const GALAXY_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform float scale = 0.0014;
uniform float ring_r[7];
uniform vec4 ring_c[7];
uniform vec2 zone_c[5];
uniform vec3 zone_r[5];
uniform vec4 zone_col[5];
uniform float time = 0.0;

varying vec2 p;

void vertex() {
	p = VERTEX.xz / scale;
}

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float d = length(p);
	if (d > 960.0) { discard; }
	vec3 col = vec3(0.0);
	float a = 0.0;
	// Region rings: soft colour bands with a thin edge line.
	vec3 band = ring_c[6].rgb;
	for (int i = 6; i >= 0; i--) {
		if (d < ring_r[i]) { band = ring_c[i].rgb; }
		float edge = abs(d - ring_r[i]);
		a += smoothstep(3.0, 0.0, edge) * 0.10;
	}
	col += band * (0.05 + 0.10 * exp(-d / 260.0));
	// The bright galactic core.
	col += vec3(1.0, 0.6, 0.25) * exp(-d / 70.0) * 0.55;
	// Spiral arms of dust.
	float ang = atan(p.y, p.x);
	float arm = 0.5 + 0.5 * sin(ang * 2.0 - d * 0.009 + 0.6);
	col += mix(vec3(0.25, 0.35, 0.6), vec3(0.6, 0.35, 0.45), d / 900.0) * arm * 0.05 * smoothstep(960.0, 300.0, d);
	// Special zones (Hutt Space, Wild Space...).
	for (int i = 0; i < 5; i++) {
		vec2 q = p - zone_c[i];
		float c = cos(-zone_r[i].z), s = sin(-zone_r[i].z);
		q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
		float e = length(q / zone_r[i].xy);
		if (e < 1.0) { col += zone_col[i].rgb * 0.07; }
		col += zone_col[i].rgb * smoothstep(0.03, 0.0, abs(e - 1.0)) * 0.12;
	}
	// Stars: a few specks per cell, denser towards the core.
	vec2 cell = floor(p / 7.0);
	float h = hash(cell);
	float density = 0.94 - 0.05 * exp(-d / 250.0) - 0.03 * arm;
	if (h > density) {
		vec2 c = (cell + vec2(hash(cell + 3.1), hash(cell + 7.7))) * 7.0;
		float s = smoothstep(1.6, 0.0, length(p - c));
		vec3 sc = mix(vec3(1.0, 0.8, 0.45), mix(vec3(0.5, 0.75, 1.0), vec3(1.0, 0.45, 0.55), hash(cell + 1.3)), smoothstep(80.0, 500.0, d));
		col += sc * s * (0.6 + 0.4 * sin(time * 2.0 + h * 40.0));
	}
	col *= smoothstep(960.0, 880.0, d);
	ALBEDO = col + vec3(0.35, 0.6, 1.0) * a;
}
"""

const BACKING_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float scale = 0.0014;
varying vec2 p;
void vertex() { p = VERTEX.xz / scale; }
void fragment() {
	ALBEDO = vec3(0.0, 0.01, 0.03);
	ALPHA = 0.72 * smoothstep(990.0, 880.0, length(p));
}
"""

const TERRITORY_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec2 pts[48];
uniform vec4 cols[48];
uniform int count = 0;
uniform float radius = 150.0;
uniform float scale = 0.0014;
uniform float time = 0.0;

varying vec2 p;

void vertex() {
	p = VERTEX.xz / scale;
}

void fragment() {
	float d1 = 1e9;
	int i1 = 0;
	for (int i = 0; i < count; i++) {
		float d = distance(p, pts[i]);
		if (d < d1) { d1 = d; i1 = i; }
	}
	vec4 c = cols[i1];
	float d2 = 1e9;
	for (int i = 0; i < count; i++) {
		if (distance(cols[i], c) > 0.01) {
			d2 = min(d2, distance(p, pts[i]));
		}
	}
	float a = 0.0;
	if (d1 < radius && c.a > 0.0) {
		float edge = min((d2 - d1) * 0.5, radius - d1);
		a = 0.13 + 0.03 * sin(time * 1.5 + d1 * 0.05);
		a = max(a, smoothstep(5.0, 0.0, edge) * 0.8);
		a *= c.a;
	}
	ALBEDO = c.rgb;
	ALPHA = a;
}
"""

var selected_planet := ""
var selected_army := {}
var travel_pos = null                 # local position of Mixoo-1 while it flies home

var _time := 0.0
var _planet_nodes := {}               # id -> MeshInstance3D
var names: HoloNames
var _siege_labels := {}               # id -> Label3D
var _tags := {}                       # id -> Label3D: an admiral with a tracking tag is there (Brig.tagged)
var _marker_nodes := {}               # army id -> {"node", "label", "col"}
var _ship_nodes := {}                 # army id -> {"node", "eta"}
var _lanes: MeshInstance3D
var _plans: MeshInstance3D
var _markers: Node3D
var _ships: Node3D
var _territory: MeshInstance3D
var _galaxy: MeshInstance3D
var _select_ring: MeshInstance3D
var _ship_ring: MeshInstance3D       # small flat ring: the world your selected ship is at
var _threat_rings: Array = []
const ORDERS_A := Color("e9b824")     # ships waiting for orders flash gold...
const ORDERS_B := Color("4f9ae8")     # ...and blue


func _ready() -> void:
	_build()


static func to_local_pos(p: Vector2) -> Vector3:
	return Vector3(p.x * SCALE, 0.0, p.y * SCALE)


## Kept for older callers: map units -> position on the map (local).
func map_to_holo(p: Vector2) -> Vector3:
	return to_local_pos(p)


func planet_pos(pid: String) -> Vector3:
	return to_local_pos(Game.planets[pid].pos)


func _build() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(RADIUS * 2.2, RADIUS * 2.2)
	plane.subdivide_width = 0
	# A dark disc under the hologram so the table doesn't shine through.
	var back := MeshInstance3D.new()
	back.mesh = plane
	back.position.y = -0.012
	var bm := ShaderMaterial.new()
	bm.shader = Shader.new()
	bm.shader.code = BACKING_SHADER
	bm.render_priority = 8
	bm.set_shader_parameter("scale", SCALE)
	back.material_override = bm
	add_child(back)

	_galaxy = MeshInstance3D.new()
	_galaxy.mesh = plane
	_galaxy.position.y = -0.008
	var gm := ShaderMaterial.new()
	gm.shader = Shader.new()
	gm.shader.code = GALAXY_SHADER
	gm.render_priority = 9
	gm.set_shader_parameter("scale", SCALE)
	var rr := PackedFloat32Array()
	var rc := PackedVector4Array()
	for r in Galaxy.RINGS:
		rr.append(r.r)
		rc.append(Vector4(r.col.r, r.col.g, r.col.b, 1))
	gm.set_shader_parameter("ring_r", rr)
	gm.set_shader_parameter("ring_c", rc)
	var zc := PackedVector2Array()
	var zr := PackedVector3Array()
	var zcol := PackedVector4Array()
	for z in Galaxy.ZONES:
		zc.append(z.c)
		zr.append(Vector3(z.rx, z.ry, z.rot))
		zcol.append(Vector4(z.col.r, z.col.g, z.col.b, 1))
	gm.set_shader_parameter("zone_c", zc)
	gm.set_shader_parameter("zone_r", zr)
	gm.set_shader_parameter("zone_col", zcol)
	_galaxy.material_override = gm
	add_child(_galaxy)

	_territory = MeshInstance3D.new()
	_territory.mesh = plane
	_territory.position.y = -0.004
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = TERRITORY_SHADER
	sm.render_priority = 10
	sm.set_shader_parameter("radius", TERRITORY_RADIUS)
	sm.set_shader_parameter("scale", SCALE)
	_territory.material_override = sm
	add_child(_territory)

	# Region names, flat on the map like the Clone Wars star charts.
	for i in Galaxy.RINGS.size():
		var r: Dictionary = Galaxy.RINGS[i]
		var inner: float = 0.0 if i == 0 else Galaxy.RINGS[i - 1].r
		var mid: float = (inner + r.r) * 0.5
		_flat_label(r.name.to_upper(), Vector2(-mid * 0.82, -mid * 0.57), 0.0007, Color(0.6, 0.78, 1.0, 0.45))
	for z in Galaxy.ZONES:
		_flat_label(z.name.to_upper(), z.c, 0.0008, Color(z.col.lightened(0.5), 0.55))

	names = HoloNames.new()
	add_child(names)
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		var m := MeshInstance3D.new()
		var station: bool = p.get("kind", "") == "station"
		if station:
			# Space stations: a small spinning diamond.
			var bx := BoxMesh.new()
			bx.size = Vector3(0.011, 0.011, 0.011)
			m.mesh = bx
			m.rotation = Vector3(PI / 4, 0, PI / 4)
		else:
			var s := SphereMesh.new()
			s.radius = 0.009 + p.income / 6000.0
			s.height = s.radius * 2
			s.radial_segments = 16
			s.rings = 8
			m.mesh = s
		m.position = to_local_pos(p.pos)
		add_child(m)
		_planet_nodes[pid] = m
		var info := Galaxy.core_info(pid)
		var cis: bool = pid in Galaxy.cis_core_ids()
		names.add(pid, p.name, m.position, _planet_radius(pid), station, "" if info.is_empty() else ("Separatist core" if cis else "Republic core"), cis)
		_siege_labels[pid] = names.siege(pid)

	_lanes = MeshInstance3D.new()
	_lanes.mesh = ImmediateMesh.new()
	_lanes.material_override = glow(Color.WHITE, 1.0, true)
	add_child(_lanes)
	_plans = MeshInstance3D.new()
	_plans.mesh = ImmediateMesh.new()
	_plans.material_override = glow(Color.WHITE, 1.0, true)
	add_child(_plans)

	_markers = Node3D.new()
	add_child(_markers)
	_ships = Node3D.new()
	add_child(_ships)

	_select_ring = _ring(0.028, 0.033, UITheme.GOLD)
	_ship_ring = _ring(0.02, 0.022, UITheme.GOLD)
	for i in 2:
		_threat_rings.append(_ring(0.034, 0.039, Game.FACTION_COLOR[Game.CIS] if i == 0 else Color("ff5050")))


func _planet_radius(pid: String) -> float:
	var m: MeshInstance3D = _planet_nodes[pid]
	return (m.mesh as SphereMesh).radius if m.mesh is SphereMesh else 0.008


func _ring(inner: float, outer: float, col: Color) -> MeshInstance3D:
	var r := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	r.mesh = t
	r.material_override = glow(col, 1.0)
	r.visible = false
	add_child(r)
	return r


func _flat_label(text: String, pos: Vector2, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.font = UITheme.font(400)
	l.text = text
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.render_priority = 11
	l.rotation_degrees.x = -90
	l.position = to_local_pos(pos) + Vector3(0, 0.001, 0)
	add_child(l)


func refresh() -> void:
	if _territory == null:
		return
	if not selected_army.is_empty() and not selected_army in Game.armies:
		selected_army = {}
	for pid in _planet_nodes:
		var p: Dictionary = Game.planets[pid]
		var col: Color = Game.FACTION_COLOR[p.owner].lerp(HOLO_BLUE, 0.2)
		if p.get("kind", "") == "station":
			col = Color(0.45, 0.9, 1.0)
		_planet_nodes[pid].material_override = glow(col, 0.95)
	update_sieges()

	var pts := PackedVector2Array()
	var cols := PackedVector4Array()
	for pid in Game.planets:
		var p: Dictionary = Game.planets[pid]
		if p.get("kind", "") == "station":
			continue
		pts.append(p.pos)
		var c: Color = Game.FACTION_COLOR[p.owner]
		cols.append(Vector4(c.r, c.g, c.b, 0.0 if p.owner == Game.NEUTRAL else 1.0))
	var sm: ShaderMaterial = _territory.material_override
	sm.set_shader_parameter("pts", pts)
	sm.set_shader_parameter("cols", cols)
	sm.set_shader_parameter("count", pts.size())

	# Hyperlanes: the big trade routes are brighter.
	var im: ImmediateMesh = _lanes.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for l in Galaxy.lanes():
		var c := Color(0.75, 0.88, 1.0, 0.55) if Galaxy.route_of(l[0], l[1]) != "" else Color(HOLO_BLUE, 0.22)
		im.surface_set_color(c)
		im.surface_add_vertex(planet_pos(l[0]))
		im.surface_set_color(c)
		im.surface_add_vertex(planet_pos(l[1]))
	for st in Galaxy.STATIONS:
		if not Game.planets.has(st.id):
			continue
		for end in [st.a, st.b]:
			im.surface_set_color(Color(0.45, 0.9, 1.0, 0.3))
			im.surface_add_vertex(planet_pos(st.id))
			im.surface_set_color(Color(0.45, 0.9, 1.0, 0.3))
			im.surface_add_vertex(planet_pos(end))
	im.surface_end()

	_refresh_plans()
	_refresh_markers()
	_refresh_ships()
	_refresh_tags()

	# A selected ship gets the gold highlight and its world only a small,
	# thin, steady ring, so you can tell the two apart.
	var ship_sel: bool = not selected_army.is_empty() and selected_army.get("planet", "") == selected_planet
	_select_ring.visible = selected_planet != "" and not ship_sel
	_ship_ring.visible = selected_planet != "" and ship_sel
	if selected_planet != "":
		_select_ring.position = planet_pos(selected_planet)
		_ship_ring.position = planet_pos(selected_planet)
		if ship_sel:
			var pr := _planet_radius(selected_planet)
			var t: TorusMesh = _ship_ring.mesh
			t.inner_radius = pr + 0.004
			t.outer_radius = pr + 0.0058
	var op: Dictionary = Game.ai_op
	_threat_rings[0].visible = not op.is_empty()
	_threat_rings[1].visible = not op.is_empty()
	if not op.is_empty():
		_threat_rings[0].position = planet_pos(op.staging)
		_threat_rings[1].position = planet_pos(op.target)


## The admirals you can follow, under the name of the world they're at.
func _refresh_tags() -> void:
	var there := Brig.tagged()
	for pid in _tags.keys():
		if not there.has(pid):
			(_tags[pid] as Node).queue_free()
			_tags.erase(pid)
	for pid in there:
		if not _planet_nodes.has(pid):
			continue
		if not _tags.has(pid):
			var l := (_siege_labels[pid] as Label3D).duplicate() as Label3D
			l.font_size = 22
			l.modulate = UITheme.GOLD
			l.position = Vector3(0, -0.058 if Galaxy.core_info(pid).is_empty() else -0.078, 0)
			_planet_nodes[pid].add_child(l)
			_tags[pid] = l
		(_tags[pid] as Label3D).text = "◉ %s" % there[pid].short


## Flight plans: gold for your fleets, red for Separatist ones.
func _refresh_plans() -> void:
	var im: ImmediateMesh = _plans.mesh
	im.clear_surfaces()
	var any := false
	for a in Game.armies:
		var path: Array = a.get("path", [])
		if path.is_empty():
			continue
		if not any:
			im.surface_begin(Mesh.PRIMITIVE_LINES)
			any = true
		var col := Color(UITheme.GOLD, 0.95) if a.faction == Game.REPUBLIC else Color(1.0, 0.35, 0.35, 0.95)
		var prev := planet_pos(a.planet)
		for pid in path:
			var nxt := planet_pos(pid)
			# Dashed line.
			var steps := maxi(2, int(prev.distance_to(nxt) / 0.02))
			for i in steps:
				if i % 2 == 1:
					continue
				im.surface_set_color(col)
				im.surface_add_vertex(prev.lerp(nxt, float(i) / steps) + Vector3(0, 0.002, 0))
				im.surface_set_color(col)
				im.surface_add_vertex(prev.lerp(nxt, float(i + 1) / steps) + Vector3(0, 0.002, 0))
			prev = nxt
	if any:
		im.surface_end()


## Ground armies (droid garrisons, your garrisons) stand on their planet as
## little holo-figures. Ships and moving fleets are drawn separately.
func _refresh_markers() -> void:
	var seen := {}
	for pid in Game.planets:
		var base := planet_pos(pid)
		var sides := [[Game.REPUBLIC, -1.0], [Game.CIS, 1.0], [Game.HUTT, 1.0]]
		for side in sides:
			var list := []
			for a in Game.armies_at(pid, side[0]):
				if a.get("ship", "") == "":
					list.append(a)
			# Hidden intel: until you scout or buy intel you only see that
			# someone's there, not how many.
			var unknown: bool = side[0] != Game.REPUBLIC and not Game.knows_ground(pid)
			if unknown and list.size() > 1:
				list = list.slice(0, 1)
			for i in list.size():
				var a: Dictionary = list[i]
				seen[a.id] = true
				var col: Color = Game.FACTION_COLOR[side[0]].lerp(Color.WHITE, 0.15)
				if a == selected_army:
					col = UITheme.GOLD
				var target := base + Vector3(side[1] * (0.025 + i * 0.016), 0.0, 0.012)
				var m: Dictionary = _marker_nodes.get(a.id, {})
				if m.is_empty():
					var made := make_mini(col) if a.faction == Game.REPUBLIC else make_droid_mini(col)
					made.position = target
					_markers.add_child(made)
					var n := Label3D.new()
					n.font = UITheme.font(400)
					n.font_size = 24
					n.pixel_size = 0.0008
					n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					n.outline_size = 6
					n.render_priority = 13
					n.position = Vector3(0, MINI_HEIGHT + 0.01, 0)
					made.add_child(n)
					m = {"node": made, "label": n, "col": col}
					_marker_nodes[a.id] = m
				var node: Node3D = m.node
				m.label.text = "?" if unknown else str(Game.army_size(a))
				if m.col != col:
					tint(node, glow(col, 0.85))
					m.col = col
				node.position = node.position.lerp(target, 0.5) if node.position.distance_to(target) < 0.05 else target
	for id in _marker_nodes.keys():
		if not seen.has(id):
			_marker_nodes[id].node.queue_free()
			_marker_nodes.erase(id)


func _ship_kind(a: Dictionary) -> String:
	var kind: String = a.get("ship", "")
	if kind != "":
		return kind
	return "droid" if GS.hostile(a.faction) else "transport"


func _refresh_ships() -> void:
	var seen := {}
	for a in Game.armies:
		var has_ship: bool = a.get("ship", "") != ""
		if not has_ship and not Game.in_transit(a):
			continue
		seen[a.id] = true
		var kind := _ship_kind(a)
		var col: Color
		if a == selected_army:
			col = UITheme.GOLD
		elif GS.hostile(a.faction):
			col = Game.FACTION_COLOR[a.faction].lerp(Color.WHITE, 0.25)
		elif a.get("paint", "") != "":
			col = Color(Game.PAINTS[a.paint].col, 1.0).lightened(0.35)
		else:
			col = Color(1.0, 0.85, 0.65)
		var e: Dictionary = _ship_nodes.get(a.id, {})
		if not e.is_empty() and e.kind != kind:
			e.node.queue_free()
			e = {}
		if e.is_empty():
			var n := make_ship(kind)
			n.position = ship_target(a)
			_ships.add_child(n)
			var eta := Label3D.new()
			eta.font = UITheme.font(400)
			eta.font_size = 24
			eta.pixel_size = 0.0008
			eta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			eta.outline_size = 6
			eta.render_priority = 13
			eta.position = Vector3(0, 0.025, 0)
			n.add_child(eta)
			e = {"node": n, "eta": eta, "kind": kind, "col": Color.BLACK, "mat": null, "flash": false}
			_ship_nodes[a.id] = e
		if e.col != col:
			e.mat = glow(col, 0.95)
			tint(e.node, e.mat)
			e.col = col
			e.eta.material_override = null
		e.eta.text = "%s ▸" % Game.eta_text(a) if Game.in_transit(a) else ""
		e.flash = false
		if a.faction == Game.REPUBLIC:
			if a.get("interdicted", false):
				e.eta.text = "☠ pirates"
			elif Game.needs_orders(a):
				e.eta.text = "? orders"
				e.flash = true   # slowly flashes gold and blue (_process), selected or not
			elif Game.awaiting_orders(a):
				e.eta.text = "◷ waiting"   # told to Wait: it doesn't flash
			elif a.get("stance", "") == "scout":
				e.eta.text = "🔭 %d%%" % Game.intel_level(a.planet)
		if not e.flash:
			e.mat.albedo_color = Color(col, 0.95)
			e.mat.emission = col
		e.eta.modulate = col
	for id in _ship_nodes.keys():
		if not seen.has(id):
			_ship_nodes[id].node.queue_free()
			_ship_nodes.erase(id)


## A ship from assets/models (venator.glb / mixoo.glb), or a simple holo-shape.
static func make_ship(kind: String) -> Node3D:
	var length: float = SHIP_LENGTH.get(kind, 0.035)
	var root := Node3D.new()
	var model := Models.load_model(SHIP_MODELS.get(kind, []))
	if model != null:
		var b := Models.bounds(model, Transform3D.IDENTITY)
		var longest: float = max(b.size.x, b.size.z)
		if longest > 0.0:
			model.scale = Vector3.ONE * (length / longest)
		root.add_child(model)
		return root
	if kind == "venator":
		root.add_child(Models.make_venator(length))
		return root
	match kind:
		"venator", "droid":
			# Arrowhead hull with a bridge tower (droid ships get a ring).
			var hull := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(length * 0.55, length, length * 0.12)
			hull.mesh = pm
			hull.rotation_degrees.x = 90
			root.add_child(hull)
			if kind == "droid":
				var ring := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = length * 0.28
				t.outer_radius = length * 0.38
				ring.mesh = t
				root.add_child(ring)
			else:
				var tower := MeshInstance3D.new()
				var bx := BoxMesh.new()
				bx.size = Vector3(length * 0.12, length * 0.1, length * 0.08)
				tower.mesh = bx
				tower.position = Vector3(0, length * 0.08, -length * 0.3)
				root.add_child(tower)
		_:
			var body := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = length * 0.16
			cap.height = length
			body.mesh = cap
			body.rotation_degrees.x = 90
			root.add_child(body)
			var wings := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(length * 0.9, length * 0.05, length * 0.3)
			wings.mesh = bx
			wings.position.z = -length * 0.15
			root.add_child(wings)
	return root


## Where a ship should be right now: orbiting, between two worlds, in deep
## space, or flying home in the story.
func ship_target(a: Dictionary) -> Vector3:
	var kind := _ship_kind(a)
	if kind == "mixoo" and travel_pos != null:
		return travel_pos
	if Game.in_transit(a):
		var tp := Game.transit_pos(a)
		return planet_pos(tp.from).lerp(planet_pos(tp.to), lerpf(0.1, 0.9, tp.t)) + Vector3(0, 0.02, 0)
	if a.planet == "":
		var sp: Vector2 = a.get("space_pos", Game.MIXOO_START)
		return to_local_pos(sp) + Vector3(0, 0.02, 0)
	var r: float = SHIP_ORBIT.get(kind, 0.04)
	var ang: float = _time * (0.35 if kind == "mixoo" else 0.22) + a.id * 1.7
	return planet_pos(a.planet) + Vector3(cos(ang) * r, 0.02, sin(ang) * r)


func _process(delta: float) -> void:
	_time += delta
	if not is_visible_in_tree():
		return
	for pid in _planet_nodes:
		_planet_nodes[pid].rotation.y += delta * 0.4
	_select_ring.rotation = Vector3(sin(_time * 2.0) * 0.4, _time, 0)
	var pulse := 1.0 + sin(_time * 4.0) * 0.15
	for r in _threat_rings:
		r.scale = Vector3.ONE * pulse
	(_territory.material_override as ShaderMaterial).set_shader_parameter("time", _time)
	(_galaxy.material_override as ShaderMaterial).set_shader_parameter("time", _time)
	var wave := 0.5 + 0.5 * sin(_time * 2.6)
	var flash_col := ORDERS_A.lerp(ORDERS_B, wave)
	for id in _ship_nodes:
		var a := Game.army_by_id(id)
		if a.is_empty():
			continue
		var se: Dictionary = _ship_nodes[id]
		if se.flash and se.mat != null:
			se.mat.albedo_color = Color(flash_col, 0.95)
			se.mat.emission = flash_col
			se.eta.modulate = flash_col.lightened(0.2)
		var node: Node3D = _ship_nodes[id].node
		var target := ship_target(a)
		var new_pos := node.position.lerp(target, clamp(delta * 3.0, 0.0, 1.0))
		var heading := new_pos - node.position
		if heading.length() > 0.00001:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(heading.x, heading.z), clamp(delta * 6.0, 0.0, 1.0))
		node.position = new_pos
		node.position.y = target.y + sin(_time * 2.0 + id) * 0.003
		se.eta.scale = Vector3.ONE * names.grows(new_pos)
	for id in _marker_nodes:
		_marker_nodes[id].label.scale = Vector3.ONE * names.grows(_marker_nodes[id].node.position)


# ================================================================ picking

func planet_at(cam: Camera3D, screen: Vector2) -> String:
	var best := ""
	var best_d := PLANET_REACH
	for pid in _planet_nodes:
		var wp: Vector3 = _planet_nodes[pid].global_position
		if cam.is_position_behind(wp):
			continue
		var d := cam.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = pid
	return best


## Is the mouse on this ship rather than on the world beside it? Nearer to the
## ship, and the two far enough apart on the screen to aim at one of them.
## nearer_only = however close they are.
func ship_apart(cam: Camera3D, screen: Vector2, pid: String, id: int, nearer_only := false) -> bool:
	var world := cam.unproject_position(_planet_nodes[pid].global_position)
	var ship := cam.unproject_position(_spot(id))
	return ship.distance_to(screen) < world.distance_to(screen) and (nearer_only or ship.distance_to(world) > PLANET_REACH)


## Where a ship or a holo-trooper is to be clicked.
func _spot(id: int) -> Vector3:
	if _ship_nodes.has(id):
		return _ship_nodes[id].node.global_position
	return _marker_nodes[id].node.global_position + global_basis * Vector3(0, MINI_HEIGHT * 0.5, 0)


## Your ships and holo-troopers under the mouse.
func army_at(cam: Camera3D, screen: Vector2) -> int:
	var best := -1
	var best_d := 18.0
	for id in _ship_nodes.keys() + _marker_nodes.keys():
		var a := Game.army_by_id(id)
		if a.is_empty() or a.faction != Game.REPUBLIC:
			continue
		var wp := _spot(id)
		if cam.is_position_behind(wp):
			continue
		var d := cam.unproject_position(wp).distance_to(screen)
		if d < best_d:
			best_d = d
			best = id
	return best


# ================================================================ little holograms

static func make_mini(col: Color) -> Node3D:
	var t := Models.make_trooper(MINI_HEIGHT)
	if t == null:
		t = Node3D.new()
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = MINI_HEIGHT * 0.16
		cap.height = MINI_HEIGHT * 0.8
		body.mesh = cap
		body.position.y = MINI_HEIGHT * 0.4
		t.add_child(body)
	tint(t, glow(col, 0.85))
	return t


## Skinny battle-droid hologram.
static func make_droid_mini(col: Color) -> Node3D:
	var t := Node3D.new()
	var k := MINI_HEIGHT / 0.11
	var parts := [
		[Vector3(0.012, 0.06, 0.01), Vector3(0, 0.03, 0)],
		[Vector3(0.03, 0.035, 0.015), Vector3(0, 0.075, 0)],
		[Vector3(0.012, 0.03, 0.025), Vector3(0, 0.105, 0.008)],
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0] * k
		m.mesh = b
		m.position = p[1] * k
		t.add_child(m)
	tint(t, glow(col, 0.85))
	return t


static func tint(n: Node, mat: Material) -> void:
	if n is GeometryInstance3D and not n is Label3D:
		n.material_override = mat
	for c in n.get_children():
		tint(c, mat)


## Holo materials draw after the table so the map always floats on top. It
## floats well clear of the table, so it keeps the depth test: a clone standing
## in front of it hides it, as he should.
static func glow(col: Color, alpha: float, vertex_colors: bool = false) -> StandardMaterial3D:
	var m := Models.glow(col, alpha, vertex_colors)
	m.render_priority = 12
	return m


## Capture countdowns over worlds: gold = yours in mm:ss, red = an enemy siege.
## Called every second by the command room so the clocks tick live.
func update_sieges() -> void:
	for pid in _siege_labels:
		var lbl: Label3D = _siege_labels[pid]
		var mine := Game.capture_seconds_left(pid)
		if mine >= 0.0:
			var fighting := not Game.enemies_at(pid).is_empty()
			lbl.text = "⚔ fighting" if fighting else "⚑ %s" % GS.clock_text(mine)
			if Game.battles.has(pid):
				lbl.text = "⚔ space battle"
			lbl.modulate = UITheme.GOLD
			continue
		var theirs := Game.enemy_siege_seconds_left(pid)
		if theirs >= 0.0:
			lbl.text = "⚔ %s" % GS.clock_text(theirs)
			lbl.modulate = Color("ff6a6a")
		else:
			lbl.text = ""
