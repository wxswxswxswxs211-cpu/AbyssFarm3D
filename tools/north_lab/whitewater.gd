extends RefCounted

const P=preload("res://coast_plan.gd")
const B=preload("res://current_basin.gd")
const Rock=preload("res://wild_crags.gd")
const U=Vector3.UP
const ROOT=Vector3(B.AXIS,B.LOWER,B.LIP)
const HARD=Rect2(-3087.,-4307.,414.,1553.)
var trail=preload("res://ridge_walk.gd").new()
var root:Node3D
var curtain:MeshInstance3D
var spray:MeshInstance3D
var river=[]
var down:AudioStreamPlayer3D
var brook:AudioStreamPlayer3D
var seconds=.0
var last=Vector3(-1,-1,-1)
var faces=0
var range_db=-80.
var surface_tris=0
var stone_rng=RandomNumberGenerator.new()

# A reach can be visible before its distant 250 m terrain tile arrives.
# Sample the same two triangles regardless of which bank was approached.
var points={}
func ground(g,x,z):
	if g.region.cells.has(P.cell_at(x,z)) or B.RIDGE.BOUNDS.has_point(Vector2(x,z)):return g.region.ground_at(x,z)
	var base=Vector2i(floori(x*.1),floori(z*.1))
	var f=Vector2(x,z)*.1-Vector2(base)
	var index=base+(Vector2i.RIGHT if f.x>f.y else Vector2i.DOWN)
	return sample(base)*(1.-maxf(f.x,f.y))+sample(base+Vector2i.ONE)*minf(f.x,f.y)+sample(index)*absf(f.x-f.y)

func sample(k):
	if not points.has(k):points[k]=P.height(k.x*10.,k.y*10.)
	return points[k]

func direct_mesh(label,v,tex,tex2,indices,paint,tint=PackedColorArray(),offset=.0):
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_TEX_UV]=tex
	arr[Mesh.ARRAY_TEX_UV2]=tex2
	arr[Mesh.ARRAY_INDEX]=indices
	if not tint.is_empty():arr[Mesh.ARRAY_COLOR]=tint
	var n=PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.BACK if label=="Spill" else U)
	arr[Mesh.ARRAY_NORMAL]=n
	var mesh=MeshInstance3D.new()
	mesh.name=label
	mesh.mesh=ArrayMesh.new()
	mesh.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override=paint
	mesh.extra_cull_margin=offset
	root.add_child(mesh)
	return mesh

func stretch(g,top,bottom):
	# Each strip owns both end rows and is culled separately. Rendering
	# and physical water levels share the same samples at the 10 m seams.
	var vertices=PackedVector3Array()
	var tex=PackedVector2Array()
	var tex2=PackedVector2Array()
	var index=PackedInt32Array()
	var rows=roundi((bottom-top)/5.)
	const C=24
	for j in rows+1:
		var z=top+j*5.
		var center=B.center(z)
		var half=B.halfwidth(z)+14.
		var y=B.water(center,z)
		var force=clampf((B.level(z-9.)-B.level(z+9.))*.247,.0,1.)
		if absf(z-B.LIP)<36.:force=1.-smoothstep(.0,36.,absf(z-B.LIP))
		for i in C+1:
			var side=i*2./C-1.
			var x=center+half*side
			var floor_y=ground(g,x,z)
			vertices.append(Vector3(x,y,z)-ROOT)
			tex.append(Vector2(side,z))
			tex2.append(Vector2(maxf(.05,4.+y-floor_y),force))
			if i<C and j<rows:
				var a=i+j*(C+1)
				index.append_array(PackedInt32Array([a,a+1,a+C+2,a,a+C+2,a+C+1]))
	surface_tris+=index.size()/3
	river.append(direct_mesh("Reach"+str(river.size()),vertices,tex,tex2,index,g.region.ocean.material_override))

