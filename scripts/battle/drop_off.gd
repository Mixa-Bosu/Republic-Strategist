class_name DropOff
extends Node3D
## The landing (v0.47; Casper, Dec 21, off the Umbara landing he sent): a
## ground battle opens with the gunship coming down to hover beside the field
## in her own dust, the detachment jumping out of her door and running to
## their places with their rifles up, and her climbing away. The battle's
## camera watches from low on the ground, then lifts to where the fight is
## played from. A click or a key skips it.
##
## Everything is placed from the clock, so skipping is jumping to the end.

signal finished

const BACK := 8.4             ## her middle, metres behind the field's edge
const FLOOR_UP := 0.95        ## how high her bay floor hovers over the ground
const T_DOWN := 2.4           ## seconds until she is down and hovering
const GAP := 0.27             ## between one clone jumping and the next
const STEP := 0.42            ## from his place in the bay to the door
const HOP := 0.44             ## in the air
const RUN_SPEED := 5.4        ## metres a second
const LIFT := 2.6             ## how long her climb away is watched
const CAM_RISE := 1.9         ## the camera's lift back to the battle view
## Where the detachment stands in the bay, first out first: (x, z) in her own
## space (nose -Z, starboard +X). They leave by the starboard door.
const SPOTS := [[0.95, 0.4], [0.95, 1.4], [0.42, 0.9], [0.4, 1.9], [-0.12, 0.35], [-0.12, 1.4], [-0.66, 0.9], [-0.66, 1.9]]
const DOOR_X := 1.34
const DOOR_Z := [0.15, 1.65]

var view: Node3D              # the BattleView
var ship: Node3D
var playing := false
var time := 0.0
var length := 0.0
var _men: Array = []          # {v (the view's entry for him), spot, sill, land, curve, len, t_out, t_land, t_arrive, cell}
var _hover := Vector3.ZERO    # where she sits when she is down
var _from := Vector3.ZERO     # where she comes from
var _door := Vector3.ZERO     # the ground under her door sill
var _t_lift := 0.0
var _t_rise := 0.0
var _cam_a := Vector3.ZERO
var _cam_b := Vector3.ZERO
var _pan_to := Vector3.ZERO
var _dust: Array = []         # [mesh, material, angle, phase, speed]
var _lamp: OmniLight3D
var _wind: AudioStreamPlayer
var _said := {}


## Where she comes down beside a field of cols x rows tiles, for a
## detachment whose places average `mean_z` across it: {x, z} of her middle.
static func zone(cols: int, rows: int, cell: float, mean_z: float) -> Dictionary:
	var hx := cols * cell * 0.5
	var hz := rows * cell * 0.5
	return {"x": -hx - BACK, "z": clampf(mean_z - 0.9, -hz + 3.0, hz - 3.5), "edge": -hx}


## Is p inside the ground she needs clear (her own shadow, the run to the
## field, and where the camera sits)?
static func keep_clear(lz: Dictionary, p: Vector3, margin := 0.0) -> bool:
	if lz.is_empty():
		return false
	return p.x > float(lz.x) - 9.5 - margin and p.x < float(lz.edge) + 0.3 + margin \
		and p.z > float(lz.z) - 10.0 - margin and p.z < float(lz.z) + 11.0 + margin


## The ground to level for her: {c, half} as Terrain's pads have it.
static func pad(lz: Dictionary) -> Dictionary:
	var lo := float(lz.x) - 9.5
	var hi := float(lz.edge) - 0.5
	return {"c": Vector2((lo + hi) * 0.5, float(lz.z) + 0.5), "half": Vector2((hi - lo) * 0.5, 10.5)}


