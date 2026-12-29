extends RefCounted
const Helmet=preload("res://guard_head.gd")
const Carrier=preload("res://guard_vest.gd")
const KEY=Helmet.MODELS+Carrier.MODELS
func build(z,bake=true):
	var h=Helmet.new()
	h.stock(z)
	for key in Helmet.MODELS:h.make(z,key,bake)
	var c=Carrier.new()
	c.stock(z)
	for key in Carrier.MODELS:c.make(z,key,bake)
