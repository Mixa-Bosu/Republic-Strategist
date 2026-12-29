class_name CineLaat
extends RefCounted
## The gunship ride: a LAAT/i up in the clouds with the detachment in her troop
## bay, hanging on to the straps, one of them sat down. The loading scene before
## a ground battle is the "drop" shot: she comes out of the cloud, we look in on
## the men, and she sinks back into it.

const MODELS := ["res://assets/models/laat.glb"]
## The model's own measurements, in metres (nose along -Z, starboard +X).
const FLOOR := -1.55
const ROOF := 1.14
const NOZZLES := [Vector3(-1.317, 3.295, 7.47), Vector3(1.317, 3.295, 7.47)]
const NOZZLE_R := 0.235      ## just inside their rims
const NOZZLE_FIRE := 0.4
const EYES := [Vector2(1.175, 0.128), Vector2(1.228, 1.122), Vector2(1.280, 2.118)]     ## the tie-down eyes in her deck (x, z), and the same on the other side
const UNDERFOOT := "
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float dark = 1.0;
void fragment() {
	// two boots, a hand's width to either side of his middle
	vec2 p = UV * 2.0 - 1.0;
	float d = min(length((p - vec2(0.28, 0.0)) * vec2(1.35, 1.0)), length((p + vec2(0.28, 0.0)) * vec2(1.35, 1.0)));
	float k = clamp(1.0 - d, 0.0, 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = k * k * (3.0 - 2.0 * k) * 0.62 * dark * smoothstep(1.0, 0.85, max(abs(p.x), abs(p.y)));
}
"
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
// sun. `cloud` = 1 when the camera is inside the cloud (all one colour).
// CineWeather's looks: the colours, a moon in place of the sun,
// stars, and the flash of lightning.
uniform vec3 top : source_color = vec3(0.13, 0.33, 0.72);
uniform vec3 mid : source_color = vec3(0.5, 0.71, 0.95);
uniform vec3 low : source_color = vec3(0.9, 0.94, 0.98);
uniform vec3 haze : source_color = vec3(0.9, 0.94, 0.98);
uniform vec3 sun_col : source_color = vec3(1.0, 0.94, 0.82);
uniform vec3 sun_to = vec3(0.4, 0.6, -0.7);
uniform float disc = 1.0;
uniform float moon = 0.0;
uniform float stars = 0.0;
uniform float cloud = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_to = vec3(0.0, 0.2, -1.0);
uniform vec3 flash_col : source_color = vec3(0.78, 0.87, 1.0);

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 c = mix(mid, top, smoothstep(0.0, 0.75, h));
	c = mix(c, low, smoothstep(0.3, -0.1, h));
	float s = max(dot(d, normalize(sun_to)), 0.0);
	// The sun: a hard point in a wide glare. A moon: a pale disc you can look at.
	vec3 sunl = sun_col * (pow(s, 900.0) * 5.0 + pow(s, 30.0) * 0.3 + pow(s, 5.0) * 0.1);
	vec3 moonl = sun_col * (smoothstep(0.99952, 0.9997, s) * 1.5 + pow(s, 420.0) * 0.3 + pow(s, 14.0) * 0.06);
	c += mix(sunl, moonl, moon) * disc;
	if (stars > 0.0) {
		vec3 g = d * 170.0;
		vec3 cell = floor(g);
		float st = step(0.99, hash(cell)) * smoothstep(0.45, 0.08, length(fract(g) - 0.5));
		c += vec3(0.86, 0.91, 1.0) * st * (0.35 + 1.3 * hash(cell + 7.0)) * stars * smoothstep(0.02, 0.3, h);
	}
	c += flash_col * flash * (0.16 + 0.9 * pow(max(dot(d, normalize(flash_to)), 0.0), 2.0)) * smoothstep(-0.4, 0.15, h);
	COLOR = mix(c, haze * (1.0 + flash * 0.9), cloud);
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
uniform float flash = 0.0;       // lightning: the cloud lights up
uniform float land = -100000.0;  // the ground, where she flies low: a bank thins out before it cuts into it
uniform vec4 veil = vec4(0.0);   // fog in front of it: its colour, and how much of the cloud is lost in it
varying float fade;
varying float high;

void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float d = length((VIEW_MATRIX * MODEL_MATRIX[3]).xyz);
	fade = smoothstep(near * 0.3, near, d);
	high = (INV_VIEW_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n1 = texture(noise, UV * 0.5 + seed).r;
	float n2 = texture(noise, UV * 1.6 + seed * 1.9).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float r = length(p * vec2(1.0, 1.2));
	float body = smoothstep(0.98, 0.2, r + (0.5 - n) * 1.2);
	// (gone by the edge of its card, or a dark sky shows the card's square)
	body *= smoothstep(1.0, 0.7, max(abs(p.x), abs(p.y)));
	float top = clamp(0.5 - p.y * 0.6 + (n2 - 0.5) * 0.7, 0.0, 1.0);
	ALBEDO = mix(mix(shade, lit, smoothstep(0.1, 0.8, top)) + vec3(0.78, 0.87, 1.0) * flash * (0.3 + 0.5 * n), veil.rgb, veil.a);
	ALPHA = body * alpha * fade * smoothstep(land, land + 14.0, high);
}
"

const DECK_SHADER := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The cloud tops far below: a white sea that slides by under the gunship.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.75, 0.88);
// Light coming up through the cloud from the ground (a city, lava).
uniform vec3 glow : source_color = vec3(0.0, 0.0, 0.0);
uniform float glow_n = 0.0;
uniform float flash = 0.0;
uniform float slide = 0.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = vec2(at.x, at.z - slide);
	float n = texture(noise, uv * 0.0011).r * 0.6 + texture(noise, uv * 0.0043 + 0.37).r * 0.3 + texture(noise, uv * 0.017).r * 0.1;
	vec3 c = mix(shade, lit, smoothstep(0.32, 0.68, n));
	if (glow_n > 0.0) {
		float g = texture(noise, uv * 0.0026 + 0.61).r;
		float g2 = texture(noise, uv * 0.021 + 0.13).r;
		c += glow * glow_n * smoothstep(0.5, 0.78, g) * (0.35 + 0.65 * smoothstep(0.38, 0.7, g2));
	}
	ALBEDO = c + vec3(0.78, 0.87, 1.0) * flash * 0.45 * smoothstep(0.3, 0.7, n);
}
"

## Which ride plays before a ground battle.
##   "full"     lock and load, and on the map the clones jump out of the
##              gunship and run to their places
##   "classic"  the plain ride and fly-over, kept as a backup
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
	var front: CineFront       # the ground, in place of the cloud tops (look.front)
	var span := SPAN

	## spread: how far apart everything is (1 = sized for a gunship; a
	## frigate needs three or four times the room). look: CineWeather's row
	## for the cloud's colours (a clear day when left out).
	func _init(spread := 1.0, look: Dictionary = CineWeather.DAY) -> void:
		span = SPAN * spread
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var tex := CineLaat.noise()
		var low := bool(look.front)
		for i in 74:
			var near := i < 10       # thin wisps close by, that cross between the camera and the ship
			var at := Vector3.ZERO
			for tries in 20:
				at = Vector3(rng.randf_range(-250, 250), rng.randf_range(-24, 80) if low else rng.randf_range(-70, 60), rng.randf_range(-SPAN, SPAN))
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
				"alpha": a, "near": 7.0 * spread if near else w * 0.45, "lit": look.puff_lit, "shade": look.puff_shade})
			if low:
				mat.set_shader_parameter("land", CineFront.GROUND)
			m.material_override = mat
			m.extra_cull_margin = w
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			puffs.append([m, at, mat, a])
		if low:
			front = CineFront.new(look)
			add_child(front)
			return
		var deck := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(5000, 5000) * spread
		deck.mesh = pm
		deck.position.y = -92.0 * spread
		deck_mat = CineKit.shader_mat(CineLaat.DECK_SHADER, {"noise": tex, "lit": look.deck_lit, "shade": look.deck_shade,
			"glow": look.deck_glow, "glow_n": float(look.deck_glow_n)})
		deck.material_override = deck_mat
		add_child(deck)

	## Lightning: every piece of cloud lights up (0-1).
	func flash(f: float) -> void:
		for p in puffs:
			(p[2] as ShaderMaterial).set_shader_parameter("flash", f)
		if front != null:
			front.flash(f)
		else:
			deck_mat.set_shader_parameter("flash", f)

	## Where everything is after `travelled` metres of flying.
	func frame(travelled: float) -> void:
		for p in puffs:
			var at: Vector3 = p[1]
			var z := wrapf(at.z + travelled, -span, span)
			(p[0] as MeshInstance3D).position = Vector3(at.x, at.y, z)
			# In and out at the ends of the run, so nothing pops.
			(p[2] as ShaderMaterial).set_shader_parameter("alpha", float(p[3]) * smoothstep(span, span * 0.87, absf(z)))
		if front != null:
			front.frame(travelled)
		else:
			deck_mat.set_shader_parameter("slide", travelled)


## The light over the clouds on a shot: the sky, the haze and the sun.
## look: CineWeather's row (a clear day when left out). Returns the sky's
## material (set_cloud turns the haze up and down).
static func sky(s: CineShot, look: Dictionary = CineWeather.DAY) -> ShaderMaterial:
	var sm := CineKit.shader_mat(SKY_SHADER, {"top": look.top, "mid": look.mid, "low": look.low, "haze": look.haze,
		"sun_col": look.sun_col, "disc": float(look.disc), "moon": float(look.moon), "stars": float(look.stars)})
	var sk := Sky.new()
	sk.sky_material = sm
	s.env.background_mode = Environment.BG_SKY
	s.env.sky = sk
	s.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	s.env.ambient_light_color = look.ambient
	s.env.ambient_light_energy = float(look.ambient_e)
	s.env.glow_intensity = float(look.glow)
	s.env.glow_bloom = 0.0
	s.env.glow_hdr_threshold = float(look.glow_at)
	s.env.fog_enabled = true
	s.env.fog_light_color = look.haze
	s.env.fog_light_energy = 1.0
	s.env.fog_sun_scatter = 0.1
	s.sun.rotation_degrees = look.sun_deg
	s.sun.light_energy = float(look.sun)
	s.sun.light_color = look.sun_light
	s.fill.light_color = look.fill
	s.fill.light_energy = float(look.fill_e)
	s.fill.rotation_degrees = Vector3(55, 60, 0)
	sm.set_shader_parameter("sun_to", s.sun.transform.basis.z)
	s.veil = look.veil
	s.set_meta("fog", float(look.fog))
	set_cloud(s, sm, 0.0)
	return sm


## How deep in the cloud the camera is: 0 = clear air, 1 = nothing but cloud.
static func set_cloud(s: CineShot, sky_mat: ShaderMaterial, cloud: float) -> void:
	cloud = clampf(cloud, 0.0, 1.0)
	s.env.fog_density = lerpf(float(s.get_meta("fog", 0.0016)), 0.085, cloud * cloud)
	s.env.fog_sky_affect = lerpf(0.12, 1.0, cloud)
	sky_mat.set_shader_parameter("cloud", cloud)


# ---------------------------------------------------------------- the gunship

