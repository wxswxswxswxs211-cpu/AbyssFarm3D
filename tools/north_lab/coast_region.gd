extends RefCounted
# Cells are rendered and collided from exactly the same survey points.
# The original street, its indoor physics and AI remain resident.
const plan=preload("res://coast_plan.gd")
const Grove=preload("res://coast_grove.gd")
const Sites=preload("res://coast_sites.gd")
const Cycle=preload("res://terrain_cycle.gd")
const N=plan.N
const STEP=plan.STEP
const WIDTH=plan.WIDTH
const ROOF_LIMIT=24 # precipitation.gdshader
const CELL=plan.CELL
const RANGE=1130.
const NEAR=460.
const Hinterland=preload("res://range_land.gd")
const FAR=Hinterland.FAR
var horizon=Hinterland.new()
const HOME=Rect2(-306,-353,440,652)
var cells={}
var queue=[]
const Survey=preload("res://coast_survey.gd")
const MAX_SURVEYS=2
var surveys={}
var wanted={}
var last_patch_frame=-1
var landmarks={}
var works=preload("res://white_tide.gd").new()
var west=preload("res://west_district.gd").new()
var ash=preload("res://ash_line.gd").new()
var port=preload("res://port_district.gd").new()
var boroughs=preload("res://borough_stream.gd").new()
var cedar=preload("res://cedar_post.gd").new()
var stations=preload("res://coast_fuel.gd").new()
var grove=Grove.new()
var below_soil=false
var railway=preload("res://rail_belt.gd").new()
var valley=preload("res://valley.gd").new()
var airport=preload("res://airfield.gd").new()
var arsenal=preload("res://aero_store.gd").new()
var hollows=preload("res://hollows.gd").new()
var ranger=preload("res://ridge_station.gd").new()
var falls=preload("res://whitewater.gd").new()
var nature=preload("res://field_walk.gd").new()
var den=preload("res://bear_den.gd").new()
var fauna=preload("res://field_life.gd").new()
var herbs=preload("res://low_meadow.gd").new()
var surface:ShaderMaterial
var ocean:MeshInstance3D
# 11 loaded cells across plus an outer margin. Tile updates cost a
# single 26x26 blit. Never recompute terrain noise at the shoreline.
const SOUNDINGS=13
var sea_floor:Image
var sea_levels:ImageTexture
var sounding_dirty=false

var anchor=Vector2.INF
var clock=0.
var indices=PackedInt32Array()
var coast_bounds=[]
var cabin_transform=Transform3D.IDENTITY
var cabin_active=false
var tide=preload("res://tide_contact.gd").new()

func measure_bed(key:Vector2i,heights:PackedFloat32Array):
	if (key.x+1)*CELL<4000.:return
	var at=Vector2i(posmod(key.x,SOUNDINGS),posmod(key.y,SOUNDINGS))*WIDTH
	var tile=Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RF,heights.to_byte_array())
	sea_floor.blit_rect(tile,Rect2i(0,0,WIDTH,WIDTH),at)
	sounding_dirty=true

func update_sea_floor():
	if sounding_dirty and ocean.visible:
		sea_levels.update(sea_floor)
		sounding_dirty=false

