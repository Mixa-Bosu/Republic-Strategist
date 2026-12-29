extends "res://tools/bake_moves.gd"
## You in the briefing (scripts/cine/cine_brief.gd). For tools/bake_free.gd
## ("brief_you/<name>" in its table), saved as assets/anims/brief_you.res.
##
## Each clip begins at its cut, and its marks are the seconds of the scene. A
## clip is a handful of lines: where he goes, where each boot is put, which leg
## he has his weight on, his back, where he looks, and what each hand does.
## _plays() makes the poses of them, on top of an idle's own breathing: his
## hips are over his boots by the weight on each, no higher than his legs
## reach, and his boots stay where they were put.



## --- Lines ------------------------------------------------------------------

## One number (`k`) of a mark's value (0 where it has no more of them).
static func _nr(v, k: int) -> float:
	if v is float or v is int:
		return float(v)
	return float(v[k]) if not (v is Array) or k < v.size() else 0.0


## How fast that number is changing at mark `i`: not at all at a line's ends,
## where it turns back and where it is held.
static func _pace(keys: Array, i: int, k: int) -> float:
	if i == 0 or i == keys.size() - 1:
		return 0.0
	var h0 := float(keys[i][0]) - float(keys[i - 1][0])
	var h1 := float(keys[i + 1][0]) - float(keys[i][0])
	var d0 := (_nr(keys[i][1], k) - _nr(keys[i - 1][1], k)) / h0
	var d1 := (_nr(keys[i + 1][1], k) - _nr(keys[i][1], k)) / h1
	if d0 * d1 <= 0.0:
		return 0.0
	var w0 := 2.0 * h1 + h0
	var w1 := h1 + 2.0 * h0
	return (w0 + w1) / (w0 / d0 + w1 / d1)


## A line of marks [[seconds, value], ...] at `t`: a number, or number `k` of a
## place. It goes through a mark it only passes without a stop, and never
## beyond one.
static func line(keys: Array, t: float, k := 0) -> float:
	var n := keys.size()
	if t <= float(keys[0][0]):
		return _nr(keys[0][1], k)
	if t >= float(keys[n - 1][0]):
		return _nr(keys[n - 1][1], k)
	var i := 0
	while t > float(keys[i + 1][0]):
		i += 1
	var h := float(keys[i + 1][0]) - float(keys[i][0])
	var u := (t - float(keys[i][0])) / h
	var u2 := u * u
	var u3 := u2 * u
	return _nr(keys[i][1], k) * (2.0 * u3 - 3.0 * u2 + 1.0) + _pace(keys, i, k) * h * (u3 - 2.0 * u2 + u) \
		+ _nr(keys[i + 1][1], k) * (3.0 * u2 - 2.0 * u3) + _pace(keys, i + 1, k) * h * (u3 - u2)


static func line3(keys: Array, t: float) -> Vector3:
	return Vector3(line(keys, t, 0), line(keys, t, 1), line(keys, t, 2))


## Words: a small dip of his head for each [second, degrees].
static func says(words: Array, t: float) -> float:
	var out := 0.0
	for w in words:
		var a := t - float(w[0])
		if a > -0.12 and a < 0.42:
			out += float(w[1]) * (smoothstep(-0.12, 0.05, a) - smoothstep(0.05, 0.42, a))
	return out


## --- His boots --------------------------------------------------------------
## A boot's line: first [place], then a step each: [lifted, down, place, how
## high]. A place is (x, z, the way the boot points, how high the floor is
## there): x to his left and z ahead of where he stood as the clip began.

## Where that boot is at `t`: [the ankle (x, y, z), its yaw, its heel's rise
## (degrees), how much its toes stay flat under it].
func _boot(s: String, steps: Array, t: float) -> Array:
	var ankle: Vector3 = b._at(VB + s + "Foot")
	var high := ankle.y / m + 0.013
	var toe := (b._at(VB + s + "Toe0") - ankle) as Vector3
	var ball := Vector2(toe.dot(fore), toe.y) / m          # its toes' joint from the ankle: ahead, up
	var was: Array = steps[0][0]
	for i in range(1, steps.size() + 1):
		if i == steps.size():
			break
		var st: Array = steps[i]
		var up_ := float(st[0])
		var down := float(st[1])
		var to: Array = st[2]
		var far := Vector2(float(to[0]) - float(was[0]), float(to[1]) - float(was[1])).length()
		var climb := _nr(to, 3) - _nr(was, 3)
		var push := clampf(10.0 + far * 55.0, 8.0, 42.0) if st.size() < 5 else float(st[4])
		var heel := clampf(far * 14.0 - 3.5, 0.0, 5.0) if st.size() < 6 else float(st[5])
		var pre := clampf(0.10 + far * 0.09, 0.1, 0.17)
		var post := 0.1
		if t < up_:
			# (it stands; its heel comes up before it leaves)
			var h := push * pow(clampf((t - up_ + pre) / pre, 0.0, 1.0), 1.7)
			return _rolled(was, h, ball, high, true)
		if t < down:
			# In the air it goes on as it left, up off its toes and forward,
			# and comes to rest where it is put.
			var long := down - up_
			var u := (t - up_) / long
			var u2 := u * u
			var u3 := u2 * u
			var out := 2.0 * u3 - 3.0 * u2 + 1.0
			var off := (u3 - 2.0 * u2 + u) * long
			var a := _rolled(was, push, ball, high, true)
			var before := _rolled(was, push * pow(1.0 - 0.01 / pre, 1.7), ball, high, true)
			var c := _rolled(to, -heel, ball, high, false)
			var v: Vector3 = ((a[0] as Vector3) - (before[0] as Vector3)) / 0.01
			var at_: Vector3 = (a[0] as Vector3) * out + v * off + (c[0] as Vector3) * (1.0 - out)
			var level := out
			var rolls := off
			if climb > 0.02:
				# (up a step: straight up first, his toes coming up with it, and
				# then forward over the edge)
				var late := clampf((u - 0.14) / 0.86, 0.0, 1.0)
				at_ = (a[0] as Vector3).lerp(c[0], late * late * (3.0 - 2.0 * late)) + v * off
				at_.y = lerpf(a[0].y, c[0].y, smoothstep(0.0, 0.44, u)) + v.y * off
				var soon := minf(u / 0.55, 1.0)
				level = 2.0 * soon * soon * soon - 3.0 * soon * soon + 1.0
				rolls = (soon * soon * soon - 2.0 * soon * soon + soon) * long * 0.55
			at_.y += (float(st[3]) if st.size() > 3 else clampf(0.02 + far * 0.045, 0.02, 0.06)) * 16.0 * u2 * (1.0 - u) * (1.0 - u)
			var turned := float(a[1]) + rad_to_deg(angle_difference(deg_to_rad(float(a[1])), deg_to_rad(float(c[1])))) * smoothstep(0.0, 0.95, u)
			var rises := push * level + 1.7 * push / pre * rolls - heel * (1.0 - out)
			return [at_, turned, rises, 1.0 - smoothstep(0.0, 0.4, u)]
		was = to
		if t < down + post and i + 1 < steps.size() or t < down + post:
			return _rolled(to, -heel * (1.0 - smoothstep(0.0, 1.0, (t - down) / post)), ball, high, false)
	return _rolled(was, 0.0, ball, high, true)


## A boot standing at `to` with its heel `rise` degrees up (it turns on its
## toes), or its toes up (it turns on its heel).
func _rolled(to: Array, rise: float, ball: Vector2, high: float, on_toe: bool) -> Array:
	var pivot := ball if rise >= 0.0 else Vector2(-0.05, -high)
	var a := -deg_to_rad(rise)
	# (the ankle seen from what it turns on: ahead and up, turned over forward)
	var off := (-pivot).rotated(a)
	var by := pivot + off
	var yaw := deg_to_rad(float(to[2]))
	return [Vector3(float(to[0]) + sin(yaw) * by.x, _nr(to, 3) + high + by.y, float(to[1]) + cos(yaw) * by.x), float(to[2]), rise, 1.0 if on_toe else 0.0]


## --- The clip ---------------------------------------------------------------