## Keeps every strap in its clone's fist: it runs after the clones have
## posed, so the handle sits exactly in the hand whatever the arm does.
class Straps extends Node3D:
	var ship: Node3D
	var holds: Array = []      # [{rig, anchor (ship space), handle, web}]
	var spare: Array = []      # [{anchor, handle, web, phase, len (how far it hangs: 0.62 if left out)}]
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
				var loose := free_at(h)
				_hang(h, loose[0], loose[1])
				continue
			h["len"] = ((h.anchor as Vector3) - fist).length()
			h["bar"] = inv.basis * (g[1] as Vector3)
			_hang(h, fist, h.bar)
		for sp in spare:
			# An empty strap swings a little on its own, and with the ship.
			var a: Vector3 = sp.anchor
			var sw := Vector3(sin(_t * 2.1 + sp.phase) * 0.05 - lean.z, 0.0, sin(_t * 1.7 + sp.phase * 2.0) * 0.04 + lean.x)
			var fist := a + Vector3(sw.x, -1.0, sw.z).normalized() * float(sp.get("len", 0.62))
			_hang(sp, fist, Vector3(cos(sp.phase), 0.0, sin(sp.phase)))

	## Where a man's strap hangs when he isn't holding it, in ship space:
	## [the middle of its bar, the way the bar lies]. (A hand that reaches for
	## it reaches for this, so it closes on the bar where the bar is.)
	func free_at(h: Dictionary) -> Array:
		var a: Vector3 = h.anchor
		var run: float = h.get("len", a.y - (h.hand as Vector3).y - 0.09)
		var ph := a.x * 7.0 + a.z * 3.0
		var sw := Vector3(sin(_t * 2.1 + ph) * 0.03 - lean.z, 0.0, sin(_t * 1.7 + ph * 2.0) * 0.025 + lean.x)
		return [a + Vector3(sw.x, -1.0, sw.z).normalized() * run, h.get("bar", Vector3(cos(ph), 0.0, sin(ph)))]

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


## The man sat in the open door, holding on so that he can't just slip out. His
## clip sits him with his hands on his knees; this runs after it every frame,
## lays his rifle across his thighs under his left hand and puts his right hand
## on the edge of the door beside him.
class DoorSeat extends Node3D:
	## The aft door's leading edge, measured on the model (ztest/doorpts,
	## ztest/doorprof): a slab 9 cm thick whose end face is at z 1.883; it
	## leans in as it rises, its inner face at x 1.30 at y -0.6 and 0.525 m
	## further in for every metre up. The first 12 cm of the inner face are
	## flat.
	const EDGE_Z := 1.883
	const EDGE_X := 1.30
	const EDGE_Y := -0.6
	const EDGE_LEAN := 0.525
	const HOLD_Y := -0.90          ## how high on the door the middle of his palm is: about his chin, so that his elbow hangs under it (at the top of his helmet, his arm is out level and his forearm bolt upright)
	const HOLD_IN := 0.025         ## how far aft of the door's edge the middle of his palm is: his thumb is clear of the edge
	const HOLD_OFF := 0.004        ## his palm's skin off the face
	const HOLD_TILT := 25.0        ## degrees his fingers lean aft of straight up the door, in line with his forearm
	const HOLD_ELBOW := Vector3(-0.45, -0.9, 0.1)   ## his elbow: down, and a little out to that side
	const HOLD_GRIP := 0.2         ## his fingers lie almost flat on the door
	const HOLD_THUMB := 1.0        ## his thumb hooks round its edge
	const LAP_ALONG := 0.42        ## how far down his thighs the rifle lies (0 hip, 1 knee)
	## How each gun lies there: its middle above the thigh bones (on top of
	## his armour, not in it), which point along it is between his legs, and
	## where his palm is on it (the gun's own space). "twin": on his thigh.
	const LAPS := {
		"": [0.115, -0.02, Vector3(0.03, 0.0, -0.16)],
		"dc15a": [0.120, -0.10, Vector3(0.036, 0.03, -0.24)],
		"z6": [0.185, 0.05, Vector3(0.09, 0.02, -0.16)],
		"twin": [0.0, 0.0, Vector3(0.095, 0.0, -0.10)],
	}
	const LAP_GRIP := 0.6
	var ship: Node3D
	var rig: TrooperRig
	var sway := Vector2.ZERO       ## his back, swayed from his seat (degrees: x over to his right, y forward; CineLaat.ride)
	var legs := Vector2.ZERO       ## his shins, swung from the knee out over the drop (degrees: his left, his right)

	func _init() -> void:
		process_priority = 10      # after his clip has posed him

	func _process(_delta: float) -> void:
		if rig == null or ship == null or rig.gun_node() == null:
			return
		var S := ship.global_transform
		var B := S.basis.orthonormalized()
		# He rides it from his seat: his back sways, his head stays level, his
		# legs swing a little over the drop. His hands stay where they are, so
		# his arms take it up.
		rig.nudge("spine", sway.y * 0.5, 0.0, sway.x * 0.5)
		rig.nudge("chest", sway.y * 0.5, 0.0, sway.x * 0.5)
		rig.nudge("head", -sway.y * TrooperRig.HEAD_LEVEL, 0.0, -sway.x * TrooperRig.HEAD_LEVEL)
		rig.nudge("l_calf", legs.x)
		rig.nudge("r_calf", legs.y)
		# His right hand on the door beside him, the way a man holds a door
		# frame: the palm forward on its inner face, the fingers up it, the
		# thumb hooked round its edge. (With the palm turned sideways onto the
		# edge's end the wrist bends 56 degrees.)
		# (His elbows are turned the way his arms bend: TrooperRig.hinged.)
		rig.hinged = {"l": true, "r": true}
		var up_edge := Vector3(-EDGE_LEAN, 1.0, 0.0).normalized()           # up the door's face
		var palm := Vector3(1.0, EDGE_LEAN, 0.0).normalized()                # out through the door, from its inner face
		var corner := Vector3(EDGE_X - EDGE_LEAN * (HOLD_Y - EDGE_Y), HOLD_Y, EDGE_Z)   # the edge's inner corner at his hand's height
		var tilt := deg_to_rad(HOLD_TILT)
		var fingers := up_edge * cos(tilt) + Vector3(0.0, 0.0, 1.0) * sin(tilt)
		var thumb_side := fingers.cross(palm).normalized()
		var at := corner - thumb_side * HOLD_IN - palm * HOLD_OFF
		rig.lay_hand("r", S * at, B * fingers, B * palm, HOLD_ELBOW, HOLD_GRIP, HOLD_THUMB)
		# What he carries lies there: an ARC's pistols are in their holsters.
		var small := rig.gun in ["twin", "dc17"]
		rig.carry = "away" if small else ""
		# His rifle across his thighs, muzzle to his left, flat on its side
		# with its top to his belly, so the grip lies along the top of his
		# right thigh. (Rolled 70 degrees and 3.5 cm lower, the grip is inside
		# his leg.)
		var lh := rig.bone_pos("l_thigh")
		var lk := rig.bone_pos("l_calf")
		var rh := rig.bone_pos("r_thigh")
		var rk := rig.bone_pos("r_calf")
		var lm := lh.lerp(lk, LAP_ALONG)
		var rm := rh.lerp(rk, LAP_ALONG)
		var barrel := (lm - rm).normalized()                                # his right to his left
		var fwd := ((lk - lh) + (rk - rh)).normalized()                     # along his thighs, to the knees
		fwd = (fwd - barrel * fwd.dot(barrel)).normalized()
		var top := barrel.cross(fwd).normalized()                           # up off his thighs
		if top.dot(B.y) < 0.0:
			top = -top
		var gb := Basis.looking_at(barrel, -fwd)
		var lap: Array = LAPS.get(rig.gun, LAPS[""])
		var gt := Transform3D(gb, (lm + rm) * 0.5 + top * float(lap[0]) - gb * Vector3(0.0, 0.0, float(lap[1])))
		if not small:
			rig.gun_rest = rig.global_transform.affine_inverse() * gt
			rig.gun_node().transform = rig.gun_rest
		# His left hand over it, the fingers round its far side.
		var lf := (fwd * 0.8 - barrel * 0.45 - top * 0.25).normalized()
		rig.lay_hand("l", gt * (lap[2] as Vector3), lf, -top, Vector3(0.7, -0.5, -0.3), LAP_GRIP)


## One strap: a grab bar on a triangle of webbing. Returns {handle, web}.
static func _strap(parent: Node3D) -> Dictionary:
	var dark := Models.mat(Color("23262b"), 0.2, 0.6)
	var cloth := Models.mat(Color("6d6a5c"), 0.0, 0.9)
	var handle := Node3D.new()
	parent.add_child(handle)
	var bar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0105
	cm.bottom_radius = 0.0105
	cm.height = 0.128
	cm.radial_segments = 8
	cm.rings = 1
	bar.mesh = cm
	bar.rotation_degrees.z = 90
	bar.material_override = dark
	handle.add_child(bar)
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var run := Vector2(0.056, GRIP_RISE).length()
		bm.size = Vector3(0.006, run + 0.01, 0.024)
		leg.mesh = bm
		leg.position = Vector3(side * 0.031, GRIP_RISE * 0.5, 0)
		leg.rotation.z = side * atan2(0.056, GRIP_RISE)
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
## Meta: "straps" (the Straps node), "rigs", "underfoot", "lamp", "lamp_mat".
static func gunship(party: Array, lively := false) -> Node3D:
	var ship := Node3D.new()
	ship.name = "gunship"
	var model := Models.load_model(MODELS)
	if model != null:
		ship.add_child(model)
	var n := 0
	for at in NOZZLES:
		n += 1
		# (each by its own name: a second "engine" is renamed to something
		# no throttle finds, and burned all through the loading scene)
		var burn := CineKit.engine(at, NOZZLE_R, Color(0.62, 0.84, 1.0), float(n) * 2.3, NOZZLE_FIRE)
		burn.name = "engine%d" % n
		ship.add_child(burn)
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
		var rig := TrooperRig.create(CLONE, Color.WHITE, TrooperRig.look_for(t))
		rig.position = Vector3(float(spot[0]), FLOOR, float(spot[1]))
		rig.rotation.y = deg_to_rad(float(spot[2]))
		if sit:
			# Sat on the sill: the clip sits him SEAT above his feet.
			rig.position.y = FLOOR - SEAT
			rig.anim_set = "hub"
			rig.anim = "sitting_idle"
			if rig.gun in ["twin", "dc17"]:      # (in their holsters from the first picture on)
				rig.carry = "away"
			var seat := DoorSeat.new()
			seat.ship = ship
			seat.rig = rig
			ship.set_meta("seat", seat)
		else:
			rig.pose = "strap"
			rig.head_turn = float(spot[3])
			rig.snap_pose()
			# His free hand: up and a little out to that side, just in front of him,
			# high and far enough out that he hangs from it with an open elbow and
			# doesn't hold a fist by his ear.
			var hand := rig.transform * Vector3(0.3, 1.75, 0.28)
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
		if t.get("shutdown_key", false):
			SoiKey.new().on_belt(rig)
		rigs.append(rig)
	for i in SPARE.size():
		var sp := _strap(straps)
		sp["anchor"] = Vector3(float(SPARE[i][0]), ROOF, float(SPARE[i][1]))
		sp["phase"] = float(i) * 2.4 + 0.7
		straps.spare.append(sp)
	ship.add_child(straps)     # after the clones: it follows their hands
	if ship.has_meta("seat"):
		ship.add_child(ship.get_meta("seat") as Node)
	ship.set_meta("straps", straps)
	ship.set_meta("rigs", rigs)
	ship.add_child(_eyes())
	var under := FloorShade.new(rigs)
	ship.add_child(under)
	ship.set_meta("underfoot", under)
	if lively:
		# One of them looks down and shuffles his feet; another has his rifle
		# at the high ready (see _bay_life).
		for part in [["feet", FEET_CAST], ["ready", READY_CAST]]:
			for want in part[1]:
				var found := false
				for h in straps.holds:
					# (a carbine is what one hand can hold up like that)
					if int(h.get("spot", -1)) == int(want) and not h.has("role") and (part[0] != "ready" or (h.rig as TrooperRig).gun == ""):
						h["role"] = part[0]
						found = true
				if found:
					break
	return ship


## The six tie-down eyes in her deck. The model has a black, mirror-smooth spot
## for each (roughness 0), which shows as a white splinter against a bright sky.
static func _eyes() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.036
	cap.bottom_radius = 0.044
	cap.height = 0.008
	cap.radial_segments = 14
	cap.rings = 0
	for at: Vector2 in EYES:
		for side: float in [-1.0, 1.0]:
			st.append_from(cap, 0, Transform3D(Basis.IDENTITY, Vector3(at.x * side, FLOOR + 0.005, at.y)))
	var m := MeshInstance3D.new()
	m.name = "Eyes"
	m.mesh = st.commit()
	m.material_override = Models.mat(Color(0.13, 0.13, 0.135), 0.4, 0.62)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The dark under each man's boots, where the sky's light doesn't get: he stands
