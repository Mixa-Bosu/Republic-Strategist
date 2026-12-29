extends LiveSet
## The Mixoo-1, all of her that people talk in, as one place: the war room with
## the holotable, the corridor, bunks, lockers, medbay and mess (the game's own
## rooms, RoomDressing), the cockpit up the lift and the brig down it. You can
## walk from any room to the next; the cockpit and the brig are a cut away, or a
## ride ([walk X in_lift], then [put X cockpit_lift]).
##
##   [place ship command]    where you begin: command corridor bunks lockers
##                           medbay mess brig cockpit
##   more words              quiet red low dead    the light (see [do lights])
##                           space deep canyon     what's outside (by itself: as in the game)
##                           nomap                 nothing over the holotable
##                           comms                 the regiment channels before the first of them
##                                                 woke, and you at them (ColdComms)
##
## Where people go (marks):
##   war room   table_1..8 round the holotable: 1 is the lift's side, then on
##              past the mess door (3), the window (5) and the side door (7)
##              window_1..3 lift lift_2 lift_3 in_lift in_lift_2 rack bank desk
##              crate side_door mess_door
##   corridor   hall_1..4 (from the war room to the medbay) records
##   bunks      bunks_in bunks_1..6 bunk_ID (sits on the edge of his bed; who has
##              the upper one stands in front of it) bunk_ID_2 (beside him) by_ID near_ID foot_ID
##              (before him as he sits there) lie_ID card_1..4 stool_1
##              stool_2 bench_1..3 boots
##   lockers    lockers_in lockers_1..3 lock_seat_1..3 mirror locker rifles
##   medbay     med_in med_1..3 exam_lie exam_sit exam_left exam_right exam_foot
##              scan_lie scan_sit scan_left scan_right scan_head terminal screen
##              tank cabinet
##   mess       mess_in mess_1..24 (seats) hatch_1..3 cook drinks mess_window
##   cockpit    pilot copilot behind_pilot behind_copilot nav systems cockpit_lift
##   brig       cell cell_front cell_left cell_right guard brig_desk brig_in brig_lift
##   X_eyes     your eyes on seat or bed X: [view seat pilot_eyes]
##   post_ID    where he always is: minks chime vale bell soi rook cider marker
##              hunker (and ID by itself, as long as he isn't in the scene)
##
## Whoever is put or walks onto a seat, a bed, a console or something to lean on
## sits down, lies down, works or leans by himself, and gets up when he's told
## to go. [pose X off] doesn't get him up; [walk] does. [face] turns a man at a
## console round to somebody, and back to it: [face soi bank].
##
## Cameras: one in the corner of every room, and for a talk
##   table table_low table_far war_low down window desk bank bank_2 box call | hall_door | cards marker_bunk boots
##   cider_bunk cider_side finch_bunk bunks_door mirror | exam scan screen screen_men | cell cell_low cell_out cell_in | seats
##   seats_front yards | hatch mess_table
##
## What it does ([do ...]):
##   lights day|quiet|red|low|off       the whole ship (a word more: at once)
##   call NAME [NAME [NAME]] | call off  people on the holotable, in blue
##   map on|off|PLANET|lead             the star map, a world marked on it
##   globe on|off                       that world, big, turning over the table
##   roster on|off                      the duty roster over the table
##   screen chip|full|off               the scan on the medbay's screen
##   scanner on|off                     the ring over the table closes round you   [wait_cue scanner]
##                                      (`now`: it has already)
##   outside space|deep|canyon|dock     (dock: parked in the Bastion's hangar)
##   lift open|shut|auto                (it opens by itself for whoever is at it)
##   cell open|shut                     the laser bars
##   seat pilot|copilot front|cabin     turns the seat, and whoever sits in it
##   hold ID book|pad|mug|bar|off       in his hand (the book lies on his knees: ShipNames)
##   hold ID tray|trays                 in both hands, or on his knees when he sits
##   show stamp|form|off                Odom's docket over the table and half a stamp, then the tag
##                                      with the other half (ShipPapers)          [wait_cue show]
##   call odom                          Ferris Odom, as the patrol's set sends him; [do switch odom on|off]
##   call toll                          an old freighter captain, for the Emberwake (ShipToll)
##   yards on                           the queue over Kuat outside the cockpit; then yards talks|test|
##                                      pick|caught|fires (ShipYards, camera `yards`) [wait_cue yards]
##   cell ID                            who sits in there by nobody's name: [do cell renn]
##   channels wake                      the first of them does (opened with the word `comms`)
##   (and what people do with their hands: ShipActs)
##   meal MARK                 a tray with a dinner on it before that seat, and nobody there
##   things ID on|off                   what the missing left behind: Marker's tray, Crowe's
##                                      boots, Finch's bar (all: everybody's; names: the plates;
##                                      tray, bar: only that)

const A_BIT := 1 << (RoomDressing.ANNEX_LAYER - 1)
const TOP := 1.05                                  # the holotable's glass
const HOLO_Y := 1.30                               # and the map over it
const BLUE := Color(0.35, 0.75, 1.0)
const COCKPIT_AT := Vector3(15.5, 0, 16.5)         # (put away behind the others: the walkers' plan is one floor)
const BRIG_AT := Vector3(2.0, 0, 19.0)
const BRIG := [2.7, 3.2, 3.0]                      # half its width, half its length, its height
const CELL := Vector3(0.0, 0.0, -1.55)             # the cage, from the brig's middle
const BORE := Vector2(-116.0, 116.0)              # the scanner's ring, in degrees from straight up
const LAP := Vector3(0.0, 0.66, 0.27)               # of a man who sits: the book lies there
const LIES := "life/lie_down"
const SITS := "sitting_idle"
const DOWN := "life/sit_down"
const UP := "life/stand_up"
const SEAT := 0.42                                  # how high the seat of that is
const BEFORE := [0.40, 0.52, 0.64, 0.76]            # and how far before a seat he turns round to sit down on it (the first one that's free)
const DOWN_AHEAD := 0.25                            # in DOWN his boots are this much nearer to him than when he sits: from here he
const DOWN_OVER := 0.45                             # goes down onto it, and they stay where they are while SITS takes over (seconds)
const UP_STANDS := 1.0                              # seconds into UP he's on his feet, and how far ahead of where he sat
const UP_AHEAD := 0.28
const LIES_L := "bed/lie_down_l"                    # LIES the other way round: his head to his left
## In LIES he sits down first and then swings his legs up: from here to there
## (seconds), and how high his hips are over where he stands in it.
const SWINGS := 1.5
const LAID := 3.45
const HIPS := [[1.45, 0.54], [1.93, 0.45], [2.42, 0.34], [2.9, 0.29], [3.45, 0.28]]
const LIGHTS := {
	# lamps: how strong, their tint; the lit panes and strips; the rooms' soft light; the men's
	# own light; the colour of the soft light; the holotable
	"day": {"k": 1.0, "tint": Color(1, 1, 1), "glow": 1.0, "soft": 1.0, "rim": 0.62, "air": Color(1, 1, 1), "table": 1.0},
	"quiet": {"k": 1.25, "tint": Color(0.66, 0.79, 1.0), "glow": 0.55, "soft": 2.7, "rim": 1.2, "air": Color(0.72, 0.86, 1.15), "table": 0.8},
	"night": {"k": 0.36, "tint": Color(0.60, 0.74, 1.0), "glow": 0.22, "soft": 0.62, "rim": 0.46, "air": Color(0.72, 0.86, 1.15), "table": 0.8},      # (quiet, for the bunks: a small room)
	"red": {"k": 0.72, "tint": Color(1.0, 0.20, 0.13), "glow": 0.55, "soft": 0.85, "rim": 0.6, "air": Color(1.7, 0.42, 0.34), "table": 0.8},
	"low": {"k": 0.2, "tint": Color(0.56, 0.78, 1.0), "glow": 0.1, "soft": 0.45, "rim": 0.42, "air": Color(0.72, 0.9, 1.1), "table": 0.35},
	"off": {"k": 0.0, "tint": Color(1, 1, 1), "glow": 0.0, "soft": 0.3, "rim": 0.34, "air": Color(0.8, 0.92, 1.1), "table": 0.0},
}

## A world on its own over the holotable: its coasts, a net of lines, the edge
## of it brightest.
const GLOBE := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.35, 0.75, 1.0, 1.0);
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { lp = normalize(VERTEX); float a = TIME * 0.16; VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz; NORMAL.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.xz; }
void fragment() {
	vec3 p = lp * 2.1 + 4.0;
	float land = n3(p) * 0.55 + n3(p * 2.1) * 0.28 + n3(p * 4.3) * 0.17;
	float w = fwidth(land) * 1.5;
	float coast = smoothstep(w * 1.6, 0.0, abs(land - 0.52));
	float in_ = smoothstep(0.52 - w, 0.52 + w, land);
	vec2 ll = vec2(atan(lp.x, lp.z) / 6.2831 * 24.0, asin(clamp(lp.y, -1.0, 1.0)) / 3.1416 * 12.0);
	vec2 g = abs(fract(ll - 0.5) - 0.5) / max(fwidth(ll), vec2(0.0001));
	float net = max(0.0, 1.0 - min(g.x, g.y)) * step(fwidth(ll.x), 0.5);
	float rim_ = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float back = FRONT_FACING ? 1.0 : 0.25;
	float lines = 0.86 + 0.14 * sin(FRAGCOORD.y * 1.6 - TIME * 5.0);
	ALBEDO = col.rgb * (coast * 0.85 + in_ * 0.22 * (0.6 + n3(p * 9.0) * 0.8) + net * 0.16 + rim_ * 0.75 + 0.03) * back * lines;
}"