var _stand0: Dictionary        # how he stands at rest, for what is carried with his chest


## The poses of a clip from second `from` to `to` of the scene:
##   at       where the scene stands him: Vector3(x, z, yaw). Then the way he
##            goes, his boots and which way his head is turned are in the
##            scene's own places and degrees.
##   base     [clip, from where in it, how much of its own sway stays in]
##   root     [[t, Vector3(x, z, yaw)], ...]: where he goes (kept beside the clip)
##   boots    {"L_": ..., "R_": ...}
##   weight   -1 all of it on his right leg, 1 on his left
##   walks    [[t, 0 to 1], ...]: his hips go the way of his root, not of the weight
##   climbs   [[t, metres], ...]: how high up he has got
##   onto     what is made of the idle's pose before the rest: func(pose, t)
##   hips     (x, y, z) more, metres
##   pelvis, back   (forward, to his left, over to his left), degrees
##   face     the same for his head, from the way the clip began to face
##   words    [[t, degrees], ...]
##   left, right    his hands (_arm)
##   loop     it comes round to where it began
func _plays(from: float, to: float, a: Dictionary) -> Array:
	var n := int(round((to - from) * FPS))
	if _stand0.is_empty():
		_stand0 = pose_of(STAND, 2.0)
	if a.has("at"):
		a = _placed(a)
	var base: Array = a.get("base", [STAND, 2.0, 0.6])
	var long := to - from
	var out := []
	var went := []
	var tall := PackedFloat32Array()
	var bases := []
	# First how high his hips can be, evened out over a few frames.
	for j in n + 1:
		var t := from + j / FPS
		var p := _base_at(base, t - from, long, a.get("loop", false))
		if a.has("onto"):
			p = (a.onto as Callable).call(p, t)
		bases.append(p)
		tall.append(_reach_up(p, a, t))
	var even := PackedFloat32Array()
	for j in n + 1:
		var sum := 0.0
		var by := 0.0
		for d in range(-5, 6):
			var w := exp(-d * d / 9.0)
			var k := clampi(j + d, 0, n)
			if a.get("loop", false):
				k = posmod(j + d, n)
			sum += tall[k] * w
			by += w
		even.append(minf(sum / by, tall[j] + 0.006))
	for j in n + 1:
		var t := from + j / FPS
		var p: Dictionary = bases[j]
		var root := line3(a.root, t) if a.has("root") else Vector3.ZERO
		_set_hips(p, a, t, even[j])
		_set_boots(p, a, t)
		var back := line3(a.back, t) if a.has("back") else Vector3.ZERO
		# (his breath: his chest fills and his shoulders come up with it)
		var air := sin(TAU * (t - from) / (long / maxf(1.0, round(long / 3.7)))) if a.get("loop", false) else sin(TAU * t / 3.7)
		var fill := float(a.get("breath", 1.0)) * air
		bend(p, back.x, back.y, back.z)
		turn(p, "Spine2", -0.9 * fill)
		for s in ["L_", "R_"]:
			turn(p, s + "Clavicle", 0.0, 0.0, (1.0 if s == "L_" else -1.0) * -1.3 * fill)
		if a.has("shrug"):
			var sh := line3(a.shrug, t)      # (his left up, his right up, both forward)
			turn(p, "L_Clavicle", 0.0, -sh.z, -sh.x)
			turn(p, "R_Clavicle", 0.0, sh.z, sh.y)
		_faces(p, line3(a.face, t) + Vector3(says(a.get("words", []), t), 0.0, 0.0)
			+ Vector3(0.8 * drift(t - from, 0.7, long), 1.3 * drift(t - from, 2.9, long), 0.7 * drift(t - from, 4.4, long)), root.z)
		for s in ["L_", "R_"]:
			var key := "left" if s == "L_" else "right"
			if a.has(key):
				_arm(p, s, a[key], t)
		out.append(p)
		went.append(root)
	if a.has("root"):
		var r := PackedFloat32Array()
		for j in n + 1:
			var v: Vector3 = went[j]
			r.append_array([v.x, v.y, deg_to_rad(v.z), line(a.climbs, from + j / FPS) if a.has("climbs") else 0.0])
		notes["root"] = r
	return out


## A clip given in the scene's places, from where he stands as it begins.
func _placed(a: Dictionary) -> Dictionary:
	var at_: Vector3 = a.at
	var out := a.duplicate()
	var here := func(x: float, z: float, yaw: float) -> Vector3:
		var c := deg_to_rad(at_.z)
		var d := Vector2(x - at_.x, z - at_.y)
		return Vector3(d.x * cos(c) - d.y * sin(c), d.x * sin(c) + d.y * cos(c), yaw - at_.z)
	if a.has("root"):
		out["root"] = (a.root as Array).map(func(k: Array) -> Array: return [k[0], here.call(k[1].x, k[1].y, k[1].z)])
	var boots := {}
	for s: String in a.boots:
		boots[s] = (a.boots[s] as Array).map(func(k: Array) -> Array:
			var place_: Array = k[0] if k.size() == 1 else k[2]
			var v: Vector3 = here.call(float(place_[0]), float(place_[1]), float(place_[2]))
			var to := [v.x, v.y, v.z, _nr(place_, 3)]
			if k.size() == 1:
				return [to]
			var c := k.duplicate()
			c[2] = to
			return c)
	out["boots"] = boots
	out["face"] = (a.face as Array).map(func(k: Array) -> Array: return [k[0], (k[1] as Vector3) - Vector3(0.0, at_.z, 0.0)])
	return out


## Where a boot stands with him at (x, z) facing `yaw`: so far out to its own
## side and ahead of his middle, its toes so far out.
static func _by(x: float, z: float, yaw: float, s: String, wide := 0.12, ahead := 0.0, toes := 12.0) -> Array:
	var me := 1.0 if s == "L_" else -1.0
	var c := deg_to_rad(yaw)
	return [x + cos(c) * me * wide + sin(c) * ahead, z - sin(c) * me * wide + cos(c) * ahead, yaw + me * toes, 0.0]


## The idle he is at under it all: there and back through a stretch of it.
func _base_at(base: Array, t: float, long: float, loop: bool) -> Dictionary:
	var clip := String(base[0])
	var from := float(base[1])
	var per := long if loop else 11.0
	var c := from + (0.5 - 0.5 * cos(TAU * t / per)) * minf(3.6, b._clip(clip).length - from - 0.1)
	return pose_of(clip, c)


## A place of the way the clip began, as he has it by now (he has gone on, and
## turned): x to his left, y up, z ahead.
func _mine(v: Vector3, root: Vector3) -> Vector3:
	return (v - Vector3(root.x, 0.0, root.y)).rotated(up, -deg_to_rad(root.z))


## His hips over his boots: where, by the weight on each.
func _hips_at(p: Dictionary, a: Dictionary, t: float) -> Vector3:
	var root := line3(a.root, t) if a.has("root") else Vector3.ZERO
	var l: Vector3 = _mine(_boot("L_", a.boots["L_"], t)[0], root)
	var r: Vector3 = _mine(_boot("R_", a.boots["R_"], t)[0], root)
	var w := line(a.weight, t)
	var over := r.lerp(l, 0.5 + 0.36 * w)
	var own := (spot_of(p, "Pelvis") - Vector3(0.0, b._at(VB + "Pelvis").y / m, AHEAD)) * float((a.get("base", [0, 0, 0.6]) as Array)[2])
	var more := line3(a.hips, t) if a.has("hips") else Vector3.ZERO
	over.z += 0.02
	over = over.lerp(Vector3(0.0, 0.0, AHEAD), line(a.walks, t) if a.has("walks") else 0.0)
	return Vector3(over.x + own.x + more.x, b._at(VB + "Pelvis").y / m + 0.008 + own.y + more.y, over.z + own.z + more.z)


