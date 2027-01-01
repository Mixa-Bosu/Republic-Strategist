class_name ShipDecks
extends RefCounted
## The decks off the war room's lift: up to the Mixoo-1's cockpit, where Hunker
## is, and down to the hangar.
##
## Each deck is built straight above or below the war room, far enough away
## that nothing of one can be seen from another, and hands the walker its own
## floor plan (boxes, walls, circles) and floor height. Room space: x and z
## are the war room's, y is the deck's floor.

const COCKPIT_Y := 40.0

## The Mixoo-1's flight deck: two seats under a raked canopy, the dash in
## front, nav and systems stations behind, and the lift at the back.
const CANOPY_SILL := 1.0        ## the glass starts above the dash
const CANOPY_TOP := 2.55        ## ...and meets the ceiling
const FRONT := -3.2             ## front of the dash (z)
const BACK := 3.3               ## back wall (z)
const HALF_W := 2.4             ## side walls (x)
const ROOF_FROM := -1.3         ## the ceiling starts here; in front of it is glass
const PILOT := Vector3(-0.85, 0, -1.5)
const COPILOT := Vector3(0.85, 0, -1.5)


static func build_cockpit(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Cockpit"
	root.position = Vector3(0, COCKPIT_Y, 0)
	parent.add_child(root)
	var info := {"root": root, "y": COCKPIT_Y, "boxes": [], "circles": [], "spinners": [],
		"walls": [[Vector2(1, 0), HALF_W - 0.1], [Vector2(-1, 0), HALF_W - 0.1], [Vector2(0, -1), -FRONT - 0.3]]}
	var wall := Models.mat(Color("1a212b"), 0.5, 0.6)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = RoomDressing.FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.08, 0.085, 0.095))
	fm.set_shader_parameter("plate", 0.9)
	var depth := BACK - FRONT
	# Floor and ceiling.
	RoomDressing._box(root, Vector3(HALF_W * 2.0 + 0.2, 0.1, depth + 0.2), Vector3(0, -0.05, (BACK + FRONT) / 2.0), fm)
	RoomDressing._box(root, Vector3(HALF_W * 2.0 + 0.2, 0.12, BACK - ROOF_FROM), Vector3(0, CANOPY_TOP + 0.06, (BACK + ROOF_FROM) / 2.0), Models.mat(Color("0d1117"), 0.5, 0.6))
	# Side walls: full height behind the canopy, a low sill under the side glass.
	for s in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.2, CANOPY_TOP, BACK - ROOF_FROM), Vector3(s * HALF_W, CANOPY_TOP / 2.0, (BACK + ROOF_FROM) / 2.0), wall)
		RoomDressing._box(root, Vector3(0.2, CANOPY_SILL, ROOF_FROM - FRONT), Vector3(s * HALF_W, CANOPY_SILL / 2.0, (ROOF_FROM + FRONT) / 2.0), wall)
		# The canopy's side frame: a post where the roof starts and the rake.
		RoomDressing._box(root, Vector3(0.16, CANOPY_TOP - CANOPY_SILL, 0.16), Vector3(s * HALF_W, (CANOPY_TOP + CANOPY_SILL) / 2.0, ROOF_FROM), trim)
		RoomDressing._box(root, Vector3(0.18, 0.1, ROOF_FROM - FRONT), Vector3(s * HALF_W, CANOPY_SILL, (ROOF_FROM + FRONT) / 2.0), trim)
	# The kit over the plain slabs, and a floor of plates.
	ShipKit.deck(root, "Platform_CenterPlate", Vector2(-HALF_W + 0.1, FRONT), Vector2(HALF_W - 0.1, BACK), 0.004, "hall_deck", 1.6)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(-HALF_W + 0.1, ROOF_FROM), Vector2(HALF_W - 0.1, BACK), CANOPY_TOP - 0.004, "ceil", 1.6, true)
	for s in [-1.0, 1.0]:
		ShipKit.strip(root, "ShortWall_Triangles_Straight", Vector3(s * (HALF_W - 0.1), 0, FRONT), Vector3(s * (HALF_W - 0.1), 0, ROOF_FROM), Vector3(-s, 0, 0), "hall", CANOPY_SILL - 0.05, 1.0, 2.0)
		ShipKit.strip(root, "ShortWall_Metal2_Straight", Vector3(s * (HALF_W - 0.1), 0, ROOF_FROM), Vector3(s * (HALF_W - 0.1), 0, BACK - 0.1), Vector3(-s, 0, 0), "hall", CANOPY_TOP, 2.0, 2.3)
	# The canopy: struts down the rake, a cross bar, and faint glass.
	var rake := Vector2(ROOF_FROM - FRONT, CANOPY_TOP - CANOPY_SILL)
	var rake_len := rake.length()
	var pitch := atan2(rake.y, rake.x)
	var mid := Vector3(0, (CANOPY_TOP + CANOPY_SILL) / 2.0, (ROOF_FROM + FRONT) / 2.0)
	for x in [-HALF_W, -1.25, 0.0, 1.25, HALF_W]:
		var st := RoomDressing._box(root, Vector3(0.12 if absf(x) < HALF_W else 0.16, 0.1, rake_len + 0.1), Vector3(x, mid.y, mid.z), CockpitFit.trim())
		st.rotation.x = -pitch
	for k in [0.0, 0.55, 1.0]:
		var at := Vector3(0, CANOPY_SILL + rake.y * k, FRONT + rake.x * k)
		RoomDressing._box(root, Vector3(HALF_W * 2.0, 0.1 if k > 0.0 and k < 1.0 else 0.14, 0.12), at, trim)
	var glass := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(HALF_W * 2.0, rake_len)
	glass.mesh = qm
	glass.position = mid
	glass.rotation.x = PI / 2.0 - pitch
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.55, 0.7, 0.85, 0.05)
	gm.metallic = 0.6
	gm.roughness = 0.05
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = gm
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)
	CockpitFit.fit(root, info, HALF_W, FRONT, CANOPY_TOP, ROOF_FROM, PILOT, COPILOT)
	# The seats: Hunker's turned half round to the cabin, his co-pilot's empty.
	info.pilot_seat = seat(root, PILOT, Vector3(0.6, 0, 1.6))
	info.copilot_seat = seat(root, COPILOT, COPILOT + Vector3(0, 0, -1))
	for p in [PILOT, COPILOT]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, p), Vector3(0.6, 0, 0.6), 0.8)
	# The back wall with the lift in it.
	var door_w := 1.5
	var door_h := 2.3
	var side_w := HALF_W - door_w / 2.0
	for s in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(side_w, CANOPY_TOP, 0.2), Vector3(s * (door_w / 2.0 + side_w / 2.0), CANOPY_TOP / 2.0, BACK), wall)
		ShipKit.strip(root, "ShortWall_Metal2_Straight", Vector3(s * (door_w / 2.0 + 0.12), 0, BACK - 0.1), Vector3(s * (HALF_W - 0.1), 0, BACK - 0.1), Vector3.FORWARD, "hall", CANOPY_TOP, 2.0, 1.6)
	RoomDressing._box(root, Vector3(door_w, CANOPY_TOP - door_h, 0.2), Vector3(0, (CANOPY_TOP + door_h) / 2.0, BACK), wall)
	ShipKit.casing(root, null, "Cab", Vector3(0, 0, BACK - 0.03), 0.0, Color("66727f"), Color.WHITE, RoomDressing.ORANGE)
	var leaves := ShipKit.leaves(root, "Cab", Vector3(0, 0, BACK), door_w, Color("66717f"), RoomDressing.ORANGE, 1)
	var panel_at := Vector3(-(door_w / 2.0 + 0.45), 1.3, BACK - 0.13)
	var pips := _call_panel(root, panel_at, false)
	var car_at := Vector3(0, 0, BACK + 0.1 + 0.95)
	RoomDressing.lift_car(root, car_at, door_w + 0.3, door_h + 0.2, 1.8)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, BACK + 0.4)), Vector3(HALF_W * 2.0, 0, 0.6))
	info.lift = {"leaves": leaves, "open": 0.0,
		"panels": [{"at": root.position + panel_at + Vector3(0, -0.2, 0), "to": "hub", "pips": pips}],
		"car": root.position + car_at, "step": root.position + Vector3(0, 0, BACK - 1.2), "out_yaw": 0.0}
	# Light: a cool wash from the roof, the dash's glow, a warm lamp over the seats.
	ShipKit.ceiling_panel(root, Vector3(0, CANOPY_TOP - 0.02, 1.3), 0.7, 1.4, Color("cfe0ff"), 1.1)
	ShipKit.probe(root, Vector3(0, CANOPY_TOP / 2.0, (BACK + FRONT) / 2.0), Vector3(HALF_W * 2.0 + 0.2, CANOPY_TOP + 0.4, depth + 0.4), Color("7a8caa"), 0.85, 0.5)
	for e in [[Vector3(0, 1.75, 1.3), Color("bcd0ee"), 1.9, 6.0], [Vector3(0, 1.45, FRONT + 1.2), Color("7fb8ff"), 1.3, 3.2],
			[Vector3(0, 1.8, -0.9), Color("ffd2a0"), 1.2, 3.6]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.omni_attenuation = 1.2
		l.light_specular = 0.06      # (no white blot of it on the roof)
		root.add_child(l)
	RoomDressing._lay_shade(root, info)
	info.spawn = info.lift.step
	info.spawn_yaw = 0.0
	return info


# ================================================================ the hangar

## The hangar bay under the war room: the Mixoo-1's gunship parked nose to the
## open mouth, crates and a fuel cart round her, the deck officer's console by
## the lift (your ships), and Pte. Bell keeping her ready. The mouth looks out on
## whatever is outside the war room's window (space, or the canyon on Anaxes).
const HANGAR_Y := -40.0
## The bay is 36 x 49 m and 17 m high, and what it is made of is HangarBay's.
## The crafts, the rack and the scenes that are filmed round them (CineHangar,
## CineShuttle) keep their places: move the walls, not the pad.
const HG_HALF_W := 18.0         ## side walls (x)
const HG_FRONT := -34.0         ## the open mouth (z)
const HG_BACK := 15.0           ## the lift wall (z)
const HG_H := 17.0              ## the roof (the attack shuttle stands 9.8 m with her wings up)
const LAMP_Y := HG_H - 2.8       ## the big lamps, under the girders
const DECK_LAYER := 16           ## what the hangar's deck is drawn on, and the craft on its pad: the big lamp
const CRAFT_LAYER := 15          ## ... over them shines on each its own way
const HG_LIFT_X := 5.5          ## the lift sits off to the right of the back wall
const LAAT_AT := Vector3(-1.5, 0.0, -4.5)
const LAAT_LIFT := 0.3          ## she sits on her skids this far off the deck
## The model's own measurements (metres; nose -z): lowest point and body.
const LAAT_LOW := -1.74
const LAAT_BODY := Vector2(2.1, 15.0)   ## fuselage half-width, length
const LAAT_Z := Vector2(-5.93, 9.04)
const MOUTH_W := 28.0
const MOUTH_H := 14.0
const MOUTH_CUT := 3.0          ## its top corners are cut off by this much
const BELL_AT := Vector3(2.0, 0, 3.6)    ## Pte. Bell by the gunship's tail
const CONSOLE_AT := Vector3(HG_LIFT_X - 3.2, 0, HG_BACK - 0.7)
const TEAMS_AT := Vector3(-1.5, 0, HG_BACK - 0.95)   ## the detachment terminal, on the same wall as the console
## Where the attack shuttle stands while a boarding party is wanted: 0.7 m
## further forward than in her scenes (CineShuttle.PARK), so that you can walk
## between her engines and the consoles on the back wall.
const SHUTTLE_AT := Vector3(0.0, 0.0, -2.3)
const CART_ASIDE := Vector3(10.5, 0.0, -7.2)    ## the fuel cart then, out of her way (as in her scenes)
const CART_TURN := -PI / 2.0 - 0.12
const CART_BENDS := Vector2(3.0, 4.0)           ## its way there: how long it goes straight at either end (CraftSwap.cart_way)
const CART_WAY_LONG := 9.38                     ## ... and how long that way is
## The terminal the two are swapped at (CraftSwap): you stand aft of it with
## the pad in front of you.
const CRAFT_AT := Vector3(8.3, 0.0, 10.5)
const CRAFT_TURN := 0.28
## What of her you can walk into, in her own space: [middle, size].
const SHUTTLE_SOLID := [
	[Vector3(0.0, 0.0, 1.375), Vector3(11.6, 0.0, 14.75)],     # her hull, from the cockpit's shoulders to her engines
	[Vector3(0.0, 0.0, 3.45), Vector3(14.0, 0.0, 7.1)],        # her wing roots and legs
	[Vector3(0.0, 0.0, -8.2), Vector3(5.0, 0.0, 4.4)],         # her nose
	[Vector3(0.0, 0.0, -11.45), Vector3(1.9, 0.0, 2.1)]]       # the ramp


static func build_hangar(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Hangar"
	root.position = Vector3(0, HANGAR_Y, 0)
	parent.add_child(root)
	var info := {"root": root, "y": HANGAR_Y, "boxes": [], "circles": [], "spinners": [],
		"walls": [[Vector2(1, 0), BrigRoom.MID.x + 10.0], [Vector2(-1, 0), HG_HALF_W - 0.4], [Vector2(0, -1), -HG_FRONT - 1.2]]}    # (the brig is wider than the bay: that side of it is a solid)
	var wall := Models.mat(Color("1b222c"), 0.55, 0.6)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var yellow := SignKit.deck_paint(Color("c9a227"))
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = RoomDressing.FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.14, 0.15, 0.165))
	fm.set_shader_parameter("plate", 2.0)
	var depth := HG_BACK - HG_FRONT
	var mid_z := (HG_BACK + HG_FRONT) / 2.0
	# The deck, and the building round it (HangarBay).
	for k in 4:
		var part := (depth + 2.0) / 4.0
		var slab := RoomDressing._box(root, Vector3(HG_HALF_W * 2.0 + 0.4, 0.1, part), Vector3(0, -0.05, HG_FRONT - 2.0 + part * (k + 0.5)), fm)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (4 mm under the plates: it would throw stripes on them)
	var from := root.get_child_count()
	HangarBay.shell(root, info)
	HangarBay.markings(root)
	HangarBay.batch(root, from)
	# A box round the gunship's own pad, inside the ring.
	var pad := Vector2(9.2, 17.4)
	var pc := LAAT_AT + Vector3(0, 0, (LAAT_Z.x + LAAT_Z.y) / 2.0)
	# (Named, with her blocks below: the attack shuttle's scenes have another
	# craft standing here and take the gunship's pad away, CineShuttle.)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.16, 0.012, pad.y), Vector3(pc.x + sx * pad.x / 2.0, 0.006, pc.z), yellow).name = "PadLine%d" % int(sx + 2.0)
	for sz in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(pad.x, 0.012, 0.16), Vector3(pc.x, 0.006, pc.z + sz * pad.y / 2.0), yellow).name = "PadLine%d" % int(sz + 5.0)
	# The gunship.
	var laat := Models.load_model(["res://assets/models/laat.glb"])
	if laat:
		root.add_child(laat)
		laat.name = "ParkedGunship"     # (the hangar scenes swap her for one with men in her: CineHangar)
		laat.position = LAAT_AT + Vector3(0, -LAAT_LOW + LAAT_LIFT, 0)
		RoomDressing._set_layer(laat, CRAFT_LAYER)
		_craft_shade(laat, [[Vector3(0, 0, 1.6), Vector2(3.4, 13.0), 0.55, 1.1], [Vector3(0, 0, -0.4), Vector2(2.3, 8.6), 0.55, 0.4],
			# (the wings, 3 m up)
			[Vector3(-4.6, 0, 3.4), Vector2(6.6, 2.4), 0.34, 1.5], [Vector3(4.6, 0, 3.4), Vector2(6.6, 2.4), 0.34, 1.5]])
	else:
		RoomDressing._box(root, Vector3(LAAT_BODY.x * 2.0, 3.0, LAAT_BODY.y), pc + Vector3(0, 1.8, 0), Models.mat(Color("8e938d"), 0.3, 0.6))
	# What she stands on: two low cradles across the deck, their rubber pads
	# up against the flat of her belly (it's 32 cm off the deck there).
	var blocks := 0
	var yellow_steel := Models.mat(Color("a8842a"), 0.2, 0.6)
	var steel := Models.mat(Color("6d7783"), 0.35, 0.5)
	var rubber := Models.mat(Color("1a1c1f"), 0.0, 0.95)
	for z: float in [-2.75, 1.9]:
		var bits := [[Vector3(2.7, 0.11, 0.3), Vector3(0, 0.125, z), yellow_steel]]
		for side: float in [-1.0, 1.0]:
			bits.append([Vector3(0.62, 0.07, 0.95), Vector3(side * 0.98, 0.035, z), steel])
			bits.append([Vector3(0.36, 0.13, 0.52), Vector3(side * 0.86, 0.225, z), steel])
			bits.append([Vector3(0.46, 0.05, 0.72), Vector3(side * 0.86, LAAT_LIFT + 0.005, z), rubber])
			bits.append([Vector3(0.05, 0.17, 0.36), Vector3(side * 1.36, 0.125, z), steel])
		for b: Array in bits:
			RoomDressing._box(root, b[0], LAAT_AT + (b[1] as Vector3), b[2]).name = "PadBlock%d" % blocks
			blocks += 1
	var feet := []
	for z: float in [-2.75, 1.9]:
		feet.append_array(ShipShade.under(Transform3D(Basis.IDENTITY, LAAT_AT + Vector3(0, 0, z)), Vector2(2.6, 0.9)))
	ShipShade.lay(root, feet).name = "PadBlockShade"
	# (close in, so the crew can get at her: her hull, and the ball turrets
	# either side of the doors)
	var craft_box: int = info.boxes.size()
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, pc), Vector3(3.7, 0, LAAT_BODY.y))
	for sx in [-1.0, 1.0]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, LAAT_AT + Vector3(sx * 3.2, 0, -1.3)), Vector3(2.2, 0, 1.8))
	# Under her: a fuel line snaking off to a cart. (The cart is one thing,
	# with a name: the hangar scenes roll it clear of her door: CineHangar.)
	var cart_at := LAAT_AT + Vector3(4.6, 0, 1.0)
	var cart := Node3D.new()
	cart.name = "FuelCart"
	cart.position = cart_at
	root.add_child(cart)
	FuelCart.build(cart)
	for w in [Vector3(-0.5, 0.15, -0.6), Vector3(0.5, 0.15, -0.6), Vector3(-0.5, 0.15, 0.6), Vector3(0.5, 0.15, 0.6)]:
		FuelCart.wheel(cart, w)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, cart_at + Vector3(0, 0.48, 0)), Vector3(1.1, 0, 1.9))
	# (What makes way when the attack shuttle stands here, and what there is
	# to walk into then: craft_in.)
	info.gunship_boxes = info.boxes.slice(craft_box)
	var hers := {"boxes": []}
	for e in SHUTTLE_SOLID:
		RoomDressing._solid(hers, Transform3D(Basis.IDENTITY, SHUTTLE_AT + (e[0] as Vector3)), e[1])
	RoomDressing._solid(hers, Transform3D(Basis(Vector3.UP, CART_TURN), CART_ASIDE), Vector3(1.1, 0, 1.9))
	info.shuttle_boxes = hers.boxes
	# The hose: out of the pump, down onto the deck, and up into her side aft of
	# the door. (Its mesh runs along y from the cart to her: CraftSwap winds it
	# in by pulling that short.)
	var hose_from := cart_at + Vector3(-0.5, 0.05, 0.62)
	var hose_to := LAAT_AT + Vector3(1.86, 0.05, 2.6)
	info.hose_from = hose_from
	# (placed in the deck's own space: the hangar scenes build this room outside the tree)
	var lies := Transform3D(Basis.looking_at(hose_to - hose_from, Vector3.UP), (hose_from + hose_to) / 2.0) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	var way := []
	for q in [Vector3(-0.02, 0.36, 0.0), Vector3(-0.2, 0.34, 0.0), Vector3(-0.42, 0.06, 0.03), Vector3(-0.8, 0.0, 0.34), Vector3(-1.2, 0.0, 0.56), Vector3(-1.52, 0.0, 0.46)]:
		way.append(lies.affine_inverse() * (hose_from + (q as Vector3)))
	for q in [Vector3(0.62, 0.0, -0.2), Vector3(0.42, 0.1, -0.04), Vector3(0.27, 0.5, 0.0), Vector3(0.1, 0.62, 0.0), Vector3(-0.08, 0.62, 0.0)]:
		way.append(lies.affine_inverse() * (hose_to + (q as Vector3)))
	var hose := MeshInstance3D.new()
	# (what it's screwed onto in her side faces out at the cart: +y goes into her)
	hose.mesh = FuelCart.hose(way, lies.affine_inverse() * Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), hose_to + Vector3(-0.04, 0.62, 0)),
			lies.affine_inverse())
	hose.name = "FuelHose"
	root.add_child(hose)
	hose.transform = lies
	# Cargo along the walls (the ship's own modelled crates and cases).
	for e in [["crate", "Crate", Vector3(-16.3, 0, -4.6), 0.2, 1.1], ["crate", "Crate", Vector3(-16.3, 1.1, -4.6), 0.5, 0.9], ["crate", "Crate", Vector3(-16.2, 0, -6.1), -0.1, 1.1],
			["crate", "Crate", Vector3(-16.3, 0, -17.4), 0.4, 1.1], ["case", "Case", Vector3(-16.3, 0, -12.4), PI / 2.0 + 0.1, 1.0], ["ammo", "Ammo", Vector3(-16.3, 0.8, -12.4), 0.1, 1.0],
			["crate", "Crate", Vector3(16.3, 0, -8.6), 0.3, 1.1], ["case", "Case", Vector3(16.4, 0, -1.4), PI / 2.0, 1.05], ["crate", "Crate", Vector3(16.2, 0, 1.0), -0.2, 1.1]]:
		var pz := ShipKit.prop(root, e[0], e[1], e[2], e[3], Color(1.15, 1.15, 1.15), e[4])
		if (e[2] as Vector3).y == 0.0:
			if pz == null:
				RoomDressing._box(root, Vector3(1.1, 1.1, 1.1), e[2] + Vector3(0, 0.55, 0), Models.mat(Color("5b6470"), 0.3, 0.6))
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, e[2]), Vector3(1.3, 0, 1.3))
			var ps := EnvProps.size_of(pz) if pz != null else Vector3(1.1, 1.1, 1.1)
			RoomDressing._stands(info, Transform3D(Basis(Vector3.UP, e[3]), e[2]), Vector2(ps.x, ps.z) * float(e[4]), 1.35)
	# The deck officer's console by the lift: your ships.
	var con := EnvProps.kit("Prop_Computer", Color(0.85, 0.88, 0.95))
	if con:
		EnvProps.fit_height(con, 1.4)
		root.add_child(con)
		con.position = CONSOLE_AT
		con.rotation.y = PI
	else:
		RoomDressing._box(root, Vector3(1.2, 1.1, 0.6), CONSOLE_AT + Vector3(0, 0.55, 0), dark)
	var scr := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(1.6, 0.9)
	scr.mesh = sq
	scr.position = CONSOLE_AT + Vector3(0, 2.1, 0.45)      # (its back on the wall's plates)
	scr.rotation.y = PI
	scr.material_override = RoomScreens.screen_material(1, RoomDressing.BLUE, 21.0, 1.6)
	root.add_child(scr)
	RoomDressing._box(root, Vector3(1.7, 1.0, 0.05), scr.position + Vector3(0, 0, 0.04), dark)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, CONSOLE_AT), Vector3(1.4, 0, 0.9))
	RoomDressing._stands(info, Transform3D(Basis.IDENTITY, CONSOLE_AT), Vector2(0.5, 0.5), 0.9)
	info.console = root.position + CONSOLE_AT + Vector3(0, 1.0, 0)
	_teams_terminal(root, info)
	_craft_terminal(root, info)
	# (the Military Police hang theirs up here too: CrewGuard)
	info.pegs = []
	for g: Node3D in arms_rack(root):
		var rack := Transform3D(Basis.IDENTITY, root.position) * (g.get_parent() as Node3D).transform
		info.pegs.append(RoomDressing.peg_at(g, rack, Vector3(Models.bounds(g, Transform3D.IDENTITY).get_center().x, 0, -0.01), "hangar", "hangar"))
	# The back wall with the lift in it, off to the right.
	var door_w := 1.5
	var door_h := 2.3
	var lx := HG_LIFT_X
	# Split round the reactor room's door, the brig's and the memorial hall's as well.
	var rx0 := ReactorRoom.DOOR_X - ReactorRoom.DOOR_W / 2.0
	var rx1 := ReactorRoom.DOOR_X + ReactorRoom.DOOR_W / 2.0
	# (Those doors' casings cover the ends of the wall round them: they stop 1 cm
	# short, or the two would flicker in one plane.)
	var bx0 := BrigRoom.DOOR_X - BrigRoom.DOOR_W / 2.0
	var bx1 := BrigRoom.DOOR_X + BrigRoom.DOOR_W / 2.0
	var mx0 := MemorialRoom.DOOR_X - MemorialRoom.DOOR_W / 2.0
	var mx1 := MemorialRoom.DOOR_X + MemorialRoom.DOOR_W / 2.0
	for e in [[-HG_HALF_W, mx0 - 0.01, 0.0], [mx0 - 0.01, mx1 + 0.01, MemorialRoom.DOOR_H + 0.01], [mx1 + 0.01, rx0 - 0.01, 0.0], [rx0 - 0.01, rx1 + 0.01, ReactorRoom.DOOR_H + 0.01], [rx1 + 0.01, lx - door_w / 2.0, 0.0], [lx - door_w / 2.0, lx + door_w / 2.0, door_h],
			[lx + door_w / 2.0, bx0 - 0.01, 0.0], [bx0 - 0.01, bx1 + 0.01, BrigRoom.DOOR_H + 0.01], [bx1 + 0.01, HG_HALF_W, 0.0]]:
		RoomDressing._box(root, Vector3(float(e[1]) - float(e[0]), HG_H - float(e[2]), 0.3), Vector3((float(e[0]) + float(e[1])) / 2.0, (HG_H + float(e[2])) / 2.0, HG_BACK), wall)
	for e in [[-HG_HALF_W - 1.0, mx0], [mx1, rx0], [rx1, bx0], [bx1, HG_HALF_W + 0.6]]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3((float(e[0]) + float(e[1])) / 2.0, 0, HG_BACK - 0.05)), Vector3(float(e[1]) - float(e[0]), 0, 0.5))
	for sx in [-1.0, 1.0]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(sx * (HG_HALF_W + 0.1), 0, mid_z)), Vector3(1.5, 0, depth + 0.4))
	ShipKit.casing(root, null, "Cab", Vector3(lx, 0, HG_BACK - 0.15), 0.0, Color("7d8997"), Color.WHITE, RoomDressing.ORANGE)
	ShipKit.board(root, "Board12", "LIFT", Vector3(lx, door_h + 0.44, HG_BACK - 0.225), 0.0, Color("ffc85a"), 1.55)
	var leaves := ShipKit.leaves(root, "Cab", Vector3(lx, 0, HG_BACK - 0.06), door_w, Color("6f7986"), RoomDressing.ORANGE, 1)
	var panel_at := Vector3(lx - (door_w / 2.0 + 0.5), 1.3, HG_BACK - 0.19)
	var pips := _call_panel(root, panel_at, true)
	var car_at := Vector3(lx, 0, HG_BACK + 0.15 + 0.95)
	RoomDressing.lift_car(root, car_at, door_w + 0.3, door_h + 0.2, 1.8)
	info.lift = {"leaves": leaves, "open": 0.0,
		"panels": [{"at": root.position + panel_at + Vector3(0, -0.2, 0), "to": "hub", "pips": pips}],
		"car": root.position + car_at, "step": root.position + Vector3(lx, 0, HG_BACK - 1.2), "out_yaw": 0.0}
	# Light: six big cool lamps under the roof, a warm one over the pad, the
	# blue of the shield, and small ones for the back wall and the sides. (A mesh
	# is lit by eight at the most. The biggest ones round the pad have a few
	# more within reach: what they lose is the faint end of one's range.)
	for e in [[Vector3(-7.5, LAMP_Y, -25.0), Color("dce8ff"), 13.0, 25.0], [Vector3(7.5, LAMP_Y, -25.0), Color("dce8ff"), 13.0, 25.0],
			[Vector3(-7.5, LAMP_Y, -8.5), Color("dce8ff"), 13.0, 25.0], [Vector3(7.5, LAMP_Y, -8.5), Color("dce8ff"), 13.0, 25.0],
			[Vector3(-7.5, LAMP_Y, 7.0), Color("dce8ff"), 13.0, 25.0], [Vector3(7.5, LAMP_Y, 7.0), Color("dce8ff"), 13.0, 25.0],
			[pc + Vector3(0, 7.0, 0), Color("ffd7a8"), 1.6, 11.0], [Vector3(0, 4.5, HG_FRONT + 2.0), Color("7fb8ff"), 2.6, 13.0],
			[Vector3(-6.0, 5.0, HG_BACK - 3.0), Color("dce8ff"), 2.6, 10.0], [Vector3(HG_LIFT_X - 1.5, 5.0, HG_BACK - 3.0), Color("dce8ff"), 2.6, 10.0],
			[Vector3(-13.6, 3.6, -21.0), Color("c8d8f0"), 2.6, 9.5], [Vector3(13.4, 3.6, -21.0), Color("c8d8f0"), 2.6, 9.5],
			[Vector3(-13.6, 3.3, 2.4), Color("ffe0b8"), 2.6, 9.0], [Vector3(13.8, 3.6, 0.5), Color("ffe0b8"), 2.4, 9.0]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.omni_attenuation = 1.0
		# (the low ones hang on nothing: they fill the dark under the gallery, and no wall may show a spot of them)
		l.light_specular = 0.35 if e[0].y > 6.0 else 0.0
		root.add_child(l)
		if l.position == pc + Vector3(0, 7.0, 0):
			info.pad_lamp = l       # (CraftSwap's light, for as long as one lasts)
	_hangar_shell(root, info)
	FlightDeck.build(root, info)
	# (nor of the lamps under the gallery)
	for l: OmniLight3D in (info.flight.root as Node3D).find_children("*", "OmniLight3D", true, false):
		if l.position.y < HangarBay.WALK_Y:
			l.light_specular = 0.0
	for b: Vector3 in FlightDeck.BERTHS:
		for p: Vector3 in [FlightDeck.FORE, FlightDeck.AFT]:
			for sx in [-1.0, 1.0]:
				RoomDressing._stands(info, Transform3D(Basis.IDENTITY, b + Vector3(sx * p.x, 0, p.z)), Vector2(0.62, 0.62))
		# (and the berth itself, four metres up)
		(info.shade as Array).append([Transform3D(Basis.IDENTITY, Vector3(b.x, 0, b.z + 0.4)), Vector2(3.4, 7.0), 0.24, 2.0])
	RoomDressing._lay_shade(root, info)
	ReactorRoom.build(root, HG_BACK, info)
	RangeRoom.build(root, info)
	RangeRoom.own_light(root, info)
	BrigRoom.build(root, info)
	BrigRoom.own_light(root, info)
	MemorialRoom.build(root, info)
	MemorialRoom.own_light(root, info)
	TrophyWall.build(root, info)
	info.bell = {"at": root.position + BELL_AT, "face": root.position + LAAT_AT + Vector3(1.0, 0, 3.0)}
	info.spawn = info.lift.step
	info.spawn_yaw = 0.0
	return info


## Which craft stands on the pad (Game.pad_craft): the gunship, or the attack
## shuttle that takes boarding parties. With the shuttle there the gunship's
## pad and hose are gone, the fuel cart is off to the side, and what you can
## walk into changes with them. At once, for when nobody can see the hangar:
## in front of you it is CraftSwap that does it, and ends on this.
static func craft_in(info: Dictionary, shuttle: bool) -> void:
	if bool(info.get("shuttle_in", false)) == shuttle:
		return
	info["shuttle_in"] = shuttle
	var root: Node3D = info.root
	for n in root.get_children():
		var called := String(n.name)
		if called == "ParkedGunship" or called == "FuelHose" or called.begins_with("PadLine") or called.begins_with("PadBlock"):
			(n as Node3D).visible = not shuttle
	var cart := root.find_child("FuelCart", false, false) as Node3D
	if cart != null:
		if not cart.has_meta("home"):
			cart.set_meta("home", cart.transform)
		cart.transform = Transform3D(Basis(Vector3.UP, CART_TURN), CART_ASIDE) if shuttle else (cart.get_meta("home") as Transform3D)
	var ship: Node3D = shuttle_of(info) if shuttle else info.get("shuttle")
	if ship != null:
		ship.visible = shuttle
		AttackShuttle.hatch(ship, 1.0)
	for n: Node3D in [root.find_child("ParkedGunship", false, false), info.get("shuttle")]:
		shade_of(n, 1.0)
	craft_boxes(info, shuttle)
	craft_shown(info, shuttle)


## The attack shuttle of this hangar, parked as she is when her scenes begin:
## wings folded up, the ramp down. Made the first time she is wanted.
static func shuttle_of(info: Dictionary) -> Node3D:
	var ship: Node3D = info.get("shuttle")
	if ship == null:
		ship = AttackShuttle.create()
		ship.name = "ParkedShuttle"
		ship.position = SHUTTLE_AT
		ship.visible = false
		(info.root as Node3D).add_child(ship)
		AttackShuttle.wings(ship, 1.0)
		AttackShuttle.hatch(ship, 1.0)
		AttackShuttle.legs(ship, 1.0)
		RoomDressing._set_layer(ship, CRAFT_LAYER)
		shuttle_shade(ship)
		info["shuttle"] = ship
	return ship


## What the attack shuttle has under her as she stands: her belly and the two
## engines are 0.4 m off the deck, only her feet are on it.
static func shuttle_shade(craft: Node3D) -> void:
	var under := [[Vector3(0, 0, 1.5), Vector2(11.2, 14.4), 0.42, 1.8], [Vector3(0, 0, -8.6), Vector2(3.4, 4.0), 0.4, 1.4]]
	for sx: float in [-1.0, 1.0]:
		under.append([Vector3(sx * 4.8, 0, 1.7), Vector2(1.8, 14.0), 0.58, 0.85])
		for z in [-1.4, 5.9]:
			under.append([Vector3(sx * 2.55, 0, z), Vector2(0.8, 1.3), 0.6, 0.18])
	_craft_shade(craft, under)


## The soft dark on the deck under a craft: hers, so it is there when she is.
## [[where, how big, how dark, how far it spreads], ...] from her own middle.
static func _craft_shade(craft: Node3D, spots: Array) -> void:
	var s := ShipShade.lay(craft, spots.map(func(e: Array) -> Array: return [Transform3D(Basis.IDENTITY, e[0]), e[1], e[2], e[3]]))
	s.position.y = -craft.position.y


## How much of that there is (0 to 1), as she comes and goes.
static func shade_of(craft: Node3D, k: float) -> void:
	var s: Node3D = craft.get_node_or_null("SoftShade") if craft != null else null
	if s != null:
		s.visible = k > 0.001
		s.scale = Vector3(maxf(k, 0.001), 1, maxf(k, 0.001))


## What of the craft on the pad you can walk into: the one list, changed in
## place, because the walker and the crew's paths hold it.
static func craft_boxes(info: Dictionary, shuttle: bool) -> void:
	var boxes: Array = info.boxes
	for b in info.gunship_boxes + info.shuttle_boxes:
		boxes.erase(b)
	boxes.append_array(info.shuttle_boxes if shuttle else info.gunship_boxes)


## The ring round the pad as something you can't walk through, for as long as
## a craft is being drawn in it.
static func ring_box() -> Array:
	var r := HangarBay.RING.grow(-HubWalk.BODY)
	return HubWalk.box_from(Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, 0, r.get_center().y)), Vector3(r.size.x, 0, r.size.y))