## on the deck by it when there is no sun to throw his shadow. It goes where he
## goes, and is there only while he stands in the bay.
class FloorShade extends Node3D:
	const SILL := 1.34             ## her open side: nothing lies out past it
	var men: Array = []            ## whose boots they are (TrooperRig), as in Meta "rigs"
	var patches: Array = []        ## his patch, null for the man sat on the sill
	var _dark: Array = []

	func _init(rigs: Array) -> void:
		name = "FloorShade"
		process_priority = 10      # (after CineHangar.Boarding has moved them)
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 0.82)
		q.orientation = PlaneMesh.FACE_Y
		for r: TrooperRig in rigs:
			var m: MeshInstance3D = null
			if r.position.y > FLOOR - 0.01:
				m = MeshInstance3D.new()
				m.mesh = q
				m.material_override = CineKit.shader_mat(UNDERFOOT)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(m)
			men.append(r)
			patches.append(m)
			_dark.append(1.0)
		_process(0.0)

	func _process(_delta: float) -> void:
		for i in men.size():
			var m: MeshInstance3D = patches[i]
			if m == null:
				continue
			var r: TrooperRig = men[i]
			var at := r.position
			var k := smoothstep(SILL, SILL - 0.4, absf(at.x)) * smoothstep(0.3, 0.04, at.y - FLOOR) if r.visible else 0.0
			m.visible = k > 0.01
			if not m.visible:
				continue
			m.position = Vector3(at.x, FLOOR + 0.007, at.z)
			m.rotation.y = r.rotation.y
			if absf(k - float(_dark[i])) > 0.01:
				_dark[i] = k
				(m.material_override as ShaderMaterial).set_shader_parameter("dark", k)


## The bay lamp: 0 = red, 1 = green.
static func set_lamp(ship: Node3D, go: float) -> void:
	var c := Color(1.0, 0.25, 0.2).lerp(Color(0.3, 1.0, 0.4), clampf(go, 0.0, 1.0))
	(ship.get_meta("lamp") as OmniLight3D).light_color = c
	(ship.get_meta("lamp_mat") as StandardMaterial3D).albedo_color = c.lerp(Color.WHITE, 0.25)


## A jolt now and then, so that she isn't steady: the air drops her and catches
## her again. JOLTS: when, on the ride's own clock (it starts again after
## JOLT_LOOP seconds), how hard (0 to 1), and which way it knocks her over and
## nose down (-1 to 1). The hard ones fall where we are in the bay with the men
## and where we look in at them through her door; the close-ups get light ones.
## They come at no regular time, and few of them (a dozen at even gaps sets the
## men bobbing to a beat). JOLT_DROP, JOLT_ROLL, JOLT_PITCH: how far the hardest
## drops her (metres) and turns her (degrees).
## All of it comes off the shot's clock, so a shot replays the same.
const JOLTS := [
	[1.3, 0.5, 0.7, -0.5],
	[5.2, 0.3, -0.4, 0.5], [9.6, 0.3, 0.6, -0.2],
	[12.6, 0.85, -0.7, 0.4], [14.1, 0.3, 0.5, -0.4],
	[18.6, 0.7, 0.6, -0.4],
	[22.8, 0.5, -0.6, 0.2], [24.0, 0.45, 0.4, -0.5],
]
const JOLT_LOOP := 27.0
const JOLT_DROP := 0.06
const JOLT_ROLL := 1.7
const JOLT_PITCH := 0.8
## What the men aboard do about her. No two men do the same, or at the same
## time: every number below is the middle of what each man has of it, and what he
## does on his own drifts and happens at no regular time (_drift, _stood).
## Degrees: how far a man's legs lean against the deck and how far his back goes
## on after them (parts of the deck's own tilt), how late his back is (seconds),
## how far his hips slide when he changes the leg he stands on, his soft knees
## and how much further the one he is not standing on eases, how far out each
## boot stands (metres), and what the hardest jolt does to his knees and to his
## back (to the one man in a few whose knees take it: most take it in the back).
const BODY_LEGS := 0.32
const BODY_BACK := 0.28
const BODY_LATE := 0.36
const BODY_SHIFT := 2.8
const BODY_KNEES := [5.5, 8.0]
const BODY_STANCE := 0.045
const BODY_JOLT := [11.0, 5.0, 4.5]


## A number from 0 to 1 that is a man's (or a jolt's) own.
static func _own(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 4.1) * 43758.5453, 1.0)


## Smooth noise: a number that wanders between about -1 and 1 and never
## repeats, changing its mind about once for every 1 of `x`.
static func _wander(x: float, key: float) -> float:
	var i := floorf(x)
	var f := x - i
	var g0 := _own(i * 1.31 + key * 7.7) * 2.0 - 1.0
	var g1 := _own((i + 1.0) * 1.31 + key * 7.7) * 2.0 - 1.0
	var u := f * f * f * (f * (f * 6.0 - 15.0) + 10.0)
	return lerpf(g0 * f, g1 * (f - 1.0), u) * 4.2


## What a man does on his own: it drifts, with no beat to it (two layers of
## noise). `key`: whose it is, and which of his.
static func _drift(t: float, key: float) -> float:
	return tanh(_wander(t + key * 31.7, key) * 0.72 + _wander(t * 2.7 + key * 17.3, key + 5.0) * 0.28)


## Which leg a man stands on at `t`, from -1 to 1: he stands as he is for a
## while and then shifts, now a little and now right over onto the other
## leg, at no regular time. `every`: seconds from one shift to the next,
## about. With `legs` false it is any other way he holds himself (how far
## he slouches, which way his shoulders are turned): held, then changed.
static func _stood(t: float, key: float, every: float, legs := true) -> float:
	var x := t / every + key * 3.7
	var k := floorf(x)
	var f := x - k
	var start := 0.08 + 0.5 * _own(k * 1.7 + key * 2.3)
	var took := minf((0.7 + 1.0 * _own(k * 2.9 + key * 1.1)) / every, 0.97 - start)
	# (Quicker to start than to settle.)
	var u := pow(clampf((f - start) / took, 0.0, 1.0), 0.75)
	var e := u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	return lerpf(_stood_on(k - 1.0, key, legs), _stood_on(k, key, legs), e)


## (A change of legs is more often than not onto the other one.)
static func _stood_on(k: float, key: float, legs: bool) -> float:
	var r := _own(k * 5.3 + key * 9.1)
	if not legs:
		return r * 2.0 - 1.0
	var other := 1.0 if int(k) % 2 == 0 else -1.0
	return other * (1.0 if _own(k * 3.9 + key * 4.7) < 0.85 else -1.0) * (0.35 + 0.65 * r)


## A push that comes on, holds and wears off (0 to 1): a man knocked onto his
## other leg stays on it a while.
static func _held(age: float, on: float, hold: float, off: float) -> float:
	return smoothstep(0.0, on, age) * (1.0 - smoothstep(on + hold, on + hold + off, age))


## How a man takes a knock (0 to 1 and back): quick to give, slower to come back,
## and he does not ring like a spring (a bounce makes him look wound up).
## `peak`: seconds until the most of it. `over`: how far he comes back past where
## he was before he settles (0 to 0.3).
static func _took(age: float, peak: float, over := 0.0) -> float:
	if age <= 0.0:
		return 0.0
	var x := age / peak
	var out := x * x * exp(2.0 * (1.0 - x))
	if over > 0.0:
		var y := maxf(age - peak * 1.6, 0.0) / (peak * 1.7)
		out -= over * y * y * exp(2.0 * (1.0 - y))
	return out


## A knock that rings and dies: nothing at 0, its most at about a quarter of
## `period`, back past nothing and gone in a few `fade`s. About 1 at its
## most. (It comes on over a few frames: a body does not start at full speed.)
static func _ring(age: float, period: float, fade: float) -> float:
	if age <= 0.0:
		return 0.0
	return sin(age * TAU / period) * exp(-age / fade) * (1.0 - exp(-age / 0.07)) * 1.9


## The jolts still being felt at `t`: [[seconds since, how hard, which way
## it knocks her over, which way it pitches her, which jolt it is], ...].
static func _jolts(t: float) -> Array:
	var out := []
	var lap := floorf(t / JOLT_LOOP)
	for back in 2:
		for n in JOLTS.size():
			var j: Array = JOLTS[n]
			var age := t - (float(j[0]) + (lap - float(back)) * JOLT_LOOP)
			if age > 0.0 and age <= 4.5:
				out.append([age, j[1], j[2], j[3], float(n) + (lap - float(back)) * 31.0])
	return out


## How the deck is turned at `t`, before a turn's bank and dive: radians
## about x (nose down) and z (over), as one vector.
static func _deck(t: float) -> Vector3:
	var roll := _swell(t).z + _chop(t).z
	var pitch := _swell(t).x + _chop(t).x
	for j in _jolts(t):
		roll += JOLT_ROLL * float(j[1]) * float(j[2]) * _ring(float(j[0]), 0.9, 0.32)
		pitch += JOLT_PITCH * float(j[1]) * float(j[3]) * _ring(float(j[0]), 0.8, 0.3)
	return Vector3(deg_to_rad(pitch), 0.0, deg_to_rad(roll))


## Her long slow roll (degrees: nose down, 0, over): every man aboard leans
## against it, more or less.
static func _swell(t: float) -> Vector3:
	return Vector3(1.3 * sin(t * 0.7 + 1.0), 0.0, 3.2 * sin(t * 0.9 + 0.4))


## The quicker rocking on top of it, which gets to each man differently.
static func _chop(t: float) -> Vector3:
	return Vector3(0.5 * sin(t * 1.9), 0.0, 1.3 * sin(t * 2.3))


## How far up she is at `t`: her slow bob, and the jolts.
static func _heave(t: float) -> float:
	var y := 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0)
	for j in _jolts(t):
		y -= JOLT_DROP * float(j[1]) * _ring(float(j[0]), 0.7, 0.28)
	return y


