extends Node3D
# North Shore / building 12. Runtime GLB loading avoids modifying the parent project's import cache.
var cache={}
var parked_cars
var surfaces={}
var soil:MeshInstance3D
var weather_meshes={}
var rails=preload("res://track_bed.gd").new()
var woods=preload("res://grove_forms.gd").new()
var hinge:StaticBody3D
var loft=preload("res://watch_floor.gd").new()
var night=false
var natural_horizon=Color.WHITE
var shift=preload("res://shift.gd").new()
var windows=preload("res://shore_windows.gd").new()
var clouds:ShaderMaterial
var reflected:ShaderMaterial
var glass:StandardMaterial3D
var porch:OmniLight3D
var sun:DirectionalLight3D
var env:Environment
var lamps=[]
var streetlights=[]
var lanterns=preload("res://road_lantern.gd").new()
var curbs=[]
var beacons=preload("res://north_beacons.gd").new()
var door_goal=false
var angle=0.0
var audio={}
var sets={}
var wind:AudioStreamPlayer
var score:AudioStreamPlayer
var steps=preload("res://footfalls.gd").new()
var glow:OmniLight3D
var post:MeshInstance3D
const DayArc=preload("res://day_arc.gd")
var openness=0.
var bank_from=Vector2.INF
var animals=[]
var cabinet:Node3D
var cabinet_open=false
var shutter=0.
var handle:Node3D
var water:MeshInstance3D
var pumps=[]
var fill_spot:Vector3
var dog:Node3D
var shepherd=preload("res://yard_dog.gd").new()
var bird_book=preload("res://brushlife.gd").new()
var crow:Node3D
var critter:Node3D
var time=0.
var flight=0.
var chrome
const WELL=Vector3(5.15,0.,6.12)
const STAND=Vector3(5.328,0.,6.71)
const CUP=Vector3(.342,1.24,-3.097)
const WRECK=Vector3(-6.3,0.,9.5)
const UP=Vector3.UP
const PI2=PI/2
const FRONT=Vector3(2.045,1.1,4)
func make_asset(id:String)->Node3D:
	if id=="Animal_Crow":return bird_book.corvid()
	if woods.MODELS.has(id):return woods.model(materials,id)
	if not cache.has(id):
		var doc=GLTFDocument.new()
		var st=GLTFState.new()
		assert(FileAccess.file_exists("res://art/"+id+".glb"),id)
		var err=doc.append_from_file("res://art/"+id+".glb",st)
		if err:push_error(id);return Node3D.new()
		var n=doc.generate_scene(st)
		var scans={}
		if id=="Animal_Dog":shepherd.dress(n,false)
		var fitted={}
		for m in n.find_children("*","MeshInstance3D",true,false):
			# Remember shared GLB surfaces before the roads and trees are
			# instanced into forest batches. Individual nodes may be freed.
			if id=="Animal_Dog" and shepherd.dog_mesh.has(false):continue
			if id=="road" or id.begins_with("tree"):
				weather_meshes[m.mesh]=id
			if id=="rock":
				woods.setup(materials)
				m.material_override=woods.paints.gneiss
			for j in m.mesh.get_surface_count():
				var mat=m.mesh.surface_get_material(j)
				if mat is BaseMaterial3D:
					# Shared GLB resources may turn up on dozens of separate
					# meshes. Do not reset a fitted instance to primer.
					if fitted.has(mat):
						if fitted[mat]!=mat:m.mesh.surface_set_material(j,fitted[mat])
						continue
					mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					mat.roughness=0.94
					mat.metallic=0.
					mat.cull_mode=BaseMaterial3D.CULL_DISABLED
					if id in ["tree7","tree3","tree4","tree10"]:
						mat.albedo_color*=Color("9a7052")
					if id in ["tree12","tree5"]:
						mat.albedo_color*=Color("afa99e")
					if id=="quay_renault" and "RegularWhite" in mat.resource_name:
						# Arch cutouts are encoded in the atlas. Import them before
						# caching so distant models and hinged panels agree.
						mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						mat.alpha_scissor_threshold=.5
					if id=="home" and mat.resource_name.begins_with("lowHouse01"):
						mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						mat.alpha_scissor_threshold=.45
					if id.begins_with("tree") or (mat.transparency!=0 and id!="quay_renault"):
						mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						mat.alpha_scissor_threshold=0.42
					# One mip chain per embedded atlas, even when six surfaces
					# use the same face atlas or all doors share one trim sheet.
					fitted[mat]=materials.imported(id,mat,scans)
					if fitted[mat]!=mat:m.mesh.surface_set_material(j,fitted[mat])
		if id=="port_urban":
			# Keep the kit untouched on disk. One set of eight profiled
			# meshes also serves Cedar, the shipyard and the western city.
			for piece in n.find_children("*","MeshInstance3D",true,false):
				piece.mesh=preload("res://residential_sash.gd").new().fit(piece.mesh)
		if id=="ref_m4":
			# The imported Mag1_j track uses the same unbaked units as the
			# mesh. Correct offsets about its rest position, not the root.
			var mag=n.find_child("Mag1",true,false)
			mag.position*=4.15;mag.scale*=4.15
			n.find_child("Mag2",true,false).hide()
			var sk=mag.get_parent().get_parent()
			if not sk is Skeleton3D:sk=n.find_children("*","Skeleton3D",true,false)[0]
			var at=sk.get_bone_rest(sk.find_bone("Mag1_j")).origin
			var ap=n.find_children("*","AnimationPlayer",true,false)[0]
			for name in ap.get_animation_list():
				if not "Reload" in name:continue
				var clip=ap.get_animation(name)
				for track in clip.get_track_count():
					if clip.track_get_type(track)!=Animation.TYPE_POSITION_3D or not str(clip.track_get_path(track)).ends_with(":Mag1_j"):continue
					for i in clip.track_get_key_count(track):
						var offset=clip.track_get_key_value(track,i)-at
						clip.track_set_key_value(track,i,at+offset*4.1)
			for bullet in mag.get_children():
				if bullet is MeshInstance3D:bullet.hide()
		if id=="ref_romero":
			# GLTFDocument imports the Weapon attachment translation but loses its local rotation.
			var barrel=n.find_child("ScatterGun",true,false)
			if barrel:barrel.quaternion=Quaternion(.748079,-.214206,.118147,.616875).normalized()
		var scene=PackedScene.new()
		for child in n.find_children("*","",true,false):child.owner=n
		err=scene.pack(n)
		assert(err==OK)
		cache[id]=scene
		n.free()
	return cache[id].instantiate()