## Is this place on the hangar's deck inside the ring?
static func in_ring(at: Vector3) -> bool:
	return HangarBay.RING.grow(0.1).has_point(Vector2(at.x, at.z))


## Is a place on the hangar's deck under the attack shuttle, or within
## `margin` of her? (The crew keep out from under her: CrewWalk.)
static func in_her_way(info: Dictionary, at: Vector3, margin := 0.6, shuttle := true) -> bool:
	var p := Vector2(at.x, at.z)
	for b in info.get("shuttle_boxes" if shuttle else "gunship_boxes", []):
		var l: Vector2 = ((b[0] as Transform2D).affine_inverse() * p).abs() - (b[1] as Vector2)
		if l.x < margin and l.y < margin:
			return true
	return false


## The hangar's arms rack: a lit cabinet with the boarding parties' carbines
## upright on it, let into the side of the ready locker (HangarBay.locker).
## RACK_AT is the foot of the board's middle; a man who takes one down stands
## RACK_OUT from the board, facing it, one man to a slot (RACK_SLOTS: metres
## along the wall, to his left as he faces it). Returns the rifles on it (the
## attack shuttle's scenes put the men's own there instead).
const RACK_AT := Vector3(-10.72, 0, -12.4)
const RACK_FACES := -PI / 2.0     ## the way a man at it faces: the port wall
const RACK_OUT := 0.66
const RACK_SLOTS := [1.2, 0.4, -0.4, -1.2]
const RACK_GRIP := Vector3(-0.063, 1.386, -0.057)    ## a rifle's grip from its slot (CineMoves: "rack_grab" takes it from there)


