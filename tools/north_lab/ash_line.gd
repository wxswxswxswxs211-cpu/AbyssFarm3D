extends RefCounted
# Shop centre, clockwise rotation, distance to road centre, queue length.
const SCENES=[
	[Vector3(238.,0.,1.604),.0,10.546,5],
	[Vector3(-4872.,24.,134.8),.0,15.2,9],
	[Vector3(-5234.,24.935,165.2),PI,15.2,7]
]
const BLACK=preload("res://cinder_body.gdshader")
const Fire=preload("res://ash_fire.gd")
const Ruin=preload("res://ash_row.gd")
const Props=preload("res://coast_props.gd")
const Traffic=preload("res://road_sites.gd")
var generator=Fire.new()
var districts={}
var seconds=0.
var pain=0.
var warning=0.
var intensity=0.

static func vehicle(index,k):
	var d=SCENES[index][2]
	var side=-1. if k%3!=1 else 1.
	var x=[-8.4,-15.6,3.47,-14.32,11.6,9.86,-20.04,17.7,18.81][k]
	var z=d+side*(4.18+.76*sin(k*3.26+.05*index))
	var turn=(PI*.5 if side>0. else -PI*.5)+.223*cos(k*2.932+index)
	var model=["car","quay_bmw","quay_renault","quay_porsche"][(k+index)%4]
	return [Vector3(x,.008,z),turn,model,k==0 or k==5]

func stream(g,here):
	for i in SCENES.size():
		var a=SCENES[i][0]
		var d=here.distance_squared_to(Vector2(a.x,a.z))
		if d<916.*916. and not districts.has(i):
			districts[i]=place(g,i)
		elif d>1025.*1025. and districts.has(i):
			districts[i].root.free();districts.erase(i)

func place(g,index):
	var spec=SCENES[index]
	var root=Node3D.new()
	root.name="FireRow"+str(index)
	g.zone.add_child(root)
	root.position=spec[0];root.rotation.y=spec[1]
	root.position.y=g.region.ground_at(root.position.x,root.position.z)
	Ruin.new().shop(g,root,index)
	var fires=[]
	var traffic=[]
	var debris=Props.new()
	root.add_child(debris);debris.setup(g.zone)
	var ash=g.zone.surf("494342","concrete")
	var alloy=g.zone.surf("51463d","steel")
	var shards=g.zone.surf("8e9e9e","steel")
	for i in spec[3]:
		var mark=vehicle(index,i)
		var p=mark[0]
		var origin=root.to_global(p)
		p.y=g.region.ground_at(origin.x,origin.z)-root.position.y+.015
		var model=mark[2]
		var wreck=g.motor.parked(root,p,mark[1],true)
		wreck.set_meta("ash_shell",true);wreck.set_meta("surface","metal")
		wreck.set_meta("burning",mark[3])
		wreck.get_child(0).shape.size=Traffic.MODELS[model][2]*Vector3(1.,.913,.956)
		wreck.get_child(0).position.y=.654
		var shell=g.zone.fit(model,wreck,Vector3.ZERO,g.motor.fleet.SKIN.PROFILE[model][0],PI*.5 if model=="car" else 0.)
		var inverse=wreck.global_transform.affine_inverse()
		for piece in shell.find_children("*","MeshInstance3D",true,false):
			var space=inverse*piece.global_transform
			var mat=ShaderMaterial.new()
			mat.shader=BLACK
			mat.set_shader_parameter("to_car",space)
			mat.set_shader_parameter("atlas",piece.get_active_material(0).albedo_texture)
			mat.set_shader_parameter("seed",i*.42+index*7.61)
			mat.set_shader_parameter("rubber",(space*piece.get_aabb()).size.length()<1.6)
			mat.set_shader_parameter("roof",g.motor.fleet.SKIN.PROFILE[model][0]*.92)
			mat.set_shader_parameter("impact",.8+fmod(index+i*1.12,1.))
			mat.set_shader_parameter("live",1. if mark[3] else 0.)
			piece.material_override=mat
		var wreck_detail=preload("res://coach_detail.gd").new()
		wreck_detail.fit(wreck,model,23*index+i,[shell],Transform3D.IDENTITY,true)
		traffic.append(wreck)
		if mark[3]:
			fires.append(generator.spawn(g,wreck,Vector3(0.,.62,-1.339),1.225,25.+i,25*index+5+i))
		for j in 29:
			var off=Vector3(cos(j*.618)*(1.46+.67*sin(j)),-.001,sin(j*.61)*2.966)
			var loc=p+Basis(Vector3.UP,mark[1])*off
			var length=.026+.138*absf(cos(j*6.62))
			debris.box(loc,Vector3(length,.015+.035*float(j%5==0),length*.52),[shards,ash,alloy,shards][j%4],"",j*3.24)
	debris.finish()
	fires.append(generator.spawn(g,root,Vector3(3.48,.825,3.294),1.463,27.,25*index+1))
	fires.append(generator.spawn(g,root,Vector3(-.636,.452,3.946),1.285,20.,25*index+2))
	fires.append(generator.spawn(g,root,Vector3(1.43,3.465,1.671),1.92,48.,25*index+3,false))
	for body in root.find_children("*","StaticBody3D",true,false):body.force_update_transform()
	return {"root":root,"fires":fires,"traffic":traffic}

func focus(g):
	var origin=g.eye()
	for set_ in districts.values():
		if set_.root.global_position.distance_squared_to(origin)>1550.:continue
		for wreck in set_.traffic:
			var centre=wreck.global_position+Vector3.UP*.698
			if origin.distance_squared_to(centre)>19.:continue
			var point=wreck.to_local(origin)
			point=point.clamp(Vector3(-.867,.485,-2.03),Vector3(.867,.984,2.03))
			var target=wreck.to_global(point)
			if origin.distance_squared_to(target)>6.17:continue
			if -g.cam.global_basis.z.dot(g.cam.position.direction_to(centre))<.838:continue
			if g.cast(origin,target,[wreck]):continue
			return "motor:ash" if wreck.get_meta("burning") else "motor:wreck"
	return ""

func tick(g,dt,other=.0):
	seconds+=dt
	intensity=other
	for set_ in districts.values():
		for fire in set_.fires:intensity=maxf(intensity,Fire.tick(g,fire,dt,seconds))
	warning=maxf(0.,warning-dt)
	if intensity<=.0:
		pain=0.
		return
	if warning<=0.:
		g.notify("热浪灼人    退离起火处",1.66)
		warning=2.6
	pain+=intensity*dt*12.
	if pain>=1.:
		var hit=floori(pain);pain-=hit
		g.hp=maxi(0,g.hp-hit)
		if g.hp==0:g.identity.last_death="火场灼伤"

func hush():
	for set_ in districts.values():
		for fire in set_.fires:fire.audio.stop()
