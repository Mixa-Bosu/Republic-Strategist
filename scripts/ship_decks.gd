class_name ShipDecks
extends RefCounted
## The decks off the war room's lift (v0.54). Casper: "in the elevator looking
## door here, lets make it a working elevator with a button you can press to
## go up ... up is just a cockpit that looks like it would be the Mixoo
## cockpit, and thats where we can put Hunker".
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
	var info := {"root": root, "y": COCKPIT_Y, "boxes": [], "circles": [], "blinkers": [], "spinners": [],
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
	# v0.57: the kit over the plain slabs, and a floor of plates.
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
		var st := RoomDressing._box(root, Vector3(0.12 if absf(x) < HALF_W else 0.16, 0.1, rake_len + 0.1), Vector3(x, mid.y, mid.z), trim)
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
	# The dash: a long console under the glass, its top tipped toward the seats,
	# a screen in front of each seat and a radar between them.
	var dash_d := 0.95
	RoomDressing._box(root, Vector3(HALF_W * 2.0 - 0.1, 0.9, dash_d), Vector3(0, 0.45, FRONT + dash_d / 2.0), dark)
	var top := RoomDressing._box(root, Vector3(HALF_W * 2.0 - 0.2, 0.06, 0.62), Vector3(0, 0.97, FRONT + dash_d - 0.22), trim)
	top.rotation.x = 0.42
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, FRONT + dash_d / 2.0)), Vector3(HALF_W * 2.0, 0, dash_d + 0.1))
	for e in [[PILOT.x, 3, Color("ffb347")], [0.0, 1, Color("6fe39a")], [COPILOT.x, 0, RoomDressing.BLUE]]:
		var scr := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.62, 0.36) if e[0] != 0.0 else Vector2(0.42, 0.34)
		scr.mesh = sq
		scr.position = Vector3(float(e[0]), 1.06, FRONT + dash_d - 0.2)
		scr.rotation.x = -0.6
		scr.material_override = RoomScreens.screen_material(int(e[1]), e[2], float(e[0]) * 3.1 + 7.0, sq.size.x / sq.size.y)
		root.add_child(scr)
		RoomDressing._box(root, Vector3(sq.size.x + 0.06, sq.size.y + 0.06, 0.03), scr.position + Vector3(0, -0.01, -0.02), dark).rotation.x = -0.6
	# Switch rows along the dash, blinking.
	for k in 18:
		var x := -HALF_W + 0.35 + k * ((HALF_W * 2.0 - 0.7) / 17.0)
		if absf(x - PILOT.x) < 0.38 or absf(x - COPILOT.x) < 0.38 or absf(x) < 0.26:
			continue
		var col: Color = [Color("ff4a3a"), Color("ffcf6a"), Color("6fe39a"), RoomDressing.BLUE][k % 4]
		var pip := RoomDressing._box(root, Vector3(0.05, 0.02, 0.04), Vector3(x, 1.03, FRONT + dash_d - 0.24), RoomDressing._emit(col, 1.3))
		info.blinkers.append({"node": pip, "speed": 0.7 + (k * 37 % 10) * 0.25, "phase": k * 1.7})
	# Yokes in front of the seats, the throttles between them.
	for x in [PILOT.x, COPILOT.x]:
		RoomDressing._box(root, Vector3(0.06, 0.06, 0.4), Vector3(x, 0.78, FRONT + dash_d + 0.15), trim)
		RoomDressing._box(root, Vector3(0.42, 0.06, 0.05), Vector3(x, 0.8, FRONT + dash_d + 0.36), dark)
		for s in [-1.0, 1.0]:
			RoomDressing._box(root, Vector3(0.05, 0.16, 0.05), Vector3(x + s * 0.2, 0.86, FRONT + dash_d + 0.36), dark)
	RoomDressing._box(root, Vector3(0.34, 0.72, 0.62), Vector3(0, 0.36, PILOT.z - 0.05), dark)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, PILOT.z - 0.05)), Vector3(0.36, 0, 0.64))
	for k in 3:
		var lever := RoomDressing._box(root, Vector3(0.035, 0.2, 0.035), Vector3(-0.08 + k * 0.08, 0.82, PILOT.z - 0.12 + k * 0.03), trim)
		lever.rotation.x = -0.35 + k * 0.1
		RoomDressing._box(root, Vector3(0.06, 0.05, 0.06), lever.position + Vector3(0, 0.11, -0.03), RoomDressing._emit(Color("ff4a3a") if k == 1 else Color("dde6f2"), 1.0))
	# The seats: Hunker's turned half round to the cabin, his co-pilot's empty.
	info.pilot_seat = seat(root, PILOT, Vector3(0.6, 0, 1.6))
	info.copilot_seat = seat(root, COPILOT, COPILOT + Vector3(0, 0, -1))
	for p in [PILOT, COPILOT]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, p), Vector3(0.6, 0, 0.6))
	# Overhead: a switch panel over the seats, hanging from the roof's edge.
	RoomDressing._box(root, Vector3(1.9, 0.12, 0.7), Vector3(0, CANOPY_TOP - 0.06, ROOF_FROM + 0.4), dark)
	for k in 14:
		var col: Color = [Color("ffcf6a"), RoomDressing.BLUE, Color("6fe39a")][k % 3]
		var pip := RoomDressing._box(root, Vector3(0.05, 0.02, 0.05), Vector3(-0.8 + (k % 7) * 0.27, CANOPY_TOP - 0.13, ROOF_FROM + 0.25 + (k / 7) * 0.3), RoomDressing._emit(col, 1.2))
		info.blinkers.append({"node": pip, "speed": 0.5 + (k * 13 % 7) * 0.3, "phase": k * 2.3})
	# Behind the seats: the nav station on the left, systems on the right.
	for s in [-1.0, 1.0]:
		var cx: float = s * (HALF_W - 0.4)
		RoomDressing._box(root, Vector3(0.6, 0.9, 1.5), Vector3(cx, 0.45, 0.6), dark)
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(cx, 0, 0.6)), Vector3(0.62, 0, 1.5))
		RoomDressing._box(root, Vector3(0.62, 0.05, 1.52), Vector3(cx, 0.92, 0.6), trim)
		ShipKit.strip(root, "ShortWall_MetalPlates_Straight", Vector3(cx - s * 0.3, 0, -0.15), Vector3(cx - s * 0.3, 0, 1.35), Vector3(-s, 0, 0), "hangar", 0.9, 1.0, 1.5)
		for k in 12:
			var key: Color = [Color("e8eef5"), Color("ffcf6a"), RoomDressing.BLUE, Color("ff4a3a")][(k * 5) % 4]
			var pip := RoomDressing._box(root, Vector3(0.04, 0.02, 0.06), Vector3(cx - s * (0.02 + 0.13 * (k % 2)), 0.955, 0.0 + k * 0.11), RoomDressing._emit(key, 1.1))
			info.blinkers.append({"node": pip, "speed": 0.4 + (k * 17 % 7) * 0.3, "phase": k * 1.9})
		var scr := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(1.2, 0.6)
		scr.mesh = sq
		scr.position = Vector3(s * (HALF_W - 0.19), 1.55, 0.6)
		scr.rotation.y = -s * PI / 2.0
		scr.material_override = RoomScreens.screen_material(1 if s < 0.0 else 4, Color("6fe39a") if s < 0.0 else RoomDressing.BLUE, 11.0 + s, 2.0)
		root.add_child(scr)
		RoomDressing._box(root, Vector3(0.04, 0.7, 1.32), Vector3(s * (HALF_W - 0.15), 1.55, 0.6), dark)
		RoomScreens.light_panel(root, 0.5, 0.7, Vector3(s * (HALF_W - 0.18), 1.5, 2.2), -s * PI / 2.0, 3.0 + s)
	# The back wall with the lift in it.
	var door_w := 1.5
	var door_h := 2.3
	var side_w := HALF_W - door_w / 2.0
	for s in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(side_w, CANOPY_TOP, 0.2), Vector3(s * (door_w / 2.0 + side_w / 2.0), CANOPY_TOP / 2.0, BACK), wall)
		RoomDressing._box(root, Vector3(0.12, door_h + 0.1, 0.26), Vector3(s * (door_w / 2.0 + 0.06), (door_h + 0.1) / 2.0, BACK - 0.02), trim)
		ShipKit.strip(root, "ShortWall_Metal2_Straight", Vector3(s * (door_w / 2.0 + 0.12), 0, BACK - 0.1), Vector3(s * (HALF_W - 0.1), 0, BACK - 0.1), Vector3.FORWARD, "hall", CANOPY_TOP, 2.0, 1.6)
	RoomDressing._box(root, Vector3(door_w, CANOPY_TOP - door_h, 0.2), Vector3(0, (CANOPY_TOP + door_h) / 2.0, BACK), wall)
	RoomDressing._box(root, Vector3(door_w + 0.24, 0.1, 0.26), Vector3(0, door_h + 0.05, BACK - 0.02), trim)
	RoomDressing._box(root, Vector3(door_w - 0.3, 0.03, 0.03), Vector3(0, door_h + 0.13, BACK - 0.16), RoomDressing._emit(RoomDressing.ORANGE, 1.0))
	var leaves := []
	for s in [-1.0, 1.0]:
		var node := Node3D.new()
		node.name = "LiftLeaf"
		root.add_child(node)
		RoomDressing._box(node, Vector3(door_w / 2.0, door_h, 0.08), Vector3(s * door_w / 4.0, door_h / 2.0, BACK), Models.mat(Color("2a3340"), 0.55, 0.45))
		RoomDressing._box(node, Vector3(door_w / 2.0 - 0.2, 0.06, 0.1), Vector3(s * door_w / 4.0, door_h * 0.55, BACK), trim)
		RoomDressing._box(node, Vector3(0.01, door_h - 0.1, 0.1), Vector3(s * 0.005, door_h / 2.0, BACK), RoomDressing._emit(RoomDressing.ORANGE, 0.9))
		leaves.append([node, 0.0, s * (door_w / 2.0 - 0.05)])
	var panel_at := Vector3(-(door_w / 2.0 + 0.4), 1.3, BACK - 0.12)
	RoomDressing._box(root, Vector3(0.24, 0.36, 0.06), panel_at, dark)
	for k in 3:
		RoomDressing._box(root, Vector3(0.06 + 0.05 * (2 - k), 0.03, 0.02), panel_at + Vector3(0, 0.02 + (k - 1) * 0.055, -0.04), RoomDressing._emit(Color("3fe07a"), 1.2))
	RoomDressing._box(root, Vector3(0.16, 0.035, 0.02), panel_at + Vector3(0, -0.12, -0.04), RoomDressing._emit(RoomDressing.ORANGE, 1.0))
	var car_at := Vector3(0, 0, BACK + 0.1 + 0.95)
	RoomDressing.lift_car(root, car_at, door_w + 0.3, door_h + 0.2, 1.8)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(0, 0, BACK + 0.4)), Vector3(HALF_W * 2.0, 0, 0.6))
	info.lift = {"leaves": leaves, "open": 0.0,
		"panels": [{"at": root.position + panel_at + Vector3(0, -0.2, 0), "to": "hub"}],
		"car": root.position + car_at, "step": root.position + Vector3(0, 0, BACK - 1.2), "out_yaw": 0.0}
	# Light: a cool wash from the roof, the dash's glow, a warm lamp over the seats.
	ShipKit.ceiling_panel(root, Vector3(0, CANOPY_TOP - 0.02, 1.3), 0.7, 1.4, Color("cfe0ff"), 1.1)
	ShipKit.probe(root, Vector3(0, CANOPY_TOP / 2.0, (BACK + FRONT) / 2.0), Vector3(HALF_W * 2.0 + 0.2, CANOPY_TOP + 0.4, depth + 0.4), Color("7a8caa"), 0.55, 0.5)
	for e in [[Vector3(0, 2.1, 1.3), Color("bcd0ee"), 1.9, 6.0], [Vector3(0, 1.45, FRONT + 1.2), Color("7fb8ff"), 1.3, 3.2],
			[Vector3(0, 2.2, -0.9), Color("ffd2a0"), 1.2, 3.6]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.omni_attenuation = 1.2
		root.add_child(l)
	info.spawn = info.lift.step
	info.spawn_yaw = 0.0
	return info


# ================================================================ the hangar

## The hangar bay under the war room (v0.54, Casper: "Lets do a Hangar bay,
## definitely love that idea"): the Mixoo-1's gunship parked nose to the open
## mouth, crates and a fuel cart round her, the deck officer's console by the
## lift (your ships), and Pte Bell keeping her ready. The mouth looks out on
## whatever is outside the war room's window (space, or the canyon on Anaxes).
const HANGAR_Y := -40.0
const HG_HALF_W := 11.0         ## side walls (x)
const HG_FRONT := -16.0         ## the open mouth (z)
const HG_BACK := 9.0            ## the lift wall (z)
const HG_H := 9.0
const HG_LIFT_X := 5.5          ## the lift sits off to the right of the back wall
const LAAT_AT := Vector3(-1.5, 0.0, -4.5)
const LAAT_LIFT := 0.3          ## she sits on her skids this far off the deck
## The model's own measurements (metres; nose -z): lowest point and body.
const LAAT_LOW := -1.74
const LAAT_BODY := Vector2(2.1, 15.0)   ## fuselage half-width, length
const LAAT_Z := Vector2(-5.93, 9.04)
const MOUTH_W := 18.0
const MOUTH_H := 7.4
const BELL_AT := Vector3(2.0, 0, 3.6)    ## Pte Bell by the gunship's tail
const CONSOLE_AT := Vector3(HG_LIFT_X - 3.2, 0, HG_BACK - 0.7)


static func build_hangar(parent: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Hangar"
	root.position = Vector3(0, HANGAR_Y, 0)
	parent.add_child(root)
	var info := {"root": root, "y": HANGAR_Y, "boxes": [], "circles": [], "blinkers": [], "spinners": [],
		"walls": [[Vector2(1, 0), HG_HALF_W - 0.4], [Vector2(-1, 0), HG_HALF_W - 0.4], [Vector2(0, -1), -HG_FRONT - 1.2]]}
	# The side walls' half-planes would shut the reactor room behind the back
	# wall in as well as the hangar: x -11.5 to 0.5 fits between them.
	info.walls[1][1] = HG_HALF_W + 0.6
	var wall := Models.mat(Color("1b222c"), 0.55, 0.6)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	var yellow := Models.mat(Color("c9a227"), 0.2, 0.7)
	var fm := ShaderMaterial.new()
	fm.shader = Shader.new()
	fm.shader.code = RoomDressing.FLOOR_SHADER
	fm.set_shader_parameter("base", Vector3(0.14, 0.15, 0.165))
	fm.set_shader_parameter("plate", 2.0)
	var depth := HG_BACK - HG_FRONT
	var mid_z := (HG_BACK + HG_FRONT) / 2.0
	# Deck, ceiling and the side walls with ribs.
	RoomDressing._box(root, Vector3(HG_HALF_W * 2.0 + 0.4, 0.1, depth + 2.0), Vector3(0, -0.05, mid_z - 1.0), fm)
	RoomDressing._box(root, Vector3(HG_HALF_W * 2.0 + 0.4, 0.2, depth + 0.4), Vector3(0, HG_H + 0.1, mid_z), Models.mat(Color("0c1015"), 0.5, 0.6))
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.3, HG_H, depth + 0.4), Vector3(sx * (HG_HALF_W + 0.15), HG_H / 2.0, mid_z), wall)
		var z := HG_FRONT + 1.5
		while z < HG_BACK - 0.5:
			RoomDressing._box(root, Vector3(0.5, HG_H, 0.6), Vector3(sx * (HG_HALF_W - 0.1), HG_H / 2.0, z), trim)
			RoomDressing._box(root, Vector3(0.05, 1.6, 0.25), Vector3(sx * (HG_HALF_W - 0.37), 2.2, z), RoomDressing._emit(RoomDressing.BLUE, 0.9))
			z += 4.2
		# A catwalk along the wall, with its rail.
		RoomDressing._box(root, Vector3(1.4, 0.12, depth - 1.0), Vector3(sx * (HG_HALF_W - 0.7), 4.4, mid_z), dark)
		RoomDressing._box(root, Vector3(0.06, 0.06, depth - 1.0), Vector3(sx * (HG_HALF_W - 1.38), 5.4, mid_z), trim)
		RoomDressing._box(root, Vector3(0.04, 0.04, depth - 1.0), Vector3(sx * (HG_HALF_W - 1.38), 4.9, mid_z), trim)
		RoomDressing._box(root, Vector3(0.03, 0.03, depth - 1.2), Vector3(sx * (HG_HALF_W - 1.4), 4.32, mid_z), RoomDressing._emit(RoomDressing.ORANGE, 0.7))
	# Gantries across the roof.
	for k in 4:
		var gz := HG_FRONT + 3.0 + k * 5.5
		RoomDressing._box(root, Vector3(HG_HALF_W * 2.0, 0.5, 0.4), Vector3(0, HG_H - 0.5, gz), trim)
		RoomDressing._box(root, Vector3(2.4, 0.04, 0.9), Vector3(-4.0, HG_H - 0.77, gz), RoomDressing._emit(Color("e8f0ff"), 1.4))
		RoomDressing._box(root, Vector3(2.4, 0.04, 0.9), Vector3(4.0, HG_H - 0.77, gz), RoomDressing._emit(Color("e8f0ff"), 1.4))
	# The mouth: an opening in the front wall and the blue shield across it.
	var side := (HG_HALF_W * 2.0 - MOUTH_W) / 2.0
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(side, HG_H, 0.6), Vector3(sx * (MOUTH_W / 2.0 + side / 2.0), HG_H / 2.0, HG_FRONT), wall)
		RoomDressing._box(root, Vector3(0.3, MOUTH_H, 0.7), Vector3(sx * (MOUTH_W / 2.0 + 0.15), MOUTH_H / 2.0, HG_FRONT), trim)
		RoomDressing._box(root, Vector3(0.06, MOUTH_H - 0.4, 0.08), Vector3(sx * (MOUTH_W / 2.0 - 0.02), MOUTH_H / 2.0, HG_FRONT - 0.1), RoomDressing._emit(RoomDressing.BLUE, 1.6))
	RoomDressing._box(root, Vector3(MOUTH_W + 0.6, HG_H - MOUTH_H, 0.6), Vector3(0, (HG_H + MOUTH_H) / 2.0, HG_FRONT), wall)
	RoomDressing._box(root, Vector3(MOUTH_W + 0.6, 0.3, 0.7), Vector3(0, MOUTH_H + 0.15, HG_FRONT), trim)
	RoomDressing._box(root, Vector3(MOUTH_W - 0.4, 0.06, 0.08), Vector3(0, MOUTH_H - 0.02, HG_FRONT - 0.1), RoomDressing._emit(RoomDressing.BLUE, 1.6))
	var shield := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(MOUTH_W, MOUTH_H)
	shield.mesh = qm
	shield.position = Vector3(0, MOUTH_H / 2.0, HG_FRONT + 0.05)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.35, 0.65, 1.0, 0.08)
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	shield.material_override = sm
	root.add_child(shield)
	# The deck runs out past the shield a little, with its edge lights.
	for k in 9:
		RoomDressing._box(root, Vector3(0.3, 0.04, 0.3), Vector3(-MOUTH_W / 2.0 + 1.0 + k * (MOUTH_W - 2.0) / 8.0, 0.02, HG_FRONT - 1.6), RoomDressing._emit(Color("ffcf6a"), 1.4))
	# Hazard stripes: a box round the gunship's pad, a line at the mouth.
	var pad := Vector2(9.2, 17.4)
	var pc := LAAT_AT + Vector3(0, 0, (LAAT_Z.x + LAAT_Z.y) / 2.0)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.16, 0.012, pad.y), Vector3(pc.x + sx * pad.x / 2.0, 0.006, pc.z), yellow)
	for sz in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(pad.x, 0.012, 0.16), Vector3(pc.x, 0.006, pc.z + sz * pad.y / 2.0), yellow)
	for k in 12:
		RoomDressing._box(root, Vector3(0.7, 0.012, 0.3), Vector3(-MOUTH_W / 2.0 + 0.8 + k * 1.5, 0.007, HG_FRONT + 0.9), yellow).rotation.y = 0.6
	# The gunship.
	var laat := Models.load_model(["res://assets/models/laat.glb"])
	if laat:
		root.add_child(laat)
		laat.position = LAAT_AT + Vector3(0, -LAAT_LOW + LAAT_LIFT, 0)
	else:
		RoomDressing._box(root, Vector3(LAAT_BODY.x * 2.0, 3.0, LAAT_BODY.y), pc + Vector3(0, 1.8, 0), Models.mat(Color("8e938d"), 0.3, 0.6))
	# Her skids, and the pad's lights under her.
	for e in [Vector3(-1.4, 0, -3.5), Vector3(1.4, 0, -3.5), Vector3(-1.4, 0, 5.0), Vector3(1.4, 0, 5.0)]:
		RoomDressing._box(root, Vector3(0.5, LAAT_LIFT + 0.2, 1.6), LAAT_AT + e + Vector3(0, (LAAT_LIFT + 0.2) / 2.0, 0), dark)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, pc), Vector3(LAAT_BODY.x * 2.0 + 0.3, 0, LAAT_BODY.y))
	# Under her: a fuel line snaking off to a cart.
	var cart_at := LAAT_AT + Vector3(4.6, 0, 1.0)
	var cart := RoomDressing._box(root, Vector3(1.0, 0.9, 1.8), cart_at + Vector3(0, 0.55, 0), Models.mat(Color("8a2c22"), 0.4, 0.55))
	RoomDressing._box(root, Vector3(1.04, 0.12, 1.84), cart_at + Vector3(0, 1.0, 0), trim)
	for w in [Vector3(-0.5, 0.15, -0.6), Vector3(0.5, 0.15, -0.6), Vector3(-0.5, 0.15, 0.6), Vector3(0.5, 0.15, 0.6)]:
		RoomDressing._box(root, Vector3(0.1, 0.3, 0.3), cart_at + w, dark)
	RoomDressing._solid(info, cart.transform, Vector3(1.1, 0, 1.9))
	var hose_from := cart_at + Vector3(-0.5, 0.05, 0)
	var hose_to := LAAT_AT + Vector3(LAAT_BODY.x - 0.2, 0.05, 1.5)
	var hose := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.06
	hm.bottom_radius = 0.06
	hm.height = hose_from.distance_to(hose_to)
	hose.mesh = hm
	hose.material_override = Models.mat(Color("1a1a1a"), 0.0, 0.9)
	root.add_child(hose)
	hose.position = (hose_from + hose_to) / 2.0
	hose.look_at(root.global_transform * hose_to if root.is_inside_tree() else root.position + hose_to, Vector3.UP)
	hose.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	# Crates and barrels along the walls.
	var stacks := [["Prop_Crate3", Vector3(-9.2, 0, 5.0), 0.2], ["Prop_Crate4", Vector3(-9.0, 0, 3.4), -0.1], ["Prop_Crate3", Vector3(-9.3, 0, -10.0), 0.4],
		["Prop_Barrel_Large", Vector3(-9.6, 0, -8.6), 0.0], ["Prop_Barrel_Large", Vector3(-9.0, 0, -8.2), 0.0], ["Prop_Crate4", Vector3(9.3, 0, -11.0), 0.3],
		["Prop_Chest", Vector3(9.4, 0, -2.0), PI / 2.0], ["Prop_Crate3", Vector3(9.2, 0, 1.0), -0.2]]
	for e in stacks:
		var pz: Node3D = EnvProps.kit(String(e[0]), Color(0.78, 0.8, 0.85))
		var at: Vector3 = e[1]
		if pz:
			EnvProps.fit_height(pz, 1.1 if String(e[0]).begins_with("Prop_Crate") else 1.2)
			root.add_child(pz)
			pz.position = at
			pz.rotation.y = float(e[2])
		else:
			RoomDressing._box(root, Vector3(1.1, 1.1, 1.1), at + Vector3(0, 0.55, 0), Models.mat(Color("5b6470"), 0.3, 0.6))
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, at), Vector3(1.3, 0, 1.3))
	# A second crate on top of the first stack, for height.
	var top := EnvProps.kit("Prop_Crate4", Color(0.78, 0.8, 0.85))
	if top:
		EnvProps.fit_height(top, 0.9)
		root.add_child(top)
		top.position = Vector3(-9.2, 1.1, 5.0)
		top.rotation.y = 0.5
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
	scr.position = CONSOLE_AT + Vector3(0, 2.1, 0.55)
	scr.rotation.y = PI
	scr.material_override = RoomScreens.screen_material(1, RoomDressing.BLUE, 21.0, 1.6)
	root.add_child(scr)
	RoomDressing._box(root, Vector3(1.7, 1.0, 0.05), scr.position + Vector3(0, 0, 0.04), dark)
	RoomDressing._solid(info, Transform3D(Basis.IDENTITY, CONSOLE_AT), Vector3(1.4, 0, 0.9))
	info.console = root.position + CONSOLE_AT + Vector3(0, 1.0, 0)
	# The back wall with the lift in it, off to the right.
	var door_w := 1.5
	var door_h := 2.3
	var lx := HG_LIFT_X
	# v0.57: split round the reactor room's door as well.
	var rx0 := ReactorRoom.DOOR_X - ReactorRoom.DOOR_W / 2.0
	var rx1 := ReactorRoom.DOOR_X + ReactorRoom.DOOR_W / 2.0
	RoomDressing._box(root, Vector3(rx0 + HG_HALF_W, HG_H, 0.3), Vector3((rx0 - HG_HALF_W) / 2.0, HG_H / 2.0, HG_BACK), wall)
	RoomDressing._box(root, Vector3(lx - door_w / 2.0 - rx1, HG_H, 0.3), Vector3((lx - door_w / 2.0 + rx1) / 2.0, HG_H / 2.0, HG_BACK), wall)
	RoomDressing._box(root, Vector3(ReactorRoom.DOOR_W, HG_H - ReactorRoom.DOOR_H, 0.3), Vector3(ReactorRoom.DOOR_X, (HG_H + ReactorRoom.DOOR_H) / 2.0, HG_BACK), wall)
	for e in [[-HG_HALF_W - 1.0, rx0], [rx1, HG_HALF_W + 0.6]]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3((float(e[0]) + float(e[1])) / 2.0, 0, HG_BACK - 0.05)), Vector3(float(e[1]) - float(e[0]), 0, 0.5))
	for sx in [-1.0, 1.0]:
		RoomDressing._solid(info, Transform3D(Basis.IDENTITY, Vector3(sx * (HG_HALF_W + 0.1), 0, mid_z)), Vector3(0.9, 0, depth + 0.4))
	RoomDressing._box(root, Vector3(HG_HALF_W - lx - door_w / 2.0, HG_H, 0.3), Vector3((HG_HALF_W + lx + door_w / 2.0) / 2.0, HG_H / 2.0, HG_BACK), wall)
	RoomDressing._box(root, Vector3(door_w, HG_H - door_h, 0.3), Vector3(lx, (HG_H + door_h) / 2.0, HG_BACK), wall)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(root, Vector3(0.12, door_h + 0.1, 0.36), Vector3(lx + sx * (door_w / 2.0 + 0.06), (door_h + 0.1) / 2.0, HG_BACK - 0.02), trim)
	RoomDressing._box(root, Vector3(door_w + 0.24, 0.1, 0.36), Vector3(lx, door_h + 0.05, HG_BACK - 0.02), trim)
	RoomDressing._box(root, Vector3(door_w - 0.3, 0.03, 0.03), Vector3(lx, door_h + 0.13, HG_BACK - 0.2), RoomDressing._emit(RoomDressing.ORANGE, 1.0))
	# Big stencil over the door: the deck's number.
	var lbl := Label3D.new()
	lbl.text = "HANGAR 1"
	lbl.font_size = 140
	lbl.pixel_size = 0.006
	lbl.modulate = Color(0.85, 0.72, 0.3, 0.85)
	lbl.outline_size = 0
	lbl.position = Vector3(lx, door_h + 1.0, HG_BACK - 0.17)
	lbl.rotation.y = PI
	root.add_child(lbl)
	var leaves := []
	for sx in [-1.0, 1.0]:
		var node := Node3D.new()
		node.name = "LiftLeaf"
		root.add_child(node)
		RoomDressing._box(node, Vector3(door_w / 2.0, door_h, 0.08), Vector3(lx + sx * door_w / 4.0, door_h / 2.0, HG_BACK), Models.mat(Color("2a3340"), 0.55, 0.45))
		RoomDressing._box(node, Vector3(door_w / 2.0 - 0.2, 0.06, 0.1), Vector3(lx + sx * door_w / 4.0, door_h * 0.55, HG_BACK), trim)
		RoomDressing._box(node, Vector3(0.01, door_h - 0.1, 0.1), Vector3(lx + sx * 0.005, door_h / 2.0, HG_BACK), RoomDressing._emit(RoomDressing.ORANGE, 0.9))
		leaves.append([node, 0.0, sx * (door_w / 2.0 - 0.05)])
	var panel_at := Vector3(lx - (door_w / 2.0 + 0.4), 1.3, HG_BACK - 0.17)
	RoomDressing._box(root, Vector3(0.24, 0.36, 0.06), panel_at, dark)
	for k in 3:
		RoomDressing._box(root, Vector3(0.06 + 0.05 * k, 0.03, 0.02), panel_at + Vector3(0, 0.02 + (k - 1) * 0.055, -0.04), RoomDressing._emit(Color("3fe07a"), 1.2))
	RoomDressing._box(root, Vector3(0.16, 0.035, 0.02), panel_at + Vector3(0, -0.12, -0.04), RoomDressing._emit(RoomDressing.ORANGE, 1.0))
	var car_at := Vector3(lx, 0, HG_BACK + 0.15 + 0.95)
	RoomDressing.lift_car(root, car_at, door_w + 0.3, door_h + 0.2, 1.8)
	info.lift = {"leaves": leaves, "open": 0.0,
		"panels": [{"at": root.position + panel_at + Vector3(0, -0.2, 0), "to": "hub"}],
		"car": root.position + car_at, "step": root.position + Vector3(lx, 0, HG_BACK - 1.2), "out_yaw": 0.0}
	# Light: big cool lamps under the gantries, a warm one over the pad, the
	# blue of the shield.
	for e in [[Vector3(-4.0, HG_H - 1.2, -10.0), Color("dce8ff"), 3.2, 16.0], [Vector3(4.0, HG_H - 1.2, -10.0), Color("dce8ff"), 3.2, 16.0],
			[Vector3(-4.0, HG_H - 1.2, 1.0), Color("dce8ff"), 3.2, 16.0], [Vector3(4.0, HG_H - 1.2, 1.0), Color("dce8ff"), 3.2, 16.0],
			[pc + Vector3(0, 7.0, 0), Color("ffd7a8"), 1.6, 11.0], [Vector3(0, 3.5, HG_FRONT + 1.5), Color("7fb8ff"), 1.5, 10.0],
			[Vector3(-6.0, 5.0, HG_BACK - 2.5), Color("dce8ff"), 1.8, 9.0], [Vector3(HG_LIFT_X - 1.5, 5.0, HG_BACK - 2.5), Color("dce8ff"), 1.8, 9.0],
			[Vector3(-9.0, 3.0, -3.0), Color("c8d8f0"), 1.2, 8.0], [Vector3(9.0, 3.0, -3.0), Color("c8d8f0"), 1.2, 8.0]]:
		var l := OmniLight3D.new()
		l.position = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		l.omni_range = e[3]
		l.omni_attenuation = 1.0
		root.add_child(l)
	_hangar_shell(root, info)
	ReactorRoom.build(root, HG_BACK, info)
	info.bell = {"at": root.position + BELL_AT, "face": root.position + LAAT_AT + Vector3(1.0, 0, 3.0)}
	info.spawn = info.lift.step
	info.spawn_yaw = 0.0
	return info


