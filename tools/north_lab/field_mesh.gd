extends RefCounted
# Small, carried objects. Work in mm, convert once at the mesh boundary.
# The same UVs and relief follow the item from the ground to either hand.
const PAINT=0
const METAL=1
const HIDE=2
const WEB=3
const BARK=4
const GRAIN=5
const SAWN=6
const SKIN=7
const CUT=8
const GRILL=9
const MUSLIN=10
const GLASS=11
const WATER=12
const RX=13
const CARE=14
const MAKER=15
const WHITE="ffffff"
const INK="303537"
const OLD="8b6e45"
const PAPER="ebdbb5"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const ID=Transform3D.IDENTITY
var cloth:StandardMaterial3D
var chart:StandardMaterial3D
var geo:SurfaceTool
var node:Node3D
var stamp=ID
var page=false

func prepare(z):
	cloth=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.resource_name="Fieldwork"
	cloth.albedo_texture=z.materials.image("field_material")
	cloth.normal_texture=z.materials.image("field_material_nr")
	cloth.normal_enabled=true
	cloth.normal_scale=.69
	cloth.roughness_texture=cloth.normal_texture
	cloth.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	cloth.metallic_specular=.36
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	cloth.texture_repeat=false
	chart=StandardMaterial3D.new()
	chart.resource_name="InlandChart"
	chart.albedo_texture=z.materials.image("inland_chart")
	chart.roughness=.858
	chart.metallic_specular=.17
	chart.texture_filter=cloth.texture_filter
	chart.texture_repeat=false

func begin(paper=false):
	page=paper
	stamp=ID
	geo=SurfaceTool.new()
	geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	geo.set_material(chart if page else cloth)

func close_piece(tag):
	geo.index()
	geo.generate_tangents()
	var m=MeshInstance3D.new()
	m.name=tag
	m.mesh=geo.commit()
	m.mesh.resource_name=tag
	node.add_child(m);m.owner=node
	geo=null

func save(z,key):
	if geo:close_piece("Body")
	var packed=PackedScene.new()
	assert(node.get_child_count()>0)
	var err=packed.pack(node)
	assert(err==OK)
	z.cache[key]=packed
	node.free()

func corner(p,n,uv,ink,cell):
	geo.set_color(ink)
	geo.set_normal((stamp.basis*n).normalized())
	# A small gutter isolates relief and pigment at the mip levels seen
	# during play. Unwrap the landscape onto the full separate paper sheet.
	geo.set_uv(uv if page else (Vector2(cell%4,cell/4)+Vector2(.045,.045)+uv*.91)*.25)
	geo.add_vertex((stamp*p)*.001)

func facet(a,b,c,ta,tb,tc,out,ink,cell):
	var norm=(b-a).cross(c-a)
	if norm.length_squared()<.00000001:return
	norm=norm.normalized()
	var reverse=norm.dot(out)>0.
	if not reverse:norm=-norm
	corner(a,norm,ta,ink,cell)
	corner(c if reverse else b,norm,tc if reverse else tb,ink,cell)
	corner(b if reverse else c,norm,tb if reverse else tc,ink,cell)

func quad(a,b,c,d,out,col,cell,u0=.0,v0=.0,u1=1.,v1=1.):
	var ink=Color(col)
	var ta=Vector2(u0,v0)
	var tb=Vector2(u1,v0)
	var tc=Vector2(u1,v1)
	var td=Vector2(u0,v1)
	facet(a,b,c,ta,tb,tc,out,ink,cell)
	facet(a,c,d,ta,tc,td,out,ink,cell)

func plane(at,u,v,col,cell,sign_=1.):
	var a=at-u*.5-v*.5
	quad(a,a+u,a+u+v,a+v,v.cross(u)*sign_,col,cell)

func block(at,dims,col,cell=PAINT,axes=Basis.IDENTITY):
	var x=axes.x*dims.x
	var y=axes.y*dims.y
	var z=axes.z*dims.z
	for side in [-1.,1.]:
		plane(at+z*(side*.5),x*side,-y,col,cell)
		plane(at+x*(side*.5),-z*side,-y,col,cell)
		plane(at+y*(side*.5),x,z*side,col,cell)

