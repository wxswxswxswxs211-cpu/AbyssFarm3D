extends Node3D
const Kit=preload("res://scripts/art/north_kit.gd")
const Field=preload("res://scripts/world/world_scenes.gd")
var kit:=Kit.new()
var z:=FileAccess.get_file_as_bytes("res://data/north/relief.f32").to_float32_array()
var roads:=Field.new(self)
var noise:=RandomNumberGenerator.new()
var lines:Array=[]
var clusters:Dictionary={}
var cells:Dictionary={}
var active_cell:=Vector2i(-2,-2)
const CELL:=112.

func update_collision(p:Vector3):
	var focus:=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
	if focus==active_cell:return
	active_cell=focus
	for key in cells.keys():
		if maxi(absi(key.x-focus.x),absi(key.y-focus.y))>1:
			cells[key].queue_free()
			cells.erase(key)
	for i in range(-1,2):
		for j in range(-1,2):
			var key:=focus+Vector2i(i,j)
			if cells.has(key) or not clusters.has(key):continue
			var trunks:=StaticBody3D.new()
			for xf:Transform3D in clusters[key]:
				var size:=xf.basis.get_scale().y
				var collision:=CollisionShape3D.new()
				var capsule:=CapsuleShape3D.new()
				capsule.radius=size*.17
				capsule.height=size*7.
				collision.shape=capsule
				collision.position=xf.origin+Vector3.UP*size*3.5
				trunks.add_child(collision)
			cells[key]=trunks
			add_child(trunks)

func height(x:float,y:float)->float:
	var u:=clampf(x*.125,0.,511.9999)
	var v:=clampf(y*.125,0.,383.9999)
	var i:=floori(v)*513+floori(u)
	var t:=u-floorf(u)
	return lerpf(lerpf(z[i],z[i+1],t),lerpf(z[i+513],z[i+514],t),v-floorf(v))
func ground(x:float,y:float)->Vector3:
	return Vector3(x,height(x,y),y)
func camp_pos(i:int)->Vector3:
	var spot:Array=kit.db.spawn[i]
	return ground(spot[0]*4.,spot[1]*4.)

