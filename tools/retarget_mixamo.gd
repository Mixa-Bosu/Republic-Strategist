extends SceneTree
## Casper's Dec 21 animation packs come on the Mixamo skeleton (mixamorig
## bones, Y up, T-pose at rest), not on the clones' ValveBiped one like his
## earlier clips. This bakes them onto ValveBiped and writes animation
## libraries the game loads (assets/anims/<lib>.res), with tracks re-rooted to
## the Skeleton3D (".:Bone") like tools/bake_anims.gd's.
##
## How: every frame, each clone bone takes the world turn its Mixamo bone made
## away from the Mixamo T-pose, applied to the clone's own T-pose (the rest
## carried by Casper's ValveBiped clip files, anim_src/loco/idle.fbx). The two
## skeletons are first lined up by their rests (hips to head, shoulder to
## shoulder), so either may face any way. Bones the Mixamo rig hasn't got (the
## clone's twist helpers, Spine4) keep their rest under their parent. The
## pelvis moves as the hips do, scaled by leg length, up and down only: every
## clip stays in place (the game moves the clone).
##
## Raw FBX stay out of git (anim_src/ is ignored): copies are in the project
## files, strategist/anims/dec21/. Put a pack's clips in anim_src/mx/<pack>/
## with lower_case names (see LIBS), import, then:
##   godot --headless --path . -s res://tools/retarget_mixamo.gd [lib ...]
## `-- check` compares the Mixamo rifle idle against Casper's own ValveBiped
## copy of it (anim_src/mx/rifle8/idle.fbx vs anim_src/loco/idle.fbx).

const TPOSE := "res://anim_src/loco/idle.fbx"   # ValveBiped, its rest is the T-pose
const FPS := 30.0
const VB := "ValveBiped.Bip01_"