## How high his hips can be with both boots where they are (his knees never
## quite straight), and no higher than he stands.
func _reach_up(p: Dictionary, a: Dictionary, t: float) -> float:
	var at_ := _hips_at(p, a, t)
	var q := p.duplicate()
	_turn_hips(q, a, t)
	q[-1] = spot(at_)
	var y := at_.y
	var root := line3(a.root, t) if a.has("root") else Vector3.ZERO
	var climbs := line(a.climbs, t) if a.has("climbs") else 0.0
	for s in ["L_", "R_"]:
		var foot: Vector3 = _mine(_boot(s, a.boots[s], t)[0], root) - Vector3(0.0, climbs, 0.0)
		var hip := spot_of(q, s + "Thigh")
		var leg: float = (b._at(VB + s + "Thigh").distance_to(b._at(VB + s + "Calf")) + b._at(VB + s + "Calf").distance_to(b._at(VB + s + "Foot"))) / m * 0.995
		var flat := Vector2(foot.x - hip.x, foot.z - hip.z).length()
		y = minf(y, at_.y + foot.y + sqrt(maxf(leg * leg - flat * flat, 0.01)) - hip.y)
	return y


## Which way his hips are turned: with him, half between his boots, and the hip
## he stands on a little higher.
func _turn_hips(p: Dictionary, a: Dictionary, t: float) -> void:
	var v := line3(a.pelvis, t) if a.has("pelvis") else Vector3.ZERO
	turn(p, "Pelvis", v.x, v.y, v.z + 2.6 * line(a.weight, t))
	turn(p, "Spine", -v.x * 0.6, 0.0, -1.0 * (v.z + 2.6 * line(a.weight, t)))


func _set_hips(p: Dictionary, a: Dictionary, t: float, y: float) -> void:
	var at_ := _hips_at(p, a, t)
	_turn_hips(p, a, t)
	p[-1] = spot(Vector3(at_.x, y, at_.z))


func _set_boots(p: Dictionary, a: Dictionary, t: float) -> void:
	var root := line3(a.root, t) if a.has("root") else Vector3.ZERO
	var climbs := line(a.climbs, t) if a.has("climbs") else 0.0
	for s in ["L_", "R_"]:
		var f := _boot(s, a.boots[s], t)
		var yaw := deg_to_rad(float(f[1]) - root.z)
		var over := Quaternion(up, yaw) * Quaternion(left, deg_to_rad(float(f[2])))
		var lies := over * (b._rest_w[bone(s + "Foot")] as Quaternion)
		var me := 1.0 if s == "L_" else -1.0
		# (his knee goes the way his boot points, a touch out; half of the way
		# his hips are turned while they are further round than it is)
		var out := lerpf(yaw, 0.0, 0.5 * smoothstep(0.2, 0.9, absf(yaw))) + me * 0.09
		var knee := way(Vector3(sin(out), 0.0, cos(out)))
		_step(p, s, spot(_mine(f[0], root) - Vector3(0.0, climbs, 0.0)), lies, knee)
		# (his toes stay flat on the deck as his heel comes up)
		var i := bone(s + "Toe0")
		var flat := Quaternion(up, yaw) * (b._rest_w[i] as Quaternion)
		var goes := over * (b._rest_w[i] as Quaternion)
		var rot: Array = b._stand(p)[1]
		var u := clampf(float(f[3]), 0.0, 1.0) if float(f[2]) > 0.0 else 0.0
		p[i] = ((rot[b._parent[i]] as Quaternion).inverse() * goes.slerp(flat, u)).normalized()


## His head turned to face so far (forward, to his left, over to his left) from
## the way he faced as the clip began, whatever his back is doing: a third of
## what is missing in his neck.
func _faces(p: Dictionary, want: Vector3, yaw: float) -> void:
	var i := bone("Head1")
	var now: Quaternion = (b._stand(p)[1][i] as Quaternion) * (b._rest_w[i] as Quaternion).inverse()
	var to := Quaternion(up, deg_to_rad(want.y - yaw)) * Quaternion(left, deg_to_rad(want.x)) * Quaternion(fore, deg_to_rad(-want.z))
	var off := (to * now.inverse()).normalized()
	if off.w < 0.0:
		off = -off
	spin(p, "Neck1", Quaternion.IDENTITY.slerp(off, 0.38))
	now = (b._stand(p)[1][i] as Quaternion) * (b._rest_w[i] as Quaternion).inverse()
	spin(p, "Head1", (to * now.inverse()).normalized())


## --- His hands --------------------------------------------------------------
## A hand's line: [t, "hang"] at his side as he stands, [t, "back"] behind him,
## or [t, place, fingers' way, palm faces, elbow's way, fingers' curl]: a place
## as he stands at rest (metres; x to his left, y up, z ahead), which goes with
## his chest from there. (The fingers' and the palm's ways null: on its way
## from how it was to how it will be.) All of it runs through without a stop but where two
## marks are the same. The elbow is a touch ahead of the hand, the hand's turn
## and its fingers a touch behind.
func _arm(p: Dictionary, s: String, keys: Array, t: float) -> void:
	var x := chest(p) * chest(_stand0).affine_inverse()
	var own := {}
	var rows := []
	for k in keys:
		if k[1] is String:
			var nm := String(k[1])
			if not own.has(nm):
				var q := p.duplicate()
				if nm == "back":
					_behind(q, s, x, t)
				# (his shoulders are where his back and his breath have them)
				q[bone(s + "Clavicle")] = p[bone(s + "Clavicle")]
				var lies := _hand_of(q, s)
				own[nm] = [q, [lies[0], lies[1], lies[2], elbow_of(q, s), EASY]]
			rows.append([k[0], own[nm][1], nm])
		else:
			var turned_ := k[2] != null
			rows.append([k[0], [x * (k[1] as Vector3), x.basis * (k[2] as Vector3) if turned_ else null, x.basis * (k[3] as Vector3) if turned_ else null, x.basis * (k[4] as Vector3), k[5]], ""])
	# Which marks he is between, and how much of a recorded arm there is.
	var i := 0
	while i + 2 < rows.size() and t > float(rows[i + 1][0]):
		i += 1
	var u := clampf((t - float(rows[i][0])) / maxf(float(rows[mini(i + 1, rows.size() - 1)][0]) - float(rows[i][0]), 0.001), 0.0, 1.0)
	var a0 := String(rows[i][2])
	var a1 := String(rows[mini(i + 1, rows.size() - 1)][2])
	if a0 != "" and (a0 == a1 or u <= 0.0):
		_take_arm(p, own[a0][0], s)
		return
	if a1 != "" and u >= 1.0:
		_take_arm(p, own[a1][0], s)
		return
	var of := func(part: int) -> Array: return rows.map(func(r: Array) -> Array: return [r[0], r[1][part]])
	var to := line3(of.call(0), t)
	var turned := _hand_turns(rows, t - 0.035)
	var along := turned * Vector3.RIGHT
	var palm := turned * Vector3.UP
	var elbow := line3(of.call(3), t + 0.035)
	var fingers: Array = of.call(4)
	var curl := []
	for f in 5:
		curl.append(clampf(line(fingers, t - 0.03 - 0.012 * f, f), 0.0, 1.1))
	hand(p, s, to, along, palm, elbow, curl)
	# (what the reach makes other than the recorded arm goes out of it on
	# the way, so that nothing snaps as the hand sets off or is home)
	for e in [[a0, 1.0 - smoothstep(0.0, 0.8, u)], [a1, smoothstep(0.2, 1.0, u)]]:
		if String(e[0]) != "" and float(e[1]) > 0.0:
			_own_way(p, s, own[e[0]], float(e[1]))


## His hands behind him: his arms down along his sides, his left hand open
## against the small of his back with his right one lying in it, both of them
## never quite still. `x`: how his chest is, from how he stands at rest.
func _behind(q: Dictionary, s: String, x: Transform3D, t: float) -> void:
	var sway := Vector3(0.004 * sin(t * 0.7), 0.006 * sin(t * 0.53 + 1.0), 0.0)
	var to := (Vector3(0.03, 0.965, -0.085) if s == "L_" else Vector3(-0.02, 0.98, -0.125)) + sway
	var along := Vector3(-0.78, -0.62, -0.08) if s == "L_" else Vector3(0.80, -0.58, -0.10)
	var me := 1.0 if s == "L_" else -1.0
	hand(q, s, x * to, x.basis * along, x.basis * Vector3(0.0, 0.05, -1.0), x.basis * Vector3(me * 0.75, 0.0, -0.65), [0.4, 0.3, 0.35, 0.4, 0.45] if s == "L_" else [0.4, 0.45, 0.5, 0.55, 0.6])