func bounds(n:Node3D)->AABB:
	var result=AABB()
	var first=true
	for m in n.find_children("*","MeshInstance3D",true,false):
		var x=m.transform
		var t=m.get_parent()
		while t!=n:
			x=t.transform*x
			t=t.get_parent()
		var v=x*m.get_aabb()
		if m.has_meta(&"bounds_vertices"):
			# Turning a diagonal cable's axis-aligned box creates fictitious
			# corners outside its pegs. Transform the actual cable instead.
			var points=m.get_meta(&"bounds_vertices")
			v=AABB(x*points[0],Vector3.ZERO)
			for p in points:v=v.expand(x*p)
		result=v if first else result.merge(v)
		first=false
	return result
func fit(id:String,parent:Node3D,p:Vector3,height:float,heading:=0.0,solid:=false)->Node3D:
	var holder=Node3D.new()
	holder.name="prop_"+id
	holder.set_meta("street_asset",id)
	if id in ["GarbageBag","TrashCan","metaltrashcan_beaten_filled"]:
		holder.set_meta("bin_height",height)
		holder.add_to_group("bin_litter")
	parent.add_child(holder)
	holder.position=p
	holder.rotation.y=heading
	var core=make_asset(id)
	holder.add_child(core)
	if id=="Animal_Dog" and parent!=self:shepherd.dress(core,true)
	var b=bounds(holder)
	if id=="Animal_Crow":b=AABB(Vector3(-.12,.0,-.352),Vector3(.24,.361,.704))
	if woods.MODELS.has(id):core.position.y=-b.position.y
	else:core.position-=Vector3(b.get_center().x,b.position.y,b.get_center().z)
	var fac=height/b.size.y
	core.scale*=fac
	core.position*=fac
	if solid:
		for vis in holder.find_children("*","MeshInstance3D",true,false):
			if vis.skin==null:vis.layers|=preload("res://impacts.gd").SURFACE_LAYER
		var body=collide(holder,UP*height*.5,b.size*fac)
		body.set_meta("surface","wood" if id in ["book_case","Box_wood"] else "metal")
		body.set_meta("impact_depth",.56 if id=="car" else .208)
		body.set_meta("impact_offset",-.215 if id=="car" else -.052)
		if parked_cars and id in parked_cars.CARS:parked_cars.register_car(self,holder,id,height,body)
	elif id in ["mug","circular_desklamp","computer_keyboard","computer_monitor","crt","desk_phone","paper_stack","books","radio","clock","microwave","desk_lamp","kettle"]:
		holder.set_meta("dressing_box",AABB(-.5*Vector3(b.size.x,0.,b.size.z)*fac,b.size*fac))
		holder.add_to_group("small_dressing")
	return holder
