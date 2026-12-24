extends RefCounted
# Survey origin is the junction at the grocer's. One Godot unit = one metre.
const GRID=preload("res://housing_chart.gd")
const SOUTH=preload("res://south_line.gd")
const WORKS=preload("res://north_works.gd")
const FLAT=preload("res://housing_block.gd")
const SKY=preload("res://skyline.gd")
const TURN=GRID.BEND.y
const AXIS=GRID.START.x
const HALF=3.59
var line
var z
var rng
var trees={}

static func perimeter(zone):
	# Join the three rectangles only at their outer edges. The old north
	# boundary used to cut across the footpath just past the shop fence.
	var a=preload("res://south_chart.gd").BOUNDS
	var b=GRID.NORTH
	var c=GRID.WEST
	var ring=[a.position,Vector2(b.position.x,a.position.y),
		Vector2(b.position.x,c.end.y),Vector2(c.position.x,c.end.y),
		c.position,Vector2(b.end.x,b.position.y),Vector2(b.end.x,a.position.y),
		Vector2(a.end.x,a.position.y),a.end,Vector2(a.position.x,a.end.y),a.position]
	for i in range(1,ring.size()):
		var middle=(ring[i-1]+ring[i])*.5
		var span=(ring[i-1]-ring[i]).abs()
		var body=zone.collide(zone,Vector3(middle.x,2,middle.y),Vector3(span.x+1.,6,span.y+1.))
		body.set_meta("surface","boundary")

static func build(zone):
	var road=new()
	road.line=SOUTH.tools(zone,148013)
	road.z=zone
	road.rng=road.line.rng
	road.asphalt()
	road.roadside()
	road.pylons()
	road.directions()
	road.line.finish()
	WORKS.build(road.line)
	road.line.finish()
	zone.beacons.build(road.line)
	road.estate()
	road.line.finish()
	road.thicket()
	FLAT.build(road.line)
	preload("res://road_hut.gd").build(road.line)

# Reuse the actual weathered road mesh. North and west runs meet flush.
func pave(a:Vector3,b:Vector3,width):
	var n=ceili(a.distance_to(b)/4.94)
	var segment=z.make_asset("road")
	z.add_child(segment)
	var yaw=PI*.5 if a.x!=b.x else 0.
	var scale=Vector3(width/4.707889,.47,a.distance_to(b)/n/3.958677)
	var pose=Basis(Vector3.UP,yaw)*Basis.from_scale(scale)
	for mesh in segment.find_children("*","MeshInstance3D",true,false):
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh.mesh
		batch.instance_count=n
		for i in n:
			batch.set_instance_transform(i,Transform3D(pose,a.lerp(b,(i+.5)/n))*mesh.global_transform)
		var holder=MultiMeshInstance3D.new()
		holder.multimesh=batch
		holder.material_override=mesh.material_override
		z.add_child(holder)
	segment.free()