func build():
	# A level patch for the shelter, fading into the surrounding hillside.
	for i in kit.db.spawn.size():
		var c:=camp_pos(i)
		for row in range(int(c.z/8)-5,int(c.z/8)+6):
			for col in range(int(c.x/8)-5,int(c.x/8)+6):
				var d:=Vector2(col*8-c.x,row*8-c.z).length()
				var idx:=row*513+col
				z[idx]=lerpf(maxf(c.y,2.5),z[idx],smoothstep(21.,39.,d))
	var solid:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var hm:=HeightMapShape3D.new()
	hm.map_width=513
	hm.map_depth=385
	var samples:=z.duplicate()
	for i in samples.size(): samples[i]*=.125
	hm.map_data=samples
	cs.shape=hm
	solid.add_child(cs)
	solid.position=Vector3(2048,0,1536)
	solid.scale=Vector3.ONE*8.
	add_child(solid)
	noise.seed=917231
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 385:
		for i in 513:
			var p:=Vector3(i*8,z[j*513+i],j*8)
			var n:=Vector3(height(p.x-8,p.z)-height(p.x+8,p.z),16,height(p.x,p.z-8)-height(p.x,p.z+8)).normalized()
			var col:=Color("575837").lerp(Color("383d2d"),clampf(p.y*.01,0.,1.)).lerp(Color("77716a"),clampf((1.-n.y)*4.,0.,1.)).lerp(Color("dbdfd7"),smoothstep(214.,262.,p.y))
			st.set_color(col*noise.randf_range(.78,1.21))
			st.set_normal(n)
			st.add_vertex(p)
			if i>0 and j>0:
				var k:=j*513+i
				for idx in [k-514,k-513,k,k-514,k,k-1]:st.add_index(idx)
	var surface:=MeshInstance3D.new()
	surface.mesh=st.commit()
	surface.material_override=ArtKit.ground()
	ArtKit.set_snow(.53)
	add_child(surface)
	var water:=PlaneMesh.new()
	water.size=Vector2(4096,3072)
	var lake:=MeshInstance3D.new()
	lake.mesh=water
	lake.position=Vector3(2048,.01,1536)
	lake.material_override=ArtKit.flat(Color("415657"),.36)
	add_child(lake)
	for path in kit.db.roads+[kit.db.rail]:
		var rail:bool=path==kit.db.rail
		for i in range(1,path.size()):
			var a:=Vector2(path[i-1][0],path[i-1][1])*4.
			var b:=Vector2(path[i][0],path[i][1])*4.
			lines.append([a,b])
			var dir:=(b-a).normalized()
			var side:=Vector2(-dir.y,dir.x)
			var count:=ceili(a.distance_to(b)/4.)
			for j in count:
				var p:=a.lerp(b,float(j)/count)
				var q:=a.lerp(b,float(j+1)/count)
				var span:=side*(2.3 if rail else 4.6)
				var rise:=Vector3.UP*.085
				roads.quad_out("links","stone" if rail else "asphalt",ground(p.x-span.x,p.y-span.y)+rise,ground(q.x-span.x,q.y-span.y)+rise,ground(q.x+span.x,q.y+span.y)+rise,ground(p.x+span.x,p.y+span.y)+rise,Vector3.UP)
				if rail:
					for s:float in [-.79,.79]:
						roads.beam("links","metal",ground(p.x+s*side.x,p.y+s*side.y)+rise*1.7,ground(q.x+s*side.x,q.y+s*side.y)+rise*1.7,.093,4)
				elif j%3==0:roads.beam("links","road_line",ground(p.x,p.y)+rise*1.36,ground(q.x,q.y)+rise*1.36,.078,4)
	for site in kit.db.sites:
		var t:=kit.model("poi_"+site.id)
		t.name=site.id
		t.set_meta("loot",site.loot)
		t.set_meta("radiation",site.rad)
		var c:=ground(site.x*4+21,site.y*4+22)
		t.position=c
		add_child(t)
		if site.id in ["relay","farm","lake","base","sawmill","rail"]:continue
		for offset in [Vector2(-27,-26),Vector2(-29,29),Vector2(28,-30)]:
			var blocks:=Node3D.new()
			add_child(blocks)
			var b:=Field.new(blocks)
			var o:=ground(site.x*4+offset.x,site.y*4+offset.y)
			blocks.position=o
			b.panel_block("block",Vector3.ZERO,noise.randf_range(18,25),12,noise.randi_range(3,7),0.,true)
			b.commit()
	# Street facades, service lanes and enclosed courtyards on both sides of the central streets.
	for axis:int in [360,430,520]:
		var xs:Array=[323,405,494,568,610,687,793,849] if axis!=520 else [323,494,687,734,849]
		for i in range(1,xs.size()):
			var left:float=xs[i-1]*4.
			var right:float=xs[i]*4.
			var count:=floori((right-left-87.)/42.)
			for j in count:
				var x:=left+64.+j*42.
				for side:float in [-1.,1.]:
					if noise.randf()<.18:continue
					var y:=axis*4.+side*noise.randf_range(21.,31.)
					var p:=ground(x,y)
					if p.y<4.:continue
					var h:=noise.randi_range(2,6)*3.
					var width:=noise.randf_range(19,31)
					var wall:String=["panel","concrete","plaster_dirty","brick"][noise.randi()%4]
					roads.box("district",wall,p+Vector3.UP*(h*.5-1.),Vector3(width,h+2,14))
					roads.collider("district",p+Vector3.UP*(h*.5-1.),Vector3(width,h+2,14))
					roads.box("district","concrete_dark",p+Vector3.UP*h,Vector3(width+.38,.48,14.34))
					roads.box("district","concrete",p+Vector3(4,h+.84,1.),Vector3(5,1.65,3.6))
					for f in int(h/3):
						for sz:float in [-1.,1.]:
							for k in int(width/3.2):
								roads.box("district","glass_dark",p+Vector3(-width*.5+2+k*3.2,1.75+3*f,sz*7.03),Vector3(1.61,1.48,.09))
							roads.box("district","concrete_dark",p+Vector3(0,3*f,sz*7.05),Vector3(width,.15,.26))
					roads.box("district","asphalt",p-Vector3.UP*.13,Vector3(width+2,.35,17))
					if j%3==0:
						roads.box("district","asphalt",p-Vector3(0,.10,side*16.),Vector3(8,.31,18))
	roads.commit()
	# Clustered fir boughs and sparse understory. Shared geometry for each 112 m sector.
	var stand:=Node3D.new()
	var tree:=Field.new(stand)
	tree.cyl("fir","bark",Vector3.ZERO,.23,11,6,.035)
	for j in 11:
		var base:=Vector3.UP*(2.6+j*.81)
		for k in 8:
			var angle:=k*TAU/8.+j*1.28+noise.randf_range(-.19,.19)
			var v:=Vector3(cos(angle),-.28+j*.032,sin(angle))*(2.82-.24*j)*noise.randf_range(.64,1.13)
			var normal:=Vector3(-v.z,0,v.x)
			var tip:=base+v
			var spine:=base+Vector3.UP*.21
			for sign_dir:float in [-1.,1.]:
				var wing:=base+v*.51+normal*.25*sign_dir-Vector3.UP*.36
				tree.tri_out("fir","pine",spine,wing,tip,Vector3.UP)
				tree.tri_out("fir","pine",spine,wing,tip,Vector3.DOWN)
				var tail:=tip+normal*.15*sign_dir-Vector3.UP*noise.randf_range(.18,.58)
				tree.tri_out("fir","pine",spine.lerp(wing,.75),tail,spine.lerp(tip,.75),Vector3.UP)
				tree.tri_out("fir","pine",spine.lerp(wing,.75),tail,spine.lerp(tip,.75),Vector3.DOWN)
	for i in 14:
		var root:=Vector3(cos(i*1.4),0,sin(i*1.4))*noise.randf_range(.4,1.9)
		var tip:=root+Vector3(noise.randf_range(-.22,.22),noise.randf_range(.83,1.6),noise.randf_range(-.22,.22))
		tree.tri_out("fir","bark",root,root+Vector3(.09,0,.07),tip,Vector3.FORWARD)
	tree.commit()
	var total:=0
	for i in 89000:
		var x:=noise.randf()*4096
		var y:=noise.randf()*3072
		var h:=height(x,y)
		if (1220<x and x<3450 and (absf(y-1440)<48 or absf(y-1720)<48 or absf(y-2080)<48)) or h<.8 or h>226 or (h<38 and noise.randf()<.75):continue
		var blocked:=false
		var pos:=Vector2(x,y)
		for seg in lines:
			if Geometry2D.get_closest_point_to_segment(pos,seg[0],seg[1]).distance_squared_to(pos)<135.:
				blocked=true
				break
		if blocked:continue
		for site in kit.db.sites:
			if absf(site.x*4-x)<54 and absf(site.y*4-y)<54:
				blocked=true
				break
		for spot in kit.db.spawn:
			if pos.distance_squared_to(Vector2(spot[0],spot[1])*4.)<625.:
				blocked=true
				break
		if blocked:continue
		var cell:=Vector2i(floori(x/CELL),floori(y/CELL))
		if not clusters.has(cell):clusters[cell]=[]
		clusters[cell].append(Transform3D(Basis(Vector3.UP,x).scaled(Vector3.ONE*noise.randf_range(.58,1.65)),Vector3(x,h-.83,y)))
		total+=1
	for m in stand.find_children("*","MeshInstance3D",true,false):
		for locations in clusters.values():
			var inst:=MultiMeshInstance3D.new()
			var mm:=MultiMesh.new()
			mm.mesh=m.mesh
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.instance_count=locations.size()
			for i in locations.size():mm.set_instance_transform(i,locations[i])
			inst.multimesh=mm
			inst.material_override=m.material_override
			inst.visibility_range_end=490
			inst.visibility_range_end_margin=35
			inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(inst)
	stand.free()
	print("REGION ",total," trees, ",kit.db.sites.size()," landmarks")
