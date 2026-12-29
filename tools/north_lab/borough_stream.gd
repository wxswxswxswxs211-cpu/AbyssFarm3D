extends RefCounted
const Plan=preload("res://borough_plan.gd")
const Shell=preload("res://borough_masonry.gd")
const Fittings=preload("res://borough_fittings.gd")
const Props=preload("res://coast_props.gd")
const Grove=preload("res://coast_grove.gd")
const Flats=preload("res://port_blocks.gd")
const Impact=preload("res://impacts.gd")
const P=preload("res://coast_plan.gd")
const U=Vector3.UP
var places={}
var skin:ShaderMaterial
var glass:StandardMaterial3D
var last_mask=-1

static func patch(k,mat):
	for row in P.plots.get(k,[]):
		if row[3] not in ["town","village"]:continue
		var v=Plan.fetch(row[4])
		if not v.plan_map:v.plan_map=preload("res://borough_paths.gd").new().build(v)
		mat.set_shader_parameter("parcel_map",v.plan_map)
		mat.set_shader_parameter("borough",axes(v))
		mat.set_shader_parameter("lanes",v.lane_paint)
		mat.set_shader_parameter("aprons",v.apron_paint)
		mat.set_shader_parameter("lane_count",v.lanes.size())
		mat.set_shader_parameter("apron_count",v.stores.size())
		mat.set_shader_parameter("town_paving",v.town)
		mat.set_shader_parameter("boulevard_extent",211. if v.town else 109.)
		return

static func axes(v):
	return Vector4(v.center.x,v.center.y,cos(v.angle),sin(v.angle))

func paint(g):
	if skin:return
	var z=g.zone
	var media=z.materials
	skin=ShaderMaterial.new()
	skin.shader=Shader.new()
	skin.shader.code=FileAccess.get_file_as_string("res://borough_skin.gdshader")
	for pair in [["brick","fired"],["lime","lime"],["concrete","slab"]]:
		media.load_pair(pair[0])
		skin.set_shader_parameter(pair[1],media.pigments[pair[0]])
		skin.set_shader_parameter(pair[1]+"_nr",media.grain[pair[0]])
	media.load_pair("mineral")
	skin.set_shader_parameter("grain",media.pigments.mineral)
	skin.set_shader_parameter("glaze",z.clouds.get_shader_parameter("cloudbank"))
	glass=StandardMaterial3D.new()
	glass.resource_name="ward/clear"
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness=.194
	glass.metallic=.146
	glass.albedo_color=Color(.37,.451,.475,.258)
	weather(g)

func weather(g):
	if not skin:return
	var s=g.zone.shift
	var surfaces=[skin]
	for scene in places.values():
		for room in scene.rooms.values():surfaces.append(room.material_override)
	for mat in surfaces:
		mat.set_shader_parameter("skyline",g.zone.windows.sky_colour)
		mat.set_shader_parameter("sun_dir",s.sun_dir)
		mat.set_shader_parameter("climate",Vector4(s.wetness,s.snow_depth,s.daylight,s.overcast))

func stream(g,at:Vector2):
	for n in Plan.DISTRICTS:
		var pos=Vector2(P.SITES[n][2],P.SITES[n][3])
		var r=at.distance_to(pos)
		if r>1070. and places.has(n):
			places[n].root.free()
			places.erase(n)
		if r>954.:continue
		if not places.has(n):
			paint(g)
			var v=Plan.fetch(n)
			var root=Node3D.new()
			root.name="Borough"+str(n)
			root.transform=v.origin_pose()
			g.zone.add_child(root)
			var scene={"plan":v,"root":root,"pending":[],"trees":null,"rooms":{},"built":0,"triangles":Vector3i.ZERO}
			places[n]=scene
			var q=(at-v.center).rotated(-v.angle)
			for lot in v.lots:
				if lot.type!="flat":scene.pending.append([q.distance_squared_to(lot.at),lot])
			scene.pending.sort_custom(func(a,b):return a[0]>b[0])
			# Clear the closest corner first, then plant its courts.
			if not v.flats.is_empty():
				var rows=Flats.new()
				rows.name="UpperTown"
				root.add_child(rows)
				rows.erect(g.zone,v.flats,500+n*32)
			plant(g,scene)
			street(g,scene)
			for body in root.find_children("*","StaticBody3D",true,false):body.force_update_transform()
		var district=places[n]
		if district.trees:g.region.grove.silhouette(district.trees,r)
		# A load in the block must have floors and collision before the
		# player moves. Driving in from outside uses a bounded frame queue.
		if r<373.:finish(g,district)

