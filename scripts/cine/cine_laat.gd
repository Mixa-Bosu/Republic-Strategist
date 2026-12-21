class_name CineLaat
extends RefCounted
## The gunship ride (Casper, Dec 20): a LAAT/i up in the clouds with the
## detachment in her troop bay, hanging on to the straps, one of them sat
## down. The loading scene before a ground battle is the "drop" shot: she
## comes out of the cloud, we look in on the men, and she sinks back into it.

const MODELS := ["res://assets/models/laat.glb"]
## The model's own measurements, in metres (nose along -Z, starboard +X).
const FLOOR := -1.55
const ROOF := 1.14
const NOZZLES := [Vector3(-1.27, 3.42, 7.54), Vector3(1.27, 3.42, 7.54)]
const CLONE := 1.8
const SEAT := 0.42           ## how high the sitting clip sits a clone
const SPEED := 62.0          ## how fast the cloud goes by, metres a second

## Where the detachment stands, most senior first: [x, z, the way he faces
## (degrees, 0 = aft, 90 = out of the starboard door), head turn, "sit"].
## The sergeant stands at the front of the bay facing his men, the third
## man sits in the open door with his legs over the side, the rest hold a
## strap.
const SPOTS := [
	[0.62, -0.18, -12.0, 8.0, ""],
	[0.86, 0.5, 98.0, -20.0, ""],
	[1.18, 1.45, 90.0, 0.0, "sit"],
	[-0.84, 0.86, 84.0, 14.0, ""],
	[0.84, 2.35, -84.0, 20.0, ""],
	[-0.84, 1.74, 100.0, -18.0, ""],
	[-0.86, 0.02, -100.0, 15.0, ""],
	[-0.8, 2.6, 112.0, 10.0, ""],
]
## Straps nobody is holding (x, z): they swing on their own.
const SPARE := [[0.3, 1.2], [-0.25, 2.1], [0.2, 0.3]]

const SKY_SHADER := "
shader_type sky;
// High over the cloud tops: deep blue overhead, pale at the horizon, and the
// sun. `cloud` = 1 when the camera is inside the cloud (all one white).
uniform vec3 top : source_color = vec3(0.13, 0.33, 0.72);
uniform vec3 mid : source_color = vec3(0.5, 0.71, 0.95);
uniform vec3 low : source_color = vec3(0.9, 0.94, 0.98);
uniform vec3 sun_col : source_color = vec3(1.0, 0.94, 0.82);
uniform vec3 sun_to = vec3(0.4, 0.6, -0.7);
uniform float cloud = 0.0;

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(mid, top, smoothstep(0.0, 0.75, h));
	c = mix(c, low, smoothstep(0.3, -0.1, h));
	float s = max(dot(EYEDIR, normalize(sun_to)), 0.0);
	c += sun_col * (pow(s, 900.0) * 5.0 + pow(s, 30.0) * 0.3 + pow(s, 5.0) * 0.1);
	COLOR = mix(c, low, cloud);
}
"

const PUFF_SHADER := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One piece of cloud: a soft ragged shape that faces the camera, bright on
// top and grey-blue underneath. It thins away as the camera flies into it.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 shade : source_color = vec3(0.62, 0.71, 0.85);
uniform vec2 seed = vec2(0.0);
uniform float alpha = 1.0;
uniform float near = 30.0;
varying float fade;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float d = length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz);
	fade = smoothstep(near * 0.3, near, d);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n1 = texture(noise, UV * 0.5 + seed).r;
	float n2 = texture(noise, UV * 1.6 + seed * 1.9).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float r = length(p * vec2(1.0, 1.2));
	float body = smoothstep(0.98, 0.2, r + (0.5 - n) * 1.2);
	float top = clamp(0.5 - p.y * 0.6 + (n2 - 0.5) * 0.7, 0.0, 1.0);
	ALBEDO = mix(shade, lit, smoothstep(0.1, 0.8, top));
	ALPHA = body * alpha * fade;
}
"

const DECK_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The cloud tops far below: a white sea that slides by under the gunship.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.75, 0.88);
uniform float slide = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(at.x, at.z - slide);
	float n = texture(noise, uv * 0.0011).r * 0.6 + texture(noise, uv * 0.0043 + 0.37).r * 0.3 + texture(noise, uv * 0.017).r * 0.1;
	ALBEDO = mix(shade, lit, smoothstep(0.32, 0.68, n));
}
"

## Which ride plays before a ground battle (v0.47). Casper, Dec 21: "keep
## the current LAAT scene as a backup in case we need to revert to it".
##   "full"     the new one: lock and load, and on the map the clones jump
##              out of the gunship and run to their places
##   "classic"  the v0.46.3 ride and fly-over, exactly as they were
## The dev menu switches between them (kept in user://ui.cfg). To change
## what the game plays when nobody has chosen, change DEFAULT_STYLE.
const DEFAULT_STYLE := "full"
const PREFS := "user://ui.cfg"
static var _style := ""

static var _noise: ImageTexture