## Start the landing for `units` (the battle's) on `v`'s field. `free` says
## whether a tile can be run across. False if there is nothing to play.
func begin(v: Node3D, units: Array, lz: Dictionary, free: Callable) -> bool:
	view = v
	var model := Models.load_model(CineLaat.MODELS)
	if model == null or lz.is_empty():
		return false
	var mine := []
	for u in units:
		if u.side != Game.REPUBLIC:
			continue
		var e: Dictionary = view._units.get(u.t.uid, {})
		if e.is_empty() or not (e.rig is TrooperRig):
			continue
		mine.append({"v": e, "at": u.cell, "cell": view.cell_pos(u.cell)})
	if mine.is_empty():
		model.free()
		return false

	ship = Node3D.new()
	ship.add_child(model)
	var n := 0
	for at in CineLaat.NOZZLES:
		n += 1
		ship.add_child(CineKit.engine(at, 0.4, Color(0.62, 0.84, 1.0), float(n) * 2.3))
	# The bay's lamp, green: go.
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0, CineLaat.ROOF - 0.25, 1.2)
	_lamp.omni_range = 3.6
	_lamp.light_energy = 0.6
	_lamp.light_color = Color(0.3, 1.0, 0.4)
	_lamp.shadow_enabled = false
	ship.add_child(_lamp)
	add_child(ship)

	var sill_x := float(lz.x) + DOOR_X
	var ground: float = view.ground_height(sill_x + 1.6, float(lz.z) + 0.9)
	_hover = Vector3(float(lz.x), ground + FLOOR_UP - CineLaat.FLOOR, float(lz.z))
	_from = _hover + Vector3(-8.0, 17.0, 34.0)
	_door = Vector3(sill_x, ground, float(lz.z) + 0.9)

	# The ones with the furthest to run jump first.
	mine.sort_custom(func(a, b): return (a.cell as Vector3).distance_squared_to(_door) > (b.cell as Vector3).distance_squared_to(_door))
	var last_land := 0.0
	var last_arrive := 0.0
	var mid := Vector3.ZERO
	for k in mine.size():
		var m: Dictionary = mine[k]
		var e: Dictionary = m.v
		if k >= SPOTS.size():
			continue           # (no room aboard: he is simply at his place)
		var spot: Array = SPOTS[k]
		m["i"] = k
		m["spot"] = Vector3(float(spot[0]), CineLaat.FLOOR, float(spot[1]))
		m["sill"] = Vector3(DOOR_X, CineLaat.FLOOR, clampf(float(spot[1]), float(DOOR_Z[0]), float(DOOR_Z[1])))
		m["t_out"] = T_DOWN + 0.15 + GAP * k
		var cell: Vector3 = m.cell
		var out: Vector3 = _hover + (m.sill as Vector3)
		var land := Vector3(out.x + 1.8, 0.0, out.z + clampf((cell.z - out.z) * 0.14, -0.8, 0.8))
		land.y = view.ground_height(land.x, land.z)
		m["land"] = land
		var curve := _route(land, m.at, float(lz.edge), free)
		m["curve"] = curve
		m["len"] = curve.get_baked_length()
		m["t_land"] = float(m.t_out) + HOP
		m["t_arrive"] = float(m.t_land) + maxf(float(m.len) / RUN_SPEED, 0.4)
		last_land = maxf(last_land, float(m.t_land))
		last_arrive = maxf(last_arrive, float(m.t_arrive))
		mid += cell
		e.label.visible = false
		e.ring.visible = false
		_men.append(m)
	mid /= float(_men.size())
	_t_lift = last_land + 0.3
	_t_rise = maxf(last_land + 0.7, last_arrive - 1.0)
	length = maxf(_t_rise + CAM_RISE, last_arrive + 0.5)

	# The cameras, both on the cleared ground between her and the field:
	# one off her nose to watch her come down, one low in front of her door.
	_cam_a = Vector3(float(lz.x) + 6.6, 0.0, float(lz.z) - 7.2)
	_cam_a.y = view.ground_height(_cam_a.x, _cam_a.z) + 1.3
	_cam_b = Vector3(_door.x + 5.2, 0.0, _lane(_door.x + 5.2))
	_cam_b.y = view.ground_height(_cam_b.x, _cam_b.z) + 0.55
	_pan_to = Vector3(float(lz.edge) + 1.6, ground + 1.0, lerpf(_door.z, mid.z, 0.6))
	_make_dust()
	playing = true
	time = 0.0
	Sfx.play("laat_pass", -3.0)
	_wind = Sfx.loop("gunship_ride", self, -30.0)
	_apply(0.0)
	return true


## His run from where he lands to his tile: in from the edge along a free
## row, round whatever cover stands on the first tiles.
func _route(land: Vector3, to: Vector2i, edge: float, free: Callable) -> Curve3D:
	# Breadth first from his tile back to any free tile of the first column.
	var came := {to: to}
	var queue: Array[Vector2i] = [to]
	var entry := Vector2i(-1, -1)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c.x == 0:
			entry = c
			break
		for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)]:
			var nb: Vector2i = c + d
			if nb.x < 0 or nb.x > 3 or came.has(nb) or not free.call(nb):
				continue
			came[nb] = c
			queue.append(nb)
	var pts: Array[Vector3] = [land]
	if entry.x == 0:
		var first: Vector3 = view.cell_pos(entry)
		pts.append(Vector3(edge - 1.1, 0.0, first.z))
		var c := entry
		while c != to:
			pts.append(view.cell_pos(c))
			c = came[c]
	pts.append(view.cell_pos(to))
	var curve := Curve3D.new()
	for p in pts:
		curve.add_point(Vector3(p.x, 0.0, p.z))
	for i in curve.point_count:
		var a := curve.get_point_position(maxi(i - 1, 0))
		var b := curve.get_point_position(mini(i + 1, curve.point_count - 1))
		var d := (b - a) * 0.24
		if i == 0:
			d = Vector3(1.2, 0, 0)
		curve.set_point_in(i, -d)
		curve.set_point_out(i, d)
	return curve