## The kit over the hangar's slabs (v0.57): deck plates, banded walls below
## the catwalks and cable trays above them, real pipes, and a spot over the
## gunship so she throws a shadow on her pad.
static func _hangar_shell(root: Node3D, info: Dictionary) -> void:
	if not ShipKit.ready():
		return
	var mid_z := (HG_BACK + HG_FRONT) / 2.0
	ShipKit.deck(root, "Platform_Metal2", Vector2(-HG_HALF_W, HG_FRONT - 2.0), Vector2(HG_HALF_W, HG_BACK - 0.1), 0.004, "hangar_deck", 3.7)
	ShipKit.deck(root, "Platform_DarkPlates", Vector2(-HG_HALF_W, HG_FRONT), Vector2(HG_HALF_W, HG_BACK), HG_H - 0.01, "ceil_dark", 3.7, true)
	for sx in [-1.0, 1.0]:
		var a := Vector3(sx * HG_HALF_W, 0, HG_FRONT + 0.3)
		var b := Vector3(sx * HG_HALF_W, 0, HG_BACK - 0.15)
		var inward := Vector3(-sx, 0, 0)
		ShipKit.wall(root, "WallBand_Straight", a, b, inward, "hangar", 4.3, 4.2)
		ShipKit.tops(root, "TopCables_Straight", a, b, inward, "hangar", 4.5, HG_H, 4.2)
	var z := HG_BACK - 0.15
	for e in [[-HG_HALF_W, ReactorRoom.DOOR_X - ReactorRoom.DOOR_W / 2.0 - 0.2], [ReactorRoom.DOOR_X + ReactorRoom.DOOR_W / 2.0 + 0.2, HG_LIFT_X - 0.9], [HG_LIFT_X + 0.9, HG_HALF_W]]:
		ShipKit.wall(root, "WallAstra_Straight_Flat", Vector3(e[0], 0, z), Vector3(e[1], 0, z), Vector3.FORWARD, "hangar", 3.9, 4.0)
	ShipKit.tops(root, "TopCables_Straight", Vector3(-HG_HALF_W, 0, z), Vector3(HG_HALF_W, 0, z), Vector3.FORWARD, "hangar", 3.9, HG_H, 4.4)
	# Cargo along the walls: sealed crates, ammunition, a couple of cases.
	for e in [["crate", "Crate", Vector3(9.35, 0, 5.4), 0.1, 1.15], ["crate", "Crate", Vector3(9.25, 1.15, 5.45), 0.5, 0.9], ["crate", "Crate", Vector3(9.4, 0, 3.9), -0.15, 1.15],
			["case", "Case", Vector3(7.9, 0, 5.6), 1.4, 1.0], ["ammo", "Ammo", Vector3(-7.6, 0, 1.4), 0.3, 1.0], ["ammo", "Ammo", Vector3(-7.55, 0.41, 1.4), 0.12, 1.0],
			["case", "Case", Vector3(-9.3, 0, -1.2), PI / 2.0, 1.0], ["case", "Case", Vector3(-9.3, 0.8, -1.2), PI / 2.0 + 0.2, 0.9]]:
		ShipKit.prop(root, e[0], e[1], e[2], e[3], Color(1.15, 1.15, 1.15), e[4])
		if (e[2] as Vector3).y == 0.0:
			RoomDressing._solid(info, Transform3D(Basis.IDENTITY, e[2]), Vector3(1.25, 0, 1.25))
	for e in [["RunB", Vector3(-HG_HALF_W + 0.55, 2.4, 6.6), 0.0, 1.0], ["RunA", Vector3(HG_HALF_W - 0.55, 2.5, -8.0), 0.0, 1.0]]:
		ShipKit.prop(root, "pipes", e[0], e[1], e[2], Color(1.5, 1.5, 1.5), e[3])
	var over := LAAT_AT + Vector3(0.6, HG_H - 0.9, 1.5)
	ShipKit.spot(root, over, LAAT_AT + Vector3(0, 0, 1.5), Color("ffe6c4"), 5.0, 58.0, 13.0, true).distance_fade_shadow = 24.0
	ShipKit.probe(root, Vector3(0, HG_H / 2.0, mid_z), Vector3(HG_HALF_W * 2.0 + 0.3, HG_H + 0.2, HG_BACK - HG_FRONT + 0.4), Color("8a9cb4"), 0.45)