## The duty roster: a line for every man, three watches, and most of it empty.
const ROSTER := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(0.35, 0.75, 1.0, 1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float bar(vec2 p, vec2 a, vec2 b) { vec2 w = fwidth(p); vec2 s = smoothstep(a - w, a + w, p) * (1.0 - smoothstep(b - w, b + w, p)); return s.x * s.y; }
void fragment() {
	vec2 u = UV;
	if (!FRONT_FACING) u.x = 1.0 - u.x;
	vec3 blue = col.rgb;
	vec3 c = blue * 0.055;
	float edge = 1.0 - bar(u, vec2(0.006, 0.01), vec2(0.994, 0.99));
	c += blue * edge * 0.8;
	c += blue * bar(u, vec2(0.03, 0.045), vec2(0.36, 0.085)) * 0.9 + blue * bar(u, vec2(0.03, 0.115), vec2(0.97, 0.119)) * 0.6;
	// two columns of twelve men each
	float side = step(0.5, u.x);
	vec2 q = vec2(fract(u.x * 2.0), (u.y - 0.14) / 0.83);
	if (q.y > 0.0 && q.y < 1.0) {
		float row = floor(q.y * 12.0);
		vec2 r = vec2(q.x, fract(q.y * 12.0));
		float id = row + side * 12.0;
		float here = step(h(vec2(id, 3.0)), 0.40);
		float box = bar(r, vec2(0.055, 0.18), vec2(0.115, 0.82));
		float in_ = bar(r, vec2(0.065, 0.27), vec2(0.105, 0.73));
		vec3 ink = mix(vec3(1.0, 0.30, 0.18) * 0.55, blue, here);
		c += ink * (box - in_ * (1.0 - here)) * 0.75;
		c += blue * here * bar(r, vec2(0.15, 0.34), vec2(0.27 + 0.17 * h(vec2(id, 7.0)), 0.66)) * 0.85;
		c += vec3(1.0, 0.30, 0.18) * (1.0 - here) * bar(r, vec2(0.15, 0.48), vec2(0.40, 0.55)) * 0.3;
		for (int k = 0; k < 3; k++) {
			float x = 0.54 + float(k) * 0.145;
			float cell = bar(r, vec2(x, 0.2), vec2(x + 0.12, 0.8));
			float hole = bar(r, vec2(x + 0.008, 0.27), vec2(x + 0.112, 0.73));
			float on = here * step(h(vec2(id, 11.0 + float(k))), 0.55);
			c += blue * (cell - hole) * 0.4 + blue * hole * on * 0.7;
		}
	}
	float lines = 0.86 + 0.14 * sin(UV.y * 620.0 - TIME * 5.0);
	ALBEDO = c * lines * (0.97 + 0.03 * sin(TIME * 31.0));
}"

var info := {}                 # RoomDressing's
var deck := {}                 # the cockpit's
var room: Node3D               # the war room's node: every other room of the hub hangs in it
var brig: Node3D
var here := "war"              # the room the picture is in
var holo: HoloMap

var _war: Array[Node3D] = []   # what is only the war room's
var _shown := {}               # room -> is it drawn
var _doors: Array = []
var _lifts: Array = []         # {lift, at, way, k, want, name}
var _stage: LiveStage
var _sound: RoomSound
var _seats := {}               # mark -> {clip, kind, at}
var _stood := {}               # man -> where we last looked for a seat under him
var _sat := {}                 # man -> what he sits on now
var _held := {}                # man -> [thing, what]
var _rising := {}              # man -> how far he's up again
var _clear := {}               # man -> how far he still goes away from the bench he got up from
var _posts := {}               # a man's id -> the mark of his post
var _layer := {}               # rig's instance id -> the layers he has
var _turn_of := 0
var _calls: Array = []         # [id, rig]
var _call: Node3D
const CALLS_FACE := -0.5
var _lamps: Array = []         # {l, e, col, room, own}
var _glows: Array = []         # {mat, col, lamp}
var _screens: Array = []
var _probes: Array = []
var _shadows_for := ""
var _light_is := "day"
var _light_from := {}
var _light_to := {}
var _light_u := 1.0
var _light_secs := 0.8
var _amb := 0.9
var _spare: Array = []         # the emergency lamps
var _pulse := 0.0
var _table: Node3D
var _table_paint: Array = []
var _works := true             # the holotable has power
var _above := "map"            # what's over the holotable
var _views := {}
var _pin: Node3D
var _scan: MeshInstance3D
var _scan_mat: ShaderMaterial
var _scan_on := 0.0
var _scan_want := 0.0
var _bore: Node3D
var _arch: Node3D              # the scanner's ring
var _band: ShaderMaterial
var _arch_lamp: OmniLight3D
var _pipe: OmniLight3D
var _ring_k := 0.0
var _ring_want := 0.0
var _ring_turn := 0.0
var _bars: Node3D
var _bars_lamp: Light3D
var _bars_box: Array = []
var _in_cell: ColdRennCell
var _bars_on := true
var _out := ""
const YOURS := 1 << 12         # a layer only you are on, for that lamp
var _down: OmniLight3D         # on you, as you go down
var _behind_you: SpotLight3D         # ... and behind you at the table when the lights are low: a black cloak in a dark room
var dock: Node3D               # the hangar outside, when she's parked in one
var _dome_at := Vector3.ZERO
var _planet_at := Vector3.ZERO
var _pilots := {}              # seat -> {node, yaw, want, mark}
var acts := ShipActs.new(self)
var papers: ShipPapers
var yards: ShipYards
var switch_at := []            # where Odom's hand goes for the switch (his own frame)


func build(args: Array) -> void:
	_env()
	room = null
	info = RoomDressing.build(self)
	room = get_node("WarRoom")
	_holotable()
	_hub_boxes()
	_cockpit()
	_brig()
	_scanner()
	_melt_all()
	_part_rooms()
	_light_parts()
	_marks()
	_cameras()
	floor_at = _floor
	_sound = RoomSound.new()
	add_child(_sound)
	_noises()
	var words := args.map(func(w): return String(w).to_lower())
	var first := String(words[0]) if words.size() > 0 else "command"
	start = {"command": "lift", "corridor": "hall_1", "bunks": "bunks_in", "lockers": "lockers_in", "medbay": "med_in", "mess": "mess_in",
		"brig": "brig_in", "cockpit": "cockpit_lift"}.get(first, "lift")
	outside("canyon" if Prologue.step() in ["outpost", "foothold", "runner", "skies"] else "space")
	for w in words:
		if w in ["space", "deep", "canyon", "dock"]:
			outside(w)
		elif w in ["quiet", "red", "low", "off", "dead"]:
			lights("off" if w == "dead" else "night" if w == "quiet" and first == "bunks" else w, 0.0)
		elif w == "comms":
			ColdComms.of(self)
	if not "nomap" in words:
		_star_map(true)
	if is_inside_tree():
		EmptyBeds.refresh(self)


func _env() -> void:
	# (as the hub has it: CommandRoom._build_room)
	env.ambient_light_color = Color("34435c")
	env.ambient_light_energy = _amb
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 2.2


func _floor(p: Vector2) -> float:
	return RoomDressing.floor_at(p)


## A spot off the corridor (RoomDressing's own numbers: x along the wall, z
## out), and one in the mess.
static func ax(x: float, z: float, y := 0.0) -> Vector3:
	return CrewLife.annex(x, z) + Vector3(0, y, 0)


static func ms(x: float, z: float, y := 0.0) -> Vector3:
	return CrewLife.mess(x, z) + Vector3(0, y, 0)


# ---------------------------------------------------------------- the rooms

func _holotable() -> void:
	var table := Models.load_model(["res://assets/models/holotable.glb", "res://assets/models/holotable.gltf"])
	if table != null:
		room.add_child(table)
		_table = table
	var l := ShipKit.lamp(room, Vector3(0, HOLO_Y, 0), BLUE, 1.0, 6.0, false)
	l.omni_attenuation = 1.0
	var top := SpotLight3D.new()
	top.light_color = Color("ffd9b0")
	top.light_energy = 2.6
	top.spot_range = 8.5
	top.spot_angle = 52.0
	ShipKit.soften(top, true)
	top.position = Vector3(0, 5, 0)
	top.rotation_degrees = Vector3(-90, 0, 0)
	room.add_child(top)
	circles.append([Vector2.ZERO, 1.12])


## The hub's floor plan, but with the lift open to walk into.
func _hub_boxes() -> void:
	boxes = (info.boxes as Array).duplicate()
	var lift := Vector2(0, RoomDressing.RADIUS - 0.05)
	boxes = boxes.filter(func(b) -> bool:
		var o: Vector2 = (b[0] as Transform2D).origin
		return o.distance_to(lift) > 0.01 and not (absf(o.x) < 0.1 and o.y > RoomDressing.RADIUS))
	for s in [-1.0, 1.0]:
		solid(Vector3(s * 2.6, 0, 8.68), Vector3(2.5, 1, 0.6))
		solid(Vector3(s * 1.87, 0, 8.4), Vector3(1.05, 1, 0.6))
		solid(Vector3(s * 1.62, 0, 9.9), Vector3(0.24, 1, 2.6))
	solid(Vector3(0, 0, 11.25), Vector3(3.4, 1, 0.24))
	_lifts.append({"lift": info.lift, "at": Vector2(0, 8.5), "out": Vector2(0, -1), "k": 0.0, "want": -1, "name": "lift"})
	for k in ["side_door", "med_door", "mess_door"]:
		var d: Dictionary = info[k]
		d.k = 0.0
		_doors.append(d)
	(info.window_space as Node3D).visible = false      # (that one's for the table's camera)
	for n: Node3D in [info.window_dome, info.window_planet]:
		n.reparent(self)                    # (the sky is not the war room's: you see it from up here too)
	for l: DirectionalLight3D in room.find_children("*", "DirectionalLight3D", true, false):
		l.reparent(self)
	_dome_at = info.window_dome.position
	_planet_at = info.window_planet.position


func _cockpit() -> void:
	deck = ShipDecks.build_cockpit(self)
	var root: Node3D = deck.root
	root.position = COCKPIT_AT
	for b in deck.boxes:
		var x: Transform2D = b[0]
		x.origin += Vector2(COCKPIT_AT.x, COCKPIT_AT.z)
		if (b[1] as Vector2).x > 2.3 and (b[0] as Transform2D).origin.y > 3.0:
			continue                 # (the lift: open to walk into, as below)
		boxes.append([x, b[1]])
	var w := ShipDecks.HALF_W
	for s in [-1.0, 1.0]:
		solid(COCKPIT_AT + Vector3(s * (w + 0.05), 0, 0.5), Vector3(0.3, 1, 8.6))
		solid(COCKPIT_AT + Vector3(s * 1.6, 0, ShipDecks.BACK), Vector3(1.7, 1, 0.3))
		solid(COCKPIT_AT + Vector3(s * 1.02, 0, ShipDecks.BACK + 1.0), Vector3(0.24, 1, 1.9))
	solid(COCKPIT_AT + Vector3(0, 0, ShipDecks.BACK + 2.1), Vector3(2.4, 1, 0.24))
	_lifts.append({"lift": deck.lift, "at": Vector2(COCKPIT_AT.x, COCKPIT_AT.z + ShipDecks.BACK), "out": Vector2(0, -1), "k": 0.0, "want": -1, "name": "cockpit"})
	for e in [["pilot", deck.pilot_seat, ShipDecks.PILOT], ["copilot", deck.copilot_seat, ShipDecks.COPILOT]]:
		(e[1] as Node3D).rotation = Vector3(0, PI, 0)
		_pilots[e[0]] = {"node": e[1], "yaw": PI, "want": PI, "at": COCKPIT_AT + (e[2] as Vector3)}


## The brig: one small room with a lift door at one end and the droids' own
## laser cage at the other (it came off a prison ship: assets/env/field).
func _brig() -> void:
	var w: float = BRIG[0]
	var d: float = BRIG[1]
	var h: float = BRIG[2]
	brig = Node3D.new()
	brig.name = "Brig"
	brig.position = BRIG_AT
	add_child(brig)
	var slab := Models.mat(Color("181f29"), 0.5, 0.6)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.5)
	var trim := Models.mat(RoomDressing.TRIM, 0.6, 0.45)
	RoomDressing._box(brig, Vector3(w * 2 + 0.4, 0.1, d * 2 + 0.4), Vector3(0, -0.06, 0), dark)
	RoomDressing._box(brig, Vector3(w * 2 + 0.4, 0.1, d * 2 + 0.4), Vector3(0, h + 0.05, 0), slab)
	for s in [-1.0, 1.0]:
		RoomDressing._box(brig, Vector3(0.2, h, d * 2 + 0.4), Vector3(s * (w + 0.1), h / 2.0, 0), slab)
		ShipKit.wall(brig, "WallBand_Straight", Vector3(s * w, 0, -d), Vector3(s * w, 0, d), Vector3(-s, 0, 0), "lock", h, 2.6)
		RoomDressing._box(brig, Vector3(w - 0.75, h, 0.2), Vector3(s * (w + 0.75) / 2.0, h / 2.0, d + 0.1), slab)
		ShipKit.wall(brig, "WallAstra_Straight_Flat", Vector3(s * 0.87, 0, d), Vector3(s * w, 0, d), Vector3.FORWARD, "lock", h, 2.6)
		solid(BRIG_AT + Vector3(s * (w + 0.05), 0, 0), Vector3(0.3, 1, d * 2 + 0.4))
		solid(BRIG_AT + Vector3(s * (w + 0.75) / 2.0, 0, d + 0.1), Vector3(w - 0.75, 1, 0.3))
		solid(BRIG_AT + Vector3(s * 1.02, 0, d + 1.1), Vector3(0.24, 1, 1.9))
	RoomDressing._box(brig, Vector3(1.5, h - 2.3, 0.2), Vector3(0, (h + 2.3) / 2.0, d + 0.1), slab)
	RoomDressing._box(brig, Vector3(w * 2 + 0.4, h, 0.2), Vector3(0, h / 2.0, -d - 0.1), slab)
	ShipKit.wall(brig, "WallAstra_Straight_Flat", Vector3(-w, 0, -d), Vector3(w, 0, -d), Vector3.BACK, "lock", h, 2.7)
	solid(BRIG_AT + Vector3(0, 0, -d - 0.05), Vector3(w * 2 + 0.4, 1, 0.3))
	solid(BRIG_AT + Vector3(0, 0, d + 2.2), Vector3(2.4, 1, 0.24))
	ShipKit.deck(brig, "Platform_Metal2", Vector2(-w, -d), Vector2(w, d + 0.1), 0.012, "lock_deck", 1.8)
	ShipKit.deck(brig, "Platform_DarkPlates", Vector2(-w, -d), Vector2(w, d), h - 0.015, "ceil", 1.8, true)
	ShipKit.probe(brig, Vector3(0, h / 2.0, 0), Vector3(w * 2 + 0.2, h + 0.2, d * 2 + 0.2), Color("8a98a4"), 0.34)
	# the lift it's reached by
	ShipKit.casing(brig, null, "Cab", Vector3(0, 0, d - 0.03 + 0.1), 0.0, Color("66727f"), Color.WHITE, RoomDressing.ORANGE)
	var leaves := ShipKit.leaves(brig, "Cab", Vector3(0, 0, d + 0.13), 1.5, Color("66717f"), RoomDressing.ORANGE, A_BIT)
	RoomDressing.lift_car(brig, Vector3(0, 0, d + 1.18), 1.8, 2.5, 1.8)
	ShipKit.control(brig, Vector3(-1.25, 1.3, d - 0.12), 0.0, Color("6d7a8a"), RoomDressing.ORANGE, 0, 4.0)
	_lifts.append({"lift": {"leaves": leaves, "open": 0.0}, "at": Vector2(BRIG_AT.x, BRIG_AT.z + d), "out": Vector2(0, -1), "k": 0.0, "want": -1, "name": "brig"})
	# the cage on its plinth, a dark hood over it
	lathe([[1.32, 0.0], [1.32, 0.05], [1.22, 0.09], [0.0, 0.09]], ShipKit.dressed(trim), CELL, 0, 360, 48, brig)
	lathe([[0.0, 0.0], [1.1, 0.0], [1.22, 0.16], [1.22, 0.5]], ShipKit.dressed(dark), CELL + Vector3(0, h - 0.42, 0), 0, 360, 48, brig)
	lathe([[1.05, 0.0], [1.09, 0.012], [1.13, 0.0]], RoomDressing._emit(Color("ff4630"), 1.2), CELL + Vector3(0, 0.092, 0), 0, 360, 48, brig)
	var cage := EnvProps.scene_part("field/prison_cell.glb", "prison_cell")
	if cage != null:
		brig.add_child(cage)
		cage.position = CELL + Vector3(0, 0.09, 0)
		_bars = cage.find_child("Lasers", true, false) as Node3D
		for m: MeshInstance3D in cage.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var b := m.get_active_material(i) as BaseMaterial3D
				if b != null and b.resource_name == "aiLazerBolt":
					# (green as a toy: here they burn amber)
					m.set_surface_override_material(i, RoomDressing._emit(Color("ff9a3c"), 1.3))
	# what feeds it
	for s in [-1.0, 1.0]:
		cable([CELL + Vector3(s * 0.7, 2.62, -0.6), CELL + Vector3(s * 1.2, 2.72, -1.0), CELL + Vector3(s * 1.7, 2.1, -1.42), CELL + Vector3(s * 1.75, 0.3, -1.45)], 0.035, null, brig)
	# the guard's desk by the lift, a bench on the other side
	var desk := Vector3(-w + 0.42, 0, 1.35)
	RoomDressing._box(brig, Vector3(0.62, 0.9, 1.5), desk + Vector3(0, 0.45, 0), dark)
	RoomDressing._box(brig, Vector3(0.66, 0.05, 1.54), desk + Vector3(0, 0.925, 0), trim)
	ShipKit.strip(brig, "ShortWall_MetalPlates_Straight", desk + Vector3(0.315, 0, -0.75), desk + Vector3(0.315, 0, 0.75), Vector3.RIGHT, "lock", 0.88, 1.0, 1.5)
	RoomScreens.crt(brig, desk + Vector3(-0.02, 0.95, -0.35), 4, Color(1.0, 0.45, 0.3), 5.0)
	(brig.get_child(-1) as Node3D).rotation.y = -PI / 2.0
	for k in 7:
		RoomDressing._box(brig, Vector3(0.05, 0.02, 0.05), desk + Vector3(0.2, 0.96, 0.05 + k * 0.09), RoomDressing._emit([Color("ff4a3a"), Color("ffcf6a"), Color("e8eef5")][k % 3], 1.2))
	solid(BRIG_AT + desk, Vector3(0.66, 1, 1.56))
	var bench := Vector3(w - 0.42, 0, 1.2)
	var b := ShipKit.prop(brig, "mess_table", "Bench", bench, PI / 2.0, Color(1.6, 1.6, 1.6))
	if b != null:
		b.scale *= Vector3(0.6, 1, 1.2)
	solid(BRIG_AT + bench, Vector3(0.5, 1, 1.7))
	ShipKit.board(brig, "Board12", "BRIG", Vector3(0, 2.62, d - 0.02), 0.0, Color("ff9a6a"))
	# one hard light straight down on whoever is in it, red off the bars, and not much else
	var key := ShipKit.spot(brig, CELL + Vector3(0, h - 0.45, 0), CELL, Color("dfeaff"), 5.5, 34.0, 4.2, true)
	key.spot_attenuation = 0.6
	_bars_lamp = ShipKit.lamp(brig, CELL + Vector3(0, 1.2, 0), Color("ff3a22"), 1.5, 3.4, false)
	ShipKit.lamp(brig, Vector3(-1.2, h - 0.6, 1.7), Color("ffc890"), 1.1, 4.2, true)
	ShipKit.lamp(brig, Vector3(1.4, 2.1, 0.6), Color("8fb4e8"), 0.55, 4.0, false)
	ShipKit.ceiling_panel(brig, Vector3(-1.2, h - 0.02, 1.7), 0.5, 1.0, Color("ffdcb0"), 1.1)
	for s in [-1.0, 1.0]:
		RoomDressing._box(brig, Vector3(0.02, 0.02, d * 2 - 0.4), Vector3(s * (w - 0.13), 0.1, 0), RoomDressing._emit(Color("ff7a3a"), 0.7))
	RoomDressing._set_layer(brig, RoomDressing.ANNEX_LAYER)
	for l in brig.find_children("*", "Light3D", true, false):
		(l as Light3D).light_cull_mask = A_BIT
	for e in [[Vector3(0, 0, -0.84), Vector3(1.7, 1, 0.1)], [Vector3(0, 0, 0.84), Vector3(1.7, 1, 0.1)], [Vector3(-0.84, 0, 0), Vector3(0.1, 1, 1.7)], [Vector3(0.84, 0, 0), Vector3(0.1, 1, 1.7)]]:
		solid(BRIG_AT + CELL + (e[0] as Vector3), e[1])
		_bars_box = boxes[-1] if e[0] == Vector3(0, 0, 0.84) else _bars_box


## What belongs to the war room alone, so that it can be put away while the
## picture is somewhere else.
func _part_rooms() -> void:
	var others := [info.annex, info.med, info.mess]
	var leaves := []
	for d in _doors:
		for l in d.leaves:
			leaves.append(l[0])
	for c in room.get_children():
		if others.any(func(o: Node3D) -> bool: return c.is_ancestor_of(o)):
			for g in c.get_children():
				if g is Node3D and not g in others and not g in leaves:
					_war.append(g)
		elif c is Node3D:
			_war.append(c)
	# Every lamp lights its own rooms, and none of the men twice: what the men
	# are drawn on besides (LiveStage.MEN_LAYER) is for the scene's own lights.
	for l: Light3D in find_children("*", "Light3D", true, false):
		if l.light_cull_mask != A_BIT:
			l.light_cull_mask &= ~(A_BIT | LiveStage.MEN_LAYER)


## The rooms are put together from some two thousand small pieces, each drawn by
## itself and again for every lamp with a shadow. What never moves is melted
## into one mesh for every few metres of room here, by its paint.
func _melt_all() -> void:
	_bunch(info, room, 5.0)
	_bunch(deck, deck.root, 5.0)
	var leave := {}
	for k in ["window_space", "window_dome", "window_planet", "window_glow"]:
		if info.has(k):
			leave[info[k]] = true
	for i in [info, deck]:
		for e in i.get("blinkers", []) + i.get("spinners", []):
			leave[e.node] = true
	for d in [info.side_door, info.med_door, info.mess_door]:
		for l in d.leaves:
			leave[l[0]] = true
	for l in _lifts:
		for e in l.lift.leaves:
			leave[e[0] if e is Array else e] = true
		for n in l.lift.get("panels", []):
			leave[n] = true
	for k in _pilots:
		leave[_pilots[k].node] = true
	for n in [_bars, _arch, _table]:
		if n != null:
			leave[n] = true
	for e in [[info.annex, 5.6, [info.med]], [info.med, 9.0, []], [info.mess, 4.6, []], [deck.root, 9.0, []], [brig, 9.0, []], [room, 6.0, [info.annex, info.med, info.mess]]]:
		var not_ := leave.duplicate()
		for n in e[2]:
			not_[n] = true
		_melt(e[0], e[1], not_)


## (a pane or a lamp's glass has a material of its own each time it's made: one
## for every colour will do)
static func _plain(b: BaseMaterial3D, seen: Dictionary) -> BaseMaterial3D:
	if b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED or b.albedo_texture != null:
		return b
	var key := [b.albedo_color, b.cull_mode, b.vertex_color_use_as_albedo]
	if not seen.has(key):
		seen[key] = b
	return seen[key]


