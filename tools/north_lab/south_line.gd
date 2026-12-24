extends RefCounted

# Distance on the survey sheet runs along the street centreline. East is +X.
const START=Vector3(6.5,0,12.15)
const END=Vector3(6.5,0,168.15)
const HALL=preload("res://freight_hall.gd")
const RAIL=preload("res://freight_rail.gd")
const SKY=preload("res://skyline.gd")
const LOOT={
	"gauze_post":["gauze_house1", Vector3(-8.17,.827,51.4)],
	"can_depot":["can_b",Vector3(-6.08,.632,116.7)],
	"meds_ticket":["pills",HALL.LOOT_A],
	"can_train":["can_a",HALL.LOOT_B]
}
var z
var parts={}
var rng=RandomNumberGenerator.new()
var metal:StandardMaterial3D
var frost:StandardMaterial3D
var dark:StandardMaterial3D
var iron:StandardMaterial3D

static func build(zone):
	var line=new()
	line.z=zone
	line.rng.seed=37517
	line.metal=zone.surf("70564a","steel")
	line.frost=zone.surf("c9d1cf","snow")
	line.dark=zone.surf("302e2b","steel")
	line.iron=zone.surf("655951","steel")
	line.road()
	line.tower()
	line.checkpoint()
	line.depot()
	line.woods()
	line.finish()
	HALL.build(zone)
	RAIL.build(zone)

static func interior(p:Vector3):
	return (p.y<3.6 and absf(p.x-18.)<6.94 and absf(p.z-159.)<4.93) or (p.y<2.86 and absf(p.x+7.)<2.94 and absf(p.z-52.)<2.94)

static func stock(g):
	for id in LOOT:
		var source=g.WORLD[LOOT[id][0]]
		g.kit.add(id,source[0],source[1],source[3],"world",LOOT[id][1])
		if id.begins_with("can"):g.opened[id]=false

