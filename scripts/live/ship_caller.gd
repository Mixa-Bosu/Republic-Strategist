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


func eyes() -> Vector3:
	return rig.position + Vector3(0, high, 0)


func _mind(delta: float) -> void:
	super(delta)
	if under != 0.0 and looks != Vector3.INF and look != null:
		looks.y -= under