## clip key -> [file under anim_src/mx/, loops]
const LIBS := {
	"gest": {
		"acknowledging": ["Gestures_Pack_Basic/acknowledging", false], "angry": ["Gestures_Pack_Basic/angry_gesture", false],
		"annoyed_shake": ["Gestures_Pack_Basic/annoyed_head_shake", false], "cocky": ["Gestures_Pack_Basic/being_cocky", false],
		"dismissing": ["Gestures_Pack_Basic/dismissing_gesture", false], "happy_hand": ["Gestures_Pack_Basic/happy_hand_gesture", false],
		"hard_nod": ["Gestures_Pack_Basic/hard_head_nod", false], "nod": ["Gestures_Pack_Basic/head_nod_yes", false],
		"long_nod": ["Gestures_Pack_Basic/lengthy_head_nod", false], "look_away": ["Gestures_Pack_Basic/look_away_gesture", false],
		"sigh": ["Gestures_Pack_Basic/relieved_sigh", false], "sarcastic_nod": ["Gestures_Pack_Basic/sarcastic_head_nod", false],
		"shake": ["Gestures_Pack_Basic/shaking_head_no", false], "thoughtful_shake": ["Gestures_Pack_Basic/thoughtful_head_shake", false],
		"weight_shift": ["Gestures_Pack_Basic/weight_shift", false],
		"hands_forward": ["single/hands_forward_gesture", false], "happy_hand2": ["single/happy_hand_gesture", false],
		"idle_neutral": ["single/neutral_idle", true], "idle_happy": ["single/happy_idle", true], "idle_happy2": ["single/happy_idle_2", true],
		"idle_sad": ["single/sad_idle", true], "idle_rifle": ["single/rifle_idle", true], "laying": ["single/laying_idle", true],
	},
	"hurt": {
		"idle": ["Male_Injured_Pack/injured_idle", true], "hurting": ["Male_Injured_Pack/injured_hurting_idle", true],
		"stumble": ["Male_Injured_Pack/injured_stumble_idle", true], "wave": ["Male_Injured_Pack/injured_wave_idle", true],
		"walk": ["Male_Injured_Pack/injured_walk", true], "walk_back": ["Male_Injured_Pack/injured_walk_backwards", true],
		"run": ["Male_Injured_Pack/injured_run", true], "turn_left": ["Male_Injured_Pack/injured_turn_left", false],
		"turn_right": ["Male_Injured_Pack/injured_turn_right", false],
	},
	"pistol": {
		"idle": ["Pistol_Handgun_Locomotion_Pack/pistol_idle", true], "walk": ["Pistol_Handgun_Locomotion_Pack/pistol_walk", true],
		"run": ["Pistol_Handgun_Locomotion_Pack/pistol_run", true], "walk_back": ["Pistol_Handgun_Locomotion_Pack/pistol_walk_backward", true],
		"strafe": ["Pistol_Handgun_Locomotion_Pack/pistol_strafe", true], "kneel": ["Pistol_Handgun_Locomotion_Pack/pistol_kneeling_idle", true],
		"to_kneel": ["Pistol_Handgun_Locomotion_Pack/pistol_stand_to_kneel", false], "from_kneel": ["Pistol_Handgun_Locomotion_Pack/pistol_kneel_to_stand", false],
	},
	"act": {
		"idle": ["Action_Adventure_Pack/idle", true], "idle2": ["Action_Adventure_Pack/idle_2", true], "idle3": ["Action_Adventure_Pack/idle_3", true],
		"idle4": ["Action_Adventure_Pack/idle_4", true], "idle5": ["Action_Adventure_Pack/idle_5", true],
		"walk": ["Action_Adventure_Pack/walking", true], "run": ["Action_Adventure_Pack/running", true],
		"to_cover": ["Action_Adventure_Pack/stand_to_cover", false], "to_cover2": ["Action_Adventure_Pack/stand_to_cover_2", false],
		"from_cover": ["Action_Adventure_Pack/cover_to_stand", false], "from_cover2": ["Action_Adventure_Pack/cover_to_stand_2", false],
		"cover_left": ["Action_Adventure_Pack/left_cover_sneak", true], "cover_right": ["Action_Adventure_Pack/right_cover_sneak", true],
		"sneak_left": ["Action_Adventure_Pack/crouched_sneaking_left", true], "sneak_right": ["Action_Adventure_Pack/crouched_sneaking_right", true],
		"hard_landing": ["Action_Adventure_Pack/hard_landing", false], "roll": ["Action_Adventure_Pack/falling_to_roll", false],
		"falling": ["Action_Adventure_Pack/falling_idle", true], "jump": ["Action_Adventure_Pack/jumping_up", false],
		"run_stop": ["Action_Adventure_Pack/run_to_stop", false],
	},
	"melee": {
		"idle": ["Pro_Melee_Axe_Pack/unarmed_idle", true], "look": ["Pro_Melee_Axe_Pack/unarmed_idle_looking_ver__1", true],
		"look2": ["Pro_Melee_Axe_Pack/unarmed_idle_looking_ver__2", true], "walk": ["Pro_Melee_Axe_Pack/unarmed_walk_forward", true],
		"run": ["Pro_Melee_Axe_Pack/unarmed_run_forward", true], "kick": ["Pro_Melee_Axe_Pack/standing_melee_attack_kick_ver__1", false],
		"kick2": ["Pro_Melee_Axe_Pack/standing_melee_attack_kick_ver__2", false], "swing": ["Pro_Melee_Axe_Pack/standing_melee_attack_horizontal", false],
		"chop": ["Pro_Melee_Axe_Pack/standing_melee_attack_downward", false], "backhand": ["Pro_Melee_Axe_Pack/standing_melee_attack_backhand", false],
		"react_left": ["Pro_Melee_Axe_Pack/standing_react_large_from_left", false], "react_right": ["Pro_Melee_Axe_Pack/standing_react_large_from_right", false],
		"react_gut": ["Pro_Melee_Axe_Pack/standing_react_large_gut", false], "battlecry": ["Pro_Melee_Axe_Pack/standing_taunt_battlecry", false],
		"chest_thump": ["Pro_Melee_Axe_Pack/standing_taunt_chest_thump", false], "block": ["Pro_Melee_Axe_Pack/standing_block_react_large", false],
		# v0.61: a hand to the belt, one over the shoulder to the pack, down on
		# one's haunches, a leap.
		"to_belt": ["Pro_Melee_Axe_Pack/unarmed_equip_underarm", false], "to_pack": ["Pro_Melee_Axe_Pack/unarmed_equip_over_shoulder", false],
		"haunches": ["Pro_Melee_Axe_Pack/crouch_idle", true], "leap": ["Pro_Melee_Axe_Pack/standing_melee_run_jump_attack", false],
	},
}