## What a man stood at slot `i` of the rack would call his own space: he
## faces the wall (z), his left along it (x), on the deck `out` from the board.
static func rack_slot(i: int, out := RACK_OUT) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, RACK_FACES), RACK_AT) * Transform3D(Basis.IDENTITY, Vector3(float(RACK_SLOTS[i]), 0, -out))


static func arms_rack(root: Node3D) -> Array:
	var pivot := Node3D.new()
	pivot.name = "ArmsRack"
	pivot.transform = Transform3D(Basis(Vector3.UP, RACK_FACES), RACK_AT)
	root.add_child(pivot)
	var dark := Models.mat(Color("131922"), 0.6, 0.45)
	var board := Models.mat(Color("4a586c"), 0.35, 0.55)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	# (in its own space the board's face is at z 0 and the wall behind at 0.28)
	RoomDressing._box(pivot, Vector3(3.50, 2.5, 0.26), Vector3(0, 1.4, 0.15), dark)      # (its ends inside the side posts)
	RoomDressing._box(pivot, Vector3(3.36, 2.0, 0.02), Vector3(0, 1.45, 0.01), board)
	RoomDressing._box(pivot, Vector3(3.56, 0.08, 0.36), Vector3(0, 2.66, 0.1), trim)
	RoomDressing._box(pivot, Vector3(3.56, 0.08, 0.34), Vector3(0, 0.14, 0.11), trim)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(pivot, Vector3(0.1, 2.5, 0.34), Vector3(sx * 1.73, 1.4, 0.11), trim)
	LampKit.on(pivot, Vector3(3.30, 0.036, 0.03), Vector3(0, 2.56, -0.03), RoomDressing.ORANGE, 1.3, {"out": Vector3.FORWARD, "each": 1.1})
	LampKit.on(pivot, Vector3(3.30, 0.026, 0.03), Vector3(0, 0.36, -0.03), RoomDressing.ORANGE, 0.9, {"out": Vector3.FORWARD, "each": 1.1})
	var rifles := []
	for i in RACK_SLOTS.size():
		var x := float(RACK_SLOTS[i])
		# Two pegs a rifle: under its fore-end and under its grip.
		for peg in [Vector3(x - 0.063, 1.30, -0.03), Vector3(x - 0.063, 1.62, -0.03)]:
			RoomDressing._box(pivot, Vector3(0.12, 0.025, 0.09), peg, trim)
		LampKit.on(pivot, Vector3(0.46, 0.018, 0.012), Vector3(x - 0.063, 1.02, -0.006), RoomDressing.BLUE, 1.0, {"out": Vector3.FORWARD, "throw": 0.12})
		var g := TrooperRig.blaster_model(1.8)
		if g == null:
			continue
		g.name = "RackRifle%d" % i
		g.basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
		var b := Models.bounds(g, Transform3D.IDENTITY)
		g.position = Vector3(x + RACK_GRIP.x - b.get_center().x, 1.46 - b.get_center().y, -0.01 - b.end.z)
		pivot.add_child(g)
		rifles.append(g)
	return rifles