## The consoles' little lamps blink in a few bunches instead of one by one.
func _bunch(i: Dictionary, under: Node3D, cell: float) -> void:
	var piles := {}
	var seen := {}
	var back := under.global_transform.affine_inverse()
	var left := []
	for e in i.get("blinkers", []):
		var m := e.node as MeshInstance3D
		if m == null or m.mesh == null or m.mesh.get_surface_count() != 1 or not m.get_active_material(0) is BaseMaterial3D:
			left.append(e)
			continue
		var x := back * m.global_transform
		var key := [_plain(m.get_active_material(0), seen), m.layers, floori(x.origin.x / cell), floori(x.origin.z / cell), int(float(e.phase) * 7.0) % 3]
		if not piles.has(key):
			piles[key] = [e, SurfaceTool.new()]
		(piles[key][1] as SurfaceTool).append_from(m.mesh, 0, x)
		m.mesh = null
	for key in piles:
		var m := MeshInstance3D.new()
		var st: SurfaceTool = piles[key][1]
		st.set_material(key[0])
		m.mesh = st.commit()
		m.layers = key[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(m)
		left.append({"node": m, "speed": piles[key][0].speed, "phase": piles[key][0].phase})
	i.blinkers = left


static func _is_wall(n: Node, top: Node) -> bool:
	while n != null and n != top:
		var called := String(n.name)
		if called.begins_with("Wall") or called.begins_with("Platform"):
			return true
		n = n.get_parent()
	return false


func _melt(under: Node3D, cell: float, leave: Dictionary) -> void:
	var piles := {}
	var seen := {}
	var back := under.global_transform.affine_inverse()
	var next: Array[Node] = [under]
	while not next.is_empty():
		var n: Node = next.pop_back()
		if leave.has(n) or n is Label3D or n is TrooperRig or n is HoloMap or n is BoneAttachment3D or n.is_in_group(EmptyBeds.GROUP) or n is Node3D and not (n as Node3D).visible:
			continue
		next.append_array(n.get_children())
		var m := n as MeshInstance3D
		if m == null or m.mesh == null or m.skin != null or m.transparency > 0.0 or m.material_overlay != null:
			continue
		var x := back * m.global_transform
		if x.basis.determinant() <= 0.0:
			continue
		var all := x * m.get_aabb()
		var mid := all.get_center()
		# (walls, floors and ceilings stand behind their lamps: no shadow of theirs is ever seen)
		var cast := m.cast_shadow
		if all.position.y > 2.35 or all.end.y < 0.1 or all.size.y > 2.3 and maxf(all.size.x, all.size.z) > 1.2 or _is_wall(m, under):
			cast = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paints := []
		for i in m.mesh.get_surface_count():
			var b := m.get_active_material(i) as BaseMaterial3D
			if b == null or b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or b.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or b.grow:
				paints = []
				break
			paints.append(_plain(b, seen))
		var a := m.mesh as ArrayMesh
		for i in paints.size():
			var key := [paints[i], a.surface_get_format(i) & 0xff if a != null else 0, cast, m.layers, floori(mid.x / cell), floori(mid.z / cell)]
			if not piles.has(key):
				piles[key] = []
			piles[key].append([m, i, x])
	# (a piece goes only if every surface of it does)
	var into := {}
	var gone := {}
	for key in piles:
		var where := [key[2], key[3], key[4], key[5]]
		if not into.has(where):
			into[where] = ArrayMesh.new()
		var st := SurfaceTool.new()
		for e in piles[key]:
			st.append_from((e[0] as MeshInstance3D).mesh, e[1], e[2])
			gone[e[0]] = true
		st.set_material(key[0])
		st.commit(into[where])
	for m: MeshInstance3D in gone:
		m.mesh = null
	for where in into:
		var m := MeshInstance3D.new()
		m.mesh = into[where]
		m.cast_shadow = where[0]
		m.layers = where[1]
		under.add_child(m)


func _noises() -> void:
	for wall in [1.0, 7.0]:
		RoomSound.spot("console_work", _war[0], RoomDressing.wall_out(wall) * (RoomDressing.RADIUS - 0.6) + Vector3(0, 1.1, 0), 1.2, 6.5)
	if info.has("tank"):
		RoomSound.spot("bacta_tank", info.med, (info.med as Node3D).to_local(info.tank) if is_inside_tree() else Vector3.ZERO, 1.2, 9.0)
	if info.has("cook"):
		RoomSound.spot("pot_boil", info.mess, (info.mess as Node3D).to_local(info.cook.pot) if is_inside_tree() else Vector3.ZERO, 1.2, 8.0)


# ---------------------------------------------------------------- where people stand

## A mark at `at` that looks at `to`.
func _spot(called: String, at: Vector3, to: Vector3) -> void:
	mark(called, at, rad_to_deg(atan2(to.x - at.x, to.z - at.z)))


## ... and one he does something at by himself: sits, leans, works.
func _seat(called: String, at: Vector3, to: Vector3, clip := "sitting_idle", kind := "sit") -> void:
	_spot(called, at, to)
	_seats[called] = {"kind": kind, "clip": clip}


func _marks() -> void:
	var y := RoomDressing.DAIS_H
	# --- the war room
	for i in 8:
		var a := i * TAU / 8.0
		_spot("table_%d" % (i + 1), Vector3(sin(a) * 1.68, y, cos(a) * 1.68), Vector3.ZERO)
	_spot("window_1", Vector3(-1.7, 0, -7.0), Vector3(-1.9, 0, -12))
	_spot("window_2", Vector3(0.0, 0, -7.0), Vector3(0, 0, -12))
	_spot("window_3", Vector3(1.5, 0, -7.05), Vector3(1.9, 0, -12))
	_spot("lift", Vector3(0, 0, 6.7), Vector3.ZERO)
	_spot("lift_work", Vector3(1.42, 0, 7.35), Vector3(1.9, 0, 9.0))
	_spot("lift_2", Vector3(1.05, 0, 6.95), Vector3.ZERO)
	_spot("lift_3", Vector3(-1.05, 0, 6.9), Vector3.ZERO)
	_spot("in_lift", Vector3(0.0, 0, 9.75), Vector3.ZERO)
	_spot("in_lift_2", Vector3(0.75, 0, 10.15), Vector3(0.5, 0, 0))
	_spot("in_lift_3", Vector3(-0.75, 0, 10.2), Vector3(-0.5, 0, 0))
	_spot("rack", RoomDressing.wall_out(5) * 7.25, RoomDressing.wall_out(5) * 9.0)
	_seat("bank", Vector3(-7.2, 0, 0.75), Vector3(-9, 0, 0.75), "walk/console", "work")
	_seat("desk", Vector3(7.2, 0, 0.6), Vector3(9, 0, 0.6), "walk/console", "work")
	var out3 := RoomDressing.wall_out(3)
	var along3 := RoomDressing.wall_along(3)
	_seat("crate", out3 * 7.62 + along3 * 0.45 + Vector3(0, 0.34, 0), Vector3.ZERO)
	_spot("side_door", ax(1.95, 7.3), ax(1.95, 0))
	_spot("mess_door", ms(2.1, 7.2), Vector3.ZERO)
	_spot("post_minks", Vector3(2.0, y, -1.1), Vector3.ZERO)
	_seat("post_chime", Vector3(-0.91, y, -0.91), Vector3.ZERO, "unarmed_idle", "work")       # (his hands: _men_type)
	for e in [["vale", 1.0, 0.35], ["bell", 7.0, -0.45]]:
		var o := RoomDressing.wall_out(e[1])
		var at := o * (RoomDressing.RADIUS - 1.12) + RoomDressing.wall_along(e[1]) * float(e[2])
		_seat("post_" + String(e[0]), at, at + o, "walk/console", "work")
	_spot("post_hunker", Vector3(-1.7, 0, -7.35), Vector3(-2.4, 0, -10.3))
	var peg: Dictionary = info.get("watch_peg", {})
	var soi: Vector3 = peg.get("post", RoomDressing.wall_out(5) * 6.7)
	_spot("post_soi", soi, soi + (peg.get("way", -soi) as Vector3))
	# --- the scenes on the way to Christophsis (story/veteran)
	marks["holo"] = Transform3D(Basis.IDENTITY, Vector3(0, 2.10, 0))             # a caller's face over the table, to look at
	marks["papers"] = Transform3D(Basis.IDENTITY, Vector3(0, 1.88, 0))
	marks["papers_box"] = Transform3D(Basis(Vector3.UP, 2.09), Vector3(-2.95, 0, 3.05))
	_spot("by_box", Vector3(-2.52, 0, 2.62), Vector3(-2.95, 0, 3.05))            # before it, to pick it up
	_spot("over_table", Vector3(-1.29, RoomDressing.DAIS_H, 0), Vector3.ZERO)       # ... and to put it down: right at the table's edge
	marks["box_table"] = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.62, 0.896, 0.0))     # on the flat ring inside its rim
	_spot("behind_1", Vector3(1.55, 0, 2.95), Vector3.ZERO)                      # a second row round the table
	_spot("behind_2", Vector3(3.62, 0, 1.15), Vector3.ZERO)
	# --- the corridor
	for i in 4:
		_spot("hall_%d" % (i + 1), ax(1.95, [9.3, 11.0, 12.7, 14.3][i]), ax(1.95, 20.0))
	_spot("hall_side", ax(2.3, 13.3), ax(1.0, 12.5))
	_spot("records", ax(1.98, RoomDressing.RECORDS_Z), ax(0, RoomDressing.RECORDS_Z))
	# --- the bunk room
	_spot("bunks_out", ax(1.75, 12.5), ax(-2, 12.5))
	_spot("bunks_in", ax(0.35, 12.3), ax(-3, 12.9))
	_spot("bunks_in_2", ax(0.3, 13.15), ax(-3, 12.9))
	_spot("past_stool_1", ax(-0.95, 14.17), ax(-4, 14.17))        # between it and the bunks, with room for a bag in his hand
	_spot("past_stool_2", ax(-1.75, 14.17), ax(-4, 14.17))
	_spot("bunks_1", ax(-0.35, 11.35), ax(-1.6, 13.5))
	_spot("bunks_2", ax(-2.9, 13.7), ax(-1.0, 12.4))
	_spot("bunks_3", ax(-3.4, 11.5), ax(-2.0, 13.5))
	_spot("bunks_4", ax(-4.1, 13.5), ax(-1.0, 13.0))
	_spot("bunks_6", ax(-4.0, 11.25), ax(-2.4, 13.6))        # out of the picture, whichever bunk it's of
	_spot("bunks_5", ax(-6.3, 12.4), ax(-3.0, 13.0))
	_spot("boots", ax(-2.35, 13.95), ax(-1.72, 14.12))
	for k in EmptyBeds.BUNKS.size():
		var bed: Dictionary = info.beds[k + 1]            # (0 is the medbay's table)
		for row in 2:
			var id := _short(EmptyBeds.BUNKS[k][row])
			var xf: Transform3D = bed.bed
			if row == 0:
				var before: Vector3 = (bed.face - bed.at).normalized()
				# (... clear of the knees of whoever sits on the one below)
				var beside := Vector2(-0.30, -0.78) if id == "plasma" else (Vector2(0.15, -0.45) if k == RoomDressing.BUNK_CORNER else Vector2(0.15, 0.80))
				_spot("bunk_" + id, bed.at + before * 0.60 + xf.basis.x * beside.x, xf.origin)
				_spot("near_" + id, bed.at + before * 0.60 + xf.basis.x * beside.y, xf.origin)
				_spot("foot_" + id, bed.at + before * 0.60 - xf.basis.x * 0.28, xf.origin)
				xf.origin.y += 1.28
			else:
				# (who comes over to Cider sits down on the side he comes from; in the corner
				# there's only room for one)
				var by := Vector2(0.66, -0.06) if id == "cider" else Vector2(0.0, 0.72)
				_seat("bunk_" + id, bed.at + xf.basis.x * by.x, bed.face + xf.basis.x * by.x)
				_seats["bunk_" + id].bow = RoomDressing.BUNK_BOW
				if k != RoomDressing.BUNK_CORNER:
					_seat("bunk_%s_2" % id, bed.at + xf.basis.x * by.y, bed.face + xf.basis.x * by.y)
					_seats["bunk_%s_2" % id].bow = RoomDressing.BUNK_BOW
				# before him, and the mattress itself
				var out: Vector3 = (bed.face - bed.at).normalized()
				# (Cider's: between him and the end of the bench)
				var stands := Vector2(by.x - 0.55, 0.83) if id == "cider" else Vector2(by.x - 0.30, 1.06)
				_spot("by_" + id, bed.at + xf.basis.x * stands.x + out * stands.y, bed.at + xf.basis.x * by.x)
				marks["on_bunk_" + id] = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, 0.035, 0))
			_bed("lie_" + id, xf, bed)
	var cards := ax(-1.65, 12.55)
	_seat("stool_1", ax(-2.45, 12.4, 0.2), cards)
	# (half turned from the table, to the door: his book has room on his knees)
	var stool := ax(-1.5, 13.45, 0.2)
	_seat("stool_2", stool, stool + (cards - Vector3(stool.x, cards.y, stool.z)).rotated(Vector3.UP, STOOL_TURN))
	for e in [["card_1", -0.75, 12.35], ["card_2", -1.45, 11.6], ["card_3", -2.35, 11.75], ["card_4", -0.75, 13.15]]:
		_spot(e[0], ax(e[1], e[2]), cards)
	for i in 3:
		var z := RoomDressing.BUNK_BENCH.z + (i - 1) * 0.55
		_seat("bench_%d" % (i + 1), ax(-5.33, z), ax(-2.0, z))
	# --- the lockers
	_spot("lockers_out", ax(2.2, 11.75), ax(5, 11.75))
	_spot("lockers_in", ax(3.5, 11.75), ax(6, 12.2))
	_spot("lockers_1", ax(5.9, 11.2), ax(4.5, 12.4))
	_spot("lockers_2", ax(4.0, 13.9), ax(4.9, 12.0))
	_spot("lockers_3", ax(5.8, 13.6), ax(4.0, 12.4))
	for i in 3:
		_seat("lock_seat_%d" % (i + 1), ax(4.8, 11.6 + i * 0.8), ax(2.0, 11.6 + i * 0.8))
	_spot("mirror", ax(4.42, 13.95), ax(4.95, 14.7))       # (beside the bench, not in it)
	_spot("locker", ax(5.89, 13.25), ax(7.0, 13.25))
	_spot("rifles", ax(3.75, 10.4), ax(3.0, 10.4))
	_seat("post_rook", ax(6.31, 10.55), ax(5.0, 10.55), "leaning", "lean")
	# --- Rook's story (story/ridge): before whoever sits on the bench, and by the rack with his back to the door
	_spot("lock_before", ax(3.85, 12.4), ax(4.8, 12.4))
	_spot("lock_in", ax(3.55, 12.10), ax(3.8, 10.7))
	_spot("lock_rack", ax(3.78, 10.62), ax(3.0, 10.35))
	_spot("by_chime", Vector3(-1.72, 0, -1.62), Vector3(-0.8, 0, -0.75))
	_spot("ridge_vale", Vector3(0.10, y, -1.72), Vector3(0.0, 0, 0))              # Vale with his folder, and beside him
	_spot("ridge_rook", Vector3(1.12, y, -1.48), Vector3(0.0, 0, 0))
	# --- the medbay
	_spot("med_out", ax(1.95, 14.5), ax(1.95, 18))
	_spot("med_in", ax(1.95, 16.4), ax(1.6, 19))
	_spot("med_1", ax(1.6, 17.7), ax(-0.2, 17.3))
	_spot("med_2", ax(2.9, 18.2), ax(1.2, 19.6))
	_spot("med_3", ax(3.7, 19.3), ax(1.2, 19.6))
	var exam := ax(-0.2, 17.25)
	_seat("exam_sit", ax(0.05, 17.37, 0.18), ax(0.05, 20.0))
	_spot("exam_right", ax(0.2, 18.12), exam)
	_spot("exam_left", ax(-0.65, 18.1), exam)
	_spot("exam_foot", ax(1.2, 17.35), exam)
	_spot("exam_chat", ax(-0.3, 18.5), ax(0.05, 17.37))
	var hx := ax(0, 0)
	var ex := Transform3D(Basis((ax(-1, 0) - hx).normalized(), Vector3.UP, (ax(0, -1) - hx).normalized()), exam + Vector3(0.0, 0.6, 0.0))
	_bed("exam_lie", ex, {"at": ax(0.2, 18.12), "face": ax(0.2, 20.0), "hat": ax(0.62, 18.0), "pack": ax(1.0, 17.9)})
	var table: Dictionary = info.beds[0]
	_bed("scan_lie", table.bed, table)
	var op := ax(1.15, 19.65)
	_seat("scan_sit", ax(1.3, 19.42, 0.58), ax(1.3, 16.0))
	_spot("scan_left", ax(1.1, 20.52), op)
	_spot("scan_right", ax(1.0, 18.85), ax(0.45, 19.65))
	_spot("scan_right_2", ax(1.95, 18.8), op)
	_spot("scan_head", ax(-0.2, 19.6), op)
	_spot("scan_foot", ax(2.5, 19.6), op)
	_seat("terminal", ax(3.3, 19.93), ax(3.3, 21.5), "unarmed_idle", "work")       # (his hands: _men_type)
	_spot("screen", ax(2.25, 19.95), ax(2.9, 21.2))
	_spot("tank", ax(3.95, 19.45), ax(4.75, 20.6))
	_spot("cabinet", ax(4.25, 17.1), ax(5.6, 17.0))
	_spot("post_cider", ax(0.55, 18.5), ax(0.05, 17.4))
	_seat("post_marker", ax(0.05, 17.37, 0.18), ax(0.05, 20.0))
	# --- the mess
	_spot("mess_in", ms(2.1, 9.7), ms(0.5, 13.0))
	_spot("mess_a", ms(2.2, 11.4), ms(0.5, 12.0))
	_spot("mess_b", ms(-1.2, 13.0), ms(0.5, 11.0))
	_spot("mess_c", ms(1.6, 13.0), ms(-1.0, 12.0))
	for i in info.mess_seats.size():
		var s: Array = info.mess_seats[i]
		_seat("mess_%d" % (i + 1), ms(s[0].x, s[0].z, s[0].y), ms(s[1].x, s[1].z))
	for i in 3:
		_spot("hatch_%d" % (i + 1), ms(3.08, [12.3, 11.4, 13.3][i]), ms(4.4, [12.3, 11.4, 13.3][i]))
	_spot("mess_box", ms(0.8, 15.15), ms(1.49, 15.15))                          # the middle of the last table (home.txt)
	_spot("cook", info.cook.at, info.cook.face)
	_spot("mess_serve", ms(-1.02, 16.94), ms(0.33, 15.84))
	_spot("drinks", ms(2.4, 16.45), ms(3.65, 16.45))
	_spot("mess_window", ms(-1.5, 16.85), ms(-1.5, 20.0))
	# --- the cockpit
	for e in [["pilot", ShipDecks.PILOT], ["copilot", ShipDecks.COPILOT]]:
		_seat(e[0], COCKPIT_AT + (e[1] as Vector3), COCKPIT_AT + (e[1] as Vector3) + Vector3(0, 0, -3), "sitting_idle", "pilot")
	for e in [["behind_pilot", -0.72, -0.55, -0.6, -4.0], ["behind_copilot", 0.78, -0.55, 0.6, -4.0], ["cockpit_lift", 0.0, 2.1, 0.0, -4.0], ["cockpit_mid", 0.1, 0.75, -0.5, -4.0], ["in_cockpit_lift", 0.0, 4.2, 0.0, 0.0]]:
		_spot(e[0], COCKPIT_AT + Vector3(e[1], 0, e[2]), COCKPIT_AT + Vector3(e[3], 0, e[4]))
	for s in [-1.0, 1.0]:
		_seat("nav" if s < 0.0 else "systems", COCKPIT_AT + Vector3(s * 1.32, 0, 0.62), COCKPIT_AT + Vector3(s * 2.2, 0, 0.62), "walk/console", "work")
	# --- the brig
	var cell := BRIG_AT + CELL
	_spot("cell", cell + Vector3(0, 0.09, -0.05), cell + Vector3(0, 0, 3.0))
	_seat("cell_sit", cell + Vector3(0.06, 0.09, -0.30), cell + Vector3(0.1, 0, 3.0))
	_spot("cell_front", cell + Vector3(0.1, 0, 1.75), cell)
	_spot("cell_left", cell + Vector3(-1.15, 0, 1.4), cell)
	_spot("cell_right", cell + Vector3(1.2, 0, 1.45), cell)
	_spot("cell_back", cell + Vector3(-1.75, 0, 0.6), cell)
	_spot("guard", BRIG_AT + Vector3(1.55, 0, 2.55), cell)
	_seat("brig_desk", BRIG_AT + Vector3(-1.62, 0, 1.45), BRIG_AT + Vector3(-3, 0, 1.45), "walk/console", "work")
	_seat("brig_bench", BRIG_AT + Vector3(2.26, 0, 1.2), BRIG_AT + Vector3(0, 0, 1.0))
	_spot("brig_in", BRIG_AT + Vector3(0, 0, 2.2), cell)
	_spot("brig_lift", BRIG_AT + Vector3(0, 0, 4.4), cell)
	# where your eyes are on a seat or in a bed: [view seat pilot_eyes]
	for k in _seats:
		var x: Transform3D = (marks[k] as Transform3D).orthonormalized()
		if _seats[k].kind == "lie":
			var bed: Transform3D = (_seats[k].bed.bed as Transform3D).orthonormalized()
			var to := (Vector3.UP * 0.8 - bed.basis.x * 0.6).normalized()
			marks[k + "_eyes"] = Transform3D(Basis.looking_at(-to, Vector3.UP), bed * Vector3(0.66, 0.24, 0))
		else:
			marks[k + "_eyes"] = x * Transform3D(Basis.IDENTITY, Vector3(0, 1.19 if _seats[k].kind in ["sit", "pilot"] else HubWalk.EYE, 0.1))
	for id in ["minks", "chime", "vale", "bell", "soi", "rook", "cider", "marker", "hunker"]:
		_posts[id] = "post_" + id
		marks[id] = marks["post_" + id]