func setup(g):
	plan.setup()
	surface=g.terrain.field.bind(g.zone.materials,Cycle._material("coast_ground"),"coast_ground")
	var links=PackedVector4Array()
	for path in plan.roads():
		for i in range(1,path.size()):
			var a=path[i-1]
			var b=path[i]
			if HOME.grow(6.).intersects(Rect2(a,b-a).abs(),true):
				links.append(Vector4(a.x,a.y,b.x,b.y))
	assert(links.size()<=8)
	g.terrain.ground.set_shader_parameter("connector_count",links.size())
	links.resize(8)
	g.terrain.ground.set_shader_parameter("connectors",links)
	for j in N:
		for i in N:
			var a=j*WIDTH+i
			indices.append_array(PackedInt32Array([a,a+1,a+WIDTH+1,a,a+WIDTH+1,a+WIDTH]))
	ocean=MeshInstance3D.new()
	ocean.mesh=PlaneMesh.new()
	ocean.mesh.size=Vector2(2900,2900)
	# Keep the 10 m surface lattice aligned when the ocean moves by 100 m.
	ocean.mesh.subdivide_width=289;ocean.mesh.subdivide_depth=289
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.material_override=g.terrain.field.bind(g.zone.materials,Cycle._material("coast_sea"),"coast_sea")
	g.zone.reflected=ocean.material_override
	g.zone.reflected.set_shader_parameter("cloudbank",g.zone.clouds.get_shader_parameter("cloudbank"))
	g.zone.paint_sky()
	sea_floor=Image.create_empty(SOUNDINGS*WIDTH,SOUNDINGS*WIDTH,false,Image.FORMAT_RF)
	sea_floor.fill(Color(plan.SEA-21.,0.,0.))
	sea_levels=ImageTexture.create_from_image(sea_floor)
	ocean.material_override.set_shader_parameter("bed_levels",sea_levels)
	ocean.material_override.set_shader_parameter("grid",Vector3(STEP,WIDTH,SOUNDINGS))
	g.zone.add_child(ocean)
	tide.setup(g)
	g.cam.far=FAR
	horizon.install(g)
	grove.setup(g)
	herbs.setup(g)
	fauna.setup(g)
	ensure(g)
	for pair in [[0.,-7000.],[0.,6750.],[-8000.,-125.],[8000.,-125.]]:
		var ext=Vector3(16004.,2200.,1.) if pair[0]==.0 else Vector3(1.,2200.,13754.)
		g.zone.collide(g.zone,Vector3(pair[0],880.,pair[1]),ext).set_meta("surface","boundary")

func patch_material(k:Vector2i):
	var mat=surface.duplicate()
	west.patch(k,mat)
	boroughs.patch(k,mat)
	if mat.get_shader_parameter("western"):
		preload("res://city_passage.gd").bind(mat,boroughs.plan_for(21))
	elif mat.get_shader_parameter("quay_front"):
		preload("res://city_passage.gd").bind(mat,boroughs.plan_for(20))
	var mouth=Vector2(plan.ROCK.ADIT.x,plan.ROCK.ADIT.z)
	if Rect2(Vector2(k)*CELL,Vector2.ONE*CELL).grow(19.).has_point(mouth):
		mat.set_shader_parameter("mine_mouth",mouth)
	var lines=PackedVector4Array()
	for l in plan.tiles.get(k,[]):
		var b=l[0]+l[1]*l[2]
		lines.append(Vector4(l[0].x,l[0].y,b.x,b.y))
	assert(lines.size()<=16)
	mat.set_shader_parameter("count",lines.size())
	lines.resize(16)
	mat.set_shader_parameter("lines",lines)
	for site in plan.plots.get(k,[]):
		if site[3] not in ["harbor","fuel"]:continue
		var p=plan.SITES[site[4]]
		mat.set_shader_parameter("port",2 if p[1]=="harbor" else 1)
		mat.set_shader_parameter("pad",Vector2(p[2],p[3]))
		break
	return mat

func close_surveys():
	herbs.close()
	for job in surveys.values():job.finish()
	surveys.clear()
	wanted.clear()
	queue.clear()

func stream_ground(g):
	# Physics may catch up seven or eight ticks after a slow frame. Never
	# bill the render loop for seven full terrain chunks at once.
	if queue.is_empty() and surveys.is_empty():return
	var frame=Engine.get_process_frames()
	if last_patch_frame==frame:return
	last_patch_frame=frame
	for k in surveys.keys():
		if not wanted.has(k) and surveys[k].done():
			surveys[k].finish()
			surveys.erase(k)
	if queue.is_empty():return
	var next=queue.back()
	var key=next[1]
	var fresh=not cells.has(key)
	if not fresh or (surveys.has(key) and surveys[key].done()):
		var heights=PackedFloat32Array()
		var ridge
		var slopes=PackedVector3Array()
		if fresh:
			heights=surveys[key].finish()
			ridge=surveys[key].ridge
			slopes=surveys[key].normals
			surveys.erase(key)
		queue.pop_back()
		wanted.erase(key)
		build(g,key,next[2],heights,ridge,slopes)
	# The queue stays nearest first, even if a more distant job finishes
	# early. A jump or reload replaces wanted before any result is used.
	for i in range(queue.size()-1,-1,-1):
		if surveys.size()>=MAX_SURVEYS:break
		var k=queue[i][1]
		if cells.has(k) or surveys.has(k):continue
		var job=Survey.new(k,WIDTH,STEP)
		surveys[k]=job
		job.start()

