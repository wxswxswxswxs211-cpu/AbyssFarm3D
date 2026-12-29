extends "res://cold_form.gd"
# A common local material frame for the stock ferrules, the moving
# assemblies, and the cheek. Grain and machining follow the object.
var blueing
var polished_finish
var polish_now=false
var angle_grain=false

func treat(zone):
	# All bench props in a district use the same five uploaded sheets.
	# Under the shader keep only a vertex-colour fallback. The old atlas
	# and the folded map had no visible role here.
	if zone.materials.has_meta(&"case_palette"):
		var palette=zone.materials.get_meta(&"case_palette")
		cloth=palette[0]
		blueing=palette[1]
		polished_finish=palette[2]
		return
	cloth=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.roughness=.59
	blueing=ShaderMaterial.new()
	blueing.shader=preload("res://burnished.gdshader")
	blueing.resource_name="CaseHardened"
	blueing.set_shader_parameter("field",zone.materials.image("armature_oil"))
	blueing.set_shader_parameter("honing",zone.materials.image("armature_lap"))
	blueing.set_shader_parameter("insignia",zone.materials.image("foundry_type"))
	blueing.set_shader_parameter("cartons",zone.materials.image("letterpress"))
	blueing.set_shader_parameter("stamps",zone.materials.image("rollmark"))
	polished_finish=blueing.duplicate()
	polished_finish.resource_name="LappedMetal"
	polished_finish.set_shader_parameter("polish",1.)
	zone.materials.set_meta(&"case_palette",[cloth,blueing,polished_finish])

func close_piece(tag):
	super.close_piece(tag)
	var part=node.get_child(-1)
	part.material_override=polished_finish if polish_now else blueing

func corner(p,n,_uv,ink,cell):
	var q=stamp*p
	var outward=(stamp.basis*n).normalized()
	var dominant=outward.abs().max_axis_index() if project<0 else project
	var coords=Vector2(q.y,q.z) if dominant==0 else Vector2(q.y,q.x) if dominant==2 else Vector2(q.x,q.z)
	if (cell==GRAIN or cell==CARE) and angle_grain:coords=coords.rotated(-1.17)
	geo.set_color(ink)
	geo.set_normal(outward)
	geo.set_uv(_uv if cell in [16,17,18] else coords*.001)
	geo.set_uv2(Vector2(cell,edge_value))
	geo.add_vertex(q*.001)

# Sweep octagonal flats through the narrowing and flared parts of a
# receiver. End bevels are independent of the large sloping sides.
func casing(rows,col,tile=METAL,dx=.0):
	var prev=[]
	var prior
	var wear=edge_value
	for i in rows.size():
		var row=rows[i]
		var a=row[2]*.5
		var b=row[3]*.5
		var k=clampf(row[4],.01,minf(a,b)-.02)
		var centre=Vector3(dx,row[0],row[1])
		var ring=[]
		for pair in [[-a+k,-b],[a-k,-b],[a,-b+k],[a,b-k],[a-k,b],[-a+k,b],[-a,b-k],[-a,-b+k]]:
			ring.append(centre+Vector3(pair[0],0.,pair[1]))
		for j in 8:
			var m=ring[j-1]
			var n=ring[j]
			if i:
				var outward=(m+n)*.5-centre
				edge_value=wear+(.34 if absf(centre.y-prior.y)<1.27 else .21 if j%2==0 and k<=3.2 else .04 if j%2==0 else 0.)
				var mean=(n-m).cross(prev[j-1]-m).normalized()
				if mean.dot(outward)<.0:mean=-mean
				var blend=.302 if j%2==0 and k<3.2 else .12 if j%2==0 else .031
				if absf(centre.y-prior.y)<1.27:blend*=.32
				var u=mean.lerp((m-centre).normalized(),blend).normalized()
				var v=mean.lerp((n-centre).normalized(),blend).normalized()
				smooth_panel(prev[j-1],prev[j],n,m,u,v,v,u,col,tile)
				edge_value=wear
			if i==0 or i==rows.size()-1:
				facet(m,n,centre,O2,U2,V2,Y if i else -Y,Color(col),tile)
		prev=ring
		prior=centre
	edge_value=wear

const O2=Vector2.ZERO
const U2=Vector2.RIGHT
const V2=Vector2.DOWN
func rail(y0,y1,z,w,d,cut,col,tile=METAL,dx=0.):
	var t=minf(.89,minf(absf(y1-y0)*.11,minf(w,d)*.091))
	var a=minf(y0,y1)
	var b=maxf(y0,y1)
	if t<.34:
		casing([[a,z,w,d,cut],[b,z,w,d,cut]],col,tile,dx)
	else:
		casing([[a,z,w-t*2.,d-t*2.,cut*.84],[a+t,z,w,d,cut],[b-t,z,w,d,cut],[b,z,w-t*2.,d-t*2.,cut*.84]],col,tile,dx)

func panel(profile,w,col,tile=METAL,dx=.0):
	cheek(profile,w,col,tile,dx,clampf(w*.086,.05,2.75))