## Tessek is "soi" to a story.
static func _short(id: String) -> String:
	return {"tessek": "soi", "torque": "bell", "pike": "cider", "sully": "marker"}.get(id, id)


## A bed to lie in: `x` is the middle of its mattress, the pillow towards x+.
func _bed(called: String, x: Transform3D, bed: Dictionary) -> void:
	var d := bed.duplicate()
	d.bed = x
	marks[called] = _in_bed(d)
	_seats[called] = {"kind": "lie", "clip": _lie_clip(d), "bed": d}


# ---------------------------------------------------------------- the cameras

## A stretch of floor as boxes for a camera: `corners` round it, in the ship's
## space. (Boxes don't turn, and the corridor's rooms stand askew.)
static func area(corners: Array, step := 0.5) -> Array:
	var out := []
	var z0 := INF
	var z1 := -INF
	for c: Vector3 in corners:
		z0 = minf(z0, c.z)
		z1 = maxf(z1, c.z)
	var n := maxi(1, ceili((z1 - z0) / step))
	var tall := (z1 - z0) / n
	for i in n:
		var z := z0 + tall * (i + 0.5)
		var x0 := INF
		var x1 := -INF
		for k in corners.size():
			var a: Vector3 = corners[k]
			var b: Vector3 = corners[(k + 1) % corners.size()]
			if (a.z <= z) == (b.z <= z):
				continue
			var x := lerpf(a.x, b.x, (z - a.z) / (b.z - a.z))
			x0 = minf(x0, x)
			x1 = maxf(x1, x)
		if x1 > x0:
			out.append(AABB(Vector3(x0, -1, z0 + tall * i), Vector3(x1 - x0, 6, tall)))
	return out


static func _annex_area(x0: float, x1: float, z0: float, z1: float) -> Array:
	return area([ax(x0, z0), ax(x1, z0), ax(x1, z1), ax(x0, z1)])


func _cameras() -> void:
	var r := RoomDressing.RADIUS / cos(PI / 8.0)
	var ring := []
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		ring.append(Vector3(sin(a) * r, 0, cos(a) * r))
	var war := area(ring, 0.7)
	var by_lift := [AABB(Vector3(-3.4, -1, 4.2), Vector3(6.8, 6, 7.2))] + area([ax(-2.5, 6.2), ax(3.6, 6.2), ax(3.6, 8.55), ax(-2.5, 8.55)], 0.7)
	camera("lift", Vector3(-3.1, 3.0, 0.6), "lead", 52.0, by_lift)
	camera("war", Vector3(3.35, 3.2, 6.2), "lead", 50.0, war)
	camera("hall", ax(1.42, 9.05, 2.62), "lead", 58.0, _annex_area(1.0, 2.9, 10.6, 15.4))
	camera("hall_back", ax(1.42, 14.75, 2.6), "lead", 58.0, _annex_area(1.0, 2.9, 8.5, 10.6))
	camera("bunks", ax(-3.95, 11.3, 2.64), "lead", 58.0, _annex_area(-4.6, 1.0, 9.9, 15.6))
	camera("bunks_far", ax(0.45, 13.5, 2.62), "lead", 54.0, _annex_area(-8.3, -4.6, 9.9, 15.6))
	camera("lockers", ax(5.4, 14.7, 2.62), "lead", 60.0, _annex_area(2.9, 7.1, 9.7, 15.1))
	camera("med", ax(4.6, 16.25, 2.62), "lead", 60.0, _annex_area(-1.5, 5.5, 15.4, 21.4))
	camera("mess", Vector3(10.5, 2.72, 4.15), "lead", 56.0, AABB(Vector3(8.6, -1, -4.6), Vector3(12.0, 6, 9.4)))
	camera("cockpit", COCKPIT_AT + Vector3(1.95, 2.25, 2.75), "lead", 62.0, AABB(COCKPIT_AT + Vector3(-2.6, -1, -3.4), Vector3(5.2, 6, 8.8)))
	camera("brig", BRIG_AT + Vector3(2.3, 2.62, 2.85), "lead", 58.0, AABB(BRIG_AT + Vector3(-3, -1, -3.5), Vector3(6, 6, 9.5)))
	# --- for a talk
	camera("table", Vector3(2.5, 2.75, 4.4), Vector3(-0.25, 1.0, -0.4), 50.0)
	# (you go down before the lift's side of the table, in a black cloak and little light: a lamp of its own)
	camera("down", Vector3(1.9, 1.45, 3.6), Vector3(-0.1, 0.8, 1.6), 50.0)
	_down = ShipKit.lamp(self, Vector3(1.1, 2.3, 2.9), Color("b4ccff"), 0.0, 4.0, false)
	_down.light_cull_mask = YOURS
	_behind_you = ShipKit.spot(self, Vector3(2.5, 3.0, -1.3), Vector3(0.0, 1.2, 1.7), Color("c4d8ff"), 0.0, 34.0, 8.0, false)
	_behind_you.light_cull_mask = YOURS
	camera("table_low", Vector3(1.9, 1.72, 2.95), Vector3(-0.5, 1.4, -0.7), 48.0)
	camera("table_far", Vector3(-3.3, 2.6, -3.6), Vector3(0.3, 1.05, 0.4), 50.0)
	camera("war_low", Vector3(-3.9, 1.9, 5.0), Vector3(0.9, 1.1, -0.6), 52.0)
	camera("box", Vector3(0.9, 1.75, 5.7), Vector3(-1.7, 1.05, 2.4), 48.0)
	camera("desk", Vector3(7.3, 1.85, -1.75), Vector3(6.4, 1.45, 0.7), 54.0)
	camera("bank", Vector3(-7.3, 1.85, -1.75), Vector3(-5.6, 1.4, 0.75), 54.0)
	camera("bank_2", Vector3(-4.85, 2.0, 3.65), Vector3(-7.75, 1.3, 0.35), 50.0)
	camera("window", Vector3(2.6, 1.95, -3.9), Vector3(-0.6, 1.45, -7.4), 52.0)
	camera("call", Vector3(0, 1.74, 2.45).rotated(Vector3.UP, -0.5), Vector3(0, TOP + 0.57, 0), 46.0)
	var facing := func(p: Vector3) -> Vector3: return p.rotated(Vector3.UP, -0.5)             # (a caller looks at "call")
	camera("call_odom", facing.call(Vector3(0, 1.78, 2.80)), facing.call(Vector3(0, 1.72, 0)), 48.0)
	camera("call_close", facing.call(Vector3(0.10, 2.06, 1.66)), facing.call(Vector3(0.02, 1.93, 0)), 40.0)
	camera("call_side", facing.call(Vector3(-1.95, 2.08, 1.35)), facing.call(Vector3(0.0, 1.84, 0.1)), 44.0)
	camera("soi", Vector3(-4.1, 1.72, -0.40), Vector3(-6.6, 1.32, 0.72), 46.0)
	camera("call_back", facing.call(Vector3(1.35, 2.25, -2.75)), facing.call(Vector3(-0.15, 1.62, 1.0)), 50.0)
	camera("papers", Vector3(-0.02, 1.98, 1.30), Vector3(0.0, 1.93, -0.1), 60.0)
	camera("papers_low", Vector3(1.28, 1.74, 1.85), Vector3(-0.5, 1.60, 0.30), 52.0)
	camera("chime", Vector3(1.0, 1.72, -2.35), Vector3(-0.9, 1.40, -0.55), 48.0)
	camera("minks", Vector3(0.35, 1.70, 2.9), Vector3(1.35, 1.34, 0.0), 44.0)
	camera("papers_back", Vector3(2.6, 2.3, -2.35), Vector3(-0.05, 1.42, 0.60), 50.0)
	camera("vale_says", Vector3(1.55, 1.72, 1.15), Vector3(-0.05, 1.38, -1.9), 38.0)
	camera("lift_work", Vector3(-1.1, 1.65, 4.6), Vector3(1.35, 0.85, 7.4), 40.0)
	camera("trays", ms(2.53, 13.75, 1.62), ms(0.13, 15.25, 0.92), 48.0)
	camera("trays_close", ms(1.63, 14.25, 1.45), ms(-0.07, 15.15, 0.98), 42.0)
	camera("roll", ms(-1.37, 13.05, 1.95), ms(0.93, 15.6, 0.98), 52.0)
	camera("roll_men", ms(2.13, 14.55, 1.52), ms(-0.22, 15.2, 1.02), 50.0)
	camera("roll_piton", ms(-0.57, 14.62, 1.42), ms(1.48, 15.62, 1.06), 46.0)
	camera("roll_discs", ms(1.16, 14.72, 1.24), ms(0.8, 15.17, 0.77), 40.0)
	cams["roll_discs"].thing = true
	camera("bar", ms(1.23, 14.75, 1.44), ms(0.02, 15.13, 1.02), 34.0)
	camera("rifle_two", ax(3.95, 13.75, 1.62), ax(4.62, 12.3, 0.82), 46.0)
	camera("lock_two", ax(4.28, 10.35, 1.52), ax(4.30, 12.4, 1.13), 52.0)
	camera("lock_two_b", ax(4.32, 14.25, 1.52), ax(4.31, 12.4, 1.11), 52.0)
	camera("lock_him", ax(5.75, 13.35, 1.52), ax(3.75, 12.2, 1.42), 38.0)
	camera("lock_you", ax(3.35, 11.05, 1.66), ax(4.75, 12.5, 1.02), 42.0)
	camera("lock_rack", ax(5.75, 13.35, 2.05), ax(3.6, 10.9, 1.05), 50.0)
	camera("lock_lap", ax(4.05, 13.05, 1.42), ax(4.62, 12.32, 0.72), 40.0)
	camera("lamp", Vector3(0.06, 1.27, 0.24), Vector3(-0.68, 1.33, -0.80), 42.0)
	camera("ridge_vale", Vector3(0.30, 1.66, 0.45), Vector3(0.20, 1.36, -1.70), 34.0)
	camera("ridge_rook", Vector3(0.55, 1.68, -0.62), Vector3(-1.15, 1.42, 1.15), 38.0)
	camera("ridge_pair", Vector3(-0.31, 1.70, 0.64), Vector3(0.64, 1.36, -1.62), 42.0)
	camera("ridge_out", Vector3(-1.40, 1.70, 4.20), Vector3(-0.85, 1.30, 0.0), 48.0)
	var va: Transform3D = marks.ridge_vale                 # (as Vale sees it, and as Rook does)
	var ro := (marks.ridge_rook as Transform3D).looking_at(Vector3(va.origin.x, (marks.ridge_rook as Transform3D).origin.y, va.origin.z), Vector3.UP, true)
	camera("ridge_page", va * Vector3(-0.06, 1.72, 0.22), va * Vector3(-0.075, 1.10, 0.345), 33.0)
	camera("ridge_sheet", ro * Vector3(-0.08, 1.60, 0.25), ro * Vector3(-0.08, 1.06, 0.36), 34.0)
	for close in ["ridge_page", "ridge_sheet"]:
		cams[close].thing = true
	camera("bunks_rook", ax(-1.70, 13.30, 1.68), ax(0.40, 12.25, 1.46), 38.0)
	camera("early", ax(0.15, 11.75, 1.82), ax(-2.35, 13.75, 1.28), 46.0)
	camera("hall_door", ax(1.35, 10.9, 1.75), ax(2.0, 14.6, 1.35), 50.0)
	camera("cards", ax(-3.45, 11.35, 1.85), ax(-1.35, 12.95, 1.0), 54.0)
	# Minks at the card table with his book: over his shoulder, and down on the page.
	var m: Transform3D = marks.stool_2
	camera("book", m * Vector3(0.62, 1.45, 0.35), m * Vector3(0.0, 0.75, 0.25), 40.0)
	camera("names", m * Vector3(0.44, 1.56, 0.19), m * Vector3(0.07, 0.64, 0.38), 24.0)
	camera("marker_bunk", ax(-1.55, 12.75, 1.9), ax(-0.35, 15.1, 1.45), 56.0)
	camera("boots", ax(-3.0, 12.7, 1.6), ax(-1.72, 14.12, 2.25), 50.0)
	camera("mirror", ax(6.0, 12.75, 1.68), ax(4.72, 14.35, 1.38), 46.0)
	camera("cider_bunk", ax(-3.01, 11.7, 1.85), ax(-4.91, 14.3, 1.0), 52.0)
	camera("cider_side", ax(-2.78, 13.2, 1.6), ax(-4.93, 13.95, 1.02), 47.0)
	camera("finch_bunk", ax(-3.75, 12.7, 1.72), ax(-2.4, 14.4, 1.15), 52.0)
	camera("bunks_door", ax(-2.9, 11.5, 1.8), ax(0.8, 12.75, 1.35), 50.0)
	camera("exam", ax(1.75, 18.75, 1.7), ax(-0.2, 17.72, 1.08), 50.0)
	camera("scan", ax(2.75, 18.35, 1.9), ax(0.95, 19.75, 1.15), 52.0)
	camera("screen", ax(2.9, 20.18, 1.795), ax(2.9, 21.0, 1.795), 47.0)      # (its last line clear of the words along the bottom)
	cams["screen"].thing = true
	cams["boots"].thing = true
	camera("screen_men", ax(1.55, 18.35, 1.8), ax(2.95, 20.9, 1.6), 46.0)
	camera("cell", BRIG_AT + Vector3(1.65, 1.75, 2.2), BRIG_AT + CELL + Vector3(-0.1, 1.2, 0.3), 50.0)
	camera("cell_low", BRIG_AT + Vector3(0.85, 1.3, 1.95), BRIG_AT + CELL + Vector3(-0.1, 1.38, 0.2), 46.0)
	camera("cell_out", BRIG_AT + Vector3(-1.75, 1.62, -1.25), BRIG_AT + Vector3(0.35, 1.3, 0.75), 54.0)
	camera("cell_in", BRIG_AT + CELL + Vector3(0.4, 1.98, -0.55), BRIG_AT + Vector3(0.0, 1.3, 1.2), 54.0)
	camera("seats", COCKPIT_AT + Vector3(0.1, 1.75, 0.55), COCKPIT_AT + Vector3(-0.35, 1.15, -2.2), 60.0)
	camera("seats_front", COCKPIT_AT + Vector3(0.62, 1.72, -2.85), COCKPIT_AT + Vector3(-0.1, 1.12, -1.0), 58.0)
	camera("yards", COCKPIT_AT + Vector3(0.0, 1.95, -3.45), COCKPIT_AT + Vector3(0.0, -3.6, -118.0), 36.0)
	cams["yards"].thing = true
	camera("hatch", ms(0.9, 11.1, 1.8), ms(3.6, 12.7, 1.3), 52.0)
	camera("mess_table", ms(-0.92, 12.9, 1.75), ms(0.63, 10.7, 0.95), 52.0)


# ---------------------------------------------------------------- light

func _light_parts() -> void:
	for l: Light3D in find_children("*", "Light3D", true, false):
		if l.light_cull_mask == 1 << 1:
			continue                       # (the planet's sun)
		var at := l.global_position
		var in_ := room_of(at)
		if l == info.get("window_glow"):
			in_ = "window"
		elif at.distance_to(Vector3(0, HOLO_Y, 0)) < 0.1:
			in_ = "table"
		_lamps.append({"l": l, "e": l.light_energy, "col": l.light_color, "in": in_, "shadow": LampShadows.throws(l)})
	for p: ReflectionProbe in find_children("*", "ReflectionProbe", true, false):
		_probes.append([p, p.ambient_color_energy, p.intensity, p.ambient_color])


## The lit panes, strips and buttons share their paint with the hub's own
## rooms: here they get paint of their own, the first time it matters.
func _own_glows() -> void:
	if not _glows.is_empty():
		return
	var mine := {}
	for m: MeshInstance3D in _table.find_children("*", "MeshInstance3D", true, false) if _table != null else []:
		for i in m.mesh.get_surface_count() if m.mesh != null else 0:
			var b := m.get_active_material(i) as BaseMaterial3D
			if b != null and b.emission_enabled:
				b = b.duplicate()
				m.set_surface_override_material(i, b)
				_table_paint.append([b, b.emission_energy_multiplier])
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or _is_man(m):
			continue
		if m.material_override is ShaderMaterial and m.mesh is QuadMesh:
			_screens.append(m)
		for i in (1 if m.material_override != null else m.mesh.get_surface_count()):
			var src := m.material_override if m.material_override != null else m.get_active_material(i)
			var b := src as StandardMaterial3D
			if b == null or b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			if not mine.has(b):
				mine[b] = b.duplicate()
				_glows.append({"mat": mine[b], "col": b.albedo_color})
			if m.material_override != null:
				m.material_override = mine[b]
			else:
				m.set_surface_override_material(i, mine[b])
	for l: Label3D in find_children("*", "Label3D", true, false):
		if not _is_man(l):
			_glows.append({"label": l, "col": l.modulate})


static func _is_man(n: Node) -> bool:
	while n != null:
		if n is TrooperRig or n is HoloMap:
			return true
		n = n.get_parent()
	return false


func lights(called: String, secs := 0.8) -> void:
	if not LIGHTS.has(called) or called == _light_is and secs > 0.0:
		return
	_own_glows()
	_light_from = _light_now()
	_light_is = called
	_light_to = LIGHTS[called]
	_light_secs = maxf(secs, 0.001)
	_light_u = 0.0
	if called in ["off", "red"] and _spare.is_empty():
		_emergency()
	if secs <= 0.0:
		_light_step(1.0)