func tree_range(key:Vector2i):
	return ((Vector2(key)+Vector2(.5,.5))*CELL).distance_to(anchor)

func build(g,key:Vector2i,detailed:bool,heights=PackedFloat32Array(),ridge=null,normals=PackedVector3Array()):
	if cells.has(key):
		var record=cells[key]
		if record.detail==detailed:return
		record.trees.free()
		record.trees=Node3D.new()
		record.node.add_child(record.trees)
		record.detail=detailed
		grove.grow(g,record.trees,key,detailed)
		if detailed:grove.silhouette(record.trees,tree_range(key))
		return
	var start=Vector3(key.x*CELL,0.,key.y*CELL)
	var node=Node3D.new()
	g.zone.add_child(node)
	node.position=start
	var v=PackedVector3Array()
	v.resize(WIDTH*WIDTH)
	if heights.is_empty():
		# Immediate collision under a newly loaded character or vehicle.
		var local=Survey.new(key,WIDTH,STEP)
		local.compute()
		heights=local.samples
		ridge=local.ridge
		normals=local.normals
	measure_bed(key,heights)
	assert(normals.size()==v.size())
	for z in WIDTH:
		for x in WIDTH:
			var i=z*WIDTH+x
			v[i]=Vector3(x*STEP,heights[i],z*STEP)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=normals
	# The road and the harbour terrace both sit at -15.8 m. Height alone
	# cannot tell an exposed beach from a lawn a kilometre inland. The
	# coast follows the same survey on both sides of every tile boundary.
	if start.x+CELL>4200.:
		var beach=PackedVector2Array()
		beach.resize(v.size())
		for z in WIDTH:
			var shore=plan.shore(start.z+z*STEP)
			for x in WIDTH:
				var distance=shore-start.x-x*STEP
				beach[z*WIDTH+x]=Vector2(1.-smoothstep(48.,116.,distance),0.)
		data[Mesh.ARRAY_TEX_UV]=beach
	if plan.FLOW.AREA.intersects(Rect2(Vector2(start.x,start.z),Vector2.ONE*CELL)):
		# A bank height carried by the same triangle as the shore. No
		# independent river noise to go out of sync with the collider.
		var zone=PackedVector2Array()
		for local in v:
			var at=local+start
			var edge=plan.FLOW.margin(at.x,at.z)
			zone.append(Vector2(clampf(1.-maxf(.0,edge-4.)*.065,.0,1.),clampf((plan.FLOW.level(at.z)+1.6-at.y)*.35,.0,1.)))
		data[Mesh.ARRAY_TEX_UV2]=zone
	data[Mesh.ARRAY_INDEX]=plan.ROCK.trim(start,indices,WIDTH)
	if ridge:ridge.refine(data,start)
	var land=MeshInstance3D.new()
	land.mesh=ArrayMesh.new()
	land.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	land.material_override=patch_material(key)
	land.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	node.add_child(land)
	var body=StaticBody3D.new()
	body.set_meta("surface","earth")
	body.set_meta("impact_offset",.052)
	body.set_meta("impact_depth",.214)
	var shape=CollisionShape3D.new()
	shape.shape=land.mesh.create_trimesh_shape()
	body.add_child(shape)
	node.add_child(body)
	var trees=Node3D.new()
	node.add_child(trees)
	cells[key]={"node":node,"ridge":ridge,"heights":heights,"paint":land.material_override,"detail":detailed,"trees":trees}
	snow_poles(g,key,node)
	grove.grow(g,trees,key,detailed)
	if detailed:grove.silhouette(trees,tree_range(key))