func put(id:String,x:float,z:float,h:float,y:=0.0,heading:=0.0,solid:=false)->Node3D:
	return fit(id,self,Vector3(x,y,z),h,heading,solid)
func collide(parent:Node3D,p:Vector3,sz:Vector3)->StaticBody3D:
	var ob=StaticBody3D.new()
	parent.add_child(ob)
	ob.position=p
	var c=CollisionShape3D.new()
	var b=BoxShape3D.new()
	b.size=sz
	c.shape=b
	ob.add_child(c)
	return ob
# Shared physical sheets are authored in verify_weave. Colour variants
# share all image data, and each snow cap still has its own visibility.
var materials=preload("res://shore_materials.gd").new()
var finish_maps={}
func coating(col:String,kind:="enamel")->StandardMaterial3D:
	var key="coat/"+kind+"/"+col
	if surfaces.has(key):return surfaces[key]
	var s=StandardMaterial3D.new()
	s.resource_name=key
	s.albedo_color=Color(col)
	materials.apply(s,kind)
	finish_maps[kind]=s.albedo_texture
	surfaces[key]=s
	return s

func surf(col:String,tile:="",lit:=false)->StandardMaterial3D:
	var key=col+tile+str(lit)
	if surfaces.has(key):return surfaces[key]
	var s=StandardMaterial3D.new()
	s.resource_name="map/"+tile+"/"+col
	if tile=="snow" and col not in ["aca89b","756f66"]:s.set_meta("snow_cap",true)
	s.albedo_color=Color(col)
	s.roughness=.86
	if tile!="":materials.apply(s,tile)
	if lit:
		s.emission_enabled=true
		s.emission=Color(col)
		s.emission_energy_multiplier=2.5
	surfaces[key]=s
	return s

func box(p:Vector3,sz:Vector3,col:String,tile:="",solid:=false,parent:Node3D=self,lit:=false)->MeshInstance3D:
	var m=MeshInstance3D.new()
	var b=BoxMesh.new()
	b.size=sz
	m.mesh=b
	m.material_override=surf(col,tile,lit)
	if solid or parent is StaticBody3D:m.layers|=preload("res://impacts.gd").SURFACE_LAYER
	parent.add_child(m)
	m.position=p
	if solid:collide(parent,p,sz).set_meta("surface","metal" if tile=="steel" else "wood" if tile=="wood" else "stone")
	return m
func beam(p:Vector3,q:Vector3,r:float,col:String):
	var m=box((p+q)*.5,Vector3(r,r,p.distance_to(q)),col,"steel")
	m.look_at(q,UP if abs((p-q).normalized().dot(UP))<.99 else Vector3.RIGHT)
func plaque(s:String,p:Vector3,size:float,col:="e6e2c9"):
	var lab=Label3D.new()
	preload("res://pixel.gd").sign(lab,s,size)
	lab.modulate=Color(col)
	add_child(lab)
	lab.position=p

func light(p:Vector3,power:float,r:float,c:String,shadow:=false)->OmniLight3D:
	var l=OmniLight3D.new()
	add_child(l);l.position=p;l.light_color=Color(c);l.light_energy=power;l.omni_range=r;l.shadow_enabled=shadow
	return l
func daylight(dark:bool):
	shift.set_time(shift.NIGHT if dark else shift.START)
	paint_sky()
