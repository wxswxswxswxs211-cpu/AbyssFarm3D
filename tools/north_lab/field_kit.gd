extends "res://kit_shell.gd"
# Original near-camera silhouettes. Keep old keys, metre dimensions,
# placement supports and grips in both the field and the inventory.
const WOOD=["logpiece","pole","skewer","spit","supper"]
const FRUITS=["apple","pear","plum","prune"]
const AID=["MedKit_Gdt","PillBottle_Gdt","gauze"]
const MISC=["venison","chart","flask","pet","scissors","Flashlight"]
const STOCK=WOOD+FRUITS+AID+MISC

func build(z):
	prepare(z)
	var lights=preload("res://pocket_tools.gd").new()
	lights.prepare_batch(z,cloth)
	var press=preload("res://bottles.gd").new()
	press.prepare_batch(z,cloth,press.CANTEENS)
	preload("res://harvest.gd").new().prepare_batch(z,cloth)
	preload("res://redoubt.gd").new().prepare_batch(z,cloth)