# Paired verge posts stay visible in a whiteout. A single distance counter
# per road keeps the spacing when a segment changes direction or cells.
func snow_poles(g,key,node):
	var white=[]
	var red=[]
	var origin=Vector2(key*CELL)
	for seg in plan.tiles.get(key,[]):
		if maxf(seg[3],seg[3]+seg[2]*seg[4])<220.:continue
		var dir:Vector2=seg[1]
		var d=fposmod(-seg[5],35.)
		while d<seg[2]:
			var point=seg[0]+dir*d
			d+=35.
			for side in [-1.,1.]:
				var spot=point+dir.orthogonal()*side*5.27
				if plan.cell_at(spot.x,spot.y)!=key:continue
				var h=ground_at(spot.x,spot.y)
				if h<220. or plan.road_gap(spot.x,spot.y)<5.:continue
				var apron=false
				for plot in plan.plots.get(key,[]):
					if plot[3]=="fuel" and spot.distance_squared_to(plot[0])<1750.:apron=true;break
				if apron:continue
				var loc=Vector3(spot.x-origin.x,h,spot.y-origin.y)
				white.append(Transform3D(Basis.from_scale(Vector3(.114,1.58,.114)),loc+Vector3.UP*.745))
				for height in [.85,1.32]:
					red.append(Transform3D(Basis.from_scale(Vector3(.126,.23,.126)),loc+Vector3.UP*height))
	if white.is_empty():return
	const SKY=preload("res://skyline.gd")
	SKY.batch(node,white,g.zone.surf("d6cbb4","steel"))
	SKY.batch(node,red,g.zone.surf("ac3d24","steel"))

# Bilinear interpolation would disagree with the collider on oblique slopes.
func ground_at(x:float,z:float)->float:
	var key=plan.cell_at(x,z)
	if not cells.has(key):
		if plan.FLOW.RIDGE.BOUNDS.has_point(Vector2(x,z)):return Survey.Ridge.predicted(x,z)
		return plan.unbuilt(x,z)
	var ridge=cells[key].ridge
	if ridge and ridge.area.has_point(Vector2(x,z)):return ridge.floor_at(x,z)
	var h:PackedFloat32Array=cells[key].heights
	return plan.plane(h,key,x,z)

func stream_sites(g,p:Vector2):
	for i in range(1,plan.SITES.size()):
		var site=plan.SITES[i]
		if site[1] not in ["fuel","harbor"]:continue
		var at=Vector2(site[2],site[3])
		var dist=p.distance_to(at)
		if dist>970. and landmarks.has(i):
			landmarks[i].free()
			landmarks.erase(i)
		elif dist<920. and not landmarks.has(i):
			var root=Node3D.new()
			g.zone.add_child(root)
			root.position=Vector3(at.x,plan.height(at.x,at.y),at.y)
			Sites.build(g,root,site[1],i)
			# A streamed jetty or pump must collide at its final position even
			# when the player moves or restores a save in this same physics tick.
			for body in root.find_children("*","StaticBody3D",true,false):body.force_update_transform()
			landmarks[i]=root
	port.stream(g,p)
	g.motor.dealer.stream(g,p)
	cedar.stream(g,p)
	boroughs.stream(g,p)
	den.stream(g,p)
	falls.stream(g,p)
	ranger.stream(g,p)
	hollows.stream(g,p)
	arsenal.stream(g,p)
	g.guns.rack.stream(g,p)
	airport.stream(g,p)
	valley.stream(g,p)
	railway.stream(g,p)
	ash.stream(g,p)
	west.stream(g,p)
	works.stream(g,p)
	g.motor.stream(g)
	shelter(g,p)

func shelter(g,p:Vector2):
	coast_bounds.clear()
	for i in landmarks:
		var root=landmarks[i]
		var off=Vector2(root.position.x,root.position.z)
		if p.distance_to(off)>210.:continue
		for box in (Sites.PORT_ROOFS if plan.SITES[i][1]=="harbor" else Sites.FUEL_ROOFS):
			coast_bounds.append(Rect2(off+box.position,box.size))
	if west.root and p.distance_squared_to(west.layout.C)<216.*216.:
		coast_bounds.append(Rect2(west.layout.C+west.Council.COVER.position,west.Council.COVER.size))
	works.roofs(coast_bounds,p)
	port.roofs(coast_bounds,p)
	g.motor.dealer.roofs(coast_bounds,p)
	cedar.roofs(coast_bounds,p)
	boroughs.roof_mask(g,p)
	den.roof(coast_bounds,p)
	ranger.roof_bounds(coast_bounds,p)
	hollows.roof(coast_bounds,g.pawn.position)
	arsenal.roofs(coast_bounds,p)
	g.guns.rack.roofs(coast_bounds,p)
	airport.roofs(coast_bounds,p)
	railway.halt.roofs(coast_bounds,p)
	railway.terminal.roofs(coast_bounds,p)
	below_soil=g.pawn.position.y<valley.shop.A.y-.15
	valley.shop.roofs(coast_bounds,p,g.pawn.position)
	# Keep the CPU cover list complete. On a crowded block, prioritise
	# roofs touching the local particle field, not landmark load order.
	var nearby=coast_bounds
	if coast_bounds.size()>ROOF_LIMIT:
		nearby=coast_bounds.duplicate()
		nearby.sort_custom(func(a,b):
			return p.distance_squared_to(p.clamp(a.position,a.end))<p.distance_squared_to(p.clamp(b.position,b.end)))
	var clips=PackedVector4Array()
	clips.resize(ROOF_LIMIT)
	var total=mini(nearby.size(),ROOF_LIMIT)
	for i in total:
		var rect=nearby[i]
		clips[i]=Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y)
	for particles in [g.kit.rain,g.kit.flakes]:
		particles.mesh.material.set_shader_parameter("yards",clips)
		particles.mesh.material.set_shader_parameter("yard_count",total)
	cabin_cover(g)