## How the hand is turned at `t`: its x the way its fingers go, its y the way
## its palm faces. A mark without a way of its own (null) is on the way from
## the one before it to the one after.
func _hand_turns(rows: Array, t: float) -> Quaternion:
	var line_ := []
	for r in rows:
		if r[1][1] == null:
			line_.append([r[0], null])
			continue
		var x: Vector3 = (r[1][1] as Vector3).normalized()
		var y: Vector3 = ((r[1][2] as Vector3) - x * (r[1][2] as Vector3).dot(x)).normalized()
		line_.append([r[0], Basis(x, y, x.cross(y)).get_rotation_quaternion()])
	for i in line_.size():
		if line_[i][1] == null:
			var k := i
			while line_[k][1] == null:
				k += 1
			var before: Array = line_[i - 1]
			line_[i][1] = (before[1] as Quaternion).slerp(line_[k][1], (float(line_[i][0]) - float(before[0])) / (float(line_[k][0]) - float(before[0])))
		if i > 0 and (line_[i][1] as Quaternion).dot(line_[i - 1][1]) < 0.0:
			line_[i][1] = -(line_[i][1] as Quaternion)
	return Quaternion(line(line_, t, 0), line(line_, t, 1), line(line_, t, 2), line(line_, t, 3)).normalized()


func _take_arm(p: Dictionary, q: Dictionary, s: String) -> void:
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i).trim_prefix(VB + s)
		if nm in ["UpperArm", "Forearm", "Hand"] or nm.begins_with("Finger"):
			p[i] = q[i]


## The hand's bones rolled as the recorded arm has them, `w` of the way, his
## elbow and his hand staying where they are.
func _own_way(p: Dictionary, s: String, mine: Array, w: float) -> void:
	var q: Dictionary = (mine[0] as Dictionary).duplicate()
	var l: Array = mine[1]
	hand(q, s, l[0], l[1], l[2], l[3], l[4])
	var there: Array = b._stand(p)
	for i in b._sk.get_bone_count():
		var nm: String = b._sk.get_bone_name(i).trim_prefix(VB + s)
		if nm in ["UpperArm", "Forearm", "Hand"] or nm.begins_with("Finger"):
			var off: Quaternion = ((q[i] as Quaternion).inverse() * (mine[0][i] as Quaternion)).normalized()
			p[i] = ((p[i] as Quaternion) * Quaternion.IDENTITY.slerp(off, w)).normalized()
	aim(p, s + "UpperArm", s + "Forearm", there[0][bone(s + "Forearm")])
	aim(p, s + "Forearm", s + "Hand", there[0][bone(s + "Hand")])
	spin(p, s + "Hand", (there[1][bone(s + "Hand")] as Quaternion) * (b._stand(p)[1][bone(s + "Hand")] as Quaternion).inverse())


## --- Round the map ----------------------------------------------------------

const HOLDS_BACK := [[0.0, "back"]]
const HANGS_EASY := [[0.0, "hang"]]
## A hand that tells somebody something: open, its fingers easy.
const TELLS := [0.25, 0.14, 0.2, 0.28, 0.36]
## A hand laid round his other arm.
const GRIPS := [0.32, 0.46, 0.52, 0.56, 0.60]


## Behind the ring, his hands behind him: his chin down over the deck, up and
## to minks as the map lights up, and down again. A loop, 9 s.
func ring() -> Array:
	return _plays(0.0, 9.0, {
		"loop": true,
		"base": [STAND, 2.0, 0.5],
		"boots": {"L_": [[_by(0.0, 0.0, 0.0, "L_", 0.135, 0.02)]], "R_": [[_by(0.0, 0.0, 0.0, "R_", 0.135, 0.0)]]},
		"weight": [[0.0, -0.1], [0.42, -0.12], [1.35, 0.5], [2.6, 0.4], [5.2, -0.45], [7.6, -0.3], [9.0, -0.1]],
		"back": [[0.0, Vector3(2.5, 1.0, 0.0)], [0.40, Vector3(2.5, 0.5, 0.0)], [0.88, Vector3(-3.0, -6.0, -0.5)], [1.4, Vector3(-1.5, -5.0, -0.5)], [1.95, Vector3(1.5, -2.0, 0.0)], [2.7, Vector3(-1.0, -3.5, 0.0)], [4.0, Vector3(1.5, 0.0, 0.0)], [7.5, Vector3(1.0, 2.0, 0.0)], [9.0, Vector3(2.5, 1.0, 0.0)]],
		"shrug": [[0.30, Vector3.ZERO], [0.80, Vector3(3.0, 3.5, 0.0)], [1.7, Vector3.ZERO]],
		"face": [[0.0, Vector3(22.0, 3.0, 0.0)], [0.36, Vector3(22.0, 1.0, 0.0)], [0.70, Vector3(6.0, -20.0, 1.0)], [1.02, Vector3(4.0, -25.0, 2.0)], [1.30, Vector3(6.0, -23.0, 1.0)], [1.68, Vector3(16.0, -11.0, 0.0)], [2.15, Vector3(16.0, -8.0, 0.0)], [2.6, Vector3(7.0, -22.0, 1.0)], [3.1, Vector3(9.0, -22.0, 1.0)], [3.9, Vector3(19.0, -4.0, 0.0)],
			[5.4, Vector3(17.0, 2.0, 0.0)], [6.0, Vector3(9.0, 22.0, 0.0)], [7.0, Vector3(9.0, 24.0, 0.0)], [7.8, Vector3(20.0, 4.0, 0.0)], [9.0, Vector3(22.0, 3.0, 0.0)]],
		"left": HOLDS_BACK, "right": HOLDS_BACK,
	})


## The same as minks shows it to them: his eyes go with minks' hand, to the
## tower as it stands up before him, and back to the man; his weight goes over
## to his other leg on the way.
func listens() -> Array:
	return _plays(8.98, 18.03, {
		"base": [STAND, 2.0, 0.5],
		"boots": {"L_": [[_by(0.0, 0.0, 0.0, "L_", 0.135, 0.02)]], "R_": [[_by(0.0, 0.0, 0.0, "R_", 0.135, 0.0)]]},
		"weight": [[8.98, 0.5], [10.8, 0.62], [12.15, 0.5], [13.35, -0.55], [15.0, -0.62], [15.7, -0.4], [18.03, -0.55]],
		"pelvis": [[8.98, Vector3(0.0, -2.0, 0.0)], [12.3, Vector3(0.0, -3.0, 0.0)], [13.4, Vector3(0.0, 2.0, 0.0)], [15.0, Vector3(0.0, 2.0, 0.0)], [16.0, Vector3(0.0, -2.0, 0.0)]],
		"back": [[8.98, Vector3(0.0, -3.0, 0.0)], [10.2, Vector3(2.0, -4.0, 0.0)], [11.6, Vector3(0.5, -5.0, 0.5)], [12.5, Vector3(1.0, -4.0, 0.0)], [13.2, Vector3(3.5, 2.0, 0.0)], [14.7, Vector3(3.0, 2.0, 0.0)], [15.6, Vector3(-1.0, -4.0, 0.0)], [16.8, Vector3(-1.5, -2.5, 0.0)], [18.03, Vector3(-0.5, -4.0, 0.0)]],
		"face": [[8.98, Vector3(5.0, -27.0, 1.0)], [9.6, Vector3(9.0, -24.0, 1.0)], [10.6, Vector3(12.0, -20.0, 0.0)], [11.2, Vector3(6.0, -30.0, 2.0)], [12.3, Vector3(7.0, -29.0, 1.0)], [12.52, Vector3(9.0, -25.0, 1.0)], [12.9, Vector3(13.0, 1.0, -1.0)],
			[13.6, Vector3(12.0, 3.0, -1.0)], [14.3, Vector3(15.0, 1.0, -1.0)], [14.92, Vector3(13.0, 0.0, 0.0)], [15.42, Vector3(3.0, -29.0, 2.0)], [16.1, Vector3(2.0, -31.0, 2.0)], [16.45, Vector3(3.0, -24.0, 1.0)], [16.95, Vector3(3.0, -21.0, 1.0)],
			[17.4, Vector3(2.0, -30.0, 2.0)], [18.03, Vector3(3.0, -31.0, 1.0)]],
		"words": [[13.15, 3.0], [17.1, 3.5]],
		"left": HOLDS_BACK, "right": HOLDS_BACK,
	})