func asphalt():
	# A narrow, walkable strip beside the pump leads into the gap between
	# the houses. Do not pave over the tree, bins or pump foundation.
	pave(Vector3(AXIS,.001,8.53),Vector3(AXIS,.001,3.57),1.37)
	pave(Vector3(AXIS,.002,3.57),Vector3(AXIS,.002,-14.),3.5)
	pave(Vector3(AXIS,.002,-14.),Vector3(AXIS,.002,TURN+HALF),2.*HALF)
	pave(Vector3(AXIS+HALF,.002,TURN),Vector3(GRID.END.x,.002,TURN),2.*HALF)
	var gravel=z.surf("89857a","concrete")
	var stripe=z.surf("cabb94","concrete")
	for axis in [0.,PI*.5]:
		var west=axis!=0
		var base=Vector3(AXIS,0.,TURN) if west else Vector3(AXIS,0.,-14.)
		var dir=Vector3.FORWARD.rotated(Vector3.UP,axis)
		var right=Vector3.RIGHT.rotated(Vector3.UP,axis)
		var length=188 if west else 202
		for i in length:
			var p=base+dir*(i+.5)
			if i%5==0 and i>4 and i<length-2:
				line.piece(p+Vector3.UP*.053,Vector3(.087,.012,1.67),stripe,axis)
			for side in [-1.,1.]:
				var margin=rng.randf_range(.52,1.28)
				line.piece(p+right*side*(HALF+.5*margin-.05)-Vector3.UP*.013,Vector3(margin,.063,1.035),gravel,axis)
				if i%13==5 and i<length-6 and (side<0. or (i<120 if west else absf(p.z+68.)>6.)):
					var at=p+side*right*4.51
					if west and side<0. and i==96:at.x+=2.8 # Leave the switch approach open.
					if side<0.:z.beacons.add_marker(line,at,axis)
					line.piece(at+Vector3.UP*.49,Vector3(.112,.977,.12),z.surf("d0cab4","concrete"))
					line.piece(at+Vector3.UP*.773,Vector3(.123,.21,.13),line.dark)
					line.piece(at+Vector3.UP*.777,Vector3(.091,.087,.15),z.surf("bb4d22","steel"),axis)
	# Pedestrian crossing at the residential turnaround, not at the factory gate.
	for i in 10:
		line.piece(Vector3(-175.,.053,TURN-3.05+i*.673),Vector3(2.93,.012,.3),stripe)
	# Snow-scuffed paving extends from the crossing to the front step.
	for i in 38:
		line.piece(Vector3(-196.+i*.94,.006,-224.62),Vector3(.93,.052,2.32),gravel)
		if absf(-196.+i*.94-GRID.END.x)>1.45 and i not in [21,22,23,24]:
			line.piece(Vector3(-196.+i*.94,.078,-223.46),Vector3(.928,.171,.148),z.surf("756f64","concrete"))

func roadside():
	# Overhead local feeder, with isolated pools of warm light.
	for west in [false,true]:
		var previous
		var count=10 if west else 11
		var side=Vector3.BACK if west else Vector3.RIGHT
		for i in count:
			var p=Vector3(AXIS-i*20.,0.,TURN+5.1) if west else Vector3(11.64,0.,-14.75-19.*i)
			if west and i==0:p.x+=5.14
			if west and i==9:p.x+=7.2
			if west and i==5:p.x-=5.5
			if not west and i==3:p.z-=3.
			line.piece(p+Vector3.UP*3.38,Vector3(.206,6.77,.213),z.surf("665445","wood"))
			line.piece(p+Vector3.UP*.79,Vector3(.25,1.58,.253),z.surf("ada592","concrete"))
			z.collide(z,p+Vector3.UP*3.4,Vector3(.219,6.8,.219)).set_meta("surface","wood")
			var crossbar=p+Vector3.UP*6.51
			line.rod(crossbar-.87*side,crossbar+.87*side,.136,line.iron)
			for u in [-.68,.68]:
				var contact=crossbar+u*side+Vector3.UP*.214
				line.piece(contact-Vector3.UP*.07,Vector3(.13,.28,.13),line.dark)
				if i==0:continue
				var prev=previous+u*side+Vector3.UP*6.724
				var last=prev
				for j in range(1,11):
					var f=j/10.
					var tip=prev.lerp(contact,f)-Vector3.UP*3.87*f*(1.-f)
					line.rod(last,tip,.046,line.dark)
					last=tip
			previous=p
			if i in [2,4,7]:continue
			var lamp=p+Vector3.UP*5.78-side*2.14
			line.rod(p+Vector3.UP*4.98,lamp,.087,line.iron)
			line.piece(lamp,Vector3(.96,.142,.36),line.dark,PI*.5 if west else 0.)
			line.piece(lamp-Vector3.UP*.084,Vector3(.84,.046,.283),z.glass,PI*.5 if west else 0.)
			var glow=z.light(lamp-Vector3.UP*.325,0.,10.4,"ffb374")
			glow.distance_fade_enabled=true
			glow.distance_fade_begin=62.
			glow.distance_fade_length=14.
			z.streetlights.append(glow)
	for v in [[-1.,-53.,1.19],[12.9,-106.7,1.42],[-53.,-226.3,.19],[-138.,-213.5,-.08],[-164.,-226.4,-.31],[-188.,-220.89,.24]]:
		z.put("car",v[0],v[1],1.405,.025,v[2],true)
	z.put("Bags_1",-187.,-223.84,.63,.035,.17)
	z.put("TrashCan",-187.6,-224.34,1.051,.027,1.17,true)
	z.put("metaltrashcan_beaten_filled",-165.4,-224.58,.913,.035,.34,true)
	for i in 5:
		z.put("barrier",.55+i*2.67,TURN-5.5,.95,.02,.052*i,true)
	for i in 4:
		z.put("barrier",-192.3,TURN-3.43+i*2.48,.92,.02,PI*.5+.041*i,true)