# The static road masks only refresh after a streaming boundary. The wagon
# moves every physics step, including while still within the same cell.
func cabin_cover(g):
	var body=g.motor.body
	var active=not g.motor.open_craft() and is_instance_valid(body) and g.pawn.position.distance_squared_to(body.global_position)<24.*24.
	var pose:Transform3D=body.global_transform if active else Transform3D.IDENTITY
	if active==cabin_active and pose==cabin_transform:return
	cabin_active=active
	cabin_transform=pose
	var inverse=pose.affine_inverse()
	if active and g.motor.site>=0 and g.motor.shell.entry.has("layout"):
		# Normalise each greenhouse into the rain shader's estate window.
		var d=g.motor.shell.entry.layout
		var scale_to=Vector3(1.89/d.size.x,1.,1.)
		if d.category=="bus":scale_to.z=2.98/d.size.z
		var offset=Vector3(0.,d.lift,.0 if d.category=="bus" else d.dz)
		inverse=Transform3D(Basis.from_scale(scale_to),-offset*scale_to)*inverse
	for particles in [g.kit.rain,g.kit.flakes]:
		particles.mesh.material.set_shader_parameter("cabin_active",active)
		particles.mesh.material.set_shader_parameter("world_to_cabin",inverse)

func covered(p:Vector3):
	if works.shade(p) or boroughs.covered(p):return true
	if west.root and west.Council.COVER.has_point(west.layout.here(p)):return p.y<west.layout.A.y+6.15
	if ranger.p and (ranger.ROOF.has_point(ranger.R.xz(p-ranger.A)) or ranger.PORCH.has_point(ranger.R.xz(p-ranger.A))):return ranger.shelter(p)
	if port.square.p and port.square.PAVED.has_point(Vector2(p.x,p.z)):
		for roof in port.square.CANOPIES:
			if roof.has_point(Vector2(p.x,p.z)):return p.y<port.square.A.y+2.78
	if hollows.near(p):return hollows.cover(p)
	if railway.terminal.p:
		var at=Vector2(p.x,p.z)
		if railway.terminal.HALL.has_point(at) or railway.terminal.coach.ROOF.has_point(at):
			return railway.terminal.indoors(p)
		for porch in railway.terminal.SHEDS:
			if porch.has_point(at):return p.y<railway.terminal.A.y+2.92
	if railway.halt.p and railway.halt.COVER.has_point(Vector2(p.x,p.z)):
		return p.y<railway.halt.A.y+2.86
	if valley.p and valley.shop.PLOW.grow(29.).has_point(Vector2(p.x,p.z)):
		return valley.shop.shelter(p)
	for rect in coast_bounds:
		if rect.has_point(Vector2(p.x,p.z)):return true
	return false

func ensure(g):
	var at=g.pawn.position
	var p=Vector2(at.x,at.z)
	var key=plan.cell_at(at.x,at.z)
	anchor=p
	queue.clear()
	wanted.clear()
	for k in cells.keys():
		if (Vector2(k)+Vector2(.5,.5)).distance_to(p/CELL)*CELL>RANGE+260.:
			cells[k].node.free()
			cells.erase(k)
	# Synchronous 3x3 under the player even when a save loads far away.
	for y in range(-5,6):
		for x in range(-5,6):
			var k=key+Vector2i(x,y)
			var d=tree_range(k)
			if d>RANGE+145.:continue
			var detail=d<NEAR or cells.has(k) and cells[k].detail and d<NEAR+95.
			if cells.has(k) and cells[k].detail==detail:
				if detail:grove.silhouette(cells[k].trees,d)
				continue
			if absi(x)<=1 and absi(y)<=1:build(g,k,detail)
			else:
				queue.append([d,k,detail])
				wanted[k]=true
	queue.sort_custom(func(a,b):return a[0]>b[0])
	ocean.visible=p.x>3100.
	ocean.position=Vector3(roundf(p.x/100.)*100.,plan.SEA,roundf(p.y/100.)*100.)
	stream_sites(g,p)
	fauna.relocate(g)
	herbs.step(g)
	grove.crowns_layer.refresh(g,true)
	weather(g)