## Close by: he hears minks out, comes round the map to him in two steps, his
## hands coming from behind his back, has his say to him and to the men, and
## holds a hand out to the man at his left.
func steps() -> Array:
	return _plays(18.03, 25.78, {
		"at": Vector3(0.62, -1.36, -46.0),
		"root": [[18.03, Vector3(0.62, -1.36, -46.0)], [19.3, Vector3(0.62, -1.36, -45.0)], [19.95, Vector3(0.575, -1.275, -35.0)], [20.45, Vector3(0.515, -1.20, -26.0)], [20.95, Vector3(0.45, -1.165, -19.0)], [21.5, Vector3(0.44, -1.16, -17.0)], [23.0, Vector3(0.44, -1.16, -20.0)], [24.3, Vector3(0.44, -1.16, -20.0)], [25.1, Vector3(0.44, -1.15, -17.0)]],
		"boots": {
			"L_": [[_by(0.62, -1.36, -46.0, "L_", 0.135, 0.02)], [19.48, 19.84, _by(0.55, -1.25, -30.0, "L_", 0.125, 0.07), 0.06, 24.0], [20.72, 21.02, _by(0.44, -1.16, -14.0, "L_", 0.135, 0.02), 0.06, 24.0]],
			"R_": [[_by(0.62, -1.36, -46.0, "R_", 0.135, 0.0)], [20.02, 20.50, _by(0.435, -1.145, -20.0, "R_", 0.125, 0.045)]]},
		"weight": [[18.03, -0.2], [18.8, 0.2], [19.1, 0.1], [19.4, -0.8], [19.95, 0.55], [20.2, 0.72], [20.62, -0.65], [20.78, -0.7], [21.15, -0.45], [21.9, -0.2], [22.6, 0.3], [23.3, -0.35], [24.1, -0.5], [24.75, -0.1], [25.78, 0.1]],
		"hips": [[19.2, Vector3.ZERO], [19.5, Vector3(0.0, -0.012, 0.03)], [19.95, Vector3(0.0, 0.0, 0.02)], [20.5, Vector3(0.0, -0.01, 0.03)], [21.1, Vector3.ZERO], [24.3, Vector3.ZERO], [24.8, Vector3(-0.06, -0.012, -0.02)], [25.78, Vector3(-0.05, -0.012, -0.015)]],
		"pelvis": [[18.03, Vector3(0.0, 0.0, 0.0)], [19.35, Vector3(0.0, -2.0, 0.0)], [19.8, Vector3(1.0, -5.0, 0.0)], [20.4, Vector3(1.0, 5.0, 0.0)], [21.0, Vector3.ZERO], [24.2, Vector3.ZERO], [24.8, Vector3(0.0, 3.0, 0.0)]],
		"back": [[18.03, Vector3(0.0, 0.0, 0.0)], [18.9, Vector3(-0.5, -2.0, 0.0)], [19.25, Vector3(2.5, -1.0, -0.5)], [19.6, Vector3(4.0, 3.0, 0.0)], [20.1, Vector3(2.0, 6.0, 0.5)], [20.6, Vector3(1.5, 2.0, 0.0)], [21.2, Vector3(3.0, 6.0, -1.0)], [21.7, Vector3(4.5, 5.0, 0.0)], [22.3, Vector3(3.0, -3.0, 0.0)],
			[23.3, Vector3(5.0, -6.0, -1.0)], [24.0, Vector3(3.5, -4.0, -1.0)], [24.35, Vector3(4.0, -1.0, 1.0)], [24.8, Vector3(8.0, 8.0, 10.5)], [25.35, Vector3(7.0, 8.0, 10.0)], [25.78, Vector3(8.0, 10.0, 9.0)]],
		"face": [[18.03, Vector3(12.0, -42.0, 0.0)], [18.45, Vector3(9.0, -45.0, -1.0)], [18.9, Vector3(6.0, -49.0, -1.0)], [19.2, Vector3(13.0, -49.0, 0.0)], [19.38, Vector3(14.0, -37.0, 1.0)], [19.65, Vector3(6.0, -27.0, 1.0)], [20.0, Vector3(1.0, -17.0, 0.0)], [20.4, Vector3(1.0, -10.0, 0.0)],
			[20.9, Vector3(8.0, -2.0, 0.0)], [21.3, Vector3(10.0, 6.0, 1.0)], [21.68, Vector3(12.0, 5.0, 1.0)], [22.05, Vector3(6.0, -14.0, 0.0)], [22.4, Vector3(3.0, -27.0, -1.0)], [22.9, Vector3(5.0, -35.0, -2.0)], [23.35, Vector3(8.0, -42.0, -5.0)], [23.9, Vector3(8.0, -44.0, -6.0)],
			[24.3, Vector3(6.0, -38.0, -4.0)], [24.7, Vector3(12.0, -22.0, -4.0)], [25.1, Vector3(13.0, -22.0, -8.0)], [25.5, Vector3(12.0, -20.0, -7.0)], [25.72, Vector3(9.0, 0.0, -2.0)], [25.78, Vector3(9.0, 3.0, -1.0)]],
		"words": [[21.98, 3.5], [22.25, 3.0], [22.62, 4.0], [23.05, 3.0], [23.5, 4.5], [24.02, 2.5], [24.9, 3.0], [25.3, 2.5]],
		"left": [[18.03, "back"], [19.04, "back"], [19.68, Vector3(0.37, 0.94, -0.06), null, null, Vector3(0.5, 0.0, -0.8), EASY], [20.15, "hang"], [24.1, "hang"],
			[24.40, Vector3(0.41, 1.06, 0.20), Vector3(0.35, -0.2, 0.9), Vector3(-0.75, 0.4, 0.5), Vector3(0.35, -0.5, -0.8), TELLS], [24.72, Vector3(0.65, 1.18, 0.15), Vector3(0.90, 0.02, 0.43), Vector3(-0.12, 0.64, 0.76), Vector3(0.25, -0.6, -0.75), OPEN],
			[25.02, Vector3(0.655, 1.155, 0.15), Vector3(0.90, -0.06, 0.43), Vector3(-0.10, 0.66, 0.74), Vector3(0.25, -0.6, -0.75), OPEN], [25.28, Vector3(0.665, 1.185, 0.15), Vector3(0.90, 0.04, 0.43), Vector3(-0.12, 0.65, 0.75), Vector3(0.25, -0.6, -0.75), OPEN], [25.78, Vector3(0.66, 1.16, 0.155), Vector3(0.89, -0.05, 0.45), Vector3(-0.10, 0.66, 0.74), Vector3(0.25, -0.6, -0.75), OPEN]],
		"right": [[18.03, "back"], [20.72, "back"], [21.1, Vector3(-0.33, 0.94, -0.06), null, null, Vector3(-0.5, 0.0, -0.8), EASY], [21.55, "hang"]],
	})


