extends Node3D
# Two bounded draw calls for all active wall chips, sparks, snow and spray.
const LIMIT=108
const MOTES=33
const TONES={
	"metal":"f6be76","wood":"c69f72","earth":"796754","stone":"bab2a5",
	"snow":"e7eced","plaster":"d5cebb","water":"b3cbce","glass":"bde0eb",
	"textile":"8e897a"
}
var solid=MultiMesh.new()
var haze=MultiMesh.new()
var flecks=[]
var cloud=[]
var random=RandomNumberGenerator.new()
var last=""

func setup(g):
	name="SurfaceBurst"
	g.add_child(self)
	random.seed=38472
	for layer in [solid,haze]:
		var small=layer==solid
		var item=MultiMeshInstance3D.new()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		if small:
			layer.mesh=BoxMesh.new()
		else:
			layer.mesh=QuadMesh.new()
			mat.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
			mat.billboard_keep_scale=true
			var im=Image.create(48,48,false,Image.FORMAT_RGBA8)
			for i in 48:
				for j in 48:
					var r=Vector2(i-23.5,j-23.5).length()/23.
					im.set_pixel(i,j,Color(1.,1.,1.,pow(clampf(1.-r*r,0.,1.),3.)*random.randf_range(.48,1.)))
			im.generate_mipmaps()
			mat.albedo_texture=ImageTexture.create_from_image(im)
		layer.transform_format=MultiMesh.TRANSFORM_3D
		layer.use_colors=true
		layer.instance_count=LIMIT if small else MOTES
		layer.visible_instance_count=0
		item.multimesh=layer
		item.material_override=mat
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)

func clear():
	flecks.clear();cloud.clear()
	solid.visible_instance_count=0;haze.visible_instance_count=0
	last=""

func impact(point,normal,kind,profile,rear=false):
	if kind not in TONES or normal.length_squared()<.9:return
	last=kind
	var strength=clampf(preload("res://shot_response.gd").FORMS[profile][0]*6.5,.42,1.66)
	var liquid=kind=="water"
	var steel=kind=="metal"
	var size=8 if liquid else 6 if steel else 4
	var count=clampi(roundi(size*strength),2,15)
	var tangent=(Vector3.UP if absf(normal.y)<.87 else Vector3.RIGHT).slide(normal).normalized()
	var tone=Color(TONES[kind])
	# Keep batch bounds close to the camera on a 220 square km map.
	if flecks.is_empty() and cloud.is_empty():position=point
	for i in count:
		if flecks.size()>=LIMIT:flecks.pop_front()
		var ray=tangent.rotated(normal,random.randf_range(-PI,PI))
		var spark=steel and i%3!=2
		var rate=3.97 if spark else 2.83 if liquid else 1.69
		var v=(normal*random.randf_range(.41,1.36)+ray*random.randf_range(.19,1.1))*rate
		if rear:v*=1.31
		var width=random.randf_range(.0027,.0072)*(1. if not spark else .42)*sqrt(strength)
		var tint=tone.darkened(random.randf_range(0.,.27))
		if spark:tint=Color(3.47,1.16,.216,1.)
		var shape=Vector3(width,width*(4.8 if liquid else 3.3 if kind=="wood" else 1.),width*(15. if spark else 1.97))
		var ttl=random.randf_range(.054,.157) if spark else random.randf_range(.134,.309)
		var axes=Basis.looking_at(v.normalized(),ray)
		flecks.append([point-position+normal*.014,v,shape,tint,ttl,ttl,axes])
	if kind not in ["metal","glass","textile"]:
		for i in (4 if liquid else 3):
			if cloud.size()>=MOTES:cloud.pop_front()
			var along=tangent.rotated(normal,random.randf_range(-PI,PI))
			var vel=along*random.randf_range(.07,.56)+normal*(.64 if liquid else .34)+Vector3.UP*.13
			var span=Vector3.ONE*strength*random.randf_range(.139,.27)
			var ttl=random.randf_range(.18,.45)
			cloud.append([point-position+normal*.03,vel,span,tone,ttl,ttl,Basis.IDENTITY])

func animate(list,mesh,dt,plume):
	for i in range(list.size()-1,-1,-1):
		var mote=list[i]
		mote[4]-=dt
		if mote[4]<=0.:
			list.remove_at(i)
	for i in list.size():
		var mote=list[i]
		if not plume:mote[1].y-=9.81*dt
		mote[0]+=mote[1]*dt
		var alpha=clampf(mote[4]/mote[5],0.,1.)
		var color=mote[3];color.a=alpha*(.49 if plume else 1.)
		var extent=mote[2]*((1.97-alpha*1.63) if plume else (.38+.62*alpha))
		mesh.set_instance_transform(i,Transform3D(mote[6].scaled_local(extent),mote[0]))
		mesh.set_instance_color(i,color)
	mesh.visible_instance_count=list.size()

func tick(dt):
	if flecks or solid.visible_instance_count:animate(flecks,solid,dt,false)
	if cloud or haze.visible_instance_count:animate(cloud,haze,dt,true)