func weather(g):
	update_sea_floor()
	horizon.weather(g)
	boroughs.weather(g)
	var s=g.zone.shift
	var values=Vector4(s.season,s.snow_depth,s.wetness,s.ice)
	if surface.get_shader_parameter("weather")!=values:
		surface.set_shader_parameter("weather",values)
		if port.apartments:port.apartments._process(.5)
		for record in cells.values():record.paint.set_shader_parameter("weather",values)
	grove.weather(g)
	hollows.weather(g)
	valley.weather(g)
	railway.halt.time_at(g.zone.shift.minute)
	railway.terminal.weather(g.zone.shift)
	port.square.tick(g,.0,true)
	herbs.weather(g)
	ocean.material_override.set_shader_parameter("sky",Vector3(s.overcast,s.daylight,s.ice))

func local_air(g):
	return g.zone.shift.air-maxf(g.pawn.position.y-15.,0.)*.0105

func powder(g)->float:
	return powder_at(g,g.pawn.position)

func powder_at(g,p)->float:
	if HOME.has_point(Vector2(p.x,p.z)):return g.terrain.drift(p)*g.zone.shift.snow_depth
	if covered(p) or west.layout.paved(p) or boroughs.paved(p) or plan.PORT.side_road(p) or airport.paved(p) or railway.terminal.paved(p) or port.square.PAVED.has_point(Vector2(p.x,p.z)):return 0.
	var d=plan.road_gap(p.x,p.z)
	var depth=maxf(g.zone.shift.snow_depth,.27*smoothstep(300.,460.,p.y))
	return depth*smoothstep(4.3,6.1,d)*lerpf(1.,.58,smoothstep(7.,14.,d))

func wet_road(g)->float:
	var p=g.pawn.position
	var s=g.zone.shift
	if g.terrain.road(p) or west.layout.paved(p) or boroughs.paved(p) or plan.PORT.side_road(p) or ((airport.paved(p) or railway.terminal.paved(p) or port.square.PAVED.has_point(Vector2(p.x,p.z))) and not covered(p)):return s.ice
	if plan.road_gap(p.x,p.z)>plan.HALF_ROAD:return .0
	return maxf(s.ice,smoothstep(325.,455.,p.y)*.57)

func coastal_horizon(g,at):
	g.zone.DayArc.at(g.zone,at)

func tick(g,dt):
	var at:Vector3=g.pawn.position
	cabin_cover(g)
	if port.root:port.tick(g,dt)
	if port.road:
		port.shutters.tick(g,dt)
		port.arcade.tick(g,dt)
	if port.dock.leaf:port.dock.tick(g,dt)
	if cedar.root:cedar.tick(g,dt)
	boroughs.tick(g)
	g.motor.fleet.road.advance(g,g.motor)
	if valley.p and below_soil!=(at.y<valley.shop.A.y-.15):shelter(g,Vector2(at.x,at.z))
	if Vector2(at.x,at.z).distance_to(anchor)>44.:ensure(g)
	else:
		stream_ground(g)
		herbs.step(g)
		grove.crowns_layer.refresh(g)
	update_sea_floor()
	clock-=dt
	if clock<=0.:
		clock=.5
		weather(g)
	coastal_horizon(g,at)
	works.dust.tick(g,works,dt)
	west.tick(g,dt)
	ash.tick(g,dt,works.tick(g,dt))
	g.motor.water.tick(g,dt)
	tide.tick(g,dt)
	falls.tick(g,dt)
	hollows.tick(g,dt)
	fauna.tick(g,dt)
	airport.tick(g,dt)
	valley.tick(g,dt)
	railway.patrol.tick(g,dt)
	if at.y<plan.waterline(at.x,at.z):
		preload("res://sea_crossing.gd").wet(g,dt)

