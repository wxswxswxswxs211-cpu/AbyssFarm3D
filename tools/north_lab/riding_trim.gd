extends RefCounted
# Rivets, tongues and turned leather are sewn to triangles in the neutral
# garment. Interpolate the actual joint palette once, never parent them to
# a second skeleton. Coordinates in the cutting list below are in mm.
var coat
var base
var normal
var weights
var bones
var rows={}
var faces=PackedInt32Array()
var misses=0

func gather(owner_):
	coat=owner_
	base=coat.mesh[Mesh.ARRAY_VERTEX]
	normal=coat.mesh[Mesh.ARRAY_NORMAL]
	weights=coat.mesh[Mesh.ARRAY_WEIGHTS]
	bones=coat.mesh[Mesh.ARRAY_BONES]
	var ids=coat.mesh[Mesh.ARRAY_INDEX]
	for k in range(0,ids.size(),3):
		var a=base[ids[k]]
		var b=base[ids[k+1]]
		var c=base[ids[k+2]]
		if maxf(a.z,maxf(b.z,c.z))<-.065 or minf(absf(a.x),minf(absf(b.x),absf(c.x)))>.189:continue
		var ia=Vector2(a.x,a.y)
		var dx=Vector2(b.x,b.y)-ia
		var dy=Vector2(c.x,c.y)-ia
		var det=dx.cross(dy)
		if absf(det)<.0000002:continue
		var tri=[Vector3i(ids[k],ids[k+1],ids[k+2]),ia,dx/det,dy/det,Vector3(a.z,b.z,c.z)]
		for r in range(floori(minf(a.y,minf(b.y,c.y))*40.),floori(maxf(a.y,maxf(b.y,c.y))*40.)+1):
			if r not in rows:rows[r]=[]
			rows[r].append(tri)

func fit(st):
	var nearest=-1.
	var bary
	var keys
	for tri in rows.get(floori(st.y*40.),[]):
		var d=st-tri[1]
		var x=d.cross(tri[3])
		var y=tri[2].cross(d)
		if minf(x,y)<-.0001 or x+y>1.0001:continue
		var b=Vector3(1.-x-y,x,y)
		var z=b.dot(tri[4])
		if z<nearest:continue
		bary=b;keys=tri[0];nearest=z
	if nearest<-.065:
		misses+=1
		return []
	var palette={}
	var n=Vector3.ZERO
	for i in 3:
		var idx=keys[i]
		var f=maxf(.0,bary[i])
		n+=normal[idx]*f
		for q in range(4*idx,4*idx+4):
			var j=bones[q]
			palette[j]=palette.get(j,.0)+weights[q]*f
	var order=palette.keys()
	order.sort_custom(func(a,b):return palette[a]>palette[b])
	var ids=PackedInt32Array([0,0,0,0])
	var blend=PackedFloat32Array([0.,0.,0.,0.])
	var total=.0
	for k in mini(4,order.size()):
		ids[k]=order[k]
		blend[k]=palette[order[k]]
		total+=blend[k]
	for k in 4:blend[k]/=total
	return [Vector3(st.x,st.y,nearest),n.normalized(),blend,ids]

func face(a,b,c):
	var p=coat.mesh[Mesh.ARRAY_VERTEX]
	var outward=(p[b]-p[a]).cross(p[c]-p[a]).z
	if outward>0.:faces.append_array(PackedInt32Array([a,c,b]))
	else:faces.append_array(PackedInt32Array([a,b,c]))

func sew(a,b):
	for i in range(1,a.size()):
		face(a[i-1],a[i],b[i])
		face(b[i],b[i-1],a[i-1])

# Crosswise section = left x, right x, height, lift, optional slope.
# The two edge columns return into the base cloth.
func facing(courses,kind,tint,strength=1.):
	var previous=[]
	for row in courses:
		var current=[]
		for u in [.0,.105,.53,.914,1.]:
			var x=lerpf(row[0],row[1],u)
			var y=row[2]+(row[4]*(u-.5) if row.size()>4 else .0)
			var anchor=fit(Vector2(x,y)*.001)
			if anchor.is_empty():return
			var inside=u>0. and u<1.
			var size_=row[3]
			var pad=size_*(1. if u==.53 else .774) if inside else -.67
			var p=anchor[0]+Vector3.BACK*pad*.001
			var bevel=1. if u==1. else -1. if u==.0 else .164*(u-.5)
			var n=(anchor[1]+Vector3.RIGHT*signf(row[1]-row[0])*bevel*strength).normalized()
			current.append(coat.add(p,n,anchor[2],anchor[3],Vector2(1.+kind,tint*u),1.))
		if not previous.is_empty():sew(previous,current)
		previous=current

