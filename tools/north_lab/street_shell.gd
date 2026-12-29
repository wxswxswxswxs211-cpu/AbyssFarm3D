extends RefCounted
# One cabin, painted shell and suspension in driver and chase views.
const Sites=preload("res://road_sites.gd")
var detail
var body:StaticBody3D
var entry:Dictionary
var hubs=[]
var lights=[]
var cabin:Node3D
var size:Vector3
var black=false

func build(g,m,row):
	var slot=int(row.n)
	var data=Sites.START[slot]
	var model=data[0]
	body=m.parked(g.zone,Sites.origin(row),row.yaw,false)
	body.name="RoadCar_%02d"%slot
	body.transform=Sites.at(row)
	body.set_meta("street_car",slot)
	body.set_meta("surface","metal")
	var node=g.zone.fit(model,body,Vector3.ZERO,data[1],PI*.5 if model=="car" else 0.)
	entry=m.fleet.make_entry(g.zone,node,model,data[1],body,slot)
	var coat=entry.source.get_active_material(0).duplicate()
	coat.albedo_color=data[4]
	entry.source.material_override=coat
	size=Sites.MODELS[model][2]*entry.frame.basis.get_scale().x
	var collider=body.get_child(0)
	collider.shape.size=size
	collider.position.y=data[1]-size.y*.5
	detail=entry.detail
	detail.display(0.,0.,row.lights)
	for mesh in entry.far.find_children("*","MeshInstance3D",true,false):
		var parent=body.global_transform.affine_inverse()*mesh.get_parent().global_transform
		var rest=parent*mesh.transform
		var box=rest*mesh.get_aabb()
		var centre=box.get_center()
		if centre.y>.56 or absf(centre.x)<.43 or box.size.length()>1.6:continue
		var index=(2 if centre.z>.0 else 0)+(1 if centre.x>0. else 0)
		hubs.append([mesh,centre,parent.affine_inverse(),rest.translated(-centre),index])
	entry.loose_wheels=hubs
	for x in [-1.,1.]:
		var lamp=SpotLight3D.new()
		lamp.position=Vector3(x*size.x*.345,data[1]*.478,-size.z*.5-.082)
		lamp.rotation.x=-.094
		lamp.light_color=Color("ffeac3")
		lamp.light_energy=5.4;lamp.spot_range=39.;lamp.spot_angle=32.
		lamp.spot_angle_attenuation=1.34
		lamp.visible=row.lights
		body.add_child(lamp);lights.append(lamp)
	if row.water.wreck:charred()

func interior(_zone):
	if detail.loaded:cabin=detail.panels.Saloon

func inside(_first):
	detail.focus()

func pose(_angles,_parts,roll,steer):
	detail.turn(steer)
	spin(roll,steer)

func spin(roll,steer,counter=Transform3D.IDENTITY,supports=[0.,0.,0.,0.],axles=null):
	detail.spin(roll,steer,counter,supports,axles)
	for hub in hubs:
		var index=hub[4]
		var angle=axles.steering[index] if axles and index<2 else steer
		var bearing=Basis(Vector3.UP,-angle if index<2 else 0.)*Basis(Vector3.RIGHT,axles.rolls[index] if axles else roll)
		hub[0].transform=hub[2]*counter*Transform3D(bearing,hub[1]+Vector3.UP*supports[index])*hub[3]

func charred():
	if black:return
	black=true
	detail.scorch()
	for mesh in entry.far.find_children("*","MeshInstance3D",true,false):
		var mat=mesh.get_active_material(0)
		if mat is BaseMaterial3D:
			mat=mat.duplicate()
			mat.albedo_color=Color("272624");mat.roughness=1.
			mesh.material_override=mat
