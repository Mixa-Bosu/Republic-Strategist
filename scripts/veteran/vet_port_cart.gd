class_name VetPortCart
extends RefCounted
## The business at the food cart: the hawker lifts the lid, steam comes out, he
## takes a bun and holds it over the counter; the man who bought it has his
## helmet off and under his arm by then, takes it, bites it, and stands very
## still. Or it goes into paper, and then into his pocket.
##
##   serve(rig, "eat")       done("dumpling") after 8 s; he keeps his bun and his helmet in his hands
##   serve(null, "more")     the same man buys a second one, in paper, and puts his helmet back on; done("wrap") after 8 s
##   serve(rig, "wrap")      only the one in paper, helmet on; done("dumpling") after 6 s
##
## Every place is in the cart's own space (you stand before it at +z). Hands
## are laid on after the men's clips have run (VetPortAfter), so whoever moves
## them about can go on doing it.

const SELLER := Vector3(-0.24, 0, -0.775)
const BUYER := Vector3(-0.16, 0, 0.77)
const LID := VetPortKit.BASKET + Vector3(0, 0.09, 0)
const LID_GRIP := Vector3(0, 0.115, 0)
const LID_UP := Vector3(0.02, 1.52, -0.12)
const BUN := VetPortKit.BASKET + Vector3(-0.0676, 0.004, -0.093)
const MEET := Vector3(-0.085, 1.30, 0.045)
const WRAP_AT := VetPortKit.PAPER_AT + Vector3(0, 0.002, 0)
const WIPES := Vector3(-0.42, 0.982, -0.36)

var place: LivePlace
var xf := Transform3D.IDENTITY
var parts := {}
var seller: TrooperRig
var man: VetPortLife.Man
var buyer: TrooperRig
var how := ""                      # eat, more, wrap, or "" (nobody is buying)
var t := 0.0
var bun: Node3D                    # the one that is on its way
var paper: Node3D
var hat: Node3D
var hat_u := 0.0                   # 0 on his head, 1 under his arm
var hat_to := 0.0
var _has := false                  # he has the bitten one in his hand
var _bitten: Node3D
var _still := false
var _stood := Vector3.ZERO
var _steam: VetHaze
var _puff: VetHaze
var _of_bun: VetHaze
var _after := {}
var _rest := {}
var _told := false
var _lid_told := 0                 # 1: he has lifted it, 2: it is back on
var _r_from := Vector3.ZERO
var _rag: MeshInstance3D           # what he wipes the top with while nobody buys
var _idle := 1.0                   # 1 while he does
var _wipes := 0.0                  # how hard, and for how long still (below 0: he rests)
var _wipe_for := 4.0
var _wt := 0.0


func _init(to: LivePlace, town: VetPortTown, at: VetPortLife.Man) -> void:
	place = to
	parts = town.cart
	xf = (parts.node as Node3D).transform
	man = at
	seller = at.rig
	_steam = VetHaze.make(parts.node, AABB((parts.pot_at as Vector3) + Vector3(-0.22, -0.02, -0.2), Vector3(0.44, 1.0, 0.4)), 16, 0.34, Color("cfdcea"), 0.10)
	_steam.flow = Vector3(0.02, 0.34, 0.02)
	_puff = VetHaze.make(parts.node, AABB(VetPortKit.BASKET + Vector3(-0.3, -0.02, -0.3), Vector3(0.6, 0.95, 0.6)), 26, 0.36, Color("dfe8f2"), 0.15)
	_puff.flow = Vector3(0.03, 0.5, 0.04)
	_puff.level = 0.12
	_rag = MeshInstance3D.new()
	_rag.name = "Rag"
	(parts.node as Node3D).add_child(_rag)
	var s := VetPortPile.new()
	var linen := VetPortKit.paint("8f8876", 0.95)
	s.box(Vector3(0.17, 0.010, 0.12), Vector3(0, 0.005, 0), linen, Vector3(0, 4, 0))
	s.box(Vector3(0.12, 0.012, 0.10), Vector3(0.015, 0.015, -0.01), linen, Vector3(0, -17, 3))
	s.commit(_rag, VetPortKit.own(0.1), true, "Linen")
	VetPortAfter.on(seller, _sell)