static func adapt(d):
	var state=d.get("street",{})
	if state.has("hall"):
		var a=state.hall
		if not a is Array or a.size()!=2 or not a[0] is bool:return false
		if typeof(a[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a[1]) or a[1]<-.001 or a[1]>1.541:return false
		return true
	# Older games have no railway items. Restore them at their own shelf,
	# even after the player dropped them somewhere else in the previous game.
	for id in LOOT:
		if d.items.has(id):continue
		d.items[id]="world"
		if id.begins_with("can"):d.opened[id]=false
		if d.get("scene") is Dictionary and d.scene.get("drops") is Dictionary:
			var v=LOOT[id][1]
			d.scene.drops[id]=[v.x,v.y,v.z]
	return true

# Instance all strip details by material. In particular wires, sleepers
# and guardrails don't need hundreds of separate physics bodies.
func parts_for(mat):
	if not parts.has(mat):parts[mat]=[]
	return parts[mat]

func piece(p,size,mat,rot=0.):
	parts_for(mat).append(Transform3D(Basis(Vector3.UP,rot)*Basis.from_scale(size),p))

func rod(a,b,width,mat):
	SKY.bar(parts_for(mat),a,b,width)

func finish():
	for mat in parts:
		SKY.batch(z,parts[mat],mat)
	parts.clear()

func drum(at,top,bottom,height,mat,collide=false):
	var cyl=CylinderMesh.new()
	cyl.top_radius=top;cyl.bottom_radius=bottom;cyl.height=height
	cyl.radial_segments=14;cyl.rings=1
	var m=MeshInstance3D.new()
	m.mesh=cyl;m.material_override=mat;m.position=at
	z.add_child(m)
	if collide:
		var body=StaticBody3D.new()
		body.set_meta("surface","metal")
		var shape=CollisionShape3D.new()
		shape.shape=CylinderShape3D.new()
		shape.shape.height=height;shape.shape.radius=maxf(top,bottom)
		body.add_child(shape);body.position=at;z.add_child(body)

func lettering(s,p,size,color,rot=PI):
	z.plaque(s,p,size,color)
	var lab=z.get_child(-1)
	lab.rotation.y=rot
	lab.visibility_range_end=57.

func marker(at,caption,meters,returning=false):
	var rot=0. if returning else PI
	var side=1. if returning else -1.
	var post=at+Vector3.UP*1.3
	piece(post,Vector3(.088,2.65,.088),iron)
	z.collide(z,post,Vector3(.09,2.65,.09)).set_meta("surface","metal")
	var sign=at+Vector3.UP*2.27
	piece(sign,Vector3(2.45,.87,.084),z.surf("cdc6ab","steel"))
	piece(sign,Vector3(2.362,.79,.096),z.surf("324e5c","steel"))
	piece(sign+Vector3.UP*.465,Vector3(2.48,.071,.135),frost)
	lettering(caption,sign+Vector3(0,.128,side*.052),.244,"fff3dc",rot)
	lettering(meters,sign+Vector3(0,-.18,side*.052),.194,"f5e8b4",rot)
	var back="СТАНЦИЯ" if returning else "МАГАЗИН"
	var distance=roundi(absf(at.z-(END.z if returning else START.z)))
	lettering(back,sign+Vector3(0,.128,-side*.052),.244,"fff3dc",rot+PI)
	lettering(str(distance)+" м",sign+Vector3(0,-.18,-side*.052),.194,"f5e8b4",rot+PI)

func road():
	# Narrow lane between the two existing cabins. Widen outside the village.
	for section in [[15.77,31.8,3.98,4],[31.8,144.77,7.18,25]]:
		var depth=(section[1]-section[0])/section[3]
		for i in section[3]:
			var segment=z.make_asset("road")
			z.add_child(segment)
			segment.scale=Vector3(section[2]/4.707889,.47,depth/3.958677)
			segment.position=Vector3(6.5,.002,section[0]+depth*(i+.5))
	# Porous, worn shoulders. Keep the first curb clear for the fruit tree.
	var gravel=z.surf("8c8980","concrete")
	for side in [-1,1]:
		for i in 67:
			var width=rng.randf_range(.6,1.3)
			piece(Vector3(6.5+side*(3.515+width*.5),-.018,32.9+2.*i),Vector3(width,.054,2.15),gravel,rng.randf_range(-.043,.043))
		for i in 14:
			if i in [2,3,8,9,12]:continue
			var p=Vector3(6.5+side*4.8,0,35.+i*9.8)
			piece(p+Vector3.UP*.55,Vector3(.145,1.1,.15),z.surf("d7d2ba","concrete"))
			piece(p+Vector3.UP*.94,Vector3(.157,.2,.162),dark)
			piece(p+Vector3.UP*.95,Vector3(.098,.069,.17),z.surf("ae4625","steel"))
	# Worn paint follows the asphalt. End the overhead line before the station roof.
	var chalk=z.surf("afa685","concrete")
	for i in 23:
		var depth=33.2+i*4.89
		piece(Vector3(6.5,.055,depth),Vector3(.092,.009,1.41),chalk)
	for i in 8:
		var p=Vector3(11.96,0.,33.6+16.*i)
		drum(p+Vector3.UP*3.67,.089,.138,7.4,z.surf("624e3d","wood"))
		drum(p+Vector3.UP*.73,.155,.17,1.50,z.surf("9c9786","concrete"))
		for h in [1.27,1.55,6.92]:
			drum(p+Vector3.UP*h,.161,.167,.12,dark)
		z.collide(z,p+Vector3.UP*3,Vector3(.245,6,.245)).set_meta("surface","wood")
		piece(p+Vector3.UP*7.21,Vector3(2.43,.135,.154),iron)
		for s in [-1,1]:rod(p+Vector3.UP*6.56,p+Vector3(.92*s,7.18,0),.065,iron)
		for k in [-1.,0.,1.]:
			var tip=p+Vector3(k,7.45,0.)
			piece(tip-Vector3.UP*.1,Vector3(.124,.33,.124),dark)
			if i==7:continue
			for n in 9:
				var t=n/9.
				var u=(n+1.)/9.
				rod(tip+Vector3(0,-3.88*t*(1.-t),16.*t),tip+Vector3(0,-3.88*u*(1.-u),16.*u),.035,dark)
		if i in [0,1,3,5,7]:
			rod(p+Vector3.UP*5.47,p+Vector3(-2.38,6.,0),.115,iron)
			piece(p+Vector3(-2.48,6.,0),Vector3(1.15,.129,.38),dark)
			piece(p+Vector3(-2.48,5.916,0),Vector3(.86,.071,.31),z.glass)
			z.streetlights.append(z.light(p+Vector3(-2.48,5.66,0),0.,12.6,"ffc584"))
	marker(Vector3(3.09,0,20.),"СТАНЦИЯ","150 м")
	marker(Vector3(11.7,0,65.5),"СТАНЦИЯ","100 м")
	marker(Vector3(1.14,0,114.),"СТАНЦИЯ","50 м")
	marker(Vector3(1.19,0,83.),"МАГАЗИН","70 м",true)
	marker(Vector3(3.41,0,146.),"МАГАЗИН","135 м",true)

func tower():
	var red=z.surf("a34f38","steel")
	var pale=z.surf("c1b298","steel")
	var base=Vector3(17,0,85)
	drum(base+Vector3.UP*.45,2.1,2.55,.9,z.surf("897c6b","concrete"),true)
	drum(base+Vector3.UP*6.04,1.55,1.9,10.58,z.surf("996954","brick"),true)
	drum(base+Vector3.UP*12.1,3.29,1.61,2.3,metal)
	drum(base+Vector3.UP*15.45,3.29,3.29,4.44,red)
	drum(base+Vector3.UP*15.7,3.302,3.302,1.24,pale)
	drum(base+Vector3.UP*18.04,.45,3.52,1.04,dark)
	drum(base+Vector3.UP*18.15,.32,3.55,1.02,frost)
	for h in [13.13,13.43,17.45]:
		drum(base+Vector3.UP*h,3.42,3.42,.132,dark)
	for h in [2.9,6.1,9.53]:
		drum(base+Vector3.UP*h,2.-.034*h,2.-.034*h,.18,metal)
	for i in 14:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/14.)
		var next=Vector3.FORWARD.rotated(Vector3.UP,(i+1)*TAU/14.)
		rod(base+dir*3.48+Vector3.UP*13.12,base+dir*3.48+Vector3.UP*14.17,.069,dark)
		for h in [13.12,14.16]:
			rod(base+dir*3.48+Vector3.UP*h,base+next*3.48+Vector3.UP*h,.072,dark)
	for dx in [-.27,.27]:
		piece(base+Vector3(dx,5.57,-2.14),Vector3(.082,11.2,.082),dark)
	for i in 30:piece(base+Vector3(0,.31+i*.355,-2.14),Vector3(.585,.047,.063),metal)
	piece(base+Vector3.UP*19.12,Vector3(.098,1.71,.098),dark)
	drum(base+Vector3.UP*20.,.144,.144,.23,z.surf("ff3914","",true))
	z.put("Liquid_reservoir_1",21.57,82.,2.65,0.,.23,true)
	for i in 6:
		z.put("metalfence_both_sides_topbar",15.9+2.94*(i%3),79.+12.*floori(i/3.),1.83,0.,0.,true)
	z.put("Barrel_1",15.41,81.89,.96,0.,.7,true)
	z.put("Barrel",14.61,82.89,.93,0.,.3,true)