## The detachment terminal, where you build detachments and give each a squad
## leader: a round projector with a squad standing on it as little holograms,
## the leader in front, and a glass pane on the wall behind them.
static func _teams_terminal(root: Node3D, info: Dictionary) -> void:
	var pad := Node3D.new()
	pad.name = "TeamsTerminal"          # (the hangar scenes look for it: CineHangar)
	pad.position = TEAMS_AT
	root.add_child(pad)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	for e in [[0.62, 0.7, 0.1, 0.05, dark], [0.3, 0.42, 0.66, 0.43, trim], [0.68, 0.5, 0.16, 0.84, dark], [0.7, 0.7, 0.05, 0.945, trim]]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = e[0]
		cm.bottom_radius = e[1]
		cm.height = e[2]
		cm.radial_segments = 40
		m.mesh = cm
		m.position.y = e[3]
		m.material_override = e[4]
		pad.add_child(m)
	var rings := RangeKit.Heap.new([])
	LampKit.hoop(rings, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.970, 0)), 0.635, RoomDressing.BLUE, 1.4, {"each": 0.20, "wide": 0.026})
	LampKit.hoop(rings, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0.115, 0)), 0.655, RoomDressing.BLUE, 1.0, {"out": true, "each": 0.21, "wide": 0.022, "high": 0.030})
	rings.done(pad)
	var glow := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.24, 1.24)
	glow.mesh = pm
	glow.position.y = 0.974
	var gm := ShaderMaterial.new()
	gm.shader = RoomScreens._shader("emitter", RoomScreens.EMITTER_SHADER)     # (the holotable's own glow)
	gm.set_shader_parameter("strength", 0.5)
	glow.material_override = gm
	pad.add_child(glow)
	var men := Node3D.new()
	men.name = "Men"
	men.position.y = 0.98
	pad.add_child(men)
	info.team_pad = men
	RoomScreens.glass(root, 1.9, 0.95, TEAMS_AT + Vector3(0, 1.95, 0.62), 1, 33.0)
	var board := ShipKit.board(root, "Board12", "SQUAD MANAGEMENT", TEAMS_AT + Vector3(0, 2.86, 0.765), 0.0, Color("ffc85a"), 1.3)
	board.scale.x *= 1.4               # (a long name: a wider board, with its letters kept in shape)
	board.get_child(-1).scale.x /= 1.4
	ShipKit.lamp(root, TEAMS_AT + Vector3(0, 1.7, -0.1), RoomDressing.BLUE, 1.1, 3.2, false)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, TEAMS_AT), Vector3(1.45, 0, 1.5))
	RoomDressing._stands(info, Transform3D(Basis.IDENTITY, TEAMS_AT), Vector2(1.3, 1.3))
	info.teams = root.position + TEAMS_AT + Vector3(0, 1.0, 0)


