extends "res://coast_sites.gd"
# House plots, paddy, apple and plum orchard, and the apiary clearing all use
# the same terrain, day, wind and fruit inventories as the rest of the coast.
const Plan=preload("res://valley_plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const F=Plan.FARM
const OFFSET=Plan.CENTRE
var shop=preload("res://stone_cellar.gd").new()
var nature=preload("res://valley_life.gd").new()
var stems=preload("res://farm_stems.gd").new()
var soils=[]
var field_tiles={}
var rng=RandomNumberGenerator.new()
var trunks=[]
var profiles={}
var orchard_batches=[]
var near_orchard=true
var loose=[]
var beat=.0
var timber
var flint
var bank
var silver
var tar
var cloth
var chalk
var wheel
var blade
var limits=[]
var snow=-1.
var grain_count=0
var bloom_count=0

func stream(g,pos:Vector2):
	var d=pos.distance_to(pos.clamp(F.position,F.end))
	if d>649. and is_instance_valid(p):
		p.free();p=null;shop.p=null
		wheel=null;blade=null;trunks.clear();limits.clear()
		profiles.clear();orchard_batches.clear();loose.clear();near_orchard=true
		return
	if d>540. or is_instance_valid(p):return
	var z=g.zone
	p=Props.new()
	p.name="StonebridgeFields"
	z.add_child(p)
	p.position=OFFSET;p.setup(z)
	palette(z,2)
	stems.bake(z)
	rng.seed=860124
	grain_count=0;bloom_count=0;snow=-1.
	timber=z.surf("62513b","wood")
	flint=z.surf("96896f","limestone")
	bank=z.surf("786444","aggregate")
	silver=z.surf("948573","zinc")
	tar=z.surf("3c413f","wood")
	cloth=z.surf("aea589","linen")
	chalk=z.surf("c7bda6","wood")
	if soils.is_empty():
		var field=g.terrain.field
		var shader=Shader.new()
		shader.code=field.source("farm_soil",FileAccess.get_file_as_string("res://farm_soil.gdshader"))
		for i in 5:
			var m=ShaderMaterial.new();m.shader=shader
			field.bind(z.materials,m,"farm_soil")
			m.set_shader_parameter("warmth",float(i));soils.append(m)
	ground(Rect2(-2.33,4.9,4.66,122.),3,.011)
	ground(Rect2(-2.33,-127.,4.66,122.1),3,.011)
	sow(Plan.RICE,true)
	sow(Plan.FLOWER,false)
	orchard()
	ditch()
	bee_house()
	mill()
	ground(Rect2(-31.68,-18.22,3.36,13.33),3,.024)
	halt_avenue()
	shop.open(self)
	nature.build(self)
	select_orchard(g.pawn.position)
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()
	weather(g)

func weather(g):
	stems.rows.weather(g.zone.shift)
	if not is_instance_valid(p):return
	var s=g.zone.shift
	p.update_weather()
	shop.p.update_weather()
	shop.season(s.season)
	var climate=Vector4(s.season,s.snow_depth,s.wetness,s.overcast)
	stems.growth.set_shader_parameter("climate",climate)
	stems.crops.brush.set_shader_parameter("climate",climate)
	stems.crops.brush.set_shader_parameter("progress",g.zone.woods.growth(s))
	stems.turf.set_shader_parameter("climate",climate)
	stems.turf.set_shader_parameter("growth",g.zone.woods.growth(s))
	for bed in loose:bed.visible=s.season>=2 and s.snow_depth<.129
	for m in soils:m.set_shader_parameter("climate",climate)
	var top=Vector3(.105,.211,.362).lerp(Vector3(.273,.279,.292),s.overcast)
	var low=Vector3(.498,.602,.632).lerp(Vector3(.416,.441,.472),s.overcast)
	for i in [0,4]:
		soils[i].set_shader_parameter("zenith",top)
		soils[i].set_shader_parameter("horizon",low)
	if snow!=s.snow_depth:
		snow=s.snow_depth
		for m in limits:m.visible=snow<.19 or s.season!=3

# Preserve the instance matrices, collisions and harvest IDs across
# both distance thresholds. The entire block has six tree draws.
func select_orchard(pos):
	var local=Vector2(pos.x-OFFSET.x,pos.z-OFFSET.z)
	var distance=local.distance_to(local.clamp(Plan.ORCHARD.position,Plan.ORCHARD.end))
	var near=distance<(99. if near_orchard else 74.)
	if near==near_orchard:return
	near_orchard=near
	var table=stems.rows.near_parts if near else stems.rows.far_parts
	for spec in orchard_batches:
		spec[0].multimesh.mesh=table[spec[1]]
		spec[0].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tick(g,dt):
	if not is_instance_valid(p):return
	select_orchard(g.pawn.position)
	nature.tick(self,g,dt)
	beat+=dt
	stems.growth.set_shader_parameter("beat",beat)
	stems.crops.brush.set_shader_parameter("beat",beat)
	for i in [0,4]:soils[i].set_shader_parameter("beat",beat)
	var wind=.473+g.zone.shift.overcast*.84+.09*sin(beat*.439)
	if g.zone.shift.season!=3:wheel.rotate_object_local(Z,-dt*(.304+.17*wind))
	blade.rotate_object_local(Z,dt*wind*.69)

func ground(rect:Rect2,setting:int,elev=.025):
	var inst=MeshInstance3D.new()
	var mat=PlaneMesh.new()
	mat.size=rect.size;mat.material=soils[setting];inst.mesh=mat
	inst.position=Vector3(rect.get_center().x,elev,rect.get_center().y)
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(inst)

func make_multimesh(kind,poses,custom):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=not custom.is_empty()
	mm.mesh=stems.detailed[kind]
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		if not custom.is_empty():mm.set_instance_custom_data(i,custom[i])
	return mm

func instance(mm,limit,shadows=false,begin=.0):
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	if mm.mesh==stems.detailed.meadow:node.material_override=stems.turf
	node.visibility_range_begin=begin
	node.visibility_range_end=limit
	node.visibility_range_end_margin=3.
	node.extra_cull_margin=1.12
	if not shadows:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(node)
	return node

func grid(kind,variant):
	var key=kind+str(variant)
	if field_tiles.has(key):return field_tiles[key]
	# CPU placement is cached in local coordinates. 3 spatial frequencies
	# per flower patch make clumps instead of confetti or cloned stripes.
	var spawn=RandomNumberGenerator.new()
	spawn.seed=(variant+9)*7853+386*kind.length()
	var poses=[]
	var params=[]
	var far=kind in ["hay","stubble"]
	var rice=kind in ["rice","stubble"]
	var nx=9 if far else (21 if rice else 22)
	var nz=9 if far else (19 if rice else 21)
	for zi in nz:
		for xi in nx:
			var dx=(xi+.5+spawn.randf_range(-.118,.118))*(12.56/nx)
			var dz=(zi+.5+spawn.randf_range(-.271,.271))*(12.51/nz)
			var f=variant*.8
			var band=sin(dx*.621+f+dz*.25)+.856*cos(dz*.531-f)+.345*cos(dx*.605-dz*.552)
			var variety=spawn.randf()
			var density=spawn.randf()
			if not rice:
				if band< -1.477 and variety<.74:continue
				if density<.079:continue
				dx+=spawn.randf_range(-.235,.235)
				dz+=spawn.randf_range(-.248,.248)
				variety=clampf(.5+band*.251+.286*sin(f*7.173)+spawn.randf_range(-.113,.113),.0,1.)
			var turn=spawn.randf_range(-PI,PI)
			var shape=spawn.randf_range(.825,1.11)+.091*band
			var size=Vector3(1.27,shape,1.25) if far else Vector3(.879+.287*density,shape,1.)
			var at=Vector3(dx,.027,dz)
			params.append(Color(spawn.randf(),spawn.randf(),density,variety))
			poses.append(Transform3D(Basis(Y,turn).scaled_local(size),at))
	var patch=make_multimesh(kind,poses,params)
	field_tiles[key]=patch
	return patch

func sow(rect,rice):
	ground(rect,0 if rice else 1)
	var start=Vector3(rect.position.x,.0,rect.position.y)
	var close="rice" if rice else "flower"
	var distant="stubble" if rice else "hay"
	for i in 8:
		for j in 6:
			var idx=rng.randi_range(0,8)
			var origin=start+Vector3(1.02+13.*i+(1.935 if i>=4 else 0.),0.,.74+12.79*j+(2.93 if j>=3 and rice else 1.011 if j>=3 else 0.))
			if rice:origin.z+=1.312
			if not rice:origin.x-=.496
			var mx=grid(close,idx)
			var near_patch=instance(mx,88.)
			var far_patch=instance(grid(distant,idx),239.,false,18.)
			near_patch.position=origin;far_patch.position=origin
			limits.append(near_patch);limits.append(far_patch)
			if rice:grain_count+=mx.instance_count
			else:bloom_count+=mx.instance_count
	# Narrow uncropped bands between plantings remain walkable when summer
	# growth is over a metre high. Ditch banks never form invisible walls.
	var xi=rect.position.x+(53.729 if not rice else 54.)
	var zi=rect.position.y+(41.87 if rice else 39.464)
	ground(Rect2(xi-.85,rect.position.y,1.7,rect.size.y),3,.033)
	ground(Rect2(rect.position.x,zi-.52,rect.size.x,1.04),3,.041)
	if rice:
		for xo in [rect.position.x,xi,rect.end.x]:
			for zo in [rect.position.y,zi,rect.end.y]:
				p.box(Vector3(xo,.348,zo),Vector3(.102,.882,.1),timber,"wood")
				p.box(Vector3(xo,.656,zo),Vector3(.118,.192,.116),chalk)
		for zo in [rect.position.y,rect.end.y]:
			box(xi,.027,zo,rect.size.x,.141,.486,bank,"stone")
			box(xi,.106,zo,rect.size.x,.027,.458,frost)
		for xo in [rect.position.x,rect.end.x]:
			box(xo,.05,zi,.53,.154,rect.size.y-.45,bank,"stone")
			box(xo,.132,zi,.514,.028,rect.size.y-.45,frost)

func halt_avenue():
	# Trees mark the bend towards the orchard. Allow shoulders for car
	# tyres, keep low flowers off the wheel ruts and the centre walkway.
	var stop=preload("res://wayside_halt.gd")
	var shift=stop.A-OFFSET
	var pts=stop.LANE
	var groups=[[],[],[]]
	var tint=[[],[],[]]
	var grass=[]
	var v=[]
	var heads=[]
	var colors=[]
	var random=RandomNumberGenerator.new()
	random.seed=89431
	var way=0.
	for i in range(1,pts.size()):
		var a=pts[i-1]+shift;var b=pts[i]+shift
		var frame=Basis.looking_at(b-a)
		var gap=a.distance_to(b)
		var road=MeshInstance3D.new()
		var surface=PlaneMesh.new()
		surface.size=Vector2(4.66,gap+1.644)
		surface.material=soils[3];road.mesh=surface
		road.transform=Transform3D(frame,(a+b)*.5+Y*(.018+i*.004))
		road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(road)
		for j in ceili(gap*3.):
			for side in [-1,1]:
				var walk=gap*(j+.5)/ceili(gap*3.)
				var center=a.lerp(b,walk/gap)
				var normal=frame.x*side
				if int(walk*3.)%26==7 and walk>2. and gap-walk>1.23 and (side<0 or i<=3):
					var pos=center+normal*random.randf_range(4.383,5.724)
					var id=random.randi_range(0,2)
					var dir=Basis(Y,random.randf()*TAU)
					var s=random.randf_range(.991,1.365)
					groups[id].append(Transform3D(dir.scaled_local(Vector3(s,1.33*s,s)),pos-Y*.033))
					tint[id].append(Color(random.randf(),random.randf(),random.randf(),random.randf()))
					p.block(pos+Y*.95,Vector3(.367,1.86,.367),"wood")
				for l in 4:
					var r=random.randf()
					var w=2.172+pow(r,1.436)*3.816
					var at=center+normal*w+frame.z*random.randf_range(-.39,.39)
					var dir=Basis(Y,random.randf()*TAU)
					var size=random.randf_range(.344,1.183)
					var ink_=Color(random.randf(),random.randf(),random.randf(),random.randf())
					grass.append(Transform3D(dir.scaled_local(Vector3(size,(.32+1.766*r)*size,size)),at))
					v.append(ink_)
					if w>2.8 and sin((way+walk)*.496)>random.randf():
						var h=random.randf_range(.344,.72)
						heads.append(Transform3D(dir.scaled_local(Vector3(.61,h,.61)),at))
						colors.append(ink_)
		way+=gap
	for side in [-1.,1.]:
		for j in 14:
			var at=shift+Vector3(side*(8.4+5.72*(j%7)+random.randf()*3.171),.0,13.1+7.176*floori(j/7.)+random.randf()*3.141)
			if side>0 and j>=7 and j<10:continue
			var id=j%3
			var s=random.randf_range(.887,1.335)
			groups[id].append(Transform3D(Basis(Y,random.randf()*TAU).scaled_local(Vector3(s,1.227*s,s)),at))
			tint[id].append(Color(random.randf(),random.randf(),random.randf(),random.randf()))
			p.block(at+Y*.95,Vector3(.336,1.86,.336),"wood")
	for i in 3:
		instance(make_multimesh("limb"+str(i),groups[i],[]),511.,true)
		instance(make_multimesh("crown"+str(i),groups[i],tint[i]),511.,true)
		instance(make_multimesh("mulch",groups[i],tint[i]),183.)
	limits.append(instance(make_multimesh("meadow",grass,v),146.))
	if heads:instance(make_multimesh("flower",heads,colors),143.)

func orchard():
	ground(Plan.ORCHARD,2,.009)
	var trees=[[],[],[]]
	var variation=[[],[],[]]
	var turf=[]
	var seeds=[]
	var undergrowth=RandomNumberGenerator.new()
	undergrowth.seed=18766
	var petals=[]
	var colors=[]
	for row in Plan.ROWS:
		for col in Plan.COLS:
			var at=Plan.spot(col,row)
			var type=(col*17+row*7+1)%3
			var frame=Basis(Y,rng.randf_range(-PI,PI)).scaled_local(Vector3.ONE*rng.randf_range(.862,1.16))
			var tint=Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
			trees[type].append(Transform3D(frame,at))
			variation[type].append(tint)
			trunks.append(at)
			profiles[at]=stems.rows.surface(type,Vector3.ZERO,atan2(frame.z.x,frame.z.z),frame.y.length())
			for k in 52:
				var dir=X.rotated(Y,undergrowth.randf()*TAU)
				var pos=at+dir*undergrowth.randf_range(.343,4.17)
				if not Plan.ORCHARD.has_point(Vector2(pos.x,pos.z)):continue
				var s=undergrowth.randf_range(.384,.91)
				var height=s*(1.06-.721*smoothstep(1.616,3.612,pos.distance_to(at)))
				var basis=Basis(Y,undergrowth.randf()*TAU).scaled_local(Vector3(s,height,s))
				turf.append(Transform3D(basis,pos+Y*.011))
				seeds.append(Color(undergrowth.randf(),s,height,.5))
			p.block(at+Y*.94,Vector3(.32,1.89,.32),"wood")
			if row in [0,4] and col<4:
				var tip=Vector3(.41,1.42+.02*col,-.57)
				var seat=Vector3(.25,1.361,-.356)
				stems.rows.spur(p,at,tip,seat,frame*(stems.rows.paths[type][3]*.878))
			for k in 8:
				var f=rng.randf()
				petals.append(Transform3D(Basis(Y,rng.randf()*TAU),at+Vector3(rng.randf_range(-1.619,1.619),2.83+f,rng.randf_range(-1.619,1.619))))
				colors.append(Color(rng.randf(),rng.randf(),rng.randf(),f))
	for i in 3:
		for group in ["limb","crown"]:
			var kind=group+str(i)
			var draw=instance(make_multimesh(kind,trees[i],[]),568.,true)
			if group=="limb":draw.set_instance_shader_parameter("trained_tree",1.)
			orchard_batches.append([draw,kind])
		loose.append(instance(make_multimesh("mulch",trees[i],variation[i]),173.))
	var grass=instance(make_multimesh("meadow",turf,seeds),159.)
	limits.append(grass)
	var falling=instance(make_multimesh("flake",petals,colors),155.)
	falling.extra_cull_margin=4.4
	fence(Vector3(-116.,0.,13.64),X,102.,27,25)
	fence(Vector3(-116.,0.,103.78),X,102.,27,9)
	fence(Vector3(-116.,0.,13.64),Z,90.,24,-1)
	for x in [-46.5,-58.23]:
		var start=Vector3(x,0.,16.91)
		for layer in [0,1]:
			var at=start+Y*(layer*.422+.027)+X*(.615*layer)
			for j in (3-2*layer):
				var bin=at+X*(.637*j)
				p.box(bin,Vector3(.621,.058,.476),bark)
				for s in [-1.,1.]:
					for k in 3:
						p.box(bin+Y*(k*.121+.087)+X*.275*s,Vector3(.053,.087,.466),timber)
						p.box(bin+Y*(k*.121+.079)+Z*.217*s,Vector3(.564,.097,.044),bark)
				p.block(bin+Y*.173,Vector3(.62,.395,.475),"wood")

func fence(at,axis,length,spans,gap):
	var post=axis.cross(Y)
	for i in spans+1:
		var q=at+axis*(length*i/spans)
		p.box(q+Y*.453,Vector3(.126,1.119,.13),timber)
		p.box(q+Y*1.02,Vector3(.141,.054,.151),frost)
		if i==gap or i==spans:continue
		var next=q+axis*(length/spans)
		for y in [.36,.856]:
			p.strut(q+Y*y+post*.076,next+Y*(y+.016)+post*.076,.091,bark)
	# One long collider to either side of the entrance.
	var runs=[[0,spans]] if gap<0 else [[0,gap],[gap+1,spans]]
	for pair in runs:
		var mid=at+axis*(.5*length*(pair[0]+pair[1])/spans)
		p.block(mid+Y*.467,Vector3(.129,.967,.129)+axis.abs()*(length*(pair[1]-pair[0])/spans),"wood")

func ditch():
	# A timber headrace, working overshot wheel and plank crossings.
	var centre=Vector3(8.,.0,-63.)
	for i in 2:
		var low=-105. if i==0 else -60.
		var run=39.4 if i==0 else 39.
		var z=low+run*.5
		ground(Rect2(6.49,low,3.02,run),4,.035)
		for x in [6.453,9.56]:
			box(x,.092,z,.239,.26,run,flint,"stone")
			box(x,.23,z,.242,.036,run,frost)
	ground(Rect2(6.49,-65.6,3.02,5.6),4,.034)
	for x in [6.453,9.56]:
		box(x,.092,-62.8,.239,.26,5.589,flint,"stone")
		box(x,.23,-62.8,.242,.036,5.589,frost)
	for z in [-101.,-76.16,-44.3,-23.061]:
		for j in 9:
			box(8.,.135,z+.202*(j-4),4.231,.12,.189,bark if j%3 else timber)
		box(8.,.056,z,4.237,.262,1.787,timber,"wood")
		for i in [-1.,1.]:
			for s in [-1.,1.]:
				box(8.+1.65*i,.574,z+s*.889,.114,1.139,.124,timber,"wood")
			box(8.,1.064,z+.889*i,3.72,.121,.105,timber,"wood")
			box(8.,1.139,z+.889*i,3.72,.052,.115,frost)
	wheel=Props.new();p.add_child(wheel);wheel.setup(p.zone)
	wheel.position=centre+Y*2.07
	for i in 24:
		var axis=X.rotated(Z,i*TAU/24.)
		var frame=Basis(Z,i*TAU/24.)
		for s in [-1.,1.]:
			var at=Z*.526*s
			if i%3==0:wheel.strut(at,at+axis*1.808,.114,bark)
			wheel.bucket(timber).append(Transform3D(frame.scaled_local(Vector3(.157,.481,.122)),at+axis*1.741))
		wheel.bucket(bark).append(Transform3D(frame.scaled_local(Vector3(.341,.074,1.232)),axis*1.767))
		wheel.bucket(iron).append(Transform3D(frame.scaled_local(Vector3(.103,.094,1.264)),axis*1.717))
	wheel.tube(Vector3.ZERO,.355,1.227,timber,false,Z)
	wheel.finish()
	p.tube(centre+Y*2.07,.126,3.22,iron,false,Z)
	for i in [-1.,1.]:
		var hub=centre+Z*1.169*i+Y*2.07
		for j in [-1.,1.]:p.strut(hub+Y*.26,hub-Y*2.07+X*1.48*j,.216,timber)
		p.box(hub,Vector3(.655,.534,.483),iron)
		p.box(hub+Y*.278,Vector3(.669,.067,.481),frost)
	p.block(centre+Y*1.056,Vector3(3.587,2.12,2.431),"wood")

func bee_house():
	# Differently painted hive fronts beside the path. The entrances face
	# the flowers and the grass lane remains clear for a cart.
	for i in 7:
		var at=Vector3(16.72,.0,28.31+i*5.836)
		for s in [-1,1]:
			p.box(at+Z*.283*s+Y*.19,Vector3(.737,.409,.116),timber)
		for j in 3:
			p.box(at+Y*(.513+.251*j),Vector3(.666,.241,.704),[slate,ochre,chalk,sea,trim][(i+j*3)%5])
			p.box(at+Y*(.441+.251*j)+X*.334,Vector3(.065,.055,.289),tar)
		p.block(at+Y*.57,Vector3(.686,1.14,.744),"wood")
		p.box(at+Y*1.179,Vector3(.823,.113,.862),silver)
		p.box(at+Y*1.259,Vector3(.839,.075,.854),frost)
	fence(Vector3(16.,0.,11.85),X,114.,31,16)
	fence(Vector3(130.,0.,11.85),Z,86.,24,5)
	fence(Vector3(16.,0.,97.85),X,114.,31,11)

func mill():
	# Tapered octagonal windmill on a masonry foot. Local +Z faces the lane.
	var centre=Vector3(-92.,.0,-73.)
	var hub=centre+Vector3(.0,11.64,3.782)
	for row in 5:
		var height=2.486
		var ring=MeshInstance3D.new()
		var mesh=CylinderMesh.new()
		mesh.radial_segments=8;mesh.rings=0
		mesh.bottom_radius=4.89-.461*row
		mesh.top_radius=4.44-.461*row
		mesh.height=height
		mesh.material=flint if row==0 else bark if row==3 else timber
		ring.mesh=mesh;ring.rotation.y=PI/8.
		p.add_child(ring);ring.position=centre+Y*(row*2.478+height*.478)
		for side in 8:
			var dir=Z.rotated(Y,side*PI/4.)
			var edge=X.rotated(Y,side*PI/4.)
			var at=centre+dir*(mesh.bottom_radius*.924)+Y*(.051+row*2.478)
			p.strut(at-edge*mesh.bottom_radius*.383,at+edge*mesh.bottom_radius*.383,.132,tar)
			var lower=at+edge*mesh.bottom_radius*.382
			var higher=at+edge*mesh.top_radius*.382-dir*.427+Y*2.478
			if row>0:
				p.strut(lower,higher,.118,tar)
				if side%2==0:
					var window_at=at+Y*1.204-dir*.17
					p.box(window_at,Vector3(.712,1.145,.217),chalk,"",side*PI/4.)
					p.box(window_at+dir*.128,Vector3(.552,.906,.128),window,"",side*PI/4.)
					p.strut(window_at+dir*.207-Y*.484,window_at+dir*.207+Y*.484,.048,bark)
					p.strut(window_at+dir*.208-edge*.296,window_at+dir*.208+edge*.296,.048,bark)
	p.drum_body(centre+Y*1.98,4.553,4.23)
	p.box(centre+Vector3(0.,1.21,4.456),Vector3(1.554,2.506,.372),timber)
	for i in 3:p.box(centre+Vector3(.0,.31+1.024*i,4.692),Vector3(1.52,.136,.119),iron)
	for j in [-1.,1.]:
		p.box(centre+Vector3(.87*j,1.261,4.539),Vector3(.178,2.641,.331),chalk)
	p.box(centre+Vector3(0.,2.616,4.545),Vector3(1.985,.221,.546),chalk)
	p.sign_text("1927",centre+Vector3(0.,2.982,4.127),.361)
	p.tube(centre+Y*12.458,2.922,.442,tar)
	var roof=MeshInstance3D.new()
	var crown=CylinderMesh.new()
	crown.radial_segments=12;crown.rings=1;crown.bottom_radius=3.624;crown.top_radius=.304
	crown.material=p.zone.surf("824539","roof");crown.height=3.518
	roof.mesh=crown;p.add_child(roof);roof.position=centre+Y*14.36
	p.tube(centre+Y*16.134,.221,.711,silver)
	var cap=roof.duplicate()
	cap.material_override=frost
	p.add_child(cap);cap.position=roof.position+Y*.075
	cap.scale=Vector3(1.009,1.,1.009)
	p.caps.append(cap)
	p.tube(hub-Z*.72,.266,2.55,iron,false,Z)
	blade=Props.new();p.add_child(blade);blade.setup(p.zone);blade.position=hub
	for i in 4:
		var up=Y.rotated(Z,i*PI*.5)
		var side=X.rotated(Z,i*PI*.5)
		var turn=Basis(Z,i*PI*.5)
		blade.strut(-up*.318,up*9.222,.34,timber)
		for j in 13:
			var rung=up*(2.743+.515*j)
			blade.strut(rung-side*.373,rung+side*1.594+Z*.426,.102,bark)
			if i!=2 or j not in [1,4,5,9]:
				var centreline=rung+side*.76+Z*.194
				blade.bucket(cloth).append(Transform3D((turn*Basis(Y,-.204)).scaled_local(Vector3(1.603,.516,.055)),centreline))
		for x in [1.313,.436]:
			blade.strut(up*2.24+(side+Z*.209)*x,up*9.19+(side+Z*.209)*x,.108,bark)
	blade.tube(Z*.29,.655,.61,rust,false,Z)
	blade.tube(Z*.61,.384,.22,iron,false,Z)
	blade.finish();blade.rotation.z=.711
