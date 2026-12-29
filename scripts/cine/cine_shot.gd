class_name CineShot
extends Node3D
## One shot of a cutscene: a little 3D scene with its own camera, sun and
## sky, and a list of steps that move it. Built by CineShots, played by a
## CineStage. Everything in a shot is placed from the clock (`t`, seconds
## since the shot began), so a shot can be held, replayed or jumped into.

var length := 6.0                 ## seconds until the shot has said what it has to say
var holds := true                 ## it keeps moving after `length` (a backdrop for story lines)
var cam: Camera3D
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var steps: Array[Callable] = []   ## func(t: float, dt: float)
var caption := ""                 ## a line of small print for the corner of the screen
var words_wait := 0.0            ## the title in the corner comes up this much later (the scene opens on something else first)
var white := 0.0                  ## 0-1: how much of the picture is lost in cloud (the stage whites it out)
var veil := Color(0.93, 0.95, 0.98)   ## ...and the colour of that cloud (dark at night: see CineWeather)
var dark := 0.0                   ## 0-1: fade to black
var smear := Vector2.ZERO         ## how far a turn of the camera wipes the picture (parts of its width and height)
var shake := 0.0                  ## camera shake, in degrees
var sounds: Array = []            ## [[seconds, sfx name, dB], ...]: played once each by the stage
var beds: Array = []              ## [[from, till, sfx name, dB, fade in, fade out, begun], ...]: a loop under a stretch of it (till -1: as long as the shot is on; begun: when its first round began, if that wasn't at `from`, so that one stretch goes on where the last one left off)
var beds_out := -1.0              ## seconds the beds take to go once the scene is over, by loudness (below 0: the stage's own short fade)
var music: Array = []             ## [[seconds, dB, seconds it takes], ...]: the music that is playing is eased to a level as the shot gets there
var says: Array = []              ## lines said in it, in a box over the speaker: see CineSay
var cues := {}                    ## what the story has told it happened, by name -> the shot's second it was told (see `cue`)
var clock := 0.0                  ## the second of the last frame
var _shake_at := Vector3.ZERO
var _seed := randf() * 100.0
var _lamps: Array = []            ## every ship's running lights (CineKit.Lamps)
var _lamps_for := -1


func _init() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.8)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_energy = 1.7
	sun.rotation_degrees = Vector3(-28, 140, 0)
	add_child(sun)
	# The far side of a hull is never pitch black: a cool light from below
	# and behind, like the glow of the world she is flying over.
	fill = DirectionalLight3D.new()
	fill.light_color = Color(0.5, 0.66, 1.0)
	fill.light_energy = 0.38
	fill.rotation_degrees = Vector3(40, -30, 0)
	add_child(fill)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.2
	cam.far = 60000.0
	add_child(cam)
	cam.current = true


## Where the sunlight comes from (pointing at the sun).
func sun_dir() -> Vector3:
	return sun.global_transform.basis.z.normalized() if sun.is_inside_tree() else sun.transform.basis.z.normalized()


## Add a step: func(t, dt). Steps run in the order they were added.
func step(f: Callable) -> void:
	steps.append(f)


## Something happens that the picture should show, at the story's own moment
## and not the shot's: a story's [flash ...] over a [cine ...] says "flash".
## The shot's steps look in `cues` for when. Only the first time counts.
func cue(what: String) -> void:
	if not cues.has(what):
		cues[what] = clock


func frame(t: float, dt: float) -> void:
	clock = t
	for s in steps:
		s.call(t, dt)
	# The ships' running lights blink on the shot's clock.
	if _lamps_for != get_child_count():
		_lamps_for = get_child_count()
		_lamps = find_children("lamps", "", true, false)
	for l in _lamps:
		(l as CineKit.Lamps).frame(t)
	if shake > 0.0:
		# After the steps have aimed the camera: a few degrees of rattle.
		var n := Vector3(sin(t * 31.0 + _seed) + sin(t * 17.3), sin(t * 27.0 + _seed * 2.0) + sin(t * 13.1), sin(t * 23.0)) * 0.5
		cam.rotation += n * deg_to_rad(shake)


## Aim the camera: from `pos`, looking at `target`, rolled `roll` degrees.
func look(pos: Vector3, target: Vector3, roll := 0.0) -> void:
	cam.look_at_from_position(pos, target, Vector3.UP)
	if roll != 0.0:
		cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(roll))