func _light_now() -> Dictionary:
	if _light_from.is_empty():
		return LIGHTS[_light_is]
	var a := _light_from
	var b := _light_to
	var u := smoothstep(0.0, 1.0, _light_u)
	return {"k": lerpf(a.k, b.k, u), "tint": (a.tint as Color).lerp(b.tint, u), "glow": lerpf(a.glow, b.glow, u), "soft": lerpf(a.soft, b.soft, u), "rim": lerpf(a.rim, b.rim, u),
		"air": (a.air as Color).lerp(b.air, u), "table": lerpf(a.table, b.table, u)}


func _light_step(delta: float) -> void:
	_pulse += delta
	var pulses := _light_is == "red"
	if _light_u >= 1.0 and not pulses:
		return
	_light_u = minf(1.0, _light_u + delta / _light_secs)
	var s := _light_now()
	rim = s.rim
	rim_col = Color("bcd0ff").lerp(Color("ff8a70"), 0.6 if pulses else 0.0)
	var k := float(s.k)
	# (an alarm breathes, well under one a second; power that goes stutters)
	if pulses:
		k *= 0.62 + 0.38 * pow(0.5 + 0.5 * sin(_pulse * 3.2), 1.5)
	elif _light_is in ["low", "off"] and _light_u < 1.0:
		k = maxf(0.0, k - 0.5 * step_(sin(_light_u * 41.0)) * (1.0 - _light_u))
	for e in _lamps:
		var l: Light3D = e.l
		match String(e.in):
			"table":
				l.light_energy = float(e.e) * float(s.table)
			"window":
				# (the stars don't go out: they're all there is then)
				l.light_energy = (1.1 if _out == "canyon" else 0.7) * lerpf(2.6, 1.0, minf(1.0, float(s.k) * 1.4))
			_:
				l.light_energy = float(e.e) * k
				l.light_color = (e.col as Color) * (s.tint as Color)
		l.visible = l.light_energy > 0.004
	for g in _glows:
		var c: Color = g.col
		var t := c * (s.tint as Color)
		t = Color(t.r * s.glow, t.g * s.glow, t.b * s.glow, c.a)
		if g.has("label"):
			(g.label as Label3D).modulate = t
		else:
			(g.mat as StandardMaterial3D).albedo_color = t
	for p in _probes:
		(p[0] as ReflectionProbe).ambient_color_energy = float(p[1]) * float(s.soft)
		(p[0] as ReflectionProbe).ambient_color = (p[3] as Color) * (s.air as Color)
		(p[0] as ReflectionProbe).intensity = float(p[2]) * maxf(float(s.k), 0.12)
	env.ambient_light_energy = _amb * float(s.soft)
	env.ambient_light_color = Color("34435c") * (s.air as Color)
	for m in _table_paint:
		(m[0] as BaseMaterial3D).emission_energy_multiplier = float(m[1]) * float(s.table)
	var works := float(s.table) > 0.1
	if works != _works:
		_works = works
		_over(_above)
	for m: MeshInstance3D in _screens:
		m.visible = float(s.glow) > 0.05
	for l: Light3D in _spare:
		l.visible = _light_is in ["off", "red"]
	if _pipe != null:
		_pipe.light_energy = 2.3 * clampf(1.0 - float(s.k) * 1.5, 0.0, 1.0) * minf(1.0, float(s.k) * 6.0)
		_pipe.visible = _pipe.light_energy > 0.01


static func step_(x: float) -> float:
	return 1.0 if x > 0.0 else 0.0


## Small lamps by the doors that burn when nothing else does.
func _emergency() -> void:
	# (and the warm pipe the boots hang from: it's what lights them at night)
	_pipe = OmniLight3D.new()
	_pipe.light_color = Color("ff9a52")
	_pipe.omni_range = 1.7
	_pipe.omni_attenuation = 1.2
	_pipe.light_cull_mask = A_BIT
	_pipe.visible = false
	add_child(_pipe)
	_pipe.position = ax(EmptyBeds.BOOTS_X - 0.35, EmptyBeds.PIPE_Z - 0.75, 2.5)
	for e in [[Vector3(0, 0.5, 7.4), 1], [Vector3(-6.4, 0.6, -2.0), 1], [Vector3(6.2, 0.6, 2.6), 1], [ax(1.95, 14.6, 0.35), 0], [ax(1.95, 10.2, 0.35), 0],
			[ax(0.3, 11.2, 0.4), 0], [ax(-4.4, 12.0, 0.4), 0], [ax(3.5, 10.9, 0.4), 0], [ax(2.6, 16.4, 0.4), 0], [ax(3.6, 20.2, 0.4), 0], [ms(1.2, 9.4, 0.4), 0], [ms(-1.0, 16.6, 0.4), 0]]:
		var l := ShipKit.lamp(self, e[0], Color("ff5a2a"), 0.75, 4.4, false)
		l.light_cull_mask = A_BIT if e[1] == 0 else 1
		_spare.append(l)


# ---------------------------------------------------------------- outside

func outside(what: String) -> void:
	if what == _out:
		return
	_out = what
	info.erase("canyon")
	RoomDressing.set_outside(info, what == "canyon")
	if what == "dock" and dock == null:
		_dock()
	if dock != null:
		dock.visible = what == "dock"


## She lies in the Bastion's hangar: the far wall of her berth stands outside
## the war room's window.
func _dock() -> void:
	dock = Node3D.new()
	add_child(dock)
	dock.position = Vector3(0, 0, -22.0)
	var wall := worn(Color("5b626d"), 3.4, 0.4, 0.6, 0.25, 0.0)
	var steel := worn(Color("454b55"), 2.2, 0.9, 0.5, 0.4, 0.0)
	var ribs := []
	for i in 6:
		var x := -16.5 + 6.6 * i
		ribs.append([Vector3(1.1, 18, 1.1), Vector3(x, 3, 0.4)])
		ribs.append([Vector3(1.5, 1.0, 1.7), Vector3(x, 5.6, 0.5)])
		shiny(Vector3(0.12, 3.0, 0.06), Vector3(x, 2.6, 0.97), Color("cfe0ff"), 1.7, dock)
	lump([[Vector3(46, 18, 0.6), Vector3(0, 3, -0.3)], [Vector3(46, 0.6, 9.0), Vector3(0, -5.4, 4.0)]], wall, dock, false)
	lump(ribs + [[Vector3(46, 0.7, 0.8), Vector3(0, 5.6, 0.2)], [Vector3(46, 0.35, 1.3), Vector3(0, -0.6, 0.6)], [Vector3(46, 0.08, 0.08), Vector3(0, 0.4, 1.2)], [Vector3(46, 0.08, 0.08), Vector3(0, -0.05, 1.2)],
			[Vector3(0.5, 0.5, 20.0), Vector3(-3.3, 8.6, 9.7)], [Vector3(0.5, 0.5, 20.0), Vector3(9.9, 8.6, 9.7)]], steel, dock, false)      # (the beams go on over the ship)
	lump([[Vector3(46, 0.4, 20.0), Vector3(0, 11.6, 9.7)]], wall, dock, false)
	box(Vector3(46, 0.22, 0.05), Vector3(0, -0.6, 1.28), hazard(0.5, Color("a87a1c")), dock)
	for x in [-7.0, 6.0]:
		ShipKit.lamp(dock, Vector3(x, 4.2, 5.0), Color("c6d6f4"), 5.0, 13.0, false).set_meta("own", true)


# ---------------------------------------------------------------- the holotable

## The star map as the game has it. `mark_`: a world to point out ("lead": the
## one the lead points at).
func _star_map(on: bool, mark_ := "") -> void:
	if on and holo == null:
		holo = HoloMap.new()
		holo.position = Vector3(0, HOLO_Y, 0)
		_war[0].get_parent().add_child(holo)
		_war.append(holo)
	if holo == null:
		return
	_over("map" if on else "")
	if _pin != null:
		_pin.queue_free()
		_pin = null
	if not on or Game.planets.is_empty():
		return
	var id := ""
	var want := String(Game.flags.get("lead_world", "")) if mark_ == "lead" else mark_
	for pid: String in Game.planets:
		if want != "" and (pid.to_lower() == want.to_lower() or String(Game.planets[pid].get("name", "")).to_lower() == want.to_lower()):
			id = pid
	holo.selected_planet = id
	holo.refresh()
	if id == "":
		return
	# (a beam up from it, so that it shows from the corner of the room)
	_pin = Node3D.new()
	holo.add_child(_pin)
	_pin.position = holo.planet_pos(id)
	_disc(_pin, 0.012, 0.012, 0.5, 0.25, _glow_mat(Color("ffd27a"), 0.55))
	_disc(_pin, 0.05, 0.0, 0.05, 0.5, _glow_mat(Color("ffd27a"), 0.7))
	for k in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.075
		torus.outer_radius = 0.081
		torus.rings = 40
		torus.ring_segments = 6
		ring.mesh = torus
		ring.material_override = _glow_mat(Color("ffd27a"), 0.8)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pin.add_child(ring)


## What hangs over the table: one thing at a time.
func _over(what: String) -> void:
	_above = what
	var seen: bool = _call == null and _works and _shown.get("war", true)
	if holo != null:
		holo.visible = what == "map" and seen
	for k in _views:
		(_views[k] as Node3D).visible = k == what and seen


static func _disc(up: Node3D, top: float, low: float, tall: float, y: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = low
	c.height = tall
	c.radial_segments = 24
	c.rings = 1
	m.mesh = c
	m.position.y = y
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(m)
	return m


## A world by itself, turning; or the duty roster, mostly gaps.
func _view_of(what: String) -> void:
	if not _views.has(what):
		var h := Node3D.new()
		room.add_child(h)
		_war.append(h)
		_views[what] = h
		var mat := CineKit.shader_mat(GLOBE if what == "globe" else ROSTER, {})
		var m := MeshInstance3D.new()
		if what == "globe":
			var ball := SphereMesh.new()
			ball.radius = 0.32        # (chest high and no higher: larger, it hung before the face of whoever stands across from you)
			ball.height = 0.64
			ball.radial_segments = 64
			ball.rings = 32
			m.mesh = ball
			h.position.y = TOP + 0.45
		else:
			var q := QuadMesh.new()
			q.size = Vector2(1.5, 0.94)
			m.mesh = q
			h.position.y = 1.78
			h.rotation.y = 0.5
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(m)
		var beam := ShaderMaterial.new()
		beam.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
		beam.set_shader_parameter("strength", 0.3)
		beam.set_shader_parameter("rings", 0.6)
		var c := _disc(h, 0.4, 0.09, 0.3, TOP + 0.15 - h.position.y, beam)
		(c.mesh as CylinderMesh).cap_top = false
		(c.mesh as CylinderMesh).cap_bottom = false
	_over(what)


## People on the holotable, as the hub's calls have them (CommandRoom.show_holocall).
func _call_up(ids: Array) -> void:
	_call_off()
	if ids.is_empty():
		return
	var made := _ready_call
	_ready_call = {}
	if made.is_empty() or made.ids != ids or made.looks != ids.map(_caller_look):
		if not made.is_empty():       # (somebody else after all)
			made.node.queue_free()
			for e in made.rigs:
				(e[1] as Node).queue_free()
		made = _call_made(ids)
	_call = made.node
	_call.visible = true
	_over(_above)
	for e in made.rigs:
		var id: String = e[0]
		var rig: TrooperRig = e[1]
		rig.visible = true
		rig.process_mode = Node.PROCESS_MODE_INHERIT
		if id == "odom":
			switch_at = ShipOdom.settle(rig)
		if _stage != null:
			var was: LiveMan = _stage.men.get(_stage.key(id))
			var who := _stage.key(id)
			var man := ShipCaller.take_in(_stage, who, rig, (ShipOdom.SIZE if id == "odom" else CALL_TALL) * 0.92)
			man.free = true
			man.pose = "unarmed_idle"          # (so his words hang where his head is)
			if id != "odom" and id != "toll":
				_call_stands(id, rig)
			if man.body != null:
				man.body.active = false
			on_air.append(who)
			_calls.append([who, rig, was])
		else:
			_calls.append([id, rig, null])
	_call_faces(1.0)
	Sfx.play("radio_static", -10.0)
	Sfx.play("holo_on", -3.0)


## How they stand there, side by side: nobody like the man next to him. Two ways
## each, made on the same idle, so his boots stay on the glass (PoseFlow), and
## he's somewhere else in his than the others are in theirs.
const CALL_STANDS := [
	[["walk/parade", 11.0, 19.0], ["unarmed_idle", 9.0, 14.0]],
	[["walk/folded", 13.0, 22.0], ["walk/chin", 6.0, 10.0]],
	[["walk/akimbo", 12.0, 20.0], ["unarmed_idle", 8.0, 13.0]],
	[["gest/idle_neutral", 10.0, 17.0], ["walk/one_hip", 8.0, 14.0]],
]
const CALL_STANDS_AS := {"hc_army": 3, "hc_navy": 2, "uro": 0, "bell50": 1, "finch": 3, "mixa": 1, "whisk": 2, "greystar": 0, "myre": 3, "merrick": 0, "mellow": 2, "crash": 1,
		"deuce": 2, "ante": 1}

func _call_stands(id: String, rig: TrooperRig) -> void:
	var ways: Array = CALL_STANDS[int(CALL_STANDS_AS.get(id, _calls.size() % CALL_STANDS.size()))]
	rig.anim_cycle = ways.duplicate(true)
	rig.play_first(0.0)


const CALL_TALL := 0.92
var _ready_call := {}             # a call that's coming: made while the screen is still black (get_ready)

func _caller_look(who: Variant) -> String:
	var id := String(who).to_lower()
	var look := _stage.look_of(id) if _stage != null else VnBust.look_of(id)
	return look if look != "" else Cast.look_of(id)


## Whoever is on the line, small and blue, and the light they stand in.
func _call_made(ids: Array) -> Dictionary:
	var made := {"ids": ids.duplicate(), "looks": ids.map(_caller_look), "node": Node3D.new(), "rigs": []}
	add_child(made.node)
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = RoomScreens._shader("beam", RoomScreens.BEAM_SHADER)
	beam_mat.set_shader_parameter("strength", 0.42)
	beam_mat.set_shader_parameter("rings", 0.6)
	for i in ids.size():
		var id := String(ids[i]).to_lower()
		var x := (float(i) - (ids.size() - 1) / 2.0) * 0.62
		var rig: TrooperRig
		if id == "odom":
			rig = ShipOdom.make()
		elif id == "toll":
			rig = ShipToll.make(CALL_TALL)
		else:
			rig = TrooperRig.create(CALL_TALL, Color.WHITE, _caller_look(id), false)
			rig.stage(id)
		rig.set_meta("holo", true)
		add_child(rig)
		if id == "toll":
			ShipToll.settle(rig)
		for g: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.extra_cull_margin = 2.0
			# (as Odom comes over: with his own armour on him. In lines alone they were empty glass men)
			if g.mesh != null and not g.has_meta("blue"):
				ShipOdom._blue(g)
		for e in [[0.2, 0.07, 0.05, 0.025, beam_mat], [0.24, 0.24, 0.004, 0.002, null]]:
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = e[0]
			c.bottom_radius = e[1]
			c.height = e[2]
			c.cap_top = e[4] == null
			c.cap_bottom = false
			m.mesh = c
			m.position = Vector3(x, TOP + float(e[3]), 0)
			m.material_override = e[4] if e[4] != null else _glow_mat(BLUE, 0.35)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(made.node as Node3D).add_child(m)
		made.rigs.append([id, rig])
	return made


## The scene is about to say this: what takes a moment to make is made now,
## while nothing is seen yet, and drawn once from close by.
func get_ready(what: String, args: Array) -> void:
	if what != "call" or args.is_empty() or String(args[0]) in ["off", ""] or not _ready_call.is_empty() or _call != null:
		return
	_stage = get_parent().get_parent() as LiveStage if get_parent() != null else null
	_ready_call = _call_made(args)
	for e in _ready_call.rigs:
		(e[1] as Node3D).position = Vector3(0, TOP, 0)
	warm(Vector3(0, TOP + 0.6, 2.2), Vector3(0, TOP + 0.5, 0), func():
		if _ready_call.is_empty():
			return
		(_ready_call.node as Node3D).visible = false
		for e in _ready_call.rigs:
			(e[1] as Node3D).visible = false
			(e[1] as Node3D).process_mode = Node.PROCESS_MODE_DISABLED)


## They look out of the table at the camera in the corner, or in first person at
## you, wherever you stand.
func _call_faces(k: float) -> void:
	if _call == null:
		return
	var yaw := CALLS_FACE
	if _stage != null and _stage.me != null and _stage.view in ["eyes", "free"]:
		yaw = atan2(_stage.you.pos.x - _call.position.x, _stage.you.pos.z - _call.position.z)
	_call.rotation.y = lerp_angle(_call.rotation.y, yaw, k)
	for i in _calls.size():
		var x := (float(i) - (_calls.size() - 1) / 2.0) * 0.62
		(_calls[i][1] as Node3D).transform = _call.transform * Transform3D(Basis(Vector3.UP, -x * 0.35), Vector3(x, TOP + 0.04, 0))


static func _glow_mat(col: Color, a: float) -> StandardMaterial3D:
	return HoloMap.glow(col, a)


func _call_off() -> void:
	if _call == null:
		return
	for c in _calls:
		on_air.erase(c[0])
		if _stage != null and _stage.men.has(c[0]) and (_stage.men[c[0]] as LiveMan).rig == c[1]:
			for b: LiveBox in _stage._boxes:
				if b.man == _stage.men[c[0]]:
					b.hush()
			if _stage._spoke == _stage.men[c[0]]:
				_stage._spoke = null
			for m: LiveMan in _stage.men.values():
				if m.look is LiveMan and m.look == _stage.men[c[0]]:
					m.look = null
			if c[2] != null:
				_stage.men[c[0]] = c[2]
			else:
				_stage.men.erase(c[0])
		(c[1] as Node).queue_free()
	_calls = []
	_call.queue_free()
	_call = null
	Sfx.play("holo_off")
	_over(_above)


# ---------------------------------------------------------------- the medbay's screen

func _scan_quad() -> void:
	if _scan != null:
		return
	_scan = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.36, 0.62)
	_scan.mesh = q
	_scan_mat = CineKit.shader_mat("
shader_type spatial;
render_mode unshaded;
// The scan as the monitor draws it: from the top down, a bright line running
// ahead of it, and a tube's faint lines over it.
uniform sampler2D pic : source_color, filter_linear_mipmap;
uniform float up = 0.0;
void fragment() {
	vec3 c = texture(pic, vec2(UV.x, UV.y * 0.81)).rgb;      // (the pictures are empty at the bottom)
	float shown = step(UV.y, up);
	float edge = smoothstep(0.035, 0.0, abs(UV.y - up)) * step(up, 0.999);
	float lines = 0.94 + 0.06 * sin(UV.y * 720.0);
	ALBEDO = (c * shown * lines + vec3(0.35, 0.95, 0.85) * edge + vec3(0.008, 0.016, 0.018)) * 1.05;
}", {"up": 0.0})
	_scan.material_override = _scan_mat
	_scan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(info.med as Node3D).add_child(_scan)
	_scan.position = Vector3(2.9, 1.85, RoomDressing.MED_Z.y - 0.3)
	_scan.rotation.y = PI
	box(Vector3(1.46, 0.74, 0.03), Vector3(0, 0, -0.02), Models.mat(RoomDressing.DARK, 0.5, 0.5), _scan)
	for s in [-1.0, 1.0]:
		box(Vector3(1.46, 0.05, 0.02), Vector3(0, s * 0.345, 0.002), Models.mat(Color("8d98a2"), 0.3, 0.45), _scan)
		box(Vector3(0.04, 0.74, 0.02), Vector3(s * 0.71, 0, 0.002), Models.mat(Color("8d98a2"), 0.3, 0.45), _scan)
	box(Vector3(0.05, 0.008, 0.004), Vector3(0.6, -0.345, 0.014), RoomDressing._emit(Color("7fe0c0"), 1.4), _scan)
	RoomDressing._set_layer(_scan, RoomDressing.ANNEX_LAYER)
	var lit := ShipKit.lamp(_scan, Vector3(0, 0, 0.5), Color("8fd8d0"), 0.45, 2.2, false)
	lit.light_cull_mask = A_BIT


## The scanner's ring on the medbay's table: an arch on two rails that waits
## beyond the pillow and closes round the head; a band of light runs in it.
func _scanner() -> void:
	var bed: Transform3D = (info.beds[0].bed as Transform3D).orthonormalized()
	_bore = Node3D.new()
	info.med.add_child(_bore)
	_bore.global_transform = bed
	var white := Models.mat(Color("aab4bd"), 0.25, 0.45)
	var dark := Models.mat(RoomDressing.DARK, 0.6, 0.45)
	for s in [-1.0, 1.0]:
		rod(Vector3(0.42, -0.1, s * 0.47), Vector3(1.32, -0.1, s * 0.47), 0.016, dark, _bore)
		box(Vector3(0.05, 0.08, 0.06), Vector3(0.44, -0.11, s * 0.47), dark, _bore)
		box(Vector3(0.05, 0.08, 0.06), Vector3(1.32, -0.11, s * 0.47), dark, _bore)
	_arch = Node3D.new()
	_arch.position = Vector3(1.16, 0.15, 0)
	_bore.add_child(_arch)
	# (turned on an axis along the table: open below, where the table is)
	var turned := Node3D.new()
	turned.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	_arch.add_child(turned)
	var line := [[0.4, -0.075], [0.4, -0.022], [0.412, -0.02], [0.412, 0.02], [0.4, 0.022], [0.4, 0.075], [0.425, 0.1], [0.505, 0.1], [0.53, 0.075], [0.53, -0.075], [0.505, -0.1], [0.425, -0.1], [0.4, -0.075]]
	lathe(line, white, Vector3.ZERO, BORE.x, BORE.y, 56, turned)
	lathe([[0.531, -0.03], [0.536, -0.03], [0.536, 0.03], [0.531, 0.03]], dark, Vector3.ZERO, BORE.x, BORE.y, 56, turned)
	for s in [-1.0, 1.0]:
		box(Vector3(0.22, 0.12, 0.12), Vector3(0, -0.24, s * 0.468), dark, _arch)
		box(Vector3(0.12, 0.012, 0.014), Vector3(0, -0.2, s * 0.53), RoomDressing._emit(Color("7fd8ff"), 1.0), _arch)
	_band = CineKit.shader_mat("
shader_type spatial;
render_mode unshaded, cull_disabled;
// The band in the ring: dark, or three lights running round it.
uniform float on = 0.0;
uniform float turn = 0.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.x, lp.z) / 6.2831;
	float run = pow(fract(a * 3.0 - turn), 5.0);
	float ticks = step(0.35, fract(a * 72.0));
	ALBEDO = mix(vec3(0.012, 0.02, 0.026), vec3(0.30, 0.82, 1.0) * (0.25 + 1.6 * run), on) * mix(0.5, 1.0, ticks);
}", {"on": 0.0})
	lathe([[0.4115, 0.0195], [0.4115, -0.0195]], _band, Vector3.ZERO, BORE.x, BORE.y, 72, turned)
	_arch_lamp = ShipKit.lamp(_arch, Vector3(0, 0.12, 0), Color("6fd0ff"), 1.0, 1.7, false)
	_arch_lamp.light_cull_mask = A_BIT
	_arch_lamp.visible = false
	RoomDressing._set_layer(_bore, RoomDressing.ANNEX_LAYER)
	RoomDressing._no_shadow(_bore)          # (nor anything else that stands in there: RoomDressing._medbay)