func pylons():
	var posts=[]
	var wires=[]
	for i in range(-1,3):
		var foot=Vector3(-7.+i*39.,0.,-147.85)
		var start=posts.size()
		SKY.tower(posts,Vector3.ZERO)
		for j in range(start,posts.size()):
			posts[j]=Transform3D(Basis(Vector3.UP,PI*.5),foot)*posts[j]
		if i in [0,1]:
			for x in [-2.2,2.2]:
				for depth in [-2.2,2.2]:
					var p=foot+Vector3(x,.38,depth)
					z.box(p,Vector3(.94,.76,.94),"ada697","concrete",true)
					line.piece(p+Vector3.UP*.394,Vector3(.933,.038,.933),line.frost)
					z.collide(z,foot+Vector3(x*.88,2.,depth*.88),Vector3(.31,3.95,.31)).set_meta("surface","metal")
		if i==2:break
		for span in [-5.1,-4.1,4.1,5.1]:
			var pin=foot+Vector3(0,11.38 if absf(span)>5. else 15.38,span)
			var prev=pin
			for j in range(1,15):
				var u=j/14.
				var end=pin+Vector3(u*39.,-9.*u*(1.-u),0)
				SKY.bar(wires,prev,end,.056)
				prev=end
	SKY.batch(z,posts,line.metal)
	SKY.batch(z,wires,line.dark)

# Physical arrows still work without the paper item. Rotation faces the viewer.
func waymark(at,angle,caption,metres,turn=0):
	var across=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var front=Vector3.BACK.rotated(Vector3.UP,angle)
	var p=at+Vector3.UP*2.27
	line.piece(at+Vector3.UP*1.36,Vector3(.106,2.72,.103),line.iron)
	z.collide(z,at+Vector3.UP*1.33,Vector3(.108,2.66,.11)).set_meta("surface","metal")
	line.piece(p,Vector3(3.32,1.013,.12),z.surf("e1d7b9","steel"),angle)
	line.piece(p,Vector3(3.226,.927,.133),z.surf("294659","steel"),angle)
	line.piece(p+Vector3.UP*.526,Vector3(3.36,.063,.169),line.frost,angle)
	var field=p+front*.075+across*.342
	line.lettering(caption,field+Vector3.UP*.143,.323,"fff1d6",angle)
	line.lettering(str(metres)+" м",field-Vector3.UP*.195,.224,"ffcd8b",angle)
	var dir=across*turn if turn else Vector3.UP
	var normal=Vector3.UP if turn else across
	var arrow=p-across*1.104+front*.093
	var white=z.surf("f1dfb5","steel")
	line.rod(arrow-.286*dir,arrow+.266*dir,.074,white)
	for s in [-1,1]:
		line.rod(arrow+.283*dir,arrow+.063*dir+normal*.201*s,.081,white)

func directions():
	# High blade over the gap is readable from the original spawn point.
	for x in [4.46,8.54]:
		line.piece(Vector3(x,1.785,-6.86),Vector3(.111,3.57,.118),line.iron)
		z.collide(z,Vector3(x,1.785,-6.86),Vector3(.111,3.57,.118)).set_meta("surface","metal")
	line.piece(Vector3(6.5,3.36,-6.86),Vector3(4.23,.531,.13),z.surf("244357","steel"))
	line.piece(Vector3(6.5,3.65,-6.86),Vector3(4.29,.067,.166),line.frost)
	line.lettering("ДОМ 14   •   400 м",Vector3(6.5,3.36,-6.785),.356,"f4e7c2",0.)
	line.lettering("МАГАЗИН   •   20 м",Vector3(6.5,3.36,-6.936),.356,"f4e7c2",PI)
	waymark(Vector3(11.9,0,-91.),0.,"ДОМ 14",317)
	waymark(Vector3(12.3,0,-164.),-.32,"ОБОГРЕВ",11,1)
	waymark(Vector3(1.14,0,-173.),PI,"МАГАЗИН",185)
	waymark(Vector3(6.5,0,TURN-4.79),0.,"ДОМ 14",188,-1)
	waymark(Vector3(11.6,0,TURN),-PI*.5,"МАГАЗИН",232,1)
	waymark(Vector3(-52.,0.,TURN-5.31),PI*.5,"ДОМ 14",130)
	waymark(Vector3(-157.,0.,TURN+5.91),-PI*.5,"МАГАЗИН",396)
	waymark(Vector3(-186.2,0.,TURN+5.09),PI,"МАГАЗИН",425,-1)
	waymark(Vector3(1.19,0,-28.),PI,"МАГАЗИН",40)