func checkpoint():
	# Open-sided road watch with an actual gap in the east wall.
	var cement=z.surf("958e7c","concrete")
	for side in [-1,1]:
		var sz=Vector3(6.1,1.128,.17)
		z.box(Vector3(-7.,.553,52.+side*3.),sz,"53675f","plaster",true)
		z.box(Vector3(-7.,2.66,52.+side*3.),Vector3(6.1,.43,.166),"939585","plaster",true)
		z.box(Vector3(-7.,1.772,52.+side*3.),Vector3(.12,1.36,.17),"866651","wood",true)
		for x in [-9.94,-8.91,-8.,-6.,-5.,-4.06]:
			piece(Vector3(x,1.75,52.+side*3.),Vector3(.081,1.42,.158),iron)
		piece(Vector3(-7.,2.13,52.+side*3.),Vector3(6.,.052,.162),iron)
		piece(Vector3(-7.,1.12,52.+side*3.),Vector3(6.16,.082,.37),cement)
		z.box(Vector3(-4.,1.43,52+side*1.954),Vector3(.146,2.86,2.14),"5c6558","wood",true)
	z.box(Vector3(-10.,1.43,52.),Vector3(.2,2.86,6.05),"6d6d60","plaster",true)
	z.box(Vector3(-4.,2.61,52.),Vector3(.146,.5,2.2),"6e6757","wood",true)
	z.box(Vector3(-7.,2.94,52.),Vector3(6.69,.217,6.72),"554f48","steel",true)
	piece(Vector3(-7.,3.09,52.),Vector3(6.73,.11,6.76),frost)
	piece(Vector3(-7.,-.012,52.),Vector3(6,.054,6),cement)
	z.box(Vector3(-7.,2.423,48.857),Vector3(3.11,.58,.12),"74392e","steel")
	lettering("КПП  •  07",Vector3(-7.,2.43,48.789),.368,"efdfbd")
	z.put("desk1_weathered",-8.,51.31,.81,.015,PI,true)
	z.put("desk_phone",-8.66,51.28,.16,.836,PI)
	z.put("conference_chair",-7.5,50.07,.91,.012,.61,true)
	z.put("file_cabinet_large_open",-9.31,54.,1.1,.016,PI,true)
	z.put("Bottles",-9.21,54.,.241,1.125)
	z.put("armchair_red",-5.14,54.,.98,.017,PI+.46,true)
	piece(Vector3(-6.9,2.74,52.),Vector3(1.2,.09,.187),z.glass)
	z.light(Vector3(-6.9,2.48,52.),.83,4.7,"ffd398")
	# Rusted lift arm is locked raised. Don't put an invisible gate across the road.
	z.box(Vector3(2.14,.63,53.5),Vector3(.56,1.26,.55),"993f30","steel",true)
	for j in 12:
		var p=Vector3(2.14,1.17,53.5)+Vector3(.188,.504,0.)*j
		rod(p,p+Vector3(.188,.504,0.),.154,z.surf("a84032","steel") if j%2 else z.surf("e1d3ba","steel"))
	for i in 4:
		z.put("barrier",-.13,48.55+i*2.22+(2.65 if i>=2 else 0.),.98,0.,-.05,true)
	z.put("car",12.88,56.21,1.43,.021,1.19,true)
	z.put("barrier",9.64,59.68,.91,0.,1.33,true)
	z.put("barrier",3.47,47.21,1.01,0.,1.81,true)
	z.put("Box_wood",-1.4,48.73,.71,0.,.223,true)
	z.put("Bags_1",-2.49,49.43,.62)