func _scan_step(delta: float) -> void:
	if _arch == null or _ring_k == _ring_want and _ring_want == 0.0:
		return
	var was := _ring_k
	_ring_k = move_toward(_ring_k, _ring_want, delta / 3.4)
	_arch.position.x = lerpf(1.16, 0.60, smoothstep(0.0, 1.0, _ring_k))
	var on := smoothstep(0.55, 1.0, _ring_k)
	_ring_turn += delta * 0.55 * on
	_band.set_shader_parameter("on", on)
	_band.set_shader_parameter("turn", _ring_turn)
	_arch_lamp.visible = on > 0.0
	_arch_lamp.light_energy = on * (0.75 + 0.25 * sin(_ring_turn * TAU * 3.0))
	if was < 1.0 and _ring_k >= 1.0 or was > 0.0 and _ring_k <= 0.0:
		done.emit("scanner")


# ---------------------------------------------------------------- what it does

func cue(what: String, args := []) -> bool:
	var a := String(args[0]).to_lower() if args.size() > 0 else ""
	var b := String(args[1]).to_lower() if args.size() > 1 else ""
	match what:
		"lights":
			lights("off" if a == "dead" else a, 0.0 if b != "" else 0.8)
		"call":
			if a in ["off", ""]:
				_call_off()
			else:
				_call_up(args)
		"map":
			_star_map(a != "off", "" if a in ["on", "off"] else " ".join(PackedStringArray(args)))
		"globe", "roster":
			if a == "off":
				_star_map(true)
			else:
				_view_of(what)
		"screen":
			_scan_quad()
			if a in ["chip", "full"]:
				_scan_mat.set_shader_parameter("pic", load("res://assets/vn/backgrounds/chip_scan%s.png" % ("_full" if a == "full" else "")))
				_scan_on = 0.0
				_scan_want = 1.0
				_scan.visible = true
			else:
				_scan_want = 0.0
				_scan.visible = false
		"scanner":
			_ring_want = 0.0 if a == "off" else 1.0
			if b == "now":
				_ring_k = _ring_want
		"outside":
			outside(a)
		"yards":
			_see_yards(args)
		"lift":
			for l in _lifts:
				l.want = {"open": 1, "shut": 0}.get(a, -1)
		"cell":
			if a == "renn":
				_renn()
				return true
			_bars_on = a != "open"
			if _bars != null:
				_bars.visible = _bars_on
			if _bars_lamp != null:
				_bars_lamp.visible = _bars_on
			if not _bars_on:
				boxes.erase(_bars_box)
			elif not _bars_box in boxes:
				boxes.append(_bars_box)
		"renn":
			if _in_cell != null:
				_in_cell.cue(args)
		"seat":
			if _pilots.has(a):
				_pilots[a].want = PI if b != "cabin" else (PI + (-2.5 if a == "copilot" else 2.5))
		"hold":
			_hold(a, b)
		"meal":
			var x: Transform3D = marks[a]
			var on := x.origin + x.basis.z.normalized() * ShipSat.OUT
			LiveStage.show_up(MessHall._meal(self, Vector3(on.x, MessHall.TABLE_Y, on.z), atan2(x.basis.z.x, x.basis.z.z), 1.0))
		"show":
			_show_papers(a)
		"channels":
			if has_node("ColdComms"):
				ColdComms.of(self).cue(a)
		"things":
			for n: Node3D in get_tree().get_nodes_in_group(EmptyBeds.GROUP):
				var whose := String(n.get_meta("whose"))
				var plate := String(n.get_meta("how")) == "names"
				var only := String(n.name).begins_with("Left")
				if not is_ancestor_of(n) or not (plate and a == "names" or not plate and a in ["all", whose, _short(whose)] or only and a == String(n.name).trim_prefix("Left").to_lower()):
					continue
				n.visible = b != "off"
				if n.visible and n.name == "CrowesBoots" and n.get_child_count() == 0:
					EmptyBeds._hang(n)
					RoomDressing._set_layer(n, RoomDressing.ANNEX_LAYER)
		_:
			return acts.cue(what, args)
	return true


## Who sits in the cell a turn after Umbara (story/cold/brig).
func _renn() -> void:
	if men.has("renn") or _stage == null or _stage.men.has("renn"):
		return
	_in_cell = ColdRennCell.new(self, brig, BRIG_AT + CELL, _bars, _bars_lamp)
	acts.ticked.connect(_in_cell.tick)


## Two pieces of paper over the table (stamp.txt).
func _show_papers(which: String) -> void:
	if papers == null:
		if which == "off":
			return
		papers = ShipPapers.new()
		papers.position = Vector3(0, 1.93, 0)
		papers.rotation.y = -0.10
		room.add_child(papers)
		papers.met.connect(func(): done.emit("show"))
		_war.append(papers)
		_views["papers"] = papers
	match which:
		"off":
			papers.put_away()
			Sfx.play("holo_off", -4.0)
		_:
			_over("papers")
			if which == "form":
				papers.show_form()
			else:
				papers.show_stamp()
			Sfx.play("holo_on", -3.0)


## A book in his lap, a pad or a mug in his left hand, a tray in both.
func _hold(id: String, what: String) -> void:
	var m := _stage._man(id) if _stage != null else null
	if m == null or m.man == null:
		return
	if what == "book" or acts.names.has(m.id):
		acts.cue("names", [id, "" if what == "book" else "off"])
		if what in ["book", "off"]:
			return
	if _held.has(m.id):
		var old: Array = _held[m.id]
		if old[0] == null:
			if not what in LiveThings.BOTH or _sits(m):
				m.carry("off")
		elif is_instance_valid(old[0]):
			var up: Node = (old[0] as Node).get_parent()
			(up if up is BoneAttachment3D else old[0] as Node).queue_free()
		_held.erase(m.id)
	var thing: Node3D
	match what:
		"pad":
			thing = CrewWalk._datapad()
			m.man.hand_prop(thing)
		"mug":
			thing = Node3D.new()
			var mug := MessHall.mug()
			mug.rotation.x = -PI / 2.0
			thing.add_child(mug)
			m.man.hand_prop(thing, "l", 0.045)
		"bar":
			thing = LiveThings.bar()
			m.man.hand_prop(thing, "r", 0.03)
		"tray", "trays":
			if not _sits(m):
				m.carry(what)
				_held[m.id] = [null, what]
				return
			# (on his knees, while he sits)
			thing = LiveThings.dinner("tray")
			m.rig.add_child(thing)
			thing.position = LAP + Vector3(0, -0.012, 0.07)
		_:
			return
	LiveStage.show_up(thing)
	_layer.erase(m.rig.get_instance_id())
	_held[m.id] = [thing, what]


func _sits(m: LiveMan) -> bool:
	return _sat.has(m.id) and _sat[m.id].kind == "sit"


# ---------------------------------------------------------------- a frame

func _enter_tree() -> void:
	_stage = get_parent().get_parent() as LiveStage if get_parent() != null else null
	acts.stage = _stage


func tick(delta: float) -> void:
	super(delta)
	acts.tick(delta)
	if yards != null:
		yards.step(delta)
	if papers != null and papers.what != "":
		papers.tick(delta)
		if papers.what == "" and _above == "papers":
			_over("map" if holo != null else "")
	RoomDressing.animate(info, t)
	RoomDressing.animate(deck, t)
	_light_step(delta)
	_open_doors(delta)
	_men_sit(delta)
	_men_back(delta)
	_men_type(delta)
	_scan_step(delta)
	if _scan != null and _scan_on < 1.0 and _scan_want > 0.0:
		_scan_on = minf(1.0, _scan_on + delta / 1.6)
		_scan_mat.set_shader_parameter("up", _scan_on)
	if _pin != null:
		for k in _pin.get_child_count() - 2:
			var u := fposmod(t * 0.45 + k / 3.0, 1.0)
			var ring: Node3D = _pin.get_child(k + 2)
			ring.scale = Vector3.ONE * lerpf(0.4, 2.2, u)
			(ring as GeometryInstance3D).transparency = u
	for k in _pilots:
		var p: Dictionary = _pilots[k]
		p.yaw = lerp_angle(float(p.yaw), float(p.want), 1.0 - exp(-3.2 * delta))
		(p.node as Node3D).rotation.y = p.yaw


## Which room a spot is in.
static func room_of(p: Vector3) -> String:
	if absf(p.x - COCKPIT_AT.x) < 2.7 and p.z - COCKPIT_AT.z > -3.6 and p.z - COCKPIT_AT.z < 5.8:
		return "cockpit"
	if absf(p.x - BRIG_AT.x) < 3.0 and p.z - BRIG_AT.z > -3.6 and p.z - BRIG_AT.z < 6.0:
		return "brig"
	if absf(p.x) < 1.7 and p.z > 0.0 and p.z < 11.6:
		return "war"                       # (the lift)
	return CrewLife.room_at(p)


## After the picture has moved: which rooms are in it, and the men in the light
## of the room each of them is in.
func _process(delta: float) -> void:
	if _stage == null or not _stage.visible:
		return
	_call_faces(1.0 - exp(-4.0 * delta))
	_show()
	_down.light_energy = move_toward(_down.light_energy, 4.5 if _stage._cam_forced == "down" else 0.0, delta * 7.0)
	_down.visible = _down.light_energy > 0.01
	_behind_you.light_energy = move_toward(_behind_you.light_energy, 13.0 if _light_is == "quiet" and here == "war" else 0.0, delta * 13.0)
	_behind_you.visible = _behind_you.light_energy > 0.01
	_dress_men()
	_sound.hear({"hall": "hall", "bunk": "bunks", "lock": "lockers", "med": "medbay", "brig": "lockers"}.get(here, here), delta)


func _show() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	here = room_of(cam.position)
	var side := float(info.side_door.k) > 0.0
	var med := float(info.med_door.k) > 0.0
	var mess := float(info.mess_door.k) > 0.0
	var in_annex := here in ["hall", "bunk", "lock"]
	var see := {
		"war": here == "war" or (in_annex and side) or (here == "mess" and mess),
		"annex": in_annex or (here == "war" and side) or (here == "med" and med),
		"med": here == "med" or (in_annex and med),
		"mess": here == "mess" or (here == "war" and mess),
		"cockpit": here == "cockpit", "brig": here == "brig"}
	for k in see:
		if _shown.get(k) == see[k]:
			continue
		_shown[k] = see[k]
		match k:
			"war":
				for n in _war:
					n.visible = see[k]
				_over(_above)
			"annex":
				(info.annex as Node3D).visible = see[k]
			"med":
				(info.med as Node3D).visible = see[k]
			"mess":
				(info.mess as Node3D).visible = see[k]
			"cockpit":
				(deck.root as Node3D).visible = see[k]
			"brig":
				brig.visible = see[k]
	if here != _shadows_for:
		_shadows_for = here
		for e in _lamps:
			LampShadows.want(e.l, e.shadow and e.in == here)
	# (the sky goes where you go)
	var out: bool = (here in ["cockpit", "mess"] or see.war) and yards == null
	if yards != null:
		yards.visible = here == "cockpit"
		room.visible = here != "cockpit"       # (out there now, where nobody sees it otherwise)
	(info.window_dome as Node3D).visible = out and _out != "dock"
	(info.window_planet as Node3D).visible = out and _out == "space"
	var off := Vector3(COCKPIT_AT.x + 9.0, 0.0, COCKPIT_AT.z) if here == "cockpit" else Vector3.ZERO
	(info.window_dome as Node3D).position = _dome_at + off
	(info.window_planet as Node3D).position = _planet_at + off - (Vector3(4, 0, 0) if here == "cockpit" else Vector3.ZERO)   # (in her front window)


## What hangs over Kuat instead of the painted dome.
func _see_yards(args: Array) -> void:
	if yards == null:
		yards = ShipYards.make(env)
		yards.position = COCKPIT_AT + Vector3(0, 1.7, 0)
		add_child(yards)
		yards.over.connect(func(): done.emit("yards"))
	yards.cue(args)


func _dress_men() -> void:
	var rigs := []
	for c in get_children():
		if c is TrooperRig and not c.has_meta("holo"):
			rigs.append(c)
	if rigs.is_empty():
		return
	_turn_of = (_turn_of + 1) % rigs.size()
	for i in rigs.size():
		var r: TrooperRig = rigs[i]
		var is_in := room_of(r.position)
		if is_in == "war" and r.position.dot(RoomDressing.wall_out(RoomDressing.SIDE_WALL)) > RoomDressing.RADIUS - 0.1 and absf(r.position.x) > 1.7:
			is_in = "hall"
		var part: String = {"hall": "annex", "bunk": "annex", "lock": "annex"}.get(is_in, is_in)
		var bits := LiveStage.MEN_LAYER | (1 if is_in in ["war", "cockpit"] else A_BIT)
		if not bool(_shown.get(part, true)):
			bits = 0
		elif _stage != null and _stage.me != null and r == _stage.me.rig:
			bits |= YOURS
		if int(_layer.get(r.get_instance_id(), -1)) == bits and i != _turn_of:
			continue
		_layer[r.get_instance_id()] = bits
		for v: VisualInstance3D in r.find_children("*", "VisualInstance3D", true, false):
			v.layers = bits


