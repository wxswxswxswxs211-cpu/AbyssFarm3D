extends "res://cold_form.gd"
# Local +Y runs from the heel towards the tip. Tool steel, leather and
# lacquer share the physical scale of the arsenal, in metres at runtime.
const Cast=preload("res://case_horizon.gd")
const HONE=7
const EDGE=8
const OXIDE=9
const TIRE=10
const PLATE=12
const DULL=13
const CORD=14
const GOLD=15
const SILVER="c8c8c4"
const BLADE="b0b7ba"
const BRIGHT="e4e6e2"
const CHALK="ead8b6"
const EBONY="232528"
const LACQUER="692820"
const OIL="4a3529"
const NAVY="384047"
const SADDLE="815137"
const ANCHOR="916631"
var pigment
var span=160.
var centre=Vector3.ZERO
func mount(z,fallback):
	cloth=fallback
	if z.materials.has_meta(&"tools_dye"):
		pigment=z.materials.get_meta(&"tools_dye")
		return
	var guild=preload("res://forge_form.gd").new()
	guild.treat(z)
	pigment=ShaderMaterial.new()
	pigment.shader=preload("res://worktop.gdshader")
	pigment.resource_name="Tempered"
	for key in ["field","honing"]:
		pigment.set_shader_parameter(key,guild.blueing.get_shader_parameter(key))
	pigment.set_shader_parameter("dies",z.materials.image("hallmarks"))
	z.materials.set_meta(&"tools_dye",pigment)

func start(length_,pivot=null):
	node=Node3D.new()
	span=length_*1.075
	centre=Y*length_*.5 if pivot==null else pivot
	edge_value=.0
	project=-1
	begin()

func finish(z,key,bake=true):
	close_piece("Body")
	node.get_child(-1).material_override=pigment
	if bake and Cast.apply(key,node):
		# Bias by size. A lighter occupies the same pixels as a long tool
		# at a fraction of its distance. Keep contact views on the original.
		node.get_child(-1).lod_bias=clampf(span*.00354,.37,1.29)
	save(z,key)

func corner(p,n,uv,ink,cell):
	var q=stamp*p
	var outward=(stamp.basis*n).normalized()
	var axis=outward.abs().max_axis_index() if project<0 else project
	var r=q-centre
	var coords=Vector2(r.y,r.z) if axis==0 else Vector2(r.y,r.x) if axis==2 else Vector2(r.x,r.z)
	geo.set_color(ink)
	geo.set_normal(outward)
	geo.set_uv(uv if cell>=16 else coords/span+Vector2(.5,.5))
	geo.set_uv2(Vector2(cell+.25*axis,edge_value))
	geo.add_vertex(q*.001)

func punch(at,u,v,n,col,ink=false):
	var a=at-u*.5-v*.5
	var from=Vector2((n%2+.004)/2.,(n/2+.012)/12.)
	var to=from+Vector2(.992/2.,.976/12.)
	quad(a,a+u,a+u+v,a+v,v.cross(u),col,17 if ink else 16,from.x,from.y,to.x,to.y)

# Swept grip and turned profiles, with independent width and rake at
# each station. Rows are [y, left, right, rear, front, dye?, finish?].
func grip(rows,col,tile=GRAIN,exponent=.72,count=16):
	# Transpose the stockmaker's cross sections and restore the stamp.
	var old=stamp
	stamp=stamp*Transform3D(Basis(Z,X,Y),O)
	var shaped=[]
	for row in rows:
		assert(absf(row[3]+row[4])<.001)
		shaped.append([row[0],row[1],row[2],row[4]-row[3],row[5] if row.size()>5 else col,row[6] if row.size()>6 else tile])
	palm(shaped,col,tile,exponent,count)
	stamp=old

# A two-sided rolled sheet. The band may flare up or turn back inside
# itself. Smooth radial normals stay sharp at each shoulder.
func roll(o,axis,rows,n=16,material=METAL):
	var frame=Basis(Quaternion(Y,axis))
	var before=[]
	var last_edge=edge_value
	for row in rows:
		if not before.is_empty():
			var a=o+axis*before[0]
			var b=o+axis*row[0]
			var h=row[0]-before[0]
			var run=before[1]-row[1]
			var tile=row[3] if row.size()>3 else material
			edge_value=row[4] if row.size()>4 else last_edge
			var u=frame.x
			for j in range(1,n+1):
				var v=frame*X.rotated(Y,j*TAU/n)
				if before[1]==.0:
					facet(a,b+u*row[1],b+v*row[1],O3,U3,V3,-axis,Color(row[2]),tile)
				elif row[1]==.0:
					facet(a+u*before[1],a+v*before[1],b,O3,U3,V3,axis,Color(row[2]),tile)
				else:
					var tu=(u*h+axis*run).normalized()
					var tv=(v*h+axis*run).normalized()
					smooth_panel(a+u*before[1],a+v*before[1],b+v*row[1],b+u*row[1],tu,tv,tv,tu,row[2],tile)
				u=v
		before=row
	edge_value=last_edge