## Bent over the map as he sees it, he straightens, looks at the man across
## from him and tells him how it is, with his head alone: his words, a nod.
func tells() -> Array:
	return _plays(25.78, 29.17, {
		"at": Vector3(0.47, -1.50, 14.0),
		"boots": {"L_": [[_by(0.47, -1.50, 14.0, "L_", 0.135, 0.05)]], "R_": [[_by(0.47, -1.50, 14.0, "R_", 0.135, -0.02)]]},
		"weight": [[25.78, 0.6], [26.1, 0.55], [26.7, -0.2], [27.6, -0.45], [28.5, -0.3], [29.17, 0.0]],
		"hips": [[25.78, Vector3(0.0, -0.015, -0.03)], [26.5, Vector3(0.0, 0.0, 0.012)], [27.2, Vector3.ZERO]],
		"pelvis": [[25.78, Vector3(5.0, -9.0, 0.0)], [26.0, Vector3(4.0, -6.0, 0.0)], [26.6, Vector3(0.0, 6.0, 0.0)], [29.17, Vector3(0.0, 5.0, 0.0)]],
		"back": [[25.78, Vector3(17.0, -14.0, 3.0)], [25.95, Vector3(13.5, -10.0, 3.0)], [26.4, Vector3(1.0, 6.0, 0.0)], [26.75, Vector3(-3.0, 9.0, -1.0)], [27.3, Vector3(0.0, 7.0, 0.0)], [28.2, Vector3(3.0, 7.0, 0.5)], [28.7, Vector3(1.0, 6.0, 0.5)], [29.17, Vector3(1.5, 7.0, 0.0)]],
		"face": [[25.78, Vector3(23.0, -16.0, -3.0)], [25.9, Vector3(20.0, -12.0, -3.0)], [26.1, Vector3(10.0, 10.0, 0.0)], [26.35, Vector3(1.0, 30.0, 2.0)], [26.7, Vector3(1.0, 36.0, 2.0)], [27.2, Vector3(3.0, 37.0, 2.0)], [27.7, Vector3(2.0, 35.0, 3.0)], [28.05, Vector3(3.0, 36.0, 2.0)], [28.24, Vector3(11.0, 36.0, 1.0)], [28.5, Vector3(3.0, 36.0, 1.0)], [29.17, Vector3(5.0, 38.0, 1.0)]],
		"words": [[26.45, 2.5], [26.85, 3.0], [27.5, 4.0], [27.85, 3.0], [28.75, 2.5]],
		"left": [[25.78, Vector3(0.44, 1.00, 0.26), Vector3(0.5, -0.35, 0.78), Vector3(-0.6, 0.5, 0.5), Vector3(0.35, -0.7, -0.6), TELLS], [26.05, Vector3(0.40, 0.92, 0.22), Vector3(0.35, -0.65, 0.65), Vector3(-0.85, 0.2, 0.3), Vector3(0.35, -0.5, -0.75), EASY], [26.5, "hang"]],
		"right": HANGS_EASY,
	})


## As minks gives his orders: his head goes round to him, then the rest of
## him, a step of each boot; then he only listens, looks over to where minks
## has sent the next man, and nods.
func watches() -> Array:
	return _plays(35.08, 44.52, {
		"at": Vector3(0.66, -1.31, 14.0),
		"root": [[35.08, Vector3(0.66, -1.31, 14.0)], [35.55, Vector3(0.66, -1.31, 13.0)], [36.3, Vector3(0.66, -1.31, -10.0)], [36.95, Vector3(0.66, -1.31, -27.0)], [38.0, Vector3(0.66, -1.31, -29.0)], [44.52, Vector3(0.66, -1.31, -29.0)]],
		"boots": {"L_": [[_by(0.66, -1.31, 14.0, "L_", 0.13, 0.0)], [36.44, 36.74, _by(0.66, -1.31, -28.0, "L_", 0.13, 0.03), 0.06, 24.0]],
			"R_": [[_by(0.66, -1.31, 14.0, "R_", 0.13, 0.03)], [35.90, 36.21, _by(0.66, -1.31, -30.0, "R_", 0.13, -0.02), 0.055, 24.0]]},
		"weight": [[35.08, -0.3], [35.5, -0.1], [35.84, 0.75], [36.1, 0.7], [36.4, -0.75], [36.62, -0.7], [37.1, 0.0], [38.2, 0.5], [39.6, 0.55], [40.9, -0.45], [42.6, -0.55], [43.4, -0.3], [44.52, -0.45]],
		"pelvis": [[35.08, Vector3.ZERO], [35.6, Vector3(0.0, -2.0, 0.0)], [36.05, Vector3(0.0, -6.0, 0.0)], [36.6, Vector3(0.0, 1.0, 0.0)], [37.2, Vector3.ZERO]],
		"back": [[35.08, Vector3(0.0, 1.0, 0.0)], [35.5, Vector3(0.0, -2.0, 0.0)], [36.0, Vector3(1.0, -9.0, 0.0)], [36.7, Vector3(1.0, -5.0, 0.0)], [37.5, Vector3(2.0, -3.0, 0.0)], [39.0, Vector3(0.0, -3.0, 0.0)], [40.6, Vector3(-1.0, -4.0, 0.0)], [41.8, Vector3(1.0, 2.0, 0.0)], [43.0, Vector3(1.0, 2.0, 0.0)], [43.35, Vector3(3.0, 1.0, 0.0)], [43.8, Vector3(1.0, 0.0, 0.0)], [44.52, Vector3(3.0, 1.0, 0.0)]],
		"face": [[35.08, Vector3(3.0, 10.0, 0.0)], [35.3, Vector3(4.0, 7.0, 0.0)], [35.7, Vector3(6.0, -12.0, 0.0)], [36.0, Vector3(6.0, -25.0, 0.0)], [36.4, Vector3(6.0, -46.0, 1.0)], [36.85, Vector3(8.0, -57.0, 1.0)], [37.7, Vector3(9.0, -58.0, 1.0)], [38.5, Vector3(8.0, -57.0, 1.0)], [39.1, Vector3(4.0, -60.0, 2.0)], [40.4, Vector3(3.0, -62.0, 2.0)], [40.95, Vector3(5.0, -58.0, 1.0)],
			[41.45, Vector3(5.0, -44.0, 1.0)], [42.0, Vector3(4.0, -33.0, 1.0)], [42.95, Vector3(3.0, -31.0, 1.0)], [43.1, Vector3(3.0, -31.0, 1.0)], [43.32, Vector3(14.0, -35.0, 1.0)], [43.62, Vector3(3.0, -38.0, 1.0)], [44.05, Vector3(2.0, -37.0, 2.0)], [44.3, Vector3(6.0, -39.0, 1.0)], [44.52, Vector3(8.0, -35.0, 0.0)]],
		"words": [[43.62, 3.0], [43.95, 3.5]],
		"left": HANGS_EASY, "right": HANGS_EASY,
	})


