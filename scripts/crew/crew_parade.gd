class_name CrewParade
extends RefCounted
## You walk past a man of the Military Police who stands watch: he braces up
## while you're still coming, so that you see him do it, his eyes go with you,
## and once you're past he takes his rifle down again (ParadeMoves). Then he
## leaves it for a minute or two.
##
## CrewWalk has `mind` called for everybody aboard, each frame before he's
## posed. The two of the Coruscant Guard who may stand in down in the brig do
## the same (BrigDesk).

const SOON := [0.45, 3.2]      # seconds till you're level with him: the rifle takes 0.9 of them, and in the last one he's out of your sight
const SURE := 0.2              # seconds you've been headed his way (you only turn round, and he stays as he is)
const PASSES := 3.6            # metres you go by him at, at most (either side of the brig's door it's 2.7, and you may come at an angle)
const SEES := 8.0
const MOVES := 1.0             # m/s: slower than that, you're only standing about
const BEHIND := -0.1           # he has you before him, or beside him at least
const AGAIN := [90.0, 150.0]  # seconds till the same man does it again
const TOGETHER := 0.6          # another who begins within this many seconds waits a moment ...
const AFTER := [0.14, 0.34]    # ... this long, so that no two do it as one

var crew: CrewWalk
var _clock := 0.0
var _next := {}                # who -> when he may again
var _comes := {}               # who -> how long you've been headed his way
var _last := -10.0             # when somebody began


func _init(c: CrewWalk) -> void:
	crew = c


func tick(delta: float) -> void:
	_clock += delta


## The space he stands in is the room's: his place and yours are both in it.
func mind(m: CrewWalk.Man, delta: float) -> void:
	if m.body == null or m.rifle == null and m.moves == null:
		return
	var here: bool = crew.room.walking and crew.room._deck == m.deck
	var you: Vector3 = crew.room._walk.pos
	if m.moves != null:
		m.moves.body = m.body
		m.moves.stands = m.doing == CrewWalk.STAY
		m.moves.whom = you if here else Vector3.INF
		if m.held or m.doing != CrewWalk.STAY or crew.room._ui_busy():
			m.moves.ease()
		m.moves.tick(delta)
	if m.rifle == null or not here or not may(m.id) or not on_post(m) or crew.room._ui_busy():
		_comes.erase(m.id)
		return
	if sure(m.id, CrewLife.room_at(m.rig.position) == CrewLife.room_at(you) and comes(you, crew.room._walk.vel, m.rig.position, m.yaw), delta):
		if m.moves == null:
			m.moves = ParadeMoves.new(m.rig, m.body)
		begins(m.id, m.moves)


## He's on watch with it in both hands, and nobody wants anything of him.
func on_post(m: CrewWalk.Man) -> bool:
	return crew.guard.is_one(m) and m.doing == CrewWalk.STAY and crew._on_watch(m, m.place) and m.rifle.at_rest() \
		and m.rig.visible and m.rig.playing() == CrewRifle.WATCH and m.turn.is_empty() and not m.held and not m.busy \
		and m.look == Vector3.INF and m.next.is_empty() and not _on_platform(m)


## On the brig's platform he makes room for you instead (BrigDesk).
func _on_platform(m: CrewWalk.Man) -> bool:
	return m.place.has("guard") and absf(m.rig.position.y - float(crew.room._decks.hangar.y) - BrigRoom.HIGH) < 0.05


## Is it long enough ago? who: his id, or his rig if he has none.
func may(who: Variant) -> bool:
	return _clock > float(_next.get(who, -1.0))


## You're headed his way, and have been for a moment.
func sure(who: Variant, headed: bool, delta: float) -> bool:
	if not headed:
		_comes.erase(who)
		return false
	_comes[who] = float(_comes.get(who, 0.0)) + delta
	return _comes[who] >= SURE


## Up it comes, until you're past.
func begins(who: Variant, moves: ParadeMoves) -> void:
	# (the second of two waits a moment)
	var late := randf_range(AFTER[0], AFTER[1]) if _clock - _last < TOGETHER else 0.0
	if moves.brace(ParadeMoves.BRACES, 1.0, late):
		_last = _clock
		_next[who] = _clock + randf_range(AGAIN[0], AGAIN[1])


## Will whoever walks there at `vel` go by a man who stands at `at` and looks
## that way, and soon?
static func comes(who: Vector3, vel: Vector3, at: Vector3, yaw: float) -> bool:
	var v := Vector2(vel.x, vel.z)
	var to := Vector2(who.x - at.x, who.z - at.z)
	if v.length() < MOVES or absf(who.y - at.y) > 1.0 or to.length() > SEES or to.normalized().dot(Vector2(sin(yaw), cos(yaw))) < BEHIND:
		return false
	var soon := -to.dot(v) / v.length_squared()
	return soon > float(SOON[0]) and soon < float(SOON[1]) and (to + v * soon).length() < PASSES