static func style() -> String:
	if _style == "":
		_style = DEFAULT_STYLE
		var prefs := ConfigFile.new()
		if prefs.load(PREFS) == OK:
			_style = String(prefs.get_value("cine", "ride", DEFAULT_STYLE))
		if not _style in ["full", "classic"]:
			_style = DEFAULT_STYLE
	return _style


static func set_style(v: String) -> void:
	_style = v if v in ["full", "classic"] else DEFAULT_STYLE
	var prefs := ConfigFile.new()
	prefs.load(PREFS)
	prefs.set_value("cine", "ride", _style)
	prefs.save(PREFS)


## Soft tiling noise for the clouds (made once).
static func noise() -> ImageTexture:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 4
		n.seed = 77
		var img := n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


# ---------------------------------------------------------------- the sky

## The clouds she flies through: pieces of cloud all round the flight path
## that stream by, and the cloud tops below.
class Clouds extends Node3D:
	const SPAN := 460.0
	var puffs: Array = []      # [node, base position, material, alpha]
	var deck_mat: ShaderMaterial
	var span := SPAN

	## spread: how far apart everything is (1 = sized for a gunship; a
	## frigate needs three or four times the room).
	func _init(spread := 1.0) -> void:
		span = SPAN * spread
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var tex := CineLaat.noise()
		for i in 74:
			var near := i < 10       # thin wisps close by, that cross between the camera and the ship
			var at := Vector3.ZERO
			for tries in 20:
				at = Vector3(rng.randf_range(-250, 250), rng.randf_range(-70, 60), rng.randf_range(-SPAN, SPAN))
				if near:
					at = Vector3(rng.randf_range(-30, 30), rng.randf_range(-14, 12), at.z)
				# Keep the air round the gunship itself clear.
				var off := Vector2(at.x, at.y).length()
				if (near and off > 9.0) or (not near and off > 34.0):
					break
			var w := (rng.randf_range(9.0, 20.0) if near else rng.randf_range(55.0, 150.0) * (0.6 + absf(at.x) / 300.0)) * spread
			at *= spread
			var m := MeshInstance3D.new()
			m.mesh = CineKit.quad()
			m.scale = Vector3(w, w * rng.randf_range(0.5, 0.75), 1.0)
			var a := rng.randf_range(0.16, 0.3) if near else rng.randf_range(0.7, 0.98)
			var mat := CineKit.shader_mat(CineLaat.PUFF_SHADER, {"noise": tex, "seed": Vector2(rng.randf(), rng.randf()),
				"alpha": a, "near": 7.0 * spread if near else w * 0.45})
			m.material_override = mat
			m.extra_cull_margin = w
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			puffs.append([m, at, mat, a])
		var deck := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(5000, 5000) * spread
		deck.mesh = pm
		deck.position.y = -92.0 * spread
		deck_mat = CineKit.shader_mat(CineLaat.DECK_SHADER, {"noise": tex})
		deck.material_override = deck_mat
		add_child(deck)

	## Where everything is after `travelled` metres of flying.
	func frame(travelled: float) -> void:
		for p in puffs:
			var at: Vector3 = p[1]
			var z := wrapf(at.z + travelled, -span, span)
			(p[0] as MeshInstance3D).position = Vector3(at.x, at.y, z)
			# In and out at the ends of the run, so nothing pops.
			(p[2] as ShaderMaterial).set_shader_parameter("alpha", float(p[3]) * smoothstep(span, span * 0.87, absf(z)))
		deck_mat.set_shader_parameter("slide", travelled)


## Daylight over the clouds on a shot: the sky, the haze and the sun.
## Returns the sky's material (set_cloud turns the haze up and down).
static func sky(s: CineShot) -> ShaderMaterial:
	var sm := CineKit.shader_mat(SKY_SHADER)
	var sk := Sky.new()
	sk.sky_material = sm
	s.env.background_mode = Environment.BG_SKY
	s.env.sky = sk
	s.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	s.env.ambient_light_color = Color(0.78, 0.86, 1.0)
	s.env.ambient_light_energy = 0.85
	s.env.glow_intensity = 0.35
	s.env.glow_bloom = 0.0
	s.env.glow_hdr_threshold = 1.05
	s.env.fog_enabled = true
	s.env.fog_light_color = Color(0.9, 0.94, 0.98)
	s.env.fog_light_energy = 1.0
	s.env.fog_sun_scatter = 0.1
	s.sun.rotation_degrees = Vector3(-42, -128, 0)
	s.sun.light_energy = 1.55
	s.sun.light_color = Color(1.0, 0.96, 0.88)
	s.fill.light_color = Color(0.75, 0.84, 1.0)
	s.fill.light_energy = 0.5
	s.fill.rotation_degrees = Vector3(55, 60, 0)
	sm.set_shader_parameter("sun_to", s.sun.transform.basis.z)
	set_cloud(s, sm, 0.0)
	return sm


## How deep in the cloud the camera is: 0 = clear air, 1 = nothing but white.
static func set_cloud(s: CineShot, sky_mat: ShaderMaterial, cloud: float) -> void:
	cloud = clampf(cloud, 0.0, 1.0)
	s.env.fog_density = lerpf(0.0016, 0.085, cloud * cloud)
	s.env.fog_sky_affect = lerpf(0.12, 1.0, cloud)
	sky_mat.set_shader_parameter("cloud", cloud)


