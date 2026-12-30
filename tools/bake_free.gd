extends SceneTree
## Free animations from two open libraries, fitted onto the clones' ValveBiped
## skeleton and written to assets/anims/<lib>.res, beside the packs' clips:
##
##   m2m  Mesh2Motion's human clips (github.com/Mesh2Motion/mesh2motion-app,
##        static/assets/human/animations, CC0). GLB, 24 fps, with fingers.
##        Theirs are packed with meshopt; unpack them first (unpack.mjs, there).
##   cmu  the CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, free
##        for any use; the BVH conversion is Bruce Hahne's). Real people at
##        120 fps, no fingers. The first frame of each file is a T-pose.
##   poser  the same recordings as Chris Calef cleaned them for Poser in 2012
##        (archive.org/details/cmu-ecstasy-motion-bvh-poser-friendly-2012,
##        public domain): 30 fps, two bones in the back, no toes. All 2,500 of
##        them, so the runs come from here.
##
## How: every frame, each clone bone takes the world turn its source bone made
## away from the source's reference pose, applied to the clone's T-pose with
## its arms and legs first laid along the source's. The hips travel as the
## source's do, scaled by leg length, and the clip is set down on the floor by
## the lowest part of the body.
##
## The sources stay out of git (anim_src/ is ignored): copies are in the
## project files, strategist/anims/free/. Put them in anim_src/free/m2m,
## anim_src/free/cmu and anim_src/free/poser, and the loco pack's idle.fbx in
## anim_src/loco, then:
##   godot --headless --path . -s res://tools/bake_free.gd [-- lib ...]

const SRC := "res://anim_src/free/"
const TPOSE := "res://anim_src/loco/idle.fbx"   # ValveBiped, its rest is the T-pose
const FPS := 30.0
const SETTLE := 10                               # frames, see "over"
const VB := "ValveBiped.Bip01_"
const APART := 0.05                              # metres, see _apart