func paint_sky():
	rails.weather(shift)
	shift.last_paint=shift.minute
	var d=shift.daylight
	var cover=shift.overcast
	var fog=shift.fog
	var light_dir=shift.sun_dir
	var colour_window=1.-smoothstep(.021,.266 if light_dir.y>=0. else .163,absf(light_dir.y))
	var twilight=colour_window*(1.-smoothstep(.48,1.,cover))*(1.-fog)
	night=d<.5
	# The moon takes over from the sun as the latter crosses the horizon.
	# Fade the shadow before the change of direction.
	sun.basis=Basis.looking_at(light_dir if light_dir.y<0. else -light_dir,Vector3.UP)
	var horizon=DayArc.colour(self,twilight)
	natural_horizon=horizon
	windows.update(shift,horizon)
	var day_sky=Color(["597895","3d668b","567794","637e93"][shift.season])
	var ceiling=Color("0e1926").lerp(day_sky,d).lerp(Color("584d74"),twilight*.484).darkened(.241*cover)
	var phase=(shift.day*shift.DAY+shift.minute)/(shift.DAY*shift.YEAR)
	for material in [clouds,reflected]:
		if not material:continue
		material.set_shader_parameter("horizon",horizon)
		material.set_shader_parameter("ceiling",ceiling)
		material.set_shader_parameter("solar",light_dir)
		material.set_shader_parameter("daylight",d)
		material.set_shader_parameter("twilight",twilight)
		material.set_shader_parameter("cover",cover)
		material.set_shader_parameter("drift",phase)
		material.set_shader_parameter("mist",fog)
	var power=1.-smoothstep(.16,.81,d)
	lanterns.paint(power)
	for l in streetlights:l.light_energy=4.4*power
	beacons.paint(shift)
	if glass:glass.emission_energy_multiplier=.015+power*2.45
	if porch:porch.light_energy=lerpf(.93,1.98,power)
