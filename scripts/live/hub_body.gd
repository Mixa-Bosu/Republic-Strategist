class_name HubBody
extends RefCounted
## You, aboard the Mixoo-1, for your own eyes: LiveBody under the walk of the
## command room. Made the first time you're on your feet there.
##
##   _feet.tick(delta)      every frame you walk, after the walk itself

var room: Node3D              # the command room
var own: LiveBody
var _lit := 0
var _ghost := false           # only your shadow is there


func _init(r: Node3D) -> void:
	room = r


func tick(delta: float) -> void:
	# (Not at a desk or on your way to one: the view isn't in your head then.
	# And not at the table with your stew, with your cards, at the range, in the
	# co-pilot's seat, on the ladder, or on the pages about your fighter, which look at her from behind you.)
	var yours: bool = room.walking and not room._moving_view and room._desk_k <= 0.0 and not room._dinner.sits() and not room._cards.sits() and not room._copilot.unseen() and not room.at_range() \
			and room.catwalk.going == 0 and room._fighter_k <= 0.0
	if own == null:
		if not yours:
			return
		var rig := LiveStage.dressed("you", LiveLooks.you())
		rig.name = "You"
		room.add_child(rig)
		if rig.skeleton() == null:
			return
		own = LiveBody.new(rig)
	own.show(yours)
	if not yours:
		return
	# (your arms hang at your sides: with a blaster in your hands you'd have four)
	_shade_only(room._range != null and room._range.carries())
	var you: HubWalk = room._walk
	own.crew.floor_at = you.floor_at if you.floor_at.is_valid() and room._deck == "hub" else Callable()
	var was := own.rig.position
	own.walks(delta, you)
	# (put somewhere else all at once: it doesn't lean after you as if you had run there)
	if was.distance_to(own.rig.position) > 0.6:
		own.crew.reset()
	_light()
	if room.catwalk.up:
		room._roam.shade.keep(own.rig, you.pos.y, 0.6)
	else:
		room._roam.shade_under(own.rig, CrewLife.room_at(you.pos))


func _shade_only(yes: bool) -> void:
	if yes == _ghost:
		return
	_ghost = yes
	for g: GeometryInstance3D in own.rig.find_children("*", "GeometryInstance3D", true, false):
		if yes and g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			g.set_meta("ghost", true)
		elif not yes and g.has_meta("ghost"):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			g.remove_meta("ghost")


## The rooms have lights of their own (CrewWalk.LIT).
func _light() -> void:
	var where: String = room._room_at(room._walk.pos)
	var layers: int = CrewWalk.LIT.get({"medbay": "med", "lockers": "lock", "bunks": "bunk"}.get(where, where), 1)
	if layers == _lit:
		return
	_lit = layers
	for v: VisualInstance3D in own.rig.find_children("*", "VisualInstance3D", true, false):
		v.layers = layers