## Mixamo bone (prefix stripped) -> ValveBiped bone(s).
const MAP := {
	"Hips": ["Pelvis"], "Spine": ["Spine"], "Spine1": ["Spine1"], "Spine2": ["Spine2", "Spine4"], "Neck": ["Neck1"], "Head": ["Head1"],
	"LeftShoulder": ["L_Clavicle"], "LeftArm": ["L_UpperArm"], "LeftForeArm": ["L_Forearm"], "LeftHand": ["L_Hand"],
	"RightShoulder": ["R_Clavicle"], "RightArm": ["R_UpperArm"], "RightForeArm": ["R_Forearm"], "RightHand": ["R_Hand"],
	"LeftUpLeg": ["L_Thigh"], "LeftLeg": ["L_Calf"], "LeftFoot": ["L_Foot"], "LeftToeBase": ["L_Toe0"],
	"RightUpLeg": ["R_Thigh"], "RightLeg": ["R_Calf"], "RightFoot": ["R_Foot"], "RightToeBase": ["R_Toe0"],
	"LeftHandThumb1": ["L_Finger0"], "LeftHandThumb2": ["L_Finger01"], "LeftHandThumb3": ["L_Finger02"],
	"LeftHandIndex1": ["L_Finger1"], "LeftHandIndex2": ["L_Finger11"], "LeftHandIndex3": ["L_Finger12"],
	"LeftHandMiddle1": ["L_Finger2"], "LeftHandMiddle2": ["L_Finger21"], "LeftHandMiddle3": ["L_Finger22"],
	"LeftHandRing1": ["L_Finger3"], "LeftHandRing2": ["L_Finger31"], "LeftHandRing3": ["L_Finger32"],
	"LeftHandPinky1": ["L_Finger4"], "LeftHandPinky2": ["L_Finger41"], "LeftHandPinky3": ["L_Finger42"],
	"RightHandThumb1": ["R_Finger0"], "RightHandThumb2": ["R_Finger01"], "RightHandThumb3": ["R_Finger02"],
	"RightHandIndex1": ["R_Finger1"], "RightHandIndex2": ["R_Finger11"], "RightHandIndex3": ["R_Finger12"],
	"RightHandMiddle1": ["R_Finger2"], "RightHandMiddle2": ["R_Finger21"], "RightHandMiddle3": ["R_Finger22"],
	"RightHandRing1": ["R_Finger3"], "RightHandRing2": ["R_Finger31"], "RightHandRing3": ["R_Finger32"],
	"RightHandPinky1": ["R_Finger4"], "RightHandPinky2": ["R_Finger41"], "RightHandPinky3": ["R_Finger42"],
}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("check"):
		_check()
		quit()
		return
	for lib in LIBS:
		if args.is_empty() or args.has(lib):
			_bake_lib(lib)
	quit()


static func _skeleton(n: Node) -> Skeleton3D:
	var found := n.find_children("*", "Skeleton3D", true, false)
	return found[0] if not found.is_empty() else null


