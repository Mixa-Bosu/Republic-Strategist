class_name HunkerTips
extends PanelContainer
## Sgt Hunker talks you through your first space battle (Casper, Dec 18:
## "a tutorial space battle with drop-in tips from SGT Hunker that introduces
## boarding a disabled ship"). His opening line is Casper's too (v0.40.1):
## "but for the sake of this explanation, ive got time manipulation powers, so
## lets move it to 300x normal speed". He says the speed the battle really
## runs at (Prologue.SPACE_SPEED): at 300x the fight would be over in ten
## seconds, and Casper wants about five minutes. Only in the space tutorial over Anaxes
## (Prologue). space_view.gd calls step() every frame with what it sees; the
## first tip that isn't done and whose moment has come is shown. A tip is
## done when you do what it says, or when you press "Got it".

## id, text, when (the moment it shows), auto (what finishes it on its own).
## when: "" = straight away, "crippled", "over". auto: "", "sel", "deck", "prize".
const TIPS := [
	["hello", "Sgt Hunker on the comm, sir! Up here a fight runs on the war's clock, turn after turn, and a real one like this lasts hours. But for the sake of this explanation, I've got time manipulation powers, so let's move it to {speed}x normal speed. Five minutes and we're done.", "", ""],
	["view", "Hold the right mouse button to look all the way round, wheel to zoom, WASD to slide along. Have a look about, sir.", "", ""],
	["select", "Click one of our ships, or her picture along the bottom. The command wheel opens around her: attack, move, hold, and her special abilities.", "", "sel"],
	["orders", "With a ship selected, right-click an enemy to put her guns on it. On a big ship, right-click one of the glowing hardpoints to aim at that part: shields, guns, engines or the bridge.", "", ""],
	["deck", "The Steadfast's a carrier. Select her and the flight deck opens over the fleet strip. Ready a squadron for those vulture wings: it costs supplies, and fighters are what kill fighters.", "", "deck"],
	["prize", "See the Munificent? Don't blow her apart. Flip the Prizes switch, top right, and our gunners disable her instead of killing her. Then we can board her.", "", "prize"],
	["auto", "Auto, next to it, lets your captains fight on their own. Out in the real war that's how a long fight carries on while you run the rest of the map. Pause any time with Space and step in when it matters.", "", ""],
	["crippled", "She's dead in space! Shields down, engines out, droids still aboard. Finish off the rest and she's ours to board.", "crippled", ""],
	["over", "Sky's ours, sir! Close this and the frigate goes up on the Prizes board. Send a detachment across and catch her captain before he gets to an escape pod.", "over", ""],
]

## The defence lesson (v0.50; Casper: "the separatist take notice, and
## immediately send forces from their closest planet to retaliate, you are
## then introduced to the defensive mechanics when it comes to space
## battles"). Same rules as TIPS.
const DEFENCE_TIPS := [
	["hello", "They're here, sir! Same time manipulation powers as last time: {speed}x normal speed. This time we're the ones holding the line.", "", ""],
	["orbitals", "See what's in orbit with us? Whatever you built in Anaxes' orbit slots fights for her: satellites shred fighters, mines chew up anything that closes. They fight even when we've got no ships here.", "", ""],
	["plan", "Our ships started where Anaxes' defence plan put them. You can change it any time from Anaxes' panel: the formation, where each ship waits, and what the batteries shoot first.", "", ""],
	["hold", "Watch the goals, top left. An attacker wins by holding orbit. Keep ships close to the planet and they can't take it, however long they stay.", "", ""],
	["flag", "The Recusant's their flagship. Knock her out and the rest lose their nerve. Select a ship and right-click the flagship to put her guns on it.", "", "sel"],
	["over", "They're running, sir! Anaxes is ours, and now every droid in the sector knows it.", "over", ""],
]

var lesson := "space"   ## "space" (the first battle) or "defence"
var done := {}
var current := ""
var _text: Label
var _line: Speech   # he hums it as it types (v0.56)
var _seen := {}     # moments that have come: "crippled", "over"


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.box(Color(0.02, 0.03, 0.05, 0.94), Color("4f9ae8"), 8, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var who := UITheme.label("Sgt Hunker · on the comm", 12, Color("4f9ae8"))
	who.add_theme_font_override("font", UITheme.kfont())
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	var ok := UITheme.button("Got it", func():
		if current != "":
			done[current] = true
			current = "")
	ok.add_theme_color_override("font_color", UITheme.GOLD)
	head.add_child(ok)
	_text = UITheme.label("", 16, UITheme.TEXT, true)
	col.add_child(_text)
	visible = false


## Where the space view has room for him: between the goals (top left) and the
## battle log (top right) on a wide window, under the goals on a narrow one.
func place(at: Vector2, width: float) -> void:
	custom_minimum_size.x = width
	position = at
	size = Vector2(width, 0)   # as tall as the words need, no taller


func reset() -> void:
	done.clear()
	_seen.clear()
	current = ""
	if _line != null:
		_line.stop()
	visible = false


func _process(delta: float) -> void:
	if _line != null and is_visible_in_tree():
		_line.tick(delta)


## seen: {"sel": bool, "deck": bool, "prize": bool, "crippled": bool, "over": bool}
func step(seen: Dictionary) -> void:
	for k in ["crippled", "over"]:
		if seen.get(k, false):
			_seen[k] = true
	var tips: Array = DEFENCE_TIPS if lesson == "defence" else TIPS
	var pick := ""
	for t in tips:
		var id: String = t[0]
		if done.has(id):
			continue
		if String(t[3]) != "" and seen.get(t[3], false):
			done[id] = true   # you did it already
			continue
		var when := String(t[2])
		if when != "" and not _seen.has(when):
			continue
		pick = id
		# The moment tips jump the queue: they're about what just happened.
		break
	for t in tips:
		var when := String(t[2])
		if when != "" and _seen.has(when) and not done.has(t[0]):
			pick = t[0]
	if pick != current:
		current = pick
		for t in tips:
			if t[0] == pick:
				_line = Speech.type_out(_text, "hunker", String(t[1]).replace("{speed}", str(int(Prologue.SPACE_SPEED))), {"radio": true})
		if pick == "" and _line != null:
			_line.stop()
		if pick != "":
			Sfx.play("ui_confirm")
	visible = current != ""