func street():
	env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	clouds=ShaderMaterial.new()
	clouds.shader=Shader.new()
	clouds.shader.code=preload("res://field_surfaces.gd").sky_pass(FileAccess.get_file_as_string("res://overcast.gdshader"))
	clouds.set_shader_parameter("cloudbank",materials.image("cloudbank"))
	env.sky.sky_material=clouds
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	env.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	env.fog_enabled=true
	env.fog_sun_scatter=.091
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_sky_affect=0.
	env.fog_depth_begin=7.5
	env.fog_depth_curve=1.26
	env.fog_density=.98
	env.tonemap_agx_white=12.6
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.ssao_enabled=true
	env.ssao_radius=.63
	env.ssao_intensity=2.03
	env.ssao_power=1.47
	env.ssao_light_affect=.32
	env.ssao_detail=.83
	env.ssao_sharpness=.881
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-36,-28,0)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_split_1=.048
	sun.directional_shadow_split_2=.16
	sun.directional_shadow_split_3=.395
	sun.directional_shadow_blend_splits=true
	sun.directional_shadow_max_distance=139.
	sun.directional_shadow_fade_start=.82
	sun.shadow_normal_bias=.584
	sun.shadow_bias=.043
	sun.shadow_blur=1.276
	add_child(sun)
	# One floor across the two branches. No coplanar overlap at the old edge.
	soil=box(Vector3(-86,-.12,-27),Vector3(440,.2,652),"d0d4cc","snow")
	var ground=collide(self,Vector3(-86,-.28,-27),Vector3(440,.56,652))
	ground.set_meta("surface","earth")
	ground.set_meta("impact_depth",.214)
	ground.set_meta("impact_offset",.052)
	var rng=RandomNumberGenerator.new();rng.seed=771
	preload("res://skyline.gd").build(self)
	for i in 137:
		var x=rng.randf_range(-53,53)
		var z=rng.randf_range(-41,49)
		if abs(x)<31 and z>-14:
			if z>=30:rng.randf();rng.randf()
			continue
		var h=rng.randf_range(6,13)
		var spin=rng.randf_range(-PI,PI)
		if z<-10. and absf(x-6.5)<8.:continue
		if preload("res://coast_plan.gd").road_gap(x,z)<7.:continue
		put("tree5" if i%2 else "tree12",x,z,h,-.12,spin)
	for i in range(-8,9):
		var rd=make_asset("road")
		add_child(rd)
		rd.rotation.y=PI2;rd.scale=Vector3(1.54,.61,1.236);rd.position=Vector3(i*4.89,.001,12.15)
		for side in [1,-1]:
			if i==1:continue
			var curb=box(Vector3(i*4.89,.036,12.15+side*3.65),Vector3(4.88,.129,.19),"8a887e","concrete")
			curbs.append(curb.transform*curb.get_aabb())
			var edge=collide(self,curb.position,curb.mesh.size)
			# Low steps support small objects, but never block feet or wheels.
			edge.collision_layer=preload("res://surface_space.gd").LEDGE
			edge.collision_mask=0
			edge.set_meta("surface","stone")
		if i%3==0:
			var x=4.89*i
			box(Vector3(x,2.74,7.68),Vector3(.14,5.48,.16),"574e48","steel",true)
			beam(Vector3(x,5.34,7.69),Vector3(x,5.9,9.33),.096,"56473c")
			glass=surf("ffd694","",true)
			var pool=lanterns.mount(self,Vector3(x,5.85,9.43),-PI*.5,.945,"ffcc95",4.4,11.23)
			pool.shadow_enabled=absf(x)<.5
			streetlights.append(pool)
			for j in range(10):
				var p=Vector3(x+j*1.467,5.38-.65*sin(j*.1*PI),7.68)
				beam(p,Vector3(p.x+1.467,5.38-.65*sin((j+1)*.1*PI),7.68),.026,"272727")
	put("Cooling_tower",18,-28,19)
	collide(self,Vector3(18.,3.,-28.),Vector3(6.66,6.,6.66)).set_meta("surface","stone")
	put("Pipes_arch",-22,-13,7)
	put("Cargo_1_close",12.26,5.25,2.4,0.,.085,true)
	put("car",-6.3,9.5,1.43,.041,-.12,true)
	put("busstop_graffiti",-7.2,17.859,2.64,0.,PI,false)
	box(Vector3(-9.7,1.42,17.12),Vector3(.066,2.84,.066),"8b8377","steel")
	box(Vector3(-9.7,2.75,17.12),Vector3(.635,.84,.072),"34506b","steel")
	box(Vector3(-9.7,2.79,17.074),Vector3(.518,.496,.033),"d6d3bb")
	box(Vector3(-9.7,2.81,17.051),Vector3(.4,.23,.025),"202426")
	for dx in [-.132,0.,.132]:
		box(Vector3(-9.7+dx,2.848,17.029),Vector3(.102,.081,.021),"b5bdbd")
		if dx:box(Vector3(-9.7+dx,2.69,17.042),Vector3(.068,.079,.048),"1b1a16")
	collide(self,Vector3(-7.2,2.55,17.859),Vector3(4.31,.16,1.73))
	collide(self,Vector3(-7.2,1.235,18.61),Vector3(4.31,2.47,.104))
	put("metaltrashcan_beaten_filled",-3.93,17.84,.97,0.,0.,true)
	for i in 9:
		var gate=put("metalfence_both_sides_topbar",0,0,1.83)
		var width=bounds(gate).size.x
		var x=(i-4)*width
		# Terminate both fence runs at the opening by the shop.
		var edge=x-width*.5
		var end=x+width*.5
		if x<6.5:end=minf(end,4.6)
		else:edge=maxf(edge,8.4)
		if end<=edge:
			gate.free()
			continue
		gate.scale.x=(end-edge)/width
		gate.position=Vector3((edge+end)*.5,-.016,-10.67)
		collide(gate,UP*.91,Vector3(width,1.83,.145))
	for i in range(2,6):
		var gate=put("wooden_fence_broken" if i==3 else "wooden_fence_closed",0,0,1.135)
		gate.position=Vector3(6.91+i*2.06,-.02,18.4)
		collide(gate,UP*.55,Vector3(2.05,1.135,.14))
	put("barrier",9.77,8.39,1.,0.,.18,true)
	put("GarbageBag",4.46,4.92,.76)
	put("TrashCan",4.96,4.46,1.2,0.,0.,true)
	put("Bags_1",-4.9,4.56,.91)
	put("Palet_stack",-7.1,2.51,.75,0.,.14,true)
	for x in [-7.,4.56,-18.,-11.,19.5]:
		put("tree12",x,3.92,8.4)
		collide(self,Vector3(x,2,3.92),Vector3(.38,4,.38))
	for i in 96:
		var x=rng.randf_range(-18,18)
		if x>-.7 and x<3.7:continue
		var p=Vector3(x,-.045,rng.randf_range(4.56,7.49))
		if Vector2(p.x-5.15,p.z-6.12).length()<.93 or absf(x-6.5)<.84 or (x>-.3 and x<3.7):continue
		put(["tree7","tree3","tree4","tree10"][i%4],x,p.z,rng.randf_range(.143,.42),p.y,rng.randf_range(0,TAU))
	preload("res://south_line.gd").build(self)
	preload("res://north_road.gd").build(self)
	daylight(false)