## The craft terminal, where you swap the LAAT and the Nu shuttle: a desk aft of
## the pad with its screen tipped up at you, and over it, small and turning, the
## craft that isn't out there.
static func _craft_terminal(root: Node3D, info: Dictionary) -> void:
	var desk := Node3D.new()
	desk.name = "CraftTerminal"
	desk.transform = Transform3D(Basis(Vector3.UP, CRAFT_TURN), CRAFT_AT)
	root.add_child(desk)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var pale := Models.mat(Color("56636f"), 0.35, 0.55)
	# (its own space: you stand at +z)
	RoomDressing._box(desk, Vector3(1.7, 0.1, 0.8), Vector3(0, 0.05, -0.05), dark)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(desk, Vector3(0.16, 0.8, 0.5), Vector3(sx * 0.66, 0.48, -0.06), trim)
		LampKit.on(desk, Vector3(0.06, 0.46, 0.03), Vector3(sx * 0.66, 0.5, 0.195), RoomDressing.BLUE, 1.3, {"out": Vector3.BACK, "throw": 0.0})
	RoomDressing._box(desk, Vector3(1.18, 0.62, 0.34), Vector3(0, 0.5, -0.08), pale)
	LampKit.on(desk, Vector3(1.0, 0.026, 0.02), Vector3(0, 0.70, 0.092), RoomDressing.ORANGE, 1.2, {"out": Vector3.BACK})
	# The slab on top: a screen in the half towards you, the projector behind.
	var top := Node3D.new()
	top.position = Vector3(0, 0.94, 0.12)
	top.rotation.x = 0.42
	desk.add_child(top)
	RoomDressing._box(top, Vector3(1.62, 0.07, 0.56), Vector3.ZERO, dark)
	RoomDressing._box(top, Vector3(1.66, 0.045, 0.05), Vector3(0, 0.03, 0.27), trim)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.06, 0.42)
	scr.mesh = q
	scr.rotation.x = -PI / 2.0
	scr.position = Vector3(-0.18, 0.038, 0.0)
	scr.material_override = RoomScreens.screen_material(1, RoomDressing.BLUE, 63.0, 2.5)
	top.add_child(scr)
	var caps := []
	for i in 3:
		caps.append([Vector2(0, 0.135 - 0.105 * i), Vector2(0.13, 0.082), [RoomDressing.ORANGE, RoomDressing.BLUE, RoomDressing.BLUE][i], [9, 11, 12][i]])
	for i in 4:
		caps.append([Vector2(-0.0525 + i * 0.035, -0.150), Vector2(0.027, 0.024), Color("ff4a3c") if i == 3 else BrigKit.CAP, -1, i == 3])
	LampKit.put(top, Transform3D(LampKit.FLAT, Vector3(0.56, 0.033, 0.0)), LampKit.keys(Vector2(0.20, 0.42), caps))
	RoomDressing._box(desk, Vector3(1.62, 0.12, 0.42), Vector3(0, 0.98, -0.3), dark)
	# One small ship for each craft: the one shown is the one you'd get.
	var shows := {}
	for e in [["shuttle", AttackShuttle.MODEL], ["gunship", "res://assets/models/laat.glb"]]:
		var stand := Node3D.new()
		stand.name = "Shows" + String(e[0]).capitalize()
		stand.position = Vector3(0, 1.04, -0.3)
		desk.add_child(stand)
		var spin := RoomScreens.holo_ship(stand, e[1], Vector3.ZERO, 0.62, 0.98)
		info.spinners.append({"node": spin, "speed": 0.35})
		shows[e[0]] = stand
	info["craft_shows"] = shows
	craft_shown(info, false)
	RoomDressing._solid(info, desk.transform, Vector3(1.75, 0, 0.95))
	RoomDressing._stands(info, desk.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)), Vector2(1.7, 0.8))
	info.craft_desk = root.position + CRAFT_AT + Vector3(0, 1.0, 0)


