extends RefCounted
# Garland anchors use the silhouette of the same two living spruces in
# every season. Snow, shadow and wind come from the forest crown shader.
const X=Vector3.RIGHT
const Z=Vector3.BACK
const Y=Vector3.UP
const HEIGHT=12.2
var bulbs=[]
var lamps=[]
var crown
var bulb_total=0
var painted
var snow
var iron
var colors=[]
var wire
var full=false
var time=.0

func batch(host,transforms,material,shape,limit=156.):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=shape
	mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=material
	node.visibility_range_end=limit
	node.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

func lacquer(tone,level):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tone)
	m.metallic=.43;m.roughness=.314
	if level>.0:
		m.emission_enabled=true
		m.emission=Color(tone)
		m.emission_energy_multiplier=.0
		colors.append([m,level])
	return m

func radial(theta):
	return X*cos(theta)+Z*sin(theta)

func size_at(y):
	return .26+3.363*pow(clampf(1.-(y-2.51)/10.15,.0,1.),.739)

func drop(where,scale_,c):
	var pose=Transform3D(Basis.IDENTITY.scaled(Vector3(scale_,scale_*1.218,scale_)),where)
	bulbs[c].append(pose);bulb_total+=1

func star(host,center):
	var shape=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 8:
		var theta=j*TAU/8.
		var arm=Vector3(sin(theta),cos(theta),.0)
		var side=arm.cross(Z)
		var a=center+arm*(.91 if j%2==0 else .594)
		var b=center+arm*.253+side*.105
		var c=center+arm*.253-side*.105
		for k in [-1.,1.]:
			var tip=center+Z*.164*k
			for row in [[a,b,tip],[a,tip,c]]:
				if k<.0:row.reverse()
				for v in row:shape.add_vertex(v)
	shape.generate_normals()
	crown=MeshInstance3D.new()
	crown.mesh=shape.commit()
	crown.material_override=lacquer("ffdc93",2.94)
	crown.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(crown)

func cord(host,a,b,sag,n):
	var prev=a
	for i in range(1,n+1):
		var f=float(i)/n
		var q=a.lerp(b,f)-Y*(4.*sag*f*(1.-f))
		host.strut(prev,q,.018,wire)
		if i<n:
			host.strut(q,q-Y*.115,.039,wire)
			drop(q-Y*.15,.114,1 if i%5 else 0)
		prev=q

func make(g,host):
	var grove=g.region.grove
	var poses=[]
	for i in 2:
		var scale_=HEIGHT*(1.-i*.048)
		var frame=Basis(Y,i*1.156).scaled(Vector3(scale_*1.134,scale_,scale_*1.134))
		poses.append(Transform3D(frame,Y*(.19-.211*i)))
	grove.batch(host,grove.Kind.SPRUCE,poses,true)
	# Garlands wrap a deliberately low, broad pair of boughs. The
	# upright leader stays in the central fitting under the star.
	for name_ in ["Spruce","Fir"]:
		host.get_node(name_).set_instance_shader_parameter("trained_tree",1.)
	iron=g.zone.surf("3c332c","steel")
	painted=g.zone.surf("674341","wood")
	snow=g.zone.surf("d6dad6","snow")
	wire=g.zone.surf("302c26","steel")
	host.tube(Y*.223,2.416,.436,iron,true)
	host.tube(Y*.431,2.32,.103,g.zone.surf("867258","oil"))
	host.tube(Y*.49,2.239,.017,snow)
	for k in 28:
		var q=radial(k*TAU/28.)
		host.box(q*2.425+Y*.274,Vector3(.084,.563,.531),painted,"",-k*TAU/28.)
		host.box(q*2.411+Y*.564,Vector3(.276,.092,.573),iron,"",-k*TAU/28.)
		host.box(q*2.411+Y*.621,Vector3(.269,.029,.556),snow,"",-k*TAU/28.)
		if k%7==0:
			host.box(q*2.003+Y*.906,Vector3(.128,1.19,.132),wire)
			host.strut(q*2.+Y*1.428,Y*4.2,.04,iron)
	for i in 6:bulbs.append([])
	var prev=Vector3.ZERO
	for k in 295:
		var f=k/294.
		var a=f*TAU*7.946
		var y=1.978+f*10.115-.104*cos(a*6.)
		var angle=radial(a)
		var next=Y*y+angle*(size_at(y)+.065*sin(8.*a))
		if k:host.strut(prev,next,.023,wire)
		prev=next
		var bulb=next-Y*.074+angle*.06
		drop(bulb,.141 if k%3 else .1,[1,0,1,2,0,3,1,2][k%8])
		if k%5==1:
			var brass=k%3==1
			var ball=next-angle*.019-Y*.276
			host.strut(next,ball,.014,iron)
			drop(ball,.224 if brass else .212,4 if brass else 5)
			host.box(ball+Y*.139,Vector3(.061,.041,.061),iron)
	var posts=[]
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var mast=Vector3(sx*9.978,.0,sz*10.835)
			host.tube(mast+Y*2.845,.092,5.73,iron,true)
			host.tube(mast+Y*.412,.184,.849,painted)
			host.tube(mast+Y*5.547,.138,.075,painted)
			posts.append(mast+Y*5.561)
			cord(host,Y*9.804,mast+Y*5.561,1.517,18)
	for pair in [[0,1],[1,3],[3,2],[2,0]]:cord(host,posts[pair[0]],posts[pair[1]],1.26,24)
	for j in 6:
		var ball=SphereMesh.new()
		ball.radial_segments=6 if j<4 else 9;ball.rings=3
		var paint=lacquer(["ffb65f","ffedc6","ca3024","81b9ff","d5ae61","993b38"][j],[1.51,2.06,1.18,1.33,.0,.0][j])
		batch(host,bulbs[j],paint,ball,235. if j<4 else 107.)
	host.tube(Y*11.973,.039,1.77,iron)
	star(host,Y*12.954)
	for i in 4:
		var lt=OmniLight3D.new()
		lt.light_color=Color("ffcf87" if i%2 else "ffdca8")
		lt.omni_range=7.38;lt.omni_attenuation=.324;lt.light_specular=.278
		lt.position=radial(TAU*i*.25+.31)*(3.893 if i%2 else 3.211)+Y*(3.864 if i%2 else 7.246)
		lt.distance_fade_enabled=true;lt.distance_fade_begin=76.;lt.distance_fade_length=35.
		lt.light_energy=.0
		host.add_child(lt);lamps.append(lt)

func hour(active,sun,dt):
	full=active
	time+=dt
	var night=1.-smoothstep(.12,.73,sun)
	for i in colors.size():
		var target=colors[i][1]*(.93+.07*sin(time*1.594+i*2.32)) if full else .0
		colors[i][0].emission_energy_multiplier=target
	for light in lamps:light.light_energy=(.147+.396*night) if full else .0
