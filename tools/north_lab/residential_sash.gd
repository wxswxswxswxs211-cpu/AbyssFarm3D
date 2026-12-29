extends RefCounted
# Re-cut the openings in the supplied residential kit once when it enters
# the district cache. The original two triangles remain the skyline LOD.
# All three distances share one opaque material and one building draw.
const RECESS=.143
const FINE=.046
const COARSE=.163
const JAMB=-1.
const SILL=-2.
const PAINT=-3.
const DRIP=-4.
var points:PackedVector3Array
var axes:PackedVector3Array
var texels:PackedVector2Array
var close=PackedInt32Array()
var street=PackedInt32Array()
var left:Vector3
var across:Vector3
var face:Vector3
var width:float
var height:float
var apertures=0

func at(u:float,v:float,z:float)->Vector3:
	return left+across*u+Vector3.UP*v+face*z

# UV.x outside the atlas is a profile material. UV.y holds cavity shade.
func side(a:Vector3,b:Vector3,c:Vector3,d:Vector3,stock:float,base:float=1.,tip:float=1.,both=false):
	var start=points.size()
	points.append(a);points.append(b);points.append(c);points.append(d)
	var normal=(c-a).cross(b-a).normalized()
	for i in 4:axes.append(normal)
	texels.append(Vector2(stock,base));texels.append(Vector2(stock,base))
	texels.append(Vector2(stock,tip));texels.append(Vector2(stock,tip))
	var quad=PackedInt32Array([start,start+1,start+2,start,start+2,start+3])
	close.append_array(quad)
	if both:street.append_array(quad)

# Front of a thin projecting wooden rail and its two exposed returns.
func rail(begin:Vector3,end:Vector3,half:Vector3,depth:float):
	var inset=face*depth
	side(begin-half+inset,end-half+inset,end+half+inset,begin+half+inset,PAINT,1.12,.86)
	for h in [-half,half]:
		side(begin+h,end+h,end+h+inset,begin+h+inset,PAINT,.37,.77)

func aperture(lo:Vector3,hi:Vector3,normal:Vector3):
	apertures+=1
	face=normal
	across=Vector3.UP.cross(face)
	width=absf((hi-lo).dot(across))
	height=hi.y-lo.y
	left=(lo+hi)*.5-across*(width*.5)-Vector3.UP*(height*.5)
	var front=[at(0.,0.,0.),at(width,0.,0.),at(width,height,0.),at(0.,height,0.)]
	var back=[at(0.,0.,-RECESS),at(width,0.,-RECESS),at(width,height,-RECESS),at(0.,height,-RECESS)]
	var lip=.046
	var ridge=-RECESS+.029
	var rabbet=[at(lip,lip,ridge),at(width-lip,lip,ridge),at(width-lip,height-lip,ridge),at(lip,height-lip,ridge)]
	for i in 4:
		var j=(i+1)%4
		side(front[i],front[j],back[j],back[i],JAMB,.93,.39,true)
		side(back[i],back[j],rabbet[j],rabbet[i],PAINT,.43,1.06)
		if i!=0:side(rabbet[i],rabbet[j],rabbet[j]-face*.029,rabbet[i]-face*.029,PAINT,.62,.36)
	# One-piece weathering sill with a slight outward fall, a drip lip
	# and two end caps. Never overlap the underside of the aperture.
	var a=at(-.105,-.007,.0)
	var b=at(width+.105,-.007,.0)
	var c=b+face*.152-Vector3.UP*.019
	var d=a+face*.152-Vector3.UP*.019
	var drop=Vector3.DOWN*.084
	side(a,b,c,d,SILL,.82,1.14,true)
	side(d,c,c+drop,d+drop,SILL,.97,.69,true)
	side(a+drop,b+drop,c+drop,d+drop,SILL,.39,.5,true)
	side(a,d,d+drop,a+drop,SILL,.925,.59,true)
	side(b,c,c+drop,b+drop,SILL,.925,.59,true)
	side(d+drop+Vector3.UP*.009,c+drop+Vector3.UP*.009,c+drop+face*.008,d+drop+face*.008,DRIP)
	# Symmetric with the painted bars at distance, also on reversed UVs.
	var x=.5*width
	var y=height-.542
	rail(at(x,.025,-RECESS),at(x,height-.025,-RECESS),across*.024,.036)
	rail(at(.025,y,-RECESS),at(width-.025,y,-RECESS),Vector3.UP*.023,.039)

func fit(mesh:Mesh)->Mesh:
	var slots=mesh.surface_get_arrays(0)
	points=slots[Mesh.ARRAY_VERTEX]
	axes=slots[Mesh.ARRAY_NORMAL]
	texels=slots[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=slots[Mesh.ARRAY_INDEX]
	if indices.is_empty():indices=PackedInt32Array(range(points.size()))
	var shifted={}
	var windows={}
	for i in range(0,indices.size(),3):
		var tri=indices.slice(i,i+3)
		var a=texels[tri[0]]*1024.
		var b=texels[tri[1]]*1024.
		var c=texels[tri[2]]*1024.
		var uv=a.min(b).min(c)
		var end=a.max(b).max(c)
		if minf(absf(uv.x-129.),absf(uv.x-401.))>2. or absf(uv.y-130.)>3. or absf(end.y-248.)>3.:
			close.append_array(tri)
			street.append_array(tri)
			continue
		var normal=axes[tri[0]].round()
		var lo=points[tri[0]].min(points[tri[1]]).min(points[tri[2]])
		var hi=points[tri[0]].max(points[tri[1]]).max(points[tri[2]])
		var key=Vector3i(((lo+hi)*50.).round())
		if not windows.has(key):
			aperture(lo,hi,normal)
			windows[key]=true
		for k in tri:
			if not shifted.has(k):
				shifted[k]=points.size()
				points.append(points[k]-normal*RECESS)
				axes.append(axes[k])
				texels.append(texels[k])
			close.append(shifted[k]);street.append(shifted[k])
	if not apertures:return mesh
	var out=[]
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=points
	out[Mesh.ARRAY_NORMAL]=axes
	out[Mesh.ARRAY_TEX_UV]=texels
	out[Mesh.ARRAY_INDEX]=close
	var rebuilt=ArrayMesh.new()
	rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out,[],{FINE:street,COARSE:indices})
	rebuilt.surface_set_material(0,mesh.surface_get_material(0))
	rebuilt.resource_name=mesh.resource_name
	return rebuilt