func depot():
	z.box(Vector3(-10.,-.04,119.),Vector3(19.,.102,19.),"7d7768","concrete")
	for i in 3:
		z.put("Cargo_1_close",-14.7,113.4+5.*i,2.46,.014,.026*i,true)
	z.put("Cargo_1_close",-14.62,118.37,2.46,2.477,.047,true)
	z.put("Cargo_1_close",-5.86,123.15,2.44,.013,-.046,true)
	z.put("Box_wood",-6.08,116.7,.61,.018,0.,true)
	z.put("Palet_stack",-4.39,116.52,.93,.014,.34,true)
	z.put("Barrel_1",-7.28,116.42,1.04,.014,.07,true)
	z.put("Barrel_1",-7.12,115.73,1.04,.014,.26,true)
	z.put("Pipes_arch",-17.4,140.,6.04,0.,0.)
	for i in 2:
		z.collide(z,Vector3(-17.4,2.8,140.+(i*2.-1.)*3.),Vector3(.69,5.6,.75)).set_meta("surface","metal")
	z.box(Vector3(0,-.067,156.9),Vector3(60.,.151,24.32),"9a9486","concrete")
	for i in 3:
		z.put("Palet_stack",-13.+i*2.82,153.61,.81+.37*i,.012,.21*i,true)
	z.put("car",-9.22,159.75,1.4,.02,-.49,true)
	for i in 5:
		piece(Vector3(-5.62-3.*i,.014,157.),Vector3(.09,.01,5.57),z.surf("d1b992","concrete"))
	for i in 7:
		piece(Vector3(6.5,.063,149.05+.54*i),Vector3(4.25,.012,.26),z.surf("c8bda7","concrete"))
	# Traffic sight lines frame the platform and the open crossing from both sides.
	for side in [-1.,1.]:
		for i in 5:
			piece(Vector3(side*(7.+4.6*i),.073,168.77),Vector3(4.56,.194,.26),iron)
			piece(Vector3(side*(7.+4.6*i),.176,168.77),Vector3(4.56,.028,.26),frost)
			z.collide(z,Vector3(side*(7.+4.6*i),.09,168.77),Vector3(4.56,.18,.26)).set_meta("surface","stone")