# ---------------------------------------------------------------- the gunship

## Keeps every strap in its clone's fist: it runs after the clones have
## posed, so the handle sits exactly in the hand whatever the arm does.
class Straps extends Node3D:
	var ship: Node3D
	var holds: Array = []      # [{rig, anchor (ship space), handle, web}]
	var spare: Array = []      # [{anchor, handle, web, phase}]
	var lean := Vector3.ZERO   # which way loose things hang, in ship space (radians about x and z)
	var _t := 0.0

	func _init() -> void:
		process_priority = 10

	func _process(delta: float) -> void:
		_t += delta
		var inv := ship.global_transform.affine_inverse()
		for h in holds:
			var rig: TrooperRig = h.rig
			var g: Array = rig.grip_of(rig.off_hand())
			if g.is_empty():
				continue
			var fist: Vector3 = inv * (g[0] as Vector3)
			if h.get("free", false):
				# He has let go of it (lock and load): it hangs on its own, where
				# his hand will find it again.
				var a: Vector3 = h.anchor
				var run: float = h.get("len", a.y - (h.hand as Vector3).y - 0.09)
				var ph := a.x * 7.0 + a.z * 3.0
				var sw := Vector3(sin(_t * 2.1 + ph) * 0.03 - lean.z, 0.0, sin(_t * 1.7 + ph * 2.0) * 0.025 + lean.x)
				_hang(h, a + Vector3(sw.x, -1.0, sw.z).normalized() * run, h.get("bar", Vector3(cos(ph), 0.0, sin(ph))))
				continue
			h["len"] = ((h.anchor as Vector3) - fist).length()
			h["bar"] = inv.basis * (g[1] as Vector3)
			_hang(h, fist, h.bar)
		for sp in spare:
			# An empty strap swings a little on its own, and with the ship.
			var a: Vector3 = sp.anchor
			var sw := Vector3(sin(_t * 2.1 + sp.phase) * 0.05 - lean.z, 0.0, sin(_t * 1.7 + sp.phase * 2.0) * 0.04 + lean.x)
			var fist := a + Vector3(sw.x, -1.0, sw.z).normalized() * 0.62
			_hang(sp, fist, Vector3(cos(sp.phase), 0.0, sin(sp.phase)))

	## Put a handle at `fist` with its bar along `bar`, the webbing running
	## up to its anchor on the roof.
	func _hang(h: Dictionary, fist: Vector3, bar: Vector3) -> void:
		var up: Vector3 = (h.anchor as Vector3) - fist
		var length := up.length()
		if length < 0.05:
			return
		var y := up / length
		var x := bar - y * bar.dot(y)
		if x.length() < 0.01:
			x = Vector3.RIGHT - y * y.x
		x = x.normalized()
		var handle: Node3D = h.handle
		handle.transform = Transform3D(Basis(x, y, x.cross(y)), fist)
		var web: MeshInstance3D = h.web
		var run := maxf(length - CineLaat.GRIP_RISE, 0.02)
		web.position = Vector3(0, CineLaat.GRIP_RISE + run * 0.5, 0)
		web.scale = Vector3(1, run, 1)


const GRIP_RISE := 0.115     ## from the bar in the fist up to where the webbing starts


## One strap: a grab bar on a triangle of webbing. Returns {handle, web}.
static func _strap(parent: Node3D) -> Dictionary:
	var dark := Models.mat(Color("23262b"), 0.2, 0.6)
	var cloth := Models.mat(Color("6d6a5c"), 0.0, 0.9)
	var handle := Node3D.new()
	parent.add_child(handle)
	var bar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.013
	cm.bottom_radius = 0.013
	cm.height = 0.15
	cm.radial_segments = 8
	cm.rings = 1
	bar.mesh = cm
	bar.rotation_degrees.z = 90
	bar.material_override = dark
	handle.add_child(bar)
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var run := Vector2(0.066, GRIP_RISE).length()
		bm.size = Vector3(0.007, run + 0.01, 0.026)
		leg.mesh = bm
		leg.position = Vector3(side * 0.036, GRIP_RISE * 0.5, 0)
		leg.rotation.z = side * atan2(0.066, GRIP_RISE)
		leg.material_override = cloth
		handle.add_child(leg)
	var web := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(0.032, 1.0, 0.006)
	web.mesh = wm
	web.material_override = cloth
	handle.add_child(web)
	return {"handle": handle, "web": web}