## Face to face with minks: his word on it, his head a little to one side; he
## looks down, folds his arms, and it is settled with a nod.
func vows() -> Array:
	return _plays(44.52, 47.93, {
		"at": Vector3(1.01, -1.40, -74.0),
		"boots": {"L_": [[_by(1.01, -1.40, -74.0, "L_", 0.135, 0.03)]], "R_": [[_by(1.01, -1.40, -74.0, "R_", 0.135, 0.0)]]},
		"weight": [[44.52, 0.3], [45.2, 0.45], [45.7, 0.2], [46.35, -0.5], [47.2, -0.6], [47.93, -0.5]],
		"back": [[44.52, Vector3(1.0, 1.0, 0.0)], [44.95, Vector3(3.0, 0.0, -1.0)], [45.6, Vector3(1.5, 1.0, -1.0)], [46.0, Vector3(4.0, 5.0, 0.0)], [46.4, Vector3(-1.0, -4.0, -1.0)], [46.9, Vector3(-2.5, -5.0, -1.5)], [47.93, Vector3(-1.5, -5.0, -1.5)]],
		"face": [[44.52, Vector3(3.0, -68.0, 1.0)], [44.8, Vector3(5.0, -75.0, -2.0)], [45.02, Vector3(5.0, -79.0, -4.0)], [45.2, Vector3(3.0, -73.0, -4.0)], [45.38, Vector3(4.0, -79.0, -4.0)], [45.56, Vector3(5.0, -74.0, -3.0)], [45.8, Vector3(8.0, -66.0, 1.0)], [46.05, Vector3(13.0, -64.0, 2.0)], [46.2, Vector3(12.0, -65.0, 1.0)], [46.5, Vector3(3.0, -76.0, -5.0)], [46.9, Vector3(2.0, -78.0, -7.0)], [47.3, Vector3(3.0, -78.0, -6.0)], [47.45, Vector3(9.0, -78.0, -5.0)], [47.68, Vector3(3.0, -78.0, -5.0)], [47.93, Vector3(3.0, -78.0, -5.0)]],
		"words": [[45.26, 3.0], [45.55, 2.0], [45.86, 3.5], [46.65, 2.0]],
		"shrug": [[45.8, Vector3.ZERO], [46.4, Vector3(4.0, 5.0, 5.0)], [46.9, Vector3(2.0, 3.0, 4.0)]],
		"left": [[44.52, "hang"], [45.82, "hang"], [46.16, Vector3(0.16, 1.13, 0.36), null, null, Vector3(0.75, -0.6, 0.0), EASY], [46.46, Vector3(-0.195, 1.325, 0.285), Vector3(-0.70, 0.60, -0.36), Vector3(-0.36, 0.05, -0.93), Vector3(0.7, -0.65, 0.35), OPEN], [46.64, Vector3(-0.21, 1.33, 0.262), Vector3(-0.69, 0.56, -0.44), Vector3(-0.42, 0.05, -0.90), Vector3(0.7, -0.65, 0.35), OPEN],
			[46.98, Vector3(-0.19, 1.225, 0.235), Vector3(-0.78, 0.10, -0.60), Vector3(-0.40, 0.10, -0.90), Vector3(0.7, -0.68, 0.35), GRIPS], [47.93, Vector3(-0.19, 1.22, 0.235), Vector3(-0.78, 0.10, -0.60), Vector3(-0.40, 0.10, -0.90), Vector3(0.7, -0.68, 0.35), GRIPS]],
		"right": [[44.52, "hang"], [45.70, "hang"], [46.08, Vector3(-0.10, 1.15, 0.41), null, null, Vector3(-0.75, -0.6, 0.0), EASY], [46.40, Vector3(0.195, 1.345, 0.335), Vector3(0.66, 0.62, -0.40), Vector3(-0.50, -0.02, -0.86), Vector3(-0.7, -0.6, 0.45), OPEN], [46.60, Vector3(0.215, 1.35, 0.305), Vector3(0.66, 0.58, -0.48), Vector3(-0.56, -0.02, -0.82), Vector3(-0.7, -0.6, 0.45), OPEN],
			[46.92, Vector3(0.215, 1.255, 0.27), Vector3(0.74, 0.12, -0.66), Vector3(-0.60, 0.05, -0.78), Vector3(-0.7, -0.65, 0.45), GRIPS], [47.93, Vector3(0.215, 1.25, 0.27), Vector3(0.74, 0.12, -0.66), Vector3(-0.60, 0.05, -0.78), Vector3(-0.7, -0.65, 0.45), GRIPS]],
	})


## He sees minks off: a nod to him, and his head goes after him as he leaves.
func sees_off() -> Array:
	return _plays(47.93, 50.87, {
		"at": Vector3(0.63, -1.42, -26.0),
		"boots": {"L_": [[_by(0.63, -1.42, -26.0, "L_", 0.13, 0.0)]], "R_": [[_by(0.63, -1.42, -26.0, "R_", 0.13, 0.02)]]},
		"weight": [[47.93, 0.3], [49.4, 0.4], [50.3, -0.2], [50.87, -0.45]],
		"pelvis": [[50.0, Vector3.ZERO], [50.87, Vector3(0.0, 6.0, 0.0)]],
		"back": [[47.93, Vector3(0.0, 1.0, 0.0)], [48.55, Vector3(2.5, 1.0, 0.0)], [49.0, Vector3(0.0, 0.0, 0.0)], [50.1, Vector3(0.0, 1.0, 0.0)], [50.87, Vector3(3.5, 13.0, 0.0)]],
		"face": [[47.93, Vector3(1.0, 10.0, 0.0)], [48.32, Vector3(0.0, 9.0, 0.0)], [48.56, Vector3(11.0, 9.0, 0.0)], [48.86, Vector3(1.0, 8.0, 0.0)], [49.4, Vector3(0.0, 9.0, 0.0)], [50.02, Vector3(2.0, 11.0, 0.0)], [50.3, Vector3(6.0, 15.0, 0.0)], [50.62, Vector3(11.0, 24.0, -1.0)], [50.87, Vector3(11.0, 29.0, -2.0)]],
		"left": HANGS_EASY, "right": HANGS_EASY,
	})


## The walk he goes aboard with, and when his boots come down in it (the left
## one, the right one).
const STRIDES := "stride/stern"
const COMES_DOWN := [0.27, 0.735]
const FLOOR_UP := 0.244               ## her bay floor over the deck (CineBrief.STEP)