## clip -> what it is made of. The first entry is the source file, or several
## that follow on ("m2m/a:0.5+b+c", the first half second of a, then b and c).
##   from, to   the part that is used, in seconds (to 0 = the end)
##   loop       it repeats; ease: the last bit is run into what came before
##              `from`, so that it has no seam (seconds)
##   go         he travels: the way he goes is taken out (the game moves him),
##              the sway stays. The speed of his feet is printed.
##   treads     he walks on the spot: how fast is read off his feet
##   still      he travels, but not steadily: all of his way is taken out. The
##              clip's meta "travel" says how far he should be moved meanwhile.
##   face       "start" (default), "end" or "mean": which moment faces ahead
##   turn       degrees more to his left
##   legs       hips and legs from a clip the game has already ("lib/name")
##   arms       arms and hands from one, so that a rifle stays in them
##   top        all of him above the hips from one, his back leaning as it does
##              there. sway: how much of his own back comes through (0.35)
##   over       laid over a clip the game has: only what changes since the first
##              frame counts, and the arms go with the chest. more: that much
##              stronger in the back and the neck
##   hands      his fingers, for cmu: "relax" (default), "fist" or "flat" (open,
##              the fingers together), or [left, right]
##   air        he leaves the floor; keep the heights as they are
##   clap       his hands are made to clap that many times in the clip
##   mirror     left and right changed over: what the right arm did, the left
##              one does (the rifle hangs in the right hand)
##   root       where his hips go and the way they turn is taken out of the
##              clip and kept beside it, 30 times a second (the clip's meta
##              "root": left, ahead (metres), turn to his left (radians) and
##              up (metres) since the first frame). Whoever plays it moves him by that
##              (CineSteps.root_at), so his boots stay where they tread, and
##              he ends where the recording ends: a step up, a turn about
##   lands      a run: the round is turned so that his left boot lands at its
##              start. Where in it each boot lands and leaves the deck is
##              printed and kept in the clip's meta "feet" (left down, left
##              up, right down, right up; 0 to 1)
##   carry      like `top`, for a run: the rifle carried as in that clip, one
##              round of it to one of his and their left boots down together
##   made       what the recording's man did not do, worked on top of him: the
##              function of tools/bake_moves.gd that is given his poses and
##              his root (a man who heaves himself up into a gunship, who
##              turns about with his arms easy and his head up)
## "own/salute" has no recording: nobody's in there was a soldier's. It is
## worked out in `_salute`. The other "own/<name>" are tools/bake_moves.gd's,
## "gun/<name>" tools/bake_guns.gd's, "brief_.../<name>" that role's own script.
const LIBS := {
	# Battles: the wounded and who comes for them, and what the rifle packs lack.
	"rescue": {
		"reload": ["m2m/rifle-reload"], "reload_low": ["m2m/rifle-reload", {"legs": "loco/idle_crouching"}],
		"reload_pistol": ["m2m/pistol-reload"],
		"hit_chest": ["m2m/hit-chest", {"over": "loco/idle", "more": 1.8}], "hit_head": ["m2m/hit-head", {"over": "loco/idle", "more": 3.2}],
		"hit_chest_aim": ["m2m/hit-chest", {"over": "loco/idle_aiming", "more": 1.8}], "hit_low": ["m2m/hit-chest", {"over": "loco/idle_crouching", "more": 1.8}],
		"knocked_back": ["m2m/hit-knockback-rm", {"still": true}], "dazed": ["m2m/dizzy", {"loop": true, "ease": 0.0}],
		"dodge_left": ["m2m/dodge-left"], "dodge_right": ["m2m/dodge-right"], "dodge_back": ["m2m/dodge-back"],
		"winded": ["m2m/tired-hunched", {"loop": true, "ease": 0.0}], "on_one_knee": ["m2m/tired-kneeling", {"loop": true, "ease": 0.0}],
		"grenade": ["m2m/grenade-throw"], "pick_up": ["m2m/pick-up"], "use_panel": ["m2m/interact"],
		"freefall": ["m2m/freefall", {"loop": true, "ease": 0.0, "air": true}],
		"crawl": ["m2m/crawl-rm", {"loop": true, "ease": 0.0, "go": true}],
		"call_help": ["m2m/help-one-arm", {"loop": true, "ease": 0.0}],
		"kick_door": ["m2m/kick-breach"],
		"climb_ladder": ["m2m/climb-ladder", {"loop": true, "ease": 0.0}],
		"climb_up": ["m2m/climbup-1m-rm"],
		"slide": ["m2m/slide-start:0.55+slide:0.55+slide-exit"],
		"grab_man": ["cmu/81_08", {"from": 0.8, "to": 5.0, "hands": "fist"}],
		"drag_man": ["cmu/81_08", {"from": 8.17, "to": 10.2, "loop": true, "go": true, "hands": "fist"}],
		"up_from_back": ["cmu/140_09", {"from": 0.9, "to": 5.2, "face": "end"}],
		"up_from_front": ["cmu/140_01", {"from": 0.9, "to": 5.0, "face": "end"}],
		"pulled_up": ["cmu/23_01", {"face": "end", "from": 1.9, "to": 5.0, "hands": ["relax", "fist"]}],
		"kneel_by": ["cmu/23_03", {"from": 0.3, "to": 5.4}],
		"hurt_gut": ["cmu/91_26", {"from": 10.67, "to": 12.07, "loop": true, "go": true}],
		"hurt_leg": ["cmu/139_19", {"from": 1.03, "to": 2.27, "loop": true, "go": true}],
		"sneak": ["cmu/77_15", {"from": 6.2, "to": 8.5, "loop": true, "go": true, "top": "loco/walk_crouching_forward", "sway": 0.3}],
		"limp_rifle": ["cmu/139_19", {"from": 1.03, "to": 2.27, "loop": true, "go": true, "arms": "loco/idle"}],
		"dive_roll": ["cmu/128_10", {"from": 0.0, "to": 3.0, "still": true}],
		"land": ["m2m/land-three-point", {"air": true, "still": true}],
	},
	# Off duty and at work aboard the ship.
	"life": {
		"salute": ["own/salute"], "thumbs_up": ["m2m/yes"], "confused": ["m2m/confused"],
		"clapping": ["m2m/clapping", {"loop": true, "ease": 0.0, "clap": 4, "legs": "hub/unarmed_idle"}],
		"folded": ["m2m/idle-foldarms", {"loop": true, "ease": 0.0}],
		"listening": ["m2m/idle-listening", {"loop": true, "ease": 0.0}],
		"talking": ["m2m/idle-talking", {"loop": true, "ease": 0.0}],
		"at_rail": ["m2m/idle-rail", {"loop": true, "ease": 0.0}],
		"sit_down": ["m2m/sitting-enter"], "stand_up": ["m2m/sitting-exit"],
		"writing": ["m2m/sitting-writing", {"loop": true, "ease": 0.0}],
		"sleeping": ["m2m/sleeping", {"loop": true, "ease": 0.0}],
		"push_ups": ["m2m/pushup", {"loop": true, "ease": 0.0}],
		"guitar": ["m2m/guitar-playing", {"loop": true, "ease": 0.0}],
		"fixing": ["m2m/fixing-kneeling", {"loop": true, "ease": 0.0}],
		"hammering": ["m2m/hammering", {"loop": true, "ease": 0.0}],
		"open_door": ["m2m/open-door"], "knock": ["m2m/knock"],
		"carry": ["m2m/walk-carry", {"loop": true, "ease": 0.0, "treads": true}],
		"soup": ["cmu/80_33", {"from": 5.3, "to": 12.17, "loop": true, "legs": "hub/sitting_idle", "hands": ["relax", "fist"]}],
		"eating": ["cmu/80_24", {"from": 3.87, "to": 10.07, "loop": true, "legs": "hub/sitting_idle", "hands": "fist"}],
		"drink": ["cmu/79_38", {"from": 0.7, "to": 4.3, "hands": ["relax", "fist"]}],
		"sip": ["cmu/79_41", {"from": 3.3, "to": 5.8, "loop": true, "hands": ["relax", "fist"]}],
		"brew_caf": ["cmu/80_31", {"from": 3.43, "to": 9.5, "loop": true, "hands": "fist"}],
		"sweeping": ["cmu/80_61", {"from": 2.5, "to": 8.43, "loop": true, "hands": "fist"}],
		"wiping": ["cmu/143_26", {"from": 1.5, "to": 3.87, "loop": true}],
		"wrench": ["cmu/62_01", {"from": 2.97, "to": 7.0, "loop": true, "hands": ["relax", "fist"]}],
		"screwdriver": ["cmu/62_04", {"from": 4.33, "to": 8.37, "loop": true, "hands": ["relax", "fist"]}],
		"weights": ["cmu/79_93", {"from": 6.13, "to": 8.33, "loop": true, "hands": "fist"}],
		"datapad": ["cmu/79_80", {"from": 2.57, "to": 6.33, "loop": true}],
		"typing": ["cmu/79_85", {"from": 2.7, "to": 5.23, "loop": true}],
		"laughing": ["cmu/79_70", {"from": 0.8, "to": 5.9}],
		"arguing": ["cmu/80_48", {"from": 1.6, "to": 8.4}],
		"briefing": ["cmu/80_14", {"from": 5.7, "to": 11.77, "loop": true}],
		"handshake": ["cmu/80_01", {"from": 0.5, "to": 6.6}],
		"stretch": ["cmu/111_32"],
		"cold": ["cmu/80_41", {"from": 2.0, "to": 5.33, "loop": true}],
		"waiting": ["cmu/137_28", {"from": 7.07, "to": 15.8, "loop": true}],
		"on_floor": ["cmu/82_05", {"from": 0.4, "to": 12.37, "loop": true}],
		"head_in_hands": ["cmu/22_03", {"from": 0.4, "to": 5.4, "loop": true}],
		"sit_chat": ["cmu/18_12", {"from": 4.53, "to": 9.13, "loop": true}],
		"lie_down": ["cmu/113_08", {"from": 0.6, "to": 6.4}],
		"cheer": ["m2m/cheer-two-arms"], "fist_pump": ["m2m/victory-fist-pump"], "wave": ["m2m/greeting"],
		"comlink": ["m2m/idle-talkingphone", {"loop": true, "ease": 0.0}], "kneel": ["m2m/kneel"], "sad_floor": ["m2m/sit-ground-crying", {"loop": true, "ease": 0.0}],
		"drumming": ["m2m/drumming", {"loop": true, "ease": 0.25}], "dance": ["m2m/dance-arm-pump", {"loop": true, "ease": 0.0}],
		"jumping_jacks": ["m2m/jumping-jacks", {"loop": true, "ease": 0.0}], "burpees": ["m2m/burpee", {"loop": true, "ease": 0.0}],
		"drunk_walk": ["m2m/drunk-walk", {"loop": true, "ease": 0.0, "treads": true}], "pad_walk": ["m2m/texting-walk", {"loop": true, "ease": 0.0, "treads": true}], "push_crate": ["m2m/push", {"loop": true, "ease": 0.0, "treads": true}],
		"lift_box": ["cmu/115_06", {"from": 0.3, "to": 2.2, "hands": "fist"}],
	},
	# Getting aboard a gunship or a shuttle (the cutscenes): some step up, some
	# jump. All of it is recordings of real people: a man waving traffic through, a
	# step up onto a stool in his stride, a running leap, and men who walk, stop
	# and turn about.
	"board": {
		"wave_on": ["cmu/13_26", {"from": 5.0, "to": 9.6, "mirror": true, "root": true, "hands": ["flat", "relax"]}],
		"wave_more": ["cmu/13_26", {"from": 12.4, "to": 14.45, "mirror": true, "root": true, "hands": ["flat", "relax"]}],
		"step_up": ["cmu/15_02a", {"from": 0.9, "to": 2.85, "root": true, "made": "heave_knee"}],
		"step_up_2": ["cmu/15_02b", {"from": 0.8, "to": 2.85, "root": true, "mirror": true, "made": "heave_swing"}],
		"climb_up": ["cmu/40_06a", {"from": 0.9, "to": 2.9, "root": true}],
		"leap": ["cmu/49_05", {"from": 0.0, "to": 1.3, "root": true, "top": "loco/sprint_forward", "sway": 0.6}],
		"leap_2": ["cmu/49_04", {"from": 0.85, "to": 2.05, "root": true, "top": "loco/sprint_forward", "sway": 0.6}],
		"about_left": ["cmu/36_02", {"from": 9.7, "to": 12.4, "root": true, "made": "easy_about"}],
		"about_right": ["cmu/36_02", {"from": 14.6, "to": 17.25, "root": true, "made": "easy_about"}],
		"turn_left": ["cmu/69_17", {"from": 2.4, "to": 3.85, "root": true, "made": "easy_turn"}],
		"turn_right": ["cmu/69_18", {"from": 3.95, "to": 5.45, "root": true, "made": "easy_turn"}],
		"leap_in": ["cmu/91_51", {"from": 1.0, "to": 3.0, "root": true, "made": "leap_in"}], "land_in": ["cmu/91_51", {"from": 2.1, "to": 3.1, "root": true, "made": "land_in"}],
		"run_off": ["cmu/104_54", {"from": 0.5, "to": 1.47, "root": true, "made": "run_off"}], "run_off_low": ["cmu/104_54", {"from": 0.5, "to": 1.47, "root": true, "made": "run_off_low"}],
		"direct_on": ["own/direct_on", {"loop": true}], "direct_bare": ["own/direct_bare", {"loop": true}], "direct_off": ["own/direct_off"], "direct_off_low": ["own/direct_off_low"],
		"handle_take": ["own/handle_take"], "handle_hold": ["own/handle_hold", {"loop": true}], "press_hatch": ["own/press_hatch"], "helmet_seat": ["own/helmet_seat"],
		"knee_signal": ["own/knee_signal"], "rise_go": ["own/rise_go"], "rise_low": ["own/rise_low"], "rise_comms": ["own/rise_comms"],
	},
	# Boarding the attack shuttle, the ride in her and out of her again.
	"shuttle": {
		"seat_over": ["own/seat_over"], "seat_watch": ["own/seat_watch", {"loop": true}],
		"handle_up": ["own/handle_up"], "helmet_on": ["own/helmet_on"], "comm_press": ["own/comm_press"],
		"rack_grab": ["own/rack_grab"], "check_rifle": ["own/check_rifle"], "check_walk": ["own/check_walk"], "walk_rifle": ["own/walk_rifle", {"loop": true}],
		"pilot_idle": ["own/pilot_idle", {"loop": true}], "pilot_switches": ["own/pilot_switches"], "pilot_press": ["own/pilot_press"], "pilot_go": ["own/pilot_go"],
		"walk_to_run": ["own/walk_to_run"], "run_to_knee": ["own/run_to_knee"],
	},
	# Every other gun than the carbine off the hangar's rack (tools/bake_guns.gd).
	"guns": {
		"grab_dc15a": ["gun/grab_dc15a"], "grab_z6": ["gun/grab_z6"], "grab_twin": ["gun/grab_twin"], "grab_rps6": ["gun/grab_rps6"],
	},
	# The people on the title's hologram, each on his own with nothing round
	# him (scripts/title_holo.gd).
	"title": {
		"salute": ["own/salute_at_ease"], "salute_hips": ["own/salute_hips"], "salute_idle": ["own/salute_idle"],
		"comms": ["own/comms_at_ease"], "guard": ["own/guard", {"loop": true}], "shoulder": ["own/shoulder", {"loop": true}],
	},
	# The briefing in the hangar (scripts/cine/cine_brief.gd), everybody in it.
	"brief_minks": {
		"ring": ["brief_minks/ring", {"loop": true}], "points": ["brief_minks/points"], "fist": ["brief_minks/fist"], "folds": ["brief_minks/folds"],
		"orders": ["brief_minks/orders"], "hears": ["brief_minks/hears"], "answers": ["brief_minks/answers"],
	},
	"brief_you": {
		"ring": ["brief_you/ring", {"loop": true}], "listens": ["brief_you/listens"], "steps": ["brief_you/steps"], "tells": ["brief_you/tells"],
		"watches": ["brief_you/watches"], "vows": ["brief_you/vows"], "sees_off": ["brief_you/sees_off"], "boards": ["brief_you/boards"],
	},
	"brief_one": {
		"listens": ["brief_one/listens", {"loop": true}], "turns": ["brief_one/turns"], "moves_out": ["brief_one/moves_out"],
		"stands": ["brief_one/stands", {"loop": true}], "goes": ["brief_one/goes"], "follows": ["brief_one/follows"],
		"sees": ["brief_one/sees"], "sees_too": ["brief_one/sees_too"], "comes_up": ["brief_one/comes_up"],
	},
	"brief_two": {
		"listens": ["brief_two/listens", {"loop": true}], "hears": ["brief_two/hears"], "asks": ["brief_two/asks"], "boards": ["brief_two/boards"],
		"guards": ["brief_two/guards", {"loop": true}], "guards_low": ["brief_two/guards_low", {"loop": true}], "listens_low": ["brief_two/listens_low", {"loop": true}], "waits_l": ["brief_two/waits_l", {"loop": true}], "waits_r": ["brief_two/waits_r", {"loop": true}],
		"waits_c": ["brief_two/waits_c", {"loop": true}], "waits_e": ["brief_two/waits_e", {"loop": true}],
		"backs_l": ["brief_two/backs_l"], "backs_r": ["brief_two/backs_r"], "leans_in": ["brief_two/leans_in"], "shoulder": ["brief_two/shoulder", {"loop": true}],
		"c1_out": ["brief_two/c1_out"], "r1_out": ["brief_two/r1_out"], "runner_a": ["brief_two/runner_a"], "runner_b": ["brief_two/runner_b"], "runner_c": ["brief_two/runner_c"],
	},
	# Ways of running, each off another person, so that they're not all running
	# the same. RUNS in scripts/crew/crew_life.gd says who has which.
	"run": {
		"neat": ["poser/35_20", {"from": 0.43, "to": 1.17, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"neat_gun": ["poser/35_20", {"from": 0.43, "to": 1.17, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/run_forward", "sway": 0.5}],
		"steady": ["poser/09_04", {"from": 0.23, "to": 0.95, "ease": 0.20, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"steady_gun": ["poser/09_04", {"from": 0.23, "to": 0.95, "ease": 0.20, "loop": true, "go": true, "lands": true, "carry": "shuttle/walk_rifle"}],
		"long": ["poser/104_04", {"from": 0.20, "to": 1.00, "ease": 0.17, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"long_gun": ["poser/104_04", {"from": 0.20, "to": 1.00, "ease": 0.17, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.5}],
		"easy": ["poser/104_06", {"from": 1.72, "to": 2.55, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"easy_gun": ["poser/104_06", {"from": 1.72, "to": 2.55, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "shuttle/walk_rifle"}],
		"spring": ["poser/104_09", {"from": 0.13, "to": 0.96, "ease": 0.10, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"spring_gun": ["poser/104_09", {"from": 0.13, "to": 0.96, "ease": 0.10, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.6}],
		"light": ["poser/02_03", {"from": 0.43, "to": 1.22, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"light_gun": ["poser/02_03", {"from": 0.43, "to": 1.22, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/idle", "sway": 0.7}],
		"lumber": ["poser/104_29", {"from": 1.13, "to": 1.99, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"lumber_gun": ["poser/104_29", {"from": 1.13, "to": 1.99, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "shuttle/walk_rifle"}],
		"low": ["poser/16_56", {"from": 0.66, "to": 1.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"low_gun": ["poser/16_56", {"from": 0.66, "to": 1.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/run_forward", "sway": 0.5}],
		"dash": ["poser/127_04", {"from": 2.99, "to": 3.63, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"dash_gun": ["poser/127_04", {"from": 2.99, "to": 3.63, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.8}],
		"pump": ["poser/104_53", {"from": 1.73, "to": 2.37, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"pump_gun": ["poser/104_53", {"from": 1.73, "to": 2.37, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.6}],
		"tight": ["poser/16_36", {"from": 0.30, "to": 1.06, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"tight_gun": ["poser/16_36", {"from": 0.30, "to": 1.06, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "shuttle/walk_rifle"}],
		"wary": ["poser/16_35", {"from": 0.17, "to": 0.96, "ease": 0.14, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"wary_gun": ["poser/16_35", {"from": 0.17, "to": 0.96, "ease": 0.14, "loop": true, "go": true, "lands": true, "carry": "loco/run_forward", "sway": 0.4}],
		"loose": ["poser/103_07", {"from": 0.82, "to": 1.38, "ease": 0.25, "loop": true, "go": true, "lands": true}],
		"loose_gun": ["poser/103_07", {"from": 0.82, "to": 1.38, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.5}],
		"roll": ["poser/108_04", {"from": 0.59, "to": 1.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"roll_gun": ["poser/108_04", {"from": 0.59, "to": 1.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.6}],
		"jog": ["poser/108_12", {"from": 0.16, "to": 0.89, "ease": 0.13, "loop": true, "go": true, "lands": true}],
		"jog_gun": ["poser/108_12", {"from": 0.16, "to": 0.89, "ease": 0.13, "loop": true, "go": true, "lands": true, "carry": "loco/idle", "sway": 0.7}],
		"across": ["poser/38_03", {"from": 0.66, "to": 1.40, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"across_gun": ["poser/38_03", {"from": 0.66, "to": 1.40, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "shuttle/walk_rifle"}],
		"hurry": ["poser/142_14", {"from": 5.27, "to": 5.90, "ease": 0.25, "loop": true, "go": true, "lands": true}],
		"hurry_gun": ["poser/142_14", {"from": 5.27, "to": 5.90, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/idle", "sway": 0.7}],
		"stiff": ["poser/143_32", {"from": 4.72, "to": 5.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"stiff_gun": ["poser/143_32", {"from": 4.72, "to": 5.28, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/idle", "sway": 0.6}],
		"eager": ["poser/49_04", {"from": 0.27, "to": 0.93, "ease": 0.24, "loop": true, "go": true, "lands": true}],
		"eager_gun": ["poser/49_04", {"from": 0.27, "to": 0.93, "ease": 0.24, "loop": true, "go": true, "lands": true, "carry": "loco/run_forward", "sway": 0.6}],
		"drive": ["poser/128_02", {"from": 0.60, "to": 1.20, "ease": 0.25, "loop": true, "go": true, "lands": true, "hands": "fist"}],
		"drive_gun": ["poser/128_02", {"from": 0.60, "to": 1.20, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/sprint_forward", "sway": 0.6}],
		"brake": ["poser/104_56", {"from": 0.63, "to": 1.22, "ease": 0.25, "loop": true, "go": true, "lands": true}],
		"brake_gun": ["poser/104_56", {"from": 0.63, "to": 1.22, "ease": 0.25, "loop": true, "go": true, "lands": true, "carry": "loco/idle", "sway": 0.8}],
	},
	# Ways of walking, off real people.
	"stride": {
		"easy": ["cmu/104_19", {"from": 2.97, "to": 4.17, "loop": true, "go": true}],
		"plain": ["cmu/136_21", {"from": 0.9, "to": 2.1, "loop": true, "go": true}],
		"slow": ["cmu/104_35", {"from": 4.13, "to": 5.7, "loop": true, "go": true}],
		"stern": ["cmu/104_28", {"from": 1.83, "to": 2.77, "loop": true, "go": true}],
		"swagger": ["cmu/132_42", {"from": 2.77, "to": 4.27, "loop": true, "go": true}],
		"cool": ["cmu/91_23", {"from": 6.1, "to": 7.47, "loop": true, "go": true}],
		"macho": ["cmu/91_33", {"from": 14.07, "to": 15.73, "loop": true, "go": true}],
		"big": ["cmu/137_42", {"from": 9.07, "to": 10.93, "loop": true, "go": true}],
		"carrying": ["cmu/113_26", {"from": 6.47, "to": 7.73, "loop": true, "go": true, "hands": "fist"}],
	},
}

const POSER := {
	"hip": ["Pelvis"], "abdomen_half": ["Spine"], "abdomen": ["Spine1"], "chest_half": ["Spine2"], "chest": ["Spine4"], "neck": ["Neck1"], "head": ["Head1"],
	"lCollar": ["L_Clavicle"], "lShldr": ["L_UpperArm"], "lForeArm": ["L_Forearm"], "lHand": ["L_Hand"],
	"rCollar": ["R_Clavicle"], "rShldr": ["R_UpperArm"], "rForeArm": ["R_Forearm"], "rHand": ["R_Hand"],
	"lThigh": ["L_Thigh"], "lShin": ["L_Calf"], "lFoot": ["L_Foot"], "lToe": ["L_Toe0"],
	"rThigh": ["R_Thigh"], "rShin": ["R_Calf"], "rFoot": ["R_Foot"], "rToe": ["R_Toe0"],
}
## What a Poser skeleton hasn't got: name, the bone it's part of the way to,
## the one it goes on from, how far. (Its back bends in two places, the
## clone's in four; its toes are laid flat in `_toes`.)
const BETWEEN := [["abdomen_half", "abdomen", "hip", 0.5], ["chest_half", "chest", "abdomen", 0.5], ["lToe", "lFoot", "lFoot", 0.0], ["rToe", "rFoot", "rFoot", 0.0]]
const M2M := {
	"pelvis": ["Pelvis"], "spine_01": ["Spine"], "spine_02": ["Spine1"], "spine_03": ["Spine2", "Spine4"], "neck_01": ["Neck1"], "head": ["Head1"],
	"clavicle_l": ["L_Clavicle"], "upperarm_l": ["L_UpperArm"], "lowerarm_l": ["L_Forearm"], "hand_l": ["L_Hand"],
	"clavicle_r": ["R_Clavicle"], "upperarm_r": ["R_UpperArm"], "lowerarm_r": ["R_Forearm"], "hand_r": ["R_Hand"],
	"thigh_l": ["L_Thigh"], "calf_l": ["L_Calf"], "foot_l": ["L_Foot"], "ball_l": ["L_Toe0"],
	"thigh_r": ["R_Thigh"], "calf_r": ["R_Calf"], "foot_r": ["R_Foot"], "ball_r": ["R_Toe0"],
}
const CMU := {
	"Hips": ["Pelvis"], "LowerBack": ["Spine"], "Spine": ["Spine1"], "Spine1": ["Spine2", "Spine4"], "Neck1": ["Neck1"], "Head": ["Head1"],
	"LeftShoulder": ["L_Clavicle"], "LeftArm": ["L_UpperArm"], "LeftForeArm": ["L_Forearm"], "LeftHand": ["L_Hand"],
	"RightShoulder": ["R_Clavicle"], "RightArm": ["R_UpperArm"], "RightForeArm": ["R_Forearm"], "RightHand": ["R_Hand"],
	"LeftUpLeg": ["L_Thigh"], "LeftLeg": ["L_Calf"], "LeftFoot": ["L_Foot"], "LeftToeBase": ["L_Toe0"],
	"RightUpLeg": ["R_Thigh"], "RightLeg": ["R_Calf"], "RightFoot": ["R_Foot"], "RightToeBase": ["R_Toe0"],
}
## Limbs whose rest is laid along the source's: bone -> the joint it points at.
const LIMBS := {"UpperArm": "Forearm", "Forearm": "Hand", "Thigh": "Calf", "Calf": "Foot"}
## How thick he is at each joint, so that whatever he lies, sits or kneels on
## rests on the floor and not in it (metres; feet stand as they do at rest).
const THICK := {"Pelvis": 0.13, "Spine2": 0.15, "Head1": 0.1, "L_Hand": 0.04, "R_Hand": 0.04, "L_Calf": 0.07, "R_Calf": 0.07,
	"L_Forearm": 0.06, "R_Forearm": 0.06, "L_UpperArm": 0.09, "R_UpperArm": 0.09}
const PALM := 0.021                              # from the bone of a hand to the palm of the glove
const LOWER := ["Pelvis", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "L_Foot", "R_Foot", "L_Toe0", "R_Toe0"]

var _sk: Skeleton3D          # the clone's T-pose
var _x: Transform3D          # his skeleton's place in the world
var _rest_w: Array[Quaternion] = []
var _parent := PackedInt32Array()
var _front: Vector3
var _libs := {}
var _fingers := {}           # "relax"/"fist" -> {bone index: local turn}


## A source clip: its reference pose and every frame, in world space.
class Src:
	var names: PackedStringArray
	var parent := PackedInt32Array()
	var length := 0.0
	var ref_rot: Array[Quaternion] = []
	var ref_pos: PackedVector3Array
	var rot := []                       # frame -> Array[Quaternion]
	var hips: PackedVector3Array
	var map: Dictionary

	func find(n: String) -> int:
		return names.find(n)


func _init() -> void:
	var tn: Node = (load(TPOSE) as PackedScene).instantiate()
	_sk = tn.find_children("*", "Skeleton3D", true, false)[0]
	var cur: Node = _sk
	while cur != null:
		if cur is Node3D:
			_x = (cur as Node3D).transform * _x
		cur = cur.get_parent()
	for i in _sk.get_bone_count():
		_parent.append(_sk.get_bone_parent(i))
		_rest_w.append((_x.basis.orthonormalized() * _sk.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion())
	_front = -_frame(_at(VB + "Pelvis"), _at(VB + "Head1"), _at(VB + "L_UpperArm"), _at(VB + "R_UpperArm")).z
	_fingers = {"relax": _finger_pose("gest/idle_neutral"), "fist": _finger_pose("hurt/walk"), "hold": _finger_pose("shuttle/walk_rifle")}
	var open := _flat("L_")
	open.merge(_flat("R_"))
	_fingers["flat"] = open
	var args := OS.get_cmdline_user_args()
	for lib in LIBS:
		if args.is_empty() or args.has(lib):
			_bake_lib(lib)
	tn.free()
	quit()


func _at(bone: String) -> Vector3:
	return _x * _sk.get_bone_global_rest(_sk.find_bone(bone)).origin


## x from his left shoulder to his right, y up his spine, z behind him.
static func _frame(hips: Vector3, head: Vector3, l: Vector3, r: Vector3) -> Basis:
	var up := (head - hips).normalized()
	var across := r - l
	across = (across - up * across.dot(up)).normalized()
	return Basis(across, up, across.cross(up)).orthonormalized()


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a.normalized(), b.normalized())


# --- The sources ------------------------------------------------------------

func _open(file: String) -> Src:
	if file.begins_with("cmu/") or file.begins_with("poser/"):
		return _open_bvh(SRC + file + ".bvh")
	var all: Src = null
	for part in file.trim_prefix("m2m/").split("+"):
		var s := _open_glb(SRC + "m2m/" + part.get_slice(":", 0) + ".glb")
		if s != null and part.contains(":"):
			s.length = float(part.get_slice(":", 1))
			s.rot = s.rot.slice(0, int(s.length * FPS) + 1)
			s.hips = s.hips.slice(0, int(s.length * FPS) + 1)
		if all == null or s == null:
			all = s
			continue
		all.rot.append_array(s.rot.slice(1))
		all.hips.append_array(s.hips.slice(1))
		all.length += s.length
	return all


func _open_glb(path: String) -> Src:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("missing " + path)
		return null
	f.seek(12)
	var n := f.get_32()
	f.get_32()
	var js: Dictionary = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	var bin_len := f.get_32()
	f.get_32()
	var bin := f.get_buffer(bin_len)
	var read := func(i: int) -> PackedFloat32Array:
		var a: Dictionary = js.accessors[i]
		var bv: Dictionary = js.bufferViews[a.bufferView]
		var width: int = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a.type]
		var short := int(a.componentType) == 5122
		var stride := int(bv.get("byteStride", width * (2 if short else 4)))
		var at := int(bv.get("byteOffset", 0)) + int(a.get("byteOffset", 0))
		var out := PackedFloat32Array()
		for k in int(a.count):
			for c in width:
				var p := at + k * stride + c * (2 if short else 4)
				out.append(maxf(bin.decode_s16(p) / 32767.0, -1.0) if short else bin.decode_float(p))
		return out
	var s := Src.new()
	s.map = _m2m_map()
	# The nodes, parents first.
	var up := {}
	for i in js.nodes.size():
		for c in js.nodes[i].get("children", []):
			up[int(c)] = i
	var order := []
	var add := func(i: int, again: Callable) -> void:
		if order.has(i):
			return
		if up.has(i):
			again.call(up[i], again)
		order.append(i)
	for i in js.nodes.size():
		add.call(i, add)
	var rest_q: Array[Quaternion] = []
	var rest_p := PackedVector3Array()
	for i in order:
		var nd: Dictionary = js.nodes[i]
		s.names.append(String(nd.get("name", "")))
		s.parent.append(order.find(up[i]) if up.has(i) else -1)
		var r: Array = nd.get("rotation", [0, 0, 0, 1])
		var t: Array = nd.get("translation", [0, 0, 0])
		rest_q.append(Quaternion(r[0], r[1], r[2], r[3]).normalized())
		rest_p.append(Vector3(t[0], t[1], t[2]))
	var turn := {}
	var move := {}
	var an: Dictionary = js.animations[0]
	for ch in an.channels:
		var smp: Dictionary = an.samplers[ch.sampler]
		var at := order.find(int(ch.target.node))
		if ch.target.path == "rotation":
			turn[at] = [read.call(int(smp.input)), read.call(int(smp.output))]
		elif ch.target.path == "translation":
			move[at] = [read.call(int(smp.input)), read.call(int(smp.output))]
		if ch.target.path in ["rotation", "translation"]:
			var times: PackedFloat32Array = read.call(int(smp.input))
			s.length = maxf(s.length, times[-1])
	var pose := func(time: float, moving: bool) -> Array:
		var q: Array[Quaternion] = []
		var p := PackedVector3Array()
		for i in order.size():
			var lq := rest_q[i]
			var lp := rest_p[i]
			if moving and turn.has(i):
				var k := _key(turn[i][0], time)
				var v: PackedFloat32Array = turn[i][1]
				var a := Quaternion(v[k[0] * 4], v[k[0] * 4 + 1], v[k[0] * 4 + 2], v[k[0] * 4 + 3]).normalized()
				lq = a.slerp(Quaternion(v[k[1] * 4], v[k[1] * 4 + 1], v[k[1] * 4 + 2], v[k[1] * 4 + 3]).normalized(), k[2])
			if moving and move.has(i):
				var k := _key(move[i][0], time)
				var v: PackedFloat32Array = move[i][1]
				lp = Vector3(v[k[0] * 3], v[k[0] * 3 + 1], v[k[0] * 3 + 2]).lerp(Vector3(v[k[1] * 3], v[k[1] * 3 + 1], v[k[1] * 3 + 2]), k[2])
			var u := s.parent[i]
			q.append((q[u] * lq).normalized() if u != -1 else lq)
			p.append(p[u] + q[u] * lp if u != -1 else lp)
		return [q, p]
	var ref: Array = pose.call(0.0, false)
	s.ref_rot = ref[0]
	s.ref_pos = ref[1]
	var hips := s.find("pelvis")
	for fr in int(round(s.length * FPS)) + 1:
		var now: Array = pose.call(minf(fr / FPS, s.length), true)
		s.rot.append(now[0])
		s.hips.append(now[1][hips])
	return s


static func _key(times: PackedFloat32Array, t: float) -> Array:
	var i := times.bsearch(t)
	if i >= times.size():
		return [times.size() - 1, times.size() - 1, 0.0]
	if i == 0 or times[i] == t:
		return [i, i, 0.0]
	return [i - 1, i, (t - times[i - 1]) / (times[i] - times[i - 1])]


static func _m2m_map() -> Dictionary:
	var m := M2M.duplicate()
	var fingers := ["thumb", "index", "middle", "ring", "pinky"]
	for side in ["l", "r"]:
		for f in 5:
			for k in 3:
				m["%s_0%d_%s" % [fingers[f], k + 1, side]] = ["%s_Finger%d%s" % [side.to_upper(), f, "" if k == 0 else str(k)]]
	return m


func _open_bvh(path: String) -> Src:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		push_error("missing " + path)
		return null
	var s := Src.new()
	var poser := path.contains("/poser/")
	s.map = POSER if poser else CMU
	var off := PackedVector3Array()
	var order: Array[PackedStringArray] = []
	var stack := []
	var cur := -1
	var head := text.substr(0, text.find("MOTION"))
	for line in head.split("\n"):
		var w := line.strip_edges().split(" ", false)
		if w.is_empty():
			continue
		match w[0]:
			"ROOT", "JOINT":
				s.names.append(w[1])
				s.parent.append(stack[-1] if not stack.is_empty() else -1)
				off.append(Vector3.ZERO)
				order.append(PackedStringArray())
				cur = s.names.size() - 1
			"End":
				cur = -2
			"{":
				stack.append(cur)
			"}":
				stack.pop_back()
			"OFFSET":
				if stack[-1] >= 0:
					off[stack[-1]] = Vector3(float(w[1]), float(w[2]), float(w[3]))
			"CHANNELS":
				order[stack[-1]] = w.slice(2)
	var body := text.substr(text.find("MOTION")).split("\n", false)
	var step := float(body[2].get_slice(":", 1))
	var frames := body.size() - 3
	s.length = (frames - 2) * step          # the first one is the T-pose
	var pose := func(line: Variant) -> Array:
		var v: PackedFloat64Array = line if line is PackedFloat64Array else (line as String).split_floats(" ", false)
		var q: Array[Quaternion] = []
		var p := PackedVector3Array()
		var c := 0
		for i in s.names.size():
			var lb := Basis.IDENTITY
			var lp := off[i]
			for ch in order[i]:
				var axis: int = "XYZ".find(ch[0])
				if ch.ends_with("position"):
					lp[axis] += v[c]
				else:
					lb *= Basis([Vector3.RIGHT, Vector3.UP, Vector3.BACK][axis], deg_to_rad(v[c]))
				c += 1
			var u := s.parent[i]
			var lq := lb.get_rotation_quaternion()
			q.append((q[u] * lq).normalized() if u != -1 else lq)
			p.append(p[u] + q[u] * lp if u != -1 else lp)
		return [q, p]
	var ref: Array = pose.call(body[3].strip_edges())
	s.ref_rot = ref[0]
	s.ref_pos = ref[1]
	if poser:
		_open_poser(s, pose, order, body, step, frames)
		return s
	for fr in int(s.length * FPS) + 1:
		var now: Array = pose.call(body[4 + mini(int(round(fr / FPS / step)), frames - 2)].strip_edges())
		s.rot.append(now[0])
		s.hips.append(now[1][0])
	return s


## The frames of one of those: 30 a second, though not quite (0.0331 s), so
## what falls between two of them is worked out; and the bones it hasn't got.
func _open_poser(s: Src, pose: Callable, order: Array[PackedStringArray], body: PackedStringArray, step: float, frames: int) -> void:
	var rows := []
	for f in range(1, frames):
		rows.append(body[3 + f].strip_edges().split_floats(" ", false))
	_mend_feet(s, order, rows)
	var all := []
	for f in rows.size():
		var now: Array = pose.call(rows[f])
		var q: Array[Quaternion] = now[0]
		for e in BETWEEN:
			q.append(q[s.find(e[2])].slerp(q[s.find(e[1])], e[3]))
		all.append([q, now[1][0]])
	for e in BETWEEN:
		var i := s.find(e[1])
		s.names.append(e[0])
		s.parent.append(i)
		s.ref_rot.append(s.ref_rot[i])
		s.ref_pos.append(s.ref_pos[i])
	for fr in int(s.length * FPS) + 1:
		var u := fr / FPS / step
		var a: Array = all[mini(int(u), all.size() - 1)]
		var b: Array = all[mini(int(u) + 1, all.size() - 1)]
		var q: Array[Quaternion] = []
		for i in (a[0] as Array).size():
			q.append((a[0][i] as Quaternion).slerp(b[0][i], u - floorf(u)))
		s.rot.append(q)
		s.hips.append((a[1] as Vector3).lerp(b[1], u - floorf(u)))


## Where a heel kicks up past a right angle, that conversion has the shin turn
## over: the knee reads half a turn less what it is, and the foot half a turn
## round. The knee is put right again; what the shin and the foot do besides
## goes from the frame before to the frame after.
func _mend_feet(s: Src, order: Array[PackedStringArray], rows: Array) -> void:
	var at := {}
	var c := 0
	for i in order.size():
		at[s.names[i]] = c
		c += order[i].size()
	for side in ["l", "r"]:
		var shin: int = at[side + "Shin"]
		var foot: int = at[side + "Foot"]
		var bad := []
		var over := []
		for r in rows:
			var twist := maxf(absf(r[shin + 1]), absf(r[shin + 2]))
			bad.append(twist > 9.0 or absf(r[foot]) > 60.0 or absf(r[foot + 1]) > 24.0 or absf(r[foot + 2]) > 20.0)
			over.append(twist > 90.0 or absf(r[foot]) > 90.0)
		for f in rows.size():
			if not bad[f]:
				continue
			var a := f
			while a > 0 and bad[a]:
				a -= 1
			var b := f
			while b < rows.size() - 1 and bad[b]:
				b += 1
			var u := smoothstep(0.0, 1.0, float(f - a) / maxf(b - a, 1.0))
			if bad[a]:
				u = 1.0
			elif bad[b]:
				u = 0.0
			for k in [shin + 1, shin + 2, foot, foot + 1, foot + 2]:
				rows[f][k] = lerpf(rows[a][k], rows[b][k], u)
			if over[f]:
				rows[f][shin] = 180.0 - rows[f][shin]


# --- Onto the clone ---------------------------------------------------------

## Whose moves are worked out by hand, and where.
const MADE := {"own": "res://tools/bake_moves.gd", "gun": "res://tools/bake_guns.gd", "brief_minks": "res://tools/bake_brief_minks.gd",
	"brief_you": "res://tools/bake_brief_you.gd", "brief_one": "res://tools/bake_brief_one.gd", "brief_two": "res://tools/bake_brief_two.gd"}


func _bake(e: Array) -> Animation:
	var opt: Dictionary = e[1] if e.size() > 1 else {}
	if e[0] == "own/salute":
		return _write(_salute(), false, 0.0)
	var by := String(e[0]).get_slice("/", 0)
	if MADE.has(by):
		var moves = load(MADE[by]).new(self)
		if not moves.has_method(String(e[0]).get_slice("/", 1)):
			print("nobody has made %s" % e[0])
			return null
		var made := _write(moves.call(String(e[0]).get_slice("/", 1)), opt.get("loop", false), 0.0)
		for note in moves.notes:
			made.set_meta(note, moves.notes[note])
		return made
	var s := _open(e[0])
	if s == null:
		return null
	var bone_of := {}            # clone bone -> source bone
	for nm in s.map:
		for vb in s.map[nm]:
			var i := _sk.find_bone(VB + vb)
			if i != -1 and s.find(nm) != -1:
				bone_of[i] = s.find(nm)
	var src_of := func(vb: String) -> int: return bone_of[_sk.find_bone(VB + vb)]
	var at := func(vb: String) -> Vector3: return s.ref_pos[src_of.call(vb)]
	# Left and right changed over (see "mirror"): each of his bones takes what
	# the one across from it did, seen in a mirror that stands along his spine.
	var mirror: bool = opt.get("mirror", false)
	var across := (_at(VB + "L_UpperArm") - _at(VB + "R_UpperArm"))
	across.y = 0.0
	across = across.normalized()
	var bone_from := {}          # clone bone -> the source bone it takes its turn from
	for i in bone_of:
		var nm := _sk.get_bone_name(i).trim_prefix(VB)
		var other := _sk.find_bone(VB + ("R_" + nm.substr(2) if nm.begins_with("L_") else "L_" + nm.substr(2) if nm.begins_with("R_") else nm))
		bone_from[i] = bone_of[other] if mirror and bone_of.has(other) else bone_of[i]
	var flip_v := func(v: Vector3) -> Vector3: return v - 2.0 * v.dot(across) * across if mirror else v
	var flip_q := func(q: Quaternion) -> Quaternion:
		if not mirror:
			return q
		var v := Vector3(q.x, q.y, q.z)
		v = 2.0 * v.dot(across) * across - v
		return Quaternion(v.x, v.y, v.z, q.w)
	# Line the two T-poses up.
	var f_src := _frame(at.call("Pelvis"), at.call("Head1"), at.call("L_UpperArm"), at.call("R_UpperArm"))
	var f_tgt := _frame(_at(VB + "Pelvis"), _at(VB + "Head1"), _at(VB + "L_UpperArm"), _at(VB + "R_UpperArm"))
	var align := (f_tgt * f_src.inverse()).get_rotation_quaternion()
	align = _arc(align * Vector3.UP, Vector3.UP) * align
	# His own rest, arms and legs laid along the source's.
	var rest := _rest_w.duplicate()
	for side in ["L_", "R_"]:
		var arm := Quaternion.IDENTITY
		for limb in LIMBS:
			var i := _sk.find_bone(VB + side + limb)
			var mine: Vector3 = _at(VB + side + LIMBS[limb]) - _at(VB + side + limb)
			var from_side: String = ("R_" if side == "L_" else "L_") if mirror else side
			var his: Vector3 = flip_v.call(align * (at.call(from_side + LIMBS[limb]) - at.call(from_side + limb)))
			var arc := _arc(mine, his)
			rest[i] = arc * _rest_w[i]
			if limb == "Forearm":
				arm = arc
		for i in _sk.get_bone_count():
			var nm := _sk.get_bone_name(i)
			if nm == VB + side + "Hand" or nm.begins_with(VB + side + "Finger"):
				rest[i] = arm * _rest_w[i]
	# Every frame of it, turned to face ahead.
	var from := int(round(float(opt.get("from", 0.0)) * FPS))
	var to := int(round(float(opt.get("to", 0.0)) * FPS))
	if to == 0 or to > s.rot.size() - 1:
		to = s.rot.size() - 1
	var hips_i: int = src_of.call("Pelvis")
	var heading := func(f: int) -> float:
		var d: Vector3 = (flip_q.call(align * ((s.rot[f][hips_i] as Quaternion) * s.ref_rot[hips_i].inverse()) * align.inverse()) as Quaternion) * _front
		return atan2(d.x, d.z)
	var want := atan2(_front.x, _front.z)
	var ahead: float = heading.call(to if String(opt.get("face", "start")) == "end" else from)
	if String(opt.get("face", "start")) == "mean" or opt.get("go", false):
		var sum := Vector2.ZERO
		for f in range(from, to + 1):
			sum += Vector2.from_angle(heading.call(f))
		ahead = sum.angle()
	if opt.get("lands", false):
		# (the way he runs, not the way his hips look: his boots go back straight under him)
		var way: Vector3 = flip_v.call(align * (s.hips[to] - s.hips[from]))
		ahead = atan2(way.x, way.z)
	var yaw := Quaternion(Vector3.UP, want - ahead + deg_to_rad(float(opt.get("turn", 0.0))))
	var pel := _sk.find_bone(VB + "Pelvis")
	var k: float = (_at(VB + "L_Thigh").y - _at(VB + "L_Foot").y) / ((at.call("L_Thigh") as Vector3).distance_to(at.call("L_Calf")) + (at.call("L_Calf") as Vector3).distance_to(at.call("L_Foot")))
	var tr := _x.basis.orthonormalized().get_rotation_quaternion()
	var hands = opt.get("hands", "relax")
	if hands is String:
		hands = [hands, hands]
	var pose := func(f: int) -> Dictionary:
		var out := {}
		var glob: Array[Quaternion] = []
		for i in _sk.get_bone_count():
			var g: Quaternion
			var nm := _sk.get_bone_name(i)
			var u := _parent[i]
			if bone_of.has(i):
				var si: int = bone_from[i]
				var d: Quaternion = yaw * (flip_q.call(align * (s.rot[f][si] as Quaternion) * s.ref_rot[si].inverse() * align.inverse()) as Quaternion)
				g = tr.inverse() * (d * rest[i])
			else:
				var l := _sk.get_bone_rest(i).basis.get_rotation_quaternion()
				if nm.contains("_Finger"):
					l = _fingers[hands[0] if nm.begins_with(VB + "L_") else hands[1]].get(i, l)
				g = (glob[u] if u != -1 else Quaternion.IDENTITY) * l
			g = g.normalized()
			glob.append(g)
			out[i] = ((glob[u].inverse() if u != -1 else Quaternion.IDENTITY) * g).normalized()
		out[-1] = yaw * (flip_v.call(align * s.hips[f]) as Vector3) * k
		return out
	if opt.has("over"):
		return _write(_laid_over(s, bone_of, yaw * align, hips_i, from, to, k, _clip(opt.over), float(opt.get("more", 1.0))), false, 0.0)
	var poses := []
	for f in range(from, to + 1):
		poses.append(pose.call(f))
	# The way he goes, out of it.
	var first: Vector3 = poses[0][-1]
	var gone: Vector3 = poses[-1][-1] - first
	gone.y = 0.0
	if opt.get("go", false):
		var mean := Vector3.ZERO
		for j in poses.size():
			poses[j][-1] -= gone * j / (poses.size() - 1)
			mean += poses[j][-1] / poses.size()
		first = mean
	# No seam: the end runs into what came before the start.
	if opt.get("loop", false):
		var n := mini(int(float(opt.get("ease", 0.3)) * FPS), poses.size() - 2)
		var lead := from - n >= 0
		for j in (n + 1 if n > 0 else 0):
			var w := smoothstep(0.0, 1.0, float(j) / n)
			var a: Dictionary = poses[poses.size() - 1 - n + j]
			var b: Dictionary = (pose.call(from - n + j) as Dictionary) if lead else poses[0]
			if lead and opt.get("go", false):
				b[-1] += gone * (n - j) / (poses.size() - 1)
			for i in a:
				a[i] = (a[i] as Vector3).lerp(b[i], w) if i is int and i == -1 else (a[i] as Quaternion).slerp(b[i], w)
		if n <= 0:
			poses.append((poses[0] as Dictionary).duplicate())      # theirs stop a frame before they are round
	if opt.has("arms"):
		var other := _clip(opt.arms)
		for j in poses.size():
			for t in other.get_track_count():
				var nm := String(other.track_get_path(t)).get_slice(":", 1).trim_prefix(VB)
				if _is_arm(nm) and other.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					poses[j][_sk.find_bone(VB + nm)] = other.rotation_track_interpolate(t, 0.0)
	if opt.has("top"):
		var other := _clip(opt.top)
		for j in poses.size():
			_take_upper(poses[j], other, fmod(j / FPS, other.length), float(opt.get("sway", 0.35)))
	if opt.has("clap"):
		for j in poses.size():
			_clap(poses[j], float(opt.clap) * j / (poses.size() - 1))
	if opt.get("still", false):
		for p in poses:
			p[-1] = Vector3(first.x, p[-1].y, first.z)
	if opt.has("legs"):
		var other := _clip(opt.legs)
		for j in poses.size():
			# A loop goes there and back through it, so that it has no seam.
			var there := j / FPS
			if opt.get("loop", false):
				there = (0.5 - 0.5 * cos(TAU * j / (poses.size() - 1))) * minf((poses.size() - 1) / FPS, other.length)
			_take_lower(poses[j], other, fmod(there, other.length))
	elif opt.get("air", false):
		var stand: Vector3 = align * s.ref_pos[hips_i] * k
		for p in poses:
			p[-1] = Vector3(p[-1].x - first.x, p[-1].y - stand.y, p[-1].z - first.z) + _at(VB + "Pelvis")
	else:
		for p in poses:
			p[-1] = Vector3(p[-1].x - first.x, p[-1].y, p[-1].z - first.z) + Vector3(_at(VB + "Pelvis").x, 0, _at(VB + "Pelvis").z)
		var low := []
		for p in poses:
			low.append(_lowest(p))
		low.sort()
		var drop: float = low[int(low.size() * 0.06)]
		for p in poses:
			p[-1].y -= drop
	if String(e[0]).begins_with("poser/"):
		for p in poses:
			_toes(p)
	var feet := PackedFloat32Array()
	if opt.get("lands", false):
		feet = _land(poses, gone.length() / _metre() / (poses.size() - 1) * FPS)
		_plant(poses, feet)
		_apart(poses, feet)
	if opt.has("carry"):
		var other := _clip(opt.carry)
		var begins := _lands_at(other)
		for j in poses.size():
			_take_upper(poses[j], other, fposmod(float(j) / (poses.size() - 1) + begins, 1.0) * other.length, float(opt.get("sway", 1.0)))
			# (some of those clips have his other hand open beside it)
			for i in _fingers.hold:
				if _sk.get_bone_name(i).begins_with(VB + "L_"):
					poses[j][i] = _fingers.hold[i]
	# Where his hips go and the way they turn, out of the clip and kept beside
	# it (see "root"). The turn is evened out over a few frames: the swing of
	# his hips as he steps stays in the clip.
	var root := PackedFloat32Array()
	if opt.get("root", false):
		var turns := PackedFloat32Array()
		for j in poses.size():
			var h: float = heading.call(from + j)
			turns.append(h if j == 0 else turns[j - 1] + angle_difference(turns[j - 1], h))
		var even := PackedFloat32Array()
		for j in poses.size():
			var sum := 0.0
			for d in range(-4, 5):
				sum += turns[clampi(j + d, 0, poses.size() - 1)]
			even.append(sum / 9.0)
		var base := Vector3(_at(VB + "Pelvis").x, 0.0, _at(VB + "Pelvis").z)
		var ahead_way := Vector3(_front.x, 0.0, _front.z).normalized()
		var left_way := Vector3.UP.cross(ahead_way)
		var above := _parent[pel]
		var over := (_sk.get_bone_global_rest(above).basis.get_rotation_quaternion() if above != -1 else Quaternion.IDENTITY)
		for j in poses.size():
			var turned := even[j] - even[0]
			var went: Vector3 = poses[j][-1] - base
			went.y = 0.0
			# (in the game's metres: this skeleton is smaller than he is there)
			root.append(went.dot(left_way) / _metre())
			root.append(went.dot(ahead_way) / _metre())
			root.append(turned)
			root.append(((poses[j][-1] as Vector3).y - (poses[0][-1] as Vector3).y) / _metre())
			var back := Quaternion(Vector3.UP, -turned)
			poses[j][-1] = back * base + Vector3(0.0, (poses[0][-1] as Vector3).y, 0.0)
			poses[j][pel] = (over.inverse() * (tr.inverse() * back * tr) * over * (poses[j][pel] as Quaternion)).normalized()
	# What a recording's man did not do, put on top of it (see "made").
	var made_notes := {}
	if opt.has("made"):
		var moves = load("res://tools/bake_moves.gd").new(self)
		moves.call(String(opt.made), poses, root)
		made_notes = moves.notes
	var a := _write(poses, opt.get("loop", false), gone.length() / maxf(poses.size() - 1, 1) * FPS if opt.get("go", false) else 0.0)
	for note in made_notes:
		a.set_meta(note, made_notes[note])
	if not root.is_empty():
		a.set_meta("root", root)
	if not feet.is_empty():
		a.set_meta("feet", feet)
		a.set_meta("speed", snappedf(gone.length() / _metre() / a.length, 0.01))      # (in the game's metres)
	if opt.get("still", false):
		a.set_meta("travel", snappedf(gone.length(), 0.01))
	if opt.get("treads", false):
		a.set_meta("speed", snappedf(_tread(poses), 0.01))
	return a


static func _is_arm(nm: String) -> bool:
	for part in ["Clavicle", "UpperArm", "Forearm", "Hand", "Finger"]:
		if nm.contains(part):
			return true
	return false


## A clip the game has, moved the way the source moves away from its first
## frame. His arms go with his chest, so whatever is in his hands stays there.
func _laid_over(s: Src, bone_of: Dictionary, turn: Quaternion, hips_i: int, from: int, to: int, k: float, base: Animation, more: float) -> Array:
	var tr := _x.basis.orthonormalized().get_rotation_quaternion()
	var pel := _sk.find_bone(VB + "Pelvis")
	var poses := []
	# Where the source stops short, he comes back to the clip by himself.
	for j in range(to - from + 1 + SETTLE):
		var f := mini(from + j, to)
		var left := 1.0 - smoothstep(0.0, 1.0, float(j - (to - from)) / SETTLE)
		var p := {-1: _at(VB + "Pelvis")}
		for i in _sk.get_bone_count():
			p[i] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
		var time := fmod(j / FPS, base.length)
		for t in base.get_track_count():
			var i := _sk.find_bone(String(base.track_get_path(t)).get_slice(":", 1))
			if i == -1:
				continue
			if base.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				p[i] = base.rotation_track_interpolate(t, time)
			elif base.track_get_type(t) == Animation.TYPE_POSITION_3D and i == pel:
				p[-1] = _x * base.position_track_interpolate(t, time)
		var was: Array[Quaternion] = []
		var now: Array[Quaternion] = []
		for i in _sk.get_bone_count():
			var u := _parent[i]
			was.append(((was[u] if u != -1 else tr) * (p[i] as Quaternion)).normalized())
			var g := was[i]
			var nm := _sk.get_bone_name(i).trim_prefix(VB)
			if bone_of.has(i) and not _is_arm(nm):
				var si: int = bone_of[i]
				var d: Quaternion = (turn * (s.rot[f][si] as Quaternion) * (s.rot[from][si] as Quaternion).inverse() * turn.inverse()).normalized()
				if d.w < 0.0:
					d = -d
				if nm.begins_with("Spine") or nm in ["Neck1", "Head1"]:
					d = Quaternion.IDENTITY.slerpni(d, more)
				g = Quaternion.IDENTITY.slerpni(d, left) * was[i]
			elif u != -1:
				g = now[u] * (p[i] as Quaternion)
			now.append(g.normalized())
			p[i] = (((now[u] if u != -1 else tr).inverse()) * now[i]).normalized()
		p[-1] += turn * (s.hips[f] - s.hips[from]) * k * left
		poses.append(p)
	return poses


## How fast the foot he stands on goes back under him (m/s).
func _tread(poses: Array) -> float:
	var went := []
	var was := []
	for p in poses:
		var now := []
		for side in ["L_", "R_"]:
			now.append(_where(p, side + "Toe0"))
		if not was.is_empty():
			var low := 0 if now[0].y < now[1].y else 1
			var step: Vector3 = now[low] - was[low]
			went.append(-step.dot(_front) * FPS)
		was = now
	went.sort()
	return went[went.size() / 2]


func _where(p: Dictionary, bone: String) -> Vector3:
	var i := _sk.find_bone(VB + bone)
	var at := Vector3.ZERO
	while _sk.get_bone_name(i) != VB + "Pelvis":
		at = _sk.get_bone_rest(i).origin + (p[i] as Quaternion) * at
		i = _parent[i]
	return _x * (_x.affine_inverse() * (p[-1] as Vector3) + (p[i] as Quaternion) * at)


## The boot tips up on its toes as he pushes off: they stay flat on the floor
## while they are on it.
func _toes(p: Dictionary) -> void:
	for side in ["L_", "R_"]:
		var body := _stand(p)
		var foot := _sk.find_bone(VB + side + "Foot")
		var toe := _sk.find_bone(VB + side + "Toe0")
		var way: Vector3 = (body[1][foot] as Quaternion) * _rest_w[foot].inverse() * _front
		var tip := asin(clampf(-way.y, -1.0, 1.0))
		var high: float = ((body[0][toe] as Vector3).y - _at(VB + side + "Toe0").y) / _metre()
		var by := clampf(tip, 0.0, 0.9) * (1.0 - smoothstep(0.02, 0.12, high))
		if by > 0.01:
			var axis := Vector3.UP.cross(way).normalized()
			var world: Quaternion = Quaternion(axis, -by) * (body[1][toe] as Quaternion)
			p[toe] = ((body[1][foot] as Quaternion).inverse() * world).normalized()


## A run's round turned so that his left boot lands at the start of it.
## Returns where each lands and leaves (left down, up, right down, up; 0 to 1).
func _land(poses: Array, speed: float) -> PackedFloat32Array:
	var n := poses.size() - 1
	var on := [[], []]
	for k in 2:
		var side: String = ["L_", "R_"][k]
		var high := []
		var back := []
		for j in n:
			high.append(_sole(poses[j], side))
			back.append((_where(poses[j], side + "Toe0") - _where(poses[j + 1], side + "Toe0")).dot(_front) * FPS / _metre())
		for j in n:
			on[k].append(float(high[j]) < 0.035 and float(back[j]) > speed * 0.5)
		# (he's on it until it's well up: his heel comes off long before his toes do)
		for j in n * 2:
			var i := j % n
			if not on[k][i] and on[k][(i + n - 1) % n] and float(high[i]) < 0.075 and float(back[i]) > speed * 0.5:
				on[k][i] = true
	var marks := []
	for k in 2:
		var best := Vector2i(0, 0)
		for j in n:
			if on[k][j] and not on[k][(j + n - 1) % n]:
				var long := 0
				while long < n and on[k][(j + long) % n]:
					long += 1
				if long > best.y:
					best = Vector2i(j, long)
		marks.append(best)
	var first: int = marks[0].x
	var turned := []
	for j in n:
		turned.append(poses[(first + j) % n])
	turned.append((turned[0] as Dictionary).duplicate())
	for j in n + 1:
		poses[j] = turned[j]
	var right := posmod(marks[1].x - first, n)
	return PackedFloat32Array([0.0, float(marks[0].y) / n, float(right) / n, fposmod(float(right + marks[1].y) / n, 1.0)])


## His hips up or down so that the boot he's on is on the deck: his legs aren't
## as long as the recorded man's, next to each other.
func _plant(poses: Array, feet: PackedFloat32Array) -> void:
	var n := poses.size() - 1
	var off := []
	for j in n:
		var sum := 0.0
		var all := 0.1
		for k in 2:
			var on := fposmod(feet[k * 2 + 1] - feet[k * 2], 1.0)
			var u := fposmod(float(j) / n - feet[k * 2], 1.0) / on
			if u < 1.0:
				var bears := pow(sin(PI * u), 2.0)
				sum += _sole(poses[j], ["L_", "R_"][k]) * bears
				all += bears
		off.append(sum / all)
	for j in n + 1:
		poses[j][-1].y -= (float(off[(j + n - 1) % n]) + 2.0 * float(off[j % n]) + float(off[(j + 1) % n])) * 0.25 * _metre()


## The recorded men put one foot before the other, near enough on one line. In
## his armour that has a clone's shins go through each other: his boots land
## at least APART to either side.
func _apart(poses: Array, feet: PackedFloat32Array) -> void:
	var n := poses.size() - 1
	var left := Vector3.UP.cross(_front).normalized()
	var mid := _at(VB + "Pelvis").dot(left)
	for k in 2:
		var side: String = ["L_", "R_"][k]
		var sum := 0.0
		var many := 0
		for j in n:
			if fposmod(float(j) / n - feet[k * 2], 1.0) <= fposmod(feet[k * 2 + 1] - feet[k * 2], 1.0):
				sum += (_where(poses[j], side + "Foot").dot(left) - mid) * (1.0 if k == 0 else -1.0) / _metre()
				many += 1
		var short := APART - sum / maxi(many, 1)
		if short <= 0.0:
			continue
		var out := Quaternion(_front, (1.0 if k == 0 else -1.0) * short / 0.86)
		var thigh := _sk.find_bone(VB + side + "Thigh")
		var foot := _sk.find_bone(VB + side + "Foot")
		for p in poses:
			var rot: Array[Quaternion] = _stand(p)[1]
			var above := rot[_parent[thigh]]
			p[thigh] = (above.inverse() * out * rot[thigh]).normalized()
			p[foot] = ((out * rot[_parent[foot]]).inverse() * rot[foot]).normalized()


## Where in a clip the game has his left boot lands (0 to 1).
func _lands_at(a: Animation) -> float:
	var n := int(a.length * FPS)
	var high := []
	for j in n:
		var p := {-1: _at(VB + "Pelvis")}
		for i in _sk.get_bone_count():
			p[i] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
		_take_lower(p, a, a.length * j / n)
		high.append(_sole(p, "L_"))
	var low: float = high.min()
	for j in n:
		if float(high[j]) < low + 0.03 and float(high[(j + n - 1) % n]) >= low + 0.03 and float(high[(j + 2) % n]) < low + 0.03:
			return float(j) / n
	return 0.0


## How far his sole is off the floor: under his heel or the ball of his foot,
## whichever is lower (metres in the game).
func _sole(p: Dictionary, side: String) -> float:
	var body := _stand(p)
	var foot := _sk.find_bone(VB + side + "Foot")
	var turn: Quaternion = (body[1][foot] as Quaternion) * _rest_w[foot].inverse()
	var ankle := _at(VB + side + "Foot")
	var heel := Vector3(ankle.x, 0.0, ankle.z) - _front * 0.07 * _metre()
	var toe := _at(VB + side + "Toe0")
	var ball := Vector3(toe.x, 0.0, toe.z) - _front * 0.03 * _metre()
	var low := INF
	for point in [heel, ball]:
		low = minf(low, ((body[0][foot] as Vector3) + turn * (point - ankle)).y)
	return low / _metre()


## How far off the floor the lowest part of him is.
func _lowest(p: Dictionary) -> float:
	var pos := PackedVector3Array()
	var rot: Array[Quaternion] = []
	var low := INF
	var inv := _x.affine_inverse()
	for i in _sk.get_bone_count():
		var u := _parent[i]
		var rp := _sk.get_bone_rest(i).origin
		var q: Quaternion = p[i]
		if _sk.get_bone_name(i) == VB + "Pelvis":
			pos.append(inv * (p[-1] as Vector3))
		else:
			pos.append(pos[u] + rot[u] * rp if u != -1 else rp)
		rot.append((rot[u] * q).normalized() if u != -1 else q)
		var nm := _sk.get_bone_name(i).trim_prefix(VB)
		var y := (_x * pos[i]).y
		if nm in ["L_Foot", "R_Foot", "L_Toe0", "R_Toe0"]:
			low = minf(low, y - _at(VB + nm).y)
		elif THICK.has(nm):
			low = minf(low, y - float(THICK[nm]))
	return low


func _write(poses: Array, loop: bool, speed: float) -> Animation:
	var a := Animation.new()
	a.length = (poses.size() - 1) / FPS
	a.step = 1.0 / FPS
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var pt := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, NodePath(".:" + VB + "Pelvis"))
	var inv := _x.affine_inverse()
	for j in poses.size():
		a.position_track_insert_key(pt, j / FPS, inv * (poses[j][-1] as Vector3))
	for i in _sk.get_bone_count():
		var nm := _sk.get_bone_name(i)
		if nm.ends_with("_end"):
			continue
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, NodePath(".:" + nm))
		# A bone that holds still needs a key at each end of it, not one a frame.
		var last := Quaternion.IDENTITY
		var before := Quaternion.IDENTITY
		var held := false
		for j in poses.size():
			var q: Quaternion = poses[j][i]
			if j > 0 and q.dot(before) < 0.0:
				q = -q
			if j == 0 or j == poses.size() - 1 or q.angle_to(last) > 0.0004:
				if held:
					a.rotation_track_insert_key(t, (j - 1) / FPS, before)
				a.rotation_track_insert_key(t, j / FPS, q)
				last = q
				held = false
			else:
				held = true
			before = q
	if speed > 0.0:
		a.set_meta("speed", snappedf(speed, 0.01))
	return a


# --- Hands put where they belong --------------------------------------------

## Where every bone is and how it is turned, in the world.
func _stand(p: Dictionary) -> Array:
	var pos := PackedVector3Array()
	var rot: Array[Quaternion] = []
	var tr := _x.basis.orthonormalized().get_rotation_quaternion()
	var size := _x.basis.get_scale().x
	for i in _sk.get_bone_count():
		var u := _parent[i]
		if _sk.get_bone_name(i) == VB + "Pelvis":
			pos.append(p[-1])
		else:
			pos.append(pos[u] + rot[u] * (_sk.get_bone_rest(i).origin * size) if u != -1 else _x * _sk.get_bone_rest(i).origin)
		rot.append(((rot[u] if u != -1 else tr) * (p[i] as Quaternion)).normalized())
	return [pos, rot]


## A turn that brings `along` (and, round it, `side`) to `to_along` (`to_side`).
static func _bring(along: Vector3, side: Vector3, to_along: Vector3, to_side: Vector3) -> Quaternion:
	var f := func(a: Vector3, b: Vector3) -> Basis:
		var x := a.normalized()
		var y := (b - x * b.dot(x)).normalized()
		return Basis(x, y, x.cross(y))
	return ((f.call(to_along, to_side) as Basis) * (f.call(along, side) as Basis).inverse()).get_rotation_quaternion()


## The hand of the T-pose: which way the fingers go and which way the palm looks.
func _palm(side: String) -> Array:
	var along := (_at(VB + side + "Finger2") - _at(VB + side + "Hand")).normalized()
	var thumb := _at(VB + side + "Finger1") - _at(VB + side + "Finger4")
	return [along, (along.cross(thumb) if side == "L_" else thumb.cross(along)).normalized()]


## Where his elbow goes when his hand is at `wrist`: [shoulder, elbow, hand].
func _bend(p: Dictionary, side: String, wrist: Vector3, elbow: Vector3) -> Array:
	var from: Vector3 = _stand(p)[0][_sk.find_bone(VB + side + "UpperArm")]
	var a := _at(VB + side + "UpperArm").distance_to(_at(VB + side + "Forearm"))
	var c := _at(VB + side + "Forearm").distance_to(_at(VB + side + "Hand"))
	var way := wrist - from
	var far := clampf(way.length(), absf(a - c) + 0.01, a + c - 0.004)
	way = way.normalized()
	var out := (elbow - way * elbow.dot(way)).normalized()
	var cosine := (a * a + far * far - c * c) / (2.0 * a * far)
	return [from, from + way * a * cosine + out * a * sqrt(maxf(0.0, 1.0 - cosine * cosine)), from + way * far]


## Puts his hand at `wrist`, fingers along `along`, palm towards `palm`, with
## the elbow out towards `elbow`. flat: how straight and shut the fingers are.
func _reach(p: Dictionary, side: String, wrist: Vector3, along: Vector3, palm: Vector3, elbow: Vector3, flat := 1.0) -> void:
	var b := {}
	for nm in ["Clavicle", "UpperArm", "Forearm", "Hand"]:
		b[nm] = _sk.find_bone(VB + side + nm)
	var arm := _bend(p, side, wrist, elbow)
	var from: Vector3 = arm[0]
	var joint: Vector3 = arm[1]
	var hand: Vector3 = arm[2]
	# The elbow bends round this; in the T-pose, palms down, it bends forward.
	var hinge := (joint - from).cross(hand - joint).normalized()
	var arm0 := _at(VB + side + "Forearm") - _at(VB + side + "UpperArm")
	var fore0 := _at(VB + side + "Hand") - _at(VB + side + "Forearm")
	var hinge0 := arm0.cross(_front).normalized()
	var world := {}
	world.UpperArm = _bring(arm0, hinge0, joint - from, hinge) * _rest_w[b.UpperArm]
	var flat0 := _palm(side)
	world.Hand = _bring(flat0[0], flat0[1], along, palm) * _rest_w[b.Hand]
	# The forearm turns half of the way with the hand.
	var fore := _bring(fore0, hinge0, hand - joint, hinge)
	var turned: Vector3 = _arc(fore * flat0[0], along) * (fore * flat0[1])
	var twist: float = turned.signed_angle_to(palm - along * palm.dot(along), along)
	world.Forearm = Quaternion((hand - joint).normalized(), twist * 0.55) * fore * _rest_w[b.Forearm]
	var up: Quaternion = _stand(p)[1][b.Clavicle]
	for nm in ["UpperArm", "Forearm", "Hand"]:
		p[b[nm]] = (up.inverse() * (world[nm] as Quaternion)).normalized()
		up = world[nm]
	var straight := _flat(side)
	for i in straight:
		p[i] = (p[i] as Quaternion).slerp(straight[i], flat)


## His fingers straight and side by side, the thumb along them.
func _flat(side: String) -> Dictionary:
	var out := {}
	var hand := _sk.find_bone(VB + side + "Hand")
	var along: Vector3 = _palm(side)[0]
	for f in 5:
		var i := _sk.find_bone("%s%sFinger%d" % [VB, side, f])
		var tip := _sk.find_bone("%s%sFinger%d1" % [VB, side, f])
		if i == -1 or tip == -1:
			continue
		var is_along := (_at(_sk.get_bone_name(tip)) - _at(_sk.get_bone_name(i))).normalized()
		var to := along if f > 0 else (along * 1.6 + is_along).normalized()
		out[i] = (_rest_w[hand].inverse() * _arc(is_along, to) * _rest_w[i]).normalized()
		for k in ["1", "2"]:
			var j := _sk.find_bone("%s%sFinger%d%s" % [VB, side, f, k])
			if j != -1:
				out[j] = _sk.get_bone_rest(j).basis.get_rotation_quaternion()
	return out


## A metre in the game, on this skeleton (he is 1.8 m tall there).
func _metre() -> float:
	return _at(VB + "Pelvis").y / 0.911


## Palm to palm in front of his chest, `at` claps into the clip. The palms lie
## against each other in one plane, the fingers a little crossed.
func _clap(p: Dictionary, at: float) -> void:
	var m := _metre()
	var left := Vector3.UP.cross(_front)
	var beat := fposmod(at + 0.5, 1.0) - 0.5
	var big: float = [1.0, 0.84, 0.94, 0.8][int(floor(fposmod(at, 4.0)))]
	# They stay together a moment, so that no clap falls between two frames.
	var gap := pow(sin(PI * clampf((absf(beat) - 0.07) / 0.86, 0.0, 0.5)), 0.8) * big
	var meet: Vector3 = _stand(p)[0][_sk.find_bone(VB + "Spine4")] + (_front * 0.35 - Vector3.UP * 0.13 + left * 0.015) * m
	var off := (-left * 0.95 + Vector3.UP * 0.26).normalized()      # out of the left palm, into the right one
	for side in ["L_", "R_"]:
		var is_left: bool = side == "L_"
		var me := left if is_left else -left
		var palm := off if is_left else -off
		var along := _front * 0.84 + Vector3.UP * 0.42 if is_left else _front * 0.70 + Vector3.UP * 0.66
		along = (along - palm * palm.dot(along)).normalized()
		# The hands swing open with the forearms, the right one further.
		var wrist := meet - (along * 0.07 + palm * PALM) * m + (me * gap * (0.05 if is_left else 0.15) + Vector3.UP * gap * (0.0 if is_left else 0.035)) * m
		var open := Quaternion(Vector3.UP, (1.0 if is_left else -1.0) * gap * (0.12 if is_left else 0.34))
		_reach(p, side, wrist, open * along, open * palm, me * 0.42 - Vector3.UP - _front * 0.35, 0.9)


## Attention, right hand flat to the edge of the visor, held, cut away. It
## starts and ends standing straight: the game blends it into whatever he was
## doing and goes on doing.
func _salute() -> Array:
	var m := _metre()
	var left := Vector3.UP.cross(_front)
	var legs := _clip("hub/unarmed_idle")
	var poses := []
	for j in int(round(2.6 * FPS)) + 1:
		var t := j / FPS
		# Upright: the T-pose's own back.
		var p := {-1: _at(VB + "Pelvis")}
		for i in _sk.get_bone_count():
			p[i] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
		# On the legs he stands on anyway: his boots must not slide.
		_take_lower(p, legs, fmod(t, legs.length))
		var body := _stand(p)
		var head: Vector3 = body[0][_sk.find_bone(VB + "Head1")]
		var hip: Vector3 = body[0][_sk.find_bone(VB + "Pelvis")]
		# Down at his sides, thumbs on the seams.
		for side in ["L_", "R_"]:
			var me := left if side == "L_" else -left
			var up := 0.0
			if side == "R_":
				up = smoothstep(0.1, 0.46, t) if t < 1.4 else 1.0 - smoothstep(1.75, 2.08, t)
			var low := hip + (me * 0.248 - Vector3.UP * 0.045 + _front * 0.02) * m
			var tip := head + (me * 0.101 + Vector3.UP * 0.132 + _front * 0.064) * m
			var elbow := (-_front + me * 0.35).normalized().slerp((me * 0.9 - Vector3.UP * 0.42 + _front * 0.10).normalized(), smoothstep(0.05, 0.85, up))
			var along := (-Vector3.UP + _front * 0.08).normalized()
			var palm := -me
			var wrist := low
			if up > 0.0:
				# At the visor the hand goes on as the forearm comes, nearly.
				var there := tip
				var at_visor := (-me * 0.72 + Vector3.UP * 0.69).normalized()
				for turn in 8:
					there = tip - at_visor * 0.178 * m
					var arm := _bend(p, side, there, (me * 0.9 - Vector3.UP * 0.42 + _front * 0.10).normalized())
					at_visor = ((arm[2] - arm[1]).normalized() * 0.72 + (-me * 0.80 + Vector3.UP * 0.60).normalized() * 0.28).normalized()
				# Up close to him, past his chest.
				var by := hip + (me * 0.27 + Vector3.UP * 0.34 + _front * 0.23) * m
				wrist = low.lerp(by, up).lerp(by.lerp(there, up), up)
				var arm := _bend(p, side, wrist, elbow)
				var fore: Vector3 = (arm[2] - arm[1]).normalized()
				along = along.slerp(fore, smoothstep(0.0, 0.35, up)).slerp(at_visor, smoothstep(0.55, 1.0, up)).normalized()
				palm = palm.slerp((-Vector3.UP * 0.80 - me * 0.52 - _front * 0.28).normalized(), smoothstep(0.1, 0.9, up))
			_reach(p, side, wrist, along, palm, elbow)
		poses.append(p)
	return poses


# --- Clips the game has already ---------------------------------------------

func _clip(path: String) -> Animation:
	var lib := path.get_slice("/", 0)
	if not _libs.has(lib):
		_libs[lib] = load("res://assets/anims/%s.res" % lib)
	return (_libs[lib] as AnimationLibrary).get_animation(path.get_slice("/", 1))


func _finger_pose(path: String) -> Dictionary:
	var a := _clip(path)
	var out := {}
	for t in a.get_track_count():
		var nm := String(a.track_get_path(t)).get_slice(":", 1)
		if nm.contains("_Finger") and a.track_get_type(t) == Animation.TYPE_ROTATION_3D and _sk.find_bone(nm) != -1:
			out[_sk.find_bone(nm)] = a.rotation_track_interpolate(t, 0.0)
	return out


## His back keeps the way it leans in the world, whatever the hips under it do.
func _take_lower(p: Dictionary, a: Animation, time: float) -> void:
	var pel := _sk.find_bone(VB + "Pelvis")
	var back := _sk.find_bone(VB + "Spine")
	var lean: Quaternion = (p[pel] as Quaternion) * (p[back] as Quaternion)
	for t in a.get_track_count():
		var nm := String(a.track_get_path(t)).get_slice(":", 1)
		if not LOWER.has(nm.trim_prefix(VB)):
			continue
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			p[-1] = _x * a.position_track_interpolate(t, time)
		else:
			p[_sk.find_bone(nm)] = a.rotation_track_interpolate(t, time)
	p[back] = ((p[pel] as Quaternion).inverse() * lean).normalized()


## Everything over his hips held as in another clip, over his own legs. sway:
## how much of his own back and neck comes through.
func _take_upper(p: Dictionary, a: Animation, time: float, sway: float) -> void:
	var other := {-1: _at(VB + "Pelvis")}
	for i in _sk.get_bone_count():
		other[i] = _sk.get_bone_rest(i).basis.get_rotation_quaternion()
	for t in a.get_track_count():
		var i := _sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
		if i != -1 and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			other[i] = a.rotation_track_interpolate(t, time)
	var mine: Array[Quaternion] = _stand(p)[1]
	var his: Array[Quaternion] = _stand(other)[1]
	var now: Array[Quaternion] = []
	for i in _sk.get_bone_count():
		var u := _parent[i]
		var nm := _sk.get_bone_name(i).trim_prefix(VB)
		var g := mine[i]
		if nm.begins_with("Spine") or nm in ["Neck1", "Head1"]:
			g = his[i].slerp(mine[i], sway)
		elif u != -1 and not LOWER.has(nm):
			g = now[u] * (other[i] as Quaternion if _is_arm(nm) else p[i] as Quaternion)
		now.append(g.normalized())
		if u != -1:
			p[i] = (now[u].inverse() * now[i]).normalized()


func _bake_lib(lib: String) -> void:
	var out := AnimationLibrary.new()
	for key in LIBS[lib]:
		var a := _bake(LIBS[lib][key])
		if a == null:
			continue
		out.add_animation(key, a)
		var note := "  %.2f m/s" % a.get_meta("speed") if a.has_meta("speed") else "  travels %.2f m" % a.get_meta("travel") if a.has_meta("travel") else ""
		if a.has_meta("root"):
			var r: PackedFloat32Array = a.get_meta("root")
			note = "  goes %.2f m to his left, %.2f m ahead and %.2f m up, turns %.0f degrees to his left" % [r[r.size() - 4], r[r.size() - 3], r[r.size() - 1], rad_to_deg(r[r.size() - 2])]
		if a.has_meta("feet"):
			var f: PackedFloat32Array = a.get_meta("feet")
			note += "  boots down %.2f-%.2f and %.2f-%.2f" % [f[0], f[1], f[2], f[3]]
		print("%s/%s %.2f s%s" % [lib, key, a.length, note])
	if lib == "run":
		preload("res://tools/bake_run_fire.gd").put_in(out)
	var err := ResourceSaver.save(out, "res://assets/anims/%s.res" % lib, ResourceSaver.FLAG_COMPRESS)
	print("saved assets/anims/%s.res err=%d clips=%d" % [lib, err, out.get_animation_list().size()])