func cascades(g):
	var vertices=PackedVector3Array()
	var tex=PackedVector2Array()
	var tex2=PackedVector2Array()
	var index=PackedInt32Array()
	var rng=RandomNumberGenerator.new()
	rng.seed=28727
	for strip in 57: # two principal fans
		var base=strip<18
		var seed_x=(strip-8.5)*1.864 if base else rng.randf_range(-15.65,15.65)
		if seed_x>1. and seed_x<7.67:
			seed_x+=6.66 if seed_x>4. else -5.29
		var radius=1.163 if base else rng.randf_range(.162,1.062)
		var landing=(15.87+2.34*sin(seed_x*.34) if base else rng.randf_range(17.93,29.4))
		if seed_x>6.:landing*=.80
		var spread=rng.randf_range(-2.421,2.488)+seed_x*(.071 if base else .231)
		var bow=rng.randf_range(-1.6,1.74)
		var depth=0. if base else rng.randf_range(.45,.94)
		var seq=vertices.size()
		for j in 26:
			var t=j/25.
			var x=seed_x+t*(spread+bow*sin(t*PI))+t*t*(.767*sin(18.27*t+seed_x)+.437*cos(t*6.33+seed_x))
			var reach=t*(landing+.817*sin(seed_x*2.8))
			var y=100.036-t*t*103.
			for side in 2:
				var across=(side*2.-1.)*radius*(1.+t*(.49 if base else 1.28))
				vertices.append(Vector3(x+across,y,reach+.3*t*cos(seed_x+across)*sin(t*3.54)))
				tex.append(Vector2(seed_x+across+strip*.27,t))
				tex2.append(Vector2(side,depth))
			if j<25:
				var a=seq+2*j
				index.append_array(PackedInt32Array([a,a+1,a+3,a,a+3,a+2]))
	faces=index.size()/3
	curtain=direct_mesh("Spill",vertices,tex,tex2,index,paint(g,"cataract"),PackedColorArray(),4.)
	# Mist rises from the pool. No continuously simulating particle nodes.
	vertices.clear();tex.clear();tex2.clear();index.clear()
	var colors=PackedColorArray()
	for i in 156:
		var a=vertices.size()
		var pos=Vector3(rng.randf_range(-18.,18.),rng.randf_range(-2.5,.0),rng.randf_range(12.,26.))
		var seed_=Vector2(rng.randf(),rng.randf_range(5.,18.))
		if i>=107:
			# Fine blown spray follows the outside fringes of the fall.
			var phase=rng.randf_range(.28,.96)
			var edge=1. if i%2 else -1.
			pos=Vector3(edge*(15.+phase*rng.randf_range(.5,5.6)),100.12-100.*phase*phase,phase*rng.randf_range(18.,26.))
			seed_.x+=1.;seed_.y*=.67
		var motion=Color(rng.randf(),rng.randf_range(.38,1.),rng.randf_range(.246,.911),rng.randf_range(.47,.99))
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			vertices.append(pos);tex.append(corner);tex2.append(seed_);colors.append(motion)
		index.append_array(PackedInt32Array([a,a+1,a+2,a,a+2,a+3]))
	spray=direct_mesh("Spindrift",vertices,tex,tex2,index,paint(g,"spray_lace"),colors,47.)
	spray.material_override.render_priority=3
	spray.visibility_range_end=420.
	spray.visibility_range_end_margin=40.

func paint(g,id):
	var item=ShaderMaterial.new()
	item.shader=Shader.new()
	item.shader.code=FileAccess.get_file_as_string("res://"+id+".gdshader")
	item.set_shader_parameter("broken",g.terrain.field.maps.catchment)
	return item

func rand_(a,b):
	return stone_rng.randf_range(a,b)

func stone(g):
	var mass=Rock.new()
	mass.start(g,root,"Shale",731)
	stone_rng.seed=869571
	# Shallow fans of broken slate only at the foot of the falls. The
	# actual headwall, side ridges and the split sill are continuous terrain.
	for side in [-1.,1.]:
		for j in 29:
			var x=side*rand_(15.,36.)
			var z=rand_(13.,39.)*.56+(absf(x)-11.)*rand_(.31,1.49)
			var h=ground(g,B.AXIS+x,B.LIP+z)-B.LOWER
			if h>3.15:continue
			var r=rand_(1.22,5.4)
			mass.rock(Vector3(x,h-.21,z),Vector3(r,r*rand_(.26,.74),r*rand_(.64,1.57)),Vector3(.118,x*.11,side*.159),r>1.58)
	mass.end()

# Keep shallow gravel entries at the two fishing bends. Don't let a
# new outcrop upstream relocate a boulder into a clear wading spot.
static func water_access(x,z):
	var spot=Vector2(x,z)
	return spot.distance_squared_to(Vector2(-2820.87,-3486.91))<62. or spot.distance_squared_to(Vector2(-2888.8,-2896.))<81.