func estate():
	# A lamp and enamel water sign make the hand pump legible in snow.
	var pump=Vector3(GRID.WELL.x,0.,GRID.WELL.y)
	var post=pump+Vector3(-1.16,0.,-.15)
	line.piece(post+Vector3.UP*1.36,Vector3(.102,2.72,.102),line.iron)
	z.collide(z,post+Vector3.UP*1.36,Vector3(.108,2.72,.108)).set_meta("surface","metal")
	line.piece(post+Vector3.UP*1.89,Vector3(.95,.407,.051),z.surf("325671","steel"))
	line.lettering("ВОДА",post+Vector3(0,1.89,-.03),.252,"faedd0")
	line.piece(post+Vector3.UP*2.1,Vector3(1.,.051,.09),line.frost)
	line.piece(post+Vector3(.631,2.72,0.),Vector3(1.45,.081,.096),line.iron)
	line.piece(post+Vector3(1.17,2.623,0.),Vector3(.41,.141,.31),line.dark)
	line.piece(post+Vector3(1.17,2.542,0.),Vector3(.29,.069,.241),z.glass)
	z.streetlights.append(z.light(pump+Vector3.UP*2.269,0.,5.6,"ffbf79"))
	# Soviet courtyard, with hand-welded play equipment and snow-capped benches.
	var red=z.surf("923c2e","steel")
	var green=z.surf("406461","steel")
	var yellow=z.surf("c49046","wood")
	var p=Vector3(-178.,0.,-208.)
	for s in [-1.,1.]:
		var end=p+Vector3.RIGHT*s*2.21
		for side in [-1.,1.]:
			line.rod(end+Vector3.BACK*side*.972,end+Vector3.UP*2.62,.108,green)
		line.piece(end+Vector3.UP*.85,Vector3(.079,.077,1.26),red)
		z.collide(z,end+Vector3.UP*1.2,Vector3(.14,2.4,1.381)).set_meta("surface","metal")
	line.rod(p+Vector3(-2.36,2.62,0.),p+Vector3(2.36,2.62,0.),.134,red)
	for seat in [-1.,1.]:
		var at=p+Vector3.RIGHT*seat
		for s in [-1.,1.]:
			var link=at+Vector3.RIGHT*s*.329
			if seat<0. or s<0.:line.rod(link+Vector3.UP*2.62,link+Vector3.UP*.49,.028,line.iron)
		if seat<0.:
			line.piece(at+Vector3.UP*.437,Vector3(.765,.084,.394),yellow)
			line.piece(at+Vector3.UP*.516,Vector3(.745,.077,.389),line.frost)
			z.collide(z,at+Vector3.UP*.47,Vector3(.74,.13,.359)).set_meta("surface","wood")
		else:line.rod(at+Vector3(-.329,.49,0.),at+Vector3(.224,.05,.124),.109,yellow)
	# Faded blue and rust-red climbing bars.
	for i in 9:
		var base=Vector3(-172.+i*.392,0.,-207.)
		var colour=green if i%2==0 else red
		for j in range(1,9):
			var from=Vector3(0,sin((j-1)*PI/8.),cos((j-1)*PI/8.))*1.036
			var to=Vector3(0,sin(j*PI/8.),cos(j*PI/8.))*1.036
			line.rod(base+from,base+to,.082,colour)
			if i<8 and j%2==0:line.rod(base+to,base+to+Vector3.RIGHT*.392,.054,line.iron)
	z.collide(z,Vector3(-170.43,.48,-207.),Vector3(3.18,.96,1.87)).set_meta("surface","metal")
	for x in [-186.,-169.6]:
		z.put("busstop_bench",x,-212.94,.883,.01,PI,true)
	for i in 6:
		var x=-185.71+i*4.06
		z.box(Vector3(x,1.46,-197.05),Vector3(4.,2.92,5.28),"695e51","brick",true)
		line.piece(Vector3(x,3.02,-197.05),Vector3(4.05,.211,5.53),line.frost)
		for s in [-1.,1.]:
			var p1=Vector3(x+.826*s,1.219,-199.76)
			line.piece(p1,Vector3(1.632,2.44,.151),green if i%3 else red)
			line.piece(p1-Vector3(s*.681,0,.121),Vector3(.144,.064,.081),line.dark)
		line.lettering(str(i+31),Vector3(x,2.674,-199.706),.253,"e0d4b9")
	# Distant blocks are scenery beyond the perimeter, with no map icons.
	for id in ["Building_1","Building_5","Building_11"]:
		var poses=[]
		var k=int(id.trim_prefix("Building_"))
		for i in 3:
			var x=-61.-(i*3+k%3)*17.9
			var h=rng.randf_range(12.4,17.9)
			poses.append(Transform3D(Basis(Vector3.UP,0. if k==1 else PI*.5).scaled(Vector3.ONE*h),Vector3(x,-.083,-265.-4.*(i%2))))
		line.scatter(id,poses,1.)