# This route exists only in the opt-in no-save preview.
const ROUTE=[
	[1,Vector2(3.,18.),.236,-.073,"东站    走近油泵，先拿油壶再按 F 加油"],
	[16,Vector2(-42.,-1.),-1.43,.065,"南岸船厂    沿主通道看海与门吊"],
	[17,Vector2(54.,.0),1.48,.067,"寒湾港    回望码头和货场"],
	[6,Vector2(18.,34.),.55,.022,"垭口补给站    海拔 531 米"],
	[18,Vector2(-11.,9.),2.26,-.425,"双针峰    观察雪线和山脊"],
	[5,Vector2(0.,30.),0.,-.074,"北坡驿站    雨雪与坡路"],
	[14,Vector2(-48.,28.),-1.09,.015,"牧场道口    路肩植被"],
	[0,Vector2(-4.455,-2.96),.0,-.09,"返回站前街"],
	[20,Vector2(58.,-7.),-.48,-.068,"滨海市    港区诊所与食品店    F 开门取物"],
	[20,Vector2(115.,-9.),-.54,-.057,"滨海市    食品店    店内右柜有开罐器"],
	[11,Vector2(-39.,26.),-1.21,-.03,"南港海关    沿主路向东至船厂"],
	[20,Vector2(-42.,7.),2.76,.013,"港区警察局    值班室器材与弹药"],
	[20,Vector2(-78.,7.),2.62,.042,"消防站    瞄准卷帘门或墙边按钮"],
	[20,Vector2(57.,10.),2.74,.12,preload("res://port_layout.gd").NAMES[4]+"    首层住宅"],
	[20,Vector2(370.,-6.8),.336,.052,"滨海市医院    急诊入口"],
	[8,Vector2(17.28,13.81),-.68,-.131,"8 号站    拿取柴火，向东去雪松镇"],
	[24,Vector2(-51.,-8.88),-.362,.05,"雪松镇诊所    F 开门    F6 巡逻"],
	[24,Vector2(72.,-16.22),-.21,.04,"雪松镇 06 号楼    F 开门    F6 巡逻"],
	[24,Vector2(44.2,8.14),2.83,-.09,"雪松镇公交亭    F 坐下休息"],
	[20,Vector2(891.,-12.55),-.28,.06,"船厂食堂    过油罐，找路北的门灯"],
	[32,Vector2.ZERO,.589,.39,"双针瀑布    看右侧路牌，沿东岸土径登顶"],
	[32,Vector2(55.15,144.),.57,.16,"赤岩峡    逆流看双针瀑布"],
	[33,Vector2.ZERO,.74,.092,"松涧湖    浅滩可以下水"],
	[34,Vector2(-1.65,12.),-.093,.016,"红锈矿硐    沿枕木进入山腹"],
	[35,Vector2(1.8,12.),.092,.053,"回声洞    石缝里有另一条出山路"],
	[22,Vector2(3.8,-54.21),.17,.066,"北岸机场    穿过候机楼，向左去运输机   向右登塔台"],
	[22,Vector2(-45.88,-151.34),-.45,.099,"空运 06    沿坡道进入尾舱，西侧是机库"],
	[22,Vector2(166.83,-64.12),-.222,-.02,"12 号库    F 拿取枪械、专用弹匣和配件"],
	[36,Vector2(13.69,-21.73),.13,.119,"石桥农庄    沿田埂走到水车"],
	[36,Vector2(19.74,26.16),-1.93,.135,"蜂场    春天与夏天有不同的花"],
	[36,Vector2(-12.336,19.918),2.42,.041,"果园    夏秋季走近果实，按 F 采摘"],
	[36,Vector2(-22.334,-12.907),.747,.026,"石桥果铺    穿过后门去地窖"],
	[37,Vector2(-11.68,-6.48),-2.382,.058,"石桥站    穿过站台，沿路桩走回果园"],
	[38,Vector2(45.26,-7.174),1.90,.076,"滨海港站    穿过售票厅去西侧列车    长椅可休息"],
	[38,Vector2(-3.747,-17.88),2.798,.028,"避难车 04    从侧门踏板登车    出站向东可去医院"],
	[20,Vector2(16.271,31.715),-2.94,.253,"灯树广场    树旁电箱可开灯    茶摊前的邮筒里有明信片"]
]
var stop=-1