func serve(to: TrooperRig, what: String) -> void:
	if to != null:
		buyer = to
		_stood = buyer.position
	if buyer == null:
		return
	if not _after.has(buyer):
		_after[buyer] = VetPortAfter.on(buyer, _buy)
	# (nobody reaches across a street for it)
	var here: Transform3D = place.marks.cart
	if buyer.position.distance_to(here.origin) > 3.0:
		buyer.transform = here
		_stood = here.origin
	how = what
	t = 0.0
	_told = false
	_lid_told = 0
	man.busy = true
	if bun == null:
		bun = VetPortKit.bun()
		(parts.node as Node3D).add_child(bun)
		paper = VetPortKit.wrap()
		(parts.node as Node3D).add_child(paper)
		_bitten = VetPortKit.bun()
		place.add_child(_bitten)
		var bite := VetKit.ball(_bitten, Vector3(0, 0.030, 0.040), 0.021, VetPortKit.own(0.0))
		var s := SphereMesh.new()
		s.radius = 0.021
		s.height = 0.040
		bite.mesh = s
		var meat := StandardMaterial3D.new()
		meat.albedo_color = Color("8a4a28")
		meat.roughness = 0.35
		bite.material_override = meat
		_bitten.visible = false
	bun.visible = false
	paper.visible = false
	if what == "eat":
		_has = false
		hat_to = 1.0
		if hat == null:
			hat = buyer.take_off("helmet")
			if hat != null:
				place.add_child(hat)
				hat.visible = false
		if hat != null:
			Sfx.play_at("armour_move_1", buyer, -6.0)


func tick(delta: float) -> void:
	_steam.tick(delta)
	_puff.tick(delta)
	var open := 0.0
	if how != "":
		t += delta
		open = VetPortAfter.hump(t, 0.95, 1.4, 3.0, 4.6)
	_puff.level = move_toward(_puff.level, 0.12 + 0.88 * open, delta * 1.6)
	if buyer == null:
		return
	var walks := buyer.position.distance_to(_stood) > 0.5
	if walks and how in ["", "eat"] and (_has or hat_to > 0.0):
		# Somebody walks him away: he puts the rest in his mouth and his helmet on.
		if _has:
			_has = false
			_bitten.visible = false
		hat_to = 0.0
	if how != "" and not _told and t > float({"eat": 7.9, "more": 8.0, "wrap": 6.1}[how]):
		_told = true
		place.done.emit("wrap" if how == "more" else "dumpling")
	if how != "" and t > float({"eat": 8.2, "more": 8.6, "wrap": 6.6}[how]):
		how = ""
		man.busy = false
	if how == "more" and t > 5.6:
		hat_to = 0.0
	_hat(delta)


func at(p: Vector3) -> Vector3:
	return place.global_transform * (xf * p)


func way(v: Vector3) -> Vector3:
	return place.global_basis * (xf.basis * v)


## Where the bun is, as long as it is the hawker's (cart space).
func _bun_path() -> Vector3:
	# (up out of the basket first, and only then across its rim; and past the
	# lid before that comes down)
	var A := VetPortAfter
	var to := MEET if how == "eat" else WRAP_AT
	var up := A.ease_(t, 2.05, 2.55)
	var over := A.ease_(t, 2.35, 3.0) if how == "eat" else A.ease_(t, 2.25, 2.8)
	var down := A.ease_(t, 2.6, 3.15) if how == "eat" else A.ease_(t, 2.5, 3.0)
	var p := Vector3(lerpf(BUN.x, to.x, over), lerpf(BUN.y + 0.19 * up, to.y, down), lerpf(BUN.z, to.z, over))
	return p if how == "eat" else p.lerp(MEET, A.ease_(t, 3.95, 4.6))


func _taken() -> float:
	return 3.45 if how == "eat" else 4.75