## Fly the gunship for one frame: she sits at `at`, rolls and pitches in
## the rough air (plus `bank` and `dive` degrees of a turn) and is jolted now
## and then, and the men ride it with their hands on the straps.
static func ride(ship: Node3D, t: float, at := Vector3.ZERO, bank := 0.0, dive := 0.0, knocks = null) -> void:
	var turn := Vector3(deg_to_rad(dive), 0.0, deg_to_rad(bank))
	var deck := _deck(t) + turn
	ship.position = at + Vector3(0.05 * sin(t * 0.8), _heave(t), 0)
	ship.rotation = deck
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	# Loose things stay nearer upright than the deck does.
	var against := -deck * 0.6
	var straps: Straps = ship.get_meta("straps")
	straps.lean = against
	# (`knocks`: what the men feel in place of her own jolts, in a ship
	# that is not thrown about as she is: the attack shuttle's lift.)
	var jolts: Array = _jolts(t) if knocks == null else knocks
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		var yaw := rig.rotation.y
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var left := Vector3(cos(yaw), 0, -sin(yaw))
		var seed := rig.position.x * 5.0 + rig.position.z * 3.0
		# The stiff body, all of him leaning as one piece from his feet: a
		# close-up that was tuned on it asks for it.
		var own := Vector3(sin(t * 1.3 + rig.position.z * 3.0), 0, sin(t * 1.05 + rig.position.x * 2.0 + rig.position.z)) * deg_to_rad(1.2)
		var w := against + own
		h["stiff"] = Vector2(rad_to_deg(w.dot(fwd)), rad_to_deg(w.dot(left)))
		h["stiff_hand"] = X * ((h.hand as Vector3) + Vector3(-w.z, 0, w.x) * 1.1)
		# A body that gives. His legs lean against the deck and his back goes on
		# after them, later. How much, how late and at what pace is each man's own.
		var late := 0.02 + 0.26 * _own(seed * 1.9)
		var much := 0.7 + 0.6 * _own(seed * 2.7)
		var pace := 0.75 + 0.55 * _own(seed * 6.1)
		# He leans against her long roll, now a little behind it and now
		# catching up; her quicker rocking gets to some men and not others;
		# and a jolt each man takes his own way, below.
		var when := t - late - 0.06 + 0.5 * _drift(t * pace * 0.37, seed + 9.0)
		var holds := 1.0 + 0.45 * _drift(t * pace * 0.24, seed + 10.0)
		var rough := 0.15 + 1.0 * _own(seed * 9.7)
		var slack := 0.5 * _own(seed * 10.9)
		var after := BODY_LATE * (0.6 + 0.9 * _own(seed * 8.9))
		var legs := -((_swell(when) + _chop(when - slack) * rough) * (PI / 180.0) + turn) * BODY_LEGS * (0.55 + 0.8 * _own(seed * 7.3)) * holds
		var back := -((_swell(when - after) + _chop(when - slack - after) * rough) * (PI / 180.0) + turn) * BODY_BACK * (0.5 + 0.9 * _own(seed * 3.7)) * holds
		# He is never quite still on his feet, either.
		legs += fwd * deg_to_rad(1.5 * _drift(t * pace * 0.31, seed + 7.0)) + left * deg_to_rad(1.2 * _drift(t * pace * 0.27, seed + 8.0))
		# He hangs from his strap and slouches a little. He holds himself
		# one way for a while and then another (people do not sway like
		# reeds: they settle, and shift), and drifts a little about that.
		var slouch := _stood(t, seed + 11.0, 4.2 + 3.0 * _own(seed * 12.1), false)
		var turned := _stood(t, seed + 12.0, 5.0 + 3.5 * _own(seed * 13.3), false)
		back += fwd * deg_to_rad(1.8 * _drift(t * pace * 0.42, seed + 1.0))
		back += left * deg_to_rad(1.0 + 3.0 * _own(seed * 4.3) + 2.2 * slouch + 1.6 * _drift(t * pace * 0.36, seed + 2.0))
		var twist := 3.5 * turned + 1.4 * _drift(t * pace * 0.3, seed + 3.0)
		var arm := Vector2(0.06 * _drift(t * pace * 0.5, seed + 4.0), 0.05 * _drift(t * pace * 0.45, seed + 5.0))
		var soft := float(BODY_KNEES[0]) * much + 2.0 * _drift(t * pace * 0.33, seed + 6.0)
		# He stands on one leg more than the other and shifts when he
		# feels like it (and a jolt can put him on the other one).
		var side := _stood(t, seed, 3.4 + 3.2 * _own(seed * 5.1))
		var knee_l := 0.0
		var knee_r := 0.0
		var nod := 0.0
		for j in jolts:
			# A jolt, as this man takes this one: when, how much of it in
			# his knees (little, for most), in his back and across his
			# shoulders, and how fast he gets over it.
			var mine := seed * 3.3 + float(j[4]) * 7.1
			var age := float(j[0]) - late - 0.22 * _own(mine)
			var hard := float(j[1]) * much
			var quick := 0.8 + 0.6 * _own(mine + 5.0)
			var give := float(BODY_JOLT[0]) * hard * pow(_own(mine + 1.0), 2.0) * 1.3 * _took(age, 0.27 * quick, 0.25 * _own(mine + 9.0))
			var uneven := _own(mine + 2.0) - 0.5
			knee_l += give * (1.0 + uneven)
			knee_r += give * (1.0 - uneven)
			var fold := (0.3 + 0.9 * _own(mine + 3.0)) * float(BODY_JOLT[1]) * hard
			back += left * deg_to_rad(fold * _took(age - 0.07, 0.31 * quick, 0.2 * _own(mine + 10.0)))
			var whip := Vector3(float(j[3]) * 0.6, 0.0, float(j[2])) * deg_to_rad((0.4 + 0.9 * _own(mine + 4.0)) * float(BODY_JOLT[2]) * hard * _took(age - 0.1, 0.32 * quick, 0.3 * _own(mine + 11.0)))
			back -= whip
			legs += whip * 0.3
			twist += 3.0 * hard * float(j[2]) * (_own(mine + 8.0) - 0.3) * _took(age - 0.15, 0.36 * quick, 0.2)
			var swing := Vector3(-float(j[2]), 0.0, float(j[3]) * 0.6) * 0.06 * hard * _ring(age - 0.22, 1.4 * quick, 0.6)
			arm += Vector2(swing.dot(left), swing.dot(fwd))
			nod += fold * 0.8 * _took(age - 0.18, 0.3 * quick, 0.2)
			side += (1.0 if _own(mine + 6.0) > 0.5 else -1.0) * hard * 1.3 * _own(mine + 7.0) * _held(age - 0.15, 0.5, 1.2, 2.2)
		side = clampf(side, -1.0, 1.0)
		var shift := deg_to_rad(BODY_SHIFT) * side * (0.6 + 0.6 * _own(seed * 5.9))
		legs += fwd * shift
		back -= fwd * shift * 0.85
		twist += 2.5 * side
		knee_l = maxf(knee_l + soft + float(BODY_KNEES[1]) * maxf(side, 0.0), 1.0)
		knee_r = maxf(knee_r + soft + float(BODY_KNEES[1]) * maxf(-side, 0.0), 1.0)
		rig.ride = Vector2(rad_to_deg(legs.dot(fwd)), rad_to_deg(legs.dot(left)))
		rig.bend = Vector2(rad_to_deg(back.dot(fwd)), rad_to_deg(back.dot(left)))
		rig.twist = twist
		rig.knees = Vector2(knee_l, knee_r)
		rig.stance = BODY_STANCE
		rig.arm_sway = arm
		rig.loose = 1.0
		h["nod"] = nod
		# Now and then a man looks round at the sky or at his mates.
		rig.head_turn = float(h.head) + 13.0 * sin(t * 0.42 + seed) * smoothstep(0.1, 0.8, sin(t * 0.19 + seed * 1.7))
		# His hand goes with his shoulder a little: the strap swings from
		# its anchor.
		var top := float(CLONE) * TrooperRig.SHOULDER_AT
		var waist := float(CLONE) * TrooperRig.HIP_AT
		var go := Vector3(-(legs.z * top + back.z * (top - waist)), 0.0, legs.x * top + back.x * (top - waist)) * 0.6
		rig.hand_targets = [X * ((h.hand as Vector3) + go)]
	# The man sat in her door sways from his seat.
	if ship.has_meta("seat"):
		var seat: DoorSeat = ship.get_meta("seat")
		var srig: TrooperRig = seat.rig
		var syaw := srig.rotation.y
		var sfwd := Vector3(sin(syaw), 0, cos(syaw))
		var sleft := Vector3(cos(syaw), 0, -sin(syaw))
		var swhen := t - 0.3 + 0.3 * _drift(t * 0.33, 45.0)
		var sback := -((_swell(swhen) + _chop(swhen - 0.2) * 0.6) * (PI / 180.0) + turn) * 0.8
		sback += sfwd * deg_to_rad(3.0 * _drift(t * 0.4, 41.0)) + sleft * deg_to_rad(3.4 * _drift(t * 0.34, 42.0))
		var bounce := 0.0
		for j in jolts:
			var age := float(j[0]) - 0.06
			var smine := 3.1 + float(j[4]) * 7.1
			bounce += float(j[1]) * _took(age, 0.26, 0.2)
			sback += sleft * deg_to_rad(6.0 * float(j[1]) * (0.5 + 0.7 * _own(smine)) * _took(age - 0.05, 0.32, 0.2))
			sback -= Vector3(0.0, 0.0, float(j[2])) * deg_to_rad(4.5 * float(j[1]) * (0.5 + 0.7 * _own(smine + 1.0)) * _took(age - 0.1, 0.34, 0.3))
		seat.sway = Vector2(rad_to_deg(sback.dot(sfwd)), rad_to_deg(sback.dot(sleft)))
		seat.legs = Vector2(-3.0 + 3.5 * _drift(t * 0.6, 43.0) - 5.0 * bounce, -3.0 + 3.5 * _drift(t * 0.52, 44.0) - 4.0 * bounce)


# ---------------------------------------------------------------- lock and load

## Lock and load, after the ARC trooper scene in the 2003 Clone Wars: between the
## gunship coming out of the cloud and the look in at the men, four close-ups of
## them getting ready. A helmet comes up and round in one move, a wrist comlink
## (the model's own, on the right forearm) is switched off with one tap, a rifle
## comes up and rolls over in one move to be looked at, a hand closes on a strap.
## Everything moves the way a joint does: slow out, slow in (TrooperRig.ease),
## the head a little behind the hands.
## LOAD_CUTS is when each one ends, in seconds from the first; LOAD_CAST is
## who plays it (places in SPOTS, the first one aboard).
const LOAD_CUTS := [1.5, 3.4, 6.1, 7.4]
const LOAD_CAST := [[0], [3, 1, 0], [4, 0], [1, 0]]
const WRIST_GREEN := Color(0.3, 1.0, 0.45)
const WRIST_AMBER := Color(1.0, 0.62, 0.18)
const TAP_AT := 1.02          ## seconds into the comlink close-up that the button goes down
const TAP_SLANT := 0.66       ## how steeply his finger comes down on the button (radians off the pad's face)
const LOOK_UP := [1.5, 2.3]   ## ...and when he looks up from it to his men, if he has something to say to them


## The lights of the comlink close-up: a green one on the small square of
## the clone model's own forearm pad, and an amber one on the button he
## presses. Like the straps, they are placed after the clones are posed
## (process_priority 10).
class Kit extends Node3D:
	## The clone model's own comlink: a raised pad on the RIGHT forearm, on the
	## bone's -Z side, with six buttons in two columns at its wrist end and one small
	## square at its elbow end. Measured from the model's own vertices (ztest/pad3):
	## [how far along the forearm from the elbow, in forearm lengths; metres across
	## it (the bone's Y); metres out from the bone], each the middle of that square's
	## face.
	const ARM := "r"
	const LIGHT_AT := [0.480, 0.00225, 0.04155]    # the small square: its light
	const BUTTON_AT := [0.782, 0.01045, 0.0297]    # the button he presses (middle row, the column nearer the camera)
	const LIGHT_SIZE := Vector2(0.0185, 0.0185)    # (along the arm, across it)
	const BUTTON_SIZE := Vector2(0.0195, 0.0138)
	## The pad's face is one flat plane, tilted: it falls away towards the
	## wrist, and rises across the arm (both as slopes).
	const FALL := 0.158
	const RISE := 0.125
	var cam: Camera3D
	var wrist: Node3D
	var wrist_rig: TrooperRig
	var light: MeshInstance3D
	var light_mat: StandardMaterial3D
	var button: MeshInstance3D
	var button_mat: StandardMaterial3D
	var wrist_lamp: OmniLight3D

	func _init() -> void:
		process_priority = 10
		wrist = Node3D.new()
		wrist.visible = false
		add_child(wrist)
		light = _square(LIGHT_SIZE, CineLaat.WRIST_GREEN)
		light_mat = light.material_override
		button = _square(BUTTON_SIZE, CineLaat.WRIST_AMBER)
		button_mat = button.material_override
		wrist_lamp = OmniLight3D.new()
		wrist_lamp.light_color = CineLaat.WRIST_GREEN
		wrist_lamp.omni_range = 0.3
		wrist_lamp.light_energy = 0.0
		wrist_lamp.shadow_enabled = false
		wrist.add_child(wrist_lamp)
		state(0.0, 0.0, 0.0)

	## A lit square that lies on one of the pad's own (it shows only while lit).
	func _square(size: Vector2, c: Color) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(size.x, 0.0006, size.y)
		m.mesh = box
		var mat := CineLaat.glow_mat(c, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.top_level = true
		wrist.add_child(m)
		return m

	## A place on the pad's face, `lift` metres off it (world space; x runs
	## along the pad towards the wrist, y is out of its face).
	func place(at: Array, lift := 0.0) -> Transform3D:
		var a := wrist_rig.bone_pos(ARM + "_fore")
		var b := wrist_rig.bone_pos(ARM + "_hand")
		var g := wrist_rig.bone_basis(ARM + "_fore")
		var axis := (b - a).normalized()
		var out := -g.z
		var n := (out + axis * FALL - g.y * RISE).normalized()
		var along := (axis - out * FALL).normalized()
		var p := a + axis * a.distance_to(b) * float(at[0]) + g.y * float(at[1]) + out * float(at[2])
		return Transform3D(Basis(along, n, along.cross(n)), p + n * lift)

	func _process(_delta: float) -> void:
		if wrist.visible and wrist_rig != null:
			light.global_transform = place(LIGHT_AT, 0.0007)
			button.global_transform = place(BUTTON_AT, 0.0007)
			wrist_lamp.global_position = place(LIGHT_AT, 0.035).origin

	## Where a fingertip is `above` metres over the button (world space).
	func button_point(above: float) -> Vector3:
		return place(BUTTON_AT, TrooperRig.FINGER_R + above).origin

	## lit: the set's light (0 dark, 1 on). press: how far the button is
	## down (0-1). t: the clock (the light breathes a little while it is on).
	func state(lit: float, press: float, t: float) -> void:
		var on := lit * (0.8 + 0.2 * sin(t * 7.0))
		light_mat.emission_energy_multiplier = 2.6 * on
		light_mat.albedo_color = Color(CineLaat.WRIST_GREEN, clampf(lit * 1.5, 0.0, 1.0))
		# The button glows faintly while the set is on, and flares under the finger.
		var glow := lit * 0.7 + press * lit * 2.4
		button_mat.emission_energy_multiplier = glow
		button_mat.albedo_color = Color(CineLaat.WRIST_AMBER, clampf(lit * 0.75 + press * lit, 0.0, 1.0))
		wrist_lamp.light_energy = lit * 0.1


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
		rig.act = {}
		rig.carry = ""
		rig.strap_grip = 1.0
		rig.head_nod = 0.0
		rig.head_tilt = 0.0
		rig.chest_turn = 0.0
		rig.chest_lean = 0.0
		rig.head_free = 1.0
		rig.over_w = 0.0
		rig.heel = {}
		h["free"] = false
	if kit != null:
		kit.wrist.visible = false


static func _ease(u: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0))