## A place across the run for the low camera where nobody runs over it.
func _lane(x: float) -> float:
	var lanes := []
	for m in _men:
		var curve: Curve3D = m.curve
		var best := INF
		var z := _door.z
		for k in 24:
			var p := curve.sample_baked(float(m.len) * k / 23.0)
			if absf(p.x - x) < best:
				best = absf(p.x - x)
				z = p.z
		lanes.append(z)
	var pick := _door.z + 2.0
	var score := -INF
	for k in range(-7, 8):
		var z := _door.z + k * 0.5
		var room := 1.6
		for l in lanes:
			room = minf(room, absf(z - float(l)))
		var s := room - absf(float(k) - 4.0) * 0.04
		if s > score:
			score = s
			pick = z
	return pick


func _make_dust() -> void:
	var b: Dictionary = Terrain.biome(view._planet)
	var ground := Color(String((b.ground as Array)[1]))
	var sun := Color(String(b.get("sun", "ffffff")))
	var lit := ground.lerp(sun, 0.35)
	var shade := ground.darkened(0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var tex := CineLaat.noise()
	for i in 44:
		var m := MeshInstance3D.new()
		m.mesh = CineKit.quad()
		var mat := CineKit.shader_mat(CineLaat.PUFF_SHADER, {"noise": tex, "seed": Vector2(rng.randf(), rng.randf()),
			"alpha": 0.0, "near": 2.4, "lit": lit, "shade": shade})
		m.material_override = mat
		m.extra_cull_margin = 12.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_dust.append([m, mat, rng.randf() * TAU, rng.randf(), rng.randf_range(0.75, 1.25)])


func _process(delta: float) -> void:
	if not playing:
		return
	time += minf(delta, 0.05)
	if time >= length:
		_finish()
		return
	_apply(time)


func skip() -> void:
	if playing:
		_finish()


static func _ease(u: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((u - from) / maxf(to - from, 0.0001), 0.0, 1.0))


func _apply(t: float) -> void:
	# ---- the gunship
	var bob := Vector3(0.04 * sin(t * 1.3), 0.07 * sin(t * 2.1) + 0.03 * sin(t * 3.7 + 1.0), 0.0)
	var pitch := 0.0
	var roll := 1.3 * sin(t * 1.3 + 0.5)
	var at := _hover
	if t < T_DOWN:
		var u := 1.0 - pow(1.0 - t / T_DOWN, 2.6)
		at = _from.lerp(_hover, u)
		at.y = lerpf(_from.y, _hover.y, 1.0 - pow(1.0 - t / T_DOWN, 2.0))
		pitch = 13.0 * sin(clampf(t / T_DOWN, 0.0, 1.0) * PI) * (1.0 - 0.5 * t / T_DOWN)     # nose up as she brakes
		roll += 5.0 * (1.0 - u)
	elif t >= _t_lift:
		var w := (t - _t_lift) / LIFT
		at = _hover + Vector3(-6.0 * w * w, 17.0 * pow(w, 1.9), -46.0 * pow(w, 2.3))
		pitch = lerpf(0.0, -9.0, _ease(w, 0.05, 0.5))
		roll += -16.0 * _ease(w, 0.15, 0.8)
	ship.position = at + bob
	ship.rotation = Vector3(deg_to_rad(pitch), 0.0, deg_to_rad(roll))
	if not _said.has("lift") and t >= _t_lift:
		_said["lift"] = true
		Sfx.play("laat_pass", -6.0)

	# ---- the detachment
	var X := ship.transform
	for m in _men:
		var e: Dictionary = m.v
		var node: Node3D = e.node
		var rig: TrooperRig = e.rig
		var yaw := PI / 2            # facing out of her door, and the enemy
		var p: Vector3
		if t < float(m.t_out) - STEP:
			p = X * (m.spot as Vector3)
			rig.state = TrooperRig.IDLE
		elif t < float(m.t_out):
			var w := _ease(t, float(m.t_out) - STEP, float(m.t_out))
			p = X * (m.spot as Vector3).lerp(m.sill, w)
			rig.state = TrooperRig.RUN
		elif t < float(m.t_land):
			var w := (t - float(m.t_out)) / HOP
			var a := X * (m.sill as Vector3)
			var land: Vector3 = m.land
			p = a.lerp(land, w)
			p.y = lerpf(a.y, land.y, w * w) + 0.3 * sin(w * PI)
			rig.state = TrooperRig.RUN
		elif t < float(m.t_arrive):
			var w := (t - float(m.t_land)) / (float(m.t_arrive) - float(m.t_land))
			var run := (1.0 - pow(1.0 - w, 1.5)) * float(m.len)
			var curve: Curve3D = m.curve
			p = curve.sample_baked(run, true)
			var dir := curve.sample_baked(minf(run + 0.5, float(m.len)), true) - curve.sample_baked(maxf(run - 0.3, 0.0), true)
			if dir.length() > 0.01:
				yaw = atan2(dir.x, dir.z)
			p.y = view.ground_height(p.x, p.z)
			rig.state = TrooperRig.RUN
			if not _said.has(int(m.i)) and w > 0.05:
				_said[int(m.i)] = true
				Sfx.play_at("step", node, -6.0)
		else:
			p = m.cell
			var curve: Curve3D = m.curve
			var dir := curve.sample_baked(float(m.len), true) - curve.sample_baked(maxf(float(m.len) - 0.6, 0.0), true)
			var came := atan2(dir.x, dir.z) if dir.length() > 0.01 else yaw
			yaw = lerp_angle(came, PI / 2, _ease(t, float(m.t_arrive), float(m.t_arrive) + 0.3))
			# Down on a knee with his rifle up until the camera has lifted.
			rig.state = TrooperRig.CROUCH_AIM if t < length - 0.45 else TrooperRig.IDLE
			# His name and ring wait until the camera lifts off the ground.
			e.label.visible = t >= _t_rise
			e.ring.visible = t >= _t_rise
		node.position = p
		node.rotation.y = yaw

	# ---- her dust
	var low := clampf(1.0 - (ship.position.y - _hover.y) / 9.0, 0.0, 1.0)
	low = low * low * _ease(t, 0.5, 1.6)
	if _wind != null:
		_wind.volume_db = lerpf(-34.0, -10.0, clampf(1.0 - (ship.position.y - _hover.y) / 16.0, 0.0, 1.0))
	var under := Vector3(ship.position.x, _door.y, ship.position.z + 1.0)
	for d in _dust:
		var mesh: MeshInstance3D = d[0]
		var life := fposmod(t * 0.4 * float(d[4]) + float(d[3]), 1.0)
		var out := 2.0 + 10.5 * (1.0 - pow(1.0 - life, 1.7))
		var ang: float = d[2]
		# It rolls out along the ground from under her and lifts as it thins.
		mesh.position = under + Vector3(cos(ang) * out, 0.25 + 1.7 * life * life + 0.5 * float(d[3]), sin(ang) * out * 1.15)
		var size := 2.4 + 6.5 * life
		mesh.scale = Vector3(size, size * 0.6, 1.0)
		(d[1] as ShaderMaterial).set_shader_parameter("alpha", 0.74 * low * sin(life * PI))

	# ---- the camera
	var cam: Camera3D = view.camera
	var cut := T_DOWN - 0.25
	var door_at := Vector3(_door.x - 0.2, _door.y + FLOOR_UP + 1.15, _door.z)
	var shake := 0.012 * low
	var rattle := Vector3(sin(t * 31.0) + sin(t * 17.3), sin(t * 27.0) + sin(t * 13.1), 0.0) * shake
	if t < cut:
		cam.fov = lerpf(46.0, 40.0, t / cut)
		var eye := _cam_a + Vector3(0.0, 0.0, 0.6) * (t / cut)
		cam.look_at_from_position(eye, ship.position + Vector3(0.6, -1.1, 0.4) + rattle * 6.0, Vector3.UP)
	else:
		var pan := _ease(t, T_DOWN + 0.6, maxf(_t_rise, T_DOWN + 1.2)) * 0.62
		var eye := _cam_b
		var aim := door_at.lerp(_pan_to, pan)
		var fov := 54.0
		if t >= _t_rise:
			var w := _ease(t, _t_rise, _t_rise + CAM_RISE)
			var home := _home()
			eye = _cam_b.lerp(home, w)
			eye.y = lerpf(_cam_b.y, home.y, pow(w, 0.8))
			aim = aim.lerp(view._cam_target, w)
			fov = lerpf(54.0, 45.0, w)
		cam.fov = fov
		cam.look_at_from_position(eye, aim + rattle * 4.0, Vector3.UP)


## Where the battle is played from (the view's own camera place).
func _home() -> Vector3:
	var pitch := deg_to_rad(float(view._cam_pitch))
	var yaw: float = view._cam_yaw
	return view._cam_target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(view._cam_dist)


## Everyone at his place, she is gone, the camera is the battle's again.
func _finish() -> void:
	if not playing:
		return
	playing = false
	for m in _men:
		var e: Dictionary = m.v
		if not is_instance_valid(e.node):
			continue
		(e.node as Node3D).position = m.cell
		(e.node as Node3D).rotation.y = PI / 2
		(e.rig as TrooperRig).state = TrooperRig.IDLE
		e.label.visible = true
		e.ring.visible = true
	_men.clear()
	view.camera.fov = 45.0
	view._update_camera()
	finished.emit()
	queue_free()