## Nobody buys: he wipes the top of his cart, rests on it a while, and wipes on.
func _tidy(delta: float) -> void:
	_idle = move_toward(_idle, 1.0 if how == "" else 0.0, delta / 0.75)
	var w := smoothstep(0.0, 1.0, _idle)
	man.work = Vector3.INF
	_wipe_for -= delta
	if _wipe_for < -4.5:
		_wipe_for = randf_range(4.0, 7.5)
	_wipes = lerpf(_wipes, 1.0 if _wipe_for > 0.0 else 0.0, 1.0 - exp(-2.6 * delta))
	_wt += delta * (0.25 + 0.75 * _wipes)
	var a := _wipes * w
	var p := WIPES + Vector3(0.15 * sin(_wt * 2.7) + 0.05 * sin(_wt * 0.7), 0, 0.045 * sin(_wt * 5.4 + 0.6)) * a
	_rag.position = p
	_rag.rotation.y = 0.35 * a * cos(_wt * 2.7)
	if _wipes > 0.3 and how == "":
		man.work = at(p)
	var feet := {"l": seller.bone_pos("l_foot"), "r": seller.bone_pos("r_foot")}
	var bent := (6.0 + 5.0 * _wipes) * w
	VetPortAfter.turn(seller, "pelvis", bent * 0.3)
	VetPortAfter.turn(seller, "spine", bent * 0.4, 5.0 * a * sin(_wt * 2.7))
	VetPortAfter.turn(seller, "chest", bent * 0.3, 4.0 * a * sin(_wt * 2.7 + 0.3))
	VetPortAfter.turn(seller, "head", -bent * 0.5)
	for s in feet:
		seller.put_foot(s, feet[s], w)


## His hands lie on the top all the time, also between two things he does for
## somebody: down at his sides they would have to go through the edge of it.
func _rests() -> void:
	VetPortAfter.hand(seller, "r", at(_rag.position + Vector3(0, 0.034, -0.01)), way(Vector3(0.25, -0.12, 1.0)), way(Vector3(0, -1, 0)), Vector3(-0.85, -0.5, -0.35), 0.22, 1.0)
	VetPortAfter.hand(seller, "l", at(Vector3(0.10, 0.996, -0.44)), way(Vector3(-0.35, -0.1, 1.0)), way(Vector3(0, -1, 0)), Vector3(0.85, -0.5, -0.35), 0.18, 1.0)