func lining(p,sz):
	# Recessed lower window reveals. Only the visible lining is segmented.
	var side=is_equal_approx(p.x,-3.933)
	var front=is_equal_approx(p.x,-1.31)
	var start=p.z-sz.z*.5 if side else p.x-sz.x*.5
	var end=p.z+sz.z*.5 if side else p.x+sz.x*.5
	var cuts=[start,end]
	if side:cuts=[start,-3.012,-1.001,1.,3.012,end]
	elif front:cuts=[start,-3.483,-1.887,end]
	for i in cuts.size()-1:
		var lo=cuts[i]
		var hi=cuts[i+1]
		var mid=(lo+hi)*.5
		var spans=[[.0,1.021],[2.127,2.58]] if i%2 else [[.0,1.311],[1.311,2.58]]
		for j in 2:
			var h=(spans[j][0]+spans[j][1])*.5
			var dy=spans[j][1]-spans[j][0]
			var at=Vector3(p.x,h,mid) if side else Vector3(mid,h,p.z)
			var size=Vector3(sz.x,dy,hi-lo) if side else Vector3(hi-lo,dy,sz.z)
			box(at,size,"638277" if j==0 else "c6beaa","oil" if j==0 else "plaster")
		if i%2==0:
			var at=Vector3(p.x,1.31,mid) if side else Vector3(mid,1.31,p.z)
			var size=Vector3(sz.x+.017,.069,hi-lo) if side else Vector3(hi-lo,.069,sz.z+.017)
			box(at,size,"443d32","wood")

func shop():
	var home=make_asset("home")
	add_child(home)
	for mesh in home.find_children("*","MeshInstance3D",true,false):
		if mesh.name.begins_with("houseStairs") or (mesh.name.begins_with("lowPHouse01") and mesh.mesh.get_aabb().size.x<2.):mesh.hide()
	for par in [[.077,-3.98,8.1,.12],[-3.933,0,.12,8],[4.069,0,.12,8],[-1.31,3.94,5.34,.121],[3.41,3.94,1.34,.121]]:
		var p=Vector3(par[0],1.29,par[1]);var sz=Vector3(par[2],2.58,par[3])
		var wall=collide(self,p,sz)
		wall.set_meta("impact_depth",.23);wall.set_meta("impact_offset",.079)
		lining(p,sz)
	box(Vector3(0,-.021,0),Vector3(8.13,.05,7.99),"8b806c","slip")
	box(Vector3(0,2.537,0),Vector3(8.12,.086,7.995),"a39983","plaster",true)
	for x in [1.334,2.76]:
		box(Vector3(x,1.14,3.998),Vector3(.079,2.34,.319),"52443a","steel")
	box(Vector3(2.049,2.294,4),Vector3(1.502,.095,.302),"514138","steel")
	hinge=StaticBody3D.new();add_child(hinge);hinge.position=Vector3(1.36,.009,4.042)
	hinge.set_meta("surface","wood")
	hinge.add_child(make_asset("leaf"))
	var cs=CollisionShape3D.new()
	cs.shape=BoxShape3D.new();cs.shape.size=Vector3(1.37,2.25,.096);hinge.add_child(cs);cs.position=Vector3(.685,1.13,0)
	for s in [-1,1]:
		box(Vector3(1.208,.946,s*.076),Vector3(.17,.041,.077),"aa9662","zinc",false,hinge)
	box(Vector3(2,2.857,4.145),Vector3(4.04,.706,.131),"55392c","steel")
	plaque("П Р О Д У К Т Ы",Vector3(2,2.874,4.221),.414)
	box(Vector3(3.61,1.715,4.059),Vector3(.57,.4,.092),"173849","steel")
	plaque("12",Vector3(3.61,1.74,4.109),.312)
	box(Vector3(3.604,1.124,4.126),Vector3(.375,.413,.216),"415862","steel")
	box(Vector3(3.604,1.223,4.244),Vector3(.264,.033,.025),"212325")
	box(Vector3(2,2.345,4.288),Vector3(.493,.116,.196),"ffcb83","",false,self,true)
	porch=light(Vector3(2.02,2.19,4.58),.93,3.62,"ffc283",true)
	put("Conditioner",-2.91,4.22,.55,2.48)
	put("book_case",-1.29,-3.53,1.75,0.,0.,true)
	put("file_cabinet_large_open",2.113,-3.382,.873,0.,0.,true)
	put("crt",2.08,-3.28,.526,.887,0.)
	put("couch_green",-3.04,.58,.896,0.,PI2,true)
	put("armchair_red",-2.31,2.634,1.03,0.,2.48,true)
	put("desk1_weathered",1.7,-.3,.84,0.,0.,false)
	collide(self,Vector3(1.7,.42,-.3),Vector3(2.08,.84,1.04))
	put("mug",.931,-.25,.119,.85)
	put("desk_phone",2.445,-.456,.095,.84)
	put("paper_stack",1.26,-.51,.029,.84)
	put("conference_chair",2.59,-1.31,1.047,0.,-.417,true)
	put("desk1_weathered",-1.27,-1.09,.84,0.,-.07,true)
	put("computer_monitor",-1.38,-1.14,.45,.845)
	put("computer_keyboard",-1.36,-.803,.039,.848)
	put("books",-1.98,-1.31,.28,.842)
	put("circular_desklamp",-.55,-1.35,.469,.845)
	put("water_cooler",3.49,2.616,1.427,0.,-PI2,true)
	put("wall_clock",.082,-3.819,.45,1.82)
	put("Box_wood",3.47,-2.72,.712,0.,.142,true)
	cupboard()
	well()
	dog=animal("Dog",Vector3(-4.04,.026,7.87),.734,"Idle",.28)
	crow=animal("Crow",Vector3(3.978,.03,6.32),.338,"Peck",-.64)
	critter=animal("Rat",Vector3(4.02,.026,4.65),.183,"Eat",1.73)
	for x in [-1.94,1.93]:
		box(Vector3(x,2.454,0),Vector3(.247,.109,1.28),"665d51","steel")
		box(Vector3(x,2.39,0),Vector3(.195,.029,1.16),"fff1be","",false,self,true)
		light(Vector3(x,2.246,0),1.42 if x>0 else .91,5.28,"ffe5bf" if x>0 else "d1d8d7",true)
	light(Vector3(-.55,1.26,-1.389),.87,1.95,"ffb16f")
	loft.build(self,home)
	windows.shop_light(self)