## The gunship with the detachment aboard. `party` is a list of troopers
## (as the battle has them), most senior first; up to eight get a place.
## Meta: "straps" (the Straps node), "rigs", "lamp", "lamp_mat".
static func gunship(party: Array) -> Node3D:
	var ship := Node3D.new()
	ship.name = "gunship"
	var model := Models.load_model(MODELS)
	if model != null:
		ship.add_child(model)
	var n := 0
	for at in NOZZLES:
		n += 1
		ship.add_child(CineKit.engine(at, 0.4, Color(0.62, 0.84, 1.0), float(n) * 2.3))
	# The bay's lamp: red on the way in, green when it's time to go.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, ROOF - 0.25, 1.2)
	lamp.omni_range = 3.4
	lamp.light_energy = 0.3
	lamp.light_color = Color(1.0, 0.25, 0.2)
	lamp.shadow_enabled = false
	ship.add_child(lamp)
	var bulb := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.16, 0.05, 0.3)
	bulb.mesh = bb
	bulb.position = Vector3(0, ROOF - 0.04, 1.2)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = Color(1.0, 0.3, 0.25)
	bulb.material_override = lamp_mat
	ship.add_child(bulb)
	ship.set_meta("lamp", lamp)
	ship.set_meta("lamp_mat", lamp_mat)

	var straps := Straps.new()
	straps.ship = ship
	var rigs := []
	for i in mini(party.size(), SPOTS.size()):
		var spot: Array = SPOTS[i]
		var t: Dictionary = party[i]
		var sit := String(spot[4]) == "sit"
		var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t), not sit)
		rig.position = Vector3(float(spot[0]), FLOOR, float(spot[1]))
		rig.rotation.y = deg_to_rad(float(spot[2]))
		if sit:
			# Sat on the sill: the clip sits him SEAT above his feet.
			rig.position.y = FLOOR - SEAT
			rig.anim_set = "hub"
			rig.anim = "sitting_idle"
		else:
			rig.pose = "strap"
			rig.head_turn = float(spot[3])
			rig.snap_pose()
			# His free hand: up and a little out to that side, just in front of him.
			var hand := rig.transform * Vector3(0.27, 1.7, 0.2)
			var st := _strap(straps)
			st["rig"] = rig
			st["anchor"] = Vector3(hand.x, ROOF, hand.z)
			st["hand"] = hand
			st["head"] = float(spot[3])
			st["spot"] = i
			straps.holds.append(st)
		# (A posed clone's meshes keep the box of the standing model: without
		# some slack a seated man's head is culled as if he still stood.)
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).extra_cull_margin = 1.5
		ship.add_child(rig)
		rigs.append(rig)
	for i in SPARE.size():
		var sp := _strap(straps)
		sp["anchor"] = Vector3(float(SPARE[i][0]), ROOF, float(SPARE[i][1]))
		sp["phase"] = float(i) * 2.4 + 0.7
		straps.spare.append(sp)
	ship.add_child(straps)     # after the clones: it follows their hands
	ship.set_meta("straps", straps)
	ship.set_meta("rigs", rigs)
	return ship


## The bay lamp: 0 = red, 1 = green.
static func set_lamp(ship: Node3D, go: float) -> void:
	var c := Color(1.0, 0.25, 0.2).lerp(Color(0.3, 1.0, 0.4), clampf(go, 0.0, 1.0))
	(ship.get_meta("lamp") as OmniLight3D).light_color = c
	(ship.get_meta("lamp_mat") as StandardMaterial3D).albedo_color = c.lerp(Color.WHITE, 0.25)