func tick(g):
	for scene in places.values():
		if scene.pending.is_empty():continue
		var start=Time.get_ticks_usec()
		while not scene.pending.is_empty():
			var pair=scene.pending.pop_back()
			build(g,scene,pair[1])
			if Time.get_ticks_usec()-start>=3600:return

func finish(g,scene):
	while not scene.pending.is_empty():
		build(g,scene,scene.pending.pop_back()[1])

func build(g,scene,lot):
	var v=scene.plan
	var shell=Shell.new()
	var house=MeshInstance3D.new()
	house.name=lot.type+"_"+str(scene.built)
	house.transform=v.pose(lot)
	house.mesh=shell.assemble(lot)
	house.material_override=skin
	house.layers|=Impact.SURFACE_LAYER
	scene.root.add_child(house)
	scene.built+=1
	scene.triangles+=Vector3i(shell.indices.size()/3,shell.middle.size()/3,shell.silhouette.size()/3)
	if lot.open:
		Fittings.new().room(house,g,lot,glass)
		preload("res://borough_contact.gd").paint(house,lot,skin)
		scene.rooms[lot.type]=house
		for body in house.find_children("*","StaticBody3D",true,false):body.force_update_transform()
	else:
		var foot=lot.floor-lot.base
		var h=shell.wall_y
		var size=Vector3(lot.dim.x+.044,h+foot,lot.dim.y+.044)
		var body=g.zone.collide(house,U*((h-foot)*.5),size)
		body.set_meta("surface","wood" if shell.wall==Shell.BOARDS else "stone")
		body.set_meta("impact_depth",.25)
		body.force_update_transform()

func plant(g,scene):
	var v=scene.plan
	var woods=Node3D.new()
	scene.trees=woods
	woods.name="Commons"
	scene.root.add_child(woods)
	var forest=g.region.grove
	var fir=[]
	var birch=[]
	var scrub=[]
	var grass=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=251413+301*v.index
	var body=StaticBody3D.new()
	body.set_meta("surface","wood")
	body.name="Trunks"
	for point in v.trees:
		var p=Vector3(point.x,v.spot(point).y,point.y)
		var tall=rng.randf_range(6.46,12.91)
		var yaw=rng.randf_range(-PI,PI)
		var dark=rng.randf()<(.593 if v.index in [24,26,29] else .263)
		forest.add_pose(fir if dark else birch,p-U*(.042*tall),yaw,tall)
		var slot=body.create_shape_owner(body)
		body.shape_owner_add_shape(slot,forest.trunk)
		body.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,p+U*1.946))
		for i in (2 if v.town else 4):
			var offset=point+Vector2.from_angle(yaw+i*1.773)*rng.randf_range(.474,1.743)
			var q=Vector3(offset.x,v.spot(offset).y-.113,offset.y)
			forest.add_pose(grass,q,yaw+i,rng.randf_range(.712,1.21))
			if rng.randf()<(.173 if v.town else .416):
				forest.add_pose(scrub,q,yaw+i,rng.randf_range(.629,1.53))
	woods.add_child(body)
	forest.batch(woods,Grove.Kind.SPRUCE,fir,true)
	forest.batch(woods,Grove.Kind.BIRCH,birch,true)
	forest.batch(woods,Grove.Kind.BARK,birch,true)
	forest.batch(woods,Grove.Kind.SCRUB,scrub,true)
	forest.batch(woods,Grove.Kind.GRASS,grass,true)