## A value that goes from key to key the way a joint does, easing out of one
## and into the next. keys: [[seconds, value], ...] in order; a value is a
## number or a Vector3. Two keys with the same value make a hold.
static func _track(t: float, keys: Array) -> Variant:
	if t <= float(keys[0][0]):
		return keys[0][1]
	for i in range(1, keys.size()):
		if t < float(keys[i][0]):
			return lerp(keys[i - 1][1], keys[i][1], TrooperRig.ease(t, float(keys[i - 1][0]), float(keys[i][0])))
	return keys[-1][1]


## _track with the times and the values given apart, so several values can
## share one set of times and so move as one.
static func _keys(t: float, times: Array, values: Array) -> Variant:
	var keys := []
	for i in times.size():
		keys.append([times[i], values[i]])
	return _track(t, keys)


## The close-ups, `tl` seconds in (`t` is the whole shot's clock).
## `cuts`: when each close-up ends (LOAD_CUTS, or longer ones: see drop()).
## `lead`: seconds the comlink close-up waits with the set lit before his
## hand comes over (a line is coming in over it), `looks`: he looks up at his
## men once it is off (he has something to say), `boss`: the man on the
## comlink is the one who leads them.
static func _lock_and_load(s: CineShot, ship: Node3D, kit: Kit, tl: float, t: float, cuts: Array = LOAD_CUTS, lead := 0.0, looks := false, boss := false) -> void:
	ride(ship, t)
	_at_ease(ship, kit)
	var straps: Straps = ship.get_meta("straps")
	if straps.holds.is_empty():
		return
	var beat := 0
	while beat < cuts.size() - 1 and tl >= float(cuts[beat]):
		beat += 1
	var from := 0.0 if beat == 0 else float(cuts[beat - 1])
	var tb := tl - from                 # seconds into this close-up
	var u := clampf(tb / (float(cuts[beat]) - from), 0.0, 1.0)
	var h: Dictionary = _actor(straps, [0] if boss and beat == 1 else LOAD_CAST[beat])
	var rig: TrooperRig = h.rig
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	var L := X * rig.transform        # his own space (x to his left, z the way he faces) to the world
	# The man in the close-up keeps the stiff body it was tuned on (the men
	# behind him ride it loose: see ride()).
	rig.loose = 0.0
	rig.ride = h.stiff
	rig.hand_targets = [h.stiff_hand]
	_bay_life(ship, t, -1000.0)
	var bob := sin(t * 1.1) * 0.01
	kit.cam = s.cam
	s.shake = 0.05
	rig.head_free = 0.0
	var hang := Vector3(0.0, -0.8, 0.6)      # the rifle in one hand, muzzle at the deck
	match beat:
		0:
			# A helmet: his head comes up from his kit and round to the light,
			# up and round together in one move, his shoulders a beat behind.
			var m := TrooperRig.ease(tb, 0.22, 1.08)
			rig.head_nod = lerpf(18.0, -5.0, m)
			rig.head_turn = lerpf(15.0, -26.0, m)
			rig.head_tilt = lerpf(4.0, -3.0, m)
			rig.chest_turn = lerpf(3.0, -7.0, TrooperRig.ease(tb, 0.34, 1.3))
			var eye := L * Vector3(lerpf(-0.36, -0.31, u), 1.62, lerpf(0.8, 0.73, u))
			s.cam.fov = 31.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.03, 1.64, 0.0), -4.0)
		1:
			# A wrist comlink (the model's own, on his right forearm): that arm
			# is up across his chest with the set lit; his other hand comes
			# over and one finger presses a button and shuts it off.
			# (With a line coming in over the set he waits it out first, the arm
			# up and the set lit: everything below runs `lead` later.)
			tb -= lead
			var pa := "o" if rig.off_hand() == Kit.ARM else "g"            # the arm with the set on it
			var ta := "g" if pa == "o" else "o"                             # the hand that taps
			var up := lerpf(0.8, 1.0, TrooperRig.ease(tb, 0.0, 0.45))     # (the cut lands with the arm nearly there)
			# Then, if he has something to say, the arm comes half down and
			# his head comes up and round to his men, the camera with it.
			var said := TrooperRig.ease(tb, LOOK_UP[0], LOOK_UP[1]) if looks else 0.0
			up *= 1.0 - 0.45 * said
			var a_up := Vector3(0.12, -1.0, 0.0).lerp(Vector3(0.35, -0.8, 0.45), up)
			var a_fo := Vector3(0.06, -1.0, 0.15).lerp(Vector3(-0.85, 0.5, 0.25), up)
			var over := TrooperRig.ease(tb, 0.16, TAP_AT - 0.12)         # his hand comes over the set
			var push := TrooperRig.ease(tb, TAP_AT - 0.12, TAP_AT) * (1.0 - TrooperRig.ease(tb, TAP_AT + 0.1, TAP_AT + 0.3))
			var away := TrooperRig.ease(tb, TAP_AT + 0.18, 1.8)           # and comes off it again
			# His finger comes out as his hand comes up, not before: a loose hand
			# at his side, the index straightening and the rest closing over the
			# reach.
			var out := TrooperRig.ease(tb, 0.3, TAP_AT - 0.2)
			var eased := TrooperRig.ease(tb, TAP_AT + 0.3, 1.7)           # and his hand goes loose again as it comes away
			var wait_at := L * Vector3(0.22, 1.1, 0.36)                  # where that hand starts, low at his side
			kit.wrist_rig = rig
			var pad := kit.place(Kit.BUTTON_AT)                           # (x towards his wrist, y out of the pad's face)
			var above := kit.button_point(0.03 * (1.0 - push))
			var tip := wait_at.lerp(above, over * (1.0 - 0.42 * away))
			# The finger comes down onto the button at a slant, from his wrist's
			# end of the pad and a little from in front, palm to the pad: the
			# wrist stays near straight.
			var slide := (-pad.basis.x * 0.85 - pad.basis.z * 0.5).normalized()
			var finger := (slide * cos(TAP_SLANT) - pad.basis.y * sin(TAP_SLANT)).normalized()
			var loose := L.basis * Vector3(-0.55, 0.45, 0.25)             # (his hand's own line as it hangs)
			rig.pose = "act"
			rig.act = {"gun": hang, "gun_hide": true, pa: [a_up, a_fo], "grip_" + pa: 0.45,
				pa + "_face": L.basis * COMLINK_FACE,
				ta + "_tip": tip, ta + "_fingers": loose.slerp(finger, over), ta + "_palm": -pad.basis.y,
				ta + "_elbow": Vector3(0.85, 0.05, 0.45), ta + "_along": 0.6,
				"grip_" + ta: lerpf(0.4, 0.95, out) - 0.3 * eased, "point_" + ta: out * (1.0 - 0.75 * eased)}
			rig.over_w = 0.0
			h["free"] = true
			var off := TrooperRig.ease(tb, TAP_AT - 0.02, TAP_AT + 0.14)
			var up_head := TrooperRig.ease(tb, LOOK_UP[0] + 0.08, LOOK_UP[1] + 0.2) if looks else 0.0     # (his head a beat behind)
			rig.head_nod = lerpf(float(_track(tb, [[0.0, 14.0], [0.5, 23.0], [TAP_AT + 0.25, 23.0], [1.9, 12.0]])), -4.0, up_head)
			rig.head_turn = lerpf(float(_track(tb, [[0.0, -6.0], [0.6, -10.0], [TAP_AT + 0.3, -10.0], [1.9, -2.0]])), -24.0, up_head)
			rig.chest_turn = -6.0 * said
			rig.chest_lean = 3.0 * (1.0 - said)
			kit.wrist.visible = true
			kit.state(1.0 - off, push, t)
			var eye := L * Vector3(lerpf(-0.5, -0.45, u), 1.44, lerpf(0.86, 0.81, u)).lerp(Vector3(-0.4, 1.6, 0.84), said)
			s.cam.fov = lerpf(27.0, 31.0, said)
			s.look(eye + Vector3(0, bob, 0), L * Vector3(-0.06, 1.3, 0.2).lerp(Vector3(0.02, 1.62, 0.04), said), -3.0)
		2:
			# His rifle: one move brings it up from the ready to his visor and
			# over onto its side as it comes; he turns it over the other way; and
			# it goes back down, righting itself as it drops. Each move is one
			# easing for his hands, the rifle's roll and his head together, his
			# head a beat behind.
			# (Where his gun hand's fist is, in his own space; the way the
			# barrel points; how far the rifle is rolled.)
			var at := [-0.35, 0.85, 1.15, 1.75, 1.95, 2.75]
			var fists := [Vector3(-0.18, 1.1, 0.3), Vector3(-0.11, 1.39, 0.33), Vector3(-0.11, 1.39, 0.33),
				Vector3(-0.14, 1.37, 0.35), Vector3(-0.14, 1.37, 0.35), Vector3(-0.16, 1.27, 0.34)]
			var ways := [Vector3(0.45, -0.22, 0.86), Vector3(0.85, 0.3, 0.44), Vector3(0.85, 0.3, 0.44),
				Vector3(0.74, 0.5, 0.45), Vector3(0.74, 0.5, 0.45), Vector3(0.66, 0.6, 0.42)]
			var rolls := [0.0, RIFLE_ROLL[0], RIFLE_ROLL[0], RIFLE_ROLL[1], RIFLE_ROLL[1], 0.0]
			var nods := [6.0, 27.0, 27.0, 22.0, 22.0, 8.0]
			var turns := [0.0, 20.0, 20.0, 9.0, 9.0, 0.0]
			var tilts := [0.0, 6.0, 6.0, -5.0, -5.0, 0.0]
			var leans := [0.0, 4.0, 4.0, 4.0, 4.0, 0.0]
			var fist: Vector3 = _keys(tb, at, fists)
			var way: Vector3 = _keys(tb, at, ways)
			var roll := float(_keys(tb, at, rolls))
			rig.pose = "act"
			rig.over_w = 0.0
			h["free"] = true
			var th := tb - 0.1
			rig.head_nod = float(_keys(th, at, nods))
			rig.head_turn = float(_keys(th, at, turns))
			rig.head_tilt = float(_keys(th, at, tilts))
			rig.chest_lean = float(_keys(th, at, leans))
			var eye := L * Vector3(lerpf(-0.6, -0.52, u), 1.46, lerpf(0.88, 0.82, u))
			s.cam.fov = 33.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.07, 1.43, 0.26), -3.0)
			if rig.gun in ["twin", "z6"]:
				# Not a rifle: an ARC draws both his pistols and spins them,
				# a heavy heaves his cannon up and runs its barrels.
				rig.act = {}
				rig.carry = "reload"
				if rig.hold != null and tb > 0.55 and int(h.get("shown", -1)) != int(t - tb):
					h["shown"] = int(t - tb)
					if rig.gun == "twin":
						rig.hold.twirl(2)
					else:
						rig.wind_up(1.1)
				return
			rig.act = {"gun": way.normalized(), "gun_roll": roll, "g_fist": L * fist, "g_elbow": Vector3(-0.8, -0.55, -0.2)}
			# His gun hand lies on the grip (the rig sees to that). His front
			# hand is under the fore-end, palm up to it, fingers across and
			# round its far side. It turns with the rifle as far as a wrist
			# goes, and past that the rifle turns in the hand.
			var G := rig.act_gun()
			var barrel := (G.basis * Vector3.FORWARD).normalized()
			var wrist := Basis(barrel, deg_to_rad(clampf(roll, FORE_TURN[0], FORE_TURN[1]) - roll)) * G.basis
			var across := 1.0 if rig.off_hand() == "l" else -1.0
			var palm := wrist * Vector3.UP
			var lay := G * _fore_at(G.basis.inverse() * palm) + wrist * Vector3(FORE_SIDE * across, 0.0, 0.0)
			rig.act.merge({"o_lay": lay, "o_fingers": wrist * Vector3(FORE_FINGERS.x * across, FORE_FINGERS.y, FORE_FINGERS.z),
				"o_palm": palm, "o_elbow": Vector3(0.7, -0.6, 0.1), "grip_o": FORE_GRIP})
		_:
			# A hand closes on a strap: it comes up behind the bar where the
			# bar hangs, goes onto it palm first with the fingers open, and
			# closes; then he takes his weight on it. (Where he holds the
			# strap at rest is not where it hangs with nobody on it: a hand
			# that reaches for that misses the bar.)
			var grab := 0.66
			if tb < grab or not h.has("grab_at"):
				var loose: Array = straps.free_at(h)
				h["grab_at"] = loose[0]
				h["grab_bar"] = loose[1]
			var at: Vector3 = X * (h.grab_at as Vector3)
			var bar := (X.basis * (h.grab_bar as Vector3)).normalized()
			var up := (X * (h.anchor as Vector3) - at).normalized()          # the webbing's own line
			var palm := up.cross(bar) * (1.0 if rig.off_hand() == "l" else -1.0)
			var low := L * Vector3(0.3, 1.3, 0.3)
			var behind := at - palm * 0.09 - up * 0.05
			var tug := sin(TrooperRig.ease(tb, grab, grab + 0.45) * PI) * 0.03
			var fist := low.lerp(behind, TrooperRig.ease(tb, 0.0, 0.5)).lerp(at, TrooperRig.ease(tb, 0.3, grab)) - up * tug
			rig.pose = "act"
			rig.act = {"gun": hang, "o_fist": fist, "o_fingers": up, "o_palm": palm,
				"o_elbow": Vector3((1.0 if rig.off_hand() == "l" else -1.0) * 0.85, 0.0, 0.5), "o_along": 0.3,
				"grip_o": lerpf(0.1, 1.0, TrooperRig.ease(tb, grab - 0.08, grab + 0.14))}
			rig.over_w = 0.0
			h["free"] = tb < grab
			rig.head_nod = lerpf(-12.0, 0.0, TrooperRig.ease(tb, 0.55, 1.2))
			rig.head_turn = lerpf(22.0, float(h.head), TrooperRig.ease(tb, 0.6, 1.3))
			var eye := L * Vector3(lerpf(0.72, 0.66, u), lerpf(1.56, 1.52, u), lerpf(1.05, 1.0, u))
			s.cam.fov = 33.0
			s.look(eye + Vector3(0, bob, 0), L * Vector3(0.22, 1.8, 0.18), 5.0)