func plant(id,x,depth,h,trunk):
	# Preserve the seeded stands outside the clearing, including collision.
	var azimuth=rng.randf_range(0.,TAU)
	if x>10. and x<25.5 and depth> -182.5 and depth< -169. or absf(x-12.3)<2. and absf(depth+164.)<2.:return
	if not trees.has(id):trees[id]=[]
	trees[id].append(Transform3D(Basis(Vector3.UP,azimuth).scaled(Vector3.ONE*h),Vector3(x,-.055,depth)))
	if trunk:
		z.collide(z,Vector3(x,1.91,depth),Vector3(.312,3.82,.312)).set_meta("surface","wood")

func thicket():
	# Subdivide this long bent route into cullable stands, rather than drawing
	# the whole forest whenever either end is visible. Keep doorways and key
	# sight lines clear in the last approach to the block.
	for west in [false,true]:
		for band in 4:
			for i in 315:
				var along=(i/315.+band)*48.+(6. if west else 16.)
				var side=1. if i%2==0 else -1.
				var tall=i%3==0
				var lateral=rng.randf_range(10.1,43.4) if tall else rng.randf_range(5.2,26.)
				var x=AXIS-along if west else AXIS+lateral*side
				var depth=TURN+lateral*side if west else -along
				if not west and depth<TURN+24. and x<12.:continue
				if absf(x-13.)<5.5 and absf(depth+68.)<8.:continue
				if absf(x+7.)<7.1 and absf(depth+147.85)<6.:continue
				if absf(x-18.)<6. and absf(depth+28.)<9.:continue
				if west and (x<-158. and depth>-242. or absf(x+96.)<18. and depth>-233.):continue
				if tall:
					var near=lateral<24.
					var id="pine_tree_snow" if rng.randf()>.48 else "tree04_winter" if i%4 else "tree12"
					plant(id,x,depth,rng.randf_range(5.9,13.3),near)
				else:
					plant(["bush03_winter","tree7","rock","bush01_winter"][i%4],x,depth,rng.randf_range(.16,.946 if i%2==0 or i%4==3 else .52),false)
			for id in trees:line.scatter(id,trees[id],1.)
			trees.clear()
	for i in 31:
		plant("pine_tree_snow" if i%4 else "tree12",16.+i%4*4.46,TURN+rng.randf_range(-32.,24.),rng.randf_range(6.,14.),true)
	for i in 44:
		plant("tree04_winter" if i%2==0 else "pine_tree_snow",-199.-rng.randf_range(0.,17.),-250.+i*1.41,rng.randf_range(6.,13.),true)
	for point in [Vector2(-166.,-225.),Vector2(-191.,-213.),Vector2(-163.,-204.),Vector2(-184.,-204.),Vector2(-162.,-235.)]:
		plant("tree12",point.x,point.y,rng.randf_range(8.5,12.4),true)
	for id in trees:line.scatter(id,trees[id],1.)