## The little ship on the terminal: the craft that is not on the pad.
static func craft_shown(info: Dictionary, shuttle_on_pad: bool) -> void:
	var shows: Dictionary = info.get("craft_shows", {})
	if shows.is_empty():
		return
	(shows.shuttle as Node3D).visible = not shuttle_on_pad
	(shows.gunship as Node3D).visible = shuttle_on_pad


## The kit over the hangar's deck and back wall, what stands about on the one
## and hangs on the other (HangarBay), and a spot over the gunship so she throws
## a shadow on her pad.
static func _hangar_shell(root: Node3D, info: Dictionary) -> void:
	var from := root.get_child_count()
	HangarBay.locker(root, info)
	HangarBay.booth(root)
	HangarBay.back_wall(root, info)
	HangarBay.stores(root, info)
	if not ShipKit.ready():
		HangarBay.batch(root, from)
		return
	var mid_z := (HG_BACK + HG_FRONT) / 2.0
	var tiles := root.get_child_count()
	ShipKit.deck(root, "Platform_Metal2", Vector2(-HG_HALF_W, HG_FRONT - 2.0), Vector2(HG_HALF_W, HG_BACK - 0.1), 0.004, "hangar_deck", 4.0)
	for i in range(tiles, root.get_child_count()):
		RoomDressing._set_layer(root.get_child(i), DECK_LAYER)
	for n in root.find_children("PadLine*", "MeshInstance3D", false, false):
		(n as MeshInstance3D).layers = 1 << (DECK_LAYER - 1)
	var z := HG_BACK - 0.15
	for e in [[-HG_HALF_W, MemorialRoom.DOOR_X - MemorialRoom.FRONT_W + 0.2], [MemorialRoom.DOOR_X + MemorialRoom.FRONT_W - 0.2, ReactorRoom.DOOR_X - ReactorRoom.DOOR_W / 2.0 - 0.2], [ReactorRoom.DOOR_X + ReactorRoom.DOOR_W / 2.0 + 0.2, HG_LIFT_X - 0.9],
			[HG_LIFT_X + 0.9, BrigRoom.DOOR_X - BrigRoom.FRONT_W + 0.4], [BrigRoom.DOOR_X + BrigRoom.FRONT_W - 0.4, HG_HALF_W]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(e[0], 0, z), Vector3(e[1], 0, z), Vector3.FORWARD, "hangar", 3.9, 4.0)
	ShipKit.tops(root, "TopCables_Straight", Vector3(-HG_HALF_W, 0, z), Vector3(HG_HALF_W, 0, z), Vector3.FORWARD, "hangar", 3.9, 7.4, 4.4)
	# (over the two doors: plates, from the casing up to where the tops begin)
	for e in [[ReactorRoom.DOOR_X, ReactorRoom.DOOR_W / 2.0 + 0.2, ReactorRoom.DOOR_H + 0.17], [HG_LIFT_X, 0.9, 2.3 + 0.17]]:
		ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(e[0] - e[1], e[2], z - 0.05), Vector3(e[0] + e[1], e[2], z - 0.05), Vector3.FORWARD, "hangar", 3.9 - float(e[2]), 1.0, 2.2)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(-HG_HALF_W, 7.4, z), Vector3(HG_HALF_W, 7.4, z), Vector3.FORWARD, "hangar", 5.0, 6.0)
	ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(-HG_HALF_W, 12.4, z), Vector3(HG_HALF_W, 12.4, z), Vector3.FORWARD, "hangar", 4.6, 6.0)
	# (each goes into the wall between two ribs, clear of the light on them)
	for e in [["RunB", Vector3(-HG_HALF_W + 0.55, 2.4, 11.4), 0.0, 1.0], ["RunA", Vector3(HG_HALF_W - 0.55, 2.5, -6.44), 0.0, 0.94]]:
		ShipKit.pipe_run(root, e[0], e[1], e[2], Color(1.5, 1.5, 1.5), e[3], Vector3(signf(e[1].x) * 0.55, 0, 0))
	HangarBay.batch(root, from)
	var over := LAAT_AT + Vector3(0.6, HG_H - 3.2, 1.5)
	# (two of it: on the deck the craft's own shadow would have an edge like a
	# knife, so there she only has her soft shade. Nor does the deck shade itself)
	for on_deck in [false, true]:
		var big := ShipKit.spot(root, over, LAAT_AT + Vector3(0, 0, 1.5), Color("ffe6c4"), 8.6, 40.0, 20.0, true)
		big.distance_fade_shadow = 30.0
		big.light_cull_mask = 1 << (DECK_LAYER - 1) if on_deck else big.light_cull_mask & ~(1 << (DECK_LAYER - 1))
		if on_deck:
			big.shadow_caster_mask &= ~(1 << (CRAFT_LAYER - 1) | 1 << (DECK_LAYER - 1))
	ShipKit.probe(root, Vector3(0, HG_H / 2.0, mid_z), Vector3(HG_HALF_W * 2.0 + 0.3, HG_H + 0.2, HG_BACK - HG_FRONT + 0.4), Color("8a9cb4"), 0.62)