## The doors open for anybody who comes near on foot, and the lift for whoever
## stands at it.
func _open_doors(delta: float) -> void:
	var walkers := []
	if _stage != null:
		for m: LiveMan in _stage.men.values():
			if m.rig.has_meta("holo") or not (m.rig.visible or m == _stage.me):
				continue
			walkers.append([m.pos(), m.doing == LiveMan.GO or m == _stage.me])
	var ear := _stage.ear() if _stage != null else Vector3.ZERO
	for d in _doors:
		var at := Vector2(d.at.x, d.at.z)
		var near := walkers.any(func(w): return (w[0] as Vector2).distance_to(at) < (1.9 if w[1] else 0.9))
		d.k = _slide_to(float(d.k), near, delta / 0.6, d.at, ear, "door")
		var k: float = d.k * d.k * (3.0 - 2.0 * d.k)
		for l in d.leaves:
			(l[0] as Node3D).position.x = lerpf(float(l[1]), float(l[2]), k)
	for l in _lifts:
		var at: Vector2 = l.at
		var near := walkers.any(func(w): return (w[0] as Vector2).distance_to(at) < 1.55)
		if int(l.want) >= 0:
			near = int(l.want) == 1
		var k := _slide_to(float(l.k), near, delta / 0.9, Vector3(at.x, 1.0, at.y), ear, "lift")
		if k != float(l.k):
			l.k = k
			ShipDecks.set_doors(l.lift, k)


func _slide_to(was: float, open: bool, by: float, at: Vector3, ear: Vector3, kind: String) -> float:
	var now := move_toward(was, 1.0 if open else 0.0, by)
	if (was == 0.0 and now > 0.0) or (was == 1.0 and now < 1.0):
		var far := ear.distance_to(at)
		if far < 14.0:
			var word := "lift_doors" if kind == "lift" else ("door_open" if now > was else "door_close")
			Sfx.play(word, -maxf(0.0, far - 2.5) * 1.6, 0.04)
	return now


# ---------------------------------------------------------------- sitting, lying, working

const STOOL_TURN := -1.05
const OFF_FEET := ["sit", "lie", "pilot"]

## Whoever stands on a seat sits down on it; told to go, he gets up first.
func _men_sit(delta: float) -> void:
	if _stage == null:
		return
	for id in _posts:
		# (his id is a place as long as nobody of that name is here)
		if _stage.has_man(id):
			marks.erase(id)
		elif not marks.has(id):
			marks[id] = marks[_posts[id]]
	for id in _rising.keys():
		_rise(id, delta)
	for id in _clear.keys():
		# (away from the bench as he turns to go)
		var m: LiveMan = _stage.men.get(id)
		if m == null or m.doing != LiveMan.TURN or m.way.size() < 2 or (_clear[id] as Vector3).length() < 0.005:
			_clear.erase(id)
			continue
		var step := (_clear[id] as Vector3) * (1.0 - exp(-3.5 * delta))
		_clear[id] = (_clear[id] as Vector3) - step
		m.rig.position += step
		m.way[0] = m.pos()
	for id in _off_it.keys():
		_turns_round(id, delta)
	for id in _stage.men:
		var m: LiveMan = _stage.men[id]
		m.seated = _sat.has(id) or _rising.has(id)
		if m.free or m.man == null or m.rig.has_meta("holo") or _rising.has(id) or _off_it.has(id):
			continue
		var eyes := m == _stage.me and _stage.view in ["eyes", "free"]
		if _sat.has(id):
			_seated(id, m, eyes and not holds(id), delta)
		elif m.doing == LiveMan.STAND and m.boss == null and _stood.get(id) != m.rig.transform:
			var on := _seat_at(m)
			if on != "":
				# (in your own eyes you sit down where the scene has you: not on
				# every chair you brush past)
				_sit_down(id, m, on, eyes and not (_stage.view == "eyes" and _seats[on].kind in OFF_FEET and _stage._keys_t <= 0.0 and (m.to.has("at") or m.placed)))
			_stood[id] = m.rig.transform if on == "" else null


## (On his way up he isn't on his feet yet either.)
func holds(id: String) -> bool:
	return _rising.has(id) or _sat.has(id) and _sat[id].kind in OFF_FEET and not _sat[id].get("beside", false)


func _you() -> String:
	return _stage.key("you")


## He walks up to a seat and turns round before it. (One he can't get at from
## there, behind a table, he still goes in to.)
func up_to(m: LiveMan, called: String, at: Transform3D) -> Transform3D:
	m.rig.remove_meta("to_seat")
	if not _seats.has(called) or not _seats[called].kind in ["sit", "lie"] or m == _stage.me and _stage.view in ["eyes", "free"]:
		return at
	var x: Transform3D = marks[called]
	if _seats[called].kind == "lie":
		# (to the side of the bed he gets up on, with his back to it)
		var b: Vector3 = _seats[called].bed.at
		var by := _stage._paths().nearest(Vector2(b.x, b.z)) if _stage._paths() != null else Vector2(b.x, b.z)
		if by.distance_to(Vector2(b.x, b.z)) > 0.4:
			return at
		m.rig.set_meta("to_seat", [called, Vector3(by.x, 0, by.y)])
		return Transform3D(x.basis, Vector3(by.x, _floor(by), by.y))
	if _at_table(called) and m.body != null:
		# (beside the bench of a table: CrewBench)
		var side := _bench_side(m, x, Vector2(x.origin.x, x.origin.z) - m.pos())
		var by := CrewBench.beside(x, side)
		var spot := _stage._paths().nearest(Vector2(by.origin.x, by.origin.z) - Vector2(x.basis.z.x, x.basis.z.z).normalized() * 0.14)
		m.rig.set_meta("to_seat", [called, Vector3(spot.x, 0, spot.y), side])
		return Transform3D(by.basis, Vector3(spot.x, _floor(spot), spot.y))
	var front := _room_before(x.origin, x.basis.z.normalized())
	if front == Vector3.INF:
		return at
	m.rig.set_meta("to_seat", [called, front])
	return Transform3D(x.basis, Vector3(front.x, _floor(Vector2(front.x, front.z)), front.z))


static func _at_table(seat: String) -> bool:
	return seat.begins_with("mess_")


## Which way he faces beside the bench of a table: the way he comes along it
## (or goes), unless somebody sits there.
func _bench_side(m: LiveMan, seat: Transform3D, along: Vector2) -> float:
	var x := Vector2(seat.basis.x.x, seat.basis.x.z).normalized()
	var want := 1.0 if x.dot(along) >= 0.0 else -1.0
	for side: float in [want, -want]:
		var by := Vector2(seat.origin.x, seat.origin.z) + x * side * MessHall.APART
		if not _stage.men.values().any(func(o: LiveMan): return o != m and o.pos().distance_to(by) < 0.4):
			return side
	return want


## In to a table, or out from it again. True when he's done.
func _over_bench(m: LiveMan, on: CrewBench, clip: String, delta: float) -> bool:
	var sat := on.sitting
	var done := on.tick(delta)
	m.rig.global_transform = on.root()
	m.yaw = m.rig.rotation.y
	m.body.bow = on.bow()
	if on.sitting and not sat:
		m._play(clip, CrewBench.TAKES)
	elif sat and not on.sitting:
		m.pose = "" if m.pose == clip else m.pose
		m._stand(CrewBench.TAKES)
	if done:
		m.body.legs = null
		m.body.bow = 0.0
	return done


## Where somebody can stand before a seat (`on`: the way it faces). INF at a table.
func _room_before(at: Vector3, on: Vector3) -> Vector3:
	var plan := _stage._paths()
	for d: float in BEFORE if plan != null else []:
		var p := at + on * d
		if plan.is_free(Vector2(p.x, p.z)):
			return p
	return Vector3.INF


## The seat he's on, or has just walked up to.
func _seat_at(m: LiveMan) -> String:
	if m.rig.has_meta("to_seat"):
		var e: Array = m.rig.get_meta("to_seat")
		m.rig.remove_meta("to_seat")
		var faces: Transform3D = marks[e[0]] if e.size() < 3 else CrewBench.beside(marks[e[0]], e[2])
		if m.pos().distance_to(Vector2(e[1].x, e[1].z)) < 0.15 and absf(angle_difference(m.yaw, CrewBody._yaw(faces.basis))) < 0.3:
			if e.size() > 2:
				m.rig.set_meta("bench", e[2])
			return e[0]
	var goal := m.pos()
	var near := 0.09
	if m.to.has("at") and not m.to.has("see"):
		goal = Vector2(m.to.at.x, m.to.at.z)
		near = 0.04
		if goal.distance_to(m.pos()) > 1.7:
			return ""
	for k in _seats:
		var x: Transform3D = marks[k]
		if Vector2(x.origin.x, x.origin.z).distance_to(goal) < near and absf(angle_difference(m.yaw, CrewBody._yaw(x.basis))) < 0.3 \
				and (absf(x.origin.y - m.rig.position.y) < 0.75 or not m.to.is_empty()):
			return k
	return ""


func _sit_down(id: String, m: LiveMan, on: String, eyes: bool) -> void:
	var s: Dictionary = _seats[on]
	var at: Transform3D = marks[on]
	var walked := not m.to.is_empty()
	var sat := {"on": on, "kind": s.kind, "clip": s.clip, "own": m.pose == "", "from": m.rig.position, "yaw": m.yaw, "u": 1.0, "secs": 1.0, "at": at.origin, "then": ""}
	_sat[id] = sat
	m.to = {}
	sat.beside = eyes
	if eyes or not sat.own:
		sat.own = false
		return
	m.pose = s.clip
	if not walked:
		if s.kind == "lie":
			_lie(m, sat, s)
		else:
			m._play(s.clip, 0.6 if m.rig.has_meta("turned_round") else 0.0)
		m.rig.remove_meta("turned_round")
		return
	if m.rig.has_meta("bench"):
		sat.bench = CrewBench.on(m.body, m.rig.get_parent_node_3d().global_transform * at, m.rig.get_meta("bench"))
		m.rig.remove_meta("bench")
		return
	sat.u = 0.0
	sat.secs = clampf(m.rig.position.distance_to(at.origin) / 0.75, 0.9, 1.6)
	if s.kind in ["sit", "lie"]:
		sat.ahead = DOWN_AHEAD
		sat.secs = clampf(m.rig.position.distance_to(_on_seat(sat, 1.0)) / 0.6, 0.6, 1.4)
	match String(s.kind):
		"lie":
			# (on the edge of it first)
			sat.at = _edge(s.bed).origin
			sat.then = s.clip
			sat.wait = 2.3
			m.pose = SITS
			m._play(DOWN, 0.3, 0.0)
		"sit", "pilot":
			sat.then = s.clip
			sat.wait = 1.45
			m._play(DOWN, 0.3, 0.0)
		_:
			m._play(s.clip, 0.8)


## Where he is on his way onto it (u: 0 to 1), a little before it till he's down.
func _on_seat(s: Dictionary, u: float) -> Vector3:
	var on := (s.at as Vector3) + (marks[s.on] as Transform3D).basis.z.normalized() * float(s.get("ahead", 0.0)) if s.kind == "sit" \
		else (s.at as Vector3) + Vector3(sin(float(s.yaw)), 0, cos(float(s.yaw))) * float(s.get("ahead", 0.0))
	return (s.from as Vector3).lerp(on, smoothstep(0.0, 1.0, u))


## Is the side of a bed he gets up on the one LIES lies down from?
static func _right_way(bed: Dictionary) -> bool:
	var out: Vector3 = (bed.face as Vector3) - (bed.at as Vector3)
	return -(bed.bed as Transform3D).basis.z.dot(Vector3(out.x, 0, out.z)) > 0.0


static func _lie_clip(bed: Dictionary) -> String:
	return LIES if _right_way(bed) else LIES_L


## Where he is as he lies there. He faces the side he gets up on.
static func _in_bed(bed: Dictionary) -> Transform3D:
	var b := (bed.bed as Transform3D).orthonormalized()
	if _right_way(bed):
		return b * Transform3D(Basis(Vector3.UP, PI), CrewRest.IN_BED)
	return b * Transform3D(Basis.IDENTITY, CrewRest.IN_BED - Vector3(0, 0, 0.1))


## Where he'd sit on the edge of it, his feet to the floor.
static func _edge(bed: Dictionary) -> Transform3D:
	var lies := _in_bed(bed)
	var b := (bed.bed as Transform3D).orthonormalized()
	return Transform3D(lies.basis, b.origin - b.basis.x * 0.35 + lies.basis.z * 0.2 - Vector3(0, SEAT, 0))


## Where he is between the two, `t` seconds into LIES.
static func _swing(bed: Dictionary, t: float) -> Vector3:
	var a := _edge(bed).origin
	var b := _in_bed(bed).origin
	var u := smoothstep(SWINGS, LAID - 0.25, t)
	var hips := float(HIPS[-1][1])
	for i in range(HIPS.size() - 1, 0, -1):
		if t <= float(HIPS[i][0]):
			hips = lerpf(HIPS[i - 1][1], HIPS[i][1], clampf(inverse_lerp(HIPS[i - 1][0], HIPS[i][0], t), 0.0, 1.0))
	var at := a.lerp(b, u)
	at.y = (bed.bed as Transform3D).origin.y + lerpf(0.07, 0.2, u) - hips
	return at


## The clip he lies down with. One made for the other side of a bed is LIES in
## a mirror; it's worked out the first time somebody needs it.
var _mirrored: AnimationLibrary

func _bed_clip(m: LiveMan, called: String) -> String:
	if called == LIES or m.man == null or m.man._player == null:
		return LIES
	if not m.man._player.has_animation(called):
		if _mirrored == null:
			_mirrored = AnimationLibrary.new()
			_mirrored.add_animation(called.get_slice("/", 1), _mirror(m.man._player.get_animation(LIES), m.man.skeleton()))
		m.man._player.add_animation_library(called.get_slice("/", 0), _mirrored)
	return called


static func _mirror(a: Animation, sk: Skeleton3D) -> Animation:
	var n := sk.get_bone_count()
	var turns := {}
	var moves := {}
	for t in a.get_track_count():
		var bone := sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1))
		if bone != -1 and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			turns[bone] = t
		elif bone != -1 and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			moves[bone] = t
	var twin := []
	var rest: Array[Basis] = []
	for i in n:
		var called := sk.get_bone_name(i)
		var other := called.replace("_L_", "_R_") if "_L_" in called else called.replace("_R_", "_L_")
		twin.append(maxi(sk.find_bone(other), 0) if other != called else i)
		rest.append(sk.get_bone_global_rest(i).basis.orthonormalized())
	var x := (sk.get_bone_global_rest(sk.find_bone("ValveBiped.Bip01_L_Thigh")).origin - sk.get_bone_global_rest(sk.find_bone("ValveBiped.Bip01_R_Thigh")).origin).normalized()
	var glass := Basis(Vector3.RIGHT - 2.0 * x * x.x, Vector3.UP - 2.0 * x * x.y, Vector3.BACK - 2.0 * x * x.z)
	var out := Animation.new()
	out.length = a.length
	var tracks := {}
	for i: int in turns:
		var t := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, a.track_get_path(turns[i]))
		tracks[i] = t
	var slides := {}
	for i: int in moves:
		var t := out.add_track(Animation.TYPE_POSITION_3D)
		out.track_set_path(t, a.track_get_path(moves[i]))
		slides[i] = t
	# (only the part he's seen in: sitting down is another clip)
	var from := SWINGS - 0.2
	var count := ceili((a.length - from) * 15.0)
	for k in count + 1:
		var at := lerpf(from, a.length, k / float(count))
		var was: Array[Basis] = []
		for i in n:
			var own := Basis(a.rotation_track_interpolate(turns[i], at)) if turns.has(i) else sk.get_bone_rest(i).basis.orthonormalized()
			var up := sk.get_bone_parent(i)
			was.append(own if up == -1 else was[up] * own)
		var now: Array[Basis] = []
		for i in n:
			var j: int = twin[i]
			now.append((glass * (was[j] * rest[j].inverse()) * glass * rest[i]).orthonormalized())
			if tracks.has(i):
				var up := sk.get_bone_parent(i)
				out.rotation_track_insert_key(tracks[i], at, (now[i] if up == -1 else now[up].inverse() * now[i]).get_rotation_quaternion())
		for i: int in slides:
			var j: int = twin[i]
			var p := a.position_track_interpolate(moves.get(j, moves[i]), at)
			var up := sk.get_bone_parent(i)
			var over := sk.get_bone_parent(j)
			p = glass * (p if over == -1 else rest[over] * p)
			out.position_track_insert_key(slides[i], at, p if up == -1 else rest[up].inverse() * p)
	return out


## The holotable's keys are on the slant round its edge, lower than a console's:
## the clip of a man at a console typed in the air over them (Casper, Dec 25:
## "Clone trooper next to the ARC twitching his hands weirdly during the
## hologram call"). So his hands go to the keys by themselves, and off them
## while somebody is on the line: then he looks up like everybody else.
## His eyes are on his keys while he types. Looks he up at somebody, his fingers
## stay on the keys they're on till he has looked down again (Casper, Dec 28:
## "during talk or cutscenes he looks up and keeps typing, id like him to only
## type when he looks down"). The same goes for whoever stands at a console.
const KEYS := {"post_chime": [0.332, 0.945, 30.0], "terminal": [0.60, 0.815, 6.0]}     # how far before him, how high, how steep
const EYES_DOWN := 0.5           # seconds till his eyes are back on his keys
var _typing := {}                # man -> {"l", "r": how long that hand has been at it, "down": how long he has looked at it, "rest": where his hands lie at a console}