## The skeleton's transform in its scene (it isn't in a tree here).
static func _skel_xform(n: Node, sk: Skeleton3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	var cur: Node = sk
	while cur != null and cur != n.get_parent():
		if cur is Node3D:
			x = (cur as Node3D).transform * x
		cur = cur.get_parent()
	return x


static func _strip(bone: String) -> String:
	var re := RegEx.new()
	re.compile("^mixamorig\\d*[_:]")
	return re.sub(bone, "")


## A rest's frame in world: x across the shoulders (left to right of the
## figure's own), y up the spine.
static func _frame(sk: Skeleton3D, x: Transform3D, hips: String, head: String, l_arm: String, r_arm: String) -> Basis:
	var p := func(nm: String) -> Vector3: return x * sk.get_bone_global_rest(sk.find_bone(nm)).origin
	var up: Vector3 = (p.call(head) - p.call(hips)).normalized()
	var across: Vector3 = (p.call(r_arm) - p.call(l_arm))
	across = (across - up * across.dot(up)).normalized()
	return Basis(across, up, across.cross(up)).orthonormalized()


class Src:
	var node: Node
	var sk: Skeleton3D
	var x: Transform3D
	var anim: Animation
	var name_of := {}        # stripped name -> bone index
	var rot := {}            # bone index -> track
	var hips_pos := -1


static func _open_src(path: String) -> Src:
	var ps: PackedScene = load(path)
	if ps == null:
		return null
	var s := Src.new()
	s.node = ps.instantiate()
	s.sk = _skeleton(s.node)
	s.x = _skel_xform(s.node, s.sk)
	var ap: AnimationPlayer = s.node.find_children("*", "AnimationPlayer", true, false)[0]
	s.anim = ap.get_animation(ap.get_animation_list()[0])
	for i in s.sk.get_bone_count():
		s.name_of[_strip(s.sk.get_bone_name(i))] = i
	for t in s.anim.get_track_count():
		var bone := _strip(String(s.anim.track_get_path(t)).get_slice(":", 1))
		if not s.name_of.has(bone):
			continue
		var bi: int = s.name_of[bone]
		if s.anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			s.rot[bi] = t
		elif s.anim.track_get_type(t) == Animation.TYPE_POSITION_3D and bone == "Hips":
			s.hips_pos = t
	return s


## Retarget one Mixamo clip. Returns an Animation with ".:ValveBiped..." tracks.
## A clip already on ValveBiped (Casper retargeted the Action Adventure pack
## himself) is only re-rooted.
func retarget(path: String, loop: bool) -> Animation:
	var s := _open_src(path)
	if s == null:
		push_error("missing " + path)
		return null
	if s.sk.find_bone(VB + "Pelvis") != -1:
		var a := s.anim.duplicate(true) as Animation
		s.node.free()
		for t in a.get_track_count():
			var tp := String(a.track_get_path(t))
			a.track_set_path(t, NodePath(".:" + tp.get_slice(":", 1)))
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D and tp.ends_with("Pelvis") and a.track_get_key_count(t) > 0:
				var first: Vector3 = a.track_get_key_value(t, 0)
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, first.y, v.z))   # skeleton z is up: keep the bob
		a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
		return a
	var tn: Node = (load(TPOSE) as PackedScene).instantiate()
	var tsk := _skeleton(tn)
	var tx := _skel_xform(tn, tsk)
	var tr_rot := tx.basis.get_rotation_quaternion()
	var sr_rot := s.x.basis.get_rotation_quaternion()
	var f_src := _frame(s.sk, s.x, s.sk.get_bone_name(s.name_of["Hips"]), s.sk.get_bone_name(s.name_of["Head"]),
		s.sk.get_bone_name(s.name_of["LeftArm"]), s.sk.get_bone_name(s.name_of["RightArm"]))
	var f_tgt := _frame(tsk, tx, VB + "Pelvis", VB + "Head1", VB + "L_UpperArm", VB + "R_UpperArm")
	var align := (f_tgt * f_src.inverse()).get_rotation_quaternion()
	# Target bone -> source bone.
	var map := {}
	for mb in MAP:
		if not s.name_of.has(mb):
			continue
		for vb in MAP[mb]:
			var ti := tsk.find_bone(VB + vb)
			if ti != -1:
				map[ti] = s.name_of[mb]
	# World turn of each rest.
	var s_rest_w: Array[Quaternion] = []
	for i in s.sk.get_bone_count():
		s_rest_w.append(align * sr_rot * s.sk.get_bone_global_rest(i).basis.get_rotation_quaternion())
	var t_rest_w: Array[Quaternion] = []
	for i in tsk.get_bone_count():
		t_rest_w.append(tr_rot * tsk.get_bone_global_rest(i).basis.get_rotation_quaternion())
	var b := Animation.new()
	b.length = s.anim.length
	b.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for ti in tsk.get_bone_count():
		var nm := tsk.get_bone_name(ti)
		if nm.ends_with("_end"):
			continue
		var t := b.add_track(Animation.TYPE_ROTATION_3D)
		b.track_set_path(t, NodePath(".:" + nm))
		tracks[ti] = t
	var frames := maxi(1, int(round(s.anim.length * FPS)))
	var s_glob: Array[Quaternion] = []
	s_glob.resize(s.sk.get_bone_count())
	var t_glob: Array[Quaternion] = []
	t_glob.resize(tsk.get_bone_count())
	# The pelvis: hips' world travel, scaled by hip height.
	var hips_i: int = s.name_of["Hips"]
	var pel_i := tsk.find_bone(VB + "Pelvis")
	var s_hips0: Vector3 = s.x * s.sk.get_bone_global_rest(hips_i).origin
	var s_foot0: Vector3 = s.x * s.sk.get_bone_global_rest(s.name_of["LeftFoot"]).origin
	var t_pel0: Vector3 = tx * tsk.get_bone_global_rest(pel_i).origin
	var t_foot0: Vector3 = tx * tsk.get_bone_global_rest(tsk.find_bone(VB + "L_Foot")).origin
	var k := (t_pel0.y - t_foot0.y) / maxf(0.0001, s_hips0.y - s_foot0.y)
	var pos_tr := -1
	if s.hips_pos != -1:
		pos_tr = b.add_track(Animation.TYPE_POSITION_3D)
		b.track_set_path(pos_tr, NodePath(".:" + VB + "Pelvis"))
	var first := Vector3.ZERO
	for f in frames + 1:
		var time := minf(s.anim.length, f / FPS)
		for si in s.sk.get_bone_count():
			var local: Quaternion = s.anim.rotation_track_interpolate(s.rot[si], time) if s.rot.has(si) else s.sk.get_bone_rest(si).basis.get_rotation_quaternion()
			var sp := s.sk.get_bone_parent(si)
			s_glob[si] = (s_glob[sp] * local) if sp != -1 else local
		for ti in tsk.get_bone_count():
			var tp := tsk.get_bone_parent(ti)
			var g: Quaternion
			if map.has(ti):
				var si: int = map[ti]
				var w := align * sr_rot * s_glob[si]
				g = tr_rot.inverse() * (w * s_rest_w[si].inverse() * t_rest_w[ti])
			else:
				g = (t_glob[tp] if tp != -1 else Quaternion.IDENTITY) * tsk.get_bone_rest(ti).basis.get_rotation_quaternion()
			t_glob[ti] = g.normalized()
			if tracks.has(ti):
				var local_t := ((t_glob[tp].inverse() if tp != -1 else Quaternion.IDENTITY) * t_glob[ti]).normalized()
				b.rotation_track_insert_key(tracks[ti], time, local_t)
		if pos_tr != -1:
			var hp: Vector3 = s.anim.position_track_interpolate(s.hips_pos, time)
			var hw: Vector3 = s.x * hp
			var d: Vector3 = (Basis(align) * (hw - s_hips0)) * k
			if f == 0:
				first = d
			d = Vector3(first.x, d.y, first.z)   # in place (the game moves him): keep the bob
			var tw := t_pel0 + d
			b.position_track_insert_key(pos_tr, time, tx.affine_inverse() * tw)
	s.node.free()
	tn.free()
	return b