## A shut door with a sign over it: a room that's coming later (the engine
## room, the mess hall). `at` is the door's foot on the wall, `yaw` the way
## the wall faces (0 = the door faces -z).
static func sealed_door(parent: Node3D, info: Dictionary, at: Vector3, yaw: float, title: String, note: String, w := 1.8) -> void:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = yaw
	parent.add_child(holder)
	var trim := Models.mat(RoomDressing.TRIM, 0.65, 0.4)
	var leaf := Models.mat(Color("2b3038"), 0.6, 0.45)
	var h := 2.6
	RoomDressing._box(holder, Vector3(w, h, 0.12), Vector3(0, h / 2.0, 0), leaf)
	for sx in [-1.0, 1.0]:
		RoomDressing._box(holder, Vector3(0.14, h + 0.14, 0.2), Vector3(sx * (w / 2.0 + 0.07), (h + 0.14) / 2.0, 0), trim)
	RoomDressing._box(holder, Vector3(w + 0.28, 0.14, 0.2), Vector3(0, h + 0.07, 0), trim)
	# Yellow and black bars across it.
	for k in 2:
		var bar := RoomDressing._box(holder, Vector3(w + 0.1, 0.16, 0.05), Vector3(0, 0.9 + k * 0.9, -0.08), Models.mat(Color("c9a227"), 0.2, 0.7))
		bar.rotation.z = 0.18 if k == 0 else -0.18
	RoomDressing._box(holder, Vector3(0.2, 0.08, 0.03), Vector3(w / 2.0 - 0.3, 1.3, -0.08), RoomDressing._emit(Color("e04a3a"), 1.4))
	RoomDressing._box(holder, Vector3(w, 0.04, 0.04), Vector3(0, h + 0.85, -0.1), RoomDressing._emit(Color("ff9a5a"), 1.2))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb27a")
	lamp.light_energy = 0.8
	lamp.omni_range = 3.5
	lamp.position = Vector3(0, h + 0.9, -0.6)
	holder.add_child(lamp)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 56
	sign.pixel_size = 0.005
	sign.modulate = Color(0.85, 0.88, 0.95)
	sign.position = Vector3(0, h + 0.4, -0.12)
	sign.rotation.y = PI
	holder.add_child(sign)
	var sub := Label3D.new()
	sub.text = note
	sub.font_size = 40
	sub.pixel_size = 0.005
	sub.modulate = Color(0.95, 0.4, 0.3)
	sub.position = Vector3(0, h + 0.16, -0.12)
	sub.rotation.y = PI
	holder.add_child(sub)


## A pilot's seat on a post, facing `face` (its back away from it). The seat
## cushion's top is at 0.42 m, like Marker's crate, so the sitting clips fit.
static func seat(parent: Node3D, at: Vector3, face: Vector3) -> Node3D:
	var s := Node3D.new()
	s.position = at
	parent.add_child(s)
	s.look_at(parent.global_transform * face if parent.is_inside_tree() else parent.position + face, Vector3.UP, true)
	# v0.57: a real pilot's chair, its foot let into the deck so the cushion
	# stays at 0.42 m.
	var chair := ShipKit.prop(s, "seat", "Seat", Vector3(0, -0.128, 0.0), 0.0, Color(0.62, 0.64, 0.7))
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


## Slide a deck's lift doors: 0 shut, 1 open.
static func set_doors(lift: Dictionary, k: float) -> void:
	lift.open = k
	var e := k * k * (3.0 - 2.0 * k)
	for l in lift.leaves:
		(l[0] as Node3D).position.x = lerpf(float(l[1]), float(l[2]), e)