## How far the rifle is rolled about its barrel for each look at it (degrees).
const RIFLE_ROLL := [-52.0, 36.0]
## Where the other hand holds the rifle: the middle of its palm lies on the
## fore-end just ahead of the trigger guard, on whichever side of it the palm
## is turned to, so its knuckles come to the far edge and its fingers turn up
## round it. The fore-end there, across the barrel (the rifle's own space,
## barrel along -Z; seen from the side and the front, ztest/gunv): the barrel
## shroud is y 0.02 to 0.07, the folded stock's rails run under it, y -0.018
## to 0.01, and both are x +-0.027: one bundle FORE_HALF either side of
## FORE_MID, its corners rounded by FORE_ROUND. From z -0.18 forward the
## stock's other arm hangs below that, down to y -0.055, with open space
## between the two; only from z -0.02 to -0.18 is there nothing under the
## rails. (At z -0.2 the hand is in among the stock's arms. And it is the palm
## that goes on the rails: with the hand's bones there, the hand you see stands
## in them.)
const FORE_Z := -0.1
const FORE_MID := Vector2(0.0, 0.025)
const FORE_HALF := Vector2(0.027, 0.043)
const FORE_ROUND := 0.01
const FORE_SIDE := -0.006                                ## the palm sits this far to the hand's own side of the middle
const FORE_FINGERS := Vector3(0.92, 0.05, -0.38)        ## which way that hand's fingers run from its wrist
const FORE_GRIP := 0.62
## How far that hand turns with the rifle's roll, each way (degrees). It is
## easy while its fingers run up and away from him, which is while the
## rifle's top is rolled towards him; with the top rolled away it would have
## to bend back 60 to 80 degrees at the wrist (measured, ztest/cine wrist
## bend), so it stays and the rifle turns in it instead.
const FORE_TURN := [-60.0, -20.0]
## Which way the comlink on his forearm is turned to face in its close-up
## (his own space): up at the camera off his right shoulder.
const COMLINK_FACE := Vector3(-0.35, 0.6, 0.7)


# ---------------------------------------------------------------- life in the bay

## Who does more than hang on (places in SPOTS, the first of them aboard):
## one looks down and shuffles his feet, one has his rifle at the high ready.
const FEET_CAST := [5, 3, 1]
const READY_CAST := [3, 4, 1]

## Life in the bay, for the shots that look at all of them: the officer
## looks along his men, the man by the door leans to look out, one shuffles
## his feet, one holds his rifle high. `since` is how long ago the lamp went
## green (negative before it does): then each man, in his own time and at
## his own pace, looks round to the door he is about to go out of. (Every head
## turned in the lamp's own fifth of a second is one big snap.)
static func _bay_life(ship: Node3D, t: float, since: float) -> void:
	var straps: Straps = ship.get_meta("straps")
	var X := ship.global_transform if ship.is_inside_tree() else ship.transform
	for h in straps.holds:
		var rig: TrooperRig = h.rig
		var spot := int(h.get("spot", -1))
		var role := String(h.get("role", ""))
		var seed := rig.position.x * 5.0 + rig.position.z * 3.0
		# How far he has come round since the green light: nobody starts
		# with the lamp, and no two start together.
		var wait := 0.12 + 0.6 * fposmod(seed * 0.618, 1.0)
		var took := 0.85 + 0.35 * fposmod(seed * 0.37, 1.0)
		var ready := TrooperRig.ease(since, wait, wait + took)
		var body := TrooperRig.ease(since, wait + 0.18, wait + took + 0.3)     # his shoulders follow his head
		var turn := rig.head_turn          # what ride() gave him
		var nod := 5.0 * sin(t * 0.33 + seed * 2.3) * smoothstep(0.15, 0.9, sin(t * 0.21 + seed))
		var chest := 0.0
		if spot == 0:
			# The officer, facing his men: a slow look along both rows.
			turn = float(h.head) + 26.0 * sin(t * 0.52 + 0.6)
			nod = 3.0 + 3.0 * sin(t * 0.37)
			chest = 7.0 * sin(t * 0.52 + 0.3)
		elif role == "feet":
			# Head down, watching his own boots: one comes up onto its toe,
			# turns its heel out and back once, and settles; a pause; then the
			# other. Slow, and one easing each.
			var boot := t / FEET_EVERY + seed * 0.13
			var k := "r" if fposmod(boot, 2.0) < 1.0 else "l"
			var at := fposmod(boot, 1.0) * FEET_EVERY
			var up := TrooperRig.ease(at, 0.0, 1.0) * (1.0 - TrooperRig.ease(at, 2.1, 3.1)) * (1.0 - ready)
			var heel := sin(clampf((at - 0.6) / 1.9, 0.0, 1.0) * TAU) * TrooperRig.ease(at, 0.6, 1.1) * (1.0 - TrooperRig.ease(at, 2.0, 2.5)) * (1.0 - ready)
			var side := 1.0 if k == "l" else -1.0
			if rig.loose > 0.0:
				# (His boots are planted: the one that comes up turns on its toe,
				# and his knee comes forward by itself.)
				rig.heel = {k: Vector2(FEET_HEEL.x * up, FEET_HEEL.y * heel)}
				rig.over_w = 0.0
			else:
				rig.over = {k + "_thigh": [FEET[0] * up, 0.0, FEET[4] * heel * side], k + "_calf": [FEET[1] * up, FEET[3] * heel * side], k + "_foot": [FEET[2] * up]}
				rig.over_w = TrooperRig.ease(up, 0.0, 0.3)
			var glance := smoothstep(0.8, 0.97, sin(t * 0.23 + seed))
			turn = lerpf(-8.0 * sin(fposmod(boot, 2.0) * PI), turn, glance)        # (towards the boot that is up)
			nod = lerpf(24.0 + 2.0 * sin(t * 0.4 + seed), 4.0, glance)
		elif role == "ready":
			_high_ready(rig, X * rig.transform, t, body)
		elif spot == 1:
			# By the open door: now and then he leans to look out and down.
			var out := smoothstep(0.2, 0.75, sin(t * 0.46 + 1.9))
			turn = lerpf(turn, -44.0, out)
			nod = lerpf(nod, 16.0, out)
			chest = -12.0 * out
		# Green: his head comes round to the door, and his shoulders after it.
		var yaw := rig.rotation.y
		var to_door := rad_to_deg(angle_difference(yaw, PI * 0.5))     # (+ = the door is to his left)
		rig.head_turn = lerpf(turn, clampf(to_door, -48.0, 48.0), ready * 0.85)
		rig.head_nod = lerpf(nod, 2.0, ready) + float(h.get("nod", 0.0))      # (a jolt nods him: see ride())
		rig.chest_turn = lerpf(chest, clampf(to_door, -14.0, 14.0), body)


## A boot up on its toe: thigh forward, knee bent, how the ankle is held, how
## far the heel turns (the shin's own twist), and how far the thigh goes out
## with it so the toe stays where it is (degrees). (The shin leaning back
## already tips the boot onto its toe; more on the ankle pushes the toe
## through the deck.) FEET_EVERY: seconds a boot, of the ride's own clock.
const FEET := [-15.0, 32.0, 0.0, 12.0, 1.8]
## The same boot on a man whose boots are planted (see TrooperRig.heel): how
## far its heel comes up and how far it turns out, about its toe (degrees).
const FEET_HEEL := Vector2(17.0, 12.0)
const FEET_EVERY := 3.7
## The rifle at the high ready: how far its muzzle swings behind the ship,
## side to side and fore and aft (radians, about), and how often he re-seats
## it (seconds of the ride's own clock).
const READY_SWING := Vector2(0.07, 0.05)
const READY_EVERY := 4.3