# A contoured ferrule or stamped sheet. A narrow chamfer makes the
# edge catch daylight without rounding the two large planar faces.
func sheet(coords,rear,front,col,tile=METAL,lip=.0,bevel=""):
	var outline=PackedVector2Array()
	for pair in coords:outline.append(Vector2(pair[0],pair[1]))
	if Geometry2D.is_polygon_clockwise(outline):outline.reverse()
	var inside=PackedVector2Array()
	var b=minf(lip,(front-rear)*.466)
	var saved=edge_value
	for i in outline.size():
		var a=outline[i]
		var m=(a-outline[i-1]).normalized()
		var k=(outline[(i+1)%outline.size()]-a).normalized()
		var d=(m+k).normalized()
		var dv=Vector2(-d.y,d.x)/maxf(.55,d.dot(k))
		inside.append(a+dv*b)
	for i in outline.size():
		var p=outline[i-1]
		var q=outline[i]
		var u=Vector3(p.x,p.y,rear+b)
		var v=Vector3(q.x,q.y,rear+b)
		var h=Z*(front-rear-b*2.)
		var out=Vector3(q.y-p.y,p.x-q.x,0.).normalized()
		quad(u,v,v+h,u+h,out,col,tile)
		if b>.0:
			edge_value=.195
			var c=Vector3(inside[i-1].x,inside[i-1].y,rear)
			var d=Vector3(inside[i].x,inside[i].y,rear)
			var cap=Z*(front-rear)
			quad(c,d,v,u,out-Z,bevel if bevel else col,GOLD if bevel else tile)
			quad(c+cap,d+cap,v+h,u+h,out+Z,bevel if bevel else col,GOLD if bevel else tile)
			edge_value=saved
	var idx=Geometry2D.triangulate_polygon(inside)
	assert(idx.size()>0,str(outline))
	for i in range(0,idx.size(),3):
		var a=inside[idx[i]];var c=inside[idx[i+1]];var d=inside[idx[i+2]]
		for s in [-1.,1.]:
			var at=front if s>.0 else rear
			facet(Vector3(a.x,a.y,at),Vector3(c.x,c.y,at),Vector3(d.x,d.y,at),O3,U3,V3,Z*s,Color(col),tile)

func round_box(p,dims,radius,col,tile,lip=.28,n=3,bevel=""):
	var paths=[]
	var w=dims.x*.5
	var h=dims.y*.5
	var r=minf(radius,minf(w,h)*.77)
	lip=minf(lip,r*.58)
	# Very small stamps get a broader bevel and fewer minuscule slivers.
	n=mini(n,1 if r-lip<.49 else 2 if r-lip<1.01 else 5)
	for i in 4:
		var c=Vector2(w-r if i in [0,3] else r-w,h-r if i<2 else r-h)
		for j in n+1:
			var a=c+Vector2.from_angle((i+j/float(n))*PI*.5)*r
			paths.append([p.x+a.x,p.y+a.y])
	sheet(paths,p.z-dims.z*.5,p.z+dims.z*.5,col,tile,lip,bevel)

func screw(p,axis,r,hue=SILVER,twist=.4,slot=true,steps=10):
	var f=Basis(Quaternion(Z,axis))*Basis(Z,twist)
	roll(p,axis,[[-r*.34,r],[.0,r,hue],[r*.168,r*.834,hue,METAL,.23],[r*.168,.0,hue]],steps)
	if slot:plane(p+axis*(r*.168+.042),f.x*r*1.423,-f.y*r*.181,VOID,OXIDE)

# A ring with a real open centre, even when viewed obliquely.
func bezel(center,radius,inside,gauge,paint,tile,steps=20):
	var p=Vector3.ZERO
	var q=Vector3.ZERO
	var pts=[]
	var c=Vector3.ZERO
	for j in steps:
		var a=TAU*j/steps
		p=Vector3(cos(a)*radius.x,sin(a)*radius.y,0.)
		q=Vector3(cos(a)*inside.x,sin(a)*inside.y,0.)
		var dz=Z*gauge
		var k=(p-q)*.24
		pts.append([p-dz*.51,p+dz*.51,p-k+dz,q+k+dz,q+dz*.51,q-dz*.51,q+k-dz,p-k-dz])
	for i in steps:
		var prev=pts[i-1]
		var next=pts[i]
		c=(prev[0]+prev[4]+next[0]+next[4])*.25
		c.z=.0
		for j in 8:
			var out=(prev[j-1]+next[j-1]+prev[j]+next[j])*.25-c
			quad(center+prev[j-1],center+prev[j],center+next[j],center+next[j-1],out,paint,tile)

func marker(at,name_):
	var mark=Marker3D.new()
	mark.name=name_
	node.add_child(mark)
	mark.position=at*.001
	mark.owner=node