func _sell(delta: float) -> void:
	_tidy(delta)
	var lid: Node3D = parts.lid
	if how == "" or not seller.is_inside_tree():
		lid.position = LID
		lid.rotation = Vector3.ZERO
		_rests()
		return
	var A := VetPortAfter
	var eat := how == "eat"
	# He leans into it, his boots where they are.
	var feet := {"l": seller.bone_pos("l_foot"), "r": seller.bone_pos("r_foot")}
	var out := A.hump(t, 1.5, 2.1, 3.6, 4.3) if eat else A.hump(t, 1.5, 2.1, 4.8, 5.4)
	var bent := 7.0 * A.hump(t, 0.3, 0.9, 5.0, 5.8) + 8.0 * out
	VetPortAfter.turn(seller, "pelvis", bent * 0.35)
	VetPortAfter.turn(seller, "spine", bent * 0.35)
	VetPortAfter.turn(seller, "chest", bent * 0.30)
	var p := _bun_path()
	var hand := at(p + Vector3(-0.004, 0.058, -0.014))
	var rw := A.hump(t, 1.45, 2.0, _taken() + 0.12, _taken() + 0.85)
	VetPortAfter.hips(seller, way(Vector3(0, 0, 0.055 * rw)))
	bent += VetPortAfter.reach_over(seller, "r", hand, rw, 40.0)
	VetPortAfter.turn(seller, "head", 16.0 * A.hump(t, 0.2, 0.7, 2.2, 2.8) - maxf(bent - 15.0, 0.0) * 0.8)
	for s in feet:
		seller.put_foot(s, feet[s], clampf(bent / 4.0, 0.0, 1.0))
	_rests()
	# The lid, in his left hand.
	var up := A.ease_(t, 0.95, 1.5) * (1.0 - A.ease_(t, 3.7 if eat else 2.55, 4.4 if eat else 3.15))
	lid.position = A.bow(LID, LID.lerp(LID_UP, 0.5) + Vector3(0, 0.12, 0), LID_UP, up)
	lid.rotation = Vector3(deg_to_rad(-24.0 * up), 0, deg_to_rad(-46.0 * up))
	var lw := A.hump(t, 0.25, 0.85, 4.5 if eat else 3.2, 5.1 if eat else 3.55)
	VetPortAfter.hand(seller, "l", at(lid.transform * (LID_GRIP + Vector3(0, 0.012, 0))), way(lid.basis * Vector3(-0.35, -0.55, 1.0)), way(lid.basis * Vector3(0, -1, 0.1)), Vector3(0.8, -0.8, -0.1), 0.8, lw)
	# (once each, not every frame from there on)
	if t > 0.90 and _lid_told < 1:
		_lid_told = 1
		Sfx.play_near("cart_lid_off", lid, 0.0, 2.0, 16.0)
	if t > (4.28 if eat else 3.03) and _lid_told < 2:
		_lid_told = 2
		Sfx.play_near("cart_lid_on", lid, 0.0, 2.0, 16.0)
	# The bun, in his right one; or the paper, folded round it with both.
	var there := t < _taken()
	var fold := A.ease_(t, 3.2, 3.9) if not eat else 0.0
	bun.visible = there and t > 2.05 and fold < 0.5
	paper.visible = there and fold >= 0.02
	(parts.buns[3] as Node3D).visible = t < 2.05 and how != "more" or (how == "more" and false) or how == ""
	if how == "more":
		(parts.buns[2] as Node3D).visible = t < 2.05
	bun.position = p
	paper.position = p + Vector3(0, 0.004, 0)
	paper.scale = Vector3.ONE * lerpf(0.55, 1.0, fold)
	paper.rotation.y = fold * 1.9
	var work := A.hump(t, 3.2, 3.35, 3.8, 3.95) if not eat else 0.0
	var fid := Vector3(sin(t * 11.0) * 0.022, absf(sin(t * 8.0)) * 0.02, cos(t * 9.0) * 0.018) * work
	VetPortAfter.hand(seller, "r", hand + way(fid + Vector3(-0.03, 0, 0) * work), way(Vector3(0.12, -0.42, 1.0)), way(Vector3(0, -1.0, 0.25)), Vector3(-0.8, -0.8, -0.1), 0.62, rw)
	if not eat:
		var l2 := A.hump(t, 3.2, 3.55, 3.9, 4.5)
		if l2 > 0.0:
			VetPortAfter.hand(seller, "l", at(WRAP_AT + Vector3(0.055, 0.045, -0.01) - fid), way(Vector3(-0.35, -0.4, 1.0)), way(Vector3(-0.7, -0.7, 0.1)), Vector3(0.8, -0.8, -0.1), 0.55, l2)
	if _taken() < t and t < _taken() + 0.3 and not eat and not paper.has_meta("rustled"):
		paper.set_meta("rustled", true)
		Sfx.play_near("cart_paper", paper, 0.0, 2.0, 16.0)


## Off his head, over his face, and under his left arm; or back up.
func _hat(delta: float) -> void:
	if hat == null:
		return
	hat_u = move_toward(hat_u, hat_to, delta / 2.3)


func _hat_at() -> Transform3D:
	var A := VetPortAfter
	var k := buyer.size()
	var on := buyer.worn_at(hat, "helmet")
	var g := buyer.global_transform
	var top := Transform3D(on.basis * Basis(Vector3.RIGHT, deg_to_rad(10)), on.origin + g.basis * Vector3(0, 0.225, 0.075) * k)
	var low := g * Transform3D(Basis(Vector3.UP, deg_to_rad(24)) * Basis(Vector3.BACK, deg_to_rad(-9)), Vector3(0.272, 0.90, 0.075) * k)
	var a := A.ease_(hat_u, 0.28, 0.60)
	var b := A.ease_(hat_u, 0.54, 1.0)
	var x := on.interpolate_with(top, a)
	if b > 0.0:
		x = top.interpolate_with(low, b)
		x.origin += g.basis * Vector3(0.05, 0.0, 0.17) * k * sin(PI * b)
	return x