func snap(x,y,h,r=5.4):
	var anch=fit(Vector2(x,y)*.001)
	if anch.is_empty():return
	var at=anch[0]+Vector3.BACK*h*.001
	var n=anch[1]
	var tx=Vector3.UP.cross(n).normalized()
	var ty=n.cross(tx).normalized()
	var prev=[]
	var center=coat.add(at+n*.001,n,anch[2],anch[3],Vector2(3.,.087),1.)
	for info in [[1.,-.002],[.81,.0016]]:
		var ring=[]
		for q in 9:
			var d=tx*cos(TAU*q/9.)+ty*sin(TAU*q/9.)
			var out=(n+d*(.43 if info[1]>0. else 2.)).normalized()
			ring.append(coat.add(at+n*info[1]+d*r*info[0]*.001,out,anch[2],anch[3],Vector2(3.,1. if prev.is_empty() else .74),1.))
		if not prev.is_empty():
			sew(prev+[prev[0]],ring+[ring[0]])
			for q in 9:face(center,ring[q-1],ring[q])
		prev=ring

func pull(x,y,lean):
	facing([[x-6.,x+6.,y+3.,3.],[x-7.,x+7.,y-2.,7.],[x-5.,x+5.,y-10.,4.]],2,1.)
	var tip=x+lean
	facing([[x-3.,x+3.,y-6.,8.],[x+.6*lean-4.,x+.6*lean+4.,y-17.,8.5],[tip-5.5,tip+5.5,y-27.,7.6],[tip-4.,tip+4.,y-29.,5.]],2,1.)

func build(owner_):
	gather(owner_)
	var style=coat.style
	if style==1:
		for s in [-1.,1.]:
			var lap=[]
			for row in [[9.,14.,1227.,2.],[17.,33.,1256.,4.],[28.,60.,1285.,6.],[42.,87.,1311.,7.],[53.,111.,1333.,8.,-4.],[57.,74.,1345.,8.,2.],[60.,126.,1359.,8.,7.],[68.,109.,1395.,7.,-4.],[67.,92.,1413.,6.],[62.,81.,1427.,5.],[60.,63.,1434.,.7]]:
				row[0]=row[0]*s+3.;row[1]=row[1]*s+3.
				lap.append(row)
			facing(lap,1,1.,1.32)
			snap(3.+s*79.,1326.,7.6,5.67)
			snap(3.+s*99.,1371.,7.6,6.42)
			var pocket=[]
			for t in 7:
				var hx=58.+14.3*t
				var v=1098.+.895*(hx-105.)
				pocket.append([s*(hx-8.)-3.,s*(hx+8.)-3.,v,3.4,-11.])
			facing(pocket,3,1.)
			pull(s*142.-3.,1131.,-s*6.)
		pull(78.9,1402.,-4.8)
	elif style==4:
		for s in [-1.,1.]:
			var lip=[]
			for i in 7:
				var x=62.+i*15.
				var y=1111.+(x-105.)*.437
				var h=7. if i in [0,6] else 13.
				lip.append([s*(x-5.),s*(x+5.),y,5.7,-h*2.])
			facing(lip,1,1.)
			snap(s*106.,1112.,5.9)
		pull(-2.,1411.,-4.1)
	elif style==2:
		facing([[-35.,19.,1407.,1.],[-38.,23.,1411.,3.],[-38.,23.,1423.,4.],[-34.,19.,1426.,1.]],4,1.)
		snap(11.,1417.,4.5)
		pull(-2.,1403.,4.9)
		for s in [-1.,1.]:pull(s*129.-3.,1156.,-s*6.)
	coat.mesh[Mesh.ARRAY_INDEX].append_array(faces)
	assert(misses==0,"trim outside cut "+str(style)+" "+str(coat.narrow))