## Where on the rifle's fore-end a palm lies that faces along `palm` (the
## rifle's own space): the point of the fore-end's outline furthest out
## towards that hand, which slides round a corner as the rifle turns in the
## hand, not across it.
static func _fore_at(palm: Vector3) -> Vector3:
	var out := Vector2(-palm.x, -palm.y).normalized()
	var flat := FORE_HALF - Vector2(FORE_ROUND, FORE_ROUND)
	var x := clampf(out.x / 0.5, -1.0, 1.0)
	var y := clampf(out.y / 0.5, -1.0, 1.0)
	return Vector3(FORE_MID.x + flat.x * x * (1.5 - 0.5 * x * x) + FORE_ROUND * out.x,
		FORE_MID.y + flat.y * y * (1.5 - 0.5 * y * y) + FORE_ROUND * out.y, FORE_Z)


## One hand on his strap, his rifle in the other at the high ready: his
## upper arm down by his side, forearm up and forward, the rifle running on
## from his forearm with its muzzle up. It stays there to the end, also as she
## begins to land, and it is never still (with his fist at a fixed point of the
## ship the rifle stands like a post while he leans and breathes):
## - his arm goes with his body as he leans against the deck's roll;
## - the rifle is a weight on the end of that arm, so its muzzle swings a
##   beat behind the ship, and rises and falls with his breathing;
## - every few seconds he re-seats it, one time letting it drop a little into
##   his hand with the muzzle tipping forward, the next turning it in his
##   wrist, each one eased out and back;
## - at the green light (`ready` 0 to 1) he brings it in tighter and more
##   upright.
static func _high_ready(rig: TrooperRig, L: Transform3D, t: float, ready := 0.0) -> void:
	if rig.hand_targets.is_empty():
		return
	var out := 1.0 if rig.off_hand() == "l" else -1.0
	var seed := rig.position.x * 5.0 + rig.position.z * 3.0
	var body := L * rig.chest_ride()          # his rifle goes with his chest
	var swing := Vector3(READY_SWING.x * (sin(t * 0.9 - 0.5) + 0.4 * sin(t * 2.3 - 0.9)), 0.0,
		READY_SWING.y * (sin(t * 0.7 + 0.1) + 0.45 * sin(t * 1.9 - 0.9)))
	var breath := sin(t * 1.8 + seed)
	var beat := t / READY_EVERY + seed * 0.21
	var at := fposmod(beat, 1.0) * READY_EVERY
	var move := TrooperRig.ease(at, 0.0, 0.55) * (1.0 - TrooperRig.ease(at, 0.55, 1.5))
	var dip := move if int(floor(beat)) % 2 == 0 else 0.0
	var turn := move - dip
	var fist := Vector3(-0.2 * out - 0.012 * out * turn, 1.31 + 0.004 * breath - 0.028 * dip + 0.015 * ready, 0.17 + 0.012 * dip + 0.01 * ready)
	var way := Vector3(-0.09 * out + swing.x, 0.9, 0.45 + swing.z + 0.012 * breath + 0.17 * dip - 0.09 * ready).normalized()
	rig.pose = "act"
	rig.act = {"gun": way, "gun_roll": -16.0 * out * turn, "g_fist": body * fist, "g_elbow": Vector3(-0.25 * out, -0.9, -0.35),
		"o_to": rig.hand_targets[0], "o_fingers": Vector3.UP, "o_elbow": Vector3(0.85 * out, 0.0, 0.5), "o_along": 0.6,
		"grip_o": rig.strap_grip}


# ---------------------------------------------------------------- the shot

## The ride down, as the loading scene before a ground battle.
## opts: party (troopers, most senior first: the detachment's commanding
## officer takes the first place, at the front of the bay, and the first
## close-up), cut ("full" or "classic": see style()).
##
## "full": she comes out of the cloud towards us (A), the men lock and load in
## four close-ups (L), we are in the bay with them, moving up it from the back
## (C), and then one last shot with no cut in it (E): close on the men through
## her open door, the lamp goes green, the camera pulls straight back until the
## whole gunship is in the frame, and she banks away and sinks into the white.
## FULL_CUTS is how long A, C and E run, in seconds (L is LOAD_CUTS).
const FULL_CUTS := [3.8, 5.2, 10.2]
## Into the last shot: when the lamp goes green, when the camera starts to
## pull back and has finished, and when she starts down. (Green is a second
## before the pull, so the men have come round to it by then: see _bay_life.)
const E_GREEN := 3.3
## How fast the full ride plays against the times written here. Every time in
## this file is still the ride's own clock; only drop() and drop_length() know
## about the pace.
const PACE := 1.25
const E_PULL := [4.3, 7.0]
const E_DIVE := 6.5

## "classic": she comes out of the cloud (A), we look in through her door (B) and
## from the back of the bay (C), the lamp goes green and she dives back into the
## white (D). DROP_CUTS is when each ends, in seconds.
const DROP_CUTS := [3.8, 9.4, 15.4, 18.6]


## How long the ride runs, in seconds.
static func drop_length(cut := "") -> float:
	var classic := (cut if cut != "" else style()) == "classic"
	if classic:
		return float(DROP_CUTS[3])
	return (float(FULL_CUTS[0]) + float(LOAD_CUTS[-1]) + float(FULL_CUTS[1]) + float(FULL_CUTS[2])) / PACE


## The light in the bay. `close` = 1 in the close-ups: harder and darker, so the
## little lights carry. `bay` = 1 with all the men in the picture: the roof is over
## them, so less of the sky's light gets in. 0 and 0: she is seen from outside.
static func _mood(s: CineShot, ship: Node3D, close: float, look: Dictionary = CineWeather.DAY, bay := 0.0) -> void:
	# At night the bay lamp is the main light in there, and the sky's is little as it is.
	var night := float(look.night)
	s.env.ambient_light_energy = float(look.ambient_e) * lerpf(1.0, lerpf(0.6, 0.85, night), bay) * lerpf(1.0, 0.7, close)
	s.env.glow_intensity = float(look.glow) + 0.4 * close
	s.env.glow_hdr_threshold = float(look.glow_at) - 0.15 * close
	s.sun.light_energy = float(look.sun) * (1.0 + 0.1 * bay + 0.35 * close)
	s.fill.light_energy = float(look.fill_e) * lerpf(1.0, 0.4, maxf(bay, close))
	# By day a touch more of the bay lamp in the close-ups; at night it comes
	# down for them (or a man is all red) and the cold strip lights come up to
	# give his armour a second colour.
	(ship.get_meta("lamp") as OmniLight3D).light_energy = float(look.lamp) * lerpf(1.0, lerpf(1.27, 0.6, night), close)
	for row in (ship.get_meta("lights", {}) as Dictionary).get("omni", []):
		(row[0] as OmniLight3D).light_energy = float(row[1]) * lerpf(1.0, 1.7, close)


## Sunlight through her open doors, and the shadow of her roof and of the men on
## her deck, out to `far` metres from the camera (0 = none). With no sun in the
## sky (rain, a storm) the shadows are weak and have no edges.
static func _shade(s: CineShot, look: Dictionary, far: float) -> void:
	var clear := clampf(float(look.disc), 0.0, 1.0)
	s.sun.shadow_enabled = far > 0.0
	s.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	s.sun.directional_shadow_max_distance = maxf(far, 1.0)
	s.sun.shadow_bias = 0.03
	s.sun.shadow_normal_bias = 1.0
	s.sun.shadow_blur = lerpf(3.0, 1.6, clear)
	s.sun.shadow_opacity = lerpf(0.8, 1.0, clear)


## The other gunships of a flight, one for each detachment besides ours. They
## get no close-ups of locking and loading, we only see them fly.
## Where each one flies off ours, in her space (x to her starboard, z aft),
## shot by shot: behind her as she comes out of the cloud (A), ahead of her
## beams where the open doors show them from the back of the bay (C, and the
## close-ups), and for the last shot (E) first where the camera, looking in
## through her starboard door, sees one past the men (WING_E), then, as it pulls
## back and she fills the frame, up over her roof in a line (WING_OVER). Three
## at most: the fourth gunship and on are lost in the cloud.
const WING_A := [Vector3(-24.0, 4.0, 30.0), Vector3(27.0, -2.0, 52.0), Vector3(-6.0, 8.0, 78.0)]
const WING_C := [Vector3(-14.0, 1.0, -32.0), Vector3(15.0, 2.5, -36.0), Vector3(-26.0, 5.0, -52.0)]
const WING_E := [Vector3(-32.0, -1.3, -13.0), Vector3(-46.0, 7.5, 22.0), Vector3(-60.0, 8.6, -20.0)]
const WING_OVER := [Vector3(-30.0, 6.4, 2.0), Vector3(-46.0, 7.5, 22.0), Vector3(-60.0, 8.6, -20.0)]
const WING_MEN := 6           ## how many of each one's men are built (they are specks out there)
const WING_LATE := 0.09       ## each peels off this much of the dive after the one before
const WING_OWN := 7.3         ## seconds between their clocks: no two ride the same air

## A line over the comlink close-up (see drop()'s "handover"): when it shows
## after the cut, how long the picture waits on it once it is all there, and
## the same for what the leader says to his men once the set is off.
const HEARD_AFTER := 0.3
const HEARD_HOLD := 0.9
const SAYS_AFTER := 0.4
const SAYS_HOLD := 1.2