const CITY_TOUR=[35,14,11,12,8,9,13,19,33]
func city_tour(g):
	if not g.field_test or not g.coast_test or g.port_test or g.motor.seat>=0 or g.jumped or g.lock:return
	stop=CITY_TOUR[(CITY_TOUR.find(stop)+1)%CITY_TOUR.size()]-1
	tour(g)

const RURAL_TOUR=[32,28,29,30,31,33,34]
func rural_tour(g):
	if not g.field_test or not g.coast_test or g.port_test:return
	stop=RURAL_TOUR[(RURAL_TOUR.find(stop)+1)%RURAL_TOUR.size()]-1
	tour(g)
	railway.patrol.preview(g,stop)

func air_tour(g):
	if not g.field_test or not g.coast_test or g.port_test:return
	if stop not in [25,26]:stop=24
	tour(g)

func tour(g):
	if g.port_test:
		if g.encounter.active:g.encounter.reset()
		var trail=[10,11,12,13,8,9,1] if g.motor_test else [11,12,13,8,9,10,1]
		if g.ward_test:trail=[14,10,8,9,11,12,13,1]
		if g.cedar_test:trail=[15,16,2]
		if g.home_test:trail=[16,17,18]
		if g.dock_test:trail=[10,19,1]
		if g.quay_test:trail=[20,21,22,23,24,14,10,19]
		stop=trail[(trail.find(stop)+1)%trail.size()]
	else:stop=(stop+1)%ROUTE.size()
	var row=port.QUAY.Shop.TOUR[stop-20] if g.quay_test and stop>=20 else ROUTE[stop]
	if g.dock_test and stop==10:row=[20,Vector2(624.,-10.),-1.57,-.015,"11 号站    向东去船厂食堂    Tab 查看任务"]
	if g.home_test and stop==16:row=[24,Vector2(-46.,-9.),-1.56,-.04,"雪松镇    向东去 06 号楼    Tab 查看任务"]
	if g.ward_test and stop==10:row=[11,Vector2(18.45,14.16),-.415,-.22,"11 号站    取医疗箱，沿公路向西到医院"]
	if g.motor_test and stop==10:row=[11,Vector2(16.9,12.65),.46,-.148,"南港海关 11    F 检修旅行车    Tab 查看任务"]
	var site=plan.SITES[row[0]]
	var xz=Vector2(site[2],site[3])+row[1]
	g.play.clear();g.guns.stop();g.street.reset_view()
	g.terrain.trail.clear()
	g.pawn.position=Vector3(xz.x,plan.height(xz.x,xz.y)+.04,xz.y)
	ensure(g)
	g.pawn.position.y=ground_at(xz.x,xz.y)+.04
	# Cast down from the quay, not from the submerged seabed under the jetty.
	if site[1]=="harbor":g.pawn.position.y=landmarks[row[0]].position.y+.18
	var ray=g.cast(g.pawn.position+Vector3.UP*1.13,g.pawn.position-Vector3.UP)
	if ray:
		# Settle on the pavement before the first player input. On the
		# quay the old 34 mm offset caused four airborne movement frames.
		g.pawn.position.y=ray.position.y+(.001 if row[0]==20 else .034)
		if row[0]==20:g.pawn.apply_floor_snap()
	g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.pawn.position
	g.yaw=row[2];g.pitch=row[3];g.first=true;g.pawn.rotation.y=g.yaw
	g.play.posture(0,true);g.jumped=false;g.portrait=false
	g.orbit.reset();g.camera_tick(.5);g.kit.clock=0.
	g.zone.shift.interior=.0;g.zone.paint_sky()
	var guide="    F4 沿路    F6 机场    F7 动物    M 地图    F1–F3 天气时段"
	var title=row[4]
	if g.port_test:
		guide="   F4 下一站   M 地图"
		if g.quay_test and stop>=20:
			guide="   F 交互   F4 下一站   Tab 路线"
		elif stop==19:
			guide="   F 开门   F6 巡逻"+guide
		elif row[0]==20 and stop!=10:
			title=plan.PORT.NAMES[{8:0,9:1,11:2,12:3,13:4,14:5}[stop]]
			guide="   F 交互   F6 巡逻"+guide
	g.notify(title+"\n"+guide.strip_edges(),8.)
	g.ui.status()