func slide(dt:float,player:Vector3):
	var next=move_toward(angle,1.69 if door_goal else 0.,dt*2.92)
	if angle==next:return true
	var q=Vector2(player.x-hinge.position.x,player.z-hinge.position.z)
	var end=Vector2(cos(next),-sin(next))*1.37
	if player.y<2.27 and q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2.ZERO,end))<.387:
		return false
	angle=next;hinge.rotation.y=angle
	return true
var gust_clock:=0.0
var gust_index:=0
func gust(dt:float,level:float,cover:float):
	gust_clock+=dt
	var length=lerpf(6.,11.,cover)
	var quiet=lerpf(19.,8.,cover)+float((gust_index*7)%9)
	if gust_clock>=length+quiet:
		gust_clock=0.
		gust_index+=1
	if gust_clock>=length:
		if wind.playing:wind.stop()
		return
	if not wind.playing:wind.play(fmod(gust_index*3.77,maxf(1.,wind.stream.get_length())))
	var fade=smoothstep(0.,1.7,gust_clock)*(1.-smoothstep(length-2.4,length,gust_clock))
	wind.volume_db=lerpf(-65.,level,fade)

func ambience():
	var music=preload("res://north_score.gd").playlist()
	if music:
		score=AudioStreamPlayer.new()
		score.bus=preload("res://north_options.gd").AUDIO.music
		score.volume_db=-22.
		score.stream=music
		add_child(score)
		score.play()
	var air=AudioStreamWAV.load_from_file("res://art/wind.wav")
	if air:
		air.loop_mode=AudioStreamWAV.LOOP_FORWARD
		air.loop_end=int(air.get_length()*air.mix_rate)
		wind=AudioStreamPlayer.new()
		wind.bus=preload("res://north_options.gd").AUDIO.air
		wind.volume_db=-16.
		wind.stream=air
		add_child(wind)
	step_sounds()

func step_sounds():
	for ground in ["Concrete","Wood","Dirt","Grass","Gravel","Stone","Metal","Stairs"]:
		sets[ground]=[]
		for name in DirAccess.get_files_at("res://art"):
			if not name.begins_with(ground) or not name.ends_with(".ogg"):continue
			var sample=AudioStreamOggVorbis.load_from_file("res://art/"+name)
			if sample:
				audio[name]=sample;sets[ground].append(sample)
	steps.setup(self,sets)

func stop_sounds(within:Node=null):
	# A queued 3D play can still enter the mixer after the last physics
	# step. Release the source AND its stream while the nodes are live.
	var branch=within if within else self
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in branch.find_children("*",kind,true,false):
			voice.stop()
			voice.stream=null

func _exit_tree():
	stop_sounds()