## opts.handover (all of it optional; LaatLoader.handover passes it on, the
## missions with more than one detachment fill it in):
##   ships    how many gunships are in the air, ours included (1)
##   others   the parties of the other ones ([[trooper, ...], ...]; a missing
##            one is filled with our own men's look)
##   from     "comlink": the ride starts at the close-up of the leader shutting
##            his comlink off, as if they had heard it all
##   heard, heard_from   a line that comes in over the set first, and the
##            trooper who says it ({}: nobody is named)
##   says     what the leader says to his men once it is off, over his head
##   went     how the job before went ("clean", "loud", "lost"): not used yet
static func drop(opts: Dictionary) -> CineShot:
	if String(opts.get("cut", style())) == "classic":
		return _drop_classic(opts)
	var hand: Dictionary = opts.get("handover", {})
	var party: Array = opts.get("party", [])
	var from_tap := String(hand.get("from", "")) == "comlink" and not party.is_empty()
	var heard := String(hand.get("heard", "")) if from_tap else ""
	var says := String(hand.get("says", "")) if from_tap else ""
	# The comlink close-up waits for the line that comes in, and stays on him
	# for the one he says: both as long as the words take.
	var lead := 0.0
	var more := 0.0
	if heard != "":
		lead = (HEARD_AFTER + Speech.new("", heard, {"cps": CineSay.CPS}).total + HEARD_HOLD) * PACE
	if says != "":
		more = maxf((SAYS_AFTER + Speech.new("", says, {"cps": CineSay.CPS}).total + SAYS_HOLD) * PACE - (float(LOAD_CUTS[1]) - float(LOAD_CUTS[0]) - TAP_AT), 0.9)
	var cuts := [float(LOAD_CUTS[0]), float(LOAD_CUTS[1]) + lead + more, float(LOAD_CUTS[2]) + lead + more, float(LOAD_CUTS[3]) + lead + more]
	var a_end := float(FULL_CUTS[0])
	var l_end := a_end + float(cuts[-1])
	var c_end := l_end + float(FULL_CUTS[1])
	var end := c_end + float(FULL_CUTS[2])
	# (Starting at the comlink: the ride's clock starts there too.)
	var skip := a_end + float(cuts[0]) if from_tap else 0.0
	var s := CineShot.new()
	s.holds = false
	s.length = (end - skip) / PACE
	# What the sky is doing over this world: see CineWeather.
	var look := CineWeather.look(String(opts.get("look", "day")))
	var sky_mat := sky(s, look)
	var clouds := Clouds.new(1.0, look)
	s.add_child(clouds)
	var ship := gunship(opts.get("party", []), true)
	s.add_child(ship)
	CineWeather.lights(ship, look)
	var air := CineWeather.Air.new(look, ship)
	s.add_child(air)
	var kit := Kit.new()
	ship.add_child(kit)     # after the clones, like the straps
	# The rest of the flight.
	var wing: Array = []
	var others: Array = hand.get("others", [])
	for k in clampi(int(hand.get("ships", 1)) - 1, 0, WING_A.size()):
		var men: Array = others[k] if k < others.size() and not (others[k] as Array).is_empty() else party
		var w := gunship(men.slice(0, WING_MEN), true)
		s.add_child(w)
		CineWeather.lights(w, look)
		(w.get_meta("lamp") as OmniLight3D).light_energy = float(look.lamp)
		wing.append(w)
	s.cam.near = 0.12
	s.cam.far = 6000.0
	var c1 := a_end + float(cuts[0])
	var c2 := a_end + float(cuts[1])
	var c3 := a_end + float(cuts[2])
	# What is said over the comlink close-up.
	if heard != "":
		s.says.append({"at": (c1 + HEARD_AFTER * PACE - skip) / PACE, "text": heard, "by": hand.get("heard_from", {}), "radio": true, "hold": 30.0,
			"point": func(): return kit.place(Kit.BUTTON_AT).origin})
		s.says.append({"at": (c1 + lead + TAP_AT - skip) / PACE, "text": "", "point": func(): return Vector3.ZERO})
	if says != "":
		var boss: TrooperRig = (ship.get_meta("rigs") as Array)[0]
		s.says.append({"at": (c1 + lead + TAP_AT - skip) / PACE + SAYS_AFTER, "text": says, "by": party[0], "hold": SAYS_HOLD - 0.15,
			"point": func(): return boss.bone_pos("head") + Vector3(0.0, 0.2, 0.0)})
	s.sounds = [[0.0, "laat_pass", -2.0],
		[c1 + lead + TAP_AT - 0.03, "call_out", 2.0],
		[c2 + 0.84, "rifle_check", -4.0], [c2 + 1.74, "rifle_check", -4.0],
		[c3 + 0.6, "rifle_check", 0.0],
		[c_end + E_GREEN, "lamp_green", 0.0],
		[c_end + E_DIVE, "laat_pass", -5.0]]
	# Rough air: what is loose in her bay rattles, as hard as the jolt is.
	for lap in 3:
		for j in JOLTS:
			var at := float(j[0]) + JOLT_LOOP * float(lap)
			if at > a_end and at < c_end + float(E_PULL[0]):
				s.sounds.append([at, "bay_rattle", lerpf(-12.0, 0.0, float(j[1]))])
	# Her engines from outside in the first shot and the last, and the wind
	# through her open doors while we are in there with the men.
	s.beds = [[0.0, a_end + 0.15, "laat_out", 0.0, 1.2, 0.3], [a_end - 0.15, c_end + float(E_PULL[1]), "gunship_ride", -7.0, 0.3, float(E_PULL[1]) - float(E_PULL[0])],
		[c_end + float(E_PULL[0]), end, "laat_out", 0.0, float(E_PULL[1]) - float(E_PULL[0]), 1.4]]
	if bool(look.lightning):
		# (near ones and far ones in turn, or seven claps run into one long roar
		# over the music)
		for i in CineWeather.STRIKES.size():
			var loud := float(CineWeather.THUNDER_DB[i % CineWeather.THUNDER_DB.size()])
			s.sounds.append([float(CineWeather.STRIKES[i][0]) + CineWeather.THUNDER_AFTER, "thunder_near" if loud > -11.0 else "thunder_far", loud + (-2.0 if loud > -11.0 else 3.0)])
	s.sounds = s.sounds.filter(func(cue): return float(cue[0]) >= skip)
	for cue in s.sounds:
		cue[0] = (float(cue[0]) - skip) / PACE
	s.beds = s.beds.filter(func(bed): return float(bed[1]) > skip)
	for bed in s.beds:
		for k in [0, 1]:
			bed[k] = maxf(float(bed[k]) - skip, 0.0) / PACE
	s.step(func(real: float, _dt: float):
		var t := real * PACE + skip
		clouds.frame(t * SPEED)
		var go := CineKit.ramp(t, c_end + E_GREEN, c_end + E_GREEN + 0.2)
		set_lamp(ship, go)
		var bob := Vector3(0, 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
		var close := t >= a_end and t < l_end
		var out := t < a_end                     # she is seen from outside, in the open light
		var leaves := TrooperRig.ease(t - c_end, float(E_PULL[0]), float(E_PULL[1])) if t >= c_end else 0.0
		_mood(s, ship, 1.0 if close else 0.0, look, 0.0 if out or close else 1.0 - 0.8 * leaves)
		# (one length for a whole shot: the shadows crawl while it changes)
		_shade(s, look, 0.0 if out else (7.0 if close else (13.0 if t < c_end else 44.0)))
		if not close:
			_at_ease(ship, kit)
		if t < a_end:
			# A: out of the cloud. We hang in the white ahead of her and she
			# comes on at us, the haze thinning as she does.
			ride(ship, t)
			_bay_life(ship, t, -1000.0)
			var u := 1.0 - pow(1.0 - t / a_end, 2.4)
			var eye := Vector3(17.0, -5.0, -100.0).lerp(Vector3(7.4, -1.25, -9.5), u)
			s.cam.fov = lerpf(28.0, 37.0, u)
			s.look(eye, Vector3(0.3, 0.9, lerpf(-4.0, 1.5, u)), lerpf(-5.0, 2.0, u))
			set_cloud(s, sky_mat, 1.0 - CineKit.ramp(t, 0.1, 1.0) * 0.97)     # (clear of it while she is still far off: in the haze she was a ghost)
			s.white = 1.0 - CineKit.ramp(t, 0.0, 0.6)
			s.shake = 0.12
		elif t < l_end:
			# L: lock and load, in four close-ups.
			set_cloud(s, sky_mat, 0.04)
			s.white = 1.0 - CineKit.ramp(t - skip, 0.0, 0.6) if from_tap else 0.0
			_lock_and_load(s, ship, kit, t - a_end, t, cuts, lead, says != "", from_tap)
		elif t < c_end:
			# C: in the bay with them, from the back, moving up it towards the officer.
			ride(ship, t)
			_bay_life(ship, t, -1000.0)
			var u := TrooperRig.ease(t, l_end, l_end + (c_end - l_end) * 0.85)
			var eye: Vector3 = ship.transform * Vector3(lerpf(0.0, -0.15, u), lerpf(0.45, 0.1, u), lerpf(4.5, 3.85, u))
			s.cam.fov = lerpf(52.0, 57.0, u)
			s.look(eye, ship.transform * Vector3(0.05, lerpf(-0.5, -0.38, u), 0.0), rad_to_deg(ship.rotation.z) * 0.6)
			set_cloud(s, sky_mat, 0.04)
			s.white = 0.0
			s.shake = 0.09
		else:
			# E: one shot to the end. Close on the men through her open door,
			# drifting forward past them; green light; straight back and up
			# until all of her is in the frame; and she banks away from us
			# and sinks into the white.
			var te := t - c_end
			var len_e := end - c_end
			var u := clampf((te - E_DIVE) / (len_e - E_DIVE), 0.0, 1.0)
			var away := u * u
			# (She banks towards our side and goes down past us: we see her from above.)
			ride(ship, t, Vector3(10.0 * away, -30.0 * away, -150.0 * away - 12.0 * u), -24.0 * TrooperRig.ease(u, 0.0, 0.7), -9.0 * TrooperRig.ease(u, 0.1, 0.8))
			_bay_life(ship, t, t - (c_end + E_GREEN))
			var drift := TrooperRig.ease(te, 0.0, float(E_PULL[0]) + 0.6)
			var pull := TrooperRig.ease(te, float(E_PULL[0]), float(E_PULL[1]))
			var near_eye := Vector3(4.5, -0.15, 2.7).lerp(Vector3(3.9, -0.42, 1.25), drift) + bob * 0.85
			var far_eye := Vector3(15.5, 2.9, -1.8) + Vector3(1.5, 0.6, -1.0) * u
			var eye := near_eye.lerp(far_eye, pull)
			var at := (Vector3(0.35, -0.6, 1.0) + bob).lerp(ship.position + Vector3(0.0, 0.5, 1.2), pull)
			s.cam.fov = lerpf(34.0, 39.0, pull) - 5.0 * TrooperRig.ease(u, 0.2, 1.0)
			s.look(eye, at, lerpf(1.5, -2.0, pull))
			set_cloud(s, sky_mat, 0.04 + CineKit.ramp(u, 0.3, 0.95) * 0.9)
			s.white = CineKit.ramp(u, 0.6, 0.98)
			s.shake = lerpf(0.07, 0.1, pull)
		# The others of the flight, each a little behind her in what she
		# does and in air of its own.
		for k in wing.size():
			var w: Node3D = wing[k]
			var mine := t + WING_OWN * float(k + 1)
			var slot: Vector3 = WING_A[k] if t < a_end else (WING_C[k] if t < c_end else
				(WING_E[k] as Vector3).lerp(WING_OVER[k], TrooperRig.ease(t - c_end, float(E_PULL[0]) - 0.6, float(E_PULL[1]))))
			var uk := clampf((t - c_end - E_DIVE) / (end - c_end - E_DIVE) - WING_LATE * float(k + 1), 0.0, 1.0)
			ride(w, mine, slot + Vector3(10.0 * uk * uk, -30.0 * uk * uk, -150.0 * uk * uk - 12.0 * uk),
				-24.0 * TrooperRig.ease(uk, 0.0, 0.7), -9.0 * TrooperRig.ease(uk, 0.1, 0.8))
			_bay_life(w, mine, t - (c_end + E_GREEN) if t >= c_end else -1000.0)
			set_lamp(w, go)
			CineWeather.lights_frame(w, mine)
		# Her running lights, and last the weather (its lightning goes on
		# top of the light the shot has just set).
		CineWeather.lights_frame(ship, t)
		air.frame(t, s, sky_mat, clouds))
	return s


## The "classic" ride: see style().
static func _drop_classic(opts: Dictionary) -> CineShot:
	var s := CineShot.new()
	s.holds = false
	var a_end := float(DROP_CUTS[0])
	var b_end := float(DROP_CUTS[1])
	var c_end := float(DROP_CUTS[2])
	var end := float(DROP_CUTS[3])
	s.length = end
	var sky_mat := sky(s)
	var clouds := Clouds.new()
	s.add_child(clouds)
	var ship := gunship(opts.get("party", []))
	s.add_child(ship)
	s.cam.near = 0.12
	s.cam.far = 6000.0
	s.sounds = [[0.0, "laat_pass", -2.0], [c_end - 1.1, "lamp_green", 0.0], [c_end + 0.3, "laat_pass", -5.0]]
	s.beds = [[0.0, a_end + 0.15, "laat_out", 0.0, 1.2, 0.3], [a_end - 0.15, c_end + 0.15, "gunship_ride", -7.0, 0.3, 0.3], [c_end - 0.15, end, "laat_out", 0.0, 0.3, 1.2]]
	s.step(func(t: float, _dt: float):
		clouds.frame(t * SPEED)
		set_lamp(ship, CineKit.ramp(t, c_end - 1.1, c_end - 0.9))
		var bob := Vector3(0, 0.22 * sin(t * 1.1) + 0.07 * sin(t * 3.1 + 1.0), 0)
		if t < a_end:
			# A: out of the cloud. We hang in the white ahead of her and she
			# comes on at us, the haze thinning as she does.
			ride(ship, t)
			var u := 1.0 - pow(1.0 - t / a_end, 2.4)
			var eye := Vector3(17.0, -5.0, -100.0).lerp(Vector3(7.4, -1.25, -9.5), u)
			s.cam.fov = lerpf(28.0, 37.0, u)
			s.look(eye, Vector3(0.3, 0.9, lerpf(-4.0, 1.5, u)), lerpf(-5.0, 2.0, u))
			set_cloud(s, sky_mat, 1.0 - CineKit.ramp(t, 0.1, 1.0) * 0.97)     # (clear of it while she is still far off: in the haze she was a ghost)
			s.white = 1.0 - CineKit.ramp(t, 0.0, 0.6)
			s.shake = 0.12
		elif t < b_end:
			# B: alongside her open door, drifting forward past the men: one
			# sat on the sill with his legs over the side, the rest on the straps.
			ride(ship, t)
			# The drift takes most of the shot, then we hold on them.
			var u := minf((t - a_end) / ((b_end - a_end) * 0.8), 1.0)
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