## It is said and done: he rubs his hands and lets them go, looks at the men,
## turns to his left as the map goes out, walks round behind them to the
## gunship, up her step without breaking his stride, and comes about in her
## bay, where he stands easy and sees them in.
func boards() -> Array:
	# (which moment of the walk he is at, how much of it there is in him, and
	# in his arms)
	var stride := [[51.64, -0.12], [51.98, COMES_DOWN[0]], [52.40, COMES_DOWN[1]], [52.83, 0.933 + COMES_DOWN[0]], [53.29, 0.933 + COMES_DOWN[1]], [53.75, 1.867 + COMES_DOWN[0]], [54.21, 1.867 + COMES_DOWN[1]], [54.68, 2.8 + COMES_DOWN[0]], [55.14, 2.8 + COMES_DOWN[1]], [55.58, 3.733 + 0.2]]
	var walking := [[51.62, 0.0], [52.05, 0.75], [52.4, 0.9], [52.95, 0.9], [53.35, 0.7], [53.9, 0.75], [54.4, 0.65], [54.95, 0.5], [55.55, 0.0]]
	var swings := [[52.2, 0.0], [52.48, 0.12], [52.78, 0.55], [53.0, 0.65], [53.8, 0.6], [54.4, 0.4], [55.0, 0.25], [55.6, 0.0]]
	return _plays(50.87, 59.08, {
		"at": Vector3(0.69, -1.46, -10.0),
		"base": [STAND, 2.0, 0.8],
		"onto": func(p: Dictionary, t: float) -> Dictionary:
			var w := line(walking, t)
			if w > 0.0:
				var q := pose_of(STRIDES, fposmod(on_straight(stride, t), b._clip(STRIDES).length))
				var arms := p.duplicate()
				mixed(arms, q, line(swings, t))
				mixed(p, q, w)
				arms_from(p, arms)
			return p,
		"walks": [[51.75, 0.0], [52.1, 1.0], [55.0, 1.0], [55.6, 0.0]],
		"climbs": [[53.10, 0.0], [53.28, 0.05], [53.42, 0.14], [53.56, 0.215], [53.72, FLOOR_UP]],
		"root": [[50.87, Vector3(0.69, -1.46, -13.0)], [51.2, Vector3(0.70, -1.46, -10.0)], [51.55, Vector3(0.715, -1.46, -5.0)], [51.75, Vector3(0.73, -1.46, 3.0)], [51.95, Vector3(0.77, -1.465, 24.0)], [52.15, Vector3(0.85, -1.53, 66.0)], [52.35, Vector3(0.99, -1.64, 100.0)], [52.55, Vector3(1.15, -1.77, 120.0)], [52.75, Vector3(1.32, -1.88, 137.0)], [52.95, Vector3(1.47, -1.98, 151.0)],
			[53.12, Vector3(1.57, -2.08, 160.0)], [53.28, Vector3(1.645, -2.19, 167.0)], [53.43, Vector3(1.675, -2.36, 172.0)], [53.58, Vector3(1.70, -2.54, 177.0)], [53.75, Vector3(1.74, -2.72, 184.0)], [53.95, Vector3(1.79, -2.91, 194.0)], [54.2, Vector3(1.81, -3.10, 215.0)], [54.5, Vector3(1.78, -3.28, 244.0)], [54.8, Vector3(1.69, -3.42, 275.0)], [55.1, Vector3(1.58, -3.52, 304.0)], [55.4, Vector3(1.50, -3.58, 328.0)], [55.75, Vector3(1.47, -3.61, 344.0)], [56.4, Vector3(1.47, -3.61, 350.0)]],
		"boots": {
			"L_": [[_by(0.69, -1.46, -10.0, "L_", 0.13, 0.03)], [51.64, 51.98, _by(0.95, -1.54, 80.0, "L_", 0.08, 0.0, 0.0)], [52.43, 52.83, _by(1.59, -1.87, 154.0, "L_", 0.085, 0.0, 2.0)], [53.32, 53.75, _by(1.77, -2.96, 192.0, "L_", 0.09, 0.0, 4.0).slice(0, 3) + [FLOOR_UP], 0.095], [54.25, 54.68, _by(1.74, -3.37, 270.0, "L_", 0.10, 0.0, 6.0).slice(0, 3) + [FLOOR_UP]], [55.18, 55.56, _by(1.47, -3.61, 348.0, "L_", 0.125, 0.02, 10.0).slice(0, 3) + [FLOOR_UP]]],
			"R_": [[_by(0.69, -1.46, -10.0, "R_", 0.13, 0.0)], [51.99, 52.40, _by(1.14, -1.80, 122.0, "R_", 0.08, 0.0, 0.0)], [52.86, 53.31, _by(1.68, -2.55, 172.0, "R_", 0.085, 0.0, 4.0).slice(0, 3) + [FLOOR_UP], 0.045], [53.79, 54.21, _by(1.86, -3.20, 232.0, "R_", 0.09, 0.0, 0.0).slice(0, 3) + [FLOOR_UP]], [54.72, 55.14, _by(1.47, -3.61, 342.0, "R_", 0.125, 0.0, 10.0).slice(0, 3) + [FLOOR_UP]]]},
		"weight": [[50.87, -0.45], [51.2, -0.2], [51.42, -0.4], [51.66, -0.85], [51.99, 0.0], [52.2, 0.5], [52.42, 0.0], [52.63, -0.5], [52.85, 0.0], [53.06, 0.55], [53.31, 0.0], [53.52, -0.6], [53.77, 0.0], [53.98, 0.5], [54.23, 0.0], [54.45, -0.5], [54.70, 0.0], [54.92, 0.5], [55.16, 0.0], [55.36, -0.55], [55.60, -0.2], [56.15, -0.1], [56.6, -0.4], [57.0, -0.5], [57.8, 0.35], [59.08, 0.5]],
		"pelvis": [[50.87, Vector3(0.0, -8.0, 0.0)], [51.3, Vector3(0.0, -2.0, 0.0)], [51.7, Vector3.ZERO]],
		"back": [[50.87, Vector3(5.0, -14.0, -1.0)], [51.1, Vector3(3.0, -9.0, -1.0)], [51.3, Vector3(-1.0, 1.0, 0.0)], [51.6, Vector3(0.0, 2.0, 0.0)], [51.8, Vector3(1.0, 9.0, 1.0)], [51.98, Vector3(2.0, 12.0, 2.0)], [52.2, Vector3(4.0, 10.0, 3.0)], [52.5, Vector3(5.0, 8.0, 2.0)], [52.8, Vector3(5.0, 2.0, 0.0)], [53.15, Vector3(5.5, 0.0, 0.0)], [53.4, Vector3(6.0, 0.0, -1.0)], [53.72, Vector3(4.5, 2.0, 0.0)], [54.1, Vector3(1.5, 6.0, 1.0)], [54.5, Vector3(1.0, 8.0, 1.0)], [55.1, Vector3(0.5, 5.0, 0.0)], [55.8, Vector3(-0.5, -1.0, 0.0)], [56.6, Vector3(0.0, -4.0, 0.0)], [57.6, Vector3(0.5, 4.0, 0.0)], [59.08, Vector3(0.0, 0.0, 0.0)]],
		"face": [[50.87, Vector3(22.0, -38.0, -2.0)], [50.98, Vector3(18.0, -30.0, -1.0)], [51.14, Vector3(8.0, -14.0, 0.0)], [51.34, Vector3(3.0, -4.0, 0.0)], [51.55, Vector3(3.0, -4.0, 0.0)], [51.68, Vector3(6.0, 1.0, 0.0)], [51.8, Vector3(7.0, 13.0, 1.0)], [51.95, Vector3(6.0, 42.0, 1.0)], [52.1, Vector3(3.0, 73.0, 1.0)], [52.25, Vector3(3.0, 92.0, 0.0)], [52.42, Vector3(4.0, 110.0, 0.0)], [52.65, Vector3(5.0, 142.0, 0.0)], [52.82, Vector3(6.0, 162.0, 0.0)], [52.98, Vector3(12.0, 170.0, 0.0)], [53.16, Vector3(18.0, 175.0, 0.0)], [53.42, Vector3(9.0, 182.0, 0.0)], [53.7, Vector3(4.0, 196.0, 0.0)],
			[54.0, Vector3(3.0, 226.0, 0.0)], [54.35, Vector3(3.0, 264.0, 1.0)], [54.72, Vector3(5.0, 306.0, 1.0)], [55.05, Vector3(9.0, 338.0, 0.0)], [55.4, Vector3(9.0, 356.0, 0.0)], [55.85, Vector3(9.0, 359.0, 0.0)], [56.2, Vector3(10.0, 372.0, 1.0)], [56.6, Vector3(8.0, 386.0, 1.0)], [57.1, Vector3(5.0, 388.0, 0.0)], [57.5, Vector3(9.0, 366.0, 0.0)], [57.95, Vector3(11.0, 354.0, -1.0)], [58.3, Vector3(9.0, 344.0, 0.0)], [59.08, Vector3(9.0, 340.0, 0.0)]],
		"words": [[56.35, 4.0]],
		"left": [[50.87, Vector3(0.035, 1.225, 0.33), Vector3(-0.72, 0.60, 0.35), Vector3(-0.45, -0.15, -0.88), Vector3(0.85, -0.5, 0.0), [0.35, 0.45, 0.5, 0.55, 0.6]], [50.99, Vector3(0.015, 1.205, 0.35), Vector3(-0.75, 0.50, 0.42), Vector3(-0.45, -0.2, -0.85), Vector3(0.85, -0.5, 0.0), [0.35, 0.45, 0.5, 0.55, 0.6]], [51.1, Vector3(0.045, 1.225, 0.33), Vector3(-0.70, 0.52, 0.45), Vector3(-0.5, -0.25, -0.8), Vector3(0.85, -0.5, 0.0), EASY],
			[51.27, Vector3(0.17, 1.12, 0.32), Vector3(-0.35, 0.05, 0.92), Vector3(-0.75, -0.6, -0.2), Vector3(0.85, -0.45, -0.2), EASY], [51.48, Vector3(0.33, 0.98, 0.25), null, null, Vector3(0.7, -0.3, -0.6), EASY], [51.82, "hang"]],
		"right": [[50.87, Vector3(-0.035, 1.21, 0.305), Vector3(0.30, 0.86, 0.40), Vector3(0.88, -0.25, 0.10), Vector3(-0.75, -0.65, 0.0), [0.6, 0.85, 0.9, 0.92, 0.95]], [50.99, Vector3(-0.04, 1.20, 0.31), Vector3(0.32, 0.84, 0.44), Vector3(0.88, -0.25, 0.10), Vector3(-0.75, -0.65, 0.0), [0.6, 0.85, 0.9, 0.92, 0.95]], [51.1, Vector3(-0.05, 1.20, 0.31), Vector3(0.30, 0.75, 0.58), Vector3(0.9, -0.3, 0.05), Vector3(-0.75, -0.65, 0.0), [0.6, 0.8, 0.85, 0.88, 0.9]],
			[51.25, Vector3(-0.17, 1.13, 0.31), Vector3(0.3, 0.15, 0.92), Vector3(0.85, -0.45, -0.2), Vector3(-0.85, -0.45, -0.2), EASY], [51.45, Vector3(-0.33, 0.99, 0.23), null, null, Vector3(-0.7, -0.3, -0.6), EASY], [51.8, "hang"]],
	})


## A line gone along at an even pace from mark to mark.
static func on_straight(keys: Array, t: float) -> float:
	for i in keys.size() - 1:
		if t < float(keys[i + 1][0]):
			return lerpf(float(keys[i][1]), float(keys[i + 1][1]), clampf((t - float(keys[i][0])) / (float(keys[i + 1][0]) - float(keys[i][0])), 0.0, 1.0))
	return float(keys[-1][1])