func _bake_lib(lib: String) -> void:
	var out := AnimationLibrary.new()
	for key in LIBS[lib]:
		var e: Array = LIBS[lib][key]
		var a := retarget("res://anim_src/mx/%s.fbx" % e[0], e[1])
		if a != null:
			out.add_animation(key, a)
	var err := ResourceSaver.save(out, "res://assets/anims/%s.res" % lib, ResourceSaver.FLAG_COMPRESS)
	print("saved assets/anims/%s.res err=%d anims=%d" % [lib, err, out.get_animation_list().size()])


## Mixamo's rifle idle against Casper's own ValveBiped copy of the same clip:
## the world turn of the big bones, frame by frame, in degrees.
func _check() -> void:
	var mine := retarget("res://anim_src/mx/rifle8/idle.fbx", true)
	var tn: Node = (load(TPOSE) as PackedScene).instantiate()
	print("tpose skeleton in scene: ", _skel_xform(tn, _skeleton(tn)))
	tn.free()
	var keep := AnimationLibrary.new()
	keep.add_animation("mine_idle", mine)
	keep.add_animation("mine_walk", retarget("res://anim_src/mx/rifle8/walk_forward.fbx", true))
	keep.add_animation("mine_death", retarget("res://anim_src/mx/rifle8/death_from_the_front.fbx", false))
	ResourceSaver.save(keep, "res://ztest/mx_check.res")
	var ps: PackedScene = load("res://anim_src/loco/idle.fbx")
	var n := ps.instantiate()
	var sk := _skeleton(n)
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var his: Animation = ap.get_animation(ap.get_animation_list()[0])
	var his_tr := {}
	for t in his.get_track_count():
		if his.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			his_tr[String(his.track_get_path(t)).get_slice(":", 1)] = t
	var my_tr := {}
	for t in mine.get_track_count():
		if mine.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			my_tr[String(mine.track_get_path(t)).get_slice(":", 1)] = t
	var bones := ["Pelvis", "Spine2", "Head1", "L_UpperArm", "L_Forearm", "L_Hand", "R_UpperArm", "R_Forearm", "R_Hand", "L_Thigh", "L_Calf", "L_Foot", "R_Thigh", "R_Calf", "R_Finger1"]
	for time in [0.0, 0.5, 1.0]:
		var g_his := {}
		var g_my := {}
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			var p := sk.get_bone_parent(i)
			var lh: Quaternion = his.rotation_track_interpolate(his_tr[nm], time) if his_tr.has(nm) else sk.get_bone_rest(i).basis.get_rotation_quaternion()
			var lm: Quaternion = mine.rotation_track_interpolate(my_tr[nm], time) if my_tr.has(nm) else sk.get_bone_rest(i).basis.get_rotation_quaternion()
			g_his[i] = (g_his[p] * lh) if p != -1 else lh
			g_my[i] = (g_my[p] * lm) if p != -1 else lm
		var line := "t=%.1f " % time
		for bn in bones:
			var i := sk.find_bone(VB + bn)
			var q: Quaternion = (g_his[i] as Quaternion).inverse() * (g_my[i] as Quaternion)
			line += "%s %.0f  " % [bn, rad_to_deg(q.normalized().get_angle())]
		print(line)
	n.free()
