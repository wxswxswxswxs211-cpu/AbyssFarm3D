extends "res://street_shell.gd"
# The generated panels are already separate at their hinges. No proxy
# has to be swapped out when an occupant opens a door or takes a wheel.
const Book=Sites.Extra
func build(g,m,row):
	var slot=int(row.n)
	var id=Book.model(slot)
	var d=Book.data(id)
	body=m.parked(g.zone,Sites.origin(row),row.yaw,false)
	body.name="Motor_%03d"%slot
	body.transform=Sites.at(row)
	body.set_meta("street_car",slot)
	body.set_meta("surface","metal")
	size=d.size
	if d.category=="bike":size.y-=.195
	var shape=body.get_child(0)
	shape.shape.size=size
	shape.position.y=d.height-size.y*.5
	detail=preload("res://coach_detail.gd").new()
	detail.fit(body,id,slot,[])
	var panels=[detail.panels.Bonnet,detail.panels.Hatch]
	var service=1 if d.category=="boat" else 0
	if service:panels.reverse()
	entry={"slot":slot,"node":body,"body":body,"zone":g.zone,"model":id,
		"rig":detail,"detail":detail,"frame":Transform3D.IDENTITY,"layout":d,
		"angles":[0.,0.],"panels":panels,"engine_end":service,"bays":[],
		"leaves":[],"swing":[]}
	for i in d.doors.size():
		entry.leaves.append(detail.panels["Leaf"+str(i)])
		entry.swing.append(0.)
	for end in 2:
		var well=Node3D.new()
		body.add_child(well)
		entry.bays.append(well)
		well.hide()
		if service!=end or d.doors.is_empty():continue
		for i in d.bays.size():
			var key=["motor_block","motor_rad","battery","plugs","reservoir"][i]
			var block=m.garage.Art.piece(g.zone,key)
			block.set_meta("part_index",i)
			block.position=d.bays[i][0]
			block.scale=Vector3.ONE*d.bays[i][1]
			well.add_child(block)
	for side in ([1.] if d.lights.x==0. else [-1.,1.]):
		var lamp=SpotLight3D.new()
		lamp.position=d.lights*Vector3(side,1.,1.)
		lamp.rotation.x=-.088
		lamp.light_color=Color("ffeac3")
		lamp.light_energy=5.45
		lamp.spot_range=42.
		lamp.spot_angle=31.
		lamp.spot_angle_attenuation=1.37
		lamp.visible=row.lights
		body.add_child(lamp)
		lights.append(lamp)
	detail.display(0.,0.,row.lights)
	if row.water.wreck:charred()

func charred():
	black=true
	detail.scorch()