# Scatter in bands, reusing the original GLB surfaces and alpha cutouts.
# The service trail at x=-21 stays open between the pine bank and freight yard.
func scatter(id,poses,ref_height):
	if poses.is_empty():return
	var sample=z.put(id,0,0,ref_height)
	for mesh in sample.find_children("*","MeshInstance3D",true,false):
		var holder=MultiMeshInstance3D.new()
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh.mesh
		batch.instance_count=poses.size()
		for i in poses.size():
			batch.set_instance_transform(i,poses[i]*mesh.global_transform)
		holder.multimesh=batch
		holder.material_override=mesh.material_override
		if id in ["rock","bush01_winter","bush03_winter","tree7"]:
			holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		z.add_child(holder)
	sample.free()

func woods():
	var plants={"pine_tree_snow":[],"tree04_winter":[],"tree5":[],"tree12":[],"bush01_winter":[],"bush03_winter":[],"tree7":[],"rock":[]}
	var r=rng
	for side in [-1.,1.]:
		# Irregular cuttings along the edge of the playable valley.
		for i in 27:
			var depth=34.+i*6.
			var p=Vector3((36.+r.randf_range(0.,2.))*side,-1.42,depth)
			var stone=z.put("rock",p.x,p.z,r.randf_range(4.2,6.7),p.y,r.randf_range(-.35,.35))
			stone.scale.z=1.85
		for i in 155:
			var x=side*r.randf_range(24.2,47.)
			var depth=r.randf_range(31.,220.)
			if depth>144. and depth<194. and absf(x)<32.:continue
			var h=r.randf_range(5.1,14.3)
			var id="pine_tree_snow" if i%3 else "tree04_winter"
			if absf(x)<29.9:
				if i%5==0:id="tree5" if side>0. else "tree12"
				z.collide(z,Vector3(x,1.8,depth),Vector3(.32,3.6,.32)).set_meta("surface","wood")
			plants[id].append(Transform3D(Basis(Vector3.UP,r.randf_range(0.,TAU)).scaled(Vector3.ONE*h),Vector3(x,-.1,depth)))
	for i in 690:
		var x=r.randf_range(-29.,30.)
		var depth=r.randf_range(30.7,144.)
		if absf(x-6.5)<5.6 or absf(x+21.)<1.45:continue
		if x<0. and (absf(depth-52.)<9. or absf(depth-119.)<10. or absf(depth-140.)<6.):continue
		if x>0. and (absf(depth-85.)<8. or absf(depth-54.)<6.):continue
		var id=["bush01_winter","bush03_winter","tree7","rock"][i%4]
		var h=r.randf_range(.23,.97) if i%4<2 else r.randf_range(.09,.47)
		if i%11==0 and (x<-.9 or x>15.2):
			id="tree04_winter" if i%3 else "tree12"
			h=r.randf_range(4.75,9.23)
			z.collide(z,Vector3(x,1.8,depth),Vector3(.28,3.6,.28)).set_meta("surface","wood")
		plants[id].append(Transform3D(Basis(Vector3.UP,r.randf_range(0.,TAU)).scaled(Vector3.ONE*h),Vector3(x,-h*.042,depth)))
	for id in plants:scatter(id,plants[id],1.)
	for i in 5:
		z.put(["Building_1","Building_5","Building_11"][i%3],(49.7 if i%2 else -49.7),67.+i*29.,10.4+i,0.,PI*.5)
	# Two sunken strips of churned snow and worn red survey stakes mark the
	# maintenance track. Leave it level and clear for a second route on foot.
	var crust=z.surf("a19c8c","snow")
	var track=z.surf("847d70","snow")
	for i in 82:
		var depth=30.+1.42*i
		var offset=.31*sin(i*.14)+.2*cos(i*.21)
		for side in [-1.,1.]:
			var x=-21.+offset+.711*side
			piece(Vector3(x,-.016,depth),Vector3(r.randf_range(.42,.66),.017,1.57),crust)
			piece(Vector3(x,-.009,depth),Vector3(r.randf_range(.21,.32),.014,1.52),track)
		if i%10==0:
			var stake=Vector3(-22.8,.595,depth)
			piece(stake,Vector3(.102,1.22,.103),metal)
			piece(stake+Vector3.UP*.51,Vector3(.121,.154,.122),z.surf("b84227","steel"))
			piece(stake+Vector3.UP*.35,Vector3(.122,.143,.123),frost)
	# The south limit is a real freight fence, with the next yard beyond.
	for i in 22:
		z.put("metalfence_both_sides_topbar",-33.+3.14*i,192.64,1.971,0.,PI)
	for x in [-21.,-11.,13.,22.]:
		z.put("Cargo_1_close",x,198.,2.42,0.,.19*x)
