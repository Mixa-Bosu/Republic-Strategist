extends "res://scripts/live/places/vet_lobby.gd"
## The lobby of 1140 as they walk in from the street: vet_lobby in the evening,
## and the two still in the 83rd's cloaks (VetWayCloak), their rifles under
## them. They wear them up in the lift, and take them off in the flat.
##
##   [place vet_flat_lobby evening]


func person(role: String, on: String, more := {}) -> TrooperRig:
	if state != "evening" or not role in ["first", "second"]:
		return super(role, on, more)
	return VetWayCloak.man(self, role, on)