func _buy(_delta: float) -> void:
	if buyer == null or not buyer.is_inside_tree():
		return
	var A := VetPortAfter
	var g := buyer.global_transform
	var k := buyer.size()
	# --- his helmet
	if hat != null and (hat_u > 0.0 or hat_to > 0.0):
		var off := hat_u > 0.28
		if off != hat.visible:
			hat.visible = off
			buyer.wear(not off)
		var x := _hat_at()
		hat.global_transform = x
		buyer.head_size(lerpf(1.0, 0.8, A.hump(hat_u, 0.25, 0.30, 0.46, 0.58)) if off else 1.0)
		var hold := A.ease_(hat_u, 0.0, 0.26)
		var side := Vector3(0.118, 0.13, 0.03) * k
		var tuck := A.ease_(hat_u, 0.55, 0.95)
		var lp := side.lerp(Vector3(0.10, 0.075, 0.095) * k, tuck)
		var lf := Vector3(-0.1, 0.75, 0.6).lerp(Vector3(-0.55, -0.15, 1.0), tuck).normalized()
		var lb := Vector3(-1, 0, 0).lerp(Vector3(-0.85, 0.2, -0.6), tuck).normalized()
		VetPortAfter.hand(buyer, "l", x * lp, x.basis * lf, x.basis * lb, Vector3(1, -0.3, -0.3).lerp(Vector3(0.6, -0.5, -0.8), tuck), 0.4, hold)
		VetPortAfter.hand(buyer, "r", x * (side * Vector3(-1, 1, 1)), x.basis * Vector3(0.1, 0.75, 0.6), x.basis * Vector3(1, 0, 0), Vector3(-1, -0.3, -0.2), 0.4, hold * (1.0 - A.ease_(hat_u, 0.6, 0.85)))
	elif hat != null and hat_to <= 0.0 and hat.visible:
		hat.visible = false
		buyer.wear(true)
		buyer.head_size(1.0)
	# --- his right hand
	var mouth := buyer.bone_pos("head") + g.basis * Vector3(0.0, 0.035, 0.135) * k
	if hat == null:
		mouth = buyer.bone_pos("head") + g.basis * Vector3(0.0, -0.01, 0.17) * k
	var chest := g * (Vector3(-0.09, 1.16, 0.30) * k)
	var bone := buyer.bone_pos("r_hand")
	var take := at(MEET)
	match how:
		"eat":
			var w := A.ease_(t, 2.45, 3.2)
			var lift := A.ease_(t, 3.6, 4.45)
			var down := A.ease_(t, 7.1, 7.8)
			var p := A.bow(take, take.lerp(mouth, 0.5) - Vector3(0, 0.05, 0), mouth, lift).lerp(chest, down)
			var lean := 9.0 * A.hump(t, 2.5, 3.2, 3.6, 4.2)
			_bend(lean, 0.0, p, w * (1.0 - lift))
			# The bite, and then nothing at all for two seconds.
			VetPortAfter.turn(buyer, "head", 9.0 * A.hump(t, 4.3, 4.55, 4.65, 4.95) - 4.0 * lift * (1.0 - down))
			var still := t > 5.0 and t < 7.1
			if still != _still:
				_still = still
				buyer.clip_speed(0.0 if still else 1.0)
			_hold(p, w, lift * (1.0 - down * 0.6))
			_has = t >= _taken()
			_bite(p, t >= 4.6, lift)
			if t >= 4.6 and not _bitten.has_meta("bit"):
				_bitten.set_meta("bit", true)
				Sfx.play_near("cart_bite", buyer, 0.0, 2.0, 14.0)
		"more":
			# The rest goes in at once. Then the one in paper, into his pocket.
			var gone := A.ease_(t, 0.0, 0.55)
			if _has:
				var p := chest.lerp(mouth, gone)
				_hold(p, 1.0, lerpf(0.4, 1.0, gone))
				_bite(p, true, lerpf(0.4, 1.0, gone))
				if t > 0.6:
					_has = false
					_bitten.visible = false
					_r_from = p
			else:
				_pocket(mouth)
		"wrap":
			_pocket(Vector3.INF)
		_:
			if _has:
				_hold(chest, 1.0, 0.4)
				_bite(chest, true, 0.4)
	bone = Vector3.ZERO


