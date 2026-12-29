extends "res://verify_polar_studio.gd"
const Products=preload("res://guard_shelf.gd")
func stock():return Products.KEY
func mount():Products.new().build(z)
func pose(id):
	if id in Products.Carrier.MODELS:return Vector3(.142,-.417,.034)
	if id in ["ng_mich","ng_riot","ng_fire"]:return Vector3(.14,-.575,.056)
	return Vector3(.132,.669,-.071)
func subject(id):
	var item=z.make_asset(id)
	for p in item.find_children("*","MeshInstance3D",true,false):p.lod_bias=18.
	return item
func check_live(view,_target,item,key,test):
	for part in item.find_children("*","MeshInstance3D",true,false):
		var costs=part.mesh.get_meta("counts",[])
		test.check(costs.size()>0 and (costs.size()>=4 or costs[0]<1000),"baked surfaces "+key+" "+str(part.name)+" "+str(costs))
	if item.has_node("Lining"):
		item.get_node("Lining").transform=Transform3D.IDENTITY
	item.rotation=Vector3(.26,3.92,-.02) if key in Products.Carrier.MODELS else Vector3(.21,.785,-.038)
	var box=frame(_target)
	var cam=view.get_camera_3d()
	cam.size=maxf(box.size.x,box.size.y)*1.106
	cam.look_at_from_position(box.get_center()+Vector3.BACK*2.12,box.get_center())
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var image=view.get_texture().get_image()
	test.check(image.save_png(folder+"/gear_"+key+".png")==OK,"inside "+key)
