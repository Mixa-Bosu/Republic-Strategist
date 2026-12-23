class_name DeckPlans
extends RefCounted
## The floor plans of the ships you board, one per class, and what their
## commanders make of them (Casper, Dec 23: "can we get a variety of ship maps
## depending on the ship we knock down, and how some layouts might be slightly
## different even if they are the same ship due to the way the commanders run
## them?"). ShipDeck.plan() reads them.
##
## A map is drawn in modules of the hallway kit (4 x 4 tiles each):
##   H  hangar, 3 x 3      B  bridge, 3 x 3
##   O  round operations room, 3 x 3, a door on its west and east side
##   C  cargo hold, 3 x 3, its own door on the west side
##   X  something nobody can walk through (the ion cannon)
##   #  corridor; two of them side by side are joined
##   < > ^ v  corridor with a bulkhead door on that side
##   a-z  a room (its row in "rooms"), . nothing
## A corridor next to H, O or C opens into it only on the middle of its side,
## or where "open" says so. "sealed": the hangar's own door is shut for good.
##
## rooms: kind, door = the side its corridor is on, long = the way a long room
## reaches one module further. swap: pairs of rooms of one shape that may
## change places from ship to ship. wait: rounds their leader spends on the
## computers before he runs for the pods.

const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
const E := Vector2i(1, 0)
const W := Vector2i(-1, 0)

const SHIPS := {
	# A comms frigate: one straight corridor. The first ship you ever board.
	"munificent": {"deck": "frigate", "wait": 3, "map": [
			"HHH.a.cBBB",
			"HHH##>#BBB",
			"HHH.b.dBBB"],
		"rooms": {"a": ["security", S], "b": ["barracks", N, E], "c": ["pods", S], "d": ["signals", N]},
		"swap": [["c", "d"]]},
	# Long and thin: the corridor turns twice before the bridge.
	"recusant": {"deck": "frigate", "wait": 4, "map": [
			".....d.BBB",
			"...c##<BBB",
			"HHHa#e.BBB",
			"HHH##b....",
			"HHH......."],
		"rooms": {"a": ["security", S], "b": ["barracks", W, S], "c": ["stores", E], "d": ["signals", S], "e": ["pods", N]},
		"swap": [["a", "c"], ["d", "e"]]},
	# A flagship: the way to the bridge goes through the operations room, or
	# round it by the crew's passage.
	"providence": {"deck": "capital", "wait": 5, "map": [
			"...d.e.f....",
			"...#####....",
			"HHH#OOO#.BBB",
			"HHH#OOO#<BBB",
			"HHHaOOOb.BBB"],
		"rooms": {"a": ["security", N], "b": ["pods", N], "d": ["stores", S], "e": ["barracks", S, E], "f": ["signals", S]},
		"swap": [["a", "d"], ["b", "f"]]},
	# The ion cannon runs through the middle of her: a corridor on each side.
	"subjugator": {"deck": "super", "wait": 6, "map": [
			".....a..c.....",
			"HHH######.pBBB",
			"HHH#XXXX#<#BBB",
			"HHH######.qBBB",
			"....b..e......"],
		"rooms": {"a": ["barracks", S, E], "b": ["barracks", N, E], "c": ["security", S], "e": ["stores", N], "p": ["pods", S], "q": ["signals", N]},
		"swap": [["c", "e"], ["p", "q"]]},
	# A freighter first: everything goes through her cargo hold.
	"lucrehulk": {"deck": "super", "wait": 6, "map": [
			"........ap....",
			"HHH.CCC###.BBB",
			"HHH#CCC.s#<BBB",
			"HHH.CCC###.BBB",
			"........bq...."],
		"open": {"C": [[7, 1], [7, 3]]},
		"rooms": {"a": ["barracks", S, W], "b": ["barracks", N, W], "s": ["security", N], "p": ["pods", S], "q": ["signals", N]},
		"swap": [["p", "q"]]},
	# One of ours, taken: two corridors from the hangar, and the crew's rooms
	# between and beside them. (Only the Emberwake.)
	"venator": {"deck": "capital", "wait": 5, "map": [
			"....a..c.....",
			"HHH######.BBB",
			"HHH.d#.e#<BBB",
			"HHH######.BBB",
			"....b...f...."],
		"open": {"H": [[3, 1], [3, 3]]}, "sealed": true,
		"rooms": {"a": ["barracks", S, E], "b": ["quarters", N, E], "c": ["security", S], "d": ["stores", N], "e": ["signals", S], "f": ["pods", N]},
		"swap": [["c", "d"], ["a", "b"]]},
}

## The ship a deck size stood for before every class had its own (v0.137).
const OF_SIZE := {"frigate": "munificent", "capital": "providence", "super": "subjugator"}

## How her commander runs her. shown: the words on her card.
const HABITS := {
	"book": {"shown": "By the book"},
	"walls": {"shown": "Barricades"},                  # crates across the corridors
	"greeters": {"shown": "Guards the hangar"},        # the first of them are already in it
	"bridge": {"shown": "Guards the bridge"},          # one more heavy up there, fewer on the way
	"runner": {"shown": "Early escape"},               # pods near the bridge, one more on them, and he goes two rounds sooner
	"hoard": {"shown": "Extra strongboxes"},           # two more, and somebody on each
	"full": {"shown": "Extra droids"},                 # more of them, none of them special
}
## What a named admiral's way of fighting (Admirals.TRAITS) comes to aboard.
const OF_TRAIT := {"veteran": "walls", "calculating": "book", "coward": "runner", "iron": "bridge", "butcher": "greeters", "swarm": "full"}
const FULL := 1.2                                      # "full": this many times the droids


static func kind_of(name: String) -> String:
	return name if SHIPS.has(name) else String(OF_SIZE.get(name, "munificent"))


## The way this ship is run, from the ship herself: her admiral's, or one that
## goes with her number.
static func habit(d: Dictionary) -> String:
	if HABITS.has(String(d.get("habit", ""))):
		return String(d.habit)
	if d.has("story"):
		return "book"
	var adm: Dictionary = Admirals.by_id(String(d.get("admiral", "")))
	if not adm.is_empty():
		return String(OF_TRAIT.get(String(adm.trait), "book"))
	var all: Array = HABITS.keys()
	return String(all[posmod(seed_of(d) / 7, all.size())])


## The same ship is laid out the same way on every visit. (Ships from an older
## save have no seed of their own yet: their number will do.)
static func seed_of(d: Dictionary) -> int:
	return int(d.get("seed", hash([String(d.get("name", "")), int(d.get("id", 0))]) & 0x3fffffff))


## Her map as rows of letters, turned over (port for starboard) or not.
static func rows(ship: String, over: bool) -> Array:
	var m: Array = (SHIPS[ship].map as Array).duplicate()
	if over:
		m.reverse()
	return m


## The same for a direction on it.
static func way(v: Vector2i, over: bool) -> Vector2i:
	return Vector2i(v.x, -v.y) if over else v