## Fly the gunship for one frame: she sits at `at`, rolls and pitches a
## little in the rough air (plus `bank` degrees of roll), and the men lean
## against it with their hands on the straps.
static func ride(ship: Node3D, t: float, at := Vector3.ZERO, bank := 0.0, dive := 0.0) -> void:
	var roll := deg_to_rad(3.2 * sin(t * 0.9 + 0.4) + 1.3 * sin(t * 2.3) + bank)
	var pitch := deg_to_rad(1.3 * sin(t * 0.7 + 1.0) + 0.5 * sin(t * 1.9) + dive)
	ship.position = at + Vector3(0.05 * sin(t * 0.8), 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
	ship.rotation = Vector3(pitch, 0, roll)
	# The men stay nearer upright than the deck does, and sway a touch on their own.
	var against := Vector3(-pitch, 0, -roll) * 0.6
	var straps: Straps = ship.get_meta("straps")
	straps.lean = against
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		var own := Vector3(sin(t * 1.3 + rig.position.z * 3.0), 0, sin(t * 1.05 + rig.position.x * 2.0 + rig.position.z)) * deg_to_rad(1.2)
		var w := against + own
		var yaw := rig.rotation.y
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var left := Vector3(cos(yaw), 0, -sin(yaw))
		rig.ride = Vector2(rad_to_deg(w.dot(fwd)), rad_to_deg(w.dot(left)))
		# Now and then a man looks round at the sky or at his mates.
		var seed := rig.position.x * 5.0 + rig.position.z * 3.0
		rig.head_turn = float(h.head) + 13.0 * sin(t * 0.42 + seed) * smoothstep(0.1, 0.8, sin(t * 0.19 + seed * 1.7))
		# His hand goes with him a little: the strap swings from its anchor.
		var hand: Vector3 = (h.hand as Vector3) + Vector3(-w.z, 0, w.x) * 1.1
		rig.hand_targets = [ship.global_transform * hand if ship.is_inside_tree() else ship.transform * hand]


# ---------------------------------------------------------------- lock and load

## Lock and load (v0.47; Casper, Dec 21, off the 2003 Clone Wars ARC trooper
## scene he sent): between the gunship coming out of the cloud and the look
## in at the men, four quick close-ups of them getting ready: a helmet
## sealed, a wrist comlink checked, a power cell slapped into a rifle, a hand
## closing on a strap. LOAD_CUTS is when each one ends, in seconds from the
## first; LOAD_CAST is who plays it (places in SPOTS, the first one aboard).
const LOAD_CUTS := [0.95, 2.0, 3.55, 4.75]
const LOAD_CAST := [[0], [3, 1, 0], [4, 0], [1, 0]]
const CELL_BLUE := Color(0.35, 0.72, 1.0)
const WRIST_GREEN := Color(0.3, 1.0, 0.45)


## The small things the close-ups need: a power cell in a hand, the charge
## light it wakes on the rifle, the lights of a wrist comlink. Like the
## straps, they are placed after the clones have posed.
class Kit extends Node3D:
	var cam: Camera3D
	var cell: Node3D
	var cell_rig: TrooperRig
	var strip: Node3D             # the rifle's charge light (lives on the rifle)
	var strip_mat: StandardMaterial3D
	var strip_lamp: OmniLight3D
	var wrist: Node3D
	var wrist_rig: TrooperRig
	var wrist_mats: Array = []
	var wrist_lamp: OmniLight3D

	func _init() -> void:
		process_priority = 10
		var dark := Models.mat(Color("1d2024"), 0.5, 0.45)
		cell = Node3D.new()
		cell.visible = false
		add_child(cell)
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03, 0.085, 0.05)
		body.mesh = bm
		body.material_override = dark
		cell.add_child(body)
		var band := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(0.032, 0.012, 0.052)
		band.mesh = bb
		band.position.y = -0.022
		band.material_override = CineLaat.glow_mat(CineLaat.CELL_BLUE, 2.2)
		cell.add_child(band)

		strip = Node3D.new()
		strip.visible = false
		var bar := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.004, 0.016, 0.05)
		bar.mesh = sb
		strip_mat = CineLaat.glow_mat(CineLaat.CELL_BLUE, 2.5)
		bar.material_override = strip_mat
		strip.add_child(bar)
		strip_lamp = OmniLight3D.new()
		strip_lamp.light_color = CineLaat.CELL_BLUE
		strip_lamp.omni_range = 0.5
		strip_lamp.position.x = 0.05
		strip_lamp.light_energy = 0.0
		strip_lamp.shadow_enabled = false
		strip.add_child(strip_lamp)

		wrist = Node3D.new()
		wrist.visible = false
		add_child(wrist)
		var plate := MeshInstance3D.new()
		var pb := BoxMesh.new()
		pb.size = Vector3(0.098, 0.004, 0.042)
		plate.mesh = pb
		plate.position.y = -0.002
		plate.material_override = dark
		wrist.add_child(plate)
		for i in 4:
			var lm := MeshInstance3D.new()
			var lb := BoxMesh.new()
			lb.size = Vector3(0.012, 0.004, 0.024)
			lm.mesh = lb
			lm.position = Vector3((float(i) - 1.5) * 0.021, 0.002, 0.0)
			var mat := CineLaat.glow_mat(CineLaat.WRIST_GREEN, 0.0)
			lm.material_override = mat
			wrist.add_child(lm)
			wrist_mats.append(mat)
		wrist_lamp = OmniLight3D.new()
		wrist_lamp.light_color = CineLaat.WRIST_GREEN
		wrist_lamp.omni_range = 0.4
		wrist_lamp.light_energy = 0.0
		wrist_lamp.shadow_enabled = false
		wrist_lamp.position.y = 0.05
		wrist.add_child(wrist_lamp)

	func _process(_delta: float) -> void:
		if cell.visible and cell_rig != null:
			var g: Array = cell_rig.grip_of(cell_rig.off_hand())
			if not g.is_empty():
				# In the fist, its long side along the knuckles.
				var y: Vector3 = (g[1] as Vector3).normalized()
				var x := y.cross(Vector3.UP)
				if x.length() < 0.05:
					x = y.cross(Vector3.RIGHT)
				x = x.normalized()
				cell.global_transform = Transform3D(Basis(x, y, x.cross(y)), g[0])
		if wrist.visible and wrist_rig != null and cam != null:
			# On the forearm, on the side the camera sees.
			var o := wrist_rig.off_hand()
			var a := wrist_rig.bone_pos(o + "_fore")
			var b := wrist_rig.bone_pos(o + "_hand")
			var axis := (b - a).normalized()
			var mid := a.lerp(b, 0.6)
			var to_cam := cam.global_position - mid
			var n := to_cam - axis * to_cam.dot(axis)
			if n.length() > 0.001:
				n = n.normalized()
				wrist.global_transform = Transform3D(Basis(axis, n, axis.cross(n)), mid + n * wrist_off)

	var wrist_off := 0.053

	## How many of the comlink's lights are lit (0-4, the last one coming on).
	func wrist_lit(n: float) -> void:
		var sum := 0.0
		for i in wrist_mats.size():
			var on := clampf(n - float(i), 0.0, 1.0)
			# Each one comes on with a little flash.
			var e := on * (2.2 + 2.5 * clampf(1.0 - (n - float(i) - 1.0) * 2.5, 0.0, 1.0) * on)
			(wrist_mats[i] as StandardMaterial3D).emission_energy_multiplier = e
			(wrist_mats[i] as StandardMaterial3D).albedo_color = Color(0.02, 0.05, 0.03).lerp(CineLaat.WRIST_GREEN, on)
			sum += on
		wrist_lamp.light_energy = sum * 0.045

	## The rifle's charge light: 0 = dark, 1 = steady, more = the flash as the cell goes home.
	func charge(level: float) -> void:
		strip.visible = level > 0.001
		strip_mat.emission_energy_multiplier = 2.4 * level
		strip_lamp.light_energy = 0.12 * level