## Over the counter for it, and into the pouch on his belt.
func _pocket(from: Vector3) -> void:
	var A := VetPortAfter
	var g := buyer.global_transform
	var k := buyer.size()
	var take := at(MEET) + Vector3(0, 0.0, 0)
	var pouch := g * (Vector3(-0.205, 0.97, 0.115) * k)
	var w := A.ease_(t, 3.75, 4.5) * (1.0 - A.ease_(t, 5.65, 6.4))
	var first := 1.0 - A.ease_(t, 0.6, 1.3) if from != Vector3.INF else 0.0
	if first > 0.0:
		_hold(from, first, 1.0)
		return
	var u := A.ease_(t, 4.76, 5.62)
	var p := A.bow(take, take.lerp(pouch, 0.6) + g.basis * Vector3(-0.05, 0.10, 0.12), pouch, u)
	_bend(9.0 * A.hump(t, 3.8, 4.5, 4.8, 5.3), 14.0 * A.hump(t, 4.9, 5.4, 5.7, 6.2), p, w * (1.0 - u))
	_hold(p, w, 0.0, u)
	if t >= _taken():
		paper.visible = t < 5.62
		paper.global_position = p + Vector3(0, 0.004, 0)
		if t > 5.5 and not paper.has_meta("in"):
			paper.set_meta("in", true)
			Sfx.play_near("cart_paper", buyer, -3.0, 2.0, 14.0)


## Over the counter a little, and as far as it takes for his hand to get to a place.
func _bend(d: float, head: float, to: Vector3, w: float) -> void:
	if absf(d) + absf(head) + w < 0.01:
		return
	var feet := {"l": buyer.bone_pos("l_foot"), "r": buyer.bone_pos("r_foot")}
	VetPortAfter.turn(buyer, "pelvis", d * 0.35)
	VetPortAfter.turn(buyer, "spine", d * 0.4)
	VetPortAfter.turn(buyer, "chest", d * 0.4)
	d += VetPortAfter.reach_over(buyer, "r", to, w)
	VetPortAfter.turn(buyer, "head", head - d * 0.6, -head * 0.8)
	for s in feet:
		buyer.put_foot(s, feet[s], clampf(absf(d) / 4.0, 0.0, 1.0))


## His right hand under what he has at p: palm up over the counter, turned in
## towards his mouth as it comes up, over the pouch at his belt.
func _hold(p: Vector3, w: float, lifted: float, low := 0.0) -> void:
	var g := buyer.global_basis
	if w < 1.0 and lifted + low <= 0.0:
		# (from his side it goes up before his chest first, or it'd go through the edge of the top)
		var chest := buyer.global_transform * (Vector3(-0.17, 1.22, 0.20) * buyer.size())
		p = VetPortAfter.bow(buyer.palm_point("r"), chest, p, w)
		w = smoothstep(0.0, 0.3, w)
	var fingers := Vector3(0.12, 0.0, 1.0).lerp(Vector3(0.75, 0.45, 0.15), lifted).lerp(Vector3(0.05, -0.9, 0.3), low).normalized()
	var palm := Vector3(0.1, 1.0, 0.0).lerp(Vector3(0.25, 0.35, -0.9), lifted).lerp(Vector3(0.9, 0.1, 0.0), low).normalized()
	VetPortAfter.hand(buyer, "r", p - g * palm * 0.004, g * fingers, g * palm, Vector3(-0.7, -1.0, -0.2), 0.42, w)


func _bite(p: Vector3, bitten: bool, lifted: float) -> void:
	if not _has:
		return
	var g := buyer.global_basis
	var tip := Basis(Vector3.RIGHT, deg_to_rad(-52.0 * lifted))
	var x := Transform3D(g * Basis(Vector3.UP, PI) * tip.inverse(), p)
	if bitten:
		_bitten.visible = true
		_bitten.global_transform = x
		bun.visible = false
	else:
		_bitten.visible = false
		bun.visible = true
		bun.global_transform = x