## A pilot's seat on a post, facing `face` (its back away from it). The seat
## cushion's top is at 0.42 m, like Marker's crate, so the sitting clips fit.
static func seat(parent: Node3D, at: Vector3, face: Vector3) -> Node3D:
	var s := Node3D.new()
	s.position = at
	parent.add_child(s)
	s.look_at(parent.global_transform * face if parent.is_inside_tree() else parent.position + face, Vector3.UP, true)
	# A real pilot's chair, its foot let into the deck so the cushion stays at
	# 0.42 m.
	var chair := ShipKit.prop(s, "seat", "Seat", Vector3(0, -0.128, 0.0), 0.0, Color(0.36, 0.37, 0.41))
	if chair:
		return s
	var frame := Models.mat(Color("2a323d"), 0.7, 0.4)
	var pad := Models.mat(Color("3c4656"), 0.0, 0.85)
	var post := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.16
	cm.height = 0.3
	post.mesh = cm
	post.position.y = 0.15
	post.material_override = frame
	s.add_child(post)
	RoomDressing._box(s, Vector3(0.56, 0.1, 0.54), Vector3(0, 0.37, 0.0), pad)
	RoomDressing._box(s, Vector3(0.58, 0.06, 0.56), Vector3(0, 0.3, 0.0), frame)
	var back := RoomDressing._box(s, Vector3(0.56, 0.78, 0.1), Vector3(0, 0.8, -0.3), pad)
	back.rotation.x = -0.12
	RoomDressing._box(s, Vector3(0.3, 0.2, 0.1), Vector3(0, 1.3, -0.35), pad).rotation.x = -0.12
	for x in [-0.3, 0.3]:
		RoomDressing._box(s, Vector3(0.06, 0.06, 0.4), Vector3(x, 0.62, 0.02), frame)
		RoomDressing._box(s, Vector3(0.04, 0.2, 0.04), Vector3(x, 0.52, -0.1), frame)
	return s


## The lift's call panel: an arrow of lit pips on its screen, up or down.
static func _call_panel(root: Node3D, at: Vector3, up: bool) -> Array:
	return RoomDressing.lift_arrow(ShipKit.control(root, at, 0.0, Color("6d7a8a"), RoomDressing.ORANGE, -1), up)


## A wheel on the outside of a cart, that can turn (its axle along x).
## Slide a deck's lift doors: 0 shut, 1 open.
static func set_doors(lift: Dictionary, k: float) -> void:
	lift.open = k
	var e := k * k * (3.0 - 2.0 * k)
	for l in lift.leaves:
		(l[0] as Node3D).position.x = lerpf(float(l[1]), float(l[2]), e)