func _men_type(delta: float) -> void:
	if _stage == null:
		return
	for id in _stage.men:
		var m: LiveMan = _stage.men[id]
		var s: Dictionary = _sat.get(id, {})
		var on := String(s.get("on", ""))
		var desk: bool = s.get("clip", "") == CrewWalk.CONSOLE and m.clip == CrewWalk.CONSOLE
		if m.man == null or not ((KEYS.has(on) or desk) and s.own and float(s.u) >= 1.0 and m.doing == LiveMan.STAND and _call == null and (_works or desk)):
			if _typing.erase(id):
				for side in ["l", "r"]:
					if m._arms.holds(side) in ["keys", "rest"]:
						m._arms.free_up([side])
				m.body.bow = 0.0
				m.work = Vector3.INF
				ShipHands.of(m).head.y = 0.0
			continue
		if not _typing.has(id):
			_typing[id] = {"l": randf() * 40.0, "r": randf() * 40.0, "down": EYES_DOWN, "rest": {}}
			ShipHands.of(m).seen.clear()      # (where they were on his way here is nowhere to rest them)
		var e: Dictionary = _typing[id]
		var here: Transform3D = marks[on]
		var me := m.rig.global_transform.affine_inverse()
		e.down = float(e.down) + delta if m.looks == Vector3.INF else 0.0
		var types: bool = float(e.down) >= EYES_DOWN
		if desk:
			_at_desk(m, e, types)
			continue
		var k: Array = KEYS[on]
		var at := here * Vector3(0, 0, float(k[0]))
		var top := Transform3D(Basis(Vector3.UP, CrewBody._yaw(here.basis) + PI) * Basis(Vector3.RIGHT, deg_to_rad(float(k[2]))), Vector3(at.x, float(k[1]), at.z))
		m.work = here * Vector3(0, 0, float(k[0]) + 0.25) + Vector3.UP * float(k[1])
		var up := m.looks != Vector3.INF
		m.body.bow = 3.0 if up else 7.0
		ShipHands.of(m).head.y = 0.0 if up else 13.0
		for side in ["l", "r"]:
			e[side] = float(e[side]) + delta if types else on_key(side, float(e[side]), delta)
			var h := keys(top, side, float(e[side]))
			m._arms.on(side, "keys", [me * (h[0] as Vector3), me.basis * (h[1] as Vector3), me.basis * (h[2] as Vector3), h[3]], 0.7)


## A man at a console: his clip types for him, and his hands lie where they
## were while he looks at somebody.
func _at_desk(m: LiveMan, e: Dictionary, types: bool) -> void:
	if types:
		if not (e.rest as Dictionary).is_empty():
			e.rest = {}
			m._arms.free_up()
		return
	var h := ShipHands.of(m)
	if (e.rest as Dictionary).is_empty():
		var me := m.rig.global_transform.affine_inverse()
		for side in ["l", "r"]:
			if not h.seen.has(side):
				return
			var x: Transform3D = h.seen[side]
			e.rest[side] = [me * x.origin, me.basis.orthonormalized() * x.basis.z, me.basis.orthonormalized() * x.basis.y, 0.2]
	for side in e.rest:
		m._arms.on(side, "rest", e.rest[side], 0.25)


## Who worked close up to the table and turns round to somebody steps back from
## it as he turns, or his leg would go through its foot. Told to face the table
## again, he steps up to it.
const BACK := 0.21
var _backed := {}                # man -> [where he worked, which way is back, the way he faced there, how far back he is]

func _men_back(delta: float) -> void:
	# (nor does he stand that close who was put there with his face to somebody)
	for id in _stage.men if _stage != null else {}:
		var m: LiveMan = _stage.men[id]
		if m.free or m.man == null or _sat.has(id) or _backed.has(id) or not m.doing in [LiveMan.STAND, LiveMan.TURN]:
			continue
		for on in KEYS:
			var x: Transform3D = marks[on]
			if m.pos().distance_to(Vector2(x.origin.x, x.origin.z)) < 0.05 and absf(angle_difference(m.yaw, CrewBody._yaw(x.basis))) > 0.3:
				_backed[id] = [x.origin, -x.basis.z.normalized(), CrewBody._yaw(x.basis), 0.0]
	for id in _backed.keys():
		var e: Array = _backed[id]
		var m: LiveMan = _stage.men.get(id) if _stage != null else null
		if m == null or m.doing == LiveMan.GO or _sat.has(id) or m == _stage.me and _stage.view in ["eyes", "free"]:
			_backed.erase(id)
			continue
		var p := (e[0] as Vector3) + (e[1] as Vector3) * BACK * smoothstep(0.0, 1.0, float(e[3]))
		if m.pos().distance_to(Vector2(p.x, p.z)) > 0.1:
			_backed.erase(id)      # (somebody put him somewhere else)
			continue
		var faces: float = m._yaw_to(m.to.see) if m.doing == LiveMan.TURN and m.to.has("see") else m.yaw
		var home := absf(angle_difference(faces, float(e[2]))) < 0.3
		e[3] = move_toward(float(e[3]), 0.0 if home else 1.0, delta / 0.75)
		p = (e[0] as Vector3) + (e[1] as Vector3) * BACK * smoothstep(0.0, 1.0, float(e[3]))
		m.rig.position.x = p.x
		m.rig.position.z = p.z
		if m.doing == LiveMan.TURN and m.to.has("see"):
			m.to["at"] = m.rig.position      # (he has got there, or he never stops turning)
		if home and float(e[3]) <= 0.0 and m.doing == LiveMan.STAND:
			_backed.erase(id)


## Who worked at a console and is told to face somebody: his hands are off the
## keys (_seated), and now he turns.
const HANDS_OFF := 0.45
var _off_it := {}                # man -> seconds until he does

func _turns_round(id: String, delta: float) -> void:
	var m: LiveMan = _stage.men.get(id) if _stage != null else null
	if m == null or m.doing != LiveMan.STAND or m.boss != null or m.arrived or not m.to.has("see"):
		_off_it.erase(id)       # (he's been told something else since)
		return
	_off_it[id] = float(_off_it[id]) - delta
	if float(_off_it[id]) > 0.0:
		return
	_off_it.erase(id)
	m.arrived = true
	m.face(m.to.see)


func _seated(id: String, m: LiveMan, eyes: bool, delta: float) -> void:
	var s: Dictionary = _sat[id]
	var x: Transform3D = marks[s.on]
	if eyes:
		if not m.arrived or _stage._keys_t > 0.0 or m.pos().distance_to(Vector2(x.origin.x, x.origin.z)) > 1.3:
			_sat.erase(id)
			_let_go(m, s)
		else:
			s.eyes = true
		return
	if s.has("eyes"):
		# (out of your eyes again: there you sit)
		_sat.erase(id)
		_let_go(m, s)
		m.put(x)
		return
	if m.pos().distance_to(Vector2(s.at.x, s.at.z)) > 1.0 and m.pos().distance_to(Vector2(s.from.x, s.from.z)) > 1.0:
		# (somebody put him somewhere else, and has told him what to do there:
		# not on a seat any more, he stands from the first)
		_sat.erase(id)
		_let_go(m, s)
		if m.pose == "" and m.doing != LiveMan.GO:
			m._stand(0.0)
		return
	if s.has("bench"):
		# (nothing else till he sits)
		if m.doing != LiveMan.STAND:
			m.wait = maxf(m.wait, 0.1)
		if _over_bench(m, s.bench, s.clip, delta):
			s.erase("bench")
		return
	if not s.own and m.pose == "" and m.doing == LiveMan.STAND:
		# (what the scene had him do there is over: he sits as one does)
		_sat.erase(id)
		_stood.erase(id)
		m.rig.set_meta("turned_round", true)
		return
	# (told to face somebody, a man at a console turns round to him: told to
	# face the console, he goes on with his work)
	if s.kind in ["work", "lean"] and m.doing == LiveMan.TURN and m.to.has("see") and float(s.u) >= 1.0 \
			and absf(angle_difference(m._yaw_to(m.to.see), CrewBody._yaw(x.basis))) > (0.6 if s.kind == "work" else 1.2):
		_sat.erase(id)
		_let_go(m, s)
		if m.pose == "" and not s.own:
			m._stand(0.6)              # (his hands come off the keys first)
		m.rig.set_meta("turned_round", true)
		if s.own:
			# (his hands come off it first, and he turns once they hang: he went on
			# typing with his back to it. Casper, Dec 28: "When soi turns around he
			# is still in the animation of pressing buttons")
			m.doing = LiveMan.STAND
			m.arrived = false
			m.turn = {}
			m._stand(HANDS_OFF)
			_off_it[id] = HANDS_OFF * 0.75
		return
	# (told to look at something: only his head turns)
	if m.doing == LiveMan.TURN and m.to.has("see") and (m.to.at as Vector3).distance_to(m.rig.position) < 0.05:
		m.look = (m.to.see as Vector3) + Vector3(0, 1.3, 0)
		m.doing = LiveMan.STAND
		m.arrived = true
		m.turn = {}
		m.to = {}
	if m.doing != LiveMan.STAND or m.boss != null:
		_sat.erase(id)
		_get_up(id, m, s)
		return
	var here := _on_seat(s, float(s.u))
	if m.pos().distance_to(Vector2(here.x, here.z)) > 0.2:
		# (somebody put him somewhere else)
		_sat.erase(id)
		_let_go(m, s)
		if m.pose == "":
			m._stand(0.0)
		return
	var was := float(s.u)
	s.u = minf(1.0, was + delta / float(s.secs))
	var u := smoothstep(0.0, 1.0, float(s.u))
	if s.then == "" or m.clip != DOWN:
		s.ahead = move_toward(float(s.get("ahead", 0.0)), 0.0, DOWN_AHEAD * delta / DOWN_OVER)
	m.rig.position = _on_seat(s, float(s.u))
	if m.body != null and _seats[s.on].has("bow"):
		m.body.bow = float(_seats[s.on].bow) * u
	if s.has("swings"):
		var t := m.man.clip_time()
		s.at = _swing(_seats[s.on].bed, t)
		s.from = s.at
		m.rig.position = s.at
		if t >= 5.7 or t <= 0.0:
			m.man.clip_speed(0.0)
			s.erase("swings")
	elif s.then != "":
		s.wait = float(s.wait) - delta
		if float(s.wait) <= 0.0:
			s.then = ""
			if s.kind == "lie":
				s.swings = true
				m.pose = s.clip
				_lie(m, s, _seats[s.on], 0.45)
				return
			m._play(s.clip, DOWN_OVER)
		elif s.kind == "lie" and m.clip == DOWN and float(s.wait) < 0.85:
			m._play(SITS, DOWN_OVER)
	if s.kind == "pilot":
		m.yaw = float(_pilots[s.on].yaw)
		m.rig.rotation = Vector3(0, m.yaw, 0)


## What we had him do, he does no more.
func _let_go(m: LiveMan, s: Dictionary) -> void:
	if s.has("bench"):
		m.body.legs = null
		m.body.bow = 0.0
		s.erase("bench")
	if m.body != null and _seats[s.on].has("bow"):
		m.body.bow = 0.0
	if s.kind == "lie":
		_unlie(m, s)
	if s.own and m.pose in [s.clip, SITS]:
		m.pose = ""


## Up off it, and then on with what he was told.
func _get_up(id: String, m: LiveMan, s: Dictionary) -> void:
	if not s.own or not s.kind in ["sit", "pilot", "lie"]:
		_let_go(m, s)
		m.wait = maxf(m.wait, 0.2)
		if m.pose == "":
			m._stand(0.6)
		return
	var x: Transform3D = marks[s.on]
	var plan := _stage._paths()
	if _at_table(s.on) and m.body != null:
		var to := m.pos() if m.way.is_empty() else m.way[-1]
		var side := _bench_side(m, x, to - m.pos())
		s.bench = CrewBench.on(m.body, m.rig.get_parent_node_3d().global_transform * x, side, true)
		_rising[id] = {"t": 0.0, "from": m.rig.position, "out": CrewBench.beside(x, side).origin, "s": s, "lies": false, "back": false}
		m.wait = 0.2
		return
	var out: Vector3
	var back := false
	if s.kind == "lie":
		out = _seats[s.on].bed.at
	elif s.kind == "pilot":
		out = x.origin + Vector3(-0.1 if s.on == "copilot" else 0.1, 0, 0.95)
	else:
		var on := Vector3(sin(m.yaw), 0, cos(m.yaw))
		# (a little further from a bunk, where his arm swings back as he turns)
		out = m.rig.position + on * (UP_AHEAD + (0.07 if _seats[s.on].has("bow") else 0.0))
		if plan != null and _room_before(m.rig.position, on) == Vector3.INF:
			# (at a table: back over the bench)
			for d: float in [0.6, 0.75, 0.9]:
				var p := m.rig.position - on * d
				if plan.is_free(Vector2(p.x, p.z)):
					out = p
					back = true
					break
			if not back:
				var p := plan.nearest(Vector2(out.x, out.z), Vector2(out.x + on.x, out.z + on.z))
				if p.distance_to(Vector2(out.x, out.z)) < 1.0:
					out = Vector3(p.x, 0, p.y)
	out.y = _floor(Vector2(out.x, out.z))
	var r := {"t": 0.0, "from": m.rig.position, "out": out, "s": s, "lies": s.kind == "lie" and m.pose == s.clip and not s.has("eyes"), "back": back}
	if r.lies:
		m.man.play_part(s.clip, SWINGS, LAID, 0.5, -1.05)
	elif back:
		m.clip = DOWN
		m.man.play_part(DOWN, 0.15, 1.6, 0.25, -1.1)
	else:
		m._play(UP, 0.25, 0.0)
	_rising[id] = r
	m.wait = 0.2


func _rise(id: String, delta: float) -> void:
	var r: Dictionary = _rising[id]
	var m: LiveMan = _stage.men.get(id)
	if m == null or not is_instance_valid(m.rig):
		_rising.erase(id)
		return
	if m.doing == LiveMan.STAND and m.boss == null or m.pos().distance_to(Vector2(r.from.x, r.from.z)) > 1.6:
		# (put somewhere else meanwhile)
		_rising.erase(id)
		_let_go(m, r.s)
		if m.pose == "":
			m._stand(0.0)
		return
	m.wait = 0.1
	r.t = float(r.t) + delta
	var bench: CrewBench = r.s.get("bench")
	if bench != null:
		if not _over_bench(m, bench, r.s.clip, delta):
			return
		r.out = m.rig.position
		_clear[id] = -bench.seat.basis.z * 0.2
	elif r.lies:
		var t := m.man.clip_time()
		m.rig.position = _swing(_seats[r.s.on].bed, t)
		if t <= SWINGS + 0.02 or float(r.t) > 3.0:
			# (he sits on the edge of it, his helmet back on)
			r.lies = false
			r.t = 0.0
			r.from = m.rig.position
			_unlie(m, r.s, false)
			m.pose = SITS
			m._play(UP, 0.4, 0.0)
	elif r.back or r.s.kind == "pilot":
		m.rig.position = (r.from as Vector3).lerp(r.out, smoothstep(0.15, 1.0, float(r.t) / 1.25))
	else:
		# (up over his own boots, and only then a step away from it)
		# (off a high table he slides while he straightens: he'd stand in the air before it)
		var u := smoothstep(0.1, 0.9, float(r.t)) if float(r.from.y) - float(r.out.y) > 0.15 else clampf((float(r.t) - UP_STANDS) / 0.3, 0.0, 1.0)
		m.rig.position = (r.from as Vector3).lerp(r.out, u)
		if m.body != null and _seats[r.s.on].has("bow"):
			m.body.bow = float(_seats[r.s.on].bow) * (1.0 - smoothstep(0.35, UP_STANDS, float(r.t)))
		if float(r.t) >= UP_STANDS and m.clip == UP:
			m.pose = "" if r.s.own and m.pose in [r.s.clip, SITS] else m.pose
			m._stand(0.3)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	if bench == null and (r.lies or float(r.t) < (1.25 if r.back or r.s.kind == "pilot" else UP_STANDS + 0.3)):
		return
	_rising.erase(id)
	_let_go(m, r.s)
	m.rig.position = r.out
	if m.boss == null and m.way.size() > 1:
		# (his way began on the seat: now it begins here)
		var here := Vector2(r.out.x, r.out.z)
		var way := _stage.way(here, m.way[-1], m)
		if way.size() > 1 and CrewPaths.length(m.way) < CrewPaths.length(way) * 1.6 + 1.5:
			m.way = way
		else:
			m.way[0] = here
		m.total = CrewPaths.length(m.way)
		m.gone = 0.0
		m.doing = LiveMan.TURN if m.total > 0.12 and absf(angle_difference(m.yaw, m._heading())) > 0.9 else m.doing
	if r.back or r.s.kind == "pilot":
		m._stand(0.45)
	m.wait = 0.0


## Flat on his back, his helmet and his pack beside the bed (CrewRest).
func _lie(m: LiveMan, on: Dictionary, s: Dictionary, blend := 0.0) -> void:
	var man := CrewWalk.Man.new()
	man.id = m.id
	man.rig = m.man
	man.place = s.bed
	var w := CrewWalk.new()
	var rest := CrewRest.new(w, man)
	w.free()
	rest.walk = null
	rest.hurt = true
	rest.down = true
	m.yaw = CrewBody._yaw((marks[on.on] as Transform3D).basis)
	m.rig.rotation = Vector3(0, m.yaw, 0)
	if m.body != null:
		m.body.reset()
		m.body.lying = rest
	m.clip = _bed_clip(m, s.clip)
	if blend > 0.0:
		m.man.play_part(m.clip, SWINGS, 5.8, blend, 1.05, SWINGS)
	else:
		m.man.play_anim(m.clip, 0.0, CrewRest.LIES_AT)
		m.man.clip_speed(0.0)
	m.man.lies_down(1.8)
	on.things = []
	for e in [["helmet", s.bed.hat], ["back", s.bed.pack]]:
		var n := m.man.take_off(e[0])
		if n == null:
			continue
		add_child(n)
		RoomDressing._set_layer(n, RoomDressing.ANNEX_LAYER)
		var to: Vector3 = s.bed.face
		n.transform = Transform3D(Basis(Vector3.UP, atan2(to.x - e[1].x, to.z - e[1].z) + 0.2), e[1])
		if TrooperRig.too_long(n):            # (Bell's launcher: down along the bed)
			var along := (s.bed.bed as Transform3D).basis.orthonormalized()
			n.transform = TrooperRig.put_down(n, Transform3D(along, e[1] - along.x * 0.44))
		(on.things as Array).append(n)
	m.man.wear(false, false)


func _unlie(m: LiveMan, s: Dictionary, cut := true) -> void:
	if not s.has("things"):
		return
	for n: Node in s.things:
		n.queue_free()
	s.erase("things")
	m.man.wear(true, true)
	m.man.lies_down(0.0)
	m.man.clip_speed(1.0)
	if m.body != null:
		m.body.lying = null
		if cut:
			m.body.reset()
