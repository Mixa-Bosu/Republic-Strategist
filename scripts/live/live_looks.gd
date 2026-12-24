class_name LiveLooks
extends RefCounted
## What people wear in the story's live scenes who the rest of the game never
## shows: you.

## Which of the four looks without armour below you have: "a", "b", "c" or
## "d". "" = none of them yet, the black and gold set.
const PICKED := ""

## The four, on one body (assets/models/general.glb, on the clones' skeleton).
## Every mesh in it ends in the letters of the looks that wear it, and its
## material is the name of its picture: "general_a_<name>.jpg", or
## "general_<name>.jpg" for all of them. Any of them works as a look
## ("general:a") wherever a clone's does.
const MODEL := "res://assets/models/general.glb"
## The clones' own box, with all they can wear on their heads: with that he
## comes out as big as they are, and stands where they stand.
const BOX := AABB(Vector3(-0.501936, -0.002084, -0.297492), Vector3(1.008801, 1.455231, 0.46953))
## What else belongs to a look, in the words of Bodygroups.
const WEARS := {"c": "|poncho=1|cloth=general"}


## You, seen from outside. What the Separatists did to you in that lab keeps
## you out of armour (Casper: "what you wouldve looked liked when you were able
## to wear armour" is the black and gold set, from before).
static func you() -> String:
	return "general:" + PICKED if PICKED != "" else VnBust.look_of("hc_you")


static func is_general(look: String) -> bool:
	return look.begins_with("general:")


## "general:c" with all that belongs to it.
static func full(look: String) -> String:
	return look + String(WEARS.get(_which(look), "")) if is_general(look) and not look.contains("|") else look


static func _which(look: String) -> String:
	return look.trim_prefix("general:").get_slice("|", 0)


## The model made ready for one of the looks: the other looks' pieces go, his
## own get their pictures.
static func dress(model: Node3D, look: String) -> void:
	var who := _which(look)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var bits := String(mi.name).split("_")
		if not bits[bits.size() - 1].contains(who):
			mi.get_parent().remove_child(mi)
			mi.free()
	var b := Bodygroups.decode(full(look))
	if b.poncho:
		var cloth := PonchoCloth.paint(false, false, String(b.cloth))
		PonchoCloth.paint(false, true, String(b.cloth)).set_shader_parameter("lining", false)   # (dark as it is)
		Bodygroups._add(model, "res://assets/models/poncho_scarf_bare.scn")
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh.surface_get_material(0).resource_name == "poncho":       # (the scarf, and his hood)
				mi.material_override = cloth
	Models.fix_materials(model, ["general_%s_" % who, "general_"])
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as StandardMaterial3D
			if m != null:
				_finish(m, mi.mesh.surface_get_material(i).resource_name)


## Its folds ("general_<name>_n.jpg") and where it shines
## ("general_<name>_r.jpg"). The coat is cut out of the overalls and has theirs.
static func _finish(m: StandardMaterial3D, called: String) -> void:
	if called == "glow":
		m.albedo_color = Color("a85a14")
		m.emission_enabled = true
		m.emission = Color("ff6a0a")
		m.emission_energy_multiplier = 0.6
		return
	var from := "suit" if called == "coat" else called
	var folds := Models.model_texture("general_%s_n" % from)
	if folds != null:
		m.normal_enabled = true
		m.normal_texture = folds
	var shine := Models.model_texture("general_%s_r" % from)
	if shine != null:
		m.roughness = 1.0
		m.roughness_texture = shine
	elif called in ["cloth", "hair"]:
		m.roughness = 0.9
	if from in ["suit", "cloth", "hands"]:
		m.metallic_specular = 0.2       # (washed out cloth: nothing on it shines)
