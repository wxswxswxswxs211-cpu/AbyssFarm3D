extends RefCounted

# Lattice confined to the headwall and its walk. The surrounding 220 km²
# keep their existing grid. Adjacent jobs derive both axes from world metres.
const P=preload("res://coast_plan.gd")
const B=P.FLOW
const R=B.RIDGE
const STEP=P.STEP
var area:Rect2
var xs=PackedFloat32Array()
var zs=PackedFloat32Array()
var heights=PackedFloat32Array()
var slopes=PackedVector3Array()
var marks=PackedVector2Array()

static func cuts(x:float,east:bool)->int:
	if east:
		var u=x-B.AXIS
		if u>=-20. and u<20.:return 5
		if u>=-70. and u<160.:return 4
		return 2
	if x>=B.LIP and x<B.TOE:return 10
	return 4 if x>=B.LIP-30. and x<B.LIP+140. else 2

static func grid(a:float,b:float,east:bool):
	var line=PackedFloat32Array()
	for v in range(roundi(a),roundi(b),int(STEP)):
		var n=cuts(v,east)
		for i in n:line.append(v+i*float(STEP)/n)
	line.append(b)
	return line

static func perimeter(x,z):
	return x==R.BOUNDS.position.x or z==R.BOUNDS.position.y or x==R.BOUNDS.end.x or z==R.BOUNDS.end.y

func measure(tile:Rect2,coarse:PackedFloat32Array,key:Vector2i,outer=PackedVector3Array()):
	area=R.BOUNDS.intersection(tile)
	xs=grid(area.position.x,area.end.x,true)
	zs=grid(area.position.y,area.end.y,false)
	heights.resize(xs.size()*zs.size())
	marks.resize(heights.size())
	var i=0
	for z in zs:
		for x in xs:
			# Linear edge subdivision avoids a crack with a 10 m neighbour.
			if perimeter(x,z) or (fmod(x,STEP)==0. and fmod(z,STEP)==0.):
				heights[i]=P.plane(coarse,key,x,z)
			else:heights[i]=P.height(x,z)
			var a=Vector2(x,z)-R.EAST
			var d=R.path(a,true).x
			marks[i]=Vector2(d,1.-smoothstep(3.37,6.28,absf(d)))
			i+=1

	# Sample the fine survey inside the lip. Its outside row interpolates
	# the coarse neighbours exactly, including inserted half-steps.
	slopes.resize(heights.size())
	var cols=xs.size()
	for j in zs.size():
		var z=zs[j]
		for k in cols:
			var x=xs[k]
			var ix=j*cols+k
			if perimeter(x,z) and not outer.is_empty():
				var at=(Vector2(x,z)-tile.position)/STEP
				var base=Vector2i(at)
				var pos=base.y*P.WIDTH+base.x
				var n:Vector3=outer[pos]
				if at.x>base.x:n=n.lerp(outer[pos+1],at.x-base.x)
				elif at.y>base.y:n=n.lerp(outer[pos+P.WIDTH],at.y-base.y)
				slopes[ix]=n.normalized()
				continue
			var dx=STEP/cuts(x-.05,true)
			var dz=STEP/cuts(z-.05,false)
			var left=heights[ix-1] if k else P.height(x-dx,z)
			var right=heights[ix+1] if k+1<cols else P.height(x+STEP/cuts(x,true),z)
			var back=heights[ix-cols] if j else P.height(x,z-dz)
			var front=heights[ix+cols] if j+1<zs.size() else P.height(x,z+STEP/cuts(z,false))
			slopes[ix]=Vector3((left-right)/(dx+STEP/cuts(x,true)),1.,(back-front)/(dz+STEP/cuts(z,false))).normalized()

func refine(data:Array,start:Vector3):
	# Remove covered coarse triangles. There is one surface, one trimesh
	# and no hidden floor under the cut.
	var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var zone:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var old:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var ids=PackedInt32Array()
	var uv=PackedVector2Array()
	uv.resize(vertices.size())
	var first=vertices.size()
	for i in range(0,old.size(),6):
		var corner=vertices[old[i]]+start
		if not area.has_point(Vector2(corner.x,corner.z)):
			ids.append_array(old.slice(i,i+6))
	var cols=xs.size()
	var index=0
	for j in zs.size():
		var z=zs[j]
		var line=B.level(z)
		for i in cols:
			var x=xs[i]
			var h=heights[index]
			vertices.append(Vector3(x-start.x,h,z-start.z))
			normals.append(slopes[index])
			var edge=B.margin(x,z)
			zone.append(Vector2(clampf(1.-maxf(.0,edge-4.)*.065,.0,1.),clampf((line+1.6-h)*.35,.0,1.)))
			if i+1<cols and j+1<zs.size():
				var a=first+index
				ids.append_array(PackedInt32Array([a,a+1,a+cols+1,a,a+cols+1,a+cols]))
			index+=1
	uv.append_array(marks)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=zone
	data[Mesh.ARRAY_INDEX]=ids

func floor_at(x:float,z:float)->float:
	var i=clampi(xs.bsearch(x)-1,0,xs.size()-2)
	var j=clampi(zs.bsearch(z)-1,0,zs.size()-2)
	var u=(x-xs[i])/(xs[i+1]-xs[i])
	var v=(z-zs[j])/(zs[j+1]-zs[j])
	var cols=xs.size()
	var a=j*cols+i
	return heights[a]*(1.-maxf(u,v))+heights[a+cols+1]*minf(u,v)+heights[a+1]*maxf(0.,u-v)+heights[a+cols]*maxf(0.,v-u)

static func corner(x,z):
	if not perimeter(x,z):return P.height(x,z)
	var a=floorf(x/STEP)*STEP
	var b=floorf(z/STEP)*STEP
	if x!=a:return lerpf(P.height(a,z),P.height(a+STEP,z),(x-a)/STEP)
	return lerpf(P.height(x,b),P.height(x,b+STEP),(z-b)/STEP)

# Water, props and old saves can arrive before the cell.
static func predicted(x:float,z:float)->float:
	var a=floorf(x/STEP)*STEP
	var b=floorf(z/STEP)*STEP
	var dx=float(STEP)/cuts(a,true)
	var dz=float(STEP)/cuts(b,false)
	a+=floorf((x-a)/dx)*dx
	b+=floorf((z-b)/dz)*dz
	var u=(x-a)/dx
	var v=(z-b)/dz
	var side=corner(a+dx,b) if u>v else corner(a,b+dz)
	return corner(a,b)*(1.-maxf(u,v))+corner(a+dx,b+dz)*minf(u,v)+side*absf(u-v)