func cupboard():
	collide(self,Vector3(.342,.88,-3.44),Vector3(1.,1.76,.59))
	for x in [-.14,.824]:
		box(Vector3(x,.896,-3.445),Vector3(.056,1.79,.584),"7a5540","wood")
	box(Vector3(.342,.897,-3.731),Vector3(1.003,1.79,.053),"392c21","wood")
	for y in [.064,.506,.927,1.374,1.768]:
		box(Vector3(.342,y,-3.452),Vector3(1.,.05,.593),"95694c","wood")
	cabinet=Node3D.new()
	add_child(cabinet);cabinet.position=Vector3(.342,0,-3.097)
	box(Vector3(0,.899,0),Vector3(.955,1.726,.079),"745337","wood",false,cabinet)
	for y in [.446,1.346]:
		box(Vector3(.0,y,.048),Vector3(.783,.684,.024),"523c27","wood",false,cabinet)
		box(Vector3(.0,y,.067),Vector3(.719,.621,.02),"86684a","wood",false,cabinet)
	box(Vector3(.303,.894,.084),Vector3(.061,.209,.068),"edc692","steel",false,cabinet)
func well():
	var yard=preload("res://housing_chart.gd").WELL
	for point in [WELL,Vector3(yard.x,0.,yard.y)]:
		box(point+Vector3(.045,.027,0),Vector3(1.11,.056,.984),"867f70","concrete")
		var pump=make_asset("pump");add_child(pump);pump.position=point
		collide(self,point+Vector3(0,.55,0),Vector3(.304,1.1,.304)).set_meta("surface","metal")
		var lever=make_asset("lever");add_child(lever);lever.position=point+Vector3(-.224,1.127,0)
		var stream=box(point+Vector3(.264,.798,.246),Vector3(.013,.112,.014),"81c9e4")
		stream.hide()
		pumps.append({"point":point,"spot":point+(STAND-WELL),"lever":lever,"stream":stream})
	select_pump(pumps[0])

func nearby_pump(player:Vector3):
	for station in pumps:
		if player.distance_squared_to(station.spot)<1.65*1.65:return station
	return {}

func select_pump(station):
	# Bind the stream and the animation to the same pump until completion.
	handle=station.lever
	water=station.stream
	fill_spot=station.spot

func finish_fill():
	handle.rotation.x=0.;water.hide()
func animal(id,p,h,clip,rot):
	var ob=put("Animal_"+id,p.x,p.z,h,p.y,rot)
	var ap=ob.find_children("*","AnimationPlayer",true,false)[0]
	animals.append(ap);act(ap,clip)
	return ob
func act(ap,clip):
	for a in ap.get_animation_list():
		if a.to_lower().ends_with(clip.to_lower()):
			if ap.assigned_animation!=a:
				if clip not in ["Takeoff","Land"]:ap.get_animation(a).loop_mode=Animation.LOOP_LINEAR
				ap.play(a,.078 if clip in ["Land","Takeoff"] else .19)
			return
func life(dt,player):
	time+=dt
	shutter=move_toward(shutter,1. if cabinet_open else 0.,dt*2.25)
	cabinet.position.x=.342-.983*shutter
	if flight<0.:flight=minf(0.,flight+dt)
	elif player.distance_to(crow.position)<1.94 or flight>0.:
		flight+=dt
		var t=clampf(flight/7.7,0.,1.)
		var a=t*TAU
		act(animals[1],"Takeoff" if flight<.445 else "Land" if flight>=7.22 else "Glide" if t>.34 and t<.76 else "Fly")
		crow.position=Vector3(3.978+3.4*sin(a),.03+4.63*sin(t*PI),6.32+3.91*(1.-cos(a)))
		var aloft=smoothstep(.0,.39,minf(flight,7.7-flight))
		crow.rotation=Vector3(.31*cos(t*PI)*aloft,lerp_angle(-.64,atan2(-3.4*cos(a),-3.91*sin(a)),aloft),.22*sin(t*PI))
		if t>=1.:
			flight=-4.;crow.rotation=Vector3(0,-.64,0);act(animals[1],"Peck")
	if player.distance_to(dog.position)<9.:
		act(animals[0],"Alert")
		dog.rotation.y=lerp_angle(dog.rotation.y,atan2(dog.position.x-player.x,dog.position.z-player.z),minf(1.,dt*3))
	else:act(animals[0],"Idle")
func camera_filter(camera):
	post=preload("res://north_light.gd").fit(camera)
	post.material_override.set_shader_parameter("vapour",clouds.get_shader_parameter("cloudbank"))
	paint_sky()