func banks(g):
	var cliff=Rock.new()
	cliff.start(g,root,"RiverStack",173)
	var trees=[]
	var scrub=[]
	for s in [-1.,1.]:
		for i in 17:
			var z=B.LIP+184.+i*22.+rand_(-7.,7.)
			var x=B.center(z)+s*(B.halfwidth(z)+rand_(24.,48.))
			var p=Vector3(x,ground(g,x,z),z)
			var tall=rand_(3.,7.)
			cliff.rock(p-ROOT-U*tall*.47,Vector3(rand_(6.,11.),tall,rand_(9.,16.)),Vector3(.124,.165,s*.22))
		for i in 654:
			var z=B.LIP+rand_(-63.,264.) if i<240 else rand_(B.SOURCE,B.MOUTH)
			var x=B.center(z)+s*(B.halfwidth(z)+rand_(7.71,87.))
			if B.RIDGE.reserve(x,z) or Vector2(x,z).distance_to(B.VIEW)<15.:continue
			if s>0. and z>B.LIP and z<B.LIP+88. and x-B.AXIS<61.:continue
			var h=ground(g,x,z)
			if absf(h-ground(g,x+1.,z))>.676 or absf(h-ground(g,x,z-1.))>.78:continue
			var p=Vector3(x,h,z)-ROOT
			var scale_=rand_(7.6,17.6)
			var f=rand_(0.,6.28)
			g.region.grove.add_pose(trees,p-U*.048*scale_,f,scale_)
			g.region.grove.add_pose(scrub,p-U*.16,f+.42,rand_(.81,2.4))
		for i in 77:
			# Thin interruptions and broader gravel points at the water edge.
			var z=rand_(B.LIP+91.,B.LIP+594.)
			var x=B.center(z)+s*(B.halfwidth(z)+rand_(.61,5.92))
			var at=Vector3(x,ground(g,x,z),z)-ROOT
			var size=rand_(.58,2.38)
			if water_access(x,z):continue
			cliff.rock(at-U*.19,Vector3(size,rand_(.33,.72)*size,rand_(.71,1.22)*size),Vector3(rand_(.0,.29),x*.69,.213),size>.68)
			if i%3==0:
				g.region.grove.add_pose(scrub,Vector3(x+s*2.88,ground(g,x+s*2.88,z)-.084,z)-ROOT,z,.43*size)
		for i in 103:
			var z=rand_(B.LIP+91.,B.MOUTH-37.)
			var x=B.center(z)+s*(B.halfwidth(z)+rand_(-5.1,6.4))
			var at=Vector3(x,ground(g,x,z),z)-ROOT
			var size=rand_(.266,1.412)
			if water_access(x,z):continue
			cliff.rock(at,Vector3(size,rand_(.43,1.1)*size,rand_(.66,1.51)*size),Vector3(rand_(0.,.6),rand_(-1.,1.),.22),size>.87)
	cliff.end()
	Rock.grove(g,root,trees)
	g.region.grove.batch(root,g.region.grove.Kind.SCRUB,scrub,true)

func looping(id,radius,unit):
	var s=AudioStreamPlayer3D.new()
	s.name="Voice_"+id
	s.bus=preload("res://north_options.gd").AUDIO.air
	s.max_distance=radius;s.unit_size=unit;s.volume_db=-71.;s.max_db=-11.
	s.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	s.stream=AudioStreamOggVorbis.load_from_file("res://sfx/call."+id+".1.ogg")
	s.stream.loop=true
	root.add_child(s)
	return s

func stream(g,p:Vector2):
	if not HARD.grow(1070.).has_point(p):
		if root:
			hush()
			root.free();root=null
			river.clear();last=Vector3(-1,-1,-1)
		return
	if root or not HARD.grow(990.).has_point(p):return
	root=Node3D.new()
	root.name="TinesRiver"
	g.zone.add_child(root);root.position=ROOT
	seconds=0.;surface_tris=0
	stretch(g,B.SOURCE-10.,B.LIP)
	for i in range(int(B.TOE),int(B.MOUTH),160):
		stretch(g,float(i),minf(i+160.,B.MOUTH+10.))
	cascades(g)
	stone(g)
	banks(g)
	trail.build_path(g,root)
	points.clear()
	down=looping("falls",432.,89.)
	down.global_position=B.SOUND
	brook=looping("stream",58.,9.)
	tick(g,.01)

func hush():
	if not root:return
	for s in [down,brook]:
		if is_instance_valid(s):
			s.stop();s.volume_db=-71.

func volume(s,db,dt):
	if db< -67.:
		if s.playing:s.stop()
		s.volume_db=-71.
		return
	if s.stream and not s.playing:s.play()
	s.volume_db=move_toward(s.volume_db,db,dt*66.)

func tick(g,dt):
	if not root:return
	seconds+=dt
	var sun=g.zone.shift
	var l=Vector3(sun.daylight,sun.overcast,sun.ice)
	for effect in [curtain,spray]:
		var m=effect.material_override
		if last!=l:m.set_shader_parameter("light",l)
		m.set_shader_parameter("seconds",seconds)
	last=l
	var p=g.pawn.position
	var dz=clampf(p.z,B.SOURCE,B.MOUTH)
	var x=B.center(dz)
	var b=B.halfwidth(dz)-1.71
	var edge=Vector3(clampf(p.x,x-b,x+b),B.level(dz)+.19,dz)
	brook.global_position=edge
	var house=10. if g.motor.seat>=0 else .0
	var far=p.distance_to(B.SOUND)
	var near_=p.distance_to(edge)
	range_db=-14.-house-smoothstep(163.,416.,far)*55.
	volume(down,range_db,dt)
	volume(brook,-18.6-house-57.*smoothstep(24.,53.,near_)-10.*(1.-smoothstep(15.,120.,far)),dt)
