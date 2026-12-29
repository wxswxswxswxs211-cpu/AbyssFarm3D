extends "res://galley_mesh.gd"
const HEIGHT=.127
const COLORS=["soda","soda_pine"]
func build(z):
	prepare(z)
	var press=preload("res://bottles.gd").new()
	press.prepare_batch(z,cloth,press.COLD)