# Triangulation also supports concave, sculpted grips. Inset the outer
# face along the angle bisector. Tiny and acute corners use a short bevel.
func cheek(profile,w,col,tile=METAL,dx=.0,lip=1.):
	var pts=PackedVector2Array()
	for v in profile:
		var a=Vector2(v[0],v[1])
		if pts.is_empty() or not pts[-1].is_equal_approx(a):pts.append(a)
	if Geometry2D.is_polygon_clockwise(pts):pts.reverse()
	var ends=[]
	var rim=[]
	var faces=Geometry2D.triangulate_polygon(pts)
	if faces.is_empty():
		super.panel(profile,w,col,tile,dx)
		return
	var old=edge_value
	var f=w*.5
	var depth=maxf(.02,f-minf(lip,f*.66))
	for i in pts.size():
		var v=pts[i]
		var before=v-pts[i-1]
		var after=pts[(i+1)%pts.size()]-v
		var inn=(before.normalized()+after.normalized()).rotated(PI*.5).normalized()
		var inset=minf(lip*1.94,minf(before.length(),after.length())*.39)
		var bevel=minf(inset,lip/maxf(.25,inn.dot(before.normalized().rotated(PI*.5))))
		var h=v+inn*bevel
		ends.append(Vector3(dx,h.x,h.y))
		rim.append(Vector3(dx,v.x,v.y))
	for i in pts.size():
		var a=rim[i-1]
		var b=rim[i]
		var normal=Vector3(0.,b.z-a.z,a.y-b.y).normalized()
		quad(a-X*depth,b-X*depth,b+X*depth,a+X*depth,normal,col,tile)
		edge_value=old+(.16 if lip>1.5 else .34)
		for s in [-1.,1.]:
			var axis=X*s
			var u=(normal+axis*.33).normalized()
			var v=(normal*.29+axis).normalized()
			smooth_panel(a+axis*depth,b+axis*depth,ends[i]+axis*f,ends[i-1]+axis*f,u,u,v,v,col,tile)
		edge_value=old
	for i in range(0,faces.size(),3):
		for side in [-X,X]:
			facet(ends[faces[i]]+side*f,ends[faces[i+1]]+side*f,ends[faces[i+2]]+side*f,O2,U2,V2,side,Color(col),tile)

func rimmed(at,axis,r,rim,col,inside,steps=12):
	var spin=Basis(Quaternion(Y,axis.normalized()))
	var prev=X
	var old=edge_value
	for j in range(1,steps+1):
		var q=X.rotated(Y,TAU*j/steps)
		edge_value=.17
		quad(at+spin*prev*r,at+spin*q*r,at+spin*q*(r-rim),at+spin*prev*(r-rim),axis,col,METAL)
		edge_value=old
		quad(at+spin*prev*(r-rim),at+spin*q*(r-rim),at+spin*q*(r-rim)-axis*rim,at+spin*prev*(r-rim)-axis*rim,-(spin*(q+prev)),inside,METAL)
		prev=q

func pin(at,side,r,col,turn=.0,slot=true):
	var dir=X*side
	shaft(at-dir*1.1,at+dir*.62,r+.52,VOID,METAL,10)
	shaft(at+dir*.61,at+dir*.86,r,col,METAL,10,r-.29)
	if slot:
		block(at+dir*.89,Vector3(.15,r*1.51,minf(1.,r*.239)),VOID,METAL,Basis(X,turn))

# Curved cast straps have a shorter radius on the inside.
func loop_bar(profile,width,thick,col,cell=METAL,dx=.0):
	var outer=[]
	var inner=[]
	for i in profile.size():
		var p0=profile[maxi(i-1,0)]
		var p1=profile[mini(i+1,profile.size()-1)]
		var norm=Vector2(p1[1]-p0[1],p0[0]-p1[0]).normalized()*(thick*.5)
		outer.append([profile[i][0]+norm.x,profile[i][1]+norm.y])
		inner.push_front([profile[i][0]-norm.x,profile[i][1]-norm.y])
	cheek(outer+inner,width,col,cell,dx,minf(.81,thick*.27))

func ring_sight(y,z,r,w,col):
	for side in [-1.,1.]:rimmed(Vector3(0,y+side*w*.5,z),Y*side,r,1.7,col,OX,16)
	for j in 16:
		var a=X.rotated(Y,j*TAU/16.)
		var b=X.rotated(Y,(j+1)*TAU/16.)
		var q=Vector3(0,y-w*.5,z)
		quad(q+a*r,q+b*r,q+b*r+Y*w,q+a*r+Y*w,a+b,col,METAL)
		var ri=r-1.7
		quad(q+a*ri,q+b*ri,q+b*ri+Y*w,q+a*ri+Y*w,-a-b,OX,METAL)

func mark(at,face,width,height,n,c):
	# The side with a positive X normal reads left to right when the
	# muzzle points right. Keep lettering in the local surface.
	var u=-Y*width*face
	var v=Z*height
	var a=at-(u+v)*.5
	quad(a,a+u,a+u+v,a+v,X*face,c,16,0.,n/24.,1.,(n+1)/24.)

func type_line(id,at,side,width,height,shade):
	var i=preload("res://tool_marks.gd").KEYS.find(id)
	if i<0:return
	var u=-Y*side*width
	var v=Z*height
	var a=at-(u+v)*.5
	var x=(i%2)*.5
	var y=float(i/2)/48.
	quad(a,a+u,a+u+v,a+v,X*side,shade,17,x,y,x+.5,y+1./48.)
