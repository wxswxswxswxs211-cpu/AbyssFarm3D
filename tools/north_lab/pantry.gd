extends "res://galley_mesh.gd"
# One packed scene per item, including the seal and its opening pivot.
const BRINE=82.45
const STOCK=["tin0","tin3","tin6","lighter","flip","opener"]

func build(z):
	prepare(z)
	preload("res://matchbook.gd").new().prepare_batch(z,cloth)
	preload("res://tinned.gd").new().prepare_batch(z,cloth)

# The lid swings on the same hinge across desk, hand and pack views.
static func state(model,opened,turning=false):
	var seal=model.find_child("Seal",true,false)
	if not seal:return
	seal.visible=not opened or turning
	seal.get_parent().get_node("Contents").visible=opened or turning