func shaft(a,b,r,ink,cell=METAL,n=8,top=-1.):
	var t=stamp
	var length=a.distance_to(b)
	if length<.001:return
	var axis=(b-a)/length
	stamp=t*Transform3D(Basis(Quaternion(Y,axis)),a)
	var r1=top if top>=.01 else r
	lathe([[0.,r,r],[length,r1,r1]],n,ink,cell)
	stamp=t

# The ring profile holds height, radii, and optional horizontal offsets.
# End grain uses planar coordinates. Side UVs run continuously over rings.
func lathe(rows,n,ink,cell=PAINT,cap=-1,flare=.0,repeat=1,twist=.0,band=[]):
	var low=rows[0][0]
	var rise=float(rows[-1][0]-low)
	var last=[]
	var last_v=.0
	for j in rows.size():
		var row=rows[j]
		var centre=Vector3(row[3] if row.size()>3 else 0.,row[0],row[4] if row.size()>4 else 0.)
		var pts=[]
		var v=1.-(row[0]-low)/rise
		for i in n:
			var a=TAU*i/n
			var scale_=1.+flare*(.57*sin(3.*a+1.61)+.34*sin(5.*a+.29*j)+.09*cos(9.*a-.51))
			pts.append(centre+Vector3(row[1]*cos(a+twist)*scale_,0.,row[2]*sin(a+twist)*scale_))
		for i in n:
			var k=(i+1)%n
			if j>0:
				var u=float(i*repeat%n)/n
				var outward=(pts[i]+pts[k])*.5-centre
				if row[0]<rows[j-1][0]:outward=Y
				var u1=u+float(repeat)/n
				if cell in [RX,WATER]:
					# Looking towards the centre, azimuth increases right to left.
					u=1.-u;u1=1.-u1
				if not band.is_empty() and j==band[0]:
					quad(pts[i],pts[k],last[k],last[i],outward,band[1],band[2],u,.0,u1,1.)
				else:
					quad(pts[i],pts[k],last[k],last[i],outward,ink,cell,u,v,u1,last_v)
			if j==0 or j==rows.size()-1:
				var side=-1. if j==0 else 1.
				var start=Vector2(.5,.5)
				var m=pts[i]-centre
				var e=pts[k]-centre
				var uv=Vector2(.45/row[1],side*.45/row[2])
				facet(centre,pts[i],pts[k],start,start+Vector2(m.x,m.z)*uv,start+Vector2(e.x,e.z)*uv,Y*side,Color(WHITE if cap>=0 else ink),cap if cap>=0 else cell)
		last=pts
		last_v=v

# Soft corner on a pressed shell. Separate from the lid, clips and straps.
func casework(mid,extent,cut,col,cell):
	var w=extent.x*.5
	var h=extent.y*.5
	var d=extent.z*.5
	var f=minf(cut,.75*h)
	var previous=[]
	for j in 4:
		var bevel=f if j in [0,3] else 0.
		var a=w-bevel
		var b=d-bevel
		var rad=minf(cut,a*.43)
		var height=[-h,-h+f,h-f,h][j]
		var center=mid+Y*height
		var points=[]
		for p in [Vector2(-a+rad,-b),Vector2(a-rad,-b),Vector2(a,-b+rad),Vector2(a,b-rad),Vector2(a-rad,b),Vector2(-a+rad,b),Vector2(-a,b-rad),Vector2(-a,-b+rad)]:
			points.append(center+Vector3(p.x,0.,p.y))
		for i in 8:
			var k=(i+1)%8
			if j>0:quad(points[i],points[k],previous[k],previous[i],(points[i]+points[k])*.5-center,col,cell)
			if j in [0,3]:
				var start=Vector2(.5,.5)
				var scale_=Vector2(.5/w,.5/d)
				var s=points[i]-center
				var e=points[k]-center
				facet(center,points[i],points[k],start,start+Vector2(s.x,s.z)*scale_,start+Vector2(e.x,e.z)*scale_,Y*(-1. if j==0 else 1.),Color(col),cell)
		previous=points