func street(g,scene):
	var v=scene.plan
	var p=Props.new()
	p.name="StreetFurniture"
	scene.root.add_child(p)
	p.setup(g.zone)
	var grey=g.zone.surf("827e73","concrete")
	var iron=g.zone.surf("555856","steel")
	var white=g.zone.surf("b7b4a6","steel")
	var oak=g.zone.surf("88745b","wood")
	var green=g.zone.surf("4e5c51","steel")
	var prev=null
	var num=0
	var edge=194 if v.town else 96
	for i in range(-edge,edge+1,29 if v.town else 31):
		var s=1. if num%2 else -1.
		if not v.town:s=-1.
		num+=1
		var px=Vector2(i,s*(5.594 if v.town else 6.16))
		var clear=true
		if v.index==24 and Plan.CLEAR.has_point(px):continue
		for r in v.reserves:
			if r.grow(1.299).has_point(px):clear=false;break
		for rect in v.parking+v.stops:
			if rect.grow(.402).has_point(px):clear=false;break
		for leaf in v.trees:
			if leaf.distance_squared_to(px)<1.42*1.42:clear=false;break
		if not clear or P.road_sample(v.global(px)).x<5.34:continue
		var base=Vector3(i,v.spot(px).y,px.y)
		p.box(base+U*3.39,Vector3(.16,6.99,.16),grey,"stone")
		p.box(base+U*.653,Vector3(.204,1.231,.208),iron)
		for k in 2:p.box(base+U*(.78+k*.24),Vector3(.211,.067,.214),white)
		var bracket=base+Vector3(.0,6.74,-s*1.612)
		p.strut(base+U*6.226,bracket,.087,iron)
		p.strut(base+U*5.672,bracket+Vector3(.0,-.183,s*.632),.054,iron)
		p.lamp_head(bracket,s*PI*.5,.967,"ffd4a1",4.56 if (num+v.index)%4!=0 else 0.,13.1)
		if not v.town:
			p.box(base+U*6.291,Vector3(.117,.106,1.503),oak)
			for z in [-.58,.58]:
				var peg=base+Vector3(.0,6.431,z)
				p.box(peg,Vector3(.112,.188,.102),green)
				if prev!=null and base.distance_to(prev)<71.:
					var start=prev+Vector3(.0,6.431,z)
					for k in range(1,9):
						var f=k*.125
						var end=(prev+Vector3(.0,6.431,z)).lerp(peg,f)-U*(f*(1.-f)*1.917)
						p.strut(start,end,.025,iron);start=end
			prev=base
	for lot in v.stores:
		var a=lot.entry+lot.front*2.515
		var dir=Vector2(lot.front.y,-lot.front.x)
		for s in [-1.,1.]:
			var pos=a+dir*s*2.689
			var h=v.spot(pos).y
			var peg=Vector3(pos.x,h+.383,pos.y)
			p.box(peg,Vector3(.126,.823,.126),iron,"metal")
			p.box(peg+U*.28,Vector3(.134,.091,.134),white)
		var q=a-dir*(lot.dim.x*.393)
		p.prop("TrashCan",Vector3(q.x,v.spot(q).y-.018,q.y),.841,lot.q*PI*.5)
		if lot.type in ["bakery","hotel","medic","aid","fish","grocer"]:
			q=a+dir*(lot.dim.x*.38)
			p.prop("busstop_bench",Vector3(q.x,v.spot(q).y-.003,q.y),.87,(lot.q+1)*PI*.5)
	preload("res://borough_edges.gd").new().install(v,p)
	preload("res://borough_yards.gd").new().install(v,p)
	p.finish()

func roof_mask(g,at:Vector2):
	var index=-1
	for scene in places.values():
		if scene.plan.center.distance_squared_to(at)<372.*372.:index=scene.plan.index;break
	if last_mask==index:return
	last_mask=index
	var areas=PackedVector4Array()
	var axis=Vector4(.0,.0,1.,.0)
	var count=0
	if index>=0:
		var v=places[index].plan
		axis=axes(v)
		for lot in v.stores:
			var r=lot.rect
			areas.append(Vector4(r.position.x,r.position.y,r.end.x,r.end.y))
		count=areas.size()
	areas.resize(5)
	for drops in [g.kit.rain,g.kit.flakes]:
		var mat=drops.mesh.material
		mat.set_shader_parameter("ward_axis",axis)
		mat.set_shader_parameter("ward_roofs",areas)
		mat.set_shader_parameter("ward_count",count)

func covered(p:Vector3):
	for scene in places.values():
		if scene.plan.sheltered(p):return true
	return false

func paved(p:Vector3):
	for scene in places.values():
		if scene.plan.town and scene.plan.lane_at(scene.plan.here(p)):return true
	return false