## A little light of its own colour (unlit, and bright enough to bloom).
static func glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


## The standing clone who plays a close-up: the first of `places` aboard.
static func _actor(straps: Straps, places: Array) -> Dictionary:
	for want in places:
		for h in straps.holds:
			if int(h.get("spot", -1)) == int(want):
				return h
	return straps.holds[0] if not straps.holds.is_empty() else {}


## Everyone back on his strap, the props put away (any shot but the close-ups).
static func _at_ease(ship: Node3D, kit: Kit) -> void:
	var straps: Straps = ship.get_meta("straps")
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		rig.pose = "strap"
		rig.strap_grip = 1.0
		rig.head_nod = 0.0
		h["free"] = false
	if kit != null:
		kit.cell.visible = false
		kit.wrist.visible = false
		kit.charge(0.0)


static func _ease(u: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0))


## The close-ups, `tl` seconds in (`t` is the whole shot's clock).
static func _lock_and_load(s: CineShot, ship: Node3D, kit: Kit, tl: float, t: float) -> void:
	ride(ship, t)
	_at_ease(ship, kit)
	var straps: Straps = ship.get_meta("straps")
	if straps.holds.is_empty():
		return
	var beat := 0
	while beat < LOAD_CUTS.size() - 1 and tl >= float(LOAD_CUTS[beat]):
		beat += 1
	var from := 0.0 if beat == 0 else float(LOAD_CUTS[beat - 1])
	var u := clampf((tl - from) / (float(LOAD_CUTS[beat]) - from), 0.0, 1.0)
	var h: Dictionary = _actor(straps, LOAD_CAST[beat])
	var rig: TrooperRig = h.rig
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	var L := X * rig.transform        # his own space (x to his left, z the way he faces) to the world
	var bob := sin(t * 1.1) * 0.01
	kit.cam = s.cam
	s.shake = 0.05
	var hang := Vector3(0.0, -0.8, 0.6)      # the rifle in one hand, muzzle at the deck
	match beat:
		0:
			# A helmet: head down over his kit, then up and round to the light.
			rig.head_nod = lerpf(17.0, -3.0, _ease(u, 0.22, 0.5))
			rig.head_turn = lerpf(16.0, -24.0, _ease(u, 0.3, 0.92))
			var eye := L * Vector3(lerpf(-0.36, -0.31, u), 1.62, lerpf(0.8, 0.73, u))
			s.cam.fov = 31.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.03, 1.64, 0.0), -4.0)
		1:
			# A wrist comlink: the forearm comes up across his chest and its
			# lights come on one by one.
			# (the cut lands with the arm already on its way up)
			var up := lerpf(0.45, 1.0, _ease(u, 0.0, 0.24))
			var o_up := Vector3(0.12, -1.0, 0.0).lerp(Vector3(0.3, -0.72, 0.6), up)
			var o_fo := Vector3(0.06, -1.0, 0.15).lerp(Vector3(-0.95, 0.22, 0.42), up)
			rig.pose = "act"
			rig.act = {"gun": hang, "o": [o_up, o_fo], "grip_o": 0.55}
			h["free"] = true
			rig.head_nod = 20.0 * _ease(u, 0.05, 0.4)
			rig.head_turn = 8.0
			kit.wrist_rig = rig
			kit.wrist.visible = up > 0.5
			kit.wrist_lit(clampf((u - 0.36) / 0.12, 0.0, 4.9))
			var eye := L * Vector3(lerpf(0.5, 0.44, u), 1.5, lerpf(0.9, 0.84, u))
			s.cam.fov = 28.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.02, 1.35, 0.2), 3.0)
		2:
			# A power cell slapped into the rifle: its charge light wakes, and
			# the rifle comes up across his chest.
			var hit := 0.4
			var raise := _ease(u, 0.66, 0.95)
			var kick := exp(-maxf(u - hit, 0.0) * 14.0) if u >= hit else 0.0
			var way := Vector3(0.5, 0.36, 0.72).lerp(Vector3(0.62, 0.66, 0.42), raise) + Vector3(0.0, 0.1, 0.0) * kick
			var g_fo := Vector3(-0.55, -0.15, 1.0).lerp(Vector3(-0.6, 0.12, 1.0), raise)
			var gun := rig.gun_node()
			var G := gun.global_transform if gun != null and gun.is_inside_tree() else L
			var belt := L * Vector3(0.21, 1.0, 0.14)
			var well := G * Vector3(0.0, -0.075 - 0.06 * (1.0 - _ease(u, 0.2, hit)), 0.0)
			var fore := G * Vector3(-0.065, -0.085, -0.2)
			var slide := _ease(u, hit + 0.05, 0.62)
			var at := belt.lerp(well, _ease(u, 0.16, hit)).lerp(fore, slide)
			# Palm up under the rifle: fingers along it for the slap, then round its fore-end.
			var fingers := (G.basis * Vector3(0.0, 0.25, -1.0)).lerp(G.basis * Vector3(1.0, 0.45, -0.15), slide)
			rig.pose = "act"
			rig.act = {"gun": way, "g": [Vector3(0.28, -1.0, 0.15), g_fo], "o_to": at,
				"o_fingers": fingers, "o_elbow": Vector3(0.7, -0.6, 0.1),
				"grip_o": 0.75 if u < hit else lerpf(0.3, 0.7, slide)}
			h["free"] = true
			rig.head_nod = lerpf(16.0, 0.0, raise)
			rig.head_turn = lerpf(4.0, -10.0, raise)
			kit.cell_rig = rig
			kit.cell.visible = u < hit
			if gun != null and kit.strip.get_parent() != gun:
				if kit.strip.get_parent() != null:
					kit.strip.get_parent().remove_child(kit.strip)
				gun.add_child(kit.strip)
				kit.strip.position = STRIP_AT
			kit.charge(0.0 if u < hit else 1.0 + 2.2 * kick)
			var eye := L * Vector3(lerpf(-0.52, -0.46, u), lerpf(1.2, 1.26, raise), lerpf(0.86, 0.8, u))
			s.cam.fov = 29.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.02, lerpf(1.16, 1.24, raise), 0.3), -3.0)
		_:
			# A hand closes on a strap.
			var grab := 0.46
			var low := L * Vector3(0.3, 1.2, 0.26)
			var hand: Vector3 = X * (h.hand as Vector3)
			var tug := sin(clampf((u - grab) / 0.3, 0.0, 1.0) * PI) * 0.035
			rig.hand_targets = [low.lerp(hand, _ease(u, 0.04, grab)) - Vector3(0, tug, 0)]
			rig.strap_grip = lerpf(0.1, 1.0, _ease(u, grab - 0.06, grab + 0.08))
			h["free"] = u < grab
			rig.head_nod = lerpf(-12.0, 0.0, _ease(u, 0.5, 0.9))
			rig.head_turn = lerpf(22.0, float(h.head), _ease(u, 0.55, 1.0))
			var eye := L * Vector3(lerpf(0.72, 0.66, u), lerpf(1.5, 1.46, u), lerpf(1.05, 1.0, u))
			s.cam.fov = 33.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.2, 1.72, 0.14), 5.0)


