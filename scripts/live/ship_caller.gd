class_name ShipCaller
extends LiveMan
## Somebody whose eyes aren't where a standing man has them: small and blue on
## the holotable, or sat on a stool in the cell. Who listens to him looks at
## his face, not at the ceiling over it.

var high := 1.08               # his eyes, above his feet
var under := 0.0               # metres under what he looks at that his face is turned (his eyes do the rest)


static func take_in(s: LiveStage, who: String, r: Node3D, eyes_at: float) -> LiveMan:
	var m := ShipCaller.new()
	m.high = eyes_at
	m.stage = s
	m.id = who
	m.wear(r)
	s.men[who] = m
	LiveStage.show_up(r)
	return m


## He has something to say: small as he is a nod hardly shows, so he opens his
## hands, and comes out from behind his back for it. `g`: what the line asks for.
func hands(g: String) -> String:
	if man == null or man.anim_cycle.size() < 2 or g.contains("shake") or g.contains("sigh"):
		return g
	if man.flow != null and man.flow._behind():
		man._cycle_i = 1
		man._next_cycle(0.8)
		return g if g != "" else "gest/nod"
	return "gest/hands_forward"


func eyes() -> Vector3:
	return rig.position + Vector3(0, high, 0)


func _mind(delta: float) -> void:
	super(delta)
	if under != 0.0 and looks != Vector3.INF and look != null:
		looks.y -= under