## Where the charge light sits on the rifle, in the rifle's own space
## (barrel along -Z): in the box on its right flank, above the trigger.
const STRIP_AT := Vector3(0.084, 0.04, 0.0)


# ---------------------------------------------------------------- the shot

## The ride down, as the loading scene before a ground battle. She comes out
## of the cloud towards us (A), the men lock and load (L, v0.47), we look in
## through her door (B) and from the back of the bay (C), the lamp goes green
## and she dives back into the white (D). opts: party (troopers, most senior
## first), cut ("full" or "classic": see style()).
## The cuts are when each of A, B, C and D ends, in seconds, before the
## close-ups are slotted in after A (v0.46.1: the two shots of the men in the
## bay run about twice as long as they did, with the camera moving at half
## the pace and holding at the end; Casper).
const DROP_CUTS := [3.8, 9.4, 15.4, 18.6]


## How long the ride runs, in seconds.
static func drop_length(cut := "") -> float:
	var classic := (cut if cut != "" else style()) == "classic"
	return float(DROP_CUTS[3]) + (0.0 if classic else float(LOAD_CUTS[-1]))


## The light in the bay: harder and darker for the close-ups, so the little
## lights carry (0 = the open daylight of the other shots, 1 = the close-ups).
static func _mood(s: CineShot, ship: Node3D, close: float) -> void:
	s.env.ambient_light_energy = lerpf(0.85, 0.6, close)
	s.env.glow_intensity = lerpf(0.35, 0.75, close)
	s.env.glow_hdr_threshold = lerpf(1.05, 0.9, close)
	s.sun.light_energy = lerpf(1.55, 2.1, close)
	s.fill.light_energy = lerpf(0.5, 0.2, close)
	(ship.get_meta("lamp") as OmniLight3D).light_energy = lerpf(0.3, 0.38, close)
	# Hard sunlight through the open doors, and the roof's shadow over the men.
	s.sun.shadow_enabled = close > 0.5
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = 7.0
	s.sun.shadow_bias = 0.03
	s.sun.shadow_normal_bias = 1.0
	s.sun.shadow_blur = 1.6


static func drop(opts: Dictionary) -> CineShot:
	var classic := String(opts.get("cut", style())) == "classic"
	var load := 0.0 if classic else float(LOAD_CUTS[-1])
	var s := CineShot.new()
	s.holds = false
	var a_end := float(DROP_CUTS[0])
	var l_end := a_end + load
	var b_end := float(DROP_CUTS[1]) + load
	var c_end := float(DROP_CUTS[2]) + load
	var end := float(DROP_CUTS[3]) + load
	s.length = end
	var sky_mat := sky(s)
	var clouds := Clouds.new()
	s.add_child(clouds)
	var ship := gunship(opts.get("party", []))
	s.add_child(ship)
	var kit: Kit = null
	if not classic:
		kit = Kit.new()
		ship.add_child(kit)     # after the clones, like the straps
	s.cam.near = 0.12
	s.cam.far = 6000.0
	s.sounds = [[0.0, "laat_pass", -2.0], [c_end + 0.3, "laat_pass", -5.0]]
	if not classic:
		var c0 := a_end
		var c1 := a_end + float(LOAD_CUTS[0])
		var c2 := a_end + float(LOAD_CUTS[1])
		var c3 := a_end + float(LOAD_CUTS[2])
		s.sounds.append_array([
			[c0 + 0.2 * (c1 - c0), "gear_click", -7.0],
			[c1 + 0.36 * (c2 - c1), "wrist_beeps", -9.0],
			[c2 + 0.4 * (c3 - c2), "cell_load", -5.0],
			[c3 + 0.46 * (l_end - c3), "gear_click", -5.0],
		])
	s.step(func(t: float, _dt: float):
		clouds.frame(t * SPEED)
		set_lamp(ship, CineKit.ramp(t, c_end - 1.1, c_end - 0.9))
		var bob := Vector3(0, 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
		if not classic:
			var close := t >= a_end and t < l_end
			_mood(s, ship, 1.0 if close else 0.0)
			if not close:
				_at_ease(ship, kit)
		if t < a_end:
			# A: out of the cloud. We hang in the white ahead of her and she
			# comes on at us, the haze thinning as she does.
			ride(ship, t)
			var u := 1.0 - pow(1.0 - t / a_end, 2.4)
			var eye := Vector3(17.0, -5.0, -100.0).lerp(Vector3(7.4, -1.25, -9.5), u)
			s.cam.fov = lerpf(28.0, 37.0, u)
			s.look(eye, Vector3(0.3, 0.9, lerpf(-4.0, 1.5, u)), lerpf(-5.0, 2.0, u))
			set_cloud(s, sky_mat, 1.0 - CineKit.ramp(t, 0.15, 1.9) * 0.97)
			s.white = 1.0 - CineKit.ramp(t, 0.0, 0.8)
			s.shake = 0.12
		elif t < l_end:
			# L: lock and load, in four close-ups.
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			_lock_and_load(s, ship, kit, t - a_end, t)
		elif t < b_end:
			# B: alongside her open door, drifting forward past the men: one
			# sat on the sill with his legs over the side, the rest on the straps.
			ride(ship, t)
			# The drift takes most of the shot, then we hold on them.
			var u := minf((t - l_end) / ((b_end - l_end) * 0.8), 1.0)
			var eye := Vector3(5.9, -0.1, 2.5).lerp(Vector3(5.3, -0.42, 0.9), smoothstep(0.0, 1.0, u)) + bob * 0.85
			s.cam.fov = 34.0
			s.look(eye, Vector3(0.35, -0.6, 1.0) + bob, 1.5)
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			s.shake = 0.07
		elif t < c_end:
			# C: from the back of the bay, moving in past them towards the sergeant.
			ride(ship, t)
			var u := smoothstep(0.0, 1.0, minf((t - b_end) / ((c_end - b_end) * 0.82), 1.0))
			var eye: Vector3 = ship.transform * Vector3(lerpf(0.0, -0.15, u), lerpf(0.45, 0.1, u), lerpf(4.5, 3.85, u))
			s.cam.fov = lerpf(52.0, 57.0, u)
			s.look(eye, ship.transform * Vector3(0.05, lerpf(-0.5, -0.38, u), 0.0), rad_to_deg(ship.rotation.z) * 0.6)
			set_cloud(s, sky_mat, 0.04)
			s.shake = 0.09
		else:
			# D: green light. She banks away and sinks into the white.
			var u := (t - c_end) / (end - c_end)
			var away := u * u
			ride(ship, t, Vector3(-14.0 * away, -30.0 * away, -150.0 * away - 12.0 * u), -24.0 * CineKit.ramp(u, 0.0, 0.7), -9.0 * CineKit.ramp(u, 0.1, 0.8))
			s.cam.fov = lerpf(40.0, 30.0, u)
			s.look(Vector3(-8.5, 3.6, 17.0) + Vector3(0, -3.0, -8.0) * u, ship.position + Vector3(0, 1.0, 2.0), -3.0)
			set_cloud(s, sky_mat, 0.04 + CineKit.ramp(u, 0.25, 0.95) * 0.9)
			s.white = CineKit.ramp(u, 0.55, 0.98)
			s.shake = 0.1)
	return s
